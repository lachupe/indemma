"""The height of the ground under a room that stands on a stated hillside, in metres from the room's own middle, east and north."""
from __future__ import annotations

from collections.abc import Callable

from bake.inputs import hillside_spec
from tools.hand_exits_meet import map_rooms, space_members, spot

CELL = 16.0
Ground = Callable[[object, object], object]


def grounds() -> dict[str, Ground]:
    members, found = space_members(), {}
    rooms = {room.key: room for room in map_rooms().values()}
    for space, stated in hillside_spec.read().items():
        hill = hillside_spec.Hillside(stated)
        for key in hill.rooms:
            at = spot(rooms[key], None, members) if key in rooms else None
            if at is not None and space in at.frames:
                found[key] = lambda east, north, hill=hill, cell=at.moved: hill.height(cell.x + east / CELL, cell.y + north / CELL)
    return found
