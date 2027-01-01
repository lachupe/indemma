"""Rock nobody cut: the walls and roofs of natural caves carved out by water and broken by falls, with bays, overhangs, hollows and slabs.

The form is one field over space (form()), so what two tiles, two storeys' rooms or a hidden way's patch share stands at the same place. The
roof takes it in height (rise(), read by mesh.roof_field(), so that what hangs from the roof hangs from this one), the walls take it out into
the rock and, over a figure's head, into the hollow (carve(), on a storey's finished mesh). Floors, openings and the ends of ways stay as they
are, and no rock comes into the hollow lower than HEAD over the ground. Rooms whose walls are no bare rock, or smooth, round, in columns or
burrowed by their words, keep their form (share())."""
from __future__ import annotations

import re

import numpy as np

from bake.cave_shell import blocks, mesh, outline, tone
from bake.cave_shell.distinct import distinct
from bake.shared.noise import cell_hash
from bake.tiles import pack

ROCK = ("walls", "walls_high", "ceiling", "dark")
MOVED = (*ROCK, "rim", "cap")      # what goes along where the rock's edge moves
FORMS = {"natural": 1.0, "collapsed": 1.0, "water-worn": 0.7}
ROUND = re.compile(r"\b(?:round(?:ed)?|circular|cylindrical|tub(?:e|ular)|bored)\b")
SIDE = 0.42                # units a side of the carved mesh is split over
CUTS = 5
OUT, IN = 3.4, 2.0         # units a wall goes back into the rock, and out into the hollow over HEAD, at most
UP, DOWN = 3.0, 2.2        # the same of a roof
HEAD, HEAD_OVER = 2.3, 1.6 # units over the ground under which no wall comes into the hollow, and over which it then may
ROOF_OVER = 1.4            # units under the roof over which no wall comes into the hollow, nor the roof down so near a wall: they would pass each other
FOOT_OVER = 1.0            # units over the ground over which a wall goes back from its foot
CLEAR = 3.1                # units a roof that comes down leaves over the ground
OPEN = (1.0, 4.5)          # units from rock to the middle of a hollow: the narrowest carved at all, and one carved whole
LEAST = 0.28               # what a narrow passage keeps of the form
SOLID = 0.45               # share of the rock between two hollows each may take
LOOK, LOOK_STEP = 6.0, 0.5
SPOT = 0.5
SIDE_OVER = 0.14           # share of a slab's size over which its side falls
BAY_ROOM = 2.6             # units a wall may move either way from which its bays are whole
PLAIN = 3.0                # units of the form blocks.split() weighs as a face's whole depth
CALM_OVER = 2.5
TILTED = np.array([[0.92, 0.14, 0.36], [-0.07, 0.98, -0.20], [-0.38, 0.16, 0.91]])
EDGES = np.array([[1, 1, 0], [-1, 1, 0], [1, -1, 0], [-1, -1, 0], [1, 0, 1], [-1, 0, 1], [1, 0, -1], [-1, 0, -1], [0, 1, 1], [0, -1, 1], [0, 1, -1],
                  [0, -1, -1], [1, 1, 0], [-1, 1, 0], [0, -1, 1], [0, -1, -1]], float)


def share(room):
    """How much of the carved form a room's rock takes, 0 to 1."""
    if room.form not in FORMS or tone.surface_of(room) not in blocks.BARE or tone.mark_of_text(room.name, room.desc) == "smooth":
        return 0.0
    return 0.0 if tone.said_of_walls(room.name, room.desc, ROUND) else FORMS[room.form]


def on(f):
    return not getattr(f, "plain_rock", False) and any(f.kept("worn_shares", lambda: np.array([share(r) for r in f.members])))


def plain(f, made):
    """What `made`() builds of the storey before its rock is carved: with its plain roof, which carve() then lifts once."""
    f.plain_rock = True
    try:
        return made()
    finally:
        f.plain_rock = False


def hashed(cell, seed):
    return np.rint(cell_hash(cell[..., 0], cell[..., 1], cell[..., 2] * 64 + seed) * 16777215.0).astype(np.int64)


def noise(p, seed):
    """Gradient noise at points (n, 3), about -1 to 1."""
    low = np.floor(p).astype(np.int64)
    off = p - low
    ease = off ** 3 * (off * (off * 6.0 - 15.0) + 10.0)
    out = np.zeros(len(p))
    for corner in np.ndindex(2, 2, 2):
        corner = np.array(corner)
        weight = np.where(corner == 1, ease, 1.0 - ease).prod(axis=1)
        out += weight * (EDGES[hashed(low + corner, seed) & 15] * (off - corner)).sum(axis=1)
    return out


def near_seeds(p, seed):
    """[(square of the distance to a cell's seed, the seed's number)] of the 27 cells round each point."""
    low = np.floor(p).astype(np.int64)
    off = p - low
    for step in np.ndindex(3, 3, 3):
        step = np.array(step) - 1
        told = hashed(low + step, seed)
        seat = np.stack([told & 255, told >> 8 & 255, told >> 16 & 255], axis=1) / 255.0
        yield ((step + seat - off) ** 2).sum(axis=1), told


def cups(p, seed, soft=0.12):
    """Rounded hollows with ridges between them, high in the middle of a hollow."""
    return 0.42 - np.minimum(-soft * np.log(np.maximum(sum(np.exp(-d / soft) for d, _told in near_seeds(p, seed)), 1e-9)), 0.8)


def broken(p, seed):
    """(the face of a slab each point lies on, how far it stands out, 0 to 1): flat slabs with steep sides between them."""
    first, second = (np.full(len(p), np.inf) for _ in range(2))
    own, other = (np.zeros(len(p), np.int64) for _ in range(2))
    for d, told in near_seeds(p, seed):
        closest, next_ = d < first, (d >= first) & (d < second)
        second = np.where(closest, first, np.where(next_, d, second))
        other = np.where(closest, own, np.where(next_, told, other))
        first, own = np.where(closest, d, first), np.where(closest, told, own)
    mine, theirs = (((slab * 2654435761 >> 7) & 1023) / 1023.0 for slab in (own, other))
    flat = np.clip((np.sqrt(second) - np.sqrt(first)) / SIDE_OVER, 0.0, 1.0)
    side = (np.minimum(own, other) * 7919 + np.maximum(own, other)) * 2 + 1
    return np.where(flat < 1.0, side, own * 2), mine + (theirs - mine) * (1.0 - flat) / 2.0


def form(p):
    """(units the bays of the rock stand out at points (x, y, height), about -6 to 6, units its slabs, cracks and hollows stand out on them, about -3 to
    3, the face of a slab each lies on, -1: none)."""
    wander = np.stack([noise(p / 7.0 + k * 17.3, k) for k in (1, 2, 3)], axis=1) * 2.6
    q = p + wander
    large = noise(q / [10.0, 10.0, 6.5], 11) * 5.0 + noise(q / [5.0, 5.0, 14.0] + 9.0, 13) * 2.6 + noise(q / 4.2 + 5.0, 12) * 2.2
    wet = np.clip(noise(p / [7.0, 7.0, 16.0] + 31.0, 31) * 3.0 - 0.25, 0.0, 1.0)
    falls = np.clip(noise(p / 8.0 + 51.0, 51) * 6.0 + 0.7, 0.0, 1.0) * (1.0 - wet)
    bays = -1.7 * cups(q / 3.4, 21) * (1.0 - 0.5 * wet) * (1.0 - 0.7 * falls)
    bowls = -0.8 * cups((p + wander * 0.5) / [1.7, 1.7, 1.3], 22) * (1.0 - wet) * (1.0 - 0.8 * falls)
    flutes = -0.75 * cups((p + wander * 0.35) / [0.9, 0.9, 7.0], 32) * wet
    cracks = -0.9 * np.clip(1.0 - np.abs(noise((p + wander * 0.4) / [2.6, 2.6, 1.5] + 8.0, 43)) * 3.0, 0.0, 1.0) ** 2 * (1.0 - 0.7 * wet)
    grain = noise((p + wander * 0.3) / 1.5 + 3.0, 42) * 0.55 * (1.0 - 0.6 * wet)
    turned = p @ TILTED.T
    slab, out = broken(turned / [3.4, 2.8, 1.7], 52)
    return large + bays, bowls + flutes + cracks + grain + falls * (out - 0.5) * 3.6 - 0.3, np.where(falls > 0.35, slab, -1)


def bounded(large, small, low, high):
    """The form kept between -low and high: its middle lies midway, so that no side of it goes flat against a bound, and where there is little room
    its bays give way to its slabs and cracks."""
    half, middle = (high + low) / 2.0, (high - low) / 2.0
    out = large * np.clip(half / BAY_ROOM, 0.15, 1.0) + small
    return np.where(half > 1e-6, middle + half * np.tanh(out / np.maximum(half, 0.9)), 0.0)


def shares_at(f, x, y):
    """How much of the form is kept at plan points: the nearest rooms' share(), none by an opening, a way's end, a shaft or a pit."""
    told = f.kept("worn_shares", lambda: np.array([share(r) for r in f.members]))
    return blocks.depth_at(f, x, y, told) * blocks.calm(f, x, y, CALM_OVER)


def spots(x, y, read):
    """read(x, y) -> rows, read once at each spot of a grid of SPOT and laid evenly between."""
    gx, gy = x / SPOT, y / SPOT
    i, j = np.floor(gx).astype(np.int64), np.floor(gy).astype(np.int64)
    u, v = gx - i, gy - j
    corner = np.concatenate([np.stack([i + a, j + b], axis=1) for a, b in ((0, 0), (1, 0), (0, 1), (1, 1))])
    cell, _first, back, _count = distinct(corner)
    rows = np.asarray(read(cell[:, 0] * SPOT, cell[:, 1] * SPOT))[:, back.reshape(-1)].reshape(-1, 4, len(x))
    return (rows * np.stack([(1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v])).sum(axis=1)


def surroundings(f, x, y):
    """(the way out into the rock, x and y, units from the rock to the middle of the hollow, units of rock to the middle between this hollow and
    the next, or to a built room) at plan points."""
    way, here = blocks.outward(f, x, y), f(x, y)
    deep, rock = np.maximum(-here, 0.0), np.zeros(len(x))
    inward, outward = np.ones(len(x), bool), np.ones(len(x), bool)
    for t in np.arange(LOOK_STEP, LOOK + LOOK_STEP / 2, LOOK_STEP):
        depth = -f(x - way[:, 0] * t, y - way[:, 1] * t)
        inward &= depth > deep - 0.05
        deep = np.where(inward, np.maximum(depth, deep), deep)
        px, py = x + way[:, 0] * t, y + way[:, 1] * t
        thick = f(px, py)
        outward &= (thick > rock) | (thick < 0.0) & (rock == 0.0)
        if f.built:
            stands = mesh.in_built(f, px, py)
            rock = np.where(stands & outward, rock * 0.5, rock)
            outward &= ~stands
        rock = np.where(outward, np.maximum(thick, rock), rock)
    return np.stack([way[:, 0], way[:, 1], deep, rock])


def opened(deep):
    return LEAST + (1.0 - LEAST) * np.clip((deep - OPEN[0]) / (OPEN[1] - OPEN[0]), 0.0, 1.0)


def rise(f, x, y, F, roof, limit):
    """Units the carved roof stands over the plain one, `roof`, at plan points of any shape, `limit` the height the rock over it ends at."""
    x, y, F, roof, limit = np.broadcast_arrays(*(np.asarray(row, float) for row in (x, y, F, roof, limit)))
    out = np.zeros(x.size)
    if not on(f) or not x.size:
        return out.reshape(x.shape)
    at = np.flatnonzero((F.ravel() < 0.0) & np.isfinite(roof.ravel()))
    px, py = x.ravel()[at], y.ravel()[at]
    kept = shares_at(f, px, py)
    at, px, py, kept = (row[kept > 0.0] for row in (at, px, py, kept))
    if not len(at):
        return out.reshape(x.shape)
    depth, plain = -F.ravel()[at], roof.ravel()[at]
    floor = mesh.heights(f, px, py)[0]
    kept = kept * np.clip(depth / 2.0, 0.0, 1.0) * np.clip(depth / OPEN[1], LEAST, 1.0)
    low = np.clip(plain - floor - CLEAR, 0.0, DOWN) * kept * np.clip((depth - ROOF_OVER) / ROOF_OVER, 0.0, 1.0)
    high = np.clip(limit.ravel()[at] - plain - 0.2, 0.0, UP) * kept
    out[at] = -bounded(*form(np.stack([px, py, plain + f.storey * mesh.LEVEL], axis=1))[:2], high, low)
    return out.reshape(x.shape)


def pushed(f, at):
    """Units each point (x, y, height) goes, x and y: out into the rock or over the hollow."""
    level = f.storey * mesh.LEVEL
    x, y = at[:, 0], at[:, 1]
    kept = shares_at(f, x, y)
    move = np.zeros((len(at), 2))
    some = np.flatnonzero(kept > 0.0)
    if not len(some):
        return move
    x, y, kept = x[some], y[some], kept[some]
    wx, wy, deep, rock = spots(x, y, lambda px, py: surroundings(f, px, py))
    F, (floor, roof) = f(x, y), mesh.heights(f, x, y)
    over, under = at[some, 2] - floor - level, roof + level - at[some, 2]
    fall = np.where(F < 0.0, 1.0 + F / np.maximum(0.8 * deep, 0.5), 1.0 - F / 5.0).clip(0.0, 1.0)
    kept = kept * opened(deep)
    low = np.minimum(SOLID * rock, OUT * kept) * np.clip(over / FOOT_OVER, 0.0, 1.0)
    high = np.minimum(0.35 * deep, IN * kept) * np.clip((over - HEAD) / HEAD_OVER, 0.0, 1.0) * np.clip(under / ROOF_OVER, 0.0, 1.0)
    move[some] = -np.stack([wx, wy], axis=1) * (bounded(*form(at[some])[:2], low, high) * fall)[:, None]
    return move


class Slabs(blocks.Blocks):
    """The faces of the broken rock, as blocks.split() asks for them."""

    def __init__(self):
        pass

    def faces(self, at):
        _large, small, face = form(at)
        return face, -small / PLAIN


def finer(at, tri, wanted, still):
    """The mesh with each side longer than SIDE of a triangle `wanted` halved, but those `still`: (points, triangles, the triangle each was
    cut from)."""
    of = np.arange(len(tri))
    for _ in range(CUTS):
        edges, back, cut = blocks.edges_of(tri, wanted[of], still)
        cut &= np.linalg.norm(at[edges[:, 0]] - at[edges[:, 1]], axis=1) > SIDE * 1.3
        if not cut.any():
            break
        number = np.full(len(edges), -1, np.int64)
        number[cut] = len(at) + np.arange(cut.sum())
        at = np.concatenate([at, at[edges[cut]].mean(axis=1)])
        sides = number[back]
        touched = (sides >= 0).any(axis=1)
        rows = [outline.split_one(t, m) for t, m in zip(tri[touched].tolist(), sides[touched].tolist(), strict=True)]
        tri = np.concatenate([tri[~touched], np.array([t for row in rows for t in row], np.int64)])
        of = np.concatenate([of[~touched], np.repeat(of[touched], [len(row) for row in rows])])
    return at, tri, of


def carve(f, parts):
    """`parts`, the finished mesh of a storey {name: (points, normals, triangles)}, its bare rock carved."""
    held = [name for name in parts if len(parts[name][2])]
    if not on(f) or not any(name in ROCK for name in held):
        return parts
    points = np.concatenate([parts[name][0] for name in held])
    base = np.cumsum([0] + [len(parts[name][0]) for name in held])
    corner = np.concatenate([np.asarray(parts[name][2]).reshape(-1, 3) + base[k] for k, name in enumerate(held)])
    part = np.repeat(np.arange(len(held)), [len(parts[name][2]) for name in held])
    _keys, first, weld, _count = distinct(np.rint(points * pack.QUANTUM).astype(np.int64))
    weld = weld.reshape(-1)
    whole = weld[corner]
    level = f.storey * mesh.LEVEL
    at = np.stack([points[first, 0], -points[first, 2], points[first, 1] + level], axis=1)
    of_part = {name: part == (held.index(name) if name in held else -1) for name in ("ceiling", "dark")}
    rock = np.isin(part, [k for k, name in enumerate(held) if name in ROCK])
    near = np.zeros(len(at), bool)
    near[np.unique(whole[rock])] = True
    near[near] = shares_at(f, at[near, 0], at[near, 1]) > 0.0
    wanted = rock & near[whole].any(axis=1)
    if not wanted.any():
        return parts
    hollow = np.isin(part, [k for k, name in enumerate(held) if name in mesh.HOLLOW])
    rims, still = blocks.whole_edges(at, whole[hollow])
    ground = np.unique(whole[~np.isin(part, [k for k, name in enumerate(held) if name in MOVED])])
    edges = distinct(np.sort(np.concatenate([whole[:, [0, 1]], whole[:, [1, 2]], whole[:, [2, 0]]]), axis=1))[0]
    still = np.concatenate([still, edges[np.isin(edges, ground).all(axis=1)]])
    at, tri, of = finer(at, whole, wanted, still)
    rows, tri, more = blocks.split(Slabs(), at, tri, wanted[of], still)
    at, of = rows, of[more]
    fixed = np.zeros(len(at), bool)
    fixed[ground] = fixed[rims.ravel()] = True
    free = np.zeros(len(at), bool)
    free[np.unique(tri[np.isin(part[of], [k for k, name in enumerate(held) if name in MOVED])])] = True
    free &= ~fixed
    some = np.flatnonzero(free)
    was = at.copy()
    move = pushed(f, at[some])
    at[some, :2] += move
    roof = np.zeros(len(at), bool)
    roof[np.unique(tri[of_part["ceiling"][of] | of_part["dark"][of]])] = True
    roof = np.flatnonzero(roof & ~fixed)
    at[roof, 2] += mesh.risen(f, was[roof, 0], was[roof, 1])
    moved = (np.abs(at - was) > 1e-9).any(axis=1)
    changed = np.bincount(of, minlength=len(whole))[of] > 1
    changed |= moved[tri].any(axis=1)
    v = np.stack([at[:, 0], at[:, 2] - level, -at[:, 1]], axis=1)
    area = blocks.areas(v, tri)
    face = np.unique(form(was[tri].mean(axis=1))[2], return_inverse=True)[1].reshape(-1)
    out = dict(parts)
    for k, name in enumerate(held):
        new = (part[of] == k) & changed
        if not new.any():
            continue
        group = np.flatnonzero(rock[of]) if name in ROCK else np.flatnonzero(part[of] == k)
        smooth = blocks.unit(blocks.summed(tri[group], area[group]))
        if name in ROCK:
            corners = np.stack([tri[group], np.repeat(face[group][:, None], 3, axis=1)], axis=2).reshape(-1, 2) @ [len(tri), 1]
            smooth = np.where(np.repeat(face[group] > 0, 3)[:, None], blocks.unit(blocks.summed(corners, area[group])), smooth)
        made, normal, index = blocks.packed(v[tri[new]].reshape(-1, 3), smooth[np.repeat(new[group], 3)])
        v_were, n_were, _tri = parts[name]
        used, rest = np.unique(corner[of[(part[of] == k) & ~changed]] - base[k], return_inverse=True)
        out[name] = (np.concatenate([v_were[used], made]), np.concatenate([n_were[used], normal]),
                     np.concatenate([rest.reshape(-1, 3), index + len(used)]))
    return out
