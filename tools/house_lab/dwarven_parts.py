from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import ring_parts as R

FINISH = "dwarven_stone"
STONE, BRONZE, IRON = R.BASE, R.OUTER, R.FRAME
HIGH = 4.15
SILL = 0.48
CROWN = 3.63


def face(made, corners, light=1.0, slot=STONE):
    points = np.array(corners, float)
    normal = np.cross(points[1] - points[0], points[2] - points[0])
    if len(points) == 4:
        normal += np.cross(points[2] - points[0], points[3] - points[0])
    shade = (light,) * 3
    made.fan([made.vertex(p, normal, shade, slot, 0.0) for p in points])


def lid(made, ring, light, slot=STONE):
    mid = np.mean(ring, axis=0)
    for a, b in pairwise([*ring, ring[0]]):
        face(made, (mid, a, b), light, slot)


def join(made, lower, upper, light, slot=STONE):
    for i in range(len(lower)):
        face(made, (lower[i - 1], lower[i], upper[i], upper[i - 1]), light, slot)


def clipped(x0, y0, x1, y1, edge):
    return [(x0 + edge, y0), (x1 - edge, y0), (x1, y0 + edge), (x1, y1 - edge),
            (x1 - edge, y1), (x0 + edge, y1), (x0, y1 - edge), (x0, y0 + edge)]


def tablet(made, outline, start, end, light, slot=STONE):
    front, back = [[(x, y, z) for x, y in outline] for z in sorted((start, end))]
    join(made, front, back, light * 0.8, slot)
    lid(made, front[::-1], light, slot)
    lid(made, back, light, slot)


def diamond(made, x, y, radius, depth, face_sign=-1):
    for width, out, slot in ((1.0, 0.018, BRONZE), (0.58, 0.031, IRON)):
        w = width * radius
        tablet(made, [(x, y - w), (x + w, y), (x, y + w), (x - w, y)],
               (depth - 0.01) * face_sign, (depth + out) * face_sign, 0.94, slot)


def chevron(made, x, y, width, rise, thick, z, direction):
    for a, b, low, high in ((x - width, x, y, y + rise), (x, x + width, y + rise, y)):
        tablet(made, [(a, low), (b, high), (b, high + thick), (a, low + thick)], direction * (z - 0.012), direction * (z + 0.015), 0.96, BRONZE)


def pier(made, profile, x=0.0, z=0.0, stretch=1.0):
    previous = None
    for level, w, light, slot in profile:
        if made.name.startswith("pillar"):
            stretch = 0.73587 / 0.70784 if w == 0.70784 else 1.0
        ring = [(x + a, level, z - b * stretch) for a, b in clipped(-w, -w, w, w, w * 0.31)]
        if made.name == "corner-broken" and 1 < level < 2:
            ring = [(a + made.rng.uniform(-0.035, 0.035), level + 0.21 * (a + 0.5) + 0.08 * (b + 0.5), b) for a, level, b in ring]
        if made.name == "corner-broken" and level > 3.0:
            ring = [(a, level - max(0, -a - 0.5) * 0.44, b) for a, level, b in ring]
        if previous is None:
            lid(made, ring[::-1], light)
        else:
            join(made, previous, ring, light, slot)
        previous = ring
    lid(made, previous, 0.88)


def support(low, high, width, foot, head, damaged=False):
    radius = width * 0.78
    rows = [(low, width, 0.75, STONE), (low + foot * 0.47, width, 0.76, STONE),
            (low + foot * 0.63, width * 0.87, 0.96, STONE), (low + foot * 0.78, width * 0.87, 0.65, STONE),
            (low + foot * 0.83, width * 0.87, 0.9, BRONZE), (low + foot * 0.9, width * 0.87, 0.77, STONE),
            (low + foot, radius, 0.96, STONE)]
    if damaged:
        rows.extend([(low + foot + 0.65, radius, 0.7, STONE), (low + foot + 0.81, width * 0.59, 0.57, STONE),
                     (low + foot + 0.87, width * 0.69, 0.48, STONE), (low + foot + 1.14, radius, 0.79, STONE)])
    return rows + [(high - head, radius, 0.86, STONE), (high - head * 0.81, width * 0.88, 0.64, STONE),
                   (high - head * 0.74, width * 0.88, 0.83, BRONZE), (high - head * 0.54, width * 0.88, 0.92, STONE),
                   (high - head * 0.48, width * 0.84, 0.55, STONE), (high - head * 0.16, width, 0.8, STONE), (high, width, 0.99, STONE)]


def pillar(made):
    foot = support(0, 4.23, 0.9, 0.72, 0.685)[:7]
    foot[-1] = (0.72, 0.70784, 0.96, STONE)
    stem = [(2.99, 0.70784, 0.93, STONE), (3.545, 0.70784, 0.93, STONE)]
    head = [(3.68, 0.746, 0.7, STONE), (3.73, 0.746, 0.94, BRONZE), (3.81, 0.746, 0.63, STONE),
            (3.85, 0.69, 0.56, STONE), (4.11, 0.75, 0.86, STONE), (4.23, 0.75, 1, STONE)]
    profile = {"pillar": foot + stem + head, "pillar-foot": foot + stem[:1],
               "pillar-shaft": stem, "pillar-head": stem[1:] + head}[made.name]
    pier(made, [(y - profile[0][0], w, light, slot) for y, w, light, slot in profile])


def corner(made):
    pier(made, support(0, 4.6, 0.65, 0.52, 0.84, made.name == "corner-broken"), -0.5, -0.5)


def rect_ring(w, h, z, inset=0):
    return [(x, y, z) for x, y in clipped(-w, 2.0 - h, w, 2.0 + h, inset)]


def niche(made, outer):
    last = outer
    for width, half, edge, depth, shade, slot in [
        (1.01, 1.3, 0.37, 0.86, 0.9, STONE), (0.94, 1.23, 0.35, 0.95, 0.77, STONE),
        (0.8, 1.09, 0.31, 0.95, 0.97, STONE), (0.776, 1.066, 0.3, 0.958, 0.96, BRONZE),
        (0.69, 0.98, 0.28, 0.88, 0.69, STONE), (0.59, 0.88, 0.24, 0.39, 0.52, STONE)]:
        inner = rect_ring(width, half, -depth, edge)
        if len(last) == 4:
            for i, a in enumerate(last):
                u, v = inner[2 * i:2 * i + 2]
                face(made, [u, v, last[(i + 1) % 4], a], shade, slot)
                face(made, [inner[2 * i - 1], u, a], shade, slot)
        else:
            join(made, inner, last, shade, slot)
        last = inner
    lid(made, last[::-1], 0.67)
    made.box((-1.02, 0.71, -1.0), (1.02, 0.87, -0.42), (0.95,) * 3, STONE, 0, 0.035)


def wall_pier(made):
    foot, head = 0.56, 0.85
    levels = [(0.0, 1.0), (foot * 0.62, 1.0), (foot * 0.64, 0.91), (foot * 0.75, 0.91),
              (foot * 0.77, 0.81), (foot, 0.81), (foot + 0.02, 0.72), (HIGH - head - 0.02, 0.72),
              (HIGH - head, 0.81), (HIGH - head * 0.75, 0.81), (HIGH - head * 0.73, 0.91),
              (HIGH - head * 0.42, 0.91), (HIGH - head * 0.40, 1.0), (HIGH, 1.0)]
    previous = None
    for level, scale in levels:
        x, z = 0.68 * scale, 0.75 * scale
        shoulder = x * 0.22
        outline = clipped(-x, -z, x, z, shoulder)
        cuts = []
        for sign in (1, -1):
            axis = sign * x * 0.55
            depth = shoulder * 0.34 if scale == 0.72 else 0
            cuts.extend([(axis + x * u, z - depth * v) for u, v in [(0.065, 0), (0.055, 1), (-0.055, 1), (-0.065, 0)]])
        outline[5:5] = cuts
        ring = [(a, level, -0.80 - b) for a, b in outline]
        if previous is None:
            lid(made, ring[::-1], 0.72)
        else:
            for i in range(len(ring)):
                shade = 0.9 if previous[0][1] + 0.03 < level else 0.62
                if scale == 0.72 and i in (7, 11):
                    shade *= 0.55
                face(made, (previous[i - 1], previous[i], ring[i]), shade)
                face(made, (previous[i - 1], ring[i], ring[i - 1]), shade)
        previous = ring
    lid(made, previous, 0.94)


def wall(made):
    name = made.name
    half = 1.0 if name in ("wall-half", "wall-half-course") else 2.0
    profile = [(0, 1.0, 0.78, STONE), (0.27, 1.0, 0.72, STONE), (0.37, 0.91, 0.95, STONE),
               (0.44, 0.91, 0.75, STONE), (SILL, 0.86, 0.95, STONE), (CROWN, 0.86, 0.92, STONE),
               (3.74, 0.96, 0.69, STONE), (3.81, 0.96, 0.98, STONE), (3.85, 0.925, 0.6, STONE),
               (3.9, 0.925, 0.91, BRONZE), (3.94, 0.96, 0.64, STONE), (4.05, 0.96, 0.92, STONE),
               (4.09, 1.0, 0.76, STONE), (HIGH, 1.0, 0.98, STONE)]
    if name.endswith("course"):
        profile = [(0, 0.84853, 0.92, STONE), (HIGH, 0.84853, 0.92, STONE)]
    back = -0.22909 if name.endswith("course") else 0
    for (low, bottom, _, _), (high, top, shade, slot) in pairwise(profile):
        a, b, c, d = [(-half, low, -bottom), (half, low, -bottom), (half, high, -top), (-half, high, -top)]
        for direction in [-1, 1]:
            x = half * direction
            edge = [(x, low, -bottom), (x, low, back), (x, high, back), (x, high, -top)]
            face(made, edge if direction < 0 else edge[::-1], 0.81)
        face(made, [(-half, low, back), (half, low, back), (half, high, back), (-half, high, back)], 0.82)
        if name == "wall-niche" and high == CROWN:
            niche(made, [a, b, c, d])
        else:
            face(made, [a, d, c, b], shade, slot)
    for y, depth, *_ in [profile[0], profile[-1]]:
        points = [(-half, y, back), (half, y, back), (half, y, -depth), (-half, y, -depth)]
        face(made, points if y else points[::-1], 0.92)
    if name == "wall-half-column":
        wall_pier(made)
    if name == "wall-band":
        made.box((-2, 2.71, -0.937), (2, 3.27, -0.82), (0.62,) * 3, STONE, 0, 0.038)
        for y in (2.79, 3.14):
            made.box((-2, y, -0.968), (2, y + 0.045, -0.925), (0.91,) * 3, STONE, 0, 0.009)


def gate(made):
    arch = made.name in ("gate-cave", "gate-hewn", "gate-cave-rock")
    rough = made.name in ("gate-cave", "gate-cave-rock")
    rock = made.name == "gate-cave-rock"
    ruin = made.name == "gate-ruined"
    wide, high, deep = (2.0, 4.05, 1.227) if rock else (2.2, 4.4, 0.7)
    if arch:
        width, height, throat = (1.0, 3.65, 0.925) if rock else (1.35, 3.4, 0.55)
        inside = [(width, 0), (width, 1.1), (width, height - 1.15), (width * 0.94, height - 0.76),
                  (width * 0.74, height - 0.37), (width * 0.43, height - 0.105), (width * 0.17, height)]
    else:
        height, throat = (3.0, 0.4) if ruin else (3.05, 0.45)
        inside = [(0.75, 0), (0.75, 1.2), (0.75, 2.7), (0.57, 2.76),
                  (0.57, 2.84), (0.45, 2.89), (0.36, height)]
    outside = [(wide, 0), (wide, 1.25), (wide, 2.85), (wide, high), (wide * 0.74, high), (wide * 0.44, high), (wide * 0.18, high)]
    side = [(0, throat, 0.77, STONE), (0.105, throat + 0.029, 0.89, STONE),
            (0.19, deep, 0.94, STONE), (0.335, deep, 0.88, STONE),
            (0.36, deep - 0.015, 0.97, STONE if rough or ruin else BRONZE),
            (0.46, deep - 0.09, 0.6, STONE), (1, deep - 0.09, 0.83, STONE)]
    profile = [(t, -z, light, slot) for t, z, light, slot in side] + list(reversed(side))
    left = [(-x, y, -u, v) for (x, y), (u, v) in zip(inside, outside, strict=True)]
    right = [(x - (0.05 if ruin else 0), y, u, v) for (x, y), (u, v) in zip(inside, outside, strict=True)]
    prev = None
    for x, y, u, v in left + right[::-1]:
        ring = []
        for t, z, _, _ in profile:
            if (rough or ruin) and 0.11 < t < 1 and not (y == 0 and t == 0.19):
                z -= math.copysign(made.rng.uniform(0, 0.14 if rough else 0.069), z)
            notch = 0.39 * t if ruin and x == -0.57 and y == 2.84 else 0
            ring.append((x + t * (u - x), y + t * (v - y) - notch, z))
        if prev is None:
            lid(made, ring[::-1], 0.7)
        else:
            for i in range(len(profile)):
                _, _, light, slot = profile[i if i < len(side) else i - 1]
                if not i:
                    light = 0.64
                corners = (prev[i - 1], prev[i], ring[i], ring[i - 1])
                face(made, corners[:3], light, slot)
                face(made, (corners[0], *corners[2:]), light, slot)
        prev = ring
    lid(made, prev, 0.7)
    if not arch and not ruin:
        for sign in (-1, 1):
            for y in (3.89, 4.04):
                chevron(made, 0, y, 0.81, 0.245, 0.049, deep - 0.09, sign)
            diamond(made, 0, 3.92, 0.107, deep - 0.09, sign)


def leaf(made):
    plate = IRON if made.name == "door-leaf-iron" else STONE
    made.box((-0.69, 0, -0.084), (0.69, 2.69, 0.084), (0.81,) * 3, plate, 0, 0.039)
    for sign in (-1, 1):
        for y in (0.22, 2.31):
            tablet(made, clipped(-0.67, y, 0.67, y + 0.165, 0.055), sign * 0.078, sign * 0.125, 0.9, IRON)
        for x in (-0.53, 0.53):
            tablet(made, clipped(x - 0.022, 0.36, x + 0.022, 2.34, 0.015), sign * 0.078, sign * 0.105, 0.89, BRONZE)
        diamond(made, 0, 1.355, 0.32, 0.084, sign)
        for y, rise in ((1.79, 0.35), (0.87, -0.35)):
            chevron(made, 0, y, 0.445, rise, 0.045, 0.084, sign)


def great_leaf(made):
    outline = [(-0.7, 0), (0.7, 0), (0.7, 2.88), (0.64, 2.88), (0.515, 3.17),
               (0.49, 3.17), (0.36, 3.45), (-0.7, 3.45)]
    hall, walk = [[(x, y, z) for x, y in outline] for z in (-0.1, 0.1)]
    join(made, hall, walk, 0.7, IRON)
    lid(made, hall[::-1], 0.78, IRON)
    lid(made, walk, 0.83, STONE)
    for y in (0.13, 2.63):
        tablet(made, clipped(-0.68, y, 0.685, y + 0.19, 0.055), -0.145, -0.095, 0.97, IRON)
        for x in (-0.55, 0.53):
            tablet(made, clipped(x - 0.045, y + 0.05, x + 0.045, y + 0.14, 0.025), -0.17, -0.14, 0.86, BRONZE)
    for x in (-0.61, 0.55):
        tablet(made, clipped(x - 0.04, 0.31, x + 0.04, 2.64, 0.025), -0.138, -0.095, 0.93, IRON)
    for a, b in ((2.5, 1.53), (0.45, 1.42)):
        tablet(made, [(-0.7, a), (0.51, b), (0.51, b + 0.055), (-0.7, a + 0.055)], -0.127, -0.095, 0.94, BRONZE)
    tablet(made, [(-0.7, 0.85), (-0.25, 1.5), (-0.7, 2.15)], -0.16, -0.095, 0.88, IRON)
    tablet(made, [(-0.7, 1.06), (-0.39, 1.5), (-0.7, 1.94)], -0.18, -0.155, 0.85, BRONZE)
    tablet(made, [(-0.7, 1.19), (-0.49, 1.5), (-0.7, 1.81)], -0.2, -0.175, 0.98, IRON)
    chevron(made, -0.14, 2.925, 0.39, 0.29, 0.047, 0.1, -1)


ROCK = {
    "wall-ruined": (4, HIGH, 1.4), "wall-ruined-b": (4, HIGH, 1.78),
    "hewn-wall": (4, HIGH, 2.1), "hewn-wall-half": (2, HIGH, 2.1), "hewn-wall-band": (4, HIGH, 2.1),
    "cave-wall": (4, 4.05, 2.162), "cave-wall-half": (2, 4.05, 1.807), "cave-wall-detail": (4, 4.401, 1.902),
}


def rock_wall(made):
    name = made.name
    width, height, depth = ROCK[name]
    ruin, hewn = name.startswith("wall"), name.startswith("hewn")
    count = int(width * 2)
    shoulder = 0.86 if ruin else 1.09
    rows = (0, 0.09, 0.14, 0.58, 0.79, 0.94, 1)
    if hewn:
        rows = (0, 0.11, 0.19, 0.74, 0.82, 0.92, 1)
    ridges = [made.rng.uniform(0.11, 0.74) for _ in range(count + 1)]
    fracture = [made.rng.uniform(-0.48, 0.33) for _ in range(count + 1)]
    previous = None
    for j, t in enumerate(rows):
        rear, front = [], []
        for i in range(count + 1):
            end = i in (0, count)
            x = i / 2 - width / 2
            y = t * height
            d = shoulder
            if not end:
                x += made.rng.uniform(-0.095, 0.095)
                if 0 < t < 1:
                    y += made.rng.uniform(-0.085, 0.085)
                if not hewn and j in (3, 4):
                    y += fracture[i] * (1 if j == 3 else 0.6)
                relief = ridges[i] + made.rng.uniform(-0.25, 0.25)
                if ruin:
                    relief *= (1.0, 0.6, 0, 0, 0.73, 0.14, 0.3)[j]
                if hewn:
                    relief *= (0.79, 0.72, 0.39, 0.39, 0.77, 1.0, 0.76)[j]
                if i == count // 2 and j == (0 if ruin else 5):
                    relief = 1
                d += (depth - shoulder) * relief
            front.append((x, y, -d))
            rear.append((x, y, 0))
        ring = rear + front[::-1]
        if t in (0, 1):
            for i in range(count):
                ends = (rear[i], rear[i + 1], front[i + 1], front[i])
                face(made, ends if t else ends[::-1], 0.8)
        if previous is not None:
            for i in range(len(ring)):
                corners = (previous[i - 1], previous[i], ring[i], ring[i - 1])
                if i > count + 1 and made.rng.random() > 0.5:
                    corners = corners[1:] + corners[:1]
                light = made.rng.uniform(0.69, 0.91)
                if hewn and j == 3:
                    light = 0.87
                if ruin and j == 3:
                    light = 0.92
                face(made, corners[:3], light)
                face(made, (corners[0], *corners[2:]), light)
        previous = ring
    if name == "cave-wall-detail":
        for x, reach, width in ((-1.42, 0.92, 0.28), (-1.06, 1.53, 0.38), (-0.55, 0.71, 0.25), (0.96, 1.19, 0.35), (1.36, 0.72, 0.25)):
            spur = [(height - reach, 0.039, 0.88, STONE), (height - 0.61 * reach, width * 0.42, 0.82, STONE),
                    (height - 0.29 * reach, width * 0.64, 0.76, STONE), (height, width, 0.63, STONE)]
            pier(made, spur, x, -1.31, 1.49)
    if name == "hewn-wall-band":
        made.box((-2, 2.46, -1.57), (2, 2.93, -0.83), (0.81,) * 3, STONE, 0, 0.07)
        made.box((-2, 2.67, -1.59), (2, 2.715, -1.56), (0.87,) * 3, BRONZE, 0, 0.01)


def outcrop(made):
    corner_piece = made.name == "cave-corner"
    x, z, w, d, h = (-0.5, -0.5, 0.5, 0.5, 4.05) if corner_piece else (0.046, 0.106, 1.322, 1.406, 4.348)
    prev = None
    for t, size in ((0, 1), (0.18, 0.89), (0.29, 0.79), (0.58, 0.86), (0.73, 0.7), (0.9, 0.53), (1, 0.26)):
        ring = []
        for a, b in clipped(-1, -1, 1, 1, 0.47):
            r = 1 if not t else (1 if corner_piece else size) * made.rng.uniform(0.72, 1)
            y = t if not t or t == 1 else t + made.rng.uniform(-0.04, 0.04)
            ring.append((x + a * w * r, h * y, z - b * d * r))
        if prev is None:
            lid(made, ring[::-1], 0.74)
        else:
            for i in range(len(ring)):
                face(made, [prev[i - 1], prev[i], ring[i]], made.rng.uniform(0.67, 0.86))
                face(made, [prev[i - 1], ring[i], ring[i - 1]], made.rng.uniform(0.67, 0.86))
        prev = ring
    lid(made, ring, 0.94)


PARTS = {name: build for build, names in [
    (wall, ("wall", "wall-half", "wall-band", "wall-niche", "wall-half-column", "wall-course", "wall-half-course")),
    (pillar, ("pillar", "pillar-foot", "pillar-shaft", "pillar-head")),
    (corner, ("corner", "corner-broken")),
    (gate, ("gate", "gate-ruined", "gate-hewn", "gate-cave", "gate-cave-rock")),
    (leaf, ("door-leaf", "door-leaf-iron")),
    (great_leaf, ("great-gate-leaf",)),
    (rock_wall, ROCK),
    (outcrop, ("cave-detail", "cave-corner")),
] for name in names}


def model(name):
    made = R.Part(name)
    PARTS[name](made)
    return R.glb(name, FINISH, *made.arrays())


def main():
    parser = argparse.ArgumentParser(description="Carve the dwarven house, mine and cavern pieces")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    for name in PARTS:
        (args.out / (name + ".glb")).write_bytes(model(name))


if __name__ == "__main__":
    main()
