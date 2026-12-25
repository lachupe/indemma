from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import Part, glb, unit

SHEET, MAT_LONG, MAT_HIGH = 2048, 16.0 / 3.0, 4.0 / 3.0
PICTURE, NORMAL = "vale_green.png", "vale_green_normal.jpg"
SPRAYS, GROWN, COLUMN, PLAIN = (1.0, 0.5, 0.16), (1.0, 1.3, 1.9), (0.56, 0.9, 1.8), 2
CELLS = {
    "thorn_mat": (0, 0, 2048, 512), "vine_mat": (0, 512, 2048, 512),
    "thorn_a": (0, 1024, 512, 512), "thorn_b": (512, 1024, 512, 512), "vine_a": (1024, 1024, 512, 512), "vine_b": (1536, 1024, 512, 512),
    "white": (0, 1536, 256, 256), "yellow": (256, 1536, 256, 256), "violet": (0, 1792, 256, 256), "pink": (256, 1792, 256, 256),
    "bark": (512, 1536, 512, 512), "tuft": (1024, 1536, 512, 512), "moss": (1536, 1536, 512, 512),
}
BLOSSOMS, SHARES = ("white", "yellow", "violet", "pink"), (6, 4, 3, 2)

RUN = MAT_LONG
OUTSIDE = ((0.0, 1.32), (1.15, 1.5), (2.3, 1.45), (3.4, 1.2), (4.2, 0.75))
INSIDE = ((0.0, -1.15), (1.15, -1.3), (2.3, -1.25), (3.4, -1.0), (4.2, -0.62))
CREST = 4.6
TALL, OUT, IN = 5.8, 2.175, -2.175
GATE_WIDE, LEAF_HALF, LEAF_THICK, LEAF_CREST = 4.0, 1.0, 0.52, 4.35
STAND_OFF, LAP, INSET = 0.01, 0.045, 0.2
SHOULDER = (RUN - GATE_WIDE) / 4
BEND_HALF = 2.5

def cell_uv(name, inset=2.0):
    x, y, wide, high = CELLS[name]
    return (x + inset) / SHEET, (y + inset) / SHEET, (x + wide - inset) / SHEET, (y + high - inset) / SHEET


def smooth(share):
    share = min(1.0, max(0.0, share))
    return share * share * (3.0 - 2.0 * share)


class Living(Part):
    """A stretch of the living wall from -`half` to `half`: a thorn face outside (+z), a vine face inside. Every end has the section its neighbour has, and
    the sprays across a joint are cut on it, each neighbour drawing the other half. `caps` are the ends a gate opens at, `lap` how far they reach
    into the next; `thin` and `crest` give the share of the depth and the height along it. `level` 1 is its body for the middle distance, 2 the far one: the
    same closed heart with fewer and larger sprays, so the ends still meet whatever level the neighbour shows."""

    def __init__(self, name, half, caps=(), thin=lambda x: 1.0, crest=lambda x: CREST, rough=1.0, lap=0.0, level=0, tall=TALL):
        super().__init__(name)
        self.level, self.inset = level, 0.0 if level else INSET
        rng = self.rng
        self.half, self.caps, self.thin, self.crest, self.rough, self.lap, self.reach = half, caps, thin, crest, rough, lap, half + lap
        self.waves = [(rng.uniform(0.9, 2.4), rng.uniform(0.5, 1.6), rng.uniform(0, math.tau), rng.uniform(0.08, 0.16)) for _ in range(5)]
        self.bumps = [(rng.uniform(-0.75, 0.75) * half, rng.uniform(0.35, 0.8), way * rng.uniform(0.5, 0.95)) for way in (1.0, -1.0, 1.0)]
        self.dense = half / (RUN / 2)
        self.hull()
        self.thorns()
        self.vines()
        self.top()
        for way in (-1.0, 1.0) if level < PLAIN else caps:
            self.joint(way)
        for way in caps:
            self.end(way)
        if level < PLAIN:
            self.foot()
        if not level:
            self.briars()
            self.ropes()
            self.stems()
        self.rows = [(min(self.reach, max(-self.reach, x)), min(tall, max(0.0, y)), min(OUT, max(IN, z)), *rest) for x, y, z, *rest in self.rows]

    def many(self, count):
        return max(1, round(count * self.dense * SPRAYS[self.level]))

    def held(self, x):
        return smooth((self.half - abs(x)) / 0.9)

    def height(self, x):
        own = sum(tall * math.exp(-((x - at) / wide) ** 2) for at, wide, tall in self.bumps)
        return self.crest(x) + self.held(x) * self.rough * own

    def outline(self, x):
        lift = self.height(x) / CREST
        rows = [*OUTSIDE, (CREST, 0.05), *reversed(INSIDE)]
        return [(y * (1.0 + (lift - 1.0) * smooth(y / CREST)), z) for y, z in rows]

    def at(self, x, f):
        rows = self.outline(x)
        i = min(int(f), len(rows) - 2)
        y, z = (a + (b - a) * (f - i) for a, b in zip(rows[i], rows[i + 1], strict=True))
        side = 1.0 if f <= len(OUTSIDE) else -1.0
        swell = sum(a * math.sin(p * x + q * y + r + side) for p, q, r, a in self.waves) * self.held(x) * self.rough
        return np.array((x, y, (z + swell * min(1.0, abs(z))) * self.thin(x)))

    def spot(self, x, f):
        last = len(OUTSIDE) + len(INSIDE)
        x0, x1, f0, f1 = max(x - 0.1, -self.half), min(x + 0.1, self.half), max(f - 0.2, 0.0), min(f + 0.2, last)
        along = self.at(x1, f) - self.at(x0, f) if x0 < x < x1 else np.array((1.0, 0.0, 0.0))
        out = unit(np.cross(along, self.at(x, f1) - self.at(x, f0)))
        middle = np.array((x, 1.6, 0.0))
        at = self.at(x, f)
        return at, out if out @ (at - middle) > 0 else -out

    def tone(self, at):
        wave = sum(math.sin(p * at[0] * 1.3 + q * at[1] + r) for p, q, r, _ in self.waves[:3]) / 3
        return 0.88 + 0.12 * wave * self.held(at[0]) - 0.14 * math.exp(-max(at[1], 0.0) / 0.5)

    def face(self, points, uvs, tones, normals, out):
        self.turned([self.vertex(p, n, (t, t, t), *uv) for p, uv, t, n in zip(points, uvs, tones, normals, strict=True)], out)

    def hull(self):
        columns = max(2, round(self.half * 2 / COLUMN[self.level]))
        xs = np.linspace(-self.half + self.inset * (-1.0 in self.caps), self.half - self.inset * (1.0 in self.caps), columns + 1)
        rows, heart = len(OUTSIDE) + len(INSIDE) + 1, 0.9 if self.level < PLAIN else 1.12
        for i in range(rows - 1):
            name = "thorn_mat" if i < len(OUTSIDE) else "vine_mat"
            _, v0, _, v1 = cell_uv(name, 6.0)
            for a, b in pairwise(xs):
                corners = ((a, i), (b, i), (b, i + 1), (a, i + 1))
                spots = [self.spot(x, f) for x, f in corners]
                uvs = [(x / MAT_LONG, v0 if f % 2 else v1) for x, f in corners]
                out = sum(n for _, n in spots)
                self.face([p for p, _ in spots], uvs, [heart * self.tone(p) for p, _ in spots], [n for _, n in spots], out)
        for way in self.caps:
            for i in range(rows // 2):
                strip = [self.at(way * (self.half - self.inset), f) for f in (i, rows - 1 - i, rows - 2 - i, i + 1)]
                _, v0, _, v1 = cell_uv("thorn_mat", 6.0)
                self.face(strip, [((p[2] + 2.5) / MAT_LONG, v0 if (i + k) % 2 else v1) for p, k in zip(strip, (0, 0, 1, 1), strict=True)], [0.85] * 4, [(way, 0.1, 0.0)] * 4, np.array((way, 0.0, 0.0)))

    def cut(self, corners):
        for way in (-1.0, 1.0):
            kept = []
            for a, b in zip(corners, corners[1:] + corners[:1], strict=True):
                in_a, in_b = a[0] * way <= self.reach, b[0] * way <= self.reach
                kept += [a] if in_a else []
                if in_a != in_b:
                    kept.append(a + (b - a) * (way * self.reach - a[0]) / (b[0] - a[0]))
            corners = kept
        return corners

    def card(self, root, aim, out, size, cell, tone, aspect=1.0, low=0.78, whole=True):
        aim, out = unit(aim), unit(out)
        size = size * GROWN[self.level]
        side = np.cross(aim, out)
        side = unit(side) if np.linalg.norm(side) > 1e-6 else np.array((1.0, 0.0, 0.0))
        base = np.asarray(root, float) - aim * size * 0.12
        half = side * size * aspect / 2
        corners = [base - half, base + half, base + half + aim * size, base - half + aim * size]
        if whole:
            slide = max(0.0, max(c[0] for c in corners) - self.reach) - max(0.0, -self.reach - min(c[0] for c in corners))
            corners = [c - np.array((slide, 0.0, 0.0)) for c in corners]
        u0, v0, u1, v1 = cell_uv(cell)
        soft = unit(out * 0.8 + np.array((0.0, 0.3, 0.0)))
        rows = [np.array((*c, *uv, t, *(soft + side * d))) for c, uv, t, d in zip(corners, ((u0, v1), (u1, v1), (u1, v0), (u0, v0)), (tone * low, tone * low, tone, tone), (-0.3, 0.3, 0.3, -0.3), strict=True)]
        rows = rows if whole else self.cut(rows)
        if len(rows) > 2:
            self.face([p[:3] for p in rows], [p[3:5] for p in rows], [p[5] for p in rows], [p[6:9] for p in rows], out)

    def joint(self, way):
        gate, middle, last = way in self.caps, len(OUTSIDE), len(OUTSIDE) + len(INSIDE)
        lot = random.Random("vale-gate-joint" if gate else "vale-joint")
        count = round(58 * SPRAYS[self.level])
        for i in range(count):
            f = 0.1 + (last - 0.2) * (i + lot.random()) / count
            root, out = self.spot(way * self.half, f)
            shift, proud = lot.uniform(-0.38, 0.38), lot.random()
            top = abs(f - middle) < 0.9
            aim = np.array((lot.uniform(-1.0, 1.0), lot.uniform(0.4, 1.2) if top else lot.uniform(-0.9, 0.7), 0.0)) + out * lot.uniform(0.2, 0.7)
            cell, size = lot.choice(("thorn_a", "thorn_b") if f < middle + 0.35 else ("vine_a", "vine_b")), lot.uniform(0.7, 1.0)
            for hand in (1.0, -1.0) if gate else (1.0,):
                turn = np.array((hand, 1.0, 1.0))
                self.card(root + out * 0.16 * proud + np.array((shift * hand, 0.0, 0.0)), aim * turn, out, size, cell, 0.74 + 0.28 * proud, whole=False)

    def scattered(self, count, low, high):
        rng, columns = self.rng, max(2, round(math.sqrt(count * self.half * 2 / 4.5)))
        rows = max(1, round(count / columns))
        for i in range(columns):
            for k in range(rows):
                x = -self.half + (i + rng.random()) * 2 * self.half / columns
                yield self.spot(x, low + (k + rng.random()) * (high - low) / rows)

    def thorns(self):
        rng = self.rng
        for root, out in self.scattered(self.many(225), 0.1, 4.7):
            aim = np.array((rng.uniform(-1.0, 1.0), rng.uniform(-0.75, 0.9), 0.0)) + out * rng.uniform(0.2, 0.95)
            proud = rng.random()
            self.card(root + out * 0.16 * proud, aim, out, rng.uniform(0.66, 1.0), rng.choice(("thorn_a", "thorn_b")), self.tone(root) * (0.72 + 0.3 * proud))

    def vines(self):
        rng, first, last = self.rng, len(OUTSIDE), len(OUTSIDE) + len(INSIDE)
        for root, out in self.scattered(self.many(178), first + 0.5, last - 0.1):
            aim = np.array((rng.uniform(-0.8, 0.8), rng.uniform(-1.1, 0.35), 0.0)) + out * rng.uniform(0.12, 0.5)
            proud = rng.random()
            self.card(root + out * 0.14 * proud, aim, out, rng.uniform(0.6, 0.92), rng.choice(("vine_a", "vine_b")), self.tone(root) * (0.76 + 0.28 * proud))
        for root, out in self.scattered(self.many(30), first + 1.0, last - 0.2):
            aim = np.array((rng.uniform(-0.6, 0.6), rng.uniform(-0.2, 0.9), 0.0)) + out * 0.35
            self.card(root + out * 0.24, aim, out, rng.uniform(0.34, 0.54), rng.choices(BLOSSOMS, SHARES)[0], 1.0, low=0.85)
        for root, out in self.scattered(self.many(12), last - 2.6, last - 0.1):
            self.card(root + out * 0.17, (rng.uniform(-0.5, 0.5), 1.0, 0.0), out, rng.uniform(0.5, 0.95), "moss", rng.uniform(0.8, 1.0), 1.2, 0.9)

    def top(self):
        rng, middle = self.rng, len(OUTSIDE)
        count = self.many(84)
        for i in range(count):
            x = -self.half + (i + rng.random()) * 2 * self.half / count
            f = middle + rng.uniform(-1.05, 1.05)
            root, out = self.spot(x, f)
            wild = rng.random() ** 3
            aim = np.array((rng.uniform(-0.7, 0.7), rng.uniform(0.7, 1.2), (0.55 if f < middle else -0.55) * rng.uniform(0.1, 1.2)))
            face = unit(out * 0.6 + np.array((rng.uniform(-0.4, 0.4), 0.2, 1.0 if f < middle else -1.0)))
            cell = rng.choice(("thorn_a", "thorn_b") if f < middle + 0.35 else ("vine_a", "vine_b"))
            self.card(root - np.array((0.0, 0.12, 0.0)), aim, face, 0.62 + 0.62 * wild * (0.4 + 0.6 * self.rough), cell, self.tone(root) * rng.uniform(0.8, 1.04))

    def end(self, way):
        rng = self.rng
        x, count = way * self.half, round(26 * SPRAYS[self.level])
        rows, tall, thin = self.outline(x), self.height(x), self.thin(x)
        faces = [([y for y, _ in side], [z * thin for _, z in side]) for side in (rows[:len(OUTSIDE) + 1], rows[:len(OUTSIDE):-1])]
        for i in range(count):
            y = 0.05 + (i + rng.random()) * (tall - 0.15) / count
            far, near = (float(np.interp(y, *side)) for side in faces)
            for k in range(4):
                share, proud = (k + rng.random()) * 0.31 - 0.12, rng.random()
                z = near + (far - near) * share
                aim = (way * rng.uniform(0.15, 0.6), rng.uniform(-0.9, 0.8), rng.uniform(-0.5, 0.5) + 1.2 * (share - 0.5))
                self.card((way * (self.half - self.inset + 0.02 + 0.12 * proud), y, z), aim, (way, 0.15, share - 0.5), rng.uniform(0.5, 0.78), rng.choice(("thorn_a", "thorn_b") if share > 0.45 else ("vine_a", "vine_b")), 0.7 + 0.28 * proud)

    def foot(self):
        rng, last = self.rng, len(OUTSIDE) + len(INSIDE)
        count = self.many(13)
        for f, way in ((0.0, 1.0), (last, -1.0)):
            for i in range(count):
                x = -self.half + (i + rng.random()) * 2 * self.half / count
                root, _ = self.spot(x, f)
                self.card((x, -0.03, root[2] + way * rng.uniform(0.02, 0.34)), (rng.uniform(-0.25, 0.25), 1.0, way * rng.uniform(0.1, 0.5)), (0.0, 0.35, way), rng.uniform(0.38, 0.72), "tuft", rng.uniform(0.62, 0.92))

    def tube(self, path, radii, tone, sides=5, along=0.45):
        u0, v0, u1, v1 = cell_uv("bark")
        path, rows, far = [np.asarray(p, float) for p in path], [], self.rng.random()
        for i, (at, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            east = unit(np.cross(ahead, (0.0, 0.0, 1.0) if abs(ahead[2]) < 0.9 else (1.0, 0.0, 0.0)))
            north = np.cross(ahead, east)
            v = v0 + (v1 - v0) * abs((far + i * along) % 2.0 - 1.0)
            row = []
            for k in range(sides + 1):
                out = east * math.cos(math.tau * k / sides) + north * math.sin(math.tau * k / sides)
                row.append((self.vertex(at + out * reach, out, (tone, tone, tone), u0 + (u1 - u0) * k / sides, v), out))
            rows.append(row)
        for low, high in pairwise(rows):
            for k in range(sides):
                self.turned([low[k][0], low[k + 1][0], high[k + 1][0], high[k][0]], low[k][1] + low[k + 1][1])

    def spike(self, root, aim, ahead, long, reach):
        u0, v0, u1, v1 = cell_uv("bark", 60.0)
        across, tip = unit(np.cross(aim, ahead)), root + unit(aim) * long
        ring = [root + across * reach, root - across * reach * 0.5 + ahead * reach * 1.5, root - across * reach * 0.5 - ahead * reach * 1.5]
        for k in range(3):
            a, b = ring[k], ring[(k + 1) % 3]
            out = unit((a + b) / 2 - root)
            self.turned([self.vertex(p, out + unit(aim) * 0.3, tone, u, v) for p, tone, u, v in ((a, (0.6, 0.5, 0.44), u0, v1), (b, (0.6, 0.5, 0.44), u0 + (u1 - u0) * 0.2, v1), (tip, (0.96, 0.86, 0.78), u0 + (u1 - u0) * 0.1, v0))], out)

    def briars(self):
        rng, middle = self.rng, len(OUTSIDE)
        for i in range(self.many(11) if not self.lap else 3):
            over = i % 3 == 0
            x = rng.uniform(-0.92, 0.92) * self.half
            root, out = self.spot(x, middle - rng.uniform(0.1, 0.9) if over else rng.uniform(0.4, 3.9))
            hand = -1.0 if x > 0 else 1.0
            span, bow = hand * rng.uniform(0.8, 2.0) * min(1.0, self.half / 2.0), rng.uniform(0.5, 0.75) if over else rng.uniform(0.42, 0.66)
            fall = rng.uniform(-1.5, -0.6)
            path = []
            for t in np.linspace(0.0, 1.0, 9):
                at = float(np.clip(x + span * t, -self.half, self.half))
                y = root[1] + (0.75 if over else 0.45) * math.sin(math.pi * t) * (1.3 - 0.6 * t) + fall * t * t
                rows = self.outline(at)[:middle + 1]
                skin = float(np.interp(y, [r[0] for r in rows], [r[1] for r in rows])) * self.thin(at)
                path.append(np.array((at, y, skin + bow * math.sin(math.pi * t) - 0.05)))
            reach = rng.uniform(0.042, 0.066)
            self.tube(path, [reach * (1.0 - 0.6 * t) for t in np.linspace(0.0, 1.0, 9)], rng.uniform(0.8, 1.0), along=0.38)
            for _ in range(9):
                k = rng.randrange(0, 8)
                ahead = unit(path[k + 1] - path[k])
                side = np.cross(ahead, (0.0, 0.0, 1.0)) * rng.choice((-1, 1)) + np.array((0.0, 0.0, rng.uniform(0.0, 0.9)))
                self.spike(path[k] + (path[k + 1] - path[k]) * rng.random(), unit(side) + ahead * 0.25, ahead, rng.uniform(0.15, 0.25), 0.022)

    def ropes(self):
        rng, last = self.rng, len(OUTSIDE) + len(INSIDE)
        for _ in range(self.many(7)):
            x, hand = rng.uniform(-0.9, 0.9) * self.half, rng.choice((-1, 1))
            path = []
            for t in np.linspace(0.0, 1.0, 7):
                spot, out = self.spot(np.clip(x + hand * 0.35 * math.sin(4.0 * t) * self.dense, -self.half, self.half), last - 3.4 + 3.4 * t)
                path.append(spot + out * (0.2 + 0.07 * math.sin(9.0 * t + x)))
            self.tube(path, [rng.uniform(0.016, 0.03)] * 7, 0.95, 3)

    def stems(self):
        rng, last = self.rng, len(OUTSIDE) + len(INSIDE)
        for f, way in ((0.0, 1.0), (last, -1.0)):
            for _ in range(self.many(3)):
                x = rng.uniform(-0.85, 0.85) * self.half
                z = self.at(x, f)[2]
                lean, reach = rng.uniform(-0.45, 0.45), rng.uniform(0.07, 0.13)
                path = [(x, 0.0, z + way * 0.1), (x + lean * 0.2, 0.35, z + way * 0.2), (x + lean * 0.7, 1.0, z + way * 0.24), (x + lean, 1.75, z + way * 0.08)]
                self.tube(path, (reach * 1.7, reach, reach * 0.85, reach * 0.5), rng.uniform(0.7, 0.95), 5, 0.7)


def wall_run(name, level=0):
    return Living(name, RUN / 2, level=level)


class Corner(Living):
    """The living wall round a corner of its line: a run bent through a quarter turn about the line's corner, its two ends the ends of a run. Outside
    looks to +z where it starts, at -x, and to +x where it ends."""

    def arrays(self):
        rows, order = super().arrays()
        turn = (rows[:, 0] / self.half + 1.0) * math.pi / 4
        far, sine, cosine = rows[:, 2] - IN, np.sin(turn), np.cos(turn)
        rows[:, 0], rows[:, 2] = IN + far * sine, IN + far * cosine
        across, ahead = rows[:, 3].copy(), rows[:, 5].copy()
        rows[:, 3], rows[:, 5] = across * cosine + ahead * sine, ahead * cosine - across * sine
        return rows, order


def corner(name, level=0):
    return Corner(name, BEND_HALF, level=level)


def gate_thin(x):
    return LEAF_THICK + (1.0 - LEAF_THICK) * smooth((x + SHOULDER) / (2 * SHOULDER))


def shoulder(way):
    def make(name, level=0):
        side = lambda x: x * way
        tall = make(name).arrays()[0][:, 1].max() if level else TALL
        return Living(name, SHOULDER, (-way,), lambda x: gate_thin(side(x)), lambda x: LEAF_CREST + (CREST - LEAF_CREST) * smooth((side(x) + SHOULDER) / (2 * SHOULDER)), 0.4, level=level, tall=tall)
    return make


def leaf(name, level=0):
    return Living(name, LEAF_HALF, (-1.0, 1.0), lambda x: LEAF_THICK, lambda x: LEAF_CREST, 0.4, LAP, level)


PARTS = {
    "wall-a": wall_run, "wall-b": wall_run, "wall-c": wall_run, "corner": corner,
    "gate-leaf": leaf, "gate-shoulder-left": shoulder(-1.0), "gate-shoulder-right": shoulder(1.0),
}


def file_of(name, level):
    return f"{name}_LOD{level}" if level else name


def main():
    parser = argparse.ArgumentParser(description="Models the parts of the living wall of Ingrove, the Beorning village, and the gate in it, each with a middle and a far body (docs/current/house-parts.md); the leaves are drawn by tools/blender/vale_green.py")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        for level in range(len(SPRAYS)):
            rows, order = make(name, level).arrays()
            with open(os.path.join(args.out, file_of(name, level) + ".glb"), "wb") as handle:
                handle.write(glb(name, "leaves", rows, order, () if level else (PICTURE, NORMAL), level > 0))
            print("vale_parts: %s %d triangles %s %s" % (file_of(name, level), len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
