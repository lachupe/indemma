from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import orc_parts as op
from tools.house_lab.orc_parts import DECK, EAST, GATE_HEAD, MUD, OUT, SOOT, UP, mix, own, shade
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, foot_dirt, glb, unit

RUN = op.RUN_LONG
STOCKADE = ((-RUN / 2, 0.0, -0.6), (RUN / 2, 6.1, 1.8))
STAKES_HIGH = 5.55
CRIB = 1.2
POST_IN = 2.24
BAY_HIGH = 4.15
CORNER_HALF = 0.63
BAY_DEEP = 0.6
DOORWAY_HIGH = 4.4
GATE_HALF, GATE_TOP, GATE_DEEP = 1.4, 3.42, 0.42
LID = 18.6
LID_RISE = 3.9
RED = (0.42, 0.022, 0.014)
BRICK = (0.40, 0.385, 0.38)


def fitted(made, low, high, sides=(0, 1, 2)):
    rows = np.array([row[:3] for row in made.rows], float)
    lo, hi = rows.min(0), rows.max(0)
    for k in sides:
        rows[:, k] = low[k] + (rows[:, k] - lo[k]) * (high[k] - low[k]) / (hi[k] - lo[k])
    made.rows = [(*at, *row[3:]) for at, row in zip(rows.tolist(), made.rows, strict=True)]
    return made


def clipped(made, low, high):
    made.rows = [(*(min(high[k], max(low[k], row[k])) for k in range(3)), *row[3:]) for row in made.rows]
    return made


def stockade(name, patched=False):
    made = op.part(name, "orc_timber")
    made.hold = (RUN / 2, 1e6)
    made.dirt = foot_dirt(0.6, 0.04, 0.5)
    op.run_logs(made, STAKES_HIGH, broken=patched)
    if patched:
        op.patch_boards(made)
    op.run_rails(made, (1.5, 3.5))
    op.outward(made)
    op.mud(made, RUN / 2 - 0.4, (1,))
    made.rows = [(row[0], row[1], 0.5 + (row[2] - 0.5) * 0.62 if row[2] > 0.5 else row[2], *row[3:]) for row in made.rows]
    clipped(made, (-RUN / 2, -0.1, -0.6), (RUN / 2, 6.1, 1.8))
    return fitted(made, *STOCKADE)


def crib(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.6, 0.04, 0.5)
    rng = made.rng
    ring = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
    for (x0, z0), (x1, z1) in zip(ring, ring[1:] + ring[:1], strict=True):
        for t in np.arange(0.0, 0.99, 0.19):
            x, z = (x0 + (x1 - x0) * t) * CRIB * 0.82, (z0 + (z1 - z0) * t) * CRIB * 0.82
            burnt = rng.uniform(1.6, 2.4) if rng.random() < 0.3 else 1.0
            top = STAKES_HIGH + rng.uniform(-0.55, 0.45)
            op.log(made, (x, -0.1, z), (x * rng.uniform(0.94, 1.02), top, z * rng.uniform(0.94, 1.02)), rng.uniform(0.17, 0.24), op.timber(rng), rng.uniform(0.5, 1.0), 8, burnt)
    for y in (1.4, 3.3):
        for way in (1, -1):
            for a, b, face in (((-1.2, y, way * 1.12), (1.2, y + 0.05, way * 1.12), OUT), ((way * 1.12, y + 0.2, -1.2), (way * 1.12, y + 0.2, 1.2), EAST)):
                op.hewn(made, a, b, face, UP, 0.07, 0.12, op.timber(rng), TURNED, 3)
    made.box((-0.8, 0.0, -0.8), (0.8, 4.4, 0.8), MUD, FRAME, 1.0, 0.1, skip=("under",))
    clipped(made, (-1.3, 0.0, -1.3), (1.3, 6.4, 1.3))
    return fitted(made, (-CRIB, 0.0, -CRIB), (CRIB, 6.2, CRIB))


def frame(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.6, 0.04, 0.5)
    rng = made.rng
    for way in (1, -1):
        x = (POST_IN + 0.42) * way
        op.hewn(made, (x, 0.0, -0.32), (x, GATE_HEAD + 0.5, -0.32), EAST, OUT, 0.4, 0.25, op.browned(rng), BASE, 6, 0.06, 0.03, 0.1)
        for y in (0.8, 2.3, 3.6):
            made.box((x - 0.43, y, -0.6), (x + 0.43, y + 0.16, -0.06), op.iron(rng), OUTER, y, 0.01)
            for dx in (-0.25, 0.0, 0.25):
                op.rivet(made, (x + dx, y + 0.08, -0.6), -1, 0.036, op.rust(rng))
    op.hewn(made, (-4.0, GATE_HEAD + 0.27, -0.32), (4.0, GATE_HEAD + 0.22, -0.32), OUT, UP, 0.27, 0.28, op.weathered(rng), TURNED, 7, 0.06, 0.03)
    made.box((-2.2, 0.0, -0.58), (2.2, 0.06, -0.1), (0.7, 0.66, 0.6), FRAME, 2.0, 0.02)
    edge = -4.05
    while edge < 4.05:
        radius = rng.uniform(0.13, 0.24)
        x = edge + radius - 0.04
        over = abs(x) < 2.8
        top = DECK + 0.45 if 1.2 < abs(x) < 2.0 else STAKES_HIGH + rng.uniform(-0.45, 0.4)
        op.log(made, (x, GATE_HEAD + 0.18 if over else 0.0, 0.0), (x + rng.uniform(-0.05, 0.05), top, 0.0), radius, op.timber(rng), rng.uniform(0.45, 1.0), 8, 1.0)
        edge = x + radius
    op.screen(made, -2.7, 2.7, lambda x: DECK + 0.3 if 1.0 < abs(x) < 2.2 else STAKES_HIGH - 0.25, GATE_HEAD + 0.4)
    for way in (1, -1):
        op.screen(made, min(3.1 * way, 3.95 * way), max(3.1 * way, 3.95 * way), STAKES_HIGH - 0.25, 0.0)
    for k in range(6):
        x = -2.4 + 0.95 * k + rng.uniform(-0.15, 0.15)
        op.stake(made, (x, DECK + rng.uniform(-0.3, 0.1), 0.08), (rng.uniform(-0.25, 0.25), 0.55, 1.0), rng.uniform(0.8, 1.2), 0.06)
    return clipped(made, (-4.2, 0.0, -0.7), (4.2, 6.3, 1.2))


def leaf(name):
    made = op.gate_leaf(name)
    made.rows = [(-row[0], row[1], row[2], -row[3], *row[4:]) for row in made.rows]
    made.faces = [(a, c, b) for a, b, c in made.faces]
    return made


def groove(made, put, angle, y, turn, long, wide, tone, slot=BASE):
    way = np.array((math.cos(turn), math.sin(turn)))
    side = np.array((-way[1], way[0]))
    ring = []
    for along, across in ((-0.5, 0.0), (0.0, -0.5), (0.5, 0.0), (0.0, 0.5)):
        step = way * along * long + side * across * wide
        ring.append(put(angle + step[0], y + step[1], 0.008))
    flat = np.cross(ring[1] - ring[0], ring[2] - ring[0])
    out = put(angle, y, 0.2) - put(angle, y, 0.0)
    made.turned([made.vertex(p, out * 0.7 + np.array((0.0, 0.5, 0.0)), tone, slot, 2.1) for p in ring], out if flat @ out else flat)


def pillar(name, turns, tops, girth, broken=False):
    made = op.part(name, "orc_rock")
    made.dirt = foot_dirt(0.9, 0.05, 0.6)
    rng = made.rng
    sides, rings = 36, 40
    phase = [rng.uniform(0, 6.28) for _ in range(6)]
    noise = lambda y, k: 0.5 + 0.25 * math.sin(3.1 * y + 5.3 * k + phase[0]) + 0.25 * math.sin(7.7 * y - 2.9 * k + phase[1])
    facet = lambda a, y: 0.02 * math.sin(9.0 * a + phase[2] + 3.0 * math.sin(2.3 * y + phase[3])) * math.sin(6.1 * y + phase[4])
    chips = [(rng.uniform(0, math.tau), rng.uniform(0.8, max(tops) - 1.0), rng.uniform(0.14, 0.3), rng.uniform(0.25, 0.6)) for _ in range(9)]

    def shape(turn, y):
        turn %= math.tau
        strand = min(range(3), key=lambda k: abs((turn - math.tau * k / 3 + math.pi) % math.tau - math.pi))
        across = (turn - math.tau * strand / 3 + math.pi) % math.tau - math.pi
        taper = 1.0 - 0.19 * y / max(tops) + 0.18 * math.exp(-max(y, 0.0) / 0.5)
        radius = op.rope_radius(turn, 0.45, 0.47) * girth * taper * (0.94 + 0.12 * noise(y, strand)) + facet(turn, y)
        for at, high, deep, reach in chips:
            far = ((turn - at + math.pi) % math.tau - math.pi) ** 2 + ((y - high) / 0.8) ** 2
            radius -= deep * max(0.0, 1.0 - far / reach ** 2)
        return strand, across, radius

    def put(turn, y, lift=0.0):
        _, _, radius = shape(turn, y)
        angle = turn + turns * math.tau * y / 8.6
        lean = 0.1 * math.sin(y * 0.8 + phase[5])
        return np.array(((radius + lift) * math.cos(angle) + lean, y, -(radius + lift) * math.sin(angle)))

    grid, tones = [], []
    for j in range(rings + 1):
        v = j / rings
        row, colour = [], []
        for i in range(sides + 1):
            turn = math.tau * (i % sides) / sides
            strand, across, _ = shape(turn, 0.0)
            high = tops[strand] + 0.45 * math.sin(across * 2.2 + strand) - (0.7 if broken else 0.25) * abs(across) + (0.3 * math.sin(7 * turn) if broken else 0.0)
            y = high * v
            row.append(put(turn, y))
            hollow = min(1.0, (1.0 - abs(across) / (math.pi / 3)) * 1.7)
            value = (0.3 + 0.55 * hollow) * (0.72 + 0.42 * noise(y * 1.7, strand + 3)) * (1.0 + 14.0 * facet(turn, y))
            colour.append((value, value * 0.985, value * 0.95))
        grid.append(row)
        tones.append(colour)
    op.sheet(made, np.asarray(grid), tones, BASE, 3.3, closed=True)
    head = np.asarray(grid)[-1]
    middle = head[:-1].mean(0) - np.array((0.0, 0.6, 0.0))
    for i in range(sides):
        ring = [made.vertex(p, (0.0, 1.0, 0.0), t, BASE, 5.0) for p, t in ((head[i], (0.8, 0.79, 0.77)), (head[i + 1], (0.8, 0.79, 0.77)), (middle, (0.4, 0.4, 0.4)))]
        made.turned(ring, np.array((0.0, 1.0, 0.0)))
    top = min(tops) - 0.6
    for _ in range(150):
        groove(made, put, rng.uniform(0, math.tau), rng.uniform(0.3, top), rng.uniform(0.7, 1.15) * rng.choice((1, -1)), rng.uniform(0.16, 0.34), rng.uniform(0.025, 0.05), shade((0.24, 0.235, 0.23), rng.uniform(0.7, 1.6)))
    for _ in range(5):
        turn, y = rng.uniform(0, math.tau), rng.uniform(0.8, top - 2.2)
        for _ in range(9):
            step = rng.uniform(0.18, 0.3)
            slant = rng.uniform(-0.18, 0.18)
            a, b = put(turn, y, 0.012), put(turn + slant, y + step, 0.012)
            side = unit(np.cross(b - a, put(turn, y, 0.3) - a)) * rng.uniform(0.012, 0.035)
            out = put(turn, y, 0.3) - a
            made.turned([made.vertex(p, out, (0.05, 0.048, 0.046), BASE, 1.0) for p in (a - side, a + side, b + side * 0.7, b - side * 0.7)], out)
            turn, y = turn + slant, y + step
    for k in range(6):
        angle = math.tau * k / 6 + rng.uniform(-0.3, 0.3)
        at, size = np.array((1.05 * math.cos(angle), 0.0, 1.05 * math.sin(angle))), rng.uniform(0.2, 0.45)
        with own(made) as rng_:
            wave = [1.0 + rng_.uniform(-0.25, 0.25) for _ in range(6)]
            value = rng_.uniform(0.35, 0.7)
            made.round([(at, size * 1.1, wave), (at + (0, size * 0.55, 0), size, wave), (at + (0.05, size * 0.95, 0.03), size * 0.55, wave)], (value, value, value * 0.97), BASE, rng_.uniform(0, 8), 6, rng_.uniform(0, 6), capped=True)
    for y in (0.75, 2.05, 3.5):
        made.box((-0.95, y - 0.09, -0.62), (0.95, y + 0.09, -0.5), op.rust(rng), OUTER, y, 0.012)
    if broken:
        for y in (top - 1.5, top - 1.1):
            wave = [1.0] * 14
            made.round([((0.05, y + d, 0.0), 0.93 * girth, wave) for d in (-0.07, 0.07)], op.rust(rng), OUTER, 0.4, 14)
    clipped(made, (-1.35, 0.0, -1.2), (1.35, 9.4, 1.35))
    return made


def stake_post(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.6, 0.04, 0.5)
    rng = made.rng
    op.log(made, (0.0, 0.0, 0.0), (0.05, 5.2, 0.02), 0.24, op.browned(rng), 1.1, 8, 2.0)
    op.log(made, (-0.32, 0.0, 0.1), (-0.12, 3.1, 0.12), 0.13, op.timber(rng), 0.7, 8, 1.4)
    op.log(made, (0.3, 0.0, -0.08), (0.16, 2.5, -0.1), 0.12, op.timber(rng), 0.7, 8, 1.0)
    for y in (0.9, 1.05, 2.0, 2.12):
        made.round([((0.02, y - 0.045, 0.02), 0.41 - y * 0.05, [1.0, 0.8] * 5), ((0.02, y + 0.045, 0.02), 0.41 - y * 0.05, [1.0, 0.8] * 5)], (0.34, 0.27, 0.19), FRAME, y, 10)
    for y, way in ((3.1, (1.0, 0.5, 0.3)), (3.6, (-0.9, 0.55, 0.4)), (2.7, (0.2, 0.4, 1.0))):
        op.stake(made, (0.03, y, 0.02), way, 0.85, 0.05)
    op.skull(made, (0.06, 4.15, 0.3), 0.1, 0.22)
    op.mud(made, 0.1)
    return clipped(made, (-1.0, 0.0, -0.8), (1.0, 5.3, 1.1))


def lashing(made, x, y, z, tone):
    with own(made) as rng:
        for k in range(3):
            tilt = rng.uniform(-0.03, 0.03)
            made.box((x - 0.17, y - 0.1 + 0.075 * k + tilt, z - 0.035), (x + 0.17, y - 0.05 + 0.075 * k + tilt, z + 0.01), shade(tone, rng.uniform(0.7, 1.1)), FRAME, rng.uniform(0, 8), 0.008)


def bay(name, wide, kind):
    made = op.part(name, {"hide": "orc_tower", "stone": "orc_rock"}.get(kind, "orc_timber"))
    made.hold = (wide / 2, 1e6)
    made.dirt = foot_dirt(0.55, 0.04, 0.5)
    {"logs": logs_bay, "mended": mended_bay, "hide": hide_bay, "watch": watch_bay, "stone": stone_bay, "slit": slit_bay}[kind](made, wide / 2)
    clipped(made, (-wide / 2, 0.0, -BAY_DEEP), (wide / 2, BAY_HIGH, 0.0))
    return fitted(made, (-wide / 2, 0.0, -BAY_DEEP), (wide / 2, BAY_HIGH, 0.0), (0, 1))

def wall_of_logs(made, half, top, back=True):
    rng, edge = made.rng, -half - 0.08
    if back:
        made.box((-half, 0.0, -0.14), (half, top - 0.12, 0.0), shade(op.browned(rng), 0.45), BASE, 1.0, 0.0, skip=("under",))
    while edge < half + 0.02:
        radius = rng.uniform(0.13, 0.22)
        x = edge + radius - 0.03
        op.log(made, (x, 0.0, -0.24), (x + rng.uniform(-0.03, 0.03), top - rng.uniform(0.0, 0.1), -0.24), radius, op.timber(rng), 0.1, 8, 0.0, blunt=True)
        edge = x + radius


def logs_bay(made, half):
    rng = made.rng
    wall_of_logs(made, half, BAY_HIGH)
    for y in (0.95, 2.95):
        level = y + rng.uniform(-0.05, 0.05)
        op.log(made, (-half, level, -0.47), (half, level, -0.47), 0.095, op.timber(rng), 0.1, 8, 0.0, blunt=True)
        for k in range(max(1, round(half))):
            lashing(made, -half + 1.0 + 2.0 * k + rng.uniform(-0.3, 0.3) if half > 1.0 else 0.0, level, -0.56, (0.36, 0.28, 0.19))
    op.hewn(made, (-half, BAY_HIGH - 0.13, -0.3), (half, BAY_HIGH - 0.13, -0.3), OUT, UP, 0.24, 0.13, op.weathered(rng), TURNED, 4)


def mended_bay(made, half):
    rng = made.rng
    logs_bay(made, half)
    y = 1.25
    while y < 2.5:
        wide, tilt = rng.uniform(0.2, 0.32), rng.uniform(-0.05, 0.05)
        op.hewn(made, (-0.95 - rng.uniform(0, 0.3), y + tilt, -0.5), (0.75 + rng.uniform(0, 0.3), y - tilt, -0.5), OUT, UP, 0.022, wide / 2, op.plank_tone(rng), TURNED, 2, 0.01, 0.01)
        for x in (-0.8, 0.6):
            op.rivet(made, (x, y, -0.525), -1, 0.03, op.rust(rng))
        y += wide + rng.uniform(0.0, 0.05)
    for x in (-1.55, 1.45):
        made.box((x - 0.05, 2.0, -0.56), (x + 0.05, 2.3, -0.42), op.rust(rng), OUTER, 1.0, 0.01)
        for k in range(7):
            made.box((x - 0.035, 1.92 - 0.12 * k, -0.555 + 0.02 * (k % 2)), (x + 0.035, 1.99 - 0.12 * k, -0.53 + 0.02 * (k % 2)), op.iron(rng), OUTER, k, 0.01)


def hide_bay(made, half):
    rng = made.rng
    made.box((-half, 0.0, -0.1), (half, BAY_HIGH, 0.0), shade(op.browned(rng), 0.4), BASE, 1.0, 0.0, skip=("under",))
    for x in np.arange(-half, half + 0.01, half if half > 1.0 else 2.0):
        op.log(made, (x, 0.0, -0.32), (x, BAY_HIGH, -0.32), 0.18, op.timber(rng), 0.05, 8, 0.0, blunt=True)
    for y in (0.5, 3.75):
        op.log(made, (-half, y, -0.5), (half, y + 0.04, -0.5), 0.08, op.timber(rng), 0.05, 7, 0.0, blunt=True)
    for a in np.arange(-half, half - 0.01, 2.0):
        kept = len(made.rows)
        op.hide_panel(made, a + 0.05, a + 1.95, 0.35, 3.85, 0.0)
        for k in range(kept, len(made.rows)):
            row = made.rows[k]
            made.rows[k] = (row[0], row[1], -0.2 - row[2], row[3], row[4], -row[5], *row[6:])
        made.faces = [(i, k, j) if i >= kept else (i, j, k) for i, j, k in made.faces]
        for y in np.arange(0.7, 3.7, 0.45):
            lashing(made, a + 0.05, y, -0.5, (0.3, 0.22, 0.15))


def watch_bay(made, half):
    rng, edge = made.rng, -half - 0.08
    while edge < half + 0.02:
        radius = rng.uniform(0.1, 0.18)
        x = edge + radius - 0.03
        op.log(made, (x, 0.0, -0.28), (x + rng.uniform(-0.04, 0.04), 1.4 + rng.uniform(-0.3, 0.35), -0.28), radius, op.timber(rng), rng.uniform(0.3, 0.6), 7, 1.0)
        edge = x + radius
    for z in (-0.07, -0.46):
        op.log(made, (-half, 0.85, z), (half, 0.9, z), 0.07, op.timber(rng), 0.05, 7, 0.0, blunt=True)
    for x in (-half, half):
        op.log(made, (x, 0.0, -0.28), (x, BAY_HIGH, -0.28), 0.15, op.timber(rng), 0.05, 8, 0.0, blunt=True)
    op.log(made, (-half, BAY_HIGH - 0.12, -0.28), (half, BAY_HIGH - 0.12, -0.28), 0.12, op.timber(rng), 0.05, 7, 0.0, blunt=True)


def bricks(made, half, hole=None):
    rng, y, k = made.rng, 0.0, 0
    made.box((-half, 0.0, -0.4), (half, BAY_HIGH, 0.0), (0.1, 0.098, 0.095), BASE, 1.0, 0.0, skip=("under",))
    while y < BAY_HIGH - 0.02:
        big = k < 2
        high, long, face = (0.52, 1.0, -0.58) if big else (0.283, 0.6667, -0.5)
        high = min(high, BAY_HIGH - y)
        x = -half - (long / 2 if k % 2 else 0.0)
        while x < half - 0.01:
            a, b = max(-half, x), min(half, x + long)
            if not (hole and a < hole[1] - 0.05 and b > hole[0] + 0.05 and hole[2] < y + high / 2 < hole[3]):
                tone = shade(BRICK, rng.uniform(0.82, 1.08))
                made.box((a + 0.012, y + 0.012, face - rng.uniform(0.0, 0.015)), (b - 0.012, y + high - 0.012, -0.36), tone, BASE, rng.uniform(0, 8), 0.022, skip=("a",))
            x += long
        y, k = y + high, k + 1


def stone_bay(made, half):
    bricks(made, half)


def slit_bay(made, half):
    rng = made.rng
    low, high, side = 1.3, 3.3, 0.36
    bricks(made, half, (-side, side, low, high))
    made.box((-side, low - 0.1, -0.41), (side, high + 0.1, -0.4), (0.01, 0.01, 0.012), BASE, 1.0, 0.0)
    made.box((-side - 0.2, low - 0.16, -0.6), (side + 0.2, low, -0.36), shade(BRICK, 0.8), BASE, 2.0, 0.02)
    made.box((-side - 0.3, high, -0.6), (side + 0.3, high + 0.3, -0.36), shade(BRICK, 0.75), BASE, 3.0, 0.02)
    for x in (-0.15, 0.15):
        made.box((x - 0.02, low, -0.47), (x + 0.02, high, -0.43), op.rust(rng), OUTER, x, 0.004)


def corner_stone(name):
    made = op.part(name, "orc_rock")
    made.dirt = foot_dirt(0.55, 0.04, 0.5)
    rng, half = made.rng, CORNER_HALF
    made.box((-half + 0.09, 0.0, -half + 0.09), (half - 0.09, BAY_HIGH - 0.02, half - 0.09), (0.1, 0.098, 0.095), BASE, 1.0, 0.0, skip=("under",))
    y, k = 0.0, 0
    while y < BAY_HIGH - 0.02:
        big = k < 2
        high = min(0.52 if big else 0.283, BAY_HIGH - y)
        out = half if big else half - 0.06
        cut = rng.uniform(-0.18, 0.18)
        for a, b in ((-out, cut), (cut, out)):
            face = out - rng.uniform(0.0, 0.025)
            low, top = ((a, y + 0.012, -face), (b, y + high - 0.012, face)) if k % 2 else ((-face, y + 0.012, a), (face, y + high - 0.012, b))
            made.box((low[0] + 0.008, low[1], low[2] + 0.008), (top[0] - 0.008, top[1], top[2] - 0.008), shade(BRICK, rng.uniform(0.8, 1.08)), BASE, rng.uniform(0, 8), 0.024)
        y, k = y + high, k + 1
    for y in (1.3, 3.1):
        made.box((-half + 0.03, y - 0.055, -half + 0.03), (half - 0.03, y + 0.055, half - 0.03), op.rust(rng), OUTER, y, 0.012)
        for way in (1, -1):
            for x in (-0.3, 0.3):
                op.rivet(made, (x, y, (half - 0.03) * way), way, 0.04, op.iron(rng))
    return clipped(made, (-half, 0.0, -half), (half, BAY_HIGH, half))


def corner_logs(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.55, 0.04, 0.5)
    rng, half = made.rng, CORNER_HALF
    op.log(made, (0.0, 0.0, 0.0), (0.0, BAY_HIGH, 0.0), 0.4, op.browned(rng), 0.6, 8, 1.0)
    for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
        x, z, radius = 0.37 * sx, 0.37 * sz, rng.uniform(0.19, 0.23)
        op.log(made, (x, 0.0, z), (x - 0.03 * sx, BAY_HIGH - rng.uniform(0.2, 0.75), z - 0.03 * sz), radius, op.timber(rng), rng.uniform(0.45, 0.8), 8, 1.0)
    for x, z in ((0.46, 0.0), (-0.46, 0.0), (0.0, 0.46), (0.0, -0.46)):
        op.log(made, (x, 0.0, z), (x * 0.9, rng.uniform(2.6, 3.4), z * 0.9), rng.uniform(0.13, 0.16), op.timber(rng), 0.5, 7, 1.0)
    for base in (0.95, 2.45):
        for k in range(3):
            y = base + 0.075 * k + rng.uniform(-0.015, 0.015)
            made.round([((0.0, y - 0.032, 0.0), 0.63, [1.0, 0.9] * 6), ((0.0, y + 0.032, 0.0), 0.63, [1.0, 0.9] * 6)], shade((0.36, 0.28, 0.19), rng.uniform(0.7, 1.1)), FRAME, y, 12)
    return clipped(made, (-half, 0.0, -half), (half, BAY_HIGH, half))


def doorway(name, stone=False):
    made = op.part(name, "orc_rock" if stone else "orc_timber")
    made.dirt = foot_dirt(0.55, 0.04, 0.5)
    rng, deep = made.rng, GATE_DEEP
    for way in (1, -1):
        if stone:
            y, k = 0.0, 0
            made.box((min(GATE_HALF * way, 2.2 * way) + 0.03, 0.0, 0.03 - deep), (max(GATE_HALF * way, 2.2 * way) - 0.03, GATE_TOP + 0.05, deep - 0.03), (0.1, 0.098, 0.095), BASE, 1.0, 0.0)
            while y < GATE_TOP - 0.01:
                high = min(0.52 if k < 2 else 0.41, GATE_TOP - y)
                a, b = (GATE_HALF, 2.2) if way > 0 else (-2.2, -GATE_HALF)
                made.box((a, y + 0.01, -deep), (b, y + high - 0.01 + 0.06 * (y + high > GATE_TOP - 0.01), deep), shade(BRICK, rng.uniform(0.85, 1.05)), BASE, rng.uniform(0, 8), 0.03)
                y, k = y + high, k + 1
            made.box((min(1.72 * way, 2.2 * way), 4.12, -deep), (max(1.72 * way, 2.2 * way), DOORWAY_HIGH, deep), shade(BRICK, 0.8), BASE, 2.0 + way, 0.03)
        else:
            op.hewn(made, ((GATE_HALF + 0.24) * way, 0.0, 0.0), ((GATE_HALF + 0.24) * way, GATE_TOP, 0.0), EAST, OUT, 0.24, deep, op.browned(rng), BASE, 5, 0.05, 0.0, 0.08)
            for z in (-0.18, 0.18):
                op.log(made, (2.03 * way, 0.0, z), (2.03 * way, DOORWAY_HIGH, z), 0.17, op.timber(rng), 0.1, 8, 0.0, blunt=True)
            for y in (0.7, 2.7):
                for z in (-deep - 0.03, deep + 0.03):
                    made.box((1.4 if way > 0 else -2.15, y, min(z, z - 0.02)), (2.15 if way > 0 else -1.4, y + 0.1, max(z, z + 0.02)), (0.33, 0.26, 0.18), FRAME, y, 0.01)
    op.hewn(made, (-2.2, GATE_TOP + 0.24, 0.0), (2.2, GATE_TOP + 0.24, 0.0), OUT, UP, deep + 0.03, 0.24, op.weathered(rng), TURNED, 5, 0.05, 0.0)
    op.hewn(made, (-2.2, 4.02, 0.0), (2.2, 4.02, 0.0), OUT, UP, deep - 0.08, 0.13, op.browned(rng), TURNED, 4, 0.05, 0.02)
    return clipped(made, (-2.2, 0.0, -0.5), (2.2, DOORWAY_HIGH, 0.5))


def door_leaf(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.3, 0.02, 0.4)
    rng, half, top = made.rng, 1.375, 3.4
    cuts = np.linspace(-half, half, 9)
    for a, b in pairwise(cuts):
        op.hewn(made, ((a + b) / 2, 0.0, 0.0), ((a + b) / 2, top, 0.0), EAST, OUT, (b - a) / 2 - 0.004, 0.06, shade(op.browned(rng), 0.75), TURNED, 3, 0.015, 0.0)
    for y in (0.5, 1.75, 2.95):
        for way in (1, -1):
            made.box((-half, y - 0.09, 0.06 * way - 0.02), (half, y + 0.09, 0.06 * way + 0.02), op.iron(rng), OUTER, y, 0.008)
            for x in np.arange(-1.2, 1.21, 0.4):
                op.rivet(made, (x, y, 0.082 * way), way, 0.03, op.rust(rng))
    for way in (1, -1):
        kept = len(made.rows)
        for lean in (1, -1):
            op.ribbon(made, ((-0.62 * lean, 0.95), (0.0, 1.95), (0.52 * lean, 2.75)), 0.13, 0.1, RED)
            for x, y in ((0.34, 2.62), (0.74, 2.5)):
                op.ribbon(made, ((x * lean, y + 0.32), ((x + 0.07) * lean, y), ((x - 0.08) * lean, y - 0.3)), 0.24, 0.102, shade(RED, 0.8))
        if way < 0:
            made.rows[kept:] = [(-r[0], r[1], -r[2], -r[3], r[4], -r[5], *r[6:]) for r in made.rows[kept:]]
    return clipped(made, (-half, 0.0, -0.125), (half, top, 0.125))


def rail(name):
    made = op.part(name, "orc_timber")
    made.hold = (1.0, 1e6)
    made.dirt = lambda p: 0.05
    rng = made.rng
    for y, r in ((0.5, 0.045), (0.93, 0.055)):
        op.log(made, (-1.0, y + rng.uniform(-0.04, 0.04), 0.0), (1.0, y + rng.uniform(-0.04, 0.04), 0.0), r, op.timber(rng), 0.05, 7, 0.0, blunt=True)
    for x in (-0.9, 0.35):
        op.log(made, (x, 0.0, 0.03), (x + 0.03, 1.0, 0.03), 0.07, op.timber(rng), 0.1, 7, 0.0, blunt=True)
    return fitted(clipped(made, (-1.0, 0.0, -0.15), (1.0, 1.0, 0.15)), (-1.0, 0.0, -0.15), (1.0, 1.0, 0.15))


def lid(name, form):
    made = op.part(name, "orc_hide")
    rng, half = made.rng, LID / 2

    def at(u, v, way, lift=0.0):
        reach = 1.0 - v
        x = -half + LID * u
        if form == "end" and u > 0.5:
            x = min(x, half * (1.0 - 0.72 * v))
        if form == "single":
            x *= 1.0 - 0.9 * v
        sag = 0.22 * (0.5 - 0.5 * math.cos(math.tau * u * 5)) * (0.3 + 0.7 * reach) + 0.22 * math.sin(math.pi * v)
        slope = unit((0.0, half, LID_RISE))
        return np.array((x, LID_RISE * v - sag * min(1.0, 4 * v * (1 - v) + 0.2), half * reach * way)) + slope * (1, 1, way) * lift

    def cap(u, v, end, lift=0.0):
        reach = 1.0 - v
        span = 0.72 if form == "end" else 0.9
        x = half * (1.0 - span * v) * end
        slope = unit((LID_RISE, half * span, 0.0))
        wide = half * (1.0 - (1.0 if form == "end" else 0.9) * v)
        sag = 0.2 * math.sin(math.pi * v) * reach
        return np.array((x, LID_RISE * v - sag, wide * (2 * u - 1) * end * -1.0)) + slope * (end, 1, 1) * lift

    def skins(place, flip):
        order, k = rng.sample(range(6), 6), 0
        for row, (v0, v1) in enumerate(((-0.02, 0.38), (0.3, 0.7), (0.62, 1.0))):
            count = 4 if row % 2 else 5
            cuts = [0.0] + [(c + rng.uniform(-0.16, 0.16)) / count for c in range(1, count)] + [1.0]
            for i in range(count):
                skin = op.SKINS[order[k % 6]]
                k += 1
                with own(made) as rng_:
                    cols, rows = 5, 2
                    wave, seed = [rng_.uniform(0, 6.28) for _ in range(4)], rng_.uniform(0, 8)
                    lift = 0.03 + 0.05 * row + 0.025 * (i % 2)
                    grid, tones = [], []
                    for j in range(rows + 1):
                        line, colour = [], []
                        for c in range(cols + 1):
                            p, q = c / cols, j / rows
                            u = min(1.0, max(0.0, cuts[i] - 0.012 + (cuts[i + 1] - cuts[i] + 0.024) * p + 0.01 * math.sin(8 * q + wave[0])))
                            v = max(0.0, v0 + (v1 - v0) * q - (0.05 * (0.5 + 0.5 * math.sin(7 * p + wave[1])) + 0.04 * rng_.random()) * (1.0 - q) ** 3)
                            line.append(place(u, v, lift))
                            rim = p in (0.0, 1.0) or q == 0.0
                            colour.append(shade(skin, (0.4 if rim else 0.85) * (0.8 + 0.35 * rng_.random())))
                        grid.append(line)
                        tones.append(colour)
                    if flip:
                        grid, tones = [g[::-1] for g in grid], [t[::-1] for t in tones]
                    op.sheet(made, grid, tones, BASE, seed, both=0.6)

    faces = [(lambda u, v, lift, w=way: at(u, v, w, lift), way < 0) for way in (1, -1)]
    if form == "single":
        faces += [(lambda u, v, lift, e=end: cap(u, v, e, lift), False) for end in (1, -1)]
    if form == "end":
        faces += [(lambda u, v, lift: cap(u, v, 1, lift), False)]
    for place, flip in faces:
        skins(place, flip)
        for u in (0.08, 0.37, 0.66, 0.93):
            op.log(made, place(u, 0.0, 0.2), place(min(1.0, max(0.0, u + rng.uniform(-0.03, 0.03))), 1.0, 0.2), 0.075, op.weathered(rng), 0.12, 6, 0.0, FRAME, blunt=True, plain=True)
        for u in (0.02, 0.25, 0.5, 0.75, 0.98):
            op.log(made, place(u, 0.0, -0.12), place(u, 0.97, -0.14), 0.09, op.timber(rng), 0.1, 6, 0.0, FRAME, blunt=True, plain=True)
        for v in (0.3, 0.66):
            op.log(made, place(0.02, v, -0.28), place(0.98, v, -0.28), 0.08, op.timber(rng), 0.1, 6, 0.0, FRAME, blunt=True, plain=True)
    if form != "single":
        op.log(made, (-half, LID_RISE + 0.04, 0.0), (half * (0.34 if form == "end" else 1.0), LID_RISE + 0.02, 0.0), 0.15, op.browned(rng), 0.1, 8, 1.0, FRAME, blunt=True)
    else:
        for k in range(7):
            angle = math.tau * k / 7
            op.log(made, (0.75 * math.cos(angle), LID_RISE - 0.25, 0.75 * math.sin(angle)), (-0.5 * math.cos(angle), LID_RISE + rng.uniform(0.7, 1.1), -0.5 * math.sin(angle)), 0.08, mix(op.timber(rng), SOOT, 0.6), 0.1, 6, 0.0, FRAME, blunt=True, plain=True)
    clipped(made, (-half, -0.25, -half), (half, LID_RISE + 1.2, half))
    return fitted(made, (-half, 0.0, -half), (half, LID_RISE, half), (0, 2)) if form != "single" else fitted(made, (-half, 0.0, -half), (half, LID_RISE + 1.0, half), (0, 2))


def hanging_rail(name):
    made = op.part(name, "orc_timber")
    made.dirt = foot_dirt(0.5, 0.04, 0.5)
    rng = made.rng
    for x in (-1.6, 1.6):
        for z in (-0.5, 0.5):
            op.log(made, (x, 0.0, z), (x, 2.75, -z * 0.12), 0.09, op.timber(rng), 0.1, 7, 0.0, blunt=True)
        lashing(made, x, 2.5, 0.12, (0.34, 0.26, 0.18))
    op.log(made, (-1.95, 2.55, 0.0), (1.95, 2.6, 0.0), 0.09, op.timber(rng), 0.1, 8, 0.0, blunt=True)
    for x, long, fat in ((-1.0, 1.35, 0.26), (0.05, 1.05, 0.2), (0.95, 1.5, 0.29)):
        top = 2.4
        for k in range(3):
            made.box((x - 0.03, top - 0.1 * k, -0.02), (x + 0.03, top - 0.1 * k + 0.08, 0.02), op.iron(rng), OUTER, k, 0.006)
        flesh = shade((0.42, 0.13, 0.09), rng.uniform(0.7, 1.1))
        wave = [1.0 + rng.uniform(-0.2, 0.2) for _ in range(8)]
        y = top - 0.25
        rings = [((x, y - long * t, 0.02 * math.sin(6 * t)), fat * s, wave) for t, s in ((0.0, 0.3), (0.12, 0.6), (0.4, 1.0), (0.7, 0.85), (0.9, 0.45), (1.0, 0.2))]
        made.round(rings, flesh, FRAME, rng.uniform(0, 8), 8, 0.0, [shade(flesh, v) for v in (0.7, 1.0, 1.3, 1.0, 0.7, 0.4)], capped=True)
        for r in range(4):
            level = y - long * (0.35 + 0.09 * r)
            made.box((x - fat * 0.75, level, fat * 0.78), (x + fat * 0.75, level + 0.035, fat * 1.02), shade(op.BONE, 0.75), FRAME, r, 0.01)
    return clipped(made, (-2.0, 0.0, -0.6), (2.0, 2.9, 0.6))


PARTS = {
    "stockade-a": stockade,
    "stockade-b": stockade,
    "stockade-patched": lambda n: stockade(n, True),
    "stockade-corner": crib,
    "camp-gate-frame": frame,
    "camp-gate-leaf": leaf,
    "camp-gate-pillar-left": lambda n: pillar(n, 1.35, (8.9, 7.4, 8.3), 1.0),
    "camp-gate-pillar-right": lambda n: pillar(n, -1.0, (6.9, 7.9, 6.4), 1.06, True),
    "stake-post": stake_post,
    "bay-logs": lambda n: bay(n, 4.0, "logs"),
    "bay-logs-half": lambda n: bay(n, 2.0, "logs"),
    "bay-logs-mended": lambda n: bay(n, 4.0, "mended"),
    "bay-hide": lambda n: bay(n, 4.0, "hide"),
    "bay-hide-half": lambda n: bay(n, 2.0, "hide"),
    "bay-watch": lambda n: bay(n, 4.0, "watch"),
    "bay-watch-half": lambda n: bay(n, 2.0, "watch"),
    "bay-stone": lambda n: bay(n, 4.0, "stone"),
    "bay-stone-half": lambda n: bay(n, 2.0, "stone"),
    "bay-stone-slit": lambda n: bay(n, 4.0, "slit"),
    "gate-way-logs": doorway,
    "gate-way-stone": lambda n: doorway(n, True),
    "door-leaf": door_leaf,
    "rail": rail,
    "corner-logs": corner_logs,
    "corner-stone": corner_stone,
    "lid-span": lambda n: lid(n, "span"),
    "lid-end": lambda n: lid(n, "end"),
    "lid-single": lambda n: lid(n, "single"),
    "meat-rail": hanging_rail,
    "skull-pole": op.skull_pole,
    "scene-stump-a": op.stump,
    "scene-stump-b": op.stump,
}


def main():
    parser = argparse.ArgumentParser(description="Models the orc family's parts as the world places them: stockade, gate, wall bays, rail and hide lids (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        made = make(name)
        rows, order = made.arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, made.finish, rows, order))
        print("orc_camp_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
