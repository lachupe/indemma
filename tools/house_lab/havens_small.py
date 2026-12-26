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
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.shared import grid, map_seed
from tools.house_lab import havens_beacons, havens_halls

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
STEEP = 1.35
RISE = 3.2
LIFT = 0.04
BED_HALF = 5.35
INNER_HALF = 4.55
RIM_INNER = 3.5
RIM_OUTER = 5.25
SLOPE_FADE_IN = 4.35
SLOPE_FADE_OUT = 5.3
LAND_GAIN = 1.05
DRY_EARTH = np.array([0.48, 0.46, 0.40], dtype=np.float64)
PAVED_STONE = np.array([0.74, 0.76, 0.75], dtype=np.float64)
QUAY_STONE = np.array([0.79, 0.81, 0.80], dtype=np.float64)
WALL_WHITE = np.array([0.82, 0.84, 0.83], dtype=np.float64)
ROOF_SLATES = (
    np.array([0.42, 0.49, 0.54], dtype=np.float64),
    np.array([0.48, 0.54, 0.58], dtype=np.float64),
    np.array([0.38, 0.45, 0.51], dtype=np.float64),
    np.array([0.52, 0.57, 0.60], dtype=np.float64),
)
WATER_SEA = np.array([0.24, 0.34, 0.40], dtype=np.float64)
WATER_LAKE = np.array([0.27, 0.37, 0.42], dtype=np.float64)
WHITE_SHIP = np.array([0.93, 0.92, 0.89], dtype=np.float64)
WHITE_DECK = np.array([0.78, 0.79, 0.77], dtype=np.float64)
SAIL_WHITE = np.array([0.96, 0.95, 0.91], dtype=np.float64)
SAIL_CREAM = np.array([0.91, 0.88, 0.79], dtype=np.float64)
QUAY_WET = np.array([0.45, 0.50, 0.49], dtype=np.float64)
BOAT_WOOD = np.array([0.46, 0.35, 0.24], dtype=np.float64)
BOAT_DECK = np.array([0.60, 0.50, 0.36], dtype=np.float64)
SHIP_GOLD = np.array([0.82, 0.67, 0.30], dtype=np.float64)
SHIP_PATCH = np.array([0.36, 0.26, 0.17], dtype=np.float64)
STAIR_RISE = 0.055
STAIR_TREAD = 0.032
STAIR_WIDE = 0.075
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300

LIGHTHOUSE_SPACES = {"harlond": "space:inside-the-lighthouse", "forlond": "space:lighthouse-2"}

HALVES = {
    "harlond": {"cell": (61, -76), "x_min": 33.5, "x_max": 48.0, "y_min": -92.0, "y_max": -73.0, "gate_side": "east"},
    "forlond": {"cell": (50, -76), "x_min": 20.0, "x_max": 35.0, "y_min": -85.5, "y_max": -73.0, "gate_side": "north"},
}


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


def input_fingerprint(half: str) -> str:
    h = hashlib.sha256()
    h.update(f"havens-small-v3|half={half}\n".encode())
    for rel in (
        "data/house_kit/elven_roofs.json",
        "data/house_kit/elven_looks.json",
        "data/vocab/ground_colours.json",
    ):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    for source in (Path(__file__), Path(havens_halls.__file__)):
        h.update(source.read_bytes().replace(b"\r\n", b"\n"))
    h.update(json.dumps(lighthouse_spec(half), sort_keys=True).encode())
    h.update(json.dumps(glass_colour(), sort_keys=True).encode())
    h.update(json.dumps((havens_beacons.BRONZE, havens_beacons.MARBLE, havens_beacons.CRYSTAL)).encode())
    return h.hexdigest()


def lighthouse_spec(half: str) -> dict:
    layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text())
    space = LIGHTHOUSE_SPACES[half]
    return layout["spaces"][space]["portals"]


def glass_colour() -> str:
    return json.loads((ROOT / "data/house_kit/materials.json").read_text())["materials"]["clear_glass"]["colour"]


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
    entry = hdr["frames"]["space:the-grey-havens"]
    per = int(hdr["per"])
    wide = int(entry["wide"]) * per
    deep = int(entry["deep"]) * per
    count = int(entry["count"])
    offset = int(entry["offset"])
    heights = np.frombuffer(body, dtype="<i2", count=count, offset=offset).astype(np.float64).reshape(deep, wide) / 100.0
    waters = np.frombuffer(body, dtype=np.uint8, count=count, offset=offset + 4 * count).reshape(deep, wide)
    cover = np.frombuffer(body, dtype=np.uint8, count=count, offset=int(entry["cover_offset"])).reshape(deep, wide)
    fronts = set()
    for b in entry.get("bodies", []):
        fronts.update(str(r) for r in b.get("fronts", []))
    return {
        "west": float(entry["west"]),
        "north": float(entry["north"]),
        "wide": wide,
        "deep": deep,
        "per": per,
        "heights": heights,
        "waters": waters,
        "cover": cover,
        "fronts": fronts,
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

    def add_elven_hall(self, x0: float, y0: float, z0: float, x1: float, y_eave: float, y_ridge: float, z1: float, wall_col: np.ndarray, roof_col: np.ndarray, spire: bool = False) -> None:
        self.add_box(x0, y0, z0, x1, y_eave, z1, wall_col, wall_col)
        w = x1 - x0
        d = z1 - z0
        over = 0.05
        if w >= d:
            zm = 0.5 * (z0 + z1)
            r0 = np.array([x0 - over, y_ridge, zm])
            r1 = np.array([x1 + over, y_ridge, zm])
            a0 = np.array([x0 - over, y_eave, z0 - over])
            a1 = np.array([x1 + over, y_eave, z0 - over])
            b0 = np.array([x0 - over, y_eave, z1 + over])
            b1 = np.array([x1 + over, y_eave, z1 + over])
            self.add_fan([a0, r0, r1, a1], roof_col)
            self.add_fan([b1, r1, r0, b0], roof_col)
            self.add_fan([np.array([x0, y_eave, z0]), np.array([x0, y_eave, z1]), np.array([x0, y_ridge, zm])], wall_col)
            self.add_fan([np.array([x1, y_eave, z1]), np.array([x1, y_eave, z0]), np.array([x1, y_ridge, zm])], wall_col)
        else:
            xm = 0.5 * (x0 + x1)
            r0 = np.array([xm, y_ridge, z0 - over])
            r1 = np.array([xm, y_ridge, z1 + over])
            a0 = np.array([x0 - over, y_eave, z0 - over])
            a1 = np.array([x0 - over, y_eave, z1 + over])
            b0 = np.array([x1 + over, y_eave, z0 - over])
            b1 = np.array([x1 + over, y_eave, z1 + over])
            self.add_fan([a1, r1, r0, a0], roof_col)
            self.add_fan([b0, r0, r1, b1], roof_col)
            self.add_fan([np.array([x0, y_eave, z0]), np.array([xm, y_ridge, z0]), np.array([x1, y_eave, z0])], wall_col)
            self.add_fan([np.array([x1, y_eave, z1]), np.array([xm, y_ridge, z1]), np.array([x0, y_eave, z1])], wall_col)
        if spire:
            self.add_spire(x0, y_eave, y_ridge, z0, x1, z1, roof_col)

    def add_spire(self, x0: float, y_eave: float, y_ridge: float, z0: float, x1: float, z1: float, roof_col: np.ndarray) -> None:
        xm = 0.5 * (x0 + x1)
        zm = 0.5 * (z0 + z1)
        sr = min(x1 - x0, z1 - z0) * 0.14
        sh = (y_ridge - y_eave) * 0.85
        tip = np.array([xm, y_ridge + sh, zm])
        c0 = np.array([xm - sr, y_ridge - 0.02, zm - sr])
        c1 = np.array([xm + sr, y_ridge - 0.02, zm - sr])
        c2 = np.array([xm + sr, y_ridge - 0.02, zm + sr])
        c3 = np.array([xm - sr, y_ridge - 0.02, zm + sr])
        self.add_fan([c1, c0, tip], roof_col * 1.08)
        self.add_fan([c2, c1, tip], roof_col * 1.08)
        self.add_fan([c3, c2, tip], roof_col * 1.08)
        self.add_fan([c0, c3, tip], roof_col * 1.08)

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
        "asset": {"version": "2.0", "generator": "indemma-havens-small", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "materials": [{
            "name": "HavensSmall",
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


def load_havens_data(world_dir: Path, half: str) -> dict:
    spec = HALVES[half]
    edges = json.loads(gzip.decompress((world_dir / "edges.json.gz").read_bytes()))
    frame = edges["frames"]["space:the-grey-havens"]
    rows = frame["rooms"]
    kit = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))
    ground_colours = json.loads((ROOT / "data/vocab/ground_colours.json").read_text(encoding="utf-8"))["colours"]
    fl = load_frame_land(world_dir)
    wg = load_world_ground(world_dir)

    def within(r: list) -> bool:
        return spec["x_min"] <= float(r[0]) + 0.5 * float(r[2]) <= spec["x_max"] and spec["y_min"] <= float(r[1]) + 0.5 * float(r[3]) <= spec["y_max"]

    buildings = havens_halls.read_halls(rows, edges, kit, CELL, within)
    housed = {storey["room"] for b in buildings for storey in b["storeys"]}
    quays = []
    all_pts = []
    for rid, r in rows.items():
        if r[4] != 0:
            continue
        if not within(r):
            continue
        x0, x1 = float(r[0]) * CELL, float(r[0] + r[2]) * CELL
        z0, z1 = -float(r[1] + r[3]) * CELL, -float(r[1]) * CELL
        all_pts.append((x0, x1, z0, z1, float(r[5])))
        if rid in fl["fronts"] and rid not in housed:
            quays.append({"id": rid, "x0": x0, "x1": x1, "z0": z0, "z1": z1, "floor": float(r[5])})

    bx0 = min(p[0] for p in all_pts)
    bx1 = max(p[1] for p in all_pts)
    bz0 = min(p[2] for p in all_pts)
    bz1 = max(p[3] for p in all_pts)
    scale = min((2.0 * INNER_HALF) / max(bx1 - bx0, 1.0), (2.0 * INNER_HALF) / max(bz1 - bz0, 1.0))
    cx = 0.5 * (bx0 + bx1)
    cz = 0.5 * (bz0 + bz1)
    base_floor = min(0.0, min(p[4] for p in all_pts))
    portal, site = next(iter(lighthouse_spec(half).items()))
    child = edges["frames"][LIGHTHOUSE_SPACES[half]]
    owner, direction = portal.split()
    mouth = child["front"]
    keys = {room.key: str(room.id) for room in map_seed.read_cached(ROOT / "data/map").rooms}
    if mouth["room"] != keys[owner] or mouth["dir"] != direction or f"{mouth['room']}:{direction}" not in frame["models"]:
        raise ValueError(f"missing lighthouse front {portal}")
    x, y = site["at"]
    width, depth = site["size"]
    x0, x1 = (x - width / 2) * CELL, (x + width / 2) * CELL
    z0, z1 = -(y + depth / 2) * CELL, -(y - depth / 2) * CELL
    lighthouse = {"space": LIGHTHOUSE_SPACES[half], "mouth": mouth["room"], "direction": direction,
                  "rect": (x0, z0, x1, z1)}

    data = {
        "half": half,
        "cell": spec["cell"],
        "gate_side": spec["gate_side"],
        "buildings": buildings,
        "lighthouse": lighthouse,
        "quays": quays,
        "ground_colours": ground_colours,
        "fl": fl,
        "wg": wg,
        "scale": scale,
        "cx": cx,
        "cz": cz,
        "base_floor": base_floor,
    }
    for group in havens_halls.group_of(buildings):
        grounds = []
        for b in group:
            x0, z0, x1, z1 = hall_parts(b, data)
            grounds += [ground_height(data, x, z) for x in (x0, (x0 + x1) / 2, x1) for z in (z0, (z0 + z1) / 2, z1)]
        for b in group:
            head = b["wall_head"].get("colour")
            b["ground"], b["foot"] = sum(grounds) / len(grounds), max(0.0, min(grounds) - havens_halls.SINK)
            b["wall_colour"] = srgb_hex(head) if head else WALL_WHITE
    return data


def bed_to_town(data: dict, bx: float, bz: float) -> tuple[float, float]:
    return data["cx"] + bx / data["scale"], data["cz"] + bz / data["scale"]


def town_to_bed(data: dict, tx: float, tz: float) -> tuple[float, float]:
    return (tx - data["cx"]) * data["scale"], (tz - data["cz"]) * data["scale"]


def ground_height(data: dict, bx: float, bz: float) -> float:
    tx, tz = bed_to_town(data, bx, bz)
    fl_h, _, water = sample_frame_land(data["fl"], tx, tz)
    raw = 0.01 if water != 0 else max(0.04, (max(fl_h, 0.0) - data["base_floor"]) * data["scale"] * RISE + LIFT + 0.06)
    edge = max(abs(bx), abs(bz))
    fade = 1.0 - smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, edge)
    return max(0.0, raw * fade)


def ground_colour(data: dict, bx: float, bz: float) -> np.ndarray:
    cell_x = float(data["cell"][0]) + bx / CELL
    cell_y = float(data["cell"][1]) - bz / CELL
    surround = sample_world_ground(data["wg"], cell_x, cell_y) * LAND_GAIN

    tx, tz = bed_to_town(data, bx, bz)
    _, layer, water = sample_frame_land(data["fl"], tx, tz)
    noise = hash2(math.floor(bx * 2.0), math.floor(bz * 2.0))
    if water == 2:
        inside = WATER_SEA * (0.96 + 0.06 * noise)
    elif water != 0:
        inside = WATER_LAKE * (0.96 + 0.06 * noise)
    elif layer in (7, 11, 19, 20, 24):
        inside = PAVED_STONE * (0.95 + 0.07 * noise)
    else:
        field_col = srgb_hex(data["ground_colours"]["FIELD"])
        inside = (field_col * 0.72 + DRY_EARTH * 0.28) * (0.94 + 0.09 * noise) * LAND_GAIN

    edge = max(abs(bx), abs(bz))
    rim_t = smoothstep(RIM_INNER, RIM_OUTER, edge)
    col = inside * (1.0 - rim_t) + surround * rim_t
    return np.clip(col, 0.0, 1.0)


def add_ground_grid(builder: MeshBuilder, data: dict, steps: int) -> None:
    coords = np.linspace(-BED_HALF, BED_HALF, steps + 1)
    n = steps + 1
    hs = np.zeros((n, n), dtype=np.float64)
    cols = np.zeros((n, n, 3), dtype=np.float64)
    for j in range(n):
        for i in range(n):
            hs[j, i] = ground_height(data, float(coords[i]), float(coords[j]))
            cols[j, i] = ground_colour(data, float(coords[i]), float(coords[j]))
    norms = np.zeros((n, n, 3), dtype=np.float64)
    step_w = (2.0 * BED_HALF) / steps
    for j in range(n):
        for i in range(n):
            il, ir = max(0, i - 1), min(n - 1, i + 1)
            ju, jd = max(0, j - 1), min(n - 1, j + 1)
            dx = (hs[j, il] - hs[j, ir]) / max((ir - il) * step_w, 1e-6)
            dz = (hs[ju, i] - hs[jd, i]) / max((jd - ju) * step_w, 1e-6)
            nv = np.array([dx, 1.0, dz], dtype=np.float64)
            norms[j, i] = nv / np.linalg.norm(nv)
    for j in range(steps):
        for i in range(steps):
            p00 = np.array([coords[i], hs[j, i], coords[j]])
            p10 = np.array([coords[i + 1], hs[j, i + 1], coords[j]])
            p01 = np.array([coords[i], hs[j + 1, i], coords[j + 1]])
            p11 = np.array([coords[i + 1], hs[j + 1, i + 1], coords[j + 1]])
            builder.add_tri(p01, p11, p10, cols[j + 1, i], cols[j + 1, i + 1], cols[j, i + 1], norms[j + 1, i], norms[j + 1, i + 1], norms[j, i + 1])
            builder.add_tri(p01, p10, p00, cols[j + 1, i], cols[j, i + 1], cols[j, i], norms[j + 1, i], norms[j, i + 1], norms[j, i])


def add_far_ground(builder: MeshBuilder, data: dict, steps: int) -> None:
    coords = np.linspace(-BED_HALF, BED_HALF, steps + 1)
    reach = BED_HALF / steps
    quays = [(quay_rect(data, q), _quay_top(data, q["id"])) for q in data["quays"]]

    def seen(x: float, z: float) -> tuple[float, np.ndarray]:
        for (x0, z0, x1, z1), top in quays:
            if x0 <= x <= x1 and z0 <= z <= z1:
                return top, QUAY_STONE
        return ground_height(data, x, z), ground_colour(data, x, z)

    def level(j: int, i: int) -> tuple[np.ndarray, np.ndarray]:
        x, z = float(coords[i]), float(coords[j])
        if i in (0, steps) or j in (0, steps):
            return np.array([x, ground_height(data, x, z), z]), ground_colour(data, x, z)
        around = [seen(x + dx, z + dz) for dx in np.linspace(-reach, reach, 9) for dz in np.linspace(-reach, reach, 9)]
        return np.array([x, sum(y for y, _ in around) / len(around), z]), sum(tone for _, tone in around) / len(around)

    held = [[level(j, i) for i in range(steps + 1)] for j in range(steps + 1)]
    for j in range(steps):
        for i in range(steps):
            spots = [held[j + 1][i], held[j + 1][i + 1], held[j][i + 1], held[j][i]]
            havens_halls.face(builder, [spot for spot, _ in spots], havens_halls.UP, None, None, [tone for _, tone in spots])


def add_shore_grid(builder: MeshBuilder, data: dict, steps: int) -> None:
    fine = np.linspace(-BED_HALF, BED_HALF, 2 * steps + 1)
    n = 2 * steps + 1
    wet = [[sample_frame_land(data["fl"], *bed_to_town(data, float(x), float(z)))[2] != 0 for x in fine] for z in fine]
    split = [[len({wet[2 * j + dj][2 * i + di] for dj in range(3) for di in range(3)}) > 1 for i in range(steps)] for j in range(steps)]
    hs = np.array([[ground_height(data, float(x), float(z)) for x in fine] for z in fine])
    cols = np.array([[ground_colour(data, float(x), float(z)) for x in fine] for z in fine])

    def torn(j: int, i: int) -> bool:
        return 0 <= j < steps and 0 <= i < steps and split[j][i]

    for j in range(n):
        for i in range(n):
            if i % 2 and not j % 2 and not (torn(j // 2 - 1, i // 2) and torn(j // 2, i // 2)):
                hs[j, i], cols[j, i] = (hs[j, i - 1] + hs[j, i + 1]) / 2, (cols[j, i - 1] + cols[j, i + 1]) / 2
            elif j % 2 and not i % 2 and not (torn(j // 2, i // 2 - 1) and torn(j // 2, i // 2)):
                hs[j, i], cols[j, i] = (hs[j - 1, i] + hs[j + 1, i]) / 2, (cols[j - 1, i] + cols[j + 1, i]) / 2
    across = np.gradient(hs, fine[1] - fine[0], axis=1)
    down = np.gradient(hs, fine[1] - fine[0], axis=0)
    norms = np.dstack((-across, np.ones_like(hs), -down))
    norms /= np.linalg.norm(norms, axis=2, keepdims=True)

    def cell(j: int, i: int, size: int) -> None:
        spots = [(j + size, i), (j + size, i + size), (j, i + size), (j, i)]
        points = [np.array([fine[b], hs[a, b], fine[a]]) for a, b in spots]
        slants = [np.cross(points[1] - points[0], points[2] - points[0]), np.cross(points[2] - points[0], points[3] - points[0])]
        steep = any(float(slant @ norms[a, b]) < 0.4 * float(np.linalg.norm(slant)) for slant in slants for a, b in spots)
        havens_halls.face(builder, points, havens_halls.UP, None, None if steep else [norms[a, b] for a, b in spots], [cols[a, b] for a, b in spots])

    for j in range(steps):
        for i in range(steps):
            if split[j][i]:
                for dj in (0, 1):
                    for di in (0, 1):
                        cell(2 * j + dj, 2 * i + di, 1)
            else:
                cell(2 * j, 2 * i, 2)


def quay_rect(data: dict, quay: dict) -> tuple[float, float, float, float]:
    return *town_to_bed(data, quay["x0"], quay["z0"]), *town_to_bed(data, quay["x1"], quay["z1"])


def apart(one: tuple, other: tuple) -> bool:
    return one[2] <= other[0] or other[2] <= one[0] or one[3] <= other[1] or other[3] <= one[1]


def vessel_rects(half: str) -> list[tuple[float, float, float, float]]:
    out = []
    for v in harbour_vessel_specs(half)["water"]:
        hx, hz = (v["half_beam"], v["half_len"]) if v["axis"] == "z" else (v["half_len"], v["half_beam"])
        out.append((v["cx"] - hx - 0.25, v["cz"] - hz, v["cx"] + hx + 0.25, v["cz"] + hz))
    return out


def water_edges(data: dict, rect: tuple) -> list[tuple[str, float, float]]:
    x0, z0, x1, z1 = rect
    count = 4
    out = []
    for side, (ox, oz) in havens_halls.SIDES.items():
        low, high = (x0, x1) if ox == 0.0 else (z0, z1)
        line = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
        bays = []
        for i in range(count):
            a, b = low + (high - low) * i / count, low + (high - low) * (i + 1) / count
            at = (a + b) / 2
            x, z = (at, line + oz * 0.06) if ox == 0.0 else (line + ox * 0.06, at)
            inside = any(r[0] < x < r[2] and r[1] < z < r[3] for r in data["quay_rects"])
            if not inside and max(abs(x), abs(z)) < INNER_HALF + 0.1 and sample_frame_land(data["fl"], *bed_to_town(data, x, z))[2] != 0:
                bays.append((a, b))
        out += [(side, a, b) for a, b in havens_halls.merged(bays)]
    return out


def edge_box(builder: MeshBuilder, side: str, line: float, a: float, b: float, back: float, proud: float, y0: float, y1: float, wall: np.ndarray, top: np.ndarray) -> None:
    ox, oz = havens_halls.SIDES[side]
    ends = sorted((line - (ox + oz) * back, line + (ox + oz) * proud))
    if ox == 0.0:
        builder.add_box(a, y0, ends[0], b, y1, ends[1], wall, top)
    else:
        builder.add_box(ends[0], y0, a, ends[1], y1, b, wall, top)


def add_quays(builder: MeshBuilder, data: dict, lod: int) -> None:
    data = {**data, "quay_rects": [quay_rect(data, q) for q in data["quays"]]}
    halls = [hall_parts(b, data) for b in data["buildings"]]
    vessels = vessel_rects(data["half"])
    for q, rect in zip(data["quays"], data["quay_rects"], strict=True):
        x0, z0, x1, z1 = rect
        top = _quay_top(data, q["id"])
        builder.add_box(x0, 0.0, z0, x1, top, z1, QUAY_STONE * 0.92, QUAY_STONE)
        stair = False
        for side, a, b in water_edges(data, rect):
            line = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
            edge_box(builder, side, line, a, b, 0.05, 0.018, top - 0.035, top + 0.02, QUAY_STONE * 0.98, QUAY_STONE * 1.06)
            if lod:
                continue
            edge_box(builder, side, line, a, b, 0.0, 0.008, 0.0, 0.05, QUAY_WET, QUAY_WET)
            count = max(1, round((b - a) / 0.17))
            for i in range(count):
                at = a + (b - a) * (i + 0.5) / count
                edge_box(builder, side, line, at - 0.014, at + 0.014, 0.045, -0.017, top + 0.02, top + 0.075, BOAT_WOOD, SHIP_PATCH)
            count = max(2, math.ceil(top / STAIR_RISE))
            length = count * STAIR_TREAD
            ox, oz = havens_halls.SIDES[side]
            ends = sorted((line, line + (ox + oz) * STAIR_WIDE))
            room = (a + 0.02, ends[0], a + 0.02 + length, ends[1]) if ox == 0.0 else (ends[0], a + 0.02, ends[1], a + 0.02 + length)
            if stair or b - a < length + 0.04 or not all(apart(room, other) for other in (*vessels, *halls, *(r for r in data["quay_rects"] if r != rect))):
                continue
            stair = True
            for i in range(count):
                low = a + 0.02 + i * STAIR_TREAD
                edge_box(builder, side, line, low, low + STAIR_TREAD, 0.0, STAIR_WIDE, 0.0, top * (count - i - 0.5) / count, QUAY_STONE * 0.86, QUAY_STONE * 0.97)


def harbour_vessels_meta(half: str) -> list[str]:
    if half == "harlond":
        return ["white_ship_1707"]
    return ["fishing_boat_1725", "shipyard_1728", "shipyard_1729", "small_boats_1721"]


def harbour_vessel_specs(half: str) -> dict:
    if half == "harlond":
        return {
            "water": [
                {"name": "white_ship_1707", "cx": -4.32, "cz": -0.70, "half_len": 0.98, "half_beam": 0.26, "axis": "z"},
            ],
            "quay": [],
        }
    return {
        "water": [
            {"name": "fishing_boat_1725", "cx": 0.82, "cz": 2.86, "half_len": 0.54, "half_beam": 0.18, "axis": "x"},
            {"name": "small_boat_1721_a", "cx": 1.48, "cz": 1.98, "half_len": 0.17, "half_beam": 0.075, "axis": "z"},
            {"name": "small_boat_1721_b", "cx": 1.92, "cz": 2.02, "half_len": 0.16, "half_beam": 0.07, "axis": "z"},
            {"name": "small_boat_1721_c", "cx": 1.82, "cz": 2.58, "half_len": 0.18, "half_beam": 0.08, "axis": "z"},
            {"name": "shipyard_1729_launched", "cx": -1.62, "cz": 3.68, "half_len": 0.28, "half_beam": 0.12, "axis": "x"},
        ],
        "quay": [
            {"name": "shipyard_1728_repair", "quay_id": "1728", "cx": -0.83, "cz": 2.84, "half_len": 0.30, "half_beam": 0.14, "axis": "x"},
            {"name": "shipyard_1729_ribcage", "quay_id": "1729", "cx": -1.65, "cz": 2.86, "half_len": 0.32, "half_beam": 0.14, "axis": "x"},
        ],
    }


def add_boat_hull(
    builder: MeshBuilder,
    cx: float,
    cz: float,
    half_len: float,
    half_beam: float,
    y0: float,
    y1: float,
    hull_col: np.ndarray,
    deck_col: np.ndarray,
    axis: str = "z",
) -> None:
    def ring(hl: float, hb: float, y: float) -> list[np.ndarray]:
        if axis == "z":
            pts = (
                (cx, cz - hl),
                (cx - hb, cz - hl * 0.56),
                (cx - hb, cz + hl * 0.56),
                (cx, cz + hl),
                (cx + hb, cz + hl * 0.56),
                (cx + hb, cz - hl * 0.56),
            )
        else:
            pts = (
                (cx - hl, cz),
                (cx - hl * 0.56, cz + hb),
                (cx + hl * 0.56, cz + hb),
                (cx + hl, cz),
                (cx + hl * 0.56, cz - hb),
                (cx - hl * 0.56, cz - hb),
            )
        return [np.array([px, y, pz], dtype=np.float64) for px, pz in pts]

    bot = ring(half_len * 0.86, half_beam * 0.78, y0)
    top = ring(half_len, half_beam, y1)
    builder.add_fan(top, deck_col)
    for i in range(len(top)):
        j = (i + 1) % len(top)
        builder.add_fan([bot[i], bot[j], top[j], top[i]], hull_col)


def add_mast_sail(
    builder: MeshBuilder,
    mx: float,
    mz: float,
    y0: float,
    top_y: float,
    mast_r: float,
    yard_y: float,
    yard_half: float,
    sail_h: float,
    sail_billow: float,
    mast_col: np.ndarray,
    sail_col: np.ndarray,
    axis: str = "x",
    lateen: bool = False,
) -> None:
    builder.add_box(mx - mast_r, y0, mz - mast_r, mx + mast_r, top_y, mz + mast_r, mast_col)
    yr = max(0.010, mast_r * 0.55)
    thick = max(0.016, sail_billow * 0.5)
    if lateen:
        s0 = mz - yard_half
        s1 = mz + yard_half
        y_lo = yard_y - sail_h
        builder.add_box(mx - yr, yard_y - yr, s0, mx + yr, yard_y + yr * 1.6, s1, mast_col)
        builder.add_box(mx + mast_r, y_lo, s0 + 0.02, mx + mast_r + thick, yard_y - 0.02, s1 - 0.02, sail_col)
        return
    if axis == "x":
        builder.add_box(mx - yard_half, yard_y - yr, mz - yr, mx + yard_half, yard_y + yr, mz + yr, mast_col)
        builder.add_box(
            mx - yard_half * 0.90,
            yard_y - sail_h,
            mz + mast_r,
            mx + yard_half * 0.90,
            yard_y - yr * 0.5,
            mz + mast_r + thick,
            sail_col,
        )
    else:
        builder.add_box(mx - yr, yard_y - yr, mz - yard_half, mx + yr, yard_y + yr, mz + yard_half, mast_col)
        builder.add_box(
            mx + mast_r,
            yard_y - sail_h,
            mz - yard_half * 0.90,
            mx + mast_r + thick,
            yard_y - yr * 0.5,
            mz + yard_half * 0.90,
            sail_col,
        )


def _quay_top(data: dict, quay_id: str) -> float:
    for q in data["quays"]:
        if q["id"] == quay_id:
            x0, z0, x1, z1 = quay_rect(data, q)
            return max(0.06, ground_height(data, 0.5 * (x0 + x1), 0.5 * (z0 + z1))) + 0.08
    return 0.14


def add_harbour_vessels(builder: MeshBuilder, data: dict, lod: int) -> None:
    if data["half"] == "harlond":
        spec = harbour_vessel_specs("harlond")["water"][0]
        cx, cz = spec["cx"], spec["cz"]
        add_boat_hull(builder, cx, cz, spec["half_len"], spec["half_beam"], 0.0, 0.22, WHITE_SHIP, WHITE_DECK, axis="z")
        builder.add_box(cx - 0.19, 0.20, -1.62, cx + 0.19, 0.26, -1.12, WHITE_SHIP, WHITE_DECK)
        builder.add_box(cx - 0.19, 0.20, -0.24, cx + 0.19, 0.26, 0.22, WHITE_SHIP, WHITE_DECK)
        if lod == 0:
            builder.add_box(cx - 0.06, 0.20, 0.18, cx + 0.06, 0.36, 0.32, WHITE_SHIP)
            builder.add_box(cx - 0.05, 0.34, 0.28, cx + 0.05, 0.48, 0.40, WHITE_SHIP)
            builder.add_box(cx - 0.032, 0.42, 0.38, cx + 0.032, 0.48, 0.44, SHIP_GOLD)
            for bz in (-0.82, -0.58):
                builder.add_box(cx + spec["half_beam"], 0.16, bz - 0.04, -3.84, 0.20, bz + 0.04, WHITE_DECK)
        else:
            builder.add_box(cx - 0.055, 0.20, 0.20, cx + 0.055, 0.46, 0.38, WHITE_SHIP)
            builder.add_box(cx - 0.032, 0.41, 0.36, cx + 0.032, 0.47, 0.43, SHIP_GOLD)
        add_mast_sail(builder, cx, -0.70, 0.20, 1.04, 0.024, 0.72, 0.34, 0.34, 0.04, WHITE_SHIP, SAIL_WHITE, axis="x")
        builder.add_box(cx - 0.03, 1.03, -0.73, cx + 0.03, 1.08, -0.67, SHIP_GOLD)
        add_mast_sail(builder, cx, 0.02, 0.20, 0.88, 0.020, 0.62, 0.26, 0.26, 0.036, WHITE_SHIP, SAIL_WHITE, axis="x")
        if lod == 0:
            builder.add_box(cx - 0.18, 0.76, 0.008, cx + 0.18, 0.785, 0.032, WHITE_SHIP)
            builder.add_box(cx - 0.16, 0.66, 0.036, cx + 0.16, 0.76, 0.056, SAIL_WHITE)
        add_mast_sail(builder, cx, -1.36, 0.20, 0.78, 0.018, 0.72, 0.21, 0.36, 0.036, WHITE_SHIP, SAIL_WHITE, lateen=True)
        return

    specs = harbour_vessel_specs("forlond")
    fish = specs["water"][0]
    add_boat_hull(builder, fish["cx"], fish["cz"], fish["half_len"], fish["half_beam"], 0.0, 0.18, BOAT_WOOD, BOAT_DECK, axis="x")
    for mx, mh, sy, sh in (
        (0.46, 0.64, 0.54, 0.24),
        (0.70, 0.78, 0.66, 0.30),
        (0.94, 0.76, 0.64, 0.28),
        (1.18, 0.62, 0.52, 0.22),
    ):
        add_mast_sail(builder, mx, fish["cz"], 0.16, mh, 0.016, sy, 0.14, sh, 0.032, BOAT_WOOD, SAIL_CREAM, axis="z")
    if lod == 0:
        for sz in (-1.0, 1.0):
            builder.add_box(0.48, 0.12, fish["cz"] + sz * 0.165 - 0.015, 1.16, 0.21, fish["cz"] + sz * 0.165 + 0.015, SHIP_PATCH)

    qy28 = _quay_top(data, "1728")
    r28 = specs["quay"][0]
    add_boat_hull(builder, r28["cx"], r28["cz"], r28["half_len"], r28["half_beam"], qy28, qy28 + 0.18, WHITE_SHIP, WHITE_DECK, axis="x")
    builder.add_box(r28["cx"] - 0.11, qy28 + 0.06, r28["cz"] + 0.125, r28["cx"] + 0.09, qy28 + 0.15, r28["cz"] + 0.16, SHIP_PATCH)
    builder.add_box(r28["cx"] - 0.02, qy28 + 0.16, r28["cz"] - 0.02, r28["cx"] + 0.02, qy28 + 0.42, r28["cz"] + 0.02, WHITE_SHIP)
    builder.add_box(-1.06, qy28, 3.02, -0.60, qy28 + 0.06, 3.16, BOAT_DECK)
    for sx in (-1.04, -0.62):
        builder.add_box(sx - 0.02, qy28 + 0.05, 3.04, sx + 0.02, qy28 + 0.26, 3.14, BOAT_DECK)
    builder.add_box(-1.06, qy28 + 0.20, 3.02, -0.60, qy28 + 0.25, 3.16, BOAT_WOOD)

    qy29 = _quay_top(data, "1729")
    r29 = specs["quay"][1]
    builder.add_box(r29["cx"] - 0.30, qy29, r29["cz"] - 0.035, r29["cx"] + 0.30, qy29 + 0.08, r29["cz"] + 0.035, BOAT_WOOD)
    builder.add_box(r29["cx"] + 0.26, qy29 + 0.06, r29["cz"] - 0.03, r29["cx"] + 0.33, qy29 + 0.34, r29["cz"] + 0.03, WHITE_SHIP)
    rib_offsets = (-0.22, -0.11, 0.0, 0.11, 0.22) if lod == 0 else (-0.20, 0.0, 0.20)
    for dx in rib_offsets:
        rx = r29["cx"] + dx
        builder.add_box(rx - 0.015, qy29 + 0.04, r29["cz"] - 0.10, rx + 0.015, qy29 + 0.075, r29["cz"] + 0.10, BOAT_WOOD)
        for sz in (-1.0, 1.0):
            builder.add_box(rx - 0.018, qy29 + 0.06, r29["cz"] + sz * 0.10 - 0.022, rx + 0.018, qy29 + 0.22, r29["cz"] + sz * 0.10 + 0.022, BOAT_DECK)

    launched = specs["water"][4]
    add_boat_hull(builder, launched["cx"], launched["cz"], launched["half_len"], launched["half_beam"], 0.0, 0.15, WHITE_SHIP, WHITE_DECK, axis="x")

    for spec, hull_c, deck_c, sail_c, mh in (
        (specs["water"][1], WHITE_SHIP, WHITE_DECK, SAIL_WHITE, 0.44),
        (specs["water"][2], BOAT_WOOD, BOAT_DECK, SAIL_CREAM, 0.42),
        (specs["water"][3], WHITE_SHIP, WHITE_DECK, SAIL_WHITE, 0.48),
    ):
        add_boat_hull(builder, spec["cx"], spec["cz"], spec["half_len"], spec["half_beam"], 0.0, 0.11, hull_c, deck_c, axis="z")
        add_mast_sail(builder, spec["cx"], spec["cz"], 0.10, mh, 0.013, mh - 0.08, 0.095, 0.18, 0.026, hull_c, sail_c, axis="x")


def add_tower(builder: MeshBuilder, cx: float, cz: float, radius: float, top: float, lod: int) -> None:
    sides = (8, 6, 4)[lod]
    turn = 0.5 if lod != 1 else 0.0
    rays = [(math.cos(math.tau * (i + turn) / sides), math.sin(math.tau * (i + turn) / sides)) for i in range(sides)]
    shaft = radius * 0.86
    rings = [(0.0, radius), (0.10, radius), (0.13, shaft), (top - 0.05, shaft), (top - 0.03, radius), (top, radius)] if lod == 0 else [(0.0, shaft), (top, shaft)]
    roof = [(top, radius * 1.12), (top + 0.10, radius * 0.62), (top + 0.30, 0.0)] if lod < 2 else [(top, radius * 1.12), (top + 0.30, 0.0)]
    if lod == 0:
        roof.insert(0, (top - 0.012, radius * 0.9))
    for course, tone in ((rings, WALL_WHITE), (roof, ROOF_SLATES[0])):
        for (y0, r0), (y1, r1) in zip(course, course[1:], strict=False):
            for i, (ax, az) in enumerate(rays):
                bx, bz = rays[(i + 1) % sides]
                corners = [np.array([cx + ax * r0, y0, cz + az * r0]), np.array([cx + bx * r0, y0, cz + bz * r0]),
                           np.array([cx + bx * r1, y1, cz + bz * r1]), np.array([cx + ax * r1, y1, cz + az * r1])]
                if r1 == 0.0:
                    corners.pop()
                drop = y1 - y0
                facing = np.array([(ax + bx) * drop, 2.0 * (r0 - r1), (az + bz) * drop])
                havens_halls.face(builder, corners, facing, tone)
    if lod == 0:
        flat = shaft * math.cos(math.pi / sides)
        for ox, oz in havens_halls.SIDES.values():
            at = [np.array([cx + ox * (flat + 0.006) + oz * a, y, cz + oz * (flat + 0.006) + ox * a]) for a, y in
                  ((-0.022, top - 0.24), (0.022, top - 0.24), (0.022, top - 0.14), (0.0, top - 0.10), (-0.022, top - 0.14))]
            havens_halls.face(builder, at, np.array([ox, 0.0, oz]), havens_halls.PANE)


def add_harbour_wall(builder: MeshBuilder, data: dict, lod: int) -> None:
    h = 0.42
    t = 0.16
    edge = INNER_HALF + 0.12
    gate = 1.15
    east = data["gate_side"] == "east"
    radius = 0.15

    def height(low: float, high: float) -> float:
        return max(ground_height(data, *((edge, at) if east else (at, -edge))) for at in (low, high)) + h

    def run(low: float, high: float, proud: float, y0: float, y1: float, wall: np.ndarray, top: np.ndarray) -> None:
        if east:
            builder.add_box(edge - t - proud, y0, low, edge + proud, y1, high, wall, top)
        else:
            builder.add_box(low, y0, -edge - proud, high, y1, -edge + t + proud, wall, top)

    for low, high, top, sign in ((-edge, -gate, height(-3.0, -gate), -1.0), (gate, edge, height(gate, 3.0), 1.0)):
        run(low, high, 0.0, 0.0, top - (0.045 if lod < 2 else 0.0), WALL_WHITE * 0.94, WALL_WHITE)
        if lod < 2:
            run(low, high, 0.028, top - 0.045, top, WALL_WHITE * 1.02, WALL_WHITE * 1.06)
        if lod == 0:
            run(low, high, 0.022, 0.0, 0.09, WALL_WHITE * 0.86, WALL_WHITE * 0.92)
            count = round((high - low) / 0.6)
            for i in range(1, count):
                at = low + (high - low) * i / count
                run(at - 0.045, at + 0.045, 0.02, 0.09, top - 0.045, WALL_WHITE * 0.99, WALL_WHITE)
        spots = [(sign * (gate + radius), 0.22, radius)] + ([(sign * (edge - 0.09), 0.10, 0.13)] if lod < 2 else [])
        for at, over, wide in spots:
            line = edge - t / 2
            add_tower(builder, *((line, at) if east else (at, -line)), wide, top + over, lod)


def hall_parts(b: dict, data: dict) -> tuple[float, float, float, float]:
    x0, z0, x1, z1 = b["rect"]
    return *town_to_bed(data, x0, z0), *town_to_bed(data, x1, z1)


def add_glazing(builder: MeshBuilder, building: dict, place: havens_halls.HallPlace, data: dict, lod: int) -> None:
    x0, z0, x1, z1 = hall_parts(building, data)
    top = place.height(havens_halls.WALL_TOP)
    frame = next(p for p in building["glazing"] if p["part"] == "glass_frame")
    glass = srgb_hex(glass_colour())
    if lod == 2:
        builder.add_box(x0, place.foot, z0, x1, top, z1, place.wall_colour, glass)
        return

    def sheet(ax: float, az: float, bx: float, bz: float, y: float, colour: np.ndarray) -> None:
        havens_halls.face(builder, [np.array([ax, y, az]), np.array([ax, y, bz]), np.array([bx, y, bz]), np.array([bx, y, az])], havens_halls.UP, colour)

    sheet(x0, z0, x1, z1, top, srgb_hex(frame["colour"]))
    for pane in building["glazing"]:
        if pane["part"] != "glass_pane":
            continue
        x, _, z = pane["origin"]
        width, _, depth = pane["size"]
        near, far = place.at(x - width / 2, 0.0, z - depth / 2), place.at(x + width / 2, 0.0, z + depth / 2)
        sheet(near[0], near[2], far[0], far[2], top + 0.008, glass)


def lighthouse_geometry(data: dict) -> tuple:
    a, b, c, d = data["lighthouse"]["rect"]
    x0, z0 = town_to_bed(data, a, b)
    x1, z1 = town_to_bed(data, c, d)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    radius = min(x1 - x0, z1 - z0) * .36
    by = ground_height(data, cx, cz)
    height = 2.15 if data["half"] == "harlond" else 1.75
    return cx, cz, radius, by, height


def add_lighthouse(builder: MeshBuilder, data: dict, lod: int) -> None:
    cx, cz, radius, base, height = lighthouse_geometry(data)
    sides = (12, 8, 4)[lod]
    angles = [math.tau * (i + .5) / sides for i in range(sides)]
    rays = [(math.cos(a), math.sin(a)) for a in angles]
    marble = np.asarray(havens_beacons.MARBLE)
    bronze = np.asarray(havens_beacons.BRONZE)
    crystal = np.asarray(havens_beacons.CRYSTAL)
    slate = ROOF_SLATES[0]

    def loop(y, r):
        return [np.array([cx + rx * r, y, cz + rz * r]) for rx, rz in rays]

    def shell(y0, r0, y1, r1, colour, cap=False):
        low, high = loop(y0, r0), loop(y1, r1)
        for i in range(sides):
            j = (i + 1) % sides
            builder.add_fan([low[i], high[i], high[j], low[j]], colour)
        if cap and r1 > 0:
            builder.add_fan(high[::-1], colour)

    def y(fraction):
        return base + fraction * height

    shell(0.0, radius, y(.09), radius, marble * .88)
    shell(y(.09), radius, y(.20), radius * .64, marble)
    shell(y(.20), radius * .64, y(.57), radius * .43, marble)
    shell(y(.57), radius * .43, y(.65), radius * .63, marble)
    shell(y(.65), radius * .63, y(.70), radius * .63, slate, cap=True)
    if lod == 2:
        shell(y(.70), radius * .50, y(.84), radius * .50, crystal)
    else:
        for rx, rz in rays:
            x, z = cx + rx * radius * .53, cz + rz * radius * .53
            half = radius * .075
            builder.add_box(x - half, y(.70), z - half, x + half, y(.84), z + half, marble)
        support = bronze if data["half"] == "harlond" else marble
        shell(y(.70), radius * .19, y(.735), radius * .14, support)
        shell(y(.735), 0.0, y(.775), radius * .24, crystal)
        shell(y(.775), radius * .24, y(.815), 0.0, crystal)
    shell(y(.84), radius * .67, y(.89), radius * .67, slate)
    shell(y(.89), radius * .67, y(1.0), 0.0, slate)


FAR_HOUSES = 9


def add_buildings(builder: MeshBuilder, data: dict, lod: int) -> None:
    places = [havens_halls.HallPlace(b, data["buildings"], data) for b in data["buildings"]]
    for place in places:
        if lod < 2:
            havens_halls.add_hall(builder, place, lod)
        if place.hall["glazing"]:
            add_glazing(builder, place.hall, place, data, lod)
    if lod == 2:
        for house in havens_halls.far_houses(places, FAR_HOUSES):
            havens_halls.add_far_house(builder, house)


def lod_parts(data: dict, lod: int) -> list[tuple[str, object]]:
    ground = (add_shore_grid, add_ground_grid, add_far_ground)[lod]
    parts = [("ground", lambda b: ground(b, data, (28, 18, 5)[lod]))]
    if lod < 2:
        parts += [("quays", lambda b: add_quays(b, data, lod)), ("vessels", lambda b: add_harbour_vessels(b, data, lod))]
    return [*parts, ("wall", lambda b: add_harbour_wall(b, data, lod)), ("halls", lambda b: add_buildings(b, data, lod)), ("lighthouse", lambda b: add_lighthouse(b, data, lod))]


def build_lod(data: dict, lod: int) -> MeshBuilder:
    b = MeshBuilder()
    for _, draw in lod_parts(data, lod):
        draw(b)
    return b


def triangle_split(data: dict, lod: int) -> dict[str, int]:
    split = {}
    for name, draw in lod_parts(data, lod):
        b = MeshBuilder()
        draw(b)
        split[name] = b.tri_count()
    return split


def check_existing(out_dir: Path, half: str) -> int:
    expected = input_fingerprint(half)
    name = f"havens_{half}"
    for suffix in ("", "_LOD1", "_LOD2"):
        target = out_dir / f"{name}{suffix}.glb"
        if not target.exists():
            print(f"FAIL: missing {target}", file=sys.stderr)
            return 1
        raw = target.read_bytes()
        jlen = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
        found = doc.get("asset", {}).get("extras", {}).get("havens_small_fingerprint", "")
        if found != expected:
            print(f"FAIL: {target} fingerprint {found[:12]} != current {expected[:12]}", file=sys.stderr)
            return 1
    print(f"OK: {out_dir / name}.glb (+ LOD1/LOD2) matches current town inputs ({expected[:12]})")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default="data/world")
    ap.add_argument("--out", default="assets/house_parts/small_towns")
    ap.add_argument("--half", choices=("harlond", "forlond", "both"), default="both")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    halves = ("harlond", "forlond") if args.half == "both" else (args.half,)
    if args.check:
        rc = 0
        for h in halves:
            rc |= check_existing(out_dir, h)
        return rc

    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir

    for h in halves:
        data = load_havens_data(world_dir, h)
        fp = input_fingerprint(h)
        extras = {"havens_small_fingerprint": fp, "half": h, "buildings": len(data["buildings"]),
                  "lighthouse": data["lighthouse"]["space"],
                  "glazed_halls": [b["id"] for b in data["buildings"] if b["glazing"]],
                  "vessels": harbour_vessels_meta(h)}
        built = [build_lod(data, lod) for lod in range(3)]
        counts = [b.tri_count() for b in built]
        if any(count > limit for count, limit in zip(counts, (LOD0_LIMIT, LOD1_LIMIT, LOD2_LIMIT), strict=True)):
            print(f"FAIL: triangle budget exceeded: havens_{h} {counts} {[triangle_split(data, lod) for lod in range(3)]}", file=sys.stderr)
            return 1
        made = [write_glb(out_dir / f"havens_{h}{suffix}.glb", b, extras) for suffix, b in zip(("", "_LOD1", "_LOD2"), built, strict=True)]
        print(f"havens_{h} (buildings={len(data['buildings'])}, quays={len(data['quays'])}): size={[round(made[0]['max'][i] - made[0]['min'][i], 3) for i in range(3)]}")
        for lod in range(3):
            print(f"  LOD{lod} {counts[lod]}: {triangle_split(data, lod)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
