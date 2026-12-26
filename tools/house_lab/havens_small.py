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
from tools.house_lab import havens_beacons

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
    h.update(f"havens-small-v2|half={half}\n".encode())
    for rel in (
        "data/house_kit/elven_roofs.json",
        "data/house_kit/elven_looks.json",
        "data/vocab/ground_colours.json",
    ):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    h.update(Path(__file__).read_bytes().replace(b"\r\n", b"\n"))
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
    er = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))
    roofs = er["roofs"]
    ground_colours = json.loads((ROOT / "data/vocab/ground_colours.json").read_text(encoding="utf-8"))["colours"]
    fl = load_frame_land(world_dir)
    wg = load_world_ground(world_dir)

    buildings = []
    quays = []
    all_pts = []
    for rid, r in rows.items():
        if r[4] != 0:
            continue
        cx = float(r[0]) + 0.5 * float(r[2])
        cy = float(r[1]) + 0.5 * float(r[3])
        if cx < spec["x_min"] or cx > spec["x_max"] or cy < spec["y_min"] or cy > spec["y_max"]:
            continue
        x0, x1 = float(r[0]) * CELL, float(r[0] + r[2]) * CELL
        z0, z1 = -float(r[1] + r[3]) * CELL, -float(r[1]) * CELL
        all_pts.append((x0, x1, z0, z1, float(r[5])))
        if rid in roofs:
            rf = roofs[rid]
            wh = rf.get("wall_head", {})
            wcol = srgb_hex(wh["colour"]) if isinstance(wh, dict) and wh.get("colour") else WALL_WHITE
            buildings.append({
                "id": rid,
                "x0": x0,
                "x1": x1,
                "z0": z0,
                "z1": z1,
                "floor": float(r[5]),
                "wall_top": float(rf.get("wall_top", 4.15)),
                "wall_col": wcol,
                "glazing": [p for p in rf["placements"] if p["part"] in ("glass_pane", "glass_frame")],
            })
        elif rid in fl["fronts"]:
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

    return {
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


def add_quays(builder: MeshBuilder, data: dict) -> None:
    for q in data["quays"]:
        x0, z0 = town_to_bed(data, q["x0"], q["z0"])
        x1, z1 = town_to_bed(data, q["x1"], q["z1"])
        cx, cz = 0.5 * (x0 + x1), 0.5 * (z0 + z1)
        by = max(0.06, ground_height(data, cx, cz))
        builder.add_box(x0, 0.0, z0, x1, by + 0.08, z1, QUAY_STONE * 0.92, QUAY_STONE)


def add_harbour_wall(builder: MeshBuilder, data: dict) -> None:
    h = 0.42
    t = 0.16
    edge = INNER_HALF + 0.12
    gate = 1.15
    if data["gate_side"] == "east":
        h1 = max(ground_height(data, edge, -3.0), ground_height(data, edge, -gate)) + h
        h2 = max(ground_height(data, edge, gate), ground_height(data, edge, 3.0)) + h
        builder.add_box(edge - t, 0.0, -edge, edge, h1, -gate, WALL_WHITE * 0.94, WALL_WHITE)
        builder.add_box(edge - t, 0.0, gate, edge, h2, edge, WALL_WHITE * 0.94, WALL_WHITE)
        builder.add_box(edge - t * 1.6, 0.0, -gate - 0.25, edge + 0.08, h1 + 0.22, -gate, WALL_WHITE, ROOF_SLATES[0])
        builder.add_box(edge - t * 1.6, 0.0, gate, edge + 0.08, h2 + 0.22, gate + 0.25, WALL_WHITE, ROOF_SLATES[0])
    else:
        h1 = max(ground_height(data, -3.0, -edge), ground_height(data, -gate, -edge)) + h
        h2 = max(ground_height(data, gate, -edge), ground_height(data, 3.0, -edge)) + h
        builder.add_box(-edge, 0.0, -edge, -gate, h1, -edge + t, WALL_WHITE * 0.94, WALL_WHITE)
        builder.add_box(gate, 0.0, -edge, edge, h2, -edge + t, WALL_WHITE * 0.94, WALL_WHITE)
        builder.add_box(-gate - 0.25, 0.0, -edge - 0.08, -gate, h1 + 0.22, -edge + t * 1.6, WALL_WHITE, ROOF_SLATES[0])
        builder.add_box(gate, 0.0, -edge - 0.08, gate + 0.25, h2 + 0.22, -edge + t * 1.6, WALL_WHITE, ROOF_SLATES[0])


def hall_parts(b: dict, data: dict) -> tuple:
    x0, z0 = town_to_bed(data, b["x0"], b["z0"])
    x1, z1 = town_to_bed(data, b["x1"], b["z1"])
    by = ground_height(data, 0.5 * (x0 + x1), 0.5 * (z0 + z1))
    v = anchor_val(b["id"])
    shade = 0.93 + 0.12 * v
    wcol = np.clip(b["wall_col"] * shade, 0.0, 1.0)
    rcol = np.clip(ROOF_SLATES[int(v * len(ROOF_SLATES)) % len(ROOF_SLATES)] * shade, 0.0, 1.0)
    h_eave = max(0.32, b["wall_top"] * data["scale"] * STEEP * 1.65)
    h_ridge = h_eave + max(0.28, min(x1 - x0, z1 - z0) * 0.72)
    return x0, z0, x1, z1, by, by + h_eave, by + h_ridge, wcol, rcol, v > 0.62


def add_glazed_hall(builder: MeshBuilder, building: dict, data: dict, lod: int) -> None:
    x0, z0, x1, z1, by, eave, _, wall, _, _ = hall_parts(building, data)
    top = eave + max(0.0, building["floor"]) * data["scale"] * STEEP * 1.65
    panes = [p for p in building["glazing"] if p["part"] == "glass_pane"]
    frame = next(p for p in building["glazing"] if p["part"] == "glass_frame")
    glass = srgb_hex(glass_colour())
    frame_colour = srgb_hex(frame["colour"])
    builder.add_box(x0, max(0.0, by - .04), z0, x1, top, z1, wall, glass if lod == 2 else frame_colour)
    if lod == 2:
        return
    scale = data["scale"]
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    for pane in panes:
        x, _, z = pane["origin"]
        width, _, depth = pane["size"]
        px0, pz0 = cx + (x - width / 2) * scale, cz + (z - depth / 2) * scale
        px1, pz1 = cx + (x + width / 2) * scale, cz + (z + depth / 2) * scale
        y = top + .008
        builder.add_fan([np.array([px0, y, pz0]), np.array([px0, y, pz1]),
                         np.array([px1, y, pz1]), np.array([px1, y, pz0])], glass)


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


def add_buildings(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 2:
        bins: dict[tuple[int, int], list[dict]] = {}
        for b in data["buildings"]:
            if b["glazing"]:
                add_glazed_hall(builder, b, data, lod)
                continue
            x0, z0, x1, z1, by, y_eave, y_ridge, _, rcol, spire = hall_parts(b, data)
            cx, cz = 0.5 * (x0 + x1), 0.5 * (z0 + z1)
            key = (int(math.floor((cx + 5.0) / 2.8)), int(math.floor((cz + 5.0) / 2.8)))
            bins.setdefault(key, []).append({"x0": x0, "x1": x1, "z0": z0, "z1": z1, "y0": max(0.0, by - 0.02), "y1": y_ridge})
            if spire:
                builder.add_spire(x0, y_eave, y_ridge, z0, x1, z1, rcol)
        for items in bins.values():
            builder.add_box(
                min(i["x0"] for i in items),
                min(i["y0"] for i in items),
                min(i["z0"] for i in items),
                max(i["x1"] for i in items),
                max(i["y1"] for i in items),
                max(i["z1"] for i in items),
                WALL_WHITE * 0.95,
                ROOF_SLATES[0],
            )
        return

    for b in data["buildings"]:
        if b["glazing"]:
            add_glazed_hall(builder, b, data, lod)
            continue
        x0, z0, x1, z1, by, y_eave, y_ridge, wcol, rcol, spire = hall_parts(b, data)
        builder.add_elven_hall(x0, max(0.0, by - 0.04), z0, x1, y_eave, y_ridge, z1, wcol, rcol, spire=spire)


def build_lod(data: dict, lod: int) -> MeshBuilder:
    b = MeshBuilder()
    steps = 28 if lod == 0 else (18 if lod == 1 else 6)
    add_ground_grid(b, data, steps)
    if lod < 2:
        add_quays(b, data)
    add_harbour_wall(b, data)
    add_buildings(b, data, lod)
    add_lighthouse(b, data, lod)
    return b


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
                  "glazed_halls": [b["id"] for b in data["buildings"] if b["glazing"]]}
        r0 = write_glb(out_dir / f"havens_{h}.glb", build_lod(data, 0), extras)
        r1 = write_glb(out_dir / f"havens_{h}_LOD1.glb", build_lod(data, 1), extras)
        r2 = write_glb(out_dir / f"havens_{h}_LOD2.glb", build_lod(data, 2), extras)
        print(
            f"havens_{h} (buildings={len(data['buildings'])}, quays={len(data['quays'])}): "
            f"LOD0={r0['tris']} tris, LOD1={r1['tris']} tris, LOD2={r2['tris']} tris, "
            f"size={[round(r0['max'][i] - r0['min'][i], 3) for i in range(3)]}, min_y={r0['min'][1]:.4f}"
        )
        if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
            print("FAIL: triangle budget exceeded", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
