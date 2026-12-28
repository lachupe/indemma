from __future__ import annotations

import math
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import small_greenery

VERGE = np.array([1.15, 1.06, 1.34])
RUT = np.array([0.93, 0.83, 0.98])
MIDDLE = np.array([0.94, 0.98, 0.95])
EVEN = np.ones(3)
CART = ((1.34, 0.0, EVEN), (1.0, 0.7, 0.55 * VERGE + 0.45 * EVEN), (0.82, 1.0, VERGE), (0.68, 1.0, RUT), (0.54, 1.0, RUT), (0.40, 1.0, VERGE), (0.26, 1.0, MIDDLE))
CART_FAR = ((0.95, 1.0, 0.4 * EVEN + 0.3 * (VERGE + RUT)),)
SUNK, LIFT = 0.03, 0.045
MELTS = 1.6
PAVED_RUT = 0.9
HEDGE_SHADES = (0.62, 0.84, 1.0, 1.16)


def curved(line: list[tuple], step: float, rounds: int = 2) -> list[np.ndarray]:
    points = [np.asarray(p, float) for p in line]
    for _ in range(rounds):
        cut = [points[0]]
        for a, b in pairwise(points):
            cut += [a * 0.75 + b * 0.25, a * 0.25 + b * 0.75]
        points = [*cut, points[-1]]
    far = np.concatenate(([0.0], np.cumsum([math.hypot(*(b - a)[:2]) for a, b in pairwise(points)])))
    marks = np.linspace(0.0, far[-1], max(1, round(far[-1] / step)) + 1)
    return [np.array([np.interp(mark, far, [p[k] for p in points]) for k in range(len(points[0]))]) for mark in marks]


def cart_road(builder, line: list[tuple], floor, tone, step: float = 0.3, far: bool = False, paved=lambda x, z: None, takes_over: bool = False) -> None:
    half = CART_FAR if far else CART
    across = [(-u, up, look) for u, up, look in half] + ([] if far else [(0.0, 1.0, MIDDLE)]) + [(u, up, look) for u, up, look in reversed(half)]
    spots = curved(line, step)
    start = np.asarray(line[0], float)[:2]
    rows = []
    for i, spot in enumerate(spots):
        shown = 1.0 if takes_over else min(1.0, math.hypot(*(spot[:2] - start)) / MELTS)
        way = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)])[:2]
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        row = []
        for u, up, look in across:
            x, z = spot[:2] + side * u * spot[2]
            stone = paved(*spot[:2])
            colour = tone(x, z) * (EVEN + (look - EVEN) * shown) if stone is None else stone * (PAVED_RUT if look is RUT else 1.0)
            row.append((np.array([x, floor(x, z) - SUNK + (SUNK + LIFT * (0.35 + 0.65 * shown)) * up, z]), np.clip(colour, 0.0, 1.0)))
        rows.append(row)
    up = np.array([0.0, 1.0, 0.0])
    for a, b in pairwise(rows):
        for k in range(len(across) - 1):
            for one, two, three in ((a[k], a[k + 1], b[k + 1]), (a[k], b[k + 1], b[k])):
                if np.cross(two[0] - one[0], three[0] - one[0])[1] < 0:
                    two, three = three, two
                builder.add_tri(one[0], two[0], three[0], one[1], two[1], three[1], up, up, up)


def arch(share: float) -> float:
    return math.sin(math.pi * min(1.0, max(0.0, share)))


def arched_bridge(builder, start: tuple, end: tuple, half: float, feet: tuple[float, float], rise: float, thick: float, rail: float,
                  deck: np.ndarray, side: np.ndarray, coping: np.ndarray, steps: int, posts: int = 0, solid: bool = False, rail_wide: float = 0.05) -> None:
    a, b = np.asarray(start, float), np.asarray(end, float)
    way = (b - a) / np.linalg.norm(b - a)
    out = np.array([-way[1], way[0]])

    def at(share: float, across: float, up: float) -> np.ndarray:
        x, z = a + (b - a) * share + out * across
        return np.array([x, feet[0] + (feet[1] - feet[0]) * share + rise * arch(share) + up, z])

    def facing(corners: list[np.ndarray], tone: np.ndarray, toward: np.ndarray) -> None:
        turned = np.cross(corners[1] - corners[0], corners[2] - corners[0]) @ toward
        builder.add_fan(corners if turned > 0 else corners[::-1], tone)

    up, across = np.array([0.0, 1.0, 0.0]), np.array([out[0], 0.0, out[1]])
    marks = [i / steps for i in range(steps + 1)]
    under = lambda s: -thick - (0.55 * rise * (1.0 - arch(s)) if solid else 0.0)
    for s, t in pairwise(marks):
        facing([at(s, -half, 0), at(s, half, 0), at(t, half, 0), at(t, -half, 0)], deck, up)
        facing([at(s, -half, under(s)), at(s, half, under(s)), at(t, half, under(t)), at(t, -half, under(t))], side * 0.7, -up)
        for turn in (-1, 1):
            face, back = turn * half, turn * (half - rail_wide)
            facing([at(s, face, under(s)), at(t, face, under(t)), at(t, face, rail), at(s, face, rail)], side, across * turn)
            facing([at(s, back, 0), at(t, back, 0), at(t, back, rail), at(s, back, rail)], side * 0.92, -across * turn)
            facing([at(s, face, rail), at(t, face, rail), at(t, back, rail), at(s, back, rail)], coping, up)
    for s, toward in ((0.0, -1.0), (1.0, 1.0)):
        end_way = np.array([way[0], 0.0, way[1]]) * toward
        facing([at(s, -half, under(s)), at(s, half, under(s)), at(s, half, 0), at(s, -half, 0)], side, end_way)
        for turn in (-1, 1):
            face, back = turn * half, turn * (half - rail_wide)
            facing([at(s, back, 0), at(s, face, 0), at(s, face, rail), at(s, back, rail)], side, end_way)
    for i in range(posts):
        s = (i + 0.5) / posts
        for turn in (-1, 1):
            x, y, z = at(s, turn * (half - rail_wide / 2), rail)
            wide = rail_wide * 0.8
            builder.add_box(x - wide, y - 0.01, z - wide, x + wide, y + rail * 0.55, z + wide, coping)


def ridge(builder, line: list[tuple], floor, tall: float, wide: float, leaf: np.ndarray) -> None:
    for a, b in pairwise(np.asarray(line, float)):
        out = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a) * wide
        feet = [[np.array([p[0], floor(*spot) - 0.1, p[1]]) for p in (spot - out, spot + out)] for spot in (a, b)]
        tops = [np.array([spot[0], floor(*spot) + tall, spot[1]]) for spot in (a, b)]
        for k in (0, 1):
            face = [feet[0][k], feet[1][k], tops[1], tops[0]]
            builder.add_fan(face if np.cross(face[1] - face[0], face[2] - face[0])[1] > 0 else face[::-1], leaf)


def leafy_hedge(builder, line: list[tuple], floor, tall: float, wide: float, leaf: np.ndarray, name: str, level: int) -> None:
    rng = random.Random(name)
    if level == 2:
        ridge(builder, line, floor, tall, wide, leaf)
        return
    gap, sides, rows = ((0.62, 6, 4), (0.95, 5, 3))[level]
    spots = curved(line, gap, 1)
    for a, b in pairwise(spots):
        x, z = (a + b)[:2] / 2 + np.array([rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06)])
        way = np.abs(b - a)[:2]
        long = float(np.linalg.norm(way))
        run = way / long
        reach = run * long * 0.78 + (1.0 - run) * wide * rng.uniform(0.85, 1.15)
        high = tall * rng.uniform(0.86, 1.14)
        foot = min(floor(x + dx, z + dz) for dx in (-reach[0] * 0.6, reach[0] * 0.6) for dz in (-reach[1] * 0.6, reach[1] * 0.6))
        top = floor(x, z) + high
        middle = (foot - 0.12 + top) / 2
        small_greenery.blob(builder, (x, middle, z), (reach[0], top - middle, reach[1]), leaf * rng.uniform(0.92, 1.08), rng, sides, rows, 0.17 if level == 0 else 0.08, HEDGE_SHADES)


def open_leaf(builder, hinge: tuple, tip: tuple, low: float, high: float, thick: float, tone: np.ndarray, band: np.ndarray, bands: int = 2) -> None:
    a, b = np.asarray(hinge, float), np.asarray(tip, float)
    out = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a) * thick / 2

    def slab(y0: float, y1: float, grow: float, colour: np.ndarray) -> None:
        ring = [a - out * grow, b - out * grow, b + out * grow, a + out * grow]
        heart = (a + b) / 2
        for p, q in pairwise([*ring, ring[0]]):
            face = [np.array([p[0], y0, p[1]]), np.array([q[0], y0, q[1]]), np.array([q[0], y1, q[1]]), np.array([p[0], y1, p[1]])]
            away = (p + q) / 2 - heart
            builder.add_fan(face if np.cross(face[1] - face[0], face[2] - face[0]) @ np.array([away[0], 0.0, away[1]]) > 0 else face[::-1], colour)
        lid = [np.array([p[0], y1, p[1]]) for p in ring]
        builder.add_fan(lid if np.cross(lid[1] - lid[0], lid[2] - lid[0])[1] > 0 else lid[::-1], colour)

    slab(low, high, 1.0, tone)
    for k in range(bands):
        y = low + (high - low) * (k + 0.5) / bands
        slab(y - (high - low) * 0.05, y + (high - low) * 0.05, 1.7, band)
