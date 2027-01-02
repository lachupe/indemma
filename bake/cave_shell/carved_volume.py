"""The hollow of a storey as depths in a volume, moved by the form of water-worn and broken stone (bake/shared/carved_rock.c): what carved.py
takes the rock's surface from, and what the things that hang on it or lean against it read."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import blocks, mesh, ways, worn
from bake.cave_shell.carved_mesh import kernel
from bake.shared import native
from bake.shared.noise import cell_hash, smoothstep

ROCK = ("walls", "walls_high", "ceiling", "dark")
COARSE = 0.6              # units from one depth kept to the next
TIMES = 3                 # finer the surface is taken at
FINE = COARSE / TIMES
SIDE = 16                 # coarse cells a side of a block
ROUND = 5                 # coarse cells round it
MARGIN = 32               # coarse cells round a window as far as which a depth, a share or a scale in it is told by what lies there
UNDER = 1.5               # units the rock goes on under the ground
OVER = 7.0                # units of rock over the highest roof
REACH = 6.5               # units into a hollow as far as which the form reaches
CALM, RISES = 0.35, 0.35  # share of the form up to which the plain wall is kept, and over which it comes in whole
WITHIN = 1.2              # units inside a hollow from which its rooms say how its rock is carved
TIGHT = 0.1
BROAD = 3.5               # units of a hollow's depth over 1.2 from which the rock is carved whole
LOST_FROM = 2.5           # units under the highest roof near by over which the rock of a roof the words call unseen is lost in darkness
FOLLOWED = 20             # coarse cells a room's share is followed through its hollow
THICKEST, CLIMBS = 8.0, 0.5     # units of rock counted at most, and how fast its depth grows up to its middle at least, a unit of way
THINS, THINS_SOFT = 2.4, 8     # units round thin rock from which deep rock counts as thinner toward it, and the rounds that is evened in
FITTED = 1.5              # units off the hollow's edge within which plain rock is its wall, no face that stands behind it
STOREYS_NEAR, OTHER_NEAR = 3, 6.0
SHADES = ((0.5, 0.62), (1.2, 0.62), (2.6, 0.62))
OUT_MOST = 1.5            # units forward at most a thing comes where the rock stands out before the plain wall
WALL_REACH = 4.0          # units the carved wall is looked for behind the plain one
FLAKE = 2                 # rungs of a look up on which rock must go on to be the roof: a thinner flake is none the drawn rock keeps
ROOF_LOOK = 2.2           # units over the ground from which the roof is looked for
DRIPS = 0.064             # share of the spots 0.4 units apart where one may hang
WAY_CLEAR, MIDDLE_CLEAR = 1.3, 1.9     # units off a walking line and a room's middle where no rock comes in lower than HEAD over the ground
HEAD, CLEAR_EASE = 3.0, 0.6
LOW_OUT, OUT_RISES = 0.9, 1.5     # units rock comes in before the plain wall under HEAD, and how much more a unit of height over it
OPENED_BY = (1.0, 2.5)     # units off an opening up to which a hidden way's patch has its own rock, and from which the tiles'
DUG_BY = (0.3, 1.0)        # units a patch's hollow differs from the tiles' from which its own rock begins to be taken, and has
FIGURE = (0.4, 1.2, 2.0)   # units over the ground at which rock stops a figure
STUMP = 0.3               # units over the ground at which the lowest standing dripstone is in a figure's way
DRIP_NEAR = 4.0           # units round a room as far as which a dripstone may narrow it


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


def deep(a):
    """Depths `a` of rock as how deep the rock they lie in is: at each place the depth in the middle of it, up the way the depth grows."""
    at = np.arange(a.size).reshape(a.shape)
    best, up = np.full(a.shape, CLIMBS), at.copy()
    for step in np.ndindex(3, 3, 3):
        step = np.array(step) - 1
        if not step.any():
            continue
        there, where = a, at
        for ax in np.flatnonzero(step):
            there, where = shift(there, ax, step[ax], -np.inf), shift(where, ax, step[ax], 0)
        climb = (there - a) / (np.linalg.norm(step) * COARSE)
        more = climb > best
        best, up = np.where(more, climb, best), np.where(more, where, up)
    up = up.ravel()
    for _ in range(5):
        up = up[up]
    return soft(a.ravel()[up].reshape(a.shape), 1)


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
    steps = np.clip(np.ceil(size / apart), 1, 40).astype(int)
    for n in np.unique(steps):
        at = steps == n
        for i in range(n + 1):
            for j in range(n + 1 - i):
                out.append(a[at] + (b - a)[at] * (i / n) + (c - a)[at] * (j / n))
    return np.concatenate(out) if out else np.zeros((0, 3))


class Volume:
    """The plain hollow of a storey as depths on a coarse grid (x, y, height), and how much of the form each place takes."""

    def __init__(self, f, window, rock=None, span=None):
        """`window`: (low x, low y, high x, high y) in coarse cells. `rock`: points (x, y, height) of the plain walls and roof, which the
        depths meet where little of the form is taken. `span`: the lowest and the highest coarse cell, else by the hollow."""
        self.f, self.level, self.squares = f, f.storey * mesh.LEVEL, {}
        low, high = np.array(window[:2]), np.array(window[2:])
        self.x, self.y = (np.arange(low[k], high[k] + 1) * COARSE for k in (0, 1))
        X, Y = np.meshgrid(self.x, self.y, indexing="ij")
        flat = X.ravel(), Y.ravel()

        def plan(a):
            return np.nan_to_num(np.broadcast_to(np.asarray(a, float), (X.size,)).reshape(X.shape), posinf=99.0, neginf=-99.0)
        own = plan(worn.as_tiles(f, *flat, lambda g: worn.room_share(g, *flat)))
        self.any = bool((own > 0.0).any())
        if not self.any:
            return
        F = f(*flat)
        base = mesh.heights(f, *flat)[1]
        floor = mesh.floor_field(f, *flat, F, mesh.seed_of(f))
        limit = mesh.roof_limit(f, *flat)
        self.F, self.floor, self.limit = plan(F), plan(floor), plan(limit)
        self.roof = plan(np.minimum(mesh.plain_roof(f, *flat, F, base, mesh.seed_of(f)), limit))
        hollow = self.F < 2.0
        if span is None:
            span = (self.floor[hollow].min() - UNDER - 1.0, self.roof[hollow].max() + OVER) if hollow.any() else (0.0, OVER)
            span = int(np.floor(span[0] / COARSE)), int(np.ceil(span[1] / COARSE))
        self.span = span
        self.low = np.array([*low, span[0]])
        self.z = np.arange(span[0], span[1] + 1) * COARSE
        self.shape = np.array([len(self.x), len(self.y), len(self.z)])
        Z = self.z[None, None, :]
        up, side = Z - self.roof[:, :, None], np.broadcast_to(self.F[:, :, None], tuple(self.shape))
        phi = np.where((up > 0) & (side > 0), np.hypot(np.maximum(up, 0), np.maximum(side, 0)), np.maximum(up, side)).astype("f4")
        told = plan(worn.told_at(f, *flat)) > 0.5
        known = told[:, :, None] & (phi < -WITHIN) & (self.floor[:, :, None] < Z)
        self.share = (followed(np.broadcast_to(own[:, :, None].astype("f4"), phi.shape), phi < 0.0, known) * plan(worn.calm_at(f, *flat))[:, :, None]).astype("f4")
        plainly = 1.0 - np.clip((self.share - CALM) / 0.3, 0.0, 1.0)
        if rock is not None and len(rock):
            at = np.rint(rock / COARSE).astype(int) - self.low
            rock = rock[((at >= 0) & (at < self.shape)).all(axis=1)]
            phi = (phi + (self.fitted(phi, rock) - phi) * plainly).astype("f4")
        phi = distance(phi)
        self.phi = (phi + (soft(phi, 2) - phi) * (1.0 - plainly)).astype("f4")
        self.scale = self.scaled(np.maximum(-self.phi, 0.0)).astype("f4")
        self.edge = plan(mesh.EDGE_OUT - mesh.rock_edge(f, *flat))
        self.top = plan(top_at(f, *flat))
        self.lost = most(np.where(self.F < 0.0, self.roof, -99.0), 6.0) - LOST_FROM
        self.thick = self.solid(flat, X.shape).astype("f4")
        self.free = plan(off_ways(f, *flat))

    def solid(self, flat, shape):
        """How deep the rock round the hollow is: as far as its own far side, the sky over its edge, a built room or another storey's hollow."""
        f, Z = self.f, self.z[None, None, :]
        thick = np.where(self.top[:, :, None] + 1.0 > Z, np.minimum(self.phi, self.edge[:, :, None]), self.phi)
        beside = np.nan_to_num(mesh.fields.in_blocks(f.shut, *flat), posinf=99.0).reshape(shape)
        thick = np.minimum(np.minimum(thick, beside[:, :, None]), np.maximum(self.limit[:, :, None] - Z, 0.0))
        place = f.place.whole or f.place
        for storey in place.storeys():
            if storey == f.storey or abs(storey - f.storey) > STOREYS_NEAR:
                continue
            other = f.kept(("beside", storey), lambda storey=storey: mesh.fields.StoreyField(place, storey))
            F = other(*flat)
            if not (F < OTHER_NEAR).any():
                continue
            floor, roof = mesh.heights(other, *flat)
            up = (storey - f.storey) * mesh.LEVEL
            F, floor, roof = (np.nan_to_num(np.asarray(a, float), posinf=99.0, neginf=-99.0).reshape(shape)[:, :, None] for a in (F, floor + up, roof + up))
            thick = np.minimum(thick, np.maximum(np.maximum(F, Z - roof - 1.0), floor - Z))
        thick = deep(np.minimum(thick, THICKEST)).clip(0.0)
        return np.minimum(thick, soft(-most(-thick, THINS), THINS_SOFT))

    def eased(self, theirs, share):
        """This volume as `theirs` of the same grid where `share` (x, y) is 0, its own where it is 1."""
        for name in ("phi", "scale", "thick", "share", "F", "floor", "roof", "lost", "top", "edge", "free"):
            own, other = getattr(self, name), getattr(theirs, name)
            by = share[:, :, None] if own.ndim == 3 else share
            setattr(self, name, (other + (own - other) * by).astype(own.dtype))
        return self

    def fitted(self, phi, rock):
        """`phi` with the plain surface where the plain mesh stands."""
        off = self.read(phi, rock)
        rock, off = (a[np.abs(off) < FITTED] for a in (rock, off))
        at = np.rint(rock / COARSE).astype(int) - self.low
        key = np.ravel_multi_index(at.T, self.shape)
        size = int(np.prod(self.shape))
        told = np.bincount(key, minlength=size).astype(float)
        sums = np.bincount(key, weights=off, minlength=size)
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
        scale = np.clip(soft(np.clip((openness - 1.2) / BROAD, 0, 1), 6), 0, 1) * fade
        return np.maximum(scale, TIGHT) * np.clip((self.share - CALM) / RISES, 0.0, 1.0)

    def square(self, i, j):
        """(the first fine column, depths, wetness, scale) of one SIDE x SIDE square of the window before the dripstones, carved once for all the
        blocks that reach into it; the last column of the window goes with the square before it. Nothing after the column where none is left."""
        if (i, j) not in self.squares:
            for far in [key for key in self.squares if key[0] < i - 2]:
                del self.squares[far]
            self.squares[(i, j)] = self.carve_square(np.array([i, j]) * SIDE)
        return self.squares[(i, j)]

    def carve_square(self, at):
        end = self.low[:2] + self.shape[:2] - 1
        lo, hi = np.maximum(at, self.low[:2]), np.minimum(at + SIDE, end)
        if (hi <= lo).any():
            return (lo * TIMES,)
        size = (hi - lo) * TIMES + (hi == end)
        cut = tuple(slice(a, b + 1) for a, b in zip(lo - self.low[:2], hi - self.low[:2], strict=True))
        phi, scale, thick, free, ground = (finer(a[cut])[:size[0], :size[1]] for a in (self.phi, self.scale, self.thick, self.free, self.floor))
        first = np.array([*lo, self.low[2]]) * TIMES
        near = np.nonzero((phi > -REACH * scale - 0.5) & (phi < np.minimum(5.0, 0.5 * thick) + 0.5) & (scale > 0.0))
        out, wet = phi.copy(), np.zeros(phi.shape, "f4")
        for k in range(0, len(near[0]), 400000):
            some = tuple(a[k:k + 400000] for a in near)
            p = (np.stack(some, axis=1) + first) * FINE
            depth, wet[some] = carve_depth(p + [0, 0, self.level], phi[some], scale[some], thick[some])
            out[some] = cleared(depth, phi[some], free[some[:2]], p[:, 2] - ground[some[:2]])
        return first[:2], out, wet, scale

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
        phi = self.read(self.phi, at)
        depth, wet = carve_depth(at + [0, 0, self.level], phi, self.read(self.scale, at), self.read(self.thick, at))
        return cleared(depth, phi, self.read_plan(self.free, at), at[:, 2] - self.read_plan(self.floor, at)), wet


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


def off_ways(f, x, y):
    """Units plan points lie off the storey's walking lines and its rooms' middles, past what each keeps clear; off a hidden way's in its patch alone, as a
    smooth strip in the tiles' rock would give it away."""
    lines = [*f.lines, *f.cut_lines]
    off = f.near_lines(x, y, lines) - WAY_CLEAR if lines else np.full(len(x), 99.0)
    for r in f.members:
        off = np.minimum(off, np.hypot(x - r.centre[0], y - r.centre[1]) - MIDDLE_CLEAR)
    return off


def eased_under(depth, keep):
    ease = np.clip(0.5 + 0.5 * (depth - keep) / CLEAR_EASE, 0.0, 1.0)
    return np.minimum(depth, depth + (keep - depth) * ease - CLEAR_EASE * ease * (1.0 - ease))


def cleared(depth, phi, free, over):
    """`depth` with the rock lower than HEAD `over` the ground taken away as far as LOW_OUT before the plain wall, so that a room keeps its
    floor, and over a way or a room's middle as far as the plain wall itself."""
    above = np.maximum(over - HEAD, 0.0)
    depth = eased_under(depth, phi + LOW_OUT + OUT_RISES * above)
    return np.where(free < 2.0, eased_under(depth, np.maximum(np.maximum(free, over - HEAD), phi)), depth)


def off_drip(X, Y, Z, at, long, wide, way):
    """Units points lie off one of dripstones(), under 0 in it."""
    t = (Z - at[2]) * way / long
    bend = 0.1 * np.sin(t * 3 + at[0])
    rad = np.hypot(X - at[0] - bend, Y - at[1] - bend * 0.5)
    tt = np.clip(t, 0, 1)
    cone = (rad - wide * (1 - tt) ** (0.75 if way < 0 else 0.45) * (1 + 0.1 * np.sin(t * long * 7 + at[1]))) * 0.96
    cone = np.maximum(cone, (t - 1) * long)
    return np.where(t < 0, np.maximum(rad - wide * 1.4, 0) - t * long * 0.3 - 0.05, cone)


class Block:
    """The carved depths of one block on the fine grid."""

    def __init__(self, vol, i, j, drips):
        lo = np.array([i * SIDE - ROUND, j * SIDE - ROUND, vol.low[2]])
        hi = np.array([(i + 1) * SIDE + ROUND, (j + 1) * SIDE + ROUND, vol.low[2] + vol.shape[2] - 1])
        lo, hi = np.maximum(lo, vol.low), np.minimum(hi, vol.low + vol.shape - 1)
        self.first, self.i, self.j = lo * TIMES, i, j
        self.size = tuple((hi - lo) * TIMES + 1)
        self.depth, self.wet, self.scale = (np.empty(self.size, "f4") for _ in range(3))
        for a in range(lo[0] // SIDE, hi[0] // SIDE + 1):
            for b in range(lo[1] // SIDE, hi[1] // SIDE + 1):
                first, *fields = vol.square(a, b)
                if not fields:
                    continue
                low = np.maximum(first, self.first[:2])
                high = np.minimum(first + fields[0].shape[:2], self.first[:2] + self.size[:2])
                if (high > low).all():
                    mine, theirs = (tuple(slice(*ends) for ends in zip(low - at, high - at, strict=True)) for at in (self.first[:2], first))
                    for whole, part in zip((self.depth, self.wet, self.scale), fields, strict=True):
                        whole[mine] = part[theirs]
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
        cone = off_drip(X, Y, Z, at, long, wide, way)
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
    for ax in range(a.ndim):
        q = np.arange((a.shape[ax] - 1) * TIMES + 1)
        i = np.minimum(q // TIMES, a.shape[ax] - 2)
        t = (q / TIMES - i).astype("f4").reshape([-1 if k == ax else 1 for k in range(a.ndim)])
        a = np.take(a, i, ax) * (1 - t) + np.take(a, i + 1, ax) * t
    return a.astype("f4")


def told_by(i, j, storey, seed):
    """0 to 1, by a spot's own number alone."""
    return np.rint(cell_hash(i, j, storey * 64.0 + seed) * 16777215.0) / 16777215.0


def dripstones(vol, within=None):
    """[(foot or root, length, width, -1 hanging or 1 standing)] of a storey, each told by its own spot alone; of those alone `within` (low x,
    low y, high x, high y) where it is given."""
    cell = 0.4
    low, size = np.floor(vol.low[:2] * COARSE / cell).astype(int), np.ceil(vol.shape[:2] * COARSE / cell).astype(int)
    I, J = (a.ravel() for a in np.meshgrid(np.arange(size[0]) + low[0], np.arange(size[1]) + low[1], indexing="ij"))
    told = [told_by(I, J, vol.f.storey, seed) for seed in range(71, 77)]
    x, y = (I + told[0]) * cell, (J + told[1]) * cell
    near = told[2] < DRIPS
    if within is not None:
        near &= (x > within[0]) & (y > within[1]) & (x < within[2]) & (y < within[3])
    x, y, told = x[near], y[near], [t[near] for t in told]
    share = vol.read_plan(vol.scale.max(axis=2), np.stack([x, y], axis=1))
    some = np.flatnonzero(share > 0.6)
    z = np.arange(vol.z[0], vol.z[-1], FINE)
    clear = vol.read_plan(vol.free, np.stack([x, y], axis=1))
    made = []
    for k in some:
        at = np.stack([np.full(len(z), x[k]), np.full(len(z), y[k]), z], axis=1)
        d = vol.depth(at)[0]
        ground = float(vol.read_plan(vol.floor, at[:1])[0])
        for b in np.flatnonzero((d[:-1] < 0) & (d[1:] > 0) & (z[:-1] > ground)):
            p = at[b]
            cl = float(noise((p + [0, 0, vol.level])[None] / [6.0, 6.0, 9.0] + 77.0, 77)[0])
            if told[2][k] >= DRIPS * np.clip(cl * 3.2 - 0.35, 0, 1) ** 1.5 or float(vol.read(vol.scale, p[None])[0]) < 0.6:
                continue
            run = d[:b + 1][::-1] >= 0
            foot = max(z[b - int(np.argmax(run))] if run.any() else -np.inf, ground)
            gap = p[2] - foot
            if gap < 2.5:
                continue
            long = min(0.5 - 0.9 * np.log(max(told[3][k] * told[4][k], 1e-6)), gap * 0.5, 6.0)
            if clear[k] < 0.5:
                long = min(long, p[2] - ground - HEAD)
                if long < 0.3:
                    continue
            wide = 0.16 + 0.115 * long * (0.7 + 0.6 * told[5][k])
            made.append((p, long, wide, -1))
            if clear[k] > wide * 1.5 and foot <= ground + 1e-6 and long > 0.7 and told[4][k] < 0.55 and float(vol.depth(np.array([[x[k], y[k], ground + 1.0]]))[0][0]) > -3.0:
                made.append((np.array([x[k], y[k], ground - 0.25]), min(long * (0.5 + 0.6 * told[3][k]), 2.4) + 0.25, wide * 1.5, 1))
    return made


def points_of(parts):
    """Points (x, y, height) over the plain walls and roof of a storey's `parts`."""
    have = [name for name in ROCK if name in parts and len(parts[name][2])]
    if not have:
        return np.zeros((0, 3))
    rock = np.concatenate([sampled(parts[name][0], np.asarray(parts[name][2]).reshape(-1, 3), COARSE * 0.7) for name in have])
    return np.stack([rock[:, 0], -rock[:, 2], rock[:, 1]], axis=1)


def rock_points(f):
    """points_of() of the storey's plain mesh, made where carve() has not met it: whoever reads the carved rock reads the rock that is drawn."""
    return f.kept("rock_points", lambda: points_of(blocks.cut(f, ways.opened(mesh.open_voids(mesh.build(f), f), f.place, f.storey))))


def give_rock(f, rock):
    f.kept("rock_points", lambda: rock)


def span_of(*rocks):
    """The lowest and the highest coarse cell of a storey's volumes: the same in every window, as depths are told by what lies over and under."""
    heights = np.concatenate([rock[:, 2] for rock in rocks])
    return int(np.floor((heights.min() - UNDER - 1.0) / COARSE)), int(np.ceil((heights.max() + OVER) / COARSE))


def volume_of(f, window, rock=None):
    """The Volume of a storey in a window; of a hidden way's patch, that of the tiles at the patch's edges, so that its rock meets theirs, but by
    the opening the patch shows and where it digs a passage they do not have."""
    rock = rock_points(f) if rock is None else rock
    if not len(rock):
        return Volume(f, window)
    if f.tiles is None:
        return Volume(f, window, rock, span_of(rock))
    plain = rock_points(f.tiles)
    vol = Volume(f, window, rock, span_of(rock, plain) if len(plain) else span_of(rock))
    if not vol.any:
        return vol
    x0, y0, x1, y1 = f.cut_box
    X, Y = np.meshgrid(vol.x, vol.y, indexing="ij")

    def within(x, y):
        inside = [off for k, off in enumerate((x - x0, y - y0, x1 - x, y1 - y)) if k not in f.cut_far]
        opened = 1.0 - smoothstep(*OPENED_BY, ways.openings_field(x, y, worn.openings_of(f)))
        flat = np.ravel(x), np.ravel(y)
        dug = smoothstep(*DUG_BY, np.nan_to_num(np.abs(f(*flat) - f.tiles(*flat)), nan=0.0, posinf=0.0).reshape(np.shape(x)))
        return np.maximum.reduce([smoothstep(*worn.PATCH_IN, np.minimum.reduce([np.full(np.shape(x), np.inf), *inside])), opened, dug])
    theirs = Volume(f.tiles, window, plain, vol.span)
    return vol.eased(theirs, within(X, Y)) if theirs.any else vol


def top_at(f, x, y):
    return mesh.rock_top(f, x, y, f(x, y), mesh.seed_of(f))[0]


class Around:
    """The carved rock round one room, for what hangs from it, stands by it or leans on it."""

    def __init__(self, f, r):
        (cx, cy), (hx, hy) = r.centre, r.half
        past = MARGIN + int(np.ceil(WALL_REACH / COARSE))
        self.vol = volume_of(f, (*np.floor(np.array([cx - hx, cy - hy]) / COARSE).astype(int) - past, *np.ceil(np.array([cx + hx, cy + hy]) / COARSE).astype(int) + past))
        self.any = self.vol.any
        self.drips = dripstones(self.vol, (cx - hx - DRIP_NEAR, cy - hy - DRIP_NEAR, cx + hx + DRIP_NEAR, cy + hy + DRIP_NEAR)) if self.any else []

    def off_drips(self, x, y, high):
        """How far plan points `high` over the ground lie from the nearest dripstone."""
        z = self.vol.read_plan(self.vol.floor, np.stack([x, y], axis=1)) + high
        return np.minimum.reduce([np.full(len(x), np.inf), *(off_drip(x, y, z, *drip) for drip in self.drips)])

    def up_to(self, x, y, low, high, step=0.2):
        """The height of the first rock over each plan point from `low` up, `high` at the most."""
        rungs = np.arange(0.0, max(float((high - low).max()), step) + step, step)
        at = np.stack([np.repeat(x, len(rungs)), np.repeat(y, len(rungs)), (low[:, None] + rungs).ravel()], axis=1)
        rock = self.vol.depth(at)[0].reshape(-1, len(rungs)) >= 0.0
        whole = np.pad(rock, ((0, 0), (0, FLAKE)), mode="edge")
        rock = np.logical_and.reduce([whole[:, k:k + len(rungs)] for k in range(FLAKE + 1)])
        return np.minimum(np.where(rock.any(axis=1), low + rungs[rock.argmax(axis=1)], high), high)

    def roof(self, x, y, plain):
        """The height of the carved roof at plan points, `plain` where none is carved."""
        ground = self.vol.read_plan(self.vol.floor, np.stack([x, y], axis=1))
        low = np.minimum(ground + ROOF_LOOK, np.maximum(plain - 1.0, ground))
        share = self.vol.read(self.vol.share, np.stack([x, y, plain - 0.5], axis=1))
        return np.where(share > CALM, self.up_to(x, y, low, plain + OVER), plain)

    def room_left(self, x, y, plain):
        """How far plan points lie from the rock a figure meets there, `plain` from the plain wall: under 0 in it."""
        ground = self.vol.read_plan(self.vol.floor, np.stack([x, y], axis=1))
        comes, stands = np.full(len(x), -np.inf), np.full(len(x), -np.inf)
        for high in FIGURE:
            at = np.stack([x, y, ground + high], axis=1)
            depth, phi = self.vol.depth(at)[0], self.vol.read(self.vol.phi, at)
            comes, stands = np.maximum(comes, np.where(self.vol.read(self.vol.scale, at) > 0.0, depth - phi, 0.0)), np.maximum(stands, depth)
        left = plain - comes
        left = np.where((stands > 0.0) & (comes > 0.0), np.minimum(left, -stands), left)
        return np.minimum.reduce([left, *(self.off_drips(x, y, high) for high in (STUMP, *FIGURE))])

    def back(self, x, y, into, heights):
        """Units a thing set against the plain wall at (x, y) goes back to stand at the carved one, `into` the way into the hollow."""
        ground = float(self.vol.read_plan(self.vol.floor, np.array([[x, y]]))[0])
        out, behind = np.arange(0.0, OUT_MOST, 0.1), np.arange(0.0, WALL_REACH, 0.1)
        far = np.concatenate([-out, behind])
        at = np.stack([np.stack([x - into[0] * far, y - into[1] * far, np.full(len(far), ground + h)], axis=1) for h in heights])
        rock = self.vol.depth(at.reshape(-1, 3))[0].reshape(len(heights), -1) >= 0.0
        front, back = rock[:, :len(out)], rock[:, len(out):]
        comes = np.where(front.all(axis=1), -OUT_MOST, -out[(~front).argmax(axis=1)])
        goes = np.where(back.any(axis=1), behind[back.argmax(axis=1)], 0.0)
        return float(np.median(np.where(front[:, 0], comes, goes)))


def around(f, r):
    """The Around of a room, None where no rock round it is carved."""
    def made():
        rock = Around(f, r) if worn.on(f) else None
        return rock if rock is not None and rock.any else None
    return f.kept(("around", r.id), made)


def room_field(f, r):
    """mesh.room_field() of a room, its depths those of the carved rock."""
    west, north, depths, floors = mesh.room_field(f, r)
    rock = around(f, r)
    if rock is None:
        return west, north, depths, floors
    LX, LZ = np.meshgrid(west + np.arange(depths.shape[1]), north + np.arange(depths.shape[0]))
    left = rock.room_left((r.centre[0] + LX).ravel(), (r.centre[1] - LZ).ravel(), depths.ravel())
    return west, north, left.reshape(depths.shape), floors
