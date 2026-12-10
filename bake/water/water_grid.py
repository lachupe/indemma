"""The water stage's grid helpers (box mean, chamfer depth, dilation, the 4 and 8 neighbours), moved verbatim from bake/water/water_bake.py,
which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared.grid import shift


N4 = ((0, 1), (0, -1), (1, 0), (-1, 0))
N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))


def _box(a, r):
    """A box mean of radius r (points), zero outside."""
    p = np.pad(a, r)
    c = np.cumsum(np.cumsum(np.pad(p, ((1, 0), (1, 0))), 0), 1)
    k = 2 * r + 1
    H, W = a.shape
    return (c[k:k + H, k:k + W] - c[:H, k:k + W] - c[k:k + H, :W] + c[:H, :W]) / float(k * k)


def _depth_in(m, most):
    """Per point of the mask m its chamfer distance (points, 8 neighbours, the diagonal sqrt 2) to the nearest point outside it, up to
    most; 0 outside."""
    d = np.where(m, float(most), 0.0).astype(np.float32)
    for _ in range(int(math.ceil(most)) + 1):
        nd = d.copy()
        for dy, dx in N8:
            nd = np.minimum(nd, shift(d, dy, dx, 0.0) + (1.4142 if dx and dy else 1.0))
        nd = np.where(m, nd, 0.0)
        if np.array_equal(nd, d):
            break
        d = nd
    return d


def _dilate(m, steps=1):
    out = m.copy()
    for _ in range(steps):
        grown = out.copy()
        for dy, dx in N8:
            grown |= shift(out, dy, dx, False)
        out = grown
    return out
