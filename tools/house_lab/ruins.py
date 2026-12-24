from __future__ import annotations

import math
from dataclasses import replace

from tools.house_lab import rough
from tools.house_lab.rough import mixed
from tools.house_lab.rough_houses import DEEP, SEAM, SIDES, Body, Build, Hole, broken_roof, roofed_end

OPPOSITE = {"south": "north", "north": "south", "east": "west", "west": "east"}
WALL_DEEP = 0.62
EAVE = 2.7
RISE = 0.72
PEAK = 5.05
COURSE = 0.3
CORNER_HEIGHTS = (3.8, 3.0, 1.9, 1.3)
RUN_HEIGHTS = (3.3, 2.8, 2.3, 1.8, 1.3)
FLOOR_CREST = 0.95
BURNT = ("35302b", "443a31", "2f2b27", "5a4a3a")
SOOT = "2c2824"
SLAB = "9a948a"
WINDOW = (1.05, 1.0, 2.05)
STACK_BELOW = -0.4


def ruin(name: str, body: Body, material: str, colour: str, roofed: bool) -> list[dict]:
    body = replace(body, holes={side: [Hole(h.at, WINDOW[0], WINDOW[1], WINDOW[2], False, False) if not h.door else h for h in held] for side, held in body.holes.items()})
    return Ruin(name, body, material, colour, roofed).rows()


class Ruin:
    def __init__(self, name: str, body: Body, material: str, colour: str, roofed: bool) -> None:
        self.body, self.material, self.colour, self.roofed = body, material, colour, roofed
        self.build = Build(name, body, high=3.5)
        self.site, self.noise, self.rng = self.build.site, self.build.noise, self.build.site.rng
        self.kept, self.end = (body.along * 0.28 if roofed else -99.0), roofed_end(body)
        ways = [(side, hole) for side in SIDES for hole in body.holes[side] if hole.door]
        self.standing = [way for i, way in enumerate(ways) if way[1].leaf or i == len(ways) - 1]
        self.gable = self.gable_side()
        self.hand = self.rng.choice((-1, 1))
        self.corner = self.corner_heights()
        self.hearth, self.at = self.hearth_place()
        self.windows = self.picked_windows()
        self.line = {side: self.profile(side) for side in SIDES}

    def a_of(self, side: str, t: float) -> float:
        length, hand, lengthwise = self.body.wall(side)
        return t if lengthwise else hand * self.body.along

    def doors_on(self, side: str) -> list[Hole]:
        return [h for h in self.body.holes[side] if h.door]

    def gable_side(self) -> str:
        ends = [side for side in SIDES if not self.body.wall(side)[2]]
        if self.roofed:
            ends = [side for side in ends if self.body.wall(side)[1] * self.end > 0] or ends
        free = [side for side in ends if not self.doors_on(side)] or ends
        return free[self.rng.randrange(len(free))]

    def corner_heights(self) -> dict[tuple[int, int], float]:
        keys = [(sx, sz) for sx in (-1, 1) for sz in (-1, 1)]
        heights = list(CORNER_HEIGHTS)
        self.rng.shuffle(heights)
        return dict(zip(keys, heights, strict=True))

    def corner_of(self, side: str, t: float) -> tuple[int, int]:
        x, _, z = self.body.on(side, t, 0.0)
        return (1 if x > 0 else -1), (1 if z > 0 else -1)

    def hearth_place(self) -> tuple[str, float]:
        door = self.standing[0][0] if self.standing else "south"
        sides = [OPPOSITE[door]] + [s for s in SIDES if s not in (door, OPPOSITE[door], self.gable)] + [self.gable]
        side = next((s for s in sides if not self.doors_on(s)), sides[0])
        length = self.body.wall(side)[0]
        shift = [0.0, 1.3, -1.3, 2.6, -2.6, 3.4, -3.4]
        if self.roofed and self.body.wall(side)[2]:
            shift = [-self.end * self.body.along * 0.45 + d for d in (0.0, 1.0, -1.0)]
        free = [t for t in shift if abs(t) < length - 1.6 and all(abs(h.at - t) > h.wide / 2 + 1.9 for h in self.body.holes[side])]
        return side, (free or [0.0])[0]

    def picked_windows(self) -> set[tuple[str, float]]:
        found = [(side, h.at) for side in SIDES if side != self.hearth for h in self.body.holes[side] if not h.door]
        self.rng.shuffle(found)
        return set(found[:3])

    def hole_of(self, side: str, at: float) -> Hole:
        return next(h for h in self.body.holes[side] if h.at == at and not h.door)

    def profile(self, side: str):
        body, rng = self.body, self.rng
        length = body.wall(side)[0]
        doors = [h for s, h in self.standing if s == side]
        if side == self.gable:
            hand = self.hand

            def gable(t: float) -> float:
                shoulder = EAVE + RISE * (length - abs(t))
                broken = PEAK - 1.25 * max(0.0, t * hand - 0.3) + 0.3 * self.noise.at(t * 1.1 + 4, 8)
                return min(shoulder, broken)

            base = gable
        else:
            cuts, tries = [], 0
            want = rng.choice((2, 3))
            while len(cuts) < want and tries < 40:
                tries += 1
                t = rng.uniform(-0.62, 0.62) * length
                if all(abs(t - c) > 2.2 for c in cuts) and all(abs(h.at - t) > h.wide / 2 + 1.0 for h in body.holes[side]):
                    cuts.append(t)
            cuts.sort()
            heights = []
            for i in range(len(cuts) + 1):
                pool = [h for h in RUN_HEIGHTS if not heights or abs(h - heights[-1]) > 0.55]
                heights.append(rng.choice(pool))
            if side == self.hearth:
                heights = [max(h, 2.3) for h in heights]
            widths = [0.5 + 0.28 * abs(heights[i] - heights[i + 1]) for i in range(len(cuts))]

            def base(t: float, cuts=cuts, heights=heights, widths=widths) -> float:
                high = heights[0]
                for c, w, nxt in zip(cuts, widths, heights[1:], strict=True):
                    high = mixed(high, nxt, rough.eased((t - c) / w + 0.5))
                return high

        def crest(t: float) -> float:
            high = base(t) + 0.14 * self.noise.at(t * 2.3 + 13 * SIDES.index(side), 3)
            lift = max(0.0, 1.0 - (length - abs(t)) / 0.95)
            high = max(high, mixed(high, self.corner[self.corner_of(side, math.copysign(length, t))], rough.eased(lift)))
            if side == self.hearth:
                near = abs(t - self.at)
                high = max(high, 3.35 - 0.75 * max(0.0, near - 1.2)) if near < 4.0 else high
            for h in self.body.holes[side]:
                near = abs(t - h.at) - h.wide / 2
                if h.door and (side, h) not in self.standing:
                    high = mixed(0.6 + 0.3 * self.noise.at(t * 2, 55), high, rough.eased(near / 1.3))
                elif h.door:
                    top = h.high + 0.62
                    high = max(high, top + 0.15 * self.noise.at(t * 3, 77) - 1.15 * max(0.0, near - 0.5)) if near < 1.8 else high
                elif (side, h.at) in self.windows:
                    top = h.high + 0.5
                    high = max(high, top - 1.0 * max(0.0, near - 0.5)) if near < 1.6 else high
                elif near < 0.25:
                    high = min(high, 1.7)
            if self.a_of(side, t) * self.end < self.kept:
                high = mixed(self.build.high, max(high, 2.0), rough.eased((self.a_of(side, t) * self.end - self.kept + 0.9) / 0.9))
            limit = (PEAK + 0.4) if side == self.gable else 4.2
            return max(FLOOR_CREST if not any(h.door and (side, h) not in self.standing and abs(t - h.at) < h.wide / 2 + 1.3 for h in self.body.holes[side]) else 0.4,
                       min(limit if not self.roofed else self.build.high, high)) + SEAM * SIDES.index(side)

        return crest

    def block(self, name: str, side: str, t0: float, t1: float, y0: tuple[float, float], y1: tuple[float, float], outer: float, inner: float, material: str = "", colour: str = "",
              part: str = "wall") -> None:
        body = self.body
        ends = [[body.on(side, t, y0[k], outer), body.on(side, t, y1[k], outer), body.on(side, t, y1[k], inner), body.on(side, t, y0[k], inner)] for k, t in enumerate((t0, t1))]
        self.site.prism(name, part, *ends, material or self.material, colour or self.colour, leans=False)

    def rows(self) -> list[dict]:
        body, build, site, rng = self.body, self.build, self.site, self.rng
        for side in SIDES:
            crest = self.line[side]
            build.strip(side, "rubble", "", lambda t: -DEEP, lambda t: 0.3, 0.05, deep=WALL_DEEP + 0.07, proud=0.08, part="plinth")
            build.strip(side, self.material, self.colour, lambda t: 0.3, crest, 0.045, deep=WALL_DEEP, step=0.46)
            self.capping(side, crest)
            for door_side, hole in self.standing:
                if door_side == side:
                    self.jambs(side, hole, crest)
            for at in [h.at for h in body.holes[side] if not h.door and (side, h.at) in self.windows]:
                self.window(side, self.hole_of(side, at), crest)
        self.stack()
        self.fallen()
        if self.roofed:
            broken_roof(build, self.kept)
        self.timbers()
        self.floor()
        self.grass()
        build.ground(0.9)
        return site.rows

    def capping(self, side: str, crest) -> None:
        body, site, rng = self.body, self.site, self.rng
        length = body.wall(side)[0]
        t = -length + 0.1
        while t < length - 0.2:
            size = rng.uniform(0.5, 0.9)
            t1 = min(length, t + size)
            ya, yb = crest(t), crest(t1)
            span = [h for h in body.holes[side] if abs(h.at - (t + t1) / 2) < h.wide / 2 + size / 2]
            live = all(min(ya, yb) > h.high + 0.15 for h in span) and not any(h.door and (side, h) not in self.standing for h in span)
            if live and max(ya, yb) < (self.build.high - 0.1 if self.roofed else 9.0) and rng.random() > 0.1:
                tall = rng.uniform(0.2, 0.34)
                out, inn = rng.uniform(0.07, 0.14), -WALL_DEEP - rng.uniform(0.05, 0.12)
                self.block(f"cap/{side}", side, t, t1, (ya - 0.04, yb - 0.04), (ya + tall + rng.uniform(-0.05, 0.05), yb + tall + rng.uniform(-0.05, 0.05)), out, inn)
                if rng.random() < 0.35:
                    self.block(f"moss/{side}", side, t + 0.05, t1 - 0.05, (ya + tall - 0.03, yb + tall - 0.03), (ya + tall + 0.07, yb + tall + 0.07), out - 0.02, inn + 0.1, "earth", rough.MOSS, "bank")
                if rng.random() < 0.3:
                    site.tuft(body.on(side, (t + t1) / 2, (ya + yb) / 2 + tall + 0.05, -0.3 + rng.uniform(-0.12, 0.12)), rng.uniform(0.2, 0.4))
            t += size * rng.uniform(0.95, 1.05)

    def jambs(self, side: str, hole: Hole, crest) -> None:
        body, site = self.body, self.site
        for s in (-1, 1):
            y = 0.0
            while y < hole.high - 0.05:
                tall = min(site.rng.uniform(0.38, 0.62), hole.high - y)
                reach = site.rng.uniform(0.26, 0.5)
                ends = [[body.on(side, hole.at + s * (hole.wide / 2 + d), h, o) for h, o in ((y, 0.09), (y + tall - 0.02, 0.09), (y + tall - 0.02, -WALL_DEEP - 0.05), (y, -WALL_DEEP - 0.05))] for d in (-SEAM, reach)]
                site.prism(f"jamb/{side}", "wall", *ends, self.material, self.colour)
                y += tall
        reach = hole.wide / 2 + 0.42
        ends = [[body.on(side, hole.at + d, hole.high + h, o) for h, o in ((0.0, 0.11), (0.42 + 0.04 * d, 0.1), (0.42 + 0.04 * d, -WALL_DEEP - 0.05), (0.0, -WALL_DEEP - 0.05))] for d in (-reach, reach)]
        site.prism(f"lintel/{side}", "wall", *ends, self.material, self.colour)

    def window(self, side: str, hole: Hole, crest) -> None:
        reach = hole.wide / 2 + 0.22
        self.block(f"sill/{side}", side, hole.at - reach, hole.at + reach, (hole.low - 0.16, hole.low - 0.16), (hole.low, hole.low + 0.02), 0.16, -WALL_DEEP - 0.06)
        self.block(f"head/{side}", side, hole.at - reach, hole.at + reach, (hole.high, hole.high), (hole.high + 0.26, hole.high + 0.24), 0.12, -WALL_DEEP - 0.06)
        for s in (-1, 1):
            self.block(f"reveal/{side}", side, hole.at + s * (hole.wide / 2 - 0.04), hole.at + s * (hole.wide / 2 + 0.16), (hole.low, hole.low), (hole.high, hole.high), 0.1, -WALL_DEEP - 0.04)

    def stack(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        side, c = self.hearth, self.at
        inner = -WALL_DEEP
        rise = (4.7 + 0.25 * rng.uniform(-1, 1), 4.1 + 0.25 * rng.uniform(-1, 1))
        left, right = (rise[0], rise[1]) if rng.random() < 0.5 else (rise[1], rise[0])
        shoulder = 2.9
        self.block("stack", side, c - 0.98, c + 0.98, (STACK_BELOW, STACK_BELOW), (shoulder, shoulder), 0.74, 0.0, part="chimney")
        self.block("stack", side, c - 0.7, c + 0.7, (shoulder - 0.04, shoulder - 0.04), (left, right), 0.62, 0.0, part="chimney")
        for s in (-1, 1):
            self.block("flue", side, c + s * 0.58, c + s * 0.7, (shoulder, shoulder), (left - 0.25 if s < 0 else right - 0.25,) * 2, 0.64, 0.0, part="chimney")
        self.block("stack/cap", side, c - 0.8, c + 0.8, (min(left, right) - 0.02, min(left, right) - 0.02), (left + 0.14, right + 0.14), 0.7, -0.08, part="chimney")
        top = (3.15 + 0.25 * rng.uniform(-1, 1), 2.55 + 0.25 * rng.uniform(-1, 1))
        breast = inner - 0.66
        opening = 0.66
        self.block("breast", side, c - 1.2, c - opening, (0.0, 0.0), (top[0] - 0.4, top[0]), inner, breast, part="chimney")
        self.block("breast", side, c + opening, c + 1.2, (0.0, 0.0), (top[1], top[1] - 0.45), inner, breast, part="chimney")
        self.block("breast", side, c - opening - 0.01, c + opening + 0.01, (1.3, 1.3), (1.62, 1.62), inner, breast, part="chimney")
        self.block("breast", side, c - 1.2, c + 1.2, (1.62, 1.62), (top[0] - 0.2, top[1] - 0.2), inner, breast + 0.08, part="chimney")
        self.block("soot", side, c - opening, c + opening, (0.1, 0.1), (1.3, 1.3), inner - 0.01, inner - 0.05, "stone", SOOT, part="chimney")
        self.block("hearth", side, c - 1.05, c + 1.05, (0.0, 0.0), (0.11, 0.11), inner - 0.3, inner - 1.9, "rock", SLAB, part="rubble")
        site.pole("mantel", body.on(side, c - 0.92, 1.45, breast - 0.02), body.on(side, c + 0.92, 1.45, breast - 0.02), 0.11, 0.1, BURNT[0], sides=5, leans=False)
        for _ in range(7):
            site.stone("stack/fall", body.on(side, c + rng.uniform(-1.9, 1.9), 0.1, rng.uniform(0.5, 1.5)), (rng.uniform(0.3, 0.6), rng.uniform(0.2, 0.4), rng.uniform(0.3, 0.55)))
        for _ in range(7):
            site.stone("breast/fall", body.on(side, c + rng.uniform(-1.8, 1.8), 0.1, inner - rng.uniform(1.0, 2.4)), (rng.uniform(0.28, 0.55), rng.uniform(0.2, 0.36), rng.uniform(0.28, 0.5)))

    def inside(self, spot: tuple[float, float, float], slack: float) -> bool:
        body = self.body
        a, c = (spot[2], spot[0]) if body.turned else (spot[0], spot[2])
        return abs(a) < body.along - slack and abs(c) < body.across - slack

    def free(self, spot: tuple[float, float, float], slack: float) -> bool:
        for side, held in self.body.holes.items():
            out = self.body.outward(side)
            for hole in held:
                if not hole.door:
                    continue
                step = self.body.on(side, hole.at, 0.0)
                across = abs((spot[0] - step[0]) * out[2]) + abs((spot[2] - step[2]) * out[0])
                ahead = abs((spot[0] - step[0]) * out[0]) + abs((spot[2] - step[2]) * out[2])
                if across < hole.wide / 2 + slack and ahead < 2.8:
                    return False
        return True

    def fallen(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        for side in SIDES:
            crest = self.line[side]
            length = body.wall(side)[0]
            for _ in range(5):
                t = rng.uniform(-0.88, 0.88) * length
                if rng.random() > (crest(t) - 0.8) / 2.6:
                    continue
                for within in (True, False):
                    for _ in range(9 if within else 4):
                        apart = abs(rng.gauss(0, 0.85))
                        along, size = rng.gauss(0, 0.9), max(0.18, rng.uniform(0.3, 0.7) - 0.14 * apart)
                        spot = body.on(side, t + along, max(0.0, (0.5 if within else 0.22) - 0.3 * apart - 0.1 * abs(along)) * rng.uniform(0.4, 1.0) + size * 0.16,
                                       -0.85 - apart if within else 0.35 + apart * 0.6)
                        if self.free(spot, 0.35):
                            site.stone("heap", spot, (size, size * rng.uniform(0.5, 0.8), size * rng.uniform(0.7, 1.1)))
                    if within and rng.random() < 0.7:
                        spot = body.on(side, t + rng.uniform(-0.7, 0.7), 0.0, -0.9 - rng.uniform(0.2, 1.2))
                        if self.free(spot, 0.4):
                            site.stone("heap/moss", (spot[0], 0.24, spot[2]), (rng.uniform(0.8, 1.3), 0.2, rng.uniform(0.7, 1.1)), "earth", rough.MOSS)
                if self.free(body.on(side, t, 0.0, -1.0), 1.0):
                    site.stone("heap/earth", body.on(side, t, 0.02, -0.95), (2.0, 0.45, 1.5), "earth", rough.BANK)
            for _ in range(6):
                t = rng.uniform(-0.9, 0.9) * length
                spot = body.on(side, t, 0.0, rng.choice((-1, 1)) * rng.uniform(0.4, 1.4) + 0.3)
                if self.free(spot, 0.6):
                    self.dressed(spot, rng.uniform(0.45, 0.8))

    def dressed(self, at: tuple[float, float, float], wide: float) -> None:
        site, rng = self.site, self.rng
        yaw, tilt = rng.uniform(0, math.pi), rng.uniform(-0.12, 0.12)
        tall, deep = wide * rng.uniform(0.4, 0.6), wide * rng.uniform(0.6, 0.9)
        corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        ring = []
        for y in (0.0, tall):
            ring.append([(at[0] + math.cos(yaw) * sx * wide / 2 - math.sin(yaw) * sz * deep / 2, at[1] + y + tilt * sx * wide / 2,
                          at[2] + math.sin(yaw) * sx * wide / 2 + math.cos(yaw) * sz * deep / 2) for sx, sz in corners])
        site.prism("block", "rubble", *ring, "stone", self.colour, leans=False)

    def timbers(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        made = 0
        for _ in range(80):
            if made == 6:
                break
            side = rng.choice([s for s in SIDES if s != self.hearth] or SIDES)
            length = body.wall(side)[0]
            t = rng.uniform(-0.8, 0.8) * length
            high = self.line[side](t)
            if high < 2.3 or high > 4.4 or any(abs(h.at - t) < h.wide / 2 + 0.8 for h in body.holes[side]):
                continue
            reach = rng.uniform(1.7, 3.0)
            slide = rng.uniform(-0.9, 0.9)
            top = body.on(side, t, high - 0.12, -0.3)
            foot = body.on(side, t + slide, 0.14, -0.3 - reach)
            if not (self.inside(foot, 0.5) and self.free(foot, 0.7)):
                continue
            thick = rng.uniform(0.1, 0.17)
            site.pole("timber/lean", top, foot, thick, thick * 0.85, rng.choice(BURNT), sides=5, leans=False)
            made += 1
        gable = self.gable
        length = body.wall(gable)[0]
        hand = self.hand
        for d in (0.85, 1.9):
            t0, t1 = hand * -(length - 0.7), hand * rng.uniform(0.0, 0.8)
            line = lambda t, drop=0.1: EAVE + RISE * (length - abs(t)) - drop
            a = body.on(gable, t0, line(t0), -0.3 - d)
            m = body.on(gable, t1, min(line(t1), PEAK - 0.15), -0.3 - d)
            if self.line[gable](t1) > line(t1) - 0.3:
                site.pole("timber/rafter", a, m, 0.09, 0.08, BURNT[1], sides=5, leans=False)
        top = self.line[gable](0.0) - 0.25
        apex = body.on(gable, 0.0, top, -0.3)
        end = body.on(gable, 0.2, top - 0.9, -0.3 - 2.6)
        if top > PEAK - 1.2:
            site.pole("timber/ridge", apex, end, 0.13, 0.11, BURNT[0], sides=5, leans=False)
        for _ in range(4):
            a = rng.uniform(-0.55, 0.55) * body.along
            c = rng.uniform(-0.5, 0.5) * body.across
            turn, size = rng.uniform(0, math.tau), rng.uniform(1.4, 2.3)
            p, q = body.put(a - math.cos(turn) * size, 0.12, c - math.sin(turn) * size), body.put(a + math.cos(turn) * size, rng.uniform(0.28, 0.6), c + math.sin(turn) * size)
            if self.inside(p, 0.9) and self.inside(q, 0.9) and self.free(p, 0.6) and self.free(q, 0.6) and math.dist((p[0], p[2]), self.hearth_spot()) > 1.8:
                thick = rng.uniform(0.09, 0.15)
                site.pole("timber/fallen", p, q, thick, thick * 0.9, rng.choice(BURNT), sides=5, leans=False)

    def hearth_spot(self) -> tuple[float, float]:
        spot = self.body.on(self.hearth, self.at, 0.0, -1.2)
        return spot[0], spot[2]

    def floor(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        for _ in range(26):
            a, c = rng.uniform(-0.8, 0.8) * body.along, rng.uniform(-0.8, 0.8) * body.across
            spot = body.put(a, 0.0, c)
            if not self.free(spot, 0.4):
                continue
            wide, deep = rng.uniform(0.7, 1.1), rng.uniform(0.55, 0.9)
            yaw = rng.choice((0.0, math.pi / 2)) + rng.uniform(-0.12, 0.12)
            ring = [[(spot[0] + math.cos(yaw) * sx * wide / 2 - math.sin(yaw) * sz * deep / 2, y, spot[2] + math.sin(yaw) * sx * wide / 2 + math.cos(yaw) * sz * deep / 2)
                     for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (-0.02, 0.07)]
            site.prism("flag", "rubble", *ring, "rock", SLAB, leans=False)

    def grass(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        count = 24 if self.roofed else 64
        for _ in range(count):
            spot = body.put(rng.uniform(-0.93, 0.93) * body.along, 0.0, rng.uniform(-0.93, 0.93) * body.across)
            if self.free(spot, 0.2) and math.dist((spot[0], spot[2]), self.hearth_spot()) > 1.1:
                site.tuft(spot, rng.uniform(0.18, 0.46))
