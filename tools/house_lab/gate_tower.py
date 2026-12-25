from __future__ import annotations

import itertools
import math

from tools.house_lab.rough import Site, mixed
from tools.house_lab.small_form import placed

FLOORS = (0.0, 4.6, 9.2, 13.8)
FOOT, SHAFT, NECK = 4.75, 4.3, 4.1
FOOT_TOP, NECK_AT = 2.4, 12.6
CROWN_OUT = 4.55
CORBEL = (12.75, 13.45)
RING = (13.45, 13.9)
RAIL_POST_TOP, RAIL_TOP = 14.62, 14.86
DEEP = -1.2
COURSES = (0.95, 0.8, 0.7, 0.85, 0.65)
STONE_WIDE = 1.75
JOINT = 0.035
BEVEL = 0.055
STONES = ("b8af9e", "a89f8f", "978e7f")
MORTAR = "7d7567"
SLIT_DARK = "14110e"
IRON, RIVET = "3c3a38", "6a6660"
SACKS = ("a5906a", "94805c", "b29d77")
HATCH = "8a6a48"
SLITS = ((0, (-24.0, -112.0)), (1, (22.0, -64.0, 118.0)), (2, (52.0, -18.0, -104.0, 152.0)))
SLIT_SILL, SLIT_WIDE, SLIT_TALL = 1.55, 0.26, 1.5
BANDS = (4.28, 8.88, 12.28)
BAND_TALL = 0.3
STRAPS = 8
STRAP = (0.46, 1.5)
SACK = (1.05, 0.42, 0.62)
SACK_LINE = (-34.0, 50.0)
HALL_DEEP = 1.8
HALL_DARK = "1d1813"
SPUR_TOP, SPUR_HALF, SPUR_INTO = 6.0, 0.62, 0.35
SPUR_CAP = (0.3, 0.14)


def reach(y: float) -> float:
    if y <= FOOT_TOP:
        return mixed(FOOT, SHAFT, max(0.0, y) / FOOT_TOP)
    return mixed(SHAFT, NECK, min(1.0, (y - FOOT_TOP) / (NECK_AT - FOOT_TOP)))


class Tower:
    def __init__(self, seed: str, centre: tuple[float, float]) -> None:
        self.site, self.centre = Site(seed, []), centre

    def at(self, turn: float, out: float, y: float) -> tuple[float, float, float]:
        way = math.radians(turn)
        return self.centre[0] + out * math.cos(way), y, self.centre[1] + out * math.sin(way)

    def ring(self, part: str, stops: list[tuple[float, float]], material: str, colour: str, sides: int = 24) -> None:
        for (low, near), (high, far) in itertools.pairwise(stops):
            self.site.prism(f"tower/{part}", part, *([self.at(360.0 * i / sides, out, y) for i in range(sides)] for out, y in ((near, low), (far, high))), material, colour)

    def slab(self, part: str, turns: tuple[float, float], heights: tuple[float, float], proud: float, bevel: float, material: str, colour: str, bow: int = 3, back: float = 0.05) -> None:
        middle = sum(turns) / 2
        columns = [mixed(*turns, i / bow) for i in range(bow + 1)]
        slant = math.degrees(bevel / reach(sum(heights) / 2))
        inner = [middle + (turn - middle) * (1 - 2 * slant / (turns[1] - turns[0])) for turn in columns]
        low, high = heights
        rows = [[self.at(turn, reach(y) + out, y) for turn in line] for line, y, out in (
            (columns, low, proud - bevel - back), (columns, low, proud - bevel), (inner, low + bevel, proud),
            (inner, high - bevel, proud), (columns, high, proud - bevel), (columns, high, proud - bevel - back))]
        count = bow + 1
        faces = [[row * count + i, row * count + i + 1, (row + 1) * count + i + 1, (row + 1) * count + i] for row in range(5) for i in range(bow)]
        faces += [[count, 2 * count, 3 * count, 4 * count], [2 * count - 1, 3 * count - 1, 4 * count - 1, 5 * count - 1]]
        faces += [[0, count, 4 * count, 5 * count], [count - 1, 2 * count - 1, 5 * count - 1, 6 * count - 1]]
        self.site.hull(f"tower/{part}", part, [point for row in rows for point in row], faces, material, colour)

    def box(self, part: str, turn: float, out: float, y: float, size: tuple[float, float, float], material: str, colour: str = "") -> None:
        name = f"tower/{part}"
        self.site.count[name] = self.site.count.get(name, -1) + 1
        row = {"key": f"{name}/{self.site.count[name]}", "part": part, "shape": "box", "role": "exterior", "layer": "wall",
               "origin": [round(v, 3) for v in self.at(turn, out, y)], "size": [round(v, 3) for v in size], "yaw": round((90.0 - turn) % 360, 2), "pitch": 0.0, "material": material}
        self.site.rows.append(row | ({"colour": colour} if colour else {}))

    def masonry(self) -> None:
        low, course, rng = 0.0, 0, self.site.rng
        while low < CORBEL[0] - 0.3:
            high = low + COURSES[course % len(COURSES)]
            high = CORBEL[0] if CORBEL[0] - high < 0.45 else high
            count = round(math.tau * reach(low) / STONE_WIDE)
            step, start = 360.0 / count, 360.0 / count * (0.5 * (course % 2) + rng.uniform(-0.12, 0.12))
            seams = [start + step * (i + rng.uniform(-0.13, 0.13)) for i in range(count)]
            joint = math.degrees(JOINT / 2 / reach(low))
            for a, b in itertools.pairwise([*seams, seams[0] + 360.0]):
                self.slab("tower_stone", (a + joint, b - joint), (low + JOINT / 2, high - JOINT / 2), 0.09 + rng.uniform(0.0, 0.05), BEVEL, "ashlar", rng.choice(STONES))
            low, course = high, course + 1

    def crown(self) -> None:
        for i in range(22):
            self.box("tower_stone", 360.0 * i / 22, 4.22, sum(CORBEL) / 2, (0.5, CORBEL[1] - CORBEL[0], 0.62), "ashlar", STONES[i % 3])
        self.ring("tower_core", [(RING[0], CROWN_OUT), (RING[1], CROWN_OUT + 0.06)], "ashlar", STONES[0])
        for i in range(26):
            self.box("tower_rail", 360.0 * i / 26, CROWN_OUT - 0.22, (RING[1] + RAIL_POST_TOP) / 2, (0.34, RAIL_POST_TOP - RING[1], 0.3), "ashlar", STONES[i % 2])
        inner, outer = CROWN_OUT - 0.44, CROWN_OUT + 0.04
        section = [(inner, RAIL_POST_TOP), (outer, RAIL_POST_TOP), (outer, RAIL_TOP - 0.05),
                   (CROWN_OUT - 0.02, RAIL_TOP), (CROWN_OUT - 0.38, RAIL_TOP), (inner, RAIL_TOP - 0.05)]
        for i in range(13):
            a, b = 360.0 * i / 13, 360.0 * (i + 1) / 13
            points = [[self.at(turn, out, y) for out, y in section]
                      for turn in (a, (a + b) / 2, b)]
            for near, far in itertools.pairwise(points):
                self.site.prism("tower/tower_cap", "tower_cap", near, far, "ashlar", STONES[i % 3])

    def slits(self) -> None:
        for storey, turns in SLITS:
            low = FLOORS[storey] + SLIT_SILL
            middle = low + SLIT_TALL / 2
            out = reach(middle) + 0.1
            for turn in turns:
                aside = math.degrees((SLIT_WIDE / 2 + 0.17) / out)
                self.box("tower_slit", turn, out, middle, (SLIT_WIDE + 0.04, SLIT_TALL + 0.04, 0.16), "paint", SLIT_DARK)
                for hand in (-aside, aside):
                    self.box("tower_stone", turn + hand, out, middle, (0.32, SLIT_TALL, 0.4), "ashlar", STONES[1])
                for y, wide, tall in ((low - 0.16, 1.1, 0.32), (low + SLIT_TALL + 0.2, 1.2, 0.4)):
                    self.box("tower_stone", turn, reach(y) + 0.1, y, (wide, tall, 0.44), "ashlar", STONES[0])

    def iron(self) -> None:
        for low in BANDS:
            for i in range(12):
                self.slab("tower_band", (30.0 * i, 30.0 * (i + 1)), (low, low + BAND_TALL), 0.2, 0.015, "iron", IRON, 2, 0.2)
                self.box("tower_rivet", 30.0 * i + 2.2, reach(low) + 0.2, low + BAND_TALL / 2, (0.1, 0.1, 0.06), "iron", RIVET)
                self.box("tower_rivet", 30.0 * i - 2.2, reach(low) + 0.2, low + BAND_TALL / 2, (0.1, 0.1, 0.06), "iron", RIVET)
        for at, i in itertools.product(range(len(BANDS)), range(STRAPS)):
            turn, tall = 360.0 / STRAPS * (i + 0.5 * (at % 2) + 0.25), STRAP[1] if at < 2 else STRAP[1] * 0.6
            low = BANDS[at] + BAND_TALL / 2 - tall * (0.5 if at < 2 else 0.85)
            half = math.degrees(STRAP[0] / 2 / reach(low))
            self.slab("tower_strap", (turn - half, turn + half), (low, low + tall), 0.23, 0.015, "iron", IRON, 2, 0.2)
            for y in (low + 0.12, low + tall - 0.12):
                self.box("tower_rivet", turn, reach(y) + 0.23, y, (0.12, 0.12, 0.07), "iron", RIVET)

    def sack(self, turn: float, out: float, y: float, colour: str) -> None:
        rng = self.site.rng
        spin = math.radians(turn + 90.0 + rng.uniform(-9.0, 9.0))
        middle = self.at(turn, out, y + SACK[1] / 2)
        wide, tall, deep = (v * rng.uniform(0.93, 1.07) for v in SACK)
        rows, count = [], 10
        for up, share in ((-0.5, 0.72), (-0.3, 0.97), (0.08, 1.0), (0.36, 0.84), (0.5, 0.5)):
            for i in range(count):
                way = math.tau * i / count
                u, v = (math.copysign(abs(f(way)) ** 0.7, f(way)) * share * half for f, half in ((math.cos, wide / 2), (math.sin, deep / 2)))
                sag = -0.05 * (1 - (2 * u / wide) ** 2) if up > 0 else 0.0
                rows.append((middle[0] + u * math.cos(spin) - v * math.sin(spin), middle[1] + up * tall + sag, middle[2] + u * math.sin(spin) + v * math.cos(spin)))
        faces = [list(range(count)), list(range(4 * count, 5 * count))]
        faces += [[ring * count + i, ring * count + (i + 1) % count, (ring + 1) * count + (i + 1) % count, (ring + 1) * count + i] for ring in range(4) for i in range(count)]
        self.site.hull("tower/sack", "sack", rows, faces, "clay", colour)

    def sacks(self) -> None:
        rng = self.site.rng
        for layer, (more, back) in enumerate(((0.0, 0.5), (4.0, 0.42), (11.0, 0.36))):
            low = layer * (SACK[1] - 0.06)
            out = reach(low) + 0.12 + back
            step = math.degrees((SACK[0] - 0.05) / out)
            count = int((SACK_LINE[1] - SACK_LINE[0] - 2 * more) / step)
            for i in range(count):
                if layer < 2 or i % 5 != 3:
                    self.sack(SACK_LINE[0] + more + step * (i + 0.5) + rng.uniform(-0.8, 0.8), out, low - 0.02, SACKS[(i + layer) % 3])

    def face_stone(self, part: str, x: tuple[float, float], y: tuple[float, float], z: float, hand: float, colour: str) -> None:
        rims = [[(a, b, z + hand * out) for a, b in ((x[0] + cut, y[0] + cut), (x[1] - cut, y[0] + cut), (x[1] - cut, y[1] - cut), (x[0] + cut, y[1] - cut))]
                for cut, out in ((0.0, -0.05), (0.0, 0.05), (BEVEL, 0.05 + BEVEL))]
        faces = [list(range(4)), list(range(8, 12))] + [[ring * 4 + i, ring * 4 + (i + 1) % 4, ring * 4 + 4 + (i + 1) % 4, ring * 4 + 4 + i] for ring in range(2) for i in range(4)]
        self.site.hull(f"spur/{part}", part, [point for rim in rims for point in rim], faces, "ashlar", colour)

    def spur(self, wall: float) -> None:
        rng, z = self.site.rng, self.centre[1]
        first, last, top = self.centre[0] + NECK - 0.4, wall + SPUR_INTO, SPUR_TOP - SPUR_CAP[0]
        core = [(z - SPUR_HALF, DEEP), (z + SPUR_HALF, DEEP), (z + SPUR_HALF, top), (z - SPUR_HALF, top)]
        self.site.prism("spur/spur_core", "spur_core", *([(x, y, side) for side, y in core] for x in (first, last)), "ashlar", MORTAR)
        for hand in (-1.0, 1.0):
            low, course = 0.0, 0
            while low < top - 0.01:
                high = low + COURSES[course % len(COURSES)]
                high = top if top - high < 0.45 else high
                count = round((last - first) / STONE_WIDE)
                step = (last - first) / count
                shift = 0.5 * (course % 2)
                seams = [first, *(first + step * (i + shift + rng.uniform(-0.13, 0.13)) for i in range(1, count)), last]
                for a, b in itertools.pairwise(seams):
                    self.face_stone("spur_stone", (a + JOINT / 2, b - JOINT / 2), (low + JOINT / 2, high - JOINT / 2), z + hand * SPUR_HALF, hand, rng.choice(STONES))
                low, course = high, course + 1
        count = round((last - first) / STONE_WIDE)
        half = SPUR_HALF + SPUR_CAP[1]
        for i in range(count):
            a, b = (mixed(first, last, (i + k) / count) + (0.5 - k) * JOINT for k in (0, 1))
            section = [(z - half, top), (z + half, top), (z + half, SPUR_TOP - BEVEL), (z + half - BEVEL, SPUR_TOP), (z - half + BEVEL, SPUR_TOP), (z - half, SPUR_TOP - BEVEL)]
            self.site.prism("spur/spur_cap", "spur_cap", *([(x, y, side) for side, y in section] for x in (a, b)), "ashlar", STONES[i % 3])

    def build(self, wall: float) -> list[dict]:
        self.ring("tower_core", [(DEEP, FOOT + 0.02), (0.0, FOOT + 0.02), (FOOT_TOP, SHAFT + 0.02), (NECK_AT, NECK + 0.02), (RING[0], NECK + 0.02)], "ashlar", MORTAR)
        self.masonry()
        self.crown()
        self.slits()
        self.iron()
        self.sacks()
        self.spur(wall)
        self.box("tower_hatch", 60.0, 1.4, FLOORS[3] + 0.16, (1.3, 0.1, 1.3), "oak", HATCH)
        return self.site.rows


def dark_hall(lintel: dict) -> list[dict]:
    x, z = lintel["origin"][0], lintel["origin"][2]
    wide, tall = lintel["size"][0], lintel["origin"][1] - lintel["size"][1] / 2
    middle = z - HALL_DEEP / 2
    sides = (("back", (x, tall / 2, z - HALL_DEEP), (wide, tall, 0.1)), ("west", (x - wide / 2, tall / 2, middle), (0.1, tall, HALL_DEEP)),
             ("east", (x + wide / 2, tall / 2, middle), (0.1, tall, HALL_DEEP)), ("head", (x, tall, middle), (wide, 0.1, HALL_DEEP)))
    return [{"key": f"hall/{name}", "part": "dark_hall", "shape": "box", "role": "detail", "layer": "wall", "origin": [round(v, 4) for v in at],
             "size": [round(v, 4) for v in size], "yaw": 0.0, "pitch": 0.0, "material": "plank", "colour": HALL_DARK} for name, at, size in sides]


def box_of(rows: list[dict]) -> tuple[list[float], list[float]]:
    points = []
    for row in rows:
        half = [v / 2 for v in row["size"]]
        points += placed(row, row["points"] if row["shape"] == "hull" else [[a * v for a, v in zip(sign, half, strict=True)] for sign in itertools.product((-1, 1), repeat=3)])
    return [round(min(p[i] for p in points), 3) for i in range(3)], [round(max(p[i] for p in points), 3) for i in range(3)]
