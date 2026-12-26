from __future__ import annotations

import math
import random
from itertools import pairwise

import numpy as np

from tools.house_lab.small_greenery import BARK_SHADES, limb, smooth_mesh

TALL = 48.0
BOLE = ((0.0, 4.7), (1.5, 3.4), (4.5, 2.95), (12.0, 2.65), (22.0, 2.4), (32.0, 1.7), (40.0, 0.8))
ROOTS, ROOT_OUT = 5, 0.26
CROWN_FROM, CROWN_OVER_UPPER = 20.5, 27.5
TIERS = ((25.0, 10.4, 7.8, 1.2, 4), (32.0, 13.0, 7.8, 1.25, 4), (38.8, 10.8, 7.2, 1.25, 3), (44.8, 4.2, 7.4, 1.4, 2))
GROVE_TIERS = ((26.5, 8.0, 8.2, 1.5, 3), (35.5, 7.4, 7.8, 1.5, 2), (44.0, 1.6, 8.0, 1.8, 1))
RIM, GROVE_RIM = 14, 10
FAR_TIERS = ((0.12, 0.60, 0.94), (0.56, 1.0, 0.94))
DECK_HALF, DECK_CUT, DECK_THICK = 7.9, 3.0, 0.55
ARMS = ((10.6, 4.2, -5.2), (4.2, 10.6, -5.8))
RAIL_TALL = {"low": 1.35, "chain": 1.25, "screen": 2.6}
LANDING = 6.4
LEAF_TOP, LEAF_MID, LEAF_RIM, LEAF_UNDER = 1.10, 1.0, 0.88, 0.58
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
        self.pads = self.crown_pads()
        self.leaves = self.crown_leaves()

    def at(self, x: float, y: float, z: float) -> np.ndarray:
        return np.array([self.spot[0] + x * self.wide, self.floor + y * self.upright, self.spot[1] + z * self.wide])

    @property
    def top(self) -> float:
        return self.floor + TALL * self.upright

    def raised(self, y: float) -> float:
        return self.low + (y - CROWN_FROM) * (TALL - self.low) / (TALL - CROWN_FROM)

    def crown_pads(self) -> list[dict]:
        rng = random.Random("small-mallorn|" + self.name)
        lean = rng.uniform(0.0, math.tau)
        out = []
        for tier, (y, ring, reach, thick, count) in enumerate(TIERS if self.great else GROVE_TIERS):
            first = rng.uniform(0.0, math.tau)
            for k in range(count):
                turn = first + math.tau * (k + rng.uniform(-0.24, 0.24)) / count
                far = ring * rng.uniform(0.80, 1.16) * (1.0 + 0.10 * math.cos(turn - lean))
                size = reach * rng.uniform(0.78, 1.20)
                middle = np.array([far * math.cos(turn), self.raised(y + rng.uniform(-1.5, 1.5)), far * math.sin(turn)])
                out.append({"tier": tier, "at": middle, "turn": turn, "tilt": (rng.uniform(-0.20, 0.06), rng.uniform(-0.12, 0.12)), "reach": size, "thick": thick * rng.uniform(0.85, 1.15), "shade": rng.uniform(0.92, 1.05) * (0.90 + 0.05 * tier), "rim": pad_rim(rng, RIM if self.great else GROVE_RIM)})
        return out

    def crown_leaves(self) -> list[tuple]:
        rng = random.Random("small-mallorn-leaves|" + self.name)
        held = Held()
        for pad in self.pads:
            leaf_pad(held, pad, self.leaf, rng)
            leaf_tufts(held, pad, self.leaf, rng, 3 + pad["tier"] % 2 if self.great else 3)
        high = max(p[1] for row in held.triangles for p in row[:3])
        self.lift = (TALL - self.low) / (high - self.low)
        return [([self.fitted(p) for p in row[:3]], row[3:6], row[6:9]) for row in held.triangles]

    def fitted(self, point: np.ndarray) -> np.ndarray:
        return np.array([point[0], self.low + (point[1] - self.low) * self.lift, point[2]])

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


def pad_point(pad: dict, turn: float, far: float, rise: float) -> np.ndarray:
    ahead = np.array([math.cos(pad["turn"]), 0.0, math.sin(pad["turn"])])
    aside = np.array([-ahead[2], 0.0, ahead[0]])
    return pad["at"] + (ahead * math.cos(turn) * 1.14 + aside * math.sin(turn)) * far * pad["reach"] + (0.0, rise * pad["thick"] + far * pad["reach"] * (pad["tilt"][0] * math.cos(turn) + pad["tilt"][1] * math.sin(turn)), 0.0)


def pad_rim(rng: random.Random, count: int) -> list[tuple]:
    lobes = [(k, rng.uniform(0.0, math.tau), size) for k, size in ((2, 0.07), (3, 0.09), (5, 0.07))]
    rim = []
    for k in range(count):
        turn = math.tau * (k + rng.uniform(-0.3, 0.3)) / count
        far = 0.93 + sum(size * math.sin(n * turn + start) for n, start, size in lobes) + (rng.uniform(0.06, 0.20) if k % 2 else rng.uniform(-0.18, -0.02))
        rim.append((turn, far, rng.uniform(-1.0, -0.3) if k % 2 else rng.uniform(-0.45, 0.25)))
    return rim


def leaf_pad(builder, pad: dict, leaf: np.ndarray, rng: random.Random) -> None:
    tone, rim = leaf * pad["shade"], pad["rim"]
    count, half = len(rim), len(rim) // 2
    edge = [pad_point(pad, *row) for row in rim]
    inner = [pad_point(pad, rim[2 * k][0] + 0.12, rng.uniform(0.46, 0.66), rng.uniform(0.45, 1.25)) for k in range(half)]
    points = [*edge, *inner, pad_point(pad, 0.0, rng.uniform(-0.2, 0.2), rng.uniform(1.0, 1.5))]
    tones = [tone * LEAF_RIM * rng.uniform(0.90, 1.08) for _ in edge] + [tone * LEAF_MID * rng.uniform(0.93, 1.08) for _ in inner] + [tone * LEAF_TOP]
    top = len(points) - 1
    triangles = []
    for k in range(half):
        a, b, c, here, there = 2 * k, 2 * k + 1, (2 * k + 2) % count, count + k, count + (k + 1) % half
        triangles += [(here, b, a), (here, c, b), (there, c, here), (top, there, here)]
    smooth_mesh(builder, np.array(points), triangles, np.array(tones))
    smooth_mesh(builder, np.array([*edge, pad_point(pad, 0.0, 0.0, -0.1)]), [(count, k, (k + 1) % count) for k in range(count)], np.array([tone * LEAF_UNDER * 1.15] * count + [tone * LEAF_UNDER * 0.85]))


def plain_pad(builder, tree, pad: dict, count: int) -> None:
    tone, rim = tree.leaf * pad["shade"], pad["rim"]
    edge = []
    for k in range(count):
        rows = rim[k * len(rim) // count:(k + 1) * len(rim) // count]
        far = max(row[1] for row in rows) if k % 2 == 0 else sum(row[1] for row in rows) / len(rows)
        edge.append(pad_point(pad, sum(row[0] for row in rows) / len(rows), far, sum(row[2] for row in rows) / len(rows)))
    top = pad_point(pad, pad["turn"], 0.24, 1.35)
    if pad is max(tree.pads, key=lambda one: one["at"][1]):
        top[1] = tree.low + (TALL - tree.low) / tree.lift
    points = [tree.at(*tree.fitted(point)) for point in (*edge, top)]
    flat = [point[[0, 2]] for point in edge]
    turned = lambda a, b, c: (b - a)[0] * (c - a)[1] - (b - a)[1] * (c - a)[0]
    root = max(range(count), key=lambda k: min(turned(flat[k], flat[(k + n) % count], flat[(k + n + 1) % count]) for n in range(1, count - 1)))
    smooth_mesh(builder, np.array(points), [(count, (k + 1) % count, k) for k in range(count)], np.array([tone * LEAF_RIM * 1.02] * count + [tone * LEAF_TOP]))
    smooth_mesh(builder, np.array(points[:-1]), [(root, (root + k) % count, (root + k + 1) % count) for k in range(1, count - 1)], np.array([tone * LEAF_UNDER] * count))


def leaf_tufts(builder, pad: dict, leaf: np.ndarray, rng: random.Random, blades: int) -> None:
    reach, thick, tone = pad["reach"] * 0.8, pad["thick"], leaf * pad["shade"]
    middle = pad["at"] + (0.0, thick * 0.8, 0.0)
    for k in range(blades):
        turn = pad["turn"] + math.tau * (k + rng.uniform(-0.3, 0.3)) / blades
        way, side = np.array([math.cos(turn), 0.0, math.sin(turn)]), np.array([-math.sin(turn), 0.0, math.cos(turn)])
        long, wide = reach * rng.uniform(0.85, 1.25), reach * rng.uniform(0.30, 0.42)
        lift = (0.9 if k % 2 else 0.2) * thick
        root = middle - way * reach * 0.15 + (0.0, lift + thick * 0.5, 0.0)
        tip = middle + way * long + (0.0, lift - thick * rng.uniform(0.7, 1.5), 0.0)
        belly = middle + way * long * 0.5 + (0.0, lift + thick * 0.6, 0.0)
        left, right = (belly + side * sign * wide - (0.0, thick * 0.8, 0.0) for sign in (-1.0, 1.0))
        for a, b, c, shades in ((root, belly, left, (LEAF_MID, LEAF_TOP, LEAF_RIM)), (left, belly, tip, (LEAF_RIM, LEAF_TOP, LEAF_RIM)), (root, right, belly, (LEAF_MID, LEAF_RIM, LEAF_TOP)), (right, tip, belly, (LEAF_RIM, LEAF_RIM, LEAF_TOP))):
            normal = np.cross(b - a, c - a)
            if normal[1] < 0:
                b, c, shades, normal = c, b, (shades[0], shades[2], shades[1]), -normal
            normal = normal / np.linalg.norm(normal)
            builder.add_tri(a, b, c, *(tone * x for x in shades), normal, normal, normal)
        for a, b, c in ((root, left, tip), (root, tip, right)):
            if np.cross(b - a, c - a)[1] > 0:
                b, c = c, b
            normal = np.cross(b - a, c - a)
            normal /= np.linalg.norm(normal)
            builder.add_tri(a, b, c, *(tone * LEAF_UNDER,) * 3, normal, normal, normal)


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


def crown_tiers(builder, tree: Tree) -> None:
    for pad in tree.pads:
        plain_pad(builder, tree, pad, 7 if tree.great else 5)


def far_crown(builder, tree: Tree) -> None:
    span = TALL - tree.low
    if not tree.great:
        reach = max(tree.envelope(3, [tree.raised(27.0), tree.raised(35.5)], 4.0).max(axis=0).mean(), 1.0) * 1.1
        rim = [tree.at(reach * math.cos(math.tau * k / 3), tree.low + 2.0, reach * math.sin(math.tau * k / 3)) for k in range(3)]
        for a, b in zip(rim, rim[1:] + rim[:1], strict=True):
            builder.add_tri(b, a, tree.at(0.0, TALL, 0.0), tree.leaf * LEAF_RIM, tree.leaf * LEAF_RIM, tree.leaf)
        return
    wide = tree.envelope(4, [tree.raised(29.0), tree.raised(40.0)], 5.0, math.pi / 4)
    for number, ((share, peak, grown), reach) in enumerate(zip(FAR_TIERS, wide, strict=True)):
        low = tree.low + span * share
        rim = [tree.at(far * grown * math.cos(t), low, far * grown * math.sin(t)) for far, t in ((far, math.pi / 4 + math.tau * k / 4) for k, far in enumerate(reach))]
        top = tree.at(0.0, tree.low + span * peak, 0.0)
        for k in range(4):
            builder.add_tri(rim[(k + 1) % 4], rim[k], top, tree.leaf * LEAF_RIM, tree.leaf * LEAF_RIM, tree.leaf * LEAF_TOP)
        builder.add_fan(rim, tree.leaf * LEAF_UNDER)


def plain_branches(builder, tree: Tree) -> None:
    for pad in tree.pads:
        if pad["tier"] > 2:
            continue
        tip = tree.fitted(pad["at"])
        far = math.hypot(tip[0], tip[2])
        start, side = max(tree.low - 6.0, tip[1] - 3.0 - 0.55 * far), np.array([-tip[2], tip[0]]) / far
        ring = [tree.at(side[0] * across, start + rise, side[1] * across) for across, rise in ((-0.9, -0.5), (0.9, -0.5), (0.0, 1.0))]
        end = tree.at(*tip)
        for a, b in zip(ring, ring[1:] + ring[:1], strict=True):
            normal = np.cross(b - a, end - a)
            if normal @ ((a + b) / 2 - sum(ring) / 3) < 0:
                a, b, normal = b, a, -normal
            normal = normal / np.linalg.norm(normal)
            builder.add_tri(a, b, end, LIMB, LIMB, LIMB, normal, normal, normal)


def branches(builder, tree: Tree) -> None:
    rng = random.Random("small-mallorn-branches|" + tree.name)
    for pad in tree.pads:
        tip = tree.fitted(pad["at"] + (0.0, 0.2 * pad["thick"], 0.0))
        far = math.hypot(tip[0], tip[2])
        start = np.array([0.0, max(tree.low - 6.0, tip[1] - 3.0 - 0.55 * far), 0.0])
        bend = np.array([tip[0] * 0.55, start[1] + (tip[1] - start[1]) * 0.42, tip[2] * 0.55])
        girth = (0.95 if tree.great else 0.8) * tree.wide * (1.0 - 0.14 * pad["tier"])
        limb(builder, [tree.at(*start), tree.at(*bend), tree.at(*tip)] if tree.great else [tree.at(*start), tree.at(*tip)], [girth, girth * 0.7, girth * 0.35] if tree.great else [girth, girth * 0.4], 3, LIMB, rng)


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
