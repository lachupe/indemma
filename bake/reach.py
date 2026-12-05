#!/usr/bin/env python3
"""What a change since the kept release REACHES (FEAT.207 step 2): the rooms (and, for an entry that only has a position, the cell
rectangles) whose content differs between the kept release's inputs and the tree's, or "unbounded" when it cannot be placed. stale.py
only says WHICH input files changed (hashes), so every landing, which changes a hand layer and the Godot-made scratch files, starts the
land `full`; step 3 bakes only the area this names.

    python3 bake/stale.py reach WORLD --keep K --state S NAME=PATH... [--json]     the line (or the dict) of reach()

Pure functions over files, no bake state. An input counts as bounded only where it is read room by room:
  hand layers (data/overlays/*_hand.json, terrain_facts_hand.json)  entries matched by "id" in a list, by key in an object; a changed,
        added or removed entry gives the rooms either version names ("rooms", "room", "shore", "front_room", the keys of "faces" and "opens",
        the room of a "sides" item "ID dir"; a layout_hand "rooms"/land_hand "open_water_sides"/sea_sides_hand "rooms" entry IS its key;
        a layout_hand space entry the rooms of found.json's space). An entry with "at" [x, y] gives the rect round it (radius, or whole
        + reach), one with "points" the box round the line (+ width); an entry that gives neither is unbounded, named FILE#ID.
  data/overlays/found.json  its `bake` section by room (positions, land_rooms, levels, realised, rects; a path's two ends; a space's
        rooms). The stamps (`layers`, `held`) only follow the other parts and are skipped; the map or the rules changing is unbounded.
  arg:settle, arg:census, arg:edges  the per-room records that differ from the kept release's copies (an edge's two ends).
Everything else is unbounded: code, knobs, arg:map, arda, readings, any file that is not parsed above, a layer whose old version cannot
be had (the kept run's commit is missing). The Godot steps' code and arg:ledges are skipped as heights_only() skips them: stage 1 bakes
by what the steps wrote (arg:settle...) and does not read the ledges. The pattern input data/overlays/*.json (the overlays' room
boundaries) is covered by the overlay files' own diffs; a changed overlay file this module does not parse is unbounded."""
from __future__ import annotations

import gzip
import json
import math
import os
import subprocess
import sys

ROOM_FIELDS = ("rooms", "room", "shore", "front_room")        # entry fields whose strings are room ids
ROOM_KEYED = ("rooms", "open_water_sides")                     # object sections whose member KEY is the room
FOUND = "data/overlays/found.json"
OVERLAYS = "data/overlays/*.json"
PATTERN_SKIP = ("data/overlays/readings_sides.json",)          # the file the release rebuilds; the bake does not read it


def room(value):
    """A room id as text, without the `mume:` prefix found.json's spaces carry."""
    text = str(value)
    return text[5:] if text.startswith("mume:") else text


def load_json(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt") as handle:
        return json.load(handle)


def git_reader(project, commit):
    """old_file(rel) for the checkout files: `git show COMMIT:rel` parsed (None where the file was not in that commit); LookupError
    when there is no commit or the repository lacks it (every file read through it is then unbounded)."""
    def ok():
        return bool(commit) and subprocess.run(["git", "cat-file", "-e", commit + "^{commit}"], cwd=project, capture_output=True).returncode == 0
    known = []

    def old_file(rel):
        if not known:
            known.append(ok())
        if not known[0]:
            raise LookupError("commit %s not in the repository" % commit)
        shown = subprocess.run(["git", "show", "%s:%s" % (commit, rel)], cwd=project, capture_output=True)
        return json.loads(shown.stdout) if shown.returncode == 0 else None
    old_file.commit = commit
    return old_file


def changed_keys(old, new):
    return sorted(k for k in set(old) | set(new) if old.get(k) != new.get(k))


def strings(value, out):
    """Every string inside nested lists of `value` into `out` (the rooms of a decks entry)."""
    if isinstance(value, str):
        out.add(room(value))
    elif isinstance(value, (list, tuple)):
        for item in value:
            strings(item, out)
    return out


# ---------------------------------------------------------------------------------------------------------------------------------
# hand layers
# ---------------------------------------------------------------------------------------------------------------------------------
def entries(data):
    """{(section, id or key): entry} of a hand layer's parsed file: lists of {id} entries by id, objects by key; any other value is one
    entry of its own (a changed one has no room: unbounded). Comments (`_...`, `..._reason`) are skipped."""
    out = {}
    for key, value in (data or {}).items():
        if key.startswith("_") or key.endswith("_reason"):
            continue
        if isinstance(value, list) and all(isinstance(e, dict) and "id" in e for e in value):
            out.update({(key, e["id"]): e for e in value})
        elif isinstance(value, dict):
            out.update({(key, k): v for k, v in value.items()})
        else:
            out[(key,)] = value
    return out


def refs(value, rooms):
    """The room ids a hand entry names, into `rooms` (see the module doc for the fields)."""
    if isinstance(value, dict):
        for key, item in value.items():
            if key in ROOM_FIELDS:
                for one in item if isinstance(item, list) else [item]:
                    if isinstance(one, str):
                        rooms.add(room(one))
                    else:
                        refs(one, rooms)
            elif key in ("faces", "opens") and isinstance(item, dict):
                rooms.update(room(k) for k in item)
            elif key == "sides" and isinstance(item, list):
                rooms.update(room(s.split()[0]) for s in item if isinstance(s, str) and " " in s)
            else:
                refs(item, rooms)
    elif isinstance(value, list):
        for item in value:
            refs(item, rooms)


def number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def entry_box(entry):
    """The cell box [x0, y0, x1, y1] a hand layer entry's own position covers (not a room's rectangle: rect_points.rect_of() is that) (None without one): "at" [x, y] with "radius" (or whole + reach
    for a rock spot), or the box of "points" widened by "width"."""
    if not isinstance(entry, dict):
        return None
    at, points = entry.get("at"), entry.get("points")
    if isinstance(at, list) and len(at) >= 2 and number(at[0]) and number(at[1]):
        r = entry.get("radius", (entry.get("whole") or 0) + (entry.get("reach") or 0))
        r = r if number(r) else 0
        box = [at[0] - r, at[1] - r, at[0] + r, at[1] + r]
    elif isinstance(points, list) and points and all(isinstance(p, list) and len(p) >= 2 and number(p[0]) and number(p[1]) for p in points):
        w = entry.get("width") if number(entry.get("width")) else 0
        box = [min(p[0] for p in points) - w, min(p[1] for p in points) - w, max(p[0] for p in points) + w, max(p[1] for p in points) + w]
    else:
        return None
    return [math.floor(box[0]), math.floor(box[1]), math.ceil(box[2]), math.ceil(box[3])]


def hand_reach(rel, old, new, space_rooms):
    """(rooms, rects, unbounded, n entries changed) of one hand layer `rel`, `old` and `new` its parsed versions (None: absent).
    `space_rooms(space)` gives a layout space's rooms (None: unknown)."""
    before, after = entries(old), entries(new)
    rooms, rects, unbounded, count = set(), set(), [], 0
    for key in sorted((k for k in set(before) | set(after) if before.get(k) != after.get(k)), key=str):
        count += 1
        here = set()
        if key[0] in ROOM_KEYED and len(key) == 2:
            here.add(room(key[1]))
        elif key[0] == "spaces" and len(key) == 2:
            here.update(space_rooms(key[1]) or ())
        for version in (before.get(key), after.get(key)):
            if version is not None:
                refs(version, here)
        boxes = {tuple(b) for b in (entry_box(before.get(key)), entry_box(after.get(key))) if b}
        if not here and not boxes:
            unbounded.append("%s#%s" % (rel, ".".join(str(k) for k in key)))
        rooms |= here
        rects |= boxes
    return rooms, rects, unbounded, count


# ---------------------------------------------------------------------------------------------------------------------------------
# found.json and the scratch files
# ---------------------------------------------------------------------------------------------------------------------------------
BAKE_ROOMS = ("positions", "land_rooms", "levels", "realised", "rects")      # found.json bake sections keyed by room
BAKE_STAMPS = ("layers", "held")


def found_reach(old, new):
    """(rooms, rects, unbounded) of found.json's `bake` section between two parsed versions (a missing one is {})."""
    old, new = old or {}, new or {}
    rooms, unbounded = set(), []
    a, b = old.get("bake") or {}, new.get("bake") or {}
    for key in sorted(set(a) | set(b)):
        if key in BAKE_STAMPS or a.get(key) == b.get(key):
            continue
        x, y = a.get(key), b.get(key)
        if key in BAKE_ROOMS and isinstance(x if x is not None else {}, dict) and isinstance(y if y is not None else {}, dict):
            rooms.update(room(k) for k in changed_keys(x or {}, y or {}))
        elif key == "paths" and isinstance(x or {}, dict) and isinstance(y or {}, dict):
            for k in changed_keys(x or {}, y or {}):
                rooms.add(room(k.split("|")[0]))
                for v in ((x or {}).get(k), (y or {}).get(k)):
                    rooms.update(room(v[e]) for e in ("from", "to") if isinstance(v, dict) and v.get(e) is not None)
        elif key == "spaces" and isinstance(x or {}, dict) and isinstance(y or {}, dict):
            for k in changed_keys(x or {}, y or {}):
                for v in ((x or {}).get(k), (y or {}).get(k)):
                    if isinstance(v, dict):
                        rooms.update(room(r) for r in v.get("rooms", ()))
                        if v.get("front_room"):
                            rooms.add(room(v["front_room"]))
        else:
            unbounded.append("%s#bake.%s" % (FOUND, key))
    ha, hb = old.get("found") or {}, new.get("found") or {}
    if (ha.get("map") or {}).get("sha256") != (hb.get("map") or {}).get("sha256") or ha.get("rules") != hb.get("rules"):
        unbounded.append("%s#header" % FOUND)
    return rooms, set(), unbounded


SETTLE_KEYED = ("cells", "land", "frames", "natural")      # room -> value
SETTLE_SKIP = ("map", "schema", "death_kinds")             # death_kinds only counts what the room lists say


def settle_reach(old, new):
    """settle_input.json: the rooms of every list entry and keyed record that differs (a space's front room and cells' rectangles)."""
    rooms, rects, unbounded = set(), set(), []
    for key in sorted(set(old) | set(new)):
        x, y = old.get(key), new.get(key)
        if key in SETTLE_SKIP or x == y:
            continue
        if key in SETTLE_KEYED and isinstance(x or {}, dict) and isinstance(y or {}, dict):
            rooms.update(room(k) for k in changed_keys(x or {}, y or {}))
        elif key == "decks" and isinstance(x or {}, dict) and isinstance(y or {}, dict):
            for k in changed_keys(x or {}, y or {}):
                rooms.add(room(k))
                strings((x or {}).get(k), rooms), strings((y or {}).get(k), rooms)
        elif key == "spaces" and isinstance(x or {}, dict) and isinstance(y or {}, dict):
            for k in changed_keys(x or {}, y or {}):
                for v in ((x or {}).get(k), (y or {}).get(k)):
                    if isinstance(v, dict):
                        if v.get("front_room"):
                            rooms.add(room(v["front_room"]))
                        rects.update((math.floor(c[0]), math.floor(c[1]), math.ceil(c[0]), math.ceil(c[1])) for c in v.get("cells", ()) if len(c) >= 2)
        elif isinstance(x or [], list) and isinstance(y or [], list):
            seen = {json.dumps(e) for e in (x or [])} ^ {json.dumps(e) for e in (y or [])}
            for text in seen:
                strings(json.loads(text), rooms)
        else:
            unbounded.append("settle#%s" % key)
    return rooms, rects, unbounded


def census_reach(old, new):
    """census_storyoff.json: the rooms whose record differs."""
    rooms, unbounded = set(), []
    for key in sorted(set(old) | set(new)):
        if key in ("map", "schema") or old.get(key) == new.get(key):
            continue
        if key == "rooms" and isinstance(old.get(key, {}), dict) and isinstance(new.get(key, {}), dict):
            rooms.update(room(k) for k in changed_keys(old.get(key, {}), new.get(key, {})))
        else:
            unbounded.append("census#%s" % key)
    return rooms, set(), unbounded


def edges_reach(old, new):
    """edges.json.gz: both ends of every edge (matched by a, b and its two directions) that differs, and the room of a changed door."""
    rooms, unbounded = set(), []
    def keyed(data):
        out = {}
        for e in data.get("edges", ()):
            out.setdefault((e.get("a"), e.get("b"), e.get("dir_a"), e.get("dir_b")), []).append(e)
        return out
    a, b = keyed(old), keyed(new)
    for k in changed_keys(a, b):
        rooms.update(room(r) for r in k[:2] if r is not None)
    if isinstance(old.get("doors", {}), dict) and isinstance(new.get("doors", {}), dict):
        rooms.update(room(k.split(":")[0]) for k in changed_keys(old.get("doors", {}), new.get("doors", {})))
    for key in sorted(set(old) | set(new)):
        if key not in ("edges", "doors", "counts", "rooms", "schema", "map") and old.get(key) != new.get(key):
            unbounded.append("edges#%s" % key)
    return rooms, set(), unbounded


ARGUMENTS = {"settle": ("settle_input.json", settle_reach), "census": ("census_storyoff.json", census_reach),
             "edges": ("edges.json.gz", edges_reach)}


# ---------------------------------------------------------------------------------------------------------------------------------
def assess(names, project, keep, arguments, old_file):
    """The reach of the changed input `names` (stale.diff()'s, minus what the caller skips): {rooms, rects, unbounded, by_input,
    entries}. `old_file(rel)` gives a checkout file's kept version (git_reader()); the arguments' kept versions are KEEP's files."""
    rooms, rects, unbounded, by_input, counts = set(), set(), [], {}, {}
    arguments = arguments or {}
    spaces_cache = {}

    def found_spaces(version):
        if version not in spaces_cache:
            try:
                data = old_file(FOUND) if version == "old" else load_json(os.path.join(project, FOUND))
            except (LookupError, OSError, ValueError):
                data = None
            spaces_cache[version] = (data or {}).get("spaces") or {}
        return spaces_cache[version]

    def space_rooms(space):
        found = [v.get("rooms", ()) for v in (found_spaces("old").get(space), found_spaces("new").get(space)) if isinstance(v, dict)]
        return {room(r) for f in found for r in f} if found else None

    def add(name, got, entries_n=None):
        r, boxes, bad = got[:3]
        rooms.update(r)
        rects.update(boxes)
        unbounded.extend(bad)
        by_input[name] = len(r)
        if entries_n is not None:
            counts[name] = entries_n

    covered = set()
    for name in names:
        try:
            if name.startswith(("code:", "knob:")):
                unbounded.append(name)
            elif name.startswith("arg:"):
                kind = name[4:]
                if kind not in ARGUMENTS or not arguments.get(kind):
                    unbounded.append(name)
                    continue
                filename, reader = ARGUMENTS[kind]
                kept = os.path.join(keep or "", filename)
                if not os.path.exists(kept):
                    unbounded.append(name)
                    continue
                add(name, reader(load_json(kept), load_json(arguments[kind])))
            elif name == FOUND:
                covered.add(name)
                add(name, found_reach(old_file(name), load_json(os.path.join(project, name))))
            elif name.endswith("_hand.json") and name.startswith("data/"):
                covered.add(name)
                new = load_json(os.path.join(project, name)) if os.path.exists(os.path.join(project, name)) else None
                r, boxes, bad, count = hand_reach(name, old_file(name), new, space_rooms)
                add(name, (r, boxes, bad), count)
            elif name == OVERLAYS:
                continue                                  # judged below, once the files it covers are known
            else:
                unbounded.append(name)
        except LookupError:
            unbounded.append(name)
        except (OSError, ValueError, AttributeError, TypeError):
            unbounded.append(name)
    if OVERLAYS in names:
        # room boundaries in any overlay: the overlays that changed since the kept commit must all be ones read room by room above
        commit = getattr(old_file, "commit", None)
        out = subprocess.run(["git", "diff", "--name-only", commit, "--", "data/overlays"], cwd=project, capture_output=True, text=True) if commit else None
        files = out.stdout.split() if out is not None and out.returncode == 0 else None
        if files is None:
            unbounded.append(OVERLAYS)
        else:
            unbounded.extend(f for f in files if f.endswith(".json") and f not in covered and f not in PATTERN_SKIP and f != FOUND)
    return {"rooms": rooms, "rects": rects, "unbounded": sorted(set(unbounded)), "by_input": by_input, "entries": counts}


def short(name):
    base = name[4:] if name.startswith("arg:") else os.path.basename(name)
    for suffix in (".json.gz", ".json"):
        if base.endswith(suffix):
            base = base[:-len(suffix)]
    return base


def line_of(result):
    """The one log line: `reach: 12 rooms, 1 rect (heights_hand 3 entries -> 4 rooms; edges 8 rooms)` or `reach: unbounded (...)`."""
    if result["unbounded"]:
        names = result["unbounded"]
        return "reach: unbounded (%s)" % (", ".join(names[:6]) + (" and %d more" % (len(names) - 6) if len(names) > 6 else ""))
    rects = len(result["rects"])
    parts = []
    for name, n in sorted(result["by_input"].items()):
        entries_n = result["entries"].get(name)
        parts.append("%s %s%d rooms" % (short(name), "%d entries -> " % entries_n if entries_n is not None else "", n))
    head = "%d rooms, %d rect%s" % (len(result["rooms"] or ()), rects, "" if rects == 1 else "s")
    return "reach: %s (%s)" % (head, "; ".join(parts)) if parts else "reach: 0 rooms (nothing changed)"


def reach(world, keep, arguments, state_path=None, environ=None, project=None):
    """{"rooms": sorted list or None (unbounded), "rects": [[x0, y0, x1, y1]] in cells, "unbounded": [names], "by_input": {name: n rooms},
    "entries": {hand layer: n entries changed}, "line": str} of what changed between the kept release of `world` (its keep folder, state
    file) and the tree, `arguments` the new run's scratch files (stale.plan()'s)."""
    from bake import manifest, stale
    project = project or manifest.PROJECT
    record = stale.load(world)
    state_path = state_path or (os.path.join(keep, "state.json") if keep else None)
    state = None
    if state_path and os.path.exists(state_path):
        with open(state_path) as handle:
            state = json.load(handle)
    if record is None or state is None or state.get("key") != record.get("key"):
        result = {"rooms": set(), "rects": set(), "unbounded": ["no kept release for %s's bake" % world], "by_input": {}, "entries": {}}
    else:
        now = stale.current(arguments, project, environ)
        held = {k: v for k, v in now["inputs"].items() if not k.startswith("arg:") or k in record["inputs"]}
        found = stale.diff(record, dict(now, inputs=held), os.path.join(world, "manifest.json"))
        names = [n for n in found["changed"] if n not in stale.GODOT_CODE_NAMES and n != "arg:ledges"]
        commit = None
        try:
            with open(os.path.join(state.get("stage1") or "", "run.json")) as handle:
                commit = json.load(handle).get("commit")
        except (OSError, ValueError):
            pass
        result = assess(names, project, keep, arguments, git_reader(project, commit))
    unbounded = bool(result["unbounded"])
    result.update(rooms=None if unbounded else sorted(result["rooms"], key=lambda r: (len(r), r)), rects=[list(r) for r in sorted(result["rects"])])
    result["line"] = line_of(dict(result, rooms=result["rooms"] or ()))
    return result


if __name__ == "__main__":                                       # python3 -m bake.reach ... (or bake/stale.py reach ...)
    from bake import stale
    sys.exit(stale.main(["reach"] + sys.argv[1:]))
