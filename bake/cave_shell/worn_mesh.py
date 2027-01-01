"""The carved form of natural rock (worn.py) cut into a storey's finished mesh: its sides are split small, and along the edges of its slabs as the
faces of tool-cut rock are (blocks.split()), then its walls go back into the rock or, over a figure's head, out into the hollow, and its roof
stands at the carved roof's own height (mesh.risen())."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import blocks, mesh, outline, worn
from bake.cave_shell.distinct import distinct
from bake.tiles import pack

ROCK = ("walls", "walls_high", "ceiling", "dark")
MOVED = (*ROCK, "rim", "cap")      # what goes along where the rock's edge moves
SIDE = 0.42                # units a side of the carved mesh is split over
HIGH = (4.0, 5.0)          # units over the storey's ground where its sides begin to grow longer, and over which they are twice as long
ALWAYS = 4.0               # times its side over which an edge is split however even the rock runs along it
BEND = 0.28                # units the rock must bend along a shorter one
COARSER = (1.0, 1.3, 1.7, 2.3, 3.2)   # times SIDE where a tile holds more points than its file takes
CUTS = 5
MEET_TURNS = 9
PLAIN = 3.0                # units of the form blocks.split() weighs as a face's whole depth
OUT, IN = 3.4, 2.0         # units a wall goes back into the rock, and out into the hollow over HEAD, at most
HEAD, HEAD_OVER = 2.3, 1.6 # units over the ground under which no wall comes into the hollow, and over which it then may
FOOT_OVER = 1.0            # units over the ground over which a wall goes back from its foot


def pushed(f, at):
    """Units each point (x, y, height) goes, x and y: out into the rock or over the hollow."""
    level = f.storey * mesh.LEVEL
    x, y = at[:, 0], at[:, 1]
    kept = worn.shares_at(f, x, y)
    move = np.zeros((len(at), 2))
    some = np.flatnonzero(kept > 0.0)
    if not len(some):
        return move
    x, y, kept = x[some], y[some], kept[some]
    wx, wy, deep, rock = worn.as_tiles(f, x, y, lambda g: worn.spots(x, y, lambda px, py: worn.surroundings(g, px, py)))
    F, (floor, roof) = f(x, y), mesh.heights(f, x, y)
    over, under = at[some, 2] - floor - level, roof + level - at[some, 2]
    fall = np.where(F < 0.0, 1.0 + F / np.maximum(0.8 * deep, 0.5), 1.0 - F / 5.0).clip(0.0, 1.0)
    kept = kept * worn.opened(deep)
    low = np.minimum(worn.SOLID * rock, OUT * kept) * np.clip(over / FOOT_OVER, 0.0, 1.0)
    high = np.minimum(0.35 * deep, IN * kept) * np.clip((over - HEAD) / HEAD_OVER, 0.0, 1.0) * np.clip(under / worn.ROOF_OVER, 0.0, 1.0)
    move[some] = -np.stack([wx, wy], axis=1) * (worn.bounded(*worn.form(at[some]), low, high) * fall)[:, None]
    return move


class Slabs(blocks.Blocks):
    """The faces of the broken rock, as blocks.split() asks for them."""

    def __init__(self):
        pass

    def faces(self, at):
        out, face = worn.slabs(at, worn.wet_at(at))
        return face, -out / PLAIN


def bends(at, edges):
    """Units the form at the middle of each edge stands off the straight line between its ends."""
    if not len(edges):
        return np.zeros(0)
    ends, which = np.unique(edges, return_inverse=True)
    stands = sum(worn.form(at[ends]))[which.reshape(-1, 2)]
    return np.abs(sum(worn.form(at[edges].mean(axis=1))) - stands.mean(axis=1))


def finer(at, tri, wanted, still, level, side):
    """The mesh with each side longer than `side`, or high over `level` than more, of a triangle `wanted` halved, but those `still`: (points, triangles, the triangle each was
    cut from)."""
    of = np.arange(len(tri))
    for _ in range(CUTS):
        edges, back, cut = blocks.edges_of(tri, wanted[of], still)
        size = np.linalg.norm(at[edges[:, 0]] - at[edges[:, 1]], axis=1)
        cut &= size > 1.3 * side * (1.0 + np.clip((at[edges].mean(axis=1)[:, 2] - level - HIGH[0]) / HIGH[1], 0.0, 1.5))
        bent = np.flatnonzero(cut & (size < ALWAYS * side))
        cut[bent] = bends(at, edges[bent]) > BEND * side / SIDE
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
    """`parts`, the finished mesh of a storey {name: (points, normals, triangles)}, its bare rock carved, in as small triangles as its tiles hold."""
    for coarser in COARSER:
        out = carved(f, parts, SIDE * coarser)
        if out is parts or blocks.fits(out):
            return out
    raise ValueError("the carved rock of %s, storey %d, holds more points than a tile takes" % (f.place.frame, f.storey))


def carved(f, parts, side):
    held = [name for name in parts if len(parts[name][2])]
    if not worn.on(f) or not any(name in ROCK for name in held):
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
    near[near] = worn.shares_at(f, at[near, 0], at[near, 1]) > 0.0
    wanted = rock & near[whole].any(axis=1)
    if not wanted.any():
        return parts
    hollow = np.isin(part, [k for k, name in enumerate(held) if name in mesh.HOLLOW])
    rims, still = blocks.whole_edges(at, whole[hollow])
    ground = np.unique(whole[~np.isin(part, [k for k, name in enumerate(held) if name in MOVED])])
    edges = distinct(np.sort(np.concatenate([whole[:, [0, 1]], whole[:, [1, 2]], whole[:, [2, 0]]]), axis=1))[0]
    still = np.concatenate([still, edges[np.isin(edges, ground).all(axis=1)], edges[~near[edges].any(axis=1)]])
    at, tri, of = finer(at, whole, wanted, still, level, side)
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
    v = unmet(np.stack([at[:, 0], at[:, 2] - level, -at[:, 1]], axis=1), moved)
    area = blocks.areas(v, tri)
    face = np.unique(Slabs().faces(was[tri].mean(axis=1))[0], return_inverse=True)[1].reshape(-1)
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


def unmet(v, moved):
    """`v` with each of two points that meet within a step of the file's grid a step or two apart, those `moved` giving way: welded there, two
    sheets of rock would share their edges."""
    v = v.copy()
    for turn in range(MEET_TURNS):
        _keys, _first, which, count = distinct(np.rint(v * pack.QUANTUM).astype(np.int64))
        which = which.reshape(-1)
        met = np.flatnonzero(count[which] > 1)
        if not len(met):
            break
        order = met[np.lexsort((met, moved[met], which[met]))]
        later = order[1:][(which[order[1:]] == which[order[:-1]]) & moved[order[1:]]]
        if not len(later):
            break
        rank = np.arange(len(later)) % 2 + 1
        v[later, turn % 3] += (turn // 3 + 1) * 1.5 * rank / pack.QUANTUM
    return v
