from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh
from tools.house_lab.rivendell_landmarks import (
    ROOT,
    WatertightMesh,
    srgb_hex,
    write_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_residual_c"
GENERATOR = "tools/house_lab/rivendell_residual_c.py"

MARBLE_WHITE = srgb_hex("#ebe8e1")
MARBLE_VEIN = srgb_hex("#cfc9be")
BRONZE = srgb_hex("#8d6b3c")
GILDED_GOLD = srgb_hex("#cfa44a")
GOLD_BRIGHT = srgb_hex("#e4c062")
MIRROR_SILVER = srgb_hex("#c9d8e2")
MIRROR_SHEEN = srgb_hex("#e6f1f7")
PAINT_SKY = srgb_hex("#354d66")
PAINT_PEAK = srgb_hex("#222b36")
PAINT_SUN = srgb_hex("#d9a94e")
PAINT_BANNER = srgb_hex("#8c312b")
SILVER_BRIGHT = srgb_hex("#d4dce2")
CANDLE_WAX = srgb_hex("#f2ecdc")
CANDLE_GLOW = srgb_hex("#ffe29a")
CRYSTAL_PRISM = srgb_hex("#d6ecff")
DAYLIGHT_SKY = srgb_hex("#c5e4f5")
DAYLIGHT_BRIGHT = srgb_hex("#e8f6ff")
OAK_POLISH = srgb_hex("#8d613c")
OAK_DARK = srgb_hex("#593d26")
OAK_PALE = srgb_hex("#b5976d")
STONE_SLATE = srgb_hex("#a8b2ba")
BLUE_GLOW = srgb_hex("#58c4ff")
BLUE_CORE = srgb_hex("#b8ecff")
CUSHION_SKY = srgb_hex("#8bb6cf")
WHITE_WOOD = srgb_hex("#eae7de")
WHITE_SHADE = srgb_hex("#d5d0c4")
PARCHMENT = srgb_hex("#dfd0aa")
MAP_SAGE = srgb_hex("#6a8466")
MAP_BLUE = srgb_hex("#5a889c")
MAP_INK = srgb_hex("#3f3529")
GREEN_CLOTH = srgb_hex("#204b34")
GREEN_BRIGHT = srgb_hex("#2c6345")
MATTRESS_WOOL = srgb_hex("#d9d2bf")
IRON_DARK = srgb_hex("#2d3138")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 12) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _add_collar(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 0.94, col * 0.85)


def _add_rod(mesh: WatertightMesh, p0: tuple[float, float, float], p1: tuple[float, float, float], rad: float, col: np.ndarray, sides: int = 6) -> None:
    mesh.add_tube(
        [np.array(p0, dtype=np.float64), np.array(p1, dtype=np.float64)],
        [rad, rad],
        sides,
        lambda _s, _i, c=col: c,
    )


def build_mirror_arcade() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.65, 0.02, -0.06, 0.65, 3.30, 0.04, MARBLE_VEIN)
    mesh.add_box(-0.68, 0.0, -0.04, 0.68, 0.22, 0.19, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.66, 0.21, -0.03, 0.66, 0.36, 0.155, MARBLE_VEIN)
    mesh.add_box(-0.67, 0.35, -0.02, 0.67, 0.44, 0.18, GILDED_GOLD)
    for sx in (-1.0, 1.0):
        px0 = -0.68 if sx < 0 else 0.52
        px1 = -0.52 if sx < 0 else 0.68
        cx = sx * 0.60
        mesh.add_box(px0, 0.435, -0.015, px1, 2.94, 0.165, MARBLE_WHITE)
        for dx in (-0.04, 0.0, 0.04):
            mesh.add_box(cx + dx - 0.012, 0.50, 0.158, cx + dx + 0.012, 2.86, 0.190 + (0.006 if dx == 0.0 else 0.0), MARBLE_VEIN)
        mesh.add_box(px0 + 0.006, 2.93, -0.01, px1 - 0.006, 3.05, 0.20, GILDED_GOLD)
    mesh.add_box(-0.51, 0.445, 0.035, 0.51, 2.97, 0.095, MIRROR_SILVER)
    for idx, (x0, y0, x1, y1, z1) in enumerate((
        (-0.42, 0.78, -0.08, 1.98, 0.106),
        (-0.26, 1.38, 0.20, 2.52, 0.114),
        (0.06, 0.90, 0.40, 1.84, 0.110),
    )):
        pts = [
            np.array([x0, y0, z1 - 0.006], dtype=np.float64),
            np.array([x1, y1, z1 - 0.006], dtype=np.float64),
        ]
        mesh.add_tube(pts, [0.020 + 0.002 * idx, 0.016], 6, lambda _s, _i: MIRROR_SHEEN)
    arch_pts = [
        np.array([-0.57 * math.cos(math.pi * i / 12.0), 2.96 + 0.42 * math.sin(math.pi * i / 12.0), 0.15], dtype=np.float64)
        for i in range(13)
    ]
    mesh.add_tube(arch_pts, [0.07] * len(arch_pts), 8, lambda s, _i: GILDED_GOLD if s % 2 == 0 else BRONZE)
    mesh.add_box(-0.68, 3.045, -0.03, 0.68, 3.16, 0.19, MARBLE_WHITE)
    mesh.add_box(-0.14, 3.30, 0.07, 0.14, 3.50, 0.22, GOLD_BRIGHT)
    mesh.add_octa_cluster(np.array([0.0, 3.32, 0.17], dtype=np.float64), 0.12, 0.11, 0.045, BRONZE, yaw=0.0)
    return mesh


def build_arcade_window() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.65, 0.02, -0.06, 0.65, 3.30, 0.04, MARBLE_VEIN)
    mesh.add_box(-0.68, 0.0, -0.04, 0.68, 0.80, 0.18, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.67, 0.79, -0.02, 0.67, 0.90, 0.215, GILDED_GOLD)
    for sx in (-1.0, 1.0):
        px0 = -0.68 if sx < 0 else 0.52
        px1 = -0.52 if sx < 0 else 0.68
        cx = sx * 0.60
        mesh.add_box(px0, 0.895, -0.015, px1, 2.94, 0.165, MARBLE_WHITE)
        for dx in (-0.04, 0.0, 0.04):
            mesh.add_box(cx + dx - 0.012, 0.96, 0.158, cx + dx + 0.012, 2.86, 0.190 + (0.006 if dx == 0.0 else 0.0), MARBLE_VEIN)
        mesh.add_box(px0 + 0.006, 2.93, -0.01, px1 - 0.006, 3.05, 0.20, GILDED_GOLD)
    mesh.add_box(-0.51, 0.895, 0.035, 0.51, 2.97, 0.092, DAYLIGHT_SKY)
    mesh.add_box(-0.505, 2.02, 0.040, 0.505, 2.952, 0.096, DAYLIGHT_BRIGHT)
    mesh.add_box(-0.028, 0.90, 0.088, 0.028, 2.965, 0.132, GILDED_GOLD)
    for ty in (1.40, 1.94, 2.48):
        mesh.add_box(-0.508, ty - 0.024, 0.090, 0.508, ty + 0.024, 0.124, BRONZE)
    arch_pts = [
        np.array([-0.57 * math.cos(math.pi * i / 12.0), 2.96 + 0.42 * math.sin(math.pi * i / 12.0), 0.15], dtype=np.float64)
        for i in range(13)
    ]
    mesh.add_tube(arch_pts, [0.07] * len(arch_pts), 8, lambda s, _i: GILDED_GOLD if s % 2 == 0 else BRONZE)
    mesh.add_box(-0.68, 3.045, -0.03, 0.68, 3.16, 0.19, MARBLE_WHITE)
    mesh.add_box(-0.14, 3.30, 0.07, 0.14, 3.50, 0.22, MARBLE_WHITE)
    return mesh


def build_victory_painting() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.85, 0.02, -0.06, 0.85, 2.22, 0.04, MARBLE_VEIN)
    mesh.add_box(-0.88, 0.0, -0.03, 0.88, 0.14, 0.13, GILDED_GOLD)
    mesh.add_box(-0.88, 2.11, -0.03, 0.88, 2.25, 0.13, GILDED_GOLD)
    mesh.add_box(-0.87, 0.145, -0.02, -0.74, 2.105, 0.12, BRONZE)
    mesh.add_box(0.74, 0.145, -0.02, 0.87, 2.105, 0.12, BRONZE)
    mesh.add_box(-0.73, 0.15, 0.035, 0.73, 2.10, 0.075, PAINT_SKY)
    for idx, (px0, px1, py1, zf) in enumerate((
        (-0.70, -0.14, 1.18, 0.092),
        (-0.22, 0.34, 1.46, 0.088),
        (0.20, 0.70, 1.10, 0.096),
    )):
        mesh.add_box(px0, 0.16 + 0.008 * idx, 0.064 + 0.006 * idx, px1, py1, zf, PAINT_PEAK)
    for idx in range(5):
        ang = 0.25 + idx * 0.22
        pts = [
            np.array([0.0, 1.38, 0.105 + idx * 0.004], dtype=np.float64),
            np.array([math.cos(ang) * 0.62, 1.38 + math.sin(ang) * 0.56, 0.105 + idx * 0.004], dtype=np.float64),
        ]
        mesh.add_tube(pts, [0.028, 0.012], 6, lambda _s, _i: PAINT_SUN)
    for sx, top_y, z_off in ((-0.46, 1.82, 0.128), (-0.08, 1.94, 0.136), (0.30, 1.86, 0.144)):
        _add_rod(mesh, (sx, 0.22, z_off), (sx, top_y, z_off), 0.020, SILVER_BRIGHT, 6)
        mesh.add_box(sx + 0.015, top_y - 0.54, z_off - 0.016, sx + 0.23, top_y - 0.14, z_off + 0.018, PAINT_BANNER)
        mesh.add_octa_cluster(np.array([sx, top_y + 0.04, z_off], dtype=np.float64), 0.036, 0.08, 0.028, GOLD_BRIGHT, yaw=0.0)
    return mesh


def build_grand_chandelier() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_collar(mesh, 0.0, 0.0, 1.30, 1.40, 0.22, BRONZE, 12)
    _add_collar(mesh, 0.0, 0.0, 0.28, 1.32, 0.045, GILDED_GOLD, 10)
    mesh.add_octa_cluster(np.array([0.0, 0.14, 0.0], dtype=np.float64), 0.11, 0.14, 0.11, CRYSTAL_PRISM, yaw=0.2)
    _add_collar(mesh, 0.0, 0.0, 0.0, 0.08, 0.042, GOLD_BRIGHT, 8)
    for ring_y, rad, tube_r, spokes, count, candle_h in (
        (0.42, 1.04, 0.052, 4, 8, 0.20),
        (0.84, 0.62, 0.044, 4, 4, 0.18),
    ):
        hoop_pts = [
            np.array([
                rad * math.cos(math.tau * i / 16.0),
                ring_y + 0.004 * (i % 3),
                rad * math.sin(math.tau * i / 16.0),
            ], dtype=np.float64)
            for i in range(16)
        ]
        mesh.add_tube(hoop_pts, [tube_r] * len(hoop_pts), 8, lambda s, _i: GILDED_GOLD if s % 2 == 0 else BRONZE)
        for k in range(spokes):
            ang = math.tau * k / spokes + (0.0 if rad > 0.8 else math.pi * 0.25)
            ca, sa = math.cos(ang), math.sin(ang)
            _add_rod(mesh, (ca * 0.04, ring_y, sa * 0.04), (ca * rad, ring_y, sa * rad), 0.024, BRONZE, 6)
            _add_rod(mesh, (ca * rad, ring_y + 0.03, sa * rad), (ca * 0.12, 1.28, sa * 0.12), 0.016, GILDED_GOLD, 6)
        for c_idx in range(count):
            ang = math.tau * c_idx / count + (0.0 if count == 8 else math.pi * 0.25)
            cx = (rad + 0.02) * math.cos(ang)
            cz = (rad + 0.02) * math.sin(ang)
            _add_collar(mesh, cx, cz, ring_y + 0.02, ring_y + 0.08, 0.062, BRONZE, 8)
            _add_collar(mesh, cx, cz, ring_y + 0.075, ring_y + 0.075 + candle_h, 0.036, CANDLE_WAX, 8)
            mesh.add_octa_cluster(
                np.array([cx, ring_y + 0.12 + candle_h, cz], dtype=np.float64),
                0.038,
                0.065,
                0.038,
                CANDLE_GLOW,
                yaw=ang,
            )
    return mesh


def _pad4(b: bytes, fill: bytes = b"\x00") -> bytes:
    rem = len(b) % 4
    return b if rem == 0 else b + fill * (4 - rem)


def write_multi_glb(
    path: Path,
    parts: list[tuple[WatertightMesh, dict]],
    name: str,
    generator: str,
    extensions_used: list[str] | None = None,
) -> dict:
    chunks: list[bytes] = []
    offset = 0
    buffer_views: list[dict] = []
    accessors: list[dict] = []
    materials: list[dict] = []
    primitives: list[dict] = []
    all_mins: list[np.ndarray] = []
    all_maxs: list[np.ndarray] = []
    total_tris = 0

    for mat_idx, (mesh, material) in enumerate(parts):
        verts = np.array(mesh.verts, dtype="<f4")
        norms = np.array(mesh.norms, dtype="<f4")
        uvs = np.array(mesh.uvs, dtype="<f4")
        cols = np.array(mesh.cols, dtype="<f4")
        idx_dtype = "<u2" if len(verts) < 65535 else "<u4"
        idx_comp = 5123 if idx_dtype == "<u2" else 5125
        indices = np.array(mesh.indices, dtype=idx_dtype)

        vmin_arr = verts.min(axis=0)
        vmax_arr = verts.max(axis=0)
        all_mins.append(vmin_arr)
        all_maxs.append(vmax_arr)
        vmin = [float(x) for x in vmin_arr]
        vmax = [float(x) for x in vmax_arr]

        base_bv = len(buffer_views)
        base_acc = len(accessors)
        for arr, target in (
            (verts, 34962),
            (norms, 34962),
            (uvs, 34962),
            (cols, 34962),
            (indices, 34963),
        ):
            raw = arr.tobytes()
            padded = _pad4(raw)
            buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw), "target": target})
            chunks.append(padded)
            offset += len(padded)

        accessors.extend([
            {"bufferView": base_bv, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": vmin, "max": vmax},
            {"bufferView": base_bv + 1, "componentType": 5126, "count": len(norms), "type": "VEC3"},
            {"bufferView": base_bv + 2, "componentType": 5126, "count": len(uvs), "type": "VEC2"},
            {"bufferView": base_bv + 3, "componentType": 5126, "count": len(cols), "type": "VEC4"},
            {"bufferView": base_bv + 4, "componentType": idx_comp, "count": len(indices), "type": "SCALAR"},
        ])
        materials.append(material)
        primitives.append({
            "attributes": {
                "POSITION": base_acc,
                "NORMAL": base_acc + 1,
                "TEXCOORD_0": base_acc + 2,
                "COLOR_0": base_acc + 3,
            },
            "indices": base_acc + 4,
            "material": mat_idx,
        })
        total_tris += len(indices) // 3

    blob = b"".join(chunks)
    gltf: dict = {
        "asset": {
            "version": "2.0",
            "generator": generator,
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": materials,
        "meshes": [{"name": name, "primitives": primitives}],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    if extensions_used:
        gltf["extensionsUsed"] = list(extensions_used)

    json_bytes = _pad4(json.dumps(gltf, separators=(",", ":"), sort_keys=True).encode("utf-8"), b" ")
    total_len = 12 + 8 + len(json_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    chunk_json = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    chunk_bin = struct.pack("<II", len(blob), 0x004E4942) + blob
    data = header + chunk_json + chunk_bin
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)

    gmin = [float(x) for x in np.vstack(all_mins).min(axis=0)]
    gmax = [float(x) for x in np.vstack(all_maxs).max(axis=0)]
    return {
        "min": gmin,
        "max": gmax,
        "size": [gmax[i] - gmin[i] for i in range(3)],
        "triangles": total_tris,
        "sha256_16": hashlib.sha256(data).hexdigest()[:16],
    }


def model_stand_in_row(path: Path, shape: str) -> list:
    lo_arr, hi_arr = part_mesh.bounds(part_mesh.read(path))
    lo = [round(float(v), 4) for v in lo_arr]
    hi = [round(float(v), 4) for v in hi_arr]
    dim = [round(hi[i] - lo[i], 4) for i in range(3)]
    return [shape, lo, dim, hashlib.sha256(path.read_bytes()).hexdigest()[:16]]


def build_blue_room_table() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    opaque = WatertightMesh()
    opaque.add_box(-0.62, 0.0, -0.10, 0.62, 0.11, 0.10, OAK_DARK, OAK_POLISH, OAK_DARK)
    opaque.add_box(-0.10, 0.01, -0.62, 0.10, 0.10, 0.62, OAK_DARK, OAK_POLISH, OAK_DARK)
    _add_collar(opaque, 0.0, 0.0, 0.09, 0.72, 0.18, OAK_POLISH, 12)
    _add_collar(opaque, 0.0, 0.0, 0.70, 0.77, 0.26, OAK_DARK, 12)
    _add_collar(opaque, 0.0, 0.0, 0.75, 0.82, 1.02, OAK_POLISH, 16)
    _add_collar(opaque, 0.0, 0.0, 0.81, 0.88, 0.14, STONE_SLATE, 12)
    _add_collar(opaque, 0.0, 0.0, 0.87, 0.95, 0.28, STONE_SLATE, 12)
    _add_collar(opaque, 0.0, 0.0, 0.94, 1.03, 0.36, MARBLE_VEIN, 14)

    glow = WatertightMesh()
    glow.add_octa_cluster(np.array([0.0, 1.07, 0.0], dtype=np.float64), 0.24, 0.09, 0.24, BLUE_GLOW, yaw=0.2)
    glow.add_octa_cluster(np.array([0.0, 1.09, 0.0], dtype=np.float64), 0.14, 0.07, 0.14, BLUE_CORE, yaw=0.7)

    mat_opaque = {
        "name": "rivendell_blue_room_table",
        "pbrMetallicRoughness": {
            "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
            "metallicFactor": 0.0,
            "roughnessFactor": 0.88,
        },
    }
    mat_glow = {
        "name": "rivendell_blue_room_table_glow",
        "pbrMetallicRoughness": {
            "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
            "metallicFactor": 0.05,
            "roughnessFactor": 0.22,
        },
        "emissiveFactor": [0.35, 0.78, 1.0],
        "extensions": {
            "KHR_materials_emissive_strength": {
                "emissiveStrength": 2.0,
            }
        },
    }
    return [(opaque, mat_opaque), (glow, mat_glow)], ["KHR_materials_emissive_strength"]


def build_blue_room_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.28
        mesh.add_box(lx - 0.045, 0.0, 0.245, lx + 0.045, 0.46, 0.335, OAK_DARK)
        mesh.add_box(lx - 0.045, 0.0, -0.335, lx + 0.045, 1.00, -0.245, OAK_DARK)
    mesh.add_box(-0.36, 0.39, -0.35, 0.36, 0.455, 0.37, OAK_POLISH)
    mesh.add_box(-0.31, 0.442, -0.28, 0.31, 0.52, 0.32, CUSHION_SKY)
    for idx, sx in enumerate((-0.18, 0.0, 0.18)):
        mesh.add_box(sx - 0.04, 0.435 + 0.004 * idx, -0.325 + 0.004 * idx, sx + 0.04, 0.98, -0.255 + 0.004 * idx, OAK_POLISH)
    mesh.add_box(-0.34, 0.96, -0.34, 0.34, 1.06, -0.24, OAK_POLISH)
    return mesh


def build_parchment_flatfile() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.57, 0.0, -0.36, 1.57, 0.08, 0.36, WHITE_SHADE)
    mesh.add_box(-1.56, 0.07, -0.375, 1.56, 1.01, -0.31, WHITE_WOOD)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 1.53 - 0.05, 0.07, -0.30, sx * 1.53 + 0.05, 1.01, 0.37, WHITE_WOOD)
    shelf_ys = (0.08, 0.31, 0.54, 0.77)
    for sy in shelf_ys:
        mesh.add_box(-1.47, sy, -0.29, 1.47, sy + 0.036, 0.36, WHITE_SHADE)
        for bx in (-1.0, 0.0, 1.0):
            mesh.add_box(bx - 0.11, sy + 0.006, 0.355, bx + 0.11, sy + 0.030, 0.382, BRONZE)
    for dx in (-0.52, 0.52):
        for tier in range(3):
            mesh.add_box(dx - 0.035, shelf_ys[tier] + 0.032, -0.285, dx + 0.035, shelf_ys[tier + 1] + 0.004, 0.35, WHITE_WOOD)
    for dx in (-0.52, 0.52):
        mesh.add_box(dx - 0.035, 0.802, -0.285, dx + 0.035, 0.995, 0.35, WHITE_WOOD)
    for bay_x in (-1.0, 0.0, 1.0):
        for tier, sy in enumerate(shelf_ys):
            base_y = sy + 0.088
            for k in range(3):
                sx = bay_x + (k - 1) * 0.23
                col = PARCHMENT if (k + tier) % 2 == 0 else CANDLE_WAX
                _add_rod(mesh, (sx, base_y, -0.22), (sx, base_y, 0.32 - 0.02 * k), 0.048, col, 8)
                _add_rod(mesh, (sx, base_y, 0.14), (sx, base_y, 0.18), 0.052, GREEN_CLOTH if k % 2 == 0 else GILDED_GOLD, 8)
    mesh.add_box(-1.60, 0.99, -0.39, 1.60, 1.06, 0.39, WHITE_WOOD)
    return mesh


def build_deeds_map_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx, lz = sx * 1.42, sz * 0.62
            mesh.add_box(lx - 0.085, 0.0, lz - 0.085, lx + 0.085, 0.08, lz + 0.085, OAK_DARK)
            mesh.add_box(lx - 0.065, 0.07, lz - 0.065, lx + 0.065, 0.76, lz + 0.065, OAK_PALE)
    for sz in (-1.0, 1.0):
        mesh.add_box(-1.36, 0.22, sz * 0.62 - 0.035, 1.36, 0.28, sz * 0.62 + 0.035, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 1.42 - 0.035, 0.29, -0.56, sx * 1.42 + 0.035, 0.35, 0.56, OAK_DARK)
    mesh.add_box(-1.54, 0.70, -0.72, 1.54, 0.78, 0.72, OAK_PALE)
    mesh.add_box(-1.60, 0.77, -0.78, 1.60, 0.83, 0.78, OAK_POLISH)
    mesh.add_box(-1.02, 0.826, -0.56, 0.96, 0.848, 0.56, PARCHMENT)
    mesh.add_box(-0.84, 0.844, -0.34, -0.18, 0.862, 0.36, MAP_SAGE)
    mesh.add_box(-0.08, 0.845, -0.16, 0.78, 0.860, 0.14, MAP_BLUE)
    mesh.add_box(0.08, 0.846, -0.44, 0.64, 0.868, -0.24, MAP_INK)
    mesh.add_box(-0.62, 0.846, 0.26, 0.52, 0.864, 0.44, MAP_SAGE)
    for idx, (rx, rz0, rz1) in enumerate(((-1.26, -0.48, 0.44), (1.16, -0.52, 0.20))):
        _add_rod(mesh, (rx, 0.872 + 0.004 * idx, rz0), (rx, 0.872 + 0.004 * idx, rz1), 0.048, PARCHMENT if idx == 0 else CANDLE_WAX, 8)
    for sx, sz in ((-0.94, -0.48), (0.88, -0.48), (-0.94, 0.48), (0.88, 0.48)):
        mesh.add_box(sx - 0.045, 0.844, sz - 0.045, sx + 0.045, 0.882, sz + 0.045, GILDED_GOLD)
    _add_collar(mesh, 1.28, 0.42, 0.825, 0.90, 0.058, BRONZE, 10)
    _add_rod(mesh, (1.28, 0.88, 0.42), (1.36, 0.92, 0.36), 0.012, CANDLE_WAX, 6)
    return mesh


def build_green_highback_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.26
        mesh.add_box(lx - 0.042, 0.0, 0.228, lx + 0.042, 0.46, 0.312, OAK_DARK)
        mesh.add_box(lx - 0.042, 0.0, -0.312, lx + 0.042, 1.20, -0.228, OAK_DARK)
    mesh.add_box(-0.34, 0.39, -0.34, 0.34, 0.455, 0.35, OAK_PALE)
    mesh.add_box(-0.29, 0.442, -0.27, 0.29, 0.515, 0.30, GREEN_CLOTH)
    mesh.add_box(-0.32, 0.435, -0.35, 0.32, 1.24, -0.26, OAK_PALE)
    mesh.add_box(-0.25, 0.54, -0.265, 0.25, 1.14, -0.205, GREEN_BRIGHT)
    return mesh


def build_ranger_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 0.54
        mesh.add_box(px - 0.05, 0.0, 0.98, px + 0.05, 0.88, 1.08, OAK_DARK)
        mesh.add_box(px - 0.05, 0.0, -1.08, px + 0.05, 0.56, -0.98, OAK_DARK)
        mesh.add_box(sx * 0.52 - 0.038, 0.22, -0.985, sx * 0.52 + 0.038, 0.38, 0.985, OAK_PALE)
    mesh.add_box(-0.495, 0.24, 0.99, 0.495, 0.85, 1.07, OAK_POLISH)
    mesh.add_box(-0.495, 0.18, -1.07, 0.495, 0.53, -0.99, OAK_POLISH)
    mesh.add_box(-0.49, 0.26, -0.97, 0.49, 0.48, 0.97, MATTRESS_WOOL)
    mesh.add_box(-0.505, 0.43, -0.95, 0.505, 0.56, 0.44, GREEN_CLOTH)
    mesh.add_box(-0.495, 0.47, 0.435, 0.495, 0.545, 0.56, CANDLE_WAX)
    mesh.add_box(-0.36, 0.475, 0.60, 0.36, 0.61, 0.95, CANDLE_WAX)
    return mesh


def build_ranger_foot_chest() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.25, 0.46, 0.05, 0.25, IRON_DARK)
    mesh.add_box(-0.45, 0.045, -0.24, 0.45, 0.42, 0.24, OAK_DARK)
    mesh.add_box(-0.47, 0.415, -0.258, 0.47, 0.532, 0.258, OAK_POLISH)
    for sx in (-1.0, 1.0):
        bx = sx * 0.32
        mesh.add_box(bx - 0.025, 0.055, -0.268, bx + 0.025, 0.54, 0.268, IRON_DARK)
    mesh.add_box(-0.07, 0.34, 0.236, 0.07, 0.47, 0.272, IRON_DARK)
    return mesh


SPECS: dict[str, list[tuple[str, str, str, object]]] = {
    "C1": [
        ("rivendell_mirror_arcade", "mirror-arcade.glb", "panel", build_mirror_arcade),
        ("rivendell_arcade_window", "arcade-window.glb", "panel", build_arcade_window),
        ("rivendell_victory_painting", "victory-painting.glb", "panel", build_victory_painting),
        ("rivendell_grand_chandelier", "grand-chandelier.glb", "item", build_grand_chandelier),
    ],
    "C2": [
        ("rivendell_blue_room_table", "blue-room-table.glb", "block", build_blue_room_table),
        ("rivendell_blue_room_chair", "blue-room-chair.glb", "block", build_blue_room_chair),
        ("rivendell_parchment_flatfile", "parchment-flatfile.glb", "block", build_parchment_flatfile),
        ("rivendell_deeds_map_table", "deeds-map-table.glb", "block", build_deeds_map_table),
        ("rivendell_green_highback_chair", "green-highback-chair.glb", "block", build_green_highback_chair),
    ],
    "C3": [
        ("rivendell_ranger_bed", "ranger-bed.glb", "block", build_ranger_bed),
        ("rivendell_ranger_foot_chest", "ranger-foot-chest.glb", "block", build_ranger_foot_chest),
    ],
}


def generate(out_dir: Path = OUT_DIR, batches: tuple[str, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = sorted(SPECS) if batches is None else list(batches)
    reports: list[dict] = []
    for batch in selected:
        for key, fname, shape, builder in SPECS[batch]:
            built = builder()
            path = out_dir / fname
            if isinstance(built, tuple):
                parts, extensions_used = built
                info = write_multi_glb(path, parts, key, GENERATOR, extensions_used=extensions_used)
            else:
                info = write_glb(path, built, key, GENERATOR, roughness=0.88)
            info["key"] = key
            info["file"] = fname
            info["shape"] = shape
            info["batch"] = batch
            reports.append(info)
    return reports


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    parser.add_argument("--batch", action="append", default=None)
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    for row in generate(args.out, batches):
        size = [round(b - a, 4) for a, b in zip(row["min"], row["max"], strict=True)]
        print(f"{row['key']} -> {row['file']} tris={row['triangles']} size={size}")


if __name__ == "__main__":
    main()
