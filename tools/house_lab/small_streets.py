from __future__ import annotations

import math
import random
from collections.abc import Callable
from itertools import pairwise

import numpy as np

from tools.house_lab import small_greenery

UP = np.array([0.0, 1.0, 0.0])
Rect = tuple[float, float, float, float]


def mix(a: np.ndarray, b: np.ndarray, share: float) -> np.ndarray:
    return a + (b - a) * min(1.0, max(0.0, share))


def step(low: float, high: float, at: float) -> float:
    t = min(1.0, max(0.0, (at - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def speck(x: float, z: float, size: float) -> float:
    return math.modf(abs(math.sin(math.floor(x / size) * 12.9898 + math.floor(z / size) * 78.233) * 43758.5453))[0]


def rect_way(rect: Rect, x: float, z: float) -> float:
    x0, z0, x1, z1 = rect
    outside = math.hypot(max(x0 - x, 0.0, x - x1), max(z0 - z, 0.0, z - z1))
    return outside or -min(x - x0, x1 - x, z - z0, z1 - z)


def line_way(line: tuple, x: float, z: float) -> float:
    (x0, z0), (x1, z1) = line
    long = (x1 - x0) ** 2 + (z1 - z0) ** 2
    t = min(1.0, max(0.0, ((x - x0) * (x1 - x0) + (z - z0) * (z1 - z0)) / long)) if long else 0.0
    return math.hypot(x - x0 - t * (x1 - x0), z - z0 - t * (z1 - z0))


def within(polygon: list[tuple], x: float, z: float) -> float:
    sides = list(pairwise([*polygon, polygon[0]]))
    crossed = sum((a[1] > z) != (b[1] > z) and x < a[0] + (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) for a, b in sides)
    near = min(line_way(side, x, z) for side in sides)
    return near if crossed % 2 else -near


def overlap(a: Rect, b: Rect) -> bool:
    return min(a[2], b[2]) - max(a[0], b[0]) > 1e-6 and min(a[3], b[3]) - max(a[1], b[1]) > 1e-6


def grown(rect: Rect, by: float) -> Rect:
    return rect[0] - by, rect[1] - by, rect[2] + by, rect[3] + by


def rows_along(lines: list[tuple], half: float, free: Callable[[Rect], bool], size: Callable[[random.Random, int], tuple[float, float, float]],
               name: str, stride: float) -> list[tuple[Rect, tuple[int, int], int]]:
    rng = random.Random(name)
    taken: list[tuple[Rect, tuple[int, int], int]] = []
    for index, ((x0, z0), (x1, z1)) in enumerate(lines):
        flat = abs(x1 - x0) > abs(z1 - z0)
        low, high = sorted((x0, x1) if flat else (z0, z1))
        fixed = z0 if flat else x0
        for side in (-1, 1):
            at = low
            while at < high:
                wide, deep, gap = size(rng, index)
                back = half + rng.uniform(0.0, 0.1) * wide
                near, far = sorted((fixed + side * back, fixed + side * (back + deep)))
                rect = (at, near, at + wide, far) if flat else (near, at, far, at + wide)
                if free(rect) and not any(overlap(rect, other) for other, _, _ in taken):
                    taken.append((rect, (0, -side) if flat else (-side, 0), index))
                    at += wide + gap
                else:
                    at += stride
    return taken


def facing(builder, corners: list, tone: np.ndarray, toward) -> None:
    corners = [np.asarray(p, float) for p in corners]
    turned = np.cross(corners[1] - corners[0], corners[2] - corners[0]) @ np.asarray(toward, float)
    builder.add_fan(corners if turned > 0 else corners[::-1], tone)


def panel(builder, rect: Rect, toward: tuple[int, int], share: float, half: float, low: float, high: float, tone: np.ndarray, off: float) -> None:
    x0, z0, x1, z1 = rect
    if toward[0]:
        x, z = (x1 + off if toward[0] > 0 else x0 - off), z0 + (z1 - z0) * share
        corners = [(x, low, z - half), (x, low, z + half), (x, high, z + half), (x, high, z - half)]
    else:
        x, z = x0 + (x1 - x0) * share, (z1 + off if toward[1] > 0 else z0 - off)
        corners = [(x - half, low, z), (x + half, low, z), (x + half, high, z), (x - half, high, z)]
    facing(builder, corners, tone, (toward[0], 0.0, toward[1]))


def stone_house(builder, rect: Rect, toward: tuple[int, int], look: dict, unit: float, level: int) -> None:
    x0, z0, x1, z1 = rect
    base, eave, ridge, wall, roof = look["base"], look["eave"], look["ridge"], look["wall"], look["roof"]
    ground = 0.0
    if look.get("flat"):
        builder.add_box(x0, ground, z0, x1, eave, z1, wall, roof)
        if level == 0:
            thick, rise = 0.05 * unit, eave + 0.09 * unit
            for a, b, c, d in ((x0, z0, x1, z0 + thick), (x0, z1 - thick, x1, z1), (x0, z0 + thick, x0 + thick, z1 - thick), (x1 - thick, z0 + thick, x1, z1 - thick)):
                builder.add_box(a, eave, b, c, rise, d, look["trim"])
    else:
        along_x = look["along_x"]
        over = (0.05 if level == 0 else 0.0) * unit
        low, high = (z0, z1) if along_x else (x0, x1)
        start, end = (x0, x1) if along_x else (z0, z1)
        middle = (low + high) / 2
        at = (lambda a, y, c: (a, y, c)) if along_x else (lambda a, y, c: (c, y, a))
        for edge, way in ((start, -1.0), (end, 1.0)):
            facing(builder, [at(edge, ground, low), at(edge, ground, high), at(edge, eave, high), at(edge, ridge, middle), at(edge, eave, low)], wall, at(way, 0.0, 0.0))
        fall = (ridge - eave) / (middle - low)
        for edge, way in ((low, -1.0), (high, 1.0)):
            facing(builder, [at(start, ground, edge), at(end, ground, edge), at(end, eave, edge), at(start, eave, edge)], wall, at(0.0, 0.0, way))
            out, drop = edge + way * over, eave - fall * over
            lift = 0.02 * unit if level == 0 else 0.0
            facing(builder, [at(start - over, drop + lift, out), at(end + over, drop + lift, out), at(end + over, ridge + lift, middle), at(start - over, ridge + lift, middle)],
                   roof * (1.0 if way > 0 else 0.93), (0.0, 1.0, 0.0))
            if level == 0:
                facing(builder, [at(start - over, drop - lift, out), at(end + over, drop - lift, out), at(end + over, drop + lift, out), at(start - over, drop + lift, out)],
                       roof * 0.72, at(0.0, 0.0, way))
                for edge_x, side in ((start - over, -1.0), (end + over, 1.0)):
                    facing(builder, [at(edge_x, drop - lift, out), at(edge_x, drop + lift, out), at(edge_x, ridge + lift, middle), at(edge_x, ridge - lift, middle)],
                           roof * 0.72, at(side, 0.0, 0.0))
    if level > 0:
        return
    off = 0.012 * unit
    span = (z1 - z0) if toward[0] else (x1 - x0)
    storeys = look["storeys"]
    tall = (eave - base) / storeys
    door = look["door"]
    panel(builder, rect, toward, door, 0.052 * unit, 0.0, base + 0.2 * unit, look["wood"], off)
    for way in (toward, (-toward[0], -toward[1])):
        for storey in range(storeys):
            for share in ((0.26, 0.74) if span > 0.3 * unit else (0.5,)):
                if way == toward and storey == 0 and abs(share - door) * span < 0.09 * unit:
                    continue
                foot = base + tall * (storey + 0.38)
                panel(builder, rect, way, share, 0.032 * unit, foot, foot + min(0.1 * unit, tall * 0.42), look["glass"], off)
    if look.get("chimney") and not look.get("flat"):
        cx, cz = (x0 + (x1 - x0) * 0.78, (z0 + z1) / 2) if look["along_x"] else ((x0 + x1) / 2, z0 + (z1 - z0) * 0.78)
        wide = 0.035 * unit
        builder.add_box(cx - wide, ridge - 0.08 * unit, cz - wide, cx + wide, ridge + 0.1 * unit, cz + wide, look["trim"] * 0.9, look["glass"])


def ruin(builder, rect: Rect, stone: np.ndarray, tall: float, thick: float, name: str, level: int) -> None:
    rng = random.Random(name)
    x0, z0, x1, z1 = rect
    runs = [((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]
    rng.shuffle(runs)
    for order, (a, b) in enumerate(runs[:3]):
        long = math.dist(a, b)
        count = max(1, round(long / (thick * 2.6))) if level == 0 else 1
        peak = rng.uniform(0.0, 1.0)
        for i in range(count):
            share = (i + 0.5) / count
            high = tall * max(0.12, (1.0 - 1.5 * abs(share - peak)) * rng.uniform(0.75, 1.0)) * (1.0, 0.7, 0.45)[order]
            p, q = ((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s) for s in (i / count, (i + 1) / count))
            half = thick / 2
            flat = abs(b[0] - a[0]) > abs(b[1] - a[1])
            grow = (0.0, half) if flat else (half, 0.0)
            builder.add_box(min(p[0], q[0]) - grow[0], 0.0, min(p[1], q[1]) - grow[1], max(p[0], q[0]) + grow[0], high, max(p[1], q[1]) + grow[1],
                            stone * rng.uniform(0.9, 1.06), stone * 1.1)
    if level == 0:
        rubble(builder, (x0 + x1) / 2, (z0 + z1) / 2, min(x1 - x0, z1 - z0) * 0.3, thick * 0.9, stone * 0.92, rng, 4)


def rubble(builder, x: float, z: float, reach: float, size: float, stone: np.ndarray, rng: random.Random, count: int) -> None:
    for _ in range(count):
        a, away, wide = rng.uniform(0, math.tau), reach * math.sqrt(rng.random()), size * rng.uniform(0.3, 0.7)
        cx, cz = x + away * math.cos(a), z + away * math.sin(a)
        tip = np.array([cx + wide * 0.2, wide * rng.uniform(0.8, 1.5), cz])
        ring = [np.array([cx + wide * math.cos(a + k * math.tau / 4), 0.0, cz + wide * math.sin(a + k * math.tau / 4)]) for k in range(4)]
        for p, q in pairwise([*ring, ring[0]]):
            facing(builder, [p, q, tip], stone * rng.uniform(0.88, 1.08), (p + q) / 2 - np.array([cx, 0.0, cz]) + UP * 0.01)


def tree(builder, x: float, z: float, tall: float, leaf: np.ndarray, bark: np.ndarray, name: str, level: int) -> None:
    rng = random.Random(name)
    wide = tall * rng.uniform(0.3, 0.38)
    if level == 0:
        small_greenery.limb(builder, [(x, 0.01, z), (x + tall * 0.03, tall * 0.55, z)], [tall * 0.055, tall * 0.035], 4, bark, rng)
    small_greenery.blob(builder, (x, tall * 0.66, z), (wide, tall * 0.36, wide), leaf * rng.uniform(0.9, 1.08), rng, *((6, 4) if level == 0 else (4, 2)), 0.14)
