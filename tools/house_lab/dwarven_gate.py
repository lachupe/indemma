from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import ring_parts as R
from tools.house_lab.dwarven_parts import BRONZE, FINISH, IRON, STONE, face, join, lid

FRAME, LEAF = "great-gate", "great-gate-leaf"
HALF, HEAD = 1.8, 4.0
STEPS = ((3.4, 1.8), (3.7, 1.65), (4.0, 1.5))
LEAF_DEEP = 0.15
HALL_CORE, WALK_CORE = -0.42, 0.06
CROWN_HALL, CROWN_WALK = -0.34, 0.02
RIMMED = ((6.42, 7.66, 2.9), (7.82, 8.96, 2.2), (9.12, 10.06, 1.5), (10.22, 11.04, 0.8))
HALL, WALK = -0.5, 0.15
HIGH = 11.2
TIERS = ((4.0, 4.6, 2.7), (4.6, 4.9, 2.95), (4.9, 5.2, 3.2), (5.2, 6.4, 3.4), (6.4, 7.8, 2.9), (7.8, 9.1, 2.2), (9.1, 10.2, 1.5), (10.2, HIGH, 0.8))

GOLD, COPPER = (0.9, 0.9, 0.74), (0.74, 0.6, 0.56)
BLUE, DEEP_BLUE, GREEN, RED = (0.44, 0.54, 0.68), (0.27, 0.34, 0.47), (0.44, 0.56, 0.5), (0.6, 0.42, 0.37)


def toned(made, corners, tone, slot):
    before = len(made.rows)
    face(made, corners, 1.0, slot)
    if isinstance(tone, (int, float)):
        tone = (tone,) * 3
    for i in range(before, len(made.rows)):
        made.rows[i] = (*made.rows[i][:6], *tone, *made.rows[i][9:])


def cap(made, ring, tone, slot):
    if len(ring) == 4:
        toned(made, ring, tone, slot)
        return
    mid = np.mean(ring, axis=0)
    for a, b in pairwise([*ring, ring[0]]):
        toned(made, (mid, a, b), tone, slot)


def shaded(tone, by):
    return tuple(min(1.0, c * by) for c in ((tone,) * 3 if isinstance(tone, (int, float)) else tone))


def area(outline):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in pairwise([*outline, outline[0]]))


def prism(made, outline, back, front, tone, slot=STONE, chamfer=0.0):
    outline = list(outline) if area(outline) > 0 else list(outline)[::-1]
    sign = 1.0 if front > back else -1.0
    levels = [(back, outline)]
    if chamfer:
        xs, ys = sorted({p[0] for p in outline}), sorted({p[1] for p in outline})
        if len(outline) != 4 or len(xs) != 2 or len(ys) != 2:
            raise ValueError("only a rectangle is chamfered")
        inset = [(x + (chamfer if x == xs[0] else -chamfer), y + (chamfer if y == ys[0] else -chamfer)) for x, y in outline]
        levels += [(front - sign * chamfer, outline), (front, inset)]
    else:
        levels.append((front, outline))
    rings = [[(x, y, z) for x, y in ring] for z, ring in sorted(levels, key=lambda level: level[0])]
    for low, high in pairwise(rings):
        for i in range(len(low)):
            corners = (low[i - 1], low[i], high[i], high[i - 1])
            toned(made, corners, shaded(tone, 0.84), slot)
    cap(made, rings[0][::-1], tone, slot)
    cap(made, rings[-1], tone, slot)


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def block(made, x0, y0, x1, y1, back, front, tone, slot=STONE, chamfer=0.0):
    prism(made, rect(x0, y0, x1, y1), back, front, tone, slot, chamfer)


def pair(made, x0, y0, x1, y1, back, front, tone, slot=STONE, chamfer=0.0):
    block(made, x0, y0, x1, y1, back, front, tone, slot, chamfer)
    block(made, -x1, y0, -x0, y1, back, front, tone, slot, chamfer)


def lozenge(made, x, y, wide, tall, back, front, tone, slot=BRONZE):
    prism(made, [(x, y - tall), (x + wide, y), (x, y + tall), (x - wide, y)], back, front, tone, slot)


def bar(made, start, end, thick, back, front, tone, slot=BRONZE):
    a, b = np.array(start, float), np.array(end, float)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.array((-along[1], along[0])) * thick / 2
    prism(made, [tuple(a - side), tuple(b - side), tuple(b + side), tuple(a + side)], back, front, tone, slot)


def rune(made, x, y, tall, number, back, front, tone, slot=BRONZE):
    stem = tall * 0.11
    block(made, x - stem / 2, y - tall / 2, x + stem / 2, y + tall / 2, back, front, tone, slot)
    twigs = (((0.05, 1),), ((-0.2, 1),), ((0.25, -1),), ((0.05, 1), (-0.3, 1)), ((0.2, -1), (-0.15, 1)), ((0.3, 1), (0.0, -1)))[number % 6]
    hand = -1.0 if number % 5 in (2, 3) else 1.0
    lift = math.copysign(0.0015, front - back)
    for i, (height, rise) in enumerate(twigs):
        foot = (x + hand * stem * 0.2, y + height * tall)
        bar(made, foot, (x + hand * tall * 0.3, foot[1] + rise * tall * 0.2), stem * 0.85, back, front - lift * (i + 1), tone, slot)


def offset_width(y, out):
    return next((half + out for top, half in STEPS if y < top + out), 0.0)


def band(made, inner, outer, back, front, tone, slot, top_tone=None):
    cuts = sorted({0.0, *(top + inner for top, _ in STEPS), *(top + outer for top, _ in STEPS)})
    pieces = []
    for low, high in pairwise(cuts):
        middle = (low + high) / 2
        into, out = offset_width(middle, inner), offset_width(middle, outer)
        for x0, x1 in ([(-out, out)] if into == 0.0 else [(-out, -into), (into, out)]):
            joined = next((p for p in pieces if p[0] == x0 and p[2] == x1 and p[3] == low), None)
            if joined:
                joined[3] = high
            else:
                pieces.append([x0, low, x1, high])
    for x0, y0, x1, y1 in pieces:
        block(made, x0, y0, x1, y1, back, front, top_tone if top_tone is not None and y0 >= HEAD else tone, slot)


def core(made):
    low = 0.0
    for top, half in STEPS:
        pair(made, half, low, 2.7, top, HALL_CORE, WALK_CORE, 0.8)
        low = top
    for y0, y1, half in TIERS:
        deep = (HALL_CORE, WALK_CORE) if y1 <= 6.4 else (CROWN_HALL, CROWN_WALK)
        block(made, -half, y0, half, y1, *deep, 0.86 if y1 <= 6.4 else 0.76)
    for y0, y1, half in RIMMED:
        for plane, side in ((CROWN_HALL, -1), (CROWN_WALK, 1)):
            pair(made, half - 0.17, y0, half - 0.01, y1, plane, plane + side * 0.11, 0.95, STONE, 0.03)
            pair(made, half - 0.235, y0 + 0.08, half - 0.195, y1 - 0.05, plane, plane + side * 0.035, GOLD, BRONZE)
    for y0, y1, half in ((6.2, 6.42, 3.5), (7.66, 7.82, 3.0), (8.96, 9.12, 2.3), (10.06, 10.22, 1.6), (11.04, HIGH, 0.88)):
        block(made, -half, y0, half, y1, HALL + 0.012, WALK - 0.012, 1.0, STONE, 0.03)
        low = y0 < 6.3
        for back, front in ((HALL_CORE if low else CROWN_HALL, HALL + 0.004), (WALK_CORE if low else CROWN_WALK, WALK - 0.004)):
            block(made, -half + 0.06, y0 + 0.055, half - 0.06, y0 + 0.095, back, front, GOLD, BRONZE)


def threshold(made):
    for x, tone, slot in ((0.42, BLUE, STONE), (1.3, BLUE, STONE)):
        pair(made, x, 0.0, x + 0.05, 0.009, -0.485, 0.135, tone, slot)
    for z, number in ((-0.36, 0), (0.0, 1)):
        block(made, -1.72, 0.0, 1.72, 0.0075 + number * 0.0005, z, z + 0.03, GOLD, BRONZE)


def crown(made, side, plane, gems):
    def depth(out):
        return plane, plane + side * out

    y = 7.08
    for i, (wide, tone, slot) in enumerate(((0.92, 0.98, STONE), (0.78, GOLD, BRONZE), (0.64, 0.62, IRON), (0.5, COPPER, BRONZE),
                                             (0.36, 0.9, STONE), (0.22, gems, STONE))):
        lozenge(made, 0.0, y, wide, wide * 0.66 if i < 1 else wide * 0.7, *depth(0.035 + i * 0.008), tone, slot)
    for sign in (-1, 1):
        for dy, start, reach in ((0.0, 1.06, 2.5), (0.3, 0.86, 2.14), (-0.3, 0.86, 2.14)):
            x0, x1 = sorted((sign * start, sign * reach))
            block(made, x0, y + dy - 0.045, x1, y + dy + 0.045, *depth(0.05), GOLD, BRONZE)
            a, b = sorted((sign * (reach - 0.09), sign * reach))
            block(made, a, y + dy + 0.045, b, y + dy + 0.19, *depth(0.05), GOLD, BRONZE)
            a, b = sorted((sign * (reach - 0.26), sign * (reach - 0.09)))
            block(made, a, y + dy + 0.11, b, y + dy + 0.19, *depth(0.05), GOLD, BRONZE)
        lozenge(made, sign * 1.25, y, 0.13, 0.13, *depth(0.062), gems, STONE)
    for x, rows, half in ((0.0, 5, 0.74), (-1.3, 3, 0.52), (1.3, 3, 0.52)):
        for i in range(rows):
            wide = half - i * half / rows
            foot = 7.9 + i * 0.19
            block(made, x - wide, foot, x + wide, foot + 0.19, *depth(0.05 + i * 0.011), 0.98 if i == rows - 1 else gems, STONE, 0.012)
            block(made, x - wide, foot + 0.165, x + wide, foot + 0.19, *depth(0.062 + i * 0.011), GOLD, BRONZE)
    for x, size in ((0.0, 0.42), (-0.9, 0.24), (0.9, 0.24)):
        lozenge(made, x, 9.6, size, size, *depth(0.035), 0.98, STONE)
        lozenge(made, x, 9.6, size * 0.76, size * 0.76, *depth(0.047), GOLD)
        lozenge(made, x, 9.6, size * 0.45, size * 0.45, *depth(0.059), gems if x == 0 else COPPER, STONE if x == 0 else BRONZE)
    lozenge(made, 0.0, 10.64, 0.36, 0.34, *depth(0.035), GOLD)
    lozenge(made, 0.0, 10.64, 0.22, 0.2, *depth(0.05), 0.62, IRON)
    lozenge(made, 0.0, 10.64, 0.11, 0.1, *depth(0.064), gems, STONE)


def frieze(made, side, plane, ground):
    def depth(out):
        return plane, plane + side * out

    block(made, -3.16, 5.44, 3.16, 6.04, *depth(0.015), ground, IRON if side < 0 else STONE, 0.01)
    for i in range(22):
        rune(made, -2.73 + i * 0.26, 5.74, 0.38, i * 5 + (i // 4) + (side > 0) * 2, *depth(0.036), GOLD)
    for y in (5.34, 6.07):
        block(made, -3.34, y, 3.34, y + 0.05, *depth(0.045), GOLD, BRONZE)
    for sign in (-1, 1):
        lozenge(made, sign * 3.03, 5.74, 0.1, 0.17, *depth(0.05), COPPER)


def ores(made, side, plane):
    tones = ((GOLD, BRONZE), (BLUE, STONE), (COPPER, BRONZE), (GREEN, STONE), (RED, STONE))
    for i in range(-5, 6):
        tone, slot = tones[abs(i) % 5]
        x = i * 0.46
        lozenge(made, x, 4.82, 0.17, 0.17, plane, plane + side * 0.022, 0.66, IRON)
        lozenge(made, x, 4.82, 0.11, 0.11, plane, plane + side * 0.038, tone, slot)
    for y in (4.56, 5.08):
        block(made, -2.66, y, 2.66, y + 0.035, plane, plane + side * 0.03, GOLD, BRONZE)


def buttress(made, side, plane, front, gems):
    out = abs(front - plane)

    def depth(more):
        return plane, plane + side * more

    for x0, x1, y0, y1, less, tone, chamfer in ((2.76, 3.24, 0.0, 0.34, 0.0, 0.84, 0.02), (2.8, 3.2, 0.34, 0.56, 0.004, 0.94, 0.018),
                                                 (2.84, 3.16, 0.56, 3.96, 0.01, 0.74, 0.014), (2.8, 3.2, 3.96, 4.2, 0.006, 0.94, 0.018),
                                                 (2.76, 3.26, 4.2, 4.6, 0.002, 1.0, 0.02), (2.76, 3.2, 4.6, 4.9, 0.007, 0.9, 0.018),
                                                 (2.76, 3.42, 4.9, 5.2, 0.003, 0.96, 0.018)):
        pair(made, x0, y0, x1, y1, plane, plane + side * (out - less), tone, STONE, chamfer)
    for sign in (-1, 1):
        x = sign * 3.0
        block(made, x - 0.085, 0.72, x + 0.085, 3.82, *depth(out - 0.006), 0.55, IRON)
        for i in range(5):
            y = 1.02 + i * 0.62
            lozenge(made, x, y, 0.075, 0.24, *depth(out - 0.003), GOLD)
            lozenge(made, x, y, 0.038, 0.13, *depth(out - 0.001), gems, STONE)
        for y in (0.63, 3.88, 4.36):
            block(made, x - 0.15, y, x + 0.15, y + 0.04, *depth(out - 0.0015), GOLD, BRONZE)


def hall_face(made):
    plane = HALL_CORE
    for x0, x1, y0, y1, out, tone, chamfer in ((1.99, 2.69, 0.0, 0.3, 0.08, 0.9, 0.025), (2.03, 2.65, 0.3, 0.52, 0.065, 0.95, 0.025),
                                               (2.08, 2.6, 0.52, 3.46, 0.045, 0.86, 0.02), (2.03, 2.65, 3.46, 3.7, 0.062, 0.95, 0.025),
                                               (1.99, 2.69, 3.7, 4.0, 0.08, 1.0, 0.025)):
        pair(made, x0, y0, x1, y1, plane, plane - out, tone, STONE, chamfer)
    for sign in (-1, 1):
        for x in (2.14, 2.515):
            x0, x1 = sorted((sign * x, sign * (x + 0.035)))
            block(made, x0, 0.66, x1, 3.32, plane, plane - 0.058, GOLD, BRONZE)
        x = sign * 2.34
        for i, y in enumerate((0.98, 1.62, 2.26, 2.9)):
            lozenge(made, x, y, 0.135, 0.29, plane, plane - 0.058, GOLD)
            lozenge(made, x, y, 0.095, 0.21, plane, plane - 0.068, 0.62, IRON)
            lozenge(made, x, y, 0.045, 0.1, plane, plane - 0.079, BLUE if i % 2 else COPPER, STONE if i % 2 else BRONZE)
        for x0, x1, y, tone in ((2.06, 2.62, 3.56, GOLD), (2.04, 2.64, 3.82, GOLD), (2.08, 2.6, 0.14, COPPER)):
            a, b = sorted((sign * x0, sign * x1))
            block(made, a, y, b, y + 0.04, plane, plane - 0.0795, tone, BRONZE)
    band(made, 0.0, 0.12, plane, plane - 0.05, 1.0, STONE)
    band(made, 0.12, 0.165, plane, plane - 0.062, GOLD, BRONZE)
    band(made, 0.165, 0.19, plane, plane - 0.028, 0.45, IRON)
    block(made, -1.97, 4.24, 1.97, 4.5, plane, plane - 0.022, 0.62, IRON)
    for x in (-1.3, -0.65, 0.0, 0.65, 1.3):
        top = 4.47 if x == 0 else 4.43 if abs(x) < 1 else 4.39
        bar(made, (x - 0.31, 4.27), (x + 0.012, top), 0.045, plane, plane - 0.04, GOLD)
        bar(made, (x - 0.012, top), (x + 0.31, 4.27), 0.045, plane, plane - 0.038, GOLD)
        lozenge(made, x, 4.305, 0.055, 0.055, plane, plane - 0.05, BLUE, STONE)
    buttress(made, -1, plane, -0.482, BLUE)
    ores(made, -1, plane)
    frieze(made, -1, plane, 0.55)
    crown(made, -1, CROWN_HALL, BLUE)


def walk_face(made):
    plane = WALK_CORE
    band(made, 0.0, 0.11, plane, 0.149, 1.0, STONE)
    band(made, 0.11, 0.165, plane, 0.142, GOLD, BRONZE)
    band(made, 0.165, 0.36, plane, 0.134, DEEP_BLUE, STONE)
    band(made, 0.25, 0.275, plane, 0.138, GOLD, BRONZE)
    band(made, 0.36, 0.41, plane, 0.142, GOLD, BRONZE)
    band(made, 0.41, 0.47, plane, 0.136, 0.6, STONE)
    for sign in (-1, 1):
        for i in range(7):
            y = 0.42 + i * 0.48
            lozenge(made, sign * 2.062, y, 0.08, 0.12, plane, 0.144, GOLD)
            lozenge(made, sign * 2.062, y, 0.036, 0.056, plane, 0.148, GREEN if i % 2 else RED, STONE)
    for x in (-1.4, -0.93, -0.47, 0.0, 0.47, 0.93, 1.4):
        lozenge(made, x, 4.262, 0.12, 0.08, plane, 0.144, GOLD)
        lozenge(made, x, 4.262, 0.056, 0.036, plane, 0.148, COPPER)
    for x0, x1, y0, y1, out, tone, chamfer in ((2.22, 2.69, 0.0, 0.3, WALK, 0.9, 0.02), (2.26, 2.66, 0.3, 0.5, 0.143, 0.9, 0.018),
                                               (2.29, 2.63, 0.5, 4.0, 0.14, 0.66, 0.014), (2.26, 2.66, 4.0, 4.2, 0.143, 0.9, 0.018),
                                               (2.22, 2.69, 4.2, 4.46, WALK - 0.001, 1.0, 0.02)):
        pair(made, x0, y0, x1, y1, plane, out, tone, STONE, chamfer)
    for sign in (-1, 1):
        a, b = sorted((sign * 2.345, sign * 2.575))
        block(made, a, 0.66, b, 3.86, plane, 0.143, 0.55, IRON)
        for i in range(10):
            rune(made, sign * 2.46, 0.83 + i * 0.317, 0.25, i * 7 + (sign > 0) * 3 + i // 3, plane, 0.149, GOLD)
        for x in (2.305, 2.595):
            a, b = sorted((sign * x, sign * (x + 0.022)))
            block(made, a, 0.56, b, 3.94, plane, 0.1465, GOLD, BRONZE)
        lozenge(made, sign * 2.455, 4.33, 0.11, 0.09, plane, 0.1495, BLUE, STONE)
        lozenge(made, sign * 2.455, 0.15, 0.1, 0.09, plane, 0.1495, COPPER)
    buttress(made, 1, plane, 0.147, BLUE)
    ores(made, 1, plane)
    frieze(made, 1, plane, 0.5)
    crown(made, 1, CROWN_WALK, BLUE)


def frame(made):
    core(made)
    threshold(made)
    hall_face(made)
    walk_face(made)


def leaf_outline():
    half = HALF / 2
    outline = [(-half, 0.0), (half, 0.0)]
    for (top, wide), (_, narrow) in pairwise(STEPS):
        outline += [(wide - half, top), (narrow - half, top)]
    return [*outline, (STEPS[-1][1] - half, HEAD), (-half, HEAD)]


def leaf(made):
    outline = leaf_outline()
    hall = [(x, y, -0.1) for x, y in outline]
    walk = [(x, y, LEAF_DEEP) for x, y in outline]
    join(made, hall, walk, 0.58, IRON)
    lid(made, hall[::-1], 0.6, IRON)
    lid(made, walk, 0.95, STONE)
    back = -0.1
    for y0, y1, x1 in ((0.04, 0.3, 0.86), (1.08, 1.22, 0.86), (2.68, 2.82, 0.86), (3.16, 3.34, 0.86)):
        block(made, -0.9, y0, x1, y1, back, -0.13, 1.0, IRON, 0.02)
        for x in (-0.72, -0.36, 0.0, 0.36, 0.72):
            lozenge(made, x, (y0 + y1) / 2, 0.045, 0.045, back, -0.15, GOLD)
    for x0, x1 in ((0.7, 0.82), (0.12, 0.19)):
        for y0, y1 in ((0.3, 1.08), (1.22, 2.68), (2.82, 3.16)):
            block(made, x0, y0, x1, y1, back, -0.122, 0.92, IRON, 0.01)
    block(made, -0.84, 3.4, 0.54, 3.92, back, -0.114, 0.5, IRON, 0.008)
    for i in range(5):
        rune(made, -0.66 + i * 0.26, 3.66, 0.34, i * 3 + 1, back, -0.138, GOLD)
    for i, (wide, tall, tone, slot) in enumerate(((0.62, 0.7, GOLD, BRONZE), (0.53, 0.6, 0.9, IRON), (0.4, 0.46, COPPER, BRONZE),
                                                  (0.3, 0.34, 0.7, IRON), (0.18, 0.2, BLUE, STONE))):
        prism(made, [(-0.9, 1.95 - tall), (-0.9 + wide, 1.95), (-0.9, 1.95 + tall)], back, -0.126 - i * 0.006, tone, slot)
    for y, rise in ((0.4, 1), (0.64, 1), (2.38, -1), (2.14, -1)):
        start = y if rise > 0 else y + 0.2
        bar(made, (-0.87, start + rise * 0.24), (-0.26, start - rise * 0.06), 0.05, back, -0.118 - (y % 0.5) * 0.02, GOLD)
    for x, low, tall in ((0.3, 0.42, 0.34), (0.44, 0.42, 0.5), (0.58, 0.42, 0.34), (0.3, 2.22, 0.34), (0.44, 2.06, 0.5), (0.58, 2.22, 0.34)):
        block(made, x, low, x + 0.075, low + tall, back, -0.118, GOLD, BRONZE)
    lozenge(made, 0.475, 1.65, 0.16, 0.3, back, -0.122, GOLD)
    lozenge(made, 0.475, 1.65, 0.11, 0.21, back, -0.134, 0.62, IRON)
    lozenge(made, 0.475, 1.65, 0.05, 0.1, back, -0.148, COPPER)


PARTS = {FRAME: frame, LEAF: leaf}


def part(name):
    made = R.Part(name)
    PARTS[name](made)
    return made


def model(name):
    return R.glb(name, FINISH, *part(name).arrays())


def main():
    parser = argparse.ArgumentParser(description="Carve the great inner gate of the dwarven halls: its two-faced frame and one leaf of its pair")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    for name in PARTS:
        (args.out / (name + ".glb")).write_bytes(model(name))


if __name__ == "__main__":
    main()
