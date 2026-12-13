#!/usr/bin/env python3
"""The rooms worth a sides reading (sd-2, data/world/readings/sides_prompt.md), each with its reasons: data/world/reading_targets.json.

  tools/reading_targets.py [--map=MAP] [--out=FILE] [--reasons=a,b] [--areas=x,y] [--unread]
                           [--group=A1,A2] [--keys-out=FILE] [--sample-per-reason=N --seed=S] [--indoors]

The sides reading asks a reader what each side of a room is (a sheer cliff, a steep slope, a bank, a gorge...),
whether it rises or falls, whether it is here or far, and what features the room holds (overhangs, spires, boulders,
cave mouths...). Reading every room is the end; until then the rooms are read where something calls for it, and
the reasons say what. A reason is a selector in SELECTORS: a name, a sentence, and a function from the context to
{room id: detail}. Add one there to select by something new; nothing else changes.

  regex          the room's description has a feature word no reading or flag backs (feature_catalogue's
                 unconfirmed hits): a regex alone is a reason to read, never a feature;
  reading_hint   the stored room reading has a row that calls for a look at a side: a blocked cliff, chasm or
                 drop, a relief cliff or drop row, a cliff's height, a drop below, a fall hazard, a steep rise or fall
                 (`rises` ++/--), a climb needed; or a catalogue entry that rests on one source alone;
  updown         the room has a way up or down (MMapper's u/d exits, not NO_EXIT);
  height_extreme the bake's floor stands out in its area: |z| >= 2 against the area's rooms, or the reading's
                 elevation is a peak or a pit;
  height_jump    the bake's floor differs from a neighbour's across a compass exit by more than a storey (4.6 units),
                 or the bake drew a cliff (C) or a steep side (T) on the room.
  contradiction  two things we hold disagree (reading vs bake, wall vs drop, words vs flat land, the sides reader vs an entry);
  unsure_land    a land feature we would bake on one source, doubted, or from the regex only;
  single_extreme one source alone proposes something big, or a standout floor has no word for it;
  danger         a way to a deathtrap, a FALL or DAMAGE exit, a fall or drowning hazard;
  near_finding   step two: a neighbour (by exit, or the cells round it on its level) of a room whose stored sides
                 reading found something that would change the map; grows after each stored run.
Rooms in INDOORS and CITY are left out unless --indoors (the sides reading is about the land).

The layer: {"schema", "made", "map", "reasons": {name: {"what", "rooms"}}, "rooms": {key: {"id", "name", "area",
"terrain", "reasons": {name: detail}, "score", "group", "read": prompt or null}}}. `group` (GROUPS: A1 most important
.. C least) says how much a reading there would change; --group selects by it. `read` is the sides reading stored for
the room's current text (data/world/readings/sides), so a later run selects --unread. --keys-out writes the
room-reading keys of the selection (after --reasons, --areas, --unread and --sample-per-reason), one a line, for
`tools/room_reading.py prepare --sides --keys-file=FILE`. To read a zone again later: --areas=<zone> --keys-out,
without --unread."""
from __future__ import annotations

import argparse
import collections
import datetime
import json
import os
import random
import re
import statistics
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import exit_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.shared import map_seed  # noqa: E402
import vocab_directions as ways  # noqa: E402

ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.shared.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; units: a storey (planes_faces / side_facts' GRADE_UNITS))
STEP = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}
HINT_BLOCKED = {"cliff", "cliffs", "precipice", "escarpment", "scarp", "rock_wall", "wall", "chasm", "ravine", "gorge",
                "drop", "edge", "ledge", "outcrop", "rock", "rocks", "boulders", "rubble", "scree", "crevasse", "fissure"}
HINT_RELIEF = {"cliff", "drop", "cliff_height", "ledge", "climb_needed", "rises_toward", "falls_toward", "boulders", "crack"}


def sel_regex(ctx):
    out = {}
    for key, room in ctx["features"].items():
        hits = room.get("unconfirmed") or []
        if hits and room["id"] in ctx["mm"]:
            out[room["id"]] = sorted({"%s %s" % (h["kind"], h["side"]) for h in hits})
    return out


def sel_reading_hint(ctx):
    out = collections.defaultdict(set)
    for i, rd in ctx["readings"].items():
        for row in rd.get("features") or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[3] in ("stated", "implied")):
                continue
            if row[0] == "blocked" and str(row[2]) in HINT_BLOCKED:
                out[i].add("blocked %s %s" % (row[2], row[1]))
            elif row[0] == "relief" and row[1] in HINT_RELIEF:
                out[i].add("relief %s" % row[1])
            elif row[0] == "height" and row[1] == "drop_below":
                out[i].add("drop below %s" % row[2])
            elif row[0] == "hazard" and isinstance(row[2], dict) and row[2].get("what") == "fall":
                out[i].add("fall hazard %s" % (row[2].get("toward") or ""))
        for row in rd.get("rises") or []:
            if isinstance(row, list) and len(row) >= 3 and row[1] in ("++", "--") and row[2] in ("stated", "implied"):
                out[i].add("rises %s %s" % (row[0], row[1]))
    for key, room in ctx["features"].items():
        for e in room.get("features") or []:
            if e.get("trust") == "candidate" and e["source"] in ("reading", "zone"):
                out[room["id"]].add("one-source %s %s" % (e["kind"], e["side"]))
    return {i: sorted(v) for i, v in out.items() if i in ctx["mm"]}


def sel_updown(ctx):
    out = {}
    for i, r in ctx["mm"].items():
        ways = []
        for d in ("u", "d"):
            if r["exs"].get(d) and exit_rule.is_exit(r["xf"].get(d, set())):
                flags = sorted(r["xf"].get(d, set()) & {"CLIMB", "DOOR", "FALL", "SPECIAL"})
                ways.append(("up" if d == "u" else "down") + ("(%s)" % ",".join(flags).lower() if flags else ""))
        if ways:
            out[i] = ways
    return out


def sel_height_extreme(ctx):
    floors, out = ctx["floors"], {}
    by_area = collections.defaultdict(list)
    for i, f in floors.items():
        if i in ctx["mm"]:
            by_area[ctx["mm"][i]["area"]].append((i, f))
    for area, rows in by_area.items():
        if len(rows) < 8:
            continue
        vals = [f for _, f in rows]
        mu, sd = statistics.mean(vals), statistics.pstdev(vals) or 1.0
        for i, f in rows:
            z = (f - mu) / sd
            if abs(z) >= 2.0:
                out[i] = ["floor %.1f, z %+.1f in %s" % (f, z, area or "no area")]
    for i, rd in ctx["readings"].items():
        v = (rd.get("verdicts") or {}).get("elevation")
        if isinstance(v, list) and v and v[0] in ("peak", "pit", "sunken") and i in ctx["mm"]:
            out.setdefault(i, []).append("reading elevation %s" % v[0])
    return out


def sel_height_jump(ctx):
    floors, sides, mm, out = ctx["floors"], ctx["sides"], ctx["mm"], collections.defaultdict(list)
    for i, f in floors.items():
        r = mm.get(i)
        if r is None:
            continue
        for d, targets in r["exs"].items():
            if d not in STEP or not targets or targets[0] not in floors:
                continue
            dh = floors[targets[0]] - f
            if abs(dh) > STOREY:
                out[i].append("%s %+.1f" % (d, dh))
        kinds = sides.get(i, "")
        marked = ["%s %s" % ("nesw"[n], {"C": "cliff", "T": "steep"}[k]) for n, k in enumerate(kinds) if k in "CT"]
        if marked:
            out[i].append("bake " + " ".join(marked))
    # the readings' own heights: a steep rise or fall on a side, and a storey apart from a neighbour
    storey = {}
    for i, rd in ctx["readings"].items():
        v = (rd.get("verdicts") or {}).get("storey")
        if isinstance(v, list) and v and isinstance(v[0], (int, float)):
            storey[i] = v[0]
        for row in rd.get("rises") or []:
            if isinstance(row, list) and len(row) >= 3 and row[1] in ("++", "--") and row[2] in ("stated", "implied") and row[0] != "*":
                out[i].append("reading rises %s %s" % (row[0], row[1]))
    for i, st in storey.items():
        r = mm.get(i)
        if r is None:
            continue
        for d, targets in r["exs"].items():
            if d in STEP and targets and targets[0] in storey and abs(storey[targets[0]] - st) >= 2:
                out[i].append("reading storey %d, %s neighbour %d" % (st, d, storey[targets[0]]))
    return {i: v for i, v in out.items() if i in mm}


LETTER = ways.letters(4)
LAND = {"cliff", "drop", "cleft", "ledge", "pass"}


def sel_contradiction(ctx):
    """Two things we hold about the room disagree: the reading's rise of a side against the bake's floors across it; the
    reading's elevation against the floor in its area; a cliff up and a drop down on one side; a blocked side the map
    walks; words of a cliff or drop on a side the bake draws flat with no step; a sides reading that doubts an entry."""
    mm, floors, sides, out = ctx["mm"], ctx["floors"], ctx["sides"], collections.defaultdict(list)
    for i, rd in ctx["readings"].items():
        r = mm.get(i)
        if r is None:
            continue
        for row in rd.get("rises") or []:
            if not (isinstance(row, list) and len(row) >= 3 and row[0] in LETTER and row[2] in ("stated", "implied")):
                continue
            d = LETTER[row[0]]
            t = (r["exs"].get(d) or [None])[0]
            if i not in floors or t not in floors:
                continue
            dh = floors[t] - floors[i]
            g = row[1]
            if (g in ("+", "++") and dh < -STOREY / 2) or (g in ("-", "--") and dh > STOREY / 2) or (g == "=" and abs(dh) > STOREY):
                out[i].append("reading rises %s %s, bake %+.1f" % (row[0], g, dh))
        for row in rd.get("features") or []:
            if isinstance(row, list) and len(row) >= 4 and row[0] == "blocked" and row[1] in LETTER and row[3] == "stated" \
                    and str(row[2]) in HINT_BLOCKED:
                d = LETTER[row[1]]
                if r["exs"].get(d) and exit_rule.is_exit(r["xf"].get(d, set())) and not ({"CLIMB", "DOOR"} & r["xf"].get(d, set())):
                    out[i].append("reading blocked %s by %s, the map walks it" % (row[1], row[2]))
    ext = ctx.get("z", {})
    for i, rd in ctx["readings"].items():
        v = (rd.get("verdicts") or {}).get("elevation")
        if isinstance(v, list) and v and i in ext and v[1] in ("stated", "implied"):
            if v[0] in ("peak", "high") and ext[i] < -1.0 or v[0] in ("pit", "low", "sunken") and ext[i] > 1.0:
                out[i].append("reading elevation %s, bake floor z %+.1f in its area" % (v[0], ext[i]))
    for key, room in ctx["features"].items():
        i = room["id"]
        by_side = collections.defaultdict(set)
        for e in room.get("features") or []:
            by_side[e["side"]].add((e["kind"], e.get("way")))
            if e.get("trust") == "doubted":
                out[i].append("sides reading doubts %s %s" % (e["kind"], e["side"]))
            if e["kind"] in ("cliff", "drop") and e.get("trust") == "sure" and e["side"] in LETTER and i in sides:
                k = sides[i]["nesw".index(LETTER[e["side"]])] if len(sides[i]) == 4 else ""
                t = (mm[i]["exs"].get(LETTER[e["side"]]) or [None])[0] if i in mm else None
                if k == "F" and (t not in floors or abs(floors[t] - floors.get(i, 0)) < 1.0):
                    out[i].append("words %s %s, the bake draws it flat" % (e["kind"], e["side"]))
        for side, kinds in by_side.items():
            ways = {w for k, w in kinds if k in ("cliff", "drop")}
            if "up" in ways and "down" in ways:
                out[i].append("a wall up and a drop down on %s" % side)
    return {i: v for i, v in out.items() if i in mm}


def sel_unsure_land(ctx):
    """A land-shaping feature (cleft, cliff, drop, ledge, pass) we would bake but are not sure of: one source, doubted, or
    only the regex."""
    out = collections.defaultdict(list)
    for key, room in ctx["features"].items():
        for e in room.get("features") or []:
            if e["kind"] in LAND and e.get("trust") in ("candidate", "doubted"):
                out[room["id"]].append("%s %s %s (%s)" % (e["trust"], e["kind"], e["side"], e["source"]))
        for h in room.get("unconfirmed") or []:
            if h["kind"] in LAND:
                out[room["id"]].append("regex only %s %s" % (h["kind"], h["side"]))
    return {i: v for i, v in out.items() if i in ctx["mm"]}


def sel_single_extreme(ctx):
    """One source alone proposes something big: a land feature of 10 units (about 33 feet) or more, or a pass, with no
    second source; or a floor that stands out in its area (|z| >= 2) with no word of a wall, drop or cleft at all."""
    out = collections.defaultdict(list)
    worded = set()
    for key, room in ctx["features"].items():
        for e in room.get("features") or []:
            if e["kind"] in LAND:
                worded.add(room["id"])
            big = max([v for k, v in (e.get("size") or {}).items() if k in ("h", "d")] or [0])
            if e["kind"] in LAND and not e.get("also") and e["source"] not in ("hand", "exit") and (big >= 10 or e["kind"] == "pass"):
                out[room["id"]].append("%s %s %.0f units from %s alone" % (e["kind"], e["side"], big, e["source"]))
    for i, z in ctx.get("z", {}).items():
        if abs(z) >= 2.0 and i not in worded:
            out[i].append("floor z %+.1f and no word of a wall or drop" % z)
    return {i: v for i, v in out.items() if i in ctx["mm"]}


def sel_danger(ctx):
    """The land can hurt here: a way to a deathtrap (its entrance is marked, the land beside it matters), a FALL or DAMAGE
    exit, a reading's hazard of a fall or of drowning."""
    mm, rmm, out = ctx["mm"], ctx["rmm"], collections.defaultdict(list)
    dt = {i for i, r in rmm.items() if "DEATHTRAP" in r["load"]}
    for i, r in mm.items():
        for d, targets in r["exs"].items():
            if not exit_rule.is_exit(r["xf"].get(d, set())):
                continue
            if any(t in dt for t in targets):
                out[i].append("%s leads to a deathtrap" % d)
            for f in ("FALL", "DAMAGE"):
                if f in r["xf"].get(d, set()):
                    out[i].append("%s exit %s" % (f.lower(), d))
    for i, rd in ctx["readings"].items():
        for row in rd.get("features") or []:
            if isinstance(row, list) and len(row) >= 4 and row[0] == "hazard" and isinstance(row[2], dict) \
                    and row[2].get("what") in ("fall", "drowning", "drown", "water") and row[3] in ("stated", "implied"):
                out[i].append("hazard %s %s %s" % (row[2].get("what"), row[2].get("severity") or "", row[2].get("toward") or ""))
    return {i: sorted(set(v)) for i, v in out.items() if i in mm and i not in dt}


STRONG_SIDE = {"sheer_cliff", "chasm", "gorge", "ledge", "scree"}
STRONG_FEATURE = {"cleft", "ledge", "overhang", "spire", "arch", "cave_mouth"}
# what runs on past a room (step two reads its neighbours); a point feature (an overhang, an arch, a spire, a cave
# mouth) sits in one room: its neighbours were silent in step two of the pilot (0 of 5 overhangs), so they are not read
RUNS_ON = {"sheer_cliff", "chasm", "gorge", "ledge", "scree", "cleft"}
NEAR_GRID = 1                   # cells round a finding, on its own level, besides the rooms its exits reach


def findings(ctx):
    """{room id: [what]}: what a stored sides reading found that would change the map: a sheer cliff, chasm, gorge,
    ledge or scree at the room's own edge where the bake draws no cliff or steep side there (or up/down, or not a
    compass side), and the land features a mesh or the bake would make (cleft, ledge, overhang, spire, arch, cave
    mouth) here or next."""
    out = collections.defaultdict(list)
    for i, sr in ctx["sides_read"].items():
        baked = ctx["sides"].get(i, "")
        for r in sr.get("sides") or []:
            if r.get("where") != "here" or r.get("kind") not in STRONG_SIDE:
                continue
            letter = LETTER.get(r["side"])
            k = baked["nesw".index(letter)] if letter and len(baked) == 4 else ""
            if k not in ("C", "T"):
                out[i].append("%s %s %s (bake %s)" % (r["side"], r["kind"], r.get("sense") or "", k or "-"))
        for f in sr.get("features") or []:
            if f.get("kind") in STRONG_FEATURE and f.get("where") in ("here", "next"):
                out[i].append("feature %s %s" % (f["kind"], f.get("side") or "here"))
    return out


def sel_near_finding(ctx):
    """Step two (the user, 2026-10-20): when a reading finds something that would change the map, read a few rooms
    round it to firm the finding up: the rooms its exits reach and the rooms in the cells round it on its level
    (NEAR_GRID), unread ones only. Empty until sides readings are stored; grows after each run."""
    mm, out = ctx["mm"], collections.defaultdict(list)
    at = collections.defaultdict(list)
    for i, r in mm.items():
        at[(r["x"], r["y"], r["z"])].append(i)
    for i, what in findings(ctx).items():
        what = [w for w in what if any(k in w.split() for k in RUNS_ON)]
        r = mm.get(i)
        if not what:
            continue
        if r is None:
            continue
        near = {t for ts in r["exs"].values() for t in ts if t in mm}
        for dx in range(-NEAR_GRID, NEAR_GRID + 1):
            for dy in range(-NEAR_GRID, NEAR_GRID + 1):
                near.update(at.get((r["x"] + dx, r["y"] + dy, r["z"]), ()))
        for j in near - {i}:
            if j not in ctx["read"]:
                out[j].append("near %d %s: %s" % (i, mm[i]["name"][:30], "; ".join(what[:2])))
    return dict(out)


SELECTORS = {
    "regex": ("the description has a feature word no reading or flag backs", sel_regex),
    "reading_hint": ("the room reading has a side row worth a look, or a feature on one source alone", sel_reading_hint),
    "updown": ("the room has a way up or down", sel_updown),
    "height_extreme": ("the bake's floor stands out in its area (|z| >= 2), or the reading says peak, pit or sunken", sel_height_extreme),
    "height_jump": ("a jump to a neighbour: the bake's floors a storey apart or a baked cliff/steep side; the reading's steep rise (++/--) or storeys 2 apart", sel_height_jump),
    "contradiction": ("two things we hold disagree (reading against bake, wall against drop, words against flat land, the sides reader against an entry)", sel_contradiction),
    "unsure_land": ("a cleft, cliff, drop, ledge or pass we would bake on one source, doubted, or from the regex only", sel_unsure_land),
    "single_extreme": ("one source alone proposes a big feature (10 units or a pass), or the floor stands out with no word for it", sel_single_extreme),
    "danger": ("the land can hurt: a way to a deathtrap, a FALL or DAMAGE exit, a fall or drowning hazard", sel_danger),
    "near_finding": ("step two: next to a room whose sides reading found something that would change the map", sel_near_finding),
}
# the pilot (docs/tasks/archive/height-field/sides-pilot-2026-10-20.md): regex and reading hints found the most; up/down the least
WEIGHT = {"regex": 1.0, "reading_hint": 1.0, "updown": 0.5, "height_extreme": 0.75, "height_jump": 0.75,
          "contradiction": 1.5, "near_finding": 2.0, "unsure_land": 1.25, "single_extreme": 1.25, "danger": 1.0}
# the pool to read now: rooms with one of these, unread, by score
NOW = ("near_finding", "contradiction", "unsure_land", "single_extreme", "danger", "regex", "reading_hint")
# importance groups (the user, 2026-10-20: "most important, less important, non important"), by what a reading there
# would change; the first that fits wins:
#   A1  would settle a change of the land: two sources disagree, one source alone claims something big, or step two
#   A2  an unsure land feature (one source, doubted, regex only), or land words with a height or up/down reason
#   B   words of dressing (boulders, thickets, ruins), other reading hints, danger: an error there is cheap
#   C   only a number stands out (a height jump or extreme, a way up or down) and no word says anything
GROUPS = ("A1", "A2", "B", "C")
LAND_WORD = re.compile(r"\b(cliffs?|drop|cleft|ledge|pass|chasm|ravine|gorge|precipice|escarpment|scarp|rock_wall|edge|crevasse|fissure)\b")


def group(reasons):
    have = set(reasons)
    if have & {"contradiction", "single_extreme", "near_finding"}:
        return "A1"
    land_words = any(LAND_WORD.search(str(x)) for k in ("reading_hint", "regex") for x in reasons.get(k) or [])
    if "unsure_land" in have or (land_words and have & {"height_jump", "height_extreme", "updown", "danger"}):
        return "A2"
    if have & {"regex", "reading_hint", "danger"}:
        return "B"
    return "C"


def context(map_path, readings_dir):
    import gzip
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    from bake.facts import terrain_facts as tf
    mm = pandora_survey.load_mmapper(map_path)
    keys = room_keys.overlay_keys(mm)
    rkeys = room_keys.overlay_keys(mm)
    readings = tf.load_readings(mm, readings_dir)
    fpath = os.path.join(ROOT, "data", "world", "features.json.gz")
    features = json.load(gzip.open(fpath, "rt"))["rooms"] if os.path.exists(fpath) else {}
    heights = json.load(open(os.path.join(ROOT, "data", "world", "heights.json")))["rooms"]
    floors = {int(k): v["floor"] for k, v in heights.items()}
    sides = {int(k): v.get("sides", "") for k, v in heights.items()}
    from bake.inputs import room_reading as rr
    rmm = rr.load(map_path)
    z = {}
    by_area = collections.defaultdict(list)
    for i, f in floors.items():
        if i in mm:
            by_area[mm[i]["area"]].append((i, f))
    for area, rows in by_area.items():
        if len(rows) >= 8:
            vals = [f for _, f in rows]
            mu, sd = statistics.mean(vals), statistics.pstdev(vals) or 1.0
            z.update({i: (f - mu) / sd for i, f in rows})
    read, sides_read = {}, {}
    sides_dir = os.path.join(readings_dir, "sides")
    if os.path.isdir(sides_dir):
        index = {k: i for i, k in rkeys.items()}
        for name in sorted(os.listdir(sides_dir)):
            if name.endswith(".jsonl.gz"):
                for line in gzip.open(os.path.join(sides_dir, name), "rt"):
                    r = json.loads(line)
                    i = index.get(r.get("key"))
                    if i is not None and r.get("text_hash") == rr.text_hash(rmm, i):
                        read[i] = (r.get("reader") or {}).get("prompt")
                        sides_read[i] = r
    return {"mm": mm, "keys": keys, "rkeys": rkeys, "readings": readings, "features": features, "floors": floors,
            "sides": sides, "read": read, "rmm": rmm, "z": z, "sides_read": sides_read}


def build(ctx, indoors=False):
    rooms = {}
    counts = {}
    for name, (what, fn) in SELECTORS.items():
        got = fn(ctx)
        n = 0
        for i, detail in got.items():
            r = ctx["mm"][i]
            if not indoors and r["terrain"] in ("INDOORS", "CITY"):
                continue
            room = rooms.setdefault(i, {"id": i, "name": r["name"], "area": r["area"], "terrain": r["terrain"], "reasons": {}})
            room["reasons"][name] = detail
            n += 1
        counts[name] = {"what": what, "rooms": n}
    for i, room in rooms.items():
        room["score"] = round(sum(WEIGHT[n] for n in room["reasons"]), 1)
        room["group"] = group(room["reasons"])
        room["read"] = ctx["read"].get(i)
    return rooms, counts


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--readings", default=os.path.join(ROOT, "data", "world", "readings"))
    ap.add_argument("--out", default=None, help="write the layer (data/world/reading_targets.json)")
    ap.add_argument("--reasons", default="", help="only rooms with one of these reasons")
    ap.add_argument("--areas", default="", help="only these areas (MMapper area names, case-insensitive, comma-separated)")
    ap.add_argument("--unread", action="store_true", help="only rooms no stored sides reading covers")
    ap.add_argument("--indoors", action="store_true", help="keep INDOORS and CITY rooms")
    ap.add_argument("--keys-out", default=None, help="write the selection's room-reading keys, one a line")
    ap.add_argument("--group", default="", help="only rooms of these importance groups (A1, A2, B, C; comma-separated)")
    ap.add_argument("--min-score", type=float, default=0.0, help="with --pool: only rooms of at least this score")
    ap.add_argument("--pool", action="store_true", help="the pool to read now: unread rooms with a reason of NOW, by score")
    ap.add_argument("--sample-per-reason", type=int, default=0, help="at most N rooms per reason (random, --seed)")
    ap.add_argument("--seed", type=int, default=20261020)
    a = ap.parse_args(argv)
    ctx = context(a.map, a.readings)
    rooms, counts = build(ctx, a.indoors)
    for name, c in counts.items():
        print("%-15s %6d  %s" % (name, c["rooms"], c["what"]))
    print("%-15s %6d  rooms with any reason (%d read already)" % ("all", len(rooms), sum(1 for r in rooms.values() if r["read"])))
    combos = collections.Counter(len(r["reasons"]) for r in rooms.values())
    print("reasons a room:", dict(sorted(combos.items())))
    for g in GROUPS:
        rs = [r for r in rooms.values() if r["group"] == g]
        print("group %-3s %6d rooms, %6d unread" % (g, len(rs), sum(1 for r in rs if not r["read"])))
    if a.out:
        layer = {"schema": 1, "made": datetime.date.today().isoformat(), "generated_by": "tools/reading_targets.py",
                 "map": map_seed.file_name(a.map), "reasons": counts,
                 "rooms": {ctx["keys"][i]: rooms[i] for i in sorted(rooms)}}
        with open(a.out, "w") as fh:
            fh.write('{"schema": 1, "made": %s, "generated_by": "tools/reading_targets.py", "map": %s,\n"reasons": %s,\n"rooms": {\n'
                     % (json.dumps(layer["made"]), json.dumps(layer["map"]), json.dumps(counts)))
            items = list(layer["rooms"].items())
            for n, (k, r) in enumerate(items):
                fh.write("%s: %s%s\n" % (json.dumps(k), json.dumps(r, sort_keys=True, separators=(",", ":")), "," if n + 1 < len(items) else ""))
            fh.write("}}\n")
        print("-> %s (%d rooms)" % (a.out, len(rooms)))
    if a.keys_out:
        want = set(x for x in a.reasons.split(",") if x)
        areas = set(x.strip().lower() for x in a.areas.split(",") if x.strip())
        pick = [i for i, r in sorted(rooms.items()) if (not want or want & set(r["reasons"]))
                and (not areas or r["area"].lower() in areas) and (not a.unread or not r["read"])
                and (not a.group or r["group"] in a.group.split(","))]
        if a.pool:
            pick = sorted((i for i in pick if not rooms[i]["read"] and set(NOW) & set(rooms[i]["reasons"])
                           and rooms[i]["score"] >= a.min_score),
                          key=lambda i: (-rooms[i]["score"], i))
        if a.sample_per_reason:
            rnd, chosen = random.Random(a.seed), []
            for name in (want or SELECTORS):
                have = [i for i in pick if name in rooms[i]["reasons"] and i not in chosen]
                chosen += rnd.sample(have, min(a.sample_per_reason, len(have)))
            pick = sorted(chosen)
        with open(a.keys_out, "w") as fh:
            fh.write("".join(ctx["rkeys"][i] + "\n" for i in pick))
        scores = collections.Counter(rooms[i]["score"] for i in pick)
        print("score of the picked rooms:", dict(sorted(scores.items(), reverse=True)))
        print("-> %s (%d keys)" % (a.keys_out, len(pick)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
