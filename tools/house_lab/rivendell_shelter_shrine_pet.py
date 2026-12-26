from __future__ import annotations

import argparse
import json
import math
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

OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_shelter_shrine_pet"
GENERATOR = "tools/house_lab/rivendell_shelter_shrine_pet.py"

ASH_WOOD = srgb_hex("#b2946d")
ASH_DARK = srgb_hex("#765c3e")
CLAY_WITHE = srgb_hex("#b8a586")
CLAY_WITHE_LIGHT = srgb_hex("#cfc0a4")
SILK_IVORY = srgb_hex("#ece8de")
SILK_PALE = srgb_hex("#d9d6cc")
SILK_SILVER = srgb_hex("#c7ccd0")
SILK_SASH_SAGE = srgb_hex("#8da08e")
SILK_SASH_CREAM = srgb_hex("#e0d8c4")
SILK_SASH_GOLD = srgb_hex("#c9ab65")
RUSH_GOLD = srgb_hex("#bfa05a")
RUSH_LIGHT = srgb_hex("#d5ba76")
LINEN_CREAM = srgb_hex("#dfd8c7")
LINEN_WARM = srgb_hex("#c8bba0")
LINEN_OCHRE = srgb_hex("#b89c70")
BLANKET_SAGE = srgb_hex("#5a705b")
BLANKET_SLATE = srgb_hex("#4b5f6b")
LEATHER_BROWN = srgb_hex("#69462d")
CRATE_OAK = srgb_hex("#8e6b43")
IRON_DARK = srgb_hex("#3c3f44")
ROPE_HEMP = srgb_hex("#a88e5f")
BEECH_DARK = srgb_hex("#4f3826")
BEECH_BARK = srgb_hex("#6a4e36")
BEECH_LIGHT = srgb_hex("#8d6944")
BRONZE = srgb_hex("#9c7840")
TAP_FOREST = srgb_hex("#233627")
TAP_CRIMSON = srgb_hex("#7e2d29")
TAP_GOLD = srgb_hex("#c99d43")
EARTH_BARREN = srgb_hex("#6e533b")
MEADOW_GREEN = srgb_hex("#3f7b40")
FLOWER_ROSE = srgb_hex("#c95b6e")
FLOWER_GOLD = srgb_hex("#e0c24b")
FLOWER_VIOLET = srgb_hex("#7c5aa8")
ROBE_EMERALD = srgb_hex("#24683b")
ROBE_BRIGHT = srgb_hex("#35864c")
SKIN_WARM = srgb_hex("#dfb795")
SUN_GOLD = srgb_hex("#e5b546")
SUN_BRIGHT = srgb_hex("#f5d770")
APPLE_RED = srgb_hex("#b6362d")
APPLE_GOLD = srgb_hex("#cc9135")
PLUM_PURPLE = srgb_hex("#5a2f63")
CRYSTAL_GOLD = srgb_hex("#f7e5a8")
CRYSTAL_CORE = srgb_hex("#fff6d6")
AWNING_SAGE = srgb_hex("#6a856b")
STONE_PALE = srgb_hex("#c9c6bd")
STONE_TRIM = srgb_hex("#aba79d")
WATER_SLATE = srgb_hex("#4b7f96")


def build_silk_pavilion_drape() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-2.72, 0.0, 2.72):
        mesh.add_box(px - 0.08, 0.0, -0.12, px + 0.08, 0.14, 0.12, ASH_DARK, ASH_WOOD, ASH_DARK)
        mesh.add_box(px - 0.055, 0.12, -0.075, px + 0.055, 2.74, 0.075, ASH_WOOD)
        mesh.add_box(px - 0.08, 2.66, -0.108, px + 0.08, 2.76, 0.108, ASH_DARK)
    mesh.add_box(-2.74, 0.015, -0.09, 2.74, 0.115, 0.09, ASH_DARK, ASH_WOOD, ASH_DARK)
    mesh.add_box(-2.75, 2.65, -0.115, 2.75, 2.735, 0.115, ASH_WOOD)
    mesh.add_box(-2.78, 2.72, -0.096, 2.78, 2.94, 0.096, CLAY_WITHE, CLAY_WITHE_LIGHT, ASH_DARK)
    mesh.add_box(-2.80, 2.92, -0.14, 2.80, 3.00, 0.14, ASH_DARK, CLAY_WITHE_LIGHT, ASH_DARK)
    for k in range(11):
        wx = -2.40 + k * 0.48
        y0 = 2.76 if k % 2 == 0 else 2.83
        mesh.add_box(wx - 0.14, y0, 0.095, wx + 0.14, y0 + 0.045, 0.125, ASH_DARK)
    for bx0, bx1 in ((-2.62, -0.09), (0.09, 2.62)):
        mesh.add_box(bx0, 0.09, -0.055, bx1, 2.69, 0.035, SILK_SILVER)
        pleat_count = 9
        step = (bx1 - bx0) / float(pleat_count)
        for idx in range(pleat_count):
            sx0 = bx0 + idx * step + 0.012
            sx1 = bx0 + (idx + 1) * step - 0.012
            z1 = 0.102 if idx % 2 == 0 else 0.072
            col = SILK_IVORY if idx % 2 == 0 else SILK_PALE
            mesh.add_box(sx0, 0.095, 0.025, sx1, 2.685, z1, col, SILK_IVORY, SILK_SILVER)
        mesh.add_box(bx0 + 0.02, 0.96, 0.05, bx1 - 0.02, 1.12, 0.126, SILK_SASH_SAGE)
        mesh.add_box(bx0 + 0.01, 2.38, 0.04, bx1 - 0.01, 2.62, 0.132, SILK_SASH_CREAM)
        for tx in (bx0 + 0.06, bx1 - 0.06):
            mesh.add_box(tx - 0.05, 0.88, -0.065, tx + 0.05, 1.20, 0.138, SILK_SASH_GOLD)
    return mesh


def build_refugee_pallet() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.50 - 0.05, 0.0, -1.05, sx * 0.50 + 0.05, 0.10, 1.05, ASH_DARK, ASH_WOOD, ASH_DARK)
    for k in range(7):
        sz = -0.90 + k * 0.30
        mesh.add_box(-0.52, 0.085, sz - 0.08, 0.52, 0.145, sz + 0.08, ASH_WOOD)
    mesh.add_box(-0.49, 0.135, -0.985, 0.49, 0.285, 0.985, RUSH_GOLD, RUSH_LIGHT, ASH_DARK)
    for k in range(3):
        rz = -0.44 + k * 0.22
        mesh.add_box(-0.46, 0.275, rz - 0.06, 0.46, 0.302, rz + 0.06, RUSH_LIGHT)
    mesh.add_box(-0.44, 0.27, -0.92, 0.44, 0.42, -0.52, LINEN_CREAM, SILK_IVORY, LINEN_WARM)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.445 - 0.025, 0.285, -0.88, sx * 0.445 + 0.025, 0.405, -0.56, LINEN_WARM)
    mesh.add_box(-0.51, 0.26, 0.04, 0.51, 0.37, 0.98, BLANKET_SAGE)
    mesh.add_box(-0.47, 0.355, 0.12, 0.47, 0.405, 0.54, BLANKET_SLATE)
    for sx in (-1.0, 1.0):
        lx = sx * 0.26
        mesh.add_box(lx - 0.038, 0.25, 0.10, lx + 0.038, 0.415, 0.996, LEATHER_BROWN)
    return mesh


def build_refugee_bundles() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.91, 0.0, -0.62, 0.04, 0.60, 0.38, CRATE_OAK, ASH_WOOD, ASH_DARK)
    for bx0, bx1 in ((-0.95, -0.83), (-0.04, 0.08)):
        for bz0, bz1 in ((-0.66, -0.54), (0.30, 0.42)):
            mesh.add_box(bx0, 0.02, bz0, bx1, 0.58, bz1, ASH_DARK)
    mesh.add_box(-0.94, 0.26, -0.65, 0.07, 0.34, 0.41, ASH_WOOD)
    for cx in (-0.62, -0.24):
        mesh.add_box(cx - 0.045, 0.46, 0.36, cx + 0.045, 0.55, 0.435, IRON_DARK)
    mesh.add_box(-0.82, 0.59, -0.54, -0.08, 1.12, 0.16, ASH_WOOD, CLAY_WITHE_LIGHT, ASH_DARK)
    mesh.add_box(-0.85, 1.10, -0.56, -0.05, 1.18, 0.18, CRATE_OAK, ASH_WOOD, ASH_DARK)
    for cx in (-0.70, -0.20):
        mesh.add_box(cx - 0.035, 0.96, 0.145, cx + 0.035, 1.13, 0.195, IRON_DARK)
    mesh.add_box(0.14, 0.0, -0.60, 0.91, 0.50, 0.24, LINEN_OCHRE, LINEN_CREAM, LINEN_WARM)
    mesh.add_box(0.10, 0.06, -0.64, 0.95, 0.44, 0.28, LINEN_CREAM, SILK_IVORY, LINEN_WARM)
    for sx in (0.33, 0.68):
        mesh.add_box(sx - 0.025, 0.02, -0.66, sx + 0.025, 0.515, 0.30, ROPE_HEMP)
    mesh.add_box(0.22, 0.49, -0.46, 0.78, 0.80, 0.06, LEATHER_BROWN, CRATE_OAK, ASH_DARK)
    mesh.add_box(0.46, 0.58, 0.04, 0.54, 0.67, 0.085, SILK_SASH_GOLD)
    _add_rod(mesh, (0.16, 0.17, 0.51), (0.88, 0.17, 0.51), 0.155, RUSH_GOLD, 10)
    for sx in (0.32, 0.72):
        _add_rod(mesh, (sx - 0.022, 0.17, 0.51), (sx + 0.022, 0.17, 0.51), 0.17, LEATHER_BROWN, 10)
    return mesh


def _add_collar_local(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    y1: float,
    radius: float,
    col: np.ndarray,
    sides: int = 8,
) -> None:
    ring = [(cx + radius * math.cos(2.0 * math.pi * k / sides), cz + radius * math.sin(2.0 * math.pi * k / sides)) for k in range(sides)]
    mesh.add_prism(ring, y0, y1, col, col * 1.04, col * 0.84)


def build_yavanna_tapestry() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 1.72
        mesh.add_box(px - 0.23, 0.0, -0.34, px + 0.23, 0.22, 0.34, BEECH_DARK, BEECH_BARK, BEECH_DARK)
        pts = [
            np.array([px, 0.16, 0.0], dtype=np.float64),
            np.array([sx * 1.70, 0.95, -0.04], dtype=np.float64),
            np.array([sx * 1.62, 1.85, -0.02], dtype=np.float64),
            np.array([sx * 1.32, 2.58, 0.02], dtype=np.float64),
            np.array([sx * 0.72, 2.94, 0.0], dtype=np.float64),
            np.array([0.0, 3.04, 0.0], dtype=np.float64),
        ]
        radii = [0.20, 0.18, 0.165, 0.155, 0.145, 0.15]
        mesh.add_tube(pts, radii, 10, lambda s, _i: BEECH_BARK if s % 2 == 0 else BEECH_DARK)
        mesh.add_octa_cluster(np.array([sx * 1.73, 1.32, 0.02], dtype=np.float64), 0.21, 0.26, 0.22, BEECH_DARK, yaw=0.3 * sx)
        mesh.add_octa_cluster(np.array([sx * 1.50, 2.38, -0.04], dtype=np.float64), 0.19, 0.20, 0.20, BEECH_BARK, yaw=0.6 * sx)
    mesh.add_box(-1.58, 0.04, -0.22, 1.58, 0.20, 0.22, BEECH_BARK, BEECH_LIGHT, BEECH_DARK)
    mesh.add_octa_cluster(np.array([0.0, 3.03, 0.0], dtype=np.float64), 0.28, 0.22, 0.24, BEECH_DARK, yaw=0.4)
    _add_rod(mesh, (-1.52, 2.74, 0.12), (1.52, 2.74, 0.12), 0.065, BEECH_BARK, 8)
    mesh.add_box(-1.42, 0.32, -0.04, 1.42, 2.70, 0.08, TAP_FOREST)
    for sx in (-1.0, 1.0):
        x0, x1 = (sx * 1.37 - 0.07, sx * 1.37 + 0.07)
        mesh.add_box(x0, 0.30, 0.05, x1, 2.72, 0.11, TAP_CRIMSON)
    mesh.add_box(-1.32, 2.56, 0.058, 1.32, 2.71, 0.12, TAP_GOLD)
    mesh.add_box(-1.32, 0.31, 0.058, 1.32, 0.46, 0.12, TAP_GOLD)
    _add_rod(mesh, (-1.40, 0.31, 0.13), (1.40, 0.31, 0.13), 0.042, BRONZE, 8)
    for k in range(9):
        tx = -1.12 + k * 0.28
        mesh.add_box(tx - 0.032, 0.19, 0.10, tx + 0.032, 0.295, 0.145, TAP_GOLD)
    mesh.add_box(-1.30, 0.46, 0.054, 1.30, 0.88, 0.095, EARTH_BARREN)
    mesh.add_box(-1.02, 0.47, 0.08, 1.28, 0.83, 0.112, MEADOW_GREEN)
    flower_specs = (
        (-0.84, 0.56, FLOWER_GOLD, 0.128),
        (-0.56, 0.68, FLOWER_ROSE, 0.132),
        (-0.34, 0.55, FLOWER_VIOLET, 0.126),
        (0.36, 0.56, FLOWER_ROSE, 0.130),
        (0.62, 0.70, FLOWER_GOLD, 0.134),
        (0.88, 0.58, FLOWER_VIOLET, 0.128),
        (1.08, 0.68, FLOWER_ROSE, 0.132),
    )
    for fx, fy, col, z1 in flower_specs:
        mesh.add_box(fx - 0.055, fy - 0.055, 0.092, fx + 0.055, fy + 0.055, z1, col)
    mesh.add_box(-0.22, 0.784, 0.064, 0.22, 1.92, 0.108, BEECH_LIGHT)
    mesh.add_box(-0.98, 1.72, 0.07, 0.98, 2.26, 0.118, MEADOW_GREEN)
    mesh.add_box(-0.74, 2.16, 0.075, 0.74, 2.48, 0.124, ROBE_BRIGHT)
    mesh.add_box(-1.14, 1.84, 0.072, -0.58, 2.14, 0.128, ROBE_EMERALD)
    mesh.add_box(0.58, 1.84, 0.072, 1.14, 2.14, 0.128, ROBE_EMERALD)
    mesh.add_box(-0.24, 0.774, 0.086, 0.24, 1.44, 0.148, ROBE_EMERALD)
    mesh.add_box(-0.16, 1.40, 0.090, 0.16, 1.78, 0.154, ROBE_BRIGHT)
    mesh.add_box(-0.44, 1.58, 0.094, 0.44, 1.69, 0.144, ROBE_EMERALD)
    mesh.add_box(-0.13, 1.75, 0.085, 0.13, 2.02, 0.138, BEECH_DARK)
    mesh.add_box(-0.095, 1.78, 0.10, 0.095, 1.98, 0.156, SKIN_WARM)
    mesh.add_box(-0.19, 2.00, 0.10, 0.19, 2.34, 0.162, SUN_GOLD)
    for rx, ry in ((-0.31, 2.17), (0.31, 2.17), (0.0, 2.42), (-0.25, 2.36), (0.25, 2.36)):
        mesh.add_box(rx - 0.045, ry - 0.045, 0.105, rx + 0.045, ry + 0.045, 0.152, SUN_BRIGHT)
    dew_specs = (
        (-0.96, 1.54, 0.136),
        (-0.74, 1.24, 0.140),
        (-0.56, 1.02, 0.138),
        (-0.42, 1.38, 0.142),
        (0.42, 1.36, 0.140),
        (0.60, 1.06, 0.136),
        (0.76, 1.28, 0.144),
        (0.96, 1.56, 0.138),
    )
    for dx, dy, z1 in dew_specs:
        mesh.add_box(dx - 0.032, dy - 0.068, 0.10, dx + 0.032, dy + 0.068, z1, SUN_BRIGHT)
    return mesh


def build_yavanna_offering_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = sx * 0.42
            lz = sz * 0.28
            mesh.add_box(lx - 0.055, 0.0, lz - 0.055, lx + 0.055, 0.08, lz + 0.055, BEECH_DARK)
            mesh.add_box(lx - 0.042, 0.06, lz - 0.042, lx + 0.042, 0.695, lz + 0.042, BEECH_LIGHT)
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.39, 0.18, sz * 0.28 - 0.028, 0.39, 0.24, sz * 0.28 + 0.028, BEECH_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.42 - 0.028, 0.19, -0.25, sx * 0.42 + 0.028, 0.25, 0.25, BEECH_DARK)
    mesh.add_box(-0.45, 0.60, -0.31, 0.45, 0.688, 0.31, BEECH_DARK)
    mesh.add_box(-0.50, 0.68, -0.36, 0.50, 0.72, 0.36, BEECH_DARK)
    mesh.add_box(-0.52, 0.71, -0.38, 0.52, 0.76, 0.38, BEECH_LIGHT, BEECH_LIGHT, BEECH_DARK)
    _add_collar_local(mesh, -0.16, -0.02, 0.75, 0.795, 0.19, RUSH_GOLD, 10)
    mesh.add_box(-0.26, 0.785, -0.09, -0.16, 0.812, -0.01, SUN_GOLD)
    mesh.add_box(-0.15, 0.788, 0.01, -0.05, 0.816, 0.09, TAP_GOLD)
    mesh.add_box(-0.22, 0.790, 0.03, -0.13, 0.820, 0.10, SUN_BRIGHT)
    mesh.add_octa_cluster(np.array([0.20, 0.808, 0.12], dtype=np.float64), 0.056, 0.050, 0.056, APPLE_RED, yaw=0.3)
    mesh.add_octa_cluster(np.array([0.30, 0.806, -0.08], dtype=np.float64), 0.055, 0.049, 0.055, APPLE_GOLD, yaw=0.8)
    mesh.add_octa_cluster(np.array([0.10, 0.802, -0.15], dtype=np.float64), 0.048, 0.046, 0.052, PLUM_PURPLE, yaw=0.5)
    mesh.add_box(-0.02, 0.752, 0.14, 0.13, 0.774, 0.21, MEADOW_GREEN)
    mesh.add_box(0.08, 0.754, 0.17, 0.24, 0.780, 0.24, ROBE_BRIGHT)
    return mesh


def build_yavanna_crystal_lamp() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    opaque = WatertightMesh()
    _add_collar_local(opaque, 0.0, 0.0, 0.0, 0.10, 0.30, BEECH_DARK, 8)
    _add_collar_local(opaque, 0.0, 0.0, 0.09, 0.22, 0.23, BEECH_BARK, 8)
    _add_collar_local(opaque, 0.0, 0.0, 0.20, 0.28, 0.16, BRONZE, 10)
    col_pts = [
        np.array([0.0, 0.26, 0.0], dtype=np.float64),
        np.array([0.015, 0.56, 0.01], dtype=np.float64),
        np.array([-0.015, 0.90, -0.01], dtype=np.float64),
        np.array([0.0, 1.24, 0.0], dtype=np.float64),
    ]
    opaque.add_tube(col_pts, [0.095, 0.080, 0.074, 0.090], 10, lambda s, _i: BEECH_LIGHT if s % 2 == 0 else BEECH_BARK)
    _add_collar_local(opaque, 0.0, 0.0, 0.76, 0.83, 0.102, BRONZE, 10)
    _add_collar_local(opaque, 0.0, 0.0, 1.22, 1.38, 0.165, BRONZE, 10)
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        prong = [
            np.array([ca * 0.12, 1.30, sa * 0.12], dtype=np.float64),
            np.array([ca * 0.19, 1.48, sa * 0.19], dtype=np.float64),
            np.array([ca * 0.17, 1.66, sa * 0.17], dtype=np.float64),
            np.array([ca * 0.13, 1.74, sa * 0.13], dtype=np.float64),
        ]
        opaque.add_tube(prong, [0.024, 0.020, 0.017, 0.014], 6, lambda _s, _i: BRONZE)

    glow = WatertightMesh()
    levels = ((1.34, 0.062), (1.54, 0.128), (1.80, 0.084), (1.95, 0.012))
    rings: list[list[np.ndarray]] = []
    for ly, rad in levels:
        rings.append([
            np.array([rad * math.cos(2.0 * math.pi * i / 6.0), ly, rad * math.sin(2.0 * math.pi * i / 6.0)], dtype=np.float64)
            for i in range(6)
        ])
    glow.add_loft(rings, lambda s, _i: CRYSTAL_CORE if s == 1 else CRYSTAL_GOLD, closed_caps=True)
    for sx in (-1.0, 1.0):
        shard = [
            np.array([sx * 0.09, 1.35, sx * 0.04], dtype=np.float64),
            np.array([sx * 0.13, 1.50, sx * 0.06], dtype=np.float64),
            np.array([sx * 0.10, 1.66, sx * 0.04], dtype=np.float64),
        ]
        glow.add_tube(shard, [0.036, 0.048, 0.012], 6, lambda _s, _i: CRYSTAL_GOLD)

    mat_opaque = {
        "name": "rivendell_yavanna_crystal_lamp",
        "pbrMetallicRoughness": {
            "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
            "metallicFactor": 0.15,
            "roughnessFactor": 0.78,
        },
    }
    mat_glow = {
        "name": "rivendell_yavanna_crystal_lamp_glow",
        "pbrMetallicRoughness": {
            "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
            "metallicFactor": 0.0,
            "roughnessFactor": 0.25,
        },
        "emissiveFactor": [1.0, 0.90, 0.62],
        "extensions": {
            "KHR_materials_emissive_strength": {
                "emissiveStrength": 2.0,
            }
        },
    }
    return [(opaque, mat_opaque), (glow, mat_glow)], ["KHR_materials_emissive_strength"]


def build_pet_stand_booth() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            px = sx * 1.14
            pz = sz * 0.35
            mesh.add_box(px - 0.075, 0.0, pz - 0.075, px + 0.075, 0.14, pz + 0.075, ASH_DARK)
            mesh.add_box(px - 0.052, 0.12, pz - 0.052, px + 0.052, 2.08, pz + 0.052, ASH_WOOD)
            mesh.add_box(px - 0.070, 2.00, pz - 0.070, px + 0.070, 2.12, pz + 0.070, ASH_DARK)
    mesh.add_box(-1.18, 0.015, -0.32, 1.18, 0.12, 0.32, ASH_DARK)
    mesh.add_box(-1.12, 0.36, -0.285, 1.12, 0.42, 0.285, ASH_WOOD)
    mesh.add_box(-0.72, 0.41, -0.18, -0.34, 0.54, 0.12, CRATE_OAK)
    _add_collar_local(mesh, 0.36, -0.02, 0.41, 0.49, 0.14, LEATHER_BROWN, 8)
    _add_collar_local(mesh, 0.72, 0.04, 0.41, 0.47, 0.12, ROPE_HEMP, 8)
    mesh.add_box(-1.08, 0.10, 0.23, 1.08, 0.90, 0.295, CRATE_OAK)
    for k in range(5):
        rx = -0.84 + k * 0.42
        mesh.add_box(rx - 0.032, 0.14, 0.285, rx + 0.032, 0.86, 0.325, ASH_DARK)
    mesh.add_box(-1.21, 0.88, -0.40, 1.21, 0.93, 0.40, ASH_DARK)
    mesh.add_box(-1.25, 0.92, -0.45, 1.25, 0.98, 0.45, ASH_WOOD, CLAY_WITHE_LIGHT, ASH_DARK)
    for sx in (-1.0, 1.0):
        hx = sx * 1.20
        mesh.add_box(hx - 0.025, 1.46, -0.18, hx + 0.025, 1.54, 0.18, ASH_DARK)
        for tz in (-0.09, 0.09):
            mesh.add_box(hx - 0.018, 1.08, tz - 0.022, hx + 0.018, 1.48, tz + 0.022, LEATHER_BROWN)
            mesh.add_box(hx - 0.026, 1.43, tz - 0.030, hx + 0.026, 1.50, tz + 0.030, SILK_SASH_GOLD)
    for sz in (-1.0, 1.0):
        mesh.add_box(-1.22, 2.04, sz * 0.35 - 0.045, 1.22, 2.13, sz * 0.35 + 0.045, ASH_DARK)
    tiers = (
        (-0.45, 0.45, 2.11, 2.20),
        (-0.34, 0.34, 2.19, 2.29),
        (-0.22, 0.22, 2.28, 2.38),
        (-0.11, 0.11, 2.37, 2.46),
    )
    for t_idx, (z0, z1, y0, y1) in enumerate(tiers):
        stripes = 5
        step = 2.50 / float(stripes)
        pad = 0.008 + t_idx * 0.004
        for idx in range(stripes):
            sx0 = -1.25 + idx * step + pad
            sx1 = -1.25 + (idx + 1) * step - pad
            col = AWNING_SAGE if idx % 2 == 0 else LINEN_CREAM
            mesh.add_box(sx0, y0, z0, sx1, y1, z1, col)
    mesh.add_box(-1.25, 2.44, -0.055, 1.25, 2.50, 0.055, ASH_DARK)
    for idx in range(5):
        sx0 = -1.20 + idx * 0.48 + 0.02
        sx1 = sx0 + 0.44
        col = AWNING_SAGE if idx % 2 == 0 else LINEN_CREAM
        z1 = 0.445 if idx % 2 == 0 else 0.435
        mesh.add_box(sx0, 1.94, 0.395, sx1, 2.115, z1, col)
    return mesh


def build_pet_hitching_trough() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 0.92
        mesh.add_box(px - 0.095, 0.0, -0.375, px + 0.095, 0.14, -0.185, ASH_DARK)
        mesh.add_box(px - 0.068, 0.12, -0.348, px + 0.068, 1.09, -0.212, ASH_WOOD)
        mesh.add_box(px - 0.088, 1.07, -0.368, px + 0.088, 1.15, -0.192, ASH_DARK)
    mesh.add_box(-0.98, 0.88, -0.33, 0.98, 0.98, -0.23, ASH_DARK)
    for rx in (-0.50, 0.0, 0.50):
        mesh.add_box(rx - 0.042, 0.78, -0.245, rx + 0.042, 0.91, -0.185, SILK_SASH_GOLD)
    mesh.add_box(-1.044, 0.0, -0.14, -0.026, 0.16, 0.40, STONE_PALE, STONE_TRIM, STONE_TRIM)
    mesh.add_box(-1.04, 0.15, -0.135, -0.03, 0.535, -0.025, STONE_PALE)
    mesh.add_box(-1.04, 0.15, 0.285, -0.03, 0.535, 0.395, STONE_PALE)
    mesh.add_box(-1.042, 0.155, -0.035, -0.935, 0.545, 0.295, STONE_TRIM)
    mesh.add_box(-0.135, 0.155, -0.035, -0.028, 0.545, 0.295, STONE_TRIM)
    mesh.add_box(-1.05, 0.51, -0.14, -0.02, 0.56, -0.015, STONE_TRIM)
    mesh.add_box(-1.05, 0.51, 0.275, -0.02, 0.56, 0.40, STONE_TRIM)
    mesh.add_box(-1.044, 0.516, -0.020, -0.925, 0.556, 0.280, STONE_PALE)
    mesh.add_box(-0.145, 0.516, -0.020, -0.026, 0.556, 0.280, STONE_PALE)
    mesh.add_box(-0.945, 0.42, -0.030, -0.125, 0.49, 0.290, WATER_SLATE)
    for lx in (0.14, 0.99):
        for lz in (-0.06, 0.32):
            mesh.add_box(lx - 0.042, 0.0, lz - 0.042, lx + 0.042, 0.20, lz + 0.042, ASH_DARK)
            mesh.add_box(lx - 0.035, 0.18, lz - 0.035, lx + 0.035, 0.72, lz + 0.035, ASH_WOOD)
    mesh.add_box(0.10, 0.16, -0.10, 1.03, 0.24, 0.36, CRATE_OAK)
    for s_idx, sy in enumerate((0.36, 0.56)):
        d_off = 0.008 + s_idx * 0.006
        mesh.add_box(0.12, sy, -0.095 - d_off, 1.01, sy + 0.06, -0.045, ASH_WOOD)
        mesh.add_box(0.12, sy, 0.305, 1.01, sy + 0.06, 0.355 + d_off, ASH_WOOD)
        mesh.add_box(0.105 - d_off, sy + 0.008, -0.055, 0.155, sy + 0.068, 0.315, ASH_DARK)
        mesh.add_box(0.975, sy + 0.008, -0.055, 1.025 + d_off, sy + 0.068, 0.315, ASH_DARK)
    mesh.add_box(0.16, 0.22, -0.04, 0.97, 0.66, 0.30, RUSH_GOLD, RUSH_LIGHT, ASH_DARK)
    mesh.add_box(0.24, 0.62, 0.02, 0.88, 0.74, 0.24, RUSH_LIGHT)
    return mesh


def build_pet_stand_sign() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.45, 0.0, -0.18, -0.23, 0.14, 0.18, ASH_DARK)
    mesh.add_box(-0.42, 0.12, -0.12, -0.26, 0.24, 0.12, ASH_WOOD)
    mesh.add_box(-0.39, 0.22, -0.055, -0.29, 2.00, 0.055, ASH_WOOD)
    mesh.add_box(-0.42, 1.96, -0.085, -0.26, 2.05, 0.085, ASH_DARK)
    mesh.add_box(-0.34, 1.74, -0.045, 0.45, 1.84, 0.045, ASH_DARK)
    mesh.add_box(-0.29, 1.62, -0.032, -0.05, 1.75, 0.032, ASH_WOOD)
    for hx in (-0.08, 0.28):
        mesh.add_box(hx - 0.026, 1.56, -0.06, hx + 0.026, 1.78, 0.06, IRON_DARK)
    mesh.add_box(-0.20, 1.02, -0.05, 0.43, 1.62, 0.05, CRATE_OAK)
    mesh.add_box(-0.15, 1.07, 0.035, 0.38, 1.57, 0.066, LINEN_CREAM)
    mesh.add_box(-0.15, 1.07, -0.066, 0.38, 1.57, -0.035, LINEN_CREAM)
    for by in (1.515, 1.085):
        mesh.add_box(-0.125, by, 0.058, 0.355, by + 0.04, 0.076, AWNING_SAGE)
    for bx in (-0.13, 0.32):
        mesh.add_box(bx, 1.12, 0.059, bx + 0.04, 1.52, 0.078, AWNING_SAGE)
    for ly, lx1 in ((1.43, 0.26), (1.31, 0.28), (1.19, 0.14)):
        mesh.add_box(-0.07, ly, 0.060, lx1, ly + 0.045, 0.082, ASH_DARK)
    mesh.add_box(0.20, 1.15, 0.060, 0.29, 1.24, 0.084, SILK_SASH_GOLD)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "single", builder)


def _spec_multi(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "multi", builder)


SPECS = (
    _spec_single("rivendell_silk_pavilion_drape", "silk-pavilion-drape.glb", "block", "S1", build_silk_pavilion_drape),
    _spec_single("rivendell_refugee_pallet", "refugee-pallet.glb", "block", "S1", build_refugee_pallet),
    _spec_single("rivendell_refugee_bundles", "refugee-bundles.glb", "block", "S1", build_refugee_bundles),
    _spec_single("rivendell_yavanna_tapestry", "yavanna-tapestry.glb", "block", "S2", build_yavanna_tapestry),
    _spec_single("rivendell_yavanna_offering_table", "yavanna-offering-table.glb", "block", "S2", build_yavanna_offering_table),
    _spec_multi("rivendell_yavanna_crystal_lamp", "yavanna-crystal-lamp.glb", "item", "S2", build_yavanna_crystal_lamp),
    _spec_single("rivendell_pet_stand_booth", "pet-stand-booth.glb", "block", "S3", build_pet_stand_booth),
    _spec_single("rivendell_pet_hitching_trough", "pet-hitching-trough.glb", "block", "S3", build_pet_hitching_trough),
    _spec_single("rivendell_pet_stand_sign", "pet-stand-sign.glb", "post", "S3", build_pet_stand_sign),
)


def _emit_row(out_dir: Path, spec: tuple) -> dict:
    piece_id, filename, shape, batch, kind, builder = spec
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
        "batch": batch,
        "shape": shape,
        "stand_in_row": row,
        "triangles": info["triangles"],
        "min": info["min"],
        "max": info["max"],
        "sha256_16": row[3],
    }


def generate(out_dir: Path = OUT_DIR, batches: tuple[str, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = [s for s in SPECS if batches is None or s[3] in batches]
    return [_emit_row(out_dir, spec) for spec in selected]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--batch", action="append", choices=("S1", "S2", "S3"))
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    rows = generate(batches=batches)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
