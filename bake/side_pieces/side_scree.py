"""A ridge's or escarpment's side the land does not close (side_pieces.run()'s fine_land branch): what the land beyond its line is, and where its
course stands (decided by Fable, 2026-11-22, after the user's "May we find out WHY it is walkable in this cases? And fit the problem here?").

Why the scree read walkable (MAPEDIT.624, 677, 690, 703, 751; measured on the ef78 land): every such course is a row of heaps about 1.2 tall,
the body's foot kind (side_compose.FOOT_KINDS), laid whatever the land beyond the line does. Scree is the foot of a real rise; on 117226 north,
5806 east and 117141 west the land is level across the side, so the row is the whole barrier, and the words' own closure ("a stone wall makes
further travel impossible", 117226; "old, hay-covered stonewall", 117141) was dropped for it.

shape() reads the land 2 to 6 units beyond the line, either way: "rise" where one side stands RISE over the line all along that stretch and
never falls DROP under it (scree is right there), "dip" where it falls DROP or more (a drop or a dip: the course stands on the room's rim,
side_rim.to_rim(), not down the slope), else "level". On a level or dipping side the course is the side's own kind as if there were no body
(side_compose's `fine_open`: STAGE 1, only where the words or the closure name it); with none the body's foot kind stays.
"""
from __future__ import annotations

import numpy as np

RISE = 1.0
DROP = 1.0
BEYOND = (2.0, 3.0, 4.0, 5.0, 6.0)
SAMPLES = 9


def shape(g, ground):
    """"rise", "dip" or "level": the land BEYOND the line of side `g`, either way (the median over SAMPLES points along it)."""
    us = np.linspace(0.5, max(g.L - 0.5, 0.5), SAMPLES)
    line = np.asarray(ground.at(*g.xy(us, np.zeros(SAMPLES))), float)
    out = []
    for sign in (1.0, -1.0):
        rows = np.array([np.asarray(ground.at(*g.xy(us, np.full(SAMPLES, sign * v))), float) - line for v in BEYOND])
        out.append((float(np.median(rows.min(axis=0))), float(np.median(rows.max(axis=0)))))
    if any(lo >= RISE for lo, _ in out) and not any(lo <= -DROP for lo, _ in out):
        return "rise"
    return "dip" if any(lo <= -DROP for lo, _ in out) else "level"
