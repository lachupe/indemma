"""The edge of an open shaft (rooms.Place.open_over()): the outline of its voids together, its corners rounded, wandering both ways, the same on every storey."""
import numpy as np

from bake.cave_shell import field as fields
from bake.shared.noise import value_noise

ROUND = 2.2
JUT, BITE = 2.4, 1.4
LARGE, SMALL = 6.1, 2.1
MOST = max(JUT, BITE) + ROUND
TRACE = 1.0
APART = 0.9


def snapped(values):
    out = []
    for value in sorted(values):
        if not out or value - out[-1] > fields.LEDGE_EPS:
            out.append(value)
    return np.array(out)


def sides(rects):
    xs, ys = snapped([x for r in rects for x in (r[0], r[2])]), snapped([y for r in rects for y in (r[1], r[3])])

    def at(line, value):
        return int(np.argmin(np.abs(line - value)))
    held = np.zeros((len(ys) + 1, len(xs) + 1), bool)
    for x0, y0, x1, y1 in rects:
        held[at(ys, y0) + 1:at(ys, y1) + 1, at(xs, x0) + 1:at(xs, x1) + 1] = True
    upright = [(xs[i], ys[j - 1], xs[i], ys[j]) for j, i in zip(*np.nonzero(held[:, :-1] != held[:, 1:]), strict=True)]
    level = [(xs[i - 1], ys[j], xs[i], ys[j]) for j, i in zip(*np.nonzero(held[:-1] != held[1:]), strict=True)]
    return [tuple(map(float, line)) for line in upright + level]


def wander(px, py):
    large, small = value_noise(px / LARGE + 4.7, py / LARGE + 1.3), value_noise(px / SMALL + 2.9, py / SMALL + 6.1)
    swing = np.tanh((0.75 * (large * 2.0 - 1.0) + 0.25 * (small * 2.0 - 1.0)) * 1.8)
    return np.where(swing > 0.0, JUT, BITE) * swing


class ShaftEdge:
    """Units from a storey's open shaft at plan points, negative inside it."""

    def __init__(self, rects):
        self.rects = list(dict.fromkeys(rects))
        self.table = fields.segments(sides(self.rects)) if self.rects else None

    def __bool__(self):
        return bool(self.rects)

    def __call__(self, px, py):
        if not self:
            return np.full(np.shape(px), fields.FAR)
        return fields.in_blocks(self.read, px, py)

    def read(self, x, y):
        turns = np.radians(np.arange(0.0, 360.0, 45.0))
        rows = [self.straight(x, y)] + [self.straight(x + ROUND * np.cos(a), y + ROUND * np.sin(a)) for a in turns]
        return sum(rows) / len(rows) + wander(x, y)

    def straight(self, x, y):
        inside = np.zeros(np.shape(x), bool)
        for x0, y0, x1, y1 in self.rects:
            inside |= (x > x0 - fields.LEDGE_EPS) & (x < x1 + fields.LEDGE_EPS) & (y > y0 - fields.LEDGE_EPS) & (y < y1 + fields.LEDGE_EPS)
        far = fields.nearest(fields.segment_rows, self.table, x, y)
        return np.where(inside, -far, far)

    def loops(self):
        """[[(x, y), ...]]: the edge as closed lines in plan units, the shaft on their left."""
        if not self:
            return []
        low = np.floor((np.min([r[:2] for r in self.rects], axis=0) - MOST) / TRACE) - 2
        high = np.ceil((np.max([r[2:] for r in self.rects], axis=0) + MOST) / TRACE) + 2
        xs, ys = (np.arange(a, b + 1) * TRACE for a, b in zip(low, high, strict=True))
        gx, gy = np.meshgrid(xs, ys)
        return [thinned(line) for line in traced(gx, gy, self(gx, gy))]


def traced(gx, gy, value):
    """The closed lines where `value` on the grid passes 0, its negative side on their left."""
    x, y, v = gx.ravel(), gy.ravel(), np.where(value == 0.0, 1e-9, value).ravel()
    at = np.arange(v.size).reshape(gx.shape)
    a, b, c, d = at[:-1, :-1].ravel(), at[:-1, 1:].ravel(), at[1:, 1:].ravel(), at[1:, :-1].ravel()
    corners = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    count = (v[corners] < 0).sum(1)
    after = {}
    for tri in corners[(count == 1) | (count == 2)]:
        inside = v[tri] < 0
        lone = int(np.argmax(inside if inside.sum() == 1 else ~inside))
        one, left, right = int(tri[lone]), int(tri[(lone + 1) % 3]), int(tri[(lone + 2) % 3])
        first, last = (min(one, left), max(one, left)), (min(one, right), max(one, right))
        if not inside[lone]:
            first, last = last, first
        after[first] = last

    def crossing(key):
        i, j = key
        t = v[i] / (v[i] - v[j])
        return float(x[i] + (x[j] - x[i]) * t), float(y[i] + (y[j] - y[i]) * t)
    lines = []
    while after:
        start = min(after)
        line, key = [], start
        while key in after:
            line.append(crossing(key))
            key = after.pop(key)
        lines.append(line)
    return lines


def thinned(line):
    out = [line[0]]
    for point in line[1:]:
        if np.hypot(point[0] - out[-1][0], point[1] - out[-1][1]) >= APART:
            out.append(point)
    if len(out) > 3 and np.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) < APART:
        out.pop()
    return [(round(a, 2), round(b, 2)) for a, b in out]


def lines(place):
    """{storey: ShaftEdge.loops()} of the storeys of `place` a shaft is open through."""
    found = {str(storey): ShaftEdge(place.open_over(storey)).loops() for storey in place.storeys()}
    return {storey: loops for storey, loops in found.items() if loops}
