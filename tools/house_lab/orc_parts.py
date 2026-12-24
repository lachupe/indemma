from __future__ import annotations

import math
import random
from contextlib import contextmanager
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, bark_wave, foot_dirt, unit

RUN_LONG = 8.0
DECK = 4.9
OPEN_HALF = 2.2
GATE_CLEAR = 4.07
EAST = (1.0, 0.0, 0.0)
UP = (0.0, 1.0, 0.0)
OUT = (0.0, 0.0, 1.0)
NEAR = 0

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


BROKEN = (-0.8, 0.4)


def screen(made, x0, x1, top, foot=-0.15, z=-0.27, skip=None):
    with own(made) as rng:
        x = x0
        while x < x1 + 0.05:
            high = top(x) if callable(top) else top
            if not (skip and skip[0] < x < skip[1]):
                log(made, (x, foot, z), (x, high - rng.uniform(0.0, 0.35), z + 0.02), 0.205, shade(timber(rng), 0.62), 0.45, 5, plain=True)
            x += 0.29


def run_logs(made, high, broken=False):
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
        if broken and BROKEN[0] <= x <= BROKEN[1]:
            top, sharp, blunt = height, 0.15, True
        elif short:
            top = high - shortfall
        log(made, (x, -0.15, z), (x + lean[0] * top / 5, top, z + lean[1] * top / 5), radius, tone, sharp, 8, burnt, blunt=blunt)
        edge = x + radius
    screen(made, -half + 0.06, half - 0.06, high - 0.3, skip=BROKEN if broken else None)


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


SKINS = ((0.92, 0.78, 0.6), (0.3, 0.26, 0.24), (0.62, 0.6, 0.58), (0.5, 0.35, 0.25), (0.95, 0.9, 0.8), (0.4, 0.36, 0.32))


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
