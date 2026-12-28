"""The surface's numpy helpers: the shader's detail, blurs, bilinear reads, inpainting, the coarse land's upsampler.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared.grid import FINE, Upsampler, east_units, north_units  # noqa: F401  (Upsampler, east_units, north_units: re-exported)
from bake.shared.noise import smoothstep, value_noise
from bake.shared.surface_recipe import UNIT


def detail_of(h, wet_water, east_units, north_units, relief=None):
    """The land's own detail for heights h at world positions (units): broad swells, crests in the mountains, none on water. With
    `relief` (the mountains' field at these points, bake/mountain/field.py MountainField) the mountains are that field, not the old crest."""
    x, z = east_units, -north_units
    swell = 0.65 * value_noise(x / 52.5, z / 52.5) + 0.35 * value_noise(x / 26.0 + 7.3, z / 26.0 + 3.1) - 0.5
    rugged = smoothstep(20.0, 120.0, h)
    calm = 1.0 - smoothstep(0.45, 0.85, wet_water)
    if relief is None:
        crest = 1.0 - np.abs(2.0 * value_noise(x / 28.3 + 11.9, z / 28.3 + 5.7) - 1.0) - 0.5
        own = swell * (2.0 + 7.0 * rugged) + crest * rugged * 14.0
    else:
        own = swell * (2.0 + 7.0 * rugged) + relief
    wet = smoothstep(0.25, 0.6, wet_water)
    return calm * (own + (np.maximum(own, 0.0) - own) * wet)


# --- numpy replacements for the few scipy.ndimage calls --------------------------------------------------------------------------
def box_blur(a, r):
    """A box blur of radius r points (edges replicated), separably, with cumulative sums."""
    if r <= 0:
        return a
    n = 2 * r + 1
    p = np.pad(a, ((r, r), (r, r)), mode="edge").astype(np.float64)
    c = np.cumsum(p, axis=0)
    c = np.concatenate([np.zeros((1, c.shape[1])), c])
    p = (c[n:] - c[:-n]) / n
    c = np.cumsum(p, axis=1)
    c = np.concatenate([np.zeros((c.shape[0], 1)), c], axis=1)
    return (c[:, n:] - c[:, :-n]) / n


def max_filter(a, r):
    """The maximum over the square of radius r points round each point (edges replicated), separably."""
    if r <= 0:
        return a
    p = np.pad(a, ((r, r), (r, r)), mode="edge")
    h, w = a.shape
    rows = p[0:h]
    for k in range(1, 2 * r + 1):
        rows = np.maximum(rows, p[k:k + h])
    out = rows[:, 0:w]
    for k in range(1, 2 * r + 1):
        out = np.maximum(out, rows[:, k:k + w])
    return out


def blur(a, r=5, passes=3):
    for _ in range(passes):
        a = box_blur(a, r)
    return a


def bilinear(arr, x, y):
    """arr sampled at fractional (x = column, y = row), edges clamped."""
    h, w = arr.shape
    x = np.clip(x, 0, w - 1.000001)
    y = np.clip(y, 0, h - 1.000001)
    x0, y0 = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    tx, ty = x - x0, y - y0
    a = arr[y0, x0] * (1 - tx) + arr[y0, x0 + 1] * tx
    b = arr[y0 + 1, x0] * (1 - tx) + arr[y0 + 1, x0 + 1] * tx
    return a * (1 - ty) + b * ty


def inpaint(values, known, relax=60):
    """Fills the unknown cells of a 2-D array by pull-push (a pyramid of masked means pushed back up) and a few Laplace sweeps:
    continuous with the known cells, smooth inside the hole, any hole size."""
    values = values.astype(np.float64)
    w0 = known.astype(np.float64)
    levels = [(values * w0, w0)]
    while min(levels[-1][0].shape) > 2 and (levels[-1][1] == 0).any():
        v, w = levels[-1]
        h, ww = v.shape
        v = np.pad(v, ((0, h % 2), (0, ww % 2)))
        w = np.pad(w, ((0, h % 2), (0, ww % 2)))
        levels.append((v[0::2, 0::2] + v[1::2, 0::2] + v[0::2, 1::2] + v[1::2, 1::2], w[0::2, 0::2] + w[1::2, 0::2] + w[0::2, 1::2] + w[1::2, 1::2]))
    v, w = levels[-1]
    mean = float(values[known].mean()) if known.any() else 0.0
    cur = np.where(w > 0, v / np.maximum(w, 1e-12), mean)
    for lv, lw in reversed(levels[:-1]):
        h, ww = lv.shape
        up = np.repeat(np.repeat(cur, 2, axis=0), 2, axis=1)[:h, :ww]
        up = box_blur(up, 1)
        cur = np.where(lw > 0, lv / np.maximum(lw, 1e-12), up)
    out = cur
    unk = ~known
    if unk.any() and relax:
        ys, xs = np.nonzero(unk)
        y0, y1, x0, x1 = max(ys.min() - 1, 0), ys.max() + 2, max(xs.min() - 1, 0), xs.max() + 2
        sub = out[y0:y1, x0:x1].copy()
        mask = unk[y0:y1, x0:x1]
        for _ in range(relax):
            p = np.pad(sub, 1, mode="edge")
            nb = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4.0
            sub = np.where(mask, nb, sub)
        out[y0:y1, x0:x1] = sub
    return out


def crest_across(crest, across, side):
    """A strip's crest at `side` cells to the right of its axis (negative: left): its own, easing to the neighbouring strip's `across` (right, left) one cell out."""
    right, left = across
    return crest + np.where(side > 0, right - crest, left - crest) * np.clip(np.abs(side), 0.0, 1.0)


def ang_dir(deg):
    a = math.radians(deg)
    return math.cos(a), math.sin(a)       # east, north


def _shift2(a, dy, dx):
    """`a` moved by (dy, dx) points, nan where nothing came in: out[j, i] = a[j - dy, i - dx]."""
    out = np.full(a.shape, np.nan, a.dtype)
    H, W = a.shape
    ys, yd = (slice(0, H - dy), slice(dy, H)) if dy >= 0 else (slice(-dy, H), slice(0, H + dy))
    xs, xd = (slice(0, W - dx), slice(dx, W)) if dx >= 0 else (slice(-dx, W), slice(0, W + dx))
    out[yd, xd] = a[ys, xs]
    return out


def nearest_value(a, steps, ch, cv, kind=None):
    """(value, distance in units) of the nearest non-NaN point of `a` reached in at most `steps` moves between neighbouring points that cross
    no cut (ch: the edge between (j, i) and (j, i+1) is cut; cv: between (j, i) and (j+1, i)); (inf, inf) where none is. The distance is the
    straight one to the point found; a cliff's top never takes the floor at its foot as its nearest. With `kind` (a bool array) also whether
    the point found is one of `kind`'s."""
    H, W = a.shape
    known = ~np.isnan(a)
    jj, ii = np.mgrid[0:H, 0:W]
    sj = np.where(known, jj, -1)
    si = np.where(known, ii, -1)
    dist = np.where(known, 0.0, np.inf)
    open_e = ~ch                     # (H, W-1): may move between i and i+1
    open_s = ~cv                     # (H-1, W)
    for _ in range(steps):
        cand = []
        # from the west neighbour (i-1 -> i), the east (i+1 -> i), the north (j-1 -> j), the south (j+1 -> j)
        for src, dst, ok in (((slice(None), slice(0, W - 1)), (slice(None), slice(1, W)), open_e),
                             ((slice(None), slice(1, W)), (slice(None), slice(0, W - 1)), open_e),
                             ((slice(0, H - 1), slice(None)), (slice(1, H), slice(None)), open_s),
                             ((slice(1, H), slice(None)), (slice(0, H - 1), slice(None)), open_s)):
            cj, ci = sj[src], si[src]
            has = (cj >= 0) & ok
            dj = jj[dst] - cj
            di = ii[dst] - ci
            dd = np.where(has, np.hypot(dj, di), np.inf)
            cand.append((dst, dd, cj, ci))
        changed = False
        for dst, dd, cj, ci in cand:
            better = dd < dist[dst] - 1e-9
            if better.any():
                changed = True
                dist[dst] = np.where(better, dd, dist[dst])
                sj[dst] = np.where(better, cj, sj[dst])
                si[dst] = np.where(better, ci, si[dst])
        if not changed:
            break
    found = sj >= 0
    value = np.full(a.shape, np.inf)
    value[found] = a[sj[found], si[found]]
    if kind is not None:
        which = np.zeros(a.shape, bool)
        which[found] = kind[sj[found], si[found]]
        return value, np.where(found, dist * UNIT, np.inf), which
    return value, np.where(found, dist * UNIT, np.inf)


def circle_extreme(a, radius, take_max):
    """Maximum (or minimum) of `a` over the points within `radius` points (window edges replicated)."""
    pad = radius
    p = np.pad(a, pad, mode="edge")
    out = np.full(a.shape, -np.inf if take_max else np.inf)
    H, W = a.shape
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if dx * dx + dy * dy <= radius * radius:
                v = p[pad + dy:pad + dy + H, pad + dx:pad + dx + W]
                out = np.maximum(out, v) if take_max else np.minimum(out, v)
    return out


def rim_radius(rim, bearing):
    """The plate's rim (surface.json plates `rim`: radii at len(rim) bearings from east, counter clockwise) toward `bearing` (radians, an
    array or a number), eased linearly bearing to bearing as the client reads it (PlateRim.radius_toward())."""
    n = len(rim)
    pos = (np.asarray(bearing, float) % (2.0 * math.pi)) / (2.0 * math.pi / n)
    k0 = np.floor(pos).astype(int) % n
    t = pos - np.floor(pos)
    r = np.asarray(rim, float)
    return r[k0] * (1.0 - t) + r[(k0 + 1) % n] * t
