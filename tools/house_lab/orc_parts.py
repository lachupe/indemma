from __future__ import annotations

import argparse
import math
import os
import random
from contextlib import contextmanager
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, bark_wave, foot_dirt, glb, unit

RUN_LONG = 8.0
DECK = 4.9
HIGH_WALK = 5.9
HIGH_PLAIN = 5.0
OPEN_HALF = 2.2
GATE_CLEAR = 4.07
PILLAR_X, PILLAR_Z = 3.3, 0.4
LEG_X, LEG_Z = 3.2, 2.6
CAB_X, CAB_Z = 3.5, 3.0
CAB_ROOF = 10.3
EAST = (1.0, 0.0, 0.0)
UP = (0.0, 1.0, 0.0)
OUT = (0.0, 0.0, 1.0)
NEAR, MID, FAR = 0, 1, 2

MUD = (0.17, 0.115, 0.072)
SOOT = (0.05, 0.046, 0.043)


def mix(a, b, share):
    share = min(1.0, max(0.0, share))
    return tuple(x * (1 - share) + y * share for x, y in zip(a, b, strict=True))


def shade(tone, by):
    return tuple(c * by for c in tone)


def weathered(rng):
    value = rng.uniform(0.26, 0.58)
    return (value, value * 0.96, value * 0.9)


def fresh(rng):
    value = rng.uniform(0.66, 0.88)
    return (value, value * 0.75, value * 0.46)


def barky(rng):
    value = rng.uniform(0.15, 0.25)
    return (value * 1.08, value * 0.8, value * 0.6)


def browned(rng):
    value = rng.uniform(0.26, 0.42)
    return (value * 1.06, value * 0.82, value * 0.6)


def timber(rng, dark=0.0):
    pick = rng.random()
    tone = weathered(rng) if pick < 0.5 else browned(rng) if pick < 0.7 else barky(rng) if pick < 0.92 else fresh(rng)
    return shade(tone, 1.0 - dark)


def plank_tone(rng):
    pick = rng.random()
    return weathered(rng) if pick < 0.62 else browned(rng) if pick < 0.86 else fresh(rng)


def charred(rng):
    value = rng.uniform(0.03, 0.07)
    return (value * 1.05, value, value * 0.96)


def iron(rng):
    if rng.random() < 0.35:
        return rust(rng)
    value = rng.uniform(0.1, 0.17)
    return (value, value * 1.1, value * 1.35)


def rust(rng):
    value = rng.uniform(0.3, 0.65)
    return (value, value * 0.8, value * 0.62)


def black_iron(rng):
    value = rng.uniform(0.55, 1.0)
    return (value, value, value * 1.03)


def hide(rng):
    value = rng.uniform(0.35, 0.85)
    warm = rng.uniform(0.0, 1.0)
    return (value, value * (0.98 - 0.1 * warm), value * (0.96 - 0.28 * warm))


@contextmanager
def own(made):
    kept = made.rng
    made.rng = random.Random(kept.random())
    try:
        yield made.rng
    finally:
        made.rng = kept


def part(name, finish, level=NEAR):
    made = Part(name)
    made.finish, made.level = finish, level
    made.rng = random.Random(name.removesuffix("-mid"))
    return made


def log(made, foot, head, radius, tone, sharp=0.9, sides=8, burnt=1.0, slot=BASE, blunt=False, plain=False):
    foot, head = np.asarray(foot, float), np.asarray(head, float)
    length = float(np.linalg.norm(head - foot))
    way = (head - foot) / length
    with own(made) as rng:
        near = made.level == NEAR and not plain
        sides = sides if near else min(sides, 5)
        cut = max(length - sharp, length * 0.5)
        tail = 0.86 if blunt else 0.0
        splash = rng.uniform(0.7, 2.0)
        grounded = foot[1] < 0.6
        bright = mix(fresh(rng), tone, 0.3)
        char, wave = charred(rng), bark_wave(rng, 8)[:sides]
        scorched = burnt * rng.uniform(0.75, 1.0)
        marks = [(0.0, 1.05), (cut, 0.95), (length, tail)]
        if near:
            marks += [(cut * 0.55, 1.0), (cut - 0.03, 0.97), (cut + (length - cut) * 0.5, (0.95 + tail) / 2 + 0.04)]
        if grounded and cut > 1.6:
            marks += [(splash, 1.0)]
            if near:
                marks += [(splash * 0.45, 1.02)]
        rings, tones = [], []
        crook = np.array((rng.uniform(-0.05, 0.05), 0.0, rng.uniform(-0.03, 0.03))) if grounded and cut > 1.6 else np.zeros(3)
        for d, s in sorted(marks):
            t = mix(tone, MUD, 0.95 * max(0.0, 1.0 - d / splash) ** 0.6) if grounded else tone
            if d >= cut:
                climb = (d - cut) / max(length - cut, 0.01)
                t = mix(mix(tone, bright, 0.55), char, scorched * (0.35 + 1.4 * climb))
            elif burnt > 1.0:
                t = mix(t, char, (burnt - 1.0) * 0.6 * (d / cut) ** 3)
            tones.append(t)
            rings.append((foot + way * d + crook * math.sin(math.pi * d / length), radius * s, wave))
        made.round(rings, tone, slot, rng.uniform(0, 8), sides, rng.uniform(0, math.tau), tones, capped=blunt)


def hewn(made, start, end, across, up, half_wide, half_high, tone, slot=BASE, pieces=4, bevel=0.03, wander=0.012, foot_soil=0.0):
    with own(made) as rng:
        made.beam(start, end, across, up, half_wide, half_high, tone, slot, rng.uniform(0, 8), pieces if made.level == NEAR else 1, bevel, wander, foot_soil)


def lath(made, start, end, across, up, half_wide, half_high, tone, slot=BASE, pieces=2):
    if made.level == NEAR:
        hewn(made, start, end, across, up, half_wide, half_high, tone, slot, pieces, 0.018, 0.012)
        return
    start, end = np.asarray(start, float), np.asarray(end, float)
    across, up = np.asarray(across, float) * half_wide, np.asarray(up, float) * half_high
    with own(made) as rng:
        seed = rng.uniform(0, 8)
        for way in (1, -1):
            ring = [start + across + up * way, end + across + up * way, end - across + up * way, start - across + up * way]
            flat = np.cross(ring[1] - ring[0], ring[2] - ring[0])
            made.quad(ring if flat @ (up * way) > 0 else ring[::-1], tone, slot, seed)


def brace(made, a, b, face, half_wide, half_high, tone, slot=BASE, pieces=3):
    a, b = np.asarray(a, float), np.asarray(b, float)
    hewn(made, a, b, face, np.cross(face, unit(b - a)), half_wide, half_high, tone, slot, pieces, 0.025, 0.012, 0.05)


def stake(made, at, way, length, radius, tone=None):
    at = np.asarray(at, float)
    with own(made) as rng:
        log(made, at, at + unit(way) * length, radius, tone or timber(rng), min(0.4, length * 0.45), 6, 1.0)


def spike(made, at, way, length, radius, tone, slot=OUTER, sides=4, east=EAST):
    at, way = np.asarray(at, float), unit(way)
    wave = [1.0] * sides
    made.round([(at, radius, wave), (at + way * length, 0.0, wave)], tone, slot, 0.4, sides, math.pi / 4, east=east)


def rivet(made, at, way, size, tone, slot=OUTER):
    if made.level != NEAR:
        return
    x, y, z = at
    ring = [(x + size * math.cos(math.tau * k / 5), y + size * math.sin(math.tau * k / 5), z) for k in range(5)]
    tip = made.vertex((x, y, z + size * 0.8 * way), (0, 0, way), tone, slot, 0.7)
    ids = [made.vertex(p, (p[0] - x, p[1] - y, size * 0.8 * way), tone, slot, 0.7) for p in ring]
    for k in range(5):
        made.turned([ids[k], ids[(k + 1) % 5], tip], np.array((0.0, 0.0, way)))


def sheet(made, grid, tones, slot, seed, both=0.0, closed=False, soil=0.0):
    points = np.asarray(grid, float)
    rows, cols = points.shape[:2]
    normals = np.zeros_like(points)
    for j in range(rows - 1):
        for i in range(cols - 1):
            flat = np.cross(points[j, i + 1] - points[j, i], points[j + 1, i] - points[j, i]) + np.cross(points[j, i + 1] - points[j + 1, i + 1], points[j + 1, i] - points[j + 1, i + 1]) * -1.0
            for a, b in ((j, i), (j, i + 1), (j + 1, i), (j + 1, i + 1)):
                normals[a, b] += flat
    if closed:
        rim = normals[:, 0] + normals[:, -1]
        normals[:, 0] = normals[:, -1] = rim
    for way, by in ((1.0, 1.0), (-1.0, both)):
        if by <= 0.0:
            continue
        ids = [[made.vertex(points[j, i], normals[j, i] * way, (tones[j][i] if way > 0 else shade(mix(tones[j][i], (0.3, 0.29, 0.28), 0.5), by)), slot, seed, soil) for i in range(cols)] for j in range(rows)]
        for j in range(rows - 1):
            for i in range(cols - 1):
                a, b, c, d = ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i]
                made.faces += [(a, b, c), (a, c, d)] if way > 0 else [(a, c, b), (a, d, c)]


def ribbon(made, points, wide, z, tone, slot=OUTER):
    p = np.asarray(points, float)
    knots = np.vstack((2 * p[0] - p[1], p, 2 * p[-1] - p[-2]))
    line = []
    for i in range(1, len(knots) - 2):
        a, b, c, d = knots[i - 1:i + 3]
        for t in np.linspace(0.0, 1.0, 5 if made.level == NEAR else 3)[:-1]:
            line.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.array(line + [p[-1]])
    with own(made) as rng:
        rims = []
        for i, at in enumerate(line):
            way = unit(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)])
            half = wide / 2 * (0.12 + 0.88 * math.sin(math.pi * (0.12 + 0.88 * i / (len(line) - 1))) ** 0.6)
            rims.append([(*(at + np.array((-way[1], way[0])) * half * side * rng.uniform(0.75, 1.2)), z) for side in (-1, 1)])
        for low, high in pairwise(rims):
            made.quad((low[0], high[0], high[1], low[1]), shade(tone, rng.uniform(0.8, 1.0)), slot, 0.3, normals=[OUT] * 4)


def mud(made, half, side=(1, -1)):
    x = -half - 0.2
    with own(made) as rng:
        while x < half + 0.2:
            for way in side:
                radius, height = rng.uniform(0.45, 1.2), rng.uniform(0.14, 0.42)
                at = np.array((x + rng.uniform(-0.2, 0.2), -0.12, way * rng.uniform(0.3, 1.1)))
                wave = [1.0 + rng.uniform(-0.3, 0.3) for _ in range(7)]
                value = rng.uniform(0.5, 0.95)
                tone = (value, value * 0.94, value * 0.88)
                seed, turn = rng.uniform(0, 8), rng.uniform(0, math.tau)
                rings = [(at, radius, wave), (at + np.array((0.0, height * 0.7, 0.0)), radius * 0.7, wave), (at + np.array((0.0, height * 1.1, 0.0)), 0.0, wave)]
                if made.level == NEAR:
                    made.round(rings, tone, FRAME, seed, 7, turn, [tone, shade(tone, 0.8), tone])
                else:
                    made.round([rings[0], rings[2]], tone, FRAME, seed, 5, turn, [tone, tone])
            x += rng.uniform(0.35, 0.8)


NOTCHES = ((-2.5, -1.55), (1.55, 2.5))
BROKEN = (-0.8, 0.4)


def screen(made, x0, x1, top, foot=-0.15, z=-0.27, skip=None):
    with own(made) as rng:
        x = x0
        while x < x1 + 0.05:
            high = top(x) if callable(top) else top
            if not (skip and skip[0] < x < skip[1]):
                log(made, (x, foot, z), (x, high - rng.uniform(0.0, 0.35), z + 0.02), 0.205, shade(timber(rng), 0.62), 0.45, 5, plain=True)
            x += 0.29


def run_logs(made, high, notched=False, broken=False):
    rng = made.rng
    half = RUN_LONG / 2
    edge, group, bias = -half - 0.1, 0, None
    while edge < half + 0.1:
        if group == 0:
            group = rng.randint(3, 6)
            bias = (rng.uniform(-0.17, 0.17), rng.uniform(-0.08, 0.08), rng.uniform(-0.55, 0.35), rng.uniform(0.7, 1.3))
        group -= 1
        radius = min(0.235, max(0.1, rng.uniform(0.1, 0.235) * (0.55 + 0.45 * bias[3])))
        x = edge + radius - 0.04
        z = rng.uniform(-0.05, 0.05)
        lean = (bias[0] + rng.uniform(-0.03, 0.03), bias[1] + rng.uniform(-0.02, 0.02))
        top = high + bias[2] + rng.uniform(-0.35, 0.25)
        sharp, burnt = rng.uniform(0.45, 1.1), rng.uniform(1.8, 2.7) if rng.random() < 0.3 else 0.12 if rng.random() < 0.13 else 1.0
        blunt, short = rng.random() < 0.1, rng.random() < 0.1
        shortfall, height, tone = rng.uniform(0.8, 1.5), rng.uniform(0.6, 2.8), timber(rng)
        if notched and any(a <= x <= b for a, b in NOTCHES):
            top, sharp = DECK + 0.62, 0.4
        elif broken and BROKEN[0] <= x <= BROKEN[1]:
            top, sharp, blunt = height, 0.15, True
        elif short:
            top = high - shortfall
        log(made, (x, -0.15, z), (x + lean[0] * top / 5, top, z + lean[1] * top / 5), radius, tone, sharp, 8, burnt, blunt=blunt)
        edge = x + radius
    back = lambda x: DECK + 0.45 if notched and any(a - 0.2 <= x <= b + 0.2 for a, b in NOTCHES) else high - 0.3
    screen(made, -half + 0.06, half - 0.06, back, skip=BROKEN if broken else None)


def run_rails(made, levels):
    rng, half = made.rng, RUN_LONG / 2
    for y in levels:
        split = rng.uniform(-1.2, 1.2)
        for a, b in ((-half, split - 0.01), (split + 0.01, half)):
            level = y + rng.uniform(-0.04, 0.04)
            hewn(made, (a, level, -0.56), (b, level + rng.uniform(-0.04, 0.04), -0.56), OUT, UP, 0.09, 0.12, timber(rng), TURNED, 4, 0.035)
        with own(made) as rng_:
            if made.level == NEAR:
                made.box((split - 0.22, y - 0.05, -0.69), (split + 0.22, y + 0.05, -0.655), iron(rng_), OUTER, 0.1, 0.006)
                for k in range(6):
                    x = -half + 0.7 + 1.3 * k + rng_.uniform(-0.2, 0.2)
                    made.box((x - 0.05, y - 0.16, -0.68), (x + 0.05, y + 0.16, -0.645), shade(browned(rng_), 0.6), BASE, rng_.uniform(0, 8), 0.012)


def outward(made):
    rng, half, count = made.rng, RUN_LONG / 2, 10
    pitch = RUN_LONG / count
    for i in range(count):
        x = -half + pitch * (i + 0.5) + rng.uniform(-0.3, 0.3)
        aim, radius = rng.uniform(-0.35, 0.35), rng.uniform(0.06, 0.12)
        top, reach, sharp = rng.uniform(1.5, 2.6), rng.uniform(1.3, 2.2), rng.uniform(0.5, 1.0)
        missing, snapped, tone = rng.random() < 0.2, rng.random() < 0.12, timber(rng)
        if missing:
            continue
        if snapped:
            top, reach = rng.uniform(0.7, 1.2), rng.uniform(0.5, 0.9)
        log(made, (x, 0.15, 0.25), (x + aim, top, 0.25 + reach), radius, tone, 0.12 if snapped else sharp, 6, 0.0 if snapped else 1.0, blunt=snapped)
    for i in range(7):
        x = -half + RUN_LONG * (i + rng.uniform(0.15, 0.85)) / 7
        y, length, radius, way = rng.uniform(3.2, 4.5), rng.uniform(0.7, 1.25), rng.uniform(0.045, 0.07), (rng.uniform(-0.3, 0.3), rng.uniform(0.35, 0.8), 1.0)
        if rng.random() < 0.8:
            stake(made, (x, y, 0.05), way, length, radius)


def walkway(made, half, z0=-3.0, z1=-0.36, mends=3):
    rng = made.rng
    x = -half
    while x < half - 0.02:
        wide = min(rng.uniform(0.17, 0.36), half - x)
        if half - x - wide < 0.1:
            wide = half - x
        level = DECK - 0.06 + rng.uniform(-0.03, 0.03)
        tip, tail, skew = rng.uniform(-0.16, 0.12), rng.uniform(-0.03, 0.03), rng.uniform(-0.02, 0.02)
        tone = plank_tone(rng)
        worn = mix(tone, MUD, rng.uniform(0.0, 0.75))
        middle = x + wide / 2
        roll = unit((1.0, rng.uniform(-0.09, 0.09), 0.0))
        lath(made, (middle, level + tail, z0 + tip), (middle + skew, level, z1), roll, np.cross((0.0, 0.0, 1.0), roll), wide / 2 - 0.008, 0.045, worn, BASE, 2)
        x += wide
    for _ in range(mends):
        a, z = rng.uniform(-half + 0.1, half - 1.9), rng.uniform(z0 + 0.4, z1 - 0.4)
        long, turn = rng.uniform(1.1, 1.8), rng.uniform(-0.25, 0.25)
        tone = fresh(rng) if rng.random() < 0.35 else weathered(rng)
        for k in range(rng.randint(1, 2)):
            start = np.array((a + 0.1 * k, DECK + 0.02, z + 0.27 * k))
            end = start + np.array((long * math.cos(turn), rng.uniform(-0.02, 0.03), long * math.sin(turn)))
            lath(made, start, end, unit(np.cross(UP, end - start)), UP, rng.uniform(0.1, 0.14), 0.025, shade(tone, rng.uniform(0.8, 1.0)), TURNED, 2)
    with own(made) as rng_:
        for _ in range(6 if made.level == NEAR else 3):
            at = np.array((rng_.uniform(-half + 0.5, half - 0.5), DECK - 0.03, rng_.uniform(z0 + 0.5, z1 - 0.3)))
            wave = [1.0 + rng_.uniform(-0.35, 0.35) for _ in range(7)]
            value = rng_.uniform(0.45, 0.7)
            made.round([(at, rng_.uniform(0.25, 0.55), wave), (at + np.array((0.0, 0.045, 0.0)), 0.0, wave)], (value, value * 0.93, value * 0.86), FRAME, rng_.uniform(0, 8), 7)


def deck_for(made):
    rng, half = made.rng, RUN_LONG / 2
    walkway(made, half)
    for z in (-2.75, -1.55, -0.5):
        hewn(made, (-half, DECK - 0.22, z), (half, DECK - 0.22, z), OUT, UP, 0.1, 0.11, shade(timber(rng), 0.85), TURNED, 4)
    for x in (-3.6, 0.1, 3.6):
        lean = rng.uniform(-0.12, 0.12)
        log(made, (x + lean, -0.15, -2.85), (x, DECK - 0.3, -2.75), rng.uniform(0.14, 0.2), timber(rng), 0.1, 8, 0.0, blunt=True)
        brace(made, (x, 1.7, -2.75), (x, DECK - 0.4, -0.55), EAST, 0.09, 0.11, timber(rng))
        log(made, (x + 0.05, DECK - 0.4, -2.95), (x + rng.uniform(-0.08, 0.08), DECK + rng.uniform(1.0, 1.35), -3.0), 0.085, timber(rng), 0.12, 7, 0.0, blunt=True)
    split = rng.uniform(-1.0, 1.0)
    for a, b in ((-half, split + 0.3), (split - 0.3, half)):
        tilt = rng.uniform(-0.1, 0.05)
        log(made, (a, DECK + 0.9 + tilt, -3.0), (b, DECK + 0.92 - tilt, -2.98), 0.06, timber(rng), 0.1, 6, 0.0, blunt=True)


def patch_boards(made):
    rng = made.rng
    y, k = 0.35, 0
    while y < 4.55:
        wide = rng.uniform(0.24, 0.36)
        a, b = -1.35 - rng.uniform(0.0, 0.3), 0.95 + rng.uniform(0.0, 0.3)
        tilt = rng.uniform(-0.04, 0.04)
        tone = fresh(rng) if rng.random() < 0.25 else plank_tone(rng)
        z = 0.29 + 0.045 * (k % 2)
        hewn(made, (a, y + wide / 2 + tilt, z), (b, y + wide / 2 - tilt, z), OUT, UP, 0.022, wide / 2 + 0.06, tone, TURNED, 2, 0.01, 0.01)
        for x in (a + 0.12, b - 0.12):
            rivet(made, (x, y + wide / 2, z + 0.024), 1, 0.03, rust(rng))
        y, k = y + wide, k + 1


def run(name, walk, level=NEAR, patched=False):
    made = part(name, "orc_timber", level)
    made.hold = (RUN_LONG / 2 + 0.001, 1e6)
    made.dirt = foot_dirt(0.5, 0.04, 0.45)
    run_logs(made, HIGH_WALK if walk else HIGH_PLAIN, notched=walk, broken=patched)
    if patched:
        patch_boards(made)
    run_rails(made, (1.5, 3.4) if walk else (1.4, 3.4))
    outward(made)
    mud(made, RUN_LONG / 2)
    if walk:
        deck_for(made)
    return made


def saw(made, x0, x1, low, high, count, z=0.0, deep=0.24, slot=BASE):
    rng, wide = made.rng, (x1 - x0) / count
    for i in range(count):
        a, b = x0 + wide * i, x0 + wide * (i + 1)
        top, neck, tone, seed = high + rng.uniform(-0.55, 0.2), high - rng.uniform(0.6, 0.9), timber(rng), rng.uniform(0, 8)
        for way in (1, -1):
            face = z + deep * way
            ids = [made.vertex((x, y, face), (0.35 * (1 if x > (a + b) / 2 else -1), 0, way), t, slot, seed) for x, y, t in
                   ((a, low, mix(tone, MUD, 0.8)), (b, low, mix(tone, MUD, 0.8)), (b, neck, tone), ((a + b) / 2, top, SOOT), (a, neck, tone))]
            made.turned(ids, np.array((0.0, 0.0, way)))


def run_far(name, walk=True):
    made = part(name, "orc_timber", FAR)
    made.dirt = foot_dirt(0.5, 0.04, 0.45)
    saw(made, -RUN_LONG / 2, RUN_LONG / 2, -0.15, HIGH_WALK if walk else HIGH_PLAIN, 14)
    if walk:
        rng, half = made.rng, RUN_LONG / 2
        made.box((-half, DECK - 0.3, -3.0), (half, DECK, -0.2), weathered(rng), BASE, 1.0, 0.0)
        for x in (-3.6, 0.1, 3.6):
            made.box((x - 0.15, -0.1, -2.95), (x + 0.15, DECK - 0.3, -2.65), browned(rng), BASE, 1.0, 0.0, skip=("under", "top"))
    return made


def gate_frame(name, level=NEAR):
    made = part(name, "orc_timber", level)
    made.dirt = foot_dirt(0.6, 0.04, 0.45)
    rng = made.rng
    for way in (1, -1):
        hewn(made, (2.48 * way, -0.1, -0.38), (2.48 * way, GATE_CLEAR + 0.6, -0.38), EAST, OUT, 0.5, 0.25, browned(rng), BASE, 6, 0.06, 0.03, 0.1)
        for y in (0.8, 2.3, 3.6):
            tone = iron(rng)
            made.box((2.48 * way - 0.53, y, -0.66), (2.48 * way + 0.53, y + 0.16, -0.115), tone, OUTER, y, 0.01)
            for x in (-0.3, 0.0, 0.3):
                rivet(made, (2.48 * way + x, y + 0.08, -0.66), -1, 0.036, rust(rng))
    hewn(made, (-4.0, GATE_CLEAR + 0.27, -0.38), (4.0, GATE_CLEAR + 0.22, -0.38), OUT, UP, 0.27, 0.28, weathered(rng), TURNED, 7, 0.06, 0.03)
    made.box((-2.3, -0.2, -0.62), (2.3, 0.1, -0.14), (0.7, 0.66, 0.6), FRAME, 2.0, 0.04)
    walkway(made, 4.0, -3.0, -0.36, 4)
    for z in (-2.75, -1.55, -0.72):
        hewn(made, (-4.0, DECK - 0.22, z), (4.0, DECK - 0.22, z), OUT, UP, 0.12, 0.13, shade(timber(rng), 0.85), TURNED, 5)
    for way in (1, -1):
        brace(made, (2.9 * way, 3.0, -0.62), (2.9 * way, DECK - 0.35, -2.4), EAST, 0.12, 0.13, timber(rng))
        log(made, (3.75 * way, -0.15, -2.85), (3.75 * way, DECK - 0.33, -2.75), 0.2, timber(rng), 0.1, 8, 0.0, blunt=True)
    edge = -4.05
    while edge < 4.05:
        radius = rng.uniform(0.13, 0.24)
        x = edge + radius - 0.04
        over = abs(x) < 2.75
        notch = 1.2 < abs(x) < 2.0
        top = DECK + 0.62 if notch else HIGH_WALK + rng.uniform(-0.45, 0.4)
        log(made, (x, GATE_CLEAR + 0.18 if over else -0.15, 0.0 if over else rng.uniform(-0.04, 0.04)), (x + rng.uniform(-0.05, 0.05), top, 0.0), radius, timber(rng), rng.uniform(0.45, 1.0), 8, 1.0)
        edge = x + radius
    screen(made, -2.7, 2.7, lambda x: DECK + 0.45 if 1.0 < abs(x) < 2.2 else HIGH_WALK - 0.25, GATE_CLEAR + 0.4)
    for way in (1, -1):
        screen(made, min(2.85 * way, 3.95 * way), max(2.85 * way, 3.95 * way), HIGH_WALK - 0.25)
    for k in range(6):
        x = -2.4 + 0.95 * k + rng.uniform(-0.15, 0.15)
        stake(made, (x, DECK + rng.uniform(-0.2, 0.3), 0.08), (rng.uniform(-0.25, 0.25), 0.55, 1.0), rng.uniform(0.8, 1.2), 0.06)
    log(made, (-3.95, DECK + 0.95, -3.0), (0.4, DECK + 0.86, -2.98), 0.065, timber(rng), 0.1, 6, 0.0, blunt=True)
    log(made, (-0.2, DECK + 0.82, -2.96), (3.95, DECK + 0.97, -3.0), 0.06, timber(rng), 0.1, 6, 0.0, blunt=True)
    for x in (-3.8, -1.3, 1.4, 3.8):
        log(made, (x, DECK - 0.4, -2.95), (x, DECK + rng.uniform(1.0, 1.3), -3.0), 0.08, timber(rng), 0.12, 7, 0.0, blunt=True)
    return made


WRIST = np.array((-1.62, 4.05))
RIBS = ((-2.13, 2.35), (-2.1, 0.35), (-1.42, 0.12), (-0.72, 0.12), (-0.16, 0.45))
ARM = ((-0.14, 2.85), (-0.85, 3.05), (-1.62, 4.05))


def dragon(made, z):
    red = (0.52, 0.03, 0.018)
    old = (0.3, 0.022, 0.014)
    strokes = (
        (((-0.06, 0.5), (-0.2, 0.95), (-0.13, 1.5), (-0.26, 2.0), (-0.14, 2.45)), 0.2, red),
        (((-0.05, 2.35), (-0.3, 2.62), (-0.38, 2.95), (-0.2, 3.22), (-0.03, 3.28)), 0.15, red),
        (((-0.3, 3.02), (-0.46, 3.35), (-0.42, 3.72)), 0.13, red),
        (((-0.07, 2.88), (-0.17, 2.97), (-0.27, 3.03)), 0.08, red),
        (((-0.2, 2.1), (-0.62, 2.55), (-1.15, 2.95), (-1.9, 3.12)), 0.17, red),
        (((-1.88, 3.12), (-1.8, 2.55), (-1.93, 1.75)), 0.12, old),
        (((-1.62, 3.05), (-1.4, 2.35), (-1.5, 1.5)), 0.12, red),
        (((-1.15, 2.92), (-0.95, 2.2), (-1.02, 1.42)), 0.12, old),
        (((-1.93, 1.8), (-1.72, 2.05), (-1.5, 1.55), (-1.25, 1.85), (-1.02, 1.45), (-0.6, 1.72), (-0.22, 1.5)), 0.09, red),
        (((-0.16, 1.15), (-0.5, 1.2), (-0.72, 0.85), (-0.62, 0.55)), 0.13, red),
        (((-0.72, 0.85), (-0.95, 0.62)), 0.09, red),
        (((-0.06, 0.55), (-0.45, 0.32), (-1.0, 0.42), (-1.35, 0.72), (-1.6, 0.62)), 0.12, old),
    )
    for k, (points, wide, tone) in enumerate(strokes):
        ribbon(made, points, wide, z + 0.0012 * k, tone)
    for x, y, long in ((-0.36, 2.6, 0.5), (-0.9, 2.75, 0.8), (-1.3, 2.95, 0.55), (-1.76, 2.95, 0.95), (-0.6, 0.8, 0.45), (-0.12, 3.2, 0.35), (-1.5, 1.6, 0.6), (-0.24, 1.95, 0.7)):
        ribbon(made, ((x, y), (x + 0.012, y - long * 0.6), (x, y - long)), 0.035, z + 0.016, old)


def gate_leaf(name, level=NEAR):
    made = part(name, "orc_iron", level)
    made.dirt = foot_dirt(0.35, 0.02, 0.4)
    rng = made.rng
    top = 4.22
    made.box((-2.18, 0.03, 0.05), (-0.03, top, 0.085), black_iron(rng), BASE, 0.5, 0.01)
    rows = (0.05, 1.15, 2.3, 3.35, top)
    for j in range(4):
        cuts = (-2.18, -1.45 + rng.uniform(-0.2, 0.2), -0.7 + rng.uniform(-0.15, 0.15), -0.04)
        for i in range(3):
            a, b, low, high = cuts[i], cuts[i + 1], rows[j], rows[j + 1]
            lift = 0.012 * ((i + j) % 2) + 0.004
            tone = black_iron(rng)
            with own(made) as rng_:
                grid = [[(x, y, 0.087 + lift + (rng_.uniform(-0.008, 0.012) if 0 < u < 3 and 0 < v < 3 else 0.0)) for u, x in enumerate(np.linspace(a - 0.03 * (i > 0), b, 4))] for v, y in enumerate(np.linspace(low, high + 0.03 * (j < 3), 4))]
                tones = [[mix(tone, (1.0, 0.46, 0.22), 0.55 * rng_.random() * (0.25 + 0.75 * (u in (0, 3) or v == 0))) for u in range(4)] for v in range(4)]
                if made.level != NEAR:
                    grid, tones = [[r[0], r[3]] for r in (grid[0], grid[3])], [[r[0], r[3]] for r in (tones[0], tones[3])]
                sheet(made, grid, tones, BASE, rng_.uniform(0, 8))
                for x in np.linspace(a + 0.1, b - 0.1, 4):
                    rivet(made, (x, low + 0.08, 0.1 + lift), 1, 0.03, rust(rng_))
    dragon(made, 0.118)
    joints = [np.array((*p, 0.16)) for p in ARM]
    for a, b in pairwise(joints):
        hewn(made, a, b, OUT, np.cross(OUT, unit(b - a)), 0.07, 0.1, black_iron(rng), BASE, 2, 0.03, 0.01)
    wrist = np.array((*WRIST, 0.15))
    for tip in RIBS:
        end = np.array((*tip, 0.13))
        way = unit(end - wrist)
        hewn(made, wrist, end, OUT, np.cross(OUT, way), 0.045, 0.05, black_iron(rng), BASE, 3, 0.02, 0.012)
        for t in (0.2, 0.42, 0.64, 0.86):
            at = wrist + (end - wrist) * t
            spike(made, at, (rng.uniform(-0.15, 0.15), 0.15, 1.0), rng.uniform(0.26, 0.42), 0.05, mix(black_iron(rng), (1.0, 0.46, 0.22), rng.uniform(0, 0.35)), BASE)
    for x, high, lean in ((-1.62, 1.15, -0.12), (-1.95, 0.72, -0.35), (-1.25, 0.62, 0.05), (-0.92, 0.5, 0.0), (-0.6, 0.55, 0.0), (-0.3, 0.66, 0.05), (-0.09, 0.9, 0.0)):
        spike(made, (x, top - 0.12, 0.12), (lean, 1.0, 0.12), high, 0.085, black_iron(rng), BASE, 4, OUT)
    lap = [(-0.1, 0.03, 0.095), (0.07, 0.03, 0.146), (0.07, top, 0.146), (-0.1, top, 0.095)]
    tone = mix(black_iron(rng), (1.0, 0.46, 0.22), 0.3)
    made.quad(lap, tone, BASE, 0.9)
    made.quad(lap[::-1], shade(tone, 0.7), BASE, 0.9)
    edges = np.linspace(-2.17, -0.015, 8)
    for a, b in pairwise(edges):
        hewn(made, ((a + b) / 2, 0.03, 0.005), ((a + b) / 2, top - rng.uniform(0.0, 0.12), 0.005), EAST, OUT, (b - a) / 2 + 0.004, 0.045, shade(plank_tone(rng), 0.8), FRAME, 3, 0.012, 0.006)
    for y in (0.65, 1.95, 3.3):
        hewn(made, (-1.9, y, -0.09), (-0.03, y, -0.09), OUT, UP, 0.05, 0.12, charred(rng), FRAME, 3, 0.02, 0.01)
        for k in range(6):
            rivet(made, (-0.25 - 0.33 * k, y, -0.14), -1, 0.035, rust(rng))
    brace(made, (-1.85, 0.85, -0.07), (-0.2, 3.1, -0.07), OUT, 0.035, 0.1, charred(rng), FRAME)
    made.rows = [(-OPEN_HALF - row[0], *row[1:3], -row[3], *row[4:]) for row in made.rows]
    made.faces = [(a, c, b) for a, b, c in made.faces]
    return made


STRANDS = 3


def rope_radius(angle, offset, size):
    reach = 0.0
    for k in range(STRANDS):
        side = (angle - math.tau * k / STRANDS + math.pi) % math.tau - math.pi
        bend = size * size - (offset * math.sin(side)) ** 2
        if bend > 0.0:
            reach = max(reach, offset * math.cos(side) + math.sqrt(bend))
    return reach


def gate_pillar(name, level=NEAR):
    made = part(name, "orc_rock", level)
    made.dirt = foot_dirt(0.8, 0.05, 0.55)
    rng = made.rng
    sides, rings, turns = (30, 34, 1.35) if level == NEAR else (18, 16, 1.35)
    tops = [8.9, 7.6, 8.25]
    noise = lambda y, k: 0.5 + 0.25 * math.sin(3.1 * y + 5.3 * k) + 0.25 * math.sin(7.7 * y - 2.9 * k)
    grid, tones = [], []
    for j in range(rings + 1):
        v = j / rings
        row, colour = [], []
        for i in range(sides + 1):
            turn = math.tau * (i % sides) / sides
            strand = min(range(STRANDS), key=lambda k: abs((turn - math.tau * k / STRANDS + math.pi) % math.tau - math.pi))
            across = (turn - math.tau * strand / STRANDS + math.pi) % math.tau - math.pi
            high = tops[strand] + 0.35 * math.sin(across * 2.2 + strand) - 0.25 * abs(across)
            y = -0.2 + (high + 0.2) * v
            taper = 1.0 - 0.17 * y / 8.9 + 0.16 * math.exp(-max(y, 0.0) / 0.5)
            radius = rope_radius(turn, 0.45, 0.47) * taper * (0.96 + 0.08 * noise(y, strand))
            angle = turn + turns * math.tau * y / 8.6
            row.append((radius * math.cos(angle) + 0.06 * math.sin(y * 0.8), y, -radius * math.sin(angle)))
            groove = 1.0 - abs(across) / (math.pi / STRANDS)
            value = (0.42 + 0.58 * min(1.0, groove * 1.6)) * (0.8 + 0.3 * noise(y * 1.7, strand + 3))
            colour.append((value, value * 0.985, value * 0.96))
        grid.append([row[i] for i in range(sides, -1, -1)][::-1])
        tones.append(colour)
    points = np.asarray(grid)
    sheet(made, points[:, ::-1], [t[::-1] for t in tones], BASE, 3.3, closed=True)
    head = points[-1]
    middle = head[:-1].mean(0) - np.array((0.0, 0.75, 0.0))
    for i in range(sides):
        a, b = head[i], head[i + 1]
        flat = np.cross(b - a, middle - a)
        ring = [a, b, middle] if flat[1] > 0 else [b, a, middle]
        ids = [made.vertex(p, abs(flat) * (0, 1, 0) + flat * 0.4 * np.sign(flat[1]), (0.95, 0.93, 0.9) if p is not middle else (0.5, 0.5, 0.5), BASE, 5.0) for p in ring]
        made.faces.append(tuple(ids))
    for k in range(7 if level == NEAR else 4):
        angle = math.tau * k / 7 + rng.uniform(-0.3, 0.3)
        at = np.array((1.0 * math.cos(angle), 0.0, 1.0 * math.sin(angle)))
        size = rng.uniform(0.2, 0.42)
        if at[0] < -0.55:
            continue
        with own(made) as rng_:
            wave = [1.0 + rng_.uniform(-0.25, 0.25) for _ in range(6)]
            value = rng_.uniform(0.5, 0.9)
            made.round([(at + (0, -0.2, 0), size * 1.1, wave), (at + (0, size * 0.55, 0), size, wave), (at + (0.05, size * 0.95, 0.03), size * 0.55, wave)], (value, value, value * 0.97), BASE, rng_.uniform(0, 8), 6, rng_.uniform(0, 6), capped=True)
    for y in (0.75, 2.05, 3.5):
        made.box((-1.12, y - 0.09, -0.42), (0.1, y + 0.09, -0.3), rust(rng), OUTER, y, 0.012)
        made.round([((-1.1, y + d, -0.36), 0.075, [1.0] * 7) for d in (-0.2, 0.2)], iron(rng), OUTER, 0.2, 7, capped=True)
    return made


BONE = (0.95, 0.88, 0.72)
HOLLOW = (0.02, 0.016, 0.014)


def skull(made, at, turn, r, horns=False):
    with own(made) as rng:
        value = rng.uniform(0.75, 1.0)
        bone, c = shade(BONE, value), np.array(at, float)
        front = np.array((math.sin(turn), 0.0, math.cos(turn)))
        side = np.array((math.cos(turn), 0.0, -math.sin(turn)))
        put = lambda x, y, z: c + side * x * r + np.array((0.0, y * r, 0.0)) + front * z * r
        near = made.level == NEAR
        cols, rows = (12, 7) if near else (8, 4)
        grid, tones = [], []
        for j in range(rows + 1):
            lat = math.pi * (j / rows - 0.5)
            row, colour = [], []
            for i in range(cols + 1):
                lon = -math.tau * i / cols
                wide, face = math.cos(lat) * math.sin(lon), math.cos(lat) * math.cos(lon)
                jaw = max(0.0, -math.sin(lat)) * max(0.0, face)
                row.append(put(0.86 * wide * (1.0 - 0.3 * max(0.0, -math.sin(lat))), 0.92 * math.sin(lat) + 0.12, 1.02 * face - 0.12 + 0.25 * jaw))
                colour.append(mix(bone, (0.4, 0.3, 0.2), 0.45 * max(0.0, -math.sin(lat)) + 0.1 * rng.random()))
            grid.append(row)
            tones.append(colour)
        sheet(made, [g[::-1] for g in grid], [t[::-1] for t in tones], OUTER, 1.0, closed=True)
        block = lambda x0, x1, y0, y1, z0, z1, tone, taper=1.0: made.hexa([put(x0 * taper, y0, z1), put(x1 * taper, y0, z1), put(x1, y0, z0), put(x0, y0, z0), put(x0, y1, z1), put(x1, y1, z1), put(x1, y1, z0), put(x0, y1, z0)], tone, OUTER, 0.5, 0.03 * r)
        block(-0.46, 0.46, -0.78, -0.2, 0.2, 1.0, shade(bone, 0.92), 0.78)
        block(-0.4, 0.4, -1.12, -0.84, 0.15, 0.94, shade(bone, 0.8), 0.8)
        for way in (-1, 1):
            made.round([(put(0.36 * way, 0.06, 0.45), 0.25 * r, [1.0, 0.85] * 4), (put(0.35 * way, 0.05, 0.85), 0.24 * r, [1.0, 0.85] * 4)], HOLLOW, OUTER, 0.5, 8, capped=True)
        block(-0.09, 0.09, -0.42, -0.16, 0.8, 1.02, HOLLOW)
        block(-0.36, 0.36, -0.85, -0.77, 0.3, 0.97, HOLLOW, 0.8)
        if horns:
            for way in (-1, 1):
                points = [put(0.7 * way, 0.55, 0.0), put(1.5 * way, 0.75, 0.05), put(2.0 * way, 1.45, 0.15), put(1.95 * way, 2.15, 0.3)]
                made.round([(p, s * r, [1.0] * 6) for p, s in zip(points, (0.3, 0.24, 0.14, 0.0), strict=True)], shade(bone, 0.55), OUTER, 0.4, 6, east=OUT, tones=[shade(BONE, v) for v in (0.6, 0.42, 0.25, 0.12)])


def rag(made, x, y, z, length, wide):
    with own(made) as rng:
        tone = mix(hide(rng), (0.45, 0.1, 0.06), rng.uniform(0.3, 0.9))
        sway = rng.uniform(-0.12, 0.12)
        grid = [[(x + s * wide / 2 * (1 - 0.5 * v) + sway * v, y - length * v * (1.0 if s < 0 else rng.uniform(0.8, 1.0)), z + 0.05 * v) for s in (-1, 1)] for v in (1.0, 0.5, 0.0)]
        sheet(made, grid, [[shade(tone, 0.6)] * 2, [tone] * 2, [tone] * 2], FRAME, rng.uniform(0, 8), both=0.7)


def skull_pole(name, level=NEAR):
    made = part(name, "orc_bone", level)
    made.dirt = foot_dirt(0.5, 0.02, 0.4)
    rng = made.rng
    log(made, (0.0, -0.3, 0.0), (0.04, 5.0, 0.0), 0.14, weathered(rng), 0.15, 8, 0.0, blunt=True)
    log(made, (-1.25, 4.1, 0.0), (1.25, 4.25, 0.0), 0.075, browned(rng), 0.15, 7, 0.0, blunt=True)
    log(made, (-0.85, 2.75, 0.0), (0.9, 2.6, 0.0), 0.065, weathered(rng), 0.15, 7, 0.0, blunt=True)
    skull(made, (0.04, 5.25, 0.04), 0.0, 0.4, horns=True)
    for x, y, turn, r in ((-1.1, 4.38, 0.35, 0.25), (1.12, 4.52, -0.4, 0.26), (-0.75, 2.98, 0.3, 0.22), (0.8, 2.86, -0.3, 0.23), (0.02, 3.55, 0.1, 0.24), (0.02, 1.95, -0.15, 0.25)):
        skull(made, (x, y, 0.05 if abs(x) > 0.1 else 0.24), turn, r)
    for x, y in ((-0.55, 4.1), (0.5, 4.15), (0.95, 4.15), (-0.35, 2.7), (0.4, 2.65)):
        rag(made, x, y, 0.1, rng.uniform(0.6, 1.1), rng.uniform(0.22, 0.34))
    for y in (1.1, 4.0):
        made.box((-0.19, y, -0.19), (0.19, y + 0.14, 0.19), hide(rng), FRAME, 0.9, 0.02)
    return made


def hide_panel(made, x0, x1, y0, y1, z, slot=OUTER):
    with own(made) as rng:
        cols, rows = (6, 4) if made.level == NEAR else (2, 1)
        skins = [hide(rng) for _ in range(3)]
        seed, waves = rng.uniform(0, 8), [rng.uniform(0.0, 0.3) for _ in range(7)]
        grid, tones = [], []
        for j in range(rows + 1):
            v = j / rows
            row, colour = [], []
            for i in range(cols + 1):
                u = i / cols
                sag = 0.12 * math.sin(math.pi * u) * math.sin(math.pi * min(v + 0.1, 1.0)) + 0.05 * math.sin(9 * u + seed)
                low = y0 + waves[i * 6 // cols] - 0.1
                row.append((x0 + (x1 - x0) * u, low + (y1 - 0.08 * math.sin(math.pi * u * 3) ** 2 - low) * v, z + sag))
                colour.append(mix(skins[min(2, int(u * 3))], MUD, 0.7 * max(0.0, 1.0 - 2.5 * v)))
            grid.append(row)
            tones.append(colour)
        sheet(made, grid, tones, slot, seed, both=0.75)


def tower_legs(name, level=NEAR):
    made = part(name, "orc_tower", level)
    made.dirt = foot_dirt(0.6, 0.04, 0.45)
    rng = made.rng
    xs = (-LEG_X, 0.0, LEG_X)
    for x in xs:
        for z in (-LEG_Z, LEG_Z):
            log(made, (x, -0.3, z), (x + rng.uniform(-0.05, 0.05), DECK - 0.1, z), 0.23 if x else 0.27, timber(rng), 0.1, 8, 0.0, blunt=True)
    for z in (-LEG_Z, LEG_Z):
        for y in (1.0, 3.0):
            log(made, (-LEG_X - 0.4, y + rng.uniform(-0.1, 0.1), z * 1.09), (LEG_X + 0.4, y + rng.uniform(-0.1, 0.1), z * 1.09), 0.1, timber(rng), 0.12, 7, 0.0, blunt=True)
        for way in (1, -1):
            brace(made, (-LEG_X * way, 0.2, z), (0.0, 3.1, z), OUT, 0.08, 0.11, timber(rng), TURNED, 4)
    for x in xs:
        hewn(made, (x, 2.0, -LEG_Z), (x, 2.0, LEG_Z), EAST, UP, 0.1, 0.1, timber(rng), BASE, 4)
    hide_panel(made, -LEG_X + 0.15, -0.2, 0.35, 3.5, LEG_Z + 0.05)
    hide_panel(made, 0.2, LEG_X - 0.15, 0.35, 3.5, LEG_Z + 0.05)
    hide_panel(made, -LEG_X + 0.15, LEG_X - 0.15, 0.35, 3.5, -LEG_Z - 0.05)
    steps, z = 11, -LEG_Z - 1.0
    x0, x1 = -LEG_X + 0.4, LEG_X - 0.2
    for k in range(steps):
        x, y = x0 + (x1 - x0) * k / (steps - 1), 0.4 + (DECK - 0.55) * k / (steps - 1)
        lath(made, (x, y, z - 0.5 + rng.uniform(-0.08, 0.08)), (x, y + rng.uniform(-0.03, 0.03), z + 0.5), EAST, UP, 0.19, 0.05, mix(plank_tone(rng), MUD, rng.uniform(0.1, 0.6)))
    for side in (-0.5, 0.5):
        brace(made, (x0 - 0.3, 0.1, z + side), (x1 + 0.2, DECK - 0.1, z + side), OUT, 0.1, 0.13, timber(rng), TURNED, 6)
    mud(made, LEG_X)
    return made


def tower_cab(name, level=NEAR):
    made = part(name, "orc_tower", level)
    made.dirt = lambda p: 0.04
    rng = made.rng
    for x in (-CAB_X + 0.3, -1.2, 1.2, CAB_X - 0.3):
        hewn(made, (x, DECK - 0.36, -CAB_Z - 0.2), (x, DECK - 0.36, CAB_Z + 0.2), EAST, UP, 0.12, 0.13, timber(rng), BASE, 4)
    z = -CAB_Z
    while z < CAB_Z - 0.02:
        wide = min(rng.uniform(0.2, 0.36), CAB_Z - z)
        tone = mix(shade(weathered(rng) if rng.random() < 0.8 else browned(rng), 0.8), MUD, rng.uniform(0.1, 0.6))
        level_ = DECK - 0.06 + rng.uniform(-0.02, 0.02)
        lath(made, (-CAB_X + rng.uniform(-0.1, 0.05), level_, z + wide / 2), (CAB_X + rng.uniform(-0.05, 0.1), level_, z + wide / 2), OUT, UP, wide / 2 - 0.006, 0.05, tone, TURNED, 2)
        z += wide
    ring = [(-CAB_X, -CAB_Z), (CAB_X, -CAB_Z), (CAB_X, CAB_Z), (-CAB_X, CAB_Z), (-CAB_X, -CAB_Z)]
    for a, b in pairwise(ring):
        a, b = np.array(a), np.array(b)
        long, done = float(np.linalg.norm(b - a)), 0.0
        while done < long:
            radius = rng.uniform(0.11, 0.2)
            x, z = a + (b - a) * min(1.0, (done + radius) / long)
            top, sharp, tone = DECK + 1.5 + rng.uniform(-0.45, 0.4), rng.uniform(0.35, 0.8), timber(rng)
            if not (x > CAB_X - 0.05 and -1.0 < z < 1.8):
                log(made, (x, DECK - 0.45, z), (x + rng.uniform(-0.04, 0.04), top, z + rng.uniform(-0.04, 0.04)), radius, tone, sharp, 7)
            done += 2 * radius - 0.03
    for way in (1, -1):
        log(made, (-CAB_X - 0.2, DECK + 0.65, (CAB_Z - 0.22) * way), (CAB_X + 0.2, DECK + 0.78, (CAB_Z - 0.22) * way), 0.075, timber(rng), 0.12, 7, 0.0, blunt=True)
        for x in (-CAB_X + 0.15, CAB_X - 0.15):
            log(made, (x, DECK - 0.4, (CAB_Z - 0.15) * way), (x, roof_at(0.0, 1.0 - (CAB_Z - 0.15) / EAVE_Z, way)[1] - 0.22, (CAB_Z - 0.15) * way), 0.17, timber(rng), 0.1, 8, 0.0, blunt=True)
        for k in range(4):
            x = -2.6 + 1.7 * k + rng.uniform(-0.3, 0.3)
            stake(made, (x, DECK + rng.uniform(0.1, 0.5), CAB_Z * way), (rng.uniform(-0.3, 0.3), 0.5, way), rng.uniform(0.7, 1.1), 0.06)
    for x in (-2.4, 2.4):
        log(made, (x, DECK - 0.1, 0.0), (x, CAB_ROOF - 0.05, 0.0), 0.14, timber(rng), 0.1, 7, 0.0, blunt=True)
    return made


EAVE_Y, EAVE_Z, OVER = CAB_ROOF - 3.0, CAB_Z + 0.85, CAB_X + 0.75


def roof_at(u, v, way, lift=0.0):
    reach = 1.0 - v
    sag = 0.16 * (0.5 - 0.5 * math.cos(math.tau * u * 5)) * (0.3 + 0.7 * reach) + 0.1 * math.sin(math.pi * v) * math.sin(math.pi * u)
    slope = unit((0.0, EAVE_Z, CAB_ROOF - EAVE_Y))
    return np.array((-OVER + 2 * OVER * u, CAB_ROOF - (CAB_ROOF - EAVE_Y) * reach - sag, EAVE_Z * reach * way)) + slope * (1, 1, way) * lift


SKINS = ((0.92, 0.78, 0.6), (0.3, 0.26, 0.24), (0.62, 0.6, 0.58), (0.5, 0.35, 0.25), (0.95, 0.9, 0.8), (0.4, 0.36, 0.32))


def tower_roof(name, level=NEAR):
    made = part(name, "orc_hide", level)
    rng = made.rng
    log(made, (-OVER - 0.35, CAB_ROOF - 0.06, 0.0), (OVER + 0.35, CAB_ROOF - 0.1, 0.0), 0.13, browned(rng), 0.4, 8, 1.0, FRAME)
    for way in (1, -1):
        log(made, (-OVER - 0.1, EAVE_Y - 0.12, (EAVE_Z - 0.25) * way), (OVER + 0.1, EAVE_Y - 0.12, (EAVE_Z - 0.25) * way), 0.09, weathered(rng), 0.12, 7, 0.0, FRAME, blunt=True)
        for k in range(6):
            u = k / 5 * 0.96 + 0.02
            log(made, roof_at(u, -0.04, way, -0.1), roof_at(u, 1.0, way, -0.12), 0.07, timber(rng), 0.1, 6, 0.0, FRAME, blunt=True)
        order, k = rng.sample(range(6), 6), 0
        for row, (v0, v1) in enumerate(((-0.07, 0.42), (0.34, 0.76), (0.68, 1.04))):
            cuts = [0.0 - 0.02] + [c + rng.uniform(-0.05, 0.05) for c in ((0.24, 0.5, 0.76) if row % 2 else (0.34, 0.68))] + [1.02]
            for i in range(len(cuts) - 1):
                skin = SKINS[order[k % 6]]
                k += 1
                with own(made) as rng_:
                    cols, rows = (6, 4) if made.level == NEAR else (3, 1)
                    wave, seed = [rng_.uniform(0, 6.28) for _ in range(4)], rng_.uniform(0, 8)
                    lift = 0.03 + 0.035 * row + 0.018 * (i % 2)
                    grid, tones = [], []
                    for j in range(rows + 1):
                        line, colour = [], []
                        for c in range(cols + 1):
                            p, q = c / cols, j / rows
                            u = cuts[i] - 0.03 + (cuts[i + 1] - cuts[i] + 0.06) * p + 0.018 * math.sin(8 * q + wave[0]) * (1 if p in (0.0, 1.0) else 0)
                            v = v0 + (v1 - v0) * q - (0.07 * (0.5 + 0.5 * math.sin(7 * p + wave[1])) + 0.05 * rng_.random()) * (1.0 - q) ** 3
                            line.append(roof_at(u, v, way, lift))
                            rim = p in (0.0, 1.0) or q == 0.0
                            colour.append(shade(skin, (0.55 if rim else 1.0) * (0.88 + 0.24 * rng_.random())))
                        grid.append(line)
                        tones.append(colour)
                    if way < 0:
                        grid, tones = [g[::-1] for g in grid], [t[::-1] for t in tones]
                    sheet(made, grid, tones, BASE, seed, both=0.7)
                    if made.level == NEAR:
                        for q in np.linspace(0.08, 0.92, 8):
                            u = cuts[i] - 0.015
                            a, b = roof_at(u - 0.013, v0 + (v1 - v0) * q, way, lift + 0.045), roof_at(u + 0.013, v0 + (v1 - v0) * (q + 0.03), way, lift + 0.045)
                            up = np.array((0.0, 0.02, -0.012 * way))
                            ring = [a - up, b - up, b + up, a + up]
                            made.quad(ring if way > 0 else ring[::-1], (0.1, 0.075, 0.055), BASE, 0.3)
        for centre, low, wide, tall in ((0.17, 0.3, 0.2, 0.42), (0.6, 0.02, 0.24, 0.4), (0.86, 0.48, 0.2, 0.46)):
            with own(made) as rng_:
                strands = 16 if made.level == NEAR else 5
                bright = rng_.uniform(0.75, 1.0)
                for layer in range(3 if made.level == NEAR else 1):
                    v0 = low + tall * layer / 3
                    grid, tones = [[], [], []], [[], [], []]
                    for c in range(strands + 1):
                        u = centre - wide / 2 + wide * c / strands
                        rag_ = rng_.uniform(0.0, 0.1)
                        value = bright * rng_.uniform(0.6, 1.0)
                        for j, (v, lift) in enumerate(((v0 - rag_, 0.15), (v0 + tall * 0.2, 0.2), (v0 + tall * (0.5 if made.level == NEAR else 1.0), 0.13))):
                            grid[j].append(roof_at(u + rng_.uniform(-0.006, 0.006), v, way, lift + 0.02 * layer + rng_.uniform(-0.015, 0.015)))
                            tones[j].append((value, value * 0.86, value * 0.58) if j else (value * 0.7, value * 0.56, value * 0.36))
                    if way < 0:
                        grid, tones = [g[::-1] for g in grid], [t[::-1] for t in tones]
                    sheet(made, grid, tones, OUTER, rng_.uniform(0, 8), both=0.5)
        for u in (0.05, 0.36, 0.73, 0.97):
            log(made, roof_at(u, -0.09, way, 0.24), roof_at(u + rng.uniform(-0.04, 0.04), 1.05, way, 0.22), 0.055, weathered(rng), 0.12, 6, 0.0, FRAME, blunt=True)
    return made


def gate_far(name):
    made = part(name, "orc_timber", FAR)
    rng = made.rng
    for way in (1, -1):
        x = PILLAR_X * way
        made.round([((x, y, PILLAR_Z), r, [1.0, 0.75] * 3) for y, r in ((-0.1, 1.0), (3.0, 0.85), (6.0, 0.8), (8.2, 0.6))], (0.22, 0.22, 0.22), FRAME, 1.0, 6, 0.0, capped=True)
        saw(made, min(2.3 * way, 4.0 * way), max(2.3 * way, 4.0 * way), -0.15, HIGH_WALK, 3)
    made.box((-2.25, 0.0, 0.02), (2.25, 4.2, 0.12), (0.03, 0.03, 0.034), BASE, 1.0, 0.0)
    for k in range(7):
        spike(made, (-1.8 + 0.6 * k, 4.1, 0.1), UP, 0.8, 0.1, SOOT, BASE, 4, OUT)
    saw(made, -2.3, 2.3, GATE_CLEAR, HIGH_WALK, 7)
    made.box((-4.0, DECK - 0.3, -3.0), (4.0, DECK, -0.2), weathered(rng), BASE, 1.0, 0.0)
    return made


def tower_far(name):
    made = part(name, "orc_tower", FAR)
    rng = made.rng
    for x in (-LEG_X, LEG_X):
        for z in (-LEG_Z, LEG_Z):
            made.box((x - 0.22, -0.2, z - 0.22), (x + 0.22, EAVE_Y + 0.5, z + 0.22), browned(rng), BASE, 1.0, 0.0, skip=("under", "top"))
    for z in (-LEG_Z, LEG_Z):
        hide_panel(made, -LEG_X, LEG_X, 0.4, 3.5, z)
    made.box((-CAB_X, DECK - 0.4, -CAB_Z), (CAB_X, DECK, CAB_Z), weathered(rng), BASE, 1.0, 0.0)
    for way in (1, -1):
        saw(made, -CAB_X, CAB_X, DECK - 0.4, DECK + 1.55, 7, CAB_Z * way, 0.12)
        grid = [[roof_at(u, v, way) for u in (0.0, 0.34, 0.34, 0.68, 0.68, 1.0)] for v in (-0.05, 0.5, 1.0)]
        tones = [[shade(SKINS[(j + c // 2) % 6], 0.9) for c in range(6)] for j in range(3)]
        if way < 0:
            grid, tones = [g[::-1] for g in grid], [t[::-1] for t in tones]
        sheet(made, grid, tones, OUTER, 1.0, both=0.6)
    return made


def pole_far(name):
    made = part(name, "orc_bone", FAR)
    made.box((-0.12, -0.2, -0.12), (0.12, 5.0, 0.12), weathered(made.rng), BASE, 1.0, 0.0, skip=("under",))
    made.box((-1.25, 4.1, -0.07), (1.25, 4.24, 0.07), browned(made.rng), BASE, 1.0, 0.0)
    for x, y, r in ((0.04, 5.3, 0.4), (-1.1, 4.4, 0.25), (1.12, 4.5, 0.25), (-0.75, 3.0, 0.22), (0.8, 2.9, 0.22), (0.02, 3.5, 0.24), (0.02, 1.95, 0.24)):
        made.round([((x, y - r, 0.12), r * 0.6, [1.0] * 5), ((x, y + 0.1 * r, 0.12), r, [1.0] * 5), ((x, y + r, 0.12), 0.0, [1.0] * 5)], BONE, OUTER, 1.0, 5)
    return made


def stump(name):
    made = part(name, "orc_timber")
    made.dirt = foot_dirt(0.25, 0.05, 0.6)
    rng = made.rng
    radius, height = rng.uniform(0.35, 0.55), rng.uniform(0.35, 0.7)
    wave = [1.0 + rng.uniform(-0.18, 0.18) for _ in range(9)]
    foot = [w * (1.0 + 0.5 * (k % 3 == 0)) for k, w in enumerate(wave)]
    burn, bark = charred(rng), barky(rng)
    rings = [((0.0, -0.15, 0.0), radius * 1.7, foot), ((0.0, 0.1, 0.0), radius * 1.15, foot), ((0.0, height * 0.6, 0.0), radius, wave), ((0.0, height, 0.0), radius * 0.95, wave)]
    made.round(rings, mix(weathered(rng), burn, 0.45), BASE, rng.uniform(0, 8), 9, 0.0, [mix(bark, MUD, 0.7), mix(bark, burn, 0.4), mix(bark, burn, 0.8), burn], capped=True)
    return made


PARTS = {
    "palisade-run-a": lambda n: run(n, False),
    "palisade-run-b": lambda n: run(n, False),
    "palisade-walk-a": lambda n: run(n, True),
    "palisade-walk-b": lambda n: run(n, True),
    "palisade-patched": lambda n: run(n, True, patched=True),
    "palisade-run-a-mid": lambda n: run(n, False, MID),
    "palisade-run-b-mid": lambda n: run(n, False, MID),
    "palisade-walk-a-mid": lambda n: run(n, True, MID),
    "palisade-walk-b-mid": lambda n: run(n, True, MID),
    "palisade-patched-mid": lambda n: run(n, True, MID, True),
    "palisade-run-a-far": lambda n: run_far(n, False),
    "palisade-walk-a-far": run_far,
    "gate-frame": gate_frame,
    "gate-frame-mid": lambda n: gate_frame(n, MID),
    "gate-leaf": gate_leaf,
    "gate-leaf-mid": lambda n: gate_leaf(n, MID),
    "gate-pillar": gate_pillar,
    "gate-pillar-mid": lambda n: gate_pillar(n, MID),
    "gate-far": gate_far,
    "skull-pole": skull_pole,
    "skull-pole-mid": lambda n: skull_pole(n, MID),
    "skull-pole-far": pole_far,
    "tower-legs": tower_legs,
    "tower-legs-mid": lambda n: tower_legs(n, MID),
    "tower-cab": tower_cab,
    "tower-cab-mid": lambda n: tower_cab(n, MID),
    "tower-roof": tower_roof,
    "tower-roof-mid": lambda n: tower_roof(n, MID),
    "tower-far": tower_far,
    "scene-stump-a": stump,
    "scene-stump-b": stump,
}


def main():
    parser = argparse.ArgumentParser(description="Models the orc family's palisade, walk, gate and guard tower (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        made = make(name)
        rows, order = made.arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, made.finish, rows, order))
        print("orc_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
