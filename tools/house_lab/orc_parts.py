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


def mud_tone(rng):
    value = rng.uniform(0.34, 0.52)
    return (value * 1.1, value * 0.86, value * 0.64)


def mud(made, half, near):
    rng = made.rng
    x = -half - 0.2
    while x < half + 0.2:
        for way in (1, -1):
            radius = rng.uniform(0.3, 0.85)
            height = rng.uniform(0.1, 0.38)
            z = way * rng.uniform(0.35, 1.05)
            at = np.array((x + rng.uniform(-0.2, 0.2), -0.1, z))
            sides = 7 if near else 5
            wave = [1.0 + rng.uniform(-0.28, 0.28) for _ in range(sides)]
            tone = mud_tone(rng)
            rings = [(at, radius, wave), (at + np.array((0.0, height * 0.7, 0.0)), radius * 0.72, wave), (at + np.array((0.0, height * 1.1, 0.0)), 0.0, wave)]
            made.round(rings, tone, FRAME, rng.uniform(0, 8), sides, rng.uniform(0, math.tau), [tone, mix(tone, (0.2, 0.15, 0.1), 0.3), tone])
        x += rng.uniform(0.35, 0.9) if near else 1.2


def run_logs(made, near, high, notches=(), broken=()):
    rng = made.rng
    sides = 8 if near else 5
    half = RUN_LONG / 2
    for i in range(LOGS):
        x = -half + LOG_PITCH * (i + 0.5)
        radius = LOG_PITCH * 0.5 * rng.uniform(0.8, 1.3)
        z = rng.uniform(-0.05, 0.05)
        lean = (rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04))
        top = high + rng.uniform(-0.8, 0.3)
        if i in notches:
            top = DECK + 0.62
        elif i in broken:
            top = rng.uniform(0.6, 2.8)
        elif rng.random() < 0.14:
            top = high - rng.uniform(1.2, 2.0)
        log(made, (x, -0.15, z), (x + lean[0] * top, top, z + lean[1] * top), radius, timber(rng), 0.95 if top > high - 1.0 else 0.15 if i in broken else 0.5, sides)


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


def patch_boards(made, first, last):
    rng, half = made.rng, RUN_LONG / 2
    x0 = -half + LOG_PITCH * first - 0.3
    x1 = -half + LOG_PITCH * (last + 1) + 0.3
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
    made.dirt = foot_dirt(0.9, 0.14, 0.95)
    broken = (8, 9, 10) if patched else ()
    run_logs(made, near, HIGH_WALK if walk else HIGH_PLAIN, notches=(4, 5, 14, 15) if walk else (), broken=broken)
    run_rails(made, (1.5, 3.4, 5.4) if walk else (1.4, 3.4), near)
    outward(made, near)
    mud(made, RUN_LONG / 2, near)
    if patched:
        patch_boards(made, 7, 11)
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
    for i in range(int((half * 2) / LOG_PITCH)):
        x = -half + LOG_PITCH * (i + 0.5)
        if abs(x) < 0.0:
            continue
        top = HIGH_WALK + rng.uniform(-0.45, 0.2)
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


def twisted(rng, x, z, height, radius, turns, tone):
    sides = 12
    rings = []
    for k in range(15):
        y = height * k / 14
        taper = 1.0 - 0.28 * (y / height) ** 2
        phase = turns * math.tau * y / height
        wave = [1.0 + 0.2 * math.cos(3 * math.tau * j / sides - phase) + rng.uniform(-0.02, 0.02) for j in range(sides)]
        rings.append(((x + 0.05 * math.sin(y * 0.9), y, z), radius * taper, wave))
    return rings


def gate_pillar(name):
    made = Part(name)
    made.dirt = foot_dirt(1.0, 0.2)
    rng = made.rng
    tone = (0.5, 0.49, 0.5)
    rings = twisted(rng, 0.0, 0.0, 7.4, 0.62, 2.5, tone)
    made.round(rings, tone, FRAME, 3.3, 12, 0.0, [mix(tone, (0.3, 0.3, 0.33), 0.05 * k % 0.3) for k in range(15)], capped=True)
    made.box((-0.85, -0.1, -0.85), (0.85, 0.45, 0.85), mix(tone, (0.35, 0.33, 0.3), 0.3), FRAME, 4.4, 0.08)
    spike(made, (0.0, 7.4, 0.0), (0.0, 1.0, 0.0), 1.0, 0.18, 8)
    return made


def skull(made, at, turn):
    rng = made.rng
    bone = (0.86 + rng.uniform(-0.06, 0.04), 0.8 + rng.uniform(-0.06, 0.04), 0.66 + rng.uniform(-0.05, 0.04))
    c = np.array(at, float)
    wave = [1.0 + rng.uniform(-0.05, 0.05) for _ in range(8)]
    r = 0.115
    rings = [(c + (0, -0.1, 0), 0.0, wave), (c + (0, -0.07, 0), r * 0.7, wave), (c, r, wave), (c + (0, 0.07, 0), r * 0.9, wave), (c + (0, 0.115, 0), 0.0, wave)]
    made.round(rings, bone, BASE, rng.uniform(0, 8), 8, turn, [bone] * 5)
    front = np.array((math.sin(turn), 0.0, math.cos(turn)))
    side = np.array((math.cos(turn), 0.0, -math.sin(turn)))
    for sx in (-1, 1):
        eye = c + front * 0.09 + side * 0.045 * sx + (0, 0.015, 0)
        made.box(tuple(eye - (0.028, 0.03, 0.028)), tuple(eye + (0.028, 0.03, 0.028)), (0.05, 0.04, 0.04), BASE, 0.5, 0.004)
    jaw = c + front * 0.05 + (0, -0.105, 0)
    made.box(tuple(jaw - (0.05, 0.03, 0.05)), tuple(jaw + (0.05, 0.03, 0.05)), mix(bone, (0.3, 0.25, 0.2), 0.2), BASE, 0.7, 0.01)


def skull_pole(name):
    made = Part(name)
    made.dirt = foot_dirt(0.7, 0.2)
    rng = made.rng
    log(made, (0.0, -0.3, 0.0), (0.03, 3.6, 0.0), 0.09, timber(rng, 0.05), 0.5, 6, 0.6)
    made.beam((-0.55, 3.0, 0.0), (0.55, 3.0, 0.0), OUT, UP, 0.03, 0.035, timber(rng, 0.1), TURNED, 1.2, 2, 0.01, 0.006)
    skull(made, (0.0, 3.72, 0.0), 0.0)
    skull(made, (-0.45, 3.13, 0.04), 0.4)
    skull(made, (0.45, 3.13, 0.04), -0.5)
    for k, y in enumerate((1.4, 2.2)):
        skull(made, (0.0, y, 0.13), 0.2 * (k - 0.5))
    for y in (0.9, 2.7):
        made.box((-0.12, y, -0.12), (0.12, y + 0.07, 0.12), hide(rng), BASE, 0.9, 0.01)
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
    cols, rows = 16, 5
    for way in (1, -1):
        grid = []
        for j in range(rows + 1):
            row = []
            for i in range(cols + 1):
                u, v = i / cols, j / rows
                x = -over - 0.1 + (2 * over + 0.2) * u
                reach = 1.0 - v
                between = math.sin(math.pi * ((u * 8) % 1.0))
                droop = 0.0 if j == rows else 0.3 * between * (0.35 + 0.65 * reach) + 0.12 * math.sin(math.pi * u) * math.sin(math.pi * v)
                step = 0.06 * (j % 2)
                ragged = rng.uniform(0.0, 0.35) if j == 0 else 0.0
                z = eave_z * (reach + (0.0 if j else 0.12)) * way
                y = CAB_ROOF - (CAB_ROOF - eave_y) * reach - droop + step - ragged * (1 if j == 0 else 0)
                row.append((x, y, z))
            grid.append(row)
        for j in range(rows):
            for i in range(cols):
                tone = mix(hide(rng), (0.1, 0.09, 0.08), 0.3 * (1 - j / rows))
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
    "gate-pillar": gate_pillar,
    "skull-pole": skull_pole,
    "palisade-patched": lambda n: run(n, True, True, True),
    "palisade-run-a-far": run_far,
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
