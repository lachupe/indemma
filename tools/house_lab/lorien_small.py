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

from bake.shared import grid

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
MOSS_WALL = np.array([0.52, 0.56, 0.44], dtype=np.float64)
BRIDGE_WHITE = np.array([0.84, 0.85, 0.82], dtype=np.float64)
TRUNK_SILVER = np.array([0.74, 0.76, 0.73], dtype=np.float64)
FLET_WOOD = np.array([0.62, 0.52, 0.38], dtype=np.float64)
LAMP_GOLD = np.array([0.92, 0.80, 0.44], dtype=np.float64)
LEAF_GOLDS = (
    np.array([0.76, 0.64, 0.28], dtype=np.float64),
    np.array([0.69, 0.58, 0.24], dtype=np.float64),
    np.array([0.81, 0.70, 0.34], dtype=np.float64),
    np.array([0.62, 0.56, 0.27], dtype=np.float64),
)
WATER_TONE = np.array([0.28, 0.40, 0.42], dtype=np.float64)
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300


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
    h.update(b"lorien-small-v1\n")
    for rel in ("data/vocab/ground_colours.json",):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    return h.hexdigest()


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

    def add_mallorn(self, cx: float, by: float, cz: float, height: float, crown_r: float, col: np.ndarray, has_flet: bool, lod: int) -> None:
        sides = 6 if lod == 0 else (5 if lod == 1 else 4)
        trunk_r = crown_r * 0.14
        canopy_y = by + height * 0.56
        self.add_prism(cx, cz, max(0.0, by - 0.05), canopy_y + 0.15, trunk_r * 1.35, trunk_r * 0.85, sides, TRUNK_SILVER, cap_top=False)
        if has_flet and lod < 2:
            flet_y = by + height * 0.48
            self.add_prism(cx, cz, flet_y, flet_y + 0.08, crown_r * 0.42, crown_r * 0.44, sides, FLET_WOOD, cap_top=True)
            if lod == 0:
                self.add_box(cx - 0.08, flet_y + 0.08, cz - 0.08, cx + 0.08, flet_y + 0.22, cz + 0.08, LAMP_GOLD, LAMP_GOLD)
        if lod == 2:
            self.add_prism(cx, cz, canopy_y, by + height, crown_r, crown_r * 0.25, sides, col, cap_top=True)
            return
        tier_h = (by + height - canopy_y)
        self.add_prism(cx, cz, canopy_y, canopy_y + tier_h * 0.48, crown_r * 0.88, crown_r, sides, col * 0.94, cap_top=True)
        self.add_prism(cx, cz, canopy_y + tier_h * 0.40, by + height, crown_r * 0.86, crown_r * 0.22, sides, col * 1.04, cap_top=True)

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

    upper = {rid: r for rid, r in rows.items() if r[4] >= 1}
    trees = [{"id": "great-mallorn", "bx": 0.0, "bz": -0.25, "storey": 3, "flet": True}]
    seen = {(0, 0)}
    for rid, r in sorted(upper.items(), key=lambda kv: (-kv[1][4], int(kv[0]))):
        tx = (float(r[0]) + 0.5 * float(r[2])) * CELL
        tz = -(float(r[1]) + 0.5 * float(r[3])) * CELL
        bx, bz = (tx - cx) * scale, (tz - cz) * scale
        if math.hypot(bx, bz) > 3.65:
            continue
        key = (round(bx * 1.4), round(bz * 1.4))
        if key in seen:
            continue
        seen.add(key)
        trees.append({"id": rid, "bx": bx, "bz": bz, "storey": int(r[4]), "flet": True})

    for rid, r in sorted(s0.items(), key=lambda kv: int(kv[0])):
        if len(trees) >= 22:
            break
        tx = (float(r[0]) + 0.5 * float(r[2])) * CELL
        tz = -(float(r[1]) + 0.5 * float(r[3])) * CELL
        bx, bz = (tx - cx) * scale, (tz - cz) * scale
        if math.hypot(bx, bz) > 3.55 or (bz > 2.4 and abs(bx) < 1.2):
            continue
        key = (round(bx * 1.2), round(bz * 1.2))
        if key in seen:
            continue
        seen.add(key)
        trees.append({"id": rid, "bx": bx, "bz": bz, "storey": 0, "flet": False})

    return {
        "trees": trees,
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
    r = math.hypot(bx, bz)
    if 3.95 < r < 4.55 and not (bz > 3.0 and abs(bx) < 0.9):
        inside = inside * 0.72 + WATER_TONE * 0.28
    edge = max(abs(bx), abs(bz))
    rim_t = smoothstep(RIM_INNER, RIM_OUTER, edge)
    return np.clip(inside * (1.0 - rim_t) + surround * rim_t, 0.0, 1.0)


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


def add_ring_and_bridge(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 2:
        return
    segs = 20 if lod == 0 else 12
    r_in, r_out = 3.65, 3.92
    for k in range(segs):
        a0 = 2.0 * math.pi * k / segs
        a1 = 2.0 * math.pi * (k + 1) / segs
        am = 0.5 * (a0 + a1)
        if math.sin(am) > 0.88 and abs(math.cos(am)) < 0.35:
            continue
        x0i, z0i = r_in * math.cos(a0), r_in * math.sin(a0)
        x1i, z1i = r_in * math.cos(a1), r_in * math.sin(a1)
        x0o, z0o = r_out * math.cos(a0), r_out * math.sin(a0)
        x1o, z1o = r_out * math.cos(a1), r_out * math.sin(a1)
        h = ground_height(data, 0.5 * (x0i + x1i), 0.5 * (z0i + z1i)) + 0.44
        p0, p1, p2, p3 = np.array([x0i, 0.0, z0i]), np.array([x1i, 0.0, z1i]), np.array([x1o, 0.0, z1o]), np.array([x0o, 0.0, z0o])
        q0, q1, q2, q3 = np.array([x0i, h, z0i]), np.array([x1i, h, z1i]), np.array([x1o, h, z1o]), np.array([x0o, h, z0o])
        builder.add_fan([q0, q1, q2, q3], MOSS_WALL * 1.05)
        builder.add_fan([p0, p1, q1, q0], MOSS_WALL * 0.92)
        builder.add_fan([p2, p3, q3, q2], MOSS_WALL)
        builder.add_fan([p3, p0, q0, q3], MOSS_WALL * 0.96)
        builder.add_fan([p1, p2, q2, q1], MOSS_WALL * 0.96)
    builder.add_box(-0.78, 0.0, 3.60, -0.52, 0.85, 3.96, BRIDGE_WHITE, BRIDGE_WHITE)
    builder.add_box(0.52, 0.0, 3.60, 0.78, 0.85, 3.96, BRIDGE_WHITE, BRIDGE_WHITE)
    builder.add_box(-0.56, 0.0, 3.85, 0.56, 0.16, 4.85, BRIDGE_WHITE * 0.95, BRIDGE_WHITE)


def build_lod(data: dict, lod: int) -> MeshBuilder:
    b = MeshBuilder()
    steps = 26 if lod == 0 else (16 if lod == 1 else 6)
    add_ground_grid(b, data, steps)
    add_ring_and_bridge(b, data, lod)
    trees = data["trees"] if lod < 2 else data["trees"][:10]
    for t in trees:
        v = anchor_val(t["id"])
        by = ground_height(data, t["bx"], t["bz"])
        h = (1.65 + 0.55 * t["storey"] + 0.35 * v) * (1.15 if t["flet"] else 0.85)
        cr = 0.62 + 0.22 * v + (0.14 if t["flet"] else 0.0)
        col = LEAF_GOLDS[int(v * len(LEAF_GOLDS)) % len(LEAF_GOLDS)]
        b.add_mallorn(t["bx"], by, t["bz"], h, cr, col, t["flet"], lod)
    return b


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
    args = ap.parse_args()

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    if args.check:
        return check_existing(out_dir)

    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir

    data = load_lorien_data(world_dir)
    fp = input_fingerprint()
    extras = {"lorien_small_fingerprint": fp, "trees": len(data["trees"])}
    r0 = write_glb(out_dir / "lorien.glb", build_lod(data, 0), extras)
    r1 = write_glb(out_dir / "lorien_LOD1.glb", build_lod(data, 1), extras)
    r2 = write_glb(out_dir / "lorien_LOD2.glb", build_lod(data, 2), extras)
    print(
        f"lorien (trees={len(data['trees'])}): "
        f"LOD0={r0['tris']} tris, LOD1={r1['tris']} tris, LOD2={r2['tris']} tris, "
        f"size={[round(r0['max'][i] - r0['min'][i], 3) for i in range(3)]}, min_y={r0['min'][1]:.4f}"
    )
    if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
        print("FAIL: triangle budget exceeded", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
