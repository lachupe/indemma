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
HIGH_WALK = 5.9
HIGH_PLAIN = 5.0
OPEN_HALF = 2.2
POST_HALF = 0.5
GATE_CLEAR = 4.07
LEG_X, LEG_Z = 3.2, 2.6
CAB_X, CAB_Z = 3.5, 3.0
CAB_ROOF = 8.7
EAST = (1.0, 0.0, 0.0)
UP = (0.0, 1.0, 0.0)
OUT = (0.0, 0.0, 1.0)


MUD = (0.3, 0.22, 0.15)
SOOT = (0.06, 0.055, 0.05)


def timber(rng, dark=0.0):
    red, green, blue = muted(rng, 0.66 - dark, 0.2, 0.03)
    tone = (red * 0.9, green * 0.86, blue * 0.84)
    if rng.random() < 0.3:
        return mix(tone, (0.42, 0.4, 0.38), 0.5)
    return tone


def charred(rng):
    value = rng.uniform(0.14, 0.24)
    return (value * 1.08, value, value * 0.92)


def hide(rng):
    value = rng.uniform(0.5, 0.68)
    return (value, value * 0.84, value * 0.66)


def mix(a, b, share):
    return tuple(x * (1 - share) + y * share for x, y in zip(a, b, strict=True))


def log(made, foot, head, radius, tone, sharp=0.9, sides=8, burnt=1.0, slot=BASE, bark=False, blunt=False, plain=False):
    foot, head = np.asarray(foot, float), np.asarray(head, float)
    length = float(np.linalg.norm(head - foot))
    way = (head - foot) / length
    rng = made.rng
    cut = max(length - sharp, length * 0.5)
    tail = 0.2 if blunt else 0.0
    if plain:
        marks = [(0.0, 1.0), (cut, 0.96), (length, tail)]
    else:
        marks = [(0.0, 1.04)]
        if foot[1] < 0.6 and cut > 2.0:
            marks += [(0.5, 1.02), (1.15, 1.0)]
        for d, s in ((cut * 0.5, 1.0), (cut, 0.96), (cut + (length - cut) * 0.55, 0.52 + tail), (length, tail)):
            if d > marks[-1][0] + 0.15 or d == length:
                marks.append((d, s))
    wave = bark_wave(rng, 8)[:sides]
    if bark:
        wave = [1.0 + (w - 1.0) * 2.2 for w in wave]
        tone = mix(tone, (0.3, 0.27, 0.24), 0.5)
    char = charred(rng)
    grounded = foot[1] < 0.6
    rings, tones = [], []
    for d, s in marks:
        t = mix(tone, MUD, 0.6 * math.exp(-d / 0.7)) if grounded and not plain else tone
        if d >= cut:
            share = burnt * (0.45 + 0.55 * (d - cut) / max(length - cut, 0.01))
        else:
            share = max(0.0, burnt - 1.0) * 0.25 * d / cut
        tones.append(mix(t, char, min(1.0, share)))
        rings.append((foot + way * d, radius * s, wave))
    made.round(rings, tone, slot, rng.uniform(0, 8), sides, rng.uniform(0, math.tau), tones, capped=blunt)


def spike(made, at, way, length, radius, sides=5):
    at, way = np.asarray(at, float), unit(way)
    wave = [1.0] * sides
    made.round([(at, radius, wave), (at + way * length, 0.0, wave)], iron_tone(made.rng), OUTER, 0.4, sides, east=EAST)


def plank_run(made, x0, x1, y, z, wide, thick, tone_of, pieces=4):
    made.beam((x0, y, z), (x1, y, z), OUT, UP, wide / 2, thick / 2, tone_of(), TURNED, made.rng.uniform(0, 8), pieces, 0.02, 0.01, 0.06)


def mud_tone(rng):
    value = rng.uniform(0.34, 0.52)
    return (value * 1.1, value * 0.86, value * 0.64)


def mud(made, half, near):
    rng = made.rng
    x = -half - 0.2
    while x < half + 0.2:
        for way in (1, -1):
            radius = rng.uniform(0.45, 1.3)
            height = rng.uniform(0.18, 0.5)
            z = way * rng.uniform(0.35, 1.2)
            at = np.array((x + rng.uniform(-0.2, 0.2), -0.12, z))
            sides = 7 if near else 5
            wave = [1.0 + rng.uniform(-0.3, 0.3) for _ in range(sides)]
            tone = mud_tone(rng)
            rings = [(at, radius, wave), (at + np.array((0.0, height * 0.7, 0.0)), radius * 0.7, wave), (at + np.array((0.0, height * 1.1, 0.0)), 0.0, wave)]
            made.round(rings, tone, FRAME, rng.uniform(0, 8), sides, rng.uniform(0, math.tau), [tone, mix(tone, (0.2, 0.15, 0.1), 0.3), tone])
        x += rng.uniform(0.3, 0.8) if near else 1.4


NOTCHES = ((-2.5, -1.55), (1.55, 2.5))
BROKEN = (-0.8, 0.4)


def run_logs(made, near, high, notched=False, broken=False):
    rng = made.rng
    sides = 8 if near else 5
    half = RUN_LONG / 2
    edge = -half - 0.1
    group, bias = 0, None
    seams = []
    while edge < half + 0.1:
        if group == 0:
            group = rng.randint(3, 6)
            bias = (rng.uniform(-0.07, 0.07), rng.uniform(-0.05, 0.05), rng.uniform(-0.7, 0.35), rng.uniform(0.7, 1.3))
        group -= 1
        radius = min(0.225, max(0.09, rng.uniform(0.09, 0.225) * (0.55 + 0.45 * bias[3])))
        x = edge + radius - 0.04
        z = rng.uniform(-0.05, 0.05)
        lean = (bias[0] + rng.uniform(-0.03, 0.03), bias[1] + rng.uniform(-0.02, 0.02))
        top = high + bias[2] + rng.uniform(-0.35, 0.25)
        sharp = rng.uniform(0.45, 1.25)
        burnt = 3.0 if rng.random() < 0.12 else 1.0
        bark = rng.random() < 0.35
        blunt = rng.random() < 0.12
        short = rng.random() < 0.12
        shortfall = rng.uniform(1.2, 2.0)
        height = rng.uniform(0.6, 2.8)
        in_notch = notched and any(a <= x <= b for a, b in NOTCHES)
        in_break = broken and BROKEN[0] <= x <= BROKEN[1]
        if in_notch:
            top, sharp = DECK + 0.62, 0.5
        elif in_break:
            top, sharp, blunt = height, 0.15, True
        elif short:
            top = high - shortfall
        log(made, (x, -0.15, z), (x + lean[0] * top, top, z + lean[1] * top), radius, timber(rng), sharp, sides, burnt, bark=bark, blunt=blunt)
        seams.append((x + radius, top, in_break))
        edge = x + radius
    for at, top, in_break in seams[:-1]:
        if in_break:
            continue
        back = high - rng.uniform(0.3, 1.0)
        log(made, (at + rng.uniform(-0.04, 0.04), -0.15, -0.26), (at, back, -0.26), rng.uniform(0.11, 0.2), timber(rng, 0.12), 0.7, 5, plain=True)


def run_rails(made, levels, near):
    rng, half = made.rng, RUN_LONG / 2
    for y in levels:
        split = rng.uniform(-1.2, 1.2)
        for a, b in ((-half, split - 0.01), (split + 0.01, half)):
            level = y + rng.uniform(-0.03, 0.03)
            made.beam((a, level, -0.62), (b, level, -0.62), OUT, UP, 0.1, 0.12, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 4 if near else 1, 0.035, 0.012, 0.1)
        if near:
            made.box((split - 0.22, y - 0.05, -0.75), (split + 0.22, y + 0.05, -0.72), iron_tone(rng), OUTER, 0.1, 0.006)
            for k in range(0, LOGS, 3):
                x = -half + LOG_PITCH * (k + 0.5)
                tie = hide(rng)
                made.box((x - 0.07, y - 0.22 - rng.uniform(0, 0.2), -0.74), (x + 0.07, y + 0.1, -0.71), tie, BASE, rng.uniform(0, 8), 0.012)


def outward(made, near):
    rng, half = made.rng, RUN_LONG / 2
    count = 11 if near else 6
    pitch = RUN_LONG / count
    for i in range(count):
        x = -half + pitch * (i + 0.5) + rng.uniform(-0.3, 0.3)
        aim = rng.uniform(-0.35, 0.35)
        radius = rng.uniform(0.06, 0.13)
        top = rng.uniform(1.6, 2.7)
        reach = rng.uniform(1.3, 2.3)
        sharp = rng.uniform(0.5, 1.2)
        missing = rng.random() < 0.25
        snapped = rng.random() < 0.15
        if missing:
            continue
        if snapped:
            top, reach = rng.uniform(0.7, 1.2), rng.uniform(0.5, 0.9)
        log(made, (x, 0.3, 0.3), (x + aim, top, 0.3 + reach), radius, timber(rng, 0.1), sharp, 6 if near else 4, 2.0 if snapped else 1.0, blunt=snapped, bark=rng.random() < 0.4)
    if near:
        for i in range(12):
            x = -half + RUN_LONG * (i + rng.uniform(0.1, 0.9)) / 12
            y = rng.uniform(3.0, 4.8)
            length = rng.uniform(0.2, 0.5)
            if rng.random() < 0.35:
                continue
            spike(made, (x, y, 0.2), (rng.uniform(-0.3, 0.3), rng.uniform(0.0, 0.4), 1.0), length, rng.uniform(0.04, 0.07))


def deck_for(made, near):
    rng, half = made.rng, RUN_LONG / 2
    z = -3.0
    while z < -0.1:
        wide = rng.uniform(0.3, 0.5)
        level = DECK - 0.07 + rng.uniform(-0.025, 0.03)
        worn = rng.uniform(0.0, 0.4)

        def tone():
            return mix(timber(rng, 0.0), mud_tone(rng), worn)

        if rng.random() < 0.5:
            split = rng.uniform(-2.5, 2.5)
            plank_run(made, -half, split - rng.uniform(0.01, 0.04), level, z + wide / 2, wide - 0.02, 0.12, tone, 3 if near else 1)
            plank_run(made, split + rng.uniform(0.01, 0.04), half, level + rng.uniform(-0.03, 0.03), z + wide / 2, wide - 0.02, 0.12, tone, 3 if near else 1)
        else:
            plank_run(made, -half, half, level, z + wide / 2, wide - 0.02, 0.12, tone, 4 if near else 1)
        z += wide + rng.uniform(0.005, 0.03)
    for x in (-3.6, -1.8, 0.0, 1.8, 3.6):
        made.beam((x, DECK - 0.3, -3.1), (x, DECK - 0.3, -0.1), EAST, UP, 0.11, 0.12, timber(rng, 0.1), BASE, rng.uniform(0, 8), 2, 0.03, 0.01, 0.05)
    for x in (-3.7, 0.0, 3.7):
        made.beam((x, 0.0, -2.9), (x, DECK - 0.4, -2.9), EAST, OUT, 0.17, 0.17, timber(rng, 0.1), BASE, rng.uniform(0, 8), 5, 0.05, 0.015, 0.1)
        a, b = np.array((x, 1.7, -2.9)), np.array((x, DECK - 0.45, -0.45))
        way = unit(b - a)
        made.beam(a, b, EAST, np.cross(EAST, way), 0.1, 0.12, timber(rng, 0.1), BASE, rng.uniform(0, 8), 3, 0.03, 0.01, 0.05)
        made.beam((x, DECK + 0.1, -3.0), (x, DECK + 1.0, -3.0), EAST, OUT, 0.08, 0.08, timber(rng), BASE, rng.uniform(0, 8), 2, 0.02, 0.01)
    made.beam((-half, DECK + 0.92, -3.0), (half, DECK + 0.92, -3.0), OUT, UP, 0.07, 0.08, timber(rng, 0.05), TURNED, 1.5, 4, 0.03, 0.01)


def patch_boards(made):
    rng = made.rng
    x0, x1 = -1.5, 1.1
    y = 0.45
    while y < 4.2:
        wide = rng.uniform(0.2, 0.34)
        a = x0 - rng.uniform(0.0, 0.25)
        b = x1 + rng.uniform(0.0, 0.25)
        made.beam((a, y + wide / 2, 0.3), (b, y + wide / 2 + rng.uniform(-0.04, 0.04), 0.3), OUT, UP, 0.03, wide / 2, timber(rng, -0.1), TURNED, rng.uniform(0, 8), 3, 0.015, 0.01)
        for x in (a + 0.12, b - 0.12):
            rivet(made, (x, y + wide / 2, 0.338), 1, 0.03)
        y += wide + rng.uniform(0.0, 0.05)


def run(name, walk, near=True, patched=False):
    made = Part(name)
    made.rng = random.Random(name.removesuffix("-mid"))
    made.hold = (RUN_LONG / 2 + 0.001, 1e6)
    made.dirt = foot_dirt(1.3, 0.22, 1.0)
    run_logs(made, near, HIGH_WALK if walk else HIGH_PLAIN, notched=walk, broken=patched)
    run_rails(made, (1.5, 3.4, 5.4) if walk else (1.4, 3.4), near)
    outward(made, near)
    mud(made, RUN_LONG / 2, near)
    if patched:
        patch_boards(made)
    if walk:
        deck_for(made, near)
    return made


def run_far(name):
    made = Part(name)
    made.rng = random.Random(name)
    made.hold = (RUN_LONG / 2 + 0.001, 1e6)
    made.dirt = lambda p: 0.2
    rng, half = made.rng, RUN_LONG / 2
    made.box((-half, 0.0, -0.3), (half, 4.9, 0.3), timber(rng, 0.1), BASE, 1.0, 0.0)
    for i in range(10):
        x = -half + RUN_LONG * (i + 0.5) / 10
        top = HIGH_WALK + rng.uniform(-0.6, 0.2)
        wide = 0.38
        made.hexa([(x - wide, 4.9, 0.3), (x + wide, 4.9, 0.3), (x + wide, 4.9, -0.3), (x - wide, 4.9, -0.3),
                   (x - 0.02, top, 0.02), (x + 0.02, top, 0.02), (x + 0.02, top, -0.02), (x - 0.02, top, -0.02)], charred(rng), BASE, 2.0, 0.0, skip=("under",))
    return made


def gate_frame(name):
    made = Part(name)
    made.dirt = foot_dirt(0.8, 0.16)
    rng = made.rng
    centre = OPEN_HALF + POST_HALF
    for z in (0.0,):
        for way in (1, -1):
            x = centre * way
            made.beam((x, 0.0, z), (x, 5.2, z), EAST, OUT, POST_HALF, 0.42, timber(rng, 0.05), BASE, rng.uniform(0, 8), 7, 0.07, 0.035, 0.1)
            for y in (0.7, 2.3, 3.7):
                band(made, x, POST_HALF, 0.42, y, 0.16)
            log(made, (x, 5.15, z), (x + rng.uniform(-0.04, 0.04), 7.5, z), 0.24, timber(rng, 0.1), 1.2, 8)
        made.beam((-centre - 0.4, GATE_CLEAR + 0.28, z), (centre + 0.4, GATE_CLEAR + 0.28, z), OUT, UP, 0.42, 0.28, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 9, 0.06, 0.03, 0.1)
    made.beam((-3.7, DECK - 0.4, -2.9), (3.7, DECK - 0.4, -2.9), OUT, UP, 0.16, 0.16, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 8, 0.04, 0.02, 0.1)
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
    edge = -half - 0.05
    while edge < half:
        radius = rng.uniform(0.2, 0.26)
        x = edge + radius - 0.03
        top = HIGH_WALK + rng.uniform(-0.45, 0.2)
        notch = abs(x) > 1.5 and abs(x) < 2.5
        log(made, (x, DECK - 0.1, 0.0), (x + rng.uniform(-0.02, 0.02), DECK + 0.62 if notch else top, 0.0), radius, timber(rng), 0.9, 8)
        edge = x + radius
    for way in (1, -1):
        edge = half - 0.05
        while edge < half + 1.1:
            radius = rng.uniform(0.11, 0.22)
            x = edge + radius - 0.04
            top = HIGH_WALK + rng.uniform(-0.6, 0.2)
            log(made, (x * way, -0.15, rng.uniform(-0.05, 0.05)), (x * way + rng.uniform(-0.05, 0.05), top, 0.0), radius, timber(rng), rng.uniform(0.5, 1.2), 8, 3.0 if rng.random() < 0.1 else 1.0, bark=rng.random() < 0.35)
            log(made, (x * way - 0.3 * way, -0.15, -0.26), (x * way - 0.3 * way, top - 0.6, -0.26), 0.15, timber(rng, 0.12), 0.7, 5, plain=True)
            edge = x + radius
    for x in (-3.7, -1.9, 0.0, 1.9, 3.7):
        log(made, (x, DECK, 1.05), (x, DECK + 1.15, 1.05), 0.1, timber(rng, 0.05), 0.5, 6)
    for y in (DECK + 0.55, DECK + 1.0):
        made.beam((-4.0, y, 1.05), (4.0, y, 1.05), OUT, UP, 0.07, 0.09, timber(rng, 0.05), TURNED, rng.uniform(0, 8), 5, 0.03, 0.01)
    for i in range(10):
        x = -3.6 + 0.8 * i + rng.uniform(-0.1, 0.1)
        spike(made, (x, DECK + 0.5 + rng.uniform(0, 0.4), 1.12), (rng.uniform(-0.15, 0.15), 0.3, 1.0), 0.4, 0.05)
    return made


def black_iron(rng):
    value = rng.uniform(0.1, 0.17)
    return (value * 1.1, value, value * 1.05)


def gate_leaf(name):
    made = Part(name)
    made.dirt = foot_dirt(0.7, 0.2)
    rng = made.rng
    high = GATE_CLEAR - 0.1
    reach = OPEN_HALF
    edges = np.linspace(-reach + 0.03, -0.03, 6)
    for a, b in zip(edges[:-1], edges[1:], strict=True):
        wide = (b - a) / 2 - rng.uniform(0.004, 0.012)
        made.beam(((a + b) / 2, 0.08 + rng.uniform(0, 0.05), 0.12), ((a + b) / 2, high - rng.uniform(0, 0.12), 0.12), EAST, OUT, wide, 0.09 + rng.uniform(-0.01, 0.01), timber(rng, 0.1), BASE, rng.uniform(0, 8), 5, 0.02, 0.008)
    ledges = (0.6, 1.95, 3.3)
    for y in ledges:
        made.beam((-reach + 0.04, y, -0.03), (-0.04, y, -0.03), OUT, UP, 0.07, 0.13, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 4, 0.025, 0.008, 0.05)
        tone = iron_tone(rng)
        made.box((-reach + 0.02, y - 0.08, -0.115), (-0.02, y + 0.08, -0.095), tone, OUTER, y, 0.008)
        for k in range(7):
            rivet(made, (-0.2 - 0.29 * k, y + (0.025 if k % 2 else -0.025), -0.118), -1, 0.036)
    a, b = np.array((-reach + 0.2, 0.85, -0.04)), np.array((-0.2, 3.1, -0.04))
    way = unit(b - a)
    made.beam(a, b, OUT, np.cross(OUT, way), 0.07, 0.12, timber(rng, 0.1), TURNED, rng.uniform(0, 8), 4, 0.025, 0.008, 0.05)
    plate = black_iron(rng)
    made.box((-reach + 0.05, 0.45, 0.205), (-0.05, 3.55, 0.245), plate, OUTER, 0.5, 0.02)
    for k in range(11):
        x0 = -reach + 0.05 + (reach - 0.1) * k / 11
        x1 = -reach + 0.05 + (reach - 0.1) * (k + 1) / 11
        tip = 3.55 + rng.uniform(0.22, 0.5)
        made.hexa([(x0, 3.5, 0.245), (x1, 3.5, 0.245), (x1, 3.5, 0.205), (x0, 3.5, 0.205), ((x0 + x1) / 2 - 0.01, tip, 0.235), ((x0 + x1) / 2 + 0.01, tip, 0.235), ((x0 + x1) / 2 + 0.01, tip, 0.215), ((x0 + x1) / 2 - 0.01, tip, 0.215)], black_iron(rng), OUTER, 0.5, 0.004, skip=("under",))
    for k in range(7):
        angle = math.radians(8 + 12 * k)
        end = np.array((-0.12 - (reach - 0.3) * math.cos(angle), 0.65 + 2.85 * math.sin(angle) ** 0.8, 0.29))
        start = np.array((-0.12, 0.65, 0.29))
        way = unit(end - start)
        made.beam(start, end, OUT, np.cross(OUT, way), 0.045, 0.06, black_iron(rng), OUTER, 0.5, 5, 0.01, 0.006)
        for t in np.linspace(0.18, 0.98, 6):
            at = start + (end - start) * t
            spike(made, at, (0.05 * (k - 3), 0.1, 1.0), rng.uniform(0.3, 0.55), 0.045, 4)
    for d in (0.55, 1.5, 2.45, 3.4):
        spike(made, (-reach + 0.12, d, 0.26), (0.0, 0.2, 1.0), 0.7, 0.07, 4)
    for y in (0.7, 1.95, 3.2):
        made.round([((-0.02, y + d, 0.0), 0.06, [1.0] * 8) for d in (-0.17, 0.0, 0.17)], iron_tone(rng), OUTER, 0.2, 8, capped=True)
    return made


def twisted(rng, x, z, height, radius, turns):
    sides = 12
    rings = []
    for k in range(15):
        y = height * k / 14
        taper = 1.0 - 0.3 * (y / height) ** 2
        phase = turns * math.tau * y / height
        broken = 0.3 if k >= 13 else 0.0
        wave = [1.0 + 0.3 * math.cos(3 * math.tau * j / sides - phase) + rng.uniform(-0.04 - broken, 0.04 + broken) for j in range(sides)]
        rings.append(((x + 0.05 * math.sin(y * 0.9), y, z), radius * taper * (0.9 if k == 14 else 1.0), wave))
    return rings


def gate_pillar(name):
    made = Part(name)
    made.dirt = foot_dirt(1.0, 0.2)
    rng = made.rng
    tone = (0.25, 0.25, 0.28)
    rings = twisted(rng, 0.0, 0.0, 7.4, 0.4, 2.5)
    tones = [mix(tone, (0.1, 0.1, 0.12), 0.5 * (1 - k / 14) + rng.uniform(0.0, 0.2)) for k in range(15)]
    made.round(rings, tone, FRAME, 3.3, 12, 0.0, tones, capped=True)
    made.box((-0.62, -0.1, -0.62), (0.62, 0.38, 0.62), (0.2, 0.2, 0.22), FRAME, 4.4, 0.08)
    made.box((-0.5, 0.38, -0.5), (0.5, 0.6, 0.45), (0.17, 0.17, 0.19), FRAME, 4.9, 0.06)
    made.round([((0.0, 5.3, 0.0), 0.5, [1.0] * 8), ((0.0, 5.42, 0.0), 0.52, [1.0] * 8), ((0.0, 5.54, 0.0), 0.5, [1.0] * 8)], iron_tone(rng), OUTER, 0.2, 8, capped=True)
    spike(made, (0.05, 7.1, 0.02), (0.18, 1.0, 0.0), 0.9, 0.1, 6)
    return made


def skull(made, at, turn, r=0.115):
    rng = made.rng
    k = r / 0.115
    bone = (0.86 + rng.uniform(-0.06, 0.04), 0.8 + rng.uniform(-0.06, 0.04), 0.66 + rng.uniform(-0.05, 0.04))
    c = np.array(at, float)
    wave = [1.0 + rng.uniform(-0.05, 0.05) for _ in range(8)]
    rings = [(c + (0, -0.1 * k, 0), 0.0, wave), (c + (0, -0.07 * k, 0), r * 0.7, wave), (c, r, wave), (c + (0, 0.07 * k, 0), r * 0.9, wave), (c + (0, 0.115 * k, 0), 0.0, wave)]
    made.round(rings, bone, BASE, rng.uniform(0, 8), 8, turn, [bone] * 5)
    front = np.array((math.sin(turn), 0.0, math.cos(turn)))
    side = np.array((math.cos(turn), 0.0, -math.sin(turn)))
    for sx in (-1, 1):
        eye = c + front * 0.09 * k + side * 0.045 * k * sx + (0, 0.015 * k, 0)
        made.box(tuple(eye - np.array((0.028, 0.03, 0.028)) * k), tuple(eye + np.array((0.028, 0.03, 0.028)) * k), (0.05, 0.04, 0.04), BASE, 0.5, 0.004)
    jaw = c + front * 0.05 * k + (0, -0.105 * k, 0)
    made.box(tuple(jaw - np.array((0.05, 0.03, 0.05)) * k), tuple(jaw + np.array((0.05, 0.03, 0.05)) * k), mix(bone, (0.3, 0.25, 0.2), 0.2), BASE, 0.7, 0.01)


def rag(made, x, y, z, length, wide):
    rng = made.rng
    tone = mix(hide(rng), (0.25, 0.1, 0.08), rng.uniform(0.2, 0.6))
    sway = rng.uniform(-0.12, 0.12)
    top = [(x - wide / 2, y, z), (x + wide / 2, y, z)]
    low = [(x + wide / 2 * rng.uniform(0.4, 0.9) + sway, y - length, z + 0.05), (x - wide / 2 * rng.uniform(0.4, 0.9) + sway, y - length * rng.uniform(0.7, 1.0), z + 0.05)]
    quad = [top[0], top[1], low[0], low[1]]
    made.quad(quad[::-1], tone, BASE, rng.uniform(0, 8), soil=0.3)
    made.quad(quad, [c * 0.7 for c in tone], BASE, rng.uniform(0, 8), soil=0.3)


def skull_pole(name):
    made = Part(name)
    made.dirt = foot_dirt(0.7, 0.2)
    rng = made.rng
    log(made, (0.0, -0.3, 0.0), (0.04, 5.0, 0.0), 0.14, timber(rng, 0.05), 0.5, 7, 0.6, bark=True)
    made.beam((-1.1, 4.2, 0.0), (1.1, 4.2, 0.0), OUT, UP, 0.06, 0.07, timber(rng, 0.1), TURNED, 1.2, 3, 0.015, 0.01)
    made.beam((-0.7, 2.9, 0.0), (0.75, 3.0, 0.0), OUT, UP, 0.05, 0.06, timber(rng, 0.1), TURNED, 2.2, 3, 0.015, 0.01)
    skull(made, (0.04, 5.2, 0.0), 0.0, 0.2)
    skull(made, (-1.05, 4.4, 0.05), 0.4, 0.18)
    skull(made, (1.05, 4.4, 0.05), -0.5, 0.18)
    skull(made, (-0.68, 3.15, 0.05), 0.3, 0.15)
    skull(made, (0.72, 3.15, 0.05), -0.3, 0.15)
    for k, y in enumerate((1.5, 2.3)):
        skull(made, (0.03, y, 0.2), 0.2 * (k - 0.5), 0.17)
    for y in (0.9, 3.7):
        made.box((-0.2, y, -0.2), (0.2, y + 0.1, 0.2), hide(rng), BASE, 0.9, 0.01)
    for x in (-0.9, -0.4, 0.3, 0.8):
        rag(made, x, 4.15, 0.1, rng.uniform(0.5, 1.1), rng.uniform(0.18, 0.3))
    for x in (-0.5, 0.5):
        rag(made, x, 2.85, 0.1, rng.uniform(0.4, 0.8), 0.2)
    rag(made, 0.12, 3.8, 0.22, 0.9, 0.3)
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
    cols, rows = 20, 5
    seams = (5, 10, 15)
    for way in (1, -1):
        phase = rng.uniform(0, 6.28), rng.uniform(0, 6.28)
        tears = [(rng.uniform(0.05, 0.9), rng.uniform(0.04, 0.09), rng.uniform(0.3, 0.6)) for _ in range(3)]
        sheets = [hide(rng) for _ in range(4)]
        grid = []
        for j in range(rows + 1):
            row = []
            for i in range(cols + 1):
                u, v = i / cols, j / rows
                x = -over - 0.1 + (2 * over + 0.2) * u
                reach = 1.0 - v
                between = 0.5 - 0.5 * math.cos(math.tau * u * 8)
                droop = 0.0 if j == rows else 0.24 * between * (0.35 + 0.65 * reach) + 0.1 * math.sin(math.pi * u) * math.sin(math.pi * v)
                edge = 0.0
                if j == 0:
                    edge = 0.16 + 0.14 * math.sin(5.3 * u + phase[0]) + 0.1 * math.sin(11.7 * u + phase[1]) + rng.uniform(0.0, 0.06)
                    for centre, wide, depth in tears:
                        edge += depth * max(0.0, 1.0 - abs(u - centre) / wide)
                elif j == 1:
                    edge = rng.uniform(0.0, 0.05)
                z = eave_z * (reach + (0.0 if j else 0.12)) * way
                y = CAB_ROOF - (CAB_ROOF - eave_y) * reach - droop - edge
                row.append((x, y, z))
            grid.append(row)
        for j in range(rows):
            for i in range(cols):
                sheet = sheets[min(i // 5, 3)]
                tone = mix(tuple(c * rng.uniform(0.92, 1.05) for c in sheet), SOOT, 0.3 * (j / rows))
                quad = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
                made.quad(quad if way > 0 else quad[::-1], tone, BASE, rng.uniform(0, 8), soil=0.2)
                made.quad(quad[::-1] if way > 0 else quad, [c * 0.9 for c in tone], BASE, rng.uniform(0, 8), soil=0.2)
        for seam in seams:
            for j in range(rows):
                for t in (0.15, 0.5, 0.85):
                    a = np.array(grid[j][seam]) * (1 - t) + np.array(grid[j + 1][seam]) * t
                    along = unit(np.array(grid[j + 1][seam]) - np.array(grid[j][seam]))
                    across = unit(np.array(grid[j][seam + 1]) - np.array(grid[j][seam - 1]))
                    face = unit(np.cross(across, along)) * way * 0.012
                    pts = [a - across * 0.07 - along * 0.012, a + across * 0.07 - along * 0.012, a + across * 0.07 + along * 0.012, a - across * 0.07 + along * 0.012]
                    pts = [q + face for q in pts]
                    made.quad(pts, (0.07, 0.06, 0.05), BASE, 0.3, soil=0.0)
                    made.quad([q - 2 * face for q in pts][::-1], (0.07, 0.06, 0.05), BASE, 0.3, soil=0.0)
    for x in (-CAB_X - 0.9, CAB_X + 0.9):
        spike(made, (x, CAB_ROOF, 0.0), (1.0 if x > 0 else -1.0, 0.3, 0.0), 0.4, 0.07, 6)
    return made


def trunk(name):
    made = Part(name)
    made.dirt = foot_dirt(0.6, 0.3)
    rng = made.rng
    bark = (0.2, 0.17, 0.15)
    flare = 1.0 + rng.uniform(0.0, 0.2)
    wave = [1.0 + rng.uniform(-0.12, 0.12) for _ in range(8)]
    radius = rng.uniform(0.38, 0.5)
    spine = [(0.0, -0.2, radius * flare * 1.3), (0.0, 0.8, radius * flare), (0.1, 4.0, radius * 0.85), (0.0, 8.0, radius * 0.7), (-0.1, 11.0, radius * 0.5)]
    rings = [((x, y, 0.0), r, wave) for x, y, r in spine]
    made.round(rings, bark, BASE, rng.uniform(0, 8), 8, 0.0, [mix(bark, SOOT, 0.2 * rng.random()) for _ in rings], capped=True)
    green = (0.07, 0.1, 0.06)
    for y, r, h in ((8.2, 3.2, 3.2), (10.5, 2.6, 3.0)):
        bumps = [1.0 + rng.uniform(-0.3, 0.3) for _ in range(7)]
        at = np.array((rng.uniform(-0.5, 0.5), y, rng.uniform(-0.5, 0.5)))
        tops = [(at, 0.4 * r, bumps), (at + (0, h * 0.35, 0), r, bumps), (at + (0, h * 0.7, 0), r * 0.8, bumps), (at + (0, h, 0), 0.0, bumps)]
        made.round(tops, green, BASE, rng.uniform(0, 8), 7, rng.uniform(0, 6.28), [mix(green, (0.03, 0.04, 0.03), 0.4 * rng.random()) for _ in tops])
    return made


def stump(name):
    made = Part(name)
    made.dirt = foot_dirt(0.4, 0.4)
    rng = made.rng
    radius = rng.uniform(0.35, 0.6)
    wave = [1.0 + rng.uniform(-0.2, 0.2) for _ in range(8)]
    height = rng.uniform(0.3, 0.7)
    tone = timber(rng, 0.1)
    rings = [((0.0, -0.1, 0.0), radius * 1.35, wave), ((0.0, 0.12, 0.0), radius * 1.05, wave), ((0.0, height * 0.7, 0.0), radius, wave), ((0.0, height, 0.0), radius * 0.9, wave)]
    made.round(rings, tone, BASE, rng.uniform(0, 8), 8, 0.0, [mix(tone, MUD, 0.6), mix(tone, MUD, 0.3), tone, mix(tone, (0.5, 0.45, 0.38), 0.6)], capped=True)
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
    "gate-pillar": gate_pillar,
    "skull-pole": skull_pole,
    "palisade-patched": lambda n: run(n, True, True, True),
    "palisade-run-a-far": run_far,
    "tower-legs": tower_legs,
    "tower-cab": tower_cab,
    "scene-trunk-a": trunk,
    "scene-trunk-b": trunk,
    "scene-stump-a": stump,
    "scene-stump-b": stump,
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
