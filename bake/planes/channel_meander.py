"""The bent centre line of a room-to-room channel (FIX.295): planes_faces.carve_and_fill() measures each point's way to the
straight line between two rooms from the point moved by the world's own meander, so the water drawn there winds. It moves a point
by under MEANDER points a way, less than water_verdict.CHANNEL_HALF, so the straight line's own points stay wet."""
from __future__ import annotations

import numpy as np

from bake.shared.grid import shift
from bake.shared.noise import value_noise

MEANDER = 1.0
MEANDER_SCALE = 12.0
MEANDER_PHASE = 3.0
PAIRS = ((0, 1), (1, 1), (1, 0), (1, -1))
STILL_HOLD = 1
STRUCTURE_HOLD = 4
STILL_EASE = 4
STILL_DROP = 0.3


def bend_share(shape, segs, fixed, decks, j0, i0):
    """How much of its bend each point of the window has, 0..1: none where something fixed stands at the water, all of it STILL_EASE
    points further out. Fixed are the dry rooms' cores and abutments (`fixed`, a mask of the window or None), held STILL_HOLD points
    off, and, held STRUCTURE_HOLD points off, the bridges' decks (`decks`, a mask) and every channel that falls by STILL_DROP or
    STILL_DROP or more: its lip, which is drawn straight."""
    built = np.array(decks, bool)
    for seg in segs:
        if seg[2] - seg[3] >= STILL_DROP:
            a, b = np.array(seg[0]) - (i0, j0), np.array(seg[1]) - (i0, j0)
            i, j = np.rint((a + b) / 2.0).astype(int)
            if 0 <= i < shape[1] and 0 <= j < shape[0]:
                built[j, i] = True
    share = _eased(built, STRUCTURE_HOLD)
    return share if fixed is None else np.minimum(share, _eased(fixed, STILL_HOLD))


def _eased(near, hold):
    """0 within `hold` points of the mask `near`, 1 from STILL_EASE points further out."""
    near = np.array(near, bool)
    steps = np.full(near.shape, float(hold + STILL_EASE))
    for k in range(hold + STILL_EASE):
        steps[near & (steps > k)] = k
        near = near | shift(near, 1, 0) | shift(near, -1, 0) | shift(near, 0, 1) | shift(near, 0, -1)
    return np.clip((steps - hold) / STILL_EASE, 0.0, 1.0)


def meander_points(xa, xb, ya, yb, j0, i0, seg, rooms, share):
    """(X, Y) of the window's columns `xa`..`xb` and rows `ya`..`yb` (the window begins at row j0, column i0 of the world's grid) to
    measure the channel `seg` from: bent for a channel of the rooms of water `rooms` that is no canyon (bank rise under 2), as they
    are for a canyon's walls and a hand course, which has its own line."""
    Y, X = np.mgrid[ya:yb, xa:xb].astype(np.float64)
    if not _bent(seg, rooms):
        return X, Y
    w = share[ya:yb, xa:xb]
    return X + w * _swing(Y + j0, 31.7), Y + w * _swing(X + i0, 47.1)


def closing_pairs(segs, seg_at, rooms, again, share):
    """(dy, dx, own) of the four ways the planes stage closes a gap with water on both sides: `own` marks the points (seg_at: each
    one's nearest channel) whose own bent channel runs that way. There the two sides are the bays of one shore, not two waters,
    and filling between them would draw the shore straight again."""
    runs = [int(round(np.arctan2(s[1][1] - s[0][1], s[1][0] - s[0][0]) / (np.pi / 4.0))) % 4 if _bent(s, rooms) else -1 for s in segs]
    way = np.array(runs + [-1])[np.where(seg_at >= 0, seg_at, len(segs))]
    way = np.where(share >= 0.5, way, -1)
    return [(dy, dx, (way == n) | (again & (way >= 0))) for n, (dy, dx) in enumerate(PAIRS)]


def _bent(seg, rooms):
    return seg[6][2] < 2.0 and seg[7][0] in rooms


def _swing(t, salt):
    phase = MEANDER_PHASE * value_noise(t / MEANDER_SCALE + salt, np.full(t.shape, 0.5))
    return MEANDER * np.sin(2.0 * np.pi * t / MEANDER_SCALE + phase)
