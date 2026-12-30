from __future__ import annotations

import random

import numpy as np

from tools.house_lab import small_ground, small_ways


def shade(code: str) -> np.ndarray:
    return np.array([int(code[k:k + 2], 16) for k in (0, 2, 4)]) / 255.0


COBBLES = tuple(shade(code) for code in ("7d705c", "72664f", "867a65", "6a5f4c", "77705f", "5f6769"))
COBBLE_SHARES = (5, 4, 4, 3, 3, 2)
JOINT = shade("453d31")
MEAN = shade("665b49")
BASE, STONE = (0.05, 0.07, 0.17), 0.07
ROW, LONG, GAP = 0.33, 0.55, 0.045
FAR_WIDE = 1.15
UP = np.array([0.0, 1.0, 0.0])


def side_of(spots: list[np.ndarray], i: int) -> np.ndarray:
    way = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)])[:2]
    return np.array([-way[1], way[0]]) / np.linalg.norm(way)


def flat(builder, corners: list[np.ndarray], tone: np.ndarray) -> None:
    turned = np.cross(corners[1] - corners[0], corners[2] - corners[0])[1]
    builder.add_fan(corners if turned > 0 else corners[::-1], tone)


def cobbled(builder, line: tuple, floor, lod: int, name: str) -> None:
    spots = [np.array(line[0]), *(np.array(spot) * (1.0, 1.0, FAR_WIDE) for spot in line[2:-1:2]), np.array(line[-1])] if lod == 2 else small_ways.curved(line, (ROW, 0.9)[lod])
    sides = [side_of(spots, i) for i in range(len(spots))]
    strips = (6, 4, 1)[lod]
    grounds = [[floor(*(float(v) for v in spot[:2] + side * spot[2] * (2.0 * k / strips - 1.0))) for k in range(strips + 1)]
               for spot, side in zip(spots, sides, strict=True)]

    def at(row: int, along: float, share: float, lift: float) -> np.ndarray:
        ends = [spots[i][:2] + sides[i] * spots[i][2] * share for i in (row, row + 1)]
        levels = [float(np.interp((share + 1.0) * strips / 2.0, range(strips + 1), grounds[i])) for i in (row, row + 1)]
        x, z = ends[0] * (1.0 - along) + ends[1] * along
        return np.array([x, levels[0] * (1.0 - along) + levels[1] * along + lift, z])

    rng = random.Random(name)
    inset = 0.93 if lod == 0 else 1.0
    for row in range(len(spots) - 1):
        for k in range(strips):
            low, high = inset * (2.0 * k / strips - 1.0), inset * (2.0 * (k + 1) / strips - 1.0)
            tone = JOINT if lod == 0 else MEAN * rng.uniform(0.88, 1.12)
            flat(builder, [at(row, 0.0, low, BASE[lod]), at(row, 0.0, high, BASE[lod]), at(row, 1.0, high, BASE[lod]), at(row, 1.0, low, BASE[lod])], tone)
        if lod:
            continue
        half = spots[row][2]
        left = -half + rng.uniform(-0.12, 0.1)
        end = half + rng.uniform(-0.1, 0.12)
        while left < end - 0.12:
            right = min(end, left + LONG * rng.uniform(0.7, 1.3))
            if end - right < 0.16:
                right = end
            tone = rng.choices(COBBLES, COBBLE_SHARES)[0] * rng.uniform(0.92, 1.08)
            edge = GAP / 2 / ROW
            west, east = (left + GAP / 2) / half, (right - GAP / 2) / half
            flat(builder, [at(row, edge, west, STONE), at(row, edge, east, STONE), at(row, 1.0 - edge, east, STONE), at(row, 1.0 - edge, west, STONE)], tone)
            left = right


def marks(land, line: tuple) -> list[list[float]]:
    return small_ground.land_marks(land, [spot[:2] for spot in small_ways.curved(line, 0.5)])

