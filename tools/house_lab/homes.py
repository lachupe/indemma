from __future__ import annotations

import functools
import hashlib
import json
import math
import re
from dataclasses import dataclass, field, replace
from pathlib import Path
from typing import NamedTuple

from tools.house_lab import door_iron, door_view, rough, rough_houses

ROOT = Path(__file__).resolve().parents[2]
FAMILY = "home"
PITCH = math.tan(math.radians(48.0))
SIDES = {"zp": 0.0, "xp": 90.0, "zn": 180.0, "xn": 270.0}
FACING = {"south": 0.0, "east": 90.0, "north": 180.0, "west": 270.0}
COMPASS = ("south", "east", "north", "west")
LOCAL_SIDES = ("front", "right", "back", "left")
FOOT = 0.44
FOOT_DEEP = 1.4
BARN_FRAME = 3.7
SKIN = {"log": 0.1, "board": 0.05, "lap": 0.05, "mud": 0.05, "patch": 0.06, "stone": 0.06}
RUN = 2.0
INNER = 1.0
WINDOW = (1.0, 1.95)
WINDOW_AT = 1.5
DORMER = 1.3
CASING = {"home": 0.28, "barn": 0.322, "barn_gate": 0.322, "barn_slim": 0.322}
EAVE_OUT, EAVE_DOWN = 0.75, 0.505
ROUGH_SIDES = {"zp": "south", "xp": "east", "zn": "north", "xn": "west"}
PATCH_TONES = ("958672", "74695a", "635648", "a3947d", "52463a")


@functools.cache
def table() -> dict:
    return json.loads((ROOT / "data" / "house_kit" / "homes.json").read_text(encoding="utf-8"))


def pick(options: list, *words):
    seed = hashlib.sha256("|".join(map(str, words)).encode()).digest()
    return options[int.from_bytes(seed[:4], "big") % len(options)]


def said(words_of: dict[str, list[str]], text: str) -> str:
    return next((key for key, words in words_of.items() if any(word in text for word in words)), "")


def compass_to_local(direction: str, facing: str) -> str:
    step = (COMPASS.index(direction) - COMPASS.index(facing)) % 4
    return LOCAL_SIDES[step]


class WindowGroup(NamedTuple):
    side: str
    count: int
    hand: int
    storey: int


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
    window_sides: tuple[str, ...] | None = None
    footing: bool = True
    shutters: bool = True
    wear: tuple[str, ...] = ()
    extra_doors: tuple[str, ...] = ()
    window_groups: tuple[WindowGroup, ...] = ()
    doorways: tuple[tuple[str, float], ...] = ()
    elven: bool = False

    @classmethod
    def from_saved(cls, saved: dict) -> Look:
        fields = {key: tuple(value) if isinstance(value, list) else value for key, value in saved.items() if key != "seed"}
        fields["window_groups"] = tuple(WindowGroup(*group) for group in fields.get("window_groups", ()))
        fields["doorways"] = tuple((word, at) for word, at in fields.get("doorways", ()))
        return cls(**fields)


def fitted(look: Look, opening: list[float], kind: str) -> Look:
    """The barn door as wide as the way lets it be: a pair where the game hangs that kind of leaf as a pair, else one leaf."""
    if not look.door.startswith("barn"):
        return look
    if opening[0] < table()["doors"]["barn"][0]:
        return replace(look, door="barn_slim")
    return replace(look, door="barn" if kind == door_iron.PAIRED else "barn_gate")


def leaves_of(door: str) -> int:
    return 1 if table()["doors"][door][0] <= table()["one_leaf"] or door in table()["whole_leaves"] else 2


def spec_of(kind: str, text: str) -> dict:
    spec = table()["types"][kind]
    grand = spec.get("grand", {})
    return spec | grand if any(word in text for word in grand.get("words", ())) else spec


WORN_BARN = ("chinks", "rot", "roof_patch", "hanging_hatch", "worn")


def _wear_of(low: str) -> tuple[str, ...]:
    tags = []
    if "broken door" in low or ("hinges rusted and broken" in low and "doorway stands empty" not in low):
        tags.append("broken_door")
    if "holes in the roof" in low or "roof has several holes" in low or "roof is badly damaged" in low or ("roughly thatched" in low and "leak" in low):
        tags.append("roof_holes")
    if "roof is badly damaged" in low:
        tags.append("attic_baffle")
    if any(w in low for w in ("rotted walls", "walls are rotting", "stages of decay", "floor is rotten", "splintery planks")):
        tags.append("rot")
    if any(w in low for w in ("chinks in the wooden walls", "holes in the wall", "rotted walls", "cracks in the walls", "cracks between the wooden panels")):
        tags.append("chinks")
    if "walls are rotting" in low or "beginning to fall apart" in low:
        tags.append("fallen_shutter")
    if any(w in low for w in ("decades of abandonment", "last much longer", "dilapidated", "holes in the roof", "roughly thatched", "cracks between the wooden panels")):
        tags.append("patched_thatch")
    if any(w in low for w in ("paint has peeled", "decades of abandonment", "last much longer")):
        tags.append("faded")
    if "burned out" in low or "burned and charred" in low:
        tags.append("burned")
    if "planks have been nailed to cover the windows" in low or "boarded up" in low or "boarded-up" in low:
        tags.append("boarded_windows")
    if any(w in low for w in ("abandoned", "dilapidated", "decrepit", "decayed", "rotting", "rotted", "last much longer", "crickety", "primitive", "broken door", "cracks between the wooden panels")):
        tags.append("worn")
    if "small barn" in low and "for many years" in low:
        for t in WORN_BARN:
            if t not in tags:
                tags.append(t)
    return tuple(tags)


def fallen_of(look: Look) -> str:
    words = [tag.partition(":")[2] for tag in look.wear if tag.startswith("fallen:")]
    return next((side for side, word in sides_of(look).items() if words and word == words[0]), "")


def _round_window_spec(wear: tuple[str, ...]) -> dict[str, int]:
    out: dict[str, int] = {}
    for tag in wear:
        if tag.startswith("round_windows:"):
            _, side, count = tag.split(":", 2)
            out[side] = int(count)
    return out


def look_of(kind: str, seed: str, text: str = "", open_sides: tuple[str, ...] = ("back", "left", "right"), facing: str = "south") -> Look:
    spec = spec_of(kind, text)
    low = text.lower()
    choose = lambda name, options: pick(options, seed, name)
    wall = said(table()["said_walls"], low) if said(table()["said_walls"], low) in spec["walls"] else choose("wall", spec["walls"])
    paint = said(table()["said_paint"], low) if wall != "log" else ""
    footing = True
    shutters = True
    window_sides: tuple[str, ...] | None = None
    wear = _wear_of(low)

    if "white stone" in low:
        wall = "stone"
        paint = "dcd8ce"
    elif any(w in low for w in ("built from stone", "stone walls", "made out of stone", "made of stone")):
        wall = "stone"
        paint = "b8b4aa"
    elif "mud" in low and ("timber" in low or "frame" in low):
        wall = "mud"
        paint = "b9a482"
    elif any(w in low for w in ("pieces of wood in different stages of decay", "rotting and decaying wood", "burned out hut", "cracks between the wooden panels", "seen its best times")) or ("tiny shack" in low and "holes in the wall" in low):
        wall = "patch"
        paint = "2d2824" if "burned" in low else "8a7a62"
        footing = False
        shutters = False
    elif "weather-beaten grey" in low or "weather- beaten grey" in low or "walls look grey" in low:
        wall = "board"
        paint = "7d7a73"

    if "tiny shack" in low or "built in a hurry" in low or "poorly constructed" in low:
        footing = False
        shutters = False

    m_exc = re.search(r"no windows?[^.]*?except[^.]*?\b(north|south|east|west)(?:ern)?\b", low)
    m_pair = re.search(r"one window each on the (north|south|east|west)(?:ern)? and (north|south|east|west)(?:ern)?", low)
    m_one = re.search(r"a small window faces (north|south|east|west)", low)
    if m_exc:
        window_sides = (compass_to_local(m_exc.group(1), facing),)
        if "small" in low:
            shutters = False
    elif m_one:
        window_sides = (compass_to_local(m_one.group(1), facing),)
        shutters = False
    elif re.search(r"\bno windows?\b", low) and not re.search(r"window (?:by|on|in|facing|which)", low):
        window_sides = ()
        shutters = False
    elif m_pair:
        window_sides = (compass_to_local(m_pair.group(1), facing), compass_to_local(m_pair.group(2), facing))

    m_round = re.search(r"two small,\s*round windows\s+(?:sit|are|face)\s+(?:in|on)\s+the\s+(north|south|east|west)(?:ern)?\s+wall", low)
    if m_round:
        wear = wear + (f"round_windows:{compass_to_local(m_round.group(1), facing)}:2",)
    round_sides = _round_window_spec(wear)

    smoke = choose("chimney", spec["chimney"])
    if ("very primitive" in low or "tiny shack" in low or "made of dirt" in low or "poorly constructed" in low or "burned out hut" in low or "rotting and decaying wood" in low) and not any(w in low for w in ("fireplace", "hearth", "stove", "chimney")):
        smoke = ""
    sides = [side for side in ("left", "right") if side in open_sides and (window_sides is None or side not in window_sides) and side not in round_sides] or ["left", "right"]
    if smoke == "end":
        smoke = "ridge" if (window_sides is not None and all(s in window_sides for s in ("left", "right"))) or spec["front"] != "long" else choose("chimney side", sides)
    ends = [choose("roof", spec["ends"])] * 2
    if smoke in ("left", "right"):
        ends[smoke == "right"] = "gable"
    shift = choose("shift", spec["shift"])
    dormer = False if window_sides is not None else choose("dormer", spec.get("dormer", [""])) == "dormer"
    shutter_col = choose("shutter", table()["shutters"])
    if "faded" in wear:
        if "green and red" in low:
            paint = "7b8473"
            shutter_col = "7e564e"
        elif not paint and wall != "log":
            paint = "8a8275"
    wall_paint = paint or ("" if wall == "log" else choose("paint", table()["paints"].get(wall, table()["paints"]["board"])))
    porch = False if not footing else choose("porch", spec["porch"]) == "porch"
    length = 7.2 if kind == "barn" and "small barn" in low else choose("length", spec["length"])
    depth = 4.8 if kind == "barn" and "small barn" in low else choose("depth", spec["depth"])
    high = 2.5 if kind == "barn" and "small barn" in low else spec["high"]
    return Look(kind, length, depth, high, spec["front"], spec["door"], shift, wall,
                wall_paint, table()["trims"]["painted" if paint and wall == "lap" else "plain"],
                shutter_col, choose("straw", table()["straws"]), tuple(ends), porch, dormer, smoke,
                choose("extra", spec["extras"]), tuple(open_sides), window_sides, footing, shutters, wear)


def turned(point: tuple[float, float, float], yaw: float) -> tuple[float, float, float]:
    x, y, z = point
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x * c + z * s, y, -x * s + z * c


def front_of(look: Look) -> str:
    return "zp" if look.front == "long" else "xp"


def sides_of(look: Look) -> dict[str, str]:
    return {"zp": {"zp": "front", "xp": "right", "zn": "back", "xn": "left"}, "xp": {"xp": "front", "zn": "right", "xn": "back", "zp": "left"}}[front_of(look)]


def halves(look: Look) -> dict[str, float]:
    return {"zp": look.depth / 2, "zn": look.depth / 2, "xp": look.length / 2, "xn": look.length / 2}


def wall_of(look: Look, word: str) -> str:
    return next(side for side, held in sides_of(look).items() if held == word)


def is_rough(look: Look) -> bool:
    return "roof_holes" in look.wear or look.wall == "patch" or "sag" in look.wear


class Eaves(NamedTuple):
    """What the eaves of a home are cut back by, and the height of its wall plate."""
    cut: float
    plate: float


def eaves_of(look: Look, seed: str) -> Eaves:
    """Where the eaves would hang before the casing of a doorway on a long side they are cut back first, a fifth of their reach at most, and the wall plate rises by what is still lacking."""
    doors = [(front_of(look), look.door), *((wall_of(look, word), look.door) for word, _ in look.doorways), *((wall_of(look, word), "home") for word in look.extra_doors)]
    if is_rough(look):
        wide, high = table()["doors"][look.door]
        side = ROUGH_SIDES[front_of(look)]
        middle, face = -look.shift if front_of(look) == "xp" else look.shift, halves(look)[front_of(look)] * door_view.SIDES[side][1]
        lay = lambda cut, lift: Build(replace(look, high=look.high + lift), seed, cut=cut).made()
        _, cut, lift = door_view.cleared(lay, lambda rows: door_view.lacking(rows, [door_view.cased(rows, side, middle, wide, high, face)]), rough_houses.EAVES["ramshackle"])
        return Eaves(cut, round(look.high + lift, 2))
    scale = look.depth / table()["spans"]["narrow" if look.depth <= 5.0 else "wide"]
    half, rise, down = look.depth / 2, look.depth / 2 * PITCH, EAVE_DOWN * scale
    lacking = max((table()["doors"][door][1] + CASING[door] + down - look.high for side, door in doors if side in ("zp", "zn")), default=0.0)
    if lacking <= 0:
        return Eaves(0.0, look.high)
    gain = (rise + down) / (half + EAVE_OUT * scale)
    cut = min(door_view.most_cut(EAVE_OUT * scale), math.ceil(lacking / gain * 100 - 1e-6) / 100)
    return Eaves(cut, round(look.high + max(0.0, math.ceil((lacking - cut * gain) * 100 - 1e-6) / 100), 2))


def doorway_at(look: Look, word: str, along: float, out: float) -> float:
    front, side = front_of(look), wall_of(look, word)
    point = turned((look.shift + along, 0.0, halves(look)[front] + out), SIDES[front])
    reach = (look.length if side in ("zp", "zn") else look.depth) / 2 - table()["doors"][look.door][0] / 2 - 0.37
    return round(max(-reach, min(reach, turned(point, -SIDES[side])[0])), 2)


def doorway_spot(look: Look, word: str, at: float) -> tuple[float, float]:
    front, side = front_of(look), wall_of(look, word)
    point = turned((at, 0.0, halves(look)[side]), SIDES[side])
    local = turned(point, -SIDES[front])
    return local[0] - look.shift, local[2] - halves(look)[front]


@dataclass
class Build:
    look: Look
    seed: str
    rows: list[dict] = field(default_factory=list)
    opened: bool = False
    rough: tuple | None = None
    cut: float = 0.0

    def __post_init__(self) -> None:
        self.half = halves(self.look)
        self.wide = {"zp": self.look.length, "zn": self.look.length, "xp": self.look.depth, "xn": self.look.depth}
        self.span = "narrow" if self.look.depth <= 5.0 else "wide"
        self.scale = self.look.depth / table()["spans"][self.span]
        self.rise = self.look.depth / 2 * PITCH
        self.kept = 1 - self.cut / (self.look.depth / 2 + EAVE_OUT * self.scale)
        self.front = front_of(self.look)
        self.fallen = fallen_of(self.look)
        if self.fallen and (self.fallen[0] != "z" or self.span != "wide"):
            raise ValueError(f"{self.seed}: only a long side of a wide house can fall")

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
        look = self.look
        base_y = (FOOT - 0.08) if look.footing else 0.0
        high = look.high - base_y
        if look.wall == "stone":
            self.lay(f"wall/{side}/{lo:.1f}/stone", "home_stone_wall", self.on(side, (lo + hi) / 2, base_y + high / 2, -0.02), SIDES[side], (hi - lo, high, 0.22), "stone", look.paint, shape="box")
            return
        if look.wall == "mud":
            self.lay(f"wall/{side}/{lo:.1f}/mud", "home_mud", self.on(side, (lo + hi) / 2, base_y + high / 2, -0.02), SIDES[side], (hi - lo, high, 0.18), "clay", look.paint, shape="box")
            self.beam(f"sill/{lo:.1f}", side, (lo, base_y + 0.1), (hi, base_y + 0.1), 0.22, 0.2, 0.04)
            self.beam(f"plate/{lo:.1f}", side, (lo, look.high - 0.1), (hi, look.high - 0.1), 0.22, 0.2, 0.04)
            posts = max(1, round((hi - lo) / 1.9))
            for i in range(1, posts):
                x = lo + (hi - lo) * i / posts
                self.beam(f"mpost/{lo:.1f}/{i}", side, (x, base_y), (x, look.high), 0.2, 0.18, 0.04)
            if hi - lo > 2.0:
                self.beam(f"mbrace/{lo:.1f}", side, (lo + 0.15, base_y + 0.15), (lo + 1.15, look.high - 0.15), 0.16, 0.16, 0.04)
            return
        if look.wall == "patch":
            self.lay(f"wall/{side}/{lo:.1f}/back", "home_patch_back", self.on(side, (lo + hi) / 2, base_y + high / 2, -0.04), SIDES[side], (hi - lo, high, 0.14), "home_board", "4a3e33", shape="box")
            cols = max(2, round((hi - lo) / 0.55))
            step = (hi - lo) / cols
            for i in range(cols):
                x = lo + (i + 0.5) * step
                tone = pick(list(PATCH_TONES), self.seed, "patch", side, round(lo, 1), i)
                lean = pick([-3.5, -1.8, 0.0, 2.2, 4.0], self.seed, "lean", side, round(lo, 1), i)
                dh = pick([-0.12, -0.04, 0.0, 0.04], self.seed, "dh", side, round(lo, 1), i)
                self.lay(f"wall/{side}/{lo:.1f}/p{i}", "home_patch", self.on(side, x, base_y + (high + dh) / 2, 0.03), SIDES[side], (step * 0.92, high + dh, 0.07), "home_board", tone, roll=lean, shape="box")
            for k in range(max(1, int((hi - lo) / 2.2))):
                hx = lo + (hi - lo) * (k + 0.45) / max(1, int((hi - lo) / 2.2))
                hy = pick([0.75, 1.35, 1.95], self.seed, "holey", side, round(lo, 1), k)
                self.lay(f"hole/{side}/{lo:.1f}/{k}", "home_hole", self.on(side, hx, hy, 0.075), SIDES[side], (0.34, 0.28, 0.05), "home_paint", "16110d", roll=pick([-8.0, 6.0], self.seed, "hr", side, k), shape="box")
            return
        count = max(1, round((hi - lo) / RUN))
        step = (hi - lo) / count
        for i in range(count):
            self.lay(f"wall/{side}/{lo:.1f}/{i}", f"home_{look.wall}_wall", self.on(side, lo + (i + 0.5) * step, base_y + high / 2), SIDES[side], (step, high, 0.0),
                     "home_log" if look.wall == "log" else "home_board", look.paint)
        if ("chinks" in look.wear or "rot" in look.wear) and hi - lo > 1.2:
            out = SKIN[look.wall] + 0.025
            n = max(1, int((hi - lo) / 2.6))
            for k in range(n):
                cx = lo + (hi - lo) * (k + 0.5) / n
                if side == self.front and abs(cx - look.shift) < 2.2:
                    continue
                if look.wall == "log":
                    cy = pick([0.82, 1.26, 1.7], self.seed, "chinky", side, round(lo, 1), k)
                    self.lay(f"chink/{side}/{lo:.1f}/{k}", "home_hole", self.on(side, cx, cy, out), SIDES[side], (0.68, 0.09, 0.05), "home_paint", "16110d", shape="box")
                else:
                    cy = pick([1.1, 1.55], self.seed, "chinky", side, round(lo, 1), k)
                    if "chinks" in look.wear:
                        self.lay(f"chink/{side}/{lo:.1f}/{k}", "home_hole", self.on(side, cx, cy, out), SIDES[side], (0.11, 0.92, 0.05), "home_paint", "16110d", roll=pick([-2.0, 2.0], self.seed, "cr", side, k), shape="box")
                    if "rot" in look.wear:
                        self.lay(f"rot/{side}/{lo:.1f}/{k}", "home_patch", self.on(side, cx + 0.24, base_y + high * 0.48, out - 0.005), SIDES[side], (0.24, high * 0.88, 0.05), "home_board", "46382b", roll=pick([-1.5, 1.5], self.seed, "rr", side, k), shape="box")

    def footing(self, side: str, lo: float, hi: float, top: float = 0.0) -> None:
        if not self.look.footing:
            self.lay(f"skirt/{side}/{lo:.1f}", "home_skirt", self.on(side, (lo + hi) / 2, top - 0.58, -0.02), SIDES[side], (hi - lo, 1.2, 0.18), "home_timber", "3d3126", shape="box")
            return
        count = max(1, round((hi - lo) / RUN))
        step = (hi - lo) / count
        for i in range(count):
            self.lay(f"foot/{side}/{lo:.1f}/{i}", "home_foot", self.on(side, lo + (i + 0.5) * step, top), SIDES[side], (step, 0.0, 0.0), "home_stone")

    def beam(self, key: str, side: str, a: tuple[float, float], b: tuple[float, float], wide: float = 0.2, deep: float = 0.16, out: float = 0.06) -> None:
        (x0, y0), (x1, y1) = a, b
        lean = math.degrees(math.atan2(y1 - y0, x1 - x0))
        self.lay(f"beam/{side}/{key}", "home_timber", self.on(side, (x0 + x1) / 2, (y0 + y1) / 2, out), SIDES[side], (math.dist(a, b), wide, deep), "home_timber", self.look.trim, lean)

    def window(self, side: str, along: float) -> None:
        look = self.look
        out = SKIN[look.wall]
        if "shut_windows" in look.wear and not self.stands_open(side):
            self.shut_window(side, along)
            return
        if "boarded_windows" in look.wear:
            w, h = 0.88, 0.98
            self.lay(f"bdark/{side}/{along:.1f}", "home_dark", self.on(side, along, WINDOW_AT, out + 0.005), SIDES[side], (w, h, 0.06), "home_paint", "1a1410", shape="box")
            for tag, ax, ay, sx, sy in (("top", 0.0, h / 2 + 0.05, w + 0.2, 0.1), ("bot", 0.0, -h / 2 - 0.05, w + 0.2, 0.1),
                                        ("l", -w / 2 - 0.05, 0.0, 0.1, h), ("r", w / 2 + 0.05, 0.0, 0.1, h)):
                self.lay(f"wframe/{side}/{along:.1f}/{tag}", "home_wframe", self.on(side, along + ax, WINDOW_AT + ay, out + 0.03), SIDES[side], (sx, sy, 0.12), "home_timber", look.trim, shape="box")
            for idx, (dy, roll, tone) in enumerate(((-0.28, -2.5, "6b5d4e"), (0.02, 1.8, "7c6d5b"), (0.3, -1.2, "625648"))):
                self.lay(f"board/{side}/{along:.1f}/{idx}", "home_board_win", self.on(side, along, WINDOW_AT + dy, out + 0.085), SIDES[side], (w + 0.28, 0.24, 0.06), "home_board", tone, roll=roll, shape="box")
            return
        worn_win = "fallen_shutter" in look.wear or ("worn" in look.wear and pick([0, 1], self.seed, "wshut", side, round(along, 1)) == 1)
        if not look.shutters or worn_win:
            w, h = (0.72, 0.78) if not look.shutters else (0.88, 0.98)
            self.lay(f"pane/{side}/{along:.1f}", "window_pane", self.on(side, along, WINDOW_AT, out + 0.01), SIDES[side], (w, h, 0.08), "glass", shape="box")
            for tag, ax, ay, sx, sy in (("top", 0.0, h / 2 + 0.05, w + 0.2, 0.1), ("bot", 0.0, -h / 2 - 0.05, w + 0.2, 0.1),
                                        ("l", -w / 2 - 0.05, 0.0, 0.1, h), ("r", w / 2 + 0.05, 0.0, 0.1, h)):
                self.lay(f"wframe/{side}/{along:.1f}/{tag}", "home_wframe", self.on(side, along + ax, WINDOW_AT + ay, out + 0.03), SIDES[side], (sx, sy, 0.12), "home_timber", look.trim, shape="box")
            if worn_win and look.shutters:
                if "fallen_shutter" in look.wear:
                    self.lay(f"fshut/{side}/{along:.1f}", "home_shutter_fallen", self.on(side, along + 0.35, 0.48, out + 0.08), SIDES[side], (0.42, 0.96, 0.07), "home_paint", look.shutter, roll=74.0, shape="box")
                else:
                    self.lay(f"sshut/{side}/{along:.1f}", "home_shutter_fallen", self.on(side, along - w / 2 - 0.14, WINDOW_AT - 0.06, out + 0.06), SIDES[side], (0.42, 0.96, 0.07), "home_paint", look.shutter, roll=12.0, shape="box")
            return
        self.lay(f"window/{side}/{along:.1f}", "home_window", self.on(side, along, WINDOW_AT, out), SIDES[side], material="home_paint", colour=look.shutter)
        self.lay(f"pane/{side}/{along:.1f}", "window_pane", self.on(side, along, WINDOW_AT, out + 0.005), SIDES[side], (0.88, 0.98, 0.08), "glass", shape="box")

    def stands_open(self, side: str) -> bool:
        tag = f"open_window:{sides_of(self.look)[side]}"
        if tag not in self.look.wear or self.opened:
            return False
        self.opened = True
        return True

    def shut_window(self, side: str, along: float) -> None:
        look = self.look
        out, w, h = SKIN[look.wall], 0.88, 0.98
        for tag, ax, ay, sx, sy in (("top", 0.0, h / 2 + 0.05, w + 0.2, 0.1), ("bot", 0.0, -h / 2 - 0.05, w + 0.2, 0.1),
                                    ("l", -w / 2 - 0.05, 0.0, 0.1, h), ("r", w / 2 + 0.05, 0.0, 0.1, h)):
            self.lay(f"wframe/{side}/{along:.1f}/{tag}", "home_wframe", self.on(side, along + ax, WINDOW_AT + ay, out + 0.03), SIDES[side], (sx, sy, 0.12), "home_timber", look.trim, shape="box")
        for hand in (-1, 1):
            self.lay(f"closed/{side}/{along:.1f}/{hand}", "home_shutter_fallen", self.on(side, along + hand * w / 4, WINDOW_AT, out + 0.05), SIDES[side], (w / 2 - 0.02, h, 0.07), "home_paint", look.shutter, shape="box")

    def round_window(self, side: str, along: float) -> None:
        look = self.look
        out = SKIN[look.wall]
        self.lay(f"rpane/{side}/{along:.1f}", "window_pane", self.on(side, along, WINDOW_AT, out + 0.01), SIDES[side], (0.48, 0.48, 0.06), "glass", shape="box")
        for i in range(12):
            ang = math.radians(i * 30.0)
            ax = along + 0.33 * math.cos(ang)
            ay = WINDOW_AT + 0.33 * math.sin(ang)
            self.lay(f"rrim/{side}/{along:.1f}/{i}", "home_wframe", self.on(side, ax, ay, out + 0.03), SIDES[side], (0.13, 0.21, 0.12), "home_timber", look.trim, roll=i * 30.0, shape="box")
        self.lay(f"rmull/{side}/{along:.1f}/h", "home_wframe", self.on(side, along, WINDOW_AT, out + 0.05), SIDES[side], (0.54, 0.045, 0.07), "home_timber", look.trim, shape="box")
        self.lay(f"rmull/{side}/{along:.1f}/v", "home_wframe", self.on(side, along, WINDOW_AT, out + 0.05), SIDES[side], (0.045, 0.54, 0.07), "home_timber", look.trim, shape="box")

    def windows(self, side: str, lo: float, hi: float, count: int) -> None:
        fits = min(count, int((hi - lo) / WINDOW[1]))
        for i in range(fits):
            self.window(side, round(lo + (hi - lo) * (i + 0.5) / fits, 2))

    def door(self) -> None:
        look, side = self.look, self.front
        wide, high = table()["doors"][look.door]
        at = look.shift
        self.opening("door", side, at)
        hinge = turned((at - wide / 2, high / 2, self.half[side]), SIDES[side])
        self.lay("door/leaf", "door_leaf", self.on(side, at, high / 2), SIDES[side], (wide, high, 0.09), "oak", look.shutter if look.door == "home" and (look.paint or look.elven) else "6b5138", shape="box")
        self.rows[-1] = door_iron.mounted(self.rows[-1] | {"pivot": list(hinge), "axis": 1}, door_iron.style_of(look.wall, is_rough(look)), door_iron.PAIRED if leaves_of(look.door) == 2 else "")
        if "broken_door" in look.wear:
            self.lay("door/broken", "home_broken_door", self.on(side, at - 0.14, high / 2 - 0.08, 0.18), (SIDES[side] + 24.0) % 360.0, (wide * 0.92, high * 0.88, 0.09), "oak", "584534", roll=12.0, shape="box")
        self.hall(side, at, look.door)
        if look.porch:
            self.lay("door/porch", "home_porch", self.on(side, at, 0.0, SKIN[look.wall]), SIDES[side], material="home_stone")
        elif look.door == "home" and look.kind in ("hut", "cabin"):
            self.beam("door-hood", side, (at - wide * 0.72, high + 0.14), (at + wide * 0.72, high + 0.14), 0.24, 0.28, SKIN[look.wall] + 0.14)

    def opening(self, key: str, side: str, at: float, door: str = "") -> None:
        look, door = self.look, door or self.look.door
        wide, high = table()["doors"][door]
        frame = BARN_FRAME * wide / table()["doors"]["barn"][0] if door == "barn_slim" else 0.0
        part = "home_door_frame" if door == "home" else "barn_door_frame"
        self.lay(f"{key}/frame", part, self.on(side, at, high / 2, SKIN[look.wall]), SIDES[side], (frame, 0.0, 0.0), "home_timber", look.trim)
        half = wide / 2 + 0.12
        self.wall(side, -self.wide[side] / 2, at - half)
        self.wall(side, at + half, self.wide[side] / 2)
        self.footing(side, -self.wide[side] / 2, at - half - 0.08)
        self.footing(side, at + half + 0.08, self.wide[side] / 2)
        self.footing(side, at - half - 0.08, at + half + 0.08, -0.47)

    def hall(self, side: str, at: float, door: str, key: str = "door") -> None:
        wide, high = table()["doors"][door]
        deep, across = wide / leaves_of(door) + 0.5, wide + 0.6
        through = self.look.depth if side in ("zp", "zn") else self.look.length
        if leaves_of(door) == 1 and 0.12 + deep > through:
            raise ValueError(f"{self.seed}: a door of one leaf {wide:.2f} m wide needs {0.12 + deep:.2f} m behind it to swing, the house is {through:.2f} m deep there")
        spots = {"back": ((at, high / 2, -0.12 - deep), (across, high, 0.1)), "roof": ((at, high + 0.06, -0.12 - deep / 2), (across, 0.1, deep)),
                 "left": ((at - across / 2, high / 2, -0.12 - deep / 2), (0.1, high, deep)), "right": ((at + across / 2, high / 2, -0.12 - deep / 2), (0.1, high, deep))}
        for name, ((x, y, out), size) in spots.items():
            self.lay(f"{key}/hall/{name}", "home_dark", self.on(side, x, y, out), SIDES[side], size, "home_paint", "2a211a", shape="box")
        self.lay(f"{key}/hall/floor", "home_dark", self.on(side, at, 0.02, -0.06 - deep / 2), SIDES[side], (across, 0.04, deep), "home_board", "6b5138", shape="box")
        if self.fallen:
            self.line_hall(side, at, high, deep, across, key)

    def line_hall(self, side: str, at: float, high: float, deep: float, across: float, key: str) -> None:
        """Where a side has fallen the dark box behind a door is seen from within, so boards close it."""
        middle, yaw, paint = -0.12 - deep / 2, SIDES[side], self.look.paint
        faces = {"back": ((at, high / 2, -0.24 - deep), yaw + 180.0, across + 0.1, 0.0), "left": ((at - across / 2 - 0.12, high / 2, middle), yaw - 90.0, deep + 0.1, 0.0),
                 "right": ((at + across / 2 + 0.12, high / 2, middle), yaw + 90.0, deep + 0.1, 0.0), "top": ((at, high + 0.18, middle), yaw, across + 0.1, -90.0)}
        for name, ((x, y, out), turn, wide, pitch) in faces.items():
            self.lay(f"{key}/hall/boards/{name}", "home_board_wall", self.on(side, x, y, out), turn % 360.0, (wide, max(deep, 1.6) if pitch else high, 0.2), "home_board", paint, pitch=pitch)

    def collapsed(self, side: str) -> None:
        """A long side that has fallen in: stumps of its boards, what lies before them, and the timbers that came down with the roof."""
        look, half, wide = self.look, self.look.depth / 2, self.wide[side]
        hand = 1.0 if side == "zp" else -1.0
        base_y = (FOOT - 0.08) if look.footing else 0.0
        high = look.high - base_y
        count = max(1, round(wide / RUN))
        step = wide / count
        for i in range(count):
            self.lay(f"wall/{side}/broken/{i}", "home_board_wall_broken", self.on(side, -wide / 2 + (i + 0.5) * step, base_y + high / 2), SIDES[side], (step, high, 0.0),
                     "home_board", look.paint)
        self.footing(side, -wide / 2, wide / 2)
        heaps = max(2, round(wide / 2.8))
        for i in range(heaps):
            along = -wide / 2 + (i + 0.5) * wide / heaps + pick([-0.3, 0.0, 0.3], self.seed, "heap", i)
            self.lay(f"fallen/{side}/{i}", "home_fallen_boards", self.on(side, along, 0.0, 0.85), SIDES[side], material="home_board", colour=look.paint)
        top, ground, length = look.high + self.rise - 0.2, -0.2, look.length
        for name, x in (("a", -length / 2), ("b", length / 2)):
            self.lay(f"fallen/ridge/{name}", "home_timber", (x / 2 * 0.96, top, 0.0), 0.0, (length / 2 * 0.96 + 0.15, 0.22, 0.18), "home_timber", look.trim)
        for i, (x, lean) in enumerate(((-0.3, 0.25), (-0.04, -0.3), (0.26, 0.15))):
            self.spar(f"fallen/rafter/{i}", "home_timber_broken", (x * length, top, 0.0), ((x * length) + lean, ground, hand * (half + 1.5)), 0.18, 0.15)
        slope = math.atan2(self.rise, half)
        for i, (x, long) in enumerate(((-0.42, 1.5), (-0.18, 0.8), (0.12, 2.1), (0.4, 1.1))):
            end = (x * length, top - long * math.sin(slope), hand * long * math.cos(slope))
            self.spar(f"fallen/stub/{i}", "home_timber_broken", (x * length, top, 0.0), end, 0.17, 0.14)
        self.spar("fallen/plate", "home_timber_broken", (length / 2 - 0.1, look.high - 0.05, hand * half), (0.4, ground, hand * (half + 1.3)), 0.24, 0.2)

    def spar(self, key: str, part: str, a: tuple[float, float, float], b: tuple[float, float, float], wide: float, deep: float) -> None:
        dx, dy, dz = (to - at for at, to in zip(a, b, strict=True))
        flat = math.hypot(dx, dz)
        self.lay(key, part, tuple((at + to) / 2 for at, to in zip(a, b, strict=True)), math.degrees(math.atan2(-dz, dx)) % 360.0, (math.hypot(flat, dy), wide, deep),
                 "home_timber", self.look.trim, math.degrees(math.atan2(dy, flat)))

    def walls(self) -> None:
        look, spec = self.look, table()["types"][self.look.kind]
        self.door()
        half_door = table()["doors"][look.door][0] / 2 + (0.92 if look.porch else 0.35)
        further = dict(look.doorways)
        for side, word in sides_of(look).items():
            edge = self.wide[side] / 2 - 0.25
            if side == self.front:
                if look.window_sides is not None and "front" not in look.window_sides:
                    continue
                spare = sorted(((-edge, look.shift - half_door), (look.shift + half_door, edge)), key=lambda gap: gap[0] - gap[1])
                left = 1 if look.window_sides is not None else spec["windows"]["front"]
                for i, (lo, hi) in enumerate(spare):
                    share = math.ceil(left / 2) if i == 0 else left - math.ceil(left / 2)
                    self.windows(side, lo, hi, share)
                continue
            if side == self.fallen:
                if word in further or word in look.extra_doors:
                    raise ValueError(f"{self.seed}: the {word} side has a way, it cannot fall")
                self.collapsed(side)
                continue
            if word in further:
                self.opening(f"doorway/{word}", side, further[word])
                self.hall(side, further[word], look.door, f"doorway/{word}")
                continue
            if word in look.extra_doors:
                self.opening(f"doorway/{word}", side, 0.0, "home")
                self.hall(side, 0.0, "home", f"doorway/{word}")
                continue
            self.wall(side, -self.wide[side] / 2, self.wide[side] / 2)
            self.footing(side, -self.wide[side] / 2, self.wide[side] / 2)
            stack = look.chimney == word
            wood = word == "back" if look.extra else False
            round_sides = _round_window_spec(look.wear)
            if word in round_sides:
                rc = round_sides[word]
                for i in range(rc):
                    self.round_window(side, round(-edge + (2 * edge) * (i + 0.5) / rc, 2))
            elif look.window_sides is not None:
                if word in look.window_sides and not stack:
                    self.windows(side, -edge, edge, 1)
            elif word in look.open_sides and not stack and not wood:
                self.windows(side, -edge, edge, spec["windows"]["back" if word == "back" else "side"])

    def corners(self) -> None:
        look = self.look
        base_y = (FOOT - 0.08) if look.footing else 0.0
        tall = look.high - base_y
        for sx, sz, yaw in ((1, 1, 0.0), (1, -1, 90.0), (-1, -1, 180.0), (-1, 1, 270.0)):
            x, z = sx * look.length / 2, sz * look.depth / 2
            if look.footing:
                self.lay(f"corner/{sx}{sz}/foot", "home_foot_corner", (x, 0.0, z), yaw + 180.0, material="home_stone")
            if look.wall == "stone":
                self.lay(f"corner/{sx}{sz}", "home_stone_corner", (x - sx * 0.04, base_y + tall / 2, z - sz * 0.04), yaw, (0.32, tall, 0.32), "stone", look.paint, shape="box")
                continue
            if look.wall == "log":
                self.lay(f"corner/{sx}{sz}", "home_log_corner", (x - sx * 0.02, base_y + tall / 2, z - sz * 0.02), yaw, (0.0, tall, 0.0), "home_log")
                continue
            for turn, side in ((0.0, "z"), (90.0, "x")):
                out = (0.0, 0.0, sz * 0.05) if side == "z" else (sx * 0.05, 0.0, 0.0)
                self.lay(f"corner/{sx}{sz}/{side}", "home_timber", (x - sx * 0.05 + out[0], base_y + tall / 2, z - sz * 0.05 + out[2]),
                         turn if (sz if side == "z" else sx) > 0 else turn + 180.0, (tall, 0.27, 0.2), "home_timber", look.trim, 90.0)

    def gables(self) -> None:
        look = self.look
        around = {"zp": {"xn": "left", "xp": "right"}, "xp": {"xn": "back", "xp": "front"}}[self.front]
        gwall = "board" if look.wall in ("mud", "patch", "stone") else look.wall
        gmat = "stone" if look.wall == "stone" else ("clay" if look.wall == "mud" else ("home_log" if look.wall == "log" else "home_board"))
        for side, end in (("xn", look.ends[0]), ("xp", look.ends[1])):
            self.lay(f"gable/{side}", f"home_{gwall}_gable{'_half' if end == 'half' else ''}", self.on(side, 0.0, look.high), SIDES[side], (look.depth, self.rise * 2.0, 0.0),
                     gmat, look.paint)
            if look.wall not in ("log", "stone"):
                self.beam("tie", side, (-look.depth / 2 - 0.05, look.high), (look.depth / 2 + 0.05, look.high), 0.24, 0.2)
            if (table()["types"][look.kind].get("frame") or look.wall == "mud") and look.wall not in ("log", "stone"):
                self.frame(side)
            word = around[side]
            has_hatch = bool(table()["types"][look.kind].get("hatch")) and side == self.front
            has_windows = any(table()["types"][look.kind]["windows"].values())
            round_sides = _round_window_spec(look.wear)
            if look.window_sides is None and look.shutters and end == "gable" and word in look.open_sides and look.chimney != word and word not in round_sides and not has_hatch and has_windows and "shut_windows" not in look.wear:
                out = SKIN[look.wall]
                up = round(look.high + min(self.rise * 0.36, 0.85), 3)
                self.lay(f"gable_window/{side}", "home_window", self.on(side, 0.0, up, out), SIDES[side], material="home_paint", colour=look.shutter)
                self.lay(f"gable_pane/{side}", "window_pane", self.on(side, 0.0, up, out + 0.005), SIDES[side], (0.88, 0.98, 0.08), "glass", shape="box")
        if table()["types"][look.kind].get("hatch") and look.elven:
            self.lay("arch", "gable_arch", self.on(self.front, 0.0, look.high + 0.85, SKIN[look.wall] + 0.04),
                     SIDES[self.front], (2.6, 1.4, 0.12), "carved_wood", look.trim)
        elif table()["types"][look.kind].get("hatch"):
            if "hanging_hatch" in look.wear:
                self.lay("hatch", "home_hatch", self.on(self.front, 0.08, look.high + 0.82, 0.08), SIDES[self.front], material="home_board", colour=look.paint, roll=18.0)
            else:
                self.lay("hatch", "home_hatch", self.on(self.front, 0.0, look.high + 0.95, 0.06), SIDES[self.front], material="home_board", colour=look.paint)

    def frame(self, side: str) -> None:
        look, half = self.look, self.look.depth / 2
        for hand in (-1, 1):
            self.beam(f"rafter{hand}", side, (hand * (half + 0.1), look.high - 0.12), (0.0, look.high + self.rise - 0.04), 0.2, 0.17)
            self.beam(f"strut{hand}", side, (hand * half * 0.55, look.high + 0.05), (hand * half * 0.3, look.high + self.rise * 0.62), 0.15, 0.14)
        self.beam("collar", side, (-half * 0.42, look.high + self.rise * 0.58), (half * 0.42, look.high + self.rise * 0.58), 0.17, 0.18)
        if side == self.front:
            self.front_rail("rail-l", -half + 0.1, -1.6)
            self.front_rail("rail-r", 1.6, half - 0.1)
            return
        for hand in (-1, 1):
            self.beam(f"post{hand}", side, (hand * half * 0.36, 0.4), (hand * half * 0.36, look.high), 0.2, 0.15)
            self.beam(f"brace{hand}", side, (hand * (half - 0.1), look.high - 1.1), (hand * half * 0.4, look.high - 0.1), 0.15, 0.13)

    def front_rail(self, name: str, start: float, end: float) -> None:
        self.beam(name, self.front, (start, 1.35), (end, 1.35), 0.15, 0.13)

    def long_frame(self) -> None:
        look = self.look
        if (not table()["types"][look.kind].get("frame") and look.wall != "mud") or look.wall == "log":
            return
        for side in ("zp", "zn"):
            if side in (self.front, self.fallen):
                continue
            count = max(2, round(look.length / 2.6))
            step = look.length / count
            for i in range(1, count):
                x = -look.length / 2 + i * step
                self.beam(f"post{i}", side, (x, 0.4), (x, look.high), 0.2, 0.15)
            for hand in (-1, 1):
                self.beam(f"brace{hand}", side, (hand * (look.length / 2 - 0.1), 1.2), (hand * (look.length / 2 - step + 0.2), look.high - 0.15), 0.15, 0.13)

    def leaf_crest(self, lo: float, hi: float) -> None:
        seat = self.look.high + self.rise + 0.45 * self.scale * self.kept
        runs = [(lo, hi)]
        if self.look.chimney == "ridge":
            stack = self.stack_position()
            runs = [(lo, stack - 0.65), (stack + 0.65, hi)]
        for band, (start, end) in enumerate(runs):
            if end - start < 0.2:
                continue
            count = math.ceil((end - start) / 3.0)
            step = (end - start) / count
            for i in range(count):
                self.lay(f"crest/{band}/{i}", "crest_bud", (start + (i + 0.5) * step, seat + 0.38, 0.0),
                         size=(step, 0.9, 0.34), material="carved_wood", colour=self.look.trim)

    def stack_position(self) -> float:
        return pick([-1, 1], self.seed, "stack") * self.look.length * 0.22

    def roof(self) -> None:
        look, span = self.look, self.span
        tall, deep = 8.0 * self.scale * self.kept, 8.0 * self.scale * self.kept
        seat = look.high + (1 - self.kept) * self.rise
        lo, hi = -look.length / 2 + INNER, look.length / 2 - INNER
        count = max(1, round((hi - lo) / 2.3))
        step = (hi - lo) / count
        sign = {"zp": 1, "zn": -1}.get(self.fallen, 0)
        for i in range(count):
            turn = (0.0 if sign > 0 else 180.0) if sign else pick([0.0, 180.0], self.seed, "run", i)
            self.lay(f"roof/run{i}", f"home_thatch_run_{span}{'_torn' if sign else ''}", (lo + (i + 0.5) * step, seat, 0.0), turn, (step, tall, deep), "home_thatch", look.straw)
        for hand, end in ((-1, look.ends[0]), (1, look.ends[1])):
            torn = "" if not sign else "_torn" if sign * hand > 0 else "_torn_far"
            self.lay(f"roof/end{hand}", f"home_thatch_{end}_{span}{torn}", (hand * look.length / 2, seat, 0.0), 0.0 if hand > 0 else 180.0, (0.0, tall, deep), "home_thatch", look.straw)
        if look.elven:
            self.leaf_crest(lo, hi)
        if "roof_patch" in look.wear:
            for idx, (px, pz_sign, share, pw, ph, tone) in enumerate((
                (-look.length * 0.22, 1, 0.42, 1.35, 0.95, "5c4e40"),
                (look.length * 0.18, 1, 0.62, 1.15, 0.85, "6d5d4c"),
                (-look.length * 0.1, -1, 0.5, 1.25, 0.9, "55483b"),
            )):
                py = look.high + self.rise * (1.0 - share) + 0.32
                pz = pz_sign * (look.depth / 2 * share + 0.16)
                self.lay(f"roof/patch{idx}", "home_patch", (px, py, pz), 0.0 if pz_sign > 0 else 180.0, (pw, ph, 0.07), "home_board", tone, pitch=-42.0, shape="box")
        crest = look.high + self.rise + 0.45
        if look.chimney:
            tall_stack = crest + 0.75
            hand = {"left": -1, "right": 1}.get(look.chimney, 0)
            at = (hand * (look.length / 2 + 0.3), 0.0, 0.0) if hand else (self.stack_position(), 0.0, -0.15)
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
        free = [side for side, word in (("xn", "left"), ("xp", "right")) if look.chimney != word and word in look.open_sides and word not in look.extra_doors and word not in dict(look.doorways)] or ["zn"]
        side = pick(free, self.seed, "wood")
        self.lay("wood", "home_wood_stack", self.on(side, pick([-0.5, 0.5], self.seed, "wood at"), 0.0, 0.42), SIDES[side], material="home_log")

    def made(self) -> list[dict]:
        if is_rough(self.look):
            if self.look.doorways:
                raise ValueError(f"{self.seed}: the broken house has no further doorway")
            return self._ramshackle()
        self.walls()
        self.corners()
        self.gables()
        self.long_frame()
        self.roof()
        self.extras()
        return self.rows

    def rough_windows(self, body: rough_houses.Body, wide: float) -> dict[str, list[rough_houses.Hole]]:
        look = self.look
        sides = {word: ROUGH_SIDES[side] for side, word in sides_of(look).items()}
        door_t = -look.shift if self.front == "xp" else look.shift
        upper: dict[str, list[rough_houses.Hole]] = {side: [] for side in rough_houses.SIDES}
        for group in look.window_groups:
            side = sides[group.side]
            length = body.wall(side)[0]
            if group.side != "front" and group.side not in look.open_sides:
                raise ValueError(f"{self.seed}: described windows face a blocked {group.side}")
            if group.side == look.chimney:
                raise ValueError(f"{self.seed}: chimney and described windows share the {group.side}")
            low, high = -length + 0.25, length - 0.25
            if group.side == "front" and group.storey == 0:
                clear = wide / 2 + 0.45
                gaps = ((low, door_t - clear), (door_t + clear, high))
                low, high = gaps[0 if group.hand < 0 else 1] if group.hand else max(gaps, key=lambda gap: gap[1] - gap[0])
            if group.storey:
                if body.wall(side)[2]:
                    raise ValueError(f"{self.seed}: upper window needs a gable on the {group.side}")
                low, high = low / 2, high / 2
            if high - low < group.count * 1.0:
                raise ValueError(f"{self.seed}: {group.count} windows do not fit the {group.side}")
            held = upper[side] if group.storey else body.holes[side]
            sill = look.high + 0.35 if group.storey else 1.35
            for i in range(group.count):
                at = low + (high - low) * (i + 0.5) / group.count
                held.append(rough_houses.Hole(at, 0.72, sill, sill + 0.75, False, False))
        return upper

    def _ramshackle(self) -> list[dict]:
        look = self.look
        front = self.front
        word_to_side = {word: ROUGH_SIDES[s] for s, word in sides_of(look).items()}
        front_side = ROUGH_SIDES[front]
        door_t = -look.shift if front == "xp" else look.shift
        wide, high = table()["doors"][look.door]
        holes: dict[str, list[rough_houses.Hole]] = {s: [] for s in rough_houses.SIDES}
        holes[front_side].append(rough_houses.Hole(door_t, wide, -rough_houses.DEEP, high, True, True))
        if look.shutters and not look.window_groups:
            for word in ("back", "left", "right"):
                side = word_to_side[word]
                if word in look.open_sides and look.chimney != word:
                    holes[side].append(rough_houses.Hole(0.0, 0.8, 1.35, 2.1, False, False))
                    break
        body = rough_houses.Body(look.length / 2, look.depth / 2, False, holes)
        upper = self.rough_windows(body, wide)
        build = rough_houses.Build(self.seed, body, rough_houses.lean_of(body), high=look.high)
        site = build.site
        for side in rough_houses.SIDES:
            head = lambda t, s=side: build.top(s, t)
            if look.footing:
                build.strip(side, "rubble", "", lambda t: -rough_houses.DEEP, lambda t: 0.35, 0.05, proud=0.02, part="plinth")
                build.strip(side, "plank", rough.HOLE, lambda t: 0.35, lambda t, h=head: h(t) - 0.05, 0.0, deep=0.12, proud=-0.02, step=1.6)
                clipped = build.boards(side, 0.3, head, lean=0.04)
                build.patches(side, 3)
                build.footstones(side)
            else:
                build.strip(side, "plank", rough.HOLE, lambda t: -rough_houses.DEEP, lambda t, h=head: h(t) - 0.05, 0.0, deep=0.14, proud=-0.02, step=1.6)
                clipped = build.boards(side, -0.1, head, lean=0.055)
                build.patches(side, 2)
            if side == front_side:
                self.rough = (body, front_side, rough_houses.lean_of(body), clipped)
            for hole in body.holes[side]:
                if hole.door:
                    build.doorway(side, hole)
                elif look.window_groups:
                    build.open_window(side, hole)
                else:
                    build.shuttered(side, hole)
        for a in (-1, 1):
            for c in (-1, 1):
                foot = body.put(a * (body.along + 0.02), -0.3, c * (body.across + 0.02))
                site.pole("corner", foot, (foot[0] + site.rng.uniform(-0.1, 0.1), build.high + site.rng.uniform(0.0, 0.2), foot[2] + site.rng.uniform(-0.1, 0.1)), 0.17, 0.13)
        roof = rough_houses.Roof(build, 38.0, 0.68 if "sag" in look.wear else 0.55, eave=rough_houses.EAVES["ramshackle"] - self.cut)
        roof.rafters(stick=0.05)
        if "burned" in look.wear:
            deck_a = [body.put(-body.along, build.high - 0.12, -body.across), body.put(body.along, build.high - 0.12, -body.across),
                      body.put(body.along, build.high - 0.12, body.across), body.put(-body.along, build.high - 0.12, body.across)]
            deck_b = [(p[0], p[1] - 0.12, p[2]) for p in deck_a]
            site.prism("attic/deck", "ceiling", deck_a, deck_b, "plank", "14110f")
            roof.straw(step=0.95, ragged=0.14, keep=lambda a, hand: a < -0.15)
        elif "roof_holes" in look.wear:
            deck_a = [body.put(-body.along, build.high - 0.12, -body.across), body.put(body.along, build.high - 0.12, -body.across),
                      body.put(body.along, build.high - 0.12, body.across), body.put(-body.along, build.high - 0.12, body.across)]
            deck_b = [(p[0], p[1] - 0.12, p[2]) for p in deck_a]
            site.prism("attic/deck", "ceiling", deck_a, deck_b, "plank", rough.HOLE)
            if "attic_baffle" in look.wear:
                baffle_a = [body.put(-body.along + 0.08, build.high - 0.12, -0.06), body.put(body.along - 0.08, build.high - 0.12, -0.06),
                            body.put(body.along - 0.08, roof.ridge(body.along - 0.08) - 0.2, -0.06), body.put(-body.along + 0.08, roof.ridge(-body.along + 0.08) - 0.2, -0.06)]
                baffle_b = [(p[0], p[1], p[2] + 0.12) for p in baffle_a]
                site.prism("attic/baffle", "ceiling", baffle_a, baffle_b, "plank", rough.HOLE)
            cut_a = body.along * 0.25
            cut_b = -body.along * 0.32
            roof.straw(step=1.05, ragged=0.09, keep=lambda a, hand: not ((abs(a - cut_a) < 0.7 and hand > 0) or (abs(a - cut_b) < 0.65 and hand < 0)))
        else:
            roof.straw(step=1.15, ragged=0.09)
        if "burned" not in look.wear:
            roof.comb("thatch_comb", "", 0.34)
            roof.planks_over([(-body.along * 0.45, 0.55, 1), (body.along * 0.35, 0.5, -1)])
            roof.branches(5)
        for side in rough_houses.SIDES:
            if not body.wall(side)[2]:
                roof.gable(side, upper[side])
                for hole in upper[side]:
                    build.open_window(side, hole)
        if look.chimney:
            chimney_side = word_to_side.get(look.chimney) if look.window_groups else None
            rough_houses.chimney(build, roof, wall_side=chimney_side)
        build.ground()
        for idx, row in enumerate(site.rows):
            row["key"] = f"{self.seed}/r{idx}/{row['key']}"
            self.char(row, idx)
            self.rows.append(row)
        if "burned" in look.wear:
            for k, (ax, az, sw, sd, yaw_a, tone) in enumerate((
                (look.shift + 0.4, self.half["zp"] + 0.55, 1.35, 0.14, 18.0, "1c1815"),
                (body.along * 0.55, self.half["zp"] + 0.42, 1.15, 0.12, -32.0, "241f1b"),
                (body.along + 0.38, 0.35, 1.45, 0.14, 72.0, "1a1613"),
                (-body.along * 0.35, -self.half["zn"] - 0.38, 1.25, 0.13, 14.0, "221d19"),
            )):
                self.lay(f"char_stick/{k}", "home_char_stick", (ax, 0.05, az), yaw_a, (sw, 0.11, sd), "oak", tone, shape="box")
        hinge = turned((look.shift - wide / 2, high / 2, self.half[front]), SIDES[front])
        self.lay("door/leaf", "door_leaf", self.on(front, look.shift, high / 2), SIDES[front], (wide, high, 0.09), "oak", "241e19" if "burned" in look.wear else "6b5138", shape="box")
        self.rows[-1] = door_iron.mounted(self.rows[-1] | {"pivot": list(hinge), "axis": 1}, door_iron.style_of(look.wall, is_rough(look)), door_iron.PAIRED if leaves_of(look.door) == 2 else "")
        self.hall(front, look.shift, look.door)
        return self.rows

    def char(self, row: dict, idx: int) -> None:
        if "burned" not in self.look.wear:
            return
        if row["material"] == "earth":
            row["colour"] = "3c3a37"
        elif row["material"] in ("thatch", "home_thatch", "thatch_comb", "straw"):
            row["colour"] = "38322b"
        elif row["part"] != "ceiling":
            row["colour"] = pick(["1c1815", "241f1b", "2d2722", "161311"], self.seed, "char", idx)

    def rough_shut(self) -> tuple[list[dict], list[str]]:
        body, side, lean, clipped = self.rough
        hole = next(held for held in body.holes[side] if held.door)
        build = rough_houses.Build(self.seed, body, lean, high=self.look.high)
        across = [(left, right, rows) for held, left, right, rows in clipped if held is hole]
        low, high = hole.at - hole.wide / 2, hole.at + hole.wide / 2
        foot = -rough_houses.DEEP
        if self.look.footing:
            foot = 0.35
            build.strip(side, "rubble", "", lambda t: -rough_houses.DEEP, lambda t: foot, 0.05, proud=0.02, part="plinth", openings=[], span=(low, high))
        build.strip(side, "plank", rough.HOLE, lambda t: foot, lambda t: hole.high, 0.0, deep=0.12 if self.look.footing else 0.14, proud=-0.02, step=1.6,
                    openings=[], span=(low, high))
        build.boards(side, 0.3 if self.look.footing else -0.1, lambda t: build.top(side, t), lean=0.04 if self.look.footing else 0.055, openings=[],
                     span=(min(left for left, _, _ in across), max(right for _, right, _ in across)))
        gone, banks = self.bank_across(body, side, lean)
        walls = build.site.rows + banks
        for idx, row in enumerate(walls, len(self.rows)):
            self.char(row, idx)
        return walls, [row["key"] for _, _, rows in across for row in rows] + gone

    def bank_across(self, body: rough_houses.Body, side: str, lean: tuple) -> tuple[list[str], list[dict]]:
        walled = replace(body, holes={**body.holes, side: [hole for hole in body.holes[side] if not hole.door]})
        build = rough_houses.Build(self.seed, walled, lean, high=self.look.high)
        build.ground()
        stood = [row for row in self.rows if row["part"] == "bank"]
        stands = [row for row in build.site.rows if row["part"] == "bank"]
        shape = lambda row: json.dumps([row["origin"], row["points"]])
        before, after = {shape(row) for row in stood}, {shape(row) for row in stands}
        return [row["key"] for row in stood if shape(row) not in after], [row for row in stands if shape(row) not in before]


def plan(kind: str, seed: str, side: str, text: str = "", open_sides: tuple[str, ...] = ("back", "left", "right")) -> dict:
    return laid(look_of(kind, seed, text, open_sides, side), seed, side)


def shut_front(build: Build, way: list[str], rows: list[dict]) -> list[dict]:
    look, seed = build.look, build.seed
    if build.rough:
        walls, drops = build.rough_shut()
        drops += [row["key"] for row in rows if "/door/" in row["key"]]
    else:
        opened, flanked, shut = (Build(look, seed) for _ in range(3))
        opened.door()
        front, at = opened.front, look.shift
        flanked.opening("door", front, at)
        half = table()["doors"][look.door][0] / 2 + 0.12
        shut.wall(front, at - half, at + half)
        shut.footing(front, at - half - 0.08, at + half + 0.08)
        walls = shut.rows
        stands = {row["key"] for row in flanked.rows}
        drops = [row["key"] for row in opened.rows if row["key"] not in stands]
        drops += [row["key"] for row in rows if "/door/" in row["key"] and not row["key"].startswith(f"{seed}/door/")]
        halves = [row["key"] for row in rows if row["key"].rpartition("/")[2] in ("rail-l", "rail-r")]
        if halves:
            shut.front_rail("rail", -look.depth / 2 + 0.1, look.depth / 2 - 0.1)
            drops += halves
    held = {row["key"] for row in rows}
    drops = [key for key in drops if key in held]
    first = f"{seed}/door/shut"
    return [row | ({"key": f"{first}/{n}"} if n else {"key": first, "way": way, "drops": drops}) for n, row in enumerate(walls)]


def laid(look: Look, seed: str, side: str, way: list[str] | None = None) -> dict:
    name = seed.rpartition(":")[2]
    eaves = eaves_of(look, name)
    build = Build(replace(look, high=eaves.plate), name, cut=eaves.cut)
    rows = build.made()
    shut = shut_front(build, way, rows) if way else []
    yaw = FACING[side] - SIDES[build.front]
    for row in rows + shut:
        for name in ("origin", "pivot"):
            if name in row:
                row[name] = [round(v, 4) for v in turned(tuple(row[name]), yaw)]
        row["yaw"] = round((row["yaw"] + yaw) % 360.0, 2)
        row["size"] = [round(v, 4) for v in row["size"]]
        for name in ("roll", "pitch"):
            if name in row:
                row[name] = round(row[name], 2)
    foot = turned(build.on(build.front, look.shift, 0.0), yaw)
    look_data = look.__dict__ | {"seed": seed}
    for name in ("elven", "window_groups", "doorways"):
        if not look_data[name]:
            del look_data[name]
    made = {"key": f"home-{look.kind}", "family": FAMILY, "placements": rows, "door_foot": [round(v, 4) for v in foot], "door_side": side, "look": look_data}
    return made | {"shut": shut} if shut else made
