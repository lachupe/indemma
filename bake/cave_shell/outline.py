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
