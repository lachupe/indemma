from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, glb, iron_tone, muted, unit

SHEET, MAT_LONG, MAT_HIGH = 2048, 16.0 / 3.0, 4.0 / 3.0
PICTURE, NORMAL = "vale_green.png", "vale_green_normal.png"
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
DECK_HIGH, LADDER_LEAN, LADDER_HALF = 15.0, 1.0, 0.24
LOGS, STRAW = "vale_timber", "vale_thatch"

HOUSE_X, HOUSE_Z, PLINTH, LOG, STEP = 2.7, 2.15, 0.34, 0.155, 0.285
COURSES = 8
EAVE, RISE, HANG, THICK = 2.62, 2.5, 0.55, 0.36
DOOR, DOOR_TOP = (-0.5, 0.5), 2.2
SIDE_WINDOW, FRONT_WINDOW, SILL, HEAD = (-0.55, 0.55), (-1.6, -0.95), 1.2, 1.95


def cell_uv(name, inset=2.0):
    x, y, wide, high = CELLS[name]
    return (x + inset) / SHEET, (y + inset) / SHEET, (x + wide - inset) / SHEET, (y + high - inset) / SHEET


def smooth(share):
    share = min(1.0, max(0.0, share))
    return share * share * (3.0 - 2.0 * share)


class Living(Part):
    """A stretch of the living wall from -`half` to `half`: a thorn face outside (+z), a vine face inside. Every end has the section its neighbour has, and
    the sprays across a joint are cut on it, each neighbour drawing the other half. `caps` are the ends a gate opens at, `lap` how far they reach
    into the next; `thin` and `crest` give the share of the depth and the height along it."""

    def __init__(self, name, half, caps=(), thin=lambda x: 1.0, crest=lambda x: CREST, rough=1.0, lap=0.0):
        super().__init__(name)
        rng = self.rng
        self.half, self.caps, self.thin, self.crest, self.rough, self.lap, self.reach = half, caps, thin, crest, rough, lap, half + lap
        self.waves = [(rng.uniform(0.9, 2.4), rng.uniform(0.5, 1.6), rng.uniform(0, math.tau), rng.uniform(0.08, 0.16)) for _ in range(5)]
        self.bumps = [(rng.uniform(-0.75, 0.75) * half, rng.uniform(0.35, 0.8), way * rng.uniform(0.5, 0.95)) for way in (1.0, -1.0, 1.0)]
        self.dense = half / (RUN / 2)
        self.hull()
        self.thorns()
        self.vines()
        self.top()
        for way in (-1.0, 1.0):
            self.joint(way)
        for way in caps:
            self.end(way)
        self.foot()
        self.briars()
        self.ropes()
        self.stems()
        self.rows = [(min(self.reach, max(-self.reach, x)), min(TALL, max(0.0, y)), min(OUT, max(IN, z)), *rest) for x, y, z, *rest in self.rows]

    def many(self, count):
        return max(1, round(count * self.dense))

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
        columns = max(4, round(self.half * 2 / 0.56))
        xs = np.linspace(-self.half + INSET * (-1.0 in self.caps), self.half - INSET * (1.0 in self.caps), columns + 1)
        rows = len(OUTSIDE) + len(INSIDE) + 1
        for i in range(rows - 1):
            name = "thorn_mat" if i < len(OUTSIDE) else "vine_mat"
            _, v0, _, v1 = cell_uv(name, 6.0)
            for a, b in pairwise(xs):
                corners = ((a, i), (b, i), (b, i + 1), (a, i + 1))
                spots = [self.spot(x, f) for x, f in corners]
                uvs = [(x / MAT_LONG, v0 if f % 2 else v1) for x, f in corners]
                out = sum(n for _, n in spots)
                self.face([p for p, _ in spots], uvs, [0.9 * self.tone(p) for p, _ in spots], [n for _, n in spots], out)
        for way in self.caps:
            for i in range(rows // 2):
                strip = [self.at(way * (self.half - INSET), f) for f in (i, rows - 1 - i, rows - 2 - i, i + 1)]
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
        count = 58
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
        for i, (root, out) in enumerate(self.scattered(self.many(30), first + 1.0, last - 0.2)):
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
        x, count = way * self.half, 26
        rows, tall, thin = self.outline(x), self.height(x), self.thin(x)
        faces = [([y for y, _ in side], [z * thin for _, z in side]) for side in (rows[:len(OUTSIDE) + 1], rows[:len(OUTSIDE):-1])]
        for i in range(count):
            y = 0.05 + (i + rng.random()) * (tall - 0.15) / count
            far, near = (float(np.interp(y, *side)) for side in faces)
            for k in range(4):
                share, proud = (k + rng.random()) * 0.31 - 0.12, rng.random()
                z = near + (far - near) * share
                aim = (way * rng.uniform(0.15, 0.6), rng.uniform(-0.9, 0.8), rng.uniform(-0.5, 0.5) + 1.2 * (share - 0.5))
                self.card((way * (self.half - INSET + 0.02 + 0.12 * proud), y, z), aim, (way, 0.15, share - 0.5), rng.uniform(0.5, 0.78), rng.choice(("thorn_a", "thorn_b") if share > 0.45 else ("vine_a", "vine_b")), 0.7 + 0.28 * proud)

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


def wall_run(name):
    return Living(name, RUN / 2)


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


def corner(name):
    return Corner(name, BEND_HALF)


def gate_thin(x):
    return LEAF_THICK + (1.0 - LEAF_THICK) * smooth((x + SHOULDER) / (2 * SHOULDER))


def shoulder(way):
    def make(name):
        side = lambda x: x * way
        return Living(name, SHOULDER, (-way,), lambda x: gate_thin(side(x)), lambda x: LEAF_CREST + (CREST - LEAF_CREST) * smooth((side(x) + SHOULDER) / (2 * SHOULDER)), 0.4)
    return make


def leaf(name):
    return Living(name, LEAF_HALF, (-1.0, 1.0), lambda x: LEAF_THICK, lambda x: LEAF_CREST, 0.4, LAP)


def wood(rng, light=0.86, spread=0.1):
    return muted(rng, light, spread, 0.07)


def foot_soil(reach, most=0.8, base=0.08):
    return lambda p: max(base, most * math.exp(-max(p[1], 0.0) / reach))


def log(made, start, end, reach, sides=8, light=0.86):
    rng, start, end = made.rng, np.asarray(start, float), np.asarray(end, float)
    wave = [1.0 + rng.uniform(-0.05, 0.05) for _ in range(sides)]
    other = [w + rng.uniform(-0.03, 0.03) for w in wave]
    slot = BASE if abs(unit(end - start)[1]) > 0.7 else TURNED
    big, small = (1.05, 0.94) if rng.random() < 0.5 else (0.94, 1.05)
    made.round([(start, reach * big, wave), ((start + end) / 2 + np.array((0.0, rng.uniform(-0.008, 0.008), 0.0)), reach, other), (end, reach * small, wave)],
               wood(rng, light), slot, rng.uniform(0.0, 8.0), sides, rng.uniform(0, 1), None, (0.0, 0.0, 1.0) if abs(unit(end - start)[2]) < 0.9 else (1.0, 0.0, 0.0), True)


def pierced(low, high, holes):
    spans, at = [], low
    for a, b in sorted(holes):
        spans.append((at, a))
        at = b
    return [*spans, (at, high)]


def window(made, put, low, high, sill, head):
    rng = made.rng
    block = lambda a, b, y0, y1, d0, d1, slot, tone: made.hexa(
        [put(a, y0, d1), put(b, y0, d1), put(b, y0, d0), put(a, y0, d0), put(a, y1, d1), put(b, y1, d1), put(b, y1, d0), put(a, y1, d0)], tone, slot, rng.uniform(0, 8), 0.012)
    middle = (low + high) / 2
    pane = [put(low, sill, 0.02), put(high, sill, 0.02), put(high, head, 0.02), put(low, head, 0.02)]
    out = np.array(put(0, 0, 1.0)) - np.array(put(0, 0, 0.0))
    made.turned([made.vertex(p, out, (1.0, 1.0, 1.0), -2.25, 0.0) for p in pane], out)
    for a, b, slot in ((low - 0.1, low + 0.03, BASE), (high - 0.03, high + 0.1, BASE), (middle - 0.025, middle + 0.025, BASE)):
        block(a, b, sill - 0.04, head + 0.04, 0.0, 0.2 if b - a > 0.06 else 0.07, slot, wood(rng, 0.78))
    for y0, y1, over, deep in ((sill - 0.14, sill, 0.18, 0.29), (head, head + 0.13, 0.18, 0.24), ((sill + head) / 2 - 0.022, (sill + head) / 2 + 0.022, 0.0, 0.07)):
        block(low - over, high + over, y0, y1, 0.0, deep, TURNED, wood(rng, 0.78))
    wide = (high - low) / 2
    for hand, edge in ((-1, low - 0.12), (1, high + 0.12)):
        for k in range(3):
            a, b = sorted((edge + hand * wide * k / 3, edge + hand * (wide * (k + 1) / 3 - 0.012)))
            block(a, b, sill - 0.02 + rng.uniform(-0.01, 0.01), head + 0.02, 0.17, 0.205, BASE, wood(rng, 0.95))
        a, b = sorted((edge + hand * 0.02, edge + hand * (wide - 0.03)))
        for y in (sill + 0.1, head - 0.16):
            block(a, b, y, y + 0.07, 0.2, 0.235, TURNED, wood(rng, 0.8))


def guard_house(name):
    made = Part(name)
    rng = made.rng
    made.dirt = foot_soil(0.35)
    for way, axis in ((-1, "x"), (1, "x"), (-1, "z"), (1, "z")):
        long, deep = (HOUSE_X, HOUSE_Z) if axis == "x" else (HOUSE_Z, HOUSE_X)
        put = (lambda u, v, d, way=way: (u * way, v, (HOUSE_Z + d) * way)) if axis == "x" else (lambda u, v, d, way=way: ((HOUSE_X + d) * way, v, -u * way))
        at, count = -long - 0.16, max(4, round(long * 2 / 0.62))
        for i in range(count):
            step = (2 * long + 0.32) / count
            a, b, top = at + step * i + 0.012, at + step * (i + 1) - 0.012, PLINTH + (STEP / 2 if axis == "z" else 0.0) + rng.uniform(-0.03, 0.03)
            made.hexa([put(a, -0.5, 0.2), put(b, -0.5, 0.2), put(b, -0.5, -0.15), put(a, -0.5, -0.15), put(a, top, 0.15 + rng.uniform(0, 0.04)), put(b, top, 0.15 + rng.uniform(0, 0.04)), put(b, top, -0.15), put(a, top, -0.15)],
                      muted(rng, 0.8, 0.14), FRAME, rng.uniform(0, 8), 0.045, skip=("under",))
    top = PLINTH + LOG + STEP * (COURSES - 1)
    for c in range(COURSES):
        y = PLINTH + LOG + STEP * c
        for way in (-1, 1):
            holes = [SIDE_WINDOW] if way < 0 and SILL - 0.1 < y < HEAD + 0.1 else []
            for i, (a, b) in enumerate(spans := pierced(-HOUSE_X, HOUSE_X, holes)):
                log(made, (a - (0.3 + rng.uniform(-0.05, 0.05)) * (i == 0), y, way * HOUSE_Z), (b + (0.3 + rng.uniform(-0.05, 0.05)) * (i == len(spans) - 1), y, way * HOUSE_Z), LOG)
            y2 = y + STEP / 2
            holes = [] if way < 0 else [h for h, low, high in ((DOOR, 0.0, DOOR_TOP), (FRONT_WINDOW, SILL - 0.1, HEAD + 0.1)) if low < y2 < high]
            for i, (a, b) in enumerate(spans := pierced(-HOUSE_Z, HOUSE_Z, holes)):
                log(made, (way * HOUSE_X, y2, a - (0.3 + rng.uniform(-0.05, 0.05)) * (i == 0)), (way * HOUSE_X, y2, b + (0.3 + rng.uniform(-0.05, 0.05)) * (i == len(spans) - 1)), LOG)
    y = top + STEP * 1.5
    while y < EAVE + RISE - 0.35:
        half = (EAVE + RISE - 0.22 - y) / RISE * (HOUSE_Z + 0.1)
        for way in (-1, 1):
            log(made, (way * HOUSE_X, y, -half), (way * HOUSE_X, y, half), LOG)
        y += STEP
    for z, y in ((0.0, EAVE + RISE - 0.28), (HOUSE_Z * 0.55, EAVE + RISE * 0.45 - 0.2), (-HOUSE_Z * 0.55, EAVE + RISE * 0.45 - 0.2)):
        log(made, (-HOUSE_X - 0.36, y, z), (HOUSE_X + 0.36, y, z), 0.11, 7, 0.7)
    face = HOUSE_X + 0.02
    for k in range(5):
        a, b = DOOR[0] + k * 0.2 + 0.005, DOOR[0] + (k + 1) * 0.2 - 0.005
        made.box((face - 0.05, PLINTH + 0.02, a), (face + 0.03 + rng.uniform(0, 0.012), DOOR_TOP, b), wood(rng, 0.94, 0.08), BASE, rng.uniform(0, 8), 0.012)
    for z in DOOR:
        made.box((face - 0.12, PLINTH - 0.04, z - 0.1 if z < 0 else z - 0.02), (face + 0.19, DOOR_TOP + 0.02, z + 0.02 if z < 0 else z + 0.1), wood(rng, 0.76), BASE, rng.uniform(0, 8), 0.02)
    made.box((face - 0.12, DOOR_TOP, DOOR[0] - 0.24), (face + 0.24, DOOR_TOP + 0.2, DOOR[1] + 0.24), wood(rng, 0.76), TURNED, 1.4, 0.03)
    for y in (0.72, 1.75):
        made.box((face + 0.035, y, DOOR[0] + 0.02), (face + 0.058, y + 0.065, DOOR[1] - 0.2), iron_tone(rng), OUTER, 0.2, 0.008)
    made.box((face + 0.035, 1.2, DOOR[1] - 0.16), (face + 0.085, 1.36, DOOR[1] - 0.11), iron_tone(rng), OUTER, 0.4, 0.01)
    made.box((face + 0.06, -0.4, DOOR[0] - 0.22), (face + 0.72, 0.17, DOOR[1] + 0.2), muted(rng, 0.84, 0.05), FRAME, 2.0, 0.05, skip=("under",))
    made.box((face - 0.1, -0.4, DOOR[0] - 0.05), (face + 0.36, PLINTH, DOOR[1] + 0.05), muted(rng, 0.84, 0.05), FRAME, 5.0, 0.04, skip=("under",))
    window(made, lambda u, v, d: (u, v, -(HOUSE_Z + d)), *SIDE_WINDOW, SILL, HEAD)
    window(made, lambda u, v, d: (HOUSE_X + d, v, u), *FRONT_WINDOW, SILL, HEAD)
    return made


def guard_roof(name):
    made = Part(name)
    rng = made.rng
    made.dirt = lambda p: 0.1 + 0.34 * smooth((EAVE + 0.5 - p[1]) / 0.9)
    hx, down, columns, rows = HOUSE_X + 0.72, (HOUSE_Z + HANG) / HOUSE_Z, 20, 7
    flat = unit((0.0, HOUSE_Z, RISE))
    for way in (1, -1):
        grow = np.array((1.0, 1.0, way))
        hump = {(i, k): rng.uniform(-0.022, 0.022) for i in range(columns + 1) for k in range(rows + 1)}
        lip = [rng.uniform(-0.022, 0.022) for _ in range(columns + 1)]

        def at(i, k, under=False):
            x, s = -hx + 2 * hx * i / columns, k / rows * down
            s += lip[i] * (k == rows)
            sag = 0.1 * (1.0 - (x / hx) ** 2) * (1.0 - s / down)
            base = np.array((x, EAVE + RISE * (1.0 - s) - sag, HOUSE_Z * s))
            swell = 0.1 * math.sin(math.pi * min(1.0, k / rows)) + hump[i, k] - 0.12 * (k == rows)
            edge = -0.07 * (i in (0, columns)) * (k > 0)
            return (base + flat * ((THICK + swell + edge) if not under else 0.0)) * grow

        def lean(i, k):
            a, b = at(min(i + 1, columns), k) - at(max(i - 1, 0), k), at(i, min(k + 1, rows)) - at(i, max(k - 1, 0))
            n = unit(np.cross(a, b))
            n = n if n[1] > 0 else -n
            return unit(n + np.array((0.0, -0.3, 0.6 * way)) * (k == rows) + np.array((0.5 if i == columns else -0.5 if i == 0 else 0.0, 0.0, 0.0)))

        tones = [wood(rng, 0.9, 0.06) for _ in range(columns + 1)]
        grid = {(i, k): made.vertex(at(i, k), lean(i, k), [c * (0.97 + 0.03 * math.sin(3 * i + k)) for c in tones[i]], BASE, 0.0) for i in range(columns + 1) for k in range(rows + 1)}
        for i in range(columns):
            for k in range(rows):
                made.turned([grid[i, k], grid[i + 1, k], grid[i + 1, k + 1], grid[i, k + 1]], flat * grow)
            drop = np.array((0.0, -0.5, way))
            made.turned([made.vertex(p, drop, (t, t * 0.96, t * 0.86), BASE, 1.0, 0.2) for p, t in ((at(i, rows), 0.8), (at(i + 1, rows), 0.8), (at(i + 1, rows, True), 0.5), (at(i, rows, True), 0.5))], drop)
            made.turned([made.vertex(p, -flat * grow, (0.5, 0.47, 0.4), BASE, 2.0) for p in (at(i, 0, True), at(i + 1, 0, True), at(i + 1, rows, True), at(i, rows, True))], -flat * grow)
        for i, face in ((0, -1.0), (columns, 1.0)):
            for k in range(rows):
                made.turned([made.vertex(p, (face, 0.0, 0.0), (t, t * 0.96, t * 0.86), BASE, 3.0, 0.1) for p, t in ((at(i, k), 0.86), (at(i, k + 1), 0.86), (at(i, k + 1, True), 0.6), (at(i, k, True), 0.6))], np.array((face, 0.0, 0.0)))
        combs = 23
        marks = [-hx - 0.05 + (2 * hx + 0.1) * (c + (rng.uniform(-0.28, 0.28) if 0 < c < combs else 0.0)) / combs for c in range(combs + 1)]
        for c in range(combs):
            a, b = marks[c], marks[c + 1]
            line = lambda x, s, d: (np.array((x, EAVE + RISE * (1.0 - s) - 0.1 * (1.0 - min(1.0, (x / hx) ** 2)) * (1.0 - s / down), HOUSE_Z * s)) + flat * (THICK + d)) * grow
            low = 0.3 + rng.uniform(-0.05, 0.05)
            ring = [line(a, 0.0, 0.12), line(b, 0.0, 0.12), line(b, low - 0.05, 0.17), line((a + b) / 2, low, 0.17), line(a, low - 0.05, 0.17)]
            tone = wood(rng, 0.82, 0.05)
            made.turned([made.vertex(p, flat * grow, tone, BASE, 4.0) for p in ring], flat * grow)
            for p, q, s, t in ((ring[2], ring[3], line(b, low - 0.05, 0.04), line((a + b) / 2, low, 0.04)), (ring[3], ring[4], line((a + b) / 2, low, 0.04), line(a, low - 0.05, 0.04))):
                made.turned([made.vertex(v, (0.0, -0.4, way), [c * 0.6 for c in tone], BASE, 4.0) for v in (p, q, t, s)], np.array((0.0, -0.4, way)))
        for s, d in ((0.09, 0.155), (0.19, 0.18), (0.82, 0.12)):
            made.round([(line(x, s, d), 0.016, [1.0] * 4) for x in np.linspace(-hx, hx, 6)], (0.72, 0.68, 0.6), OUTER, 0.3, 4)
    made.round([((x, EAVE + RISE + THICK * 1.02 - 0.1 * (1.0 - min(1.0, (x / hx) ** 2)), 0.0), 0.17, [1.0 + rng.uniform(-0.06, 0.06) for _ in range(7)]) for x in np.linspace(-hx - 0.07, hx + 0.07, 9)], (0.84, 0.8, 0.7), BASE, 5.0, 7, 0.0, None, (0.0, 1.0, 0.0), True)
    return made


def platform(name):
    made = Part(name)
    rng, half, y = made.rng, 1.3, 0.0
    for z in (-0.8, 0.8):
        log(made, (-half - 0.35, y - 0.24, z), (half + 0.35, y - 0.24, z), 0.13, 6, 0.2)
    for i in range(10):
        x = -half + (i + 0.5) * 2 * half / 10
        log(made, (x, y - 0.04, -half + rng.uniform(-0.12, 0.05)), (x, y - 0.04, half + rng.uniform(-0.05, 0.12)), 0.128, 6, 0.22)
    posts = [(sx * (half - 0.05), sz * (half - 0.1)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for (x, z), (x2, z2) in zip(posts, posts[1:] + posts[:1], strict=True):
        log(made, (x, y - 0.3, z), (x + rng.uniform(-0.04, 0.04), y + 1.12, z), 0.07, 5, 0.18)
        for h in (0.55, 1.0):
            log(made, (x, y + h, z), (x2, y + h + rng.uniform(-0.05, 0.05), z2), 0.045, 5, 0.18)
    return made


def ladder(name):
    """The way up the elm: two spliced poles with rungs, its foot at z 0, its head LADDER_LEAN nearer the trunk at the deck's height."""
    made = Part(name)
    rng, head = made.rng, DECK_HIGH + 0.9
    at = lambda y, x: (x, y, LADDER_LEAN * y / DECK_HIGH)
    for x in (-LADDER_HALF, LADDER_HALF):
        for k in range(4):
            low, high = max(-0.3, head * k / 4 - 0.35), head * (k + 1) / 4
            log(made, at(low, x + 0.05 * (k % 2)), at(high, x + 0.05 * (k % 2)), 0.055, 5, 0.62)
    for i in range(1, round(head / 0.42)):
        y = i * 0.42 + rng.uniform(-0.03, 0.03)
        log(made, at(y, -LADDER_HALF - 0.12), at(y + rng.uniform(-0.03, 0.03), LADDER_HALF + 0.16), 0.032, 4, 0.7)
    return made


PARTS = {
    "wall-a": (wall_run, None), "wall-b": (wall_run, None), "wall-c": (wall_run, None), "corner": (corner, None),
    "gate-leaf": (leaf, None), "gate-shoulder-left": (shoulder(-1.0), None), "gate-shoulder-right": (shoulder(1.0), None),
    "guard-house": (guard_house, LOGS), "guard-roof": (guard_roof, STRAW), "guard-platform": (platform, LOGS), "guard-ladder": (ladder, LOGS),
}


def main():
    parser = argparse.ArgumentParser(description="Models the parts of Ingrove, the Beorning village: its living wall, the gate in it, the guardroom and the platform in the elm (docs/current/house-parts.md); the leaves are drawn by tools/blender/vale_green.py")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, finish or "leaves", rows, order, (PICTURE, NORMAL) if finish is None else ()))
        print("vale_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
