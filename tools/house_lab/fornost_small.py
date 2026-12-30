from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import math
import random
import struct
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import ring_course
from bake.shared.grid import CELL_UNITS
from tools.house_lab import small_approach, small_ground, small_streets
from tools.house_lab.havens_small import MeshBuilder, srgb_hex
from tools.house_lab.small_form import small_form

ROOT = Path(__file__).resolve().parents[2]
KIT = ROOT / "data/house_kit"
SPACE = "space:fornost-erain"
ASSETS = ROOT / "assets/house_parts/small_towns"
CROWN_FILE = KIT / "fornost_crowns.json"
ICON_PLAN = KIT / "fornost_small.json"
MATERIAL_FILE = KIT / "materials.json"
PIECES = ROOT / "data/props/imported_pieces.json"
LEAF_PIECE = "opening_door_leaf_studded_gate"
SCALE = 0.82
VERTICAL = 0.105
SOUTH = 7.05
GATE_X = -2.05
BED = 7.5
GROUND_LIFT = 0.025
WALL_HEIGHT = 1.02
WALL_THICK = 0.19
MINI_PALISADE_HEIGHT = 0.49
LEAF_SCALE = 0.27
LEAF_RECORD = json.loads(PIECES.read_text(encoding="utf-8"))["pieces"][LEAF_PIECE]
LEAF_WIDTH = LEAF_RECORD["width"] * LEAF_SCALE
LEAF_DEPTH = LEAF_RECORD["depth"] * LEAF_SCALE
LEAF_HEIGHT = LEAF_RECORD["height"] * LEAF_SCALE
GATE_CLEARANCE = 0.02
GATE_HALF = LEAF_WIDTH + LEAF_DEPTH / 2 + GATE_CLEARANCE
GATE_WIDTH = 2 * GATE_HALF
GATE_SWEEP = (GATE_X - GATE_HALF, SOUTH - math.hypot(LEAF_WIDTH, LEAF_DEPTH / 2) - GATE_CLEARANCE,
              GATE_X + GATE_HALF, SOUTH + LEAF_DEPTH / 2 + GATE_CLEARANCE)
GATE_LINTEL = 0.9
STONE = srgb_hex("aea99d")
CAP = srgb_hex("ccc6b7")
WOOD = srgb_hex("77634b")
EARTH = srgb_hex("81745f")
GRASS = srgb_hex("758052")
PAVING = srgb_hex("aaa397")
WATER = srgb_hex("576e70")
DARK = srgb_hex("393a36")
LIMITS = (19500, 4900, 300)
SLATE = srgb_hex("5d6163")
STRAW = srgb_hex("97865a")
MUD = srgb_hex("6b6350")
LEAF = srgb_hex("56683a")
BLOSSOM = (srgb_hex("c9a24c"), srgb_hex("b7707a"), srgb_hex("d8d2c0"))
CLOTH = (srgb_hex("9e4a3a"), srgb_hex("c2a45a"), srgb_hex("5d7480"), srgb_hex("b9ad93"))
LUSH = 0.9
GROUND_STEP = (0.22, 0.56)
STREET_HALF = 0.17
YARD_TRIES = 260
FACE_LEAST = 0.02
LEVEL_BACK = 0.02
CELL_AT = (218, -28)
GEM = "gem.fornost-town"
APPROACH = ((2.98, 16.6, 2.16), (2.79, 15.05, 1.93), (2.6, 13.5, 1.7), (0.27, 11.55, 1.25), (GATE_X, 9.6, 0.8),
            (GATE_X, 8.72, 0.67), (GATE_X, 7.85, 0.54))
POND = "3852"
TOWERS = ("116183", "116184")
SQUARES = ("3894", "3919", "3885", "108514", "3881", "3920", "119803", "3890", "116913", "3857", "3856", "3854")
STREETS = ("108501", "108502", "108503", "104228", "104201", "104206", "104207", "102572", "102573", "102568", "102569", "102574", "3897", "3896", "3895",
           "3902", "3918", "3904", "3907", "3909", "3910", "3911", "3913", "3923", "3921", "3879", "3912", "3922", "3878", "3862", "3874", "3875", "3876", "3877",
           "102579", "3855")
POOR = frozenset(("108501", "108502", "108503", "104228", "104201", "104206", "104207", "3904", "3907", "3909", "102568", "3902"))
GARDENS = ("102570", "113504", "3893", "102587", "3851", "3861", "3853", "119733", POND)
WILD = frozenset(("113504", "102587", "3851", "3861", "3853", POND))
RUINS = ("102571", "3853", "113504")
STALLS = ("3885", "3920", "119803", "3881")


def drawn(points: np.ndarray) -> np.ndarray:
    return points * (-1.0, 1.0, -1.0)


def load(path: Path) -> dict:
    if path.suffix == ".gz":
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    return json.loads(path.read_text(encoding="utf-8"))


def fingerprint(parts: list) -> str:
    return hashlib.sha256(json.dumps(parts, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def source_fingerprint(designs: list[str]) -> str:
    paths = [CROWN_FILE, MATERIAL_FILE, Path(__file__), *(ROOT / "tools/house_lab" / name for name in ("small_form.py", "small_ground.py", "small_streets.py", "small_greenery.py", "small_ways.py", "small_approach.py"))]
    paths.extend(KIT / "plots" / (design + ".json") for design in sorted(designs))
    return fingerprint([load(ICON_PLAN), LEAF_RECORD, [(str(path.relative_to(ROOT)), hashlib.sha256(path.read_bytes()).hexdigest()) for path in paths]])


def centre(row: list) -> tuple[float, float]:
    return row[0] + row[2] / 2, row[1] + row[3] / 2


def room_side(row: list, side: str) -> tuple[float, float]:
    x, y = centre(row)
    dx, dy = ring_course.SIDES[side]
    return x + dx * row[2] / 2, y + dy * row[3] / 2


def with_planned_designs(rows: list[dict], planned: list[dict], rooms: dict) -> list[dict]:
    """Only substitute a design for the same ordered set of rooms, including the anchor."""
    def town_plots(items):
        return [r for r in items if r["rooms"][0] in rooms]

    current = town_plots(rows)
    future = town_plots(planned)
    designs = {tuple(r["rooms"]): r["design"] for r in future}
    if len(designs) != len(future) or len(current) != len(future) or set(designs) != {tuple(r["rooms"]) for r in current}:
        raise ValueError("Fornost plots changed room membership or anchor. A new world is needed.")
    return [dict(row, design=designs[tuple(row["rooms"])]) for row in current]


def icon_rooms(rooms: dict, plan: dict) -> dict:
    outlines = [ring_course.chained(course) for course in plan["ring_course"]]
    result = {}
    for rid, row in rooms.items():
        foot = plan["footprints"].get(rid, row[:4])
        if any(ring_course.inside(outline, *centre(foot)) for outline in outlines):
            result[rid] = [*foot, *row[len(foot):]]
    return result


def load_town(world: Path, *, planned: bool = False) -> dict:
    edges = load(world / "edges.json.gz")
    plan = load(ICON_PLAN)
    rooms = icon_rooms(edges["frames"][SPACE]["rooms"], plan)
    courses = plan["ring_course"]
    plans = []
    for anchor, crown in load(CROWN_FILE)["crowns"].items():
        if any(room not in rooms for room in crown["rooms"]):
            raise ValueError(f"Crown {anchor} reaches outside {SPACE}")
        plans.append((anchor, crown["rooms"], crown))
    designs = []
    rows = edges["plots"]
    if planned:
        from tools.house_lab import laid_town, plot_houses
        if world.resolve() != laid_town.WORLD.resolve():
            raise ValueError("Plan from the current checkout's world only")
        rows = with_planned_designs(rows, plot_houses.planned()[0], rooms)
    for row in rows:
        if row["rooms"][0] not in rooms:
            continue
        design = plan["designs"].get(row["rooms"][0], row["design"])
        designs.append(design)
        plans.append((row["rooms"][0], row["rooms"], load(KIT / "plots" / (design + ".json"))))
    gate_edge = next(edge for edge in edges["edges"] if edge["key"] == "3373:north|3855:south")
    entry = room_side(rooms[gate_edge["b"]], gate_edge["dir_b"])
    cuts = []
    for edge in edges["edges"]:
        for face, other in (("a", "b"), ("b", "a")):
            rid, side = edge.get(face), edge.get("dir_" + face)
            if rid not in rooms or side not in ring_course.SIDES or rooms[rid][4] != 0 or not edge.get("exit_" + face):
                continue
            if edge.get(other) in rooms or not edge.get("exit_" + other):
                continue
            for wall in ring_course.walls_at(courses, rooms[rid], side):
                cuts.append((rid, room_side(rooms[rid], side), wall["kind"]))
    owned = {room for _, members, _ in plans for room in members}
    walked = {*STREETS, *SQUARES}
    streets = []
    for edge in edges["edges"]:
        pair = edge.get("a"), edge.get("b")
        if not (set(pair) <= walked and any(rid in STREETS for rid in pair) and (edge.get("exit_a") or edge.get("exit_b"))):
            continue
        (x0, y0), (x1, y1) = (centre(rooms[rid]) for rid in pair)
        poor = any(rid in POOR for rid in pair)
        legs = [((x0, y0), (x1, y1))] if abs(x0 - x1) < 1e-6 or abs(y0 - y1) < 1e-6 else [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1))]
        streets.extend((leg, poor) for leg in legs)
    special = {rid for rid, row in rooms.items() if row[4] == 0 and row[8] == "roofed" and rid not in owned}
    if special != {"3855", "116183", "116184"}:
        raise ValueError(f"Unaccounted roofed rooms in {SPACE}: {special}")
    descriptions = load(world / "rooms.json.gz")["rooms"]
    related = {rid: {k: descriptions[rid][k] for k in ("floor_terrain", "text")} for rid in rooms}
    laid = {"entry": entry}
    streets = sorted(((point(laid, a), point(laid, b)), poor) for (a, b), poor in streets)
    patch = small_ground.painted_patch(world, CELL_AT)
    return {"rooms": rooms, "plans": plans, "designs": sorted(set(designs)), "courses": courses,
            "streets": streets, "patch": patch, "land": small_ground.land_around(world, GEM), "owned": sorted(rid for rid in owned if rooms[rid][4] == 0),
            "squares": [rid for rid in SQUARES if rid in rooms], "gardens": [rid for rid in GARDENS if rid in rooms],
            "entry": entry, "cuts": cuts, "related": related,
            "world_fingerprint": fingerprint([rooms, cuts, entry, related, streets, patch.tolist(), sorted((a, m, d["key"]) for a, m, d in plans)])}


def point(town: dict, xy: tuple) -> tuple[float, float]:
    return GATE_X + (xy[0] - town["entry"][0]) * SCALE, SOUTH - (xy[1] - town["entry"][1]) * SCALE


def bounds(town: dict, rid: str) -> tuple[float, float, float, float]:
    x, y, w, h = town["rooms"][rid][:4]
    left, bottom = point(town, (x, y))
    right, top = point(town, (x + w, y + h))
    return left, top, right, bottom


def quad(builder: MeshBuilder, x0, z0, x1, z1, y, paint):
    builder.add_fan([np.array(p) for p in [(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)]], paint)


def tone_at(town: dict, x: float, z: float) -> np.ndarray:
    land = small_ground.painted(town["patch"], x, z)
    turn = small_ground.wander(3.1 * x, 3.1 * z)
    grass = small_streets.mix(land, GRASS, 0.65) * (0.95 + 0.1 * small_streets.speck(x, z, 0.23))
    ground = small_streets.mix(EARTH, grass, 0.45 + 0.5 * small_streets.step(-0.5, 0.6, turn))
    lush = min(small_streets.rect_way(bounds(town, rid), x, z) for rid in town["gardens"])
    ground = small_streets.mix(ground, grass * LUSH, small_streets.step(0.22, -0.12, lush + 0.05 * turn))
    line, poor = min((small_streets.line_way(line, x, z), poor) for line, poor in town["streets"])
    way = min(line - STREET_HALF, min(small_streets.rect_way(bounds(town, rid), x, z) for rid in town["squares"]))
    stone = PAVING * (0.96 + 0.18 * small_streets.speck(x + 7.0, z, 0.19))
    if poor and line < STREET_HALF * 2:
        stone = small_streets.mix(stone, EARTH, 0.3 + 0.2 * turn)
    return np.clip(small_streets.mix(ground, stone, small_streets.step(0.09, -0.07, way + 0.035 * turn)), 0.0, 1.0)


def ring_polygon(town: dict, course: dict) -> list[tuple[float, float]]:
    return [point(town, spot) for spot in ring_course.chained(course)]


def add_ground(builder: MeshBuilder, town: dict, lod: int) -> None:
    for course in town["courses"]:
        polygon = ring_polygon(town, course)
        xs, zs = (sorted({spot[k] for spot in polygon}) for k in (0, 1))
        if lod < 2:
            apart = GROUND_STEP[lod]
            small_ground.lay(builder, *(np.linspace(row[0], row[-1], math.ceil((row[-1] - row[0]) / apart) + 1) for row in (xs, zs)),
                             lambda _x, _z: GROUND_LIFT, lambda x, z, polygon=polygon: small_streets.within(polygon, x, z),
                             lambda _x, _z: GROUND_LIFT, lambda x, z: tone_at(town, x, z))
            continue
        for x0, x1 in pairwise(xs):
            for z0, z1 in pairwise(zs):
                if small_streets.within(polygon, (x0 + x1) / 2, (z0 + z1) / 2) > 0.0:
                    seen = [tone_at(town, x0 + (x1 - x0) * u, z0 + (z1 - z0) * v) for u in (0.2, 0.5, 0.8) for v in (0.2, 0.5, 0.8)]
                    quad(builder, x0, z0, x1, z1, GROUND_LIFT, np.mean(seen, axis=0))
    small_ground.lay(builder, np.linspace(GATE_X - GATE_WIDTH / 2, GATE_X + GATE_WIDTH / 2, 3 if lod < 2 else 2), np.linspace(SOUTH, APPROACH[-1][1], 4 if lod < 2 else 2),
                     lambda _x, _z: GROUND_LIFT, lambda _x, _z: 1.0, lambda _x, _z: GROUND_LIFT,
                     lambda x, z: small_streets.mix(PAVING, small_ground.painted(town["patch"], x, z), small_streets.step(SOUTH, BED, z)))
    road = len(builder.indices)
    small_approach.cobbled(builder, APPROACH, lambda x, z: max(0.0, town["land"](x, z)) if z < BED else town["land"](x, z), lod, "fornost-approach")
    give_back(builder, road)
    if lod < 2:
        add_pond(builder, town, lod)


def give_back(builder: MeshBuilder, first: int) -> None:
    for at in range(first, len(builder.indices), 3):
        corners = [drawn(np.array(builder.verts[k])) for k in builder.indices[at:at + 3]]
        tilt = np.cross(corners[1] - corners[0], corners[2] - corners[0])
        if math.hypot(tilt[0], tilt[2]) > LEVEL_BACK * abs(tilt[1]):
            builder.add_tri(corners[0], corners[2], corners[1], np.array(builder.cols[builder.indices[at]][:3]))


def add_pond(builder: MeshBuilder, town: dict, lod: int) -> None:
    x, z = point(town, centre(town["rooms"][POND]))
    count = (18, 9)[lod]
    turns = [math.tau * k / count for k in range(count)]
    reach = [0.33 * (1.0 + 0.13 * math.sin(2 * a + 0.6) + 0.07 * math.sin(5 * a)) for a in turns]
    level = GROUND_LIFT + 0.012
    shore = [np.array([x + r * math.cos(a), level, z + 0.86 * r * math.sin(a)]) for a, r in zip(turns, reach, strict=True)]
    bank = [np.array([x + 1.2 * r * math.cos(a), GROUND_LIFT, z + 1.03 * r * math.sin(a)]) for a, r in zip(turns, reach, strict=True)]
    heart = np.array([x, level, z])
    for k in range(count):
        n = (k + 1) % count
        builder.add_tri(heart, shore[n], shore[k], WATER * 0.86, WATER, WATER)
        builder.add_tri(shore[k], shore[n], bank[n], MUD, MUD, GRASS)
        builder.add_tri(shore[k], bank[n], bank[k], MUD, GRASS, GRASS)


def open_ground(town: dict):
    polygons = [ring_polygon(town, course) for course in town["courses"]]
    held = [bounds(town, rid) for rid in town["owned"]] + [bounds(town, rid) for rid in (*town["squares"], *town["gardens"], *TOWERS)]
    roads = [(min(a[0], b[0]) - STREET_HALF, min(a[1], b[1]) - STREET_HALF, max(a[0], b[0]) + STREET_HALF, max(a[1], b[1]) + STREET_HALF)
             for (a, b), _ in town["streets"]]
    held += [small_streets.grown(road, -0.012) for road in roads]
    left, inner, right, outer = GATE_SWEEP
    held.append((left - 0.12, inner - 0.2, right + 0.12, outer))

    def free(rect) -> bool:
        x0, z0, x1, z1 = rect
        spots = [(x, z) for x in (x0, (x0 + x1) / 2, x1) for z in (z0, (z0 + z1) / 2, z1)]
        if not any(all(small_streets.within(polygon, x, z) > WALL_THICK / 2 + 0.04 for x, z in spots) for polygon in polygons):
            return False
        return not any(small_streets.overlap(rect, other) for other in held)

    return free


def lots(town: dict) -> list[tuple]:
    free = open_ground(town)

    def size(rng, index: int) -> tuple[float, float, float]:
        return rng.uniform(0.27, 0.4), rng.uniform(0.32, 0.46), rng.choice((0.015, 0.015, 0.05, 0.14))

    lines = [line for line, _ in town["streets"]]
    return [(rect, toward, town["streets"][index][1]) for rect, toward, index in small_streets.rows_along(lines, STREET_HALF + 0.015, free, size, SPACE, 0.07)]


def add_lots(builder: MeshBuilder, town: dict, lod: int) -> None:
    rng = random.Random("fornost-looks")
    for at, (rect, toward, poor) in enumerate(lots(town)):
        x0, z0, x1, z1 = rect
        drawn = [rng.random() for _ in range(9)]
        if poor and drawn[0] < 0.62:
            small_streets.ruin(builder, small_streets.grown(rect, -0.03), STONE * 0.94, 0.3 + 0.4 * drawn[1], 0.05, f"fornost-{at}", lod)
            continue
        eave = 0.5 + 0.3 * drawn[2] - (0.12 if poor else 0.0)
        look = {"base": 0.05, "eave": eave, "ridge": eave + min(x1 - x0, z1 - z0) * (0.5 + 0.2 * drawn[3]), "wall": STONE * (0.86 + 0.2 * drawn[4]),
                "roof": (STRAW, SLATE, SLATE)[int(drawn[5] * 3)] * (0.9 + 0.16 * drawn[6]), "trim": CAP, "wood": WOOD * 0.8, "glass": DARK,
                "along_x": (x1 - x0) > (z1 - z0), "storeys": 2 if eave > 0.56 else 1, "door": 0.36 + 0.28 * drawn[7], "chimney": drawn[8] < 0.6,
                "flat": not poor and drawn[8] > 0.84}
        small_streets.stone_house(builder, rect, toward, look, 1.0, lod)


def add_greenery(builder: MeshBuilder, town: dict, lod: int) -> None:
    for rid in town["gardens"]:
        rng = random.Random(f"fornost-garden-{rid}")
        x0, z0, x1, z1 = small_streets.grown(bounds(town, rid), -0.1)
        wild = rid in WILD
        for k in range((5 if wild else 3) if lod == 0 else 1):
            x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
            if rid == POND:
                x, z = (x0, x1)[k % 2] + rng.uniform(-0.05, 0.05), (z0, z1)[k // 2 % 2] + rng.uniform(-0.05, 0.05)
            small_streets.tree(builder, x, z, rng.uniform(0.42, 0.72) if wild else rng.uniform(0.24, 0.4), LEAF, WOOD * 0.8, f"{rid}-{k}", lod)
        if not wild and lod == 0:
            for k in range(3):
                x, z = x0 + (x1 - x0) * (k + 0.5) / 3, rng.uniform(z0 + 0.05, z1 - 0.05)
                builder.add_box(x - 0.08, GROUND_LIFT, z - 0.03, x + 0.08, GROUND_LIFT + 0.045, z + 0.03, LEAF * 0.85, BLOSSOM[k])
    for rid in RUINS:
        if rid in town["rooms"]:
            small_streets.ruin(builder, small_streets.grown(bounds(town, rid), -0.12), STONE * 0.92, 0.5, 0.055, f"fornost-ruin-{rid}", lod)


def add_yards(builder: MeshBuilder, town: dict, lod: int) -> None:
    free, built = open_ground(town), [small_streets.grown(rect, 0.05) for rect, _, _ in lots(town)]
    rng = random.Random("fornost-yards")
    spots = [spot for course in town["courses"] for spot in ring_polygon(town, course)]
    (west, north), (east, south) = (tuple(pick(spot[k] for spot in spots) for k in (0, 1)) for pick in (min, max))
    for at in range(YARD_TRIES):
        kind = ("ruin", "tree", "tree", "bed", "bed")[at % 5]
        wide, deep = {"ruin": (0.42, 0.36), "tree": (0.3, 0.3), "bed": (0.34, 0.24)}[kind]
        x, z = rng.uniform(west, east), rng.uniform(north, south)
        rect = (x - wide / 2, z - deep / 2, x + wide / 2, z + deep / 2)
        if not free(rect) or any(small_streets.overlap(rect, other) for other in built):
            continue
        built.append(small_streets.grown(rect, 0.09))
        if kind == "tree":
            small_streets.tree(builder, x, z, rng.uniform(0.38, 0.66), LEAF, WOOD * 0.8, f"yard-{at}", lod)
        elif kind == "ruin":
            small_streets.ruin(builder, rect, STONE * 0.92, rng.uniform(0.2, 0.42), 0.05, f"yard-{at}", lod)
        elif lod == 0:
            for k in range(3):
                line = z - deep / 2 + deep * (k + 0.5) / 3
                builder.add_box(x - wide / 2, GROUND_LIFT - 0.01, line - 0.022, x + wide / 2, GROUND_LIFT + 0.028, line + 0.022, MUD, LEAF * (0.95 + 0.12 * k))


def add_market(builder: MeshBuilder, town: dict, lod: int) -> None:
    if lod > 0:
        return
    for order, rid in enumerate(STALLS):
        x, z = point(town, centre(town["rooms"][rid]))
        for k, (dx, dz) in enumerate(((-0.2, -0.22), (0.17, 0.2))):
            cx, cz = x + dx, z + dz
            builder.add_box(cx - 0.085, GROUND_LIFT, cz - 0.04, cx + 0.085, GROUND_LIFT + 0.06, cz + 0.04, WOOD, WOOD * 1.25)
            for px in (cx - 0.095, cx + 0.095):
                builder.add_box(px - 0.007, GROUND_LIFT, cz - 0.06, px + 0.007, GROUND_LIFT + 0.17, cz - 0.046, WOOD * 0.8)
            cloth = CLOTH[(order + k) % len(CLOTH)]
            tops = [(cx - 0.11, 0.2, cz - 0.075), (cx + 0.11, 0.2, cz - 0.075), (cx + 0.11, 0.16, cz + 0.07), (cx - 0.11, 0.16, cz + 0.07)]
            small_streets.facing(builder, tops, cloth, small_streets.UP)
            small_streets.facing(builder, tops, cloth * 0.7, -small_streets.UP)


def box_run(builder, a, b, low, high, thick, paint, top=None):
    x0, z0 = a
    x1, z1 = b
    builder.add_box(min(x0, x1) - thick / 2, low, min(z0, z1) - thick / 2,
                    max(x0, x1) + thick / 2, high, max(z0, z1) + thick / 2, paint, top)


def cylinder(builder, x, z, y0, y1, radius, sides, paint, lid=True, top_radius=None):
    other = radius if top_radius is None else top_radius
    for i in range(sides):
        a, b = 2 * math.pi * i / sides, 2 * math.pi * (i + 1) / sides
        p = np.array([x + radius * math.cos(a), y0, z + radius * math.sin(a)])
        q = np.array([x + radius * math.cos(b), y0, z + radius * math.sin(b)])
        r = np.array([x + other * math.cos(b), y1, z + other * math.sin(b)])
        s = np.array([x + other * math.cos(a), y1, z + other * math.sin(a)])
        builder.add_fan([q, p, s, r], paint)
        if lid and other > 0:
            builder.add_tri(np.array([x, y1, z]), r, s, paint)


def add_wall_run(builder, a, b, kind, lod):
    length = math.dist(a, b)
    if length <= 0.01:
        return
    if kind == "stone":
        box_run(builder, a, b, 0.0, WALL_HEIGHT, WALL_THICK, STONE, CAP)
        if lod == 2:
            return
        pitch = 0.32 if lod == 0 else 0.6
        count = max(1, round(length / pitch))
        for i in range(count):
            mid = (i + 0.5) / count
            p = tuple(t + (u - t) * mid for t, u in zip(a, b, strict=True))
            d = tuple((u - t) / length * min(pitch * 0.31, length / (3 * count)) for t, u in zip(a, b, strict=True))
            box_run(builder, tuple(p[j] - d[j] for j in range(2)), tuple(p[j] + d[j] for j in range(2)), WALL_HEIGHT, WALL_HEIGHT + 0.11, 0.21, CAP)
    elif lod > 0:
        box_run(builder, a, b, 0.0, MINI_PALISADE_HEIGHT, 0.12, WOOD)
    else:
        count = max(1, math.ceil(length / (0.13 if lod == 0 else 0.24)))
        for i in range(count):
            p = tuple(t + (u - t) * (i + 0.5) / count for t, u in zip(a, b, strict=True))
            radius = length / (2 * count)
            cylinder(builder, *p, 0.0, MINI_PALISADE_HEIGHT, radius, 4, WOOD, False)
            cylinder(builder, *p, MINI_PALISADE_HEIGHT, MINI_PALISADE_HEIGHT + 0.12, radius, 4, WOOD, False, 0.0)


def add_tower(builder, x, z, height, lod, radius=None):
    if radius is None:
        radius = 0.25 if height > 1.5 else 0.20
    sides = 10 if lod == 0 else 6 if lod == 1 else 4
    cylinder(builder, x, z, 0.0, height - 0.12, radius, sides, STONE)
    if lod != 2:
        cylinder(builder, x, z, height - 0.24, height - 0.12, radius + 0.035, sides, CAP)
        for i in range(sides):
            a = 2 * math.pi * i / sides
            px, pz = x + (radius - 0.025) * math.cos(a), z + (radius - 0.025) * math.sin(a)
            builder.add_box(px - 0.055, height - 0.12, pz - 0.055, px + 0.055, height, pz + 0.055, CAP)


def gate_spans(town: dict, wall: dict) -> list[tuple[float, float, str]]:
    a, b = point(town, wall["a"]), point(town, wall["b"])
    axis = 0 if a[0] != b[0] else 1
    lo, hi = sorted((a[axis], b[axis]))
    spans = []
    for rid, xy, kind in town["cuts"]:
        p = point(town, xy)
        if kind != wall["kind"] or abs(p[1 - axis] - a[1 - axis]) > 1e-6 or not lo <= p[axis] <= hi:
            continue
        width = GATE_WIDTH if rid == "3855" else 0.42
        spans.append((max(lo, p[axis] - width / 2), min(hi, p[axis] + width / 2), rid))
    return sorted(set(spans))


def add_ring(builder: MeshBuilder, town: dict, lod: int) -> None:
    for course in town["courses"]:
        for wall in ring_course.wall_segments(course):
            a, b = point(town, wall["a"]), point(town, wall["b"])
            axis = 0 if a[0] != b[0] else 1
            fixed = a[1 - axis]
            lo, hi = sorted((a[axis], b[axis]))
            def at(value, axis=axis, fixed=fixed):
                return (value, fixed) if axis == 0 else (fixed, value)
            for start, end, room in gate_spans(town, wall):
                if start - WALL_THICK / 2 > lo:
                    add_wall_run(builder, at(lo), at(start - WALL_THICK / 2), wall["kind"], lod)
                if room == "3855":
                    box_run(builder, at(start), at(end), GATE_LINTEL, WALL_HEIGHT + 0.24, WALL_THICK + 0.13, STONE, CAP)
                elif wall["kind"] == "palisade":
                    box_run(builder, at(start), at(end), 0.0, MINI_PALISADE_HEIGHT, 0.09, WOOD)
                else:
                    box_run(builder, at(start), at(end), 0.42, WALL_HEIGHT, WALL_THICK, STONE, CAP)
                lo = end + WALL_THICK / 2
            if hi > lo:
                add_wall_run(builder, at(lo), at(hi), wall["kind"], lod)
        for tower in ring_course.towers(course):
            x, z = point(town, tower)
            if abs(z - SOUTH) < 0.01:
                radius = min(0.25, abs(x - GATE_X) - GATE_HALF)
                if radius <= 0.0:
                    raise ValueError("A stated gate tower stands within the gate sweep")
                add_tower(builder, x, z, 2.4, lod, radius)
            else:
                add_tower(builder, x, z, 1.62, lod)
        for corner in ring_course.corners(course):
            if corner.outer and "stone" in (corner.before["kind"], corner.after["kind"]) and lod < 2:
                x, z = point(town, corner.at)
                add_tower(builder, x, z, 1.28, lod)


def colour_of(materials: dict, kind: str, tint: str) -> np.ndarray:
    spec = materials["materials"].get(kind, {})
    layer = next((row for row in materials["layers"] if row["id"] == spec.get("layer")), {})
    return srgb_hex(tint or spec.get("colour", layer.get("mean", "9c9485")))


def above_ground(corners: list[np.ndarray]) -> list[np.ndarray]:
    visible = []
    for previous, current in zip(corners[-1:] + corners[:-1], corners, strict=True):
        if (previous[1] < 0) != (current[1] < 0):
            intersection = previous + (current - previous) * (-previous[1] / (current[1] - previous[1]))
            intersection[1] = 0.0
            visible.append(intersection)
        if current[1] >= 0:
            visible.append(current)
    return visible


def spread(corners: list[np.ndarray]) -> float:
    if len(corners) < 3:
        return 0.0
    return float(np.linalg.norm(sum(np.cross(a - corners[0], b - corners[0]) for a, b in pairwise(corners[1:])))) / 2


def add_plan(builder: MeshBuilder, town: dict, anchor: str, plan: dict, materials: dict, lod: int) -> None:
    x, z = point(town, centre(town["rooms"][anchor]))
    small = small_form(plan["placements"])
    if not small["faces"]:
        return
    def placed(own):
        return np.array([x + own[0] * SCALE / CELL_UNITS, own[1] * VERTICAL, z + own[2] * SCALE / CELL_UNITS])
    for face in small["faces"]:
        paint = colour_of(materials, *small["paints"][face[0]])
        corners = above_ground([placed(face[i:i + 3]) for i in range(1, len(face), 3)])
        if lod > 0 and spread(corners) < FACE_LEAST:
            continue
        builder.add_fan(corners, paint)
    if lod == 0:
        for px, py, pz, width, height, yaw in small["panes"]:
            theta = math.radians(yaw)
            across = np.array([math.cos(theta) * width, 0, -math.sin(theta) * width])
            bottom = np.array([px, py, pz])
            up = np.array([0, height, 0])
            builder.add_fan(above_ground([placed(p) for p in [bottom, bottom + across, bottom + across + up, bottom + up]]), DARK)


def ridge(plan: dict) -> float:
    faces = small_form(plan["placements"])["faces"]
    return max([plan["wall_top"], *(float(face[i + 1]) for face in faces for i in range(1, len(face), 3))])


def add_houses(builder: MeshBuilder, town: dict, lod: int) -> None:
    materials = load(MATERIAL_FILE)
    if lod < 2:
        for anchor, _, plan in town["plans"]:
            add_plan(builder, town, anchor, plan, materials, lod)
    else:
        groups = {}
        for anchor, rooms, plan in town["plans"]:
            if plan["key"] == "fornost-wall-row":
                continue
            x, y = centre(town["rooms"][anchor])
            groups.setdefault((int(x // 2.5), int(y // 2.5)), []).append((rooms, plan))
        for group in groups.values():
            boxes = [bounds(town, rid) for rooms, _ in group for rid in rooms if town["rooms"][rid][4] == 0]
            top = max(ridge(plan) for _, plan in group) * VERTICAL
            left, near = min(b[0] for b in boxes), min(b[1] for b in boxes)
            right, far = max(b[2] for b in boxes), max(b[3] for b in boxes)
            builder.add_box(left, 0.0, near, right, top, far, STONE, WOOD)
    if lod < 2:
        for _anchor, rooms, plan in town["plans"]:
            if plan["key"] != "fornost-wall-row":
                continue
            for rid in rooms:
                x0, z0, x1, z1 = bounds(town, rid)
                add_walk(builder, (x0, z0 + 0.06, x1, z1 - WALL_THICK / 2))


def add_walk(builder: MeshBuilder, rect: tuple[float, float, float, float]) -> None:
    x0, z0, x1, z1 = rect
    left, inside, right, outside = GATE_SWEEP
    spans = [(x0, x1)]
    if z0 < outside and z1 > inside and x0 < right and x1 > left:
        spans = [(x0, min(x1, left)), (max(x0, right), x1)]
    for low, high in spans:
        if high > low:
            builder.add_box(low, 0.0, z0, high, WALL_HEIGHT - 0.09, z1, STONE, CAP)


def add_landmarks(builder: MeshBuilder, town: dict, lod: int) -> None:
    x, z = point(town, centre(town["rooms"]["116184"]))
    add_tower(builder, x, z, 1.8, lod)
    if lod == 2:
        return
    x, z = point(town, centre(town["rooms"]["3890"]))
    count = 10 if lod == 0 else 6
    radius = 0.17
    cylinder(builder, x, z, 0.0, 0.13, radius, count, STONE, False)
    for i in range(count):
        a, b = 2 * math.pi * i / count, 2 * math.pi * (i + 1) / count
        builder.add_fan([np.array([x + r * math.cos(theta), 0.13, z + r * math.sin(theta)])
                         for r, theta in [(radius, a), (radius * 0.64, a), (radius * 0.64, b), (radius, b)]], CAP)
    cylinder(builder, x, z, 0.0, GROUND_LIFT + 0.03, radius * 0.62, count, WATER)
    x, z = point(town, centre(town["rooms"]["116183"]))
    for k, (dx, dz) in enumerate(((-0.18, 0.12), (0.18, -0.17), (-0.19, -0.21), (0.2, 0.2))):
        small_streets.tree(builder, x + dx, z + dz, 0.72, LEAF * 0.82, WOOD * 0.7, f"glade-{k}", lod)
    if "3877" in town["rooms"]:
        gx, gz = point(town, centre(town["rooms"]["3877"]))
        px = gx + (-5.2 / CELL_UNITS) * SCALE
        dz = (3.6 / CELL_UNITS) * SCALE
        ph = 3.6 * VERTICAL
        lh = 4.80 * VERTICAL
        for sz in (-dz, dz):
            builder.add_box(px - 0.026, GROUND_LIFT, gz + sz - 0.026, px + 0.026, GROUND_LIFT + ph, gz + sz + 0.026, STONE, CAP)
        builder.add_box(px - 0.028, GROUND_LIFT + ph - 0.005, gz - 0.165, px + 0.028, GROUND_LIFT + lh - 0.025, gz + 0.165, STONE, CAP)
        if lod == 0:
            for cz_off, ch in ((-0.12, 0.028), (0.0, 0.020), (0.12, 0.030)):
                builder.add_box(px - 0.024, GROUND_LIFT + lh - 0.025, gz + cz_off - 0.024, px + 0.024, GROUND_LIFT + lh - 0.025 + ch, gz + cz_off + 0.024, CAP, STONE)
    if lod != 0:
        return
    if "3874" in town["rooms"]:
        jx, jz = point(town, centre(town["rooms"]["3874"]))
        kx = jx + (-4.0 / CELL_UNITS) * SCALE
        kz = jz + (4.6 / CELL_UNITS) * SCALE
        ch = 3.05 * VERTICAL
        red = srgb_hex("9e2a28")
        gold = srgb_hex("cfa03a")
        for ox in (-0.082, 0.082):
            for oz in (-0.072, 0.072):
                builder.add_box(kx + ox - 0.008, GROUND_LIFT, kz + oz - 0.008, kx + ox + 0.008, GROUND_LIFT + ch, kz + oz + 0.008, WOOD)
        builder.add_box(kx - 0.097, GROUND_LIFT + ch, kz - 0.085, kx + 0.097, GROUND_LIFT + ch + 0.035, kz + 0.085, red, gold)
        builder.add_box(kx - 0.062, GROUND_LIFT + ch + 0.035, kz - 0.052, kx + 0.062, GROUND_LIFT + ch + 0.072, kz + 0.052, gold, red)
    if "3930" in town["rooms"]:
        cx, cz = point(town, centre(town["rooms"]["3930"]))
        px = cx + (-3.4 / CELL_UNITS) * SCALE
        pz = cz - (3.4 / CELL_UNITS) * SCALE
        cylinder(builder, px, pz, GROUND_LIFT, GROUND_LIFT + 0.055, 0.085, 8, WOOD, False)
        cylinder(builder, px, pz, GROUND_LIFT, GROUND_LIFT + 0.025, 0.072, 8, srgb_hex("bfa97c"))
    if "3915" in town["rooms"]:
        tx, tz = point(town, centre(town["rooms"]["3915"]))
        pz = tz - (1.4 / CELL_UNITS) * SCALE
        cylinder(builder, tx, pz, GROUND_LIFT, GROUND_LIFT + 0.032, 0.125, 8, STONE, False)
        cylinder(builder, tx, pz, GROUND_LIFT, GROUND_LIFT + 0.022, 0.105, 8, srgb_hex("c8c27a"))
    if "3895" in town["rooms"]:
        lx, lz = point(town, centre(town["rooms"]["3895"]))
        door_x = lx - 0.25 * SCALE
        south_z = lz + 0.41 * SCALE
        builder.add_box(door_x - 0.13, GROUND_LIFT, south_z - 0.06, door_x + 0.13, GROUND_LIFT + 0.03, south_z + 0.02, STONE, CAP)
        for ox in (-0.14, -0.08, 0.08, 0.14):
            cylinder(builder, door_x + ox, south_z - 0.03, GROUND_LIFT, GROUND_LIFT + 0.34, 0.022, 4, CAP)
    if "3894" in town["rooms"]:
        ax, az = point(town, centre(town["rooms"]["3894"]))
        builder.add_box(ax - 0.07, GROUND_LIFT, az - 0.045, ax + 0.07, GROUND_LIFT + 0.11, az + 0.045, CAP, STONE)
        builder.add_box(ax - 0.035, GROUND_LIFT + 0.04, az + 0.045, ax + 0.035, GROUND_LIFT + 0.09, az + 0.052, srgb_hex("9e7742"))
        fx, fz = ax + 0.18, az - 0.14
        cylinder(builder, fx, fz, GROUND_LIFT, GROUND_LIFT + 0.07, 0.075, 6, CAP, False)
        quad(builder, fx - 0.045, fz - 0.045, fx + 0.045, fz + 0.045, GROUND_LIFT + 0.06, WATER)
    for rid, hex_col in (
        ("104201", "486380"), ("104206", "7d3f3d"), ("104207", "4a6849"), ("104228", "b08a4f"),
        ("108501", "6a5678"), ("108502", "9c7d52"), ("108503", "784245"),
    ):
        if rid in town["rooms"]:
            cx, cz = point(town, centre(town["rooms"][rid]))
            quad(builder, cx - 0.07, cz - 0.07, cx + 0.07, cz + 0.07, GROUND_LIFT + 0.008, srgb_hex(hex_col))


def build_lod(town: dict, lod: int) -> tuple[MeshBuilder, tuple[int, int]]:
    builder = MeshBuilder()
    add_ground(builder, town, lod)
    ground = len(builder.verts), len(builder.indices)
    if lod < 2:
        add_lots(builder, town, lod)
        add_greenery(builder, town, lod)
        add_yards(builder, town, lod)
        add_market(builder, town, lod)
    add_houses(builder, town, lod)
    add_ring(builder, town, lod)
    add_landmarks(builder, town, lod)
    return builder, ground


def document(path: Path) -> dict:
    raw = path.read_bytes()
    n = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + n])


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--world", type=Path)
    parser.add_argument("--out", type=Path, default=ASSETS)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--planned", action="store_true", help="use measured plot designs before the next bake")
    args = parser.parse_args(argv)
    suffixes = ("", "_LOD1", "_LOD2")
    town = load_town(args.world or ROOT / "data/world", planned=args.planned) if args.world or args.planned or not args.check else None
    if args.check:
        for suffix, limit in zip(suffixes, LIMITS, strict=True):
            asset = document(args.out / f"fornost{suffix}.glb")
            extra = asset["asset"]["extras"]
            if extra["fornost_source"] != source_fingerprint(extra["designs"]):
                raise ValueError(f"Fornost{suffix} sources changed")
            if town and extra["fornost_world"] != town["world_fingerprint"]:
                raise ValueError(f"Fornost{suffix} town layout changed")
            moved = small_ground.land_moved(args.world, GEM, extra["road_land"]) if args.world else ""
            if moved:
                raise ValueError(f"Fornost{suffix}: {moved}")
            if sum(asset["accessors"][part["indices"]]["count"] for part in asset["meshes"][0]["primitives"]) // 3 > limit:
                raise ValueError(f"Fornost{suffix} triangle budget exceeded")
        return 0
    extra = {"fornost_source": source_fingerprint(town["designs"]), "fornost_world": town["world_fingerprint"],
             "designs": town["designs"], "space": SPACE, "houses": len(town["plans"]), "road_land": small_approach.marks(town["land"], APPROACH)}
    for lod, (suffix, limit) in enumerate(zip(suffixes, LIMITS, strict=True)):
        mesh, ground = build_lod(town, lod)
        if mesh.tri_count() > limit:
            raise ValueError(f"Fornost{suffix}: {mesh.tri_count()} triangles exceeds {limit}")
        raw, result = small_ground.glb_bytes(f"fornost{suffix}", "HavensSmall", "tools/house_lab/fornost_small.py", mesh, ground, extra)
        (args.out / f"fornost{suffix}.glb").write_bytes(raw)
        print(f"Fornost{suffix}: {result}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
