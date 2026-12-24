from __future__ import annotations

import functools
import hashlib
import json
import math
from dataclasses import dataclass, field, replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FAMILY = "home"
PITCH = math.tan(math.radians(48.0))
SIDES = {"zp": 0.0, "xp": 90.0, "zn": 180.0, "xn": 270.0}
FACING = {"south": 0.0, "east": 90.0, "north": 180.0, "west": 270.0}
FOOT = 0.44
FOOT_DEEP = 1.4
SKIN = {"log": 0.1, "board": 0.05, "lap": 0.05}
RUN = 2.0
INNER = 1.0
WINDOW = (1.0, 1.95)
WINDOW_AT = 1.5
DORMER = 1.3
CORNER = 3.7
EAVE = 0.45
MATE = {"xp": "xn", "xn": "xp"}
END = {"left": "xn", "right": "xp"}


@functools.cache
def table() -> dict:
    return json.loads((ROOT / "data" / "house_kit" / "homes.json").read_text(encoding="utf-8"))


def pick(options: list, *words):
    seed = hashlib.sha256("|".join(map(str, words)).encode()).digest()
    return options[int.from_bytes(seed[:4], "big") % len(options)]


def said(words_of: dict[str, list[str]], text: str) -> str:
    return next((key for key, words in words_of.items() if any(word in text for word in words)), "")


@dataclass(frozen=True)
class Look:
    kind: str
    length: float
    depth: float
    high: float
    front: str
    door: str
    shift: float
    wall: str
    paint: str
    trim: str
    shutter: str
    straw: str
    ends: tuple[str, str]
    porch: bool
    dormer: bool
    chimney: str
    extra: str
    open_sides: tuple[str, ...]


def spec_of(kind: str, text: str) -> dict:
    spec = table()["types"][kind]
    grand = spec.get("grand", {})
    return spec | grand if any(word in text for word in grand.get("words", ())) else spec


def look_of(kind: str, seed: str, text: str = "", open_sides: tuple[str, ...] = ("back", "left", "right")) -> Look:
    spec = spec_of(kind, text)
    choose = lambda name, options: pick(options, seed, name)
    wall = said(table()["said_walls"], text) if said(table()["said_walls"], text) in spec["walls"] else choose("wall", spec["walls"])
    paint = said(table()["said_paint"], text) if wall != "log" else ""
    smoke = choose("chimney", spec["chimney"])
    sides = [side for side in ("left", "right") if side in open_sides] or ["left", "right"]
    if smoke == "end":
        smoke = choose("chimney side", sides) if spec["front"] == "long" else "ridge"
    ends = [choose("roof", spec["ends"])] * 2
    if smoke in ("left", "right"):
        ends[smoke == "right"] = "gable"
    shift = choose("shift", spec["shift"])
    dormer = choose("dormer", spec.get("dormer", [""])) == "dormer"
    return Look(kind, choose("length", spec["length"]), choose("depth", spec["depth"]), spec["high"], spec["front"], spec["door"], shift, wall,
                paint or ("" if wall == "log" else choose("paint", table()["paints"][wall])), table()["trims"]["painted" if paint and wall == "lap" else "plain"],
                choose("shutter", table()["shutters"]), choose("straw", table()["straws"]), tuple(ends), choose("porch", spec["porch"]) == "porch", dormer, smoke,
                choose("extra", spec["extras"]), tuple(open_sides))


def turned(point: tuple[float, float, float], yaw: float) -> tuple[float, float, float]:
    x, y, z = point
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x * c + z * s, y, -x * s + z * c


@dataclass
class Build:
    look: Look
    seed: str
    rows: list[dict] = field(default_factory=list)
    joined: str = ""
    holds: bool = True

    def __post_init__(self) -> None:
        self.half = {"zp": self.look.depth / 2, "zn": self.look.depth / 2, "xp": self.look.length / 2, "xn": self.look.length / 2}
        self.wide = {"zp": self.look.length, "zn": self.look.length, "xp": self.look.depth, "xn": self.look.depth}
        self.scale = self.look.depth / table()["spans"][table()["types"][self.look.kind]["span"]]
        self.rise = self.look.depth / 2 * PITCH
        self.front = "zp" if self.look.front == "long" else "xp"
        self.reach = {side: (-wide / 2, wide / 2) for side, wide in self.wide.items()}
        if self.joined:
            first, last = self.reach[self.front]
            self.reach[self.front] = (first + self.look.depth, last) if self.joined == "xn" else (first, last - self.look.depth)

    def lay(self, key: str, part: str, at: tuple[float, float, float], yaw: float = 0.0, size: tuple[float, float, float] = (0.0, 0.0, 0.0), material: str = "home_timber",
            colour: str = "", roll: float = 0.0, pitch: float = 0.0, role: str = "exterior", shape: str = "anchor") -> None:
        row = {"key": f"{self.seed}/{key}", "part": part, "shape": shape, "role": role, "layer": "walls", "origin": list(at), "size": list(size), "yaw": yaw, "pitch": pitch, "material": material}
        if roll:
            row["roll"] = roll
        if colour:
            row["colour"] = colour
        self.rows.append(row)

    def on(self, side: str, along: float, up: float, out: float = 0.0) -> tuple[float, float, float]:
        return turned((along, up, self.half[side] + out), SIDES[side])

    def wall(self, side: str, lo: float, hi: float) -> None:
        look, count = self.look, max(1, round((hi - lo) / RUN))
        step, high = (hi - lo) / count, look.high - FOOT + 0.08
        for i in range(count):
            self.lay(f"wall/{side}/{lo:.1f}/{i}", f"home_{look.wall}_wall", self.on(side, lo + (i + 0.5) * step, FOOT - 0.08 + high / 2), SIDES[side], (step, high, 0.0),
                     "home_log" if look.wall == "log" else "home_board", look.paint)

    def footing(self, side: str, lo: float, hi: float, top: float = 0.0) -> None:
        count = max(1, round((hi - lo) / RUN))
        step = (hi - lo) / count
        for i in range(count):
            self.lay(f"foot/{side}/{lo:.1f}/{i}", "home_foot", self.on(side, lo + (i + 0.5) * step, top), SIDES[side], (step, 0.0, 0.0), "home_stone")

    def beam(self, key: str, side: str, a: tuple[float, float], b: tuple[float, float], wide: float = 0.2, deep: float = 0.16, out: float = 0.06) -> None:
        (x0, y0), (x1, y1) = a, b
        lean = math.degrees(math.atan2(y1 - y0, x1 - x0))
        self.lay(f"beam/{side}/{key}", "home_timber", self.on(side, (x0 + x1) / 2, (y0 + y1) / 2, out), SIDES[side], (math.dist(a, b), wide, deep), "home_timber", self.look.trim, lean)

    def window(self, side: str, along: float) -> None:
        out = SKIN[self.look.wall]
        self.lay(f"window/{side}/{along:.1f}", "home_window", self.on(side, along, WINDOW_AT, out), SIDES[side], material="home_paint", colour=self.look.shutter)
        self.lay(f"pane/{side}/{along:.1f}", "window_pane", self.on(side, along, WINDOW_AT, out + 0.005), SIDES[side], (0.88, 0.98, 0.08), "glass", shape="box")

    def windows(self, side: str, lo: float, hi: float, count: int) -> None:
        fits = min(count, int((hi - lo) / WINDOW[1]))
        for i in range(fits):
            self.window(side, round(lo + (hi - lo) * (i + 0.5) / fits, 2))

    def door(self) -> None:
        look, side = self.look, self.front
        wide, high = table()["doors"][look.door]
        at = look.shift
        self.lay("door/frame", "home_door_frame" if look.door == "home" else "barn_door_frame", self.on(side, at, high / 2, SKIN[look.wall]), SIDES[side], (0.0, 0.0, 0.0), "home_timber", look.trim)
        half = wide / 2 + 0.12
        first, last = self.reach[side]
        self.wall(side, first, at - half)
        self.wall(side, at + half, last)
        self.footing(side, first, at - half - 0.08)
        self.footing(side, at + half + 0.08, last)
        self.footing(side, at - half - 0.08, at + half + 0.08, -0.47)
        head = {"home": 2.36, "barn": 2.86}[look.door]
        if look.front == "long" and look.high - EAVE * PITCH - head > 0.2:
            for i in range(3):
                step = (look.high - head) / 3
                self.beam(f"over{i}", side, (at - half - 0.06, head + (i + 0.5) * step), (at + half + 0.06, head + (i + 0.5) * step), step + 0.06, 0.09, 0.0)
                self.rows[-1] |= {"material": "home_board", "colour": look.paint}
        hinge = turned((at - wide / 2, high / 2, self.half[side]), SIDES[side])
        self.lay("door/leaf", "door_leaf", self.on(side, at, high / 2), SIDES[side], (wide, high, 0.09), "oak", look.shutter if look.door == "home" and look.paint else "6b5138", shape="box")
        self.rows[-1] |= {"pivot": list(hinge), "axis": 1}
        self.hall(side, at, wide, high)
        if look.porch:
            self.lay("door/porch", "home_porch", self.on(side, at, 0.0, SKIN[look.wall]), SIDES[side], material="home_stone")

    def hall(self, side: str, at: float, wide: float, high: float) -> None:
        leaf = wide if wide <= table()["one_leaf"] else wide / 2
        deep, across = leaf + 0.5, wide + 0.6
        spots = {"back": ((at, high / 2, -0.12 - deep), (across, high, 0.1)), "roof": ((at, high + 0.06, -0.12 - deep / 2), (across, 0.1, deep)),
                 "left": ((at - across / 2, high / 2, -0.12 - deep / 2), (0.1, high, deep)), "right": ((at + across / 2, high / 2, -0.12 - deep / 2), (0.1, high, deep))}
        for name, ((x, y, out), size) in spots.items():
            self.lay(f"door/hall/{name}", "home_dark", self.on(side, x, y, out), SIDES[side], size, "home_paint", "2a211a", shape="box")
        self.lay("door/hall/floor", "home_dark", self.on(side, at, 0.02, -0.06 - deep / 2), SIDES[side], (across, 0.04, deep), "home_board", "6b5138", shape="box")

    def walls(self) -> None:
        look, spec = self.look, table()["types"][self.look.kind]
        self.door()
        half_door = table()["doors"][look.door][0] / 2 + (0.92 if look.porch else 0.35)
        around = {"zp": {"zp": "front", "xp": "right", "zn": "back", "xn": "left"}, "xp": {"xp": "front", "zn": "right", "xn": "back", "zp": "left"}}[self.front]
        for side, word in around.items():
            if side == self.joined:
                continue
            first, last = self.reach[side]
            if side == self.front:
                spare = sorted(((first + 0.25, look.shift - half_door), (look.shift + half_door, last - 0.25)), key=lambda gap: gap[0] - gap[1])
                left = spec["windows"]["front"]
                for i, (lo, hi) in enumerate(spare):
                    share = math.ceil(left / 2) if i == 0 else left - math.ceil(left / 2)
                    self.windows(side, lo, hi, share)
                continue
            self.wall(side, first, last)
            self.footing(side, first, last)
            stack = look.chimney == word
            wood = word == "back" if look.extra else False
            if word in look.open_sides and not stack and not wood:
                self.windows(side, first + 0.25, last - 0.25, spec["windows"]["back" if word == "back" else "side"])

    def corners(self) -> None:
        look = self.look
        for sx, sz, yaw in ((1, 1, 0.0), (1, -1, 90.0), (-1, -1, 180.0), (-1, 1, 270.0)):
            if self.joined == ("xp" if sx > 0 else "xn") and (sz > 0 or not self.holds):
                continue
            x, z = sx * look.length / 2, sz * look.depth / 2
            self.lay(f"corner/{sx}{sz}/foot", "home_foot_corner", (x, 0.0, z), yaw + 180.0, material="home_stone")
            tall = look.high - FOOT + 0.08
            if look.wall == "log":
                self.lay(f"corner/{sx}{sz}", "home_log_corner", (x - sx * 0.02, FOOT - 0.08 + tall / 2, z - sz * 0.02), yaw, (0.0, tall, 0.0), "home_log")
                continue
            for turn, side in ((0.0, "z"), (90.0, "x")):
                out = (0.0, 0.0, sz * 0.05) if side == "z" else (sx * 0.05, 0.0, 0.0)
                self.lay(f"corner/{sx}{sz}/{side}", "home_timber", (x - sx * 0.05 + out[0], FOOT - 0.08 + tall / 2, z - sz * 0.05 + out[2]),
                         turn if (sz if side == "z" else sx) > 0 else turn + 180.0, (tall, 0.27, 0.2), "home_timber", look.trim, 90.0)

    def gables(self) -> None:
        look = self.look
        for side, end in (("xn", look.ends[0]), ("xp", look.ends[1])):
            if side == self.joined:
                continue
            self.lay(f"gable/{side}", f"home_{look.wall}_gable{'_half' if end == 'half' else ''}", self.on(side, 0.0, look.high), SIDES[side], (look.depth, self.rise * 2.0, 0.0),
                     "home_log" if look.wall == "log" else "home_board", look.paint)
            if look.wall != "log":
                self.beam("tie", side, (-look.depth / 2 - 0.05, look.high), (look.depth / 2 + 0.05, look.high), 0.24, 0.2)
            if table()["types"][look.kind].get("frame"):
                self.frame(side)
        if table()["types"][look.kind].get("hatch"):
            side = self.front if look.front == "gable" else MATE.get(self.joined, "xp")
            self.lay("hatch", "home_hatch", self.on(side, 0.0, look.high + 0.95, 0.06), SIDES[side], material="home_board", colour=look.paint)

    def frame(self, side: str) -> None:
        look, half = self.look, self.look.depth / 2
        for hand in (-1, 1):
            self.beam(f"rafter{hand}", side, (hand * (half + 0.1), look.high - 0.12), (0.0, look.high + self.rise - 0.04), 0.2, 0.17)
            self.beam(f"strut{hand}", side, (hand * half * 0.55, look.high + 0.05), (hand * half * 0.3, look.high + self.rise * 0.62), 0.15, 0.14)
        self.beam("collar", side, (-half * 0.42, look.high + self.rise * 0.58), (half * 0.42, look.high + self.rise * 0.58), 0.17, 0.18)
        if side == self.front:
            self.beam("rail-l", side, (-half + 0.1, 1.35), (-1.6, 1.35), 0.15, 0.13)
            self.beam("rail-r", side, (1.6, 1.35), (half - 0.1, 1.35), 0.15, 0.13)
            return
        for hand in (-1, 1):
            self.beam(f"post{hand}", side, (hand * half * 0.36, 0.4), (hand * half * 0.36, look.high), 0.2, 0.15)
            self.beam(f"brace{hand}", side, (hand * (half - 0.1), look.high - 1.1), (hand * half * 0.4, look.high - 0.1), 0.15, 0.13)

    def long_frame(self) -> None:
        look = self.look
        if not table()["types"][look.kind].get("frame"):
            return
        for side in ("zp", "zn"):
            if side == self.front:
                continue
            count = max(2, round(look.length / 2.6))
            step = look.length / count
            for i in range(1, count):
                x = -look.length / 2 + i * step
                self.beam(f"post{i}", side, (x, 0.4), (x, look.high), 0.2, 0.15)
            for hand in (-1, 1):
                self.beam(f"brace{hand}", side, (hand * (look.length / 2 - 0.1), 1.2), (hand * (look.length / 2 - step + 0.2), look.high - 0.15), 0.15, 0.13)

    def roof(self) -> None:
        look, span = self.look, table()["types"][self.look.kind]["span"]
        tall, deep = 8.0 * self.scale, 8.0 * self.scale
        lo, hi = (hand * (look.length / 2 - (look.depth / 2 + CORNER * self.scale if self.joined == side else INNER)) for hand, side in ((-1, "xn"), (1, "xp")))
        count = max(1, round((hi - lo) / 2.3))
        step = (hi - lo) / count
        for i in range(count):
            self.lay(f"roof/run{i}", f"home_thatch_run_{span}", (lo + (i + 0.5) * step, look.high, 0.0), pick([0.0, 180.0], self.seed, "run", i), (step, tall, deep), "home_thatch", look.straw)
        for hand, end in ((-1, look.ends[0]), (1, look.ends[1])):
            if self.joined == ("xp" if hand > 0 else "xn"):
                continue
            self.lay(f"roof/end{hand}", f"home_thatch_{end}_{span}", (hand * look.length / 2, look.high, 0.0), 0.0 if hand > 0 else 180.0, (0.0, tall, deep), "home_thatch", look.straw)
        crest = look.high + self.rise + 0.45
        if look.chimney:
            tall_stack = crest + 0.75
            hand = {"left": -1, "right": 1}.get(look.chimney, 0)
            at = (hand * (look.length / 2 + 0.3), 0.0, 0.0) if hand else (pick([-1, 1], self.seed, "stack") * look.length * 0.22, 0.0, -0.15)
            self.lay("chimney", "home_chimney", at, 90.0, (0.0, 12.3 * tall_stack / 6.1, 0.0), "home_stone")
        if look.dormer:
            x = round((lo + hi) / 2, 2) if self.joined else round(-look.shift * 0.9, 2) if abs(look.shift) > 0.5 else pick([-1.9, 1.9], self.seed, "dormer")
            y = look.high + DORMER
            self.lay("dormer", "home_dormer", (x, y, look.depth / 2 - 0.35), material="home_board", colour=look.paint)
            self.lay("dormer/pane", "window_pane", (x, y + 0.08, look.depth / 2 - 0.32), 0.0, (0.66, 0.84, 0.08), "glass", shape="box")

    def extras(self) -> None:
        look = self.look
        if look.extra != "wood_stack":
            return
        free = [side for side, word in (("xn", "left"), ("xp", "right")) if look.chimney != word and word in look.open_sides] or ["zn"]
        side = pick(free, self.seed, "wood")
        self.lay("wood", "home_wood_stack", self.on(side, pick([-0.5, 0.5], self.seed, "wood at"), 0.0, 0.42), SIDES[side], material="home_log")

    def made(self) -> list[dict]:
        self.walls()
        self.corners()
        self.gables()
        self.long_frame()
        self.roof()
        self.extras()
        return self.rows


def plan(kind: str, seed: str, side: str, text: str = "", open_sides: tuple[str, ...] = ("back", "left", "right")) -> dict:
    return laid(look_of(kind, seed, text, open_sides), seed, side)


def moved(rows: list[dict], yaw: float, shift: tuple[float, float] = (0.0, 0.0)) -> list[dict]:
    for row in rows:
        for name in ("origin", "pivot"):
            if name in row:
                x, y, z = turned(tuple(row[name]), yaw)
                row[name] = [round(v + by if by else v, 4) for v, by in ((x, shift[0]), (y, 0.0), (z, shift[1]))]
        row["yaw"] = round((row["yaw"] + yaw) % 360.0, 2)
        row["size"] = [round(v, 4) for v in row["size"]]
        for name in ("roll", "pitch"):
            if name in row:
                row[name] = round(row[name], 2)
    return rows


def laid(look: Look, seed: str, side: str) -> dict:
    build = Build(look, seed.rpartition(":")[2])
    yaw = FACING[side] - SIDES[build.front]
    rows = moved(build.made(), yaw)
    foot = turned(build.on(build.front, look.shift, 0.0), yaw)
    return {"key": f"home-{look.kind}", "family": FAMILY, "placements": rows, "door_foot": [round(v, 4) for v in foot], "door_side": side, "look": look.__dict__ | {"seed": seed}}


def heading(side: str) -> tuple[int, int]:
    x, _, z = turned((0.0, 0.0, 1.0), FACING[side])
    return round(x), round(z)


@dataclass(frozen=True)
class Wing:
    look: Look
    side: str
    joined: str
    middle: tuple[float, float]


def wings_of(kind: str, seed: str, sides: tuple[str, str], text: str = "", open_sides: tuple[tuple[str, ...], ...] = (("back", "left", "right"),) * 2) -> tuple[Wing, Wing]:
    spec, found = table()["joined"][kind], []
    for at, name in enumerate(("main", "second")):
        side, other = sides[at], sides[1 - at]
        yaw = FACING[side]
        x, _, z = turned((1.0, 0.0, 0.0), yaw)
        joined = "xn" if (round(x), round(z)) == heading(other) else "xp"
        free = "right" if joined == "xn" else "left"
        look = look_of(spec[name], seed, text, tuple(word for word in open_sides[at] if word in ("back", free)))
        chimney = free if look.chimney in END else look.chimney
        ends = ["gable", "gable"]
        ends[free == "right"] = "gable" if chimney == free else look.ends[0]
        look = replace(look, shift=look.shift if free == "right" else -look.shift, chimney=chimney, ends=tuple(ends), porch=False)
        out = (look.length - look.depth) / 2
        found.append(Wing(look, side, joined, tuple(out * v for v in heading(other))))
    main, second = found
    if len({(wing.look.depth, wing.look.high) for wing in found}) > 1:
        raise ValueError(f"{kind}: the two wings share one roof, so one depth and one height")
    return main, replace(second, look=replace(second.look, wall=main.look.wall, paint=main.look.paint, trim=main.look.trim, straw=main.look.straw))


def foot_of(wing: Wing) -> tuple[float, float]:
    x, _, z = turned((wing.look.shift, 0.0, wing.look.depth / 2), FACING[wing.side])
    return x + wing.middle[0], z + wing.middle[1]


def yard(wing: Wing, name: str) -> list[dict]:
    look, build = wing.look, Build(wing.look, name, joined=wing.joined)
    free = 1 if wing.joined == "xn" else -1
    wide, _ = table()["doors"][look.door]
    count = max(1, round((wide + 0.7) / 1.8))
    for i in range(count):
        step = max(1.8, wide + 0.7) / count
        build.lay(f"paving/{i}", "home_paving", build.on("zp", look.shift + (i - (count - 1) / 2) * step, 0.0, 0.12), 0.0, (step, 0.0, 0.0), "home_stone")
    for part, (along, out, turn) in table()["types"][look.kind].get("yard", {}).items():
        at = (free * (look.length / 2 + out), 0.0, along) if part == "home_hay" else (look.shift + free * along, 0.0, look.depth / 2 + out)
        build.lay(part.removeprefix("home_"), part, at, turn, material="home_thatch" if part == "home_hay" else "home_timber")
    return build.rows


def laid_wings(kind: str, wings: tuple[Wing, Wing], seed: str) -> dict:
    name, rows, doors = seed.rpartition(":")[2], [], []
    for wing, mark in zip(wings, ("main", "second"), strict=True):
        build = Build(wing.look, f"{name}/{mark}", joined=wing.joined, holds=mark == "main")
        made = [*build.made(), *yard(wing, f"{name}/{mark}/yard")]
        rows += moved(made, FACING[wing.side], wing.middle)
        x, z = foot_of(wing)
        doors.append({"foot": [round(x, 4), 0.0, round(z, 4)], "side": wing.side, "leaf": f"{name}/{mark}/door/leaf"})
    look = wings[0].look
    build = Build(look, f"{name}/corner")
    (ax, az), (bx, bz) = (heading(wing.side) for wing in wings)
    turn = next(yaw for yaw in (0.0, 90.0, 180.0, 270.0) if {tuple(round(v) for v in turned(arm, yaw)[::2]) for arm in ((1.0, 0.0, 0.0), (0.0, 0.0, 1.0))} == {(ax, az), (bx, bz)})
    size = 8.0 * build.scale
    build.lay("roof", f"home_thatch_corner_{table()['types'][look.kind]['span']}", (0.0, look.high, 0.0), turn, (size, size, size), "home_thatch", look.straw)
    tall, at = look.high - FOOT + 0.08, look.depth / 2 + 0.05
    build.lay("post", "home_timber", ((ax + bx) * at, FOOT - 0.08 + tall / 2, (az + bz) * at), 0.0, (tall, 0.22, 0.2), "home_timber", look.trim, 90.0)
    body = [[round(v, 4) for v in (x - w / 2, z - d / 2, x + w / 2, z + d / 2)] for wing in wings for x, z in (wing.middle,)
            for w, d in ((wing.look.length, wing.look.depth) if heading(wing.side)[1] else (wing.look.depth, wing.look.length),)]
    return {"key": f"home-{kind.replace(' ', '-')}", "family": FAMILY, "placements": rows + moved(build.rows, 0.0), "door_foot": doors[0]["foot"], "door_side": doors[0]["side"],
            "inset": table()["joined"][kind]["inset"], "doors": doors, "body": body, "look": {"joined": kind, "seed": seed, "wings": [wing.look.__dict__ for wing in wings]}}
