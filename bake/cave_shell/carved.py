"""The rock of natural caves as water wore it and falls broke it: the storey's hollow is taken as depths in a volume (carved_volume.py), moved
by the form of such stone, and the surface of what is left, thinned, is laid in the place of the plain walls and roof (mesh.build()).

Only rock that is natural by its rooms' words is carved (worn.share()); toward a room that keeps its form, an opening or a way's end the form
runs out and the plain wall goes on. The floor stays as it is and runs on under the walls that go back over it. A storey is carved a window
at a time, and a hidden way's patch in the same windows, so that its rock meets the tiles'."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import mesh, pits, surface, ways, worn
from bake.cave_shell.carved_mesh import borders, joined, mended, pieces, skirt, split_at, thinned
from bake.cave_shell.carved_volume import COARSE, MARGIN, OVER, ROCK, SIDE, UNDER, Block, dripstones, most, off_drip, points_of, rock_points, sampled, shift, top_at, volume_of
from bake.cave_shell.distinct import distinct
from bake.shared.noise import smoothstep

TOP = ("rim", "cap", "bed", "hill")
CORE = 16 * SIDE            # coarse cells a side of a window
PATCH_ROUND = 6.0           # units round a hidden way's patch as far as which its rock is carved
ON_DRIP = 0.1              # units off a dripstone's own form within which a point is of it
LEAST_PART = 80.0           # square units of a piece of rock that hangs free, under which it is left out
GONE, KEPT = 0.12, 0.02     # shares of the form over which a plain wall gives way to the carved rock, and over which that is laid
DARKEST, LIGHTEST = 0.35, 1.3   # how light the deepest crevice stays, and how much lighter than the plain wall rock that stands out is
LOST, FADES = 0.04, 5.0     # how light a roof the words call unseen stays, and the units under it over which the rock fades
HOLLOW_FULL, HOLLOW_PAST, ROOF_OVER = 2.0, 4.0, 1.5     # units round a lower hollow within which the rock over it is lifted, and how far over its roof
TOP_STEP, TOP_PAST, TOP_LAP = 0.3, 7.0, 0.05
FOOT_UP, COLUMN, OVERHANG = 0.8, 5, 0.5     # how the rock under a top is looked at: units over the ground from, at how many heights, and how far it may hang over at the plain wall
TOP_LONGEST, TOP_PARTED = 1.6, 0.4     # units a side of a triangle of the top, and of one across the edge of the carved one
WHOLLY = 0.95               # share of the form from which every plain wall gives way
YIELDS = 0.05               # share of the form from which a plain wall that stands before the carved rock gives way to it
STANDS = 0.2                # units before the carved rock over which a plain wall near a seam gives way to it
BACK_STEP, BACK_LOOK = 0.3, 5.0     # units between the looks behind a plain wall for the carved one, and how far
INTO_ROCK, SUNK = 0.7, 0.3  # units into the rock a seam's strip goes, where it finds as much there
BED_UNDER, BED_LOOKS, BED_TURNS = 0.5, 6, 3     # units the bed lies under that ground at least, at how many points along a side it is looked at, and how often
OPEN_ROUND = 0.9            # units round an opening in the floor to where the plain floor is whole
LAID = 0.3                  # units within which of a grid's point the plain floor covers it


def lit(shade):
    return DARKEST + (LIGHTEST - DARKEST) * shade


class Sheet:
    """The carved rock of a storey as its windows give it, and what of the plain mesh gives way to it."""

    def __init__(self, parts):
        self.rows, self.at = [], 0
        self.floors, self.tops = [], []
        self.sunk = {name: np.zeros(len(parts[name][0])) for name in ROCK if name in parts}
        self.gone = {name: np.zeros(len(parts[name][0]), bool) for name in ROCK if name in parts}
        self.cut = []

    def add(self, vol, blocks):
        for block in blocks:
            v, cell, n, shade, _scale, tri = block.surface()
            self.rows.append((v, cell, n, shade, vol.read(vol.share, v), vol.read_plan(vol.lost, v), tri + self.at))
            self.at += len(v)

    def untopped(self, v, n, tri):
        """A plain top less what the carved one takes the place of (cut_top()); a triangle across its edge is parted small first."""
        def within(v):
            p, out = plan_of(v), np.zeros(len(v), bool)
            for core, x, y, some in self.cut:
                mine = np.flatnonzero(in_core(core, p))
                i, j = (np.clip(np.rint((p[mine, k] - b[0]) / TOP_STEP).astype(int), 0, len(b) - 1) for k, b in enumerate((x, y)))
                out[mine] = some[j, i]
            return out
        whole = []
        while len(tri):
            corners = v[tri]
            long = np.linalg.norm(corners - np.roll(corners, 1, axis=1), axis=2).max(axis=1)
            gone = within(v)[tri]
            whole.append((v, n, tri[~gone.any(axis=1) & (long <= TOP_LONGEST) | ~gone.all(axis=1) & (long <= TOP_PARTED)]))
            v, n, tri = quartered(v, n, tri[(long > TOP_LONGEST) | (long > TOP_PARTED) & gone.any(axis=1) & ~gone.all(axis=1)])
        out = whole[0]
        for more in whole[1:]:
            out = joined(out, more)
        return kept(*out)

    def joined(self):
        """(points, normals, [shade, share, the height over which the rock is lost in darkness], triangles)."""
        v, cell, n, shade, share, lost, tri = (np.concatenate(r) for r in zip(*self.rows, strict=True))
        _key, first, back, _count = distinct(cell.astype(np.int64))
        return v[first], n[first], [a[first] for a in (shade, share, lost)], back.reshape(-1)[tri]


def ends_of(rock):
    return np.floor((rock[:, :2].min(axis=0) - OVER) / COARSE).astype(int), np.ceil((rock[:, :2].max(axis=0) + OVER) / COARSE).astype(int)


def windows(rock, tiles=None):
    """[(the core, the window round it)] in coarse cells of the storey's `rock` points, the cores side by side the same wherever it ends; those of a
    hidden way's patch reach as far round its rock as a window's rock is told by, in that of the `tiles`."""
    low, high = ends_of(rock)
    if tiles is not None:
        whole = ends_of(tiles)
        low, high = np.maximum(low - MARGIN, np.minimum(low, whole[0])), np.minimum(high + MARGIN, np.maximum(high, whole[1]))
    for i in range(low[0] // CORE, high[0] // CORE + 1):
        for j in range(low[1] // CORE, high[1] // CORE + 1):
            core = np.array([i, j, i + 1, j + 1]) * CORE
            window = np.concatenate([np.maximum(core[:2] - MARGIN, low), np.minimum(core[2:] + MARGIN, high)])
            if (window[2:] - window[:2] > 2).all():
                yield core, window


def carved(f, parts):
    have = [name for name in ROCK if name in parts and len(parts[name][2])]
    if not worn.on(f) or not have:
        return parts
    rock = f.kept("rock_points", lambda: points_of(parts))
    ground = plan_of(sampled(parts["floor"][0], np.asarray(parts["floor"][2]).reshape(-1, 3), LAID / 2.0)) if "floor" in parts else np.zeros((0, 3))
    sheet, inward = Sheet(parts), {name: plan_of(parts[name][1]) for name in have}
    standing = []
    for core, window in windows(rock, None if f.tiles is None else rock_points(f.tiles)):
        vol = volume_of(f, window, rock)
        if not vol.any:
            continue
        drips = dripstones(vol)
        standing += [drip for drip in drips if drip[3] > 0 and in_core(core, drip[0][None])[0]]
        sheet.add(vol, (Block(vol, i, j, drips) for i in range(core[0] // SIDE, core[2] // SIDE) for j in range(core[1] // SIDE, core[3] // SIDE)
                        if block_lies(vol, i, j) and in_reach(f, [(i, j)])[0]))
        for name in have:
            p = plan_of(parts[name][0])
            mine = in_core(core, p)
            share, depth = vol.read(vol.share, p[mine]), vol.depth(p[mine])[0]
            gone = ((share > GONE) | (share > YIELDS) & (depth < -STANDS)) & in_reach(f, np.floor(p[mine][:, :2] / (SIDE * COARSE)))
            before = np.flatnonzero(gone & (depth < -STANDS) & (share < WHOLLY))
            gone[before] = backed(vol, p[mine][before], inward[name][mine][before])
            sheet.gone[name][mine] = gone
            sheet.sunk[name][mine] = np.clip(vol.depth(p[mine] - INTO_ROCK * inward[name][mine])[0] / SUNK, 0.0, 1.0)
        sheet.floors.append(more_floor(ground, vol, core))
        cut_top(vol, core, parts, sheet)
    if not sheet.rows:
        return parts
    v, n, (shade, share, lost), tri = sheet.joined()
    if not len(tri):
        return parts
    floor = mesh.floor_field(f, v[:, 0], v[:, 1], f(v[:, 0], v[:, 1]), mesh.seed_of(f))
    tri = tri[(v[tri, 2] > floor[tri] - UNDER).any(axis=1)]
    label = pieces(len(v), tri)
    area = np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1) / 2
    size = np.bincount(label[tri[:, 0]], weights=area, minlength=len(v))
    size[label[of_drips(v, standing)]] = np.inf
    tri = tri[(size[label[tri[:, 0]]] > LEAST_PART) & (share[tri] > KEPT).any(axis=1)]
    tri = thinned(v, shade, borders(len(v), tri), tri)
    used, tri = np.unique(tri, return_inverse=True)
    v, n, shade, lost, tri = v[used], n[used], shade[used], lost[used], tri.reshape(-1, 3)
    v, (n, shade, lost), low, high = split_at(v, [n, shade, lost], tri, v[:, 2] - top_at(f, v[:, 0], v[:, 1]))
    shade = lit(shade) * (1.0 - (1.0 - LOST) * mesh.unseen_share(f, v[:, 0], v[:, 1]) * smoothstep(-FADES, 0.0, v[:, 2] - lost))
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    shell, normal = (np.stack([a[:, 0], a[:, 2], -a[:, 1]], axis=1) for a in (v, n))
    out, rest, was, gone = dict(parts), [], [], {}
    for name in have:
        pv, pn, pt = parts[name]
        pt = np.asarray(pt).reshape(-1, 3)
        was.append((pv, pn, pt))
        gone[name] = sheet.gone[name][pt].all(axis=1)
        rest.append((pv, pn, pt[~gone[name]]))
        out[name] = kept(*rest[-1])
    black = pits.in_black(f, shell, low)
    for name, new in (("walls", low[~black]), ("end", low[black]), ("walls_high", high)):
        add(out, name, shell, normal, new)
    for pv, pn, pt in (skirt([(shell, normal, np.concatenate([low, high]))]), skirt(rest, was, [sheet.sunk[name] for name in have])):
        over = pv[pt, 1].mean(axis=1) > top_at(f, pv[pt, 0].mean(axis=1), -pv[pt, 2].mean(axis=1))
        add(out, "walls", pv, pn, pt[~over])
        add(out, "walls_high", pv, pn, pt[over])
    f.carved_shade = Shade(shell, shade)
    for fv, fn, ft in sheet.floors:
        black = pits.in_black(f, fv, ft)
        add(out, "floor", fv, fn, ft[~black])
        add(out, "end", fv, fn, ft[black])
    if "bed" in parts and len(parts["bed"][2]):
        out["bed"] = bed_under([row[0] for row in sheet.floors], *parts["bed"])
    for name in ("rim", "cap"):
        if name in parts and len(parts[name][2]):
            out[name] = sheet.untopped(*parts[name][:2], np.asarray(parts[name][2]).reshape(-1, 3))
    for more in sheet.tops:
        add(out, "cap", *more)
    out = mended(f, parts, out, gone, lambda parts, *more: add(parts, *more) or parts)
    return out


def backed(vol, p, inward):
    """Which points of a plain wall that stands before the carved rock have some of it laid behind them: toward a side that stays plain it may
    have run out."""
    found, out = np.zeros(len(p), bool), np.zeros(len(p), bool)
    for off in np.arange(BACK_STEP, BACK_LOOK, BACK_STEP):
        left = np.flatnonzero(~found)
        if not len(left):
            break
        at = p[left] - inward[left] * off
        rock = vol.depth(at)[0] >= 0.0
        found[left[rock]] = True
        out[left[rock]] = vol.read(vol.share, at[rock]) > KEPT
    return out


def of_drips(v, drips):
    """Which points lie on dripstones."""
    order = np.argsort(v[:, 0], kind="stable")
    x, found = v[order, 0], []
    for at, long, wide, way in drips:
        near = order[np.searchsorted(x, at[0] - 2 * wide):np.searchsorted(x, at[0] + 2 * wide)]
        found.append(near[np.abs(off_drip(*v[near].T, at, long, wide, way)) < ON_DRIP])
    return np.concatenate([np.zeros(0, int), *found])


def plan_of(v):
    """Shell points (x, height, -y) as (x, y, height)."""
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)


def in_core(core, p):
    at = p[:, :2] / COARSE
    return (at >= core[:2]).all(axis=1) & (at < core[2:]).all(axis=1)


def quartered(v, n, tri):
    """Triangles parted in four at the middles of their sides."""
    a, b, c = (tri[:, k] for k in range(3))
    side = np.sort(np.concatenate([np.stack(ab, axis=1) for ab in ((a, b), (b, c), (c, a))]), axis=1)
    new, at = np.unique(side, axis=0, return_inverse=True)
    ab, bc, ca = at.reshape(3, -1) + len(v)
    tri = np.concatenate([np.stack(row, axis=1) for row in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    return np.concatenate([v, v[new].mean(axis=1)]), np.concatenate([n, n[new].mean(axis=1)]), tri


def kept(v, n, tri):
    used, tri = np.unique(tri, return_inverse=True)
    return v[used], n[used], tri.reshape(-1, 3)


def add(out, name, v, n, tri):
    if len(tri):
        more = kept(v, n, tri)
        out[name] = joined(out[name], more) if name in out and len(out[name][0]) else more


def core_cells(core, x, y, step):
    """Which cells of a grid of points `x` by `y`, `step` apart, lie in the core, as (rows by y, columns by x)."""
    i, j = (np.rint(a[:-1] / step).astype(int) for a in (x, y))
    times = round(COARSE / step)
    return ((j >= core[1] * times) & (j < core[3] * times))[:, None] & ((i >= core[0] * times) & (i < core[2] * times))[None, :]


def more_floor(ground, vol, core):
    """The ground past the plain floor `ground`, as far as the carved rock goes back over it."""
    step = COARSE
    X, Y = np.meshgrid(vol.x, vol.y)
    floor, plain = vol.floor.T, vol.F.T
    at = np.stack([X.ravel(), Y.ravel(), floor.ravel()], axis=1)
    scale = vol.read(vol.share, at + [0, 0, 1.0])
    near = (plain.ravel() > -3.0) & (plain.ravel() < 6.0) & (scale > KEPT)
    hollow = np.zeros(len(at), bool)
    for up in (-0.6, 0.1, 0.8, 1.6):
        hollow[near] |= vol.depth(at[near] + [0, 0, up])[0] < 0.1
    hollow = hollow.reshape(X.shape)
    wide = most(hollow.astype(float), step) > 0
    cells = wide[:-1, :-1] | wide[1:, :-1] | wide[:-1, 1:] | wide[1:, 1:]
    laid = covered(ground, vol) | open_down(vol.f, X, Y)
    bare = ~(laid[:-1, :-1] & laid[1:, :-1] & laid[:-1, 1:] & laid[1:, 1:])
    cells &= most(bare.astype(float), step) > 0
    cells &= core_cells(core, vol.x, vol.y, step)
    H = floor - 0.02
    v, tri = mesh.grid_mesh(X, Y, H, np.ones(X.shape, bool), True, cells)
    tri = np.asarray(tri).reshape(-1, 3)
    used, tri = np.unique(tri, return_inverse=True)
    v, tri = v[used], tri.reshape(-1, 3)
    return v, mesh.normals(v, tri), tri


def bed_under(floors, v, n, tri):
    """The bed under the rock, drawn down where it would stand over the ground that runs on under it (points of more_floor()'s grids)."""
    tri, floor = np.asarray(tri).reshape(-1, 3), np.concatenate(floors)
    if not len(floor):
        return v, n, tri
    at, back = np.unique(np.rint(floor[:, [0, 2]] / COARSE).astype(np.int64), axis=0, return_inverse=True)
    low = np.full(len(at), np.inf)
    np.minimum.at(low, back.reshape(-1), floor[:, 1])
    corner = at.min(axis=0) - 1
    grid = np.full(tuple(at.max(axis=0) - corner + 2), np.inf)
    grid[tuple((at - corner).T)] = low
    for ax in range(2):
        grid = np.minimum(grid, np.minimum(shift(grid, ax, 1, np.inf), shift(grid, ax, -1, np.inf)))
    down = v[:, 1].copy()
    for _ in range(BED_TURNS):
        p = v.copy()
        p[:, 1] = down
        steps = range(BED_LOOKS + 1)
        weights = np.array([(i, j, BED_LOOKS - i - j) for i in steps for j in steps if i + j <= BED_LOOKS]) / BED_LOOKS
        spots = np.einsum("sc,tcd->tsd", weights, p[tri])
        k = np.rint(spots[:, :, [0, 2]] / COARSE).astype(np.int64) - corner
        inside = ((k >= 0) & (k < grid.shape)).all(axis=2)
        ground = np.where(inside, grid[tuple(np.moveaxis(np.clip(k, 0, np.array(grid.shape) - 1), 2, 0))], np.inf)
        over = (spots[:, :, 1] - ground).max(axis=1) + BED_UNDER
        bad = over > 0.0
        if not bad.any():
            break
        np.minimum.at(down, tri[bad].reshape(-1), (p[tri[bad], 1] - over[bad, None]).reshape(-1))
    v = np.stack([v[:, 0], down, v[:, 2]], axis=1)
    return v, mesh.normals(v, tri), tri


def open_down(f, X, Y):
    """Which plan points a way down's shaft or a void's column leaves without a floor, and the floor's own edge round it."""
    downs = [box for _room, box in ways.shaft_boxes(f.place, f.storey)]
    open_ = ways.openings_field(X, Y, downs) < OPEN_ROUND
    return open_ | (f.shaft(X, Y) < OPEN_ROUND) if f.shaft else open_


def covered(ground, vol):
    """Which plan points of the volume's grid (rows by y) the floor sampled at `ground` lies under."""
    at = np.rint(ground[:, :2] / COARSE)
    near = np.abs(ground[:, :2] - at * COARSE).max(axis=1) < LAID / 2.0
    i, j = (at[near].astype(int) - vol.low[:2]).T
    inside = (i >= 0) & (j >= 0) & (i < vol.shape[0]) & (j < vol.shape[1])
    out = np.zeros((vol.shape[1], vol.shape[0]), bool)
    out[j[inside], i[inside]] = True
    return out


def cut_top(vol, core, parts, sheet):
    """The rock's top as the map camera sees it, cut through the carved rock at the top's own height, in place of the plain walls' rim and cap."""
    x, y = (np.arange(a[0], a[-1] + TOP_STEP / 2, TOP_STEP) for a in (vol.x, vol.y))
    X, Y = np.meshgrid(x, y)
    flat = np.stack([X.ravel(), Y.ravel(), np.zeros(X.size)], axis=1)
    off, top = vol.read_plan(vol.F, flat), vol.read_plan(vol.top, flat)
    flat[:, 2] = top
    some = (off < TOP_PAST) & (off > -TOP_PAST) & (vol.read(vol.share, flat) > KEPT)
    sheet.cut.append((core, x, y, some.reshape(X.shape)))
    some = most(some.reshape(X.shape).astype(float), COARSE).ravel() > 0
    depth = np.full(len(flat), -1.0)
    depth[some] = vol.depth(flat[some])[0]
    over = np.flatnonzero((depth > -TOP_LAP) & (off < 0.0))      # a roof about as high as the top is no rock to cap: that stands on the ground
    low = vol.read_plan(vol.floor, flat[over]) + FOOT_UP
    for share in np.linspace(0.0, 1.0, COLUMN, endpoint=False):
        at = np.stack([flat[over, 0], flat[over, 1], low + (top[over] - low) * share], axis=1)
        depth[over] = np.minimum(depth[over], vol.depth(at)[0] + OVERHANG * np.maximum(1.0 + off[over], 0.0))
    depth = np.minimum(depth, vol.read_plan(vol.edge, flat)) + TOP_LAP
    keep = some.reshape(X.shape)
    cells = core_cells(core, x, y, TOP_STEP) & keep[:-1, :-1] & keep[1:, :-1] & keep[:-1, 1:] & keep[1:, 1:]
    v, tri = mesh.grid_mesh(X, Y, top.reshape(X.shape) - 0.03, keep, True, cells)
    if not len(tri):
        return
    used = np.zeros(X.shape, bool)
    for a in (slice(None, -1), slice(1, None)):
        for b in (slice(None, -1), slice(1, None)):
            used[a, b] |= cells
    v, _rows, _hollow, rock = split_at(v, [], np.asarray(tri).reshape(-1, 3), depth.reshape(X.shape)[used])
    if len(rock):
        rock = thinned(v, np.zeros(len(v)), borders(len(v), rock), rock, TOP_LONGEST)
        v, _n, rock = kept(v, v, rock)
        sheet.tops.append((v, mesh.normals(v, rock), rock))


def block_lies(vol, i, j):
    a, b = (np.maximum(np.array([i, j]) * SIDE - vol.low[:2], 0), np.minimum((np.array([i, j]) + 1) * SIDE - vol.low[:2] + 1, vol.shape[:2]))
    return (b > a).all() and bool((vol.share[a[0]:b[0], a[1]:b[1]] > KEPT).any())


def in_reach(f, blocks):
    """Which blocks (n, 2) a hidden way's patch has use for: one PATCH_ROUND or more off its box is cut away with all that leans on it, and its
    plain rock stays."""
    if f.tiles is None:
        return np.ones(len(blocks), bool)
    low = np.asarray(blocks) * (SIDE * COARSE)
    return (low + SIDE * COARSE > np.array(f.cut_box[:2]) - PATCH_ROUND).all(axis=1) & (low < np.array(f.cut_box[2:]) + PATCH_ROUND).all(axis=1)


class Shade:
    """How dark the carved rock lies at shell points, 1 elsewhere."""

    def __init__(self, points, shade):
        self.key, first, _back, _count = distinct(np.rint(points * 64).astype(np.int64))
        self.rows = {tuple(k): s for k, s in zip(self.key.tolist(), shade[first].tolist(), strict=True)}

    def at(self, v):
        return np.array([self.rows.get(tuple(k), 1.0) for k in np.rint(v * 64).astype(np.int64).tolist()])


def shaded(f, v):
    """surface.at() with the crevices of carved rock darker (Shade)."""
    tones = surface.at(f, v)
    return tones * f.carved_shade.at(v)[:, None] if hasattr(f, "carved_shade") else tones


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
    place = f.place.whole or f.place
    for low in (s for s in place.storeys() if f.storey - 3 < s < f.storey):
        under = fields.StoreyField(place, low)
        if not worn.on(under):
            continue
        for name in TOP:
            v, n, t = parts.get(name, (np.zeros((0, 3)),) * 3)
            if not len(v):
                continue
            x, y = v[:, 0], -v[:, 2]
            roof = roof_round(under, x, y) + (low - f.storey) * mesh.LEVEL + ROOF_OVER
            lift = np.maximum(roof - v[:, 1], 0.0)
            if not (lift > 0.0).any():
                continue
            v = v + lift[:, None] * [0.0, 1.0, 0.0]
            t = np.asarray(t).reshape(-1, 3)
            parts = {**parts, name: (v, mesh.normals(v, t), t)}
    return parts


def carve(f, parts):
    return over_hollows(f, carved(f, parts))
