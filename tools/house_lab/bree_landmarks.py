from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/bree_landmarks"

WOOD = "6e4f35"
WOOD_DARK = "4a3423"
WHITE_PAINT = "e6e3da"
STRAW = "c9a85c"
RED_TARGET = "b82b24"
STONE_A = "8a857c"
STONE_B = "767168"
STONE_C = "999388"
EARTH = "6b5642"
EARTH_DARK = "544333"
IRON = "444a50"
STEEL = "a4aeb6"
RUST = "7a4832"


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


def archery_targets_row() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.32, 0.0, -5.25, 0.32, 0.12, 5.25, WOOD_DARK)
    _box(mesh, -0.06, 0.96, -5.15, 0.08, 1.12, 5.15, WOOD)
    zs = (-4.375, -2.625, -0.875, 0.875, 2.625, 4.375)
    for tz in zs:
        _cylinder(mesh, (-0.18, 0.10, tz), (0.04, 1.62, tz), 0.055, 0.048, WOOD_DARK, 6)
        _cylinder(mesh, (0.24, 0.10, tz), (0.04, 1.56, tz), 0.050, 0.044, WOOD_DARK, 6)
        _cylinder(mesh, (-0.12, 1.16, tz), (0.14, 1.16, tz), 0.62, 0.62, STRAW, 14)
        _cylinder(mesh, (-0.15, 1.16, tz), (-0.11, 1.16, tz), 0.48, 0.48, RED_TARGET, 14)
        _cylinder(mesh, (-0.18, 1.16, tz), (-0.14, 1.16, tz), 0.34, 0.34, WHITE_PAINT, 14)
        _cylinder(mesh, (-0.21, 1.16, tz), (-0.17, 1.16, tz), 0.20, 0.20, RED_TARGET, 14)
        _cylinder(mesh, (-0.24, 1.16, tz), (-0.20, 1.16, tz), 0.09, 0.09, WHITE_PAINT, 10)
    return mesh


def archery_distance_logs() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-2.4, 0.0, 2.4):
        _box(mesh, lx - 0.14, 0.0, -4.10, lx + 0.14, 0.06, 4.10, WOOD_DARK)
        _box(mesh, lx - 0.11, 0.06, -4.06, lx + 0.11, 0.11, 4.06, WHITE_PAINT)
    return mesh


def highbluff_dais() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.42, 0.0, -2.42, 2.42, 0.14, 2.42, STONE_B)
    _box(mesh, -1.96, 0.14, -1.96, 1.96, 0.30, 1.96, STONE_A)
    blocks = (
        (-2.34, 0.14, -2.30, -1.22, 0.20, -1.98, STONE_C),
        (-1.16, 0.14, -2.36, 0.18, 0.22, -1.98, STONE_A),
        (0.24, 0.14, -2.28, 1.38, 0.19, -1.98, STONE_C),
        (1.44, 0.14, -2.34, 2.34, 0.21, -1.98, STONE_B),
        (-2.34, 0.14, 1.98, -1.04, 0.21, 2.34, STONE_A),
        (-0.98, 0.14, 1.98, 0.42, 0.19, 2.32, STONE_C),
        (0.48, 0.14, 1.98, 1.54, 0.22, 2.36, STONE_A),
        (1.60, 0.14, 1.98, 2.32, 0.20, 2.28, STONE_B),
        (-2.32, 0.14, -1.86, -1.98, 0.20, -0.32, STONE_C),
        (-2.36, 0.14, -0.26, -1.98, 0.22, 1.84, STONE_A),
        (1.98, 0.14, -1.82, 2.34, 0.21, 0.16, STONE_C),
        (1.98, 0.14, 0.22, 2.32, 0.19, 1.86, STONE_A),
        (-1.76, 0.30, -1.72, -0.22, 0.35, -0.18, STONE_C),
        (0.06, 0.30, -1.68, 1.74, 0.34, -0.06, STONE_B),
        (-1.72, 0.30, 0.08, 0.18, 0.36, 1.72, STONE_A),
        (0.28, 0.30, 0.14, 1.70, 0.35, 1.68, STONE_C),
    )
    for x0, y0, z0, x1, y1, z1, col in blocks:
        _box(mesh, x0, y0, z0, x1, y1, z1, col)
    return mesh


def scrap_metal_mound() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.34, 0.0), 1.32, 0.96, EARTH_DARK, 10)
    _cylinder(mesh, (0.0, 0.32, 0.0), (0.0, 0.62, 0.0), 0.96, 0.50, EARTH, 10)
    for ix, iy, iz in ((-0.52, 0.34, 0.36), (-0.28, 0.36, 0.42), (-0.40, 0.44, 0.38)):
        _box(mesh, ix - 0.14, iy, iz - 0.06, ix + 0.14, iy + 0.09, iz + 0.06, STEEL)
    _cylinder(mesh, (0.18, 0.48, -0.28), (0.64, 0.92, -0.64), 0.055, 0.018, STEEL, 6)
    _cylinder(mesh, (-0.12, 0.50, -0.18), (-0.54, 0.96, -0.48), 0.050, 0.016, IRON, 6)
    _box(mesh, 0.14, 0.34, 0.18, 0.62, 0.68, 0.30, IRON)
    _box(mesh, -0.78, 0.24, -0.32, -0.36, 0.56, -0.18, RUST)
    _cylinder(mesh, (0.68, 0.18, 0.04), (0.98, 0.56, 0.28), 0.045, 0.025, RUST, 6)
    return mesh


PARTS = {
    "archery-targets-row": archery_targets_row,
    "archery-distance-logs": archery_distance_logs,
    "highbluff-dais": highbluff_dais,
    "scrap-metal-mound": scrap_metal_mound,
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
        "asset": {"version": "2.0", "generator": "indemma-bree-landmarks", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Bree landmarks",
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
