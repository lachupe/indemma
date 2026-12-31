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
from tools.house_lab import small_approach, small_ground, small_masonry, small_streets
from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
KIT = ROOT / "data/house_kit"
SPACE = "space:fornost-erain"
ASSETS = ROOT / "assets/house_parts/small_towns"
CROWN_FILE = KIT / "fornost_crowns.json"
ICON_PLAN = KIT / "fornost_small.json"
MATERIAL_FILE = KIT / "materials.json"
PIECES = ROOT / "data/props/imported_pieces.json"
LEAF_PIECE = "opening_door_leaf_studded_gate"
SCALE = (1.38, 1.07)
SOUTH = 7.05
GATE_X = -3.47
BED = 7.5
GROUND_LIFT = 0.025
WALL_HEIGHT = 2.4
WALL_THICK = 0.4
MINI_PALISADE_HEIGHT = 1.5
TOWER_HEIGHT = 3.5
TOWER_RADIUS = 0.5
TOWER_APART = 5.6
GATE_TOWER = (4.2, 0.56)
GATE_HOUSE = 3.4
LEAF_SCALE = 0.5
LEAF_RECORD = json.loads(PIECES.read_text(encoding="utf-8"))["pieces"][LEAF_PIECE]
LEAF_WIDTH = LEAF_RECORD["width"] * LEAF_SCALE
LEAF_DEPTH = LEAF_RECORD["depth"] * LEAF_SCALE
LEAF_HEIGHT = LEAF_RECORD["height"] * LEAF_SCALE
GATE_CLEARANCE = 0.02
GATE_HALF = LEAF_WIDTH + LEAF_DEPTH / 2 + GATE_CLEARANCE
GATE_WIDTH = 2 * GATE_HALF
GATE_SWEEP = (GATE_X - GATE_HALF, SOUTH - math.hypot(LEAF_WIDTH, LEAF_DEPTH / 2) - GATE_CLEARANCE,
              GATE_X + GATE_HALF, SOUTH + LEAF_DEPTH / 2 + GATE_CLEARANCE)
GATE_LINTEL = 1.77
STONE = srgb_hex("a1a3a8")
WALL_STONE = srgb_hex("9c9fa5")
CAP = srgb_hex("b4b6ba")
WOOD = srgb_hex("77634b")
EARTH = srgb_hex("81745f")
GRASS = srgb_hex("758052")
PAVING = srgb_hex("958e80")
WATER = srgb_hex("576e70")
DARK = srgb_hex("393a36")
LIMITS = (19500, 4900, 300)
SLATE = (srgb_hex("515b69"), srgb_hex("5d6369"), srgb_hex("4a5363"), srgb_hex("68645f"))
HOUSE_STONE = (srgb_hex("aaa9a8"), srgb_hex("9da1a8"), srgb_hex("b5aea0"), srgb_hex("999490"))
MUD = srgb_hex("6b6350")
LEAF = srgb_hex("56683a")
BLOSSOM = (srgb_hex("c9a24c"), srgb_hex("b7707a"), srgb_hex("d8d2c0"))
CLOTH = (srgb_hex("9e4a3a"), srgb_hex("c2a45a"), srgb_hex("5d7480"), srgb_hex("b9ad93"))
LUSH = 0.9
GROUND_STEP = (0.56, 1.2)
FAR_RIDGE = 2.95
STREET_HALF = 0.36
LEVEL_BACK = 0.02
GEM = "gem.fornost-town"
APPROACH = ((0.54, 16.6, 2.16), (0.35, 15.05, 1.8), (-0.1, 13.5, 1.5), (-2.0, 11.4, 1.25), (GATE_X, 9.9, 1.05),
            (GATE_X, 8.8, 1.0), (GATE_X, 7.95, 0.95))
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
    paths = [CROWN_FILE, MATERIAL_FILE, Path(__file__), *(ROOT / "tools/house_lab" / name for name in ("small_form.py", "small_ground.py", "small_streets.py", "small_greenery.py", "small_ways.py", "small_approach.py", "small_masonry.py"))]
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
    patch = small_ground.painted_patch(world, small_ground.socket_centre(world, GEM))
    return {"rooms": rooms, "plans": plans, "designs": sorted(set(designs)), "courses": courses,
            "houses": plan["houses"], "streets": streets, "patch": patch, "land": small_ground.land_around(world, GEM), "owned": sorted(rid for rid in owned if rooms[rid][4] == 0),
            "squares": [rid for rid in SQUARES if rid in rooms], "gardens": [rid for rid in GARDENS if rid in rooms],
            "entry": entry, "cuts": cuts, "related": related,
            "world_fingerprint": fingerprint([rooms, cuts, entry, related, streets, patch.tolist(), sorted((a, m, d["key"]) for a, m, d in plans)])}


def point(town: dict, xy: tuple) -> tuple[float, float]:
    return GATE_X + (xy[0] - town["entry"][0]) * SCALE[0], SOUTH - (xy[1] - town["entry"][1]) * SCALE[1]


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
    reach = [0.5 * (1.0 + 0.13 * math.sin(2 * a + 0.6) + 0.07 * math.sin(5 * a)) for a in turns]
    level = GROUND_LIFT + 0.012
    shore = [np.array([x + r * math.cos(a), level, z + 0.86 * r * math.sin(a)]) for a, r in zip(turns, reach, strict=True)]
    bank = [np.array([x + 1.2 * r * math.cos(a), GROUND_LIFT, z + 1.03 * r * math.sin(a)]) for a, r in zip(turns, reach, strict=True)]
    heart = np.array([x, level, z])
    for k in range(count):
        n = (k + 1) % count
        builder.add_tri(heart, shore[n], shore[k], WATER * 0.86, WATER, WATER)
        builder.add_tri(shore[k], shore[n], bank[n], MUD, MUD, GRASS)
        builder.add_tri(shore[k], bank[n], bank[k], MUD, GRASS, GRASS)


def add_greenery(builder: MeshBuilder, town: dict, lod: int) -> None:
    for rid in town["gardens"]:
        if rid == POND:
            continue
        rng = random.Random(f"fornost-garden-{rid}")
        x0, z0, x1, z1 = small_streets.grown(bounds(town, rid), -0.2)
        wild = rid in WILD
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        small_streets.tree(builder, x, z, rng.uniform(1.35, 2.0) if wild else rng.uniform(1.0, 1.35), LEAF * rng.uniform(0.85, 1.05), WOOD * 0.8, f"{rid}-0", lod)
    for rid in RUINS:
        if rid in town["rooms"]:
            small_streets.ruin(builder, small_streets.grown(bounds(town, rid), -0.1), STONE * 0.86, 1.2, 0.15, f"fornost-ruin-{rid}", lod)


def add_market(builder: MeshBuilder, town: dict, lod: int) -> None:
    if lod > 0:
        return
    for order, rid in enumerate(STALLS):
        x, z = point(town, centre(town["rooms"][rid]))
        frame = small_masonry.Frame(x + 0.1, z + 0.12, (12, -8, 90, 4)[order], GROUND_LIFT)
        cloth = CLOTH[order % len(CLOTH)] * 0.85
        frame.box(builder, (-0.24, 0.0, -0.1), (0.24, 0.2, 0.1), WOOD, WOOD * 1.25)
        for u in (-0.27, 0.27):
            frame.box(builder, (u - 0.02, 0.0, -0.18), (u + 0.02, 0.5, -0.14), WOOD * 0.8)
        tops = [(-0.33, 0.56, -0.22), (0.33, 0.56, -0.22), (0.33, 0.42, 0.24), (-0.33, 0.42, 0.24)]
        frame.face(builder, tops, cloth, (0, 1, 0))
        frame.face(builder, tops, cloth * 0.6, (0, -1, 0))


def add_palisade(builder: MeshBuilder, a: tuple, b: tuple, lod: int) -> None:
    frame, long = small_masonry.Frame((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, math.degrees(math.atan2(a[1] - b[1], b[0] - a[0]))), math.dist(a, b)
    if long <= 0.01:
        return
    if lod == 2:
        frame.box(builder, (-long / 2, 0.0, -0.08), (long / 2, MINI_PALISADE_HEIGHT, 0.08), WOOD * 0.8)
        return
    rng, count = random.Random(f"fornost-stakes-{a}-{b}"), max(1, round(long / (0.17, 0.5)[lod]))
    half = long / count / 2
    for k in range(count):
        u, tall, tone = long * ((k + 0.5) / count - 0.5), MINI_PALISADE_HEIGHT * rng.uniform(0.9, 1.04), WOOD * rng.uniform(0.66, 0.96)
        for side in (-1, 1):
            deep = side * 0.07
            frame.face(builder, [(u - half, 0.0, deep), (u + half, 0.0, deep), (u + half, tall - 0.12, deep), (u, tall, 0.0), (u - half, tall - 0.12, deep)], tone, (0, 0, side))
    if lod == 0:
        for y in (0.42, 0.9):
            frame.box(builder, (-long / 2, y, -0.11), (long / 2, y + 0.08, 0.11), WOOD * 0.62)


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
        polygon, stood = ring_polygon(town, course), []
        for wall in ring_course.wall_segments(course):
            a, b = point(town, wall["a"]), point(town, wall["b"])
            axis = 0 if a[0] != b[0] else 1
            fixed = a[1 - axis]
            low, high = sorted((a[axis], b[axis]))

            def at(value, axis=axis, fixed=fixed):
                return (value, fixed) if axis == 0 else (fixed, value)
            middle = (low + high) / 2
            out = next(way for way in ((at(middle, axis, fixed + s)[0] - at(middle)[0], at(middle, axis, fixed + s)[1] - at(middle)[1]) for s in (-0.3, 0.3))
                       if small_streets.within(polygon, at(middle)[0] + way[0], at(middle)[1] + way[1]) < 0.0)
            name = f"fornost-wall-{a}-{b}"

            def run(start, end, name=name, out=out, kind=wall["kind"], at=at):
                if end - start > 0.02:
                    if kind == "palisade":
                        add_palisade(builder, at(start), at(end), lod)
                    else:
                        small_masonry.curtain(builder, at(start), at(end), out, WALL_HEIGHT, WALL_THICK, WALL_STONE, CAP, lod, f"{name}-{start:.2f}")
            begin = low
            for start, end, room in gate_spans(town, wall):
                if room == "3855":
                    run(begin, start - 2 * GATE_TOWER[1] + 0.04)
                    begin = end + 2 * GATE_TOWER[1] - 0.04
                    add_gate(builder, lod)
            run(begin, high)
            if wall["kind"] == "stone":
                first = GATE_X + GATE_HALF + 2 * GATE_TOWER[1] if fixed == SOUTH else low
                bays = max(1, round((high - first) / TOWER_APART))
                stood.extend(at(first + (high - first) * k / bays) for k in range(1, bays))
        for corner in ring_course.corners(course):
            if corner.outer and "stone" in (corner.before["kind"], corner.after["kind"]):
                stood.append(point(town, corner.at))
        stood.append(point(town, course_foot(course)))
        for k, (x, z) in enumerate(sorted(set(stood))):
            small_masonry.round_tower(builder, x, z, TOWER_HEIGHT * (1.0, 0.94, 1.04)[k % 3], TOWER_RADIUS, WALL_STONE, CAP, lod, f"fornost-tower-{k}")


def course_foot(course: dict) -> tuple[float, float]:
    return next(iter(ring_course.cliff_segments(course)))["a"]


def add_gate(builder: MeshBuilder, lod: int) -> None:
    tall, half = GATE_TOWER
    for side in (-1, 1):
        small_masonry.square_tower(builder, GATE_X + side * (GATE_HALF + half), SOUTH - 0.05, tall, half, WALL_STONE, CAP, lod, f"fornost-gate-{side}")
    left, right, deep = GATE_X - GATE_HALF, GATE_X + GATE_HALF, WALL_THICK / 2 + 0.1
    top = GATE_HOUSE - 0.25
    if lod == 2:
        builder.add_box(left, GATE_LINTEL, SOUTH - deep, right, GATE_HOUSE, SOUTH + deep, WALL_STONE, CAP)
        return
    rng = random.Random("fornost-gate")
    for side in (-1, 1):
        z = SOUTH + side * deep
        small_masonry.coursed(builder, (left, z), (right, z), GATE_LINTEL, top, (0, side), WALL_STONE, rng, lod, 0.22, 0.4)
    for y, up in ((GATE_LINTEL, -1.0), (top, 1.0)):
        small_streets.facing(builder, [(left, y, SOUTH - deep), (right, y, SOUTH - deep), (right, y, SOUTH + deep), (left, y, SOUTH + deep)], CAP * (0.45 if up < 0 else 0.86), (0, up, 0))
    frame = small_masonry.Frame(GATE_X, SOUTH, 0.0)
    small_masonry.merlons(builder, frame, right - left, deep - 0.05, top, CAP, rng, 0.11, 0.36, 0.25)
    if lod:
        return
    stones, inner, outer = 9, GATE_HALF * 0.98, GATE_HALF * 0.98 + 0.2
    for k in range(stones):
        turns = [math.pi * (k + share) / stones for share in (0.04, 0.96)]
        ring = [(math.cos(turn) * reach, GATE_LINTEL + 0.02 + 0.62 * math.sin(turn) * reach / inner) for turn, reach in ((turns[0], inner), (turns[0], outer), (turns[1], outer), (turns[1], inner))]
        ring = [(min(max(u, -GATE_HALF), GATE_HALF), y) for u, y in ring]
        frame.face(builder, [(u, y, deep + 0.025) for u, y in ring], CAP * rng.uniform(0.94, 1.12), (0, 0, 1))
    shade = [(math.cos(math.pi * k / 8) * inner, GATE_LINTEL + 0.02 + 0.62 * math.sin(math.pi * k / 8), deep + 0.012) for k in range(9)]
    frame.face(builder, shade, WALL_STONE * 0.42, (0, 0, 1))


def add_houses(builder: MeshBuilder, town: dict, lod: int) -> None:
    west, south = town["entry"]
    for k, row in enumerate(town["houses"]):
        if lod == 2 and row["ridge"] < FAR_RIDGE:
            continue
        spot = point(town, (west + row["at"][0], south + row["at"][1]))
        name = f"fornost-house-{k}"
        rng = random.Random(name)
        if row.get("ruin"):
            wide, deep = (v / 2 for v in row["size"])
            small_streets.ruin(builder, (spot[0] - wide, spot[1] - deep, spot[0] + wide, spot[1] + deep), HOUSE_STONE[k % 4] * 0.88, row["ridge"], 0.16, name, lod)
            continue
        look = {"eave": row["eave"], "ridge": row["ridge"], "along": row.get("along", "x"), "front": tuple(row.get("front", (0, 1))), "door": 0.5 + rng.uniform(-0.12, 0.12),
                "wall": HOUSE_STONE[k % 4] * rng.uniform(0.95, 1.05), "roof": SLATE[(k * 3 + k // 4) % 4] * rng.uniform(0.92, 1.06), "wood": WOOD * 0.72, "glass": DARK * 0.8,
                "trim": CAP * 0.95, "chimneys": row.get("chimneys", 1), "patched": row.get("patched", 0.0)}
        small_masonry.stone_house(builder, spot, tuple(row["size"]), row.get("turn", 0.0), look, lod, name)


def add_landmarks(builder: MeshBuilder, town: dict, lod: int) -> None:
    x, z = point(town, centre(town["rooms"]["116184"]))
    small_masonry.round_tower(builder, x - 0.15, z, 3.7, 0.58, STONE, CAP, lod, "fornost-glade-tower", SLATE[0], 1.05)
    x, z = point(town, centre(town["rooms"]["3892"]))
    small_masonry.round_tower(builder, x, z, 1.95, 0.85, HOUSE_STONE[2], CAP, lod, "fornost-temple", SLATE[1], 1.0)
    if lod == 2:
        return
    x, z = point(town, centre(town["rooms"]["3890"]))
    count, radius = (10, 6)[lod], 0.28
    ring = [(math.cos(math.tau * k / count), math.sin(math.tau * k / count)) for k in range(count + 1)]
    for (c0, s0), (c1, s1) in pairwise(ring):
        small_streets.facing(builder, [(x + radius * c, y, z + radius * s) for c, s, y in ((c0, s0, 0.0), (c1, s1, 0.0), (c1, s1, 0.24), (c0, s0, 0.24))], STONE * 0.9, (c0 + c1, 0.0, s0 + s1))
        small_streets.facing(builder, [(x + r * c, 0.24, z + r * s) for c, s, r in ((c0, s0, radius), (c1, s1, radius), (c1, s1, radius * 0.6), (c0, s0, radius * 0.6))], CAP, small_streets.UP)
        small_streets.facing(builder, [(x, 0.12, z), (x + 0.62 * radius * c0, 0.12, z + 0.62 * radius * s0), (x + 0.62 * radius * c1, 0.12, z + 0.62 * radius * s1)], WATER * 0.7, small_streets.UP)
    frame = small_masonry.Frame(x, z, 0.0)
    for u in (-0.22, 0.22):
        frame.box(builder, (u - 0.025, 0.2, -0.025), (u + 0.025, 0.72, 0.025), WOOD * 0.8)
    for side in (-1, 1):
        frame.face(builder, [(-0.32, 0.66, side * 0.22), (0.32, 0.66, side * 0.22), (0.32, 0.86, 0.0), (-0.32, 0.86, 0.0)], SLATE[2], (0, 1, side))
    x, z = point(town, centre(town["rooms"]["116183"]))
    for k, (dx, dz) in enumerate(((-0.2, 0.16), (0.2, -0.3))):
        small_streets.tree(builder, x + dx, z + dz, 1.5 + 0.2 * k, LEAF * 0.8, WOOD * 0.7, f"glade-{k}", lod)
    gx, gz = point(town, centre(town["rooms"]["3877"]))
    arch = small_masonry.Frame(gx - 0.35, gz, 90.0)
    for side in (-1, 1):
        arch.box(builder, (side * 0.36 - 0.09, 0.0, -0.1), (side * 0.36 + 0.09, 0.8, 0.1), STONE * 0.86, CAP)
    arch.box(builder, (-0.45, 0.8, -0.11), (0.45, 1.0, 0.11), STONE * 0.95, CAP)


def build_lod(town: dict, lod: int) -> tuple[MeshBuilder, tuple[int, int]]:
    builder = MeshBuilder()
    add_ground(builder, town, lod)
    ground = len(builder.verts), len(builder.indices)
    if lod < 2:
        add_greenery(builder, town, lod)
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
             "designs": town["designs"], "space": SPACE, "houses": len(town["houses"]), "road_land": small_approach.marks(town["land"], APPROACH)}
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
