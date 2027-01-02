"""A hobbit hill's front of fieldstone, plaster and hewn timber: every stone, post and board is a shape of its own, in the project's shared materials."""
from __future__ import annotations

import math
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import hobbit_parts
from tools.house_lab.hobbit_parts import FAR, MIDDLE, NEAR, Solid, slab, smoothstep

RING = ((1.27, -0.05), (1.285, 0.18), (1.25, 0.235), (1.205, 0.235), (1.165, 0.04), (1.06, 0.0), (1.055, -0.76), (1.13, -0.76))
SASH = ((0.64, -0.05), (0.64, 0.11), (0.60, 0.145), (0.53, 0.145), (0.475, 0.06), (0.45, -0.3), (0.55, -0.3))
POSTS = (-2.5, 2.42)
POST_WIDE, POST_OUT, BEAM_TALL, BEAM_OUT = 0.3, 0.19, 0.27, 0.235
WALL_CUT = 1.14
CLAY = (0.86, 0.5, 0.36)


class Hewn(Solid):
    """A body of swept members whose picture runs along each of them, as the grain of a beam does."""

    def __init__(self, surface="accent", smooth=32.0):
        super().__init__(surface, smooth=smooth)
        self.grain = {}

    def member(self, stations, section, tones, slide=0.0, caps=True):
        """Sweeps `section`, (across, out) pairs, past `stations`, (place, across, out, size) each; one tone a station."""
        gone, rings, before, hearts = slide, [], None, []
        mid = np.mean(section, axis=0)
        for (place, across, out, size), tone in zip(stations, tones, strict=True):
            place, across, out = (np.array(v, float) for v in (place, across, out))
            gone += 0.0 if before is None else float(np.linalg.norm(place - before))
            before, ring = place, []
            for a, b in section:
                v = self.at(place + across * a * size + out * b, np.ones(3) * tone)
                self.grain[v] = (gone, a * size + slide * 0.37, b + slide * 0.61, across, out)
                ring.append(v)
            rings.append(ring)
            hearts.append((gone, mid[0] * size + slide * 0.37, mid[1] + slide * 0.61, across, out))
        return self.closed(rings, hearts, caps)

    def closed(self, rings, hearts, caps=True):
        known = len(self.points)
        self.loft(rings, caps=caps)
        self.grain |= dict(zip(range(known, len(self.points)), (hearts[0], hearts[-1]), strict=False))
        return self

    def rows(self):
        rows, order = super().rows()
        held = {point: self.grain[v] for v, point in enumerate(self.points) if v in self.grain}
        for row in rows:
            gone, a, b, across, out = held[tuple(row[:3].tolist())]
            n = row[3:6]
            sides = abs(float(n @ across)), abs(float(n @ out))
            row[10:12] = (b, a) if max(sides) < 0.5 else (gone, b) if sides[0] > sides[1] else (gone, a)
        return rows, order


def stone_body():
    return Solid("trim", smooth=38.0)


def chamfered(wide, back, front, cut=0.03):
    return ((-wide / 2, back), (-wide / 2, front - cut), (-wide / 2 + cut, front), (wide / 2 - cut, front), (wide / 2, front - cut), (wide / 2, back))


def plain(wide, back, front):
    return ((-wide / 2, back), (-wide / 2, front), (wide / 2, front), (wide / 2, back))


def stone_tone(lot):
    warm, light = lot.uniform(-1.0, 1.0), lot.uniform(0.66, 1.08)
    return np.minimum(np.array((1.0 + 0.09 * warm, 1.0, 0.93 - 0.11 * warm)) * light, 1.0)


def clipped(cell, point, way):
    """The part of a flat convex cell on the far side of a line from `way`."""
    made, side = [], [(np.array(p) - point) @ way for p in cell]
    for k, p in enumerate(cell):
        n = (k + 1) % len(cell)
        if side[k] <= 0.0:
            made.append(p)
        if (side[k] < 0.0 < side[n]) or (side[n] < 0.0 < side[k]):
            made.append(tuple(np.array(p) + (np.array(cell[n]) - np.array(p)) * side[k] / (side[k] - side[n])))
    return made


def worn(cell, share=0.24, least=0.05):
    """A cell with its corners taken off."""
    made = []
    for k, p in enumerate(cell):
        a, b = np.array(p), np.array(cell[(k + 1) % len(cell)])
        if np.linalg.norm(b - a) < least:
            made.append(tuple((a + b) / 2))
        else:
            made += [tuple(a + (b - a) * share), tuple(a + (b - a) * (1.0 - share))]
    return made


def area(cell):
    points = np.array(cell)
    x, y = points[:, 0], points[:, 1]
    return 0.5 * abs(float(x @ np.roll(y, -1) - y @ np.roll(x, -1)))


class Front:
    def __init__(self, table, spec, level):
        self.bank = hobbit_parts.Bank(table, spec["bank"], level)
        self.spec, self.level, self.openings = spec, level, table["openings"]
        bays = {name.split("-", maxsplit=1)[0]: (name, at, sill) for name, at, sill in spec["bank"]["front"]}
        self.door, self.window = ((at, sill + self.openings[name]["high"] - self.openings[name]["half"], self.openings[name]["half"]) for name, at, sill in (bays["door"], bays["window"]))
        self.sill = bays["door"][2]

    def put(self, x, y, out):
        base, way = self.bank.line(x)
        flat = base + way * (out + 0.12 * max(0.0, 1.0 - max(y, 0.0) / 0.95) ** 2)
        return np.array((flat[0], y, flat[1]))

    def reach(self):
        return self.spec["bank"]["half"] + self.spec["bank"]["bend"]

    def stony(self, x, y):
        """Whether the wall shows its stones here; between them and the timbers it is plastered."""
        if abs(x) > 2.1:
            return True
        edge = 0.62 + 0.16 * math.sin(2.7 * x + 0.8) + 0.9 * smoothstep(1.45, 2.1, abs(x)) + (0.55 if 0.22 < x < 0.8 else 0.0)
        return y < edge

    def seeds(self):
        lot, found, y, row = random.Random("fieldstone"), [], -0.05, 0
        while y < self.spec["bank"]["top"] + 0.1:
            tall = lot.uniform(0.2, 0.27) if y > 0.35 else 0.31
            x = -self.reach() - 0.1 + (row % 2) * 0.16
            while x < self.reach() + 0.1:
                wide = (0.4 if abs(x) > 2.6 or y < 0.3 else 0.31) * lot.uniform(0.75, 1.3)
                found.append((x + wide / 2 + lot.uniform(-0.04, 0.04), y + tall / 2 + lot.uniform(-0.07, 0.07)))
                x += wide
            y, row = y + tall, row + 1
        return np.array(found)

    def stones(self):
        """The fieldstones: large and standing out at both cheeks, where they run back under the turf, smaller towards the middle."""
        lot, seeds, made = random.Random("laid stones"), self.seeds(), []
        squeeze, near = np.array((1.0, 1.35)), self.level == NEAR
        for seed in seeds:
            tone, deep, gap = stone_tone(lot), lot.random(), lot.uniform(0.012, 0.022)
            sly = [lot.uniform(0.7, 1.0) for _ in range(3)]
            x, y = seed
            if not self.stony(x, y) or y > self.bank.top(x) - 0.02 or abs(x) > self.reach() - 0.2:
                continue
            cell = [(x - 0.45, y - 0.4), (x + 0.45, y - 0.4), (x + 0.45, y + 0.4), (x - 0.45, y + 0.4)]
            beside = seeds[np.argsort((((seeds - seed) * squeeze) ** 2).sum(1))[1:15]]
            for other in beside:
                way = (other - seed) * squeeze ** 2
                size = np.linalg.norm(way)
                cell = clipped(cell, (seed + other) / 2 - way / size * gap, way / size)
            for (cx, cy, half), ring in ((self.door, 1.255), (self.window, 0.625)):
                away = np.array((x - cx, y - cy))
                far = float(np.linalg.norm(away))
                if far < half + 0.9:
                    cell = [] if far < ring - 0.06 else clipped(cell, np.array((cx, cy)) + away / far * ring, -away / far)
            fall = (self.bank.top(x + 0.05) - self.bank.top(x - 0.05)) / 0.1
            cell = clipped(cell, np.array((0.0, -0.16)), np.array((0.0, -1.0))) if cell else []
            cell = clipped(cell, np.array((x, self.bank.top(x) - 0.06)), np.array((-fall, 1.0))) if cell else []
            if len(cell) < 3 or area(cell) < 0.016:
                continue
            cheek = smoothstep(2.3, 3.3, abs(x))
            proud = (0.045 + 0.05 * deep + cheek * (0.05 + 0.06 * deep)) * smoothstep(self.reach(), self.reach() - 0.75, abs(x)) + 0.012
            if near:
                cell = worn(cell)
            middle = np.mean(cell, axis=0)
            stone, shade = stone_body(), 1.0 - 0.28 * smoothstep(self.bank.top(x) - 0.55, self.bank.top(x) - 0.1, y)
            rings = ((1.0, -0.045, 0.55), (1.0, proud * 0.55, 0.8), (0.8, proud, 1.0)) if near else ((1.0, -0.045, 0.7), (0.9, proud, 1.0))
            lofted = []
            for share, out, light in rings:
                ring = []
                for i, p in enumerate(cell):
                    q = middle + (np.array(p) - middle) * share
                    tilt = (sly[i * 3 // len(cell)] if share < 1.0 else 1.0)
                    green = smoothstep(0.35, -0.05, q[1]) * 0.5
                    ring.append(stone.at(self.put(q[0], q[1], out * tilt), (tone * (1.0 - green) + tone * hobbit_parts.MOSSY * green) * light * shade))
                lofted.append(ring)
            made.append(stone.loft(lofted))
        return made

    def blockwork(self):
        """What is left of the stones far off: a sheet over each cheek and one along the foot."""
        made = []
        for low, high in ((-self.reach() + 0.05, -2.1), (2.05, self.reach() - 0.05)):
            stone = Solid("trim", smooth=50.0)
            rings = []
            for x in np.linspace(low, high, 5):
                top = self.bank.top(x) - 0.05
                rings.append([stone.at(self.put(x, y, out), np.ones(3) * shade) for y, out, shade in ((-0.2, 0.09, 0.7), (top * 0.5, 0.09, 0.85), (top, 0.08, 0.7), (top, -0.08, 0.6), (-0.2, -0.08, 0.6))])
            made.append(stone.loft(rings))
        for low, high in ((0.24, 2.05),):
            made.append(slab([(low, -0.2), (high, -0.2), (high, 0.6), (low, 0.6)], ((0.0, -0.05, 0.7), (0.0, 0.07, 0.85)), "trim", put=self.put))
        return made

    def timbers(self):
        """Two posts on stone pads, a bowed beam they carry, a brace to each and three heads of rafters that reach out to the turf's lip."""
        near, far = self.level == NEAR, self.level == FAR
        lot, body, made = random.Random("hewn"), (chamfered if near else plain), []
        def wood(points, section, slide, shade=1.0, size=None):
            solid, stations = Hewn(), []
            for k, (x, y) in enumerate(points):
                a, b = (np.array(points[max(k - 1, 0)]), np.array(points[min(k + 1, len(points) - 1)]))
                run = (b - a) / np.linalg.norm(b - a)
                _, way = self.bank.line(x)
                side = np.array((way[1], 0.0, -way[0]))
                wide = (1.0 if size is None else size[k]) * (1.0 + (lot.uniform(-0.05, 0.05) if near else 0.0))
                stations.append((self.put(x, y, 0.0), side * run[1] - np.array((0.0, run[0], 0.0)), np.array((way[0], 0.0, way[1])), wide))
            tones = [shade * (lot.uniform(0.9, 1.0) if near else 0.95) for _ in points]
            made.append(solid.member(stations, section, tones, slide))
        for k, x in enumerate(POSTS):
            top = self.bank.top(x) - 0.2
            heights = np.linspace(0.3, top, 5 if near else 2)
            sway = [0.02 * math.sin(3.0 * y + k) if near else 0.0 for y in heights]
            wood([(x + s, y) for s, y in zip(sway, heights, strict=True)], body(POST_WIDE, -0.06, POST_OUT), 1.3 * k, size=np.linspace(1.12, 0.94, len(heights)))
        low, high = POSTS[0] - 0.34, POSTS[1] + 0.34
        along = np.linspace(low, high, {NEAR: 15, MIDDLE: 8, FAR: 6}[self.level])
        wood([(x, self.bank.top(x) - 0.235) for x in along], body(BEAM_TALL, -0.06, BEAM_OUT), 3.1)
        if not far:
            for (x, y), (u, v), slide in (((POSTS[0] + 0.1, 1.72), (-1.98, 2.3), 4.4), ((POSTS[1] - 0.1, 1.5), (1.86, 2.28), 5.2)):
                wood([(x, y), ((x + u) / 2 - 0.02 * np.sign(x), (y + v) / 2), (u, v)], body(0.15, -0.05, 0.13), slide, 0.92)
        for k, x in enumerate((POSTS[0], 0.0, POSTS[1]) if not far else ()):
            solid, (_, way) = Hewn(), self.bank.line(x)
            centre, side = self.bank.top(x) - (0.3 if k == 1 else 0.24), np.array((way[1], 0.0, -way[0]))
            stations = [(self.put(x, centre, out), side, (0.0, 1.0, 0.0), size) for out, size in ((0.05, 1.0), (0.375, 1.0), (0.4, 0.86))[:: 1 if near else 2]]
            half = 0.165
            made.append(solid.member(stations, ((-half, -half), (half, -half), (half, half), (-half, half)), [0.8, 1.0, 0.95][:: 1 if near else 2], 6.0 + k))
        return made

    def pads(self):
        """The two boulders the posts stand on."""
        made = []
        for k, x in enumerate(POSTS):
            lot = random.Random(f"pad {k}")
            line = [(-0.3, -0.2), (0.29, -0.2), (0.31, 0.12), (0.24, 0.31), (-0.2, 0.33), (-0.31, 0.16)]
            stone, tone, rings = stone_body(), stone_tone(lot) * 0.97, []
            for share, out, light in ((1.0, -0.05, 0.6), (1.0, 0.2, 0.85), (0.8, 0.27, 1.0)) if self.level == NEAR else ((1.0, -0.05, 0.6), (0.9, 0.26, 1.0)):
                rings.append([stone.at(self.put(x + u * share, v * share if v > 0.0 else v, out), tone * light) for u, v in line])
            made.append(stone.loft(rings))
        return made

    def hoop(self, about, section, low, staves, count, seed, surface="accent"):
        """Bent staves round an opening, from the angle `low` past its foot up and round."""
        lot, made, (cx, cy, _) = random.Random(seed), [], about
        whole = math.tau if low is None else math.pi - 2.0 * low
        start = -math.pi / 2 if low is None else low
        for k in range(staves):
            solid, tone = Hewn(surface), lot.uniform(0.86, 1.0)
            stations = []
            for t in np.linspace(start + whole * k / staves, start + whole * (k + 1) / staves, count):
                way = np.array((math.cos(t), math.sin(t), 0.0))
                stations.append(((cx, cy, 0.0), way, (0.0, 0.0, 1.0), 1.0))
            made.append(self.bent(solid, stations, section, tone, 2.3 * k))
        return made

    def bent(self, solid, stations, section, tone, slide):
        rings, hearts, mid = [], [], np.mean(section, axis=0)
        turns = np.unwrap([math.atan2(way[1], way[0]) for _, way, _, _ in stations])
        for (place, way, out, _), turn in zip(stations, turns, strict=True):
            place, out, ring, gone = np.array(place), np.array(out), [], slide + turn * mid[0]
            for a, b in section:
                v = solid.at(place + way * a + out * b, np.ones(3) * tone * (0.55 if b < -0.2 else 1.0))
                solid.grain[v] = (gone, a + slide, b + slide, way, out)
                ring.append(v)
            rings.append(ring)
            hearts.append((gone, mid[0] + slide, mid[1] + slide, way, out))
        return solid.closed(rings, hearts)

    def doorway(self):
        near = self.level == NEAR
        section = RING if near else tuple(RING[k] for k in (0, 2, 3, 4, 5, 6))
        low = -math.asin(min(1.0, (self.door[1] - 0.02) / 1.15))
        made = self.hoop(self.door, section, low, *((9, 4) if near else (2, 7) if self.level == MIDDLE else (1, 13)), "door ring")
        block = Hewn()
        rows = ((-0.76, 0.0), (0.28, 0.0), (0.31, 0.025)) if near else ((-0.76, 0.0), (0.3, 0.0))
        half, top = 0.55, self.sill + 0.003
        stations = [((self.door[0] + x, 0.0, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 1.0) for x in (-half, 0.0, half)]
        section = ((rows[0][0], -0.12), *((z, top - cut) for z, cut in rows), (rows[-1][0], -0.12))
        return [*made, block.member(stations, section, (0.92, 1.0, 0.94), 7.7)]

    def light(self):
        """The one window: a turned ring in the wall, its cross and a sill of wood."""
        near, (cx, cy, half) = self.level == NEAR, self.window
        section = SASH if near else tuple(SASH[k] for k in (0, 2, 3, 4, 5))
        made = self.hoop(self.window, section, None, *((6, 4) if near else (2, 6)), "window ring")
        inside = half - 0.045
        for (ax, ay), slide in (((1.0, 0.0), 1.1), ((0.0, 1.0), 2.7)):
            bar, across = Hewn(), (0.0, 1.0, 0.0) if ax else (1.0, 0.0, 0.0)
            ends = [((cx + ax * s, cy + ay * s, 0.0), across, (0.0, 0.0, 1.0), 1.0) for s in (-inside, inside)]
            made.append(bar.member(ends, plain(0.05, -0.235, -0.15 if ax else -0.155), (0.95, 0.95), slide))
        sill, low = Hewn(), cy - half - 0.16
        ends = [((cx + s, low, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), 1.0) for s in (-0.52, 0.0, 0.52)]
        return [*made, sill.member(ends, (chamfered if near else plain)(0.11, -0.05, 0.24), (0.95, 1.0, 0.92), 8.1)]

    def far_window(self):
        """Dark ground for the window's ring far off, where no hole is cut."""
        solid, (cx, cy, half) = Solid("accent", smooth=20.0), self.window
        rings = [[solid.at((cx + half * math.cos(t), cy + half * math.sin(t), z), np.array(hobbit_parts.GLASS_FAR)) for t in np.linspace(0.0, math.tau, 10, endpoint=False)] for z in (-0.06, 0.012)]
        return [solid.loft(rings)]

    def chimney(self, x, z, low, high):
        """A short stack of fieldstones laid in uneven courses, a broad capping stone and one clay pot."""
        near, far = self.level == NEAR, self.level == FAR
        lot, made = random.Random("chimney"), []
        put = lambda a, b, y: (x + a, y, z + b)
        square = lambda a, b: [(-a, -b), (a, -b), (a, b), (-a, b)]
        if far:
            made.append(slab(square(0.33, 0.3), ((0.0, low, 0.8), (0.04, high, 0.85)), "trim", put=put))
        else:
            made.append(slab(square(0.27, 0.24), ((0.0, low, 0.3), (0.0, high - 0.02, 0.3)), "trim", put=put))
            count = 5 if near else 3
            marks = np.linspace(low, high, count + 1)
            marks[1:-1] += [lot.uniform(-0.05, 0.05) for _ in marks[1:-1]]
            for row, (foot, head) in enumerate(pairwise(marks)):
                made += self.course(x, z, (foot, head), (0.37 - 0.012 * row, 0.34 - 0.012 * row), 1 if row % 2 else -1, lot)
        cap = [(u + lot.uniform(-0.02, 0.02), v + lot.uniform(-0.02, 0.02)) for u, v in (worn(square(0.42, 0.39), 0.12) if near else square(0.42, 0.39))]
        rings = ((0.05, high - 0.015, 0.6), (0.0, high + 0.03, 0.9), (0.015, high + 0.09, 1.0), (0.08, high + 0.12, 0.95)) if near else ((0.0, high - 0.01, 0.75), (0.03, high + 0.12, 1.0))
        made.append(slab(cap, rings, "trim", put=put))
        pot, sides = Solid("body", smooth=55.0), {NEAR: 10, MIDDLE: 6, FAR: 4}[self.level]
        line = ((0.15, 0.1, 0.7), (0.155, 0.17, 0.95), (0.125, 0.36, 1.0), (0.15, 0.39, 1.0), (0.15, 0.44, 0.95), (0.105, 0.44, 0.5), (0.1, 0.2, 0.12)) if near else ((0.15, 0.1, 0.85), (0.13, 0.44, 1.0), *(() if far else ((0.1, 0.3, 0.15),)))
        made.append(pot.loft([[pot.at((x + r * math.cos(t), high + y, z - r * math.sin(t)), np.array(CLAY) * shade) for t in np.linspace(0.0, math.tau, sides, endpoint=False)] for r, y, shade in line]))
        return made

    def course(self, x, z, marks, half, hand, lot):
        """One course of the stack: a long stone to each side, or two, each standing out a little differently."""
        (foot, head), near, thick, made = marks, self.level == NEAR, 0.17, []
        for side in range(4):
            reach, off = half if side % 2 == 0 else half[::-1]
            joint = lot.uniform(-0.12, 0.08)
            spans = [(-reach, joint), (joint, reach - thick)] if near and (side + (hand > 0)) % 2 else [(-reach, reach - thick)]
            for start, stop in spans:
                proud = lot.uniform(-0.01, 0.03)
                line = [(start, off + proud), (stop, off + proud), (stop, off - thick), (start, off - thick)]
                if near:
                    line = [(u + lot.uniform(-0.01, 0.01), v + lot.uniform(-0.012, 0.012)) for u, v in line]
                    line = [(line[0][0], line[0][1] - 0.06), (line[0][0] + 0.05, line[0][1]), (line[1][0] - 0.04, line[1][1]), (line[1][0], line[1][1] - 0.04), *line[2:]]
                block, tone, middle, rings = stone_body(), stone_tone(lot), np.mean(line, axis=0), []
                deep = (head - foot) * 0.24
                for y, inset, light in ((foot + 0.004, 0.045, 0.6), (foot + deep, 0.0, 0.9), (head - deep, 0.0, 1.0), (head - 0.004, 0.045, 0.9)) if near else ((foot, 0.0, 0.8), (head, 0.01, 1.0)):
                    ring = []
                    for p in line:
                        u, v = np.array(p) + (middle - p) / max(float(np.linalg.norm(middle - p)), 1e-6) * inset
                        du, dv = hobbit_parts.turned(u * hand, v, side * math.pi / 2)
                        ring.append(block.at((x + du, y, z + dv), tone * light))
                    rings.append(ring)
                made.append(block.loft(rings))
        return made

    def step(self):
        """One broad flat stone before the threshold."""
        lot = random.Random("step")
        count = {NEAR: 9, MIDDLE: 5, FAR: 4}[self.level]
        line = [(-0.86, 0.1), *((-0.86 * math.cos(t) * lot.uniform(0.95, 1.04), 0.1 - 0.72 * math.sin(t) ** 0.7 * lot.uniform(0.94, 1.04)) for t in np.linspace(0.0, math.pi, count + 2)[1:-1]), (0.86, 0.1)]
        stone, top, tone = stone_body(), self.sill - 0.035, np.array((1.0, 0.99, 0.95)) * 0.92
        rings = []
        for share, y, light in ((1.0, -0.2, 0.6), (1.0, top - 0.03, 0.85), (0.96, top, 1.0)):
            rings.append([stone.at((self.door[0] + u * share, y, 0.24 - (v - 0.1) * share), tone * light) for u, v in line])
        return [stone.loft(rings)]

    def build(self):
        bank, (name, at, _) = self.spec["bank"], self.spec["bank"]["front"][0]
        cut = {**self.openings, name: {"kind": "circle", "half": WALL_CUT, "high": 2 * WALL_CUT}}
        bays = [[name, at, self.door[1] - WALL_CUT], *(bank["front"][1:] if self.level != FAR else ())]
        wall = hobbit_parts.Bank({"openings": cut}, {**bank, "front": bays}, self.level).build()
        made = [wall, *(self.blockwork() if self.level == FAR else [*self.stones(), self.bank.floor()]), *self.timbers(), *self.pads(), *self.doorway(), *self.light(), *self.step()]
        for x, z, low, high in self.spec["flue"]:
            made += self.chimney(x, z, low, high)
        return made + (self.far_window() if self.level == FAR else [])


def walls(table, spec, level):
    return Front(table, spec, level).build()


def leaf(spec):
    """A round leaf of boards with a gap between each two, two iron straps from its hinge and a brass knob in its middle."""
    lot, made = random.Random("timber leaf"), []
    points, _ = hobbit_parts.outline({**spec, "half": spec["half"] - 0.03, "high": spec["high"] - 0.045}, 40)
    half = spec["half"] - 0.032
    marks = np.cumsum([0.0, *(lot.uniform(0.8, 1.2) for _ in range(8))])
    marks = marks / marks[-1] * 2 * half - half
    for k, (low, high) in enumerate(pairwise(marks)):
        board, tone, proud = Hewn("body", 30.0), lot.uniform(0.78, 1.0), lot.uniform(-0.005, 0.005)
        xs = np.linspace(low + 0.005, high - 0.005, 4)
        spans = [hobbit_parts.reach_at(points, x) for x in xs]
        line = [(x, span[0]) for x, span in zip(xs, spans, strict=True)] + [(x, span[1]) for x, span in reversed(list(zip(xs, spans, strict=True)))]
        middle, rings = np.mean(line, axis=0), []
        for inset, z, light in ((0.0, -0.05, 0.6), (0.0, 0.05 + proud, 0.55), (0.014, 0.065 + proud, 1.0)):
            ring = []
            for p in line:
                x, y = np.array(p) + (middle - p) / np.linalg.norm(middle - p) * inset
                v = board.at((x, y, z), np.ones(3) * tone * light)
                board.grain[v] = (y + 1.9 * k, x + 0.83 * k, z, (1.0, 0.0, 0.0), (0.0, 0.0, 1.0))
                ring.append(v)
            rings.append(ring)
        known = len(board.points)
        board.loft(rings)
        for v in range(known, len(board.points)):
            x, y, z = board.points[v]
            board.grain[v] = (y + 1.9 * k, x + 0.83 * k, z, (1.0, 0.0, 0.0), (0.0, 0.0, 1.0))
        made.append(board)
    made.append(slab([(x * 0.985, y * 0.985) for x, y in points[::2]], ((0.0, -0.06, 0.22), (0.0, 0.035, 0.22))))
    irons = []
    for y in (-0.52, 0.52):
        span = math.sqrt(half ** 2 - y ** 2) - 0.11
        line = [(span, y - 0.055), (span, y + 0.055), (-0.1 * span, y + 0.032), (-0.55 * span, y + 0.028), (-0.66 * span, y + 0.066), (-0.8 * span, y), (-0.66 * span, y - 0.066), (-0.55 * span, y - 0.028), (-0.1 * span, y - 0.032)]
        irons.append(strap(line, 0.045, 0.084, 0.092))
        for x in (0.9 * span, 0.55 * span, 0.15 * span, -0.3 * span):
            irons.append(slab([(x + 0.02 * math.cos(t), y + 0.02 * math.sin(t)) for t in np.linspace(0.0, math.tau, 6, endpoint=False)], ((0.0, 0.08, 0.8), (0.0, 0.095, 0.95), (0.009, 0.104, 1.0)), "trim"))
    hobbit_parts.painted(irons, hobbit_parts.IRON)
    return [*made, *irons, hobbit_parts.knob(0.067)]


def strap(line, back, edge, front):
    """A flat iron, closed by a strip of faces from side to side so that it may be long and bent."""
    made, count = Solid("trim", smooth=35.0), len(line)
    rings = [[made.at((x, y, z), np.ones(3) * shade) for x, y in line] for z, shade in ((back, 0.8), (edge, 0.9))]
    middle = np.mean(line, axis=0)
    rings.append([made.at((x, y + (middle[1] - y) * 0.16, front), np.ones(3)) for x, y in line])
    made.loft(rings, caps=False)
    for ring in (rings[0], rings[-1]):
        made.face(ring[0], ring[1], ring[2], ring[8])
        made.face(ring[2], ring[3], ring[7], ring[8])
        made.face(ring[3], ring[4], ring[5], ring[6], ring[7])
    assert count == 9
    return made
