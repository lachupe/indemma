"""What is built over a storey's rock, and the rock cut to it exactly.

A Slab is the space of a built room from the plane under its floor up, over its cell or a part of it. A closed slab presses the rock that
rises into it flat onto its plane, so that the hollow under it stays closed. An open slab (the part of a bridge's cell over a cave's
water) takes away what rises into it, so that the deck and the water see each other.

Every triangle that meets a slab is split on the slab's sides and plane, and so is every triangle that shares a split edge: the pieces of
two neighbours always end in the same points. Where a pressed piece leaves its neighbour, an upright face closes the step between them."""
from __future__ import annotations

import collections
from typing import NamedTuple

import numpy as np

NEAR = 1.0 / 256.0
WELD = 4096.0


class Slab(NamedTuple):
    x0: float
    y0: float
    x1: float
    y1: float
    under: float
    open: bool = False

    @property
    def planes(self):
        return (0, self.x0), (0, self.x1), (2, -self.y1), (2, -self.y0), (1, self.under)

    def met_by(self, low, high, by=0.0):
        """Which boxes `low` to `high` (points (x, height, -y), a row each) reach into the slab, or nearer to it than `by`."""
        return (high[:, 0] > self.x0 + NEAR - by) & (low[:, 0] < self.x1 - NEAR + by) & (high[:, 1] > self.under + NEAR - by) \
            & (high[:, 2] > -self.y1 + NEAR - by) & (low[:, 2] < -self.y0 - NEAR + by)

    def holds(self, points):
        return (points[:, 0] > self.x0) & (points[:, 0] < self.x1) & (-points[:, 2] > self.y0) & (-points[:, 2] < self.y1) & (points[:, 1] > self.under)


def without(rect, holes):
    """The rectangles that are left of `rect` (x0, y0, x1, y1) without the rectangles `holes`."""
    left = [rect]
    for hx0, hy0, hx1, hy1 in holes:
        out = []
        for x0, y0, x1, y1 in left:
            if hx0 >= x1 or hx1 <= x0 or hy0 >= y1 or hy1 <= y0:
                out.append((x0, y0, x1, y1))
                continue
            low, high = max(y0, hy0), min(y1, hy1)
            out += [part for part in ((x0, y0, x1, low), (x0, high, x1, y1), (x0, low, hx0, high), (hx1, low, x1, high))
                    if part[2] - part[0] > NEAR and part[3] - part[1] > NEAR]
        left = out
    return left


class Surface:
    """The triangles of some mesh parts near the slabs as one surface: corners of one place are one point, whatever part they are of."""

    def __init__(self, v, tri, of, vertex_of):
        self.of = list(of)
        used, local = np.unique(tri, return_inverse=True)
        self.points, self.at = [], {}
        point = [self.point(p) for p in v[used]]
        self.vertex = {}
        self.tri = [tuple(point[k] for k in row) for row in local.reshape(-1, 3).tolist()]
        self.own = [tuple(vertex_of[row]) for row in tri.tolist()]
        self.cuts = {}

    def point(self, p):
        key = tuple(np.rint(np.asarray(p) * WELD).astype(np.int64).tolist())
        if key not in self.at:
            self.at[key] = len(self.points)
            self.points.append(tuple(float(c) for c in p))
        return self.at[key]

    def cut_of(self, a, b, axis, level):
        key = (a, b) if a < b else (b, a)
        if key not in self.cuts:
            p, q = np.array(self.points[key[0]]), np.array(self.points[key[1]])
            made = p + (q - p) * ((level - p[axis]) / (q[axis] - p[axis]))
            made[axis] = level
            self.cuts[key] = self.point(made)
        return self.cuts[key]

    def boxes(self, rows):
        corners = np.array([[self.points[k] for k in self.tri[row]] for row in rows]).reshape(-1, 3, 3)
        return corners.min(axis=1), corners.max(axis=1)

    def replaced(self, row, polygons):
        """Put the triangles of `polygons` ([(point, own vertex or None)]) in the place of triangle `row`; the rows they stand in."""
        fans = [(polygon[0], polygon[k], polygon[k + 1]) for polygon in polygons for k in range(1, len(polygon) - 1)]
        rows = [row, *range(len(self.tri), len(self.tri) + len(fans) - 1)]
        for at, fan in zip(rows, fans, strict=True):
            tri, own = tuple(point for point, _ in fan), tuple(vertex for _, vertex in fan)
            if at == row:
                self.tri[at], self.own[at] = tri, own
            else:
                self.tri.append(tri)
                self.own.append(own)
                self.of.append(self.of[row])
        return rows

    def split(self, row, axis, level):
        corners = list(zip(self.tri[row], self.own[row], strict=True))
        off = [self.points[point][axis] - level for point, _ in corners]
        off = [0.0 if abs(d) < NEAR else d for d in off]
        if min(off) >= 0.0 or max(off) <= 0.0:
            return [row]
        sides = [], []
        for k, (corner, d) in enumerate(zip(corners, off, strict=True)):
            for side, sign in zip(sides, (-1.0, 1.0), strict=True):
                if d * sign >= 0.0:
                    side.append(corner)
            after = (k + 1) % 3
            if d * off[after] < 0.0:
                cut = (self.cut_of(corner[0], corners[after][0], axis, level), None)
                sides[0].append(cut)
                sides[1].append(cut)
        return self.replaced(row, sides)

    def cut_to(self, slab):
        rows = np.arange(len(self.tri))
        for axis, level in slab.planes:
            if not len(rows):
                break
            rows = rows[slab.met_by(*self.boxes(rows))]
            rows = np.array([made for row in rows.tolist() for made in self.split(row, axis, level)], int)
        self.join_cuts()

    def join_cuts(self):
        """Every triangle with an edge another one split is split at the same point."""
        if not self.cuts:
            return
        waiting = list(range(len(self.tri)))
        while waiting:
            row = waiting.pop()
            corners = list(zip(self.tri[row], self.own[row], strict=True))
            for k in range(3):
                a, b, c = corners[k], corners[(k + 1) % 3], corners[(k + 2) % 3]
                cut = self.cuts.get((a[0], b[0]) if a[0] < b[0] else (b[0], a[0]))
                if cut is not None:
                    waiting += self.replaced(row, [[a, (cut, None), c], [(cut, None), b, c]])
                    break
        self.cuts = {}


def pressed(parts, slabs, opens=True):
    """{name: (points, triangles)} of `parts` with nothing left in any of `slabs`: what rises into a closed one lies on its plane, the hollow
    closed round it by upright faces; what rises into an open one is gone where `opens`, else it lies on the plane too and no upright faces
    are made (the rock's top seen from above, which closes no hollow)."""
    names = [name for name, (_v, tri) in parts.items() if len(tri)]
    if not names or not slabs:
        return parts
    starts = np.cumsum([0, *(len(parts[name][0]) for name in names)])
    v = np.concatenate([parts[name][0] for name in names])
    tri = np.concatenate([np.asarray(parts[name][1], int) + at for name, at in zip(names, starts, strict=False)])
    of = np.repeat(np.arange(len(names)), [len(parts[name][1]) for name in names])
    low, high = v[tri].min(axis=1), v[tri].max(axis=1)
    slabs = [slab for slab in slabs if slab.met_by(low, high).any()]
    if not slabs:
        return parts
    met = np.logical_or.reduce([slab.met_by(low, high) for slab in slabs])
    reach = float((high[met] - low[met]).max()) + NEAR
    near = np.logical_or.reduce([slab.met_by(low, high, reach) for slab in slabs])
    surface = Surface(v, tri[near], of[near], np.arange(len(v)))
    for slab in slabs:
        surface.cut_to(slab)
    made = stood(surface, slabs, opens)
    out = dict(parts)
    for k, name in enumerate(names):
        points, faces = list(v[starts[k]:starts[k + 1]]), [(tri[(of == k) & ~near] - starts[k])]
        added = {}

        def vertex(point, own, start=starts[k], points=points, added=added):
            if own is not None:
                return own - start
            if point not in added:
                added[point] = len(points)
                points.append(np.array(point))
            return added[point]

        faces.append(np.array([[vertex(*corner) for corner in face] for face in made[k]], int).reshape(-1, 3))
        out[name] = (np.array(points), np.concatenate(faces))
    return out


def stood(surface, slabs, opens):
    """{part: [((point, own vertex or None) three times)]} of a cut surface: every triangle where it stands once the slabs are empty."""
    middle = np.array([[surface.points[k] for k in row] for row in surface.tri]).mean(axis=1)
    level, gone = np.full(len(middle), np.inf), np.zeros(len(middle), bool)
    for slab in slabs:
        inside = slab.holds(middle) & (slab.under < level)
        level[inside], gone[inside] = slab.under, slab.open and opens
    out = collections.defaultdict(list)

    def lowered(row, point):
        x, h, z = surface.points[point]
        return (x, float(level[row]), z) if np.isfinite(level[row]) else (x, h, z)

    for row, (tri, own) in enumerate(zip(surface.tri, surface.own, strict=True)):
        if not np.isfinite(level[row]):
            out[surface.of[row]].append(tuple((surface.points[point], vertex) for point, vertex in zip(tri, own, strict=True)))
        elif not gone[row]:
            face = tuple(lowered(row, point) for point in tri)
            if len({tuple(round(c * WELD) for c in point) for point in face}) == 3:
                out[surface.of[row]].append(tuple((point, None) for point in face))
    if not opens:
        return out
    edges = collections.defaultdict(list)
    for row, tri in enumerate(surface.tri):
        for a, b in (tri[:2], tri[1:], (tri[2], tri[0])):
            edges[(a, b) if a < b else (b, a)].append((row, a, b))
    for users in edges.values():
        if len(users) < 2 or not any(np.isfinite(level[row]) for row, _a, _b in users):
            continue
        ahead = [user for user in users if user[1] < user[2]]
        back = [user for user in users if user[1] > user[2]]
        for one, other in zip(ahead, back, strict=False):
            if gone[one[0]] or gone[other[0]] or level[one[0]] == level[other[0]]:
                continue
            upper, under = (one, other) if level[one[0]] > level[other[0]] else (other, one)
            a, b = upper[1:]
            ring = [lowered(upper[0], b), lowered(upper[0], a), lowered(under[0], a), lowered(under[0], b)]
            for face in ((ring[0], ring[1], ring[2]), (ring[0], ring[2], ring[3])):
                if len(set(face)) == 3:
                    out[surface.of[upper[0]]].append(tuple((point, None) for point in face))
    return out
