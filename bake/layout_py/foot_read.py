"""FootRead (src/shared/map/foot_read.gd) over the layout state: whether a space's foot cuts the land or blends with it, and the ground
its foot is drawn with (the terrain its entry states, else its outside room's)."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout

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
