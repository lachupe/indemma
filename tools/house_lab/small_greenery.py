from __future__ import annotations

import math
import random
from collections.abc import Callable
from itertools import pairwise

import numpy as np

BARK_SHADES = (0.82, 1.0, 1.12)
LEAF_SHADES = (0.74, 0.88, 1.0, 1.1)
OUTSIDE = ((0.0, 1.32), (1.15, 1.5), (3.0, 1.32))
INSIDE = ((2.7, -1.2), (0.0, -1.2))
CREST = 4.6
THORN = np.array([.25, .27, .16])
VINE = np.array([.32, .38, .20])
BLOSSOMS = (np.array([.86, .84, .76]), np.array([.78, .66, .30]), np.array([.52, .42, .60]), np.array([.76, .52, .54]))
GROWTH = ((3, 0.0, 0.22), (7, 1.3, 0.28), (13, 2.1, 0.20), (23, 0.7, 0.12))


def smooth_mesh(builder, points: np.ndarray, triangles: list[tuple[int, int, int]], tones: np.ndarray) -> None:
    points = np.asarray(points, float)
    normals = np.zeros_like(points)
    for a, b, c in triangles:
        normal = np.cross(points[b] - points[a], points[c] - points[a])
        for at in (a, b, c):
            normals[at] += normal
    normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-12)[:, None]
    for a, b, c in triangles:
        flat = np.cross(points[b] - points[a], points[c] - points[a])
        held = [normals[at] if normals[at] @ flat > 0 else flat / max(np.linalg.norm(flat), 1e-12) for at in (a, b, c)]
        builder.add_tri(points[a], points[b], points[c], tones[a], tones[b], tones[c], *held)


def blob(builder, centre, reach, tone: np.ndarray, rng: random.Random, sides: int, rows: int, rough: float, shades: tuple = LEAF_SHADES) -> None:
    centre, reach = np.asarray(centre, float), np.asarray(reach, float)
    points, tones = [], []

    def put(way: np.ndarray, share: float) -> None:
        points.append(centre + reach * way * (1.0 + rng.uniform(-rough, rough)))
        tones.append(tone * shades[min(len(shades) - 1, max(0, int(share * len(shades) + rng.uniform(-0.6, 0.6))))])

    put(np.array([0.0, -1.0, 0.0]), 0.0)
    for row in range(1, rows):
        tilt = math.pi * row / rows
        for k in range(sides):
            turn = math.tau * (k + 0.5 * (row % 2)) / sides
            put(np.array([math.sin(tilt) * math.cos(turn), -math.cos(tilt), math.sin(tilt) * math.sin(turn)]), row / rows)
    put(np.array([0.0, 1.0, 0.0]), 1.0)
    at = lambda row, k: 1 + (row - 1) * sides + k % sides
    triangles = []
    for k in range(sides):
        triangles.append((0, at(1, k), at(1, k + 1)))
        triangles.append((len(points) - 1, at(rows - 1, k + 1), at(rows - 1, k)))
    for row in range(1, rows - 1):
        for k in range(sides):
            if row % 2:
                triangles += [(at(row, k), at(row + 1, k), at(row, k + 1)), (at(row, k + 1), at(row + 1, k), at(row + 1, k + 1))]
            else:
                triangles += [(at(row, k), at(row + 1, k), at(row + 1, k + 1)), (at(row, k), at(row + 1, k + 1), at(row, k + 1))]
    points = np.array(points)
    held = []
    for a, b, c in triangles:
        outward = np.cross(points[b] - points[a], points[c] - points[a]) @ ((points[a] + points[b] + points[c]) / 3 - centre)
        held.append((a, b, c) if outward > 0 else (a, c, b))
    smooth_mesh(builder, points, held, np.array(tones))


def limb(builder, path: list, radii: list[float], sides: int, tone: np.ndarray, rng: random.Random, twist: float = 0.0) -> None:
    path = [np.asarray(p, float) for p in path]
    points, tones = [], []
    for i, (spot, radius) in enumerate(zip(path, radii, strict=True)):
        ahead = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        ahead /= np.linalg.norm(ahead)
        side = np.cross(ahead, (0.0, 0.0, 1.0) if abs(ahead[2]) < 0.8 else (1.0, 0.0, 0.0))
        side /= np.linalg.norm(side)
        other = np.cross(ahead, side)
        for k in range(sides):
            turn = math.tau * k / sides + twist * i
            points.append(spot + radius * (math.cos(turn) * side + math.sin(turn) * other))
            tones.append(tone * BARK_SHADES[rng.randrange(3)])
    triangles = []
    for i, (low, high) in enumerate(pairwise(path)):
        for k in range(sides):
            a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
            for tri in ((a, b, c), (a, c, d)):
                p, q, r = (points[at] for at in tri)
                axis = high - low
                middle = (p + q + r) / 3 - low
                away = middle - axis * (middle @ axis) / (axis @ axis)
                triangles.append(tri if np.cross(q - p, r - p) @ away > 0 else (tri[0], tri[2], tri[1]))
    smooth_mesh(builder, np.array(points), triangles, np.array(tones))


def growth(turn: float) -> float:
    return sum(tall * math.sin(count * turn + start) for count, start, tall in GROWTH)


def stations(half: float, bend: float, steps: int, corner_steps: int) -> list[tuple[np.ndarray, np.ndarray]]:
    found = []
    for quarter in range(4):
        turn = quarter * math.pi / 2
        out, along = np.array([math.cos(turn), math.sin(turn)]), np.array([-math.sin(turn), math.cos(turn)])
        reach = half - bend
        for i in range(steps):
            found.append((out * half + along * (-reach + 2 * reach * i / steps), out))
        heart = out * reach + along * reach
        for i in range(corner_steps):
            tilt = turn + math.pi / 2 * i / corner_steps
            way = np.array([math.cos(tilt), math.sin(tilt)])
            found.append((heart + way * bend, way))
    return found


def living_wall(builder, half: float, across: float, upright: float, ground: Callable[[float, float], float], level: int,
                opening: float = 0.0) -> None:
    rng = random.Random("ingrove-living-wall")
    steps, corner_steps = ((21, 3), (8, 1), (1, 0))[level]
    bend = (0.24, 0.24, 0.0)[level]
    ring = stations(half, bend, steps, corner_steps) if level < 2 else [
        (np.array([math.copysign(half, math.cos(t)), math.copysign(half, math.sin(t))]), np.array([math.cos(t), math.sin(t)]) * math.sqrt(2.0))
        for t in (math.pi / 4 + k * math.pi / 2 for k in range(4))]
    west = np.array([-1.0, 0.0])
    if opening:
        ring = [(spot, out) for spot, out in ring if not (np.allclose(out, west) and abs(spot[1]) < opening)]
        after = next(i for i, (spot, out) in enumerate(ring) if np.allclose(out, west) and spot[1] < 0)
        ring[after:after] = [(np.array([-half, side * opening]), west) for side in (1.0, -1.0)]
    gap = after if opening else None
    if level == 0:
        rows = [*(("thorn", y, out) for y, out in OUTSIDE), ("crest", CREST, 0.25), ("crest", CREST, -0.35), *(("vine", y, out) for y, out in INSIDE)]
    elif level == 1:
        rows = [("thorn", 0.0, 1.4), ("thorn", 3.0, 1.32), ("crest", CREST, 0.0), ("vine", 3.0, -1.1), ("vine", 0.0, -1.2)]
    else:
        rows = [("thorn", 0.0, 1.45), ("crest", CREST, 0.0), ("vine", 0.0, -1.2)]
    base = {"thorn": THORN, "crest": (THORN + VINE) / 2 * 1.08, "vine": VINE}
    points, tones = [], []
    for spot, out in ring:
        swell = growth(math.atan2(spot[1], spot[0])) if level < 2 else 0.0
        floor = ground(float(spot[0]), float(spot[1]))
        for kind, y, reach in rows:
            rough = rng.uniform(-0.20, 0.20) if level == 0 and y > 0 else 0.0
            tall = y * (1.0 + 0.16 * swell) + (rng.uniform(-0.28, 0.28) if level == 0 and y > 0 else 0.0)
            at = spot + out * across * (reach + rough + 0.3 * swell * (y > 0))
            points.append((at[0], max(0.0, floor + tall * upright - (0.03 if y == 0 else 0.0)), at[1]))
            shade = (0.66, 0.66, 0.92)[level] if y == 0 else 1.0
            tones.append(base[kind] * shade * (rng.uniform(0.80, 1.18) if level == 0 else 1.0))
    points, tones = np.array(points), np.array(tones)
    deep, count = len(rows), len(ring)
    triangles = []
    for i in range(count):
        j = (i + 1) % count
        if i == gap:
            for end, way in ((i, -1), (j, 1)):
                triangles += [(end * deep, end * deep + k + 1, end * deep + k)[::way] for k in range(1, deep - 1)]
            continue
        for k in range(deep - 1):
            a, b, c, d = i * deep + k, i * deep + k + 1, j * deep + k + 1, j * deep + k
            triangles += [(a, b, c), (a, c, d)] if (i + k) % 2 else [(a, b, d), (b, c, d)]
    smooth_mesh(builder, points, triangles, tones)
    if level:
        return
    for i in range(count):
        j = (i + 1) % count
        for k, chance in ((0, 0.2), (1, 0.55), (2, 0.7), (4, 0.3)):
            if rng.random() > chance:
                continue
            corner = points[[i * deep + k, i * deep + k + 1, j * deep + k + 1, j * deep + k]]
            centre = corner.mean(axis=0)
            away = np.cross(corner[1] - corner[0], corner[3] - corner[0])
            away /= np.linalg.norm(away)
            size = rng.uniform(0.30, 0.46)
            foot = [centre + (p - centre) * size - away * 0.004 for p in (corner[0], corner[1], (corner[2] + corner[3]) / 2)]
            tip = centre + away * rng.uniform(0.045, 0.085) + (rng.uniform(-0.03, 0.03), rng.uniform(0.0, 0.05), rng.uniform(-0.03, 0.03))
            tone = (THORN if k < 3 else VINE) * rng.uniform(0.95, 1.35)
            for p, q in zip(foot, [*foot[1:], foot[0]], strict=True):
                builder.add_tri(p, q, tip, tone * 0.72, tone * 0.72, tone * 1.15)
    for i in range(count):
        j = (i + 1) % count
        if rng.random() > 0.55:
            continue
        a, b, c, d = (points[at] for at in (i * deep + 4, i * deep + 5, j * deep + 5, j * deep + 4))
        away = np.cross(b - a, d - a)
        away /= np.linalg.norm(away)
        s, t = rng.uniform(0.2, 0.8), rng.uniform(0.35, 0.95)
        heart = (a * (1 - t) + b * t) * (1 - s) + (d * (1 - t) + c * t) * s + away * 0.03
        run, fall = (d - a) / np.linalg.norm(d - a) * 0.017, (b - a) / np.linalg.norm(b - a) * 0.017
        builder.add_fan([heart - run - fall, heart + fall - run, heart + run + fall, heart + run - fall], BLOSSOMS[rng.randrange(4)])


def elm(builder, foot, crown_low: float, crown_high: float, radius: float, girth: float, bark: np.ndarray, leaf: np.ndarray, level: int, name: str, boughs: int = 5) -> None:
    rng = random.Random("ingrove-elm|" + name)
    x, y, z = foot
    middle, half = (crown_low + crown_high) / 2, (crown_high - crown_low) / 2
    if level == 2:
        blob(builder, (x, middle, z), (radius, half, radius), leaf, rng, 4, 2, 0.0, (1.0, 1.0))
        return
    sides = 7 if level == 0 else 4
    fork = crown_low + half * 0.25
    lean = (rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.02))
    limb(builder, [(x, y, z), (x, y + (fork - y) * 0.18, z), (x + lean[0], y + (fork - y) * 0.6, z + lean[1]), (x + lean[0], fork + half * 0.5, z + lean[1])],
         [girth * 1.55, girth, girth * 0.82, girth * 0.6], sides, bark, rng, 0.15)
    count = boughs if level == 0 else 0
    for k in range(count):
        turn = math.tau * (k + rng.uniform(-0.2, 0.2)) / count
        way = np.array([math.cos(turn), 0.0, math.sin(turn)])
        tip = np.array([x, crown_low + half * rng.uniform(0.55, 0.95), z]) + way * radius * 0.56
        start = np.array([x + lean[0], y + (fork - y) * 0.72, z + lean[1]])
        limb(builder, [start, (start + tip) / 2 - (0.0, 0.02, 0.0), tip], [girth * 0.42, girth * 0.32, girth * 0.16], 4, bark, rng)
        size = radius * rng.uniform(0.40, 0.46)
        blob(builder, tip + (0.0, half * 0.12, 0.0), (size, half * rng.uniform(0.42, 0.55), size), leaf, rng, 7 if boughs > 4 else 6, 5 if boughs > 4 else 4, 0.14)
    size = radius * (0.66 if level == 0 else 0.98)
    tall = half * (0.72 if level == 0 else 1.0)
    blob(builder, (x, crown_high - tall, z), (size, tall, size), leaf, rng, 9 if level == 0 else 7, 6 if level == 0 else 4, 0.13 if level == 0 else 0.06)
