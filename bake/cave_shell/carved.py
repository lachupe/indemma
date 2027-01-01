"""Natural rock carved as a volume: how deep each point lies in the rock or in the hollow (a grid over the storey), moved by the form of water-worn
and broken stone, its surface taken, thinned (bake/shared/thin_mesh.c) and laid in the place of the plain walls and roof."""
from __future__ import annotations

import ctypes
import time
import os

import numpy as np

from bake.cave_shell import field as fields, mesh, worn
from bake.cave_shell.distinct import distinct
from bake.shared import native

ROCK = ("walls", "walls_high", "ceiling", "dark")
TOP = ("rim", "cap", "bed", "hill")
HOLLOW_FULL, HOLLOW_PAST, ROOF_OVER = 2.0, 4.0, 1.5     # units round a lower hollow within which the rock over it is lifted, and how far over its roof
COARSE = 0.6
TIMES = 3
FINE = COARSE / TIMES
SIDE = 16                # coarse cells a side of a block
ROUND = 5                # coarse cells round it
UNDER = 1.5              # units the rock goes on under the ground
OVER = 7.0
REACH = 6.5
BORE = 7.0
ERROR = 0.05
LONGEST = 3.0
TONE_COST = 0.04
LEAST_PART = 80.0
TOP_STEP, TOP_PAST, TOP_LAP = 0.3, 7.0, 0.05
GONE, KEPT = 0.12, 0.02     # shares of the form over which a plain wall gives way to the carved rock, and over which that is laid
CALM = 0.35
WITHIN = 1.2              # units inside a hollow from which its rooms say how its rock is carved
TIGHT = 0.1
BROAD = 3.5               # units of a hollow's depth over 1.2 from which the rock is carved whole
LOST_FROM = 2.5           # units under the highest roof near by over which the rock of a roof the words call unseen is lost in darkness
DARKEST = 0.3
SKIRT = 0.7               # units back into the rock of the strip along a seam's edges
FOLLOWED = 20
SHADES = ((0.5, 0.62), (1.2, 0.62), (2.6, 0.62))


def shift(a, ax, n, fill):
    out = np.full_like(a, fill)
    to, of = [slice(None)] * a.ndim, [slice(None)] * a.ndim
    to[ax], of[ax] = (slice(None, -n), slice(n, None)) if n > 0 else (slice(-n, None), slice(None, n))
    out[tuple(to)] = a[tuple(of)]
    return out


def most(a, reach):
    """The largest value within `reach` units, in a box."""
    for ax in range(a.ndim):
        wide = a
        for n in range(1, int(round(reach / COARSE)) + 1):
            wide = np.maximum(wide, np.maximum(shift(a, ax, n, -np.inf), shift(a, ax, -n, -np.inf)))
        a = wide
    return a


def soft(a, times):
    for _ in range(times):
        for ax in range(a.ndim):
            pad = [(0, 0)] * a.ndim
            pad[ax] = (1, 1)
            wide = np.pad(a, pad, mode="edge")
            a = 0.5 * a + 0.25 * (np.take(wide, range(2, wide.shape[ax]), ax) + np.take(wide, range(wide.shape[ax] - 2), ax))
    return a


def followed(a, hollow, known):
    """`a` where `known`, the nearest of it through the `hollow` elsewhere in it, and in the rock that of the hollow it stands round."""
    value, known = np.where(known, a, 0.0), known.copy()
    for where in (hollow, True):
        for _ in range(FOLLOWED):
            told, sums = known.astype(np.float32), np.where(known, value, 0.0).astype(np.float32)
            for ax in range(a.ndim):
                told, sums = (b + shift(b, ax, 1, 0.0) + shift(b, ax, -1, 0.0) for b in (told, sums))
            new = ~known & (told > 0) & where
            if not new.any():
                break
            value[new] = sums[new] / told[new]
            known |= new
    return soft(value, 1)


def sampled(v, tri, apart):
    """Points over triangles, no farther than about `apart`."""
    a, b, c = (v[tri[:, k]] for k in range(3))
    size = np.maximum(np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1))
    out = []
    steps = np.clip(np.ceil(size / apart), 1, 12).astype(int)
    for n in np.unique(steps):
        at = steps == n
        for i in range(n + 1):
            for j in range(n + 1 - i):
                out.append(a[at] + (b - a)[at] * (i / n) + (c - a)[at] * (j / n))
    return np.concatenate(out) if out else np.zeros((0, 3))


class Volume:
    """The plain hollow of a storey as depths on a coarse grid (x, y, height), and how much of the form each place takes."""

    def __init__(self, f, parts):
        self.f = f
        self.level = f.storey * mesh.LEVEL
        rock = np.concatenate([sampled(parts[n][0], np.asarray(parts[n][2]).reshape(-1, 3), COARSE * 0.7) for n in ROCK if n in parts and len(parts[n][2])])
        rock = np.stack([rock[:, 0], -rock[:, 2], rock[:, 1]], axis=1)
        low = np.floor((rock.min(axis=0) - [OVER, OVER, UNDER + 1.0]) / COARSE)
        high = np.ceil((rock.max(axis=0) + OVER) / COARSE)
        self.low = low.astype(int)
        self.shape = (high - low).astype(int) + 1
        self.x, self.y, self.z = (((self.low[k] + np.arange(self.shape[k])) * COARSE) for k in range(3))
        X, Y = np.meshgrid(self.x, self.y, indexing="ij")
        flat = X.ravel(), Y.ravel()
        F = f(*flat)
        floor, base = mesh.heights(f, *flat)
        self.limit = mesh.roof_limit(f, *flat).reshape(X.shape)
        plain = np.minimum(mesh.plain_roof(f, *flat, F, base, mesh.seed_of(f)), self.limit.ravel())
        self.F, self.floor, self.roof = (np.nan_to_num(np.asarray(a, float).reshape(X.shape), posinf=99.0, neginf=-99.0) for a in (F, floor, plain))
        own = worn.as_tiles(f, *flat, lambda g: worn.room_share(g, *flat)).reshape(X.shape)
        told = worn.told_at(f, *flat).reshape(X.shape)
        self.lost = most(np.where(self.F < 0.0, self.roof, -99.0), 6.0) - LOST_FROM
        calm = worn.calm_at(f, *flat).reshape(X.shape)
        up = self.z[None, None, :] - self.roof[:, :, None]
        side = np.broadcast_to(self.F[:, :, None], up.shape)
        phi = np.where((up > 0) & (side > 0), np.hypot(np.maximum(up, 0), np.maximum(side, 0)), np.maximum(up, side))
        self.share = (followed(np.broadcast_to(own[:, :, None], phi.shape), phi < 0.0, told[:, :, None] & (phi < -WITHIN) & (self.z[None, None] > self.floor[:, :, None])) * calm[:, :, None]).astype("f4")
        edge_share = 1.0 - np.clip((self.share - CALM) / 0.3, 0.0, 1.0)
        self.phi = (phi + (self.fitted(phi, rock) - phi) * edge_share).astype("f4")
        self.phi = distance(self.phi)
        round_ = soft(self.phi, 2)
        self.phi = (self.phi + (round_ - self.phi) * (1.0 - edge_share)).astype("f4")
        inside = np.maximum(-self.phi, 0.0)
        self.scale = self.scaled(inside).astype("f4")
        edge = np.asarray(mesh.EDGE_OUT - mesh.rock_edge(f, *flat)).reshape(X.shape)
        self.top = np.nan_to_num(top_at(f, *flat).reshape(X.shape), posinf=99.0, neginf=-99.0)
        self.edge = edge
        low = self.z[None, None, :] < self.top[:, :, None] + 1.0
        thick = np.where(low, np.minimum(self.phi, edge[:, :, None]), self.phi).clip(0.0)
        self.thick = most(thick, 2.4).astype("f4")

    def fitted(self, phi, rock):
        """`phi` with the plain surface where the plain mesh stands."""
        off = self.read(phi, rock)
        at = np.rint(rock / COARSE).astype(int) - self.low
        key = np.ravel_multi_index(at.T, self.shape)
        size = int(np.prod(self.shape))
        told = np.bincount(key, minlength=size).astype(float)
        sums = np.bincount(key, weights=np.clip(off, -2.5, 2.5), minlength=size)
        told, sums = told.reshape(self.shape), sums.reshape(self.shape)
        known = told > 0
        value = np.where(known, sums / np.maximum(told, 1), 0.0)
        weight = known.astype(float)
        for _ in range(8):
            w, s = weight.copy(), value * weight
            for ax in range(3):
                for n in (1, -1):
                    w += shift(weight, ax, n, 0.0)
                    s += shift(value * weight, ax, n, 0.0)
            new = (weight == 0) & (w > 0)
            value = np.where(new, s / np.maximum(w, 1e-9), value)
            weight = np.where(new, 1.0, weight)
        return phi - soft(value * weight, 1)

    def scaled(self, inside):
        openness = most(inside, 4.0)
        narrow = (inside > 0) & (most(inside, 2.4) < 1.75) & (self.z[None, None] > self.floor[:, :, None])
        fade = np.clip(soft(1.0 - np.clip(most(narrow.astype(float), 3.0), 0, 1), 10), 0, 1)
        scale = np.clip(soft(np.clip((openness - 1.2) / BROAD, 0, 1), 6), 0, 1) * fade ** 1.5
        return np.maximum(scale, TIGHT) * np.clip((self.share - CALM) / (1.0 - CALM), 0.0, 1.0)

    def read(self, field, at):
        """`field` between the grid's points, at points (n, 3)."""
        g = at / COARSE - self.low
        g = np.clip(g, 0, self.shape - 1.001)
        i = g.astype(int)
        u = g - i
        out = np.zeros(len(at))
        for c in np.ndindex(2, 2, 2):
            out += np.prod(np.where(np.array(c) == 1, u, 1 - u), axis=1) * field[i[:, 0] + c[0], i[:, 1] + c[1], i[:, 2] + c[2]]
        return out

    def read_plan(self, field, at):
        g = np.clip(at[:, :2] / COARSE - self.low[:2], 0, self.shape[:2] - 1.001)
        i = g.astype(int)
        u, w = (g - i).T
        return ((field[i[:, 0], i[:, 1]] * (1 - u) + field[i[:, 0] + 1, i[:, 1]] * u) * (1 - w)
                + (field[i[:, 0], i[:, 1] + 1] * (1 - u) + field[i[:, 0] + 1, i[:, 1] + 1] * u) * w)

    def depth(self, at):
        """(how deep points lie in the carved rock, how wet it is) before the dripstones."""
        return carve_depth(at + [0, 0, self.level], self.read(self.phi, at), self.read(self.scale, at), self.read(self.thick, at))


def kernel():
    lib = native.library("carved_rock")
    if lib is None:
        raise RuntimeError("the carved rock needs a C compiler: %s" % native.kernel_status("carved_rock")["why"])
    p, i64, f64 = ctypes.c_void_p, ctypes.c_int64, ctypes.c_double
    lib.thin_mesh.argtypes = [i64, p, p, p, i64, p, f64, i64, f64, f64]
    lib.thin_mesh.restype = i64
    lib.carved_form.argtypes = [i64, p, p, p, p, p, p]
    lib.carved_form.restype = None
    lib.carved_noise.argtypes = [i64, p, i64, p]
    lib.carved_noise.restype = None
    lib.true_distance.argtypes = [i64, i64, i64, p]
    lib.true_distance.restype = i64
    lib.seen_from.argtypes = [i64, p, p, i64, f64, p, p, p]
    lib.seen_from.restype = i64
    return lib


WAYS_SEEN = tuple((np.cross(ahead, up), np.array(up), np.array(ahead)) for ahead, up in (
    ((1.0, 0, 0), (0, 1.0, 0)), ((-1.0, 0, 0), (0, 1.0, 0)), ((0, 0, 1.0), (0, 1.0, 0)), ((0, 0, -1.0), (0, 1.0, 0)), ((0, 1.0, 0), (1.0, 0, 0)), ((0, -1.0, 0), (1.0, 0, 0))))
RAYS = 128
BEHIND = 2.0              # units ahead past a triangle's back within which rock still stops the eye


def open_rays(parts, eye):
    """(six square views of RAYS x RAYS) of an eye at a shell point: whether a ray meets a triangle's back before any front, or nothing."""
    names = [n for n in mesh.HOLLOW if n in parts and len(parts[n][2])]
    at = np.cumsum([0] + [len(parts[n][0]) for n in names])
    v = np.concatenate([parts[n][0] for n in names]) - eye
    tri = np.ascontiguousarray(np.concatenate([np.asarray(parts[n][2]).reshape(-1, 3) + k for n, k in zip(names, at, strict=False)]), np.int64)
    out = np.zeros((6, RAYS, RAYS), "u1")
    front, back = (np.zeros((RAYS, RAYS), "f4") for _ in range(2))
    for k, axes in enumerate(WAYS_SEEN):
        p = np.ascontiguousarray(v @ np.stack(axes, axis=1), float)
        kernel().seen_from(len(tri), native.ptr(p), native.ptr(tri), RAYS, BEHIND, native.ptr(front), native.ptr(back), native.ptr(out[k]))
    return out


def leaks(f, plain, parts):
    """[(room, rays)]: how many rays from an eye in the middle of each carved room pass through the carved hollow where the plain one stopped them."""
    found = []
    for r in f.members:
        x, y = (np.array([c]) for c in r.centre)
        if worn.shares_at(f, x, y)[0] <= 0.0:
            continue
        eye = np.array([x[0], mesh.heights(f, x, y)[0][0] + 1.7, -y[0]])
        passed = (open_rays(parts, eye) > 0) & (open_rays(plain, eye) == 0)
        if passed.any():
            found.append((r.id, int(passed.sum())))
    return found


def distance(phi):
    """`phi`, under 0 in the hollow, as the true distance to its surface in units."""
    phi = np.ascontiguousarray(phi, np.float32).copy()
    if not kernel().true_distance(*phi.shape, native.ptr(phi)):
        raise MemoryError("the depths of the carved rock do not fit")
    return phi * np.float32(COARSE)


def carve_depth(p, phi, scale, thick):
    """(how deep points (x, y, height) lie in the carved rock, how wet it is)."""
    p = np.ascontiguousarray(p, float)
    phi, scale, thick = (np.ascontiguousarray(a, np.float32) for a in (phi, scale, thick))
    out, wet = np.empty(len(p), np.float32), np.empty(len(p), np.float32)
    kernel().carved_form(len(p), *(native.ptr(a) for a in (p, phi, scale, thick, out, wet)))
    return out, wet


def noise(p, seed):
    p, out = np.ascontiguousarray(p, float), np.empty(len(p))
    kernel().carved_noise(len(p), native.ptr(p), seed, native.ptr(out))
    return out


class Block:
    """The carved depths of one block on the fine grid."""

    def __init__(self, vol, i, j, drips):
        lo = np.array([i * SIDE - ROUND, j * SIDE - ROUND, vol.low[2]])
        hi = np.array([(i + 1) * SIDE + ROUND, (j + 1) * SIDE + ROUND, vol.low[2] + vol.shape[2] - 1])
        lo, hi = np.maximum(lo, vol.low), np.minimum(hi, vol.low + vol.shape - 1)
        self.first, self.i, self.j = lo * TIMES, i, j
        self.size = tuple((hi - lo) * TIMES + 1)
        cut = tuple(slice(a - b, c - b + 1) for a, b, c in zip(lo, vol.low, hi, strict=True))
        phi, scale, thick = (finer(a[cut]) for a in (vol.phi, vol.scale, vol.thick))
        self.scale = scale
        at = np.nonzero((phi > -REACH) & (phi < np.minimum(5.0, 0.45 * thick) + 0.5) & (scale > 0.0))
        self.any = True
        self.depth, self.wet = phi, np.zeros(phi.shape, "f4")
        for k in range(0, len(at[0]), 400000):
            some = tuple(a[k:k + 400000] for a in at)
            p = (np.stack(some, axis=1) + self.first) * FINE
            self.depth[some], self.wet[some] = carve_depth(p + [0, 0, vol.level], phi[some], scale[some], thick[some])
        for drip in drips:
            self.hang(*drip)

    def hang(self, at, long, wide, way):
        low = np.array([at[0] - 3 * wide - 0.6, at[1] - 3 * wide - 0.6, at[2] - long - 0.5 if way < 0 else at[2] - 1.0])
        high = np.array([at[0] + 3 * wide + 0.6, at[1] + 3 * wide + 0.6, at[2] + 1.0 if way < 0 else at[2] + long + 0.5])
        a = np.maximum(np.ceil(low / FINE).astype(int) - self.first, 0)
        b = np.minimum(np.floor(high / FINE).astype(int) - self.first + 1, self.size)
        if (b <= a).any():
            return
        X, Y, Z = np.meshgrid(*((np.arange(a[k], b[k]) + self.first[k]) * FINE for k in range(3)), indexing="ij")
        t = (Z - at[2]) * way / long
        bend = 0.1 * np.sin(t * 3 + at[0])
        rad = np.hypot(X - at[0] - bend, Y - at[1] - bend * 0.5)
        tt = np.clip(t, 0, 1)
        cone = (rad - wide * (1 - tt) ** (0.75 if way < 0 else 0.45) * (1 + 0.1 * np.sin(t * long * 7 + at[1]))) * 0.96
        cone = np.maximum(cone, (t - 1) * long)
        cone = np.where(t < 0, np.maximum(rad - wide * 1.4, 0) - t * long * 0.3 - 0.05, cone)
        box = tuple(slice(p, q) for p, q in zip(a, b, strict=True))
        was, g = self.depth[box], 0.3
        m = np.clip(0.5 + 0.5 * (-cone - was) / g, 0, 1)
        self.depth[box] = was * (1 - m) - cone * m + g * m * (1 - m)
        self.wet[box] = np.where(cone < 0.15, 1.0, self.wet[box])

    def read(self, field, at):
        g = np.clip(at / FINE - self.first, 0, np.array(self.size) - 1.001)
        i = g.astype(int)
        u = g - i
        out = np.zeros(len(at))
        for c in np.ndindex(2, 2, 2):
            out += np.prod(np.where(np.array(c) == 1, u, 1 - u), axis=1) * field[i[:, 0] + c[0], i[:, 1] + c[1], i[:, 2] + c[2]]
        return out

    def surface(self):
        """(points, the cell each is of, normals, shade, scale, triangles) of the cells this block owns."""
        F = self.depth
        solid = F > 0
        count = np.zeros(tuple(n - 1 for n in F.shape), "u1")
        corner = [np.array(c) for c in np.ndindex(2, 2, 2)]
        for c in corner:
            count += solid[tuple(slice(c[k], F.shape[k] - 1 + c[k]) for k in range(3))]
        cell = np.stack(np.nonzero((count > 0) & (count < 8)), axis=1)
        number = np.full(count.shape, -1, np.int64)
        number[tuple(cell.T)] = np.arange(len(cell))
        total, parts = np.zeros((len(cell), 3)), np.zeros(len(cell))
        for a in range(8):
            for b in range(a + 1, 8):
                if np.abs(corner[a] - corner[b]).sum() != 1:
                    continue
                fa, fb = (F[tuple((cell + corner[k]).T)] for k in (a, b))
                cross = (fa > 0) != (fb > 0)
                t = np.where(cross, fa / np.where(cross, fa - fb, 1), 0)
                total += np.where(cross[:, None], corner[a] + (corner[b] - corner[a]) * t[:, None], 0)
                parts += cross
        v = (cell + total / parts[:, None] + self.first) * FINE
        tris = []
        unit = np.eye(3, dtype=int)
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            a, b = ([slice(None, -1)] * 3 for _ in range(2))
            b[ax] = slice(1, None)
            sa = solid[tuple(a)]
            e = np.stack(np.nonzero(sa != solid[tuple(b)]), axis=1)
            own = (np.floor_divide(e[:, :2] + self.first[:2], SIDE * TIMES) == [self.i, self.j]).all(axis=1)
            e = e[own & (e[:, u] > 0) & (e[:, w] > 0)]
            q = np.stack([number[tuple((e - unit[u] * m - unit[w] * n).T)] for m, n in ((1, 1), (0, 1), (0, 0), (1, 0))], axis=1)
            q = np.where(sa[tuple(e.T)][:, None], q[:, ::-1], q)
            q = q[(q >= 0).all(axis=1)]
            tris += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
        tri = np.concatenate(tris)
        used, tri = np.unique(tri, return_inverse=True)
        v, cell = v[used], cell[used] + self.first
        n = np.stack([self.read(F, v - o) - self.read(F, v + o) for o in np.eye(3) * FINE], axis=1)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        shade = np.ones(len(v))
        for r, share in SHADES:
            shade *= np.clip(-self.read(F, v + n * r) / r, 0, 1) * share + 1 - share
        return v, cell, n, shade, self.read(self.scale, v), tri.reshape(-1, 3)


def finer(a):
    for ax in range(3):
        q = np.arange((a.shape[ax] - 1) * TIMES + 1)
        i = np.minimum(q // TIMES, a.shape[ax] - 2)
        t = (q / TIMES - i).astype("f4").reshape([-1 if k == ax else 1 for k in range(3)])
        a = np.take(a, i, ax) * (1 - t) + np.take(a, i + 1, ax) * t
    return a.astype("f4")


def dripstones(vol):
    """[(foot or root, length, width, -1 hanging or 1 standing)] of a storey, each told by its own spot alone."""
    cell = 0.4
    low, size = np.floor(vol.low[:2] * COARSE / cell).astype(int), np.ceil(vol.shape[:2] * COARSE / cell).astype(int)
    I, J = (a.ravel() for a in np.meshgrid(np.arange(size[0]) + low[0], np.arange(size[1]) + low[1], indexing="ij"))
    told = [worn.hashed(np.stack([I, J, np.full(len(I), vol.f.storey)], axis=1), s) / 16777215.0 for s in range(71, 77)]
    x, y = (I + told[0]) * cell, (J + told[1]) * cell
    near = told[2] < 0.064
    x, y, told = x[near], y[near], [t[near] for t in told]
    share = vol.read_plan(vol.scale.max(axis=2), np.stack([x, y], axis=1))
    some = np.flatnonzero(share > 0.6)
    z = np.arange(vol.z[0], vol.z[-1], FINE)
    made = []
    for k in some:
        at = np.stack([np.full(len(z), x[k]), np.full(len(z), y[k]), z], axis=1)
        d = vol.depth(at)[0]
        ground = float(vol.read_plan(vol.floor, at[:1])[0])
        for b in np.flatnonzero((d[:-1] < 0) & (d[1:] > 0) & (z[:-1] > ground)):
            p = at[b]
            cl = float(noise((p + [0, 0, vol.level])[None] / [6.0, 6.0, 9.0] + 77.0, 77)[0])
            if told[2][k] >= 0.064 * np.clip(cl * 3.2 - 0.35, 0, 1) ** 1.5 or float(vol.read(vol.scale, p[None])[0]) < 0.6:
                continue
            run = d[:b + 1][::-1] >= 0
            foot = max(z[b - int(np.argmax(run))] if run.any() else -np.inf, ground)
            gap = p[2] - foot
            if gap < 2.5:
                continue
            long = min(0.5 - 0.9 * np.log(max(told[3][k] * told[4][k], 1e-6)), gap * 0.5, 6.0)
            wide = 0.16 + 0.115 * long * (0.7 + 0.6 * told[5][k])
            made.append((p, long, wide, -1))
            if foot <= ground + 1e-6 and long > 0.7 and told[4][k] < 0.55 and float(vol.depth(np.array([[x[k], y[k], ground + 1.0]]))[0][0]) > -3.0:
                made.append((np.array([x[k], y[k], ground - 0.25]), min(long * (0.5 + 0.6 * told[3][k]), 2.4) + 0.25, wide * 1.5, 1))
    return made


def thinned(v, tone, held, tri, longest=LONGEST):
    v, tone, held, tri = np.ascontiguousarray(v, float), np.ascontiguousarray(tone, float), np.ascontiguousarray(held, np.uint8), np.ascontiguousarray(tri, np.int32).copy()
    error = float(os.environ.get("CARVED_ERROR", ERROR))
    if kernel().thin_mesh(len(v), native.ptr(v), native.ptr(tone), native.ptr(held), len(tri), native.ptr(tri), error ** 2, 0, TONE_COST, longest) < 0:
        raise MemoryError("the carved rock could not be thinned")
    return tri[tri[:, 0] >= 0].astype(np.int64)


def borders(n, tri):
    """Which of `n` points lie on an edge that is not one of just two triangles."""
    edges, _first, _back, count = distinct(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1))
    held = np.zeros(n, bool)
    held[edges[count != 2]] = True
    return held


def pieces(n, tri):
    """The number of the joined piece each point is of."""
    label = np.arange(n)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]]])
    while True:
        low = label.copy()
        np.minimum.at(low, e[:, 0], label[e[:, 1]])
        np.minimum.at(low, e[:, 1], label[e[:, 0]])
        while True:
            jump = low[low]
            if (jump == low).all():
                break
            low = jump
        if (low == label).all():
            return label
        label = low


def split_at(v, rows, tri, d):
    """The triangles cut where `d` goes through 0: (points, [their rows], triangles below, triangles above)."""
    side = d[tri] > 0
    mixed = side.any(axis=1) & ~side.all(axis=1)
    below, above = [tri[~side.any(axis=1)]], [tri[side.all(axis=1)]]
    cut, s = tri[mixed], side[mixed]
    lone = np.where(s.sum(axis=1) == 1, np.argmax(s, axis=1), np.argmax(~s, axis=1))
    up = s.sum(axis=1) == 1
    r = np.arange(len(cut))
    a, b, c = cut[r, lone], cut[r, (lone + 1) % 3], cut[r, (lone + 2) % 3]
    edges = np.sort(np.concatenate([np.stack([a, b], axis=1), np.stack([a, c], axis=1)]), axis=1)
    if len(edges):
        uniq, back = np.unique(edges, axis=0, return_inverse=True)
        back = back.reshape(-1)
        t = (d[uniq[:, 0]] / (d[uniq[:, 0]] - d[uniq[:, 1]]))[:, None]
        new = len(v) + back
        v = np.concatenate([v, v[uniq[:, 0]] * (1 - t) + v[uniq[:, 1]] * t])
        rows = [np.concatenate([row, row[uniq[:, 0]] * (1 - (t if row.ndim > 1 else t[:, 0])) + row[uniq[:, 1]] * (t if row.ndim > 1 else t[:, 0])]) for row in rows]
        p, q = new[:len(cut)], new[len(cut):]
        one = np.stack([a, p, q], axis=1)
        two = np.concatenate([np.stack([p, b, c], axis=1), np.stack([p, c, q], axis=1)])
        above += [one[up], two[np.tile(~up, 2)]]
        below += [one[~up], two[np.tile(up, 2)]]
    return v, rows, np.concatenate(below), np.concatenate(above)


def roof_round(f, x, y):
    """The highest plain roof of the storey's hollow within HOLLOW_PAST of plan points; -inf off it."""
    near = np.flatnonzero(f(x, y) < HOLLOW_PAST)
    out = np.full(len(x), -np.inf)
    if not len(near):
        return out
    spots = [(0.0, 0.0)] + [(r * np.cos(a), r * np.sin(a)) for r in (HOLLOW_FULL, HOLLOW_PAST) for a in np.arange(8) * np.pi / 4]
    px, py = (np.concatenate([a[near] + s[k] for s in spots]) for k, a in enumerate((x, y)))
    F = f(px, py)
    base = mesh.heights(f, px, py)[1]
    roof = np.minimum(mesh.plain_roof(f, px, py, F, base, mesh.seed_of(f)), mesh.roof_limit(f, px, py))
    out[near] = np.where(F < 0.5, roof, -np.inf).reshape(len(spots), -1).max(axis=0)
    return out


def over_hollows(f, parts):
    """The rock's top, rim and bed of a storey lifted over the roof of each carved hollow under it that rises into that rock: where the rock
    rolls down at its edge it hung into the cavern below as boards and boxes."""
    for low in (s for s in f.place.storeys() if f.storey - 3 < s < f.storey):
        under = fields.StoreyField(f.place, low)
        if not worn.on(under):
            continue
        for name in TOP:
            v, n, t = parts.get(name, (np.zeros((0, 3)),) * 3)
            if not len(v):
                continue
            x, y = v[:, 0], -v[:, 2]
            roof = worn.plain(under, lambda x=x, y=y: roof_round(under, x, y)) + (low - f.storey) * mesh.LEVEL + ROOF_OVER
            lift = np.maximum(roof - v[:, 1], 0.0)
            if not (lift > 0.0).any():
                continue
            v = v + lift[:, None] * [0.0, 1.0, 0.0]
            t = np.asarray(t).reshape(-1, 3)
            parts = {**parts, name: (v, mesh.normals(v, t), t)}
    return parts


def carve(f, parts):
    return over_hollows(f, carved(f, parts))


def carved(f, parts):
    if not worn.on(f) or not any(len(parts[n][2]) for n in ROCK if n in parts):
        return parts
    clock = time.time()
    say = lambda *a: print("carved", f.place.frame, f.storey, *a, "%.1f s" % (time.time() - clock), flush=True) if os.environ.get("CARVED_SAY") else None
    vol = worn.plain(f, lambda: Volume(f, parts))
    say("volume", vol.shape)
    drips = dripstones(vol)
    say("dripstones", len(drips))
    rows, at = [], 0
    lo, hi = np.floor_divide(vol.low[:2], SIDE), np.floor_divide(vol.low[:2] + vol.shape[:2], SIDE)
    for i in range(lo[0], hi[0] + 1):
        for j in range(lo[1], hi[1] + 1):
            block = Block(vol, i, j, drips) if block_lies(vol, i, j) else None
            if block is not None and block.any:
                v, cell, n, shade, scale, tri = block.surface()
                rows.append((v, cell, n, shade, scale, tri + at))
                at += len(v)
    if not rows:
        return parts
    v, cell, n, shade, scale, tri = (np.concatenate(r) for r in zip(*rows, strict=True))
    _key, first, back, _count = distinct(cell.astype(np.int64))
    v, n, shade, scale, tri = v[first], n[first], shade[first], scale[first], back.reshape(-1)[tri]
    say("fine", len(tri))
    floor = mesh.heights(f, v[:, 0], v[:, 1])[0]
    tri = tri[(v[tri, 2] > floor[tri] - UNDER).any(axis=1)]
    label = pieces(len(v), tri)
    area = np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1) / 2
    size = np.bincount(label[tri[:, 0]], weights=area, minlength=len(v))
    tri = tri[size[label[tri[:, 0]]] > LEAST_PART]
    share = vol.read(vol.share, v)
    tri = tri[(share[tri] > KEPT).any(axis=1)]
    tri = thinned(v, shade, borders(len(v), tri), tri)
    say("thinned", len(tri))
    used, tri = np.unique(tri, return_inverse=True)
    v, n, shade, tri = v[used], n[used], shade[used], tri.reshape(-1, 3)
    way = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    say("facing", float(((way * n[tri[:, 0]]).sum(axis=1) > 0).mean()))
    if (way * n[tri].mean(axis=1)).sum() > 0:
        tri = tri[:, ::-1]
    top = top_at(f, v[:, 0], v[:, 1])
    v, (n, shade), low, high = split_at(v, [n, shade], tri, v[:, 2] - top)
    over = np.minimum(v[:, 2] - vol.read_plan(vol.lost, v), (mesh.unseen_share(f, v[:, 0], v[:, 1]) - 0.5) * 20.0)
    v, (n, shade), high, lost = split_at(v, [n, shade], high, over)
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    out = dict(parts)
    shell = np.stack([v[:, 0], v[:, 2], -v[:, 1]], axis=1)
    normal = np.stack([n[:, 0], n[:, 2], -n[:, 1]], axis=1)
    rest, was = [], []
    for name in ROCK:
        pv, pn, pt = parts.get(name, (np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3), int)))
        pt = np.asarray(pt).reshape(-1, 3)
        if len(pt):
            plan = np.stack([pv[:, 0], -pv[:, 2], pv[:, 1]], axis=1)
            was.append((pv, pn, pt))
            pt = pt[~(vol.read(vol.share, plan) > GONE)[pt].all(axis=1)]
            rest.append((pv, pn, pt))
        new = {"walls": low, "walls_high": high, "ceiling": high[:0], "dark": lost}[name]
        used, both = np.unique(np.concatenate([pt, new + len(pv)]), return_inverse=True)
        out[name] = (np.concatenate([pv, shell])[used], np.concatenate([pn, normal])[used], both.reshape(-1, 3))
    for pv, pn, pt in (skirt([(shell, normal, np.concatenate([low, high, lost]))]), skirt(rest, was)):
        over = pv[pt, 1].mean(axis=1) > top_at(f, pv[pt, 0].mean(axis=1), -pv[pt, 2].mean(axis=1))
        for name, some in (("walls", pt[~over]), ("walls_high", pt[over])):
            used, some = np.unique(some, return_inverse=True)
            out[name] = joined(out[name], (pv[used], pn[used], some.reshape(-1, 3)))
    f.carved_shade = Shade(shell, DARKEST + (1.0 - DARKEST) * shade)
    out["floor"] = joined(out["floor"], more_floor(f, vol))
    cut_top(vol, out)
    say("parts", {k: len(p[2]) for k, p in out.items()})
    return out


def open_edges(rows):
    """(points, normals, the edges one triangle alone uses as (from, to) in its turn, their keys) of [(points, normals, triangles)], welded."""
    v, n = (np.concatenate([row[k] for row in rows]) for k in (0, 1))
    at = np.cumsum([0] + [len(row[0]) for row in rows])
    tri = np.concatenate([row[2] + k for row, k in zip(rows, at, strict=False)])
    weld = distinct(np.rint(v * 64).astype(np.int64))[2].reshape(-1)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    _key, _first, which, count = distinct(np.sort(weld[e], axis=1))
    e = e[(count[which.reshape(-1)] == 1) & (weld[e[:, 0]] != weld[e[:, 1]])]
    return v, n, e, np.sort(np.rint(v[e] * 64).astype(np.int64), axis=1).reshape(-1, 6)


def skirt(rows, before=None):
    """A strip two triangles wide seen from both sides, SKIRT back into the rock from each open edge of a surface that was none `before`:
    where the carved rock and the plain wall it meets stand a little apart, the eye meets rock between them."""
    rows = [(v, n, np.asarray(t).reshape(-1, 3)) for v, n, t in rows if len(t)]
    if not rows:
        return np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3), int)
    v, n, e, key = open_edges(rows)
    if before is not None and len(e):
        old = {tuple(k) for k in open_edges([row for row in before if len(row[2])])[3].tolist()}
        e = e[[tuple(k) not in old for k in key.tolist()]]
    used, e = np.unique(e, return_inverse=True)
    e, k = e.reshape(-1, 2), len(used)
    strip = np.concatenate([np.stack([e[:, 0], e[:, 1], e[:, 1] + k], axis=1), np.stack([e[:, 0], e[:, 1] + k, e[:, 0] + k], axis=1)])
    return np.concatenate([v[used], v[used] - n[used] * SKIRT]), np.concatenate([n[used], n[used]]), np.concatenate([strip, strip[:, ::-1]])


def joined(part, more):
    v, n, t = part
    return (np.concatenate([v, more[0]]), np.concatenate([n, more[1]]), np.concatenate([np.asarray(t).reshape(-1, 3), more[2] + len(v)]))


def more_floor(f, vol):
    """The ground past the plain hollow's edge, as far as the carved rock goes back over it."""
    step = COARSE
    X, Y = np.meshgrid(vol.x, vol.y)
    floor, plain = vol.floor.T, vol.F.T
    at = np.stack([X.ravel(), Y.ravel(), floor.ravel()], axis=1)
    scale = vol.read(vol.share, at + [0, 0, 1.0])
    near = (plain.ravel() > -0.9) & (plain.ravel() < 6.0) & (scale > KEPT)
    hollow = np.zeros(len(at), bool)
    for up in (0.1, 0.8, 1.6):
        hollow[near] |= vol.depth(at[near] + [0, 0, up])[0] < 0.1
    hollow = hollow.reshape(X.shape)
    wide = most(hollow.astype(float), step) > 0
    cells = wide[:-1, :-1] | wide[1:, :-1] | wide[:-1, 1:] | wide[1:, 1:]
    past = plain > -0.05
    cells &= past[:-1, :-1] | past[1:, :-1] | past[:-1, 1:] | past[1:, 1:]
    H = mesh.floor_field(f, X, Y, plain, mesh.seed_of(f)) - 0.02
    v, tri = mesh.grid_mesh(X, Y, H, np.ones(X.shape, bool), True, cells)
    tri = np.asarray(tri).reshape(-1, 3)
    used, tri = np.unique(tri, return_inverse=True)
    v, tri = v[used], tri.reshape(-1, 3)
    return v, mesh.normals(v, tri), tri


def cut_top(vol, parts):
    """The rock's top as the map camera sees it, cut through the carved rock at the top's own height, in place of the plain walls' rim and cap."""
    x, y = (np.arange(a[0], a[-1] + TOP_STEP / 2, TOP_STEP) for a in (vol.x, vol.y))
    X, Y = np.meshgrid(x, y)
    flat = np.stack([X.ravel(), Y.ravel(), np.zeros(X.size)], axis=1)

    def plan(field, at):
        return vol.read_plan(field, at)
    near = (plan(vol.F, flat) < TOP_PAST) & (plan(vol.F, flat) > -6.5)
    top = plan(vol.top, flat)
    some = np.flatnonzero(near)
    flat[:, 2] = top
    depth = np.full(len(flat), -1.0)
    share = vol.read(vol.share, flat)
    some = np.flatnonzero(near & (share > KEPT))
    depth[some] = vol.depth(flat[some])[0]
    depth = np.minimum(depth, plan(vol.edge, flat)) + TOP_LAP
    some = np.zeros(len(flat), bool)
    some[np.flatnonzero(near & (share > KEPT))] = True
    v, tri = mesh.grid_mesh(X, Y, top.reshape(X.shape) - 0.03, some.reshape(X.shape), True)
    if not len(tri):
        return
    d = depth.reshape(X.shape)[some_used(some.reshape(X.shape))]
    v, _rows, _hollow, rock = split_at(v, [], tri, d)
    rock = thinned(v, np.zeros(len(v)), borders(len(v), rock), rock, 1.6)
    used, rock = np.unique(rock, return_inverse=True)
    v, rock = v[used], rock.reshape(-1, 3)
    gone = {"rim": "any", "cap": "all"}
    field = np.zeros(len(flat), float)
    field[some] = 1.0
    for name, rule in gone.items():
        if name not in parts or not len(parts[name][2]):
            continue
        pv, pn, pt = parts[name]
        pt = np.asarray(pt).reshape(-1, 3)
        i, j = (np.clip(np.rint((a - b[0]) / TOP_STEP).astype(int), 0, len(b) - 1) for a, b in ((pv[:, 0], x), (-pv[:, 2], y)))
        inside = field.reshape(X.shape)[j, i] > 0
        parts[name] = (pv, pn, pt[~getattr(inside[pt], rule)(axis=1)])
    parts["cap"] = joined(parts["cap"], (v, mesh.normals(v, rock), rock))


def some_used(keep):
    cells = keep[:-1, :-1] & keep[1:, :-1] & keep[:-1, 1:] & keep[1:, 1:]
    used = np.zeros(keep.shape, bool)
    for a in (slice(None, -1), slice(1, None)):
        for b in (slice(None, -1), slice(1, None)):
            used[a, b] |= cells
    return used


def block_lies(vol, i, j):
    a, b = (np.maximum(np.array([i, j]) * SIDE - vol.low[:2], 0), np.minimum((np.array([i, j]) + 1) * SIDE - vol.low[:2] + 1, vol.shape[:2]))
    return (b > a).all() and bool((vol.share[a[0]:b[0], a[1]:b[1]] > KEPT).any())


def top_at(f, x, y):
    return mesh.rock_top(f, x, y, f(x, y), mesh.seed_of(f))[0]


class Shade:
    """How dark the carved rock lies at shell points, 1 elsewhere."""

    def __init__(self, points, shade):
        self.key, first, _back, _count = distinct(np.rint(points * 64).astype(np.int64))
        self.rows = {tuple(k): s for k, s in zip(self.key.tolist(), shade[first].tolist(), strict=True)}

    def at(self, v):
        return np.array([self.rows.get(tuple(k), 1.0) for k in np.rint(v * 64).astype(np.int64).tolist()])
