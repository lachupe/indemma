import heapq
import itertools
import math

CELL = 0.5
SAMPLE = 0.25
SLACK = 0.3
FOOT = 0.45
HEAD = 2.0
UNDER = 3.0
PIT = 0.05
BEND = 45.0


def inside(boxes, x, y, slack=0.0):
    return any(b[0] - slack <= x <= b[1] + slack and b[2] - slack <= y <= b[3] + slack for b in boxes)


def near_segment(p, q, x, y):
    run = math.hypot(q[0] - p[0], q[1] - p[1])
    if run < 1e-6:
        return math.hypot(x - p[0], y - p[1]), 0.0, max(p[2], q[2]), p[3]
    along = ((x - p[0]) * (q[0] - p[0]) + (y - p[1]) * (q[1] - p[1])) / run
    t = max(0.0, min(1.0, along / run))
    off = abs((x - p[0]) * (q[1] - p[1]) - (y - p[1]) * (q[0] - p[0])) / run
    return off, max(0.0, -along, along - run), p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t


def turn(p, q, r):
    a, b = math.atan2(q[1] - p[1], q[0] - p[0]), math.atan2(r[1] - q[1], r[0] - q[0])
    if math.dist(p[:2], q[:2]) < 1e-6 or math.dist(q[:2], r[:2]) < 1e-6:
        return 0.0
    return abs(math.degrees(math.remainder(b - a, math.tau)))


def discs(strip):
    return [q for p, q, r in zip(strip, strip[1:], strip[2:], strict=False) if turn(p, q, r) > BEND]


def strip_heights(strip, x, y, slack=0.0):
    for p, q in itertools.pairwise(strip):
        reach = max(p[3], q[3]) + slack
        if not (min(p[0], q[0]) - reach <= x <= max(p[0], q[0]) + reach and min(p[1], q[1]) - reach <= y <= max(p[1], q[1]) + reach):
            continue
        off, past, z, half = near_segment(p, q, x, y)
        if off <= half + slack and past <= slack:
            yield z
    for q in discs(strip):
        if math.hypot(x - q[0], y - q[1]) <= q[3] + slack:
            yield q[2]


def samples(points, step=SAMPLE):
    yield tuple(points[0][:3])
    for p, q in itertools.pairwise(points):
        count = max(1, math.ceil(math.dist(p[:3], q[:3]) / step))
        for n in range(1, count + 1):
            yield tuple(p[k] + (q[k] - p[k]) * n / count for k in range(3))


def length(points):
    return sum(math.dist(p[:3], q[:3]) for p, q in itertools.pairwise(points))


def joined(*runs):
    out = []
    for run in runs:
        for point in run:
            point = [round(float(v), 3) for v in point[:3]]
            if not out or math.dist(out[-1], point) > 1e-3:
                out.append(point)
    return out


class Floor:

    def __init__(self, boxes, z, centre):
        self.boxes = boxes
        self.z = z
        self.centre = centre
        self.lids = {}
        self._cells = None

    def cut(self, name, strips):
        gone = set()
        for strip in strips:
            if min(p[2] for p in strip) >= self.z - PIT:
                continue
            for box in strip_boxes([strip], self.z - UNDER, self.z - PIT):
                for own in self.boxes:
                    x0, x1, y0, y1 = max(box[0], own[0]), min(box[1], own[1]), max(box[2], own[2]), min(box[3], own[3])
                    for i in range(math.floor(x0 / CELL), math.ceil(x1 / CELL)):
                        for j in range(math.floor(y0 / CELL), math.ceil(y1 / CELL)):
                            x, y = (i + 0.5) * CELL, (j + 0.5) * CELL
                            if (i, j) not in gone and inside([own], x, y) and any(self.z - UNDER < z < self.z - PIT for z in strip_heights(strip, x, y, CELL / 2)):
                                gone.add((i, j))
        if gone:
            self.lids[name] = gone
            self._cells = None

    @property
    def missing(self):
        return set().union(*self.lids.values()) if self.lids else set()

    @property
    def cells(self):
        if self._cells is None:
            self._cells = set()
            for b in self.boxes:
                for i in range(math.ceil(b[0] / CELL - 0.5), math.floor(b[1] / CELL - 0.5) + 1):
                    for j in range(math.ceil(b[2] / CELL - 0.5), math.floor(b[3] / CELL - 0.5) + 1):
                        self._cells.add((i, j))
            self._cells -= self.missing
        return self._cells

    def holds(self, x, y, slack=0.0):
        if not inside(self.boxes, x, y, slack):
            return False
        if not self.lids:
            return True
        cells = self.cells
        i, j = math.floor(x / CELL), math.floor(y / CELL)
        reach = math.ceil(slack / CELL)
        return any((i + di, j + dj) in cells for di in range(-reach, reach + 1) for dj in range(-reach, reach + 1))

    def nearest(self, x, y, clear=0):
        def open_at(c):
            return all((c[0] + di, c[1] + dj) in self.cells for di in range(-clear, clear + 1) for dj in range(-clear, clear + 1))
        found = sorted(self.cells, key=lambda c: (math.hypot((c[0] + 0.5) * CELL - x, (c[1] + 0.5) * CELL - y), c))
        return next((c for c in found if open_at(c)), found[0] if found else None)

    def stand(self):
        if len(self.boxes) == 1 and not self.lids:
            return [self.centre[0], self.centre[1], self.z]
        cell = self.nearest(self.centre[0], self.centre[1], clear=2)
        return None if cell is None else self.middle(cell)

    def middle(self, cell):
        return [(cell[0] + 0.5) * CELL, (cell[1] + 0.5) * CELL, self.z]

    def clear_line(self, p, q):
        return all(self.holds(x, y) for x, y, _ in samples([[*p[:2], self.z], [*q[:2], self.z]]))

    def way(self, p, q):
        a, b = [p[0], p[1], self.z], [q[0], q[1], self.z]
        if self.clear_line(a, b) or not self.cells:
            return [a, b]
        start, goal = self.nearest(*a[:2]), self.nearest(*b[:2])
        cells = self.cells
        queue, cost, back = [(0.0, start)], {start: 0.0}, {}
        while queue:
            _, at = heapq.heappop(queue)
            if at == goal:
                break
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                to = (at[0] + di, at[1] + dj)
                if to not in cells or (di and dj and ((at[0] + di, at[1]) not in cells or (at[0], at[1] + dj) not in cells)):
                    continue
                rim = sum((to[0] + u, to[1] + v) not in cells for u in (-1, 0, 1) for v in (-1, 0, 1))
                spent = cost[at] + math.hypot(di, dj) + (2.0 if rim else 0.0)
                if spent < cost.get(to, math.inf):
                    cost[to], back[to] = spent, at
                    heapq.heappush(queue, (spent + math.dist(to, goal), to))
        if goal not in cost:
            return None
        run = [goal]
        while run[-1] != start:
            run.append(back[run[-1]])
        points = [a, *(self.middle(c) for c in reversed(run)), b]
        out, n = [points[0]], 0
        while n < len(points) - 1:
            m = max((k for k in range(n + 1, len(points)) if self.clear_line(points[n], points[k])), default=n + 1)
            out.append(points[m])
            n = m
        return out

    def rects(self):
        return list(self.boxes) if not self.lids else merged(self.cells)


def merged(cells):
    rows = {}
    for i, j in cells:
        rows.setdefault(j, []).append(i)
    open_, out = {}, []
    for j in sorted(rows):
        spans, line = set(), sorted(rows[j])
        first = last = line[0]
        for i in line[1:] + [None]:
            if i is not None and i == last + 1:
                last = i
                continue
            spans.add((first, last + 1))
            first = last = i
        for span in [s for s, (_, end) in open_.items() if s not in spans or end != j]:
            out.append((span, open_.pop(span)))
        for span in spans:
            open_[span] = (open_[span][0], j + 1) if span in open_ else (j, j + 1)
    out += open_.items()
    return sorted((s[0] * CELL, s[1] * CELL, r[0] * CELL, r[1] * CELL) for s, r in out)


def rim(boxes, openings=()):
    out = []
    for n, (x0, x1, y0, y1) in enumerate(boxes):
        for axis, at, lo, hi, side in ((0, x0, y0, y1, -1), (0, x1, y0, y1, 1), (1, y0, x0, x1, -1), (1, y1, x0, x1, 1)):
            spans = [(lo, hi)]
            for k, box in enumerate(boxes):
                across, along = (box[:2], box[2:]) if axis == 0 else (box[2:], box[:2])
                if k != n and across[0] - 1e-3 <= at + side * 0.05 <= across[1] + 1e-3:
                    spans = without(spans, *along)
            for box in openings:
                across, along = (box[:2], box[2:]) if axis == 0 else (box[2:], box[:2])
                if across[0] - SLACK <= at + side * 0.05 <= across[1] + SLACK:
                    spans = without(spans, *along)
            out += [(axis, at, a, b) for a, b in spans if b - a > 0.05]
    return out


def without(spans, lo, hi):
    out = []
    for a, b in spans:
        if hi <= a or lo >= b:
            out.append((a, b))
            continue
        if lo > a:
            out.append((a, lo))
        if hi < b:
            out.append((hi, b))
    return out


def strip_boxes(strips, low, high):
    out = []
    for strip in strips:
        for p, q in itertools.pairwise(strip):
            if max(p[2], q[2]) < low or min(p[2], q[2]) > high:
                continue
            run = math.dist(p[:2], q[:2]) or 1.0
            half = max(p[3], q[3])
            nx, ny = abs(q[1] - p[1]) / run * half, abs(q[0] - p[0]) / run * half
            out.append((min(p[0], q[0]) - nx, max(p[0], q[0]) + nx, min(p[1], q[1]) - ny, max(p[1], q[1]) + ny))
    return out


def shared_face(pa, pb, touch=SLACK):
    best = None
    for p in pa:
        for q in pb:
            x0, x1, y0, y1 = max(p[0], q[0]), min(p[1], q[1]), max(p[2], q[2]), min(p[3], q[3])
            if x0 - x1 > touch or y0 - y1 > touch:
                continue
            wide = max(x1 - x0, y1 - y0)
            if best is None or wide > best[0]:
                along_y = y1 - y0 >= x1 - x0
                sign = (q[0] + q[1] > p[0] + p[1], q[2] + q[3] > p[2] + p[3])[0 if along_y else 1]
                normal = ((1.0, 0.0) if along_y else (0.0, 1.0)) if sign else ((-1.0, 0.0) if along_y else (0.0, -1.0))
                best = (wide, ((x0 + x1) / 2, (y0 + y1) / 2), normal)
    return best


def gap(pa, pb):
    return min(math.hypot(max(0.0, p[0] - q[1], q[0] - p[1]), max(0.0, p[2] - q[3], q[2] - p[3])) for p in pa for q in pb)
