from __future__ import annotations

import json
import math
import random
from functools import lru_cache
from itertools import pairwise
from pathlib import Path

import numpy as np

from bake.shared.grid import LEVEL_HEIGHT

ROOT = Path(__file__).resolve().parents[2]
ROOFS = ROOT / "data/house_kit/elven_roofs.json"
SIDES = {"north": (0.0, -1.0), "south": (0.0, 1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
UP = np.array([0.0, 1.0, 0.0])
DOWN = -UP
WALL_TOP = 4.15
SCALE = 0.19
BAY = 4.0 * SCALE
WINDOW = {"half": 0.9, "foot": 1.1, "spring": 2.2, "rim": 0.24}
DOOR = {"half": 0.85, "foot": 0.0, "spring": 2.75, "rim": 0.3}
GABLET = 0.52
CLEAR = 0.25
SHINGLE_TINT = (0.776, 0.918, 0.792)

CREAM = np.array([0.84, 0.82, 0.78])
PLASTER = np.array([0.86, 0.81, 0.71])
STONE = np.array([0.73, 0.71, 0.67])
PALE_STONE = np.array([0.85, 0.84, 0.80])
SHINGLE = np.array([0.56, 0.60, 0.52])
PATINA = np.array([0.34, 0.40, 0.31])
TRIM = np.array([0.82, 0.77, 0.67])
TIMBER = np.array([0.46, 0.38, 0.30])
GLOW = np.array([0.76, 0.67, 0.46])
RECESS = np.array([0.36, 0.33, 0.28])
LEAF = np.array([0.40, 0.32, 0.24])
GRASS = np.array([0.38, 0.46, 0.30])
HEDGE = np.array([0.31, 0.40, 0.25])
PINE = np.array([0.24, 0.34, 0.22])
OAK = np.array([0.36, 0.44, 0.26])
GOLD = np.array([0.60, 0.52, 0.30])
BARK = np.array([0.38, 0.32, 0.26])


def outward(side: str) -> np.ndarray:
    return np.array([SIDES[side][0], 0.0, SIDES[side][1]])


def face(builder, points: list, facing, colour, colours: list | None = None) -> None:
    turn = np.zeros(3)
    for one, other in zip(points, [*points[1:], points[0]], strict=True):
        turn += np.cross(one, other)
    order = list(range(len(points)))
    if float(np.dot(turn, facing)) < 0.0:
        order.reverse()
    for i in range(1, len(order) - 1):
        a, b, c = order[0], order[i], order[i + 1]
        shades = (colour, None, None) if colours is None else (colours[a], colours[b], colours[c])
        builder.add_tri(points[a], points[b], points[c], *shades)


def smooth(builder, points: np.ndarray, triangles: list[tuple[int, int, int]], tones: list) -> None:
    normals = np.zeros_like(points)
    for a, b, c in triangles:
        normals[[a, b, c]] += np.cross(points[b] - points[a], points[c] - points[a])
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    for a, b, c in triangles:
        flat = np.cross(points[b] - points[a], points[c] - points[a])
        flat /= np.linalg.norm(flat)
        held = [normals[i] if normals[i] @ flat > 0.1 else flat for i in (a, b, c)]
        builder.add_tri(points[a], points[b], points[c], tones[a], tones[b], tones[c], *held)


def on_wall(box: tuple, side: str, along: float, y: float, proud: float) -> np.ndarray:
    x0, _, z0, x1, _, z1 = box
    if side in ("north", "south"):
        return np.array([along, y, z1 + proud if side == "south" else z0 - proud])
    return np.array([x1 + proud if side == "east" else x0 - proud, y, along])


def wall_span(box: tuple, side: str) -> tuple[float, float]:
    return (box[0], box[3]) if side in ("north", "south") else (box[2], box[5])


def room_side(row: dict) -> str:
    return row["key"].split("/")[1].split("-")[0]


@lru_cache(maxsize=1)
def roof_plans() -> dict:
    return json.loads(ROOFS.read_text(encoding="utf-8"))["roofs"]


def end_design(room: str, side: str) -> dict:
    rows = [row for row in roof_plans()[room]["placements"] if room_side(row) == side]
    axis = 0 if side in ("north", "south") else 2
    lights = [{"along": row["origin"][axis], "wide": row["size"][0], "foot": row["origin"][1] - row["size"][1] / 2, "head": row["origin"][1] + row["size"][1] / 2}
              for row in rows if row["part"] == "look_window"]
    tracery = [row["part"].removeprefix("gable_tracery_") for row in rows if row["part"].startswith("gable_tracery_")]
    ties = [row["origin"][1] for row in rows if row["part"] == "gable_tie"]
    return {"lights": lights if not tracery else [], "tracery": tracery[0] if tracery else "", "tie": ties[0] if ties else 0.0,
            "finial": any(row["part"].startswith("finial_") for row in rows)}


def roof_design(room: str) -> dict:
    plan = roof_plans()[room]
    slopes: dict[str, list] = {}
    for row in plan["placements"]:
        if row["part"] != "roof_plane":
            continue
        side = room_side(row)
        axis = 2 if side in ("north", "south") else 0
        held = [(sum(SIDES[side]) * (p[axis] + row["origin"][axis]), p[1] + row["origin"][1]) for p in row["points"]]
        near, far = min(u for u, _ in held), max(u for u, _ in held)
        slopes.setdefault(side, []).append([(at, max(y for u, y in held if abs(u - at) < 1e-3)) for at in (near, far)])
    strips = max((sorted(held) for held in slopes.values()), key=len)
    section = [strips[0][0], *(strip[1] for strip in strips)]
    crests = [row for row in plan["placements"] if row["part"].startswith("crest_")]
    tint = np.array([int(next(row["colour"] for row in plan["placements"] if row["part"] == "roof_plane")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])
    return {"section": section, "crest": crests[0]["part"], "crests": len(crests), "colour": SHINGLE * tint / np.array(SHINGLE_TINT)}


def section_shares(design: dict, steps: int) -> list[tuple[float, float]]:
    points = design["section"]
    (_, top), (wide, low) = points[0], points[-1]
    picked = sorted({round((len(points) - 1) * i / steps) for i in range(steps + 1)})
    return [(points[i][0] / wide, (points[i][1] - low) / (top - low)) for i in picked]


class Roof:
    def __init__(self, spec: dict, steps: int) -> None:
        self.spec = spec
        self.design = roof_design(spec["room"])
        self.shares = section_shares(self.design, steps)
        x0, z0, x1, z1 = spec["rect"]
        out = spec["out"]
        self.along_x = spec["along_x"]
        a0, a1, c0, c1 = (x0, x1, z0, z1) if self.along_x else (z0, z1, x0, x1)
        self.low_end, self.high_end = a0 - out, a1 + out
        self.middle, self.half = (c0 + c1) / 2, (c1 - c0) / 2 + out
        self.out = out
        self.eave, self.ridge = spec["eave"], spec["ridge"]
        self.inset = min((self.high_end - self.low_end) * 0.24, 2 * self.half * 0.42)
        self.ends = {}
        for name, sign, edge in ((("west", "north")[not self.along_x], -1.0, self.low_end), (("east", "south")[not self.along_x], 1.0, self.high_end)):
            held = spec["ends"].get(name)
            split = 0 if held is None else min(range(1, len(self.shares) - 1), key=lambda k: abs(self.shares[k][1] - GABLET))
            self.ends[name] = {"sign": sign, "edge": edge, "split": split, "design": None if held is None else end_design(*held)}

    def spot(self, along: float, across: float, y: float) -> np.ndarray:
        return np.array([along, y, self.middle + across] if self.along_x else [self.middle + across, y, along])

    def height(self, k: int) -> float:
        return self.eave + self.shares[k][1] * (self.ridge - self.eave)

    def across(self, k: int) -> float:
        return self.shares[k][0] * self.half

    def end_at(self, end: dict, k: int) -> float:
        return end["edge"] - end["sign"] * self.inset * (1.0 - self.shares[k][0])

    def verge_at(self, end: dict) -> float:
        return self.end_at(end, end["split"]) + end["sign"] * (0.07 if end["split"] else 0.0)

    def reach(self, end: dict, k: int, upper: bool) -> float:
        return self.verge_at(end) if upper else self.end_at(end, k)

    def tone(self, k: int) -> np.ndarray:
        return self.design["colour"] * (1.05 - 0.13 * k / (len(self.shares) - 1))


def add_slopes(builder, roof: Roof, lod: int) -> None:
    ends = list(roof.ends.values())
    for k in range(len(roof.shares) - 1):
        u0, u1, y0, y1 = roof.across(k), roof.across(k + 1), roof.height(k), roof.height(k + 1)
        for lean in (-1.0, 1.0):
            edges = [(roof.reach(end, k, k < end["split"]), roof.reach(end, k + 1, k < end["split"])) for end in ends]
            corners = [roof.spot(edges[0][0], lean * u0, y0), roof.spot(edges[1][0], lean * u0, y0), roof.spot(edges[1][1], lean * u1, y1), roof.spot(edges[0][1], lean * u1, y1)]
            tones = [roof.tone(k), roof.tone(k), roof.tone(k + 1), roof.tone(k + 1)]
            face(builder, corners, roof.spot(0.0, lean, 1.0) - roof.spot(0.0, 0.0, 0.0), None, tones)
        for end in ends:
            if k < end["split"]:
                continue
            v0, v1 = roof.end_at(end, k), roof.end_at(end, k + 1)
            corners = [roof.spot(v1, -u1, y1), roof.spot(v1, u1, y1), roof.spot(v0, u0, y0), roof.spot(v0, -u0, y0)]
            tones = [roof.tone(k + 1) * 0.96] * 2 + [roof.tone(k) * 0.96] * 2
            if u0 == 0.0:
                corners, tones = corners[:3], tones[:3]
            face(builder, corners, roof.spot(end["sign"], 0.0, 1.0) - roof.spot(0.0, 0.0, 0.0), None, tones)


def add_eaves(builder, roof: Roof, lod: int) -> None:
    deep = 0.045 if lod == 0 else 0.03
    a0, a1, half, inner = roof.low_end, roof.high_end, roof.half, roof.out - 0.005
    ring = [(a0, -half), (a1, -half), (a1, half), (a0, half)]
    held = [(a0 + inner, -half + inner), (a1 - inner, -half + inner), (a1 - inner, half - inner), (a0 + inner, half - inner)]
    for i in range(4):
        j = (i + 1) % 4
        one, other = ring[i], ring[j]
        facing = roof.spot((one[0] + other[0]) / 2 - (a0 + a1) / 2, (one[1] + other[1]) / 2, 0.0) - roof.spot(0.0, 0.0, 0.0)
        face(builder, [roof.spot(*one, roof.eave - deep), roof.spot(*other, roof.eave - deep), roof.spot(*other, roof.eave), roof.spot(*one, roof.eave)], facing, TRIM)
        face(builder, [roof.spot(*one, roof.eave - deep), roof.spot(*other, roof.eave - deep), roof.spot(*held[j], roof.eave - deep), roof.spot(*held[i], roof.eave - deep)], DOWN, TIMBER * 1.15)


def bar(builder, spot, start: tuple, end: tuple, wide: float, proud: float, facing, colour) -> None:
    run = np.array(end) - np.array(start)
    side = np.array([-run[1], run[0]]) / np.linalg.norm(run) * wide / 2
    corners = [np.array(start) - side, np.array(end) - side, np.array(end) + side, np.array(start) + side]
    face(builder, [spot(p[0], p[1], proud) for p in corners], facing, colour)
    for one, other, way in ((corners[0], corners[1], -side), (corners[3], corners[2], side)):
        face(builder, [spot(*one, 0.0), spot(*other, 0.0), spot(*other, proud), spot(*one, proud)], spot(*way, 0.0) - spot(0.0, 0.0, 0.0), colour * 0.88)


TRACERY = {
    "tree": (((0.0, 0.0), (0.0, 1.0)), ((0.0, 0.10), (-0.36, 0.50)), ((0.0, 0.10), (0.36, 0.50)), ((0.0, 0.42), (-0.18, 0.72)), ((0.0, 0.42), (0.18, 0.72))),
    "star": (((0.0, 0.0), (0.0, 1.0)), ((-0.40, 0.38), (0.40, 0.38)), ((-0.24, 0.10), (0.20, 0.66)), ((0.24, 0.10), (-0.20, 0.66))),
    "lancet": (((0.0, 0.0), (0.0, 1.0)), ((-0.26, 0.0), (-0.26, 0.62)), ((0.26, 0.0), (0.26, 0.62)), ((-0.52, 0.0), (-0.52, 0.34)), ((0.52, 0.0), (0.52, 0.34))),
}


def add_gablet(builder, roof: Roof, end: dict, lod: int) -> None:
    split, sign, design = end["split"], end["sign"], end["design"]
    plane, foot = roof.end_at(end, split), roof.height(split)
    facing = roof.spot(sign, 0.0, 0.0) - roof.spot(0.0, 0.0, 0.0)
    chain = [(roof.across(k), roof.height(k)) for k in range(split + 1)]
    open_front = bool(design["tracery"])
    wall = RECESS if open_front else PLASTER
    for (u0, y0), (u1, y1) in pairwise(chain):
        for lean in (-1.0, 1.0):
            face(builder, [roof.spot(plane, 0.0, foot), roof.spot(plane, lean * u1, y1), roof.spot(plane, lean * u0, y0)], facing, wall)
    section = roof.design["section"]
    tall = (roof.ridge - foot) / (section[0][1] - WALL_TOP)
    wide = roof.across(split) / 8.0

    def spot(u: float, y: float, proud: float) -> np.ndarray:
        return roof.spot(plane + sign * proud, u * wide, foot + (y - WALL_TOP) * tall)

    if lod == 0:
        for light in design["lights"]:
            half, spring = light["wide"] / 2, light["head"] - light["wide"] / 2
            for grow, proud, colour in ((0.45, 0.014, TIMBER), (0.0, 0.028, GLOW)):
                points = [(-half - grow, light["foot"] - grow), (half + grow, light["foot"] - grow), (half + grow, spring), (0.6 * (half + grow), light["head"]), (0.0, light["head"] + grow), (-0.6 * (half + grow), light["head"]), (-half - grow, spring)]
                face(builder, [spot(light["along"] + u, y, proud) for u, y in points], facing, colour)
        if open_front:
            tie, top = design["tie"], section[0][1] - 0.7
            bar(builder, spot, (-4.6, tie), (4.6, tie), 0.5, 0.03, facing, TRIM)
            for at in (-4.3, -1.6, 1.6, 4.3):
                bar(builder, spot, (at, WALL_TOP), (at, tie), 0.42, 0.03, facing, TRIM)
            for one, other in TRACERY[design["tracery"]]:
                bar(builder, spot, *((u * 3.6, tie + v * (top - tie)) for u, v in (one, other)), 0.36, 0.024, facing, TRIM)
    elif design["lights"]:
        face(builder, [spot(u, y, 0.03) for u, y in ((-1.2, 4.9), (1.2, 4.9), (1.2, 8.0), (0.0, 9.0), (-1.2, 8.0))], facing, GLOW)
    elif open_front:
        bar(builder, spot, (-4.4, design["tie"]), (4.4, design["tie"]), 0.7, 0.03, facing, TRIM)
        bar(builder, spot, (0.0, WALL_TOP), (0.0, section[0][1] - 1.0), 0.6, 0.03, facing, TRIM)
    tip, deep = roof.verge_at(end), 0.055
    for (u0, y0), (u1, y1) in pairwise(chain):
        for lean in (-1.0, 1.0):
            face(builder, [roof.spot(tip, lean * u0, y0), roof.spot(tip, lean * u1, y1), roof.spot(tip, lean * u1, y1 - deep), roof.spot(tip, lean * u0, y0 - deep)], facing, PATINA)
            if lod == 0:
                under = roof.spot(0.0, -lean * (y0 - y1), -(u1 - u0)) - roof.spot(0.0, 0.0, 0.0)
                face(builder, [roof.spot(tip, lean * u0, y0 - deep), roof.spot(tip, lean * u1, y1 - deep), roof.spot(plane, lean * u1, y1 - deep), roof.spot(plane, lean * u0, y0 - deep)], under, PATINA * 0.85)


def spike(builder, foot: np.ndarray, tip: np.ndarray, radius: float, sides: int, colour) -> None:
    ring = [foot + radius * np.array([math.cos(t), 0.0, math.sin(t)]) for t in (math.tau * (i + 0.5) / sides for i in range(sides))]
    for one, other in zip(ring, [*ring[1:], ring[0]], strict=True):
        face(builder, [one, other, tip], (one + other) / 2 - foot + 0.1 * UP, colour)


def add_ridge(builder, roof: Roof, lod: int) -> None:
    ends = list(roof.ends.values())
    a0, a1 = (roof.verge_at(end) for end in ends)
    half, high, low = 0.045, 0.03, -0.035
    for lean in (-1.0, 1.0):
        face(builder, [roof.spot(a0, 0.0, roof.ridge + high), roof.spot(a1, 0.0, roof.ridge + high), roof.spot(a1, lean * half, roof.ridge + low), roof.spot(a0, lean * half, roof.ridge + low)],
             roof.spot(0.0, lean, 1.0) - roof.spot(0.0, 0.0, 0.0), PATINA)
    for at, end in ((a0, ends[0]), (a1, ends[1])):
        face(builder, [roof.spot(at, 0.0, roof.ridge + high), roof.spot(at, half, roof.ridge + low), roof.spot(at, -half, roof.ridge + low)], roof.spot(end["sign"], 0.0, 0.0) - roof.spot(0.0, 0.0, 0.0), PATINA)
    count = roof.design["crests"] if lod == 0 else 0
    for i in range(count):
        at = a0 + (a1 - a0) * (i + 0.5) / count
        lean = 0.05 if roof.design["crest"] == "crest_wave" else 0.0
        spike(builder, roof.spot(at, 0.0, roof.ridge + high - 0.02), roof.spot(at + lean, 0.0, roof.ridge + 0.12), 0.032, 4, PATINA * 1.1)
    for at, end in ((a0, ends[0]), (a1, ends[1])):
        if end["design"] is None or not (end["design"]["finial"] or end["design"]["tracery"]):
            continue
        base = roof.spot(at - end["sign"] * 0.045, 0.0, roof.ridge)
        if lod == 0:
            spike(builder, base + 0.02 * UP, base + 0.13 * UP, 0.045, 5, PATINA)
        spike(builder, base + (0.09 if lod == 0 else 0.0) * UP, base + 0.30 * UP, (0.026, 0.04)[lod], (5, 3)[lod], PATINA * 1.15)


def add_struts(builder, roof: Roof, box: tuple, sides: tuple) -> None:
    for side in sides:
        low, high = wall_span(box, side)
        reach = roof.out * 0.78
        count = max(2, round((high - low) / 0.62))
        top = roof.eave - 0.05
        for i in range(count):
            at = low + 0.1 + (high - low - 0.2) * i / (count - 1)
            points = [(0.0, top - 0.26), (0.0, top - 0.20), (reach, top), (reach * 0.72, top)]
            for turn in (-1.0, 1.0):
                face(builder, [on_wall(box, side, at + turn * 0.014, y, out) for out, y in points], turn * (on_wall(box, side, 1.0, 0.0, 0.0) - on_wall(box, side, 0.0, 0.0, 0.0)), PATINA)
            for (o0, y0), (o1, y1), facing in ((points[0], points[3], outward(side) - UP), (points[1], points[2], UP - outward(side))):
                face(builder, [on_wall(box, side, at - 0.014, y0, o0), on_wall(box, side, at + 0.014, y0, o0), on_wall(box, side, at + 0.014, y1, o1), on_wall(box, side, at - 0.014, y1, o1)], facing, PATINA * 0.9)


def add_roof(builder, spec: dict, lod: int) -> None:
    roof = Roof(spec, (8, 6)[lod])
    add_slopes(builder, roof, lod)
    add_eaves(builder, roof, lod)
    for end in roof.ends.values():
        if end["split"]:
            add_gablet(builder, roof, end, lod)
    add_ridge(builder, roof, lod)


def add_far_roof(builder, spec: dict) -> None:
    roof = Roof({**spec, "ends": {}}, 1)
    add_slopes(builder, roof, 2)


def round_head(half: float, foot: float, spring: float, high: float, turns: int) -> list[tuple[float, float]]:
    return [(-half, foot), (half, foot), *((half * math.cos(math.pi * i / turns), spring + (high - spring) * math.sin(math.pi * i / turns)) for i in range(turns + 1))]


def opening_sizes(kind: dict, storey: float) -> dict:
    tall = storey / LEVEL_HEIGHT
    half, rim = kind["half"] * SCALE, kind["rim"] * SCALE
    foot, spring = kind["foot"] * tall, kind["spring"] * tall
    return {"half": half, "rim": rim, "foot": foot, "spring": spring, "head": spring + kind["half"] * tall}


def add_opening(builder, box: tuple, side: str, along: float, floor: float, storey: float, door: bool, lod: int) -> None:
    size = opening_sizes(DOOR if door else WINDOW, storey)
    half, rim, foot, spring, head = (size[key] for key in ("half", "rim", "foot", "spring", "head"))
    fill = LEAF if door else GLOW
    facing = outward(side)

    def spot(u: float, y: float, proud: float) -> np.ndarray:
        return on_wall(box, side, along + u, floor + y, proud)

    low = 0.0 if door else rim
    if lod:
        outer = [(-half - rim, foot - low), (half + rim, foot - low), (half + rim, spring), (0.0, head + rim), (-half - rim, spring)]
        inner = [(-half, foot), (half, foot), (half, spring), (0.0, head), (-half, spring)]
        face(builder, [spot(*p, 0.02) for p in outer], facing, TIMBER)
        face(builder, [spot(*p, 0.045) for p in inner], facing, fill)
        return
    turns = 6
    outer, inner = round_head(half + rim, foot - low, spring, head + rim, turns), round_head(half, foot, spring, head, turns)
    middle = np.array([0.0, (foot + spring) / 2])
    for i in range(1 if door else 0, len(outer)):
        j = (i + 1) % len(outer)
        face(builder, [spot(*outer[i], 0.035), spot(*outer[j], 0.035), spot(*inner[j], 0.035), spot(*inner[i], 0.035)], facing, TIMBER)
        away = (np.array(outer[i]) + np.array(outer[j])) / 2 - middle
        if i == 0:
            away = np.array([0.0, -1.0])
        way = spot(*away, 0.0) - spot(0.0, 0.0, 0.0)
        face(builder, [spot(*outer[i], 0.0), spot(*outer[j], 0.0), spot(*outer[j], 0.035), spot(*outer[i], 0.035)], way, TIMBER * 0.9)
        face(builder, [spot(*inner[i], 0.012), spot(*inner[j], 0.012), spot(*inner[j], 0.035), spot(*inner[i], 0.035)], -way, TIMBER * 0.75)
    face(builder, [spot(*p, 0.012) for p in inner], facing, fill)
    if door:
        bar(builder, spot, (0.0, foot), (0.0, head), 0.012, 0.028, facing, TIMBER * 0.7)
        for lean in (-1.0, 1.0):
            bar(builder, spot, (lean * half * 0.5, foot + 0.05), (lean * half * 0.5, spring), half * 0.45, 0.022, facing, LEAF * 1.18)
        return
    bar(builder, spot, (0.0, foot), (0.0, head), 0.016, 0.026, facing, TRIM)
    bar(builder, spot, (-half, spring), (half, spring), 0.014, 0.022, facing, TRIM)
    sill = foot - rim
    corners = [(-half - rim - 0.02, sill - 0.03), (half + rim + 0.02, sill - 0.03), (half + rim + 0.02, sill), (-half - rim - 0.02, sill)]
    face(builder, [spot(*p, 0.055) for p in corners], facing, PALE_STONE)
    face(builder, [spot(*corners[2], 0.055), spot(*corners[3], 0.055), spot(*corners[3], 0.0), spot(*corners[2], 0.0)], UP, PALE_STONE)


def crosses(one: tuple, other: tuple) -> bool:
    return all(one[i] < other[i + 3] - 1e-4 and other[i] < one[i + 3] - 1e-4 for i in range(3))


def openings(halls: list[dict], solids: list[tuple]) -> list[dict]:
    found = []
    for hall in halls:
        box = hall["box"]
        for index, (floor, storey) in enumerate(hall["storeys"]):
            for side in SIDES:
                doors = [door for door in hall["doors"] if door["side"] == side and door["storey"] == index]
                for door in doors:
                    found.append({"hall": hall["name"], "side": side, "along": door["at"], "floor": door.get("floor", floor), "storey": door.get("tall", storey), "door": True})
                if side in hall.get("blind", ()):
                    continue
                low, high = wall_span(box, side)
                count = max(1, round((high - low) / BAY))
                size = opening_sizes(WINDOW, storey)
                wide = size["half"] + size["rim"] + 0.02
                for i in range(count):
                    at = low + (high - low) * (i + 0.5) / count
                    corners = [on_wall(box, side, at + u, floor + y, proud) for u, y, proud in ((-wide, size["foot"] - 0.08, 0.005), (wide, size["head"], CLEAR))]
                    taken = tuple(np.minimum(*corners)) + tuple(np.maximum(*corners))
                    if any(crosses(taken, solid) for solid in solids if solid != box):
                        continue
                    if any(abs(door["at"] - at) < (DOOR["half"] + DOOR["rim"]) * SCALE + size["half"] + size["rim"] for door in doors):
                        continue
                    found.append({"hall": hall["name"], "side": side, "along": at, "floor": floor, "storey": storey, "door": False})
    return found


def add_ring(builder, box: tuple, low: float, high: float, proud: float, colour, top=None, under: bool = True, sides=tuple(SIDES)) -> None:
    for side in sides:
        a, b = wall_span(box, side)
        a, b = a - proud, b + proud
        face(builder, [on_wall(box, side, at, y, proud) for at, y in ((a, low), (b, low), (b, high), (a, high))], outward(side), colour)
        for y, facing, wanted in ((high, UP, True), (low, DOWN, under)):
            if wanted:
                face(builder, [on_wall(box, side, a, y, proud), on_wall(box, side, b, y, proud), on_wall(box, side, b - proud, y, 0.0), on_wall(box, side, a + proud, y, 0.0)], facing, colour if top is None else top)


def add_block(builder, box: tuple, colour, top=None, sides=tuple(SIDES), lid: bool = True, bottom: bool = False) -> None:
    x0, y0, z0, x1, y1, z1 = box
    for side in sides:
        a, b = wall_span(box, side)
        face(builder, [on_wall(box, side, at, y, 0.0) for at, y in ((a, y0), (b, y0), (b, y1), (a, y1))], outward(side), colour * (0.96 if side in ("east", "west") else 1.0))
    for y, facing, wanted, tone in ((y1, UP, lid, colour if top is None else top), (y0, DOWN, bottom, colour * 0.85)):
        if wanted:
            face(builder, [np.array(p) for p in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))], facing, tone)


def add_corners(builder, box: tuple, low: float, high: float) -> None:
    x0, _, z0, x1, _, z1 = box
    wide, proud = 0.09, 0.018
    for x, sx in ((x0, -1.0), (x1, 1.0)):
        for z, sz in ((z0, -1.0), (z1, 1.0)):
            spans = sorted((x + sx * proud, x - sx * wide)), sorted((z + sz * proud, z - sz * wide))
            add_block(builder, (spans[0][0], low, spans[1][0], spans[0][1], high, spans[1][1]), CREAM * 1.05, lid=False)


def add_hall(builder, hall: dict, lod: int) -> None:
    box, tone = hall["box"], hall.get("tone", 1.0)
    add_block(builder, box, CREAM * tone, lid=False)
    for low, high in hall["bands"]:
        add_ring(builder, box, low, high, 0.045 if lod == 0 else 0.05, TIMBER)
    if lod == 0:
        foot = hall["storeys"][0][0]
        add_ring(builder, box, foot, foot + 0.07, 0.03, STONE, PALE_STONE, under=False)
        add_corners(builder, box, box[1], box[4])
        add_ring(builder, box, box[4] - 0.075, box[4] - 0.03, 0.03, CREAM * 1.06)
        add_struts(builder, Roof(hall["roof"], 8), box, hall["struts"])


def add_column(builder, x: float, z: float, low: float, high: float, radius: float, sides: int, tiers: bool) -> None:
    if not tiers:
        add_block(builder, (x - radius, low, z - radius, x + radius, high, z + radius), CREAM, lid=False)
        return
    rings = [(low, 1.7), (low + 0.05, 1.7), (low + 0.075, 1.05), (high - 0.10, 0.88), (high - 0.05, 1.65), (high, 1.65)]
    for (y0, r0), (y1, r1) in pairwise(rings):
        for i in range(sides):
            a, b = math.tau * (i + 0.5) / sides, math.tau * (i + 1.5) / sides
            corners = [np.array([x + math.cos(t) * r * radius, y, z + math.sin(t) * r * radius]) for t, r, y in ((a, r0, y0), (b, r0, y0), (b, r1, y1), (a, r1, y1))]
            facing = np.array([math.cos((a + b) / 2) * (y1 - y0), (r0 - r1) * radius, math.sin((a + b) / 2) * (y1 - y0)])
            face(builder, corners, facing, CREAM * (1.03 if r0 == r1 else 0.97))


def add_railing(builder, start: tuple, end: tuple, low: float, high: float, lod: int) -> None:
    along_x = start[1] == end[1]
    a0, a1 = (start[0], end[0]) if along_x else (start[1], end[1])
    line = start[1] if along_x else start[0]

    def box(p: float, q: float, y0: float, y1: float, half: float) -> tuple:
        return (p, y0, line - half, q, y1, line + half) if along_x else (line - half, y0, p, line + half, y1, q)

    if lod:
        add_block(builder, box(a0, a1, low, high, 0.035), TRIM, TIMBER)
        return
    add_block(builder, box(a0, a1, high - 0.035, high, 0.032), TIMBER, bottom=True)
    add_block(builder, box(a0, a1, low + 0.02, low + 0.04, 0.02), TRIM, bottom=True)
    count = max(2, round((a1 - a0) / 0.09))
    for i in range(count):
        at = a0 + (a1 - a0) * (i + 0.5) / count
        add_block(builder, box(at - 0.011, at + 0.011, low + 0.04, high - 0.035, 0.011), TRIM, lid=False)


def add_stair(builder, x0: float, x1: float, z0: float, z1: float, low: float, high: float, steps: int) -> None:
    rise, run = (high - low) / steps, (x1 - x0) / steps
    for i in range(steps):
        box = (x0 + i * run, low, z0, x0 + (i + 1) * run, low + (i + 1) * rise, z1)
        add_block(builder, box, STONE, PALE_STONE, sides=("north", "south"))
        face(builder, [np.array([box[0], y, z]) for y, z in ((box[4] - rise, z0), (box[4] - rise, z1), (box[4], z1), (box[4], z0))], outward("west"), STONE)


def blob(builder, centre: np.ndarray, reach: tuple, tone, rng: random.Random, sides: int, rows: int, rough: float) -> None:
    points, tones = [], []

    def put(way: tuple, share: float) -> None:
        points.append(centre + np.array(reach) * np.array(way) * (1.0 - rng.uniform(0.0, rough)))
        tones.append(tone * (0.74 + 0.36 * share + rng.uniform(-0.05, 0.05)))

    put((0.0, -1.0, 0.0), 0.0)
    for row in range(1, rows):
        tilt = math.pi * row / rows
        for k in range(sides):
            turn = math.tau * (k + 0.5 * (row % 2)) / sides
            put((math.sin(tilt) * math.cos(turn), -math.cos(tilt), math.sin(tilt) * math.sin(turn)), row / rows)
    put((0.0, 1.0, 0.0), 1.0)

    def at(row: int, k: int) -> int:
        return 1 + (row - 1) * sides + k % sides

    triangles = []
    for k in range(sides):
        triangles += [(0, at(1, k), at(1, k + 1)), (len(points) - 1, at(rows - 1, k + 1), at(rows - 1, k))]
    for row in range(1, rows - 1):
        for k in range(sides):
            shift = row % 2 == 0
            a, b, c, d = at(row, k), at(row, k + 1), at(row + 1, k), at(row + 1, k + 1)
            triangles += [(a, c, d), (a, d, b)] if shift else [(a, c, b), (b, c, d)]
    held = np.array(points)
    solid = []
    for a, b, c in triangles:
        out = np.cross(held[b] - held[a], held[c] - held[a]) @ ((held[a] + held[b] + held[c]) / 3 - centre)
        solid.append((a, b, c) if out > 0 else (a, c, b))
    smooth(builder, held, solid, tones)


def add_trunk(builder, foot: np.ndarray, tip: np.ndarray, wide: float, narrow: float, sides: int) -> None:
    run = tip - foot
    side = np.cross(run, (0.0, 0.0, 1.0))
    side /= np.linalg.norm(side)
    other = np.cross(run, side) / np.linalg.norm(run)
    for i in range(sides):
        a, b = math.tau * i / sides, math.tau * (i + 1) / sides
        ways = [math.cos(t) * side + math.sin(t) * other for t in (a, b)]
        face(builder, [foot + ways[0] * wide, foot + ways[1] * wide, tip + ways[1] * narrow, tip + ways[0] * narrow], ways[0] + ways[1], BARK * (0.9 + 0.15 * (i % 2)))


def add_pine(builder, tree: dict, lod: int) -> None:
    x, z = tree["at"]
    reach, low, top = tree["reach"], tree["low"], tree["top"]
    tall = top - low
    rng = random.Random("rivendell-pine|%s|%s" % (x, z))
    if lod:
        add_block(builder, (x - 0.05, tree["foot"], z - 0.05, x + 0.05, low + 0.25 * tall, z + 0.05), BARK, lid=False)
    else:
        add_trunk(builder, np.array([x, tree["foot"], z]), np.array([x, low + 0.5 * tall, z]), 0.065, 0.035, 7)
    tiers, sides = ((6, 12), (5, 6))[lod]
    for tier in range(tiers):
        share = tier / tiers
        y0 = low + tall * (0.12 + 0.80 * share)
        y1 = top if tier == tiers - 1 else y0 + tall * (0.30 if lod == 0 else 0.34)
        wide = reach * (1.0 - 0.80 * share)
        tone = PINE * (0.90 + 0.22 * share)
        ring = []
        for i in range(sides):
            turn = math.tau * (i + 0.5 * (tier % 2)) / sides
            deep = wide * (1.0 if i % 2 == 0 or lod else rng.uniform(0.70, 0.80))
            ring.append(np.array([x + math.cos(turn) * deep, y0 + (0.0 if i % 2 == 0 or lod else 0.05 * tall), z + math.sin(turn) * deep]))
        tip, heart = np.array([x, y1, z]), np.array([x, y0 + 0.10 * tall, z])
        for i, (one, other) in enumerate(zip(ring, [*ring[1:], ring[0]], strict=True)):
            out = (one + other) / 2 - np.array([x, y0, z])
            out[1] = 0.05
            face(builder, [one, other, tip], out, None, [tone * 1.12, tone * 1.12, tone * 0.88])
            face(builder, [one, other, heart], DOWN, tone * (0.62 + 0.05 * (i % 2)))


def add_broadleaf(builder, tree: dict, lod: int) -> None:
    x, z = tree["at"]
    reach, low, top, tone = tree["reach"], tree["low"], tree["top"], tree["tone"]
    rng = random.Random("rivendell-tree|%s|%s" % (x, z))
    tall = top - low
    if lod:
        add_block(builder, (x - 0.05, tree["foot"], z - 0.05, x + 0.05, low + 0.45 * tall, z + 0.05), BARK, lid=False)
        for k in range(3):
            turn = math.tau * (k + 0.2) / 3
            blob(builder, np.array([x + math.cos(turn) * reach * 0.42, low + 0.55 * tall, z + math.sin(turn) * reach * 0.42]), (reach * 0.58, tall * 0.22, reach * 0.58), tone, rng, 7, 4, 0.05)
        blob(builder, np.array([x, top - 0.30 * tall, z]), (reach * 0.62, 0.30 * tall, reach * 0.62), tone * 1.05, rng, 7, 5, 0.05)
        return
    fork = np.array([x, low + 0.30 * tall, z])
    add_trunk(builder, np.array([x, tree["foot"], z]), fork, 0.075, 0.05, 7)
    boughs = 5
    for k in range(boughs):
        turn = math.tau * (k + rng.uniform(-0.15, 0.15)) / boughs
        size = reach * rng.uniform(0.46, 0.52)
        lift = low + tall * rng.uniform(0.50, 0.62)
        heart = np.array([x + math.cos(turn) * (reach - size), lift, z + math.sin(turn) * (reach - size)])
        add_trunk(builder, fork - 0.03 * UP, heart, 0.03, 0.015, 4)
        blob(builder, heart, (size, tall * 0.20, size), tone * rng.uniform(0.92, 1.08), rng, 8, 5, 0.12)
    high = tall * 0.30
    blob(builder, np.array([x, top - high, z]), (reach * 0.62, high, reach * 0.62), tone * 1.05, rng, 9, 6, 0.10)


def add_tree(builder, tree: dict, lod: int) -> None:
    (add_pine if tree["kind"] == "pine" else add_broadleaf)(builder, tree, lod)


def add_far_tree(builder, tree: dict) -> None:
    x, z = tree["at"]
    spike(builder, np.array([x, tree["low"], z]), np.array([x, tree["top"], z]), tree["reach"], 3, PINE)


def add_hedge(builder, box: tuple, lod: int) -> None:
    x0, y0, z0, x1, y1, z1 = box
    if lod:
        add_block(builder, box, HEDGE, HEDGE * 1.12)
        return
    rng = random.Random("rivendell-hedge|%s|%s" % (x0, z0))
    count = max(2, round((x1 - x0) / 0.2))
    middle = (z0 + z1) / 2
    half = (z1 - z0) / 2
    rows = []
    for i in range(count + 1):
        at = x0 + (x1 - x0) * i / count
        lift = (y1 - y0) * rng.uniform(-0.14, 0.0)
        rows.append([np.array([at, y, z]) for y, z in ((y0, middle - half), (y1 + lift - 0.05, middle - half), (y1 + lift, middle), (y1 + lift - 0.05, middle + half), (y0, middle + half))])
    ways = (np.array([0.0, 0.0, -1.0]), np.array([0.0, 1.0, -0.6]), np.array([0.0, 1.0, 0.6]), np.array([0.0, 0.0, 1.0]))
    for one, other in pairwise(rows):
        for k, way in enumerate(ways):
            tone = HEDGE * (rng.uniform(0.86, 1.0) if k in (0, 3) else rng.uniform(1.02, 1.18))
            face(builder, [one[k], other[k], other[k + 1], one[k + 1]], way, tone)
    face(builder, rows[0], outward("west"), HEDGE * 0.9)
    face(builder, rows[-1], outward("east"), HEDGE * 0.9)


def bridge_line(spec: dict, steps: int) -> list[tuple[float, float, float]]:
    line = []
    for i in range(steps + 1):
        share = i / steps
        bend = math.sin(math.pi * share)
        top = spec["end"] + spec["rise"] * bend ** 0.85
        thick = spec["end_thick"] * (1.0 - bend) + spec["crown_thick"] * bend
        line.append((spec["z0"] + (spec["z1"] - spec["z0"]) * share, top, max(0.0, top - thick)))
    return line


def add_bridge(builder, spec: dict, steps: int, lod: int) -> None:
    line = bridge_line(spec, steps)
    x0, x1 = spec["x"] - spec["half"], spec["x"] + spec["half"]
    rng = random.Random("rivendell-bridge")
    lanes = (x0, x0 + 0.13, spec["x"], x1 - 0.13, x1) if lod == 0 else (x0, x1)
    for (z0, t0, b0), (z1, t1, b1) in pairwise(line):
        for k, (a, b) in enumerate(pairwise(lanes)):
            tone = 1.0 if lod else (1.03 if k in (0, 3) else rng.uniform(0.90, 0.99))
            face(builder, [np.array(p) for p in ((a, t0, z0), (b, t0, z0), (b, t1, z1), (a, t1, z1))], UP, PALE_STONE * tone)
        if lod == 0 or b0 > 0.0 or b1 > 0.0:
            face(builder, [np.array(p) for p in ((x0, b0, z0), (x1, b0, z0), (x1, b1, z1), (x0, b1, z1))], DOWN, STONE * 0.98)
        for x, side in ((x0, "west"), (x1, "east")):
            sign = SIDES[side][0]
            face(builder, [np.array(p) for p in ((x, b0, z0), (x, b1, z1), (x, t1, z1), (x, t0, z0))], outward(side), PALE_STONE * 0.94)
            if lod or b0 <= 0.0 or b1 <= 0.0:
                continue
            tone = PALE_STONE * (0.86 if rng.random() < 0.5 else 0.99)
            deep = 0.15
            ring = [np.array([x + sign * 0.02, y, z]) for y, z in ((b0, z0), (b1, z1), (b1 + deep, z1), (b0 + deep, z0))]
            wall = [np.array([x, p[1], p[2]]) for p in ring]
            face(builder, ring, outward(side), tone)
            face(builder, [ring[2], ring[3], wall[3], wall[2]], UP, tone)
            face(builder, [ring[0], ring[1], wall[1], wall[0]], DOWN, tone * 0.85)
    for (z, top, low), side in ((line[0], "north"), (line[-1], "south")):
        if top - low > 1e-6:
            face(builder, [np.array(p) for p in ((x0, low, z), (x1, low, z), (x1, top, z), (x0, top, z))], outward(side), PALE_STONE * 0.9)
    if lod == 0:
        for z0, z1 in ((spec["z0"] + 0.17, spec["z0"] + 0.55), (spec["z1"] - 0.38, spec["z1"])):
            for a, b, side in ((x0 - 0.10, x0, "west"), (x1, x1 + 0.10, "east")):
                add_block(builder, (a, 0.0, z0, b, 0.30, z1), STONE, PALE_STONE, sides=("north", "south", side), bottom=True)
