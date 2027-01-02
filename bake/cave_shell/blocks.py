"""Rock cut by tools: the walls of rough and tool-cut rooms broken into flat faces, large and small, set back into the rock.

It works on a storey's finished mesh (cut()): an edge of a wall that runs from one face onto the next is split either side of the line
between them, so the step falls where the faces meet and not where the wall's grid runs, and every point goes back into the rock as far as
its face lies. Nothing comes out into the hollow, so no way narrows. Rooms whose rock is natural, or smooth by their words, keep their mesh
as it was (strength())."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import isles, mesh, openings, outline, packing, pits, tone
from bake.cave_shell.distinct import distinct
from bake.shared.noise import cell_hash, value_noise

WALLS = ("walls", "walls_high")
BARE = ("", "hewn", *tone.ROCKS.values())
SIZES = (np.array([3.4, 3.4, 2.6]), np.array([1.9, 1.9, 1.4]))   # units from one large block to the next, and from one small one, along and up
STANDS = (1.0, 0.55)      # share of the places of each size where a block stands
OUT = ((0.0, 0.8), (0.3, 1.0))   # how far a block of each size stands out of the deepest rock, least and most, a share of the depth
HALF = ((0.42, 0.72), (0.34, 0.58))   # a block's half size as a share of SIZES, least and most
JITTER = 0.7
TILT = 0.14               # how far a block's face leans, a share of the depth a unit along it, at most
SIDE = 0.4                # units over which a block's side falls the whole depth
SHORT = 0.16              # units an edge stays whole under
THIN = 0.08               # units of a triangle's height under which its edges stay whole
BEND = 0.08               # share of the depth a point must stand off the straight edge it splits
CLOSE = 0.05              # units two points of a split wall stay apart at least
SNAP = 0.3                # share of a point's shortest edge it may move to stand on the line between two faces
FOOT, FOOT_OVER = 0.05, 0.45   # units over the ground where the faces begin, and over which they reach their depth
OPENING_NEAR, OPENING_OVER = 1.0, 1.0
SPOT = 0.25               # units from one spot the rock behind the walls is read at to the next
BEHIND, LOOK = 1.6, 0.2   # units behind a wall its rock is looked at, and between the looks
OWN_OVER = 1.5            # units past the middle between a room with faces and one without over which they reach their depth
SOLID = 0.45              # share of the rock behind a wall its faces may take
PASSES = 5
TURNS, TURN_GAIN, TURN_FLAT, TURN_LEAST = 4, 0.06, 0.6, 0.01   # rounds of turned_edges(), and what a turned edge must gain and keep
BLUNT = (0.97, 0.9, 0.8, 0.6, -1.0)   # cosine of the turn between a face and the wall's smooth light over which no edge is drawn sharp: the
                          # first, or in a storey whose tiles would hold too many points the next that fits; the shape stays the same
MOST = 0xFFFF             # points a tile's batch holds
DEEP_LIT = 0.2            # units deep faces may be cut from which they are lit whole
FLAT_FROM = 0.4           # share of its depth from which a face is lit flat, its edges sharp
NEIGHBOURS = np.array(list(np.ndindex(3, 3, 3))) - 1


def turned(yaw, pitch):
    c, s, u, w = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    return np.array([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]]) @ np.array([[1.0, 0.0, 0.0], [0.0, u, -w], [0.0, w, u]])


LATTICE = turned(0.61, 0.13)


def strength(room):
    """How deep the faces of a room's rock are cut: its finish's Finish.block, none where its walls are no bare rock (tone.surface_of())
    or its words make them smooth (tone.mark_of_text())."""
    if tone.surface_of(room) not in BARE or tone.mark_of_text(room.name, room.desc) == "smooth":
        return 0.0
    return mesh.fields.FINISHES[room.form].block


class Blocks:
    """The blocks standing in the rock round the points `at` (x, y, height): a jittered lattice of large ones and one of small ones, each a
    box with a leaning face and falling sides. The rock's surface is the one that stands out farthest."""

    def __init__(self, at):
        self.rows = []
        q = at @ LATTICE
        for k, size in enumerate(SIZES):
            low = np.floor(q.min(axis=0) / size).astype(np.int64) - 3
            span = np.floor(q.max(axis=0) / size).astype(np.int64) + 4 - low
            cell = np.stack(np.unravel_index(np.arange(span.prod()), span), axis=1) + low
            pick = np.stack([cell_hash(cell[:, 0], cell[:, 1], cell[:, 2] * 32 + k * 16 + n) for n in range(11)], axis=1)
            out = OUT[k][0] + (OUT[k][1] - OUT[k][0]) * pick[:, 0]
            half = (HALF[k][0] + (HALF[k][1] - HALF[k][0]) * pick[:, 1:4]) * size
            self.rows.append((size, low, span, np.where(pick[:, 4] < STANDS[k], out, -9.0), (cell + 0.5 + JITTER * (pick[:, 5:8] - 0.5)) * size, half,
                              (pick[:, 8:11] - 0.5) * 2.0 * TILT))

    def faces(self, at):
        """(the face each of the points lies on, how deep it lies there: 0 the farthest out, 1 the deepest)."""
        q = at @ LATTICE
        q = q + 0.7 * (np.stack([value_noise(q[:, 1] / 5.3 + 4.1, q[:, 2] / 4.1), value_noise(q[:, 2] / 4.3 - 8.2, q[:, 0] / 5.1),
                                 value_noise(q[:, 0] / 4.7, q[:, 1] / 5.9 + 2.7)], axis=1) - 0.5)
        best, face = np.full(len(q), -np.inf), np.zeros(len(q), np.int64)
        for k, (size, low, span, out, middle, half, lean) in enumerate(self.rows):
            base = np.floor(q / size).astype(np.int64) - low
            for step in NEIGHBOURS:
                i, j, h = (base + step).T
                of = (i * span[1] + j) * span[2] + h
                off = q - middle[of]
                past = np.abs(off) - half[of]
                axis = np.argmax(past, axis=1)
                over = past[np.arange(len(q)), axis]
                stands = out[of] + (off * lean[of]).sum(axis=1) - np.maximum(over, 0.0) / SIDE
                side = np.where(over > 0.0, 1 + 2 * axis + (off[np.arange(len(q)), axis] > 0.0), 0)
                closer = stands > best
                best = np.where(closer, stands, best)
                face = np.where(closer, (of * 7 + side) * 2 + k, face)
        return face, 1.0 - np.clip(best, 0.0, 1.0)

    def crossing(self, p, q, own):
        """Units from `p` toward `q` at which the face `own` of `p` ends."""
        lo, hi = np.zeros(len(p)), np.ones(len(p))
        for _ in range(6):
            mid = (lo + hi) / 2.0
            still = self.faces(p + (q - p) * mid[:, None])[0] == own
            lo, hi = np.where(still, mid, lo), np.where(still, hi, mid)
        return (lo + hi) / 2.0 * np.linalg.norm(q - p, axis=1)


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


def turned_edges(rock, at, tri, part):
    """`tri` with the edges between two triangles of one `part` (-1: left alone) laid the other way over their four corners where that lies
    closer to the faces: a side's foot and head run along it instead of from tooth to tooth."""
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
        gain = np.zeros(len(a))
        on = np.flatnonzero(fresh & flat)
        gain[on] = [0.0] * len(on) if not len(on) else (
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


def calm(f, px, py, over=OPENING_OVER):
    """How much of the faces' depth is kept at plan points, 0 to 1: none by an opening, a way's end, a shaft or a pit, whose edges other
    pieces meet."""
    lines = [*getattr(f, "openings", []), *getattr(f, "unwalled", []), *getattr(f, "way_ends", [])]
    lines += [side for side, _windows, _half in getattr(f, "necks", [])]
    lines += [side for _step, side, _built, _ways in mesh.fields.closing_rows(f.place, f.storey)] + mesh.open_mouths.lines(f)
    near = np.minimum(np.abs(f.shaft(px, py)), np.abs(pits.off(f, px, py)))
    if lines:
        near = np.minimum(near, f.near_lines(px, py, lines))
    return np.clip((near - OPENING_NEAR) / over, 0.0, 1.0) * openings.calm(isles.of(f), px, py)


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


def depth_at(f, px, py, told=None, over=OWN_OVER):
    """How deep faces may be cut at plan points: the nearest rooms' strength(), blended over a few units, and none where a room without faces
    lies as near as one with them, coming in over `over` from there. `told`: a number a room in place of strength()."""
    deep = np.array([strength(r) for r in f.members]) if told is None else told

    def share(x, y):
        apart = f.apart(x, y)
        weights = f.weights(x, y)
        cut = np.min(apart[deep > 0.0], axis=0)
        plain = np.min(apart[deep == 0.0], axis=0) if (deep == 0.0).any() else np.full(len(x), np.inf)
        return (weights * deep[:, None]).sum(axis=0) / weights.sum(axis=0) * np.clip((plain - cut) / over, 0.0, 1.0)
    return mesh.fields.in_blocks(share, px, py)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)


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


def heavy(parts, share=1.0):
    """[(tile, batch)] of the parts that hold more points than `share` of what their 16 bit indices reach."""
    return [(tile, batch) for tile, batches in packing.tiles_of(parts).items() for batch, (v, _n, _tri) in batches.items() if len(v) > share * MOST]


def fits(parts):
    return not heavy(parts)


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


def cut(f, parts):
    """`parts`, the finished mesh of a storey {name: (points, normals, triangles)}, with the faces cut into its walls."""
    held = [name for name in parts if len(parts[name][2])]
    if f.place.plain_walls or not any(strength(r) for r in f.members) or not any(name in WALLS for name in held):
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
    if not cuttable.any():
        return parts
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
    middles = at[tri].mean(axis=1)
    on = np.unique(tri[cuttable[of]])
    way, most = held_back(f, at, tri, part[of], held, on)
    ground = mesh.heights(f, at[on, 0], at[on, 1])[0] + level
    share = calm(f, at[on, 0], at[on, 1]) * np.clip((at[on, 2] - ground - FOOT) / FOOT_OVER, 0.0, 1.0)
    share[np.isin(on, tri[floored[of]])] = 0.0
    share[np.isin(on, rims)] = 0.0
    depth = depth_at(f, at[on, 0], at[on, 1])
    back = np.minimum(depth * rock.faces(at[on])[1], most) * share
    at[on, :2] += way * back[:, None]
    kept = np.zeros(len(at))
    kept[on] = share * np.clip(depth / DEEP_LIT, 0.0, 1.0)
    v = np.stack([at[:, 0], at[:, 2] - level, -at[:, 1]], axis=1)
    moved = np.zeros(len(at), bool)
    moved[on] = back > 0.0
    moved[:len(first)] |= (np.abs(at[:len(first)] - was) > 1e-9).any(axis=1)
    changed = np.bincount(of, minlength=len(whole))[of] > 1
    changed |= moved[tri].any(axis=1) | (tri != plain).any(axis=1)
    area, walled = areas(v, tri), on_wall[part[of]]
    face = np.unique(rock.faces(middles)[0], return_inverse=True)[1].reshape(-1)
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
            if on_wall[k]:
                flat = unit(summed(np.stack([tri[group], np.repeat(face[group][:, None], 3, axis=1)], axis=2).reshape(-1, 2) @ [len(tri), 1], area[group]))
                flat = np.where(((flat * smooth).sum(axis=1) > blunt)[:, None], smooth, flat)
                smooth = unit(smooth + (flat - smooth) * np.clip(kept[tri[group]].ravel() / FLAT_FROM, 0.0, 1.0)[:, None])
            still = ~moved[tri[group]].ravel() & (np.linalg.norm(were[tri[group]].reshape(-1, 3), axis=1) > 0.1)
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
