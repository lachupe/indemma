"""The joints of a brick wall cut into the natural stone of a worked room's walls (worked_walls.BRICK): grooves alone, no stone is added.

A Joints is a profile of a dressing.Face. Its grooves are far finer than the wall's own triangles, so the wall inside its box is laid anew
(lay()): the box is cut out along its own edges, and each brick's face and the two slopes of each joint are laid between the points its edge has."""
from __future__ import annotations

from itertools import pairwise
from typing import NamedTuple

import numpy as np

FILE_GRID = 64
HALF, DEEP = 2 / FILE_GRID, 3 / FILE_GRID
COURSE, LONG = 0.62, 1.6
OVER_FOOT, UNDER_ROOF, FROM_END = 0.40, 0.19, 0.45
NEAR = 0.004
LEAST = 1e-6
CLEAR = 0.09
BESIDE = 1.5 / FILE_GRID


def snapped(value, floor=0.0):
    """The place nearest `value` where the file keeps a point, both over `floor`."""
    return round((floor + value) * FILE_GRID) / FILE_GRID - floor


def laid(spans, floor, spring):
    """[Joints] of the stretches `spans` of a wall `spring` high: whole courses COURSE high or nearly, from over the foot to under the shadow; bricks
    LONG or a little less, every second course half a brick on."""
    low, high = snapped(OVER_FOOT, floor), snapped(spring - UNDER_ROOF, floor)
    if high - low < COURSE:
        return []
    count = max(round((high - low) / COURSE), 1)
    beds = [snapped(at, floor) for at in np.linspace(low, high, count + 1)]
    out = []
    for a, b in spans:
        lo, hi = snapped(a + FROM_END), snapped(b - FROM_END)
        if hi - lo < 2.0 * LONG:
            continue
        bricks = int(np.ceil((hi - lo) / LONG))
        size = (hi - lo) / bricks
        rows = [[lo, *(snapped(lo + size * k) for k in range(1, bricks)), hi], [lo, *(snapped(lo + size * (k + 0.5)) for k in range(bricks)), hi]]
        out.append(Joints(tuple(beds), tuple(tuple(rows[k % 2]) for k in range(count))))
    return out


class Joints(NamedTuple):
    """`beds`: the heights of the level joints; `rises`: the places of the upright ones of each course between two beds, the first and last the same in
    all. Each joint is HALF wide to either side of its line and DEEP there."""
    beds: tuple
    rises: tuple

    @property
    def box(self):
        return self.rises[0][0] - HALF, self.beds[0] - HALF, self.rises[0][-1] + HALF, self.beds[-1] + HALF

    def courses(self):
        return list(zip(self.rises, self.beds, self.beds[1:], strict=False))

    def cuts(self):
        x0, y0, x1, y1 = self.box

        def inside(u, h):
            return (u > x0 - NEAR) & (u < x1 + NEAR) & (h > y0 - NEAR) & (h < y1 + NEAR)

        return [(lambda u, h, at=at: u - at, lambda u, _h: np.ones(len(u), bool)) for at in (x0, x1)] \
            + [(lambda u, h, at=at: h - at, inside) for at in (y0, y1)]

    def depth(self, u, h):
        out = np.zeros(len(u))
        x0, y0, x1, y1 = self.box
        near = np.flatnonzero((u > x0) & (u < x1) & (h > y0) & (h < y1))
        u, h = u[near], h[near]
        least = np.full(len(near), np.inf)
        lines = [(self.rises[0][0], at, self.rises[0][-1], at) for at in self.beds] + [(x, a, x, b) for xs, a, b in self.courses() for x in xs]
        for a, low, b, high in lines:
            least = np.minimum(least, np.maximum(np.maximum(a - u, u - b), np.maximum(low - h, h - high)))
        out[near] = -DEEP * np.clip(1.0 - least / HALF, 0.0, 1.0)
        return out

    def pieces(self):
        """[corners (u, h), anticlockwise] of every flat piece of the box: the bricks' faces, the slopes round each and those outside them all."""
        x0, y0, x1, y1 = self.box
        lo, hi, low, high = self.rises[0][0], self.rises[0][-1], self.beds[0], self.beds[-1]
        out = []
        for xs, a, b in self.courses():
            for p, q in pairwise(xs):
                outer, inner = [(p, a), (q, a), (q, b), (p, b)], [(p + HALF, a + HALF), (q - HALF, a + HALF), (q - HALF, b - HALF), (p + HALF, b - HALF)]
                out += [inner, *([outer[k], outer[(k + 1) % 4], inner[(k + 1) % 4], inner[k]] for k in range(4))]
        return [*out, [(x0, y0), (x1, y0), (hi, low), (lo, low)], [(lo, high), (hi, high), (x1, y1), (x0, y1)],
                [(x0, y0), (lo, low), (lo, high), (x0, y1)], [(hi, low), (x1, y0), (x1, y1), (hi, high)]]

    def settle(self, mesh, face):
        """The points of `mesh` on `face` that the file would keep beside a side of the box drawn onto it, before anything is cut there."""
        u, h, _off = face.read(mesh.v)
        on = face.on(mesh.v)
        x0, y0, x1, y1 = self.box
        within = on & (u > x0 - BESIDE) & (u < x1 + BESIDE) & (h > y0 - BESIDE) & (h < y1 + BESIDE)
        for at in (y0, y1):
            near = within & (np.abs(h - at) < BESIDE)
            mesh.v[near, 1] += at - h[near]
        for at in (x0, x1):
            near = within & (np.abs(u - at) < BESIDE)
            mesh.v[near] += np.outer(at - u[near], (face.along[0], 0.0, -face.along[1]))

    def level(self, heights):
        """The height across the bricks' faces of one course, clear of its joints, nearest the middle one of `heights`."""
        middle = float(np.median(heights))
        return min((min(max(middle, a + CLEAR), b - CLEAR) for a, b in zip(self.beds, self.beds[1:], strict=False)), key=lambda at: abs(at - middle))

    def lay(self, mesh, face, walls):
        """The triangles of the parts `walls` of `mesh` on `face` inside the box replaced by the pieces(), flat as yet: dressing.moved() sinks them.
        The line the walls' two parts meet at runs level across the faces of one course there, from just inside the box's ends: along a joint it
        would leave slivers the file's grid folds. Every triangle beside the box or that line takes the points that come to lie on it."""
        x0, y0, x1, y1 = self.box
        u, height, _off = face.read(mesh.v)
        on = face.on(mesh.v)
        middle = np.stack([u[mesh.tri].mean(axis=1), height[mesh.tri].mean(axis=1)])
        mine = on[mesh.tri].all(axis=1) & np.isin(mesh.part, walls) & (middle[0] > x0) & (middle[0] < x1) & (middle[1] > y0) & (middle[1] < y1)
        old = np.flatnonzero(mine)
        a, b, c = mesh.tri[old].T
        twice = (u[b] - u[a]) * (height[c] - height[a]) - (u[c] - u[a]) * (height[b] - height[a])
        whole = (x1 - x0) * (y1 - y0)
        if abs(np.abs(twice).sum() / 2.0 - whole) > NEAR * 2.0 * (x1 - x0 + y1 - y0):
            raise ValueError("the joints at %s lie on %.2f of wall, not %.2f" % (face.origin, np.abs(twice).sum() / 2.0, whole))
        edges = {}
        for row, k in zip(mesh.tri[old].tolist(), mesh.part[old].tolist(), strict=True):
            for p, q in zip(row, [*row[1:], row[0]], strict=True):
                edges.setdefault((min(p, q), max(p, q)), []).append(k)
        meets = [edge for edge, parts in edges.items() if len(set(parts)) > 1]
        seam = {edge for edge, parts in edges.items() if len(parts) == 1} | set(meets)
        kept = sorted({p for edge in seam for p in edge})
        on_line = np.array(sorted({p for edge in meets for p in edge}), np.int64)
        on_line = on_line[(u[on_line] > x0 + NEAR) & (u[on_line] < x1 - NEAR)]
        level = self.level(height[on_line]) if len(on_line) else 0.0
        down = level - height[on_line]
        mesh.v[on_line, 1] += down
        height[on_line] += down
        points = Points(mesh, face, self.box, np.array([u[kept], height[kept]]).T, kept)
        inner, parted = set(on_line.tolist()), []
        for p, q in meets:
            way = sorted((u[k], height[k]) if k in inner else (x0 if u[k] < (x0 + x1) / 2.0 else x1, height[k]) for k in (p, q))
            if (p in inner) != (q in inner):
                turn = (x0 + HALF / 2.0 if way[0][0] < x0 + NEAR else x1 - HALF / 2.0, level)
                points.turns[min(p, q), max(p, q)] = points.of(turn)
                way.insert(1, turn)
            parted += list(pairwise(way))
        line = Parting(parted, min(walls), max(walls), int(mesh.part[old[0]]))
        pieces = [cut for piece in self.pieces() for cut in line.cut(piece)]
        for piece, _part in pieces:
            for corner in piece:
                points.of(corner)
        made, part = [], []
        for piece, k in pieces:
            ring = points.ring(piece)
            if len(ring) > 2:
                made += [row if twice.sum() > 0.0 else row[::-1] for row in ears([points.at[i] for i in ring], ring)]
                part += [k] * (len(ring) - 2)
        made, left = [[points.ids[i] for i in row] for row in made], ~mine
        for at in np.flatnonzero(left & (np.isin(mesh.tri, kept).sum(axis=1) > 1)).tolist():
            more = points.sewn(mesh.tri[at].tolist(), seam)
            if more:
                left[at] = False
                made += more
                part += [int(mesh.part[at])] * len(more)
        mesh.v = np.concatenate([mesh.v, points.fresh()])
        mesh.tri = np.concatenate([mesh.tri[left], np.array(made)])
        mesh.part = np.concatenate([mesh.part[left], part])
        mesh.fresh = np.concatenate([mesh.fresh[left], np.ones(len(made), bool)])


class Parting:
    """The line the walls' two parts meet at on a face, `edges` [((u, h), (u, h))] from left to right: `low` lies under it and `high` over it; where
    there is none the whole is of the part `only`."""

    def __init__(self, edges, low, high, only):
        self.low, self.high, self.only = low, high, only
        self.edges = sorted((a, b) for a, b in edges if b[0] - a[0] > NEAR)

    def cut(self, piece):
        """[(corners, part)] of a convex piece cut along the line, whole where the line does not cross it."""
        if not self.edges:
            return [(piece, self.only)]
        first, last = min(at[0] for at in piece), max(at[0] for at in piece)
        along = [h for p, q in self.edges for u, h in (p, q) if p[0] <= last and q[0] >= first]
        if min(at[1] for at in piece) > max(along):
            return [(piece, self.high)]
        if max(at[1] for at in piece) < min(along):
            return [(piece, self.low)]
        out = []
        for k, ((p, a), (q, b)) in enumerate(self.edges):
            slope = (b - a) / (q - p)
            own = piece
            if k:
                own = half(own, lambda at, p=p: at[0] - p)
            if k < len(self.edges) - 1:
                own = half(own, lambda at, q=q: q - at[0])

            def over(at, p=p, a=a, slope=slope):
                return at[1] - a - slope * (at[0] - p)
            out += [(one, part) for one, part in ((half(own, lambda at, over=over: -over(at)), self.low), (half(own, over), self.high)) if area(one) > LEAST]
        return out


def half(ring, value):
    """The part of a convex ring of corners where `value`(corner), linear, is not below zero."""
    out = []
    for a, b in zip(ring, [*ring[1:], *ring[:1]], strict=True):
        va, vb = value(a), value(b)
        if va >= 0.0:
            out.append(a)
        if va * vb < 0.0:
            t = va / (va - vb)
            out.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
    return out


def area(ring):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, [*ring[1:], *ring[:1]], strict=True)) / 2.0


class Points:
    """The points of a laid box: those its seams have in the mesh (`kept` ids at `at`) and the pieces' own corners."""

    def __init__(self, mesh, face, box, at, kept):
        self.mesh, self.face, self.box = mesh, face, box
        self.at, self.ids = at.tolist(), list(kept)
        self.old = len(kept)
        self.named, self.turns = {}, {}

    def of(self, corner):
        """The point at a piece's corner: the one that is there already, if the file keeps both at one place."""
        key = (round(corner[0], 5), round(corner[1], 5))
        if key not in self.named:
            at = np.array(self.at)
            away = np.abs(at - corner).max(axis=1) + (self.kept_at(at) != self.kept_at(np.array([corner]))).any(axis=1)
            k = int(np.argmin(away))
            if away[k] >= 1.0:
                k = len(self.at)
                self.ids.append(len(self.mesh.v) + k - self.old)
                self.at.append(list(corner))
            self.named[key] = k
        return self.named[key]

    def kept_at(self, at):
        """The places the file keeps points of the face at."""
        return np.rint((at + (0.0, self.face.floor)) * FILE_GRID)

    def between(self, first, last):
        """The points on the straight line from one to another, in turn: those of a side of the box only on a line along it."""
        at = np.array(self.at)
        beside = np.abs(at[:, [0, 1, 0, 1]] - self.box) < NEAR
        way = at[last] - at[first]
        size = max(float(np.hypot(*way)), 1e-9)
        at = at - at[first]
        along, off = at @ way / size, np.abs(at[:, 0] * way[1] - at[:, 1] * way[0]) / size
        return sorted((int(k) for k in np.flatnonzero((off < NEAR) & (along > NEAR / 2.0) & (along < size - NEAR / 2.0)
                                                    & ~(beside & ~(beside[first] & beside[last])).any(axis=1)) if k not in (first, last)), key=lambda k: along[k])

    def ring(self, piece):
        """A piece's corners with every point that lies on its sides between them, in turn."""
        corners = [self.of(corner) for corner in piece]
        out = []
        for first, last in zip(corners, [*corners[1:], corners[0]], strict=True):
            if first != last:
                out += [first, *self.between(first, last)]
        return list(dict.fromkeys(out))

    def sewn(self, row, seam):
        """The triangles that stand for the triangle `row` beside the box, with the points its sides on a `seam` have; none where they have none."""
        at = {k: i for i, k in enumerate(self.ids[:self.old])}
        rows = [list(row)]
        for p, q in zip(row, [*row[1:], row[0]], strict=True):
            if (min(p, q), max(p, q)) in seam:
                turn = self.turns.get((min(p, q), max(p, q)))
                on_way = self.between(at[p], at[q]) if turn is None else [*self.between(at[p], turn), turn, *self.between(turn, at[q])]
                for i in on_way:
                    new = self.ids[i]
                    k = next(k for k, one in enumerate(rows) if p in one and q in one)
                    far = next(c for c in rows[k] if c not in (p, q))
                    rows[k:k + 1] = [[p, new, far], [new, q, far]]
                    p = new
        return rows if len(rows) > 1 else []

    def fresh(self):
        u, h = np.array(self.at[self.old:]).T
        (x, y), (ax, ay) = self.face.origin, self.face.along
        return np.stack([x + u * ax, self.face.floor + h, -(y + u * ay)], axis=1)


def ears(at, ring):
    """The triangles of a convex ring of points, some of them on its straight sides: each time the ear with the widest least corner."""
    at, ring, out = list(at), list(ring), []

    def worth(k):
        a, b, c = at[k - 1], at[k], at[(k + 1) % len(at)]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        long = max((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 for p, q in ((a, b), (b, c), (c, a)))
        rest = [p for j, p in enumerate(at) if j not in ((k - 1) % len(at), k, (k + 1) % len(at))]
        side = [(p[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[1] - a[1]) for p in rest]
        flat = len(at) > 3 and all(s >= -1e-4 for s in side)
        return -1.0 if area < 1e-5 or flat else area / long
    while len(at) > 3:
        k = max(range(len(at)), key=worth)
        out.append((ring[k - 1], ring[k], ring[(k + 1) % len(at)]))
        del at[k], ring[k]
    return [*out, tuple(ring)]
