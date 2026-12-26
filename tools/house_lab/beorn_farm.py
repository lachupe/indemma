from __future__ import annotations

import argparse
import json
import math
import random
import sys
from dataclasses import dataclass, field
from itertools import pairwise
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab.beorn_paint import painted_levels
from tools.house_lab.log_parts import Shape, unit

FOLDER = ROOT / "assets" / "house_parts" / "beorn_farm"
NAMES = ('stable', 'barn', 'byre', 'shed', 'granary')
NEAR, MIDDLE, FAR = 0, 1, 2
SUFFIX = ("", "_LOD1", "_LOD2")
STEP = 0.52
FIRST = 0.31
OVER = 0.45
POST = 0.54
LOG_LOW, LOG_HIGH = 0.54, 0.62
BARK = ("6f5a41", "66523a", "75604a", "6a563d", "705c44", "635038")
STRAW = ("c0a463", "b39a5c", "cdb374", "a68f55", "b8a05f")
STRIPS = ("302a21", "342d24", "382f26", "322b22")
LEAF = "3a3329"
FLOOR = "2a241f"
UP = np.array((0.0, 1.0, 0.0))


def linear(hex_tone: str, shade: float = 1.0) -> tuple[float, float, float]:
    out = []
    for i in (0, 2, 4):
        c = int(hex_tone[i:i + 2], 16) / 255.0
        out.append(min(1.0, (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) * shade))
    return tuple(out)


@dataclass(frozen=True)
class Detail:
    sides: int
    seg: float
    wave: bool
    piece: float
    course: float
    cell: float
    board: float


DETAILS = (Detail(9, 1.25, True, 6.5, 0.62, 1.15, 0.3), Detail(6, 99.0, False, 6.5, 1.5, 3.2, 1.3), Detail(4, 99.0, False, 99.0, 99.0, 99.0, 99.0))


@dataclass
class Spec:
    name: str
    width: float
    depth: float
    courses: int
    pitch: float
    roof: str
    door: tuple | None = None
    door_wall: str = "front"
    raised: float = 0.0
    ramp: bool = False
    turn: float = 0.0
    over: float = 0.7


SPECS = {
    "stable": Spec("stable", 5.0, 14.0, 5, 45.0, "thatch", (0.0, 3.2, 4), "front"),
    "barn": Spec("barn", 6.4, 7.4, 7, 42.0, "thatch", (0.0, 2.7, 5), "front", over=0.8),
    "byre": Spec("byre", 4.4, 8.0, 5, 45.0, "thatch", (-1.4, 1.4, 4), "side", turn=-90.0),
    "shed": Spec("shed", 3.4, 3.0, 5, 40.0, "boards", (0.0, 1.3, 4), "front", over=0.5),
    "granary": Spec("granary", 6.0, 6.0, 7, 40.0, "boards", None, "front", raised=1.15, ramp=True, over=0.7),
}


@dataclass
class Yard:
    spec: Spec
    level: int
    doors: bool = True
    shape: Shape = field(init=False)
    trunks: list = field(default_factory=list)
    openings: list = field(default_factory=list)

    def __post_init__(self):
        self.shape = Shape(f"beorn-{self.spec.name}")
        self.rng = random.Random(f"{self.spec.name}-{self.level}")
        self.look = DETAILS[self.level]

    def trunk(self, a, b, dia: float, role: str, tone: str | None = None) -> None:
        a, b = np.array(a, float), np.array(b, float)
        axis, length = unit(b - a), float(np.linalg.norm(b - a))
        side = unit(np.cross(axis, UP)) if abs(axis[1]) < 0.99 else np.array((1.0, 0.0, 0.0))
        lift = np.cross(side, axis)
        d, rng = self.look, self.rng
        marks = np.linspace(0.0, length, max(2, math.ceil(length / d.seg) + 1))
        sides = d.sides
        base = tone or rng.choice(BARK)
        phase, knots = rng.uniform(0, math.tau), [(rng.uniform(0.1, 0.9) * length, rng.uniform(0, math.tau)) for _ in range(2)]
        rings, near_far = [], []
        for m in marks:
            ring = []
            for k in range(sides + 1):
                turn = math.tau * k / sides
                out = side * math.cos(turn) + lift * math.sin(turn)
                bump = 0.0
                if d.wave:
                    bump = 0.025 * math.sin(2 * turn + m * 0.9 + phase) + 0.015 * math.sin(3 * turn - m * 1.7) + sum(0.03 * math.exp(-((m - at) / 0.2) ** 2 - (math.remainder(turn - way, math.tau) / 0.5) ** 2) for at, way in knots)
                reach = dia / 2 * (1.0 + bump)
                shade = 0.93 + 0.07 * math.sin(turn + 0.4) - 0.34 * max(0.0, -math.sin(turn)) ** 2 if d.wave else 0.9 - 0.25 * max(0.0, -out[1])
                at = a + axis * m + out * reach
                ring.append(self.shape.vertex(at, out, linear(base, shade), 1.0, (m, reach * turn)))
                if k < sides:
                    near_far.append(reach)
            rings.append(ring)
        for low, high in pairwise(rings):
            for k in range(sides):
                mid = math.tau * (k + 0.5) / sides
                self.shape.face([low[k], low[k + 1], high[k + 1], high[k]], side * math.cos(mid) + lift * math.sin(mid))
        for ring, way in ((rings[0], -1.0), (rings[-1], 1.0)):
            points = [tuple(self.shape.rows[i][:3]) for i in ring[:-1]]
            self.shape.flat(points, axis * way, linear(base, 0.8), 1.0, [(0.0, 0.0)] * len(points))
        self.trunks.append({"role": role, "a": a.copy(), "b": b.copy(), "thin": 2 * min(near_far), "thick": 2 * max(near_far), "dia": dia})

    def prism(self, bottom, top, tone) -> None:
        corners = [np.array(p, float) for p in (*bottom, *top)]
        centre = sum(corners) / 8
        for ids in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            pts = [corners[i] for i in ids]
            n = unit(np.cross(pts[2] - pts[0], pts[3] - pts[1]))
            if n @ (sum(pts) / 4 - centre) < 0:
                n = -n
            self.shape.flat(pts, n, tone, 1.0, [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)])

    def slab(self, lo, hi, tone) -> None:
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        self.prism([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], tone)

    def course_y(self, k: int, shift: float = 0.0) -> float:
        return self.spec.raised + FIRST + k * STEP + shift

    def dia_of(self, k: int) -> float:
        return round(0.58 + 0.04 * math.sin(k * 2.3 + len(self.spec.name)), 3) + self.rng.uniform(-0.015, 0.015)

    def pieces(self, a: float, b: float, parity: int) -> list[tuple[float, float]]:
        cap = self.look.piece
        count = max(1, math.ceil((b - a) / cap))
        if count == 1:
            return [(a, b)]
        cuts = [a + (b - a) * (i + (0.1 * (1 if parity else -1) if 0 < i < count else 0.0)) / count for i in range(count + 1)]
        return list(pairwise(cuts))

    def wall(self, axis: str, fixed: float, length: float, shift: float, hole: tuple | None, label: str) -> None:
        half = length / 2 + OVER
        for k in range(self.spec.courses):
            y, dia = self.course_y(k, shift), self.dia_of(k)
            runs = [(-half, half)]
            if hole and k < hole[2]:
                runs = [(-half, hole[0] - hole[1] / 2 - POST / 2), (hole[0] + hole[1] / 2 + POST / 2, half)]
            for a, b in runs:
                for lo, hi in self.pieces(a, b, k % 2):
                    p, q = ((lo, y, fixed), (hi, y, fixed)) if axis == "x" else ((fixed, y, lo), (fixed, y, hi))
                    self.trunk(p, q, dia + self.rng.uniform(-0.01, 0.01), label)

    def build(self) -> Yard:
        s = self.spec
        hw, hd = s.width / 2, s.depth / 2
        front = s.door and s.door_wall == "front"
        side = s.door and s.door_wall == "side"
        self.wall("x", hd, s.width, 0.0, s.door if front else None, "wall")
        self.wall("x", -hd, s.width, 0.0, None, "wall")
        self.wall("z", hw, s.depth, STEP / 2, s.door if side else None, "wall")
        self.wall("z", -hw, s.depth, STEP / 2, None, "wall")
        if s.door:
            self.frame(s)
        if s.raised:
            self.stilts(s)
        self.floor(s)
        top = self.course_y(s.courses - 1, STEP / 2) + 0.3
        tan = math.tan(math.radians(s.pitch))
        edge = hw + 0.3
        for z in (hd, -hd):
            self.gable(z, edge, top, tan)
        for x in (-hw, hw):
            self.trunk((x, top - 0.1, -hd - OVER), (x, top - 0.1, hd + OVER), 0.54, "plate", None)
        self.trunk((0.0, top + edge * tan - 0.3, -hd - 0.9), (0.0, top + edge * tan - 0.3, hd + 0.9), 0.54, "ridge")
        if s.roof == "thatch":
            self.thatch(s, edge, top, tan)
        else:
            self.boards(s, edge, top, tan)
        if s.ramp:
            self.ramp(s)
        self.turn(s.turn)
        return self

    def frame(self, s: Spec) -> None:
        c, w, kopen = s.door
        k = kopen
        y = self.course_y(k, STEP / 2 if s.door_wall == "side" else 0.0)
        height = y - self.dia_of(k) / 2
        if s.door_wall == "front":
            plane, along = s.depth / 2, "x"
        else:
            plane, along = s.width / 2, "z"
        for sign in (-1, 1):
            off = c + sign * (w / 2 + POST / 2)
            a, b = ((off, 0.0, plane), (off, height, plane)) if along == "x" else ((plane, 0.0, off), (plane, height, off))
            self.trunk(a, b, POST, "jamb")
        self.openings.append({"along": along, "plane": plane, "centre": c, "width": w, "height": height})
        if self.doors and s.name != "stable":
            self.leaves(along, plane, c, w, height, 2 if s.name == "barn" else 1)

    def leaves(self, along: str, plane: float, c: float, w: float, height: float, count: int) -> None:
        each = w / count
        for i in range(count):
            lo = c - w / 2 + i * each + 0.02
            hi = lo + each - 0.04
            for strip in range(4):
                a, b = lo + (hi - lo) * strip / 4, lo + (hi - lo) * (strip + 1) / 4 - 0.01
                tone = linear(LEAF, 0.9 + 0.2 * self.rng.random())
                box = ((a, 0.02, plane - 0.05), (b, height - 0.04, plane + 0.05)) if along == "x" else ((plane - 0.05, 0.02, a), (plane + 0.05, height - 0.04, b))
                self.slab(*box, tone)
            for y in (0.4, height - 0.5):
                box = ((lo, y, plane + 0.05), (hi, y + 0.14, plane + 0.1)) if along == "x" else ((plane + 0.05, y, lo), (plane + 0.1, y + 0.14, hi))
                self.slab(*box, linear(LEAF, 0.7))

    def stilts(self, s: Spec) -> None:
        hw, hd = s.width / 2, s.depth / 2
        for x in (-hw, hw):
            for z in (-hd, hd):
                self.trunk((x, 0.0, z), (x, s.raised - 0.3, z), 0.64, "stilt")
        for x in (-hw, hw):
            self.trunk((x, s.raised - 0.3, -hd - OVER), (x, s.raised - 0.3, hd + OVER), 0.6, "sleeper")

    def floor(self, s: Spec) -> None:
        hw, hd = s.width / 2 - 0.1, s.depth / 2 - 0.1
        y = s.raised
        self.slab((-hw, y + 0.01, -hd), (hw, y + 0.12, hd), linear(FLOOR))

    def gable(self, z: float, edge: float, top: float, tan: float) -> None:
        k = self.spec.courses
        while True:
            y = self.course_y(k)
            dia = self.dia_of(k)
            half = edge - (y + dia / 2 - top + 0.15) / tan - 0.15
            if half < 0.55:
                break
            self.trunk((-half, y, z), (half, y, z), dia, "gable")
            k += 1

    def thatch(self, s: Spec, edge: float, top: float, tan: float) -> None:
        d, rng = self.look, self.rng
        over = s.over
        eave_x, eave_y = edge + over, top - over * tan
        ridge_y = top + edge * tan
        z0, z1 = -s.depth / 2 - 0.2 - s.over, s.depth / 2 + 0.2 + s.over
        slope = math.hypot(eave_x, ridge_y - eave_y)
        ncourse = 1 if self.level == FAR else max(1, round(slope / d.course))
        ncell = 1 if self.level == FAR else max(1, round((z1 - z0) / d.cell))
        thick = 0.34
        for sign in (-1, 1):
            n = unit(np.array((sign * (ridge_y - eave_y), eave_x, 0.0)))
            for i in range(ncourse):
                for j in range(ncell):
                    t0, t1 = i / ncourse, (i + 1) / ncourse
                    za, zb = z0 + (z1 - z0) * j / ncell, z0 + (z1 - z0) * (j + 1) / ncell
                    b = [np.array((sign * eave_x * (1 - t), eave_y + (ridge_y - eave_y) * t, z)) for t, z in ((t0, za), (t1, za), (t1, zb), (t0, zb))]
                    lap = (0.04, -0.05) if self.level == NEAR else (0.0, 0.0)
                    jitter = rng.uniform(-0.03, 0.03) * (self.level == NEAR)
                    heights = [thick + lap[0] + jitter, thick + lap[1] + jitter, thick + lap[1] + jitter, thick + lap[0] + jitter]
                    tone = linear(rng.choice(STRAW), rng.uniform(0.88, 1.05))
                    bottom = [p - n * 0.02 for p in b]
                    self.prism(bottom, [p + n * h for p, h in zip(b, heights, strict=True)], tone)
        self.ridge_roll(ridge_y + thick - 0.05, z0, z1)
        self.rafters(s, edge, top, tan, z0, z1)

    def ridge_roll(self, y: float, z0: float, z1: float) -> None:
        sides = 8 if self.level == NEAR else 5 if self.level == MIDDLE else 4
        rings = []
        for z in (z0 + 0.1, z1 - 0.1):
            ring = []
            for k in range(sides + 1):
                turn = math.tau * k / sides
                out = np.array((math.cos(turn), math.sin(turn), 0.0))
                ring.append(self.shape.vertex((out[0] * 0.38, y + out[1] * 0.26, z), out, linear(STRAW[0], 0.85), 1.0, (z, turn)))
            rings.append(ring)
        for k in range(sides):
            mid = math.tau * (k + 0.5) / sides
            self.shape.face([rings[0][k], rings[0][k + 1], rings[1][k + 1], rings[1][k]], (math.cos(mid), math.sin(mid), 0.0))
        for ring, way in zip(rings, (-1.0, 1.0), strict=True):
            self.shape.flat([tuple(self.shape.rows[i][:3]) for i in ring[:-1]], (0.0, 0.0, way), linear(STRAW[3]), 1.0, [(0.0, 0.0)] * sides)

    def rafters(self, s: Spec, edge: float, top: float, tan: float, z0: float, z1: float) -> None:
        if self.level != NEAR:
            return
        count = max(3, round((z1 - z0) / 1.6))
        for i in range(count):
            z = z0 + 0.5 + (z1 - z0 - 1.0) * i / (count - 1)
            for sign in (-1, 1):
                a = (sign * (edge + 0.3), top - 0.3 * tan - 0.15, z)
                b = (sign * 0.1, top + edge * tan - 0.25, z)
                self.pole(a, b, 0.09)

    def pole(self, a, b, width: float) -> None:
        a, b = np.array(a, float), np.array(b, float)
        axis = unit(b - a)
        side = unit(np.cross(axis, UP)) * width
        lift = unit(np.cross(side, axis)) * width
        corners = [a - side - lift, a + side - lift, a + side + lift, a - side + lift]
        self.prism(corners, [c + (b - a) for c in corners], linear("4a3d2c"))

    def boards(self, s: Spec, edge: float, top: float, tan: float) -> None:
        d, rng = self.look, self.rng
        over = s.over
        eave_x, eave_y = edge + over, top - over * tan
        ridge_y = top + edge * tan
        z0, z1 = -s.depth / 2 - 0.15 - s.over, s.depth / 2 + 0.15 + s.over
        wide = d.board if self.level != FAR else z1 - z0
        count = max(1, round((z1 - z0) / wide))
        rows = 2 if self.level == NEAR else 1
        for sign in (-1, 1):
            n = unit(np.array((sign * (ridge_y - eave_y), eave_x, 0.0)))
            for j in range(count):
                za, zb = z0 + (z1 - z0) * j / count, z0 + (z1 - z0) * (j + 1) / count
                tone = linear(STRIPS[j % 4], rng.uniform(1.5, 1.9))
                cuts = [0.0, 1.0] if rows == 1 else [0.0, 0.42 + 0.16 * rng.random(), 1.0]
                for row, (t0, t1) in enumerate(pairwise(cuts)):
                    lift = 0.05 * row
                    gap = 0.012 if self.level == NEAR else 0.0
                    b = [np.array((sign * eave_x * (1 - t), eave_y + (ridge_y - eave_y) * t, z)) for t, z in ((t0, za + gap), (t1 + 0.02 * row, za + gap), (t1 + 0.02 * row, zb - gap), (t0, zb - gap))]
                    thick = 0.1 + lift
                    self.prism([p - n * 0.02 for p in b], [p + n * thick for p in b], tone)
        self.slab((-0.3, ridge_y - 0.02, z0), (0.3, ridge_y + 0.12, z1), linear(STRIPS[1], 0.8))

    def ramp(self, s: Spec) -> None:
        hw = s.width / 2
        x = -(hw + 0.3 + 0.9)
        top_y = s.raised + FIRST + 3 * STEP + 0.4
        z_top, z_ground = -s.depth / 2 + 0.6, s.depth / 2 + 4.2
        pts = {1: (x, top_y, z_top), 0: (x, 0.5, z_ground)}
        for off in (-0.62, 0.62):
            self.trunk((x + off, pts[0][1] - 0.25, z_ground), (x + off, pts[1][1] - 0.25, z_top), 0.54, "stringer")
        axis = unit(np.array(pts[1]) - np.array(pts[0]))
        length = float(np.linalg.norm(np.array(pts[1]) - np.array(pts[0])))
        count = max(2, round(length / 0.34)) if self.level == NEAR else max(2, round(length / 1.0))
        for i in range(count):
            t = (i + 0.5) / count * length
            c = np.array(pts[0]) + axis * t
            step = length / count
            a, b = c - axis * step / 2, c + axis * step / 2
            low = [(x - 0.9, a[1] + 0.0, a[2]), (x + 0.9, a[1] + 0.0, a[2]), (x + 0.9, b[1], b[2]), (x - 0.9, b[1], b[2])]
            high = [(p[0], p[1] + 0.14, p[2]) for p in low]
            self.prism(low, high, linear(("4d4132", "55483a", "493d2f")[i % 3], rng_tone(i)))
        self.slab((x - 1.0, top_y - 0.1, -s.depth / 2 - 0.1), (x + 1.0, top_y + 0.06, z_top + 0.2), linear("55483a"))
        for z in (-s.depth / 2 + 0.2, z_top + 0.2):
            self.trunk((x - 0.85, 0.0, z), (x - 0.85, top_y - 0.1, z), 0.54, "landing-post")

    def turn(self, degrees: float) -> None:
        if not degrees:
            return
        c, sn = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
        spin = lambda p: np.array((p[0] * c + p[2] * sn, p[1], -p[0] * sn + p[2] * c))
        for i, row in enumerate(self.shape.rows):
            self.shape.rows[i] = (*spin(row[0:3]), *spin(row[3:6]), *row[6:])
        for t in self.trunks:
            t["a"], t["b"] = spin(t["a"]), spin(t["b"])
        for o in self.openings:
            o["along"] = "z" if o["along"] == "x" else "x"
            o["centre"] = -o["centre"]

    def bounds(self) -> tuple[np.ndarray, np.ndarray]:
        pts = np.array([row[:3] for row in self.shape.rows])
        return pts.min(axis=0), pts.max(axis=0)


def rng_tone(i: int) -> float:
    return 0.9 + 0.1 * ((i * 7) % 5) / 4


def build(name: str, level: int, doors: bool = True) -> Yard:
    return Yard(SPECS[name], level, doors).build()


def glbs_of(levels: list[Yard]) -> list[bytes]:
    return painted_levels([made.shape for made in levels])


def triangles(made: Yard) -> int:
    rows, order = np.array(made.shape.rows, float), np.array(made.shape.faces)
    area = np.linalg.norm(np.cross(rows[order[:, 1], :3] - rows[order[:, 0], :3], rows[order[:, 2], :3] - rows[order[:, 0], :3]), axis=1)
    return int((area > 1e-7).sum())


EXTENT, SPACING = 130.0, 2.0
CELL = 16.0
FARM_SPACE = "space:beorns-farmstead"


def reach_of(point: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    way = np.array(b) - np.array(a)
    t = float(np.clip((np.array(point) - np.array(a)) @ way / max(float(way @ way), 1e-9), 0.0, 1.0))
    return float(np.linalg.norm(np.array(point) - np.array(a) - way * t))


def land_of(tracks: list) -> dict:
    wide = 2 * int(EXTENT / SPACING) + 1
    soil = []
    for j in range(wide):
        for i in range(wide):
            at = (-EXTENT + i * SPACING, -EXTENT + j * SPACING)
            soil.append(9 if min((reach_of(at, a, b) for a, b in tracks), default=99.0) < 1.4 else 0)
    return {"x": [-EXTENT, SPACING, wide], "z": [-EXTENT, SPACING, wide], "height": [0] * wide**2, "soil": soil}


def prop_row(piece: str, x: float, z: float, yaw: float) -> dict:
    return {"piece": piece, "at": [round(x, 3), 0.0, round(z, 3)], "turn": round(math.radians(yaw), 4), "height": 0.0, "tint": "none"}


def levels_scene() -> tuple[dict, list[str]]:
    props, views = [], []
    for i, name in enumerate(NAMES):
        z0 = (i - len(NAMES) / 2) * 40.0
        near = build(name, NEAR)
        lo, hi = near.bounds()
        span, high = float(max(hi[0] - lo[0], hi[2] - lo[2])), float(hi[1])
        for x, level in ((-30.0, NEAR), (0.0, MIDDLE), (30.0, FAR)):
            props.append(prop_row(f"house_parts/beorn_farm/beorn-{name}{SUFFIX[level]}", x, z0, 0.0))
        views.append(f"close-{name}:{-30.0 + 0.55 * span:.1f},{z0 + 0.95 * span:.1f},-30,{high * 0.4:.1f},{z0},20,{0.3 * high:.1f},0")
        views.append(f"middle-{name}:{0.3 * 42:.1f},{z0 + 42:.1f},0,{high * 0.4:.1f},{z0},20,{0.5 * high:.1f},0")
        views.append(f"levels-{name}:0,{z0 + 62:.1f},0,3,{z0},20,2,0")
    return {"origin": [0.0, 0.0], "pieces": [], "props": props, "land": land_of([])}, views


def farm_scene() -> tuple[dict, list[str]]:
    layout = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))
    readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
    home = layout["rooms"]["mume:2004822"]["local"]["at"]
    here = lambda key: ((layout["rooms"][key]["local"]["at"][0] - home[0]) * CELL, -(layout["rooms"][key]["local"]["at"][1] - home[1]) * CELL)
    props = []
    for key in layout["spaces"][FARM_SPACE]["rooms"]:
        for row in readings.get(key, {}).get("hand", []):
            if row.get("anchor") == "floor":
                x, z = here(key)
                cells = layout["rooms"][key].get("size", {}).get("cells", [1.0, 1.0])
                props.append(prop_row(row["pieces"][0], x + row["at"][0] * cells[0], z - row["at"][1] * cells[1], 180.0 - row["facing"]))
    spots = [here(key) for key in layout["spaces"][FARM_SPACE]["rooms"] if key in layout["rooms"]] + [here("mume:714704")]
    tracks = [(a, b) for a in spots for b in spots if a < b and abs(math.hypot(a[0] - b[0], a[1] - b[1]) - CELL) < 0.5]
    views = ["plan:0,60,0,0,0,0,90,0", "from-south:6,70,0,2.5,-5,20,6,0", "from-west:-70,-4,0,2.5,0,20,6,0", "from-east:70,-6,0,2.5,0,20,6,0", "track:-30,2,0,2.5,0,20,0,0", "hall-side:0,40,10,3,-4,20,0,0"]
    return {"origin": [0.0, 0.0], "pieces": [], "props": props, "land": land_of(tracks)}, views


def main() -> None:
    ask = argparse.ArgumentParser(description="Models the outbuildings of Beorn's farm (stable, barn, byre, shed, granary), each with a near, a middle and a far file (docs/current/house-parts.md)")
    ask.add_argument("--out", default=str(FOLDER))
    ask.add_argument("--levels", help="write the scene tools/house_lab/ring_view.gd draws, every building at its three levels in a row, and print its views")
    ask.add_argument("--farm", help="write the scene of the farm on its true positions and print its views")
    given = ask.parse_args()
    for path, make in ((given.levels, levels_scene), (given.farm, farm_scene)):
        if path:
            doc, views = make()
            Path(path).write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
            print(" ".join(f"--view={v}" for v in views))
            return
    out = Path(given.out)
    out.mkdir(parents=True, exist_ok=True)
    for name in NAMES:
        levels = [build(name, level) for level in (NEAR, MIDDLE, FAR)]
        for level, (made, glb) in enumerate(zip(levels, glbs_of(levels), strict=True)):
            (out / f"beorn-{name}{SUFFIX[level]}.glb").write_bytes(glb)
            low, high = made.bounds()
            print(f"beorn_farm: {name} level {level} {triangles(made)} triangles, {len(made.trunks)} trunks, size {np.round(high - low, 2).tolist()}")


if __name__ == "__main__":
    main()
