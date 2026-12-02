#!/usr/bin/env python3
"""A hand move carries what is tied to the room (FIX.791 step 8): `tools/place_by_hand.py move` runs this.

    tools/place_by_hand.py move ROOM --to=X,Y[,Z] --evidence="the user's words" [--carry] [--dry-run] [--spec=FILE]
    tools/place_by_hand.py move ROOM --by=DX,DY[,DZ] ...
    tools/place_by_hand.py move ROOM --block=ROOM2,ROOM3 --by=DX,DY ...   # several rooms by one vector

ROOM is a map id (8469 or map:8469). The room's line is the spec line of tools/place_by_hand/ that states it in the
world's frame (`"room": "map:ID"`, frame ""); a room no spec places needs --spec=FILE and its world line already in the
layer. Before writing, every hand row tied to the room's old cell or key is listed:

- shift: absolute points inside the old cell: rivers_hand.json course points, a space's portal `at` (layout_hand.json
  and every spec stating it);
- by hand: rows whose meaning is a side or a place in the cell, which no vector can carry: readings.json rows of the
  room with a `side` (a waterfall), and of the rooms whose cells touched the old one, on the side facing it;
  sides_hand.json lines naming the room's sides; land_hand.json rows with sides or a direction (rock_edges, ridges,
  open_water_sides) and summits and horns standing in the cell;
- travels: rows that name the room and mean the same wherever it stands (heights_hand.json statements, land_hand.json
  lakes, walks, not_canyon, not_crest...).

Without --carry a move with any shift or by-hand row is refused, naming each (exit 1). With --carry the shift rows move
by the room's vector and the by-hand rows are printed to be checked after the apply; then the spec line's `at` is
written (its evidence gains the move and the old place) and the spec is applied (place_by_hand apply: a room left lost
or in a clash puts the layer back). Half-cell moves are plain float positions. On 2026-12-01 MAPEDIT.1119's room had
been "moved" twice on the page and never touched; when it was moved, the river, the waterfall reading and the hidden
way down each had to be found and moved by hand.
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
from bake import hand_layers  # noqa: E402  (the one reader of the hand layers, BAKE.8)
from bake import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
OVERLAYS = ("data", "overlays")
SPECS = ("tools", "place_by_hand")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
# land_hand.json sections whose rows name rooms and mean a side or a direction (by hand) or nothing of place (travel).
LAND_SIDED = ("rock_edges", "ridges")
LAND_PLACED = ("summits", "horns")


@dataclass
class Tie:
    kind: str  # shift | hand | travels
    where: str  # file and row, as a person finds it
    text: str = ""
    points: list = field(default_factory=list)  # (container, index) of the [x, y] to shift, for shift ties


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
    """A hand layer (bake/hand_layers.py LAYERS name) of the checkout at `root`, read by its one reader; a copy, as
    the reader caches what it returns."""
    return copy.deepcopy(hand_layers.read(layer_path(root, name)))


def layer_path(root: str, name: str) -> str:
    return os.path.join(root, *OVERLAYS, hand_layers.LAYERS[name][0])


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
    """Every hand row tied to the moving rooms' old cells or keys. `keys`: map id -> overlay key, for every room a row
    may name (the moving rooms and their neighbours)."""
    boxes = [cell_box(room) for room in rooms]
    ids = {room.id for room in rooms}
    moving_keys = {room.key for room in rooms}
    out: list[Tie] = []

    rivers = hand(root, "rivers")
    for course in rivers.get("courses", []):
        hit = [index for index, point in enumerate(course.get("points", [])) if inside(point, boxes)]
        if hit:
            out.append(Tie("shift", "rivers_hand.json %s" % course.get("id"),
                           "%d of its points in the old cell" % len(hit), [(course["points"], index) for index in hit]))

    layer = hand(root, "layout")
    for space_id, space in sorted(layer.get("spaces", {}).items()):
        for portal_key, portal in sorted((space.get("portals") or {}).items()):
            at = portal.get("at")
            if isinstance(at, list) and inside(at, boxes):
                out.append(Tie("shift", "layout_hand.json %s portal %s" % (space_id, portal_key), "at %s" % at,
                               [(portal, "at")]))

    readings = hand(root, "readings").get("rooms", {})
    for key in sorted(moving_keys):
        for name, row in sorted((readings.get(key) or {}).items()):
            if isinstance(row, dict) and "side" in row:
                out.append(Tie("hand", "readings.json %s %s" % (key, name), "side %s" % row["side"]))
    for other_id, at, size, name in world_lines(root):
        if other_id in ids or other_id not in keys or not owns(layer, keys[other_id], name):
            continue
        box = cell_box(Room(other_id, keys[other_id], list(at), list(size)))
        for moving in boxes:
            side = facing(moving, box)
            if not side:
                continue
            for name, row in sorted((readings.get(keys[other_id]) or {}).items()):
                if isinstance(row, dict) and row.get("side") == side:
                    out.append(Tie("hand", "readings.json %s %s (map:%s, beside the old cell)" % (keys[other_id], name, other_id),
                                   "side %s faces the old cell" % side))
            for name, line in sorted(load(root, *OVERLAYS, "sides_hand.json").get("lines", {}).items()):
                if "%s %s" % (other_id, side) in line.get("sides", []):
                    out.append(Tie("hand", "sides_hand.json %s" % name, "%s %s faces the old cell" % (other_id, side)))

    for name, line in sorted(load(root, *OVERLAYS, "sides_hand.json").get("lines", {}).items()):
        named = [side for side in line.get("sides", []) if side.split(" ")[0] in ids]
        if named:
            out.append(Tie("hand", "sides_hand.json %s" % name, ", ".join(named)))

    land = hand(root, "land")
    for section, rows in sorted(land.items()):
        if section == "open_water_sides" and isinstance(rows, dict):
            for room_id, sides in sorted(rows.items()):
                if room_id in ids:
                    out.append(Tie("hand", "land_hand.json open_water_sides %s" % room_id, ", ".join(sides)))
            continue
        if not isinstance(rows, list):
            continue
        for row in rows:
            if not isinstance(row, dict):
                continue
            if section in LAND_PLACED:
                if isinstance(row.get("at"), list) and inside(row["at"], boxes):
                    out.append(Tie("hand", "land_hand.json %s %s" % (section, row.get("id")), "at %s in the old cell" % row["at"]))
                continue
            named = {str(row.get("room", ""))} | {str(value) for value in row.get("rooms", []) + row.get("shore", [])}
            if named & ids:
                kind = "hand" if section in LAND_SIDED else "travels"
                out.append(Tie(kind, "land_hand.json %s %s" % (section, row.get("id")), section))

    for row in hand(root, "heights").get("statements", []):
        if {str(value) for value in row.get("rooms", [])} & ids:
            out.append(Tie("travels", "heights_hand.json %s" % row.get("id"), row.get("kind", "")))
    return out


def shifted(point, vector):
    return [round(point[0] + vector[0], 4), round(point[1] + vector[1], 4)] + list(point[2:])


def carry(root: str, found: list[Tie], vector, portal_keys: dict[str, str]) -> list[str]:
    """Shift every shift tie by the vector, in the overlay files and in the specs that state the same portal. The
    files written. `portal_keys`: overlay key -> map id, to find a portal in a spec (where it is said as map:<id>)."""
    written = []
    if any(tie.where.startswith(hand_layers.LAYERS["rivers"][0]) for tie in found if tie.kind == "shift"):
        rivers = hand(root, "rivers")
        by_id = {course.get("id"): course for course in rivers.get("courses", [])}
        for tie in found:
            if tie.kind == "shift" and tie.where.startswith(hand_layers.LAYERS["rivers"][0]):
                course = by_id[tie.where.split(" ", 1)[1]]
                for _, index in tie.points:
                    course["points"][index] = shifted(course["points"][index], vector)
        path = layer_path(root, "rivers")
        with open(path, "w") as handle:
            handle.write(json.dumps(rivers, indent="\t", ensure_ascii=False) + "\n")
        written.append(path)
    portals = [tie for tie in found if tie.kind == "shift" and " portal " in tie.where]
    if portals:
        import place_by_hand  # noqa: PLC0415
        place_by_hand.LAYER = layer_path(root, "layout")
        layer = place_by_hand.load_layer()
        moves = []
        for tie in portals:
            space_id, portal_key = re.match(r"layout_hand\.json (\S+) portal (.+)$", tie.where).groups()
            portal = layer["spaces"][space_id]["portals"][portal_key]
            moves.append((portal_key, list(portal["at"])))
            portal["at"] = shifted(portal["at"], vector)
        place_by_hand.write_layer(layer)
        written.append(place_by_hand.LAYER)
        for path in spec_files(root):
            with open(path) as handle:
                text = handle.read()
            spec = json.loads(text)
            changed = False
            for space in (spec.get("spaces") or {}).values() if isinstance(spec, dict) else []:
                for said, portal in (space.get("portals") or {}).items():
                    for portal_key, was in moves:
                        if spec_key(said, portal_keys) == portal_key and portal.get("at") == was:
                            portal["at"] = shifted(was, vector)
                            changed = True
            if changed:
                write_spec(path, text, spec)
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


def move_line(path: str, room: Room, to: list, evidence: str) -> None:
    """The spec line's `at` to the new middle; its evidence gains the move and the old place."""
    with open(path) as handle:
        text = handle.read()
    spec = json.loads(text)
    for entry in spec.get("rooms", []):
        if isinstance(entry, dict) and entry.get("room") == "map:" + room.id and not entry.get("frame"):
            was = list(entry["at"])
            entry["at"] = [float(value) for value in to]
            entry["evidence"] = "%s MOVED %s (was %s, tools/place_by_hand.py move)." % (
                entry.get("evidence", "").rstrip(), evidence.strip(), was)
    write_spec(path, text, spec)


def report(found: list[Tie]) -> str:
    order = {"shift": 0, "hand": 1, "travels": 2}
    label = {"shift": "shift", "hand": "BY HAND", "travels": "travels"}
    return "\n".join("  %-8s %s: %s" % (label[tie.kind], tie.where, tie.text)
                     for tie in sorted(found, key=lambda tie: (order[tie.kind], tie.where)))


def vector_of(rooms: list[Room], to: list | None, by: list | None) -> list[float]:
    if by is not None:
        return [float(value) for value in (by + [0.0, 0.0, 0.0])[:3]]
    first = rooms[0].at
    full = (to + [first[2] if len(first) > 2 else 0.0])[:3]
    return [float(full[index]) - float((first + [0.0])[index]) for index in range(3)]


def move(root: str, rooms: list[Room], vector, evidence: str, keys: dict[str, str], carry_ties: bool,
         dry_run: bool, out=print) -> tuple[int, list[Tie]]:
    """List the ties; refuse (1) without --carry when any must shift or be read by hand; else carry and rewrite the
    rooms' spec lines (the caller applies the specs). (exit code, ties)."""
    found = ties(root, rooms, keys)
    out("tied to %s (moving by %s):" % (", ".join("map:" + room.id for room in rooms), vector))
    out(report(found) or "  nothing")
    blocking = [tie for tie in found if tie.kind in ("shift", "hand")]
    if dry_run:
        return 0, found
    if blocking and not carry_ties:
        out("REFUSED: %d tied row(s) above would stay where the room was; move with --carry (shift rows move with it, "
            "BY HAND rows are listed to be checked) or change them first" % len(blocking))
        return 1, found
    for path in carry(root, found, vector, {key: id for id, key in keys.items()}):
        out("carried: %s" % os.path.relpath(path, root))
    for room in rooms:
        to = [room.at[index] + vector[index] for index in range(2)] + [(room.at + [0.0])[2] + vector[2]]
        move_line(room.spec, room, to, evidence)
        out("moved map:%s %s -> %s in %s" % (room.id, room.at, to, os.path.relpath(room.spec, root)))
    hand = [tie for tie in found if tie.kind == "hand"]
    if hand:
        out("CHECK BY HAND after the apply (a side or a place no vector carries):\n" + report(hand))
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
    code, _ = move(ROOT, rooms, vector, flags["evidence"], keys, "carry" in flags, "dry-run" in flags)
    if code or "dry-run" in flags:
        return code
    for path in sorted({room.spec for room in rooms}):
        with open(path) as handle:
            spec = json.load(handle)
        overlay = place_by_hand.empty_overlay()
        try:
            place_by_hand.apply(spec, overlay, False)
        finally:
            os.unlink(overlay)
    print("applied; run tools/place_by_hand.py check on the spec, and look at the BY HAND rows above")
    return 0


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.exit(main(sys.argv[1:]))
