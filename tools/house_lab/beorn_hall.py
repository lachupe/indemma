from __future__ import annotations

import itertools
import json
import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

SPACE = "space:beorns-hall"
ROOMS = ["9705", "9706", "103153"]
HALF = 12.0
WALL_OUT = HALF - 0.2
LOG = "vale_log"
LOG_MATERIAL = "home_timber"
LOG_THICK = 0.7
LOG_RADIUS = LOG_THICK / 2
LOG_STEP = 0.62
LOG_FIRST = 0.3
COURSES = 6
EAVE = 3.55
PITCH = 46.0
SLAB = 0.16
HALL_NORTH, HALL_SOUTH = -2.0, 8.0
HALL_MIDDLE = (HALL_NORTH + HALL_SOUTH) / 2
HALL_HALF = (HALL_SOUTH - HALL_NORTH) / 2 + 0.7
WING_OUT, WING_IN = 12.0, 8.0
WING_EAVE_OUT = WING_OUT
WING_HALF = (WING_OUT - WING_IN) / 2
PORCH_FRONT = 11.0
DECK_TOP = 0.6
NEAR, MIDDLE, WHOLE = 0, 1, 2
DOOR_WIDTH, DOOR_HEIGHT = 2.95, 3.5
JAMB_THICK = 0.4
JAMB_X = DOOR_WIDTH / 2 + JAMB_THICK / 2
LINTEL_THICK = 0.5
BAYS = {"north": {"wall": "hall-north", "z": HALL_NORTH, "way": ["9705", "south"]},
        "south": {"wall": "south", "z": HALL_SOUTH, "way": ["9706", "south"]}}
KEEP_CLEAR = 1.5
BARK = ("c4b8a4", "b8ad9a", "cfc3ad", "aea594", "bfb29a", "a89d8a")
DARK_LOG = "7a6c5a"
BOARD = "4b4237"
WOOD = "7a6446"
DARK = "2a241f"
STRAW = "d9c27a"
WOOL = "e8e2d2"
TAN = math.tan(math.radians(PITCH))
COS, SIN = math.cos(math.radians(PITCH)), math.sin(math.radians(PITCH))
TOP = LOG_FIRST + (COURSES - 1) * LOG_STEP + LOG_RADIUS
RIDGE_WING = EAVE + WING_HALF * TAN
RIDGE_HALL = EAVE + HALL_HALF * TAN

HEARTH = {"centre": (3.0, HALL_MIDDLE), "size": (3.0, 2.0)}
PILLARS_X = (-5.6, -2.4, 2.4, 5.6)
PILLARS_Z = (HALL_MIDDLE - 2.8, HALL_MIDDLE + 2.8)
PILLAR_THICK = 0.62
PILLAR_TOP = 4.6
BRACKET_Y = 1.8
PLATFORM_DEEP = 2.5
PLATFORM_HIGH = 0.4
HALL_IN = (-(WING_IN - 0.35), HALL_NORTH + 0.35, WING_IN - 0.35, HALL_SOUTH - 0.35)
LOUVRE_X = (1.2, 4.8)
TRUNK = {"x0": -7.6, "x1": -1.9, "z": -9.0, "radius": 0.66}


def rnd(value: float) -> float:
    return round(value, 4) + 0.0


class Rows:
    def __init__(self, seed: str):
        self.rows: list[dict] = []
        self.rng = random.Random(seed)

    def add(self, key: str, part: str, shape: str, origin, size, yaw: float = 0.0, material: str = "plank", colour: str = "", role: str = "exterior", layer: str = "walls",
            pitch: float = 0.0, roll: float = 0.0, detail: int = WHOLE, **more) -> dict:
        row = {"key": key, "part": part, "shape": shape, "role": role, "layer": layer, "origin": [rnd(v) for v in origin], "size": [rnd(v) for v in size],
               "yaw": rnd(yaw % 360.0), "pitch": rnd(pitch), "material": material}
        if roll:
            row["roll"] = rnd(roll)
        if colour:
            row["colour"] = colour
        if detail != WHOLE:
            row["detail"] = detail
        row.update(more)
        self.rows.append(row)
        return row

    def box(self, key, part, lo, hi, material, colour="", **more) -> dict:
        origin = [(a + b) / 2 for a, b in zip(lo, hi, strict=True)]
        size = [b - a for a, b in zip(lo, hi, strict=True)]
        return self.add(key, part, "box", origin, size, material=material, colour=colour, **more)

    def log(self, key: str, origin, length: float, yaw: float, thick: float | None = None, colour: str = "", pitch: float = 0.0, roll: float = 0.0, **more) -> dict:
        thick = thick or LOG_THICK * self.rng.uniform(0.93, 1.0)
        tone = colour or self.tone()
        return self.add(key, LOG, "anchor", origin, (length, thick, thick), yaw, LOG_MATERIAL, tone, pitch=pitch, roll=roll, **more)

    def tone(self) -> str:
        return self.rng.choice(BARK)

    def prism(self, key: str, part: str, section: list[tuple[float, float]], axis: str, lo: float, hi: float, material: str, colour: str = "", layer: str = "roof",
              role: str = "cutaway", **more) -> dict:
        """A convex prism: `section` in the plane across `axis` (x: (z, y); z: (x, y)), run from `lo` to `hi` along the axis."""
        middle = (lo + hi) / 2
        low_u = min(p[0] for p in section)
        high_u = max(p[0] for p in section)
        low_y = min(p[1] for p in section)
        high_y = max(p[1] for p in section)
        cu, cy = (low_u + high_u) / 2, (low_y + high_y) / 2
        flat = [(u - cu, y - cy) for u, y in section]
        half = (hi - lo) / 2
        points = []
        for end in (-half, half):
            for u, y in flat:
                points.append([end, y, u] if axis == "x" else [u, y, end])
        count = len(flat)
        faces = [list(range(count)), list(range(count, 2 * count))] + [[i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count)]
        origin = (middle, cy, cu) if axis == "x" else (cu, cy, middle)
        size = (hi - lo, high_y - low_y, high_u - low_u) if axis == "x" else (high_u - low_u, high_y - low_y, hi - lo)
        return self.add(key, part, "hull", origin, size, material=material, colour=colour, layer=layer, role=role,
                        points=[[rnd(v) for v in p] for p in points], faces=faces, **more)


def wall_segments() -> list[dict]:
    r = LOG_RADIUS
    out_x = WALL_OUT - r
    return [
        {"name": "west", "axis": "z", "at": -out_x, "lo": -out_x, "hi": HALL_SOUTH, "ends": ("meet", "meet")},
        {"name": "east", "axis": "z", "at": out_x, "lo": -out_x, "hi": HALL_SOUTH, "ends": ("meet", "meet")},
        {"name": "west-end", "axis": "x", "at": -out_x, "lo": -out_x, "hi": -WING_IN, "ends": ("meet", "meet")},
        {"name": "east-end", "axis": "x", "at": -out_x, "lo": WING_IN, "hi": out_x, "ends": ("meet", "meet")},
        {"name": "west-court", "axis": "z", "at": -WING_IN, "lo": -out_x, "hi": HALL_SOUTH, "ends": ("meet", "meet")},
        {"name": "east-court", "axis": "z", "at": WING_IN, "lo": -out_x, "hi": HALL_SOUTH, "ends": ("meet", "meet")},
        {"name": "hall-north", "axis": "x", "at": HALL_NORTH, "lo": -WING_IN, "hi": WING_IN, "ends": ("meet", "meet")},
        {"name": "south", "axis": "x", "at": HALL_SOUTH, "lo": -out_x, "hi": out_x, "ends": ("meet", "meet")},
    ]


def cut(rng: random.Random, low: float, high: float, longest: float = 8.6) -> list[tuple[float, float]]:
    count = max(1, math.ceil((high - low) / longest))
    marks = [low, *(low + (high - low) * i / count + rng.uniform(-0.5, 0.5) for i in range(1, count)), high]
    return list(itertools.pairwise(marks))


BAY_WALLS = {bay["wall"] for bay in BAYS.values()}
OUTWARD = {"west": (-1.0, 0.0), "east": (1.0, 0.0), "west-end": (0.0, -1.0), "east-end": (0.0, -1.0)}


def hewn_log(rows: Rows, key: str, origin, length: float, yaw: float, course: int, outward: tuple[float, float] | None, knots: bool = True) -> None:
    """One hardly-worked trunk: its own thickness, uneven ends, a slight bend, a knot or two on the faces."""
    rng = rows.rng
    thick = 0.62 + 0.035 * (course % 3) + rng.uniform(0.0, 0.1)
    short_a = rng.uniform(0.0, 0.22) if rng.random() < 0.6 else -rng.uniform(0.0, 0.1)
    short_b = rng.uniform(0.0, 0.22) if rng.random() < 0.6 else -rng.uniform(0.0, 0.1)
    length = length - short_a - short_b
    shift = (short_a - short_b) / 2
    x, y, z = origin
    along = (1.0, 0.0) if yaw % 180.0 < 45.0 else (0.0, 1.0)
    x, z = x + along[0] * shift, z + along[1] * shift
    if outward is not None:
        pull = LOG_RADIUS - thick / 2
        x, z = x + outward[0] * pull, z + outward[1] * pull
    rows.log(key, (x, y, z), length, yaw + rng.uniform(-1.1, 1.1), thick, pitch=rng.uniform(-0.8, 0.8))
    if not knots:
        return
    for k in range(rng.choice((0, 1, 1, 2))):
        side = outward if outward is not None else rng.choice(((0.0, 1.0), (0.0, -1.0), (1.0, 0.0), (-1.0, 0.0)))
        if along[0] * side[0] + along[1] * side[1] != 0.0:
            side = (along[1], along[0])
        t = rng.uniform(-0.4, 0.4) * length
        kx, kz = x + along[0] * t + side[0] * (thick / 2 - 0.02), z + along[1] * t + side[1] * (thick / 2 - 0.02)
        rows.add(f"{key}/knot/{k}", "log_knot", "box", (kx, y + rng.uniform(-0.15, 0.2), kz), (0.2, 0.16, 0.16) if side[0] else (0.16, 0.16, 0.2), rng.uniform(-30, 30), "home_timber", DARK_LOG, detail=NEAR)


def walls(rows: Rows) -> None:
    for course in range(COURSES):
        y = LOG_FIRST + course * LOG_STEP
        for seg in wall_segments():
            runs_x = seg["axis"] == "x"
            carries = (course % 2 == 0) == runs_x
            lo, hi = seg["lo"], seg["hi"]
            lo += -LOG_RADIUS if carries else LOG_RADIUS
            hi += LOG_RADIUS if carries else -LOG_RADIUS
            spans = cut(rows.rng, lo, hi)
            if seg["name"] in BAY_WALLS:
                spans = cut(rows.rng, lo, -JAMB_X) + cut(rows.rng, JAMB_X, hi)
            for i, (a, b) in enumerate(spans):
                mid, length = (a + b) / 2, b - a
                origin = (mid, y, seg["at"]) if runs_x else (seg["at"], y, mid)
                hewn_log(rows, f"wall/{seg['name']}/{course}/{i}", origin, length, 0.0 if runs_x else 90.0 + (180.0 if rows.rng.random() < 0.5 else 0.0), course, OUTWARD.get(seg["name"]))


def door_bays(rows: Rows) -> None:
    for name, bay in BAYS.items():
        z = bay["z"]
        for i, side in enumerate((-1, 1)):
            rows.log(f"doorbay/{name}/jamb/{i}", (side * JAMB_X, DOOR_HEIGHT / 2, z), DOOR_HEIGHT, 0.0, JAMB_THICK * rows.rng.uniform(1.0, 1.15), roll=90.0, pitch=rows.rng.uniform(-0.6, 0.6))
        rows.log(f"doorbay/{name}/lintel", (0.0, DOOR_HEIGHT + LINTEL_THICK / 2, z), DOOR_WIDTH + 2 * JAMB_THICK + 0.5, 0.0, LINTEL_THICK)


def shut_twins() -> list[dict]:
    rows = Rows("beorns-hall-shut")
    for name, bay in BAYS.items():
        for course in range(COURSES):
            before = len(rows.rows)
            hewn_log(rows, f"doorbay/{name}/shut" + (f"/{course}" if course else ""), (0.0, LOG_FIRST + course * LOG_STEP, bay["z"]), 2 * JAMB_X + 0.2, 0.0, course, None, knots=False)
            if course == 0:
                rows.rows[before]["way"] = bay["way"]
    return rows.rows


def roof_under(half_run: float, y_eave: float, depth: float) -> float:
    return half_run - (depth - y_eave) / TAN


def gable_logs(rows: Rows, key: str, axis: str, at: float, centre: float, half_eave: float, y_eave: float, start: float, margin: float = 0.3) -> None:
    y = start
    course = 0
    while True:
        reach = half_eave - (y + LOG_RADIUS - y_eave) / TAN - margin
        if reach < 0.45:
            break
        origin = (centre, y, at) if axis == "x" else (at, y, centre)
        rows.log(f"{key}/{course}", origin, 2 * reach, 0.0 if axis == "x" else 90.0)
        y += LOG_STEP
        course += 1


def slope_slab(rows: Rows, key: str, side: int, ridge_u: float, eave_u: float, eave_y: float, ridge_y: float, axis: str, lo: float, hi: float, colour: str = BOARD) -> None:
    """One slope: lower edge at `eave_u`, upper at `ridge_u`, a slab SLAB thick on top of that line (side -1 or +1 is which way the slope leans)."""
    n = (side * SIN, COS)
    p0, p1 = (eave_u, eave_y), (ridge_u, ridge_y)
    section = [p0, p1, (p1[0] + n[0] * SLAB, p1[1] + n[1] * SLAB), (p0[0] + n[0] * SLAB, p0[1] + n[1] * SLAB)]
    rows.prism(key, "roof_plane", section, axis, lo, hi, "shingle", colour)


def boards(rows: Rows, key: str, side: int, ridge_u: float, eave_u: float, eave_y: float, axis: str, lo: float, hi: float, count: int = 0) -> None:
    """Many narrow split boards in uneven courses over a slab; the lowest course is ragged, each course lifts a little over the one below."""
    rng = rows.rng
    run = abs(ridge_u - eave_u) / COS
    rise = EAVE_RISE(ridge_u, eave_u)
    n = (side * SIN, COS)
    x = lo + rng.uniform(0.0, 0.1)
    column = 0
    while x < hi - 0.12:
        width = min(rng.uniform(0.24, 0.40), hi - x)
        s = rng.uniform(0.0, 0.35)
        course = 0
        while s < run - 0.05:
            end = min(s + rng.uniform(1.7, 2.9), run)
            if run - end < 0.6:
                end = run
            length = end - s + 0.1
            t = (s + end) / 2 / run
            lift = SLAB + 0.02 + 0.025 * course + rng.uniform(0.0, 0.035)
            at_u = eave_u + (ridge_u - eave_u) * t + n[0] * lift
            at_y = eave_y + rise * t + n[1] * lift
            middle = x + width / 2
            origin = (middle, at_y, at_u) if axis == "x" else (at_u, at_y, middle)
            size = (width * 0.93, 0.045, length) if axis == "x" else (length, 0.045, width * 0.93)
            rows.add(f"{key}/{column}/{course}", "roof_board", "box", origin, size, rng.uniform(-1.5, 1.5) if axis == "x" else 0.0, "plank", rng.choice(("2a251e", "332c23", "3b3328", "28221b", "453b2e")),
                     role="cutaway", layer="roof", detail=NEAR, pitch=(side * PITCH if axis == "x" else 0.0), roll=(side * PITCH if axis == "z" else 0.0))
            if end >= run:
                break
            s = end - 0.1
            course += 1
        x += width
        column += 1


def EAVE_RISE(ridge_u: float, eave_u: float) -> float:
    return abs(ridge_u - eave_u) * TAN


def hall_roof(rows: Rows) -> None:
    ridge_z = HALL_MIDDLE
    for side, name in ((-1, "north"), (1, "south")):
        eave_z = ridge_z + side * HALL_HALF
        slope_slab(rows, f"roof/hall-{name}/slab", side, ridge_z, eave_z, EAVE, RIDGE_HALL, "x", -WING_IN, WING_IN)
        boards(rows, f"roof/hall-{name}/board", side, ridge_z, eave_z, EAVE, "x", -WING_IN, WING_IN)
    rows.log("roof/hall-ridge", (0.0, RIDGE_HALL + 0.1, ridge_z), 2 * WING_IN + 0.6, 0.0, 0.5, DARK_LOG, layer="roof", role="cutaway")


def wing_roof(rows: Rows, side: int) -> None:
    name = "west" if side < 0 else "east"
    ridge_x = side * (WING_OUT + WING_IN) / 2
    z0, z1 = -WING_OUT, HALL_SOUTH + LOG_RADIUS
    slope_slab(rows, f"roof/wing-{name}/outer", -side, ridge_x, side * WING_EAVE_OUT, EAVE, RIDGE_WING, "z", z0, z1)
    slope_slab(rows, f"roof/wing-{name}/inner", side, ridge_x, side * WING_IN, EAVE, RIDGE_WING, "z", z0, z1)
    boards(rows, f"roof/wing-{name}/outer-board", -side, ridge_x, side * WING_EAVE_OUT, EAVE, "z", z0, z1)
    boards(rows, f"roof/wing-{name}/inner-board", side, ridge_x, side * WING_IN, EAVE, "z", z0, z1)
    rows.log(f"roof/wing-{name}-ridge", (ridge_x, RIDGE_WING + 0.1, (z0 + z1) / 2), z1 - z0, 90.0, 0.5, DARK_LOG, layer="roof", role="cutaway")


def gables(rows: Rows) -> None:
    for side, name in ((-1, "west"), (1, "east")):
        centre = side * (WING_OUT + WING_IN) / 2
        gable_logs(rows, f"gable/{name}-north", "x", -WALL_OUT + LOG_RADIUS, centre, WING_HALF - 0.0, EAVE, TOP + LOG_RADIUS - 0.05)
        gable_logs(rows, f"gable/{name}-south", "x", HALL_SOUTH, centre, WING_HALF - 0.0, EAVE, TOP + LOG_RADIUS - 0.05)
        wall_y = RIDGE_WING - abs(centre - side * WING_IN) * TAN
        gable_logs(rows, f"gable/hall-{name}", "z", side * WING_IN, HALL_MIDDLE, HALL_HALF, EAVE, max(TOP + LOG_RADIUS, wall_y + 0.1))


def gable_fill(rows: Rows) -> None:
    for side, name in ((-1, "west"), (1, "east")):
        centre = side * (WING_OUT + WING_IN) / 2
        top = RIDGE_WING - SLAB
        wing = [(centre - WING_HALF, EAVE - 0.05), (centre + WING_HALF, EAVE - 0.05), (centre, top)]
        rows.prism(f"gable/{name}-north/fill", "gable", wing, "z", -WALL_OUT, -WALL_OUT + 0.4, LOG_MATERIAL, "9a8f7c", layer="walls", role="exterior")
        rows.prism(f"gable/{name}-south/fill", "gable", wing, "z", HALL_SOUTH - 0.2, HALL_SOUTH + 0.2, LOG_MATERIAL, "9a8f7c", layer="walls", role="exterior")
        hall = [(HALL_MIDDLE - HALL_HALF + 0.2, EAVE - 0.05), (HALL_MIDDLE + HALL_HALF - 0.2, EAVE - 0.05), (HALL_MIDDLE, RIDGE_HALL - SLAB)]
        lo, hi = sorted((side * WING_IN - 0.3, side * WING_IN + 0.3))
        rows.prism(f"gable/hall-{name}/fill", "gable", hall, "x", lo, hi, LOG_MATERIAL, "9a8f7c", layer="walls", role="exterior")


def louvre(rows: Rows) -> None:
    """A low boarded lantern standing on the ridge: stout posts sunk in the roof, solid lower boards, slats above, its own small roof close over the posts."""
    x0, x1 = LOUVRE_X
    z = HALL_MIDDLE
    top = RIDGE_HALL
    for i, px in enumerate((x0 + 0.2, x1 - 0.2)):
        for j, dz in enumerate((-0.92, 0.92)):
            rows.log(f"louvre/post/{i}/{j}", (px, top - 0.1, z + dz), 2.0, 0.0, 0.3, DARK_LOG, roll=90.0, layer="roof", role="cutaway")
    for j, dz in enumerate((-1.0, 1.0)):
        rows.box(f"louvre/board/{j}", "louvre", (x0 - 0.1, top - 1.05, z + dz - 0.05), (x1 + 0.1, top + 0.12, z + dz + 0.05), "plank", "5b4f40", layer="roof", role="cutaway")
        rows.box(f"louvre/dark/{j}", "louvre", (x0, top + 0.12, z + dz - 0.03), (x1, top + 0.9, z + dz + 0.03), "plank", "1c1813", layer="roof", role="cutaway")
        for k in range(4):
            y = top + 0.2 + k * 0.2
            rows.box(f"louvre/slat/{j}/{k}", "louvre", (x0 - 0.1, y, z + dz - 0.06), (x1 + 0.1, y + 0.13, z + dz + 0.06), "plank", "5b4f40", layer="roof", role="cutaway", detail=MIDDLE)
    for i, ex in enumerate((x0 - 0.1, x1 + 0.1)):
        rows.box(f"louvre/end/{i}", "louvre", (ex - 0.05, top - 1.05, z - 1.0), (ex + 0.05, top + 0.55, z + 1.0), "plank", "5b4f40", layer="roof", role="cutaway")
    section = [(z - 1.4, top + 0.8), (z - 1.4, top + 0.9), (z, top + 1.6), (z + 1.4, top + 0.9), (z + 1.4, top + 0.8)]
    rows.prism("louvre/roof", "roof_plane", section, "x", x0 - 0.4, x1 + 0.4, "shingle", BOARD)


def ring_hull(rows: Rows, key: str, part: str, rings: list[list[tuple[float, float, float]]], material: str, colour: str, **more) -> dict:
    """A closed solid through rings of points (each ring a loop of the same length), end caps included."""
    flat = [p for ring in rings for p in ring]
    lows = [min(p[k] for p in flat) for k in range(3)]
    highs = [max(p[k] for p in flat) for k in range(3)]
    centre = [(lo + hi) / 2 for lo, hi in zip(lows, highs, strict=True)]
    count = len(rings[0])
    faces = [list(range(count)), list(range((len(rings) - 1) * count, len(rings) * count))]
    for k in range(len(rings) - 1):
        for i in range(count):
            faces.append([k * count + i, k * count + (i + 1) % count, (k + 1) * count + (i + 1) % count, (k + 1) * count + i])
    return rows.add(key, part, "hull", centre, [h - lo for lo, h in zip(lows, highs, strict=True)], material=material, colour=colour, layer="walls", role="exterior",
                    points=[[rnd(v - c) for v, c in zip(p, centre, strict=True)] for p in flat], faces=faces, **more)


def trunk(rows: Rows) -> None:
    """The felled oak: a tapering, bent trunk of rough rings with bark, a pale hewn wedge, branch stubs, lopped branches and chips on the ground."""
    t = TRUNK
    rng = rows.rng
    sides, steps = 9, 7
    rings = []
    for k in range(steps):
        f = k / (steps - 1)
        x = t["x0"] + (t["x1"] - t["x0"]) * f + (rng.uniform(-0.12, 0.12) if 0 < k < steps - 1 else 0.0)
        radius = t["radius"] * (1.0 - 0.2 * f) * rng.uniform(0.96, 1.05)
        dz = 0.22 * math.sin(math.pi * f * 0.9) + 0.04 * math.sin(7.0 * f)
        dy = radius - 0.02 + 0.05 * f
        turn = rng.uniform(0.0, 0.2)
        ring = []
        for i in range(sides):
            angle = math.tau * i / sides + turn
            reach = radius * rng.uniform(0.92, 1.07)
            ring.append((x, max(0.02, dy + reach * math.sin(angle)), t["z"] + dz + reach * math.cos(angle)))
        rings.append(ring)
    ring_hull(rows, "courtyard/trunk", "felled_oak", rings, LOG_MATERIAL, "8d8372")
    last = [sum(p[k] for p in rings[-1]) / sides for k in range(3)]
    rows.add("courtyard/trunk/end", "felled_oak", "box", (t["x1"] + 0.02, last[1], last[2]), (0.06, t["radius"] * 1.5, t["radius"] * 1.5), 0.0, "plank", "b9a37c", detail=MIDDLE)
    wx = (t["x0"] + t["x1"]) / 2 - 0.4
    rows.add("courtyard/trunk/wedge", "axe_hack", "box", (wx, t["radius"] * 1.88, t["z"] + 0.2), (0.9, 0.5, 0.42), 8.0, "plank", "bfa77c", detail=MIDDLE, roll=-22.0)
    rows.add("courtyard/trunk/wedge/cut", "axe_hack", "box", (wx, t["radius"] * 1.9 + 0.08, t["z"] + 0.2), (0.55, 0.2, 0.3), 8.0, "plank", "1f1a14", detail=NEAR, roll=-22.0)
    for i, x in enumerate((-6.8, -3.4, -2.6)):
        rows.add(f"courtyard/trunk/hack/{i}", "axe_hack", "box", (x, t["radius"] * 1.8, t["z"] + rng.uniform(-0.25, 0.1)), (0.36, 0.14, 0.26), rng.uniform(-25, 25), "plank", "b49d74", detail=NEAR, roll=rng.uniform(-20, 20))
    for i, (x, yaw, roll) in enumerate(((-7.0, 20.0, 55.0), (-5.9, 75.0, -40.0), (-4.3, 150.0, 50.0), (-3.2, 40.0, -60.0), (-2.3, 110.0, 65.0))):
        rows.log(f"courtyard/trunk/stub/{i}", (x, t["radius"] * 1.7, t["z"] + (0.3 if roll > 0 else -0.35)), rng.uniform(0.35, 0.6), yaw, rng.uniform(0.13, 0.2), "8d8372", roll=roll, detail=MIDDLE)
    for i, (x, dz, yaw, length) in enumerate(((-6.8, 1.35, 70.0, 2.4), (-4.6, 1.5, 98.0, 2.9), (-2.7, 1.2, 118.0, 2.1))):
        rows.log(f"courtyard/branch/{i}", (x, 0.16, t["z"] + dz + 0.3), length, yaw, 0.3 - 0.03 * i, "8d8372", pitch=rng.uniform(-3, 3), detail=MIDDLE)
    for i in range(14):
        rows.add(f"courtyard/chip/{i}", "wood_chip", "box", (rng.uniform(wx - 1.6, wx + 1.6), 0.025, t["z"] + rng.uniform(-1.6, 1.8)), (rng.uniform(0.1, 0.28), 0.03, rng.uniform(0.06, 0.12)), rng.uniform(0, 360), "plank", rng.choice(("c8b184", "b49d74", "a48c66")),
                 detail=NEAR, pitch=rng.uniform(-8, 8))


def porch(rows: Rows) -> None:
    z0 = HALL_SOUTH + LOG_RADIUS
    rows.box("porch/deck", "porch_deck", (-HALF, -0.1, z0), (HALF, DECK_TOP, PORCH_FRONT), "plank", "6d5a41")
    for i in range(round((PORCH_FRONT - z0) / 0.3)):
        rows.add(f"porch/plank/{i}", "porch_plank", "box", (0.0, DECK_TOP + 0.005, z0 + 0.15 + i * 0.3), (HALF * 2 - 0.1, 0.02, 0.012), 0.0, "plank", "2a2218", detail=NEAR)
    rows.box("porch/step-1", "porch_step", (-HALF, -0.1, PORCH_FRONT), (HALF, 0.38, PORCH_FRONT + 0.5), "plank", "6d5a41")
    rows.box("porch/step-2", "porch_step", (-HALF, -0.1, PORCH_FRONT + 0.5), (HALF, 0.17, HALF), "plank", "6d5a41")
    for side in (-1, 1):
        x = side * (HALF - 0.2)
        rows.box(f"porch/cheek/{side}", "porch_cheek", (x - 0.14, -0.1, PORCH_FRONT), (x + 0.14, 0.8, HALF), "home_timber", "a89c88")
        for k, y in enumerate((DECK_TOP + 0.2, DECK_TOP + 0.62, DECK_TOP + 1.0)):
            rows.log(f"porch/rail/{side}/{k}", (x, y, (z0 + PORCH_FRONT) / 2), PORCH_FRONT - z0, 90.0, 0.4)
    posts = (-11.4, -7.6, -3.8, 3.8, 7.6, 11.4)
    for i, x in enumerate(posts):
        rows.log(f"porch/post/{i}", (x, (3.2 + DECK_TOP) / 2, PORCH_FRONT - 0.5), 3.2 - DECK_TOP, 0.0, 0.55, roll=90.0)
    for side in (-1, 1):
        lo, hi = (-11.0, -3.6) if side < 0 else (3.6, 11.0)
        rows.box(f"porch/bench/{side}/seat", "bench", (lo, DECK_TOP + 0.42, z0 + 0.1), (hi, DECK_TOP + 0.56, z0 + 0.7), "plank", "6d5a41")
        rows.box(f"porch/bench/{side}/back", "bench", (lo, DECK_TOP + 0.56, z0 + 0.0), (hi, DECK_TOP + 1.0, z0 + 0.1), "plank", "5d4c36", detail=MIDDLE)
        for k in range(3):
            x = lo + 0.5 + k * (hi - lo - 1.0) / 2
            rows.box(f"porch/bench/{side}/leg/{k}", "bench", (x - 0.14, DECK_TOP, z0 + 0.2), (x + 0.14, DECK_TOP + 0.42, z0 + 0.6), "home_timber", "a89c88", detail=MIDDLE)
    slab_y_low, slab_y_high = 2.8, 3.3
    n = (PORCH_FRONT + 0.5 - (z0 - 0.35))
    low = [(z0 - 0.35, slab_y_high), (z0 - 0.35 + n, slab_y_low), (z0 - 0.35 + n, slab_y_low + SLAB), (z0 - 0.35, slab_y_high + SLAB)]
    rows.prism("porch/roof", "roof_plane", low, "x", -HALF, HALF, "shingle", BOARD)
    rows.box("porch/beam", "porch_beam", (-HALF, slab_y_low - 0.3, PORCH_FRONT - 0.7), (HALF, slab_y_low, PORCH_FRONT - 0.3), "home_timber", "9a8e7a", detail=MIDDLE)


def exterior() -> list[dict]:
    rows = Rows("beorns-hall-outside")
    walls(rows)
    door_bays(rows)
    gables(rows)
    hall_roof(rows)
    for side in (-1, 1):
        wing_roof(rows, side)
    gable_fill(rows)
    louvre(rows)
    porch(rows)
    trunk(rows)
    return rows.rows


def interior() -> list[dict]:
    rows = Rows("beorns-hall-inside")
    x0, z0, x1, z1 = HALL_IN
    rows.box("floor", "floor", (x0 - 0.1, 0.0, z0 - 0.1), (x1 + 0.1, 0.08, z1 + 0.1), "plank", "6a5640", role="floor", layer="floor")
    rafter_run = HALL_HALF / COS
    for i in range(round((x1 - x0) / 1.0) + 1):
        x = x0 + i * (x1 - x0) / round((x1 - x0) / 1.0)
        for side in (-1, 1):
            u = HALL_MIDDLE + side * (HALL_HALF / 2)
            y = EAVE + (HALL_HALF / 2) * TAN - SLAB - 0.12
            rows.add(f"rafter/{i}/{side}", "rafter", "box", (x, y, u), (0.18, 0.2, rafter_run), 0.0, "timber", DARK, role="interior", layer="roof", pitch=side * PITCH, detail=MIDDLE)
    for i, z in enumerate(PILLARS_Z):
        for j, x in enumerate(PILLARS_X):
            rows.log(f"pillar/{i}/{j}", (x, PILLAR_TOP / 2, z), PILLAR_TOP, 0.0, PILLAR_THICK, "a08c70", roll=90.0, role="interior")
            facing = 1.0 if z < HALL_MIDDLE else -1.0
            rows.box(f"pillar/{i}/{j}/bracket", "torch_bracket", (x - 0.04, BRACKET_Y - 0.04, z + facing * PILLAR_THICK / 2), (x + 0.04, BRACKET_Y + 0.04, z + facing * (PILLAR_THICK / 2 + 0.34)), "plank", DARK, role="interior",
                     detail=MIDDLE)
            rows.box(f"pillar/{i}/{j}/torch", "torch", (x - 0.07, BRACKET_Y, z + facing * (PILLAR_THICK / 2 + 0.22)), (x + 0.07, BRACKET_Y + 0.42, z + facing * (PILLAR_THICK / 2 + 0.36)), "plank", "3a2e22", role="interior",
                     detail=MIDDLE)
            rows.add(f"pillar/{i}/{j}/stub", "branch_stub", "box", (x + 0.2, PILLAR_TOP - 0.45, z), (0.5, 0.16, 0.16), 25.0, "log", "a08c70", role="interior", detail=NEAR, roll=35.0)
    for i, z in enumerate(PILLARS_Z):
        rows.log(f"plate/{i}", (0.0, PILLAR_TOP + 0.2, z), x1 - x0, 0.0, 0.5, "6e6252", role="interior")
    for i in range(1, round((x1 - x0) / 2.4)):
        x = x0 + i * (x1 - x0) / round((x1 - x0) / 2.4)
        rows.log(f"tie/{i}", (x, PILLAR_TOP + 0.55, HALL_MIDDLE), PILLARS_Z[1] - PILLARS_Z[0] + 1.2, 90.0, 0.4, "6e6252", role="interior", detail=MIDDLE)
    cx, cz = HEARTH["centre"]
    w, d = HEARTH["size"]
    rows.box("hearth/ash", "hearth", (cx - w / 2 + 0.3, 0.0, cz - d / 2 + 0.3), (cx + w / 2 - 0.3, 0.12, cz + d / 2 - 0.3), "earth", "2b2622", role="interior")
    rows.box("hearth/edge-n", "hearth_stone", (cx - w / 2, 0.0, cz - d / 2), (cx + w / 2, 0.3, cz - d / 2 + 0.3), "rubble", "8d867a", role="interior")
    rows.box("hearth/edge-s", "hearth_stone", (cx - w / 2, 0.0, cz + d / 2 - 0.3), (cx + w / 2, 0.3, cz + d / 2), "rubble", "8d867a", role="interior")
    rows.box("hearth/edge-w", "hearth_stone", (cx - w / 2, 0.0, cz - d / 2 + 0.3), (cx - w / 2 + 0.3, 0.3, cz + d / 2 - 0.3), "rubble", "8d867a", role="interior")
    rows.box("hearth/edge-e", "hearth_stone", (cx + w / 2 - 0.3, 0.0, cz - d / 2 + 0.3), (cx + w / 2, 0.3, cz + d / 2 - 0.3), "rubble", "8d867a", role="interior")
    for k, (dx, dz, yaw) in enumerate(((-0.55, -0.15, 15.0), (0.35, 0.25, 95.0), (0.0, 0.0, 55.0))):
        rows.log(f"hearth/log/{k}", (cx + dx, 0.3, cz + dz), 1.3, yaw, 0.28, "3a342e", role="interior")
    for side, name in ((-1, "west"), (1, "east")):
        inner = side * (WING_IN - 0.35)
        outer = inner - side * PLATFORM_DEEP
        rows.box(f"platform/{name}", "platform", (min(inner, outer), 0.0, z0), (max(inner, outer), PLATFORM_HIGH, z1), "plank", "6d5a41", role="interior")
        rows.log(f"platform/{name}/edge", (outer, PLATFORM_HIGH / 2 + 0.05, (z0 + z1) / 2), z1 - z0, 90.0, 0.45, "b0a48c", role="interior")
        beds = 4
        span = (z1 - z0 - 1.0) / beds
        for k in range(beds):
            zc = z0 + 0.5 + span * (k + 0.5)
            mid = (inner + outer) / 2
            straw = k % 2 == 0
            rows.box(f"platform/{name}/bed/{k}", "bed", (mid - 0.9, PLATFORM_HIGH, zc - span / 2 + 0.1), (mid + 0.9, PLATFORM_HIGH + 0.14, zc + span / 2 - 0.1), "straw" if straw else "plaster", STRAW if straw else WOOL,
                     role="interior", detail=MIDDLE)
            if not straw:
                rows.box(f"platform/{name}/bed/{k}/fold", "bed", (mid - 0.7, PLATFORM_HIGH + 0.14, zc - 0.5), (mid + 0.7, PLATFORM_HIGH + 0.26, zc + 0.5), "plaster", "d8d0bc", role="interior", detail=NEAR)
    return rows.rows


def turned(point: tuple[float, float, float], pitch: float, yaw: float, roll: float) -> tuple[float, float, float]:
    x, y, z = point
    c, s = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    x, y = x * c - y * s, x * s + y * c
    c, s = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    y, z = y * c - z * s, y * s + z * c
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x * c + z * s, y, -x * s + z * c


def corners(row: dict) -> list[tuple[float, float, float]]:
    if row["shape"] == "hull":
        spots = [tuple(p) for p in row["points"]]
    else:
        h = [v / 2 for v in row["size"]]
        spots = [(a * h[0], b * h[1], c * h[2]) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    return [tuple(o + v for o, v in zip(row["origin"], turned(p, row["pitch"], row["yaw"], row.get("roll", 0.0)), strict=True)) for p in spots]


def bounds(rows: list[dict]) -> tuple[list[float], list[float]]:
    spots = [c for row in rows for c in corners(row)]
    return [min(p[k] for p in spots) for k in range(3)], [max(p[k] for p in spots) for k in range(3)]


def plan() -> dict:
    rows = exterior()
    lows, highs = bounds(rows)
    return {"key": "beorns-hall", "family": "beorning_hall", "old": False, "rooms": ROOMS, "door_foot": [0.0, 0.0, -HALF], "door_side": "north", "leaf_kind": "none",
            "low": [rnd(v) for v in lows], "size": [rnd(h - l) for l, h in zip(lows, highs, strict=True)], "placements": rows, "shut": shut_twins()}


def lab_plan() -> dict:
    doc = plan()
    doc["placements"] = doc["placements"] + interior()
    return doc


def main() -> None:
    import argparse

    parser = argparse.ArgumentParser(description="Beorn's hall plan rows: the outside as the space's outer row, the inside for the lab pictures")
    parser.add_argument("--write", action="store_true", help="put the outer row into data/house_kit/outer_crowns.json")
    parser.add_argument("--lab", metavar="FILE", help="write outside and inside as one plan for tools/house_lab/plain_view.gd")
    args = parser.parse_args()
    if args.lab:
        Path(args.lab).write_text(json.dumps(lab_plan(), separators=(",", ":")), encoding="utf-8")
    if args.write:
        path = ROOT / "data" / "house_kit" / "outer_crowns.json"
        doc = json.loads(path.read_text(encoding="utf-8"))
        doc["spaces"][SPACE] = plan()
        path.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    rows = exterior()
    print(f"outside {len(rows)} rows, inside {len(interior())} rows")


if __name__ == "__main__":
    main()
