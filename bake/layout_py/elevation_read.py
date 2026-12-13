"""ElevationRead (src/shared/map/height/elevation_read.gd): how a room's rect sits on the grid, the rooms holding a point, and the
ledges and eased banks the elevation solve wrote between two rooms."""
from __future__ import annotations

import math

from bake.layout_py import godot_math, ground_choice, land_read, map_layout, rect_index, space_elevation
from bake.layout_py.godot_values import Vector3i
from bake.shared import exit_rule, vocab
from bake.shared import vec32 as v32

SAME = 0.05
PROBE = 0.03
CLIFF_REACH = v32.v3(0.6, 0.2, 4.0)
CLIFF_SHOULDER = v32.v2(0.8, 4.0)
SIDES = map_layout.HORIZONTAL


def roundf(value):
    return math.copysign(math.floor(abs(value) + 0.5), value)


def rects_equal_approx(a, b):
    return all(space_elevation.is_equal_approx(p, q) for p, q in zip(a, b))


def whole_cells(layout, rid):
    rect = map_layout.rect_of(layout, rid)
    for value in (rect[0] + 0.5, rect[1] + 0.5, rect[2], rect[3]):
        if abs(value - roundf(value)) > 0.001:
            return False
    return True


def on_grid(layout, rid):
    return map_layout.frame_of(layout, rid) == map_layout.WORLD and map_layout.storey_of(layout, rid) == 0


def by_cell(layout, rid):
    cell = map_layout.cell_of(layout, rid)
    if not rects_equal_approx(map_layout.rect_of(layout, rid), rect_index.cell_rect(cell)):
        return False
    frame = map_layout.frame_of(layout, rid)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            for other in map_layout.rooms_at(layout, frame, godot_math.add3i(cell, Vector3i(dx, dy, 0))):
                if not whole_cells(layout, str(other)):
                    return False
    return True


def rooms_holding(layout, frame, storey, point):
    return [other for other in map_layout.rooms_at(layout, frame, rect_index.cell_at(point, storey))
            if v32.has_point(map_layout.rect_of(layout, str(other)), point)]


def standing_in(layout, there, asker):
    return land_read.facing_in(layout, asker, there)


def water_level(layout, rid):
    return map_layout.has_land(layout) and map_layout.frame_of(layout, rid) == map_layout.WORLD \
        and map_layout.terrain_of(layout, rid) in vocab.terrain("open_water") and abs(ground_choice.raise_of(layout, rid)) <= SAME \
        and not map_layout.is_deck(layout, rid)


def level_floor(layout, rid):
    return map_layout.has_land(layout) and map_layout.frame_of(layout, rid) == map_layout.WORLD and map_layout.built_or_dug(layout, rid) \
        and abs(ground_choice.raise_of(layout, rid)) <= SAME and not map_layout.deathtrap(layout, rid)


def joined_across(rooms, rid, side, other):
    return other in exit_rule.of_room(rooms, rid, SIDES[side]) or rid in exit_rule.of_room(rooms, other, SIDES[(side + 2) % 4])


def _way_between(layout, rid, other, key):
    if not land_read.has_ledge(layout, rid):
        return False
    for a, b in ((rid, other), (other, rid)):
        way = land_read.border_way(layout, a, "up")
        if bool(way.get(key, False)) and str(way.get("to", "")) == b:
            return True
    return False


def eased_between(layout, rid, other):
    return _way_between(layout, rid, other, "eased")


def ledge_between(layout, rid, other):
    return _way_between(layout, rid, other, "ledge")
