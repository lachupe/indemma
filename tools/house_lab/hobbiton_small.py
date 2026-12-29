from __future__ import annotations

import argparse
import hashlib
import math
import random
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.house_lab import small_greenery, small_ground, small_ways
from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets/house_parts/small_towns"
CENTRE = (162.0, -74.0)
LIMITS = (20000, 5000, 300)
SUFFIXES = ("", "_LOD1", "_LOD2")
HALF = 7.45
GRID = (64, 30, 9)
HILL = (-0.4, 0.0)
HILL_REACH = (3.8, 3.1, 3.5, 3.4)
HILL_TALL = 2.0
STEP_HIGH = 0.5
FIRST_CELL = (159.0, -56.0)
PER_CELL = 2.0

GRASS = srgb_hex("6f8a3c")
GRASS_DEEP = srgb_hex("587536")
TURF_LIGHT = srgb_hex("7a9642")
EARTH = srgb_hex("7d6444")
MUD = srgb_hex("55432f")
ROAD = srgb_hex("9c8460")
PLASTER = srgb_hex("d9c59a")
STONE = srgb_hex("a59f90")
TIMBER = srgb_hex("8a6b47")
ROOF_WOOD = srgb_hex("6b5138")
IRON = srgb_hex("3f4044")
BRASS = srgb_hex("c9a546")
GLASS = srgb_hex("3f5560")
DARK = srgb_hex("241d18")
FIRE = srgb_hex("e0782a")
HAY = srgb_hex("c4aa57")
BARK = srgb_hex("6a5238")
LEAF = srgb_hex("4f7030")
FRUIT_LEAF = srgb_hex("628636")
GREEN_DOOR = srgb_hex("3e7a34")
BRIGHT_DOOR = srgb_hex("4f9a3a")
PURPLE_DOOR = srgb_hex("68437c")
YELLOW_DOOR = srgb_hex("c29a3a")
BLUE_DOOR = srgb_hex("45667f")
BROWN_DOOR = srgb_hex("7c5434")
FADED_DOOR = srgb_hex("8d8a7a")


def bed(cx: float, cy: float) -> tuple[float, float]:
    return (cx - FIRST_CELL[0]) * PER_CELL, -(cy - FIRST_CELL[1]) * PER_CELL


ENTRANCE, FOOT, FORGE, ROW_NEAR, ROW_MIDDLE, ROW_FAR = bed(159, -59), bed(159, -58), bed(160, -58), bed(158, -58), bed(157, -58), bed(156, -58)
GRANGE, GAMGEE_GARDEN = bed(158, -59), bed(156, -57)
EAST_ROAD, OVERHILL_EAST, OVERHILL = bed(160, -56), bed(160, -55), bed(159, -55)
PURPLE, PEN, GREEN_HOME, DESERTED, SOCIETY = bed(161, -57), bed(161, -56), bed(161, -55), bed(158, -55), bed(160.5, -54)
CREST_TURN = (0.5, -2.4)
BAG_END_GATE = (-0.5, 1.6)

SOUTH_EDGE, NORTH_EDGE = (ENTRANCE[0], HALF), (OVERHILL[0], -HALF)
LANES = {
    "road": ([SOUTH_EDGE, ENTRANCE, FOOT, (0.02, 3.1), (0.35, 2.4), (0.95, 2.02), (1.6, 1.72), (2.0, 1.1), EAST_ROAD, (2.1, -1.1),
              (1.8, -1.8), (1.15, -2.1), CREST_TURN, (0.08, -3.0), (-0.1, -3.9), (-0.1, -4.6), NORTH_EDGE], 0.62),
    "bagshot": ([FOOT, ROW_NEAR, (-3.1, 4.12), ROW_MIDDLE, (-5.0, 3.85), ROW_FAR], 0.4),
    "forge": ([FOOT, (1.3, 4.05), (FORGE[0] - 0.2, FORGE[1])], 0.36),
    "grange": ([(0.0, 5.6), (-0.6, 5.95), (GRANGE[0] + 0.75, GRANGE[1])], 0.3),
    "twofoot": ([ROW_MIDDLE, (-4.05, 3.1), (-3.85, 2.3), (-3.95, 1.55)], 0.2),
    "gamgee": ([ROW_FAR, (-5.95, 3.2), (-5.8, 2.4), (-5.55, 1.7)], 0.2),
    "west": ([CREST_TURN, (-0.8, -2.15), (DESERTED[0] + 0.55, DESERTED[1])], 0.3),
    "east": ([OVERHILL_EAST, (2.8, -1.45), (GREEN_HOME[0] - 0.5, GREEN_HOME[1] + 0.5)], 0.3),
    "sealed": ([(1.6, 1.72), (2.55, 2.75), (PURPLE[0] - 0.1, PURPLE[1] + 0.75)], 0.22),
    "society": ([OVERHILL_EAST, (2.3, -2.8), (SOCIETY[0], SOCIETY[1] + 0.3)], 0.3),
    "summit": ([CREST_TURN, (0.7, -1.35), (0.75, -0.25), (0.85, 0.9), (0.4, 1.75), (-0.1, 1.85), BAG_END_GATE], 0.3),
}

ROW_Z = 2.95
HOMES = (
    ("gamgee", (-5.55, 1.45), (0.0, 1.0), 1.25, 0.42, YELLOW_DOOR, (-0.34, -0.2, 0.22, 0.36), "home"),
    ("twofoot", (-3.95, 1.3), (0.0, 1.0), 1.3, 0.43, BLUE_DOOR, (-0.34, 0.22, 0.36), "home"),
    ("row-end", (-6.3, ROW_Z - 0.1), (0.0, 1.0), 0.66, 0.4, BROWN_DOOR, (0.3,), "home"),
    ("row-2", (-5.4, ROW_Z - 0.05), (0.0, 1.0), 0.62, 0.38, BLUE_DOOR, (-0.3,), "home"),
    ("row-far", (-4.55, ROW_Z), (0.0, 1.0), 0.7, 0.42, GREEN_DOOR, (0.3,), "home"),
    ("row-4", (-3.45, ROW_Z + 0.05), (0.0, 1.0), 0.62, 0.38, YELLOW_DOOR, (0.3,), "home"),
    ("row-middle", (-2.6, ROW_Z + 0.1), (0.0, 1.0), 0.72, 0.43, BROWN_DOOR, (-0.31,), "home"),
    ("row-6", (-1.65, ROW_Z + 0.05), (0.0, 1.0), 0.64, 0.39, FADED_DOOR, (0.3,), "home"),
    ("bag-end", (-0.5, 1.05), (0.0, 1.0), 1.55, 0.66, GREEN_DOOR, (-0.36, -0.2, 0.25, 0.38), "bag-end"),
    ("sealed", (PURPLE[0] + 0.45, PURPLE[1] + 0.2), (-0.6, 0.8), 0.8, 0.39, PURPLE_DOOR, (0.3,), "sealed"),
    ("green-home", (GREEN_HOME[0], GREEN_HOME[1]), (-0.6, 0.8), 0.85, 0.4, BRIGHT_DOOR, (0.27,), "large-window"),
    ("deserted", (DESERTED[0], DESERTED[1]), (1.0, 0.0), 0.75, 0.4, FADED_DOOR, (-0.3, 0.3), "worn"),
    ("society", (SOCIETY[0] + 0.1, SOCIETY[1] - 0.2), (0.0, 1.0), 1.4, 0.45, BROWN_DOOR, (-0.34, 0.2, 0.36), "home"),
    ("overhill-west", (-1.3, -3.55), (1.0, 0.0), 0.62, 0.38, BROWN_DOOR, (0.3,), "home"),
    ("overhill-mid", (-1.45, -4.4), (1.0, 0.0), 0.66, 0.4, GREEN_DOOR, (-0.3,), "home"),
    ("overhill-north", (-1.35, -5.25), (1.0, 0.0), 0.6, 0.37, BLUE_DOOR, (0.3,), "home"),
    ("overhill-far", (1.4, -5.35), (-0.8, 0.6), 0.62, 0.38, YELLOW_DOOR, (0.3,), "home"),
    ("overhill-low", (1.35, -4.2), (-0.8, 0.6), 0.66, 0.4, BROWN_DOOR, (-0.3,), "home"),
)
FORGE_HOUSE = (FORGE[0] + 0.05, FORGE[1] - 0.6, FORGE[0] + 1.15, FORGE[1] + 0.35)
GRANGE_HOUSE = (GRANGE[0] - 0.55, GRANGE[1] - 0.5, GRANGE[0] + 0.45, GRANGE[1] + 0.5)
BANKS = (
    ((-4.15, 2.5), (2.8, 0.95), 0.62, 4),
    ((-4.5, 0.6), (2.6, 1.7), 1.0, 4),
    ((-2.55, 0.1), (1.9, 2.1), 1.1, 4),
    ((1.1, -0.9), (1.5, 1.6), 0.85, 2),
    ((-2.15, -4.4), (0.95, 1.7), 0.55, 2),
)
FRONT_FLAT, FRONT_RISE = 0.17, 0.22
LONE = ("sealed", "green-home", "overhill-far", "overhill-low")


def smooth(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def keep(x: float, z: float) -> float:
    turn = math.atan2(z, x)
    wobble = 0.035 * math.sin(3.0 * turn + 0.8) + 0.025 * math.sin(7.0 * turn + 2.2) + 0.014 * math.sin(13.0 * turn + 0.4)
    share = (abs(x / HALF) ** 2.6 + abs(z / HALF) ** 2.6) ** (1.0 / 2.6)
    return min((0.985 + wobble - share) * HALF, HALF - max(abs(x), abs(z)))


def hill(x: float, z: float) -> float:
    west, east, south, north = HILL_REACH
    dx, dz = x - HILL[0], z - HILL[1]
    turn = math.atan2(dz, dx)
    uneven = 1.0 + 0.09 * math.sin(3.0 * turn + 1.1) + 0.06 * math.sin(5.0 * turn + 0.3)
    reach = math.hypot(dx / (east if dx > 0 else west), dz / (south if dz > 0 else north)) / uneven
    return HILL_TALL * max(0.0, 1.0 - reach * reach) ** 1.45


def banks(x: float, z: float) -> float:
    found = []
    for (cx, cz), (rx, rz), tall, crisp in BANKS:
        reach = ((x - cx) / rx) ** 2 + abs((z - cz) / rz) ** (crisp if z > cz else 2)
        found.append(tall * smooth((1.0 - reach) * 1.1))
    return max(found)


def land_form(x: float, z: float) -> float:
    main, side = hill(x, z), banks(x, z)
    joined = max(main, side) + 0.3 * min(main, side)
    face_south = smooth((z + 0.4) / 1.0) * smooth((-x - 0.6) / 0.9) * smooth(joined / 0.5)
    stepped = joined + 0.055 * math.sin(math.tau * joined / STEP_HIGH) * face_south
    rough = 0.045 * small_ground.wander(1.9 * x, 1.9 * z) * smooth(joined / 0.6)
    return max(0.0, stepped + rough)


SILLS = tuple(land_form(row[1][0] + row[2][0] * 0.05, row[1][1] + row[2][1] * 0.05) for row in HOMES)


def height(x: float, z: float) -> float:
    high = land_form(x, z)
    for row, sill in zip(HOMES, SILLS, strict=True):
        _, at, facing, wide, tall = row[:5]
        ahead = (x - at[0]) * facing[0] + (z - at[1]) * facing[1]
        across = abs((x - at[0]) * facing[1] - (z - at[1]) * facing[0])
        if across > wide / 2 + 0.6 or ahead > 0.6 or ahead < -1.5:
            continue
        back = -ahead
        side = 1.0 - smooth((across - wide / 2) / 0.6)
        court = side * (1.0 - smooth((-back - 0.05) / 0.45)) * (1.0 - smooth((back - FRONT_FLAT) / FRONT_RISE))
        high += (sill - high) * court
        lone = row[0] in LONE
        dome = max(0.0, 1.0 - (across / (wide / 2 + 0.55)) ** 2) ** (1.3 if lone else 0.6)
        cover = sill + (tall + (0.02 if lone else 0.08)) * dome * (1.0 - smooth((back - (0.3 if lone else 0.55)) / (1.2 if lone else 0.9)))
        raised = smooth((back - FRONT_FLAT) / FRONT_RISE)
        high += max(0.0, cover - high) * raised * smooth(way_reach(x, z) / 0.3) * smooth(keep(x, z) / 0.8)
    ragged = 0.009 * small_ground.wander(2.6 * x, 2.6 * z) * (1.0 - smooth(keep(x, z) / 2.2))
    return high - 0.02 + 0.035 * smooth(keep(x, z) / 1.5) + ragged


def laid(x: float, z: float, level: int) -> float:
    cells = GRID[level]
    wide = 2.0 * HALF / cells
    i = min(cells - 1, max(0, int((x + HALF) / wide)))
    j = min(cells - 1, max(0, int((z + HALF) / wide)))
    fx, fz = (x + HALF) / wide - i, (z + HALF) / wide - j
    west, north = -HALF + i * wide, -HALF + j * wide
    near_left, near_right = height(west, north + wide), height(west + wide, north)
    if fx + fz >= 1.0:
        corner = height(west + wide, north + wide)
        return corner + (1.0 - fx) * (near_left - corner) + (1.0 - fz) * (near_right - corner)
    corner = height(west, north)
    return corner + fx * (near_right - corner) + fz * (near_left - corner)


def on_ground(level: int):
    return lambda x, z: laid(float(x), float(z), level)


def slope(x: float, z: float) -> np.ndarray:
    step = 0.12
    lean = np.array([(height(x - step, z) - height(x + step, z)) / (2 * step), 1.0, (height(x, z - step) - height(x, z + step)) / (2 * step)])
    return lean / np.linalg.norm(lean)


def way_reach(x: float, z: float) -> float:
    found = 9.0
    for line, wide in LANES.values():
        for a, b in pairwise(line):
            run = np.subtract(b, a)
            along = min(1.0, max(0.0, float(np.subtract((x, z), a) @ run / (run @ run))))
            found = min(found, float(np.linalg.norm(np.subtract((x, z), a) - run * along)) - wide / 2)
    return found


def ground_tone(patch: np.ndarray, x: float, z: float) -> np.ndarray:
    land = small_ground.painted(patch, x, z)
    inner = smooth(keep(x, z) / 1.9)
    rise = smooth(land_form(x, z) / 1.6)
    drift = max(-1.0, min(1.0, small_ground.wander(0.8 * x, 0.8 * z)))
    green = (GRASS * (1.0 - rise) + TURF_LIGHT * rise) * (1.0 + 0.09 * drift) + (GRASS_DEEP - GRASS) * 0.5 * max(0.0, small_ground.wander(2.3 * z, 2.3 * x))
    colour = land + (green - land) * inner * (0.15 + 0.75 * rise)
    flat = 1.0 - smooth(land_form(x, z) / 0.5)
    colour = colour * (1.0 - flat * np.array([0.04, 0.045, 0.09])) * (1.0 + 0.06 * flat * small_ground.wander(5.3 * x, 5.3 * z))
    worn = 0.0
    for row in HOMES:
        at, facing = row[1], row[2]
        near = math.hypot(x - at[0] - facing[0] * 0.14, z - at[1] - facing[1] * 0.14)
        before = smooth(((x - at[0]) * facing[0] + (z - at[1]) * facing[1]) / 0.12)
        worn = max(worn, 0.7 * smooth((0.42 - near) / 0.26) * before)
    return colour + (EARTH * 1.12 - colour) * worn * inner


def face(builder, corners: list, colour: np.ndarray, toward) -> None:
    corners = [np.asarray(c, float) for c in corners]
    for b, c in pairwise(corners[1:]):
        if np.cross(b - corners[0], c - corners[0]) @ np.asarray(toward, float) >= 0:
            builder.add_tri(corners[0], b, c, colour)
        else:
            builder.add_tri(corners[0], c, b, colour)


def box(builder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall: np.ndarray, top: np.ndarray | None = None) -> None:
    builder.add_box(x0, y0, z0, x1, y1, z1, wall, top)


def bridged(rows: list, level: int) -> list:
    raised = [[0.0] * len(row) for row in rows]
    for j, row in enumerate(rows):
        for k in range(len(row)):
            for dj, dk in ((1, 0), (0, 1), (1, 1)):
                if j + dj >= len(rows) or k + dk >= len(row):
                    continue
                a, b = row[k][0], rows[j + dj][k + dk][0]
                for share in (0.25, 0.5, 0.75):
                    mid = a + (b - a) * share
                    short = laid(float(mid[0]), float(mid[2]), level) + 0.004 - mid[1]
                    raised[j][k] = max(raised[j][k], short)
                    raised[j + dj][k + dk] = max(raised[j + dj][k + dk], short)
    return [[(point + (0.0, up, 0.0), colour, normal) for (point, colour, normal), up in zip(row, ups, strict=True)] for row, ups in zip(rows, raised, strict=True)]


def draped(builder, rows: list) -> None:
    for a, b in pairwise(rows):
        for k in range(len(a) - 1):
            for one, two, three in ((a[k], a[k + 1], b[k + 1]), (a[k], b[k + 1], b[k])):
                if np.cross(two[0] - one[0], three[0] - one[0])[1] < 0:
                    two, three = three, two
                builder.add_tri(one[0], two[0], three[0], one[1], two[1], three[1], one[2], two[2], three[2])


def strip(builder, line: list, wide: float, tone: np.ndarray, level: int, ground=None, lift: float = 0.022) -> None:
    spots = [spot for spot in small_ways.curved(line, (0.25, 0.42, 0.9)[level], 2 if level < 2 else 1) if keep(float(spot[0]), float(spot[1])) > 0.12]
    across = ((-0.66, -0.36, 0.0, 0.36, 0.66), (-0.55, 0.0, 0.55), (-0.5, 0.5))[level]
    rows = []
    for i, spot in enumerate(spots):
        way = spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        near, far = (height(float(x), float(z)) for x, z in (spot - side * 0.2, spot + side * 0.2))
        narrow = wide * (1.0 - 0.3 * smooth(land_form(float(spot[0]), float(spot[1])) / 0.8)) / math.hypot(1.0, (far - near) / 0.4)
        row = []
        for u in across:
            x, z = (float(v) for v in spot + side * u * narrow)
            colour = tone * (1.0 + 0.06 * small_ground.wander(4.0 * x, 4.0 * z))
            if ground is not None:
                under = ground(x, z)
                shown = smooth(keep(x, z) / 1.2) * (0.0 if abs(u) > 0.5 else 0.75 if abs(u) > 0.3 else 1.0)
                if level:
                    shown = smooth(keep(x, z) / 1.2) * 0.85
                colour = under + (colour - under) * shown
            out = smooth(keep(x, z) / 1.2)
            y = laid(x, z, level) + (lift, 0.08, 0.14)[level] * (1.0 if abs(u) < 0.5 or level else 0.35) * out - 0.008 * (1.0 - out)
            row.append((np.array([x, y, z]), np.clip(colour, 0.0, 1.0), slope(x, z)))
        rows.append(row)
    draped(builder, bridged(rows, level))


def plot(builder, corners: list, tone: np.ndarray, level: int, ground) -> None:
    a, b, c, d = (np.array(p, float) for p in corners)
    cells = (5, 3)[level]
    rows = []
    for j in range(cells):
        t = j / (cells - 1)
        row = []
        for i in range(cells):
            s = i / (cells - 1)
            x, z = (float(v) for v in (a * (1 - s) + b * s) * (1 - t) + (d * (1 - s) + c * s) * t)
            edge = min(s, 1 - s, t, 1 - t)
            colour = tone * (1.0 + 0.07 * small_ground.wander(5.0 * x, 5.0 * z))
            if edge == 0.0:
                colour = (colour + ground(x, z)) / 2
            row.append((np.array([x, laid(x, z, level) + (0.022, 0.07)[level], z]), np.clip(colour, 0.0, 1.0), slope(x, z)))
        rows.append(row)
    draped(builder, bridged(rows, level))


class Front:
    def __init__(self, at: tuple, facing: tuple, sill: float) -> None:
        self.out = np.array([facing[0], 0.0, facing[1]])
        self.side = np.array([facing[1], 0.0, -facing[0]])
        self.foot = np.array([at[0], sill, at[1]])

    def at(self, across: float, up: float, ahead: float) -> np.ndarray:
        return self.foot + self.side * across + np.array([0.0, up, 0.0]) + self.out * ahead

    def disc(self, builder, across: float, up: float, radius: float, ahead: float, colour: np.ndarray, sides: int) -> None:
        ring = [self.at(across + radius * math.cos(math.tau * k / sides), up + radius * math.sin(math.tau * k / sides), ahead) for k in range(sides)]
        face(builder, ring, colour, self.out)

    def plate(self, builder, across: float, up: float, wide: float, tall: float, ahead: float, colour: np.ndarray, lean: float = 0.0) -> None:
        turn = np.array([math.cos(lean), math.sin(lean)])
        rise = np.array([-turn[1], turn[0]])
        corners = [turn * u * wide / 2 + rise * v * tall / 2 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        face(builder, [self.at(across + c[0], up + c[1], ahead) for c in corners], colour, self.out)


def arch(k: int, sides: int, wide: float, high: float, full: tuple = (0.72, 0.75)) -> tuple[float, float]:
    turn = math.pi * k / sides
    across, up = math.cos(turn), math.sin(turn)
    return math.copysign(abs(across) ** full[0], across) * wide / 2, max(up, 0.0) ** full[1] * high


def brow(builder, front: Front, wide: float, high: float, tone, level: int) -> None:
    sides = (10, 6)[level]
    rings = (((0.06, 1.03, 1.03, 0.0, (0.72, 0.75)), (0.0, 1.17, 1.17, 0.015, (0.8, 0.8)), (-0.2, 1.5, 1.16, 0.01, (1.0, 0.95)), (-0.62, 1.4, 0.85, 0.0, (1.0, 1.0))),
             ((0.06, 1.03, 1.03, 0.0, (0.72, 0.75)), (-0.14, 1.38, 1.18, 0.01, (0.95, 0.9)), (-0.62, 1.4, 0.85, 0.0, (1.0, 1.0))))[level]
    points, tones = [], []
    for n, (ahead, broad, tall, extra, full) in enumerate(rings):
        for k in range(sides + 1):
            across, up = arch(k, sides, wide * broad, high * tall, full)
            crown = math.sin(math.pi * k / sides)
            back = ahead * (0.3 + 0.7 * crown) if n == len(rings) - 1 else ahead - 0.12 * (1.0 - crown) * min(n, 2)
            point = front.at(across, up + extra, back)
            x, z = float(point[0]), float(point[2])
            if n == len(rings) - 1:
                point[1] = laid(x, z, level) - 0.03
            elif k in (0, sides):
                point[1] = front.foot[1] - 0.07 if n == 0 else min(front.foot[1], laid(x, z, level)) - 0.04
            points.append(point)
            tones.append(tone(x, z) * (0.8, 1.06, 1.0, 1.0)[min(n + (level if n else 0), 3)])
    heart = front.at(0.0, 0.0, -0.3)
    triangles = []
    for n in range(len(rings) - 1):
        for k in range(sides):
            a, b, c, d = (n * (sides + 1) + k, n * (sides + 1) + k + 1, (n + 1) * (sides + 1) + k + 1, (n + 1) * (sides + 1) + k)
            for tri in ((a, b, c), (a, c, d)):
                p, q, r = (points[at] for at in tri)
                away = (p + q + r) / 3 - heart
                triangles.append(tri if np.cross(q - p, r - p) @ away > 0 else (tri[0], tri[2], tri[1]))
    small_greenery.smooth_mesh(builder, np.array(points), triangles, np.clip(np.array(tones), 0.0, 1.0))


def round_window(builder, front: Front, across: float, up: float, size: float, pane: np.ndarray, level: int, bars: bool) -> None:
    if level == 0:
        front.disc(builder, across, up, size * 1.35, 0.016, TIMBER, 8)
    front.disc(builder, across, up, size, 0.026, pane, (8, 5)[level])
    if bars and level == 0:
        front.plate(builder, across, up, size * 2.0, 0.014, 0.034, TIMBER)
        front.plate(builder, across, up, 0.014, size * 2.0, 0.036, TIMBER)


def smial(builder, index: int, level: int, tone) -> None:
    name, at, facing, wide, high, door, windows, kind = HOMES[index]
    rng = random.Random("hobbiton|" + name)
    front = Front(at, facing, SILLS[index])
    worn = kind == "worn"
    sides = (10, 6)[level]
    wall = [front.at(*arch(k, sides, wide, high), 0.0) for k in range(sides + 1)]
    wall[0] = wall[0] - (0.0, 0.07, 0.0)
    wall[-1] = wall[-1] - (0.0, 0.07, 0.0)
    plaster = PLASTER * (0.74 if worn else 1.0)
    face(builder, wall, plaster, front.out)
    brow(builder, front, wide, high, tone, level)
    radius = 0.225 if kind == "bag-end" else min(high * 0.4, 0.19)
    door_at = -wide * 0.14 if kind == "large-window" else 0.0
    sides = (12, 7)[level]
    if level == 0:
        front.disc(builder, door_at, radius, radius * 1.2, 0.014, STONE * 1.05, sides)
    front.disc(builder, door_at, radius, radius, 0.028, door * (1.0 if not worn else 0.85), sides)
    if level == 0:
        front.disc(builder, door_at, radius, radius * 0.13, 0.04, BRASS, 6)
        front.plate(builder, door_at, 0.012, radius * 2.3, 0.035, 0.05, STONE * 0.86)
    for place in windows:
        size = 0.12 if kind == "large-window" else 0.1 if kind == "bag-end" else 0.072
        round_window(builder, front, wide * place, high * 0.46, size, DARK if worn else GLASS, level, not worn)
    if level:
        return
    if kind == "bag-end":
        for turn in (-1, 1):
            front.plate(builder, turn * radius * 1.5, radius * 0.95, 0.035, radius * 2.1, 0.02, TIMBER * 0.8)
    if kind == "sealed":
        front.plate(builder, 0.02, radius * 1.25, radius * 1.3, radius * 0.85, 0.052, PLASTER * 1.1, -0.12)
        for k in range(3):
            front.plate(builder, 0.02, radius * 1.25 + (1 - k) * radius * 0.21, radius * (1.0 - 0.15 * k), radius * 0.09, 0.058, DARK, -0.12)
        for turn in (math.tau * k / 8 for k in range(8)):
            front.disc(builder, door_at + radius * 0.84 * math.cos(turn), radius + radius * 0.84 * math.sin(turn), 0.014, 0.042, IRON, 4)
    if worn:
        for _ in range(4):
            front.plate(builder, rng.uniform(-wide * 0.3, wide * 0.3), rng.uniform(0.1, high * 0.75), rng.uniform(0.08, 0.17), rng.uniform(0.03, 0.07), 0.044,
                        plaster * 0.7, rng.uniform(-0.6, 0.6))


def chimneys(builder, level: int) -> None:
    for row in HOMES:
        name, at, facing, wide = row[:4]
        if name not in ("gamgee", "twofoot", "bag-end", "society", "row-end", "row-far", "row-middle", "overhill-mid", "green-home", "sealed", "overhill-far", "overhill-low"):
            continue
        x, z = at[0] - facing[0] * 0.55 + facing[1] * wide * 0.28, at[1] - facing[1] * 0.55 - facing[0] * wide * 0.28
        low = laid(x, z, level)
        box(builder, x - 0.045, low - 0.06, z - 0.045, x + 0.045, low + 0.17, z + 0.045, STONE * 0.85, DARK)


def south_window(builder, x: float, z: float, up: float, wide: float, tall: float, pane: np.ndarray, level: int) -> None:
    def sheet(across: float, high: float, ahead: float, tone: np.ndarray, side: float = 0.0, lift: float = 0.0) -> None:
        corners = [(x + side + u * across / 2, up + lift + v * high / 2, z + ahead) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        face(builder, corners, tone, (0, 0, 1))

    if level:
        sheet(wide, tall, 0.012, pane)
        return
    sheet(wide + 0.07, tall + 0.07, 0.01, ROOF_WOOD * 0.8)
    sheet(wide, tall, 0.018, pane)
    sheet(0.025, tall, 0.026, ROOF_WOOD * 0.8)
    sheet(wide, 0.025, 0.028, ROOF_WOOD * 0.8)
    sheet(wide + 0.11, 0.045, 0.03, PLASTER * 0.85, lift=-tall / 2 - 0.045)


def forge(builder, level: int) -> None:
    x0, z0, x1, z1 = FORGE_HOUSE
    eave, ridge, mid = 0.62, 1.1, (z0 + z1) / 2
    box(builder, x0, -0.05, z0, x1, eave, z1, STONE)
    face(builder, [(x0 - 0.08, eave, z1 + 0.1), (x1 + 0.08, eave, z1 + 0.1), (x1 + 0.08, ridge, mid), (x0 - 0.08, ridge, mid)], ROOF_WOOD, (0, 1, 1))
    face(builder, [(x0 - 0.08, eave, z0 - 0.1), (x1 + 0.08, eave, z0 - 0.1), (x1 + 0.08, ridge, mid), (x0 - 0.08, ridge, mid)], ROOF_WOOD * 0.86, (0, 1, -1))
    for x, way in ((x0, -1), (x1, 1)):
        face(builder, [(x, eave, z0), (x, eave, z1), (x, ridge, mid)], STONE * 0.94, (way, 0, 0))
    if level == 2:
        return
    for across in (0.28, 0.72):
        south_window(builder, x0 + (x1 - x0) * across, z1, 0.33, 0.22, 0.22, FIRE * 0.72, level)
    box(builder, x1 - 0.34, 0.6, mid - 0.15, x1 - 0.09, 1.45, mid + 0.1, STONE * 0.82, DARK)
    face(builder, [(x0 - 0.012, 0.0, mid - 0.25), (x0 - 0.012, 0.0, mid + 0.25), (x0 - 0.012, 0.48, mid + 0.25), (x0 - 0.012, 0.48, mid - 0.25)], DARK, (-1, 0, 0))
    face(builder, [(x0 - 0.02, 0.06, mid - 0.16), (x0 - 0.02, 0.06, mid + 0.06), (x0 - 0.02, 0.28, mid - 0.04)], FIRE, (-1, 0, 0))
    rng = random.Random("hobbiton|scrap")
    for _ in range((22, 6)[level]):
        x, z = x0 - rng.uniform(0.06, 0.34), mid + rng.uniform(0.08, 0.55)
        a, b, c = (np.array([x + rng.uniform(-0.15, 0.15), rng.uniform(0.0, 0.06), z + rng.uniform(-0.15, 0.15)]) for _ in range(3))
        tip = np.array([x, rng.uniform(0.1, 0.3), z])
        tone = IRON * rng.uniform(0.8, 1.5)
        for p, q in ((a, b), (b, c), (c, a)):
            face(builder, [p, q, tip], tone, (p + q + tip) / 3 - np.array([x, 0.05, z]))


def grange(builder, level: int) -> None:
    x0, z0, x1, z1 = GRANGE_HOUSE
    eave = 0.78
    box(builder, x0, -0.05, z0, x1, eave, z1, TIMBER)
    apex = ((x0 + x1) / 2, eave + 0.4, (z0 + z1) / 2)
    corners = [(x0 - 0.07, eave, z0 - 0.07), (x1 + 0.07, eave, z0 - 0.07), (x1 + 0.07, eave, z1 + 0.07), (x0 - 0.07, eave, z1 + 0.07)]
    for k, (a, b) in enumerate(pairwise([*corners, corners[0]])):
        face(builder, [a, b, apex], ROOF_WOOD * (0.9 + 0.06 * k), (np.add(a, b) / 2 - np.array(apex)) + np.array([0, 1.0, 0]))
    if level == 2:
        return
    for across in (0.28, 0.72):
        south_window(builder, x0 + (x1 - x0) * across, z1, 0.4, 0.2, 0.26, GLASS, level)
    if level:
        return
    for k in range(7):
        z = z0 + (z1 - z0) * (k + 0.5) / 7
        face(builder, [(x1 + 0.008, 0.0, z - 0.012), (x1 + 0.008, 0.0, z + 0.012), (x1 + 0.008, eave, z + 0.012), (x1 + 0.008, eave, z - 0.012)], TIMBER * 0.7, (1, 0, 0))
    mid = (z0 + z1) / 2
    face(builder, [(x1 + 0.016, 0.0, mid - 0.17), (x1 + 0.016, 0.0, mid + 0.17), (x1 + 0.016, 0.5, mid + 0.17), (x1 + 0.016, 0.5, mid - 0.17)], BROWN_DOOR * 0.65, (1, 0, 0))


def hedge(builder, line: list, floor, tall: float, wide: float, leaf: np.ndarray, name: str, level: int) -> None:
    rng = random.Random("hobbiton|hedge|" + name)
    spots = small_ways.curved(line, (0.26, 0.8)[min(level, 1)], 2)
    section = ((-1.0, -0.25, 0.72), (-0.86, 0.62, 0.86), (0.0, 1.0, 1.1), (0.86, 0.62, 0.96), (1.0, -0.25, 0.72))
    if level:
        section = (section[0], section[2], section[4])
    rings, shades = [], []
    for i, spot in enumerate(spots):
        way = spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        swell = rng.uniform(0.82, 1.18) * (0.6 if i in (0, len(spots) - 1) else 1.0)
        ring, shade = [], []
        for u, v, light in section:
            x, z = (float(a) for a in spot + side * u * wide * swell)
            ring.append(np.array([x, floor(x, z) + v * tall * swell, z]))
            shade.append(np.clip(leaf * light * rng.uniform(0.92, 1.08), 0.0, 1.0))
        rings.append(ring)
        shades.append(shade)
    count = len(section)
    points = np.array([point for ring in rings for point in ring])
    tones = np.array([tone for shade in shades for tone in shade])
    triangles = []
    for i in range(len(rings) - 1):
        for k in range(count - 1):
            a, b, c, d = i * count + k, i * count + k + 1, (i + 1) * count + k + 1, (i + 1) * count + k
            triangles += [(a, b, c), (a, c, d)]
    last = (len(rings) - 1) * count
    for k in range(1, count - 1):
        triangles += [(0, k + 1, k), (last, last + k, last + k + 1)]
    held = []
    for a, b, c in triangles:
        middle = (points[a] + points[b] + points[c]) / 3
        near = min(range(len(spots)), key=lambda i: float(np.linalg.norm(spots[i] - middle[[0, 2]])))
        heart = np.array([spots[near][0], floor(float(spots[near][0]), float(spots[near][1])) + tall * 0.2, spots[near][1]])
        outward = np.cross(points[b] - points[a], points[c] - points[a]) @ (middle - heart)
        held.append((a, b, c) if outward > 0 else (a, c, b))
    small_greenery.smooth_mesh(builder, points, held, tones)


def gate(builder, level: int) -> None:
    x, z = BAG_END_GATE[0], BAG_END_GATE[1] - 0.04
    floor = on_ground(level)
    posts = (x - 0.19, x + 0.19)
    for at in posts:
        low = floor(at, z)
        box(builder, at - 0.022, low - 0.08, z - 0.022, at + 0.022, low + 0.27, z + 0.022, IRON)
    low = floor(x, z)
    for up in (0.07, 0.21):
        box(builder, posts[0], low + up, z - 0.01, posts[1], low + up + 0.018, z + 0.01, IRON)
    for k in range(5 if level == 0 else 2):
        at = posts[0] + (posts[1] - posts[0]) * (k + 1) / (6 if level == 0 else 3)
        box(builder, at - 0.008, low + 0.02, z - 0.008, at + 0.008, low + 0.25, z + 0.008, IRON * 1.2)
    for side, sign in ((posts[0], -1), (posts[1], 1)):
        hedge(builder, [(side + sign * 0.06, z), (side + sign * 0.55, z - 0.08), (side + sign * 0.75, z - 0.35)], floor, 0.2, 0.08, LEAF,
              f"bag-end|{sign}", level)


def pen(builder, level: int) -> None:
    x, z = PEN[0] + 0.25, PEN[1] + 0.25
    corners = [(x - 0.7, z - 0.65), (x + 0.7, z - 0.65), (x + 0.7, z + 0.65), (x - 0.7, z + 0.65)]
    face(builder, [(cx * 0.96 + x * 0.04, 0.03, cz * 0.96 + z * 0.04) for cx, cz in corners], HAY * 0.82, (0, 1, 0))
    missing = {(0, 1), (1, 0)}
    for side, (a, b) in enumerate(pairwise([*corners, corners[0]])):
        a, b = np.array(a), np.array(b)
        runs = 3 if level == 0 else 2
        for k in range(runs):
            p, q = a + (b - a) * k / runs, a + (b - a) * (k + 1) / runs
            box(builder, p[0] - 0.025, 0.0, p[1] - 0.025, p[0] + 0.025, 0.36, p[1] + 0.025, TIMBER * 0.85)
            if (side, k) in missing:
                continue
            for up in (0.13, 0.27) if level == 0 else (0.24,):
                lo, hi = np.minimum(p, q) - 0.012, np.maximum(p, q) + 0.012
                box(builder, lo[0], up, lo[1], hi[0], up + 0.035, hi[1], TIMBER)
    rng = random.Random("hobbiton|boards")
    for _ in range(5 if level == 0 else 2):
        at = np.array([x + rng.uniform(-0.95, -0.45), 0.045, z + rng.uniform(-0.3, 0.75)])
        turn = rng.uniform(0, math.pi)
        run = np.array([math.cos(turn), 0.0, math.sin(turn)]) * 0.22
        side = np.array([-math.sin(turn), 0.0, math.cos(turn)]) * 0.03
        face(builder, [at - run - side, at + run - side, at + run + side, at - run + side], TIMBER * rng.uniform(0.9, 1.15), (0, 1, 0))


def patch_of(builder, centre: tuple, reach: tuple, tone: np.ndarray, sides: int, rng: random.Random, lift: float = 0.03) -> None:
    ring = []
    for k in range(sides):
        turn = math.tau * k / sides
        x = centre[0] + math.cos(turn) * reach[0] * rng.uniform(0.75, 1.15)
        z = centre[1] + math.sin(turn) * reach[1] * rng.uniform(0.75, 1.15)
        ring.append(np.array([x, height(x, z) + lift, z]))
    middle = np.array([centre[0], height(*centre) + lift, centre[1]])
    for a, b in pairwise([*ring, ring[0]]):
        face(builder, [middle, a, b], tone * rng.uniform(0.93, 1.07), (0, 1, 0))


def flowers(builder, centre: tuple, reach: tuple, count: int, name: str, size: float = 0.038) -> None:
    rng = random.Random("hobbiton|flowers|" + name)
    for _ in range(count):
        x, z = centre[0] + rng.uniform(-reach[0], reach[0]), centre[1] + rng.uniform(-reach[1], reach[1])
        low = height(x, z) - 0.005
        tip = np.array([x, low + size * 1.5, z])
        ring = [np.array([x + math.cos(math.tau * k / 3) * size, low + size * 0.5, z + math.sin(math.tau * k / 3) * size]) for k in range(3)]
        tone = small_greenery.BLOSSOMS[rng.randrange(4)]
        for a, b in pairwise([*ring, ring[0]]):
            face(builder, [a, b, tip], tone, (a + b) / 2 - np.array([x, low, z]))


def front_gardens(builder, level: int, tone) -> None:
    floor = on_ground(level)
    rng = random.Random("hobbiton|front-gardens")
    for k, row in enumerate(each for each in HOMES if each[0].startswith("row-")):
        x, z, half = row[1][0], row[1][1], row[3] / 2 + 0.08
        far = z + 0.62
        crop = (EARTH * 1.05, TURF_LIGHT * 1.1, EARTH * 0.9)[k % 3]
        for turn in (-1, 1):
            inner, outer = x + turn * 0.13, x + turn * half
            plot(builder, [(inner, z + 0.2), (outer, z + 0.2), (outer, far - 0.04), (inner, far - 0.04)], crop, level, tone)
            hedge(builder, [(inner, far), (outer + turn * 0.02, far)], floor, 0.12, 0.05, LEAF * rng.uniform(0.95, 1.15), f"front|{row[0]}|{turn}", level)
            flowers(builder, (x + turn * (half + 0.13) / 2, z + 0.4), ((half - 0.13) / 2 - 0.03, 0.14), (5, 1)[level], f"{row[0]}|{turn}")


TERRACE_PLOTS = (
    ((-3.25, 1.95), (-2.35, 2.1), (-2.4, 2.55), (-3.3, 2.45), "vine"),
    ((-2.15, 2.1), (-1.25, 2.15), (-1.3, 2.62), (-2.2, 2.55), "veg"),
    ((-3.2, 0.55), (-2.25, 0.75), (-2.35, 1.4), (-3.25, 1.2), "veg"),
    ((-2.05, 1.05), (-1.45, 1.2), (-1.55, 1.75), (-2.15, 1.65), "vine"),
    ((-5.35, -0.35), (-4.35, -0.55), (-4.15, 0.15), (-5.2, 0.35), "vine"),
    ((-4.05, -0.7), (-3.15, -0.95), (-2.95, -0.25), (-3.9, -0.05), "veg"),
    ((-0.6, 2.35), (0.3, 2.3), (0.35, 2.85), (-0.55, 2.95), "veg"),
    ((-6.55, 0.55), (-6.0, 0.35), (-5.75, 0.9), (-6.45, 1.0), "veg"),
)


def terraces(builder, level: int, tone) -> None:
    floor = on_ground(level)
    for n, (a, b, c, d, kind) in enumerate(TERRACE_PLOTS):
        rng = random.Random(f"hobbiton|plot|{n}")
        a, b, c, d = (np.array(p) for p in (a, b, c, d))
        plot(builder, [a, b, c, d], EARTH * (1.0 if kind == "vine" else 1.14), level, tone)
        for k in range(3):
            share = (k + 0.5) / 3
            line = [tuple(a + (d - a) * share + (b - a) * 0.06), tuple(b + (c - b) * share - (b - a) * 0.06)]
            if kind == "vine":
                for spot in small_ways.curved(line, (0.2, 0.42)[level], 0):
                    x, z = float(spot[0]), float(spot[1])
                    small_greenery.blob(builder, (x, floor(x, z) + 0.07, z), (0.07, 0.085, 0.06), small_greenery.VINE * rng.uniform(1.0, 1.3), rng, 4, (3, 2)[level], 0.2)
            elif kind == "veg" and level == 0:
                for p, q in pairwise(small_ways.curved(line, 0.33, 0)):
                    small_ways.ridge(builder, [tuple(p), tuple(q)], floor, 0.055, 0.04, (LEAF, TURF_LIGHT, FRUIT_LEAF)[(n + k) % 3] * 1.08)
        hedge(builder, [tuple(d + (0.0, 0.08)), tuple(c + (0.0, 0.08))], floor, 0.15, 0.065, LEAF * rng.uniform(0.9, 1.1), f"plot|{n}", level)


def gardens(builder, level: int) -> None:
    if level == 2:
        return
    rng = random.Random("hobbiton|beds")
    flowers(builder, (GAMGEE_GARDEN[0] + 0.55, 2.05), (0.5, 0.3), (56, 14)[level], "gamgee", 0.048)
    flowers(builder, (GAMGEE_GARDEN[0] - 0.15, 1.95), (0.25, 0.28), (16, 4)[level], "gamgee-w", 0.048)
    floor = on_ground(level)
    plot(builder, [(-4.85, 1.7), (-4.15, 1.72), (-4.15, 2.3), (-4.85, 2.25)], EARTH, level, lambda x, z: EARTH)
    for k in range(5):
        z = 1.77 + k * 0.11
        tone = (LEAF, TURF_LIGHT, FRUIT_LEAF)[k % 3] * (1.0 + 0.05 * (k % 2))
        small_ways.ridge(builder, [(-4.8, z), (-4.2, z)], floor, 0.06, 0.03, tone)
    flowers(builder, (GREEN_HOME[0] - 0.35, GREEN_HOME[1] + 0.6), (0.25, 0.2), (16, 4)[level], "green-home")
    flowers(builder, (GREEN_HOME[0] - 0.35, GREEN_HOME[1] - 0.6), (0.25, 0.2), (16, 4)[level], "green-home-2")
    for k, (x, z) in enumerate(((0.52, 6.6), (-0.55, 6.7), (0.55, 4.9), (-0.52, 5.2), (0.6, 5.8), (-0.55, 4.65))):
        flowers(builder, (x, z), (0.18, 0.4), (10, 2)[level], f"road|{k}")
    patch_of(builder, (PURPLE[0] + 0.1, PURPLE[1] + 0.65), (0.4, 0.3), MUD, 11, rng)
    if level:
        return
    flowers(builder, (PURPLE[0] + 0.35, PURPLE[1] + 1.0), (0.25, 0.14), 12, "trampled", 0.022)


def hedges(builder, level: int) -> None:
    if level == 2:
        return
    lines = (
        [(-0.55, 4.55), (-1.9, 4.55), (-3.0, 4.6), (-3.6, 4.6), (-4.9, 4.4), (-6.4, 4.3)],
        [(2.9, 3.0), (3.0, 4.3), (3.9, 4.8), (5.3, 4.6)], [(5.45, -0.5), (6.5, -0.35)], [(5.4, -0.5), (5.55, 0.7), (5.3, 1.3)],
        [(3.3, -0.75), (5.4, -0.55)], [(-6.6, 1.95), (-6.5, 0.9), (-6.7, 0.0)], [(-4.75, 1.65), (-4.7, 2.3)], [(-0.65, -5.9), (-0.6, -4.9)],
    )
    floor = on_ground(level)
    for k, line in enumerate(lines):
        hedge(builder, line, floor, 0.22, 0.1, LEAF * (0.95 + 0.06 * (k % 4)), f"field|{k}", level)


ELMS = (
    ("road-w1", -1.0, 6.45, 0.5, 1.25), ("road-e1", 0.95, 6.2, 0.55, 1.35), ("road-e2", 1.0, 5.1, 0.48, 1.15), ("road-w2", -0.9, 4.95, 0.38, 0.95),
    ("bag-end", -0.75, -0.2, 1.05, 1.75),
    ("field-1", 5.2, 5.2, 0.55, 1.35), ("field-2", -5.6, 5.3, 0.55, 1.3), ("field-3", -4.3, 5.7, 0.45, 1.05), ("north-1", -4.4, -4.2, 0.65, 1.5), ("north-2", 4.3, -4.9, 0.55, 1.3),
    ("north-3", -3.5, -5.0, 0.45, 1.05), ("east-1", 6.0, 1.0, 0.45, 1.1),
)
FRUIT = ((-2.55, -1.15), (-3.45, -1.45), (-1.7, -1.45), (-4.6, -1.35), (-5.75, -0.75), (-3.0, -2.0), (1.4, 0.35), (-3.9, -2.1), (1.3, -0.85), (-5.1, -1.8),
         (-1.0, -0.95), (-2.2, -0.45), (1.95, 0.15), (-0.2, -1.65))


def cone(builder, x: float, z: float, radius: float, foot: float, tip: float, tone: np.ndarray) -> None:
    low = height(x, z)
    apex = np.array([x, low + tip, z])
    ring = [np.array([x + math.cos(t) * radius, low + foot, z + math.sin(t) * radius]) for t in (math.pi + math.tau * k / 3 for k in range(3))]
    for a, b in pairwise([*ring, ring[0]]):
        face(builder, [a, b, apex], tone, (a + b) / 2 - np.array([x, low + foot, z]))


def soften(builder, first: int, heart: tuple) -> None:
    centre = np.array([-heart[0], heart[1], -heart[2]])
    for base in range(first, len(builder.verts), 3):
        corners = [np.array(builder.verts[base + k]) for k in range(3)]
        flat = np.cross(corners[1] - corners[0], corners[2] - corners[0])
        flat /= np.linalg.norm(flat)
        if flat @ np.array(builder.norms[base]) < 0.0:
            flat = -flat
        for k, corner in enumerate(corners):
            if builder.cols[base + k][1] <= builder.cols[base + k][0]:
                continue
            outward = (corner - centre) / max(float(np.linalg.norm(corner - centre)), 1e-9)
            way = 0.3 * np.array(builder.norms[base + k]) + 0.7 * outward
            way /= np.linalg.norm(way)
            way += flat * max(0.0, 0.3 - float(way @ flat))
            builder.norms[base + k] = tuple(float(v) for v in way / np.linalg.norm(way))


def trees(builder, level: int) -> None:
    if level == 2:
        for _, x, z, radius, high in ELMS[:1] + ELMS[4:10]:
            cone(builder, x, z, radius, high * 0.35, high, LEAF)
        for x, z in (FRUIT[0], FRUIT[4]):
            cone(builder, x, z, 0.3, 0.15, 0.6, FRUIT_LEAF)
        return
    for name, x, z, radius, high in ELMS:
        low = laid(x, z, level)
        first = len(builder.verts)
        small_greenery.elm(builder, (x, low - 0.05, z), low + high * 0.36, low + high, radius, 0.13 if name == "bag-end" else 0.06, BARK, LEAF, level,
                           "hobbiton|" + name, 5 if name == "bag-end" else 3)
        soften(builder, first, (x, low + high * 0.64, z))
    for k, (x, z) in enumerate(FRUIT):
        low = laid(x, z, level)
        first = len(builder.verts)
        small_greenery.elm(builder, (x, low - 0.05, z), low + 0.18, low + 0.55, 0.24, 0.035, BARK, FRUIT_LEAF, level + 1, f"hobbiton|fruit|{k}", 3)
        soften(builder, first, (x, low + 0.36, z))


def far_homes(builder) -> None:
    for name in ("gamgee", "twofoot", "row-end", "row-far", "row-middle", "bag-end", "sealed", "green-home", "society"):
        row, sill = next((row, sill) for row, sill in zip(HOMES, SILLS, strict=True) if row[0] == name)
        front = Front(row[1], row[2], sill)
        wide, high = row[3] * 0.5, row[4]
        corners = [front.at(-wide, -0.05, 0.3), front.at(wide, -0.05, 0.3), front.at(wide * 0.55, high, 0.15), front.at(-wide * 0.55, high, 0.15)]
        face(builder, corners, PLASTER * 0.9, front.out)
        if name == "bag-end":
            face(builder, corners, TURF_LIGHT, -front.out)


def build(patch: np.ndarray, level: int) -> tuple[MeshBuilder, tuple[int, int]]:
    builder = MeshBuilder()

    def tone(x: float, z: float) -> np.ndarray:
        return np.clip(ground_tone(patch, x, z), 0.0, 1.0)

    xs = zs = np.linspace(-HALF, HALF, GRID[level] + 1)
    small_ground.lay(builder, xs, zs, height, keep, height, tone)
    ground = (len(builder.verts), len(builder.indices))
    if level == 2:
        for name in ("road", "bagshot"):
            line, wide = LANES[name]
            strip(builder, line, wide, ROAD, level, tone)
        far_homes(builder)
    else:
        for line, wide in LANES.values():
            strip(builder, line, wide, ROAD * (1.0 if wide > 0.32 else 0.94), level, tone)
        for index in range(len(HOMES)):
            smial(builder, index, level, tone)
        chimneys(builder, level)
        terraces(builder, level, tone)
        front_gardens(builder, level, tone)
        gate(builder, level)
        pen(builder, level)
    forge(builder, level)
    grange(builder, level)
    gardens(builder, level)
    hedges(builder, level)
    trees(builder, level)
    return builder, ground


def source_fingerprint() -> str:
    digest = hashlib.sha256()
    for source in (Path(__file__), Path(small_ground.__file__), Path(small_ways.__file__), Path(small_greenery.__file__), ROOT / "tools/house_lab/havens_small.py"):
        digest.update(source.read_bytes().replace(b"\r\n", b"\n"))
    return digest.hexdigest()


def land_fingerprint(patch: np.ndarray) -> str:
    return hashlib.sha256(np.rint(patch * 255.0).astype(np.uint8).tobytes()).hexdigest()


def models(patch: np.ndarray) -> list[tuple[str, bytes, dict]]:
    extras = {"hobbiton_source": source_fingerprint(), "hobbiton_land": land_fingerprint(patch)}
    made = []
    for level, (suffix, limit) in enumerate(zip(SUFFIXES, LIMITS, strict=True)):
        mesh, ground = build(patch, level)
        if mesh.tri_count() > limit:
            raise ValueError(f"Hobbiton{suffix}: {mesh.tri_count()} triangles exceeds {limit}")
        raw, result = small_ground.glb_bytes(f"hobbiton{suffix}", "HobbitonSmall", "tools/house_lab/hobbiton_small.py", mesh, ground, extras)
        made.append((f"hobbiton{suffix}.glb", raw, result))
    return made


def check_existing(out_dir: Path, world_dir: Path | None) -> int:
    source = source_fingerprint()
    land = land_fingerprint(small_ground.painted_patch(world_dir, CENTRE)) if world_dir else None
    for suffix, limit in zip(SUFFIXES, LIMITS, strict=True):
        path = out_dir / f"hobbiton{suffix}.glb"
        if not path.is_file():
            print(f"{path.name} is missing", file=sys.stderr)
            return 1
        document, _positions, _normals, _colours, indices = small_ground.read_glb(path.read_bytes())
        extras = document["asset"]["extras"]
        stale = ("sources changed" if extras["hobbiton_source"] != source else
                 "the painted land under it changed" if land and extras["hobbiton_land"] != land else
                 "triangle budget exceeded" if len(indices) > limit else "")
        if stale:
            print(f"Hobbiton{suffix}: {stale}", file=sys.stderr)
            return 1
    print("Hobbiton miniature is current")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--world", type=Path)
    parser.add_argument("--out", type=Path, default=ASSETS)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    if args.check:
        return check_existing(args.out, args.world)
    for name, raw, result in models(small_ground.painted_patch(args.world or ROOT / "data/world", CENTRE)):
        fresh = args.out / (name + ".new")
        fresh.write_bytes(raw)
        fresh.replace(args.out / name)
        print(f"{name}: {result}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
