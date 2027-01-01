"""The cut stone of the worked rooms' walls (worked.py): the reveals round their doorways (worked_doors.py), the foot and the shadow under the roof, and
the piers and ribs of a room told to have bays.

Every wall of theirs is a flat face. dressed() cuts its triangles along the lines a profile turns at, in every part of the mesh that has an edge on
the face, and moves the points in or out of the stone by the profile's own depth, so that the hollow stays closed and no edge lies unevenly.
Profiles are data: rows of (height, half width, how far out) for a pier, (height, how far out) for a foot, (offset, how deep) for a reveal."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell import brickwork
from bake.cave_shell.thinning import Thinned
from bake.cave_shell.worked_doors import LINTEL, dropped, outline
from bake.cave_shell.worked_vaults import CURVE, HEAD_BACK

ON_HEAD = 0.03
ON_FACE = 2e-3
WELD = 1e4
SNAP = 3e-3
EDGE = 0.02
GROOVE_END = 0.06
END_CUT = 0.35
CLIP = 0.10
FOOT = ((0.0, 0.12), (0.18, 0.12), (0.33, 0.0))
SHADOW = ((0.0, 0.0), (EDGE, -0.07), (0.09, -0.07), (0.09 + EDGE, 0.0))
WALLS = ("walls", "walls_high")
MOVED = (*WALLS, "floor", "ceiling", "dark", "rim")
ROOF = ("ceiling", "dark")


class Face(NamedTuple):
    """An upright wall of a worked room: a point of it, the way along it and into the room, how far it runs, its floor and its head over that, its
    doorways and the profiles on it, each with cuts(face) -> [(value(u, h), kept(u, h))] and depth(u, h)."""
    origin: tuple
    along: tuple
    inward: tuple
    lo: float
    hi: float
    floor: float
    tall: float
    profiles: tuple

    def read(self, v):
        """(units along the face, units over its floor, units out of it into the room) of mesh points."""
        x, y = v[:, 0] - self.origin[0], -v[:, 2] - self.origin[1]
        return x * self.along[0] + y * self.along[1], v[:, 1] - self.floor, x * self.inward[0] + y * self.inward[1]

    def on(self, v):
        u, _h, off = self.read(v)
        return (np.abs(off) < ON_FACE) & (u > self.lo - ON_FACE) & (u < self.hi + ON_FACE)

    def moved(self, v, out):
        return v + out[:, None] * np.array([self.inward[0], 0.0, -self.inward[1]])


class Reveal(NamedTuple):
    """The reveals round a doorway (worked_doors.Doorway)."""
    door: object
    band: float

    def cuts(self):
        door = self.door
        lines = door.planes()

        def widest(k):
            a, b, c = lines[k]
            return lambda u, h: a * (u - door.at) + b * h + c

        out = []
        if not door.round:
            out += [(lambda u, h, at=at: h - at, self.near) for at in (door.spring - LINTEL, door.spring)]
        for i in range(len(lines)):
            for j in range(i + 1, len(lines)):
                one, other = widest(i), widest(j)
                out.append((lambda u, h, one=one, other=other: one(u, h) - other(u, h),
                            lambda u, h, one=one: np.abs(one(u, h) - door.out(u, h)) < 1e-6))
        out += [(lambda u, h, at=at: door.out(u, h) - at, self.near) for at, _deep in door.reveal[1:]]
        return out

    def near(self, u, h):
        return self.door.out(u, h) < self.door.reveal[-1][0] + 1e-6

    def depth(self, u, h):
        return np.where(self.near(u, h), -self.door.cut(u, h), 0.0)

    def throat(self, face, v):
        """(which points of the opening's sides and head stand in its near half behind the face, units they draw back with the reveal's edge)."""
        u, h, off = face.read(v)
        off = off + self.band
        side = self.door.rim(u, h)
        at = np.flatnonzero(side & (off > ON_FACE) & (off < self.band - ON_FACE))
        return at, -self.door.cut(u[at], h[at]) * off[at] / self.band


class Soffit(NamedTuple):
    """The underside of an opening's head: `door` in the frame of a face at the middle of its band, `band` deep either way."""
    door: object
    band: float

    def on(self, face, v):
        u, h, off = face.read(v)
        door = self.door
        under = door.top - dropped(door.head, door.half, u - door.at)
        return (np.abs(u - door.at) < door.half + ON_FACE) & (np.abs(off) < self.band + ON_FACE) & (np.abs(h - under) < ON_HEAD)

    def cut(self, mesh, face):
        """`mesh` cut along the head's own corners, every point of its underside on its line."""
        def down(v):
            return dropped(self.door.head, self.door.half, face.read(v)[0] - self.door.at)
        held = self.on(face, mesh.v)
        if not held.any():
            return
        mesh.v[held, 1] += down(mesh.v[held])
        for x, _down in outline(self.door.head, self.door.half)[:-1]:
            for side in {x, -x}:
                held = cut_where(mesh, held, face.read(mesh.v)[0] - self.door.at - side, lambda at: np.ones(len(at), bool))
        mesh.v[held, 1] -= down(mesh.v[held])


class Curved(NamedTuple):
    """A room's vault (`roofs`.height() of its place `room` among them) over the floor `floor`: the roof's triangles are cut along its own edges."""
    roofs: object
    room: int
    floor: float

    def lines(self):
        """[(value(x, y), kept(x, y))] the lines its barrels turn at and where they meet."""
        vault = self.roofs.vaults[self.room]
        if vault.ring:
            return []
        out = []
        halves = (vault.across, vault.deep)

        def share(axis, at):
            return 1.0 - np.abs(at[axis] - (vault.x, vault.y)[axis]) / halves[axis]

        for axis in (0, 1):
            if vault.spans[axis]:
                def lower(x, y, axis=axis):
                    return share(axis, (x, y)) <= share(1 - axis, (x, y)) + 1e-6 if vault.spans[1 - axis] else np.ones(len(x), bool)
                for part, _rise in CURVE[1:]:
                    for on in {(vault.x, vault.y)[axis] + side * halves[axis] * (1.0 - part) for side in (-1.0, 1.0)}:
                        out.append((lambda x, y, axis=axis, on=on: (x, y)[axis] - on, lower))
        if all(vault.spans):
            out += [(lambda x, y, side=side: (x - vault.x) / vault.across - side * (y - vault.y) / vault.deep, lambda x, _y: np.ones(len(x), bool))
                    for side in (-1.0, 1.0)]
        for reserve in self.roofs.reserves.get(self.room, ()):
            lo, hi = reserve.box[reserve.axis], reserve.box[reserve.axis + 2]
            for on in (lo - HEAD_BACK, lo, hi, hi + HEAD_BACK):
                out.append((lambda x, y, on=on, axis=reserve.axis: (x, y)[axis] - on, lambda x, y, box=reserve: box.over(x, y, vault.spring) > 0.0))
        return out

    def cut(self, mesh):
        vault = self.roofs.vaults[self.room]
        x, y = mesh.v[:, 0], -mesh.v[:, 2]
        held = (np.abs(x - vault.x) < vault.across + ON_FACE) & (np.abs(y - vault.y) < vault.deep + ON_FACE)
        near = np.flatnonzero(held)
        held[near] = np.abs(mesh.v[near, 1] - self.floor - self.roofs.height(self.room, x[near], y[near])) < ON_HEAD
        mesh.v[held, 1] -= self.roofs.height(self.room, x[held], y[held])
        for value, kept in self.lines():
            held = cut_where(mesh, held, value(mesh.v[:, 0], -mesh.v[:, 2]), lambda at, kept=kept: kept(at[:, 0], -at[:, 2]))
        mesh.v[held, 1] += self.roofs.height(self.room, mesh.v[held, 0], -mesh.v[held, 2])


def whole(u, _h):
    return np.ones(len(u), bool)


class Course(NamedTuple):
    """A profile that runs along a face from `lo` to `hi`: `rows` (height, how far out), the heights from the floor up or, `hung`, from `head` down."""
    lo: float
    hi: float
    rows: tuple
    head: float = 0.0
    hung: bool = False

    def height(self, h):
        return self.head - h if self.hung else h

    def spans(self):
        first, last = self.rows[0][0], self.rows[-1][0]
        return (self.lo, self.hi), (first, last)

    def near(self, u, h):
        (a, b), (low, high) = self.spans()
        at = self.height(h)
        return (u > a - 1e-6) & (u < b + 1e-6) & (at > low - 1e-6) & (at < high + 1e-6)

    def cuts(self):
        def along(u, h):
            return (u > self.lo - 1e-6) & (u < self.hi + 1e-6)
        ends = [(lambda u, h, at=at: u - at, whole) for at in (self.lo, self.hi)]
        up = [(lambda u, h, at=at: self.height(h) - at, along) for at, _out in (self.rows[1:] if self.hung else self.rows)]
        return ends + up + [(lambda u, h, at=at: u - at, self.near) for at in (self.lo + EDGE, self.hi - EDGE)]

    def depth(self, u, h):
        at = np.maximum(self.height(h), self.rows[0][0]) if not self.hung else self.height(h)
        rows = np.array(self.rows)
        out = np.interp(at, *rows.T, left=0.0 if self.hung else None, right=0.0)
        return out * np.clip(np.minimum(u - self.lo, self.hi - u) / EDGE, 0.0, 1.0)


class Mesh:
    """The parts of `names` as one welded mesh whose triangles can be cut and points moved, each part (or `follow`ing parts together) on its own."""

    def __init__(self, parts, names):
        self.names = [name for name in names if name in parts and len(parts[name][-1])]
        v = np.concatenate([parts[name][0] for name in self.names])
        first = np.cumsum([0] + [len(parts[name][0]) for name in self.names])
        _, pick, which = np.unique(np.round(v * WELD).astype(np.int64), axis=0, return_index=True, return_inverse=True)
        which = which.reshape(-1)
        self.v = v[pick]
        self.tri = np.concatenate([which[parts[name][-1] + at] for name, at in zip(self.names, first, strict=False)])
        self.part = np.concatenate([np.full(len(parts[name][-1]), k) for k, name in enumerate(self.names)])
        self.fresh = np.zeros(len(self.tri), bool)

    def split(self, some, lo, hi, split, value, held):
        """The triangles `some` cut at `value`'s zero on their edges `lo` to `hi` that `split` names; `held` with the points this makes."""
        if not split.any():
            return held
        keys = lo.astype(np.int64) * len(self.v) + hi
        uniq, which = np.unique(keys[split], return_inverse=True)
        a, b = uniq // len(self.v), uniq % len(self.v)
        t = value[a] / (value[a] - value[b])
        made = self.v[a] + t[:, None] * (self.v[b] - self.v[a])
        new = np.full(split.shape, -1, np.int64)
        new[split] = which.reshape(-1) + len(self.v)
        self.v = np.concatenate([self.v, made])
        out, part = [], []
        count = split.sum(axis=1)
        for n in (1, 2, 3):
            rows = np.flatnonzero(count == n)
            if not len(rows):
                continue
            turn = {1: lambda s: np.argmax(s, axis=1), 2: lambda s: (np.argmin(s, axis=1) + 1) % 3, 3: lambda s: np.zeros(len(s), int)}[n](split[rows])
            order = (turn[:, None] + np.arange(3)) % 3
            c = np.take_along_axis(self.tri[some[rows]], order, axis=1)
            m = np.take_along_axis(new[rows], order, axis=1)
            if n == 1:
                pieces = [(c[:, 0], m[:, 0], c[:, 2]), (m[:, 0], c[:, 1], c[:, 2])]
            elif n == 2:
                pieces = [(m[:, 0], c[:, 1], m[:, 1])]
                short = np.linalg.norm(self.v[c[:, 0]] - self.v[m[:, 1]], axis=1) <= np.linalg.norm(self.v[m[:, 0]] - self.v[c[:, 2]], axis=1)
                pieces += [(c[:, 0], m[:, 0], np.where(short, m[:, 1], c[:, 2])),
                           (np.where(short, c[:, 0], m[:, 0]), m[:, 1], c[:, 2])]
            else:
                pieces = [(c[:, 0], m[:, 0], m[:, 2]), (m[:, 0], c[:, 1], m[:, 1]), (m[:, 2], m[:, 1], c[:, 2]), (m[:, 0], m[:, 1], m[:, 2])]
            for piece in pieces:
                out.append(np.stack(piece, axis=1))
                part.append(self.part[some[rows]])
        left = np.ones(len(self.tri), bool)
        left[some[count > 0]] = False
        self.fresh = np.concatenate([self.fresh[left], np.ones(sum(len(p) for p in part), bool)])
        self.tri = np.concatenate([self.tri[left], *out])
        self.part = np.concatenate([self.part[left], *part])
        return np.concatenate([held, held[a] & held[b]])


class Pier(NamedTuple):
    """A bearing cut out of a wall's face round `at`: `rows` (height, whole width, how far out), its front corners clipped by CLIP, `grooves` (to either
    side, width, depth, from, to) sunk in its front."""
    at: float
    rows: tuple
    grooves: tuple = ()

    def wide(self, h):
        rows = np.array(self.rows)
        return np.interp(h, rows[:, 0], rows[:, 1] / 2.0)

    def near(self, u, h):
        return (np.abs(u - self.at) < self.wide(h) + EDGE + 1e-6) & (h < self.rows[-1][0] + SNAP)

    def cuts(self):
        across = [(lambda u, h, side=side, off=off: side * (u - self.at) - self.wide(h) - off, self.near)
                  for side in (-1.0, 1.0) for off in (-CLIP, 0.0, EDGE)]
        most = max(wide for _at, wide, _out in self.rows) / 2.0 + 2.0 * EDGE

        def round_it(u, _h):
            return np.abs(u - self.at) < most + 1e-6
        ends = [(lambda u, h, on=self.at + side * most: u - on, whole) for side in (-1.0, 1.0)]
        out = ends + [(lambda u, h, at=at: h - at, round_it) for at, _wide, _out in self.rows[1:-1]] + across
        for side, wide, _deep, low, high in self.grooves:
            def in_groove(u, h, side=side, wide=wide, low=low, high=high):
                return (np.abs(u - self.at - side) < wide / 2.0 + 1e-6) & (h > low - 1e-6) & (h < high + 1e-6)
            for off in (-wide / 2.0, EDGE - wide / 2.0, wide / 2.0 - EDGE, wide / 2.0):
                out.append((lambda u, h, on=self.at + side + off: u - on, in_groove))
            out += [(lambda u, h, on=on: h - on, in_groove) for on in (low, low + GROOVE_END, high - GROOVE_END, high)]
        return out

    def depth(self, u, h):
        rows = np.array(self.rows)
        out = np.interp(h, rows[:, 0], rows[:, 2])
        over = np.abs(u - self.at) - self.wide(h)
        out = np.where(over <= 0.0, out - np.maximum(over + CLIP, 0.0), (out - CLIP) * np.clip(1.0 - over / EDGE, 0.0, 1.0))
        for side, wide, deep, low, high in self.grooves:
            share = np.minimum((wide / 2.0 - np.abs(u - self.at - side)) / EDGE, np.minimum(h - low, high - h) / GROOVE_END)
            out = out - deep * np.clip(share, 0.0, 1.0)
        return np.where(self.near(u, h), out, 0.0)


class Rib(NamedTuple):
    """A band of the roof `half` to either side of the line `at` on plan axis `axis` that hangs `deep` under it, inside the plan box `box`."""
    axis: int
    at: float
    half: float
    deep: float
    box: tuple

    def within(self, v):
        x, y = v[:, 0], -v[:, 2]
        x0, y0, x1, y1 = self.box
        return (x > x0 - ON_FACE) & (x < x1 + ON_FACE) & (y > y0 - ON_FACE) & (y < y1 + ON_FACE)

    def off(self, v):
        return (v[:, 0] if self.axis == 0 else -v[:, 2]) - self.at

    def hangs(self, v):
        return self.deep * np.clip((self.half + EDGE - np.abs(self.off(v))) / EDGE, 0.0, 1.0) * self.within(v)


def cut_face(mesh, face):
    """`mesh` cut along every line the face's profiles turn at."""
    held = face.on(mesh.v)
    for profile in face.profiles:
        for value, kept in profile.cuts():
            u, h, _off = face.read(mesh.v)
            held = cut_where(mesh, held, value(u, h), lambda at, kept=kept: kept(*face.read(at)[:2]))


def cut_rib(mesh, rib):
    roof = np.isin(mesh.part, [k for k, name in enumerate(mesh.names) if name in ROOF])
    held = rib.within(mesh.v) & np.isin(np.arange(len(mesh.v)), mesh.tri[roof])
    for off in (-rib.half - EDGE, -rib.half, rib.half, rib.half + EDGE):
        held = cut_where(mesh, held, rib.off(mesh.v) - off, lambda at: np.ones(len(at), bool))


def cut_where(mesh, held, values, kept):
    """`mesh` with every edge cut whose ends, both `held` [bool a point], stand on either side of zero in `values`, where `kept`(the points) says so."""
    tri = mesh.tri
    some = np.flatnonzero(held[tri].sum(axis=1) >= 2)
    values = np.where(np.abs(values) < SNAP, 0.0, values)
    e = np.stack([tri[some], np.roll(tri[some], -1, axis=1)], axis=2)
    lo, hi = e.min(axis=2), e.max(axis=2)
    split = held[lo] & held[hi] & (values[lo] * values[hi] < 0.0)
    rows, cols = np.nonzero(split)
    if not len(rows):
        return held
    a, b = lo[rows, cols], hi[rows, cols]
    t = values[a] / (values[a] - values[b])
    split[rows, cols] = kept(mesh.v[a] + t[:, None] * (mesh.v[b] - mesh.v[a]))
    return mesh.split(some, lo, hi, split, values, held)


def moved(mesh, faces, ribs):
    """The mesh's points as the walls, the floor and the ceiling have them: the profiles' depth out of each face. The floor and the ceiling follow a
    wall back into the stone, never out of it, and the ceiling hangs in its ribs."""
    wall, held = mesh.v.copy(), mesh.v.copy()
    for face in faces:
        on = np.flatnonzero(face.on(mesh.v))
        u, h, _off = face.read(mesh.v[on])
        out = np.zeros(len(on))
        for profile in face.profiles:
            out += profile.depth(u, h)
        wall[on] = face.moved(wall[on], out)
        held[on] = face.moved(held[on], np.minimum(out, 0.0))
        for profile in face.profiles:
            if isinstance(profile, Reveal):
                at, back = profile.throat(face, mesh.v)
                wall[at], held[at] = face.moved(wall[at], back), face.moved(held[at], back)
    hung = held.copy()
    for rib in ribs:
        hung[:, 1] -= rib.hangs(mesh.v)
    return wall, held, hung


def dressed(parts, faces, ribs=(), heads=(), vaults=(), free=None):
    """`parts` {name: (points, normals, triangles)} with the profiles of `faces` cut into their walls, `ribs` hung under their roofs and the
    openings' `heads` [(Soffit, Face)] and the `vaults` [Curved] on their own lines. `free`(plan points):
    where a point that only lies in a plane may go (thinning.Thinned)."""
    mesh = Mesh(parts, MOVED)
    for vault in vaults:
        vault.cut(mesh)
    for soffit, face in heads:
        soffit.cut(mesh, face)
    for face in faces:
        joints = [profile for profile in face.profiles if isinstance(profile, brickwork.Joints)]
        for profile in joints:
            profile.settle(mesh, face)
        cut_face(mesh, face)
        for profile in joints:
            profile.lay(mesh, face, [k for k, name in enumerate(mesh.names) if name in WALLS])
    for rib in ribs:
        cut_rib(mesh, rib)
    images = moved(mesh, faces, ribs)
    of = np.array([{"floor": 1, "ceiling": 2, "dark": 2}.get(name, 0) for name in mesh.names])
    corners, part = [], []
    strips = seams(mesh, images, of)
    for k, name in enumerate(mesh.names):
        corners.append(images[of[k]][mesh.tri[mesh.part == k]])
        if name in WALLS:
            corners[-1] = np.concatenate([corners[-1], strips[WALLS.index(name)]])
        part.append(np.full(len(corners[-1]), k))
    v, tri, part = one_mesh(np.concatenate(corners), np.concatenate(part))
    if free is not None:
        loose = free(v[:, 0], -v[:, 2])
        loose[np.setdiff1d(np.arange(len(v)), tri[np.isin(part, [k for k, name in enumerate(mesh.names) if name in (*WALLS, *ROOF)])])] = False
        tri, part = Thinned(v, tri, part, loose).run()
    return parts | {name: lit(v, tri[part == k]) for k, name in enumerate(mesh.names)}


def seams(mesh, images, of):
    """([triangles' corners] low, high): the faces that join a wall's edge to the floor's or the ceiling's where a profile moved it off theirs."""
    count = len(mesh.v)
    edge = np.stack([mesh.tri, np.roll(mesh.tri, -1, axis=1)], axis=2).reshape(-1, 2)
    group = np.repeat(of[mesh.part], 3)
    key = edge[:, 0].astype(np.int64) * count + edge[:, 1]
    back = edge[:, 1].astype(np.int64) * count + edge[:, 0]
    found = []
    for other in (1, 2):
        theirs = back[group == other]
        a, b = edge[(group == 0) & np.isin(key, theirs)].T
        apart = np.linalg.norm(images[0][[a, b]] - images[other][[a, b]], axis=2).max(axis=0) > 1e-6
        a, b = a[apart], b[apart]
        wa, wb, oa, ob = images[0][a], images[0][b], images[other][a], images[other][b]
        faces = np.concatenate([np.stack([wb, wa, oa], axis=1), np.stack([wb, oa, ob], axis=1)])
        size = np.linalg.norm(np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0]), axis=1)
        found.append(faces[size > 1e-9])
    return found


def one_mesh(corners, part):
    """(points, triangles, their parts) of triangles' corners, one point a place."""
    points = corners.reshape(-1, 3)
    _, pick, tri = np.unique(np.round(points * WELD).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    tri = tri.reshape(-1, 3)
    kept = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])
    return points[pick], tri[kept], part[kept]


def lit(v, tri):
    """(points, normals, triangles) of a part's own triangles, each point lit by its faces."""
    used, tri = np.unique(tri, return_inverse=True)
    v, tri = v[used], tri.reshape(-1, 3)
    face = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
    n = np.zeros(v.shape)
    for k in range(3):
        np.add.at(n, tri[:, k], face)
    return v, n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None], tri
