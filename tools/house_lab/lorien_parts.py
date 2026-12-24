from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh
from tools.house_lab.ring_parts import BASE, OUTER, TURNED, Part, glb, unit

FLET, BARK, TURF, BLADES, LEAVES = "lorien_flet", "lorien_mallorn", "lorien_turf", "lorien_blades", "lorien_leaves"
TREE = Path("assets/props/meshy-trees-1119/Tree_Mallorn.glb")
TREE_PICTURE = "../../props/meshy-trees-1119/Tree_Mallorn_Image_0.jpg"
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
SPRAYS = (0.66, 0.55, 0.45)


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
        for t in np.linspace(0.0, 1.0, 9):
            at = start + (end - start) * t
            at[1] = low + (-0.5 - low) * (1.0 - (1.0 - t) ** 1.7)
            at[0] += 0.22 * math.sin(5.0 * t + x)
            path.append(at)
        wave = [[rng.uniform(0.92, 1.08) for _ in range(12)] for _ in path]
        made.round([(p, 0.62 - 0.42 * t ** 0.7 + 0.45 * max(0.0, 1.0 - t / 0.4) ** 1.5, w) for p, t, w in zip(path, np.linspace(0.0, 1.0, 9), wave, strict=True)], (0.95, 0.95, 0.95), BASE, rng.uniform(0, 9), 12, capped=True)
    return made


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
    tone = (0.95, 0.95, 0.95)
    for side in (-1, 1):
        path = bough_path(side)
        made.round([(p, 0.36 * (1.0 - i / 10.0) ** 0.8 + 0.025 + 0.42 * max(0.0, 1.0 - i / 3.2) ** 1.5, [rng.uniform(0.9, 1.1) for _ in range(8)]) for i, p in enumerate(path)], tone, BASE, rng.uniform(0, 9), 8, capped=True)
        for i, turn in ((4, -1), (6, 1), (7, -1), (8, 1)):
            thick = 0.36 * (1.0 - i / 10.0) ** 0.8 * 0.6
            ahead = unit(path[i + 1] - path[i])
            twig = [path[i]]
            way = unit(ahead + np.array((turn * 0.9, 0.35, 0.0)))
            for _ in range(4):
                twig.append(twig[-1] + way * (0.95 - 0.05 * i))
                way = unit(way + np.array((rng.uniform(-0.3, 0.3), 0.22, -0.15)))
            made.curve(twig, [thick, thick * 0.75, thick * 0.5, thick * 0.3, 0.008], tone, BASE, rng.uniform(0, 9), 6)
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


def cyclic(rng, waves, count, climb=1.3):
    return [(rng.randint(-waves, waves), rng.uniform(0.25, 1.0) * climb, rng.uniform(0, math.tau), rng.uniform(0.4, 1.0)) for _ in range(count)]


def lumps(tables, x, s):
    ends = min(1.0, max(0.0, (abs(x) - WALL_LONG / 2 + 3.0) / 3.0))
    ends = ends * ends * (3.0 - 2.0 * ends)
    own, shared = (sum(w * math.sin(math.tau * k * x / WALL_LONG + v * s + p) for k, v, p, w in table) / math.sqrt(len(table)) for table in tables)
    return own * (1.0 - ends) + shared * ends


def crest_drop(x, dips):
    return max((1.0 - min(1.0, abs((x - at + WALL_LONG / 2) % WALL_LONG - WALL_LONG / 2) / wide) ** 2.4) * deep for at, wide, deep in dips)


def rampart_point(x, z, y, s, tables, dips, slope):
    keep = min(1.0, (z - EDGE_IN) / 0.9, (EDGE_OUT - z) / 0.9)
    swell = (0.2 * lumps(tables[0], x, s) + 0.09 * lumps(tables[1], x, s)) * max(0.0, keep)
    if 7.56 < y and 1.2 < z < 3.0:
        y -= crest_drop(x, dips) * min(1.0, (y - 7.45) / 0.5)
        swell *= 0.8
    return np.array((x, y + swell * slope[1], z + swell * slope[0]))


def rampart(name):
    made = Fine(name)
    rng = made.rng
    shared = random.Random("rampart-ends")
    tables = ((cyclic(rng, 4, 7), cyclic(shared, 4, 7)), (cyclic(rng, 9, 12, 2.4), cyclic(shared, 9, 12, 2.4)))
    dips, at = [], rng.uniform(1.2, 2.2)
    while at < WALL_LONG - 1.6:
        dips.append((at, rng.uniform(0.6, 1.5), rng.uniform(0.12, 0.5)))
        at += rng.uniform(3.2, 7.0)
    line = []
    for (z0, y0), (z1, y1) in pairwise(PROFILE):
        parts = max(1, round(math.hypot(z1 - z0, y1 - y0) / 0.8))
        line += [(z0 + (z1 - z0) * i / parts, y0 + (y1 - y0) * i / parts) for i in range(parts)]
    line.append(PROFILE[-1])
    along = [0.0]
    for (z0, y0), (z1, y1) in pairwise(line):
        along.append(along[-1] + math.hypot(z1 - z0, y1 - y0))
    columns = 52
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
            worn = max(0.0, 1.0 - abs(z + 0.35 + 0.25 * lumps(tables[0], grid[i, j, 0], 0.0)) / 1.25)
            bed = max(0.0, 1.0 - abs(z - 11.4) / 1.9)
            bare = max(0.0, 0.35 * lumps(tables[1], grid[i, j, 0], along[j]) * 1.6 - 0.35) if 0.3 < y < 7.0 or y < -0.6 else 0.0
            ids[i, j] = made.vertex(grid[i, j], normal, (min(1.0, 1.1 * worn + 0.9 * bed + bare), min(1.0, 1.2 * bed), max(0.0, min(1.0, max(EDGE_IN + 1.0 - z, z - EDGE_OUT + 1.0)))), BASE, 0.0)
    for i in range(columns):
        for j in range(len(line) - 1):
            a, b, c, d = ids[i, j], ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]
            made.faces += [(a, c, b), (a, d, c)] if (i + j) % 2 else [(a, d, b), (b, d, c)]
    made.surface = grid
    return made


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


def crown():
    points, normals, coords, faces, owner, wood = tree()
    rng = random.Random("mallorn-crown")
    rows, order = [], []
    for shell in sorted(set(owner.tolist()) - {wood}):
        used, own = np.unique(faces[owner == shell], return_inverse=True)
        spots = points[used]
        if spots[:, 1].min() <= 15.0:
            continue
        heart, half = (spots.min(0) + spots.max(0)) / 2, (spots.max(0) - spots.min(0)) / 2
        for share in SPRAYS:
            turn = rng.uniform(-0.9, 0.9)
            about = np.array(((math.cos(turn), 0.0, math.sin(turn)), (0.0, 1.0, 0.0), (-math.sin(turn), 0.0, math.cos(turn))))
            put = heart + half * np.array((rng.uniform(-0.6, 0.6), rng.uniform(-0.2, 0.75), rng.uniform(-0.6, 0.6)))
            first = sum(len(r) for r in rows)
            rows.append(np.concatenate([(spots - heart) * share @ about.T + put, normals[used] @ about.T, np.ones((len(used), 4)), coords[used]], axis=1))
            order.append(own.reshape(-1, 3) + first)
    return np.concatenate(rows).astype(np.float32), np.concatenate(order).astype(np.uint32)


PARTS = {"flet-deck": (deck, FLET), "flet-gallery": (gallery, FLET), "flet-rail": (rail, FLET), "flet-rail-post": (rail_post, FLET), "flet-step": (step, FLET), "flet-step-straight": (step_straight, FLET),
         "flet-lamp": (lamp, FLET), "flet-crystal": (crystal, "lorien_crystal"), "flet-chime": (chime, FLET), "flet-limbs": (limbs, BARK), "flet-boughs": (boughs, BARK), "mallorn-bole": (bole, BARK),
         "rampart-a": (rampart, TURF), "rampart-b": (rampart, TURF), "rampart-blades-a": (blades, BLADES), "rampart-blades-b": (blades, BLADES)}


def leaf_glb(rows, order):
    import json
    import struct
    data = glb("mallorn-crown", LEAVES, rows, order, ("leaves.png", "leaves_normal.png"))
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    doc["images"] = [{"name": "Tree_Mallorn_Image_0", "uri": TREE_PICTURE}]
    doc["textures"] = [{"source": 0}]
    doc["materials"] = [{"name": LEAVES, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.8}}]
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
    rows, order = crown()
    with open(os.path.join(args.out, "mallorn-crown.glb"), "wb") as handle:
        handle.write(leaf_glb(rows, order))
    print("lorien_parts: mallorn-crown %d triangles %s %s" % (len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
