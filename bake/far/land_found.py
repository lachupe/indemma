"""Where the mouths hidden on their face lie in the near land's tiles (FIX.2069): step 8f draws each tile they touch once more with all of
them found (bake/far/far_levels.py), step 8n writes what differs as one patch a mouth (bake/far/land_place.py). A mouth's land is its patch
of bake/planes/mouth_patch.py; its geometry here is the points it changes, in land_place points of the whole map."""
from __future__ import annotations

import numpy as np

from bake.far import land_place_file as lpf
from bake.far import land_shown
from bake.planes import mouth_patch

PREFIX = "found_"
REACH = 8
POINTS_PER_CELL = land_shown.POINTS
HALF_CELL = POINTS_PER_CELL // 2
TEXEL_POINTS = 4


def name_of(key):
    return "%s%d_%d" % (PREFIX, *key)


def geometry(patch, box):
    columns, rows = [np.zeros(0, int)], [np.zeros(0, int)]
    for part, scale, middle in (("h", 1, 0), ("c", 1, 0), ("f", TEXEL_POINTS, TEXEL_POINTS // 2)):
        j, i, _values = mouth_patch.points(patch.get(part))
        columns.append(scale * i + middle)
        rows.append(scale * j + middle)
    return (POINTS_PER_CELL * box["west"] - HALF_CELL + np.concatenate(columns),
            -POINTS_PER_CELL * box["north"] - HALF_CELL + np.concatenate(rows))


def within(key, shape, reach):
    left, top = lpf.corner_of(key)
    x, y = shape[0] - left + reach, shape[1] - top + reach
    inside = (x >= 0) & (y >= 0) & (x < lpf.POINTS + 2 * reach) & (y < lpf.POINTS + 2 * reach)
    return x[inside], y[inside]


def meets(key, shape):
    return bool(within(key, shape, REACH)[0].size)


def grown_once(mask):
    out = mask.copy()
    out[1:] |= mask[:-1]
    out[:-1] |= mask[1:]
    wide = out.copy()
    wide[:, 1:] |= out[:, :-1]
    wide[:, :-1] |= out[:, 1:]
    return wide


def shares(key, changed, mouths):
    size = lpf.POINTS + 2 * REACH
    near = []
    for _name, shape in mouths:
        mask = np.zeros((size, size), bool)
        x, y = within(key, shape, REACH)
        mask[y, x] = True
        near.append(mask)
    free = changed.copy()
    held = [np.zeros_like(changed) for _ in mouths]
    for _step in range(REACH + 1):
        for n, mask in enumerate(near):
            here = free & mask[REACH:-REACH, REACH:-REACH]
            held[n] |= here
            free &= ~here
            near[n] = grown_once(mask)
    return [(name, mine) for (name, _shape), mine in zip(mouths, held, strict=True)]


def points_found(points, patches):
    heights = np.array(points.heights)
    cuts = np.zeros(heights.shape, np.uint8) if points.cuts is None else np.array(points.cuts)
    for name in sorted(patches):
        mouth_patch.write(heights, patches[name].get("h"))
        mouth_patch.write(cuts, patches[name].get("c"))
    return land_shown.Points(points.box, heights, cuts, points.paint, points.levels)


def faces_found(faces, patches):
    out = np.array(faces)
    for name in sorted(patches):
        mouth_patch.write(out, patches[name].get("f"))
    return out
