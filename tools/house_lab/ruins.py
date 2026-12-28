from __future__ import annotations

import itertools
import json
import math
import os
from dataclasses import replace

from tools.house_lab import rough
from tools.house_lab.rough import mixed
from tools.house_lab.rough_houses import BEYOND, DEEP, SEAM, SIDES, Body, Build, Hole, broken_roof, roofed_end, under_fallen

LEVELS_FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "house_kit", "detail_levels.json")
OPPOSITE = {"south": "north", "north": "south", "east": "west", "west": "east"}
WALL_DEEP = 0.62
EAVE = 2.7
RISE = 0.72
PEAK = 5.05
COURSE = 0.3
CORNER_HEIGHTS = (3.8, 3.0, 1.9, 1.3)
RUN_HEIGHTS = (3.3, 2.8, 2.3, 1.8, 1.3)
LOW_RUNS = (1.0, 1.3, 1.6)
FLOOR_CREST = 0.95
BURNT = ("35302b", "443a31", "2f2b27", "5a4a3a")
OAK = "6a5846"
SOOT = "2c2824"
WORN_OAK = "7d6c58"
SLAB = "9a948a"
WINDOW = (1.05, 1.0, 2.05)
STACK_BELOW = -0.4
SMALL_STONE = 0.45
PLASTER = "d9cfb6"
OLD_OAK = "5a4a3a"
TABLE_SIDES = 24
TABLE_AT = (0.2, -0.14)
WALKER = 0.9


def rng_share(rng) -> float:
    return rng.uniform(0.2, 0.5)


def ruin(name: str, body: Body, material: str, colour: str, roofed: bool, cottage: bool = False, fallen: tuple = ()) -> list[dict]:
    body = replace(body, holes={side: [Hole(h.at, WINDOW[0], WINDOW[1], WINDOW[2], False, False) if not h.door else h for h in held] for side, held in body.holes.items()})
    return Ruin(name, body, material, colour, roofed, cottage, fallen).rows()


class Ruin:
    def __init__(self, name: str, body: Body, material: str, colour: str, roofed: bool, cottage: bool, fallen: tuple = ()) -> None:
        self.body, self.material, self.colour, self.roofed, self.cottage = body, material, colour, roofed, cottage
        self.rubble = "rubble" if cottage else material
        self.build = Build(name, body, high=3.5)
        self.site, self.noise, self.rng = self.build.site, self.build.noise, self.build.site.rng
        self.kept, self.end = (body.along * 0.28 if roofed else -99.0), roofed_end(body)
        self.fallen = fallen
        self.kept = BEYOND if fallen else self.kept
        ways = [(side, hole) for side in SIDES for hole in body.holes[side] if hole.door]
        self.standing = [way for i, way in enumerate(ways) if way[1].leaf or i == len(ways) - 1]
        self.gable = self.gable_side()
        self.hand = self.rng.choice((-1, 1))
        self.corner = self.corner_heights()
        self.hearth, self.at = self.hearth_place() if cottage else ("", 0.0)
        self.windows = self.picked_windows()
        self.gaps = self.gap_places()
        self.line = {side: self.profile(side) for side in SIDES}
        self.tops: dict[str, list[tuple[float, float, float]]] = {side: [] for side in SIDES}
        self.edges: dict[str, list[tuple[float, float, float, float]]] = {side: [] for side in SIDES}

    def a_of(self, side: str, t: float) -> float:
        length, hand, lengthwise = self.body.wall(side)
        return t if lengthwise else hand * self.body.along

    def open_over(self, side: str, t: float) -> bool:
        _, hand, lengthwise = self.body.wall(side)
        return lengthwise and under_fallen(self.fallen, t, hand)

    def doors_on(self, side: str) -> list[Hole]:
        return [h for h in self.body.holes[side] if h.door]

    def door_side(self) -> str:
        return self.standing[0][0] if self.standing else "south"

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
        door = self.door_side()
        sides = [OPPOSITE[door]] + [s for s in SIDES if s not in (door, OPPOSITE[door], self.gable)] + [self.gable]
        side = next((s for s in sides if not self.doors_on(s)), sides[0])
        length = self.body.wall(side)[0]
        shift = [0.0, 1.3, -1.3, 2.6, -2.6, 3.4, -3.4]
        free = [t for t in shift if abs(t) < length - 1.6 and all(abs(h.at - t) > h.wide / 2 + 1.9 for h in self.body.holes[side])]
        return side, (free or [0.0])[0]

    def picked_windows(self) -> list[tuple[str, float]]:
        shut = {self.hearth} | ({self.door_side()} if self.cottage else set())
        found = [(side, h.at) for side in SIDES if side not in shut for h in self.body.holes[side] if not h.door]
        self.rng.shuffle(found)
        return found[:3]

    def gap_places(self) -> dict[str, list[tuple[float, float]]]:
        out: dict[str, list[tuple[float, float]]] = {side: [] for side in SIDES}
        for side in SIDES:
            length = self.body.wall(side)[0]
            want = 2 if self.cottage and side in (self.hearth, self.door_side()) else (1 if self.rng.random() < 0.6 else 0)
            for _ in range(want * 12):
                if len(out[side]) >= want:
                    break
                t = self.rng.uniform(-0.8, 0.8) * length
                wide = self.rng.uniform(0.9, 1.5)
                clear = all(abs(h.at - t) > h.wide / 2 + wide / 2 + 1.0 for h in self.body.holes[side])
                clear = clear and all(abs(t - u) > 3.0 for u, _ in out[side])
                clear = clear and not (side == self.hearth and abs(t - self.at) < 3.2)
                clear = clear and not (side == self.gable and abs(t) < 2.0)
                if clear:
                    out[side].append((t, wide))
        return out

    def in_gap(self, side: str, t: float) -> bool:
        return any(abs(t - u) < w / 2 for u, w in self.gaps[side])

    def wall_hole(self, side: str, at: float) -> Hole:
        return next(h for h in self.body.holes[side] if h.at == at and not h.door)

    def profile(self, side: str):
        body, rng = self.body, self.rng
        length = body.wall(side)[0]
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
            low = self.cottage and side in (self.hearth, self.door_side())
            pool = LOW_RUNS if low else RUN_HEIGHTS
            heights = []
            for _ in range(len(cuts) + 1):
                options = [h for h in pool if not heights or abs(h - heights[-1]) > 0.25]
                heights.append(rng.choice(options))
            widths = [0.4 + 0.2 * abs(heights[i] - heights[i + 1]) for i in range(len(cuts))]

            def base(t: float, cuts=cuts, heights=heights, widths=widths) -> float:
                high = heights[0]
                for c, w, nxt in zip(cuts, widths, heights[1:], strict=True):
                    high = mixed(high, nxt, rough.eased((t - c) / w + 0.5))
                return high

        def crest(t: float) -> float:
            high = base(t) + 0.14 * self.noise.at(t * 2.3 + 13 * SIDES.index(side), 3)
            lift = max(0.0, 1.0 - (length - abs(t)) / 0.95)
            stub = self.corner[self.corner_of(side, math.copysign(length, t))]
            if self.cottage and side in (self.hearth, self.door_side()):
                stub = min(stub, 1.6)
            high = max(high, mixed(high, stub, rough.eased(lift)))
            if side == self.hearth:
                near = abs(t - self.at)
                high = max(high, 2.5 - 1.1 * max(0.0, near - 1.1)) if near < 2.4 else high
            for h in self.body.holes[side]:
                near = abs(t - h.at) - h.wide / 2
                if h.door and (side, h) not in self.standing:
                    high = mixed(0.6 + 0.3 * self.noise.at(t * 2, 55), high, rough.eased(near / 1.3))
                elif h.door:
                    top = h.high + (0.5 if self.cottage else 0.62)
                    reach = 0.9 if self.cottage else 1.8
                    high = max(high, top + 0.15 * self.noise.at(t * 3, 77) - (2.2 if self.cottage else 1.4) * max(0.0, near - 0.45)) if near < reach else high
                elif (side, h.at) in self.windows:
                    top = h.high + 0.5
                    high = max(high, top - 1.0 * max(0.0, near - 0.5)) if near < 1.6 else high
                elif near < 0.25:
                    high = min(high, 1.7)
            if self.a_of(side, t) * self.end < self.kept and not self.open_over(side, t):
                high = mixed(self.build.high, max(high, 2.0), rough.eased((self.a_of(side, t) * self.end - self.kept + 0.9) / 0.9))
            limit = (PEAK + 0.4) if side == self.gable else 4.2
            open_door = any(h.door and (side, h) not in self.standing and abs(t - h.at) < h.wide / 2 + 1.3 for h in self.body.holes[side])
            return max(0.4 if open_door else FLOOR_CREST, min(limit if not self.roofed else self.build.high, high)) + SEAM * SIDES.index(side)

        return crest

    def top_of(self, side: str, t0: float, t1: float) -> float:
        rng = self.rng
        mid = (t0 + t1) / 2
        high = self.line[side](mid)
        if self.roofed and abs(high - self.build.high) < 0.07:
            return high
        if self.in_gap(side, mid):
            return rng.uniform(0.35, 0.55)
        quantised = high if self.cottage else round(high / COURSE) * COURSE + rng.choice((0.0, 0.0, 0.12, -0.12, 0.2))
        shielded = self.shielded(side, mid)
        if not shielded and rng.random() < 0.16:
            quantised = max(0.45, quantised - rng.uniform(0.3, 0.9))
        return max(0.4, quantised)

    def shielded(self, side: str, mid: float) -> bool:
        return any(abs(h.at - mid) < h.wide / 2 + 1.0 for h in self.body.holes[side]) or (side == self.hearth and abs(mid - self.at) < 2.6)

    def slope(self, side: str, t: float, end: float, top: float, prior: float | None) -> tuple[float, float]:
        rng = self.rng
        if self.in_gap(side, (t + end) / 2):
            flat = rng.uniform(0.35, 0.55)
            return flat, flat
        shut = self.shielded(side, (t + end) / 2)
        reach = 0.16 if shut else 0.3
        right = top + rng.uniform(-reach, reach)
        left = top + rng.uniform(-reach, reach) if prior is None else prior + rng.uniform(-0.1, 0.1) + (rng.choice((-1, 1)) * (0.28 if shut else 0.4) if rng.random() < 0.3 else 0.0)
        return max(0.4, left), max(0.4, right)

    def top_at(self, side: str, t: float) -> float:
        for a, b, top in self.tops[side]:
            if a <= t <= b:
                return top
        return self.line[side](t)

    def block(self, name: str, side: str, t0: float, t1: float, y0: tuple[float, float], y1: tuple[float, float], outer: float, inner: float, material: str = "", colour: str = "",
              part: str = "wall") -> None:
        body = self.body
        ends = [[body.on(side, t, y0[k], outer), body.on(side, t, y1[k], outer), body.on(side, t, y1[k], inner), body.on(side, t, y0[k], inner)] for k, t in enumerate((t0, t1))]
        self.site.prism(name, part, *ends, material or self.material, colour or self.colour, leans=False)

    def rows(self) -> list[dict]:
        build, site = self.build, self.site
        for side in SIDES:
            build.strip(side, "rubble", "", lambda t: -DEEP, lambda t: 0.3, 0.05, deep=WALL_DEEP + 0.07, proud=0.08, step=1.1, part="plinth")
            self.masonry(side)
            self.capping(side)
            if self.cottage:
                self.quoins(side)
            for door_side, hole in self.standing:
                if door_side == side:
                    self.jambs(side, hole)
            for number, (win_side, at) in enumerate(self.windows):
                if win_side == side:
                    self.window(side, self.wall_hole(side, at), number)
        if self.cottage:
            self.plaster()
            self.purlins()
            self.stump()
            self.table()
        self.fallen()
        if self.roofed:
            broken_roof(build, self.kept, self.fallen)
        self.timbers()
        self.floor()
        self.grass()
        build.ground(0.9)
        return self.levelled(site.rows)

    def masonry(self, side: str) -> None:
        body, rng = self.body, self.rng
        length = body.wall(side)[0]
        holes = body.holes[side]
        cuts = sorted({-length, length} | {h.at + s * h.wide / 2 for h in holes for s in (-1, 1)})
        for a, b in itertools.pairwise(cuts):
            if b - a < 0.02:
                continue
            hole = next((h for h in holes if h.at - h.wide / 2 < (a + b) / 2 < h.at + h.wide / 2), None)
            t = a
            prior = None
            while t < b - 0.04:
                span = rng.uniform(0.38, 0.9) if self.cottage else rng.uniform(0.5, 1.15)
                end = b if b - (t + span) < 0.4 else t + span
                top = self.top_of(side, t, end)
                self.tops[side].append((t, end, top))
                if self.cottage:
                    left, right = self.slope(side, t, end, top, prior)
                    prior = right
                    self.edges[side].append((t, end, left, right))
                else:
                    left = right = top
                spans = [(0.3, top)] if hole is None else [(0.3, min(top, hole.low)), (max(0.3, hole.high), top)]
                for foot, head in spans:
                    if head - foot < 0.05:
                        continue
                    lift = (left - top, right - top) if head == top else (0.0, 0.0)
                    near_top = min(head + lift[0], head + lift[1])
                    if self.cottage:
                        cuts_up, level = [foot], foot
                        while near_top - level > 1.0:
                            level += rng.uniform(0.45, 0.8)
                            cuts_up.append(level)
                        cuts_up.append(head)
                    else:
                        cuts_up = [foot, head] if head - foot < 1.05 else [foot, foot + round((head - foot) * rng.uniform(0.4, 0.6) / COURSE) * COURSE, head]
                    for k, (low, high) in enumerate(itertools.pairwise(cuts_up)):
                        last = k == len(cuts_up) - 2
                        self.block(f"wall/{side}", side, t, end, (low, low), (high + lift[0], high + lift[1]) if last else (high, high), rng.uniform(0.0, 0.07), -WALL_DEEP, self.rubble)
                t = end

    def ragged(self, side: str) -> None:
        body, site, rng = self.body, self.site, self.rng
        for t0, t1, left, right in self.edges[side]:
            mid = (t0 + t1) / 2
            if (left + right) / 2 < 0.9 or rng.random() > 0.24 or self.in_gap(side, mid):
                continue
            if any(abs(h.at - mid) < h.wide / 2 + (1.7 if h.door else 1.2) for h in body.holes[side]) or self.shielded(side, mid):
                continue
            wide = rng.uniform(0.22, 0.4)
            a = t0 + rng.uniform(0.0, max(0.0, t1 - t0 - wide))
            b = a + wide
            base = lambda t, left=left, right=right, t0=t0, t1=t1: left + (right - left) * (t - t0) / (t1 - t0)
            tall = rng.uniform(0.18, 0.42)
            self.block(f"cap/{side}", side, a, b, (base(a) - 0.06, base(b) - 0.06), (base(a) + tall, base(b) + tall * rng.uniform(0.4, 1.2)), rng.uniform(0.0, 0.1), -WALL_DEEP + rng.uniform(0.0, 0.2), self.rubble)
            if rng.random() < 0.3:
                site.tuft(body.on(side, (a + b) / 2, base((a + b) / 2) + tall, -0.3 + rng.uniform(-0.12, 0.12)), rng.uniform(0.2, 0.4))

    def quoins(self, side: str) -> None:
        length = self.body.wall(side)[0]
        rng = self.rng
        for end in (-1, 1):
            t = end * length
            reach = self.top_at(side, end * (length - 0.15)) - 0.12
            y, k = 0.3, 0
            while y < reach - 0.05 and k < 3:
                tall = min(rng.uniform(0.34, 0.52), reach - y)
                wide = 0.58 if k % 2 == 0 else 0.34
                self.block(f"quoin/{side}", side, t, t - end * wide, (y, y), (y + tall - 0.02,) * 2, 0.09, -WALL_DEEP + 0.05)
                y += tall
                k += 1

    def plaster(self) -> None:
        side = self.gable
        length = self.body.wall(side)[0]
        centre = self.hand * -length * rng_share(self.rng)
        for t0, t1, left, right in self.edges[side]:
            if not (centre - 1.9 < (t0 + t1) / 2 < centre + 1.9) or (left + right) / 2 < 2.4:
                continue
            if any(h.at - h.wide / 2 - 0.1 < t1 and t0 < h.at + h.wide / 2 + 0.1 for h in self.body.holes[side]):
                continue
            rng = self.rng
            self.block(f"plaster/{side}", side, t0, t1, (0.95 + rng.uniform(0.0, 0.2),) * 2, (left - rng.uniform(0.12, 0.45), right - rng.uniform(0.12, 0.45)), -WALL_DEEP + 0.02, -WALL_DEEP - 0.045, "plaster", PLASTER)

    def purlins(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        side, length = self.gable, self.body.wall(self.gable)[0]
        for k in range(3):
            t = self.hand * (-length * 0.62 + 1.5 * k) + rng.uniform(-0.2, 0.2)
            high = self.top_at(side, t)
            if high < 3.0 or any(abs(h.at - t) < h.wide / 2 + 0.5 for h in body.holes[side]):
                continue
            a = body.on(side, t, high - 0.3, -0.25)
            b = body.on(side, t + rng.uniform(-0.15, 0.15), high - 0.75 - rng.uniform(0.0, 0.5), -0.25 - rng.uniform(1.1, 2.0))
            site.pole("timber/purlin", a, b, 0.1, 0.085, OLD_OAK, sides=6, leans=False)

    def capping(self, side: str) -> None:
        if self.cottage:
            self.ragged(side)
            return
        body, site, rng = self.body, self.site, self.rng
        for t0, t1, top in self.tops[side]:
            if top < 0.8 or rng.random() > 0.42 or (self.roofed and top > self.build.high - 0.1):
                continue
            hole = [h for h in body.holes[side] if abs(h.at - (t0 + t1) / 2) < h.wide / 2 + (t1 - t0) / 2]
            if any(top <= h.high + 0.15 for h in hole):
                continue
            tall = rng.uniform(0.12, 0.3)
            a, b = t0 + rng.uniform(0.0, 0.15), t1 - rng.uniform(0.0, 0.25)
            out, inn = rng.uniform(0.04, 0.16), -WALL_DEEP - rng.uniform(0.0, 0.14)
            self.block(f"cap/{side}", side, a, b, (top - 0.03, top - 0.03), (top + tall, top + tall + rng.uniform(-0.06, 0.06)), out, inn)
            if rng.random() < 0.3:
                self.block(f"moss/{side}", side, a + 0.05, b - 0.05, (top + tall - 0.03,) * 2, (top + tall + 0.07,) * 2, out - 0.02, inn + 0.1, "earth", rough.MOSS, "bank")
            if rng.random() < 0.25:
                site.tuft(body.on(side, (a + b) / 2, top + tall + 0.05, -0.3 + rng.uniform(-0.12, 0.12)), rng.uniform(0.2, 0.4))

    def jambs(self, side: str, hole: Hole) -> None:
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

    def window(self, side: str, hole: Hole, number: int) -> None:
        reach = hole.wide / 2 + 0.22
        sill = hole.low
        cracked = self.cottage and side == "east"
        broken = cracked or (not self.cottage and number == 0)
        sillless = (self.cottage and not cracked) or (not self.cottage and number == 1)
        if not sillless:
            short = 0.35 if cracked else 0.0
            self.block(f"sill/{side}", side, hole.at - reach + short, hole.at + reach, (sill - 0.16, sill - 0.16), (sill, sill + 0.02), 0.16, -WALL_DEEP - 0.06)
        if cracked:
            self.block(f"head/{side}", side, hole.at - reach, hole.at + 0.02, (hole.high, hole.high - 0.04), (hole.high + 0.26, hole.high + 0.2), 0.12, -WALL_DEEP - 0.06)
            self.block(f"head/{side}", side, hole.at + 0.07, hole.at + reach, (hole.high - 0.12, hole.high - 0.02), (hole.high + 0.12, hole.high + 0.24), 0.12, -WALL_DEEP - 0.06)
            self.block(f"reveal/{side}", side, hole.at - hole.wide / 2 - 0.16, hole.at - hole.wide / 2 + 0.04, (hole.low, hole.low), (hole.low + 0.45, hole.low + 0.45), 0.1, -WALL_DEEP - 0.04)
            self.block(f"reveal/{side}", side, hole.at - hole.wide / 2 - 0.16, hole.at - hole.wide / 2 + 0.04, (hole.low + 0.7, hole.low + 0.7), (hole.high, hole.high), 0.1, -WALL_DEEP - 0.04)
            return
        head = (hole.at - reach, hole.at + (0.05 if broken else reach))
        self.block(f"head/{side}", side, head[0], head[1], (hole.high, hole.high - (0.1 if broken else 0.0)), (hole.high + 0.26, hole.high + (0.12 if broken else 0.24)), 0.12, -WALL_DEEP - 0.06)
        for s in (-1, 1):
            if broken and s > 0:
                continue
            self.block(f"reveal/{side}", side, hole.at + s * (hole.wide / 2 - 0.04), hole.at + s * (hole.wide / 2 + 0.16), (hole.low, hole.low), (hole.high, hole.high), 0.1, -WALL_DEEP - 0.04)

    def stump(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        side, c = self.hearth, self.at
        inner = -WALL_DEEP
        flip = self.hand
        self.block("stack", side, c - 1.1, c + 1.1, (STACK_BELOW,) * 2, (1.7, 1.7), 0.9, 0.0, part="chimney")
        self.block("stack", side, c - 0.95 * flip, c + 0.8 * flip, (1.66,) * 2, (2.75, 2.75), 0.74, 0.0, part="chimney")
        left, right = (3.95, 3.3) if flip > 0 else (3.3, 3.95)
        self.block("stack", side, c - 0.66, c + 0.66, (2.71,) * 2, (left, right), 0.6, 0.02, part="chimney")
        self.block("stack/chip", side, c - 0.66, c - 0.2, (left - 0.02,) * 2, (left + 0.28, left + 0.1), 0.52, 0.1, part="chimney")
        self.block("shoulder", side, c - 1.1, c - 0.7, (1.7,) * 2, (1.9, 1.78), 0.8, 0.1, part="chimney")
        breast = inner - 1.05
        opening = 0.66
        self.block("breast", side, c - 1.2, c - opening, (0.0, 0.0), (2.5, 2.2), inner, breast, part="chimney")
        self.block("breast", side, c + opening, c + 1.2, (0.0, 0.0), (1.05, 0.7), inner, breast, part="chimney")
        self.block("breast", side, c - opening - 0.01, c - 0.05, (1.3,) * 2, (1.62, 1.58), inner, breast, part="chimney")
        self.block("breast", side, c - 1.2, c - opening, (2.5, 2.2), (2.62, 2.28), inner - 0.04, breast + 0.1, part="chimney")
        self.block("soot", side, c - opening, c + opening, (0.1,) * 2, (1.3,) * 2, inner - 0.01, inner - 0.05, "stone", SOOT, part="chimney")
        self.block("hearth", side, c - 1.05, c + 1.05, (0.0,) * 2, (0.11,) * 2, inner - 0.3, inner - 2.3, "rock", SLAB, part="rubble")
        mantel = body.on(side, c - 0.9, 1.45, breast - 0.02), body.on(side, c - 0.05, 1.3, breast - 0.02)
        site.pole("mantel", *mantel, 0.11, 0.1, BURNT[0], sides=5, leans=False)
        site.pole("mantel/fallen", body.on(side, c + 0.2, 0.2, inner - 1.0), body.on(side, c + 0.95, 0.12, inner - 1.35), 0.11, 0.1, BURNT[1], sides=5, leans=False)
        for _ in range(8):
            site.stone("hearth/fall", body.on(side, c + rng.uniform(-1.0, 1.0), 0.1, inner - rng.uniform(0.7, 1.7)), (rng.uniform(0.22, 0.5), rng.uniform(0.15, 0.3), rng.uniform(0.2, 0.45)))
        for _ in range(8):
            site.stone("stack/fall", body.on(side, c + rng.uniform(-1.8, 1.8), 0.1, rng.uniform(0.6, 1.6)), (rng.uniform(0.3, 0.6), rng.uniform(0.2, 0.4), rng.uniform(0.3, 0.55)))

    def table(self) -> None:
        body, site = self.body, self.site
        a, c = body.along * TABLE_AT[0], body.across * TABLE_AT[1]
        spot = body.put(a, 0.0, c)
        top, radius, thick = 0.78, 0.62, 0.07
        sides = TABLE_SIDES
        tilt = 0.03
        reach = [radius * (0.8 if i in (3, 4) else 1.0) for i in range(sides)]
        ring = [[(spot[0] + reach[i] * math.cos(math.tau * i / sides), spot[1] + y + tilt * radius * math.cos(math.tau * i / sides) * 0.5, spot[2] + reach[i] * math.sin(math.tau * i / sides))
                 for i in range(sides)] for y in (top, top + thick)]
        site.prism("table/top", "log", *ring, "oak", WORN_OAK, leans=False)
        crack = [[(spot[0] + math.cos(turn) * d - math.sin(turn) * w, spot[1] + top + thick + 0.003 + tilt * radius * math.cos(turn) * 0.5, spot[2] + math.sin(turn) * d + math.cos(turn) * w)
                  for d, w in ((0.12, -0.012), (0.58, -0.02), (0.58, 0.02), (0.12, 0.012))] for turn in (math.tau * 0.19,)] * 2
        crack[1] = [(x, y + 0.004, z) for x, y, z in crack[1]]
        site.prism("table/crack", "log", *crack, "timber", SOOT, leans=False)
        site.pole("table/post", (spot[0], 0.0, spot[2]), (spot[0], top, spot[2]), 0.13, 0.11, OAK, sides=8, leans=False)
        for k in range(3):
            turn = math.tau * k / 3 + 0.4
            foot = (spot[0] + 0.45 * math.cos(turn), 0.0, spot[2] + 0.45 * math.sin(turn))
            site.pole("table/leg", foot, (spot[0], 0.22, spot[2]), 0.07, 0.07, OAK, sides=5, leans=False)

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
            length = body.wall(side)[0]
            for _ in range(4):
                t = rng.uniform(-0.88, 0.88) * length
                if rng.random() > (self.top_at(side, t) - 0.7) / 2.4:
                    continue
                for within in (True, False):
                    for _ in range((5 if within else 2) if self.cottage else (7 if within else 3)):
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
            for _ in range(4):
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
        site.prism("block", "rubble", *ring, self.rubble, self.colour, leans=False)

    def timbers(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        made = 0
        for _ in range(80):
            if made == 5:
                break
            side = rng.choice([s for s in SIDES if s != self.hearth] or SIDES)
            length = body.wall(side)[0]
            t = rng.uniform(-0.8, 0.8) * length
            high = self.top_at(side, t)
            if high < 2.3 or high > 4.4 or any(abs(h.at - t) < h.wide / 2 + 0.8 for h in body.holes[side]):
                continue
            reach = rng.uniform(1.7, 3.0)
            slide = rng.uniform(-0.9, 0.9)
            top = body.on(side, t, high - 0.12, -0.3)
            foot = body.on(side, t + slide, 0.14, -0.3 - reach)
            if not (self.inside(foot, 0.5) and self.free(foot, 0.7) and self.clear_of_table(top, foot)):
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
            if self.top_at(gable, t1) > line(t1) - 0.3:
                site.pole("timber/rafter", a, m, 0.09, 0.08, BURNT[1], sides=5, leans=False)
        top = self.top_at(gable, 0.0) - 0.25
        apex = body.on(gable, 0.0, top, -0.3)
        end = body.on(gable, 0.2, top - 0.9, -0.3 - 2.6)
        if top > PEAK - 1.2:
            site.pole("timber/ridge", apex, end, 0.13, 0.11, BURNT[0], sides=5, leans=False)
        for _ in range(4):
            a = rng.uniform(-0.55, 0.55) * body.along
            c = rng.uniform(-0.5, 0.5) * body.across
            turn, size = rng.uniform(0, math.tau), rng.uniform(1.4, 2.3)
            p, q = body.put(a - math.cos(turn) * size, 0.12, c - math.sin(turn) * size), body.put(a + math.cos(turn) * size, rng.uniform(0.28, 0.6), c + math.sin(turn) * size)
            if self.inside(p, 0.9) and self.inside(q, 0.9) and self.free(p, 0.6) and self.free(q, 0.6) and self.clear_of_table(p, q):
                thick = rng.uniform(0.09, 0.15)
                site.pole("timber/fallen", p, q, thick, thick * 0.9, rng.choice(BURNT), sides=5, leans=False)

    def spot_of(self, along: float, across: float) -> tuple[float, float]:
        spot = self.body.put(along, 0.0, across)
        return spot[0], spot[2]

    def keep_clear(self) -> list[tuple[float, float, float]]:
        out = []
        if self.cottage:
            hearth = self.body.on(self.hearth, self.at, 0.0, -1.3)
            out.append((hearth[0], hearth[2], 2.0))
            table = self.spot_of(self.body.along * TABLE_AT[0], self.body.across * TABLE_AT[1])
            out.append((table[0], table[1], 1.0))
            centre = self.spot_of(0.0, 0.0)
            out.append((centre[0], centre[1], WALKER))
        return out

    def clear_of_table(self, p: tuple, q: tuple) -> bool:
        along = [(p[0] + (q[0] - p[0]) * k / 6, p[2] + (q[2] - p[2]) * k / 6) for k in range(7)]
        return all(math.dist(at, (x, z)) > r for at in along for x, z, r in self.keep_clear())

    def floor(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        for _ in range(16):
            a, c = rng.uniform(-0.8, 0.8) * body.along, rng.uniform(-0.8, 0.8) * body.across
            spot = body.put(a, 0.0, c)
            if not self.free(spot, 0.4) or any(math.dist((spot[0], spot[2]), (x, z)) < r for x, z, r in self.keep_clear()):
                continue
            wide, deep = rng.uniform(0.7, 1.1), rng.uniform(0.55, 0.9)
            yaw = rng.choice((0.0, math.pi / 2)) + rng.uniform(-0.12, 0.12)
            ring = [[(spot[0] + math.cos(yaw) * sx * wide / 2 - math.sin(yaw) * sz * deep / 2, y, spot[2] + math.sin(yaw) * sx * wide / 2 + math.cos(yaw) * sz * deep / 2)
                     for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (-0.02, 0.07)]
            site.prism("flag", "rubble", *ring, "rock", SLAB, leans=False)

    def grass(self) -> None:
        body, site, rng = self.body, self.site, self.rng
        count = 18 if self.roofed else 48
        for _ in range(count):
            spot = body.put(rng.uniform(-0.93, 0.93) * body.along, 0.0, rng.uniform(-0.93, 0.93) * body.across)
            if self.free(spot, 0.2) and all(math.dist((spot[0], spot[2]), (x, z)) > r * 0.6 for x, z, r in self.keep_clear()):
                site.tuft(spot, rng.uniform(0.18, 0.46))

    def levelled(self, rows: list[dict]) -> list[dict]:
        with open(LEVELS_FILE, encoding="utf-8") as handle:
            levels = json.load(handle)["levels"]
        near, middle, whole = (levels[name] for name in ("near", "middle", "whole"))
        by_part = {"tuft": near, "bank": middle, "log": middle}
        for row in rows:
            part = row["part"]
            level = by_part.get(part, whole)
            key = row["key"]
            if part == "rubble" and not key.startswith(("hearth", "table")):
                level = near if max(row["size"]) < SMALL_STONE or key.startswith(("flag", "heap/moss")) else middle
            elif key.startswith(("cap/", "moss/", "timber/", "table/", "block/", "quoin/", "plaster/")):
                level = middle
            elif key.startswith(("mantel", "hearth/fall", "stack/fall", "stack/chip", "soot", "sill", "head", "reveal")):
                level = middle if key.startswith(("mantel", "stack/chip", "sill", "head", "reveal")) else near
            if level != whole:
                row["detail"] = level
        return rows
