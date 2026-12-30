import argparse
import json
import math
import os
import random
import sys
from itertools import pairwise
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.house_lab import watchtowers

SOURCE = ROOT / "data" / "house_kit" / "forts.json"
FINE, MIDDLE, CORE = 0.0, 0.7, 1.0
HEXA = ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))
GREY = ((1.0, 0.98, 0.93), (0.84, 0.83, 0.8), (0.94, 0.88, 0.78), (0.72, 0.71, 0.69), (0.88, 0.89, 0.86), (0.8, 0.75, 0.66))
LICHEN = (0.86, 0.82, 0.5)
MOSS = (0.42, 0.52, 0.24)
RUST = (0.72, 0.42, 0.24)
GRASS = ((0.5, 0.56, 0.3), (0.56, 0.58, 0.34), (0.38, 0.46, 0.24))
PLAIN = (1.0, 1.0, 1.0)
SUNK = 0.04
ASHEN = (0.76, 0.74, 0.69)
SCORCHED = ((0.5, 0.46, 0.43), (0.4, 0.37, 0.36), (0.58, 0.52, 0.45), (0.45, 0.43, 0.42))
BRONZE = (0.34, 0.62, 0.5)


def mixed(a, b, share):
    share = max(0.0, min(1.0, share))
    return tuple(x + (y - x) * share for x, y in zip(a, b, strict=True))


def times(a, tone):
    return tuple(min(1.0, v * tone) for v in a)


class Fort:
    def __init__(self, name, seed=1):
        self.name, self.rng, self.root = name, random.Random("%s|%d" % (name, seed)), 0.0
        self.verts, self.faces, self.slots, self.levels, self.uvs, self.tones, self.names = [], [], [], [], [], [], []

    def solid(self, points, faces, surface="body", level=MIDDLE, tones=PLAIN):
        points = [Vector(p) for p in points]
        if surface not in self.names:
            self.names.append(surface)
        slot, start = self.names.index(surface), len(self.verts)
        if not isinstance(tones[0], (tuple, list)):
            tones = [tones] * len(points)
        self.verts += points
        for face in faces:
            corners = [points[i] for i in face]
            normal = sum(((corners[i] - corners[0]).cross(corners[i + 1] - corners[0]) for i in range(1, len(corners) - 1)), Vector())
            flat = max(range(3), key=lambda axis: abs(normal[axis]))
            across = [axis for axis in range(3) if axis != flat]
            self.faces.append([start + i for i in face])
            self.slots.append(slot)
            self.levels.append(level)
            self.uvs.append([(p[across[0]], p[across[1]]) for p in corners])
            self.tones.append([tones[i] for i in face])

    def box(self, low, high, surface="body", level=MIDDLE, tint=PLAIN, tone=(0.8, 1.0), rough=0.0, turn=None):
        rng = self.rng
        a, b, c = low
        d, e, f = high
        points = [(a, b, c), (d, b, c), (d, b, f), (a, b, f), (a, e, c), (d, e, c), (d, e, f), (a, e, f)]
        points = [Vector([v + rng.uniform(-rough, rough) for v in p]) for p in points]
        if turn:
            middle, matrix = Vector([(p + q) / 2 for p, q in zip(low, high, strict=True)]), Euler(turn).to_matrix()
            points = [middle + matrix @ (p - middle) for p in points]
        self.solid(points, HEXA, surface, level, [times(tint, tone[0])] * 4 + [times(tint, tone[1])] * 4)

    def boulder(self, at, size, level=FINE, tint=None, surface="body", flat=1.0, tone=(0.5, 0.95)):
        rng = self.rng
        tint = tint or rng.choice(GREY)
        wide, high, deep = size * rng.uniform(0.8, 1.25), size * rng.uniform(0.5, 0.8) * flat, size * rng.uniform(0.6, 1.0)
        matrix = Euler((rng.uniform(-0.4, 0.4) * flat, rng.uniform(0, 6.28), rng.uniform(-0.4, 0.4) * flat)).to_matrix()
        points = []
        for y, share in ((-0.5, 1.0), (0.5, 0.78)):
            for x, z in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
                spot = Vector((x * wide * share * rng.uniform(0.78, 1.1), y * high * rng.uniform(0.8, 1.1), z * deep * share * rng.uniform(0.78, 1.1)))
                points.append(Vector(at) + matrix @ spot)
        self.solid(points, HEXA, surface, level, [times(tint, tone[0])] * 4 + [times(tint, tone[1] * rng.uniform(0.86, 1.0))] * 4)


class Flat:
    def __init__(self, start, end, out, batter=0.0):
        self.start, self.out = Vector((start[0], 0.0, start[1])), Vector((out[0], 0.0, out[1])).normalized()
        way = Vector((end[0], 0.0, end[1])) - self.start
        self.long, self.way, self.batter, self.closed = way.length, way.normalized(), batter, False

    def at(self, s, y, d):
        return self.start + self.way * s + self.out * (d - self.batter * y) + Vector((0.0, y, 0.0))


class Drum:
    def __init__(self, middle, reach, batter=0.0):
        self.middle, self.reach, self.batter = middle, reach, batter
        self.long, self.closed = math.tau * reach, True

    def at(self, s, y, d):
        turn, reach = s / self.reach, self.reach + d - self.batter * y
        return Vector((self.middle[0] + math.sin(turn) * reach, y, self.middle[1] - math.cos(turn) * reach))


def slab(part, frame, s, y, d, surface="body", level=MIDDLE, tones=(PLAIN, PLAIN), inset=0.0, jitter=0.0, tops=(0.0, 0.0)):
    rng = part.rng
    points = []
    for deep, cut in ((d[0], 0.0), (d[1], inset)):
        for x, z, lift in ((s[0] + cut, y[0] + cut, 0.0), (s[1] - cut, y[0] + cut, 0.0), (s[1] - cut, y[1] - cut, tops[1]), (s[0] + cut, y[1] - cut, tops[0])):
            shake = jitter if cut or not inset else 0.0
            points.append(frame.at(x + rng.uniform(-shake, shake), z + lift + rng.uniform(-shake, shake), deep + rng.uniform(-shake, shake)))
    part.solid(points, HEXA, surface, level, [tones[0]] * 4 + [tones[1]] * 4)


def prism(part, frame, outline, d, surface="body", level=CORE, tones=PLAIN):
    count = len(outline)
    points = [frame.at(s, y, deep) for deep in d for s, y in outline]
    faces = [tuple(range(count)), tuple(range(count, 2 * count))] + [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
    part.solid(points, faces, surface, level, tones)


class Hole:
    def __init__(self, middle, wide, low, high, spring=None):
        self.middle, self.half, self.low, self.high = middle, wide / 2, low, high
        self.spring = high if spring is None else spring

    def span(self, y):
        if not self.low <= y <= self.high:
            return None
        share = 0.0 if y <= self.spring else (y - self.spring) / (self.high - self.spring)
        half = self.half * math.sqrt(max(0.0, 1.0 - share * share))
        return self.middle - half, self.middle + half

    def arch(self, count, grow=0.0):
        return [(self.middle - (self.half + grow) * math.cos(math.pi * i / count), self.spring + (self.high - self.spring + grow) * math.sin(math.pi * i / count)) for i in range(count + 1)]


def clear(spans, hole, y0, y1):
    cuts = [c for c in (hole.span(y0 + 0.02), hole.span((y0 + y1) / 2), hole.span(y1 - 0.02)) if c]
    if not cuts:
        return spans
    a, b = min(c[0] for c in cuts), max(c[1] for c in cuts)
    kept = []
    for s0, s1 in spans:
        kept += [(p, q) for p, q in ((s0, min(s1, a)), (max(s0, b), s1)) if q - p > 0.02]
    return kept


def stained(part, tint, tone, y, foot, wet=1.0, streak=0.0):
    rng = part.rng
    tint = times(tint, tone)
    if y < foot * 2.2:
        tint = mixed(tint, times(MOSS, tone), wet * (0.62 - 0.3 * y / foot) * rng.uniform(0.2, 1.0))
    elif rng.random() < 0.05:
        tint = mixed(tint, times(LICHEN, tone), 0.5)
    elif rng.random() < 0.06:
        tint = mixed(tint, times(MOSS, tone), 0.5)
    return times(tint, 1.0 - streak)


def courses(part, frame, top, rise, run, s0=0.0, s1=None, y0=0.0, holes=(), proud=0.05, joint=0.035, foot=0.5, keep=0.45, bare=0.0, wet=1.0, palette=GREY, deep=0.03):
    rng, y = part.rng, y0
    s1 = frame.long if s1 is None else s1
    limit = top if callable(top) else lambda _: top
    highest = max(limit(s0 + (s1 - s0) * i / 60) for i in range(61))
    waves = [(rng.uniform(0.5, 1.0) / run, rng.uniform(0, 6.28)) for _ in range(3)]
    if frame.closed:
        holes = [*holes, *(Hole(h.middle + side * frame.long, h.half * 2, h.low, h.high, h.spring) for h in holes for side in (-1, 1))]
    while y < highest - rise * 0.3:
        high = rise * rng.uniform(0.86, 1.16)
        slide = rng.uniform(0.0, run) if frame.closed else 0.0
        if highest - (y + high) < rise * 0.45 and not callable(top):
            high = highest - y
        marks, at = [s0 + slide], s0 + slide + run * rng.uniform(0.35, 1.1)
        while at < s1 + slide - run * 0.35:
            marks.append(at)
            at += run * rng.uniform(0.7, 1.35)
        marks.append(s1 + slide)
        for a, b in pairwise(marks):
            spans = [(a, b)]
            for hole in holes:
                spans = clear(spans, hole, y, y + high)
            for p, q in spans:
                here = min(limit(p + 0.02), limit((p + q) / 2), limit(q - 0.02))
                if y + high * 0.35 > here or q - p < 0.06:
                    continue
                head = min(y + high, here + 0.05)
                if bare and rng.random() < bare:
                    continue
                crown = here - (y + high) < rise * 0.6
                tone = rng.uniform(0.64, 1.0)
                run_off = max(0.0, sum(math.sin((p + q) / 2 * f + shift) for f, shift in waves) - 0.9) * min(1.0, 0.35 + y / max(highest, 0.1))
                tint = stained(part, rng.choice(palette), tone, y, foot, wet, min(0.34, run_off * 0.3))
                out = proud * rng.uniform(0.55, 1.5)
                level = MIDDLE if crown or rng.random() < keep else FINE
                gap = min(joint, (q - p) * 0.2, (head - y) * 0.2)
                slab(part, frame, (p + 0.004, q - 0.004), (y + 0.004, head - 0.004), (-deep, out), level=level, tones=(times(tint, 0.34), tint), inset=gap, jitter=gap * 0.35)
        y += high


def mass(part, frame, thick, top, cell, s0=0.0, s1=None, holes=(), low=0.0, tint=(0.62, 0.6, 0.56), inner=(0.7, 0.68, 0.63), level=CORE):
    rng = part.rng
    s1 = frame.long if s1 is None else s1
    limit = top if callable(top) else lambda _: top
    marks = {s0, s1}
    for hole in holes:
        marks |= {hole.middle - hole.half, hole.middle + hole.half}
    marks = sorted(m for m in marks if s0 <= m <= s1)
    for a, b in pairwise(marks):
        count = max(1, round((b - a) / cell))
        for i in range(count):
            p, q = a + (b - a) * i / count, a + (b - a) * (i + 1) / count
            high = limit((p + q) / 2)
            ledges = sorted((h.low, h.high) for h in holes if h.middle - h.half < (p + q) / 2 < h.middle + h.half)
            y = low or -part.root
            for floor, ceiling in [*ledges, (high, high)]:
                if floor - y > 0.03:
                    tilt = (rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)) if callable(top) and floor == high else (0.0, 0.0)
                    slab(part, frame, (p, q), (y, floor), (-thick, 0.0), level=level, tones=(times(inner, rng.uniform(0.8, 1.05)), tint), tops=tilt)
                y = ceiling


def ragged(part, high, gaps, step, long, wear=0.0):
    rng = part.rng
    count = max(2, round(long / step))
    worn = [rng.uniform(0.0, wear) if rng.random() < 0.6 else 0.0 for _ in range(count + 1)]

    def top(s):
        here = high - worn[min(count, max(0, int(s / long * count)))]
        for a, b, low in gaps:
            if a < s < b:
                share = abs((s - (a + b) / 2) / ((b - a) / 2))
                here = min(here, low + (high - low) * share ** 2.2)
        return here
    return top


def crown(part, frame, y, thick, merlon, gap, breast, tall, s0=0.0, s1=None, gone=0.2, top=None, cap=True, proud=0.03, level=CORE):
    rng = part.rng
    s1 = frame.long if s1 is None else s1
    count = max(1, round((s1 - s0 + (0 if frame.closed else gap)) / (merlon + gap)))
    pitch = (s1 - s0 + (0 if frame.closed else gap)) / count
    stand = lambda s: top is None or top(s) > y - 0.04
    for i in range(count):
        a = s0 + pitch * i
        whole, end = pitch - gap, min(s1, a + pitch)
        if not stand((a + end) / 2):
            continue
        tint = stained(part, rng.choice(GREY), rng.uniform(0.7, 1.0), 9.0, 0.5)
        lost = rng.uniform(0.0, breast * 0.5) if rng.random() < gone * 0.6 else 0.0
        slab(part, frame, (a + 0.005, end - 0.005), (y - 0.02, y + breast - lost), (-thick, proud), level=level, tones=(times(tint, 0.8), tint), inset=0.012, jitter=0.012)
        if lost or not (stand(a) and stand(a + whole)):
            continue
        broken = rng.random() < gone
        high = tall * (rng.uniform(0.3, 0.75) if broken else rng.uniform(0.94, 1.04))
        p, q = a + rng.uniform(0.0, 0.03), a + whole - rng.uniform(0.0, 0.03)
        slope = (rng.uniform(-0.3, 0.0) * tall, rng.uniform(-0.1, 0.05) * tall) if broken else (0.0, 0.0)
        marks = [y + breast - 0.01, y + breast + high] if not cap else [y + breast - 0.01, y + breast + high * 0.5, y + breast + high]
        for low, up in pairwise(marks):
            tint = stained(part, rng.choice(GREY), rng.uniform(0.7, 1.0), 9.0, 0.5)
            slab(part, frame, (p, q), (low - 0.015, up), (-thick + 0.01, proud), level=MIDDLE if broken else level, tones=(times(tint, 0.72), tint), inset=0.02, jitter=0.018, tops=slope if up == marks[-1] else (0.0, 0.0))
        if cap and not broken:
            tint = stained(part, rng.choice(GREY), rng.uniform(0.85, 1.0), 9.0, 0.5)
            slab(part, frame, (p - 0.04, q + 0.04), (y + breast + high - 0.03, y + breast + high + 0.08), (-thick - 0.04, proud + 0.05), level=FINE, tones=(tint, tint), inset=0.02, jitter=0.012)


def band(part, frame, y, high, out, run, s0=0.0, s1=None, holes=(), level=MIDDLE, deep=0.05, top=None):
    rng = part.rng
    s1 = frame.long if s1 is None else s1
    count = max(1, round((s1 - s0) / run))
    for i in range(count):
        spans = [(s0 + (s1 - s0) * i / count, s0 + (s1 - s0) * (i + 1) / count)]
        for hole in holes:
            spans = clear(spans, hole, y, y + high)
        for p, q in spans:
            if q - p < 0.08 or (top and top((p + q) / 2) < y + high):
                continue
            tint = stained(part, rng.choice(GREY), rng.uniform(0.82, 1.0), 9.0 if y > 0.3 else y, 0.4)
            slab(part, frame, (p + 0.004, q - 0.004), (y, y + high), (-deep, out * rng.uniform(0.9, 1.1)), level=level, tones=(times(tint, 0.5), tint), inset=min(0.03, high * 0.2), jitter=0.008)


def corner(part, at, ways, top, rise, big, small, proud=0.07, y0=0.0, batter=0.0, foot=0.5, keep=0.3):
    rng, y, turned = part.rng, y0, False
    a, b = (Vector((w[0], 0.0, w[1])) for w in ways)
    while y < top - 0.05:
        high = min(rise * rng.uniform(0.92, 1.08), top - y)
        long = (big, small) if turned else (small, big)
        here = Vector((at[0], 0.0, at[1])) - (a + b) * batter * y
        points = []
        for up in (y + 0.005, y + high - 0.012):
            for u, v in ((proud, proud), (-long[0], proud), (-long[0], -long[1]), (proud, -long[1])):
                points.append(here + a * (u + rng.uniform(-0.012, 0.012)) + b * (v + rng.uniform(-0.012, 0.012)) + Vector((0.0, up, 0.0)))
        tint = stained(part, rng.choice(GREY), rng.uniform(0.84, 1.0), y, foot)
        part.solid(points, HEXA, "body", MIDDLE if rng.random() < keep else FINE, [times(tint, 0.7)] * 4 + [tint] * 4)
        y, turned = y + high, not turned


def surround(part, frame, hole, wide, d, count=9, jambs=True, rise=0.4, level=MIDDLE, tone=1.0, wet=0.4, rust=0.0):
    rng = part.rng
    if hole.spring < hole.high:
        inner, outer = hole.arch(count), hole.arch(count, wide)
        for i in range(count):
            tint = times(stained(part, rng.choice(GREY), rng.uniform(0.84, 1.0), 9.0, 0.4), tone)
            grow = 1.18 if i == count // 2 else 1.0
            ring = [inner[i], inner[i + 1], outer[i + 1], outer[i]]
            points = [frame.at(s, y, deep) for deep in (d[0], d[1] * rng.uniform(0.9, 1.15) * grow) for s, y in ring]
            part.solid(points, HEXA, "body", level, [times(tint, 0.6)] * 4 + [tint] * 4)
    else:
        tint = times(stained(part, rng.choice(GREY), 0.95, 9.0, 0.4), tone)
        slab(part, frame, (hole.middle - hole.half - wide, hole.middle + hole.half + wide), (hole.high, hole.high + wide * 1.1), d, level=level, tones=(times(tint, 0.6), tint), inset=0.015, jitter=0.01)
    if not jambs:
        return
    for hand in (-1, 1):
        y, turned = hole.low, hand > 0
        while y < hole.spring - 0.04:
            high = min(rise * rng.uniform(0.9, 1.1), hole.spring - y)
            reach = wide * (1.35 if turned else 0.85)
            s = sorted((hole.middle + hand * hole.half, hole.middle + hand * (hole.half + reach)))
            tint = mixed(times(stained(part, rng.choice(GREY), rng.uniform(0.84, 1.0), y, 0.4, wet), tone), RUST, rust * rng.uniform(0.3, 1.0))
            slab(part, frame, s, (y + 0.004, y + high - 0.004), d, level=level, tones=(times(tint, 0.6), tint), inset=0.012, jitter=0.008)
            y, turned = y + high, not turned


def spandrels(part, frame, hole, d, tint=(0.62, 0.6, 0.56), count=6):
    curve = hole.arch(count * 2)
    for half, edge in ((curve[:count + 1], hole.middle - hole.half), (curve[count:], hole.middle + hole.half)):
        prism(part, frame, [*half, (edge, hole.high)] if edge < hole.middle else [(edge, hole.high), *half], d, tones=tint)


def slit(part, frame, s, y, wide, tall, back_level=CORE):
    dark = (0.03, 0.03, 0.03)
    slab(part, frame, (s - wide / 2, s + wide / 2), (y, y + tall), (-0.12, 0.012), level=back_level, tones=(dark, dark))
    side = max(0.16, wide * 1.4)
    for a, b, low, up in ((-wide / 2 - side, -wide / 2, y, y + tall), (wide / 2, wide / 2 + side, y, y + tall), (-wide / 2 - side * 1.3, wide / 2 + side * 1.3, y - 0.16, y - 0.005), (-wide / 2 - side * 1.3, wide / 2 + side * 1.3, y + tall + 0.005, y + tall + 0.2)):
        tint = stained(part, part.rng.choice(GREY), part.rng.uniform(0.86, 1.0), 9.0, 0.5)
        slab(part, frame, (s + a, s + b), (low, up), (-0.05, 0.075), tones=(times(tint, 0.5), tint), inset=0.014)


def about_slit(s, y, wide, tall):
    side = max(0.16, wide * 1.4)
    return Hole(s, wide + side * 2, y - 0.1, y + tall + 0.12)


def rubble(part, at, reach, high, count, size, level=None, ground=0.0, tints=GREY):
    rng = part.rng
    for i in range(count):
        out = math.sqrt((i + 0.5) / count) * rng.uniform(0.75, 1.1)
        turn = i * 2.39996 + rng.uniform(-0.3, 0.3)
        big = rng.uniform(*size) * (1.15 - 0.4 * out)
        y = ground + high * max(0.0, 1.0 - out) ** 0.9 + big * 0.16
        tint = rng.choice(tints)
        if rng.random() < 0.18:
            tint = mixed(tint, MOSS, 0.6)
        part.boulder((at[0] + math.cos(turn) * out * reach, y, at[1] + math.sin(turn) * out * reach), big, level if level is not None else (MIDDLE if i % 4 == 0 else FINE), tint)


def mound(part, at, reach, high, sides=8, level=CORE, tint=(0.46, 0.44, 0.38), surface="body", flat=0.55):
    rng = part.rng
    rim = [(math.tau * i / sides, reach * rng.uniform(0.78, 1.12)) for i in range(sides)]
    points = [(at[0] + math.cos(a) * r, -0.04, at[1] + math.sin(a) * r) for a, r in rim]
    points += [(at[0] + math.cos(a) * r * flat, high * rng.uniform(0.8, 1.1), at[1] + math.sin(a) * r * flat) for a, r in rim]
    faces = [tuple(range(sides)), tuple(range(sides, 2 * sides))] + [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    part.solid(points, faces, surface, level, [times(tint, 0.8)] * sides + [tint] * sides)


def verge(part, frame, wide, high, step, s0=0.0, s1=None, holes=(), share=0.8, surface="trim"):
    rng = part.rng
    s1 = frame.long if s1 is None else s1
    count = max(2, round((s1 - s0) / step))
    for i in range(count):
        a, b = s0 + (s1 - s0) * i / count, s0 + (s1 - s0) * (i + 1) / count
        if rng.random() > share or any(h.low < 0.3 and h.middle - h.half < b and a < h.middle + h.half for h in holes):
            continue
        tint = times(rng.choice(GRASS), rng.uniform(0.7, 1.0))
        out, up = wide * rng.uniform(0.5, 1.3), high * rng.uniform(0.5, 1.3)
        points = [frame.at(a - 0.1, -0.04, -0.05), frame.at(b + 0.1, -0.04, -0.05), frame.at(b, -0.04, out), frame.at(a, -0.04, out * 0.8),
                  frame.at(a - 0.1, up * 0.8, -0.05), frame.at(b + 0.1, up, -0.05), frame.at(b - 0.05, up * 0.35, out * 0.6), frame.at(a + 0.05, up * 0.3, out * 0.5)]
        part.solid(points, HEXA, surface, MIDDLE if i % 3 == 0 else FINE, [times(tint, 0.6)] * 4 + [tint] * 4)


def tuft(part, at, high, blades=3, surface="trim"):
    rng = part.rng
    for _ in range(blades):
        turn, lean = rng.uniform(0, math.tau), high * rng.uniform(0.1, 0.5)
        x, z = at[0] + rng.uniform(-0.1, 0.1), at[2] + rng.uniform(-0.1, 0.1)
        wide = high * 0.13
        c, s = math.cos(turn), math.sin(turn)
        points = [(x + c * wide, at[1], z + s * wide), (x - c * wide, at[1], z - s * wide), (x + s * wide * 0.7, at[1], z - c * wide * 0.7), (x + s * lean, at[1] + high * rng.uniform(0.6, 1.1), z - c * lean)]
        tint = rng.choice(GRASS)
        part.solid(points, ((0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)), surface, FINE, [times(tint, 0.6)] * 3 + [tint])


def ivy(part, frame, s, y, wide, high, count, size, surface="trim"):
    rng = part.rng
    for i in range(count):
        up = rng.random() ** 1.5
        at_s = s + rng.gauss(0, 0.4) * wide * (1.0 - 0.6 * up)
        at_y = y + up * high
        big, turn = size * rng.uniform(0.7, 1.4), rng.uniform(0, math.tau)
        rim = [frame.at(at_s + math.cos(turn + k * 2.094) * big, at_y + math.sin(turn + k * 2.094) * big, rng.uniform(0.02, 0.09)) for k in range(3)]
        tip = frame.at(at_s, at_y - big * 0.2, 0.1 + big * 0.35)
        tint = times((0.42, 0.62, 0.25), rng.uniform(0.55, 1.0))
        part.solid([*rim, tip], ((0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)), surface, MIDDLE if i % 3 == 0 else FINE, [times(tint, 0.6)] * 3 + [tint])


def grate(part, frame, hole, d, foot, bars, thick, surface="accent", lost=(), rails=0.5):
    rng = part.rng
    for i in range(bars):
        s = hole.middle - hole.half + 2 * hole.half * (i + 0.5) / bars
        bottom = foot + (lost[i] if i < len(lost) else 0.0)
        tint = times((1.0, 0.72, 0.52), rng.uniform(0.6, 1.0))
        slab(part, frame, (s - thick, s + thick), (bottom, hole.high), (d - thick, d + thick), surface, MIDDLE if i % 2 else CORE, (tint, tint))
        if bottom > 0.1:
            tip = [frame.at(s + a, bottom, d + b) for a, b in ((-thick, -thick), (thick, -thick), (thick, thick), (-thick, thick))]
            part.solid([*tip, frame.at(s, bottom - thick * 5, d)], ((0, 1, 2, 3), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)), surface, FINE, tint)
    y = foot + rails * 0.35
    while y < hole.high - thick * 2:
        tint = times((1.0, 0.72, 0.52), rng.uniform(0.6, 1.0))
        slab(part, frame, (hole.middle - hole.half, hole.middle + hole.half), (y - thick * 0.8, y + thick * 0.8), (d - thick * 0.6, d + thick * 1.5), surface, MIDDLE, (tint, tint))
        y += rails


def disc(part, at, reach, y, tint, sides=20, surface="body", level=CORE):
    ring = [(at[0] + math.cos(math.tau * i / sides) * reach, at[1] + math.sin(math.tau * i / sides) * reach) for i in range(sides)]
    points = [(x, h, z) for h in y for x, z in ring]
    faces = [tuple(range(sides)), tuple(range(sides, 2 * sides))] + [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    part.solid(points, faces, surface, level, tint)


def watchtower(part, spec):
    rng = part.rng
    reach, high, door = spec["across"] / 2, spec["high"], spec["door"]
    drum = Drum((0.0, 0.0), reach, 0.045)
    hole = Hole(0.0, door["wide"] + 0.06, 0.0, door["tall"] + 0.04)
    first, last = -drum.long / 2, drum.long / 2
    mass(part, drum, 1.05, high, 1.0, first, last, [hole])
    courses(part, drum, high, 0.4, 0.92, first, last, 0.52, [hole, *spec_frame(hole, 0.42)], proud=0.055, foot=0.8, keep=0.42)
    foot = Drum((0.0, 0.0), reach + 0.13, 0.02)
    widened = Hole(0.0, hole.half * 2 + 0.05, 0.0, hole.high)
    courses(part, foot, 0.56, 0.56, 1.15, first, last, 0.0, [widened], proud=0.09, joint=0.05, foot=0.8, keep=0.9, deep=0.25)
    band(part, drum, high - 0.02, 0.2, 0.2, 0.85, first, last)
    crown(part, drum, high + 0.16, 0.45, 0.86, 0.6, 0.42, 0.62, first, last, gone=0.16, proud=0.1)
    gone_from = spec["hatch"]
    y = -reach + 0.35
    while y < reach - 0.35:
        z0, z1 = y, y + rng.uniform(0.5, 0.62)
        half = math.sqrt(max(0.0, (reach - 0.35) ** 2 - max(abs(z0), abs(z1)) ** 2))
        x = -half
        while x < half - 0.2:
            x1 = min(half, x + rng.uniform(0.8, 1.5))
            x1 = half if half - x1 < 0.4 else x1
            spans = [(x, x1)]
            reach_in = 0.95 ** 2 - max(0.0, abs((z0 + z1) / 2 - gone_from[1])) ** 2
            if reach_in > 0:
                cut = math.sqrt(reach_in) + rng.uniform(-0.08, 0.12)
                spans = [(p, q) for p, q in ((x, min(x1, gone_from[0] - cut)), (max(x, gone_from[0] + cut), x1)) if q - p > 0.12]
            for p, q in spans:
                tint = stained(part, rng.choice(GREY), rng.uniform(0.72, 0.95), 9.0, 0.5)
                part.box((p + 0.012, high - 0.22, z0 + 0.012), (q - 0.012, high + 0.05 + rng.uniform(-0.015, 0.02), z1 - 0.012), "body", CORE, tint, (0.5, 0.95), 0.006)
            x = x1
        y = z1
    disc(part, (0.0, 0.0), reach - 0.9, (-0.02, 0.04), (0.5, 0.42, 0.32))
    for i in range(9):
        turn = 0.6 + i * 0.13
        out = reach - 1.75 + rng.uniform(-0.25, 0.25)
        part.box((gone_from[0] - 0.5, 0.08 + i * 0.05, gone_from[1] - 0.2 + i * 0.03), (gone_from[0] + 0.45, 0.28 + i * 0.05, gone_from[1] + 0.18 + i * 0.03), "body", FINE, rng.choice(GREY), (0.6, 0.95), 0.02,
                 (rng.uniform(-0.5, 0.5), turn * 3 + out, rng.uniform(-0.4, 0.4)))
    plane = Flat((-reach, drum.at(hole.half, 0.0, 0.0)[2]), (reach, drum.at(hole.half, 0.0, 0.0)[2]), (0.0, -1.0), 0.045)
    entry = Hole(reach, hole.half * 2, 0.0, hole.high)
    relief = Hole(reach, hole.half * 2 + 0.5, hole.high + 0.34, hole.high + 0.78, hole.high + 0.34)
    surround(part, plane, entry, 0.36, (-0.6, 0.13), rise=0.42, wet=0.7)
    surround(part, plane, relief, 0.3, (-0.3, 0.12), 9, jambs=False)
    prism(part, plane, [(s, y) for s, y in relief.arch(8)], (-0.3, 0.02), level=MIDDLE, tones=(0.6, 0.57, 0.5))
    part.box((-0.95, -0.04, plane.start[2] - 0.5), (0.95, 0.03, plane.start[2] + 0.7), "body", CORE, (0.86, 0.84, 0.78), (0.6, 1.0), 0.008)
    part.box((-1.25, -0.04, plane.start[2] - 0.95), (1.1, 0.02, plane.start[2] - 0.5), "body", MIDDLE, (0.76, 0.75, 0.68), (0.6, 0.95), 0.012)
    for hand in (-1, 1):
        prism(part, plane, [(reach + hand * hole.half, 0.0), (reach + hand * hole.half, hole.high), (reach + hand * (hole.half + 0.3), hole.high), (reach + hand * (hole.half + 0.3), 0.0)], (-1.05, -0.02), tones=(0.42, 0.4, 0.36))
    verge(part, foot, 0.42, 0.24, 0.75, first, last, [Hole(0.0, 2.6, 0.0, 2.0)])
    for turn, count in ((2.2, 5), (4.0, 4), (5.3, 3)):
        rubble(part, (math.sin(turn) * (reach + 0.75), -math.cos(turn) * (reach + 0.75)), 0.6, 0.0, count, (0.3, 0.55), FINE, 0.07)


def fort_leaf(part, wide, tall, hinge):
    rng, boards = part.rng, 5
    pitch = wide / boards
    for i in range(boards):
        x = -wide / 2 + pitch * i
        tint = times(rng.choice(((1.0, 0.95, 0.88), (0.86, 0.84, 0.8), (0.95, 0.86, 0.74))), rng.uniform(0.72, 1.0))
        points = [(u, y, z) for z in (-0.035, 0.035) for u, y in ((x + 0.004, -tall / 2), (x + pitch - 0.004, -tall / 2), (x + pitch - 0.004, tall / 2), (x + 0.004, tall / 2))]
        part.solid(points, HEXA, "body", CORE, [times(tint, 0.62)] * 2 + [tint] * 2 + [times(tint, 0.62)] * 2 + [tint] * 2)
    iron = (0.2, 0.19, 0.2)
    for face in (-1, 1):
        flat = lambda a, b, face=face: sorted((face * a, face * b))
        for y, high in ((-tall * 0.32, 0.085), (0.02, 0.07), (tall * 0.33, 0.085)):
            z = flat(0.033, 0.055)
            ends = sorted((hinge * wide * 0.498, -hinge * wide * 0.4))
            part.box((ends[0], y - high / 2, z[0]), (ends[1], y + high / 2, z[1]), "body", MIDDLE, iron, (0.8, 1.0), 0.003)
            for i in range(0, boards, 2):
                u = -wide / 2 + pitch * (i + 0.5)
                z = flat(0.05, 0.074)
                part.box((u - 0.02, y - 0.02, z[0]), (u + 0.02, y + 0.02, z[1]), "body", FINE, (0.34, 0.31, 0.3), (0.8, 1.0))
        u, y = -hinge * wide * 0.36, -tall * 0.06
        z = flat(0.033, 0.05)
        part.box((u - 0.07, y - 0.1, z[0]), (u + 0.07, y + 0.1, z[1]), "body", MIDDLE, iron, (0.8, 1.0))
        rim = [(u + math.cos(math.tau * i / 8) * reach, y - 0.05 + math.sin(math.tau * i / 8) * reach) for reach in (0.075, 0.052) for i in range(8)]
        points = [(a, b, face * z) for z in (0.052, 0.074) for a, b in rim]
        faces = [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)]
        faces += [tuple(v + 16 for v in reversed(f)) for f in faces]
        for ring in (0, 8):
            for i in range(8):
                j = (i + 1) % 8
                walls = (ring + i, ring + j, ring + j + 16, ring + i + 16)
                faces.append(tuple(reversed(walls)) if ring == 0 else walls)
        part.solid(points, faces, "body", FINE, (0.4, 0.37, 0.36))


def spec_frame(hole, wide):
    return [Hole(hole.middle, hole.half * 2 + wide, hole.low, hole.high + wide * 0.9)]


def hipped(part, half, eave, y, pitch, step, wide, thick=0.07, at=(0.0, 0.0), keep=1.0, tone=0.5):
    rng = part.rng
    reach = (half[0] + eave, half[1] + eave)
    base = y - eave * pitch
    long = math.hypot(min(reach), min(reach) * pitch)
    rows = max(3, round(long / step))
    ridge = max(0.0, reach[0] - reach[1])
    apex = base + reach[1] * pitch
    first = len(part.verts)
    under = [(-reach[0] + 0.1, base - 0.02, -reach[1] + 0.1), (reach[0] - 0.1, base - 0.02, -reach[1] + 0.1), (reach[0] - 0.1, base - 0.02, reach[1] - 0.1), (-reach[0] + 0.1, base - 0.02, reach[1] - 0.1)]
    part.solid([*under, (-ridge - 0.02, apex - 0.03, 0.0), (ridge + 0.02, apex - 0.03, 0.0)], ((0, 1, 2, 3), (0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4)), "trim", CORE, [(tone, tone, tone)] * 6)
    for side in range(4):
        across, along = (reach[1], reach[0]) if side % 2 == 0 else (reach[0], reach[1])
        turn = math.pi / 2 * side
        c, s = math.cos(turn), math.sin(turn)
        spot = lambda u, inward, up, c=c, s=s, across=across: (c * u - s * -(across - inward), base + inward * pitch + up, s * u + c * -(across - inward))
        deep = reach[1]
        for row in range(rows):
            low, top = deep * row / rows - (0.04 if row == 0 else 0.0), min(deep, deep * (row + 1.35) / rows)
            left = lambda inward, along=along: -along + inward
            a0, a1 = left(low), left(min(deep, deep * (row + 1) / rows))
            count = max(1, round(-(a0 + a1) / wide))
            for i in range(count):
                if rng.random() > keep and row:
                    continue
                u0 = [a + (-2 * a) * i / count for a in (a0, a1)]
                u1 = [a + (-2 * a) * (i + 1) / count for a in (a0, a1)]
                drop, lift = rng.uniform(-0.03, 0.05), rng.uniform(0.0, 0.025)
                tint = times(rng.choice(((1.0, 1.0, 1.0), (0.84, 0.86, 0.9), (0.94, 0.88, 0.8), (0.72, 0.74, 0.74))), rng.uniform(0.74, 1.0))
                if rng.random() < 0.1 + 0.15 * (row == 0):
                    tint = mixed(tint, MOSS, 0.55)
                points = [spot(u0[0] + 0.008, low - drop, lift - 0.02), spot(u1[0] - 0.008, low - drop, lift - 0.02), spot(u1[1] - 0.004, top, -0.03), spot(u0[1] + 0.004, top, -0.03),
                          spot(u0[0] + 0.008, low - drop, lift + thick), spot(u1[0] - 0.008, low - drop, lift + thick), spot(u1[1] - 0.004, top, 0.012), spot(u0[1] + 0.004, top, 0.012)]
                part.solid(points, HEXA, "trim", MIDDLE if row == 0 or (row + i) % 3 == 0 else FINE, [times(tint, 0.45)] * 4 + [tint, tint, times(tint, 0.7), times(tint, 0.7)])
    lines = [(Vector((hx * reach[0], base + 0.05, hz * reach[1])), Vector((hx * ridge, apex + 0.03, 0.0)), Vector((-hz, 0.0, hx))) for hx, hz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    if ridge > 0.3:
        lines.append((Vector((-ridge, apex + 0.05, 0.0)), Vector((ridge, apex + 0.05, 0.0)), Vector((0.0, 0.0, 1.0))))
    for lower, upper, side in lines:
        count = max(2, round((upper - lower).length / step / 1.3))
        for i in range(count):
            a, b = lower.lerp(upper, i / count), lower.lerp(upper, min(1.0, (i + 1.12) / count))
            wing = side.normalized() * 0.13
            points = [a - wing - Vector((0, 0.09, 0)), a + wing - Vector((0, 0.09, 0)), a + Vector((0, 0.085, 0)), b - wing * 0.9 - Vector((0, 0.11, 0)), b + wing * 0.9 - Vector((0, 0.11, 0)), b + Vector((0, 0.045, 0))]
            tint = times(rng.choice(GREY), rng.uniform(0.6, 0.85))
            part.solid(points, ((0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "trim", MIDDLE, tint)
    if ridge <= 0.3:
        part.boulder((0.0, apex + 0.08, 0.0), 0.36, MIDDLE, (0.8, 0.8, 0.78), "trim", 0.3)
    for i in range(first, len(part.verts)):
        part.verts[i] += Vector((at[0], 0.0, at[1]))
    return base, apex


def timbered(part, low, high, level=MIDDLE, tone=1.0, rough=0.008, turn=None):
    tint = times((1.0, 0.94, 0.86), part.rng.uniform(0.7, 1.0) * tone)
    part.box(low, high, "accent", level, tint, (0.7, 1.0), rough, turn)


def outpost(part, spec):
    rng = part.rng
    half, high = spec["across"] / 2, spec["high"]
    door, light = spec["door"], spec["light"]
    sides = {"north": ((-half, -half), (half, -half), (0, -1)), "east": ((half, -half), (half, half), (1, 0)), "south": ((half, half), (-half, half), (0, 1)), "west": ((-half, half), (-half, -half), (-1, 0))}
    batter = 0.012
    for name, (start, end, out) in sides.items():
        frame = Flat(start, end, out, batter)
        holes = [Hole(half + s, light["wide"], light["sill"], light["sill"] + light["tall"]) for s in spec["lights"]]
        entry = Hole(half, door["wide"], 0.0, door["tall"], door["tall"] - door["wide"] * 0.42)
        if name == "north":
            holes.append(entry)
        mass(part, frame, 0.55, high, 1.6, holes=holes)
        around = [Hole(h.middle, h.half * 2 + 0.34, h.low - 0.14, h.high + 0.2, h.spring + 0.1 if h.spring < h.high else None) for h in holes]
        courses(part, frame, high, 0.36, 0.78, 0.35, frame.long - 0.35, 0.44, around, proud=0.04, joint=0.028, foot=0.6, keep=0.4, wet=0.6)
        foot = Flat((start[0] + 0, start[1] + 0), end, out, 0.0)
        lower = [Hole(half, door["wide"] + 0.02, 0.0, 1.0)] if name == "north" else []
        courses(part, foot, 0.46, 0.46, 0.95, -0.1, frame.long + 0.1, 0.0, lower, proud=0.12, joint=0.04, foot=0.6, keep=0.9)
        band(part, frame, high - 0.2, 0.2, 0.13, 0.9, -0.05, frame.long + 0.05)
        for hole in holes:
            if hole is entry:
                continue
            surround(part, frame, hole, 0.17, (-0.12, 0.09), rise=0.33, level=MIDDLE, wet=0.0)
            slab(part, frame, (hole.middle - hole.half - 0.2, hole.middle + hole.half + 0.2), (hole.low - 0.13, hole.low), (-0.3, 0.17), level=MIDDLE, tones=((0.6, 0.6, 0.56), (0.98, 0.96, 0.9)), inset=0.015)
            glass = -0.24
            for a, b, y0, y1 in ((-hole.half, -hole.half + 0.07, hole.low, hole.high), (hole.half - 0.07, hole.half, hole.low, hole.high), (-hole.half, hole.half, hole.low, hole.low + 0.07), (-hole.half, hole.half, hole.high - 0.07, hole.high),
                                 (-0.03, 0.03, hole.low, hole.high), (-hole.half, hole.half, hole.low + light["tall"] * 0.6, hole.low + light["tall"] * 0.6 + 0.05)):
                tint = times((1.0, 0.94, 0.86), rng.uniform(0.7, 0.95))
                slab(part, frame, (hole.middle + a, hole.middle + b), (y0, y1), (glass - 0.05, glass + 0.06), "accent", MIDDLE, (tint, tint))
            for hand in (-1, 1):
                edge = hole.middle + hand * (hole.half + 0.03)
                for plank in range(3):
                    s = sorted((edge + hand * light["wide"] * (0.02 + plank * 0.165), edge + hand * light["wide"] * (0.175 + plank * 0.165)))
                    tint = times((0.78, 0.9, 0.86), rng.uniform(0.68, 1.0))
                    slab(part, frame, s, (hole.low - 0.02 + rng.uniform(-0.015, 0.015), hole.high + 0.03), (0.09, 0.135), "accent", MIDDLE, (times(tint, 0.6), tint))
                for y in (hole.low + 0.2, hole.high - 0.24):
                    s = sorted((edge, edge + hand * light["wide"] * 0.5))
                    slab(part, frame, s, (y, y + 0.075), (0.13, 0.165), "accent", FINE, ((0.5, 0.55, 0.52), (0.6, 0.66, 0.62)))
        if name == "north":
            surround(part, frame, entry, 0.24, (-0.5, 0.13), 7, rise=0.4, wet=0.4)
            spandrels(part, frame, entry, (-0.55, 0.0))
            for hand in (-1, 1):
                slab(part, frame, sorted((entry.middle + hand * (entry.half - 0.09), entry.middle + hand * entry.half)), (0.03, entry.spring), (-0.5, -0.36), "accent", CORE, ((0.6, 0.55, 0.5), (0.8, 0.74, 0.66)))
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        corner(part, (x * half, z * half), ((x, 0), (0, z)), high - 0.2, 0.36, 0.62, 0.34, 0.065, 0.44, batter)
    base, _ = hipped(part, (half, half), 0.55, high + 0.12, 0.72, 0.46, 0.68)
    for start, end, out in sides.values():
        frame = Flat(start, end, out)
        for i in range(9):
            s = frame.long * (i + 0.5) / 9
            tint = times((1.0, 0.94, 0.86), rng.uniform(0.6, 0.9))
            points = [frame.at(s + a, y, d) for y, d in ((high - 0.02, 0.0), (base - 0.13, 0.47)) for a in (-0.055, 0.055)] + [frame.at(s + a, y, d) for y, d in ((high + 0.14, 0.0), (base + 0.0, 0.47)) for a in (-0.055, 0.055)]
            part.solid(points, ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)), "accent", FINE if i % 2 else MIDDLE, tint)
        timbered(part, *(sorted_box(frame.at(-0.45, base - 0.04, 0.44), frame.at(frame.long + 0.45, base + 0.08, 0.52))), level=CORE, tone=0.8)
    inner = half - 0.55
    part.box((-inner, -0.02, -inner), (inner, 0.05, inner), "accent", CORE, (0.62, 0.56, 0.5))
    part.box((-inner, high - 0.05, -inner), (inner, high, inner), "body", CORE, (0.2, 0.19, 0.18))
    part.box((-0.85, -0.04, -half - 0.62), (0.85, 0.04, -half + 0.05), "body", CORE, (0.9, 0.88, 0.82), (0.6, 1.0), 0.01)
    part.box((-1.15, -0.04, -half - 1.1), (1.05, 0.0, -half - 0.6), "body", MIDDLE, (0.8, 0.79, 0.72), (0.6, 1.0), 0.015)


def sorted_box(a, b):
    return tuple(min(p, q) for p, q in zip(a, b, strict=True)), tuple(max(p, q) for p, q in zip(a, b, strict=True))


SIDES = {"north": (0, -1), "east": (1, 0), "south": (0, 1), "west": (-1, 0)}


def side_of(box, name, batter=0.0):
    x0, x1, z0, z1 = box
    ends = {"north": ((x0, z0), (x1, z0)), "south": ((x0, z1), (x1, z1)), "west": ((x0, z0), (x0, z1)), "east": ((x1, z0), (x1, z1))}[name]
    return Flat(*ends, SIDES[name], batter)


def block(part, box, high, sides, rise, run, holes=None, batter=0.02, thick=0.6, top=None, inner=(), plinth=0.0, quoin=0.0, keep=0.4, bare=None, y0=0.0, proud=0.06, slits=()):
    holes, bare = holes or {}, bare or {}
    x0, x1, z0, z1 = box
    limits = top or {}
    for name in ("north", "south", "west", "east"):
        frame, limit = side_of(box, name, batter), limits.get(name, high)
        across = name in ("west", "east")
        mass(part, frame, thick, limit, 1.5, thick if across else 0.0, frame.long - (thick if across else 0.0), holes.get(name, ()), low=y0)
        if name in sides:
            around = [Hole(h.middle, h.half * 2 + 0.2, h.low, h.high + 0.1, h.spring if h.spring < h.high else None) for h in holes.get(name, ())]
            for at, s, y, wide, tall in slits:
                if at == name:
                    around.append(about_slit(s, y, wide, tall))
                    slit(part, frame, s, y, wide, tall)
            cut = quoin * 0.5
            courses(part, frame, limit, rise, run, cut, frame.long - cut, y0 + plinth, around, proud, 0.045, 0.5, keep, bare.get(name, 0.0))
            if plinth:
                courses(part, Flat(frame.at(0, 0, 0).xz, frame.at(frame.long, 0, 0).xz, SIDES[name]), y0 + plinth, plinth, run * 1.25, -0.08, frame.long + 0.08, y0, [h for h in holes.get(name, ()) if h.low < 0.2], proud * 2.4, 0.05, 0.5, 0.8)
    if quoin:
        for a, b, x, z in (("west", "north", x0, z0), ("east", "north", x1, z0), ("east", "south", x1, z1), ("west", "south", x0, z1)):
            if a in sides or b in sides:
                tall = min(limits[n](0.1 if (x if n in ("north", "south") else z) in (x0, z0) else (x1 - x0 if n in ("north", "south") else z1 - z0) - 0.1) if n in limits and callable(limits[n]) else high for n in (a, b))
                corner(part, (x, z), (SIDES[a], SIDES[b]), tall, rise, quoin, quoin * 0.55, proud * 1.3, y0 + plinth, batter)


def paved(part, box, y, size, tone=(0.7, 0.95), share=0.6, level=MIDDLE, seed=None):
    rng = part.rng
    x0, x1, z0, z1 = box
    part.box((x0, y - 0.25, z0), (x1, y, z1), "body", CORE, (0.6, 0.59, 0.54), (0.7, 1.0))
    z = z0
    while z < z1 - 0.1:
        deep = min(z1 - z, size * rng.uniform(0.8, 1.2))
        x = x0
        while x < x1 - 0.1:
            wide = min(x1 - x, size * rng.uniform(0.9, 1.8))
            if rng.random() < share:
                tint = stained(part, rng.choice(GREY), rng.uniform(*tone), 9.0, 0.5)
                part.box((x + 0.02, y - 0.02, z + 0.02), (x + wide - 0.02, y + rng.uniform(0.015, 0.05), z + deep - 0.02), "body", level if rng.random() < 0.5 else FINE, tint, (0.6, 1.0), 0.012)
            x += wide
        z += deep


def curtain(part, run, spec):
    rng = part.rng
    high, thick = spec["high"], spec["thick"]
    frame = Flat(run["from"], run["to"], SIDES[run["out"]], 0.02)
    gaps = [tuple(g) for g in run.get("broken", [])]
    top = ragged(part, high, gaps, 0.9, frame.long, 0.12)
    mass(part, frame, thick, top, 1.1)
    courses(part, frame, top, 0.62, 1.65, keep=0.16, foot=0.8)
    back = Flat(run["to"], run["from"], [-v for v in SIDES[run["out"]]], 0.0)
    back.start = back.start - Vector((SIDES[run["out"]][0], 0.0, SIDES[run["out"]][1])) * thick
    courses(part, back, lambda s: top(frame.long - s), 0.76, 2.1, bare=0.5, keep=0.12, proud=0.045, foot=0.7)
    if high > 2.0:
        band(part, frame, high - 0.62, 0.17, 0.12, 1.7, top=top)
    crown(part, frame, high, 0.34, 0.86, 0.6, 0.34, 0.46, gone=0.3 if high > 2.0 else 0.8, top=top, proud=0.05, cap=False)
    verge(part, frame, 0.42, 0.22, 1.5, share=0.7)
    verge(part, back, 0.4, 0.2, 1.7, share=0.55)
    for a, b, _low in gaps:
        for line, count, far in ((frame, 9, 1.5), (back, 6, 1.1)):
            s = (a + b) / 2 if line is frame else frame.long - (a + b) / 2
            spot = line.at(s, 0.0, far * 0.62)
            mound(part, (spot[0], spot[2]), far * 0.75, 0.22)
            rubble(part, (spot[0], spot[2]), far, 0.42, count, (0.4, 0.8))
            for _ in range(4):
                near = line.at(s + rng.uniform(-1.6, 1.6), 0.0, rng.uniform(0.9, 2.4))
                part.boulder((near[0], 0.12, near[2]), rng.uniform(0.35, 0.7), FINE)


def round_tower(part, spec):
    at, reach, high = spec["at"], spec["across"] / 2, spec["high"]
    drum = Drum(at, reach, 0.03)
    drop = spec.get("drop", 0.0)
    fall = lambda s: high - drop * max(0.0, math.cos((s / drum.long - spec.get("side", 0.0)) * math.tau)) ** 1.5
    lip = ragged(part, 0.0, [], 0.6, drum.long, 0.3 if drop else 0.0)
    top = (lambda s: fall(s % drum.long) + lip(s % drum.long)) if drop else high
    rise = spec.get("rise", 0.5)
    mass(part, drum, reach * 0.36, top, drum.long / 14)
    slot = spec.get("slot", 0.14)
    around = [about_slit(turn / 360 * drum.long, y, slot, slot * 6) for turn, y in spec.get("slits", ())]
    courses(part, drum, top, rise, rise * 2.2, y0=rise * 1.2, holes=around, keep=0.2, foot=0.8)
    foot = Drum(at, reach + 0.16, 0.02)
    courses(part, foot, rise * 1.2, rise * 1.2, rise * 2.6, proud=0.08, deep=0.3, keep=0.5, foot=0.8)
    for y in spec.get("bands", ()):
        band(part, drum, y, rise * 0.38, 0.13, rise * 2.4, top=top if drop else None)
    for turn, y in spec.get("slits", ()):
        slit(part, drum, turn / 360 * drum.long, y, slot, slot * 6)
    if not drop:
        crown(part, drum, high, 0.34, 0.8, 0.5, 0.36, 0.55, gone=0.45, proud=0.12, cap=False)
    disc(part, at, reach * 0.72, (high - drop - 0.5, high - drop - 0.15), (0.55, 0.53, 0.48), 14)
    rubble(part, at, reach * 0.5, 0.25, 7, (0.35, 0.7), FINE, high - drop - 0.15)
    verge(part, foot, 0.5, 0.3, 0.9)
    return drum


def gatehouse(part, spec):
    rng = part.rng
    x0, x1, z0, z1 = spec["box"]
    high, gate = spec["high"], spec["gate"]
    middle = (x0 + x1) / 2
    front, back = side_of(spec["box"], "north"), side_of(spec["box"], "south")
    hole = Hole(middle - x0, gate["wide"], 0.0, gate["tall"], gate["tall"] - gate["wide"] * 0.42)
    block(part, spec["box"], high, ("north", "south", "east", "west"), 0.6, 1.5, {"north": [hole], "south": [hole]}, 0.0, 1.1, keep=0.2, slits=[("north", hole.middle, gate["tall"] + 1.36, 0.14, 0.56)])
    for frame in (front, back):
        spandrels(part, frame, hole, (-1.1, 0.0))
        surround(part, frame, hole, 0.42, (-0.3, 0.17), 9, rise=0.52, rust=0.45)
    surround(part, front, Hole(hole.middle, gate["wide"] - 0.36, 0.0, gate["tall"] - 0.2, hole.spring), 0.2, (-1.0, -0.42), 7, rise=0.8, tone=0.8, rust=0.6)
    for hand in (-1, 1):
        edge = middle + hand * gate["wide"] / 2
        a, b = sorted((edge, edge + hand * 0.4))
        part.box((a, 0.0, z0 + 1.0), (b, gate["tall"], z1 - 1.0), "body", CORE, (0.5, 0.48, 0.44), (0.7, 1.0))
    part.box((middle - gate["wide"] / 2, gate["tall"], z0 + 1.0), (middle + gate["wide"] / 2, gate["tall"] + 0.3, z1 - 1.0), "body", CORE, (0.3, 0.29, 0.27))
    turret = 1.62
    for hand in (-1, 1):
        a, b = sorted((middle + hand * (gate["wide"] / 2 + 0.28), middle + hand * (gate["wide"] / 2 + 0.28 + turret)))
        box = (a, b, z0 - 0.62, z0 + 1.1)
        tall = high + 0.75
        limit = tall - (1.15 if hand > 0 else 0.0)
        top = {"north": ragged(part, tall, [(0.5, 2.6, limit)], 0.5, turret, 0.2)} if hand > 0 else None
        block(part, box, tall, ("north", "east", "west"), 0.5, 0.95, batter=0.045, thick=0.5, top=top, quoin=0.62, plinth=0.6, keep=0.3, slits=[("north", turret / 2, 1.5, 0.13, 0.9), ("north", turret / 2, 3.9, 0.13, 0.9)])
        paved(part, (a + 0.35, b - 0.35, box[2] + 0.35, box[3] - 0.3), tall - (0.9 if hand > 0 else 0.1), 0.5, share=0.4)
        face = side_of(box, "north", 0.045)
        band(part, face, 3.05, 0.17, 0.12, 0.8)
        for name in ("north", "east", "west"):
            side = side_of(box, name, 0.045)
            crown(part, side, tall - 0.04, 0.3, 0.58, 0.42, 0.3, 0.42, 0.05, side.long - 0.05, gone=0.35, top=top["north"] if top and name == "north" else None, proud=0.02, cap=False)
    for i in range(7):
        s = hole.middle + (i - 3) * 0.36
        slab(part, front, (s - 0.09, s + 0.09), (gate["tall"] + 0.86, gate["tall"] + 1.12), (-0.05, 0.24), tones=((0.5, 0.5, 0.46), (0.9, 0.88, 0.82)), inset=0.01)
    band(part, front, gate["tall"] + 1.12, 0.17, 0.3, 0.8, hole.middle - 1.4, hole.middle + 1.4)
    crown(part, front, high, 0.34, 0.6, 0.42, 0.34, 0.42, hole.middle - 1.45, hole.middle + 1.45, gone=0.3, proud=0.06, cap=False)
    for name in ("south", "east", "west"):
        side = side_of(spec["box"], name)
        crown(part, side, high, 0.32, 0.68, 0.48, 0.34, 0.42, 0.9 if name != "south" else 0.0, None, gone=0.35, proud=0.05, cap=False)
    paved(part, (x0 + 0.3, x1 - 0.3, z0 + 0.3, z1 - 0.3), high + 0.02, 0.7, share=0.5)
    paved(part, (middle - gate["wide"] / 2, middle + gate["wide"] / 2, z0 - 0.5, z1 + 0.4), 0.05, 0.6, (0.5, 0.75), 0.8)
    hung = gate["grate"] == "half"
    grate(part, front, hole, -0.72, gate["tall"] * 0.5 if hung else 0.06, 9, 0.045, lost=(0.0, 0.1, 0.55, 0.0, 0.7, 0.2, 0.0, 0.4, 0.0) if hung else (), rails=0.42)
    for x, z, turn, bars in spec.get("fallen", ()):
        matrix = Euler((0.0, turn, 0.0)).to_matrix()
        for i in range(bars):
            for low, up in (((-0.6, 0.05, -0.36 + i * 0.24), (0.6 - 0.2 * (i % 2), 0.1, -0.31 + i * 0.24)), ((-0.42 + i * 0.36, 0.1, -0.42), (-0.37 + i * 0.36, 0.14, -0.26 + bars * 0.2))):
                points = [Vector((x, 0.0, z)) + matrix @ Vector(p) for p in ((low[0], low[1], low[2]), (up[0], low[1], low[2]), (up[0], low[1], up[2]), (low[0], low[1], up[2]), (low[0], up[1], low[2]), (up[0], up[1], low[2]), (up[0], up[1], up[2]), (low[0], up[1], up[2]))]
                part.solid(points, HEXA, "accent", MIDDLE if i % 2 else FINE, times((1.0, 0.7, 0.5), rng.uniform(0.6, 1.0)))


def climb(part, spec):
    rng = part.rng
    x0, x1, z0, z1, high = spec["from"], spec["to"], *spec["deep"], spec["high"]
    steps = 15
    for i in range(steps):
        a, b = sorted((x0 + (x1 - x0) * i / steps, x0 + (x1 - x0) * (i + 1) / steps))
        lost = i in spec["lost"]
        rise = high * (i + 1) / steps - (rng.uniform(0.35, 0.7) if lost else 0.0)
        tint = stained(part, rng.choice(GREY), rng.uniform(0.75, 1.0), 9.0, 0.5)
        part.box((a, -0.03, z0), (b, max(0.1, rise - 0.12), z1 - 0.08), "body", CORE, times(tint, 0.75), (0.6, 0.9))
        if not lost:
            part.box((a - 0.03, max(0.0, rise - 0.12), z0), (b + 0.03, rise, z1 - rng.choice((0.0, 0.0, 0.25))), "body", MIDDLE, tint, (0.6, 1.0), 0.014)
        elif rng.random() < 0.8:
            part.boulder((a + 0.2, rise + 0.05, (z0 + z1) / 2), 0.4, FINE, tint)
    for i in range(12):
        x = x0 + (x1 - x0) * rng.uniform(0.2, 1.0)
        part.boulder((x, 0.1, z1 + rng.uniform(0.05, 0.9)), rng.uniform(0.25, 0.55), MIDDLE if i % 3 == 0 else FINE)


def basin(part, spec):
    at, reach = spec["at"], spec["across"] / 2
    drum = Drum(at, reach, 0.0)
    mass(part, drum, 0.32, 0.5, drum.long / 14)
    courses(part, drum, 0.42, 0.42, 0.8, proud=0.05, foot=0.5, keep=0.8, wet=1.2)
    rim = Drum(at, reach + 0.05, 0.0)
    band(part, rim, 0.42, 0.13, 0.05, 0.75, deep=0.42)
    disc(part, at, reach - 0.25, (0.0, 0.3), (0.1, 0.13, 0.08), 14)
    for _ in range(26):
        turn, out = part.rng.uniform(0, 6.28), (reach - 0.35) * math.sqrt(part.rng.random())
        part.boulder((at[0] + math.cos(turn) * out, 0.31, at[1] + math.sin(turn) * out), 0.13, FINE, part.rng.choice(((0.5, 0.32, 0.16), (0.42, 0.3, 0.14), (0.6, 0.42, 0.2))), flat=0.2)
    for reach_at, low, up in ((0.34, 0.2, 0.5), (0.2, 0.5, 1.15), (0.3, 1.15, 1.25)):
        disc(part, at, reach_at, (low, up), (0.84, 0.83, 0.76), 8, level=CORE)
    bowl = Drum(at, 0.62, -0.6)
    mass(part, bowl, 0.5, 1.42, bowl.long / 8, low=1.22, tint=(0.86, 0.84, 0.76), inner=(0.3, 0.32, 0.24), level=MIDDLE)


def castle_walls(part, spec):
    gatehouse(part, spec["gatehouse"])
    for run in spec["runs"]:
        curtain(part, run, spec)
    for each in spec["towers"]:
        round_tower(part, each)
    climb(part, spec["stair"])
    basin(part, spec["fountain"])
    rail = spec["rail"]
    for i in range(3):
        part.box((rail[0] + i * rail[2] / 2 - 0.05, -0.04, rail[1] - 0.05), (rail[0] + i * rail[2] / 2 + 0.05, 0.62, rail[1] + 0.05), "accent", CORE, (0.6, 0.5, 0.4), (0.7, 1.0), 0.01)
    part.box((rail[0] - 0.2, 0.52, rail[1] - 0.045), (rail[0] + rail[2] + 0.2, 0.61, rail[1] + 0.045), "accent", CORE, (0.7, 0.58, 0.45), (0.7, 1.0), 0.012)


def great_window(part, frame, s, y, wide, tall, broken):
    rng = part.rng
    hole = Hole(s, wide, y, y + tall, y + tall - wide * 0.5)
    slab(part, frame, (s - wide / 2, s + wide / 2), (y, y + tall), (-0.34, -0.3), level=CORE, tones=((0.05, 0.05, 0.06), (0.05, 0.05, 0.06)))
    spandrels(part, frame, hole, (-0.32, 0.0), count=3)
    surround(part, frame, hole, 0.16, (-0.1, 0.09), 7, rise=0.42, wet=0.0, level=FINE)
    slab(part, frame, (s - wide / 2 - 0.2, s + wide / 2 + 0.2), (y - 0.13, y), (-0.1, 0.16), tones=((0.55, 0.55, 0.5), (0.95, 0.93, 0.86)), inset=0.012)
    for hand in (-1, 1):
        a, b = sorted((s + hand * wide * 0.5, s + hand * wide * rng.uniform(0.2, 0.32)))
        slab(part, frame, (a, b), (y + rng.uniform(0.0, 0.3), hole.spring + 0.2), (-0.3, -0.22), "accent", MIDDLE, ((0.55, 0.06, 0.05), (0.8, 0.1, 0.07)))
    if broken:
        return
    slab(part, frame, (s - 0.03, s + 0.03), (y, hole.high - 0.02), (-0.2, -0.12), "accent", MIDDLE, ((0.6, 0.5, 0.42), (0.75, 0.64, 0.52)))
    slab(part, frame, (s - wide / 2, s + wide / 2), (hole.spring - 0.04, hole.spring + 0.02), (-0.2, -0.12), "accent", MIDDLE, ((0.6, 0.5, 0.42), (0.75, 0.64, 0.52)))


def castle_keep(part, spec):
    rng = part.rng
    box, high = spec["box"], spec["high"]
    gate, light = spec["gate"], spec["light"]
    middle = (box[0] + box[1]) / 2
    entry = Hole(middle - box[0], gate["wide"], 0.0, gate["tall"], gate["tall"] - gate["wide"] * 0.45)
    holes, tops = {}, {}
    for name, rows in spec["lights"].items():
        holes[name] = [Hole(s, light["wide"], light["sill"], light["sill"] + light["tall"], light["sill"] + light["tall"] - light["wide"] * 0.5) for s in rows]
    holes["north"] = [*holes["north"], entry]
    for name, gaps in spec["broken"].items():
        tops[name] = ragged(part, high, [tuple(g) for g in gaps], 0.9, side_of(box, name).long, 0.1)
    block(part, box, high, ("north", "west", "east", "south"), 0.66, 1.75, holes, 0.012, 0.9, tops, quoin=0.8, plinth=0.6, keep=0.14, bare={"south": 0.4, "east": 0.25})
    for name in ("north", "west", "east", "south"):
        frame = side_of(box, name, 0.012)
        for i, hole in enumerate(h for h in holes.get(name, ()) if h is not entry):
            great_window(part, frame, hole.middle, hole.low, hole.half * 2, hole.high - hole.low, i % 3 == 1)
        band(part, frame, light["sill"] + light["tall"] + 0.55, 0.17, 0.13, 1.3, holes=[Hole(entry.middle, 3.2, 0.0, 9.0)] if name == "north" else (), top=tops.get(name))
        crown(part, frame, high, 0.36, 0.9, 0.62, 0.34, 0.48, gone=0.3, top=tops.get(name), proud=0.07, cap=False)
        verge(part, frame, 0.42, 0.22, 1.6, holes=[Hole(entry.middle, 3.6, 0.0, 9.0)] if name == "north" else ())
        for s in spec["props"].get(name, ()):
            for low, up, out in ((0.0, 0.7, 0.62), (0.7, 2.6, 0.46), (2.6, high - 0.95, 0.28)):
                cut = 0.9
                slab(part, frame, (s - 0.33, s + 0.33), (low, up), (-0.05, out - 0.05), level=CORE, tones=((0.4, 0.39, 0.36), (0.62, 0.6, 0.56)))
                y = low
                while y < up - 0.05:
                    tall = min(up - y, cut * rng.uniform(0.9, 1.1))
                    tint = stained(part, rng.choice(GREY), rng.uniform(0.8, 1.0), y, 0.5)
                    slab(part, frame, (s - 0.36, s + 0.36), (y + 0.004, y + tall - 0.004), (out - 0.2, out), level=FINE, tones=(times(tint, 0.5), tint), inset=0.03, jitter=0.014)
                    y += tall
    front = side_of(box, "north", 0.0)
    spandrels(part, front, entry, (-0.9, 0.0))
    porch = Hole(entry.middle, gate["wide"] + 0.5, 0.0, gate["tall"] + 0.25, entry.spring)
    surround(part, front, entry, 0.26, (-0.5, 0.12), 11, rise=0.5, wet=0.3)
    surround(part, front, porch, 0.36, (-0.1, 0.4), 11, rise=0.5, wet=0.3)
    for hand in (-1, 1):
        for i in range(3):
            a = entry.middle + hand * (0.02 + i * entry.half / 3)
            slab(part, front, sorted((a, a + hand * (entry.half / 3 - 0.015))), (0.06, entry.high), (-0.72, -0.64), "accent", CORE if i == 1 else MIDDLE, ((0.5, 0.42, 0.35), times((0.7, 0.58, 0.46), rng.uniform(0.7, 1.0))))
        for y in (0.6, 1.7):
            slab(part, front, sorted((entry.middle + hand * 0.05, entry.middle + hand * entry.half)), (y, y + 0.1), (-0.65, -0.6), "accent", FINE, ((0.2, 0.18, 0.17), (0.25, 0.22, 0.2)))
    slab(part, front, (entry.middle - entry.half, entry.middle + entry.half), (0.0, entry.high), (-0.8, -0.74), level=CORE, tones=((0.05, 0.05, 0.05), (0.05, 0.05, 0.05)))
    for i in range(3):
        part.box((middle - gate["wide"] * 0.62 - 0.32 * i, -0.04, box[2] - 0.5 - 0.36 * i), (middle + gate["wide"] * 0.62 + 0.32 * i, 0.32 - 0.13 * i, box[2] + 0.1), "body", CORE, rng.choice(GREY), (0.55, 0.95), 0.02)
    half = ((box[1] - box[0]) / 2 - 0.65, (box[3] - box[2]) / 2 - 0.65)
    at = (middle, (box[2] + box[3]) / 2)
    part.box((box[0] + 0.4, high - 0.35, box[2] + 0.4), (box[1] - 0.4, high - 0.12, box[3] - 0.4), "body", CORE, (0.55, 0.53, 0.48))
    hipped(part, half, 0.0, high - 0.1, 0.42, 0.8, 1.35, 0.06, at, 0.34, 0.78)
    for x, z, wide, deep in spec["holes"]:
        fallen_roof(part, at, half, high - 0.1, 0.42, x, z, wide, deep)
    hall = spec["hall"]
    tall = hall["high"]
    limits = {name: ragged(part, tall, [tuple(g) for g in gaps], 0.8, side_of(hall["box"], name).long, 0.15) for name, gaps in hall["broken"].items()}
    lit = {name: [Hole(s, 0.7, tall - 2.2, tall - 0.95, tall - 1.3) for s in rows] for name, rows in hall["lights"].items()}
    block(part, hall["box"], tall, ("north", "west", "east", "south"), 0.64, 1.65, lit, 0.01, 0.7, limits, quoin=0.75, y0=high - 0.2, keep=0.16)
    for name in ("north", "west", "east", "south"):
        frame = side_of(hall["box"], name, 0.01)
        for i, hole in enumerate(lit.get(name, ())):
            great_window(part, frame, hole.middle, hole.low, 0.7, hole.high - hole.low, i % 2 == 0)
        crown(part, frame, tall, 0.34, 0.86, 0.6, 0.34, 0.5, gone=0.35, top=limits.get(name), proud=0.08, cap=False)
        band(part, frame, tall - 0.6, 0.16, 0.12, 1.2, top=limits.get(name))
    a, b, c, d = hall["box"]
    paved(part, (a + 0.6, b - 0.6, c + 0.6, d - 0.6), tall - 0.55, 0.8, share=0.55)
    rubble(part, (a + 2.4, c + 1.9), 1.3, 0.3, 12, (0.35, 0.8), None, tall - 0.55)


def fallen_roof(part, at, half, y, pitch, x, z, wide, deep):
    rng = part.rng
    hand = -1 if z < at[1] else 1
    height = lambda w: y + (half[1] - abs(w - at[1])) * pitch
    corners = []
    count = 9
    for i in range(count):
        turn = math.tau * i / count
        out = rng.uniform(0.7, 1.1)
        corners.append((x + math.cos(turn) * wide / 2 * out, z + math.sin(turn) * deep / 2 * out))
    points = [(u, height(w) + lift, w) for lift in (-0.1, 0.03) for u, w in corners]
    faces = [tuple(range(count)), tuple(range(count, 2 * count))] + [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
    part.solid(points, faces, "body", CORE, (0.05, 0.05, 0.05))
    for i in range(6):
        u = x - wide / 2 + wide * (i + 0.5) / 6
        near, far = z + hand * deep * 0.5 * rng.uniform(0.75, 1.05), z - hand * deep * 0.55 * rng.uniform(0.0, 1.0)
        points = [(u + a, height(w) + up, w) for up in (0.02, 0.13) for w, a in ((near, -0.05), (near, 0.05), (far, 0.05), (far, -0.05))]
        part.solid(points, HEXA, "accent", CORE, times((0.75, 0.62, 0.5), rng.uniform(0.6, 1.0)))


def lodge(part, spec):
    rng = part.rng
    x0, x1, z0, z1 = spec["box"]
    high, gate = spec["high"], spec["gate"]
    entry = Hole((z1 - z0) / 2, gate["wide"], 0.0, gate["tall"])
    top = {"south": ragged(part, high, [(1.2, 3.6, high * 0.55)], 0.7, x1 - x0, 0.1)}
    block(part, spec["box"], high, ("west", "north", "south", "east"), 0.46, 1.1, {"west": [entry]}, 0.012, 0.5, top, quoin=0.62, plinth=0.44, keep=0.2, bare={"east": 0.5, "north": 0.4})
    face = side_of(spec["box"], "west")
    surround(part, face, entry, 0.26, (-0.3, 0.12), rise=0.42)
    slab(part, face, (entry.middle - 0.95, entry.middle + 0.95), (gate["tall"] + 0.34, gate["tall"] + 0.68), (-0.05, 0.1), tones=((0.5, 0.5, 0.46), (0.95, 0.93, 0.86)), inset=0.015)
    for i in range(11):
        s = entry.middle - 0.78 + i * 0.156
        slab(part, face, (s - 0.025, s + 0.025), (gate["tall"] + 0.44, gate["tall"] + 0.44 + rng.uniform(0.09, 0.15)), (0.05, 0.108), "body", FINE, ((0.25, 0.24, 0.22), (0.3, 0.29, 0.26)))
    slab(part, face, (entry.middle - entry.half, entry.middle + entry.half), (0.0, entry.high), (-0.5, -0.42), level=CORE, tones=((0.05, 0.05, 0.05), (0.06, 0.06, 0.05)))
    hipped(part, ((x1 - x0) / 2, (z1 - z0) / 2), 0.22, high + 0.02, 0.5, 0.52, 0.85, 0.07, ((x0 + x1) / 2, (z0 + z1) / 2), 0.85, 0.6)
    fallen_roof(part, ((x0 + x1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, (z1 - z0) / 2), high + 0.02, 0.5, x0 + 2.2, z1 - 1.2, 1.9, 1.6)
    rubble(part, (x0 + 2.4, z1 + 0.7), 1.3, 0.35, 16, (0.3, 0.7))


def castle_houses(part, spec):
    castle_keep(part, spec["keep"])
    lodge(part, spec["lodge"])
    for each in spec["towers"]:
        round_tower(part, each)
    back = spec["back"]
    block(part, back["box"], back["high"], ("east", "west", "south"), 0.6, 1.5, None, 0.012, 0.6, None, quoin=0.75, plinth=0.6, keep=0.16)
    a, b, c, d = back["box"]
    hipped(part, ((b - a) / 2, (d - c) / 2), 0.2, back["high"], 0.5, 0.62, 1.0, 0.06, ((a + b) / 2, (c + d) / 2), 0.5, 0.7)


def castle_ground(part, spec):
    rng = part.rng
    x0, x1, z0, z1 = spec["box"]
    nx, nz = round((x1 - x0) / 1.5), round((z1 - z0) / 1.5)
    at = lambda i, j: (x0 + (x1 - x0) * i / nx, z0 + (z1 - z0) * j / nz)
    patches = [(rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(1.2, 3.0)) for _ in range(13)]
    points, tones = [], []
    for j in range(nz + 1):
        for i in range(nx + 1):
            x, z = at(i, j)
            edge = i in (0, nx) or j in (0, nz)
            points.append((x + (0.0 if edge else rng.uniform(-0.4, 0.4)), 0.02 + (0.0 if edge else rng.uniform(0.0, 0.07)), z + (0.0 if edge else rng.uniform(-0.4, 0.4))))
            green = max([0.0, *(1.0 - math.dist((x, z), p[:2]) / p[2] for p in patches), 0.7 if edge else 0.0])
            tones.append(mixed(times((1.0, 0.92, 0.82), rng.uniform(0.55, 0.95)), times((0.62, 0.86, 0.34), rng.uniform(0.7, 1.0)), green * 1.6))
    row = nx + 1
    faces = [(j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i) for j in range(nz) for i in range(nx)]
    rim = [i for i in range(row)] + [j * row + nx for j in range(1, nz + 1)] + [nz * row + i for i in range(nx - 1, -1, -1)] + [j * row for j in range(nz - 1, 0, -1)]
    start = len(points)
    points += [(points[i][0], -0.3, points[i][2]) for i in rim]
    tones += [(0.3, 0.3, 0.3)] * len(rim)
    count = len(rim)
    faces += [(rim[k], rim[(k + 1) % count], start + (k + 1) % count, start + k) for k in range(count)]
    faces.append(tuple(start + k for k in range(count)))
    part.solid(points, faces, "body", CORE, tones)
    for x, z, reach in patches:
        for _ in range(round(reach * 9)):
            turn, out = rng.uniform(0, 6.28), reach * math.sqrt(rng.random())
            u, w = x + math.cos(turn) * out, z + math.sin(turn) * out
            if x0 < u < x1 and z0 < w < z1:
                tuft(part, (u, 0.03, w), rng.uniform(0.16, 0.36), 2)
    for name, s, wide, high, count in spec["ivy"]["spots"]:
        ivy(part, side_of(spec["ivy"]["box"], name, 0.012), s, 0.1, wide, high, count, 0.16)
    line = spec["path"]
    centre, ring = line["round"][:2], line["round"][2]
    worn = (0.62, 0.6, 0.42)
    part.box((line["x"] - 0.95, 0.0, line["from"] - 0.2), (line["x"] + 0.95, 0.085, centre[1] - ring - 0.5), "accent", CORE, worn)
    part.box((line["x"] - 0.95, 0.0, centre[1] + ring + 0.5), (line["x"] + 0.95, 0.085, line["to"]), "accent", CORE, worn)
    disc(part, centre, ring + 0.7, (0.0, 0.09), worn, 20, "accent")
    spots = []
    z = line["from"]
    while z < line["to"]:
        for i in range(4):
            spots.append((line["x"] - 0.75 + i * 0.5, z, 0.0))
        z += 0.5
    spots = [s for s in spots if math.dist(s[:2], centre) > ring + 0.4]
    for i in range(44):
        for out in (0.0, 0.5):
            turn = math.tau * i / 44
            spots.append((centre[0] + math.cos(turn) * (ring + out), centre[1] + math.sin(turn) * (ring + out), -turn))
    for x, z, turn in spots:
        if rng.random() < 0.2:
            if rng.random() < 0.5:
                tuft(part, (x, 0.05, z), rng.uniform(0.12, 0.24), 2)
            continue
        tint = times(rng.choice(((1.0, 0.92, 0.84), (0.84, 0.78, 0.72), (0.95, 0.8, 0.7))), rng.uniform(0.7, 1.0))
        part.box((x - 0.24, 0.0, z - 0.24), (x + 0.24, 0.12 + rng.uniform(0.0, 0.03), z + 0.24), "accent", MIDDLE, tint, (0.5, 1.0), 0.014, (0.0, turn, 0.0))


def standing(part, frame, thick, top, holes=(), palette=GREY, tint=ASHEN, rise=0.46, run=0.92, low=0.0, faces=(True, True)):
    mass(part, frame, thick, top, 0.45, holes=holes, tint=tint, inner=times(tint, 0.95), low=low)
    if faces[0]:
        courses(part, frame, top, rise, run, y0=low, holes=holes, proud=0.022, joint=0.022, keep=0.3, foot=0.55, palette=palette, deep=0.02)
    if faces[1]:
        back = Flat((frame.start.x + frame.way.x * frame.long, frame.start.z + frame.way.z * frame.long), (frame.start.x, frame.start.z), (-frame.out.x, -frame.out.z))
        back.start = back.start - frame.out * thick
        mirrored = [Hole(frame.long - h.middle, h.half * 2, h.low, h.high, h.spring) for h in holes]
        courses(part, back, (lambda s: top(frame.long - s)) if callable(top) else top, rise, run * 1.15, y0=low, holes=mirrored, proud=0.02, joint=0.022, keep=0.15, foot=0.55, palette=palette, deep=0.02)


def wall(part, spec):
    frame = Flat(spec["from"], spec["to"], SIDES[spec["out"]])
    top = ragged(part, spec["high"], [tuple(g) for g in spec.get("broken", ())], 0.3, frame.long, spec.get("wear", 0.14))
    holes = [Hole(s, wide, low, high, (low + high) / 2) for s, wide, low, high in spec.get("holes", ())]
    standing(part, frame, spec["thick"], top, holes)
    if spec.get("parapet"):
        firm = lambda s: min(top(s + reach) for reach in (-0.3, 0.0, 0.3))
        crown(part, frame, spec["high"], 0.24, 0.55, 0.42, 0.3, 0.42, gone=0.75, top=firm, proud=0.022, cap=False)
    verge(part, frame, 0.2, 0.14, 0.8, holes=holes, share=0.7)
    for hole in holes:
        for i in range(3):
            spot = frame.at(hole.middle + (i - 1) * 0.28, 0.09, 0.2 + 0.06 * i)
            part.boulder(spot, part.rng.uniform(0.2, 0.34), MIDDLE if i == 1 else FINE)


def tumble(part, x, z, reach, high, count, palette=GREY, tint=(0.56, 0.54, 0.49)):
    rng = part.rng
    mound(part, (x, z), reach * 0.74, high * 0.72, 9, tint=tint, flat=0.4)
    for i in range(count):
        out = math.sqrt((i + 0.5) / count) * rng.uniform(0.8, 1.0)
        turn = i * 2.39996 + rng.uniform(-0.25, 0.25)
        big = rng.uniform(0.24, 0.48) * (1.15 - 0.35 * out)
        rest = high * 0.72 * max(0.0, min(1.0, (0.76 - out) / 0.46))
        level = CORE if i % 7 == 0 else MIDDLE if i % 3 == 0 else FINE
        at = (x + math.cos(turn) * out * reach * 0.86, rest + big * 0.12, z + math.sin(turn) * out * reach * 0.86)
        part.boulder(at, big, level, rng.choice(palette))


def fallen_block(part, x, z, turn, long, tall, deep, y=0.0, lean=0.12, tint=None):
    rng = part.rng
    tint = tint or rng.choice(GREY)
    part.box((x - long / 2, y - 0.03, z - deep / 2), (x + long / 2, y + tall, z + deep / 2), "body", CORE, tint, (0.66, 0.96), 0.02, (rng.uniform(-lean, lean), turn, rng.uniform(-lean, lean)))


def portcullis(part, frame, hole, depth):
    rng = part.rng
    bars = 9
    pitch = hole.half * 2 / bars
    for i in range(bars):
        s = hole.middle - hole.half + pitch * (i + 0.5)
        tint = times((0.72, 0.4, 0.22), rng.uniform(0.62, 1.0))
        slab(part, frame, (s - 0.033, s + 0.033), (0.03, hole.high), (depth - 0.033, depth + 0.033), "body", CORE, (tint, tint))
    y = 0.28
    while y < hole.high - 0.12:
        tint = times((0.68, 0.37, 0.2), rng.uniform(0.62, 1.0))
        slab(part, frame, (hole.middle - hole.half, hole.middle + hole.half), (y - 0.028, y + 0.028), (depth - 0.02, depth + 0.05), "body", CORE if y < 2.0 else MIDDLE, (tint, tint))
        y += 0.36


def keep_gate(part, spec):
    box, high, gate = spec["box"], spec["high"], spec["portcullis"]
    x0, x1, z0, z1 = box
    thick = 0.45
    hole = Hole((x1 - x0) / 2, gate["wide"], 0.0, gate["tall"], gate["tall"] - gate["wide"] * 0.42)
    breach = spec["breach"]
    broken = Hole(breach["at"], breach["wide"], breach["low"], breach["high"], (breach["low"] + breach["high"]) / 2)
    slits = [("north", hole.middle + s, gate["tall"] + 0.85, 0.11, 0.62) for s in (-0.7, 0.7)]
    holes = {"north": [hole], "south": [hole], "east": [broken]}
    block(part, box, high, ("north", "south", "east", "west"), 0.46, 0.96, holes, 0.0, thick, quoin=0.5, keep=0.3, proud=0.022, slits=slits)
    front, back = side_of(box, "north"), side_of(box, "south")
    for frame in (front, back):
        spandrels(part, frame, hole, (-thick, 0.0), ASHEN)
        surround(part, frame, hole, 0.3, (-0.2, 0.07), 9, rise=0.46, rust=0.25)
    portcullis(part, front, hole, -0.2)
    for hand in (-1, 1):
        a, b = sorted(((x0 + x1) / 2 + hand * gate["wide"] / 2, (x0 + x1) / 2 + hand * (x1 - x0 - thick) / 2))
        part.box((a, 0.0, z0 + thick - 0.02), (b, gate["tall"], z1 - thick + 0.02), "body", CORE, (0.52, 0.5, 0.46), (0.7, 1.0))
    part.box((x0 + 0.3, gate["tall"] + 0.02, z0 + 0.3), (x1 - 0.3, gate["tall"] + 0.24, z1 - 0.3), "body", CORE, (0.44, 0.42, 0.39), (0.7, 1.0))
    part.box((x0 + 0.25, high - 0.2, z0 + 0.25), (x1 - 0.25, high + 0.03, z1 - 0.25), "body", CORE, ASHEN, (0.8, 1.0), 0.01)
    paved(part, (x0 + 0.42, x1 - 0.42, z0 + 0.42, z1 - 0.42), high + 0.02, 0.5, share=0.7)
    u, w = (x0 + x1) / 2 + 0.45, (z0 + z1) / 2 + 0.15
    part.box((u - 0.24, high + 0.02, w - 0.17), (u + 0.24, high + 0.085, w + 0.17), "body", CORE, (0.05, 0.05, 0.05), (1.0, 1.0))
    for name in ("north", "south", "east", "west"):
        frame = side_of(box, name)
        top = ragged(part, high + 0.8, [tuple(g) for g in spec["parapet"].get(name, ())], 0.3, frame.long, 0.1)
        standing(part, frame, 0.26, lambda s, top=top: max(high, top(s)), low=high, faces=(True, False), rise=0.4, run=0.7)
    verge(part, front, 0.18, 0.13, 0.7, holes=[Hole(hole.middle, gate["wide"] + 0.3, 0.0, 9.0)])
    paved(part, ((x0 + x1) / 2 - gate["wide"] / 2, (x0 + x1) / 2 + gate["wide"] / 2, z0 - 0.3, z1 + 0.2), 0.055, 0.55, (0.55, 0.8), 0.85)


def sliced_tower(part, spec):
    rng = part.rng
    at, reach, high = spec["at"], spec["across"] / 2, spec["high"]
    thick = 0.3
    drum = Drum(at, reach, 0.0)
    turned = lambda degrees: degrees / 360 * drum.long
    lip = ragged(part, 0.0, [], 0.28, drum.long, 0.14)
    missing = ragged(part, 0.0, [], 0.22, drum.long, 0.55)
    first, last = (turned(v) for v in spec["missing"])

    def top(s):
        s %= drum.long
        here = high - spec["slice"] * (1.0 + math.sin(s / reach)) / 2 + lip(s)
        if first < s < last:
            share = abs((s - (first + last) / 2) / ((last - first) / 2))
            here = min(here, high - spec["slice"] - 0.9 + (spec["slice"] * 0.5) * share ** 3 + missing(s))
        return here

    door = spec["door"]
    entry = Hole(turned(door["turn"]), door["wide"], 0.0, door["tall"], door["tall"] - door["wide"] * 0.4)
    breaks = [Hole(turned(turn), 0.28, high * share, high * share + 0.34, high * share + 0.17) for turn, share in spec["holes"]]
    slits = [(turned(turn), high * share) for turn, share in spec["slits"]]
    around = [entry, *breaks, *(about_slit(s, y, 0.1, 0.55) for s, y in slits)]
    mass(part, drum, thick, top, 0.4, holes=[entry, *breaks], tint=ASHEN, inner=(0.66, 0.64, 0.59))
    courses(part, drum, top, 0.44, 0.82, y0=0.4, holes=around, proud=0.022, joint=0.022, keep=0.3, foot=0.55, deep=0.02)
    courses(part, Drum(at, reach + 0.07, 0.0), 0.4, 0.4, 0.95, holes=[Hole(entry.middle, entry.half * 2 + 0.3, 0.0, 9.0)], proud=0.035, joint=0.03, keep=0.8, deep=0.09, foot=0.55)
    for s, y in slits:
        slit(part, drum, s, y, 0.1, 0.55)
    surround(part, drum, entry, 0.2, (-0.14, 0.05), 7, rise=0.4, wet=0.3)
    for i in range(5):
        a = entry.middle - entry.half + entry.half * 0.4 * i
        tint = times(BRONZE, rng.uniform(0.75, 1.0))
        slab(part, drum, (a + 0.008, a + entry.half * 0.4 - 0.008), (0.02, door["tall"] - 0.02 - abs(i - 2) * 0.08), (-0.2, -0.1), "body", CORE, (tint, tint))
    for y in (door["tall"] * 0.22, door["tall"] * 0.68):
        slab(part, drum, (entry.middle - entry.half + 0.03, entry.middle + entry.half - 0.03), (y, y + 0.08), (-0.11, -0.07), "body", MIDDLE, (times(BRONZE, 0.55), times(BRONZE, 0.62)))
    inner = reach - thick
    floor = high - spec["slice"] - 0.9
    disc(part, at, inner + 0.08, (floor - 0.2, floor), (0.6, 0.55, 0.47), 16)
    disc(part, at, inner + 0.08, (-0.02, 0.05), (0.42, 0.4, 0.36), 16)
    roof = high - 1.18
    for offset in (-0.66, -0.36, -0.06):
        half = math.sqrt(max(0.0, (inner + 0.12) ** 2 - offset ** 2))
        x = at[0] + offset * inner / 0.8
        timbered(part, (x - 0.075, roof - 0.17, at[1] - half), (x + 0.075, roof, at[1] + half), CORE, 0.85)
    z = at[1] - inner * 0.78
    while z < at[1] + inner * 0.78:
        deep = rng.uniform(0.17, 0.23)
        span = math.sqrt(max(0.0, (inner + 0.06) ** 2 - (z + deep / 2 - at[1]) ** 2))
        timbered(part, (at[0] - span, roof, z + 0.008), (at[0] + rng.uniform(-0.1, 0.28), roof + 0.05, z + deep - 0.008), CORE, 1.0)
        z += deep
    for i in range(7):
        turn = turned(spec["missing"][0]) / reach + 0.2 * i
        u, w = at[0] + math.sin(turn) * inner * 0.6, at[1] - math.cos(turn) * inner * 0.6
        part.boulder((u, floor + 0.08, w), rng.uniform(0.18, 0.32), MIDDLE if i % 2 else FINE)
    verge(part, Drum(at, reach + 0.07, 0.0), 0.12, 0.16, 0.6, holes=[Hole(entry.middle, entry.half * 2 + 0.4, 0.0, 9.0)])
    for turn, y, wide, tall, count in spec["ivy"]:
        ivy(part, drum, turned(turn), y, wide, tall, count, 0.09)


def burnt_ring(part, spec):
    rng = part.rng
    at, reach, high = spec["at"], spec["across"] / 2, spec["high"]
    drum = Drum(at, reach, 0.0)
    south = 0.75 * drum.long
    top = ragged(part, high, [(south - 0.95, south + 0.95, 0.18)], 0.45, drum.long, 0.4)
    standing(part, drum, 0.34, lambda s: top(s % drum.long), palette=SCORCHED, tint=(0.44, 0.41, 0.39), rise=0.46, run=0.78, faces=(True, False))
    disc(part, at, reach - 0.3, (-0.02, 0.06), (0.2, 0.19, 0.18), 14)
    for i in range(9):
        turn, out = rng.uniform(0, 6.28), reach * 0.55 * math.sqrt(rng.random())
        part.boulder((at[0] + math.cos(turn) * out, 0.1, at[1] + math.sin(turn) * out), rng.uniform(0.2, 0.34), MIDDLE if i % 3 == 0 else FINE, rng.choice(SCORCHED))
    for x, z, size in spec["spilled"]:
        part.boulder((x, size * 0.22, z), size, CORE if size > 0.36 else MIDDLE, rng.choice(SCORCHED))


def fortress(part, spec):
    rng = part.rng
    x0, x1, z0, z1 = spec["yard"]
    part.box((x0, -0.2, z0), (x1, 0.025, z1), "body", CORE, (0.54, 0.52, 0.47), (0.7, 1.0))
    size = 0.56
    for i in range(int((x1 - x0) / size)):
        for j in range(int((z1 - z0) / size)):
            x, z = x0 + size * i, z0 + size * j
            tint = stained(part, rng.choice(GREY), rng.uniform(0.62, 0.86), 9.0, 0.5)
            part.box((x + 0.012, -0.02, z + 0.012), (x + size - 0.012, 0.045 + rng.uniform(0.0, 0.012), z + size - 0.012), "body", MIDDLE if (i + j) % 2 else FINE, tint, (0.7, 1.0), 0.004)
    keep_gate(part, spec["gatehouse"])
    for run in spec["walls"]:
        wall(part, run)
    sliced_tower(part, spec["tower"])
    burnt_ring(part, spec["ring"])
    for x, z, reach, high, count in spec["heaps"]:
        tumble(part, x, z, reach, high, count)
    for x, z, turn, long, tall, deep, y in spec["blocks"]:
        fallen_block(part, x, z, turn, long, tall, deep, y)
    for _ in range(30):
        tuft(part, (rng.uniform(x0, x1), 0.04, rng.uniform(z0, z1)), rng.uniform(0.14, 0.3), 2)
    for _ in range(36):
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        part.box((x - 0.045, 0.045, z - 0.03), (x + 0.045, 0.062, z + 0.03), "trim", FINE, times(rng.choice(GRASS), 0.85), (0.8, 1.0), 0.008, (0.0, rng.uniform(0, 6.28), 0.0))
    for _ in range(22):
        x, z, turn, long = rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(0, 6.28), rng.uniform(0.2, 0.5)
        timbered(part, (x - long / 2, 0.045, z - 0.014), (x + long / 2, 0.075, z + 0.014), FINE, 0.8, 0.0, (0.0, turn, 0.0))


def pointed_tip(part, x, z, y0, y1, radius, level=MIDDLE, tone=0.72):
    tint = times((0.52, 0.4, 0.29), tone)
    tip = y1 + radius * 1.4
    r = radius * 0.88
    ring = [(x + r * math.cos(a), y0, z + r * math.sin(a)) for a in (0.0, 2.094, 4.189)]
    pts = ring + [(x, tip, z)]
    faces = [(0, 1, 3), (1, 2, 3), (2, 0, 3), (2, 1, 0)]
    part.solid(pts, faces, "accent", level, tint)


def pointed_log(part, x, z, y0, y1, radius, level=MIDDLE, tone=0.72):
    tint = times((0.52, 0.4, 0.29), part.rng.uniform(0.8, 1.08) * tone)
    tip = y1 + radius * 1.4
    ring0 = [(x + radius * math.cos(a), y0, z + radius * math.sin(a)) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
    ring1 = [(x + radius * math.cos(a), y1, z + radius * math.sin(a)) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
    pts = ring0 + ring1 + [(x, tip, z)]
    faces = [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)]
    faces += [(6 + i, 6 + (i + 1) % 6, 12) for i in range(6)]
    faces.append((5, 4, 3, 2, 1, 0))
    part.solid(pts, faces, "accent", level, tint)


def rough_roof(part, half_x, half_z, y_front, y_back, overhang=0.45, boards=7, level_boards=MIDDLE):
    rng = part.rng
    x0, x1 = -half_x - overhang, half_x + overhang
    z0, z1 = -half_z - overhang, half_z + overhang
    t = 0.12
    pts = [(x0, y_front - t, z0), (x1, y_front - t, z0), (x1, y_back - t, z1), (x0, y_back - t, z1),
           (x0, y_front, z0), (x1, y_front, z0), (x1, y_back, z1), (x0, y_back, z1)]
    faces = ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))
    part.solid(pts, faces, "trim", CORE, (0.38, 0.3, 0.23))
    step = (x1 - x0) / boards
    for i in range(boards):
        bx0 = x0 + i * step + 0.015
        bx1 = x0 + (i + 1) * step - 0.015
        dy0, dy1 = rng.uniform(-0.025, 0.03), rng.uniform(-0.025, 0.03)
        bt = 0.06
        bpts = [(bx0, y_front + dy0, z0 - rng.uniform(0.0, 0.08)), (bx1, y_front + dy0, z0 - rng.uniform(0.0, 0.08)),
                (bx1, y_back + dy1, z1 + rng.uniform(0.0, 0.08)), (bx0, y_back + dy1, z1 + rng.uniform(0.0, 0.08)),
                (bx0, y_front + dy0 + bt, z0), (bx1, y_front + dy0 + bt, z0),
                (bx1, y_back + dy1 + bt, z1), (bx0, y_back + dy1 + bt, z1)]
        tint = times((0.46, 0.36, 0.27), rng.uniform(0.75, 1.08))
        part.solid(bpts, faces, "trim", level_boards, tint)


def timber_gatehouse(part, spec):
    rng = part.rng
    half_x, half_z, high = spec["wide"] / 2, spec["across"] / 2, spec["high"]
    door = spec["door"]
    t_half, t_high = spec["tower_across"] / 2, spec["tower_high"]
    sides = {
        "north": ((-half_x, -half_z), (half_x, -half_z), (0, -1)),
        "east": ((half_x, -half_z), (half_x, half_z), (1, 0)),
        "south": ((half_x, half_z), (-half_x, half_z), (0, 1)),
        "west": ((-half_x, half_z), (-half_x, -half_z), (-1, 0)),
    }
    for name, (start, end, out) in sides.items():
        frame = Flat(start, end, out)
        holes = [Hole(frame.long / 2, door["wide"], 0.0, door["tall"])] if name in ("north", "south") else []
        mass(part, frame, 0.44, high, 2.2, holes=holes, tint=(0.44, 0.34, 0.24), inner=(0.38, 0.3, 0.22), level=CORE)
        count = max(4, round(frame.long / 0.46))
        step = frame.long / count
        for i in range(count):
            s = (i + 0.5) * step
            if any(abs(s - h.middle) < h.half + 0.16 for h in holes):
                continue
            p = frame.at(s, 0.0, 0.12)
            top = high + 0.45 + rng.uniform(-0.18, 0.26)
            pointed_log(part, p[0], p[2], 0.0, top, 0.21, level=FINE, tone=0.82)
            pointed_tip(part, p[0], p[2], high - 0.04, top, 0.21, level=MIDDLE, tone=0.82)
        if name in ("east", "west"):
            for s in (1.3, frame.long - 1.3):
                slab(part, frame, (s - 0.14, s + 0.14), (1.35, 2.05), (-0.42, 0.28), "body", FINE, ((0.16, 0.12, 0.1), (0.2, 0.16, 0.13)))
        if name in ("north", "south"):
            hw = door["wide"] / 2
            mid = frame.long / 2
            for hand in (-1, 1):
                p = frame.at(mid + hand * (hw + 0.18), 0.0, 0.12)
                pointed_log(part, p[0], p[2], 0.0, high + 0.55, 0.24, level=MIDDLE, tone=0.72)
            slab(part, frame, (mid - hw - 0.28, mid + hw + 0.28), (door["tall"], door["tall"] + 0.3), (-0.46, 0.26), "accent", MIDDLE, ((0.38, 0.29, 0.21), (0.48, 0.37, 0.26)))
    part.box((-half_x - 0.05, high - 0.18, -half_z - 0.05), (half_x + 0.05, high + 0.06, half_z + 0.05), "accent", CORE, (0.44, 0.34, 0.24))
    rail_y = high + 1.05
    eave_y = t_high - 0.55
    roof_front = eave_y + 0.55
    roof_back = eave_y - 0.08
    for x in (-t_half, t_half):
        for z, post_top in ((-t_half, roof_front - 0.04), (t_half, roof_back - 0.04)):
            part.box((x - 0.15, high, z - 0.15), (x + 0.15, post_top, z + 0.15), "accent", CORE, (0.38, 0.29, 0.21))
            part.box((x - 0.18, high, z - 0.18), (x + 0.18, rail_y, z + 0.18), "accent", MIDDLE, (0.42, 0.32, 0.23))
    t_sides = {
        "north": ((-t_half, -t_half), (t_half, -t_half), (0, -1)),
        "east": ((t_half, -t_half), (t_half, t_half), (1, 0)),
        "south": ((t_half, t_half), (-t_half, t_half), (0, 1)),
        "west": ((-t_half, t_half), (-t_half, -t_half), (-1, 0)),
    }
    for start, end, out in t_sides.values():
        frame = Flat(start, end, out)
        slab(part, frame, (0.14, frame.long - 0.14), (high + 0.04, rail_y), (-0.12, 0.12), "accent", CORE, ((0.44, 0.34, 0.24), (0.52, 0.4, 0.29)))
        for b in (0.32, 0.68):
            slab(part, frame, (0.12, frame.long - 0.12), (high + b - 0.08, high + b + 0.08), (0.06, 0.16), "accent", MIDDLE, ((0.4, 0.3, 0.22), (0.48, 0.37, 0.27)))
        slab(part, frame, (0.0, frame.long), (rail_y - 0.08, rail_y + 0.08), (-0.16, 0.18), "accent", MIDDLE, ((0.38, 0.28, 0.2), (0.46, 0.35, 0.25)))
    rough_roof(part, t_half, t_half, eave_y + 0.55, eave_y - 0.08, overhang=0.55, boards=9, level_boards=FINE)


def pontoon_guardroom(part, spec):
    rng = part.rng
    half_x, half_z, high = spec["across"] / 2, spec["deep"] / 2, spec["high"]
    deck_y = 0.54
    door = spec["door"]
    for log_x in (-half_x - 0.18, -half_x * 0.42, half_x * 0.42, half_x + 0.18):
        r = 0.22
        ring_a = [(log_x + r * math.cos(a), r + r * math.sin(a), -half_z - 0.72) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
        ring_b = [(log_x + r * math.cos(a), r + r * math.sin(a), half_z + 0.72) for a in (0.0, 1.05, 2.09, 3.14, 4.19, 5.24)]
        faces = [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)] + [(0, 1, 2, 3, 4, 5), (11, 10, 9, 8, 7, 6)]
        part.solid(ring_a + ring_b, faces, "accent", MIDDLE, times((0.42, 0.33, 0.24), rng.uniform(0.82, 1.05)))
    for z in (-half_z - 0.2, 0.0, half_z + 0.2):
        part.box((-half_x - 0.38, deck_y - 0.14, z - 0.12), (half_x + 0.38, deck_y, z + 0.12), "accent", MIDDLE, (0.36, 0.28, 0.2))
    part.box((-half_x - 0.3, deck_y - 0.08, -half_z - 0.34), (half_x + 0.3, deck_y, half_z + 0.34), "accent", CORE, (0.4, 0.32, 0.24))
    y_front, y_back = high, high - 0.62
    sides = {
        "north": ((-half_x, -half_z), (half_x, -half_z), (0, -1), y_front, y_front),
        "east": ((half_x, -half_z), (half_x, half_z), (1, 0), y_front, y_back),
        "south": ((half_x, half_z), (-half_x, half_z), (0, 1), y_back, y_back),
        "west": ((-half_x, half_z), (-half_x, -half_z), (-1, 0), y_back, y_front),
    }
    for name, (start, end, out, ya, yb) in sides.items():
        frame = Flat(start, end, out)
        holes = [Hole(frame.long / 2, door["wide"], deck_y, deck_y + door["tall"])] if name == "north" else []
        top_fn = lambda s, ya=ya, yb=yb, L=frame.long: ya + (yb - ya) * (s / L)
        mass(part, frame, 0.26, min(ya, yb), 2.0, holes=holes, low=deck_y, tint=(0.42, 0.34, 0.26), inner=(0.35, 0.29, 0.22), level=CORE)
        rows = 7
        for row in range(rows):
            f0, f1 = row / rows, (row + 1) / rows
            y_lo = deck_y + (min(ya, yb) - deck_y) * f0
            y_hi = deck_y + (min(ya, yb) - deck_y) * f1 - rng.uniform(0.018, 0.04)
            spans = [(0.0, frame.long)]
            for hole in holes:
                spans = clear(spans, hole, y_lo, y_hi)
            for a, b in spans:
                tint = times((0.46, 0.36, 0.27), rng.uniform(0.7, 1.06))
                warp = rng.uniform(-0.02, 0.045)
                slab(part, frame, (a, b), (y_lo, y_hi), (-0.01, 0.055 + warp), "accent", FINE, (times(tint, 0.76), tint))
        if name in ("east", "west"):
            pts = [frame.at(0.0, min(ya, yb), -0.24), frame.at(frame.long, min(ya, yb), -0.24), frame.at(frame.long if yb > ya else 0.0, max(ya, yb), -0.24),
                   frame.at(0.0, min(ya, yb), 0.05), frame.at(frame.long, min(ya, yb), 0.05), frame.at(frame.long if yb > ya else 0.0, max(ya, yb), 0.05)]
            part.solid(pts, ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "accent", CORE, (0.42, 0.34, 0.26))
        if name != "north":
            ps = rng.uniform(0.6, frame.long - 1.2)
            py = rng.uniform(deck_y + 0.4, min(ya, yb) - 0.65)
            slab(part, frame, (ps, ps + 0.85), (py, py + 0.45), (0.04, 0.095), "trim", FINE, ((0.34, 0.27, 0.2), (0.4, 0.32, 0.24)))
        if name == "north":
            hw = door["wide"] / 2
            mid = frame.long / 2
            for hand in (-1, 1):
                slab(part, frame, sorted((mid + hand * hw, mid + hand * (hw + 0.16))), (deck_y, deck_y + door["tall"] + 0.12), (-0.28, 0.09), "accent", CORE, ((0.35, 0.27, 0.2), (0.43, 0.34, 0.25)))
            slab(part, frame, (mid - hw - 0.16, mid + hw + 0.16), (deck_y + door["tall"], deck_y + door["tall"] + 0.16), (-0.28, 0.11), "accent", CORE, ((0.35, 0.27, 0.2), (0.43, 0.34, 0.25)))
            _ = top_fn
    rough_roof(part, half_x, half_z, y_front + 0.08, y_back + 0.02, overhang=0.45, boards=8, level_boards=FINE)


def squat_fortress(part, spec):
    half = spec["across"] / 2
    high = spec["high"]
    base_h = 1.65
    batter = 0.24
    door = spec["door"]
    sides = {
        "north": ((-half, -half), (half, -half), (0, -1)),
        "east": ((half, -half), (half, half), (1, 0)),
        "south": ((half, half), (-half, half), (0, 1)),
        "west": ((-half, half), (-half, -half), (-1, 0)),
    }
    for name, (start, end, out) in sides.items():
        frame = Flat(start, end, out, 0.02)
        holes = [Hole(half, door["wide"], 0.0, door["tall"])] if name == "north" else []
        mass(part, frame, 0.72, high, frame.long + 1.0, holes=holes, tint=(0.54, 0.52, 0.49), inner=(0.46, 0.45, 0.42), level=CORE)
        courses(part, frame, high - 0.22, 0.38, 0.85, 0.38, frame.long - 0.38, base_h, holes, proud=0.055, joint=0.03, foot=0.4, keep=0.55, wet=0.75)
        slope = Flat((start[0] + out[0] * base_h * batter, start[1] + out[1] * base_h * batter),
                     (end[0] + out[0] * base_h * batter, end[1] + out[1] * base_h * batter), out, batter)
        skirt_holes = [Hole(half, door["wide"] + 0.65, 0.0, base_h + 0.1)] if name == "north" else []
        mass(part, slope, 0.45, base_h, slope.long + 1.0, holes=skirt_holes, tint=(0.48, 0.47, 0.43), inner=(0.42, 0.41, 0.38), level=CORE)
        courses(part, slope, base_h, 0.38, 0.88, -0.1, slope.long + 0.1, 0.0, skirt_holes, proud=0.05, joint=0.032, foot=0.7, keep=0.6, wet=0.9)
        band(part, frame, high - 0.24, 0.24, 0.18, 0.92, -0.12, frame.long + 0.12)
        slab(part, frame, (0.0, frame.long), (high - 0.02, high + 0.44), (-0.56, 0.03), "body", CORE, ((0.5, 0.49, 0.46), (0.58, 0.57, 0.54)))
        crown(part, frame, high, 0.56, 1.05, 0.55, 0.42, 0.76, -0.04, frame.long + 0.04, gone=0.08, cap=True, proud=0.04, level=MIDDLE)
        slit_spots = (1.6, frame.long - 1.6) if name == "north" else (1.8, frame.long / 2, frame.long - 1.8)
        for s in slit_spots:
            slit(part, frame, s, 2.85, 0.22, 1.05, back_level=MIDDLE)
        if name == "north":
            hw = door["wide"] / 2
            for hand in (-1, 1):
                slab(part, frame, sorted((half + hand * hw, half + hand * (hw + 0.34))), (0.0, door["tall"] + 0.08), (-0.52, 0.22), "body", MIDDLE, ((0.5, 0.49, 0.46), (0.64, 0.62, 0.58)))
            slab(part, frame, (half - hw - 0.46, half + hw + 0.46), (door["tall"], door["tall"] + 0.58), (-0.52, 0.26), "body", MIDDLE, ((0.52, 0.5, 0.47), (0.68, 0.66, 0.61)))
            slab(part, frame, (half - hw - 0.28, half + hw + 0.28), (door["tall"] + 0.1, door["tall"] + 0.48), (0.24, 0.3), "body", FINE, ((0.44, 0.43, 0.4), (0.58, 0.56, 0.52)))
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        corner(part, (x * half, z * half), ((x, 0), (0, z)), high - 0.24, 0.38, 0.66, 0.36, 0.075, base_h, 0.02)
    paved(part, (-half + 0.45, half - 0.45, -half + 0.45, half - 0.45), high - 0.08, 0.95, (0.55, 0.85), 0.75, MIDDLE)
    part.box((-half + 0.4, high - 0.22, -half + 0.4), (half - 0.4, high - 0.08, half - 0.4), "body", CORE, (0.48, 0.47, 0.44))
    part.box((-1.0, -0.02, -half - 0.85), (1.0, 0.06, -half + 0.1), "body", CORE, (0.62, 0.6, 0.56))


def tent_aframe(part, cx, cz, wide, deep, eave, ridge, yaw=0.0, tone=(0.76, 0.7, 0.58), patched=False, level=CORE):
    rng = part.rng
    hw, hd = wide / 2, deep / 2
    rot = Euler((0.0, yaw, 0.0)).to_matrix()
    def pt(x, y, z):
        p = rot @ Vector((x, y, z))
        return (cx + p.x, y, cz + p.z)
    t = 0.08
    segs = 3 if patched else 1
    for sx in (-1, 1):
        a, b = sorted((sx * hw, sx * (hw - t)))
        part.solid([pt(a, 0.0, -hd), pt(b, 0.0, -hd), pt(b, 0.0, hd), pt(a, 0.0, hd),
                    pt(a, eave, -hd), pt(b, eave, -hd), pt(b, eave, hd), pt(a, eave, hd)], HEXA, "trim", level, tone)
        xe0, xe1 = sorted((sx * (hw + 0.04), sx * (hw - t)))
        xr0, xr1 = sorted((sx * 0.04, 0.0))
        for i in range(segs):
            za = -hd - 0.05 + (deep + 0.1) * (i / segs)
            zb = -hd - 0.05 + (deep + 0.1) * ((i + 1) / segs)
            seg_tone = times(tone, rng.uniform(0.76, 1.08)) if patched else tone
            part.solid([
                pt(xe0, eave - 0.04, za), pt(xe1, eave - 0.04, za),
                pt(xe1, eave - 0.04, zb), pt(xe0, eave - 0.04, zb),
                pt(xr0, ridge + 0.04, za), pt(xr1, ridge - t, za),
                pt(xr1, ridge - t, zb), pt(xr0, ridge + 0.04, zb),
            ], HEXA, "trim", level, seg_tone)
    part.solid([pt(-hw, 0.0, hd - t), pt(hw, 0.0, hd - t), pt(hw, 0.0, hd), pt(-hw, 0.0, hd),
                pt(-hw, eave, hd - t), pt(hw, eave, hd - t), pt(hw, eave, hd), pt(-hw, eave, hd)], HEXA, "trim", level, tone)
    part.solid([pt(-hw, eave, hd - t), pt(hw, eave, hd - t), pt(0.0, ridge, hd - t),
                pt(-hw, eave, hd), pt(hw, eave, hd), pt(0.0, ridge, hd)],
               ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "trim", level, tone)
    for sx in (-1, 1):
        a, b = sorted((sx * hw * 0.96, sx * hw * 0.34))
        part.solid([pt(a, 0.0, -hd), pt(b, 0.0, -hd), pt(b, 0.0, -hd + t), pt(a, 0.0, -hd + t),
                    pt(a, eave, -hd), pt(b, eave, -hd), pt(b, eave, -hd + t), pt(a, eave, -hd + t)], HEXA, "trim", MIDDLE, times(tone, 0.88))
    for pz in (-hd - 0.1, hd + 0.1):
        p0 = pt(0.0, 0.0, pz)
        part.box((p0[0] - 0.07, 0.0, p0[2] - 0.07), (p0[0] + 0.07, ridge + 0.32, p0[2] + 0.07), "accent", MIDDLE, (0.44, 0.33, 0.22))


def tent_round(part, cx, cz, radius, eave, peak, tone=(0.56, 0.45, 0.34), level=CORE):
    sides = 8
    r_top = 0.28
    t = 0.08
    for i in range(sides):
        a0, a1 = math.tau * i / sides, math.tau * ((i + 1) % sides) / sides
        c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        if i != 6:
            r0_out, r0_in = radius, radius - t
            r1_out, r1_in = radius * 0.96, radius * 0.96 - t
            part.solid([
                (cx + r0_out * c0, 0.0, cz + r0_out * s0), (cx + r0_out * c1, 0.0, cz + r0_out * s1),
                (cx + r0_in * c1, 0.0, cz + r0_in * s1), (cx + r0_in * c0, 0.0, cz + r0_in * s0),
                (cx + r1_out * c0, eave, cz + r1_out * s0), (cx + r1_out * c1, eave, cz + r1_out * s1),
                (cx + r1_in * c1, eave, cz + r1_in * s1), (cx + r1_in * c0, eave, cz + r1_in * s0),
            ], HEXA, "trim", level, tone)
        re_out, re_in = radius * 0.96, radius * 0.96 - t
        rt_out, rt_in = r_top, max(0.08, r_top - t)
        part.solid([
            (cx + re_out * c0, eave, cz + re_out * s0), (cx + re_out * c1, eave, cz + re_out * s1),
            (cx + re_in * c1, eave, cz + re_in * s1), (cx + re_in * c0, eave, cz + re_in * s0),
            (cx + rt_out * c0, peak, cz + rt_out * s0), (cx + rt_out * c1, peak, cz + rt_out * s1),
            (cx + rt_in * c1, peak, cz + rt_in * s1), (cx + rt_in * c0, peak, cz + rt_in * s0),
        ], HEXA, "trim", level, tone)
    for i in range(4):
        a = math.tau * i / 4 + 0.35
        px, pz = cx + r_top * 0.85 * math.cos(a), cz + r_top * 0.85 * math.sin(a)
        part.box((px - 0.05, peak - 0.3, pz - 0.05), (px + 0.05, peak + 0.45, pz + 0.05), "accent", FINE, (0.4, 0.3, 0.2))


def crude_camp(part, spec):
    rng = part.rng
    hw, hd = spec["across"] / 2, spec["deep"] / 2
    high = spec["high"]
    walls = (
        ((-hw, hd - 0.12), (-hw, -hd * 0.68), (-1, 0), high * 0.78),
        ((hw, -hd * 0.68), (hw, hd - 0.12), (1, 0), high * 0.78),
        ((hw + 0.08, hd + 0.12), (-hw - 0.08, hd + 0.12), (0, 1), high * 0.92),
    )
    for start, end, out, wh in walls:
        frame = Flat(start, end, out, 0.14)
        mass(part, frame, 0.56, wh, frame.long + 1.0, tint=(0.45, 0.44, 0.4), inner=(0.38, 0.37, 0.34), level=CORE)
        courses(part, frame, wh, 0.34, 0.72, -0.04, frame.long + 0.04, 0.0, (), proud=0.08, joint=0.04, foot=0.6, keep=0.72, wet=0.9)
    for i in range(7):
        rx = -hw + 2 * hw * (i + 0.5) / 7 + rng.uniform(-0.08, 0.08)
        rad = rng.uniform(0.06, 0.085)
        ring_a = [(rx + rad * math.cos(a), high * 0.62 + rad * math.sin(a), -hd - rng.uniform(0.22, 0.45)) for a in (0.0, 1.26, 2.51, 3.77, 5.03)]
        ring_b = [(rx + rad * math.cos(a), high + 0.02 + rad * math.sin(a), hd + rng.uniform(0.18, 0.36)) for a in (0.0, 1.26, 2.51, 3.77, 5.03)]
        faces = [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)] + [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)]
        part.solid(ring_a + ring_b, faces, "accent", MIDDLE, times((0.36, 0.27, 0.19), rng.uniform(0.82, 1.1)))
    for cz, cy in ((-hd * 0.55, high * 0.72), (0.0, high * 0.88), (hd * 0.55, high * 1.02)):
        rad = 0.06
        ring_a = [(-hw - 0.35, cy + rad * math.sin(a), cz + rad * math.cos(a)) for a in (0.0, 1.57, 3.14, 4.71)]
        ring_b = [(hw + 0.35, cy + rad * math.sin(a), cz + rad * math.cos(a)) for a in (0.0, 1.57, 3.14, 4.71)]
        faces = [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)] + [(0, 1, 2, 3), (7, 6, 5, 4)]
        part.solid(ring_a + ring_b, faces, "accent", MIDDLE, (0.34, 0.26, 0.18))
    part.solid([
        (-hw - 0.16, high * 0.68, -hd - 0.02), (hw + 0.16, high * 0.68, -hd - 0.02),
        (hw + 0.2, high + 0.04, hd + 0.2), (-hw - 0.2, high + 0.04, hd + 0.2),
        (-hw - 0.12, high * 0.68 + 0.16, -hd + 0.1), (hw + 0.12, high * 0.68 + 0.16, -hd + 0.1),
        (hw + 0.16, high + 0.22, hd + 0.14), (-hw - 0.16, high + 0.22, hd + 0.14),
    ], HEXA, "trim", CORE, (0.64, 0.56, 0.39))
    for f_lo, f_hi, lift in ((0.0, 0.58, 0.0), (0.44, 1.04, 0.1)):
        clumps = 8
        step = (2 * hw + 0.6) / clumps
        for i in range(clumps):
            x0 = -hw - 0.3 + i * step + rng.uniform(-0.07, 0.07)
            x1 = x0 + step * rng.uniform(0.85, 1.25)
            z0 = -hd - 0.42 + (2 * hd + 0.8) * f_lo + rng.uniform(-0.22, 0.16)
            z1 = -hd - 0.3 + (2 * hd + 0.72) * f_hi + rng.uniform(-0.14, 0.22)
            t0 = (z0 + hd) / (2 * hd)
            t1 = (z1 + hd) / (2 * hd)
            y0 = high * 0.68 + (high + 0.06 - high * 0.68) * t0 + lift + rng.uniform(-0.04, 0.05)
            y1 = high * 0.68 + (high + 0.06 - high * 0.68) * t1 + lift + rng.uniform(-0.04, 0.06)
            th0 = rng.uniform(0.18, 0.3)
            th1 = rng.uniform(0.14, 0.24)
            tint = times((0.68, 0.59, 0.42), rng.uniform(0.74, 1.12))
            part.solid([
                (x0, y0, z0), (x1, y0 + rng.uniform(-0.04, 0.04), z0 + rng.uniform(-0.14, 0.14)),
                (x1 - 0.06, y1, z1), (x0 + 0.06, y1 + rng.uniform(-0.04, 0.04), z1 + rng.uniform(-0.1, 0.1)),
                (x0 + 0.09, y0 + th0, z0 + 0.16), (x1 - 0.09, y0 + th0, z0 + 0.16),
                (x1 - 0.12, y1 + th1, z1 - 0.08), (x0 + 0.12, y1 + th1, z1 - 0.08),
            ], HEXA, "trim", MIDDLE, tint)
    for i in range(7):
        a = math.tau * i / 7
        part.boulder((math.cos(a) * 0.45, 0.08, -0.35 + math.sin(a) * 0.45), 0.16, FINE, (0.42, 0.41, 0.39), flat=0.55)


def bandit_hilltop(part, spec):
    rng = part.rng
    hx, hz = -2.4, 1.8
    eave, ridge = 1.92, 2.88
    part.box((hx - 1.42, 0.0, hz - 1.28), (hx + 1.42, eave, hz + 1.28), "accent", CORE, (0.36, 0.32, 0.22))
    for sz in (-1, 1):
        z0 = hz + sz * 1.28
        z1 = hz + sz * 1.12
        za, zb = sorted((z0, z1))
        part.solid([
            (hx - 1.44, eave, za), (hx + 1.44, eave, za), (hx, ridge, za),
            (hx - 1.44, eave, zb), (hx + 1.44, eave, zb), (hx, ridge, zb),
        ], ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "accent", CORE, (0.34, 0.29, 0.2))
    for sx in (-1, 1):
        xe0, xe1 = sorted((hx + sx * 1.72, hx + sx * 1.56))
        xr0, xr1 = sorted((hx + sx * 0.05, hx))
        part.solid([
            (xe0, eave - 0.14, hz - 1.55), (xe1, eave - 0.14, hz - 1.55),
            (xe1, eave - 0.14, hz + 1.55), (xe0, eave - 0.14, hz + 1.55),
            (xr0, ridge + 0.08, hz - 1.55), (xr1, ridge - 0.06, hz - 1.55),
            (xr1, ridge - 0.06, hz + 1.55), (xr0, ridge + 0.08, hz + 1.55),
        ], HEXA, "accent", CORE, (0.31, 0.26, 0.18))
    for row in range(6):
        y0 = 0.06 + row * 0.3
        tint = mixed((0.4, 0.31, 0.22), (0.28, 0.4, 0.21), rng.uniform(0.15, 0.55))
        part.box((hx - 1.52, y0, hz - 1.35), (hx + 1.52, y0 + 0.23, hz + 1.35), "accent", FINE, tint)
    tent_aframe(part, -2.3, -1.9, 2.9, 3.3, 0.85, 2.45, yaw=0.14, tone=(0.68, 0.61, 0.49), patched=True, level=CORE)
    tent_aframe(part, 2.2, -1.6, 3.6, 4.1, 1.35, 3.1, yaw=-0.1, tone=(0.76, 0.71, 0.6), patched=False, level=CORE)
    for x, z in ((0.4, -3.5), (4.0, -3.5), (0.4, 0.4), (4.0, 0.4)):
        part.box((x - 0.08, 0.0, z - 0.08), (x + 0.08, 1.5, z + 0.08), "accent", FINE, (0.42, 0.31, 0.2))
    for bx, bz in ((1.9, 1.9), (2.8, 2.4)):
        part.box((bx - 0.6, 0.0, bz - 0.22), (bx + 0.6, 0.42, bz + 0.22), "accent", FINE, (0.44, 0.34, 0.24))


def fenced_camp(part, spec):
    rng = part.rng
    hw, hd = spec["across"] / 2, spec["deep"] / 2
    for _side, p0, p1, gap in (
        ("north", (-hw, -hd), (hw, -hd), (-1.5, 1.5)),
        ("south", (-hw, hd), (hw, hd), None),
        ("west", (-hw, -hd), (-hw, hd), None),
        ("east", (hw, -hd), (hw, hd), None),
    ):
        dx, dz = p1[0] - p0[0], p1[1] - p0[1]
        length = math.hypot(dx, dz)
        posts = max(4, round(length / 1.4))
        for i in range(posts + 1):
            t = i / posts
            px, pz = p0[0] + dx * t, p0[1] + dz * t
            if gap and gap[0] < px < gap[1]:
                continue
            part.box((px - 0.08, 0.0, pz - 0.08), (px + 0.08, 1.25 + rng.uniform(-0.08, 0.12), pz + 0.08), "accent", MIDDLE, (0.44, 0.34, 0.23))
        segs = [(0.0, 0.36), (0.64, 1.0)] if gap else [(0.0, 1.0)]
        for a, b in segs:
            ax, az = p0[0] + dx * a, p0[1] + dz * a
            bx, bz = p0[0] + dx * b, p0[1] + dz * b
            for ry in (0.42, 0.92):
                x0, x1 = sorted((ax, bx))
                z0, z1 = sorted((az, bz))
                part.box((x0 - 0.05, ry, z0 - 0.05), (x1 + 0.05, ry + 0.12, z1 + 0.05), "accent", MIDDLE, (0.48, 0.38, 0.27))
    tent_aframe(part, 2.3, 1.4, 2.2, 2.6, 0.7, 2.05, yaw=0.22, tone=(0.72, 0.66, 0.54), patched=True, level=CORE)
    tent_aframe(part, 1.6, -2.0, 2.6, 4.2, 1.05, 2.55, yaw=1.57, tone=(0.76, 0.71, 0.61), patched=False, level=CORE)
    tent_round(part, -2.5, -0.4, 1.95, 1.25, 2.85, tone=(0.56, 0.45, 0.34), level=CORE)
    sx, sz = -0.3, 2.6
    for start, end, out, wh in (
        ((sx - 1.65, sz + 1.0), (sx - 1.65, sz - 1.0), (-1, 0), 1.68),
        ((sx + 1.65, sz - 1.0), (sx + 1.65, sz + 1.0), (1, 0), 1.56),
        ((sx + 1.65, sz + 1.0), (sx - 1.65, sz + 1.0), (0, 1), 1.52),
    ):
        frame = Flat(start, end, out, 0.03)
        mass(part, frame, 0.42, wh, frame.long + 1.0, tint=(0.52, 0.5, 0.46), inner=(0.45, 0.43, 0.4), level=CORE)
        courses(part, frame, wh, 0.32, 0.68, -0.02, frame.long + 0.02, 0.0, (), proud=0.05, joint=0.03, foot=0.5, keep=0.25, wet=0.8)
    part.box((sx - 1.85, 1.55, sz - 1.15), (sx + 1.85, 1.72, sz + 1.15), "accent", CORE, (0.28, 0.23, 0.19))
    for i in range(6):
        lz = sz - 0.95 + i * 0.38
        rad = 0.095
        ring_a = [(sx - 1.92, 1.78 + rad * math.sin(a), lz + rad * math.cos(a)) for a in (0.0, 1.26, 2.51, 3.77, 5.03)]
        ring_b = [(sx + 1.92, 1.78 + rad * math.sin(a), lz + rad * math.cos(a)) for a in (0.0, 1.26, 2.51, 3.77, 5.03)]
        faces = [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)] + [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)]
        part.solid(ring_a + ring_b, faces, "accent", FINE, (0.26, 0.21, 0.17))
    for i in range(6):
        a = math.tau * i / 6
        part.boulder((math.cos(a) * 0.52, 0.1, -0.15 + math.sin(a) * 0.52), 0.18, FINE, (0.4, 0.39, 0.37), flat=0.6)


FIRED = ((1.0, 0.96, 0.9), (0.86, 0.8, 0.76), (0.94, 0.86, 0.78), (0.76, 0.7, 0.68), (0.9, 0.92, 0.88))
OLD_WOOD = ((0.62, 0.58, 0.54), (0.54, 0.52, 0.5), (0.68, 0.6, 0.52), (0.58, 0.57, 0.56))
NEW_WOOD = ((1.0, 0.94, 0.84), (0.92, 0.84, 0.72), (0.98, 0.88, 0.74))


def sides_of(x0, x1, z0, z1):
    return {"north": Flat((x0, z0), (x1, z0), (0, -1)), "east": Flat((x1, z0), (x1, z1), (1, 0)), "south": Flat((x1, z1), (x0, z1), (0, 1)), "west": Flat((x0, z1), (x0, z0), (-1, 0))}


def crude_bricks(part, frame, high, holes, count):
    rng = part.rng
    for hole in holes:
        surround(part, frame, hole, 0.24, (-0.4, 0.06), 9, rise=0.16, level=MIDDLE, wet=0.3)
    for i in range(count):
        s, row = frame.long * (i + rng.uniform(0.1, 0.9)) / count, rng.randrange(4, int(high / 0.1) - 3)
        wide = rng.choice((0.24, 0.24, 0.5))
        for a, b in clear([(max(0.05, s - wide / 2), min(frame.long - 0.05, s + wide / 2))], Hole(0, 0, 0, 0) if not holes else Hole(holes[0].middle, holes[0].half * 2 + 0.9, 0.0, holes[0].high + 0.4), row * 0.1, row * 0.1 + 0.08):
            tint = times(rng.choice(FIRED), rng.uniform(0.6, 1.0))
            slab(part, frame, (a, b), (row * 0.1, row * 0.1 + 0.08), (-0.03, rng.uniform(0.025, 0.06)), level=FINE, tones=(times(tint, 0.7), tint), inset=0.008)


def boarded(part, frame, y0, y1, holes, woods, wide=0.3, warp=0.03, s0=0.0, s1=None, top=None):
    rng = part.rng
    s1 = frame.long if s1 is None else s1
    count = max(2, round((s1 - s0) / wide))
    for i in range(count):
        a, b = s0 + (s1 - s0) * i / count, s0 + (s1 - s0) * (i + 1) / count
        head = y1 if top is None else top((a + b) / 2)
        pieces, y = [], y0
        for hole in sorted((h for h in holes if h.middle - h.half < b and a < h.middle + h.half), key=lambda h: h.low):
            pieces.append((y, hole.low))
            y = hole.high
        for low, up in [*pieces, (y, head)]:
            if up - low < 0.08:
                continue
            tint = times(rng.choice(woods), rng.uniform(0.74, 1.0))
            slab(part, frame, (a + 0.012, b - 0.012), (low + rng.uniform(0.0, 0.02), up - rng.uniform(0.0, 0.02)), (-0.02, 0.045 + rng.uniform(0.0, warp)), "accent", MIDDLE if i % 3 == 0 else FINE, (times(tint, 0.78), tint))


def brace(part, frame, start, end, wide, d, tint, level=MIDDLE):
    way = Vector((end[0] - start[0], end[1] - start[1])).normalized()
    side = Vector((-way[1], way[0])) * wide / 2
    outline = [(start[0] + side[0], start[1] + side[1]), (end[0] + side[0], end[1] + side[1]), (end[0] - side[0], end[1] - side[1]), (start[0] - side[0], start[1] - side[1])]
    prism(part, frame, outline, d, "accent", level, tint)


def brick_watchtower(part, spec):
    rng = part.rng
    x0, x1 = spec["base"]
    half, high, door, tower = spec["across"] / 2, spec["high"], spec["door"], spec["tower"]
    base = sides_of(x0, x1, -half, half)
    entry = Hole(-x0, door["wide"] + 0.04, 0.0, door["tall"] + 0.03)
    for name, frame in base.items():
        holes = [entry] if name == "north" else []
        inset = 0.5 if name in ("east", "west") else 0.0
        mass(part, frame, 0.5, high, 1.3, inset, frame.long - inset, holes, tint=(0.88, 0.84, 0.8), inner=(0.6, 0.56, 0.54))
        band(part, frame, 0.0, 0.34, 0.09, 0.8, -0.08, frame.long + 0.08, holes)
        band(part, frame, high - 0.16, 0.16, 0.08, 0.8, -0.06, frame.long + 0.06)
        crude_bricks(part, frame, high, holes, 46)
    for hand in (-1, 1):
        slab(part, base["north"], sorted((entry.middle + hand * entry.half, entry.middle + hand * (entry.half - 0.1))), (0.0, entry.high), (-0.5, -0.36), "accent", CORE, ((0.4, 0.37, 0.34), (0.56, 0.5, 0.44)))
    slab(part, base["north"], (entry.middle - entry.half - 0.4, entry.middle + entry.half + 0.4), (door["tall"], door["tall"] + 0.29), (-0.4, 0.11), "accent", CORE, ((0.44, 0.4, 0.36), (0.62, 0.55, 0.48)))
    part.box((-1.15, -0.04, -half - 0.6), (1.15, 0.03, -half + 0.4), "body", CORE, (0.8, 0.76, 0.72), (0.6, 1.0), 0.01)
    inner = half - 0.5
    part.box((x0 + 0.5, -0.02, -inner), (x1 - 0.5, 0.04, inner), "accent", CORE, (0.4, 0.37, 0.34))
    part.box((x0 + 0.5, high - 0.05, -inner), (x1 - 0.5, high, inner), "accent", CORE, (0.16, 0.15, 0.14))
    middle = (x0 + x1) / 2
    hipped(part, ((x1 - x0) / 2, half), 0.32, high + 0.04, 0.5, 0.46, 0.6, at=(middle, 0.0), tone=0.4)

    reach, eave, floor = tower["across"] / 2, high + tower["eave"], high + tower["floor"]
    shaft = sides_of(middle - reach, middle + reach, -reach, reach)
    foot = high - 0.1
    for frame in shaft.values():
        slab(part, frame, (0.05, frame.long - 0.05), (foot, floor), (-0.14, 0.0), "accent", CORE, ((0.3, 0.28, 0.26), (0.36, 0.34, 0.32)))
        boarded(part, frame, foot, floor, (), OLD_WOOD)
        stages = [high + 1.15, (high + 1.15 + floor) / 2, floor - 0.12]
        for y in stages:
            tint = times(rng.choice(OLD_WOOD), 0.8)
            slab(part, frame, (0.0, frame.long), (y - 0.11, y + 0.11), (0.02, 0.15), "accent", CORE, (times(tint, 0.7), tint))
        for i, (low, up) in enumerate(pairwise(stages)):
            tint = times(rng.choice(OLD_WOOD), 0.76)
            ends = ((0.2, low + 0.1), (frame.long - 0.2, up - 0.1))
            brace(part, frame, *(ends if i % 2 else ((ends[0][0], ends[1][1]), (ends[1][0], ends[0][1]))), 0.17, (0.03, 0.13), tint, CORE)
    for x in (middle - reach, middle + reach):
        for z in (-reach, reach):
            timbered(part, (x - 0.16, foot, z - 0.16), (x + 0.16, floor, z + 0.16), CORE, 0.6)

    wide = reach + tower["jetty"]
    part.box((middle - wide - 0.06, floor - 0.12, -wide - 0.06), (middle + wide + 0.06, floor + 0.1, wide + 0.06), "accent", CORE, (0.52, 0.48, 0.44))
    for frame in sides_of(middle - wide, middle + wide, -wide, wide).values():
        for i in range(5):
            s = frame.long * (i + 0.5) / 5
            slab(part, frame, (s - 0.09, s + 0.09), (floor - 0.32, floor - 0.1), (-tower["jetty"] - 0.05, 0.14), "accent", MIDDLE, ((0.4, 0.37, 0.34), (0.56, 0.52, 0.48)))
        slits = [Hole(frame.long * share, 0.2, floor + 1.0, floor + 1.95) for share in (0.25, 0.75)]
        slab(part, frame, (0.05, frame.long - 0.05), (floor, eave), (-0.14, 0.0), "accent", CORE, ((0.3, 0.28, 0.26), (0.36, 0.34, 0.32)))
        boarded(part, frame, floor + 0.08, eave, slits, OLD_WOOD, frame.long / 14)
        for hole in slits:
            slab(part, frame, (hole.middle - hole.half, hole.middle + hole.half), (hole.low, hole.high), (-0.05, 0.012), "accent", CORE, ((0.05, 0.05, 0.05), (0.05, 0.05, 0.05)))
            for hand in (-1, 1):
                slab(part, frame, sorted((hole.middle + hand * hole.half, hole.middle + hand * (hole.half + 0.1))), (hole.low - 0.1, hole.high + 0.1), (0.0, 0.13), "accent", CORE, ((0.44, 0.4, 0.36), (0.66, 0.6, 0.54)))
            for y in (hole.low - 0.1, hole.high):
                slab(part, frame, (hole.middle - hole.half - 0.1, hole.middle + hole.half + 0.1), (y, y + 0.1), (0.0, 0.15), "accent", CORE, ((0.44, 0.4, 0.36), (0.66, 0.6, 0.54)))
        for y in (floor + 0.7, eave - 0.14):
            slab(part, frame, (0.0, frame.long), (y - 0.09, y + 0.09), (0.02, 0.14), "accent", MIDDLE, ((0.4, 0.37, 0.34), (0.54, 0.5, 0.46)))
    for x in (middle - wide, middle + wide):
        for z in (-wide, wide):
            timbered(part, (x - 0.14, floor - 0.2, z - 0.14), (x + 0.14, eave, z + 0.14), CORE, 0.62)
    hipped(part, (wide, wide), 0.42, eave + 0.05, 0.72, 0.42, 0.5, at=(middle, 0.0), tone=0.4)

    annex_of(part, spec["annex"], x0)


def annex_of(part, annex, wall):
    rng = part.rng
    x0, (z0, z1), low, up = annex["to"], annex["deep"], annex["low"], annex["high"]
    long = wall - x0
    head = lambda s: low + (up - low) * s / long
    sides = sides_of(x0, wall, z0, z1)
    window = Hole(z1 - annex["window_z"], 0.66, 1.25, 1.95)
    slopes = {"north": head, "south": lambda s: head(long - s), "west": None}
    for name, slope in slopes.items():
        frame = sides[name]
        blank = [window] if name == "west" else []
        if slope:
            prism(part, frame, [(0.0, 0.2), (frame.long, 0.2), (frame.long, slope(frame.long)), (0.0, slope(0.0))], (-0.14, 0.0), "accent", CORE, (0.42, 0.38, 0.33))
        else:
            slab(part, frame, (0.0, frame.long), (0.2, low), (-0.14, 0.0), "accent", CORE, ((0.38, 0.34, 0.3), (0.44, 0.4, 0.34)))
        boarded(part, frame, 0.2, low, blank, NEW_WOOD, (z1 - z0) / 18, 0.02, top=slope)
        slab(part, frame, (-0.06, frame.long + (0.06 if name == "west" else 0.0)), (0.0, 0.22), (-0.2, 0.1), "accent", CORE, ((0.5, 0.46, 0.4), (0.74, 0.68, 0.58)))
    frame = sides["west"]
    pane, trim = (0.34, 0.33, 0.29), (0.86, 0.78, 0.66)
    slab(part, frame, (window.middle - window.half, window.middle + window.half), (window.low, window.high), (-0.02, 0.03), "accent", CORE, (times(pane, 0.8), pane))
    for hand in (-1, 1):
        slab(part, frame, sorted((window.middle + hand * window.half, window.middle + hand * (window.half + 0.1))), (window.low - 0.1, window.high + 0.1), (0.0, 0.11), "accent", CORE, (times(trim, 0.8), trim))
    for y in (window.low - 0.1, window.high):
        slab(part, frame, (window.middle - window.half - 0.1, window.middle + window.half + 0.1), (y, y + 0.1), (0.0, 0.13), "accent", CORE, (times(trim, 0.8), trim))
    for start, end in (((-0.4, 0.16), (0.4, 0.3)), ((-0.42, 0.5), (0.38, 0.4))):
        brace(part, frame, (window.middle + start[0], window.low + start[1]), (window.middle + end[0], window.low + end[1]), 0.13, (0.1, 0.15), times(rng.choice(OLD_WOOD), 0.95))
    for z in (z0, z1):
        timbered(part, (x0 - 0.1, 0.0, z - 0.1), (x0 + 0.1, low, z + 0.1), CORE, 1.0)
    fall = (up - low) / long
    out = 0.3
    line = lambda x, lift: low + fall * (x - x0) + lift
    boards = max(4, round((z1 - z0 + 2 * out) / 0.4))
    a, b = x0 - out, wall + 0.02
    part.solid([(x, line(x, lift), z) for lift in (0.0, 0.09) for x, z in ((a, z0 - out), (b, z0 - out), (b, z1 + out), (a, z1 + out))], HEXA, "accent", CORE, (0.4, 0.36, 0.3))
    for i in range(boards):
        p, q = (z0 - out + (z1 - z0 + 2 * out) * (i + k) / boards for k in (0.03, 0.97))
        tint, lift, end = times(rng.choice(NEW_WOOD), rng.uniform(0.7, 0.94)), rng.uniform(0.0, 0.025), a - rng.uniform(0.0, 0.08)
        part.solid([(x, line(x, h), z) for h in (0.08, 0.13 + lift) for x, z in ((end, p), (b, p), (b, q), (end, q))], HEXA, "accent", MIDDLE, [times(tint, 0.6)] * 4 + [tint] * 4)


SOIL, TURF, DIRT = (0.74, 0.62, 0.48), (0.5, 0.52, 0.34), (0.8, 0.56, 0.4)
BARK, SAWN = (0.62, 0.5, 0.38), (0.84, 0.7, 0.54)
PEBBLE, TRODDEN, STRAW, CANVAS, HIDE = (0.95, 0.93, 0.88), (0.74, 0.69, 0.62), (0.8, 0.68, 0.42), (0.88, 0.82, 0.68), (0.5, 0.38, 0.27)
FLAG_GREEN = (0.13, 0.46, 0.2)
STALLION = ((-0.78, -0.42), (-0.62, -0.42), (-0.46, -0.05), (0.12, -0.06), (0.3, -0.45), (0.46, -0.45), (0.36, 0.0), (0.44, 0.22), (0.72, 0.18), (0.76, 0.32), (0.42, 0.52), (0.2, 0.26), (-0.42, 0.24), (-0.8, 0.1))


def island(part, middle, half, high, tint):
    rng, count = part.rng, 24
    rim = []
    for i in range(count):
        turn = math.tau * i / count
        c, s = math.cos(turn), math.sin(turn)
        reach = (abs(c) ** 4 + abs(s) ** 4) ** -0.25
        rim.append((c * reach, s * reach, rng.uniform(0.98, 1.03)))
    points = [(middle[0] + x * half[0] * share * grow, y, middle[1] + z * half[1] * share * grow) for y, grow in ((-0.04, 1.07), (high, 1.0)) for x, z, share in rim]
    faces = [tuple(range(count)), tuple(range(count, 2 * count))] + [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
    part.solid(points, faces, "body", CORE, [times(tint, 0.7)] * count + [tint] * count)


def earth_ring(part, box, low, high, thick, batter, step, tint, rough=0.1):
    rng = part.rng
    x0, x1, z0, z1 = box
    sides = [((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]
    walk = []
    for start, end in sides:
        count = max(2, round(math.dist(start, end) / step))
        walk += [((start[0] + (end[0] - start[0]) * i / count - x0) / (x1 - x0), (start[1] + (end[1] - start[1]) * i / count - z0) / (z1 - z0), i == 0) for i in range(count)]
    points, tones = [], []
    for inset, y, tone in ((0.0, low, 0.68), (batter, high, 1.0), (batter + thick, high, 0.95), (batter * 2 + thick, low, 0.62)):
        for u, v, at_corner in walk:
            shake = 0.0 if at_corner else rough
            drop = rng.uniform(-shake, shake) if y == high else 0.0
            points.append((x0 + inset + u * (x1 - x0 - 2 * inset) + rng.uniform(-shake, shake), y + drop, z0 + inset + v * (z1 - z0 - 2 * inset) + rng.uniform(-shake, shake)))
            tones.append(times(tint, tone * rng.uniform(0.9, 1.05)))
    count = len(walk)
    faces = [(ring * count + i, ring * count + (i + 1) % count, (ring + 1) % 4 * count + (i + 1) % count, (ring + 1) % 4 * count + i) for ring in range(4) for i in range(count)]
    part.solid(points, faces, "body", CORE, tones)


def stake_ring(part, box, low, high, step, radius):
    rng = part.rng
    x0, x1, z0, z1 = box
    for start, end in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
        flat = [sorted((start[axis], end[axis])) for axis in (0, 1)]
        solid = low + (high - low) * 0.78
        part.box((flat[0][0] - 0.05, low, flat[1][0] - 0.05), (flat[0][1] + 0.05, solid, flat[1][1] + 0.05), "accent", CORE, times(BARK, 0.62))
        count = round(math.dist(start, end) / step)
        for i in range(count):
            x, z = (start[axis] + (end[axis] - start[axis]) * i / count + rng.uniform(-0.04, 0.04) for axis in (0, 1))
            top = high + rng.uniform(-0.22, 0.14)
            pointed_log(part, x, z, low, top, radius, FINE, 1.25)
            pointed_tip(part, x, z, solid - 0.05, top - 0.03, radius * 1.02, MIDDLE, 1.2)


def shut_gate(part, face, inward, wide, tall, low):
    rng = part.rng
    deep = lambda a, b: sorted((face + inward * a, face + inward * b))
    back = deep(0.02, 1.2)
    part.box((back[0], low, -wide / 2), (back[1], low + tall, wide / 2), "accent", CORE, times(SAWN, 0.62))
    boards = 8
    pitch = wide / boards
    leaf = deep(-0.08, 0.06)
    for i in range(boards):
        z = -wide / 2 + pitch * i
        gap = 0.035 if i == boards // 2 else 0.012
        part.box((leaf[0], low + 0.05, z + gap), (leaf[1], low + tall - 0.03, z + pitch - 0.012), "accent", FINE, times(SAWN, rng.uniform(0.72, 0.95)))
    iron = deep(-0.13, -0.05)
    for y in (0.22, 0.52, 0.82):
        for hand in (-1, 1):
            spread = sorted((hand * 0.08, hand * (wide / 2 - 0.06)))
            part.box((iron[0], low + tall * y - 0.08, spread[0]), (iron[1], low + tall * y + 0.08, spread[1]), "accent", MIDDLE, (0.24, 0.23, 0.24))
    frame = deep(-0.28, 1.3)
    for hand in (-1, 1):
        jamb = sorted((hand * wide / 2, hand * (wide / 2 + 0.36)))
        part.box((frame[0], low, jamb[0]), (frame[1], low + tall + 0.02, jamb[1]), "accent", CORE, BARK, rough=0.02)
    part.box((frame[0] - 0.06, low + tall, -wide / 2 - 0.62), (frame[1] + 0.06, low + tall + 0.38, wide / 2 + 0.62), "accent", CORE, times(BARK, 1.1), rough=0.02)


def pitched(part, box, low, eave, ridge, along, wall, roof, over=0.3):
    x0, x1, z0, z1 = box
    part.box((x0, low, z0), (x1, eave, z1), "accent", CORE, wall)
    a, b, c, d = x0 - over, x1 + over, z0 - over, z1 + over
    drop = eave - 0.12
    if along == "z":
        points = [(a, drop, c), (b, drop, c), ((a + b) / 2, ridge, c), (a, drop, d), (b, drop, d), ((a + b) / 2, ridge, d)]
    else:
        points = [(a, drop, c), (a, drop, d), (a, ridge, (c + d) / 2), (b, drop, c), (b, drop, d), (b, ridge, (c + d) / 2)]
    part.solid(points, ((0, 1, 2), (3, 5, 4), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)), "trim", CORE, [times(roof, part.rng.uniform(0.82, 1.05)) for _ in points])


def lookout(part, at, half, low, floor, eave, rails):
    x, z = at
    for a in (-1, 1):
        for b in (-1, 1):
            px, pz = x + a * half, z + b * half
            top = eave + (0.55 if b < 0 else -0.1)
            part.box((px - 0.13, low, pz - 0.13), (px + 0.13, top, pz + 0.13), "accent", CORE, BARK)
    part.box((x - half - 0.25, floor - 0.2, z - half - 0.25), (x + half + 0.25, floor, z + half + 0.25), "accent", CORE, times(SAWN, 0.8))
    heights = (0.55, 1.05) if rails else (0.35, 0.65, 0.95)
    thick, tint = (0.07, SAWN) if rails else (0.045, HIDE)
    for y in heights:
        for hand in (-1, 1):
            part.box((x - half, floor + y - thick, z + hand * half - thick), (x + half, floor + y + thick, z + hand * half + thick), "accent", MIDDLE, tint)
            part.box((x + hand * half - thick, floor + y - thick, z - half), (x + hand * half + thick, floor + y + thick, z + half), "accent", MIDDLE, tint)
    reach = half + 0.55
    front, back = eave + 0.75, eave - 0.05
    boards = 6
    pitch = 2 * reach / boards
    for level, spans in ((CORE, [(-reach, reach, 0.0)]), (FINE, [(-reach + pitch * i + 0.03, -reach + pitch * (i + 1) - 0.03, 0.09) for i in range(boards)])):
        for a, b, lift in spans:
            low_side = 0.12 - lift
            points = [(x + u, y + up, z + side) for up in (lift - low_side, lift + 0.02) for u, y, side in ((a, front, -reach), (b, front, -reach), (b, back, reach), (a, back, reach))]
            part.solid(points, HEXA, "accent", level, times(SAWN, part.rng.uniform(0.62, 0.86)))


def stallion_flag(part, x, z, foot, top, wide, tall):
    part.box((x - 0.06, foot, z - 0.06), (x + 0.06, top + 0.15, z + 0.06), "accent", CORE, SAWN)
    part.box((x - 0.03, top - tall, z), (x + 0.03, top, z + wide), "trim", CORE, FLAG_GREEN)
    count, share = len(STALLION), tall * 0.8
    points = [(x + face, top - tall / 2 + v * share, z + wide / 2 - u * share) for face in (-0.05, 0.05) for u, v in STALLION]
    faces = [tuple(range(count)), tuple(range(count, 2 * count))] + [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
    part.solid(points, faces, "trim", MIDDLE, PEBBLE)


def earth_fort(part, spec, ground):
    x0, x1, z0, z1 = spec["box"]
    high, thick, batter = ground + spec["high"], spec["thick"], spec["batter"]
    earth_ring(part, spec["box"], ground - 0.05, high, thick, batter, 2.6, SOIL)
    crest = high
    line = [x0 + batter + 0.35, x1 - batter - 0.35, z0 + batter + 0.35, z1 - batter - 0.35]
    if spec.get("parapet"):
        crest = high + spec["parapet"]
        earth_ring(part, (x0 + batter, x1 - batter, z0 + batter, z1 - batter), high - 0.12, crest, 0.55, 0.06, 2.6, times(SOIL, 1.05), 0.05)
    stake_ring(part, line, crest - 0.3, crest + spec["stakes"], 0.5, 0.17)
    inner = batter + thick
    walk = spec["walk"] + ground
    for a, b, c, d in ((x0 + inner - 0.2, x1 - inner + 0.2, z0 + inner - 0.2, z0 + inner + 0.8), (x0 + inner - 0.2, x1 - inner + 0.2, z1 - inner - 0.8, z1 - inner + 0.2)):
        part.box((a, walk - 0.12, c), (b, walk, d), "accent", MIDDLE, times(SAWN, 0.8))
    for a, inset_x in ((x0, 1), (x1, -1)):
        for c, inset_z in ((z0, 1), (z1, -1)):
            foot, head = 0.02, batter - 0.02
            points = [(a + inset_x * (off + u), y, c + inset_z * (off + v)) for y, off in ((ground - 0.05, foot - 0.2), (crest + 0.3, head - 0.2)) for u, v in ((0.0, 0.0), (0.42, 0.0), (0.42, 0.42), (0.0, 0.42))]
            part.solid(points, HEXA, "accent", CORE, [times(BARK, 0.8)] * 4 + [BARK] * 4)
    part.box((x0 + inner, ground - 0.04, z0 + inner), (x1 - inner, ground + 0.06, z1 - inner), "body", CORE, DIRT)
    inward = 1 if x0 > 0 else -1
    shut_gate(part, x0 if inward > 0 else x1, inward, spec["gate"]["wide"], spec["gate"]["tall"], ground)
    for house in spec["houses"]:
        roof = {"straw": STRAW, "canvas": CANVAS, "hide": HIDE}[house["roof"]]
        wall = {"straw": times(SAWN, 0.72), "canvas": times(CANVAS, 0.9), "hide": times(SOIL, 0.85)}[house["roof"]]
        pitched(part, house["box"], ground, ground + house["eave"], ground + house["ridge"], house["along"], wall, roof)
    tower = spec["lookout"]
    lookout(part, tower["at"], tower["half"], ground + spec["walk"] - 0.4, ground + tower["floor"], ground + tower["eave"], tower["rails"])
    if spec.get("flag"):
        stallion_flag(part, tower["at"][0], tower["at"][1], ground + tower["eave"] - 0.2, ground + tower["eave"] + 3.6, 2.7, 1.7)


def earth_forts(part, spec):
    rng = part.rng
    middle, half, ground = spec["island"]["at"], spec["island"]["half"], spec["island"]["high"]
    island(part, middle, half, ground, TURF)
    reach, side = half[1] + 1.0, spec["road"] / 2
    points = []
    for up in (-0.2, 0.06):
        for z, y in ((-reach, 0.06), (-half[1] - 0.35, ground), (half[1] + 0.35, ground), (reach, 0.06)):
            points += [(-side, y + up, z), (side, y + up, z)]
    faces = [(0, 1, 9, 8), (6, 7, 15, 14)] + [tuple(k + i for k in ring) for i in (0, 2, 4) for ring in ((0, 1, 3, 2), (8, 9, 11, 10), (0, 2, 10, 8), (1, 3, 11, 9))]
    part.solid(points, faces, "body", CORE, TRODDEN)
    for _ in range(spec["cobbles"]):
        x, z, size = rng.uniform(-side + 0.3, side - 0.3), rng.uniform(-half[1] + 0.8, half[1] - 0.8), rng.uniform(0.22, 0.42)
        part.box((x - size, ground, z - size * 0.8), (x + size, ground + 0.1, z + size * 0.8), "trim", FINE, times(PEBBLE, rng.uniform(0.34, 0.5)), rough=0.03, turn=(0.0, rng.uniform(0.0, 1.5), 0.0))
    for hand in (-1, 1):
        for i in range(spec["pebbles"]):
            part.boulder((rng.uniform(-side - 1.4, side + 1.4), 0.12, hand * (half[1] + rng.uniform(-0.5, 0.4))), rng.uniform(0.45, 0.8), MIDDLE if i % 3 == 0 else FINE, PEBBLE, "trim", 0.6)
    for fort in spec["forts"]:
        earth_fort(part, fort, ground)


KINDS = {"earth_forts": earth_forts, "watchtower": watchtower, "brick_watchtower": brick_watchtower, "outpost": outpost, "castle_walls": castle_walls, "castle_houses": castle_houses, "castle_ground": castle_ground, "fortress": fortress, "timber_gatehouse": timber_gatehouse, "pontoon_guardroom": pontoon_guardroom, "squat_fortress": squat_fortress, "crude_camp": crude_camp, "bandit_hilltop": bandit_hilltop, "fenced_camp": fenced_camp}


def object_of(part):
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([(v[0], -v[2], v[1]) for v in part.verts], [], part.faces)
    for name in part.names:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    layer = mesh.uv_layers.new(name="UVMap")
    colour = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for face, slot, uvs, tones, level in zip(mesh.polygons, part.slots, part.uvs, part.tones, part.levels, strict=True):
        face.material_index = slot
        for loop, uv, tone in zip(face.loop_indices, uvs, tones, strict=True):
            layer.data[loop].uv = uv
            colour.data[loop].color = (*tone, level)
    thing = bpy.data.objects.new(part.name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    bpy.context.view_layer.objects.active = thing
    thing.select_set(True)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35.0))
    return thing


def written(part, folder):
    object_of(part)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, part.name + ".glb"), export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False)
    counts = [sum(len(f) - 2 for f, held in zip(part.faces, part.levels, strict=True) if held >= least) for least in (FINE, MIDDLE, CORE)]
    print("fort_outsides: %s %d %d %d triangles" % (part.name, *counts))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the outsides of the forts from data/house_kit/forts.json (docs/current/house-parts.md), one GLB per shape and two per planked door")
    parser.add_argument("--out", required=True)
    parser.add_argument("--only", action="append")
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    places = json.loads(SOURCE.read_text(encoding="utf-8"))["places"]
    for shape in (shape for place in places.values() for shape in place["shapes"]):
        if shape["kind"] not in KINDS or (args.only and shape["file"] not in args.only):
            continue
        if shape["kind"] in watchtowers.KINDS:
            (Path(args.out) / (shape["file"] + ".glb")).write_bytes(watchtowers.made(shape))
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        part = Fort(shape["file"])
        part.root = shape.get("root", 0.0)
        KINDS[shape["kind"]](part, shape)
        part.verts = [Vector((v[0], max(v[1], -part.root - SUNK), v[2])) * shape.get("drawn", 1.0) for v in part.verts]
        written(part, args.out)
        for hand, hinge in (("left", -1), ("right", 1)) if shape.get("door", {}).get("leaf") else ():
            bpy.ops.wm.read_factory_settings(use_empty=True)
            part = Fort("%s-door-%s" % (shape["file"], hand))
            fort_leaf(part, shape["door"]["wide"], shape["door"]["tall"], hinge)
            written(part, args.out)


if __name__ == "__main__":
    main()
