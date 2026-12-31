"""The ruined temple by the Last Bridge as one GLB with its own stone sheet: a domed hall, a bell-tower, a fallen back.

    python3 tools/house_lab/stone_sheet.py --out SHEET
    "$BLENDER" -b --factory-startup -P tools/blender/ruined_temple.py -- --sheet SHEET --out FILE.glb

    --sheet DIR   colour.jpg and normal.jpg of tools/house_lab/stone_sheet.py
    --out FILE    the GLB to write (never over an existing file); prints its triangles, bounds and bytes

Written in metres with x east, y up, z south, and stored in the bounds and axes (SCALE, LOW, HIGH) of the model it stands for.
"""
import argparse
import json
import math
import struct
import sys
from itertools import pairwise
from pathlib import Path

from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT), str(ROOT / "tools" / "blender")]
import fort_outsides as forts
from fort_outsides import GREY, HEXA, Drum, Flat, Fort, Hole, times

from tools.house_lab.stone_sheet import CELL, SIDE, cell_of

SCALE = 14.6155
LOW, HIGH = (-0.47876, 0.0, -0.44165), (0.478271, 0.591796, 0.439697)
LEAF = (0.08, 0.0, 0.2847659)
LEAF_BOX = ((0.0, 0.00125, -0.008), (0.06, 0.11, 0.0))
WEST, EAST, NORTH, SOUTH = -4.28, 4.42, -2.5, 6.1
MIDDLE, EAVE, DRUM_TOP = (0.07, 1.8), 3.95, 5.0
TOWER = (-6.2, -3.4, -3.2, -0.4)
DARK, IRON, BRONZE = (0.04, 0.04, 0.04), (0.2, 0.2, 0.215), (0.3, 0.46, 0.37)
INNER, EARTH, WORN = (0.3, 0.29, 0.27), (0.42, 0.4, 0.34), (0.72, 0.7, 0.64)
OLD = tuple(tuple(v + (m - v) * 0.4 for v, m in zip(tone, (0.84, 0.81, 0.74), strict=True)) for tone in GREY)
forts.MOSS = MOSS = (0.5, 0.53, 0.36)


class Temple(Fort):
    def __init__(self, name):
        super().__init__(name, 5)
        self.out, self.faced = [], False

    def solid(self, points, faces, surface="body", level=1.0, tones=(1.0, 1.0, 1.0)):
        points = [Vector((p[0], max(p[1], 0.0), p[2])) for p in points]
        if not isinstance(tones[0], (tuple, list)):
            tones = [tones] * len(points)
        middle = sum(points, Vector()) / len(points)
        for index, face in enumerate(faces):
            if self.faced and index == 0 and len(face) > 3:
                continue
            tone = tuple(sum(tones[i][k] for i in face) / len(face) for k in range(3))
            self.face([points[i] for i in face], tone, away=middle)

    def face(self, points, tone, away=None, toward=None):
        normal = Vector()
        for i in range(1, len(points) - 1):
            normal += (points[i] - points[0]).cross(points[i + 1] - points[0])
        if normal.length < 1e-5 or max(p.y for p in points) < 0.005:
            return
        look = sum(points, Vector()) / len(points) - away if away is not None else toward
        if normal.dot(look) < 0:
            points, normal = [points[0], *points[:0:-1]], -normal
        self.out.append((points, normal.normalized(), tone))


def panel(part, frame, s, y, d, tone, side):
    toward = frame.at(s[0], y[0], 1.0) - frame.at(s[0], y[0], 0.0)
    part.face([frame.at(a, b, d) for a, b in ((s[0], y[0]), (s[1], y[0]), (s[1], y[1]), (s[0], y[1]))], tone, toward=toward * side)


def split(low, high, step=1.15):
    count = max(1, math.ceil((high - low) / step - 0.01))
    return [(low + (high - low) * i / count, low + (high - low) * (i + 1) / count) for i in range(count)]


def core(part, frame, thick, low, high, holes, front, back, sunk=0.0):
    marks = sorted({0.0, frame.long, *(m for h in holes for m in (h.middle - h.half, h.middle + h.half))})
    for a, b in pairwise(marks):
        cuts = [h for h in holes if h.middle - h.half < (a + b) / 2 < h.middle + h.half]
        y, rows = low, []
        for hole in cuts:
            rows, y = [*rows, (y, hole.low)], hole.high
        for p, q in split(a, b):
            for y0, y1 in ((u, v) for row in (*rows, (y, high)) if row[1] - row[0] > 0.02 for u, v in split(*row)):
                panel(part, frame, (p, q), (y0, y1), -sunk, front, 1)
                panel(part, frame, (p, q), (y0, y1), -thick, back, -1)
    for hole in holes:
        for hand in (-1, 1):
            s = hole.middle + hand * hole.half
            toward = (frame.at(1.0, 0.0, 0.0) - frame.at(0.0, 0.0, 0.0)) * -hand
            for y0, y1 in split(hole.low, hole.spring, 0.55):
                part.face([frame.at(s, u, d) for u, d in ((y0, 0.0), (y1, 0.0), (y1, -thick), (y0, -thick))], times(WORN, part.rng.uniform(0.55, 0.85)), toward=toward)


def skin(part, frame, top, holes=(), y0=0.0, rise=0.54, run=1.2, bare=0.0, **more):
    part.faced = True
    forts.courses(part, frame, top, rise, run, y0=y0, holes=holes, proud=0.035, joint=0.026, foot=0.6, palette=OLD, deep=0.03, bare=bare, **more)
    part.faced = False


class Leaning(Flat):
    def lean(self, s, y):
        belly = math.exp(-((s - 4.55) / 1.15) ** 2 - ((y - 2.1) / 1.15) ** 2) * 0.46
        return (belly + 0.17 * (max(0.0, y - 1.7) / 2.2) ** 1.5) * min(1.0, max(0.0, self.long - s) / 0.9) * min(1.0, y / 0.5)

    def at(self, s, y, d):
        return super().at(s, y, d + self.lean(s, y))


def failing(part, frame, top, holes, cracks):
    rng, y = part.rng, 0.0
    part.faced = True
    while y < EAVE - 0.35:
        high = min(0.5 * rng.uniform(0.82, 1.18), EAVE - 0.3 - y)
        marks, at = [0.0], rng.uniform(0.4, 1.0)
        while at < frame.long - 0.35:
            marks.append(at)
            at += rng.uniform(0.6, 1.3)
        spans = list(pairwise([*marks, frame.long]))
        for hole in (*holes, *(Hole(crack(y + high / 2), wide * (0.4 + y / EAVE), low, up) for crack, wide, low, up in cracks)):
            spans = forts.clear(spans, hole, y, y + high)
        for p, q in spans:
            here, belly = top((p + q) / 2), frame.lean((p + q) / 2, y + high / 2)
            if y + high * 0.4 > here or q - p < 0.1 or (y > 0.5 and p > 2.6 and rng.random() < 0.05 + belly * 0.3):
                continue
            slips = rng.random() < 0.1 + belly * 0.9 and p > 2.6
            out, drop, tilt = (rng.uniform(0.09, 0.2), rng.uniform(0.02, 0.07), rng.uniform(-0.07, 0.07)) if slips else (0.035 * rng.uniform(0.4, 1.8), 0.0, rng.uniform(-0.012, 0.012))
            tint = forts.stained(part, rng.choice(OLD), rng.uniform(0.56, 0.94), y, 0.6)
            forts.slab(part, frame, (p + 0.004, q - 0.004), (max(0.0, y + 0.004 - drop), y + high - 0.012 - drop), (-0.35, out), tones=(times(tint, 0.34), tint), inset=0.03, jitter=0.014, tops=(tilt, -tilt))
        y += high
    part.faced = False


def west_wall(part, iron):
    rng = part.rng
    frame = Leaning((WEST, TOWER[3]), (WEST, SOUTH), (-1, 0))
    core(part, frame, 0.8, 0.0, EAVE - 0.1, [iron], (0.2, 0.19, 0.17), INNER, sunk=0.32)
    top = forts.ragged(part, EAVE + 0.2, [(2.7, 6.2, 2.55), (0.3, 1.5, 3.2)], 0.5, frame.long, 0.25)
    cut = Hole(iron.middle, iron.half * 2 + 0.36, 0.0, iron.high + 0.24)
    cracks = ((lambda y: 2.75 + 0.42 * y + 0.16 * math.sin(y * 7.0), 0.15, 1.5, 4.0), (lambda y: 5.95 - 0.36 * y + 0.14 * math.sin(y * 8.0), 0.2, 0.2, 3.4))
    failing(part, frame, top, [cut], cracks)
    part.faced = True
    forts.band(part, frame, EAVE - 0.3, 0.16, 0.12, 0.8, top=top)
    forts.band(part, frame, EAVE - 0.14, 0.24, 0.24, 0.9, top=top)
    part.faced = False
    part.faced = True
    for y in (2.4, 2.8, 3.2):
        for s0, s1 in split(2.75, 6.2, 0.6):
            if y + 0.36 > min(top(s0), top(s1)) - 0.25 and rng.random() < 0.8:
                lift = rng.uniform(-0.09, 0.09)
                forts.slab(part, frame, (s0 + rng.uniform(0.0, 0.12), s1 - rng.uniform(0.0, 0.12)), (y + lift, y + lift + rng.uniform(0.24, 0.36)), (-0.34, rng.uniform(-0.28, -0.16)), tones=(times(EARTH, 0.4), times(rng.choice(OLD), rng.uniform(0.4, 0.6))), inset=0.04, jitter=0.04)
    part.faced = False
    for s0, s1 in split(0.2, 6.3, 0.8):
        forts.slab(part, frame, (s0, s1), (EAVE - 0.24, EAVE - rng.uniform(0.08, 0.14)), (-0.85, -0.3), tones=(EARTH, times(rng.choice(OLD), 0.62)))
    for i in range(7):
        s = 3.1 + 0.42 * i + rng.uniform(-0.1, 0.1)
        part.boulder(tuple(frame.at(s, max(2.7, top(s) - 0.05), -0.02)), rng.uniform(0.28, 0.45), forts.FINE, times(rng.choice(OLD), 0.8))
    forts.surround(part, frame, iron, 0.24, (-0.2, 0.1), rise=0.4)
    part.box((WEST - 0.46, 0.0, 4.4), (WEST + 0.05, 0.85, 5.0), tint=(0.66, 0.64, 0.58), rough=0.07)
    forts.rubble(part, (WEST - 0.75, 4.35), 1.25, 0.6, 24, (0.25, 0.62))
    for x, z, turn, long, lean in ((-5.55, 3.3, 0.4, 0.95, 0.2), (-5.0, 5.55, 1.3, 1.05, 0.25), (-5.85, 4.6, 2.3, 0.8, 0.3), (-4.75, 2.85, 1.45, 0.7, 0.12)):
        forts.fallen_block(part, x, z, turn, long, 0.44, 0.5, y=0.02, lean=lean, tint=rng.choice(OLD))


def arch(part, frame, hole, wide, d, count, thick):
    curve = hole.arch(count)
    for half, edge in ((curve[:count // 2 + 1], hole.middle - hole.half), (curve[count // 2:], hole.middle + hole.half)):
        forts.prism(part, frame, [(edge, hole.high), *half], (-thick, 0.0), tones=times(WORN, 0.75))
    forts.surround(part, frame, hole, wide, d, count, rise=0.42)


def hall(part):
    south = Flat((WEST, SOUTH), (EAST, SOUTH), (0, 1))
    east = Flat((EAST, SOUTH), (EAST, NORTH), (1, 0))
    north = Flat((EAST, NORTH), (WEST, NORTH), (0, -1))
    door = Hole(MIDDLE[0] - WEST, 2.5, 0.0, 3.2, 1.95)
    iron = Hole(1.6075 - TOWER[3], 0.877, 0.0, 1.608)
    for frame, holes, bare in ((south, [door], 0.0), (east, [], 0.02), (north, [], 0.08)):
        core(part, frame, 0.8, 0.0, EAVE, holes, (0.5, 0.48, 0.43), INNER)
        cut = [Hole(h.middle, h.half * 2 + 0.5, 0.0, h.high, h.spring) for h in holes]
        skin(part, frame, EAVE - 0.3, cut, run=1.2 if holes else 1.45, bare=bare)
        part.faced = True
        forts.band(part, frame, EAVE - 0.3, 0.16, 0.12, 0.9)
        forts.band(part, frame, EAVE - 0.14, 0.24, 0.24, 1.1)
        part.faced = False
    arch(part, south, door, 0.42, (-0.12, 0.13), 11, 0.8)
    west_wall(part, iron)
    for at, ways in (((WEST, SOUTH), ((-1, 0), (0, 1))), ((EAST, SOUTH), ((1, 0), (0, 1))), ((EAST, NORTH), ((1, 0), (0, -1)))):
        forts.corner(part, at, ways, EAVE - 0.3, 0.46, 0.95, 0.55, proud=0.09)
    for x in (-3.05, 3.2):
        part.box((x - 0.35, 0.0, SOUTH - 0.05), (x + 0.35, 2.5, SOUTH + 0.42), tint=(0.8, 0.77, 0.69), rough=0.02)
        part.box((x - 0.35, 2.5, SOUTH - 0.05), (x + 0.35, 2.95, SOUTH + 0.22), tint=(0.86, 0.84, 0.8), rough=0.03)
    for z in (0.2, 3.6):
        part.box((EAST - 0.05, 0.0, z - 0.4), (EAST + 0.55, 2.2, z + 0.4), tint=(0.72, 0.7, 0.64), rough=0.04)
        part.box((EAST - 0.05, 2.2, z - 0.4), (EAST + 0.28, 2.9, z + 0.4), tint=(0.8, 0.77, 0.69), rough=0.05)
    part.box((WEST + 0.1, EAVE - 0.35, NORTH + 0.1), (EAST - 0.1, EAVE - 0.2, SOUTH - 0.1), tint=(0.16, 0.155, 0.145))
    deck(part)
    part.box((WEST + 0.7, 0.0, NORTH + 0.7), (EAST - 0.7, 0.035, SOUTH - 0.02), tint=(0.16, 0.155, 0.145))
    for z0, z1 in split(NORTH + 0.8, SOUTH):
        for x0, x1 in split(WEST + 0.8, EAST - 0.8):
            tone = 0.3 + 0.35 * max(0.0, (z1 - 2.0) / 4.0) * part.rng.uniform(0.8, 1.1)
            part.box((x0 + 0.015, 0.0, z0 + 0.015), (x1 - 0.015, 0.05, z1 - 0.015), tint=times((0.9, 0.88, 0.84), tone))
    for x, z, high in ((-1.95, 3.5, 1.35), (2.1, 3.3, 0.8)):
        column(part, x, z, 0.42, high)
    for x, z, turn, long in ((0.35, 2.7, 0.3, 1.9), (-1.75, 2.45, -0.35, 1.5), (1.75, 4.3, 1.1, 0.8), (-1.65, 4.35, 2.0, 0.7)):
        lying(part, x, z, turn, long, 0.4, 1.0)
    dusty = [times(t, 0.88) for t in OLD]
    forts.mound(part, (MIDDLE[0], -0.6), 3.3, 1.5, 8, tint=times(EARTH, 1.1), flat=0.75)
    forts.mound(part, (MIDDLE[0], -0.8), 2.5, 2.75, 8, tint=times(EARTH, 1.1), flat=0.6)
    forts.rubble(part, (MIDDLE[0], -0.2), 3.1, 3.1, 36, (0.5, 1.0), tints=dusty)
    forts.rubble(part, (2.3, 2.5), 0.9, 0.5, 8, (0.25, 0.5), tints=dusty)
    forts.rubble(part, (-0.5, 2.2), 1.2, 0.3, 9, (0.25, 0.5), tints=dusty)


def deck(part):
    cells = [(x, z) for x in split(WEST - 0.1, EAST + 0.1, 1.1) for z in split(NORTH - 0.1, SOUTH + 0.1, 1.1)]
    for (x0, x1), (z0, z1) in cells:
        reach = max(math.hypot(x - MIDDLE[0], z - MIDDLE[1]) for x in (x0, x1) for z in (z0, z1))
        if x0 < WEST and 2.6 < (z0 + z1) / 2 < 5.4:
            x0 = WEST + part.rng.uniform(0.2, 0.36)
        if reach > 3.7:
            tint = forts.mixed(part.rng.choice(GREY), MOSS, part.rng.uniform(0.0, 0.5))
            part.box((x0 + 0.01, EAVE - 0.1, z0 + 0.01), (x1 - 0.01, EAVE + 0.1, z1 - 0.01), tint=times(tint, 0.8), rough=0.012)


def dome(part, middle, foot, reach, rise, rings, run, ribs, lost, lost_side=(0.0, 0.0), tone=1.0):
    rng = part.rng
    steps = [math.radians(84) * i / rings for i in range(rings + 1)]

    def at(turn, up, out):
        level = math.cos(up) * reach + out * math.cos(up)
        return Vector((middle[0] + math.sin(turn) * level, foot + math.sin(up) * rise + out * math.sin(up), middle[1] - math.cos(turn) * level))

    for i, (a, b) in enumerate(pairwise(steps)):
        count = max(6, round(math.tau * reach * math.cos((a + b) / 2) / run))
        shift = rng.uniform(0.0, 1.0)
        for k in range(count):
            p, q = (math.tau * (k + shift + e) / count for e in (0.0, 1.0))
            deep = [at(p, a, -0.06), at(q, a, -0.06), at(q, b, -0.06), at(p, b, -0.06)]
            part.face(deep, times((0.4, 0.38, 0.33), tone), away=Vector((middle[0], foot - 0.5, middle[1])))
            worn = 0.55 if lost_side[0] < (p + q) / 2 % math.tau < lost_side[1] and i < rings - 1 else 0.0
            if i and rng.random() < max(lost, worn):
                continue
            tint = forts.stained(part, rng.choice(OLD), rng.uniform(0.7, 1.0) * tone, 9.0, 0.4)
            cut = 0.018 / max(0.4, reach * math.cos(b))
            proud = 0.05 * rng.uniform(0.5, 1.4)
            part.faced = True
            part.solid([*(at(t, u, -0.08) for t, u in ((p, a), (q, a), (q, b), (p, b))),
                        *(at(t, u, proud) for t, u in ((p + cut, a + 0.006), (q - cut, a + 0.006), (q - cut, b - 0.006), (p + cut, b - 0.006)))], HEXA, tones=[times(tint, 0.3)] * 4 + [tint] * 4)
            part.faced = False
    for k in range(ribs):
        turn = math.tau * (k + 0.5) / ribs
        for a, b in pairwise(steps[:-1]):
            tint = times(rng.choice(GREY), rng.uniform(0.82, 1.0) * tone)
            wide = [0.17 / (reach * math.cos(u)) for u in (a, b)]
            part.faced = True
            part.solid([at(turn + h * wide[j], (a, b)[j], out) for out in (-0.02, 0.19) for h, j in ((-1, 0), (1, 0), (1, 1), (-1, 1))], HEXA, tones=[times(tint, 0.5)] * 4 + [tint] * 4)
            part.faced = False
    ring = [(math.cos(math.tau * k / 10) * 0.15 * reach, math.sin(math.tau * k / 10) * 0.15 * reach) for k in range(10)]
    low, high = foot + rise * 0.97, foot + rise * 1.0 + 0.16
    part.solid([Vector((middle[0] + x, y, middle[1] + z)) for y in (low, high) for x, z in ring], [tuple(range(10, 20)), *((k, (k + 1) % 10, (k + 1) % 10 + 10, k + 10) for k in range(10))], tones=times((0.9, 0.88, 0.84), tone))


def drum(part):
    frame = Drum(MIDDLE, 3.9)
    windows = [Hole(frame.long * (k + 0.5) / 8, 0.42, EAVE + 0.28, EAVE + 0.8, EAVE + 0.6) for k in range(8)]
    for s0, s1 in split(0.0, frame.long):
        panel(part, frame, (s0, s1), (EAVE, DRUM_TOP), 0.0, DARK, 1)
    skin(part, frame, DRUM_TOP - 0.18, windows, y0=EAVE + 0.02, rise=0.29, run=0.8)
    part.faced = True
    forts.band(part, frame, DRUM_TOP - 0.18, 0.2, 0.17, 0.8, deep=0.3)
    part.faced = False
    dome(part, MIDDLE, DRUM_TOP, 3.78, 2.75, 7, 1.05, 8, 0.0)


def column(part, x, z, reach, high, tone=1.0):
    rng, sides, y = part.rng, 9, 0.0
    part.box((x - reach * 1.35, 0.0, z - reach * 1.35), (x + reach * 1.35, 0.2, z + reach * 1.35), tint=times((0.8, 0.78, 0.7), tone))
    y = 0.2
    while y < high - 0.05:
        top = min(high, y + rng.uniform(0.6, 0.85))
        last, turn = top >= high - 0.05, rng.uniform(0, 1)
        lean = rng.uniform(0.12, 0.3) if last else 0.0
        rim = [(math.cos(turn + math.tau * k / sides) * reach, math.sin(turn + math.tau * k / sides) * reach) for k in range(sides)]
        points = [Vector((x + a, y, z + b)) for a, b in rim] + [Vector((x + a, top - lean * (1 + a / reach) / 2, z + b)) for a, b in rim]
        part.solid(points, [tuple(range(sides, 2 * sides)), *((k, (k + 1) % sides, (k + 1) % sides + sides, k + sides) for k in range(sides))], tones=times(rng.choice(GREY), 0.92 * tone))
        y = top


def lying(part, x, z, turn, long, reach, tone=0.9):
    rng, sides = part.rng, 9
    way, side = Vector((math.cos(turn), 0, math.sin(turn))), Vector((-math.sin(turn), 0, math.cos(turn)))
    at = 0.0
    while at < long:
        end = min(long, at + rng.uniform(0.6, 0.9))
        shift = side * rng.uniform(-0.08, 0.08)
        points = [Vector((x, reach * 0.85, z)) + shift + way * a + side * math.cos(math.tau * k / sides) * reach + Vector((0, math.sin(math.tau * k / sides) * reach, 0)) for a in (at + 0.02, end - 0.02) for k in range(sides)]
        part.solid(points, [tuple(range(sides)), tuple(range(sides, 2 * sides)), *((k, (k + 1) % sides, (k + 1) % sides + sides, k + sides) for k in range(sides))], tones=times(rng.choice(GREY), tone))
        at = end


def tower(part):
    x0, z0, x1, z1 = TOWER
    floor, top = 5.35, 7.75
    faces = {"west": Flat((x0, z0), (x0, z1), (-1, 0)), "south": Flat((x0, z1), (x1, z1), (0, 1)), "east": Flat((x1, z1), (x1, z0), (1, 0)), "north": Flat((x1, z0), (x0, z0), (0, -1))}
    for name, frame in faces.items():
        bell = Hole(frame.long / 2, 1.3, floor + 0.35, 7.2, 6.55)
        dark = {"west": ((1.5, 1.7), (1.5, 3.7)), "south": ((0.75, 2.9),), "north": ((1.5, 3.5),)}.get(name, ())
        foot = EAVE - 0.4 if name == "east" else 0.0
        core(part, frame, 0.42, foot, top, [bell], (0.5, 0.48, 0.43), (0.4, 0.39, 0.36))
        around = [bell_cut(bell), *(Hole(s, 0.98, y - 0.22, y + 1.12) for s, y in dark)]
        skin(part, frame, floor - 0.16, around, y0=foot, bare=0.02)
        skin(part, frame, top - 0.12, around, y0=floor + 0.06, rise=0.4, run=0.9)
        part.faced = True
        forts.band(part, frame, floor - 0.16, 0.22, 0.15, 0.8)
        forts.band(part, frame, top - 0.12, 0.26, 0.2, 0.8, deep=0.3)
        part.faced = False
        arch(part, frame, bell, 0.24, (-0.08, 0.1), 7, 0.42)
        for s, y in dark:
            window(part, frame, s, y)
    for at, ways, foot in (((x0, z0), ((-1, 0), (0, -1)), 0.0), ((x0, z1), ((-1, 0), (0, 1)), 0.0), ((x1, z1), ((1, 0), (0, 1)), EAVE), ((x1, z0), ((1, 0), (0, -1)), 0.0)):
        forts.corner(part, at, ways, floor - 0.16, 0.46, 0.72, 0.42, proud=0.085, y0=foot)
        forts.corner(part, at, ways, top - 0.12, 0.42, 0.5, 0.34, proud=0.08, y0=floor + 0.06)
    part.box((x0 + 0.1, floor - 0.1, z0 + 0.1), (x1 - 0.1, floor + 0.12, z1 - 0.1), tint=(0.5, 0.47, 0.4))
    part.box((x0 - 0.1, top - 0.02, z0 - 0.1), (x1 + 0.1, top + 0.13, z1 + 0.1), tint=(0.7, 0.67, 0.6), rough=0.02)
    for a, b in split(z0 - 0.1, z1 + 0.1):
        part.box((-HIGH[2] * SCALE, 0.0, a + 0.015), (x0 + 0.05, 0.42, b - 0.015), tint=part.rng.choice(OLD))
    middle = ((x0 + x1) / 2, (z0 + z1) / 2)
    dome(part, middle, top + 0.12, 1.2, 0.66, 3, 0.7, 0, 0.16, (2.6, 4.4))
    part.box((x0 + 0.3, 7.22, middle[1] - 0.09), (x1 - 0.3, 7.4, middle[1] + 0.09), tint=(0.34, 0.27, 0.2))
    sides, rows = 10, ((0.44, 6.3), (0.36, 6.42), (0.27, 6.8), (0.2, 7.05), (0.06, 7.24))
    for (r0, y0), (r1, y1) in pairwise(rows):
        for k in range(sides):
            a, b = math.tau * k / sides, math.tau * (k + 1) / sides
            part.face([Vector((middle[0] + math.cos(t) * r, y, middle[1] + math.sin(t) * r)) for t, r, y in ((a, r0, y0), (b, r0, y0), (b, r1, y1), (a, r1, y1))], BRONZE, away=Vector((middle[0], 6.6, middle[1])))


def bell_cut(bell):
    return Hole(bell.middle, bell.half * 2 + 0.26, bell.low, bell.high, bell.spring)


def window(part, frame, s, y):
    forts.slab(part, frame, (s - 0.27, s + 0.27), (y, y + 0.9), (-0.05, 0.006), tones=(DARK, DARK))
    for a, b, low, up, out in ((-0.47, -0.25, 0.0, 0.9, 0.09), (0.25, 0.47, 0.0, 0.9, 0.09), (-0.55, 0.55, -0.2, 0.0, 0.15), (-0.55, 0.55, 0.9, 1.12, 0.12)):
        tint = times(part.rng.choice(GREY), part.rng.uniform(0.84, 1.0))
        forts.slab(part, frame, (s + a, s + b), (y + low, y + up), (-0.05, out), tones=(times(tint, 0.5), tint), inset=0.014)


def fallen(part):
    rng = part.rng
    back = Flat((3.9, -6.35), (-3.0, -6.35), (0, -1))
    side = Flat((EAST - 0.1, NORTH), (EAST - 0.1, -6.35), (1, 0))
    shut = Flat((-3.0, -6.35), (-3.0, TOWER[1]), (-1, 0))
    for frame, high, gaps in ((back, 1.7, [(1.6, 5.2, 0.35)]), (side, 2.9, [(1.3, 5.6, 0.5)]), (shut, 2.3, [(0.0, 2.2, 0.7)])):
        top = forts.ragged(part, high, gaps, 0.45, frame.long, 0.4)
        forts.mass(part, frame, 0.55, top, 0.75, tint=(0.5, 0.48, 0.43), inner=(0.6, 0.58, 0.52))
        skin(part, frame, top, run=0.9)
    forts.mound(part, (0.6, -4.1), 2.9, 1.0, 10, tint=EARTH, flat=0.4)
    forts.rubble(part, (0.6, -4.0), 3.2, 1.35, 64, (0.35, 0.95))
    forts.rubble(part, (1.6, -6.4), 1.5, 0.4, 16, (0.3, 0.6))
    forts.rubble(part, (5.3, -3.6), 1.4, 0.6, 18, (0.3, 0.7))
    forts.rubble(part, (-5.2, 0.15), 0.6, 0.25, 8, (0.2, 0.42))
    forts.rubble(part, (3.6, SOUTH + 0.35), 0.8, 0.25, 9, (0.2, 0.42))
    for x, z, turn, long in ((2.6, -4.9, 0.5, 1.5), (-1.2, -5.1, 2.2, 1.3), (5.5, -2.2, 1.2, 1.1), (5.7, 5.4, 0.3, 0.9)):
        forts.fallen_block(part, x, z, turn, long, 0.5, 0.6, y=rng.uniform(0.0, 0.3), tint=rng.choice(GREY))
    column(part, 5.75, 4.3, 0.36, 1.5)
    column(part, 5.75, 1.6, 0.36, 0.7)
    lying(part, 5.7, -1.4, 1.45, 2.3, 0.33)
    column(part, -1.75, SOUTH + 0.42, 0.3, 1.9)
    column(part, 1.95, SOUTH + 0.42, 0.3, 0.95)
    for frame, s, y, wide, high, count in ((Flat((WEST, SOUTH), (EAST, SOUTH), (0, 1)), 7.9, 0.1, 0.9, 3.4, 46), (Flat((EAST, SOUTH), (EAST, NORTH), (1, 0)), 1.2, 0.1, 1.2, 3.0, 40), (Flat((TOWER[0], TOWER[1]), (TOWER[0], TOWER[3]), (-1, 0)), 0.5, 0.1, 0.6, 3.6, 34)):
        forts.ivy(part, frame, s, y, wide, high, count, 0.13)


def leaf(part):
    (x0, y0, z0), (x1, y1, z1) = (tuple(v * SCALE for v in corner) for corner in LEAF_BOX)
    deep, wide = z0 + (z1 - z0) * 0.55, (x1 - x0) / 4
    for i in range(4):
        part.box((x0 + wide * i + 0.004, y0, z0), (x0 + wide * (i + 1) - 0.004, y1, deep), tint=IRON)
    for y in (0.18, 0.76, 1.32):
        part.box((x0, y, deep - 0.01), (x1, y + 0.13, z1 - 0.015), tint=(0.28, 0.27, 0.25))
        for i in range(4):
            part.box((x0 + wide * (i + 0.5) - 0.025, y + 0.04, z1 - 0.02), (x0 + wide * (i + 0.5) + 0.025, y + 0.09, z1), tint=(0.4, 0.39, 0.36))


def painted(part, turned):
    spots, normals, uvs, order = [], [], [], []
    rng = part.rng
    for points, normal, tone in part.out:
        up = Vector((0, 1, 0)) if abs(normal.y) < 0.8 else max((q - p for p, q in pairwise(points)), key=lambda e: e.length).normalized()
        across = up.cross(normal).normalized()
        high = normal.cross(across)
        flat = [(p.dot(across), -p.dot(high)) for p in points]
        low = [min(f[k] for f in flat) for k in (0, 1)]
        size = [max(f[k] for f in flat) - low[k] for k in (0, 1)]
        room = CELL * 0.95
        fit = min(1.0, room / max(*size, 0.01))
        slide = [CELL * 0.025 + rng.uniform(0.0, max(0.0, room - s * fit)) for s in size]
        cell = cell_of(tone)
        corner, start = (cell % SIDE, cell // SIDE), len(spots)
        for point, f in zip(points, flat, strict=True):
            spots.append(turned(point))
            normals.append((normal.z, normal.y, -normal.x) if turned is stored else tuple(normal))
            uvs.append(tuple((corner[k] + ((f[k] - low[k]) * fit + slide[k]) / CELL) / SIDE for k in (0, 1)))
        order += [start + i for k in range(1, len(points) - 1) for i in (0, k, k + 1)]
    return spots, normals, uvs, order


def stored(point):
    return tuple(min(HIGH[k], max(LOW[k], v / SCALE)) for k, v in enumerate((point.z, point.y, -point.x)))


def as_leaf(point):
    return tuple(min(LEAF_BOX[1][k], max(LEAF_BOX[0][k], v / SCALE)) for k, v in enumerate(point))


def glb(parts, sheet):
    data, views, accessors, meshes, nodes = bytearray(), [], [], [], []

    def view(raw, **more):
        data.extend(b"\0" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), **more})
        data.extend(raw)
        return len(views) - 1

    def accessor(rows, width):
        kind = {1: "SCALAR", 2: "VEC2", 3: "VEC3"}[width]
        if width == 1:
            code, wide = ("H", 5123) if max(rows) < 65535 else ("I", 5125)
            raw, more = struct.pack("<%d%s" % (len(rows), code), *rows), {"target": 34963}
        else:
            wide, raw, more = 5126, struct.pack("<%df" % (len(rows) * width), *(v for row in rows for v in row)), {"target": 34962}
        entry = {"bufferView": view(raw, **more), "componentType": wide, "count": len(rows), "type": kind}
        if width == 3:
            single = list(struct.iter_unpack("<3f", raw))
            entry |= {"min": [min(r[k] for r in single) for k in range(3)], "max": [max(r[k] for r in single) for k in range(3)]}
        accessors.append(entry)
        return len(accessors) - 1

    for name, place, (spots, normals, uvs, order) in parts:
        meshes.append({"name": name, "primitives": [{"attributes": {"POSITION": accessor(spots, 3), "NORMAL": accessor(normals, 3), "TEXCOORD_0": accessor(uvs, 2)}, "indices": accessor(order, 1), "material": 0}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1} | ({"translation": place} if place else {}))
    images = [{"name": "Image_%d" % number, "mimeType": "image/jpeg", "bufferView": view((sheet / file).read_bytes())} for number, file in ((0, "colour.jpg"), (2, "normal.jpg"))]
    head = {"asset": {"version": "2.0", "generator": "tools/blender/ruined_temple.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors,
            "materials": [{"name": "Material_0", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.92}, "normalTexture": {"index": 1}}],
            "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987}], "images": images,
            "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    data.extend(b"\0" * (-len(data) % 4))
    return struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sheet", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if args.out.exists():
        sys.exit("ruined_temple: %s exists" % args.out)
    whole, shut = Temple("ruined-temple"), Temple("iron-door")
    for build in (hall, drum, tower, fallen):
        before = len(whole.out)
        build(whole)
        print("ruined_temple: %s %d faces" % (build.__name__, len(whole.out) - before))
    leaf(shut)
    body = painted(whole, stored)
    raw = glb([("castle", None, body), ("leaf_iron_door", list(LEAF), painted(shut, as_leaf))], args.sheet)
    args.out.write_bytes(raw)
    bounds = [[pick(p[k] for p in body[0]) for k in range(3)] for pick in (min, max)]
    print("ruined_temple: %d triangles, bounds %s, %d bytes" % (len(body[3]) // 3, bounds, len(raw)))


if __name__ == "__main__":
    main()
