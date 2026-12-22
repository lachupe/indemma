import math
import os
import sys
from collections import defaultdict
from itertools import pairwise

import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import elven_gates as E  # noqa: E402

NEAR = 1e-9
LEAF = (0.4, 0.5)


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
    def __init__(self, surface="body", grain="y", fine=False):
        self.surface, self.grain, self.fine = surface, grain, fine
        self.faces = []

    def face(self, corners, tones, grain=None):
        if len({E.spot(corner) for corner in corners}) == 3:
            self.faces.append((tuple(corners), tuple(tones), grain or self.grain))

    def band(self, left, right, tones=(1.0, 1.0), grain=None):
        chains = [[(share, (point, tone)) for share, point in chain] for chain, tone in zip((left, right), tones, strict=True)]
        for made in E.strip(*chains):
            self.face([point for point, _ in made], [tone for _, tone in made], grain)

    def loops(self, rings, tones, grain=None):
        for (a, b), pair in zip(pairwise(rings), pairwise(tones), strict=True):
            self.band(*([*enumerate(ring), (len(ring), ring[0])] for ring in (a, b)), pair, grain)

    def fill(self, outer, place, holes=(), tone=1.0, grain=None):
        flat = [*outer, *(p for hole in holes for p in hole)]
        for made in triangulated(outer, holes):
            self.face([place(*flat[i]) for i in made], (tone,) * 3, grain)

    def settled(self):
        index, faces = {}, []
        for corners, _, _ in self.faces:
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
                other = second if first[0] == at else first
                own = first if first[0] == at else second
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
    start, slot = len(part.verts), part.slot(solid.surface)
    placed = [Vector(move(tuple(float(v) for v in point))) for point in points]
    part.verts += placed
    for face, (_, tones, grain), back in zip(faces, solid.faces, turned, strict=True):
        ring, shades = (face[::-1], tones[::-1]) if back else (face, tones)
        a, b, c = (np.array(tuple(placed[i])) for i in ring)
        flat = int(np.abs(np.cross(b - a, c - a)).argmax())
        axes = [axis for axis in range(3) if axis != flat]
        along = "xyz".index(grain)
        if along in axes:
            axes = [along, *(axis for axis in axes if axis != along)]
        part.faces.append([start + i for i in ring])
        part.slots.append(slot)
        part.fine.append(solid.fine)
        part.uvs.append([(placed[i][axes[0]], placed[i][axes[1]]) for i in ring])
        part.tones.append(list(shades))


def box(low, high, surface="body", grain="y", fine=False, taper=lambda point: point):
    solid = Solid(surface, grain, fine)
    ring = lambda y: [taper((x, y, z)) for x, z in ((low[0], low[2]), (high[0], low[2]), (high[0], high[2]), (low[0], high[2]))]
    rings = ring(low[1]), ring(high[1])
    solid.loops(rings, (1.0, 1.0))
    for a, b, c, d in rings:
        solid.face((a, b, c), (1.0,) * 3)
        solid.face((a, c, d), (1.0,) * 3)
    return solid


def tube(points, radius, sides=4, surface="body", tone=1.0):
    solid, rings = Solid(surface, "x"), []
    for i, point in enumerate(points):
        ahead = np.subtract(points[min(i + 1, len(points) - 1)], points[max(i - 1, 0)]).astype(float)
        if i in (0, len(points) - 1):
            ahead = np.array((1.0, 0.0, 0.0))
        across = np.array((-ahead[1], ahead[0], 0.0)) / math.hypot(ahead[0], ahead[1])
        turns = [math.tau * (k + 0.5) / sides for k in range(sides)]
        rings.append([tuple(np.asarray(point) + radius * (math.cos(t) * across + math.sin(t) * np.array((0.0, 0.0, 1.0)))) for t in turns])
    solid.loops(rings, (tone,) * len(rings))
    for ring in (rings[0], rings[-1]):
        for k in range(1, sides - 1):
            solid.face((ring[0], ring[k], ring[k + 1]), (tone,) * 3)
    return solid


def blade(root, angle, length, wide, deep, lean=0.0):
    along, across = (math.cos(angle), math.sin(angle)), (-math.sin(angle), math.cos(angle))
    spot = lambda u, v, z: (root[0] + u * length * along[0] + v * wide * across[0], root[1] + u * length * along[1] + v * wide * across[1], root[2] + z + lean * u)
    rim = [spot(u, v, 0.0) for u, v in ((0.0, -0.08), (0.34, -0.5), (0.68, -0.36), (1.0, 0.0), (0.68, 0.36), (0.34, 0.5), (0.0, 0.08))]
    solid = Solid("body", "x")
    for side in (1, -1):
        middle = spot(LEAF[0], 0.0, side * deep / 2)
        for a, b in pairwise([*rim, rim[0]]):
            solid.face((middle, a, b), (1.0, 0.84, 0.84))
    return solid


class Vine:
    def __init__(self, path, wide, high, leaves, steps=6):
        self.path, self.wide, self.high = path, wide, high
        plain = [i / steps for i in range(1, steps)]
        self.ends = tuple(path(0.0)), tuple(path(1.0))
        self.ridge = [(0.0, self.ends[0]), *((t, tuple(path(t))) for t in plain), (1.0, self.ends[1])]
        self.sides = {-1: [], 1: []}
        self.leaves = []
        for share, side, angle, length, broad in leaves:
            self.leaf(share, side, angle, length, broad)
        for side, chain in self.sides.items():
            chain += [(t, self.beside(t, side), None) for t in plain if min((abs(t - own[0]) for own in chain), default=1.0) > 0.35 / steps]
            chain.sort(key=lambda row: row[0])
        self.rim = [self.ends[0], *self.walked(-1), self.ends[1], *self.walked(1)[::-1]]

    def heading(self, share):
        low, high = (np.array(self.path(min(max(share + step, 0.0), 1.0))) for step in (-0.01, 0.01))
        return (high - low) / np.hypot(*(high - low))

    def beside(self, share, side):
        ahead = self.heading(share)
        reach = side * self.wide / 2 * min(1.0, 0.35 + 2.0 * (1.0 - share), 0.35 + 6.0 * share)
        return tuple(np.array(self.path(share)) + reach * np.array((-ahead[1], ahead[0])))

    def leaf(self, share, side, angle, length, broad):
        step = 0.4 * self.wide / self.span()
        foot = [self.beside(share + turn * step, side) for turn in (-1, 1)]
        ahead = self.heading(share)
        turn = math.atan2(ahead[1], ahead[0]) + side * angle
        along, across = np.array((math.cos(turn), math.sin(turn))), side * np.array((-math.sin(turn), math.cos(turn)))
        root = (np.array(foot[0]) + np.array(foot[1])) / 2
        spot = lambda u, v: tuple(root + u * length * along + v * broad * across)
        rim = [foot[0], spot(0.46, 0.5), spot(1.0, 0.0), spot(0.46, -0.5), foot[1]]
        self.sides[side] += [(share - step, foot[0], rim), (share + step, foot[1], None)]
        self.leaves.append((spot(*LEAF[:1], 0.0), rim))

    def span(self):
        return sum(math.dist(a, b) for (_, a), (_, b) in pairwise((i / 20, self.path(i / 20)) for i in range(21)))

    def walked(self, side):
        return [point for _, own, rim in self.sides[side] for point in (rim[:-1] if rim else [own])]

    def carve(self, solid, place, tones=(0.72, 1.0)):
        low, high = tones
        lifted = [(t, place(*point, self.high if 0.0 < t < 1.0 else 0.0)) for t, point in self.ridge]
        for chain in self.sides.values():
            edge = [(0.0, self.ends[0]), *((t, point) for t, point, _ in chain), (1.0, self.ends[1])]
            solid.band(lifted, [(t, place(*point, 0.0)) for t, point in edge], (high, low))
        for middle, rim in self.leaves:
            for a, b in pairwise([*rim, rim[0]]):
                solid.face((place(*middle, self.high * 1.3), place(*a, 0.0), place(*b, 0.0)), (high, low, low))


def carved(solid, outer, vines, place, tone=0.92):
    solid.fill(outer, lambda u, v: place(u, v, 0.0), [vine.rim for vine in vines], tone)
    for vine in vines:
        vine.carve(solid, place)
