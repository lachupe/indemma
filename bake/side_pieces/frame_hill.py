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


def woodland(hill, land, px, py, open_kind):
    if not hill.groves:
        return []
    x, y = np.meshgrid(px - CELL_MIDDLE, py - CELL_MIDDLE)
    clear = land.slope & (land.kind == open_kind) & (land.water == 0) & hill.inside(x, y)
    around = np.lib.stride_tricks.sliding_window_view(np.pad(clear, 2), (5, 5))
    clear = around.all(axis=(-2, -1))
    heights = np.lib.stride_tricks.sliding_window_view(np.pad(land.height, 1, mode="edge"), (3, 3))
    clear &= np.ptp(heights, axis=(-2, -1)) < 3.2
    sites = []
    for cx, cy, rx, ry, species in hill.groves:
        radius = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
        for j, i in zip(*np.nonzero(clear & (radius < 1)), strict=True):
            seed = (round(x[j, i] * 256) * 73856093 ^ round(y[j, i] * 256) * 19349663) & 0xFFFFFFFF
            seed = (seed ^ seed >> 16) * 2654435761 & 0xFFFFFFFF
            if (seed & 255) < 70 * (1 - radius[j, i]):
                sites.append((seed, int(j), int(i), species))
    trees = []
    for seed, j, i, species in sorted(sites):
        if not clear[j, i]:
            continue
        clear[j - 2:j + 3, i - 2:i + 3] = False
        high = (10 if species == "pine" else 7) + ((seed >> 8) % 70) / 10
        trees.append([j * len(px) + i, species, high, round((seed >> 16) * 0.000095874, 4)])
    return trees
