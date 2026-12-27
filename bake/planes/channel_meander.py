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
SPECK = 6
CORNER_CUT = 4.0
CORNER_STEPS = 8
CORNER_STRAIGHT = -0.98


def bend_share(shape, segs, fixed, decks, j0, i0):
    """How much of its bend each point of the window has, 0..1: none where something fixed stands at the water, all of it STILL_EASE
    points further out. Fixed are the dry rooms' cores and abutments (`fixed`, a mask of the window or None), held STILL_HOLD points
    off, and, held STRUCTURE_HOLD points off, the bridges' decks (`decks`, a mask) and the middle of every channel that falls by
    STILL_DROP or more: the lip, which is drawn straight."""
    built = np.array(decks, bool)
    for seg in segs:
        if seg[2] - seg[3] >= STILL_DROP:
            a, b = np.array(seg[0]) - (i0, j0), np.array(seg[1]) - (i0, j0)
            i, j = np.rint((a + b) / 2.0).astype(int)
            if 0 <= i < shape[1] and 0 <= j < shape[0]:
                built[j, i] = True
    share = _eased(built, STRUCTURE_HOLD)
    return share if fixed is None else np.minimum(share, _eased(fixed, STILL_HOLD))


def channel_paths(segs, rooms, straight=()):
    """The centre line of each segment as an array of (i, j) points from its start to its end: straight, except where exactly two
    room-to-room channels that fall by less than STILL_DROP meet at a room and turn there. They then run through a quadratic curve
    that leaves each leg CORNER_CUT points (at most half the leg) before the room's centre, so the tube's outline turns round the
    bend instead of at a right angle. Deck links, the tags in `straight` (the hand falls), hand courses, canyons and junctions of
    more than two segments stay as they are."""
    paths = [np.array([sg[0], sg[1]], float) for sg in segs]
    ends = {}
    for n, sg in enumerate(segs):
        for at in (0, 1):
            ends.setdefault((round(sg[at][0], 1), round(sg[at][1], 1)), []).append((n, at))
    for _, joined in ends.items():
        if len(joined) != 2:
            continue
        (n, at_n), (m, at_m) = joined
        if n == m or not all(_cornerable(segs[k], rooms) and segs[k][7] not in straight for k in (n, m)):
            continue
        b = np.array(segs[n][at_n], float)
        legs = [np.array(segs[k][1 - at], float) - b for k, at in ((n, at_n), (m, at_m))]
        lengths = [float(np.hypot(*q)) for q in legs]
        if min(lengths) < 1e-6:
            continue
        u1, u2 = legs[0] / lengths[0], legs[1] / lengths[1]
        if float(u1 @ u2) <= CORNER_STRAIGHT:
            continue
        cut = min(CORNER_CUT, lengths[0] / 2.0, lengths[1] / 2.0)
        c1, c2 = b + u1 * cut, b + u2 * cut
        t = np.linspace(0.0, 1.0, CORNER_STEPS + 1)[:, None]
        curve = (1 - t) ** 2 * c1 + 2 * t * (1 - t) * b + t ** 2 * c2
        half = CORNER_STEPS // 2
        for k, at, arc in ((n, at_n, curve[:half + 1]), (m, at_m, curve[half:][::-1])):
            paths[k] = _with_arc(paths[k], at, arc)
    return paths


def _with_arc(path, at, arc):
    """`path` with its end `at` (1: last point, 0: first) replaced by `arc`, the curve's half from the leg's point to the middle."""
    return np.vstack([path[:-1], arc]) if at == 1 else np.vstack([arc[::-1], path[1:]])


def _cornerable(seg, rooms):
    return _bent(seg, rooms) and seg[7][0] != seg[7][1] and seg[2] - seg[3] < STILL_DROP


def path_distance(X, Y, path):
    """The distance in points of the points (X, Y) to the polyline `path` (points (i, j), in the same frame as X and Y)."""
    best = np.full(X.shape, np.inf)
    for a, b in zip(path[:-1], path[1:], strict=True):
        ab = b - a
        s = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(float(ab @ ab), 1e-9), 0.0, 1.0)
        best = np.minimum(best, np.hypot(X - (a[0] + s * ab[0]), Y - (a[1] + s * ab[1])))
    return best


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


def specks(wet):
    """The dry points of the pieces of at most SPECK points (4 ways) that water closes all round: the gaps a bent channel leaves
    where closing_pairs() closes nothing. A piece at the window's edge is not known to be shut in."""
    dry, none = ~wet, wet.size
    label = np.where(dry, np.arange(none, dtype=np.int32).reshape(wet.shape), np.int32(none))
    around = ((1, 0), (-1, 0), (0, 1), (0, -1))
    for _ in range(SPECK - 1):
        for dy, dx in around:
            label = np.where(dry, np.minimum(label, shift(label, dy, dx, fill=none)), label)
    goes_on = np.zeros(wet.shape, bool)
    goes_on[[0, -1], :] = goes_on[:, [0, -1]] = True
    for dy, dx in around:
        other = shift(label, dy, dx, fill=none)
        goes_on |= (other != none) & (other != label)
    large = np.bincount(label[dry], minlength=none + 1) > SPECK
    large[label[dry & goes_on]] = True
    return dry & ~large[label]


def shore_level(add, wet, lev, reach, drop):
    """(add, level): of the points `add` to be closed those that cross no face of `drop` between the water `reach` points round
    them, and their level, the lowest of it."""
    low, high = np.where(wet, lev, np.inf), np.where(wet, lev, -np.inf)
    lv, lv_hi = np.full(wet.shape, np.inf), np.full(wet.shape, -np.inf)
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            lv = np.minimum(lv, shift(low, dy, dx, fill=np.inf))
            lv_hi = np.maximum(lv_hi, shift(high, dy, dx, fill=-np.inf))
    return add & ~(lv_hi - lv >= drop), lv


def _bent(seg, rooms):
    return seg[6][2] < 2.0 and seg[7][0] in rooms


def _swing(t, salt):
    phase = MEANDER_PHASE * value_noise(t / MEANDER_SCALE + salt, np.full(t.shape, 0.5))
    return MEANDER * np.sin(2.0 * np.pi * t / MEANDER_SCALE + phase)
