"""GroundEdges' layout reads (bake/ground/ground_edges.gd): the room on a ground cell round a room (cell_room) and the rooms of a cell
standing on their space's ground storey (on_ground)."""
from __future__ import annotations

from bake.layout_py import land_read, map_layout


def storey_in_space(layout, rid):
    subs = layout.lifted.subs
    return int(subs.get(rid, 0)) if subs else 0


def on_ground(layout, there):
    if len(there) < 2:
        return there
    kept = [room for room in there if storey_in_space(layout, str(room)) == 0]
    return kept if kept else there


def river_cell(layout, cell):
    return layout.land.river_cells.get(cell, "") if layout.paths_drawn else ""


def cell_room(layout, rid, east, south):
    cell = map_layout.around_cell(layout, rid, east, -south)
    there = on_ground(layout, map_layout.rooms_at(layout, map_layout.frame_of(layout, rid), cell))
    other = land_read.facing_in(layout, "", there)
    if not other and layout.paths_drawn:
        return river_cell(layout, cell)
    if other and not map_layout.water(layout, other) and land_read.under_bridge(layout, other) and land_read.facing_in(layout, rid, there) != other:
        return ""
    return other
