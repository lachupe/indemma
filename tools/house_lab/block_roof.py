from __future__ import annotations

import colorsys
import itertools
import math
import random
from dataclasses import dataclass
from itertools import pairwise

from bake.shared.grid import CELL_UNITS
from tools.house_lab import hull as H

SIDES = {"north": (0, -1), "east": (1, 0), "south": (0, 1), "west": (-1, 0)}
FACING = {"north": "south", "east": "west", "south": "north", "west": "east"}
ACROSS = {"x": ("north", "south"), "z": ("east", "west")}
CORNER_YAW = {("east", "south"): 0.0, ("east", "north"): 90.0, ("north", "west"): 180.0, ("south", "west"): 270.0}
STEPS = (0.0, 0.18, 0.36, 0.53, 0.68, 0.8, 0.9, 1.0)
RUN = 2.0
ROUND = 4
VALLEY = 2.0
NEAR = 0.01
CREST_PARTS = ("hip_run", "ridge_run", "spire")


def finish_of_part(look: dict, part: str) -> dict:
    if part == "roof_plane":
        return look["covering"]
    if part == "gable":
        return look["gable"]
    if part in CREST_PARTS and "crest" in look:
        return look["crest"]
    if part == "verge_board" and "board" in look:
        return look["board"]
    return look["trim"]


def colour_of(finish: dict, key: str, part: str) -> str:
    colour = finish.get("colour", "")
    spread = finish.get("spread", 0.0)
    if not colour or not spread or part != "roof_plane":
        return colour
    rng = random.Random(key)
    hue, sat, val = colorsys.rgb_to_hsv(*(int(colour[i:i + 2], 16) / 255 for i in (0, 2, 4)))
    hue = (hue + rng.uniform(-spread, spread) * 0.12) % 1.0
    sat = min(1.0, sat * (1.0 + rng.uniform(-spread, spread)))
    val = min(1.0, val * (1.0 + rng.uniform(-spread, spread)))
    return "%02x%02x%02x" % tuple(round(c * 255) for c in colorsys.hsv_to_rgb(hue, sat, val))


@dataclass(frozen=True)
class Profile:
    wall_top: float
    rise: float
    sag: float
    lift: float
    eave: float
    verge: float
    thick: float
    gable: float
    foot: float = 0.0

    def height(self, t: float, half: float) -> float:
        reach = half + self.eave
        s = 1.0 - t / reach
        return self.wall_top + self.foot + self.rise * reach * ((1.0 - self.sag) * s + self.sag * s * s) + self.lift * (1.0 - s) ** 4


@dataclass(frozen=True)
class Cell:
    key: str
    x: float
    y: float
    wide: float = 1.0
    deep: float = 1.0

    def reach(self, side: str) -> float:
        return (self.wide if side in ("east", "west") else self.deep) * CELL_UNITS / 2.0

    @property
    def whole(self) -> bool:
        return self.wide == 1.0 and self.deep == 1.0


@dataclass(frozen=True)
class Cover:
    cell: Cell
    ridge: tuple[str, ...]
    gables: tuple[str, ...]
    over: tuple[str, ...]
    gutters: tuple[str, ...]
    party: tuple[str, ...] = ()
    met: tuple[str, ...] = ()
    short: tuple[tuple[str, str], ...] = ()

    @property
    def half(self) -> float:
        return min(self.cell.reach("north" if side in ACROSS["z"] else "east") for side in self.ridge + self.gables or SIDES)


def runs_of(cells: list[Cell]) -> list[tuple[str, list[Cell]]]:
    left = {(c.x, c.y): c for c in cells}
    out = []
    while left:
        best: tuple[str, list[Cell]] = ("x", [])
        for axis, (dx, dy) in (("x", (1, 0)), ("z", (0, 1))):
            for at in sorted(left):
                if (at[0] - dx, at[1] - dy) in left:
                    continue
                run = []
                while at in left:
                    run.append(left[at])
                    at = (at[0] + dx, at[1] + dy)
                if len(run) > len(best[1]):
                    best = (axis, run)
        out.append(best)
        for c in best[1]:
            del left[(c.x, c.y)]
    return out


def beside(cell: Cell, side: str) -> tuple[float, float]:
    dx, dz = SIDES[side]
    return cell.x + dx, cell.y - dz


def joined(cells: list[Cell], axes: dict[str, str]) -> tuple[dict[str, set], dict[str, str]]:
    at = {(c.x, c.y): c for c in cells}
    ridge: dict[str, set] = {c.key: set() for c in cells}
    along: dict[str, str] = {}

    def tie(one: Cell, side: str) -> None:
        other = at[beside(one, side)]
        ridge[one.key].add(side)
        ridge[other.key].add(FACING[side])

    runs = runs_of(cells)
    for axis, run in runs:
        for c in run:
            along[c.key] = axis
        for c in run[:-1]:
            tie(c, "east" if axis == "x" else "north")
    for axis, run in runs:
        ends = ((run[0], "west" if axis == "x" else "south"), (run[-1], "east" if axis == "x" else "north"))
        met = [(c, side) for c, side in ends if beside(c, side) in at and along[at[beside(c, side)].key] != axis]
        if len(run) == 1 and not met:
            turned = ACROSS[axis]
            met = [(run[0], side) for side in turned if beside(run[0], side) in at and along[at[beside(run[0], side)].key] == axis]
            if met:
                along[run[0].key] = "z" if axis == "x" else "x"
        for c, side in met:
            tie(c, side)
    for key, axis in axes.items():
        if key in along and not ridge[key]:
            along[key] = axis
    return ridge, along


def lines_of(cells: list[Cell], axes: dict[str, str]) -> dict[str, str]:
    return joined([c for c in cells if c.whole], axes)[1]


def covers(cells: list[Cell], stopped: set[tuple[str, str]], axes: dict[str, str] | None = None, houses: dict[str, str] | None = None,
           met: set[tuple[str, str]] = frozenset()) -> list[Cover]:
    house = houses or {}
    whole = [c for c in cells if c.whole]
    ridge, along = joined(whole, axes or {})
    at = {(c.x, c.y): c for c in whole}
    out = []
    for c in cells:
        held = ridge.get(c.key, set())
        axis = along.get(c.key, "x" if c.wide >= c.deep else "z")
        gables = [side for side in SIDES if side not in held and side not in ACROSS[axis] and (not held or (FACING[side] in held and len(held) == 1))]
        gutters = [side for side in SIDES if side not in held and side not in gables and c.whole and beside(c, side) in at]
        over = [side for side in SIDES if side not in held and not (c.whole and beside(c, side) in at) and (c.key, side) not in stopped]
        party = [side for side in SIDES if (side in held or side in gutters) and house.get(c.key, "") != house.get(at[beside(c, side)].key, "")]
        out.append(Cover(c, tuple(s for s in SIDES if s in held), tuple(gables), tuple(over), tuple(gutters), tuple(party),
                         tuple(side for side in SIDES if (c.key, side) in met)))
    return out


def row_of(cells: list[Cell]) -> tuple[str, list[Cell]] | None:
    for axis, along in (("x", 0), ("z", 1)):
        spans = sorted(((cell.x, cell.y)[along], (cell.wide, cell.deep)[along], (cell.x, cell.y)[1 - along], (cell.wide, cell.deep)[1 - along], cell.key) for cell in cells)
        in_line = all(abs(one[2] - spans[0][2]) < NEAR and abs(one[3] - spans[0][3]) < NEAR for one in spans)
        touch = all(abs(b[0] - a[0] - (a[1] + b[1]) / 2.0) < NEAR for a, b in pairwise(spans))
        if in_line and touch and sum(one[1] for one in spans) > spans[0][3] - NEAR:
            named = {cell.key: cell for cell in cells}
            return axis, [named[one[4]] for one in spans]
    return None


def row_covers(row: tuple[str, list[Cell]], stopped: set[tuple[str, str]], houses: dict[str, str] | None = None) -> list[Cover]:
    (axis, cells), house = row, houses or {}
    low, high = ("west", "east") if axis == "x" else ("south", "north")
    out = []
    for at, cell in enumerate(cells):
        mates = {**({low: cells[at - 1]} if at else {}), **({high: cells[at + 1]} if at + 1 < len(cells) else {})}
        ridge = tuple(side for side in SIDES if side in mates)
        out.append(Cover(cell, ridge, tuple(side for side in SIDES if side in (low, high) and side not in mates),
                         tuple(side for side in SIDES if side not in mates and (cell.key, side) not in stopped), (),
                         tuple(side for side in ridge if house.get(cell.key, "") != house.get(mates[side].key, ""))))
    return out


class Rows:
    def __init__(self, cover: Cover, profile: Profile, look: dict, inner: frozenset):
        self.cover, self.profile, self.look, self.inner = cover, profile, look, inner
        self.cell = cover.cell
        self.run = set(cover.ridge) | set(cover.gables)
        self.half = cover.half
        self.breaks = [s * self.half for s in STEPS]
        spots = [(t, self.height(t)) for t in self.breaks]
        self.runs = [0.0, *itertools.accumulate(math.dist(a, b) for a, b in pairwise(spots))]
        self.rows: list[dict] = []

    def height(self, t: float) -> float:
        return self.profile.height(t, self.half)

    def far(self, side: str) -> float:
        own = self.cell.reach(side)
        return own + (self.profile.eave if side in self.cover.over and side not in self.cover.gables else 0.0)

    def end(self, side: str) -> float:
        return self.cell.reach(side) + (self.profile.verge if side in self.cover.over else 0.0)

    def span(self, fall: str, half: str, t: float, past: bool) -> tuple[float, float] | None:
        meets, runs_on = fall in self.run, half in self.run
        if meets and runs_on:
            return (t, self.end(half)) if t <= self.cell.reach(half) else None
        if runs_on:
            if half in self.cover.gables:
                return 0.0, self.cell.reach(half) if past and (fall, half) in self.cover.short else self.end(half)
            own = self.cell.reach(half)
            return 0.0, min(own, 2.0 * own - t) if (fall, half) in self.inner else own
        if meets:
            return None
        return 0.0, min(t, self.cell.reach(half) if past and (fall, half) in self.cover.short else self.far(half))

    def build(self) -> list[dict]:
        for fall in SIDES:
            halves = ACROSS["z" if fall in ("north", "south") else "x"]
            self.slope(fall, halves)
            if fall in self.cover.over and fall not in self.cover.gables:
                self.eaves(fall, halves)
            elif fall not in self.run and fall not in self.cover.gutters:
                self.shut(fall)
            if fall in self.cover.gutters and fall in ("east", "south"):
                self.gutter(fall)
            if fall in self.cover.gutters and fall in self.cover.party:
                self.shut(fall)
        for side in (s for s in SIDES if s in self.run):
            self.ridge(side)
        for one in ("east", "west"):
            for other in ("north", "south"):
                if one in self.run and other in self.run:
                    self.diagonal(one, other, "valley_run")
                elif one not in self.run and other not in self.run:
                    self.diagonal(one, other, "hip_run")
        for side in self.cover.gables:
            self.gable(side)
        for side in self.cover.ridge:
            if side in self.cover.party:
                self.closed(side)
        return self.rows

    def point(self, fall: str, half: str, along: float, t: float) -> tuple[float, float]:
        f, h = SIDES[fall], SIDES[half]
        return f[0] * t + h[0] * along, f[1] * t + h[1] * along

    def slope(self, fall: str, halves: tuple[str, str]) -> None:
        stops = [t for t in self.breaks if t <= self.far(fall)]
        if self.far(fall) > stops[-1] + 1e-6:
            stops.append(self.far(fall))
        for i, (t0, t1) in enumerate(pairwise(stops)):
            pieces, past = [], t1 > self.cell.reach(fall) + 1e-6
            for half in halves:
                a, b = self.span(fall, half, t0, past), self.span(fall, half, t1, past)
                if a is None or b is None or (b[1] - b[0] <= 1e-6 and a[1] - a[0] <= 1e-6):
                    continue
                pieces.append((half, a, b))
            if len(pieces) == 2 and all(p[k][0] == 0.0 for p in pieces for k in (1, 2)):
                (left, a, b), (right, c, d) = pieces
                polys = [[self.point(fall, left, a[1], t0), self.point(fall, right, c[1], t0),
                          self.point(fall, right, d[1], t1), self.point(fall, left, b[1], t1)]]
                valleys = [""]
            else:
                polys = [[self.point(fall, half, a[0], t0), self.point(fall, half, a[1], t0),
                          self.point(fall, half, b[1], t1), self.point(fall, half, b[0], t1)] for half, a, b in pieces]
                valleys = [half if fall in self.run and half in self.run else "" for half, _a, _b in pieces]
            for n, (poly, valley) in enumerate(zip(polys, valleys, strict=True)):
                self.sheet(f"{fall}-{i}-{n}", fall, poly, t0, t1)
                if self.rows and self.rows[-1]["key"] == f"roof/{fall}-{i}-{n}":
                    self.rows[-1]["fall"] = self.fall_of(fall, valley, self.rows[-1]["origin"], self.runs[i])

    def fall_of(self, fall: str, valley: str, origin: list[float], run: float) -> dict:
        said = {"eave": round(self.height(self.far(fall)) - origin[1], ROUND), "ridge": round(self.height(0.0) - origin[1], ROUND), "run": round(run, ROUND)}
        if valley:
            x, z = ((a - b) / math.sqrt(2.0) for a, b in zip(SIDES[fall], SIDES[valley], strict=True))
            said["valley"] = [round(v, ROUND) for v in (VALLEY + x * origin[0] + z * origin[2], x, z)]
        return said

    def plane(self, fall: str, t0: float, h0: float, t1: float, h1: float) -> tuple[float, float, float]:
        tan = (h1 - h0) / (t1 - t0)
        f = SIDES[fall]
        return h0 - tan * t0, tan * f[0], tan * f[1]

    def sheet(self, key: str, fall: str, poly: list, t0: float, t1: float) -> None:
        clean = H._unique([(round(x, 6), round(z, 6)) for x, z in poly])
        if len(clean) < 3 or abs(H.area(clean)) < 1e-6:
            return
        p = self.profile
        top = self.plane(fall, t0, self.height(t0), t1, self.height(t1))
        under = self.plane(fall, t0, self.height(t0) - p.thick, t1, self.height(t1) - p.thick)
        self.hull(f"roof/{key}", "roof_plane", H.column(clean, under, [top]), self.look["covering"])

    def hull(self, key: str, part: str, made: tuple, finish: dict) -> None:
        points, faces = made
        lo, hi = H.bounds(points)
        middle = [round((a + b) / 2, ROUND) for a, b in zip(lo, hi, strict=True)]
        self.rows.append({**self.base(key, part, "hull", finish), "origin": middle,
                          "size": [round(b - a, ROUND) for a, b in zip(lo, hi, strict=True)], "yaw": 0.0, "pitch": 0.0,
                          "points": [[round(p[i] - middle[i], ROUND) for i in range(3)] for p in points], "faces": faces})

    def base(self, key: str, part: str, shape: str, finish: dict) -> dict:
        row = {"key": key, "part": part, "shape": shape, "role": "cutaway", "layer": "roof", "material": finish["material"]}
        if finish.get("colour"):
            row["colour"] = colour_of(finish, key, part)
        return row

    def piece(self, key: str, part: str, origin: tuple, size: tuple, yaw: float, roll: float = 0.0, shape: str = "box") -> None:
        row = {**self.base(key, part, shape, finish_of_part(self.look, part)), "origin": [round(v, ROUND) for v in origin],
               "size": [round(v, ROUND) for v in (size if shape != "anchor" else (0.0, 0.0, 0.0))], "yaw": round(yaw % 360.0, ROUND), "pitch": 0.0}
        if roll:
            row["roll"] = round(roll, ROUND)
        self.rows.append(row)

    def chord(self, key: str, part: str, a: tuple, b: tuple, up: float, high: float, deep: float, out: tuple | None = None, extra: float = 0.0) -> None:
        dx, dy, dz = (b[i] - a[i] for i in range(3))
        flat, length = math.hypot(dx, dz), math.sqrt(dx * dx + dy * dy + dz * dz)
        yaw, roll = math.degrees(math.atan2(-dz, dx)), math.degrees(math.atan2(dy, flat))
        if out is not None:
            faced = math.degrees(math.atan2(out[0], out[1]))
            if abs((yaw - faced + 180.0) % 360.0 - 180.0) > 90.0:
                yaw, roll = yaw + 180.0, -roll
        tilt = math.atan2(dy, flat)
        lift = (-math.sin(tilt) * dx / flat * up, math.cos(tilt) * up, -math.sin(tilt) * dz / flat * up)
        middle = tuple((a[i] + b[i]) / 2 + lift[i] for i in range(3))
        self.piece(key, part, middle, (length + extra, high, deep), yaw, roll)

    def cuts(self, lo: float, hi: float) -> list[tuple[float, float]]:
        count = max(1, math.ceil((hi - lo) / (RUN + 0.2)))
        step = (hi - lo) / count
        return [(lo + i * step, lo + (i + 1) * step) for i in range(count)]

    def eaves(self, fall: str, halves: tuple[str, str]) -> None:
        t = self.cell.reach(fall)
        size = self.look["sizes"]["eave_run"]
        ends = {}
        for half in halves:
            if (fall, half) in self.cover.short:
                ends[half] = self.cell.reach(half)
            elif half in self.cover.gables:
                ends[half] = self.end(half)
            elif half in self.run:
                ends[half] = self.cell.reach(half)
            else:
                ends[half] = self.cell.reach(half) - self.look["root"]
        first, last = halves
        f, l = SIDES[fall], SIDES[last]
        out = t - self.look["root"] + size[2] / 2
        for i, (a, b) in enumerate(self.cuts(-ends[first], ends[last])):
            mid = (a + b) / 2
            self.piece(f"eave/{fall}-{i}", "eave_run", (f[0] * out + l[0] * mid, self.profile.wall_top + size[1] / 2, f[1] * out + l[1] * mid),
                       (b - a, size[1], size[2]), math.degrees(math.atan2(f[0], f[1])), shape="profile")
            self.rows[-1].update(self.eave_seen_far(b - a, size))

    def eave_seen_far(self, long: float, size: list[float]) -> dict:
        p = self.profile
        out = [t for t in (*self.breaks, self.half + p.eave) if t >= self.half - 1e-6]
        top = min([size[1], *(self.height(t) - p.wall_top - p.thick for t in out)])
        section = [(0.0, 0.0), (0.36, 0.0), (1.0, 0.6), (1.0, 1.0), (0.0, 1.0)]
        ends = [[[x, round(y * top - size[1] / 2, ROUND), round((z - 0.5) * size[2], ROUND)] for z, y in section] for x in (-round(long / 2, ROUND), round(long / 2, ROUND))]
        n = len(section)
        return {"points": ends[0] + ends[1], "faces": [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]}

    def diagonal(self, one: str, other: str, part: str) -> None:
        a, b = SIDES[one], SIDES[other]
        cut = (one, other) in self.cover.short or (other, one) in self.cover.short
        ends = [self.cell.reach(side) if cut else self.far(side) for side in (one, other)]
        both = min(ends) if part == "hip_run" else self.half + (self.profile.eave if (one, other) in self.inner else 0.0)
        stops = [t for t in self.breaks if t < both] + [both]
        size = self.look["sizes"][part]
        place = lambda t: (t * (a[0] + b[0]), self.height(t), t * (a[1] + b[1]))
        for i, (t0, t1) in enumerate(pairwise(stops)):
            self.chord(f"{part}/{one}-{other}-{i}", part, place(t0), place(t1), self.look["seat"][part], size[1], size[2], extra=0.05)
        if part == "hip_run" and cut:
            for side, fall in ((one, other), (other, one)):
                if side in self.cover.over and fall in self.cover.over:
                    self.past_end(f"end/{side}-{fall}", side, fall, True)
        elif part == "hip_run" and one in self.cover.over and other in self.cover.over:
            size = self.look["sizes"]["eave_corner"]
            out = self.cell.reach(one) - self.look["root"] + size[0] / 2, self.cell.reach(other) - self.look["root"] + size[2] / 2
            self.piece(f"corner/{one}-{other}/anchor", "eave_corner",
                       (a[0] * out[0] + b[0] * out[1], self.profile.wall_top + size[1] / 2, a[1] * out[0] + b[1] * out[1]),
                       tuple(size), CORNER_YAW[(one, other) if (one, other) in CORNER_YAW else (other, one)], shape="anchor")

    def ridge(self, side: str) -> None:
        d = SIDES[side]
        size, top = self.look["sizes"]["ridge_run"], self.height(0.0)
        for i, (a, b) in enumerate(self.cuts(0.0, self.end(side))):
            self.chord(f"ridge/{side}-{i}", self.look.get("ridge", "ridge_run"), (d[0] * a, top, d[1] * a), (d[0] * b, top, d[1] * b), self.look["seat"]["ridge_run"], size[1], size[2])

    def gutter(self, side: str) -> None:
        d, t = SIDES[side], self.cell.reach(side)
        size, low = self.look["sizes"]["valley_run"], self.height(t)
        half = self.cell.reach("east" if side == "south" else "north")
        for i, (a, b) in enumerate(self.cuts(-half, half)):
            ends = [(d[0] * t + abs(d[1]) * v, low, d[1] * t + abs(d[0]) * v) for v in (a, b)]
            self.chord(f"gutter/{side}-{i}", "valley_run", *ends, self.look["seat"]["valley_run"], size[1], size[2])

    def shut(self, side: str) -> None:
        half = self.cell.reach("east" if side in ("north", "south") else "north")
        top = self.height(self.cell.reach(side)) - self.profile.thick / 2
        self.wall(f"head/{side}", side, (-half, half), (top, top))

    def wall(self, key: str, side: str, ends: tuple[float, float], tops: tuple[float, float], low: float | None = None, flush: bool = False) -> None:
        d, g = SIDES[side], self.profile.gable
        t, low = self.cell.reach(side), self.profile.wall_top - 0.05 if low is None else low
        out = t + (g / 2 if side in self.cover.over and not flush else 0.0)
        (a, b), e = ends, (abs(d[1]), abs(d[0]))
        corners = [(d[0] * r + e[0] * v, d[1] * r + e[1] * v) for v, r in ((a, t - g / 2), (b, t - g / 2), (b, out), (a, out))]
        rise = (tops[1] - tops[0]) / (b - a)
        self.hull(key, "gable", H.column(corners, (low, 0.0, 0.0), [(tops[0] - rise * a, rise * e[0], rise * e[1])]), self.look["gable"])

    def closed(self, side: str) -> None:
        for fall in ACROSS["x" if side in ("east", "west") else "z"]:
            for i, (t0, t1) in enumerate(pairwise(self.breaks)):
                spots = self.spots(fall, t0, t1)
                self.wall(f"gable/{side}-{fall}-{i}", side, (spots[0][0], spots[1][0]), (spots[0][1], spots[1][1]))
            if side in self.cover.gables and fall in self.cover.over and fall not in self.cover.gables:
                self.past_end(f"gable/{side}-{fall}-{len(self.breaks) - 1}", side, fall, (fall, side) in self.cover.short)

    def spots(self, fall: str, t0: float, t1: float) -> list[tuple[float, float]]:
        sign = 1.0 if sum(SIDES[fall]) > 0 else -1.0
        return sorted((round(sign * t, 6), self.height(t) - self.profile.thick / 2) for t in (t0, t1))

    def past_end(self, key: str, side: str, fall: str, flush: bool) -> None:
        under = self.profile.wall_top + self.look["sizes"]["eave_run"][1] - 0.1
        if self.height(self.half) - self.profile.thick / 2 - under <= 0.1:
            return
        spots = self.spots(fall, self.half, self.far(fall))
        self.wall(key, side, (spots[0][0], spots[1][0]), (max(spots[0][1], under + 0.001), max(spots[1][1], under + 0.001)), under, flush)

    def gable(self, side: str) -> None:
        falls = ACROSS["x" if side in ("east", "west") else "z"]
        d = SIDES[side]
        size = self.look["sizes"]["verge_run"]
        at = self.end(side)
        self.closed(side)
        for fall in falls if side in self.cover.over else ():
            f = SIDES[fall]
            last = self.cell.reach(fall) if (fall, side) in self.cover.short else self.far(fall)
            stops = [t for t in self.breaks if t <= last]
            if last > stops[-1] + 1e-6:
                stops.append(last)
            for i, (t0, t1) in enumerate(pairwise(stops)):
                ends = [(d[0] * at + f[0] * t, self.height(t), d[1] * at + f[1] * t) for t in (t0, t1)]
                foot = "verge_foot_" + ("right" if (d[1] * f[0] - d[0] * f[1]) > 0 else "left")
                part = self.look.get("verge") or (foot if t1 > self.half + 1e-6 else "verge_run")
                self.chord(f"verge/{side}-{fall}-{i}", part, *ends, self.look["seat"]["verge_run"], size[1], size[2],
                           out=d, extra=0.06)
        if side in self.cover.over and self.half == CELL_UNITS / 2.0 and side not in self.cover.met:
            wide, deep = self.look["sizes"]["gable_light"]
            t = self.cell.reach(side) + self.profile.gable / 2 + deep / 2 - 0.15
            for i, (along, up, high) in enumerate(self.look["lights"]):
                self.piece(f"light/{side}-{i}", "gable_light", (d[0] * t + abs(d[1]) * along, self.profile.wall_top + up, d[1] * t + abs(d[0]) * along),
                           (wide, high, deep), math.degrees(math.atan2(d[0], d[1])))
        if side in self.cover.over:
            size = self.look["sizes"]["spire"]
            back = at - size[2] / 2
            self.piece(f"spire/{side}/anchor", "spire", (d[0] * back, self.height(0.0) + self.look["seat"]["spire"], d[1] * back), tuple(size), 0.0, shape="anchor")


def rows_of(cover: Cover, profile: Profile, look: dict, inner: set[tuple[str, str]] = frozenset()) -> list[dict]:
    return Rows(cover, profile, look, frozenset(inner)).build()


def inner_corners(held: list[Cover]) -> dict[str, set[tuple[str, str]]]:
    at = {(c.cell.x, c.cell.y): c for c in held if c.cell.whole}
    out: dict[str, set] = {c.cell.key: set() for c in held}
    for cover in at.values():
        for side in cover.ridge:
            other = at[beside(cover.cell, side)]
            for fall in (s for s in SIDES if s not in (side, FACING[side])):
                if fall in cover.over and fall in other.ridge:
                    out[cover.cell.key].add((fall, side))
        for one in ACROSS["z"]:
            for two in ACROSS["x"]:
                if one in cover.ridge and two in cover.ridge and two in at[beside(cover.cell, one)].over and one in at[beside(cover.cell, two)].over:
                    out[cover.cell.key].add((one, two))
    return out
