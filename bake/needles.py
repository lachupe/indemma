"""A needle or a pit of land: the one owner of the word (FEAT.517; the coordinator, 2026-12-05, on the user's "The needles got to be fixed
though"). A point of the land standing more than NEEDLE units over all the land within `reach` points round it is a needle; under all of
it, a pit. A correct land has none: a smooth peak a grid can carry (its finest wave 8 points or more) stands well under a unit over its
neighbours. The rule tests (tests/test_surface_blend.py NoNeedles, tests/test_constraint_pieces.py) and the ground census
(bake/tools/ground_census.py, two points round) read it here."""
from __future__ import annotations

import numpy as np

NEEDLE = 1.0            # units over (under) all the land round a point


def spikes(h, reach=1, rise=NEEDLE):
    """(needles, pits): boolean maps of the points more than `rise` over / under every point within `reach` points round them (the box's
    rim excluded)."""
    H = np.asarray(h, np.float64)
    r = reach
    c = H[r:-r, r:-r]
    rows, cols = H.shape
    around = [H[r + dj:rows - r + dj, r + di:cols - r + di] for dj in range(-r, r + 1) for di in range(-r, r + 1) if dj or di]
    hi = np.max(around, axis=0)
    lo = np.min(around, axis=0)
    needles = np.zeros(H.shape, bool)
    pits = np.zeros(H.shape, bool)
    needles[r:-r, r:-r] = c - hi > rise
    pits[r:-r, r:-r] = lo - c > rise
    return needles, pits
