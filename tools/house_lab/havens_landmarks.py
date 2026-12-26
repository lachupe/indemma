from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/havens_landmarks"

MARBLE = "e8e6e0"
MARBLE_TRIM = "d5d2c8"
EARTH = "5e4a38"
BARK = "7a5e44"
LEAF = "4d7c4a"
LEAF_HI = "68985f"
BRASS = "c6a14a"
BRASS_DARK = "8f7032"
WOOD = "6b4d34"
WOOD_DARK = "4a3423"
DRAPE = "5a7288"
GLASS_BLUE = "6ca6c1"
GLASS_GREEN = "68a378"
GLASS_AMBER = "c88a42"
WINE = "6a2832"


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
    u /= np.linalg.norm(u)
    v = np.cross(axis, u)
    ring = [cos(i * 2.0 * pi / sides) * u + sin(i * 2.0 * pi / sides) * v for i in range(sides)]
    paint = srgb_hex(colour)
    for p, q in pairwise([*ring, ring[0]]):
        mesh.add_fan([pa + r0 * p, pa + r0 * q, pb + r1 * q, pb + r1 * p], paint)
    mesh.add_fan([pa + r0 * p for p in reversed(ring)], paint)
    mesh.add_fan([pb + r1 * p for p in ring], paint)


def _octa_cluster(mesh: MeshBuilder, centre: tuple[float, float, float], rx: float, ry: float, rz: float, colour: str) -> None:
    paint = srgb_hex(colour)
    cx, cy, cz = centre
    top = np.array([cx, cy + ry, cz])
    bot = np.array([cx, cy - ry, cz])
    eq = [np.array([cx + rx * cos(i * pi / 3.0), cy, cz + rz * sin(i * pi / 3.0)]) for i in range(6)]
    for p, q in pairwise([*eq, eq[0]]):
        mesh.add_fan([q, p, top], paint)
        mesh.add_fan([p, q, bot], paint)


def _ring_wall(mesh: MeshBuilder, y0: float, y1: float, r_in: float, r_out: float, sides: int, colour: str) -> None:
    paint = srgb_hex(colour)
    for i in range(sides):
        a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
        c0, s0, c1, s1 = cos(a0), -sin(a0), cos(a1), -sin(a1)
        p = [
            np.array([r_out * c0, y0, r_out * s0]), np.array([r_out * c1, y0, r_out * s1]),
            np.array([r_out * c1, y1, r_out * s1]), np.array([r_out * c0, y1, r_out * s0]),
            np.array([r_in * c0, y0, r_in * s0]), np.array([r_in * c1, y0, r_in * s1]),
            np.array([r_in * c1, y1, r_in * s1]), np.array([r_in * c0, y1, r_in * s0]),
        ]
        for face in ((0, 1, 2, 3), (5, 4, 7, 6), (3, 2, 6, 7), (4, 5, 1, 0), (0, 3, 7, 4), (1, 5, 6, 2)):
            mesh.add_fan([p[idx] for idx in face], paint)


def observatory_planter_tree() -> MeshBuilder:
    mesh = MeshBuilder()
    _ring_wall(mesh, 0.0, 0.44, 0.90, 1.08, 8, MARBLE)
    _ring_wall(mesh, 0.44, 0.50, 0.88, 1.10, 8, MARBLE_TRIM)
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.34, 0.0), 0.90, 0.90, EARTH, 8)
    _cylinder(mesh, (0.0, 0.32, 0.0), (0.0, 2.15, 0.0), 0.16, 0.08, BARK, 10)
    branches = (
        ((0.0, 1.65, 0.0), (0.62, 2.35, 0.25)),
        ((0.0, 1.75, 0.0), (-0.58, 2.40, 0.32)),
        ((0.0, 1.70, 0.0), (0.22, 2.38, -0.60)),
        ((0.0, 1.80, 0.0), (-0.45, 2.45, -0.45)),
        ((0.0, 2.00, 0.0), (0.0, 2.82, 0.0)),
    )
    for a, b in branches:
        _cylinder(mesh, a, b, 0.06, 0.03, BARK, 6)
        _octa_cluster(mesh, b, 0.48, 0.34, 0.48, LEAF)
        _octa_cluster(mesh, (b[0], b[1] + 0.16, b[2]), 0.36, 0.24, 0.36, LEAF_HI)
    _octa_cluster(mesh, (0.0, 2.96, 0.0), 0.42, 0.24, 0.42, LEAF_HI)
    return mesh


def observatory_telescope() -> MeshBuilder:
    mesh = MeshBuilder()
    hub = (0.0, 1.38, 0.0)
    for i in range(3):
        a = 2.0 * pi * i / 3.0 + pi / 6.0
        fx, fz = 0.58 * cos(a), 0.58 * sin(a)
        _box(mesh, fx - 0.06, 0.0, fz - 0.06, fx + 0.06, 0.06, fz + 0.06, BRASS_DARK)
        _cylinder(mesh, (fx, 0.05, fz), hub, 0.05, 0.04, WOOD, 8)
    _cylinder(mesh, (0.0, 1.32, 0.0), (0.0, 1.56, 0.0), 0.10, 0.08, BRASS_DARK, 10)
    _box(mesh, -0.14, 1.52, -0.06, 0.14, 1.66, 0.06, BRASS_DARK)
    _cylinder(mesh, (0.0, 1.24, -0.58), (0.0, 2.38, 0.92), 0.12, 0.18, BRASS, 12)
    _cylinder(mesh, (0.0, 1.06, -0.82), (0.0, 1.26, -0.56), 0.065, 0.085, BRASS_DARK, 10)
    _cylinder(mesh, (0.0, 2.34, 0.87), (0.0, 2.48, 1.05), 0.20, 0.20, BRASS_DARK, 12)
    return mesh


def observatory_lab_drape() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.55, 0.0, -0.36, 0.15, 0.88, 0.36, WOOD)
    _box(mesh, -1.60, 0.88, -0.40, 0.20, 0.94, 0.40, WOOD_DARK)
    for fx, fcol in ((-1.25, GLASS_BLUE), (-0.85, GLASS_GREEN), (-0.45, GLASS_AMBER), (-0.08, GLASS_BLUE)):
        _cylinder(mesh, (fx, 0.94, 0.0), (fx, 1.18, 0.0), 0.09, 0.04, fcol, 8)
        _cylinder(mesh, (fx, 1.18, 0.0), (fx, 1.30, 0.0), 0.035, 0.035, MARBLE, 8)
    _box(mesh, 0.30, 0.0, -0.36, 1.55, 0.10, 0.36, WOOD_DARK)
    _box(mesh, 0.30, 1.95, -0.36, 1.55, 2.05, 0.36, WOOD_DARK)
    _box(mesh, 0.30, 0.10, -0.36, 0.40, 1.95, 0.36, WOOD)
    _box(mesh, 1.45, 0.10, -0.36, 1.55, 1.95, 0.36, WOOD)
    for sy in (0.50, 0.95, 1.40):
        _box(mesh, 0.40, sy, -0.34, 1.45, sy + 0.05, 0.34, WOOD)
        for bx in (0.56, 0.80, 1.04, 1.28):
            _cylinder(mesh, (bx, sy + 0.05, 0.0), (bx, sy + 0.36, 0.0), 0.06, 0.04, WINE, 8)
    for px in (-1.60, 1.52):
        _box(mesh, px, 0.0, -0.42, px + 0.08, 2.35, -0.34, WOOD_DARK)
    _box(mesh, -1.62, 2.28, -0.43, 1.62, 2.35, -0.33, WOOD_DARK)
    for dx in (-1.50, -1.16, 1.16):
        _box(mesh, dx, 0.04, -0.40, dx + 0.32, 2.28, -0.32, DRAPE)
    return mesh


PARTS = {
    "observatory-planter-tree": observatory_planter_tree,
    "observatory-telescope": observatory_telescope,
    "observatory-lab-drape": observatory_lab_drape,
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
        "asset": {"version": "2.0", "generator": "indemma-havens-landmarks", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Grey Havens landmarks",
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
