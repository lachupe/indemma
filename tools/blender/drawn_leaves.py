import math
import random
from itertools import pairwise

import numpy as np

FINE = 2
WIDE, HIGH = 1024, 1024
CUT = 0.5
IVY, IVY_YOUNG, BRIAR, HERB, STEM = (0.31, 0.4, 0.245), (0.42, 0.5, 0.3), (0.37, 0.44, 0.265), (0.4, 0.475, 0.31), (0.37, 0.31, 0.24)
WHITE, ROSE, BLUSH, HEART = (0.9, 0.895, 0.845), (0.88, 0.76, 0.735), (0.8, 0.6, 0.585), (0.74, 0.66, 0.4)
STONE, SOIL = (0.86, 0.85, 0.825), (0.27, 0.22, 0.17)
LOBES = ((0, 0.66), (18, 0.47), (36, 0.34), (52, 0.44), (66, 0.55), (84, 0.42), (104, 0.31), (122, 0.38), (138, 0.42), (156, 0.33), (172, 0.24), (180, 0.17))
VEINS = (0.0, 66.0, -66.0, 138.0, -138.0)


class Canvas:
    def __init__(self, wide, high):
        self.wide, self.high = wide, high
        self.colour = np.zeros((high * FINE, wide * FINE, 3))
        self.alpha = np.zeros((high * FINE, wide * FINE))

    def paint(self, at, turn, size, form, shadow=0.3):
        reach = size * 1.15 * FINE
        x, y = at[0] * FINE, (self.high - at[1]) * FINE
        x0, x1 = max(int(x - reach), 0), min(int(x + reach) + 2, self.wide * FINE)
        y0, y1 = max(int(y - reach), 0), min(int(y + reach) + 2, self.high * FINE)
        if x1 <= x0 or y1 <= y0:
            return
        px, py = np.meshgrid(np.arange(x0, x1) + 0.5 - x, y - np.arange(y0, y1) - 0.5)
        along, across = (math.sin(turn), math.cos(turn)), (math.cos(turn), -math.sin(turn))
        scale = size * FINE
        u, v = (px * along[0] + py * along[1]) / scale, (px * across[0] + py * across[1]) / scale
        inside, colour = form(u, v)
        window = np.s_[y0:y1, x0:x1]
        if shadow:
            under = np.clip(1.0 + form(u + 0.05 * along[1], v - 0.05)[0] / 0.09, 0.0, 1.0)
            self.colour[window] *= 1.0 - shadow * under[..., None]
        mask = np.clip(inside * scale + 0.5, 0.0, 1.0)
        self.colour[window] = self.colour[window] * (1.0 - mask[..., None]) + np.clip(colour, 0.0, 1.0) * mask[..., None]
        self.alpha[window] = np.maximum(self.alpha[window], mask)

    def line(self, points, thick, colour):
        for (ax, ay), (bx, by) in pairwise(points):
            long = math.hypot(bx - ax, by - ay)
            half = thick / 2 / long

            def form(u, v, half=half):
                edge = np.minimum(half - np.abs(v), np.minimum(u + half, 1.0 + half - u))
                return edge, np.array(colour) * (1.0 - 0.35 * np.clip(v / half, -1.0, 1.0))[..., None]

            self.paint((ax, ay), math.atan2(bx - ax, by - ay), long, form, 0.0)

    def done(self):
        shape = (self.high, FINE, self.wide, FINE)
        alpha = self.alpha.reshape(shape).mean((1, 3))
        colour = (self.colour * self.alpha[..., None]).reshape(*shape, 3).mean((1, 3)) / np.maximum(alpha, 1e-3)[..., None]
        plain = colour[alpha > CUT].mean(0)
        return np.dstack([np.where((alpha > 0.02)[..., None], colour, plain), alpha])


def ivy_leaf(colour):
    def form(u, v):
        x, y = u - 0.36, v
        turn = np.degrees(np.arctan2(np.abs(y), x))
        edge = np.interp(turn, *zip(*LOBES, strict=True)) - np.hypot(x, y)
        tone = 0.95 + 0.1 * (v > 0) + 0.12 * np.clip(u, 0.0, 1.0)
        for vein in VEINS:
            a = math.radians(vein)
            along, off = x * math.cos(a) + y * math.sin(a), np.abs(y * math.cos(a) - x * math.sin(a))
            tone = tone + 0.22 * np.clip(1.0 - off / 0.028, 0.0, 1.0) * (along > -0.02)
        return edge, np.array(colour) * tone[..., None]
    return form


def oval_leaf(colour, broad=0.31, teeth=9):
    def form(u, v):
        inner = np.clip(u, 0.0, 1.0)
        half = broad * np.sin(math.pi * inner ** 0.82) ** 0.85 * (1.0 - 0.1 * np.abs((inner * teeth) % 1.0 - 0.35))
        edge = np.where((u > 0) & (u < 1), half - np.abs(v), -np.hypot(np.maximum(np.maximum(-u, u - 1.0), 0.0), v) - 0.002)
        tone = 0.93 + 0.14 * (v > 0) + 0.2 * np.clip(1.0 - np.abs(v) / 0.022, 0.0, 1.0) + 0.05 * np.cos(math.tau * (6.0 * u - 5.0 * np.abs(v)))
        return edge, np.array(colour) * tone[..., None]
    return form


def petal(colour, broad=0.4):
    def form(u, v):
        x = (u - 0.55) / 0.5
        edge = (1.0 - np.sqrt(x * x + (v / broad) ** 2)) * broad + 0.03 * np.cos(3.0 * v / broad) - 0.03
        tone = 0.8 + 0.26 * np.clip(u, 0.0, 1.0) - 0.05 * np.clip(1.0 - np.abs(v) / 0.05, 0.0, 1.0)
        return edge, np.array(colour) * tone[..., None]
    return form


def disc(colour):
    return lambda u, v: (0.5 - np.hypot(u, v), np.array(colour) * (1.0 + 0.25 * v)[..., None])


def mixed(a, b, share):
    return tuple(x + (y - x) * share for x, y in zip(a, b, strict=True))


def toned(rng, colour, spread=0.12):
    share = 1.0 + rng.uniform(-spread, spread)
    return tuple(c * share for c in colour)


def blossom(canvas, rng, at, size):
    first = rng.uniform(0.0, math.tau)
    for k in range(5):
        canvas.paint(at, first + math.tau * k / 5, size / 2, petal(toned(rng, WHITE, 0.03), 0.36), 0.12)
    canvas.paint(at, first, size * 0.2, disc(HEART), 0.15)


def rose(canvas, rng, at, size):
    first = rng.uniform(0.0, math.tau)
    for ring, (count, reach, broad) in enumerate(((5, 0.5, 0.62), (5, 0.4, 0.6), (4, 0.3, 0.62), (3, 0.2, 0.68))):
        for k in range(count):
            turn = first + ring * 0.7 + math.tau * k / count + rng.uniform(-0.12, 0.12)
            canvas.paint(at, turn, size * reach, petal(toned(rng, mixed(ROSE, BLUSH, 0.24 * ring), 0.03), broad), 0.2)
    canvas.paint(at, first, size * 0.12, disc(BLUSH), 0.2)


def bud(canvas, rng, at, turn, size):
    for side in (-0.35, 0.35):
        canvas.paint(at, turn + side, size * 0.6, oval_leaf(toned(rng, BRIAR), 0.2, 1))
    canvas.paint(at, turn, size, petal(BLUSH, 0.32))


def bent(wide, high, sway, count=9):
    return [(wide / 2 + sway * math.sin(1.9 * i / (count - 1)) * i / (count - 1), high * 0.94 * i / (count - 1)) for i in range(count)]


def spot(points, share):
    at = share * (len(points) - 1)
    k = min(int(at), len(points) - 2)
    (ax, ay), (bx, by) = points[k:k + 2]
    return (ax + (bx - ax) * (at - k), ay + (by - ay) * (at - k)), math.atan2(bx - ax, by - ay)


def ivy_spray(rng, wide=206, high=280):
    canvas, line = Canvas(wide, high), bent(wide, high, rng.uniform(-26, 26))
    canvas.line(line, 4, STEM)
    leaves = 13
    for i in range(leaves):
        share = 0.13 + (i + 0.4) / leaves * 0.75
        at, turn = spot(line, share)
        side = 1 if i % 2 else -1
        size = (74 - 32 * share) * rng.uniform(0.88, 1.1)
        out = turn + side * rng.uniform(0.8, 1.35)
        root = (at[0] + math.sin(out) * 9, at[1] + math.cos(out) * 9)
        canvas.line([at, root], 3, STEM)
        canvas.paint(root, out + side * rng.uniform(0.0, 0.3), size, ivy_leaf(toned(rng, mixed(IVY, IVY_YOUNG, share))))
    at, turn = spot(line, 0.88)
    canvas.paint(at, turn, 40, ivy_leaf(IVY_YOUNG))
    return canvas.done()


def briar_spray(rng, wide=206, high=280):
    canvas, line = Canvas(wide, high), bent(wide, high, rng.uniform(-30, 30))
    canvas.line(line, 4, STEM)
    twigs = 7
    for i in range(twigs):
        share = (i + 0.3) / twigs * 0.84
        at, turn = spot(line, share)
        side = 1 if i % 2 else -1
        out = turn + side * rng.uniform(0.75, 1.1)
        long = (84 - 30 * share) * rng.uniform(0.9, 1.08)
        tip = (at[0] + math.sin(out) * long * 0.62, at[1] + math.cos(out) * long * 0.62)
        canvas.line([at, tip], 2.5, STEM)
        colour = toned(rng, mixed(BRIAR, IVY_YOUNG, 0.5 * share))
        for along, away in ((0.35, -1), (0.35, 1), (0.75, -1), (0.75, 1), (1.0, 0)):
            foot = tuple(a + (b - a) * along for a, b in zip(at, tip, strict=True))
            canvas.paint(foot, out + away * 1.0, long * (0.52 if away else 0.58), oval_leaf(toned(rng, colour, 0.06)))
    canvas.paint(spot(line, 0.86)[0], spot(line, 0.86)[1], 44, oval_leaf(IVY_YOUNG))
    return canvas.done()


def herb_tuft(rng, flowers, wide=226, high=190):
    canvas = Canvas(wide, high)
    for i in range(30):
        lean = rng.uniform(-1.15, 1.15)
        foot = (wide / 2 + rng.uniform(-34, 34) + 22 * lean, 0)
        canvas.paint(foot, lean, rng.uniform(80, 150) * (1.0 - 0.3 * abs(lean)), oval_leaf(toned(rng, mixed(HERB, IVY, i % 3 / 3)), 0.12, 3))
    for _ in range(flowers):
        at = rng.uniform(40, wide - 40), rng.uniform(84, high - 24)
        canvas.line([(wide / 2 + (at[0] - wide / 2) * 0.35, 20), (at[0] - 3, at[1] - 30), at], 3, HERB)
        blossom(canvas, rng, at, rng.uniform(26, 33))
    return canvas.done()


def rose_cluster(rng, wide=236, high=200):
    canvas = Canvas(wide, high)
    middle = (wide / 2, high * 0.5)
    for i in range(12):
        turn = math.tau * i / 12 + rng.uniform(-0.2, 0.2)
        canvas.paint((middle[0] + 26 * math.sin(turn), middle[1] + 16 * math.cos(turn)), turn, rng.uniform(58, 74), oval_leaf(toned(rng, BRIAR)))
    for turn in (rng.uniform(-0.8, -0.3), rng.uniform(0.4, 1.0)):
        root = (middle[0] + 40 * math.sin(turn), middle[1] + 34 * math.cos(turn))
        canvas.line([middle, root], 3, BRIAR)
        bud(canvas, rng, root, turn, 34)
    for x, y, size in ((-50, 8, 74), (44, 24, 70), (6, -28, 88)):
        rose(canvas, rng, (middle[0] + x + rng.uniform(-6, 6), middle[1] + y + rng.uniform(-6, 6)), size * rng.uniform(0.94, 1.06))
    return canvas.done()


def blossom_cluster(rng, wide=150, high=136):
    canvas = Canvas(wide, high)
    for i in range(7):
        turn = math.tau * i / 7 + rng.uniform(-0.2, 0.2)
        canvas.paint((wide / 2, high / 2), turn, rng.uniform(52, 64), ivy_leaf(toned(rng, IVY)))
    for i in range(10):
        reach, turn = 44 * math.sqrt((i + 0.4) / 10), 2.4 * i
        blossom(canvas, rng, (wide / 2 + reach * math.sin(turn), high / 2 + reach * math.cos(turn) * 0.85), rng.uniform(25, 31))
    return canvas.done()


def plain(colour, size=60):
    y, x = np.mgrid[0:size, 0:size] / size
    tone = 1.0 + 0.02 * np.sin(math.tau * (3 * x + 0.3 * np.sin(math.tau * y))) * np.sin(math.tau * (2 * y + 0.2))
    return np.dstack([np.clip(np.array(colour) * tone[..., None], 0.0, 1.0), np.ones((size, size))])


class Sheet:
    def __init__(self):
        self.pixels = np.zeros((HIGH, WIDE, 4), np.float32)
        self.pixels[..., :3] = IVY
        self.places = {}
        self.x = self.y = self.row = 0

    def put(self, kind, patch, frame=5):
        high, wide = patch.shape[:2]
        if self.x + wide + 2 * frame > WIDE:
            self.x, self.y, self.row = 0, self.y + self.row, 0
        if self.y + high + 2 * frame > HIGH:
            raise ValueError("no room for %s" % kind)
        solid = patch[..., 3].min() > CUT
        block = np.pad(patch, ((frame, frame), (frame, frame), (0, 0)), "edge")
        if not solid:
            edge = np.pad(np.ones(patch.shape[:2]), frame)
            block[..., 3] *= edge
        self.pixels[self.y:self.y + high + 2 * frame, self.x:self.x + wide + 2 * frame] = block
        self.places[kind] = (self.x + frame, self.y + frame, wide, high)
        self.x += wide + 2 * frame
        self.row = max(self.row, high + 2 * frame)

    def spot(self, kind, across, up):
        x, y, wide, high = self.places[kind]
        return (x + across * wide) / WIDE, 1.0 - (y + (1.0 - up) * high) / HIGH


def drawn():
    sheet, rng = Sheet(), random.Random("rivendell")
    for row, spray in (("ivy", ivy_spray), ("briar", briar_spray)):
        for i in range(4):
            sheet.put("%s-%d" % (row, i), spray(rng))
        sheet.put("white-%d" % (row == "briar"), blossom_cluster(rng))
    for i in range(2):
        sheet.put("rose-%d" % i, rose_cluster(rng))
    for i, flowers in enumerate((0, 8)):
        sheet.put("herb-%d" % i, herb_tuft(rng, flowers))
    for kind, colour in (("stem", STEM), ("stone", STONE), ("soil", SOIL)):
        sheet.put(kind, plain(colour))
    return sheet
