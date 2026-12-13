"""FootRead (src/shared/map/foot_read.gd) over the layout state: whether a space's foot cuts the land or blends with it, and the ground
its foot is drawn with (the terrain its entry states, else its outside room's), the rooms beside its cells and whether a miniature's
floor lies under the land."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice, map_layout, rect_index
from bake.layout_py.godot_values import PackedStringArray, Vector3, Vector3i
from bake.shared import grid, surface_rank

RIM_STEPS = 16


def cuts_land(layout, space):
    return str(map_layout.space(layout, space).get("footing", "")) == "cut"


def blends_with_land(layout, space):
    record = map_layout.space(layout, space)
    return map_layout.has_land(layout) and bool(record) and str(record.get("display", "")) != "miniature" \
        and not cuts_land(layout, space) and not bool(record.get("inside", True)) and "cells" not in record \
        and str(record.get("parent", map_layout.WORLD)) == map_layout.WORLD


def stated_ground(record):
    return bool(str(record.get("entry", {}).get("ground", "")))


def ground_terrain(catalogue, record, outside):
    if stated_ground(record):
        return str(record["entry"]["ground"])
    return catalogue.field(outside, "terrain", "FIELD") if outside in catalogue.rooms else "FIELD"


def footprint_rect(layout, space):
    fit = map_layout.space(layout, space).get("front_fit", {})
    half = gm.mul2(fit.get("size", gm.ZERO2), 0.5)
    return gm.rect2(gm.sub2(fit.get("at", gm.ZERO2), half), gm.mul2(half, 2.0))


def beside_rooms(layout, cells, frame=map_layout.WORLD):
    return [[PackedStringArray(map_layout.rooms_at(layout, frame, gm.add3i(cell, map_layout.OFFSETS[side]))) for side in range(4)]
            for cell in cells]


def under_land(layout, space, cells):
    if not map_layout.miniature_space(layout, space) or layout.ground is None or not ground_choice.has_land(layout):
        return False
    entrance = int(map_layout.space(layout, space).get("front_level", 0))
    placed = layout.frames.spaces.get(space, {}).get("transform", gm.IDENTITY)
    floor_y = gm.transform_xform(placed, Vector3(0.0, rect_index.units(Vector3i(0, 0, entrance))[1], 0.0))[1]
    for cell in cells:
        for j in range(5):
            for i in range(5):
                land = ground_choice.land_at_point(layout, (cell[0] - 0.5 + i * 0.25) * grid.CELL_UNITS,
                                                   -(cell[1] - 0.5 + j * 0.25) * grid.CELL_UNITS)
                if land - surface_rank.LAND_UNDER - floor_y > grid.LEVEL_HEIGHT:
                    return True
    return False
