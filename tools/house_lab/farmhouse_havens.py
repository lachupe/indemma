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
    srgb_hex,
    write_glb,
)
from tools.house_lab.rivendell_residual_c import (
    _add_rod,
    model_stand_in_row,
    write_multi_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "farmhouse_havens"
GENERATOR = "tools/house_lab/farmhouse_havens.py"

IRON_BLACK = srgb_hex("#2a2c30")
IRON_DARK = srgb_hex("#3a3d42")
IRON_RIVET = srgb_hex("#4b4f56")
BRASS_OLD = srgb_hex("#b89242")
SLATE_HEARTH = srgb_hex("#4a4e54")
ROCK_MID = srgb_hex("#76726b")
ROCK_DARK = srgb_hex("#57544f")
ROCK_LIGHT = srgb_hex("#918c83")
OAK_DARK = srgb_hex("#543a24")
OAK_MID = srgb_hex("#7b5839")
OAK_WARM = srgb_hex("#966e46")
PINE_LIGHT = srgb_hex("#b89464")
BIRCH_SPLIT = srgb_hex("#d1b98e")
BARK_BROWN = srgb_hex("#4c3726")
CLAY_RED = srgb_hex("#9c5238")
CLAY_OCHRE = srgb_hex("#b5864c")
CLAY_GLAZE = srgb_hex("#4f6f78")
CLAY_CREAM = srgb_hex("#d8ccb4")
WOOL_RED = srgb_hex("#8d3b32")
WOOL_BLUE = srgb_hex("#3b5570")
WOOL_CREAM = srgb_hex("#ddd4be")
WOOL_GREEN = srgb_hex("#4b6440")
WOOL_GREY = srgb_hex("#7a766e")
WOOL_BROWN = srgb_hex("#6d5239")
WOOL_PATCH = srgb_hex("#947654")
STRAW_GOLD = srgb_hex("#c9a85c")
STRAW_DARK = srgb_hex("#a8863f")
LEATHER_DARK = srgb_hex("#3e2a1e")
LEATHER_MUD = srgb_hex("#5c4430")
FUR_BROWN = srgb_hex("#624228")
FUR_LIGHT = srgb_hex("#85603e")
CANDLE_RED = srgb_hex("#a82c26")
FLAME_GOLD = srgb_hex("#ffbe4f")
HORN_PALE = srgb_hex("#dfd2b6")
HORN_TIP = srgb_hex("#3f352b")
FLOWER_GOLD = srgb_hex("#d8b048")
FLOWER_PURPLE = srgb_hex("#8c5e96")
FLOWER_RUST = srgb_hex("#b85838")
STEM_DRY = srgb_hex("#6d6242")
ROOT_CARROT = srgb_hex("#b86430")
ROOT_TURNIP = srgb_hex("#cfc2a8")
CANVAS_COAT = srgb_hex("#6a6452")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 10) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _cyl_xz(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 1.04, col * 0.86)


def _add_chair_at(mesh: WatertightMesh, cx: float, cz: float, yaw_deg: float, scale: float = 1.0) -> None:
    rad = math.radians(yaw_deg)
    ca, sa = math.cos(rad), math.sin(rad)

    def pt(lx: float, ly: float, lz: float) -> tuple[float, float, float]:
        x = lx * scale
        z = lz * scale
        return (cx + ca * x + sa * z, ly * scale, cz - sa * x + ca * z)

    def box_local(lx0: float, ly0: float, lz0: float, lx1: float, ly1: float, lz1: float, col: np.ndarray) -> None:
        corners = [pt(lx0, 0.0, lz0), pt(lx1, 0.0, lz0), pt(lx1, 0.0, lz1), pt(lx0, 0.0, lz1)]
        mesh.add_prism([(p[0], p[2]) for p in corners], ly0 * scale, ly1 * scale, col, col * 1.04, col * 0.86)

    for sx in (-0.19, 0.19):
        for sz in (-0.19, 0.19):
            box_local(sx - 0.024, 0.014, sz - 0.024, sx + 0.024, 0.45, sz + 0.024, OAK_DARK)
    box_local(-0.23, 0.43, -0.23, 0.23, 0.49, 0.23, OAK_MID)
    for sx in (-0.19, 0.19):
        box_local(sx - 0.024, 0.47, -0.22, sx + 0.024, 0.94, -0.17, OAK_DARK)
    box_local(-0.23, 0.88, -0.235, 0.23, 0.93, -0.155, OAK_MID)
    box_local(-0.22, 0.65, -0.232, 0.22, 0.70, -0.158, OAK_WARM)
    for sx in (-0.09, 0.0, 0.09):
        box_local(sx - 0.015, 0.47, -0.205, sx + 0.015, 0.90, -0.175, OAK_WARM)


def build_stove_hull() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.76, 0.0, -0.34, 0.76, 0.08, 0.56, SLATE_HEARTH, SLATE_HEARTH * 1.05, SLATE_HEARTH * 0.85)
    mesh.add_box(-0.62, 0.05, -0.29, 0.62, 1.38, 0.34, IRON_BLACK, IRON_DARK, IRON_BLACK * 0.85)
    _cyl_xz(mesh, 0.0, 0.24, 0.04, 1.34, 0.48, IRON_DARK, 12)
    mesh.add_box(-0.66, 1.34, -0.31, 0.66, 1.44, 0.40, IRON_RIVET, IRON_RIVET * 1.08, IRON_BLACK)
    for rx in (-0.54, -0.28, 0.0, 0.28, 0.54):
        mesh.add_box(rx - 0.025, 0.20, 0.32, rx + 0.025, 1.24, 0.39, IRON_RIVET)
    for ry in (0.34, 0.74, 1.12):
        mesh.add_box(-0.64, ry - 0.025, 0.29, 0.64, ry + 0.025, 0.41, IRON_BLACK)
    for px in (-0.56, 0.56):
        mesh.add_box(px - 0.032, 1.41, 0.19, px + 0.032, 1.85, 0.25, OAK_DARK)
    mesh.add_box(-0.64, 1.75, 0.20, 0.64, 1.81, 0.24, OAK_MID)
    mesh.add_box(-0.44, 1.47, 0.15, -0.08, 1.79, 0.29, WOOL_CREAM)
    mesh.add_box(0.06, 1.51, 0.14, 0.42, 1.79, 0.30, WOOL_BLUE)
    mesh.add_box(-0.20, 1.43, 0.32, 0.20, 1.57, 0.45, WOOL_RED)
    mesh.add_box(-0.18, 1.55, 0.21, -0.10, 1.77, 0.35, WOOL_RED)
    mesh.add_box(0.10, 1.55, 0.21, 0.18, 1.77, 0.35, WOOL_RED)
    return mesh


def build_rocking_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-0.31, 0.31):
        mesh.add_box(sx - 0.036, 0.0, -0.42, sx + 0.036, 0.07, 0.44, OAK_DARK)
        mesh.add_box(sx - 0.026, 0.05, -0.25, sx + 0.026, 0.475, -0.19, OAK_MID)
        mesh.add_box(sx - 0.026, 0.05, 0.20, sx + 0.026, 0.475, 0.26, OAK_MID)
        mesh.add_box(sx - 0.022, 0.50, -0.265, sx + 0.022, 0.71, -0.21, OAK_MID)
        mesh.add_box(sx - 0.022, 0.50, 0.19, sx + 0.022, 0.71, 0.245, OAK_MID)
        mesh.add_box(sx - 0.044, 0.69, -0.28, sx + 0.044, 0.75, 0.32, OAK_WARM)
        mesh.add_box(sx - 0.032, 0.49, -0.32, sx + 0.032, 1.12, -0.255, OAK_DARK)
    mesh.add_box(-0.36, 0.45, -0.28, 0.36, 0.52, 0.28, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-0.26, 0.50, -0.21, 0.26, 0.59, 0.23, WOOL_RED)
    mesh.add_box(-0.37, 1.04, -0.335, 0.37, 1.15, -0.23, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-0.325, 0.73, -0.33, 0.325, 0.79, -0.24, OAK_MID)
    for sp in (-0.21, -0.10, 0.0, 0.10, 0.21):
        mesh.add_box(sp - 0.016, 0.50, -0.305, sp + 0.016, 1.06, -0.265, OAK_WARM)
    mesh.add_box(-0.30, 0.16, 0.19, 0.30, 0.20, 0.25, OAK_DARK)
    mesh.add_box(-0.30, 0.16, -0.24, 0.30, 0.20, -0.18, OAK_DARK)
    return mesh


def build_dining_set() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.46, 0.0, -1.16, 1.46, 0.032, 1.16, WOOL_BROWN, WOOL_BROWN * 1.06, WOOL_BROWN * 0.85)
    mesh.add_box(-0.92, 0.70, -0.52, 0.92, 0.78, 0.52, OAK_MID, OAK_WARM, OAK_DARK)
    for sx in (-0.78, 0.78):
        for sz in (-0.38, 0.38):
            mesh.add_box(sx - 0.05, 0.02, sz - 0.05, sx + 0.05, 0.72, sz + 0.05, OAK_DARK)
    mesh.add_box(-0.76, 0.20, -0.40, 0.76, 0.25, -0.36, OAK_DARK)
    mesh.add_box(-0.76, 0.20, 0.36, 0.76, 0.25, 0.40, OAK_DARK)
    mesh.add_box(-0.80, 0.21, -0.36, -0.76, 0.26, 0.36, OAK_DARK)
    mesh.add_box(0.76, 0.21, -0.36, 0.80, 0.26, 0.36, OAK_DARK)
    mesh.add_box(-0.22, 0.76, -0.18, 0.22, 0.80, 0.18, WOOL_CREAM)
    _cyl_xz(mesh, 0.0, 0.0, 0.79, 0.98, 0.08, CLAY_RED, 10)
    _cyl_xz(mesh, 0.0, 0.0, 0.95, 1.00, 0.05, CLAY_CREAM, 10)
    _cyl_xz(mesh, -0.44, 0.14, 0.77, 0.82, 0.11, CLAY_CREAM, 10)
    _cyl_xz(mesh, 0.44, -0.10, 0.77, 0.82, 0.11, CLAY_CREAM, 10)
    _add_chair_at(mesh, 0.0, -0.82, 0.0, 1.0)
    _add_chair_at(mesh, -1.16, 0.04, 90.0, 1.0)
    _add_chair_at(mesh, 1.16, 0.04, 270.0, 1.0)
    return mesh


def build_keepsake_shelves() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.35, 0.0, -0.28, 1.35, 2.14, -0.20, OAK_DARK)
    for sx in (-1.28, -0.44, 0.44, 1.28):
        mesh.add_box(sx - 0.045, 0.012, -0.22, sx + 0.045, 2.13, 0.26, OAK_MID)
    for sy in (0.14, 0.62, 1.10, 1.58, 2.06):
        mesh.add_box(-1.315, sy, -0.21, 1.315, sy + 0.06, 0.28, OAK_WARM, PINE_LIGHT, OAK_DARK)
    mesh.add_box(-1.37, 2.10, -0.24, 1.37, 2.20, 0.32, OAK_DARK)
    _cyl_xz(mesh, -0.88, 0.04, 0.18, 0.56, 0.14, CLAY_RED, 10)
    _cyl_xz(mesh, -0.16, 0.06, 0.18, 0.48, 0.12, CLAY_GLAZE, 10)
    _cyl_xz(mesh, 0.16, 0.04, 0.18, 0.52, 0.11, CLAY_OCHRE, 10)
    _cyl_xz(mesh, 0.88, 0.05, 0.18, 0.58, 0.15, CLAY_CREAM, 10)
    _cyl_xz(mesh, -0.96, 0.06, 0.66, 0.96, 0.11, CLAY_GLAZE, 10)
    _cyl_xz(mesh, -0.68, 0.06, 0.66, 0.86, 0.10, CLAY_CREAM, 10)
    mesh.add_box(-0.22, 0.66, -0.06, 0.22, 0.94, 0.18, OAK_DARK)
    _cyl_xz(mesh, 0.72, 0.06, 0.66, 1.00, 0.10, CLAY_RED, 10)
    _cyl_xz(mesh, 1.04, 0.04, 0.66, 0.84, 0.12, CLAY_OCHRE, 10)
    _cyl_xz(mesh, -0.86, 0.05, 1.14, 1.48, 0.13, CLAY_CREAM, 10)
    _cyl_xz(mesh, -0.10, 0.06, 1.14, 1.40, 0.12, CLAY_RED, 10)
    _cyl_xz(mesh, 0.18, 0.06, 1.14, 1.32, 0.09, CLAY_GLAZE, 10)
    mesh.add_box(0.66, 1.14, -0.04, 1.08, 1.42, 0.16, PINE_LIGHT)
    _cyl_xz(mesh, -0.94, 0.05, 1.62, 1.92, 0.10, CLAY_OCHRE, 10)
    _cyl_xz(mesh, -0.64, 0.05, 1.62, 1.84, 0.11, CLAY_CREAM, 10)
    _cyl_xz(mesh, 0.0, 0.06, 1.62, 1.96, 0.13, CLAY_GLAZE, 10)
    _cyl_xz(mesh, 0.86, 0.05, 1.62, 1.88, 0.12, CLAY_RED, 10)
    return mesh


def build_kitchen_stove() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.78, 0.0, -0.34, 0.78, 0.08, 0.64, SLATE_HEARTH, SLATE_HEARTH * 1.06, SLATE_HEARTH * 0.84)
    for sx in (-0.60, 0.60):
        for sz in (-0.18, 0.34):
            mesh.add_box(sx - 0.08, 0.06, sz - 0.08, sx + 0.08, 0.24, sz + 0.08, IRON_BLACK)
    mesh.add_box(-0.66, 0.20, -0.30, 0.66, 0.96, 0.44, IRON_BLACK, IRON_DARK, IRON_BLACK * 0.85)
    mesh.add_box(-0.72, 0.94, -0.31, 0.72, 1.04, 0.50, IRON_RIVET, IRON_RIVET * 1.06, IRON_BLACK)
    mesh.add_box(-0.56, 0.32, 0.42, -0.04, 0.82, 0.49, IRON_DARK)
    mesh.add_box(0.06, 0.32, 0.42, 0.56, 0.82, 0.49, IRON_DARK)
    mesh.add_box(-0.14, 0.50, 0.47, -0.08, 0.62, 0.53, BRASS_OLD)
    mesh.add_box(0.08, 0.50, 0.47, 0.14, 0.62, 0.53, BRASS_OLD)
    _cyl_xz(mesh, -0.30, 0.10, 1.02, 1.07, 0.20, IRON_BLACK, 12)
    _cyl_xz(mesh, 0.30, 0.10, 1.02, 1.24, 0.18, IRON_DARK, 12)
    _cyl_xz(mesh, 0.30, 0.10, 1.22, 1.28, 0.06, BRASS_OLD, 8)
    _cyl_xz(mesh, -0.30, 0.10, 1.05, 1.26, 0.14, IRON_DARK, 12)
    mesh.add_box(-0.32, 1.24, 0.08, -0.28, 1.38, 0.12, BRASS_OLD)
    mesh.add_box(-0.20, 1.13, 0.08, -0.04, 1.19, 0.12, IRON_DARK)
    _cyl_xz(mesh, 0.0, -0.14, 1.02, 2.08, 0.13, IRON_DARK, 10)
    mesh.add_box(-0.20, 1.66, -0.32, 0.20, 1.94, -0.08, IRON_BLACK)
    return mesh


def build_firewood_pile() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.77, 0.0, -0.36, 0.77, 0.08, 0.36, OAK_DARK)
    for sx in (-0.70, 0.70):
        mesh.add_box(sx - 0.045, 0.06, -0.30, sx + 0.045, 0.86, 0.30, OAK_DARK)
    mesh.add_box(-0.72, 0.24, -0.33, 0.72, 0.32, -0.24, OAK_DARK)
    rows = [
        (0.15, [-0.52, -0.30, -0.08, 0.14, 0.36, 0.54]),
        (0.30, [-0.44, -0.22, 0.0, 0.22, 0.44]),
        (0.44, [-0.48, -0.26, -0.04, 0.18, 0.40]),
        (0.58, [-0.36, -0.12, 0.12, 0.34]),
        (0.71, [-0.20, 0.04, 0.26]),
    ]
    for ri, (ry, xs) in enumerate(rows):
        for xi, lx in enumerate(xs):
            col = BIRCH_SPLIT if (ri + xi) % 2 == 0 else BARK_BROWN
            depth = 0.24 + ((ri * 3 + xi) % 4) * 0.015
            _add_rod(mesh, (lx, ry, -depth), (lx + ((xi % 3) - 1) * 0.018, ry, depth + 0.02), 0.105, col, 7)
    return mesh


def build_hewn_worktop() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-0.86, 0.86):
        mesh.add_box(sx - 0.20, 0.0, -0.38, sx + 0.20, 0.74, 0.38, ROCK_DARK, ROCK_MID, ROCK_DARK * 0.85)
    mesh.add_box(-0.70, 0.02, -0.34, 0.70, 0.68, -0.16, ROCK_DARK)
    top_poly = [
        (-1.14, -0.44),
        (1.12, -0.44),
        (1.18, 0.10),
        (1.06, 0.44),
        (-1.08, 0.42),
        (-1.18, 0.04),
    ]
    mesh.add_prism(top_poly, 0.70, 0.88, ROCK_MID, ROCK_LIGHT, ROCK_DARK)
    mesh.add_box(-0.62, 0.86, -0.16, -0.08, 0.92, 0.24, PINE_LIGHT, PINE_LIGHT * 1.04, OAK_MID)
    _cyl_xz(mesh, 0.46, 0.06, 0.86, 0.98, 0.17, CLAY_OCHRE, 10)
    _cyl_xz(mesh, 0.46, 0.06, 0.94, 1.01, 0.11, CLAY_CREAM, 10)
    return mesh


def build_larder_barrels() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.02, 0.0, -0.36, 1.02, 0.06, 0.36, OAK_DARK)
    for cx, cz, rad, hgt in ((-0.62, 0.0, 0.30, 0.96), (0.04, 0.02, 0.28, 0.88)):
        _cyl_xz(mesh, cx, cz, 0.04, hgt, rad, OAK_MID, 12)
        for hy in (0.18, 0.48, hgt - 0.12):
            _cyl_xz(mesh, cx, cz, hy, hy + 0.045, rad + 0.022, IRON_DARK, 12)
    _cyl_xz(mesh, 0.62, 0.04, 0.04, 0.76, 0.22, CLAY_RED, 12)
    _cyl_xz(mesh, 0.62, 0.04, 0.72, 0.86, 0.14, CLAY_RED * 1.06, 10)
    _cyl_xz(mesh, 0.62, 0.04, 0.84, 0.90, 0.16, OAK_DARK, 10)
    _cyl_xz(mesh, -0.26, 0.20, 0.92, 1.18, 0.12, CLAY_GLAZE, 10)
    return mesh


def build_hall_rug() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.78, 0.0, -2.10, 0.78, 0.024, 2.10, WOOL_BROWN, WOOL_BROWN * 1.06, WOOL_BROWN * 0.85)
    mesh.add_box(-0.62, 0.014, -1.86, 0.62, 0.036, 1.86, WOOL_RED, WOOL_RED * 1.06, WOOL_RED * 0.90)
    for sz in (-1.20, 0.0, 1.20):
        mesh.add_box(-0.56, 0.026, sz - 0.14, 0.56, 0.048, sz + 0.14, WOOL_CREAM)
    return mesh


def build_entry_cupboard() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    body.add_box(-0.62, 0.02, -0.28, 0.62, 0.96, 0.26, OAK_MID, OAK_WARM, OAK_DARK)
    body.add_box(-0.66, 0.94, -0.30, 0.66, 1.02, 0.30, OAK_DARK, OAK_WARM, OAK_DARK)
    body.add_box(-0.52, 0.16, 0.24, -0.04, 0.86, 0.30, OAK_WARM)
    body.add_box(0.04, 0.16, 0.24, 0.52, 0.86, 0.30, OAK_WARM)
    body.add_box(-0.14, 0.48, 0.28, -0.09, 0.58, 0.34, BRASS_OLD)
    body.add_box(0.09, 0.48, 0.28, 0.14, 0.58, 0.34, BRASS_OLD)
    _cyl_xz(body, 0.0, 0.04, 1.00, 1.05, 0.11, BRASS_OLD, 10)
    _cyl_xz(body, 0.0, 0.04, 1.04, 1.25, 0.042, CANDLE_RED, 10)
    body.add_box(-0.64, 0.0, -0.29, 1.18, 0.036, 0.27, ROCK_MID)
    for sx, off_z in ((0.84, 0.06), (1.06, -0.04)):
        body.add_box(sx - 0.075, 0.024, off_z - 0.15, sx + 0.075, 0.095, off_z + 0.15, LEATHER_DARK, LEATHER_MUD, LEATHER_DARK * 0.85)
        body.add_box(sx - 0.065, 0.075, off_z - 0.14, sx + 0.065, 0.15, off_z - 0.01, LEATHER_MUD)
    flame = WatertightMesh()
    flame_ring = _ring_xz(0.0, 0.04, 0.022, 0.022, 8)
    flame.add_prism(flame_ring, 1.24, 1.35, FLAME_GOLD, FLAME_GOLD * 1.1, FLAME_GOLD * 0.9)
    body_mat = {"name": "farmhouse_entry_cupboard_body", "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.82}}
    flame_mat = {
        "name": "farmhouse_entry_cupboard_flame",
        "emissiveFactor": [1.0, 0.68, 0.24],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.25},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.4}},
    }
    return [(body, body_mat), (flame, flame_mat)], ["KHR_materials_emissive_strength"]


def build_coat_hooks() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.92, 0.80, -0.04, 0.92, 0.98, 0.06, OAK_DARK, OAK_MID, OAK_DARK * 0.85)
    for px, col, drop in ((-0.58, WOOL_BROWN, 0.0), (0.0, CANVAS_COAT, 0.08), (0.58, WOOL_GREEN, 0.04)):
        _add_rod(mesh, (px, 0.88, 0.04), (px, 0.90, 0.18), 0.022, IRON_DARK, 6)
        mesh.add_box(px - 0.18, drop, 0.04, px + 0.18, 0.80, 0.18, col)
        mesh.add_box(px - 0.22, 0.18 + drop, 0.06, px - 0.14, 0.72, 0.19, col * 0.94)
        mesh.add_box(px + 0.14, 0.18 + drop, 0.06, px + 0.22, 0.72, 0.19, col * 0.94)
        mesh.add_box(px - 0.11, 0.78, 0.06, px + 0.11, 0.88, 0.17, col * 1.06)
    return mesh


def build_carved_steps() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.18, 0.0, -0.92, 1.18, 0.11, 0.92, ROCK_MID, ROCK_LIGHT, ROCK_DARK)
    mesh.add_box(-1.16, 0.09, -0.90, 1.16, 0.22, 0.18, ROCK_DARK, ROCK_MID, ROCK_DARK * 0.85)
    mesh.add_box(-1.26, 0.014, -0.96, -1.14, 0.21, 0.94, ROCK_DARK)
    mesh.add_box(1.14, 0.014, -0.96, 1.26, 0.21, 0.94, ROCK_DARK)
    return mesh


def build_cellar_stores() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.10, 0.0, -0.58, 1.10, 0.07, 0.58, OAK_DARK)
    for cx, cz, rad, hgt in ((-0.62, -0.06, 0.36, 1.16), (0.18, -0.10, 0.34, 1.10)):
        _cyl_xz(mesh, cx, cz, 0.05, hgt, rad, OAK_MID, 12)
        for hy in (0.20, 0.58, hgt - 0.14):
            _cyl_xz(mesh, cx, cz, hy, hy + 0.05, rad + 0.024, IRON_DARK, 12)
    mesh.add_box(0.56, 0.05, -0.28, 1.08, 0.68, 0.34, PINE_LIGHT, PINE_LIGHT * 1.04, OAK_DARK)
    mesh.add_box(0.52, 0.66, -0.30, 1.06, 0.72, 0.36, OAK_MID)
    _cyl_xz(mesh, -0.58, 0.12, 1.14, 1.38, 0.14, CLAY_RED, 10)
    return mesh


def build_cellar_crates() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.98, 0.0, -0.44, 0.98, 0.06, 0.44, OAK_DARK)
    mesh.add_box(-0.90, 0.04, -0.38, -0.02, 0.66, 0.36, OAK_MID, PINE_LIGHT, OAK_DARK)
    mesh.add_box(0.06, 0.04, -0.36, 0.92, 0.56, 0.38, PINE_LIGHT, PINE_LIGHT * 1.04, OAK_MID)
    mesh.add_box(-0.76, 0.64, -0.30, -0.14, 1.16, 0.28, OAK_WARM)
    for rx in (-0.64, -0.42, -0.26):
        _cyl_xz(mesh, rx, 0.06, 1.14, 1.24, 0.08, ROOT_CARROT, 8)
    for tx in (0.30, 0.58):
        _cyl_xz(mesh, tx, 0.06, 0.51, 0.64, 0.10, ROOT_TURNIP, 8)
    _cyl_xz(mesh, 0.72, -0.14, 0.53, 0.88, 0.18, OAK_DARK, 10)
    return mesh


def build_master_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.04, 1.04):
        mesh.add_box(sx - 0.07, 0.0, -1.24, sx + 0.07, 1.28, -1.10, OAK_DARK)
        mesh.add_box(sx - 0.07, 0.0, 1.10, sx + 0.07, 0.72, 1.24, OAK_DARK)
    mesh.add_box(-1.02, 0.32, -1.22, 1.02, 1.18, -1.12, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-1.02, 0.24, 1.12, 1.02, 0.64, 1.22, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-1.06, 0.22, -1.14, 1.06, 0.44, 1.14, OAK_MID)
    mesh.add_box(-0.98, 0.42, -1.10, 0.98, 0.66, 1.08, WOOL_CREAM)
    mesh.add_box(-1.00, 0.54, -0.58, 1.00, 0.72, 1.10, WOOL_GREY)
    mesh.add_box(-1.02, 0.60, 0.10, 1.02, 0.76, 1.12, WOOL_RED)
    for px in (-0.48, 0.48):
        mesh.add_box(px - 0.34, 0.64, -1.04, px + 0.34, 0.84, -0.64, WOOL_CREAM)
    return mesh


def build_animal_hide_rug() -> WatertightMesh:
    mesh = WatertightMesh()
    pelt = [
        (-0.88, -1.12),
        (-0.28, -0.94),
        (0.28, -0.94),
        (0.88, -1.12),
        (0.76, -0.52),
        (1.06, -0.10),
        (0.78, 0.54),
        (0.92, 1.04),
        (0.32, 0.92),
        (0.0, 1.28),
        (-0.32, 0.92),
        (-0.92, 1.04),
        (-0.78, 0.54),
        (-1.06, -0.10),
        (-0.76, -0.52),
    ]
    mesh.add_prism(pelt, 0.0, 0.032, FUR_BROWN, FUR_LIGHT, FUR_BROWN * 0.85)
    mesh.add_box(-0.18, 0.020, -0.78, 0.18, 0.044, 0.78, FUR_BROWN * 0.82)
    return mesh


def build_window_chest() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.62, 0.0, -0.28, 0.62, 0.98, 0.28, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-0.66, 0.96, -0.32, 0.66, 1.05, 0.32, OAK_DARK, OAK_WARM, OAK_DARK)
    for ry in (0.14, 0.42, 0.70):
        mesh.add_box(-0.54, ry, 0.26, 0.54, ry + 0.22, 0.32, OAK_WARM)
        mesh.add_box(-0.26, ry + 0.09, 0.30, -0.16, ry + 0.14, 0.36, BRASS_OLD)
        mesh.add_box(0.16, ry + 0.09, 0.30, 0.26, ry + 0.14, 0.36, BRASS_OLD)
    return mesh


def build_flower_cowhorn() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.04, 0.46, 0.26, 0.05, OAK_DARK)
    pts = [
        (-0.34, 0.20, 0.08, 0.028, HORN_TIP),
        (-0.22, 0.12, 0.12, 0.044, HORN_TIP * 1.15),
        (-0.04, 0.09, 0.14, 0.062, HORN_PALE * 0.88),
        (0.16, 0.14, 0.15, 0.082, HORN_PALE),
        (0.32, 0.23, 0.15, 0.100, HORN_PALE),
    ]
    for a, b in pairwise(pts):
        _add_rod(mesh, (a[0], a[1], a[2]), (b[0], b[1], b[2]), 0.5 * (a[3] + b[3]), b[4], 8)
    for fx, fy, fz, col in (
        (0.42, 0.38, 0.16, FLOWER_GOLD),
        (0.34, 0.44, 0.19, FLOWER_PURPLE),
        (0.48, 0.30, 0.14, FLOWER_RUST),
        (0.39, 0.32, 0.23, FLOWER_GOLD),
        (0.28, 0.40, 0.12, FLOWER_RUST),
    ):
        _add_rod(mesh, (0.28, 0.21, 0.15), (fx, fy, fz), 0.015, STEM_DRY, 6)
        _cyl_xz(mesh, fx, fz, fy - 0.04, fy + 0.04, 0.048, col, 8)
    return mesh


def build_straw_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    base = [
        (-1.02, -0.58),
        (0.98, -0.62),
        (1.08, 0.12),
        (0.92, 0.64),
        (-0.96, 0.60),
        (-1.08, -0.06),
    ]
    mesh.add_prism(base, 0.0, 0.24, STRAW_DARK, STRAW_GOLD, STRAW_DARK * 0.85)
    mound = [
        (-0.88, -0.44),
        (0.84, -0.48),
        (0.90, 0.38),
        (-0.86, 0.40),
    ]
    mesh.add_prism(mound, 0.20, 0.36, STRAW_GOLD, STRAW_GOLD * 1.05, STRAW_DARK)
    mesh.add_box(-0.74, 0.26, -0.34, 0.38, 0.42, 0.56, WOOL_GREY)
    mesh.add_box(-0.32, 0.34, -0.18, 0.14, 0.44, 0.28, WOOL_PATCH)
    return mesh


def build_rickety_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx, sz in ((-0.20, -0.18), (0.20, -0.18), (-0.19, 0.18), (0.20, 0.18)):
        mesh.add_box(sx - 0.022, 0.0, sz - 0.022, sx + 0.022, 0.44, sz + 0.022, OAK_DARK)
    mesh.add_box(-0.23, 0.42, -0.23, 0.23, 0.48, 0.23, OAK_MID, PINE_LIGHT, OAK_DARK)
    mesh.add_box(-0.21, 0.46, -0.21, -0.17, 0.88, -0.16, OAK_DARK)
    mesh.add_box(0.16, 0.46, -0.21, 0.20, 0.84, -0.16, OAK_DARK)
    mesh.add_box(-0.22, 0.81, -0.24, 0.21, 0.86, -0.14, OAK_MID)
    mesh.add_box(-0.20, 0.60, -0.225, 0.19, 0.64, -0.145, OAK_WARM)
    mesh.add_box(-0.19, 0.16, -0.215, 0.19, 0.20, -0.175, OAK_DARK)
    mesh.add_box(-0.18, 0.14, 0.175, 0.18, 0.18, 0.215, OAK_DARK)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "single", builder, what, item_no)


def _spec_multi(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "multi", builder, what, item_no)


SPECS = (
    _spec_single(
        "farmhouse_stove_hull",
        "stove-hull.glb",
        "block",
        build_stove_hull,
        "protruding riveted black cast-iron stove hull with drying rail and wool clothes for Living Room (1361)",
        1,
    ),
    _spec_single(
        "farmhouse_rocking_chair",
        "rocking-chair.glb",
        "block",
        build_rocking_chair,
        "large wooden rocking chair with cushion facing the stove hull for Living Room (1361)",
        2,
    ),
    _spec_single(
        "farmhouse_dining_set",
        "dining-set.glb",
        "block",
        build_dining_set,
        "small oaken farmhouse table with three matching chairs by the north window for Living Room (1361)",
        3,
    ),
    _spec_single(
        "farmhouse_keepsake_shelves",
        "keepsake-shelves.glb",
        "panel",
        build_keepsake_shelves,
        "tall oak shelves filled with pottery jugs and keepsakes along the east wall for Living Room (1361)",
        4,
    ),
    _spec_single(
        "farmhouse_kitchen_stove",
        "kitchen-stove.glb",
        "block",
        build_kitchen_stove,
        "black cast-iron kitchen stove with kettle, pot and flue matching living-room hull for Kitchen (108320)",
        5,
    ),
    _spec_single(
        "farmhouse_firewood_pile",
        "firewood-pile.glb",
        "block",
        build_firewood_pile,
        "stacked split firewood chunks in wooden crib beside the stove for Kitchen (108320)",
        6,
    ),
    _spec_single(
        "farmhouse_hewn_worktop",
        "hewn-worktop.glb",
        "block",
        build_hewn_worktop,
        "hewn flat rock work surface below the east window with chopping board and bowl for Kitchen (108320)",
        7,
    ),
    _spec_single(
        "farmhouse_larder_barrels",
        "larder-barrels.glb",
        "block",
        build_larder_barrels,
        "preservative barrels and heavy clay jars along the south wall for Kitchen (108320)",
        8,
    ),
    _spec_single(
        "farmhouse_hall_rug",
        "hall-rug.glb",
        "block",
        build_hall_rug,
        "worn woven hallway runner rug on wooden planks for Entranceway (1385)",
        9,
    ),
    _spec_multi(
        "farmhouse_entry_cupboard",
        "entry-cupboard.glb",
        "block",
        build_entry_cupboard,
        "small wooden cupboard with lit red candle and dirty shoes beside it for Entranceway (1385)",
        10,
    ),
    _spec_single(
        "farmhouse_coat_hooks",
        "coat-hooks.glb",
        "panel",
        build_coat_hooks,
        "oak peg rail holding three rugged jackets on the south wall for Entranceway (1385)",
        11,
    ),
    _spec_single(
        "farmhouse_carved_steps",
        "carved-steps.glb",
        "block",
        build_carved_steps,
        "two carved rock steps descending from the east doorway for Storage Room (1386)",
        12,
    ),
    _spec_single(
        "farmhouse_cellar_stores",
        "cellar-stores.glb",
        "block",
        build_cellar_stores,
        "large cold-storage barrels and lidded box for Storage Room (1386)",
        13,
    ),
    _spec_single(
        "farmhouse_cellar_crates",
        "cellar-crates.glb",
        "block",
        build_cellar_crates,
        "stacked slatted root-vegetable crates and curing keg for Storage Room (1386)",
        14,
    ),
    _spec_single(
        "farmhouse_master_bed",
        "master-bed.glb",
        "block",
        build_master_bed,
        "large solid oak bed covered in warm sheep-wool blankets for Master Bedroom (1387)",
        15,
    ),
    _spec_single(
        "farmhouse_animal_hide_rug",
        "animal-hide-rug.glb",
        "block",
        build_animal_hide_rug,
        "large brown animal-skin rug on the wooden floor for Master Bedroom (1387)",
        16,
    ),
    _spec_single(
        "farmhouse_window_chest",
        "window-chest.glb",
        "block",
        build_window_chest,
        "country wooden chest of drawers beside the west window for Master Bedroom (1387)",
        17,
    ),
    _spec_single(
        "farmhouse_flower_cowhorn",
        "flower-cowhorn.glb",
        "panel",
        build_flower_cowhorn,
        "mounted cowhorn stuffed with dried wildflowers above the east doorway for Master Bedroom (1387)",
        18,
    ),
    _spec_single(
        "farmhouse_straw_bed",
        "straw-bed.glb",
        "block",
        build_straw_bed,
        "bushels of straw partially covered by a patched blanket by the south wall for Plain Bedroom (1388)",
        19,
    ),
    _spec_single(
        "farmhouse_rickety_chair",
        "rickety-chair.glb",
        "block",
        build_rickety_chair,
        "frail crooked wooden chair beside the makeshift straw bed for Plain Bedroom (1388)",
        20,
    ),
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
