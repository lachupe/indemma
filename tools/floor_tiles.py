#!/usr/bin/env python3
"""The floors' materials as prepared pictures (PERF.214, W1): one tile per material, drawn by the shader's own formulas
(the formulas of the old calculated floor, road_stones.gdshaderinc, loose_stones.gdshaderinc) with every lattice wrapped so that a whole number of cells
or courses fills the tile.

Two layered pictures, one layer a material (TILES), written as assets/floors/floor_look.webp and floor_slope.webp:

    look   rgb  the colour factor the material's colour is multiplied by, stored as factor / LOOK_RANGE
           a    the height, 0 to 1
    slope  rg   the slope x and y, stored as 0.5 + slope / SLOPE_RANGE
           b    a mask the material needs (stalks, pebble cover, the plank's lot) or 0.5

    python3 tools/floor_tiles.py                 write the pictures and data/render/floor_tiles.json
    python3 tools/floor_tiles.py --check         compare, write nothing; exit 1 when something differs
    python3 tools/floor_tiles.py --sheets DIR    write the comparison sheets to DIR

The land's materials (PERF.216, package 2): ten more layers cut from the ground pack's pictures (PHOTOS), and the key `land` of the table, 49 rows
(the ground ids, the road surfaces, the face families) that name a layer and the colours the land's painter drew it with.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
import fbm_tile  # noqa: E402

from bake.shared import cover_codecs as cover  # noqa: E402
from bake.shared import noise as lattice  # noqa: E402

LOOK_RANGE = 2.0
ALBEDO = "assets/floors/floor_albedo_height.webp"
NORMALS = "assets/floors/floor_normals.webp"
TABLE = "data/render/floor_tiles.json"
SEEP = 1.5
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


LOT = [0, 0]


def cell_hash(ix, iy):
    return lattice.cell_hash(np.asarray(ix, dtype=np.int64) + LOT[0], np.asarray(iy, dtype=np.int64) + LOT[1])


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
    return dict(h=h, stone=face, crack=crack, hash=(h0, h1, h2), edge=edge_in, foot=foot, gone=gone, cracked=(crack > 0.2) if kind == FLAGS else np.zeros(x.shape, bool))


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


def render(draw, period, texels=TEXELS, wrapped=True, stones_noise=None, chunk=64, origin=(0.0, 0.0), pixel_override=None, lot=(0, 0)):
    sp = Space(period, wrapped, stones_noise or NOISE)
    out = None
    LOT[:] = lot
    for start in range(0, texels, chunk):
        x, y = grid(period, texels, slice(start, min(texels, start + chunk)))
        parts = draw(sp, x + origin[0], y + origin[1], pixel_override or period / texels)
        if out is None:
            out = np.zeros((texels, texels, parts.shape[-1]), np.float32)
        out[start:start + x.shape[0]] = parts
    LOT[:] = (0, 0)
    return out


NOISE = Noise()


def street_draw(lay, wear):
    def draw(sp, x, y, pixel):
        rgb, h, slope = stones_look(sp, x, y, lay, wear, pixel)
        return channels(np.power(np.maximum(rgb, 0.0), 1.0 / 2.2), h, slope[0], slope[1], 0.0)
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


def fbm_noise(sp, x, y, scale_x, scale_y=None, offset=(0.0, 0.0), second=False):
    scale_y = scale_x if scale_y is None else scale_y
    if sp.wrapped:
        scale_x = max(1, int(np.rint(sp.P * scale_x / fbm_tile.SPAN))) * fbm_tile.SPAN / sp.P
        scale_y = max(1, int(np.rint(sp.P * scale_y / fbm_tile.SPAN))) * fbm_tile.SPAN / sp.P
    return fbm_tile.fbm_at(x * scale_x + offset[0], y * scale_y + offset[1], fbm_tile.SECOND if second else (0, 0))[0]


def bend(period, scale):
    return max(1, int(np.rint(period * scale / fbm_tile.SPAN))) * fbm_tile.SPAN / period


def lerp3(a, b, t):
    return mix(np.array(a), np.array(b), np.asarray(t)[..., None])


def with_fine(draw, scale, low, span):
    def fine(sp, x, y, pixel):
        out = draw(sp, x, y, pixel)
        out[..., :3] *= (low + fbm_noise(sp, x, y, scale) * span)[..., None]
        return out
    return fine


SINE_DTYPE = np.float64


def dw_hash(a, b):
    a, b = np.asarray(a, SINE_DTYPE) + LOT[0], np.asarray(b, SINE_DTYPE) + LOT[1]
    s = np.sin(a * SINE_DTYPE(127.1) + b * SINE_DTYPE(311.7)) * SINE_DTYPE(43758.5453)
    return (s - np.floor(s)).astype(np.float64)


def dwarven_tiles(sp, x, y, pixel):
    band_size = 4.8
    band = np.floor(y / band_size)
    fy = y - band * band_size
    bw = wrap(band, int(np.rint(sp.P / band_size)) if sp.wrapped else None)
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
    slabs = int(np.rint(sp.P / slab)) if sp.wrapped else None
    cx, cy = wrap(cell_x, slabs), wrap(cell_y, slabs)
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


def planks(sp, x, y, pixel, grain=True):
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
    kx = bend(sp.P, 0.6) if sp.wrapped else 0.6
    ky = bend(sp.P, 9.0) if sp.wrapped else 9.0
    if grain:
        wood = wood * (0.9 + fbm_tile.fbm_at(x * kx + cw * 3.1, y * ky + rw * 3.1, (0, 0))[0] * 0.2)[..., None]
    sharp = 1.0 - smoothstep(0.1, 0.3, pixel / width)
    colour = mix(wood, np.array([0.22, 0.18, 0.14]), (np.maximum(seam, butt) * 0.75 * sharp)[..., None])
    return colour, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), np.zeros(x.shape)


def loose_stones(sp, x, y, cell, chance, pixel):
    return loose_cells(sp, x, y, cell, chance, pixel)[:3]


def loose_cells(sp, x, y, cell, chance, pixel):
    nc = sp.cells(cell)
    if sp.wrapped:
        cell = sp.P / nc
    qx, qy = x / cell, y / cell
    cx, cy = np.floor(qx), np.floor(qy)
    ci, cj = wrap(cx.astype(np.int64), nc), wrap(cy.astype(np.int64), nc)
    rank = cell_hash(ci + 31, cj + 17)
    present = rank <= chance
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
    return np.where(present, cover, 0.0), np.where(present, lit, 0.0), np.where(present, cell_hash(ci + 13, cj + 29), 0.0), rank


EARTH_LOW, EARTH_HIGH = (0.44, 0.38, 0.30), (0.55, 0.49, 0.39)


def earth_colour(sp, x, y, pixel, patch=False):
    cover, _, z = loose_stones(sp, x, y, 0.4, 0.08, pixel)
    ground = lerp3(EARTH_LOW, EARTH_HIGH, fbm_noise(sp, x, y, 1.3))
    if patch:
        ground = lerp3(1.0, (1.06, 1.04, 1.0), smoothstep(0.55, 0.8, noise_at(sp, x, y, 0.35)) * 0.5) * ground
    stone = mix(np.array([0.42, 0.40, 0.36]), np.array([0.54, 0.52, 0.47]), z[..., None])
    return mix(ground, stone, (cover * 0.7)[..., None])


def earth(sp, x, y, pixel):
    return earth_colour(sp, x, y, pixel), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape)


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
    strew = strew * (1.0 - smoothstep(0.05, 0.2, pixel))
    under = mix(earth_colour(sp, x, y, pixel, patch=False), straw, 0.45)
    return mix(under, straw, strew[..., None]), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape)


BED_LOW, BED_HIGH = (0.5, 0.48, 0.43), (0.6, 0.57, 0.51)


BED_WET = (0.78, 0.8, 0.8)


def gravel(sp, x, y, pixel):
    keep = np.ones(x.shape)
    premult = np.zeros(x.shape + (3,))
    for layer, (cell, chance) in enumerate(((0.3, 0.55), (0.14, 0.75))):
        cover, lit, z = loose_stones(sp, x + layer * 17.3, y + layer * 17.3, cell, chance, pixel)
        pebble = mix(np.array([0.44, 0.42, 0.38]), np.array([0.64, 0.61, 0.55]), z[..., None]) * (0.85 + lit * 0.3)[..., None]
        a = cover * 0.85
        premult = premult * (1.0 - a)[..., None] + pebble * a[..., None]
        keep = keep * (1.0 - a)
    bed = lerp3(BED_LOW, BED_HIGH, fbm_noise(sp, x, y, 3.0)) * 0.55
    return premult + bed * keep[..., None], np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), 1.0 - keep


def bottom_pebbles(sp, x, y, pixel):
    cover, lit, z = loose_stones(sp, x, y, 0.55, 0.22, pixel)
    pebble = mix(np.array([0.24, 0.24, 0.22]), np.array([0.34, 0.33, 0.30]), z[..., None]) * (0.8 + lit * 0.3)[..., None]
    alpha = cover * 0.85
    return pebble * alpha[..., None], np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), alpha


def drift_noise(sp, x, y, scale, shift=(0.0, 0.0)):
    if sp.wrapped:
        count = max(1, int(np.rint(sp.P * scale)))
        scale = count / sp.P
    else:
        count = None
    qx, qy = x * scale + shift[0], y * scale + shift[1]
    fx, fy = np.floor(qx), np.floor(qy)
    tx, ty = qx - fx, qy - fy
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    ix, iy = fx.astype(np.int64), fy.astype(np.int64)

    def h(a, b):
        return cell_hash(wrap(ix + a, count), wrap(iy + b, count))
    return mix(mix(h(0, 0), h(1, 0), tx), mix(h(0, 1), h(1, 1), tx), ty)


def wet_gravel(sp, x, y, pixel):
    px = x + (drift_noise(sp, x, y, 1.2) - 0.5) * 0.37
    py = y + (drift_noise(sp, x, y, 1.2, (3.1, 7.7)) - 0.5) * 0.37
    keep = np.ones(x.shape)
    premult = np.zeros(x.shape + (3,))
    for layer, cell in enumerate((0.46, 0.21)):
        cover, lit, z = loose_stones(sp, px + layer * 17.3, py + layer * 17.3, cell, 0.78, pixel)
        pebble = mix(np.array([0.26, 0.20, 0.16]), np.array([0.75, 0.41, 0.27]), z[..., None])
        pebble = mix(pebble, np.array([0.94, 0.79, 0.52]), smoothstep(0.52, 0.93, z)[..., None]) * (0.85 + lit * 0.3)[..., None]
        a = cover * 0.85
        premult = premult * (1.0 - a)[..., None] + pebble * a[..., None]
        keep = keep * (1.0 - a)
    bed = lerp3(BED_LOW, BED_HIGH, fbm_noise(sp, x, y, 3.0)) * 0.55
    return (premult + bed * keep[..., None]) * np.array(BED_WET), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), 1.0 - keep


TRACK_PERIOD = 185.0 / 23.0
TRACK_LATTICE = np.array([[148, -111], [111, 148]], dtype=np.int64)
TRACK_FLAT = 298


def lattice_noise(qx, qy, period):
    fx, fy = np.floor(qx), np.floor(qy)
    tx, ty = qx - fx, qy - fy
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    ix, iy = fx.astype(np.int64), fy.astype(np.int64)

    def h(a, b):
        jx, jy = ix + a, iy + b
        if period is not None:
            jx, jy = fbm_tile.wrapped(jx, jy, period)
        return cell_hash(jx, jy)
    return mix(mix(h(0, 0), h(1, 0), tx), mix(h(0, 1), h(1, 1), tx), ty)


def road_surface(chance, low, high):
    def draw(sp, x, y, pixel):
        if sp.wrapped:
            turned_period, flat_period, flat_scale = TRACK_LATTICE, np.array([[TRACK_FLAT, 0], [0, TRACK_FLAT]], dtype=np.int64), TRACK_FLAT / sp.P
        else:
            turned_period, flat_period, flat_scale = None, None, 37.0
        tx = 0.8 * x - 0.6 * y
        ty = 0.6 * x + 0.8 * y
        first = smoothstep(0.3, 0.7, lattice_noise(tx * 23.0, ty * 23.0, turned_period))
        second = smoothstep(0.35, 0.75, lattice_noise(y * flat_scale + 5.0, x * flat_scale + 5.0, flat_period))
        fleck = (first - second) * 0.1 * (1.0 - smoothstep(0.01, 0.03, pixel))
        earth_ = mix(np.array(low), np.array(high), 0.5) * (0.88 + fbm_noise(sp, x, y, 9.0, 9.0, (1.3, 1.3)) * 0.24)[..., None]
        earth_ = earth_ * (1.0 + fleck)[..., None]
        surface = earth_
        for layer, (cell, rate) in enumerate(((0.45, chance), (0.19, chance * 1.6))):
            c, lit, z, _ = loose_cells(sp, x + layer * 31.7, y + layer * 31.7, cell, rate, pixel)
            pebble = mix(np.array([0.25, 0.24, 0.21]), np.array([0.4, 0.38, 0.34]), z[..., None]) * (0.82 + lit * 0.34)[..., None]
            surface = mix(surface, mix(earth_, pebble, 0.8), c[..., None])
        return surface, np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), np.zeros(x.shape)
    return draw


TRACK_LOW, TRACK_HIGH = (0.26, 0.23, 0.18), (0.37, 0.33, 0.26)
STONY_LOW, STONY_HIGH = (0.30, 0.29, 0.26), (0.43, 0.41, 0.36)
SAND_LOW, SAND_HIGH = (0.55, 0.51, 0.41), (0.62, 0.58, 0.47)
LITTER = (0.085, 0.066, 0.042)


def sand(sp, x, y, pixel):
    return lerp3(SAND_LOW, SAND_HIGH, fbm_noise(sp, x, y, 2.5)), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), np.zeros(x.shape)


def grass(sp, x, y, pixel):
    fine = 1.0 + noise_at(sp, x, y, 5.0) * 0.06 / 0.95
    return np.stack([fine] * 3, -1), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), np.zeros(x.shape)


def forest(sp, x, y, pixel):
    share = smoothstep(0.55, 0.85, noise_at(sp, x, y, 1.3) * 0.7 + noise_at(sp, x, y, 4.1) * 0.3)
    return np.stack([share] * 3, -1), np.full(x.shape, 0.6), np.zeros(x.shape), np.zeros(x.shape), share * 0.14


BROKEN_REFERENCE = (0.455, 0.442, 0.41)


MUD_MEAN = np.array([0.3465, 0.2915, 0.2139])


def broken(sp, x, y, pixel):
    out = with_fine(street_draw(STREET_FLAGS, BROKEN_WEAR), 3.0, 0.94, 0.12)(sp, x, y, pixel)
    sub = Space(sp.P * 1.4, sp.wrapped, sp.noise)
    mud = earth_colour(sub, x * 1.4, y * 1.4, pixel, patch=True) * np.array([0.7, 0.67, 0.62])
    patch = smoothstep(0.42, 0.72, noise_at(sp, x, y, 0.3, (2.7, 2.7)) * 0.7 + noise_at(sp, x, y, 1.1) * 0.3)
    low = 1.0 - smoothstep(0.12, 0.45, out[..., 3])
    wet = np.clip(np.maximum(low * smoothstep(0.05, 0.4, patch + low * 0.3), patch * smoothstep(0.6, 0.9, patch)), 0.0, 1.0) * 0.9
    out[..., :3] = out[..., :3] * (1.0 - wet)[..., None] + (mud - MUD_MEAN) / np.array(BROKEN_REFERENCE) * wet[..., None]
    out[..., 4:6] *= (1.0 - wet * 0.8 / 0.9)[..., None]
    out[..., 6] = 1.0 - wet
    return out


def rotated(matrix, x, y):
    return matrix[0][0] * x + matrix[1][0] * y, matrix[0][1] * x + matrix[1][1] * y


ROCK_TURN = {
    "warp": ((0.798636, 0.601815), (-0.601815, 0.798636)), "broad": ((0.920505, -0.390731), (0.390731, 0.920505)),
    "medium": ((0.484810, 0.874620), (-0.874620, 0.484810)), "fine": ((0.656059, -0.754710), (0.754710, 0.656059)),
    "grit": ((0.974370, 0.224951), (-0.224951, 0.974370))}


def rock_term(sp, x, y, name, scale, offset, second=False, scale_y=None):
    if sp.wrapped:
        kx = max(1, int(np.rint(sp.P * scale / fbm_tile.SPAN)))
        ky = kx if scale_y is None else max(1, int(np.rint(sp.P * scale_y / fbm_tile.SPAN)))
        sx, sy = kx * fbm_tile.SPAN / sp.P, ky * fbm_tile.SPAN / sp.P
        ux, uy = x * sx + offset[0], y * sy + offset[1]
        grad_scale = (sx, sy)
        turn = ((1.0, 0.0), (0.0, 1.0))
    else:
        ux, uy = rotated(ROCK_TURN[name], x * scale, y * (scale if scale_y is None else scale_y)) if name else (x * scale, y * scale)
        ux, uy = ux + offset[0], uy + offset[1]
        grad_scale = (scale, scale)
        turn = ROCK_TURN[name]
    value, gx, gy = fbm_tile.fbm_at(ux, uy, fbm_tile.SECOND if second else (0, 0))
    return value, (gx * turn[0][0] + gy * turn[0][1]) * grad_scale[0], (gx * turn[1][0] + gy * turn[1][1]) * grad_scale[1]


def rock_cells(sp):
    return int(np.rint(sp.P * 0.62)) if sp.wrapped else None


def rock(sp, x, y, pixel):
    warp_r = rock_term(sp, x, y, "warp", 1.1, (2.1, 7.3))[0]
    warp_a = rock_term(sp, x, y, "warp", 1.1, (2.1, 7.3), second=True)[0]
    wx, wy = warp_r - 0.5, warp_a - 0.5
    cells = rock_cells(sp)
    rate = cells / sp.P if sp.wrapped else 0.62
    qx, qy = x * rate + wx * 0.32, y * rate + wy * 0.32
    base_x, base_y = np.floor(qx), np.floor(qy)
    fx, fy = qx - base_x, qy - base_y
    bi, bj = base_x.astype(np.int64), base_y.astype(np.int64)
    d1 = np.full(x.shape, 8.0)
    d2 = np.full(x.shape, 8.0)
    best = [bi.copy(), bj.copy()]
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ci, cj = wrap(bi + dx, cells), wrap(bj + dy, cells)
            ox = cell_hash(ci + 11, cj + 3) * 0.78 + 0.11
            oy = cell_hash(ci + 29, cj + 17) * 0.78 + 0.11
            rx, ry = dx + ox - fx, dy + oy - fy
            d = rx * rx + ry * ry
            first = d < d1
            second_ = ~first & (d < d2)
            d2 = np.where(first, d1, np.where(second_, d, d2))
            d1 = np.where(first, d, d1)
            best[0] = np.where(first, ci, best[0])
            best[1] = np.where(first, cj, best[1])
    plate_tone = np.full(x.shape, 0.5) if sp.wrapped else cell_hash(best[0] + 53, best[1] + 71)
    edge = np.sqrt(d2) - np.sqrt(d1)
    detail_fade = 1.0 - smoothstep(0.08, 0.28, pixel)
    seam = (1.0 - smoothstep(0.015, 0.055 + pixel * 0.9, edge)) * detail_fade
    bevel = smoothstep(0.03, 0.14, edge)
    broad = rock_term(sp, x, y, "broad", 0.45, (4.1, 9.3))[0] if not sp.wrapped else 0.5
    strata_x, strata_y = x * 1.3 + wx * 0.5, y * 2.4 + wy * 0.5
    strata = rock_term_xy(sp, x, y, 1.3, 2.4, (3.7 + wx * 0.5, 11.2 + wy * 0.5)) if sp.wrapped else fbm_tile.fbm_at(strata_x + 3.7, strata_y + 11.2, fbm_tile.SECOND)[0]
    medium = rock_term(sp, x, y, "medium", 3.6, (11.7, 2.9))
    fine = rock_term(sp, x, y, "fine", 10.5, (1.3, 6.4))
    micro = medium[0] * 0.65 + fine[0] * 0.35
    grit = rock_term(sp, x, y, "grit", 22.0, (6.2, 4.7), second=True)[0]
    sm = medium[1] * 0.65, medium[2] * 0.65
    sf = fine[1] * 0.35, fine[2] * 0.35
    slope_x = -(sm[0] + sf[0]) * 0.22 * detail_fade
    slope_y = -(sm[1] + sf[1]) * 0.22 * detail_fade
    shade = 0.80 + broad * 0.18 + (plate_tone - 0.5) * 0.18 + (strata - 0.5) * 0.22 + (micro - 0.5) * 0.30 * detail_fade + (grit - 0.5) * 0.16 * detail_fade
    tint = mix(np.array([0.95, 0.96, 0.99]), np.array([1.06, 1.03, 0.98]), (plate_tone * 0.6 + strata * 0.4)[..., None])
    factor = tint * (shade * (1.0 - seam * 0.68 * 0.48))[..., None]
    height = np.clip(0.45 + bevel * 0.28 + (micro - 0.5) * 0.25 - seam * 0.32, 0.12, 0.92)
    return factor, height, slope_x, slope_y


def rock_term_xy(sp, px, py, scale_x, scale_y, offset):
    offset = (offset[0], offset[1])
    kx = max(1, int(np.rint(sp.P * scale_x / fbm_tile.SPAN)))
    ky = max(1, int(np.rint(sp.P * scale_y / fbm_tile.SPAN)))
    return fbm_tile.fbm_at(px * kx * fbm_tile.SPAN / sp.P + offset[0], py * ky * fbm_tile.SPAN / sp.P + offset[1], fbm_tile.SECOND)[0]


def absolute(fn, base):
    def draw(sp, x, y, pixel):
        out = fn(sp, x, y, pixel)
        mask = out[4] if len(out) > 4 else 0.0
        return channels(np.nan_to_num(out[0] / np.array(base), nan=1.0), out[1], out[2], out[3], mask)
    return draw


def street_material(lay, wear, base, period=8.0, lot=(0, 0)):
    return dict(draw=with_fine(street_draw(lay, wear), 3.0, 0.94, 0.12), period=period, base=base, lot=lot)


MATERIALS = {
    "street_flags": street_material(STREET_FLAGS, STREET_WEAR, (0.455, 0.442, 0.41), lot=(61913, 34941)),
    "setts": street_material(COBBLES, STREET_WEAR, (0.45, 0.437, 0.405)),
    "field": street_material(FIELD, STREET_WEAR, (0.455, 0.442, 0.41), lot=(1515, 855)),
    "flags": street_material(FLAGS, TILE_WEAR, (0.42, 0.405, 0.355), lot=(7070, 3990)),
    "broken_flags": dict(draw=broken, period=16.0, lot=(77176, 65844), base=BROKEN_REFERENCE),
    "dwarven_tiles": dict(draw=absolute(dwarven_tiles, (0.383, 0.373, 0.354)), period=19.2, lot=(2205, 4095), base=(0.383, 0.373, 0.354)),
    "dwarven_grand": dict(draw=absolute(dwarven_grand, (0.352, 0.357, 0.372)), period=12.8, base=(0.352, 0.357, 0.372)),
    "planks": dict(draw=absolute(planks, (0.449, 0.372, 0.283)), period=16.0, base=(0.449, 0.372, 0.283)),
    "rushes": dict(draw=absolute(rushes, (0.63, 0.565, 0.395)), period=16.0, base=(0.63, 0.565, 0.395)),
    "earth": dict(draw=absolute(earth, (0.495, 0.435, 0.345)), period=16.0, base=(0.495, 0.435, 0.345)),
    "gravel": dict(draw=absolute(gravel, (0.517, 0.507, 0.488)), period=8.0, base=(0.517, 0.507, 0.488)),
    "rock": dict(draw=absolute(rock, (1.0, 1.0, 1.0)), period=16.0, base=(1.0, 1.0, 1.0)),
    "wet_gravel": dict(draw=absolute(wet_gravel, (0.45, 0.4, 0.35)), period=8.0, base=(0.45, 0.4, 0.35)),
    "trail": dict(draw=absolute(road_surface(0.1, TRACK_LOW, TRACK_HIGH), (0.315, 0.28, 0.22)), period=TRACK_PERIOD, base=(0.315, 0.28, 0.22)),
    "dirt": dict(draw=absolute(road_surface(0.14, TRACK_LOW, TRACK_HIGH), (0.315, 0.28, 0.22)), period=TRACK_PERIOD, base=(0.315, 0.28, 0.22)),
    "stony": dict(draw=absolute(road_surface(0.42, STONY_LOW, STONY_HIGH), (0.365, 0.35, 0.31)), period=TRACK_PERIOD, base=(0.365, 0.35, 0.31)),
    "sand": dict(draw=absolute(sand, (0.585, 0.545, 0.44)), period=16.0, base=(0.585, 0.545, 0.44)),
    "grass": dict(draw=absolute(grass, (1.0, 1.0, 1.0)), period=8.0, base=(1.0, 1.0, 1.0)),
    "forest": dict(draw=absolute(forest, (1.0, 1.0, 1.0)), period=16.0, lot=(71274, 42651), base=(1.0, 1.0, 1.0)),
    "bottom_pebbles": dict(draw=absolute(bottom_pebbles, (0.29, 0.285, 0.26)), period=8.0, lot=(43452, 65346), base=(0.29, 0.285, 0.26)),
}


FLAG_COLOUR = np.array([0.42, 0.405, 0.355])
SETT_COLOUR = np.array([0.37, 0.355, 0.315])
MARBLE_COLOUR = FLAG_COLOUR * 0.4 + np.array([0.66, 0.65, 0.62]) * 0.6
BED_SILT = np.array([0.285, 0.27, 0.21])
DWARVEN_TILE = np.array([0.383, 0.373, 0.354])
DWARVEN_GRAND = np.array([0.352, 0.357, 0.372])
PLANK_COLOUR = np.array([0.449, 0.372, 0.283])
RUSH_COLOUR = np.array([0.63, 0.565, 0.395])


def part(ground=0.0, colour=(0.0, 0.0, 0.0), ground_stains=(), colour_stains=()):
    return {"ground": float(ground), "colour": [float(c) for c in colour], "ground_stains": list(ground_stains), "colour_stains": list(colour_stains)}


def line(layer, stain, base=None, tint=None, scale=1.0, slope_scale=1.0, wet=None, stain2="same", march=0.0, rocky=0.0):
    return {"layer": layer, "scale": scale, "slope_scale": slope_scale, "stain": stain, "stain2": stain if stain2 == "same" else stain2, "wet": wet,
            "base": base or part(), "tint": tint or part(), "march": march, "rocky": rocky}


RIVER_BED_FIT = np.array([0.8176, 0.8296, 0.7711])
G_, S_, D_, K_ = "stain_ground", "stain_stone", "stain_dwarven", "stain_track"
WG_, WE_ = "stain_worn_grass", "stain_worn_earth"
WORN_STEADY = 0.98
RAW = {
    "street_flags": line("street_flags", "stain_street", tint=part(0, (0.455, 0.442, 0.41), (), ("stain_street",)), march=1.0),
    "paving": line("street_flags", "stain_street", tint=part(0, (0.455, 0.442, 0.41), (), ("stain_street",)), march=1.0),
    "setts": line("setts", "stain_street", tint=part(0, (0.45, 0.437, 0.405), (), ("stain_street",)), march=1.0),
    "setts_road": line("setts", "stain_stone", tint=part(0, SETT_COLOUR, (), (S_,)), march=1.0),
    "field": line("field", "stain_stone", tint=part(0, SETT_COLOUR, (), (S_,)), march=1.0),
    "flags": line("flags", "stain_tile", tint=part(0.62, FLAG_COLOUR * 0.38, (G_, S_), (S_,)), scale=1.8, slope_scale=1.8, march=1.0),
    "marble": line("flags", "stain_stone", base=part(0.22, MARBLE_COLOUR * 0.18, (G_,), ()), tint=part(0.33, MARBLE_COLOUR * 0.27, (G_, S_), (S_,)),
                   scale=0.8, slope_scale=0.48, march=1.0),
    "broken_flags": line("broken_flags", "stain_tile", base=part(0, MUD_MEAN), tint=part(0.55, FLAG_COLOUR * 0.45, (G_, S_), (S_,)), march=1.0),
    "dwarven_tiles": line("dwarven_tiles", "stain_dwarven", base=part(0.15, (0, 0, 0), (G_,), ()), tint=part(0, DWARVEN_TILE * 0.85, (), (D_,))),
    "dwarven_grand": line("dwarven_grand", None, base=part(0.12, (0, 0, 0), (G_,), ()), tint=part(0, DWARVEN_GRAND * 0.88)),
    "planks": line("planks", "stain_ground_soft", base=part(0.4, (0, 0, 0), (G_,), ()), tint=part(0, PLANK_COLOUR * 0.6)),
    "rushes": line("rushes", "stain_ground_soft", base=part(0.4, (0, 0, 0), (G_,), ()), tint=part(0, RUSH_COLOUR * 0.6)),
    "earth": line("earth", "stain_ground_soft", base=part(0.45, (0, 0, 0), (G_,), ()), tint=part(0, np.array([0.495, 0.435, 0.345]) * 0.55)),
    "gravel": line("gravel", "stain_ground_soft", base=part(0.45, (0, 0, 0), (G_,), ()), tint=part(0, (0.517, 0.507, 0.488))),
    "wet_gravel": line("wet_gravel", "stain_ground_soft", base=part(0, BED_SILT * 0.45 * np.array(BED_WET), (), (G_,)), tint=part(0, (0.45, 0.4, 0.35)), wet=list(BED_WET)),
    "rock": line("rock", "stain_plates", tint=part(1.0, (0, 0, 0), (G_,), ()), stain2="stain_rock", rocky=1.0),
    "trail": line("trail", K_, tint=part(0, (0.315, 0.28, 0.22), (), (K_,))),
    "dirt": line("dirt", K_, tint=part(0, (0.315, 0.28, 0.22), (), (K_,))),
    "stony": line("stony", K_, tint=part(0, (0.365, 0.35, 0.31), (), (K_,))),
    "sand": line("sand", "stain_ground_soft", base=part(0.5, (0, 0, 0), (G_,), ()), tint=part(0, np.array([0.585, 0.545, 0.44]) * 0.5)),
    "grass": line("grass", "stain_grass", tint=part(1.0, (0, 0, 0), ("stain_grass",), ())),
    "forest": line("forest", G_, base=part(1.0, (0, 0, 0), (G_,), ()), tint=part(0, np.array(LITTER) * 0.14)),
    "river_bed": line("wet_gravel", "stain_ground_soft", base=part(0, BED_SILT * 0.45 * np.array(BED_WET) * RIVER_BED_FIT, (), (G_,)),
                      tint=part(0, np.array((0.45, 0.4, 0.35)) * RIVER_BED_FIT), wet=list(BED_WET)),
    "marsh": line("grass", "stain_grass", tint=part(0, (0.29, 0.32, 0.235), (), ("stain_grass",))),
    "bottom_pebbles": line("bottom_pebbles", "stain_bottom", base=part(0, (0.25, 0.245, 0.2), (), ("stain_bottom",)), tint=part(0, (0.29, 0.285, 0.26))),
    "grass_worn": line("grass", WG_, tint=part(1.0, (0, 0, 0), (WG_,), ())),
    "earth_worn": line("earth", WE_, base=part(0.45 * WORN_STEADY, (0, 0, 0), (WE_,), ()), tint=part(0, np.array([0.495, 0.435, 0.345]) * 0.55, (), (WE_,))),
    "sand_worn": line("sand", WE_, base=part(0.5 * WORN_STEADY, (0, 0, 0), (WE_,), ()), tint=part(0, np.array([0.585, 0.545, 0.44]) * 0.5, (), (WE_,))),
    "gravel_worn": line("gravel", WE_, base=part(0.45 * WORN_STEADY, (0, 0, 0), (WE_,), ()), tint=part(0, (0.517, 0.507, 0.488), (), (WE_,))),
}
WORN = {"grass": "grass_worn", "earth": "earth_worn", "sand": "sand_worn", "gravel": "gravel_worn"}
PER_CHANNEL = (WG_, WE_)
FITTED_ROWS = ("grass_worn",)
RAW_STAINS = ("stain_feet",)

KINDS = {0: "grass", 1: "forest", 2: "rock", 3: "street_flags", 4: "river_bed", 5: "marsh", 8: "earth", 9: "sand"}
BEDS = {"terrain_types": {4: "river_bed", 5: "marsh", 6: "river_bed", 7: "bottom_pebbles"}, "floor_kinds": {8: "sand", 10: "wet_gravel"}}
ROAD_STYLES = {0: "trail", 1: "dirt", 2: "stony", 3: "paving"}

_POP = {}


def stain_population(name):
    if name not in _POP:
        _POP[name] = np.mean([stain_full(name, wrapped=False, origin=(500.0 + 64.0 * i, 700.0 + 64.0 * j), texels=128)[..., :3].mean((0, 1))
                              for i in range(8) for j in range(8)], axis=0)
    return _POP[name]


def folded(entry):
    out = dict(entry)
    for key in ("base", "tint"):
        p = entry[key]
        g, c = np.ones(3), np.ones(3)
        for n in p["ground_stains"]:
            g = g * stain_population(n)
        for n in p["colour_stains"]:
            c = c * stain_population(n)
        ground = [round(float(p["ground"] * v), 4) for v in g] if any(n in PER_CHANNEL for n in p["ground_stains"]) else round(float(p["ground"] * g.mean()), 4)
        out[key] = {"ground": ground, "colour": [round(float(a * v), 5) for a, v in zip(p["colour"], c, strict=False)]}
    return out


def lines(albedo=None, normals=None):
    rows = {name: folded(entry) for name, entry in RAW.items()}
    if albedo is not None:
        for name in FITTED_ROWS:
            have = means(albedo, normals, {name: rows[name]})[name]["ground"]
            scale = stain_population(WG_) / np.array(have)
            for key in ("base", "tint"):
                part = rows[name][key]
                grounds = part["ground"] if isinstance(part["ground"], list) else [part["ground"]] * 3
                part["ground"] = [round(float(g * s), 4) for g, s in zip(grounds, scale, strict=False)]
                part["colour"] = [round(float(c * s), 5) for c, s in zip(part["colour"], scale, strict=False)]
    return rows


def population_mean(name, windows=3, texels=TEXELS):
    spec = MATERIALS[name]
    total = np.zeros(3)
    for i in range(windows):
        for j in range(windows):
            a = render(spec["draw"], spec["period"], texels, wrapped=False, origin=(40.0 + spec["period"] * i, 60.0 + spec["period"] * j))
            total += a[..., :3].mean((0, 1))
    return total / windows ** 2


def calibrate(names=None):
    gains = {}
    for name, spec in MATERIALS.items():
        if names and name not in names:
            continue
        tile = render(spec["draw"], spec["period"], TEXELS, lot=spec.get("lot", (0, 0)))[..., :3].mean((0, 1))
        gains[name] = [round(float(v), 4) for v in population_mean(name) / tile]
        print(name, gains[name], flush=True)
    return gains


NOTES = {
    "gravel": "mask = pebble cover; look = bed and pebbles together: colour = base * (1 - mask) + tint * look * 2",
    "wet_gravel": "as gravel (the wet bed's pebbles drifted by noise, BED_WET folded in)",
    "bottom_pebbles": "as gravel",
    "forest": "look.rgb = litter share, mask = 0.14 * share",
    "broken_flags": "period 16: the stones and the mud in one picture",
}

STAIN_PERIOD = 64.0
STAIN_TEXELS = 256
STAIN_OVERSAMPLE = 4
STAIN = "assets/floors/floor_stain.webp"


def stain_street(mottled):
    def draw(sp, x, y, pixel):
        macro = noise_at(sp, x, y, 0.13, (4.7, 11.3))
        damp = smoothstep(0.45, 0.82, noise_at(sp, x, y, 0.31, (23.1, 7.9)))
        factor = lerp3((0.95, 0.96, 1.02), (1.05, 1.01, 0.94), macro) * mix(1.0, 0.88, damp * 0.45)[..., None]
        if mottled:
            factor = factor * (0.9 + sp.sn(x, y, 9.0, (0.29, 0.61))[..., 0] * 0.2)[..., None]
        return factor, smoothstep(0.58, 0.84, noise_at(sp, x, y, 0.24, (17.3, 9.1)))
    return draw


def stain_tile(sp, x, y, pixel):
    stone, share = stain_street(False)(sp, x, y, pixel)
    return stone * stain_ground(sp, x, y, pixel)[0], share


def stain_dwarven(sp, x, y, pixel):
    worn = smoothstep(0.45, 0.8, noise_at(sp, x, y, 0.4) * 0.7 + noise_at(sp, x, y, 2.1) * 0.3)
    return lerp3((1.0, 1.0, 1.0), (1.12, 1.1, 1.06), worn * 0.4), np.zeros(x.shape)


def stain_ground(sp, x, y, pixel):
    f = 0.82 + noise_at(sp, x, y, 0.11) * 0.26
    return np.stack([f] * 3, -1), np.zeros(x.shape)


def stain_ground_soft(sp, x, y, pixel):
    return 1.0 + 0.35 * (stain_ground(sp, x, y, pixel)[0] / 0.95 - 1.0), np.zeros(x.shape)


def stain_grass(sp, x, y, pixel):
    ground = stain_ground(sp, x, y, pixel)[0]
    tint = lerp3((1.0, 1.0, 1.0), (1.03, 1.0, 0.94), noise_at(sp, x, y, 0.055) * 0.55)
    dark = lerp3((1.0, 1.0, 1.0), (0.84, 0.88, 0.82), smoothstep(0.62, 0.87, noise_at(sp, x, y, 0.34)) * 0.35)
    return tint * dark * ground, np.zeros(x.shape)


BOTTOM_MEAN = (0.25, 0.245, 0.2)


def stain_bottom(sp, x, y, pixel):
    n = noise_at(sp, x, y, 0.5) * 0.7 + noise_at(sp, x, y, 2.1) * 0.3
    ground = lerp3((0.22, 0.22, 0.18), (0.30, 0.29, 0.23), n)
    weed = smoothstep(0.58, 0.72, noise_at(sp, x, y, 0.7, (4.0, 4.0)) * 0.7 + noise_at(sp, x, y, 2.9) * 0.3)
    ground = mix(ground, np.array([0.13, 0.17, 0.11]), (weed * 0.7)[..., None])
    return ground / np.array(BOTTOM_MEAN), np.zeros(x.shape)


def stain_track(sp, x, y, pixel):
    stretch = drift_noise(sp, x, y, 0.06, (3.7, 3.7))
    dry = smoothstep(0.58, 0.8, drift_noise(sp, x, y, 0.33, (5.1, 5.1))) * 0.5
    damp = smoothstep(0.62, 0.86, drift_noise(sp, x, y, 0.47, (11.7, 11.7))) * 0.45
    wear = lerp3(TRACK_LOW, TRACK_HIGH, fbm_noise(sp, x, y, 1.1)) / (np.array(TRACK_LOW) * 0.5 + np.array(TRACK_HIGH) * 0.5)
    factor = wear * (0.92 + stretch * 0.14)[..., None] * lerp3((1.0, 1.0, 1.0), (1.09, 1.07, 1.0), dry) * mix(1.0, 0.8, damp)[..., None]
    return factor, np.zeros(x.shape)


READ_SPREAD = 0.72


def widen(f):
    return 1.0 + (f - 1.0) / READ_SPREAD


def stain_rock(sp, x, y, pixel):
    broad = rock_term(sp, x, y, "broad", 0.45, (4.1, 9.3))[0]
    f = ((0.80 + broad * 0.18) / 0.89)[..., None] * stain_ground(sp, x, y, pixel)[0]
    return widen(f), np.zeros(x.shape)


def stain_plates(sp, x, y, pixel):
    tile = Space(16.0, sp.wrapped, sp.noise)
    warp_r = rock_term(tile, x, y, "warp", 1.1, (2.1, 7.3))[0]
    warp_a = rock_term(tile, x, y, "warp", 1.1, (2.1, 7.3), second=True)[0]
    wx, wy = warp_r - 0.5, warp_a - 0.5
    geometry = int(np.rint(16.0 * 0.62)) if sp.wrapped else None
    rate = geometry / 16.0 if sp.wrapped else 0.62
    tone_cells = int(np.rint(sp.P * rate)) if sp.wrapped else None
    qx, qy = x * rate + wx * 0.32, y * rate + wy * 0.32
    base_x, base_y = np.floor(qx), np.floor(qy)
    fx, fy = qx - base_x, qy - base_y
    bi, bj = base_x.astype(np.int64), base_y.astype(np.int64)
    d1 = np.full(x.shape, 8.0)
    best = [bi.copy(), bj.copy()]
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ci, cj = wrap(bi + dx, geometry), wrap(bj + dy, geometry)
            ox = cell_hash(ci + 11, cj + 3) * 0.78 + 0.11
            oy = cell_hash(ci + 29, cj + 17) * 0.78 + 0.11
            rx, ry = dx + ox - fx, dy + oy - fy
            d = rx * rx + ry * ry
            first = d < d1
            d1 = np.where(first, d, d1)
            best[0] = np.where(first, bi + dx, best[0])
            best[1] = np.where(first, bj + dy, best[1])
    tone = cell_hash(wrap(best[0], tone_cells) + 53, wrap(best[1], tone_cells) + 71)
    shade = 1.0 + (tone - 0.5) * 0.18 / 0.89
    low, high = np.array([0.95, 0.96, 0.99]), np.array([1.06, 1.03, 0.98])
    colour = (low + (high - low) * (tone * 0.6 + 0.2)[..., None]) / (low + (high - low) * 0.5)
    return widen(colour * shade[..., None]), np.zeros(x.shape)


WORN_BROAD = (0.17, 0.43)
WORN_TUFTS = (0.31, 0.77)
WORN_CELL = 16.0
WORN_SHEAR = 0.25
GRASS_REF = np.array([0.4157, 0.451, 0.3412])
EARTH_REF = np.array([0.52, 0.48, 0.40])
SCUFF_GRASS = np.array([0.41, 0.365, 0.285])
SCUFF_EARTH = np.array([0.385, 0.385, 0.29])


def worn_fields(sp, x, y):
    broad = sp.noise.at(x / STAIN_PERIOD + WORN_BROAD[0], y / STAIN_PERIOD + WORN_BROAD[1])
    tufts = sp.noise.at((x + WORN_SHEAR * y) / WORN_CELL + WORN_TUFTS[0], y / WORN_CELL + WORN_TUFTS[1])
    return broad, tufts


def stain_worn_grass(sp, x, y, pixel):
    broad, tufts = worn_fields(sp, x, y)
    fine = tufts[..., 3]
    crumb = 0.88 + fine * 0.24
    part = smoothstep(0.38, 0.56, broad[..., 1])
    blades = mix(tufts[..., 1], tufts[..., 2] * 0.82, part)
    straw = smoothstep(0.30, 0.66, blades * 0.42 + broad[..., 2] * 0.24 + broad[..., 3] * 0.16 + fine * 0.18)
    scuffed = smoothstep(0.56, 0.72, mix(tufts[..., 2], tufts[..., 0], part) * 0.55 + fine * 0.45)
    factor = lerp3((0.94, 0.965, 0.82), (1.075, 1.035, 0.90), straw)
    factor = factor * lerp3((0.955, 0.98, 0.94), (1.035, 1.012, 1.0), smoothstep(0.22, 0.72, broad[..., 0]))
    factor = mix(factor, SCUFF_GRASS / GRASS_REF * crumb[..., None], (scuffed * 0.3)[..., None])
    return factor * (WORN_STEADY * (0.935 + fine * 0.13))[..., None], np.zeros(x.shape)


def stain_worn_earth(sp, x, y, pixel):
    broad, tufts = worn_fields(sp, x, y)
    fine = tufts[..., 3]
    crumb = 0.88 + fine * 0.24
    dryness = broad[..., 0] * 0.62 + tufts[..., 0] * 0.38 + (fine - 0.5) * 0.10
    tread = tufts[..., 0] * 0.45 + (1.0 - broad[..., 0]) * 0.25 + broad[..., 3] * 0.12 + fine * 0.18
    dry = smoothstep(0.46, 0.72, dryness)
    damp = 1.0 - smoothstep(0.28, 0.52, dryness)
    worn = smoothstep(0.55, 0.70, tread)
    factor = lerp3((1.0, 1.0, 1.0), (1.10, 1.09, 1.06), dry) * lerp3((1.0, 1.0, 1.0), (0.80, 0.785, 0.76), damp)
    factor = mix(factor, SCUFF_EARTH / EARTH_REF * crumb[..., None], (worn * 0.5)[..., None])
    return factor * (0.935 + fine * 0.13)[..., None], np.zeros(x.shape)


def stain_feet(sp, x, y, pixel):
    broad, tufts = worn_fields(sp, x, y)
    return np.stack([tufts[..., 0], tufts[..., 3], broad[..., 0]], -1), broad[..., 1]


STAINS = {
    "stain_street": stain_street(True), "stain_stone": stain_street(False), "stain_tile": stain_tile, "stain_dwarven": stain_dwarven,
    "stain_ground": stain_ground, "stain_ground_soft": stain_ground_soft, "stain_grass": stain_grass, "stain_bottom": stain_bottom,
    "stain_track": stain_track, "stain_rock": stain_rock, "stain_plates": stain_plates,
    "stain_worn_grass": stain_worn_grass, "stain_worn_earth": stain_worn_earth, "stain_feet": stain_feet,
}


def stain_draw(name):
    def draw(sp, x, y, pixel):
        rgb, share = STAINS[name](sp, x, y, pixel)
        return channels(rgb, share, np.zeros(x.shape), np.zeros(x.shape), 0.5)
    return draw


def stain_full(name, wrapped=True, origin=(0.0, 0.0), texels=STAIN_TEXELS * STAIN_OVERSAMPLE, size=STAIN_PERIOD):
    return render(stain_draw(name), size, texels, wrapped=wrapped, origin=origin, chunk=32)


def stain_channels(name):
    full = stain_full(name)
    k = STAIN_OVERSAMPLE
    return full.reshape(STAIN_TEXELS, k, STAIN_TEXELS, k, -1).mean((1, 3))[..., [0, 1, 2, 3]]


def stain_lost(name):
    full = stain_full(name)
    k = STAIN_OVERSAMPLE
    boxed = full.reshape(STAIN_TEXELS, k, STAIN_TEXELS, k, -1).mean((1, 3))
    ref = full[..., [0, 1, 2, 3]]
    kept = np.var(boxed[..., [0, 1, 2, 3]], axis=(0, 1))
    total = np.var(ref, axis=(0, 1))
    return (1.0 - kept / np.maximum(total, 1e-12)).tolist()


def build_stain():
    layers = []
    for name in STAINS:
        c = stain_channels(name)
        if name in RAW_STAINS:
            rgba = np.clip(c, 0.0, 1.0)
        else:
            c = np.dstack([c[..., :3] / c[..., :3].mean((0, 1)), c[..., 3]])
            rgba = np.dstack([np.clip(c[..., :3] / LOOK_RANGE, 0.0, 1.0), np.clip(c[..., 3], 0.0, 1.0)])
        layers.append(np.rint(rgba * 255.0).astype(np.uint8))
    rows = -(-len(layers) // COLUMNS)
    sheet = np.zeros((rows * STAIN_TEXELS, COLUMNS * STAIN_TEXELS, 4), np.uint8)
    for index, layer in enumerate(layers):
        r, c = divmod(index, COLUMNS)
        sheet[r * STAIN_TEXELS:(r + 1) * STAIN_TEXELS, c * STAIN_TEXELS:(c + 1) * STAIN_TEXELS] = layer
    return sheet


GAIN = {
    "street_flags": (0.9986, 0.9991, 0.9997),
    "setts": (1.0004, 1.0019, 1.0039),
    "field": (1.0018, 1.002, 1.0024),
    "flags": (1.0027, 1.005, 1.008),
    "broken_flags": (1.0285, 1.0288, 1.029),
    "dwarven_tiles": (1.0097, 1.0097, 1.0097),
    "dwarven_grand": (0.9992, 0.9993, 0.9992),
    "planks": (0.9956, 0.9952, 0.9947),
    "rushes": (1.0003, 0.9999, 0.9999),
    "earth": (1.0001, 1.0001, 1.0001),
    "gravel": (1.0016, 1.0012, 1.0016),
    "rock": (0.9954, 0.9957, 0.9962),
    "wet_gravel": (1.0008, 0.9986, 0.9986),
    "trail": (0.9997, 0.9997, 0.9998),
    "dirt": (0.9996, 0.9995, 0.9992),
    "stony": (1.0003, 1.0003, 1.0003),
    "sand": (1.0, 1.0001, 1.0001),
    "grass": (0.999, 0.999, 0.999),
    "forest": (1.007, 1.007, 1.007),
    "bottom_pebbles": (0.9621, 0.964, 0.9645),
}


JOINT_SHADE = {"street_flags": 0.22, "setts": 0.09}
JOINT_HEIGHTS = (0.1, 0.5)


def layer_names():
    return list(MATERIALS)


def tile_channels(name, texels=TEXELS):
    spec = MATERIALS[name]
    out = render(spec["draw"], spec["period"], texels, lot=spec.get("lot", (0, 0)))
    out[..., :3] *= np.array(GAIN.get(name, (1.0, 1.0, 1.0)), dtype=np.float32)
    if name in JOINT_SHADE:
        out[..., :3] *= (1.0 - JOINT_SHADE[name] * (1.0 - smoothstep(*JOINT_HEIGHTS, out[..., 3])))[..., None]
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
        for sheet, part in zip(sheets, layer, strict=False):
            sheet[r * texels:(r + 1) * texels, c * texels:(c + 1) * texels] = part
    return sheets


def unpack(sheet, index, texels):
    r, c = divmod(index, COLUMNS)
    return sheet[r * texels:(r + 1) * texels, c * texels:(c + 1) * texels]


GROUND_LOOK = "assets/ground/ground_albedo_height.webp"
GROUND_SLOPE = "assets/ground/ground_normals.webp"
GROUND_COLUMNS = 2
PHOTOS = {"ground_forest_floor": 4, "ground_leaf_drift": 5, "ground_gravel": 7, "ground_heath_moss": 10, "ground_cracked_earth": 15,
          "ground_granite": 16, "ground_layered_rock": 17, "ground_dark_rock": 18, "ground_cave_rock": 25, "ground_snow": 27}
PHOTO_PERIOD = 3.2
PHOTO_SLOPE_GAIN = 3.0
PHOTO_HEIGHT_MEAN = 0.6
PHOTO_HEADROOM = (1.0, 1.25, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0, 16.0)
PHOTO_CLIPPED = 0.0003
SEAM_BLEND = 1.3
SEAM_LIMIT = 1.4
SEAM_FLOOR = 1.0
GS_CHROMA = (0.2, 0.3, 0.3, 0.3, 0.35, 0.2, 0.35, 0.3, 0.3, 0.4, 0.3, 0.3,
             0.55, 0.55, 0.65, 0.65, 0.55, 0.6, 0.55, 0.6, 0.6, 0.65, 0.55, 0.7, 0.65, 0.55, 0.7, 0.0)
GS_BUMP = (0.55, 0.55, 0.55, 0.6, 0.8, 0.8, 0.7, 0.8, 0.6, 0.5, 0.6, 0.85,
           1.0, 1.0, 0.85, 0.95, 0.95, 0.95, 0.95, 0.85, 0.95, 0.75, 0.65, 0.85, 0.75, 0.95, 0.85, 0.0)


def all_layer_names():
    return list(MATERIALS) + list(PHOTOS)


def ground_layer(sheet, ground):
    r, c = divmod(ground, GROUND_COLUMNS)
    return sheet[r * TEXELS:(r + 1) * TEXELS, c * TEXELS:(c + 1) * TEXELS]


_GROUND_SHEETS = []


def ground_sheets():
    if not _GROUND_SHEETS:
        for rel in (GROUND_LOOK, GROUND_SLOPE):
            path = os.path.join(ROOT, rel)
            if not os.path.isfile(path):
                raise SystemExit("the ground pack is not installed (missing %s): pull it with tools/store.sh" % rel)
            _GROUND_SHEETS.append(np.asarray(Image.open(path).convert("RGBA")))
    return _GROUND_SHEETS


def seam_ratio(layer):
    worst = 0.0
    for axis in (0, 1):
        across = np.abs(np.take(layer, 0, axis) - np.take(layer, -1, axis)).mean()
        within = np.abs(np.diff(layer, axis=axis)).mean()
        worst = max(worst, across / max(within, SEAM_FLOOR))
    return worst


def seamless(layer):
    n = layer.shape[0]
    w = np.sin(np.pi * (np.arange(n) + 0.5) / n) ** 2
    w = (w[:, None] * w[None, :])[..., None]
    return layer * w + np.roll(layer, (n // 2, n // 2), (0, 1)) * (1.0 - w)


def photo_channels(ground):
    look_sheet, slope_sheet = ground_sheets()
    colour = ground_layer(look_sheet, ground).astype(np.float64)
    lean = ground_layer(slope_sheet, ground).astype(np.float64)
    if seam_ratio(colour[..., :3]) > SEAM_BLEND:
        colour = seamless(colour)
    lean = lean[..., :2]
    if seam_ratio(lean) > SEAM_BLEND:
        lean = seamless(lean)
    rgb = colour[..., :3]
    ratio = rgb / np.maximum(rgb.mean((0, 1)), 1e-6)
    grey = (ratio * np.array([0.299, 0.587, 0.114])).sum(-1, keepdims=True)
    factor = grey + (ratio - grey) * GS_CHROMA[ground]
    head = next((k for k in PHOTO_HEADROOM if (factor / k > LOOK_RANGE).mean() <= PHOTO_CLIPPED), PHOTO_HEADROOM[-1])
    height = np.clip(colour[..., 3] / 255.0 - (colour[..., 3] / 255.0).mean() + PHOTO_HEIGHT_MEAN, 0.0, 1.0)
    slope = np.stack([lean[..., 0] / 255.0 * 2.0 - 1.0, -(lean[..., 1] / 255.0 * 2.0 - 1.0)], -1) * PHOTO_SLOPE_GAIN
    return np.concatenate([factor / head, height[..., None], slope, np.zeros(height.shape + (1,))], -1)


def photo_layer(name):
    return encode(photo_channels(PHOTOS[name]), TEXELS)


def build(texels=TEXELS, kept=None):
    held = kept[0].shape[0] // texels * COLUMNS if kept is not None else 0
    layers = []
    for index, name in enumerate(MATERIALS):
        if index < held:
            layers.append((unpack(kept[0], index, texels), unpack(kept[1], index, texels)))
        else:
            layers.append(encode(tile_channels(name, texels), texels))
    layers += [photo_layer(name) for name in PHOTOS]
    return pack(layers, texels)


def level_of(height):
    h = np.quantile(height, (np.arange(64) + 0.5) / 64)
    s = ((np.arange(32) + 0.5) / 32)[:, None]
    lo, hi = 0.0, 1.0
    for _ in range(24):
        mid = (lo + hi) / 2
        if np.clip(s + s * (1 - s) * SEEP * (mid - h), 0, 1).mean() < 0.5:
            lo = mid
        else:
            hi = mid
    return round((lo + hi) / 2, 4)


def channel_of(ground, c):
    return ground[c] if isinstance(ground, (list, tuple)) else ground


def means(albedo, normals, rows):
    out = {}
    for name, entry in rows.items():
        index = list(MATERIALS).index(entry["layer"])
        look = unpack(albedo, index, TEXELS)[..., :3].astype(float) / 255.0 * LOOK_RANGE
        bare = 1.0 - unpack(normals, index, TEXELS)[..., 2].astype(float) / 255.0
        share, colour = [], []
        for c in range(3):
            lit = look[..., c].mean()
            share.append(channel_of(entry["base"]["ground"], c) * bare.mean() + channel_of(entry["tint"]["ground"], c) * lit)
            colour.append(entry["base"]["colour"][c] * bare.mean() + entry["tint"]["colour"][c] * lit)
        out[name] = {"ground": float(round(share[0], 5)) if max(share) - min(share) < 1e-4 else [float(round(v, 5)) for v in share],
                     "colour": [float(round(v, 5)) for v in colour]}
    return out


def table(albedo, normals):
    names = list(MATERIALS)
    rows = lines(albedo, normals)
    held = means(albedo, normals, rows)
    levels = [level_of(unpack(albedo, i, TEXELS)[..., 3] / 255.0) for i in range(len(names))]
    stains = list(STAINS)
    return {
        "texels": TEXELS, "columns": COLUMNS, "look_range": LOOK_RANGE, "slope_range": SLOPE_RANGE,
        "layers": {name: {"layer": i, "period": round(spec["period"], 5), "gain": list(GAIN.get(name, (1.0, 1.0, 1.0))),
                          "level": levels[i],
                          **({"channels": NOTES[name]} if name in NOTES else {})}
                   for i, (name, spec) in enumerate(MATERIALS.items())},
        "materials": {name: {**{k: v for k, v in entry.items() if k not in ("layer", "stain", "stain2")}, "layer": names.index(entry["layer"]),
                             "period": round(MATERIALS[entry["layer"]]["period"], 5), "level": levels[names.index(entry["layer"])],
                             "stain": stains.index(entry["stain"]) if entry["stain"] else -1,
                             "stain2": stains.index(entry["stain2"]) if entry["stain2"] else -1, "mean": held[name]}
                      for name, entry in rows.items()},
        "worn": dict(WORN),
        "kinds": {str(k): v for k, v in KINDS.items()},
        "beds": {name: {str(k): v for k, v in rows_of.items()} for name, rows_of in BEDS.items()},
        "road_styles": {str(k): v for k, v in ROAD_STYLES.items()},
        "stain": {"texels": STAIN_TEXELS, "period": STAIN_PERIOD, "layers": {name: i for i, name in enumerate(STAINS)}},
        "land": land_table(albedo, normals)}


LAND_GROUND_LAYERS = (
    "grass", "grass", "grass", "earth", "ground_forest_floor", "ground_leaf_drift", "dirt", "ground_gravel", "dirt", "sand",
    "ground_heath_moss", "stony", "rock", "ground_gravel", "earth", "ground_cracked_earth", "ground_granite", "ground_layered_rock",
    "ground_dark_rock", "flags", "setts", "flags", "flags", "planks", "street_flags", "ground_cave_rock", "rushes", "ground_snow")
LAND_LITTER = (4, 5)
LAND_CROP_GROUND = 14
LAND_ROADS = {
    "unknown": ("dirt", None), "dirt": ("dirt", None), "grassy": ("dirt", None), "paved": ("field", "field"), "cobbles": ("field", "field"),
    "broken": ("broken_flags", "broken_flags"), "white_stone": ("street_flags", "street_flags"), "stony": ("stony", "stony"),
    "gravel": ("gravel", "gravel"), "rutted": ("dirt", None), "sand": ("sand", None), "mud": ("dirt", None),
    "flagstones": ("street_flags", "street_flags"), "setts": ("setts", "setts"), "dwarven_tiles": ("flags", "flags")}
LAND_WHITE_STONE = 1.45
LAND_FACES = {
    "rock": ("rock", (0.42, 0.40, 0.38)), "clay": ("earth", (0.47, 0.38, 0.28)),
    "sandstone": ("ground_layered_rock", ((0.72 + 0.80 + 0.55 + 0.62) / 4.0, (0.41 + 0.58 + 0.29 + 0.28) / 4.0, (0.20 + 0.36 + 0.15 + 0.15) / 4.0)),
    "ice": ("ground_snow", (0.74, 0.82, 0.87)), "bank": ("earth", (0.31, 0.23, 0.16)),
    "chalk": ("ground_granite", ((0.86 + 0.67) / 2.0, (0.85 + 0.67) / 2.0, (0.80 + 0.63) / 2.0))}
LAND_FACE_UP = 6.4
LAND_FACE_ALONG = 12.8
LAND_CROP_TINT = (1.10, 1.04, 0.84)
LAND_CROP_SPACING = cover._CROP_ROWS["crop_grain"][0]
LAND_TURN = 0
FACE_FAMILIES = ("rock", "clay", "sandstone", "ice", "bank", "chalk")


def srgb_linear(c):
    return cover.srgb_to_linear(np.asarray(c, np.float64))


def layer_pictures(albedo, normals, index):
    look = unpack(albedo, index, TEXELS)[..., :3].astype(np.float64) / 255.0 * LOOK_RANGE
    bare = 1.0 - unpack(normals, index, TEXELS)[..., 2].astype(np.float64) / 255.0
    return look.mean((0, 1)), float(bare.mean())


def absolute_part(part):
    ground = np.array(part["ground"]) if isinstance(part["ground"], list) else np.full(3, part["ground"])
    return ground * np.array(DEFAULT_GROUND) + np.array(part["colour"])


DEFAULT_GROUND = (0.32, 0.40, 0.23)


def rounded(v):
    return [float(round(float(x), 5)) for x in v]


def land_row(albedo, normals, layer_name, base, tint, slope_scale, period, **extra):
    index = all_layer_names().index(layer_name)
    look, bare = layer_pictures(albedo, normals, index)
    mean = np.asarray(base) * bare + np.asarray(tint) * look
    return {"layer": index, "period": period, "slope_scale": float(round(slope_scale, 5)), "base": rounded(base), "tint": rounded(tint), "mean": rounded(mean),
            "turn": LAND_TURN, "litter": 0, "crop": 0, **extra}


def photo_slope_scale(layer_name, ground=None):
    return GS_BUMP[PHOTOS[layer_name] if ground is None else ground] / PHOTO_SLOPE_GAIN if layer_name in PHOTOS else 1.0


def layer_period(layer_name):
    return PHOTO_PERIOD if layer_name in PHOTOS else MATERIALS[layer_name]["period"]


def grain_row(albedo, normals, layer_name, target, slope_scale, period, **extra):
    look, _ = layer_pictures(albedo, normals, all_layer_names().index(layer_name))
    return land_row(albedo, normals, layer_name, np.zeros(3), np.asarray(target) / np.maximum(look, 1e-6), slope_scale, period, **extra)


def muted_mean(layer):
    m = cover.srgb_to_linear(cover.LAYER_MEAN[layer])
    grey = float(m @ cover.LUMA)
    return grey + (m - grey) * cover.layer_chroma(layer)


def land_table(albedo, normals):
    rows = lines(albedo, normals)
    grounds = {}
    for ground, name in enumerate(LAND_GROUND_LAYERS):
        target = srgb_linear(cover.LAYER_MEAN[ground]) if ground == cover.L["snow"] else cover.layer_colour(ground)
        grounds[str(ground)] = grain_row(albedo, normals, name, target, photo_slope_scale(name, ground), layer_period(name),
                                         litter=1 if ground in LAND_LITTER else 0, crop=1 if ground == LAND_CROP_GROUND else 0)
    roads = {}
    for number, surface in enumerate(cover.ROAD_SURFACES):
        spec = cover.ROAD_ROWS[surface]
        name, stone = LAND_ROADS[surface]
        shade = np.asarray(spec[1])
        if stone is None:
            layer = cover.L[spec[0]]
            row = grain_row(albedo, normals, name, muted_mean(layer) * shade, spec[6], layer_period(name))
        else:
            entry = rows[stone]
            tint = absolute_part(entry["tint"]) * (LAND_WHITE_STONE if surface == "white_stone" else 1.0) * shade
            row = land_row(albedo, normals, name, absolute_part(entry["base"]), tint, spec[6], layer_period(name))
        paved_or_stone = surface in cover.ROAD_PAVED or surface in ("gravel", "stony")
        light = cover.ROAD_STONE_LIGHT if paved_or_stone else cover.ROAD_LIGHT
        roads[str(number)] = {**row, "soft": spec[2], "wander": spec[3], "rut": spec[7], "crown": spec[8], "light": [light[0], light[1]]}
    faces = {}
    for number, family in enumerate(FACE_FAMILIES):
        name, colour = LAND_FACES[family]
        faces[str(number)] = grain_row(albedo, normals, name, srgb_linear(colour), photo_slope_scale(name), layer_period(name))
        faces[str(number)]["period"] = [LAND_FACE_ALONG, LAND_FACE_UP]
    wear = [[verge, wander, crown, 0.0] for verge, wander, crown, _ in cover.ROAD_CONDITION_ROWS]
    crop = rounded(cover.layer_colour(cover.L["grass_wild"]) * np.array(LAND_CROP_TINT))
    return {"grounds": grounds, "roads": roads, "faces": faces, "wear": wear, "crop": {"colour": crop, "spacing": LAND_CROP_SPACING}}


def webp_bytes(pixels):
    out = io.BytesIO()
    Image.fromarray(pixels, "RGBA").save(out, format="WEBP", lossless=True, exact=True, method=6)
    return out.getvalue()


UID_LETTERS = "abcdefghijklmnopqrstuvwxy012345678"


def uid_of(res):
    left = int.from_bytes(hashlib.md5(res.encode()).digest()[:8], "big") >> 2
    text = ""
    while left:
        left, digit = divmod(left, len(UID_LETTERS))
        text = UID_LETTERS[digit] + text
    return "uid://" + text


def import_text(rel, rows):
    res = "res://" + rel
    stem = os.path.basename(rel)
    dest = "res://.godot/imported/%s-%s.bptc.ctexarray" % (stem, hashlib.md5(res.encode()).hexdigest())
    return "\n".join([
        "[remap]", "", 'importer="2d_array_texture"', 'type="CompressedTexture2DArray"', 'uid="%s"' % uid_of(res), 'path.bptc="%s"' % dest, "metadata={",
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
    parser.add_argument("--reuse", action="store_true", help="take the floors' own layers from the pack already in assets/floors instead of drawing them again")
    parser.add_argument("--calibrate", action="store_true", help="print the gains that match each tile's mean to today's")
    args = parser.parse_args()
    if args.calibrate:
        print(json.dumps(calibrate(), indent=1))
        return 0
    albedo, normals = build(kept=(np.asarray(committed(ALBEDO)), np.asarray(committed(NORMALS)))) if args.reuse else build()
    stain = build_stain()
    rows = albedo.shape[0] // TEXELS
    files = {ALBEDO: webp_bytes(albedo), NORMALS: webp_bytes(normals), ALBEDO + ".import": import_text(ALBEDO, rows).encode(),
             NORMALS + ".import": import_text(NORMALS, rows).encode(), STAIN: webp_bytes(stain),
             STAIN + ".import": import_text(STAIN, stain.shape[0] // STAIN_TEXELS).encode(), TABLE: (json.dumps(table(albedo, normals), indent=1) + "\n").encode()}
    stale = []
    for rel, data in files.items():
        path = os.path.join(ROOT, rel)
        if args.check:
            same = os.path.exists(path) and (Path(path).read_bytes() == data if not rel.endswith(".webp") else
                                              np.array_equal(np.asarray(committed(rel)), {ALBEDO: albedo, NORMALS: normals, STAIN: stain}[rel]))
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
