import os
import sys
from collections import defaultdict
from itertools import pairwise

import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import elven_gates as E  # noqa: E402

NEAR = 1e-9
WIDE, HIGH = 4.0, 4.15
PLAIN = 0.985


def cross(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def area(ring):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in pairwise([*ring, ring[0]])) / 2


def crosses(a, b, starts, ends):
    side = lambda p, q, r: (q[..., 0] - p[..., 0]) * (r[..., 1] - p[..., 1]) - (q[..., 1] - p[..., 1]) * (r[..., 0] - p[..., 0])
    a, b = np.asarray(a), np.asarray(b)
    apart = [np.abs(points - end).max(1) > NEAR for points in (starts, ends) for end in (a, b)]
    free = np.logical_and.reduce(apart)
    first, second = side(a, b, starts), side(a, b, ends)
    third, fourth = side(starts, ends, a[None]), side(starts, ends, b[None])
    return bool((free & (first * second <= NEAR) & (third * fourth <= NEAR)).any())


def joined(points, outer, holes):
    loop, left = list(outer), [list(hole) for hole in holes]
    while left:
        edges = [(ring[i], ring[(i + 1) % len(ring)]) for ring in [loop, *left] for i in range(len(ring))]
        starts, ends = (points[[edge[i] for edge in edges]] for i in (0, 1))
        pairs = sorted((float(np.hypot(*(points[a] - points[b]))), i, h, j) for i, a in enumerate(loop) for h, hole in enumerate(left) for j, b in enumerate(hole))
        _, i, h, j = next(pair for pair in pairs if not crosses(points[loop[pair[1]]], points[left[pair[2]][pair[3]]], starts, ends))
        hole = left.pop(h)
        loop = [*loop[:i + 1], *hole[j:], *hole[:j + 1], *loop[i:]]
    return loop


def worth(points, loop, i):
    ids = loop[i - 1], loop[i], loop[(i + 1) % len(loop)]
    a, b, c = (points[k] for k in ids)
    size = cross(a, b, c)
    longest = max(float(((p - q) ** 2).sum()) for p, q in ((a, b), (b, c), (c, a)))
    if size < 1e-7 or size < 1e-5 * longest:
        return -1.0
    rest = points[loop]
    apart = np.logical_and.reduce([np.abs(rest - corner).max(1) > NEAR for corner in (a, b, c)])
    inside = np.logical_and.reduce([(q[0] - p[0]) * (rest[:, 1] - p[1]) - (q[1] - p[1]) * (rest[:, 0] - p[0]) > -1e-8 for p, q in ((a, b), (b, c), (c, a))])
    return -1.0 if (apart & inside).any() else size / longest


def triangulated(outer, holes=()):
    points = np.array([*outer, *(p for hole in holes for p in hole)], float)
    rings, at = [], 0
    for number, ring in enumerate([outer, *holes]):
        ids = list(range(at, at + len(ring)))
        rings.append(ids if (area(ring) > 0) == (number == 0) else ids[::-1])
        at += len(ring)
    loop, faces = joined(points, rings[0], rings[1:]), []
    scores = [worth(points, loop, i) for i in range(len(loop))]
    while len(loop) > 3:
        best = max(range(len(loop)), key=scores.__getitem__)
        if scores[best] < 0:
            scores = [worth(points, loop, i) for i in range(len(loop))]
            best = max(range(len(loop)), key=scores.__getitem__)
            if scores[best] < 0:
                raise ValueError("no ear left in a ring of %d" % len(loop))
        faces.append((loop[best - 1], loop[best], loop[(best + 1) % len(loop)]))
        del loop[best], scores[best]
        for i in (best - 1, best % len(loop)):
            scores[i] = worth(points, loop, i)
    return [*faces, tuple(loop)]


class Solid:
    def __init__(self, kind="stone", wide=WIDE):
        self.kind, self.wide = kind, wide
        self.faces = []

    def coords(self, corners, tones):
        if min(tones) < PLAIN:
            low, high = np.min(corners, 0), np.max(corners, 0)
            along = int((high - low).argmax())
            return [(self.kind + "-shade", (corner[along] + WIDE / 2) / (WIDE + HIGH), tone) for corner, tone in zip(corners, tones, strict=True)]
        a, b, c = np.array(corners)
        flat = int(np.abs(np.cross(b - a, c - a)).argmax())
        across, up = ((2, 1), (0, 2), (0, 1))[flat]
        lift = 0.0 if up == 1 else WIDE / 2
        return [(self.kind, corner[across] / self.wide + 0.5, (corner[up] + lift) / HIGH) for corner in corners]

    def face(self, corners, tones=(1.0, 1.0, 1.0), coords=None):
        if len({E.spot(corner) for corner in corners}) == 3:
            self.faces.append((tuple(corners), tuple(coords or self.coords(corners, tones))))

    def band(self, left, right, tones=(1.0, 1.0)):
        chains = [[(share, (point, tone)) for share, point in chain] for chain, tone in zip((left, right), tones, strict=True)]
        for made in E.strip(*chains):
            self.face([point for point, _ in made], [tone for _, tone in made])

    def pictured(self, left, right):
        for made in E.strip(left, right):
            self.face([point for point, _ in made], coords=[coords for _, coords in made])

    def loops(self, rings, tones):
        for (a, b), pair in zip(pairwise(rings), pairwise(tones), strict=True):
            self.band(*([*enumerate(ring), (len(ring), ring[0])] for ring in (a, b)), pair)

    def fill(self, outer, place, holes=(), tone=1.0, paint=None):
        flat = [*outer, *(p for hole in holes for p in hole)]
        for made in triangulated(outer, holes):
            self.face([place(*flat[i]) for i in made], (tone,) * 3, [paint(*flat[i]) for i in made] if paint else None)

    def settled(self):
        index, faces = {}, []
        for corners, _ in self.faces:
            faces.append([index.setdefault(E.spot(corner), len(index)) for corner in corners])
        beside = defaultdict(list)
        for at, face in enumerate(faces):
            for a, b in pairwise([*face, face[0]]):
                beside[frozenset((a, b))].append((at, (a, b)))
        if any(len(pair) != 2 for pair in beside.values()):
            raise ValueError("%d edges are not shared by two faces" % sum(len(pair) != 2 for pair in beside.values()))
        turned, stack = {0: False}, [0]
        while stack:
            at = stack.pop()
            for edge in pairwise([*faces[at], faces[at][0]]):
                first, second = beside[frozenset(edge)]
                other, own = (second, first) if first[0] == at else (first, second)
                if other[0] not in turned:
                    turned[other[0]] = turned[at] ^ (own[1] == other[1])
                    stack.append(other[0])
        if len(turned) != len(faces):
            raise ValueError("a solid is one piece")
        points = np.array(list(index))
        corners = points[np.array(faces)]
        sign = np.array([-1.0 if turned[i] else 1.0 for i in range(len(faces))])
        inward = float((np.einsum("ij,ij->i", corners[:, 0], np.cross(corners[:, 1], corners[:, 2])) * sign).sum()) < 0
        return points, faces, [turned[i] ^ inward for i in range(len(faces))]


def laid(part, solid, move=lambda point: point):
    points, faces, turned = solid.settled()
    start = len(part.verts)
    part.verts += [Vector(move(tuple(float(v) for v in point))) for point in points]
    for face, (_, coords), back in zip(faces, solid.faces, turned, strict=True):
        ring, spots = (face[::-1], coords[::-1]) if back else (face, coords)
        part.faces.append([start + i for i in ring])
        part.uvs.append([E.pictured(part.sheet.places, spot) for spot in spots])


def box(low, high, kind="stone", taper=lambda point: point, tone=1.0):
    solid = Solid(kind)
    ring = lambda y: [taper((x, y, z)) for x, z in ((low[0], low[2]), (high[0], low[2]), (high[0], high[2]), (low[0], high[2]))]
    rings = ring(low[1]), ring(high[1])
    solid.loops(rings, (tone, tone))
    for a, b, c, d in rings:
        solid.face((a, b, c), (tone,) * 3)
        solid.face((a, c, d), (tone,) * 3)
    return solid
