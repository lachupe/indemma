import os
import numpy as np
from PIL import Image
LUMA = np.array([0.2126, 0.7152, 0.0722])
load = lambda d, n: np.asarray(Image.open(os.path.join(d, n + ".png")).convert("RGB")).astype(np.float32)


def soft(a, r):
    if r < 1:
        return a
    out = a.astype(np.float64)
    for axis in (0, 1):
        for _ in range(2):
            c = np.cumsum(np.concatenate([np.repeat(np.take(out, [0], axis), r + 1, axis), out, np.repeat(np.take(out, [-1], axis), r, axis)], axis), axis)
            n = out.shape[axis]
            out = (np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis) - np.take(c, np.arange(n), axis)) / (2 * r + 1)
    return out


def ways(paint, n, s):
    xz = (np.arange(n) + 0.5) * s - n * s / 2
    t = (xz / 16 + 48.5) * 8 - 0.5 - 256
    i = np.clip(np.floor(t).astype(int), 0, 254)
    f = t - i
    def read(pic):
        p = pic / 255.0
        a = p[i][:, i] * (1 - f)[None, :, None] + p[i][:, i + 1] * f[None, :, None]
        b = p[i + 1][:, i] * (1 - f)[None, :, None] + p[i + 1][:, i + 1] * f[None, :, None]
        return a * (1 - f)[:, None, None] + b * f[:, None, None]
    p, w = read(paint[0].astype(np.float32)), read(paint[1].astype(np.float32))
    offset = np.hypot(w[..., 0] * 255 - 128, w[..., 1] * 255 - 128) / 16
    half = np.maximum(w[..., 2] * 255 / 32, 0.05)
    dist = np.minimum(offset, p[..., 1] * 4 * np.maximum(half, 0.5))
    return dist, half, (p[..., 2] >= 0.45) & (w[..., 3] > 0.5)
