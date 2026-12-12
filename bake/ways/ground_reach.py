"""Whether a way between two rooms is laid over the ground between them (GroundWays.applies): one frame, near enough, no third room
across the line between their middles; and which side of a room its far room lies on (GroundWays.side_toward)."""
from __future__ import annotations

import math

from bake.shared import grid
from bake.shared.way_shape import rect_expand, rect_grow, rect_intersects

REACH_CELLS = 2.5
PIECE_CROSS = 0.3
TOUCH = 0.001


def _center(rect):
    return rect[0] + rect[2] * 0.5, rect[1] + rect[3] * 0.5


def span_in(rect, start, end):
    first, last = 0.0, 1.0
    for axis in range(2):
        step = end[axis] - start[axis]
        low = rect[axis] - start[axis]
        high = rect[axis] + rect[axis + 2] - start[axis]
        if abs(step) < 0.00001:
            if low > 0.0 or high < 0.0:
                return 1.0, 0.0
            continue
        first = max(first, min(low / step, high / step))
        last = min(last, max(low / step, high / step))
    return first, last


def crosses_room(laid, rid, far):
    frame = laid.frame_of(rid)
    start, end = _center(laid.rect_of(rid)), _center(laid.rect_of(far))
    leaves = span_in(laid.rect_of(rid), start, end)[1]
    enters = span_in(laid.rect_of(far), start, end)[0]
    least = PIECE_CROSS / grid.CELL_UNITS
    run = math.hypot(end[0] - start[0], end[1] - start[1])
    reach = rect_grow(rect_expand((start[0], start[1], 0.0, 0.0), end), least)
    reach = tuple(float(v) for v in reach)
    for storey in range(min(laid.storey_of(rid), laid.storey_of(far)), max(laid.storey_of(rid), laid.storey_of(far)) + 1):
        for other in laid.taken_by(reach, frame, storey, (rid, far)):
            inside = span_in(laid.rect_in(other, frame), start, end)
            if (min(inside[1], enters) - max(inside[0], leaves)) * run > least:
                return True
    return False


def applies(laid, rid, far, laid_model=False):
    if laid is None or not far or far == rid or far not in laid.rooms or rid not in laid.rooms:
        return False
    if laid.frame_of(rid) != laid.frame_of(far):
        return False
    if not laid_model and (laid.realised(rid) or laid.realised(far)) \
            and not (laid.realised(rid) and laid.realised(far) and laid.space_of(rid) == laid.space_of(far)):
        return False
    a, b = laid.rect_of(rid), laid.rect_of(far)
    if rect_intersects(a, b) and not (a[0] + a[2] <= b[0] + TOUCH or b[0] + b[2] <= a[0] + TOUCH
                                      or a[1] + a[3] <= b[1] + TOUCH or b[1] + b[3] <= a[1] + TOUCH):
        return laid.is_fixed(rid) or laid.is_fixed(far)
    ca, cb = _center(a), _center(b)
    return max(abs(cb[0] - ca[0]), abs(cb[1] - ca[1])) <= REACH_CELLS and not crosses_room(laid, rid, far)


def side_toward(laid, rid, far):
    ca, cb = _center(laid.rect_of(rid)), _center(laid.rect_of(far))
    apart = (cb[0] - ca[0], cb[1] - ca[1])
    if abs(apart[0]) >= abs(apart[1]):
        return 2 if apart[0] > 0.0 else 0
    return 1 if apart[1] > 0.0 else 3
