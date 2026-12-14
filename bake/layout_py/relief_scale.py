"""ReliefScale (tools/found_gd/layout/relief_scale.gd): a world room the overlay shrinks for its relief, kept in the layout's rect scales."""
from __future__ import annotations

import math

from bake.layout_py import map_layout, rect_index

LOWEST = 0.70
HIGHEST = 1.0
NONE_EPSILON = 0.0005


def finite_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def asked(entry):
    if not isinstance(entry, dict) or not finite_number(entry.get("relief_scale")):
        return 1.0
    return min(max(float(entry["relief_scale"]), LOWEST), HIGHEST)


def eligible(layout, rid):
    if rid not in layout.rooms or map_layout.frame_of(layout, rid) != map_layout.WORLD or map_layout.space_of(layout, rid) != map_layout.WORLD:
        return False
    if map_layout.realised(layout, rid) or map_layout.group_of(layout, rid) != map_layout.WORLD:
        return False
    rects = layout.rects
    if rid in rects.sizes or rid in rects.centres or rid in rects.scales:
        return False
    return not layout.frames.fronts_from.get(rid, [])


def apply(layout, overlay):
    if overlay is None:
        return
    rooms = overlay.data.get("rooms", {})
    for key in rooms:
        scale = asked(rooms[key])
        if scale >= HIGHEST - NONE_EPSILON:
            continue
        rid = str(key)
        if eligible(layout, rid):
            layout.rects.scales[rid] = scale


def lone(layout, rid):
    if rect_index.relief_scale(layout, rid) >= HIGHEST - NONE_EPSILON:
        return False
    storey = map_layout.storey_of(layout, rid)
    for side in range(4):
        for other in map_layout.beside(layout, rid, side):
            if rect_index.relief_scale(layout, str(other)) < HIGHEST - NONE_EPSILON and map_layout.storey_of(layout, str(other)) == storey:
                return False
    return True
