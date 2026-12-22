"""A needle or a pit of land: the one owner of the word (FEAT.517; the coordinator, 2026-12-05, on the user's "The needles got to be fixed
though"). A point of the land standing more than NEEDLE units over all the land within `reach` points round it is a needle; under all of
it, a pit. A correct land has none: a smooth peak a grid can carry (its finest wave 8 points or more) stands well under a unit over its
neighbours. The rule tests (tests/test_surface_blend.py NoNeedles, tests/test_constraint_pieces.py) and the ground census
(bake/tools/ground_census.py, two points round) read it here."""
from __future__ import annotations

import numpy as np

NEEDLE = 1.0
POINTS = 1 << 16


def _apart(c, around, rise):
    """(needles, pits) of the points `c` against the arrays `around`, one for each point round them."""
    hi = next(around).copy()
    lo = hi.copy()
    for side in around:
        np.maximum(hi, side, out=hi)
        np.minimum(lo, side, out=lo)
    return c - hi > rise, lo - c > rise


def _offsets(reach):
    return [(dj, di) for dj in range(-reach, reach + 1) for di in range(-reach, reach + 1) if dj or di]


def spikes(h, reach=1, rise=NEEDLE):
    """(needles, pits): boolean maps of the points more than `rise` over / under every point within `reach` points round them (the box's
    rim excluded)."""
    H = np.asarray(h, np.float64)
    r = reach
    rows, cols = H.shape
    needles = np.zeros(H.shape, bool)
    pits = np.zeros(H.shape, bool)
    around = (H[r + dj:rows - r + dj, r + di:cols - r + di] for dj, di in _offsets(r))
    needles[r:-r, r:-r], pits[r:-r, r:-r] = _apart(H[r:-r, r:-r], around, rise)
    return needles, pits


def spikes_at(h, j, i, reach=1, rise=NEEDLE):
    """spikes(h)[j, i] at those points alone, none of them on the box's rim."""
    needles, pits = np.zeros(len(j), bool), np.zeros(len(j), bool)
    for a in range(0, len(j), POINTS):
        J, I = j[a:a + POINTS], i[a:a + POINTS]
        around = (h[J + dj, I + di].astype(np.float64) for dj, di in _offsets(reach))
        needles[a:a + POINTS], pits[a:a + POINTS] = _apart(h[J, I].astype(np.float64), around, rise)
    return needles, pits
