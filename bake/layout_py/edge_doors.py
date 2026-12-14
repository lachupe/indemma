"""EdgeDoors (src/shared/map/edge_doors.gd) as the land layout holds it: the edge table's doors section installed on the catalogue
(catalogue meta `edge_doors`, BakeLoad's edge table for 6w and 8s), read by id and direction."""
from __future__ import annotations

from bake.layout_py.godot_values import GodotObject

SECTION = "doors"
HELD = "edge_doors"
LOOK = "look"
SIDES = ("west", "north", "east", "south")


class RowsUnported(NotImplementedError):
    pass


def of_table(table):
    section = table.get(SECTION, {})
    return GodotObject("EdgeDoors", {"faces": section if isinstance(section, dict) else {}, "rows": None})


def install(catalogue, table):
    made = of_table(table)
    catalogue.meta[HELD] = made
    return made


def of(catalogue):
    return None if catalogue is None else catalogue.meta.get(HELD)


def _rows(doors):
    if doors.rows is not None:
        raise RowsUnported("EdgeDoors over WorldRows (of_rows) is the game's reader, not the layout's")


def has(doors, rid, direction):
    _rows(doors)
    return rid + ":" + direction in doors.faces


def door(doors, rid, direction):
    _rows(doors)
    return doors.faces.get(rid + ":" + direction, {})


def look_at(doors, rid, side):
    if side < 0 or side >= len(SIDES):
        return ""
    return str(door(doors, rid, SIDES[side]).get(LOOK, ""))
