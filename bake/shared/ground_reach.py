"""Whether a way between two rooms is laid over the ground between them (GroundWays.applies, tools/found_gd/ground/ground_ways.gd): one frame,
near enough, no third room across the line between their middles; and which side of a room its far room lies on (GroundWays.side_toward).
In Godot's float32 vectors (bake/shared/vec32.py). One rule for the layout's paths (bake/layout_py/path_rules.py) and the placed ways
(bake/ways): `laid` answers rooms, frame_of, space_of, realised, storey_of, rect_of, rect_in, taken_by, is_fixed and side_on_slope:
two rooms that meet on a town's hillside need no clear line between their middles, and lie toward each other over the side they share."""
from __future__ import annotations

from bake.shared import grid
from bake.shared import vec32 as v32

REACH_CELLS = 2.5
PIECE_CROSS = 0.3
TOUCH = 0.001


def span_in(rect, start, end):
    first, last = 0.0, 1.0
    rect_end = v32.end(rect)
    for axis in range(2):
        step = end[axis] - start[axis]
        low = rect[axis] - start[axis]
        high = rect_end[axis] - start[axis]
        if abs(step) < 0.00001:
            if low > 0.0 or high < 0.0:
                return 1.0, 0.0
            continue
        first = max(first, min(low / step, high / step))
        last = min(last, max(low / step, high / step))
    return v32.r(first), v32.r(last)


def crosses_room(laid, rid, far):
    frame = laid.frame_of(rid)
    start, end = v32.center(laid.rect_of(rid)), v32.center(laid.rect_of(far))
    leaves = span_in(laid.rect_of(rid), start, end)[1]
    enters = span_in(laid.rect_of(far), start, end)[0]
    least = PIECE_CROSS / grid.CELL_UNITS
    run = v32.distance(start, end)
    reach = v32.grow(v32.expand((start[0], start[1], 0.0, 0.0), end), least)
    lo, hi = min(laid.storey_of(rid), laid.storey_of(far)), max(laid.storey_of(rid), laid.storey_of(far))
    for storey in range(lo, hi + 1):
        for other in laid.taken_by(reach, frame, storey, (rid, far)):
            inside = span_in(laid.rect_in(other, frame), start, end)
            if (min(inside[1], enters) - max(inside[0], leaves)) * run > least:
                return True
    return False


def applies(laid, rid, far, laid_model=False, deck=""):
    if laid is None or not far or far == rid or far not in laid.rooms or rid not in laid.rooms:
        return False
    if laid.frame_of(rid) != laid.frame_of(far):
        return False
    if laid.side_on_slope(rid, far) >= 0:
        return True
    if not laid_model and (laid.realised(rid) or laid.realised(far)) \
            and not (laid.realised(rid) and laid.realised(far) and laid.space_of(rid) == laid.space_of(far)):
        return False
    a, b = laid.rect_of(rid), laid.rect_of(far)
    a_end, b_end = v32.end(a), v32.end(b)
    if v32.intersects(a, b) and not (a_end[0] <= b[0] + TOUCH or b_end[0] <= a[0] + TOUCH or a_end[1] <= b[1] + TOUCH or b_end[1] <= a[1] + TOUCH):
        return laid.is_fixed(rid) or laid.is_fixed(far) or deck in (rid, far)
    apart = v32.sub(v32.center(b), v32.center(a))
    return max(abs(apart[0]), abs(apart[1])) <= REACH_CELLS and not crosses_room(laid, rid, far)


def side_toward(laid, rid, far):
    side = laid.side_on_slope(rid, far)
    if side >= 0:
        return side
    apart = v32.sub(v32.center(laid.rect_of(far)), v32.center(laid.rect_of(rid)))
    if abs(apart[0]) >= abs(apart[1]):
        return 2 if apart[0] > 0.0 else 0
    return 1 if apart[1] > 0.0 else 3
