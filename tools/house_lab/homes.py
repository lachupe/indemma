from __future__ import annotations

import functools
import hashlib
import json
import math
from dataclasses import dataclass, field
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

    def __post_init__(self) -> None:
        self.half = {"zp": self.look.depth / 2, "zn": self.look.depth / 2, "xp": self.look.length / 2, "xn": self.look.length / 2}
        self.wide = {"zp": self.look.length, "zn": self.look.length, "xp": self.look.depth, "xn": self.look.depth}
        self.scale = self.look.depth / table()["spans"][table()["types"][self.look.kind]["span"]]
        self.rise = self.look.depth / 2 * PITCH
        self.front = "zp" if self.look.front == "long" else "xp"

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
        self.wall(side, -self.wide[side] / 2, at - half)
        self.wall(side, at + half, self.wide[side] / 2)
        self.footing(side, -self.wide[side] / 2, at - half - 0.08)
        self.footing(side, at + half + 0.08, self.wide[side] / 2)
        self.footing(side, at - half - 0.08, at + half + 0.08, -0.47)
        hinge = turned((at - wide / 2, high / 2, self.half[side]), SIDES[side])
        self.lay("door/leaf", "door_leaf", self.on(side, at, high / 2), SIDES[side], (wide, high, 0.09), "oak", look.shutter if look.door == "home" and look.paint else "6b5138", shape="box")
        self.rows[-1] |= {"pivot": list(hinge), "axis": 1}
        self.hall(side, at, wide, high)
        if look.porch:
            self.lay("door/porch", "home_porch", self.on(side, at, 0.0, SKIN[look.wall]), SIDES[side], material="home_stone")
        elif look.door == "home":
            self.beam("door-hood", side, (at - wide * 0.72, high + 0.14), (at + wide * 0.72, high + 0.14), 0.24, 0.28, SKIN[look.wall] + 0.14)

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
            edge = self.wide[side] / 2 - 0.25
            if side == self.front:
                spare = sorted(((-edge, look.shift - half_door), (look.shift + half_door, edge)), key=lambda gap: gap[0] - gap[1])
                left = spec["windows"]["front"]
                for i, (lo, hi) in enumerate(spare):
                    share = math.ceil(left / 2) if i == 0 else left - math.ceil(left / 2)
                    self.windows(side, lo, hi, share)
                continue
            self.wall(side, -self.wide[side] / 2, self.wide[side] / 2)
            self.footing(side, -self.wide[side] / 2, self.wide[side] / 2)
            stack = look.chimney == word
            wood = word == "back" if look.extra else False
            if word in look.open_sides and not stack and not wood:
                self.windows(side, -edge, edge, spec["windows"]["back" if word == "back" else "side"])

    def corners(self) -> None:
        look = self.look
        for sx, sz, yaw in ((1, 1, 0.0), (1, -1, 90.0), (-1, -1, 180.0), (-1, 1, 270.0)):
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
        around = {"zp": {"xn": "left", "xp": "right"}, "xp": {"xn": "back", "xp": "front"}}[self.front]
        for side, end in (("xn", look.ends[0]), ("xp", look.ends[1])):
            self.lay(f"gable/{side}", f"home_{look.wall}_gable{'_half' if end == 'half' else ''}", self.on(side, 0.0, look.high), SIDES[side], (look.depth, self.rise * 2.0, 0.0),
                     "home_log" if look.wall == "log" else "home_board", look.paint)
            if look.wall != "log":
                self.beam("tie", side, (-look.depth / 2 - 0.05, look.high), (look.depth / 2 + 0.05, look.high), 0.24, 0.2)
            if table()["types"][look.kind].get("frame"):
                self.frame(side)
            word = around[side]
            has_hatch = bool(table()["types"][look.kind].get("hatch")) and side == self.front
            has_windows = any(table()["types"][look.kind]["windows"].values())
            if end == "gable" and word in look.open_sides and look.chimney != word and not has_hatch and has_windows:
                out = SKIN[look.wall]
                up = round(look.high + min(self.rise * 0.36, 0.85), 3)
                self.lay(f"gable_window/{side}", "home_window", self.on(side, 0.0, up, out), SIDES[side], material="home_paint", colour=look.shutter)
                self.lay(f"gable_pane/{side}", "window_pane", self.on(side, 0.0, up, out + 0.005), SIDES[side], (0.88, 0.98, 0.08), "glass", shape="box")
        if table()["types"][look.kind].get("hatch"):
            self.lay("hatch", "home_hatch", self.on(self.front, 0.0, look.high + 0.95, 0.06), SIDES[self.front], material="home_board", colour=look.paint)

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
        lo, hi = -look.length / 2 + INNER, look.length / 2 - INNER
        count = max(1, round((hi - lo) / 2.3))
        step = (hi - lo) / count
        for i in range(count):
            self.lay(f"roof/run{i}", f"home_thatch_run_{span}", (lo + (i + 0.5) * step, look.high, 0.0), pick([0.0, 180.0], self.seed, "run", i), (step, tall, deep), "home_thatch", look.straw)
        for hand, end in ((-1, look.ends[0]), (1, look.ends[1])):
            self.lay(f"roof/end{hand}", f"home_thatch_{end}_{span}", (hand * look.length / 2, look.high, 0.0), 0.0 if hand > 0 else 180.0, (0.0, tall, deep), "home_thatch", look.straw)
        crest = look.high + self.rise + 0.45
        if look.chimney:
            tall_stack = crest + 0.75
            hand = {"left": -1, "right": 1}.get(look.chimney, 0)
            at = (hand * (look.length / 2 + 0.3), 0.0, 0.0) if hand else (pick([-1, 1], self.seed, "stack") * look.length * 0.22, 0.0, -0.15)
            self.lay("chimney", "home_chimney", at, 90.0, (0.0, 12.3 * tall_stack / 6.1, 0.0), "home_stone")
        if look.dormer:
            x = round(-look.shift * 0.9, 2) if abs(look.shift) > 0.5 else pick([-1.9, 1.9], self.seed, "dormer")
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


def laid(look: Look, seed: str, side: str) -> dict:
    build = Build(look, seed.rpartition(":")[2])
    rows = build.made()
    yaw = FACING[side] - SIDES[build.front]
    for row in rows:
        for name in ("origin", "pivot"):
            if name in row:
                row[name] = [round(v, 4) for v in turned(tuple(row[name]), yaw)]
        row["yaw"] = round((row["yaw"] + yaw) % 360.0, 2)
        row["size"] = [round(v, 4) for v in row["size"]]
        for name in ("roll", "pitch"):
            if name in row:
                row[name] = round(row[name], 2)
    foot = turned(build.on(build.front, look.shift, 0.0), yaw)
    return {"key": f"home-{look.kind}", "family": FAMILY, "placements": rows, "door_foot": [round(v, 4) for v in foot], "door_side": side, "look": look.__dict__ | {"seed": seed}}
