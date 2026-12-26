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

OUT_DIR = ROOT / "assets" / "house_parts" / "small_places_b4"
GENERATOR = "tools/house_lab/small_places_batch4.py"

OAK_DARK = srgb_hex("#4a3625")
OAK_MID = srgb_hex("#6e5137")
OAK_WARM = srgb_hex("#8f6a44")
OAK_PALE = srgb_hex("#b78f5c")
WALNUT_DARK = srgb_hex("#3f2a1d")
WALNUT_MID = srgb_hex("#5b3b27")
WOOD_GREY = srgb_hex("#6a6256")
BRICK_DARK = srgb_hex("#5b352c")
BRICK_MID = srgb_hex("#7a4638")
STONE_DARK = srgb_hex("#504f4b")
STONE_MID = srgb_hex("#73716b")
STONE_LIGHT = srgb_hex("#959187")
SLIT_VOID = srgb_hex("#1e1f22")
IRON_DARK = srgb_hex("#2d3137")
IRON_RUST = srgb_hex("#623b2c")
STEEL_WORN = srgb_hex("#798088")
BRASS_FINE = srgb_hex("#d1a648")
BRASS_DARK = srgb_hex("#947028")
PEWTER = srgb_hex("#8c9196")
GOLD_FISH = srgb_hex("#d6a336")
WOOL_GREY = srgb_hex("#626058")
WOOL_BROWN = srgb_hex("#5d4838")
WOOL_GREEN = srgb_hex("#365438")
QUILT_RED = srgb_hex("#7e3830")
QUILT_OCHRE = srgb_hex("#b5893f")
LINEN_CREAM = srgb_hex("#ddd3be")
PARCHMENT = srgb_hex("#d6c69e")
PAINT_SLATE = srgb_hex("#5c6368")
BONE_OLD = srgb_hex("#cbc0a6")
HORN_DARK = srgb_hex("#4d4338")
ROPE_TAN = srgb_hex("#b59c6c")
LEATHER_TAN = srgb_hex("#885f38")
GREEN_SIGN = srgb_hex("#284830")
WATER_BLUE = srgb_hex("#3f6982")
ASH_GREY = srgb_hex("#4a4844")
LANTERN_GLOW = srgb_hex("#ffbd52")
FIRE_GLOW = srgb_hex("#ff7a1f")
COAL_DARK = srgb_hex("#2d2622")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 10) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _cyl_xz(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 1.04, col * 0.86)


def _add_chain(mesh: WatertightMesh, pts: list[tuple[float, float, float]], rad: float, col: np.ndarray) -> None:
    for p0, p1 in pairwise(pts):
        _add_rod(mesh, p0, p1, rad, col, 6)


def _add_chair(mesh: WatertightMesh, cx: float, cz: float, y0: float, col_frame: np.ndarray, col_seat: np.ndarray, seat_h: float = 0.44, top_h: float = 0.90, w: float = 0.44, d: float = 0.42, back_z_sign: float = -1.0) -> None:
    hw, hd = w * 0.5, d * 0.5
    mesh.add_box(cx - hw, y0 + seat_h - 0.06, cz - hd, cx + hw, y0 + seat_h, cz + hd, col_seat)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = cx + sx * (hw - 0.04)
            lz = cz + sz * (hd - 0.04)
            leg_top = y0 + top_h if sz == back_z_sign else y0 + seat_h - 0.02
            mesh.add_box(lx - 0.032, y0, lz - 0.032, lx + 0.032, leg_top, lz + 0.032, col_frame)
    bz = cz + back_z_sign * (hd - 0.04)
    mesh.add_box(cx - hw + 0.022, y0 + top_h - 0.14, bz - 0.026, cx + hw - 0.022, y0 + top_h - 0.02, bz + 0.026, col_seat)
    mesh.add_box(cx - hw + 0.022, y0 + seat_h + 0.10, bz - 0.024, cx + hw - 0.022, y0 + seat_h + 0.20, bz + 0.024, col_frame)


def build_rohan_guard_bunks() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.68, 0.0, -0.96, 1.68, 0.04, 0.96, OAK_DARK)
    for cx, blanket_col in ((-0.92, WOOL_GREY), (0.92, WOOL_BROWN)):
        for sx in (-0.54, 0.54):
            for sz in (-0.84, 0.84):
                post_top = 0.78 if sz < 0.0 else 0.56
                mesh.add_box(cx + sx - 0.05, 0.02, sz - 0.05, cx + sx + 0.05, post_top, sz + 0.05, OAK_DARK)
        mesh.add_box(cx - 0.58, 0.24, -0.88, cx + 0.58, 0.36, 0.88, OAK_MID)
        mesh.add_box(cx - 0.56, 0.34, -0.86, cx + 0.56, 0.70, -0.78, OAK_DARK)
        mesh.add_box(cx - 0.50, 0.33, -0.80, cx + 0.50, 0.48, 0.80, LINEN_CREAM)
        mesh.add_box(cx - 0.52, 0.42, -0.28, cx + 0.52, 0.54, 0.82, blanket_col)
        mesh.add_box(cx - 0.38, 0.45, -0.72, cx + 0.38, 0.62, -0.38, LINEN_CREAM * 0.96)
    mesh.add_box(-0.34, 0.02, -0.44, 0.34, 0.42, 0.14, OAK_MID)
    mesh.add_box(-0.36, 0.40, -0.46, 0.36, 0.47, 0.16, OAK_WARM)
    mesh.add_box(-0.08, 0.34, 0.12, 0.08, 0.44, 0.18, IRON_DARK)
    return mesh


def build_rohan_watch_rack() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.70, 0.0, -0.24, 0.70, 0.06, 0.24, OAK_DARK)
    for sx in (-0.56, 0.56):
        mesh.add_box(sx - 0.05, 0.04, -0.14, sx + 0.05, 1.46, 0.08, OAK_DARK)
    mesh.add_box(-0.60, 0.56, -0.12, 0.60, 0.66, 0.06, OAK_MID)
    mesh.add_box(-0.60, 1.24, -0.12, 0.60, 1.34, 0.06, OAK_MID)
    for sx in (-0.36, -0.12, 0.12, 0.36):
        _cyl_xz(mesh, sx, 0.05, 0.04, 1.44, 0.024, OAK_WARM, 6)
        _cyl_xz(mesh, sx, 0.05, 1.40, 1.65, 0.040, STEEL_WORN, 6)
    shield = _ring_xz(0.0, 0.0, 0.25, 0.25, 10)
    mesh.add_extruded_xy([(x, 0.90 + z) for x, z in shield], 0.015, 0.135, IRON_RUST, IRON_DARK)
    mesh.add_extruded_xy([(x * 0.36, 0.90 + z * 0.36) for x, z in shield], 0.11, 0.18, IRON_DARK, STEEL_WORN)
    return mesh


def build_watchtower_arrow_slit() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.44, 0.02, -0.06, 0.44, 1.53, 0.06, SLIT_VOID)
    mesh.add_box(-0.46, 0.0, -0.04, 0.46, 0.16, 0.18, BRICK_MID)
    mesh.add_box(-0.46, 1.39, -0.04, 0.46, 1.55, 0.18, OAK_DARK)
    mesh.add_box(-0.45, 0.14, -0.03, -0.11, 1.41, 0.16, BRICK_DARK)
    mesh.add_box(0.11, 0.14, -0.03, 0.45, 1.41, 0.16, BRICK_DARK)
    mesh.add_box(-0.18, 0.19, 0.02, -0.09, 1.36, 0.12, STONE_MID)
    mesh.add_box(0.09, 0.19, 0.02, 0.18, 1.36, 0.12, STONE_MID)
    return mesh


def build_meeting_wall_beam() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.24, 0.0, -0.20, 0.24, 0.16, 0.20, OAK_MID)
    mesh.add_box(-0.18, 0.12, -0.188, 0.18, 4.35, 0.16, OAK_PALE, OAK_PALE * 1.05, OAK_WARM)
    for hy in (0.75, 1.85, 2.95, 3.85):
        mesh.add_box(-0.20, hy, -0.175, 0.20, hy + 0.08, 0.18, IRON_DARK)
    mesh.add_box(-0.24, 4.18, -0.20, 0.24, 4.33, 0.22, OAK_WARM)
    for dx, dz in ((-1.0, 0.0), (1.0, 0.0), (0.0, 1.0)):
        _add_rod(mesh, (dx * 0.12, 3.45, dz * 0.10), (dx * 0.54, 4.18, dz * 0.52), 0.056, OAK_WARM, 6)
    return mesh


def build_meeting_support_beam() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.24, 0.0, -0.24, 0.24, 0.16, 0.24, OAK_MID)
    mesh.add_box(-0.18, 0.12, -0.18, 0.18, 4.35, 0.18, OAK_PALE, OAK_PALE * 1.05, OAK_WARM)
    for hy in (0.75, 1.85, 2.95, 3.85):
        mesh.add_box(-0.20, hy, -0.20, 0.20, hy + 0.08, 0.20, IRON_DARK)
    mesh.add_box(-0.26, 4.18, -0.26, 0.26, 4.33, 0.26, OAK_WARM)
    for dx, dz in ((-1.0, 0.0), (1.0, 0.0), (0.0, -1.0), (0.0, 1.0)):
        _add_rod(mesh, (dx * 0.12, 3.45, dz * 0.12), (dx * 0.56, 4.18, dz * 0.56), 0.058, OAK_WARM, 6)
    return mesh


def build_meeting_wall_lantern() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    body.add_box(-0.08, 0.36, -0.05, 0.08, 0.72, 0.05, OAK_DARK)
    _add_rod(body, (0.0, 0.62, 0.02), (0.0, 0.62, 0.26), 0.026, IRON_DARK, 6)
    _add_rod(body, (0.0, 0.44, 0.03), (0.0, 0.62, 0.22), 0.020, IRON_DARK, 6)
    _add_rod(body, (0.0, 0.62, 0.24), (0.0, 0.42, 0.24), 0.018, IRON_DARK, 6)
    _cyl_xz(body, 0.0, 0.24, 0.36, 0.46, 0.11, IRON_DARK, 8)
    _cyl_xz(body, 0.0, 0.24, 0.0, 0.08, 0.10, IRON_DARK, 8)
    for angle in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
        px, pz = 0.088 * math.cos(angle), 0.24 + 0.088 * math.sin(angle)
        _add_rod(body, (px, 0.06, pz), (px, 0.38, pz), 0.016, IRON_DARK, 6)

    glow = WatertightMesh()
    _cyl_xz(glow, 0.0, 0.24, 0.07, 0.37, 0.072, LANTERN_GLOW, 8)

    body_mat = {"name": "sp4_meeting_lantern_body", "pbrMetallicRoughness": {"metallicFactor": 0.45, "roughnessFactor": 0.55}}
    glow_mat = {
        "name": "sp4_meeting_lantern_glow",
        "emissiveFactor": [1.0, 0.70, 0.25],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.28},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.0}},
    }
    return [(body, body_mat), (glow, glow_mat)], ["KHR_materials_emissive_strength"]


def build_meeting_thrown_chairs() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.86, 0.0, -0.66, 0.86, 0.03, 0.66, OAK_DARK * 0.92)
    _add_chair(mesh, -0.44, -0.14, 0.02, OAK_MID, OAK_WARM, seat_h=0.44, top_h=0.96, w=0.46, d=0.44)
    mesh.add_box(0.08, 0.02, -0.16, 0.66, 0.08, 0.34, OAK_WARM)
    mesh.add_box(0.10, 0.06, -0.14, 0.16, 0.50, 0.32, OAK_MID)
    for sz in (-0.12, 0.28):
        mesh.add_box(0.12, 0.048, sz, 0.64, 0.122, sz + 0.05, OAK_DARK)
        mesh.add_box(0.12, 0.42, sz, 0.52, 0.475, sz + 0.05, OAK_DARK)
    mesh.add_box(0.58, 0.04, -0.14, 0.68, 0.45, 0.32, OAK_WARM)
    return mesh


def build_closet_nailed_window() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.55, 0.0, -0.06, 0.55, 0.12, 0.16, OAK_DARK)
    mesh.add_box(-0.55, 0.93, -0.05, 0.55, 1.05, 0.15, OAK_DARK)
    mesh.add_box(-0.535, 0.10, -0.04, -0.43, 0.95, 0.135, OAK_MID)
    mesh.add_box(0.43, 0.10, -0.04, 0.535, 0.95, 0.135, OAK_MID)
    mesh.add_box(-0.46, 0.08, 0.02, 0.46, 0.97, 0.07, PAINT_SLATE)
    mesh.add_box(-0.03, 0.095, 0.06, 0.03, 0.955, 0.096, OAK_DARK)
    mesh.add_box(-0.45, 0.49, 0.05, 0.45, 0.55, 0.112, OAK_DARK)
    _add_rod(mesh, (-0.52, 0.18, 0.12), (0.52, 0.86, 0.12), 0.052, OAK_PALE, 6)
    _add_rod(mesh, (-0.52, 0.86, 0.135), (0.52, 0.18, 0.135), 0.052, OAK_WARM, 6)
    for nx, ny in ((-0.46, 0.22), (0.46, 0.82), (-0.46, 0.82), (0.46, 0.22)):
        mesh.add_box(nx - 0.022, ny - 0.022, 0.13, nx + 0.022, ny + 0.022, 0.16, IRON_DARK)
    return mesh


def build_closet_rohan_maps() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.08, 0.0, -0.30, 1.08, 0.04, 0.30, OAK_DARK)
    for sx in (-0.96, 0.96):
        for sz in (-0.22, 0.22):
            mesh.add_box(sx - 0.05, 0.02, sz - 0.05, sx + 0.05, 0.82, sz + 0.05, OAK_DARK)
    mesh.add_box(-1.10, 0.78, -0.31, 1.10, 0.86, 0.31, OAK_MID)
    mesh.add_box(-0.76, 0.84, -0.22, 0.32, 0.88, 0.22, PARCHMENT)
    mesh.add_box(-0.62, 0.86, -0.14, -0.18, 0.90, 0.12, WOOL_GREEN)
    mesh.add_box(-0.08, 0.86, -0.08, 0.22, 0.90, 0.14, BRICK_MID)
    for wx, wz in ((-0.70, -0.16), (0.26, 0.16)):
        _cyl_xz(mesh, wx, wz, 0.86, 0.93, 0.048, STONE_MID, 8)
    _add_rod(mesh, (0.48, 0.895, -0.22), (0.56, 0.895, 0.24), 0.055, LINEN_CREAM, 8)
    _add_rod(mesh, (0.64, 0.890, -0.20), (0.72, 0.890, 0.22), 0.052, PARCHMENT, 8)
    mesh.add_box(-0.98, 0.84, -0.26, -0.82, 1.35, -0.18, OAK_DARK)
    _add_rod(mesh, (-0.90, 0.92, -0.20), (-0.84, 1.32, -0.14), 0.048, PARCHMENT, 8)
    return mesh


def build_closet_wooden_chest() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.60, 0.0, -0.32, 0.60, 0.50, 0.32, OAK_MID)
    mesh.add_box(-0.62, 0.48, -0.33, 0.62, 0.64, 0.33, OAK_WARM)
    mesh.add_box(-0.48, 0.61, -0.24, 0.48, 0.72, 0.24, OAK_WARM * 1.04)
    for sx in (-0.46, 0.46):
        mesh.add_box(sx - 0.035, 0.02, -0.345, sx + 0.035, 0.655, 0.345, IRON_DARK)
    mesh.add_box(-0.08, 0.36, 0.31, 0.08, 0.54, 0.36, IRON_DARK)
    return mesh


def build_forsaken_huge_lantern() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    _cyl_xz(body, 0.0, 0.0, 1.35, 1.45, 0.14, IRON_DARK, 10)
    _cyl_xz(body, 0.0, 0.0, 0.82, 1.37, 0.045, IRON_DARK, 8)
    _cyl_xz(body, 0.0, 0.0, 0.74, 0.86, 0.44, IRON_DARK, 8)
    _cyl_xz(body, 0.0, 0.0, 0.0, 0.12, 0.40, IRON_DARK, 8)
    for angle in (0.0, math.pi / 4, math.pi / 2, 3 * math.pi / 4, math.pi, 5 * math.pi / 4, 3 * math.pi / 2, 7 * math.pi / 4):
        px, pz = 0.48 * math.cos(angle), 0.48 * math.sin(angle)
        _add_rod(body, (px, 0.08, pz), (px, 0.78, pz), 0.030, IRON_DARK, 6)
        _add_rod(body, (0.0, 0.90, 0.0), (px, 0.78, pz), 0.024, IRON_RUST, 6)
    _cyl_xz(body, 0.0, 0.0, 0.66, 0.76, 0.54, IRON_RUST, 8)
    _cyl_xz(body, 0.0, 0.0, 0.06, 0.17, 0.54, IRON_RUST, 8)

    glow = WatertightMesh()
    _cyl_xz(glow, 0.0, 0.0, 0.14, 0.68, 0.36, LANTERN_GLOW, 8)

    body_mat = {"name": "sp4_forsaken_lantern_body", "pbrMetallicRoughness": {"metallicFactor": 0.45, "roughnessFactor": 0.58}}
    glow_mat = {
        "name": "sp4_forsaken_lantern_glow",
        "emissiveFactor": [1.0, 0.68, 0.22],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.25},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.4}},
    }
    return [(body, body_mat), (glow, glow_mat)], ["KHR_materials_emissive_strength"]


def build_forsaken_long_table() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.65, 0.0, -0.84, 1.65, 0.03, 0.84, OAK_DARK * 0.92)
    for sx in (-1.34, 1.34):
        mesh.add_box(sx - 0.08, 0.02, -0.44, sx + 0.08, 0.76, 0.44, OAK_DARK)
    mesh.add_box(-1.39, 0.22, -0.07, 1.39, 0.32, 0.07, OAK_DARK)
    mesh.add_box(-1.62, 0.74, -0.50, 1.62, 0.82, 0.50, OAK_MID, OAK_WARM, OAK_DARK)
    for cx in (-1.04, 0.0, 1.04):
        _add_chair(mesh, cx, -0.62, 0.02, OAK_DARK, OAK_MID, seat_h=0.45, top_h=0.96, w=0.44, d=0.40, back_z_sign=-1.0)
        _add_chair(mesh, cx, 0.62, 0.02, OAK_DARK, OAK_MID, seat_h=0.45, top_h=0.96, w=0.44, d=0.40, back_z_sign=1.0)
    for mx, mz in ((-0.82, -0.18), (0.34, 0.16), (0.98, -0.12)):
        _cyl_xz(mesh, mx, mz, 0.80, 0.94, 0.055, PEWTER, 8)
    return mesh


def build_forsaken_hunting_trophy() -> WatertightMesh:
    mesh = WatertightMesh()
    plaque = [(-0.42, 0.0), (0.42, 0.0), (0.50, 0.42), (0.40, 1.00), (0.0, 1.15), (-0.40, 1.00), (-0.50, 0.42)]
    mesh.add_extruded_xy(plaque, -0.06, 0.08, OAK_DARK, OAK_MID)
    mesh.add_box(-0.18, 0.34, 0.05, 0.18, 0.72, 0.30, BONE_OLD)
    mesh.add_box(-0.11, 0.24, 0.26, 0.11, 0.48, 0.44, BONE_OLD * 0.94)
    for sx in (-1.0, 1.0):
        _add_rod(mesh, (sx * 0.12, 0.64, 0.20), (sx * 0.34, 0.82, 0.28), 0.044, HORN_DARK, 8)
        _add_rod(mesh, (sx * 0.32, 0.80, 0.28), (sx * 0.48, 1.02, 0.32), 0.030, HORN_DARK, 8)
        _add_rod(mesh, (sx * 0.28, 0.76, 0.26), (sx * 0.42, 0.72, 0.38), 0.022, HORN_DARK, 6)
    return mesh


def build_shire_stone_fireplace() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    body = WatertightMesh()
    body.add_box(-1.20, 0.0, -0.58, 1.20, 0.14, 0.58, STONE_DARK)
    body.add_box(-1.14, 0.10, -0.56, 1.14, 1.54, -0.18, STONE_MID)
    body.add_box(-1.11, 0.12, -0.22, -0.56, 1.56, 0.38, STONE_MID)
    body.add_box(0.56, 0.12, -0.22, 1.11, 1.56, 0.38, STONE_MID)
    body.add_box(-0.62, 1.18, -0.20, 0.62, 1.58, 0.36, STONE_DARK)
    body.add_box(-1.22, 1.52, -0.54, 1.22, 1.66, 0.48, OAK_MID, OAK_WARM, OAK_DARK)
    body.add_box(-0.82, 1.62, -0.52, 0.82, 2.35, -0.02, STONE_LIGHT)
    body.add_box(-0.60, 0.10, 0.28, 0.60, 0.28, 0.36, IRON_DARK)
    _add_rod(body, (-0.38, 0.22, 0.02), (0.34, 0.26, 0.08), 0.075, COAL_DARK, 8)
    _add_rod(body, (-0.32, 0.24, 0.14), (0.30, 0.20, -0.04), 0.070, COAL_DARK, 8)

    glow = WatertightMesh()
    glow.add_box(-0.34, 0.24, -0.06, 0.34, 0.58, 0.18, FIRE_GLOW)
    glow.add_box(-0.18, 0.52, 0.0, 0.18, 0.82, 0.12, LANTERN_GLOW)

    body_mat = {"name": "sp4_shire_hearth_body", "pbrMetallicRoughness": {"metallicFactor": 0.08, "roughnessFactor": 0.88}}
    glow_mat = {
        "name": "sp4_shire_hearth_glow",
        "emissiveFactor": [1.0, 0.50, 0.12],
        "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.22},
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 3.2}},
    }
    return [(body, body_mat), (glow, glow_mat)], ["KHR_materials_emissive_strength"]


def _build_bar_base(
    mesh: WatertightMesh,
    width: float,
    depth: float,
    body_col: np.ndarray,
    top_col: np.ndarray,
    add_kegs: bool = True,
) -> None:
    hw, hd = width * 0.5, depth * 0.5
    mesh.add_box(-hw, 0.0, -hd, hw, 0.06, hd, OAK_DARK)
    mesh.add_box(-hw + 0.06, 0.05, -0.04, hw - 0.06, 0.66, hd - 0.05, body_col)
    for px in np.linspace(-hw + 0.40, hw - 0.40, 4):
        mesh.add_box(float(px) - 0.24, 0.14, hd - 0.08, float(px) + 0.24, 0.58, hd - 0.01, top_col)
    mesh.add_box(-hw, 0.64, -0.10, hw, 0.72, hd + 0.04, top_col)
    if add_kegs:
        for cx in np.linspace(-hw + 0.52, hw - 0.52, max(2, int(width // 1.3))):
            _cyl_xz(mesh, float(cx), -hd * 0.56, 0.04, 0.44, 0.19, OAK_MID, 10)
            _cyl_xz(mesh, float(cx), -hd * 0.56, 0.14, 0.19, 0.202, IRON_DARK, 10)
            _cyl_xz(mesh, float(cx), -hd * 0.56, 0.32, 0.37, 0.202, IRON_DARK, 10)


def build_green_dragon_bar() -> WatertightMesh:
    mesh = WatertightMesh()
    _build_bar_base(mesh, 4.20, 1.08, WALNUT_DARK, WALNUT_MID)
    for mx in (-1.58, -1.22, -0.86, 1.02, 1.38, 1.68):
        _cyl_xz(mesh, mx, 0.16, 0.70, 0.82, 0.052, PEWTER, 8)
    mesh.add_box(-0.30, 0.70, 0.06, 0.30, 0.76, 0.26, OAK_DARK)
    mesh.add_box(-0.24, 0.74, 0.11, 0.24, 1.06, 0.19, GREEN_SIGN)
    mesh.add_box(-0.27, 1.04, 0.09, 0.27, 1.10, 0.21, OAK_WARM)
    mesh.add_box(-0.15, 0.84, 0.17, 0.15, 0.98, 0.21, GOLD_FISH)
    return mesh


def build_green_dragon_clock() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.44, 0.0, -0.29, 0.44, 0.54, 0.29, WALNUT_DARK)
    mesh.add_box(-0.34, 0.52, -0.24, 0.34, 1.72, 0.24, WALNUT_MID)
    mesh.add_box(-0.22, 0.68, 0.20, 0.22, 1.56, 0.26, PAINT_SLATE)
    _cyl_xz(mesh, 0.0, 0.25, 0.78, 0.94, 0.09, BRASS_FINE, 10)
    _add_rod(mesh, (0.0, 0.90, 0.25), (0.0, 1.52, 0.25), 0.020, BRASS_DARK, 6)
    mesh.add_box(-0.40, 1.70, -0.27, 0.40, 2.28, 0.27, WALNUT_DARK)
    mesh.add_box(-0.28, 1.76, 0.22, 0.28, 2.20, 0.29, LINEN_CREAM)
    _add_rod(mesh, (0.0, 1.98, 0.28), (0.0, 2.15, 0.285), 0.018, IRON_DARK, 6)
    _add_rod(mesh, (0.0, 1.98, 0.28), (0.14, 1.98, 0.285), 0.018, IRON_DARK, 6)
    mesh.add_box(-0.42, 2.26, -0.28, 0.42, 2.38, 0.28, WALNUT_MID)
    _cyl_xz(mesh, 0.0, 0.0, 2.34, 2.45, 0.14, BRASS_FINE, 8)
    return mesh


def _add_hobbit_chair(mesh: WatertightMesh, cx: float, cz: float, back_axis: str, back_sign: float) -> None:
    half = 0.17
    mesh.add_box(cx - half, 0.26, cz - half, cx + half, 0.30, cz + half, OAK_MID)
    inset = half - 0.036
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = cx + sx * inset
            lz = cz + sz * inset
            is_back = (back_axis == "x" and sx == back_sign) or (back_axis == "z" and sz == back_sign)
            top = 0.64 if is_back else 0.28
            mesh.add_box(lx - 0.022, 0.02, lz - 0.022, lx + 0.022, top, lz + 0.022, OAK_DARK)
    if back_axis == "x":
        bx = cx + back_sign * inset
        mesh.add_box(bx - 0.014, 0.52, cz - inset + 0.01, bx + 0.014, 0.62, cz + inset - 0.01, OAK_WARM)
        mesh.add_box(bx - 0.012, 0.36, cz - inset + 0.01, bx + 0.012, 0.45, cz + inset - 0.01, OAK_MID)
    else:
        bz = cz + back_sign * inset
        mesh.add_box(cx - inset + 0.01, 0.52, bz - 0.014, cx + inset - 0.01, 0.62, bz + 0.014, OAK_WARM)
        mesh.add_box(cx - inset + 0.01, 0.36, bz - 0.012, cx + inset - 0.01, 0.45, bz + 0.012, OAK_MID)


def build_shire_tavern_table() -> WatertightMesh:
    mesh = WatertightMesh()
    _cyl_xz(mesh, 0.0, 0.0, 0.0, 0.03, 0.94, OAK_DARK * 0.92, 14)
    _cyl_xz(mesh, 0.0, 0.0, 0.02, 0.48, 0.15, OAK_DARK, 10)
    _cyl_xz(mesh, 0.0, 0.0, 0.46, 0.52, 0.54, OAK_WARM, 14)
    _add_hobbit_chair(mesh, 0.66, 0.0, "x", 1.0)
    _add_hobbit_chair(mesh, -0.66, 0.0, "x", -1.0)
    _add_hobbit_chair(mesh, 0.0, 0.66, "z", 1.0)
    _add_hobbit_chair(mesh, 0.0, -0.66, "z", -1.0)
    for mx, mz in ((-0.22, 0.14), (0.24, -0.12), (0.06, 0.26), (-0.14, -0.22)):
        _cyl_xz(mesh, mx, mz, 0.50, 0.60, 0.046, PEWTER, 8)
    return mesh


def build_ivy_bush_bar() -> WatertightMesh:
    mesh = WatertightMesh()
    _build_bar_base(mesh, 4.20, 1.08, OAK_MID, OAK_WARM)
    for mx in (-1.50, -1.14, 1.06, 1.42):
        _cyl_xz(mesh, mx, 0.16, 0.70, 0.82, 0.050, PEWTER, 8)
    _cyl_xz(mesh, 0.60, 0.14, 0.70, 0.98, 0.14, LINEN_CREAM, 10)
    mesh.add_box(-0.28, 0.24, 0.40, 0.28, 0.54, 0.58, GREEN_SIGN)
    mesh.add_box(-0.21, 0.30, 0.55, 0.21, 0.48, 0.60, PARCHMENT)
    return mesh


def build_free_peoples_board() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.92, 0.0, -0.06, 0.92, 1.26, 0.06, OAK_DARK)
    mesh.add_box(-0.82, 0.10, 0.04, 0.82, 1.16, 0.09, WOOL_BROWN)
    mesh.add_box(-0.94, 1.22, -0.05, 0.94, 1.42, 0.12, OAK_MID)
    for nx, ny, nw, nh in (
        (-0.56, 0.72, 0.36, 0.34),
        (-0.08, 0.66, 0.42, 0.38),
        (0.46, 0.70, 0.38, 0.32),
        (-0.42, 0.24, 0.40, 0.32),
        (0.24, 0.20, 0.46, 0.36),
    ):
        mesh.add_box(nx - nw * 0.5, ny, 0.075, nx + nw * 0.5, ny + nh, 0.115, PARCHMENT)
    return mesh


def build_floating_log_bed_pipe() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.88, 0.0, -0.56, 0.88, 0.03, 0.56, WOOL_BROWN)
    mesh.add_box(-0.84, 0.02, -0.50, 0.22, 0.26, 0.50, OAK_MID)
    mesh.add_box(-0.86, 0.22, -0.52, -0.76, 0.64, 0.52, OAK_DARK)
    mesh.add_box(0.16, 0.22, -0.52, 0.26, 0.48, 0.52, OAK_DARK)
    mesh.add_box(-0.78, 0.24, -0.46, 0.18, 0.34, 0.46, LINEN_CREAM)
    mesh.add_box(-0.44, 0.31, -0.48, 0.20, 0.42, 0.48, QUILT_RED)
    mesh.add_box(-0.74, 0.32, -0.34, -0.42, 0.46, 0.34, LINEN_CREAM * 0.96)
    _cyl_xz(mesh, 0.58, 0.08, 0.02, 0.30, 0.12, OAK_DARK, 8)
    _cyl_xz(mesh, 0.58, 0.08, 0.28, 0.32, 0.22, OAK_WARM, 10)
    _add_rod(mesh, (0.46, 0.34, 0.08), (0.68, 0.36, 0.06), 0.018, WALNUT_DARK, 6)
    _cyl_xz(mesh, 0.70, 0.06, 0.31, 0.42, 0.036, WALNUT_MID, 8)
    _cyl_xz(mesh, 0.52, -0.04, 0.31, 0.40, 0.062, LEATHER_TAN, 8)
    return mesh


def build_floating_log_bar() -> WatertightMesh:
    mesh = WatertightMesh()
    _build_bar_base(mesh, 3.00, 1.00, OAK_DARK, OAK_WARM)
    for cx, hgt in ((-0.92, 0.96), (-0.56, 0.90), (0.64, 0.86), (0.98, 0.84)):
        _cyl_xz(mesh, cx, 0.16, 0.70, hgt, 0.068, PEWTER if cx < 0.0 else BRASS_DARK, 8)
    return mesh


def build_floating_log_sign() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.64, 0.06, -0.06, 0.64, 0.80, 0.05, OAK_DARK)
    mesh.add_box(-0.56, 0.14, 0.03, 0.56, 0.72, 0.10, WATER_BLUE)
    _add_rod(mesh, (-0.42, 0.44, 0.09), (0.42, 0.44, 0.09), 0.10, OAK_WARM, 10)
    mesh.add_box(-0.48, 0.24, 0.08, 0.48, 0.34, 0.125, LINEN_CREAM)
    for sx in (-0.36, 0.36):
        mesh.add_box(sx - 0.04, 0.0, -0.05, sx + 0.04, 0.86, 0.16, IRON_DARK)
    return mesh


def build_golden_perch_bar() -> WatertightMesh:
    mesh = WatertightMesh()
    _build_bar_base(mesh, 4.40, 1.08, WALNUT_MID, OAK_PALE, add_kegs=False)
    for cx in (-1.60, -0.54, 0.54, 1.60):
        _cyl_xz(mesh, cx, -0.32, 0.04, 0.46, 0.19, OAK_MID, 10)
        _cyl_xz(mesh, cx, -0.32, 0.14, 0.19, 0.202, BRASS_FINE, 10)
        _cyl_xz(mesh, cx, -0.32, 0.32, 0.37, 0.202, BRASS_FINE, 10)
    for cx in (-1.60, 1.60):
        mesh.add_box(cx - 0.14, 0.42, -0.46, cx + 0.14, 0.49, -0.18, OAK_DARK)
        _cyl_xz(mesh, cx, -0.32, 0.44, 0.86, 0.175, OAK_MID, 10)
        _cyl_xz(mesh, cx, -0.32, 0.54, 0.59, 0.187, BRASS_FINE, 10)
        _cyl_xz(mesh, cx, -0.32, 0.72, 0.77, 0.187, BRASS_FINE, 10)
    for mx in (-1.10, -0.82, 0.82, 1.10):
        _cyl_xz(mesh, mx, 0.16, 0.70, 0.84, 0.056, BRASS_FINE, 8)
    _cyl_xz(mesh, 0.0, 0.16, 0.70, 0.92, 0.095, BRASS_DARK, 8)
    return mesh


def build_golden_perch_sign() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.65, 0.0, -0.06, 0.65, 0.92, 0.06, GREEN_SIGN)
    mesh.add_box(-0.56, 0.10, 0.04, 0.56, 0.82, 0.095, OAK_DARK)
    mesh.add_box(-0.34, 0.34, 0.08, 0.22, 0.58, 0.14, GOLD_FISH)
    _add_rod(mesh, (0.18, 0.46, 0.11), (0.42, 0.62, 0.11), 0.055, GOLD_FISH, 6)
    _add_rod(mesh, (0.18, 0.46, 0.11), (0.42, 0.30, 0.11), 0.055, GOLD_FISH, 6)
    return mesh


def build_golden_perch_cask_stack() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.82, 0.0, -0.58, 0.82, 0.08, 0.58, OAK_DARK)
    for cx, y0 in ((-0.42, 0.06), (0.42, 0.06), (0.0, 0.64)):
        _cyl_xz(mesh, cx, -0.02, y0, y0 + 0.60, 0.38, OAK_MID, 12)
        _cyl_xz(mesh, cx, -0.02, y0 + 0.12, y0 + 0.18, 0.398, BRASS_FINE, 12)
        _cyl_xz(mesh, cx, -0.02, y0 + 0.44, y0 + 0.50, 0.398, BRASS_FINE, 12)
        _add_rod(mesh, (cx, y0 + 0.30, 0.34), (cx, y0 + 0.28, 0.52), 0.040, WALNUT_DARK, 6)
    _add_rod(mesh, (-0.18, 0.90, 0.36), (0.18, 0.94, 0.36), 0.036, OAK_WARM, 6)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "single", builder, what, item_no)


def _spec_multi(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "multi", builder, what, item_no)


SPECS = (
    _spec_single("sp4_rohan_guard_bunks", "rohan-guard-bunks.glb", "block", build_rohan_guard_bunks, "two sparse soldiers' beds with wool blankets and foot chest for Inside the Watchtower (96168)", 1),
    _spec_single("sp4_rohan_watch_rack", "rohan-watch-rack.glb", "block", build_rohan_watch_rack, "crude iron-banded spear and shield rack for Inside the Watchtower (96168)", 2),
    _spec_single("sp4_watchtower_arrow_slit", "watchtower-arrow-slit.glb", "panel", build_watchtower_arrow_slit, "splayed dark-brick arrow slit embrasure for Top Floor of the Watchtower (96169)", 3),
    _spec_single("sp4_meeting_wall_beam", "meeting-wall-beam.glb", "post", build_meeting_wall_beam, "wall-hugging pale-timber vertical support beam with knee braces for Meeting Room (96170)", 4),
    _spec_single("sp4_meeting_support_beam", "meeting-support-beam.glb", "post", build_meeting_support_beam, "younger pale-timber vertical support beam with knee braces for Meeting Room (96170)", 5),
    _spec_multi("sp4_meeting_wall_lantern", "meeting-wall-lantern.glb", "panel", build_meeting_wall_lantern, "iron wall-bracket lantern with warm amber flame for Meeting Room (96170)", 6),
    _spec_single("sp4_meeting_thrown_chairs", "meeting-thrown-chairs.glb", "block", build_meeting_thrown_chairs, "standing and overturned timber chairs left in haste for Meeting Room (96170)", 7),
    _spec_single("sp4_closet_nailed_window", "closet-nailed-window.glb", "panel", build_closet_nailed_window, "painted-over small casement window nailed shut with crossed boards for Storage Closet (96171)", 8),
    _spec_single("sp4_closet_rohan_maps", "closet-rohan-maps.glb", "block", build_closet_rohan_maps, "narrow map table laid with maps of Rohan and scroll tubes for Storage Closet (96171)", 9),
    _spec_single("sp4_closet_wooden_chest", "closet-wooden-chest.glb", "block", build_closet_wooden_chest, "simple neat wooden storage chest for Storage Closet (96171)", 10),
    _spec_multi("sp4_forsaken_huge_lantern", "forsaken-huge-lantern.glb", "panel", build_forsaken_huge_lantern, "huge wrought-iron ceiling tavern lantern for Forsaken Inn (117057)", 11),
    _spec_single("sp4_forsaken_long_table", "forsaken-long-table.glb", "block", build_forsaken_long_table, "long weathered tavern table with six wooden chairs for Forsaken Inn (117057)", 12),
    _spec_single("sp4_forsaken_hunting_trophy", "forsaken-hunting-trophy.glb", "panel", build_forsaken_hunting_trophy, "mounted horned hunting trophy of a long-forgotten creature for Forsaken Inn (117057)", 13),
    _spec_multi("sp4_shire_stone_fireplace", "shire-stone-fireplace.glb", "block", build_shire_stone_fireplace, "broad Shire stone fireplace with roaring fire for The Green Dragon (2482) and The Ivy Bush Inn (2480)", 14),
    _spec_single("sp4_green_dragon_bar", "green-dragon-bar.glb", "block", build_green_dragon_bar, "old dark-oak tavern bar with tankards and upright bar sign for The Green Dragon (2482)", 15),
    _spec_single("sp4_green_dragon_clock", "green-dragon-clock.glb", "post", build_green_dragon_clock, "huge carved walnut standing clock for The Green Dragon (2482)", 16),
    _spec_single("sp4_shire_tavern_table", "shire-tavern-table.glb", "block", build_shire_tavern_table, "round hobbit tavern table with four low chairs and beer mugs for Shire inns (2482, 2480, 2664, 17708)", 17),
    _spec_single("sp4_ivy_bush_bar", "ivy-bush-bar.glb", "block", build_ivy_bush_bar, "polished oak Shire bar with nailed front sign for The Ivy Bush Inn (2480)", 18),
    _spec_single("sp4_free_peoples_board", "free-peoples-board.glb", "panel", build_free_peoples_board, "large framed bulletin board of the Free Peoples for The Ivy Bush Inn (2480)", 19),
    _spec_single("sp4_floating_log_bed_pipe", "floating-log-bed-pipe.glb", "block", build_floating_log_bed_pipe, "small cozy bed beside a stool with a Shire pipe for The Floating Log (2664)", 20),
    _spec_single("sp4_floating_log_bar", "floating-log-bar.glb", "block", build_floating_log_bar, "compact village inn bar with mixing vessels for The Floating Log (2664)", 21),
    _spec_single("sp4_floating_log_sign", "floating-log-sign.glb", "panel", build_floating_log_sign, "carved wooden floating log wall signboard for The Floating Log (2664)", 22),
    _spec_single("sp4_golden_perch_bar", "golden-perch-bar.glb", "block", build_golden_perch_bar, "East Farthing inn bar with brass-hooped casks and tankards for The Golden Perch (17708)", 23),
    _spec_single("sp4_golden_perch_sign", "golden-perch-sign.glb", "panel", build_golden_perch_sign, "green-framed oak wall sign showing a golden perch for The Golden Perch (17708)", 24),
    _spec_single("sp4_golden_perch_cask_stack", "golden-perch-cask-stack.glb", "block", build_golden_perch_cask_stack, "pyramid stack of three brass-hooped East Farthing beer casks for The Golden Perch (17708)", 25),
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
