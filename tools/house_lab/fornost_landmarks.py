from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/fornost_landmarks"

STONE = "cfc9bc"
STONE_LIGHT = "ded9ce"
STONE_DARK = "969186"
MARBLE = "e8e6e0"
BRONZE = "9e7742"
WOOD = "6e4f35"
WOOD_DARK = "4f3724"
IRON = "3d4247"
CRYSTAL = "dcecf5"
GOLD = "c9a74e"
WATER_DEEP = "2d6078"
WATER_MID = "4e8ca3"
FOAM = "e3ecee"


def _box(mesh: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, colour: str) -> None:
    paint = srgb_hex(colour)
    p = [
        np.array([x0, y0, z0]), np.array([x1, y0, z0]), np.array([x1, y1, z0]), np.array([x0, y1, z0]),
        np.array([x0, y0, z1]), np.array([x1, y0, z1]), np.array([x1, y1, z1]), np.array([x0, y1, z1]),
    ]
    for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
        mesh.add_fan([p[i] for i in face], paint)


def _frustum(mesh: MeshBuilder, cx: float, cz: float, y0: float, y1: float, r0: float, r1: float, colour: str, sides: int = 12) -> None:
    paint = srgb_hex(colour)
    ring0 = [np.array([cx + r0 * cos(2.0 * pi * i / sides), y0, cz - r0 * sin(2.0 * pi * i / sides)]) for i in range(sides)]
    ring1 = [np.array([cx + r1 * cos(2.0 * pi * i / sides), y1, cz - r1 * sin(2.0 * pi * i / sides)]) for i in range(sides)]
    for i in range(sides):
        j = (i + 1) % sides
        mesh.add_fan([ring0[i], ring0[j], ring1[j], ring1[i]], paint)
    mesh.add_fan(list(reversed(ring0)), paint)
    mesh.add_fan(ring1, paint)


def _torus_y(mesh: MeshBuilder, y_c: float, radius: float, tube_r: float, colour: str, major: int = 16, minor: int = 8) -> None:
    paint = srgb_hex(colour)
    rings = []
    for i in range(major):
        a = 2.0 * pi * i / major
        ca, sa = cos(a), -sin(a)
        ring = []
        for j in range(minor):
            b = 2.0 * pi * j / minor
            r = radius + tube_r * cos(b)
            ring.append(np.array([r * ca, y_c + tube_r * sin(b), r * sa]))
        rings.append(ring)
    for left, right in pairwise([*rings, rings[0]]):
        for k in range(minor):
            mesh.add_fan([left[k - 1], right[k - 1], right[k], left[k]], paint)


def library_portico_steps() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.10, 0.0, -0.70, 2.10, 0.10, 0.70, STONE)
    _box(mesh, -1.95, 0.10, -0.70, 1.95, 0.20, 0.10, STONE_LIGHT)
    return mesh


def library_portico_column() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.42, 0.0, -0.42, 0.42, 0.30, 0.42, STONE_DARK)
    _box(mesh, -0.35, 0.30, -0.35, 0.35, 0.46, 0.35, STONE)
    _torus_y(mesh, 0.50, 0.29, 0.05, STONE_LIGHT, 16, 8)
    _frustum(mesh, 0.0, 0.0, 0.50, 3.65, 0.27, 0.23, STONE_LIGHT, 12)
    _frustum(mesh, 0.0, 0.0, 3.65, 3.95, 0.24, 0.36, STONE, 12)
    _box(mesh, -0.42, 3.95, -0.42, 0.42, 4.15, 0.42, STONE_DARK)
    return mesh


def arnor_square_pedestal() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.20, 0.0, -0.75, 1.20, 0.24, 0.75, STONE_DARK)
    _box(mesh, -1.02, 0.24, -0.60, 1.02, 0.44, 0.60, STONE)
    _box(mesh, -0.88, 0.44, -0.50, 0.88, 1.42, 0.50, STONE_LIGHT)
    _box(mesh, -1.00, 1.42, -0.58, 1.00, 1.65, 0.58, STONE)
    _box(mesh, -0.52, 0.72, 0.50, 0.52, 1.24, 0.55, BRONZE)
    return mesh


def ulmo_floor_mosaic() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.90, 0.0, -1.90, 1.90, 0.024, 1.90, STONE_LIGHT)
    _frustum(mesh, 0.0, 0.0, 0.024, 0.032, 1.72, 1.72, WATER_DEEP, 16)
    _frustum(mesh, 0.0, 0.0, 0.032, 0.038, 1.28, 1.28, WATER_MID, 16)
    _frustum(mesh, 0.0, 0.0, 0.038, 0.044, 0.76, 0.76, FOAM, 16)
    _box(mesh, -0.08, 0.044, -1.05, 0.08, 0.050, 1.05, GOLD)
    _box(mesh, -0.52, 0.044, 0.24, 0.52, 0.050, 0.38, GOLD)
    _box(mesh, -0.52, 0.044, 0.38, -0.38, 0.050, 0.96, GOLD)
    _box(mesh, 0.38, 0.044, 0.38, 0.52, 0.050, 0.96, GOLD)
    return mesh


def gatehouse_oil_winch() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.05, 0.91):
        _box(mesh, sx, 0.0, -0.60, sx + 0.14, 0.14, 0.60, WOOD_DARK)
        _box(mesh, sx + 0.01, 0.14, -0.10, sx + 0.13, 1.95, 0.10, WOOD)
    _box(mesh, -1.15, 1.90, -0.12, 1.15, 2.05, 0.12, WOOD_DARK)
    _frustum(mesh, -0.10, 0.0, 0.45, 1.25, 0.48, 0.58, IRON, 12)
    _frustum(mesh, -0.10, 0.0, 1.25, 1.32, 0.52, 0.52, WOOD_DARK, 12)
    _box(mesh, -1.05, 1.00, -0.05, 1.12, 1.10, 0.05, IRON)
    _box(mesh, 1.05, 0.80, -0.05, 1.15, 1.30, 0.05, IRON)
    return mesh


def gatehouse_murder_grate() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.20, 0.0, -0.50, 1.20, 0.024, 0.50, STONE_DARK)
    for x in (-0.95, -0.48, 0.0, 0.48, 0.95):
        _box(mesh, x - 0.05, 0.024, -0.44, x + 0.05, 0.036, 0.44, IRON)
    for z in (-0.42, 0.0, 0.42):
        _box(mesh, -1.14, 0.024, z - 0.05, 1.14, 0.036, z + 0.05, IRON)
    return mesh


def sanctuary_chandelier() -> MeshBuilder:
    mesh = MeshBuilder()
    _frustum(mesh, 0.0, 0.0, 0.25, 1.54, 0.04, 0.04, GOLD, 8)
    _frustum(mesh, 0.0, 0.0, 1.52, 1.60, 0.14, 0.14, GOLD, 10)
    _torus_y(mesh, 0.34, 0.72, 0.045, GOLD, 16, 8)
    _torus_y(mesh, 0.68, 0.42, 0.035, GOLD, 12, 8)
    _box(mesh, -0.72, 0.32, -0.025, 0.72, 0.36, 0.025, GOLD)
    _box(mesh, -0.025, 0.32, -0.72, 0.025, 0.36, 0.72, GOLD)
    _box(mesh, -0.42, 0.66, -0.025, 0.42, 0.70, 0.025, GOLD)
    _box(mesh, -0.025, 0.66, -0.42, 0.025, 0.70, 0.42, GOLD)
    for i in range(8):
        a = 2.0 * pi * i / 8
        cx, cz = 0.72 * cos(a), 0.72 * sin(a)
        _frustum(mesh, cx, cz, 0.38, 0.56, 0.035, 0.03, FOAM, 8)
        _frustum(mesh, cx, cz, 0.0, 0.30, 0.02, 0.045, CRYSTAL, 6)
    _frustum(mesh, 0.0, 0.0, 0.04, 0.25, 0.02, 0.14, CRYSTAL, 8)
    return mesh


def arnor_crest_medallion(primary: str, secondary: str, motif: str) -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.30, 0.0, -1.30, 1.30, 0.024, 1.30, STONE_LIGHT)
    if motif == "shattered":
        _box(mesh, -0.95, 0.024, -0.95, -0.08, 0.036, -0.06, primary)
        _box(mesh, 0.10, 0.024, -0.90, 0.92, 0.036, -0.05, secondary)
        _box(mesh, -0.90, 0.024, 0.08, -0.05, 0.036, 0.94, secondary)
        _box(mesh, 0.08, 0.024, 0.10, 0.88, 0.036, 0.88, primary)
        _box(mesh, -0.32, 0.036, -0.28, 0.28, 0.048, 0.28, STONE_DARK)
    elif motif == "cross":
        _frustum(mesh, 0.0, 0.0, 0.024, 0.034, 1.08, 1.08, primary, 12)
        _box(mesh, -0.72, 0.034, -0.18, 0.72, 0.042, 0.18, secondary)
        _box(mesh, -0.18, 0.034, -0.72, 0.18, 0.042, 0.72, secondary)
        _frustum(mesh, 0.0, 0.0, 0.042, 0.048, 0.28, 0.28, primary, 8)
    elif motif == "star":
        _frustum(mesh, 0.0, 0.0, 0.024, 0.034, 1.08, 1.08, primary, 12)
        _frustum(mesh, 0.0, 0.0, 0.034, 0.042, 0.82, 0.82, secondary, 8)
        for i in range(4):
            a = i * pi / 2.0
            cx, cz = 0.62 * cos(a), 0.62 * sin(a)
            _frustum(mesh, cx, cz, 0.042, 0.048, 0.22, 0.22, primary, 6)
        _frustum(mesh, 0.0, 0.0, 0.042, 0.048, 0.34, 0.34, STONE_LIGHT, 8)
    elif motif == "tower":
        _frustum(mesh, 0.0, 0.0, 0.024, 0.034, 1.08, 1.08, primary, 12)
        _box(mesh, -0.36, 0.034, -0.68, 0.36, 0.042, 0.68, secondary)
        for sx in (-0.42, 0.0, 0.42):
            _box(mesh, sx - 0.12, 0.042, 0.44, sx + 0.12, 0.048, 0.76, secondary)
        _box(mesh, -0.52, 0.042, -0.74, 0.52, 0.048, -0.50, secondary)
    elif motif == "lozenge":
        _frustum(mesh, 0.0, 0.0, 0.024, 0.034, 1.08, 1.08, primary, 4)
        _frustum(mesh, 0.0, 0.0, 0.034, 0.042, 0.74, 0.74, secondary, 4)
        _frustum(mesh, 0.0, 0.0, 0.042, 0.048, 0.38, 0.38, primary, 4)
    elif motif == "saltire":
        _box(mesh, -1.02, 0.024, -1.02, 1.02, 0.034, 1.02, primary)
        for sx in (-0.52, 0.52):
            for sz in (-0.52, 0.52):
                _box(mesh, sx - 0.26, 0.034, sz - 0.26, sx + 0.26, 0.042, sz + 0.26, secondary)
        _box(mesh, -0.30, 0.042, -0.30, 0.30, 0.048, 0.30, secondary)
    else:
        _frustum(mesh, 0.0, 0.0, 0.024, 0.034, 1.08, 1.08, primary, 10)
        for sz in (-0.48, 0.0, 0.48):
            _box(mesh, -0.76, 0.034, sz - 0.12, 0.76, 0.042, sz + 0.12, secondary)
        _frustum(mesh, 0.0, 0.0, 0.042, 0.048, 0.26, 0.26, primary, 6)
    return mesh


def arcade_materials_stack() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.80, 0.0, -0.55, 0.15, 0.42, 0.45, STONE_LIGHT)
    _box(mesh, -0.72, 0.42, -0.45, 0.05, 0.82, 0.35, STONE)
    for y0 in (0.0, 0.20, 0.40):
        _box(mesh, 0.20, y0, -0.52, 0.80, y0 + 0.20, 0.52, WOOD)
    _frustum(mesh, -0.32, 0.0, 0.82, 1.15, 0.24, 0.24, WOOD_DARK, 10)
    return mesh


def palace_marble_scaffold() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.75, 0.0, -0.45, 0.10, 0.55, 0.45, MARBLE)
    _box(mesh, -0.65, 0.55, -0.35, -0.05, 1.05, 0.35, MARBLE)
    for sx in (-0.70, 0.60):
        for sz in (-0.48, 0.38):
            _box(mesh, sx, 0.0, sz, sx + 0.10, 2.45, sz + 0.10, WOOD)
    for py in (1.20, 2.25):
        _box(mesh, -0.75, py, -0.52, 0.75, py + 0.10, 0.52, WOOD_DARK)
    return mesh


PARTS = {
    "library-portico-steps": library_portico_steps,
    "library-portico-column": library_portico_column,
    "arnor-square-pedestal": arnor_square_pedestal,
    "ulmo-floor-mosaic": ulmo_floor_mosaic,
    "oil-winch": gatehouse_oil_winch,
    "murder-grate": gatehouse_murder_grate,
    "sanctuary-chandelier": sanctuary_chandelier,
    "arnor-crest-eketta": lambda: arnor_crest_medallion("486380", "c4a862", "cross"),
    "arnor-crest-noirins": lambda: arnor_crest_medallion("7d3f3d", "c8c7c2", "star"),
    "arnor-crest-tarma": lambda: arnor_crest_medallion("4a6849", "c4a862", "tower"),
    "arnor-crest-orros": lambda: arnor_crest_medallion("b08a4f", "4f738a", "lozenge"),
    "arnor-crest-hyarrs": lambda: arnor_crest_medallion("6a5678", "c8c6be", "saltire"),
    "arnor-crest-emeries": lambda: arnor_crest_medallion("9c7d52", "5a636a", "chevron"),
    "arnor-crest-foros": lambda: arnor_crest_medallion("784245", "d4cec2", "shattered"),
    "arcade-materials-stack": arcade_materials_stack,
    "palace-marble-scaffold": palace_marble_scaffold,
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
        "asset": {"version": "2.0", "generator": "indemma-fornost-landmarks", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Fornost landmarks",
                       "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.92}}],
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
