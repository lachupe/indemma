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

OUT_DIR = ROOT / "assets" / "house_parts" / "tree_village"
GENERATOR = "tools/house_lab/tree_village.py"

BARK_DARK = srgb_hex("#473424")
BARK_MID = srgb_hex("#5e452f")
BARK_MOSS = srgb_hex("#4e5a38")
OAK_MID = srgb_hex("#7f5c3a")
OAK_WARM = srgb_hex("#9c7448")
OAK_DARK = srgb_hex("#563d26")
PINE_LIGHT = srgb_hex("#b99564")
LEAF_DEEP = srgb_hex("#2d542c")
LEAF_MID = srgb_hex("#467538")
LEAF_LIGHT = srgb_hex("#61924a")
ROPE_TAN = srgb_hex("#b69c6d")
ROPE_DARK = srgb_hex("#8b724a")
IRON_DARK = srgb_hex("#35393f")
BRASS_OLD = srgb_hex("#bd9644")
SLATE_DARK = srgb_hex("#2d3138")
CHALK_WHITE = srgb_hex("#dcd8cc")
CANVAS_SACK = srgb_hex("#bfb08c")
WOOL_RED = srgb_hex("#8c3830")
WOOL_BLUE = srgb_hex("#3a5670")
WOOL_GOLD = srgb_hex("#c2973f")
WOOL_GREEN = srgb_hex("#45693c")
CLAY_JUG = srgb_hex("#9a6042")
CLAY_CREAM = srgb_hex("#d8ccb4")
TIN_GREY = srgb_hex("#92979c")
FUR_BEAR = srgb_hex("#443022")
FUR_BEAR_LIGHT = srgb_hex("#5f4430")
FUR_FOX = srgb_hex("#9f4d28")
FUR_DEER = srgb_hex("#9b7752")
FUR_BADGER = srgb_hex("#686560")
FUR_RUSSET = srgb_hex("#73452c")
PILLOW_CREAM = srgb_hex("#e4dcc8")
PILLOW_DOWN = srgb_hex("#d8d0ba")
LEATHER_DARK = srgb_hex("#4f3320")
LEATHER_TAN = srgb_hex("#8e633b")
BOW_YEW = srgb_hex("#6d4628")
STRING_FIBER = srgb_hex("#cfc4a8")
BRICK_RED = srgb_hex("#8a3e30")
BRICK_FADED = srgb_hex("#6d483e")
BRICK_SOOT = srgb_hex("#3d3b3c")
MORTAR_GREY = srgb_hex("#585450")
EMBER_GLOW = srgb_hex("#ff7b24")
PASTRY_CRUST = srgb_hex("#c88e48")
PASTRY_DARK = srgb_hex("#9e682c")
LINEN_WRAP = srgb_hex("#e6dfd0")
HORN_IVORY = srgb_hex("#d4c8aa")
SKY_GAP = srgb_hex("#7ea28c")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 10) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _cyl_xz(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 1.04, col * 0.86)


def _add_branch(mesh: WatertightMesh, pts: list[tuple[float, float, float]], rads: list[float], col: np.ndarray) -> None:
    for (p0, r0), (p1, r1) in pairwise(zip(pts, rads, strict=True)):
        _add_rod(mesh, p0, p1, 0.5 * (r0 + r1), col, 7)


def _add_foliage(mesh: WatertightMesh, cx: float, cy: float, cz: float, r: float, col: np.ndarray) -> None:
    mesh.add_box(cx - r, cy - r * 0.65, cz - r * 0.72, cx + r, cy + r * 0.65, cz + r * 0.72, col, col * 1.06, col * 0.84)


def build_store_branch_shelves() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.38, 0.0, -0.34, 1.38, 2.22, -0.24, OAK_DARK)
    for sx in (-1.12, 0.0, 1.12):
        _add_branch(
            mesh,
            [(sx, 0.06, -0.24), (sx + 0.04, 0.74, -0.18), (sx - 0.03, 1.48, -0.20), (sx + 0.02, 2.26, -0.22)],
            [0.095, 0.082, 0.072, 0.062],
            BARK_DARK,
        )
        for sy in (0.48, 1.06, 1.64):
            _add_rod(mesh, (sx, sy - 0.24, -0.20), (sx, sy + 0.02, 0.26), 0.048, BARK_MID, 6)
    for sy in (0.48, 1.06, 1.64):
        mesh.add_box(-1.34, sy, -0.22, 1.34, sy + 0.065, 0.30, OAK_WARM, PINE_LIGHT, OAK_DARK)
    _cyl_xz(mesh, -0.80, 0.06, 0.52, 0.86, 0.13, CLAY_JUG, 10)
    _cyl_xz(mesh, -0.44, 0.04, 0.52, 0.78, 0.11, CLAY_CREAM, 10)
    mesh.add_box(0.28, 0.52, -0.10, 0.88, 0.82, 0.20, CANVAS_SACK)
    _cyl_xz(mesh, -0.72, 0.05, 1.10, 1.44, 0.14, WOOL_RED, 10)
    _cyl_xz(mesh, -0.36, 0.05, 1.10, 1.44, 0.14, WOOL_BLUE, 10)
    mesh.add_box(0.26, 1.10, -0.06, 0.56, 1.36, 0.20, TIN_GREY)
    mesh.add_box(0.64, 1.10, -0.08, 0.94, 1.32, 0.18, CLAY_JUG)
    _add_foliage(mesh, -0.74, 1.82, 0.06, 0.18, LEAF_MID)
    _cyl_xz(mesh, -0.30, 0.06, 1.68, 1.98, 0.11, TIN_GREY, 8)
    _cyl_xz(mesh, 0.42, 0.06, 1.68, 1.96, 0.12, CLAY_CREAM, 10)
    mesh.add_box(0.72, 1.68, -0.06, 1.04, 1.92, 0.18, OAK_MID)
    return mesh


def build_store_counter() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.58, 0.0, -0.44, 1.58, 0.92, 0.42, OAK_MID, OAK_WARM, OAK_DARK)
    mesh.add_box(-1.66, 0.90, -0.50, 1.66, 0.99, 0.49, OAK_WARM, PINE_LIGHT, OAK_DARK)
    for sx in (-1.36, -0.46, 0.46, 1.36):
        mesh.add_box(sx - 0.055, 0.02, 0.40, sx + 0.055, 0.88, 0.46, OAK_DARK)
    mesh.add_box(-0.96, 0.97, -0.18, -0.88, 1.38, -0.09, BRASS_OLD)
    mesh.add_box(-1.24, 1.30, -0.17, -0.60, 1.36, -0.10, BRASS_OLD)
    _cyl_xz(mesh, -1.18, -0.13, 1.16, 1.24, 0.11, BRASS_OLD, 10)
    _cyl_xz(mesh, -0.66, -0.13, 1.16, 1.24, 0.11, BRASS_OLD, 10)
    mesh.add_box(-1.20, 1.22, -0.15, -1.16, 1.33, -0.12, BRASS_OLD)
    mesh.add_box(-0.68, 1.22, -0.15, -0.64, 1.33, -0.12, BRASS_OLD)
    mesh.add_box(0.24, 0.96, -0.02, 1.18, 1.44, 0.12, OAK_DARK)
    mesh.add_box(0.32, 1.03, 0.10, 1.10, 1.38, 0.15, SLATE_DARK)
    for ly, lw in ((1.30, 0.56), (1.22, 0.44), (1.14, 0.62)):
        mesh.add_box(0.38, ly - 0.015, 0.135, 0.38 + lw, ly + 0.015, 0.168, CHALK_WHITE)
    return mesh


def build_store_floor_wares() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.88, 0.0, -0.48, 0.88, 0.07, 0.48, OAK_DARK)
    _cyl_xz(mesh, -0.44, -0.04, 0.04, 0.96, 0.34, OAK_MID, 12)
    for hy in (0.18, 0.52, 0.82):
        _cyl_xz(mesh, -0.44, -0.04, hy, hy + 0.045, 0.365, IRON_DARK, 12)
    _cyl_xz(mesh, 0.24, 0.12, 0.055, 0.68, 0.24, CANVAS_SACK, 10)
    _cyl_xz(mesh, 0.24, 0.12, 0.64, 0.78, 0.14, ROPE_TAN, 10)
    mesh.add_box(0.38, 0.03, -0.40, 0.84, 0.52, 0.06, PINE_LIGHT, PINE_LIGHT * 1.04, OAK_MID)
    mesh.add_box(-0.56, 0.94, -0.14, -0.26, 1.16, 0.12, WOOL_GREEN)
    return mesh


def build_living_branch_rib() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-2.40, 0.0, -0.34, 2.40, 0.12, -0.14, BARK_DARK)
    _add_branch(
        mesh,
        [(-2.10, 0.08, -0.24), (-1.75, 1.15, -0.12), (-1.15, 2.35, -0.02), (-0.30, 3.25, 0.08), (0.60, 3.55, 0.04)],
        [0.24, 0.20, 0.16, 0.12, 0.09],
        BARK_MID,
    )
    _add_branch(
        mesh,
        [(2.10, 0.08, -0.24), (1.72, 1.18, -0.10), (1.05, 2.42, 0.02), (0.18, 3.28, 0.09), (-0.70, 3.52, 0.05)],
        [0.22, 0.18, 0.15, 0.11, 0.08],
        BARK_DARK,
    )
    _add_foliage(mesh, -1.25, 2.55, 0.12, 0.28, LEAF_DEEP)
    _add_foliage(mesh, 1.20, 2.62, 0.14, 0.26, LEAF_MID)
    _add_foliage(mesh, 0.0, 3.45, 0.14, 0.30, LEAF_LIGHT)
    return mesh


def build_archer_perch_kit() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.78, 0.0, -0.44, 0.78, 0.08, 0.44, OAK_DARK)
    mesh.add_box(-0.68, 0.06, -0.34, 0.14, 0.56, 0.30, OAK_MID, PINE_LIGHT, OAK_DARK)
    mesh.add_box(-0.71, 0.54, -0.36, 0.17, 0.61, 0.33, OAK_DARK)
    _cyl_xz(mesh, 0.46, 0.0, 0.06, 0.88, 0.20, LEATHER_DARK, 10)
    for ax, az, col in ((0.40, 0.04, WOOL_RED), (0.50, -0.05, WOOL_GOLD), (0.45, 0.08, WOOL_BLUE), (0.52, 0.06, WOOL_GREEN)):
        _add_rod(mesh, (ax, 0.82, az), (ax + 0.04, 1.28, az + 0.03), 0.018, OAK_WARM, 6)
        _cyl_xz(mesh, ax + 0.04, az + 0.03, 1.22, 1.34, 0.034, col, 6)
    _add_branch(
        mesh,
        [(-0.24, 0.06, 0.22), (-0.18, 0.78, 0.28), (-0.10, 1.34, 0.24), (-0.20, 1.66, 0.18)],
        [0.055, 0.042, 0.036, 0.028],
        BOW_YEW,
    )
    _add_rod(mesh, (-0.24, 0.12, 0.22), (-0.20, 1.62, 0.18), 0.010, STRING_FIBER, 6)
    _cyl_xz(mesh, -0.34, -0.06, 0.59, 0.72, 0.22, ROPE_TAN, 10)
    return mesh


def build_archer_rope_corner() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.56, 0.0, -0.56, 0.56, 0.08, 0.56, OAK_DARK)
    _add_branch(
        mesh,
        [(0.0, 0.06, 0.0), (0.04, 0.52, 0.02), (-0.02, 1.02, -0.02), (0.02, 1.36, 0.0)],
        [0.11, 0.095, 0.085, 0.075],
        BARK_MID,
    )
    _cyl_xz(mesh, 0.02, 0.0, 0.92, 1.02, 0.13, ROPE_TAN, 10)
    _add_rod(mesh, (0.0, 0.96, 0.0), (-0.52, 0.88, 0.42), 0.034, ROPE_DARK, 6)
    _add_rod(mesh, (0.0, 0.96, 0.0), (0.48, 0.86, 0.46), 0.034, ROPE_TAN, 6)
    mesh.add_box(-0.46, 0.06, -0.38, -0.10, 0.42, -0.12, OAK_MID)
    _add_rod(mesh, (-0.30, 0.40, -0.26), (-0.10, 0.58, -0.10), 0.055, HORN_IVORY, 8)
    return mesh


def build_bearskin_rug() -> WatertightMesh:
    mesh = WatertightMesh()
    pelt = [
        (-1.05, -1.28),
        (-0.34, -0.96),
        (0.34, -0.96),
        (1.05, -1.28),
        (0.92, -0.58),
        (1.22, -0.14),
        (0.90, 0.56),
        (1.08, 1.08),
        (0.42, 0.92),
        (0.0, 1.06),
        (-0.42, 0.92),
        (-1.08, 1.08),
        (-0.90, 0.56),
        (-1.22, -0.14),
        (-0.92, -0.58),
    ]
    mesh.add_prism(pelt, 0.0, 0.042, FUR_BEAR, FUR_BEAR_LIGHT, FUR_BEAR * 0.85)
    mesh.add_box(-0.34, 0.025, 0.72, 0.34, 0.14, 1.38, FUR_BEAR, FUR_BEAR_LIGHT, FUR_BEAR * 0.85)
    mesh.add_box(-0.18, 0.04, 1.32, 0.18, 0.11, 1.56, FUR_BEAR_LIGHT)
    for ex in (-0.28, 0.28):
        _cyl_xz(mesh, ex, 0.84, 0.10, 0.18, 0.09, FUR_BEAR, 8)
    return mesh


def build_wall_furs() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.38, 1.48, -0.05, 1.38, 1.62, 0.06, BARK_DARK)
    for cx, w, y0, col in (
        (-0.88, 0.36, 0.12, FUR_FOX),
        (0.0, 0.44, 0.0, FUR_DEER),
        (0.88, 0.34, 0.20, FUR_BADGER),
    ):
        mesh.add_box(cx - w, y0, 0.04, cx + w, 1.50, 0.16, col, col * 1.05, col * 0.85)
        mesh.add_box(cx - w * 0.55, y0 + 0.18, 0.14, cx + w * 0.55, 1.36, 0.22, col * 1.12)
        _add_rod(mesh, (cx, 1.54, 0.05), (cx, 1.56, 0.20), 0.024, OAK_MID, 6)
    return mesh


def build_leafy_window() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.14, 0.08, -0.06, 1.14, 1.62, 0.10, OAK_DARK)
    mesh.add_box(-0.92, 0.24, 0.05, 0.92, 1.46, 0.12, SKY_GAP)
    mesh.add_box(-0.04, 0.22, 0.10, 0.04, 1.48, 0.18, OAK_MID)
    mesh.add_box(-0.94, 0.82, 0.06, 0.94, 0.90, 0.20, OAK_MID)
    mesh.add_box(-1.20, 0.0, -0.08, 1.20, 0.10, 0.24, OAK_WARM)
    _add_branch(mesh, [(-1.18, 0.18, 0.18), (-1.08, 1.02, 0.24), (-0.86, 1.68, 0.22)], [0.08, 0.07, 0.06], BARK_MID)
    _add_branch(mesh, [(1.18, 0.16, 0.18), (1.06, 1.04, 0.24), (0.82, 1.70, 0.22)], [0.08, 0.07, 0.06], BARK_DARK)
    for fx, fy, col in (
        (-0.96, 1.56, LEAF_DEEP),
        (-0.42, 1.66, LEAF_MID),
        (0.24, 1.64, LEAF_LIGHT),
        (0.92, 1.54, LEAF_DEEP),
        (-1.10, 0.92, LEAF_MID),
        (1.08, 0.86, LEAF_LIGHT),
    ):
        _add_foliage(mesh, fx, fy, 0.22, 0.20, col)
    return mesh


def build_home_branch_brace() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.32, 0.46, 0.12, 0.18, BARK_DARK)
    _add_branch(
        mesh,
        [(0.0, 0.04, -0.14), (-0.10, 1.12, -0.06), (0.14, 2.24, 0.04), (-0.08, 3.48, 0.12)],
        [0.24, 0.20, 0.17, 0.14],
        BARK_MID,
    )
    _add_branch(mesh, [(0.02, 1.60, 0.0), (0.68, 2.48, 0.12), (1.18, 3.12, 0.18)], [0.12, 0.09, 0.07], BARK_DARK)
    _add_foliage(mesh, 0.94, 2.94, 0.18, 0.28, LEAF_MID)
    _add_foliage(mesh, -0.14, 3.36, 0.16, 0.26, LEAF_LIGHT)
    return mesh


def build_backwall_branches() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-5.20, 0.0, -0.38, 5.20, 0.14, -0.08, BARK_DARK)
    for sx, top_x, col in ((-3.8, -2.6, BARK_MID), (-1.4, -0.2, BARK_DARK), (1.6, 0.5, BARK_MID), (3.8, 2.8, BARK_DARK)):
        _add_branch(
            mesh,
            [(sx, 0.06, -0.20), (sx * 0.85 + top_x * 0.15, 1.25, -0.06), (sx * 0.4 + top_x * 0.6, 2.55, 0.06), (top_x, 3.78, 0.14)],
            [0.28, 0.23, 0.19, 0.15],
            col,
        )
    _add_branch(mesh, [(-3.0, 2.15, 0.06), (-0.8, 2.42, 0.12), (1.2, 2.28, 0.10), (3.2, 2.55, 0.14)], [0.15, 0.13, 0.12, 0.10], BARK_MOSS)
    for fx, fy, col in ((-2.6, 3.48, LEAF_DEEP), (-0.25, 3.60, LEAF_MID), (0.65, 3.55, LEAF_LIGHT), (3.0, 2.55, LEAF_MID), (-2.9, 2.22, LEAF_LIGHT)):
        _add_foliage(mesh, fx, fy, 0.16, 0.30, col)
    return mesh


def build_fur_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.08, 1.08):
        _cyl_xz(mesh, sx, -1.20, 0.0, 1.02, 0.10, BARK_DARK, 8)
        _cyl_xz(mesh, sx, 1.20, 0.0, 0.68, 0.10, BARK_DARK, 8)
    mesh.add_box(-1.06, 0.18, -1.22, 1.06, 0.42, 1.22, BARK_MID)
    mesh.add_box(-1.00, 0.40, -1.16, 1.00, 0.64, 1.16, FUR_RUSSET, FUR_BEAR_LIGHT, FUR_BEAR)
    mesh.add_box(-1.04, 0.56, -0.34, 1.04, 0.74, 1.20, FUR_BEAR, FUR_BEAR_LIGHT, FUR_BEAR)
    mesh.add_box(-0.56, 0.62, -1.06, 0.56, 0.89, -0.54, PILLOW_CREAM)
    for px, py, pz, w in ((-0.74, 0.70, -0.80, 0.24), (0.68, 0.72, -0.78, 0.22), (-0.24, 0.84, -0.84, 0.20), (0.28, 0.84, -0.82, 0.20)):
        mesh.add_box(px - w, py, pz - 0.18, px + w, py + 0.16, pz + 0.18, PILLOW_DOWN)
    return mesh


def build_bow_quiver_stand() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.52, 0.0, -0.46, 0.52, 0.08, 0.46, OAK_DARK)
    _add_branch(mesh, [(-0.18, 0.06, -0.10), (-0.16, 0.92, -0.06), (-0.14, 1.48, -0.04)], [0.065, 0.055, 0.048], BARK_MID)
    _add_rod(mesh, (-0.16, 1.18, -0.06), (0.04, 1.24, 0.12), 0.032, BARK_DARK, 6)
    _add_branch(
        mesh,
        [(-0.08, 0.06, 0.18), (0.14, 0.56, 0.16), (0.18, 1.12, 0.14), (0.06, 1.56, 0.12), (-0.10, 1.78, 0.10)],
        [0.048, 0.044, 0.040, 0.035, 0.028],
        BOW_YEW,
    )
    _add_rod(mesh, (-0.08, 0.10, 0.18), (-0.10, 1.74, 0.10), 0.010, STRING_FIBER, 6)
    _cyl_xz(mesh, 0.24, -0.12, 0.06, 0.84, 0.16, LEATHER_TAN, 10)
    for (ax, az, col), (y0, y1) in zip(
        ((0.18, -0.16, WOOL_RED), (0.28, -0.14, WOOL_GOLD), (0.22, -0.06, WOOL_BLUE), (0.30, -0.08, WOOL_GREEN)),
        ((1.12, 1.24), (1.15, 1.27), (1.18, 1.30), (1.21, 1.33)),
        strict=True,
    ):
        _add_rod(mesh, (ax, 0.80, az), (ax + 0.03, y1 - 0.04, az + 0.02), 0.016, OAK_WARM, 6)
        _cyl_xz(mesh, ax + 0.03, az + 0.02, y0, y1, 0.036, col, 6)
    return mesh


def build_tree_brick_oven() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    body.add_box(-1.82, 0.0, -0.58, 1.82, 0.14, 0.72, MORTAR_GREY)
    _cyl_xz(body, -1.26, -0.18, 0.06, 3.16, 0.62, BARK_DARK, 12)
    _cyl_xz(body, 1.26, -0.18, 0.06, 3.12, 0.62, BARK_MID, 12)
    body.add_box(-1.12, 0.07, -0.56, 1.12, 3.06, -0.04, BARK_DARK)
    body.add_box(-0.96, 0.08, -0.44, 0.96, 1.02, 0.55, BRICK_RED, BRICK_FADED, BRICK_SOOT)
    body.add_box(-0.92, 1.00, -0.42, 0.92, 1.88, 0.45, BRICK_FADED, BRICK_SOOT, BRICK_RED)
    body.add_box(-0.62, 1.84, -0.40, 0.62, 2.38, 0.35, BRICK_SOOT)
    body.add_box(-0.34, 2.34, -0.38, 0.34, 3.16, 0.24, BRICK_SOOT)
    body.add_box(-1.02, 0.98, 0.42, 1.02, 1.12, 0.66, MORTAR_GREY)
    for bx in (-0.54, 0.54):
        body.add_box(bx - 0.12, 1.08, 0.34, bx + 0.12, 1.72, 0.53, BRICK_SOOT)
    body.add_box(-0.62, 1.68, 0.30, 0.62, 1.84, 0.56, BRICK_SOOT)
    body.add_box(1.16, 0.09, 0.32, 1.24, 1.78, 0.42, OAK_WARM)
    body.add_box(1.06, 0.11, 0.30, 1.34, 0.46, 0.46, PINE_LIGHT)
    _add_foliage(body, -1.32, 2.94, 0.26, 0.32, LEAF_DEEP)
    _add_foliage(body, 1.30, 2.88, 0.26, 0.30, LEAF_MID)

    embers = WatertightMesh()
    embers.add_box(-0.38, 1.11, 0.36, 0.38, 1.32, 0.49, EMBER_GLOW)
    body_mat = {"name": "tv_tree_brick_oven_body", "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.88}}
    ember_mat = {
        "name": "tv_tree_brick_oven_embers",
        "emissiveFactor": [1.0, 0.42, 0.10],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.35},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.2}},
    }
    return [(body, body_mat), (embers, ember_mat)], ["KHR_materials_emissive_strength"]


def build_pastry_shelves() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.32, 0.0, -0.34, 1.32, 2.08, -0.24, OAK_DARK)
    for sx in (-1.08, 0.0, 1.08):
        _add_branch(mesh, [(sx, 0.06, -0.24), (sx + 0.03, 1.04, -0.18), (sx - 0.02, 2.10, -0.20)], [0.082, 0.070, 0.060], BARK_MID)
    for sy in (0.46, 1.02, 1.58):
        mesh.add_box(-1.28, sy, -0.22, 1.28, sy + 0.065, 0.30, OAK_WARM, PINE_LIGHT, OAK_DARK)
    for sy in (0.50, 1.06, 1.62):
        for px, col in ((-0.80, PASTRY_CRUST), (-0.42, LINEN_WRAP), (0.38, PASTRY_DARK), (0.78, LINEN_WRAP)):
            mesh.add_box(px - 0.14, sy, -0.06, px + 0.14, sy + 0.14, 0.18, col)
        _cyl_xz(mesh, 0.0, 0.08, sy, sy + 0.11, 0.14, PASTRY_CRUST, 10)
    return mesh


def build_baker_table_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.12, 0.0, -0.96, 1.12, 0.032, 0.96, OAK_DARK)
    mesh.add_box(-0.62, 0.70, -0.44, 0.62, 0.78, 0.44, OAK_MID, PINE_LIGHT, OAK_DARK)
    for sx in (-0.50, 0.50):
        for sz in (-0.32, 0.32):
            mesh.add_box(sx - 0.045, 0.02, sz - 0.045, sx + 0.045, 0.72, sz + 0.045, OAK_DARK)
    mesh.add_box(-0.20, 0.76, -0.14, 0.22, 0.86, 0.16, LINEN_WRAP)
    for sx in (-0.18, 0.18):
        for sz in (0.58, 0.90):
            mesh.add_box(sx - 0.024, 0.02, sz - 0.024, sx + 0.024, 0.45, sz + 0.024, OAK_DARK)
    mesh.add_box(-0.22, 0.43, 0.54, 0.22, 0.49, 0.94, OAK_MID)
    for sx in (-0.18, 0.18):
        mesh.add_box(sx - 0.024, 0.47, 0.86, sx + 0.024, 0.94, 0.92, OAK_DARK)
    mesh.add_box(-0.24, 0.86, 0.84, 0.24, 0.92, 0.94, OAK_WARM)
    mesh.add_box(-0.22, 0.64, 0.85, 0.22, 0.69, 0.93, OAK_MID)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "single", builder, what, item_no)


def _spec_multi(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "multi", builder, what, item_no)


SPECS = (
    _spec_single(
        "tv_store_branch_shelves",
        "store-branch-shelves.glb",
        "panel",
        build_store_branch_shelves,
        "shelves supported by living tree branches stocked with wares for General Store (11311)",
        1,
    ),
    _spec_single(
        "tv_store_counter",
        "store-counter.glb",
        "block",
        build_store_counter,
        "large rough-hewn wooden store counter with erased chalk price board for General Store (11311)",
        2,
    ),
    _spec_single(
        "tv_store_floor_wares",
        "store-floor-wares.glb",
        "block",
        build_store_floor_wares,
        "large supply cask, grain sack and strapped crate beside the counter for General Store (11311)",
        3,
    ),
    _spec_single(
        "tv_living_branch_rib",
        "living-branch-rib.glb",
        "panel",
        build_living_branch_rib,
        "arching living oak branches cradling the ceiling timber wall for General Store (11311)",
        4,
    ),
    _spec_single(
        "tv_archer_perch_kit",
        "archer-perch-kit.glb",
        "block",
        build_archer_perch_kit,
        "lashed plank arrow chest, quiver, spare longbow and watch rope for Archer's Post (11314)",
        5,
    ),
    _spec_single(
        "tv_archer_rope_corner",
        "archer-rope-corner.glb",
        "post",
        build_archer_rope_corner,
        "forked-branch stanchion with knotted safety rope and signal horn for Archer's Post (11314)",
        6,
    ),
    _spec_single(
        "tv_bearskin_rug",
        "bearskin-rug.glb",
        "block",
        build_bearskin_rug,
        "large bear-skin rug near the west entrance with closed mouth facing the door for Large Lovely Home (11315)",
        7,
    ),
    _spec_single(
        "tv_wall_furs",
        "wall-furs.glb",
        "panel",
        build_wall_furs,
        "decorative woodland animal furs hanging along the wooden walls for Large Lovely Home (11315)",
        8,
    ),
    _spec_single(
        "tv_leafy_window",
        "leafy-window.glb",
        "panel",
        build_leafy_window,
        "north timber window framed by living oak branches and leaves for Large Lovely Home (11315)",
        9,
    ),
    _spec_single(
        "tv_home_branch_brace",
        "home-branch-brace.glb",
        "panel",
        build_home_branch_brace,
        "living branch brace rising up the wooden corner wall for Large Lovely Home (11315)",
        10,
    ),
    _spec_single(
        "tv_backwall_branches",
        "backwall-branches.glb",
        "panel",
        build_backwall_branches,
        "living branches running up the back north wall holding the house for Home within the Trees (11317)",
        11,
    ),
    _spec_single(
        "tv_fur_bed",
        "fur-bed.glb",
        "block",
        build_fur_bed,
        "large fur-covered corner log bed with piled goose-down pillows for Home within the Trees (11317)",
        12,
    ),
    _spec_single(
        "tv_bow_quiver_stand",
        "bow-quiver-stand.glb",
        "post",
        build_bow_quiver_stand,
        "large recurved bow and quiver of colourful feathered arrows for Home within the Trees (11317)",
        13,
    ),
    _spec_multi(
        "tv_tree_brick_oven",
        "tree-brick-oven.glb",
        "block",
        build_tree_brick_oven,
        "large decayed red-to-blackened brick oven embedded in living tree trunk for Baker's Home (11318)",
        14,
    ),
    _spec_single(
        "tv_pastry_shelves",
        "pastry-shelves.glb",
        "panel",
        build_pastry_shelves,
        "branch-bracketed shelves displaying linen-wrapped pastries and loaves for Baker's Home (11318)",
        15,
    ),
    _spec_single(
        "tv_baker_table_chair",
        "baker-table-chair.glb",
        "block",
        build_baker_table_chair,
        "small rustic table and chair sitting beside the south door for Baker's Home (11318)",
        16,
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
