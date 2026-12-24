from __future__ import annotations

import numpy as np


def box_mask(shape, origin, box):
    m = np.zeros(shape, bool)
    j0, i0 = origin
    c0, c1, c2, c3 = box
    a0, a1, b0, b1 = max(c2 - j0, 0), min(c3 - j0, shape[0]), max(c0 - i0, 0), min(c1 - i0, shape[1])
    if a0 < a1 and b0 < b1:
        m[a0:a1, b0:b1] = True
    return m


def claims(shape, origin, boxes):
    n = np.zeros(shape, np.int16)
    for b in boxes:
        n += box_mask(shape, origin, b)
    return n


def takes(mask, box, owner, k, counts, keep=(), give=()):
    other_core = (counts - box.astype(np.int16)) > 0
    free = (owner < 0) | (owner == k) | np.isin(owner, list(give))
    return mask & (free | (~other_core & ~np.isin(owner, list(keep))))


EPS = 1e-6


def _rect(r):
    return tuple(float(v) for v in r[:4]) if r is not None and len(r) >= 4 else None


def same_rect(a, b):
    a, b = _rect(a), _rect(b)
    return a is not None and b is not None and all(abs(x - y) <= EPS for x, y in zip(a, b))


def inside(rect, other):
    a, b = _rect(rect), _rect(other)
    if a is None or b is None or same_rect(a, b):
        return False
    return (a[0] >= b[0] - EPS and a[1] >= b[1] - EPS and a[0] + a[2] <= b[0] + b[2] + EPS and a[1] + a[3] <= b[1] + b[3] + EPS)


def yields_to(i, rects):
    return [o for o, r in rects.items() if o != i and inside(rects.get(i), r)]


MIN_SIDE = 2


def stand_block(points, rect, box, columns, rows):
    from bake.shared.grid import FINE
    i0, i1, j0, j1 = points
    west, south, width, height = rect
    if i1 - i0 < MIN_SIDE:
        centre = (west + width / 2.0 - (box["west"] - 0.5)) * FINE
        i0 = min(max(0, int(round(centre)) - MIN_SIDE // 2), columns - MIN_SIDE)
        i1 = i0 + MIN_SIDE
    if j1 - j0 < MIN_SIDE:
        centre = (box["north"] + 0.5 - (south + height / 2.0)) * FINE
        j0 = min(max(0, int(round(centre)) - MIN_SIDE // 2), rows - MIN_SIDE)
        j1 = j0 + MIN_SIDE
    return i0, i1, j0, j1


def kept_box(sub):
    a0, a1, b0, b1 = 0, sub.shape[0], 0, sub.shape[1]
    while a1 > a0 and b1 > b0 and not sub[a0:a1, b0:b1].all():
        blk = sub[a0:a1, b0:b1]
        side = min([(blk[0].mean(), "t"), (blk[-1].mean(), "b"), (blk[:, 0].mean(), "l"), (blk[:, -1].mean(), "r")])[1]
        if side == "t":
            a0 += 1
        elif side == "b":
            a1 -= 1
        elif side == "l":
            b0 += 1
        else:
            b1 -= 1
    return a0, a1, b0, b1


def narrowed(box, owner, origin, k):
    j0, i0 = origin
    c0, c1, c2, c3 = box
    a0, a1, b0, b1 = max(c2 - j0, 0), min(c3 - j0, owner.shape[0]), max(c0 - i0, 0), min(c1 - i0, owner.shape[1])
    if a0 >= a1 or b0 >= b1:
        return tuple(box)
    sub = owner[a0:a1, b0:b1] == k
    if sub.all():
        return tuple(box)
    p0, p1, q0, q1 = kept_box(sub)
    if p1 - p0 < MIN_SIDE or q1 - q0 < MIN_SIDE:
        return None
    n0 = c0 if q0 == 0 else i0 + b0 + q0
    n1 = c1 if q1 == b1 - b0 else i0 + b0 + q1
    n2 = c2 if p0 == 0 else j0 + a0 + p0
    n3 = c3 if p1 == a1 - a0 else j0 + a0 + p1
    return (int(n0), int(n1), int(n2), int(n3))
