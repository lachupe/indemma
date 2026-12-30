from __future__ import annotations

import math
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import small_streets

COURSE, BLOCK = 0.24, 0.5
FOOT, FOOT_TALL = 0.62, 0.5
UP = np.array([0.0, 1.0, 0.0])
MOSS = np.array([0.36, 0.38, 0.25])


def worn(tone: np.ndarray, high: float, rng: random.Random, spread: float = 0.075) -> np.ndarray:
    held = tone * (1.0 + rng.uniform(-spread, spread * 0.8))
    if rng.random() < 0.07:
        held = held * 0.87
    foot = max(0.0, 1.0 - high / FOOT_TALL)
    return small_streets.mix(held * (1.0 - (1.0 - FOOT) * foot), MOSS, 0.3 * foot * rng.random())


def coursed(builder, a, b, low: float, high: float, out, tone: np.ndarray, rng: random.Random, lod: int, course: float = COURSE, block: float = BLOCK) -> None:
    a, b, out = np.asarray(a, float), np.asarray(b, float), np.asarray(out, float)
    long = float(np.linalg.norm(b - a))
    if long < 1e-6 or high - low < 1e-6:
        return
    rows = max(1, round((high - low) / course)) if lod == 0 else 2
    for row in range(rows):
        y0, y1 = (low + (high - low) * share for share in (row / rows, (row + 1) / rows)) if lod == 0 else ((low, low + (high - low) * 0.25), (low + (high - low) * 0.25, high))[row]
        count = max(1, round(long / block)) if lod == 0 else 1
        shift = 0.5 * (row % 2) if count > 1 else 0.0
        marks = sorted({0.0, 1.0, *((k + shift) / count for k in range(count + 1) if 0.0 < (k + shift) / count < 1.0)})
        for s, t in pairwise(marks):
            p, q = a + (b - a) * s, a + (b - a) * t
            small_streets.facing(builder, [(p[0], y0, p[1]), (q[0], y0, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1])],
                                 worn(tone, (y0 + y1) / 2, rng) if lod == 0 else tone * (0.78, 1.0)[row], (out[0], 0.0, out[1]))


class Frame:
    def __init__(self, x: float, z: float, turn: float, ground: float = 0.0):
        self.x, self.z, self.ground = x, z, ground
        self.c, self.s = math.cos(math.radians(turn)), math.sin(math.radians(turn))

    def flat(self, u: float, v: float) -> tuple[float, float]:
        return self.x + u * self.c + v * self.s, self.z - u * self.s + v * self.c

    def way(self, u: float, v: float) -> tuple[float, float]:
        return u * self.c + v * self.s, -u * self.s + v * self.c

    def at(self, u: float, y: float, v: float) -> tuple[float, float, float]:
        x, z = self.flat(u, v)
        return x, self.ground + y, z

    def face(self, builder, corners: list, tone: np.ndarray, toward: tuple) -> None:
        x, z = self.way(toward[0], toward[2])
        small_streets.facing(builder, [self.at(*spot) for spot in corners], tone, (x, toward[1], z))

    def box(self, builder, low: tuple, high: tuple, tone: np.ndarray, top: np.ndarray | None = None) -> None:
        (u0, y0, v0), (u1, y1, v1) = low, high
        self.face(builder, [(u0, y1, v0), (u1, y1, v0), (u1, y1, v1), (u0, y1, v1)], tone if top is None else top, (0, 1, 0))
        for v, side in ((v0, -1), (v1, 1)):
            self.face(builder, [(u0, y0, v), (u1, y0, v), (u1, y1, v), (u0, y1, v)], tone, (0, 0, side))
        for u, side in ((u0, -1), (u1, 1)):
            self.face(builder, [(u, y0, v0), (u, y0, v1), (u, y1, v1), (u, y1, v0)], tone, (side, 0, 0))

    def wall(self, builder, a: tuple, b: tuple, low: float, high: float, out: tuple, tone: np.ndarray, rng: random.Random, lod: int) -> None:
        coursed(builder, self.flat(*a), self.flat(*b), self.ground + low, self.ground + high, self.way(*out), tone, rng, lod)


def opening(builder, frame: Frame, side: tuple, half: tuple, share: float, low: float, wide: float, tall: float, look: dict, kind: str) -> None:
    along = (0.0, 1.0) if side[0] else (1.0, 0.0)
    reach, deep = (half[1], half[0]) if side[0] else (half[0], half[1])
    middle = reach * (2.0 * share - 1.0)

    def spot(u: float, y: float, off: float) -> tuple:
        return along[0] * (middle + u) + side[0] * (deep + off), y, along[1] * (middle + u) + side[1] * (deep + off)

    def panel(u0: float, u1: float, y0: float, y1: float, off: float, tone: np.ndarray) -> None:
        frame.face(builder, [spot(u0, y0, off), spot(u1, y0, off), spot(u1, y1, off), spot(u0, y1, off)], tone, (side[0], 0, side[1]))

    edge = 0.045
    panel(-wide / 2 - edge, wide / 2 + edge, low - (edge if kind == "window" else 0.0), low + tall + edge, 0.012, look["trim"])
    panel(-wide / 2, wide / 2, low, low + tall, 0.02, look["wood"] if kind == "door" else look["glass"])


def stone_house(builder, spot: tuple[float, float], size: tuple[float, float], turn: float, look: dict, lod: int, name: str) -> None:
    rng = random.Random(name)
    frame, (wide, deep) = Frame(*spot, turn), size
    hu, hv = wide / 2, deep / 2
    eave, ridge, wall, roof = look["eave"], look["ridge"], look["wall"], look["roof"]
    if lod == 2:
        along = look["along"] == "x"
        half, run = (hv, hu) if along else (hu, hv)
        put = (lambda a, y, c: (a, y, c)) if along else (lambda a, y, c: (c, y, a))
        for side in (-1, 1):
            frame.face(builder, [put(-run, eave * 0.6, side * half), put(run, eave * 0.6, side * half), put(run, ridge, 0.0), put(-run, ridge, 0.0)], roof, (0, 1, 0))
            frame.face(builder, [put(side * run, eave * 0.6, -half), put(side * run, eave * 0.6, half), put(side * run, ridge, 0.0)], wall, put(side, 0, 0))
        return
    sides = (((-hu, hv), (hu, hv), (0, 1)), ((hu, -hv), (-hu, -hv), (0, -1)), ((hu, hv), (hu, -hv), (1, 0)), ((-hu, -hv), (-hu, hv), (-1, 0)))
    for a, b, out in sides:
        frame.wall(builder, a, b, 0.0, eave, out, wall, rng, lod)
    along = look["along"] == "x"
    half, run = (hv, hu) if along else (hu, hv)
    put = (lambda a, y, c: (a, y, c)) if along else (lambda a, y, c: (c, y, a))
    steps = max(2, round((ridge - eave) / COURSE)) if lod == 0 else 1
    for end in (-1, 1):
        for k in range(steps):
            y0, y1 = eave + (ridge - eave) * k / steps, eave + (ridge - eave) * (k + 1) / steps
            c0, c1 = half * (1 - k / steps), half * (1 - (k + 1) / steps)
            cut = rng.uniform(-0.3, 0.3) if lod == 0 and c1 > 0.12 else None
            parts = ((-1.0, 1.0),) if cut is None else ((-1.0, cut), (cut, 1.0))
            for s, t in parts:
                corners = [put(end * run, y0, c0 * s), put(end * run, y0, c0 * t), put(end * run, y1, c1 * t), put(end * run, y1, c1 * s)]
                frame.face(builder, corners[:3] if c1 < 1e-6 else corners, worn(wall, y0, rng) if lod == 0 else wall, put(end, 0, 0))
    over, thick = (0.075, 0.05) if lod == 0 else (0.03, 0.0)
    fall = (ridge - eave) / half
    rows, cols = (max(3, round(math.hypot(half, ridge - eave) / 0.2)), max(2, round(2 * run / 0.52))) if lod == 0 else (1, 1)
    span, foot = run + over, half + over
    patched = rng.random() < look.get("patched", 0.0)
    hole = (rng.choice((-1, 1)), rng.randrange(rows), rng.randrange(cols))
    for side in (-1, 1):
        for i in range(rows):
            c0, c1 = foot * (1 - i / rows), foot * (1 - (i + 1) / rows)
            for j in range(cols):
                a0, a1 = -span + 2 * span * j / cols, -span + 2 * span * (j + 1) / cols
                tone = roof * (1.0 + (rng.uniform(-0.15, 0.13) if lod == 0 else 0.0)) * (1.0 if side > 0 else 0.92)
                if lod == 0 and rng.random() < 0.06:
                    tone = small_streets.mix(tone, MOSS, 0.45)
                if patched and side == hole[0] and abs(i - hole[1]) <= 1 and j == hole[2]:
                    tone = small_streets.mix(tone, look["wood"], 0.45)
                low, high = ridge - fall * c0 + thick, ridge - fall * c1 + thick
                frame.face(builder, [put(a0, low, side * c0), put(a1, low, side * c0), put(a1, high, side * c1), put(a0, high, side * c1)], tone, (0, 1, 0))
        if lod == 0:
            low = ridge - fall * foot
            frame.face(builder, [put(-span, low - 0.02, side * foot), put(span, low - 0.02, side * foot), put(span, low + thick, side * foot),
                                 put(-span, low + thick, side * foot)], roof * 0.6, put(0, 0, side))
            for end in (-1, 1):
                frame.face(builder, [put(end * span, low - 0.03, side * foot), put(end * span, low + thick, side * foot), put(end * span, ridge + thick, 0.0),
                                     put(end * span, ridge - 0.05, 0.0)], look["wood"] * 0.8, put(end, 0, 0))
    if lod:
        return
    a, c = put(-span, 0, -0.035), put(span, 0, 0.035)
    frame.box(builder, (min(a[0], c[0]), ridge + thick - 0.02, min(a[2], c[2])), (max(a[0], c[0]), ridge + thick + 0.035, max(a[2], c[2])), roof * 0.75)
    frame.box(builder, (-hu - 0.03, 0.0, -hv - 0.03), (hu + 0.03, 0.12, hv + 0.03), wall * 0.6, wall * 0.75)
    front = look.get("front", (0, 1))
    storeys = 2 if eave > 1.15 else 1
    tall = (eave - 0.12) / storeys
    door = look.get("door", 0.5)
    for side in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        length = deep if side[0] else wide
        count = max(1, round(length / 0.52))
        for storey in range(storeys):
            for k in range(count):
                share = (k + 0.5) / count
                if side == front and storey == 0 and abs(share - door) * length < 0.34:
                    continue
                if rng.random() < 0.16:
                    continue
                opening(builder, frame, side, (hu, hv), share, 0.12 + tall * storey + tall * 0.36, 0.13, min(0.24, tall * 0.42), look, "window")
        if side == front:
            opening(builder, frame, side, (hu, hv), door, 0.0, 0.24, 0.46, look, "door")
    for k in range(look.get("chimneys", 1)):
        at = put(run * (0.62, -0.55)[k], 0, half * 0.25)
        frame.box(builder, (at[0] - 0.075, ridge - 0.35, at[2] - 0.075), (at[0] + 0.075, ridge + 0.24, at[2] + 0.075), wall * 0.82, look["glass"])
        frame.box(builder, (at[0] - 0.095, ridge + 0.17, at[2] - 0.095), (at[0] + 0.095, ridge + 0.21, at[2] + 0.095), look["trim"])


def merlons(builder, frame: Frame, long: float, off: float, low: float, tone: np.ndarray, rng: random.Random, thick: float = 0.11, pitch: float = 0.43, rise: float = 0.21) -> None:
    count = max(1, round(long / pitch))
    for k in range(count):
        if rng.random() < 0.05:
            continue
        middle = long * ((k + 0.5) / count - 0.5)
        half = long / count * 0.29
        held = tone * rng.uniform(0.92, 1.08)
        frame.box(builder, (middle - half, low, off - thick / 2), (middle + half, low + rise * rng.uniform(0.86, 1.0), off + thick / 2), held, held * 1.14)


def curtain(builder, a: tuple, b: tuple, out: tuple, tall: float, thick: float, stone: np.ndarray, cap: np.ndarray, lod: int, name: str) -> None:
    rng = random.Random(name)
    long = math.dist(a, b)
    if long < 0.02:
        return
    turn = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))
    frame = Frame((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, turn)
    face = 1.0 if np.dot(frame.way(0, 1), out) > 0 else -1.0
    walk, half = tall - 0.21, thick / 2
    if lod == 2:
        frame.face(builder, [(-long / 2, tall, -half), (long / 2, tall, -half), (long / 2, tall, half), (-long / 2, tall, half)], cap, (0, 1, 0))
        for side in (-1, 1):
            frame.face(builder, [(-long / 2, 0.0, side * half), (long / 2, 0.0, side * half), (long / 2, tall, side * half), (-long / 2, tall, side * half)], stone, (0, 0, side))
        return
    for side in (-1, 1):
        coursed(builder, frame.flat(-long / 2, side * half), frame.flat(long / 2, side * half), 0.0, walk, frame.way(0, side), stone, rng, lod,
                *((0.25, 0.62) if side == face else (0.45, 1.2)))
        frame.face(builder, [(side * long / 2, 0.0, -half), (side * long / 2, 0.0, half), (side * long / 2, walk, half), (side * long / 2, walk, -half)], stone * 0.9, (side, 0, 0))
    frame.face(builder, [(-long / 2, walk, -half), (long / 2, walk, -half), (long / 2, walk, half), (-long / 2, walk, half)], cap * 0.86, (0, 1, 0))
    if lod == 0:
        frame.box(builder, (-long / 2, walk - 0.05, face * half - 0.02), (long / 2, walk, face * half + 0.035), cap * 0.8, cap)
        merlons(builder, frame, long, face * (half - 0.05), walk, cap, rng)
    else:
        merlons(builder, frame, long, face * (half - 0.05), walk, cap, rng, pitch=0.8)


def round_tower(builder, x: float, z: float, tall: float, radius: float, stone: np.ndarray, cap: np.ndarray, lod: int, name: str, slate: np.ndarray | None = None, spire: float = 0.0) -> None:
    rng = random.Random(name)
    if lod == 2:
        Frame(x, z, 0.0).box(builder, (-radius, 0.0, -radius), (radius, tall + spire * 0.6, radius), stone, cap if slate is None else slate)
        return
    sides = (12, 8)[lod]
    walk = tall if slate is not None else tall - 0.24

    def ring(r: float) -> list:
        return [(x + r * math.cos(math.tau * k / sides), z + r * math.sin(math.tau * k / sides)) for k in range(sides + 1)]

    batter = radius * 1.1
    rows = (max(3, round(walk / 0.3)), 2)[lod]
    for row in range(rows):
        low, high = walk * row / rows, walk * (row + 1) / rows
        inner, outer = (radius + (batter - radius) * max(0.0, 1.0 - y / (walk * 0.4)) for y in (high, low))
        for (p0, q0), (p1, q1) in zip(pairwise(ring(outer)), pairwise(ring(inner)), strict=True):
            middle = (np.array(p0) + np.array(q0)) / 2 - np.array([x, z])
            small_streets.facing(builder, [(p0[0], low, p0[1]), (q0[0], low, q0[1]), (q1[0], high, q1[1]), (p1[0], high, p1[1])],
                                 worn(stone, (low + high) / 2, rng) if lod == 0 else stone * (0.85 if row == 0 and rows > 1 else 1.0), (middle[0], 0.0, middle[1]))
    lip = radius * 1.14
    spots = ring(lip)
    for p, q in pairwise(spots):
        middle = (np.array(p) + np.array(q)) / 2 - np.array([x, z])
        small_streets.facing(builder, [(x, walk, z), (p[0], walk, p[1]), (q[0], walk, q[1])], cap * 0.86, UP)
        small_streets.facing(builder, [(p[0], walk - 0.16, p[1]), (q[0], walk - 0.16, q[1]), (q[0], walk, q[1]), (p[0], walk, p[1])], cap * 0.92, (middle[0], 0.0, middle[1]))
        if slate is not None:
            small_streets.facing(builder, [(x + (p[0] - x) * 1.1, walk, z + (p[1] - z) * 1.1), (x + (q[0] - x) * 1.1, walk, z + (q[1] - z) * 1.1), (x, walk + spire, z)],
                                 slate * rng.uniform(0.86, 1.1), (middle[0], 0.4, middle[1]))
    if slate is None and lod < 2:
        count = (8, 5)[lod]
        for k in range(count):
            turn = 360.0 * k / count
            frame = Frame(x + (lip - 0.06) * math.sin(math.radians(turn)), z + (lip - 0.06) * math.cos(math.radians(turn)), turn)
            half = math.pi * lip / count * 0.58
            frame.box(builder, (-half, walk, -0.05), (half, walk + 0.24 * rng.uniform(0.85, 1.0), 0.05), cap * rng.uniform(0.92, 1.05), cap * 1.1)
    if lod == 0:
        for k, y in enumerate((0.42, 0.68)):
            turn = 360.0 * (0.13 + 0.37 * k)
            frame = Frame(x, z, turn)
            frame.face(builder, [(-0.035, walk * y, radius + 0.02), (0.035, walk * y, radius + 0.02), (0.035, walk * y + 0.26, radius + 0.02), (-0.035, walk * y + 0.26, radius + 0.02)],
                       stone * 0.25, (0, 0, 1))


def square_tower(builder, x: float, z: float, tall: float, half: float, stone: np.ndarray, cap: np.ndarray, lod: int, name: str) -> None:
    rng = random.Random(name)
    frame, walk = Frame(x, z, 0.0), tall - 0.26
    if lod == 2:
        frame.box(builder, (-half, 0.0, -half), (half, tall, half), stone, cap)
        return
    for a, b, out in (((-half, half), (half, half), (0, 1)), ((half, -half), (-half, -half), (0, -1)), ((half, half), (half, -half), (1, 0)), ((-half, -half), (-half, half), (-1, 0))):
        coursed(builder, frame.flat(*a), frame.flat(*b), 0.0, walk, out, stone, rng, lod, 0.23, 0.45)
    lip = half + 0.05
    frame.box(builder, (-lip, walk - 0.2, -lip), (lip, walk, lip), cap * 0.9, cap * 0.86)
    for turn in (0, 90, 180, 270):
        merlons(builder, Frame(x, z, turn), 2 * lip, lip - 0.06, walk, cap, rng, 0.11, 0.36, 0.26)
    if lod == 0:
        for turn in (0, 90, 180, 270):
            own = Frame(x, z, turn)
            for y in (0.45, 0.7):
                own.face(builder, [(-0.04, walk * y, half + 0.012), (0.04, walk * y, half + 0.012), (0.04, walk * y + 0.28, half + 0.012), (-0.04, walk * y + 0.28, half + 0.012)],
                         stone * 0.25, (0, 0, 1))
