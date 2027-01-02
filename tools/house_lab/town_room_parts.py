from __future__ import annotations

import argparse
import json
import math
from collections.abc import Callable
from itertools import combinations, pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import bree_stone_parts as bree
from tools.house_lab.beorn_paint import painted_levels
from tools.house_lab.log_parts import Shape, unit
from tools.house_lab.town_finish_parts import RED, WOOL
from tools.plant_levels import Model

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets" / "house_parts" / "town_finish"
HALF_ROOT = math.sqrt(0.5)
WHITE, JOINT = (0.8, 0.79, 0.75), (0.42, 0.41, 0.39)
BLACK, SILVER = (0.035, 0.035, 0.04), (0.5, 0.54, 0.6)
OAK, ROPE, BLANKET = (0.17, 0.095, 0.05), (0.42, 0.33, 0.19), (0.44, 0.37, 0.26)
CURVE, CUT = 1.3, 5.0
COURSES, BLOCKS, ARC_STEPS = 7, 3, 4
PATTERN_WIDE, PATTERN_HIGH, REPEAT, LAYER = 14.0, 1.5, 1.4, 0.003
FRAME_LONG, FRAME_WIDE, FRAME_HIGH = 3.3, 2.1, 1.75
SHED_WIDE, SHED_HIGH_BACK, SHED_FRONT, SHED_EAVE = 6.0, 4.15, 3.25, 0.25
SHED_REAR, SHED_FACE = -2.85, 1.35
SHED_DOOR, SHED_LINTEL, SHED_FOOT = 2.8, 2.4, 0.4
WEATHERED, STONE, IRON, SHINGLE = (0.2, 0.15, 0.1), (0.3, 0.29, 0.27), (0.03, 0.03, 0.035), (0.13, 0.11, 0.09)
HOLES_WIDE, HOLES_HIGH, HOLES_DEEP, COLUMNS, SHELVES, HOLES_BOARD = 2.0, 3.85, 0.32, 8, 13, 0.024
PAPERS = ((0.62, 0.57, 0.45), (0.52, 0.45, 0.32), (0.68, 0.64, 0.54), (0.38, 0.29, 0.19))
KNIVES_WIDE, KNIVES_HIGH, KNIVES_ROW = 3.2, 1.5, 9
BLADE, EDGE, GRIPS = (0.42, 0.44, 0.47), (0.62, 0.64, 0.67), ((0.12, 0.07, 0.04), (0.2, 0.17, 0.13), (0.05, 0.045, 0.045))
PIPE_OUT, PIPE_HIGH, PIPE_BORE, PIPE_WALL = 0.42, 1.25, 0.1, 0.035
LEAD, SEWAGE, STAIN = (0.13, 0.13, 0.125), (0.15, 0.12, 0.055), (0.2, 0.19, 0.14)
LEAF_WIDE, LEAF_HIGH, LEAF_DEEP = 1.1, 2.6, 0.12
BURNISHED, SHEEN, GREEN_PAINT, BLACK_PAINT = (0.05, 0.05, 0.058), (0.13, 0.13, 0.15), (0.07, 0.14, 0.075), (0.04, 0.038, 0.036)
STONE_LEAF_WIDE, STONE_LEAF_HIGH = 0.53, 2.55
RED_LEAF_WIDE, RED_LEAF_HIGH, RED_PLASTER = 0.98, 2.66, (0.27, 0.042, 0.034)
PANE_WIDE, PANE_HIGH = 1.6, 1.5
DAYLIGHT = ((0.62, 0.7, 0.74), (0.55, 0.63, 0.66), (0.68, 0.73, 0.72))
DOCK_LONG, DOCK_WIDE, DOCK_HIGH, DOCK_POST = 4.2, 1.5, 0.4, 1.15
CANOE_LONG, CANOE_WIDE, CANOE_HIGH, TEAK = 1.83, 0.6, 0.35, (0.27, 0.15, 0.065)
CLOTH_WIDE, CLOTH_HIGH, FOLDS = 2.4, 2.8, 16
NIGHT, BORDER, BONE, BLOOD, STEEL, EARTH = (0.075, 0.07, 0.085), (0.2, 0.13, 0.05), (0.46, 0.41, 0.31), (0.24, 0.03, 0.025), (0.27, 0.28, 0.29), (0.13, 0.095, 0.06)
FADED = (0.23, 0.2, 0.15)
DEEP_BLUE, PALE_BLUE = (0.035, 0.06, 0.17), (0.2, 0.26, 0.38)
STREAKS_WIDE, STREAKS_HIGH, DRIED = 2.6, 2.2, ((0.06, 0.018, 0.014), (0.045, 0.014, 0.012), (0.085, 0.022, 0.017))
SPOT, PATCH_SEEN = 0.07, 0.42
ROOM_TINT, ROOM_KEPT, LUMA = np.array((0xAF, 0xAB, 0x98)) / 255.0, 0.2, np.array((0.2126, 0.7152, 0.0722))
SOAK_DEEP, SOAKED, WEPT, FLECKS, CRACKED, MOULDED = 0.5, 0.56, 0.62, 55, (0.17, 0.15, 0.125), (0.27, 0.29, 0.21)
MOULD_DARK, MOULD_GREEN, MOULD_FLECKS = 0.74, 0.4, 90
WEEP_GLOSS = 0.8
RUSTY = ((0.2, 0.1, 0.05), (0.15, 0.085, 0.05), (0.24, 0.13, 0.06), (0.17, 0.15, 0.13))
ARMOUR_WIDE, ARMOUR_HIGH, MAIL, FIELDS = 4.4, 2.2, (0.2, 0.21, 0.22), ((0.23, 0.045, 0.035), (0.05, 0.09, 0.18), (0.08, 0.15, 0.08))
BACK_WIDE, BACK_HIGH = 1.5, 2.35
SHALLOW, DEEPER, SHORE, FLOOD, GLOSS = 0.07, 0.15, 0.7, 8.0, 0.2
MURK = ((0.075, 0.056, 0.026), (0.06, 0.045, 0.023), (0.092, 0.07, 0.032))
LANDING_WIDE, LANDING_HIGH = 3.4, 0.11
BOARD, INK = (0.55, 0.49, 0.36), (0.09, 0.06, 0.05)


class Maker:
    def __init__(self, name: str) -> None:
        self.shape = Shape(name)
        self.rng = self.shape.rng

    def patch(self, points, out, tone) -> None:
        self.shape.flat([tuple(p) for p in points], unit(out), tone, 1.0, [(0.0, 0.0)] * len(points))

    def smooth(self, points, outs, tones) -> None:
        ids = [self.shape.vertex(p, n, t, 1.0, (0.0, 0.0)) for p, n, t in zip(points, outs, tones, strict=True)]
        self.shape.face(ids, sum(np.asarray(n, float) for n in outs))

    def beam(self, a, b, wide, tone, sides=6) -> None:
        a, b = np.asarray(a, float), np.asarray(b, float)
        along = unit(b - a)
        side = unit(np.cross(along, (0.0, 1.0, 0.0) if abs(along[1]) < 0.9 else (1.0, 0.0, 0.0)))
        lift = np.cross(side, along)
        ways = [side * math.cos(math.tau * k / sides) + lift * math.sin(math.tau * k / sides) for k in range(sides)]
        shade = tuple(c * self.rng.uniform(0.88, 1.08) for c in tone)
        for p, q in zip(ways, ways[1:] + ways[:1], strict=True):
            self.smooth([a + p * wide, a + q * wide, b + q * wide, b + p * wide], [p, q, q, p], [shade] * 4)
        for end, way in ((a, -along), (b, along)):
            self.patch([end + w * wide for w in ways], way, shade)

    def shaded(self, tone, spread):
        by = self.rng.uniform(1.0 - spread, 1.0 + spread)
        return tuple(c * by for c in tone)

    def block(self, low, high, tone, spread=0.1) -> None:
        shade = self.shaded(tone, spread)
        ends = (np.asarray(low, float), np.asarray(high, float))
        for axis in range(3):
            across, up = (axis + 1) % 3, (axis + 2) % 3
            for end in (0, 1):
                ring = np.empty((4, 3))
                ring[:, axis] = ends[end][axis]
                ring[:, across] = [ends[k][across] for k in (0, 1, 1, 0)]
                ring[:, up] = [ends[k][up] for k in (0, 0, 1, 1)]
                self.patch(ring, np.eye(3)[axis] * (1 if end else -1), shade)


def marble_curve(name: str) -> Maker:
    made, rng = Maker(name), Maker(name).rng
    heart = np.array((0.0, CURVE * (math.sqrt(2.0) - HALF_ROOT / 2)))

    def spot(turn, proud, y):
        return np.array((heart[0] + (CURVE - proud) * math.cos(turn), y, heart[1] + (CURVE - proud) * math.sin(turn)))

    def inward(turn):
        return np.array((-math.cos(turn), 0.0, -math.sin(turn)))

    def band(a, b, y0, y1, proud, tone, steps) -> None:
        for t, u in pairwise(np.linspace(a, b, steps + 1)):
            made.smooth([spot(t, proud, y0), spot(u, proud, y0), spot(u, proud, y1), spot(t, proud, y1)], [inward(t), inward(u), inward(u), inward(t)], [tone] * 4)
            for y, way in ((y0, -1.0), (y1, 1.0)):
                made.patch([spot(t, 0.0, y), spot(u, 0.0, y), spot(u, proud, y), spot(t, proud, y)], (0.0, way, 0.0), tone)

    west, east = -0.75 * math.pi, -0.25 * math.pi
    steps = BLOCKS * ARC_STEPS
    for t, u in pairwise(np.linspace(west, east, steps + 1)):
        made.smooth([spot(t, 0.0, 0.0), spot(u, 0.0, 0.0), spot(u, 0.0, bree.HEAD), spot(t, 0.0, bree.HEAD)], [inward(t), inward(u), inward(u), inward(t)], [JOINT] * 4)
    foot, head = 0.12, bree.HEAD - 0.12
    tall, wide, gap = (head - foot) / COURSES, (east - west) / BLOCKS, 0.006
    for course in range(COURSES):
        y0, y1 = foot + tall * course + gap, foot + tall * (course + 1) - gap
        marks = [west, *(west + wide * (k + 0.5 * (course % 2)) for k in range(1 - course % 2, BLOCKS)), east]
        for a, b in pairwise(marks):
            a, b = a + (gap / CURVE if a > west else 0.0), b - (gap / CURVE if b < east else 0.0)
            shade = rng.uniform(0.94, 1.04)
            band(a, b, y0, y1, 0.012, tuple(c * shade for c in WHITE), max(1, round((b - a) / wide * ARC_STEPS)))
            for k in range(round(16 * (b - a) / wide)):
                t, y, size = rng.uniform(a + 0.02, b - 0.02), rng.uniform(y0 + 0.03, y1 - 0.03), rng.uniform(0.008, 0.018)
                lean = rng.uniform(0.0, math.tau)
                ring = [(t + size * math.cos(lean + c) / CURVE, y + size * rng.uniform(0.6, 1.3) * math.sin(lean + c)) for c in (0.0, 1.9, 4.1)]
                made.patch([spot(p, 0.016, v) for p, v in ring], inward(t), SILVER if k % 3 == 0 else BLACK)
    for y0, y1, proud in ((0.0, foot, 0.03), (head, bree.HEAD, 0.03), (bree.HEAD, bree.HIGH, 0.055)):
        band(west, east, y0, y1, proud, SILVER, steps)
    corner = (0.0, bree.HIGH - 0.004, -CURVE * HALF_ROOT / 2)
    for t, u in pairwise(np.linspace(west, east, steps + 1)):
        made.patch([corner, spot(t, 0.0, corner[1]), spot(u, 0.0, corner[1])], (0.0, 1.0, 0.0), WHITE)
    return made


def canvas_corner(name: str) -> Maker:
    made = Maker(name)
    half, front = CUT * HALF_ROOT, CUT * HALF_ROOT / 2
    count = 72

    def depth(x):
        return 0.03 * math.sin(math.tau * x / 0.8) + 0.012 * math.sin(math.tau * x / 0.31)

    marks = np.linspace(-half, half, count + 1)
    for a, b in pairwise(marks):
        ends = []
        for x in (a, b):
            slope = (depth(x + 0.01) - depth(x - 0.01)) / 0.02
            lit = 0.84 + 0.16 * (depth(x) + 0.042) / 0.084
            ends.append((x, depth(x), unit((-slope, 0.0, 1.0)), tuple(c * lit * (0.95 if math.floor(x / 0.8) % 2 else 1.0) for c in WOOL)))
        (x0, d0, n0, t0), (x1, d1, n1, t1) = ends
        made.smooth([(x0, 0.0, front + d0), (x1, 0.0, front + d1), (x1, bree.HEAD, front + d1), (x0, bree.HEAD, front + d0)], [n0, n1, n1, n0], [t0, t1, t1, t0])
    made.beam((-half, bree.HEAD - 0.02, front), (half, bree.HEAD - 0.02, front), 0.06, OAK)
    for x in (-half + 0.08, 0.0, half - 0.08):
        made.beam((x, 0.0, front - 0.03), (x, bree.HIGH - 0.04, front - 0.03), 0.075, OAK, 8)
    top = bree.HIGH - 0.012
    made.patch([(0.0, top, -front), (-half, top, front + 0.03), (half, top, front + 0.03)], (0.0, 1.0, 0.0), tuple(c * 0.92 for c in WOOL))
    made.patch([(-half, bree.HEAD, front + 0.03), (half, bree.HEAD, front + 0.03), (half, top, front + 0.03), (-half, top, front + 0.03)], (0.0, 0.0, 1.0), tuple(c * 0.86 for c in WOOL))
    return made


def red_pattern(name: str) -> Maker:
    made = Maker(name)
    middle = PATTERN_HIGH / 2

    def paint(points, lift=0.0) -> None:
        shade = made.rng.uniform(0.9, 1.05)
        made.patch([(x, y, lift) for x, y in points], (0.0, 0.0, 1.0), tuple(c * shade for c in RED))

    def stripe(a, b, wide, lift=0.0) -> None:
        way = np.subtract(b, a) / math.dist(a, b)
        side = np.array((-way[1], way[0])) * wide / 2
        paint([a - side, b - side, b + side, a + side], lift)

    def petal(at, turn, long, wide, lift=0.0) -> None:
        along, across = np.array((math.cos(turn), math.sin(turn))), np.array((-math.sin(turn), math.cos(turn)))
        left = [np.array(at) + along * long * s + across * wide * math.sin(math.pi * s ** 0.8) for s in (0.12, 0.35, 0.6, 0.82)]
        right = [np.array(at) + along * long * s - across * wide * math.sin(math.pi * s ** 0.8) for s in (0.82, 0.6, 0.35, 0.12)]
        paint([*left, np.array(at) + along * long, *right], lift)

    half = PATTERN_WIDE / 2
    for y, wide in ((0.05, 0.1), (0.19, 0.035), (PATTERN_HIGH - 0.19, 0.035), (PATTERN_HIGH - 0.05, 0.1)):
        for k in range(10):
            a, b = -half + REPEAT * k, -half + REPEAT * (k + 1)
            stripe(np.array((a, y)), np.array((b, y)), wide)
    for k in range(round(PATTERN_WIDE / REPEAT)):
        x = -half + REPEAT * (k + 0.5)
        for turn in range(4):
            petal((x, middle), math.pi / 4 + turn * math.pi / 2, 0.4, 0.1)
            petal((x, middle), turn * math.pi / 2, 0.22, 0.05, LAYER)
        paint([(x - 0.05, middle), (x, middle - 0.05), (x + 0.05, middle), (x, middle + 0.05)], 2 * LAYER)
    for k in range(1, round(PATTERN_WIDE / REPEAT)):
        x = k * REPEAT - half
        for up in (-1, 1):
            for way in (-1, 1):
                stripe(np.array((x, middle + up * 0.42)), np.array((x + way * 0.21, middle)), 0.05, LAYER if way == up else 0.0)
            petal((x, middle + up * 0.05), up * math.pi / 2, 0.24, 0.05)
    return made


def hammock_stand(name: str) -> Maker:
    made = Maker(name)
    long, wide = FRAME_LONG / 2 - 0.07, FRAME_WIDE / 2 - 0.07
    for z in (-long, long):
        for x in (-wide, 0.0, wide):
            made.beam((x, 0.0, z), (x, FRAME_HIGH, z), 0.065, OAK, 8)
        made.beam((-wide - 0.05, FRAME_HIGH - 0.09, z), (wide + 0.05, FRAME_HIGH - 0.09, z), 0.055, OAK)
        made.beam((-wide, 0.18, z), (wide, 0.18, z), 0.045, OAK)
    for x in (-wide, wide):
        made.beam((x, FRAME_HIGH - 0.2, -long), (x, FRAME_HIGH - 0.2, long), 0.045, OAK)
        for z in (-long, long):
            made.beam((x, 0.95, z), (x, FRAME_HIGH - 0.2, z * 0.62), 0.032, OAK)
    span, breadth = long - 0.28, 0.4

    def lie(s, w):
        return np.array((w * breadth * (1.0 - 0.45 * s * s), 0.62 + 0.68 * s * s + 0.16 * w * w, s * span))

    for middle in (-wide / 2, wide / 2):
        shift = np.array((middle, 0.0, 0.0))
        for s, t in pairwise(np.linspace(-1.0, 1.0, 13)):
            for v, w in pairwise(np.linspace(-1.0, 1.0, 7)):
                corners = [lie(s, v), lie(t, v), lie(t, w), lie(s, w)]
                up = np.cross(corners[2] - corners[0], corners[1] - corners[3])
                up = up if up[1] > 0 else -up
                tone = tuple(c * (0.84 if math.floor((s + 1.0) * 6 + 0.01) % 3 == 1 else 1.0) for c in BLANKET)
                made.patch([p + shift for p in corners], up, tone)
                made.patch([p + shift - (0.0, 0.012, 0.0) for p in corners], -up, tuple(c * 0.7 for c in tone))
        for end in (-1.0, 1.0):
            for w in (-1.0, 0.0, 1.0):
                made.beam(lie(end, w) + shift, (middle, FRAME_HIGH - 0.12, end * long), 0.011, ROPE, 4)
    return made


def coach_shed(name: str) -> Maker:
    made = Maker(name)
    half, back, front, deep = SHED_WIDE / 2, SHED_REAR, SHED_FACE, SHED_FACE - SHED_REAR
    door = SHED_DOOR / 2

    def roof(z):
        return SHED_HIGH_BACK + (SHED_FRONT - SHED_HIGH_BACK) * (z - back) / deep

    def planks(a, b, foot, head, lay) -> None:
        marks = np.linspace(a, b, max(1, round((b - a) / 0.24)) + 1)
        for u, v in pairwise(marks):
            lay(u + 0.006, v - 0.006, foot, head, made.rng.uniform(0.0, 0.018))

    def fore(u, v, foot, head, proud) -> None:
        made.block((u, foot, front - 0.09), (v, head, front - 0.03 + proud), WEATHERED, 0.18)

    for side in (-1, 1):
        def flank(u, v, foot, _head, proud, side=side) -> None:
            outer, inner = side * (half - 0.03 + proud), side * (half - 0.09)
            shade = made.shaded(WEATHERED, 0.18)
            made.patch([(outer, foot, u), (outer, foot, v), (outer, roof(v), v), (outer, roof(u), u)], (side, 0.0, 0.0), shade)
            for z, way in ((u, -1.0), (v, 1.0)):
                made.patch([(inner, foot, z), (outer, foot, z), (outer, roof(z), z), (inner, roof(z), z)], (0.0, 0.0, way), shade)

        planks(back, front - 0.1, SHED_FOOT, 0.0, flank)
        made.patch([(side * (half - 0.09), SHED_FOOT, back), (side * (half - 0.09), SHED_FOOT, front - 0.1), (side * (half - 0.09), roof(front), front - 0.1), (side * (half - 0.09), SHED_HIGH_BACK, back)], (side, 0.0, 0.0), IRON)
        planks(*sorted((side * (door + 0.16), side * (half - 0.09))), SHED_FOOT, SHED_FRONT, fore)
        made.patch([(side * (door + 0.1), SHED_FOOT, front - 0.08), (side * half, SHED_FOOT, front - 0.08), (side * half, SHED_FRONT, front - 0.08), (side * (door + 0.1), SHED_FRONT, front - 0.08)], (0.0, 0.0, 1.0), IRON)
        for near, far in pairwise(np.linspace(back, front, 9)):
            made.block((side * half - 0.06, 0.0, near + 0.005), (side * half + 0.06, SHED_FOOT, far - 0.005), STONE)
        stones = np.linspace(door + 0.16, half + 0.06, 4)
        for u, v in pairwise(stones):
            made.block((min(side * u, side * v) + 0.005, 0.0, front - 0.12), (max(side * u, side * v) - 0.005, SHED_FOOT, front + 0.05), STONE)
        made.block((side * half - 0.09, SHED_FOOT, front - 0.1), (side * half + 0.05, SHED_FRONT, front + 0.04), OAK)
        made.block((side * (door + 0.08) - 0.09, 0.0, front - 0.1), (side * (door + 0.08) + 0.09, SHED_LINTEL + 0.02, front + 0.06), OAK)

        def leaf(u, v, foot, head, proud) -> None:
            made.block((u, foot, front - 0.07), (v, head, front - 0.02 + proud * 0.5), WEATHERED, 0.14)

        planks(*sorted((side * 0.012, side * (door - 0.02))), 0.05, SHED_LINTEL, leaf)
        for y in (0.4, SHED_LINTEL - 0.4):
            made.block((min(side * 0.25, side * door), y - 0.045, front - 0.012), (max(side * 0.25, side * door), y + 0.045, front + 0.012), IRON)
        made.block((side * 0.14 - 0.03, 1.05, front - 0.012), (side * 0.14 + 0.03, 1.35, front + 0.03), IRON)
    made.patch([(-door - 0.1, 0.02, front - 0.08), (door + 0.1, 0.02, front - 0.08), (door + 0.1, SHED_LINTEL + 0.1, front - 0.08), (-door - 0.1, SHED_LINTEL + 0.1, front - 0.08)], (0.0, 0.0, 1.0), IRON)
    made.block((-door - 0.3, SHED_LINTEL, front - 0.1), (door + 0.3, SHED_LINTEL + 0.18, front + 0.08), OAK)
    planks(-door - 0.16, door + 0.16, SHED_LINTEL + 0.18, SHED_FRONT, fore)
    made.patch([(-half, SHED_FOOT, back), (half, SHED_FOOT, back), (half, SHED_HIGH_BACK, back), (-half, SHED_HIGH_BACK, back)], (0.0, 0.0, -1.0), WEATHERED)

    low, high, face = SHED_LINTEL + 0.22, SHED_FRONT - 0.08, front + 0.035
    made.block((-1.15, low, front - 0.02), (1.15, high, face), OAK)
    made.patch([(-1.1, low + 0.04, face + LAYER), (1.1, low + 0.04, face + LAYER), (1.1, high - 0.04, face + LAYER), (-1.1, high - 0.04, face + LAYER)], (0.0, 0.0, 1.0), BOARD)

    def ink(x0, x1, y0, y1, tone=INK) -> None:
        made.patch([(x0, y0, face + 2 * LAYER), (x1, y0, face + 2 * LAYER), (x1, y1, face + 2 * LAYER), (x0, y1, face + 2 * LAYER)], (0.0, 0.0, 1.0), tone)

    ink(-0.5, 0.5, high - 0.1, high - 0.065, RED)
    for x in (-0.36, 0.36):
        ink(x - 0.006, x + 0.006, low + 0.07, high - 0.13)
    for row in range(4):
        y = high - 0.17 - row * 0.065
        for column in (-0.73, 0.0, 0.73):
            at = column - 0.29
            while at < column + 0.2:
                word = made.rng.uniform(0.05, 0.14)
                ink(at, min(at + word, column + 0.29), y - 0.011, y + 0.011)
                at += word + 0.035

    slope = unit((0.0, deep, SHED_HIGH_BACK - SHED_FRONT))
    rows = np.linspace(back, front + SHED_EAVE, 11)
    for upper, lower in pairwise(rows):
        marks = np.linspace(-half - 0.2, half + 0.2, 21)
        for u, v in pairwise(marks):
            drop = made.rng.uniform(0.0, 0.05) if lower < rows[-1] else 0.0
            shade = made.shaded(SHINGLE, 0.22)
            y0, y1, end = roof(upper) + 0.05, roof(lower + drop) + 0.095, lower + drop
            made.patch([(u + 0.005, y0, upper), (v - 0.005, y0, upper), (v - 0.005, y1, end), (u + 0.005, y1, end)], slope, shade)
            made.patch([(u + 0.005, y1, end), (v - 0.005, y1, end), (v - 0.005, y1 - 0.045, end), (u + 0.005, y1 - 0.045, end)], (0.0, 0.0, 1.0), shade)
    for y, way in ((0.0, -1.0), (0.05, 1.0)):
        made.patch([(x, roof(z) + y, z) for x, z in ((-half - 0.2, back), (half + 0.2, back), (half + 0.2, rows[-1]), (-half - 0.2, rows[-1]))], slope * way, OAK)
    for side in (-1, 1):
        x = side * (half + 0.2)
        made.patch([(x, roof(back), back), (x, roof(rows[-1]), rows[-1]), (x, roof(rows[-1]) + 0.095, rows[-1]), (x, roof(back) + 0.095, back)], (side, 0.0, 0.0), OAK)
    return made


def pigeon_holes(name: str) -> Maker:
    made = Maker(name)
    half, foot, head = HOLES_WIDE / 2, 0.12, HOLES_HIGH - 0.1
    made.patch([(-half, 0.0, 0.01), (half, 0.0, 0.01), (half, HOLES_HIGH, 0.01), (-half, HOLES_HIGH, 0.01)], (0.0, 0.0, 1.0), tuple(c * 0.4 for c in OAK))
    made.block((-half, 0.0, 0.0), (half, foot, HOLES_DEEP + 0.02), OAK)
    made.block((-half, head, 0.0), (half, HOLES_HIGH, HOLES_DEEP + 0.03), OAK)
    wide, high = HOLES_WIDE / COLUMNS, (head - foot) / SHELVES
    for column in range(COLUMNS + 1):
        x = -half + column * wide
        made.block((max(x - HOLES_BOARD / 2, -half), foot, 0.0), (min(x + HOLES_BOARD / 2, half), head, HOLES_DEEP), OAK)
    for row in range(1, SHELVES):
        y = foot + row * high
        made.block((-half + HOLES_BOARD / 4, y - HOLES_BOARD / 2, 0.0), (half - HOLES_BOARD / 4, y + HOLES_BOARD / 2, HOLES_DEEP - 0.012), OAK)

    def paper(x0, x1, y0, y1, z, tone) -> None:
        shade = made.shaded(tone, 0.14)
        made.patch([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], (0.0, 0.0, 1.0), shade)
        made.patch([(x0, y1, 0.06), (x1, y1, 0.06), (x1, y1, z), (x0, y1, z)], (0.0, 1.0, 0.0), shade)

    for column in range(COLUMNS):
        for row in range(SHELVES):
            left, floor = -half + column * wide + 0.02, foot + row * high + HOLES_BOARD / 2
            stuffed = made.rng.random()
            if stuffed < 0.22:
                continue
            if stuffed < 0.4:
                size = made.rng.uniform(0.1, 0.17)
                at = left + made.rng.uniform(0.0, wide - 0.04 - size)
                made.block((at, floor, 0.05), (at + size, floor + size * 0.75, HOLES_DEEP - 0.03), PAPERS[3], 0.2)
                paper(at + size * 0.45, at + size * 0.55, floor, floor + size * 0.75 + 0.004, HOLES_DEEP - 0.026, ROPE)
                continue
            level = floor
            for _letter in range(made.rng.randint(2, 4)):
                thick, size = made.rng.uniform(0.012, 0.035), made.rng.uniform(0.13, wide - 0.05)
                at = left + made.rng.uniform(0.0, wide - 0.045 - size)
                paper(at, at + size, level, level + thick, HOLES_DEEP - 0.05 + made.rng.uniform(0.0, 0.07), PAPERS[made.rng.randrange(3)])
                level += thick + 0.002
    return made


def knife_wall(name: str) -> Maker:
    made = Maker(name)
    half = KNIVES_WIDE / 2
    for low, high in pairwise(np.linspace(0.0, KNIVES_HIGH, 7)):
        made.block((-half, low + 0.004, 0.0), (half, high - 0.004, 0.035), WEATHERED, 0.16)
    for x in (-half + 0.12, half - 0.12):
        made.block((x - 0.05, 0.0, 0.03), (x + 0.05, KNIVES_HIGH, 0.055), OAK)
    for row, top in enumerate((KNIVES_HIGH - 0.12, KNIVES_HIGH / 2 - 0.02)):
        made.block((-half + 0.2, top - 0.2, 0.03), (half - 0.2, top - 0.15, 0.075), IRON)
        for index in range(KNIVES_ROW):
            x = -half + 0.36 + index * (KNIVES_WIDE - 0.72) / (KNIVES_ROW - 1)
            long, wide = made.rng.uniform(0.2, 0.4), made.rng.uniform(0.028, 0.055)
            grip, neck = GRIPS[made.rng.randrange(3)], top - 0.13
            curve = made.rng.choice((0.0, 0.0, 0.03)) if row else 0.0
            made.block((x - 0.016, neck, 0.078), (x + 0.016, neck + 0.12, 0.11), grip, 0.2)
            made.block((x - wide * 0.9, neck - 0.016, 0.076), (x + wide * 0.9, neck, 0.112), IRON)
            root, bend, tip = neck - 0.016, neck - long * 0.7, neck - long
            back, edge, spine = x - wide / 2, x + wide / 2, x - wide * 0.1
            for near, _far, tone, way in ((back, spine, BLADE, -0.35), (spine, edge, EDGE, 0.35)):
                side = -1.0 if near == back else 1.0
                out, middle = (back, spine) if side < 0 else (edge, spine)
                made.patch([(out, root, 0.09), (middle, root, 0.1), (middle, bend, 0.1), (out, bend, 0.09)], (way, 0.0, 1.0), tone)
                made.patch([(out, bend, 0.09), (middle, bend, 0.1), (x + curve, tip, 0.09)], (way, -0.1, 1.0), tone)
    return made


def drain_pipe(name: str) -> Maker:
    made = Maker(name)
    rim, sides = PIPE_BORE + PIPE_WALL, 12
    turns = [math.tau * k / sides for k in range(sides + 1)]
    ways = [np.array((math.cos(t), math.sin(t), 0.0)) for t in turns]
    middle = np.array((0.0, PIPE_HIGH, 0.0))
    for p, q in pairwise(ways):
        for reach, near, far, sign in ((rim, 0.0, PIPE_OUT, 1.0), (rim + 0.05, 0.0, 0.05, 1.0), (PIPE_BORE, 0.05, PIPE_OUT, -1.0)):
            ends = [middle + p * reach + (0.0, 0.0, near), middle + q * reach + (0.0, 0.0, near), middle + q * reach + (0.0, 0.0, far), middle + p * reach + (0.0, 0.0, far)]
            made.smooth(ends, [p * sign, q * sign, q * sign, p * sign], [LEAD] * 4)
        for inner, outer, z in ((PIPE_BORE, rim, PIPE_OUT), (rim, rim + 0.05, 0.05)):
            made.patch([middle + p * inner + (0.0, 0.0, z), middle + p * outer + (0.0, 0.0, z), middle + q * outer + (0.0, 0.0, z), middle + q * inner + (0.0, 0.0, z)], (0.0, 0.0, 1.0), LEAD)
        made.patch([middle + (0.0, 0.0, 0.05), middle + p * PIPE_BORE + (0.0, 0.0, 0.05), middle + q * PIPE_BORE + (0.0, 0.0, 0.05)], (0.0, 0.0, 1.0), INK)
    low = PIPE_HIGH - PIPE_BORE
    made.patch([(-0.05, low + 0.02, 0.05), (0.05, low + 0.02, 0.05), (0.05, low + 0.02, PIPE_OUT), (-0.05, low + 0.02, PIPE_OUT)], (0.0, 1.0, 0.0), SEWAGE)

    def fall(t):
        return np.array((0.0, (low + 0.02) * (1.0 - t * t), PIPE_OUT + 0.24 * t)), 0.05 - 0.018 * t

    for s, t in pairwise(np.linspace(0.0, 1.0, 9)):
        (a, wide), (b, thin) = fall(s), fall(t)
        ring = [np.array((math.cos(k * math.tau / 6), 0.0, math.sin(k * math.tau / 6))) for k in range(7)]
        for p, q in pairwise(ring):
            made.smooth([a + p * wide, a + q * wide, b + q * thin, b + p * thin], [p, q, q, p], [made.shaded(SEWAGE, 0.12)] * 4)
    for x0, x1, foot in ((-0.17, -0.04, 0.35), (-0.04, 0.08, 0.0), (0.08, 0.19, 0.55)):
        made.patch([(x0, foot, LAYER), (x1, foot + 0.06, LAYER), (x1, low - 0.02, LAYER), (x0, low - 0.02, LAYER)], (0.0, 0.0, 1.0), STAIN)
    return made


def plain_leaf(name: str) -> Maker:
    made = Maker(name)
    half, deep = RED_LEAF_WIDE / 2, LEAF_DEEP / 2
    made.block((-half, 0.0, -deep), (half, RED_LEAF_HIGH, deep), RED_PLASTER, 0.0)
    return made


def stone_leaf(name: str) -> Maker:
    made = Maker(name)
    half, deep = STONE_LEAF_WIDE / 2, LEAF_DEEP / 2
    made.block((-half, 0.0, -deep + 0.015), (half, STONE_LEAF_HIGH, deep - 0.015), STONE, 0.05)
    for way in (-1, 1):
        near, far = sorted((way * (deep - 0.017), way * deep))
        for foot, head in ((0.12, 1.2), (1.32, STONE_LEAF_HIGH - 0.12)):
            made.block((-half + 0.06, foot, near), (half - 0.06, head, far), STONE, 0.1)
    return made


def metal_leaf(name: str) -> Maker:
    made = Maker(name)
    half, deep = LEAF_WIDE / 4, LEAF_DEEP / 2
    made.block((-half, 0.0, -deep + 0.03), (half, LEAF_HIGH, deep - 0.03), BURNISHED, 0.04)
    for way in (-1, 1):
        near, far = sorted((way * (deep - 0.032), way * (deep - 0.012)))
        for foot, head in ((0.14, 0.86), (1.0, 1.72), (1.86, LEAF_HIGH - 0.14)):
            made.block((-half + 0.07, foot, near), (half - 0.07, head, far), SHEEN, 0.1)
        near, far = sorted((way * (deep - 0.014), way * deep))
        made.block((-0.09, 1.3, near), (0.09, 1.36, far), SHEEN)
    return made


def leaf(name: str, tone) -> Maker:
    made = Maker(name)
    half, deep = LEAF_WIDE / 2, LEAF_DEEP / 2
    for low, high in pairwise(np.linspace(-half, half, 6)):
        made.block((low + 0.003, 0.0, -deep + 0.035), (high - 0.003, LEAF_HIGH, deep - 0.035), tone, 0.16)
    for way in (-1, 1):
        near, far = sorted((way * (deep - 0.037), way * (deep - 0.01)))
        for y in (0.4, LEAF_HIGH - 0.52):
            made.block((-half, y, near), (half, y + 0.09, far), IRON)
        near, far = sorted((way * (deep - 0.037), way * deep))
        made.block((-half + 0.08, 1.12, near), (-half + 0.13, 1.34, far), IRON)
    return made


def casement(name: str) -> Maker:
    made = Maker(name)
    half, post = PANE_WIDE / 2, 0.09
    for low, high in ((-half, -half + post), (-post / 2, post / 2), (half - post, half)):
        made.block((low, 0.08, 0.0), (high, PANE_HIGH - post, 0.1), OAK)
    made.block((-half, PANE_HIGH - post, 0.0), (half, PANE_HIGH, 0.105), OAK)
    made.block((-half - 0.08, 0.0, 0.0), (half + 0.08, 0.08, 0.2), OAK)
    for left, right in ((-half + post, -post / 2), (post / 2, half - post)):
        across, up = np.linspace(left, right, 4), np.linspace(0.08, PANE_HIGH - post, 6)
        for x0, x1 in pairwise(across):
            for y0, y1 in pairwise(up):
                made.patch([(x0, y0, 0.03), (x1, y0, 0.03), (x1, y1, 0.03), (x0, y1, 0.03)], (0.0, 0.0, 1.0), made.shaded(DAYLIGHT[made.rng.randrange(3)], 0.05))
        for x in across[1:-1]:
            made.block((x - 0.009, 0.08, 0.03), (x + 0.009, PANE_HIGH - post, 0.045), LEAD)
        for y in up[1:-1]:
            made.block((left, y - 0.009, 0.03), (right, y + 0.009, 0.044), LEAD)
    return made


def dock(name: str) -> Maker:
    made = Maker(name)
    half = DOCK_LONG / 2
    for low, high in pairwise(np.linspace(-half, half, 17)):
        over = made.rng.uniform(0.0, 0.05)
        made.block((low + 0.008, DOCK_HIGH - 0.06, over), (high - 0.008, DOCK_HIGH, DOCK_WIDE - 0.05 + over), WEATHERED, 0.2)
    for z in (0.2, DOCK_WIDE - 0.2):
        made.block((-half + 0.05, DOCK_HIGH - 0.2, z - 0.06), (half - 0.05, DOCK_HIGH - 0.06, z + 0.06), OAK)
    for x in (-half + 0.25, 0.0, half - 0.25):
        made.beam((x, 0.0, 0.2), (x, DOCK_HIGH - 0.06, 0.2), 0.08, OAK)
        made.beam((x, 0.0, DOCK_WIDE - 0.1), (x, DOCK_POST, DOCK_WIDE - 0.1), 0.09, OAK, 8)
        for y in (0.82, 0.88, 0.94):
            made.beam((x, y - 0.03, DOCK_WIDE - 0.1), (x, y + 0.03, DOCK_WIDE - 0.1), 0.115, ROPE, 8)
    return made


def canoe(name: str) -> Maker:
    made = Maker(name)
    stations = np.linspace(-1.0, 1.0, 13)

    def rib(t, reach):
        wide, foot = CANOE_WIDE / 2 * (1.0 - t * t) ** 0.6, 0.05 * abs(t) ** 3
        head = CANOE_HIGH - 0.09 + 0.09 * t * t
        turns = np.linspace(-math.pi / 2, math.pi / 2, 7)
        return [np.array((math.sin(a) * max(wide - reach, 0.0), foot + reach + (head - foot - reach) * (1.0 - math.cos(a)), t * (CANOE_LONG / 2 - reach))) for a in turns]

    def way(a, b, c):
        return unit(np.cross(b - a, c - a) + (0.0, 1e-9, 0.0))

    for reach, sign in ((0.0, -1.0), (0.018, 1.0)):
        for s, t in pairwise(stations):
            near, far = rib(s, reach), rib(t, reach)
            for k in range(6):
                corners = [near[k], near[k + 1], far[k + 1], far[k]]
                middle = sum(corners) / 4
                out = way(corners[0] if abs(s) < 1 else corners[3], corners[1] if abs(s) < 1 else corners[2], middle)
                inward = np.array((0.0, CANOE_HIGH, middle[2])) - middle
                out = out if (out @ inward) * sign > 0 else -out
                made.patch(corners, out, made.shaded(TEAK, 0.12))
    for s, t in pairwise(stations):
        for k in (0, 6):
            made.beam(rib(s, 0.009)[k], rib(t, 0.009)[k], 0.016, OAK, 4)
    made.block((-CANOE_WIDE / 2 + 0.02, CANOE_HIGH - 0.13, -0.04), (CANOE_WIDE / 2 - 0.02, CANOE_HIGH - 0.105, 0.04), OAK)
    return made


def cloth(made: Maker, tone, ragged: float) -> Callable:
    half = CLOTH_WIDE / 2

    spots = np.linspace(-half, half, FOLDS + 1)
    folds = 0.05 + 0.022 * np.sin(spots * 7.3) + 0.01 * np.sin(spots * 17.0)

    def deep(x):
        return float(np.interp(x, spots, folds))

    feet = [made.rng.uniform(0.0, ragged) if ragged else 0.0 for _x in spots]
    if ragged:
        feet[made.rng.randrange(FOLDS)] = 0.0
    top = CLOTH_HIGH - 0.09
    for (x0, x1), (y0, y1) in zip(pairwise(spots), pairwise(feet), strict=True):
        shade = made.shaded(tone, 0.16 if ragged else 0.06)
        out = unit((deep(x0) - deep(x1), 0.0, x1 - x0))
        made.patch([(x0, y0, deep(x0)), (x1, y1, deep(x1)), (x1, top, deep(x1)), (x0, top, deep(x0))], out, shade)
    for x in (-half, half):
        made.patch([(x, ragged if ragged else 0.0, 0.0), (x, ragged if ragged else 0.0, deep(x)), (x, top, deep(x)), (x, top, 0.0)], (math.copysign(1.0, x), 0.0, 0.0), tone)
    made.beam((-half - 0.1, CLOTH_HIGH - 0.05, 0.05), (half + 0.1, CLOTH_HIGH - 0.05, 0.05), 0.045, OAK, 8)

    def woven(points, colour, layer=1) -> None:
        shade = made.shaded(colour, 0.08)
        points = [(round(float(x), 4), float(y)) for x, y in points]
        spread = sorted({x for x, _y in points} | {round(float(x), 4) for x in spots if min(p[0] for p in points) < x < max(p[0] for p in points)})
        ring = [*points, points[0]]
        for x0, x1 in pairwise(spread):
            cuts = []
            for x in (x0 + 1e-6, x1 - 1e-6):
                cuts.append(sorted(a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]) for a, b in pairwise(ring) if min(a[0], b[0]) < x < max(a[0], b[0])))
            for low, high in zip(range(0, len(cuts[0]), 2), range(1, len(cuts[0]), 2), strict=True):
                lift = 0.006 * layer
                made.patch([(x0, cuts[0][low], deep(x0) + lift), (x1, cuts[1][low], deep(x1) + lift), (x1, cuts[1][high], deep(x1) + lift), (x0, cuts[0][high], deep(x0) + lift)],
                           unit((deep(x0) - deep(x1), 0.0, x1 - x0)), shade)

    return woven


def box(x0, x1, y0, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def stroke(a, b, wide):
    a, b = np.asarray(a, float), np.asarray(b, float)
    side = np.array((a[1] - b[1], b[0] - a[0])) / np.hypot(*(b - a)) * wide / 2
    return [tuple(p) for p in (a - side, b - side, b + side, a + side)]


def disc(x, y, wide, high):
    return [(x + wide * math.cos(math.tau * (k + 0.5) / 8), y + high * math.sin(math.tau * (k + 0.5) / 8)) for k in range(8)]


def bordered(woven) -> None:
    half, top = CLOTH_WIDE / 2, CLOTH_HIGH - 0.09
    for shape in (box(-half, half, 0.0, 0.14), box(-half, half, top - 0.14, top), box(-half, -half + 0.12, 0.14, top - 0.14), box(half - 0.12, half, 0.14, top - 0.14)):
        woven(shape, BORDER)
    woven(box(-half + 0.12, half - 0.12, 0.14, 0.62), EARTH)


def skull(woven, x, y, size) -> None:
    woven(disc(x, y, size, size), BONE, 2)
    woven(box(x - size * 0.5, x + size * 0.5, y - size * 1.35, y - size * 0.6), BONE, 2)
    for way in (-1, 1):
        woven(disc(x + way * size * 0.4, y - size * 0.1, size * 0.24, size * 0.28), NIGHT, 3)


def man(woven, x, y, tone) -> None:
    for foot in (-0.17, 0.17):
        woven(stroke((x, y + 0.62), (x + foot, y), 0.13), tone, 2)
    woven([(x - 0.17, y + 0.55), (x + 0.17, y + 0.55), (x + 0.21, y + 1.12), (x - 0.21, y + 1.12)], tone, 2)
    woven(disc(x, y + 1.29, 0.11, 0.14), BONE, 2)


def murder_gobelin(name: str) -> Maker:
    made = Maker(name)
    woven = cloth(made, NIGHT, 0.0)
    bordered(woven)
    man(woven, -0.35, 0.6, (0.17, 0.05, 0.045))
    woven(stroke((-0.2, 1.62), (0.1, 1.95), 0.1), (0.17, 0.05, 0.045), 2)
    woven(stroke((0.08, 1.93), (0.5, 1.45), 0.05), STEEL, 3)
    woven(stroke((0.1, 0.66), (0.78, 0.7), 0.26), (0.13, 0.15, 0.13), 2)
    woven(disc(0.9, 0.72, 0.13, 0.11), BONE, 2)
    woven([(0.1, 0.2), (0.95, 0.26), (0.7, 0.52), (0.25, 0.5)], BLOOD, 2)
    woven(disc(0.68, 2.2, 0.2, 0.2), BONE, 1)
    skull(woven, -0.8, 0.42, 0.11)
    return made


def death_gobelin(name: str) -> Maker:
    made = Maker(name)
    woven = cloth(made, NIGHT, 0.0)
    bordered(woven)
    woven(box(-0.82, -0.72, 0.5, 2.3), EARTH, 1)
    woven(box(-0.82, 0.1, 2.3, 2.4), EARTH, 1)
    woven(box(-0.115, -0.085, 1.95, 2.3), ROPE, 2)
    man(woven, -0.1, 0.72, (0.15, 0.15, 0.12))
    man(woven, 0.62, 0.55, (0.05, 0.045, 0.05))
    woven([(0.42, 1.7), (0.82, 1.7), (0.62, 2.15)], (0.05, 0.045, 0.05), 3)
    woven(stroke((0.97, 0.5), (0.97, 2.1), 0.05), EARTH, 2)
    woven([(0.98, 2.12), (0.5, 2.3), (0.4, 2.1), (0.62, 2.2)], STEEL, 3)
    for x, size in ((-0.55, 0.1), (0.15, 0.12), (0.4, 0.09)):
        skull(woven, x, 0.42, size)
    return made


def withered_cloth(name: str) -> Maker:
    made = Maker(name)
    woven = cloth(made, FADED, 0.75)
    half, top = CLOTH_WIDE / 2, CLOTH_HIGH - 0.09
    woven(box(-half, half, top - 0.16, top - 0.06), (0.17, 0.12, 0.075))
    for x in (-0.75, 0.0, 0.75):
        woven([(x - 0.22, 1.75), (x, 1.4), (x + 0.22, 1.75), (x, 2.1)], (0.18, 0.1, 0.08))
        woven([(x - 0.1, 1.75), (x, 1.59), (x + 0.1, 1.75), (x, 1.91)], FADED, 2)
    return made


def blue_cloth(name: str) -> Maker:
    made = Maker(name)
    woven = cloth(made, DEEP_BLUE, 0.0)
    half, top = CLOTH_WIDE / 2, CLOTH_HIGH - 0.09
    for low, high in ((0.08, 0.16), (top - 0.16, top - 0.08)):
        woven(box(-half, half, low, high), PALE_BLUE)
    for x0, x1 in ((-half + 0.08, -half + 0.14), (half - 0.14, half - 0.08)):
        woven(box(x0, x1, 0.16, top - 0.16), PALE_BLUE)
    for y in (0.75, 1.4, 2.05):
        woven([(-0.2, y), (0.0, y - 0.24), (0.2, y), (0.0, y + 0.24)], PALE_BLUE)
        woven([(-0.09, y), (0.0, y - 0.11), (0.09, y), (0.0, y + 0.11)], DEEP_BLUE, 2)
    return made


def blood_streaks(name: str) -> Maker:
    made = Maker(name)
    half = STREAKS_WIDE / 2
    for k in range(9):
        x, wide, layer = -half + 0.16 + k * (STREAKS_WIDE - 0.32) / 8, made.rng.uniform(0.05, 0.13), 0.004 + 0.002 * (k % 3)
        top = STREAKS_HIGH if k == 4 else made.rng.uniform(1.3, STREAKS_HIGH)
        foot = 0.0 if k == 6 else made.rng.uniform(0.1, 0.7)
        lean, tone, steps = made.rng.uniform(-0.12, 0.12), DRIED[k % 3], np.linspace(top, foot, 8)
        sides = [(x + lean * (top - y) - wide * share, x + lean * (top - y) + wide * share, y) for y, share in zip(steps, (0.35, 1.0, 0.8, 0.5, 0.42, 0.36, 0.3, 0.06), strict=True)]
        for (a, b, y0), (c, d, y1) in pairwise(sides):
            made.patch([(a, y0, layer), (b, y0, layer), (d, y1, layer), (c, y1, layer)], (0.0, 0.0, 1.0), made.shaded(tone, 0.12))
    for k in range(16):
        x, y, size = made.rng.uniform(-half + 0.1, half - 0.1), made.rng.uniform(0.6, STREAKS_HIGH - 0.1), made.rng.uniform(0.02, 0.07)
        made.patch([(x + size * math.cos(math.tau * i / 7) * made.rng.uniform(0.7, 1.0), y + size * math.sin(math.tau * i / 7) * made.rng.uniform(0.7, 1.0), 0.003 + 0.0005 * k) for i in range(7)], (0.0, 0.0, 1.0), DRIED[k % 3])
    return made


def weapon_heap(name: str) -> Maker:
    made = Maker(name)
    rng = made.rng
    for k in range(26):
        turn, out = math.tau * k * 0.382, 0.9 * math.sqrt((k + 0.5) / 26)
        rise = 0.5 * (1.0 - out) + 0.05
        long, tilt = rng.uniform(0.45, 0.95), rng.uniform(0.1, 0.3)
        heart = np.array((out * 0.55 * math.cos(turn), rise, out * 0.55 * math.sin(turn)))
        aim = rng.uniform(0.0, math.tau)
        way = unit(np.array((math.cos(aim), tilt, math.sin(aim))))
        a, b = heart - way * long / 2, heart + way * long / 2
        a[1], b[1] = max(a[1], 0.03), max(b[1], 0.03)
        tone = RUSTY[k % 4]
        if k % 3 == 0:
            made.beam(a, b, 0.018, WEATHERED)
            made.beam(b, b + way * 0.2, 0.03, tone, 4)
        elif k % 3 == 1:
            made.beam(a, b, 0.024, tone, 4)
            made.beam(a, a - way * 0.14, 0.016, GRIPS[k % 2])
            across = unit(np.cross(way, (0.0, 1.0, 0.0)))
            made.beam(a - across * 0.09, a + across * 0.09, 0.014, tone, 4)
        else:
            made.beam(a, b, 0.02, WEATHERED)
            across = unit(np.cross(way, (0.0, 1.0, 0.0)))
            made.beam(b - across * 0.02, b + across * 0.16, 0.045, tone, 4)
    for ring, (wide, high) in enumerate(((0.62, 0.14), (0.4, 0.3), (0.2, 0.44))):
        for k in range(7):
            a, b = math.tau * (k + ring / 2) / 7, math.tau * (k + 1 + ring / 2) / 7
            made.patch([(0.0, high + 0.12, 0.0), (wide * math.cos(a), high - 0.14, wide * math.sin(a)), (wide * math.cos(b), high - 0.14, wide * math.sin(b))], (math.cos((a + b) / 2), 1.0, math.sin((a + b) / 2)), made.shaded(RUSTY[1], 0.2))
    return made


def round_shield(made: Maker, x: float, y: float, wide: float, tone) -> None:
    rings = ((0.0, 0.14), (0.24, 0.135), (0.3, 0.1), (0.9, 0.06), (1.0, 0.065), (1.0, 0.03))
    for (r0, z0), (r1, z1) in pairwise(rings):
        shade = STEEL if r0 < 0.24 or r0 >= 0.9 else tone
        for k in range(16):
            a, b = math.tau * k / 16, math.tau * (k + 1) / 16
            spots = [(x + wide * r * math.cos(t), y + wide * r * math.sin(t), z) for r, z, t in ((r0, z0, a), (r1, z1, a), (r1, z1, b), (r0, z0, b))]
            made.patch(spots[1:] if r0 == 0.0 else spots, (math.cos((a + b) / 2) * (0.4 if z0 != z1 else 1.0), math.sin((a + b) / 2) * (0.4 if z0 != z1 else 1.0), 1.0 if r0 != r1 else 0.0), shade)


def helmet(made: Maker, x: float, y: float) -> None:
    levels = ((0.0, 0.15), (0.12, 0.155), (0.22, 0.12), (0.3, 0.05), (0.34, 0.0))
    for (h0, r0), (h1, r1) in pairwise(levels):
        for k in range(10):
            a, b = math.tau * k / 10, math.tau * (k + 1) / 10
            spots = [(x + r * math.cos(t), y + h, 0.2 + r * math.sin(t)) for h, r, t in ((h0, r0, a), (h0, r0, b), (h1, r1, b), (h1, r1, a))]
            made.patch(spots[:3] if r1 == 0.0 else spots, (math.cos((a + b) / 2), 0.5, math.sin((a + b) / 2)), STEEL)
    made.block((x - 0.016, y - 0.07, 0.34), (x + 0.016, y + 0.13, 0.362), STEEL)
    made.beam((x, y + 0.2, 0.03), (x, y + 0.2, 0.3), 0.018, OAK)


def mail_shirt(made: Maker, x: float, y: float) -> None:
    made.beam((x - 0.5, y + 1.0, 0.1), (x + 0.5, y + 1.0, 0.1), 0.022, OAK)
    for low, high, foot, top in ((-0.27, 0.27, 0.0, 1.0), (-0.52, -0.27, 0.62, 1.0), (0.27, 0.52, 0.62, 1.0)):
        for row in range(round((top - foot) / 0.1)):
            y0 = y + foot + row * 0.1
            made.block((x + low, y0, 0.03), (x + high, y0 + 0.1, 0.15 + 0.012 * (row % 2)), MAIL, 0.16)


def armour_wall(name: str) -> Maker:
    made = Maker(name)
    half = ARMOUR_WIDE / 2
    for low, high in pairwise(np.linspace(0.0, ARMOUR_HIGH, 10)):
        made.block((-half, low + 0.004, 0.0), (half, high - 0.004, 0.035), WEATHERED, 0.16)
    for x in (-half + 0.08, -0.73, 0.73, half - 0.08):
        made.block((x - 0.05, 0.0, 0.03), (x + 0.05, ARMOUR_HIGH, 0.055), OAK)
    for k, x in enumerate((-1.45, 0.0, 1.45)):
        if k == 1:
            round_shield(made, x, 1.62, 0.44, FIELDS[0])
            round_shield(made, x - 0.33, 0.62, 0.32, FIELDS[1])
            round_shield(made, x + 0.33, 0.62, 0.32, FIELDS[2])
        else:
            mail_shirt(made, x, 0.2)
            for off in (-0.36, 0.0, 0.36):
                helmet(made, x + off, 1.62)
    return made


def back_door(name: str) -> Maker:
    made = Maker(name)
    half, post = BACK_WIDE / 2, 0.15
    for low, high in ((-half, -half + post), (half - post, half)):
        made.block((low, 0.0, 0.0), (high, BACK_HIGH - 0.18, 0.14), OAK)
    made.block((-half - 0.06, BACK_HIGH - 0.18, 0.0), (half + 0.06, BACK_HIGH, 0.16), OAK)
    made.block((-half + post, 0.0, 0.0), (half - post, 0.1, 0.13), STONE)
    for low, high in pairwise(np.linspace(-half + post, half - post, 6)):
        made.block((low + 0.004, 0.1, 0.0), (high - 0.004, BACK_HIGH - 0.18, 0.06), WEATHERED, 0.18)
    for y in (0.42, 1.78):
        made.block((-half + post, y, 0.055), (half - post - 0.1, y + 0.09, 0.08), IRON)
        for x in np.linspace(-half + post + 0.1, half - post - 0.2, 5):
            made.block((x - 0.015, y + 0.03, 0.08), (x + 0.015, y + 0.06, 0.095), LEAD)
    made.block((-half + 0.02, 1.12, 0.055), (half - 0.02, 1.24, 0.165), IRON)
    for x in (-half + 0.07, half - 0.07):
        made.block((x - 0.05, 1.04, 0.13), (x + 0.05, 1.32, 0.19), IRON)
    for x in (0.27, 0.41):
        made.beam((x, 1.0, 0.2), (x, 1.2, 0.2), 0.014, LEAD)
    made.beam((0.27, 1.2, 0.2), (0.41, 1.2, 0.2), 0.014, LEAD)
    made.block((0.22, 0.8, 0.165), (0.46, 1.02, 0.235), LEAD)
    made.block((0.325, 0.86, 0.23), (0.355, 0.94, 0.237), INK)
    return made


PARTS = {"memoir-marble-curve": marble_curve, "marquee-canvas-corner": canvas_corner, "mayor-red-pattern": red_pattern, "marquee-hammock-stand": hammock_stand,
         "tharbad-coach-shed": coach_shed, "tharbad-pigeon-holes": pigeon_holes, "tharbad-knife-wall": knife_wall, "tharbad-drain-pipe": drain_pipe, "tharbad-window": casement,
         "tharbad-dock": dock, "tharbad-canoe": canoe, "tharbad-gobelin-murder": murder_gobelin, "tharbad-gobelin-death": death_gobelin,
         "tharbad-tapestry-withered": withered_cloth, "tharbad-back-door": back_door, "tharbad-tapestry-blue": blue_cloth,
         "tharbad-blood-streaks": blood_streaks, "tharbad-weapon-heap": weapon_heap, "tharbad-armour-wall": armour_wall,
         "tharbad-leaf-black-metal": metal_leaf, "tharbad-leaf-green": lambda name: leaf(name, GREEN_PAINT),
         "tharbad-leaf-black": lambda name: leaf(name, BLACK_PAINT), "tharbad-leaf-red-plaster": plain_leaf, "tharbad-leaf-stone": stone_leaf}


def level(_along: float) -> float:
    return SHALLOW


def deeper(_along: float) -> float:
    return DEEPER


def falling(along: float) -> float:
    return DEEPER + (SHALLOW - DEEPER) * (along + FLOOD) / (2.0 * FLOOD)


def wander(at: float, turn: float) -> float:
    return 0.35 * math.sin(0.9 * at + turn) + 0.18 * math.sin(2.1 * at + 2.0 * turn)


def flooded(made: Maker, columns, near, far, top, shores) -> None:
    grid = []
    for x in columns:
        a, b = near(x), far(x)
        rim = min(SHORE, (b - a) / 3.0)
        rows = [a, a + rim, *np.linspace(a + rim, b - rim, 7)[1:-1], b - rim, b]
        tall = [0.0 if (k == 0 and shores[0](x)) or (k == len(rows) - 1 and shores[1](x)) else top(x) for k in range(len(rows))]
        grid.append([(x, h, z) for h, z in zip(tall, rows, strict=True)])
    looks = [[(unit((made.rng.uniform(-0.035, 0.035), 1.0, made.rng.uniform(-0.035, 0.035))), made.rng.choice(MURK)) for _ in line] for line in grid]
    for i, j in ((i, j) for i in range(len(grid) - 1) for j in range(len(grid[0]) - 1)):
        ring = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
        made.smooth([grid[a][b] for a, b in ring], [looks[a][b][0] for a, b in ring], [looks[a][b][1] for a, b in ring])
    rims = [(grid[0], (-1.0, 0.0, 0.0)), (grid[-1], (1.0, 0.0, 0.0)), ([line[0] for line in grid], (0.0, 0.0, -1.0)), ([line[-1] for line in grid], (0.0, 0.0, 1.0))]
    for line, out in rims:
        for p, q in pairwise(line):
            if min(p[1], q[1]) > 0.0:
                made.patch([(p[0], 0.0, p[2]), (q[0], 0.0, q[2]), q, p], out, MURK[1])


def always(_at: float) -> bool:
    return True


def never(_at: float) -> bool:
    return False


def flood(name: str, top) -> Maker:
    made = Maker(name)
    flooded(made, np.linspace(-FLOOD, FLOOD, 9), lambda x: -FLOOD, lambda x: FLOOD, top, (never, never))
    return made


def shored(name: str, top, dry: float) -> Maker:
    made = Maker(name)
    flooded(made, np.linspace(-FLOOD, FLOOD, 15), lambda x: dry + wander(x, 0.6), lambda x: FLOOD, top, (always, never))
    return made


def banked(name: str) -> Maker:
    made = Maker(name)

    def far(x):
        if x > -1.0 or x < -7.5:
            return FLOOD
        if x < -6.5:
            return 0.3 + (FLOOD - 0.3) * (-6.5 - x)
        return 0.3 + wander(x, 0.6) if x < -3.0 else 0.3 + (FLOOD - 0.3) * (x + 3.0) / 2.0

    flooded(made, [-FLOOD, -7.5, -7.2, -6.85, -6.5, *np.linspace(-5.8, -3.0, 5), -2.5, -2.0, -1.5, -1.0, *np.linspace(0.5, FLOOD, 6)], lambda x: -FLOOD, far, level, (never, lambda x: -7.5 < x < -1.0))
    return made


def tongue(name: str) -> Maker:
    made = Maker(name)

    def near(x):
        return -FLOOD + 3.7 * min(max((6.2 - abs(x)) / 1.6, 0.0), 1.0) + (wander(x, 0.6) if abs(x) < 5.0 else 0.0)

    columns = [-FLOOD, -7.1, -6.2, -5.4, -4.6, *np.linspace(-3.6, 3.6, 7), 4.6, 5.4, 6.2, 7.1, FLOOD]
    flooded(made, columns, near, lambda x: FLOOD, level, (lambda x: abs(x) < 6.2, never))
    return made


def thinning(along: float) -> float:
    return SHALLOW * min((FLOOD - abs(along)) / 1.6, 1.0)


def sludge_stream(name: str) -> Maker:
    made = Maker(name)
    flooded(made, np.linspace(-FLOOD, FLOOD, 21), lambda x: 2.0 * wander(x * 0.7, 0.2) - 0.7, lambda x: 2.0 * wander(x * 0.7, 0.2) + 0.7 + 0.2 * math.sin(x), thinning, (always, always))
    return made


def seeping_pool(name: str) -> Maker:
    made = Maker(name)
    mouth, reach = 0.8, 4.2

    def near(x):
        rim = -2.6 * math.sqrt(max(1.0 - (x / reach) ** 2, 0.0)) - 0.2
        return -FLOOD if abs(x) <= mouth else rim

    columns = [-reach, -3.6, -2.8, -1.9, -mouth - 0.2, -mouth, 0.0, mouth, mouth + 0.2, 1.9, 2.8, 3.6, reach]
    flooded(made, columns, near, lambda x: 2.9 * math.sqrt(max(1.0 - (x / reach) ** 2, 0.0)) + 0.2 + 0.3 * wander(x, 1.0), level, (lambda x: abs(x) > mouth, always))
    return made


def sewer_landing(name: str) -> Maker:
    made = Maker(name)
    half, start, end, plank = LANDING_WIDE / 2, -1.8, 4.6, 0.32
    for x in (-half + 0.25, half - 0.25):
        made.block((x - 0.07, 0.0, start + 0.05), (x + 0.07, LANDING_HIGH - 0.03, end - 0.05), WEATHERED)
    for z in np.arange(start, end - plank / 2, plank):
        slip = made.rng.uniform(-0.05, 0.05)
        made.block((-half + slip, LANDING_HIGH - 0.03, z), (half + slip, LANDING_HIGH, z + plank - 0.02), WEATHERED, 0.2)
    return made


WATERS = {"tharbad-sewage-flood": lambda name: flood(name, level), "tharbad-sewage-flood-deep": lambda name: flood(name, deeper),
          "tharbad-sewage-slope": lambda name: flood(name, falling), "tharbad-sewage-shore": lambda name: shored(name, level, -6.4),
          "tharbad-sewage-shore-deep": lambda name: shored(name, deeper, -6.4), "tharbad-sewage-ledge": lambda name: shored(name, level, -4.0),
          "tharbad-sewage-bank": banked, "tharbad-sewage-tongue": tongue, "tharbad-sewage-stream": sludge_stream, "tharbad-sewage-pool": seeping_pool}
PARTS |= {**WATERS, "tharbad-sewer-landing": sewer_landing}


def mixed(a, b, share: float) -> tuple:
    return tuple(p + (q - p) * share for p, q in zip(a, b, strict=True))


def ripples(made: Maker, count: int, short: float, long: float):
    waves = [(made.rng.uniform(0.0, math.tau), math.tau / made.rng.uniform(short, long), made.rng.uniform(0.0, math.tau)) for _ in range(count)]
    return lambda x, y: sum(math.sin(pace * (x * math.cos(way) + y * math.sin(way)) + turn) for way, pace, turn in waves) / math.sqrt(count)


def above_nought(corners) -> list:
    ring = []
    for p, q in pairwise((*corners, corners[0])):
        if p[2] > 0.0:
            ring.append(p)
        if (p[2] > 0.0) != (q[2] > 0.0):
            ring.append((*mixed(p[:2], q[:2], p[2] / (p[2] - q[2])), 0.0))
    return ring


def painted(drawn) -> tuple:
    plain = np.asarray(drawn, float) / ROOM_TINT
    grey = float(plain @ LUMA)
    shown = np.clip(grey + (plain - grey) / ROOM_KEPT, 0.0, 1.0)
    return tuple(float(c) for c in np.where(shown <= 0.04045, shown / 12.92, ((shown + 0.055) / 1.055) ** 2.4))


def eased(share: float) -> float:
    share = min(max(share, 0.0), 1.0)
    return share * share * (3.0 - 2.0 * share)


def raised(stones, layer: float) -> list:
    back = min(stone[4] for stone in stones)
    return [(*stone[:4], stone[4] - back + layer, stone[5]) for stone in stones]


def soaked(made: Maker, stones, lobes, mould, dark: float = SOAKED, green: float = 0.8, flecked: int = FLECKS) -> None:
    edge, fine, hue = ripples(made, 9, 0.16, 0.7), ripples(made, 7, 0.08, 0.2), ripples(made, 5, 0.1, 0.4)

    def near(spots, x, y):
        return sum(math.exp(-(((x - a) / wide) ** 2) - ((y - b) / high) ** 2) for a, b, wide, high in spots)

    for x0, x1, y0, y1, z, own in raised(stones, 0.003):
        bias = made.rng.uniform(-0.07, 0.07)

        def strength(x, y, bias=bias):
            return near(lobes, x, y) * (1.0 + 0.45 * edge(x, y) + 0.3 * fine(x, y)) - PATCH_SEEN + bias

        def tone(x, y, much, own=own):
            deep = eased(much / SOAK_DEEP)
            wet = mixed(own, tuple(c * dark for c in own), deep)
            return painted(mixed(wet, MOULDED, green * deep * eased(near(mould, x, y) * (1.0 + 0.6 * hue(x, y)) - 0.15)))

        columns, rows = (np.linspace(low, high, max(2, round((high - low) / SPOT)) + 1) for low, high in ((x0, x1), (y0, y1)))
        grid = []
        for y in rows:
            spots = [(x + made.rng.uniform(-0.3, 0.3) * SPOT * (x0 < x < x1), y + made.rng.uniform(-0.3, 0.3) * SPOT * (y0 < y < y1)) for x in columns]
            grid.append([(x, up, strength(x, up)) for x, up in spots])
        for low, high in pairwise(grid):
            for corners in (ring for a, b, c, d in zip(low, low[1:], high[1:], high, strict=False) for ring in ((a, b, c), (a, c, d))):
                ring = above_nought(corners)
                if len(ring) > 2:
                    made.smooth([(x, y, z) for x, y, _much in ring], [(0.0, 0.0, 1.0)] * len(ring), [tone(*spot) for spot in ring])
        flecks = []
        for _ in range(round(flecked * (x1 - x0) * (y1 - y0))):
            x, y, size = made.rng.uniform(x0 + 0.05, x1 - 0.05), made.rng.uniform(y0 + 0.05, y1 - 0.05), made.rng.uniform(0.018, 0.042)
            if not -0.3 < strength(x, y) < -0.09 or any(math.dist((x, y), at) < 1.15 * (size + wide) for at, wide in flecks):
                continue
            ring = [(x + size * far * math.cos(k * math.tau / 5), y + size * far * math.sin(k * math.tau / 5), z) for k in range(5) for far in (made.rng.uniform(0.5, 1.15),)]
            if any(strength(*at[:2]) > -0.03 for at in ring):
                continue
            flecks.append(((x, y), size))
            heart = painted(mixed(own, tuple(c * dark for c in own), made.rng.uniform(0.3, 0.6)))
            for p, q in pairwise((*ring, ring[0])):
                made.smooth([(x, y, z), p, q], [(0.0, 0.0, 1.0)] * 3, [heart, painted(own), painted(own)])


def within(a, b, stone) -> tuple | None:
    start, stop = 0.0, 1.0
    for axis in (0, 1):
        low, high, way = stone[2 * axis], stone[2 * axis + 1], b[axis] - a[axis]
        if abs(way) < 1e-9:
            if not low <= a[axis] <= high:
                return None
            continue
        near, far = sorted(((low - a[axis]) / way, (high - a[axis]) / way))
        start, stop = max(start, near), min(stop, far)
    return (start, stop) if stop - start > 0.02 else None


def crack(made: Maker, stones, points, wide: float, layer: float) -> None:
    spots = [np.array(points[0], float)]
    for a, b in pairwise(np.array(points, float)):
        pieces = max(2, round(np.linalg.norm(b - a) / 0.07))
        across = np.array((a[1] - b[1], b[0] - a[0])) / np.linalg.norm(b - a)
        spots += [a + (b - a) * k / pieces + across * (made.rng.uniform(-0.016, 0.016) if k < pieces else 0.0) for k in range(1, pieces + 1)]
    rims = []
    for k in range(len(spots)):
        way = spots[min(k + 1, len(spots) - 1)] - spots[max(k - 1, 0)]
        rims.append(np.array((-way[1], way[0])) / np.linalg.norm(way) * wide / 2 * (1.0 - 0.8 * k / (len(spots) - 1)) * made.rng.uniform(0.6, 1.25))
    for (a, p), (b, q) in pairwise(zip(spots, rims, strict=True)):
        for stone in raised(stones, layer):
            part = within(a, b, stone)
            if part:
                (c, r), (d, s) = ((a + (b - a) * share, p + (q - p) * share) for share in part)
                made.patch([(*at, stone[4]) for at in (c - r, c + r, d + s, d - s)], (0.0, 0.0, 1.0), painted(CRACKED))


def weep(made: Maker, stones, x: float, top: float, foot: float, wide: float, layer: float) -> None:
    sway, thin = ripples(made, 3, 0.5, 1.6), ripples(made, 4, 0.16, 0.6)

    def across(y, stone):
        down = (top - y) / (top - foot)
        much = min(1.0, 0.45 + 7.0 * down) * (1.0 - down ** 1.6) + (0.12 + 0.5 * down) * thin(7.0, y) - 0.25 * down
        half, heart = wide / 2 * min(max(much, 0.0), 1.1), x + 0.035 * down * sway(0.0, y)
        dark = tuple(c * (1.0 - (1.0 - WEPT) * eased(1.6 * much)) for c in stone[5])
        return [((min(max(heart + half * share, stone[0]), stone[1]), y, stone[4]), painted(stone[5] if abs(share) == 1.0 else dark)) for share in (-1.0, -0.25, 0.3, 1.0)]

    for stone in raised(stones, layer):
        high, low = min(top, stone[3]), max(foot, stone[2])
        if high - low < 0.03 or not stone[0] < x < stone[1]:
            continue
        rows = [across(y, stone) for y in np.linspace(high, low, max(2, round((high - low) / 0.085)) + 1)]
        for above, below in pairwise(rows):
            for k in range(3):
                ring = [above[k], above[k + 1], below[k + 1], below[k]]
                spots = [at for n, at in enumerate(ring) if all(math.dist(at[0], other[0]) > 1e-4 for other in ring[:n])]
                if len(spots) > 2:
                    made.smooth([at for at, _tone in spots], [(0.0, 0.0, 1.0)] * len(spots), [tone for _at, tone in spots])


def settled(made: Maker) -> Maker:
    rows = np.array(made.shape.rows)[:, :2]
    low, high = rows.min(axis=0), rows.max(axis=0)
    made.shape.rows = [(row[0] - (low[0] + high[0]) / 2, row[1] - low[1], *row[2:]) for row in made.shape.rows]
    return made


def cracked_damp(name: str, stones, wet, mould, cracks) -> Maker:
    made = Maker(name)
    soaked(made, stones, wet, mould)
    for k, (points, wide) in enumerate(cracks):
        crack(made, stones, points, wide, 0.006 + 0.0005 * k)
    return settled(made)


def mouldy(name: str, stones, lobes) -> Maker:
    made = Maker(name)
    soaked(made, stones, lobes, lobes, MOULD_DARK, MOULD_GREEN, MOULD_FLECKS)
    return settled(made)


def seepage(name: str, stones, cracks, runs) -> Maker:
    made = Maker(name)
    for k, run in enumerate(runs):
        weep(made, stones, *run, 0.003 + 0.0005 * k)
    for k, (points, wide) in enumerate(cracks):
        crack(made, stones, points, wide, 0.005 + 0.0005 * k)
    return settled(made)


LOW_STONES = (
    (4.02, 4.82, 0.82, 1.37, 0.475, (0.531, 0.483, 0.414)),
    (4.9, 5.83, 0.82, 1.36, 0.482, (0.448, 0.41, 0.356)),
    (5.9, 7.24, 0.83, 1.37, 0.484, (0.464, 0.429, 0.376)),
    (4, 5.45, 1.44, 2.05, 0.483, (0.428, 0.394, 0.345)),
    (5.53, 6.81, 1.43, 2.07, 0.479, (0.531, 0.483, 0.414)),
    (6.88, 7.99, 1.45, 2.06, 0.474, (0.435, 0.402, 0.352)),
    (4, 4.43, 2.14, 2.6, 0.475, (0.525, 0.477, 0.41)),
    (4.51, 5.89, 2.14, 2.62, 0.476, (0.52, 0.477, 0.414)),
    (5.97, 7.29, 2.15, 2.61, 0.488, (0.455, 0.419, 0.369)),
)
TALL_STONES = (
    (8.9, 9.83, 0.82, 1.36, 0.493, (0.448, 0.41, 0.356)),
    (9.9, 11.23, 0.83, 1.37, 0.495, (0.464, 0.429, 0.376)),
    (11.33, 12.01, 0.82, 1.36, 0.485, (0.531, 0.483, 0.414)),
    (9.53, 10.81, 1.43, 2.07, 0.49, (0.531, 0.483, 0.414)),
    (10.88, 11.99, 1.45, 2.06, 0.485, (0.435, 0.402, 0.352)),
    (8.5, 9.89, 2.14, 2.62, 0.487, (0.52, 0.477, 0.414)),
    (9.97, 11.29, 2.15, 2.61, 0.498, (0.455, 0.419, 0.369)),
    (11.37, 12.01, 2.13, 2.61, 0.485, (0.525, 0.477, 0.41)),
    (9.24, 10.45, 2.69, 3.21, 0.486, (0.534, 0.487, 0.421)),
    (10.52, 12.01, 2.68, 3.22, 0.483, (0.538, 0.491, 0.423)),
    (8.64, 9.96, 3.29, 3.71, 0.488, (0.529, 0.479, 0.408)),
    (10.04, 11.25, 3.29, 3.72, 0.495, (0.507, 0.466, 0.405)),
    (11.33, 12.02, 3.29, 3.72, 0.485, (0.549, 0.495, 0.419)),
)
WIDE_STONES = (
    (8.02, 8.82, 0.82, 1.37, 0.475, (0.531, 0.483, 0.414)),
    (8.9, 9.83, 0.82, 1.36, 0.482, (0.448, 0.41, 0.356)),
    (9.9, 11.23, 0.83, 1.37, 0.484, (0.464, 0.429, 0.376)),
    (8, 9.45, 1.44, 2.05, 0.483, (0.428, 0.394, 0.345)),
    (9.53, 10.81, 1.43, 2.07, 0.479, (0.531, 0.483, 0.414)),
    (10.88, 11.99, 1.45, 2.06, 0.474, (0.435, 0.402, 0.352)),
    (8, 8.43, 2.14, 2.6, 0.475, (0.525, 0.477, 0.41)),
    (8.5, 9.89, 2.14, 2.62, 0.476, (0.52, 0.477, 0.414)),
    (9.97, 11.29, 2.15, 2.61, 0.488, (0.455, 0.419, 0.369)),
)
FORKED_STONES = (
    (3.61, 4.02, 1.01, 1.43, 0.48, (0.488, 0.452, 0.398)),
    (4, 4.52, 1.01, 1.43, 0.467, (0.542, 0.499, 0.432)),
    (3.02, 4.02, 1.47, 1.91, 0.481, (0.514, 0.476, 0.422)),
    (4.03, 5.01, 1.47, 1.9, 0.469, (0.571, 0.517, 0.44)),
    (3.51, 4.02, 1.94, 2.36, 0.481, (0.533, 0.48, 0.412)),
    (4.02, 4.46, 1.94, 2.36, 0.47, (0.566, 0.517, 0.444)),
    (3.08, 4.02, 2.4, 2.83, 0.485, (0.519, 0.467, 0.4)),
    (4.03, 5, 2.4, 2.83, 0.471, (0.525, 0.486, 0.426)),
)
SINGLE_STONES = (
    (12.95, 13.98, 0.54, 0.97, 0.481, (0.48, 0.446, 0.392)),
    (14.01, 14.93, 0.54, 0.97, 0.478, (0.475, 0.439, 0.385)),
    (13.57, 14.48, 1.01, 1.43, 0.48, (0.477, 0.437, 0.38)),
    (13.01, 13.93, 1.47, 1.9, 0.479, (0.516, 0.462, 0.389)),
    (13.96, 15, 1.46, 1.9, 0.479, (0.493, 0.439, 0.367)),
    (13.5, 14.45, 1.94, 2.36, 0.48, (0.511, 0.464, 0.396)),
    (12.96, 13.95, 2.4, 2.83, 0.478, (0.538, 0.481, 0.403)),
    (13.98, 15, 2.4, 2.84, 0.478, (0.52, 0.477, 0.412)),
)
ROW_STONES = (
    (9.57, 10.48, 1.01, 1.43, 0.47, (0.52, 0.477, 0.412)),
    (10.51, 11.56, 1.01, 1.43, 0.472, (0.542, 0.49, 0.416)),
    (9.01, 9.93, 1.47, 1.9, 0.469, (0.562, 0.504, 0.422)),
    (9.96, 11, 1.46, 1.9, 0.47, (0.537, 0.479, 0.398)),
    (9.5, 10.45, 1.94, 2.36, 0.471, (0.557, 0.506, 0.43)),
    (10.48, 11.49, 1.94, 2.36, 0.468, (0.557, 0.506, 0.428)),
    (8.96, 9.95, 2.4, 2.83, 0.468, (0.586, 0.524, 0.438)),
    (9.98, 11, 2.4, 2.84, 0.468, (0.566, 0.519, 0.448)),
)
SPREAD_STONES = (
    (0.5, 1.53, 1.01, 1.43, 0.144, (0.493, 0.458, 0.41)),
    (1.57, 2.48, 1.01, 1.43, 0.143, (0.5, 0.46, 0.408)),
    (2.51, 3.56, 1.01, 1.43, 0.144, (0.521, 0.473, 0.412)),
    (1.01, 1.93, 1.47, 1.9, 0.143, (0.54, 0.487, 0.418)),
    (1.96, 3, 1.46, 1.9, 0.143, (0.516, 0.463, 0.395)),
    (3.03, 3.96, 1.47, 1.9, 0.143, (0.519, 0.471, 0.408)),
    (0.53, 1.46, 1.94, 2.37, 0.146, (0.585, 0.53, 0.461)),
    (1.5, 2.45, 1.94, 2.36, 0.144, (0.535, 0.489, 0.426)),
    (2.48, 3.49, 1.94, 2.36, 0.143, (0.535, 0.489, 0.424)),
    (0.96, 1.95, 2.4, 2.83, 0.143, (0.564, 0.506, 0.433)),
    (1.98, 3, 2.4, 2.84, 0.143, (0.545, 0.502, 0.443)),
    (3.03, 3.96, 2.4, 2.83, 0.144, (0.535, 0.489, 0.428)),
)
SCATTERED_STONES = (
    (8.42, 9.53, 1.01, 1.43, 0.144, (0.512, 0.474, 0.414)),
    (9.57, 10.48, 1.01, 1.43, 0.143, (0.52, 0.477, 0.412)),
    (10.51, 11.56, 1.01, 1.43, 0.144, (0.542, 0.49, 0.416)),
    (11.6, 11.96, 1.01, 1.43, 0.144, (0.569, 0.519, 0.446)),
    (9.01, 9.93, 1.47, 1.9, 0.143, (0.562, 0.504, 0.422)),
    (9.96, 11, 1.46, 1.9, 0.143, (0.537, 0.479, 0.398)),
    (11.03, 11.96, 1.47, 1.9, 0.143, (0.539, 0.488, 0.412)),
    (9.5, 10.45, 1.94, 2.36, 0.144, (0.557, 0.506, 0.43)),
    (10.48, 11.49, 1.94, 2.36, 0.143, (0.557, 0.506, 0.428)),
    (11.53, 11.96, 1.94, 2.36, 0.144, (0.512, 0.472, 0.41)),
)
CLIMBING_STONES = (
    (8.94, 9.97, 0.54, 0.97, 0.48, (0.48, 0.446, 0.392)),
    (10.01, 10.93, 0.54, 0.97, 0.478, (0.475, 0.439, 0.385)),
    (8.42, 9.53, 1.01, 1.43, 0.482, (0.471, 0.435, 0.381)),
    (9.57, 10.48, 1.01, 1.43, 0.48, (0.477, 0.437, 0.38)),
    (9.01, 9.93, 1.47, 1.9, 0.479, (0.516, 0.462, 0.389)),
    (9.96, 11, 1.46, 1.9, 0.479, (0.493, 0.439, 0.367)),
    (8.52, 9.46, 1.94, 2.37, 0.488, (0.558, 0.504, 0.428)),
    (9.5, 10.45, 1.94, 2.36, 0.481, (0.511, 0.464, 0.396)),
    (8.96, 9.95, 2.4, 2.83, 0.478, (0.538, 0.481, 0.403)),
    (9.98, 11, 2.4, 2.84, 0.478, (0.52, 0.477, 0.412)),
)
DAMPS = {
    "tharbad-damp-cracked-low": lambda name: cracked_damp(
        name, LOW_STONES, ((4.85, 1.2, 0.42, 0.28), (5.5, 1.35, 0.42, 0.42), (6.15, 1.08, 0.32, 0.22), (5.75, 2.0, 0.26, 0.26)), ((4.95, 1.05, 0.2, 0.14), (5.35, 1.5, 0.18, 0.14)),
        ((((5.95, 2.07), (5.8, 1.75), (5.86, 1.43), (5.8, 1.36)), 0.011), (((5.45, 1.72), (5.1, 1.6), (4.85, 1.43)), 0.009), (((5.4, 1.36), (5.33, 1.1), (5.42, 0.82)), 0.008))),
    "tharbad-damp-cracked-tall": lambda name: cracked_damp(
        name, TALL_STONES, ((10.65, 2.85, 0.32, 0.38), (10.35, 2.05, 0.26, 0.42), (10.95, 2.4, 0.2, 0.26), (10.5, 1.45, 0.36, 0.26)), ((10.5, 1.5, 0.2, 0.13), (10.9, 2.45, 0.1, 0.13)),
        ((((10.49, 2.68), (10.62, 2.35), (10.48, 2.1), (10.38, 1.75), (10.45, 1.43)), 0.011), (((10.86, 2.07), (10.95, 2.4), (10.85, 2.65), (10.98, 2.95)), 0.009))),
    "tharbad-damp-cracked-wide": lambda name: cracked_damp(
        name, WIDE_STONES, ((8.5, 1.8, 0.32, 0.26), (9.1, 1.68, 0.36, 0.3), (9.8, 1.95, 0.32, 0.32), (10.4, 1.62, 0.36, 0.2), (9.55, 1.2, 0.26, 0.15)), ((10.3, 1.6, 0.18, 0.11), (9.05, 1.6, 0.14, 0.12)),
        ((((9.45, 1.8), (9.1, 1.7), (8.86, 1.43)), 0.011), (((9.48, 1.36), (9.55, 1.1)), 0.008), (((9.53, 1.85), (9.75, 1.98), (9.93, 2.07), (10.02, 2.3)), 0.009))),
    "tharbad-mould-spread": lambda name: mouldy(
        name, SPREAD_STONES, ((1.84, 1.78, 0.2, 0.16), (2.16, 1.98, 0.2, 0.14), (2.5, 2.26, 0.24, 0.15), (2.62, 1.64, 0.13, 0.1), (3.06, 2.02, 0.16, 0.12), (2.96, 2.5, 0.14, 0.1), (1.82, 2.46, 0.1, 0.09))),
    "tharbad-mould-climbing": lambda name: mouldy(
        name, CLIMBING_STONES, ((9.72, 1.2, 0.15, 0.13), (10.08, 1.36, 0.14, 0.13), (9.84, 1.66, 0.19, 0.14), (10.24, 1.78, 0.1, 0.11), (9.98, 2.12, 0.18, 0.13), (10.24, 2.5, 0.1, 0.1))),
    "tharbad-mould-scattered": lambda name: mouldy(
        name, SCATTERED_STONES, ((9.84, 1.36, 0.16, 0.13), (10.2, 1.76, 0.2, 0.15), (10.62, 1.3, 0.18, 0.11), (10.8, 1.86, 0.17, 0.14), (11.26, 1.56, 0.15, 0.17), (9.74, 1.94, 0.1, 0.08)))}
SEEPAGES = {
    "tharbad-seepage-forked": lambda name: seepage(
        name, FORKED_STONES, ((((3.5, 2.68), (3.76, 2.79), (3.98, 2.72), (4.28, 2.83)), 0.01), (((3.98, 2.73), (4.1, 2.55), (4.13, 2.41)), 0.008)), ((3.78, 2.78, 1.08, 0.12), (4.14, 2.44, 1.55, 0.08))),
    "tharbad-seepage-single": lambda name: seepage(
        name, SINGLE_STONES, ((((14.2, 2.83), (14.08, 2.6), (14.11, 2.4), (13.9, 2.02), (13.86, 1.94)), 0.011), (((14.07, 2.55), (13.98, 2.6)), 0.007)), ((14.09, 2.58, 0.72, 0.14), (13.85, 1.98, 1.25, 0.06))),
    "tharbad-seepage-row": lambda name: seepage(
        name, ROW_STONES, ((((9.62, 2.83), (9.88, 2.73), (10.27, 2.8), (10.63, 2.7), (10.86, 2.73)), 0.01), (((9.88, 2.73), (9.83, 2.5)), 0.007)),
        ((9.83, 2.52, 1.62, 0.08), (10.28, 2.79, 1.2, 0.12), (10.68, 2.7, 1.96, 0.07)))}
PARTS |= {**DAMPS, **SEEPAGES}


def hull(points) -> list:
    spots, faces = np.asarray(points, float), []
    for ids in combinations(range(len(spots)), 3):
        a, b, c = spots[list(ids)]
        out = np.cross(b - a, c - a)
        long = np.linalg.norm(out)
        if long < 1e-9:
            continue
        sides = (spots - a) @ (out / long)
        if sides.max() < 1e-7:
            faces.append((spots[list(ids)], out))
        elif sides.min() > -1e-7:
            faces.append((spots[list(ids)], -out))
    return faces


def stepped(tone, by: float) -> tuple:
    return tuple(c * round(by * 16) / 16 for c in tone)


def rock(made: Maker, at, size, tone, turn=0.0, lean=0.0, broken=0.28) -> None:
    corners = [np.array((x, y, z)) * [1.0 - made.rng.uniform(0.0, broken) for _ in range(3)] for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
    bulges = [np.eye(3)[axis] * way * made.rng.uniform(0.5, 0.56) + [made.rng.uniform(-0.12, 0.12) for _ in range(3)] for axis in range(3) for way in (-1, 1)]
    spots = np.array([*corners, *bulges]) * np.asarray(size, float)
    cos, sin = math.cos(lean), math.sin(lean)
    spots = spots @ np.array(((cos, sin, 0.0), (-sin, cos, 0.0), (0.0, 0.0, 1.0)))
    cos, sin = math.cos(turn), math.sin(turn)
    spots = spots @ np.array(((cos, 0.0, -sin), (0.0, 1.0, 0.0), (sin, 0.0, cos))) + np.asarray(at, float)
    for face, out in hull(spots):
        made.patch(face, out, stepped(tone, made.rng.uniform(0.8, 1.05) + 0.16 * float(unit(out)[1])))


def broken_beam(made: Maker, a, b, wide, tone=WEATHERED) -> None:
    a, b = np.asarray(a, float), np.asarray(b, float)
    made.beam(a, b, wide, tone, 4)
    way = unit(b - a)
    side = unit(np.cross(way, (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)))
    lift = np.cross(way, side)
    for _ in range(5):
        foot = b + (side * made.rng.uniform(-0.6, 0.6) + lift * made.rng.uniform(-0.6, 0.6)) * wide
        made.beam(foot - way * 0.05, foot + way * made.rng.uniform(0.12, 0.34), wide * made.rng.uniform(0.14, 0.26), SPLINTERED, 3)


SPLINTERED, PACKED, FALLEN = (0.3, 0.215, 0.13), (0.125, 0.092, 0.06), (0.25, 0.24, 0.22)
SHAFT, CHUTE_FALL, CHUTE_DEEP, THROAT = 0.69, 2.3, 4.0, 0.09
CHUTE_WATER, CHUTE_FOAM, CHUTE_DARK = (0.07, 0.1, 0.095), (0.42, 0.46, 0.43), (0.006, 0.009, 0.009)
SPRING, END_WIDE, END_SHEET, END_OVER = 4.15, 7.7, 8.0, 0.12
OVER_FLOOR = 0.025


def chute_water(name: str) -> Maker:
    made = Maker(name)
    turns, shares = np.linspace(0.0, math.tau, 65), np.linspace(0.0, 1.0, 11)

    def spot(turn, share):
        reach = SHAFT / max(abs(math.cos(turn)), abs(math.sin(turn)))
        r = THROAT + (reach - THROAT) * share
        ripple = 0.03 * math.sin(5.0 * turn + 9.0 * share) * math.sin(math.pi * share)
        return np.array((r * math.cos(turn), -CHUTE_FALL * turn / math.tau - 0.35 * (1.0 - share) ** 2 + ripple, -r * math.sin(turn)))

    def look(turn, share):
        crest = max(0.0, math.sin(3.0 * turn + 7.0 * share)) ** 2
        foam = round(4.0 * crest * share ** 0.5 * (1.0 - 0.45 * turn / math.tau)) / 4.0
        dark = round(6.0 * max(0.0, 1.0 - 1.5 * share) + 1.5 * turn / math.tau) / 7.5
        return mixed(mixed(CHUTE_WATER, CHUTE_FOAM, 0.8 * foam), CHUTE_DARK, dark)

    def out(turn, share):
        along, across = spot(turn + 0.01, share) - spot(turn - 0.01, share), spot(turn, share + 0.01) - spot(turn, share - 0.01)
        way = np.cross(along, across)
        return way if way[1] > 0.0 else -way

    for a, b in pairwise(turns):
        for s, t in pairwise(shares):
            ring = [(a, s), (b, s), (b, t), (a, t)]
            made.smooth([spot(*each) for each in ring], [out(*each) for each in ring], [look(*each) for each in ring])
        way = (-math.cos((a + b) / 2), 0.0, math.sin((a + b) / 2))
        high, low = spot(a, 0.0), spot(b, 0.0)
        made.patch([high, low, (low[0], -CHUTE_DEEP, low[2]), (high[0], -CHUTE_DEEP, high[2])], way, CHUTE_DARK)
    for s, t in pairwise(shares):
        marks = np.linspace(0.0, 1.0, 5)
        for u, v in pairwise(marks):
            ring = [mixed(spot(0.0, share), spot(math.tau, share), fall) for share, fall in ((s, u), (t, u), (t, v), (s, v))]
            strand = CHUTE_FOAM if made.rng.random() < 0.35 * t else CHUTE_WATER
            made.patch(ring, (0.0, 0.0, 1.0), mixed(strand, CHUTE_DARK, 0.25 * round(4 * max(0.0, 0.8 * u + 0.5 - s))))
    return made


def chute_lip(name: str) -> Maker:
    made = Maker(name)
    rng = made.rng
    for side in ("north", "west", "south"):
        for k in range(4):
            along, deep = -0.93 + 0.62 * k + rng.uniform(-0.07, 0.07), rng.uniform(0.42, 0.85)
            back = {"north": 0.22, "west": 0.3, "south": 0.06}[side]
            high = 0.24 + back * rng.uniform(0.2, 1.0) + (0.2 if side != "south" and k == 1 else 0.0)
            middle = SHAFT - 0.06 + deep / 2
            at = {"north": (along, -middle), "south": (along, middle), "west": (-middle, along)}[side]
            turn = (0.0 if side != "west" else math.pi / 2) + rng.uniform(-0.12, 0.12)
            rock(made, (at[0], high / 2 - 0.03, at[1]), (0.84, high, deep), stepped(FALLEN, rng.choice((0.82, 0.94, 1.06))), turn, rng.uniform(-0.12, 0.12), 0.34)
    for k in range(5):
        z = -0.92 + 0.46 * k + rng.uniform(-0.05, 0.05)
        rock(made, (SHAFT + 0.24 + rng.uniform(-0.02, 0.06), 0.03, z), (rng.uniform(0.42, 0.56), 0.14, 0.6), stepped(FALLEN, rng.choice((0.82, 0.94, 1.06))), rng.uniform(-0.2, 0.2), 0.0, 0.34)
    for k in range(9):
        turn = -1.35 + k * 0.34 + rng.uniform(-0.1, 0.1)
        marks = [np.array((r * math.cos(turn + bend), OVER_FLOOR, -r * math.sin(turn + bend))) for r, bend in ((1.05, 0.0), (1.4, rng.uniform(-0.1, 0.1)), (1.75, rng.uniform(-0.1, 0.1)), (rng.uniform(1.95, 2.4), 0.0))]
        across = np.array((math.sin(turn), 0.0, math.cos(turn)))
        for (p, wide), (q, thin) in pairwise(zip(marks, (0.035, 0.026, 0.016, 0.003), strict=True)):
            made.patch([p - across * wide, q - across * thin, q + across * thin, p + across * wide], (0.0, 1.0, 0.0), CHUTE_DARK)
    return made


def snagged_rocks(name: str) -> Maker:
    made = Maker(name)
    rng = made.rng
    tips = []
    for x, z, wide, high, lean in ((0.0, -0.1, 0.5, 0.86, 0.16), (-0.42, 0.06, 0.46, 0.58, -0.22), (0.4, 0.1, 0.42, 0.66, 0.26), (0.08, 0.38, 0.4, 0.34, 0.1), (-0.22, -0.36, 0.46, 0.44, -0.1), (0.52, -0.28, 0.34, 0.3, 0.0)):
        ring = [(x + wide * (0.42 + rng.uniform(0.0, 0.14)) * math.cos(math.tau * k / 6), rng.uniform(-0.03, 0.0), z + wide * (0.42 + rng.uniform(0.0, 0.14)) * math.sin(math.tau * k / 6)) for k in range(6)]
        waist = [(x + lean * high * 0.5 + wide * rng.uniform(0.24, 0.4) * math.cos(math.tau * (k + 0.4) / 5), high * rng.uniform(0.4, 0.62), z + wide * rng.uniform(0.24, 0.4) * math.sin(math.tau * (k + 0.4) / 5)) for k in range(5)]
        tip = np.array((x + lean * high, high, z))
        tips.append(tip)
        for face, out in hull([*ring, *waist, tip, tip + (0.05, -0.05, 0.03)]):
            made.patch(face, out, stepped(FALLEN, rng.uniform(0.78, 1.05) + 0.14 * float(unit(out)[1])))
    for tip, tone, wide, long, turn in ((tips[0], FADED, 0.17, 0.52, 0.5), (tips[1], (0.12, 0.13, 0.16), 0.13, 0.36, 2.2), (tips[2], (0.2, 0.085, 0.06), 0.15, 0.42, 1.2)):
        way, side = np.array((math.cos(turn), 0.0, math.sin(turn))), np.array((-math.sin(turn), 0.0, math.cos(turn)))
        lines = []
        for k, share in enumerate(np.linspace(-0.3, 1.0, 9)):
            heart = tip + way * (0.06 + 0.3 * share if share > 0.0 else 0.2 * share) + np.array((0.0, 0.035 - (long * share ** 1.4 if share > 0.0 else 0.35 * -share), 0.0))
            heart = heart + way * 0.025 * math.sin(4.0 * k)
            reach = wide * (0.62 + 0.38 * math.sin(math.pi * (k + 1) / 10)) * rng.uniform(0.8, 1.1)
            lines.append((heart - side * reach / 2, heart + side * reach / 2))
        for (a, b), (c, d) in pairwise(lines):
            shade = stepped(tone, rng.uniform(0.85, 1.12))
            out = np.cross(b - a, c - a)
            out = out if out @ (way + (0.0, 0.6, 0.0)) > 0.0 else -out
            made.patch([a, b, d, c], out, shade)
            made.patch([(a - unit(out) * 0.006), (b - unit(out) * 0.006), (d - unit(out) * 0.006), (c - unit(out) * 0.006)], -out, shade)
        a, b = lines[-1]
        for start, end, drop in ((0.0, 0.3, 0.12), (0.38, 0.6, 0.06), (0.68, 1.0, 0.16)):
            p, q = a + (b - a) * start, a + (b - a) * end
            low = (p + q) / 2 + np.array((0.0, -drop, 0.0)) + way * 0.015
            low[1] = max(low[1], 0.02)
            for look in (way, -way):
                made.patch([p, q, low], look + (0.0, 0.01, 0.0), tone)
    return made


def under_vault(x: float, rise: float) -> float:
    return SPRING + rise * math.cos(min(abs(x) / 8.0, 1.0) * math.pi / 2) ** 0.55 + END_OVER


def sealed(made: Maker, rise: float, foot: float, head: float, rough: float, tones) -> Callable:
    across, up = np.linspace(-END_SHEET, END_SHEET, 34), np.linspace(0.0, 1.0, 14)
    grid = [[(x, under_vault(x, rise) * s, foot + (head - foot) * s ** 0.75 + made.rng.uniform(-rough, rough)) for s in up] for x in across]
    for i, j in ((i, j) for i in range(len(across) - 1) for j in range(len(up) - 1)):
        a, b, c, d = grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]
        for face in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
            out = np.cross(np.subtract(face[1], face[0]), np.subtract(face[2], face[0]))
            made.patch(face, out if out[2] > 0.0 else -out, stepped(made.rng.choice(tones), made.rng.uniform(0.84, 1.1)))
    for p, q in pairwise([line[-1] for line in grid]):
        made.patch([p, q, (q[0], q[1], 0.0), (p[0], p[1], 0.0)], (0.0, 1.0, 0.0), tones[0])
        made.patch([(p[0], 0.0, 0.0), (q[0], 0.0, 0.0), (q[0], q[1], 0.0), (p[0], p[1], 0.0)], (0.0, 0.0, -1.0), tones[0])
    for line, way in ((grid[0], -1.0), (grid[-1], 1.0)):
        for p, q in pairwise(line):
            made.patch([(p[0], p[1], 0.0), p, q, (q[0], q[1], 0.0)], (way, 0.0, 0.0), tones[0])

    def surface(x, share):
        return np.array((x, under_vault(x, rise) * share, foot + (head - foot) * share ** 0.75))

    return surface


def packed_fall(name: str) -> Maker:
    made = Maker(name)
    rng = made.rng
    surface = sealed(made, 1.3, 2.1, 0.75, 0.1, (PACKED, PACKED, EARTH, (0.16, 0.122, 0.082)))
    for k in range(120):
        x, share = -7.2 + 14.4 * ((k * 0.618) % 1.0), min(0.96, 0.03 + 0.95 * ((k + 0.5) / 120) ** 1.25)
        size = rng.uniform(0.35, 1.15) * (1.15 - 0.45 * share)
        shape = (size * rng.uniform(0.9, 1.5), size * rng.uniform(0.55, 0.9), min(size * rng.uniform(0.7, 1.0), 0.8))
        at = surface(x, share)
        at[1] = min(max(at[1], shape[1] * 0.35), under_vault(x, 1.3) - 0.2)
        rock(made, at, shape, FALLEN, rng.uniform(-0.7, 0.7), rng.uniform(-0.4, 0.4))
    for x, share, dx, dy, long, wide in ((-5.4, 0.62, 0.55, -0.55, 1.9, 0.13), (-3.1, 0.3, -0.5, 0.42, 1.7, 0.12), (-1.5, 0.75, 0.35, -0.75, 2.3, 0.15), (0.9, 0.42, 0.8, 0.2, 2.0, 0.14),
                                         (2.4, 0.8, -0.6, -0.6, 2.2, 0.13), (4.1, 0.28, 0.45, 0.5, 1.8, 0.14), (5.7, 0.66, -0.45, -0.5, 1.9, 0.12)):
        way = unit((dx, dy, 0.5))
        start = surface(x, share) - way * 0.5
        broken_beam(made, start, start + way * long, wide)
    for a, b in (((-6.4, 4.3, 0.75), (-2.2, 2.5, 1.75)), ((6.6, 4.4, 0.7), (1.9, 3.1, 1.65)), ((-0.9, 0.6, 2.15), (2.9, 2.0, 1.85))):
        broken_beam(made, a, b, 0.16)
    return made


def blocked_end(name: str) -> Maker:
    made = Maker(name)
    rng = made.rng
    sealed(made, 1.0, 0.62, 0.42, 0.03, ((0.045, 0.043, 0.04),))
    low = 0.0
    for course, high in enumerate((1.55, 1.4, 1.3, 1.25)):
        marks = [-END_WIDE]
        while marks[-1] < END_WIDE - 0.1:
            step = rng.uniform(1.7, 2.7) * (0.75 if course == 0 and len(marks) == 1 else 1.0)
            marks.append(END_WIDE if marks[-1] + step > END_WIDE - 1.1 else marks[-1] + step)
        for a, b in pairwise(marks):
            x, top = (a + b) / 2, under_vault((a + b) / 2, 1.0)
            if low + 0.2 > top:
                continue
            deep = 1.5 - 0.17 * course + rng.uniform(-0.12, 0.12)
            tall = min(high, top - low) + 0.12
            grown, set_back = rng.uniform(1.02, 1.32), rng.uniform(-0.18, 0.22)
            shape = ((b - a) * rng.uniform(1.0, 1.22), tall * grown, deep)
            middle = max(low + tall / 2 + rng.uniform(-0.22, 0.22), shape[1] * 0.42)
            x = math.copysign(min(abs(x), 7.8 - shape[0] * 0.54), x)
            rock(made, (x, middle, max(0.2 + set_back, 0.12) + deep / 2), shape, stepped(FALLEN, rng.choice((0.75, 0.88, 1.0, 1.0, 1.12))), rng.uniform(-0.24, 0.24), rng.uniform(-0.17, 0.17), 0.26)
        low += high
    for k in range(16):
        x, size = -7.0 + 14.0 * k / 15 + rng.uniform(-0.3, 0.3), rng.uniform(0.2, 0.42)
        rock(made, (x, size * 0.3, rng.uniform(1.6, 1.85)), (size * 1.3, size * 0.8, size), FALLEN, rng.uniform(0.0, 3.0))
    return made


def blood_pool(name: str) -> Maker:
    made = Maker(name)
    rng, high = made.rng, 0.03
    rims = [1.0 + 0.14 * math.sin(3.0 * turn + 0.7) + 0.08 * math.sin(5.0 * turn) for turn in np.linspace(0.0, math.tau, 29)[:-1]]
    rings = []
    for share, tall in ((0.45, high), (0.86, high * 0.9), (1.0, 0.0)):
        rings.append([np.array((0.62 * share * rim * math.cos(math.tau * k / 28), tall, 0.52 * share * rim * math.sin(math.tau * k / 28))) for k, rim in enumerate(rims)])
    for k in range(28):
        n = (k + 1) % 28
        made.patch([(0.0, high, 0.0), rings[0][k], rings[0][n]], (0.0, 1.0, 0.0), POOLED[0])
        for ring, (inner, outer) in enumerate(pairwise(rings)):
            made.patch([inner[k], outer[k], outer[n], inner[n]], (0.0, 1.0, 0.0), POOLED[ring])
    for z, end, bend, wide in ((-0.22, -0.62, 0.05, 0.07), (0.02, 0.1, -0.06, 0.1), (0.26, 0.7, 0.04, 0.055)):
        marks = [(0.4 + 1.25 * s, z + (end - z) * s + bend * math.sin(math.tau * s), wide * (1.0 - 0.55 * s) * rng.uniform(0.85, 1.1)) for s in np.linspace(0.0, 1.0, 8)]
        for (x0, z0, w0), (x1, z1, w1) in pairwise(marks):
            for side in (-1, 1):
                made.patch([(x0, high * 0.8, z0), (x1, high * 0.8, z1), (x1, 0.0, z1 + side * w1), (x0, 0.0, z0 + side * w0)], (0.0, 1.0, 0.0), POOLED[1])
    return made


POOLED = ((0.13, 0.014, 0.012), (0.105, 0.013, 0.011))
CHUTES = {"tharbad-chute-water": chute_water, "tharbad-blood-pool": blood_pool}
WATERS |= CHUTES
PARTS |= {**CHUTES, "tharbad-chute-lip": chute_lip, "tharbad-snagged-rocks": snagged_rocks, "tharbad-packed-fall": packed_fall, "tharbad-blocked-end": blocked_end}


ROUND, LINED, RIM = 7.35, 6.8, 6.5
COVE = ((ROUND, LINED), (7.2, 6.92), (7.0, 7.1), (6.7, 7.35), (6.3, 7.6))
TUCKED = (ROUND + 0.05, LINED - 0.1)
OPENING, OPENING_HALF, OPENING_TOP = (-4.72, 5.05), 1.0, 7.8
ARCH_HALF, ARCH_FOOT, ARCH_CROWN, ARCH_BACK = 1.25, 2.0, 2.6, 7.6
CHAMBER, RECESS, NOOK = (0.36, 0.35, 0.325), (0.012, 0.012, 0.013), (0.34, 0.325, 0.29)
NOOK_REACH, NOOK_FOOT, NOOK_RISE = 7.4, 0.4, 2.8
MICA, MICA_JOINT = (0.33, 0.335, 0.345), (0.1, 0.1, 0.105)
FLECK = ((0.62, 0.64, 0.67), (0.47, 0.49, 0.52), (0.72, 0.72, 0.7))
BAND, BAND_FRONT, MICA_CEILING, MICA_FLOOR = (2.72, 4.09), 0.56, 4.08, 0.035


def chamber_tone(turn: float, y: float) -> tuple:
    return stepped(CHAMBER, 1.0 + 0.04 * math.sin(3.0 * turn + 0.7 * y))


def round_wall(name: str, pierced: bool) -> Maker:
    made = Maker(name)
    edge = math.asin(ARCH_HALF / ROUND)
    turns = [-math.pi / 4, *np.linspace(-math.pi / 4, -edge, 7)[1:], *np.linspace(-edge, edge, 13)[1:], *np.linspace(edge, math.pi / 4, 7)[1:]]

    def spot(turn, y, reach=ROUND):
        return np.array((reach * math.sin(turn), y, 8.0 - reach * math.cos(turn)))

    def inward(turn):
        return np.array((-math.sin(turn), 0.0, math.cos(turn)))

    def arch(turn):
        return ARCH_FOOT + (ARCH_CROWN - ARCH_FOOT) * math.sqrt(max(0.0, 1.0 - (spot(turn, 0.0)[0] / ARCH_HALF) ** 2))

    def sheet(a, b, low, high):
        made.smooth([spot(a, low[0]), spot(b, low[1]), spot(b, high), spot(a, high)], [inward(a), inward(b), inward(b), inward(a)],
                    [chamber_tone(a, low[0]), chamber_tone(b, low[1]), chamber_tone(b, high), chamber_tone(a, high)])

    for a, b in pairwise(turns):
        through = pierced and abs(a + b) / 2 < edge
        if not through:
            sheet(a, b, (0.0, 0.0), ARCH_FOOT)
        sheet(a, b, (arch(a), arch(b)) if through else (ARCH_FOOT, ARCH_FOOT), 2.8)
        for low, high in pairwise((2.8, 4.1, 5.4, LINED)):
            sheet(a, b, (low, low), high)
        if through:
            p, q = spot(a, arch(a)), spot(b, arch(b))
            made.patch([p, q, (q[0], q[1], 8.0 - ARCH_BACK), (p[0], p[1], 8.0 - ARCH_BACK)], (-(p + q)[0] * 0.3, -1.0, 0.0), stepped(CHAMBER, 0.75))
    if pierced:
        for way in (-1, 1):
            p = spot(way * edge, 0.0)
            made.patch([p, (p[0], ARCH_FOOT, p[2]), (p[0], ARCH_FOOT, 8.0 - ARCH_BACK), (p[0], 0.0, 8.0 - ARCH_BACK)], (-way, 0.0, 0.0), stepped(CHAMBER, 0.82))
    for way in (-1, 1):
        a, b = way * math.pi / 4, way * (math.pi / 4 + 0.03)
        made.patch([spot(a, 0.0), spot(b, 0.0, ROUND + 0.05), spot(b, LINED, ROUND + 0.05), spot(a, LINED)], inward(a), chamber_tone(a, 3.0))
    return made


def beyond(points: list, low, high) -> list:
    found, rest = [], [np.asarray(p, float) for p in points]
    for axis, way, bound in ((0, -1, low[0]), (0, 1, high[0]), (2, -1, low[1]), (2, 1, high[1])):
        sides: tuple[list, list] = ([], [])
        for p, q in zip(rest, rest[1:] + rest[:1], strict=True):
            s, t = (p[axis] - bound) * way, (q[axis] - bound) * way
            sides[0 if s >= 0.0 else 1].append(p)
            if s * t < 0.0:
                cut = p + (q - p) * (s / (s - t))
                sides[0].append(cut)
                sides[1].append(cut)
        if len(sides[0]) > 2:
            found.append(sides[0])
        rest = sides[1]
        if len(rest) < 3:
            break
    return found


def chamber_ceiling(name: str) -> Maker:
    made = Maker(name)
    turns = np.linspace(0.0, math.tau, 65)
    middle = np.array((OPENING[0], 8.0 - OPENING[1]))
    low, high = middle - OPENING_HALF, middle + OPENING_HALF

    def spot(turn, reach, y):
        return np.array((reach * math.cos(turn), y, 8.0 + reach * math.sin(turn)))

    def out(point):
        across = np.array((point[0], point[2] - 8.0))
        share = min(1.0, max(0.0, (ROUND - np.linalg.norm(across)) / (ROUND - COVE[-1][0]))) ** 0.6
        away = across / max(np.linalg.norm(across), 1e-6)
        return np.array((-away[0] * (1.0 - share), -share, -away[1] * (1.0 - share)))

    def lay(ring):
        for part in beyond(ring, low, high):
            made.smooth(part, [out(p) for p in part], [chamber_tone(math.atan2(p[2] - 8.0, p[0]), float(np.hypot(p[0], p[2] - 8.0))) for p in part])

    rings = [TUCKED, *COVE, (4.4, COVE[-1][1]), (2.2, COVE[-1][1])]
    for a, b in pairwise(turns):
        for (r0, y0), (r1, y1) in pairwise(rings):
            lay([spot(a, r0, y0), spot(b, r0, y0), spot(b, r1, y1), spot(a, r1, y1)])
        lay([spot(a, rings[-1][0], rings[-1][1]), spot(b, rings[-1][0], rings[-1][1]), (0.0, rings[-1][1], 8.0)])

    def lip(point):
        reach = math.hypot(point[0], point[1] - 8.0)
        return RIM if reach >= ROUND else float(np.interp(-reach, [-r for r, _ in COVE], [y for _, y in COVE])) - 0.03

    corners = [low, np.array((high[0], low[1])), high, np.array((low[0], high[1]))]
    for p, q in zip(corners, corners[1:] + corners[:1], strict=True):
        way = middle - (p + q) / 2
        for s, t in pairwise(np.linspace(0.0, 1.0, 17)):
            a, b = p + (q - p) * s, p + (q - p) * t
            made.patch([(a[0], lip(a), a[1]), (b[0], lip(b), b[1]), (b[0], OPENING_TOP, b[1]), (a[0], OPENING_TOP, a[1])], (way[0], 0.0, way[1]), stepped(CHAMBER, 0.5))
    made.patch([(p[0], OPENING_TOP, p[1]) for p in corners], (0.0, -1.0, 0.0), RECESS)
    return made


def plank(made: Maker, a, b, wide: float, thick: float, tone) -> None:
    a, b = np.asarray(a, float), np.asarray(b, float)
    way = unit(b - a)
    side = unit(np.cross((0.0, 0.0, 1.0), way)) * wide / 2
    front = np.array((0.0, 0.0, thick / 2))
    shade = stepped(tone, made.rng.uniform(0.75, 1.2))
    ends = [[p - side * s0, p + side * s1] for p, s0, s1 in ((a, 1.0, 1.0), (b, made.rng.uniform(0.7, 1.0), made.rng.uniform(0.7, 1.0)))]
    jag = [way * made.rng.uniform(-0.09, 0.04) for _ in range(3)]
    outline = [ends[0][0], ends[0][1], ends[1][1] + jag[0], (ends[1][0] + ends[1][1]) / 2 + jag[1], ends[1][0] + jag[2]]
    for sign in (1, -1):
        made.patch([p + front * sign for p in outline], front * sign, shade)
    heart = sum(outline) / len(outline)
    for p, q in zip(outline, outline[1:] + outline[:1], strict=True):
        out = np.cross(q - p, front)
        made.patch([p - front, q - front, q + front, p + front], out if out @ ((p + q) / 2 - heart) > 0.0 else -out, stepped(shade, 0.8))


def rough_boards(name: str) -> Maker:
    made = Maker(name)
    for x, wide, high, lean in ((-1.24, 0.24, 2.32, 0.02), (-0.98, 0.21, 2.5, -0.05), (-0.73, 0.23, 2.15, 0.04), (-0.53, 0.14, 1.72, -0.03)):
        plank(made, (x, 0.0, 0.8), (x + lean, high, 0.8), wide, 0.045, WEATHERED)
    plank(made, (-1.62, 2.2, 0.85), (1.6, 2.34, 0.85), 0.24, 0.045, WEATHERED)
    plank(made, (-1.58, 2.62, 0.9), (1.05, 2.4, 0.9), 0.19, 0.045, WEATHERED)
    plank(made, (-1.45, 0.72, 0.85), (-0.42, 0.95, 0.85), 0.18, 0.045, WEATHERED)
    for x, y, z in ((-1.24, 2.215, 0.885), (-0.98, 2.225, 0.885), (-0.73, 2.03, 0.835), (-1.24, 0.77, 0.885), (-0.98, 0.83, 0.885), (-0.73, 0.88, 0.885), (1.4, 2.33, 0.885), (-1.38, 2.6, 0.935)):
        made.beam((x, y, z - 0.03), (x, y, z), 0.014, IRON, 5)
    return made


def low_dome(name: str) -> Maker:
    made = Maker(name)
    turns, shares = np.linspace(0.0, math.tau, 65), (0.0, 0.2, 0.38, 0.54, 0.67, 0.78, 0.86, 0.92, 0.96, 0.985, 1.0)

    def spot(turn, share, y=None):
        reach = NOOK_REACH * share / (math.cos(turn) ** 4 + math.sin(turn) ** 4) ** 0.25
        return np.array((reach * math.cos(turn), NOOK_FOOT + NOOK_RISE * math.sqrt(max(0.0, 1.0 - share ** 3)) if y is None else y, 8.0 + reach * math.sin(turn)))

    def out(turn, share):
        if share < 0.01:
            return np.array((0.0, -1.0, 0.0))
        near = min(share, 0.995)
        way = np.cross(spot(turn + 0.01, near) - spot(turn - 0.01, near), spot(turn, near + 0.004) - spot(turn, near - 0.004))
        return way if way[1] < 0.0 else -way

    def tone(turn, share):
        return stepped(NOOK, 1.0 - 0.3 * share ** 6 + 0.04 * math.sin(4.0 * turn + 5.0 * share))

    for a, b in pairwise(turns):
        for s, t in pairwise(shares):
            ring = [(a, s), (a, t), (b, t)] if s == 0.0 else [(a, s), (a, t), (b, t), (b, s)]
            made.smooth([spot(*each) for each in ring], [out(*each) for each in ring], [tone(*each) for each in ring])
        half = (a + b) / 2
        made.patch([spot(a, 1.0, 0.0), spot(b, 1.0, 0.0), spot(b, 1.0), spot(a, 1.0)], (-math.cos(half), 0.0, -math.sin(half)), tone(a, 1.0))
    return made


def empty_bracket(name: str) -> Maker:
    made = Maker(name)
    made.block((-0.13, 0.0, -0.36), (0.13, 0.44, 0.0), STONE)
    made.block((-0.06, 0.03, -0.01), (0.06, 0.41, 0.018), IRON)
    for y in (0.08, 0.36):
        made.beam((0.0, y, 0.01), (0.0, y, 0.034), 0.02, IRON, 6)
    marks = [np.array((0.0, 0.14 + 0.1 * s ** 2, 0.01 + 0.24 * s)) for s in np.linspace(0.0, 1.0, 5)]
    for p, q in pairwise(marks):
        made.beam(p, q, 0.014, IRON, 6)
    made.beam((0.0, 0.32, 0.01), (0.0, 0.25, 0.23), 0.01, IRON, 6)
    for y, wide in ((0.25, 0.075), (0.38, 0.09)):
        ring = [np.array((wide * math.cos(math.tau * k / 10), y, 0.315 + wide * math.sin(math.tau * k / 10))) for k in range(11)]
        for p, q in pairwise(ring):
            made.beam(p, q, 0.011, IRON, 5)
    for k in range(4):
        turn = math.tau * (k + 0.5) / 4
        foot, head = [np.array((wide * math.cos(turn), y, 0.315 + wide * math.sin(turn))) for y, wide in ((0.25, 0.075), (0.43, 0.095))]
        made.beam(foot, head, 0.009, IRON, 5)
    return made


def ceiling_beads(name: str, spots) -> Maker:
    made = Maker(name)
    for x, z, wide in spots:
        rings = ((0.0, 0.12), (0.45, 0.12), (0.62, 0.45), (0.78, 0.95), (0.9, 0.85))
        high = 0.1 * (0.75 + wide * 8.0)
        for (s0, w0), (s1, w1) in pairwise(rings):
            for k in range(6):
                a, b = math.tau * k / 6, math.tau * (k + 1) / 6
                ring = [(a, s0, w0), (b, s0, w0), (b, s1, w1), (a, s1, w1)]
                made.smooth([(x + wide * w * math.cos(t), -high * s, z + wide * w * math.sin(t)) for t, s, w in ring],
                            [(math.cos(t), 0.4 - s, math.sin(t)) for t, s, _ in ring], [mixed(BEAD, BEAD_LIT, 0.5 * round(2 * s0))] * 2 + [mixed(BEAD, BEAD_LIT, 0.5 * round(2 * s1))] * 2)
        for k in range(6):
            a, b = math.tau * k / 6, math.tau * (k + 1) / 6
            made.smooth([(x + wide * 0.85 * math.cos(t), -high * 0.9, z + wide * 0.85 * math.sin(t)) for t in (a, b)] + [(x, -high, z)],
                        [(math.cos(a), -1.0, math.sin(a)), (math.cos(b), -1.0, math.sin(b)), (0.0, -1.0, 0.0)], [BEAD_LIT] * 3)
    return made


BEAD, BEAD_LIT = (0.2, 0.21, 0.21), (0.5, 0.54, 0.54)
MANY_BEADS = ((-0.12, 0.02, 0.022), (-0.03, -0.04, 0.03), (0.05, 0.035, 0.02), (0.11, -0.015, 0.027), (-0.075, -0.05, 0.016))
FEW_BEADS = ((-0.06, 0.02, 0.024), (0.05, -0.03, 0.018))


def slabs(made: Maker, wide: float, rows, spot, out, flecked: float) -> None:
    gap = 0.007

    def joint(left, low, right, high):
        made.patch([spot(x, y, -0.01) for x, y in ((left, low), (right, low), (right, high), (left, high))], out, MICA_JOINT)

    for y in rows:
        joint(-wide, y - gap, wide, y + gap)
    for row, (low, high) in enumerate(pairwise(rows)):
        marks = [-wide]
        while marks[-1] < wide - 0.01:
            step = made.rng.uniform(1.9, 2.8) * (0.55 if row % 2 and len(marks) == 1 else 1.0)
            marks.append(wide if marks[-1] + step > wide - 1.2 else marks[-1] + step)
        for x in marks:
            joint(x - gap, low + gap, x + gap, high - gap)
        for a, b in pairwise(marks):
            shade = stepped(MICA, made.rng.choice((0.9375, 1.0, 1.0, 1.0625)))
            made.patch([spot(x, y, 0.0) for x, y in ((a + gap, low + gap), (b - gap, low + gap), (b - gap, high - gap), (a + gap, high - gap))], out, shade)
            for _ in range(round((b - a) * (high - low) * flecked)):
                x, y, size, lean = made.rng.uniform(a + 0.05, b - 0.05), made.rng.uniform(low + 0.05, high - 0.05), made.rng.uniform(0.006, 0.014), made.rng.uniform(0.0, math.tau)
                made.patch([spot(x + size * math.cos(lean + turn), y + size * math.sin(lean + turn), 0.006) for turn in (0.0, 1.9, 4.1)], out, made.rng.choice(FLECK))


def mica_band(name: str) -> Maker:
    made = Maker(name)
    low, high = BAND
    slabs(made, 7.42, (low, high), lambda x, y, lift: (x, y, BAND_FRONT + lift), (0.0, 0.0, 1.0), 9.0)
    made.patch([(-7.44, low, BAND_FRONT), (7.44, low, BAND_FRONT), (7.44, low, 0.05), (-7.44, low, 0.05)], (0.0, -1.0, 0.0), stepped(MICA, 0.75))
    return made


def mica_ceiling(name: str) -> Maker:
    made = Maker(name)
    slabs(made, 7.44, np.linspace(-7.44, 7.44, 7), lambda x, z, lift: (x, MICA_CEILING - lift, 8.0 + z), (0.0, -1.0, 0.0), 4.0)
    return made


def mica_floor(name: str) -> Maker:
    made = Maker(name)
    slabs(made, 7.4, np.linspace(-7.4, 7.4, 7), lambda x, z, lift: (x, MICA_FLOOR + lift, z), (0.0, 1.0, 0.0), 4.0)
    for way in (-1, 1):
        made.patch([(-7.4, MICA_FLOOR, way * 7.4), (7.4, MICA_FLOOR, way * 7.4), (7.4, 0.0, way * 7.4), (-7.4, 0.0, way * 7.4)], (0.0, 0.0, way), MICA_JOINT)
        made.patch([(way * 7.4, MICA_FLOOR, -7.4), (way * 7.4, MICA_FLOOR, 7.4), (way * 7.4, 0.0, 7.4), (way * 7.4, 0.0, -7.4)], (way, 0.0, 0.0), MICA_JOINT)
    return made


BEADS = {"tharbad-ceiling-beads": lambda name: ceiling_beads(name, MANY_BEADS), "tharbad-ceiling-beads-few": lambda name: ceiling_beads(name, FEW_BEADS)}
SMOOTH = {"tharbad-mica-band": mica_band, "tharbad-mica-ceiling": mica_ceiling, "tharbad-mica-floor": mica_floor}
WATERS |= BEADS
PARTS |= {**BEADS, **SMOOTH, "tharbad-round-wall": lambda name: round_wall(name, False), "tharbad-round-wall-arched": lambda name: round_wall(name, True),
          "tharbad-chamber-ceiling": chamber_ceiling, "tharbad-rough-boards": rough_boards, "tharbad-low-dome": low_dome, "tharbad-empty-bracket": empty_bracket}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the single pieces that finish one room in Bree, Fornost or Tharbad (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, make in PARTS.items():
        made = make(name).shape
        data, = painted_levels([made])
        if name in WATERS or name in SEEPAGES:
            wet = Model(data)
            wet.doc["materials"][0]["pbrMetallicRoughness"]["roughnessFactor"] = GLOSS if name in WATERS else WEEP_GLOSS
            data = wet.packed()
        (out / f"{name}.glb").write_bytes(data)
        rows = np.array(made.rows)[:, :3]
        print(f"town_room_parts: {name} {len(made.faces)} triangles {json.dumps([np.round(rows.min(0), 3).tolist(), np.round(rows.max(0), 3).tolist()])} {len(data)} bytes")


if __name__ == "__main__":
    main()
