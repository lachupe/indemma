from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import math
import struct
import subprocess
import sys
import zlib
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.shared import grid, map_seed
from tools.house_lab import lorien_guard_parts as guards
from tools.house_lab import small_mallorns as mallorns
from tools.house_lab import small_rampart as rampart

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
RISE = 3.6
LIFT = 0.04
BED_HALF = 5.35
RIM_INNER = 3.5
RIM_OUTER = 5.25
SLOPE_FADE_IN = 4.2
SLOPE_FADE_OUT = 5.3
LAND_GAIN = 1.05
LORIEN_CELL = (440, -157)
DRY_EARTH = np.array([0.46, 0.45, 0.34], dtype=np.float64)
TURF = np.array([0.40, 0.47, 0.27], dtype=np.float64)
WALK = np.array([0.55, 0.55, 0.40], dtype=np.float64)
FOSSE_TURF = np.array([0.31, 0.37, 0.23], dtype=np.float64)
PATH_WHITE = np.array([0.76, 0.75, 0.68], dtype=np.float64)
BRIDGE_WHITE = np.array([0.84, 0.85, 0.82], dtype=np.float64)
HALL_GOLD = np.array([0.80, 0.66, 0.34], dtype=np.float64)
LEAF_GOLDS = (
    np.array([0.76, 0.64, 0.28], dtype=np.float64),
    np.array([0.69, 0.58, 0.24], dtype=np.float64),
    np.array([0.81, 0.70, 0.34], dtype=np.float64),
    np.array([0.62, 0.56, 0.27], dtype=np.float64),
)
GATE_Z = 3.78
GATE_HALF = .52
GUARD_WOOD = np.array([.88, .86, .82], dtype=np.float64)
WATER_TONE = np.array([0.28, 0.40, 0.42], dtype=np.float64)
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300
FULL_TOP = 5.1264
UPPER_FLET = 7.0
GREAT_GROWN = 1.35
PATH_HALF = 1.45
PATH_LIFT = 0.014
GATE_ROOM = "21955"
BRIDGE_ROOM = "21954"
CITY = "data/house_kit/lorien_city.json"
FRAMES = "data/house_kit/mallorn_frames.json"
HELPERS = ("small_greenery.py", "small_mallorns.py", "small_rampart.py")


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(edge1 - edge0, 1e-9)))
    return t * t * (3.0 - 2.0 * t)


def hash2(x: float, z: float) -> float:
    s = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return s - math.floor(s)


def anchor_val(key: str) -> float:
    digest = hashlib.sha256(key.encode("utf-8")).digest()
    return int.from_bytes(digest[:4], "little") / 4294967295.0


def input_fingerprint() -> str:
    h = hashlib.sha256()
    h.update(b"lorien-small-v3\n")
    for rel in ("data/vocab/ground_colours.json",):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    h.update(Path(__file__).read_bytes().replace(b"\r\n", b"\n"))
    for name in HELPERS:
        h.update(Path(__file__).with_name(name).read_bytes().replace(b"\r\n", b"\n"))
    h.update(json.dumps(city_source(), sort_keys=True).encode())
    h.update(json.dumps(gate_source(), sort_keys=True).encode())
    h.update(json.dumps((guards.HIGH, guards.SLIT_HALF, guards.SLIT_LOW, guards.SLIT_HIGH)).encode())
    return h.hexdigest()


def city_source() -> dict:
    city = json.loads((ROOT / CITY).read_text(encoding="utf-8"))
    frames = json.loads((ROOT / FRAMES).read_text(encoding="utf-8"))
    return {**{key: city[key] for key in ("wall", "trees", "grove", "lamps", "stair")}, "flets": frames["flets"],
            "centres": {name: row["centre"] for name, row in frames["frames"].items()}}


def path_rooms() -> dict:
    rooms = {str(room.id): room for room in map_seed.read_cached(ROOT / "data/map").rooms}
    return {rid: {"roads": sorted(e.to[0] for e in room.exits if e.to and "ROAD" in str(e)),
                  "lamp": any("crystal lamp" in value for key, value in room.items if key == "contents")} for rid, room in rooms.items()}


def gate_source() -> dict:
    crowns = json.loads((ROOT / "data/house_kit/roof_crowns.json").read_text())["crowns"]
    crown = next(p for p in crowns.values() if p.get("key") == "lorien-gate-tower")
    hand = json.loads((ROOT / "data/overlays/layout_hand.json").read_text())["rooms"]
    rooms = {str(room.id): room for room in map_seed.read_cached(ROOT / "data/map").rooms}
    tower = rooms[crown["rooms"][0]]
    middle_id = next(e.to[0] for e in tower.exits if e.dir == "down")
    middle = rooms[middle_id]
    platform_ids = [middle_id] + [e.to[0] for e in middle.exits if e.dir in ("east", "west")]
    platforms = {}
    for rid in platform_ids:
        sides = hand[rooms[rid].key]["side_kinds"]
        platforms[rid] = {side: row["make"] for side, row in sides.items()
                          if row.get("make") in ("lorien_rail", "lorien_screen")}
    return {"crown": crown, "platforms": platforms}


def load_frame_land(world_dir: Path) -> dict:
    raw = (world_dir / "frame_land.bin").read_bytes()
    if raw[:1] == b"Z":
        raw = subprocess.run(["zstd", "-d", "-c"], input=raw[1:], capture_output=True, check=True).stdout
    elif raw[:1] == b"D":
        raw = zlib.decompress(raw[1:])
    if raw[:4] != b"FLND":
        raise ValueError("unexpected frame_land.bin magic")
    hlen = struct.unpack_from("<I", raw, 4)[0]
    hdr = json.loads(raw[8:8 + hlen].decode("utf-8"))
    body = raw[8 + hlen:]
    entry = hdr["frames"]["space:lorien"]
    per = int(hdr["per"])
    wide = int(entry["wide"]) * per
    deep = int(entry["deep"]) * per
    count = int(entry["count"])
    offset = int(entry["offset"])
    heights = np.frombuffer(body, dtype="<i2", count=count, offset=offset).astype(np.float64).reshape(deep, wide) / 100.0
    waters = np.frombuffer(body, dtype=np.uint8, count=count, offset=offset + 4 * count).reshape(deep, wide)
    cover = np.frombuffer(body, dtype=np.uint8, count=count, offset=int(entry["cover_offset"])).reshape(deep, wide)
    return {
        "west": float(entry["west"]),
        "north": float(entry["north"]),
        "wide": wide,
        "deep": deep,
        "per": per,
        "heights": heights,
        "waters": waters,
        "cover": cover,
    }


def load_world_ground(world_dir: Path) -> dict:
    wj = json.loads((world_dir / "world.json").read_text(encoding="utf-8"))
    box = wj["box"]
    g = wj["ground"]
    raw = zlib.decompress((world_dir / g["file"]).read_bytes())
    arr = np.frombuffer(raw, dtype=np.uint8).reshape(int(g["height"]), int(g["width"]), 3).astype(np.float64) / 255.0
    return {
        "west": float(box["west"]),
        "north": float(box["north"]),
        "tpr": float(g["texels_per_room"]),
        "rgb": arr,
    }


def sample_world_ground(wg: dict, cell_x: float, cell_y: float) -> np.ndarray:
    h, w, _ = wg["rgb"].shape
    u = (cell_x - wg["west"]) * wg["tpr"]
    v = (wg["north"] - cell_y) * wg["tpr"]
    i0 = max(0, min(w - 2, int(math.floor(u))))
    j0 = max(0, min(h - 2, int(math.floor(v))))
    fx = max(0.0, min(1.0, u - i0))
    fy = max(0.0, min(1.0, v - j0))
    c00 = wg["rgb"][j0, i0]
    c10 = wg["rgb"][j0, i0 + 1]
    c01 = wg["rgb"][j0 + 1, i0]
    c11 = wg["rgb"][j0 + 1, i0 + 1]
    return (c00 * (1.0 - fx) + c10 * fx) * (1.0 - fy) + (c01 * (1.0 - fx) + c11 * fx) * fy


def sample_frame_land(fl: dict, wx: float, wz: float) -> tuple[float, int, int]:
    cell_x = wx / CELL
    cell_y = -wz / CELL
    u = (cell_x - fl["west"] + 0.5) * fl["per"] - 0.5
    v = (fl["north"] - cell_y + 0.5) * fl["per"] - 0.5
    i0 = max(0, min(fl["wide"] - 2, int(math.floor(u))))
    j0 = max(0, min(fl["deep"] - 2, int(math.floor(v))))
    fx = max(0.0, min(1.0, u - i0))
    fy = max(0.0, min(1.0, v - j0))
    h00 = fl["heights"][j0, i0]
    h10 = fl["heights"][j0, i0 + 1]
    h01 = fl["heights"][j0 + 1, i0]
    h11 = fl["heights"][j0 + 1, i0 + 1]
    h = (h00 * (1.0 - fx) + h10 * fx) * (1.0 - fy) + (h01 * (1.0 - fx) + h11 * fx) * fy
    ci = max(0, min(fl["wide"] - 1, int(round(u))))
    cj = max(0, min(fl["deep"] - 1, int(round(v))))
    return float(h), int(fl["cover"][cj, ci]), int(fl["waters"][cj, ci])


class MeshBuilder:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.cols: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []

    def add_tri(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, c0: np.ndarray, c1: np.ndarray | None = None, c2: np.ndarray | None = None, n0: np.ndarray | None = None, n1: np.ndarray | None = None, n2: np.ndarray | None = None) -> None:
        e1 = p1 - p0
        e2 = p2 - p0
        cross = np.cross(e1, e2)
        length = float(np.linalg.norm(cross))
        if length < 1e-10:
            return
        flat = cross / length
        base = len(self.verts)
        for p, c, n in (
            (p0, c0, flat if n0 is None else n0),
            (p1, c0 if c1 is None else c1, flat if n1 is None else n1),
            (p2, c0 if c2 is None else c2, flat if n2 is None else n2),
        ):
            self.verts.append((-float(p[0]), float(p[1]), -float(p[2])))
            self.norms.append((-float(n[0]), float(n[1]), -float(n[2])))
            self.cols.append((
                float(max(0.0, min(1.0, c[0]))),
                float(max(0.0, min(1.0, c[1]))),
                float(max(0.0, min(1.0, c[2]))),
                1.0,
            ))
        self.indices.extend((base, base + 1, base + 2))

    def add_fan(self, corners: list[np.ndarray], colour: np.ndarray) -> None:
        if len(corners) < 3:
            return
        for i in range(1, len(corners) - 1):
            self.add_tri(corners[0], corners[i], corners[i + 1], colour)

    def add_box(self, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall_col: np.ndarray, top_col: np.ndarray | None = None) -> None:
        tc = wall_col if top_col is None else top_col
        p000 = np.array([x0, y0, z0])
        p100 = np.array([x1, y0, z0])
        p101 = np.array([x1, y0, z1])
        p001 = np.array([x0, y0, z1])
        p010 = np.array([x0, y1, z0])
        p110 = np.array([x1, y1, z0])
        p111 = np.array([x1, y1, z1])
        p011 = np.array([x0, y1, z1])
        self.add_fan([p010, p011, p111, p110], tc)
        self.add_fan([p001, p101, p111, p011], wall_col)
        self.add_fan([p100, p000, p010, p110], wall_col)
        self.add_fan([p000, p001, p011, p010], wall_col)
        self.add_fan([p101, p100, p110, p111], wall_col)

    def add_prism(self, cx: float, cz: float, y0: float, y1: float, r0: float, r1: float, sides: int, col: np.ndarray, cap_top: bool = True) -> None:
        bot = [np.array([cx + r0 * math.cos(2.0 * math.pi * k / sides), y0, cz + r0 * math.sin(2.0 * math.pi * k / sides)]) for k in range(sides)]
        top = [np.array([cx + r1 * math.cos(2.0 * math.pi * k / sides), y1, cz + r1 * math.sin(2.0 * math.pi * k / sides)]) for k in range(sides)]
        for k in range(sides):
            kn = (k + 1) % sides
            self.add_fan([bot[kn], bot[k], top[k], top[kn]], col)
        if cap_top and r1 > 1e-4:
            self.add_fan(list(reversed(top)), col)

    def tri_count(self) -> int:
        return len(self.indices) // 3


def write_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    pos = np.asarray(builder.verts, dtype="<f4")
    nrm = np.asarray(builder.norms, dtype="<f4")
    col = np.asarray(builder.cols, dtype="<f4")
    idx = np.asarray(builder.indices, dtype="<u4")
    pmin = pos.min(axis=0).tolist()
    pmax = pos.max(axis=0).tolist()
    chunks = [pos.tobytes(), nrm.tobytes(), col.tobytes(), idx.tobytes()]
    views, offsets = [], []
    cur = 0
    for chunk in chunks:
        pad = (4 - (cur % 4)) % 4
        cur += pad
        offsets.append(cur)
        views.append({"buffer": 0, "byteOffset": cur, "byteLength": len(chunk)})
        cur += len(chunk)
    bin_buf = bytearray(cur)
    for off, chunk in zip(offsets, chunks, strict=True):
        bin_buf[off:off + len(chunk)] = chunk
    while len(bin_buf) % 4:
        bin_buf.append(0)
    gltf = {
        "asset": {"version": "2.0", "generator": "indemma-lorien-small", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "materials": [{
            "name": "LorienSmall",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.94,
            },
        }],
        "meshes": [{
            "name": path.stem,
            "primitives": [{
                "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                "indices": 3,
                "material": 0,
            }],
        }],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": pmin, "max": pmax},
            {"bufferView": 1, "componentType": 5126, "count": len(nrm), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(col), "type": "VEC4"},
            {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
        ],
        "bufferViews": views,
        "buffers": [{"byteLength": len(bin_buf)}],
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "
    total = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total)
    jchunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bchunk = struct.pack("<II", len(bin_buf), 0x004E4942) + bytes(bin_buf)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + jchunk + bchunk)
    return {"tris": len(idx) // 3, "min": pmin, "max": pmax}


def load_lorien_data(world_dir: Path) -> dict:
    edges = json.loads(gzip.decompress((world_dir / "edges.json.gz").read_bytes()))
    rows = edges["frames"]["space:lorien"]["rooms"]
    ground_colours = json.loads((ROOT / "data/vocab/ground_colours.json").read_text(encoding="utf-8"))["colours"]
    fl = load_frame_land(world_dir)
    wg = load_world_ground(world_dir)

    s0 = {rid: r for rid, r in rows.items() if r[4] == 0}
    bx0 = min(float(r[0]) * CELL for r in s0.values())
    bx1 = max(float(r[0] + r[2]) * CELL for r in s0.values())
    bz0 = min(-float(r[1] + r[3]) * CELL for r in s0.values())
    bz1 = max(-float(r[1]) * CELL for r in s0.values())
    scale = min((2.0 * 3.6) / max(bx1 - bx0, 1.0), (2.0 * 3.6) / max(bz1 - bz0, 1.0))
    cx = 0.5 * (bx0 + bx1)
    cz = 0.5 * (bz0 + bz1)

    source = gate_source()
    tower_id = source["crown"]["rooms"][0]
    tower = rows[tower_id]
    platforms = [{"room": rid, "rect": rows[rid][:4], "height": rows[rid][5], "sides": sides}
                 for rid, sides in source["platforms"].items() if rid in rows]
    centre = next(p for p in platforms if p["rect"] == tower[:4])
    if len(platforms) != 3 or any(p["height"] != centre["height"] for p in platforms) or tower[5] <= centre["height"]:
        raise ValueError("raised gate platforms and tower do not share their authored floor")
    gate = {"platforms": platforms, "centre": centre["rect"], "tower": tower_id,
            "tower_height": tower[5], "crown": source["crown"]}

    city = city_source()
    plan = rampart.Plan(city["wall"], scale, GATE_Z)
    frames = {name: edges["frames"][name]["rooms"] for name in city["centres"]}
    middle_of = lambda name, r: ((float(r[0]) + 0.5 * float(r[2]) - city["centres"][name][0]) * CELL, -(float(r[1]) + 0.5 * float(r[3]) - city["centres"][name][1]) * CELL)
    seen = path_rooms()
    ground_rooms = {rid: {"spot": plan.place(*middle_of("space:lorien", r)), "lamp": seen[rid]["lamp"],
                          "roads": [to for to in seen[rid]["roads"] if to in rows and rows[to][4] == 0 and rows[to][5] == 0]}
                    for rid, r in rows.items() if r[4] == 0 and r[5] == 0}
    flets = []
    for rid, row in sorted(city["flets"].items()):
        r = frames[row["frame"]][rid]
        x, z = middle_of(row["frame"], r)
        trunk = (x + row["trunk"][0] * CELL / 2, z + row["trunk"][1] * CELL / 2)
        flets.append({"room": rid, "at": (x, z), "trunk": trunk, "corner": tuple(row["trunk"]), "rail": row["rail"], "stands": row.get("stands", ""),
                      "storey": int(r[4]) - (row["frame"] == "space:lorien"), "talan": row["frame"] != "space:lorien", "lamp": seen[rid]["lamp"]})

    return {
        "city": city,
        "plan": plan,
        "flets": flets,
        "rooms": ground_rooms,
        "gate": gate,
        "gate_room": GATE_ROOM,
        "bridge_room": BRIDGE_ROOM,
        "ground_colours": ground_colours,
        "fl": fl,
        "wg": wg,
        "scale": scale,
        "cx": cx,
        "cz": cz,
    }


def ground_height(data: dict, bx: float, bz: float) -> float:
    r = math.hypot(bx, bz)
    dome = 1.15 * (1.0 - smoothstep(0.0, 4.1, r))
    tx = data["cx"] + bx / data["scale"]
    tz = data["cz"] + bz / data["scale"]
    fl_h, _, water = sample_frame_land(data["fl"], tx, tz)
    raw = dome + max(0.0, fl_h * data["scale"] * RISE * 0.45) + LIFT
    if water != 0 and r > 3.2:
        raw = min(raw, 0.02)
    edge = max(abs(bx), abs(bz))
    fade = 1.0 - smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, edge)
    return max(0.0, raw * fade)


def ground_colour(data: dict, bx: float, bz: float) -> np.ndarray:
    cell_x = float(LORIEN_CELL[0]) + bx / CELL
    cell_y = float(LORIEN_CELL[1]) - bz / CELL
    surround = sample_world_ground(data["wg"], cell_x, cell_y) * LAND_GAIN
    noise = hash2(math.floor(bx * 2.0), math.floor(bz * 2.0))
    field_col = srgb_hex(data["ground_colours"]["FIELD"])
    forest_col = srgb_hex(data["ground_colours"]["FOREST"])
    inside = (field_col * 0.65 + forest_col * 0.20 + DRY_EARTH * 0.15) * (0.94 + 0.10 * noise) * LAND_GAIN
    edge = max(abs(bx), abs(bz))
    rim_t = smoothstep(RIM_INNER, RIM_OUTER, edge)
    return np.clip(inside * (1.0 - rim_t) + surround * rim_t, 0.0, 1.0)


def land_tone(data: dict, kind: str, bx: float, bz: float, u: float) -> np.ndarray:
    ground = ground_colour(data, bx, bz)
    if kind in ("hill", "lane", "rim"):
        return ground
    patch = 0.90 + 0.20 * hash2(round(u * 5.0), len(kind))
    tone = {"foot": 0.5 * (ground + TURF), "turf": TURF, "brow": TURF * 1.06, "crest": TURF * 1.12, "walk": WALK, "cheek": GUARD_WOOD * 0.86,
            "fosse": FOSSE_TURF, "water": WATER_TONE, "lip": 0.6 * ground + 0.4 * TURF}[kind]
    return np.clip(tone * (1.0 if kind in ("water", "cheek") else patch), 0.0, 1.0)


def land_of(data: dict, lod: int) -> rampart.Terrain:
    return rampart.terrain(data["plan"], lod, data["scale"] * RISE, BED_HALF, lambda x, z: ground_height(data, x, z),
                           lambda kind, x, z, u: land_tone(data, kind, x, z, u))


def gate_geometry(data: dict) -> dict:
    gate = data["gate"]
    origin_x, origin_y, width, depth = gate["centre"]
    horizontal = CELL * data["scale"]
    vertical = data["scale"] * RISE
    ground = ground_height(data, 0.0, GATE_Z)
    platforms = []
    for p in gate["platforms"]:
        x, y, w, d = p["rect"]
        x0 = (x - origin_x - width / 2) * horizontal
        z0 = GATE_Z - (y + d - origin_y - depth / 2) * horizontal
        rect = (x0, z0, x0 + w * horizontal, z0 + d * horizontal)
        platforms.append({**p, "box": rect})
    floor = ground + gate["platforms"][0]["height"] * vertical
    tower_floor = ground + gate["tower_height"] * vertical
    return {"platforms": platforms, "floor": floor, "tower_floor": tower_floor,
            "horizontal": data["scale"], "vertical": vertical, "crown": gate["crown"]}


def add_bridge(builder: MeshBuilder, lod: int) -> None:
    if lod == 2:
        builder.add_box(-.56, 0.0, 3.85, .56, .16, 4.85, BRIDGE_WHITE * .95, BRIDGE_WHITE)
        return
    steps = 10 if lod == 0 else 6
    curve = [(3.85 + i / steps, .10 + .14 * math.sin(math.pi * i / steps)) for i in range(steps + 1)]
    for i, ((z0, y0), (z1, y1)) in enumerate(pairwise(curve)):
        builder.add_fan([np.array([-.56, y0, z0]), np.array([-.56, y1, z1]),
                         np.array([.56, y1, z1]), np.array([.56, y0, z0])], BRIDGE_WHITE)
        for x in (-.56, .56):
            bottom0 = 0.0 if i == 0 else y0 - .08
            bottom1 = 0.0 if i == steps - 1 else y1 - .08
            side = [np.array([x, bottom0, z0]), np.array([x, y0, z0]),
                    np.array([x, y1, z1]), np.array([x, bottom1, z1])]
            builder.add_fan(side if x > 0 else side[::-1], BRIDGE_WHITE * .91)
    for z, h in (curve[0], curve[-1]):
        face = [np.array([-.56, 0.0, z]), np.array([.56, 0.0, z]),
                np.array([.56, h, z]), np.array([-.56, h, z])]
        builder.add_fan(face if z > 4.3 else face[::-1], BRIDGE_WHITE * .91)


def add_guard_side(builder: MeshBuilder, rect, side: str, kind: str, floor: float, vertical: float, lod: int, sides: dict) -> None:
    x0, z0, x1, z1 = rect
    horizontal = side in ("north", "south")
    low, high = (x0, x1) if horizontal else (z0, z1)
    if horizontal:
        low += .035 if "west" in sides else 0.0
        high -= .035 if "east" in sides else 0.0
    line = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
    inner = line + (.035 if side in ("north", "west") else -.035)
    a, b = sorted((line, inner))

    def box(lo, hi, bottom, top, colour):
        if horizontal:
            builder.add_box(lo, bottom, a, hi, top, b, colour)
        else:
            builder.add_box(a, bottom, lo, b, top, hi, colour)

    if kind == "lorien_screen":
        top = floor + guards.HIGH * vertical
        slit_low = floor + guards.SLIT_LOW * vertical
        slit_high = floor + guards.SLIT_HIGH * vertical
        count = 3 if lod == 0 else 2
        for i in range(count):
            span = (high - low) / count
            p, q = low + span * i, low + span * (i + 1)
            centre = (p + q) / 2
            half = span * guards.SLIT_HALF / guards.LONG
            box(p, q, floor, slit_low, GUARD_WOOD * .93)
            box(p, centre - half, slit_low, slit_high, GUARD_WOOD)
            box(centre + half, q, slit_low, slit_high, GUARD_WOOD)
            box(p, q, slit_high, top, GUARD_WOOD * 1.04)
    else:
        top = floor + vertical
        box(low, high, floor, floor + .025, GUARD_WOOD * .9)
        box(low, high, top - .025, top, GUARD_WOOD)
        count = 5 if lod == 0 else 3
        for mid in np.linspace(low + .015, high - .015, count):
            box(mid - .012, mid + .012, floor + .025, top - .025, GUARD_WOOD)


def add_gate_crown(builder: MeshBuilder, geometry: dict, lod: int) -> None:
    crown = geometry["crown"]
    floor, v, scale = geometry["tower_floor"], geometry["vertical"], geometry["horizontal"]
    plan = crown["placements"]
    dome = [p for p in plan if p["key"].startswith("dome/tier-") and p["key"].endswith("-0")]
    eave = next(p for p in plan if p["key"] == "eave/bed")
    cap = next(p for p in plan if p["key"] == "dome/cap")
    finial = next(p for p in plan if p["key"] == "spire/finial")
    sides = 8 if lod < 2 else 4
    wall_r = scale * eave["size"][0] * .46
    eave_low = floor + crown["wall_top"] * v
    body_low = floor if lod < 2 else geometry["floor"]
    if lod < 2:
        for i in range(sides):
            theta0 = math.tau * i / sides
            theta1 = math.tau * (i + 1) / sides
            a = np.array([wall_r * math.cos(theta0), wall_r * math.sin(theta0) + GATE_Z])
            b = np.array([wall_r * math.cos(theta1), wall_r * math.sin(theta1) + GATE_Z])
            mid = (a + b) / 2
            span = (b - a) * .065
            low, high = floor + guards.SLIT_LOW * v, floor + guards.SLIT_HIGH * v

            def panel(left, right, y0, y1):
                builder.add_fan([np.array([right[0], y0, right[1]]), np.array([left[0], y0, left[1]]),
                                 np.array([left[0], y1, left[1]]), np.array([right[0], y1, right[1]])], GUARD_WOOD)

            panel(a, b, body_low, low)
            panel(a, mid - span, low, high)
            panel(mid + span, b, low, high)
            panel(a, b, high, eave_low)
    else:
        builder.add_prism(0.0, GATE_Z, body_low, eave_low, wall_r, wall_r, sides, GUARD_WOOD, cap_top=False)
    eave_colour = srgb_hex(eave["colour"])
    eave_top = floor + (eave["origin"][1] + eave["size"][1] / 2) * v
    first_radius = dome[0]["points"][0][0] * scale
    builder.add_prism(0.0, GATE_Z, eave_low, eave_top, first_radius, first_radius, sides, eave_colour, cap_top=False)
    tiers = dome if lod < 2 else [dome[0], dome[-1]]
    for i, tier in enumerate(tiers):
        end = dome[-1] if lod == 2 and i else tier
        y0 = floor + (tier["origin"][1] - tier["size"][1] / 2) * v
        y1 = floor + (end["origin"][1] + end["size"][1] / 2) * v
        r0, r1 = tier["points"][0][0] * scale, end["points"][3][0] * scale
        if lod == 2 and i:
            y0 = floor + (dome[0]["origin"][1] + dome[0]["size"][1] / 2) * v
            r0 = dome[0]["points"][3][0] * scale
        builder.add_prism(0.0, GATE_Z, y0, y1, r0, r1, sides, srgb_hex(tier["colour"]), cap_top=False)
    cap_top = floor + (cap["origin"][1] + cap["size"][1] / 2) * v
    cap_bottom = floor + (cap["origin"][1] - cap["size"][1] / 2) * v
    cap_r = cap["size"][0] * scale / 2
    finial_top = floor + (finial["origin"][1] + finial["size"][1] / 2) * v
    if lod < 2:
        builder.add_prism(0.0, GATE_Z, cap_bottom, cap_top, cap_r, cap_r, sides, srgb_hex(cap["colour"]))
        half = finial["size"][0] * scale / 2
        builder.add_box(-half, cap_top, GATE_Z - half, half, finial_top, GATE_Z + half, srgb_hex(finial["colour"]))
    else:
        builder.add_prism(0.0, GATE_Z, cap_bottom, finial_top, cap_r * .55, 0.0, sides, srgb_hex(finial["colour"]), cap_top=False)


def add_gate(builder: MeshBuilder, data: dict, lod: int) -> None:
    geometry = gate_geometry(data)
    rects = [p["box"] for p in geometry["platforms"]]
    floor = geometry["floor"]
    x0, z0 = min(r[0] for r in rects), min(r[1] for r in rects)
    x1, z1 = max(r[2] for r in rects), max(r[3] for r in rects)
    builder.add_box(-.78, 0.0, 3.60, -GATE_HALF, floor - .08, 3.96, BRIDGE_WHITE)
    builder.add_box(GATE_HALF, 0.0, 3.60, .78, floor - .08, 3.96, BRIDGE_WHITE)
    builder.add_box(x0, floor - .08, z0, x1, floor, z1, GUARD_WOOD * .9, GUARD_WOOD)
    if lod < 2:
        for p in geometry["platforms"]:
            for side, kind in p["sides"].items():
                add_guard_side(builder, p["box"], side, kind, floor, geometry["vertical"], lod, p["sides"])
        for x in (-.22, .22):
            for z in (GATE_Z - .22, GATE_Z + .22):
                builder.add_box(x - .035, floor, z - .035, x + .035, geometry["tower_floor"] - .04, z + .035, GUARD_WOOD)
        builder.add_prism(0.0, GATE_Z, geometry["tower_floor"] - .04, geometry["tower_floor"],
                          geometry["horizontal"] * 8.0, geometry["horizontal"] * 8.0, 8, GUARD_WOOD, cap_top=True)
    add_gate_crown(builder, geometry, lod)


def add_gate_posts(builder: MeshBuilder, data: dict, land: rampart.Terrain, lod: int) -> None:
    geometry = gate_geometry(data)
    reach = max(p["box"][2] for p in geometry["platforms"])
    half = 0.03 if lod == 0 else 0.035
    for side in (-1, 1):
        for x in (reach - 0.07, reach - 0.30):
            for z in (GATE_Z - 0.26, GATE_Z + 0.24):
                foot = min(land.height(side * x + dx, z + dz) for dx in (-half, half) for dz in (-half, half)) - 0.02
                builder.add_box(side * x - half, foot, z - half, side * x + half, geometry["floor"] - 0.08, z + half, GUARD_WOOD * 0.92)


def path_lines(data: dict) -> list[list[np.ndarray]]:
    rooms = data["rooms"]
    links = {frozenset((rid, to)) for rid, row in rooms.items() for to in row["roads"]}
    links = {link for link in links if data["bridge_room"] not in link}
    lines = []
    here, line = data["gate_room"], [np.array([0.0, 3.84]), np.array([0.0, 3.25])]
    waiting = []
    while True:
        ways = sorted(next(iter(link - {here})) for link in links if here in link)
        if not ways:
            lines.append(line)
            waiting = [(rid, spot) for rid, spot in waiting if any(rid in link for link in links)]
            if not waiting:
                return lines
            here, spot = waiting.pop(0)
            line = [spot]
            continue
        if len(ways) > 1:
            waiting.append((here, rooms[here]["spot"]))
        following = max(ways, key=lambda to: (sum(to in link for link in links), to))
        links.discard(frozenset((here, following)))
        here = following
        if np.linalg.norm(rooms[here]["spot"] - line[0]) > CELL * data["scale"]:
            line.append(rooms[here]["spot"])


def smoothed(line: list[np.ndarray], step: float) -> list[np.ndarray]:
    for _ in range(3):
        cut = [line[0]]
        for a, b in pairwise(line):
            cut += [a * 0.75 + b * 0.25, a * 0.25 + b * 0.75]
        line = [*cut, line[-1]]
    far = np.concatenate(([0.0], np.cumsum([np.linalg.norm(b - a) for a, b in pairwise(line)])))
    count = max(1, round(far[-1] / step))
    marks = np.linspace(0.0, far[-1], count + 1)
    return [np.array([np.interp(mark, far, [p[k] for p in line]) for k in (0, 1)]) for mark in marks]


def corner_mix(a: list, b: list, along: float, across: float) -> np.ndarray:
    left, right = a[0] * (1.0 - along) + b[0] * along, a[1] * (1.0 - along) + b[1] * along
    return left * (1.0 - across) + right * across


def add_path(builder: MeshBuilder, data: dict, land: rampart.Terrain, lod: int) -> None:
    half = PATH_HALF * data["scale"] * (1.0 if lod == 0 else 1.15)
    for number, line in enumerate(path_lines(data)):
        spots = smoothed(line, 0.13 if lod == 0 else 0.34)
        if number:
            way = (spots[1] - spots[0]) / np.linalg.norm(spots[1] - spots[0])
            spots[0] = spots[0] + way * half * 1.02
        rows = []
        for i, spot in enumerate(spots):
            way = spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]
            across = np.array([-way[1], way[0]]) / np.linalg.norm(way) * half
            rows.append([np.array([p[0], land.height(*p) + PATH_LIFT * (1 + lod), p[1]]) for p in (spot - across, spot + across)])
        lift = PATH_LIFT * (1 + lod)
        for a, b in [*pairwise(rows)] * 3:
            short = max(land.height(p[0], p[2]) + lift / 2 - p[1] for p in (corner_mix(a, b, along, across) for along in (0.0, 0.25, 0.5, 0.75, 1.0) for across in (0.0, 0.33, 0.5, 0.67, 1.0)))
            for spot in (*a, *b):
                spot[1] += max(0.0, short)
        for i, (a, b) in enumerate(pairwise(rows)):
            tone = PATH_WHITE * (0.93 + 0.12 * hash2(i, number))
            builder.add_fan([a[1], b[1], b[0], a[0]] if np.cross(b[1] - a[1], b[0] - a[1])[1] > 0 else [a[0], b[0], b[1], a[1]], tone)


def trees_of(data: dict, land: rampart.Terrain, great: bool) -> list[mallorns.Tree]:
    city, plan, wide = data["city"], data["plan"], data["scale"]
    stands = []
    for row in city["trees"]:
        spot = plan.place(*row["at"])
        stands.append((spot, ground_height(data, *spot), row["size"], row))
    upright = min((FULL_TOP - floor) / (mallorns.TALL * size) for _, floor, size, _ in stands)
    clear = [p["box"] for p in gate_geometry(data)["platforms"]]
    rows = [("mallorn-%d" % i, spot, floor, size * (GREAT_GROWN if great and row["stair"] else 1.0), True, row) for i, (spot, floor, size, row) in enumerate(stands)]
    for i, (x, z, _low, _turn, size) in enumerate(row for row in city["grove"] if plan_inside(plan, row)):
        spot = plan.place(x, z)
        rows.append(("grove-%d" % i, spot, ground_height(data, *spot), size, False, {"at": [x, z], "stair": False}))
    out = []
    for name, spot, floor, size, big, row in rows:
        held = [f for f in data["flets"] if math.dist(f["trunk"], row["at"]) < 1.0 and (great or not f["talan"])]
        low = mallorns.CROWN_OVER_UPPER if any(f["storey"] for f in held) else mallorns.CROWN_FROM
        reach = mallorns.BOLE[0][1] * size * wide * 1.3
        foot = min(land.height(spot[0] + reach * math.cos(t), spot[1] + reach * math.sin(t)) for t in np.linspace(0.0, math.tau, 13)) - 0.03
        value = anchor_val(name)
        tree = mallorns.Tree(name, spot, floor, foot, size * wide, size * upright, LEAF_GOLDS[int(value * len(LEAF_GOLDS)) % len(LEAF_GOLDS)], big, low)
        tree.flets, tree.stair, tree.size = held, row["stair"], size
        if not all(box_distance(spot, box) > 16.0 * size * wide for box in clear):
            raise ValueError(f"{name} grows through the gate")
        out.append(tree)
    return out


def box_distance(spot: np.ndarray, box: tuple) -> float:
    return math.hypot(spot[0] - min(max(spot[0], box[0]), box[2]), spot[1] - min(max(spot[1], box[1]), box[3]))


def plan_inside(plan: rampart.Plan, row: list) -> bool:
    spot = plan.place(row[0], row[1])
    nearest = int(np.argmin(np.linalg.norm(plan.points - spot, axis=1)))
    return float((spot - plan.points[nearest]) @ plan.ways[nearest]) < 0.0


def add_flets(builder: MeshBuilder, data: dict, tree: mallorns.Tree, lod: int) -> None:
    scale, stair = data["scale"], data["city"]["stair"]
    for f in tree.flets:
        high = (stair["high"] + UPPER_FLET * f["storey"]) / tree.size
        others = [(round((g["at"][0] - f["at"][0]) / CELL), round((g["at"][1] - f["at"][1]) / CELL)) for g in data["flets"] if g["storey"] == f["storey"] and g["talan"] == f["talan"]]
        ring = mallorns.flet(builder, tree, data["plan"], f, high, others, lod)
        if f["lamp"] and lod < 2:
            corner = max(ring, key=lambda p: math.hypot(p[0] - tree.spot[0], p[2] - tree.spot[1]))
            mallorns.lamp(builder, corner + (sum(ring) / 8 - corner) * 0.12, 0.14, 0.036, lod == 0)
        if f["stands"] and lod < 2:
            mallorns.hall(builder, sum(ring) / 8 + (0.0, 0.002, 0.0), scale, tree.upright, 6.6, 3.5, HALL_GOLD)
    if tree.stair:
        out = data["plan"].place(math.cos(stair_turn(data)), -math.sin(stair_turn(data))) - data["plan"].place(0.0, 0.0)
        treads = 34 if lod == 0 else 14
        mallorns.stair(builder, tree, math.atan2(out[1], out[0]), stair["steps"], stair["rise"] / tree.size, stair["turn"], 2.0, 4.7, treads)
        if not any(f["talan"] for f in tree.flets):
            mallorns.landing(builder, tree, stair["high"] / tree.size, lod)


def stair_turn(data: dict) -> float:
    return next(row["turn"] for row in data["city"]["trees"] if row["stair"])


def add_lamps(builder: MeshBuilder, data: dict, land: rampart.Terrain, lod: int) -> None:
    half = PATH_HALF * data["scale"]
    line = path_lines(data)
    on_path = [rid for rid, row in sorted(data["rooms"].items()) if row["lamp"] and row["roads"] and rid not in (data["gate_room"], data["bridge_room"])]
    courses = [spot for each in line for spot in smoothed(each, 0.05)]
    spots = []
    for rid in on_path:
        nearest = min(range(1, len(courses) - 1), key=lambda i: np.linalg.norm(courses[i] - data["rooms"][rid]["spot"]))
        way = courses[nearest + 1] - courses[nearest - 1]
        spots.append(courses[nearest] + np.array([-way[1], way[0]]) / np.linalg.norm(way) * half * 1.7)
    for x, z, _high in data["city"]["lamps"]:
        spot = data["plan"].place(x, z)
        if abs(spot[0]) > GATE_HALF:
            spots.append(spot)
    for spot in spots:
        mallorns.lamp(builder, np.array([spot[0], land.height(*spot), spot[1]]), 0.30, 0.042, lod == 0)


def build_parts(data: dict, lod: int, great: bool = False) -> list[tuple[str, MeshBuilder]]:
    parts: list[tuple[str, MeshBuilder]] = []

    def part(name: str) -> MeshBuilder:
        parts.append((name, MeshBuilder()))
        return parts[-1][1]

    land = land_of(data, lod)
    land.draw(part("land"))
    add_bridge(part("bridge"), lod)
    gate = part("gate")
    add_gate(gate, data, lod)
    if lod < 2:
        add_gate_posts(part("gate-posts"), data, land, lod)
        add_path(part("path"), data, land, lod)
        add_lamps(part("lamps"), data, land, lod)
    for tree in trees_of(data, land, great):
        trunk = part("trunk:" + tree.name)
        if lod == 0:
            mallorns.bole(trunk, tree, 12 if tree.great else 9, mallorns.BOLE if tree.great else mallorns.BOLE[::2])
            mallorns.branches(trunk, tree)
            mallorns.crown(part("crown:" + tree.name), tree)
        elif lod == 1:
            mallorns.bole(trunk, tree, 7 if tree.great else 4, (mallorns.BOLE[0], mallorns.BOLE[1], mallorns.BOLE[6]) if tree.great else (mallorns.BOLE[0], mallorns.BOLE[6]))
            if tree.great:
                mallorns.plain_branches(trunk, tree)
            mallorns.crown_tiers(part("crown:" + tree.name), tree)
        else:
            if tree.great:
                mallorns.bole(trunk, tree, 3, (mallorns.BOLE[1], mallorns.BOLE[6]))
            mallorns.far_crown(part("crown:" + tree.name), tree)
        if lod < 2 and (tree.flets or tree.stair):
            add_flets(part("flets:" + tree.name), data, tree, lod)
    return parts


def joined(parts: list[tuple[str, MeshBuilder]]) -> MeshBuilder:
    whole = MeshBuilder()
    for _, part in parts:
        base = len(whole.verts)
        whole.verts += part.verts
        whole.norms += part.norms
        whole.cols += part.cols
        whole.indices += [base + i for i in part.indices]
    return whole


def build_lod(data: dict, lod: int, great: bool = False) -> MeshBuilder:
    return joined(build_parts(data, lod, great))


def check_existing(out_dir: Path) -> int:
    expected = input_fingerprint()
    for suffix in ("", "_LOD1", "_LOD2"):
        target = out_dir / f"lorien{suffix}.glb"
        if not target.exists():
            print(f"FAIL: missing {target}", file=sys.stderr)
            return 1
        raw = target.read_bytes()
        jlen = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
        found = doc.get("asset", {}).get("extras", {}).get("lorien_small_fingerprint", "")
        if found != expected:
            print(f"FAIL: {target} fingerprint {found[:12]} != current {expected[:12]}", file=sys.stderr)
            return 1
    print(f"OK: {out_dir / 'lorien.glb'} (+ LOD1/LOD2) matches current town inputs ({expected[:12]})")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default="data/world")
    ap.add_argument("--out", default="assets/house_parts/small_towns")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--great-mallorn", action="store_true", help="draw the great mallorn with its talan; needs an --out of its own")
    args = ap.parse_args()

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    if args.great_mallorn and out_dir.resolve() == (ROOT / "assets/house_parts/small_towns").resolve():
        ap.error("--great-mallorn is a trial: give it an --out outside the installed models")
    if args.check:
        return check_existing(out_dir)

    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir

    data = load_lorien_data(world_dir)
    fp = input_fingerprint()
    trees = trees_of(data, land_of(data, 0), args.great_mallorn)
    extras = {"lorien_small_fingerprint": fp + ("-great-mallorn" if args.great_mallorn else ""), "trees": len(trees),
              "flets": sorted(f["room"] for tree in trees for f in tree.flets),
              "gate_platforms": sorted(p["room"] for p in data["gate"]["platforms"]),
              "gate_tower": data["gate"]["tower"]}
    r0 = write_glb(out_dir / "lorien.glb", build_lod(data, 0, args.great_mallorn), extras)
    r1 = write_glb(out_dir / "lorien_LOD1.glb", build_lod(data, 1, args.great_mallorn), extras)
    r2 = write_glb(out_dir / "lorien_LOD2.glb", build_lod(data, 2, args.great_mallorn), extras)
    print(
        f"lorien (trees={len(trees)}, flets={len(extras['flets'])}): "
        f"LOD0={r0['tris']} tris, LOD1={r1['tris']} tris, LOD2={r2['tris']} tris, "
        f"size={[round(r0['max'][i] - r0['min'][i], 3) for i in range(3)]}, min_y={r0['min'][1]:.4f}"
    )
    if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
        print("FAIL: triangle budget exceeded", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
