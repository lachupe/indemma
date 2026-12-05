"""The zero line of a field as closed loops of plan points: marching squares, an even spacing, a light smoothing."""
from __future__ import annotations

import numpy as np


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
