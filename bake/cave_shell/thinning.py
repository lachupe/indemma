"""Points a flat face does not need, taken out of the mesh of cut stone (dressing.py): a cut ends in many small triangles that lie in one plane."""
from __future__ import annotations

import numpy as np

from bake.tiles import pack

FLAT = 1.0 - 1e-6
STRAIGHT = 1.0 - 1e-7
LONG = 4.0
THIN = 0.004
PASSES = 3


def sized(p, q, r):
    """(twice the face's area along its normal, its longest edge)."""
    ux, uy, uz = q[0] - p[0], q[1] - p[1], q[2] - p[2]
    vx, vy, vz = r[0] - p[0], r[1] - p[1], r[2] - p[2]
    n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
    wx, wy, wz = vx - ux, vy - uy, vz - uz
    long = max(ux * ux + uy * uy + uz * uz, vx * vx + vy * vy + vz * vz, wx * wx + wy * wy + wz * wz) ** 0.5
    return n, long


class Thinned:
    """The triangles `tri` of the points `v`, each of a part `part`, without the points `free` [bool a point] that only lie in a plane or along a straight
    edge of one: no face grows longer than LONG, turns or changes its part. Two points of an edge that the file keeps at one place are one."""

    def __init__(self, v, tri, part, free):
        self.v = v.tolist()
        self.tri = [tuple(row) for row in tri.tolist()]
        self.part = part.tolist()
        self.free = free
        self.of = [set() for _ in self.v]
        self.normal = []
        for k, row in enumerate(self.tri):
            for a in row:
                self.of[a].add(k)
            n, _long = sized(*(self.v[a] for a in row))
            size = max((n[0] ** 2 + n[1] ** 2 + n[2] ** 2) ** 0.5, 1e-15)
            self.normal.append((n[0] / size, n[1] / size, n[2] / size))
        self.alive = [True] * len(self.tri)

    def run(self):
        self.weld()
        left = [a for a in np.flatnonzero(self.free).tolist() if self.of[a]]
        for _ in range(PASSES):
            kept = [a for a in left if not self.dropped(a)]
            if len(kept) == len(left):
                break
            left = kept
        self.weld()
        rows = [k for k, alive in enumerate(self.alive) if alive]
        return np.array([self.tri[k] for k in rows], np.int64).reshape(-1, 3), np.array([self.part[k] for k in rows], np.int64)

    def weld(self):
        """Two points the file keeps at one place made one, the ends of an edge or the tips of two faces on one edge: two surfaces through such a
        pair would share the edges beside it."""
        at = {}
        for a, place in enumerate(np.rint(np.array(self.v) * pack.QUANTUM).astype(np.int64).tolist()):
            if self.of[a]:
                at.setdefault(tuple(place), []).append(a)
        for held in at.values():
            for a in held if len(held) > 1 else ():
                if self.free[a]:
                    next((b for b in held if b != a and self.of[b] and self.met(a, b)), None)

    def met(self, a, b):
        """Whether `a` could be moved to `b` with the faces between the two gone, and is."""
        near, far = self.round(a), self.round(b)
        shared = [c for c in near if c in far]
        if len(shared) != 2 or any(len(ks) != 2 for ks in near.values()):
            return False
        between = near[b] if b in near else [k for k in self.of[a] | self.of[b] if set(shared) < set(self.tri[k])]
        if len(between) != 2 or (b not in near and not (self.of[a] & set(between) and self.of[b] & set(between))):
            return False
        self.join(a, b, {b: between})
        return True

    def round(self, a):
        """{point: [triangles]} the points an edge joins to `a`."""
        out = {}
        for k in self.of[a]:
            for b in self.tri[k]:
                if b != a:
                    out.setdefault(b, []).append(k)
        return out

    def dropped(self, a):
        near = self.round(a)
        if not near or any(len(ks) != 2 for ks in near.values()):
            return False
        edges = [b for b, (j, k) in near.items() if self.part[j] != self.part[k]
                 or sum(p * q for p, q in zip(self.normal[j], self.normal[k], strict=True)) < FLAT]
        if edges:
            if len(edges) != 2:
                return False
            p, q = (np.subtract(self.v[b], self.v[a]) for b in edges)
            if float(p @ q) > -STRAIGHT * float(np.linalg.norm(p) * np.linalg.norm(q)):
                return False
        best, least = None, THIN
        for b in edges or near:
            worst = self.worst(a, b, near)
            if worst > least:
                best, least = b, worst
        if best is None:
            return False
        self.join(a, best, near)
        return True

    def worst(self, a, b, near):
        """The least height of the faces round `a` once it is moved to `b`; 0 where one turns, grows too long or the surface would close on itself."""
        if sum(1 for c in self.round(b) if c in near) != 2:
            return 0.0
        out = np.inf
        for k in self.of[a]:
            if k in near[b]:
                continue
            n, long = sized(*(self.v[b if c == a else c] for c in self.tri[k]))
            area = n[0] * self.normal[k][0] + n[1] * self.normal[k][1] + n[2] * self.normal[k][2]
            if long > LONG or area <= 0.0:
                return 0.0
            out = min(out, area / long)
        return out

    def join(self, a, b, near):
        for k in near[b]:
            self.alive[k] = False
            for c in self.tri[k]:
                self.of[c].discard(k)
        for k in list(self.of[a]):
            self.tri[k] = tuple(b if c == a else c for c in self.tri[k])
            self.of[b].add(k)
        self.of[a].clear()
