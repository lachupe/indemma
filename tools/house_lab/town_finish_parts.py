from __future__ import annotations

import argparse
import math
import os
from collections.abc import Callable
from dataclasses import dataclass
from itertools import pairwise

import numpy as np

from tools.house_lab import bree_stone_parts as B
from tools.house_lab import old_stone_parts as O
from tools.house_lab import ring_parts as R

PAINT, PLANK, OAK = R.BASE, R.OUTER, R.FRAME
STONE, SILVER, MARBLE = R.BASE, R.OUTER, R.FRAME
BRICK, FOOT = R.BASE, R.OUTER
BOARD, SLIM_BOARD = (0.24, 0.34), (0.16, 0.22)
MAN, STALL, HALF_DOOR = 1.8, 2.44, 1.35
HOLE = 0.12
STONE_DOOR = (0.55, 2.6)
BROWN, SHADOW = (0.8, 0.76, 0.72), (0.1, 0.085, 0.07)
WHITE, GREEN, LEAF = (0.86, 0.85, 0.8), (0.24, 0.35, 0.2), (0.07, 0.15, 0.07)
MAHOGANY, BURGUNDY = (0.8, 0.36, 0.26), (0.24, 0.05, 0.065)
RED, GOLD = (0.36, 0.06, 0.05), (0.6, 0.41, 0.14)
WOOL, HAY = (0.74, 0.7, 0.6), (0.72, 0.58, 0.28)
SOOT = ((0.9, 0.34), (1.4, 0.28), (2.0, 0.22), (2.8, 0.17), (B.HIGH, 0.13))
LEAVES = ((1.0, 0.0), (0.78, 0.38), (0.55, 0.76), (0.0, 1.2))

Tone = tuple[float, float, float]


@dataclass(frozen=True)
class Kind:
    finish: str
    layers: tuple[tuple[float, Tone, float], ...]
    skin: Callable
    posts: bool = False
    window: bool = False
    rail: float = 0.0
    trim: float = OAK
    corner: Callable | None = None
    flush: bool = False
    woodless: bool = False
    clear: tuple[float, float] = (B.CLEAR_HALF, B.CLEAR_TOP)
    soft: float = 0.0


class Build(B.Build):
    def __init__(self, name: str, kind: Kind) -> None:
        self.kind, self.made = kind, R.Part(name)
        foul = R.masonry_dirt(B.HIGH)
        self.made.dirt = lambda p: 0.0 if kind.soft else foul(p) * 0.35

    def layers(self):
        low, under = 0.0, B.HIGH if self.kind.woodless else B.HIGH - 0.005
        for high, tone, slot in self.kind.layers:
            yield low, min(high, under), tone, slot
            low = high

    def block(self, put, x0, x1, y0, y1, d0, d1, tone, slot, bevel=0.008) -> None:
        if x1 - x0 > 0.02 and y1 - y0 > 0.02:
            ends = list(zip(put(x0, y0, d0), put(x1, y1, d1), strict=True))
            self.made.box([min(e) for e in ends], [max(e) for e in ends], tone, slot, self.seed(), bevel)

    def post(self, put, x0, x1, y0, y1, out=0.055) -> None:
        tone = (1.0, 1.0, 1.0) if self.kind.trim == SILVER else tuple(c * self.made.rng.uniform(0.9, 1.05) for c in B.OAK)
        self.block(put, x0, x1, y0, y1, -0.03, out, tone, self.kind.trim, 0.012)

    def face(self, put, points, tone, slot, toward=(0.0, 0.0, 1.0)) -> None:
        spots = [np.asarray(put(*p), float) for p in points]
        out = np.asarray(put(*toward), float) - np.asarray(put(0, 0, 0.0), float)
        turned = np.cross(spots[1] - spots[0], spots[2] - spots[0]) @ out > 0
        self.made.quad(spots if turned else spots[::-1], tone, slot, 0.0)

    def dress(self, put, low, high, posts, hole=None) -> None:
        self.kind.skin(self, put, low, high, hole)
        if not self.kind.woodless:
            self.post(put, low, high, B.HEAD, B.HIGH)
        for bar in sorted({0.0, self.kind.rail}) if self.kind.posts else ():
            for x0, x1, y0, y1 in O.cut_round((low, high, bar, bar + 0.16), hole):
                self.post(put, x0, x1, y0, y1, 0.05)
        for x in posts if self.kind.posts else ():
            self.post(put, max(low, x - 0.1), min(high, x + 0.1), 0.16, B.HEAD, 0.046)


def bare(build, put, low, high, hole) -> None:
    pass


def boards(tone: Tone, slot=PAINT, missing=0.0, spread=0.06, board=BOARD) -> Callable:
    def skin(build, put, low, high, hole, foot=0.0, head=B.HEAD) -> None:
        rng, count = build.made.rng, max(1, round((high - low) / sum(board) * 2))
        cuts = [low + (high - low) * i / count + (rng.uniform(-0.03, 0.03) if 0 < i < count else 0.0) for i in range(count + 1)]
        gone = set(rng.sample(range(1, count - 1), round(count * missing))) if count > 3 else set()
        for i, (a, b) in enumerate(pairwise(cuts)):
            shade = rng.uniform(1.0 - spread, 1.0 + spread / 2)
            top = foot + (head - foot) * rng.choice((0.0, 0.28, 0.6)) if i in gone else head
            for x0, x1, y0, y1 in O.cut_round((a, b, foot, top), hole) if top > foot else ():
                build.block(put, x0 + 0.004, x1 - 0.004, y0, y1, -0.02, rng.uniform(0.02, 0.034), tuple(c * shade for c in tone), slot)
        if missing:
            for y in (0.5, 2.0, 3.4):
                for x0, x1, y0, y1 in O.cut_round((low, high, y, y + 0.14), hole):
                    build.block(put, x0, x1, y0, y1, -0.02, 0.012, BROWN, slot)
    return skin


def hedge(tone: Tone) -> Callable:
    plain = boards(tone)

    def skin(build, put, low, high, hole) -> None:
        plain(build, put, low, high, hole)
        clear = (hole[0] - 0.05, hole[1] + 0.05) if hole and hole[2] < 0.7 else None
        steps = np.linspace(low, high, max(2, round((high - low) / 0.25)) + 1)
        for a, b in pairwise(steps):
            if clear is None or b <= clear[0] or a >= clear[1]:
                top = 0.46 + 0.12 * math.sin(a * math.pi), 0.46 + 0.12 * math.sin(b * math.pi)
                build.face(put, [(a, 0.02, 0.04), (b, 0.02, 0.04), (b, top[1], 0.04), (a, top[0], 0.04)], LEAF, PAINT)
        for x in np.arange(math.ceil(low) + 0.0, high, 1.0):
            if low + 0.45 <= x <= high - 0.45 and (hole is None or x + 0.45 < hole[0] or x - 0.45 > hole[1]):
                build.face(put, [(x - 0.05, 0.5, 0.042), (x + 0.05, 0.5, 0.042), (x + 0.05, 1.1, 0.042), (x - 0.05, 1.1, 0.042)], LEAF, PAINT)
                for tier, ((wide, y0), (_, y1)) in enumerate(pairwise(LEAVES)):
                    peak = 0.42 * wide * 0.35
                    near = 0.044 + 0.003 * tier
                    build.face(put, [(x - 0.42 * wide, 1.0 + y0, near), (x + 0.42 * wide, 1.0 + y0, near), (x + peak, 1.0 + y1 + 0.06, near), (x - peak, 1.0 + y1 + 0.06, near)], LEAF, PAINT)
    return skin


def cloth(*tones: Tone, deep=0.028, fold=0.16, wide=1.0) -> Callable:
    def skin(build, put, low, high, hole) -> None:
        edges = sorted({low, high, *(x for x in (hole[:2] if hole else ()) if low < x < high)})
        for left, right in pairwise(edges):
            foot = hole[3] if hole and hole[0] <= (left + right) / 2 <= hole[1] else 0.03
            steps = np.linspace(left, right, max(2, round((right - left) / fold * 4)) + 1)
            depth = [0.006 + deep * 0.5 * (1 + math.sin(math.tau * x / fold)) for x in steps]
            for (a, b), (d, e) in zip(pairwise(steps), pairwise(depth), strict=True):
                tone = tones[math.floor((a + b) / 2 / wide) % len(tones)]
                lit = 0.72 + 0.28 * (d + e) / (2 * deep + 0.012)
                build.face(put, [(a, foot, d), (b, foot, e), (b, B.HEAD, e), (a, B.HEAD, d)], tuple(c * lit for c in tone), PAINT)
    return skin


def stalls(build, put, low, high, hole) -> None:
    natural = boards(BROWN, PLANK)
    if hole or high - low < 1.9:
        natural(build, put, low, high, hole)
        return
    count = round((high - low) / 2)
    for a, b in pairwise(np.linspace(low, high, count + 1)):
        natural(build, put, a + 0.09, b - 0.09, None, 0.0, HALF_DOOR)
        build.face(put, [(a, HALF_DOOR, 0.003), (b, HALF_DOOR, 0.003), (b, STALL, 0.003), (a, STALL, 0.003)], SHADOW, PLANK)
        build.post(put, a + 0.09, b - 0.09, HALF_DOOR, HALF_DOOR + 0.12, 0.045)
        for k in range(4):
            x = a + 0.12 + (b - a - 0.24) * k / 4
            build.block(put, x, x + (b - a - 0.24) / 4 - 0.03, STALL + 0.18, STALL + 0.18 + build.made.rng.uniform(0.4, 0.8), -0.02, 0.04, tuple(c * build.made.rng.uniform(0.85, 1.05) for c in HAY), PAINT, 0.03)
    build.post(put, low, high, STALL, STALL + 0.18)
    for x in np.linspace(low, high, count + 1):
        build.post(put, max(low, x - 0.09), min(high, x + 0.09), 0.0, STALL, 0.05)


def logs(build, put, low, high, hole) -> None:
    boards(BROWN, PLANK)(build, put, low, high, hole)
    for x in np.arange(low + 1.0, high, 2.0) if high - low > 1.9 else (0.0,):
        if hole is None or x + 0.12 < hole[0] or x - 0.12 > hole[1]:
            path = [(put(x, y, 0.0), r, [1.0] * 8) for y, r in ((0.0, 0.1), (2.0, 0.088), (B.HEAD, 0.08))]
            build.made.round(path, B.OAK, OAK, build.seed(), sides=8)


def pillars(build, put, low, high, hole) -> None:
    for x in np.arange(low + 1.0, high, 2.0) if high - low > 1.9 else (0.0,):
        if hole is None or x + 0.2 < hole[0] or x - 0.2 > hole[1]:
            path = [(put(x, y, 0.0), r, [1.0] * 12) for y, r in ((0.24, 0.092), (2.0, 0.088), (B.HEAD - 0.2, 0.078))]
            build.made.round(path, MAHOGANY, OAK, build.seed(), sides=12)
            build.block(put, x - 0.14, x + 0.14, 0.0, 0.26, -0.03, 0.09, MAHOGANY, OAK, 0.02)
            build.block(put, x - 0.13, x + 0.13, B.HEAD - 0.22, B.HEAD, -0.03, 0.085, MAHOGANY, OAK, 0.02)


def soot_foot(build, put, low, high, hole) -> None:
    for a, b in pairwise(R.seams(build.made.rng, low, high, 0, 0.9, 0.06)):
        for x0, x1, y0, y1 in O.cut_round((a, b, 0.0, 0.5), hole):
            build.block(put, x0 + 0.01, x1 - 0.01, y0, y1, -0.02, 0.05, (0.3, 0.29, 0.28), FOOT, 0.02)


def silver_bands(build, put, low, high, hole) -> None:
    for y0, y1 in ((0.0, 0.12), (B.HEAD - 0.12, B.HEAD)):
        for x0, x1, v0, v1 in O.cut_round((low, high, y0, y1), hole):
            build.block(put, x0, x1, v0, v1, -0.02, 0.02, (0.95, 0.96, 1.0), SILVER, 0.006)


def argent_corner(build, out) -> None:
    for x in (-1, 1):
        for z in (-1, 1):
            path = [((x * out, y, z * out), r, [1.0] * 10) for y, r in ((0.0, 0.085), (0.2, 0.07), (B.HEAD - 0.2, 0.07), (B.HEAD, 0.085))]
            build.made.round(path, (0.95, 0.96, 1.0), SILVER, build.seed(), sides=10)


def panelled(build, put, low, high, hole) -> None:
    count = max(1, round((high - low) / 0.8))
    bars = np.linspace(low, high, count + 1)
    rows = (0.0, 0.2, 1.0, 1.12, 2.3, 2.42, 3.62, B.HEAD)
    for a, b in ((rows[k], rows[k + 1]) for k in (0, 2, 4, 6)):
        for x0, x1, y0, y1 in O.cut_round((low, high, a, b), hole):
            build.block(put, x0, x1, y0, y1, -0.02, 0.05, GOLDEN_OAK, OAK, 0.012)
    for x in bars:
        for x0, x1, y0, y1 in O.cut_round((max(low, x - 0.07), min(high, x + 0.07), 0.2, 3.62), hole):
            build.block(put, x0, x1, y0, y1, -0.02, 0.044, GOLDEN_OAK, OAK, 0.012)
    for left, right in pairwise(bars):
        shade = build.made.rng.uniform(0.9, 1.04)
        for a, b in ((0.2, 1.0), (1.12, 2.3), (2.42, 3.62)):
            for inset, deep, tone in ((0.07, 0.008, 0.82), (0.16, 0.028, 0.96)):
                for x0, x1, y0, y1 in O.cut_round((left + inset, right - inset, a + inset - 0.07, b - inset + 0.07), hole):
                    build.block(put, x0, x1, y0, y1, -0.02, deep, tuple(c * shade * tone for c in GOLDEN_OAK), PLANK, 0.014)


def hollow(y: float) -> float:
    return 1.3 * (1.0 - math.sqrt(max(0.0, 1.0 - ((y - 1.9) / 2.25) ** 2)))


def lined(build, put, low, high, hole, shade: Callable, columns: float) -> None:
    steps = np.linspace(0.0, B.HIGH, 13)
    curve = hollow if hole is None and high - low > 1.9 else lambda _y: 0.0
    for a, b in pairwise(np.linspace(low, high, max(1, round((high - low) / columns)) + 1)):
        for y0, y1 in pairwise(steps):
            for x0, x1, v0, v1 in O.cut_round((a, b, y0, y1), hole):
                build.face(put, [(x0, v0, 0.004 + curve(v0)), (x1, v0, 0.004 + curve(v0)), (x1, v1, 0.004 + curve(v1)), (x0, v1, 0.004 + curve(v1))], shade((a + b) / 2, (y0 + y1) / 2), PAINT)
    for x, way in ((low, -1.0), (high, 1.0)):
        for y0, y1 in pairwise(steps):
            if curve(y0) + curve(y1) > 0.02:
                build.face(put, [(x, y0, 0.0), (x, y0, 0.004 + curve(y0)), (x, y1, 0.004 + curve(y1)), (x, y1, 0.0)], shade(x, y0), PAINT, (way, 0.0, 0.0))


def blotch(build, put, x, y, wide, high, off, tone, slot=PAINT) -> None:
    rng, count = build.made.rng, 12
    ring = [(x + wide * math.cos(math.tau * k / count) * rng.uniform(0.74, 1.0), max(0.01, y + high * math.sin(math.tau * k / count) * rng.uniform(0.74, 1.0))) for k in range(count)]
    for (a, b), (c, d) in zip(ring, ring[1:] + ring[:1], strict=True):
        build.face(put, [(x, y, off + build.bow(y)), (a, b, off + build.bow(b)), (c, d, off + build.bow(d))], tuple(v * rng.uniform(0.92, 1.06) for v in tone), slot)


def scattered(build, put, low, high, hole, count: int, sizes, tones, off: float, slot=PAINT, reach=(0.2, 3.9)) -> None:
    rng = build.made.rng
    build.bow = hollow if hole is None and slot == PAINT and high - low > 1.9 else lambda _y: 0.0
    for k in range(count):
        wide, tall = rng.uniform(*sizes), rng.uniform(*sizes) * 1.3
        if high - low < 2 * wide + 0.05:
            continue
        x, y = rng.uniform(low + wide, high - wide), rng.uniform(*reach)
        if hole and x + wide > hole[0] and x - wide < hole[1] and y - tall < hole[3]:
            continue
        blotch(build, put, x, min(y, B.HIGH - tall - 0.02), wide, tall, off + 0.002 * (k % 6), tones[rng.randrange(len(tones))], slot)


def tube(build, put, low, high, hole) -> None:
    rng = build.made.rng
    plates = [rng.uniform(0.82, 1.12) for _ in range(12)]
    lined(build, put, low, high, hole, lambda x, y: tuple(c * plates[int((x - low) / 1.0) % 4 + 4 * int(y / 1.4)] * rng.uniform(0.94, 1.05) for c in RUST[0]), 0.5)
    scattered(build, put, low, high, hole, 12 if high - low > 1.9 else 3, (0.1, 0.36), RUST[1:], 0.012)
    curve = hollow if hole is None and high - low > 1.9 else lambda _y: 0.0
    if high - low < 1.9:
        return
    for x in np.arange(low + 1.0, high, 2.0):
        for y0, y1 in pairwise(np.linspace(0.0, B.HIGH, 10)):
            for x0, x1, v0, v1 in O.cut_round((x - 0.09, x + 0.09, y0, y1), hole):
                near, far = [(x0, v0), (x1, v0), (x1, v1), (x0, v1)], 0.055
                build.face(put, [(u, v, far + curve(v)) for u, v in near], RUST[3], PAINT)
                for u, way in ((x0, -1.0), (x1, 1.0)):
                    build.face(put, [(u, v0, curve(v0)), (u, v0, far + curve(v0)), (u, v1, far + curve(v1)), (u, v1, curve(v1))], RUST[2], PAINT, (way, 0.0, 0.0))
        for y in np.arange(0.35, B.HIGH - 0.2, 0.55):
            if hole is None or x + 0.1 < hole[0] or x - 0.1 > hole[1] or y > hole[3] + 0.1:
                build.block(put, x - 0.028, x + 0.028, y - 0.028, y + 0.028, 0.04 + curve(y), 0.085 + curve(y), RUST[2], PAINT, 0.01)


def mouldy(build, put, low, high, hole) -> None:
    rng = build.made.rng
    lined(build, put, low, high, hole, lambda x, y: tuple(c * (0.9 + 0.08 * math.sin(2.1 * x + y)) * rng.uniform(0.95, 1.04) for c in MOULD[0]), 0.5)
    scattered(build, put, low, high, hole, 26 if high - low > 1.9 else 6, (0.16, 0.55), MOULD[1:], 0.012)


def old_bricks(build, put, low, high, hole) -> None:
    rng = build.made.rng
    for _ in range(round((high - low) * 5)):
        x, y = rng.uniform(low + 0.16, high - 0.16), 0.083 * round(rng.uniform(1.0, B.HIGH - 0.3) / 0.083)
        if hole is None or x + 0.16 < hole[0] or x - 0.16 > hole[1] or y > hole[3]:
            build.block(put, x - 0.13, x + 0.13, y, y + 0.075, -0.02, rng.uniform(0.02, 0.07), tuple(c * rng.uniform(0.7, 1.0) for c in OLD_BRICK), BRICK, 0.012)
    for x0, x1, y0, y1 in O.cut_round((low, high, 0.0, 0.16), hole):
        build.block(put, x0, x1, y0, y1, -0.02, 0.05, (0.42, 0.4, 0.37), FOOT, 0.02)


def mossy(build, put, low, high, hole) -> None:
    old_bricks(build, put, low, high, hole)
    scattered(build, put, low, high, hole, 22 if high - low > 1.9 else 5, (0.2, 0.6), MOSS, 0.074, FOOT)


def even(tone: Tone, slot=PAINT):
    return ((B.HIGH, tone, slot),)


def dimmed(tone: Tone) -> Tone:
    return tuple(c * 0.45 for c in tone)


def painted(tone: Tone, window=False, skin=boards) -> Kind:
    return Kind("town_paint", even(dimmed(tone)), skin(tone), window=window)


BLUE, PALE_YELLOW, PALE_BLUE = (0.16, 0.29, 0.46), (0.78, 0.7, 0.46), (0.46, 0.57, 0.62)
BRIGHT_YELLOW, BRIGHT_GREEN, OCHRE, DARK_OCHRE = (0.74, 0.56, 0.18), (0.24, 0.4, 0.18), (0.62, 0.4, 0.16), (0.42, 0.26, 0.11)
DAUBED = (0.33, 0.05, 0.04)
GOLDEN_OAK = (0.86, 0.7, 0.5)
SILVERY_HONEY = (0.94, 0.89, 0.79)
RUST = ((0.29, 0.155, 0.09), (0.36, 0.18, 0.085), (0.17, 0.1, 0.07), (0.22, 0.125, 0.08), (0.12, 0.085, 0.07))
MOULD = ((0.25, 0.27, 0.22), (0.3, 0.35, 0.25), (0.2, 0.26, 0.17), (0.36, 0.39, 0.32), (0.17, 0.2, 0.15))
OLD_BRICK = (0.62, 0.55, 0.5)
MOSS = ((0.22, 0.27, 0.12), (0.3, 0.29, 0.15), (0.17, 0.21, 0.1))
SMOOTH_ROCK, BLACK_ROCK = (0.92, 0.9, 0.86), (0.1, 0.095, 0.095)
NATURAL = even(SHADOW, PLANK)
KINDS = {
    "blue-plaster": Kind("town_paint", even(BLUE), bare, posts=True),
    "yellow-plaster": Kind("town_paint", even(PALE_YELLOW), bare, posts=True),
    "green-plaster": Kind("town_paint", ((MAN, GREEN, PAINT), (B.HIGH, WHITE, PAINT)), bare, posts=True, rail=MAN - 0.08),
    "red-plaster": Kind("town_paint", even(DAUBED), bare, flush=True),
    "blue-board": painted(PALE_BLUE, window=True),
    "yellow-board": painted(BRIGHT_YELLOW, window=True),
    "green-board": painted(BRIGHT_GREEN),
    "hedge-board": painted(OCHRE, window=True, skin=hedge),
    "ochre-board": painted(DARK_OCHRE),
    "pale-wood": Kind("town_pale_wood", even(dimmed(SILVERY_HONEY)), boards(SILVERY_HONEY, spread=0.1, board=SLIM_BOARD), window=True),
    "grimy-board": Kind("town_paint", NATURAL, boards((0.42, 0.37, 0.33), PLANK, spread=0.18), window=True),
    "gapped-board": Kind("town_paint", NATURAL, boards(BROWN, PLANK, missing=0.24, spread=0.14)),
    "stall": Kind("town_paint", NATURAL, stalls),
    "log-post": Kind("town_paint", NATURAL, logs),
    "wool": Kind("town_paint", even(dimmed(WOOL)), cloth(WOOL, tuple(c * 0.95 for c in WOOL), deep=0.03, fold=0.8)),
    "drape": Kind("town_paint", even(dimmed(RED)), cloth(RED, GOLD, deep=0.045)),
    "mahogany": Kind("town_paint", even(BURGUNDY), pillars),
    "sooty-brick": Kind("bree_brick", tuple((high, (tone, tone * 0.95, tone * 0.93), BRICK) for high, tone in SOOT), soot_foot),
    "silver-stone": Kind("fornost_silver", even((0.96, 0.96, 0.95), STONE), silver_bands, trim=SILVER, corner=argent_corner),
    "oak-panel": Kind("town_paint", even((0.3, 0.2, 0.12)), panelled),
    "rust-tube": Kind("town_paint", even(RUST[2]), tube, flush=True, woodless=True, clear=STONE_DOOR),
    "mould": Kind("town_paint", even(MOULD[0]), mouldy, flush=True, woodless=True, clear=STONE_DOOR),
    "old-brick": Kind("bree_brick", even(OLD_BRICK, BRICK), old_bricks, flush=True, woodless=True, clear=STONE_DOOR),
    "mossy-brick": Kind("bree_brick", even(OLD_BRICK, BRICK), mossy, flush=True, woodless=True, clear=STONE_DOOR),
    "smooth-rock": Kind("town_rock", even(SMOOTH_ROCK), bare, flush=True, woodless=True, clear=STONE_DOOR, soft=0.07),
    "black-rock": Kind("town_rock", even(BLACK_ROCK), bare, flush=True, woodless=True, clear=STONE_DOOR, soft=0.07),
}


def wall(name: str, kind: Kind, half: float = B.HALF) -> Build:
    build = Build(name, kind)
    build.core((-half, 0.0, -B.CORE), (half, B.HIGH, 0.0))
    build.dress(R.front(B.CORE, -1), -half, half, (-half, 0.0, half) if half == B.HALF else (-half, half))
    return build


def half_wall(name: str, kind: Kind) -> Build:
    return wall(name, kind, B.HALF / 2)


def window(name: str, kind: Kind) -> Build:
    build = Build(name, kind)
    x0, x1, y0, y1 = B.WINDOW
    for low, high in (((-B.HALF, 0.0), (x0, B.HIGH)), ((x1, 0.0), (B.HALF, B.HIGH)), ((x0, 0.0), (x1, y0)), ((x0, y1), (x1, B.HIGH))):
        build.core((*low, -B.CORE), (*high, 0.0), skip=("west", "east") if low[0] == x0 else ("under",))
    build.dress(R.front(B.CORE, -1), -B.HALF, B.HALF, (-B.HALF, B.HALF), (x0 - HOLE, x1 + HOLE, y0 - HOLE, y1 + HOLE))
    build.window_frame()
    return build


def corner(name: str, kind: Kind) -> Build:
    build = Build(name, kind)
    out = B.PIER - 0.02
    if kind.corner:
        build.slab((-out, 0.0, -out), (out, B.HIGH - 0.005, out), tone=(1.0, 1.0, 1.0), slot=MARBLE)
        kind.corner(build, out)
    elif kind.soft:
        (_, tone, slot), = kind.layers
        build.made.box((-out, -kind.soft, -out), (out, B.HIGH, out), tone, slot, build.seed(), kind.soft, skip=("under",))
        return build
    elif kind.woodless:
        build.core((-out, 0.0, -out), (out, B.HIGH, out))
        for way in (-1, 1):
            for put in (R.front(out, way), R.flank(out, way)):
                kind.skin(build, put, -out + 0.02, out - 0.02, None)
        return build
    else:
        build.core((-out, 0.0, -out), (out, B.HIGH, out))
        for way in (-1, 1):
            for put in (R.front(out, way), R.flank(out, way)):
                kind.skin(build, put, -out + 0.1, out - 0.1, None)
        for x in (-1, 1):
            for z in (-1, 1):
                a, b = sorted((x * (out - 0.12), x * (out + 0.06)))
                c, d = sorted((z * (out - 0.12), z * (out + 0.06)))
                build.oak((a, 0.0, c), (b, B.HEAD, d))
    edge = B.PIER + 0.05
    build.made.box((-edge, B.HEAD, -edge), (edge, B.HIGH + 0.012, edge), (1.0, 1.0, 1.0) if kind.trim == SILVER else B.OAK, kind.trim, build.seed(), 0.012)
    return build


def gate(name: str, kind: Kind) -> Build:
    build = Build(name, kind)
    side, top = kind.clear
    deep, jamb, half = B.GATE_DEEP - 0.055, side + B.POST, B.GATE_HALF
    for low, high in (((-half, 0.0), (-side - 0.05, B.HIGH)), ((side + 0.05, 0.0), (half, B.HIGH)), ((-side - 0.05, top + 0.05), (side + 0.05, B.HIGH))):
        build.core((*low, -deep), (*high, deep), skip=("under",) if low[1] == 0.0 else ("west", "east"))
    for way in (-1, 1):
        build.dress(R.front(deep, way), -half, half, (-half, half), (-jamb, jamb, 0.0, top + B.LINTEL))
    tone = (1.0, 1.0, 1.0) if kind.trim == SILVER else B.OAK
    slot = MARBLE if kind.trim == SILVER else OAK
    proud = B.GATE_DEEP
    if kind.flush:
        (_, tone, slot), proud = kind.layers[-1], deep + 0.004
    bevel, rise, sunk, wet, open_ = (kind.soft, kind.soft * 2.0, 0.002, 0.0, ("under",)) if kind.soft else (0.012, 0.004, 0.0, 0.1, ())
    for a, b in ((-jamb, -side), (side, jamb)):
        build.made.box((a, -bevel if kind.soft else 0.0, sunk - proud), (b, top + rise, proud - sunk), tone, slot, build.seed(), bevel, wet, open_)
    build.made.box((-jamb - 0.1, top, -proud), (jamb + 0.1, top + B.LINTEL, proud), tone, slot, build.seed(), bevel)
    return build


def slab_leaf(name: str, kind: Kind) -> Build:
    build = Build(name, kind)
    (_, tone, slot), = kind.layers
    half, high, deep, bevel = kind.clear[0] / 2 - 0.01, kind.clear[1] - 0.05, 0.06, 0.03
    build.made.box((-half, -bevel, -deep), (half, high, deep), tone, slot, build.seed(), bevel, skip=("under",))
    return build


PARTS = {"wall": wall, "wall-half": half_wall, "wall-window": window, "corner": corner, "gate": gate, "leaf": slab_leaf}


DRESSED = ("wall", "wall-half", "gate", "corner", "pillar-foot", "pillar-shaft", "pillar-head")
DRESSED_FINISH = "black_stone"
DRESSED_STONE = np.array((0.055, 0.055, 0.057)) / 0.84
BLACK_MORTAR, WHITE_MORTAR = (0.024, 0.024, 0.025), (0.95, 0.94, 0.9)
MORTARED = ("wall", "wall-half", "gate")


def dressed(part: str, white_mortar: bool = False) -> bytes:
    rows, order = O.PARTS[part](part).arrays()
    mortar = np.isclose(rows[:, 6:9], R.MORTAR, atol=1e-4).all(1)
    behind_joints = mortar & (np.abs(rows[:, 5]) > 0.9) & (np.abs(rows[:, 2]) > 0.05)
    rows[:, 6:9] = rows[:, 6:9].mean(1, keepdims=True) * DRESSED_STONE
    rows[behind_joints, 6:9] = WHITE_MORTAR if white_mortar else BLACK_MORTAR
    rows[:, 9] = 1.0
    return R.glb(dressed_name(part, white_mortar), DRESSED_FINISH, rows, order)


def dressed_name(part: str, white_mortar: bool = False) -> str:
    return "black-stone-%s%s" % ("white-" if white_mortar else "", part)


def dressed_files() -> dict:
    return {dressed_name(part, white): (part, white) for white in (False, True) for part in (MORTARED if white else DRESSED)}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the painted, hung and working walls of single houses and the pale wood walls of the elven village (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, kind in KINDS.items():
        for part, make in PARTS.items():
            if (part == "wall-window" and not kind.window) or (part == "leaf" and not kind.soft):
                continue
            full = "%s-%s" % (name, part)
            rows, order = make(full, kind).rows()
            with open(os.path.join(args.out, full + ".glb"), "wb") as handle:
                handle.write(R.glb(full, kind.finish, rows, order))
            print("town_finish_parts: %s %d triangles %s %s" % (full, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))

    for name, (part, white) in dressed_files().items():
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(dressed(part, white))


if __name__ == "__main__":
    main()
