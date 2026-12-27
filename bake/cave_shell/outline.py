"""The zero line of a field as closed loops of plan points: marching squares, an even spacing, a light smoothing."""
from __future__ import annotations

import numpy as np

from bake.cave_shell.distinct import distinct


def outline(xs, ys, f):
    """The zero lines of `f` (rows ys, columns xs) as closed loops of plan points."""
    ny, nx = f.shape
    def point(key):
        kind, i, j = key
        if kind == "h":   # between (i, j) and (i + 1, j)
            a, b = f[j, i], f[j, i + 1]
            t = a / (a - b)
            return (xs[i] + t * (xs[i + 1] - xs[i]), ys[j])
        a, b = f[j, i], f[j + 1, i]
        t = a / (a - b)
        return (xs[i], ys[j] + t * (ys[j + 1] - ys[j]))
    links = {}
    def link(a, b):
        links.setdefault(a, []).append(b)
        links.setdefault(b, []).append(a)
    inside = f < 0
    for j in range(ny - 1):
        for i in range(nx - 1):
            c = (inside[j, i], inside[j, i + 1], inside[j + 1, i + 1], inside[j + 1, i])
            if all(c) or not any(c):
                continue
            s, e, n, w = ("h", i, j), ("v", i + 1, j), ("h", i, j + 1), ("v", i, j)
            cut = []
            for k0, (ea, ca, cb) in enumerate(((s, 0, 1), (e, 1, 2), (n, 2, 3), (w, 3, 0))):
                if c[ca] != c[cb]:
                    cut.append(ea)
            if len(cut) == 2:
                link(cut[0], cut[1])
            else:   # a saddle: the middle decides
                mid = (f[j, i] + f[j, i + 1] + f[j + 1, i] + f[j + 1, i + 1]) / 4 < 0
                if mid == c[0]:
                    link(s, e); link(n, w)
                else:
                    link(s, w); link(e, n)
    loops, done = [], set()
    for startk in links:
        if startk in done:
            continue
        loop, prev, cur = [], None, startk
        while cur not in done:
            done.add(cur)
            loop.append(point(cur))
            nxt = [q for q in links[cur] if q != prev and q not in done]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
        if len(loop) > 8:
            loops.append(np.array(loop))
    return loops


def resample(loop, spacing):
    closed = np.vstack([loop, loop[:1]])
    seg = np.hypot(*np.diff(closed, axis=0).T)
    s = np.concatenate([[0], np.cumsum(seg)])
    n = max(8, int(s[-1] / spacing))
    t = np.linspace(0, s[-1], n, endpoint=False)
    return np.stack([np.interp(t, s, closed[:, 0]), np.interp(t, s, closed[:, 1])], axis=1)


def smooth(loop, times=3):
    for _ in range(times):
        loop = 0.5 * loop + 0.25 * (np.roll(loop, 1, 0) + np.roll(loop, -1, 0))
    return loop


CLAMP = 0.15    # share of a grid edge its crossing keeps off either end: no sliver of a cell, no two outline points run together


def cells(xs, ys, f):
    """The hollow `f` < 0 (rows ys, columns xs) cut to its zero line on the grid (FIX.796 step 3): (points, triangles, cells, loops).
    `points` [(x, y)]: the grid points inside, then one point on each grid edge the line crosses; `triangles` the cells' inside parts, wound
    counterclockwise in plan; `cells` [(row, column)] the cell of each; `loops` [indices into points] the closed lines, the hollow on their
    left. The line's points are the triangles' outer edge, so that a wall standing on a loop shares it by index. `f` is read as rock along the
    grid's border, so every line closes."""
    f = np.array(f, float)
    f[[0, -1], :] = np.maximum(f[[0, -1], :], 1.0)
    f[:, [0, -1]] = np.maximum(f[:, [0, -1]], 1.0)
    ny, nx = f.shape
    X, Y = np.meshgrid(xs, ys)
    inside = f < 0
    corner = -np.ones((ny, nx), np.int64)
    corner[inside] = np.arange(int(inside.sum()))
    pts = [np.stack([X[inside], Y[inside]], axis=1)]
    at = int(inside.sum())
    a, b = f[:, :-1], f[:, 1:]
    cut_h = inside[:, :-1] != inside[:, 1:]                # between (j, i) and (j, i + 1)
    t = np.clip(a / np.where(cut_h, a - b, 1.0), CLAMP, 1.0 - CLAMP)
    h_id = -np.ones((ny, nx - 1), np.int64)
    h_id[cut_h] = at + np.arange(int(cut_h.sum()))
    at += int(cut_h.sum())
    pts.append(np.stack([(X[:, :-1] + t * (X[:, 1:] - X[:, :-1]))[cut_h], Y[:, :-1][cut_h]], axis=1))
    a, b = f[:-1, :], f[1:, :]
    cut_v = inside[:-1, :] != inside[1:, :]                # between (j, i) and (j + 1, i)
    t = np.clip(a / np.where(cut_v, a - b, 1.0), CLAMP, 1.0 - CLAMP)
    v_id = -np.ones((ny - 1, nx), np.int64)
    v_id[cut_v] = at + np.arange(int(cut_v.sum()))
    pts.append(np.stack([X[:-1, :][cut_v], (Y[:-1, :] + t * (Y[1:, :] - Y[:-1, :]))[cut_v]], axis=1))
    pts = np.concatenate(pts)
    full = inside[:-1, :-1] & inside[:-1, 1:] & inside[1:, 1:] & inside[1:, :-1]
    j, i = np.nonzero(full)
    c0, c1, c2, c3 = corner[j, i], corner[j, i + 1], corner[j + 1, i + 1], corner[j + 1, i]
    tris = [np.stack([c0, c1, c2, c0, c2, c3], axis=1).reshape(-1, 3)]
    where = [np.repeat(np.stack([j, i], axis=1), 2, axis=0)]
    some = inside[:-1, :-1] | inside[:-1, 1:] | inside[1:, 1:] | inside[1:, :-1]
    nxt = {}
    extra, extra_at = [], []
    for j, i in zip(*np.nonzero(some & ~full)):
        ins = (inside[j, i], inside[j, i + 1], inside[j + 1, i + 1], inside[j + 1, i])
        ring = [(corner[j, i], ins[0], False), (h_id[j, i], ins[0] != ins[1], True), (corner[j, i + 1], ins[1], False),
                (v_id[j, i + 1], ins[1] != ins[2], True), (corner[j + 1, i + 1], ins[2], False), (h_id[j + 1, i], ins[2] != ins[3], True),
                (corner[j + 1, i], ins[3], False), (v_id[j, i], ins[3] != ins[0], True)]
        polys = []
        if ins[0] == ins[2] and ins[1] == ins[3]:          # a saddle: the middle decides
            if (f[j, i] + f[j, i + 1] + f[j + 1, i + 1] + f[j + 1, i]) / 4 < 0:
                polys.append([(k, cross) for k, on, cross in ring if on])
            else:
                for c in range(0, 8, 2):
                    if ring[c][1]:
                        polys.append([(ring[c - 1][0], True), (ring[c][0], False), (ring[c + 1][0], True)])
        else:
            polys.append([(k, cross) for k, on, cross in ring if on])
        for poly in polys:
            ids = [k for k, _ in poly]
            for m in range(1, len(ids) - 1):
                extra.append((ids[0], ids[m], ids[m + 1]))
                extra_at.append((j, i))
            for m in range(len(poly)):
                (p, pc), (q, qc) = poly[m], poly[(m + 1) % len(poly)]
                if pc and qc:
                    nxt[int(p)] = int(q)
    if extra:
        tris.append(np.array(extra, np.int64))
        where.append(np.array(extra_at, np.int64))
    loops, done = [], set()
    for start in nxt:
        if start in done:
            continue
        loop, k = [], start
        while k not in done:
            done.add(k)
            loop.append(k)
            k = nxt[k]
        loops.append(np.array(loop, np.int64))
    return pts, np.concatenate(tris), np.concatenate(where), loops


def drawn(field, corner, size, px, py):
    """What cells() makes of a `field`(x, y) at plan points, of any shape, below 0 in its hollow: read at the points of its grid alone, `size`
    apart from `corner`, and straight between them, a saddle's middle deciding. Rock too thin for the grid is not there."""
    across, up = (np.asarray(px, float) - corner[0]) / size, (np.asarray(py, float) - corner[1]) / size
    i, j = np.floor(across).astype(int), np.floor(up).astype(int)
    first, low = i.min(), j.min()
    X, Y = np.meshgrid(np.arange(first, i.max() + 2), np.arange(low, j.max() + 2))
    held = np.asarray(field(corner[0] + size * X.ravel(), corner[1] + size * Y.ravel())).reshape(X.shape)
    a, b = held[j - low, i - first], held[j - low, i - first + 1]
    c, d = held[j - low + 1, i - first + 1], held[j - low + 1, i - first]
    p, q, middle = across - i - 0.5, up - j - 0.5, (a + b + c + d) / 4.0
    east, north = np.where(p < 0.0, a + d, b + c) / 2.0, np.where(q < 0.0, a + b, c + d) / 2.0
    sideways = middle + 2.0 * np.abs(p) * (east - middle) + q * np.where(p < 0.0, d - a, c - b)
    upright = middle + 2.0 * np.abs(q) * (north - middle) + p * np.where(q < 0.0, b - a, c - d)
    return np.where(np.abs(p) >= np.abs(q), sideways, upright)


def split(pts, tri, cell, loops, wanted):
    """cells()' mesh with every edge `wanted`(middle x, middle y, length) asks for cut in two: (points, triangles, cells, loops, parents
    [(a, b)] of each point added). An edge is cut for both its triangles at once, so the mesh stays whole; a cut edge of a loop puts its
    middle into the loop."""
    first = len(pts)
    if not len(tri):
        return pts, tri, cell, loops, np.zeros((0, 2), np.int64)
    edges = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    edges, _first, back, _count = distinct(edges)
    middle = (pts[edges[:, 0]] + pts[edges[:, 1]]) / 2.0
    cut = wanted(middle[:, 0], middle[:, 1], np.hypot(*(pts[edges[:, 0]] - pts[edges[:, 1]]).T))
    if not cut.any():
        return pts, tri, cell, loops, np.zeros((0, 2), np.int64)
    number = np.full(len(edges), -1, np.int64)
    number[cut] = first + np.arange(int(cut.sum()))
    sides = number[back.reshape(-1)].reshape(3, -1).T
    out, where = [tri[(sides < 0).all(axis=1)]], [cell[(sides < 0).all(axis=1)]]
    touched = (sides >= 0).any(axis=1)
    for t, at, mids in zip(tri[touched], cell[touched], sides[touched], strict=True):
        made = split_one(t.tolist(), mids.tolist())
        out.append(np.array(made, np.int64))
        where.append(np.repeat(at[None, :], len(made), axis=0))
    at_edge = {(int(a), int(b)): int(k) for (a, b), k in zip(edges[cut], number[cut], strict=True)}
    grown = []
    for ids in loops:
        ring = []
        for a, b in zip(ids.tolist(), np.roll(ids, -1).tolist(), strict=True):
            ring.append(a)
            k = at_edge.get((min(a, b), max(a, b)))
            if k is not None:
                ring.append(k)
        grown.append(np.array(ring, np.int64))
    return np.concatenate([pts, middle[cut]]), np.concatenate(out), np.concatenate(where), grown, edges[cut]


def split_one(corners, middles):
    """The triangles of one triangle whose sides (0 1), (1 2), (2 0) are cut at `middles` (-1: whole), wound as it was."""
    count = sum(m >= 0 for m in middles)
    a, b, c = corners
    ab, bc, ca = middles
    if count == 3:
        return [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    while ab < 0 or (count == 2 and bc < 0):
        a, b, c, ab, bc, ca = b, c, a, bc, ca, ab
    if count == 1:
        return [(a, ab, c), (ab, b, c)]
    return [(ab, b, bc), (a, ab, bc), (a, bc, c)]


def onto_line(tri, along, off, close):
    """Those of the points `close` that can all move square onto a line and leave every triangle the way round it was: `along` and `off` are
    the points' places along the line and beside it."""
    def turn(beside):
        x, y = along[tri], beside[tri]
        return (x[:, 1] - x[:, 0]) * (y[:, 2] - y[:, 0]) - (y[:, 1] - y[:, 0]) * (x[:, 2] - x[:, 0])

    was = turn(off)
    while len(close):
        beside = off.copy()
        beside[close] = 0.0
        spoilt = turn(beside) * was <= 0.0
        held = np.isin(close, tri[spoilt & np.isin(tri, close).any(axis=1)])
        if not held.any():
            break
        close = close[~held]
    return close


def slit(pts, tri, start, end, fixed):
    """cells()' mesh cut along the straight line between its points `start` and `end`: (points, triangles, the triangle each was cut from,
    the line's points in order). A point the line passes within CLAMP of an edge's length moves onto it, unless `fixed`; any other edge it
    crosses gets a point there."""
    a = pts[start]
    size = float(np.hypot(*(pts[end] - a)))
    way = (pts[end] - a) / size
    along = (pts - a) @ way
    off = (pts[:, 1] - a[1]) * way[0] - (pts[:, 0] - a[0]) * way[1]
    off[np.abs(off) < 1e-9 * size] = 0.0
    off[[start, end]] = 0.0
    edges = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    edges, _first, back, _count = distinct(edges)

    def crossing():
        u, v = off[edges[:, 0]], off[edges[:, 1]]
        over = u * v < 0.0
        t = u / np.where(over, u - v, 1.0)
        at = along[edges[:, 0]] + t * (along[edges[:, 1]] - along[edges[:, 0]])
        return over & (at > 0.0) & (at < size), t, at

    cut, t, _at = crossing()
    close = np.concatenate([edges[cut & (t < CLAMP), 0], edges[cut & (t > 1.0 - CLAMP), 1]])
    off[onto_line(tri, along, off, np.unique(close[~fixed[close] & (along[close] > 0.0) & (along[close] < size)]))] = 0.0
    pts = pts.copy()
    onto = np.flatnonzero((off == 0.0) & (along > 0.0) & (along < size) & ~fixed)
    pts[onto] = a + along[onto][:, None] * way
    cut, _t, at = crossing()
    number = np.full(len(edges), -1, np.int64)
    number[cut] = len(pts) + np.arange(int(cut.sum()))
    sides = number[back.reshape(-1)].reshape(3, -1).T
    whole = (sides < 0).all(axis=1)
    out, parents = [tri[whole]], [np.flatnonzero(whole)]
    for k in np.flatnonzero(~whole):
        made = split_one(tri[k].tolist(), sides[k].tolist())
        out.append(np.array(made, np.int64))
        parents.append(np.full(len(made), k))
    ids = np.concatenate([[start, end], onto, number[cut]])
    places = np.concatenate([[0.0, size], along[onto], at[cut]])
    return np.concatenate([pts, a + at[cut][:, None] * way]), np.concatenate(out), np.concatenate(parents), ids[np.argsort(places)]
