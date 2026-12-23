#!/usr/bin/env python3
"""The floors' materials as prepared pictures (PERF.214, W1): one tile per material, drawn by the shader's own formulas
(terrain_body.gdshaderinc, road_stones.gdshaderinc, loose_stones.gdshaderinc) with every lattice wrapped so that a whole number of cells
or courses fills the tile.

Two layered pictures, one layer a material (TILES), written as assets/floors/floor_look.webp and floor_slope.webp:

    look   rgb  the colour factor the material's colour is multiplied by, stored as factor / LOOK_RANGE
           a    the height, 0 to 1
    slope  rg   the slope x and y, stored as 0.5 + slope / SLOPE_RANGE
           b    a mask the material needs (stalks, pebble cover, the plank's lot) or 0.5

    python3 tools/floor_tiles.py                 write the pictures and tools/floor_tiles.json
    python3 tools/floor_tiles.py --check         compare, write nothing; exit 1 when something differs
    python3 tools/floor_tiles.py --sheets DIR    write the comparison sheets to DIR
"""
from __future__ import annotations

import argparse
import io
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
from bake.shared import noise as lattice  # noqa: E402

LOOK_RANGE = 2.0
ALBEDO = "assets/floors/floor_albedo_height.webp"
NORMALS = "assets/floors/floor_normals.webp"
TABLE = "tools/floor_tiles.json"
COLUMNS = 2
SLOPE_RANGE = 6.4
TEXELS = 1024
NOISE_SIZE = 256
SLOPE_LIGHT_FROM = (-0.55, 0.75, -0.55)
STREET_FLAG_RATIO = 0.58
STREET_WEAR = (0.18, 0.08, 0.008)
TILE_WEAR = (0.04, 0.02, 0.0)
BROKEN_WEAR = (0.55, 0.34, 0.12)

NONE, FLAGS, COBBLES, FIELD, STREET_FLAGS = 0, 1, 2, 7, 8


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, t):
    return a + (b - a) * t


def fract(x):
    return x - np.floor(x)


def cell_hash(ix, iy):
    return lattice.cell_hash(np.asarray(ix, dtype=np.int64), np.asarray(iy, dtype=np.int64))


def wrap(i, n):
    return i if n is None else np.mod(i, n)


def noise_picture() -> np.ndarray:
    def value(freq, salt):
        y, x = np.mgrid[0:NOISE_SIZE, 0:NOISE_SIZE] * (freq / NOISE_SIZE)
        i, j = np.floor(y).astype(np.int64), np.floor(x).astype(np.int64)
        f, g = y - i, x - j
        f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)

        def at(a, b):
            return lattice.cell_hash((i + a) % freq, (j + b) % freq, salt)
        return (at(0, 0) * (1 - g) + at(0, 1) * g) * (1 - f) + (at(1, 0) * (1 - g) + at(1, 1) * g) * f

    def gradient(freq, salt):
        y, x = np.mgrid[0:NOISE_SIZE, 0:NOISE_SIZE] * (freq / NOISE_SIZE)
        i, j = np.floor(y).astype(np.int64), np.floor(x).astype(np.int64)
        f, g = y - i, x - j

        def q(t):
            return t * t * t * (t * (t * 6 - 15) + 10)

        def corner(a, b):
            angle = lattice.cell_hash((i + a) % freq, (j + b) % freq, salt) * 2 * np.pi
            return np.cos(angle) * (g - b) + np.sin(angle) * (f - a)
        return (corner(0, 0) * (1 - q(g)) + corner(0, 1) * q(g)) * (1 - q(f)) + (corner(1, 0) * (1 - q(g)) + corner(1, 1) * q(g)) * q(f)

    def cells(freq, salt):
        y, x = np.mgrid[0:NOISE_SIZE, 0:NOISE_SIZE] * (freq / NOISE_SIZE)
        i, j = np.floor(y).astype(np.int64), np.floor(x).astype(np.int64)
        best = np.full(y.shape, 9.0)
        for a in range(-1, 2):
            for b in range(-1, 2):
                oy = lattice.cell_hash((i + a) % freq, (j + b) % freq, salt)
                ox = lattice.cell_hash((i + a) % freq, (j + b) % freq, salt + 1)
                best = np.minimum(best, np.hypot(i + a + oy - y, j + b + ox - x))
        return best

    def byte(a):
        return np.rint((a - a.min()) / (a.max() - a.min()) * 255.0)

    red = sum(gradient(8 << o, 10 + o) * 0.5 ** o for o in range(4))
    blue = sum((1 - 2 * np.abs(gradient(6 << o, 30 + o))) * 0.5 ** o for o in range(4))
    return np.stack([byte(red), byte(cells(16, 20)), byte(blue), byte(value(64, 40))], -1) / 255.0


class Noise:
    def __init__(self):
        self.picture = noise_picture()

    def at(self, u, v):
        x = fract(u) * NOISE_SIZE - 0.5
        y = fract(v) * NOISE_SIZE - 0.5
        i0, j0 = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
        fx, fy = (x - i0)[..., None], (y - j0)[..., None]
        i0, j0, i1, j1 = i0 % NOISE_SIZE, j0 % NOISE_SIZE, (i0 + 1) % NOISE_SIZE, (j0 + 1) % NOISE_SIZE
        p = self.picture
        return (p[j0, i0] * (1 - fx) + p[j0, i1] * fx) * (1 - fy) + (p[j1, i0] * (1 - fx) + p[j1, i1] * fx) * fy


class Space:
    """A tile's frame: its period `P`, and whether lattices wrap on it (False draws today's formulas, whose lattices never repeat)."""

    def __init__(self, period, wrapped, stones_noise):
        self.P = period
        self.wrapped = wrapped
        self.noise = stones_noise

    def cells(self, size):
        return max(1, int(np.rint(self.P / size))) if self.wrapped else None

    def length(self, size):
        n = self.cells(size)
        return size if n is None else self.P / n

    def per_row(self, length):
        if not self.wrapped:
            return length, None
        n = np.maximum(1, np.rint(self.P / length))
        return self.P / n, n

    def scale_of(self, scale):
        if self.wrapped:
            return self.P / max(1, int(np.rint(self.P / scale)))
        return scale

    def sn(self, x, y, scale, offset=(0.0, 0.0)):
        scale = self.scale_of(scale)
        return self.noise.at(x / scale + offset[0], y / scale + offset[1])


def unit_of(lay):
    return STREET_FLAG_RATIO if lay == STREET_FLAGS else 1.0


def stone_size(kind):
    if kind == COBBLES:
        return 0.25, 0.2
    if kind == FIELD:
        return 0.27, 0.27
    return 0.64, 0.46


def stone_depth(lay):
    return {COBBLES: 0.072, FIELD: 0.075}.get(lay, 0.06 * unit_of(lay))


def course_y(sp, x, y, course):
    cw = course * 4.5
    nbx = None
    if sp.wrapped:
        nbx = max(1, int(np.rint(sp.P / cw)))
        cw = sp.P / nbx
        course = sp.P / int(np.rint(sp.P / course))
    nby = int(np.rint(sp.P / course)) if sp.wrapped else None
    gx, gy = x / cw, y / course
    ix, iy = np.floor(gx), np.floor(gy)
    fx, fy = gx - ix, gy - iy
    ix, iy = ix.astype(np.int64), iy.astype(np.int64)

    def h(a, b):
        return cell_hash(wrap(ix + a, nbx), wrap(iy + b, nby))
    s = smoothstep(0.0, 1.0, fx)
    top = mix(h(0, 0), h(1, 0), s)
    bottom = mix(h(0, 1), h(1, 1), s)
    return y + course * 0.42 * (mix(top, bottom, fy) - 0.5), course, nby


def joint_shift(col, row):
    return (cell_hash(col + 3307, row + 811) - 0.5) * 0.5


def stone_cell(sp, x, y, lay):
    kind = FLAGS if lay == STREET_FLAGS else lay
    unit = unit_of(lay)
    sx, sy = stone_size(kind)
    sx, sy = sx * unit, sy * unit
    cy, course, nrows = course_y(sp, x, y, sy)
    row = np.floor(cy / course)
    rw = wrap(row.astype(np.int64), nrows)
    rh = cell_hash(rw, 7919)
    nominal = sx * (mix(0.72, 1.32, rh) if kind == FLAGS else mix(0.82, 1.2, rh))
    length, ncol = sp.per_row(nominal)
    along = x + cell_hash(rw, 104729) * length
    col = np.floor(along / length)
    f = along / length - col
    ci = col.astype(np.int64)
    first = joint_shift(wrap(ci, ncol), rw)
    last = joint_shift(wrap(ci + 1, ncol), rw)
    col = np.where(f < first, col - 1.0, np.where(f >= 1.0 + last, col + 1.0, col))
    ci = col.astype(np.int64)
    start = col + joint_shift(wrap(ci, ncol), rw)
    stop = col + 1.0 + joint_shift(wrap(ci + 1, ncol), rw)
    px = along - (start + stop) * 0.5 * length
    py = cy - (row + 0.5) * course
    return (stop - start) * length, px, py, wrap(ci, ncol), rw


def field_point(sp, x, y):
    n = sp.sn(x, y, 16.0 if not sp.wrapped else sp.P, (0.43, 0.27))
    return x + (n[..., 0] - 0.5) * 0.14, y + (n[..., 2] - 0.5) * 0.14


def scatter(sp, x, y, cell):
    nc = sp.cells(cell)
    if sp.wrapped:
        cell = sp.P / nc
    gx, gy = x / cell, y / cell
    c0x, c0y = np.floor(gx), np.floor(gy)
    fx, fy = gx - c0x, gy - c0y
    bx, by = c0x.astype(np.int64), c0y.astype(np.int64)
    d1 = np.full(x.shape, 1e9)
    d2 = np.full(x.shape, 1e9)
    best = [bx.copy(), by.copy()]
    o1x = np.full(x.shape, 0.5)
    o1y = np.full(x.shape, 0.5)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            cx, cy = wrap(bx + i, nc), wrap(by + j, nc)
            ox = i + 0.12 + 0.76 * cell_hash(cx + 17, cy + 31)
            oy = j + 0.12 + 0.76 * cell_hash(cx + 59, cy + 7)
            rx, ry = ox - fx, oy - fy
            d = rx * rx + ry * ry
            first = d < d1
            second = ~first & (d < d2)
            d2 = np.where(first, d1, np.where(second, d, d2))
            d1 = np.where(first, d, d1)
            best[0] = np.where(first, cx, best[0])
            best[1] = np.where(first, cy, best[1])
            o1x = np.where(first, ox, o1x)
            o1y = np.where(first, oy, o1y)
    edge = (np.sqrt(d2) - np.sqrt(d1)) * 0.5 * cell
    return best[0], best[1], (fx - o1x) * cell, (fy - o1y) * cell, edge


def stone_at(sp, x, y, lay, wear, world_pixel):
    unit = unit_of(lay)
    kind = FLAGS if lay == STREET_FLAGS else lay
    pixel = world_pixel / unit
    size = stone_size(kind)
    courses = kind in (FLAGS, COBBLES)
    domed = kind in (COBBLES, FIELD)
    joint = (0.021 if kind == FLAGS else 0.016) if courses else 0.03
    aa = max(pixel, 0.002) * 0.7
    fill = np.full(x.shape, 0.1)
    rubble = sp.sn(x, y, 0.9, (0.31, 0.77))
    if courses:
        length, px, py, idx, idy = stone_cell(sp, x, y, lay)
        px, py, length = px / unit, py / unit, length / unit
        hs = cell_hash(idx + 4049, idy + 2711)
        if kind == FLAGS:
            split = (length > size[1] * 1.35) & (hs < 0.4)
            cut = (fract(hs * 13.7) - 0.5) * (length - size[1])
            left = px < cut
            l2 = np.where(left, cut + length * 0.5, length * 0.5 - cut)
            shift = np.where(left, cut - l2 * 0.5, cut + l2 * 0.5)
            px = np.where(split, px - shift, px)
            idx = np.where(split, idx * 2 + np.where(left, 0, 1), idx)
            idy = np.where(split, idy + 50000, idy)
            length = np.where(split, l2, length)
        fit_x, fit_y = cell_hash(idx + 3571, idy), cell_hash(idx, idy + 6151)
        half_x, half_y = length * 0.5, size[1] * 0.5
        bx = half_x - joint * (0.55 + fit_x * 0.48)
        by = half_y - joint * (0.55 + fit_y * 0.48)
        old_px, old_py = px, py
        px = old_px - joint * ((fit_y - 0.5) * 0.58 + (fract(fit_x * 13.7) - 0.5) * 0.74 * old_py / half_y)
        py = old_py - joint * ((fit_x - 0.5) * 0.58 + (fract(fit_y * 13.7) - 0.5) * 0.74 * old_px / half_x)
        hs7 = fract(hs * 7.31)
        round_r = np.minimum((0.048 if kind == FLAGS else 0.055) * mix(0.6, 1.6, hs7), np.minimum(bx, by) * 0.9)
        qx, qy = np.abs(px) - bx + round_r, np.abs(py) - by + round_r
        sd = np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0)) + np.minimum(np.maximum(qx, qy), 0.0) - round_r
    else:
        fx_, fy_ = field_point(sp, x, y)
        idx, idy, px, py, edge = scatter(sp, fx_, fy_, size[0])
        h0s = cell_hash(idx + 811, idy + 97)
        sd = mix(0.035, 0.09, fract(h0s * 7.3)) * 0.5 - edge
        bx = np.maximum(np.hypot(px, py) - sd, 0.01)
        by = bx
        fill = np.full(x.shape, 0.12)
    h0 = cell_hash(idx, idy)
    h1 = cell_hash(idx + 3571, idy)
    h2 = cell_hash(idx, idy + 6151)
    if courses:
        cx_ = np.where(fract(h1 * 5.3) < 0.5, -1.0, 1.0)
        cy_ = np.where(fract(h2 * 3.7) < 0.5, -1.0, 1.0)
        near = (np.where(px + 1e-6 < 0, -1.0, 1.0) * cx_ + np.where(py + 1e-6 < 0, -1.0, 1.0) * cy_) > 1.5
        chipped = (fract(h0 * 11.3) < (0.45 if kind == FLAGS else 0.25)) & near
        chip = mix(0.04, 0.12, fract(h2 * 17.1)) * (1.0 if kind == FLAGS else 0.6)
        sd = np.where(chipped, np.maximum(sd, (np.abs(px) + np.abs(py) - (bx + by - chip)) * 0.7071), sd)
    sd = sd + (rubble[..., 1] - 0.5) * (0.018 if domed else 0.026)
    face = smoothstep(-aa, aa, -sd)
    pnx, pny = px / np.maximum(bx, 0.01), py / np.maximum(by, 0.01)
    top = mix(0.72, 1.0, h2)
    if kind == FIELD:
        out_r = np.clip(np.hypot(px, py) / bx, 0.0, 1.0)
        top = top * (np.sqrt(np.maximum(1.0 - out_r ** 3, 0.0)) * 0.8 + 0.2)
    elif domed:
        top = top * (1.0 - 0.42 * np.minimum(pnx * pnx + pny * pny, 1.4))
    else:
        top = top + (pnx * (h1 - 0.5) + pny * (h0 - 0.5)) * 0.18 - 0.08 * (pnx * pnx + pny * pny)
    top = top - sp.sn(x, y, 1.3, (0.53, 0.19))[..., 2] * 0.12
    wear_r = (0.07 if domed else 0.05) * mix(0.7, 1.4, h1) * (1.3 if kind == FIELD else 1.0)
    if courses:
        wear_r = wear_r * mix(0.53, 0.92, h0)
    edge_in = smoothstep(0.0, wear_r, -sd)
    fill = fill + 0.08 * h1
    if kind == FIELD:
        fill = fill + (sp.sn(x, y, 0.6, (0.17, 0.83))[..., 0] - 0.5) * 0.14
    h = mix(fill, top, face * mix(0.35, 1.0, np.sqrt(edge_in)))
    crack = np.zeros(x.shape)
    if kind == FLAGS:
        cracked = h1 < wear[1]
        a = h2 * 3.14159
        nx, ny = np.cos(a), np.sin(a)
        dl = np.abs((px - (h0 - 0.5) * bx) * nx + (py - (h1 - 0.5) * by) * ny + (sp.sn(x, y, 0.5)[..., 0] - 0.5) * 0.03)
        line = (1.0 - smoothstep(0.005, 0.005 + aa * 1.5, dl)) * face * edge_in
        crack = np.where(cracked, line, 0.0)
        h = h - crack * 0.35
    gone = fract(h0 * 29.7) < wear[2] * (0.5 if kind == FIELD else 1.0)
    if courses:
        detail = 1.0 - smoothstep(0.012, 0.06, pixel)
        fx_s = np.where(h1 < 0.5, -1.0, 1.0)
        fy_s = np.where(h2 < 0.5, -1.0, 1.0)
        lip = smoothstep(0.16, 0.78, pnx * fx_s + pny * fy_s + (rubble[..., 0] - 0.5) * 1.6)
        chips = mix(0.21, smoothstep(0.63, 0.82, rubble[..., 3]), detail)
        silt = mix(0.5, rubble[..., 2], detail)
        fragments = edge_in * np.maximum(lip, chips * (0.52 + silt * 0.34))
        h = np.where(gone, fill + edge_in * (0.06 + 0.11 * silt) + fragments * 0.41, h)
        face = np.where(gone, fragments, face)
        crack = np.where(gone, 0.0, crack)
    else:
        face = np.where(gone, 0.0, face)
        h = np.where(gone, fill * 0.8, h)
    foot = (1.0 - smoothstep(0.0, 0.05, sd)) * (1.0 - face)
    return dict(h=h, stone=face, crack=crack, hash=(h0, h1, h2), edge=edge_in, foot=foot)


def stones_look(sp, x, y, lay, wear, pixel):
    kind = FLAGS if lay == STREET_FLAGS else lay
    scale = {COBBLES: 0.2, FIELD: 0.27}.get(kind, 0.46 * unit_of(lay))
    fade = 1.0 - smoothstep(scale * 0.7, scale * 1.8, pixel)
    r = stone_at(sp, x, y, lay, wear, pixel)
    depth = stone_depth(lay)
    e = max(pixel, 0.008)
    lx, lz = SLOPE_LIGHT_FROM[0], SLOPE_LIGHT_FROM[2]
    norm = np.hypot(lx, lz)
    to_light = (lx / norm, lz / norm)
    climb = SLOPE_LIGHT_FROM[1] / norm * 0.6
    shade_step = depth / climb * 0.3
    shade = np.zeros(x.shape)
    hx = stone_at(sp, x + e, y, lay, wear, pixel)["h"]
    hz = stone_at(sp, x, y + e, lay, wear, pixel)["h"]
    for i in range(2, ROAD_TAPS):
        t = shade_step * (i - 1)
        h = stone_at(sp, x + to_light[0] * t, y + to_light[1] * t, lay, wear, pixel)["h"]
        above = (h - r["h"]) * depth - t * climb
        shade = np.maximum(shade, smoothstep(-depth * 0.05, depth * 0.4, above) * (1.0 - 0.12 * (i - 2)))
    gx, gz = (hx - r["h"]) / e * depth, (hz - r["h"]) / e * depth
    slope_fade = (1.0 - smoothstep(scale * 0.2, scale * 1.1, pixel)) * fade
    slope = (-gx * slope_fade, -gz * slope_fade)
    shade = shade * (1.0 - smoothstep(scale * 0.15, scale * 0.7, pixel))
    h0, h1, h2 = r["hash"]
    scattered = kind == FIELD
    tone = (mix(0.82, 1.22, h0) if scattered else mix(0.8, 1.16, h0)) * np.where(fract(h1 * 7.7) < 0.12, 0.82, 1.0)
    if scattered:
        cool, warm = np.array([0.98, 0.97, 0.98]), np.array([1.07, 1.0, 0.91])
    else:
        cool, warm = np.array([0.93, 0.98, 1.06]), np.array([1.07, 1.0, 0.91])
    face = (cool + (warm - cool) * h1[..., None]) * tone[..., None]
    grain = sp.noise.at(x / sp.scale_of(0.35) + h0, y / sp.scale_of(0.35) + h2)
    face = face * mix(0.92, 1.07, grain[..., 3])[..., None]
    lichen_noise = sp.noise.at(x / sp.scale_of(0.6) + h2 * 3.0, y / sp.scale_of(0.6) + h0 * 3.0)[..., 0]
    lichen = smoothstep(0.62, 0.8, lichen_noise) * (h2 <= 0.35 + wear[0] * 0.4)
    face = mix(face, face * np.array([1.08, 1.06, 0.72]), (lichen * 0.7)[..., None])
    face = face * mix(0.92 if scattered else 0.68, 1.04, r["edge"])[..., None] * mix(0.9, 1.08, np.clip(r["h"], 0.0, 1.0))[..., None]
    if scattered:
        face = face * np.array([1.24, 1.17, 1.06])
    face = face * (1.0 - r["crack"] * 0.55)[..., None]
    glen = np.maximum(1.0, np.hypot(gx, gz))
    rx, rz = gx / glen, gz / glen
    facing = (-rx * to_light[0] - rz * to_light[1]) * norm / SLOPE_LIGHT_FROM[1]
    face = face * np.clip(1.0 + facing * (0.8 if scattered else 0.4), 0.6, 1.3)[..., None]
    moss_noise = sp.noise.at(x / sp.scale_of(0.7) + 0.13, y / sp.scale_of(0.7) + 0.41)[..., 1]
    moss = smoothstep(1.0 - wear[0], 1.0 - wear[0] * 0.4, moss_noise * 0.7 + h2 * 0.3)
    if scattered:
        bed = sp.noise.at(x / sp.scale_of(0.45) + 0.61, y / sp.scale_of(0.45) + 0.29)[..., 3]
        dirt = np.ones(x.shape + (3,)) * mix(0.92, 1.06, bed)[..., None]
        dirt = mix(dirt, dirt * np.array([0.85, 1.12, 0.7]), moss[..., None])
    else:
        dirt = np.ones(x.shape + (3,)) * np.array([0.6, 0.53, 0.44])
        dirt = mix(dirt, np.array([0.56, 0.68, 0.38]), moss[..., None])
        fines = grain[..., 0]
        dirt = dirt * mix(0.84, 1.28, fines)[..., None]
        face = mix(face, dirt, ((1.0 - r["edge"]) * (0.13 + 0.46 * fines))[..., None])
    c = mix(dirt, face, r["stone"][..., None])
    ao = 1.0 - r["foot"] * 0.4 * (1.0 - r["stone"]) if scattered else mix(0.5, 1.0, smoothstep(0.05, 0.75, r["h"]))
    c = c * (ao * (1.0 - shade * 0.5))[..., None]
    c = c / {COBBLES: 0.8, FIELD: 0.97}.get(kind, 0.9)
    return mix(np.ones_like(c), c, fade), mix(0.6, r["h"], fade), slope


ROAD_TAPS = 6


def grid(period, texels, rows):
    mid = (np.arange(texels) + 0.5) * (period / texels)
    x, y = np.meshgrid(mid, mid[rows])
    return x, y


def render(draw, period, texels=TEXELS, wrapped=True, stones_noise=None, chunk=64, origin=(0.0, 0.0), pixel_override=None):
    sp = Space(period, wrapped, stones_noise or NOISE)
    out = None
    for start in range(0, texels, chunk):
        x, y = grid(period, texels, slice(start, min(texels, start + chunk)))
        parts = draw(sp, x + origin[0], y + origin[1], pixel_override or period / texels)
        if out is None:
            out = np.zeros((texels, texels, parts.shape[-1]), np.float32)
        out[start:start + x.shape[0]] = parts
    return out


NOISE = Noise()


def street_draw(lay, wear):
    def draw(sp, x, y, pixel):
        rgb, h, slope = stones_look(sp, x, y, lay, wear, pixel)
        return channels(np.power(np.maximum(rgb, 0.0), 1.0 / 2.2), h, slope[0], slope[1], 0.5)
    return draw


def channels(rgb, h, sx, sy, mask):
    return np.concatenate([rgb, h[..., None], sx[..., None], sy[..., None], np.broadcast_to(np.asarray(mask, dtype=np.float64), h.shape)[..., None]], -1)


def value_noise(x, y, count):
    fx, fy = np.floor(x), np.floor(y)
    tx, ty = x - fx, y - fy
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    ix, iy = fx.astype(np.int64), fy.astype(np.int64)

    def h(a, b):
        return cell_hash(wrap(ix + a, count) + 7919, wrap(iy + b, count) + 4099)
    return mix(mix(h(0, 0), h(1, 0), tx), mix(h(0, 1), h(1, 1), tx), ty)


def noise_at(sp, x, y, scale, shift=(0, 0)):
    if sp.wrapped:
        count = max(1, int(np.rint(sp.P * scale)))
        scale = count / sp.P
        return value_noise(x * scale + shift[0], y * scale + shift[1], count)
    return value_noise(x * scale + shift[0], y * scale + shift[1], None)


SINE_DTYPE = np.float64


def dw_hash(a, b):
    a, b = np.asarray(a, SINE_DTYPE), np.asarray(b, SINE_DTYPE)
    s = np.sin(a * SINE_DTYPE(127.1) + b * SINE_DTYPE(311.7)) * SINE_DTYPE(43758.5453)
    return (s - np.floor(s)).astype(np.float64)


def dwarven_tiles(sp, x, y, pixel):
    band_size = 4.8
    band = np.floor(y / band_size)
    fy = y - band * band_size
    bw = wrap(band, 2 if sp.wrapped else None)
    hb = dw_hash(bw, 3.0)
    low, mid = hb < 0.34, hb < 0.67
    tall = fy < 3.2
    rindex = np.where(low, (fy >= 2.4) * 1.0, np.where(mid, np.floor(fy / 1.6), np.where(tall, 0.0, 1.0)))
    y0 = np.where(low, rindex * 2.4, np.where(mid, rindex * 1.6, np.where(tall, 0.0, 3.2)))
    rh = np.where(low, 2.4, np.where(mid, 1.6, np.where(tall, 3.2, 1.6)))
    row = bw * 3.0 + rindex
    width, ncol = sp.per_row(rh * mix(0.9, 1.9, dw_hash(row, 5.0)))
    xx = x + dw_hash(row, 7.0) * width
    col = np.floor(xx / width)
    colw = wrap(col, ncol)
    dx = np.minimum(xx - col * width, (col + 1.0) * width - xx)
    dy = np.minimum(fy - y0, y0 + rh - fy)
    far = smoothstep(0.04, 0.16, pixel)
    corner = np.hypot(dx, dy)
    chipped = (dw_hash(colw + 11.0, row + 11.0) >= 0.55) * (1.0 - smoothstep(0.06, 0.3, corner))
    edge = np.minimum(dx, dy) - chipped * 0.05
    joint = 1.0 - smoothstep(0.022, 0.045 + pixel * 0.7, edge)
    bevel = (1.0 - smoothstep(0.03, 0.11, edge)) * (1.0 - far)
    tone = 0.86 + dw_hash(colw, row) * 0.31
    ci, ri = colw.astype(np.int64), row.astype(np.int64)
    mottle = noise_at(sp, x, y, 1.9, (ci * 13, ri * 13)) * 0.5 + noise_at(sp, x, y, 7.0, (ci, ri)) * 0.25
    stone = np.array([0.40, 0.39, 0.37]) * tone[..., None] * mix(0.97, 0.9 + mottle * 0.2, 1.0 - far)[..., None]
    stone = stone * (1.0 + bevel * 0.16 - chipped * 0.12 * (1.0 - far))[..., None]
    colour = mix(stone, np.array([0.17, 0.165, 0.155]), (joint * 0.85)[..., None])
    tilt_x = (dw_hash(colw + 2.0, row + 2.0) - 0.5) * 0.04
    tilt_y = (dw_hash(colw + 4.0, row + 4.0) - 0.5) * 0.04
    height = 0.64 - bevel * 0.14 - joint * 0.16 - chipped * 0.06
    return colour, height, tilt_x, tilt_y


def dwarven_grand(sp, x, y, pixel):
    slab = 1.6
    cell_x, cell_y = np.floor(x / slab), np.floor(y / slab)
    inside_x, inside_y = x / slab - cell_x, y / slab - cell_y
    cx, cy = wrap(cell_x, 4 if sp.wrapped else None), wrap(cell_y, 4 if sp.wrapped else None)
    dxs = np.minimum(inside_x, 1.0 - inside_x) * slab
    dys = np.minimum(inside_y, 1.0 - inside_y) * slab
    far = smoothstep(0.04, 0.16, pixel)
    edge = np.minimum(dxs, dys)
    joint = 1.0 - smoothstep(0.012, 0.026 + pixel * 0.7, edge)
    lx = np.abs(x / slab - 4.0 * np.floor(x / (slab * 4.0) + 0.5)) * slab
    ly = np.abs(y / slab - 4.0 * np.floor(y / (slab * 4.0) + 0.5)) * slab
    inlay = 1.0 - smoothstep(0.02, 0.04 + pixel * 0.7, np.minimum(lx, ly))
    tone = 0.92 + dw_hash(cx, cy) * 0.16
    sheen = smoothstep(0.0, 1.0, (inside_x + inside_y) * 0.5 + dw_hash(cx + 5.0, cy + 5.0) * 0.5 - 0.25) * 0.1 * (1.0 - far)
    ci, ri = cx.astype(np.int64), cy.astype(np.int64)
    scuff = smoothstep(0.55, 0.8, noise_at(sp, x, y, 1.1) * 0.6 + noise_at(sp, x, y, 5.0, (ci, ri)) * 0.4) * 0.07 * (1.0 - far)
    stone = np.array([0.335, 0.34, 0.355]) * tone[..., None] * (1.0 + sheen - scuff)[..., None]
    dust = smoothstep(0.4, 0.8, noise_at(sp, x, y, 3.0)) * 0.25 * (1.0 - far)
    mortar = stone * (0.74 + dust * 0.5)[..., None]
    colour = mix(stone, mortar, (joint * 0.9)[..., None])
    colour = mix(colour, np.array([0.5, 0.48, 0.43]), (inlay * 0.7)[..., None])
    return colour, 0.64 - joint * 0.1 + inlay * 0.02, np.zeros(x.shape), np.zeros(x.shape)


def planks(sp, x, y, pixel):
    width = 0.32
    rows = int(np.rint(sp.P / width)) if sp.wrapped else None
    if sp.wrapped:
        width = sp.P / rows
    row = np.floor(y / width)
    rw = wrap(row.astype(np.int64), rows)
    span, n = sp.per_row(2.4 + cell_hash(rw, 41) * 1.6)
    along = x / span + cell_hash(rw, 13)
    col = np.floor(along)
    cw = wrap(col.astype(np.int64), None if n is None else n.astype(np.int64))
    fx, fy = (along - col) * span, (y / width - row) * width
    soft = pixel + 0.008
    seam = 1.0 - smoothstep(0.012, 0.03 + soft, np.minimum(fy, width - fy))
    butt = 1.0 - smoothstep(0.012, 0.03 + soft, np.minimum(fx, span - fx))
    tone = cell_hash(cw + 5, rw + 3)
    wood = mix(np.array([0.44, 0.36, 0.27]), np.array([0.56, 0.47, 0.36]), tone[..., None])
    sharp = 1.0 - smoothstep(0.1, 0.3, pixel / width)
    colour = mix(wood, np.array([0.22, 0.18, 0.14]), (np.maximum(seam, butt) * 0.75 * sharp)[..., None])
    return colour, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), cell_hash(cw, rw)


def loose_stones(sp, x, y, cell, chance, pixel):
    nc = sp.cells(cell)
    if sp.wrapped:
        cell = sp.P / nc
    qx, qy = x / cell, y / cell
    cx, cy = np.floor(qx), np.floor(qy)
    ci, cj = wrap(cx.astype(np.int64), nc), wrap(cy.astype(np.int64), nc)
    present = cell_hash(ci + 31, cj + 17) <= chance
    fx, fy = qx - cx, qy - cy
    centre_x = 0.3 + cell_hash(ci, cj) * 0.4
    centre_y = 0.3 + cell_hash(ci + 7, cj + 3) * 0.4
    radius = mix(0.12, 0.24, cell_hash(ci + 5, cj + 11))
    dx = (fx - centre_x)
    dy = (fy - centre_y) * (0.75 + cell_hash(ci + 2, cj + 9) * 0.5)
    angular = cell_hash(ci + 4, cj + 21)
    reach = mix(np.hypot(dx, dy), np.maximum(np.abs(dx), np.abs(dy)) * 1.12, angular * 0.8)
    soft = pixel / cell * 1.5 + 0.015
    covered = 1.0 - smoothstep(radius - soft, radius + soft, reach)
    lit = np.clip(0.55 - (dx / radius * 0.45 + dy / radius * 0.45), 0.0, 1.0)
    cover = covered * (1.0 - smoothstep(0.2, 0.5, pixel / cell))
    return np.where(present, cover, 0.0), np.where(present, lit, 0.0), np.where(present, cell_hash(ci + 13, cj + 29), 0.0)


def earth(sp, x, y, pixel):
    cover, _, z = loose_stones(sp, x, y, 0.4, 0.08, pixel)
    ground = mix(np.array([0.44, 0.38, 0.30]), np.array([0.55, 0.49, 0.39]), 0.5)
    stone = mix(np.array([0.42, 0.40, 0.36]), np.array([0.54, 0.52, 0.47]), z[..., None])
    return mix(ground, stone, (cover * 0.7)[..., None]), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape)


def rushes(sp, x, y, pixel):
    straw = mix(np.array([0.58, 0.52, 0.36]), np.array([0.68, 0.61, 0.43]), noise_at(sp, x, y, 3.0)[..., None])
    strew = np.zeros(x.shape)
    for layer, rate in enumerate((2.2, 3.4)):
        count = int(np.rint(sp.P * rate)) if sp.wrapped else None
        k = count / sp.P if sp.wrapped else rate
        qx, qy = x * k + layer * 7.7, y * k + layer * 7.7
        cx, cy = np.floor(qx), np.floor(qy)
        ci, cj = wrap(cx.astype(np.int64), count), wrap(cy.astype(np.int64), count)
        angle = cell_hash(ci + 17, cj + 4) * 3.14159
        dx_, dy_ = np.cos(angle), np.sin(angle)
        fx, fy = qx - cx - 0.5, qy - cy - 0.5
        across = np.abs(fx * -dy_ + fy * dx_)
        along = np.abs(fx * dx_ + fy * dy_)
        stalk = (1.0 - smoothstep(0.025, 0.05 + pixel * 2.0, across)) * (1.0 - smoothstep(0.38, 0.48, along))
        strew = np.maximum(strew, stalk * (cell_hash(ci + 3, cj + 9) >= 0.25))
    return straw, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), strew * (1.0 - smoothstep(0.05, 0.2, pixel))


def gravel(sp, x, y, pixel):
    keep = np.ones(x.shape)
    premult = np.zeros(x.shape + (3,))
    for layer, (cell, chance) in enumerate(((0.3, 0.55), (0.14, 0.75))):
        cover, lit, z = loose_stones(sp, x + layer * 17.3, y + layer * 17.3, cell, chance, pixel)
        pebble = mix(np.array([0.44, 0.42, 0.38]), np.array([0.64, 0.61, 0.55]), z[..., None]) * (0.85 + lit * 0.3)[..., None]
        a = cover * 0.85
        premult = premult * (1.0 - a)[..., None] + pebble * a[..., None]
        keep = keep * (1.0 - a)
    alpha = 1.0 - keep
    colour = np.where(alpha[..., None] > 1e-6, premult / np.maximum(alpha, 1e-6)[..., None], 0.5)
    return colour, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), alpha


def bottom_pebbles(sp, x, y, pixel):
    cover, lit, z = loose_stones(sp, x, y, 0.55, 0.22, pixel)
    pebble = mix(np.array([0.24, 0.24, 0.22]), np.array([0.34, 0.33, 0.30]), z[..., None]) * (0.8 + lit * 0.3)[..., None]
    alpha = cover * 0.85
    colour = np.where(alpha[..., None] > 1e-6, pebble, np.nan)
    return colour, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), alpha


def absolute(fn, base):
    def draw(sp, x, y, pixel):
        out = fn(sp, x, y, pixel)
        mask = out[4] if len(out) > 4 else 0.5
        return channels(np.nan_to_num(out[0] / np.array(base), nan=1.0), out[1], out[2], out[3], mask)
    return draw


def street_material(lay, wear, base, period=8.0):
    return dict(draw=street_draw(lay, wear), period=period, base=base)


MATERIALS = {
    "street_flags": street_material(STREET_FLAGS, STREET_WEAR, (0.455, 0.442, 0.41)),
    "setts": street_material(COBBLES, STREET_WEAR, (0.45, 0.437, 0.405)),
    "field": street_material(FIELD, STREET_WEAR, (0.455, 0.442, 0.41)),
    "flags": street_material(FLAGS, TILE_WEAR, (0.42, 0.405, 0.355)),
    "broken_flags": street_material(STREET_FLAGS, BROKEN_WEAR, (0.455, 0.442, 0.41)),
    "dwarven_tiles": dict(draw=absolute(dwarven_tiles, (0.383, 0.373, 0.354)), period=9.6, base=(0.383, 0.373, 0.354)),
    "dwarven_grand": dict(draw=absolute(dwarven_grand, (0.352, 0.357, 0.372)), period=6.4, base=(0.352, 0.357, 0.372)),
    "planks": dict(draw=absolute(planks, (0.449, 0.372, 0.283)), period=8.0, base=(0.449, 0.372, 0.283)),
    "rushes": dict(draw=absolute(rushes, (0.63, 0.565, 0.395)), period=8.0, base=(0.63, 0.565, 0.395)),
    "earth": dict(draw=absolute(earth, (0.495, 0.435, 0.345)), period=8.0, base=(0.495, 0.435, 0.345)),
    "gravel": dict(draw=absolute(gravel, (0.517, 0.507, 0.488)), period=8.0, base=(0.517, 0.507, 0.488)),
    "bottom_pebbles": dict(draw=absolute(bottom_pebbles, (0.29, 0.285, 0.26)), period=8.0, base=(0.29, 0.285, 0.26)),
}


def population_mean(name, windows=3, texels=TEXELS):
    spec = MATERIALS[name]
    total = np.zeros(3)
    for i in range(windows):
        for j in range(windows):
            a = render(spec["draw"], spec["period"], texels, wrapped=False, origin=(40.0 + spec["period"] * i, 60.0 + spec["period"] * j))
            total += a[..., :3].mean((0, 1))
    return total / windows ** 2


def calibrate():
    gains = {}
    for name, spec in MATERIALS.items():
        tile = render(spec["draw"], spec["period"], TEXELS)[..., :3].mean((0, 1))
        gains[name] = [round(float(v), 4) for v in population_mean(name) / tile]
        print(name, gains[name], flush=True)
    return gains


GAIN = {
    "street_flags": (0.9964, 0.9978, 0.9997),
    "setts": (1.0005, 1.002, 1.0041),
    "field": (0.9998, 0.9999, 1.0),
    "flags": (1.0054, 1.0075, 1.0107),
    "broken_flags": (0.9957, 0.9968, 0.9987),
    "dwarven_tiles": (1.0144, 1.0145, 1.0145),
    "dwarven_grand": (0.9821, 0.9822, 0.9823),
    "planks": (1.0079, 1.0079, 1.007),
    "rushes": (1.0013, 1.0013, 1.0015),
    "earth": (1.0, 1.0, 1.0002),
    "gravel": (1.0004, 1.0, 0.9997),
    "bottom_pebbles": (1.0004, 1.0004, 1.0004),
}


def layer_names():
    return list(MATERIALS)


def tile_channels(name, texels=TEXELS):
    spec = MATERIALS[name]
    out = render(spec["draw"], spec["period"], texels)
    out[..., :3] *= np.array(GAIN.get(name, (1.0, 1.0, 1.0)), dtype=np.float32)
    return out


def encode(channels_, texels):
    look = np.dstack([np.clip(channels_[..., :3] / LOOK_RANGE, 0.0, 1.0), np.clip(channels_[..., 3], 0.0, 1.0)])
    slope = np.dstack([np.clip(0.5 + channels_[..., 4:6] / SLOPE_RANGE, 0.0, 1.0), np.clip(channels_[..., 6], 0.0, 1.0), np.ones(channels_.shape[:2])])
    return np.rint(look * 255.0).astype(np.uint8), np.rint(slope * 255.0).astype(np.uint8)


def pack(layers, texels):
    rows = -(-len(layers) // COLUMNS)
    sheets = [np.zeros((rows * texels, COLUMNS * texels, 4), np.uint8) for _ in range(2)]
    sheets[1][..., 3] = 255
    for index, layer in enumerate(layers):
        r, c = divmod(index, COLUMNS)
        for sheet, part in zip(sheets, layer):
            sheet[r * texels:(r + 1) * texels, c * texels:(c + 1) * texels] = part
    return sheets


def unpack(sheet, index, texels):
    r, c = divmod(index, COLUMNS)
    return sheet[r * texels:(r + 1) * texels, c * texels:(c + 1) * texels]


def build(texels=TEXELS):
    return pack([encode(tile_channels(name, texels), texels) for name in MATERIALS], texels)


def table():
    return {
        "texels": TEXELS, "columns": COLUMNS, "look_range": LOOK_RANGE, "slope_range": SLOPE_RANGE,
        "layers": {name: {"layer": i, "period": spec["period"], "base_srgb": list(spec["base"]), "gain": list(GAIN.get(name, (1.0, 1.0, 1.0)))}
                   for i, (name, spec) in enumerate(MATERIALS.items())}}


def webp_bytes(pixels):
    out = io.BytesIO()
    Image.fromarray(pixels, "RGBA").save(out, format="WEBP", lossless=True, exact=True, method=6)
    return out.getvalue()


def import_text(rel, rows):
    import hashlib
    res = "res://" + rel
    stem = os.path.basename(rel)
    dest = "res://.godot/imported/%s-%s.bptc.ctexarray" % (stem, hashlib.md5(res.encode()).hexdigest())
    return "\n".join([
        "[remap]", "", 'importer="2d_array_texture"', 'type="CompressedTexture2DArray"', 'path.bptc="%s"' % dest, "metadata={",
        '"imported_formats": ["s3tc_bptc"],', '"vram_texture": true', "}", "", "[deps]", "", 'source_file="%s"' % res,
        'dest_files=["%s"]' % dest, "", "[params]", "", "compress/mode=2", "compress/high_quality=true", "compress/lossy_quality=0.7",
        "compress/uastc_level=0", "compress/rdo_quality_loss=0.0", "compress/hdr_compression=1", "compress/channel_pack=0",
        "mipmaps/generate=true", "mipmaps/limit=-1", "slices/horizontal=%d" % COLUMNS, "slices/vertical=%d" % rows, ""])


def committed(rel):
    path = os.path.join(ROOT, rel)
    return Image.open(path).convert("RGBA") if os.path.exists(path) else None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    parser.add_argument("--calibrate", action="store_true", help="print the gains that match each tile's mean to today's")
    args = parser.parse_args()
    if args.calibrate:
        print(json.dumps(calibrate(), indent=1))
        return 0
    albedo, normals = build()
    rows = albedo.shape[0] // TEXELS
    files = {ALBEDO: webp_bytes(albedo), NORMALS: webp_bytes(normals), ALBEDO + ".import": import_text(ALBEDO, rows).encode(),
             NORMALS + ".import": import_text(NORMALS, rows).encode(), TABLE: (json.dumps(table(), indent=1) + "\n").encode()}
    stale = []
    for rel, data in files.items():
        path = os.path.join(ROOT, rel)
        if args.check:
            same = os.path.exists(path) and (open(path, "rb").read() == data if not rel.endswith(".webp") else
                                              np.array_equal(np.asarray(committed(rel)), albedo if rel == ALBEDO else normals))
            if not same:
                stale.append(rel)
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as handle:
                handle.write(data)
    for rel in stale:
        print("differs: %s (tools/floor_tiles.py writes it)" % rel)
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main())
