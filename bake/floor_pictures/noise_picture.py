from __future__ import annotations

import numpy as np

SIZE = 256


def value(freq, seed):
    r = np.random.default_rng(seed).random((freq, freq))
    y, x = np.mgrid[0:SIZE, 0:SIZE] * freq / SIZE
    i, j = y.astype(int), x.astype(int)
    f, g = y - i, x - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)

    def at(a, b):
        return r[a % freq, b % freq]

    return (at(i, j) * (1 - g) + at(i, j + 1) * g) * (1 - f) + (at(i + 1, j) * (1 - g) + at(i + 1, j + 1) * g) * f


def gradient(freq, seed):
    t = np.random.default_rng(seed).random((freq, freq)) * 2 * np.pi
    y, x = np.mgrid[0:SIZE, 0:SIZE] * freq / SIZE
    i, j = y.astype(int), x.astype(int)
    f, g = y - i, x - j

    def q(v):
        return v * v * v * (v * (v * 6 - 15) + 10)

    def d(a, b):
        return np.cos(t[(i + a) % freq, (j + b) % freq]) * (g - b) + np.sin(t[(i + a) % freq, (j + b) % freq]) * (f - a)

    return (d(0, 0) * (1 - q(g)) + d(0, 1) * q(g)) * (1 - q(f)) + (d(1, 0) * (1 - q(g)) + d(1, 1) * q(g)) * q(f)


def cell(freq, seed):
    o = np.random.default_rng(seed).random((freq, freq, 2))
    y, x = np.mgrid[0:SIZE, 0:SIZE] * freq / SIZE
    i, j = y.astype(int), x.astype(int)
    m = np.full((SIZE, SIZE), 9.0)
    for a in range(-1, 2):
        for b in range(-1, 2):
            p = o[(i + a) % freq, (j + b) % freq]
            m = np.minimum(m, np.hypot(i + a + p[..., 0] - y, j + b + p[..., 1] - x))
    return m


def unit(a):
    return ((a - a.min()) / (a.max() - a.min()) * 255).round().astype(np.uint8)


def picture():
    return np.stack([unit(sum(gradient(8 << o, 10 + o) * 0.5 ** o for o in range(4))), unit(cell(16, 20)),
                     unit(sum((1 - 2 * abs(gradient(6 << o, 30 + o))) * 0.5 ** o for o in range(4))), unit(value(64, 40))], -1)
