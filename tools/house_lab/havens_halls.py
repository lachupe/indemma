from __future__ import annotations

import hashlib
import math
import re
from itertools import pairwise

import numpy as np

SIDES = {"north": (0.0, -1.0), "south": (0.0, 1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
FACING = {"north": "south", "south": "north", "east": "west", "west": "east"}
WALL_TOP = 4.15
WALL_STEEP = 1.85
ROOF_STEEP = 1.2
LEAST_WALL = 0.32
SINK = 0.04
BAY = 4.0
GATE_WIDTH = 4.4
WINDOW = {"half": 0.9, "sill": 1.1, "top": 3.1}
PLINTH = 0.34
CORNICE = 3.81
PIER = 1.15
ROOF_STEPS = (8, 4)
LARGE = 0.12
PILASTER = {"half": 0.2, "proud": 0.16}
TRIM = np.array([0.80, 0.79, 0.75], dtype=np.float64)
PANE = np.array([0.32, 0.39, 0.44], dtype=np.float64)
LEAF = np.array([0.46, 0.45, 0.42], dtype=np.float64)
STEP_STONE = np.array([0.72, 0.74, 0.73], dtype=np.float64)
TERRACE = np.array([0.74, 0.76, 0.75], dtype=np.float64)
SLATES = (
    np.array([0.42, 0.49, 0.54], dtype=np.float64),
    np.array([0.48, 0.54, 0.58], dtype=np.float64),
    np.array([0.38, 0.45, 0.51], dtype=np.float64),
    np.array([0.52, 0.57, 0.60], dtype=np.float64),
)


def share_of(key: str) -> float:
    return int.from_bytes(hashlib.sha256(key.encode("utf-8")).digest()[:4], "little") / 4294967295.0


def face(builder, points: list, outward, colour, normals: list | None = None, colours: list | None = None) -> None:
    turn = np.zeros(3)
    for one, other in zip(points, [*points[1:], points[0]], strict=True):
        turn += np.cross(one, other)
    order = list(range(len(points)))
    if float(np.dot(turn, outward)) < 0.0:
        order.reverse()
    for i in range(1, len(order) - 1):
        a, b, c = order[0], order[i], order[i + 1]
        shades = (colour, None, None) if colours is None else (colours[a], colours[b], colours[c])
        slants = (None, None, None) if normals is None else (normals[a], normals[b], normals[c])
        builder.add_tri(points[a], points[b], points[c], *shades, *slants)


def slope_axis(side: str) -> int:
    return 0 if side in ("north", "south") else 2


def out_and_along(side: str, point) -> tuple[float, float]:
    ox, oz = SIDES[side]
    return point[0] * ox + point[2] * oz, point[slope_axis(side)]


def standing_points(row: dict) -> list:
    yaw = math.radians(row.get("yaw", 0.0))
    cy, sy = math.cos(yaw), math.sin(yaw)
    ox, oy, oz = row["origin"]
    return [(ox + x * cy + z * sy, oy + y, oz - x * sy + z * cy) for x, y, z in row["points"]]


def spread(values) -> tuple[float, float]:
    held = list(values)
    return min(held), max(held)


def roof_model(placements: list[dict]) -> dict:
    slopes: dict[str, list] = {}
    gables: dict[str, dict] = {}
    model = {"slopes": slopes, "gables": gables, "verges": {}, "eaves": {}, "heads": {}, "ridge": None, "lights": [], "spires": []}
    ridge = []
    recessed = {row["key"].split("/")[1].split("-")[0] for row in placements if row["key"].startswith("back/")}
    for row in placements:
        words = re.split(r"[/-]", row["key"])
        side = words[1]
        if row["part"] == "roof_plane":
            held = [(*out_and_along(side, p), p[1]) for p in standing_points(row)]
            near, far = spread(u for u, _, _ in held)
            low, high = spread(v for _, v, _ in held)
            tops = [max(y for u, _, y in held if abs(u - at) < 1e-3) for at in (near, far)]
            slopes.setdefault(side, []).append({"u": (near, far), "y": tuple(tops), "v": (low, high)})
        elif words[0] == "head":
            held = [(*out_and_along(side, p), p[1]) for p in standing_points(row)]
            model["heads"][side] = {"out": max(u for u, _, _ in held), "v": spread(v for _, v, _ in held), "top": max(y for _, _, y in held)}
        elif row["part"] == "gable":
            if side in recessed and words[0] != "back":
                continue
            held = [out_and_along(side, p) for p in standing_points(row)]
            end = gables.setdefault(side, {"out": 0.0, "foot": 99.0, "slopes": set()})
            end["out"] = max(end["out"], *(u for u, _ in held))
            end["foot"] = min(end["foot"], *(p[1] for p in standing_points(row)))
            end["slopes"].add(words[2])
        elif row["part"] == "verge_board":
            model["verges"][side, words[2]] = row["size"][1]
        elif words[0] == "eave":
            held = [(*out_and_along(side, p), p[1]) for p in standing_points(row)]
            low, high = spread(v for _, v, _ in held)
            run = model["eaves"].setdefault(side, {"v": [low, high], "outline": [(u, y) for u, _, y in held[:len(held) // 2]]})
            run["v"] = [min(run["v"][0], low), max(run["v"][1], high)]
        elif row["part"] in ("gable_deck", "gable_post", "gable_tie", "gable_rail"):
            gables[side].setdefault("gallery", []).append(row)
        elif words[0] == "ridge":
            axis = 2 - slope_axis(side)
            half = row["size"][0] / 2
            ridge.append((axis, row["origin"][axis] - half, row["origin"][axis] + half, row["origin"][1] + row["size"][1] / 2))
        elif row["part"] == "gable_light":
            out, along = out_and_along(side, row["origin"])
            model["lights"].append({"side": side, "along": along, "out": out + row["size"][2] / 2, "wide": row["size"][0],
                                    "foot": row["origin"][1] - row["size"][1] / 2, "head": row["origin"][1] + row["size"][1] / 2})
        elif words[0] in ("spire", "finial"):
            model["spires"].append(row["origin"])
    if ridge:
        top = max(max(strip["y"]) for strips in slopes.values() for strip in strips)
        model["ridge"] = {"axis": ridge[0][0], "v": (min(r[1] for r in ridge), max(r[2] for r in ridge)), "y": top, "crest": ridge[0][3]}
    for strips in slopes.values():
        strips.sort(key=lambda strip: strip["u"])
    return model


def thinned(strips: list[dict], steps: int) -> list[dict]:
    if len(strips) <= steps or any(strip["v"] != strips[0]["v"] for strip in strips):
        return strips
    ends = sorted({round(len(strips) * i / steps) for i in range(steps + 1)})
    return [{"u": (strips[a]["u"][0], strips[b - 1]["u"][1]), "y": (strips[a]["y"][0], strips[b - 1]["y"][1]), "v": strips[a]["v"]}
            for a, b in pairwise(ends)]


def shut_ways(rooms: set[str], edges: dict) -> set[tuple[str, str]]:
    return {(edge["a"], edge["b"]) for edge in edges["edges"]
            if edge.get("a") in rooms and edge.get("b") in rooms and edge.get("discovery", {}).get("secret")}


def doors_of(rooms: set[str], edges: dict, houses: dict) -> dict[str, list[dict]]:
    rows = edges["sides"]["rows"]
    doors: dict[str, list[dict]] = {}
    for edge in edges["edges"]:
        if edge["kind"] == "closed" or not rooms & {edge.get("a"), edge.get("b")}:
            continue
        for seen in rows.get(edge["key"], {}).get("faces", {}).values():
            if seen["room"] not in rooms or seen["dir"] not in SIDES or edge.get("discovery", {}).get("secret"):
                continue
            east, north = seen["window"]["at"]
            doors.setdefault(seen["room"], []).append({"side": seen["dir"], "to": seen["far"], "at": (east if seen["dir"] in ("north", "south") else -north) / 8.0})
    for room in sorted(rooms):
        side = houses.get(room, {}).get("painted")
        if side:
            doors.setdefault(room, []).append({"side": side, "to": "", "at": 0.0})
    return doors


def footing(row: list, cell: float) -> tuple[float, float, float, float]:
    return row[0] * cell, -(row[1] + row[3]) * cell, (row[0] + row[2]) * cell, -row[1] * cell


def read_halls(rows: dict, edges: dict, kit: dict, cell: float, within) -> list[dict]:
    roofed = {room: row for room, row in rows.items() if row[8] == "roofed" and row[4] == 0 and row[5] >= 0.0 and within(row)}
    doors = doors_of(set(roofed), edges, kit["houses"])
    secret = shut_ways(set(roofed), edges)

    def under(low: list, high: list) -> bool:
        return low[:4] == high[:4] and low[5] < high[5]

    halls = []
    for room, row in roofed.items():
        if any(under(row, other) for other in roofed.values()):
            continue
        plan = kit["roofs"].get(room, {})
        shared = plan.get("joined", {})
        mates = set(shared.get("beside", {}).values())
        if mates and not any((room, mate) in secret or (mate, room) in secret for mate in mates):
            plan = {**plan, "block": room, **shared}
        storeys = sorted([(other[5], name) for name, other in roofed.items() if under(other, row)]) + [(row[5], room)]
        halls.append({
            "id": room,
            "block": plan.get("block", room),
            "rect": footing(row, cell),
            "scale": float(row[6]),
            "floor": float(row[5]),
            "storeys": [{"room": name, "floor": float(floor), "doors": doors.get(name, [])} for floor, name in storeys],
            "beside": plan.get("beside", {}),
            "wall_head": plan.get("wall_head", {}),
            "glazing": [p for p in plan.get("placements", []) if p["part"] in ("glass_pane", "glass_frame")],
            "roof": roof_model([p for p in plan.get("placements", []) if p["part"] not in ("glass_pane", "glass_frame")]),
        })
    return halls


def wall_top(hall: dict) -> float:
    return hall["floor"] + WALL_TOP * hall["scale"]


def meets(one: tuple, other: tuple, side: str) -> tuple[float, float] | None:
    line = {"west": (0, 2), "east": (2, 0), "north": (1, 3), "south": (3, 1)}[side]
    if abs(one[line[0]] - other[line[1]]) > 0.05:
        return None
    a, b = (0, 2) if side in ("north", "south") else (1, 3)
    low, high = max(one[a], other[a]), min(one[b], other[b])
    return (low, high) if high - low > 0.05 else None


def group_of(halls: list[dict]) -> list[list[dict]]:
    left = list(halls)
    groups = []
    while left:
        group = [left.pop(0)]
        for held in group:
            for other in [h for h in left if any(meets(held["rect"], h["rect"], side) for side in SIDES)]:
                left.remove(other)
                group.append(other)
        groups.append(group)
    return groups


class HallPlace:
    def __init__(self, hall: dict, halls: list[dict], town: dict) -> None:
        self.hall, self.halls = hall, halls
        self.scale = town["scale"] * hall["scale"]
        self.tall = town["scale"] * WALL_STEEP
        x0, z0, x1, z1 = hall["rect"]
        self.middle = ((x0 + x1) / 2 - town["cx"]) * town["scale"], ((z0 + z1) / 2 - town["cz"]) * town["scale"]
        self.half = {"east": (x1 - x0) / 2 / hall["scale"], "south": (z1 - z0) / 2 / hall["scale"]}
        self.half["west"], self.half["north"] = self.half["east"], self.half["south"]
        self.ground, self.foot = hall["ground"], hall["foot"]
        self.large = town["scale"] > LARGE
        self.wall = max(LEAST_WALL * hall["scale"], WALL_TOP * hall["scale"] * self.tall)
        tone = share_of(hall["block"])
        self.shade = 0.95 + 0.08 * tone
        self.wall_colour = np.clip(hall["wall_colour"] * self.shade, 0.0, 1.0)
        self.slate = np.clip(SLATES[int(tone * len(SLATES)) % len(SLATES)] * self.shade, 0.0, 1.0)

    def wide(self, side: str) -> float:
        return self.half["east" if side in ("north", "south") else "south"]

    def level(self, floor: float) -> float:
        return self.ground + floor * self.tall

    def height(self, y: float, floor: float | None = None) -> float:
        base = self.level(self.hall["floor"] if floor is None else floor)
        if y <= WALL_TOP:
            return base + y / WALL_TOP * self.wall
        return base + self.wall + (y - WALL_TOP) * self.scale * ROOF_STEEP

    def at(self, x: float, y: float, z: float, floor: float | None = None) -> np.ndarray:
        return np.array([self.middle[0] + x * self.scale, self.height(y, floor), self.middle[1] + z * self.scale])

    def on(self, side: str, out: float, along: float, y: float, floor: float | None = None) -> np.ndarray:
        ox, oz = SIDES[side]
        return self.at(*((along, y, oz * out) if side in ("north", "south") else (ox * out, y, along)), floor)

    def bays(self, side: str, storey: int) -> list[tuple[float, float]]:
        hall = self.hall
        if hall["beside"].get(side):
            return []
        wide = self.wide(side)
        count = max(1, round(2 * wide / BAY))
        size = 2 * wide / count
        top = hall["storeys"][storey]["floor"] + WALL_TOP * hall["scale"]
        shut = [(span, wall_top(other)) for other in self.halls if other is not hall and (span := meets(hall["rect"], other["rect"], side))]
        a = 0 if side in ("north", "south") else 1
        centre = (hall["rect"][a] + hall["rect"][a + 2]) / 2
        out = []
        for i in range(count):
            low = -wide + i * size
            at = centre + (low + size / 2) * hall["scale"]
            if not any(span[0] < at < span[1] and high > top - 0.1 for span, high in shut):
                out.append((low, low + size))
        return out


def merged(bays: list[tuple[float, float]]) -> list[tuple[float, float]]:
    runs: list[list[float]] = []
    for low, high in bays:
        if runs and abs(runs[-1][1] - low) < 1e-6:
            runs[-1][1] = high
        else:
            runs.append([low, high])
    return [(low, high) for low, high in runs]


def outward(side: str) -> np.ndarray:
    return np.array([SIDES[side][0], 0.0, SIDES[side][1]])


UP = np.array([0.0, 1.0, 0.0])
DOWN = -UP


def add_ledge(builder, place: HallPlace, side: str, span: tuple, low: float, high: float, proud: float, colour, floor: float, below: bool) -> None:
    out = place.half[side]
    a, b = span
    outer = [place.on(side, out + proud, a, low, floor), place.on(side, out + proud, b, low, floor),
             place.on(side, out + proud, b, high, floor), place.on(side, out + proud, a, high, floor)]
    face(builder, outer, outward(side), colour)
    for y, tilt, lip in ((low, DOWN, outer[1::-1]), (high, UP, outer[2:])):
        if below or tilt is UP:
            face(builder, [place.on(side, out, a, y, floor), place.on(side, out, b, y, floor), *lip], tilt, colour)


def pointed(place: HallPlace, side: str, out: float, along: float, half: float, low: float, spring: float, high: float, floor: float | None) -> list:
    return [place.on(side, out, along - half, low, floor), place.on(side, out, along + half, low, floor),
            place.on(side, out, along + half, spring, floor), place.on(side, out, along, high, floor), place.on(side, out, along - half, spring, floor)]


def add_window(builder, place: HallPlace, side: str, along: float, floor: float, lod: int) -> None:
    out, half, low, high = place.half[side], WINDOW["half"], WINDOW["sill"], WINDOW["top"]
    if lod:
        face(builder, [place.on(side, out + 0.2, along + a, y, floor) for a, y in ((-half, low), (half, low), (half, high), (-half, high))], outward(side), PANE * place.shade)
        return
    edge = 0.24
    face(builder, [place.on(side, out + 0.18, along + a, y, floor) for a, y in
                   ((-half - edge, low - edge), (half + edge, low - edge), (half + edge, high + edge), (-half - edge, high + edge))],
         outward(side), TRIM * place.shade)
    for lean in (-1, 1):
        face(builder, pointed(place, side, out + 0.32, along + lean * (half / 2 + 0.05), half / 2 - 0.05, low, high - 0.45, high, floor), outward(side), PANE * place.shade)
    if place.large:
        middle = (low + high) / 2
        face(builder, [place.on(side, out + 0.36, along + a, y, floor) for a, y in ((-half, middle - 0.05), (half, middle - 0.05), (half, middle + 0.05), (-half, middle + 0.05))], outward(side), TRIM * place.shade)
        add_ledge(builder, place, side, (along - half - 0.36, along + half + 0.36), low - 0.42, low - 0.22, 0.42, TRIM * place.shade * 1.03, floor, True)
        for lean in (-1, 1):
            tip = along + lean * (half + 0.36)
            ends = [place.on(side, u, tip, y, floor) for u, y in ((out, low - 0.42), (out + 0.42, low - 0.42), (out + 0.42, low - 0.22), (out, low - 0.22))]
            face(builder, ends, ends[0] - place.on(side, out, along, low - 0.42, floor), TRIM * place.shade)


def add_door(builder, place: HallPlace, side: str, along: float, floor: float, lod: int) -> None:
    out, half, high = place.half[side], 0.85, 3.6
    facing = outward(side)
    if lod:
        face(builder, pointed(place, side, out + 0.2, along, half, 0.0, 2.5, high, floor), facing, LEAF * place.shade)
        return
    trim = 0.42
    face(builder, [place.on(side, out + 0.3, along + a, y, floor) for a, y in
                   ((-half - trim, 0.0), (half + trim, 0.0), (half + trim, 2.5), (0.7 * half + trim * 0.7, 3.4), (0.0, high + 0.5), (-0.7 * half - trim * 0.7, 3.4), (-half - trim, 2.5))],
         facing, TRIM * place.shade)
    for lean, tone in ((-1, 0.97), (1, 1.05)):
        face(builder, [place.on(side, out + 0.44, along + lean * a, y, floor) for a, y in ((0.03, 0.0), (half, 0.0), (half, 2.4), (0.62 * half, 3.12), (0.03, high))],
             facing, LEAF * place.shade * tone)
    low = place.foot
    reach = [(half + 0.75, 1.5, 0.16), (half + 0.45, 0.85, 0.34)]
    for wide, deep, y in reach:
        top = [place.on(side, out + d, along + a, y, floor) for a, d in ((-wide, 0.0), (wide, 0.0), (wide, deep), (-wide, deep))]
        foot = [np.array([p[0], low, p[2]]) for p in top]
        face(builder, top, UP, STEP_STONE * place.shade)
        face(builder, [foot[3], foot[2], top[2], top[3]], facing, STEP_STONE * place.shade * 0.93)
        for i, j in ((0, 3), (1, 2)):
            face(builder, [foot[i], foot[j], top[j], top[i]], top[i] - top[1 - i], STEP_STONE * place.shade * 0.9)


def add_pier(builder, place: HallPlace, one: str, other: str, floor: float, low: float, top: float) -> None:
    a, b = place.half[one], place.half[other]
    sign_one, sign_other = sum(SIDES[one]), sum(SIDES[other])
    proud = 0.24
    for side, out, edge, sign in ((one, a, b, sign_other), (other, b, a, sign_one)):
        ends = sign * (edge - PIER), sign * (edge + proud)
        rows = [(place.on(side, out + proud, v, 0.0, floor), place.on(side, out + proud, v, top, floor)) for v in ends]
        back = place.on(side, out, ends[0], 0.0, floor), place.on(side, out, ends[0], top, floor)
        quads = [(rows[0][0], rows[1][0], rows[1][1], rows[0][1], outward(side)), (back[0], rows[0][0], rows[0][1], back[1], rows[0][0] - rows[1][0])]
        for *corners, facing in quads:
            points = [np.array([p[0], low, p[2]]) if i < 2 else p for i, p in enumerate(corners)]
            face(builder, points, facing, place.wall_colour * 1.04)


def add_pilaster(builder, place: HallPlace, side: str, along: float, floor: float) -> None:
    out, half = place.half[side], PILASTER["half"]
    front = [place.on(side, out + PILASTER["proud"], along + a, y, floor) for a, y in ((-half, PLINTH), (half, PLINTH), (half, CORNICE), (-half, CORNICE))]
    back = [place.on(side, out, along + a, y, floor) for a, y in ((-half, PLINTH), (half, PLINTH), (half, CORNICE), (-half, CORNICE))]
    face(builder, front, outward(side), place.wall_colour * 1.05)
    for i, j in ((0, 3), (1, 2)):
        face(builder, [back[i], front[i], front[j], back[j]], front[i] - front[1 - i], place.wall_colour * 0.97)


def add_walls(builder, place: HallPlace, lod: int) -> None:
    storeys = place.hall["storeys"]
    open_bays = [{side: place.bays(side, index) for side in SIDES} for index in range(len(storeys))]
    for index, storey in enumerate(storeys):
        floor, last = storey["floor"], index == len(storeys) - 1
        low = place.foot if index == 0 else place.level(floor)
        high = place.height(WALL_TOP, floor) if last else place.level(storeys[index + 1]["floor"])
        whole = {}
        for side in SIDES:
            bays = open_bays[index][side]
            if not last:
                for a, b in merged([bay for bay in open_bays[index + 1][side] if bay not in bays]):
                    corners = [place.on(side, place.half[side], v, WALL_TOP, floor) for v in (a, b, b, a)]
                    corners[2][1] = corners[3][1] = high
                    face(builder, corners, outward(side), place.wall_colour)
            wide = place.wide(side)
            doors = [door["at"] * wide for door in storey["doors"] if door["side"] == side]
            doors = [at for at in doors if any(a <= at <= b for a, b in bays)]
            runs = merged(bays)
            whole[side] = bool(runs) and runs[0][0] <= -wide + 1e-6 and runs[-1][1] >= wide - 1e-6
            for a, b in runs:
                corners = [place.on(side, place.half[side], v, 0.0, floor) for v in (a, b, b, a)]
                for i, y in enumerate((low, low, high, high)):
                    corners[i][1] = y
                face(builder, corners, outward(side), place.wall_colour)
                if lod == 0:
                    if index == 0:
                        for piece in clear_of(doors, a, b):
                            add_ledge(builder, place, side, piece, 0.0, PLINTH + 0.16, 0.22, place.wall_colour * 0.90, floor, False)
                    if not last or side not in place.hall["roof"]["eaves"]:
                        add_ledge(builder, place, side, (a, b), CORNICE, WALL_TOP, 0.28, place.wall_colour * 1.05, floor, True)
            for a, b in bays:
                at = (a + b) / 2
                if b - a > 2 * WINDOW["half"] + 0.6 and all(abs(at - door) >= GATE_WIDTH / 2 + WINDOW["half"] for door in doors):
                    add_window(builder, place, side, at, floor, lod)
            if lod == 0 and place.large:
                for (_, seam), (start, _) in pairwise(bays):
                    if abs(seam - start) < 1e-6 and all(abs(seam - door) >= 1.6 for door in doors):
                        add_pilaster(builder, place, side, seam, floor)
            for at in doors:
                add_door(builder, place, side, at, floor, lod)
        if lod == 0:
            for one in ("north", "south"):
                for other in ("east", "west"):
                    if whole[one] and whole[other]:
                        add_pier(builder, place, one, other, floor, low, WALL_TOP)


def clear_of(doors: list[float], low: float, high: float) -> list[tuple[float, float]]:
    spans, start = [], low
    for at in sorted(doors):
        if at - 1.27 > start:
            spans.append((start, at - 1.27))
        start = at + 1.27
    if high - start > 0.05:
        spans.append((start, high))
    return spans


def roof_tone(place: HallPlace, fall: float) -> np.ndarray:
    return np.clip(place.slate * (1.06 - 0.15 * fall), 0.0, 1.0)


def add_slope(builder, place: HallPlace, side: str, lod: int) -> None:
    roof = place.hall["roof"]
    strips = thinned(roof["slopes"][side], ROOF_STEPS[lod])
    ends = strips[0]["u"][0], strips[-1]["u"][1]
    ox, oz = SIDES[side]
    tilts = []
    for strip in strips:
        run = (strip["u"][1] - strip["u"][0]) * place.scale
        drop = place.height(strip["y"][0]) - place.height(strip["y"][1])
        size = math.hypot(run, drop)
        tilts.append(np.array([ox * drop / size, run / size, oz * drop / size]))
    joints = [tilts[0], *[(a + b) / np.linalg.norm(a + b) for a, b in pairwise(tilts)], tilts[-1]]
    verged = [end for end in roof["gables"] if (end, side) in roof["verges"]]
    for i, strip in enumerate(strips):
        (u0, u1), (y0, y1), (v0, v1) = strip["u"], strip["y"], strip["v"]
        tones = [roof_tone(place, (u - ends[0]) / (ends[1] - ends[0])) for u in (u0, u1)]
        top = [place.on(side, u0, v0, y0), place.on(side, u0, v1, y0), place.on(side, u1, v1, y1), place.on(side, u1, v0, y1)]
        face(builder, top, tilts[i], None, [joints[i], joints[i], joints[i + 1], joints[i + 1]], [tones[0], tones[0], tones[1], tones[1]])
        if lod == 0:
            under = [place.on(side, u, v, y - 0.12) for u, v, y in ((u0, v0, y0), (u0, v1, y0), (u1, v1, y1), (u1, v0, y1))]
            face(builder, under, -tilts[i], TRIM * 0.80 * place.shade)
        for end in roof["gables"]:
            sign = sum(SIDES[end])
            tip = v1 if sign > 0 else v0
            if end in verged:
                deep = roof["verges"][end, side] * 1.25
                outer = [place.on(side, u, tip, y) for u, y in ((u0, y0), (u1, y1), (u1, y1 - deep), (u0, y0 - deep))]
                face(builder, outer, outward(end), TRIM * place.shade)
                if lod == 0:
                    back = [place.on(side, u, tip - sign * 0.3, y - deep) for u, y in ((u0, y0), (u1, y1))]
                    face(builder, [outer[3], outer[2], back[1], back[0]], -tilts[i], TRIM * 0.85 * place.shade)
            elif lod == 0 and not place.hall["beside"].get(end):
                face(builder, [place.on(side, u, tip, y) for u, y in ((u0, y0), (u1, y1), (u1, y1 - 0.12), (u0, y0 - 0.12))], outward(end), place.slate)


def add_eave(builder, place: HallPlace, side: str, lod: int) -> None:
    eave = place.hall["roof"]["eaves"].get(side)
    if eave is None:
        return
    v0, v1 = eave["v"]
    outline = eave["outline"]
    ox, oz = SIDES[side]
    middle = [sum(p[i] for p in outline) / len(outline) for i in (0, 1)]
    back = min(u for u, _ in outline)
    top = max(y for _, y in outline)
    for (u0, y0), (u1, y1) in zip(outline, [*outline[1:], outline[0]], strict=True):
        if abs(u0 - back) < 1e-3 and abs(u1 - back) < 1e-3:
            continue
        if abs(y0 - top) < 1e-3 and abs(y1 - top) < 1e-3:
            if lod == 0:
                far = max(u0, u1)
                face(builder, [place.on(side, u, v, top + 0.1) for u, v in ((far - 1.1, v0), (far - 1.1, v1), (far, v1), (far, v0))], UP, TRIM * place.shade)
            continue
        lip = abs(u0 - u1) < 1e-3
        if lod and not lip:
            continue
        away = (u0 + u1) / 2 - middle[0], (y0 + y1) / 2 - middle[1]
        lift = 0.1 if lip else 0.0
        face(builder, [place.on(side, u0, v0, y0 + (lift if y0 > y1 else -lift)), place.on(side, u0, v1, y0 + (lift if y0 > y1 else -lift)),
                       place.on(side, u1, v1, y1 + (lift if y1 > y0 else -lift)), place.on(side, u1, v0, y1 + (lift if y1 > y0 else -lift))],
             np.array([ox * away[0], away[1], oz * away[0]]), TRIM * place.shade * (1.0 if lip else 0.82))
    if lod == 0:
        for v, sign in ((v0, -1.0), (v1, 1.0)):
            facing = np.zeros(3)
            facing[slope_axis(side)] = sign
            face(builder, [place.on(side, u, v, y) for u, y in outline], facing, TRIM * place.shade * 0.92)


def add_gable(builder, place: HallPlace, end: str, lod: int) -> None:
    roof = place.hall["roof"]
    gable = roof["gables"][end]
    if place.hall["beside"].get(end):
        return
    chain = []
    for side in sorted(gable["slopes"]):
        sign = sum(SIDES[side])
        strips = thinned(roof["slopes"][side], ROOF_STEPS[lod])
        chain += [(sign * strip["u"][k], strip["y"][k] - 0.06) for strip in strips for k in (0, 1)]
    chain = sorted({(round(a, 4), round(y, 4)) for a, y in chain})
    chain = [p for i, p in enumerate(chain) if i == 0 or p[0] - chain[i - 1][0] > 1e-3]
    out, foot = gable["out"], WALL_TOP - 0.05
    wide = place.wide(end)
    outline = [(-wide, foot), *chain, (wide, foot)]
    base = place.on(end, out, 0.0, foot)
    for one, other in pairwise(outline):
        face(builder, [base, place.on(end, out, *one), place.on(end, out, *other)], outward(end), place.wall_colour)
    for row in gable.get("gallery", []):
        u, v = out_and_along(end, row["origin"])
        w, h, d = (length / 2 for length in row["size"])
        low, high = row["origin"][1] - h, row["origin"][1] + h
        if row["part"] == "gable_deck":
            face(builder, [place.on(end, depth, a, high) for depth, a in ((out, -w), (out, w), (u + d, w), (u + d, -w))], UP, place.wall_colour)
        elif lod:
            continue
        face(builder, [place.on(end, u + d, a, y) for a, y in ((v - w, low), (v + w, low), (v + w, high), (v - w, high))], outward(end), TRIM * place.shade)
    for light in roof["lights"]:
        if light["side"] != end or (lod and light["head"] - light["foot"] < 3.0):
            continue
        half = light["wide"] / 2
        if lod == 0:
            face(builder, pointed(place, end, out + 0.18, light["along"], half, light["foot"], light["head"] - 0.8, light["head"], None), outward(end), TRIM * place.shade)
            half -= 0.26
        lift = 0.0 if lod else 0.25
        face(builder, pointed(place, end, out + 0.32, light["along"], half, light["foot"] + lift, light["head"] - 0.8 - lift, light["head"] - 2 * lift, None), outward(end), PANE * place.shade)


def add_head(builder, place: HallPlace, side: str) -> None:
    head = place.hall["roof"]["heads"].get(side)
    if head is not None:
        (low, high), foot = head["v"], WALL_TOP - 0.05
        face(builder, [place.on(side, head["out"], v, y) for v, y in ((low, foot), (high, foot), (high, head["top"]), (low, head["top"]))], outward(side), place.wall_colour)


def add_ridge(builder, place: HallPlace, lod: int) -> None:
    roof = place.hall["roof"]
    ridge = roof["ridge"]
    axis = ridge["axis"]
    ends = ("west", "east") if axis == 0 else ("north", "south")
    tops = [ridge["crest"], ridge["y"] - 0.22]

    def spot(v: float, u: float, y: float) -> np.ndarray:
        return place.at(*((v, y, u) if axis == 0 else (u, y, v)))

    v0, v1 = ridge["v"]
    for lean in (-1.0, 1.0):
        facing = np.array([0.0, 1.0, lean]) if axis == 0 else np.array([lean, 1.0, 0.0])
        face(builder, [spot(v0, 0.0, tops[0]), spot(v1, 0.0, tops[0]), spot(v1, lean * 0.3, tops[1]), spot(v0, lean * 0.3, tops[1])], facing, TRIM * place.shade)
    if lod == 0:
        for v, end in ((v0, ends[0]), (v1, ends[1])):
            if not place.hall["beside"].get(end):
                face(builder, [spot(v, 0.0, tops[0]), spot(v, 0.3, tops[1]), spot(v, -0.3, tops[1])], outward(end), TRIM * place.shade)
    for x, _, z in roof["spires"]:
        rings = ((ridge["y"] - 0.1, 0.30), (ridge["y"] + 0.75, 0.46), (ridge["y"] + 2.5, 0.0)) if lod == 0 else ((ridge["y"] - 0.1, 0.42), (ridge["y"] + 2.5, 0.0))
        sides = 5 if lod == 0 else 3
        for (y0, r0), (y1, r1) in pairwise(rings):
            for i in range(sides):
                a, b = math.tau * i / sides, math.tau * (i + 1) / sides
                corners = [place.at(x + math.cos(t) * r, y, z + math.sin(t) * r) for t, r, y in ((a, r0, y0), (b, r0, y0), (b, r1, y1), (a, r1, y1))]
                if r1 == 0.0:
                    corners.pop()
                face(builder, corners, np.array([math.cos((a + b) / 2), 0.2, math.sin((a + b) / 2)]), TRIM * 1.06)


def add_terrace(builder, place: HallPlace, lod: int) -> None:
    hx, hz = place.half["east"], place.half["south"]
    face(builder, [place.at(x, WALL_TOP, z) for x, z in ((-hx, -hz), (hx, -hz), (hx, hz), (-hx, hz))], UP, TERRACE * place.shade)
    for side in SIDES:
        wide, along = place.half[side], place.wide(side)
        if not place.bays(side, len(place.hall["storeys"]) - 1):
            continue
        low = 0.62 if lod == 0 else 0.0
        rail = [[place.on(side, out, a, WALL_TOP + y) for a in (-along, along)] for out, y in ((wide, low), (wide, 1.0), (wide - 0.4, 1.0), (wide - 0.4, low))]
        for one, other, facing in ((0, 1, outward(side)), (1, 2, UP), (2, 3, -outward(side))):
            face(builder, [rail[one][0], rail[one][1], rail[other][1], rail[other][0]], facing, TRIM * place.shade)
        if lod == 0:
            face(builder, [rail[0][0], rail[0][1], rail[3][1], rail[3][0]], DOWN, TRIM * place.shade * 0.85)
            count = max(2, round(along))
            for i in range(count + 1):
                at = -along + 0.2 + (2 * along - 0.4) * i / count
                for facing, corners in (
                    (outward(side), ((wide - 0.06, at - 0.14), (wide - 0.06, at + 0.14))),
                    (-outward(side), ((wide - 0.34, at - 0.14), (wide - 0.34, at + 0.14))),
                ):
                    face(builder, [place.on(side, u, a, WALL_TOP + y) for (u, a), y in ((corners[0], 0.0), (corners[1], 0.0), (corners[1], low), (corners[0], low))], facing, TRIM * place.shade * 0.95)


def add_hall(builder, place: HallPlace, lod: int) -> None:
    add_walls(builder, place, lod)
    roof = place.hall["roof"]
    if place.hall["glazing"]:
        return
    if not roof["slopes"]:
        add_terrace(builder, place, lod)
        return
    for side in roof["slopes"]:
        add_slope(builder, place, side, lod)
        add_eave(builder, place, side, lod)
        add_head(builder, place, side)
    for end in roof["gables"]:
        add_gable(builder, place, end, lod)
    add_ridge(builder, place, lod)


def roof_top(hall: dict) -> float:
    return hall["roof"]["ridge"]["y"] if hall["roof"]["ridge"] else WALL_TOP


def far_houses(places: list[HallPlace], most: int, more: list[dict] | None = None) -> list[dict]:
    rows: dict[tuple, dict] = {}
    for place in places:
        if place.hall["glazing"]:
            continue
        key = place.hall["block"], place.hall["floor"], round(place.hall["scale"], 3)
        x, z = place.middle
        hx, hz = place.half["east"] * place.scale, place.half["south"] * place.scale
        reach = 0.7 * place.scale
        ridge = place.hall["roof"]["ridge"]
        own = {"rect": [x - hx - reach, z - hz - reach, x + hx + reach, z + hz + reach], "eave": place.height(WALL_TOP), "top": place.height(roof_top(place.hall)),
               "axis": ridge["axis"] if ridge else 0, "foot": place.foot, "wall": place.wall_colour, "slate": place.slate if ridge else TERRACE, "area": hx * hz}
        rows[key] = joined_house(rows[key], own) if key in rows else own
    houses = [*rows.values(), *(more or ())]

    def cost(one: dict, other: dict) -> float:
        a, b = one["rect"], other["rect"]
        whole = (max(a[2], b[2]) - min(a[0], b[0])) * (max(a[3], b[3]) - min(a[1], b[1]))
        return whole - sum((r[2] - r[0]) * (r[3] - r[1]) for r in (a, b)) + 0.4 * abs(one["top"] - other["top"])

    while len(houses) > most:
        i, j = min(((i, j) for i in range(len(houses)) for j in range(i + 1, len(houses))), key=lambda pair: (cost(houses[pair[0]], houses[pair[1]]), pair))
        other = houses.pop(j)
        houses[i] = joined_house(houses[i], other)
    return houses


def joined_house(one: dict, other: dict) -> dict:
    a, b = one["rect"], other["rect"]
    share = one["area"] / (one["area"] + other["area"])
    rect = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
    mixed = {key: one[key] * share + other[key] * (1.0 - share) for key in ("eave", "top", "wall", "slate")}
    return {**mixed, "rect": rect, "axis": 0 if rect[2] - rect[0] >= rect[3] - rect[1] else 2, "foot": min(one["foot"], other["foot"]), "area": one["area"] + other["area"]}


def add_far_house(builder, house: dict) -> None:
    x0, z0, x1, z1 = house["rect"]
    low, eave, top = house["foot"], house["eave"], house["top"]
    along_x = house["axis"] == 0
    a0, a1, c0, c1 = (x0, x1, z0, z1) if along_x else (z0, z1, x0, x1)
    middle = (c0 + c1) / 2

    def spot(a: float, c: float, y: float) -> np.ndarray:
        return np.array([a, y, c]) if along_x else np.array([c, y, a])

    for c, sign in ((c0, -1.0), (c1, 1.0)):
        facing = spot(0.0, sign, 0.0)
        face(builder, [spot(a0, c, low), spot(a1, c, low), spot(a1, c, eave), spot(a0, c, eave)], facing, house["wall"] * 0.93)
        face(builder, [spot(a0, c, eave), spot(a1, c, eave), spot(a1, middle, top), spot(a0, middle, top)], spot(0.0, sign, 1.0), house["slate"])
    for a, sign in ((a0, -1.0), (a1, 1.0)):
        face(builder, [spot(a, c0, low), spot(a, c1, low), spot(a, c1, eave), spot(a, middle, top), spot(a, c0, eave)], spot(sign, 0.0, 0.0), house["wall"] * 0.95)
