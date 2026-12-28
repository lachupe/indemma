"""The ground round a room named as a peak or summit stands below that room's floor (the coarse land and the mountain's relief).
Heights in units, distances in cells."""
from __future__ import annotations

import math
import re

import numpy as np

DROP = 3.0
NEAR = 3.0
SLOPE = 6.0
REACH_MOST = 40
CUT_MOST = 12.0

SUMMIT = re.compile(r"\b(?:peak|summit)\b", re.I)
ELSEWHERE = re.compile(r"\b(?:below|beneath|under|before|beside|between|toward|towards|near|shadow of|foot of|base of|slopes? of|"
                       r"(?:path|trail|way|road) to)\b.*\b(?:peak|summit)\b|\b(?:peak|summit) in the (?:passage|tunnel|cave)\b", re.I)


def names_summit(name, terrain, enclosed=(), water=()):
    """Whether a room of this name and terrain stands on a peak: a plural, or a peak seen from below or beside, is not stood on."""
    return bool(SUMMIT.search(name)) and not ELSEWHERE.search(name) and terrain not in enclosed and terrain not in water


def _spread(guard, fall):
    """guard raised until no point is more than `fall` a sample (its diagonals by their length) under a neighbour."""
    diagonal = fall * math.sqrt(2.0)
    while True:
        out = guard.copy()
        np.maximum(out[1:, :], out[:-1, :] - fall, out=out[1:, :])
        np.maximum(out[:-1, :], out[1:, :] - fall, out=out[:-1, :])
        np.maximum(out[:, 1:], out[:, :-1] - fall, out=out[:, 1:])
        np.maximum(out[:, :-1], out[:, 1:] - fall, out=out[:, :-1])
        np.maximum(out[1:, 1:], out[:-1, :-1] - diagonal, out=out[1:, 1:])
        np.maximum(out[:-1, :-1], out[1:, 1:] - diagonal, out=out[:-1, :-1])
        np.maximum(out[1:, :-1], out[:-1, 1:] - diagonal, out=out[1:, :-1])
        np.maximum(out[:-1, 1:], out[1:, :-1] - diagonal, out=out[:-1, 1:])
        if np.array_equal(out, guard):
            return out
        guard = out


def lowered(h, guard, summits, res):
    """h (rows x columns, `res` samples a cell) let down round each summit ((rows slice, columns slice) of its room, its floor).
    guard: NaN where the land is free, else the point stays as it is and the land beside it falls from this value by at most SLOPE
    a cell. A free point ends no higher than floor - DROP within NEAR cells of the summit, SLOPE a cell more beyond, and no
    lower than the guards allow, and is let down by at most CUT_MOST in all; nothing is raised."""
    out = h.copy()
    rows, cols = h.shape
    for (down, across), floor in summits:
        top, reach = floor - DROP, 0
        want = int(math.ceil(NEAR)) + 1
        while want > reach:
            reach = want
            r0, r1 = max(down.start - reach * res, 0), min(down.stop + reach * res, rows)
            c0, c1 = max(across.start - reach * res, 0), min(across.stop + reach * res, cols)
            most = float(h[r0:r1, c0:c1].max())
            want = min(int(math.ceil(NEAR + max(most - top, 0.0) / SLOPE)) + 1, REACH_MOST)
        wr0, wr1, wc0, wc1 = max(r0 - reach * res, 0), min(r1 + reach * res, rows), max(c0 - reach * res, 0), min(c1 + reach * res, cols)
        held = guard[wr0:wr1, wc0:wc1]
        spread = _spread(np.where(np.isnan(held), -np.inf, held), SLOPE / res)[r0 - wr0:r1 - wr0, c0 - wc0:c1 - wc0]
        y, x = np.arange(r0, r1), np.arange(c0, c1)
        dy = np.maximum(np.maximum(down.start - y, y - (down.stop - 1)), 0) / res
        dx = np.maximum(np.maximum(across.start - x, x - (across.stop - 1)), 0) / res
        away = np.hypot(dy[:, None], dx[None, :])
        limit = np.maximum(top + SLOPE * np.maximum(away - NEAR, 0.0), spread)
        free = np.isnan(guard[r0:r1, c0:c1])
        part = out[r0:r1, c0:c1]
        out[r0:r1, c0:c1] = np.where(free, np.minimum(part, np.maximum(limit, h[r0:r1, c0:c1] - CUT_MOST)), part)
    return out
