"""The build-up at the foot of what grows from a cave's floor. A stalagmite is the floor's own stone risen, so the ground swells into it and darkens in
the crease round it: there is no line where a placed thing would meet the ground. An apron: (x, y, reach, height, core), in plan units."""
from __future__ import annotations

import numpy as np

from bake.shared.noise import value_noise

CELL = 8.0            # units of the buckets aprons are looked up in
CREASE_WIDE = 0.6     # how far from a piece's foot its crease fades
CREASE_DARK = 0.45


def _each(f, X, Y, pick):
    """`pick(apron, x, y)` over the points near each of f's aprons, the largest value kept at each point; zeros where none reaches."""
    out = np.zeros(np.shape(X))
    aprons = getattr(f, "aprons", ())
    if not aprons:
        return out
    x, y = np.ravel(X), np.ravel(Y)
    flat = np.zeros(x.shape)
    cx, cy = np.floor(x / CELL).astype(np.int64), np.floor(y / CELL).astype(np.int64)
    code = cx * 2000003 + cy
    order = np.argsort(code, kind="stable")
    starts = np.flatnonzero(np.r_[True, code[order][1:] != code[order][:-1]])
    near = {}
    for a in aprons:
        for i in range(int(np.floor((a[0] - a[2] * 1.3) / CELL)), int(np.floor((a[0] + a[2] * 1.3) / CELL)) + 1):
            for j in range(int(np.floor((a[1] - a[2] * 1.3) / CELL)), int(np.floor((a[1] + a[2] * 1.3) / CELL)) + 1):
                near.setdefault(i * 2000003 + j, []).append(a)
    for at, end in zip(starts, np.r_[starts[1:], len(order)]):
        group = order[at:end]
        for a in near.get(int(code[group[0]]), ()):
            flat[group] = np.maximum(flat[group], pick(a, x[group], y[group]))
    return flat.reshape(np.shape(X))


def height(f, X, Y):
    """How far the floor swells at (X, Y). Its edge wanders, so that no apron is a circle."""
    def swell(a, x, y):
        d = np.hypot(x - a[0], y - a[1])
        wander = 0.72 + 0.56 * value_noise(x / 1.4 + a[0], y / 1.4 + a[1])
        t = np.clip(1.0 - d / (a[2] * wander), 0.0, 1.0)
        return a[3] * t * t * (3.0 - 2.0 * t)
    return _each(f, X, Y, swell)


def crease(f, X, Y):
    """What the ground's colour is multiplied by round the feet of what stands on it."""
    def dark(a, x, y):
        return np.exp(-np.maximum(np.hypot(x - a[0], y - a[1]) - a[4], 0.0) / CREASE_WIDE) * (np.hypot(x - a[0], y - a[1]) < a[2] * 1.3)
    return 1.0 - CREASE_DARK * _each(f, X, Y, dark)
