from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/harlond_civic"

MARBLE = "e6e3da"
MARBLE_VEIN = "b8b4aa"
MARBLE_DARK = "949088"
BRASS = "c79e3e"
SILVER = "bfc7cf"
OAK = "7c5c3c"
OAK_DARK = "523b26"
PALE_WOOD = "b59c78"
PARCHMENT = "ded1ae"
MAP_INK = "423b32"
MAP_SEA = "6991a8"
MAP_LAND = "c7ba94"
TAR_HEMP = "5c4a36"
COARSE_ROPE = "9e855c"
ELVEN_ROPE = "b8c2c7"
IRON = "3d434a"
LANTERN_GLOW = "e6ba55"
BOTTLE_GREEN = "38734b"
BOTTLE_AMBER = "b57028"
FLETCH_WHITE = "e0dcd2"


def _box(mesh: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, colour: str) -> None:
    paint = srgb_hex(colour)
    p = [
        np.array([x0, y0, z0]), np.array([x1, y0, z0]), np.array([x1, y1, z0]), np.array([x0, y1, z0]),
        np.array([x0, y0, z1]), np.array([x1, y0, z1]), np.array([x1, y1, z1]), np.array([x0, y1, z1]),
    ]
    for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
        mesh.add_fan([p[i] for i in face], paint)


def _cylinder(mesh: MeshBuilder, a: tuple[float, float, float], b: tuple[float, float, float], r0: float, r1: float, colour: str, sides: int = 10) -> None:
    pa, pb = np.array(a, float), np.array(b, float)
    axis = pb - pa
    axis = axis / np.linalg.norm(axis)
    u = np.cross(axis, [1.0, 0.0, 0.0] if abs(axis[0]) < 0.9 else [0.0, 1.0, 0.0])
    u = u / np.linalg.norm(u)
    v = np.cross(axis, u)
    ring0 = [pa + r0 * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * v) for i in range(sides)]
    ring1 = [pb + r1 * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * v) for i in range(sides)]
    paint = srgb_hex(colour)
    for (p0, p1), (q0, q1) in zip(pairwise(ring0 + [ring0[0]]), pairwise(ring1 + [ring1[0]]), strict=True):
        mesh.add_fan([p0, p1, q1, q0], paint)
    mesh.add_fan(list(reversed(ring0)), paint)
    mesh.add_fan(ring1, paint)


def marble_bar() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.26, 0.0, -0.44, 2.26, 0.14, 0.44, MARBLE_DARK)
    _box(mesh, -2.18, 0.12, -0.38, 2.18, 1.04, 0.38, MARBLE)
    for sx in (-1.65, -0.55, 0.55, 1.65):
        _box(mesh, sx - 0.12, 0.16, 0.36, sx + 0.12, 1.00, 0.43, MARBLE_VEIN)
    _box(mesh, -2.30, 1.02, -0.50, 2.30, 1.12, 0.54, MARBLE_VEIN)
    _cylinder(mesh, (-2.10, 0.22, 0.52), (2.10, 0.22, 0.52), 0.035, 0.035, BRASS, 8)
    for sx in (-1.90, 0.0, 1.90):
        _box(mesh, sx - 0.03, 0.12, 0.38, sx + 0.03, 0.25, 0.54, BRASS)
    for k, (bx, bz, col) in enumerate((
        (-1.45, -0.14, BOTTLE_GREEN), (-1.15, 0.08, BOTTLE_AMBER),
        (-0.30, -0.10, SILVER), (0.25, 0.12, SILVER),
        (1.10, -0.12, BOTTLE_GREEN), (1.42, 0.06, BOTTLE_AMBER),
    )):
        _cylinder(mesh, (bx, 1.11, bz), (bx, 1.32 + 0.015 * (k % 3), bz), 0.06, 0.032, col, 8)
    return mesh


def pub_table() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.34, 0.0, -0.34, 0.34, 0.10, 0.34, OAK_DARK)
    _cylinder(mesh, (0.0, 0.08, 0.0), (0.0, 0.74, 0.0), 0.14, 0.11, OAK_DARK, 8)
    _box(mesh, -0.78, 0.72, -0.62, 0.78, 0.80, 0.62, OAK)
    for k, (mx, mz) in enumerate(((-0.36, -0.22), (0.34, 0.18), (-0.12, 0.24))):
        _cylinder(mesh, (mx, 0.79, mz), (mx, 0.94 + 0.008 * k, mz), 0.055, 0.048, SILVER, 8)
    for sx, sz in ((-0.52, -0.74), (0.52, -0.74), (-0.52, 0.74), (0.52, 0.74)):
        _cylinder(mesh, (sx, 0.0, sz), (sx, 0.44, sz), 0.065, 0.055, OAK_DARK, 8)
        _cylinder(mesh, (sx, 0.42, sz), (sx, 0.49, sz), 0.20, 0.20, PALE_WOOD, 8)
    return mesh


def watch_stand() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.85, 0.0, -0.32, -0.15, 0.52, 0.32, OAK_DARK)
    _box(mesh, -0.82, 0.50, -0.28, -0.18, 0.57, 0.28, OAK)
    _cylinder(mesh, (-0.50, 0.56, 0.0), (-0.50, 0.88, 0.0), 0.11, 0.09, IRON, 8)
    _cylinder(mesh, (-0.50, 0.62, 0.0), (-0.50, 0.82, 0.0), 0.095, 0.095, LANTERN_GLOW, 8)
    _cylinder(mesh, (0.18, 0.0, 0.0), (0.18, 0.88, 0.0), 0.16, 0.14, OAK, 8)
    for k in range(5):
        ang = k * (2.0 * pi / 5.0)
        ax, az = 0.18 + 0.06 * cos(ang), 0.06 * sin(ang)
        _cylinder(mesh, (ax, 0.82, az), (ax, 1.24 + 0.015 * k, az), 0.016, 0.016, PALE_WOOD, 6)
        _cylinder(mesh, (ax, 1.16 + 0.015 * k, az), (ax, 1.27 + 0.015 * k, az), 0.032, 0.022, FLETCH_WHITE, 6)
    _cylinder(mesh, (0.64, 0.0, 0.0), (0.64, 0.44, 0.0), 0.065, 0.055, OAK_DARK, 8)
    _cylinder(mesh, (0.64, 0.42, 0.0), (0.64, 0.49, 0.0), 0.20, 0.20, PALE_WOOD, 8)
    return mesh


def rope_loom() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.78, 1.78):
        _box(mesh, sx - 0.10, 0.0, -0.56, sx + 0.10, 0.14, 0.56, OAK_DARK)
        _box(mesh, sx - 0.08, 0.12, -0.44, sx + 0.08, 1.76, -0.28, OAK)
        _box(mesh, sx - 0.08, 0.12, 0.28, sx + 0.08, 1.76, 0.44, OAK)
        _box(mesh, sx - 0.09, 1.62, -0.48, sx + 0.09, 1.78, 0.48, OAK_DARK)
        _box(mesh, sx - 0.07, 0.56, -0.40, sx + 0.07, 0.69, 0.40, OAK_DARK)
        _box(mesh, sx - 0.07, 1.00, -0.40, sx + 0.07, 1.12, 0.40, OAK_DARK)
    _box(mesh, -1.84, 1.64, -0.06, 1.84, 1.76, 0.06, OAK_DARK)
    _box(mesh, -1.84, 0.24, -0.36, 1.84, 0.34, -0.26, OAK_DARK)
    _cylinder(mesh, (-1.68, 1.06, 0.0), (1.68, 1.06, 0.0), 0.22, 0.22, COARSE_ROPE, 10)
    _cylinder(mesh, (-1.74, 1.06, 0.0), (1.74, 1.06, 0.0), 0.06, 0.06, IRON, 8)
    for k, rz in enumerate((-0.26, 0.0, 0.26)):
        _cylinder(mesh, (-1.72, 0.62 + 0.008 * k, rz), (1.72, 0.62 + 0.008 * k, rz), 0.045, 0.045, TAR_HEMP if k == 0 else (ELVEN_ROPE if k == 2 else COARSE_ROPE), 8)
    return mesh


def rope_coils() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.20, 0.0, -0.52, 1.20, 0.12, 0.52, OAK_DARK)
    for k, (cx, cz, r, h, col) in enumerate((
        (-0.76, 0.0, 0.36, 0.44, TAR_HEMP),
        (-0.76, 0.0, 0.31, 0.38, TAR_HEMP),
        (0.0, 0.02, 0.40, 0.54, COARSE_ROPE),
        (0.78, -0.02, 0.32, 0.40, ELVEN_ROPE),
        (0.78, -0.02, 0.26, 0.34, ELVEN_ROPE),
    )):
        y0 = 0.11 if k in (0, 2, 3) else (0.53 if k == 1 else 0.49)
        _cylinder(mesh, (cx, y0, cz), (cx, y0 + h, cz), r, r * 0.96, col, 10)
    _box(mesh, -1.12, 0.10, -0.48, -1.00, 1.22, -0.36, OAK)
    _box(mesh, 1.00, 0.10, -0.48, 1.12, 1.22, -0.36, OAK)
    _box(mesh, -1.14, 1.10, -0.46, 1.14, 1.20, -0.38, OAK_DARK)
    for k, sx in enumerate((-0.68, 0.0, 0.68)):
        _cylinder(mesh, (sx, 0.84, -0.42), (sx, 1.14, -0.42), 0.18, 0.18, ELVEN_ROPE if k == 1 else COARSE_ROPE, 8)
    return mesh


def deeds_map_board() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.28, 1.28):
        _box(mesh, sx - 0.07, 0.0, -0.14, sx + 0.07, 2.20, 0.14, OAK_DARK)
    _box(mesh, -1.36, 0.56, -0.10, 1.36, 2.12, 0.06, OAK)
    _box(mesh, -1.24, 0.66, 0.05, 1.24, 2.02, 0.10, PARCHMENT)
    _box(mesh, -1.16, 0.74, 0.09, -0.22, 1.94, 0.12, MAP_SEA)
    _box(mesh, -0.18, 0.74, 0.09, 1.16, 1.94, 0.12, MAP_LAND)
    for lx in (0.14, 0.52, 0.88):
        _box(mesh, lx - 0.015, 0.76, 0.11, lx + 0.015, 1.92, 0.132, MAP_INK)
    for ly in (1.02, 1.34, 1.66):
        _box(mesh, -0.16, ly - 0.015, 0.115, 1.14, ly + 0.015, 0.142, MAP_INK)
    return mesh


def deeds_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.64, 0.64):
        for sz in (-1.56, 1.56):
            _box(mesh, sx - 0.07, 0.0, sz - 0.07, sx + 0.07, 0.80, sz + 0.07, OAK_DARK)
    _box(mesh, -0.66, 0.20, -1.58, 0.66, 0.27, 1.58, OAK_DARK)
    _box(mesh, -0.78, 0.78, -1.84, 0.78, 0.88, 1.84, PALE_WOOD)
    for k, (px, pz) in enumerate((
        (-0.36, -1.22), (0.28, -0.84), (-0.18, -0.24),
        (0.32, 0.26), (-0.28, 0.88), (0.22, 1.32),
    )):
        _box(mesh, px - 0.24, 0.872, pz - 0.20, px + 0.24, 0.898 + 0.004 * k, pz + 0.20, PARCHMENT)
    for sx, back_x in ((-0.94, -1.12), (0.94, 1.12)):
        for sz in (-1.12, 0.0, 1.12):
            for cz in (sz - 0.20, sz + 0.20):
                _box(mesh, sx - 0.18, 0.0, cz - 0.04, sx + 0.18, 0.48, cz + 0.04, OAK_DARK)
            _box(mesh, sx - 0.22, 0.46, sz - 0.25, sx + 0.22, 0.54, sz + 0.25, OAK)
            _box(mesh, back_x - 0.05, 0.52, sz - 0.23, back_x + 0.05, 1.14, sz + 0.23, OAK_DARK)
    return mesh


PARTS = {
    "marble-bar": marble_bar,
    "pub-table": pub_table,
    "watch-stand": watch_stand,
    "rope-loom": rope_loom,
    "rope-coils": rope_coils,
    "deeds-map-board": deeds_map_board,
    "deeds-table": deeds_table,
}


def _write_uv_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    pos = np.asarray(builder.verts, dtype="<f4")
    nor = np.asarray(builder.norms, dtype="<f4")
    col = np.asarray(builder.cols, dtype="<f4")
    idx = np.asarray(builder.indices, dtype="<u4")
    uv = np.zeros((len(pos), 2), dtype="<f4")
    low, high = pos.min(axis=0), pos.max(axis=0)
    span = np.maximum(high - low, 1e-4)
    abs_n = np.abs(nor)
    top_mask = (abs_n[:, 1] >= abs_n[:, 0]) & (abs_n[:, 1] >= abs_n[:, 2])
    x_mask = (~top_mask) & (abs_n[:, 0] >= abs_n[:, 2])
    z_mask = (~top_mask) & (~x_mask)
    uv[top_mask, 0] = (pos[top_mask, 0] - low[0]) / span[0]
    uv[top_mask, 1] = (pos[top_mask, 2] - low[2]) / span[2]
    uv[x_mask, 0] = (pos[x_mask, 2] - low[2]) / span[2]
    uv[x_mask, 1] = (pos[x_mask, 1] - low[1]) / span[1]
    uv[z_mask, 0] = (pos[z_mask, 0] - low[0]) / span[0]
    uv[z_mask, 1] = (pos[z_mask, 1] - low[1]) / span[1]

    chunks = [pos.tobytes(), nor.tobytes(), col.tobytes(), uv.tobytes(), idx.tobytes()]
    offsets, total = [], 0
    for chunk in chunks:
        offsets.append(total)
        total += len(chunk)
    blob = b"".join(chunks)
    if total % 4:
        blob += b"\x00" * (4 - total % 4)

    doc = {
        "asset": {"version": "2.0", "generator": "indemma-harlond-civic", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Harlond civic landmarks",
                       "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.90}}],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": offsets[0], "byteLength": len(chunks[0]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[1], "byteLength": len(chunks[1]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[2], "byteLength": len(chunks[2]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[3], "byteLength": len(chunks[3]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[4], "byteLength": len(chunks[4]), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3",
             "min": low.tolist(), "max": high.tolist()},
            {"bufferView": 1, "componentType": 5126, "count": len(nor), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(col), "type": "VEC4"},
            {"bufferView": 3, "componentType": 5126, "count": len(uv), "type": "VEC2"},
            {"bufferView": 4, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
        ],
    }
    raw_json = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    if len(raw_json) % 4:
        raw_json += b" " * (4 - len(raw_json) % 4)
    header = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(raw_json) + 8 + len(blob))
    body = struct.pack("<II", len(raw_json), 0x4E4F534A) + raw_json + struct.pack("<II", len(blob), 0x004E4942) + blob
    path.write_bytes(header + body)
    return {"tris": len(idx) // 3, "min": low.tolist(), "max": high.tolist()}


def write_all(folder: Path = FOLDER) -> dict:
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    out = {}
    for name, builder in PARTS.items():
        out[name] = _write_uv_glb(folder / f"{name}.glb", builder(), {"part": name})
    return out


if __name__ == "__main__":
    print(write_all())
