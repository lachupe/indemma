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
SASH_HALF = 0.5
POST_WIDE, POST_OUT, BEAM_PAST = 0.3, 0.19, 0.34
WALL_CUT = 1.14
CLAY = (0.86, 0.5, 0.36)
EARTH, BED_TALL = (0.85, 0.46, 0.7), 0.16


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
    """One home's front. Its `hewn` row holds all that differs from home to home: posts, braces, rafters' heads, beam, stones, boards, shutters and weeds."""

    def __init__(self, table, spec, level):
        self.bank = hobbit_parts.Bank(table, spec["bank"], level)
        self.spec, self.level, self.openings = spec, level, table["openings"]
        self.hewn, self.seed = spec["hewn"], spec["hewn"].get("seed", "")
        bays = spec["bank"]["front"]
        (self.doorbay,), self.panes = ([bay for bay in bays if bay[0].startswith(word)] for word in ("door", "window"))
        self.door, self.windows = self.ring_of(self.doorbay), [self.ring_of(bay) for bay in self.panes]
        self.sill = self.doorbay[2]

    def ring_of(self, bay):
        name, at, sill = bay
        shape = self.openings[name]
        return at, sill + shape["high"] - shape["half"], shape["half"]

    def rings(self, door=1.255, past=0.125):
        """The circles the wall's stones and boards keep clear of, as (centre, half, radius)."""
        return [(*self.door, door), *((*window, window[2] + past) for window in self.windows)]

    def put(self, x, y, out):
        base, way = self.bank.line(x)
        flat = base + way * (out + 0.12 * max(0.0, 1.0 - max(y, 0.0) / 0.95) ** 2)
        return np.array((flat[0], y, flat[1]))

    def reach(self):
        return self.spec["bank"]["half"] + self.spec["bank"]["bend"]

    def stony(self, x, y):
        """Whether the wall shows its stones here; between them and the timbers it is plastered."""
        rows = self.hewn["stones"]
        if abs(x) > rows["cheek"] or any(math.hypot(x - u, y - v) < size for u, v, size in rows.get("bare", [])):
            return True
        start, rise = rows["rise"]
        return y < rows["foot"] + 0.16 * math.sin(2.7 * x + 0.8) + rise * smoothstep(start, rows["cheek"], abs(x)) + sum(more for low, high, more in rows.get("heaps", []) if low < x < high)

    def seeds(self):
        lot, found, y, row = random.Random("fieldstone" + self.seed), [], -0.05, 0
        while y < self.spec["bank"]["top"] + 0.1:
            tall = lot.uniform(0.2, 0.27) if y > 0.35 else 0.31
            x = -self.reach() - 0.1 + (row % 2) * 0.16
            while x < self.reach() + 0.1:
                wide = (0.4 if abs(x) > self.hewn["stones"]["cheek"] + 0.5 or y < 0.3 else 0.31) * lot.uniform(0.75, 1.3)
                found.append((x + wide / 2 + lot.uniform(-0.04, 0.04), y + tall / 2 + lot.uniform(-0.07, 0.07)))
                x += wide
            y, row = y + tall, row + 1
        return np.array(found)

    def stones(self):
        """The fieldstones: large and standing out at both cheeks, where they run back under the turf, smaller towards the middle."""
        lot, seeds, made = random.Random("laid stones" + self.seed), self.seeds(), []
        squeeze, near, half = np.array((1.0, 1.35)), self.level == NEAR, self.spec["bank"]["half"]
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
            for cx, cy, wide, ring in self.rings():
                away = np.array((x - cx, y - cy))
                far = float(np.linalg.norm(away))
                if far < wide + 0.9:
                    cell = [] if far < ring - 0.06 else clipped(cell, np.array((cx, cy)) + away / far * ring, -away / far)
            fall = (self.bank.top(x + 0.05) - self.bank.top(x - 0.05)) / 0.1
            cell = clipped(cell, np.array((0.0, -0.16)), np.array((0.0, -1.0))) if cell else []
            cell = clipped(cell, np.array((x, self.bank.top(x) - 0.06)), np.array((-fall, 1.0))) if cell else []
            if len(cell) < 3 or area(cell) < 0.016:
                continue
            cheek = smoothstep(half - 0.05, half + 0.95, abs(x))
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
        left, right = self.hewn["stones"]["far_cheeks"]
        for low, high in ((-self.reach() + 0.05, left), (right, self.reach() - 0.05)):
            stone = Solid("trim", smooth=50.0)
            rings = []
            for x in np.linspace(low, high, 5):
                top = self.bank.top(x) - 0.05
                rings.append([stone.at(self.put(x, y, out), np.ones(3) * shade) for y, out, shade in ((-0.2, 0.09, 0.7), (top * 0.5, 0.09, 0.85), (top, 0.08, 0.7), (top, -0.08, 0.6), (-0.2, -0.08, 0.6))])
            made.append(stone.loft(rings))
        for low, high, top in self.hewn["stones"]["far_feet"]:
            made.append(slab([(low, -0.2), (high, -0.2), (high, top), (low, top)], ((0.0, -0.05, 0.7), (0.0, 0.07, 0.85)), "trim", put=self.put))
        return made

    def timbers(self):
        """The posts on their stone pads, a bowed beam they carry, the braces between and heads of rafters that reach out to the turf's lip."""
        near, far = self.level == NEAR, self.level == FAR
        lot, body, made = random.Random("hewn" + self.seed), (chamfered if near else plain), []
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
        posts, (tall, out) = self.hewn["posts"], self.hewn["beam"]
        for k, (x, lean) in enumerate(posts):
            top = self.bank.top(x + lean) - 0.2
            heights = np.linspace(0.3, top, 5 if near else 2)
            sway = [0.02 * math.sin(3.0 * y + k) if near else 0.0 for y in heights]
            wood([(x + s + lean * (y - 0.3) / (top - 0.3), y) for s, y in zip(sway, heights, strict=True)], body(POST_WIDE, -0.06, POST_OUT), 1.3 * k, size=np.linspace(1.12, 0.94, len(heights)))
        low, high = posts[0][0] - BEAM_PAST, posts[-1][0] + BEAM_PAST
        along = np.linspace(low, high, {NEAR: 15, MIDDLE: 8, FAR: 6}[self.level])
        wood([(x, self.bank.top(x) - 0.235) for x in along], body(tall, -0.06, out), 3.1)
        if not far:
            for k, ((x, y), (u, v)) in enumerate(self.hewn["braces"]):
                wood([(x, y), ((x + u) / 2 - 0.02 * np.sign(x), (y + v) / 2), (u, v)], body(0.15, -0.05, 0.13), 4.4 + 0.8 * k, 0.92)
        for k, (x, drop) in enumerate(self.hewn["heads"] if not far else ()):
            solid, (_, way) = Hewn(), self.bank.line(x)
            centre, side = self.bank.top(x) - drop, np.array((way[1], 0.0, -way[0]))
            stations = [(self.put(x, centre, out), side, (0.0, 1.0, 0.0), size) for out, size in ((0.05, 1.0), (0.375, 1.0), (0.4, 0.86))[:: 1 if near else 2]]
            half = 0.165
            made.append(solid.member(stations, ((-half, -half), (half, -half), (half, half), (-half, half)), [0.8, 1.0, 0.95][:: 1 if near else 2], 6.0 + k))
        return [*made, *(self.carving() if near else []), *([] if far else self.shutters()), *self.boards()]

    def carving(self):
        """A row of lozenges cut proud of the beam, at the places the home names."""
        made, (tall, out) = [], self.hewn["beam"]
        for k, x in enumerate(self.hewn.get("carved", [])):
            solid, _ = Hewn(), self.bank.line(x)
            fall, stations = (self.bank.top(x + 0.05) - self.bank.top(x - 0.05)) / 0.1, []
            for along, size in ((-0.15, 0.06), (0.0, 1.0), (0.15, 0.06)):
                _, way = self.bank.line(x + along)
                side = np.array((way[1], 0.0, -way[0]))
                run = np.array((1.0, fall)) / math.hypot(1.0, fall)
                stations.append((self.put(x + along, self.bank.top(x) - 0.235 + fall * along, 0.0), side * run[1] - np.array((0.0, run[0], 0.0)), np.array((way[0], 0.0, way[1])), size))
            made.append(solid.member(stations, plain(0.62 * tall, out - 0.03, out + 0.045), (0.55, 1.0, 0.55), 9.0 + 0.7 * k))
        return made

    def shutters(self):
        """Board shutters on the wall beside a window, each hung from one corner and sagging as far as its row says."""
        made, near = [], self.level == NEAR
        for number, side, sag in self.hewn.get("shutters", []):
            cx, cy, half = self.windows[number]
            turn, hinge = math.radians(sag) * side, np.array((cx + side * (half + 0.15), cy + half * 0.9))
            def spot(a, b, turn=turn, hinge=hinge, side=side):
                return hinge + (side * a * math.cos(turn) + b * math.sin(turn), side * a * math.sin(turn) - b * math.cos(turn))
            long, lot = 1.8 * half, random.Random(f"shutter {number}")
            for k in range(3 if near else 1):
                wide = 0.16 if near else 0.5
                at, tone = (k + 0.5) * (wide + 0.01), lot.uniform(0.8, 1.0)
                ends = [(*spot(at, b), 0.0) for b in (lot.uniform(-0.02, 0.02) if near else 0.0, long)]
                run = (np.array(ends[1]) - ends[0]) / np.linalg.norm(np.array(ends[1]) - ends[0])
                made.append(Hewn().member([(p, (-run[1], run[0], 0.0), (0.0, 0.0, 1.0), 1.0) for p in ends], plain(wide, 0.1, 0.14), (tone, tone * 0.94), 11.0 + k))
            for b in (0.16 * long, 0.8 * long) if near else ():
                ends = [(*spot(a, b), 0.0) for a in (0.02, 0.48)]
                run = (np.array(ends[1]) - ends[0]) / np.linalg.norm(np.array(ends[1]) - ends[0])
                made.append(Hewn().member([(p, (-run[1], run[0], 0.0), (0.0, 0.0, 1.0), 1.0) for p in ends], plain(0.08, 0.135, 0.17), (0.85, 0.85), 12.0 + b))
        return made

    def boards(self):
        """Upright boards over the stretches of wall the home names, as (from, to, foot), cut round the door and the windows."""
        made, lot = [], random.Random("boards" + self.seed)
        for low, high, foot in self.hewn.get("boards", []):
            marks = np.linspace(low, high, max(1, round((high - low) / {NEAR: 0.2, MIDDLE: 0.4, FAR: 0.55}[self.level])) + 1)
            for k, (left, right) in enumerate(pairwise(marks)):
                tone, out = lot.uniform(0.72, 1.0), 0.05 + lot.uniform(0.0, 0.025)
                xs = np.linspace(left + 0.006, right - 0.006, 3 if self.level == NEAR else 2)
                for down, up in self.gaps(xs, foot):
                    board, rings = Hewn(smooth=30.0), []
                    line = [*((x, y) for x, y in zip(xs, down, strict=True)), *((x, y) for x, y in reversed(list(zip(xs, up, strict=True))))]
                    for z, light in ((-0.05, 0.6), (out, 1.0)):
                        ring = []
                        for x, y in line:
                            _, way = self.bank.line(x)
                            v = board.at(self.put(x, y, z), np.ones(3) * tone * light)
                            board.grain[v] = (y + 1.7 * k, x + 0.61 * k, z, np.array((way[1], 0.0, -way[0])), np.array((way[0], 0.0, way[1])))
                            ring.append(v)
                        rings.append(ring)
                    hearts = [board.grain[ring[0]] for ring in rings]
                    made.append(board.closed(rings, hearts))
        return made

    def beds(self):
        """Boards on edge round each garden bed before the front, as (from, to, near, far); far off the earth alone stands for a bed."""
        made = []
        for k, (low, high, near, far) in enumerate(self.hewn.get("beds", []) if self.level != FAR else []):
            for one, two, out in (((low, near), (high, near), (0.0, 1.0)), ((low, far), (high, far), (0.0, 1.0)), ((low, near), (low, far), (1.0, 0.0)), ((high, near), (high, far), (1.0, 0.0))):
                board = Hewn()
                ends = [((x, BED_TALL / 2, z), (0.0, 1.0, 0.0), (out[0], 0.0, out[1]), 1.0) for x, z in (one, two)]
                made.append(board.member(ends, plain(BED_TALL + 0.16, -0.025, 0.025), (0.8, 0.95), 1.3 * k + out[0]))
        return made

    def gaps(self, xs, foot):
        """The pieces of a board over the places `xs` that the openings leave, as (lower edge, upper edge)."""
        pieces = [(np.full(len(xs), foot), np.array([self.bank.top(x) - 0.2 for x in xs]))]
        for cx, cy, _, ring in self.rings(1.2, 0.09):
            if min(abs(x - cx) for x in xs) < ring:
                reach = np.sqrt(np.maximum(0.0, ring ** 2 - (xs - cx) ** 2))
                pieces = [piece for down, up in pieces for piece in ((down, np.minimum(up, cy - reach)), (np.maximum(down, cy + reach), up))]
        return [(down, up) for down, up in pieces if (up - down).min() > 0.06]

    def pads(self):
        """The boulders the posts stand on."""
        made = []
        big = self.hewn.get("pads", 1.0)
        for k, (x, _) in enumerate(self.hewn["posts"]):
            lot = random.Random(f"pad {k}{self.seed}")
            line = [(-0.3, -0.2), (0.29, -0.2), (0.31, 0.12), (0.24, 0.31), (-0.2, 0.33), (-0.31, 0.16)]
            stone, tone, rings = stone_body(), stone_tone(lot) * 0.97, []
            for share, out, light in ((1.0, -0.05, 0.6), (1.0, 0.2, 0.85), (0.8, 0.27, 1.0)) if self.level == NEAR else ((1.0, -0.05, 0.6), (0.9, 0.26, 1.0)):
                rings.append([stone.at(self.put(x + u * share * big, v * share * big if v > 0.0 else v, out * big if out > 0.0 else out), tone * light) for u, v in line])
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

    def light(self, number):
        """One window: a turned ring in the wall, its cross and a sill of wood."""
        near, (cx, cy, half) = self.level == NEAR, self.windows[number]
        section = [(r + (half - SASH_HALF), z) for r, z in (SASH if near else tuple(SASH[k] for k in (0, 2, 3, 4, 5)))]
        made = self.hoop(self.windows[number], section, None, *((6, 4) if near else (2, 6)), f"window ring {number}" if number else "window ring")
        inside = half - 0.045
        for (ax, ay), slide in (((1.0, 0.0), 1.1), ((0.0, 1.0), 2.7)):
            bar, across = Hewn(), (0.0, 1.0, 0.0) if ax else (1.0, 0.0, 0.0)
            ends = [((cx + ax * s, cy + ay * s, 0.0), across, (0.0, 0.0, 1.0), 1.0) for s in (-inside, inside)]
            made.append(bar.member(ends, plain(0.05, -0.235, -0.15 if ax else -0.155), (0.95, 0.95), slide))
        sill, low, wide = Hewn(), cy - half - 0.16, half + 0.02
        ends = [((cx + s, low, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), 1.0) for s in (-wide, 0.0, wide)]
        return [*made, sill.member(ends, (chamfered if near else plain)(0.11, -0.05, 0.24), (0.95, 1.0, 0.92), 8.1)]

    def far_window(self, number):
        """Dark ground for a window's ring far off, where no hole is cut."""
        solid, (cx, cy, half) = Solid("accent", smooth=20.0), self.windows[number]
        rings = [[solid.at((cx + half * math.cos(t), cy + half * math.sin(t), z), np.array(hobbit_parts.GLASS_FAR)) for t in np.linspace(0.0, math.tau, 10, endpoint=False)] for z in (-0.06, 0.012)]
        return [solid.loft(rings)]

    def chimney(self, x, z, low, high):
        """A short stack of fieldstones laid in uneven courses, a broad capping stone and, unless the home has lost it, one clay pot."""
        near, far = self.level == NEAR, self.level == FAR
        lot, made = random.Random("chimney" + self.seed), []
        put = lambda a, b, y: (x + a, y, z + b)
        square = lambda a, b: [(-a, -b), (a, -b), (a, b), (-a, b)]
        if far:
            made.append(slab(square(0.33, 0.3), ((0.0, low, 0.8), (0.04, high, 0.85)), "trim", put=put))
        else:
            made.append(slab(square(0.27, 0.24), ((0.0, low, 0.3), (0.0, high - 0.02, 0.3)), "trim", put=put))
            count = max(5, round((high - low) / 0.32)) if near else max(3, round((high - low) / 0.43))
            marks = np.linspace(low, high, count + 1)
            marks[1:-1] += [lot.uniform(-0.05, 0.05) for _ in marks[1:-1]]
            for row, (foot, head) in enumerate(pairwise(marks)):
                made += self.course(x, z, (foot, head), (0.37 - 0.012 * row, 0.34 - 0.012 * row), 1 if row % 2 else -1, lot)
        cap = [(u + lot.uniform(-0.02, 0.02), v + lot.uniform(-0.02, 0.02)) for u, v in (worn(square(0.42, 0.39), 0.12) if near else square(0.42, 0.39))]
        rings = ((0.05, high - 0.015, 0.6), (0.0, high + 0.03, 0.9), (0.015, high + 0.09, 1.0), (0.08, high + 0.12, 0.95)) if near else ((0.0, high - 0.01, 0.75), (0.03, high + 0.12, 1.0))
        made.append(slab(cap, rings, "trim", put=put))
        if not self.hewn.get("pot", True):
            return made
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
        bank, (name, at, _), panes = self.spec["bank"], self.doorbay, range(len(self.windows))
        cut = {**self.openings, name: {"kind": "circle", "half": WALL_CUT, "high": 2 * WALL_CUT}}
        bays = [[name, at, self.door[1] - WALL_CUT], *(self.panes if self.level != FAR else ())]
        wall = hobbit_parts.Bank({"openings": cut}, {**bank, "front": bays}, self.level).build()
        made = [wall, *(self.blockwork() if self.level == FAR else [*self.stones(), self.bank.floor()]), *self.timbers(), *self.pads(), *self.doorway(), *(solid for number in panes for solid in self.light(number)), *self.step(), *self.beds()]
        for x, z, low, high in self.spec["flue"]:
            made += self.chimney(x, z, low, high)
        return made + [solid for number in panes if self.level == FAR for solid in self.far_window(number)]


def weeds(table, spec, level):
    """Tufts of long grass at the foot of the front, one for each (place along it, way out) the home names."""
    front, spots = Front(table, spec, level), []
    for x, out in front.hewn.get("weeds", []) if level == NEAR else []:
        _, way = front.bank.line(x)
        spots.append((tuple(front.put(x, 0.0, out)), (way[0], 0.0, way[1])))
    return hobbit_parts.blades("weeds" + front.seed, spots)


def soil(table, spec, level):
    """The earth of the garden beds before the front, with leaves in straight rows on it."""
    front, made = Front(table, spec, level), []
    for number, (low, high, near, far) in enumerate(front.hewn.get("beds", [])):
        corners = [(low + 0.03, near + 0.03), (high - 0.03, near + 0.03), (high - 0.03, far - 0.03), (low + 0.03, far - 0.03)]
        body = Solid("body", smooth=20.0)
        middle = ((low + high) / 2, (near + far) / 2)
        body.loft([[body.at((x + (middle[0] - x) * inset, y, z + (middle[1] - z) * inset), np.array(EARTH) * light) for x, z in reversed(corners)]
                   for inset, y, light in ((0.0, -0.1, 0.7), (0.0, BED_TALL - 0.05, 0.8), (0.12, BED_TALL + 0.03, 1.0))])
        made.append(body)
        if level == NEAR:
            lines = np.linspace(near, far, max(1, round((far - near) / 0.36)) * 2 + 1)[1::2]
            steps = np.linspace(low, high, max(1, round((high - low) / 0.26)) * 2 + 1)[1::2]
            made += hobbit_parts.blades(f"bed {number}{front.seed}", [((x, BED_TALL, z), (0.0, 0.0, 1.0)) for z in lines for x in steps])
    return made


def walls(table, spec, level):
    return Front(table, spec, level).build()


def leaf(spec, seed=""):
    """A round leaf of boards with a gap between each two, two iron straps from its hinge and a brass knob in its middle."""
    lot, made = random.Random("timber leaf" + seed), []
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


def two_faced_leaf(spec, seed=""):
    """The same leaf with its boards, irons and knob on both faces, the second knob flatter, one flat body between them; both pairs of irons start at the one hinge."""
    made = []
    for side in (1.0, -1.0):
        solids = leaf(spec, seed + str(side))
        flat = next(k for k, solid in enumerate(solids) if solid.surface == "body" and not isinstance(solid, Hewn))
        middle = solids.pop(flat)
        if side < 0.0:
            solids[-1].points = [(x, y, 0.067 + (z - 0.067) * 0.4) for x, y, z in solids[-1].points]
        for solid in solids:
            floor = 0.0 if isinstance(solid, Hewn) else -math.inf
            solid.points = [(x, y, side * max(z, floor)) for x, y, z in solid.points]
            solid.faces = [face[::int(side)] for face in solid.faces]
            if isinstance(solid, Hewn):
                solid.grain = {v: (*held[:3], *((across, up, side * out) for across, up, out in held[3:])) for v, held in solid.grain.items()}
        made += solids
    middle.points = [(x, y, math.copysign(0.035, z)) for x, y, z in middle.points]
    return [*made, middle]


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
