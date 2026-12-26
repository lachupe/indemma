from __future__ import annotations

import math
import random
from itertools import pairwise

import numpy as np

from tools.house_lab.small_greenery import BARK_SHADES, blob, limb, smooth_mesh

TALL = 48.0
BOLE = ((0.0, 4.7), (1.5, 3.4), (4.5, 2.95), (12.0, 2.65), (22.0, 2.4), (32.0, 1.7), (40.0, 0.8))
ROOTS, ROOT_OUT = 5, 0.26
CROWN_FROM, CROWN_OVER_UPPER = 20.5, 27.5
CROWN = ((27.0, 9.6, 6.3, 4.3, 6), (34.0, 6.6, 6.0, 4.4, 5), (40.6, 3.3, 5.0, 4.0, 3), (43.4, 0.0, 4.2, 4.6, 1))
GROVE_CROWN = ((27.5, 8.4, 7.4, 5.2, 4), (36.0, 4.8, 6.6, 5.0, 3), (43.0, 0.0, 5.4, 5.0, 1))
SHELL_SIDES = ((12, 6), (8, 4))
FAR_LOW, FAR_HIGH = 25.0, 41.0
DECK_HALF, DECK_CUT, DECK_THICK = 7.9, 3.0, 0.55
ARMS = ((10.6, 4.2, -5.2), (4.2, 10.6, -5.8))
RAIL_TALL = {"low": 1.35, "chain": 1.25, "screen": 2.6}
LANDING = 6.4
LEAF_SHADES = (0.70, 0.86, 1.0, 1.08)
SILVER = np.array([0.74, 0.76, 0.73])
LIMB = np.array([0.66, 0.67, 0.63])
DECK = np.array([0.80, 0.76, 0.66])
DECK_UNDER = np.array([0.50, 0.46, 0.38])
FASCIA = np.array([0.88, 0.86, 0.80])
IRON = np.array([0.24, 0.25, 0.27])
CHAIN = np.array([0.72, 0.75, 0.78])
LAMP = np.array([0.92, 0.80, 0.44])


class Held:
    def __init__(self) -> None:
        self.triangles: list[tuple] = []

    def add_tri(self, *row) -> None:
        self.triangles.append(row)


class Tree:
    def __init__(self, name: str, spot: np.ndarray, floor: float, foot: float, wide: float, upright: float, leaf: np.ndarray, great: bool, low: float) -> None:
        self.name, self.spot, self.floor, self.foot = name, np.asarray(spot, float), floor, foot
        self.wide, self.upright, self.leaf, self.great, self.low = wide, upright, leaf, great, low
        self.lobes = self.crown_lobes()
        self.leaves = self.crown_leaves()

    def at(self, x: float, y: float, z: float) -> np.ndarray:
        return np.array([self.spot[0] + x * self.wide, self.floor + y * self.upright, self.spot[1] + z * self.wide])

    @property
    def top(self) -> float:
        return self.floor + TALL * self.upright

    def raised(self, y: float) -> float:
        return self.low + (y - CROWN_FROM) * (TALL - self.low) / (TALL - CROWN_FROM)

    def crown_lobes(self) -> list[tuple]:
        rng = random.Random("small-mallorn|" + self.name)
        out = []
        for y, ring, reach, half, count in CROWN if self.great else GROVE_CROWN:
            first = rng.uniform(0.0, math.tau)
            squeeze = (TALL - self.low) / (TALL - CROWN_FROM)
            for k in range(count):
                turn = first + math.tau * (k + rng.uniform(-0.22, 0.22)) / count
                far, size = ring * rng.uniform(0.84, 1.12), reach * rng.uniform(0.84, 1.10)
                middle = self.raised(y + (rng.uniform(-1.3, 1.3) if ring else 0.0))
                out.append((np.array([far * math.cos(turn), middle, far * math.sin(turn)]), np.array([size, half * squeeze * rng.uniform(0.9, 1.08), size]), rng.uniform(0.94, 1.05)))
        return out

    def crown_leaves(self) -> list[tuple]:
        rng = random.Random("small-mallorn-leaves|" + self.name)
        sides, rows, rough = (8, 5, 0.12) if self.great else (6, 4, 0.12)
        held = Held()
        for middle, reach, shade in self.lobes:
            blob(held, middle, reach, self.leaf * shade, rng, sides, rows, rough, LEAF_SHADES)
        kept = []
        for row in held.triangles:
            corners = np.array(row[:3])
            if not any(np.all((((corners - middle) / (reach * 0.78)) ** 2).sum(axis=1) < 1.0) for middle, reach, _ in self.lobes):
                kept.append(row)
        points = np.array([row[:3] for row in kept])
        low, high = points[:, :, 1].min(), points[:, :, 1].max()
        fit = (TALL - self.low) / (high - low)
        out = []
        for row in kept:
            corners = [np.array([p[0], self.low + (p[1] - low) * fit, p[2]]) for p in row[:3]]
            out.append((corners, row[3:6], row[6:9]))
        return out

    def envelope(self, sides: int, highs: list[float], band: float, first: float = 0.0) -> np.ndarray:
        points = np.array([p for corners, _, _ in self.leaves for p in (*corners, sum(corners) / 3)])
        turns, far = np.arctan2(points[:, 2], points[:, 0]), np.hypot(points[:, 0], points[:, 2])
        out = np.zeros((len(highs), sides))
        for j, high in enumerate(highs):
            level = np.abs(points[:, 1] - high) < band
            for k in range(sides):
                off = np.abs((turns - first - math.tau * k / sides + math.pi) % math.tau - math.pi)
                held = far[level & (off < math.pi / sides)] if level.any() else np.array([])
                out[j, k] = held.max() if len(held) else 0.0
            empty = out[j] == 0.0
            out[j, empty] = out[j, ~empty].min() if (~empty).any() else 1.0
        return out


def bole(builder, tree: Tree, sides: int, bands: tuple) -> None:
    rng = random.Random("small-mallorn-bole|" + tree.name)
    first = rng.uniform(0.0, math.tau)
    points, tones = [], []
    for y, radius in bands:
        flare = ROOT_OUT * max(0.0, 1.0 - y / 4.0) if sides > 8 else 0.0
        for k in range(sides):
            turn = first + math.tau * k / sides
            far = radius * (1.0 + flare * math.cos(ROOTS * turn))
            spot = tree.at(far * math.cos(turn), y, far * math.sin(turn))
            if y == 0.0:
                spot[1] = tree.foot
            points.append(spot)
            tones.append(SILVER * (BARK_SHADES[rng.randrange(3)] * 0.5 + 0.5 if sides > 4 else 1.0) * (0.86 if y == 0.0 else 1.0))
    triangles = []
    for i in range(len(bands) - 1):
        for k in range(sides):
            a, b, c, d = (j * sides + n % sides for j, n in ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)))
            triangles += [(a, c, b), (a, d, c)]
    smooth_mesh(builder, np.array(points), triangles, np.array(tones))


def crown(builder, tree: Tree) -> None:
    lift = np.array([1.0 / tree.wide, 1.0 / tree.upright, 1.0 / tree.wide])
    for corners, tones, normals in tree.leaves:
        turned = [n * lift / np.linalg.norm(n * lift) for n in normals]
        builder.add_tri(*(tree.at(*p) for p in corners), *tones, *turned)


def crown_shell(builder, tree: Tree) -> None:
    sides, rows = SHELL_SIDES[0 if tree.great else 1]
    step = (TALL - tree.low) / rows
    highs = [tree.low + step * (j + 0.5) for j in range(rows)]
    reach = tree.envelope(sides, highs, step * 0.75) * 0.95
    points, tones = [tree.at(0.0, tree.low, 0.0)], [tree.leaf * LEAF_SHADES[0]]
    for j, high in enumerate(highs):
        for k in range(sides):
            turn = math.tau * k / sides
            points.append(tree.at(reach[j, k] * math.cos(turn), high, reach[j, k] * math.sin(turn)))
            tones.append(tree.leaf * float(np.interp((j + 0.5) / rows, (0.0, 0.4, 0.75, 1.0), LEAF_SHADES)) * (0.99 if (j + k) % 2 else 1.08))
    points.append(tree.at(0.0, TALL, 0.0))
    tones.append(tree.leaf * LEAF_SHADES[-1])
    at = lambda j, k: 1 + j * sides + k % sides
    triangles = []
    for k in range(sides):
        triangles += [(0, at(0, k), at(0, k + 1)), (len(points) - 1, at(rows - 1, k + 1), at(rows - 1, k))]
        for j in range(rows - 1):
            triangles += [(at(j, k), at(j + 1, k), at(j, k + 1)), (at(j, k + 1), at(j + 1, k), at(j + 1, k + 1))]
    smooth_mesh(builder, np.array(points), triangles, np.array(tones))


def far_crown(builder, tree: Tree) -> None:
    if not tree.great:
        reach = tree.envelope(3, [27.0], 8.0)[0] * 1.12
        rim = [tree.at(far * math.cos(math.tau * k / 3), CROWN_FROM - 4.0, far * math.sin(math.tau * k / 3)) for k, far in enumerate(reach)]
        for a, b in zip(rim, rim[1:] + rim[:1], strict=True):
            builder.add_tri(b, a, tree.at(0.0, TALL, 0.0), tree.leaf * 0.86, tree.leaf * 0.86, tree.leaf * 1.05)
        return
    lows = tree.envelope(4, [tree.raised(27.0), tree.raised(41.0)], 5.0, math.pi / 4)
    rings = []
    for reach, high in zip(lows, (tree.low + 1.5, TALL), strict=True):
        turns = [math.pi / 4 + math.tau * k / 4 for k in range(4)]
        rings.append([tree.at(far * math.cos(t), high, far * math.sin(t)) for far, t in zip(reach * (0.95 if high < TALL else 0.64), turns, strict=True)])
    low, high = rings
    dark, light = tree.leaf * 0.86, tree.leaf * 1.02
    for k in range(4):
        n = (k + 1) % 4
        builder.add_tri(low[n], low[k], high[k], dark, dark, light)
        builder.add_tri(low[n], high[k], high[n], dark, light, light)
    builder.add_fan(high[::-1], light)
    builder.add_fan(low, tree.leaf * 0.72)


def limbs(builder, tree: Tree) -> None:
    rng = random.Random("small-mallorn-limbs|" + tree.name)
    for middle, _reach, _shade in tree.lobes[:CROWN[0][4]]:
        start = np.array([0.0, tree.low - 5.0, 0.0])
        tip = middle * (0.8, 1.0, 0.8)
        bend = (start + tip) / 2 - (0.0, 0.8, 0.0)
        limb(builder, [tree.at(*start), tree.at(*bend), tree.at(*tip)], [1.0 * tree.wide, 0.75 * tree.wide, 0.4 * tree.wide], 4, LIMB, rng)


def octagon(half: float, cut: float) -> list[tuple[float, float]]:
    a, b = half, half - cut
    return [(b, -a), (a, -b), (a, b), (b, a), (-b, a), (-a, b), (-a, -b), (-b, -a)]


def slab(builder, ring: list[np.ndarray], thick: float, level: int) -> None:
    low = [p - (0.0, thick, 0.0) for p in ring]
    builder.add_fan(ring[::-1], DECK)
    if level == 0:
        builder.add_fan(low, DECK_UNDER)
    for k in range(len(ring)):
        n = (k + 1) % len(ring)
        builder.add_fan([low[n], low[k], ring[k], ring[n]], FASCIA)


def railing(builder, ring: list[np.ndarray], closed: list[bool], kind: str, tall: float, thin: float) -> None:
    rng = random.Random("small-mallorn-rail")
    post, line = (IRON, CHAIN) if kind == "chain" else (FASCIA, FASCIA)
    centre = sum(ring) / len(ring)
    inner = [p + (centre - p) * 0.05 for p in ring]
    standing = set()
    for k, shut in enumerate(closed):
        if not shut:
            continue
        a, b = inner[k], inner[(k + 1) % len(ring)]
        marks = [a, (a + b) / 2, b]
        for p, q in pairwise(marks):
            sag = np.array([0.0, tall * (0.22 if kind == "chain" else 0.0), 0.0])
            path = [p + (0.0, tall, 0.0), (p + q) / 2 + (0.0, tall, 0.0) - sag, q + (0.0, tall, 0.0)] if kind == "chain" else [p + (0.0, tall, 0.0), q + (0.0, tall, 0.0)]
            limb(builder, path, [thin * 0.7] * len(path), 3, line, rng)
        for spot in marks:
            key = tuple(np.round(spot, 5))
            if key not in standing:
                standing.add(key)
                limb(builder, [spot - (0.0, 0.004, 0.0), spot + (0.0, tall + thin, 0.0)], [thin, thin * 0.8], 3, post, rng)


def flet(builder, tree: Tree, plan, row: dict, high: float, joined: list, level: int) -> list[np.ndarray]:
    scale, corner, rail = plan.scale, row["corner"], row["rail"]
    top = tree.floor + high * tree.upright
    (x0, z0), (x1, z1) = row["at"], row["trunk"]
    ring = [np.array([p[0], top, p[1]]) for p in (plan.place(x0 + x, z0 + z) for x, z in octagon(DECK_HALF, DECK_CUT))]
    slab(builder, ring, DECK_THICK * tree.upright, level)
    if level == 0:
        rng = random.Random("small-mallorn-arms|" + tree.name)
        under = high - DECK_THICK
        for x, z, low in ARMS:
            tip = np.array([-corner[0] * x, under - 0.05, -corner[1] * z])
            start = np.array([tip[0] * 0.12, high + low - 1.5, tip[2] * 0.12])
            bend = np.array([tip[0] * 0.55, high + low * 0.42, tip[2] * 0.55])
            path = [np.array([spot[0], tree.floor + p[1] * tree.upright, spot[1]]) for p, spot in ((p, plan.place(x1 + p[0], z1 + p[2])) for p in (start, bend, tip))]
            limb(builder, path, [0.95 * tree.wide, 0.6 * tree.wide, 0.3 * tree.wide], 4, LIMB, rng)
        if rail:
            open_sides = {1: (1, 0), 3: (0, 1), 5: (-1, 0), 7: (0, -1)}
            closed = [k not in open_sides or open_sides[k] not in joined for k in range(8)]
            railing(builder, ring, closed, rail, RAIL_TALL[rail] * tree.upright, 0.17 * scale)
    return ring


def landing(builder, tree: Tree, high: float, level: int) -> list[np.ndarray]:
    ring = [tree.at(x, high, z) for x, z in octagon(LANDING, LANDING * (1.0 - math.tan(math.pi / 8)))]
    slab(builder, ring, DECK_THICK * tree.upright, level)
    if level == 0:
        railing(builder, ring, [k != 0 for k in range(8)], "low", RAIL_TALL["low"] * tree.upright, 0.17 * tree.wide)
    return ring


def stair(builder, tree: Tree, turn: float, steps: int, rise: float, each: float, inner: float, outer: float, treads: int) -> None:
    group = steps / treads
    high = steps * rise
    rng = random.Random("small-mallorn-stair")
    rail = []
    for i in range(treads):
        a, b = turn - each * group * (i + 1.0), turn - each * group * i
        top = high * (i + 1) / treads - DECK_THICK * 0.3
        low = max(0.0, top - high / treads * 1.6)
        spots = [(inner, a), (outer, a), (outer, b), (inner, b)]
        up = [tree.at(r * math.cos(t), top, r * math.sin(t)) for r, t in spots]
        down = [tree.at(r * math.cos(t), low, r * math.sin(t)) for r, t in spots]
        builder.add_fan(up[::-1], DECK)
        builder.add_fan(down, DECK_UNDER)
        builder.add_fan([down[2], down[1], up[1], up[2]], FASCIA)
        builder.add_fan([down[1], down[0], up[0], up[1]], FASCIA * 0.92)
        builder.add_fan([down[3], down[2], up[2], up[3]], FASCIA * 0.92)
        rail.append(tree.at(outer * 0.97 * math.cos((a + b) / 2), top + RAIL_TALL["low"], outer * 0.97 * math.sin((a + b) / 2)))
    if treads > 20:
        for i in range(0, treads, 3):
            foot = rail[i] - (0.0, (RAIL_TALL["low"] + 0.1) * tree.upright, 0.0)
            limb(builder, [foot, rail[i]], [0.16 * tree.wide] * 2, 3, FASCIA, rng)
        limb(builder, rail[::2] + rail[-1:] if len(rail) % 2 == 0 else rail[::2], [0.14 * tree.wide] * (len(rail) // 2 + 1), 3, FASCIA, rng)


def lamp(builder, foot: np.ndarray, tall: float, size: float, post: bool) -> None:
    heart = foot + (0.0, tall, 0.0)
    if post:
        limb(builder, [foot - (0.0, 0.03, 0.0), heart], [size * 0.34, size * 0.22], 3, CHAIN, random.Random("small-lamp"))
    rim = [heart + size * np.array([math.cos(t), 0.0, math.sin(t)]) for t in (0.3 + math.tau * k / 4 for k in range(4))]
    for k in range(4):
        builder.add_tri(rim[(k + 1) % 4], rim[k], heart + (0.0, size * 1.7, 0.0), LAMP)
        builder.add_tri(rim[k], rim[(k + 1) % 4], heart - (0.0, size * 1.4, 0.0), LAMP)


def hall(builder, middle: np.ndarray, scale: float, upright: float, across: float, high: float, gold: np.ndarray) -> None:
    sides = 10
    ring = lambda reach, y: [middle + (reach * scale * math.cos(math.tau * k / sides), y * upright, reach * scale * math.sin(math.tau * k / sides)) for k in range(sides)]
    rows = [(across, 0.0, FASCIA), (across, high, FASCIA), (across + 0.75, high + 0.1, gold), ((across + 0.75) * 0.86, high + 1.4, gold), ((across + 0.75) * 0.6, high + 2.8, gold * 1.05), ((across + 0.75) * 0.2, high + 4.2, gold * 1.1)]
    for (r0, y0, _), (r1, y1, tone) in pairwise(rows):
        low, up = ring(r0, y0), ring(r1, y1)
        for k in range(sides):
            n = (k + 1) % sides
            builder.add_fan([low[n], low[k], up[k], up[n]], tone * (0.96 if k % 2 else 1.0))
    peak, rim = middle + (0.0, (high + 5.9) * upright, 0.0), ring((across + 0.75) * 0.2, high + 4.2)
    for k in range(sides):
        builder.add_tri(rim[(k + 1) % sides], rim[k], peak, SILVER)
