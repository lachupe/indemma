from __future__ import annotations

import math
from itertools import pairwise

from bake.shared import grid
from bake.shared import vec32 as v
from bake.shared import way_shape as ws
from bake.ways.way_records import Packed

PIECE = "lane"
STATION = 1.0
EASE = 3.0
TREAD_RISE = 0.16
NOSING = 0.3
LEVEL = 0.05
TOUCH = 1e-6
KEPT_STATIONS = 4


def said(w, lo, hi):
    for low, high in ((lo, hi), (hi, lo)):
        course = (w.resolve(low).get("path_course") or {}).get("up")
        if course and high in w.catalogue.targets(low, "up"):
            return low, high, course
    return None


def knots_of(course):
    return [(float(x) * grid.CELL_UNITS, -float(y) * grid.CELL_UNITS) for x, y in course["points"]]


def _toward(a, b, by):
    run = math.dist(a, b)
    return a[0] + (b[0] - a[0]) * by / run, a[1] + (b[1] - a[1]) * by / run


def _stations(a, b):
    count = max(1, math.ceil(math.dist(a, b) / STATION))
    return [(a[0] + (b[0] - a[0]) * i / count, a[1] + (b[1] - a[1]) * i / count) for i in range(count + 1)]


def _eased(knots):
    line = [knots[0]]
    for before, knot, after in zip(knots, knots[1:], knots[2:], strict=False):
        ease = min(EASE, math.dist(before, knot) / 2, math.dist(knot, after) / 2)
        start, stop = _toward(knot, before, ease), _toward(knot, after, ease)
        line += [tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(start, knot, stop, strict=True)) for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
    line.append(knots[-1])
    dense = [line[0]]
    for a, b in pairwise(line):
        if math.dist(a, b) > TOUCH:
            dense += _stations(a, b)[1:]
    return dense


class Slope:
    def __init__(self, laid, low, high):
        self.laid, self.name = laid, "path_course up of %s to %s" % (low, high)
        self.rects = [(rid, laid.rect_of(rid)) for rid in (low, high)]

    def refuse(self, why, point):
        raise ValueError("%s: %s at X %.2f, Z %.2f" % (self.name, why, *point))

    def at(self, point):
        x, y = point[0] / grid.CELL_UNITS, -point[1] / grid.CELL_UNITS
        for rid, (west, south, wide, deep) in self.rects:
            if west - TOUCH <= x <= west + wide + TOUCH and south - TOUCH <= y <= south + deep + TOUCH:
                return self.laid.floor_at(rid, x, y)
        return self.refuse("lies in neither room", point)

    def on(self, point):
        return v.v3(point[0], self.at(point), point[1])


def _beside(point, ahead, half):
    return (point[0] + ahead[1] * half, point[1] - ahead[0] * half), (point[0] - ahead[1] * half, point[1] + ahead[0] * half)


def _heading(a, b):
    run = math.dist(a, b)
    return (b[0] - a[0]) / run, (b[1] - a[1]) / run


def _risers(slope, foot, head, half):
    low, high = slope.at(foot), slope.at(head)
    if high - low <= TOUCH:
        slope.refuse("a stair does not climb", foot)
    count, ahead = math.ceil((high - low) / TREAD_RISE - TOUCH), _heading(foot, head)
    risers = []
    for i in range(count + 1):
        wanted, near, far = low + (high - low) * i / count, 0.0, 1.0
        if i in (0, count):
            near = far = float(i > 0)
        while far - near > 1e-7:
            middle = (near + far) / 2
            near, far = (middle, far) if slope.at(_toward(foot, head, middle * math.dist(foot, head))) < wanted else (near, middle)
        point = _toward(foot, head, far * math.dist(foot, head))
        left, right = (slope.at(side) for side in _beside(point, ahead, half))
        if abs(left - right) > LEVEL:
            slope.refuse("the ground is not level across a stair", point)
        risers.append(v.v3(point[0], wanted, point[1]))
    return Packed(risers)


def _trod(stair):
    walked = [stair[0]]
    for a, b in pairwise(stair):
        depth = math.hypot(b[0] - a[0], b[2] - a[2])
        nose = v.lerp(a, b, min(NOSING / depth, 0.5))
        walked += [v.with_y(nose, b[1]), b]
    return walked


def _gravel(slope, line, first, last, half):
    sides = [], []
    for i, point in enumerate(line):
        ahead = first if i == 0 and first else last if i == len(line) - 1 and last else _heading(line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)])
        for side, at in zip(sides, _beside(point, ahead, half), strict=True):
            if side and (at[0] - side[-1][0]) * ahead[0] + (at[1] - side[-1][2]) * ahead[1] <= 0.0:
                slope.refuse("a bend is tighter than the lane is wide", point)
            side.append(slope.on(at))
    return [Packed(side) for side in sides]


def laid_lane(laid, low, high, course):
    slope, knots = Slope(laid, low, high), knots_of(course)
    half, stairs_at = float(course["width"]) / 2, [int(i) for i in course.get("stairs", [])]
    for a, b, c in zip(knots, knots[1:], knots[2:], strict=False):
        if sum(p * q for p, q in zip(_heading(a, b), _heading(b, c), strict=True)) <= 0.0:
            slope.refuse("a bend turns back on itself", b)
    for a, b in pairwise(knots):
        if slope.at(b) < slope.at(a) - 1e-4:
            slope.refuse("the lane does not climb", b)
    walked, stairs, gravel, start = [], [], [], 0
    for stair in [*stairs_at, len(knots) - 1]:
        if stair > start:
            before, after = (_heading(knots[i], knots[i + 1]) if ok else None
                             for i, ok in ((start - 1, start > 0), (stair, stair < len(knots) - 1)))
            line = _eased(knots[start:stair + 1])
            gravel.append(_gravel(slope, line, before, after, half))
            walked += [slope.on(point) for point in line]
        if stair < len(knots) - 1:
            stairs.append(_risers(slope, knots[stair], knots[stair + 1], half + ws.number("lane_edge")))
            walked += _trod(stairs[-1])
        start = stair + 1
    for a, b in pairwise(walked):
        if b[1] < a[1] - 1e-4:
            slope.refuse("the lane does not climb", (b[0], b[2]))
    profile = Packed([walked[0]] + [b for a, b in pairwise(walked) if v.distance(a, b) > 1e-3])
    return {"profile": profile, "width": 2 * half, "stairs": stairs, "gravel": gravel}


def way_of(w, laid, lo, hi):
    row = said(w, lo, hi)
    if row is None:
        return {}
    low, high, course = row
    lane = laid_lane(laid, low, high, course)
    if low != lo:
        lane["profile"] = Packed(lane["profile"][::-1])
    a, b = lane["profile"][0], lane["profile"][-1]
    run = sum(math.hypot(q[0] - p[0], q[2] - p[2]) for p, q in pairwise(lane["profile"]))
    return {"a": a, "b": b, **lane, "rise": b[1] - a[1], "run": run, "face": [], "land": False, "piece": PIECE, "chosen_by": "hand"}


def floors(way):
    edge, found = ws.number("lane_edge"), []
    for left, right in way["gravel"]:
        for i in range(0, len(left) - 1, KEPT_STATIONS):
            found.append([(p[0], p[2]) for p in (*left[i:i + KEPT_STATIONS + 1], *right[i:i + KEPT_STATIONS + 1])])
    for stair in way["stairs"]:
        foot, head = ((p[0], p[2]) for p in (stair[0], stair[-1]))
        found.append([side for end in (foot, head) for side in _beside(end, _heading(foot, head), way["width"] / 2 + edge)])
    return found


def off_course(course, profile):
    line = [(p[0], p[2]) for p in profile]
    knots = knots_of(course)
    ends = min(math.dist(knots[0], line[i]) + math.dist(knots[-1], line[-1 - i]) for i in (0, -1))
    return max(ends, *(min(math.dist(knot, p) for p in line) - EASE for knot in knots))
