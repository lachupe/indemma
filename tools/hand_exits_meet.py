#!/usr/bin/env python3
"""A hand placement never separates two rooms whose exit met on the map (MAPEDIT.1432, 2026-12-11).

    tools/hand_exits_meet.py                 every pair the shipped hand layer separates, and the count
    tools/hand_exits_meet.py ROOM ...        only the pairs that touch these map ids

Two rooms met on the map when MMapper's grid has them side by side across the exit (a level exit) or one straight over
the other (up and down). The lines are the hand layer's laid over the Pandora seed's, as the game's load merges them; a line
in a space the hand rejected is dead. Where both rooms have a line, their lines' rectangles (`at` the middle, `size` the cells)
and storeys are compared in their frame; where one has none, the line's room is moved from its MMapper cell by its own
`at` - `was` and the other stays on its cell. The pair is separated when the two stand in one frame and no longer
meet: not on one storey side by side across that side, or not a storey apart one over the other. Where a hillside is stated on their frame
(`hillside`, bake/inputs/hillside_spec.py) and one of them stands on it, they meet side by side where their floors do, whatever their
storeys and the exit's word (bake/layout_py/town_hill.py beside()); a way up or down between two of them side by side is a stair where
the upper floor lies on the exit's side, at most a storey higher.
tools/place_by_hand.py apply refuses a spec whose lines separate a pair the layer did not already separate;
tests/test_hand_exits_meet.py holds the shipped layer to the ceiling of tests/hand_exits_meet_ratchet.json."""
from __future__ import annotations

import json
import os
import sys
from dataclasses import dataclass

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs.hillside_spec import FLOORS_MEET, Hillside  # noqa: E402
from bake.layout_py import overlay_schema  # noqa: E402
from bake.room_rules.room_facts import overlay as room_overlay  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402

ROOT = store_paths.ROOT
LAYER = os.path.join(ROOT, "data", "overlays", "layout_hand.json")
SEED = os.path.join(ROOT, "data", "overlays", "pandora_seed.json")
WORLD = ""
BESIDE_GAP = 0.02
BESIDE_OVERLAP = 0.25
LEVEL = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
VERTICAL = {"up": 1, "down": -1}
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}


@dataclass(frozen=True)
class Box:
    x: float
    y: float
    w: float
    h: float
    storey: float

    def west(self) -> float:
        return self.x - self.w / 2

    def east(self) -> float:
        return self.x + self.w / 2

    def south(self) -> float:
        return self.y - self.h / 2

    def north(self) -> float:
        return self.y + self.h / 2


@dataclass(frozen=True)
class Spot:
    frames: frozenset
    held: Box | None
    moved: Box | None
    hand: bool


@dataclass(frozen=True)
class Room:
    id: str
    key: str
    x: int
    y: int
    z: int
    exits: tuple


def room_key(room) -> str:
    from bake.shared import keys
    return keys.room_key(room.id, room.server)


def map_rooms(map_path: str | None = None) -> dict[str, Room]:
    from bake.shared import mapxml
    found = {}
    for room in mapxml.rooms_of(map_path or store_paths.map_path()):
        exits = tuple((exit.dir, tuple(exit.to)) for exit in room.exits)
        found[room.id] = Room(room.id, room_key(room), room.x, room.y, room.z, exits)
    return found


def space_members() -> dict[str, set[str]]:
    from bake.inputs.space_records import load_spaces
    return members_of(load_spaces())


def members_of(spaces: dict) -> dict[str, set[str]]:
    """Each room's space as the bake settles it (bake/layout_py/space_entries.py, layout_spaces.py): a space claims its `rooms` and
    `add` less its `remove`, and of several that claim a room the smallest holds it."""
    claimed = {}
    for space, record in spaces.items():
        if record.get("display") != "group":
            keys = {str(key) for field in ("rooms", "add") for key in record.get(field) or []}
            claimed[space] = keys - {str(key) for key in record.get("remove") or []}
    members: dict[str, set[str]] = {}
    for space in sorted(claimed, key=lambda each: (len(claimed[each]), each)):
        for key in claimed[space]:
            members.setdefault(key, {space})
    return members


def line_of(entry: dict) -> tuple[str, dict] | None:
    if "at" in entry.get("local", {}):
        return entry["local"].get("space", WORLD), entry["local"]
    if "at" in entry.get("position", {}):
        return WORLD, entry["position"]
    return None


def triple(values) -> list[float]:
    return [float(value) for value in values] + [0.0] * (3 - len(values))


def spot(room: Room, entry: dict | None, members: dict[str, set[str]]) -> Spot | None:
    cell = Box(float(room.x), float(room.y), 1.0, 1.0, float(room.z))
    if not entry or line_of(entry) is None:
        if entry and "size" in entry:
            return None
        frames = members.get(room.key) or {WORLD}
        return Spot(frozenset(frames), None, cell, False) if len(frames) == 1 else None
    frame, line = line_of(entry)
    at = triple(line["at"])
    w, h = triple((entry.get("size") or {}).get("cells") or [1.0, 1.0])[:2]
    held = Box(at[0], at[1], w, h, at[2])
    moved = None
    if "was" in line:
        was = triple(line["was"])
        moved = Box(room.x + at[0] - was[0], room.y + at[1] - was[1], w, h, room.z + at[2] - was[2])
    return Spot(frozenset({frame}), held, moved, line.get("origin") == "hand")


def boxes(a: Spot, b: Spot) -> tuple[Box, Box] | None:
    if a.frames != b.frames:
        return None
    if a.held is not None and b.held is not None:
        return a.held, b.held
    if a.moved is not None and b.moved is not None:
        return a.moved, b.moved
    return None


def overlap(low_a: float, high_a: float, low_b: float, high_b: float) -> float:
    return min(high_a, high_b) - max(low_a, low_b)


def enough(shared: float, a: float, b: float) -> bool:
    return shared >= min(BESIDE_OVERLAP, min(a, b) / 2) - 1e-6


def beside(a: Box, b: Box, direction: str) -> bool:
    if abs(b.storey - a.storey) > 0.5:
        return False
    if direction in ("east", "west"):
        gap = b.west() - a.east() if direction == "east" else a.west() - b.east()
        return abs(gap) <= BESIDE_GAP and enough(overlap(a.south(), a.north(), b.south(), b.north()), a.h, b.h)
    gap = b.south() - a.north() if direction == "north" else a.south() - b.north()
    return abs(gap) <= BESIDE_GAP and enough(overlap(a.west(), a.east(), b.west(), b.east()), a.w, b.w)


def stacked(a: Box, b: Box, direction: str) -> bool:
    if abs(b.storey - a.storey - VERTICAL[direction]) > 0.5:
        return False
    return enough(overlap(a.west(), a.east(), b.west(), b.east()), a.w, b.w) and \
        enough(overlap(a.south(), a.north(), b.south(), b.north()), a.h, b.h)


def meets(a: Box, b: Box, direction: str) -> bool:
    return beside(a, b, direction) if direction in LEVEL else stacked(a, b, direction)


def hills_of(layer: dict, rooms: dict[str, Room]) -> dict[str, Hillside]:
    id_of = {room.key: room.id for room in rooms.values()}
    return {space: Hillside(entry["hillside"], lambda key: id_of.get(key, key))
            for space, entry in (layer.get("spaces") or {}).items() if entry.get("hillside")}


def floor_of(hill: Hillside, room: str, box: Box, point: tuple[float, float]) -> float:
    return float(hill.floor(room, *point)) if hill.holds(room) else (box.storey - hill.storey) * LEVEL_HEIGHT


def line_between(a: Box, b: Box, direction: str) -> tuple[float, float]:
    if direction in ("east", "west"):
        return (a.east() if direction == "east" else a.west()), (max(a.south(), b.south()) + min(a.north(), b.north())) / 2
    return (max(a.west(), b.west()) + min(a.east(), b.east())) / 2, (a.north() if direction == "north" else a.south())


def drawn_meet(low: str, high: str, frames: frozenset, a: Box, b: Box, direction: str, hills: dict[str, Hillside]) -> bool:
    hill = hills.get(next(iter(frames))) if len(frames) == 1 else None
    if hill is None or not (hill.holds(low) or hill.holds(high)):
        return meets(a, b, direction)
    if direction in VERTICAL and meets(a, b, direction):
        return True
    level = Box(b.x, b.y, b.w, b.h, a.storey)
    for side in [direction] if direction in LEVEL else LEVEL:
        if beside(a, level, side):
            point = line_between(a, b, side)
            rise = floor_of(hill, high, b, point) - floor_of(hill, low, a, point)
            return abs(rise) <= FLOORS_MEET or (direction in VERTICAL and 0.0 < rise * VERTICAL[direction] <= LEVEL_HEIGHT)
    return False


def met_on_map(a: Room, b: Room, direction: str) -> bool:
    if direction in LEVEL:
        dx, dy = LEVEL[direction]
        return (b.x, b.y, b.z) == (a.x + dx, a.y + dy, a.z)
    if direction in VERTICAL:
        return (b.x, b.y, b.z) == (a.x, a.y, a.z + VERTICAL[direction])
    return False


def pair(a: Room, b: Room, direction: str) -> tuple[str, str, str]:
    if int(a.id) <= int(b.id):
        return a.id, b.id, direction
    return b.id, a.id, OPPOSITE[direction]


def separated(rooms: dict[str, Room], layer: dict, members: dict[str, set[str]],
              only: set[str] | None = None) -> list[tuple[str, str, str]]:
    lines = layer.get("rooms", {})
    hills = hills_of(layer, rooms)
    places: dict[str, Spot | None] = {}

    def place(room: Room) -> Spot | None:
        if room.id not in places:
            places[room.id] = spot(room, lines.get(room.key), members)
        return places[room.id]
    found = set()
    for room in rooms.values():
        for direction, targets in room.exits:
            for target in targets:
                other = rooms.get(target)
                if other is None or not met_on_map(room, other, direction):
                    continue
                if only is not None and room.id not in only and other.id not in only:
                    continue
                here, there = place(room), place(other)
                if here is None or there is None or not (here.hand or there.hand):
                    continue
                drawn = boxes(here, there)
                if drawn is not None and not drawn_meet(room.id, other.id, here.frames, drawn[0], drawn[1], direction, hills):
                    found.add(pair(room, other, direction))
    return sorted(found, key=lambda item: (int(item[0]), int(item[1]), item[2]))


def load_layer(path: str = LAYER) -> dict:
    with open(path) as handle:
        return json.load(handle)


def over_seed(hand: dict) -> dict:
    merged = overlay_schema.empty()
    for part in (room_overlay.read_layer(SEED), hand):
        room_overlay.layer(merged, part, overlay_schema.GROUPS)
    rejected = {space for space, entry in merged["spaces"].items() if entry.get("state") == "rejected"}
    for entry in merged["rooms"].values():
        if entry.get("local", {}).get("space") in rejected:
            del entry["local"]
            if entry.get("size", {}).get("in") == "local":
                del entry["size"]
    return merged


def shipped(only: set[str] | None = None, layer: dict | None = None) -> list[tuple[str, str, str]]:
    return separated(map_rooms(), over_seed(layer if layer is not None else load_layer()), space_members(), only)


def newly_separated(before: dict, after: dict, only: set[str], rooms: dict[str, Room] | None = None,
                    members: dict[str, set[str]] | None = None) -> list[tuple[str, str, str]]:
    rooms = map_rooms() if rooms is None else rooms
    members = space_members() if members is None else members
    held = set(separated(rooms, over_seed(before), members, only))
    return [item for item in separated(rooms, over_seed(after), members, only) if item not in held]


def main(arguments: list[str]) -> int:
    only = {argument.removeprefix("map:") for argument in arguments} or None
    found = shipped(only)
    for low, high, direction in found:
        print("%s %s %s: the hand layer separates them" % (low, direction, high))
    print("separated exits: %d" % len(found))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
