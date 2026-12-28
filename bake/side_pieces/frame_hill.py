"""The hillside a town's space states (bake/inputs/hillside_spec.py), laid as its frame's own land (frame_land.make()): the ground is one
sloping surface where the hand says so, the rooms of the slope stand on it, and past its area it falls away at the grade of a town's own
land. A town without one is not read here at all.

  under a room  the slope's own room has its floor for land, one that climbs apart from it (`ramps`) and one the ground runs under (`over`)
                the lower of floor and slope; every other room keeps the land it has, so nothing is covered
  open ground   the higher of the slope and the land the other rooms spread, with grass on it; where the slope lies below its storey's own
                floor, the slope
  storeys       the slope is the land of the storey it is measured from, however high it stands: the game cuts it with that storey"""
from __future__ import annotations

import numpy as np

from bake.shared import grid, surface_rank

CELL_MIDDLE = 0.5


def held(hill, rid):
    return hill is not None and (hill.holds(rid) or rid in hill.over)


def floors(hill, rid, px, py):
    """The floor of a room of the slope on the lattice points `px` by `py` (frame_land.point_axes()), over its frame's zero."""
    x, y = np.meshgrid(px - CELL_MIDDLE, py - CELL_MIDDLE)
    return hill.floor(rid, x, y) + hill.storey * grid.LEVEL_HEIGHT


def floor_at(hill, rid, point, storey):
    """The floor of a room of the slope at one lattice point, over the level of the frame's storey `storey`."""
    return float(hill.floor(rid, point[0] - CELL_MIDDLE, point[1] - CELL_MIDDLE)) + (hill.storey - storey) * grid.LEVEL_HEIGHT


def area_rect(hill):
    return tuple(edge + CELL_MIDDLE for edge in hill.area)


def lay(hill, order, tops, owner, open_kind, kind, water, height, px, py):
    """Lays the slope into `height`, in place, and answers the points whose land it is."""
    x, y = np.meshgrid(px - CELL_MIDDLE, py - CELL_MIDDLE)
    zero = hill.storey * grid.LEVEL_HEIGHT
    slope = hill.height(x, y) + zero
    laid = np.zeros(height.shape, bool)
    for k, rid in enumerate(order):
        here = (owner == k) & (water == 0)
        if not held(hill, rid) or not here.any():
            continue
        floor = hill.floor(rid, x, y) + zero if hill.holds(rid) else np.full(height.shape, tops[rid])
        height[here] = np.minimum(floor, slope)[here]
        laid |= here
    ground = hill.fallen(x, y) + zero + surface_rank.offset("frame_land")
    inside = hill.inside(x, y)
    takes = (kind == open_kind) & (water == 0) & (owner < 0) & (inside & ((ground >= height) | (slope < zero)) | (ground > height))
    height[takes] = ground[takes]
    return laid | takes
