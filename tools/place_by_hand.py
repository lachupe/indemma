#!/usr/bin/env python3
"""Writes a batch of hand placements into the shipped hand layer, data/overlays/layout_hand.json, from a spec file.

A one-off helper for placements the user asked for by hand (TODO FIX.49-59, the Grey Havens, 2026-10-03), kept for
the map-wide pass of FIX.52. Nothing of it runs at load time: what it writes are ordinary hand lines (`position`,
`size`, spaces with `origin: hand` and an `evidence`), which the layout reads as any other.

    tools/place_by_hand.py apply tools/place_by_hand/grey_havens.json [SPEC ...] [--overlay=EMPTY.json] [--dry-run] [--force]
    tools/place_by_hand.py check SPEC... [--logs=FOLDER]     # all on one layout; FOLDER gets check-<spec>.log for each
    tools/place_by_hand.py check --drift [SPEC]      # every spec of tools/place_by_hand/ (or SPEC): where it and the layer disagree
    tools/place_by_hand.py check --kinds             # hand spaces whose family and icon disagree (the icon wins), placement words no field carries (FIX.797 step 4)
    tools/place_by_hand.py move ROOM --to=X,Y[,Z] --evidence=WORDS --carry=ID,..|all --keep=ID,.. --drop=ID,.. [--dry-run]
                                                     # tools/hand_move.py: each tie to the room decided, or refused

The layer is overlay schema 4 (FEAT.83, src/shared/map/space_schema.gd): a room's line in the world is its `position`, in a
space its `local` ({"space": the space's id, "at", "was"}), a size made in a space says `"in": "local"`; a space names
its main way as `front` ("<outside room> <direction>") and keeps what a hand says of its Portals under `portals`, the
front's `at` absolute in cells of the frame round it. A spec says rooms as before (`frame`, `at`, `was`, `size`) and its
spaces in schema 4; `apply` writes the layer's shape. A spec space still in schema 3 (`anchor`, a `footprint` measured
from the anchor's middle, `outside`) is converted as it is written: the footprint's `at` made absolute round the anchor
room's middle as the shipped layers lay it out after the apply (tools/place_by_hand_probe.gd).

The spec (JSON; tools/place_by_hand/grey_havens.json is a whole one):

    {"name": "grey-havens",                       # tags every line it writes, so a later apply replaces them
     "who": "the user, 2026-10-03",               # added to every evidence
     "rooms": [{"room": "map:1692", "frame": "patch:mume:10231973", "at": [44.25, -90, 0], "size": [0.5, 1],
                "evidence": "..."},
               {"room": "map:1608", "frame": "stack:map:1608", "at": [47.25, -85, 0], "size": [0.5, 1],
                "evidence": "..."}],
     "spaces": {"stack:map:1773": {"rooms": ["map:1773", "map:17877"], "display": "miniature",
                                   "anchor": {"room": "map:1747", "side": "east", "to": "map:1773"}, "evidence": "..."},
                "house:map:1773": {"state": "rejected", "evidence": "..."}},
     "watch": [1747]}                             # more rooms `check` looks at

A room line's `drop` ({field: the value it holds}) takes that field out of the layer's line, where it holds exactly that value; any other
value is newer work, kept and listed "refused". The spec that stated the field keeps its statement: its plain re-apply reads the field as taken
out by hand (FIX.256) and does not write it again; `--force` would.

`map:<adra id>` anywhere (a room, an anchor, inside a space's or a frame's id) is written as the key the overlay files
use: mume:<server id>, else mm:<id> (stable_keys()). A room's `at` is the middle of its
rectangle in cells of the frame, and its storey; `size` its width east and depth north (the layer is schema 2, which
grows a sized room east and north from its `at`: the tool writes the `at` that gives the middle asked for). A spec
needs no `was` nor `queries` (FIX.501; older specs still state them, and they are ignored with a note): `was` is the room's base, read from the layout (tools/place_by_hand_probe.gd `base`:
RoomPositions.base_cell(), the base the editor writes and the layout checks a line against), in the frame its lines
are read in (a miniature's own, though it is drawn in the frame round it), which must be the spec's `frame`. A `was`
a spec gave by hand was the room's drawn place or its line's old `at`, and left the line lost at once. `apply` first
takes out what an earlier apply of the same spec wrote (evidence ending with the spec's tag), writes the spaces, then
reads the bases; once written, any room of the map newly lost (but those of data/lost_places_known.json) or newly standing
on another, and a room of the spec in either, puts the layer back as it was and exits 1, naming both rooms, their cells and
the spec that placed each (tools/hand_conflicts.py, FIX.2523; tests/hand_edits_hold_smoke.gd's rule); so
does a line that separates two rooms whose exit met on the map where the layer did not already keep them apart
(guard(), tools/hand_exits_meet.py, MAPEDIT.1432: move the neighbour with them). A `--dry-run` writes nothing and exits 1
on the same separated exits; lost lines and clashes it cannot see, since those are judged on the written layer.
`check` (tools/place_by_hand_probe.gd, the shipped layers alone) prints each room's rectangle, frame, the space
and storey of it it is in, its stale and lost lines (a place data/lost_places_known.json names is said as KNOWN LOST and
not counted, as apply's guard does), and every exit whose two rooms do not meet across the side or over and
under, and every hand space entry of the shipped layers that binds no room of the map (UNBOUND, FIX.660: one asking for
a rules' space by an id the rules no longer find, or whose `rooms` the map lacks); it exits 1 where any is found.

A re-apply never drops newer hand work (FIX.256). The one rule is `refuses()`: an entry the layer holds, which the spec
would change, is the spec's own only while its evidence ends with the spec's tag (what a hand note or another tool
wrote does not) and holds no field the spec does not write (a hand note's addition); a field without evidence (`fields`)
is the spec's own only while it equals what the spec writes; an entry the layer lacks, where it still carries this
spec's tag elsewhere, was taken out by a hand since -- unless no apply of the spec wrote it (FIX.407: the list of what
its applies wrote, tools/place_by_hand/applied/<name>.json): an entry new to an applied spec is added, without --force.
An entry a hand took out is never put back, with --force either: a removal carries no date to be older than the spec.
Any other such entry is kept as it is and listed ("refused"); `--force` takes them, but only from older work
(FIX.560, newer(): an entry holding foreign hand work, another spec's line or a hand note, dated the spec's `who` day or
later, stays and is listed "refused ... (newer: DATE)"; an older spec re-applied in a package once gave a castle keep and
two models back to lines of 2026-11-07). So is every field the layer holds and
the spec no longer states (a line or space of its tag the spec dropped, a field it does not say): put back and listed
"(dropped)". A spec's space line edits only the keys it names (FIX.681): `remove`/`add` change the room list, its
`evidence` is appended to the held one (a line already there is not added twice), every other key the line does not
name is kept; `"replace": true` on the line writes the whole record as stated. An apply that would still drop a
space's display or front or shorten its evidence without `replace` exits 1 naming the space. `into` of a space is kept where the spec states the same `front` and none of its own. `check --drift
[SPEC]` lists, for every spec of tools/place_by_hand/, the entries where layer and spec disagree (`was` aside). PLACE_BY_HAND_LAYER names another
layer file (a copy to try on).

Lessons for the map-wide pass (FIX.52 and docs/tasks/town-placement/DESIGN.md):
- A room up or down stacked on a storey of an instance stands over its room but is drawn only with the body on that
  storey; the look the user wants (the Fishnet Reception) is a storey of a miniature in place: a `stack:` space of
  the lower room with its rooms up and down, anchored on a neighbour outside it. A street room may be the lower room.
- Space ids must not be a found.json id (the hand entry merges into the rule's); reject the rule space that holds an
  upper room alone (way-entered spaces over the stairwell's corner spot), or the room is claimed twice.
- A `position` is dropped as stale when its `frame` no longer matches (and listed lost where its base moved): apply the spec again after anything that
  moves the rooms' frame (a space added or rejected, found.json's rules run again). A room taken into a new space has
  no position in the old frame any more: say its lines in the space's frame.
- Half and quarter cells: the rooms meet where their rectangles' sides touch, so sizes of 0.5 or 0.25 in one cell join
  as the full cells did; the probe checks it.
"""

import contextlib
import copy
import io
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.shared import map_seed  # noqa: E402
import space_numbers  # noqa: E402  (a new space's number, FEAT.106)
import hand_conflicts  # noqa: E402
import hand_exits_meet  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402  (the laid-out form of an entry, ARCH.30)
from tools.hand_room_lines import HAND_PATH, OWNER, room_lines, room_size, tag_of

ROOT = store_paths.ROOT
LAYER = os.environ.get("PLACE_BY_HAND_LAYER") or os.path.join(ROOT, HAND_PATH)
# A cell is this many room units across (a schema-3 footprint's `at` and `size` are in units, a Portal's in cells).
from bake.shared.grid import CELL_UNITS as UNITS  # noqa: E402  (FIX.800: the one home)
MAP = store_paths.map_path()


# The fields a space or room line carries that no spec states and that --force leaves alone (retired Pandora's, now
# plain hand-layer fields, FIX.270); a forced apply takes the geometry a hand added to the spec's own entry, not these.
DESCRIPTIVE = frozenset({"rooms", "note", "floor", "name", "number", "family", "title", "description", "tags"})


# What each spec's applies have written (FIX.407): tools/place_by_hand/applied/<name>.json, a sorted list of "spaces <id>" and
# "rooms <room> <field>" in the spec's own ids. An entry the layer lacks is a hand's removal only where an apply wrote it;
# one no apply wrote is new to the spec and is added. Without the file (a spec applied before FIX.407 and not yet listed),
# every entry is taken as written, FIX.256's rule as before. PLACE_BY_HAND_APPLIED names another folder (the tests).
APPLIED = os.environ.get("PLACE_BY_HAND_APPLIED") or os.path.join(ROOT, "tools", "place_by_hand", "applied")


def stated(spec):
    """The entries `spec` writes, in its own ids: its spaces, and per room line the fields room_lines() and the rest write."""
    found = {"spaces %s" % id for id in spec.get("spaces", {})}
    for move in spec.get("rooms", []):
        if "room" not in move:  # a line apply cannot write (grey_havens_city.json's three without a room)
            continue
        fields = list(move.get("fields", {})) + list(move.get("drop", {}))
        if "at" in move:
            fields.append("local" if move.get("frame") else "position")
        if "size" in move:
            fields.append("size")
        found.update("rooms %s %s" % (move["room"], field) for field in fields)
    return found


def written_by(spec):
    """The entries earlier applies of `spec` wrote (APPLIED), None where they are not listed."""
    path = os.path.join(APPLIED, spec["name"] + ".json")
    if not os.path.exists(path):
        return None
    with open(path) as handle:
        return set(json.load(handle))


def note_written(spec, before):
    """Adds what `spec` states to the entries its applies wrote (`before`, None for none listed)."""
    os.makedirs(APPLIED, exist_ok=True)
    with open(os.path.join(APPLIED, spec["name"] + ".json"), "w") as handle:
        json.dump(sorted((before or set()) | stated(spec)), handle, indent=0)
        handle.write("\n")


# A date in a spec's `who` or a line's evidence (2026-11-16).
DATE = re.compile(r"\b(20\d\d-\d\d-\d\d)\b")
_WHO_DATES = {}


def newest(text):
    """The newest date `text` names, "" for none."""
    return max(DATE.findall(str(text)), default="")


def spec_date(spec):
    """When the user asked for what `spec` writes: the newest date of its `who` ("" for none)."""
    return newest(spec.get("who", ""))


def who_dates():
    """Each spec of tools/place_by_hand/ by name: its spec_date()."""
    if not _WHO_DATES:
        for name in sorted(os.listdir(SPECS)):
            if name.endswith(".json"):
                try:
                    with open(os.path.join(SPECS, name)) as handle:
                        spec = json.load(handle)
                except ValueError:
                    continue
                if isinstance(spec, dict) and "name" in spec:
                    _WHO_DATES[spec["name"]] = spec_date(spec)
    return _WHO_DATES


def evidences(value):
    """Every `evidence` text `value` holds, at any depth."""
    if isinstance(value, list):
        return [text for item in value for text in evidences(item)]
    if not isinstance(value, dict):
        return []
    return ([str(value["evidence"])] if "evidence" in value else []) + \
        [text for key, item in value.items() if key != "evidence" for text in evidences(item)]


def evidence_date(text):
    """When the work an evidence records was asked for: a line a spec wrote (its evidence ends with the spec's tag) dates
    from that spec's `who`; any other text (a hand note, another tool, a spec's line a hand note was added to) from the
    newest date it names."""
    owner = OWNER.search(text)
    return (who_dates().get(owner.group(1)) if owner else "") or newest(text)


def newer(before, after, spec):
    """The one rule of --force (FIX.560): the date of the foreign hand work the layer's `before` holds where it is the same
    day as `spec` or later, else None. Foreign is every evidence of `before` (at any depth) that is not the spec's own: one
    that neither ends with its tag nor is written again in `after`. A forced apply takes what refuses() names only from
    work older than the spec, or undated; an older spec never takes a newer line back (2026-11-18: hand-20261107-greyflood,
    re-applied in two packages, gave the castle keep, the tree trunk and the termite lair back their lines of 11-07), and
    a same-day one is a conflict for a hand, kept and listed."""
    tag, own = tag_of(spec), set(evidences(after))
    held = max((evidence_date(text) for text in evidences(before) if not text.endswith(tag) and text not in own), default="")
    return held if held and held >= spec_date(spec) else None


def refuses(before, after, tag, applied):
    """FIX.256, the one rule: whether writing `after` over the layer's `before` would drop what the spec does not own.
    Nothing there, or nothing changed: no. A value with evidence is the spec's while that evidence ends with its tag
    and it holds no field (at any depth) that `after` lacks, a hand note's addition (grow, frame, portals); one without
    evidence is not told apart, so any change to it is refused. What the layer cannot record, a hand's new number in a
    field the spec writes, is the spec's to overwrite. An entry the layer does not hold is the spec's to add, unless the
    layer already carries this spec's tag (`applied`): then a hand removed it since."""
    if before is None:
        return applied
    if before == after:
        return False
    if isinstance(before, dict) and "evidence" in before:
        return not str(before["evidence"]).endswith(tag) or adds_fields(before, after)
    return True


# Who chose a model line of the hand layer (FIX.797 H1, ADR 0232): the closed list. The hand layer holds the user's choices only; a model a rule
# chose lives in the house census (tools/house_waves.py write_census()). write_layer() refuses a model line without an answer.
MODEL_FIELDS = ("model", "house_model", "stairwell_model", "way_models")
WHO_TEXTS = ("evidence", "note", "hand")
WHO_TICKET = re.compile(r"\b(?:MAPEDIT|FIX)\.\d+")
WHO_USER = re.compile(r"\bthe user\b")
WHO_RULE = re.compile(r"by rule|FEAT\.271 (?:wave|pilot)|the census's model|FIX\.797 step 2|tools/house_(?:waves|spaces)\.py")


def names_a_model(line):
    """Whether a hand line names a model: a room's `house_model` path, a space's `model`, `stairwell_model`, `way_models`, or a portal's `model`
    (a space's `house_model: true` only says it is drawn as a building: no model)."""
    if not isinstance(line, dict):
        return False
    if any(line.get(field) for field in MODEL_FIELDS if not (field == "house_model" and line.get(field) is True)):
        return True
    return any(isinstance(portal, dict) and portal.get("model") for portal in (line.get("portals") or {}).values())


def who_chose(line):
    """Who chose the model a hand line names, from the closed list: its `by` (`hand`, a MAPEDIT or FIX id, `the user`), else the first MAPEDIT
    or FIX id its evidence, note or hand text names, else "the user" where it quotes the user; None for a line whose words name a rule's
    choice (the waves' "by rule", the census's model) whatever else they say, or that names none of the list."""
    text = " ".join(str(line.get(key) or "") for key in WHO_TEXTS)
    if WHO_RULE.search(text):
        return None
    by = str(line.get("by") or "")
    if by == "hand" or by == "the user" or WHO_TICKET.fullmatch(by):
        return by
    ticket = WHO_TICKET.search(text)
    if ticket:
        return ticket.group(0)
    return "the user" if WHO_USER.search(text) else None


def sign_models(layer, spec, keys):
    """The lines `spec` wrote that name a model and say no person's choice take the spec's own (`by`): a MAPEDIT or FIX id its name, `who`
    or the line's evidence names, else "the user" where its `who` is the user's. A spec that is neither leaves them unsigned, and
    write_layer() refuses it: a rule's model goes in the census (FIX.797 H1)."""
    said = " ".join(str(spec.get(key) or "") for key in ("name", "who"))
    lines = [layer.get("rooms", {}).get(keys.get(move["room"][4:])) for move in spec.get("rooms", []) if str(move.get("room", "")).startswith("map:")]
    lines += [layer.get("spaces", {}).get(space_id(id, keys)) for id in spec.get("spaces", {})]
    for line in lines:
        if not names_a_model(line) or who_chose(line) is not None:
            continue
        ticket = WHO_TICKET.search(said + " " + " ".join(str(line.get(key) or "") for key in WHO_TEXTS))
        if ticket:
            line["by"] = ticket.group(0)
        elif WHO_USER.search(str(spec.get("who") or "")):
            line["by"] = "the user"


def unsaid_models(layer):
    """["rooms KEY" | "spaces ID"] of the lines of `layer` that name a model with no answer to who_chose()."""
    return ["%s %s" % (section, key) for section in ("rooms", "spaces") for key, line in sorted((layer.get(section) or {}).items())
            if names_a_model(line) and who_chose(line) is None]


RULE_FIELDS = {"rooms": ("house_in_place",)}


def rule_fields(layer):
    """["rooms KEY FIELD"] of the lines of `layer` holding a field only a rule writes (RULE_FIELDS: a building's in-place flag,
    tools/house_spaces.py place_in_place())."""
    return ["%s %s %s" % (section, key, field) for section, fields in RULE_FIELDS.items() for key, line in sorted((layer.get(section) or {}).items())
            if isinstance(line, dict) for field in fields if field in line]


def adds_fields(before, after):
    """Whether `before` holds a dict key that `after` lacks, at any depth."""
    if not isinstance(before, dict):
        return False
    if not isinstance(after, dict):
        return True
    return any(key not in after or adds_fields(value, after[key]) for key, value in before.items())


def merged_space(held, written):
    """FIX.681: a spec's space line edits only the keys it names. `written` (the line as the layer stores it) over the
    record the layer holds: every key the line does not name is kept, and its `evidence` is appended to the held one (a
    line the held evidence already carries is not added twice). `into` follows the front: a different front drops the
    held one. A whole replace is the line's `replace: true` (not merged)."""
    if not isinstance(held, dict):
        return written
    out = dict(held)
    out.update(written)
    if "into" not in written and written.get("front", held.get("front")) != held.get("front"):
        out.pop("into", None)
    old, line = str(held.get("evidence", "")), written["evidence"]
    out["evidence"] = old if line in old else ("%s; %s" % (old, line) if old else line)
    return out


def lost_from_space(held, now):
    """What a space's record loses between `held` and `now` that no line may take without `replace`: its display or front,
    or any of its evidence (the held text must stay in the new one). [what]."""
    if not isinstance(held, dict) or not isinstance(now, dict):
        return []
    lost = [key for key in ("display", "front") if key in held and key not in now]
    if str(held.get("evidence", "")) not in str(now.get("evidence", "")):
        lost.append("evidence")
    return lost


def refuse_lost_spaces(before, layer, spec, keys, replaced):
    """Exits (the apply puts the layer back) naming each space of the spec whose record lost its display, front or evidence
    without a `replace` on its line (FIX.681: a line with only `remove` and `evidence` replaced Fornost Erain whole)."""
    wrong = []
    for id in spec.get("spaces", {}):
        key = space_id(id, keys)
        if key in replaced:
            continue
        lost = lost_from_space(before.get("spaces", {}).get(key), layer.get("spaces", {}).get(key))
        if lost:
            wrong.append("%s loses %s" % (key, ", ".join(lost)))
    if wrong:
        sys.exit("the apply would drop what the spec's space line does not name (FIX.681; a whole replace needs `\"replace\": true` "
                 "on the line):\n  " + "\n  ".join(wrong))


def keep_dropped(before, layer, whole=True, tag=None, only=None, replaced=()):
    """Puts back every field the layer held that this apply left out (a line the spec no longer states, a field of a
    space it does not say) and lists them: an apply never drops what the spec does not itself state. `whole` also puts
    back a space or room the apply left out altogether; `--force` (which takes the entries a spec's own lines replace)
    asks only for the fields of the entries that remain, and not those whose evidence ends with `tag` (the spec's own,
    which it dropped): a space's rooms, note, floor or name from a hand or an earlier tool (retired Pandora's, now plain
    hand-layer fields) are not the spec's to delete. `only`, where given, names the fields put back of the spec's own
    entries (a forced apply: DESCRIPTIVE, not the geometry a hand added to them, which --force takes); of an entry the
    spec lays over another's (its evidence not the spec's), every field the spec does not state is put back (FIX.593:
    forced applies dropped the catacomb `stairwell_model` at 4574 and the Dunland village's `front`). `replaced` names the
    spaces whose spec line says `replace`: written whole, nothing put back."""
    listed = []

    def own(value):
        return tag is not None and isinstance(value, dict) and str(value.get("evidence", "")).endswith(tag)

    for section in ("spaces", "rooms"):
        held = before.get(section, {})
        for id in sorted(held):
            now = layer.setdefault(section, {}).get(id)
            if section == "spaces":
                if id in replaced:  # a line that says `replace` is the whole record
                    continue
                if now is None:
                    if not whole:
                        continue
                    layer[section][id] = held[id]
                    listed.append("spaces %s (dropped)" % id)
                else:
                    for field in sorted(held[id]):
                        if field not in now and not (not whole and own(held[id][field])) \
                                and (only is None or field in only or not own(held[id])):
                            now[field] = held[id][field]
                            listed.append("spaces %s %s (dropped)" % (id, field))
                continue
            for field in sorted(held[id]):
                if (now is None and not whole) or (now is not None and field in now) or (not whole and own(held[id][field])) \
                        or (only is not None and field not in only and own(held[id][field])):
                    continue
                if now is None or field not in now:
                    layer[section].setdefault(id, {})[field] = held[id][field]
                    listed.append("rooms %s %s (dropped)" % (id, field))
    return listed


def load_layer():
    with open(LAYER) as handle:
        return json.load(handle)


def line(value):
    return json.dumps(value, ensure_ascii=False, separators=(", ", ": "), sort_keys=True)


def kept_blocks():
    """The text of every entry of a section as the file has it now, {(section, id): (value, lines)}, so that what
    this tool did not change is written back as it was, whatever way a hand or a tool laid it out."""
    blocks = {}
    with open(LAYER) as handle:
        lines = handle.read().split("\n")
    section = ""
    index = 0
    while index < len(lines):
        text = lines[index]
        if text.startswith("\t\"") and text.endswith("{") and not text.startswith("\t\t"):
            section = json.loads(text.strip()[:-1].rstrip().rstrip(":"))
        elif text.startswith("\t\t\"") and not text.startswith("\t\t\t") and not text.rstrip().endswith("{") and section:
            one = json.loads("{" + text.strip().rstrip(",") + "}")  # an entry on one line, as a space with one field is kept
            for id, value in one.items():
                blocks[(section, id)] = (value, [text])
        elif text.startswith("\t\t\"") and text.rstrip().endswith("{") and not text.startswith("\t\t\t"):
            id = json.loads(text.strip()[:-1].rstrip().rstrip(":"))
            end = index + 1
            while not (lines[end].startswith("\t\t}") and not lines[end].startswith("\t\t\t")):
                end += 1
            body = "\n".join(lines[index + 1:end])
            value = json.loads("{" + body + "}")
            blocks[(section, id)] = (value, lines[index:end + 1])
            index = end
        index += 1
    return blocks


def write_layer(layer):
    """As the file is kept: tabs, sections and entries sorted, one field of an entry a line; an entry this tool did
    not change keeps its text. Refused: a model line with no person's choice (unsaid_models()) and a rule's field (rule_fields()); both go in
    the house census (tools/house_waves.py write_census(), ADR 0232, ADR 0416)."""
    unsaid = unsaid_models(layer)
    if unsaid:
        raise SystemExit("place_by_hand: refused: these hand lines name a model and not a person's choice (a MAPEDIT or FIX id, the user's "
                         "words, `by`): %s" % ", ".join(unsaid[:10]))
    ruled = rule_fields(layer)
    if ruled:
        raise SystemExit("place_by_hand: refused: these hand lines hold a field only a rule writes (it goes in the house census "
                         "through tools/house_waves.py write_census()): %s" % ", ".join(ruled[:10]))
    kept = kept_blocks()
    out = ["{"]
    keys = sorted(layer)
    for index, key in enumerate(keys):
        value = layer[key]
        comma = "," if index < len(keys) - 1 else ""
        if isinstance(value, dict) and value and key in ("rooms", "spaces", "areas", "regions", "terrain"):
            out.append("\t%s: {" % json.dumps(key))
            ids = sorted(value)
            for at, id in enumerate(ids):
                entry = value[id]
                last = at == len(ids) - 1
                if (key, id) in kept and kept[(key, id)][0] == entry:
                    block = list(kept[(key, id)][1])
                    block[-1] = block[-1].rstrip().rstrip(",") + ("" if last else ",")
                    out.extend(block)
                    continue
                out.append(overlay_layer.layout_block(key, id, entry) + ("," if at < len(ids) - 1 else ""))
            out.append("\t}%s" % comma)
        else:
            out.append("\t%s: %s%s" % (json.dumps(key), line(value), comma))
    out.append("}")
    with open(LAYER, "w") as handle:
        handle.write("\n".join(out) + "\n")


def strip_own(layer, spec):
    """Takes out what an earlier apply of this spec wrote: lines and spaces whose evidence carries its tag (and no other
    spec's: a space a later spec amended stays)."""
    tag = tag_of(spec)
    for id in list(layer.get("spaces", {})):
        evidence = str(layer["spaces"][id].get("evidence", ""))
        # A space another spec made and this one only amended (its evidence names both) is not this spec's to take out.
        if evidence.endswith(tag) and evidence.count("(tools/place_by_hand.py, ") == evidence.count(tag):
            del layer["spaces"][id]
    for id in list(layer.get("rooms", {})):
        entry = layer["rooms"][id]
        for field in ("position", "local", "size"):
            if isinstance(entry.get(field), dict) and str(entry[field].get("evidence", "")).endswith(tag):
                del entry[field]
        if not entry:
            del layer["rooms"][id]


def bases(ids):
    """{map id: the room's base and the frame its lines are read in} (tools/place_by_hand_probe.gd `base`,
    `base_frame`: RoomPositions.base_cell(), the base the editor writes and the layout checks a line against)."""
    answer = probe(ids)
    return {id: {"base": room["base"], "frame": room["base_frame"]} for id, room in answer["rooms"].items() if "error" not in room}


KNOWN_LOST = os.path.join(ROOT, "data", "lost_places_known.json")


def known_lost(id, room):
    """Whether room `id` (map id; `room` as tools/place_by_hand_probe.gd gives it, with its overlay `key`) is one of the lost
    hand places data/lost_places_known.json names (FEAT.79: lost before the list was made, accepted by
    tests/hand_edits_hold_smoke.gd and tools/geo.gd lost until answered). The one rule here for which lost or stale line
    counts: guard() and check() both read it. check() counted the known ones (2026-12-04), so a spec that merely watched 37926
    A Damp Side Passage (a Moria reading line lost since 2026-10-24) failed bake1204b's preflight as if a base had moved."""
    with open(KNOWN_LOST) as handle:
        known = json.load(handle).get("rooms", {})
    return room.get("key") in known or id in known


def space_rooms(spec):
    """The map ids the spec's spaces list as theirs (`rooms`, `add`, as map:<id>)."""
    ids = set()
    for entry in spec.get("spaces", {}).values():
        for field in ("rooms", "add"):
            named(entry.get(field, []), ids)
    return ids


def dead_lines(spec, layer, keys, answer):
    """The lines take_out_dead() takes out, by what the probe `answer` says of the layer: [(room key, field, line in words)]."""
    tag, found = tag_of(spec), {}
    for id in sorted(space_rooms(spec), key=int):
        entry = layer.get("rooms", {}).get(keys.get(id, ""))
        if not isinstance(entry, dict):
            continue
        local = entry.get("local", {}).get("space", "") if isinstance(entry.get("local"), dict) else ""
        for line in answer["rooms"].get(id, {}).get("dead", []):
            field = line["field"]
            held = entry.get(field)
            if not isinstance(held, dict) or str(held.get("evidence", "")).endswith(tag):
                continue
            made_in = local if field == "local" or (field == "size" and held.get("in") == "local") else ""
            if made_in == line["frame"]:
                found.setdefault((keys[id], field), "rooms %s %s (made in %s: %s)" % (keys[id], field, line["frame"] or "the world", line["reason"]))
    return [(key, field, words) for (key, field), words in found.items()]


def take_out_dead(spec, layer, keys, layout):
    """FIX.593: a spec's space takes its rooms out of the frame their older lines were made in (MAPEDIT.854's Rivendell
    legend homes left nine places made in Rivendell and the Northern Entrance, FIX.52, listed lost on every load). Once
    the spaces are written, each line of the hand layer that the layout calls dead (tools/place_by_hand_probe.gd `dead`)
    for a room of the spec's spaces, made in a frame the room is no longer in and not the spec's own, is taken out, and
    listed. A line of another layer (the Pandora seed) is not this tool's to write. [(room key, field, line in words)]."""
    ids = space_rooms(spec)
    if not ids:
        return []
    taken = dead_lines(spec, layer, keys, layout(ids))
    for key, field, _words in taken:
        del layer["rooms"][key][field]
        if not layer["rooms"][key]:
            del layer["rooms"][key]
    if taken:
        write_layer(layer)
        print("took out %d older lines the spec's spaces leave dead:\n  %s" % (len(taken), "\n  ".join(line for _, _, line in taken)))
    return taken


def guard(spec, before=None, after=None, start=None):
    """The conflicts of the whole map once the spec is written (tools/hand_conflicts.py made(), FIX.2523): each room that stands on
    another or lost its hand place and did not in the layer `before` (`start`: the layer a move began from), and every one of a room the
    spec names or its spaces list; and each exit of those rooms that met on the map and the new lines separate (tools/hand_exits_meet.py,
    MAPEDIT.1432). Where found.json is older than the layers, or without `before`, the spec's own rooms alone, by the
    game's layout (probe_guard()). [line in words]."""
    ids = guard_rooms(spec)
    if before is None:
        return probe_guard(ids)
    found = separated_by(spec, before, after)
    for line in hand_conflicts.left_standing({hand_conflicts.HAND: start or before}, {hand_conflicts.HAND: after}):
        print("place_by_hand: WARNING: %s" % line, file=sys.stderr)
    try:
        conflicts = hand_conflicts.made({hand_conflicts.HAND: start or before}, {hand_conflicts.HAND: after}, ids)
    except hand_conflicts.NotAnswered as why:
        print("place_by_hand: only the spec's own rooms are asked for a clash or a lost place, the rest of the map is not: %s; then "
              "tools/hand_conflicts.py check --base=origin/main" % why, file=sys.stderr)
        return found + [line for line in probe_guard(ids) if line not in found]
    return found + hand_conflicts.lines(conflicts)


def write_asked(before, after):
    """The layers {path in the project: layer} a tool is about to write, asked as a whole first (hand_conflicts.refuse()); then the hand layer is written."""
    hand_conflicts.refuse(before, after, "place_by_hand")
    write_layer(after[hand_conflicts.HAND])


def probe_guard(ids):
    """The lost lines and clashes of these rooms (tools/place_by_hand_probe.gd `lost`, `clashes`), as tests/hand_edits_hold_smoke.gd judges them."""
    if not ids:
        return []
    found = []
    answer = probe(ids)
    for id in sorted(ids, key=int):
        room = answer["rooms"].get(id, {})
        for line in room.get("lost", []) if not known_lost(id, room) else []:
            found.append("lost: " + line)
        for line in room.get("clashes", []):
            if "clash: " + line not in found:
                found.append("clash: " + line)
    return found


def separated_by(spec, before, after):
    ids = guard_rooms(spec)
    return ["separated: %s %s %s" % pair for pair in hand_exits_meet.newly_separated(before, after, ids)] if ids else []


def guard_rooms(spec):
    return {move["room"][4:] for move in spec.get("rooms", []) if "room" in move} | space_rooms(spec)


def placing_rooms(spec):
    ids = set()
    for entry in spec.get("spaces", {}).values():
        footprint = entry.get("footprint")
        if isinstance(footprint, dict) and "at" in footprint:
            named(entry, ids)
    return ids


def held_ok(spec, layer, keys, answer):
    rooms = answer.get("rooms", {})
    for move in spec.get("rooms", []):
        if "room" not in move or "at" not in move:
            continue
        id = move["room"][4:]
        frame = space_id(move["frame"], keys) if move.get("frame") else ""
        entry = layer.get("rooms", {}).get(keys.get(id, ""), {})
        line = entry.get("local" if frame else "position")
        room = rooms.get(id, {})
        if not isinstance(line, dict) or "error" in room or room.get("base_frame") != frame or line.get("space", "") != frame:
            return False
        base, was = room.get("base"), line.get("was")
        if not isinstance(base, list) or not isinstance(was, list) or [float(value) for value in base] != [float(value) for value in was]:
            return False
    for id in guard_rooms(spec):
        room = rooms.get(id)
        if not isinstance(room, dict) or "error" in room:
            return False
        if room.get("lost") and not known_lost(id, room):
            return False
        if room.get("clashes"):
            return False
    return not dead_lines(spec, layer, keys, answer)


def empty_overlay():
    handle, path = tempfile.mkstemp(suffix=".json", prefix="place_by_hand_")
    with os.fdopen(handle, "w") as out:
        json.dump({"schema": 2, "world": "mume", "rooms": {}, "spaces": {}}, out)
    return path


def named(value, found):
    """Every map:<id> a spec's value names, into `found`."""
    if isinstance(value, str):
        found.update(re.findall(r"map:(\d+)", value))
    elif isinstance(value, list):
        for item in value:
            named(item, found)
    elif isinstance(value, dict):
        for key, item in value.items():
            named(key, found)
            named(item, found)
    return found


def probed(command):
    done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    if done.returncode == 75:
        print("NO SLOT for place_by_hand_probe (neither pass nor failure; run it again): %s" % done.stderr[-2000:], file=sys.stderr)
        sys.exit(75)
    if done.returncode != 0:
        sys.exit("place_by_hand_probe failed: %s" % done.stderr[-2000:])
    # The game's own lines ("Map: N rooms from ...") precede the probe's answer: it starts at the first line opening it.
    at = 0 if done.stdout.startswith("{") else done.stdout.find("\n{") + 1
    return json.loads(done.stdout[at:])


def stable_keys(ids):
    """{map id: the key the overlay files name it by} (bake/shared/map_seed.py)."""
    if not ids:
        return {}
    rooms = {str(room.id): room.key for room in map_seed.read_cached(MAP).rooms}
    found = {}
    for id in sorted(ids, key=int):
        if id not in rooms:
            sys.exit("No room %s in this map." % id)
        found[id] = rooms[id]
    return found


def keyed(value, keys):
    """A spec's map:<id> as the overlay's key, also inside a space's id (house:map:1649); others as they are."""
    if isinstance(value, str):
        return re.sub(r"map:(\d+)", lambda match: keys[match.group(1)], value)
    if isinstance(value, list):
        return [keyed(item, keys) for item in value]
    if isinstance(value, dict):
        return {keyed(key, keys): keyed(item, keys) for key, item in value.items()}
    return value


def way_key(room, direction):
    return "%s %s" % (room, direction)


def space_v4(entry):
    """A spec's space in schema 4 (src/shared/map/space_schema.gd space_to_v4()): `anchor` as `front`, the footprint's size,
    facing and `own` and `outside: none` on the front Portal, `display: portal` as `instance`. A footprint `at`, measured
    from the anchor's middle, is returned apart, (front, [east, north] in units), to be made absolute once the anchor's
    place is known; None where there is none."""
    out = dict(entry)
    anchor = out.pop("anchor", None)
    footprint = out.pop("footprint", None)
    outside = out.pop("outside", None)
    if out.get("display") == "portal":
        out["display"] = "instance"
    if isinstance(anchor, dict) and anchor.get("room") and "front" not in out:
        out["front"] = way_key(anchor["room"], anchor.get("side", ""))
    front = out.get("front", "")
    relative = None
    portal = {}
    if isinstance(footprint, dict):
        if "size" in footprint:
            portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
        if "facing" in footprint:
            portal["facing"] = footprint["facing"]
        if footprint.get("own"):
            portal["own"] = True
        if "at" in footprint:
            relative = [float(footprint["at"][0]), float(footprint["at"][1])]
    if outside == "none":
        portal["look"] = "none"
    if portal or relative is not None:
        if not front:
            sys.exit("a spec space with a footprint states no front way: %s" % json.dumps(entry)[:200])
        portals = dict(out.get("portals", {}))
        merged = dict(portals.get(front, {}))
        merged.update(portal)
        portals[front] = merged
        out["portals"] = portals
    return out, ((front, relative) if relative is not None else None)


def supersession_conflicts(supersedes, field, held, tag):
    if field not in supersedes or field not in ("position", "local", "size"):
        return None
    if isinstance(held, dict) and str(held.get("evidence", "")).endswith(tag):
        return None
    return held != supersedes[field]


IDS = os.path.join(ROOT, "data", "overlays", "space_ids.json")


def space_id(id, keys):
    """A spec space's id as the layer keys it: an id from before FEAT.83's rekey (stack:map:1611, house:map:1736) through
    data/overlays/space_ids.json (its map form, `map:` taken out, or its key form), else the id keyed as a room is."""
    with open(IDS) as handle:
        table = json.load(handle).get("ids", {})
    plain = re.sub(r"map:(\d+)", r"\1", id)
    return table.get(plain) or table.get(keyed(id, keys)) or keyed(id, keys)


def front_models(spec):
    """The spec's spaces that state a `model` on their FRONT portal. The layout reads a front portal's at, size, facing, own, look and
    stands only (SpaceSchema.front_said()); the model of a place's main way is the space's own `model`. Twelve places stood with no
    model for it (2026-11-18: the hollow trees, the mill, the watchtowers, the castle of the Broken Road)."""
    return sorted(id for id, entry in spec.get("spaces", {}).items()
                  if isinstance(entry.get("portals"), dict) and isinstance(entry.get("front"), str)
                  and isinstance(entry["portals"].get(entry["front"]), dict) and "model" in entry["portals"][entry["front"]])


def backup_path():
    return LAYER + ".apply-backup"


def restore_backup():
    """A hard-killed apply (FIX.567) leaves the layer half written (the spec's lines taken out, the probes running) and
    its backup beside it: put the file back as it was before that apply. True when it did."""
    if not os.path.exists(backup_path()):
        return False
    shutil.copyfile(backup_path(), LAYER)
    os.unlink(backup_path())
    print("note: an earlier apply was cut off; %s is put back as it was before it" % LAYER, file=sys.stderr)
    return True


def trial_path():
    return LAYER + ".trial-backup"


def end_trial():
    if os.path.exists(trial_path()):
        os.replace(trial_path(), LAYER)


def apply(spec, overlay, dry_run, force=False, drift=False, answer=None, start=None):
    """Writes the spec into the layer. The probes read the layer on disk, so it is written part-way (the spec's own lines
    taken out, then the spaces) before they run; a failure, an interrupt or a kill in between must never leave that state
    behind (FIX.567: a cut-off apply of arrows.json left 257 other lines of the layer gone and its own not written). The
    file is kept beside the layer while the apply runs, and put back on any exit but a finished one (and by the next apply
    after a kill nothing could catch)."""
    if dry_run:
        return apply_into(spec, overlay, dry_run, force, drift, answer)
    restore_backup()
    shutil.copyfile(LAYER, backup_path())
    finished = False
    try:
        apply_into(spec, overlay, dry_run, force, drift, answer, start)
        finished = True
    finally:
        if finished:
            os.unlink(backup_path())
        else:
            restore_backup()


def spec_references(spec):
    references = named(spec.get("spaces", {}), set())
    for move in spec.get("rooms", []):
        named([move.get("room"), move.get("frame")], references)
    return references


def apply_into(spec, overlay, dry_run, force=False, drift=False, answer=None, start=None, gameless=None):
    tag = tag_of(spec)
    wrong = front_models(spec)
    if wrong:
        sys.exit("a `model` on a space's FRONT portal is not read by the layout: state it as the space's own `model` (%s)" % ", ".join(wrong))
    who = spec.get("who", "")
    layer = load_layer()
    before = copy.deepcopy(layer)
    applied = tag in json.dumps(before)  # an earlier apply of this spec left lines in the layer
    wrote = written_by(spec)  # FIX.407: what earlier applies wrote; an entry outside it is new to the spec, not removed

    def removed(entry):
        """Whether a hand may have removed `entry` (FIX.256): the spec was applied and no listing says it never wrote it."""
        return applied and (wrote is None or entry in wrote)
    refused = []  # "spaces <id>" or "rooms <id> <field>": what a newer hand note keeps

    def taken(held, wrote):
        return drift or (held is not None and newer(held, wrote, spec) is None)

    def why(held, wrote):
        """The reason a forced apply kept `held`: hand work of the spec's day or later."""
        date = newer(held, wrote, spec) if force and not drift else None
        return " (newer: %s, the spec's %s)" % (date, spec_date(spec) or "undated") if date else ""
    # The family each space of the layer stores (FEAT.83), kept over a re-apply that takes the spec's entries out
    # first; a spec's entry may say its own.
    families = {id: entry["family"] for id, entry in layer.get("spaces", {}).items() if "family" in entry}
    # And the number each stores (FEAT.106, tools/space_numbers.py); a new space of the spec that found.json does not
    # number either takes the next one, once.
    numbers = {id: entry["number"] for id, entry in layer.get("spaces", {}).items() if "number" in entry}
    found_numbered = set(space_numbers.stored(hand=""))
    highest = [space_numbers.next_number(hand=LAYER) - 1]
    strip_own(layer, spec)
    taken_out = []
    if not dry_run:
        write_layer(layer)
    keys = stable_keys(spec_references(spec))
    # The spaces first: they take rooms out of the frame the positions below are made in.
    placing = {}
    replaced = set()  # the spaces whose line says `replace`: written whole, as the spec states them
    for id, entry in spec.get("spaces", {}).items():
        entry = dict(entry)
        replace = bool(entry.pop("replace", False))
        written, relative = space_v4(keyed(entry, keys))
        if relative is not None:
            placing[space_id(id, keys)] = relative
        if space_id(id, keys) in families:
            written.setdefault("family", families[space_id(id, keys)])
        if space_id(id, keys) in numbers:
            written.setdefault("number", numbers[space_id(id, keys)])
        elif space_id(id, keys) not in found_numbered and "number" not in written:
            highest[0] += 1
            written["number"] = highest[0]
        # `into`, the room the front leads into, is a derived field (the rekey wrote it from the old anchor's `to`, a
        # hand may have set it): a spec that states the same front and no `into` keeps it (a re-apply is a no-op).
        held_space = before.get("spaces", {}).get(space_id(id, keys), {})
        if "into" not in written and "into" in held_space and held_space.get("front") == written.get("front"):
            written["into"] = held_space["into"]
        written["origin"] = "hand"
        written["evidence"] = "%s (%s) %s" % (entry["evidence"], who, tag)
        held_entry = before.get("spaces", {}).get(space_id(id, keys))
        # refuses(), taken() and why() judge the line as stated against the whole held record (a hand's newer work on a key the
        # line does not name is still a reason to keep the record, FIX.560); what is written is the line merged over it.
        stated_line = written
        if replace:
            replaced.add(space_id(id, keys))
        else:
            written = merged_space(held_entry, stated_line)
        if refuses(held_entry, stated_line, tag, removed("spaces %s" % id)) and not (force and taken(held_entry, stated_line)):
            refused.append("spaces %s%s" % (space_id(id, keys), why(held_entry, stated_line)))
            if space_id(id, keys) in before.get("spaces", {}):
                layer.setdefault("spaces", {})[space_id(id, keys)] = before["spaces"][space_id(id, keys)]
            placing.pop(space_id(id, keys), None)
            continue
        layer.setdefault("spaces", {})[space_id(id, keys)] = written
    if spec.get("spaces") and not dry_run:
        write_layer(layer)
        if not drift:
            taken_out = take_out_dead(spec, layer, keys, gameless or probe)
    # Each room's `was` is its base as the layout gives it (bases()), never one a spec states: a spec's `was` was the
    # room's drawn place or its line's old `at` (FIX.501: Rope Bridge 104816, the Blue Mountains stair 48 and 18059 lost
    # as soon as written). A drift (`check --drift`) leaves `was` out of its comparison, and reads no base.
    # A `was` or `queries` a spec still states (the specs written before FIX.501, kept as they were applied, so that a landing
    # re-applies none of them) is ignored, with a note.
    stated = [move["room"] for move in spec.get("rooms", []) if "was" in move]
    if stated or "queries" in spec:
        print("note: %s's `was`%s ignored (FIX.501: the tool reads each room's base from the layout)%s"
              % (spec["name"], " and `queries` are" if "queries" in spec else " is",
                 ": " + ", ".join(stated) if stated else ""), file=sys.stderr)
    dropped = []
    moving = {move["room"][4:] for move in spec.get("rooms", []) if "at" in move}
    found = bases(moving) if moving and not drift and not gameless else {}
    for move in spec.get("rooms", []):
        id = move["room"][4:]
        # The frame by the id the layer keys its space by (space_id(): data/overlays/space_ids.json), as the spaces above are
        # written: a line keyed by the space's former id is in no frame (FIX.501: the camp's lines named space:mume:6745393 after
        # it became space:camp-in-the-rolling-hills, and were lost).
        frame = space_id(move["frame"], keys) if move["frame"] else ""
        evidence = "%s (%s) %s" % (move["evidence"], who, tag)
        entry = layer.setdefault("rooms", {}).setdefault(keys[id], {})
        was = None
        if "at" in move and not drift and not gameless:
            if id not in found:
                sys.exit("room %s is not on the map" % move["room"])
            # A line holds in the frame its room's lines are read in (a miniature's own, though it is drawn in the frame
            # round it: MapLayout.realise()).
            if found[id]["frame"] != (frame or ""):
                sys.exit("room %s is read in %s, not %s" % (move["room"], found[id]["frame"] or "the world", frame or "the world"))
            was = [float(value) for value in found[id]["base"]]
        elif "at" in move and drift:
            earlier = entry.get("local" if frame else "position", {})
            was = earlier.get("was", move["at"])
        if "at" in move:
            room_lines(entry, move, frame, [float(value) for value in move["at"]], was, evidence)
        # Other fields of the room's line as the spec states them (`door_leaves`: FIX.133's plank door), written as they
        # are; the spec's evidence names them, since such a field carries no evidence of its own.
        for field, value in move.get("fields", {}).items():
            entry[field] = value
        for field, value in move.get("drop", {}).items():
            if field not in entry:
                continue
            if entry[field] == value:
                del entry[field]
                dropped.append((keys[id], field))
            else:
                refused.append("rooms %s %s (holds another value than the spec drops)" % (keys[id], field))
        if "size" in move:
            room_size(entry, move["size"], frame, "%s; the size its position's evidence gives %s" % (move["evidence"].split(":")[0], tag))
        held = before.get("rooms", {}).get(keys[id], {})
        supersedes = move.get("supersedes", {}) if force and not drift else {}
        for field in list(entry):
            receipt = "rooms %s %s" % (move["room"], field)
            conflict = supersession_conflicts(supersedes, field, held.get(field), tag)
            if conflict is False:
                continue
            if conflict and (wrote is None or receipt not in wrote):
                sys.exit("%s changed since export; export the draft again" % receipt)
            if conflict or refuses(held.get(field), entry[field], tag, removed(receipt)) \
                    and not (force and taken(held.get(field), entry[field])):
                refused.append("rooms %s %s%s" % (keys[id], field, why(held.get(field), entry[field])))
                if field in held:
                    entry[field] = held[field]
                else:
                    del entry[field]
        if not entry:
            del layer["rooms"][keys[id]]
    # A forced apply takes what the spec states over, not the fields it does not name (FIX.270).
    if not force or not drift:
        # What take_out_dead() took is not put back (FIX.593).
        held = copy.deepcopy(before)
        for key, field in dropped + [(key, field) for key, field, _ in taken_out]:
            held.get("rooms", {}).get(key, {}).pop(field, None)
        refused.extend(keep_dropped(held, layer, whole=not force, tag=tag, only=DESCRIPTIVE if force else None, replaced=replaced))
    refuse_lost_spaces(before, layer, spec, keys, replaced)
    if refused:
        print("refused %d entries newer hand work holds (--force takes only older work):" % len(refused))
        for item in refused:
            print("  " + item)
    if dry_run:
        print(json.dumps({"spaces": {space_id(id, keys): layer["spaces"][space_id(id, keys)] for id in spec.get("spaces", {})
                                    if space_id(id, keys) in layer.get("spaces", {})},
                          "rooms": {keys[move["room"][4:]]: layer["rooms"][keys[move["room"][4:]]] for move in spec.get("rooms", [])
                                    if keys[move["room"][4:]] in layer.get("rooms", {})}},
                         indent=1))
        parted = separated_by(spec, before, layer)
        if parted:
            sys.exit("an apply would refuse: the spec's lines separate %d exits that met on the map (move the neighbour with "
                     "them, MAPEDIT.1432):\n  %s" % (len(parted), "\n  ".join(parted)))
        return
    sign_models(layer, spec, keys)
    write_layer(layer)
    if placing and not gameless:
        # A footprint measured from its anchor's middle (schema 3), absolute now round where that room stands.
        if answer is None:
            answer = probe({key_id(front.rsplit(" ", 1)[0], keys) for front, _ in placing.values()})
        for id, (front, relative) in placing.items():
            room = answer["rooms"][key_id(front.rsplit(" ", 1)[0], keys)]
            centre = room["at"]
            portal = layer["spaces"][id]["portals"][front]
            portal["at"] = [round(float(centre[0]) + relative[0] / UNITS, 4), round(float(centre[1]) + relative[1] / UNITS, 4)]
        write_layer(layer)
    wrong = [] if drift or gameless else guard(spec, before, layer, start)
    if wrong:
        write_layer(before)
        sys.exit("the layer is put back: the spec's lines leave %d lost lines, clashes or separated exits (mstale, mclash in the "
                 "editor; or the spec's `at`, `size`, `over`, an `elevation`; a separated exit: move the neighbour with them, "
                 "MAPEDIT.1432):\n  %s" % (len(wrong), "\n  ".join(wrong)))
    if not drift and not gameless:
        note_written(spec, wrote)
    print("wrote %d spaces and %d rooms' lines to %s" % (len(spec.get("spaces", {})), len(spec.get("rooms", [])), LAYER))


def key_id(key, keys):
    """The map id an overlay key of this spec names (its `keys`, map id -> key)."""
    for id, said in keys.items():
        if said == key:
            return id
    sys.exit("no map id for %s among the spec's rooms" % key)


def probe(ids):
    """The layout of the shipped layers for these rooms (tools/place_by_hand_probe.gd)."""
    command = ["nice", "-n", store_paths.nice(), os.path.join(ROOT, "run.sh"), "--headless", "--no-header", "--script",
               "tools/place_by_hand_probe.gd", "--", "--map=" + MAP] + sorted(ids, key=int)
    return probed(command)


def room_id(value):
    """A `watch` entry as a map id string: an int, a float (8172.0) or a string ("8172", "map:8172", "8172.0")."""
    text = str(value).strip()
    if text.startswith("map:"):
        text = text[4:]
    try:
        return str(int(float(text)))
    except ValueError:
        sys.exit("watch names no room id: %r" % (value,))


def rooms_checked(spec):
    named = {move["room"][4:] for move in spec.get("rooms", [])}
    for entry in spec.get("spaces", {}).values():
        named.update(key[4:] for key in entry.get("rooms", []) if key.startswith("map:"))
    named.update(room_id(id) for id in spec.get("watch", []))
    return named


def check_files(paths, logs=""):
    specs = {}
    for path in paths:
        name = os.path.splitext(os.path.basename(path))[0]
        if name in specs:
            sys.exit("place_by_hand.py check: two specs are named %s, their reports would be one file" % name)
        with open(path) as handle:
            specs[name] = json.load(handle)
    answer = probe(set().union(*(rooms_checked(spec) for spec in specs.values())))
    if logs:
        os.makedirs(logs, exist_ok=True)
    bad = 0
    for name, spec in specs.items():
        if not logs:
            bad += check(spec, answer)
            continue
        with open(os.path.join(logs, "check-%s.log" % name), "w") as handle, contextlib.redirect_stdout(handle):
            bad += check(spec, answer)
    return bad


def check(spec, answer):
    named = rooms_checked(spec)
    bad = 0
    for id in sorted(named, key=int):
        room = answer["rooms"][id]
        if "error" in room:
            print("%-7s %s" % (id, room["error"]))
            continue
        print("%-7s %-30s at %-22s size %-12s %s%s%s" % (id, room["name"][:30], [round(v, 3) for v in room["at"]],
              [round(v, 3) for v in room["size"]], room["frame"], "" if room["space"] in ("", room["frame"]) else " in " + room["space"],
              " (storey %s of it)" % room["sub_storey"] if room["sub_storey"] is not None else ""))
        known = known_lost(id, room)
        for line in room["stale"] + (room.get("lost", []) if known else []):
            if known:
                print("        KNOWN LOST %s (%s)" % (line, os.path.relpath(KNOWN_LOST, ROOT)))
            else:
                print("        STALE %s" % line)
                bad += 1
        for line in ([] if known else room.get("lost", [])) + room.get("clashes", []):
            print("        LOST OR CLASH %s" % line)
            bad += 1
        for exit in room["exits"]:
            if not exit["meets"]:
                print("        %s to %s %s at %s in %s: do not meet" % (exit["dir"], exit["to"], exit["name"][:24],
                      [round(v, 3) for v in exit["at"]], exit["frame"]))
                bad += 1
    own = {answer["rooms"][id].get("space", "") for id in named}
    for id, space in sorted((id, space) for id, space in answer["spaces"].items() if id in own):
        print("space %s: %s" % (id, space))
    for line in answer["warnings"]:
        print("warning: %s" % line)
    for line in answer.get("unbound", []):
        print("UNBOUND hand space %s" % line)
        bad += 1
    print("stale, lost and clashing lines, exits that do not meet and unbound hand spaces: %d" % bad)
    return bad


SPECS = os.path.join(ROOT, "tools", "place_by_hand")
# One kind for a place (FIX.797 step 4): the settlement families and the icons each agrees with, the file SpaceKind.of() reads.
SPACE_KINDS = os.path.join(ROOT, "data", "vocab", "space_kinds.json")
# Placement words a hand line's evidence may quote that no field of it carries: a corner, a side, a size, storeys, a people.
PLACEMENT_WORDS = re.compile(r"\b(?:corner|north-?west|north-?east|south-?west|south-?east|bigger|smaller|storeys?|stories|"
                             r"numenor(?:ean)?|elven)\b", re.I)
# The fields that carry a placement (what PLACEMENT_WORDS would ask for).
PLACEMENT_FIELDS = ("corner", "at", "turn", "scale", "fit", "storeys", "culture", "portals", "footprint", "frame", "size")


def kind_disagreements(layer, kinds=None):
    """The hand spaces of `layer` whose `family` names a settlement and whose `icon` is none it agrees with (SpaceKind.agrees()):
    [(space id, family, icon)], sorted. The hand's icon is drawn (it wins); the line is the user's to settle."""
    if kinds is None:
        with open(SPACE_KINDS) as handle:
            kinds = json.load(handle)
    agrees = kinds.get("agrees", {})
    found = []
    for id, entry in sorted((layer.get("spaces") or {}).items()):
        family, icon = str(entry.get("family", "")), str(entry.get("icon", ""))
        if family in agrees and icon and icon not in agrees[family]:
            found.append((id, family, icon))
    return found


def unfielded_placements(layer):
    """The hand spaces and rooms of `layer` whose evidence quotes a placement word while the line carries no placement field:
    [(section, id, word)] (a warning for now; the user's facts belong in fields, FIX.797 cause 6)."""
    found = []
    for section in ("spaces", "rooms"):
        for id, entry in sorted((layer.get(section) or {}).items()):
            if not isinstance(entry, dict):
                continue
            hit = PLACEMENT_WORDS.search(str(entry.get("evidence", "")))
            if hit and not any(field in entry for field in PLACEMENT_FIELDS):
                found.append((section, id, hit.group(0)))
    return found


def check_kinds(layer=None):
    """`check --kinds`: prints every family/icon disagreement (the hand's icon wins, SpaceKind.of()'s top rung: the user, 2026-12-05,
    "Keep mine, i guess.") and every unfielded placement word. Notes only: returns 0."""
    layer = load_layer() if layer is None else layer
    for id, family, icon in kind_disagreements(layer):
        print("HAND ICON WINS %s: family %s, icon %s (drawn as the icon)" % (id, family, icon))
    for section, id, word in unfielded_placements(layer):
        print("warning: %s %s: evidence says \"%s\", no field carries it" % (section, id, word))
    return 0


def differences(held, wrote, ignore=("was",)):
    """The (section, id, field) triples where the layer `held` and the layer `wrote` (the spec forced over it) differ,
    each with what the hand layer holds and what the spec writes. `was` is left out: it is read with the layer as it
    stands, so a spec that does not state it cannot be told from its line's own stale cell."""
    found = []
    for section in ("spaces", "rooms"):
        ids = set(held.get(section, {})) | set(wrote.get(section, {}))
        for id in sorted(ids):
            have, put = held.get(section, {}).get(id) or {}, wrote.get(section, {}).get(id) or {}
            for field in sorted(set(have) | set(put)):
                one, two = have.get(field), put.get(field)
                if isinstance(one, dict) and isinstance(two, dict):
                    one = {key: value for key, value in one.items() if key not in ignore}
                    two = {key: value for key, value in two.items() if key not in ignore}
                if one != two:
                    found.append((section, id, field, one, two))
    return found


def overlaid(paths, layer_path, folder, map_path, gameless):
    """The hand layer `layer_path` with the specs `paths` written over it as a landing's apply would (--force), on a copy in `folder` and
    without the game: (the copy's path, [(spec path, why it cannot be applied)]). A line gets no `was`, which only the game reads and which
    no line just written can have moved from; `gameless(ids, layer path)` answers for the lines left dead."""
    global LAYER, MAP
    copy_path = os.path.join(folder, "layout_hand.json")
    shutil.copyfile(layer_path, copy_path)
    saved, LAYER, MAP = (LAYER, MAP), copy_path, map_path
    faults = []
    try:
        for path in paths:
            shutil.copyfile(copy_path, backup_path())
            try:
                with open(path) as handle:
                    spec = json.load(handle)
                with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                    apply_into(spec, "", False, True, gameless=lambda ids: gameless(ids, copy_path))
            except (SystemExit, KeyError, ValueError, OSError) as stop:
                if ends_the_apply(stop):
                    raise
                shutil.copyfile(backup_path(), copy_path)
                faults.append((path, " ".join(str(stop).split())[:300]))
    finally:
        LAYER, MAP = saved
    return copy_path, faults


def drift(spec, overlay, answer=None):
    """Where the hand layer and the spec disagree: the spec applied with --force over a copy of the layer, against the
    layer. Each is "layer only" (the layer holds it, the spec does not state it: a hand note, a later tool), "spec
    only" (the spec writes what the layer lacks) or "differs". [(kind, section, id, field)]; the layer is untouched."""
    global LAYER
    with tempfile.TemporaryDirectory() as folder:
        copy_path = os.path.join(folder, "layout_hand.json")
        shutil.copyfile(LAYER, copy_path)
        saved, LAYER = LAYER, copy_path
        try:
            held = load_layer()
            with contextlib.redirect_stdout(io.StringIO()):
                apply(spec, overlay, False, True, True, answer)
            wrote = load_layer()
        finally:
            LAYER = saved
    out = []
    for section, id, field, one, two in differences(held, wrote):
        out.append(("layer only" if two is None else "spec only" if one is None else "differs", section, id, field))
    return out


def drift_all(overlay, only=None):
    """`check --drift`: the drift of every spec of tools/place_by_hand/ (or the one named). The number of entries."""
    total = 0
    paths = [only] if only else sorted(os.path.join(SPECS, name) for name in os.listdir(SPECS) if name.endswith(".json"))
    for path in paths:
        with open(path) as handle:
            spec = json.load(handle)
        if not isinstance(spec, dict) or "name" not in spec or not (spec.get("rooms") or spec.get("spaces")):
            continue
        try:
            found = drift(spec, overlay)
        except (SystemExit, KeyError) as stop:  # a spec the tool cannot apply (no front, a room in no box, a line without a
            # `room`: grey_havens_city.json): said, the rest go on
            reason = stop.code if isinstance(stop, SystemExit) else "a line without %s" % stop
            print("%s: cannot be applied: %s" % (os.path.basename(path), str(reason).split("\n")[0][:200]))
            total += 1
            continue
        print("%s: %s" % (os.path.basename(path), "no drift" if not found else "%d entries" % len(found)))
        for kind, section, id, field in found:
            print("  %-10s %s %s %s" % (kind, section, id, field))
        total += len(found)
    print("drift: %d entries" % total)
    return total


def spec_text(text, renames):
    """A spec's JSON with every renamed spec's old name said as its new one (a rename is no change of content)."""
    for old, new in sorted(renames.items(), key=lambda pair: -len(pair[0])):
        text = re.sub(r"(?<![\w.-])%s(?![\w-])" % re.escape(old), new, text)
    return json.loads(text)


def changed_specs(base, head="HEAD", root=ROOT):
    """The hand specs a landing applies: those whose content changed between base and head, or with no head the working tree
    (tools/land_package.sh step 4, the one place that decides it). A data file beside the specs (no `name`) is none; a spec reformatted (89 -> 89.0) or
    renamed, whose content differs only by the renamed specs' names (FIX.791 step 3: 127 specs renamed at once, rs791
    re-applied them all and older specs took newer work), is not changed. Rename pairs come from git's rename detection."""
    def git(*args):
        return subprocess.run(["git", "-C", root, *args], capture_output=True, text=True, check=True).stdout
    def held(path):
        if head:
            return git("show", "%s:%s" % (head, path))
        with open(os.path.join(root, path), encoding="utf-8") as handle:
            return handle.read()
    span = ["%s...%s" % (base, head)] if head else ["--merge-base", base]
    renames, moved = {}, {}
    # -M20%: a short spec whose name and evidence changed is still found as renamed; a wrong pairing only makes a spec
    # count as changed (applied, as before), never the reverse
    for line in git("diff", "--name-status", "-M20%", *span, "--", "tools/place_by_hand/").splitlines():
        parts = line.split("\t")
        if parts[0].startswith("R") and len(parts) == 3:
            old, new = parts[1], parts[2]
            moved[new] = old
            for o, n in ((os.path.basename(old), os.path.basename(new)),):
                renames[o] = n
                for ext in (".json.held", ".json"):
                    if o.endswith(ext) and n.endswith(ext):
                        renames[o[:-len(ext)]] = n[:-len(ext)]
    for new, old in moved.items():
        try:
            before = json.loads(git("show", "%s:%s" % (base, old)))
            after = json.loads(held(new))
        except (subprocess.CalledProcessError, OSError, ValueError):
            continue
        if isinstance(before, dict) and isinstance(after, dict) and before.get("name") and after.get("name"):
            renames[str(before["name"])] = str(after["name"])
    out = []
    for path in git("diff", "--name-only", *span, "--", "tools/place_by_hand/*.json").splitlines():
        full = os.path.join(root, path)
        if not os.path.isfile(full):
            continue
        try:
            with open(full, encoding="utf-8") as handle:
                now = json.load(handle)
        except ValueError:
            out.append(path)
            continue
        if not isinstance(now, dict) or "name" not in now:
            continue  # a data file kept beside the specs (house_waves.json), no map edit
        try:
            was = spec_text(git("show", "%s:%s" % (base, moved.get(path, path))), renames)
        except subprocess.CalledProcessError:
            out.append(path)  # a new spec
            continue
        if was != now:
            out.append(path)
    return out


def ends_the_apply(stop):
    """A signal (128 and over) or no slot (75) says nothing of the spec at hand."""
    return isinstance(stop, SystemExit) and isinstance(stop.code, int) and (stop.code == 75 or stop.code >= 128)


def why_not_held(spec, overlay, layout):
    """"" where the layer holds all `spec` states, on the places its rooms have now, so that an apply would write nothing; else the reason.
    `layout()` is what the probe says of the layer as it stands. A fault while judging is a reason too: the file is applied, and stops there if it must."""
    try:
        with contextlib.redirect_stderr(io.StringIO()):
            if not stated(spec) <= (written_by(spec) or set()):
                return "not all of it was applied before"
            asked = placing_rooms(spec)
            found = [] if asked else drift(copy.deepcopy(spec), overlay)
            if not found and asked:
                found = drift(copy.deepcopy(spec), overlay, layout())
            if found:
                return "%d entries of the layer differ, first %s %s %s" % (len(found), *found[0][1:])
            if not held_ok(spec, load_layer(), stable_keys(spec_references(spec)), layout()):
                return "a room it names has another base or frame now, or a lost, dead or clashing line"
    except (SystemExit, Exception) as stop:
        if ends_the_apply(stop):
            raise
        return "not judged: %s" % (str(stop).split("\n")[0][:200] or type(stop).__name__)
    return ""


def apply_files(paths, overlay="", dry_run=False, force=False):
    """Applies the specs in their order. Each is judged in its turn, on the layer the ones before it left: one the layer holds already is not written.
    The layout is asked once for all specs still to come, and again only after a spec was applied.
    A spec that cannot be applied stops nothing: those after it are tried too, so that every fault is named at once, and then the layer and the
    lists of what was written are put back as they were before the first that failed."""
    global APPLIED
    if dry_run:
        for path in paths:
            with open(path) as handle:
                apply(json.load(handle), overlay, True, force)
        return
    restore_backup()
    end_trial()
    listed, faults = APPLIED, []

    def failed(path, stop):
        global APPLIED
        if ends_the_apply(stop):
            raise stop
        if not faults:
            shutil.copyfile(LAYER, trial_path())
            APPLIED = tempfile.mkdtemp(prefix="place_by_hand_")
            if os.path.isdir(listed):
                shutil.copytree(listed, APPLIED, dirs_exist_ok=True)
        faults.append((path, stop))
        print("%s: FAILED: %s" % (path, " ".join(str(stop).split())[:300] or type(stop).__name__), flush=True)

    try:
        apply_each(paths, overlay, force, faults, failed)
    except SystemExit as stop:
        if stop.code != 75 or not faults:
            raise
        print("no slot for the specs after it: not tried", flush=True)
    finally:
        if faults:
            shutil.rmtree(APPLIED, ignore_errors=True)
            APPLIED = listed
            end_trial()
    if len(faults) == 1:
        raise faults[0][1]
    if faults:
        sys.exit("%d of %d specs cannot be applied; the layer is as it was before the first of them, and those after it were tried without it:\n%s"
                 % (len(faults), len(paths), "\n".join("%s: %s" % (path, stop) for path, stop in faults)))


def apply_each(paths, overlay, force, faults, failed):
    loaded = []
    for path in paths:
        try:
            with open(path) as handle:
                loaded.append((path, json.load(handle)))
        except (OSError, ValueError) as stop:
            failed(path, stop)
    said = {}
    for index, (path, spec) in enumerate(loaded):
        def layout(rest=loaded[index:]):
            if "answer" not in said:
                said["answer"] = probe(set().union(*(guard_rooms(spec) | placing_rooms(spec) for _path, spec in rest)))
            return said["answer"]
        why = why_not_held(spec, overlay, layout)
        if not why:
            print("%s: held already" % path, flush=True)
            continue
        print("%s: applying (%s)" % (path, why), flush=True)
        try:
            apply(spec, overlay, False, force)
        except (SystemExit, Exception) as stop:
            failed(path, stop)
            continue
        said.clear()
        print("%s: %s" % (path, "tried only, an earlier spec failed" if faults else "applied"), flush=True)


def main(arguments):
    if arguments and arguments[0] == "changed":  # the specs a landing applies (tools/land_package.sh step 4)
        if len(arguments) < 2:
            sys.exit("place_by_hand.py changed BASE [HEAD]")
        for path in changed_specs(arguments[1], arguments[2] if len(arguments) > 2 else "HEAD"):
            print(path)
        return
    if arguments and arguments[0] == "move":  # a move carries what is tied to the room (FIX.791 step 8)
        import hand_move  # noqa: PLC0415
        sys.exit(hand_move.main(arguments[1:]))
    if len(arguments) < 1 or arguments[0] not in ("apply", "check"):
        sys.exit(__doc__)
    flags = [argument for argument in arguments[1:] if argument.startswith("--")]
    names = [argument for argument in arguments[1:] if not argument.startswith("--")]
    if "--kinds" in flags and arguments[0] == "check":
        sys.exit(1 if check_kinds() else 0)
    if "--drift" in flags and arguments[0] == "check":
        overlay = ""
        for argument in flags:
            if argument.startswith("--overlay="):
                overlay = argument[len("--overlay="):]
        made = not overlay
        if made:
            overlay = empty_overlay()
        try:
            sys.exit(1 if drift_all(overlay, names[0] if names else None) else 0)
        finally:
            if made:
                os.unlink(overlay)
    if not names:
        sys.exit(__doc__)
    # A terminate or hang-up unwinds as an exit, so that apply() puts the layer back (FIX.567).
    for named_signal in (signal.SIGTERM, signal.SIGHUP):
        signal.signal(named_signal, lambda number, frame: sys.exit(128 + number))
    if arguments[0] == "check":
        logs = next((flag[len("--logs="):] for flag in flags if flag.startswith("--logs=")), "")
        sys.exit(1 if check_files(names, logs) else 0)
    overlay = ""
    for argument in flags:
        if argument.startswith("--overlay="):
            overlay = argument[len("--overlay="):]
    made = not overlay
    if made:
        overlay = empty_overlay()
    try:
        apply_files(names, overlay, "--dry-run" in flags, "--force" in flags)
    finally:
        if made:
            os.unlink(overlay)


if __name__ == "__main__":
    main(sys.argv[1:])
