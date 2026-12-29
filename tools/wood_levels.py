"""A coarser wood for a tree, drawn from its own near wood: fewer triangles, the same bark."""

from __future__ import annotations

import heapq
import math

import numpy as np

from tools import level_error

WELD = 1e-4
RIM = 0.5
TURN = 0.2
SHARE = 0.5
STRAY = 0.5
STEP = 0.9


def welded(points, triangles):
    """The points without the copies that the seams of the bark make, and the triangles between them that have an area."""
    _, first, into = np.unique(np.round(points / WELD).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    order = np.argsort(first, kind="stable")
    rank = np.empty(len(order), int)
    rank[order] = np.arange(len(order))
    whole = rank[into.reshape(-1)][triangles]
    kept = (whole[:, 0] != whole[:, 1]) & (whole[:, 1] != whole[:, 2]) & (whole[:, 2] != whole[:, 0])
    return points[first[order]].astype(float), whole[kept]


def cross(a, b):
    return a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def minus(a, b):
    return a[0] - b[0], a[1] - b[1], a[2] - b[2]


def plane(normal, point, weight):
    a, b, c = normal
    d = -dot(normal, point)
    return tuple(weight * each for each in (a * a, a * b, a * c, a * d, b * b, b * c, b * d, c * c, c * d, d * d, 1.0))


def added(one, other):
    return tuple(a + b for a, b in zip(one, other, strict=True))


def off(quadric, point):
    """The mean squared distance of a point from the planes of a quadric."""
    aa, ab, ac, ad, bb, bc, bd, cc, cd, dd, weight = quadric
    x, y, z = point
    total = aa * x * x + bb * y * y + cc * z * z + dd + 2 * (ab * x * y + ac * x * z + bc * y * z + ad * x + bd * y + cd * z)
    return max(total, 0.0) / weight ** SHARE if weight > 0 else 0.0


def lowest(quadric):
    """The point nearest to all the planes of a quadric, if there is one."""
    aa, ab, ac, ad, bb, bc, bd, cc, cd, _, weight = quadric
    one, two, three = bb * cc - bc * bc, ac * bc - ab * cc, ab * bc - ac * bb
    whole = aa * one + ab * two + ac * three
    if abs(whole) <= 1e-6 * weight ** 3:
        return None
    return (-(ad * one + bd * two + cd * three) / whole,
            -(ad * two + bd * (aa * cc - ac * ac) + cd * (ab * ac - aa * bc)) / whole,
            -(ad * three + bd * (ab * ac - aa * bc) + cd * (aa * bb - ab * ab)) / whole)


class Shrinking:
    """Edges fold into points, the one that moves the surface least first. Each face holds the places of the first surface
    that lie nearest to it, and no fold leaves one of them farther than `reach` metres from the faces around it."""

    def __init__(self, points, triangles, reach):
        self.reach = reach
        self.points = [tuple(map(float, each)) for each in points]
        self.faces = {at: tuple(map(int, each)) for at, each in enumerate(triangles)}
        self.around = [set() for _ in points]
        self.quadrics = [(0.0,) * 11 for _ in points]
        self.changed = [0] * len(points)
        self.waiting = []
        self.held = {at: [] for at in self.faces}
        places, owner = level_error.places(points[triangles])
        for at, place in zip(owner.tolist(), places, strict=True):
            self.held[at].append(place)
        for at, corners in self.faces.items():
            self.held[at] += [points[corner] for corner in corners if not self.around[corner]]
            for corner in corners:
                self.around[corner].add(at)
        edges = {}
        for a, b, c in self.faces.values():
            normal = cross(minus(self.points[b], self.points[a]), minus(self.points[c], self.points[a]))
            size = math.sqrt(dot(normal, normal))
            normal = tuple(each / size for each in normal) if size > 0 else (0.0, 0.0, 0.0)
            for corner in (a, b, c):
                self.quadrics[corner] = added(self.quadrics[corner], plane(normal, self.points[a], size / 2))
            for start, end in ((a, b), (b, c), (c, a)):
                edges.setdefault((min(start, end), max(start, end)), []).append(normal)
        for (start, end), normals in edges.items():
            sharp = 1.0 if len(normals) == 1 else max(0.0, -dot(normals[0], normals[1]))
            along = minus(self.points[end], self.points[start])
            for normal in normals if sharp > 0 else ():
                rim = cross(along, normal)
                size = math.sqrt(dot(rim, rim))
                if size > 0:
                    held = plane(tuple(each / size for each in rim), self.points[start], RIM * sharp * size * size)
                    for corner in (start, end):
                        self.quadrics[corner] = added(self.quadrics[corner], held)
        for start, end in edges:
            self.offer(start, end)

    def offer(self, start, end):
        whole = added(self.quadrics[start], self.quadrics[end])
        one, other = self.points[start], self.points[end]
        middle = tuple((a + b) / 2 for a, b in zip(one, other, strict=True))
        choices = [one, other, middle]
        best = lowest(whole)
        way = minus(one, other)
        if best is not None and dot(minus(best, middle), minus(best, middle)) < dot(way, way):
            choices.append(best)
        cost, at = min((off(whole, each), at) for at, each in enumerate(choices))
        heapq.heappush(self.waiting, (cost, start, end, self.changed[start], self.changed[end], choices[at]))

    def next_to(self, corner):
        return {each for at in self.around[corner] for each in self.faces[at]} - {corner}

    def folds_over(self, corner, other, target):
        for at in self.around[corner]:
            face = self.faces[at]
            if other in face:
                continue
            a, b, c = (self.points[each] for each in face)
            before = cross(minus(b, a), minus(c, a))
            a, b, c = (target if each == corner else self.points[each] for each in face)
            after = cross(minus(b, a), minus(c, a))
            if dot(before, after) <= TURN * math.sqrt(dot(before, before) * dot(after, after)):
                return True
        return False

    def shared_out(self, places, ring, ends, target):
        """The face of the ring that each place is nearest to once both ends lie on the target, unless one is out of reach."""
        if not places or not ring:
            return None if places else []
        corners = np.array([[target if each in ends else self.points[each] for each in self.faces[at]] for at in ring])
        far, _ = nearest(np.array(places), corners)
        return None if far.min(axis=1).max() > self.reach else far.argmin(axis=1).tolist()

    def fold(self, start, end, target):
        shared = self.around[start] & self.around[end]
        if len(self.next_to(start) & self.next_to(end)) != len(shared):
            return
        if self.folds_over(start, end, target) or self.folds_over(end, start, target):
            return
        ring = sorted((self.around[start] | self.around[end]) - shared)
        places = [place for at in (*ring, *sorted(shared)) for place in self.held[at]]
        owner = self.shared_out(places, ring, (start, end), target)
        if owner is None:
            return
        for at in shared:
            del self.held[at]
        for at in ring:
            self.held[at] = []
        for at, place in zip(owner, places, strict=True):
            self.held[ring[at]].append(place)
        self.points[start] = target
        self.quadrics[start] = added(self.quadrics[start], self.quadrics[end])
        self.changed[start] += 1
        self.changed[end] = -1
        for at in shared:
            for corner in self.faces.pop(at):
                self.around[corner].discard(at)
        for at in self.around[end]:
            self.faces[at] = tuple(start if each == end else each for each in self.faces[at])
            self.around[start].add(at)
        self.around[end] = set()
        for each in sorted(self.next_to(start)):
            self.offer(min(start, each), max(start, each))

    def down_to(self, count):
        """The triangles (n, 3, 3) once there are no more than `count`, or as few as the shape lets go."""
        while len(self.faces) > count and self.waiting:
            _, start, end, first, second, target = heapq.heappop(self.waiting)
            if self.changed[start] == first and self.changed[end] == second:
                self.fold(start, end, target)
        return np.array([[self.points[each] for each in self.faces[at]] for at in sorted(self.faces)]).reshape(-1, 3, 3)


def charts(uv, whole, triangles):
    """The piece of the bark sheet that each triangle lies on: triangles that share an edge there as well as on the tree."""
    _, spot = np.unique(np.column_stack((whole, np.round(uv / 1e-5))).astype(np.int64), axis=0, return_inverse=True)
    corners = spot.reshape(-1)[triangles]
    owner = np.arange(corners.max() + 1)
    while True:
        lower = owner.copy()
        np.minimum.at(lower, corners.reshape(-1), np.repeat(owner[corners].min(axis=1), 3))
        lower = lower[lower]
        if (lower == owner).all():
            return owner[corners[:, 0]]
        owner = lower


def nearest(points, corners):
    """The distance of each point to each triangle, and the shares of the triangle's corners at the nearest place."""
    a, b, c = corners.transpose(1, 0, 2)
    flat = np.cross(b - a, c - a)
    size = np.maximum(np.einsum("ti,ti->t", flat, flat), 1e-18)
    way = points[:, None] - corners.transpose(1, 0, 2)[:, None]
    shares = np.empty((len(points), len(corners), 3))
    for corner, (start, end) in enumerate(((1, 2), (2, 0), (0, 1))):
        side = corners[:, end] - corners[:, start]
        shares[..., corner] = np.einsum("pti,ti->pt", way[start], np.cross(flat, side)) / size
    outside = (shares < 0).any(axis=2)
    best = np.where(outside, np.inf, np.einsum("pti,ti->pt", way[0], flat) ** 2 / size)
    for start, end in ((0, 1), (1, 2), (2, 0)):
        side = corners[:, end] - corners[:, start]
        along = np.clip(np.einsum("pti,ti->pt", way[start], side) / np.maximum(np.einsum("ti,ti->t", side, side), 1e-18), 0.0, 1.0)
        far = way[start] - along[..., None] * side
        far = np.einsum("pti,pti->pt", far, far)
        nearer = outside & (far < best)
        best = np.where(nearer, far, best)
        edge = np.zeros((*along.shape, 3))
        edge[..., start], edge[..., end] = 1.0 - along, along
        shares = np.where(nearer[..., None], edge, shares)
    return np.sqrt(best), shares


def clothed(coarse, points, normals, uv, triangles):
    """The normals and the bark of the near wood at the corners of coarse triangles (n, 3, 3), each triangle within one chart."""
    _, into = np.unique(np.round(points / WELD).astype(np.int64), axis=0, return_inverse=True)
    corners, sheet = points[triangles], uv[triangles]
    flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    size = np.linalg.norm(flat, axis=1)
    held = size > 1e-12
    corners, sheet, flat, size = corners[held], sheet[held], flat[held] / size[held, None], size[held]
    of, smooth = charts(uv, into.reshape(-1), triangles)[held], normals[triangles][held]
    sides, turned = corners[:, 1:] - corners[:, :1], sheet[:, 1:] - sheet[:, :1]
    slope = np.einsum("tij,tjk->tik", np.linalg.pinv(sides), turned)
    dense = np.sqrt(np.maximum(np.abs(turned[:, 0, 0] * turned[:, 1, 1] - turned[:, 0, 1] * turned[:, 1, 0]) / size, 1e-12))
    found_normals, found_uv = np.empty((len(coarse), 3, 3)), np.empty((len(coarse), 3, 2))
    for at, face in enumerate(coarse):
        way = np.cross(face[1] - face[0], face[2] - face[0])
        way = way / max(np.linalg.norm(way), 1e-18)
        inner = np.concatenate((face.mean(axis=0)[None], face * 0.6 + face.mean(axis=0) * 0.4))
        reach = np.linalg.norm(face - face.mean(axis=0), axis=1).max()
        far, shares = nearest(np.concatenate((face, inner)), corners)
        away = far + reach * (1.0 - flat @ way)
        chosen = away[:3].argmin(axis=1)
        soft = np.einsum("pc,pci->pi", shares[np.arange(3), chosen], smooth[chosen])
        found_normals[at] = soft / np.maximum(np.linalg.norm(soft, axis=1, keepdims=True), 1e-18)
        best = np.inf
        for anchor in dict.fromkeys(away[3:].argmin(axis=1).tolist()):
            same = np.flatnonzero(of == of[anchor])
            places = np.einsum("ptc,tci->pti", shares[:3, same], sheet[same])
            meant = sheet[anchor, 0] + (face - corners[anchor, 0]) @ slope[anchor]
            stray = away[:3, same] + STRAY * np.linalg.norm(places - meant[:, None], axis=2) / dense[anchor]
            taken = stray.argmin(axis=1)
            cost = stray[np.arange(3), taken].sum()
            if cost < best:
                best, found_uv[at] = cost, places[np.arange(3), taken]
    return found_normals, found_uv


def middle(points, normals, uv, triangles, most, reach):
    """The fewest triangles that stay within `most` metres of the near wood, none of which they leave farther than `reach`
    metres away, as a part of a packet, and their error."""
    near = points[triangles]
    shape = Shrinking(*welded(points, triangles), reach)
    kept, error, count = None, 0.0, len(triangles)
    while count > 1:
        count = int(count * STEP)
        coarse = shape.down_to(count)
        if not 0 < len(coarse) <= count:
            break
        off_by = level_error.between(near, coarse, near, coarse)
        if off_by > most:
            break
        kept, error = coarse, off_by
    if kept is None:
        return None, math.inf
    soft, bark = clothed(kept, points, normals, uv, triangles)
    corners = np.concatenate((kept, soft, bark), axis=2).reshape(-1, 8).round(6)
    corners, used = np.unique(corners, axis=0, return_inverse=True)
    part = dict(p=corners[:, :3], n=corners[:, 3:6], uv=corners[:, 6:], i=used)
    return {name: values.reshape(-1).tolist() for name, values in part.items()}, error
