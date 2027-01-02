#!/usr/bin/env python3
"""A hand move decides, tie by tie, what moves with the room (FIX.791 step 8): `tools/place_by_hand.py move` runs this.

    tools/place_by_hand.py move ROOM --to=X,Y[,Z] --evidence="the user's words" --dry-run       # list the ties, with ids
    tools/place_by_hand.py move ROOM --to=X,Y --evidence=... --carry=ID,... --keep=ID,... --drop=ID,...
    tools/place_by_hand.py move ROOM --by=DX,DY[,DZ] ... ; --block=ROOM2,ROOM3 moves several rooms by one vector
    --carry=all: every tie that can be carried moves with the room; --spec=FILE: the spec whose line to move

ROOM is a map id (8469 or map:8469). The room's line is the live spec line of tools/place_by_hand/ that states it in the
world's frame (the spec whose tag the layer's position carries). Every hand row tied to the room's old cell or to the
room is listed with an id, and each must be decided; while any is undecided the move is refused, naming them (exit 1).
There is no default either way: the user, 2026-12-02, "this might not always be desired".

    id                       what                                                 can be
    river:RV.1#3             point 3 of a rivers_hand.json course inside the cell  carry (shifts by the vector), keep, drop
    portal:<space>[/<key>]   a layout_hand.json portal `at` inside the cell        carry, keep, drop (layer and specs)
    side:<room>.<N|E|S|W>    a sides_hand.json side of the room or of a neighbour  carry, keep, drop (tools/side_kinds.py)
                             whose side faced the old cell
    reading:<room>.<field>   a readings.json row with a `side` (a waterfall) of    carry, keep (drop by hand: the file has
                             the room or of a neighbour facing the old cell        no writer tool)
    land:<id>                a land_hand.json row naming the room (lakes, walks,   carry, keep (summits and horns in the
                             ridges, rock edges, open water sides) or standing     cell: keep only; shift them by hand)
                             in the cell (summits, horns)
    heights:<id>             a heights_hand.json statement naming the room         carry, keep

carry: the row moves with the room (a point or portal shifts by the vector; a row keyed by the room keeps naming it);
keep: the row stays where it is; drop: the row is removed. A side or a reading is not rewritten by carry: it says the
same side of the same room, which may now face something else. The room's spec line gets the new `at` and an evidence
naming the move, the old place and every choice ("carried: ...; kept: ...; dropped: ..."), then the spec is applied
(place_by_hand apply: a room left lost or in a clash puts the layer back). Half-cell moves are plain float positions.
On 2026-12-01 MAPEDIT.1119's room had been "moved" twice on the page and never touched; when it was moved, the river,
the waterfall reading and the hidden way down each had to be found and moved by hand.
"""
from __future__ import annotations

import copy
import glob
import json
import os
import re
import sys
from dataclasses import dataclass, field

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for bake/
from bake.inputs import hand_layers  # noqa: E402  (the one reader of the hand layers, BAKE.8)
from bake.shared import hand_layer_files  # noqa: E402  (the one reader of the hand layers, BAKE.8)
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
OVERLAYS = ("data", "overlays")
SPECS = ("tools", "place_by_hand")
# land_hand.json sections whose rows stand at a point (`at`), not on a room.
LAND_PLACED = ("summits", "horns")


CHOICES = ("carry", "keep", "drop")
LETTER = {"north": "N", "east": "E", "south": "S", "west": "W"}


@dataclass
class Tie:
    id: str  # what the mover names it by (river:RV.1#3, portal:under-the-waterfall, side:8467.W, ...)
    where: str  # file and row, as a person finds it
    text: str = ""
    can: tuple = ("carry", "keep")  # the choices this tie allows
    ref: tuple = ()  # what carry or drop changes: (course id, index) | (space id, portal key) | (line name, side)


@dataclass
class Room:
    id: str  # map id
    key: str  # overlay key (mume:<server id> or fp:...)
    at: list  # the line's `at`: middle of its rectangle, [x, y, z]
    size: list  # [width east, depth north]
    spec: str = ""  # the spec file stating its line


def cell_box(room: Room) -> tuple[float, float, float, float]:
    width, depth = (room.size + [1.0, 1.0])[:2] if room.size else (1.0, 1.0)
    return (room.at[0] - width / 2, room.at[1] - depth / 2, room.at[0] + width / 2, room.at[1] + depth / 2)


def inside(point, boxes) -> bool:
    """Strictly inside one of the boxes: a point on a cell's edge belongs to the line between two rooms, not to one."""
    return any(box[0] < point[0] < box[2] and box[1] < point[1] < box[3] for box in boxes)


def facing(box, other) -> str | None:
    """The side of `other` (a box) that touches `box` along an edge, or None."""
    overlap_x = min(box[2], other[2]) - max(box[0], other[0]) > 1e-6
    overlap_y = min(box[3], other[3]) - max(box[1], other[1]) > 1e-6
    if overlap_x and abs(other[3] - box[1]) < 1e-6:
        return "north"
    if overlap_x and abs(other[1] - box[3]) < 1e-6:
        return "south"
    if overlap_y and abs(other[2] - box[0]) < 1e-6:
        return "east"
    if overlap_y and abs(other[0] - box[2]) < 1e-6:
        return "west"
    return None


def load(root: str, *parts: str):
    path = os.path.join(root, *parts)
    if not os.path.isfile(path):
        return {}
    with open(path) as handle:
        return json.load(handle)


def hand(root: str, name: str) -> dict:
    """A hand layer (bake/inputs/hand_layers.py LAYERS name) of the checkout at `root`, read by its one reader; a copy, as
    the reader caches what it returns."""
    return copy.deepcopy(hand_layers.read(layer_path(root, name)))


def layer_path(root: str, name: str) -> str:
    return os.path.join(root, *OVERLAYS, hand_layer_files.LAYERS[name][0])


def spec_files(root: str) -> list[str]:
    return sorted(glob.glob(os.path.join(root, *SPECS, "*.json")))


def spec_lines(root: str, room_id: str) -> list[tuple[str, dict]]:
    """(spec path, its line) for every spec line placing the room in the world's frame."""
    found = []
    for path in spec_files(root):
        try:
            spec = load(root, os.path.relpath(path, root))
        except ValueError:
            continue
        for entry in spec.get("rooms", []) if isinstance(spec, dict) else []:
            if not isinstance(entry, dict):
                continue
            if entry.get("room") == "map:" + room_id and not entry.get("frame"):
                found.append((path, entry))
    return found


def world_lines(root: str) -> list[tuple[str, list, list, str]]:
    """(map id, at, size, spec name) of every spec line in the world's frame: the rooms whose cells a moved room may touch."""
    out = []
    for path in spec_files(root):
        try:
            spec = load(root, os.path.relpath(path, root))
        except ValueError:
            continue
        for entry in spec.get("rooms", []) if isinstance(spec, dict) else []:
            if not isinstance(entry, dict):
                continue
            match = re.fullmatch(r"map:(\d+)", str(entry.get("room", "")))
            if match and not entry.get("frame") and isinstance(entry.get("at"), list):
                out.append((match.group(1), entry["at"], entry.get("size") or [1.0, 1.0], spec.get("name", "")))
    return out


def owns(layer: dict, key: str, spec_name: str) -> bool:
    """The spec's line is the room's live one: the layer's `position` of the room was written by that spec (its
    evidence ends with the spec's tag, place_by_hand.tag_of); an older spec's line for the room is history."""
    evidence = str(((layer.get("rooms", {}).get(key) or {}).get("position") or {}).get("evidence", ""))
    return evidence.endswith("(tools/place_by_hand.py, %s)" % spec_name)


def ties(root: str, rooms: list[Room], keys: dict[str, str]) -> list[Tie]:
    """Every hand row tied to the moving rooms' old cells or to the rooms, each with its id. `keys`: map id -> overlay
    key, for every room a row may name (the moving rooms and their neighbours)."""
    boxes = [cell_box(room) for room in rooms]
    ids = {room.id for room in rooms}
    out: list[Tie] = []
    every = ("carry", "keep", "drop")

    for course in hand(root, "rivers").get("courses", []):
        for index, point in enumerate(course.get("points", [])):
            if inside(point, boxes):
                out.append(Tie("river:%s#%d" % (course.get("id"), index), "rivers_hand.json %s" % course.get("id"),
                               "point %d %s in the old cell" % (index, point), every, (course.get("id"), index)))

    layer = hand(root, "layout")
    for space_id, space in sorted(layer.get("spaces", {}).items()):
        portals = space.get("portals") or {}
        for portal_key, portal in sorted(portals.items()):
            at = portal.get("at")
            if isinstance(at, list) and inside(at, boxes):
                short = space_id.split(":", 1)[-1]
                ident = "portal:%s" % short if len(portals) == 1 else "portal:%s/%s" % (short, portal_key)
                out.append(Tie(ident, "layout_hand.json %s portal %s" % (space_id, portal_key), "at %s" % at, every,
                               (space_id, portal_key)))

    readings = hand(root, "readings").get("rooms", {})
    sides_lines = load(root, *OVERLAYS, "sides_hand.json").get("lines", {})
    for room in rooms:
        for name, row in sorted((readings.get(room.key) or {}).items()):
            if isinstance(row, dict) and "side" in row:
                out.append(Tie("reading:%s.%s" % (room.id, name), "readings.json %s %s" % (room.key, name),
                               "side %s" % row["side"]))
    for name, line in sorted(sides_lines.items()):
        for side in line.get("sides", []):
            room_id, _, direction = side.partition(" ")
            if room_id in ids:
                out.append(Tie("side:%s.%s" % (room_id, LETTER.get(direction, direction)), "sides_hand.json %s" % name,
                               side, every, (name, side)))
    for other_id, at, size, spec_name in world_lines(root):
        if other_id in ids or other_id not in keys or not owns(layer, keys[other_id], spec_name):
            continue
        box = cell_box(Room(other_id, keys[other_id], list(at), list(size)))
        for moving in boxes:
            side = facing(moving, box)
            if not side:
                continue
            for name, row in sorted((readings.get(keys[other_id]) or {}).items()):
                if isinstance(row, dict) and row.get("side") == side:
                    out.append(Tie("reading:%s.%s" % (other_id, name),
                                   "readings.json %s %s (map:%s, beside the old cell)" % (keys[other_id], name, other_id),
                                   "side %s faces the old cell" % side))
            for name, line in sorted(sides_lines.items()):
                said = "%s %s" % (other_id, side)
                if said in line.get("sides", []):
                    out.append(Tie("side:%s.%s" % (other_id, LETTER[side]), "sides_hand.json %s" % name,
                                   "%s faces the old cell" % said, every, (name, said)))

    moving_keys = {room.key: room.id for room in rooms}
    for section, rows in sorted(hand(root, "land").items()):
        if section == "open_water_sides" and isinstance(rows, dict):
            for key, sides in sorted(rows.items()):
                if key in moving_keys:
                    room_id = moving_keys[key]
                    out.append(Tie("land:open_water_sides.%s" % room_id, "land_hand.json open_water_sides %s" % room_id,
                                   ", ".join(sides)))
            continue
        for row in rows if isinstance(rows, list) else []:
            if not isinstance(row, dict):
                continue
            if section in LAND_PLACED:
                if isinstance(row.get("at"), list) and inside(row["at"], boxes):
                    out.append(Tie("land:%s" % row.get("id"), "land_hand.json %s %s" % (section, row.get("id")),
                                   "at %s in the old cell" % row["at"], ("keep",)))
                continue
            named = {str(row.get("room", ""))} | {str(value) for value in row.get("rooms", []) + row.get("shore", [])}
            if named & ids:
                out.append(Tie("land:%s" % row.get("id"), "land_hand.json %s %s" % (section, row.get("id")), section))

    for row in hand(root, "heights").get("statements", []):
        if {str(value) for value in row.get("rooms", [])} & ids:
            out.append(Tie("heights:%s" % row.get("id"), "heights_hand.json %s" % row.get("id"), row.get("kind", "")))
    return out


def shifted(point, vector):
    return [round(point[0] + vector[0], 4), round(point[1] + vector[1], 4)] + list(point[2:])


def act(root: str, found: list[Tie], choices: dict[str, str], vector, evidence: str,
        portal_keys: dict[str, str]) -> list[str]:
    """Carry and drop what the choices say: river points and portals shift or go, sides go (tools/side_kinds.py, their
    one writer). The files written. `portal_keys`: overlay key -> map id, to find a portal in a spec (said as map:<id>)."""
    written = []
    rivers_tied = [tie for tie in found if tie.id.startswith("river:") and choices[tie.id] != "keep"]
    if rivers_tied:
        rivers = hand(root, "rivers")
        by_id = {course.get("id"): course for course in rivers.get("courses", [])}
        for tie in sorted(rivers_tied, key=lambda tie: -tie.ref[1]):
            points = by_id[tie.ref[0]]["points"]
            if choices[tie.id] == "carry":
                points[tie.ref[1]] = shifted(points[tie.ref[1]], vector)
            else:
                del points[tie.ref[1]]
        short = [course for course in by_id.values() if len(course.get("points", [])) < 2]
        if short:
            sys.exit("REFUSED: dropping leaves %s with fewer than two points" % ", ".join(c.get("id") for c in short))
        path = layer_path(root, "rivers")
        with open(path, "w") as handle:
            handle.write(json.dumps(rivers, indent="\t", ensure_ascii=False) + "\n")
        written.append(path)
    portals = [tie for tie in found if tie.id.startswith("portal:") and choices[tie.id] != "keep"]
    if portals:
        import place_by_hand  # noqa: PLC0415
        place_by_hand.LAYER = layer_path(root, "layout")
        layer = place_by_hand.load_layer()
        moves = []
        for tie in portals:
            space_id, portal_key = tie.ref
            space = layer["spaces"][space_id]
            was = list(space["portals"][portal_key]["at"])
            moves.append((portal_key, was, choices[tie.id]))
            if choices[tie.id] == "carry":
                space["portals"][portal_key]["at"] = shifted(was, vector)
            else:
                del space["portals"][portal_key]
        place_by_hand.write_layer(layer)
        written.append(place_by_hand.LAYER)
        for path in spec_files(root):
            with open(path) as handle:
                text = handle.read()
            spec = json.loads(text)
            changed = False
            for space in (spec.get("spaces") or {}).values() if isinstance(spec, dict) else []:
                for said, portal in list((space.get("portals") or {}).items()):
                    for portal_key, was, choice in moves:
                        if spec_key(said, portal_keys) == portal_key and portal.get("at") == was:
                            if choice == "carry":
                                portal["at"] = shifted(was, vector)
                            else:
                                del space["portals"][said]
                            changed = True
            if changed:
                write_spec(path, text, spec)
                written.append(path)
    sides = [tie.ref[1] for tie in found if tie.id.startswith("side:") and choices[tie.id] == "drop"]
    if sides:
        from bake.planes import side_kinds  # noqa: PLC0415
        path = os.path.join(root, *OVERLAYS, "sides_hand.json")
        side_kinds.drop_sides(path, set(sides), evidence)
        written.append(path)
    return written


def spec_key(said: str, portal_keys: dict[str, str]) -> str:
    """A spec's "map:<id> dir" as the layer says it ("<key> dir")."""
    return re.sub(r"map:(\d+)", lambda match: {v: k for k, v in portal_keys.items()}.get(match.group(1), match.group(0)), said)


def write_spec(path: str, text: str, spec: dict) -> None:
    """In the file's own indent (a tab, else two spaces)."""
    indent = "\t" if "\n\t" in text else 2
    with open(path, "w") as handle:
        handle.write(json.dumps(spec, indent=indent, ensure_ascii=False) + "\n")


def move_line(path: str, room: Room, to: list, evidence: str, chosen: str = "") -> None:
    """The spec line's `at` to the new middle; its evidence gains the move and the old place."""
    with open(path) as handle:
        text = handle.read()
    spec = json.loads(text)
    for entry in spec.get("rooms", []):
        if isinstance(entry, dict) and entry.get("room") == "map:" + room.id and not entry.get("frame"):
            was = list(entry["at"])
            entry["at"] = [float(value) for value in to]
            entry["evidence"] = "%s MOVED %s (was %s, tools/place_by_hand.py move%s)." % (
                entry.get("evidence", "").rstrip(), evidence.strip(), was, "; " + chosen if chosen else "")
    write_spec(path, text, spec)


def report(found: list[Tie], choices: dict[str, str] | None = None) -> str:
    choices = choices or {}
    return "\n".join("  %-34s %-6s %s: %s   [%s]" % (tie.id, choices.get(tie.id, "?"), tie.where, tie.text, "|".join(tie.can))
                     for tie in found)


def decide(found: list[Tie], carry: str = "", keep: str = "", drop: str = "") -> tuple[dict[str, str], list[str]]:
    """The mover's choice per tie id, and the problems: an id named twice or unknown, a choice the tie does not allow,
    a tie left undecided. `carry` may be "all": every tie that can be carried and is not kept or dropped."""
    ids = {tie.id: tie for tie in found}
    choices: dict[str, str] = {}
    problems = []
    for choice, said in (("keep", keep), ("drop", drop), ("carry", carry)):
        for ident in [value.strip() for value in said.split(",") if value.strip()]:
            if choice == "carry" and ident == "all":
                for tie in found:
                    if tie.id not in choices and "carry" in tie.can:
                        choices[tie.id] = "carry"
                continue
            if ident not in ids:
                problems.append("%s: no such tie" % ident)
            elif ident in choices and choices[ident] != choice:
                problems.append("%s: named for both %s and %s" % (ident, choices[ident], choice))
            elif choice not in ids[ident].can:
                problems.append("%s: cannot %s (%s)" % (ident, choice, "|".join(ids[ident].can)))
            else:
                choices[ident] = choice
    undecided = [tie.id for tie in found if tie.id not in choices]
    if undecided:
        problems.append("undecided: %s (say --carry, --keep or --drop for each)" % ", ".join(undecided))
    return choices, problems


def chosen_text(choices: dict[str, str]) -> str:
    parts = []
    for choice, word in (("carry", "carried"), ("keep", "kept"), ("drop", "dropped")):
        named = sorted(ident for ident, value in choices.items() if value == choice)
        if named:
            parts.append("%s: %s" % (word, ", ".join(named)))
    return "; ".join(parts)


def vector_of(rooms: list[Room], to: list | None, by: list | None) -> list[float]:
    if by is not None:
        return [float(value) for value in (by + [0.0, 0.0, 0.0])[:3]]
    first = rooms[0].at
    full = (to + [first[2] if len(first) > 2 else 0.0])[:3]
    return [float(full[index]) - float((first + [0.0])[index]) for index in range(3)]


def move(root: str, rooms: list[Room], vector, evidence: str, keys: dict[str, str], decisions: dict[str, str],
         dry_run: bool, out=print) -> tuple[int, list[Tie]]:
    """List the ties; refuse (1) while any is undecided or a choice does not fit; else carry and drop as decided and
    rewrite the rooms' spec lines (the caller applies the specs). `decisions`: {"carry": "ID,..|all", "keep": .., "drop": ..}.
    (exit code, ties)."""
    found = ties(root, rooms, keys)
    choices, problems = decide(found, **decisions)
    out("tied to %s (moving by %s):" % (", ".join("map:" + room.id for room in rooms), vector))
    out(report(found, choices) or "  nothing")
    if dry_run:
        return 0, found
    if problems:
        out("REFUSED: " + "; ".join(problems))
        return 1, found
    for path in act(root, found, choices, vector, evidence, {key: id for id, key in keys.items()}):
        out("wrote: %s" % os.path.relpath(path, root))
    chosen = chosen_text(choices)
    for room in rooms:
        to = [room.at[index] + vector[index] for index in range(2)] + [(room.at + [0.0])[2] + vector[2]]
        move_line(room.spec, room, to, evidence, chosen)
        out("moved map:%s %s -> %s in %s" % (room.id, room.at, to, os.path.relpath(room.spec, root)))
    sided = [tie for tie in found if tie.id.split(":")[0] in ("side", "reading") and choices[tie.id] != "drop"]
    if sided:
        out("LOOK after the apply: these say a side of a room that now faces something else:\n" + report(sided, choices))
    return 0, found


def numbers(text: str) -> list[float]:
    return [float(value) for value in text.split(",")]


def main(arguments: list[str]) -> int:
    """tools/place_by_hand.py move ...; exit code."""
    import place_by_hand  # noqa: PLC0415
    names = [argument for argument in arguments if not argument.startswith("--")]
    flags = dict(argument[2:].split("=", 1) if "=" in argument else (argument[2:], "") for argument in arguments
                 if argument.startswith("--"))
    if len(names) != 1 or ("to" in flags) == ("by" in flags) or "evidence" not in flags:
        sys.exit(__doc__)
    ids = [place_by_hand.room_id(names[0])] + [place_by_hand.room_id(value) for value in flags.get("block", "").split(",") if value]
    keys = place_by_hand.stable_keys(ids)
    layer = hand(ROOT, "layout")
    rooms = []
    for room_id in ids:
        lines = [(path, line) for path, line in spec_lines(ROOT, room_id)
                 if owns(layer, keys[room_id], load(ROOT, os.path.relpath(path, ROOT)).get("name", ""))]
        if "spec" in flags:
            lines = [(path, line) for path, line in spec_lines(ROOT, room_id) if os.path.samefile(path, flags["spec"])]
        if len(lines) != 1:
            sys.exit("map:%s: %s; name the spec with --spec=FILE (a room no spec places: add its world line to one first)"
                     % (room_id, "live in %s" % ", ".join(os.path.relpath(path, ROOT) for path, _ in lines) if lines
                        else "no spec's line is the room's live world line"))
        path, line = lines[0]
        rooms.append(Room(room_id, keys[room_id], [float(value) for value in line["at"]],
                          list(line.get("size") or [1.0, 1.0]), path))
    boxes = [cell_box(room) for room in rooms]
    near = {other for other, at, size, _ in world_lines(ROOT)
            if any(facing(box, cell_box(Room(other, "", list(at), list(size)))) for box in boxes)} - set(ids)
    keys.update(place_by_hand.stable_keys(sorted(near, key=int)))
    vector = vector_of(rooms, numbers(flags["to"]) if "to" in flags else None, numbers(flags["by"]) if "by" in flags else None)
    decisions = {choice: flags.get(choice, "") for choice in CHOICES}
    code, _ = move(ROOT, rooms, vector, flags["evidence"], keys, decisions, "dry-run" in flags)
    if code or "dry-run" in flags:
        return code
    for path in sorted({room.spec for room in rooms}):
        with open(path) as handle:
            spec = json.load(handle)
        overlay = place_by_hand.empty_overlay()
        try:
            place_by_hand.apply(spec, overlay, False, start=layer)
        finally:
            os.unlink(overlay)
    print("applied; run tools/place_by_hand.py check on the spec, and look at the rows listed above")
    return 0


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.exit(main(sys.argv[1:]))
