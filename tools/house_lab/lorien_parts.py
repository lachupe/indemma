from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from tools.house_lab import part_mesh
from tools.house_lab.ring_parts import BASE, OUTER, TURNED, Part, glb, unit

FLET, BARK, TURF, BLADES, LEAVES = "lorien_flet", "lorien_mallorn", "lorien_turf", "lorien_blades", "lorien_leaves"
TREE = Path("assets/props/meshy-trees-1119/Tree_Mallorn.glb")
PICTURE = TREE.with_name("Tree_Mallorn_Image_0.jpg")
MASS_PICTURE, SPRAY_PICTURE = "mallorn-mass.png", "mallorn-leaves.png"
MASS_SPAN = 2.4
TREE_SCALE = 1.6
TREE_AXIS = (0.6, -0.6)
BOLE_HIGH, BOLE_WIDE = (0.0, 1.6, 3.4, 6.0, 12.0, 22.0, 34.0), (3.9, 3.3, 2.95, 2.8, 2.65, 2.5, 0.0)
DECK_HALF, DECK_CUT, BOARD, BORDER = 7.9, 3.0, 0.3, 0.26
CELL = 16.0
GALLERY_HALF, GALLERY_IN, GALLERY_OUT, GALLERY_TURN = 2.8, 2.45, 4.6, math.radians(50.0)
STEP_RISE, STEP_TURN, STEP_IN, STEP_OUT = 0.18, math.radians(4.5), 2.5, 4.5
RAIL_LONG = 2.0
WALL_LONG, WALL_TOP, FOSSE_DEEP = 16.0, 7.4, 3.4
EDGE_IN, EDGE_OUT = -7.2, 16.6
PROFILE = ((-9.2, -0.2), (-9.0, 0.03), (-7.2, 0.03), (-6.2, 0.12), (-5.7, 0.6), (-4.9, 2.3), (-4.1, 4.3), (-3.3, 6.3), (-2.9, 7.1), (-2.5, 7.52), (-2.05, 7.56), (-1.7, 7.4), (-1.0, 7.33), (0.0, 7.3), (0.85, 7.35),
           (1.25, 7.55), (1.5, 8.05), (1.8, 8.36), (2.2, 8.42), (2.6, 8.25), (2.9, 7.75), (3.2, 7.0), (4.0, 4.8), (4.8, 2.6), (5.4, 0.95), (5.85, 0.3), (6.6, 0.08), (7.3, -0.15),
           (7.9, -0.9), (8.7, -2.1), (9.5, -3.0), (10.2, -3.4), (11.4, -3.55), (12.6, -3.4), (13.3, -3.0), (14.2, -1.9), (15.0, -0.75), (15.7, -0.12), (16.6, 0.03), (18.4, 0.03), (18.6, -0.2))
WATER_LEVEL = -3.22
CORE, SPRAYS, SPRAY_LONG = 0.8, 5600, (1.0, 1.65)
LEAF_UP, RIM_SHARE, RIM_TURN = 0.2, 0.36, math.cos(math.radians(38.0))
GROVE_SPRAYS, GROVE_LONG = 800, (1.1, 1.8)


def pale(rng, light=0.95, spread=0.07):
    tone, warm = light + rng.uniform(-spread, spread), rng.uniform(-0.02, 0.05)
    return (tone * (1 + warm), tone, tone * (1 - 1.4 * warm))


def silver(rng):
    tone = rng.uniform(0.93, 1.0)
    return (tone, tone, tone)


class Fine(Part):
    def stick(self, a, b, half_wide, half_high, tone, slot, seed, up=(0.0, 1.0, 0.0), caps=False):
        a, b = np.asarray(a, float), np.asarray(b, float)
        ahead = unit(b - a)
        side = np.cross(ahead, np.asarray(up, float))
        side = unit(side) if np.linalg.norm(side) > 1e-5 else np.array((1.0, 0.0, 0.0))
        over = np.cross(side, ahead)
        ring = [side * half_wide * x + over * half_high * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            p, q = ring[i], ring[(i + 1) % 4]
            out = p + q
            self.turned([self.vertex(s, unit(out) + 0.35 * unit(t), tone, slot, seed) for s, t in ((a + p, p), (a + q, q), (b + q, q), (b + p, p))], out)
        if caps:
            for end, way in ((a, -ahead), (b, ahead)):
                self.turned([self.vertex(end + p, way, tone, slot, seed) for p in ring], way)

    def curve(self, path, radii, tone, slot, seed, sides=5):
        path = [np.asarray(p, float) for p in path]
        self.round([(p, r, [1.0] * sides) for p, r in zip(path, radii, strict=True)], tone, slot, seed, sides, east=(0.31, 0.12, 0.94))

    def board(self, corners, tone, seed, groove=0.012):
        flat = np.array(corners, float)
        heart = flat.mean(0)
        inner = []
        for i, p in enumerate(flat):
            a, b = unit(flat[i - 1] - p), unit(flat[(i + 1) % len(flat)] - p)
            inner.append(p + (a + b) * groove)
        top = [self.vertex((x, 0.0, z), (0.0, 1.0, 0.0), tone, TURNED, seed) for x, z in inner]
        self.turned(top, np.array((0.0, 1.0, 0.0)))
        for i in range(len(flat)):
            k = (i + 1) % len(flat)
            out = unit(np.append(flat[i] + flat[k] - 2 * heart, 0.0))
            normal = np.array((out[0], 1.4, out[1]))
            dark = [c * 0.62 for c in tone]
            ids = [self.vertex((flat[j][0], -0.016, flat[j][1]), normal, dark, TURNED, seed) for j in (i, k)] + [self.vertex((inner[j][0], 0.0, inner[j][1]), normal, tone, TURNED, seed) for j in (k, i)]
            self.turned(ids, normal)

    def under(self, corners, low, tone, seed):
        self.turned([self.vertex((x, low, z), (0.0, -1.0, 0.0), tone, TURNED, seed) for x, z in corners], np.array((0.0, -1.0, 0.0)))


def boards(made, z0, z1, ends, seed_from=0):
    rng = made.rng
    for (left0, right0), (left1, right1) in ends:
        if min(right0 - left0, right1 - left1) < 0.05:
            continue
        cuts, at = [0.0], rng.uniform(1.4, 3.4)
        long = max(right0 - left0, right1 - left1)
        while at < long - 1.0:
            cuts.append(at / long)
            at += rng.uniform(2.2, 3.8)
        cuts.append(1.0)
        for a, b in pairwise(cuts):
            low = [(left0 + (right0 - left0) * t, z0) for t in (a, b)]
            high = [(left1 + (right1 - left1) * t, z1) for t in (b, a)]
            made.board(low + high, pale(rng), rng.uniform(0, 9))
        made.under([(left0, z0), (right0, z0), (right1, z1), (left1, z1)], -0.055, pale(rng, 0.8), rng.uniform(0, 9))


def deck_reach(z):
    return DECK_HALF - BORDER * 0.5 - max(0.0, abs(z) - (DECK_HALF - DECK_CUT))


def deck_outline():
    a, b = DECK_HALF, DECK_HALF - DECK_CUT
    return [(b, -a), (a, -b), (a, b), (b, a), (-b, a), (-a, b), (-a, -b), (-b, -a)]


def fascia(made, p, q, face=0.3):
    rng = made.rng
    a, b = np.array((p[0], 0.0, p[1])), np.array((q[0], 0.0, q[1]))
    way = unit(b - a)
    out = unit((a + b) / 2 * np.array((1.0, 0.0, 1.0)))
    slot = TURNED
    tone = pale(rng, 0.98, 0.03)
    grown = way * 0.06
    made.beam(a - grown + (0.0, 0.03 - face / 2, 0.0), b + grown + (0.0, 0.03 - face / 2, 0.0), out, (0.0, 1.0, 0.0), 0.13, face / 2, tone, slot, rng.uniform(0, 9), 3, 0.03, 0.004)
    made.beam(a - grown + out * 0.05 + (0.0, -face - 0.0, 0.0), b + grown + out * 0.05 + (0.0, -face, 0.0), out, (0.0, 1.0, 0.0), 0.1, 0.05, pale(rng, 0.86, 0.03), slot, rng.uniform(0, 9), 2, 0.025, 0.002)
    for low in (-0.035, -0.205):
        made.stick(a + out * 0.133 + (0.0, low, 0.0), b + out * 0.133 + (0.0, low, 0.0), 0.006, 0.009, silver(rng), OUTER, 0.4)
    long = float(np.linalg.norm(b - a))
    count = max(2, round(long / 0.62))
    for i in range(count):
        middle = a + way * long * (i + 0.5) / count + out * 0.136 + (0.0, -0.12, 0.0)
        for turn in (-1, 1):
            tip = middle + way * turn * 0.24 + (0.0, 0.05 * (1 if i % 2 else -1), 0.0)
            made.turned([made.vertex(v, out, silver(rng), OUTER, 0.4) for v in (middle - (0.0, 0.012, 0.0), (middle + tip) / 2 - (0.0, 0.03, 0.0), tip, (middle + tip) / 2 + (0.0, 0.03, 0.0))], out)


def deck(name):
    made = Fine(name)
    rng = made.rng
    inner = DECK_HALF - BORDER * 0.5
    rows = round(2 * inner / BOARD)
    for i in range(rows):
        z0, z1 = -inner + 2 * inner * i / rows, -inner + 2 * inner * (i + 1) / rows
        r0, r1 = deck_reach(z0), deck_reach(z1)
        boards(made, z0, z1, [((-r0, r0), (-r1, r1))])
    ring = deck_outline()
    for i, p in enumerate(ring):
        fascia(made, p, ring[(i + 1) % len(ring)])
    for i in range(9):
        x = -6.8 + 1.7 * i
        reach = DECK_HALF - max(0.0, abs(x) - (DECK_HALF - DECK_CUT)) - 0.2
        made.beam((x, -0.14, -reach), (x, -0.14, reach), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.06, 0.085, pale(rng, 0.84), BASE, rng.uniform(0, 9), 1, 0.015, 0.0)
    for z in (-4.6, 0.0, 4.6):
        reach = deck_reach(z) - 0.1
        made.beam((-reach, -0.37, z), (reach, -0.37, z), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.13, 0.145, pale(rng, 0.88), TURNED, rng.uniform(0, 9), 3, 0.04, 0.01)
    return made


def gallery_reach(z):
    back = -z
    ring = 0.0
    if 0.0 < back < GALLERY_OUT:
        ring = min(math.sqrt(GALLERY_OUT ** 2 - back ** 2), back * math.tan(GALLERY_TURN))
    straight = GALLERY_HALF if back >= 3.55 else 0.0
    return max(ring, straight)


def gallery(name):
    made = Fine(name)
    rng = made.rng
    far, near = CELL - DECK_HALF - 0.02, GALLERY_OUT * math.cos(GALLERY_TURN) * 0.62
    rows = round((far - near) / BOARD)
    for i in range(rows):
        z0, z1 = -far + (far - near) * i / rows, -far + (far - near) * (i + 1) / rows
        r0, r1 = gallery_reach(z0), gallery_reach(z1)
        h0, h1 = (math.sqrt(max(GALLERY_IN ** 2 - z * z, 0.0)) if -z < GALLERY_IN else 0.0 for z in (z0, z1))
        if h0 > 0.0 or h1 > 0.0:
            boards(made, z0, z1, [((-r0, -h0), (-r1, -h1)), ((h0, r0), (h1, r1))])
        else:
            boards(made, z0, z1, [((-r0, r0), (-r1, r1))])
    for way in (-1, 1):
        a, b = np.array((way * GALLERY_HALF, -0.12, -far)), np.array((way * GALLERY_HALF, -0.12, -3.6))
        made.beam(a, b, (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.09, 0.15, pale(rng, 0.98, 0.03), BASE, rng.uniform(0, 9), 2, 0.025, 0.003)
        for low in (-0.035, -0.205):
            made.stick(a + (way * 0.093, 0.12 + low, 0.0), b + (way * 0.093, 0.12 + low, 0.0), 0.006, 0.009, silver(rng), OUTER, 0.4)
        c, d = (np.array((way * r * math.sin(GALLERY_TURN), -0.12, -r * math.cos(GALLERY_TURN))) for r in (GALLERY_IN, GALLERY_OUT))
        made.beam(c, d, unit(np.cross(d - c, (0.0, 1.0, 0.0))), (0.0, 1.0, 0.0), 0.05, 0.1, pale(rng), TURNED, rng.uniform(0, 9), 1, 0.015, 0.0)
        made.beam((way * 1.6, -0.27, -far), (way * 1.6, -0.27, -2.2), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.12, 0.16, pale(rng, 0.88), BASE, rng.uniform(0, 9), 2, 0.035, 0.006)
        made.beam((way * 1.6, -0.4, -6.4), (way * 1.1, -2.9, -2.35), (1.0, 0.0, 0.0), (0.0, 0.5, 0.8), 0.1, 0.12, pale(rng, 0.88), BASE, rng.uniform(0, 9), 3, 0.03, 0.004)
    return made


def limbs(name):
    made = Fine(name)
    rng = made.rng
    for x, z, low in ((-4.6, -12.2, -5.2), (4.6, -12.2, -5.8), (-4.9, -19.6, -4.0), (4.9, -19.6, -4.4)):
        start = np.array((x * 0.2, low - 0.9, -0.2))
        end = np.array((x, -0.5, z))
        path = []
        for t in np.linspace(0.0, 1.0, 22) ** 1.5:
            at = start + (end - start) * t
            at[1] = low + (-0.5 - low) * (1.0 - (1.0 - t) ** 1.7)
            at[0] += 0.22 * math.sin(5.0 * t + x)
            path.append(at)
        wave = [[rng.uniform(0.92, 1.08) for _ in range(12)] for _ in path]
        thick = collar(path, 0.6 - 0.4 * (np.linspace(0.0, 1.0, 22) ** 1.5) ** 0.7)
        made.round([(p, r, w) for p, r, w in zip(path, thick, wave, strict=True)], (0.95, 0.95, 0.95), BASE, rng.uniform(0, 9), 12, capped=True)
    return made


def collar(path, thick, spread=0.55):
    out = []
    for p, r in zip(path, thick, strict=True):
        beyond = max(0.0, math.hypot(p[0], p[2]) - 2.5)
        out.append(r + spread * math.exp(-beyond / 0.5))
    return out


def bough_path(side):
    out = []
    for t in np.linspace(0.0, 1.0, 11):
        out.append(np.array((side * (0.5 + 3.4 * t ** 1.2 + 0.25 * math.sin(6.0 * t + side)), 2.2 + 4.5 * math.sin(1.9 * t ** 0.8) * (1.0 if side > 0 else 0.92) - 1.1 * t * t, -0.9 - (16.2 if side > 0 else 13.7) * t)))
    return out


def bough_points():
    return [bough_path(1)[7], bough_path(-1)[8], bough_path(-1)[5], bough_path(1)[9]]


def boughs(name):
    made = Fine(name)
    rng = made.rng
    made.twigs = []
    tone = (0.95, 0.95, 0.95)
    for side in (-1, 1):
        path = bough_path(side)
        made.twigs.append(path[-4:])
        fine = [path[0] + (path[1] - path[0]) * i / 5 for i in range(5)] + path[1:]
        plain = [0.36] * 5 + [0.36 * (1.0 - i / 10.0) ** 0.8 + 0.025 for i in range(1, 11)]
        made.round([(p, r, [rng.uniform(0.93, 1.07) for _ in range(10)]) for p, r in zip(fine, collar(fine, plain, 0.4), strict=True)], tone, BASE, rng.uniform(0, 9), 10, capped=True)
        for i, turn in ((4, -1), (6, 1), (7, -1), (8, 1)):
            thick = 0.36 * (1.0 - i / 10.0) ** 0.8 * 0.6
            ahead = unit(path[i + 1] - path[i])
            twig = [path[i]]
            way = unit(ahead + np.array((turn * 0.9, 0.35, 0.0)))
            for _ in range(4):
                twig.append(twig[-1] + way * (0.95 - 0.05 * i))
                way = unit(way + np.array((rng.uniform(-0.3, 0.3), 0.22, -0.15)))
            made.curve(twig, [thick, thick * 0.75, thick * 0.5, thick * 0.3, 0.008], tone, BASE, rng.uniform(0, 9), 6)
            made.twigs.append(twig[1:])
    return made


def rail(name):
    made = Fine(name)
    rng = made.rng
    half = RAIL_LONG / 2
    tone = pale(rng, 1.0, 0.02)
    lift = lambda x: 0.045 * math.cos(math.pi * x / RAIL_LONG) ** 2
    for x0, x1 in pairwise(np.linspace(-half, half, 5)):
        made.stick((x0, 0.86 + lift(x0), 0.0), (x1, 0.86 + lift(x1), 0.0), 0.05, 0.032, tone, TURNED, 1.0)
        made.stick((x0, 0.897 + lift(x0), 0.0), (x1, 0.897 + lift(x1), 0.0), 0.012, 0.007, silver(rng), OUTER, 0.4)
    made.stick((-half, 0.13, 0.0), (half, 0.13, 0.0), 0.032, 0.028, tone, TURNED, 2.0)
    for way in (-1, 1):
        for phase in (0, 1):
            path = [(way * (0.08 + 0.42 * phase + 0.2 * math.sin(math.pi * (t + 0.5 * phase)) * (1 if phase else 1.4) + 0.34 * t * (1 - phase)), 0.15 + 0.7 * t, 0.012 * way * (1 if phase else -1)) for t in np.linspace(0.0, 1.0, 7)]
            made.curve(path, [0.019, 0.017, 0.016, 0.015, 0.015, 0.016, 0.018], tone, BASE, 3.0 + phase, 4)
        base = np.array((way * 0.42, 0.5, 0.0))
        for end, wide in ((np.array((way * 0.53, 0.63, 0.0)), 0.022), (np.array((way * 0.32, 0.41, 0.0)), 0.018)):
            side = unit(np.cross(end - base, (0.0, 0.0, 1.0))) * wide
            for z, normal in ((0.02, 1.0), (-0.02, -1.0)):
                middle = (base + end) / 2
                made.turned([made.vertex(np.asarray(p) + (0.0, 0.0, z * k), (0.0, 0.15, normal), silver(rng), OUTER, 0.4) for p, k in ((base, 0.6), (middle + side, 0.3), (end, 0.2), (middle - side, 0.3))], np.array((0.0, 0.0, normal)))
    return made


def rail_post(name):
    made = Fine(name)
    rng = made.rng
    tone = pale(rng, 1.0, 0.02)
    made.round([((0.0, y, 0.0), r, [1.0] * 8) for y, r in ((-0.02, 0.078), (0.1, 0.07), (0.16, 0.05), (0.55, 0.043), (0.82, 0.05), (0.9, 0.068), (0.95, 0.068), (0.953, 0.02))], tone, BASE, 1.0, 8)
    for y in (0.17, 0.8):
        made.round([((0.0, y, 0.0), 0.056, [1.0] * 8), ((0.0, y + 0.022, 0.0), 0.056, [1.0] * 8)], silver(rng), OUTER, 0.4, 8, capped=True)
    made.round([((0.0, y, 0.0), r, [1.0] * 8) for y, r in ((0.95, 0.03), (0.99, 0.052), (1.05, 0.046), (1.14, 0.0))], silver(rng), OUTER, 0.4, 8)
    return made


def step(name, straight=False):
    made = Fine(name)
    rng = made.rng
    half = STEP_TURN / 2
    run = 3.7 * STEP_TURN
    tone = pale(rng, 0.97, 0.03)

    def at(r, share, y):
        if straight:
            return np.array((r, y, -share * run))
        turn = 2 * half * share
        return np.array((r * math.cos(turn), y, -r * math.sin(turn)))

    low, high = STEP_IN if not straight else 2.8, STEP_OUT
    corners = [at(low, -0.62, -0.06), at(high, -0.62, -0.06), at(high, 0.55, -0.06), at(low, 0.55, -0.06)]
    made.hexa(corners + [c + (0.0, 0.06, 0.0) for c in corners], tone, TURNED, 1.0, 0.016)
    made.stick(at(high - 0.03, -0.64, -0.03), at(low, -0.64, -0.03), 0.005, 0.01, silver(rng), OUTER, 0.4)
    for r, wide, tall, drop in ((high - 0.07, 0.035, 0.13, -0.17),) + (((low + 0.08, 0.035, 0.13, -0.17),) if straight else ()):
        made.stick(at(r, -0.5, drop - STEP_RISE / 2), at(r, 0.5, drop + STEP_RISE / 2), wide, tall, pale(rng, 0.92, 0.0), TURNED, 2.0)
    if not straight:
        made.stick(at(2.5, 0.0, -0.75), at(high - 0.1, 0.0, -0.1), 0.045, 0.055, pale(rng, 0.88, 0.0), TURNED, 3.0)
    made.stick(at(high - 0.07, 0.0, -0.05), at(high - 0.07, 0.0, 0.88), 0.015, 0.015, tone, BASE, 4.0, (1.0, 0.0, 0.0))
    made.stick(at(high - 0.07, -0.5, 0.9 - STEP_RISE / 2), at(high - 0.07, 0.5, 0.9 + STEP_RISE / 2), 0.04, 0.03, tone, TURNED, 5.0)
    made.stick(at(high - 0.07, -0.5, 0.934 - STEP_RISE / 2), at(high - 0.07, 0.5, 0.934 + STEP_RISE / 2), 0.01, 0.006, silver(rng), OUTER, 0.4)
    return made


def step_straight(name):
    return step(name, True)


def lamp(name):
    made = Fine(name)
    rng = made.rng
    made.stick((0.0, -0.32, 0.0), (0.0, 0.0, 0.0), 0.007, 0.007, silver(rng), OUTER, 0.4)
    made.round([((0.0, y, 0.0), r, [1.0] * 8) for y, r in ((-0.3, 0.012), (-0.34, 0.05), (-0.4, 0.105), (-0.42, 0.11), (-0.435, 0.1))], silver(rng), OUTER, 0.4, 8)
    for i in range(6):
        turn = math.tau * i / 6
        made.curve([(r * math.cos(turn), y, r * math.sin(turn)) for y, r in ((-0.42, 0.1), (-0.54, 0.135), (-0.68, 0.125), (-0.8, 0.06), (-0.84, 0.0))], [0.008, 0.007, 0.007, 0.008, 0.008], silver(rng), OUTER, 0.4, 4)
    made.round([((0.0, y, 0.0), r, [1.0] * 6) for y, r in ((-0.8, 0.045), (-0.84, 0.05), (-0.92, 0.0))], silver(rng), OUTER, 0.4, 6)
    return made


def crystal(name):
    made = Fine(name)
    rings = [((0.0, -0.45, 0.0), 0.03), ((0.0, -0.52, 0.0), 0.095), ((0.0, -0.66, 0.0), 0.085), ((0.0, -0.79, 0.0), 0.0)]
    for (a, ra), (b, rb) in pairwise(rings):
        for i in range(7):
            s, t = math.tau * i / 7, math.tau * (i + 1) / 7
            quad = [np.array((r * math.cos(u), p[1], r * math.sin(u))) for p, r, u in ((a, ra, s), (a, ra, t), (b, rb, t), (b, rb, s))]
            out = quad[0] + quad[1] + quad[2] + quad[3]
            out = unit(np.array((out[0], 0.2 if a[1] > -0.5 else -0.1, out[2])))
            made.turned([made.vertex(p, out, (1.0, 1.0, 1.0), BASE, 0.0) for p in (quad if rb > 0 else quad[:3])], out)
    return made


def chime(name):
    made = Fine(name)
    rng = made.rng
    made.round([((0.0, -0.4, 0.0), 0.1, [1.0] * 10), ((0.0, -0.42, 0.0), 0.1, [1.0] * 10)], silver(rng), OUTER, 0.4, 10, capped=True)
    for i in range(6):
        turn = math.tau * i / 6
        x, z = 0.085 * math.cos(turn), 0.085 * math.sin(turn)
        made.stick((x, -0.4, z), (0.0, 0.0, 0.0), 0.002, 0.002, silver(rng), OUTER, 0.4)
        made.round([((x, -0.5, z), 0.011, [1.0] * 6), ((x, -0.8 - 0.07 * (i % 4), z), 0.011, [1.0] * 6)], silver(rng), OUTER, 0.4, 6, capped=True)
    return made


def lattice(rng, across, down=48):
    return np.array([[rng.uniform(-1.0, 1.0) for _ in range(down)] for _ in range(across)])


def smooth(table, x, s, long):
    across, down = table.shape
    u, v = (x / WALL_LONG + 0.5) * across, s / long + 7.0
    i, j = math.floor(u), math.floor(v)
    a, b = u - i, v - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    at = lambda m, n: float(table[m % across, n % down])
    return (at(i, j) * (1 - a) + at(i + 1, j) * a) * (1 - b) + (at(i, j + 1) * (1 - a) + at(i + 1, j + 1) * a) * b


def lumps(tables, x, s, long):
    ends = min(1.0, max(0.0, (abs(x) - WALL_LONG / 2 + 4.0) / 4.0))
    ends = ends * ends * (3.0 - 2.0 * ends)
    own, shared = (smooth(table, x, s, long) for table in tables)
    return own * (1.0 - ends) + shared * ends


def crest_lift(x, tables, dips):
    lift = 0.42 * lumps(tables[0], x, 90.0, 5.0) + 0.24 * lumps(tables[1], x, 90.0, 2.3)
    gone = max(((1.0 - min(1.0, abs(x - at) / wide) ** 2) * deep for at, wide, deep in dips), default=0.0)
    return lift - gone


def rampart_point(x, z, y, s, tables, dips, slope):
    keep = max(0.0, min(1.0, (z - EDGE_IN) / 0.9, (EDGE_OUT - z) / 0.9))
    walk = 0.25 if -2.0 < z < 1.0 and y > 7.0 else 1.0
    swell = (0.3 * lumps(tables[0], x, s, 5.0) + 0.13 * lumps(tables[1], x, s, 2.3)) * keep * walk
    if 1.0 < z < 3.6 and y > 6.0:
        y += crest_lift(x, tables, dips) * min(1.0, (z - 1.0) / 0.5, (3.6 - z) / 0.7)
    return np.array((x, y + swell * slope[1], z + swell * slope[0]))


def rampart(name, columns=52, step=0.8):
    made = Fine(name)
    rng = made.rng
    shared = random.Random("rampart-ends")
    tables = [(lattice(rng, n), lattice(shared, n)) for n in (3, 7)]
    dips = [(rng.uniform(-4.5, 4.5), rng.uniform(0.6, 1.3), rng.uniform(0.25, 0.7)) for _ in range(rng.randint(0, 2))]
    line = []
    for (z0, y0), (z1, y1) in pairwise(PROFILE):
        parts = max(1, round(math.hypot(z1 - z0, y1 - y0) / step))
        line += [(z0 + (z1 - z0) * i / parts, y0 + (y1 - y0) * i / parts) for i in range(parts)]
    line.append(PROFILE[-1])
    along = [0.0]
    for (z0, y0), (z1, y1) in pairwise(line):
        along.append(along[-1] + math.hypot(z1 - z0, y1 - y0))
    grid = np.zeros((columns + 1, len(line), 3))
    for j, (z, y) in enumerate(line):
        a, b = line[max(j - 1, 0)], line[min(j + 1, len(line) - 1)]
        across = unit(np.array((-(b[1] - a[1]), b[0] - a[0])))
        for i in range(columns + 1):
            x = -WALL_LONG / 2 + WALL_LONG * i / columns
            grid[i, j] = rampart_point(x, z, y, along[j], tables, dips, across)
    ids = np.zeros((columns + 1, len(line)), int)
    for i in range(columns + 1):
        for j, (z, y) in enumerate(line):
            before, after = grid[(i - 1) % columns if i in (0, columns) else i - 1, j].copy(), grid[(i + 1) % columns if i == columns else i + 1, j].copy()
            before[0], after[0] = grid[i, j, 0] - WALL_LONG / columns, grid[i, j, 0] + WALL_LONG / columns
            normal = unit(np.cross(grid[i, min(j + 1, len(line) - 1)] - grid[i, max(j - 1, 0)], after - before))
            worn = max(0.0, 1.0 - abs(z + 0.35 + 0.3 * lumps(tables[0], grid[i, j, 0], 60.0, 5.0)) / 1.25)
            bed = max(0.0, 1.0 - abs(z - 11.4) / 1.9)
            bare = max(0.0, 1.7 * lumps(tables[1], grid[i, j, 0], along[j], 2.3) - 0.95) if 0.3 < y < 7.0 or y < -0.6 else 0.0
            ids[i, j] = made.vertex(grid[i, j], normal, (min(1.0, 1.1 * worn + 0.9 * bed + bare), min(1.0, 1.2 * bed), max(0.0, min(1.0, max(EDGE_IN + 1.0 - z, z - EDGE_OUT + 1.0)))), BASE, 0.0)
    for i in range(columns):
        for j in range(len(line) - 1):
            a, b, c, d = ids[i, j], ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]
            made.faces += [(a, c, b), (a, d, c)] if (i + j) % 2 else [(a, d, b), (b, d, c)]
    made.surface = grid
    return made


def far_rampart(name):
    return rampart(name.removesuffix("-far"), 13, 2.4)


def blades(name, count=5200):
    ground = rampart("rampart-" + name[-1]).surface
    made = Fine(name)
    rng = made.rng
    columns, rows = ground.shape[0] - 1, ground.shape[1] - 1
    areas = np.linalg.norm(np.cross(ground[1:, :-1] - ground[:-1, :-1], ground[:-1, 1:] - ground[:-1, :-1]), axis=2).reshape(-1)
    share = np.cumsum(areas) / areas.sum()
    left = count
    while left > 0:
        cell = int(np.searchsorted(share, rng.random()))
        i, j = min(cell // rows, columns - 1), cell % rows
        u, v = rng.random(), rng.random()
        p = ground[i, j] * (1 - u) * (1 - v) + ground[i + 1, j] * u * (1 - v) + ground[i, j + 1] * (1 - u) * v + ground[i + 1, j + 1] * u * v
        out = unit(np.cross(ground[i, j + 1] - ground[i, j], ground[i + 1, j] - ground[i, j]))
        if (abs(p[2] + 0.35) < 1.0 and p[1] > 7.0) or p[1] < WATER_LEVEL + 0.05:
            continue
        tall = rng.choice((0.18, 0.24, 0.32, 0.46)) * (1.25 if p[1] < -1.0 or p[1] > 7.7 else 1.0)
        dry = rng.random()
        tone = np.array((0.2, 0.27, 0.075)) * (1 - dry * 0.6) + np.array((0.4, 0.36, 0.15)) * dry * 0.6
        for _ in range(min(left, rng.randint(6, 13))):
            root = p + np.array((rng.gauss(0, 0.07), 0.0, rng.gauss(0, 0.07)))
            root = root - out * float((root - p) @ out) - out * 0.02
            lean = unit(out * 0.55 + np.array((rng.uniform(-0.6, 0.6), 0.8, rng.uniform(-0.6, 0.6))))
            side = unit(np.cross(lean, (rng.uniform(-1, 1), 0.1, rng.uniform(-1, 1)))) * rng.uniform(0.01, 0.022)
            tip = root + lean * tall * rng.uniform(0.7, 1.2) + np.array((rng.uniform(-1, 1), -0.4, rng.uniform(-1, 1))) * tall * 0.3
            made.faces.append(tuple(made.vertex(q, out + lean * 0.4, tone * lit, BASE, 0.0) for q, lit in ((root - side, 0.75), (root + side, 0.75), (tip, 1.35))))
            left -= 1
    return made


def bole_grow(high):
    return float(np.interp(high, BOLE_HIGH, BOLE_WIDE))


def tree():
    whole = part_mesh.read(TREE)[0]
    points, normals, coords, faces = whole["vertices"].astype(float), whole["normals"].astype(float), whole["coords"].astype(float), whole["triangles"]
    index: dict = {}
    spot = np.array([index.setdefault(tuple(np.round(p, 3)), len(index)) for p in points])
    parent = list(range(len(index)))

    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in spot[faces]:
        parent[root(a)] = root(b)
        parent[root(b)] = root(c)
    owner = np.array([root(a) for a in spot[faces][:, 0]])
    wood = max(set(owner.tolist()), key=lambda c: int((owner == c).sum()))
    points = (points - np.array((TREE_AXIS[0], 0.0, TREE_AXIS[1]))) * TREE_SCALE
    return points, normals, coords, faces, owner, wood


def bole(name):
    points, normals, _, faces, owner, wood = tree()
    kept = faces[owner == wood]
    used = np.unique(kept)
    high, reach = points[:, 1], np.hypot(points[:, 0], points[:, 2])
    middle = {}
    for level in np.arange(0.0, 36.0, 1.0):
        near = used[(np.abs(high[used] - level) < 1.7) & (reach[used] < 7.0 - min(level, 10.0) * 0.35)]
        middle[level] = float(np.median(reach[near])) if len(near) > 6 else np.nan
    levels = np.array([k for k, v in middle.items() if not math.isnan(v)])
    typical = np.array([middle[k] for k in levels])
    made = Fine(name)
    rows = {}
    for i in used:
        p, r = points[i].copy(), max(reach[i], 1e-6)
        now = float(np.interp(p[1], levels, typical))
        grown = max(-1e9, (bole_grow(p[1]) - now)) if p[1] < 22.0 else (2.5 - now) * max(0.0, 1.0 - (p[1] - 22.0) / 12.0)
        fade = min(1.0, max(0.0, 1.0 - (r - 1.7 * now) / (2.4 * now)))
        moved = max(0.25 * r, r + grown * fade)
        p[0], p[2] = p[0] * moved / r, p[2] * moved / r
        rows[i] = made.vertex(p, normals[i], (0.96, 0.96, 0.95), BASE, 0.0)
    made.faces = [tuple(rows[i] for i in face) for face in kept]
    for longest in (1.7, 1.0):
        rounded(made, longest)
    return made


def rounded(made, longest):
    rows = np.array(made.rows, float)
    known: dict = {}
    spot = [known.setdefault(tuple(np.round(p, 3)), len(known)) for p in rows[:, :3]]
    normals = np.zeros((len(known), 3))
    for a, b, c in made.faces:
        across = np.cross(rows[b, :3] - rows[a, :3], rows[c, :3] - rows[a, :3])
        for i in (a, b, c):
            normals[spot[i]] += across
    normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-9)[:, None]
    halves: dict = {}

    def half(a, b):
        if np.linalg.norm(rows[a, :3] - rows[b, :3]) < longest or max(rows[a, 1], rows[b, 1]) > 26.0:
            return None
        key = (min(a, b), max(a, b))
        if key not in halves:
            p, q, n, m = rows[a, :3], rows[b, :3], normals[spot[a]], normals[spot[b]]
            middle = (p + q) / 2
            bulge = (n * float((p - middle) @ n) + m * float((q - middle) @ m)) / 2
            halves[key] = made.vertex(middle + 0.7 * bulge, rows[a, 3:6] + rows[b, 3:6], rows[a, 6:9], BASE, 0.0)
        return halves[key]

    out = []
    for a, b, c in made.faces:
        ab, bc, ca = half(a, b), half(b, c), half(c, a)
        cut = [k for k in (ab, bc, ca) if k is not None]
        if len(cut) == 3:
            out += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
        elif not cut:
            out.append((a, b, c))
        else:
            while ab is None or (len(cut) == 2 and bc is None):
                a, b, c, ab, bc, ca = b, c, a, bc, ca, ab
            out += [(a, ab, c), (ab, b, c)] if len(cut) == 1 else [(ab, b, bc), (a, ab, bc), (a, bc, c)]
    made.faces = out
    soft = [unit(0.3 * np.array(row[3:6]) + 0.7 * normals[spot[i]]) if i < len(spot) else unit(row[3:6]) for i, row in enumerate(made.rows)]
    made.rows = [(*row[:3], *n, *row[6:]) for row, n in zip(made.rows, soft, strict=True)]


def shells(least):
    points, _, _, faces, owner, wood = tree()
    out = []
    for shell in sorted(set(owner.tolist()) - {wood}):
        corners = points[faces[owner == shell]]
        if corners[:, :, 1].min() > least:
            out.append((corners, (corners.reshape(-1, 3).min(0) + corners.reshape(-1, 3).max(0)) / 2))
    return out


def shrunk(least, size):
    return np.concatenate([(corners - heart) * size + heart for corners, heart in shells(least)])


def lifted(normals, least=LEAF_UP):
    """Leaf normals that never look down: the light a leaf lets through reaches the eye below it."""
    out = np.array(normals, float)
    out[..., 1] = np.maximum(out[..., 1], least)
    return out / np.linalg.norm(out, axis=-1, keepdims=True)


def mass(corners, tone=1.0):
    """Leaf surfaces that wear the tileable leaf picture in metres, lit as one soft crown."""
    across = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    face = across / np.maximum(np.linalg.norm(across, axis=1), 1e-9)[:, None]
    flat = np.array(((2, 1), (0, 2), (0, 1)))[np.abs(face).argmax(1)]
    coords = np.take_along_axis(corners, flat[:, None, :].repeat(3, 1), 2) / MASS_SPAN
    _, spot = np.unique(np.round(corners.reshape(-1, 3), 3), axis=0, return_inverse=True)
    soft = np.zeros((spot.max() + 1, 3))
    np.add.at(soft, spot.ravel(), across.repeat(3, 0))
    soft /= np.maximum(np.linalg.norm(soft, axis=1), 1e-9)[:, None]
    out = corners.reshape(-1, 3) * (1.0, 0.0, 1.0)
    out /= np.maximum(np.linalg.norm(out, axis=1), 1e-9)[:, None]
    normals = 0.6 * soft[spot.ravel()] + 0.35 * out + np.array((0.0, 0.5, 0.0))
    shade = tone * (1.0 - 0.16 * np.clip(-soft[spot.ravel()][:, 1], 0.0, 1.0))
    normals = lifted(normals)
    rows = np.concatenate([corners.reshape(-1, 3), normals, shade[:, None].repeat(3, 1), np.ones((len(normals), 1)), coords.reshape(-1, 2)], axis=1)
    kept, order = np.unique(np.round(rows, 4), axis=0, return_inverse=True)
    return kept.astype(np.float32), order.reshape(-1, 3).astype(np.uint32)


def card(rows, order, rng, at, ahead, lean, long, heavy=0.16):
    ahead = unit(ahead - lean * float(ahead @ lean))
    side = np.cross(ahead, lean)
    cell = rng.integers(0, 4)
    u0, v0 = 0.5 * (cell % 2), 0.5 * (cell // 2)
    tone = rng.uniform(0.84, 1.1) * np.array((1.0, 1.0, 1.0) if rng.random() < 0.72 else (0.8, 0.94, 0.8))
    lit = np.array((at[0], 0.0, at[2]))
    lit = 0.35 * lit / max(1.0, float(np.linalg.norm(lit))) + (0.0, 0.45, 0.0)
    first = len(rows)
    for v, drop in ((0.0, 0.0), (1.0, -heavy)):
        for u, fold in ((0.0, -0.13), (0.5, 0.0), (1.0, -0.13)):
            p = at + ahead * long * v + side * long * (u - 0.5) + lean * long * (fold + drop)
            normal = lifted(0.6 * lean + side * (u - 0.5) * 0.6 + lit)
            rows.append((*p, *normal, *np.minimum(tone, 1.0), 1.0, u0 + 0.5 * u, v0 + 0.5 * (1.0 - v)))
    order += [(first + q, first + p, first + t) for q, p, t in ((0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4))]


def rims(skin):
    """The open and the sharp edges of leaf surfaces, each with the way it looks out: where a surface would show as a straight line."""
    across = np.cross(skin[:, 1] - skin[:, 0], skin[:, 2] - skin[:, 0])
    face = across / np.maximum(np.linalg.norm(across, axis=1), 1e-9)[:, None]
    _, spot = np.unique(np.round(skin.reshape(-1, 3), 3), axis=0, return_inverse=True)
    spot = spot.reshape(-1, 3)
    held: dict = {}
    for k, corner in enumerate(spot):
        for i in range(3):
            held.setdefault(tuple(sorted((corner[i], corner[(i + 1) % 3]))), []).append((k, i))
    out = []
    for users in held.values():
        k, i = users[0]
        if len(users) == 1:
            way = unit(skin[k, i] + skin[k, (i + 1) % 3] - 2.0 * skin[k, (i + 2) % 3])
        elif float(face[k] @ face[users[1][0]]) < RIM_TURN:
            way = unit(face[k] + face[users[1][0]] + (0.0, 1e-6, 0.0))
        else:
            continue
        out.append((skin[k, i], skin[k, (i + 1) % 3], way))
    return [np.array(part) for part in zip(*out, strict=True)]


def rim_sprays(skin, count, span, rows, order, rng):
    a, b, way = rims(skin)
    long = np.linalg.norm(b - a, axis=1)
    for k in np.searchsorted(np.cumsum(long) / long.sum(), (np.arange(count) + rng.random(count)) / count):
        at = a[k] + (b[k] - a[k]) * rng.random()
        along = (b[k] - a[k]) / max(long[k], 1e-9)
        ahead = unit(way[k] + along * rng.normal(0, 0.45) + (0.0, -0.25 + rng.normal(0, 0.15), 0.0))
        lean = unit(np.array((0.0, 0.8, 0.0)) + 0.5 * way[k] + rng.normal(0, 0.25, 3))
        size = rng.uniform(*span)
        card(rows, order, rng, at - ahead * size * 0.4, ahead, lean, size)


def sprays(skin, count=SPRAYS, span=SPRAY_LONG):
    rng = np.random.default_rng(1224)
    across = np.cross(skin[:, 1] - skin[:, 0], skin[:, 2] - skin[:, 0])
    size = np.linalg.norm(across, axis=1)
    rows, order = [], []
    edged = round(count * RIM_SHARE)
    rim_sprays(skin, edged, span, rows, order, rng)
    for k in np.searchsorted(np.cumsum(size) / size.sum(), rng.random(count - edged)):
        a, b = sorted(rng.random(2))
        at = skin[k, 0] * a + skin[k, 1] * (b - a) + skin[k, 2] * (1 - b)
        face = across[k] / size[k]
        out = unit(np.array((at[0], 0.0, at[2])) + rng.normal(0, 5.0, 3) * (1, 0, 1))
        lean = unit(face * 0.55 + np.array((0.0, 0.75, 0.0)) * (1.0 if face[1] > -0.25 else 0.45) + rng.normal(0, 0.28, 3))
        ahead = unit(out + np.array((0.0, -0.3 + rng.normal(0, 0.18), 0.0)))
        long = rng.uniform(*span)
        card(rows, order, rng, at - ahead * long * 0.35, ahead, lean, long)
    return np.array(rows, np.float32), np.array(order, np.uint32)


def bough_sprays():
    rng = np.random.default_rng(751)
    rows, order = [], []
    for twig in boughs("flet-boughs").twigs:
        line = np.array(twig)
        for i in range(9):
            t = (i + rng.random()) / 9 * (len(line) - 1)
            k = min(int(t), len(line) - 2)
            along = unit(line[k + 1] - line[k])
            side = unit(np.cross(along, (0.0, 1.0, 0.0))) * (1 if i % 2 else -1)
            ahead = unit(along * rng.uniform(0.5, 1.0) + side * rng.uniform(0.35, 0.9) + (0.0, rng.uniform(-0.35, 0.05), 0.0))
            lean = unit(np.array((0.0, 1.0, 0.0)) + rng.normal(0, 0.25, 3))
            card(rows, order, rng, line[k] + (line[k + 1] - line[k]) * (t - k), ahead, lean, rng.uniform(0.75, 1.15), 0.3)
        card(rows, order, rng, line[-1] - 0.1 * unit(line[-1] - line[-2]), unit(line[-1] - line[-2]), np.array((0.0, 1.0, 0.0)), 1.0, 0.3)
    return np.array(rows, np.float32), np.array(order, np.uint32)


def lawn(name):
    made = Fine(name)
    rng = made.rng
    kind = name.split("-")[1]
    for _ in range(100 if kind == "grass" else 70):
        root = np.array((rng.gauss(0, 0.42), -0.01, rng.gauss(0, 0.42)))
        tall = rng.uniform(0.07, 0.2) * (1.35 if kind == "grass" else 0.9)
        lean = unit(np.array((rng.uniform(-0.6, 0.6), 1.0, rng.uniform(-0.6, 0.6))))
        turn = rng.uniform(0, math.tau)
        side = np.array((math.cos(turn), 0.0, math.sin(turn))) * rng.uniform(0.005, 0.011)
        dry = rng.random() ** 2
        tone = np.array((0.27, 0.36, 0.11)) * (1 - dry * 0.7) + np.array((0.47, 0.45, 0.2)) * dry * 0.7
        made.faces.append(tuple(made.vertex(q, (0.0, 1.0, 0.0), tone * lit, BASE, 0.0) for q, lit in ((root - side, 0.75), (root + side, 0.75), (root + lean * tall, 1.3))))
    for _ in range({"grass": 0, "elanor": 15, "niphredil": 13}[kind]):
        root = np.array((rng.gauss(0, 0.36), 0.0, rng.gauss(0, 0.36)))
        head = root + np.array((rng.uniform(-0.03, 0.03), rng.uniform(0.09, 0.17), rng.uniform(-0.03, 0.03)))
        made.faces.append(tuple(made.vertex(q, (0.0, 1.0, 0.0), (0.27, 0.38, 0.13), BASE, 0.0) for q in (root - (0.004, 0, 0), root + (0.004, 0, 0), head)))
        first = rng.uniform(0, math.tau)
        for k in range(5):
            a, b = first + math.tau * k / 5, 0.5
            at = lambda r, t, up, head=head: head + np.array((r * math.cos(t), up, r * math.sin(t)))
            if kind == "elanor":
                ring, tones = (at(0.0, a, 0.0), at(0.019, a - b, 0.006), at(0.036, a, 0.01), at(0.019, a + b, 0.006)), ((0.8, 0.5, 0.08), (0.98, 0.78, 0.16))
            else:
                ring, tones = (at(0.0, a, 0.0), at(0.018, a - b, -0.014), at(0.021, a, -0.038), at(0.018, a + b, -0.014)), ((0.72, 0.84, 0.62), (0.97, 0.97, 0.93))
            ids = [made.vertex(q, (0.0, 1.0, 0.0), tones[1 if i else 0], BASE, 0.0) for i, q in enumerate(ring)]
            made.faces += [(ids[0], ids[1], ids[2]), (ids[0], ids[2], ids[3])]
    return made



def flet(name):
    """The whole flet without its crown as one mesh of one material: base is the pale wood, outer the bark."""
    fine = name.endswith("mid")
    made = Fine(name)
    wood, bark, up = (0.93, 0.92, 0.9), (0.95, 0.95, 0.94), np.array((0.0, 1.0, 0.0))
    ring = [(x, z - CELL) for x, z in deck_outline()]
    for y, way, lit in ((0.03, up, 1.0), (-0.5, -up, 0.85)):
        made.turned([made.vertex((x, y, z), way, [c * lit for c in wood], BASE, 0.0) for x, z in ring], way)
    around = [*ring, ring[0]]
    for (xa, za), (xb, zb) in pairwise(around):
        out = unit(np.array(((xa + xb) / 2, 0.0, (za + zb) / 2 + CELL)))
        made.turned([made.vertex(p, out, wood, BASE, 0.0) for p in ((xa, 0.03, za), (xb, 0.03, zb), (xb, -0.5, zb), (xa, -0.5, za))], out)
        a, b = (np.array((x * 0.98, 0.88, (z + CELL) * 0.98 - CELL)) for x, z in ((xa, za), (xb, zb)))
        made.stick(a, b, 0.05, 0.045, wood, BASE, 0.0)
        count = max(1, round(float(np.linalg.norm(b - a)) / 2.0))
        if fine:
            made.stick(a - 0.72 * up, b - 0.72 * up, 0.035, 0.03, wood, BASE, 0.0)
            for i in range(count):
                p, q = a + (b - a) * i / count, a + (b - a) * (i + 1) / count
                made.stick(p - 0.9 * up, p + 0.16 * up, 0.05, 0.05, wood, BASE, 0.0, (1.0, 0.0, 0.0))
                for low, high in ((p, q), (q, p)):
                    made.stick(low - 0.72 * up, high, 0.016, 0.016, wood, BASE, 0.0)
    for low, high in ((0.02, 1.0), (-0.3, -1.0)):
        corners = [(-GALLERY_HALF, -DECK_HALF - 0.2), (GALLERY_HALF, -DECK_HALF - 0.2), (GALLERY_HALF, -2.0), (-GALLERY_HALF, -2.0)]
        made.turned([made.vertex((x, low, z), up * high, wood, BASE, 0.0) for x, z in corners], up * high)
    sides = 10 if fine else 6
    levels = (-18.1, -16.5, -14.6, -12.0, -6.0, 0.0, 6.0, 12.0) if fine else (-18.1, -15.8, -10.0, 8.0)
    wide = [bole_grow(y + 18.1) for y in levels]
    made.round([((0.0, y, 0.0), r, [1.0] * sides) for y, r in zip(levels, wide, strict=True)], bark, OUTER, 0.0, sides)
    for x, z, low in ((-4.6, -12.2, -5.2), (4.6, -12.2, -5.8), (-4.9, -19.6, -4.0), (4.9, -19.6, -4.4)):
        start, end = np.array((x * 0.2, low - 0.9, -0.2)), np.array((x, -0.5, z))
        path = [start + (end - start) * t + up * (-0.4 - low) * ((1.0 - (1.0 - t) ** 1.7) - t) for t in np.linspace(0.0, 1.0, 5 if fine else 3)]
        made.curve(path, np.linspace(0.62, 0.2, len(path)), bark, OUTER, 0.0, 6 if fine else 3)
    each = 4 if fine else 12
    for first, count, way in ((math.radians(50.0), 89, 1), (-math.radians(50.0), 46, -1)):
        marks = [*range(0, count, each), count]
        for i, j in pairwise(marks):
            (a, b), (c, d) = ([np.array((r * math.cos(t), y, r * math.sin(t))) for r in (STEP_IN, STEP_OUT)] for t, y in ((first + way * k * STEP_TURN - math.pi / 2 if way < 0 else first + k * STEP_TURN - math.pi / 2, -way * k * STEP_RISE) for k in (i, j)))
            for normal in (up, -up):
                made.turned([made.vertex(p + normal * 0.07, normal, wood, BASE, 0.0) for p in (a, b, d, c)], normal)
            out = unit((b + d) / 2 * np.array((1.0, 0.0, 1.0)))
            made.turned([made.vertex(p, out, wood, BASE, 0.0) for p in (b + 0.07 * up, d + 0.07 * up, d - 0.3 * up, b - 0.3 * up)], out)
            if fine:
                made.stick(b * (0.985, 1, 0.985) + 0.9 * up, d * (0.985, 1, 0.985) + 0.9 * up, 0.04, 0.035, wood, BASE, 0.0)
                made.stick(b * (0.985, 1, 0.985), b * (0.985, 1, 0.985) + 0.9 * up, 0.02, 0.02, wood, BASE, 0.0, (1.0, 0.0, 0.0))
    return made


def bark_seen(coords):
    """How grey the tree's own picture is where these coordinates read it: 1 bark, 0 leaves."""
    picture = np.asarray(Image.open(PICTURE).convert("RGB").filter(ImageFilter.BoxBlur(2)), float)
    tall, wide = picture.shape[:2]
    seen = picture[(coords[..., 1] % 1.0 * tall).astype(int) % tall, (coords[..., 0] % 1.0 * wide).astype(int) % wide]
    return 1.0 - np.clip(((seen.max(-1) - seen.min(-1)) / seen.max(-1) - 0.22) / 0.16, 0.0, 1.0)


def far_tree(level):
    whole = part_mesh.read(TREE.with_name("Tree_Mallorn_LOD%d.glb" % level))[0]
    points = whole["vertices"].astype(float) - np.array((TREE_AXIS[0], 0.0, TREE_AXIS[1]))
    faces, coords = whole["triangles"], whole["coords"].astype(float)
    corners = coords[faces]
    spots = np.stack([np.tensordot(corners, np.array(w), (1, 0)) for w in ((1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4))], axis=1)
    spots /= np.array((3.0, 6.0, 6.0, 6.0))[None, :, None]
    middle = points[faces].mean(1)
    wood = (bark_seen(spots).mean(1) > 0.5) | (middle[:, 1] < 7.0)
    return points, whole["normals"].astype(float), coords, faces, wood


def barked(name, points, normals, faces):
    made = Fine(name)
    used, order = np.unique(faces, return_inverse=True)
    rows = [made.vertex(points[i], normals[i], (0.96, 0.96, 0.95), BASE, 0.0) for i in used]
    made.faces = [tuple(rows[i] for i in face) for face in order.reshape(-1, 3)]
    return made


def grove_trunk(name):
    points, normals, _, faces, owner, wood = tree()
    return barked(name, points / TREE_SCALE, normals, faces[owner == wood])


def wood_trunk(name):
    points, normals, _, faces, wood = far_tree(1)
    return barked(name, points, normals, faces[wood])


def leafy_parts():
    grove = np.concatenate([corners for corners, _ in shells(8.0)]) / TREE_SCALE
    points, _, _, faces, wood = far_tree(1)
    distant, _, _, plates, stem = far_tree(2)
    return {"mallorn-crown": (*mass(shrunk(15.0, CORE), 0.86), MASS_PICTURE), "mallorn-sprays": (*sprays(shrunk(15.0, 0.93)), SPRAY_PICTURE), "flet-bough-sprays": (*bough_sprays(), SPRAY_PICTURE),
            "mallorn-crown-mid": (*mass(points[faces[~wood]] * TREE_SCALE), MASS_PICTURE), "mallorn-crown-far": (*mass(distant[plates[~stem]] * TREE_SCALE), MASS_PICTURE),
            "mallorn-grove-crown": (*mass(grove), MASS_PICTURE), "mallorn-grove-sprays": (*sprays(grove, GROVE_SPRAYS, GROVE_LONG), SPRAY_PICTURE),
            "mallorn-wood-crown": (*mass(points[faces[~wood]]), MASS_PICTURE)}


RAMPARTS = ("rampart-a", "rampart-b", "rampart-c", "rampart-d")
PARTS = {"flet-deck": (deck, FLET), "flet-gallery": (gallery, FLET), "flet-rail": (rail, FLET), "flet-rail-post": (rail_post, FLET), "flet-step": (step, FLET), "flet-step-straight": (step_straight, FLET),
         "flet-lamp": (lamp, FLET), "flet-crystal": (crystal, "lorien_crystal"), "flet-chime": (chime, FLET), "flet-limbs": (limbs, BARK), "flet-boughs": (boughs, BARK), "mallorn-bole": (bole, BARK), "mallorn-grove-trunk": (grove_trunk, BARK), "mallorn-wood-trunk": (wood_trunk, BARK),
         "flet-mid": (flet, "lorien_far"), "flet-far": (flet, "lorien_far"), **{name: (rampart, TURF) for name in RAMPARTS}, **{name.replace("-", "-blades-"): (blades, BLADES) for name in RAMPARTS},
         **{name + "-far": (far_rampart, TURF) for name in RAMPARTS}, **{"lawn-" + kind: (lawn, BLADES) for kind in ("grass", "elanor", "niphredil")}}


def leaf_glb(name, rows, order, picture):
    import json
    import struct
    data = glb(name, LEAVES, rows, order, ("leaves.png", "leaves_normal.png"))
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    doc["images"] = [{"name": Path(picture).stem, "uri": picture}]
    doc["textures"] = [{"source": 0}]
    doc["materials"] = [{"name": LEAVES, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.8}, "alphaMode": "MASK", "alphaCutoff": 0.45}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    rest = data[20 + size:]
    return struct.pack("<III", 0x46546C67, 2, 20 + len(text) + len(rest)) + struct.pack("<II", len(text), 0x4E4F534A) + text + rest


def main():
    parser = argparse.ArgumentParser(description="Models the flet, stair, bole and rampart parts of Caras Galadhon (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, finish, rows, order))
        print("lorien_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))
    for name, (rows, order, picture) in leafy_parts().items():
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(leaf_glb(name, rows, order, picture))
        print("lorien_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
