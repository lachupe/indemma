"""The pad of a house model: the model's drawn footprint over the rooms it stands on (MapRoof.build_turf_model()'s fit) and the level land round it."""
from __future__ import annotations

import math

from bake.planes.building_size import HOUSE_TALLEST, WALL_OUT
from bake.shared.grid import CELL_UNITS as CELL

MARGIN = 1.0


def footprint(rects, size, sides=()):
    w = min(r[0] for r in rects) * CELL - WALL_OUT
    s = min(r[1] for r in rects) * CELL - WALL_OUT
    e = max(r[2] for r in rects) * CELL + WALL_OUT
    n = max(r[3] for r in rects) * CELL + WALL_OUT
    sx, sy, sz = size
    tallest = HOUSE_TALLEST / sy if sy > 0 else math.inf
    hx = hy = 0.0
    for side in (sides or ("north", "east")):
        facing_ns = side in ("north", "south")
        across, deep = ((e - w), (n - s)) if facing_ns else ((n - s), (e - w))
        scale = min(max(across / sx, deep / sz), tallest)
        ex, ey = (sx * scale, sz * scale) if facing_ns else (sz * scale, sx * scale)
        hx, hy = max(hx, ex / 2.0), max(hy, ey / 2.0)
    return ((w + e) / 2.0 / CELL, (s + n) / 2.0 / CELL), (hx, hy)
