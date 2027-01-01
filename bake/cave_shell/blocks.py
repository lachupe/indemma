"""Rock cut by tools: the walls of rough and tool-cut rooms broken into flat faces, large and small, set back into the rock.

It works on a storey's finished mesh (cut()): an edge of a wall that runs from one face onto the next is split either side of the line
between them, so the step falls where the faces meet and not where the wall's grid runs, and every point goes back into the rock as far as
its face lies. Nothing comes out into the hollow, so no way narrows. Rooms whose rock is natural, or smooth by their words, keep their mesh
as it was (strength())."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import mesh, outline, packing, roofs
from bake.cave_shell.distinct import distinct
from bake.cave_shell.relief import Blocks, calm, depth_at, roof_strength, strength

WALLS = ("walls", "walls_high")
SHORT = 0.16              # units an edge stays whole under
THIN = 0.08               # units of a triangle's height under which its edges stay whole
BEND = 0.08               # share of the depth a point must stand off the straight edge it splits
CLOSE = 0.05              # units two points of a split wall stay apart at least
SNAP = 0.3                # share of a point's shortest edge it may move to stand on the line between two faces
FOOT, FOOT_OVER = 0.05, 0.45   # units over the ground where the faces begin, and over which they reach their depth
SPOT = 0.25               # units from one spot the rock behind the walls is read at to the next
BEHIND, LOOK = 1.6, 0.2   # units behind a wall its rock is looked at, and between the looks
WALL_IN = 1.0             # units into the hollow over which a wall's recesses lose their dark (recessed()): a floor's and a roof's middle has none
WALL_BACK = (0.8, 1.2)     # units into the rock over which that dark ends: past the deepest face, before the rim and the cap
WHOLE_ROCK = 0.73         # units of rock left behind a face from which it lies as deep as any (SOLID)
SOLID = 0.45              # share of the rock behind a wall its faces may take
PASSES = 5
ROOF_FROM = 0.3           # units into the hollow from which a triangle is the roof's, not the wall's (mineral())
BACKS = 3                 # rounds in which a set back point's old place is found
TURNS, TURN_GAIN, TURN_FLAT, TURN_LEAST = 4, 0.06, 0.6, 0.01   # rounds of turned_edges(), and what a turned edge must gain and keep
UNTURNS = 6               # rounds in which unturned() takes moves back
BLUNT = (0.999, 0.99, 0.97, 0.9, 0.8, 0.6, -1.0)   # cosine of the turn between a face and the wall's smooth light over which no edge is drawn sharp: the
                          # first, or in a storey whose tiles would hold too many points the next that fits; the shape stays the same
MOST = 0xFFFF             # points a tile's batch holds
DEEP_LIT = 0.2            # units deep faces may be cut from which they are lit whole
AWAY = 0.62               # cosine of the farthest a face is lit turned from the wall's smooth light: a side turned off the lamp showed black
SPECK = 0.06              # square units of a face under which it is lit as the rock round it: alone it showed as a black or white speck
FLAT_FROM = 0.4           # share of its depth from which a face is lit flat, its edges sharp


def whole_edges(at, tri):
    """The edges of a storey's hollow that stay as they are: those not just two triangles share, an opening's rim, which other pieces meet,
    and those of a triangle thinner than THIN, whose sides split would fall onto each other."""
    edges, _first, back, count = distinct(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1))
    size = np.linalg.norm(at[edges[:, 0]] - at[edges[:, 1]], axis=1)[back].reshape(3, -1)
    thin = np.linalg.norm(areas(at, tri), axis=1) < THIN * size.max(axis=0)
    slim = np.zeros(len(edges), bool)
    slim[back.reshape(3, -1)[:, thin].ravel()] = True
    return edges[count != 2], edges[(count != 2) | slim]


def edges_of(tri, on, still):
    """(the edges of triangles, each triangle's three, which belong to one of `on` and are none of `still`)."""
    edges = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    edges, _first, back, _count = distinct(edges)
    back = back.reshape(3, -1).T
    wanted = np.zeros(len(edges), bool)
    wanted[back[on].ravel()] = True
    if len(still):
        most = max(int(edges.max()), int(still.max())) + 1
        wanted &= ~np.isin(edges @ [most, 1], still @ [most, 1])
    return edges, back, wanted


def snapped(rock, at, tri, on, free, still):
    """`at` with each `free` point that stands near the line between two faces moved onto it along an edge: the lines follow the faces with
    fewer triangles, and leave no slivers."""
    edges, _back, wanted = edges_of(tri, on, still)
    size = np.linalg.norm(at[edges[:, 0]] - at[edges[:, 1]], axis=1)
    least = np.full(len(at), np.inf)
    np.minimum.at(least, edges.ravel(), np.repeat(size, 2))
    own = rock.faces(at)[0]
    pick = edges[wanted & (own[edges[:, 0]] != own[edges[:, 1]])]
    a, b = np.concatenate([pick, pick[:, ::-1]]).T
    mine = free[a]
    a, b = a[mine], b[mine]
    if not len(a):
        return at
    far = rock.crossing(at[a], at[b], own[a])
    near = far < SNAP * least[a]
    a, b, far = a[near], b[near], far[near]
    order = np.lexsort((far, a))
    a, first = np.unique(a[order], return_index=True)
    b, far = b[order][first], far[order][first]
    out = at.copy()
    way = at[b] - at[a]
    out[a] += way * (far / np.linalg.norm(way, axis=1))[:, None]
    return out


def apart(at, made):
    """Which of the points `made` lie farther than CLOSE from the points of `at` and from those of `made` before them: any two so close share
    a cell of one of eight grids shifted by half a cell, and only the first point of a cell is taken."""
    whole, kept = np.concatenate([at, made]), np.ones(len(made), bool)
    for shift in np.ndindex(2, 2, 2):
        _cells, first, which, _count = distinct(np.floor(whole / (2.0 * CLOSE) + np.array(shift) / 2.0).astype(np.int64))
        kept &= first[which][len(at):] == np.arange(len(at), len(whole))
    return kept


def split(rock, at, tri, on, still):
    """The mesh of points `at` (x, y, height) and triangles `tri` with every edge of a triangle `on` the walls that runs over two faces split
    on the line between them: (points, triangles, the triangle of `tri` each was cut from). An edge is split for all its triangles at once,
    so the mesh stays whole. The edges `still` stay as they are."""
    of, asked = np.arange(len(tri)), 0
    own, deep = rock.faces(at)
    for _ in range(PASSES):
        edges, back, wanted = edges_of(tri, on[of], still)
        wanted &= edges[:, 1] >= asked
        size = np.linalg.norm(at[edges[:, 0]] - at[edges[:, 1]], axis=1)
        cut = np.flatnonzero(wanted & (size > 2.0 * SHORT) & (own[edges[:, 0]] != own[edges[:, 1]]))
        a, b = edges[cut].T
        far = rock.crossing(at[a], at[b], own[a])
        other = (far < SHORT) | (size[cut] - far < SHORT)
        far[other] = size[cut[other]] - rock.crossing(at[b[other]], at[a[other]], own[b[other]])
        whole = (far < SHORT) | (size[cut] - far < SHORT)
        cut, a, b, far = cut[~whole], a[~whole], b[~whole], far[~whole]
        if not len(cut):
            break
        made = at[a] + (at[b] - at[a]) * (far / size[cut])[:, None]
        told = deep[a] + (deep[b] - deep[a]) * far / size[cut]
        lies, at_depth = rock.faces(made)
        alone = apart(at, made) & (np.abs(at_depth - told) > BEND)
        cut, made, asked = cut[alone], made[alone], len(at)
        own, deep = np.concatenate([own, lies[alone]]), np.concatenate([deep, at_depth[alone]])
        if not len(cut):
            break
        number = np.full(len(edges), -1, np.int64)
        number[cut] = len(at) + np.arange(len(cut))
        at = np.concatenate([at, made])
        sides = number[back]
        touched = (sides >= 0).any(axis=1)
        rows = [outline.split_one(t, m) for t, m in zip(tri[touched].tolist(), sides[touched].tolist(), strict=True)]
        tri = np.concatenate([tri[~touched], np.array([t for row in rows for t in row], np.int64)])
        of = np.concatenate([of[~touched], np.repeat(of[touched], [len(row) for row in rows])])
    return at, tri, of


def over_plan(at, tri):
    """Twice the area each triangle covers in plan, below 0 where it is turned over."""
    a, b, c = at[tri[:, 0], :2], at[tri[:, 1], :2], at[tri[:, 2], :2]
    return (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])


def unturned(at, tri, move):
    """The plan moves `move` (n, 2) of the points `at`, taken back at the corners of every triangle of `tri` they would turn over."""
    move, was = move.copy(), over_plan(at, tri)
    for _ in range(UNTURNS):
        now = over_plan(at[:, :2] + move, tri)
        over = tri[(now * was <= 0.0) & (was != 0.0)]
        if not move[over].any():
            break
        move[over.ravel()] = 0.0
    return move


def turned_edges(rock, at, tri, part, lying=False):
    """`tri` with the edges between two triangles of one `part` (-1: left alone) laid the other way over their four corners where that lies
    closer to the faces: a side's foot and head run along it instead of from tooth to tooth. `lying`: a ceiling's, none turned over in plan."""
    tri = tri.copy()
    deep = rock.faces(at)[1]
    for _ in range(TURNS):
        ends = np.concatenate([tri[:, [k, (k + 1) % 3]] for k in range(3)])
        of, past = np.tile(np.arange(len(tri)), 3), np.concatenate([tri[:, 2], tri[:, 0], tri[:, 1]])
        edges, _first, which, count = distinct(np.sort(ends, axis=1))
        order = np.argsort(which, kind="stable")
        start = np.cumsum(count) - count
        two = np.flatnonzero(count == 2)
        one, other = order[start[two]], order[start[two] + 1]
        two = (part[of[one]] == part[of[other]]) & (part[of[one]] >= 0) & (ends[one, 0] == ends[other, 1]) & (past[one] != past[other])
        one, other = one[two], other[two]
        (a, b), c, d = ends[one].T, past[one], past[other]
        spread = np.stack([np.minimum(c, d), np.maximum(c, d)], axis=1)
        fresh = ~np.isin(spread @ [len(at), 1], edges @ [len(at), 1])
        old = [unit(areas(at, np.stack(t, axis=1))) for t in ((a, b, c), (b, a, d))]
        new = [areas(at, np.stack(t, axis=1)) for t in ((d, c, a), (c, d, b))]
        flat = np.min([(unit(n) * o).sum(axis=1) for n in new for o in old], axis=0) > TURN_FLAT
        flat &= np.min([np.linalg.norm(n, axis=1) for n in new], axis=0) > TURN_LEAST
        if lying:
            side = np.sign(over_plan(at, np.stack([a, b, c], axis=1)))
            flat &= np.min([over_plan(at, np.stack(t, axis=1)) * side for t in ((d, c, a), (c, d, b))], axis=0) > 0.0
        gain = np.zeros(len(a))
        on = np.flatnonzero(fresh & flat)
        gain[on] = (
            np.abs(rock.faces((at[a[on]] + at[b[on]]) / 2.0)[1] - (deep[a[on]] + deep[b[on]]) / 2.0)
            - np.abs(rock.faces((at[c[on]] + at[d[on]]) / 2.0)[1] - (deep[c[on]] + deep[d[on]]) / 2.0))
        taken, laid, turn = np.zeros(len(tri), bool), set(), []
        for k in np.argsort(-gain, kind="stable"):
            if gain[k] <= TURN_GAIN:
                break
            if not (taken[of[one[k]]] or taken[of[other[k]]] or tuple(spread[k]) in laid):
                laid.add(tuple(spread[k]))
                taken[of[one[k]]] = taken[of[other[k]]] = True
                turn.append(k)
        if not turn:
            break
        turn = np.array(turn)
        tri[of[one[turn]]] = np.stack([d[turn], c[turn], a[turn]], axis=1)
        tri[of[other[turn]]] = np.stack([c[turn], d[turn], b[turn]], axis=1)
    return tri


def outward(f, px, py):
    """The way out into the rock at plan points, (n, 2)."""
    e = 0.25
    way = np.stack([f(px + e, py) - f(px - e, py), f(px, py + e) - f(px, py - e)], axis=1)
    return way / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)


def solid(f, px, py, way):
    """How deep the rock is behind wall points along `way`, looked for BEHIND units in: up to the middle between this hollow and the next, and
    to nothing where a built room of the storey stands there."""
    here, most, on = f(px, py), np.zeros(len(px)), np.ones(len(px), bool)
    for t in np.arange(LOOK, BEHIND + LOOK / 2.0, LOOK):
        x, y = px + way[:, 0] * t, py + way[:, 1] * t
        deep = f(x, y) - here
        on &= deep > most
        if f.built:
            most[mesh.in_built(f, x, y)] = 0.0
            on &= ~mesh.in_built(f, x, y)
        most = np.where(on, deep, most)
    return most


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)


def held_near(flat, smooth):
    """The directions `flat`, those turned farther than AWAY from `smooth` brought back to it."""
    along = (flat * smooth).sum(axis=1, keepdims=True)
    return np.where(along < AWAY, AWAY * smooth + np.sqrt(1.0 - AWAY ** 2) * unit(flat - along * smooth), flat)


def summed(keys, area):
    """The sum of the triangles' `area` over all corners of one of `keys` (n, 3), for each corner: (3 n, 3)."""
    _, which = np.unique(keys.ravel(), return_inverse=True)
    total = np.zeros((which.max() + 1, 3))
    np.add.at(total, which.reshape(-1), np.repeat(area, 3, axis=0))
    return total[which.reshape(-1)]


def areas(v, tri):
    return -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])


def packed(at, normal):
    """(points, normals, triangles) of triangles' corners one after another, equal corners made one."""
    keys = np.concatenate([np.rint(at * 4096.0), np.rint(normal * 127.0)], axis=1).astype(np.int64)
    _keys, first, which, _count = distinct(keys)
    return at[first], normal[first], which.reshape(-1, 3)


def fits(parts):
    """Whether every tile of the parts holds no more points than its 16 bit indices reach."""
    return all(len(v) <= MOST for batches in packing.tiles_of(parts).values() for v, _n, _tri in batches.values())


def held_back(f, at, tri, part, held, on):
    """How far the points `on` may go back into the rock at most: a share of the rock behind them, and of the rim that runs out from them."""
    spot, _first, of, _count = distinct(np.rint(at[on, :2] / SPOT).astype(np.int64))
    way = outward(f, *(spot * SPOT).T)
    most = np.full(len(at), np.inf)
    most[on] = solid(f, *(spot * SPOT).T, way)[of]
    way = way[of]
    if "rim" in held:
        rim = tri[part == held.index("rim")]
        for a, b in ((0, 1), (1, 2), (2, 0)):
            for p, q in ((rim[:, a], rim[:, b]), (rim[:, b], rim[:, a])):
                out = ~np.isin(q, on)
                np.minimum.at(most, p[out], np.linalg.norm(at[p[out], :2] - at[q[out], :2], axis=1))
    return way, SOLID * most[on]


def recessed(f, px, h, py):
    """What share of its light the rock loses at shell points (their height over the storey's own level): none on the faces farthest out, a
    finish's Finish.recess on the deepest, less where the rock behind is thin and the faces lie shallower for it; none away from the walls, in the
    floor's and the roof's middle and on the rock's top."""
    out = np.zeros(len(px))
    dark = np.array([fields.FINISHES[r.form].recess if strength(r) else 0.0 for r in f.members])
    if not dark.any() or f.place.plain_walls:
        return out
    off = f(px, py)
    on = np.flatnonzero((off > -WALL_IN) & (off < WALL_BACK[1]))
    share = depth_at(f, px[on], py[on], dark)
    on, share = on[share > 0.0], share[share > 0.0]
    if not len(on):
        return out
    x, y, up = px[on], py[on], h[on] - mesh.heights(f, px[on], py[on])[0]
    share = share * calm(f, x, y) * np.clip((up - FOOT) / FOOT_OVER, 0.0, 1.0) * np.clip(1.0 + off[on] / WALL_IN, 0.0, 1.0)
    share = share * np.clip((WALL_BACK[1] - off[on]) / (WALL_BACK[1] - WALL_BACK[0]), 0.0, 1.0)
    share = share * np.clip(solid(f, x, y, outward(f, x, y)) / WHOLE_ROCK, 0.0, 1.0)
    at = np.stack([x, y, h[on] + f.storey * mesh.LEVEL], axis=1)
    out[on] = share * Blocks(at).faces(at)[1]
    return out


def mineral(f, px, h, py):
    """How much lighter or darker the rock is at the middles of a wall's or a roof's triangles (their height over the storey's own level): one tone
    over each face (relief.minerals()), none where the faces end. A wall's point is read where it stood before its face was set back."""
    out = np.zeros(len(px))
    if f.place.plain_walls:
        return out
    off = f(px, py)
    roof = off < -ROOF_FROM
    on = np.flatnonzero(roof)
    if len(on):
        x, y = px[on], py[on]
        share = roofs.shares(f, x, y, -off[on])
        held = on[share > 0.0]
        if len(held):
            over = roofs.Roof(f, px[held], py[held])
            out[held] = share[share > 0.0] * over.blocks.tones(over.flat(px[held], py[held]))
    on = np.flatnonzero(~roof & (off < WALL_BACK[1]))
    if len(on):
        depth = depth_at(f, px[on], py[on]) * calm(f, px[on], py[on])
        on, depth = on[depth > 0.0], depth[depth > 0.0]
    if len(on):
        x, y = px[on], py[on]
        share = np.clip((h[on] - mesh.heights(f, x, y)[0] - FOOT) / FOOT_OVER, 0.0, 1.0)
        way = outward(f, x, y)
        most = SOLID * solid(f, x, y, way)
        at = np.stack([x, y, h[on] + f.storey * mesh.LEVEL], axis=1)
        rock, stood = Blocks(at), at.copy()
        for _ in range(BACKS):
            stood[:, :2] = at[:, :2] - way * (np.minimum(depth * rock.faces(stood)[1], most) * share)[:, None]
        out[on] = rock.tones(stood) * share * np.clip(depth / DEEP_LIT, 0.0, 1.0)
    return out


class Ceiling(NamedTuple):
    """A storey's mesh with its ceiling cut along the faces of its roof (ceiling()): the points, the triangles, the triangle each was cut from,
    which were laid the other way, which lie on faces, the face of each, and how sharp the faces are at each point."""
    at: np.ndarray
    tri: np.ndarray
    of: np.ndarray
    laid: np.ndarray
    faced: np.ndarray
    face: np.ndarray
    kept: np.ndarray


def ceiling(f, at, tri, on):
    """The storey's mesh with the edges of its ceiling, the triangles `on`, split along the faces of the roof (roofs.Roof), every new point at
    the roof's height there. The ceiling's outer edge and the rims of its openings, which other pieces meet, stay as they are."""
    none = np.zeros(len(tri), bool)
    out = Ceiling(at, tri, np.arange(len(tri)), none, none, np.full(len(tri), -1), np.zeros(len(at)))
    if not on.any():
        return out
    held, plain, share = np.unique(tri[on]), at.copy(), np.zeros(len(at))
    x, y = at[held, 0], at[held, 1]
    share[held] = roofs.shares(f, x, y, -f(x, y))
    on = on & (share[tri] > 0.0).any(axis=1)
    if not on.any():
        return out
    roof = roofs.Roof(f, at[:, 0], at[:, 1])
    plain[held, 2] -= mesh.risen(f, x, y)
    _rims, still = whole_edges(plain, tri[on])
    free = np.zeros(len(at), bool)
    free[tri[on].ravel()] = True
    free[tri[~on].ravel()] = free[still.ravel()] = False
    stand = snapped(roof, plain, tri, on, free, still)
    kept = (unturned(plain, tri[on], stand[:, :2] - plain[:, :2]) != 0.0).any(axis=1)
    made, cut_tri, of = split(roof, np.where(kept[:, None], stand, plain), tri, on, still)
    turned = turned_edges(roof, made, cut_tri, np.where(on[of], 0, -1), lying=True)
    new = np.ones(len(made), bool)
    new[:len(at)] = (made[:len(at)] != plain).any(axis=1)
    where = np.flatnonzero(new)
    x, y = made[where, 0], made[where, 1]
    made[where, 2] += mesh.risen(f, x, y)
    made[:len(at)][~new[:len(at)]] = at[~new[:len(at)]]
    kept, held = np.zeros(len(made)), np.unique(turned[on[of]])
    x, y = made[held, 0], made[held, 1]
    kept[held] = roofs.shares(f, x, y, -f(x, y))
    middle, face = made[turned[on[of]]].mean(axis=1), np.full(len(turned), -1)
    face[on[of]] = roof.faces(middle)[0]
    return Ceiling(made, turned, of, (turned != cut_tri).any(axis=1), on[of], face, kept)


def cut(f, parts):
    """`parts`, the finished mesh of a storey {name: (points, normals, triangles)}, with the faces cut into its walls."""
    held = [name for name in parts if len(parts[name][2])]
    if f.place.plain_walls or not any(strength(r) or roof_strength(r) for r in f.members) or not any(name in WALLS for name in held):
        return parts
    from bake.tiles import pack
    points = np.concatenate([parts[name][0] for name in held])
    base = np.cumsum([0] + [len(parts[name][0]) for name in held])
    corner = np.concatenate([np.asarray(parts[name][2]).reshape(-1, 3) + base[k] for k, name in enumerate(held)])
    part = np.repeat(np.arange(len(held)), [len(parts[name][2]) for name in held])
    _keys, first, weld, _count = distinct(np.rint(points * pack.QUANTUM).astype(np.int64))
    whole = weld.reshape(-1)[corner]
    at = np.stack([points[first, 0], -points[first, 2], points[first, 1]], axis=1)
    on_wall = np.array([name in WALLS for name in held])
    deep = depth_at(f, at[:, 0], at[:, 1]) * calm(f, at[:, 0], at[:, 1])
    cuttable = on_wall[part] & (deep[whole] > 0.0).any(axis=1)
    floored = part == (held.index("floor") if "floor" in held else -1)
    level = f.storey * mesh.LEVEL
    at[:, 2] += level
    rock, was = Blocks(at), at.copy()
    free = deep > 0.0
    free[whole[~cuttable].ravel()] = False
    rims, still = whole_edges(at, whole[np.isin(part, [k for k, name in enumerate(held) if name in mesh.HOLLOW])])
    free[still.ravel()] = False
    edges = distinct(np.sort(np.concatenate([whole[:, [0, 1]], whole[:, [1, 2]], whole[:, [2, 0]]]), axis=1))[0]
    ground_edges = edges[np.isin(edges, whole[floored]).all(axis=1)]
    still = np.concatenate([still, ground_edges, edges[(deep[edges] == 0.0).all(axis=1)]])
    at, tri, of = split(rock, snapped(rock, at, whole, cuttable, free, still), whole, cuttable, still)
    plain = tri
    tri = turned_edges(rock, at, tri, np.where(cuttable[of], part[of], -1))
    laid = (tri != plain).any(axis=1)
    sky = ceiling(f, at, tri, part[of] == (held.index("ceiling") if "ceiling" in held else -1))
    at, tri, laid, of = sky.at, sky.tri, sky.laid | laid[sky.of], of[sky.of]
    if not (cuttable.any() or sky.faced.any()):
        return parts
    middles = at[tri].mean(axis=1)
    on = np.unique(tri[cuttable[of]])
    way, most = held_back(f, at, tri, part[of], held, on)
    ground = mesh.heights(f, at[on, 0], at[on, 1])[0] + level
    share = calm(f, at[on, 0], at[on, 1]) * np.clip((at[on, 2] - ground - FOOT) / FOOT_OVER, 0.0, 1.0)
    share[np.isin(on, tri[floored[of]])] = 0.0
    share[np.isin(on, rims)] = 0.0
    depth = depth_at(f, at[on, 0], at[on, 1])
    back = np.minimum(depth * rock.faces(at[on])[1], most) * share
    move = np.zeros((len(at), 2))
    move[on] = way * back[:, None]
    move = unturned(at, tri[part[of] == held.index("ceiling")], move) if "ceiling" in held else move
    back = np.where((move[on] != 0.0).any(axis=1), back, 0.0)
    at[:, :2] += move
    kept = np.zeros(len(at))
    kept[on] = share * np.clip(depth / DEEP_LIT, 0.0, 1.0)
    v = np.stack([at[:, 0], at[:, 2] - level, -at[:, 1]], axis=1)
    moved = np.zeros(len(at), bool)
    moved[on] = back > 0.0
    moved[:len(first)] |= (np.abs(at[:len(first)] - was) > 1e-9).any(axis=1)
    changed = np.bincount(of, minlength=len(whole))[of] > 1
    changed |= moved[tri].any(axis=1) | laid | sky.faced
    area, walled = areas(v, tri), on_wall[part[of]]
    face = np.unique(np.where(sky.faced, 2 * sky.face + 1, 2 * rock.faces(middles)[0]), return_inverse=True)[1].reshape(-1)
    speck = (np.bincount(face, np.linalg.norm(area, axis=1) / 2.0) < SPECK)[face]
    normals, weld = np.concatenate([parts[name][1] for name in held]), weld.reshape(-1)
    owner = np.repeat(np.arange(len(held)), [len(parts[name][0]) for name in held])

    def lit(blunt):
        out = dict(parts)
        for k, name in enumerate(held):
            here = part[of] == k
            new = here & changed
            if not new.any():
                continue
            group = np.flatnonzero(walled) if on_wall[k] else np.flatnonzero(here)
            own, were = on_wall[owner] if on_wall[k] else owner == k, np.zeros((len(at), 3))
            np.add.at(were, weld[own], normals[own])
            smooth = unit(summed(tri[group], area[group]))
            sharp, fixed = (kept, ~moved) if on_wall[k] else (sky.kept, ~moved & (sky.kept == 0.0))
            if on_wall[k] or name == "ceiling":
                flat = unit(summed(np.stack([tri[group], np.repeat(face[group][:, None], 3, axis=1)], axis=2).reshape(-1, 2) @ [len(tri), 1], area[group]))
                flat = held_near(flat, smooth)
                flat = np.where(((flat * smooth).sum(axis=1) > blunt)[:, None] | np.repeat(speck[group], 3)[:, None], smooth, flat)
                smooth = unit(smooth + (flat - smooth) * np.clip(sharp[tri[group]].ravel() / FLAT_FROM, 0.0, 1.0)[:, None])
            still = fixed[tri[group]].ravel() & (np.linalg.norm(were[tri[group]].reshape(-1, 3), axis=1) > 0.1)
            smooth[still] = unit(were[tri[group]].reshape(-1, 3)[still])
            mine = np.repeat(new[group], 3)
            made, normal, index = packed(v[tri[new]].reshape(-1, 3), smooth[mine])
            points_were, normals_were, _tri = parts[name]
            used, rest = np.unique(corner[of[here & ~changed]] - base[k], return_inverse=True)
            out[name] = (np.concatenate([points_were[used], made]), np.concatenate([normals_were[used], normal]),
                         np.concatenate([rest.reshape(-1, 3), index + len(used)]))
        return out

    for blunt in BLUNT:
        out = lit(blunt)
        if fits(out):
            return out
    raise ValueError("the walls of %s, storey %d, hold more points than a tile takes" % (f.place.frame, f.storey))
