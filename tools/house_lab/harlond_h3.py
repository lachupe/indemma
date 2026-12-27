from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/harlond_h3"

OAK = "7c5c3c"
OAK_DARK = "523b26"
PALE_WOOD = "b59c78"
SILVER = "bfc7cf"
STEEL = "98a4ad"
LEATHER = "7a5032"
LEATHER_DARK = "573822"
BRASS = "c79e3e"
SEA_BLUE = "3e6d8c"
SKY_PALE = "b8cdd9"
CORAL = "c96857"
SHELL = "e0d5c0"
WINE_RED = "7a222b"
WEB_SILVER = "d9e2e6"
DEW_DROP = "eef5f7"
CLOTH_BLUE = "35547a"
CLOTH_GOLD = "d4ad48"
CLOTH_CREAM = "e0d8c4"
SPICE_OCHRE = "b88234"
SPICE_RED = "9e3d2b"
IRON = "3a4046"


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


def armour_display() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.60, 0.0, -0.26, 1.60, 0.12, 0.26, OAK_DARK)
    _box(mesh, -1.56, 0.10, -0.24, 1.56, 2.34, -0.16, OAK)
    for sx in (-1.50, 1.50):
        _box(mesh, sx - 0.055, 0.11, -0.22, sx + 0.055, 2.30, 0.18, OAK_DARK)
    _box(mesh, -1.58, 2.26, -0.25, 1.58, 2.36, 0.22, OAK_DARK)
    for k, (ax, col, trim) in enumerate((
        (-1.05, SILVER, STEEL),
        (-0.35, LEATHER, BRASS),
        (0.35, SILVER, STEEL),
        (1.05, LEATHER_DARK, BRASS),
    )):
        _cylinder(mesh, (ax, 0.11, 0.02), (ax, 1.92, 0.02), 0.045, 0.04, OAK_DARK, 8)
        _box(mesh, ax - 0.24, 0.92, -0.10, ax + 0.24, 1.70, 0.16, col)
        _box(mesh, ax - 0.26, 1.24, -0.06, ax + 0.26, 1.32, 0.18, trim)
        _cylinder(mesh, (ax, 1.72, 0.02), (ax, 2.04, 0.02), 0.13, 0.09, SILVER if k % 2 == 0 else LEATHER, 8)
    return mesh


def sea_artefact_shelf() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.30, 0.0, -0.23, 1.30, 0.12, 0.23, OAK_DARK)
    _box(mesh, -1.26, 0.10, -0.22, 1.26, 2.22, -0.14, OAK_DARK)
    for sx in (-1.22, 1.22):
        _box(mesh, sx - 0.05, 0.11, -0.20, sx + 0.05, 2.18, 0.18, OAK)
    _box(mesh, -1.28, 2.16, -0.23, 1.28, 2.24, 0.21, OAK_DARK)
    _box(mesh, -1.18, 0.68, -0.15, 1.18, 0.74, 0.16, PALE_WOOD)
    _box(mesh, -1.18, 1.24, -0.15, 1.18, 1.30, 0.16, PALE_WOOD)
    _box(mesh, -1.04, 1.36, -0.15, 1.04, 2.10, -0.06, BRASS)
    _box(mesh, -0.96, 1.44, -0.07, 0.96, 1.78, -0.02, SEA_BLUE)
    _box(mesh, -0.95, 1.76, -0.065, 0.95, 2.02, -0.03, SKY_PALE)
    _cylinder(mesh, (-0.72, 0.73, 0.02), (-0.72, 1.06, 0.02), 0.11, 0.11, BRASS, 8)
    _cylinder(mesh, (-0.12, 0.73, 0.02), (0.34, 0.86, 0.02), 0.045, 0.032, BRASS, 8)
    _cylinder(mesh, (0.76, 0.73, 0.02), (0.76, 1.04, 0.02), 0.12, 0.05, CORAL, 7)
    _cylinder(mesh, (-0.56, 0.11, 0.02), (-0.56, 0.42, 0.02), 0.13, 0.04, SHELL, 7)
    _box(mesh, 0.16, 0.11, -0.08, 0.86, 0.48, 0.10, OAK)
    return mesh


def inn_dining_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.94, 0.94):
        for sz in (-0.42, 0.42):
            _box(mesh, sx - 0.06, 0.0, sz - 0.06, sx + 0.06, 0.78, sz + 0.06, OAK_DARK)
    _box(mesh, -0.96, 0.20, -0.44, 0.96, 0.26, 0.44, OAK_DARK)
    _box(mesh, -1.10, 0.76, -0.52, 1.10, 0.84, 0.52, PALE_WOOD)
    _cylinder(mesh, (0.0, 0.83, 0.0), (0.0, 1.08, 0.0), 0.055, 0.026, WINE_RED, 8)
    for k, (gx, gz) in enumerate(((-0.52, -0.22), (0.52, -0.22), (-0.52, 0.22), (0.52, 0.22))):
        _cylinder(mesh, (gx, 0.83, gz), (gx, 0.94 + 0.005 * k, gz), 0.045, 0.055, SILVER, 8)
    for sz, back_z in ((-0.70, -0.84), (0.70, 0.84)):
        for cx in (-0.52, 0.52):
            for lx in (cx - 0.16, cx + 0.16):
                _box(mesh, lx - 0.04, 0.0, sz - 0.16, lx + 0.04, 0.46, sz + 0.16, OAK_DARK)
            _box(mesh, cx - 0.21, 0.44, sz - 0.20, cx + 0.21, 0.51, sz + 0.20, OAK)
            _box(mesh, cx - 0.19, 0.49, back_z - 0.04, cx + 0.19, 0.98, back_z + 0.04, OAK_DARK)
    return mesh


def cobweb_trellis() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.50, 1.50):
        _box(mesh, sx - 0.075, 0.0, -0.18, sx + 0.075, 2.36, 0.18, OAK_DARK)
    _box(mesh, -1.60, 2.26, -0.20, 1.60, 2.40, 0.20, OAK)
    _box(mesh, -1.56, 0.12, -0.10, 1.56, 0.22, 0.10, OAK_DARK)
    cx, cy = 0.0, 1.24
    for k in range(8):
        ang = k * (2.0 * pi / 8.0) + 0.2
        ex, ey = cx + 1.48 * cos(ang), cy + 1.02 * sin(ang)
        ex = max(-1.48, min(1.48, ex))
        ey = max(0.18, min(2.28, ey))
        _cylinder(mesh, (cx, cy, 0.02 + 0.003 * (k % 2)), (ex, ey, 0.02 + 0.003 * (k % 2)), 0.016, 0.014, WEB_SILVER, 6)
    for r_idx, (rx, ry) in enumerate(((0.46, 0.34), (0.94, 0.68), (1.38, 0.94))):
        pts = [(cx + rx * cos(k * 2.0 * pi / 8.0 + 0.2), cy + ry * sin(k * 2.0 * pi / 8.0 + 0.2)) for k in range(8)]
        for k in range(8):
            x0, y0 = pts[k]
            x1, y1 = pts[(k + 1) % 8]
            z = 0.045 + 0.008 * r_idx
            _cylinder(mesh, (x0, y0, z), (x1, y1, z), 0.012, 0.012, DEW_DROP if r_idx == 2 else WEB_SILVER, 6)
    return mesh


def berth_partition() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.34, 1.34):
        _box(mesh, sx - 0.07, 0.0, -0.22, sx + 0.07, 2.16, 0.22, PALE_WOOD)
    _box(mesh, -1.40, 2.08, -0.16, 1.40, 2.20, 0.16, OAK)
    _box(mesh, -1.36, 0.06, -0.18, 1.36, 0.16, -0.06, OAK_DARK)
    _box(mesh, -1.28, 0.14, -0.10, 1.28, 2.10, 0.04, CLOTH_BLUE)
    for sx in (-0.82, 0.0, 0.82):
        _box(mesh, sx - 0.16, 0.24, 0.03, sx + 0.16, 1.98, 0.09, CLOTH_CREAM)
        _box(mesh, sx - 0.06, 0.36, 0.08, sx + 0.06, 1.86, 0.12, CLOTH_GOLD)
    return mesh


def spice_dunnage() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.20, 0.0, -0.58, 1.20, 0.12, 0.58, OAK_DARK)
    for sx in (-1.12, 1.12):
        _box(mesh, sx - 0.06, 0.10, -0.54, sx + 0.06, 1.18, -0.42, OAK)
    _box(mesh, -1.16, 1.06, -0.52, 1.16, 1.16, -0.44, OAK_DARK)
    _box(mesh, -1.04, 0.11, -0.38, -0.12, 0.66, 0.38, OAK)
    _box(mesh, -1.06, 0.64, -0.40, -0.10, 0.72, 0.40, IRON)
    _box(mesh, 0.04, 0.11, -0.34, 1.04, 0.62, 0.36, PALE_WOOD)
    _box(mesh, -0.82, 0.70, -0.26, -0.18, 1.14, 0.24, SPICE_OCHRE)
    _box(mesh, 0.14, 0.60, -0.24, 0.86, 1.06, 0.26, SPICE_RED)
    return mesh


def mast_shaft() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.32, 0.0), 0.46, 0.42, OAK_DARK, 10)
    _cylinder(mesh, (0.0, 0.28, 0.0), (0.0, 3.60, 0.0), 0.34, 0.31, PALE_WOOD, 10)
    for hy in (0.88, 2.04, 3.12):
        _cylinder(mesh, (0.0, hy - 0.06, 0.0), (0.0, hy + 0.06, 0.0), 0.36, 0.36, IRON, 10)
    return mesh


PARTS = {
    "armour-display": armour_display,
    "sea-artefact-shelf": sea_artefact_shelf,
    "inn-dining-table": inn_dining_table,
    "cobweb-trellis": cobweb_trellis,
    "berth-partition": berth_partition,
    "spice-dunnage": spice_dunnage,
    "mast-shaft": mast_shaft,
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
        "asset": {"version": "2.0", "generator": "indemma-harlond-h3", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Harlond H3 landmarks",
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
