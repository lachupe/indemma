from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/forlond_civic"

MARBLE = "e8e5dc"
MARBLE_SHADE = "cfc9bc"
MARBLE_TRIM = "b8b1a2"
SILVER = "bfc7cf"
GOLD = "d4ab46"
OAK = "7c5c3c"
OAK_DARK = "523b26"
PALE_WOOD = "b59c78"
PARCHMENT = "ded1ae"
BOOK_BLUE = "33547d"
BOOK_SILVER = "8e9aa6"
BOOK_RED = "8f302c"
BOOK_GREEN = "3e6946"
LORIEN_GREEN = "2e633a"
LORIEN_RED = "9c2628"
MALLORN_GOLD = "e0b84c"
BARK_SILVER = "a8a49c"
LEAF_LIGHT = "639148"
LEAF_DARK = "446b32"
WATER_BLUE = "5c9cb5"
PLUSH_BLUE = "3a5275"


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
    for (p0, p1), (q0, q1) in zip(pairwise(ring0 + [ring0[0]]), pairwise(ring1 + [ring1[0]])):
        mesh.add_fan([p0, p1, q1, q0], paint)
    mesh.add_fan(list(reversed(ring0)), paint)
    mesh.add_fan(ring1, paint)


def lore_bookcase() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.60, 0.0, -0.31, 1.60, 0.14, 0.31, PALE_WOOD)
    _box(mesh, -1.60, 2.94, -0.31, 1.60, 3.10, 0.31, PALE_WOOD)
    for sx in (-1.52, 1.52):
        _box(mesh, sx - 0.06, 0.12, -0.28, sx + 0.06, 2.96, 0.28, OAK)
    _box(mesh, -1.48, 0.13, -0.29, 1.48, 2.95, -0.21, OAK_DARK)
    cols = (BOOK_BLUE, BOOK_SILVER, BOOK_GREEN, BOOK_RED, PARCHMENT)
    for s_idx, sy in enumerate((0.64, 1.18, 1.72, 2.26)):
        _box(mesh, -1.47, sy - 0.035, -0.22, 1.47, sy + 0.035, 0.25, PALE_WOOD)
        by0 = sy + 0.03
        for b in range(11):
            bx = -1.32 + b * 0.264
            bh = 0.32 + 0.025 * ((b + s_idx) % 4)
            bd = 0.19 + 0.012 * (b % 3)
            _box(mesh, bx - 0.095, by0, -0.17, bx + 0.095, by0 + bh, -0.17 + bd, cols[(b + s_idx) % len(cols)])
    for b in range(11):
        bx = -1.32 + b * 0.264
        bh = 0.33 + 0.022 * (b % 4)
        bd = 0.19 + 0.012 * ((b + 1) % 3)
        _box(mesh, bx - 0.095, 0.135, -0.17, bx + 0.095, 0.135 + bh, -0.17 + bd, cols[(b + 2) % len(cols)])
    return mesh


def reading_desk() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.94, 0.94):
        _box(mesh, sx - 0.06, 0.0, -0.34, sx + 0.06, 0.78, 0.34, OAK_DARK)
    _box(mesh, -0.96, 0.20, -0.05, 0.96, 0.28, 0.05, OAK_DARK)
    _box(mesh, -1.05, 0.76, -0.44, 1.05, 0.85, 0.44, PALE_WOOD)
    _box(mesh, -0.78, 0.84, -0.24, -0.14, 0.90, 0.24, BOOK_BLUE)
    _box(mesh, -0.74, 0.89, -0.20, -0.18, 0.93, 0.20, PARCHMENT)
    for k, rx in enumerate((0.26, 0.44, 0.62)):
        _cylinder(mesh, (rx, 0.88 + 0.004 * k, -0.26), (rx, 0.88 + 0.004 * k, 0.22), 0.042, 0.042, PARCHMENT, 8)
    for sz in (-0.48, 0.48):
        for bx in (-0.72, 0.72):
            _box(mesh, bx - 0.05, 0.0, sz - 0.08, bx + 0.05, 0.46, sz + 0.08, OAK_DARK)
        _box(mesh, -0.84, 0.44, sz - 0.12, 0.84, 0.51, sz + 0.12, PALE_WOOD)
    return mesh


def lorien_standard() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.04, 1.04):
        _box(mesh, sx - 0.14, 0.0, -0.16, sx + 0.14, 0.24, 0.16, MARBLE_SHADE)
        _cylinder(mesh, (sx, 0.20, 0.0), (sx, 3.58, 0.0), 0.055, 0.045, SILVER, 8)
    _cylinder(mesh, (-1.18, 3.44, 0.0), (1.18, 3.44, 0.0), 0.048, 0.048, GOLD, 8)
    _box(mesh, -0.96, 0.48, -0.032, 0.96, 3.42, 0.032, LORIEN_GREEN)
    for sx in (-0.91, 0.91):
        _box(mesh, sx - 0.11, 0.54, -0.039, sx + 0.11, 3.36, 0.039, LORIEN_RED)
    _box(mesh, -0.94, 0.50, -0.048, 0.94, 0.74, 0.048, LORIEN_RED)
    _box(mesh, -0.94, 3.16, -0.048, 0.94, 3.40, 0.048, LORIEN_RED)
    _box(mesh, -0.09, 1.06, -0.056, 0.09, 2.26, 0.056, SILVER)
    _box(mesh, -0.52, 2.08, -0.066, 0.52, 2.86, 0.066, MALLORN_GOLD)
    _box(mesh, -0.34, 2.82, -0.074, 0.34, 3.04, 0.074, MALLORN_GOLD)
    return mesh


def foyer_tree() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.44, 0.0), 0.72, 0.68, MARBLE, 8)
    _cylinder(mesh, (0.0, 0.40, 0.0), (0.0, 0.50, 0.0), 0.74, 0.74, MARBLE_SHADE, 8)
    _cylinder(mesh, (0.0, 0.42, 0.0), (0.0, 0.48, 0.0), 0.62, 0.60, OAK_DARK, 8)
    _cylinder(mesh, (0.0, 0.44, 0.0), (0.0, 1.72, 0.0), 0.13, 0.08, BARK_SILVER, 8)
    _cylinder(mesh, (0.0, 1.62, 0.0), (0.0, 2.94, 0.0), 0.56, 0.12, LEAF_LIGHT, 8)
    for k in range(5):
        ang = k * (2.0 * pi / 5.0) + 0.2
        cx, cz = 0.26 * cos(ang), 0.26 * sin(ang)
        _cylinder(mesh, (cx * 0.4, 1.56 + 0.03 * k, cz * 0.4), (cx * 1.6, 2.22 + 0.08 * (k % 3), cz * 1.6), 0.34, 0.14, LEAF_DARK if k % 2 else LEAF_LIGHT, 7)
    return mesh


def study_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.38, 1.38):
        for sz in (-0.52, 0.52):
            _box(mesh, sx - 0.07, 0.0, sz - 0.07, sx + 0.07, 0.80, sz + 0.07, OAK_DARK)
    _box(mesh, -1.42, 0.20, -0.54, 1.42, 0.27, 0.54, OAK_DARK)
    _box(mesh, -1.60, 0.78, -0.66, 1.60, 0.88, 0.66, OAK)
    for k, (sx, sz) in enumerate(((-1.34, -0.26), (-1.34, 0.24), (-0.36, -0.22), (-0.36, 0.22))):
        _cylinder(mesh, (sx, 0.905 + 0.003 * k, sz - 0.18), (sx, 0.905 + 0.003 * k, sz + 0.18), 0.042, 0.042, PARCHMENT, 8)
    _box(mesh, -1.12, 0.87, -0.14, -0.56, 0.95, 0.26, BOOK_RED)
    _box(mesh, -1.04, 0.94, -0.08, -0.62, 1.00, 0.22, BOOK_BLUE)
    _box(mesh, 0.78, 0.87, -0.18, 1.24, 0.93, 0.16, BOOK_GREEN)
    _box(mesh, 0.86, 0.92, -0.12, 1.20, 0.97, 0.12, BOOK_RED)
    for sz, back_z in ((-0.78, -0.94), (0.78, 0.94)):
        for cx in (-0.28, 0.28):
            _box(mesh, cx - 0.05, 0.0, sz - 0.20, cx + 0.05, 0.48, sz + 0.20, OAK_DARK)
        _box(mesh, -0.36, 0.46, sz - 0.24, 0.36, 0.56, sz + 0.24, PLUSH_BLUE)
        z0, z1 = (back_z - 0.05, back_z + 0.05)
        _box(mesh, -0.34, 0.52, z0, 0.34, 1.18, z1, PLUSH_BLUE)
    return mesh


def court_fountain() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.20, 0.0), 2.20, 2.16, MARBLE_SHADE, 8)
    for k in range(8):
        a0 = k * (2.0 * pi / 8.0)
        a1 = (k + 1) * (2.0 * pi / 8.0)
        mx, mz = 1.94 * cos((a0 + a1) * 0.5), 1.94 * sin((a0 + a1) * 0.5)
        tx, tz = cos(a1) - cos(a0), sin(a1) - sin(a0)
        ln = (tx * tx + tz * tz) ** 0.5
        tx, tz = tx / ln, tz / ln
        nx, nz = -tz, tx
        y0_k = 0.155 + 0.005 * k
        p0 = np.array([mx - tx * 0.84 - nx * 0.18, y0_k, mz - tz * 0.84 - nz * 0.18])
        p1 = np.array([mx + tx * 0.84 - nx * 0.18, y0_k, mz + tz * 0.84 - nz * 0.18])
        p2 = np.array([mx + tx * 0.84 + nx * 0.18, y0_k, mz + tz * 0.84 + nz * 0.18])
        p3 = np.array([mx - tx * 0.84 + nx * 0.18, y0_k, mz - tz * 0.84 + nz * 0.18])
        q0, q1, q2, q3 = [pt + np.array([0.0, 0.56 + 0.006 * k, 0.0]) for pt in (p0, p1, p2, p3)]
        paint = srgb_hex(MARBLE)
        for face in ((p0, p3, p2, p1), (q0, q1, q2, q3), (p0, p1, q1, q0), (p2, p3, q3, q2), (p0, q0, q3, p3), (p1, p2, q2, q1)):
            mesh.add_fan(list(face), paint)
    _cylinder(mesh, (0.0, 0.145, 0.0), (0.0, 0.64, 0.0), 1.78, 1.78, WATER_BLUE, 8)
    _cylinder(mesh, (0.0, 0.135, 0.0), (0.0, 1.56, 0.0), 0.42, 0.28, MARBLE, 8)
    _cylinder(mesh, (0.0, 1.48, 0.0), (0.0, 1.76, 0.0), 0.52, 0.96, MARBLE_SHADE, 8)
    _cylinder(mesh, (0.0, 1.66, 0.0), (0.0, 1.73, 0.0), 0.84, 0.84, WATER_BLUE, 8)
    _cylinder(mesh, (0.0, 1.69, 0.0), (0.0, 2.22, 0.0), 0.18, 0.10, MARBLE, 8)
    _cylinder(mesh, (0.0, 2.18, 0.0), (0.0, 2.36, 0.0), 0.12, 0.03, SILVER, 8)
    return mesh


PARTS = {
    "lore-bookcase": lore_bookcase,
    "reading-desk": reading_desk,
    "lorien-standard": lorien_standard,
    "foyer-tree": foyer_tree,
    "study-table": study_table,
    "court-fountain": court_fountain,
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
        "asset": {"version": "2.0", "generator": "indemma-forlond-civic", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Forlond civic landmarks",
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
