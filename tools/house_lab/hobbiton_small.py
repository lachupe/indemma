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
CORNER = 1.4
GRID = (58, 25, 7)
HILL = (-0.4, 0.0)
HILL_REACH = (7.0, 2.6, 3.5, 2.2)
HILL_TALL = 2.3
TERRACE = 0.42
FLARE = 0.45
LEAN = 0.6
BANK = 0.13
FIRST_CELL = (159.0, -56.0)
PER_CELL = 2.0

GRASS = srgb_hex("6f8a3c")
GRASS_DEEP = srgb_hex("587536")
TURF = srgb_hex("66873a")
TURF_LIGHT = srgb_hex("7a9642")
EARTH = srgb_hex("7d6444")
MUD = srgb_hex("55432f")
ROAD = srgb_hex("a8916a")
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
GRANGE, GAMGEE_GARDEN, TWOFOOT_GARDEN = bed(158, -59), bed(156, -57), bed(157, -57)
EAST_ROAD, OVERHILL_EAST, OVERHILL = bed(160, -56), bed(160, -55), bed(159, -55)
PURPLE, PEN, GREEN_HOME, DESERTED, SOCIETY, SUMMIT = bed(161, -57), bed(161, -56), bed(161, -55), bed(158, -55), bed(160.5, -54), bed(159, -56)
CREST_TURN = (0.5, -2.4)

SOUTH_EDGE, NORTH_EDGE = (ENTRANCE[0], HALF), (OVERHILL[0], -HALF)
LANES = {
    "road": ([SOUTH_EDGE, ENTRANCE, FOOT, (0.02, 3.1), (0.35, 2.4), (0.95, 2.02), (1.6, 1.72), (2.0, 1.1), EAST_ROAD, (2.1, -1.1),
              (1.8, -1.8), (1.15, -2.1), CREST_TURN, (0.08, -3.0), (-0.1, -3.9), (-0.1, -4.6), NORTH_EDGE], 0.62),
    "bagshot": ([FOOT, ROW_NEAR, (-3.1, 4.12), ROW_MIDDLE, (-5.0, 3.9), ROW_FAR], 0.42),
    "forge": ([FOOT, (1.3, 4.05), (FORGE[0] - 0.2, FORGE[1])], 0.36),
    "grange": ([(0.0, 5.6), (-0.6, 5.95), (GRANGE[0] + 0.75, GRANGE[1])], 0.3),
    "twofoot": ([ROW_MIDDLE, (-3.95, 3.0), (TWOFOOT_GARDEN[0], 2.35)], 0.22),
    "gamgee": ([ROW_FAR, (-5.95, 3.0), (GAMGEE_GARDEN[0], 2.35)], 0.22),
    "west": ([CREST_TURN, (-0.8, -2.15), (DESERTED[0] + 0.55, DESERTED[1])], 0.3),
    "east": ([OVERHILL_EAST, (2.8, -2.05), (GREEN_HOME[0] - 0.55, GREEN_HOME[1])], 0.3),
    "society": ([OVERHILL_EAST, (2.3, -2.8), (SOCIETY[0], SOCIETY[1] + 0.3)], 0.3),
    "summit": ([CREST_TURN, (0.35, -1.35), (-0.25, -0.75), SUMMIT], 0.26),
}

HOMES = (
    ("gamgee", (-6.0, 1.45), (0.0, 1.0), 1.25, 0.82, 1.0, YELLOW_DOOR, 2, "home"),
    ("twofoot", (-4.1, 1.25), (0.0, 1.0), 1.3, 0.85, 1.0, BLUE_DOOR, 2, "home"),
    ("row-middle", (-2.95, 3.05), (0.0, 1.0), 1.0, 0.68, 0.8, BROWN_DOOR, 1, "home"),
    ("row-far", (-5.05, 2.85), (0.0, 1.0), 0.95, 0.66, 0.8, GREEN_DOOR, 1, "home"),
    ("row-end", (-6.85, 3.15), (0.0, 1.0), 0.8, 0.62, 0.7, BROWN_DOOR, 1, "home"),
    ("bag-end", (-0.75, 1.15), (0.0, 1.0), 1.55, 0.92, 1.0, GREEN_DOOR, 2, "home"),
    ("sealed", (PURPLE[0] + 0.45, PURPLE[1] + 0.2), (-1.0, 0.0), 1.3, 0.9, 1.1, PURPLE_DOOR, 1, "sealed"),
    ("green-home", (GREEN_HOME[0], GREEN_HOME[1]), (-1.0, 0.0), 1.3, 0.85, 1.0, BRIGHT_DOOR, 1, "large-window"),
    ("deserted", (DESERTED[0], DESERTED[1]), (1.0, 0.0), 1.15, 0.72, 0.9, FADED_DOOR, 2, "worn"),
    ("society", (SOCIETY[0] + 0.1, SOCIETY[1] - 0.2), (0.0, 1.0), 1.55, 0.85, 1.1, BROWN_DOOR, 1, "home"),
    ("overhill-west", (-1.35, -3.65), (1.0, 0.0), 0.9, 0.6, 0.75, BROWN_DOOR, 1, "home"),
    ("overhill-north", (-1.55, -5.2), (1.0, 0.0), 0.95, 0.62, 0.8, BLUE_DOOR, 1, "home"),
    ("overhill-far", (1.25, -5.3), (-1.0, 0.0), 0.9, 0.6, 0.75, YELLOW_DOOR, 1, "home"),
)
FORGE_HOUSE = (FORGE[0] + 0.05, FORGE[1] - 0.75, FORGE[0] + 1.45, FORGE[1] + 0.55)
GRANGE_HOUSE = (GRANGE[0] - 0.65, GRANGE[1] - 0.6, GRANGE[0] + 0.55, GRANGE[1] + 0.6)


def smooth(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def raw_hill(x: float, z: float) -> float:
    west, east, south, north = HILL_REACH
    dx, dz = x - HILL[0], z - HILL[1]
    reach = math.hypot(dx / (east if dx > 0 else west), dz / (south if dz > 0 else north))
    return HILL_TALL * max(0.0, 1.0 - reach * reach)


def height(x: float, z: float) -> float:
    return raw_hill(x, z)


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


def keep(x: float, z: float) -> float:
    dx, dz = max(abs(x) - (HALF - CORNER), 0.0), max(abs(z) - (HALF - CORNER), 0.0)
    return CORNER - math.hypot(dx, dz) if dx or dz else HALF - max(abs(x), abs(z))


def ground_tone(patch: np.ndarray, x: float, z: float) -> np.ndarray:
    land = small_ground.painted(patch, x, z)
    hill = smooth(raw_hill(x, z) / 0.3)
    inside = smooth(keep(x, z) / 1.6)
    mixed = GRASS * 0.5 + GRASS_DEEP * 0.5 + (GRASS - GRASS_DEEP) * 0.5 * max(-1.0, min(1.0, small_ground.wander(x, z)))
    mixed = mixed * (1.0 - hill * 0.45) + TURF_LIGHT * hill * 0.45
    return land * (1.0 - inside) + mixed * inside


def face(builder, corners: list, colour: np.ndarray, toward) -> None:
    corners = [np.asarray(c, float) for c in corners]
    for b, c in pairwise(corners[1:]):
        if np.cross(b - corners[0], c - corners[0]) @ np.asarray(toward, float) >= 0:
            builder.add_tri(corners[0], b, c, colour)
        else:
            builder.add_tri(corners[0], c, b, colour)


def box(builder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall: np.ndarray, top: np.ndarray | None = None) -> None:
    builder.add_box(x0, y0, z0, x1, y1, z1, wall, top)


def strip(builder, line: list, wide: float, tone: np.ndarray, level: int, lift: float = 0.035) -> None:
    spots = small_ways.curved(line, (0.22, 0.55, 1.4)[level], 2 if level < 2 else 1)
    across = (-0.5, 0.0, 0.5) if level == 0 else (-0.5, 0.5)
    rows = []
    for i, spot in enumerate(spots):
        way = spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        row = []
        for u in across:
            x, z = spot + side * u * wide
            row.append(np.array([x, laid(float(x), float(z), level) + (lift * (1.0 - abs(u)), 0.1, 0.16)[level], z]))
        rows.append(row)
    for a, b in pairwise(rows):
        for k in range(len(across) - 1):
            shade = tone * (1.04 if k == 0 else 0.94)
            face(builder, [a[k], a[k + 1], b[k + 1]], shade, (0, 1, 0))
            face(builder, [a[k], b[k + 1], b[k]], shade, (0, 1, 0))


def contour(high: float, turn: float) -> tuple[float, float]:
    west, east, south, north = HILL_REACH
    out = math.sqrt(1.0 - high / HILL_TALL)
    across, along = math.cos(turn), math.sin(turn)
    return HILL[0] + across * out * (east if across > 0 else west), HILL[1] + along * out * (south if along > 0 else north)


def bank_shows(high: float, turns: tuple) -> bool:
    middle = np.add(*(contour(high, turn) for turn in turns)) / 2
    return not (on_a_way(middle, 0.3) or any(abs(middle[0] - row[1][0]) < row[3] / 2 + 0.2 and abs(middle[1] - row[1][1]) < 0.45 for row in HOMES))


def terraces(builder, level: int) -> None:
    pieces = (44, 18)[level]
    for step in range(1, 5):
        high = step * TERRACE
        spans = [(math.tau * k / pieces, math.tau * (k + 1) / pieces) for k in range(pieces)]
        shown = [bank_shows(high, turns) for turns in spans]
        for k, turns in enumerate(spans):
            if not any(all(shown[(k + first + n) % pieces] for n in range(3)) for first in (-2, -1, 0)):
                continue
            feet = [contour(high, turn) for turn in turns]
            backs = [contour(high + BANK, turn) for turn in turns]
            middle = np.add(feet[0], feet[1]) / 2
            low_a, low_b = (np.array([x, high - 0.06, z]) for x, z in feet)
            top_a, top_b = (np.array([x, high + BANK + 0.02, z]) for x, z in feet)
            back_a, back_b = (np.array([x, high + BANK + 0.02, z]) for x, z in backs)
            out = (middle[0] - HILL[0], 0.3, middle[1] - HILL[1])
            face(builder, [low_a, low_b, top_b, top_a], EARTH * (1.0, 1.12)[k % 2], out)
            face(builder, [top_a, top_b, back_b, back_a], TURF_LIGHT, (0, 1, 0))


def on_a_way(spot, margin: float) -> bool:
    for line, wide in LANES.values():
        for a, b in pairwise(line):
            run = np.subtract(b, a)
            along = min(1.0, max(0.0, float(np.subtract(spot, a) @ run / (run @ run))))
            if np.linalg.norm(np.subtract(spot, a) - run * along) < wide / 2 + margin:
                return True
    return False


class Front:
    def __init__(self, at: tuple, facing: tuple) -> None:
        self.out = np.array([facing[0], 0.0, facing[1]])
        self.side = np.array([facing[1], 0.0, -facing[0]])
        sill = max(height(at[0] + facing[1] * across, at[1] - facing[0] * across) for across in (-0.27, 0.0, 0.27))
        self.foot = np.array([at[0], sill, at[1]])
        self.lean = LEAN * abs(facing[0])

    def at(self, across: float, up: float, ahead: float) -> np.ndarray:
        return self.foot + self.side * across + np.array([0.0, up, 0.0]) + self.out * (ahead - self.lean * max(up, 0.0))

    def disc(self, builder, across: float, up: float, radius: float, ahead: float, colour: np.ndarray, sides: int) -> None:
        ring = [self.at(across + radius * math.cos(math.tau * k / sides), up + radius * math.sin(math.tau * k / sides), ahead) for k in range(sides)]
        face(builder, ring, colour, self.out)

    def plate(self, builder, across: float, up: float, wide: float, tall: float, ahead: float, colour: np.ndarray, lean: float = 0.0) -> None:
        turn = np.array([math.cos(lean), math.sin(lean)])
        rise = np.array([-turn[1], turn[0]])
        corners = [turn * u * wide / 2 + rise * v * tall / 2 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        face(builder, [self.at(across + c[0], up + c[1], ahead) for c in corners], colour, self.out)


def inside(point: np.ndarray) -> np.ndarray:
    point[0], point[2] = (min(HALF - 0.15, max(0.15 - HALF, float(point[axis]))) for axis in (0, 2))
    return point


def mound(builder, front: Front, wide: float, high: float, deep: float, tone: np.ndarray, level: int, rng: random.Random, patches: bool = False) -> None:
    sides = (10, 6, 3)[level]
    rings = (((0.0, 1.12, 1.12), (0.22, 1.32, 1.12), (0.65, 1.5, 0.9), (1.05, 1.52, 0.56), (1.45, 1.4, 0.24), (1.85, 1.15, 0.0)),
             ((0.0, 1.12, 1.12), (0.65, 1.5, 0.9), (1.85, 1.15, 0.0)),
             ((0.0, 1.12, 1.12), (1.75, 1.2, 0.0)))[level]
    held = []
    for back, broad, tall in rings:
        ring = []
        for k in range(sides + 1):
            turn = math.pi * k / sides
            flare = 1.0 + FLARE * (1.0 - math.sin(turn)) ** 2 * smooth(back / 0.25)
            point = inside(front.at(math.cos(turn) * wide / 2 * broad * flare, math.sin(turn) * high * tall, -back * deep))
            foot = height(float(point[0]), float(point[2]))
            if tall == 0.0:
                point[1] = foot - 0.05
            elif k in (0, sides):
                point[1] = min(point[1], foot) - 0.08
            ring.append(point)
        held.append(ring)
    heart = front.at(0.0, 0.0, -deep * 0.6)

    def turf() -> np.ndarray:
        if patches and rng.random() < 0.3:
            return EARTH * rng.uniform(0.9, 1.1)
        return tone * rng.uniform(0.95, 1.05)

    for a, b in pairwise(held):
        for k in range(sides):
            shade = turf()
            for tri in ((a[k], a[k + 1], b[k + 1]), (a[k], b[k + 1], b[k])):
                face(builder, list(tri), shade, sum(tri) / 3 - heart)


def smial(builder, row: tuple, level: int) -> None:
    name, at, facing, wide, high, deep, door, windows, kind = row
    rng = random.Random("hobbiton|" + name)
    front = Front(at, facing)
    worn = kind == "worn"
    mound(builder, front, wide, high, deep, TURF_LIGHT if worn else TURF, level, rng, worn)
    sides = (12, 6, 3)[level]
    wall = [front.at(math.cos(math.pi * k / sides) * wide / 2, math.sin(math.pi * k / sides) * high, 0.012) for k in range(sides + 1)]
    plaster = PLASTER * (0.78 if worn else 1.0)
    face(builder, wall, plaster, front.out)
    rim = [front.at(math.cos(math.pi * k / sides) * wide / 2 * 1.12, math.sin(math.pi * k / sides) * high * 1.12, 0.07) for k in range(sides + 1)]
    for point in (wall[0], wall[-1], rim[0], rim[-1]):
        point[1] = min(point[1], height(float(point[0]), float(point[2]))) - 0.08
    for k in range(sides):
        face(builder, [wall[k], rim[k], rim[k + 1], wall[k + 1]], TURF_LIGHT * 0.92, front.out)
    radius = min(high * 0.34, 0.27)
    round_sides = (14, 7)[min(level, 1)]
    door_at = -wide * 0.16 if kind == "large-window" else 0.0
    if level == 0:
        front.disc(builder, door_at, radius + 0.03, radius * 1.22, 0.022, STONE * 1.05, round_sides)
    front.disc(builder, door_at, radius + 0.03, radius, 0.034, door, round_sides)
    if level == 0:
        front.disc(builder, door_at, radius + 0.03, radius * 0.11, 0.046, BRASS, 6)
    places = [(wide * 0.33, 0.13)] if windows == 1 else [(wide * 0.33, 0.13), (-wide * 0.33, 0.13)]
    if kind == "large-window":
        places = [(wide * 0.23, 0.19)]
    for across, size in places:
        up = high * 0.42
        if level == 0:
            front.disc(builder, across, up, size * 1.25, 0.022, TIMBER, 10)
        front.disc(builder, across, up, size, 0.034, DARK if worn else GLASS, (10, 6)[min(level, 1)])
        if level == 0 and not worn:
            front.plate(builder, across, up, size * 2.0, 0.022, 0.045, TIMBER)
            front.plate(builder, across, up, 0.022, size * 2.0, 0.047, TIMBER)
    if level:
        return
    if kind == "sealed":
        front.plate(builder, 0.02, radius * 1.25, radius * 1.15, radius * 0.75, 0.06, PLASTER * 1.1, -0.12)
        for k in range(3):
            front.plate(builder, 0.02, radius * 1.25 + (1 - k) * radius * 0.19, radius * (0.9 - 0.14 * k), radius * 0.075, 0.066, DARK, -0.12)
        for turn in (math.tau * k / 8 for k in range(8)):
            front.disc(builder, door_at + radius * 0.84 * math.cos(turn), radius + 0.03 + radius * 0.84 * math.sin(turn), 0.018, 0.048, IRON, 4)
        front.disc(builder, door_at + radius * 0.45, radius * 0.85, 0.045, 0.05, IRON * 1.35, 6)
    if worn:
        for _ in range(4):
            front.plate(builder, rng.uniform(-wide * 0.3, wide * 0.3), rng.uniform(0.15, high * 0.7), rng.uniform(0.1, 0.22), rng.uniform(0.04, 0.1), 0.05,
                        plaster * 0.72, rng.uniform(-0.6, 0.6))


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
    eave, ridge, mid = 0.85, 1.35, (z0 + z1) / 2
    box(builder, x0, -0.05, z0, x1, eave, z1, STONE)
    face(builder, [(x0 - 0.08, eave, z1 + 0.1), (x1 + 0.08, eave, z1 + 0.1), (x1 + 0.08, ridge, mid), (x0 - 0.08, ridge, mid)], ROOF_WOOD, (0, 1, 1))
    face(builder, [(x0 - 0.08, eave, z0 - 0.1), (x1 + 0.08, eave, z0 - 0.1), (x1 + 0.08, ridge, mid), (x0 - 0.08, ridge, mid)], ROOF_WOOD * 0.86, (0, 1, -1))
    for x, way in ((x0, -1), (x1, 1)):
        face(builder, [(x, eave, z0), (x, eave, z1), (x, ridge, mid)], STONE * 0.94, (way, 0, 0))
    if level == 2:
        return
    for across in (0.28, 0.72):
        south_window(builder, x0 + (x1 - x0) * across, z1, 0.45, 0.3, 0.3, FIRE * 0.72, level)
    box(builder, x1 - 0.42, 0.8, mid - 0.2, x1 - 0.1, 1.85, mid + 0.14, STONE * 0.82, DARK)
    face(builder, [(x0 - 0.012, 0.0, mid - 0.25), (x0 - 0.012, 0.0, mid + 0.25), (x0 - 0.012, 0.6, mid + 0.25), (x0 - 0.012, 0.6, mid - 0.25)], DARK, (-1, 0, 0))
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
    eave = 1.05
    box(builder, x0, -0.05, z0, x1, eave, z1, TIMBER)
    apex = ((x0 + x1) / 2, eave + 0.42, (z0 + z1) / 2)
    corners = [(x0 - 0.07, eave, z0 - 0.07), (x1 + 0.07, eave, z0 - 0.07), (x1 + 0.07, eave, z1 + 0.07), (x0 - 0.07, eave, z1 + 0.07)]
    for k, (a, b) in enumerate(pairwise([*corners, corners[0]])):
        face(builder, [a, b, apex], ROOF_WOOD * (0.9 + 0.06 * k), (np.add(a, b) / 2 - np.array(apex)) + np.array([0, 1.0, 0]))
    if level == 2:
        return
    for across in (0.28, 0.72):
        south_window(builder, x0 + (x1 - x0) * across, z1, 0.56, 0.24, 0.32, GLASS, level)
    if level:
        return
    for k in range(7):
        z = z0 + (z1 - z0) * (k + 0.5) / 7
        face(builder, [(x1 + 0.008, 0.0, z - 0.012), (x1 + 0.008, 0.0, z + 0.012), (x1 + 0.008, eave, z + 0.012), (x1 + 0.008, eave, z - 0.012)], TIMBER * 0.7, (1, 0, 0))
    mid = (z0 + z1) / 2
    face(builder, [(x1 + 0.016, 0.0, mid - 0.17), (x1 + 0.016, 0.0, mid + 0.17), (x1 + 0.016, 0.62, mid + 0.17), (x1 + 0.016, 0.62, mid - 0.17)], BROWN_DOOR * 0.65, (1, 0, 0))


def gate(builder, level: int) -> None:
    home = next(row for row in HOMES if row[0] == "bag-end")
    x, z = home[1][0], home[1][1] + 0.42
    posts = (x - 0.32, x + 0.32)
    for at in posts:
        low = height(at, z)
        box(builder, at - 0.035, low - 0.1, z - 0.035, at + 0.035, low + 0.46, z + 0.035, IRON)
    low = height(x, z)
    for up in (0.1, 0.36):
        box(builder, posts[0], low + up, z - 0.015, posts[1], low + up + 0.03, z + 0.015, IRON)
    for k in range(6 if level == 0 else 3):
        at = posts[0] + (posts[1] - posts[0]) * (k + 1) / (7 if level == 0 else 4)
        box(builder, at - 0.012, low + 0.02, z - 0.012, at + 0.012, low + 0.43, z + 0.012, IRON * 1.2)
    for side, sign in ((posts[0], -1), (posts[1], 1)):
        small_ways.leafy_hedge(builder, [(side + sign * 0.05, z), (side + sign * 0.55, z - 0.02)], height, 0.34, 0.11, LEAF, f"bag-end-hedge|{sign}", level)


def pen(builder, level: int) -> None:
    x, z = PEN[0] + 0.25, PEN[1] + 0.25
    corners = [(x - 0.7, z - 0.65), (x + 0.7, z - 0.65), (x + 0.7, z + 0.65), (x - 0.7, z + 0.65)]
    face(builder, [(cx * 0.96 + x * 0.04, 0.03, cz * 0.96 + z * 0.04) for cx, cz in corners], HAY * 0.82, (0, 1, 0))
    missing = {(0, 1), (1, 0), (2, 2)}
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


def patch_of(builder, centre: tuple, reach: tuple, tone: np.ndarray, sides: int, rng: random.Random, lift: float = 0.045) -> None:
    ring = []
    for k in range(sides):
        turn = math.tau * k / sides
        x = centre[0] + math.cos(turn) * reach[0] * rng.uniform(0.75, 1.15)
        z = centre[1] + math.sin(turn) * reach[1] * rng.uniform(0.75, 1.15)
        ring.append(np.array([x, height(x, z) + lift, z]))
    middle = np.array([centre[0], height(*centre) + lift, centre[1]])
    for a, b in pairwise([*ring, ring[0]]):
        face(builder, [middle, a, b], tone * rng.uniform(0.93, 1.07), (0, 1, 0))


def flowers(builder, centre: tuple, reach: tuple, count: int, name: str, size: float = 0.055) -> None:
    rng = random.Random("hobbiton|flowers|" + name)
    for _ in range(count):
        x, z = centre[0] + rng.uniform(-reach[0], reach[0]), centre[1] + rng.uniform(-reach[1], reach[1])
        low = height(x, z)
        tip = np.array([x, low + size * 1.5, z])
        ring = [np.array([x + math.cos(math.tau * k / 3) * size, low + size * 0.5, z + math.sin(math.tau * k / 3) * size]) for k in range(3)]
        tone = small_greenery.BLOSSOMS[rng.randrange(4)]
        for a, b in pairwise([*ring, ring[0]]):
            face(builder, [a, b, tip], tone, (a + b) / 2 - np.array([x, low, z]))


def gardens(builder, level: int) -> None:
    if level == 2:
        return
    rng = random.Random("hobbiton|beds")
    patch_of(builder, (GAMGEE_GARDEN[0], 2.2), (0.75, 0.5), GRASS * 1.06, 9, rng)
    flowers(builder, (GAMGEE_GARDEN[0], 2.2), (0.7, 0.45), (90, 24)[level], "gamgee", 0.065)
    patch_of(builder, (TWOFOOT_GARDEN[0], 2.15), (0.85, 0.55), EARTH, 9, rng)
    for k in range(6):
        z = 1.75 + k * 0.16
        tone = (LEAF, TURF_LIGHT, FRUIT_LEAF)[k % 3] * (1.0 + 0.05 * (k % 2))
        small_ways.ridge(builder, [(TWOFOOT_GARDEN[0] - 0.55, z), (TWOFOOT_GARDEN[0] + 0.55, z)], height, 0.09, 0.05, tone)
    for home in ("row-middle", "row-far", "row-end"):
        row = next(each for each in HOMES if each[0] == home)
        x, z = row[1][0], row[1][1] + 0.4
        flowers(builder, (x - 0.33, z), (0.2, 0.18), (10, 3)[level], home + "w")
        flowers(builder, (x + 0.33, z), (0.2, 0.18), (10, 3)[level], home + "e")
    flowers(builder, (GREEN_HOME[0] - 0.4, GREEN_HOME[1] + 0.65), (0.28, 0.25), (26, 7)[level], "green-home")
    flowers(builder, (GREEN_HOME[0] - 0.4, GREEN_HOME[1] - 0.65), (0.28, 0.25), (26, 7)[level], "green-home-2")
    for k, (x, z) in enumerate(((0.55, 6.6), (-0.6, 6.7), (0.6, 4.9), (-0.55, 5.2), (0.65, 5.8), (-0.6, 4.65))):
        flowers(builder, (x, z), (0.22, 0.4), (14, 3)[level], f"road|{k}")
    patch_of(builder, (PURPLE[0] + 0.1, PURPLE[1] + 0.2), (0.42, 0.55), MUD, 11, rng)
    if level:
        return
    flowers(builder, (PURPLE[0] + 0.1, PURPLE[1] + 0.95), (0.3, 0.16), 12, "trampled", 0.028)
    for _ in range(14):
        x, z = PURPLE[0] + 0.1 + rng.uniform(-0.3, 0.3), PURPLE[1] + 0.2 + rng.uniform(-0.45, 0.45)
        patch_of(builder, (x, z), (0.035, 0.06), MUD * 0.6, 5, rng, 0.052)


def vines(builder, level: int) -> None:
    if level == 2:
        return
    for name, line in (("vine-1", [(-3.3, 2.3), (-2.4, 2.45), (-1.7, 2.55)]), ("vine-2", [(-3.0, 1.75), (-2.2, 1.95), (-1.6, 2.05)]),
                       ("vine-3", [(-5.2, -0.55), (-4.2, -1.05), (-3.1, -1.35)]), ("vine-4", [(-3.9, -0.15), (-3.0, -0.65), (-2.2, -0.9)])):
        rng = random.Random("hobbiton|" + name)
        for spot in small_ways.curved(line, (0.24, 0.5)[level]):
            x, z = float(spot[0]), float(spot[1])
            low = height(x, z)
            small_greenery.blob(builder, (x, low + 0.1, z), (0.1, 0.13, 0.09), small_greenery.VINE * rng.uniform(1.0, 1.25), rng, (5, 4)[level], (3, 2)[level], 0.2)
    for name, line in (("veg-1", [(-3.4, 0.3), (-2.4, 0.2)]), ("veg-2", [(-3.4, 0.55), (-2.4, 0.45)]), ("veg-3", [(-3.3, 0.8), (-2.4, 0.7)]),
                       ("veg-4", [(-5.6, 0.25), (-4.7, 0.15)]), ("veg-5", [(-5.6, 0.5), (-4.7, 0.4)])):
        small_ways.ridge(builder, line, height, 0.08, 0.05, TURF_LIGHT * (1.08 if name in ("veg-1", "veg-3") else 0.86))


def hedges(builder, level: int) -> None:
    if level == 2:
        return
    lines = (
        [(-1.05, 3.55), (-1.9, 3.62), (-2.45, 3.6)], [(-3.5, 3.5), (-3.65, 3.45)], [(-4.55, 3.4), (-4.45, 2.6), (-4.75, 1.85)], [(-3.4, 3.35), (-3.3, 2.75)],
        [(-6.8, 2.6), (-6.85, 1.95)], [(-5.1, 1.75), (-5.15, 2.45)],
        [(-0.55, 4.55), (-1.9, 4.6), (-3.6, 4.65), (-5.0, 4.45), (-6.6, 4.5)],
        [(3.0, 2.95), (3.05, 4.35), (3.9, 4.9), (5.6, 4.7)], [(5.4, -0.5), (6.9, -0.35)], [(5.3, 2.0), (6.9, 2.15)], [(5.35, -0.5), (5.3, 2.0), (5.4, 4.7)],
        [(3.3, -0.75), (5.4, -0.55)],
    )
    for k, line in enumerate(lines):
        small_ways.leafy_hedge(builder, line, height, 0.28, 0.11, LEAF * (0.95 + 0.03 * (k % 4)), f"hobbiton-hedge|{k}", level)


ELMS = (
    ("road-w1", -0.95, 6.75, 0.62, 1.0), ("road-e1", 0.95, 6.3, 0.58, 0.95), ("road-e2", 0.95, 5.15, 0.55, 0.9), ("road-w2", -0.85, 4.95, 0.45, 0.75),
    ("bag-end", -1.95, 0.95, 0.82, 1.1),
    ("field-1", 6.4, 5.9, 0.6, 0.9), ("field-2", -6.6, 6.0, 0.6, 0.9), ("field-3", -4.4, 6.4, 0.5, 0.8), ("north-1", -4.6, -4.6, 0.65, 0.95), ("north-2", 4.9, -5.2, 0.6, 0.9),
)
FRUIT = ((-2.55, -0.55), (-3.45, -0.05), (-1.6, -1.15), (-4.7, 0.95), (-5.7, -0.35), (-3.6, -1.0), (0.5, 0.85), (-2.35, 1.35), (-1.1, -0.2), (-4.2, -0.3))


def cone(builder, x: float, z: float, radius: float, foot: float, tip: float, tone: np.ndarray) -> None:
    low = height(x, z)
    apex = np.array([x, low + tip, z])
    ring = [np.array([x + math.cos(t) * radius, low + foot, z + math.sin(t) * radius]) for t in (math.pi + math.tau * k / 3 for k in range(3))]
    for a, b in pairwise([*ring, ring[0]]):
        face(builder, [a, b, apex], tone, (a + b) / 2 - np.array([x, low + foot, z]))


def trees(builder, level: int) -> None:
    if level == 2:
        for _, x, z, radius, high in ELMS[:1] + ELMS[4:]:
            cone(builder, x, z, radius, high * 0.4, high * 1.3, LEAF)
        for x, z in (FRUIT[0], FRUIT[4]):
            cone(builder, x, z, 0.3, 0.15, 0.66, FRUIT_LEAF)
        return
    for name, x, z, radius, high in ELMS:
        low = height(x, z)
        small_greenery.elm(builder, (x, low - 0.05, z), low + high * 0.45, low + high * 1.3, radius, 0.075, BARK, LEAF, level, "hobbiton|" + name)
    for k, (x, z) in enumerate(FRUIT):
        small_greenery.elm(builder, (x, height(x, z) - 0.05, z), height(x, z) + 0.22, height(x, z) + 0.62, 0.26, 0.04, BARK, FRUIT_LEAF, max(level, 1), f"hobbiton|fruit|{k}", 3)


def far_homes(builder) -> None:
    bins: dict[tuple[int, int], list] = {}
    for row in HOMES:
        bins.setdefault((math.floor(row[1][0] / 2.6), math.floor(row[1][1] / 2.6)), []).append(row)
    for key in sorted(bins):
        widest = max(bins[key], key=lambda row: row[3])
        front = Front(widest[1], widest[2])
        mound(builder, front, widest[3], widest[4], widest[5], TURF, 2, random.Random(f"hobbiton|far|{key}"))
        arch = ((-0.5, 0.0), (0.5, 0.0), (0.33, 0.78), (-0.33, 0.78))
        face(builder, [front.at(widest[3] * across, widest[4] * up, 0.012) for across, up in arch], PLASTER, front.out)


def build(patch: np.ndarray, level: int) -> tuple[MeshBuilder, tuple[int, int]]:
    builder = MeshBuilder()
    xs = zs = np.linspace(-HALF, HALF, GRID[level] + 1)
    small_ground.lay(builder, xs, zs, height, keep, lambda x, z: 0.0, lambda x, z: ground_tone(patch, x, z))
    ground = (len(builder.verts), len(builder.indices))
    if level == 2:
        for name in ("road", "bagshot"):
            line, wide = LANES[name]
            strip(builder, line, wide, ROAD, level)
        far_homes(builder)
    else:
        for line, wide in LANES.values():
            strip(builder, line, wide, ROAD * (1.0 if wide > 0.35 else 0.92), level)
        for row in HOMES:
            smial(builder, row, level)
        terraces(builder, level)
        gate(builder, level)
        pen(builder, level)
    forge(builder, level)
    grange(builder, level)
    gardens(builder, level)
    vines(builder, level)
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
