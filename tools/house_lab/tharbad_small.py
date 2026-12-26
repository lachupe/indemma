from __future__ import annotations

import argparse
import gzip
import hashlib
import itertools
import json
import math
from pathlib import Path

import numpy as np

from bake.shared import channel
from bake.sockets.curtain_walls import ring_edges
from tools.blender import glb_share_picture
from tools.house_lab.havens_small import MeshBuilder, anchor_val

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/house_parts/small_towns"
WORLD = ROOT / "data/world"
GEMS = ROOT / "data/overlays/gems_hand.json"
FRAME = "space:tharbad"
PIECE = "tharbad_small"
RING = ((-15, 16), (0, 16), (0, 28.94), (13, 28.94), (13, 31.4), (16.8, 31.4), (16.8, 0), (-15, 0))
SENTRY = (0, 20, 10, 28)
GATE_HALF = 2.0
GATE_BODY_HALF = 3.15
WALL_HEIGHT = 4.0
WALL_DEPTH = 2.072
GATE_NORTH = 16.0
GATE_SOUTH = 0.0
STONE = np.array([0.49, 0.47, 0.43])
STONE_LIGHT = np.array([0.65, 0.62, 0.56])
DAMP = np.array([0.36, 0.39, 0.33])
ROOF = np.array([0.37, 0.38, 0.37])
WOOD = np.array([0.37, 0.28, 0.20])
DARK = np.array([0.20, 0.20, 0.19])
PAVING = np.array([0.52, 0.49, 0.43])
LOD_LIMITS = (19500, 4900, 440)


def gem_row() -> dict:
    return next(row for row in json.loads(GEMS.read_text())["gems"] if row["id"] == "gem.tharbad")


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
    return {"buildings": buildings, "bridges": bridges}


def fingerprint(town: dict, gem: dict) -> str:
    source = Path(__file__).read_bytes().replace(b"\r\n", b"\n")
    payload = json.dumps({"town": town, "waterway": gem["waterway"], "exits": gem["exits"], "size": gem["size"]}, sort_keys=True).encode()
    return hashlib.sha256(source + payload).hexdigest()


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


def roads(town: dict, gem: dict) -> list[tuple[float, ...]]:
    stone = bridge_boxes(town, gem)["11530"]
    mid = (stone[0] + stone[2]) / 2
    north, south = (entry["at"] for entry in gem["exits"])
    routes = (((north, 13.2), (north, 11.4), (mid, 11.4), (mid, stone[3])),
              ((south, 2.7), (south, 3.8), (mid, 3.8), (mid, stone[1])))
    width = .43
    rects = [(min(a[0], b[0]) - width, min(a[1], b[1]) - width, max(a[0], b[0]) + width, max(a[1], b[1]) + width)
             for route in routes for a, b in itertools.pairwise(route)]
    strips = []
    for rect in rects:
        strips.extend(uncovered(rect, strips))
    return strips



def house_plans(town: dict, gem: dict) -> list[dict]:
    waterway = gem["waterway"]
    bridges = bridge_boxes(town, gem)
    main = town["bridges"]["11530"]
    mx, my = main[0] + main[2] / 2, main[1] + main[3] / 2
    reserved = gate_boxes(gem) + list(bridges.values()) + roads(town, gem)
    plans = []
    ordered = sorted(town["buildings"], key=lambda b: (b["rooms"] != ["11491"], b["rooms"] != ["11567"], b["rooms"]))
    for building in ordered:
        x0, y0, x1, y1 = building["rect"]
        x, y = (x0 + x1) / 2, (y0 + y1) / 2
        north = y >= my
        tower = "11491" in building["rooms"]
        mansion = "11567" in building["rooms"]
        width, depth = (x1 - x0) * 1.65, (y1 - y0) * 1.03
        target = (1.3 + (x - mx) * 2.25, 11.25 + (y - my) * 0.63 if north else 4.9 + (y - my) * 0.48)
        if tower:
            target, width, depth = (5.8, 13.5), 1.9, 1.9
        if mansion:
            width, depth = 2.6, 1.8
        candidates = sorted(((cx, cy) for cx in np.arange(-12, 14.1, .5)
                             for cy in np.arange(7.5, 14.1, .5))
                            if north else ((cx, cy) for cx in np.arange(-12, 14.1, .5)
                                          for cy in np.arange(2.4, 6.1, .5)),
                            key=lambda p: (p[0] - target[0]) ** 2 + 2.0 * (p[1] - target[1]) ** 2)
        for cx, cy in [target, *candidates]:
            rect = (cx - width / 2, cy - depth / 2, cx + width / 2, cy + depth / 2)
            if rect[0] < -12.8 or rect[1] < 2.25 or rect[2] > 14.5 or rect[3] > 13.90:
                continue
            padded = (rect[0] - .14, rect[1] - .14, rect[2] + .14, rect[3] + .14)
            if on_water(waterway, padded) or any(gap(padded, taken) for taken in reserved):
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
        lo += {"convex": 0.0 if horizontal else WALL_DEPTH, "concave": -WALL_DEPTH if horizontal else 0.0}[start]
        hi -= {"convex": 0.0 if horizontal else WALL_DEPTH, "concave": -WALL_DEPTH if horizontal else 0.0}[end]
        cuts = []
        for entry in gem["waterway"]["openings"]:
            w = entry["wall"]
            if side == entry["side"] and abs(line - w["at"][cross]) <= WALL_DEPTH:
                cuts.append((w["at"][axis] - w["frame"], w["at"][axis] + w["frame"]))
        if horizontal and line in (GATE_NORTH, GATE_SOUTH):
            x = gates["N" if line == GATE_NORTH else "S"]
            cuts.append((x - GATE_BODY_HALF, x + GATE_BODY_HALF))
        if SENTRY[cross] <= line <= SENTRY[cross + 2]:
            cuts.append((SENTRY[axis], SENTRY[axis + 2]))
        inward = -WALL_DEPTH if side in ("north", "east") else WALL_DEPTH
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
        bands = []
        if lod < 2:
            bands.append((.48, DAMP))
        if lod == 0:
            for level in (.85, 1.7, 2.55, 3.4):
                bands.extend(((level, STONE), (level + .045, STONE * .84)))
        bands.append((WALL_HEIGHT, STONE))
        banded_box(mesh, rect, 0, bands, STONE_LIGHT)
        if lod < 2:
            for k, x in enumerate(np.linspace(start + .35, end - .35, max(1, int((end - start) / 1.12)))):
                along = (max(start, x - .34), min(end, x + .34))
                if along[1] > along[0]:
                    merlon = (along[0], high - .58, along[1], high) if horizontal else (high - .58, along[0], high, along[1])
                    box(mesh, merlon, WALL_HEIGHT, WALL_HEIGHT + .48 + .12 * ((i + k) % 3), STONE_LIGHT)
    for x, y in ((-13.25, 14.25), (14.9, 29.5)):
        rect = (x - 1.5, y - 1.5, x + 1.5, y + 1.5)
        box(mesh, rect, 0, 6.0, STONE, STONE_LIGHT)
        if lod < 2:
            box(mesh, (rect[0] - .12, rect[1] - .12, rect[2] + .12, rect[3] + .12), 5.2, 5.6, STONE_LIGHT)
            for xx in (x - 1.15, x + 1.15):
                for yy in (y - 1.15, y + 1.15):
                    box(mesh, (xx - .38, yy - .38, xx + .38, yy + .38), 6.0, 6.5, STONE_LIGHT)


def add_gate(mesh: MeshBuilder, entry: dict, lod: int) -> None:
    x = float(entry["at"])
    north = entry["side"] == "N"
    y0, y1 = (12.9, 16.0) if north else (0.0, 3.1)
    for sign in (-1, 1):
        a, b = sorted((x + sign * GATE_HALF, x + sign * GATE_BODY_HALF))
        rect = (a, y0, b, y1)
        if lod < 2:
            banded_box(mesh, rect, 0, [(4.75, STONE_LIGHT)])
            trim = (a - .09 if sign < 0 else a, y0 - .06, b if sign < 0 else b + .09, y1 + .06)
            box(mesh, trim, 4.75, 5.1, STONE)
            box(mesh, rect, 5.1, 5.6, STONE_LIGHT, STONE)
            box(mesh, (a + .10, y0 + .25, b - .10, y1 - .25), 5.6, 6.15, STONE_LIGHT)
        else:
            box(mesh, rect, 0, 5.6, STONE_LIGHT, STONE)
    width = GATE_HALF
    if lod == 2:
        box(mesh, (x - width, y0, x + width, y1), 3.5, 5.1, STONE)
        return
    steps = 10 if lod == 0 else 6
    curve = [(x - width * math.cos(math.pi * k / steps), 2.05 + 1.65 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
    for (a, h0), (b, h1) in itertools.pairwise(curve):
        for y in (y0, y1):
            pts = [np.array([a, h0, -y]), np.array([b, h1, -y]), np.array([b, 5.1, -y]), np.array([a, 5.1, -y])]
            mesh.add_fan(pts if y == y0 else pts[::-1], STONE_LIGHT if int((a - x) * 4) % 2 else STONE)
        mesh.add_fan([np.array([a, h0, -y1]), np.array([b, h1, -y1]), np.array([b, h1, -y0]), np.array([a, h0, -y0])], DAMP)
    mesh.add_fan([np.array([x - width, 5.1, -y0]), np.array([x + width, 5.1, -y0]), np.array([x + width, 5.1, -y1]), np.array([x - width, 5.1, -y1])], STONE_LIGHT)


def gable(mesh: MeshBuilder, rect, eave: float, ridge: float, wall, roof, base: float) -> None:
    x0, y0, x1, y1 = rect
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


def add_building(mesh: MeshBuilder, building: dict, lod: int) -> None:
    rect = building["box"]
    x0, y0, x1, y1 = rect
    value = anchor_val(building["rooms"][0])
    wall = STONE * (.88 + .25 * value)
    roof = ROOF * (.9 + .2 * value)
    if building["tower"]:
        box(mesh, rect, 0, 7.1, wall, STONE_LIGHT)
        if lod < 2:
            box(mesh, (x0 - .12, y0 - .12, x1 + .12, y1 + .12), 6.5, 6.8, STONE_LIGHT)
            box(mesh, (x0, y0, x1, y0 + .32), 7.1, 7.8, wall)
            box(mesh, (x1 - .32, y0 + .32, x1, y1), 7.1, 7.55, wall)
        return
    eave = 2.6 + value * .5 + (.4 if building["mansion"] else 0)
    ridge = eave + .4 + min(x1 - x0, y1 - y0) * .52
    if lod == 2:
        box(mesh, rect, 0.0, ridge, wall, roof)
    else:
        gable(mesh, rect, eave, ridge, wall, roof, .22 if lod == 0 else 0.0)
    if lod == 0:
        banded_box(mesh, rect, 0, [(.22, DAMP)])
        for y in (y0, y1):
            side = (y - .018, y + .018)
            for cx in (x0 + (x1 - x0) * .27, x0 + (x1 - x0) * .73):
                for h in (.82, 1.8):
                    box(mesh, (cx - .09, side[0], cx + .09, side[1]), h, h + .34, DARK)
        if value > .45:
            cx, cy = x0 + .32, (y0 + y1) / 2
            box(mesh, (cx - .12, cy - .12, cx + .12, cy + .12), ridge - .32, ridge + .38, wall, STONE_LIGHT)


def add_bridge(mesh: MeshBuilder, rect, stone: bool, lod: int) -> None:
    x0, y0, x1, y1 = rect
    colour = STONE_LIGHT if stone else WOOD
    box(mesh, rect, 0.0, .38 if stone else .17, colour, PAVING if stone else WOOD)
    if stone:
        steps = (12, 8, 4)[lod]
        half = (y1 - y0) / 2
        middle = (y0 + y1) / 2
        curve = [(middle - half * math.cos(math.pi * k / steps), -1.7 + 1.5 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
        for (a, h0), (b, h1) in itertools.pairwise(curve):
            for x in (x0, x1):
                face = [np.array([x, h0, -a]), np.array([x, h1, -b]), np.array([x, 0.0, -b]), np.array([x, 0.0, -a])]
                mesh.add_fan(face if x == x1 else face[::-1], colour)
            mesh.add_fan([np.array([x0, h0, -a]), np.array([x1, h0, -a]), np.array([x1, h1, -b]), np.array([x0, h1, -b])][::-1], DAMP)
    if lod < 2:
        for x in (x0, x1 - .17):
            box(mesh, (x, y0, x + .17, y1), .38 if stone else .17, .86 if stone else .48, colour)
    if lod == 0 and not stone:
        for y in np.arange(y0, y1, .28):
            box(mesh, (x0 + .17, y, x1 - .17, min(y + .025, y1)), .17, .183, DARK)


def write(path: Path, mesh: MeshBuilder, extra: dict) -> dict:
    arrays = [np.asarray(mesh.verts, dtype="<f4"), np.asarray(mesh.norms, dtype="<f4"), np.asarray(mesh.cols, dtype="<f4"), np.asarray(mesh.indices, dtype="<u4")]
    views, accessors, blob = [], [], bytearray()
    for i, (array, kind) in enumerate(zip(arrays, ("VEC3", "VEC3", "VEC4", "SCALAR"), strict=True)):
        chunk = array.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(chunk)})
        accessors.append({"bufferView": i, "componentType": 5125 if i == 3 else 5126, "count": len(array), "type": kind})
        blob.extend(chunk)
    lo, hi = arrays[0].min(axis=0).tolist(), arrays[0].max(axis=0).tolist()
    accessors[0].update(min=lo, max=hi)
    doc = {"asset": {"version": "2.0", "generator": "indemma-tharbad-small", "extras": extra},
           "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": path.stem}],
           "materials": [{"name": "TharbadStone", "pbrMetallicRoughness": {"roughnessFactor": .96, "metallicFactor": 0.0}}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
           "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(glb_share_picture.write(doc, bytes(blob)))
    return {"min": lo, "max": hi, "tris": len(mesh.indices) // 3}


def build_lod(town: dict, gem: dict, lod: int) -> MeshBuilder:
    mesh = MeshBuilder()
    add_ring(mesh, gem, lod)
    for entry in gem["exits"]:
        add_gate(mesh, entry, lod)
    if lod < 2:
        for rect in roads(town, gem):
            if not on_water(gem["waterway"], rect):
                x0, y0, x1, y1 = rect
                mesh.add_fan([np.array([x0, .035, -y0]), np.array([x1, .035, -y0]), np.array([x1, .035, -y1]), np.array([x0, .035, -y1])], PAVING)
    for house in house_plans(town, gem):
        add_building(mesh, house, lod)
    for rid, rect in bridge_boxes(town, gem).items():
        add_bridge(mesh, rect, rid == "11530", lod)
    return mesh


def targets(out: Path):
    return [out / f"tharbad{suffix}.glb" for suffix in ("", "_LOD1", "_LOD2")]


def check_existing(out: Path = OUT, world: Path = WORLD) -> bool:
    expected = fingerprint(read_town(world), gem_row())
    for path in targets(out):
        if not path.exists():
            return False
        doc, _ = glb_share_picture.read(path.read_bytes())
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
    extra = {"fingerprint": fingerprint(town, gem), "building_rooms": [b["rooms"] for b in town["buildings"]], "bridge_rooms": list(town["bridges"])}
    for lod, path in enumerate(targets(args.out)):
        stats = write(path, build_lod(town, gem, lod), extra)
        print(path.name, stats)
        if stats["tris"] > LOD_LIMITS[lod]:
            raise ValueError(f"{path.name} exceeds triangle budget {LOD_LIMITS[lod]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
