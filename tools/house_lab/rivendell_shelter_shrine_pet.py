from __future__ import annotations

import argparse
import json
import math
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
    mesh.add_box(-2.74, 2.65, -0.118, 2.74, 2.732, 0.118, ASH_WOOD)
    mesh.add_box(-2.784, 2.72, -0.094, 2.784, 2.94, 0.094, CLAY_WITHE, CLAY_WITHE_LIGHT, ASH_DARK)
    mesh.add_box(-2.80, 2.92, -0.14, 2.80, 3.00, 0.14, ASH_DARK, CLAY_WITHE_LIGHT, ASH_DARK)
    for k in range(11):
        wx = -2.40 + k * 0.48
        y0 = 2.76 if k % 2 == 0 else 2.83
        mesh.add_box(wx - 0.14, y0, 0.086, wx + 0.14, y0 + 0.045, 0.125, ASH_DARK)
    for bx0, bx1 in ((-2.62, -0.09), (0.09, 2.62)):
        mesh.add_box(bx0, 0.09, -0.055, bx1, 2.69, 0.035, SILK_SILVER)
        pleat_count = 9
        step = (bx1 - bx0) / float(pleat_count)
        for idx in range(pleat_count):
            sx0 = bx0 + idx * step + 0.014
            sx1 = bx0 + (idx + 1) * step - 0.014
            z1 = 0.102 if idx % 2 == 0 else 0.072
            col = SILK_IVORY if idx % 2 == 0 else SILK_PALE
            mesh.add_box(sx0, 0.102, 0.025, sx1, 2.682, z1, col, SILK_IVORY, SILK_SILVER)
        mesh.add_box(bx0 + 0.03, 0.96, 0.05, bx1 - 0.03, 1.12, 0.126, SILK_SASH_SAGE)
        mesh.add_box(bx0 + 0.02, 2.38, 0.04, bx1 - 0.02, 2.62, 0.132, SILK_SASH_CREAM)
        for tx in (bx0 + 0.07, bx1 - 0.07):
            mesh.add_box(tx - 0.05, 0.88, -0.065, tx + 0.05, 1.20, 0.139, SILK_SASH_GOLD)
    return mesh


def build_refugee_pallet() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.50 - 0.05, 0.0, -1.05, sx * 0.50 + 0.05, 0.10, 1.05, ASH_DARK, ASH_WOOD, ASH_DARK)
    for k in range(7):
        sz = -0.90 + k * 0.30
        mesh.add_box(-0.52, 0.085, sz - 0.08, 0.52, 0.145, sz + 0.08, ASH_WOOD)
    mesh.add_box(-0.49, 0.135, -0.972, 0.49, 0.285, 0.972, RUSH_GOLD, RUSH_LIGHT, ASH_DARK)
    for k in range(3):
        rz = -0.44 + k * 0.22
        mesh.add_box(-0.46, 0.275, rz - 0.06, 0.46, 0.302, rz + 0.06, RUSH_LIGHT)
    mesh.add_box(-0.44, 0.27, -0.92, 0.44, 0.42, -0.52, LINEN_CREAM, SILK_IVORY, LINEN_WARM)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.445 - 0.025, 0.285, -0.88, sx * 0.445 + 0.025, 0.405, -0.56, LINEN_WARM)
    mesh.add_box(-0.51, 0.26, 0.04, 0.51, 0.37, 0.984, BLANKET_SAGE)
    mesh.add_box(-0.47, 0.355, 0.12, 0.47, 0.405, 0.54, BLANKET_SLATE)
    for sx in (-1.0, 1.0):
        lx = sx * 0.26
        mesh.add_box(lx - 0.038, 0.248, 0.10, lx + 0.038, 0.415, 0.996, LEATHER_BROWN)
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
    mesh.add_box(-1.32, 2.56, 0.056, 1.32, 2.71, 0.120, TAP_GOLD)
    mesh.add_box(-1.32, 0.31, 0.056, 1.32, 0.46, 0.120, TAP_GOLD)
    _add_rod(mesh, (-1.40, 0.31, 0.132), (1.40, 0.31, 0.132), 0.042, BRONZE, 8)
    for k in range(9):
        tx = -1.12 + k * 0.28
        mesh.add_box(tx - 0.032, 0.19, 0.098, tx + 0.032, 0.295, 0.146, TAP_GOLD)
    mesh.add_box(-1.30, 0.46, 0.048, 1.30, 0.88, 0.094, EARTH_BARREN)
    mesh.add_box(-1.02, 0.47, 0.072, 1.28, 0.83, 0.112, MEADOW_GREEN)
    flower_specs = (
        (-0.84, 0.56, FLOWER_GOLD, 0.128),
        (-0.56, 0.68, FLOWER_ROSE, 0.136),
        (-0.34, 0.55, FLOWER_VIOLET, 0.128),
        (0.36, 0.56, FLOWER_ROSE, 0.136),
        (0.62, 0.70, FLOWER_GOLD, 0.128),
        (0.88, 0.58, FLOWER_VIOLET, 0.136),
        (1.08, 0.68, FLOWER_ROSE, 0.128),
    )
    for fx, fy, col, z1 in flower_specs:
        mesh.add_box(fx - 0.055, fy - 0.055, 0.092, fx + 0.055, fy + 0.055, z1, col)
    mesh.add_box(-0.22, 0.786, 0.062, 0.22, 1.92, 0.106, BEECH_LIGHT)
    mesh.add_box(-0.98, 1.72, 0.068, 0.98, 2.26, 0.120, MEADOW_GREEN)
    mesh.add_box(-0.74, 2.16, 0.076, 0.74, 2.48, 0.128, ROBE_BRIGHT)
    mesh.add_box(-1.14, 1.84, 0.060, -0.58, 2.14, 0.136, ROBE_EMERALD)
    mesh.add_box(0.58, 1.84, 0.060, 1.14, 2.14, 0.136, ROBE_EMERALD)
    mesh.add_box(-0.24, 0.772, 0.084, 0.24, 1.44, 0.150, ROBE_EMERALD)
    mesh.add_box(-0.16, 1.40, 0.092, 0.16, 1.78, 0.158, ROBE_BRIGHT)
    mesh.add_box(-0.44, 1.58, 0.098, 0.44, 1.69, 0.144, ROBE_EMERALD)
    mesh.add_box(-0.13, 1.75, 0.082, 0.13, 2.02, 0.138, BEECH_DARK)
    mesh.add_box(-0.095, 1.78, 0.104, 0.095, 1.98, 0.166, SKIN_WARM)
    mesh.add_box(-0.19, 2.00, 0.106, 0.19, 2.34, 0.172, SUN_GOLD)
    for rx, ry in ((-0.31, 2.17), (0.31, 2.17), (0.0, 2.42), (-0.25, 2.36), (0.25, 2.36)):
        mesh.add_box(rx - 0.045, ry - 0.045, 0.112, rx + 0.045, ry + 0.045, 0.156, SUN_BRIGHT)
    dew_specs = (
        (-0.96, 1.54, 0.134),
        (-0.74, 1.24, 0.142),
        (-0.56, 1.02, 0.134),
        (-0.42, 1.38, 0.142),
        (0.42, 1.36, 0.142),
        (0.60, 1.06, 0.134),
        (0.76, 1.28, 0.142),
        (0.96, 1.56, 0.134),
    )
    for dx, dy, z1 in dew_specs:
        mesh.add_box(dx - 0.032, dy - 0.068, 0.102, dx + 0.032, dy + 0.068, z1, SUN_BRIGHT)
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
    _add_collar_local(mesh, -0.14, -0.02, 0.75, 0.796, 0.20, RUSH_GOLD, 10)
    mesh.add_box(-0.25, 0.782, -0.10, -0.15, 0.810, -0.01, SUN_GOLD)
    mesh.add_box(-0.14, 0.788, 0.01, -0.04, 0.818, 0.09, TAP_GOLD)
    mesh.add_box(-0.22, 0.794, 0.03, -0.12, 0.828, 0.11, SUN_BRIGHT)
    mesh.add_box(0.10, 0.750, 0.08, 0.28, 0.776, 0.16, MEADOW_GREEN)
    mesh.add_box(0.20, 0.758, 0.12, 0.36, 0.788, 0.20, ROBE_BRIGHT)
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
            mesh.add_box(px - 0.066, 2.00, pz - 0.066, px + 0.066, 2.12, pz + 0.066, ASH_DARK)
    mesh.add_box(-1.178, 0.015, -0.32, 1.178, 0.12, 0.32, ASH_DARK)
    mesh.add_box(-1.12, 0.36, -0.285, 1.12, 0.42, 0.285, ASH_WOOD)
    mesh.add_box(-0.72, 0.41, -0.18, -0.34, 0.54, 0.12, CRATE_OAK)
    _add_collar_local(mesh, 0.36, -0.02, 0.41, 0.49, 0.14, LEATHER_BROWN, 8)
    _add_collar_local(mesh, 0.72, 0.04, 0.41, 0.47, 0.12, ROPE_HEMP, 8)
    mesh.add_box(-1.08, 0.10, 0.23, 1.08, 0.90, 0.295, CRATE_OAK)
    for k in range(5):
        rx = -0.84 + k * 0.42
        mesh.add_box(rx - 0.032, 0.14, 0.285, rx + 0.032, 0.86, 0.325, ASH_DARK)
    mesh.add_box(-1.198, 0.88, -0.392, 1.198, 0.93, 0.392, ASH_DARK)
    mesh.add_box(-1.25, 0.92, -0.45, 1.25, 0.98, 0.45, ASH_WOOD, CLAY_WITHE_LIGHT, ASH_DARK)
    for sx in (-1.0, 1.0):
        hx = sx * 1.14
        mesh.add_box(hx - 0.021, 1.46, -0.35, hx + 0.021, 1.54, 0.35, ASH_DARK)
        for tz in (-0.09, 0.09):
            mesh.add_box(hx - 0.012, 1.08, tz - 0.022, hx + 0.012, 1.48, tz + 0.022, LEATHER_BROWN)
            mesh.add_box(hx - 0.028, 1.43, tz - 0.030, hx + 0.028, 1.50, tz + 0.030, SILK_SASH_GOLD)
    for sz in (-1.0, 1.0):
        mesh.add_box(-1.218, 2.04, sz * 0.35 - 0.045, 1.218, 2.13, sz * 0.35 + 0.045, ASH_DARK)
    tiers = (
        (-0.45, 0.45, 2.11, 2.20),
        (-0.34, 0.34, 2.19, 2.29),
        (-0.22, 0.22, 2.28, 2.38),
        (-0.11, 0.11, 2.37, 2.46),
    )
    for t_idx, (z0, z1, y0, y1) in enumerate(tiers):
        stripes = 5
        step = 2.50 / float(stripes)
        pad = 0.010 + t_idx * 0.008
        for idx in range(stripes):
            sx0 = -1.25 + idx * step + pad
            sx1 = -1.25 + (idx + 1) * step - pad
            col = AWNING_SAGE if idx % 2 == 0 else LINEN_CREAM
            mesh.add_box(sx0, y0, z0, sx1, y1, z1, col)
    mesh.add_box(-1.25, 2.44, -0.055, 1.25, 2.50, 0.055, ASH_DARK)
    for idx in range(5):
        sx0 = -1.20 + idx * 0.48 + 0.032
        sx1 = sx0 + 0.416
        col = AWNING_SAGE if idx % 2 == 0 else LINEN_CREAM
        z1 = 0.442 if idx % 2 == 0 else 0.432
        mesh.add_box(sx0, 1.94, 0.390, sx1, 2.110, z1, col)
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
    mesh.add_box(-1.038, 0.0, -0.14, -0.032, 0.16, 0.40, STONE_PALE, STONE_TRIM, STONE_TRIM)
    mesh.add_box(-1.024, 0.15, -0.132, -0.046, 0.534, -0.024, STONE_PALE)
    mesh.add_box(-1.024, 0.15, 0.284, -0.046, 0.534, 0.392, STONE_PALE)
    mesh.add_box(-1.032, 0.156, -0.036, -0.934, 0.542, 0.296, STONE_TRIM)
    mesh.add_box(-0.136, 0.156, -0.036, -0.038, 0.542, 0.296, STONE_TRIM)
    mesh.add_box(-1.05, 0.50, -0.14, -0.02, 0.56, -0.015, STONE_TRIM)
    mesh.add_box(-1.05, 0.50, 0.275, -0.02, 0.56, 0.40, STONE_TRIM)
    mesh.add_box(-1.044, 0.508, -0.022, -0.924, 0.550, 0.282, STONE_PALE)
    mesh.add_box(-0.146, 0.508, -0.022, -0.026, 0.550, 0.282, STONE_PALE)
    mesh.add_box(-0.946, 0.42, -0.028, -0.124, 0.49, 0.288, WATER_SLATE)
    for lx in (0.14, 0.99):
        for lz in (-0.06, 0.32):
            mesh.add_box(lx - 0.042, 0.0, lz - 0.042, lx + 0.042, 0.20, lz + 0.042, ASH_DARK)
            mesh.add_box(lx - 0.035, 0.18, lz - 0.035, lx + 0.035, 0.72, lz + 0.035, ASH_WOOD)
    mesh.add_box(0.112, 0.16, -0.086, 1.018, 0.24, 0.346, CRATE_OAK)
    for s_idx, sy in enumerate((0.36, 0.56)):
        d_off = 0.014 + s_idx * 0.008
        mesh.add_box(0.12, sy, -0.095 - d_off, 1.01, sy + 0.06, -0.045, ASH_WOOD)
        mesh.add_box(0.12, sy, 0.305, 1.01, sy + 0.06, 0.355 + d_off, ASH_WOOD)
        mesh.add_box(0.105 - d_off, sy + 0.008, -0.055, 0.155, sy + 0.068, 0.315, ASH_DARK)
        mesh.add_box(0.975, sy + 0.008, -0.055, 1.025 + d_off, sy + 0.068, 0.315, ASH_DARK)
    mesh.add_box(0.16, 0.22, -0.04, 0.97, 0.66, 0.30, RUSH_GOLD, RUSH_LIGHT, ASH_DARK)
    mesh.add_box(0.24, 0.62, 0.02, 0.88, 0.74, 0.24, RUSH_LIGHT)
    return mesh


def build_pet_stand_sign() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in (-0.42, 0.42):
        mesh.add_box(cx - 0.05, 0.04, -0.04, cx + 0.05, 0.56, 0.03, ASH_DARK)
    mesh.add_box(-0.58, 0.0, -0.02, 0.58, 0.60, 0.045, CRATE_OAK, ASH_WOOD, ASH_DARK)
    mesh.add_box(-0.52, 0.05, 0.030, 0.52, 0.55, 0.062, LINEN_CREAM)
    for by in (0.49, 0.066):
        mesh.add_box(-0.48, by, 0.048, 0.48, by + 0.044, 0.072, AWNING_SAGE)
    for bx in (-0.49, 0.446):
        mesh.add_box(bx, 0.118, 0.050, bx + 0.044, 0.482, 0.078, AWNING_SAGE)
    for ly, lx1 in ((0.41, 0.28), (0.29, 0.32), (0.17, 0.12)):
        mesh.add_box(-0.38, ly, 0.056, lx1, ly + 0.046, 0.084, ASH_DARK)
    mesh.add_box(0.22, 0.14, 0.060, 0.34, 0.26, 0.090, SILK_SASH_GOLD)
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
    _spec_single("rivendell_pet_stand_sign", "pet-stand-sign.glb", "panel", "S3", build_pet_stand_sign),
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
