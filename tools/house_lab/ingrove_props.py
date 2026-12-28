from __future__ import annotations

import argparse
import math
import random
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab import vale_parts
from tools.house_lab.log_parts import Shape, unit

FOLDER = ROOT / "assets" / "house_parts" / "vale_village"
SHEET, CELL, SHARP = "ingrove_sheet.png", 512, 1024
CELLS = {"granite": (0, 0), "iron": (1, 0), "wood": (0, 1), "straw": (1, 1)}
PX, SETT, ROUND = 96, 0.27, 0.142
DEEP = 0.05
LANE, SQUARE = (16.0, 5.0), (16.0, 16.0)
BEAR = ((-4.3, 3.0), (-4.2, 3.28), (-3.5, 3.6), (-3.12, 3.8), (-2.98, 4.15), (-2.68, 4.08), (-2.55, 3.65), (-2.0, 3.5), (-1.2, 3.9), (-0.5, 3.76), (0.8, 3.4), (2.2, 3.52),
        (3.2, 3.22), (3.75, 2.62), (3.9, 2.2), (3.7, 1.95), (3.6, 1.3), (3.45, 0.7), (3.6, 0.3), (3.45, 0.0), (2.4, 0.0), (2.3, 0.28), (2.65, 0.6), (2.45, 1.15), (1.95, 1.3),
        (1.55, 0.85), (1.6, 0.35), (1.45, 0.0), (0.45, 0.0), (0.35, 0.28), (0.72, 0.6), (0.7, 1.2), (0.1, 1.42), (-0.85, 1.35), (-1.02, 0.9), (-0.95, 0.35), (-1.05, 0.0),
        (-2.0, 0.0), (-2.1, 0.28), (-1.75, 0.6), (-1.85, 1.15), (-2.15, 1.15), (-2.35, 0.7), (-2.3, 0.3), (-2.45, 0.0), (-3.4, 0.0), (-3.5, 0.28), (-3.1, 0.6), (-3.05, 1.4),
        (-2.95, 2.0), (-3.15, 2.45), (-3.7, 2.5), (-4.25, 2.72))
EYE, BEAR_FOOT = (-3.4, 3.22), 2.05


def noise(rng, wide, high, cells):
    small = Image.fromarray(rng.random((max(1, cells * high // wide), cells)).astype("f4"))
    return np.asarray(small.resize((wide, high), Image.BICUBIC))


def layered(rng, size, first):
    return sum(noise(rng, size, size, first * 2 ** i) / 2 ** i for i in range(5)) / 1.94 - 0.5


def sheet():
    rng, out = np.random.default_rng(752), np.zeros((2 * CELL, 2 * CELL, 3))
    speck = rng.random((CELL, CELL))
    speck = np.asarray(Image.fromarray(speck.astype("f4")).resize((CELL // 2, CELL // 2), Image.BOX).resize((CELL, CELL), Image.BICUBIC))
    cloud = layered(rng, CELL, 4)
    pictures = {"granite": (0.4 + 0.12 * cloud + 0.3 * (speck - 0.5))[..., None] * np.array((1.0, 0.99, 0.97)) + 0.1 * (speck > 0.78)[..., None]}
    rust = np.clip(layered(rng, CELL, 6) * 3.0 + 0.45, 0, 1)[..., None]
    pictures["iron"] = (0.21 + 0.1 * layered(rng, CELL, 24)[..., None]) * (1 - rust) * np.array((1.0, 0.98, 0.96)) + rust * np.array((0.38, 0.21, 0.12)) * (0.85 + 0.6 * cloud[..., None])
    along = np.asarray(Image.fromarray(rng.random((CELL // 4, 6)).astype("f4")).resize((CELL, CELL), Image.BICUBIC))
    pictures["wood"] = (0.66 + 0.42 * (along - 0.5) + 0.2 * cloud)[..., None] * np.array((0.66, 0.55, 0.43))
    fine = np.asarray(Image.fromarray(rng.random((CELL // 2, 10)).astype("f4")).resize((CELL, CELL), Image.BICUBIC))
    pictures["straw"] = (0.62 + 0.55 * (fine - 0.5) + 0.14 * cloud)[..., None] * np.array((0.98, 0.82, 0.5))
    for name, (x, y) in CELLS.items():
        out[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = pictures[name]
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype("u1"))


def in_bear(x, y):
    size = 40
    mask = Image.new("L", (10 * size, 6 * size), 0)
    ImageDraw.Draw(mask).polygon([((a + 5) * size, (b + 1) * size) for a, b in BEAR], fill=255)
    held = np.asarray(mask) > 127
    i, j = np.clip(((x + 5) * size).astype(int), 0, 10 * size - 1), np.clip(((y + 1) * size).astype(int), 0, 6 * size - 1)
    return held[j, i]


def setts(name, long, wide, bear=False):
    """Round stones laid in rows by hand, small flat coloured ones between them, over long x wide metres with a ragged border; `bear` lays the black bear
    in them that looks to -x. Returns the colour with its cut-out and the relief."""
    rng = np.random.default_rng(sum(map(ord, name)))
    cols, rows = round(long / SETT) + 4, round(wide / (SETT * 0.87)) + 4
    jx, jy = rng.uniform(-0.24, 0.24, (rows, cols)), rng.uniform(-0.24, 0.24, (rows, cols))
    sx = (np.arange(cols)[None] - 2 + 0.5 * (np.arange(rows)[:, None] % 2) + jx + 0.5) * SETT
    sy = (np.arange(rows)[:, None] - 2 + jy + 0.5) * SETT * 0.87
    chip = rng.random((rows, cols)) < 0.13
    grow = np.where(chip, -0.045, rng.uniform(-0.012, 0.018, (rows, cols)))
    light = rng.uniform(0.3, 0.5, (rows, cols))[..., None] * np.array((1.0, 0.965, 0.9)) * (1 + rng.uniform(-0.05, 0.05, (rows, cols, 3)))
    colours = np.array(((0.45, 0.2, 0.15), (0.5, 0.37, 0.16), (0.22, 0.32, 0.36), (0.27, 0.36, 0.22), (0.56, 0.52, 0.44)))
    light = np.where(chip[..., None], (0.55 * colours[rng.integers(0, len(colours), (rows, cols))] + 0.15) * rng.uniform(0.85, 1.15, (rows, cols, 1)), light)
    if bear:
        px, py = sx - long / 2, BEAR_FOOT - (sy - wide / 2)
        black = in_bear(px, py)
        light = np.where(black[..., None], np.array((0.062, 0.062, 0.07)) * rng.uniform(0.7, 1.5, (rows, cols, 1)), light)
        near = ~black & (np.any([in_bear(px + a, py + b) for a, b in ((0.3, 0), (-0.3, 0), (0, 0.3), (0, -0.3))], axis=0))
        light = np.where(near[..., None], light * 0.35 + np.array((0.5, 0.47, 0.41)) * 0.75, light)
        seen = np.hypot(px - EYE[0], py - EYE[1])
        light[np.unravel_index(np.argmin(seen), seen.shape)] = (0.78, 0.68, 0.4)
    w, h = round(long * PX), round(wide * PX)
    x, y = np.meshgrid((np.arange(w) + 0.5) / PX, (np.arange(h) + 0.5) / PX)
    warp = 0.014
    x2, y2 = x + warp * (noise(rng, w, h, 120) - 0.5) * 2, y + warp * (noise(rng, w, h, 120) - 0.5) * 2
    row0 = np.floor(y2 / (SETT * 0.87)).astype(int) + 2
    first, second, which = np.full((h, w), 9.0), np.full((h, w), 9.0), np.zeros((h, w), int)
    for dr in (-2, -1, 0, 1, 2):
        r = np.clip(row0 + dr, 0, rows - 1)
        col0 = np.floor(x2 / SETT - 0.5 * (r % 2)).astype(int) + 2
        for dc in (-2, -1, 0, 1, 2):
            c = np.clip(col0 + dc, 0, cols - 1)
            far = np.hypot(sx[r, c] - x2, sy[r, 0 * c + c] - y2) - grow[r, c]
            closer = far < first
            second = np.where(closer, first, np.minimum(second, far))
            which = np.where(closer, r * cols + c, which)
            first = np.where(closer, far, first)
    gap = second - first
    dome = np.clip(gap / 0.075, 0, 1) ** 0.6
    grit = noise(rng, w, h, 700)[..., None] - 0.5
    stone = light.reshape(-1, 3)[which] * (0.72 + 0.34 * dome[..., None]) * (1 + 0.3 * grit)
    joint = np.array((0.15, 0.135, 0.1)) * (1 + 0.8 * grit) * (0.9 + 0.5 * noise(rng, w, h, 40)[..., None] * np.array((0.8, 1.2, 0.6)))
    held = (np.clip((gap - 0.022) / 0.016, 0, 1) * np.clip((ROUND - first) / 0.014, 0, 1))[..., None]
    colour = joint * (1 - held) + stone * held
    wy = sy.reshape(-1)[which]
    lip = np.random.default_rng(5).uniform(0.02, 0.34, rows * cols)[which]
    edge = np.minimum(wy, wide - wy)
    cover = edge > lip + 0.06
    ground = dome * 0.03
    dy, dx = np.gradient(ground, 1 / PX)
    bump = np.stack([-dx * 1.4, dy * 1.4, np.ones_like(dx)], -1)
    bump /= np.linalg.norm(bump, axis=-1, keepdims=True)
    shown = np.dstack([np.clip(colour, 0, 1), cover.astype(float)])
    return Image.fromarray((shown * 255).astype("u1"), "RGBA"), Image.fromarray(((bump * 0.5 + 0.5) * 255).astype("u1"))


def uv(cell, u, v):
    x, y = CELLS[cell]
    return (x + 0.02 + 0.96 * (abs((u + 1.0) % 2.0 - 1.0))) / 2, (y + 0.02 + 0.96 * (abs((v + 1.0) % 2.0 - 1.0))) / 2


class Thing(Shape):
    """A prop drawn with the village's own sheet."""

    def quad(self, points, tone, cell, seed=0.0, scale=1.0):
        p = [np.asarray(q, float) for q in points]
        n = unit(np.cross(p[1] - p[0], p[-1] - p[0]))
        east = unit(p[1] - p[0])
        north = np.cross(n, east)
        self.flat(p, n, (tone,) * 3 if isinstance(tone, float) else tone, 1.0, [uv(cell, (q - p[0]) @ north * scale + seed, (q - p[0]) @ east * scale + seed) for q in p])

    def box(self, middle, size, tone, cell, turn=0.0, tilt=0.0, seed=0.0, scale=1.0):
        c, s, k, m = math.cos(turn), math.sin(turn), math.cos(tilt), math.sin(tilt)
        way = np.array(((c, 0, s), (0, 1, 0), (-s, 0, c))) @ np.array(((k, -m, 0), (m, k, 0), (0, 0, 1)))
        at = lambda x, y, z: np.asarray(middle, float) + way @ (np.array((x, y, z)) * np.asarray(size, float) / 2)
        for a, b in (((1, 0, 0), (0, 0, -1)), ((-1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0)), ((0, 0, -1), (-1, 0, 0)), ((0, 1, 0), (1, 0, 0)), ((0, -1, 0), (1, 0, 0))):
            n, e = np.array(a, float), np.array(b, float)
            up = np.cross(n, e)
            self.quad([at(*(n - e - up)), at(*(n + e - up)), at(*(n + e + up)), at(*(n - e + up))], tone, cell, seed, scale)

    def rod(self, path, radii, sides, tone, cell, seed=0.0, capped=True):
        path = [np.asarray(p, float) for p in path]
        rings, far = [], 0.0
        for i, (at, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            east = unit(np.cross(ahead, (0.0, 0.0, 1.0) if abs(ahead[2]) < 0.9 else (1.0, 0.0, 0.0)))
            north = np.cross(ahead, east)
            far += float(np.linalg.norm(at - path[i - 1])) if i else 0.0
            ways = [east * math.cos(math.tau * k / sides) + north * math.sin(math.tau * k / sides) for k in range(sides + 1)]
            rings.append([(self.vertex(at + w * reach, w, (tone,) * 3, 1.0, uv(cell, far + seed, k / sides * max(0.5, 6.0 * reach) + seed)), w) for k, w in enumerate(ways)])
        for low, high in pairwise(rings):
            for k in range(sides):
                self.face([low[k][0], low[k + 1][0], high[k + 1][0], high[k][0]], low[k][1] + low[k + 1][1])
        if capped:
            for ring, way in ((rings[0], path[0] - path[1]), (rings[-1], path[-1] - path[-2])):
                points = [self.rows[i][:3] for i, _ in ring[:-1]]
                self.flat(points, way, (tone * 0.9,) * 3, 1.0, [uv(cell, p[0] + p[1] + seed, p[2] + seed) for p in points])


def basin(name):
    """The granite basin of the fountain: a ring of cut blocks, the water in it and the block the bear stands on."""
    made, rng, count = Thing(name), random.Random(name), 18
    for k in range(count):
        a, b, tone = math.tau * k / count + 0.006, math.tau * (k + 1) / count - 0.006, rng.uniform(0.82, 1.0)
        section = ((2.62, -0.4), (3.1, -0.4), (3.14, 0.5), (3.24, 0.54), (3.22, 0.7), (2.6, 0.7), (2.62, 0.2))
        ring = [[np.array((math.sin(t) * r, y + rng.uniform(-0.004, 0.004), math.cos(t) * r)) for r, y in section] for t in (a, (a + b) / 2, b)]
        for low, high in pairwise(ring):
            for i in range(len(section)):
                j = (i + 1) % len(section)
                made.quad([low[i], high[i], high[j], low[j]], tone, "granite", rng.random(), 0.6)
        for points in (ring[0][::-1], ring[2]):
            made.quad(points, tone * 0.6, "granite")
    for k in range(count):
        a, b = math.tau * k / count, math.tau * (k + 1) / count
        made.flat([(0.0, 0.5, 0.0), (math.sin(a) * 2.68, 0.5, math.cos(a) * 2.68), (math.sin(b) * 2.68, 0.5, math.cos(b) * 2.68)], (0.0, 1.0, 0.0), (0.22, 0.42, 0.46), 1.0,
                  [uv("granite", x, z) for x, z in ((0.0, 0.0), (0.05, 0.0), (0.05, 0.05))])
    made.box((0.0, 0.42, 0.0), (2.3, 1.0, 2.3), 0.9, "granite", 0.35, 0.0, 0.3, 0.5)
    made.box((0.0, 1.02, 0.0), (1.95, 0.24, 1.95), 0.98, "granite", 0.35, 0.0, 0.7, 0.5)
    return made


def cage(name):
    """The bear trap: ten feet by ten feet of iron bars, its door hanging in the west side, red goo and gnawed bones left in the bars."""
    made, rng, half, high = Thing(name), random.Random(name), 1.52, 2.5
    for x in (-half, half):
        for z in (-half, half):
            made.box((x, high / 2, z), (0.12, high + 0.06, 0.12), 0.9, "iron", 0.0, 0.0, rng.random())
    for y in (0.08, 1.25, high):
        for way in (-1, 1):
            made.box((0.0, y, way * half), (2 * half, 0.09, 0.07), 0.95, "iron", 0.0, 0.0, rng.random())
            made.box((way * half, y, 0.0), (0.07, 0.09, 2 * half), 0.95, "iron", 0.0, 0.0, rng.random())
    count = 13
    for i in range(1, count):
        at = -half + 2 * half * i / count
        for way in (-1, 1):
            for x, z in ((at, way * half), (way * half, at)):
                bent = rng.uniform(-0.05, 0.05) * (rng.random() < 0.3)
                stain = rng.random() < 0.18
                made.rod([(x, 0.05, z), (x + bent, 0.9, z + bent), (x, high, z)], [0.028] * 3, 5, 1.0, "iron", rng.random(), False)
                if stain:
                    y = rng.uniform(0.5, 1.7)
                    ids = len(made.rows)
                    made.rod([(x, y, z), (x, y + rng.uniform(0.2, 0.5), z)], [0.036, 0.031], 5, 1.0, "granite", rng.random())
                    made.rows[ids:] = [(*row[:6], 0.62, 0.05, 0.04, *row[9:]) for row in made.rows[ids:]]
        made.box((at, high + 0.03, 0.0), (0.05, 0.035, 2 * half), 0.9, "iron", 0.0, 0.0, rng.random())
    for z in (-0.5, 0.5):
        made.box((-half - 0.03, 1.25, z), (0.08, high - 0.12, 0.08), 0.8, "iron", 0.0, 0.0, rng.random())
    made.box((-half - 0.09, 1.2, 0.42), (0.1, 0.26, 0.2), 0.75, "iron")
    for _ in range(7):
        a, x, z = rng.uniform(0, math.tau), rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)
        made.rod([(x, 0.06, z), (x + 0.32 * math.cos(a), 0.07, z + 0.32 * math.sin(a))], [0.03, 0.022], 5, 1.0, "straw")
    return made


def ring_fence(name):
    """The training ring: posts with two rows of rope round 4.2 m, a gap to step in on its west side."""
    made, rng, count, reach = Thing(name), random.Random(name), 14, 4.2
    posts = [(-math.cos(math.tau * (k + 0.5) / count) * reach, math.sin(math.tau * (k + 0.5) / count) * reach) for k in range(count)]
    for x, z in posts:
        lean = rng.uniform(-0.04, 0.04)
        made.rod([(x, -0.4, z), (x + lean, 1.18 + rng.uniform(-0.05, 0.06), z + lean)], [0.085, 0.07], 7, rng.uniform(0.75, 0.95), "wood", rng.random())
    for (x, z), (x2, z2) in pairwise(posts):
        for y in (0.55, 1.0):
            path = [(x + (x2 - x) * t, y - 0.09 * math.sin(math.pi * t), z + (z2 - z) * t) for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
            made.rod(path, [0.022] * 5, 4, 0.95, "straw", rng.random(), False)
    return made


def butts(name):
    """The archery range against the north wall: three thatch targets on their stands behind a pole fence 12 m long."""
    made, rng = Thing(name), random.Random(name)
    for n, x in enumerate((-3.8, 0.0, 3.8)):
        middle = np.array((x, 1.25, -1.2))
        lean = unit((0.0, 0.18, 1.0))
        east, up = np.array((1.0, 0.0, 0.0)), np.cross(lean, (1.0, 0.0, 0.0))
        spokes = [(math.cos(math.tau * k / 18), math.sin(math.tau * k / 18)) for k in range(18)]
        rim = lambda r, d, middle=middle, east=east, up=up, lean=lean, spokes=spokes: [middle + (east * c + up * s) * r + lean * d for c, s in spokes]
        front, back = rim(0.62, 0.16), rim(0.62, -0.1)
        for k in range(18):
            made.quad([back[k], back[(k + 1) % 18], front[(k + 1) % 18], front[k]], 0.8, "straw", k * 0.21)
        made.flat(front, lean, (0.95,) * 3, 1.0, [uv("straw", p[0], p[1]) for p in front])
        for r, d, tone in ((0.4, 0.166, (0.55, 0.2, 0.14)), (0.27, 0.17, (0.95, 0.9, 0.78)), (0.13, 0.174, (0.12, 0.1, 0.1))):
            points = rim(r, d)
            made.flat(points, lean, tone, 1.0, [uv("straw", p[0], p[1]) for p in points])
        for hand in (-1, 1):
            made.rod([(x + hand * 0.55, -0.2, -0.85), (x + hand * 0.12, 1.95, -1.35)], [0.05, 0.045], 6, 0.85, "wood", rng.random())
        made.rod([(x, -0.2, -2.0), (x, 1.9, -1.36)], [0.05, 0.045], 6, 0.8, "wood", rng.random())
        for _ in range(2 + n):
            a, b = rng.uniform(-0.4, 0.4), rng.uniform(-0.35, 0.35)
            root = middle + east * a + up * b + lean * 0.12
            made.rod([root, root + lean * 0.62 + np.array((rng.uniform(-0.05, 0.05), 0.08, 0.0))], [0.012, 0.012], 4, 1.0, "wood")
    for x in np.linspace(-6.0, 6.0, 7):
        made.rod([(x, -0.4, 1.6), (x, 1.0 + rng.uniform(-0.05, 0.05), 1.6)], [0.07, 0.06], 6, rng.uniform(0.75, 0.95), "wood", rng.random())
    for y in (0.5, 0.88):
        made.rod([(-6.2, y, 1.6), (0.0, y + 0.03, 1.62), (6.2, y - 0.02, 1.6)], [0.045, 0.05, 0.04], 6, 0.85, "wood", y)
    return made


def washing(name):
    """A clothes line 9 m long between two poles with sheets, shirts and hose on it."""
    made, rng = Thing(name), random.Random(name)
    high = lambda x: 2.75 - 0.32 * (1.0 - (x / 4.5) ** 2)
    for x in (-4.5, 4.5):
        made.rod([(x, -0.5, 0.0), (x * 1.01, 2.95, 0.0)], [0.075, 0.055], 6, 0.85, "wood", x)
    line = np.linspace(-4.5, 4.5, 9)
    made.rod([(x, high(x), 0.0) for x in line], [0.014] * 9, 4, 0.9, "straw", 0.0, False)
    at = -3.7
    for wide, long, tone in ((1.5, 1.35, (1.5, 1.6, 2.2)), (0.75, 0.8, (0.75, 0.42, 0.5)), (0.3, 0.95, (0.5, 0.5, 0.75)), (0.3, 0.9, (0.5, 0.5, 0.75)), (1.25, 1.3, (1.35, 1.35, 1.7)), (0.8, 0.85, (0.45, 0.62, 0.55))):
        sway = [rng.uniform(-0.09, 0.09) for _ in range(5)]
        point = lambda i, k, at=at, wide=wide, long=long, sway=sway: np.array((at + wide * i / 4, high(at + wide * i / 4) - long * k / 3, (k / 3) * sway[i] + 0.012))
        for way in (1.0, -1.0):
            for i in range(4):
                for k in range(3):
                    corners = [point(i, k), point(i + 1, k), point(i + 1, k + 1), point(i, k + 1)]
                    corners = [c + np.array((0.0, 0.0, way * 0.006)) for c in corners]
                    made.flat(corners, (sway[i] - sway[i + 1], 0.0, way), tuple(min(1.0, c * 0.6) for c in tone), 1.0, [uv("granite", c[0], c[1]) for c in corners])
        at += wide + rng.uniform(0.15, 0.4)
    return made


class Bloom(vale_parts.Part):
    """A bed of small flowers and grass 4 m long, of the living wall's own leaves and blossoms."""

    def __init__(self, name):
        super().__init__(name)
        rng = self.rng
        for _ in range(95):
            x, z = rng.uniform(-2.0, 2.0), rng.gauss(0.0, 0.17)
            self.spray((x, -0.04, z), rng.uniform(0.2, 0.42), "tuft", rng.uniform(0.75, 1.0), 0.5)
        for _ in range(90):
            x, z = rng.uniform(-2.0, 2.0), rng.gauss(0.0, 0.16)
            self.spray((x, rng.uniform(0.08, 0.26), z), rng.uniform(0.13, 0.22), rng.choices(vale_parts.BLOSSOMS, (4, 3, 3, 3))[0], 1.0, 1.1)

    def spray(self, root, size, cell, tone, lean):
        turn, tip = self.rng.uniform(0.0, math.tau), self.rng.uniform(0.0, lean)
        out = np.array((math.cos(turn), 0.0, math.sin(turn)))
        aim, side = unit(np.array((0.0, 1.0, 0.0)) * math.cos(tip) - out * math.sin(tip)), np.array((-out[2], 0.0, out[0]))
        u0, v0, u1, v1 = vale_parts.cell_uv(cell)
        points = [np.array(root) - side * size / 2, np.array(root) + side * size / 2, np.array(root) + side * size / 2 + aim * size, np.array(root) - side * size / 2 + aim * size]
        up = unit(out * 0.3 + np.array((0.0, 1.0, 0.0)))
        self.turned([self.vertex(p, up, (t, t, t), *at) for p, at, t in zip(points, ((u0, v1), (u1, v1), (u1, v0), (u0, v0)), (tone * 0.7, tone * 0.7, tone, tone), strict=True)], np.cross(side, aim))


GUEST_DOORS = {
    "guest-door-red": (0.72, 0.24, 0.20),
    "guest-door-blue": (0.24, 0.42, 0.62),
    "guest-door-green": (0.26, 0.52, 0.30),
    "guest-door-ochre": (0.82, 0.62, 0.22),
    "guest-door-cream": (0.90, 0.85, 0.72),
    "guest-door-plum": (0.52, 0.26, 0.44),
}


def hall_door(name, paint):
    made = Thing(name)
    for x in (-0.64, 0.64):
        made.box((x, 1.18, 0.0), (0.12, 2.36, 0.18), 0.58, "wood", 0.0, 0.0, x)
    made.box((0.0, 2.38, 0.0), (1.44, 0.16, 0.20), 0.56, "wood", 0.0, 0.0, 0.3)
    made.box((0.0, 0.04, 0.0), (1.40, 0.08, 0.20), 0.54, "wood", 0.0, 0.0, 0.7)
    made.box((0.0, 1.18, 0.0), (1.16, 2.24, 0.09), paint, "granite", 0.0, 0.0, 0.2, 0.5)
    trim = tuple(c * 0.82 for c in paint)
    for y in (0.34, 1.18, 2.04):
        made.box((0.0, y, 0.052), (1.06, 0.10, 0.024), trim, "granite", 0.0, 0.0, y, 0.5)
    for x in (-0.48, 0.48):
        made.box((x, 1.18, 0.052), (0.10, 2.10, 0.024), trim, "granite", 0.0, 0.0, x, 0.5)
    for y in (0.58, 1.82):
        made.box((-0.24, y, 0.068), (0.64, 0.075, 0.022), 0.72, "iron", 0.0, 0.0, y)
    made.box((0.42, 1.08, 0.068), (0.08, 0.22, 0.024), 0.72, "iron", 0.0, 0.0, 0.4)
    made.box((0.42, 1.04, 0.095), (0.11, 0.11, 0.03), 0.78, "iron", 0.0, 0.0, 0.9)
    return made


def hall_mirror(name):
    made = Thing(name)
    made.box((0.0, 0.16, 0.02), (1.24, 0.32, 0.24), 0.60, "wood", 0.0, 0.0, 0.1)
    made.box((0.0, 0.34, 0.03), (1.30, 0.06, 0.28), 0.66, "wood", 0.0, 0.0, 0.4)
    for x in (-0.54, 0.54):
        made.box((x, 1.38, 0.0), (0.12, 2.04, 0.14), 0.64, "wood", 0.0, 0.0, x)
    made.box((0.0, 2.38, 0.02), (1.28, 0.14, 0.20), 0.62, "wood", 0.0, 0.0, 0.6)
    made.box((0.0, 0.42, 0.0), (1.00, 0.10, 0.14), 0.64, "wood", 0.0, 0.0, 0.8)
    made.box((0.0, 1.39, -0.02), (0.96, 1.86, 0.04), 0.52, "wood", 0.0, 0.0, 0.2)
    made.box((0.0, 1.39, 0.025), (0.94, 1.82, 0.025), (0.86, 0.92, 0.96), "granite", 0.0, 0.0, 0.0, 0.25)
    return made


PAVED = {"lane-a": (LANE, False), "lane-b": (LANE, False), "lane-bear": ((16.0, 6.0), True), "square": (SQUARE, False)}
THINGS = {
    "fountain-basin": basin,
    "bear-cage": cage,
    "training-ring": ring_fence,
    "archery-butts": butts,
    "washing-line": washing,
    "hall-mirror": hall_mirror,
    **{name: (lambda item, paint=paint: hall_door(item, paint)) for name, paint in GUEST_DOORS.items()},
}


def paved(name, long, wide):
    made = Shape(name)
    for i in range(8):
        a, b = -long / 2 + long * i / 8, -long / 2 + long * (i + 1) / 8
        made.flat([(a, 0.0, wide / 2), (b, 0.0, wide / 2), (b, 0.0, -wide / 2), (a, 0.0, -wide / 2)], (0.0, 1.0, 0.0), (1.0, 1.0, 1.0), 1.0,
                  [(i / 8, 1.0), ((i + 1) / 8, 1.0), ((i + 1) / 8, 0.0), (i / 8, 0.0)])
    for way, v in ((1.0, 1.0), (-1.0, 0.0)):
        made.flat([(-long / 2, 0.0, way * wide / 2), (long / 2, 0.0, way * wide / 2), (long / 2, -DEEP, way * wide / 2), (-long / 2, -DEEP, way * wide / 2)], (0.0, 0.0, way), (1.0, 1.0, 1.0), 1.0, [(0.0, v), (1.0, v), (1.0, v), (0.0, v)])
    return made


def pressed(picture, path):
    """Writes `picture` as the game's files are: a colour picture of 256 tones, or a normal picture (.jpg) with full colour detail and at most SHARP pixels a side."""
    if path.suffix != ".jpg":
        method = Image.Quantize.FASTOCTREE if picture.mode == "RGBA" else Image.Quantize.MEDIANCUT
        picture.quantize(256, method=method, dither=Image.Dither.FLOYDSTEINBERG).save(path, optimize=True)
        return
    picture = picture.convert("RGB")
    share = min(1.0, SHARP / max(picture.size))
    picture.resize([round(side * share) for side in picture.size], Image.Resampling.LANCZOS).save(path, quality=92, subsampling=0)


def green(drawn, out):
    """The leaf pictures as tools/blender/vale_green.py draws them into the folder `drawn`, pressed into `out`."""
    for name in (vale_parts.PICTURE, vale_parts.NORMAL):
        pressed(Image.open((drawn / name).with_suffix(".png")), out / name)


def main():
    ask = argparse.ArgumentParser(description="Models what stands and lies in the streets of Ingrove: the stones of Bear's Way with the black bear, the fountain's basin, the bear trap, the training ring, the archery range, a clothes line and flower beds (docs/current/house-parts.md)")
    ask.add_argument("--out", default=str(FOLDER))
    ask.add_argument("--green", type=Path, help="folder with the leaf pictures vale_green.py has drawn: press them into --out and do nothing else")
    ask.add_argument("--only", nargs="*", help="build only the named THINGS into --out")
    said = ask.parse_args()
    out = Path(said.out)
    out.mkdir(parents=True, exist_ok=True)
    if said.green:
        green(said.green, out)
        return
    if said.only:
        for name in said.only:
            made = THINGS[name](name)
            metallic = 0.35 if name == "hall-mirror" else 0.0
            roughness = 0.22 if name == "hall-mirror" else 0.85
            look = {"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": metallic, "roughnessFactor": roughness}}
            (out / f"{name}.glb").write_bytes(made.glb(look, (SHEET,)))
            print(f"ingrove_props: {name} {len(made.faces)} triangles")
        return
    pressed(sheet(), out / SHEET)
    for name, make in THINGS.items():
        made = make(name)
        metallic = 0.35 if name == "hall-mirror" else 0.0
        roughness = 0.22 if name == "hall-mirror" else 0.85
        look = {"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": metallic, "roughnessFactor": roughness}}
        (out / f"{name}.glb").write_bytes(made.glb(look, (SHEET,)))
        print(f"ingrove_props: {name} {len(made.faces)} triangles")
    for name, ((long, wide), bear) in PAVED.items():
        colour, bump = setts(name, long, wide, bear)
        pressed(colour, out / f"{name}.png")
        pressed(bump, out / f"{name}_normal.jpg")
        look = {"name": name, "alphaMode": "MASK", "alphaCutoff": 0.5, "normalTexture": {"index": 1}, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.9}}
        (out / f"{name}.glb").write_bytes(paved(name, long, wide).glb(look, (f"{name}.png", f"{name}_normal.jpg")))
        print(f"ingrove_props: {name} {colour.size}")
    rows, order = Bloom("flower-bed").arrays()
    (out / "flower-bed.glb").write_bytes(vale_parts.glb("flower-bed", "leaves", rows, order, (vale_parts.PICTURE, vale_parts.NORMAL)))
    print(f"ingrove_props: flower-bed {len(order)} triangles")


if __name__ == "__main__":
    main()
