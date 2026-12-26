from __future__ import annotations

import argparse
import hashlib
import json
import math
import random
import struct
import sys
from collections import Counter
from collections.abc import Sequence
from dataclasses import dataclass
from itertools import pairwise
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300

YARD_HALF = 5.7


def tone(red: float, green: float, blue: float) -> np.ndarray:
    return np.array([red, green, blue], dtype=np.float64)


EREGION_GROUND = tone(0.4358, 0.4618, 0.3620) * 1.05
WORN_EARTH = tone(0.44, 0.37, 0.28)
DARK_EARTH = tone(0.36, 0.30, 0.22)
STONE_BASE = tone(0.49, 0.47, 0.43)
STONE_DARK = tone(0.40, 0.39, 0.36)
PLANK_GREY = tone(0.47, 0.41, 0.33)
PLANK_BROWN = tone(0.42, 0.35, 0.26)
DAUB_CHINK = tone(0.34, 0.29, 0.23)
THATCH_MAIN = tone(0.50, 0.43, 0.31)
THATCH_DARK = tone(0.40, 0.35, 0.26)
TURF_ROOF = tone(0.39, 0.41, 0.29)
MOSS = tone(0.36, 0.38, 0.25)
STRAW_ROPE = tone(0.36, 0.29, 0.19)
TIMBER_DARK = tone(0.31, 0.24, 0.18)
TIMBER_WORN = tone(0.42, 0.34, 0.25)
PLANK_ROOF = tone(0.38, 0.32, 0.26)
HIDE_TAN = tone(0.58, 0.46, 0.32)
HIDE_OCHRE = tone(0.52, 0.39, 0.26)
HIDE_PATCH = tone(0.43, 0.33, 0.24)
FUR = tone(0.55, 0.51, 0.45)
DOOR_DARK = tone(0.23, 0.18, 0.13)
SOOT = tone(0.17, 0.15, 0.13)
ASH_COLOR = tone(0.24, 0.23, 0.22)
EMBER_COLOR = tone(0.74, 0.34, 0.16)
WELL_WATER = tone(0.19, 0.24, 0.26)
PEN_FLOOR = tone(0.37, 0.31, 0.22)
HAY = tone(0.54, 0.47, 0.29)

UP = np.array([0.0, 1.0, 0.0])
FLOOR = np.array([-np.inf, 0.0, -np.inf])
CIRCLE = (0.0, 0.2)
EAVE_DROP = 0.14
CROWN = 0.06
SIDES = {"north": (0.0, -1.0), "south": (0.0, 1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}


@dataclass(frozen=True)
class Hut:
    name: str
    room: str
    x: float
    z: float
    radius: float
    wall: float
    peak: float
    eave: float
    door: float
    timber: np.ndarray
    thatch: np.ndarray
    top: str
    planks: int
    around: int
    courses: int
    ajar: bool


HUTS = (
    Hut("west_hut", "mm:13229", -2.85, 2.55, 1.88, 1.32, 3.40, 0.32, -0.55, PLANK_GREY, THATCH_MAIN, "smoke", 32, 22, 4, False),
    Hut("south_hut", "mume:4170396", 3.20, 2.85, 1.44, 1.18, 2.82, 0.26, -2.0, PLANK_BROWN, THATCH_DARK, "tied", 25, 20, 4, True),
    Hut("east_hut", "mume:6437595", 3.80, -0.50, 1.10, 1.02, 2.15, 0.22, math.pi, TIMBER_WORN, TURF_ROOF, "tied", 20, 18, 3, False),
)
BYRE = (-5.15, -3.15, -4.85, -3.15)
CAGE = (-2.92, -1.80, -4.75, -3.65)
CORRAL = ((-5.10, -3.15), (-5.10, -2.45), (-5.10, -1.80), (-4.20, -1.80), (-3.30, -1.80), (-2.45, -1.80), (-1.75, -1.80), (-1.75, -2.45), (-1.75, -3.15), (-1.80, -3.65))
CORRAL_GATE = 6
TENT = (3.40, -3.40, 0.65)
HEARTH = (0.60, 0.20)
WELL = (-0.60, -0.20)
THRONE = (0.10, 1.45)
STANDS_FOR = {f"{hut.name}.wall": (f"{hut.name}.wall", f"{hut.name}.foot", f"{hut.name}.door") for hut in HUTS}


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(edge1 - edge0, 1e-9)))
    return t * t * (3.0 - 2.0 * t)


def hash2(x: float, z: float) -> float:
    s = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return s - math.floor(s)


def input_fingerprint() -> str:
    h = hashlib.sha256()
    h.update(b"dunlending-small-v3\n")
    h.update(Path(__file__).read_bytes())
    return h.hexdigest()


def spot(x: float, y: float, z: float) -> np.ndarray:
    return np.array([x, y, z], dtype=np.float64)


class Mesh:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.colours: list[tuple[float, float, float, float]] = []
        self.tags: list[str] = []
        self.tag = ""

    def tri(self, points: Sequence[np.ndarray], tones: Sequence[np.ndarray], normals: Sequence[np.ndarray] | None = None) -> None:
        points = [np.maximum(p, FLOOR) for p in points]
        cross = np.cross(points[1] - points[0], points[2] - points[0])
        length = float(np.linalg.norm(cross))
        if length < 1e-6:
            return
        flat = cross / length
        for i in range(3):
            p, n = points[i], flat if normals is None else normals[i]
            c = np.clip(tones[i], 0.0, 1.0)
            self.verts.append((-float(p[0]), float(p[1]), -float(p[2])))
            self.normals.append((-float(n[0]), float(n[1]), -float(n[2])))
            self.colours.append((float(c[0]), float(c[1]), float(c[2]), 1.0))
        self.tags.append(self.tag)

    def face(self, points: Sequence[np.ndarray], out: np.ndarray, tones: np.ndarray | Sequence[np.ndarray], normals: Sequence[np.ndarray] | None = None) -> None:
        points = list(points)
        tones = [tones] * len(points) if isinstance(tones, np.ndarray) and tones.ndim == 1 else list(tones)
        normals = None if normals is None else list(normals)
        area = sum((np.cross(a - points[0], b - points[0]) for a, b in pairwise(points[1:])), np.zeros(3))
        if float(area @ out) < 0.0:
            points, tones = points[::-1], tones[::-1]
            normals = None if normals is None else normals[::-1]
        for i in range(1, len(points) - 1):
            pick = (0, i, i + 1)
            self.tri([points[j] for j in pick], [tones[j] for j in pick], None if normals is None else [normals[j] for j in pick])

    def prism(self, low: Sequence[np.ndarray], high: Sequence[np.ndarray], side: np.ndarray, ends: tuple[np.ndarray | None, np.ndarray | None] = (None, None), shades: Sequence[float] | None = None) -> None:
        count = len(low)
        foot, top = sum(low) / count, sum(high) / count
        middle = (foot + top) / 2.0
        for i in range(count):
            j = (i + 1) % count
            ring = [low[i], low[j], high[j], high[i]]
            self.face(ring, sum(ring) / 4.0 - middle, side * (1.0 if shades is None else shades[i % len(shades)]))
        for ring, colour, way in ((low, ends[0], foot - top), (high, ends[1], top - foot)):
            if colour is not None:
                self.face(ring, way, colour)

    def box(self, low: tuple[float, float, float], high: tuple[float, float, float], side: np.ndarray, top: np.ndarray | None = None, bottom: bool = False) -> None:
        ring = [(low[0], low[2]), (high[0], low[2]), (high[0], high[2]), (low[0], high[2])]
        self.prism([spot(x, low[1], z) for x, z in ring], [spot(x, high[1], z) for x, z in ring], side,
                   (side * 0.6 if bottom else None, side if top is None else top), (0.94, 0.97, 1.0, 0.92))

    def block(self, centre: np.ndarray, across: np.ndarray, up: np.ndarray, out: np.ndarray, side: np.ndarray, back: bool = True) -> None:
        ring = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
        self.prism([centre + across * a + up * b - out for a, b in ring], [centre + across * a + up * b + out for a, b in ring], side,
                   (side * 0.8 if back else None, side), (0.7, 0.92, 1.06, 0.92))

    def beam(self, start: np.ndarray, end: np.ndarray, near: float, far: float, sides: int, colour: np.ndarray, ends: bool = True) -> None:
        way = end - start
        way = way / np.linalg.norm(way)
        ref = UP if abs(float(way[1])) < 0.9 else spot(1.0, 0.0, 0.0)
        u = np.cross(way, ref)
        u /= np.linalg.norm(u)
        v = np.cross(way, u)
        turns = [2.0 * math.pi * (i + 0.5) / sides for i in range(sides)]
        rings = [[at + (u * math.cos(a) + v * math.sin(a)) * reach for a in turns] for at, reach in ((start, near), (end, far))]
        caps = (colour * 1.12, colour * 1.12) if ends else (None, None)
        self.prism(rings[0], rings[1], colour, caps, (1.0, 0.94, 1.05))

    def rock(self, at: np.ndarray, reach: tuple[float, float, float], sides: int, colour: np.ndarray, rng: random.Random) -> None:
        turn = rng.uniform(0.0, 6.28)
        low, high = [], []
        for i in range(sides):
            a = turn + 2.0 * math.pi * i / sides
            wide = rng.uniform(0.86, 1.12)
            x, z = math.cos(a) * reach[0] * wide, math.sin(a) * reach[2] * wide
            low.append(at + spot(x, 0.0, z))
            high.append(at + spot(x * 0.68, reach[1] * rng.uniform(0.82, 1.0), z * 0.68))
        self.prism(low, high, colour, (None, colour * 1.08), [rng.uniform(0.88, 1.06) for _ in range(sides)])

    def triangles(self) -> int:
        return len(self.tags)

    def geometry(self) -> np.ndarray:
        return np.asarray(self.verts, dtype=np.float64).reshape(-1, 3, 3) * (-1.0, 1.0, -1.0)

    def bounds(self) -> tuple[list[float], list[float]]:
        arr = np.array(self.verts, dtype=np.float64)
        return arr.min(axis=0).tolist(), arr.max(axis=0).tolist()

    def part_tones(self) -> dict[str, tuple[np.ndarray, float]]:
        shapes = self.geometry()
        cross = np.cross(shapes[:, 1] - shapes[:, 0], shapes[:, 2] - shapes[:, 0])
        area = np.linalg.norm(cross, axis=1)
        shown = np.where(cross[:, 1] > -0.3 * area, area, 0.0)
        colours = np.asarray(self.colours)[:, :3].reshape(-1, 3, 3).mean(axis=1)
        tags = np.asarray(self.tags)
        found = {}
        for tag in dict.fromkeys(self.tags):
            pick = tags == tag
            weight = float(shown[pick].sum())
            found[tag] = ((colours[pick] * shown[pick, None]).sum(axis=0) / max(weight, 1e-9), weight)
        return found

    def take_tones(self, fine: Mesh, stands_for: dict[str, tuple[str, ...]]) -> None:
        source, own = fine.part_tones(), self.part_tones()
        factors = {}
        for tag, (mean, _weight) in own.items():
            rows = [source[name] for name in stands_for.get(tag, (tag,)) if name in source]
            if tag == "ground" or not rows:
                continue
            factors[tag] = sum(row[0] * row[1] for row in rows) / sum(row[1] for row in rows) / mean
        for i, tag in enumerate(self.tags):
            if tag in factors:
                for j in range(3 * i, 3 * i + 3):
                    red, green, blue, alpha = self.colours[j]
                    self.colours[j] = (*(float(v) for v in np.clip(np.array([red, green, blue]) * factors[tag], 0.0, 1.0)), alpha)


def round_spot(hut: Hut, angle: float, reach: float, y: float) -> np.ndarray:
    return spot(hut.x + reach * math.cos(angle), y, hut.z + reach * math.sin(angle))


def door_size(hut: Hut) -> tuple[float, float]:
    return min(0.68, hut.radius * 0.48), min(0.95, hut.wall - 0.18)


def door_spot(hut: Hut) -> np.ndarray:
    return round_spot(hut, hut.door, hut.radius, 0.0)


def path_weight(x: float, z: float) -> float:
    ends = [(*door_spot(hut)[[0, 2]],) for hut in HUTS] + [(-1.75, -2.1), (TENT[0] - 0.7, TENT[1] + 0.9)]
    best = 0.0
    for ex, ez in ends:
        dx, dz = ex - CIRCLE[0], ez - CIRCLE[1]
        t = max(0.0, min(1.0, ((x - CIRCLE[0]) * dx + (z - CIRCLE[1]) * dz) / (dx * dx + dz * dz)))
        away = math.hypot(x - CIRCLE[0] - t * dx, z - CIRCLE[1] - t * dz)
        best = max(best, 1.0 - smoothstep(0.25, 0.80, away))
    return best


def ground_height(bx: float, bz: float) -> float:
    edge = max(abs(bx), abs(bz))
    if edge >= YARD_HALF - 0.15:
        return 0.0
    dist = math.hypot(bx, bz)
    return 0.03 * (1.0 - smoothstep(2.6, YARD_HALF - 0.25, max(dist * 0.85, edge)))


def ground_color(bx: float, bz: float) -> np.ndarray:
    noise = hash2(math.floor(bx * 2.3), math.floor(bz * 2.3))
    circle_w = 1.0 - smoothstep(1.3, 3.0, math.hypot(bx - 0.2, bz - 0.1))
    lane_w = (1.0 - smoothstep(0.65, 1.45, abs(bx))) * (1.0 - smoothstep(0.2, 1.5, bz))
    pen_w = 0.72 if -5.3 <= bx <= -1.6 and -4.9 <= bz <= -1.6 else 0.0
    earth = WORN_EARTH * (0.93 + 0.12 * noise)
    dark_earth = DARK_EARTH * (0.92 + 0.12 * noise)
    inside = EREGION_GROUND * (0.95 + 0.08 * noise)
    t = max(circle_w, lane_w * 0.92, pen_w, path_weight(bx, bz) * 0.85)
    col = inside * (1.0 - t) + (earth * (1.0 - 0.4 * pen_w) + dark_earth * (0.4 * pen_w)) * t
    rim_t = smoothstep(4.0, YARD_HALF, max(abs(bx), abs(bz)))
    return np.clip(col * (1.0 - rim_t) + EREGION_GROUND * rim_t, 0.0, 1.0)


def ground_normal(x: float, z: float) -> np.ndarray:
    d = 0.2
    way = spot(ground_height(x - d, z) - ground_height(x + d, z), 2.0 * d, ground_height(x, z - d) - ground_height(x, z + d))
    return way / np.linalg.norm(way)


def add_ground(b: Mesh, steps: int) -> None:
    b.tag = "ground"
    marks = [float(v) for v in np.linspace(-YARD_HALF, YARD_HALF, steps + 1)]
    points = {(i, j): spot(x, ground_height(x, z), z) for i, x in enumerate(marks) for j, z in enumerate(marks)}
    tones = {(i, j): ground_color(x, z) for i, x in enumerate(marks) for j, z in enumerate(marks)}
    leans = {(i, j): ground_normal(x, z) for i, x in enumerate(marks) for j, z in enumerate(marks)}
    for i in range(steps):
        for j in range(steps):
            ring = [(i, j + 1), (i + 1, j + 1), (i + 1, j), (i, j)]
            if (i + j) % 2:
                ring = [*ring[1:], ring[0]]
            b.face([points[k] for k in ring], UP, [tones[k] for k in ring], [leans[k] for k in ring])


def add_hut_wall(b: Mesh, hut: Hut, detail: int, rng: random.Random) -> None:
    wide, _tall = door_size(hut)
    half = math.asin((wide / 2.0 + 0.05) / hut.radius)
    first, last = hut.door + half, hut.door + 2.0 * math.pi - half
    count = hut.planks if detail == 2 else 12
    marks = [first + (last - first) * i / count for i in range(count + 1)]
    core = hut.radius - (0.03 if detail == 2 else 0.0)
    for i, (a, c) in enumerate(pairwise([*marks, first + 2.0 * math.pi])):
        middle = (a + c) / 2.0
        out = round_spot(hut, middle, 1.0, 0.0) - spot(hut.x, 0.0, hut.z)
        door = i == count
        b.tag = f"{hut.name}.{'core' if door or detail == 2 else 'wall'}"
        colour = SOOT if door else DAUB_CHINK if detail == 2 else hut.timber * rng.uniform(0.9, 1.08)
        b.face([round_spot(hut, a, core, 0.0), round_spot(hut, c, core, 0.0), round_spot(hut, c, core, hut.wall), round_spot(hut, a, core, hut.wall)], out, colour)
        if door or detail == 1:
            continue
        b.tag = f"{hut.name}.wall"
        gap = rng.uniform(0.006, 0.016) / hut.radius
        near, far = a + gap, c - gap
        reach = hut.radius + rng.uniform(0.0, 0.05)
        lean = rng.uniform(-0.012, 0.012)
        colour = hut.timber * rng.uniform(0.82, 1.12)
        low = [round_spot(hut, near, reach, 0.0), round_spot(hut, far, reach + lean, 0.0)]
        high = [round_spot(hut, near, reach + lean, hut.wall), round_spot(hut, far, reach, hut.wall)]
        b.face([low[0], low[1], high[1], high[0]], out, [colour * 0.80, colour * 0.80, colour * 1.06, colour * 1.06])
        for end, angle, way in ((0, near, -1.0), (1, far, 1.0)):
            b.face([round_spot(hut, angle, core - 0.01, 0.0), low[end], high[end], round_spot(hut, angle, core - 0.01, hut.wall)],
                   spot(-math.sin(middle), 0.0, math.cos(middle)) * way, colour * 0.72)


def add_hut_foot(b: Mesh, hut: Hut, detail: int, rng: random.Random) -> None:
    b.tag = f"{hut.name}.foot"
    wide, _tall = door_size(hut)
    half = math.asin((wide / 2.0 + 0.14) / hut.radius)
    span = 2.0 * math.pi - 2.0 * half
    count = round(span * hut.radius / 0.44) if detail == 2 else 12
    marks = [hut.door + half + span * i / count for i in range(count + 1)]
    for a, c in pairwise(marks):
        middle = (a + c) / 2.0
        gap = 0.012 / hut.radius if detail == 2 else 0.0
        near, far = a + gap, c - gap
        rough = 1.0 if detail == 2 else 0.0
        reach = hut.radius + 0.11 + rough * rng.uniform(-0.03, 0.04)
        high = 0.25 + rough * rng.uniform(-0.08, 0.07)
        colour = (STONE_BASE if rng.random() < 0.6 else STONE_DARK) * rng.uniform(0.9, 1.06)
        out = round_spot(hut, middle, 1.0, 0.0) - spot(hut.x, 0.0, hut.z)
        profile = [(hut.radius - 0.02, 0.0), (reach, 0.0), (reach - 0.03, high * 0.68), (hut.radius - 0.02, high)]
        rings = [[round_spot(hut, angle, r, y) for r, y in profile] for angle in (near, far)]
        b.face([rings[0][1], rings[1][1], rings[1][2], rings[0][2]], out, colour)
        b.face([rings[0][2], rings[1][2], rings[1][3], rings[0][3]], out + UP, colour * 1.08)
        if detail == 2:
            for ring, way in ((rings[0], -1.0), (rings[1], 1.0)):
                b.face(ring, spot(-math.sin(middle), 0.0, math.cos(middle)) * way, colour * 0.8)


def add_hut_door(b: Mesh, hut: Hut, detail: int, rng: random.Random) -> None:
    b.tag = f"{hut.name}.door"
    wide, tall = door_size(hut)
    half = wide / 2.0
    out = spot(math.cos(hut.door), 0.0, math.sin(hut.door))
    across = spot(-math.sin(hut.door), 0.0, math.cos(hut.door))
    face = hut.radius * math.cos(math.asin((half + 0.05) / hut.radius)) + 0.02
    sill = spot(hut.x, 0.0, hut.z) + out * face
    for way in (-1.0, 1.0):
        foot = sill + across * way * (half + 0.05) + out * 0.02
        if detail == 2:
            b.beam(foot, foot + UP * (tall + 0.03) + across * rng.uniform(-0.02, 0.02), 0.075, 0.062, 6, TIMBER_DARK, False)
        else:
            b.block(foot + UP * tall / 2.0, across * 0.06, UP * tall / 2.0, out * 0.07, TIMBER_DARK, False)
    b.block(sill + UP * (tall + 0.05) + out * 0.02, across * (half + 0.17), UP * 0.055 + across * 0.004, out * 0.09, TIMBER_WORN, detail == 2)
    if detail == 1:
        b.block(sill + UP * tall / 2.0, across * half, UP * tall / 2.0, out * 0.02, DOOR_DARK * 1.25, False)
        return
    swing = 0.75 if hut.ajar else 0.0
    hinge = sill - across * half
    along = across * math.cos(swing) + out * math.sin(swing)
    front = out * math.cos(swing) - across * math.sin(swing)
    boards = 4
    for i in range(boards):
        middle = hinge + along * wide * (i + 0.5) / boards
        high = (tall - rng.uniform(0.0, 0.035)) / 2.0
        b.block(middle + UP * (high + 0.01), along * (wide / boards / 2.0 - 0.007), UP * high, front * (0.018 + rng.uniform(0.0, 0.008)), DOOR_DARK * rng.uniform(1.15, 1.5))
    for y in (0.24, 0.74):
        b.block(hinge + along * half + UP * tall * y + front * 0.034, along * (half - 0.04), UP * 0.035, front * 0.014, TIMBER_WORN, False)
    b.block(sill + UP * 0.03 + out * 0.17, across * (half + 0.06), UP * 0.035, out * 0.16, STONE_BASE, False)


def add_hut_posts(b: Mesh, hut: Hut, rng: random.Random) -> None:
    b.tag = f"{hut.name}.wall"
    count = max(4, round(hut.radius * 3.4))
    for i in range(count):
        angle = hut.door + 2.0 * math.pi * (i + 0.5) / count + rng.uniform(-0.08, 0.08)
        b.beam(round_spot(hut, angle, hut.radius + 0.10, 0.0), round_spot(hut, angle + rng.uniform(-0.03, 0.03), hut.radius + 0.07, hut.wall + 0.02), 0.075, 0.06, 5, TIMBER_DARK * rng.uniform(0.95, 1.15), False)


def swell(sides: int) -> float:
    turn = 2.0 * math.pi / sides
    return math.sqrt(turn / math.sin(turn))


class Thatch:
    def __init__(self, hut: Hut, grow: float = 1.0) -> None:
        self.hut = hut
        self.grow = grow
        self.rim = hut.radius + hut.eave - 0.03
        self.top = 0.24 if hut.top == "smoke" else 0.15
        self.low = hut.wall - EAVE_DROP
        self.start = self.low + 0.12
        self.high = hut.peak - 0.10
        run, rise = self.rim - self.top, self.high - self.start
        length = math.hypot(run, rise)
        self.out, self.up = rise / length, run / length

    def at(self, angle: float, share: float, lift: float) -> np.ndarray:
        reach = (self.rim + (self.top - self.rim) * share) * self.grow + lift * self.out
        y = self.start + (self.high - self.start) * share + 0.05 * math.sin(math.pi * share) + lift * self.up
        return round_spot(self.hut, angle, reach, y)

    def way(self, angle: float) -> np.ndarray:
        return spot(math.cos(angle) * self.out, self.up, math.sin(angle) * self.out)


def add_band(b: Mesh, low: list, high: list, out_of, tones, normals_of=None) -> None:
    ratio = len(low) // len(high)
    count = len(low)
    for i in range(len(high)):
        j = (i + 1) % len(high)
        if ratio == 1:
            pieces = [[(0, i), (0, j), (1, j), (1, i)]]
        else:
            a, m, c = 2 * i, 2 * i + 1, (2 * i + 2) % count
            pieces = [[(0, a), (0, m), (1, i)], [(0, m), (1, j), (1, i)], [(0, m), (0, c), (1, j)]]
        colour = tones(i)
        for piece in pieces:
            ring = [(low, high)[row][k] for row, k in piece]
            middle = 2.0 * math.pi * (i + 0.5) / len(high)
            normals = None if normals_of is None else [normals_of(2.0 * math.pi * k / (count if row == 0 else len(high))) for row, k in piece]
            b.face(ring, out_of(middle), [colour[row] for row, _k in piece], normals)


def add_hut_roof(b: Mesh, hut: Hut, detail: int, rng: random.Random) -> None:
    b.tag = f"{hut.name}.roof"
    around = hut.around if detail == 2 else 14
    form = Thatch(hut, 1.0 if detail == 2 else swell(around))
    courses = hut.courses if detail == 2 else 2
    edge = around * (2 if detail == 2 else 1)
    rough = 1.0 if detail == 2 else 0.35
    lap = 0.075 if detail == 2 else 0.05
    turns = [2.0 * math.pi * i / edge for i in range(edge)]
    wide = [2.0 * math.pi * i / around for i in range(around)]
    marks = [(i / courses) ** 0.94 for i in range(courses + 1)]
    outward = lambda a: spot(math.cos(a), 0.4, math.sin(a))
    under = lambda a: spot(math.cos(a), -1.0, math.sin(a))
    for k, (low, high) in enumerate(pairwise(marks)):
        rag = [rough * rng.uniform(-0.022, 0.018) for _ in turns]
        lift = [lap * (1.0 + rough * rng.uniform(-0.3, 0.3)) for _ in turns]
        nose = [form.at(a, low + r, up) for a, r, up in zip(turns, rag, lift, strict=True)]
        upper = [form.at(a, 1.0 if k == courses - 1 else high + 0.05, 0.0) for a in wide]
        shades = []
        for _ in wide:
            straw = hut.thatch * (1.0 + rough * rng.uniform(-0.09, 0.07))
            if rng.random() < 0.14 * rough:
                straw = straw * 0.5 + MOSS * 0.5
            shades.append((straw * 1.06, straw * 0.84))
        add_band(b, nose, upper, outward, lambda i, shades=shades: shades[i], form.way)
        if k:
            foot = [form.at(a, low + r + 0.01, -0.05) for a, r in zip(turns, rag, strict=True)]
        else:
            foot = [round_spot(hut, a, form.rim * form.grow - 0.05 + rough * rng.uniform(-0.03, 0.02), form.low + rough * rng.uniform(-0.07, 0.03)) for a in turns]
            wall = [round_spot(hut, a, hut.radius - 0.06, hut.wall - 0.03) for a in wide]
            add_band(b, foot, wall, under, lambda _i: (hut.thatch * 0.55, hut.thatch * 0.42))
        for i in range(edge):
            j = (i + 1) % edge
            shade = hut.thatch * (0.66 + rough * rng.uniform(-0.06, 0.08))
            b.face([foot[i], foot[j], nose[j], nose[i]], spot(math.cos(turns[i]), -0.5, math.sin(turns[i])), [shade * 0.9, shade * 0.9, shade * 1.15, shade * 1.15])
    add_hut_top(b, hut, form, 10 if detail == 2 else 6, rough, rng)
    if detail < 2:
        return
    if hut.name == "east_hut":
        for i in range(8):
            b.rock(form.at(2.0 * math.pi * i / 8 + rng.uniform(-0.2, 0.2), 0.12, 0.015), (0.10, 0.10, 0.085), 5, STONE_DARK * rng.uniform(0.95, 1.15), rng)
        return
    ring = [form.at(2.0 * math.pi * i / 12, 0.84, 0.05) for i in range(12)]
    for a, c in zip(ring, [*ring[1:], ring[0]], strict=True):
        b.beam(a, c, 0.026, 0.026, 4, STRAW_ROPE, False)
    for i in range(12):
        a = 2.0 * math.pi * (i + 0.5) / 12
        b.beam(form.at(a - 0.12, 0.76, 0.05), form.at(a + 0.12, 0.93, 0.045), 0.016, 0.014, 3, STRAW_ROPE * 1.2)


def add_hut_top(b: Mesh, hut: Hut, form: Thatch, sides: int, rough: float, rng: random.Random) -> None:
    turns = [2.0 * math.pi * i / sides for i in range(sides)]
    crown = hut.peak + CROWN
    ring = lambda reach, y: [round_spot(hut, a, reach, y) for a in turns]
    lips = [crown - (0.0 if i == 0 else rough * rng.uniform(0.0, 0.03)) for i in range(sides)]
    if hut.top == "smoke":
        outer = [round_spot(hut, a, 0.22, y) for a, y in zip(turns, lips, strict=True)]
        inner = ring(0.14, crown - 0.02)
        b.prism(ring(0.275, form.high - 0.07), outer, STRAW_ROPE, (None, None), (1.0, 0.88, 1.08))
        for i in range(sides):
            j = (i + 1) % sides
            b.face([outer[i], outer[j], inner[j], inner[i]], UP, SOOT * 1.6)
            pit = ring(0.13, form.high)
            b.face([inner[i], inner[j], pit[j], pit[i]], spot(hut.x, 0.0, hut.z) - round_spot(hut, turns[i], 1.0, 0.0), SOOT)
        b.face(ring(0.13, form.high), UP, SOOT * 0.6)
        return
    b.prism(ring(0.19, form.high - 0.05), ring(0.15, form.high + 0.05), STRAW_ROPE, (None, STRAW_ROPE), (1.0, 0.85))
    tips = [round_spot(hut, a, 0.17 * (1.0 + rough * rng.uniform(-0.2, 0.2)), y - (rough * 0.03 if i % 2 else 0.0)) for i, (a, y) in enumerate(zip(turns, lips, strict=True))]
    b.prism(ring(0.10, form.high + 0.04), tips, hut.thatch * 0.95, (None, hut.thatch * 1.05), (1.0, 0.86, 1.08))


def add_far_hut(b: Mesh, hut: Hut) -> None:
    sides = 10 if hut.radius > 1.2 else 8
    form = Thatch(hut)
    turns = [2.0 * math.pi * (i + 0.5) / sides for i in range(sides)]
    ring = lambda reach, y: [round_spot(hut, a, reach * swell(sides), y) for a in turns]
    b.tag = f"{hut.name}.wall"
    b.prism(ring(hut.radius + 0.03, 0.0), ring(hut.radius + 0.03, hut.wall), hut.timber, (None, None), (1.0, 0.95))
    b.tag = f"{hut.name}.roof"
    rim = ring(form.rim + 0.05, form.low + 0.04)
    if hut.top == "smoke":
        top = ring(0.27, hut.peak + CROWN)
        b.prism(rim, top, hut.thatch, (hut.thatch * 0.5, hut.thatch * 0.6))
        return
    tip = spot(hut.x, hut.peak + CROWN, hut.z)
    for i in range(sides):
        b.face([rim[i], rim[(i + 1) % sides], tip], (rim[i] + rim[(i + 1) % sides]) / 2.0 - spot(hut.x, 0.0, hut.z), hut.thatch)
    b.face(rim, -UP, hut.thatch * 0.5)


def add_hut(b: Mesh, hut: Hut, detail: int) -> None:
    if detail == 0:
        add_far_hut(b, hut)
        return
    rng = random.Random(f"dunlending|{hut.name}|{detail}")
    add_hut_wall(b, hut, detail, rng)
    add_hut_foot(b, hut, detail, rng)
    add_hut_door(b, hut, detail, rng)
    if detail == 2:
        add_hut_posts(b, hut, rng)
    add_hut_roof(b, hut, detail, rng)


def boards(b: Mesh, start: tuple[float, float], end: tuple[float, float], out: np.ndarray, count: int, top, colour: np.ndarray, rng: random.Random) -> None:
    a, c = spot(start[0], 0.0, start[1]), spot(end[0], 0.0, end[1])
    along = (c - a) / count
    for i in range(count):
        near, far = a + along * (i + 0.03), a + along * (i + 0.97)
        low = rng.uniform(0.0, 0.03)
        thick = out * rng.uniform(0.035, 0.065)
        shade = colour * rng.uniform(0.82, 1.12)
        highs = [min(top(near), top(far)) - low] * 2
        front = [near + thick, far + thick, far + thick + UP * highs[1], near + thick + UP * highs[0]]
        b.face(front, out, [shade * 0.82, shade * 0.82, shade * 1.05, shade * 1.05])
        b.face([near + thick + UP * highs[0], far + thick + UP * highs[1], far + UP * highs[1], near + UP * highs[0]], UP, shade)
        for at, way in ((near, -along), (far, along)):
            b.face([at, at + thick, at + thick + UP * highs[0], at + UP * highs[0]], way, shade * 0.72)


def byre_roof_low(z: float) -> float:
    _x0, _x1, z0, z1 = BYRE
    return 1.60 - 0.60 * (z - (z0 - 0.16)) / (z1 - z0 + 0.34)


def add_byre(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|byre|{detail}")
    x0, x1, z0, z1 = BYRE
    rx0, rx1, rz0, rz1 = x0 - 0.16, x1 + 0.16, z0 - 0.16, z1 + 0.18
    inset = 0.06 if detail == 2 else 0.0
    b.tag = "byre.core" if detail == 2 else "byre.wall"
    colour = DAUB_CHINK if detail == 2 else TIMBER_WORN
    b.box((x0 + inset, 0.0, z0 + inset), (x1 - inset, byre_roof_low(z0) + 0.02, z0 + 0.16), colour)
    for near, far in ((x0 + inset, x0 + 0.16), (x1 - 0.16, x1 - inset)):
        shape = [(0.0, z0 + 0.16), (0.0, z1), (byre_roof_low(z1) + 0.02, z1), (byre_roof_low(z0 + 0.16) + 0.02, z0 + 0.16)]
        b.prism([spot(near, y, z) for y, z in shape], [spot(far, y, z) for y, z in shape], colour, (colour, colour))
    b.tag = "byre.roof"
    if detail < 2:
        shape = [(rx0, rz0), (rx1, rz0), (rx1, rz1), (rx0, rz1)]
        b.prism([spot(x, byre_roof_low(z), z) for x, z in shape], [spot(x, byre_roof_low(z) + 0.12, z) for x, z in shape], PLANK_ROOF, (TIMBER_DARK, PLANK_ROOF))
    else:
        shape = [(rx0 + 0.05, rz0 + 0.05), (rx1 - 0.05, rz0 + 0.05), (rx1 - 0.05, rz1 - 0.05), (rx0 + 0.05, rz1 - 0.05)]
        b.prism([spot(x, byre_roof_low(z), z) for x, z in shape], [spot(x, byre_roof_low(z) + 0.04, z) for x, z in shape], TIMBER_DARK, (TIMBER_DARK, TIMBER_DARK))
        count = 10
        for i in range(count):
            near, far = rx0 + (rx1 - rx0) * (i + 0.02) / count, rx0 + (rx1 - rx0) * (i + 0.98) / count
            back, front = rz0 + rng.uniform(0.0, 0.05), rz1 - rng.uniform(0.0, 0.11)
            low, high = 0.03, 0.085 + 0.035 * (i % 2) + rng.uniform(-0.01, 0.0)
            shape = [(near, back), (far, back), (far, front), (near, front)]
            shade = PLANK_ROOF * rng.uniform(0.84, 1.14)
            b.prism([spot(x, byre_roof_low(z) + low, z) for x, z in shape], [spot(x, byre_roof_low(z) + high, z) for x, z in shape], shade * 0.8, (TIMBER_DARK, shade))
        for z in (rz0 + 0.35, rz1 - 0.38):
            y = byre_roof_low(z) + 0.135
            b.beam(spot(rx0 - 0.02, y, z), spot(rx1 + 0.03, y + 0.01, z + 0.04), 0.032, 0.026, 5, TIMBER_WORN)
        for x, z in ((-4.75, -4.45), (-3.9, -3.55), (-3.45, -4.35), (-4.6, -3.45)):
            b.rock(spot(x, byre_roof_low(z) + 0.09, z), (0.11, 0.12, 0.09), 5, STONE_BASE * rng.uniform(0.85, 1.05), rng)
    if detail == 0:
        return
    b.tag = "byre.frame"
    posts = (x0 + 0.09, x0 + 0.70, x1 - 0.70, x1 - 0.09) if detail == 2 else (x0 + 0.09, x1 - 0.09)
    for x in posts:
        b.beam(spot(x, 0.0, z1 - 0.08), spot(x + rng.uniform(-0.02, 0.02), byre_roof_low(z1) + 0.03, z1 - 0.06), 0.07, 0.055, 5 if detail == 2 else 4, TIMBER_DARK, False)
    b.box((x0 + 0.01, 0.90, z1 - 0.13), (x1 - 0.01, 0.99, z1 - 0.03), TIMBER_DARK, bottom=True)
    if detail == 2:
        for x in (x0 + 0.03, x1 - 0.03):
            b.beam(spot(x, 0.0, z0 + 0.03), spot(x, byre_roof_low(z0) + 0.03, z0 + 0.04), 0.075, 0.06, 5, TIMBER_DARK, False)
    b.tag = "byre.floor"
    b.box((x0 + 0.05, 0.0, z0 + 0.05), (x1 - 0.05, 0.05, z1 - 0.05), PEN_FLOOR)
    if detail == 1:
        b.tag = "byre.trough"
        b.box((x0 + 0.30, 0.0, z1 + 0.24), (x1 - 0.30, 0.28, z1 + 0.48), TIMBER_WORN)
        return
    b.tag = "byre.wall"
    boards(b, (x0, z0 + inset), (x1, z0 + inset), spot(0.0, 0.0, -1.0), 10, lambda p: byre_roof_low(z0) + 0.01, TIMBER_WORN, rng)
    for x, way in ((x0 + inset, -1.0), (x1 - inset, 1.0)):
        boards(b, (x, z0 + 0.02), (x, z1), spot(way, 0.0, 0.0), 8, lambda p: byre_roof_low(float(p[2])) + 0.01, TIMBER_WORN, rng)
    b.tag = "byre.stalls"
    for x in posts[1:3]:
        b.box((x - 0.03, 0.0, z0 + 0.60), (x + 0.03, 0.62, z1 - 0.10), TIMBER_WORN * 0.85)
    for i in range(5):
        near = x0 + 0.18 + i * 0.33
        shape = [(near, z0 + 0.15), (near + 0.34, z0 + 0.15), (near + 0.34, z0 + 0.58 + rng.uniform(-0.08, 0.08)), (near, z0 + 0.58 + rng.uniform(-0.08, 0.08))]
        b.prism([spot(x, 0.05, z) for x, z in shape], [spot(x, rng.uniform(1.12, 1.32) - (0.35 if z > z0 + 0.3 else 0.0), z) for x, z in shape], HAY * rng.uniform(0.86, 1.06), (None, HAY * 1.05))
    add_trough(b, x0 + 0.30, x1 - 0.30, z1 + 0.24, z1 + 0.48)


def add_trough(b: Mesh, x0: float, x1: float, z0: float, z1: float) -> None:
    b.tag = "byre.trough"
    outer = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    inner = [(x0 + 0.05, z0 + 0.05), (x1 - 0.05, z0 + 0.05), (x1 - 0.05, z1 - 0.05), (x0 + 0.05, z1 - 0.05)]
    high, water = 0.28, 0.21
    b.prism([spot(x, 0.0, z) for x, z in outer], [spot(x, high, z) for x, z in outer], TIMBER_WORN)
    middle = spot((x0 + x1) / 2.0, 0.0, (z0 + z1) / 2.0)
    for i in range(4):
        j = (i + 1) % 4
        rim = [spot(outer[i][0], high, outer[i][1]), spot(outer[j][0], high, outer[j][1]), spot(inner[j][0], high, inner[j][1]), spot(inner[i][0], high, inner[i][1])]
        b.face(rim, UP, TIMBER_WORN * 1.1)
        wet = [rim[3], rim[2], spot(inner[j][0], water, inner[j][1]), spot(inner[i][0], water, inner[i][1])]
        b.face(wet, (middle - sum(wet) / 4.0) * (1.0, 0.0, 1.0), TIMBER_DARK)
    b.face([spot(x, water, z) for x, z in inner], UP, WELL_WATER)


def add_corral(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|corral|{detail}")
    b.tag = "corral"
    if detail == 0:
        for (ax, az), (cx, cz) in (((-5.10, -3.15), (-5.10, -1.80)), ((-5.10, -1.80), (-1.75, -1.80)), ((-1.75, -1.80), (-1.75, -3.15))):
            b.beam(spot(ax, 0.44, az), spot(cx, 0.44, cz), 0.11, 0.11, 3, TIMBER_WORN, False)
        return
    sides = 5 if detail == 2 else 4
    for x, z in CORRAL[1:-1]:
        high = 0.68 + (rng.uniform(-0.06, 0.05) if detail == 2 else 0.0)
        lean = (rng.uniform(-0.035, 0.035), rng.uniform(-0.035, 0.035)) if detail == 2 else (0.0, 0.0)
        b.beam(spot(x, 0.0, z), spot(x + lean[0], high, z + lean[1]), 0.062, 0.048, sides, TIMBER_DARK * rng.uniform(0.95, 1.2))
    for i, ((ax, az), (cx, cz)) in enumerate(pairwise(CORRAL)):
        if i == CORRAL_GATE and detail == 2:
            continue
        way = spot(cx - ax, 0.0, cz - az)
        way /= np.linalg.norm(way)
        for y in (0.28, 0.54):
            wobble = [rng.uniform(-0.035, 0.035) if detail == 2 else 0.0 for _ in range(2)]
            over = 0.07 if detail == 2 and 0 < i < len(CORRAL) - 2 else 0.0
            b.beam(spot(ax, y + wobble[0], az) - way * over, spot(cx, y + wobble[1], cz) + way * over, 0.036, 0.028, 4 if detail == 2 else 3, TIMBER_WORN * rng.uniform(0.88, 1.12), detail == 2)
    if detail < 2:
        return
    b.tag = "corral.gate"
    (x, near), (_x, far) = CORRAL[CORRAL_GATE + 1], CORRAL[CORRAL_GATE]
    near, far = near + 0.08, far - 0.08
    for z in (near, far):
        b.block(spot(x, 0.34, z), spot(0.0, 0.0, 0.025), UP * 0.25, spot(0.022, 0.0, 0.0), TIMBER_WORN)
    for y in (0.14, 0.33, 0.53):
        b.block(spot(x + 0.03, y, (near + far) / 2.0), spot(0.0, 0.0, (far - near) / 2.0 + 0.02), UP * 0.028, spot(0.014, 0.0, 0.0), TIMBER_WORN * 1.1)
    b.beam(spot(x - 0.03, 0.12, near), spot(x - 0.03, 0.55, far), 0.022, 0.022, 4, TIMBER_WORN)


def add_dog_cage(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|cage|{detail}")
    x0, x1, z0, z1 = CAGE
    high = 0.98
    if detail == 0:
        b.tag = "cage.wall"
        b.box((x0, 0.0, z0), (x1, high, z1), TIMBER_WORN * 0.92)
        b.tag = "cage.roof"
        b.box((x0 - 0.08, high, z0 - 0.08), (x1 + 0.08, high + 0.14, z1 + 0.08), PLANK_ROOF)
        return
    inset = 0.06 if detail == 2 else 0.0
    b.tag = "cage.core" if detail == 2 else "cage.wall"
    colour = DAUB_CHINK if detail == 2 else TIMBER_WORN * 0.92
    den = x1 - 0.12
    ring = [(den, z0 + inset), (x0 + inset, z0 + inset), (x0 + inset, z1 - inset), (den, z1 - inset)]
    for (ax, az), (cx, cz) in pairwise(ring):
        b.face([spot(ax, 0.0, az), spot(cx, 0.0, cz), spot(cx, high, cz), spot(ax, high, az)], spot((ax + cx - x0 - den), 0.0, (az + cz - z0 - z1)), colour)
    b.tag = "cage.core"
    b.face([spot(den, 0.0, z0 + inset), spot(den, 0.0, z1 - inset), spot(den, high, z1 - inset), spot(den, high, z0 + inset)], spot(1.0, 0.0, 0.0), SOOT)
    b.tag = "cage.frame"
    for x, z in ((x0 + 0.05, z0 + 0.05), (x0 + 0.05, z1 - 0.05), (x1 - 0.06, z0 + 0.06), (x1 - 0.06, z1 - 0.06)):
        b.box((x - 0.06, 0.0, z - 0.06), (x + 0.06, high + 0.01, z + 0.06), TIMBER_DARK * rng.uniform(0.95, 1.15))
    for low, top in ((0.02, 0.12), (high - 0.13, high)):
        b.box((x1 - 0.10, low, z0 + 0.10), (x1 - 0.01, top, z1 - 0.10), TIMBER_DARK, bottom=True)
    count = 8 if detail == 2 else 4
    for i in range(count):
        z = z0 + 0.10 + (z1 - z0 - 0.20) * (i + 0.5) / count
        b.beam(spot(x1 - 0.055, 0.10, z), spot(x1 - 0.055, high - 0.10, z + rng.uniform(-0.01, 0.01)), 0.024, 0.021, 4, TIMBER_WORN * rng.uniform(0.85, 1.1), False)
    if detail == 2:
        b.beam(spot(x1 - 0.03, 0.50, z0 + 0.10), spot(x1 - 0.03, 0.52, z1 - 0.10), 0.024, 0.024, 4, TIMBER_WORN, False)
        b.tag = "cage.wall"
        flat = lambda _p: high
        boards(b, (x0 + 0.05, z0 + inset), (x1 - 0.10, z0 + inset), spot(0.0, 0.0, -1.0), 6, flat, TIMBER_WORN * 0.92, rng)
        boards(b, (x0 + 0.05, z1 - inset), (x1 - 0.10, z1 - inset), spot(0.0, 0.0, 1.0), 6, flat, TIMBER_WORN * 0.92, rng)
        boards(b, (x0 + inset, z0 + 0.05), (x0 + inset, z1 - 0.05), spot(-1.0, 0.0, 0.0), 6, flat, TIMBER_WORN * 0.92, rng)
    b.tag = "cage.roof"
    if detail == 1:
        b.box((x0 - 0.08, high, z0 - 0.08), (x1 + 0.08, high + 0.14, z1 + 0.08), PLANK_ROOF * 0.94, PLANK_ROOF, True)
        return
    b.box((x0 - 0.04, high - 0.01, z0 - 0.04), (x1 + 0.04, high + 0.05, z1 + 0.04), TIMBER_DARK, bottom=True)
    lows = np.linspace(z0 - 0.08, z1 + 0.08, 7)
    for i, (near, far) in enumerate(pairwise(float(v) for v in lows)):
        shade = PLANK_ROOF * rng.uniform(0.86, 1.14)
        b.box((x0 - 0.08 + rng.uniform(0.0, 0.05), high + 0.03, near + 0.006), (x1 + 0.08 - rng.uniform(0.0, 0.05), high + 0.14 - 0.035 * (i % 2), far - 0.006), shade * 0.85, shade, True)


def add_hide_tent(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|tent|{detail}")
    cx, cz, yaw = TENT
    ux = spot(math.cos(yaw), 0.0, math.sin(yaw))
    uz = spot(-math.sin(yaw), 0.0, math.cos(yaw))
    half, deep, ridge = 0.86, 1.00, 1.48
    pt = lambda x, y, z: spot(cx, 0.0, cz) + ux * x + UP * y + uz * z
    b.tag = "tent.hide"
    rows, lengths = {2: (5, 6), 1: (3, 2), 0: (1, 1)}[detail]
    sheets = {}
    for way in (-1.0, 1.0):
        out = ux * way + UP * 0.6
        lean = (ux * way * ridge + UP * half) / math.hypot(ridge, half)
        for i in range(lengths + 1):
            along = 2.0 * i / lengths - 1.0
            for j in range(rows + 1):
                up = j / rows
                sag = (0.05 + 0.05 * abs(math.sin(math.pi * lengths * 0.5 * (along + 1.0) / 2.0))) * math.sin(math.pi * up) if detail else 0.0
                hem = rng.uniform(0.0, 0.07) if detail == 2 and j == 0 else 0.0
                ends = deep * (1.0 - 0.08 * up)
                sheets[way, i, j] = pt(way * (half * (1.0 - up) + hem), ridge * up - (0.03 * math.sin(math.pi * i / lengths) if j == rows and detail == 2 else 0.0), along * ends) - lean * sag
        for i in range(lengths):
            for j in range(rows):
                hide = (HIDE_TAN if way < 0 else HIDE_OCHRE) * (rng.uniform(0.88, 1.08) if detail == 2 else 1.0)
                if detail == 2 and rng.random() < 0.18:
                    hide = HIDE_PATCH * rng.uniform(0.95, 1.1)
                ring = [sheets[way, i, j], sheets[way, i + 1, j], sheets[way, i + 1, j + 1], sheets[way, i, j + 1]]
                b.face(ring, out, [hide * 0.9, hide * 0.9, hide * 1.04, hide * 1.04])
    for i, way in ((lengths, 1.0), (0, -1.0)):
        for j in range(rows):
            ring = [sheets[-1.0, i, j], sheets[1.0, i, j], sheets[1.0, i, j + 1], sheets[-1.0, i, j + 1]]
            b.face(ring, uz * way, HIDE_PATCH * (rng.uniform(0.92, 1.06) if detail == 2 else 1.0))
    if detail == 0:
        return
    b.tag = "tent.door"
    gap = 0.014
    front = lambda x, y, out: pt(x, y, deep * (1.0 - 0.08 * y / ridge) + out)
    b.face([front(-0.24, 0.0, gap), front(0.26, 0.0, gap), front(0.02, 1.02, gap)], uz, SOOT * 1.2)
    if detail == 2:
        flap = [front(0.26, 0.0, gap), front(0.52, 0.0, gap + 0.07), front(0.32, 0.52, gap + 0.045), front(0.02, 1.02, gap)]
        b.prism(flap, [p + uz * 0.018 for p in flap], HIDE_TAN * 0.75, (HIDE_TAN * 0.6, HIDE_TAN * 0.92))
    b.tag = "tent.poles"
    sides = 5 if detail == 2 else 3
    for z in (deep + 0.02, -deep - 0.02):
        for way in (-1.0, 1.0):
            foot, head = pt(way * (half + 0.02), 0.0, z), pt(-way * 0.17, ridge + 0.28, z * 0.92)
            b.beam(foot + uz * 0.02 * way, head + uz * 0.02 * way, 0.045, 0.030, sides, TIMBER_DARK * (1.0 if way < 0 else 1.15), detail == 2)
    if detail == 1:
        return
    b.beam(pt(0.0, ridge + 0.01, -deep * 1.08), pt(0.0, ridge + 0.02, deep * 1.08), 0.042, 0.036, 5, TIMBER_WORN)
    for z in (deep * 0.94, -deep * 0.94):
        b.block(pt(0.0, ridge + 0.02, z), ux * 0.06, UP * 0.05, uz * 0.075, STRAW_ROPE)
    b.tag = "tent.stones"
    for way in (-1.0, 1.0):
        for z in (-0.82, -0.28, 0.27, 0.80):
            b.rock(pt(way * (half + 0.06), 0.0, z + rng.uniform(-0.08, 0.08)), (0.11, rng.uniform(0.09, 0.14), 0.09), 5, STONE_BASE * rng.uniform(0.82, 1.05), rng)


def disc(x: float, y: float, z: float, reach: float, sides: int, rough: float = 0.0, rng: random.Random | None = None) -> list[np.ndarray]:
    return [spot(x + reach * grow * math.cos(a), y, z + reach * grow * math.sin(a))
            for i in range(sides) for a, grow in [(2.0 * math.pi * i / sides, 1.0 + (rng.uniform(-rough, rough) if rng else 0.0))]]


def add_hearth(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|hearth|{detail}")
    x, z = HEARTH
    b.tag = "hearth.stone"
    if detail == 0:
        b.prism(disc(x, 0.0, z, 0.62, 6), disc(x, 0.18, z, 0.52, 6), STONE_BASE)
        b.tag = "hearth.fire"
        b.face(disc(x, 0.18, z, 0.52, 6), UP, ASH_COLOR)
        return
    count = 13 if detail == 2 else 7
    for i in range(count):
        a = 2.0 * math.pi * i / count + rng.uniform(-0.05, 0.05)
        wide = 0.125 if detail == 2 else 0.21
        b.rock(spot(x + 0.49 * math.cos(a), 0.0, z + 0.49 * math.sin(a)), (wide * rng.uniform(0.95, 1.2), rng.uniform(0.17, 0.25), wide * rng.uniform(0.95, 1.2)), 6 if detail == 2 else 4, (STONE_BASE if i % 2 else STONE_DARK) * rng.uniform(0.86, 1.04), rng)
    b.tag = "hearth.fire"
    b.face(disc(x, 0.08, z, 0.46, 10 if detail == 2 else 6), UP, ASH_COLOR)
    if detail == 1:
        b.prism(disc(x, 0.08, z, 0.22, 5), disc(x, 0.28, z, 0.08, 5), EMBER_COLOR * 0.6, (None, EMBER_COLOR))
        b.tag = "hearth.stores"
        heap = [(1.13, 0.0), (1.72, 0.0), (1.55, 0.38), (1.30, 0.38)]
        b.prism([spot(px, y, -1.44) for px, y in heap], [spot(px, y, -0.86) for px, y in heap], TIMBER_WORN, (TIMBER_WORN, TIMBER_WORN))
        return
    b.prism(disc(x, 0.08, z, 0.22, 7, 0.15, rng), disc(x, 0.17, z, 0.08, 7), EMBER_COLOR * 0.85, (None, EMBER_COLOR), (1.0, 0.55, 0.8))
    for i in range(5):
        a = 2.0 * math.pi * i / 5 + 0.3
        b.beam(spot(x + 0.33 * math.cos(a), 0.11, z + 0.33 * math.sin(a)), spot(x - 0.06 * math.cos(a), 0.29, z - 0.06 * math.sin(a)), 0.045, 0.032, 5, DOOR_DARK * rng.uniform(0.8, 1.2))
    b.tag = "hearth.stores"
    for px, pz, size in ((1.28, 0.66, 0.10), (1.36, 0.36, 0.075), (0.05, 0.78, 0.085)):
        b.prism(disc(px, 0.0, pz, size * 0.7, 7), disc(px, size, pz, size, 7), SOOT * 1.7)
        b.prism(disc(px, size, pz, size, 7), disc(px, size * 1.8, pz, size * 0.8, 7), SOOT * 2.0, (None, SOOT * 0.7))
    for row, logs in enumerate((4, 3, 2)):
        for i in range(logs):
            at = 1.20 + 0.075 * row + 0.15 * i
            y = 0.07 + 0.125 * row
            slip = rng.uniform(-0.05, 0.05)
            b.beam(spot(at, y, -1.42 + slip), spot(at + rng.uniform(-0.01, 0.01), y, -0.86 + slip), 0.075, 0.07, 6, TIMBER_WORN * rng.uniform(0.82, 1.12))
    for i in range(4):
        b.prism(disc(1.98 + rng.uniform(-0.03, 0.03), 0.05 * i, -1.18 + rng.uniform(-0.03, 0.03), 0.15, 7), disc(1.98, 0.05 * i + 0.055, -1.18, 0.135, 7), DARK_EARTH * rng.uniform(0.8, 1.0), (None, DARK_EARTH))


def add_well(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|well|{detail}")
    x, z = WELL
    b.tag = "well.stone"
    high = 0.46
    if detail == 0:
        b.prism(disc(x, 0.0, z, 0.42, 6), disc(x, high, z, 0.40, 6), STONE_BASE, (None, STONE_DARK * 0.75))
        b.tag = "well.roof"
        eave = [spot(x - 0.44, 1.02, z - 0.34), spot(x + 0.44, 1.02, z - 0.34), spot(x + 0.44, 1.02, z + 0.34), spot(x - 0.44, 1.02, z + 0.34)]
        tips = [spot(x - 0.44, 1.28, z), spot(x + 0.44, 1.28, z)]
        b.face([eave[0], eave[1], tips[1], tips[0]], UP - spot(0.0, 0.0, 1.0), PLANK_ROOF)
        b.face([eave[3], eave[2], tips[1], tips[0]], UP + spot(0.0, 0.0, 1.0), PLANK_ROOF)
        b.face([eave[0], eave[3], tips[0]], spot(-1.0, 0.0, 0.0), TIMBER_DARK)
        b.face([eave[1], eave[2], tips[1]], spot(1.0, 0.0, 0.0), TIMBER_DARK)
        b.face(eave, -UP, TIMBER_DARK)
        return
    sides = 12 if detail == 2 else 8
    rough = 0.035 if detail == 2 else 0.0
    levels = (0.0, 0.15, 0.31, high) if detail == 2 else (0.0, high)
    for i, (low, top) in enumerate(pairwise(levels)):
        turn = 0.5 * (i % 2)
        rings = [[spot(x + 0.42 * grow * math.cos(2.0 * math.pi * (k + turn) / sides), y, z + 0.42 * grow * math.sin(2.0 * math.pi * (k + turn) / sides))
                  for k, grow in enumerate(grows)] for y, grows in ((low, [1.0 + rng.uniform(-rough, rough) for _ in range(sides)]), (top, [0.985 + rng.uniform(-rough, rough) for _ in range(sides)]))]
        b.prism(rings[0], rings[1], STONE_BASE, (None, STONE_DARK if i < len(levels) - 2 else None), [rng.uniform(0.82, 1.08) for _ in range(sides)])
    outer = rings[1]
    inner = [spot(x + 0.27 * math.cos(2.0 * math.pi * (k + turn) / sides), high, z + 0.27 * math.sin(2.0 * math.pi * (k + turn) / sides)) for k in range(sides)]
    water = [p - UP * 0.16 for p in inner]
    for i in range(sides):
        j = (i + 1) % sides
        b.face([outer[i], outer[j], inner[j], inner[i]], UP, STONE_BASE * rng.uniform(0.95, 1.12))
        b.face([inner[i], inner[j], water[j], water[i]], spot(x, 0.0, z) - inner[i] * (1.0, 0.0, 1.0), STONE_DARK * 0.6)
    b.face(water, UP, WELL_WATER)
    b.tag = "well.frame"
    for way in (-1.0, 1.0):
        b.beam(spot(x + 0.36 * way, 0.0 if detail == 2 else 0.4, z), spot(x + 0.34 * way, 1.24, z), 0.045, 0.04, 5 if detail == 2 else 4, TIMBER_DARK, False)
    b.tag = "well.roof"
    for way in (-1.0, 1.0):
        out = spot(0.0, 0.34, 0.26 * way) / math.hypot(0.34, 0.26)
        ridge, eave = spot(x, 1.26, z), spot(x, 1.02, z + 0.34 * way)
        count = 5 if detail == 2 else 1
        for i in range(count):
            wide = 0.44 / count
            slip = rng.uniform(0.0, 0.03) if detail == 2 else 0.0
            middle = (ridge + eave) / 2.0 + spot(-0.44 + wide * (2 * i + 1), 0.0, 0.0)
            down = (eave - ridge) / 2.0 * (1.0 + slip)
            b.block(middle, spot(wide * 0.97, 0.0, 0.0), down, out * (0.018 + 0.008 * (i % 2)), PLANK_ROOF * (rng.uniform(0.84, 1.14) if detail == 2 else 1.0))
    if detail == 1:
        return
    b.tag = "well.frame"
    b.beam(spot(x - 0.42, 0.80, z), spot(x + 0.42, 0.80, z), 0.042, 0.042, 6, TIMBER_WORN)
    b.beam(spot(x, 0.80, z + 0.03), spot(x, 0.62, z + 0.03), 0.010, 0.010, 3, STRAW_ROPE, False)
    b.prism(disc(x, 0.48, z + 0.03, 0.065, 7), disc(x, 0.62, z + 0.03, 0.085, 7), TIMBER_WORN, (TIMBER_DARK, WELL_WATER), (1.0, 0.86))


def add_throne(b: Mesh, detail: int) -> None:
    rng = random.Random(f"dunlending|throne|{detail}")
    x, z = THRONE
    b.tag = "throne.seat"
    if detail == 0:
        b.box((x - 0.26, 0.0, z + 0.05), (x + 0.26, 0.74, z + 0.28), TIMBER_WORN)
        return
    b.tag = "throne.deck"
    if detail == 1:
        b.box((x - 0.48, 0.0, z - 0.36), (x + 0.48, 0.15, z + 0.36), TIMBER_WORN)
    else:
        b.box((x - 0.45, 0.0, z - 0.34), (x + 0.45, 0.10, z + 0.34), TIMBER_DARK)
        for i in range(6):
            near = z - 0.36 + 0.12 * i
            shade = TIMBER_WORN * rng.uniform(0.86, 1.12)
            b.box((x - 0.48 + rng.uniform(-0.03, 0.02), 0.08, near + 0.005), (x + 0.48 + rng.uniform(-0.02, 0.03), 0.15 + 0.008 * (i % 2), near + 0.115), shade * 0.85, shade, True)
    b.tag = "throne.seat"
    b.box((x - 0.22, 0.14, z - 0.12), (x + 0.22, 0.36, z + 0.24), TIMBER_DARK * 1.1)
    b.box((x - 0.22, 0.34, z + 0.18), (x + 0.22, 0.70, z + 0.25), TIMBER_DARK * 1.1)
    b.tag = "throne.fur"
    b.box((x - 0.19, 0.34, z - 0.15), (x + 0.19, 0.42, z + 0.19), FUR * 0.92, FUR)
    b.box((x - 0.18, 0.40, z + 0.13), (x + 0.18, 0.74, z + 0.19), FUR, FUR * 1.05)
    if detail == 2:
        b.tag = "throne.seat"
        for way in (-1.0, 1.0):
            b.beam(spot(x + 0.24 * way, 0.14, z + 0.22), spot(x + 0.26 * way, 0.80, z + 0.24), 0.035, 0.026, 5, TIMBER_DARK)
            b.beam(spot(x + 0.24 * way, 0.14, z - 0.10), spot(x + 0.24 * way, 0.50, z - 0.10), 0.03, 0.028, 5, TIMBER_DARK)
            b.beam(spot(x + 0.24 * way, 0.50, z - 0.14), spot(x + 0.24 * way, 0.51, z + 0.22), 0.026, 0.026, 4, TIMBER_WORN)
    b.tag = "throne.mats"
    for angle in (28.0, 54.0, 126.0, 152.0, 178.0):
        a = math.radians(angle)
        way = spot(math.cos(a), 0.0, math.sin(a))
        side = spot(-way[2], 0.0, way[0])
        middle = spot(CIRCLE[0], 0.035, CIRCLE[1]) + way * 1.38
        ring = [middle + way * u * 0.17 * rng.uniform(0.88, 1.1) + side * v * 0.22 * rng.uniform(0.88, 1.1) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        colour = (HIDE_PATCH if angle in (54.0, 152.0) else HIDE_OCHRE) * rng.uniform(0.85, 1.02)
        b.prism([p - UP * 0.03 for p in ring], [p + UP * 0.025 for p in ring], colour * 0.8, (None, colour))


def build_level(detail: int) -> Mesh:
    b = Mesh()
    add_ground(b, (4, 10, 22)[detail])
    for hut in HUTS:
        add_hut(b, hut, detail)
    add_byre(b, detail)
    add_corral(b, detail)
    add_dog_cage(b, detail)
    add_hide_tent(b, detail)
    add_hearth(b, detail)
    add_well(b, detail)
    add_throne(b, detail)
    return b


def build_levels() -> tuple[Mesh, Mesh, Mesh]:
    fine, middle, far = build_level(2), build_level(1), build_level(0)
    middle.take_tones(fine, {})
    far.take_tones(fine, STANDS_FOR)
    return fine, middle, far


def part_counts(mesh: Mesh) -> dict[str, int]:
    return dict(Counter(tag.split(".")[0] for tag in mesh.tags))


def write_glb(path: Path, builder: Mesh, name: str, fingerprint: str) -> None:
    verts = np.array(builder.verts, dtype="<f4")
    norms = np.array(builder.normals, dtype="<f4")
    cols = np.array(builder.colours, dtype="<f4")
    idx_dtype = "<u2" if len(verts) < 65535 else "<u4"
    idx_comp = 5123 if idx_dtype == "<u2" else 5125
    indices = np.arange(len(verts), dtype=idx_dtype)

    v_bytes = verts.tobytes()
    n_bytes = norms.tobytes()
    c_bytes = cols.tobytes()
    i_bytes = indices.tobytes()

    def pad4(buf: bytes) -> bytes:
        rem = len(buf) % 4
        return buf if rem == 0 else buf + b"\x00" * (4 - rem)

    off_v = 0
    off_n = off_v + len(v_bytes)
    off_c = off_n + len(n_bytes)
    off_i = off_c + len(c_bytes)
    blob = pad4(v_bytes + n_bytes + c_bytes + i_bytes)

    vmin = verts.min(axis=0).tolist()
    vmax = verts.max(axis=0).tolist()

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "indemma-dunlending-small",
            "extras": {"dunlending_small_fingerprint": fingerprint},
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [
            {
                "name": "dunlending_small_vcol",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.94,
                },
            }
        ],
        "meshes": [
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                        "indices": 3,
                        "material": 0,
                    }
                ],
            }
        ],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": off_v, "byteLength": len(v_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_n, "byteLength": len(n_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_c, "byteLength": len(c_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_i, "byteLength": len(i_bytes), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": vmin, "max": vmax},
            {"bufferView": 1, "componentType": 5126, "count": len(norms), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(cols), "type": "VEC4"},
            {"bufferView": 3, "componentType": idx_comp, "count": len(indices), "type": "SCALAR"},
        ],
    }

    j_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(j_bytes) % 4 != 0:
        j_bytes += b" "

    total = 12 + 8 + len(j_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total)
    j_chunk = struct.pack("<II", len(j_bytes), 0x4E4F534A) + j_bytes
    b_chunk = struct.pack("<II", len(blob), 0x004E4942) + blob
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + j_chunk + b_chunk)


def read_glb_fingerprint(path: Path) -> str:
    raw = path.read_bytes()
    jlen = struct.unpack_from("<I", raw, 12)[0]
    gltf = json.loads(raw[20:20 + jlen].decode("utf-8"))
    return str(gltf.get("asset", {}).get("extras", {}).get("dunlending_small_fingerprint", ""))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "assets/house_parts/small_towns")
    ap.add_argument("--name", default="dunlending_village")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)

    fp = input_fingerprint()
    p0 = args.out / f"{args.name}.glb"
    p1 = args.out / f"{args.name}_LOD1.glb"
    p2 = args.out / f"{args.name}_LOD2.glb"

    if args.check:
        missing = [str(p) for p in (p0, p1, p2) if not p.exists()]
        if missing:
            print(f"MISSING: {', '.join(missing)}", file=sys.stderr)
            return 1
        bad = [str(p) for p in (p0, p1, p2) if read_glb_fingerprint(p) != fp]
        if bad:
            print(f"STALE: {', '.join(bad)} != {fp[:12]}", file=sys.stderr)
            return 1
        print(f"OK: {p0} (+ LOD1/LOD2) matches current Dunlending village inputs ({fp[:12]})")
        return 0

    levels = build_levels()
    counts = [level.triangles() for level in levels]
    if any(count > limit for count, limit in zip(counts, (LOD0_LIMIT, LOD1_LIMIT, LOD2_LIMIT), strict=True)):
        raise RuntimeError(f"triangle budget exceeded: {counts}")
    for path, level, suffix in zip((p0, p1, p2), levels, ("", "_LOD1", "_LOD2"), strict=True):
        write_glb(path, level, f"{args.name}{suffix}", fp)
        low, high = level.bounds()
        print(f"{args.name}{suffix}: {level.triangles()} tris, size={[round(b - a, 3) for a, b in zip(low, high, strict=True)]}, min_y={low[1]:.4f}, {part_counts(level)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
