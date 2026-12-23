"""The rock a ledge's lanes are drawn on (LedgeShelf) and the walk it leaves free: how far a lane stands out from its face (stand_out), and,
for the whole walk from door to door (walk: a leg, the treads, a leg), what the rock at each tread may be (room) so that a figure's body passes:
ending beside it, over its head, or no more than a step (LIFT) over its feet. A leg the rock can not be cut clear of is refused (clear).
Two lanes meet at a turn. There the lower one stands out, so the upper one's rock ends beside whoever walks the lower; farther from the turn,
where the upper lane is over HEAD_ROOM up, the lower one goes back under it and the upper one's underside thins to keep that room."""
from __future__ import annotations

import itertools
import math

LANE_GRADE = 0.5
HEAD_ROOM = 2.0
STAND_OUT = 1.15
THIN = 0.3
EASE = 1.2
BODY = 0.4
EDGE_LEAST = 0.5
STEP_UP = 0.05
FREE = 9.0
LIFT = 0.22
RAMP_MOST = 1.03
RAMP_OVER = 0.3
WIDE = 1.65
BACK = 2.1
WALK_STEP = 0.2
SAME = 0.007


def stand_out(lane, lanes, gone, left):
    if lane >= lanes - 1:
        return 0.0
    ease = min(EASE, (gone + left) / 3.0)
    full = (HEAD_ROOM + THIN) / (2.0 * LANE_GRADE)
    if lane > 0:
        full = min(full, (gone + left - ease) * 0.5)
    return STAND_OUT * min(max((full + ease - left) / ease, 0.0), 1.0)


def _plane(course):
    foot, top = course[0], course[-1]
    x, z = foot[0] - top[0], foot[2] - top[2]
    span = math.sqrt(x * x + z * z)
    out = (x / span, z / span) if span > 0.01 else (0.0, 1.0)
    return lambda p: (p[0] * out[1] - p[2] * out[0], p[0] * out[0] + p[2] * out[1], p[1])


def _frame(course):
    plane = _plane(course)
    return [plane(p) for p in course[1:-1]]


def _turns(points):
    ends, going = [0], 0.0
    for i in range(1, len(points)):
        step = points[i][0] - points[i - 1][0]
        if going * step < 0.0:
            ends.append(i - 1)
        going = step
    return ends + [len(points) - 1]


def outs(course):
    if len(course) < 4:
        return []
    points = _frame(course)
    ends = _turns(points)
    lanes = len(ends) - 1
    found = []
    for lane in range(lanes):
        first, last = ends[lane], ends[lane + 1]
        for i in range(first if lane == 0 else first + 1, last + 1):
            gone, left = abs(points[i][0] - points[first][0]), abs(points[last][0] - points[i][0])
            found.append(stand_out(lane, lanes, gone, left))
    return found


def _walked(points):
    found = list(points[:1])
    for a, b in itertools.pairwise(points):
        count = max(int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / WALK_STEP - SAME)), 1)
        found += [tuple(a[n] + (b[n] - a[n]) * k / count for n in range(3)) for k in range(1, count + 1)]
    return found


def _met(points, stands, walk):
    """Where the body of whoever stands at a point of `walk` is over the rock between two treads: (tread, the height of the rock's tread
    over the feet at the body's near and far side, how far out of the two treads the body stands, the feet)."""
    for k, (a, b) in enumerate(itertools.pairwise(points)):
        wide = b[0] - a[0]
        low, high = min(a[0], b[0]) - BODY - SAME, max(a[0], b[0]) + BODY + SAME
        back = BACK + max(stands[k], stands[k + 1])
        for p in walk:
            if not low <= p[0] <= high:
                continue
            near, far = p[1] - max(a[1], b[1]), p[1] - min(a[1], b[1])
            if near - BODY >= WIDE or far + BODY <= -back:
                continue
            ends = [a[2] + (b[2] - a[2]) * (min(max((p[0] + side - a[0]) / wide, 0.0), 1.0) if abs(wide) > 0.0001 else 0.5) - p[2]
                    for side in (-BODY, BODY)]
            yield k, min(ends), max(ends), near, far, p


def room(course, legs=()):
    if len(course) < 4:
        return []
    points, stands, plane = _frame(course), outs(course), _plane(course)
    walk = [plane(p) for p in course[1:-1]]
    if len(legs) == 2:
        walk = [plane(p) for p in legs[0]] + walk + [plane(p) for p in reversed(legs[1])]
    found = [[out, FREE, FREE, FREE, FREE, FREE] for out in stands]
    for k, low, high, near, far, feet in _met(points, stands, _walked(walk)):
        for i in (k, k + 1):
            row, out, up = found[i], feet[1] - points[i][1], feet[2] - points[i][2]
            if high > LIFT:
                if low >= HEAD_ROOM + THIN - SAME:
                    row[2] = min(row[2], max(-up - HEAD_ROOM, THIN))
                    continue
                row[1] = min(row[1], max(out - BODY, EDGE_LEAST))
                if near - BODY < EDGE_LEAST:
                    if low <= RAMP_MOST and out > SAME:
                        row[5] = min(row[5], up + LIFT)
                    else:
                        row[2] = THIN
                continue
            if near - BODY < -EDGE_LEAST:
                row[3] = min(row[3], max(up - STEP_UP, 0.0))
            if far + BODY > EDGE_LEAST:
                row[4] = min(row[4], max(up, 0.0))
    return [tuple(row) for row in found]


def clear(course, leg, end, slack=0.0):
    """Whether the rock can be cut clear of a leg and the step from it to the tread `end`."""
    points, plane = _frame(course), _plane(course)
    for _k, low, high, near, _far, _feet in _met(points, outs(course), _walked([plane(p) for p in leg] + [plane(end)])):
        if high <= LIFT or low >= HEAD_ROOM + THIN - SAME or near - BODY >= EDGE_LEAST:
            continue
        ramp = min(max((near - BODY) / EDGE_LEAST, 0.0), 1.0)
        if low > RAMP_MOST + slack or (high - LIFT) * (1.0 - ramp) > RAMP_OVER + slack:
            return False
    return True
