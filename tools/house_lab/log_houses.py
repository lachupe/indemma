from __future__ import annotations

import functools
import hashlib
import itertools
import json
import math
import random
import sys
from dataclasses import dataclass, replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import plots, plots_beside

TABLE = ROOT / "data" / "house_kit" / "log_houses.json"
SIDES = {"south": (2, 1.0, 0.0), "east": (0, 1.0, 90.0), "north": (2, -1.0, 180.0), "west": (0, -1.0, 270.0)}
FRAMED = ("stud", "mid_rail", "brace", "top_rail", "sill_beam", "window_hood", "post_outside", "jetty_bracket", "joist_end", "joist_head", "storey_course")
LOG, FOOT, STRAW, STONE = "vale_log", "home_foot", "home_thatch", "home_stone"
LOG_MATERIAL, TIMBER = "home_log", "home_timber"
THICK, EAVE_LIFT, LEAST = 0.42, 0.62, 0.9
LONGEST, JOINT = 7.4, 1.1
COURSE_JITTER, THINNEST, THICKEST = 0.012, 0.95, 1.08
DOOR_FREE, WINDOW_FREE = 0.02, 0.01
SHUTTER = (0.76, 1.8, 0.05)
LOFT_WINDOW = (2.1, 1.3, 0.4)
STACK_OVER = 1.1
BESIDE = -0.16
PANELS = ("wall", "wall_half", "plain_end")
INSET = 0.015
SUNK, UPPER_SUNK = 0.6, 0.145
SHORTEST = 0.2
CASING = 0.3
WINDOW_CASING, CASING_PROUD, TUCK = 0.15, 0.03, 0.03
SLIMMEST = 0.82


@functools.lru_cache(maxsize=1)
def table() -> dict:
    return json.loads(TABLE.read_text(encoding="utf-8"))


def outermost(face: float, faces: list[float]) -> float:
    return max(other for other in faces if other - face <= plots_beside.WALL_FACE + 0.001)


def pick(options: list, *words):
    seed = hashlib.sha256("|".join(map(str, words)).encode()).digest()
    return options[int.from_bytes(seed[:4], "big") % len(options)]


def house_of(plot: plots.Plot) -> str:
    """The house a design is of, whichever of its ways are open: its form, look and neighbours."""
    return replace(plot, cells={cell: {} for cell in plot.cells}, closed={}, hidden={}, hidden_front=(), low={}).name


@functools.lru_cache(maxsize=1)
def houses() -> dict[str, dict]:
    found = {house_of(plots.Plot.read(design)): row for design, row in table()["houses"].items()}
    if len(found) != len(table()["houses"]):
        raise ValueError("log_houses: two designs are one house")
    return found


def look_of(name: str) -> dict:
    held = houses().get(name)
    if held is None:
        raise ValueError(f"no log house of the design {name}: give it a row in {TABLE.relative_to(ROOT)}, then python3 -m tools.house_lab.log_parts and python3 -m tools.house_lab.plot_houses")
    return {**table()["plain"], "blind": [], "loft": [], **held}


@dataclass(frozen=True)
class Roof:
    """A thatch over the rectangle x0..x1, z0..z1, its ridge along `axis`; `top` is where the walls end, `ends` its low and its high end along the ridge."""
    x0: float
    x1: float
    z0: float
    z1: float
    top: float
    axis: str
    ends: tuple[str, str]
    pitch: float
    wear: float
    seed: str

    @property
    def long(self) -> tuple[float, float]:
        return (self.x0, self.x1) if self.axis == "x" else (self.z0, self.z1)

    @property
    def cross(self) -> tuple[float, float]:
        return (self.z0, self.z1) if self.axis == "x" else (self.x0, self.x1)

    @property
    def half(self) -> float:
        return (self.cross[1] - self.cross[0]) / 2

    @property
    def rise(self) -> float:
        return math.tan(math.radians(self.pitch))

    @property
    def eave(self) -> float:
        return self.top + EAVE_LIFT - 0.75 * self.rise

    def lead(self, end: int) -> float:
        """How far inside its slope a hip starts at the roof's end; a gable has none."""
        return {"hip": 0.0, "half": 0.56 * self.half}.get(self.ends[end], math.inf)

    def ways(self, u: float, v: float) -> tuple[float, ...]:
        """How far (`u` along the ridge, `v` across) lies up each slope: the two long ones, then the two ends."""
        return v - self.cross[0], self.cross[1] - v, u - self.long[0] + self.lead(0), self.long[1] - u + self.lead(1)

    def along(self, x: float, z: float) -> tuple[float, float]:
        return (x, z) if self.axis == "x" else (z, x)

    def at(self, x: float, z: float) -> float:
        ways, soft = self.ways(*self.along(x, z)), 0.55
        low = min(ways)
        depth = low - soft * math.log(sum(math.exp(-(way - low) / soft) for way in ways if way < math.inf)) if low > 0 else low
        rng = self.waves
        (u0, u1), (u, v) = self.long, self.along(x, z)
        share = max(0.0, min(1.0, depth / self.half))
        sag = (0.1 + 0.3 * self.wear) * math.sin(math.pi * max(0.0, min(1.0, (u - u0) / (u1 - u0)))) * share
        swell = sum(tall * math.sin(p * u + q * v + r) for tall, p, q, r in rng) * (0.05 + 0.13 * self.wear)
        return self.eave + max(0.0, depth) * self.rise + 0.16 * math.sin(math.pi * min(1.0, share)) - sag + swell

    @functools.cached_property
    def waves(self) -> tuple:
        rng = random.Random("waves|" + self.seed)
        return tuple((rng.uniform(0.5, 1.0), rng.uniform(0.25, 0.8), rng.uniform(0.25, 0.8), rng.uniform(0.0, math.tau)) for _ in range(4))

    def under(self, x: float, z: float) -> float:
        return self.at(x, z) - THICK


def bounds(rows: list[dict]) -> tuple[float, float, float, float]:
    planes = [row for row in rows if row["part"] == "roof_plane"]
    return (min(p["origin"][0] - p["size"][0] / 2 for p in planes), max(p["origin"][0] + p["size"][0] / 2 for p in planes),
            min(p["origin"][2] - p["size"][2] / 2 for p in planes), max(p["origin"][2] + p["size"][2] / 2 for p in planes))


def roof_of(crown: dict, design: str) -> Roof:
    look = look_of(design)
    return Roof(*(round(v, 4) for v in bounds(crown["placements"])), crown["wall_top"] if not storeys_in(crown) else storeys_in(crown)[1], look["axis"], tuple(look["ends"]), look["pitch"], look["wear"], look["name"])


def storeys_in(crown: dict) -> tuple[float, float] | tuple:
    """The foot and the head of the storey over the ground, where the house has one."""
    upper = [row for row in crown["placements"] if row["key"].startswith("s1/") and row["part"] == "backing"]
    if not upper:
        return ()
    return min(row["origin"][1] - row["size"][1] / 2 for row in upper), max(row["origin"][1] + row["size"][1] / 2 for row in upper)


def side_of(row: dict) -> str:
    return next((side for side, (_axis, _way, yaw) in SIDES.items() if abs((row["yaw"] - yaw + 180.0) % 360.0 - 180.0) < 0.5), "")


@dataclass
class Wall:
    side: str
    face: float
    low: float
    high: float
    foot: float
    top: float
    free: tuple[bool, bool]
    holes: list[tuple[float, float, float, float]]
    held: list[tuple[float, float]]
    ground: bool

    def spot(self, along: float, up: float, out: float = 0.0) -> list[float]:
        axis, way, _yaw = SIDES[self.side]
        at = [along, up, along]
        at[axis] = way * (self.face + out)
        return [round(v, 4) for v in at]


class Build:
    def __init__(self, crown: dict, design: str, around: dict[str, dict]):
        self.crown, self.design, self.look, self.around = crown, design, look_of(design), around
        self.log = table()["log"]
        self.worn = self.look["wear"] >= 0.8
        self.rng = random.Random("logs|" + design)
        self.within = random.Random("inside|" + design)
        colours = table()["colours"]
        self.colour = pick(colours["worn_log" if self.worn else "log"], design, "log")
        self.straw = pick(colours["worn_straw" if self.worn else "straw"], design, "straw")
        self.board = pick(colours["worn_board" if self.worn else "board"], design, "board")
        self.roof = roof_of(crown, design)
        self.heads: dict[str, float] = {}
        self.size = crown["size"]
        self.cells = crown["offsets"]

    def row(self, key: str, part: str, at: list[float], size: tuple, yaw: float, material: str, colour: str = "", shape: str = "anchor", **more) -> dict:
        made = {"key": key, "part": part, "shape": shape, "role": "exterior", "layer": "walls", "origin": [round(v, 4) for v in at], "size": [round(v, 4) for v in size], "yaw": yaw, "pitch": 0.0,
                "material": material, **more}
        return {**made, "colour": colour} if colour else made

    def spread(self, side: str) -> tuple[float, float]:
        axis = 0 if SIDES[side][0] == 2 else 1
        way = 1.0 if axis == 0 else -1.0
        half = 8.0 * self.size[axis]
        middles = [cell[axis] * 2.0 * half * way for cell in self.cells]
        return min(middles) - half, max(middles) + half

    def seams(self, side: str) -> list[float]:
        axis = 0 if SIDES[side][0] == 2 else 1
        way = 1.0 if axis == 0 else -1.0
        middles = sorted({cell[axis] * 16.0 * self.size[axis] * way for cell in self.cells})
        return [(a + b) / 2 for a, b in itertools.pairwise(middles)]

    def ends_of(self, side: str) -> tuple[tuple[str, bool], tuple[str, bool]]:
        low, high = ("west", "east") if SIDES[side][0] == 2 else ("north", "south")
        return tuple((other, not self.around[other]["held"]) for other in (low, high))

    def face_of(self, rows: list[dict], side: str) -> float:
        axis, way, _yaw = SIDES[side]
        found = [way * row["origin"][axis] + (row["size"][2] / 2 if row["shape"] == "box" else 0.0) for row in rows if side_of(row) == side and row["part"] in PANELS]
        return max(found) if found else 0.0

    def wall(self, rows: list[dict], side: str, foot: float, top: float, ground: bool) -> Wall | None:
        face = self.face_of(rows, side)
        if not face:
            return None
        low, high = self.spread(side)
        ends = []
        for (other, free), edge, way in zip(self.ends_of(side), (low, high), (-1.0, 1.0), strict=True):
            reach = self.face_of(rows, other)
            ends.append(way * reach if free and reach else edge)
        held = [(low + a, low + b) for a, b in self.around[side]["held"]]
        holes = []
        axis = 2 - SIDES[side][0]
        for row in rows:
            if row["part"] not in ("window", "door") or not row["key"].endswith("/lintel") or side_of(row) != side:
                continue
            home, at = row["key"].rpartition("/")[0], row["origin"][axis]
            jambs = [r for r in rows if r["key"].rpartition("/")[0] == home and r["key"].endswith(("jamb-left", "jamb-right"))]
            half = max(abs(r["origin"][axis] - at) + r["size"][0] / 2 for r in jambs)
            sill = [r for r in rows if r["key"] == home + "/sill"]
            holes.append((at - half, at + half, sill[0]["origin"][1] - sill[0]["size"][1] / 2 if sill else foot - 1.0, row["origin"][1] + row["size"][1] / 2))
        return Wall(side, face, ends[0], ends[1], foot, top, tuple(free for _other, free in self.ends_of(side)), holes, held if ground else [], ground)

    def spans(self, wall: Wall, y: float, beside: bool = False) -> list[tuple[float, float, bool, bool]]:
        """The stretches a log runs at the height `y`: past a free corner, cut at openings and where a neighbour holds the wall."""
        reach = self.log["radius"] * 0.9
        out = self.past(wall, y)
        low, high = wall.low - (out + self.rng.uniform(-0.06, 0.06)) * wall.free[0], wall.high + (out + self.rng.uniform(-0.06, 0.06)) * wall.free[1]
        cuts = [(a, b) for a, b, y0, y1 in wall.holes if y0 < y + reach and y - reach < y1] + wall.held
        if beside:
            low, high = wall.low, wall.high
            cuts = [cut for cut in cuts if cut not in wall.held] + self.others(wall)
        found, at = [], low
        for a, b in sorted(cuts):
            if a - at > LEAST * 0.3:
                found.append((at, a))
            at = max(at, b)
        if high - at > LEAST * 0.3:
            found.append((at, high))
        return found

    def others(self, wall: Wall) -> list[tuple[float, float]]:
        """What of the wall no neighbour holds."""
        found, at = [], wall.low
        for a, b in sorted(wall.held):
            found.append((at, a))
            at = max(at, b)
        return [(a, b) for a, b in [*found, (at, wall.high)] if b > a]

    def past(self, wall: Wall, y: float) -> float:
        """How far a log at the height `y` runs past a corner: under the eave no further than the thatch covers it."""
        out = self.log["over"] + self.log["radius"]
        if wall.top < self.roof.top:
            return out
        clear = (self.roof.top + EAVE_LIFT - THICK - 0.08 - y - self.log["radius"]) / self.roof.rise
        return max(0.06, min(out, clear))

    def cut(self, low: float, high: float, rng: random.Random | None = None) -> list[tuple[float, float]]:
        count = max(1, math.ceil((high - low) / LONGEST))
        marks = [low, *(low + (high - low) * i / count + (rng or self.rng).uniform(-JOINT, JOINT) for i in range(1, count)), high]
        return list(itertools.pairwise(marks))

    def logs(self, wall: Wall, key: str) -> list[dict]:
        reach, step = self.log["radius"], self.log["step"]
        y = wall.foot + reach * 0.86 - (step / 2 if SIDES[wall.side][0] == 0 else 0.0)
        made, course = [], 0
        made += self.bars(wall, key, y)
        eave = wall.top == self.roof.top and (SIDES[wall.side][0] == 2) == (self.roof.axis == "x")
        while y < wall.top - (0.14 if eave else -0.02):
            for low, high in self.spans(wall, y):
                for i, (a, b) in enumerate(self.cut(low, high)):
                    made.append(self.lay(f"{key}/log/{course}-{low:.1f}/{i}", wall, a, b, y))
            for low, high in self.spans(wall, y, True) if wall.held else ():
                made += [self.lay(f"{key}/beside/{course}-{low:.1f}/{i}", wall, a, b, y, BESIDE) for i, (a, b) in enumerate(self.cut(low, high))]
            y, course = y + step, course + 1
        self.heads[wall.side] = y
        return made

    def bars(self, wall: Wall, key: str, first: float) -> list[dict]:
        """The hewn beam over each opening and under each window, as high as the logs leave open there."""
        reach, step, made = self.log["radius"] * 0.9, self.log["step"], []
        courses = [first + i * step for i in range(40)]
        for a, b, y0, y1 in wall.holes:
            over = min(y for y in courses if y - reach >= y1) - reach
            spots = [(y1 - 0.02, min(over + 0.06, wall.top + 0.1))]
            if y0 > 0.0:
                spots.append((max((y + reach for y in courses if y + reach <= y0), default=wall.foot) - 0.06, y0 + 0.02))
            for low, high in spots:
                if high - low > 0.05:
                    made.append(self.row(f"{key}/bar/{a:.1f}/{low:.2f}", TIMBER, wall.spot((a + b) / 2, (low + high) / 2, 0.14), (b - a + 0.16, max(0.1, high - low), 0.34), SIDES[wall.side][2], "timber", shape="box"))
        return made

    def linings(self, rows: list[dict], side: str) -> list[tuple[float, float, float, float, float]]:
        axis, way, _yaw = SIDES[side]
        along = 2 - axis
        return [(row["origin"][along] - row["size"][0] / 2, row["origin"][along] + row["size"][0] / 2, round(way * row["origin"][axis] - row["size"][2] / 2, 3),
                 row["origin"][1] - row["size"][1] / 2, row["origin"][1] + row["size"][1] / 2)
                for row in rows if row["part"] in PANELS and side_of(row) == side and "post/" not in row["key"] and row["size"][1] > 0.0]

    def lined(self, rows: list[dict], side: str, flat: bool) -> list[tuple[float, float, float, float, float]]:
        own = self.linings(rows, side)
        faces = [panel[2] for panel in own]
        return [(low, high, outermost(face, faces), foot, head) for low, high, face, foot, head in own] if flat else own

    def faced(self, rows: list[dict], side: str, y: float, flat: bool) -> list[tuple[float, float, float]]:
        own = self.lined(rows, side, flat)
        here = sorted(panel for panel in own if panel[3] <= y <= panel[4])
        if not here:
            return []
        runs: list[list[float]] = []
        for low, high, face, _foot, _head in here:
            if runs and abs(runs[-1][2] - face) < 0.001:
                runs[-1][1] = max(runs[-1][1], high)
            else:
                runs.append([low, high, face])
        low, high = ("west", "east") if SIDES[side][0] == 2 else ("north", "south")
        ends = [way * min((panel[2] for panel in self.lined(rows, other, flat)), default=way * edge)
                for other, way, edge in ((low, -1.0, min(panel[0] for panel in own)), (high, 1.0, max(panel[1] for panel in own)))]
        marks = [ends[0], *((a[1] + b[0]) / 2 for a, b in itertools.pairwise(runs)), ends[1]]
        return [(a, b, run[2]) for (a, b), run in zip(itertools.pairwise(marks), runs, strict=True)]

    def inside(self, rows: list[dict], wall: Wall, key: str, sunk: float, runs: list[tuple[float, float, float]] | None = None) -> list[dict]:
        reach, step, axis = self.log["radius"], self.log["step"], SIDES[wall.side][0]
        y = wall.foot + reach * 0.86 - (step / 2 if axis == 0 else 0.0)
        made, course, laid = [], 0, []
        while wall.ground and y - reach > 0.0:
            y -= step
        tucked = CASING - WINDOW_CASING + TUCK
        holes = [(a + tucked, b - tucked, y0, y1) if y0 > 0.0 else (a, b, y0, y1) for a, b, y0, y1 in wall.holes]
        while y < wall.top - reach / 2:
            for start, stop, face in runs or self.faced(rows, wall.side, max(y, wall.foot), wall.ground):
                spans, at = [], start
                for a, b in sorted((a, b) for a, b, y0, y1 in holes if y0 < y < y1):
                    spans.append((at, min(a, stop)))
                    at = max(at, b)
                spans.append((at, stop))
                seams = self.seams(wall.side)
                for low, high in [part for first, last in spans for part in itertools.pairwise([first, *(mark for mark in seams if first < mark < last), last])]:
                    if high - low >= SHORTEST:
                        made += [self.lay(f"{key}/inside/{course}-{face:.2f}-{low:.2f}/{i}", wall, a, b, y, face + reach - INSET - sunk - wall.face, self.within) for i, (a, b) in enumerate(self.cut(low, high, self.within))]
            laid.append(y)
            y, course = y + step, course + 1
        return made if runs else made + self.fillers(rows, wall, key, sunk, laid)

    def fillers(self, rows: list[dict], wall: Wall, key: str, sunk: float, courses: list[float]) -> list[dict]:
        reach, gap, made = self.log["radius"], CASING - WINDOW_CASING, []
        for a, b, y0, y1 in wall.holes:
            face = self.face_at(rows, wall, (a + b) / 2, y1 - CASING)
            if y0 <= 0.0 or face is None:
                continue
            under = max((y + reach for y in courses if y <= y0), default=wall.foot)
            over = min((y - reach for y in courses if y >= y1), default=wall.top)
            thick = SLIMMEST * reach * 2
            for name, short, middle in (("under", y0 + gap - under, y0 + gap + TUCK - thick / 2), ("over", over - (y1 - gap), y1 - gap - TUCK + thick / 2)):
                if short > TUCK:
                    made.append(self.row(f"{key}/inside/{name}-{a:.2f}", LOG, wall.spot((a + b) / 2, middle, face + reach - INSET - sunk - wall.face),
                                         (b - a - 2 * gap, thick, thick), SIDES[wall.side][2], LOG_MATERIAL, self.colour))
        return made

    def face_at(self, rows: list[dict], wall: Wall, along: float, y: float) -> float | None:
        return next((face for low, high, face in self.faced(rows, wall.side, y, wall.ground) if low <= along <= high), None)

    def casings(self, rows: list[dict], wall: Wall, key: str, sunk: float) -> list[dict]:
        reach, step = self.log["radius"], self.log["step"]
        courses = [wall.foot + reach * 0.86 + i * step for i in range(-2, 40)]
        deep = sunk + INSET + reach * (THICKEST - 1.0)
        yaw, made = SIDES[wall.side][2], []
        if SIDES[wall.side][0] == 0:
            courses = [y - step / 2 for y in courses]
        for a, b, y0, y1 in wall.holes:
            face = self.face_at(rows, wall, (a + b) / 2, y1 - CASING)
            if face is None:
                continue
            if y0 > 0.0:
                gap, depth = CASING - WINDOW_CASING, deep + CASING_PROUD
                foot, head = y0 + CASING, y1 - CASING
                parts = [("sill", (a + b) / 2, b - a - 2 * gap, foot - WINDOW_CASING, foot), ("lintel", (a + b) / 2, b - a - 2 * gap, head, head + WINDOW_CASING),
                         ("jamb-left", a + gap + WINDOW_CASING / 2, WINDOW_CASING, foot, head), ("jamb-right", b - gap - WINDOW_CASING / 2, WINDOW_CASING, foot, head)]
            else:
                over = min((y for y in courses if y - reach >= y1), default=wall.top + reach)
                depth = deep
                parts = [("lintel", (a + b) / 2, b - a, y1 - CASING, max(y1, min(over - reach + 0.06, wall.top))),
                         ("jamb-left", a + CASING / 2, CASING, 0.0, y1 - CASING), ("jamb-right", b - CASING / 2, CASING, 0.0, y1 - CASING)]
            for name, along, width, low, high in parts:
                made.append(self.row(f"{key}/casing/{a:.2f}/{name}", TIMBER, wall.spot(along, (low + high) / 2, face - depth / 2 - wall.face), (width, high - low, depth), yaw, "timber", shape="box"))
        return made

    def lay(self, key: str, wall: Wall, a: float, b: float, y: float, out: float = 0.02, rng: random.Random | None = None) -> dict:
        rng = rng or self.rng
        thick = 2 * self.log["radius"] * rng.uniform(THINNEST, THICKEST)
        yaw = SIDES[wall.side][2] + (180.0 if rng.random() < 0.5 else 0.0)
        return self.row(key, LOG, wall.spot((a + b) / 2, y + rng.uniform(-COURSE_JITTER, COURSE_JITTER), out), (b - a, thick, thick), yaw % 360.0, LOG_MATERIAL, self.colour)

    def footing(self, wall: Wall, key: str) -> list[dict]:
        doors = [(a - 0.05, b + 0.05) for a, b, y0, _y1 in wall.holes if y0 < 0.0]
        found, at = [(a, b, BESIDE) for a, b in wall.held], wall.low - 0.16 * wall.free[0]
        for a, b in sorted(doors + wall.held):
            found.append((at, a, 0.2))
            at = max(at, b)
        found.append((at, wall.high + 0.16 * wall.free[1], 0.2))
        made = []
        for low, high, out in found:
            count = max(1, round((high - low) / 2.2))
            step = (high - low) / count
            if high - low < 0.35:
                continue
            made += [self.row(f"{key}/foot/{low:.1f}/{i}", FOOT, wall.spot(low + (i + 0.5) * step, 0.0, out), (step, 0.0, 0.0), SIDES[wall.side][2], STONE) for i in range(count)]
        return made

    def shutters(self, rows: list[dict]) -> list[dict]:
        made = []
        for row in [r for r in rows if r["part"] == "window" and r["key"].endswith("/lintel")]:
            side, home = side_of(row), row["key"].rpartition("/")[0]
            axis, way, yaw = SIDES[side]
            face = self.face_of(rows, side)
            pane = next(r for r in rows if r["key"] == home + "/glass")
            for hand, tail in ((-1.0, "shutter-l"), (1.0, "shutter-r")):
                at = [row["origin"][0], pane["origin"][1], row["origin"][2]]
                at[2 - axis] += hand * (row["size"][0] / 2 + 0.72) * (1.0 if side in ("south", "west") else -1.0)
                at[axis] = way * (face + 0.02 + self.log["radius"] + 0.04)
                made.append({**self.row(f"{home}/{tail}", "shutter", at, SHUTTER, yaw, "plank", self.board, shape="box"), "role": "detail"})
        return made

    def blinded(self, rows: list[dict], ground: bool) -> list[dict]:
        blind = set(self.look["blind"]) if ground else set()
        homes = {row["key"].rpartition("/")[0] for row in rows if row["part"] == "window" and row["shape"] == "anchor" and side_of(row) in blind}
        if ground:
            for side in SIDES:
                low, axis = self.spread(side)[0], 2 - SIDES[side][0]
                homes |= {row["key"].rpartition("/")[0] for row in rows if row["part"] == "window" and row["shape"] == "anchor" and side_of(row) == side
                          and any(low + a - 1.0 < row["origin"][axis] < low + b + 1.0 for a, b in self.around[side]["held"])}
        return [row for row in rows if row["key"].rpartition("/")[0] not in homes and not any(row["key"].startswith(home + "/") for home in homes)]

    def storey(self, rows: list[dict], foot: float, top: float, ground: bool) -> tuple[list[dict], dict[str, list[dict]]]:
        kept = self.blinded([row for row in rows if row["part"] not in FRAMED and row["part"] != "shutter"], ground)
        prefix = "" if ground else "s1/"
        laid = {}
        for side in SIDES:
            wall = self.wall(rows, side, foot, top, ground)
            if wall is None:
                continue
            seen = {row["key"].rpartition("/")[0] for row in kept if row["part"] == "window"}
            wall.holes = [hole for hole in wall.holes if hole[2] < 0.0 or any(row["key"].rpartition("/")[0] in seen and side_of(row) == side for row in kept if row["key"].endswith("/lintel"))]
            laid[side] = self.logs(wall, prefix + side) + (self.footing(wall, prefix + side) if ground else []) + self.inside(kept, wall, prefix + side, SUNK if ground else UPPER_SUNK) \
                + self.casings(kept, wall, prefix + side, SUNK if ground else UPPER_SUNK)
        for row in self.shutters(kept):
            laid[side_of(row)].append(row)
        return kept, laid

    def partitions(self) -> dict[tuple[int, str], list[dict]]:
        sizes = [16.0 * share for share in self.size]
        taken = [tuple(cell) for cell in self.cells]
        made = {}
        for index, (x, y) in enumerate(taken):
            centre = (x * sizes[0], -y * sizes[1])
            for side, (axis, way, _yaw) in SIDES.items():
                across = 0 if axis == 0 else 1
                if ((x + way, y) if axis == 0 else (x, y - way)) not in taken:
                    continue
                face = way * centre[across] + sizes[across] / 2 - 0.3
                run = centre[1 - across] - sizes[1 - across] / 2 + 0.3, centre[1 - across] + sizes[1 - across] / 2 - 0.3, face
                wall = Wall(side, face, run[0], run[1], self.log["foot"], self.crown["wall_top"], (False, False), [], [], True)
                made[index, side] = self.inside([], wall, f"partition-{index}/{side}", SUNK, [run])
        return made

    def gable(self, end: int, face: float) -> list[dict]:
        roof, top, step, reach = self.roof, self.roof.top, self.log["step"], self.log["radius"]
        side = (("west", "east") if roof.axis == "x" else ("north", "south"))[end]
        wall = Wall(side, face, 0.0, 0.0, top, top, (True, True), [], [], False)
        middle = sum(roof.cross) / 2
        point = lambda v: (SIDES[side][1] * face, v) if roof.axis == "x" else (v, SIDES[side][1] * face)
        cap = lambda v: roof.under(*point(v)) - 0.06
        made, y, course = [], self.heads[side], 0
        reachable = [middle + roof.half * (i / 60.0) for i in range(61)]
        while True:
            fits = [v for v in reachable if cap(v) > y + reach * 0.8]
            if not fits or fits[-1] - middle < 0.5:
                break
            low, high = 2 * middle - fits[-1], fits[-1]
            made += [self.lay(f"roof/logs-{end}/{course}/{i}", wall, a, b, y) for i, (a, b) in enumerate(self.cut(low, high))]
            y, course = y + step, course + 1
        made.append(self.backing(side, face, cap))
        if side in self.look["loft"]:
            high = min(top + 2.3, max(cap(middle) - 1.3, top + 1.2))
            made.append(self.row(f"roof/loft-{end}/window", "home_window", wall.spot(middle, high, reach + 0.03), LOFT_WINDOW, SIDES[side][2], TIMBER))
            made.append(self.row(f"roof/loft-{end}/glass", "blind_glass", wall.spot(middle, high, reach + 0.045), (0.88, 0.98, 0.08), SIDES[side][2], "glass", shape="box"))
        return made

    def backing(self, side: str, face: float, cap) -> dict:
        low, high = self.roof.cross[0] + 0.8, self.roof.cross[1] - 0.8
        marks = [low + (high - low) * i / 8 for i in range(9)]
        heads = [max(self.roof.top + 0.02, cap(v) + 0.1) for v in marks]
        ring = [(marks[0], self.roof.top - 0.1), (marks[-1], self.roof.top - 0.1), *reversed(list(zip(marks, heads, strict=True)))]
        axis, way, _yaw = SIDES[side]
        spot = lambda v, y, d: [round(p, 4) for p in ((way * (face + d), y, v) if axis == 0 else (v, y, way * (face + d)))]
        points = [spot(v, y, d) for d in (-0.3, -0.05) for v, y in ring]
        count = len(ring)
        faces = [list(range(count)), list(range(count, 2 * count)), *([i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count))]
        middle = [sum(p[i] for p in points) / len(points) for i in range(3)]
        size = [max(p[i] for p in points) - min(p[i] for p in points) for i in range(3)]
        return {"key": f"roof/gable-{side}", "part": "gable", "shape": "hull", "role": "cutaway", "layer": "roof", "origin": [round(v, 4) for v in middle], "size": [round(v, 4) for v in size], "yaw": 0.0, "pitch": 0.0,
                "material": "plank", "colour": "54402f", "points": [[round(p[i] - middle[i], 4) for i in range(3)] for p in points], "faces": faces}

    def stack(self) -> list[dict]:
        if "chimney" not in self.look:
            return []
        x, z = self.look["chimney"]
        meets = self.roof.at(x, z)
        top = max(self.roof.at(*((x, sum(self.roof.cross) / 2) if self.roof.axis == "x" else (sum(self.roof.cross) / 2, z))) + STACK_OVER, meets + 2.0)
        low = self.roof.top - 0.6
        shaft = {"layer": "roof", "role": "solid", "yaw": 0.0, "pitch": 0.0, "material": "stone"}
        return [{"key": "roof/chimney", "part": "chimney", "shape": "box", "origin": [x, round((low + top) / 2, 4), z], "size": [1.3, round(top - low, 4), 1.3], **shaft},
                {"key": "roof/chimney/anchor", "part": "chimney_foot", "shape": "anchor", "origin": [x, round(meets - 0.05, 4), z], "size": [0.0, 0.0, 0.0], **shaft},
                {"key": "roof/chimney/cap", "part": "chimney_cap", "shape": "box", "origin": [x, round(top + 0.1, 4), z], "size": [1.6, 0.2, 1.6], **shaft},
                {"key": "roof/chimney/pot", "part": "chimney_pot", "shape": "cylinder", "origin": [x, round(top + 0.52, 4), z], "size": [0.45, 0.64, 0.45], **shaft, "material": "red_brick"}]

    def sign(self, faces: dict[str, float]) -> list[dict]:
        side = self.look.get("sign")
        if not side:
            return []
        wall = Wall(side, faces[side], 0.0, 0.0, 0.0, 0.0, (True, True), [], [], False)
        return [self.row(f"{side}/board/board", "sign_board", wall.spot(0.0, 4.02, self.log["radius"] + 0.1), (1.7, 0.5, 0.09), SIDES[side][2], "plank", "b99a6c", shape="box")]

    def small_window(self, faces: dict[str, float]) -> list[dict]:
        side = self.look.get("small_window")
        if not side:
            return []
        wall = Wall(side, faces[side], 0.0, 0.0, 0.0, 0.0, (True, True), [], [], False)
        low, _high = self.spread(side)
        at, out = (low - 1.5) / 2 - 0.1, self.log["radius"]
        return [self.row(f"{side}/lookout/window", "home_window", wall.spot(at, 1.95, out + 0.03), LOFT_WINDOW, SIDES[side][2], TIMBER, "7a6a56"),
                self.row(f"{side}/lookout/glass", "blind_glass", wall.spot(at, 1.95, out + 0.045), (0.88, 0.98, 0.08), SIDES[side][2], "glass", shape="box")]

    def dressed(self) -> dict:
        crown, before = self.crown, self.crown["miniature_ground"]
        faces = {side: self.face_of(before, side) for side in SIDES}
        kept, laid = self.storey(before, self.log["foot"], crown["wall_top"], True)
        for row in self.sign(faces) + self.small_window(faces):
            laid[side_of(row)].append(row)
        between = self.partitions()
        ground = kept + [{**row, "ground": True} for rows in (*laid.values(), *between.values()) for row in rows]
        at = {row["key"]: i for i, row in enumerate(ground)}
        if len(at) != len(ground):
            raise ValueError(f"{self.design}: two rows of its ground bear one key")
        for room, sides in crown["frames"].items():
            for side, frame in sides.items():
                old = [before[i]["key"] for i in frame["rows"]]
                frame["rows"] = [at[key] for key in old if key in at] + [at[row["key"]] for row in laid.get(side, ()) if self.room_at(row, side) == room]
        for (index, side), rows in between.items():
            list(crown["frames"].values())[index][side] = {"out": 0.0, "way": [], "rows": [at[row["key"]] for row in rows]}
        crown["miniature_ground"] = ground
        crown["finish"].update(framing=[], recess=True)
        upper = [row for row in crown["placements"] if not row["key"].startswith("roof/") and row["part"] not in FRAMED]
        over = storeys_in(crown)
        if over:
            shown, more = self.storey(crown["placements"], over[0] - 0.12, over[1], False)
            upper = [row for row in shown if not row["key"].startswith("roof/")] + [row for side in more for row in more[side]]
            faces = {side: self.face_of(crown["placements"], side) for side in SIDES}
        roof = [self.row("roof/thatch/lid", "vale_thatch_" + self.roof.seed, [0.0, 0.0, 0.0], (1.0, 1.0, 1.0), 0.0, STRAW, self.straw, layer="roof", role="cutaway")]
        for end, side in enumerate(("west", "east") if self.roof.axis == "x" else ("north", "south")):
            roof += self.gable(end, abs(faces[side]))
        crown["placements"] = upper + roof + self.stack()
        return crown

    def room_at(self, row: dict, side: str) -> str:
        x, z = row["origin"][0], row["origin"][2]
        wide, deep = (16.0 * share for share in self.size)
        cell = min(self.cells, key=lambda offset: abs(offset[0] * wide - x) + abs(offset[1] * deep + z))
        return list(self.crown["frames"])[self.cells.index(cell)]


def dress(crown: dict, plot: plots.Plot) -> dict:
    return Build(crown, house_of(plot), plot.around).dressed()
