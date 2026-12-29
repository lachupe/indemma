"""The ground round a room named as a peak or summit stands below that room's floor (the coarse land and the mountain's relief).
Heights in units, distances in cells."""
from __future__ import annotations

import math
import re

import numpy as np

DROP = 3.0
NEAR = 3.0
SLOPE = 6.0
FADE = 6.0
CUT_MOST = 12.0
PASS_MOST = CUT_MOST / 2.0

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
    a cell. A free point is brought to floor - DROP within NEAR cells of the summit, SLOPE a cell more beyond, but let down by no
    more than PASS_MOST, which fades to nothing over the next FADE cells, and no lower than the guards allow; nothing is raised.
    It runs once on the coarse land and once on the relief over it, so the two together take CUT_MOST at the most."""
    out = h.copy()
    rows, cols = h.shape
    reach = int(math.ceil(NEAR + FADE)) + 1
    for (down, across), floor in summits:
        r0, r1 = max(down.start - reach * res, 0), min(down.stop + reach * res, rows)
        c0, c1 = max(across.start - reach * res, 0), min(across.stop + reach * res, cols)
        held = guard[r0:r1, c0:c1]
        spread = _spread(np.where(np.isnan(held), -np.inf, held), SLOPE / res)
        y, x = np.arange(r0, r1), np.arange(c0, c1)
        dy = np.maximum(np.maximum(down.start - y, y - (down.stop - 1)), 0) / res
        dx = np.maximum(np.maximum(across.start - x, x - (across.stop - 1)), 0) / res
        past = np.maximum(np.hypot(dy[:, None], dx[None, :]) - NEAR, 0.0)
        limit = np.maximum(floor - DROP + SLOPE * past, spread)
        most = PASS_MOST * np.maximum(1.0 - past / FADE, 0.0)
        part = out[r0:r1, c0:c1]
        out[r0:r1, c0:c1] = np.where(np.isnan(held), np.minimum(part, np.maximum(limit, h[r0:r1, c0:c1] - most)), part)
    return out
