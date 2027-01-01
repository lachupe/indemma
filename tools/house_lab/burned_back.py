from __future__ import annotations

import copy
import math
import re

import numpy as np

from tools.house_lab import parts as P

HALF = float(P.CELL) / 2
WALL_TOP = float(P.STOREY)
CUT, CROSS, THICK = -2.0, 0.5, 0.7
BACK = CUT - CROSS
INNER = HALF - THICK
FIN, FIN_FACE = 0.75, 0.15
LOT, YARD_WALL = 9.41, 4.6
CHIMNEY_AT = CUT + 1.0
SOOT = "453d37"
CHAR = "2a2420"
ROOF_CUT = BACK - 0.1
TORN = {-1: (0.4, 1.3, 0.6, 1.7, 0.9), 1: (1.1, 0.3, 1.5, 0.7, 1.2)}
RIDGE_OUT = 0.5
BEAM_END = -5.8
NORTH_OPENINGS = ((-3.6, -1.6), (2.8, 4.8))
NORTH_TOPS = ((-8.0, -5.6, 7.4, 6.3), (-5.6, -3.6, 6.3, 5.0), (-1.6, 0.4, 5.1, 6.5), (0.4, 2.8, 6.1, 4.6), (4.8, 6.4, 4.7, 5.9), (6.4, 8.0, 6.2, 7.1))
SIDE_TOPS = {-1: ((-7.3, -5.6, 7.2, 5.4), (-5.6, -4.0, 5.0, 6.6)), 1: ((-7.3, -6.0, 6.9, 5.8), (-6.0, -4.0, 5.1, 7.3))}
LOOSE = ((-4.9, 5.75, -7.65), (3.6, 4.3, -7.65), (-7.65, 5.25, -5.2))
JOISTS = ((-6.0, -4.3), (-2.4, -7.35), (0.6, -3.6), (4.6, -7.35))
FALLEN = (
    ((-3.4, 8.2, -2.7), (-4.6, 0.3, -6.6), 0.26),
    ((5.3, 5.7, -7.2), (1.2, 0.5, -3.6), 0.26),
    ((-7.1, 5.4, -4.7), (-1.6, 0.45, -5.6), 0.2),
    ((1.0, 0.5, -6.8), (6.6, 0.8, -4.4), 0.24),
    ((2.4, 3.9, -2.7), (4.0, 0.3, -6.2), 0.18),
)
HEAPS = ((-4.4, -4.8, 2.5, 1.7, 1.1), (3.6, -5.3, 2.9, 1.6, 1.3), (-0.6, -3.6, 1.7, 0.9, 0.7),
         (-5.6, -8.0, 1.5, 0.9, 0.7), (0.9, -8.0, 1.7, 0.8, 0.5), (6.2, -8.0, 1.3, 0.95, 0.8))
RIM = ((1.0, 0.1), (0.3, 0.95), (-0.85, 0.6), (-0.75, -0.6), (0.4, -0.95))


def box(key: str, part: str, role: str, x: tuple, y: tuple, z: tuple, material: str, colour: str | None, ground: bool = False) -> dict:
    row = {"key": key, "part": part, "shape": "box", "role": role, "layer": "walls",
           "origin": [round(sum(pair) / 2, 4) for pair in (x, y, z)], "size": [round(pair[1] - pair[0], 4) for pair in (x, y, z)],
           "yaw": 0.0, "pitch": 0.0, "material": material}
    row |= {"colour": colour} if colour else {}
    return row | ({"ground": True} if ground else {})


def hull(key: str, part: str, role: str, layer: str, points, faces, material: str, colour: str | None, ground: bool = False) -> dict:
    points = np.asarray(points, dtype=float)
    low, high = points.min(axis=0), points.max(axis=0)
    middle, heart = (low + high) / 2, points.mean(axis=0)
    turned = []
    for face in faces:
        a, b, c = points[list(face[:3])]
        outward = np.dot(np.cross(b - a, c - a), points[list(face)].mean(axis=0) - heart) > 0
        turned.append(list(face) if outward else list(face)[::-1])
    row = {"key": key, "part": part, "shape": "hull", "role": role, "layer": layer,
           "origin": np.round(middle, 4).tolist(), "size": np.round(high - low, 4).tolist(), "yaw": 0.0, "pitch": 0.0,
           "material": material, "points": np.round(points - middle, 4).tolist(), "faces": turned}
    row |= {"colour": colour} if colour else {}
    return row | ({"ground": True} if ground else {})


def loft(first: list, last: list) -> tuple[list, list]:
    count = len(first)
    sides = [[i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count)]
    return [*first, *last], [list(range(count)), list(range(count, 2 * count)), *sides]


def beam(key: str, part: str, start: tuple, end: tuple, thick: float) -> dict:
    a, b = np.array(start, dtype=float), np.array(end, dtype=float)
    along = (b - a) / np.linalg.norm(b - a)
    across = np.cross(along, (0.0, 1.0, 0.0))
    across *= thick / 2 / np.linalg.norm(across)
    up = np.cross(across, along)
    ring = (across + up, across - up, -across - up, -across + up)
    return hull(key, part, "detail", "walls", *loft([a + r for r in ring], [b + r for r in ring]), "timber", CHAR)


def wedge(key: str, x: tuple, z: tuple, low: float, tops: tuple, along_x: bool, colour: str | None = SOOT, part: str = "broken_wall") -> dict:
    corners = ((x[0], z[0]), (x[1], z[0]), (x[1], z[1]), (x[0], z[1]))
    ends = x if along_x else z

    def top(at: tuple) -> float:
        return tops[0] if at[0 if along_x else 1] == ends[0] else tops[1]

    return hull(key, part, "solid", "walls", *loft([(cx, low, cz) for cx, cz in corners], [(at[0], top(at), at[1]) for at in corners]), "stone", colour)


def heap(key: str, at: tuple) -> dict:
    x, z, wide, deep, high = at
    foot = [(x + u * wide, 0.0, z + v * deep) for u, v in RIM]
    top = [(x + 0.1 * wide + u * wide * 0.35, high, z + v * deep * 0.35) for u, v in RIM]
    return hull(key, "rubble_heap", "detail", "walls", *loft(foot, top), "stone", SOOT, True)


def depth_of(row: dict) -> tuple[float, float]:
    half = row["size"][2] / 2 if row["shape"] == "hull" else row["size"][0 if round(row["yaw"]) % 180 == 90 else 2] / 2
    return row["origin"][2] - half, row["origin"][2] + half


def under_roof(planes: list) -> tuple[float, float, float]:
    points = [np.add(row["origin"], point) for row in planes for point in row["points"]]
    eave = max(abs(point[0]) for point in points)
    ends = [sorted({round(float(point[1]), 4) for point in points if abs(abs(point[0]) - at) < 1e-6}) for at in (0.0, eave)]
    return ends[0][0], (ends[0][0] - ends[1][0]) / eave, ends[0][-1] - ends[0][0]


def kept_front(house: dict) -> tuple[list, list]:
    kept, planes = [], []
    for row in house["placements"]:
        row = copy.deepcopy(row)
        if row["part"] == "roof_plane":
            planes.append(row)
        elif row["part"].startswith("chimney"):
            row["origin"][2] = CHIMNEY_AT
            kept.append(row)
        elif row["part"] == "ridge":
            shift = (ROOF_CUT - RIDGE_OUT - depth_of(row)[0]) / 2
            row["points"] = [[x, y, round(z - shift if z > 0 else z + shift, 4)] for x, y, z in row["points"]]
            row["size"][2] = round(row["size"][2] - 2 * shift, 4)
            row["origin"][2] = round(row["origin"][2] + shift, 4)
            kept.append(row)
        elif row["part"] == "storey_course" and round(row["yaw"]) % 180 == 90:
            row["size"][0], row["origin"][2] = HALF - CUT, (HALF + CUT) / 2
            kept.append(row)
        elif row["part"] != "ceiling" and depth_of(row)[0] >= CUT - 1e-6:
            kept.append(row)
    return kept, planes


def torn_roof(planes: list, ridge: float, slope: float, thick: float) -> list:
    rows = []
    for plane in planes:
        side = 1 if plane["origin"][0] > 0 else -1
        eave, front = plane["size"][0], depth_of(plane)[1]

        def section(near: float, far: float, z: float, side: int = side) -> list:
            return [(side * x, ridge - slope * x + up, z) for x, up in ((near, 0.0), (far, 0.0), (far, thick), (near, thick))]

        look = (plane["part"], "cutaway", "roof")
        rows.append(hull(plane["key"], *look, *loft(section(0.0, eave, ROOF_CUT), section(0.0, eave, front)), plane["material"], plane["colour"]))
        step = eave / len(TORN[side])
        for i, out in enumerate(TORN[side]):
            ends = (i * step, (i + 1) * step)
            rows.append(hull(f"{plane['key']}/torn-{i}", *look, *loft(section(*ends, ROOF_CUT - out), section(*ends, ROOF_CUT)), plane["material"], plane["colour"]))
    return rows


def burned_walls() -> list:
    rows = []
    stone = ("stone", SOOT)
    for side, name in ((-1, "west"), (1, "east")):
        x = tuple(sorted((side * INNER, side * HALF)))
        rows.append(box(f"{name}/burned", "base_course", "exterior", x, (0.0, WALL_TOP), (-INNER, CUT), *stone, True))
        rows.append(box(f"s1/{name}/burned", "broken_wall", "solid", x, (WALL_TOP, 8.7), (-4.0, CUT), *stone))
        for i, (z0, z1, first, last) in enumerate(SIDE_TOPS[side]):
            rows.append(wedge(f"s1/{name}/burned-{i}", x, (z0, z1), WALL_TOP, (first, last), False))
    spans, at = [], -HALF
    for low, high in NORTH_OPENINGS:
        spans.append((at, low))
        at = high
    spans.append((at, HALF))
    wall = (-HALF, -INNER)
    for i, span in enumerate(spans):
        rows.append(box(f"north/burned-{i}", "base_course", "exterior", span, (0.0, WALL_TOP), wall, *stone, True))
    for i, span in enumerate(NORTH_OPENINGS):
        rows.append(box(f"north/burned-sill-{i}", "base_course", "exterior", span, (0.0, 1.1), wall, *stone, True))
        rows.append(box(f"north/burned-head-{i}", "base_course", "exterior", span, (3.2, WALL_TOP), wall, *stone, True))
        rows.append(box(f"north/burned-lintel-{i}", "charred_beam", "detail", (span[0] - 0.3, span[1] + 0.3), (3.0, 3.3), (-HALF - 0.05, -INNER - 0.1), "timber", CHAR, True))
        rows.append(box(f"north/burned-boards-{i}", "charred_board", "solid", span, (1.1, 3.2), (-INNER - 0.3, -INNER - 0.15), "timber", CHAR, True))
    rows += [wedge(f"s1/north/burned-{i}", (x0, x1), wall, WALL_TOP, tops, True) for i, (x0, x1, *tops) in enumerate(NORTH_TOPS)]
    rows += [box(f"s1/burned-stone-{i}", "broken_wall", "detail", (x - 0.28, x + 0.28), (y - 0.25, y + 0.25), (z - 0.26, z + 0.26), *stone) for i, (x, y, z) in enumerate(LOOSE)]
    return rows


def cross_wall(front: dict, ridge: float, slope: float) -> list:
    shoulder = ridge - slope * HALF
    rows = [box("burned/cross-wall", "backing", "solid", (-INNER, INNER), (0.0, shoulder), (BACK, CUT), "stone", SOOT)]
    ends = [[(-HALF, shoulder, z), (0.0, ridge, z), (HALF, shoulder, z)] for z in (BACK, CUT)]
    rows.append(hull("roof/r0/gable-burned", "gable", "cutaway", "walls", *loft(*ends), "stone", SOOT))
    for side, name in ((-1, "west"), (1, "east")):
        x = tuple(sorted((side * (HALF - 0.1), side * (HALF + FIN))))
        tops = tuple(round(ridge - slope * abs(at), 4) for at in x)
        rows.append(wedge(f"burned/fin-{name}", x, (BACK, CUT), 0.0, tops, True, part="backing"))
        rows.append(wedge(f"burned/fin-{name}/front", x, (CUT, CUT + FIN_FACE), 0.0, tops, True, front["colour"], "backing"))
        x = tuple(sorted((side * (HALF + FIN), side * LOT)))
        tops = tuple(YARD_WALL if abs(at) == LOT else round(ridge - slope * abs(at), 4) for at in x)
        rows.append(wedge(f"burned/yard-wall-{name}", x, (BACK, CUT + FIN_FACE), 0.0, tops, True, None, "yard_wall") | {"material": "rubble"})
    return rows


def charred_timbers(ridge: float, slope: float) -> list:
    def rafter(name: str, side: int, z: float, near: float, far: float) -> dict:
        return beam(f"burned/{name}", "bare_rafter", *((side * x, ridge - slope * x - 0.2, z) for x in (near, far)), 0.18)

    rows = [beam("burned/ridge", "bare_ridge", (0.0, ridge - 0.35, CUT - 0.1), (0.0, ridge - 0.35, BEAM_END), 0.28)]
    rows += [rafter("rafter-0", -1, -4.6, 0.1, 5.2), rafter("rafter-1", 1, -4.6, 0.1, 3.1), rafter("rafter-2", 1, -5.5, 0.1, 4.4),
             rafter("rafter-3", -1, -3.7, 0.1, 7.9), rafter("rafter-4", 1, -3.7, 0.1, 7.9)]
    rows += [beam(f"burned/joist-{i}", "charred_beam", (x, 4.0, BACK + 0.2), (x, 4.0, end), 0.24) for i, (x, end) in enumerate(JOISTS)]
    rows += [beam(f"burned/fallen-{i}", "charred_beam", *row) for i, row in enumerate(FALLEN)]
    return rows


def burned_back(house: dict, key: str, quarters: int = 0) -> dict:
    rows = house["placements"]
    gables = [row for row in rows if row["part"] == "gable" and depth_of(row)[0] >= CUT]
    storeys = {row["key"].split("/")[0] for row in rows if row["part"] == "base_course"} & {"s1", "s2"}
    if len(gables) != 1 or gables[0]["origin"][0] or storeys != {"s1"}:
        raise ValueError(f"{house['key']} is no two-storey house with its gable to the street")
    kept, planes = kept_front(house)
    ridge, slope, thick = under_roof(planes)
    floor = box("burned/ash", "ash_floor", "solid", (-INNER, INNER), (0.0, 0.1), (-INNER, BACK), "timber", CHAR, True)
    rows = [*kept, *torn_roof(planes, ridge, slope, thick), *cross_wall(gables[0], ridge, slope), *burned_walls(), floor,
            *charred_timbers(ridge, slope), *(heap(f"burned/heap-{i}", at) for i, at in enumerate(HEAPS))]
    return quarter_turned({**house, "key": key, "placements": rows}, quarters)


def quarter_turned(house: dict, quarters: int) -> dict:
    names = ("south", "east", "north", "west")
    c, s = ((1, 0), (0, 1), (-1, 0), (0, -1))[quarters % 4]

    def turned(at) -> list:
        x, y, z = at
        return [round(c * x + s * z, 4) + 0.0, y, round(c * z - s * x, 4) + 0.0]

    house = copy.deepcopy(house)
    for row in house["placements"]:
        row["key"] = re.sub(r"\b(south|east|north|west)\b", lambda found: names[(names.index(found[0]) + quarters) % 4], row["key"])
        row["origin"] = turned(row["origin"])
        if row["shape"] == "hull":
            row["points"] = [turned(point) for point in row["points"]]
            row["size"] = [abs(v) for v in turned(row["size"])]
        else:
            row["yaw"] = math.fmod(row["yaw"] + 90.0 * quarters, 360.0)
    return house
