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

OUT_DIR = ROOT / "assets" / "house_parts" / "harlond_h2"
GENERATOR = "tools/house_lab/harlond_h2.py"

MARBLE_WHITE = srgb_hex("#e8eae5")
MARBLE_VEIN = srgb_hex("#cfd4d2")
MARBLE_SHADE = srgb_hex("#b5bec0")
STONE_GREY = srgb_hex("#8d9291")
STONE_DARK = srgb_hex("#5f6566")
MOSS_STONE = srgb_hex("#697565")
WHITE_PAINT = srgb_hex("#ece9df")
WHITE_SHADE = srgb_hex("#d3cfc3")
OAK_PALE = srgb_hex("#b59871")
OAK_MID = srgb_hex("#8a6842")
OAK_DARK = srgb_hex("#563e26")
BRONZE = srgb_hex("#96723e")
BRONZE_DARK = srgb_hex("#664a24")
BRASS = srgb_hex("#c79f4a")
IRON_DARK = srgb_hex("#32363c")
SEA_DEEP = srgb_hex("#1d3e61")
SEA_STORM = srgb_hex("#2d5a7f")
SEA_AQUA = srgb_hex("#5e9eb2")
WATER_CLEAR = srgb_hex("#57b0c2")
FOAM_WHITE = srgb_hex("#e7f0f2")
RADIANCE_BLUE = srgb_hex("#9fd8ff")
SKY_SILVER = srgb_hex("#c6d6e0")
LEAF_DEEP = srgb_hex("#2f552e")
LEAF_MID = srgb_hex("#45743b")
LEAF_LIGHT = srgb_hex("#5f904c")
SOIL_RICH = srgb_hex("#4d3a2a")
FLOWER_WHITE = srgb_hex("#f2efe6")
FLOWER_YELLOW = srgb_hex("#e4c349")
RUNNER_BLUE = srgb_hex("#355576")
BLANKET_BURGUNDY = srgb_hex("#7a3038")
BLANKET_NAVY = srgb_hex("#2a425e")
BLANKET_CREAM = srgb_hex("#e1d8c4")
TAPESTRY_CRIMSON = srgb_hex("#8a3538")
TAPESTRY_BLUE = srgb_hex("#27476a")
DIAL_CREAM = srgb_hex("#eee5cb")
SLATE_DARK = srgb_hex("#293038")
IVORY = srgb_hex("#ede6d3")
EBONY = srgb_hex("#222022")
LEATHER_BROWN = srgb_hex("#6b4128")
LEATHER_TAN = srgb_hex("#9a6a42")
CANVAS_PACK = srgb_hex("#c8bfa8")
PARCHMENT = srgb_hex("#dfd2b4")
STAR_SILVER = srgb_hex("#b8cad8")


def _ring_xz(cx: float, cz: float, radius: float, sides: int = 8) -> list[tuple[float, float]]:
    return [(cx + radius * math.cos(math.tau * i / sides), cz + radius * math.sin(math.tau * i / sides)) for i in range(sides)]


def _ring_xy(cx: float, cy: float, rx: float, ry: float, sides: int = 12) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cy + ry * math.sin(math.tau * i / sides)) for i in range(sides)]


def _add_prism_xz(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    y1: float,
    radius: float,
    col: np.ndarray,
    sides: int = 8,
) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, sides), y0, y1, col, col * 1.04, col * 0.88)


def _add_oct_wall(
    mesh: WatertightMesh,
    y0: float,
    y1: float,
    inner_r: float,
    outer_r: float,
    col: np.ndarray,
    sides: int = 8,
    phase: float = 0.0,
) -> None:
    for i in range(sides):
        a0 = phase + math.tau * i / sides
        a1 = phase + math.tau * (i + 1) / sides
        poly = [
            (inner_r * math.cos(a0), inner_r * math.sin(a0)),
            (outer_r * math.cos(a0), outer_r * math.sin(a0)),
            (outer_r * math.cos(a1), outer_r * math.sin(a1)),
            (inner_r * math.cos(a1), inner_r * math.sin(a1)),
        ]
        mesh.add_prism(poly, y0, y1, col, col * 1.03, col * 0.87)


def _add_wave_ribbon(
    mesh: WatertightMesh,
    xs: list[float],
    ys: list[float],
    z_centre: float,
    rad: float,
    col: np.ndarray,
) -> None:
    pts = [np.array([x, y, z_centre], dtype=np.float64) for x, y in zip(xs, ys, strict=True)]
    mesh.add_tube(pts, [rad] * len(pts), 6, lambda _s, _i, c=col: c)


def build_sanctuary_radiance_font() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    opaque = WatertightMesh()
    glow = WatertightMesh()
    _add_prism_xz(opaque, 0.0, 0.0, 0.0, 0.14, 0.52, MARBLE_VEIN, 8)
    _add_prism_xz(opaque, 0.0, 0.0, 0.12, 0.24, 0.42, MARBLE_WHITE, 8)
    _add_prism_xz(opaque, 0.0, 0.0, 0.22, 0.80, 0.22, MARBLE_WHITE, 8)
    _add_prism_xz(opaque, 0.0, 0.0, 0.48, 0.56, 0.26, BRONZE, 10)
    _add_prism_xz(opaque, 0.0, 0.0, 0.74, 0.90, 0.48, MARBLE_WHITE, 8)
    _add_oct_wall(opaque, 0.88, 1.02, 0.34, 0.50, MARBLE_VEIN, 8)
    for k in range(4):
        ang = math.tau * k / 4.0 + math.pi * 0.25
        px = 0.29 * math.cos(ang)
        pz = 0.29 * math.sin(ang)
        _add_rod(opaque, (px, 0.92, pz), (px * 0.62, 1.15, pz * 0.62), 0.026, BRONZE, 6)
    _add_prism_xz(opaque, 0.0, 0.0, 0.92, 1.06, 0.16, BRONZE_DARK, 8)
    _add_prism_xz(glow, 0.0, 0.0, 0.89, 0.97, 0.355, SEA_AQUA, 12)
    glow.add_octa_cluster(np.array([0.0, 1.16, 0.0], dtype=np.float64), 0.16, 0.16, 0.16, RADIANCE_BLUE, yaw=0.35)
    glow.add_octa_cluster(np.array([0.0, 1.16, 0.0], dtype=np.float64), 0.11, 0.15, 0.11, FOAM_WHITE, yaw=1.15)
    mat_opaque = {
        "name": "harlond_sanctuary_radiance_font",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9},
    }
    mat_glow = {
        "name": "harlond_sanctuary_radiance_font_glow",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.35},
        "emissiveFactor": [0.32, 0.72, 1.0],
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 1.8}},
    }
    return [(opaque, mat_opaque), (glow, mat_glow)], ["KHR_materials_emissive_strength"]


def build_sanctuary_calm_sea_panel() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.06, 0.012, -0.20, 1.06, 1.468, 0.020, MARBLE_VEIN)
    mesh.add_box(-1.10, 0.0, -0.18, 1.10, 0.10, 0.088, OAK_PALE, MARBLE_WHITE, OAK_MID)
    mesh.add_box(-1.10, 1.38, -0.18, 1.10, 1.48, 0.088, OAK_PALE, MARBLE_WHITE, OAK_MID)
    mesh.add_box(-1.088, 0.088, -0.168, -0.99, 1.392, 0.076, OAK_MID)
    mesh.add_box(0.99, 0.088, -0.168, 1.088, 1.392, 0.076, OAK_MID)
    mesh.add_box(-0.996, 0.094, 0.006, 0.996, 0.76, 0.054, SEA_DEEP)
    mesh.add_box(-0.986, 0.74, 0.014, 0.986, 1.386, 0.036, SKY_SILVER)
    mesh.add_box(-0.98, 0.72, 0.028, 0.98, 0.78, 0.062, FOAM_WHITE)
    for idx, (yb, amp, zc, rad, col) in enumerate((
        (0.56, 0.045, 0.068, 0.044, SEA_AQUA),
        (0.38, 0.036, 0.082, 0.044, FOAM_WHITE),
        (0.22, 0.030, 0.096, 0.044, SEA_AQUA),
    )):
        xs = [-0.96 + 1.92 * i / 8.0 for i in range(9)]
        ys = [yb + amp * math.sin(i * 0.85 + idx * 1.1) for i in range(9)]
        _add_wave_ribbon(mesh, xs, ys, zc, rad, col)
    mesh.add_octa_cluster(np.array([0.0, 1.06, 0.056], dtype=np.float64), 0.14, 0.14, 0.042, RADIANCE_BLUE, yaw=0.0)
    return mesh


def build_sanctuary_maelstrom_panel() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.06, 0.012, -0.20, 1.06, 1.468, 0.020, MARBLE_SHADE)
    mesh.add_box(-1.10, 0.0, -0.18, 1.10, 0.10, 0.088, OAK_PALE, MARBLE_WHITE, OAK_MID)
    mesh.add_box(-1.10, 1.38, -0.18, 1.10, 1.48, 0.088, OAK_PALE, MARBLE_WHITE, OAK_MID)
    mesh.add_box(-1.088, 0.088, -0.168, -0.99, 1.392, 0.076, OAK_MID)
    mesh.add_box(0.99, 0.088, -0.168, 1.088, 1.392, 0.076, OAK_MID)
    mesh.add_box(-0.996, 0.094, 0.008, 0.996, 1.386, 0.044, SEA_DEEP)
    spiral_pts = []
    for i in range(18):
        t = i / 17.0
        ang = t * math.tau * 1.65
        rad = 0.09 + t * 0.48
        spiral_pts.append(np.array([rad * math.cos(ang), 0.76 + rad * 0.78 * math.sin(ang), 0.072 + t * 0.042], dtype=np.float64))
    mesh.add_tube(spiral_pts, [0.056] * len(spiral_pts), 6, lambda s, _i: SEA_STORM if s % 2 == 0 else FOAM_WHITE)
    for idx, (yb, amp, zc, rad, col) in enumerate((
        (0.28, 0.14, 0.082, 0.052, SEA_STORM),
        (1.14, 0.12, 0.098, 0.046, FOAM_WHITE),
    )):
        xs = [-0.94 + 1.88 * i / 9.0 for i in range(10)]
        ys = [yb + amp * math.sin(i * 1.15 + idx * 1.6) for i in range(10)]
        _add_wave_ribbon(mesh, xs, ys, zc, rad, col)
    mesh.add_octa_cluster(np.array([0.0, 0.76, 0.068], dtype=np.float64), 0.15, 0.13, 0.052, SEA_DEEP, yaw=0.4)
    return mesh


def build_sanctuary_kneeling_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.74
        mesh.add_box(lx - 0.075, 0.0, -0.22, lx + 0.075, 0.09, 0.22, OAK_MID)
        mesh.add_box(lx - 0.052, 0.075, -0.17, lx + 0.052, 0.42, 0.17, OAK_PALE)
    mesh.add_box(-0.78, 0.17, -0.048, 0.78, 0.25, 0.048, OAK_MID)
    mesh.add_box(-0.95, 0.39, -0.24, 0.95, 0.48, 0.24, OAK_PALE, BLANKET_CREAM, OAK_MID)
    return mesh


def build_cirdan_spring_bath() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_prism_xz(mesh, 0.0, 0.0, 0.0, 0.12, 1.55, STONE_GREY, 8)
    _add_oct_wall(mesh, 0.10, 0.30, 0.88, 1.44, MARBLE_VEIN, 8, phase=0.0)
    _add_oct_wall(mesh, 0.28, 0.52, 1.18, 1.50, MARBLE_WHITE, 8, phase=math.tau / 16.0)
    _add_prism_xz(mesh, 0.0, 0.0, 0.082, 0.44, 1.24, WATER_CLEAR, 8)
    _add_prism_xz(mesh, 0.0, -0.10, 0.42, 0.454, 0.62, FOAM_WHITE, 8)
    mesh.add_octa_cluster(np.array([0.0, 0.54, -1.16], dtype=np.float64), 0.52, 0.34, 0.38, STONE_GREY, yaw=0.25)
    mesh.add_octa_cluster(np.array([-0.28, 0.50, -1.12], dtype=np.float64), 0.28, 0.26, 0.26, MOSS_STONE, yaw=0.6)
    mesh.add_octa_cluster(np.array([0.30, 0.48, -1.10], dtype=np.float64), 0.26, 0.24, 0.24, STONE_DARK, yaw=0.9)
    cascade = [
        np.array([0.0, 0.72, -1.04], dtype=np.float64),
        np.array([0.0, 0.62, -0.84], dtype=np.float64),
        np.array([0.0, 0.43, -0.66], dtype=np.float64),
    ]
    mesh.add_tube(cascade, [0.11, 0.13, 0.16], 8, lambda _s, _i: RADIANCE_BLUE)
    for k, (sx, sz, rad) in enumerate(((-1.26, 0.68, 0.22), (1.28, 0.62, 0.20), (-0.72, 1.24, 0.18), (0.88, -1.08, 0.24))):
        mesh.add_octa_cluster(np.array([sx, 0.19, sz], dtype=np.float64), rad, rad * 0.68, rad * 0.85, MOSS_STONE if k % 2 else STONE_DARK, yaw=0.4 * k)
    return mesh


def build_cirdan_flower_bush() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.85, 0.0, -0.45, 0.85, 0.16, 0.45, MARBLE_VEIN, MARBLE_WHITE, STONE_GREY)
    mesh.add_box(-0.79, 0.14, -0.39, 0.79, 0.24, 0.39, SOIL_RICH)
    for k, (bx, bz, rx, ry, rz, col) in enumerate((
        (-0.46, 0.0, 0.36, 0.30, 0.34, LEAF_DEEP),
        (0.0, 0.04, 0.42, 0.34, 0.36, LEAF_MID),
        (0.46, -0.02, 0.36, 0.30, 0.34, LEAF_DEEP),
        (-0.22, -0.10, 0.28, 0.29, 0.27, LEAF_LIGHT),
        (0.24, 0.10, 0.28, 0.28, 0.27, LEAF_LIGHT),
    )):
        mesh.add_octa_cluster(np.array([bx, 0.36, bz], dtype=np.float64), rx, ry, rz, col, yaw=0.35 * k)
    for k, (fx, fy, fz) in enumerate((
        (-0.46, 0.38, 0.06), (-0.36, 0.48, -0.06), (-0.14, 0.53, 0.15),
        (0.06, 0.54, -0.10), (0.28, 0.50, 0.14), (0.44, 0.38, -0.02),
        (-0.02, 0.44, 0.22), (0.34, 0.41, -0.16),
    )):
        fc = FLOWER_WHITE if k % 2 == 0 else FLOWER_YELLOW
        mesh.add_octa_cluster(np.array([fx, fy, fz], dtype=np.float64), 0.095, 0.105, 0.095, fc, yaw=0.5 * k)
    return mesh


def build_cirdan_banquet_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 1.48
        mesh.add_box(px - 0.14, 0.0, -0.58, px + 0.14, 0.12, 0.58, OAK_DARK)
        mesh.add_box(px - 0.10, 0.10, -0.44, px + 0.10, 0.68, 0.44, OAK_MID)
        mesh.add_box(px - 0.13, 0.62, -0.54, px + 0.13, 0.72, 0.54, OAK_DARK)
    mesh.add_box(-1.56, 0.20, -0.08, 1.56, 0.30, 0.08, OAK_DARK)
    mesh.add_box(-1.86, 0.64, -0.52, 1.86, 0.74, 0.52, OAK_MID)
    mesh.add_box(-2.10, 0.72, -0.68, 2.10, 0.808, 0.68, OAK_PALE, OAK_MID, OAK_DARK)
    mesh.add_box(-1.98, 0.79, -0.22, 1.98, 0.820, 0.22, RUNNER_BLUE)
    for gx in (-1.88, 1.82):
        mesh.add_box(gx, 0.796, -0.20, gx + 0.06, 0.828, 0.20, BRASS)
    return mesh


def build_cirdan_oak_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 0.80
        mesh.add_box(px - 0.08, 0.0, -1.14, px + 0.08, 1.30, -0.98, OAK_DARK)
        mesh.add_octa_cluster(np.array([px, 1.32, -1.06], dtype=np.float64), 0.095, 0.075, 0.095, BRASS, yaw=0.4)
        mesh.add_box(px - 0.08, 0.0, 0.98, px + 0.08, 0.76, 1.14, OAK_DARK)
        mesh.add_box(px - 0.055, 0.22, -1.00, px + 0.055, 0.42, 1.00, OAK_MID)
    mesh.add_box(-0.78, 0.24, -1.12, 0.78, 1.18, -1.00, OAK_MID, OAK_PALE, OAK_DARK)
    mesh.add_box(-0.62, 0.92, -1.03, 0.62, 1.24, -0.98, OAK_PALE)
    mesh.add_box(-0.78, 0.20, 1.00, 0.78, 0.68, 1.12, OAK_MID, OAK_PALE, OAK_DARK)
    mesh.add_box(-0.76, 0.34, -1.02, 0.76, 0.58, 1.02, BLANKET_CREAM)
    mesh.add_box(-0.84, 0.44, -0.26, 0.84, 0.64, 1.04, BLANKET_NAVY)
    mesh.add_box(-0.86, 0.48, 0.24, 0.86, 0.66, 1.06, BLANKET_BURGUNDY)
    mesh.add_box(-0.74, 0.56, 0.42, 0.74, 0.676, 0.96, BRASS)
    for px in (-0.38, 0.38):
        mesh.add_box(px - 0.30, 0.56, -0.94, px + 0.30, 0.76, -0.54, BLANKET_CREAM)
    return mesh


def build_cirdan_tapestry() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.08, 0.02, -0.20, 1.08, 2.02, 0.02, TAPESTRY_BLUE)
    for bx in (-0.82, 0.82):
        mesh.add_box(bx - 0.06, 1.94, -0.18, bx + 0.06, 2.12, 0.11, BRONZE_DARK)
    _add_rod(mesh, (-1.15, 2.04, 0.06), (1.15, 2.04, 0.06), 0.045, BRONZE, 8)
    for sx in (-1.0, 1.0):
        mesh.add_octa_cluster(np.array([sx * 1.15, 2.04, 0.06], dtype=np.float64), 0.09, 0.11, 0.09, BRASS, yaw=0.3)
    mesh.add_box(-1.02, 0.12, 0.01, 1.02, 1.96, 0.062, TAPESTRY_CRIMSON)
    mesh.add_box(-0.84, 0.28, 0.044, 0.84, 1.80, 0.086, TAPESTRY_BLUE)
    mesh.add_box(-0.34, 0.76, 0.072, 0.34, 1.00, 0.122, MARBLE_WHITE)
    mesh.add_box(-0.10, 0.96, 0.078, 0.10, 1.54, 0.132, BRASS)
    mesh.add_box(-0.46, 1.08, 0.084, 0.46, 1.46, 0.144, FOAM_WHITE)
    for k in range(9):
        tx = -0.96 + k * 0.24
        mesh.add_box(tx - 0.042, 0.0, 0.002, tx + 0.042, 0.16, 0.074, BRASS)
    return mesh


def build_seagull_bar_counter() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.62, 0.0, -0.44, 1.62, 0.11, 0.44, OAK_DARK)
    mesh.add_box(-1.58, 0.09, -0.22, 1.58, 1.04, 0.38, WHITE_PAINT, WHITE_SHADE, OAK_DARK)
    for px in (-1.20, -0.40, 0.40, 1.20):
        mesh.add_box(px - 0.055, 0.13, 0.34, px + 0.055, 1.00, 0.43, WHITE_SHADE)
    mesh.add_box(-0.32, 0.56, 0.36, 0.32, 0.78, 0.45, MARBLE_WHITE)
    mesh.add_box(-0.12, 0.52, 0.41, 0.12, 0.68, 0.49, SEA_DEEP)
    _add_rod(mesh, (-1.52, 0.18, 0.49), (1.52, 0.18, 0.49), 0.032, BRASS, 8)
    for fx in (-1.20, 0.0, 1.20):
        mesh.add_box(fx - 0.03, 0.15, 0.35, fx + 0.03, 0.21, 0.51, BRONZE_DARK)
    mesh.add_box(-1.52, 0.12, -0.42, 1.52, 0.22, -0.18, OAK_MID)
    for cx in (-0.82, 0.82):
        mesh.add_box(cx - 0.34, 0.20, -0.44, cx + 0.34, 0.78, -0.14, OAK_DARK)
        for hy in (0.34, 0.62):
            mesh.add_box(cx - 0.355, hy, -0.455, cx + 0.355, hy + 0.045, -0.125, BRASS)
    mesh.add_box(-1.70, 1.02, -0.525, 1.70, 1.12, 0.525, OAK_PALE, OAK_MID, OAK_DARK)
    return mesh


def build_seagull_tall_clock() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.52, 0.0, -0.31, 0.52, 0.20, 0.31, OAK_DARK)
    mesh.add_box(-0.46, 0.18, -0.27, 0.46, 0.62, 0.27, OAK_MID)
    mesh.add_box(-0.36, 0.60, -0.24, 0.36, 1.72, 0.14, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.28 - 0.068, 0.588, 0.10, sx * 0.28 + 0.068, 1.732, 0.24, OAK_MID)
    mesh.add_box(-0.18, 0.72, 0.06, 0.18, 1.60, 0.16, IRON_DARK)
    _add_rod(mesh, (0.0, 1.56, 0.19), (0.0, 0.90, 0.19), 0.018, BRASS, 6)
    mesh.add_extruded_xy(_ring_xy(0.0, 0.88, 0.11, 0.11, 12), 0.15, 0.23, BRASS)
    mesh.add_box(-0.46, 1.70, -0.27, 0.46, 2.50, 0.27, OAK_MID)
    mesh.add_extruded_xy(_ring_xy(0.0, 2.12, 0.29, 0.29, 16), 0.24, 0.286, BRONZE)
    mesh.add_extruded_xy(_ring_xy(0.0, 2.12, 0.24, 0.24, 16), 0.26, 0.296, DIAL_CREAM)
    mesh.add_box(-0.018, 2.092, 0.282, 0.018, 2.31, 0.310, IRON_DARK)
    mesh.add_box(-0.01, 2.102, 0.290, 0.15, 2.138, 0.316, IRON_DARK)
    mesh.add_box(-0.50, 2.48, -0.30, 0.50, 2.60, 0.30, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.26 - 0.16, 2.58, -0.24, sx * 0.26 + 0.16, 2.74, 0.24, OAK_MID)
    _add_prism_xz(mesh, 0.0, 0.0, 2.58, 2.76, 0.06, BRASS, 8)
    mesh.add_octa_cluster(np.array([0.0, 2.79, 0.0], dtype=np.float64), 0.06, 0.06, 0.06, BRASS, yaw=0.4)
    return mesh


def build_seagull_white_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.98
        mesh.add_box(lx - 0.06, 0.0, 0.20, lx + 0.06, 0.66, 0.32, WHITE_PAINT)
        mesh.add_box(lx - 0.06, 0.0, -0.32, lx + 0.06, 0.90, -0.20, WHITE_PAINT)
        mesh.add_box(lx - 0.068, 0.62, -0.31, lx + 0.068, 0.70, 0.34, WHITE_SHADE)
    mesh.add_box(-1.02, 0.14, -0.25, 1.02, 0.22, -0.17, WHITE_SHADE)
    mesh.add_box(-1.10, 0.40, -0.29, 1.10, 0.48, 0.31, OAK_PALE, WHITE_PAINT, OAK_MID)
    mesh.add_box(-1.055, 0.84, -0.34, 1.055, 0.94, -0.19, WHITE_PAINT)
    for k in range(7):
        bx = -0.84 + k * 0.28
        mesh.add_box(bx - 0.05, 0.46, -0.31, bx + 0.05, 0.86, -0.22, WHITE_SHADE)
    return mesh


def build_seagull_sailor_table() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_prism_xz(mesh, 0.0, 0.0, 0.0, 0.12, 0.46, OAK_DARK, 8)
    for k in range(4):
        ang = math.tau * k / 4.0 + math.pi * 0.25
        _add_rod(mesh, (0.0, 0.18, 0.0), (0.56 * math.cos(ang), 0.07, 0.56 * math.sin(ang)), 0.06, OAK_DARK, 6)
    _add_prism_xz(mesh, 0.0, 0.0, 0.10, 0.70, 0.18, OAK_MID, 8)
    _add_prism_xz(mesh, 0.0, 0.0, 0.68, 0.77, 0.76, OAK_PALE, 8)
    _add_prism_xz(mesh, 0.0, 0.0, 0.74, 0.782, 0.22, BRASS, 8)
    return mesh


def build_seagull_reception_desk() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.34, 0.0, -0.40, 1.34, 0.11, 0.40, OAK_DARK)
    mesh.add_box(-1.30, 0.09, -0.36, 1.30, 1.04, 0.36, WHITE_PAINT, WHITE_SHADE, OAK_DARK)
    for px in (-0.98, -0.32, 0.32, 0.98):
        mesh.add_box(px - 0.05, 0.13, 0.32, px + 0.05, 1.00, 0.42, WHITE_SHADE)
    mesh.add_box(-1.40, 1.02, -0.46, 1.40, 1.12, 0.46, OAK_PALE, OAK_MID, OAK_DARK)
    mesh.add_box(0.18, 1.10, -0.22, 1.06, 1.24, 0.24, OAK_DARK)
    mesh.add_box(0.26, 1.22, -0.14, 0.98, 1.28, 0.16, PARCHMENT)
    _add_prism_xz(mesh, -0.32, 0.04, 1.10, 1.22, 0.055, BRASS, 8)
    mesh.add_box(-1.32, 1.10, -0.42, -0.52, 1.88, -0.12, OAK_MID)
    mesh.add_box(-1.26, 1.24, -0.16, -0.58, 1.30, -0.06, OAK_DARK)
    mesh.add_box(-1.26, 1.56, -0.16, -0.58, 1.62, -0.06, OAK_DARK)
    for kx in (-1.12, -0.92, -0.72):
        mesh.add_box(kx - 0.022, 1.38, -0.14, kx + 0.022, 1.58, -0.075, BRASS)
    return mesh


def build_seagull_chess_table() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_prism_xz(mesh, 0.0, 0.0, 0.0, 0.12, 0.46, MARBLE_VEIN, 8)
    _add_prism_xz(mesh, 0.0, 0.0, 0.10, 0.24, 0.34, MARBLE_WHITE, 8)
    _add_prism_xz(mesh, 0.0, 0.0, 0.22, 0.72, 0.16, MARBLE_WHITE, 10)
    mesh.add_box(-0.59, 0.70, -0.59, 0.59, 0.778, 0.59, MARBLE_VEIN, MARBLE_WHITE, MARBLE_SHADE)
    mesh.add_box(-0.48, 0.76, -0.48, 0.48, 0.792, 0.48, IVORY)
    sq = 0.12
    for row in range(8):
        for col in range(8):
            if (row + col) % 2 == 1:
                x0 = -0.48 + col * sq
                z0 = -0.48 + row * sq
                mesh.add_box(x0 + 0.006, 0.772, z0 + 0.006, x0 + sq - 0.006, 0.802, z0 + sq - 0.006, SLATE_DARK)
    for side_z, col in ((-0.36, IVORY), (0.36, EBONY)):
        for i in range(6):
            px = -0.30 + i * 0.12
            ph = 0.88 if i in (2, 3) else 0.855
            _add_prism_xz(mesh, px, side_z, 0.78, ph, 0.028, col, 6)
    return mesh


def build_seagull_luggage_rack() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.188, 0.012, -0.40, 1.188, 1.768, -0.26, OAK_MID)
    for px in (-1.14, -0.02, 1.14):
        mesh.add_box(px - 0.06, 0.0, -0.28, px + 0.06, 1.756, 0.36, OAK_DARK)
    for sy in (0.06, 0.68, 1.28, 1.72):
        mesh.add_box(-1.18, sy, -0.30, 1.18, sy + 0.06, 0.38, OAK_PALE)
    mesh.add_box(-1.02, 0.10, -0.20, -0.14, 0.56, 0.32, LEATHER_BROWN)
    mesh.add_box(-0.76, 0.108, -0.208, -0.70, 0.568, 0.332, BRASS)
    mesh.add_box(0.14, 0.10, -0.18, 0.98, 0.52, 0.28, OAK_DARK)
    mesh.add_box(0.52, 0.108, -0.188, 0.58, 0.528, 0.292, BRASS)
    mesh.add_box(-0.96, 0.72, -0.18, -0.18, 1.12, 0.26, CANVAS_PACK)
    mesh.add_box(0.18, 0.72, -0.20, 0.94, 1.08, 0.24, LEATHER_TAN)
    mesh.add_box(-0.88, 1.32, -0.18, -0.22, 1.66, 0.26, LEATHER_BROWN)
    mesh.add_box(0.22, 1.32, -0.16, 0.88, 1.62, 0.24, CANVAS_PACK)
    return mesh


def build_starlight_bard_dais() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.40, 0.0, -1.05, 1.40, 0.14, 1.05, MARBLE_VEIN, MARBLE_WHITE, STONE_GREY)
    mesh.add_box(-1.26, 0.12, -0.92, 1.26, 0.28, 0.92, MARBLE_WHITE)
    _add_prism_xz(mesh, 0.0, 0.08, 0.25, 0.294, 0.62, STAR_SILVER, 8)
    _add_prism_xz(mesh, 0.0, 0.08, 0.27, 0.308, 0.32, SEA_AQUA, 4)
    mesh.add_box(-1.22, 0.248, -0.90, 1.22, 0.42, -0.56, MARBLE_VEIN, MARBLE_WHITE, STONE_GREY)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 1.12 - 0.126, 0.26, -0.60, sx * 1.12 + 0.126, 0.40, -0.32, MARBLE_WHITE)
    return mesh


def build_starlight_plaza_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.84
        mesh.add_box(lx - 0.14, 0.0, -0.31, lx + 0.14, 0.12, 0.31, MARBLE_VEIN)
        mesh.add_box(lx - 0.10, 0.10, -0.26, lx + 0.10, 0.50, 0.26, MARBLE_WHITE)
        mesh.add_octa_cluster(np.array([lx, 0.32, 0.27], dtype=np.float64), 0.06, 0.06, 0.04, STAR_SILVER, yaw=0.4)
    mesh.add_box(-0.88, 0.22, -0.06, 0.88, 0.30, 0.06, MARBLE_VEIN)
    mesh.add_box(-1.05, 0.46, -0.33, 1.05, 0.56, 0.33, OAK_PALE, WHITE_PAINT, OAK_MID)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "single", builder, what, item_no)


def _spec_multi(piece_id: str, filename: str, shape: str, builder, what: str, item_no: int) -> tuple:
    return (piece_id, filename, shape, "multi", builder, what, item_no)


SPECS = (
    _spec_multi(
        "harlond_sanctuary_radiance_font",
        "sanctuary-radiance-font.glb",
        "post",
        build_sanctuary_radiance_font,
        "octagonal marble sanctuary font holding a glowing pale-blue sea-crystal orb for Acolytes' Sanctuary (17877)",
        1,
    ),
    _spec_single(
        "harlond_sanctuary_calm_sea_panel",
        "sanctuary-calm-sea-panel.glb",
        "panel",
        build_sanctuary_calm_sea_panel,
        "framed ocean relief panel depicting gentle calm sea ripples for Acolytes' Sanctuary (17877)",
        2,
    ),
    _spec_single(
        "harlond_sanctuary_maelstrom_panel",
        "sanctuary-maelstrom-panel.glb",
        "panel",
        build_sanctuary_maelstrom_panel,
        "framed ocean relief panel depicting a raging maelstrom for Acolytes' Sanctuary (17877)",
        3,
    ),
    _spec_single(
        "harlond_sanctuary_kneeling_bench",
        "sanctuary-kneeling-bench.glb",
        "block",
        build_sanctuary_kneeling_bench,
        "simple pale-oak meditation bench for Acolytes' Sanctuary (17877)",
        4,
    ),
    _spec_single(
        "harlond_cirdan_spring_bath",
        "cirdan-spring-bath.glb",
        "block",
        build_cirdan_spring_bath,
        "octagonal marble and stone natural-spring private bath with rock spout for Cirdan's Private Spring (1690)",
        5,
    ),
    _spec_single(
        "harlond_cirdan_flower_bush",
        "cirdan-flower-bush.glb",
        "bush",
        build_cirdan_flower_bush,
        "low stone garden bed with leafy bush and white and yellow flowers for Cirdan's Private Spring (1690)",
        6,
    ),
    _spec_single(
        "harlond_cirdan_banquet_table",
        "cirdan-banquet-table.glb",
        "block",
        build_cirdan_banquet_table,
        "grand solid-oak banquet table with woven blue runner for Cirdan's Home (1691)",
        7,
    ),
    _spec_single(
        "harlond_cirdan_oak_bed",
        "cirdan-oak-bed.glb",
        "block",
        build_cirdan_oak_bed,
        "sturdy solid-oak bed with warm layered blankets and carved headboard for Cirdan's Home (1691)",
        8,
    ),
    _spec_single(
        "harlond_cirdan_tapestry",
        "cirdan-tapestry.glb",
        "panel",
        build_cirdan_tapestry,
        "colourful woven Havens swan-ship tapestry on bronze rod for Cirdan's Home (1691)",
        9,
    ),
    _spec_single(
        "harlond_seagull_bar_counter",
        "seagull-bar-counter.glb",
        "block",
        build_seagull_bar_counter,
        "white-painted maritime tavern bar counter with brass footrail and rear casks for Seagull Inn (1672)",
        10,
    ),
    _spec_single(
        "harlond_seagull_tall_clock",
        "seagull-tall-clock.glb",
        "post",
        build_seagull_tall_clock,
        "huge standing maritime tallcase clock with cream dial and pendulum for Seagull Inn (1672)",
        11,
    ),
    _spec_single(
        "harlond_seagull_white_bench",
        "seagull-white-bench.glb",
        "block",
        build_seagull_white_bench,
        "white-painted coastal slatted settle bench for Seagull Inn (1672)",
        12,
    ),
    _spec_single(
        "harlond_seagull_sailor_table",
        "seagull-sailor-table.glb",
        "block",
        build_seagull_sailor_table,
        "octagonal maritime oak table with brass compass inlay for Seagull Inn (1672)",
        13,
    ),
    _spec_single(
        "harlond_seagull_reception_desk",
        "seagull-reception-desk.glb",
        "block",
        build_seagull_reception_desk,
        "white-painted reception desk with guest register lectern and brass key rack for Seagull Reception (1675)",
        14,
    ),
    _spec_single(
        "harlond_seagull_chess_table",
        "seagull-chess-table.glb",
        "block",
        build_seagull_chess_table,
        "marble pedestal chessboard table with ivory and ebony pieces for Seagull Reception (1675)",
        15,
    ),
    _spec_single(
        "harlond_seagull_luggage_rack",
        "seagull-luggage-rack.glb",
        "block",
        build_seagull_luggage_rack,
        "travellers' luggage stowage rack filled with trunks and packs for Seagull Reception (1675)",
        16,
    ),
    _spec_single(
        "harlond_starlight_bard_dais",
        "starlight-bard-dais.glb",
        "block",
        build_starlight_bard_dais,
        "ornate stepped marble bard dais with eight-pointed star inlay for Starlight Square (1679)",
        17,
    ),
    _spec_single(
        "harlond_starlight_plaza_bench",
        "starlight-plaza-bench.glb",
        "block",
        build_starlight_plaza_bench,
        "ornate carved marble and pale-timber listening bench for Starlight Square (1679)",
        18,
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
