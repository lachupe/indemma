from __future__ import annotations

import argparse
import json
import math
import os
import random
import re
import struct
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.shared import grid
from tools import plant_levels
from tools.house_lab import part_mesh
from tools.house_lab.ring_parts import BASE, OUTER, TURNED, Part, glb, unit

FLET, BARK, TURF, BLADES, LEAVES = "lorien_flet", "lorien_mallorn", "lorien_turf", "lorien_blades", "lorien_leaves"
TREE = Path("assets/props/meshy-trees-1119/Tree_Mallorn.glb")
PICTURE = TREE.with_name("Tree_Mallorn_Image_0.jpg")
BARK_PICTURE, MASS_PICTURE, SPRAY_PICTURE = "mallorn-bark.png", "mallorn-tree_mass.png", "mallorn-leaves.png"
MASS_SPAN = 2.4
TREE_SCALE = 1.6
TREE_AXIS = (0.6, -0.6)
BOLE_HIGH, BOLE_WIDE = (0.0, 1.6, 3.4, 6.0, 12.0, 22.0, 34.0), (3.9, 3.3, 2.95, 2.8, 2.65, 2.5, 0.0)
HIGH, STAIR_STEPS, BRIDGE_RISE = 18.0, 100, 0.9
DECK_HALF, DECK_CUT, BOARD, BORDER = 7.84, 3.0, 0.3, 0.26
CELL = grid.CELL_UNITS
STEP_RISE, STEP_TURN, STEP_IN, STEP_OUT = 0.18, math.radians(4.5), 2.5, 4.5
RAIL_LONG = 2.0
WALL_LONG = 16.0
WALK, OUTSIDE = 4.5, -3.1
EDGE_IN, EDGE_OUT = -8.6, 24.0
PROFILE = ((-9.1, -0.65), (-8.95, 0.02), (-8.6, 0.12), (-8.35, 0.9), (-8.15, 2.4), (-7.95, 3.6), (-7.65, 4.2), (-7.1, 4.45), (-5.0, 4.5), (5.6, 4.5), (6.0, 4.55), (6.35, 4.75), (6.65, 5.25), (6.95, 5.54), (7.4, 5.62),
           (7.85, 5.45), (8.2, 4.9), (8.9, 3.4), (9.8, 1.4), (10.7, -0.6), (11.4, -2.0), (11.9, -2.75), (12.6, -3.05), (13.6, -3.2), (14.5, -3.6), (15.3, -4.5), (16.2, -5.7), (17.0, -6.3), (18.4, -6.55), (19.8, -6.35), (20.7, -5.8),
           (21.6, -4.7), (22.4, -3.7), (23.1, -3.25), (24.0, -3.07), (25.6, -3.07), (25.8, -3.75))
WATER_LEVEL, FOSSE_AT, STREAM_HALF = -6.12, 18.4, 1.75
PASS_COLUMNS, FRONT_COLUMNS, PASS_HIGH, GATE_PIECE = 7, 10, 3.4, "a"
PASS_HALF, FRONT_HALF = PASS_COLUMNS * WALL_LONG / 52, FRONT_COLUMNS * WALL_LONG / 52
FRONT_OUT, FRONT_IN, MOUTH_OUT, MOUTH_IN = 8.2, -7.65, 10.7, -9.1
STILL_FROM, STILL_TO = 3.6, 5.6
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

    def board(self, near, far, tone, seed, groove=0.012):
        flat = np.array([*near, *far], float)
        heart = flat.mean(0)
        inward = []
        for p, q in zip(flat, np.roll(flat, -1, axis=0), strict=True):
            way = unit(q - p)
            side = np.array((-way[1], way[0]))
            inward.append(side * np.sign(np.dot(side, heart - p)))
        inner = [p + (inward[i - 1] + inward[i]) / (1.0 + np.dot(inward[i - 1], inward[i])) * groove for i, p in enumerate(flat)]
        top = [self.vertex((x, 0.0, z), (0.0, 1.0, 0.0), tone, TURNED, seed) for x, z in inner]
        i, k = 0, len(flat) - 1
        while i < len(near) - 1 or k > len(near):
            ahead = k == len(near) or (i < len(near) - 1 and inner[i + 1][0] <= inner[k - 1][0])
            self.turned([top[i], top[i + 1] if ahead else top[k - 1], top[k]], np.array((0.0, 1.0, 0.0)))
            i, k = (i + 1, k) if ahead else (i, k - 1)
        for i in range(len(flat)):
            k = (i + 1) % len(flat)
            out = np.array((-inward[i][0], 0.0, -inward[i][1]))
            normal = np.array((out[0], 1.4, out[2]))
            dark = [c * 0.62 for c in tone]
            ids = [self.vertex((flat[j][0], -0.016, flat[j][1]), normal, dark, TURNED, seed) for j in (i, k)] + [self.vertex((inner[j][0], 0.0, inner[j][1]), normal, tone, TURNED, seed) for j in (k, i)]
            self.turned(ids, normal)

    def under(self, corners, low, tone, seed):
        self.turned([self.vertex((x, low, z), (0.0, -1.0, 0.0), tone, TURNED, seed) for x, z in corners], np.array((0.0, -1.0, 0.0)))


BED_LOW, BED_TONE, JOINT_APART, DECK_SIDES = -0.03, (0.56, 0.55, 0.52), 0.25, 8


def joints(rng, long, beside):
    cuts, at = [0.0], rng.uniform(1.4, 3.4)
    while at < long - 1.0:
        if all(abs(at / long - t) * long > JOINT_APART for t in beside):
            cuts.append(at / long)
            at += rng.uniform(2.2, 3.8)
        else:
            at += JOINT_APART
    return [*cuts, 1.0]


def boards(made, lines, reach):
    """Rows of boards between `lines` of z, `reach` of each line wide to either side; a board's edge has a corner at every joint of the row beside it."""
    rng = made.rng
    cuts = []
    for near, far in pairwise(reach):
        cuts.append(joints(rng, 2 * max(near, far), cuts[-1] if cuts else []))
    for i, own in enumerate(cuts):
        def edge(line, beside, a, b):
            return [(reach[line] * (2 * t - 1), lines[line]) for t in sorted({a, b, *(t for t in beside if a < t < b)})]

        for a, b in pairwise(own):
            near, far = edge(i, cuts[max(i - 1, 0)], a, b), edge(i + 1, cuts[min(i + 1, len(cuts) - 1)], a, b)
            made.board(near, far[::-1], pale(rng), rng.uniform(0, 9))
        strip = [(-reach[i], lines[i]), (reach[i], lines[i]), (reach[i + 1], lines[i + 1]), (-reach[i + 1], lines[i + 1])]
        made.turned([made.vertex((x, BED_LOW, z), (0.0, 1.0, 0.0), BED_TONE, TURNED, 1.0) for x, z in strip], np.array((0.0, 1.0, 0.0)))
        made.under(strip, -0.055, pale(rng, 0.8), rng.uniform(0, 9))


def deck_reach(z):
    return DECK_HALF - BORDER * 0.5 - max(0.0, abs(z) - (DECK_HALF - DECK_CUT))


def deck_outline():
    a, b = DECK_HALF, DECK_HALF - DECK_CUT
    return [(b, -a), (a, -b), (a, b), (b, a), (-b, a), (-a, b), (-a, -b), (-b, -a)]


def mitred(made, first, a, b, way, out):
    """Cuts the ends of the beams laid since row `first` on the line that halves the corner, so that two sides of the deck meet and never lie over each other."""
    for i in range(first, len(made.rows)):
        at = np.array(made.rows[i][:3])
        over = float(np.dot(at - a, out)) * math.tan(math.pi / DECK_SIDES)
        end = -1.0 if np.dot(at - (a + b) / 2, way) < 0 else 1.0
        made.rows[i] = (*(at + way * end * over), *made.rows[i][3:])


def fascia(made, p, q, face=0.3):
    rng = made.rng
    a, b = np.array((p[0], 0.0, p[1])), np.array((q[0], 0.0, q[1]))
    way = unit(b - a)
    out = unit((a + b) / 2 * np.array((1.0, 0.0, 1.0)))
    slot = TURNED
    tone = pale(rng, 0.98, 0.03)
    first = len(made.rows)
    made.beam(a + (0.0, 0.03 - face / 2, 0.0), b + (0.0, 0.03 - face / 2, 0.0), out, (0.0, 1.0, 0.0), 0.13, face / 2, tone, slot, rng.uniform(0, 9), 3, 0.03, 0.004)
    made.beam(a + out * 0.05 + (0.0, -face, 0.0), b + out * 0.05 + (0.0, -face, 0.0), out, (0.0, 1.0, 0.0), 0.1, 0.05, pale(rng, 0.86, 0.03), slot, rng.uniform(0, 9), 2, 0.025, 0.002)
    mitred(made, first, a, b, way, out)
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
    lines = [-inner + 2 * inner * i / rows for i in range(rows + 1)]
    boards(made, lines, [deck_reach(z) for z in lines])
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


def arms(name):
    """Two limbs that carry one deck: from the bole at the corner of its cell out under it, the deck on Y = 0 to +X +Z."""
    made = Fine(name)
    rng = made.rng
    for x, z, low in ((10.6, 4.2, -5.2), (4.2, 10.6, -5.8)):
        start, end = np.array((x * 0.05, low - 0.9, z * 0.05)), np.array((x, -0.62, z))
        path = []
        for t in np.linspace(0.0, 1.0, 16) ** 1.4:
            at = start + (end - start) * t
            at[1] = low + (end[1] - low) * (1.0 - (1.0 - t) ** 1.7)
            path.append(at)
        wave = [[rng.uniform(0.92, 1.08) for _ in range(9)] for _ in path]
        thick = collar(path, 0.55 - 0.37 * np.linspace(0.0, 1.0, 16) ** 0.8)
        made.round([(p, r, w) for p, r, w in zip(path, thick, wave, strict=True)], (0.95, 0.95, 0.95), BASE, rng.uniform(0, 9), 9, capped=True)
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


def step(name):
    made = Fine(name)
    rng = made.rng
    half = STEP_TURN / 2
    tone = pale(rng, 0.97, 0.03)

    def at(r, share, y):
        turn = 2 * half * share
        return np.array((r * math.cos(turn), y, -r * math.sin(turn)))

    low, high = STEP_IN, STEP_OUT
    corners = [at(low, -0.62, -0.06), at(high, -0.62, -0.06), at(high, 0.55, -0.06), at(low, 0.55, -0.06)]
    made.hexa(corners + [c + (0.0, 0.06, 0.0) for c in corners], tone, TURNED, 1.0, 0.016)
    made.stick(at(high - 0.03, -0.64, -0.03), at(low, -0.64, -0.03), 0.005, 0.01, silver(rng), OUTER, 0.4)
    for r, wide, tall, drop in ((high - 0.07, 0.035, 0.13, -0.17),):
        made.stick(at(r, -0.5, drop - STEP_RISE / 2), at(r, 0.5, drop + STEP_RISE / 2), wide, tall, pale(rng, 0.92, 0.0), TURNED, 2.0)
    made.stick(at(2.5, 0.0, -0.75), at(high - 0.1, 0.0, -0.1), 0.045, 0.055, pale(rng, 0.88, 0.0), TURNED, 3.0)
    made.stick(at(high - 0.07, 0.0, -0.05), at(high - 0.07, 0.0, 0.88), 0.015, 0.015, tone, BASE, 4.0, (1.0, 0.0, 0.0))
    made.stick(at(high - 0.07, -0.5, 0.9 - STEP_RISE / 2), at(high - 0.07, 0.5, 0.9 + STEP_RISE / 2), 0.04, 0.03, tone, TURNED, 5.0)
    made.stick(at(high - 0.07, -0.5, 0.934 - STEP_RISE / 2), at(high - 0.07, 0.5, 0.934 + STEP_RISE / 2), 0.01, 0.006, silver(rng), OUTER, 0.4)
    return made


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


def drape(name):
    made = Fine(name)
    rng = made.rng
    half, drop, post_foot = 0.78, 2.45, -2.75
    made.stick((-half - 0.1, 0.0, 0.0), (half + 0.1, 0.0, 0.0), 0.028, 0.028, silver(rng), OUTER, 0.4)
    for px in (-half - 0.08, half + 0.08):
        made.round([((px, post_foot, 0.0), 0.055, [1.0] * 8), ((px, 0.08, 0.0), 0.045, [1.0] * 8)], pale(rng, 0.92, 0.03), BASE, 1.0, 8, capped=True)
        made.round([((px, 0.08, 0.0), 0.055, [1.0] * 8), ((px, 0.22, 0.0), 0.0, [1.0] * 8)], silver(rng), OUTER, 0.4, 8)
    cols, rows_n = 12, 10
    palette = (
        np.array((0.86, 0.78, 0.46)),
        np.array((0.44, 0.64, 0.54)),
        np.array((0.72, 0.80, 0.86)),
        np.array((0.88, 0.84, 0.66)),
    )
    grid = []
    for r in range(rows_n + 1):
        v = r / rows_n
        y = -0.04 - (drop - 0.04) * v
        sway = 0.11 * math.sin(math.pi * v)
        band = []
        for c in range(cols + 1):
            u = c / cols
            x = -half + 2.0 * half * u
            pleat = 0.055 * math.sin(math.tau * 3.0 * u) * (0.35 + 0.65 * v)
            band.append(np.array((x, y, sway + pleat)))
        grid.append(band)
    for r in range(rows_n):
        v_mid = (r + 0.5) / rows_n
        colour = silver(rng) if v_mid > 0.88 or v_mid < 0.09 else palette[int(v_mid * len(palette)) % len(palette)]
        for c in range(cols):
            p00, p10, p11, p01 = grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]
            normal = np.cross(p10 - p00, p01 - p00)
            norm = float(np.linalg.norm(normal))
            normal = normal / norm if norm > 1e-6 else np.array((0.0, 0.0, 1.0))
            for way in (1.0, -1.0):
                quad = [p00, p10, p11, p01] if way > 0 else [p00, p01, p11, p10]
                made.turned([made.vertex(p, normal * way, colour, BASE, 1.0) for p in quad], normal * way)
    return made


def chime_post(name):
    made = Fine(name)
    rng = made.rng
    made.round([((0.0, 0.0, 0.0), 0.06, [1.0] * 8), ((0.0, 2.88, 0.0), 0.045, [1.0] * 8)], pale(rng, 0.93, 0.03), BASE, 1.0, 8, capped=True)
    made.round([((0.0, 2.88, 0.0), 0.055, [1.0] * 8), ((0.0, 3.04, 0.0), 0.0, [1.0] * 8)], silver(rng), OUTER, 0.4, 8)
    made.stick((0.0, 2.85, 0.0), (0.0, 2.85, 0.36), 0.024, 0.024, silver(rng), OUTER, 0.4)
    made.stick((0.0, 2.55, 0.0), (0.0, 2.85, 0.26), 0.018, 0.018, pale(rng, 0.95, 0.02), BASE, 1.0)
    return made


def _tarp_pole(made, rng, px, pz, wall_h, cord):
    made.round([((px, 0.0, pz), 0.11, [1.0] * 8), ((px, wall_h + 0.15, pz), 0.09, [1.0] * 8)], pale(rng, 0.90, 0.03), BASE, 1.0, 8, capped=True)
    for cy in (0.55, 1.45, 2.35):
        made.round([((px, cy - 0.03, pz), 0.125, [1.0] * 8), ((px, cy + 0.03, pz), 0.125, [1.0] * 8)], cord, OUTER, 0.6, 8, capped=True)


def tarp_shelter(name):
    made = Fine(name)
    wall_h = 2.75
    x_min, x_max = 0.65, 5.8
    z_min, z_max = -5.8, 4.8
    tarp = np.array((0.22, 0.46, 0.28))
    tarp_hi = np.array((0.28, 0.54, 0.33))
    nx, nz = 8, 8
    grid = []
    for iz in range(nz + 1):
        vz = iz / nz
        z = (z_min - 0.25) + (z_max - z_min + 0.5) * vz
        band = []
        for ix in range(nx + 1):
            ux = ix / nx
            x = (x_min - 0.25) + (x_max - x_min + 0.5) * ux
            crown = 0.42 * math.sin(math.pi * ux) * math.sin(math.pi * vz)
            y = wall_h + 0.12 + crown
            band.append(np.array((x, y, z)))
        grid.append(band)
    for iz in range(nz):
        for ix in range(nx):
            p00, p10, p11, p01 = grid[iz][ix], grid[iz][ix + 1], grid[iz + 1][ix + 1], grid[iz + 1][ix]
            normal = np.cross(p10 - p00, p01 - p00)
            norm = float(np.linalg.norm(normal))
            normal = normal / norm if norm > 1e-6 else np.array((0.0, 1.0, 0.0))
            col = tarp_hi if (ix + iz) % 2 == 0 else tarp
            for way in (1.0, -1.0):
                quad = [p00, p10, p11, p01] if way > 0 else [p00, p01, p11, p10]
                made.turned([made.vertex(p, normal * way, col, BASE, 1.0) for p in quad], normal * way)
    return made


def tarp_wall_north(name):
    made = Fine(name)
    rng = made.rng
    wall_h = 2.75
    x_min, x_max = 0.65, 5.8
    z_min = -5.8
    cord = np.array((0.68, 0.58, 0.40))
    for px in (x_min, (x_min + x_max) * 0.5, x_max):
        _tarp_pole(made, rng, px, z_min, wall_h, cord)
    mid_y = (wall_h + 0.14) * 0.5
    half_h = (wall_h + 0.14) * 0.5
    for i in range(18):
        u0 = x_min + (x_max - x_min) * i / 18.0 + 0.015
        u1 = x_min + (x_max - x_min) * (i + 1) / 18.0 - 0.015
        made.beam((u0, mid_y, z_min), (u1, mid_y, z_min), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.04, half_h, pale(rng, 0.92, 0.05), TURNED, rng.uniform(0, 8), 1, 0.008, 0.0)
    for cy in (0.55, 1.45, 2.35):
        made.stick((x_min, cy, z_min), (x_max, cy, z_min), 0.03, 0.03, cord, OUTER, 0.6)
    return made


def tarp_wall_east(name):
    made = Fine(name)
    rng = made.rng
    wall_h = 2.75
    x_max = 5.8
    z_min, z_max = -5.8, 4.8
    cord = np.array((0.68, 0.58, 0.40))
    for pz in ((z_min + z_max) * 0.5, z_max):
        _tarp_pole(made, rng, x_max, pz, wall_h, cord)
    mid_y = (wall_h + 0.14) * 0.5
    half_h = (wall_h + 0.14) * 0.5
    for i in range(20):
        v0 = z_min + (z_max - z_min) * i / 20.0 + 0.015
        v1 = z_min + (z_max - z_min) * (i + 1) / 20.0 - 0.015
        made.beam((x_max, mid_y, v0), (x_max, mid_y, v1), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.04, half_h, pale(rng, 0.92, 0.05), TURNED, rng.uniform(0, 8), 1, 0.008, 0.0)
    for cy in (0.55, 1.45, 2.35):
        made.stick((x_max, cy, z_min), (x_max, cy, z_max), 0.03, 0.03, cord, OUTER, 0.6)
    return made


def tarp_post(name):
    made = Fine(name)
    _tarp_pole(made, made.rng, 0.65, 4.8, 2.75, np.array((0.68, 0.58, 0.40)))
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


def rampart_point(x, z, y, s, tables, dips, slope, passage=False):
    still = max(0.0, min(1.0, (abs(x) - STILL_FROM) / (STILL_TO - STILL_FROM))) if passage and MOUTH_IN < z < MOUTH_OUT + 0.8 else 1.0
    keep = max(0.0, min(1.0, (z - EDGE_IN) / 0.9, (EDGE_OUT - z) / 0.9)) * still
    walk = 0.25 if -7.5 < z < 6.0 and y > 4.2 else 1.0
    swell = (0.3 * lumps(tables[0], x, s, 5.0) + 0.13 * lumps(tables[1], x, s, 2.3)) * keep * walk
    if 6.0 < z < 8.6 and y > 4.4:
        y += crest_lift(x, tables, dips) * min(1.0, (z - 6.0) / 0.5, (8.6 - z) / 0.7) * still
    return np.array((x, y + swell * slope[1], z + swell * slope[0]))


def gate_columns(columns):
    """The columns of the gate's piece: two of them stand on the edges of the front, however few there are."""
    if columns == 52:
        return np.linspace(-WALL_LONG / 2, WALL_LONG / 2, columns + 1)
    beside = np.linspace(FRONT_HALF, WALL_LONG / 2, columns // 2)
    return np.concatenate((-beside[::-1], [0.0], beside))


def rampart(name, columns=52, step=0.8, passage=False):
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
    xs = gate_columns(columns) if passage else np.linspace(-WALL_LONG / 2, WALL_LONG / 2, columns + 1)
    columns = len(xs) - 1
    grid = np.zeros((columns + 1, len(line), 3))
    for j, (z, y) in enumerate(line):
        a, b = line[max(j - 1, 0)], line[min(j + 1, len(line) - 1)]
        across = unit(np.array((-(b[1] - a[1]), b[0] - a[0])))
        for i in range(columns + 1):
            grid[i, j] = rampart_point(float(xs[i]), z, y, along[j], tables, dips, across, passage)
    ids = np.zeros((columns + 1, len(line)), int)
    for i in range(columns + 1):
        for j, (z, y) in enumerate(line):
            before, after = grid[(i - 1) % columns if i in (0, columns) else i - 1, j].copy(), grid[(i + 1) % columns if i == columns else i + 1, j].copy()
            before[0], after[0] = xs[i - 1] if i else xs[-2] - WALL_LONG, xs[i + 1] if i < columns else xs[1] + WALL_LONG
            normal = unit(np.cross(grid[i, min(j + 1, len(line) - 1)] - grid[i, max(j - 1, 0)], after - before))
            worn = max(0.0, 1.0 - abs(z + 0.35 + 0.3 * lumps(tables[0], grid[i, j, 0], 60.0, 5.0)) / 1.25)
            bed = max(0.0, 1.0 - abs(z - FOSSE_AT) / 2.4)
            bare = max(0.0, 1.7 * lumps(tables[1], grid[i, j, 0], along[j], 2.3) - 0.95) if 0.3 < y < 4.2 or y < OUTSIDE - 0.4 or -2.6 < y < -0.6 else 0.0
            ids[i, j] = made.vertex(grid[i, j], normal, (min(1.0, 1.1 * worn + 0.9 * bed + bare), min(1.0, 1.2 * bed), max(0.0, min(1.0, max(EDGE_IN + 1.0 - z, z - EDGE_OUT + 1.0)))), BASE, 0.0)
    for i in range(columns):
        for j in range(len(line) - 1):
            if passage and in_passage(i, j, grid):
                continue
            a, b, c, d = ids[i, j], ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]
            made.faces += [(a, c, b), (a, d, c)] if (i + j) % 2 else [(a, d, b), (b, d, c)]
    made.surface = grid
    return made


def in_passage(i, j, grid):
    """Whether a quad of the rampart's skin lies before one of the two fronts of the gate's passage, between their cheek walls."""
    x, z = ((grid[i, j, k] + grid[i + 1, j + 1, k]) / 2 for k in (0, 2))
    return abs(x) < FRONT_HALF and (FRONT_OUT < z < MOUTH_OUT or MOUTH_IN < z < FRONT_IN)


def far_rampart(name):
    near = name.removesuffix("-far")
    return rampart(near, 13, 2.4, near.endswith(GATE_PIECE))


def blades(name, count=5200):
    made_ground = rampart("rampart-" + name[-1], passage=name[-1] == GATE_PIECE)
    ground = made_ground.surface
    made = Fine(name)
    rng = made.rng
    columns, rows = ground.shape[0] - 1, ground.shape[1] - 1
    areas = np.linalg.norm(np.cross(ground[1:, :-1] - ground[:-1, :-1], ground[:-1, 1:] - ground[:-1, :-1]), axis=2).reshape(-1)
    share = np.cumsum(areas) / areas.sum()
    left = count
    while left > 0:
        cell = int(np.searchsorted(share, rng.random()))
        i, j = min(cell // rows, columns - 1), cell % rows
        if name[-1] == GATE_PIECE and in_passage(i, j, ground):
            continue
        u, v = rng.random(), rng.random()
        p = ground[i, j] * (1 - u) * (1 - v) + ground[i + 1, j] * u * (1 - v) + ground[i, j + 1] * (1 - u) * v + ground[i + 1, j + 1] * u * v
        out = unit(np.cross(ground[i, j + 1] - ground[i, j], ground[i + 1, j] - ground[i, j]))
        if (-7.6 < p[2] < 6.1 and p[1] > 4.2) or p[1] < WATER_LEVEL + 0.05:
            continue
        tall = rng.choice((0.18, 0.24, 0.32, 0.46)) * (1.25 if p[1] < OUTSIDE - 0.3 or p[1] > 4.7 else 1.0)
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



def deck_whole(name):
    """A deck without boards, seen from 48 m: slab, stringers and limbs; the outer slot is the bark."""
    made = Fine(name)
    wood, up = (0.93, 0.92, 0.9), np.array((0.0, 1.0, 0.0))
    ring = deck_outline()
    for y, way, lit in ((0.03, up, 1.0), (-0.45, -up, 0.85)):
        made.turned([made.vertex((x, y, z), way, [c * lit for c in wood], BASE, 0.0) for x, z in ring], way)
    for (xa, za), (xb, zb) in pairwise([*ring, ring[0]]):
        out = unit(np.array(((xa + xb) / 2, 0.0, (za + zb) / 2)))
        made.turned([made.vertex(p, out, wood, BASE, 0.0) for p in ((xa, 0.03, za), (xb, 0.03, zb), (xb, -0.45, zb), (xa, -0.45, za))], out)
    return made


def bole_whole(name):
    """The bole of the great mallorn with its stair, seen from beyond the reach of the mallorn-bole part."""
    made = Fine(name)
    wood, bark, up = (0.93, 0.92, 0.9), (0.95, 0.95, 0.94), np.array((0.0, 1.0, 0.0))
    levels = (0.0, 1.6, 3.5, 6.0, 12.0, 18.0, 24.0, 30.0)
    made.round([((0.0, y, 0.0), bole_grow(y), [1.0] * 10) for y in levels], bark, OUTER, 0.0, 10)
    if name.endswith("stair"):
        marks = [*range(0, STAIR_STEPS, 4), STAIR_STEPS]
        for i, j in pairwise(marks):
            (a, b), (c, d) = ([np.array((r * math.cos(k * STEP_TURN), HIGH - k * STEP_RISE, r * math.sin(k * STEP_TURN))) for r in (STEP_IN, STEP_OUT)] for k in (i, j))
            for normal in (up, -up):
                made.turned([made.vertex(p + normal * 0.07, normal, wood, BASE, 0.0) for p in (a, b, d, c)], normal)
    return made


def sign(made, middle, size=0.62, ahead=(1.0, 0.0, 0.0)):
    """The silver sign of the house: a star of eight rays over a leaf."""
    rng = made.rng
    ahead = np.asarray(ahead, float)
    for k in range(8):
        turn = math.tau * k / 8
        long = size * (1.0 if k % 2 == 0 else 0.55)
        way, side = np.array((0.0, math.cos(turn), math.sin(turn))), np.array((0.0, -math.sin(turn), math.cos(turn)))
        made.turned([made.vertex(p, ahead + 0.3 * way, silver(rng), OUTER, 0.4) for p in (middle + ahead * 0.03, middle + way * long * 0.35 + side * 0.055, middle + way * long, middle + way * long * 0.35 - side * 0.055)], ahead)


def gate(name):
    """The timber of the gate's passage in the frame of its rampart piece (X along the wall, Z outward): carved sides from front to front and a beamed ceiling under the walk."""
    made = Fine(name)
    rng = made.rng
    high, half, z0, z1 = PASS_HIGH, PASS_HALF, FRONT_IN + 0.3, FRONT_OUT - 0.3
    for way in (-1, 1):
        ahead = np.array((-way, 0.0, 0.0))
        x = way * (half - 0.02)
        for a, b in pairwise(np.linspace(z0, z1, 9)):
            made.turned([made.vertex((x, y, z), ahead, pale(rng, 0.9, 0.03), TURNED, 3.0) for y, z in ((-0.1, a), (-0.1, b), (high, b), (high, a))], ahead)
        for z in np.arange(z0 + 0.3, z1 - 0.2, 0.33):
            made.stick((x - way * 0.02, -0.05, z), (x - way * 0.02, high - 0.04, z), 0.012, 0.014, pale(rng, 0.78, 0.03), TURNED, rng.uniform(0, 9))
        for level in (0.9, 2.5):
            made.stick((x - way * 0.03, level, z0 + 0.1), (x - way * 0.03, level, z1 - 0.1), 0.05, 0.11, pale(rng, 0.98, 0.02), TURNED, 2.0)
            made.stick((x - way * 0.085, level, z0 + 0.2), (x - way * 0.085, level, z1 - 0.2), 0.004, 0.016, silver(rng), OUTER, 0.4)
        for z in np.arange(z0 + 1.2, z1 - 2.8, 3.3):
            sign(made, np.array((x - way * 0.1, 1.7, z)), 0.62, ahead)
    made.turned([made.vertex((sx * (half + 0.02), high, z), (0.0, -1.0, 0.0), pale(rng, 0.88, 0.03), TURNED, 5.0) for sx, z in ((-1, z0), (1, z0), (1, z1), (-1, z1))], np.array((0.0, -1.0, 0.0)))
    for z in np.arange(z0 + 0.4, z1, 0.9):
        made.stick((-half, high - 0.12, z), (half, high - 0.12, z), 0.12, 0.1, pale(rng, 0.9, 0.04), TURNED, rng.uniform(0, 9))
    return made


LEAF_WIDE, LEAF_HIGH, LEAF_THICK, LEAF_AT = 2.03, 3.32, 0.12, FRONT_OUT - 0.42


def leaf(name):
    """One leaf of the Great Gates, its hinge on X 0 and its meeting edge on X LEAF_WIDE, its foot on Y 0: pale boards in a frame, closed by a plain board in the middle of its thickness that also meets the other leaf's, and on both faces half a silver tree whose stem is the meeting edge, under half a star."""
    made = Fine(name)
    rng = made.rng
    wide, high, half = LEAF_WIDE, LEAF_HIGH, LEAF_THICK / 2
    for a, b in pairwise(np.linspace(0.02, wide - 0.02, 10)):
        made.box((a + 0.004, 0.02, -half * 0.6), (b - 0.004, high - 0.02, half * 0.6), pale(rng, 0.93, 0.04), TURNED, rng.uniform(0, 9), 0.008)
    for x in (0.08, wide - 0.08):
        made.box((x - 0.08, 0.0, -half), (x + 0.08, high, half), pale(rng, 1.0, 0.02), BASE, rng.uniform(0, 9), 0.014)
    for y in (0.12, 0.98, high - 0.12):
        made.box((0.16, y - 0.12, -half), (wide - 0.16, y + 0.12, half), pale(rng, 1.0, 0.02), TURNED, rng.uniform(0, 9), 0.014)
    for face in (-1, 1):
        z, out = face * (half + 0.004), np.array((0.0, 0.0, float(face)))
        flat = lambda points, z=z, out=out: made.turned([made.vertex((x, y, z), out, silver(rng), OUTER, 0.4) for x, y in points], out)
        for y in (0.25, 0.85, 1.11, high - 0.25):
            made.stick((0.16, y, z), (wide - 0.16, y, z), 0.004, 0.009, silver(rng), OUTER, 0.4, up=(0.0, 1.0, 0.0))
        flat([(wide - 0.075, 1.2), (wide, 1.2), (wide, 2.45), (wide - 0.03, 2.45)])
        for root, reach, rise in ((1.35, 1.45, 0.62), (1.58, 1.25, 0.85), (1.82, 1.0, 0.95), (2.05, 0.7, 0.88)):
            path = [np.array((wide - 0.03 - reach * t, root + rise * (1.0 - (1.0 - t) ** 1.8), z)) for t in np.linspace(0.0, 1.0, 9)]
            made.curve(path, [0.02 * (1.0 - 0.75 * t) for t in np.linspace(0.0, 1.0, 9)], silver(rng), OUTER, 0.4, 4)
            for i in range(2, 9):
                way = unit(path[i] - path[i - 1])
                for turn in (-1, 1):
                    lean = way * 0.6 + np.array((-way[1], way[0], 0.0)) * turn * 0.8
                    side = np.array((-lean[1], lean[0], 0.0)) * 0.24
                    tip = path[i] + lean * 0.17
                    flat([p[:2] for p in (path[i], (path[i] + tip) / 2 + side * 0.17, tip, (path[i] + tip) / 2 - side * 0.17)])
        for k in range(5):
            turn = math.pi / 2 + math.pi * k / 4
            long = 0.27 if k % 2 == 0 else 0.16
            way, side = np.array((math.cos(turn), math.sin(turn))), np.array((-math.sin(turn), math.cos(turn)))
            middle = np.array((wide - 0.002, 2.76))
            flat([p for p in (middle, middle + way * long * 0.35 + side * 0.03, middle + way * long, middle + way * long * 0.35 - side * 0.03)])
        made.stick((wide - 0.3, 1.4, z), (wide - 0.3, 1.15, z), 0.014, 0.014, silver(rng), OUTER, 0.4)
    core = pale(rng, 0.6, 0.01)
    for face in (-1.0, 1.0):
        out = np.array((0.0, 0.0, face))
        made.turned([made.vertex((x, y, 0.0), out, core, TURNED, 3.0) for x, y in ((0.0, -0.008), (wide + 0.005, -0.008), (wide + 0.005, high), (0.0, high))], out)
    return made


SLATE = (0.55, 0.57, 0.6)
LAMPS = ((0.0, PASS_HIGH - 0.2, 3.2), (-13.2, 2.86, 11.05))
LANE_FROM, LANE_TO, FLOOR_FROM = MOUTH_IN - 0.1, 10.35, 10.3
LANE_LEVEL = 0.02
DECK_LINE, DECK_EAST, DECK_WEST, DECK_CORNER = 14.0, 3.9, -18.0, 1.3
SHOULDER_BEND = 65.0
SPAN_AT, SPAN_TURN, SPAN_HALF, SPAN_TO, SPAN_CROWN, SPAN_FOOT = (-15.03, 11.55), math.radians(20.0), 2.5, 15.6, 8.0, 12.9
KERB = ((-1.0, 0.45), (0.4, 0.45), (0.44, 0.4), (0.44, 0.33), (0.38, 0.29), (0.38, 0.0), (-1.0, 0.0), (-1.0, 0.45))
COVE = ((0.06, 0.0), (0.06, -0.15), (-0.02, -0.21), (-0.02, -0.34), (-0.12, -0.42), (-0.3, -0.62), (-0.62, -0.95), (-0.95, -1.4), (-1.2, -2.0), (-1.35, -2.7), (-1.4, -3.6))


def ground_at(d):
    return float(np.interp(d, [q[0] for q in PROFILE], [q[1] for q in PROFILE]))


def clipped(points, shape):
    """What of the outline `points` lies in the convex outline `shape`, both turning the same way."""
    out = [np.asarray(p, float) for p in points]
    ring = [np.asarray(p, float) for p in shape]
    area = sum(a[0] * b[1] - a[1] * b[0] for a, b in pairwise([*ring, ring[0]]))
    for a, b in pairwise([*ring, ring[0]]):
        depth = lambda p, a=a, b=b: ((b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])) * math.copysign(1.0, area)
        kept = []
        for p, q in pairwise([*out, *out[:1]]):
            if depth(p) >= 0.0:
                kept.append(p)
            if depth(p) * depth(q) < 0.0:
                kept.append(p + (q - p) * depth(p) / (depth(p) - depth(q)))
        out = kept
    return out


def paving(made, shape, pattern, put=lambda a, b: (a, b), level=0.0):
    """Flagstones laid at the height `level` over the convex outline `shape`, in staggered courses with a seam between each, and a dark bed under them so that no gap shows the ground."""
    rng, up = made.rng, np.array((0.0, 1.0, 0.0))
    flat = lambda points, y, tone: made.turned([made.vertex((put(*p)[0], y, put(*p)[1]), up, tone, BASE, 1.0) for p in points], up)
    flat(shape, -0.03, (0.52, 0.52, 0.5))
    (x0, z0), (x1, z1) = np.min(shape, axis=0), np.max(shape, axis=0)
    for row in range(math.floor(z0 / 0.9), math.ceil(z1 / 0.9)):
        for col in range(math.floor(x0 / 1.3) - 1, math.ceil(x1 / 1.3) + 1):
            a, c = (col + (0.0 if row % 2 else 0.5)) * 1.3, row * 0.9
            stone = clipped([(a + 0.012, c + 0.01), (a + 1.288, c + 0.01), (a + 1.288, c + 0.89), (a + 0.012, c + 0.89)], shape)
            if len(stone) > 2:
                flat(stone, level, pattern(row, a + 0.65, c + 0.45) or pale(rng, 0.95, 0.03))


def lane_pattern(row, x, z):
    """Dark and pale stones of the lane, a diamond turning down its length."""
    across = abs(x) / PASS_HALF
    if across > 0.78:
        return None
    return SLATE if (int(z // 1.8) + int(across * 3.0)) % 2 == 0 else None


def offsets(path):
    """The outward way at each corner of a line seen from above, as long as its mitre is."""
    path = [np.asarray(p, float) for p in path]
    outs = [np.array((w[1], -w[0])) for w in (unit(b - a) for a, b in pairwise(path))]
    corners = [outs[0], *[(a + b) / (1.0 + float(a @ b)) for a, b in pairwise(outs)], outs[-1]]
    return path, corners, outs


def swept(made, path, profile, tone, slot=BASE, seed=2.0, caps=False):
    """A moulding: the outline `profile` [(out, y)] drawn along a line seen from above, its corners mitred. The line's outer side is its right hand."""
    path, corners, outs = offsets(path)
    for i, out in enumerate(outs):
        for (o0, y0), (o1, y1) in pairwise(profile):
            normal = np.array((out[0] * (y0 - y1), o1 - o0, out[1] * (y0 - y1)))
            if np.linalg.norm(normal) < 1e-9:
                continue
            spots = [(path[k] + corners[k] * o, y) for k, o, y in ((i, o0, y0), (i + 1, o0, y0), (i + 1, o1, y1), (i, o1, y1))]
            made.turned([made.vertex((p[0], y, p[1]), normal, tone, slot, seed) for p, y in spots], normal)
    if caps:
        for k, way in ((0, path[0] - path[1]), (-1, path[-1] - path[-2])):
            made.turned([made.vertex((*(path[k] + corners[k] * o)[:1], y, (path[k] + corners[k] * o)[1]), (way[0], 0.0, way[1]), tone, slot, seed) for o, y in profile[:-1]], np.array((way[0], 0.0, way[1])))


def bar(low, high, inner, outer):
    """The closed outline of a square moulding, for `swept`."""
    return ((inner, high), (outer, high), (outer, low), (inner, low), (inner, high))


def railing(made, path, inset=0.17):
    """A low carved stone rail along a line: sill, silver scrolls, top rail and a post at each corner."""
    rng = made.rng
    stone = lambda light=0.96: pale(rng, light, 0.02)
    swept(made, path, bar(0.0, 0.15, -inset - 0.16, -inset + 0.16), stone(), caps=True)
    swept(made, path, bar(0.87, 0.97, -inset - 0.1, -inset + 0.1), stone(1.0), caps=True)
    swept(made, path, bar(0.975, 0.99, -inset - 0.014, -inset + 0.014), silver(rng), OUTER, 0.4)
    points, corners, _ = offsets(path)
    line = [p - c * inset for p, c in zip(points, corners, strict=True)]
    for k, (a, b) in enumerate(pairwise(line)):
        count = max(1, round(math.dist(a, b) / 0.62))
        way = unit(b - a)
        for i in range(count + (k == len(line) - 2)):
            at = a + (b - a) * i / count
            if i % 5 == 0 and (i < count - 2 or i == count):
                made.round([((at[0], y, at[1]), r, [1.0] * 8) for y, r in ((0.1, 0.16), (0.8, 0.13), (0.98, 0.18), (1.08, 0.18), (1.12, 0.06), (1.22, 0.1), (1.34, 0.0))], stone(1.0), BASE, 4.0, 8)
            else:
                lean = 0.17 * (1 if i % 2 else -1)
                made.curve([(at[0] + way[0] * s, y, at[1] + way[1] * s) for s, y in ((-lean, 0.13), (0.5 * lean, 0.5), (lean, 0.89))], [0.03, 0.022, 0.03], silver(rng), OUTER, 0.4, 4)


def on_span(east, south):
    """A place on the bridge, in metres east and south of its room's middle, in the frame of the gate's piece."""
    c, s = math.cos(SPAN_TURN), math.sin(SPAN_TURN)
    return (SPAN_AT[0] + east * c + south * s, SPAN_AT[1] - east * s + south * c)


def span_low(south):
    return -0.6 - 1.3 * ((south - SPAN_CROWN) / 6.0) ** 2


def span_from(east):
    """How far south the bridge leaves the landing's edge on this side of its middle."""
    return (DECK_LINE - SPAN_AT[1] + east * math.sin(SPAN_TURN)) / math.cos(SPAN_TURN)


def landing_line():
    near = lambda t: LANE_TO - 0.4 - max(0.0, -t - WALL_LONG / 2) ** 2 / (2 * SHOULDER_BEND)
    return [(DECK_EAST, near(0.0)), (DECK_EAST, DECK_LINE - DECK_CORNER), (DECK_EAST - DECK_CORNER, DECK_LINE), (DECK_WEST + DECK_CORNER, DECK_LINE), (DECK_WEST, DECK_LINE - DECK_CORNER), (DECK_WEST, near(DECK_WEST))]


def front(made, plane, out, top, proud):
    """One face of the gate: two piers and one entablature in one plane, as wide as the cut in the turf, the entablature's top on the turf's edge, slender shafts beside the opening."""
    rng = made.rng
    stone = lambda light=0.96: pale(rng, light, 0.025)
    half, wide, high = LEAF_WIDE, FRONT_HALF + 0.02, PASS_HIGH
    back, ahead = plane - out * 0.36, np.array((0.0, 0.0, float(out)))
    deep = lambda x0, x1, y0, y1, more, tone, bevel=0.012, slot=BASE: made.box((x0, y0, min(back, plane + out * more)), (x1, y1, max(back, plane + out * more)), tone, slot, rng.uniform(0, 9), bevel)
    for way in (-1, 1):
        for y0, y1 in pairwise((-0.3, 0.42, 1.0, 1.6, 2.2, 2.8, high)):
            deep(*sorted((way * half, way * wide)), y0 + 0.003, y1 - 0.003, 0.0, stone())
        deep(*sorted((way * (half + 0.02), way * wide)), -0.3, 0.3, 0.1, stone())
        at = way * (half + 0.24)
        made.round([((at, y, plane + out * 0.05), r, [1.0] * 10) for y, r in ((0.3, 0.17), (0.38, 0.17), (0.44, 0.115), (1.7, 0.105), (2.95, 0.095), (3.0, 0.12), (3.05, 0.1), (3.3, 0.19), (high, 0.2))], stone(1.0), BASE, 4.0, 10)
        for y in (0.46, 2.97):
            made.round([((at, y, plane + out * 0.05), 0.125, [1.0] * 10), ((at, y + 0.03, plane + out * 0.05), 0.125, [1.0] * 10)], silver(rng), OUTER, 0.4, 10)
    tall = top - high
    lines = (high, high + 0.2 * tall, top - 0.24 * tall, top)
    deep(-wide, wide, lines[0], lines[1], 0.1, stone(1.0))
    deep(-wide, wide, lines[1], lines[2], 0.03, stone())
    deep(-wide, wide, lines[2], lines[2] + 0.45 * (top - lines[2]), 0.12, stone(1.0))
    deep(-wide, wide, lines[2] + 0.45 * (top - lines[2]), top, proud, stone(1.0), 0.02)
    face = plane + out * 0.034
    made.stick((-wide, lines[1] + 0.03, plane + out * 0.06), (wide, lines[1] + 0.03, plane + out * 0.06), 0.01, 0.018, silver(rng), OUTER, 0.4)
    middle = (lines[1] + lines[2]) / 2 + 0.02
    size = (lines[2] - lines[1]) * 0.44
    ring = [np.array((1.1 * size * math.sin(math.tau * k / 24), middle + 1.1 * size * math.cos(math.tau * k / 24), face + out * 0.01)) for k in range(24)]
    made.turned([made.vertex(p, ahead, SLATE, BASE, 1.0) for p in ring], ahead)
    made.curve([*ring, ring[0]], [0.016] * 25, silver(rng), OUTER, 0.4, 4)
    for k in range(8):
        turn = math.tau * k / 8
        long = size * (1.0 if k % 2 == 0 else 0.55)
        way, side = np.array((math.sin(turn), math.cos(turn), 0.0)), np.array((math.cos(turn), -math.sin(turn), 0.0))
        heart = np.array((0.0, middle, face + out * 0.02))
        made.turned([made.vertex(p, ahead + 0.3 * way, silver(rng), OUTER, 0.4) for p in (heart, heart + way * long * 0.35 + side * size * 0.1, heart + way * long, heart + way * long * 0.35 - side * size * 0.1)], ahead)
    for way in (-1, 1):
        path = [np.array((way * x, middle + size * 0.42 * math.sin((x - 0.5) * 4.6), face)) for x in np.linspace(0.62, wide - 0.2, 22)]
        made.curve(path, [0.024] * 22, silver(rng), OUTER, 0.4, 4)
        for i in range(2, 21, 2):
            ahead_, turn = unit(path[i] - path[i - 1]), 1 if i % 4 else -1
            lean = ahead_ * 0.7 + np.array((-ahead_[1], ahead_[0], 0.0)) * turn
            tip, side = path[i] + lean * size * 0.5 + ahead * 0.02, np.array((-lean[1], lean[0], 0.0)) * size * 0.2 + ahead * 0.02
            made.turned([made.vertex(p, ahead, silver(rng), OUTER, 0.4) for p in (path[i], (path[i] + tip) / 2 + side, tip, (path[i] + tip) / 2 - side)], ahead)


def cheeks(made, plane, foot, newel):
    """The two walls that hold the turf back beside a front: their faces square to it, their copings on the slope's own line."""
    rng = made.rng
    stone = lambda light=0.96: pale(rng, light, 0.025)
    out = math.copysign(1.0, foot - plane)
    low = -0.7
    line = sorted({plane, foot, *[q[0] for q in PROFILE if min(plane, foot) < q[0] < max(plane, foot)]}, reverse=out < 0)
    tops = [(z, max(ground_at(z), low + 0.1) + 0.05) for z in line]
    for way in (-1, 1):
        inner, outer = way * FRONT_HALF, way * (FRONT_HALF + 0.42)
        ahead = np.array((-way, 0.0, 0.0))
        for y0, y1 in pairwise((low, 0.42, 1.0, 1.6, 2.2, 2.8, 3.4, 4.0, 5.0)):
            course = stone(0.94)
            shape = clipped([(plane, y0 + 0.004), (foot, y0 + 0.004), (foot, y1 - 0.004), (plane, y1 - 0.004)], [(plane, low), *[(z, y) for z, y in ((foot, low), *tops[::-1])]]) if len(tops) == 2 else under(tops, y0 + 0.004, y1 - 0.004)
            if len(shape) > 2:
                made.turned([made.vertex((inner, y, z), ahead, course, BASE, 2.0) for z, y in shape], ahead)
        for strip in strips(tops, low):
            made.turned([made.vertex((inner + way * 0.01, y, z), ahead, (0.55, 0.55, 0.53), BASE, 2.0) for z, y in strip], ahead)
        for (za, ya), (zb, yb) in pairwise(tops):
            along = unit(np.array((0.0, yb - ya, zb - za)))
            normal = np.array((0.0, abs(along[2]), -along[1] * math.copysign(1.0, along[2])))
            corner = lambda x, y, z, lift, normal=normal: np.array((x, y, z)) + normal * lift
            x0, x1 = inner - way * 0.06, outer
            quad = lambda points, n: made.turned([made.vertex(p, n, stone(1.0), BASE, 3.0) for p in points], n)
            quad([corner(x0, ya, za, 0.05), corner(x1, ya, za, 0.05), corner(x1, yb, zb, 0.05), corner(x0, yb, zb, 0.05)], normal)
            for x, n in ((x0, ahead), (x1, -ahead)):
                quad([corner(x, ya, za, 0.05), corner(x, yb, zb, 0.05), corner(x, yb, zb, -0.14), corner(x, ya, za, -0.14)], n)
            made.stick(corner(inner - way * 0.065, ya, za, -0.05), corner(inner - way * 0.065, yb, zb, -0.05), 0.004, 0.012, silver(rng), OUTER, 0.4, up=normal)
        if newel:
            at, z = way * (FRONT_HALF + 0.17), foot - out * 0.1
            made.box((at - 0.24, low, z - 0.24), (at + 0.24, 0.98, z + 0.24), stone(), BASE, 1.0, 0.02)
            made.box((at - 0.29, 0.98, z - 0.29), (at + 0.29, 1.1, z + 0.29), stone(1.0), BASE, 1.0, 0.02)
            made.round([((at, y, z), r, [1.0] * 10) for y, r in ((1.1, 0.08), (1.2, 0.19), (1.34, 0.21), (1.48, 0.15), (1.6, 0.0))], stone(1.0), BASE, 4.0, 10)
            made.round([((at, y, z), 0.215, [1.0] * 10) for y in (1.32, 1.35)], silver(rng), OUTER, 0.4, 10)


def strips(tops, low):
    """What lies under a bending line down to `low`, as four-cornered pieces a fan can draw."""
    return [[(za, low), (zb, low), (zb, yb), (za, ya)] for (za, ya), (zb, yb) in pairwise(tops)]


def under(tops, y0, y1):
    """The part between two heights of what lies under a line that only falls or only rises."""
    zs = np.array([z for z, _ in tops])
    ys = np.array([y for _, y in tops])
    order = np.argsort(ys)
    z_at = lambda y: float(np.interp(y, ys[order], zs[order]))
    if ys.max() <= y0:
        return []
    tall = zs[int(np.argmax(ys))]
    high = min(y1, float(ys.max()))
    between = sorted(((y, z) for z, y in tops if y0 < y < high), reverse=False)
    return [(tall, y0), (z_at(y0) if y0 > ys.min() else zs[int(np.argmin(ys))], y0), *[(z, y) for y, z in between], (z_at(high), high), *([(tall, high)] if abs(z_at(high) - tall) > 1e-6 else [])]


def span(made, light=False):
    """The white bridge from the landing's edge over the fosse to the road's bank: a level deck, solid sides, a soffit that thins to its middle, no pier and no opening."""
    rng = made.rng
    stone = lambda tone=0.94: pale(rng, tone, 0.02)
    ways = np.linspace(0.0, 1.0, 4 if light else 13)
    line = lambda east: [(east, (span_from(east) - 0.6) + (SPAN_FOOT - span_from(east) + 0.6) * t) for t in ways]
    left, right = line(-SPAN_HALF), line(SPAN_HALF)
    put = lambda p, y: (on_span(*p)[0], y, on_span(*p)[1])
    for a, b, c, d in zip(left, left[1:], right[1:], right, strict=False):
        made.turned([made.vertex(put(p, span_low(p[1])), (0.0, -1.0, 0.0), stone(0.86), BASE, 2.0) for p in (a, b, c, d)], np.array((0.0, -1.0, 0.0)))
    for side, way in ((left, -1.0), (right, 1.0)):
        out = np.array((way * math.cos(SPAN_TURN), 0.0, -way * math.sin(SPAN_TURN)))
        for a, b in pairwise(side):
            made.turned([made.vertex(put(p, y), out, stone(), BASE, 2.0) for p, y in ((a, 0.0), (b, 0.0), (b, span_low(b[1])), (a, span_low(a[1])))], out)
        foot = side[-1]
        made.turned([made.vertex(put((foot[0], s), y), out, stone(), BASE, 2.0) for s, y in ((SPAN_FOOT, 0.0), (SPAN_TO, 0.0), (SPAN_TO, -3.6), (SPAN_FOOT, -3.6))], out)
    south = np.array((math.sin(SPAN_TURN), 0.0, math.cos(SPAN_TURN)))
    for s, y, way in ((SPAN_FOOT, span_low(SPAN_FOOT) + 0.05, -1.0), (SPAN_TO, 0.0, 1.0)):
        made.turned([made.vertex(put((e, s), h), south * way, stone(0.9), BASE, 2.0) for e, h in ((-SPAN_HALF, y), (SPAN_HALF, y), (SPAN_HALF, -3.6), (-SPAN_HALF, -3.6))], south * way)


def rail_lines():
    """The two lines the rails and the moulded edge follow, from the bank to the road: east of the way, and west of it."""
    edge = landing_line()
    corner = lambda east: on_span(east, span_from(east))
    return [[*edge[:3], corner(SPAN_HALF), on_span(SPAN_HALF, SPAN_TO)], [on_span(-SPAN_HALF, SPAN_TO), corner(-SPAN_HALF), *edge[3:]]]


def landing(name):
    """The white stone of the gate in the frame of its rampart piece (X along the wall, Z outward): an upright front at each end of the passage with its cheek walls, the paved lane, the landing along the wall's foot, coved down to the bank, and the bridge over the fosse."""
    made = Fine(name)
    rng = made.rng
    front(made, FRONT_OUT, 1, ground_at(FRONT_OUT), 0.2)
    front(made, FRONT_IN, -1, ground_at(FRONT_IN), 0.14)
    cheeks(made, FRONT_OUT, 10.62, True)
    cheeks(made, FRONT_IN, -8.75, False)
    paving(made, [(-PASS_HALF, FRONT_IN), (PASS_HALF, FRONT_IN), (PASS_HALF, FRONT_OUT), (-PASS_HALF, FRONT_OUT)], lane_pattern, level=LANE_LEVEL)
    paving(made, [(-FRONT_HALF, LANE_FROM), (FRONT_HALF, LANE_FROM), (FRONT_HALF, FRONT_IN), (-FRONT_HALF, FRONT_IN)], lane_pattern, level=LANE_LEVEL)
    paving(made, [(-FRONT_HALF, FRONT_OUT), (FRONT_HALF, FRONT_OUT), (FRONT_HALF, FLOOR_FROM), (-FRONT_HALF, FLOOR_FROM)], lane_pattern)
    for way in (-1, 1):
        made.stick((way * (PASS_HALF - 0.45), LANE_LEVEL + 0.004, LANE_FROM), (way * (PASS_HALF - 0.45), LANE_LEVEL + 0.004, FLOOR_FROM), 0.02, 0.004, silver(rng), OUTER, 0.4)
    edge = landing_line()
    paving(made, [(-8.0, FLOOR_FROM), (DECK_EAST, FLOOR_FROM), edge[1], edge[2], (-8.0, DECK_LINE)], lambda *_: None)
    paving(made, [(-8.0, FLOOR_FROM), (-8.0, DECK_LINE), edge[3], edge[4], edge[5]], lambda *_: None)
    crossing = [(-SPAN_HALF, span_from(-SPAN_HALF)), (SPAN_HALF, span_from(SPAN_HALF)), (SPAN_HALF, SPAN_TO), (-SPAN_HALF, SPAN_TO)]
    paving(made, crossing, lambda *_: None, on_span)
    swept(made, edge, COVE, pale(rng, 0.93, 0.02))
    span(made)
    for line in rail_lines():
        railing(made, line)
        swept(made, line, ((-0.06, 0.0), (0.06, 0.0), (0.06, -0.15), (-0.02, -0.21), (-0.02, -0.34)), pale(rng, 0.98, 0.01))
        swept(made, line, bar(-0.09, -0.065, 0.055, 0.068), silver(rng), OUTER, 0.4)
    lamp_x, lamp_y, lamp_z = LAMPS[1]
    made.round([((lamp_x, y, lamp_z - 0.75), r, [1.0] * 8) for y, r in ((0.4, 0.14), (0.62, 0.13), (0.7, 0.07), (2.4, 0.05), (2.7, 0.045))], pale(rng, 1.0, 0.01), BASE, 4.0, 8)
    made.curve([(lamp_x, y, lamp_z - z) for y, z in ((2.68, 0.75), (2.95, 0.72), (3.12, 0.55), (3.14, 0.3), (3.04, 0.1), (lamp_y, 0.0))], [0.045, 0.042, 0.038, 0.032, 0.026, 0.02], pale(rng, 1.0, 0.01), BASE, 4.0, 6)
    kerb = [(-3.55, 10.32), (-8.0, 10.32), *[(t, 10.32 - (t + 8.0) ** 2 / (2 * SHOULDER_BEND)) for t in (-11.0, -14.0, -16.0, DECK_WEST + 0.1)]]
    swept(made, kerb, KERB, pale(rng, 0.97, 0.01), caps=True)
    swept(made, [(DECK_EAST - 0.1, 10.32), (3.55, 10.32)], KERB, pale(rng, 0.97, 0.01), caps=True)
    return made


def gate_far(name):
    """The gate's stone from afar: fronts, passage, landing, bridge and rails as plain faces."""
    made = Fine(name)
    rng = made.rng
    stone = lambda light=0.96: pale(rng, light, 0.01)
    face = lambda points, out, tone: made.turned([made.vertex(p, out, tone, BASE, 1.0) for p in points], np.asarray(out, float))
    for plane, out, foot in ((FRONT_OUT, 1.0, 10.62), (FRONT_IN, -1.0, -8.75)):
        top = ground_at(plane)
        for x0, x1, y0 in ((-FRONT_HALF, -LEAF_WIDE, -0.3), (LEAF_WIDE, FRONT_HALF, -0.3), (-LEAF_WIDE, LEAF_WIDE, PASS_HIGH)):
            face([(x0, y0, plane), (x1, y0, plane), (x1, top, plane), (x0, top, plane)], (0.0, 0.0, out), stone())
        made.box((-FRONT_HALF, top - 0.2, min(plane, plane + 0.2 * out)), (FRONT_HALF, top, max(plane, plane + 0.2 * out)), stone(1.0), BASE, 1.0, 0.01)
        for way in (-1.0, 1.0):
            zs = [plane, *[q[0] for q in PROFILE if min(plane, foot) < q[0] < max(plane, foot)][::int(out)], foot]
            tops = [(z, ground_at(z) + 0.1) for z in zs]
            tone = stone(0.93)
            for strip in strips(tops, -0.7):
                face([(way * FRONT_HALF, y, z) for z, y in strip], (-way, 0.0, 0.0), tone)
            for (za, ya), (zb, yb) in pairwise(tops):
                face([(way * FRONT_HALF, ya, za), (way * (FRONT_HALF + 0.42), ya, za), (way * (FRONT_HALF + 0.42), yb, zb), (way * FRONT_HALF, yb, zb)], (0.0, 1.0, out * 0.5), stone(1.0))
    for way in (-1.0, 1.0):
        face([(way * PASS_HALF, y, z) for y, z in ((0.0, FRONT_IN), (0.0, FRONT_OUT), (PASS_HIGH, FRONT_OUT), (PASS_HIGH, FRONT_IN))], (-way, 0.0, 0.0), stone(0.8))
    face([(x, PASS_HIGH, z) for x, z in ((-PASS_HALF, FRONT_IN), (PASS_HALF, FRONT_IN), (PASS_HALF, FRONT_OUT), (-PASS_HALF, FRONT_OUT))], (0.0, -1.0, 0.0), stone(0.7))
    up = (0.0, 1.0, 0.0)
    face([(x, 0.0, z) for x, z in ((-FRONT_HALF, LANE_FROM), (FRONT_HALF, LANE_FROM), (FRONT_HALF, FLOOR_FROM), (-FRONT_HALF, FLOOR_FROM))], up, stone(0.85))
    edge = landing_line()
    face([(t, 0.0, d) for t, d in ((-8.0, FLOOR_FROM), (DECK_EAST, FLOOR_FROM), edge[1], edge[2], (-8.0, DECK_LINE))], up, stone())
    face([(t, 0.0, d) for t, d in ((-8.0, FLOOR_FROM), (-8.0, DECK_LINE), edge[3], edge[4], edge[5])], up, stone())
    deck = [on_span(e, s) for e, s in ((-SPAN_HALF, span_from(-SPAN_HALF)), (SPAN_HALF, span_from(SPAN_HALF)), (SPAN_HALF, SPAN_TO), (-SPAN_HALF, SPAN_TO))]
    face([(t, 0.0, d) for t, d in deck], up, stone())
    swept(made, edge, (COVE[0], COVE[3], COVE[6], COVE[8], COVE[10]), stone(0.93))
    span(made, True)
    for line in rail_lines():
        swept(made, line, bar(0.0, 0.15, -0.33, -0.01), stone())
        swept(made, line, bar(0.85, 0.98, -0.28, -0.06), stone(1.0))
    return made


def chain(name):
    """Two metres of the armourers' rail: a black iron post at its west end and a hanging silver chain."""
    made = Fine(name)
    rng = made.rng
    made.round([((-1.0, y, 0.0), r, [1.0] * 8) for y, r in ((-0.02, 0.1), (0.04, 0.09), (0.08, 0.038), (0.86, 0.034), (0.9, 0.06), (0.95, 0.055), (1.0, 0.0))], (1.0, 1.0, 1.0), BASE, 1.0, 8)
    for high, sag in ((0.84, 0.2), (0.5, 0.14)):
        spots = [np.array((-1.0 + 2.0 * t, high - sag * 4.0 * t * (1.0 - t), 0.0)) for t in np.linspace(0.0, 1.0, 21)]
        for i, (a, b) in enumerate(pairwise(spots)):
            grown = 0.012 * unit(b - a)
            made.stick(a - grown, b + grown, 0.026 if i % 2 else 0.008, 0.008 if i % 2 else 0.026, silver(rng), OUTER, 0.4)
    return made


def bridge(name):
    """A span of white stone, 16 m, its deck one rising curve and solid below; no pier, no opening."""
    made = Fine(name)
    rng = made.rng
    half, wide, count = CELL / 2, 2.5, 24
    top = lambda x: BRIDGE_RISE * math.cos(math.pi * x / CELL) ** 2
    low = lambda x: top(x) - 0.75 - 0.5 * (abs(x) / half) ** 2
    stone = lambda light=0.96: pale(rng, light, 0.03)
    for a, b in pairwise(np.linspace(-half, half, count + 1)):
        slope = unit(np.array((top(a) - top(b), b - a, 0.0)))
        cuts = np.linspace(-wide, wide, 5) + (0.0 if round(a * 3) % 2 else 0.4) * np.array((0, 1, 1, 1, 0))
        for za, zb in pairwise(cuts):
            tone = stone(0.95)
            made.turned([made.vertex(p, slope, tone, BASE, 1.0) for p in ((a + 0.012, top(a), za + 0.01), (b - 0.012, top(b), za + 0.01), (b - 0.012, top(b), zb - 0.01), (a + 0.012, top(a), zb - 0.01))], slope)
        made.turned([made.vertex(p, slope, (0.62, 0.62, 0.6), BASE, 1.0) for p in ((a, top(a) - 0.012, -wide), (b, top(b) - 0.012, -wide), (b, top(b) - 0.012, wide), (a, top(a) - 0.012, wide))], slope)
        made.turned([made.vertex(p, -slope, (0.8, 0.8, 0.79), BASE, 1.0) for p in ((a, low(a), -wide), (b, low(b), -wide), (b, low(b), wide), (a, low(a), wide))], -slope)
        for way in (-1, 1):
            out = np.array((0.0, 0.0, float(way)))
            made.turned([made.vertex(p, out, stone(0.94), BASE, 2.0) for p in ((a, top(a), way * wide), (b, top(b), way * wide), (b, low(b), way * wide), (a, low(a), way * wide))], out)
            made.stick((a, top(a) + 0.1, way * (wide - 0.12)), (b, top(b) + 0.1, way * (wide - 0.12)), 0.17, 0.14, stone(), BASE, 3.0)
            made.stick((a, top(a) + 0.92, way * (wide - 0.12)), (b, top(b) + 0.92, way * (wide - 0.12)), 0.11, 0.055, stone(1.0), BASE, 3.0)
            for level in (0.985, -0.22):
                made.stick((a, top(a) + level, way * (wide - 0.12 if level > 0 else wide + 0.008)), (b, top(b) + level, way * (wide - 0.12 if level > 0 else wide + 0.008)), 0.014, 0.009, silver(rng), OUTER, 0.4)
    for i in range(count * 2 + 1):
        x = -half + 0.1 + (CELL - 0.2) * i / (count * 2)
        for way in (-1, 1):
            z = way * (wide - 0.12)
            if i % 8 == 0:
                made.round([((x, top(x) + y, z), r, [1.0] * 8) for y, r in ((0.1, 0.15), (0.8, 0.12), (0.98, 0.17), (1.08, 0.17), (1.12, 0.06), (1.22, 0.1), (1.34, 0.0))], stone(1.0), BASE, 4.0, 8)
            else:
                lean = 0.16 * (1 if i % 2 else -1)
                made.curve([(x - lean, top(x) + 0.12, z), (x + 0.4 * lean, top(x) + 0.5, z), (x + lean, top(x) + 0.9, z)], [0.03, 0.024, 0.03], silver(rng), OUTER, 0.4, 4)
    return made


def bowl(made, y, r, deep, tone, sides=24, slot=BASE):
    skin = ((-deep, 0.22), (-deep * 0.8, r * 0.45), (-deep * 0.3, r * 0.85), (0.0, r), (0.05, r), (0.05, r * 0.92), (0.01, r * 0.9), (-deep * 0.25, r * 0.78), (-deep * 0.68, r * 0.4), (-deep * 0.82, 0.0))
    made.round([((0.0, y + dy, 0.0), k, [1.0] * sides) for dy, k in skin], tone, slot, 1.0, sides)


def fountain(name):
    made = Fine(name)
    rng = made.rng
    white = pale(rng, 0.99, 0.01)
    made.round([((0.0, y, 0.0), r, [1.0] * 32) for y, r in ((-0.1, 3.5), (0.12, 3.5), (0.14, 3.3), (0.5, 3.24), (0.56, 3.36), (0.64, 3.34), (0.64, 2.92), (0.5, 2.9), (0.2, 2.82), (0.14, 2.6), (0.14, 0.0))], white, BASE, 1.0, 32)
    made.round([((0.0, y, 0.0), r, [1.0] * 32) for y, r in ((0.655, 3.2), (0.662, 3.14), (0.655, 3.08))], silver(rng), OUTER, 0.4, 32)
    made.round([((0.0, y, 0.0), r, [1.0] * 14) for y, r in ((0.1, 0.62), (0.4, 0.4), (1.0, 0.24), (1.5, 0.3), (2.3, 0.17), (2.7, 0.2), (3.3, 0.08))], white, BASE, 1.0, 14)
    bowl(made, 1.72, 1.45, 0.42, white)
    bowl(made, 2.86, 0.8, 0.3, white)
    made.round([((0.0, y, 0.0), r, [1.0] * 10) for y, r in ((3.25, 0.06), (3.35, 0.16), (3.55, 0.12), (3.8, 0.0))], silver(rng), OUTER, 0.4, 10)
    for i in range(8):
        turn = math.tau * i / 8
        leaf = [np.array((r * math.cos(turn + d), y, r * math.sin(turn + d))) for r, y, d in ((0.3, 1.5, 0.0), (0.34, 1.05, 0.22), (0.5, 0.45, 0.0), (0.34, 1.05, -0.22))]
        out = np.array((math.cos(turn), 0.2, math.sin(turn)))
        made.turned([made.vertex(p, out, silver(rng), OUTER, 0.4) for p in leaf], out)
    return made


LIFT = 0.18


def basin(name):
    """The mirror: a wide shallow silver basin that the branches of a white marble tree hold up, on two round steps."""
    made = Fine(name)
    rng = made.rng
    white = pale(rng, 0.99, 0.01)
    around = 40
    steps = ((-0.05, 1.3), (0.06, 1.3), (0.085, 1.285), (0.1, 1.25), (0.1, 0.98), (0.17, 0.98), (0.195, 0.965), (0.21, 0.93), (0.21, 0.3))
    made.round([((0.0, y, 0.0), r, [1.0] * around) for y, r in steps], white, BASE, 1.0, around)
    for y, r in ((0.101, 1.13), (0.211, 0.84)):
        made.round([((0.0, y + lift, 0.0), r + d, [1.0] * around) for lift, d in ((0.0, 0.018), (0.004, 0.0), (0.0, -0.018))], silver(rng), OUTER, 0.4, around)
    lobes, sides, limbs = 7, 42, 7
    trunk = []
    for y, r, deep in ((0.2, 0.46, 0.34), (0.24, 0.35, 0.3), (0.3, 0.255, 0.22), (0.4, 0.19, 0.16), (0.52, 0.165, 0.14), (0.64, 0.175, 0.15), (0.74, 0.215, 0.2), (0.81, 0.27, 0.22)):
        twist = (y - 0.2) * 2.6
        trunk.append(((0.0, y, 0.0), r, [1.0 + deep * math.cos(lobes * (math.tau * k / sides - twist)) for k in range(sides)]))
    made.round(trunk, white, BASE, 2.0, sides)
    for i in range(limbs):
        turn = math.tau * i / limbs + 0.35

        def at(r, y, d, turn=turn):
            return np.array((r * math.cos(turn + d), y, -r * math.sin(turn + d)))
        made.curve([at(0.1, 0.5, 0.0), at(0.19, 0.66, 0.08), at(0.36, 0.765, 0.17), at(0.58, 0.815, 0.25), at(0.8, 0.885, 0.31), at(0.95, 0.99, 0.35)], [0.075, 0.066, 0.052, 0.04, 0.03, 0.012], white, BASE, 2.0, 8)
        for way, r0, d0 in ((1.0, 0.4, 0.18), (-1.0, 0.5, 0.22)):
            made.curve([at(r0, 0.772, d0), at(0.62, 0.815, d0 + way * 0.17), at(0.82, 0.89, d0 + way * 0.3), at(0.93, 0.965, d0 + way * 0.36)], [0.034, 0.028, 0.02, 0.008], white, BASE, 2.0, 6)
    skin = ((0.77, 0.2), (0.785, 0.42), (0.825, 0.66), (0.885, 0.84), (0.95, 0.94), (0.985, 0.965), (1.0, 0.99), (1.018, 1.0), (1.036, 0.99), (1.042, 0.965), (1.034, 0.93), (1.01, 0.905), (0.95, 0.84), (0.89, 0.66), (0.855, 0.4), (0.845, 0.0))
    made.round([((0.0, y, 0.0), r, [1.0] * around) for y, r in skin], (0.98, 0.99, 1.0), OUTER, 0.4, around)
    made.rows = [(*row[:1], row[1] + LIFT * min(1.0, max(0.0, (row[1] - 0.24) / 0.5)), *row[2:]) for row in made.rows]
    return made


def bench(name):
    made = Fine(name)
    rng = made.rng
    white = pale(rng, 0.99, 0.01)
    made.beam((-0.95, 0.46, 0.0), (0.95, 0.46, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.24, 0.045, white, BASE, 1.0, 3, 0.02, 0.002)
    for x in (-0.7, 0.7):
        made.beam((x, -0.05, 0.0), (x, 0.42, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), 0.08, 0.19, white, BASE, 2.0, 2, 0.02, 0.002)
    made.stick((-0.93, 0.46, 0.243), (0.93, 0.46, 0.243), 0.012, 0.004, silver(rng), OUTER, 0.4)
    return made


def shingles(made, rings, tone, slot, sides, course=0.34):
    """A roof of overlapping shingle courses: `rings` are (y, reach x, reach z) from the eave up."""
    rng = made.rng
    for (ya, xa, za), (yb, xb, zb) in pairwise(rings):
        steps = max(1, round(math.hypot(yb - ya, max(xa - xb, za - zb)) / course))
        for i in range(steps):
            s, t = i / steps, (i + 1) / steps
            low, high = [(ya + (yb - ya) * k, xa + (xb - xa) * k, za + (zb - za) * k) for k in (s, t)]
            for k in range(sides):
                a, b = math.tau * k / sides, math.tau * (k + 1) / sides
                quad = [np.array((x * math.cos(u), y + lift, z * math.sin(u))) for (y, x, z), u, lift in ((low, a, 0.07), (low, b, 0.07), (high, b, 0.0), (high, a, 0.0))]
                out = unit(np.cross(quad[1] - quad[0], quad[3] - quad[0]))
                out = out if out[1] > 0 else -out
                lit = tone * rng.uniform(0.86, 1.06)
                made.turned([made.vertex(p, out, np.minimum(lit, 1.0), slot, 1.0) for p in quad], out)
                made.turned([made.vertex(p, (math.cos(a), -0.2, math.sin(a)), lit * 0.6, slot, 1.0) for p in (quad[0], quad[1], quad[1] - (0, 0.07, 0), quad[0] - (0, 0.07, 0))], np.array((math.cos((a + b) / 2), 0.0, math.sin((a + b) / 2))))


def ceiling(made, rings, sides, rafters):
    """The inner face of a roof of `shingles`: boards round the slope under the shingles, and `rafters` that carry them."""
    rng = made.rng
    spot = lambda ring, k, low, count: np.array((max(0.05, ring[1] - 0.05) * math.cos(math.tau * k / count), ring[0] - low, max(0.05, ring[2] - 0.05) * math.sin(math.tau * k / count)))
    for low, high in pairwise(rings):
        for k in range(sides):
            quad = [spot(low, k, 0.09, sides), spot(low, k + 1, 0.09, sides), spot(high, k + 1, 0.09, sides), spot(high, k, 0.09, sides)]
            out = -unit(np.cross(quad[1] - quad[0], quad[3] - quad[0]))
            out = out if out[1] < 0 else -out
            made.turned([made.vertex(p, out, pale(rng, 0.84, 0.05), TURNED, 1.0 + k % 5) for p in quad], out)
        for k in range(rafters):
            foot = 0.08 if low is rings[0] else 0.0
            made.stick(spot(low, k, 0.16, rafters) * (1.0 - foot) + spot(high, k, 0.16, rafters) * foot, spot(high, k, 0.16, rafters), 0.055, 0.08, pale(rng, 0.94, 0.02), BASE, 3.0)
    for (xa, za), (xb, zb) in pairwise([(rings[0][1] * math.cos(math.tau * k / sides), rings[0][2] * math.sin(math.tau * k / sides)) for k in range(sides + 1)]):
        y = rings[0][0]
        made.turned([made.vertex(p, (0.0, -1.0, 0.0), pale(rng, 0.8, 0.03), TURNED, 2.0) for p in ((xa, y, za), (xb, y, zb), (xb * 0.985, y - 0.09, zb * 0.985), (xa * 0.985, y - 0.09, za * 0.985))], np.array((0.0, -1.0, 0.0)))


DOME = ((0.0, 1.0), (0.3, 0.86), (0.56, 0.66), (0.78, 0.42), (0.92, 0.2), (1.0, 0.0))


def hall(name):
    """A light round house of carved pale posts: the hall under gold, the pavilion with its windows open to the lawn, the forge without walls."""
    made = Fine(name)
    rng = made.rng
    kind = name.split("-")[1]
    across, along, posts, high = {"celeborn": (7.0, 6.2, 16, 3.5), "pavilion": (6.0, 6.0, 8, 3.0), "forge": (4.4, 4.4, 4, 2.9)}[kind]
    spot = lambda k, r=1.0, first=0.0: np.array((across * r * math.cos(math.tau * (k + first) / posts), 0.0, along * r * math.sin(math.tau * (k + first) / posts)))
    first = 0.5
    door = {"celeborn": (3, 4), "pavilion": (1, 3, 5), "forge": tuple(range(4))}[kind]
    for k in range(posts):
        a, b = spot(k, 1.0, first), spot(k + 1, 1.0, first)
        made.round([((a[0], y, a[2]), r, [1.0] * 8) for y, r in ((-0.05, 0.24), (0.2, 0.2), (0.34, 0.13), (high - 0.5, 0.11), (high - 0.2, 0.2), (high, 0.22))], pale(rng, 1.0, 0.02), BASE, 1.0, 8)
        made.round([((a[0], y, a[2]), 0.145, [1.0] * 8) for y in (0.36, 0.43)], silver(rng), OUTER, 0.4, 8, capped=True)
        made.beam(a + (0, high + 0.12, 0), b + (0, high + 0.12, 0), unit(np.cross(b - a, (0, 1, 0))), (0.0, 1.0, 0.0), 0.14, 0.15, pale(rng, 0.98, 0.02), TURNED, 1.0, 2, 0.03, 0.003)
        out = unit((a + b) / 2)
        made.stick(a + out * 0.15 + (0, high + 0.12, 0), b + out * 0.15 + (0, high + 0.12, 0), 0.006, 0.03, silver(rng), OUTER, 0.4)
        if k in door:
            continue
        for side, light in ((1.0, 1.0), (-1.0, 0.9)):
            made.turned([made.vertex(p + out * side * 0.04, out * side, pale(rng, 0.9 * light, 0.03), TURNED, 1.0) for p in (a, b, b + (0, 0.95, 0), a + (0, 0.95, 0))], out * side)
        made.stick(a + (0, 0.98, 0), b + (0, 0.98, 0), 0.08, 0.04, pale(rng, 1.0, 0.02), TURNED, 2.0)
        panes = 4
        for i in range(panes + 1):
            p = a + (b - a) * i / panes
            made.stick(p + (0, 1.0, 0), p + (0, high, 0), 0.03, 0.03, pale(rng, 1.0, 0.02), BASE, 3.0, (1.0, 0.0, 0.0))
        glass = ((0.62, 0.75, 0.5), (0.45, 0.6, 0.72), (0.85, 0.7, 0.36)) if kind == "pavilion" else ((0.34, 0.5, 0.33), (0.72, 0.78, 0.8), (0.42, 0.56, 0.36))
        for i in range(panes):
            for j in range(3):
                p, q = a + (b - a) * i / panes, a + (b - a) * (i + 1) / panes
                y0, y1 = (1.0 + (high - 1.0) * n / 3 for n in (j, j + 1))
                tone = glass[(i + j + k) % 3]
                for side in (1.0, -1.0):
                    made.turned([made.vertex(v + out * side * 0.012, out * side, tone, OUTER, 0.4) for v in (p + (0, y0, 0), q + (0, y0, 0), q + (0, y1, 0), p + (0, y1, 0))], out * side)
                made.stick(p + (0, y1, 0), q + (0, y1, 0), 0.02, 0.018, pale(rng, 1.0, 0.02), BASE, 3.0)
    gold = {"celeborn": np.array((1.0, 0.8, 0.36)), "pavilion": np.array((0.86, 0.84, 0.78)), "forge": np.array((0.82, 0.8, 0.75))}[kind]
    eave, peak = high + 0.2, high + {"celeborn": 4.4, "pavilion": 3.6, "forge": 2.2}[kind]
    grown = 0.75
    rings = [(eave - 0.12 + rise * (peak - eave + 0.12), max(0.12, (across + grown) * share), max(0.12, (along + grown) * share)) for rise, share in DOME]
    shingles(made, rings, gold, BASE, max(posts, 8) * 2)
    ceiling(made, rings, max(posts, 8) * 2, max(posts, 8))
    made.round([((0.0, y, 0.0), r, [1.0] * 10) for y, r in ((peak - 0.15, 0.2), (peak + 0.05, 0.24), (peak + 0.4, 0.08), (peak + 0.7, 0.16), (peak + 1.5, 0.0))], silver(rng), OUTER, 0.4, 10)
    return made


def tower(name):
    """The small round tower over the gate: pale staves, narrow open windows at the height of the waist, a low cone."""
    made = Fine(name)
    rng = made.rng
    sides, reach, high = 32, 4.6, 3.4
    for k in range(sides):
        a, b = math.tau * k / sides, math.tau * (k + 1) / sides
        open_ = k % 4 == 1
        door = k in (7, 8, 9)
        for low, top in (((0.0, 0.95), (2.4, high)) if open_ and not door else (() if door else ((0.0, high),))):
            for r, way in ((reach, 1.0), (reach - 0.16, -1.0)):
                quad = [np.array((r * math.cos(u), y, r * math.sin(u))) for u, y in ((a, low), (b, low), (b, top), (a, top))]
                out = np.array((math.cos((a + b) / 2), 0.0, math.sin((a + b) / 2))) * way
                made.turned([made.vertex(p, out, pale(rng, 0.96, 0.03), TURNED, 1.0) for p in quad], out)
        for y in (0.06, 0.95, 2.4, high):
            if not door or y > 3.0:
                p, q = (np.array((reach * math.cos(u), y, reach * math.sin(u))) for u in (a, b))
                made.stick(p, q, 0.13, 0.06, pale(rng, 1.0, 0.01), BASE, 2.0)
                made.stick(p * (1.03, 1, 1.03), q * (1.03, 1, 1.03), 0.005, 0.014, silver(rng), OUTER, 0.4)
    rings = [(high + 0.02 + 2.6 * rise, max(0.1, (reach + 0.45) * share), max(0.1, (reach + 0.45) * share)) for rise, share in DOME]
    shingles(made, rings, np.array((0.88, 0.89, 0.9)), OUTER, 24)
    ceiling(made, rings, 24, 12)
    made.round([((0.0, y, 0.0), r, [1.0] * 8) for y, r in ((high + 2.5, 0.16), (high + 2.8, 0.2), (high + 3.9, 0.0))], silver(rng), OUTER, 0.4, 8)
    return made


def screen(name):
    """A carved screen of 5 m: closed with narrow slits for the archers' platforms, open work for the library under the boughs."""
    made = Fine(name)
    rng = made.rng
    archers = name.endswith("slits")
    high, half = (1.75, 2.5) if archers else (2.7, 2.5)
    for x in np.linspace(-half, half, 5):
        made.round([((x, y, 0.0), r, [1.0] * 8) for y, r in ((-0.03, 0.1), (0.12, 0.085), (high, 0.07), (high + 0.08, 0.12), (high + 0.3, 0.0))], pale(rng, 1.0, 0.02), BASE, 1.0, 8)
    for y in (0.1, 0.72, high):
        made.stick((-half, y, 0.0), (half, y, 0.0), 0.05, 0.05, pale(rng, 1.0, 0.02), TURNED, 1.0)
        made.stick((-half, y, 0.053), (half, y, 0.053), 0.012, 0.004, silver(rng), OUTER, 0.4)
    if archers:
        for i in range(20):
            x = -half + (i + 0.5) * 2 * half / 20
            top = high - 0.02 if i % 5 != 2 else 0.72
            made.beam((x, 0.1, 0.0), (x, top, 0.0), (0.0, 0.0, 1.0), (1.0, 0.0, 0.0), 0.022, half / 20 - 0.004, pale(rng, 0.92, 0.05), TURNED, rng.uniform(0, 9), 1, 0.006, 0.0)
        return made
    for i in range(20):
        x = -half + (i + 0.5) * 2 * half / 20
        made.beam((x, 0.1, 0.0), (x, 0.7, 0.0), (0.0, 0.0, 1.0), (1.0, 0.0, 0.0), 0.02, half / 20 - 0.004, pale(rng, 0.93, 0.04), TURNED, rng.uniform(0, 9), 1, 0.006, 0.0)
        for turn in (-1, 1):
            made.curve([(x + turn * (0.28 * math.sin(math.pi * t) - 0.02), 0.74 + (high - 0.76) * t, 0.01 * turn) for t in np.linspace(0.0, 1.0, 7)], [0.016] * 7, pale(rng, 1.0, 0.02), BASE, 3.0, 4)
    return made


def wrapped(points, normals, faces, metres=2.6):
    """The wood of a tree with the bark picture laid round it in metres."""
    corners = points[faces]
    turn = np.arctan2(corners[:, :, 2], corners[:, :, 0])
    turn[:, 1:] += math.tau * np.round((turn[:, :1] - turn[:, 1:]) / math.tau)
    reach = np.clip(np.hypot(corners[:, :, 0], corners[:, :, 2]).mean(1), 0.5, 2.0)
    count = np.maximum(1.0, np.round(math.tau * reach / metres))[:, None]
    coords = np.stack([turn / math.tau * count, corners[:, :, 1] / (2.0 * metres)], axis=2).reshape(-1, 2)
    rows = np.concatenate([corners.reshape(-1, 3), normals[faces].reshape(-1, 3), np.ones((len(coords), 4)), coords], axis=1)
    kept, order = np.unique(np.round(rows, 4), axis=0, return_inverse=True)
    return kept.astype(np.float32), order.reshape(-1, 3).astype(np.uint32)


def whole_tree(level):
    """The mallorn of the game's woods in the city's bark and leaves, at the size and in the forms of the installed one."""
    if level:
        points, normals, _, faces, wood = far_tree(level)
    else:
        points, normals, _, faces, owner, stem = tree()
        points, wood = points / TREE_SCALE, owner == stem
    shift = np.array((TREE_AXIS[0], 0.0, TREE_AXIS[1]))
    bark, leaves = wrapped(points, normals, faces[wood]), mass(points[faces[~wood]])
    return [(rows + np.array((*shift, *([0.0] * 9)), np.float32), order, picture, finish) for (rows, order), picture, finish in ((bark, BARK_PICTURE, "mallorn_bark"), (leaves, MASS_PICTURE, LEAVES))]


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


STONE = "lorien_stone"
RAMPARTS = ("rampart-a", "rampart-b", "rampart-c", "rampart-d")
def rampart_gate(name):
    return rampart(name, passage=True)


PARTS = {"flet-deck": (deck, FLET), "flet-arms": (arms, BARK), "flet-rail": (rail, FLET), "flet-rail-post": (rail_post, FLET), "flet-chain": (chain, "lorien_chain"), "flet-step": (step, FLET),
         "flet-lamp": (lamp, FLET), "flet-crystal": (crystal, "lorien_crystal"), "flet-chime": (chime, FLET), "flet-chime-post": (chime_post, FLET), "flet-drape": (drape, FLET), "flet-tarp-shelter": (tarp_shelter, FLET), "flet-tarp-wall-north": (tarp_wall_north, FLET), "flet-tarp-wall-east": (tarp_wall_east, FLET), "flet-tarp-post": (tarp_post, FLET), "flet-boughs": (boughs, BARK), "deck-far": (deck_whole, "lorien_far"),
         "mallorn-bole": (bole, BARK), "bole-far": (bole_whole, "lorien_far"), "bole-far-stair": (bole_whole, "lorien_far"), "mallorn-grove-trunk": (grove_trunk, BARK), "mallorn-wood-trunk": (wood_trunk, BARK),
         **{name: (rampart_gate if name.endswith(GATE_PIECE) else rampart, TURF) for name in RAMPARTS}, **{name.replace("-", "-blades-"): (blades, BLADES) for name in RAMPARTS}, **{name + "-far": (far_rampart, TURF) for name in RAMPARTS},
         "gate-frame": (gate, FLET), "gate-landing": (landing, STONE), "stone-bridge": (bridge, STONE), "gate-leaf": (leaf, FLET), "gate-far": (gate_far, STONE), "stone-fountain": (fountain, STONE), "stone-basin": (basin, STONE), "stone-bench": (bench, STONE),
         "hall-celeborn": (hall, FLET), "hall-pavilion": (hall, FLET), "hall-forge": (hall, FLET), "tower": (tower, FLET), "screen-slits": (screen, FLET), "screen-open": (screen, FLET),
         **{"lawn-" + kind: (lawn, BLADES) for kind in ("grass", "elanor", "niphredil")}}


def pictured(name, surfaces, pictures=""):
    """One GLB of a mesh whose surfaces [(rows, order, picture, finish)] each wear a picture beside the file, or of the folder `pictures` inside it; leaves are a two-sided cut-out."""
    doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": []}], "materials": [], "images": [], "textures": [], "accessors": [], "bufferViews": []}
    data = b""
    for i, (rows, order, picture, finish) in enumerate(surfaces):
        held = {}
        for said, values, kind, shape, more in (("POSITION", rows[:, 0:3].astype("<f4"), 5126, "VEC3", {"min": rows[:, 0:3].min(0).tolist(), "max": rows[:, 0:3].max(0).tolist()}), ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}),
                                                ("COLOR_0", np.round(np.clip(rows[:, 6:10], 0.0, 1.0) * 255).astype("u1"), 5121, "VEC4", {"normalized": True}), ("TEXCOORD_0", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {}),
                                                ("", order.astype("<u4").reshape(-1), 5125, "SCALAR", {})):
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962 if said else 34963})
            doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": kind, "count": len(values), "type": shape, **more})
            data += values.tobytes()
            held[said] = len(doc["accessors"]) - 1
        doc["meshes"][0]["primitives"].append({"indices": held.pop(""), "attributes": held, "material": i})
        if pictures:
            shot = (Path(pictures) / picture).read_bytes()
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(shot)})
            data += shot + b"\0" * (-len(shot) % 4)
            doc["images"].append({"name": re.split("[-_]", Path(picture).stem)[-1], "mimeType": "image/png", "bufferView": len(doc["bufferViews"]) - 1})
        else:
            doc["images"].append({"name": Path(picture).stem, "uri": picture})
        doc["textures"].append({"source": i})
        look = {"name": finish, "pbrMetallicRoughness": {"baseColorTexture": {"index": i}, "metallicFactor": 0.0, "roughnessFactor": 0.8}}
        doc["materials"].append(look | ({"doubleSided": True, "alphaMode": "MASK", "alphaCutoff": 0.45} if finish == LEAVES else {}))
    doc["buffers"] = [{"byteLength": len(data)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    return struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(data)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data


def woods_tree(folder):
    """The mallorn of the game's woods with its two distance levels, as the game takes a plant's levels (tools/plant_levels.py)."""
    for level, data in enumerate(plant_levels.pack([pictured("mallorn-tree", whole_tree(level), folder) for level in range(3)])):
        (Path(folder) / ("mallorn-tree%s.glb" % ("_LOD%d" % level if level else ""))).write_bytes(data)
    for name, data in plant_levels.Model((Path(folder) / "mallorn-tree.glb").read_bytes()).picture_files().items():
        (Path(folder) / ("mallorn-tree_" + name)).write_bytes(data)


def main():
    parser = argparse.ArgumentParser(description="Models the flet, stair, bole and rampart parts of Caras Galadhon (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    parser.add_argument("--only", nargs="*", default=[], help="these parts of PARTS and no tree")
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        if args.only and name not in args.only:
            continue
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, finish, rows, order))
        print("lorien_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))
    if args.only:
        return
    shown = {name: [(rows, order, picture, LEAVES)] for name, (rows, order, picture) in leafy_parts().items()}
    shown["mallorn-light"] = whole_tree(1)
    for name, surfaces in shown.items():
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(pictured(name, surfaces))
        spots = np.concatenate([rows[:, :3] for rows, *_ in surfaces])
        print("lorien_parts: %s %d triangles %s %s" % (name, sum(len(order) for _, order, *_ in surfaces), np.round(spots.min(0), 2).tolist(), np.round(spots.max(0), 2).tolist()))
    woods_tree(args.out)


if __name__ == "__main__":
    main()
