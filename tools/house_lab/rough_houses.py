from __future__ import annotations

import itertools
import math
from dataclasses import dataclass

from tools.house_lab import rough
from tools.house_lab.rough import mixed, stretch

DOOR_POST, LINTEL_UP = 0.16, 0.14
DEEP = 1.6
WALL = 0.5
LEAN = 0.105
SEAM = 0.015
EAVES = {"ramshackle": 0.55, "hall": 0.8, "shed": 0.9, "roundhouse": 0.95}
BEYOND = 99.0


@dataclass(frozen=True)
class Hole:
    at: float
    wide: float
    low: float
    high: float
    door: bool
    leaf: bool


@dataclass(frozen=True)
class Body:
    along: float
    across: float
    turned: bool
    holes: dict

    def put(self, a: float, y: float, c: float) -> tuple[float, float, float]:
        return (c, y, a) if self.turned else (a, y, c)

    def wall(self, side: str) -> tuple[float, int, bool]:
        lengthwise = (side in ("east", "west")) == self.turned
        return (self.along if lengthwise else self.across), (1 if side in ("south", "east") else -1), lengthwise

    def on(self, side: str, t: float, y: float, out: float = 0.0) -> tuple[float, float, float]:
        length, hand, lengthwise = self.wall(side)
        rim = (self.across if lengthwise else self.along) + out
        return self.put(t, y, hand * rim) if lengthwise else self.put(hand * rim, y, t)

    def outward(self, side: str) -> tuple[float, float, float]:
        a, b = self.on(side, 0.0, 0.0, 1.0), self.on(side, 0.0, 0.0)
        return a[0] - b[0], 0.0, a[2] - b[2]

    def doorsteps(self) -> list[tuple[float, float]]:
        return [self.on(side, hole.at, 0.0)[::2] for side, held in self.holes.items() for hole in held if hole.door]


SIDES = ("south", "north", "east", "west")


def body_of(fixture, middle: tuple[float, float], leaves: list[dict], gaps: set[str]) -> Body:
    turned = fixture.roof == "z"
    half = [float(v) / 2 for v in fixture.size]
    size = {leaf["key"].removeprefix("leaf/"): leaf["size"] for leaf in leaves}
    holes: dict[str, list[Hole]] = {side: [] for side in SIDES}
    for opening in fixture.openings:
        t = float(opening.at) - middle[0 if opening.side in ("north", "south") else 1]
        if opening.kind == "door":
            name = "/".join(opening.source.split(":")[1:])
            holes[opening.side].append(Hole(t, size[name][0], -DEEP, size[name][1], True, name not in gaps))
        else:
            holes[opening.side].append(Hole(t, 0.8, 1.35, 2.1, False, False))
    return Body(half[1] if turned else half[0], half[0] if turned else half[1], turned, {side: sorted(held, key=lambda h: h.at) for side, held in holes.items()})


def lean_of(body: Body, much: float = LEAN) -> tuple[float, float]:
    free = [body.outward(side) for side in SIDES if not any(hole.door for hole in body.holes[side])] or [(1.0, 0.0, 0.0)]
    way = rough.unit((free[0][0] + 0.3 * sum(f[0] for f in free[1:]), 0.0, free[0][2] + 0.3 * sum(f[2] for f in free[1:])))
    ends = [side for side in ("east", "west", "north", "south") if not any(hole.door for hole in body.holes[side]) and not body.wall(side)[2]]
    if ends:
        way = body.outward(ends[0])
    return way[0] * much, way[2] * much


def ring_of(body: Body, step: float = 0.9) -> list[tuple[float, float, float, float]]:
    line = []
    for side in ("south", "east", "north", "west"):
        length = body.wall(side)[0]
        ends = (-length, length) if side in ("south", "west") else (length, -length)
        if body.turned:
            ends = {"south": (-length, length), "east": (length, -length), "north": (length, -length), "west": (-length, length)}[side]
        nx, _, nz = body.outward(side)
        ts = stretch(*ends, step) if ends[0] < ends[1] else [-t for t in stretch(-ends[0], -ends[1], step)]
        line += [(*body.on(side, t, 0.0, 0.08)[::2], nx, nz) for t in ts]
    line.append(line[0])
    return line


class Build:
    def __init__(self, name: str, body: Body, lean: tuple[float, float] = (0.0, 0.0), high: float = 3.15) -> None:
        self.body, self.high = body, high
        self.site = rough.Site(name, body.doorsteps(), lean)
        self.noise = self.site.noise

    def top(self, side: str, t: float) -> float:
        x, _, z = self.body.on(side, t, 0.0)
        return self.high + 0.14 * self.noise.at(x * 0.45 + 3, z * 0.45)

    def strip(self, side: str, material: str, colour: str, low, high, rough_out: float, deep: float = WALL, proud: float = 0.0, step: float = 0.75, batter: float = 0.0,
              part: str = "wall", name: str = "", openings: list[Hole] | None = None, span: tuple[float, float] | None = None) -> None:
        body, site = self.body, self.site
        length = body.wall(side)[0]
        holes = body.holes[side] if openings is None else openings
        cuts = sorted(set(span or (-length, length)) | {hole.at + s * hole.wide / 2 for hole in holes for s in (-1, 1)})
        shift = 7.3 * SIDES.index(side)

        def face(t: float, y: float) -> float:
            return proud + rough_out * self.noise.at(t * 1.3 + shift, y * 1.5 + 11) + batter * max(0.0, 1.0 - y / self.high)

        for a, b in itertools.pairwise(cuts):
            if b - a < 0.02:
                continue
            hole = next((h for h in holes if h.at - h.wide / 2 < (a + b) / 2 < h.at + h.wide / 2), None)
            for t0, t1 in zip(*(lambda s: (s, s[1:]))(stretch(a, b, step)), strict=False):
                spans = [(low, high)] if hole is None else [(low, lambda t, h=hole: min(high(t), h.low)), (lambda t, h=hole: max(low(t), h.high), high)]
                for foot, head in spans:
                    lows, tops = [foot(t0), foot(t1)], [head(t0), head(t1)]
                    if min(tops[0] - lows[0], tops[1] - lows[1]) < 0.04:
                        continue
                    mids = [(lows[k] + tops[k]) / 2 for k in (0, 1)]
                    for under, over in ((lows, mids), (mids, tops)) if tops[0] - lows[0] > 1.0 else ((lows, tops),):
                        ends = []
                        for t, y0, y1 in zip((t0, t1), under, over, strict=True):
                            ends.append([body.on(side, t, y0, face(t, y0)), body.on(side, t, y1, face(t, y1)), body.on(side, t, y1, -deep), body.on(side, t, y0, -deep)])
                        site.prism(name or f"wall/{side}", part, *ends, material, colour)

    def doorway(self, side: str, hole: Hole, log: float = DOOR_POST) -> None:
        body, site = self.body, self.site
        for s in (-1, 1):
            t = hole.at + s * (hole.wide / 2 + log * 0.8)
            site.pole(f"door/{side}/post", body.on(side, t, -0.4, -0.12), body.on(side, t, hole.high + 0.1, -0.12), log, log * 0.9, leans=False)
        reach = hole.wide / 2 + 0.55
        site.pole(f"door/{side}/lintel", body.on(side, hole.at - reach, hole.high + LINTEL_UP, -0.1), body.on(side, hole.at + reach, hole.high + LINTEL_UP + 0.05, -0.1),
                  LINTEL_UP, LINTEL_UP * 0.86, leans=False)
        site.stone(f"door/{side}/step", body.on(side, hole.at, -0.07, 0.12), (hole.wide + 0.2, 0.2, 0.75) if body.outward(side)[2] else (0.75, 0.2, hole.wide + 0.2), leans=False)

    def shuttered(self, side: str, hole: Hole) -> None:
        body, site = self.body, self.site
        out = body.outward(side)
        for low, turn in ((hole.low - 0.06, 0.05), (hole.high + 0.06, -0.04)):
            site.pole(f"window/{side}/frame", body.on(side, hole.at - hole.wide / 2 - 0.2, low, 0.0), body.on(side, hole.at + hole.wide / 2 + 0.2, low + turn, 0.0), 0.075)
        count = 3
        for i in range(count):
            t = hole.at + ((i + 0.5) / count - 0.5) * hole.wide
            tilt = site.rng.uniform(-0.05, 0.05)
            site.board(f"window/{side}/shutter", body.on(side, t - tilt, hole.low - 0.04 + site.rng.uniform(-0.05, 0.05), -0.1), body.on(side, t + tilt, hole.high + 0.02, -0.1), hole.wide / count - 0.02, 0.05, out)

    def open_window(self, side: str, hole: Hole) -> None:
        body, site = self.body, self.site
        left, right = hole.at - hole.wide / 2 - 0.06, hole.at + hole.wide / 2 + 0.06
        low, high = hole.low - 0.06, hole.high + 0.06
        for y in (low, high):
            site.pole(f"window/{side}/frame", body.on(side, left - 0.08, y, 0.02), body.on(side, right + 0.08, y, 0.02), 0.065)
        for t in (left, right):
            site.pole(f"window/{side}/frame", body.on(side, t, low, 0.02), body.on(side, t, high, 0.02), 0.065)

    def boards(self, side: str, low: float, head, lean: float = 0.035, name: str = "board", skip=lambda t: False, openings: list[Hole] | None = None,
               span: tuple[float, float] | None = None) -> list[tuple[Hole, float, float, list[dict]]]:
        body, site = self.body, self.site
        out = body.outward(side)
        t, end = span or (-body.wall(side)[0], body.wall(side)[0])
        holes = body.holes[side] if openings is None else openings
        clipped = []
        while t < end - 0.05:
            wide = min(site.rng.uniform(0.2, 0.36), end - t)
            middle = t + wide / 2
            t += wide
            hole = next((h for h in holes if abs(h.at - middle) < (h.wide + wide) / 2 - 0.04), None)
            spans = [(low, None)] if hole is None else [(low, hole.low - 0.05), (hole.high + 0.1, None)]
            made = len(site.rows)
            for foot, stop in spans:
                top = head(middle) + site.rng.uniform(-0.16, 0.06) if stop is None else stop
                if top - foot < 0.15 or skip(middle):
                    continue
                tilt = site.rng.uniform(-lean, lean) * min(1.0, top - foot)
                site.board(f"{name}/{side}", body.on(side, middle - tilt, foot + site.rng.uniform(-0.06, 0.03), site.rng.uniform(0.0, 0.03)),
                           body.on(side, middle + tilt, top, site.rng.uniform(0.0, 0.04)), wide - 0.015, 0.05, out)
            if hole is not None:
                clipped.append((hole, t - wide, t, site.rows[made:]))
        return clipped

    def patches(self, side: str, count: int) -> None:
        body, site = self.body, self.site
        length = body.wall(side)[0]
        for _ in range(count):
            t, y, reach = site.rng.uniform(-length + 0.9, length - 0.9), site.rng.uniform(0.6, self.high - 0.5), site.rng.uniform(0.4, 0.8)
            if any(abs(h.at - t) < h.wide / 2 + reach + 0.2 for h in body.holes[side]):
                continue
            for k in range(site.rng.choice((1, 2, 2, 3))):
                site.board(f"patch/{side}", body.on(side, t - reach, y + 0.27 * k + site.rng.uniform(-0.07, 0.07), 0.06), body.on(side, t + reach * site.rng.uniform(0.6, 1.0), y + 0.27 * k + site.rng.uniform(-0.07, 0.07), 0.06),
                           0.24, 0.05, body.outward(side))

    def footstones(self, side: str, step: float = 0.55, size: tuple[float, float] = (0.45, 0.85), high: float = 0.5) -> None:
        body, site = self.body, self.site
        length = body.wall(side)[0]
        t = -length
        while t < length:
            wide = site.rng.uniform(*size)
            if not any(h.door and abs(h.at - t) < h.wide / 2 + wide / 2 + 0.3 for h in body.holes[side]):
                tall = high * site.rng.uniform(0.7, 1.35)
                site.stone(f"footstone/{side}", body.on(side, t, tall * 0.28, site.rng.uniform(-0.12, 0.02)),
                           (wide, tall, wide * 0.8) if body.outward(side)[2] else (wide * 0.8, tall, wide), leans=False)
            t += wide * step / 0.55 * site.rng.uniform(0.75, 1.0)

    def props(self, much: int = 3) -> None:
        body, site = self.body, self.site
        way = max(SIDES, key=lambda side: sum(p * q for p, q in zip(body.outward(side), (site.lean[0], 0.0, site.lean[1]), strict=False)))
        length = body.wall(way)[0]
        for i in range(much):
            t = mixed(-length + 0.5, length - 0.5, i / max(1, much - 1)) + site.rng.uniform(-0.25, 0.25)
            if any(abs(h.at - t) < h.wide / 2 + 0.35 for h in body.holes[way]):
                t += 0.9
            foot, head = body.on(way, t + site.rng.uniform(-0.3, 0.3), -0.25, site.rng.uniform(1.0, 1.5)), site.leant(body.on(way, t, self.high - 0.3, 0.05))
            site.pole("prop", foot, head, 0.13, 0.1, leans=False)
            site.stone("prop/stone", (foot[0], 0.05, foot[2]), (0.45, 0.35, 0.4), leans=False)

    def ground(self, grass: float = 0.75) -> None:
        gaps = [(*spot, 1.0) for spot in self.body.doorsteps()]
        self.site.bank(ring_of(self.body), gaps, grass)


class Roof:
    def __init__(self, build: Build, pitch: float, sag: float, eave: float = 0.55, over: float = 0.45, belly: float = 0.1, swell: float = 0.08) -> None:
        self.build, self.site, self.body = build, build.site, build.body
        self.rise = math.tan(math.radians(pitch))
        self.sag, self.eave, self.over, self.belly, self.swell = sag, eave, over, belly, swell

    def ridge(self, a: float) -> float:
        share = a / self.body.along
        return self.build.high + self.rise * self.body.across - self.sag * (1 - share * share) + self.swell * 0.8 * self.build.noise.at(a * 0.7 + 20)

    def at(self, a: float, share: float, hand: int, lift: float = 0.0) -> tuple[float, float, float]:
        out = self.body.across + self.eave
        low = self.build.high + 0.1 - self.rise * self.eave + 0.7 * self.swell * self.build.noise.at(a * 0.6 + 40, hand)
        y = mixed(self.ridge(a), low, share) - self.belly * math.sin(math.pi * share) + self.swell * self.build.noise.at(a * 0.9, share * 3 + 10 * hand)
        return self.body.put(a, y + lift, hand * out * share)

    def under(self, a: float, c: float) -> float:
        hand = 1 if c >= 0 else -1
        return self.at(a, min(1.0, abs(c) / (self.body.across + self.eave)), hand)[1]

    def reach(self) -> float:
        return self.body.along + self.over

    def rafters(self, step: float = 0.95, thick: float = 0.085, stick: float = 0.3, drop: float = 0.1, out: float | None = None) -> None:
        site, rng = self.site, self.site.rng
        far = self.reach() - 0.12 if out is None else out
        for a in stretch(-far, far, step):
            for hand in (-1, 1):
                skew, end = rng.uniform(-0.12, 0.12), 1.0 + rng.uniform(0.02, stick) / (self.body.across + self.eave)
                steps = [0.0, 0.5, end]
                for u, v in itertools.pairwise(steps):
                    r = thick * rng.uniform(0.85, 1.2)
                    site.pole("rafter", self.at(a + skew * u, u, hand, -drop), self.at(a + skew * v, v, hand, -drop), r, r * 0.9, rough.LOG_PALE, layer="roof")

    def ridgepole(self, thick: float, lift: float, stick: float = 0.35, colour: str = rough.LOG) -> None:
        far = self.reach() + stick
        points = [self.at(a, 0.0, 1, lift) for a in stretch(-far, far, 2.2)]
        for a, b in itertools.pairwise(points):
            self.site.pole("ridgepole", a, b, thick, thick * 0.95, colour, layer="roof")

    def sod(self, holes: int, thick: float = 0.2) -> list[tuple[float, float, int]]:
        site, rng, far = self.site, self.site.rng, self.reach()
        columns, rows = max(6, round(2 * far / 1.05)), 5
        jitter = {(i, j, h): (rng.uniform(-0.2, 0.2) if 0 < i < columns else rng.uniform(-0.1, 0.1), rng.uniform(-0.045, 0.045) if j not in (0, rows) else 0.0)
                  for i in range(columns + 1) for j in range(rows + 1) for h in (-1, 1)}
        cells = [(i, j, h) for i in range(1, columns - 1) for j in range(1, rows - 1) for h in (-1, 1)]
        rng.shuffle(cells)
        bare: list[tuple[int, int, int]] = []
        for cell in cells:
            if len(bare) == holes:
                break
            if all(h != cell[2] or max(abs(i - cell[0]), abs(j - cell[1])) > 1 for i, j, h in bare):
                bare.append(cell)
        for i in range(columns):
            for j in range(rows):
                for h in (-1, 1):
                    if (i, j, h) in bare:
                        continue
                    corner = []
                    for p, r in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                        da, ds = jitter[(p, r, h)] if r else (jitter[(p, r, 1)][0], 0.0)
                        corner.append((mixed(-far, far, p / columns) + da, r / rows + ds + (rng.uniform(0.0, 0.05) if r == rows else 0.0)))
                    lift = thick * (1.0 + 0.25 * self.build.noise.at(i * 0.9, j * 0.9 + 5 * h))
                    dry = self.build.noise.at(i * 0.35 + 70, j * 0.5 + 9 * h) > 0.25
                    site.prism("sod", "sod", [self.at(a, s, h, lift) for a, s in corner], [self.at(a, s, h) for a, s in corner], "earth", rough.SOD_DRY if dry else rough.SOD, layer="roof")
                    if rng.random() < (0.55 if j == rows - 1 else 0.16):
                        share, across = rng.random(), rng.uniform(0.3, 0.95)
                        spot = rough.between(rough.between(corner[0], corner[1], share), rough.between(corner[3], corner[2], share), across)
                        site.tuft(site.leant(self.at(spot[0], min(1.0, spot[1]), h, lift)), rng.uniform(0.16, 0.36))
        return [(mixed(-far, far, (i + 0.5) / columns), (j + 0.5) / rows, h) for i, j, h in bare]

    def planks_over(self, spots: list[tuple[float, float, int]]) -> None:
        site, rng = self.site, self.site.rng
        for a, share, hand in spots:
            out = rough.unit(self.body.put(0.0, 1.0, hand * self.rise))
            for k in range(rng.choice((2, 3))):
                s, slip, turn = share + 0.075 * (k - 0.8), rng.uniform(-0.25, 0.25), rng.uniform(-0.03, 0.03)
                site.board("roofplank", self.at(a - 0.9 + slip, s - turn, hand, 0.24 + 0.02 * k), self.at(a + 0.85 + slip, s + turn, hand, 0.24 + 0.02 * k), 0.3, 0.05, out, layer="roof")

    def branches(self, count: int) -> None:
        rng = self.site.rng
        for _ in range(count):
            a, hand, turn = rng.uniform(-self.body.along, self.body.along), rng.choice((-1, 1)), rng.uniform(-0.5, 0.5)
            r = rng.uniform(0.05, 0.09)
            self.site.pole("branch", self.at(a, 0.06, hand, 0.3), self.at(a + turn, rng.uniform(0.75, 1.04), hand, 0.27), r, r * 0.6, layer="roof")

    def boarded(self, missing: float = 0.05, thick: float = 0.05) -> None:
        site, rng, far = self.site, self.site.rng, self.reach()
        for hand in (-1, 1):
            out = rough.unit(self.body.put(0.0, 1.0, hand * self.rise))
            a, over = -far, False
            while a < far - 0.05:
                wide = rng.uniform(0.24, 0.38)
                over = not over
                lift = 0.09 if over else 0.04
                if rng.random() > missing or not over:
                    slip, foot = rng.uniform(-0.06, 0.06), 1.0 + rng.uniform(-0.03, 0.05)
                    joint = rng.uniform(0.42, 0.6)
                    for u, v in ((0.0, joint + 0.03), (joint, foot)):
                        up = lift + (0.05 if u == 0.0 else 0.0)
                        site.board("roofboard", self.at(a + wide / 2, u, hand, up), self.at(a + wide / 2 + slip, v, hand, up), wide + 0.05, thick, out, layer="roof")
                a += wide

    def straw(self, material: str = "thatch", thick: float = 0.34, step: float = 1.3, colour: str = "", ragged: float = 0.05, keep=lambda a, hand: True, part: str = "roof_plane") -> None:
        far = self.reach()
        for hand in (-1, 1):
            line = stretch(-far, far, step)
            ends = [1.0 + self.site.rng.uniform(-ragged, ragged) for _ in line]
            for i in range(len(line) - 1):
                if not keep((line[i] + line[i + 1]) / 2, hand):
                    continue
                faces = []
                for a, end in ((line[i], ends[i]), (line[i + 1], ends[i + 1])):
                    faces.append([self.at(a, 0.0, hand, thick), self.at(a, end, hand, thick), self.at(a, end, hand), self.at(a, 0.0, hand)])
                self.site.prism("straw", part, *faces, material, colour, layer="roof")

    def comb(self, material: str, colour: str, thick: float, wide: float = 0.5) -> None:
        far = self.reach() + 0.05
        share = wide / (self.body.across + self.eave)
        points = [[self.at(a, share, -1, thick), self.at(a, 0.0, 1, thick + 0.16), self.at(a, share, 1, thick), self.at(a, 0.0, 1, 0.1)] for a in stretch(-far, far, 1.2)]
        for a, b in itertools.pairwise(points):
            self.site.prism("comb", "comb", a, b, material, colour, layer="roof")

    def gable(self, side: str, openings: list[Hole] | None = None) -> None:
        build, body, site = self.build, self.body, self.site
        length = body.wall(side)[0]
        hand = body.wall(side)[1]
        head = lambda t: self.under(hand * body.along, t) - 0.06
        if openings:
            build.boards(side, build.high - 0.12, head, name="gable", openings=openings)
            build.strip(side, "plank", rough.HOLE, lambda t: build.high - 0.3,
                        lambda t: max(build.high - 0.28, head(t) - 0.08), 0.0, deep=0.09, proud=-0.03,
                        step=1.3, name=f"gable/{side}/back", openings=openings)
            return
        build.boards(side, build.high - 0.12, head, name="gable")
        line = stretch(-length, length, 1.3)
        for a, b in itertools.pairwise(line):
            ends = [[body.on(side, t, build.high - 0.3, -0.03), body.on(side, t, max(build.high - 0.28, head(t) - 0.08), -0.03), body.on(side, t, max(build.high - 0.28, head(t) - 0.08), -0.12), body.on(side, t, build.high - 0.3, -0.12)]
                    for t in (a, b)]
            site.prism(f"gable/{side}/back", "wall", *ends, "plank", rough.HOLE)


def chimney(build: Build, roof: Roof, material: str = "rubble", wall_side: str | None = None) -> None:
    body, site = build.body, build.site
    ends = [side for side in SIDES if not body.wall(side)[2]]
    side = wall_side or min(ends, key=lambda s: (len([h for h in body.holes[s] if h.door]), -sum(p * q for p, q in zip(body.outward(s), (site.lean[0], 0, site.lean[1]), strict=False))))
    t = 0.0
    while any(abs(h.at - t) < h.wide / 2 + 0.85 for h in body.holes[side]) and abs(t) < build.body.across - 1.0:
        t -= 0.3
    top = roof.ridge(body.along) + 0.55
    rings = []
    for y, half, deep in ((-DEEP, 0.85, 0.75), (1.2, 0.8, 0.7), (2.1, 0.58, 0.5), (mixed(2.1, top, 0.55), 0.5, 0.44), (top, 0.46, 0.42)):
        slip = 0.05 * site.noise.at(y * 1.7, 50)
        rings.append([body.on(side, t + slip + s * half * site.rng.uniform(0.92, 1.08), y, d) for s, d in ((-1, -0.1), (1, -0.1), (1, 2 * deep - 0.1), (-1, 2 * deep - 0.1))])
    for a, b in itertools.pairwise(rings):
        site.prism("chimney", "chimney", a, b, material)
    for s in (-0.35, 0.05, 0.38):
        site.stone("chimney/cap", body.on(side, t + s, top + 0.06, 0.35 + site.rng.uniform(-0.2, 0.2)), (0.42, 0.24, 0.4))


def ramshackle(name: str, body: Body, wall: str, colour: str, material: str, covering: str, hearth: bool, cut: float = 0.0, lift: float = 0.0) -> list[dict]:
    build = Build(name, body, lean_of(body), high=3.1 + lift)
    site = build.site
    stone_line = lambda side: (lambda t: 1.55 + 0.5 * build.noise.at(t * 0.55 + 7 * SIDES.index(side), 3))
    under = lambda t: -DEEP
    for side in SIDES:
        head = lambda t, s=side: build.top(s, t)
        if wall == "sod":
            line = stone_line(side)
            build.strip(side, "rubble", "", under, line, 0.07, batter=0.16, part="plinth")
            build.strip(side, "earth", colour, line, head, 0.09, deep=WALL - 0.03, proud=-0.03)
        elif wall == "plank":
            build.strip(side, "rubble", "", under, lambda t: 0.35, 0.05, proud=0.02, part="plinth")
            build.strip(side, "plank", rough.HOLE, lambda t: 0.35, lambda t, h=head: h(t) - 0.05, 0.0, deep=0.12, proud=-0.02, step=1.6)
            build.boards(side, 0.3, head)
            build.patches(side, 3)
        else:
            build.strip(side, "rubble", "", under, lambda t, s=side: 0.7 + 0.2 * build.noise.at(t * 0.6, SIDES.index(s)), 0.06, batter=0.08, part="plinth")
            build.strip(side, material, colour, lambda t, s=side: 0.7 + 0.2 * build.noise.at(t * 0.6, SIDES.index(s)), head, 0.06, deep=0.3)
            build.patches(side, 2)
        build.footstones(side)
        for hole in body.holes[side]:
            build.doorway(side, hole) if hole.door else build.shuttered(side, hole)
    for a in (-1, 1):
        for c in (-1, 1):
            foot = body.put(a * (body.along + 0.02), -0.3, c * (body.across + 0.02))
            site.pole("corner", foot, (foot[0] + site.rng.uniform(-0.1, 0.1), build.high + site.rng.uniform(0.0, 0.2), foot[2] + site.rng.uniform(-0.1, 0.1)), 0.17, 0.13)
    roof = Roof(build, 36.0, 0.62, eave=EAVES["ramshackle"] - cut)
    if covering == "sod":
        roof.rafters()
        spots = roof.sod(5)
        roof.planks_over([*spots[:3], (-body.along * 0.45, 0.62, 1), (body.along * 0.5, 0.4, -1)])
        roof.branches(7)
        roof.ridgepole(0.1, 0.3)
    elif covering == "thatch":
        roof.rafters(stick=0.05)
        roof.straw(ragged=0.09)
        roof.comb("thatch_comb", "", 0.34)
        roof.planks_over([(-body.along * 0.5, 0.55, 1), (body.along * 0.3, 0.45, -1), (body.along * 0.45, 0.7, 1)])
        roof.branches(5)
    else:
        roof.rafters(drop=0.06)
        roof.boarded(0.13)
        roof.planks_over([(-body.along * 0.35, 0.5, 1), (body.along * 0.4, 0.62, -1), (body.along * 0.55, 0.35, 1)])
        roof.ridgepole(0.12, 0.2, 0.15)
    for side in SIDES:
        if not body.wall(side)[2]:
            roof.gable(side)
    if hearth:
        chimney(build, roof)
    build.props()
    build.ground()
    return site.rows


def hall(name: str, body: Body, wall: str, colour: str, material: str, horns: bool, cut: float = 0.0, lift: float = 0.0) -> list[dict]:
    build = Build(name, body, high=lift + max([3.2] + [hole.high + 0.35 for held in body.holes.values() for hole in held if hole.door]))
    site = build.site
    for side in SIDES:
        head = lambda t, s=side: build.top(s, t)
        build.strip(side, "rubble", "", lambda t: -DEEP, lambda t: 0.45, 0.06, batter=0.06, part="plinth")
        if wall == "plank":
            build.strip(side, "plank", rough.HOLE, lambda t: 0.45, lambda t, h=head: h(t) - 0.05, 0.0, deep=0.12, proud=-0.02, step=1.6)
            build.boards(side, 0.4, head, lean=0.02)
        else:
            build.strip(side, material, colour, lambda t: 0.45, head, 0.05, deep=0.35, proud=-0.03)
        build.footstones(side, 0.5, (0.5, 0.95), 0.6)
        length = body.wall(side)[0]
        for t in stretch(-length + 0.1, length - 0.1, 2.1):
            if all(abs(h.at - t) > h.wide / 2 + 0.35 for h in body.holes[side]):
                site.pole(f"post/{side}", body.on(side, t, -0.2, 0.0), body.on(side, t + site.rng.uniform(-0.05, 0.05), build.high + 0.05, 0.0), 0.17, 0.14, rough.LOG_PALE)
        site.pole(f"plate/{side}", body.on(side, -length - 0.2, build.high, 0.02), body.on(side, length + 0.2, build.high + 0.04, 0.02), 0.13, 0.12, rough.LOG_PALE)
        for hole in body.holes[side]:
            build.doorway(side, hole, 0.2) if hole.door else build.shuttered(side, hole)
    roof = Roof(build, 46.0, 0.22, eave=EAVES["hall"] - cut, over=0.7, belly=0.06, swell=0.06)
    roof.rafters(1.3, 0.1, 0.1, 0.08)
    roof.straw(thick=0.36, step=1.5, ragged=0.035)
    roof.comb("earth", rough.MOSS, 0.4, 0.75)
    for side in SIDES:
        if not body.wall(side)[2]:
            roof.gable(side)
            hand = body.wall(side)[1]
            far = hand * (body.along + 0.78)
            top = roof.ridge(hand * body.along) + 0.35
            for s in (-1, 1):
                foot = body.put(far, build.high - 0.75, -s * (body.across + 1.05))
                crest = body.put(far, top, 0.0)
                tip = body.put(far, top + (1.0 if horns else 0.45), s * (0.9 if horns else 0.4))
                site.pole("barge", foot, crest, 0.17, 0.14, rough.LOG_PALE, layer="roof")
                site.pole("horn", crest, tip, 0.14, 0.05 if horns else 0.1, rough.LOG_PALE, layer="roof")
    build.ground()
    return site.rows


def roundhouse(name: str, body: Body, colour: str, material: str, cut: float = 0.0, lift: float = 0.0) -> list[dict]:
    build = Build(name, body, high=lift + max([2.85] + [hole.high + 0.25 for held in body.holes.values() for hole in held if hole.door]))
    site, noise, radius, count = build.site, build.noise, body.along, 28
    turns = [math.tau * (i + 0.5) / count for i in range(count)]
    doors = [(side, body.holes[side][0]) for side in SIDES if any(h.door for h in body.holes[side])]

    def spot(w: float, r: float, y: float) -> tuple[float, float, float]:
        return r * math.sin(w), y, r * math.cos(w)

    def free(w: float, slack: float) -> bool:
        return all(math.cos(w - math.atan2(body.outward(side)[0], body.outward(side)[2])) < 0 or
                   abs(math.sin(w - math.atan2(body.outward(side)[0], body.outward(side)[2]))) * radius > hole.wide / 2 + slack for side, hole in doors)

    def ringed(low: float, high, deep: float, proud: float, kind: str, tint: str, part: str, always: bool = False) -> None:
        steps = math.tau / 112
        for i in range(112):
            a, b = steps * i, steps * (i + 1)
            if not always and not free((a + b) / 2, 0.02):
                continue
            ends = [[spot(w, radius + proud + 0.05 * noise.at(w * 5, 1), low), spot(w, radius + proud + 0.05 * noise.at(w * 5, 2) - 0.04, high), spot(w, radius - deep, high), spot(w, radius - deep, low)]
                    for w in (a, b)]
            site.prism(part, part, *ends, kind, tint)

    ringed(-DEEP, 0.5, 0.45, 0.06, "rubble", "", "plinth")
    ringed(0.5, build.high, 0.3, 0.0, material, colour, "wall")
    for side, hole in doors:
        build.doorway(side, hole, 0.18)
    for w in turns:
        if free(w, 0.4):
            size = site.rng.uniform(0.55, 0.95)
            site.stone("footstone", spot(w, radius + 0.08, 0.16), (size, site.rng.uniform(0.4, 0.62), size * 0.8))
    for i in range(0, count, 2):
        if free(turns[i], 0.5):
            site.pole("post", spot(turns[i], radius + 0.02, 0.1), spot(turns[i], radius + 0.02, build.high), 0.11, 0.09, rough.LOG_PALE)
    out = EAVES["roundhouse"]
    rim, top, foot = radius + out - cut, build.high + (radius + out) * 0.82, build.high - 0.45 + cut * 0.82
    sides = 20
    ends = [[rim * site.rng.uniform(0.96, 1.05), foot + site.rng.uniform(-0.08, 0.06)] for _ in range(sides)]
    for i in range(sides):
        rings = []
        for k in (i, (i + 1) % sides):
            w, (far, low) = math.tau * k / sides, ends[k]
            rings.append([spot(w, 0.42, top), spot(w, far, low + 0.3), spot(w, far - 0.06, low), spot(w, 0.36, top - 0.4)])
        site.prism("cone", "roof_plane", *rings, "thatch", "", layer="roof")
    for i in range(30):
        w = math.tau * i / 30
        site.pole("rafter", spot(w, 0.4, top - 0.42), spot(w, rim + site.rng.uniform(0.02, 0.2), foot - 0.08), 0.055, 0.05, rough.LOG_PALE, layer="roof")
    for i in range(9):
        w = math.tau * i / 9
        site.stone("roofstone", spot(w + site.rng.uniform(-0.2, 0.2), rim - 0.55, foot + 0.78), (0.4, 0.26, 0.36), layer="roof")
    for r in (rim * 0.36, rim * 0.68):
        for i in range(sides):
            a, b = math.tau * i / sides, math.tau * (i + 1) / sides
            high = mixed(top, foot + 0.3, (r - 0.42) / (rim - 0.42)) + 0.05
            site.pole("rope", spot(a, r, high), spot(b, r, high), 0.03, 0.03, rough.LOG, sides=4, layer="roof")
    for i in range(8):
        a, b = math.tau * i / 8, math.tau * (i + 1) / 8
        site.pole("smokehole", spot(a, 0.42, top + 0.04), spot(b, 0.42, top + 0.04), 0.07, 0.07, rough.LOG, layer="roof")
    line = [(*spot(math.tau * i / 30, radius + 0.1, 0)[::2], math.sin(math.tau * i / 30), math.cos(math.tau * i / 30)) for i in range(31)]
    site.bank(line, [(*p, 1.0) for p in body.doorsteps()], 0.8)
    return site.rows


def shed(name: str, body: Body, airy: list[tuple[float, float]], pitch: float, cut: float = 0.0, lift: float = 0.0) -> list[dict]:
    build = Build(name, body, high=lift + max([3.4] + [hole.high + 0.45 for held in body.holes.values() for hole in held if hole.door]))
    site = build.site
    covered = lambda a: not any(low - 0.01 <= a <= high + 0.01 for low, high in airy)
    opened = {side for side in SIDES if body.wall(side)[2] and any(not hole.leaf and hole.door and not covered(hole.at) for hole in body.holes[side])}
    roof = Roof(build, pitch, 0.0, eave=EAVES["shed"] - cut, over=0.6, belly=0.0, swell=0.0)
    for side in SIDES:
        length, hand, lengthwise = body.wall(side)
        shut = (lambda t: covered(t)) if lengthwise else (lambda t, h=hand: covered(h * body.along))
        if opened and side not in opened:
            shut = lambda t: True
        head = lambda t: build.high - 0.12
        build.boards(side, 0.08, head, lean=0.008, skip=lambda t, s=shut: not s(t))
        if any(shut(t) for t in stretch(-length, length, 0.5)):
            spans = [span for span in stretch(-length, length, 1.0) if shut(span)]
            for y in (0.7, 2.2):
                for t in spans[:-1]:
                    if all(abs(h.at - t - 0.5) > h.wide / 2 + 0.5 for h in body.holes[side]) and shut(t + 1.0):
                        site.board(f"rail/{side}", body.on(side, t, y, -0.09), body.on(side, t + 1.0, y, -0.09), 0.16, 0.08, body.outward(side), "timber", rough.LOG)
        site.pole(f"plate/{side}", body.on(side, -length - 0.15, build.high, -0.12), body.on(side, length + 0.15, build.high, -0.12), 0.15, 0.14, sides=4)
        for hole in body.holes[side]:
            if hole.door and side not in opened:
                build.doorway(side, hole, 0.17)
        for t in stretch(-length + 0.12, length - 0.12, 2.9):
            if any(abs(h.at - t) < h.wide / 2 + 0.4 for h in body.holes[side]):
                continue
            site.pole(f"post/{side}", body.on(side, t, 0.1, -0.12), body.on(side, t, build.high, -0.12), 0.16, 0.15, sides=5)
            site.stone(f"padstone/{side}", body.on(side, t, 0.02, -0.12), (0.62, 0.42, 0.6))
            for s in (-1, 1):
                if abs(t + s * 0.8) < length and not shut(t + s * 0.3):
                    site.pole(f"knee/{side}", body.on(side, t, build.high - 0.95, -0.12), body.on(side, t + s * 0.8, build.high - 0.08, -0.12), 0.07, 0.07, sides=4)
    for a in stretch(-body.along + 0.12, body.along - 0.12, 2.9):
        site.pole("tie", body.put(a, build.high + 0.08, -body.across), body.put(a, build.high + 0.08, body.across), 0.13, 0.13, sides=5, layer="roof")
        site.pole("king", body.put(a, build.high + 0.1, 0.0), body.put(a, roof.ridge(a) - 0.1, 0.0), 0.1, 0.1, sides=5, layer="roof")
    roof.rafters(0.97, 0.07, 0.02, 0.08)
    roof.straw("shingle", 0.09, 40.0, ragged=0.0)
    roof.ridgepole(0.1, 0.12, 0.0)
    for side in SIDES:
        if not body.wall(side)[2] and (opened or covered(body.wall(side)[1] * body.along)):
            roof.gable(side)
    for a in {edge for low, high in airy if not opened for edge in (low, high) if abs(edge) < body.along - 0.5}:
        t = -body.across + 0.12
        while t < body.across - 0.1:
            wide = min(site.rng.uniform(0.2, 0.34), body.across - 0.1 - t)
            if abs(t + wide / 2) > 1.6:
                site.board("inner", body.put(a, 0.08, t + wide / 2), body.put(a, build.high - site.rng.uniform(0.05, 0.12), t + wide / 2), wide - 0.015, 0.05, body.put(1.0, 0.0, 0.0))
            t += wide
    build.ground()
    return site.rows


def roofed_end(body: Body) -> int:
    return -1 if body.turned else 1


def under_fallen(fallen: tuple, a: float, hand: float) -> bool:
    return any(hand * side > 0 and low <= a <= high for side, low, high in fallen)


def broken_roof(build: Build, kept: float, fallen: tuple = ()) -> None:
    body, site, rng = build.body, build.site, build.site.rng
    roof = Roof(build, 38.0, 0.35, eave=0.5, over=0.35, swell=0.07)
    end = roofed_end(body)
    hole = BEYOND if fallen else body.along * -0.42 * end
    kept = min(kept, body.along - 0.55) if fallen else kept
    roof.rafters(1.0, 0.1, 0.1, 0.08, None)
    a_at, c_at = (2, 0) if body.turned else (0, 2)
    if fallen:
        site.rows = [row for row in site.rows if not row["key"].startswith("rafter/") or not under_fallen(fallen, row["origin"][a_at], row["origin"][c_at])]
    else:
        site.rows = [row for row in site.rows if not row["key"].startswith("rafter/") or (row["origin"][2] if body.turned else row["origin"][0]) * end < kept + rng.uniform(-0.2, 1.9)]
    roof.straw("shingle", 0.12, 0.62, "", 0.03, lambda a, hand: (bool(fallen) or a * end < kept + 0.8 * site.noise.at(a, 5 * hand)) and not (abs(a - hole) < 0.75 and hand > 0) and not under_fallen(fallen, a, hand))
    line = [a for a in stretch(-roof.reach(), kept + 0.9, 1.4)]
    for a, b in itertools.pairwise(line):
        site.pole("ridgepole", roof.at(a * end, 0.0, 1, -0.12), roof.at(b * end, 0.0, 1, -0.12), 0.13, 0.12, "6a5846", layer="roof")
    for side in SIDES:
        length, hand, lengthwise = body.wall(side)
        if not lengthwise and (fallen or hand * end < 0):
            roof.gable(side)
