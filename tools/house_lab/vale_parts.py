from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import vale_sheet as sheet
from tools.house_lab.ring_parts import BASE, OUTER, TURNED, Part, glb, iron_tone, muted, oak, unit

LONG, HIGH = 5.0, 5.0
SCALE = LONG / 4.0
OVER = 0.25
FACE_IN, FACE_OUT = -0.55, 0.72
TIMBER, THATCH = "vale_timber", "vale_thatch"
GATE_OPEN, GATE_HIGH = 4.8, 4.4
LEAF_HALF = 1.25
WALL_TOP, WALL_IN, WALL_OUT = 5.5, -1.6, 2.1
LEAF_LIMIT = LEAF_HALF
POST_HALF, POST_HIGH = 0.3, 6.0


class Green(Part):
    def uv(self, name, fu, fv):
        u0, v0, u1, v1 = sheet.cell_uv(name)
        return u0 + (u1 - u0) * fu, v0 + (v1 - v0) * fv

    def tube(self, path, radii, tone, cell="bark", sides=5, along=0.2):
        rows = []
        path = [np.asarray(p, float) for p in path]
        for i, (point, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            east = unit(np.cross(ahead, (0.0, 1.0, 0.0)) if abs(ahead[1]) < 0.95 else np.cross(ahead, (1.0, 0.0, 0.0)))
            north = np.cross(east, ahead)
            row = []
            for k in range(sides + 1):
                turn = math.tau * k / sides
                out = east * math.cos(turn) + north * math.sin(turn)
                u, v = self.uv(cell, 0.04 + 0.4 * k / sides, (i * along) % 0.9)
                row.append(self.vertex(point + out * reach, out, tone, u, v))
            rows.append(row)
        for low, high in pairwise(rows):
            for k in range(sides):
                self.faces += [(low[k], low[k + 1], high[k + 1]), (low[k], high[k + 1], high[k])]

    def card(self, root, aim, out, size, cell, tone, aspect=1.0, limit=LONG / 2):
        aim, out = unit(aim), unit(out)
        side = np.cross(aim, out)
        side = unit(side) if np.linalg.norm(side) > 1e-6 else np.array((1.0, 0.0, 0.0))
        base = root - aim * size * 0.12
        half = side * size * aspect / 2
        corners = [base - half, base + half, base + half + aim * size, base - half + aim * size]
        if any(abs(c[0]) > limit for c in corners):
            return
        corners = [np.array((c[0], max(c[1], 0.0), c[2])) for c in corners]
        u0, v0, u1, v1 = sheet.cell_uv(cell)
        soft = unit(out * 0.7 + np.array((0.0, 0.35, 0.0)))
        ids = [self.vertex(p, soft + side * d, np.asarray(tone) * share, u, v) for p, (u, v), d, share in zip(corners, ((u0, v1), (u1, v1), (u1, v0), (u0, v0)), (-0.3, 0.3, 0.3, -0.3), (0.6, 0.6, 1.0, 1.0), strict=True)]
        self.fan(ids)

    def slab(self, section, x0, x1, tone, cell="bark"):
        for (az, ay), (bz, by) in pairwise(section):
            n = unit((0.0, bz - az, -(by - ay)))
            mid = np.array(((az + bz) / 2, (ay + by) / 2))
            n = n if n[2] * (mid[0] - 0.1) + n[1] * (mid[1] - 2.0) > 0 else -n
            quad = [(x0, ay, az), (x1, ay, az), (x1, by, bz), (x0, by, bz)]
            uvs = [self.uv(cell, 0.05 + 0.3 * (i % 2), 0.05 + 0.3 * (i // 2)) for i in (0, 1, 3, 2)]
            self.turned([self.vertex(p, n, tone, *uv) for p, uv in zip(quad, uvs, strict=True)], n)


def hold(x):
    return min(1.0, max(0.0, (LONG / 2 - abs(x)) / 1.0))


def living_wall(name):
    made = Green(name)
    made.hold = (LONG / 2, 1e6)
    rng = made.rng
    section = [(FACE_IN, 0.0), (FACE_IN + 0.05, 3.4), (0.0, 3.8), (FACE_OUT - 0.15, 3.5), (FACE_OUT, 0.0)]
    made.slab(section, -LONG / 2, LONG / 2, (0.45, 0.42, 0.36))
    made.slab([(FACE_IN, 0.0), (FACE_OUT, 0.0)], -LONG / 2, LONG / 2, (0.45, 0.42, 0.36))
    for row, z in (("in", FACE_IN + 0.08), ("out", FACE_OUT - 0.1)):
        for i in range(int(LONG / 0.5) + 1):
            x = -LONG / 2 + 0.5 * i
            lot = random.Random("stake-%s-%.1f" % (row, x))
            top = 4.2 + lot.uniform(0.0, 0.7)
            bow = lot.uniform(-0.05, 0.05)
            lean = lot.uniform(0.05, 0.22) * (1 if row == "out" else -0.5)
            path = [(x + bow * k, top * k / 3, z + lean * (k / 3) ** 2) for k in range(4)]
            made.tube(path, [0.1 * (1 - 0.35 * k / 3) for k in range(4)], [c * lot.uniform(0.8, 1.05) for c in (0.95, 0.9, 0.85)], "bark", 6, 0.28)
            if row == "in" or lot.random() < 0.5:
                made.card((x + bow * 3, top, z + lean), (lot.uniform(-0.3, 0.3), 1.0, 0.4 if row == "out" else -0.4), (0.0, 0.3, 1.0 if row == "out" else -1.0), 0.8, "thorn" if row == "out" else "vine", (0.8, 0.8, 0.8))
    for face, z0, way in (("out", FACE_OUT + 0.02, 1),):
        for j in range(7):
            y = 0.5 + 0.62 * j + (0.2 if face == "out" else 0.0)
            phase = j * 1.7
            path = [(x, y + 0.05 * math.sin(x * 3 + phase), z0 + way * 0.07 * math.sin(math.tau * x / 1.0 + phase)) for x in np.linspace(-LONG / 2 - 0.05, LONG / 2 + 0.05, 11)]
            made.tube(path, [0.033] * 11, (0.4, 0.34, 0.28), "bark", 4, 0.1)
    for i in range(int(34 * SCALE)):
        x = rng.uniform(-LONG / 2 - 0.1, LONG / 2 + 0.1)
        y0 = rng.uniform(0.2, 3.8)
        reach = rng.uniform(0.35, 1.05) * (0.4 + 0.6 * hold(x))
        sag = rng.uniform(-0.5, 0.35)
        along = rng.uniform(-1.1, 1.1)
        path = [(max(-2.1, min(2.1, x + along * t)), y0 + sag * t + 0.35 * math.sin(t * 3 + x), FACE_OUT + 0.05 + reach * t) for t in np.linspace(0.0, 1.0, 6)]
        made.tube(path, [0.048 * (1.0 - 0.7 * t) for t in np.linspace(0.0, 1.0, 6)], [c * rng.uniform(0.75, 1.0) for c in (0.8, 0.75, 0.7)], "bark", 4, 0.2)
    for i in range(int(9 * SCALE)):
        x = rng.uniform(-LONG / 2, LONG / 2)
        start = np.array((x, 4.0 + rng.uniform(0, 0.5), FACE_OUT - 0.3))
        path = [start + np.array((rng.uniform(-0.6, 0.6) * t, 0.55 * math.sin(t * 2.2) - 1.25 * t * t, 1.4 * t)) for t in np.linspace(0.0, 1.0, 7)]
        made.tube(path, [0.06 * (1.0 - 0.75 * t) for t in np.linspace(0.0, 1.0, 7)], (0.75, 0.7, 0.62), "bark", 5, 0.2)
    for i in range(int(440 * SCALE)):
        x = rng.uniform(-LONG / 2 - 0.1, LONG / 2 + 0.1)
        y = rng.uniform(0.0, 4.6)
        z = FACE_OUT + rng.uniform(0.0, 0.2) + (0.35 if y > 3.8 else 0.0)
        aim = (rng.uniform(-0.9, 0.9), rng.uniform(-0.7, 0.6), rng.uniform(0.15, 0.8))
        made.card((x, y, z), aim, (0.0, 0.25, 1.0), rng.uniform(0.7, 1.15), "thorn" if rng.random() < 0.55 else "thorn_b", [c * rng.uniform(0.7, 1.0) for c in (0.82, 0.8, 0.78)])
    for i in range(int(300 * SCALE)):
        x = rng.uniform(-LONG / 2 - 0.1, LONG / 2 + 0.1)
        y = rng.uniform(0.0, 4.9)
        aim = (rng.uniform(-0.8, 0.8), rng.uniform(-1.0, 0.5), rng.uniform(-0.8, -0.1))
        made.card((x, y, FACE_IN - rng.uniform(0.0, 0.25)), aim, (0.0, 0.25, -1.0), rng.uniform(0.65, 1.05), "vine" if rng.random() < 0.5 else "vine_b", [c * rng.uniform(0.8, 1.05) for c in (0.9, 0.92, 0.82)])
    for i in range(int(150 * SCALE)):
        x = rng.uniform(-LONG / 2, LONG / 2)
        z = rng.uniform(FACE_IN, FACE_OUT)
        outer = z > 0.1
        made.card((x, rng.uniform(3.3, 4.5), z), (rng.uniform(-0.5, 0.5), 1.0, rng.uniform(0.1, 0.7) if outer else rng.uniform(-0.7, -0.1)), (0.0, 1.0, 0.5 if outer else -0.5), rng.uniform(0.8, 1.2), (("thorn", "thorn_b") if outer else ("vine", "vine_b"))[i % 2], [c * rng.uniform(0.75, 1.0) for c in (0.85, 0.85, 0.8)])
    for i in range(int(14 * SCALE)):
        x = -LONG / 2 + (i + rng.random()) * LONG / int(14 * SCALE)
        top = rng.uniform(3.4, 4.9)
        path = [(x + 0.18 * math.sin(t * 5 + i), top - 3.2 * t * rng.uniform(0.55, 1.0), FACE_IN - 0.05 - 0.2 * math.sin(math.pi * t)) for t in np.linspace(0.0, 1.0, 7)]
        made.tube(path, [0.02] * 7, (0.55, 0.5, 0.3), "twig", 4, 0.15)
    for i in range(int(42 * SCALE)):
        x = rng.uniform(-LONG / 2 + 0.05, LONG / 2 - 0.05)
        y = rng.uniform(0.1, 3.7)
        kind = ("white", "yellow", "violet", "pink")[rng.choices(range(4), (5, 4, 3, 2))[0]]
        made.card((x, y, FACE_IN - 0.08), (rng.uniform(-0.2, 0.2), 0.5, -0.9), (0.0, 0.3, -1.0), rng.uniform(0.5, 0.8), kind, (1.0, 1.0, 1.0))
    for i in range(int(26 * SCALE)):
        x = rng.uniform(-LONG / 2, LONG / 2)
        y = rng.choice([rng.uniform(0.0, 0.6), rng.uniform(0.0, 4.5)])
        made.card((x, y, FACE_IN - 0.12), (0.0, 0.2, -1.0), (0.0, 0.1, -1.0), rng.uniform(0.35, 0.7), "moss" if rng.random() < 0.5 else "moss_b", (1.0, 1.0, 1.0))
    made.rows = [(x, min(max(y, 0.0), WALL_TOP), min(max(z, WALL_IN), WALL_OUT), *rest) for x, y, z, *rest in made.rows]
    return made


def blob(made, centre, radii, tone, slot, seed, sides=8, rings=5, rough=0.06, east=(1.0, 0.0, 0.0), aim=(0.0, 1.0, 0.0)):
    rng = made.rng
    aim, east = unit(aim), unit(east)
    layout = []
    for i in range(rings + 1):
        t = math.pi * i / rings
        middle = np.asarray(centre, float) + aim * radii[1] * math.cos(t) * -1.0
        radius = max(math.sin(t), 0.0)
        wave = [1.0 + rng.uniform(-rough, rough) for _ in range(sides)]
        layout.append((middle, radius, wave))
    scaled = []
    for middle, radius, wave in layout:
        scaled.append((middle, radius * max(radii[0], radii[2]), wave))
    made.round(scaled, tone, slot, seed, sides, 0.0, None, tuple(east))


def bear(made, at, size, tone, face):
    x, y, z = at
    head = (x, y + 0.12 * size, z + 0.05 * size * face)
    blob(made, (x, y - 0.5 * size, z - 0.05 * size * face), (0.38 * size, 0.46 * size, 0.34 * size), tone, BASE, 1.2, 9, 5, 0.09)
    blob(made, head, (0.27 * size, 0.24 * size, 0.27 * size), tone, BASE, 2.2, 9, 5, 0.07)
    blob(made, (x, y + 0.0 * size, z + 0.34 * size * face), (0.13 * size, 0.1 * size, 0.2 * size), [c * 0.9 for c in tone], BASE, 3.3, 7, 4, 0.05, aim=(0.0, 0.0, face))
    blob(made, (x, y + 0.05 * size, z + 0.56 * size * face), (0.05 * size, 0.04 * size, 0.05 * size), (0.12, 0.1, 0.09), OUTER, 0.5, 6, 3, 0.02)
    for way in (-1, 1):
        blob(made, (x + way * 0.2 * size, y + 0.38 * size, z), (0.07 * size, 0.07 * size, 0.045 * size), tone, BASE, 4.4, 7, 3, 0.05)


def gate_post(name):
    made = Part(name)
    made.hold = (0.42, 0.45)
    rng = made.rng
    made.dirt = lambda p: max(0.1, 0.8 * math.exp(-max(p[1], 0.0) / 0.5))
    tone, seed = oak(rng), 4.4
    made.beam((0.0, 0.0, 0.0), (0.0, POST_HIGH, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), POST_HALF, POST_HALF, tone, BASE, seed, 8, 0.07, 0.012)
    for y in (0.9, 3.4):
        made.box((-POST_HALF - 0.05, y, -POST_HALF - 0.05), (POST_HALF + 0.05, y + 0.12, POST_HALF + 0.05), iron_tone(rng), OUTER, 0.2, 0.012)
    for k in (-1, 0, 1):
        made.box((k * 0.1 - 0.018, 4.0, POST_HALF - 0.003), (k * 0.1 + 0.018, 5.3, POST_HALF + 0.02), (0.25, 0.2, 0.15), BASE, 2.0, 0.008)
    made.box((-POST_HALF - 0.08, POST_HIGH - 0.02, -POST_HALF - 0.08), (POST_HALF + 0.08, POST_HIGH + 0.14, POST_HALF + 0.08), oak(rng), TURNED, 1.1, 0.03)
    bear(made, (0.0, POST_HIGH + 0.95, 0.0), 1.7, [c * 1.5 for c in tone], 1)
    return made


def leaf_blade(name):
    made = Green(name)
    made.hold = (LEAF_HALF, 1e6)
    rng = made.rng
    count = 5
    edges = np.linspace(-LEAF_HALF, LEAF_HALF, count + 1)
    for a, b in pairwise(edges):
        mid, half = (a + b) / 2, (b - a) / 2
        lot = random.Random("log-%.2f" % mid)
        for dz, (lo, hi) in ((0.0, (0.05, GATE_HIGH - lot.uniform(0.0, 0.2))),):
            path = [(mid + lot.uniform(-0.01, 0.01), lo + (hi - lo) * k / 4, dz) for k in range(5)]
            made.tube(path, [half * 0.96] * 5, [c * lot.uniform(0.85, 1.05) for c in (0.95, 0.88, 0.8)], "bark", 8, 0.22)
    for y in (0.6, 2.2, 3.8):
        made.tube([(-LEAF_HALF - 0.04, y, -0.2), (0.0, y, -0.2), (LEAF_HALF + 0.04, y, -0.2)], [0.075] * 3, (0.8, 0.75, 0.68), "bark", 6, 0.3)
    for y in (0.6, 2.2, 3.8):
        made.tube([(-LEAF_HALF - 0.04, y + 0.28, 0.3), (0.0, y + 0.28, 0.3), (LEAF_HALF + 0.04, y + 0.28, 0.3)], [0.06] * 3, (0.8, 0.75, 0.68), "bark", 6, 0.3)
    for i in range(16):
        x = rng.uniform(-LEAF_HALF, LEAF_HALF)
        y0 = rng.uniform(0.2, GATE_HIGH - 0.4)
        path = [(x + rng.uniform(-0.5, 0.5) * t, y0 + rng.uniform(-0.4, 0.4) * t, 0.3 + 0.5 * math.sin(t * 1.8)) for t in np.linspace(0.0, 1.0, 5)]
        made.tube(path, [0.04 * (1.0 - 0.6 * t) for t in np.linspace(0.0, 1.0, 5)], (0.75, 0.7, 0.62), "bark", 4, 0.2)
    for i in range(170):
        x = rng.uniform(-LEAF_HALF - 0.05, LEAF_HALF + 0.05)
        y = rng.uniform(0.0, GATE_HIGH)
        aim = (rng.uniform(-0.9, 0.9), rng.uniform(-0.7, 0.6), rng.uniform(0.15, 0.8))
        made.card((x, y, 0.35 + rng.uniform(0.0, 0.25)), aim, (0.0, 0.25, 1.0), rng.uniform(0.7, 1.1), "thorn" if rng.random() < 0.55 else "thorn_b", [c * rng.uniform(0.7, 1.0) for c in (0.82, 0.8, 0.78)], 1.0, LEAF_LIMIT)
    for i in range(70):
        x = rng.uniform(-LEAF_HALF, LEAF_HALF)
        y = rng.uniform(0.0, GATE_HIGH - 0.2)
        made.card((x, y, -0.3), (rng.uniform(-0.8, 0.8), rng.uniform(-1.0, 0.4), -0.5), (0.0, 0.25, -1.0), rng.uniform(0.6, 0.95), "vine" if rng.random() < 0.5 else "vine_b", (0.9, 0.92, 0.82), 1.0, LEAF_LIMIT)
    for i in range(9):
        x, y = rng.uniform(-LEAF_HALF, LEAF_HALF), rng.uniform(0.2, 3.2)
        kind = ("white", "yellow", "violet", "pink")[i % 4]
        made.card((x, y, -0.32), (0.0, 0.5, -0.9), (0.0, 0.3, -1.0), rng.uniform(0.5, 0.7), kind, (1.0, 1.0, 1.0), 1.0, LEAF_LIMIT)
    return made


def guard_house(name):
    made = Part(name)
    rng = made.rng
    made.dirt = lambda p: max(0.12, 0.9 * math.exp(-max(p[1], 0.0) / 0.6))
    wide, deep, high, r = 6.4, 4.8, 3.0, 0.19
    courses = int(high / (2 * r * 0.93))
    for c in range(courses):
        y = r + c * 2 * r * 0.93
        over = 0.3 if c % 2 == 0 else 0.0
        for (a, b, fixed, along, face) in ((-wide / 2 - over * (c % 2 == 0), wide / 2 + over * (c % 2 == 0), -deep / 2, "x", "south"), (-wide / 2 - over * (c % 2 == 0), wide / 2 + over * (c % 2 == 0), deep / 2, "x", "north")):
            spans = [(a, b)]
            if face == "south":
                door = (-0.6, 0.4)
                if y < 2.15:
                    spans = [(a, door[0]), (door[1], b)]
            for lo, hi in spans:
                lot = random.Random("log-%s-%d-%.1f" % (face, c, lo))
                tone = [c * 1.5 for c in oak(lot)]
                made.round([((lo, y, fixed), r * lot.uniform(0.95, 1.05), [1.0 + lot.uniform(-0.06, 0.06) for _ in range(8)]), (((lo + hi) / 2, y + lot.uniform(-0.01, 0.01), fixed), r, [1.0 + lot.uniform(-0.06, 0.06) for _ in range(8)]), ((hi, y, fixed), r * 0.97, [1.0] * 8)], tone, BASE, lot.uniform(0, 8), 8, 0.0, None, (0.0, 1.0, 0.0), True)
        for fixed, over2 in ((-wide / 2, 0.3 if c % 2 else 0.0), (wide / 2, 0.3 if c % 2 else 0.0)):
            lot = random.Random("end-%d-%.1f" % (c, fixed))
            tone = [c * 1.5 for c in oak(lot)]
            window = abs(fixed - wide / 2) < 1e-6 and 1.1 < y < 1.9
            spans = [(-deep / 2 - over2, deep / 2 + over2)] if not window else [(-deep / 2 - over2, -0.5), (0.5, deep / 2 + over2)]
            for lo, hi in spans:
                made.round([((fixed, y, lo), r, [1.0] * 8), ((fixed, y, (lo + hi) / 2), r, [1.0 + lot.uniform(-0.06, 0.06) for _ in range(8)]), ((fixed, y, hi), r * 0.97, [1.0] * 8)], tone, BASE, lot.uniform(0, 8), 8, 0.0, None, (0.0, 1.0, 0.0), True)
    top = courses * 2 * r * 0.93
    for fixed in (-wide / 2, wide / 2):
        for k in range(6):
            half = deep / 2 * (1 - k / 6.5)
            y0 = top + k * 0.37
            made.box((fixed - 0.07, y0, -half), (fixed + 0.07, y0 + 0.37, half), oak(rng), BASE, rng.uniform(0, 8), 0.012)
    made.box((-0.6, 0.0, -deep / 2 - 0.03), (0.4, 2.1, -deep / 2 + 0.05), oak(rng), TURNED, 2.0, 0.02)
    for y in (0.5, 1.5):
        made.box((-0.58, y, -deep / 2 - 0.05), (0.38, y + 0.07, -deep / 2 - 0.03), iron_tone(rng), OUTER, 0.2, 0.01)
    for sx in (-0.5, 0.5):
        made.box((wide / 2 + r - 0.02, 1.1, sx - 0.05), (wide / 2 + r + 0.06, 1.9, sx + 0.05), oak(rng), TURNED, 1.0, 0.01)
    for fixed in (-1, 1):
        made.box((-wide / 2 - 0.55, 0.0, fixed * (deep / 2) - 0.2), (-wide / 2 - 0.2, 0.0 + 0.3, fixed * (deep / 2) + 0.2), (0.45, 0.43, 0.4), 1.0, 0.0, 0.02)
    return made


def guard_roof(name):
    made = Part(name)
    rng = made.rng
    wide, deep = 6.4, 4.8
    eave, rise, over = 3.05, 2.5, 0.7
    hx, hz, thick = wide / 2 + over, deep / 2 + over, 0.34
    ridge = eave + rise
    for way in (1, -1):
        for i in range(8):
            a, b = -hx + 2 * hx * i / 8, -hx + 2 * hx * (i + 1) / 8
            lot = random.Random("thatch-%d-%d" % (way, i))
            lift = lot.uniform(-0.05, 0.05)
            tone = muted(lot, 0.78, 0.08, 0.05)
            pts = [(a + 0.01, eave - 0.1, way * hz), (b - 0.01, eave - 0.1, way * hz), (b - 0.01, ridge + 0.1 + lift, 0.0), (a + 0.01, ridge + 0.1 + lift, 0.0)]
            made.hexa([(a + 0.01, eave - 0.1 - thick, way * hz), (b - 0.01, eave - 0.1 - thick, way * hz), (b - 0.01, ridge - thick * 0.6, way * 0.05), (a + 0.01, ridge - thick * 0.6, way * 0.05), pts[0], pts[1], pts[2], pts[3]], tone, BASE, lot.uniform(0, 8), 0.03, 0.15)
    made.box((-hx - 0.12, ridge + 0.02, -0.14), (hx + 0.12, ridge + 0.26, 0.14), (0.86, 0.8, 0.62), BASE, 3.0, 0.05, 0.2)
    return made


def elm_tower(name):
    made = Green(name)
    rng = made.rng
    trunk = [(0.12 * math.sin(k), k * 1.5, 0.1 * math.cos(k * 1.3)) for k in range(0, 5)]
    made.tube(trunk, [0.78, 0.66, 0.58, 0.5, 0.42], (0.95, 0.9, 0.85), "bark", 10, 0.5)
    limbs = []
    for k in range(5):
        a = math.tau * k / 5 + rng.uniform(-0.3, 0.3)
        start = np.array(trunk[-1]) + np.array((0.0, -0.4, 0.0))
        out = np.array((math.cos(a), 0.0, math.sin(a)))
        path = [start + out * 0.9 * t + np.array((0.0, 2.2 * t - 0.5 * t * t, 0.0)) for t in np.linspace(0.0, 3.2, 5)]
        made.tube(path, [0.3 - 0.045 * i for i in range(5)], (0.95, 0.9, 0.85), "bark", 7, 0.4)
        limbs.append(path)
        for s in range(2):
            fork = np.array(path[2 + s])
            aim = unit(out * rng.uniform(0.6, 1.3) + np.array((rng.uniform(-0.4, 0.4), 1.0, rng.uniform(-0.4, 0.4))))
            tip = [fork + aim * t for t in np.linspace(0.0, 2.8, 4)]
            made.tube(tip, [0.16 - 0.035 * i for i in range(4)], (0.92, 0.88, 0.8), "bark", 5, 0.4)
            limbs.append(tip)
    for k in range(10):
        a = rng.uniform(0, math.tau)
        made.card((0.55 * math.cos(a), rng.uniform(0.2, 1.8), 0.55 * math.sin(a)), (0.0, 0.5, 0.0), (math.cos(a), 0.0, math.sin(a)), rng.uniform(0.5, 0.9), "moss" if k % 2 else "moss_b", (1.0, 1.0, 1.0))
    for i in range(900):
        path = limbs[rng.randrange(len(limbs))]
        t = rng.uniform(0.2, 1.0) * (len(path) - 1)
        p = np.array(path[min(int(t), len(path) - 1)]) * (1 - t % 1) + np.array(path[min(int(t) + 1, len(path) - 1)]) * (t % 1)
        spread = np.array((rng.gauss(0, 1.3), rng.gauss(0, 0.6), rng.gauss(0, 1.3)))
        root = p + spread
        outward = unit(np.array((root[0], max(root[1] - 5.5, 0.1) * 0.5, root[2])))
        aim = unit(outward * 0.6 + np.array((rng.uniform(-0.7, 0.7), rng.uniform(-0.2, 0.8), rng.uniform(-0.7, 0.7))))
        made.card(root, aim, outward, rng.uniform(0.7, 1.25), "elm" if rng.random() < 0.4 else "elm_b", [c * rng.uniform(0.55, 0.9) for c in (0.8, 0.9, 0.7)], 1.1)
    return made


def platform(name):
    made = Part(name)
    rng = made.rng
    y, radius = 6.9, 1.9
    for i in range(12):
        a, b = math.tau * i / 12, math.tau * (i + 1) / 12
        p = [(0.5 * math.cos(a), y, 0.5 * math.sin(a)), (radius * math.cos(a), y, radius * math.sin(a)), (radius * math.cos(b), y, radius * math.sin(b)), (0.5 * math.cos(b), y, 0.5 * math.sin(b))]
        made.hexa([(q[0], y - 0.09, q[2]) for q in p] + [(q[0], y + 0.03, q[2]) for q in p], oak(rng), BASE, rng.uniform(0, 8), 0.012, 0.2)
        if i % 2 == 0:
            ax, az = radius * math.cos(a), radius * math.sin(a)
            made.beam((ax, y, az), (ax, y + 1.1, az), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.05, 0.05, oak(rng), TURNED, rng.uniform(0, 8), 3, 0.01, 0.005)
    for i in range(12):
        a, b = math.tau * i / 12, math.tau * (i + 1) / 12
        for h in (0.55, 1.0):
            made.beam((radius * math.cos(a), y + h, radius * math.sin(a)), (radius * math.cos(b), y + h, radius * math.sin(b)), (0.0, 1.0, 0.0), (math.cos((a + b) / 2), 0.0, math.sin((a + b) / 2)), 0.035, 0.035, oak(rng), TURNED, rng.uniform(0, 8), 2, 0.01, 0.004)
    for k in range(1, 12):
        made.beam((0.45, k * 0.58, 0.5), (0.45, k * 0.58, -0.5), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.04, 0.04, oak(rng), TURNED, rng.uniform(0, 8), 2, 0.01, 0.004)
    return made


PARTS = {
    "wall-a": (living_wall, None), "wall-b": (living_wall, None), "wall-c": (living_wall, None),
    "gate-leaf": (leaf_blade, None), "elm-tower": (elm_tower, None),
    "gate-post": (gate_post, TIMBER), "guard-house": (guard_house, TIMBER), "guard-platform": (platform, TIMBER), "guard-roof": (guard_roof, THATCH),
}


def main():
    parser = argparse.ArgumentParser(description="Models the parts of Ingrove, the Beorning village's living wall, gate and guardroom under its elm (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, finish or "leaves", rows, order, (sheet.PICTURE, sheet.NORMAL) if finish is None else ()))
        print("vale_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
