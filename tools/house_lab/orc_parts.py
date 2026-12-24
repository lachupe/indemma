from __future__ import annotations

import argparse
import math
import os
import random

import numpy as np

from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, band, bark_wave, foot_dirt, glb, iron_tone, muted, rivet, unit

FINISH = "orc_timber"
RUN_LONG = 8.0
LOG_PITCH = 0.4
LOGS = 20
DECK = 4.9
HIGH = 6.4
OPEN_HALF = 2.2
POST_HALF = 0.5
GATE_CLEAR = 4.07
LEG_X, LEG_Z = 3.2, 2.6
CAB_X, CAB_Z = 3.5, 3.0
CAB_ROOF = 8.7
EAST = (1.0, 0.0, 0.0)
UP = (0.0, 1.0, 0.0)
OUT = (0.0, 0.0, 1.0)


def timber(rng, dark=0.0):
    red, green, blue = muted(rng, 0.86 - dark, 0.2, 0.05)
    return (red * 0.92, green * 0.84, blue * 0.78)


def charred(rng):
    value = rng.uniform(0.14, 0.24)
    return (value * 1.08, value, value * 0.92)


def hide(rng):
    value = rng.uniform(0.5, 0.68)
    return (value, value * 0.84, value * 0.66)


def mix(a, b, share):
    return tuple(x * (1 - share) + y * share for x, y in zip(a, b, strict=True))


def log(made, foot, head, radius, tone, sharp=0.9, sides=8, burnt=1.0, slot=BASE):
    foot, head = np.asarray(foot, float), np.asarray(head, float)
    length = float(np.linalg.norm(head - foot))
    way = (head - foot) / length
    rng = made.rng
    cut = max(length - sharp, length * 0.5)
    marks = [(0.0, 1.04), (cut * 0.5, 1.0), (cut, 0.96), (cut + (length - cut) * 0.55, 0.52), (length, 0.0)]
    wave = bark_wave(rng, 8)[:sides]
    char = charred(rng)
    tones = [tone, tone, mix(tone, char, 0.45 * burnt), mix(tone, char, 0.9 * burnt), char]
    rings = [(foot + way * d, radius * s, wave) for d, s in marks]
    made.round(rings, tone, slot, rng.uniform(0, 8), sides, rng.uniform(0, math.tau), tones)


def spike(made, at, way, length, radius, sides=5):
    at, way = np.asarray(at, float), unit(way)
    wave = [1.0] * sides
    made.round([(at, radius, wave), (at + way * length, 0.0, wave)], iron_tone(made.rng), OUTER, 0.4, sides, east=EAST)


def plank_run(made, x0, x1, y, z, wide, thick, tone_of, pieces=4):
    made.beam((x0, y, z), (x1, y, z), OUT, UP, wide / 2, thick / 2, tone_of(), TURNED, made.rng.uniform(0, 8), pieces, 0.02, 0.01, 0.06)


def footing(made, half, deep, near):
    rng = made.rng
    x = -half
    while x < half - 0.3:
        wide = rng.uniform(0.5, 1.0)
        x1 = min(half, x + wide)
        high = rng.uniform(0.18, 0.42)
        for way in (1, -1):
            z0 = way * rng.uniform(0.12, 0.2)
            z1 = way * (deep + rng.uniform(-0.08, 0.12))
            low, top = sorted((z0, z1))
            made.box((x + 0.01, -0.05, low), (x1 - 0.01, high, top), muted(rng, 0.62, 0.14), FRAME, rng.uniform(0, 8), 0.05, 0.3)
        x = x1
        if not near:
            x += 0.4


def run_logs(made, near, notches=()):
    rng = made.rng
    sides = 8 if near else 5
    half = RUN_LONG / 2
    for i in range(LOGS):
        x = -half + LOG_PITCH * (i + 0.5)
        radius = LOG_PITCH * 0.5 * rng.uniform(0.8, 1.3)
        z = rng.uniform(-0.05, 0.05)
        lean = (rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04))
        top = HIGH + rng.uniform(-0.9, 0.3)
        if i in notches:
            top = DECK + 0.62
        elif rng.random() < 0.14:
            top = HIGH - rng.uniform(1.2, 2.2)
        log(made, (x, -0.15, z), (x + lean[0] * top, top, z + lean[1] * top), radius, timber(rng), 0.95 if top > HIGH - 1.0 else 0.5, sides)


def run_rails(made, levels, near):
    rng, half = made.rng, RUN_LONG / 2
    for y in levels:
        split = rng.uniform(-1.2, 1.2)
        for a, b in ((-half, split - 0.01), (split + 0.01, half)):
            level = y + rng.uniform(-0.03, 0.03)
            made.beam((a, level, -0.33), (b, level, -0.33), OUT, UP, 0.1, 0.12, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 4 if near else 1, 0.035, 0.012, 0.1)
        if near:
            made.box((split - 0.22, y - 0.05, -0.46), (split + 0.22, y + 0.05, -0.43), iron_tone(rng), OUTER, 0.1, 0.006)
            for k in range(0, LOGS, 3):
                x = -half + LOG_PITCH * (k + 0.5)
                tie = hide(rng)
                made.box((x - 0.07, y - 0.22 - rng.uniform(0, 0.2), -0.44), (x + 0.07, y + 0.1, -0.41), tie, BASE, rng.uniform(0, 8), 0.012)


def outward(made, near):
    rng, half = made.rng, RUN_LONG / 2
    count = 9 if near else 5
    pitch = RUN_LONG / count
    for i in range(count):
        x = -half + pitch * (i + 0.5) + rng.uniform(-0.12, 0.12)
        aim = rng.uniform(-0.25, 0.25)
        log(made, (x, 0.35, 0.3), (x + aim, 2.25 + rng.uniform(-0.2, 0.25), 2.0 + rng.uniform(-0.15, 0.2)), 0.085, timber(rng, 0.1), 1.1, 6 if near else 4)
    if near:
        for i in range(12):
            x = -half + RUN_LONG * (i + rng.uniform(0.2, 0.8)) / 12
            y = rng.uniform(3.0, 4.6)
            spike(made, (x, y, 0.2), (rng.uniform(-0.2, 0.2), 0.25, 1.0), rng.uniform(0.28, 0.45), 0.055)


def deck_for(made, near):
    rng, half = made.rng, RUN_LONG / 2
    for k in range(7):
        z = -2.95 + 0.42 * k
        a, b = (-half, half) if rng.random() < 0.6 else (-half, half - 0.02)
        plank_run(made, a, b, DECK - 0.07, z, 0.4, 0.12, lambda: timber(rng, 0.08), 4 if near else 1)
    for x in (-3.6, -1.8, 0.0, 1.8, 3.6):
        made.beam((x, DECK - 0.3, -3.1), (x, DECK - 0.3, -0.1), EAST, UP, 0.11, 0.12, timber(rng, 0.1), BASE, rng.uniform(0, 8), 2, 0.03, 0.01, 0.05)
    for x in (-3.7, 0.0, 3.7):
        made.beam((x, 0.0, -2.9), (x, DECK - 0.4, -2.9), EAST, OUT, 0.17, 0.17, timber(rng, 0.1), BASE, rng.uniform(0, 8), 5, 0.05, 0.015, 0.1)
        a, b = np.array((x, 1.7, -2.9)), np.array((x, DECK - 0.45, -0.45))
        way = unit(b - a)
        made.beam(a, b, EAST, np.cross(EAST, way), 0.1, 0.12, timber(rng, 0.1), BASE, rng.uniform(0, 8), 3, 0.03, 0.01, 0.05)
        made.beam((x, DECK + 0.1, -3.0), (x, DECK + 1.0, -3.0), EAST, OUT, 0.08, 0.08, timber(rng), BASE, rng.uniform(0, 8), 2, 0.02, 0.01)
    made.beam((-half, DECK + 0.92, -3.0), (half, DECK + 0.92, -3.0), OUT, UP, 0.07, 0.08, timber(rng, 0.05), TURNED, 1.5, 4, 0.03, 0.01)


def run(name, walk, near=True):
    made = Part(name)
    made.rng = random.Random(name.removesuffix("-mid"))
    made.hold = (RUN_LONG / 2 + 0.001, 1e6)
    made.dirt = foot_dirt(0.9, 0.14, 0.95)
    run_logs(made, near, notches=(4, 5, 14, 15) if walk else ())
    run_rails(made, (1.5, 3.4, 5.6) if walk else (1.5, 3.8), near)
    outward(made, near)
    footing(made, RUN_LONG / 2, 0.42, near)
    if walk:
        deck_for(made, near)
    return made


def gate_frame(name):
    made = Part(name)
    made.dirt = foot_dirt(0.8, 0.16)
    rng = made.rng
    centre = OPEN_HALF + POST_HALF
    for z in (0.0, -2.6):
        for way in (1, -1):
            x = centre * way
            made.beam((x, 0.0, z), (x, 5.2, z), EAST, OUT, POST_HALF, 0.42, timber(rng, 0.05), BASE, rng.uniform(0, 8), 7, 0.07, 0.035, 0.1)
            for y in (0.7, 2.3, 3.7):
                band(made, x, POST_HALF, 0.42, y, 0.16)
            log(made, (x, 5.15, z), (x + rng.uniform(-0.04, 0.04), 7.5, z), 0.24, timber(rng, 0.1), 1.2, 8)
        made.beam((-centre - 0.4, GATE_CLEAR + 0.28, z), (centre + 0.4, GATE_CLEAR + 0.28, z), OUT, UP, 0.42, 0.28, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 9, 0.06, 0.03, 0.1)
    for x in (-3.65, -2.45, -1.25, 0.0, 1.25, 2.45, 3.65):
        made.beam((x, DECK - 0.3, -3.1), (x, DECK - 0.3, 1.1), EAST, UP, 0.12, 0.12, timber(rng, 0.1), BASE, rng.uniform(0, 8), 4, 0.03, 0.01, 0.05)
    for k in range(10):
        z = -3.0 + 0.42 * k
        plank_run(made, -4.0, 4.0, DECK - 0.07, z, 0.4, 0.12, lambda: timber(rng, 0.08), 5)
    for way in (1, -1):
        x = centre * way
        a, b = np.array((x, 3.3, 0.35)), np.array((x, DECK - 0.4, 1.05))
        way_to = unit(b - a)
        made.beam(a, b, EAST, np.cross(EAST, way_to), 0.12, 0.14, timber(rng, 0.1), BASE, rng.uniform(0, 8), 3, 0.03, 0.01, 0.05)
    half = centre + POST_HALF
    for i in range(int((half * 2) / LOG_PITCH)):
        x = -half + LOG_PITCH * (i + 0.5)
        if abs(x) < 0.0:
            continue
        top = HIGH + rng.uniform(-0.45, 0.2)
        notch = i in (3, 4, 14, 15)
        log(made, (x, DECK - 0.1, 0.0), (x + rng.uniform(-0.02, 0.02), DECK + 0.62 if notch else top, 0.0), LOG_PITCH * 0.55, timber(rng), 0.9, 8)
    for x in (-3.7, -1.9, 0.0, 1.9, 3.7):
        log(made, (x, DECK, 1.05), (x, DECK + 1.15, 1.05), 0.1, timber(rng, 0.05), 0.5, 6)
    for y in (DECK + 0.55, DECK + 1.0):
        made.beam((-4.0, y, 1.05), (4.0, y, 1.05), OUT, UP, 0.07, 0.09, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 5, 0.03, 0.01)
    for i in range(10):
        x = -3.6 + 0.8 * i + rng.uniform(-0.1, 0.1)
        spike(made, (x, DECK + 0.5 + rng.uniform(0, 0.4), 1.12), (rng.uniform(-0.15, 0.15), 0.3, 1.0), 0.4, 0.05)
    return made


def gate_leaf(name):
    made = Part(name)
    made.dirt = foot_dirt(0.7, 0.2)
    rng = made.rng
    high = GATE_CLEAR - 0.1
    edges = np.linspace(0.03, OPEN_HALF - 0.03, 6)
    for a, b in zip(edges[:-1], edges[1:], strict=True):
        wide = (b - a) / 2 - rng.uniform(0.004, 0.012)
        made.beam(((a + b) / 2, 0.08 + rng.uniform(0, 0.05), 0.12), ((a + b) / 2, high - rng.uniform(0, 0.12), 0.12), EAST, OUT, wide, 0.09 + rng.uniform(-0.01, 0.01), timber(rng, 0.14), BASE, rng.uniform(0, 8), 5, 0.02, 0.008)
    ledges = (0.6, 1.95, 3.3)
    for y in ledges:
        made.beam((0.04, y, -0.02), (OPEN_HALF - 0.04, y, -0.02), OUT, UP, 0.09, 0.13, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 4, 0.025, 0.008, 0.05)
    a, b = np.array((0.2, 0.85, -0.03)), np.array((OPEN_HALF - 0.2, 3.1, -0.03))
    way = unit(b - a)
    made.beam(a, b, OUT, np.cross(OUT, way), 0.07, 0.12, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 4, 0.025, 0.008, 0.05)
    for y in ledges:
        tone = iron_tone(rng)
        made.hexa([(0.0, y - 0.1, 0.25), (OPEN_HALF + 0.02, y - 0.06, 0.25), (OPEN_HALF + 0.02, y - 0.06, 0.2), (0.0, y - 0.1, 0.2),
                   (0.0, y + 0.1, 0.25), (OPEN_HALF + 0.02, y + 0.06, 0.25), (OPEN_HALF + 0.02, y + 0.06, 0.2), (0.0, y + 0.1, 0.2)], tone, OUTER, y, 0.008)
        for k in range(7):
            rivet(made, (0.2 + 0.3 * k, y + (0.025 if k % 2 else -0.025), 0.252), 1, 0.034)
        for d in (-0.19, 0.0, 0.19):
            made.round([((OPEN_HALF - 0.02, y + d, 0.0), 0.06, [1.0] * 8), ((OPEN_HALF - 0.02, y + d, 0.5), 0.06, [1.0] * 8)], tone, OUTER, 0.2, 8, capped=True)
    for x in (0.55, 1.45):
        made.box((x - 0.07, 0.15, 0.2), (x + 0.07, high - 0.15, 0.24), iron_tone(rng), OUTER, 0.3, 0.008)
    for k in range(8):
        spike(made, (0.35 + 0.22 * k, 0.9 + (k % 4) * 0.7, 0.24), (0.0, 0.0, 1.0), rng.uniform(0.28, 0.38), 0.05)
    return made


def pole(made, x, z, top, tone, radius=0.2):
    log(made, (x, -0.3, z), (x + made.rng.uniform(-0.02, 0.02), top, z), radius, tone, 0.4, 8, 0.3)


def hide_panel(made, x0, x1, y0, y1, z, rng, flap=False):
    cols, rows = 5, 3
    grid = []
    for j in range(rows + 1):
        row = []
        for i in range(cols + 1):
            u, v = i / cols, j / rows
            sag = 0.12 * math.sin(math.pi * u) * math.sin(math.pi * min(v + 0.1, 1.0))
            ragged = rng.uniform(0.0, 0.25) if j == 0 else 0.0
            row.append((x0 + (x1 - x0) * u, y0 + ragged + (y1 - y0 - ragged) * v, z + sag))
        grid.append(row)
    for j in range(rows):
        for i in range(cols):
            tone = hide(rng)
            made.quad([grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]], tone, BASE, rng.uniform(0, 8), soil=0.3)
            made.quad([grid[j][i + 1], grid[j][i], grid[j + 1][i], grid[j + 1][i + 1]], [c * 0.8 for c in tone], BASE, rng.uniform(0, 8), soil=0.3)


def tower_legs(name):
    made = Part(name)
    made.dirt = foot_dirt(0.9, 0.16, 0.95)
    rng = made.rng
    xs = (-LEG_X, 0.0, LEG_X)
    for x in xs:
        for z in (-LEG_Z, LEG_Z):
            pole(made, x, z, DECK - 0.1, timber(rng, 0.08), 0.22 if x else 0.26)
    for z in (-LEG_Z, LEG_Z):
        for y in (1.0, 3.0):
            made.beam((-LEG_X - 0.2, y, z), (LEG_X + 0.2, y, z), OUT, UP, 0.1, 0.12, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 5, 0.03, 0.01, 0.1)
        for a, b in (((-LEG_X, 0.2, z), (0.0, 3.1, z)), ((LEG_X, 0.2, z), (0.0, 3.1, z))):
            way = unit(np.array(b) - np.array(a))
            made.beam(a, b, OUT, np.cross(OUT, way), 0.08, 0.11, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 4, 0.03, 0.01, 0.1)
    for x in xs:
        made.beam((x, 2.0, -LEG_Z), (x, 2.0, LEG_Z), EAST, UP, 0.1, 0.1, timber(rng, 0.1), BASE, rng.uniform(0, 8), 4, 0.03, 0.01, 0.1)
    hide_panel(made, -LEG_X + 0.25, -0.3, 0.35, 3.4, LEG_Z + 0.05, rng)
    hide_panel(made, 0.3, LEG_X - 0.25, 0.35, 3.4, LEG_Z + 0.05, rng)
    hide_panel(made, -LEG_X + 0.25, LEG_X - 0.25, 0.35, 3.4, -LEG_Z - 0.05, rng)
    hide_panel(made, -LEG_X + 0.25, -0.3, 0.8, 3.6, 0.0, rng)
    steps = 11
    run_x0, run_x1 = -LEG_X + 0.4, LEG_X - 0.2
    z = -LEG_Z - 1.0
    for k in range(steps):
        x = run_x0 + (run_x1 - run_x0) * k / (steps - 1)
        y = 0.4 + (DECK - 0.55) * k / (steps - 1)
        made.beam((x, y, z - 0.45), (x, y, z + 0.45), EAST, UP, 0.19, 0.07, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 2, 0.025, 0.01, 0.1)
    for side in (-0.5, 0.5):
        a, b = np.array((run_x0 - 0.3, 0.1, z + side)), np.array((run_x1 + 0.2, DECK - 0.1, z + side))
        way = unit(b - a)
        made.beam(a, b, OUT, np.cross(OUT, way), 0.1, 0.13, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 6, 0.03, 0.012, 0.1)
    for k in (3, 7):
        x = run_x0 + (run_x1 - run_x0) * k / (steps - 1)
        pole(made, x, z + 0.5, 0.4 + (DECK - 0.55) * k / (steps - 1) + 0.12, timber(rng, 0.05), 0.07)
    return made


def tower_cab(name):
    made = Part(name)
    made.dirt = lambda p: 0.14
    rng = made.rng
    for x in (-CAB_X + 0.3, -1.8, -0.6, 0.6, 1.8, CAB_X - 0.3):
        made.beam((x, DECK - 0.36, -CAB_Z - 0.1), (x, DECK - 0.36, CAB_Z + 0.1), EAST, UP, 0.12, 0.13, timber(rng, 0.1), BASE, rng.uniform(0, 8), 4, 0.03, 0.01, 0.05)
    for k in range(15):
        z = -CAB_Z + 0.02 + (2 * CAB_Z - 0.04) * k / 14
        plank_run(made, -CAB_X, CAB_X, DECK - 0.1, z, 0.4, 0.12, lambda: timber(rng, 0.08), 3)
    gap_low, gap_high = -1.0, 1.8
    perimeter = []
    for i in range(int(2 * CAB_X / 0.34)):
        x = -CAB_X + 0.17 + 0.34 * i
        perimeter += [(x, -CAB_Z), (x, CAB_Z)]
    for i in range(int(2 * CAB_Z / 0.34)):
        z = -CAB_Z + 0.17 + 0.34 * i
        perimeter += [(-CAB_X, z)]
        if not gap_low < z < gap_high:
            perimeter += [(CAB_X, z)]
    for x, z in perimeter:
        top = DECK + 1.5 + rng.uniform(-0.25, 0.3)
        log(made, (x, DECK - 0.1, z), (x + rng.uniform(-0.02, 0.02), top, z), 0.15, timber(rng), 0.7, 6)
    for z in (-CAB_Z, CAB_Z):
        made.beam((-CAB_X, DECK + 0.7, z), (CAB_X, DECK + 0.7, z), OUT, UP, 0.07, 0.08, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 5, 0.025, 0.01)
    for x, z in ((-CAB_X + 0.1, -CAB_Z + 0.1), (-CAB_X + 0.1, CAB_Z - 0.1), (CAB_X - 0.1, -CAB_Z + 0.1), (CAB_X - 0.1, CAB_Z - 0.1)):
        log(made, (x, DECK - 0.2, z), (x, CAB_ROOF - 1.0, z), 0.17, timber(rng, 0.08), 0.3, 8)
    for x in (-2.4, 2.4):
        log(made, (x, DECK - 0.2, 0.0), (x, CAB_ROOF + 0.05, 0.0), 0.14, timber(rng, 0.08), 0.3, 6)
    log(made, (-CAB_X - 0.9, CAB_ROOF, 0.0), (CAB_X + 0.9, CAB_ROOF, 0.0), 0.15, timber(rng, 0.05), 0.5, 8)
    eave_y, eave_z, over = CAB_ROOF - 1.1, CAB_Z + 0.8, CAB_X + 0.7
    for way in (1, -1):
        made.beam((-over, eave_y, eave_z * way), (over, eave_y, eave_z * way), OUT, UP, 0.07, 0.09, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 6, 0.03, 0.01)
        for k in range(9):
            x = -over + 2 * over * k / 8
            a, b = np.array((x, eave_y, eave_z * way)), np.array((x, CAB_ROOF, 0.0))
            made.beam(a, b, EAST, unit(np.cross(EAST, unit(b - a))), 0.05, 0.06, timber(rng, 0.08), BASE, rng.uniform(0, 8), 2, 0.015, 0.01)
    cols, rows = 10, 4
    for way in (1, -1):
        grid = []
        for j in range(rows + 1):
            row = []
            for i in range(cols + 1):
                u, v = i / cols, j / rows
                x = -over - 0.1 + (2 * over + 0.2) * u
                reach = 1.0 - v
                z = eave_z * reach * way
                y = CAB_ROOF - (CAB_ROOF - eave_y) * reach - 0.14 * math.sin(math.pi * u) * math.sin(math.pi * v) * (0.5 + 0.5 * reach)
                row.append((x, y, z))
            grid.append(row)
        for j in range(rows):
            for i in range(cols):
                tone = mix(hide(rng), (0.12, 0.11, 0.1), 0.35 * (1 - j / rows))
                quad = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
                made.quad(quad if way > 0 else quad[::-1], tone, BASE, rng.uniform(0, 8), soil=0.2)
                made.quad(quad[::-1] if way > 0 else quad, [c * 0.7 for c in tone], BASE, rng.uniform(0, 8), soil=0.2)
    for x in (-CAB_X - 0.9, CAB_X + 0.9):
        spike(made, (x, CAB_ROOF, 0.0), (1.0 if x > 0 else -1.0, 0.3, 0.0), 0.4, 0.07, 6)
    return made


PARTS = {
    "palisade-run-a": lambda n: run(n, False),
    "palisade-run-b": lambda n: run(n, False),
    "palisade-walk-a": lambda n: run(n, True),
    "palisade-walk-b": lambda n: run(n, True),
    "palisade-walk-a-mid": lambda n: run(n, True, False),
    "palisade-run-a-mid": lambda n: run(n, False, False),
    "gate-frame": gate_frame,
    "gate-leaf": gate_leaf,
    "tower-legs": tower_legs,
    "tower-cab": tower_cab,
}


def main():
    parser = argparse.ArgumentParser(description="Models the orc family's palisade, walk, gate and guard tower (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, FINISH, rows, order))
        print("orc_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
