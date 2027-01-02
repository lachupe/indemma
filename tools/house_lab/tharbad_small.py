from __future__ import annotations

import argparse
import gzip
import hashlib
import itertools
import json
import math
import random
import sys
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import hand_layers
from bake.shared import channel, map_seed
from bake.sockets.curtain_walls import ring_edges
from tools.house_lab import small_ground, small_streets
from tools.house_lab import tharbad_river_bank as river
from tools.house_lab.bree_small import to_linear
from tools.house_lab.havens_small import MeshBuilder, anchor_val, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/house_parts/small_towns"
WORLD = ROOT / "data/world"
KIT = ROOT / "data/house_kit"
MAP = ROOT / "data/map"
PIECES = ROOT / "data/props/imported_pieces.json"
FRAME = "space:tharbad"
PIECE = "tharbad_small"
RING = ((-15, 16), (0, 16), (0, 28.94), (13, 28.94), (13, 31.4), (16.8, 31.4), (16.8, 0), (-15, 0))
SENTRY = (0, 20, 10, 28)
GATE_HALF = 2.0
GATE_BODY_HALF = 3.15
WALL_HEIGHT = 4.0
RING_DEPTH = 2.072
GATE_NORTH = 16.0
GATE_SOUTH = 0.0
STONE = np.array([0.49, 0.47, 0.43])
STONE_LIGHT = np.array([0.65, 0.62, 0.56])
DAMP = np.array([0.36, 0.39, 0.33])
ROOF = np.array([0.37, 0.38, 0.37])
WOOD = np.array([0.37, 0.28, 0.20])
DARK = np.array([0.20, 0.20, 0.19])
PAVING = np.array([0.52, 0.49, 0.43])
LOD_LIMITS = (19500, 4900, 300)
BLOCK_WASTE = 10.0
FAR_BLOCKS = 16
EAVE_WALL = 0.7
STREET_HEIGHT = .30
GROUND = 0.035
GROUND_STEP = (0.5, 1.0)
PATCH_CELL = (247.5, -172.5)
PATCH_NORTH = 16.0
TRODDEN = np.array([0.41, 0.36, 0.26])
MUD = np.array([0.31, 0.27, 0.20])
WALLS = (np.array([0.55, 0.53, 0.48]), np.array([0.49, 0.47, 0.43]), np.array([0.66, 0.60, 0.50]), np.array([0.60, 0.55, 0.45]))
ROOFS = (np.array([0.35, 0.37, 0.38]), np.array([0.35, 0.37, 0.38]), np.array([0.38, 0.40, 0.31]), np.array([0.47, 0.34, 0.27]))
MAIN_HALF = 0.43
ALLEY_HALF = 0.3
ALLEYS = (((1.3, 11.4), (1.3, 13.5)), ((1.3, 13.5), (8.6, 13.5)), ((7.3, 12.5), (7.3, 13.5)), ((2.7, 13.5), (2.7, 19.2)),
          ((-8.0, 11.4), (-12.5, 11.4)), ((-12.5, 11.4), (-12.5, 3.0)), ((1.3, 3.8), (-2.1, 3.8)),
          ((8.0, 3.8), (14.2, 3.8)), ((7.3, 3.8), (7.3, 5.65)), ((14.2, 3.8), (14.2, 7.2)))
GALLOWS = (9.0, 4.35, 9.9, 5.05)
FAR_GROUND = ((-12.9, 11.1, 9.0, 13.9), (-3.0, 2.1, 14.7, 5.4), (-12.9, 2.1, -9.8, 11.1))
QUAY_OFF, QUAY_WIDE, QUAY_HIGH = 0.34, 0.3, 0.2
SENTRIES = ((-13.25, 14.25), (14.9, 29.5))


def gem_row() -> dict:
    return next(row for row in hand_layers.gems() if row["id"] == "gem.tharbad")


def adjoining_lot(x, y, width, depth, side, inset_m=0, depth_m=16):
    dx, dy = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}[side]
    if (depth if dx else width) != 1:
        raise ValueError(f"street plot needs a full frontage on {side}")
    if not 0 <= 2 * inset_m < min(16, depth_m):
        raise ValueError(f"invalid plot inset {inset_m} or depth {depth_m}")
    w, h = (depth_m / 16, 1) if dx else (1, depth_m / 16)
    west = x + (width if dx > 0 else dx * w)
    south = y + (depth if dy > 0 else dy * h)
    inset = inset_m / 16
    return [west + inset, south + inset, west + w - inset, south + h - inset]


def street_buildings(rooms: dict) -> list[dict]:
    plots = json.loads((KIT / "street_plots.json").read_text())
    designs = json.loads((KIT / "ring_houses.json").read_text())
    seed = {room.key: room for room in map_seed.read_cached(MAP).rooms}
    buildings = []
    for key, plot in sorted(plots.items()):
        if plot["frame"] != FRAME:
            continue
        owner = seed[key]
        rid = str(owner.id)
        x, y, width, depth, level, height, *_ = rooms[rid]
        side = plot["side"]
        if (level, height) != (0, 0) or any(exit.dir == side and exit.to for exit in owner.exits):
            raise ValueError(f"street plot on ineligible room {key}")
        rect = adjoining_lot(x, y, width, depth, side, plot.get("inset_m", 0), plot.get("depth_m", 16))
        for room in rooms.values():
            rx, ry, rw, rd, level = room[:5]
            if -1 <= level <= 2 and gap(rect, (rx, ry, rx + rw, ry + rd)):
                raise ValueError(f"occupied street plot {key}")
        design = designs[plot["design"]]
        placements = design["placements"]
        gables = [p for p in placements if p["part"] == "gable"]
        gable = gables[0]
        roof = next(p for p in placements if p["part"] == "roof_plane")
        eave = gable["origin"][1] - gable["size"][1] / 2
        ridge = gable["origin"][1] + gable["size"][1] / 2
        exterior = {"wall": gable["colour"], "roof": roof["colour"], "eave": eave, "ridge": ridge,
                    "along_x": gables[0]["origin"][0] != gables[1]["origin"][0],
                    "windows": [p for p in placements if p["part"] in ("shutter", "blind_glass")]}
        buildings.append({"rooms": [rid], "rect": rect, "street_plot": key, "design": plot["design"], "exterior": exterior})
    return buildings


def river_buildings(rooms: dict) -> list[dict]:
    pieces = json.loads(PIECES.read_text())["pieces"]
    seed = {room.key: room for room in map_seed.read_cached(MAP).rooms}
    buildings = []
    for row in hand_layers.gems():
        piece = row.get("piece", "")
        if piece not in ("tharbad_river_wide_front", "tharbad_river_narrow_front"):
            continue
        rid = str(seed[next(iter(row["rooms"]))].id)
        x, _, width, *_ = rooms[rid]
        buildings.append({"key": row["id"], "room": rid, "span": [x, x + width],
                          "at": row["at"], "width": pieces[piece]["width"],
                          "broad": piece == "tharbad_river_wide_front"})
    return buildings


def read_town(world: Path) -> dict:
    with gzip.open(world / "edges.json.gz", "rt") as stream:
        data = json.load(stream)
    rooms = data["frames"][FRAME]["rooms"]
    visible = {rid: row[:6] for rid, row in rooms.items() if row[4] == 0 and row[5] == 0 and row[8] == "roofed"}
    plots = [sorted(set(row["rooms"]) & visible.keys()) for row in data["plots"] if set(row["rooms"]) & visible.keys()]
    grouped = {rid for row in plots for rid in row}
    groups = sorted(plots + [[rid] for rid in visible if rid not in grouped])
    buildings = []
    for group in groups:
        rects = [visible[rid] for rid in group]
        x0, y0 = min(r[0] for r in rects), min(r[1] for r in rects)
        x1, y1 = max(r[0] + r[2] for r in rects), max(r[1] + r[3] for r in rects)
        buildings.append({"rooms": group, "rect": [x0, y0, x1, y1]})
    bridges = {rid: rooms[rid][:4] for rid in ("11530", "11526")}
    yard = rooms["11509"][:4]
    buildings.append({"rooms": ["11567"], "rect": [yard[0], yard[1] + yard[3], yard[0] + yard[2], yard[1] + 2 * yard[3]]})
    buildings.extend(street_buildings(rooms))
    return {"buildings": buildings, "bridges": bridges, "river_buildings": river_buildings(rooms)}


def fingerprint(town: dict, gem: dict, patch: np.ndarray) -> str:
    source = Path(__file__).read_bytes().replace(b"\r\n", b"\n")
    payload = json.dumps({"town": town, "waterway": gem["waterway"], "exits": gem["exits"], "size": gem["size"]}, sort_keys=True).encode()
    parts = b"".join(Path(module.__file__).read_bytes().replace(b"\r\n", b"\n") for module in (river, small_ground, small_streets))
    return hashlib.sha256(source + parts + payload + patch.tobytes()).hexdigest()


def gap(a, b) -> bool:
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


def uncovered(rect, placed) -> list[tuple[float, ...]]:
    held = [rect]
    for other in placed:
        free = []
        for current in held:
            if not gap(current, other):
                free.append(current)
                continue
            x0, y0, x1, y1 = current
            a, b = max(x0, other[0]), max(y0, other[1])
            c, d = min(x1, other[2]), min(y1, other[3])
            candidates = ((x0, y0, a, y1), (c, y0, x1, y1), (a, y0, c, b), (a, d, c, y1))
            free.extend(piece for piece in candidates if piece[0] < piece[2] and piece[1] < piece[3])
        held = free
    return held


def on_water(waterway: dict, rect: tuple[float, ...], margin: float = 0.0) -> bool:
    x0, y0, x1, y1 = rect
    east, north = np.meshgrid(np.linspace(x0, x1, 7), np.linspace(y0, y1, 7))
    return float(channel.nearest(waterway, east, north)[0].min()) <= waterway["width"] / 2 + margin


def gate_boxes(gem: dict) -> list[tuple[float, ...]]:
    boxes = []
    for entry in gem["exits"]:
        x = entry["at"]
        y = GATE_NORTH if entry["side"] == "N" else GATE_SOUTH
        boxes.append((x - 3.4, y - 3.1, x + 3.4, y + 3.1))
    return boxes


def bridge_boxes(town: dict, gem: dict) -> dict[str, tuple[float, ...]]:
    stone, wood = (town["bridges"][rid] for rid in ("11530", "11526"))
    delta = (wood[0] + wood[2] / 2) - (stone[0] + stone[2] / 2)
    bx = 1.3
    wx = bx + 2.0 * delta
    result = {}
    for rid, x, half in (("11530", bx, 1.55), ("11526", wx, 0.55)):
        path = gem["waterway"]["path"]
        crossings = [a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0])
                     for a, b in itertools.pairwise(path) if min(a[0], b[0]) < x < max(a[0], b[0])]
        y = min(crossings, key=lambda n: abs(n - 8.1))
        depth = gem["waterway"]["width"] / 2 + 0.8
        result[rid] = (x - half, y - depth, x + half, y + depth)
    return result


def main_lines(town: dict, gem: dict) -> list[tuple]:
    stone = bridge_boxes(town, gem)["11530"]
    mid = (stone[0] + stone[2]) / 2
    north, south = (entry["at"] for entry in gem["exits"])
    routes = (((north, 13.2), (north, 11.4), (mid, 11.4), (mid, stone[3])),
              ((south, 2.7), (south, 3.8), (mid, 3.8), (mid, stone[1])))
    return [leg for route in routes for leg in itertools.pairwise(route)]


def roads(town: dict, gem: dict) -> list[tuple[float, ...]]:
    rects = [(min(a[0], b[0]) - width, min(a[1], b[1]) - width, max(a[0], b[0]) + width, max(a[1], b[1]) + width)
             for width, lines in ((MAIN_HALF, main_lines(town, gem)), (ALLEY_HALF, ALLEYS)) for a, b in lines]
    boxes = list(bridge_boxes(town, gem).values())
    strips = []
    for rect in rects:
        strips.extend(uncovered(rect, strips + boxes))
    return strips



def bank_edge(waterway: dict, east: float, sign: int, margin: float) -> float:
    crossings = [a[1] + (b[1] - a[1]) * (east - a[0]) / (b[0] - a[0])
                 for a, b in itertools.pairwise(waterway["path"]) if min(a[0], b[0]) <= east <= max(a[0], b[0]) and a[0] != b[0]]
    y = min(crossings, key=lambda n: abs(n - 8.1))
    low, high = 0.0, waterway["width"]
    for _ in range(24):
        mid = (low + high) / 2
        if channel.nearest(waterway, east, y + sign * mid)[0] < waterway["width"] / 2 + margin:
            low = mid
        else:
            high = mid
    return y + sign * high


def river_plans(town: dict, gem: dict) -> list[dict]:
    bridges = bridge_boxes(town, gem)
    stone, wood = bridges["11530"], bridges["11526"]
    mx = town["bridges"]["11530"][0] + town["bridges"]["11530"][2] / 2
    bridge_x = (stone[0] + stone[2]) / 2
    plans = []
    for building in town["river_buildings"]:
        left, right = building["span"]
        lo = max(stone[2] + .1, bridge_x + (left - mx) * 2.0 + .07)
        hi = min(wood[0] - .1, bridge_x + (right - mx) * 2.0 - .07)
        centre = (lo + hi) / 2 + building["at"][0] / 16 * (hi - lo)
        half = building["width"] / 32 * (hi - lo) - .025
        x0, x1 = centre - half, centre + half
        sign = 1 if building["at"][1] > 0 else -1
        front = tuple(bank_edge(gem["waterway"], x, sign, .09) for x in (x0, x1))
        back = tuple(y + sign * .14 for y in front)
        rect = (x0, min(*front, *back), x1, max(*front, *back))
        plans.append({**building, "front": front, "back": back, "box": rect, "north": sign > 0})
    return plans


def house_plans(town: dict, gem: dict) -> list[dict]:
    waterway = gem["waterway"]
    bridges = bridge_boxes(town, gem)
    main = town["bridges"]["11530"]
    mx, my = main[0] + main[2] / 2, main[1] + main[3] / 2
    reserved = gate_boxes(gem) + list(bridges.values()) + roads(town, gem) + [GALLOWS]
    bank_boxes = [b["box"] for b in river_plans(town, gem)]
    plans = []
    ordered = sorted(town["buildings"], key=lambda b: (b["rooms"] != ["11491"], b["rooms"] != ["11567"], "street_plot" not in b, b["rect"], b["rooms"]))
    for building in ordered:
        x0, y0, x1, y1 = building["rect"]
        x, y = (x0 + x1) / 2, (y0 + y1) / 2
        north = y >= my
        tower = "11491" in building["rooms"]
        mansion = "11567" in building["rooms"]
        width, depth = (x1 - x0) * 1.45, (y1 - y0) * 0.96
        target = (1.3 + (x - mx) * 2.25, 11.25 + (y - my) * 0.63 if north else 4.9 + (y - my) * 0.48)
        if tower:
            target, width, depth = (5.2, 14.95), 1.9, 1.9
        if mansion:
            width, depth = 2.6, 1.8
        candidates = sorted(((cx, cy) for cx in np.arange(-12, 14.1, .25)
                             for cy in np.arange(7.5, 17.0, .25))
                            if north else ((cx, cy) for cx in np.arange(-12, 14.1, .25)
                                          for cy in np.arange(2.4, 8.6, .25)),
                            key=lambda p: (p[0] - target[0]) ** 2 + 2.0 * (p[1] - target[1]) ** 2)
        for cx, cy in [target, *candidates]:
            rect = (cx - width / 2, cy - depth / 2, cx + width / 2, cy + depth / 2)
            if rect[0] < -12.8 or rect[1] < 2.25 or rect[2] > 14.5 or rect[3] > (17.2 if rect[0] > 2.2 else 13.90):
                continue
            padded = small_streets.grown(rect, .09)
            bank_pad = (rect[0] - .025, rect[1] - .025, rect[2] + .025, rect[3] + .025)
            if on_water(waterway, padded) or any(gap(padded, taken) for taken in reserved) or any(gap(bank_pad, bank) for bank in bank_boxes):
                continue
            plans.append({**building, "box": rect, "tower": tower, "mansion": mansion})
            reserved.append(padded)
            break
        else:
            raise ValueError(f"no dry building site for {building['rooms']}")
    return plans


def box(mesh: MeshBuilder, rect, low: float, top: float, colour, cap=None) -> None:
    x0, y0, x1, y1 = rect
    mesh.add_box(x0, low, -y1, x1, top, -y0, colour, cap)


def banded_box(mesh: MeshBuilder, rect, low: float, bands: list, cap=None) -> None:
    x0, y0, x1, y1 = rect
    boundary = ((x0, -y1), (x0, -y0), (x1, -y0), (x1, -y1))
    for top, shade in bands:
        for (a, b), (c, d) in zip(boundary, boundary[1:] + boundary[:1], strict=True):
            mesh.add_fan([np.array([a, low, b]), np.array([c, low, d]),
                          np.array([c, top, d]), np.array([a, top, b])], shade)
        low = top
    if cap is not None:
        mesh.add_fan([np.array([x, low, z]) for x, z in boundary], cap)


def buried(rect, top: float, solids: list, own: int) -> bool:
    x0, y0, x1, y1 = rect
    return any(i != own and high >= top - 1e-6 and a <= x0 + 1e-6 and b <= y0 + 1e-6 and c >= x1 - 1e-6 and d >= y1 - 1e-6
               for i, ((a, b, c, d), high, _, _) in enumerate(solids))


def joined(walls: list) -> list:
    lines = {}
    for axis, line, low, high, turn, top, shade in walls:
        lines.setdefault((axis, round(float(line), 6), turn, round(float(top), 6), tuple(np.round(shade, 6))), []).append((low, high, line, top, shade))
    result = []
    for (axis, _, turn, _, _), parts in lines.items():
        parts.sort(key=lambda part: part[0])
        start, end, line, top, shade = parts[0]
        for low, high, *_ in parts[1:]:
            if low > end + 1e-6:
                result.append((axis, line, start, end, turn, top, shade))
                start, end = low, high
            end = max(end, high)
        result.append((axis, line, start, end, turn, top, shade))
    return result


def add_solids(mesh: MeshBuilder, solids: list) -> None:
    out = .001
    walls, caps = [], []
    for own, ((x0, y0, x1, y1), top, shade, cap) in enumerate(solids):
        sides = ((0, x0, y0, y1, -1, (x0 - out, y0, x0 - out, y1)), (1, y0, x0, x1, -1, (x0, y0 - out, x1, y0 - out)),
                 (0, x1, y0, y1, 1, (x1 + out, y0, x1 + out, y1)), (1, y1, x0, x1, 1, (x0, y1 + out, x1, y1 + out)))
        for axis, line, low, high, turn, beyond in sides:
            if not buried(beyond, top, solids, own):
                walls.append((axis, line, low, high, turn, top, shade))
        if not buried((x0, y0, x1, y1), top + out, solids, own):
            caps.append(([np.array([x, top, z]) for x, z in ((x0, -y1), (x0, -y0), (x1, -y0), (x1, -y1))], cap))
    for axis, line, low, high, turn, top, shade in joined(walls):
        ends = ((line, -high), (line, -low)) if axis == 0 else ((low, -line), (high, -line))
        (a, b), (c, d) = ends if turn < 0 else ends[::-1]
        mesh.add_fan([np.array([a, 0.0, b]), np.array([c, 0.0, d]), np.array([c, top, d]), np.array([a, top, b])], shade)
    for corners, cap in caps:
        mesh.add_fan(corners, cap)


def joint(rects) -> tuple[float, ...]:
    return (min(r[0] for r in rects), min(r[1] for r in rects), max(r[2] for r in rects), max(r[3] for r in rects))


def area(rect) -> float:
    return (rect[2] - rect[0]) * (rect[3] - rect[1])


def facade(plan: dict) -> tuple:
    return tuple(plan["exterior"][part] for part in ("wall", "roof", "eave", "ridge", "along_x"))


def house_blocks(plans: list[dict], town: dict, gem: dict) -> list[list[dict]]:
    blocks = [[plan] for plan in plans if not plan["tower"]]
    apart = [tuple(plan["box"]) for plan in plans if plan["tower"]]
    apart += roads(town, gem) + gate_boxes(gem) + list(bridge_boxes(town, gem).values())
    facades = {}
    for plan in sorted(plans, key=lambda p: area(p["box"]), reverse=True):
        if "exterior" in plan:
            facades.setdefault(facade(plan), plan)

    def landmark(plan):
        return plan["mansion"] or ("exterior" in plan and facades[facade(plan)] is plan)

    while len(blocks) > FAR_BLOCKS:
        options = []
        bounds = [joint([p["box"] for p in block]) for block in blocks]
        for i, j in itertools.combinations(range(len(blocks)), 2):
            pair = blocks[i] + blocks[j]
            if sum(map(landmark, pair)) > 1:
                continue
            whole = joint([bounds[i], bounds[j]])
            waste = area(whole) - sum(area(p["box"]) for p in pair)
            others = apart + [rect for k, rect in enumerate(bounds) if k not in (i, j)]
            if waste <= BLOCK_WASTE and not any(gap(whole, other) for other in others) and not on_water(gem["waterway"], whole):
                options.append((waste, i, j))
        if not options:
            break
        _, i, j = min(options)
        blocks[i] += blocks.pop(j)
    for block in blocks:
        block.sort(key=lambda p: (landmark(p), "exterior" in p, area(p["box"])), reverse=True)
    blocks.sort(key=lambda block: (landmark(block[0]), sum(area(p["box"]) for p in block)), reverse=True)
    return blocks


def far_houses(plans: list[dict], town: dict, gem: dict) -> list[dict]:
    houses = []
    for block in house_blocks(plans, town, gem):
        rect = joint([p["box"] for p in block])
        along_x = rect[2] - rect[0] >= rect[3] - rect[1]
        if "exterior" in block[0]:
            look = block[0]["exterior"]
            ridge, wall, roof = look["ridge"] * STREET_HEIGHT, srgb_hex(look["wall"]), srgb_hex(look["roof"])
            along_x = look["along_x"] if len(block) == 1 else along_x
        else:
            weights = [area(plan["box"]) for plan in block]
            ridge = float(np.average([house_heights(plan)[1] for plan in block], weights=weights))
            wall, roof = (np.average([house_tones(plan)[i] for plan in block], axis=0, weights=weights) for i in (0, 1))
        houses.append({"rect": rect, "ridge": ridge, "wall": wall, "roof": roof, "along_x": along_x,
                       "ridged": not any(plan["mansion"] for plan in block)})
    return houses


def far_solids(plans: list[dict], houses: list[dict], gem: dict) -> list:
    solids = []
    for horizontal, start, end, low, high in wall_intervals(gem):
        solids.append(((start, low, end, high) if horizontal else (low, start, high, end), WALL_HEIGHT, STONE, STONE_LIGHT))
    for x, y in SENTRIES:
        solids.append(((x - 1.5, y - 1.5, x + 1.5, y + 1.5), 6.0, STONE, STONE_LIGHT))
    for entry in gem["exits"]:
        solids.extend((rect, 5.6, STONE_LIGHT, STONE) for rect in gate_posts(entry))
    solids.extend((tuple(plan["box"]), 7.1, house_tones(plan)[0], STONE_LIGHT) for plan in plans if plan["tower"])
    solids.extend((house["rect"], house["ridge"], house["wall"], house["roof"]) for house in houses if not house["ridged"])
    return solids


def eave_tone(wall, roof) -> np.ndarray:
    light = EAVE_WALL * to_linear(np.asarray(wall)) + (1.0 - EAVE_WALL) * to_linear(np.asarray(roof))
    return np.where(light <= 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055)


def add_ridge(mesh: MeshBuilder, rect, ridge: float, wall, roof, along_x: bool) -> None:
    x0, y0, x1, y1 = rect
    start, end, left, right = (x0, x1, -y1, -y0) if along_x else (-y1, -y0, x0, x1)
    first, last = ([np.array([a, h, across] if along_x else [across, h, a])
                    for h, across in ((0.0, left), (0.0, right), (ridge, (left + right) / 2))] for a in (start, end))
    eave = eave_tone(wall, roof)
    for face, tones in ((first, [wall] * 3), (last[::-1], [wall] * 3), ([first[1], last[1], last[2], first[2]], [eave, eave, roof, roof]),
                        ([first[2], last[2], last[0], first[0]], [roof, roof, eave, eave])):
        corners = list(zip(face, tones, strict=True))[::1 if along_x else -1]
        for i in range(1, len(corners) - 1):
            (a, a_tone), (b, b_tone), (c, c_tone) = corners[0], corners[i], corners[i + 1]
            mesh.add_tri(a, b, c, a_tone, b_tone, c_tone)


def spans(lo: float, hi: float, cuts: list[tuple[float, float]]) -> list[tuple[float, float]]:
    result = []
    for a, b in sorted(cuts):
        if b <= lo or a >= hi:
            continue
        if a > lo:
            result.append((lo, a))
        lo = max(lo, b)
    if lo < hi:
        result.append((lo, hi))
    return result


def wall_intervals(gem: dict):
    gates = {entry["side"]: entry["at"] for entry in gem["exits"]}
    placed = []
    for side, signed_line, lo, hi, start, end in ring_edges(RING):
        horizontal = side in ("north", "south")
        axis, cross = (0, 1) if horizontal else (1, 0)
        line = signed_line if side in ("north", "east") else -signed_line
        lo += {"convex": 0.0 if horizontal else RING_DEPTH, "concave": -RING_DEPTH if horizontal else 0.0}[start]
        hi -= {"convex": 0.0 if horizontal else RING_DEPTH, "concave": -RING_DEPTH if horizontal else 0.0}[end]
        cuts = []
        for entry in gem["waterway"]["openings"]:
            w = entry["wall"]
            if side == entry["side"] and abs(line - w["at"][cross]) <= RING_DEPTH:
                cuts.append((w["at"][axis] - w["frame"], w["at"][axis] + w["frame"]))
        if horizontal and line in (GATE_NORTH, GATE_SOUTH):
            x = gates["N" if line == GATE_NORTH else "S"]
            cuts.append((x - GATE_BODY_HALF, x + GATE_BODY_HALF))
        if SENTRY[cross] <= line <= SENTRY[cross + 2]:
            cuts.append((SENTRY[axis], SENTRY[axis + 2]))
        inward = -RING_DEPTH if side in ("north", "east") else RING_DEPTH
        low, high = sorted((line, line + inward))
        for start, end in spans(lo, hi, cuts):
            if end - start <= .05:
                continue
            rect = (start, low, end, high) if horizontal else (low, start, high, end)
            for piece in uncovered(rect, placed):
                placed.append(piece)
                x0, y0, x1, y1 = piece
                yield (horizontal, x0, x1, y0, y1) if horizontal else (horizontal, y0, y1, x0, x1)


def add_ring(mesh: MeshBuilder, gem: dict, lod: int) -> None:
    for i, (horizontal, start, end, low, high) in enumerate(wall_intervals(gem)):
        rect = (start, low, end, high) if horizontal else (low, start, high, end)
        bands = [(.48, DAMP)]
        if lod == 0:
            for level in (.85, 1.7, 2.55, 3.4):
                bands.extend(((level, STONE), (level + .045, STONE * .84)))
        bands.append((WALL_HEIGHT, STONE))
        banded_box(mesh, rect, 0, bands, STONE_LIGHT)
        for k, x in enumerate(np.linspace(start + .35, end - .35, max(1, int((end - start) / 1.12)))):
            along = (max(start, x - .34), min(end, x + .34))
            if along[1] > along[0]:
                merlon = (along[0], high - .58, along[1], high) if horizontal else (high - .58, along[0], high, along[1])
                box(mesh, merlon, WALL_HEIGHT, WALL_HEIGHT + .48 + .12 * ((i + k) % 3), STONE_LIGHT)
    for x, y in SENTRIES:
        rect = (x - 1.5, y - 1.5, x + 1.5, y + 1.5)
        box(mesh, rect, 0, 6.0, STONE, STONE_LIGHT)
        box(mesh, (rect[0] - .12, rect[1] - .12, rect[2] + .12, rect[3] + .12), 5.2, 5.6, STONE_LIGHT)
        for xx in (x - 1.15, x + 1.15):
            for yy in (y - 1.15, y + 1.15):
                box(mesh, (xx - .38, yy - .38, xx + .38, yy + .38), 6.0, 6.5, STONE_LIGHT)


def land_leaves(mesh: MeshBuilder, entry: dict, lod: int) -> None:
    x = float(entry["at"])
    north = entry["side"] == "N"
    edge = GATE_NORTH if north else GATE_SOUTH
    y0, y1 = sorted((edge, edge + (-1.9 if north else 1.9)))
    for sign in (-1, 1):
        hinge = x + sign * (GATE_HALF - .02)
        if lod < 2:
            box(mesh, (hinge - .045, y0 + .015, hinge + .045, y1 - .015), .08, 2.0, WOOD)
            if lod == 0:
                for height in (.48, 1.52):
                    box(mesh, (hinge - .065, y0 + .04, hinge + .065, y1 - .04), height, height + .09, DARK)
        else:
            at0, at1 = (hinge, x + sign * GATE_HALF) if north else (x + sign * GATE_HALF, hinge)
            face = [np.array([at0, .08, -y0]), np.array([at1, .08, -y1]),
                    np.array([at1, 2.0, -y1]), np.array([at0, 2.0, -y0])]
            mesh.add_fan(face if sign < 0 else face[::-1], WOOD)


def river_gates(mesh: MeshBuilder, gem: dict, lod: int) -> None:
    for opening in gem["waterway"]["openings"]:
        wall = opening["wall"]
        x, y = wall["at"]
        half = wall["half"]
        east = opening["side"] == "east"
        inset = wall["depth"] / 2 + .25
        plane = x - inset if east else y + inset
        centre = y if east else x
        offsets = np.linspace(-half + .22, half - .22, 11 if lod == 0 else 7)
        tops = opening["crown"] - .35 - .7 * (offsets / half) ** 2
        if lod == 2:
            (a, b), (c, d) = [(plane, centre + offset) if east else (centre + offset, plane) for offset in offsets[[0, -1]]]
            top = float(tops.mean())
            face = [np.array([a, river.BED, -b]), np.array([c, river.BED, -d]), np.array([c, top, -d]), np.array([a, top, -b])]
            mesh.add_fan(face, srgb_hex(river.RUST))
            mesh.add_fan(face[::-1], srgb_hex(river.RUST))
            continue
        for offset, top in zip(offsets, tops, strict=True):
            at = centre + offset
            rect = (plane - .045, at - .045, plane + .045, at + .045) if east else (at - .045, plane - .045, at + .045, plane + .045)
            box(mesh, rect, river.BED, top, srgb_hex(river.RUST))
        rail = (plane - .07, centre - half + .2, plane + .07, centre + half - .2) if east else (centre - half + .2, plane - .07, centre + half - .2, plane + .07)
        for height in (.25, 1.2):
            box(mesh, rail, height, height + .07, srgb_hex(river.IRON))


def gate_depth(entry: dict) -> tuple[float, float]:
    return (12.9, 16.0) if entry["side"] == "N" else (0.0, 3.1)


def gate_posts(entry: dict) -> list[tuple[float, ...]]:
    x, (y0, y1) = float(entry["at"]), gate_depth(entry)
    pairs = (sorted((x + sign * GATE_HALF, x + sign * GATE_BODY_HALF)) for sign in (-1, 1))
    return [(a, y0, b, y1) for a, b in pairs]


def add_gate(mesh: MeshBuilder, entry: dict, lod: int) -> None:
    x, (y0, y1) = float(entry["at"]), gate_depth(entry)
    if lod < 2:
        for sign, rect in zip((-1, 1), gate_posts(entry), strict=True):
            a, _, b, _ = rect
            banded_box(mesh, rect, 0, [(4.75, STONE_LIGHT)])
            trim = (a - .09 if sign < 0 else a, y0 - .06, b if sign < 0 else b + .09, y1 + .06)
            box(mesh, trim, 4.75, 5.1, STONE)
            box(mesh, rect, 5.1, 5.6, STONE_LIGHT, STONE)
            box(mesh, (a + .10, y0 + .25, b - .10, y1 - .25), 5.6, 6.15, STONE_LIGHT)
    width = GATE_HALF
    if lod == 2:
        for y in (y0, y1):
            face = [np.array([x - width, 3.5, -y]), np.array([x + width, 3.5, -y]),
                    np.array([x + width, 5.1, -y]), np.array([x - width, 5.1, -y])]
            mesh.add_fan(face if y == y0 else face[::-1], STONE)
        mesh.add_fan([np.array([x - width, 5.1, -y0]), np.array([x + width, 5.1, -y0]),
                      np.array([x + width, 5.1, -y1]), np.array([x - width, 5.1, -y1])], STONE)
        return
    steps = 10 if lod == 0 else 6
    curve = [(x - width * math.cos(math.pi * k / steps), 2.05 + 1.65 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
    for (a, h0), (b, h1) in itertools.pairwise(curve):
        for y in (y0, y1):
            pts = [np.array([a, h0, -y]), np.array([b, h1, -y]), np.array([b, 5.1, -y]), np.array([a, 5.1, -y])]
            mesh.add_fan(pts if y == y0 else pts[::-1], STONE_LIGHT if int((a - x) * 4) % 2 else STONE)
        mesh.add_fan([np.array([a, h0, -y1]), np.array([b, h1, -y1]), np.array([b, h1, -y0]), np.array([a, h0, -y0])], DAMP)
    mesh.add_fan([np.array([x - width, 5.1, -y0]), np.array([x + width, 5.1, -y0]), np.array([x + width, 5.1, -y1]), np.array([x - width, 5.1, -y1])], STONE_LIGHT)


def gable(mesh: MeshBuilder, rect, eave: float, ridge: float, wall, roof, base: float, along_x: bool | None = None) -> None:
    x0, y0, x1, y1 = rect
    if along_x is None:
        along_x = x1 - x0 >= y1 - y0
    left, right = (-y1, -y0) if along_x else (x0, x1)
    start, end = (x0, x1) if along_x else (-y1, -y0)

    def point(a, h, across):
        return np.array([a, h, across] if along_x else [across, h, a])

    middle = (left + right) / 2
    sections = []
    for a in (start, end):
        sections.append([point(a, base, left), point(a, base, right), point(a, eave, right),
                         point(a, ridge, middle), point(a, eave, left)])
    first, last = sections
    faces = [(first, wall), (last[::-1], wall)]
    for i, colour in ((1, wall), (2, roof), (3, roof), (4, wall)):
        k = (i + 1) % 5
        faces.append(([first[i], last[i], last[k], first[k]], colour))
    for face, colour in faces:
        mesh.add_fan(face if along_x else face[::-1], colour)


def add_street_building(mesh: MeshBuilder, rect, exterior: dict) -> None:
    x0, y0, x1, y1 = rect
    height_scale = STREET_HEIGHT
    wall, roof = srgb_hex(exterior["wall"]), srgb_hex(exterior["roof"])
    gable(mesh, rect, exterior["eave"] * height_scale, exterior["ridge"] * height_scale,
          wall, roof, 0.0, exterior["along_x"])
    for window in exterior["windows"]:
        x, h, z = window["origin"]
        width, height, _ = window["size"]
        low, top = (h - height / 2) * height_scale, (h + height / 2) * height_scale
        east, north = (x0 + x1) / 2 + x / 16 * (x1 - x0), (y0 + y1) / 2 - z / 16 * (y1 - y0)
        east_wall = abs(x) > abs(z)
        if east_wall:
            half = width / 32 * (y1 - y0)
            boundary = x1 + .012 if x > 0 else x0 - .012
            face = (boundary, north - half, boundary, north + half)
        else:
            half = width / 32 * (x1 - x0)
            boundary = y0 - .012 if z > 0 else y1 + .012
            face = (east - half, boundary, east + half, boundary)
        a, b, c, d = face
        points = [np.array([a, low, -b]), np.array([c, low, -d]),
                  np.array([c, top, -d]), np.array([a, top, -b])]
        if (x < 0 if east_wall else z < 0):
            points.reverse()
        colour = srgb_hex(window["colour"]) if "colour" in window else DARK
        mesh.add_fan(points, colour)


def house_tones(building: dict) -> tuple:
    value = anchor_val(building["rooms"][0])
    return STONE * (.88 + .25 * value), ROOF * (.9 + .2 * value)


def house_heights(building: dict) -> tuple[float, float]:
    x0, y0, x1, y1 = building["box"]
    eave = 2.6 + anchor_val(building["rooms"][0]) * .5 + (.4 if building["mansion"] else 0)
    return eave, eave + .4 + min(x1 - x0, y1 - y0) * .52


def add_building(mesh: MeshBuilder, building: dict, ways: list, lod: int) -> None:
    rect = building["box"]
    if "exterior" in building:
        add_street_building(mesh, rect, building["exterior"])
        return
    x0, y0, x1, y1 = rect
    if building["tower"]:
        wall = house_tones(building)[0]
        box(mesh, rect, 0, 7.1, wall, STONE_LIGHT)
        box(mesh, (x0 - .12, y0 - .12, x1 + .12, y1 + .12), 6.5, 6.8, STONE_LIGHT)
        box(mesh, (x0, y0, x1, y0 + .32), 7.1, 7.8, wall)
        box(mesh, (x1 - .32, y0 + .32, x1, y1), 7.1, 7.55, wall)
        return
    eave, ridge = house_heights(building)
    look = house_look(building["rooms"][0], flat(rect))
    look.update(eave=eave, ridge=ridge, storeys=2, chimney=True)
    footprint = small_streets.grown(flat(rect), -.07)
    small_streets.stone_house(mesh, footprint, toward_road(rect, ways), look, 3.0, lod)


def add_river_building(mesh: MeshBuilder, building: dict, lod: int) -> None:
    x0, _, x1, _ = building["box"]
    depth = .14
    front, back = building["front"], building["back"]
    width = x1 - x0

    def point(u: float, h: float, v: float) -> np.ndarray:
        ratio = u / width
        north = np.interp(ratio, (0, 1), front) + v / depth * np.interp(ratio, (0, 1), np.subtract(back, front))
        return np.array([x0 + u, h, -north])

    def face(points, colour):
        mesh.add_fan([point(*p) for p in (points[::-1] if building["north"] else points)], srgb_hex(colour))

    def course(low_front, low_back, top_front, top_back, body, cap=None, left=0.0, right=width, near=0.0, far=depth):
        a, b = (left, low_front, near), (right, low_front, near)
        c, d = (right, low_back, far), (left, low_back, far)
        e, f = (left, top_front, near), (right, top_front, near)
        g, h = (right, top_back, far), (left, top_back, far)
        for corners in ((b, a, e, f), (a, d, h, e), (c, b, f, g), (d, c, g, h)):
            face(corners, body)
        if cap is not None:
            face((e, h, g, f), cap)

    height_scale = .24
    bed, bank_top = river.BED * height_scale, river.BANK_TOP * height_scale
    footing = 1.20 * height_scale
    eave = 3.00 * height_scale
    if lod == 0:
        courses = 5
        for i in range(courses):
            bottom = bed + (footing - bed) * i / courses
            top = bed + (footing - bed) * (i + 1) / courses
            course(bottom, bottom, top, top, river.ASHLAR[i])
    else:
        course(bed, bed, footing, footing, river.STONE)
    course(footing, footing, eave, bank_top - .035, river.PLASTER[0 if building["broad"] else 2])
    course(eave, bank_top - .035, eave + .025, bank_top, river.ROOF_EDGE, river.ROOF)

    def front_panel(lo, hi, bottom, top, colour, offset=-.008):
        face(((hi, bottom, offset), (lo, bottom, offset), (lo, top, offset), (hi, top, offset)), colour)

    for centre in (.24, .76):
        front_panel(width * (centre - .11), width * (centre + .11), .39, .61, river.TIMBER)
        if lod == 0:
            front_panel(width * (centre - .075), width * (centre + .075), .42, .58, "3e3931", -.012)
    for lo, hi in ((.02, .055), (.48, .52), (.945, .98)):
        front_panel(width * lo, width * hi, footing, eave, river.TIMBER)
    for fraction in ((.23, .73) if building["broad"] else (.60,)):
        centre = width * fraction
        pipe_half = min(.016, width * .04)
        course(.085, .085, .22, .22, river.IRON, river.RUST,
               centre - pipe_half, centre + pipe_half, -.10, 0.0)
        if lod == 0:
            course(.025, .025, .085, .085, river.RUST, river.SEWAGE,
                   centre - pipe_half * .7, centre + pipe_half * .7, -.10, -.065)


def add_bridge(mesh: MeshBuilder, rect, stone: bool, lod: int) -> None:
    x0, y0, x1, y1 = rect
    if not stone and lod < 2:
        box(mesh, rect, 0.0, .17, DAMP, MUD)
        count = (22, 12)[lod]
        step = (y1 - y0) / count
        for i in range(count):
            y = y0 + (i + .06) * step
            slip = .035 * math.sin(i * 3.8)
            left, right, end = x0 + .22 + slip, x1 - .22 + slip, y + step * .88
            box(mesh, (left, y, right, end), .165, .18, WOOD if i % 4 else DARK)
        return
    colour, top, deck = (STONE_LIGHT, .38, PAVING) if stone else (DAMP, .17, MUD)
    if lod == 2:
        for face, shade in ((((x0, 0.0, -y1), (x0, 0.0, -y0), (x0, top, -y0), (x0, top, -y1)), colour),
                            (((x1, 0.0, -y0), (x1, 0.0, -y1), (x1, top, -y1), (x1, top, -y0)), colour),
                            (((x0, top, -y1), (x0, top, -y0), (x1, top, -y0), (x1, top, -y1)), deck)):
            mesh.add_fan([np.array(point) for point in face], shade)
        return
    box(mesh, rect, 0.0, top, colour, deck)
    steps = (12, 8)[lod]
    half = (y1 - y0) / 2
    middle = (y0 + y1) / 2
    curve = [(middle - half * math.cos(math.pi * k / steps), -1.7 + 1.5 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
    for (a, h0), (b, h1) in itertools.pairwise(curve):
        for x in (x0, x1):
            face = [np.array([x, h0, -a]), np.array([x, h1, -b]), np.array([x, 0.0, -b]), np.array([x, 0.0, -a])]
            mesh.add_fan(face if x == x1 else face[::-1], colour)
        mesh.add_fan([np.array([x0, h0, -a]), np.array([x1, h0, -a]), np.array([x1, h1, -b]), np.array([x0, h1, -b])][::-1], DAMP)
    for x in (x0, x1 - .17):
        box(mesh, (x, y0, x + .17, y1), top, .86, colour)


def flat(rect) -> tuple[float, ...]:
    x0, y0, x1, y1 = rect
    return x0, -y1, x1, -y0


def dry(waterway: dict, x: float, y: float) -> float:
    return float(channel.nearest(waterway, x, y)[0]) - waterway["width"] / 2


def tone_at(town: dict, gem: dict, patch: np.ndarray, x: float, z: float) -> np.ndarray:
    land = small_ground.painted(patch, x, z + PATCH_NORTH)
    turn = small_ground.wander(1.05 * x, 1.05 * z)
    bank = dry(gem["waterway"], x, -z)
    ground = small_streets.mix(TRODDEN, land, 0.25 + 0.55 * small_streets.step(-0.4, 0.7, turn)) * (0.94 + 0.1 * small_streets.speck(x, z, 0.8))
    ground = small_streets.mix(ground, MUD, 0.8 * small_streets.step(2.2, 0.5, bank))
    way = min(small_streets.rect_way(flat(road), x, z) for road in roads(town, gem))
    stone = PAVING * (1.08 + 0.2 * small_streets.speck(x + 5.0, z, 0.52))
    stone = small_streets.mix(stone, MUD, 0.45 * small_streets.step(0.1, 0.9, turn))
    ground = small_streets.mix(ground, stone, small_streets.step(0.2, -0.14, way + 0.12 * turn))
    return np.clip(small_streets.mix(ground, land, small_streets.step(0.55, 0.3, bank)), 0.0, 1.0)


def add_ground(mesh: MeshBuilder, town: dict, gem: dict, patch: np.ndarray, lod: int) -> None:
    if lod == 2:
        for x0, y0, x1, y1 in FAR_GROUND:
            tone = np.mean([tone_at(town, gem, patch, x0 + (x1 - x0) * u, -(y0 + (y1 - y0) * v)) for u in np.linspace(0.05, 0.95, 9) for v in (0.2, 0.5, 0.8)], axis=0)
            mesh.add_fan([np.array(p) for p in ((x0, GROUND, -y0), (x1, GROUND, -y0), (x1, GROUND, -y1), (x0, GROUND, -y1))], tone)
        return
    outline = [(float(x), -float(y)) for x, y in RING]
    xs, zs = (np.array([spot[k] for spot in outline]) for k in (0, 1))
    apart = GROUND_STEP[lod]
    small_ground.lay(mesh, *(np.linspace(row.min(), row.max(), math.ceil(np.ptp(row) / apart) + 1) for row in (xs, zs)), lambda _x, _z: GROUND,
                     lambda x, z: min(small_streets.within(outline, x, z) - 0.1, dry(gem["waterway"], x, -z) - 0.3,
                                   max(SENTRY[0] - x, x - SENTRY[2], SENTRY[1] + z, -z - SENTRY[3])), lambda _x, _z: GROUND,
                     lambda x, z: tone_at(town, gem, patch, x, z))


def lots(town: dict, gem: dict) -> list[tuple]:
    outline = [(float(x), -float(y)) for x, y in RING]
    ways = roads(town, gem)
    held = [small_streets.grown(flat(plan["box"]), 0.06) for plan in house_plans(town, gem)]
    held += [small_streets.grown(flat(plan["box"]), 0.08) for plan in river_plans(town, gem)]
    held += [flat(rect) for rect in (*gate_boxes(gem), *bridge_boxes(town, gem).values(), *ways, GALLOWS, SENTRY)]

    def free(rect) -> bool:
        x0, z0, x1, z1 = rect
        spots = [(x, z) for x in (x0, (x0 + x1) / 2, x1) for z in (z0, (z0 + z1) / 2, z1)]
        return (all(small_streets.within(outline, x, z) > RING_DEPTH + 0.05 for x, z in spots) and not on_water(gem["waterway"], flat(rect), 0.45)
                and not any(small_streets.overlap(rect, other) for other in held))

    def size(rng, _index: int) -> tuple[float, float, float]:
        return rng.uniform(0.8, 1.25), rng.uniform(0.8, 1.2), rng.choice((0.04, 0.04, 0.16, 0.5))

    found = []
    for half, lines in ((MAIN_HALF, main_lines(town, gem)), (ALLEY_HALF, ALLEYS)):
        turned = [((a[0], -a[1]), (b[0], -b[1])) for a, b in lines]
        rows = small_streets.rows_along(turned, half + 0.05, free, size, f"tharbad-{half}", 0.2)
        found += [(rect, toward) for rect, toward, _ in rows]
        held += [rect for rect, _, _ in rows]
    return found


def house_look(value, rect, storeys_from: float = 2.0) -> dict:
    rng = random.Random(f"tharbad-{value}")
    x0, z0, x1, z1 = rect
    eave = rng.uniform(1.5, 2.6)
    return {"base": 0.2, "eave": eave, "ridge": eave + min(x1 - x0, z1 - z0) * rng.uniform(0.5, 0.72), "wall": rng.choice(WALLS) * rng.uniform(0.86, 1.08),
            "roof": rng.choice(ROOFS) * rng.uniform(0.88, 1.1), "trim": STONE_LIGHT, "wood": WOOD * 0.8, "glass": DARK, "along_x": x1 - x0 > z1 - z0,
            "storeys": 2 if eave > storeys_from else 1, "door": rng.uniform(0.36, 0.64), "chimney": rng.random() < 0.55, "flat": False}


def add_lots(mesh: MeshBuilder, town: dict, gem: dict, lod: int) -> None:
    rng = random.Random("tharbad-decay")
    for at, (rect, toward) in enumerate(lots(town, gem)):
        if rng.random() < 0.17:
            small_streets.ruin(mesh, small_streets.grown(rect, -0.08), STONE, rng.uniform(1.0, 2.0), 0.15, f"tharbad-{at}", lod)
        else:
            small_streets.stone_house(mesh, rect, toward, house_look(at, rect), 3.0, lod)


def add_quays(mesh: MeshBuilder, town: dict, gem: dict, lod: int) -> None:
    waterway = gem["waterway"]
    outline = [(float(x), float(y)) for x, y in RING]
    held = [small_streets.grown(rect, 0.12) for rect in (*bridge_boxes(town, gem).values(), *(plan["box"] for plan in river_plans(town, gem)))]
    apart = (0.6, 1.8)[lod]
    for side in (-1.0, 1.0):
        run = []
        for a, b in itertools.pairwise(np.asarray(waterway["path"], float)):
            along = (b - a) / np.linalg.norm(b - a)
            out = np.array([-along[1], along[0]]) * side
            for s in np.linspace(0.0, 1.0, max(2, round(float(np.linalg.norm(b - a)) / apart) + 1)):
                spot = a + (b - a) * s + out * (waterway["width"] / 2 + QUAY_OFF)
                good = (dry(waterway, *spot) > QUAY_OFF - 0.02 and small_streets.within(outline, *spot) > RING_DEPTH
                        and not any(r[0] < spot[0] < r[2] and r[1] < spot[1] < r[3] for r in held))
                run.append((spot, out, along) if good else None)
        for one, two in itertools.pairwise(run):
            if one is None or two is None or not 0.05 < math.dist(one[0], two[0]) < apart * 1.6:
                continue
            (p, out_p, along), (q, out_q, _) = one, two
            if (q - p) @ along < 0.05:
                continue
            near = [np.array([at[0], 0.0, -at[1]]) for at in (p, q)]
            far = [np.array([at[0], 0.0, -at[1]]) for at in (p + out_p * QUAY_WIDE, q + out_q * QUAY_WIDE)]
            high = np.array([0.0, QUAY_HIGH, 0.0])
            away = np.array([out_p[0], 0.0, -out_p[1]])
            small_streets.facing(mesh, [near[0] + high, near[1] + high, far[1] + high, far[0] + high], STONE_LIGHT * 0.92, small_streets.UP)
            small_streets.facing(mesh, [near[0], near[1], near[1] + high, near[0] + high], DAMP, -away)
            small_streets.facing(mesh, [far[0], far[1], far[1] + high, far[0] + high], STONE, away)


def add_street_life(mesh: MeshBuilder, town: dict, gem: dict, lod: int) -> None:
    if lod > 0:
        return
    rng = random.Random("tharbad-rubbish")
    for x0, y0, x1, y1 in roads(town, gem):
        wide = x1 - x0 > y1 - y0
        for _ in range(round(max(x1 - x0, y1 - y0) / 2.4)):
            edge = rng.choice((0.08, 0.92))
            x, y = (rng.uniform(x0, x1), y0 + (y1 - y0) * edge) if wide else (x0 + (x1 - x0) * edge, rng.uniform(y0, y1))
            small_streets.rubble(mesh, x, -y, 0.16, 0.2, rng.choice((MUD, STONE, WOOD)), rng, 3)
    x0, y0, x1, y1 = GALLOWS
    y = (y0 + y1) / 2
    box(mesh, (x0 + 0.05, y - 0.25, x1 - 0.05, y + 0.25), 0.0, 0.32, WOOD, WOOD * 1.2)
    box(mesh, (x0 + 0.1, y - 0.05, x0 + 0.2, y + 0.05), 0.32, 1.9, WOOD)
    box(mesh, (x0 + 0.1, y - 0.04, x1 - 0.15, y + 0.04), 1.9, 2.0, WOOD)
    box(mesh, (x1 - 0.3, y - 0.015, x1 - 0.27, y + 0.015), 1.35, 1.9, MUD)


def toward_road(rect, ways: list) -> tuple[int, int]:
    x0, y0, x1, y1 = rect
    spots = {(1, 0): (x1, (y0 + y1) / 2), (-1, 0): (x0, (y0 + y1) / 2), (0, 1): ((x0 + x1) / 2, y0), (0, -1): ((x0 + x1) / 2, y1)}
    return min(spots, key=lambda way: min(small_streets.rect_way(road, *spots[way]) for road in ways))


def build_lod(town: dict, gem: dict, patch: np.ndarray, lod: int) -> tuple[MeshBuilder, tuple[int, int]]:
    mesh = MeshBuilder()
    add_ground(mesh, town, gem, patch, lod)
    ground = len(mesh.verts), len(mesh.indices)
    if lod == 2:
        plans = house_plans(town, gem)
        houses = far_houses(plans, town, gem)
        add_solids(mesh, far_solids(plans, houses, gem))
        for house in houses:
            if house["ridged"]:
                add_ridge(mesh, house["rect"], house["ridge"], house["wall"], house["roof"], house["along_x"])
    else:
        add_ring(mesh, gem, lod)
    for entry in gem["exits"]:
        add_gate(mesh, entry, lod)
        land_leaves(mesh, entry, lod)
    river_gates(mesh, gem, lod)
    if lod < 2:
        ways = roads(town, gem)
        for house in house_plans(town, gem):
            add_building(mesh, house, ways, lod)
        add_lots(mesh, town, gem, lod)
        add_quays(mesh, town, gem, lod)
        add_street_life(mesh, town, gem, lod)
    if lod < 2:
        for building in river_plans(town, gem):
            add_river_building(mesh, building, lod)
    for rid, rect in bridge_boxes(town, gem).items():
        add_bridge(mesh, rect, rid == "11530", lod)
    return mesh, ground


def targets(out: Path):
    return [out / f"tharbad{suffix}.glb" for suffix in ("", "_LOD1", "_LOD2")]


def check_existing(out: Path = OUT, world: Path = WORLD) -> bool:
    expected = fingerprint(read_town(world), gem_row(), small_ground.painted_patch(world, PATCH_CELL))
    for path in targets(out):
        if not path.exists():
            return False
        doc = small_ground.read_glb(path.read_bytes())[0]
        if doc["asset"]["extras"]["fingerprint"] != expected:
            return False
    return True


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--world", type=Path, default=WORLD)
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        return 0 if check_existing(args.out, args.world) else 1
    town, gem = read_town(args.world), gem_row()
    patch = small_ground.painted_patch(args.world, PATCH_CELL)
    extra = {"fingerprint": fingerprint(town, gem, patch), "building_rooms": [b["rooms"] for b in town["buildings"]], "bridge_rooms": list(town["bridges"]),
             "street_plots": {b["street_plot"]: b["design"] for b in town["buildings"] if "street_plot" in b}}
    for lod, path in enumerate(targets(args.out)):
        mesh, ground = build_lod(town, gem, patch, lod)
        raw, stats = small_ground.glb_bytes(path.stem, "TharbadStone", "indemma-tharbad-small", mesh, ground,
                                            {**extra, "river_buildings": [b["key"] for b in town["river_buildings"]] if lod < 2 else []})
        path.write_bytes(raw)
        print(path.name, stats)
        if stats["tris"] > LOD_LIMITS[lod]:
            raise ValueError(f"{path.name} exceeds triangle budget {LOD_LIMITS[lod]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
