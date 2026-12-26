from __future__ import annotations

import argparse
import json
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import (
    ROOT,
    WatertightMesh,
    model_stand_in_row,
    srgb_hex,
    write_glb,
)
from tools.house_lab.rivendell_residual_c import (
    _add_rod,
    write_multi_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "small_places_b3"
GENERATOR = "tools/house_lab/small_places_batch3.py"

OAK_DARK = srgb_hex("#4a3625")
OAK_MID = srgb_hex("#6e5137")
OAK_WARM = srgb_hex("#8d6945")
WOOD_GREY = srgb_hex("#6a6256")
WOOD_ROT = srgb_hex("#52473b")
STRAW_GOLD = srgb_hex("#c2a25c")
STRAW_OLD = srgb_hex("#9b844c")
BURLAP = srgb_hex("#b5a27c")
BURLAP_DARK = srgb_hex("#8f7d5b")
ROPE_TAN = srgb_hex("#b8a070")
IRON_DARK = srgb_hex("#32363c")
IRON_RUST = srgb_hex("#663d2d")
STEEL_WORN = srgb_hex("#777d84")
BRASS_FINE = srgb_hex("#d1a648")
BRASS_DARK = srgb_hex("#98732d")
FUR_BEAR = srgb_hex("#3f2c1f")
FUR_WOLF = srgb_hex("#6c6862")
FUR_DEER = srgb_hex("#9f764c")
FUR_FOX = srgb_hex("#9d4d2a")
LEATHER_DARK = srgb_hex("#4c3220")
LEATHER_TAN = srgb_hex("#8c623a")
STONE_DARK = srgb_hex("#555450")
STONE_MID = srgb_hex("#787670")
STONE_LIGHT = srgb_hex("#949188")
FLOUR_PALE = srgb_hex("#dcd6c8")
ASH_GREY = srgb_hex("#4c4a46")
IVY_DEEP = srgb_hex("#2a4d28")
IVY_MID = srgb_hex("#3e6b34")
MUD_DARK = srgb_hex("#4a2d22")
MUD_STAIN = srgb_hex("#5e2820")
RAG_DARK = srgb_hex("#3a3834")
RAG_FADED = srgb_hex("#63594f")
COBWEB = srgb_hex("#c8c6be")
WOOL_RED = srgb_hex("#803830")
WOOL_GREY = srgb_hex("#6c6960")
SKY_DIM = srgb_hex("#6f8588")
CLAY_MUG = srgb_hex("#9a6042")
LANTERN_GLOW = srgb_hex("#ffc25e")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 10) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _cyl_xz(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 1.04, col * 0.86)


def _add_chain(mesh: WatertightMesh, pts: list[tuple[float, float, float]], rad: float, col: np.ndarray) -> None:
    for p0, p1 in pairwise(pts):
        _add_rod(mesh, p0, p1, rad, col, 6)


def _add_leaf(mesh: WatertightMesh, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, col: np.ndarray) -> None:
    mesh.add_box(cx - rx, cy - ry, cz - rz, cx + rx, cy + ry, cz + rz, col, col * 1.06, col * 0.84)


def build_trapper_wall_furs() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.45, 1.48, -0.05, 1.45, 1.65, 0.08, OAK_DARK)
    for cx, w, y0, col, inner in (
        (-0.92, 0.36, 0.14, FUR_WOLF, FUR_WOLF * 1.12),
        (0.0, 0.48, 0.0, FUR_BEAR, FUR_BEAR * 1.16),
        (0.92, 0.34, 0.24, FUR_DEER, FUR_DEER * 1.10),
    ):
        mesh.add_box(cx - w, y0, 0.05, cx + w, 1.50, 0.16, col, col * 1.04, col * 0.86)
        mesh.add_box(cx - w * 0.56, y0 + 0.18, 0.14, cx + w * 0.56, 1.38, 0.22, inner)
        _add_rod(mesh, (cx, 1.56, 0.04), (cx, 1.57, 0.20), 0.025, OAK_MID, 6)
    return mesh


def build_trapper_wall_traps() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.15, 1.18, -0.05, 1.15, 1.35, 0.07, OAK_DARK)
    for idx, (cx, rad, y_low) in enumerate(((-0.70, 0.26, 0.18), (0.0, 0.34, -0.0239), (0.72, 0.24, 0.26))):
        _add_rod(mesh, (cx, 1.26, 0.04), (cx, 1.28, 0.20), 0.026, IRON_DARK, 6)
        _add_chain(mesh, [(cx, 1.25, 0.15), (cx + 0.01, 0.90, 0.16), (cx, y_low + rad * 1.75, 0.15)], 0.018, IRON_RUST if idx == 1 else IRON_DARK)
        jaw_y = y_low + rad * 0.95
        ring_pts = [(cx + rad * math.cos(math.tau * i / 10), jaw_y + rad * 0.85 * math.sin(math.tau * i / 10)) for i in range(10)]
        for p0, p1 in pairwise([*ring_pts, ring_pts[0]]):
            _add_rod(mesh, (p0[0], p0[1], 0.15), (p1[0], p1[1], 0.15), 0.028, IRON_DARK, 6)
        mesh.add_box(cx - rad * 0.36, jaw_y - 0.05, 0.10, cx + rad * 0.36, jaw_y + 0.05, 0.21, STEEL_WORN)
        mesh.add_box(cx - rad * 1.12, jaw_y - 0.04, 0.11, cx - rad * 0.72, jaw_y + 0.04, 0.20, IRON_RUST)
        mesh.add_box(cx + rad * 0.72, jaw_y - 0.04, 0.11, cx + rad * 1.12, jaw_y + 0.04, 0.20, IRON_RUST)
        _add_rod(mesh, (cx - rad * 0.8, jaw_y, 0.15), (cx + rad * 0.8, jaw_y, 0.15), 0.020, IRON_DARK, 6)
    return mesh


def build_trapper_square_window() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.58, 0.0, -0.06, 0.58, 0.12, 0.20, WOOD_ROT)
    mesh.add_box(-0.59, 0.93, -0.05, 0.59, 1.05, 0.18, WOOD_GREY)
    mesh.add_box(-0.56, 0.10, -0.04, -0.44, 0.95, 0.16, OAK_DARK)
    mesh.add_box(0.44, 0.10, -0.04, 0.56, 0.95, 0.16, OAK_DARK)
    mesh.add_box(-0.46, 0.08, 0.04, 0.46, 0.97, 0.10, SKY_DIM)
    mesh.add_box(-0.04, 0.06, 0.08, 0.04, 0.99, 0.15, WOOD_ROT)
    return mesh


def build_trapper_lock_door() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.62, 0.0, -0.12, 0.62, 2.35, 0.09, OAK_DARK)
    mesh.add_box(-0.52, 0.02, -0.04, -0.42, 2.28, 0.11, WOOD_GREY)
    mesh.add_box(0.42, 0.02, -0.04, 0.52, 2.28, 0.11, WOOD_GREY)
    mesh.add_box(-0.50, 2.18, -0.03, 0.50, 2.30, 0.13, WOOD_ROT)
    for i, x0 in enumerate((-0.38, -0.19, 0.0, 0.19)):
        skew = 0.03 * (i - 1.5)
        mesh.add_box(x0 + 0.01, 0.04 + abs(skew), 0.06, x0 + 0.18, 2.14 - abs(skew), 0.16, WOOD_ROT if i % 2 else OAK_MID)
    mesh.add_box(-0.46, 0.52, 0.14, 0.24, 0.60, 0.20, IRON_RUST)
    mesh.add_box(-0.46, 1.66, 0.14, 0.28, 1.74, 0.20, IRON_RUST)
    mesh.add_box(0.14, 0.94, 0.14, 0.40, 1.24, 0.23, BRASS_FINE, BRASS_FINE * 1.08, BRASS_DARK)
    mesh.add_box(0.20, 1.00, 0.21, 0.34, 1.18, 0.26, STEEL_WORN)
    mesh.add_box(0.25, 1.04, 0.24, 0.29, 1.14, 0.275, IRON_DARK)
    return mesh


def build_stash_fur_pile() -> WatertightMesh:
    mesh = WatertightMesh()
    pelt = [
        (-1.38, -1.04),
        (-0.42, -1.12),
        (0.58, -1.00),
        (1.42, -0.82),
        (1.24, 0.26),
        (1.36, 0.96),
        (0.28, 1.14),
        (-0.68, 1.04),
        (-1.44, 0.78),
        (-1.26, -0.20),
    ]
    mesh.add_prism(pelt, 0.0, 0.14, FUR_BEAR, FUR_BEAR * 1.12, FUR_BEAR * 0.85)
    mesh.add_box(-0.98, 0.11, -0.78, 0.78, 0.30, 0.68, FUR_DEER, FUR_DEER * 1.08, FUR_DEER * 0.86)
    mesh.add_box(-0.62, 0.27, -0.44, 0.48, 0.44, 0.42, FUR_FOX, FUR_FOX * 1.08, FUR_FOX * 0.86)
    _add_rod(mesh, (-0.82, 0.41, 0.62), (0.86, 0.42, 0.56), 0.16, FUR_DEER, 10)
    _add_rod(mesh, (-0.70, 0.43, -0.68), (0.58, 0.44, -0.62), 0.14, FUR_WOLF, 10)
    return mesh


def build_stash_floor_traps() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.05, 0.0, -0.85, 1.05, 0.08, 0.85, FUR_BEAR)
    mesh.add_box(-0.88, 0.06, -0.66, 0.18, 0.50, 0.56, OAK_DARK, OAK_MID, OAK_DARK * 0.85)
    mesh.add_box(-0.92, 0.48, -0.70, 0.22, 0.57, 0.60, OAK_MID)
    for cx, cz, y0, rad, col in (
        (-0.38, -0.06, 0.55, 0.28, IRON_DARK),
        (0.56, 0.16, 0.06, 0.26, IRON_RUST),
        (0.46, -0.44, 0.075, 0.22, STEEL_WORN),
    ):
        ring_pts = [(cx + rad * math.cos(math.tau * i / 10), cz + rad * 0.85 * math.sin(math.tau * i / 10)) for i in range(10)]
        for ri, (p0, p1) in enumerate(pairwise([*ring_pts, ring_pts[0]])):
            ry = y0 + 0.04 + (0.008 if ri % 2 else -0.008)
            _add_rod(mesh, (p0[0], ry, p0[1]), (p1[0], ry, p1[1]), 0.032, col, 6)
        mesh.add_box(cx - rad * 0.34, y0 - 0.015, cz - 0.07, cx + rad * 0.34, y0 + 0.095, cz + 0.07, STEEL_WORN)
        _add_rod(mesh, (cx, y0 + 0.04, cz), (cx + 0.34, y0 + 0.06, cz + 0.24), 0.020, IRON_DARK, 6)
    _add_rod(mesh, (-0.72, 0.58, 0.36), (0.04, 0.62, 0.34), 0.10, FUR_DEER, 8)
    return mesh


def build_mill_central_post() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.46, 0.46, 0.16, 0.46, OAK_DARK)
    _cyl_xz(mesh, 0.0, 0.0, 0.12, 4.15, 0.34, OAK_MID, 12)
    for hy in (0.55, 1.55, 2.55, 3.55):
        _cyl_xz(mesh, 0.0, 0.0, hy, hy + 0.09, 0.365, IRON_DARK, 12)
    mesh.add_box(-0.44, 3.96, -0.44, 0.44, 4.13, 0.44, OAK_DARK)
    return mesh


def build_mill_grain_sacks() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.15, 0.0, -0.52, 1.15, 0.09, 0.52, OAK_DARK)
    for cx, cz, rad, hgt, y0, col in (
        (-0.68, -0.06, 0.34, 0.86, 0.05, BURLAP),
        (-0.04, 0.02, 0.36, 1.00, 0.065, BURLAP_DARK),
        (0.66, -0.04, 0.33, 0.78, 0.08, BURLAP),
    ):
        _cyl_xz(mesh, cx, cz, y0, hgt, rad, col, 10)
        _cyl_xz(mesh, cx, cz, hgt - 0.16, hgt - 0.09, rad * 0.62, ROPE_TAN, 10)
        _cyl_xz(mesh, cx, cz, hgt - 0.10, hgt + 0.08, rad * 0.50, col * 1.04, 8)
    _add_rod(mesh, (-0.54, 0.82, 0.06), (0.34, 0.88, 0.04), 0.22, BURLAP_DARK, 8)
    return mesh


def build_mill_hook_lantern() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    body.add_box(-0.10, 0.38, -0.06, 0.10, 0.62, 0.04, IRON_DARK)
    _add_rod(body, (0.0, 0.52, 0.01), (0.0, 0.54, 0.24), 0.024, IRON_DARK, 6)
    _add_rod(body, (0.0, 0.54, 0.22), (0.0, 0.42, 0.22), 0.020, IRON_DARK, 6)
    _cyl_xz(body, 0.0, 0.22, 0.35, 0.44, 0.12, BRASS_DARK, 8)
    _cyl_xz(body, 0.0, 0.22, 0.0, 0.08, 0.11, BRASS_DARK, 8)
    for angle in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
        px, pz = 0.095 * math.cos(angle), 0.22 + 0.095 * math.sin(angle)
        _add_rod(body, (px, 0.06, pz), (px, 0.37, pz), 0.016, IRON_DARK, 6)

    glow = WatertightMesh()
    _cyl_xz(glow, 0.0, 0.22, 0.07, 0.36, 0.078, LANTERN_GLOW, 8)

    body_mat = {"name": "sp3_mill_lantern_body", "pbrMetallicRoughness": {"metallicFactor": 0.45, "roughnessFactor": 0.55}}
    glow_mat = {
        "name": "sp3_mill_lantern_glow",
        "emissiveFactor": [1.0, 0.72, 0.28],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.28},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.0}},
    }
    return [(body, body_mat), (glow, glow_mat)], ["KHR_materials_emissive_strength"]


def build_mill_upper_post_stones() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-2.35, 0.0, -1.05, 2.35, 0.04, 1.05, FLOUR_PALE, FLOUR_PALE, STONE_LIGHT)
    _cyl_xz(mesh, 0.0, 0.0, 0.02, 4.15, 0.32, OAK_MID, 12)
    for hy in (0.85, 2.35, 3.60):
        _cyl_xz(mesh, 0.0, 0.0, hy, hy + 0.09, 0.35, IRON_DARK, 12)
    mesh.add_box(-0.62, 3.92, -0.62, 0.62, 4.13, 0.62, OAK_DARK)
    mesh.add_box(-1.68, 0.90, -0.18, 1.68, 1.16, 0.18, OAK_WARM)
    for sx in (-1.42, 1.42):
        _cyl_xz(mesh, sx, 0.0, 0.02, 0.46, 0.88, STONE_MID, 16)
        _cyl_xz(mesh, sx, 0.0, 0.44, 0.86, 0.84, STONE_LIGHT, 16)
        _cyl_xz(mesh, sx, 0.0, 0.84, 0.94, 0.24, OAK_DARK, 10)
        mesh.add_box(sx - 0.16, 0.88, -0.14, sx + 0.16, 1.24, 0.14, IRON_DARK)
    return mesh


def build_mill_ivy_window() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.88, 0.0, -0.06, 0.88, 0.12, 0.22, STONE_LIGHT)
    mesh.add_box(-0.90, 1.43, -0.05, 0.90, 1.55, 0.20, STONE_MID)
    mesh.add_box(-0.86, 0.08, -0.04, -0.72, 1.47, 0.18, STONE_DARK)
    mesh.add_box(0.72, 0.08, -0.04, 0.86, 1.47, 0.18, STONE_DARK)
    mesh.add_box(-0.74, 0.06, 0.03, 0.74, 1.49, 0.09, SKY_DIM)
    mesh.add_box(-0.04, 0.04, 0.07, 0.04, 1.51, 0.13, OAK_DARK)
    for li, (vx, vy, rx, ry, col) in enumerate((
        (-0.54, 1.24, 0.26, 0.22, IVY_DEEP),
        (-0.20, 1.32, 0.28, 0.18, IVY_MID),
        (0.28, 1.22, 0.30, 0.24, IVY_DEEP),
        (0.60, 0.94, 0.22, 0.32, IVY_MID),
        (-0.58, 0.74, 0.24, 0.30, IVY_MID),
        (-0.24, 0.42, 0.26, 0.22, IVY_DEEP),
        (0.32, 0.36, 0.28, 0.26, IVY_MID),
    )):
        _add_leaf(mesh, vx, vy, 0.166 + li * 0.010, rx, ry, 0.06, col)
    return mesh


def build_cellar_junk_heap() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.10, 0.0, -0.85, 1.10, 0.12, 0.85, MUD_DARK, MUD_STAIN, MUD_DARK * 0.85)
    mesh.add_box(-0.82, 0.08, -0.58, 0.12, 0.68, 0.42, WOOD_ROT, WOOD_GREY, OAK_DARK)
    mesh.add_box(0.0, 0.095, -0.46, 0.84, 0.50, 0.54, MUD_STAIN, MUD_DARK, MUD_DARK * 0.85)
    _add_rod(mesh, (-0.54, 0.54, 0.26), (0.64, 0.92, -0.22), 0.08, OAK_MID, 6)
    _add_rod(mesh, (-0.18, 0.52, -0.34), (0.72, 0.86, 0.36), 0.07, WOOD_GREY, 6)
    mesh.add_box(-0.66, 0.64, -0.34, 0.06, 0.78, 0.26, RAG_DARK)
    mesh.add_box(0.08, 0.46, -0.22, 0.64, 0.60, 0.34, RAG_FADED)
    _add_rod(mesh, (-0.54, 0.76, 0.12), (0.52, 0.84, -0.14), 0.015, COBWEB, 6)
    return mesh


def build_cellar_stained_debris() -> WatertightMesh:
    mesh = WatertightMesh()
    blob = [
        (-1.22, -0.68),
        (-0.34, -0.94),
        (0.76, -0.82),
        (1.24, -0.12),
        (0.96, 0.84),
        (-0.22, 0.94),
        (-1.14, 0.52),
    ]
    mesh.add_prism(blob, 0.0, 0.055, MUD_DARK, MUD_STAIN, MUD_DARK * 0.85)
    mesh.add_box(-0.68, 0.04, -0.34, 0.26, 0.11, 0.32, RAG_DARK)
    mesh.add_box(0.18, 0.025, -0.16, 0.82, 0.125, 0.40, RAG_FADED)
    _add_rod(mesh, (-0.52, 0.10, -0.06), (0.44, 0.12, 0.22), 0.042, WOOD_ROT, 6)
    return mesh


def build_hut_broken_door() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.62, 0.0, -0.14, 0.62, 2.05, -0.02, WOOD_ROT)
    mesh.add_box(-0.54, 0.02, -0.04, -0.44, 1.98, 0.10, WOOD_GREY)
    mesh.add_box(0.44, 0.02, -0.04, 0.54, 1.98, 0.10, WOOD_GREY)
    mesh.add_box(-0.48, 0.04, 0.06, -0.04, 1.88, 0.16, OAK_DARK)
    mesh.add_box(-0.02, 0.06, 0.08, 0.24, 1.62, 0.18, WOOD_ROT)
    mesh.add_box(0.22, 0.10, 0.05, 0.46, 1.32, 0.15, WOOD_GREY)
    _add_rod(mesh, (-0.50, 1.54, 0.16), (0.28, 1.18, 0.18), 0.036, IRON_RUST, 6)
    mesh.add_box(-0.50, 0.46, 0.14, 0.12, 0.54, 0.21, IRON_RUST)
    return mesh


def build_hut_mountaineer_shelter() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.15, 0.0, -0.68, 1.15, 0.06, 0.68, WOOD_ROT)
    for sx in (-0.98, 0.26):
        _cyl_xz(mesh, sx, -0.44, 0.04, 0.40, 0.08, OAK_DARK, 8)
        _cyl_xz(mesh, sx, 0.18, 0.04, 0.40, 0.08, OAK_DARK, 8)
    mesh.add_box(-1.04, 0.34, -0.52, 0.34, 0.46, 0.26, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-0.98, 0.44, -0.46, 0.24, 0.54, 0.20, WOOL_GREY)
    for ax, az in ((0.64, -0.26), (0.90, -0.18), (0.86, 0.18), (0.58, 0.26)):
        _cyl_xz(mesh, ax, az, 0.02, 0.20, 0.14, STONE_DARK, 7)
    _cyl_xz(mesh, 0.74, 0.0, 0.035, 0.11, 0.24, ASH_GREY, 8)
    _cyl_xz(mesh, -0.42, 0.46, 0.05, 0.22, 0.14, LEATHER_TAN, 8)
    _add_rod(mesh, (0.34, 0.04, -0.44), (0.08, 0.92, -0.34), 0.036, OAK_WARM, 6)
    return mesh


def build_stable_hitching_post() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.65, 0.0, -0.36, 1.65, 0.08, 0.36, MUD_DARK)
    for sx in (-1.28, 1.28):
        _cyl_xz(mesh, sx, 0.0, 0.04, 1.24, 0.15, OAK_DARK, 10)
        _cyl_xz(mesh, sx, 0.0, 0.90, 1.02, 0.175, ROPE_TAN, 10)
    mesh.add_box(-1.58, 0.92, -0.09, 1.58, 1.08, 0.09, OAK_MID, OAK_WARM, OAK_DARK)
    _add_chain(mesh, [(-0.42, 0.96, 0.10), (-0.36, 0.62, 0.16), (-0.18, 0.56, 0.18), (0.0, 0.96, 0.10)], 0.028, ROPE_TAN)
    return mesh


def build_barn_chained_gate() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.18, 0.0, -0.26, 1.18, 0.10, 0.34, WOOD_ROT)
    mesh.add_box(-1.12, 0.06, -0.18, -0.94, 2.35, 0.14, OAK_DARK)
    mesh.add_box(0.94, 0.06, -0.18, 1.12, 2.35, 0.14, OAK_DARK)
    mesh.add_box(-1.10, 2.18, -0.20, 1.10, 2.34, 0.16, OAK_DARK)
    mesh.add_box(-0.96, 0.16, -0.06, 0.96, 0.34, 0.08, WOOD_GREY)
    mesh.add_box(-0.96, 1.68, -0.06, 0.96, 1.86, 0.08, WOOD_GREY)
    for px in (-0.82, -0.44, -0.06, 0.32, 0.70):
        mesh.add_box(px, 0.12, 0.05, px + 0.24, 2.02, 0.14, WOOD_ROT if px < 0 else OAK_MID)
    _add_rod(mesh, (-0.84, 0.24, 0.12), (0.86, 1.82, 0.12), 0.048, OAK_DARK, 6)
    _add_chain(mesh, [(-1.02, 1.18, 0.12), (-0.42, 1.06, 0.16), (0.42, 1.12, 0.16), (1.02, 1.22, 0.12)], 0.040, IRON_RUST)
    mesh.add_box(-0.14, 0.86, 0.11, 0.14, 1.16, 0.30, IRON_DARK)
    mesh.add_box(-0.08, 1.12, 0.13, 0.08, 1.26, 0.27, STEEL_WORN)
    return mesh


def build_barn_decayed_stall() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.45, 0.0, -0.75, 1.45, 0.08, 0.75, STRAW_OLD)
    for sx in (-1.22, 0.0, 1.22):
        _cyl_xz(mesh, sx, -0.42, 0.04, 1.42 if sx != 0.0 else 1.28, 0.11, OAK_DARK, 8)
    for ry in (0.42, 0.86, 1.20):
        mesh.add_box(-1.26, ry, -0.48, 1.26, ry + 0.11, -0.34, WOOD_ROT if ry == 0.86 else OAK_MID)
    _add_rod(mesh, (-1.18, 0.12, 0.34), (0.84, 0.62, -0.36), 0.065, WOOD_GREY, 6)
    mesh.add_box(-0.96, 0.06, -0.10, -0.14, 0.28, 0.56, STRAW_GOLD)
    mesh.add_box(0.24, 0.06, 0.04, 1.16, 0.24, 0.58, STRAW_OLD)
    return mesh


def build_ruined_oak_table() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.88, 0.0, -0.62, 0.88, 0.035, 0.62, WOOD_ROT)
    for sx in (-0.64, 0.64):
        for sz in (-0.42, 0.42):
            mesh.add_box(sx - 0.05, 0.02, sz - 0.05, sx + 0.05, 0.72, sz + 0.05, OAK_DARK)
    mesh.add_box(-0.78, 0.70, -0.52, 0.78, 0.78, 0.52, OAK_MID, OAK_WARM, OAK_DARK)
    _cyl_xz(mesh, -0.32, -0.12, 0.76, 0.86, 0.10, CLAY_MUG, 10)
    _cyl_xz(mesh, 0.24, 0.08, 0.76, 0.88, 0.07, OAK_WARM, 10)
    mesh.add_box(-0.08, 0.77, 0.14, 0.14, 0.81, 0.30, STEEL_WORN)
    return mesh


def build_ruined_straw_pallets() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.35, 0.0, -1.05, 1.35, 0.05, 1.05, STRAW_OLD)
    for cx, col in ((-0.66, WOOL_RED), (0.66, WOOL_GREY)):
        mesh.add_box(cx - 0.54, 0.03, -0.94, cx + 0.54, 0.20, 0.94, STRAW_GOLD, STRAW_GOLD * 1.06, STRAW_OLD)
        mesh.add_box(cx - 0.50, 0.17, -0.84, cx + 0.50, 0.28, 0.42, col)
        mesh.add_box(cx - 0.42, 0.17, 0.44, cx + 0.42, 0.34, 0.86, BURLAP)
    return mesh


def build_ruined_roof_collapse() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.35, 0.0, -1.15, 1.35, 0.18, 1.15, STONE_DARK, STONE_MID, STONE_DARK * 0.85)
    mesh.add_box(-1.02, 0.14, -0.86, 0.54, 0.66, 0.56, STRAW_OLD, STRAW_GOLD, STRAW_OLD * 0.85)
    mesh.add_box(-0.56, 0.125, -0.52, 1.08, 0.52, 0.86, STONE_MID, STONE_LIGHT, STONE_DARK)
    _add_rod(mesh, (-1.18, 0.16, 0.72), (0.66, 1.50, -0.82), 0.10, OAK_DARK, 6)
    _add_rod(mesh, (-0.34, 0.16, 0.88), (0.98, 1.36, -0.44), 0.09, WOOD_ROT, 6)
    _add_rod(mesh, (-0.98, 0.18, -0.68), (0.28, 1.18, 0.24), 0.085, OAK_MID, 6)
    for lx, ly, lz, col in (
        (-0.82, 0.72, 0.32, IVY_DEEP),
        (0.46, 0.56, 0.64, IVY_MID),
        (0.18, 0.72, -0.34, IVY_DEEP),
    ):
        _add_leaf(mesh, lx, ly, lz, 0.24, 0.16, 0.20, col)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "single", builder, what, item_no)


def _spec_multi(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "multi", builder, what, item_no)


SPECS = (
    _spec_single("sp3_trapper_wall_furs", "trapper-wall-furs.glb", "panel", build_trapper_wall_furs, "layered wolf, bear and deer furs hanging from pegs for Trapper's Lodge (9577) and Stash (9579)", 1),
    _spec_single("sp3_trapper_wall_traps", "trapper-wall-traps.glb", "panel", build_trapper_wall_traps, "uncleaned iron wolf and bear traps hanging from wall hooks for Trapper's Lodge (9577) and Stash (9579)", 2),
    _spec_single("sp3_trapper_square_window", "trapper-square-window.glb", "panel", build_trapper_square_window, "rough-sawn squarish wall hole window for Trapper's Lodge (9577)", 3),
    _spec_single("sp3_trapper_lock_door", "trapper-lock-door.glb", "panel", build_trapper_lock_door, "haphazardly hung plank door with finely wrought brass lockbox for Trapper's Lodge (9577)", 4),
    _spec_single("sp3_stash_fur_pile", "stash-fur-pile.glb", "block", build_stash_fur_pile, "stashed bear furs and rolled tanned deer skins on the floor for Trapper's Stash (9579)", 5),
    _spec_single("sp3_stash_floor_traps", "stash-floor-traps.glb", "block", build_stash_floor_traps, "low stash crate stacked with used animal traps and chains for Trapper's Stash (9579)", 6),
    _spec_single("sp3_mill_central_post", "mill-central-post.glb", "post", build_mill_central_post, "thick iron-banded oak vertical drive post extending to ceiling for Inside a Run-down Mill (117345)", 7),
    _spec_single("sp3_mill_grain_sacks", "mill-grain-sacks.glb", "block", build_mill_grain_sacks, "heaped rope-tied burlap grain sacks on a slat pallet for Inside a Run-down Mill (117345)", 8),
    _spec_multi("sp3_mill_hook_lantern", "mill-hook-lantern.glb", "panel", build_mill_hook_lantern, "hooded brass lantern hanging from an iron hook in stone for Inside a Run-down Mill (117345)", 9),
    _spec_single("sp3_mill_upper_post_stones", "mill-upper-post-stones.glb", "block", build_mill_upper_post_stones, "central mill shaft entering ceiling hole straddled by two giant millstones and flour dust for Upper Level of a Mill (117346)", 10),
    _spec_single("sp3_mill_ivy_window", "mill-ivy-window.glb", "panel", build_mill_ivy_window, "stone tower window draped in thick ivy vines for Upper Level of a Mill (117346)", 11),
    _spec_single("sp3_cellar_junk_heap", "cellar-junk-heap.glb", "block", build_cellar_junk_heap, "stained cellar junk mound with broken wood, ratty rags and cobwebs for Moist Cellar (117347)", 12),
    _spec_single("sp3_cellar_stained_debris", "cellar-stained-debris.glb", "block", build_cellar_stained_debris, "low slick red-brown caked muck patch with ratty rags for Moist Cellar (117347)", 13),
    _spec_single("sp3_hut_broken_door", "hut-broken-door.glb", "panel", build_hut_broken_door, "splintered weathered plank door skewed off rusted hinge for An Old Mountain Hut (8558)", 14),
    _spec_single("sp3_hut_mountaineer_shelter", "hut-mountaineer-shelter.glb", "block", build_hut_mountaineer_shelter, "primitive rough-log bunk, cold ash ring, waterskin and staff for An Old Mountain Hut (8558)", 15),
    _spec_single("sp3_stable_hitching_post", "stable-hitching-post.glb", "block", build_stable_hitching_post, "spartan weathered timber hitching rail with looped tether rope for Stables (119166)", 16),
    _spec_single("sp3_barn_chained_gate", "barn-chained-gate.glb", "panel", build_barn_chained_gate, "weathered barn gate bound with heavy rusted iron chain and padlock for Ruined Barn (119167)", 17),
    _spec_single("sp3_barn_decayed_stall", "barn-decayed-stall.glb", "block", build_barn_decayed_stall, "sagging decayed medium-timber barn partition and chaff for Ruined Barn (119167)", 18),
    _spec_single("sp3_ruined_oak_table", "ruined-oak-table.glb", "block", build_ruined_oak_table, "small oaken table with recently used mug, bowl and knife for Ruined Farmhouse (119168)", 19),
    _spec_single("sp3_ruined_straw_pallets", "ruined-straw-pallets.glb", "block", build_ruined_straw_pallets, "two straw sleeping pallets with wool blankets for Ruined Farmhouse (119168)", 20),
    _spec_single("sp3_ruined_roof_collapse", "ruined-roof-collapse.glb", "block", build_ruined_roof_collapse, "collapsed corner heap of broken rafters, fallen straw thatch, rubble and ivy for Ruined Farm (119165, 119168)", 21),
)


def _emit_row(out_dir: Path, spec: tuple) -> dict:
    piece_id, filename, shape, kind, builder, what, item_no = spec
    path = out_dir / filename
    if kind == "single":
        info = write_glb(path, builder(), piece_id, GENERATOR)
    else:
        parts, exts = builder()
        info = write_multi_glb(path, parts, piece_id, GENERATOR, extensions_used=exts)
    row = model_stand_in_row(path, shape)
    return {
        "piece_id": piece_id,
        "filename": filename,
        "shape": shape,
        "stand_in_row": row,
        "triangles": info["triangles"],
        "min": info["min"],
        "max": info["max"],
        "what": what,
        "item": item_no,
        "sha256_16": row[3],
    }


def generate(out_dir: Path = OUT_DIR) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    return [_emit_row(out_dir, spec) for spec in SPECS]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    parser.parse_args()
    rows = generate()
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
