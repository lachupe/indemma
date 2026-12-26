from __future__ import annotations

import argparse
import json
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import bree_stone_parts as bree
from tools.house_lab.beorn_paint import painted_levels
from tools.house_lab.log_parts import Shape, unit
from tools.house_lab.town_finish_parts import RED, WOOL

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets" / "house_parts" / "town_finish"
CELL = 16.0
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


PARTS = {"memoir-marble-curve": marble_curve, "marquee-canvas-corner": canvas_corner, "mayor-red-pattern": red_pattern, "marquee-hammock-stand": hammock_stand,
         "tharbad-coach-shed": coach_shed}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the single pieces that finish one room in Bree, Fornost or Tharbad (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, make in PARTS.items():
        made = make(name).shape
        data, = painted_levels([made])
        (out / f"{name}.glb").write_bytes(data)
        rows = np.array(made.rows)[:, :3]
        print(f"town_room_parts: {name} {len(made.faces)} triangles {json.dumps([np.round(rows.min(0), 3).tolist(), np.round(rows.max(0), 3).tolist()])} {len(data)} bytes")


if __name__ == "__main__":
    main()
