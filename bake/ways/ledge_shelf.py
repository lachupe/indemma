"""The rock a ledge's lanes are drawn on (LedgeShelf): how far a lane stands out from its face, and what the rock at each tread leaves free.
Two lanes meet at a turn. There the lower one stands out, so the upper one's rock ends beside whoever walks the lower; farther from the turn,
where the upper lane is over HEAD_ROOM up, the lower one goes back under it and the upper one's underside thins to keep that room."""
from __future__ import annotations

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
SAME = 0.01


def stand_out(lane, lanes, gone, left):
    if lane >= lanes - 1:
        return 0.0
    ease = min(EASE, (gone + left) / 3.0)
    full = (HEAD_ROOM + THIN) / (2.0 * LANE_GRADE)
    if lane > 0:
        full = min(full, (gone + left - ease) * 0.5)
    return STAND_OUT * min(max((full + ease - left) / ease, 0.0), 1.0)


def _frame(course):
    foot, top = course[0], course[-1]
    x, z = foot[0] - top[0], foot[2] - top[2]
    span = math.sqrt(x * x + z * z)
    out = (x / span, z / span) if span > 0.01 else (0.0, 1.0)
    return [(p[0] * out[1] - p[2] * out[0], p[0] * out[0] + p[2] * out[1], p[1]) for p in course[1:-1]]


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


def room(course):
    if len(course) < 4:
        return []
    points = _frame(course)
    found = [[out, FREE, FREE, FREE] for out in outs(course)]
    first_turn = _turns(points)[1]
    for i, own in enumerate(points):
        over_foot = own[2] - points[0][2]
        if i > first_turn and over_foot >= HEAD_ROOM + THIN:
            found[i][2] = over_foot - HEAD_ROOM
        for k, (a, b) in enumerate(zip(points, points[1:])):
            wide = b[0] - a[0]
            if k in (i - 1, i) or abs(wide) < 0.0001 or not min(a[0], b[0]) - SAME <= own[0] <= max(a[0], b[0]) + SAME:
                continue
            t = min(max((own[0] - a[0]) / wide, 0.0), 1.0)
            out, up = a[1] + (b[1] - a[1]) * t - own[1], own[2] - (a[2] + (b[2] - a[2]) * t)
            if up < 0.0:
                found[i][3] = min(found[i][3], max(-up - STEP_UP, 0.0))
            elif up < HEAD_ROOM + THIN:
                found[i][1] = min(found[i][1], max(out - BODY, EDGE_LEAST))
                if out - BODY < EDGE_LEAST:
                    found[i][2] = THIN
            else:
                found[i][2] = min(found[i][2], up - HEAD_ROOM)
    return [tuple([row[0]] + [min(near[k] for near in found[max(i - 1, 0):i + 2]) for k in (1, 2, 3)]) for i, row in enumerate(found)]
