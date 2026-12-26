from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import (
    ROOT,
    WatertightMesh,
    srgb_hex,
    write_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "forlond_details"
GENERATOR = "tools/house_lab/forlond_details.py"

WHITE_WOOD = srgb_hex("#ebe9e1")
WHITE_SHADE = srgb_hex("#cfcdc4")
PALE_TIMBER = srgb_hex("#cdb896")
PALE_OAK = srgb_hex("#9d8360")
DARK_OAK = srgb_hex("#5a4630")
CANVAS = srgb_hex("#f4f0e4")
CANVAS_SHADE = srgb_hex("#ded7c3")
GOLD_TRIM = srgb_hex("#c9a24b")
GOLD_BRIGHT = srgb_hex("#e0bc5c")
BRONZE = srgb_hex("#8d6b3c")
SILVER_ROPE = srgb_hex("#c5cbd2")
SILVER_DARK = srgb_hex("#959da6")
ADAMANTINE = srgb_hex("#353942")
SAPPHIRE_GOLD = srgb_hex("#d4af4c")
JET = srgb_hex("#15161a")
CRYSTAL_LAMP = srgb_hex("#d8ecff")
RUDDER_BLACK = srgb_hex("#23252a")
MARBLE_WHITE = srgb_hex("#e8eae6")
MARBLE_VEIN = srgb_hex("#c9d0d2")
CUSHION_BLUE = srgb_hex("#7f9db5")
CUSHION_LIGHT = srgb_hex("#9bb6cb")
SEA_DEEP = srgb_hex("#1d466d")
SEA_STORM = srgb_hex("#2b638f")
SEA_AQUA = srgb_hex("#68a7b8")
FOAM_WHITE = srgb_hex("#e6f0f2")
PARCHMENT = srgb_hex("#dccba5")
MAP_COAST = srgb_hex("#4c6b78")
CRYSTAL_GLASS = srgb_hex("#c8e4ef")
HEMP_ROPE = srgb_hex("#a9946e")
HEMP_DARK = srgb_hex("#826f4e")
CORK = srgb_hex("#b58c5a")
FISH_SILVER = srgb_hex("#8fa4b2")
TORCH_IRON = srgb_hex("#2c2f36")
FLAME_AMBER = srgb_hex("#d98c36")
HULL_PATCH = srgb_hex("#6b5036")
FRESH_PLANK = srgb_hex("#d7c19e")


def _ring_xy(cx: float, cy: float, rx: float, ry: float, sides: int = 8) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cy + ry * math.sin(math.tau * i / sides)) for i in range(sides)]


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 10) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _add_collar(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 0.94, col * 0.85)


def _add_band_z(mesh: WatertightMesh, cx: float, cy: float, z0: float, z1: float, radius: float, col: np.ndarray, sides: int = 8) -> None:
    mesh.add_extruded_xy(_ring_xy(cx, cy, radius, radius, sides), z0, z1, col, col * 0.92)


def _add_stay(mesh: WatertightMesh, p0: tuple[float, float, float], p1: tuple[float, float, float], rad: float, col: np.ndarray) -> None:
    mesh.add_tube(
        [np.array(p0, dtype=np.float64), np.array(p1, dtype=np.float64)],
        [rad, rad],
        6,
        lambda _s, _i, c=col: c,
    )


def _add_cleat(mesh: WatertightMesh, cx: float, cz: float, top_y: float = 0.28) -> None:
    mesh.add_box(cx - 0.16, 0.0, cz - 0.16, cx + 0.16, 0.14, cz + 0.16, PALE_OAK, PALE_TIMBER, DARK_OAK)
    mesh.add_box(cx - 0.11, 0.12, cz - 0.11, cx + 0.11, top_y, cz + 0.11, BRONZE)


def build_white_ship_mainmast() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.46, 0.46, 0.22, 0.46, PALE_OAK, PALE_TIMBER, DARK_OAK)
    mesh.add_box(-0.34, 0.20, -0.34, 0.34, 0.40, 0.34, WHITE_SHADE, WHITE_WOOD, DARK_OAK)
    mast_pts = [
        np.array([0.0, 0.14, 0.0], dtype=np.float64),
        np.array([0.0, 2.40, 0.0], dtype=np.float64),
        np.array([0.0, 5.20, 0.0], dtype=np.float64),
        np.array([0.0, 7.60, 0.0], dtype=np.float64),
        np.array([0.0, 9.42, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(mast_pts, [0.25, 0.22, 0.18, 0.14, 0.105], 12, lambda s, _i: WHITE_WOOD if s % 2 == 0 else WHITE_SHADE)
    for y0, y1, rad in ((0.42, 0.56, 0.265), (3.15, 3.29, 0.225), (6.52, 6.66, 0.18), (8.94, 9.08, 0.145), (9.32, 9.46, 0.13)):
        _add_collar(mesh, 0.0, 0.0, y0, y1, rad, BRONZE, 12)
    mesh.add_box(-0.04, 6.68, -0.16, 0.30, 6.92, 0.16, BRONZE)
    yard_pts = [
        np.array([0.22, 6.80, -4.15], dtype=np.float64),
        np.array([0.22, 6.80, -1.60], dtype=np.float64),
        np.array([0.22, 6.80, 1.60], dtype=np.float64),
        np.array([0.22, 6.80, 4.15], dtype=np.float64),
    ]
    mesh.add_tube(yard_pts, [0.082, 0.118, 0.118, 0.082], 10, lambda _s, _i: PALE_TIMBER)
    for z_end in (-4.18, 4.02):
        _add_band_z(mesh, 0.22, 6.80, z_end, z_end + 0.16, 0.102, BRONZE, 8)
    sail_pts = [
        np.array([0.36, 6.46, -3.72], dtype=np.float64),
        np.array([0.36, 6.41, -2.45], dtype=np.float64),
        np.array([0.36, 6.44, -1.20], dtype=np.float64),
        np.array([0.36, 6.39, 0.0], dtype=np.float64),
        np.array([0.36, 6.44, 1.20], dtype=np.float64),
        np.array([0.36, 6.41, 2.45], dtype=np.float64),
        np.array([0.36, 6.46, 3.72], dtype=np.float64),
    ]
    mesh.add_tube(sail_pts, [0.15, 0.24, 0.19, 0.26, 0.19, 0.24, 0.15], 8, lambda s, _i: CANVAS if s % 2 == 0 else CANVAS_SHADE)
    for bz in (-3.05, -1.82, -0.60, 0.60, 1.82, 3.05):
        _add_band_z(mesh, 0.36, 6.43, bz - 0.045, bz + 0.045, 0.275, GOLD_TRIM, 8)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            bx, bz = sx * 1.18, sz * 1.12
            _add_cleat(mesh, bx, bz, 0.28)
            _add_stay(mesh, (bx, 0.26, bz), (sx * 0.11, 8.70, sz * 0.11), 0.026, SILVER_ROPE)
        for ry in (1.40, 2.25, 3.10, 3.95, 4.80, 5.65, 6.50):
            frac = (ry - 0.26) / (8.70 - 0.26)
            rx = sx * (1.18 + (0.11 - 1.18) * frac)
            rz = 1.12 + (0.11 - 1.12) * frac
            _add_stay(mesh, (rx, ry, -rz), (rx, ry, rz), 0.016, GOLD_TRIM)
    _add_collar(mesh, 0.0, 0.0, 9.14, 9.26, 0.23, SILVER_DARK, 8)
    _add_collar(mesh, 0.0, 0.0, 9.26, 9.66, 0.14, CRYSTAL_LAMP, 8)
    _add_collar(mesh, 0.0, 0.0, 9.66, 9.80, 0.20, GOLD_TRIM, 8)
    return mesh


def build_white_ship_mizzen() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.34, 0.0, -0.34, 0.34, 0.22, 0.34, PALE_OAK, PALE_TIMBER, DARK_OAK)
    mesh.add_box(-0.25, 0.20, -0.25, 0.25, 0.36, 0.25, WHITE_SHADE, WHITE_WOOD, DARK_OAK)
    mast_pts = [
        np.array([0.0, 0.12, 0.0], dtype=np.float64),
        np.array([0.0, 2.60, 0.0], dtype=np.float64),
        np.array([0.0, 5.10, 0.0], dtype=np.float64),
        np.array([0.0, 7.12, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(mast_pts, [0.19, 0.16, 0.125, 0.095], 10, lambda s, _i: WHITE_WOOD if s % 2 == 0 else WHITE_SHADE)
    for y0, y1, rad in ((0.38, 0.50, 0.205), (3.10, 3.22, 0.168), (5.84, 5.96, 0.132), (7.02, 7.16, 0.118)):
        _add_collar(mesh, 0.0, 0.0, y0, y1, rad, BRONZE, 10)
    mesh.add_box(-0.04, 5.88, -0.14, 0.24, 6.08, 0.14, BRONZE)
    yard_pts = [
        np.array([0.18, 4.46, -2.35], dtype=np.float64),
        np.array([0.18, 6.00, 0.0], dtype=np.float64),
        np.array([0.18, 7.50, 2.25], dtype=np.float64),
    ]
    mesh.add_tube(yard_pts, [0.064, 0.092, 0.068], 8, lambda _s, _i: PALE_TIMBER)
    sail_pts = [
        np.array([0.30, 4.24, -2.18], dtype=np.float64),
        np.array([0.30, 4.98, -1.05], dtype=np.float64),
        np.array([0.30, 5.72, 0.05], dtype=np.float64),
        np.array([0.30, 6.46, 1.15], dtype=np.float64),
        np.array([0.30, 7.18, 2.12], dtype=np.float64),
    ]
    mesh.add_tube(sail_pts, [0.12, 0.19, 0.22, 0.17, 0.10], 8, lambda s, _i: CANVAS if s % 2 == 0 else CANVAS_SHADE)
    for frac in (0.18, 0.42, 0.66, 0.86):
        sy = 4.24 + (7.18 - 4.24) * frac
        sz = -2.18 + (2.12 + 2.18) * frac
        _add_stay(mesh, (0.18, sy + 0.18, sz), (0.32, sy - 0.12, sz), 0.022, SILVER_ROPE)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            bx, bz = sx * 0.94, sz * 0.72
            _add_cleat(mesh, bx, bz, 0.26)
            _add_stay(mesh, (bx, 0.24, bz), (sx * 0.08, 6.62, sz * 0.08), 0.022, SILVER_ROPE)
    _add_collar(mesh, 0.0, 0.0, 7.16, 7.42, 0.11, CRYSTAL_LAMP, 8)
    _add_collar(mesh, 0.0, 0.0, 7.42, 7.60, 0.15, GOLD_TRIM, 8)
    return mesh


def build_white_ship_helm() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-1.92, -1.02, 1.02, 1.92):
        top = 1.34 if abs(px) > 1.5 else 1.04
        mesh.add_box(px - 0.09, 0.0, -0.66, px + 0.09, top, -0.50, WHITE_WOOD, WHITE_WOOD, WHITE_SHADE)
        if abs(px) > 1.5:
            _add_collar(mesh, px, -0.58, 1.34, 1.54, 0.11, CRYSTAL_LAMP, 8)
            _add_collar(mesh, px, -0.58, 1.54, 1.65, 0.145, GOLD_TRIM, 8)
    mesh.add_box(-2.06, 0.96, -0.68, 2.06, 1.08, -0.48, PALE_TIMBER, WHITE_WOOD, PALE_OAK)
    mesh.add_box(-1.98, 0.44, -0.63, 1.98, 0.54, -0.53, WHITE_SHADE)
    mesh.add_box(-0.34, 0.0, -0.44, 0.34, 0.66, -0.06, RUDDER_BLACK)
    mesh.add_box(-0.38, 0.64, -0.48, 0.38, 0.74, -0.02, BRONZE)
    mesh.add_box(-0.26, 0.0, 0.06, 0.26, 1.06, 0.44, PALE_TIMBER, WHITE_WOOD, DARK_OAK)
    mesh.add_box(-0.30, 1.04, 0.02, 0.30, 1.16, 0.48, BRONZE)
    _add_band_z(mesh, 0.0, 1.06, 0.42, 0.62, 0.09, BRONZE, 10)
    wheel_pts = [
        np.array([0.46 * math.cos(math.tau * i / 16), 1.06 + 0.46 * math.sin(math.tau * i / 16), 0.56], dtype=np.float64)
        for i in range(17)
    ]
    mesh.add_tube(wheel_pts, [0.044] * len(wheel_pts), 6, lambda _s, _i: DARK_OAK)
    for k in range(8):
        ang = math.tau * k / 8.0
        ca, sa = math.cos(ang), math.sin(ang)
        mesh.add_tube(
            [np.array([ca * 0.06, 1.06 + sa * 0.06, 0.56], dtype=np.float64), np.array([ca * 0.57, 1.06 + sa * 0.57, 0.56], dtype=np.float64)],
            [0.025, 0.019],
            6,
            lambda _s, _i, c=GOLD_TRIM if k % 2 == 0 else PALE_TIMBER: c,
        )
    return mesh


def build_white_ship_foremast() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.40, 0.0, -0.40, 0.40, 0.22, 0.40, PALE_OAK, PALE_TIMBER, DARK_OAK)
    mesh.add_box(-0.30, 0.20, -0.30, 0.30, 0.38, 0.30, WHITE_SHADE, WHITE_WOOD, DARK_OAK)
    mast_pts = [
        np.array([0.0, 0.12, 0.0], dtype=np.float64),
        np.array([0.0, 2.20, 0.0], dtype=np.float64),
        np.array([0.0, 4.70, 0.0], dtype=np.float64),
        np.array([0.0, 6.80, 0.0], dtype=np.float64),
        np.array([0.0, 8.15, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(mast_pts, [0.22, 0.19, 0.155, 0.125, 0.095], 10, lambda s, _i: WHITE_WOOD if s % 2 == 0 else WHITE_SHADE)
    for y0, y1, rad in ((0.39, 0.51, 0.235), (4.58, 4.70, 0.172), (6.58, 6.70, 0.142), (8.02, 8.16, 0.118)):
        _add_collar(mesh, 0.0, 0.0, y0, y1, rad, BRONZE, 10)
    for yard_y, half_z, sail_r in ((4.90, 3.12, 0.19), (6.90, 2.68, 0.16)):
        mesh.add_box(-0.04, yard_y - 0.10, -0.14, 0.26, yard_y + 0.10, 0.14, BRONZE)
        yard_pts = [
            np.array([0.21, yard_y, -half_z], dtype=np.float64),
            np.array([0.21, yard_y, 0.0], dtype=np.float64),
            np.array([0.21, yard_y, half_z], dtype=np.float64),
        ]
        mesh.add_tube(yard_pts, [0.068, 0.098, 0.068], 8, lambda _s, _i: PALE_TIMBER)
        sail_pts = [
            np.array([0.33, yard_y - 0.30, -half_z * 0.88], dtype=np.float64),
            np.array([0.33, yard_y - 0.35, -half_z * 0.44], dtype=np.float64),
            np.array([0.33, yard_y - 0.37, 0.0], dtype=np.float64),
            np.array([0.33, yard_y - 0.35, half_z * 0.44], dtype=np.float64),
            np.array([0.33, yard_y - 0.30, half_z * 0.88], dtype=np.float64),
        ]
        mesh.add_tube(sail_pts, [sail_r * 0.72, sail_r * 1.05, sail_r * 1.15, sail_r * 1.05, sail_r * 0.72], 8, lambda s, _i: CANVAS if s % 2 == 0 else CANVAS_SHADE)
        for frac in (-0.65, -0.22, 0.22, 0.65):
            bz = half_z * frac
            _add_band_z(mesh, 0.33, yard_y - 0.34, bz - 0.04, bz + 0.04, sail_r * 1.2, GOLD_TRIM, 8)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            bx, bz = sx * 1.08, sz * 1.02
            _add_cleat(mesh, bx, bz, 0.28)
            _add_stay(mesh, (bx, 0.26, bz), (sx * 0.09, 7.62, sz * 0.09), 0.024, SILVER_ROPE)
    mesh.add_box(0.68, 0.0, -1.78, 1.28, 0.48, -1.28, DARK_OAK, PALE_OAK, DARK_OAK)
    mesh.add_box(0.84, 0.46, -1.64, 1.12, 0.62, -1.42, ADAMANTINE)
    for idx in range(3):
        yy = 0.10 + idx * 0.115
        rad = 0.36 - idx * 0.04
        coil = [
            np.array([0.86 + rad * math.cos(math.tau * i / 12.0 + idx * 0.4), yy + 0.004 * (i % 3), -0.34 + rad * math.sin(math.tau * i / 12.0 + idx * 0.4)], dtype=np.float64)
            for i in range(12)
        ]
        mesh.add_tube(coil, [0.048] * len(coil), 6, lambda _s, _i: ADAMANTINE)
    _add_collar(mesh, 0.0, 0.0, 8.16, 8.40, 0.14, GOLD_TRIM, 8)
    return mesh


def build_white_ship_prow() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        bulwark = [
            np.array([sx * 1.88, 0.58, 1.98], dtype=np.float64),
            np.array([sx * 1.48, 0.66, 1.02], dtype=np.float64),
            np.array([sx * 0.92, 0.72, 0.18], dtype=np.float64),
            np.array([sx * 0.34, 0.78, -0.45], dtype=np.float64),
        ]
        mesh.add_tube(bulwark, [0.46, 0.48, 0.50, 0.46], 6, lambda _s, _i: WHITE_SHADE)
        rail = [p + np.array([0.0, 0.44, 0.0], dtype=np.float64) for p in bulwark]
        mesh.add_tube(rail, [0.12, 0.12, 0.12, 0.12], 6, lambda _s, _i: WHITE_WOOD)
        _add_collar(mesh, sx * 1.48, 1.46, 0.0, 0.72, 0.16, SILVER_DARK, 8)
        _add_collar(mesh, sx * 1.48, 1.46, 0.24, 0.46, 0.21, SILVER_ROPE, 8)
        _add_collar(mesh, sx * 1.48, 1.46, 0.70, 0.80, 0.19, GOLD_TRIM, 8)
    stem_pts = [
        np.array([0.0, 0.46, 0.95], dtype=np.float64),
        np.array([0.0, 0.64, 0.15], dtype=np.float64),
        np.array([0.0, 0.96, -0.48], dtype=np.float64),
    ]
    mesh.add_tube(stem_pts, [0.42, 0.36, 0.34], 8, lambda _s, _i: WHITE_WOOD)
    mesh.add_box(-0.56, 0.0, -0.64, 0.56, 0.26, 0.92, WHITE_SHADE, WHITE_WOOD, WHITE_SHADE)
    neck_pts = [
        np.array([0.0, 0.88, -0.32], dtype=np.float64),
        np.array([0.0, 1.48, -0.66], dtype=np.float64),
        np.array([0.0, 2.25, -0.78], dtype=np.float64),
        np.array([0.0, 3.05, -0.64], dtype=np.float64),
        np.array([0.0, 3.74, -0.82], dtype=np.float64),
        np.array([0.0, 4.18, -1.24], dtype=np.float64),
        np.array([0.0, 4.38, -1.62], dtype=np.float64),
    ]
    mesh.add_tube(neck_pts, [0.38, 0.32, 0.26, 0.23, 0.21, 0.215, 0.20], 10, lambda s, _i: WHITE_WOOD if s % 2 == 0 else WHITE_SHADE)
    head_pts = [
        np.array([0.0, 4.40, -1.56], dtype=np.float64),
        np.array([0.0, 4.38, -1.78], dtype=np.float64),
        np.array([0.0, 4.34, -1.94], dtype=np.float64),
    ]
    mesh.add_tube(head_pts, [0.215, 0.19, 0.135], 10, lambda _s, _i: WHITE_WOOD)
    beak_pts = [
        np.array([0.0, 4.33, -1.88], dtype=np.float64),
        np.array([0.0, 4.29, -2.08], dtype=np.float64),
        np.array([0.0, 4.25, -2.25], dtype=np.float64),
    ]
    mesh.add_tube(beak_pts, [0.115, 0.082, 0.036], 8, lambda _s, _i: GOLD_BRIGHT)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.13 - 0.032, 4.37, -1.86, sx * 0.13 + 0.032, 4.45, -1.78, SAPPHIRE_GOLD)
        mesh.add_box(sx * 0.162 - 0.016, 4.39, -1.85, sx * 0.162 + 0.016, 4.43, -1.80, JET)
    return mesh


def build_crystal_tree_column() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.46, 0.0, -0.46, 0.46, 0.20, 0.46, MARBLE_VEIN, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.36, 0.18, -0.36, 0.36, 0.34, 0.36, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    for i in range(4):
        ang = math.tau * i / 4.0 + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        root_pts = [
            np.array([ca * 0.42, 0.16, sa * 0.42], dtype=np.float64),
            np.array([ca * 0.28, 0.50, sa * 0.28], dtype=np.float64),
            np.array([ca * 0.14, 0.88, sa * 0.14], dtype=np.float64),
        ]
        mesh.add_tube(root_pts, [0.10, 0.11, 0.125], 6, lambda _s, _i: MARBLE_VEIN)
    trunk_pts = [
        np.array([0.0, 0.18, 0.0], dtype=np.float64),
        np.array([0.03, 0.96, -0.02], dtype=np.float64),
        np.array([-0.03, 1.78, 0.03], dtype=np.float64),
        np.array([0.02, 2.52, -0.02], dtype=np.float64),
        np.array([0.0, 3.12, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(trunk_pts, [0.25, 0.215, 0.195, 0.21, 0.235], 10, lambda s, _i: MARBLE_WHITE if s % 2 == 0 else MARBLE_VEIN)
    for i in range(4):
        ang = math.tau * i / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        bough_pts = [
            np.array([ca * 0.10, 2.86, sa * 0.10], dtype=np.float64),
            np.array([ca * 0.34, 3.36, sa * 0.34], dtype=np.float64),
            np.array([ca * 0.52, 3.86, sa * 0.52], dtype=np.float64),
        ]
        mesh.add_tube(bough_pts, [0.125, 0.095, 0.068], 7, lambda _s, _i: MARBLE_WHITE)
        mesh.add_octa_cluster(
            np.array([ca * 0.50, 3.84, sa * 0.50], dtype=np.float64),
            0.20,
            0.22,
            0.20,
            MARBLE_VEIN if i % 2 == 0 else MARBLE_WHITE,
            yaw=ang + 0.3,
        )
    mesh.add_octa_cluster(np.array([0.0, 3.88, 0.0], dtype=np.float64), 0.28, 0.20, 0.28, MARBLE_WHITE, yaw=0.4)
    return mesh


def build_crystal_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 0.82
        mesh.add_box(px - 0.13, 0.0, -0.33, px + 0.13, 0.10, 0.33, MARBLE_VEIN, MARBLE_WHITE, MARBLE_VEIN)
        mesh.add_box(px - 0.095, 0.08, -0.285, px + 0.095, 0.40, 0.285, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.74, 0.18, -0.08, 0.74, 0.28, 0.08, MARBLE_VEIN)
    mesh.add_box(-1.05, 0.38, -0.34, 1.05, 0.46, 0.34, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    for idx, (x0, x1, top_y, col) in enumerate((
        (-0.98, -0.34, 0.572, CUSHION_BLUE),
        (-0.32, 0.32, 0.58, CUSHION_LIGHT),
        (0.34, 0.98, 0.572, CUSHION_BLUE),
    )):
        mesh.add_box(x0, 0.44, -0.285 + (idx % 2) * 0.005, x1, top_y, 0.285 - (idx % 2) * 0.005, col)
    return mesh


def build_osse_uinen_sculpture() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.72, 0.0, -0.62, 0.72, 0.22, 0.62, MARBLE_VEIN, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.56, 0.20, -0.46, 0.56, 0.42, 0.46, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    surge_pts = [
        np.array([-0.46, 0.36, 0.28], dtype=np.float64),
        np.array([-0.50, 0.88, 0.02], dtype=np.float64),
        np.array([-0.34, 1.48, -0.18], dtype=np.float64),
        np.array([-0.46, 1.88, -0.02], dtype=np.float64),
    ]
    mesh.add_tube(surge_pts, [0.22, 0.20, 0.17, 0.11], 8, lambda s, _i: SEA_STORM if s < 2 else FOAM_WHITE)
    osse_pts = [
        np.array([-0.24, 0.38, 0.02], dtype=np.float64),
        np.array([-0.26, 1.02, 0.06], dtype=np.float64),
        np.array([-0.22, 1.66, 0.02], dtype=np.float64),
        np.array([-0.20, 2.08, 0.04], dtype=np.float64),
    ]
    mesh.add_tube(osse_pts, [0.23, 0.20, 0.22, 0.14], 9, lambda s, _i: SEA_DEEP if s % 2 == 0 else MARBLE_WHITE)
    mesh.add_octa_cluster(np.array([-0.20, 2.24, 0.04], dtype=np.float64), 0.16, 0.19, 0.16, MARBLE_WHITE, yaw=0.2)
    mesh.add_octa_cluster(np.array([-0.20, 2.40, 0.04], dtype=np.float64), 0.18, 0.10, 0.18, SEA_STORM, yaw=0.5)
    osse_arm = [
        np.array([-0.36, 1.64, 0.04], dtype=np.float64),
        np.array([-0.50, 1.56, 0.16], dtype=np.float64),
        np.array([-0.54, 1.64, 0.22], dtype=np.float64),
    ]
    mesh.add_tube(osse_arm, [0.075, 0.065, 0.055], 6, lambda _s, _i: MARBLE_VEIN)
    _add_collar(mesh, -0.54, 0.22, 0.40, 2.36, 0.036, BRONZE, 8)
    mesh.add_box(-0.69, 2.24, 0.175, -0.39, 2.32, 0.265, BRONZE)
    for dx, top_y in ((-0.125, 2.56), (0.0, 2.65), (0.125, 2.56)):
        mesh.add_tube(
            [np.array([-0.54 + dx, 2.30, 0.22], dtype=np.float64), np.array([-0.54 + dx, top_y, 0.22], dtype=np.float64)],
            [0.028, 0.008],
            6,
            lambda _s, _i: GOLD_TRIM,
        )
    uinen_pts = [
        np.array([0.28, 0.36, -0.04], dtype=np.float64),
        np.array([0.26, 0.98, -0.02], dtype=np.float64),
        np.array([0.22, 1.56, 0.02], dtype=np.float64),
        np.array([0.19, 1.98, 0.03], dtype=np.float64),
    ]
    mesh.add_tube(uinen_pts, [0.22, 0.17, 0.15, 0.115], 9, lambda s, _i: MARBLE_WHITE if s % 2 == 0 else SEA_AQUA)
    mesh.add_octa_cluster(np.array([0.19, 2.13, 0.03], dtype=np.float64), 0.13, 0.16, 0.13, MARBLE_WHITE, yaw=0.6)
    veil_pts = [
        np.array([0.42, 0.44, -0.24], dtype=np.float64),
        np.array([0.44, 1.08, 0.14], dtype=np.float64),
        np.array([0.30, 1.56, 0.24], dtype=np.float64),
        np.array([0.14, 1.84, 0.18], dtype=np.float64),
    ]
    mesh.add_tube(veil_pts, [0.11, 0.10, 0.085, 0.06], 7, lambda s, _i: SEA_AQUA if s % 2 == 0 else FOAM_WHITE)
    return mesh


def build_sea_wave_fresco() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.76, 0.02, -0.30, 1.76, 2.18, 0.05, MARBLE_VEIN)
    mesh.add_box(-1.80, 0.0, -0.04, 1.80, 0.14, 0.11, MARBLE_WHITE)
    mesh.add_box(-1.80, 2.06, -0.04, 1.80, 2.20, 0.11, MARBLE_WHITE)
    mesh.add_box(-1.78, 0.145, -0.03, -1.64, 2.055, 0.10, MARBLE_WHITE)
    mesh.add_box(1.64, 0.145, -0.03, 1.78, 2.055, 0.10, MARBLE_WHITE)
    mesh.add_box(-1.62, 0.15, 0.04, 1.62, 2.05, 0.072, SEA_DEEP)
    for row_idx, (y_base, amp, z_off, rad, col) in enumerate((
        (1.54, 0.24, 0.086, 0.075, SEA_STORM),
        (1.22, 0.28, 0.098, 0.082, SEA_DEEP),
        (1.74, 0.14, 0.112, 0.052, FOAM_WHITE),
    )):
        pts = [
            np.array([
                -1.56 + 3.12 * i / 10.0,
                y_base + amp * math.sin(i * 0.95 + row_idx * 1.1),
                z_off,
            ], dtype=np.float64)
            for i in range(11)
        ]
        mesh.add_tube(pts, [rad] * len(pts), 6, lambda _s, _i, c=col: c)
    for row_idx, (y_base, amp, z_off, rad, col) in enumerate((
        (0.84, 0.10, 0.132, 0.050, SEA_AQUA),
        (0.56, 0.08, 0.146, 0.046, FOAM_WHITE),
        (0.32, 0.06, 0.160, 0.044, SEA_AQUA),
    )):
        pts = [
            np.array([
                -1.54 + 3.08 * i / 10.0,
                y_base + amp * math.cos(i * 0.8 + row_idx * 0.9),
                z_off,
            ], dtype=np.float64)
            for i in range(11)
        ]
        mesh.add_tube(pts, [rad] * len(pts), 6, lambda _s, _i, c=col: c)
    return mesh


def build_glass_map_case() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx, lz = sx * 0.92, sz * 0.46
            mesh.add_box(lx - 0.08, 0.0, lz - 0.08, lx + 0.08, 0.08, lz + 0.08, DARK_OAK)
            mesh.add_box(lx - 0.06, 0.07, lz - 0.06, lx + 0.06, 0.76, lz + 0.06, PALE_OAK)
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.87, 0.22, sz * 0.46 - 0.032, 0.87, 0.285, sz * 0.46 + 0.032, PALE_TIMBER)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.92 - 0.032, 0.295, -0.41, sx * 0.92 + 0.032, 0.355, 0.41, PALE_TIMBER)
    mesh.add_box(-1.02, 0.70, -0.56, 1.02, 0.79, 0.56, PALE_TIMBER, PALE_OAK, DARK_OAK)
    mesh.add_box(-1.05, 0.785, -0.59, 1.05, 0.835, 0.59, PALE_OAK, PALE_TIMBER, PALE_OAK)
    mesh.add_box(-0.96, 0.83, -0.50, 0.96, 0.855, 0.50, PARCHMENT)
    mesh.add_box(-0.84, 0.852, -0.40, -0.24, 0.872, 0.34, MAP_COAST)
    mesh.add_box(0.08, 0.852, -0.14, 0.82, 0.870, 0.14, SEA_AQUA)
    mesh.add_box(0.12, 0.854, -0.38, 0.56, 0.880, -0.22, DARK_OAK)
    mesh.add_box(0.16, 0.854, 0.20, 0.78, 0.873, 0.38, MAP_COAST)
    mesh.add_box(-0.955, 0.836, -0.495, 0.955, 1.045, 0.495, CRYSTAL_GLASS)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            mesh.add_box(
                sx * 0.975 - 0.025,
                0.832,
                sz * 0.515 - 0.025,
                sx * 0.975 + 0.025,
                1.072,
                sz * 0.515 + 0.025,
                BRONZE,
            )
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.945, 0.836, sz * 0.518 - 0.022, 0.945, 0.868, sz * 0.518 + 0.022, BRONZE)
        mesh.add_box(-0.945, 1.032, sz * 0.518 - 0.022, 0.945, 1.064, sz * 0.518 + 0.022, BRONZE)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.978 - 0.022, 0.836, -0.488, sx * 0.978 + 0.022, 0.868, 0.488, BRONZE)
        mesh.add_box(sx * 0.978 - 0.022, 1.032, -0.488, sx * 0.978 + 0.022, 1.064, 0.488, BRONZE)
    mesh.add_box(-0.99, 1.046, -0.026, 0.99, 1.08, 0.026, GOLD_TRIM)
    return mesh


def build_fishnet_ceiling_swag() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            ax, az = sx * 1.52, sz * 0.78
            mesh.add_box(ax - 0.08, 1.24, az - 0.08, ax + 0.08, 1.35, az + 0.08, DARK_OAK)
    for z in (-0.74, -0.37, 0.0, 0.37, 0.74):
        lift = 0.14 * abs(z / 0.74)
        pts = [
            np.array([
                -1.52 + 3.04 * i / 8.0,
                1.24 - (0.78 - lift) * math.sin(math.pi * i / 8.0),
                z,
            ], dtype=np.float64)
            for i in range(9)
        ]
        mesh.add_tube(pts, [0.024] * len(pts), 6, lambda _s, _i: HEMP_ROPE)
    for x in (-1.20, -0.80, -0.40, 0.0, 0.40, 0.80, 1.20):
        sag_x = math.sin(math.pi * (x + 1.52) / 3.04)
        pts = [
            np.array([
                x,
                1.26 - 0.64 * sag_x - 0.14 * math.sin(math.pi * j / 6.0),
                -0.74 + 1.48 * j / 6.0,
            ], dtype=np.float64)
            for j in range(7)
        ]
        mesh.add_tube(pts, [0.020] * len(pts), 6, lambda _s, _i: HEMP_DARK)
    for sz in (-1.0, 1.0):
        for fx in (-1.0, -0.5, 0.0, 0.5, 1.0):
            t = (fx + 1.52) / 3.04
            fy = 1.24 - 0.64 * math.sin(math.pi * t)
            _add_collar(mesh, fx, sz * 0.74, fy - 0.055, fy + 0.055, 0.055, CORK, 8)
    for fx, fy, fz, dir_x in ((-0.55, 0.48, -0.10, 1.0), (0.58, 0.52, 0.14, -1.0)):
        fish_pts = [
            np.array([fx - 0.34 * dir_x, fy + 0.04, fz], dtype=np.float64),
            np.array([fx - 0.22 * dir_x, fy + 0.01, fz], dtype=np.float64),
            np.array([fx, fy, fz], dtype=np.float64),
            np.array([fx + 0.22 * dir_x, fy + 0.02, fz], dtype=np.float64),
            np.array([fx + 0.34 * dir_x, fy + 0.04, fz], dtype=np.float64),
        ]
        mesh.add_tube(fish_pts, [0.075, 0.04, 0.115, 0.088, 0.022], 8, lambda s, _i: FISH_SILVER if s % 2 == 0 else SEA_AQUA)
    for sx in (-1.0, 1.0):
        tx = sx * 0.86
        _add_stay(mesh, (tx, 0.22, 0.0), (tx, 0.78, 0.0), 0.018, TORCH_IRON)
        _add_collar(mesh, tx, 0.0, 0.0, 0.07, 0.048, TORCH_IRON, 8)
        _add_collar(mesh, tx, 0.0, 0.065, 0.24, 0.105, TORCH_IRON, 8)
        mesh.add_octa_cluster(np.array([tx, 0.31, 0.0], dtype=np.float64), 0.085, 0.13, 0.085, FLAME_AMBER, yaw=0.4 * sx)
    return mesh


def build_meeting_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-0.84, 0.0, 0.84):
        mesh.add_box(px - 0.11, 0.0, -0.32, px + 0.11, 0.10, 0.32, MARBLE_VEIN, MARBLE_WHITE, MARBLE_VEIN)
        mesh.add_box(px - 0.085, 0.09, -0.27, px + 0.085, 0.435, 0.27, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    for z0, z1, col in ((-0.33, -0.13, PALE_TIMBER), (-0.09, 0.09, PALE_OAK), (0.13, 0.33, PALE_TIMBER)):
        mesh.add_box(-1.12, 0.43, z0, 1.12, 0.495, z1, col)
    for sx in (-1.0, 1.0):
        x0 = 1.00 if sx > 0 else -1.115
        x1 = 1.115 if sx > 0 else -1.00
        mesh.add_box(x0, 0.49, -0.305, x1, 0.54, 0.305, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    return mesh


def build_ship_repair_hull() -> WatertightMesh:
    mesh = WatertightMesh()
    for cz in (-1.65, -0.55, 0.55, 1.65):
        mesh.add_box(-1.18, 0.0, cz - 0.11, 1.02, 0.24, cz + 0.11, DARK_OAK)
        for sx in (-1.0, 1.0):
            mesh.add_box(sx * 0.82 - 0.09, 0.22, cz - 0.09, sx * 0.82 + 0.09, 0.62, cz + 0.09, PALE_OAK)
    mesh.add_box(-0.14, 0.20, -2.14, 0.14, 0.48, 2.14, PALE_OAK)
    hull_pts = [
        np.array([0.0, 1.14, -2.18], dtype=np.float64),
        np.array([0.0, 1.02, -1.60], dtype=np.float64),
        np.array([0.0, 0.96, -0.75], dtype=np.float64),
        np.array([0.0, 0.96, 0.75], dtype=np.float64),
        np.array([0.0, 1.04, 1.60], dtype=np.float64),
        np.array([0.0, 1.18, 2.16], dtype=np.float64),
    ]
    mesh.add_tube(hull_pts, [0.22, 0.68, 0.96, 0.96, 0.66, 0.24], 10, lambda s, _i: WHITE_WOOD if s % 2 == 0 else WHITE_SHADE)
    stem_pts = [
        np.array([0.0, 0.42, -1.90], dtype=np.float64),
        np.array([0.0, 1.24, -2.16], dtype=np.float64),
        np.array([0.0, 2.02, -2.10], dtype=np.float64),
    ]
    mesh.add_tube(stem_pts, [0.18, 0.15, 0.11], 8, lambda _s, _i: WHITE_WOOD)
    stern_pts = [
        np.array([0.0, 0.42, 1.92], dtype=np.float64),
        np.array([0.0, 1.22, 2.16], dtype=np.float64),
        np.array([0.0, 1.88, 2.10], dtype=np.float64),
    ]
    mesh.add_tube(stern_pts, [0.18, 0.15, 0.12], 8, lambda _s, _i: WHITE_WOOD)
    for idx, (x_outer, y0, y1, z0, z1, col) in enumerate((
        (1.01, 0.76, 0.96, -0.66, 0.42, HULL_PATCH),
        (1.035, 0.98, 1.18, -0.58, 0.34, DARK_OAK),
        (1.02, 1.20, 1.40, -0.50, 0.26, HULL_PATCH),
    )):
        mesh.add_box(0.84, y0, z0 + idx * 0.01, x_outer, y1, z1 - idx * 0.01, col)
    mast_pts = [
        np.array([0.0, 1.42, -0.25], dtype=np.float64),
        np.array([0.03, 2.52, -0.22], dtype=np.float64),
        np.array([0.08, 3.60, -0.18], dtype=np.float64),
    ]
    mesh.add_tube(mast_pts, [0.19, 0.15, 0.085], 10, lambda s, _i: WHITE_WOOD if s == 0 else PALE_TIMBER)
    _add_collar(mesh, 0.02, -0.23, 2.02, 2.16, 0.185, BRONZE, 10)
    for px in (1.16, 1.44):
        for pz in (-1.28, 1.08):
            mesh.add_box(px - 0.045, 0.0, pz - 0.045, px + 0.045, 2.08, pz + 0.045, PALE_OAK)
    mesh.add_box(1.11, 1.12, -1.34, 1.49, 1.20, 1.14, FRESH_PLANK)
    mesh.add_box(1.41, 1.88, -1.23, 1.47, 1.96, 1.03, PALE_TIMBER)
    return mesh


def build_ship_ribcage_hull() -> WatertightMesh:
    mesh = WatertightMesh()
    for kx in (-2.0, -1.0, 0.0, 1.0, 2.0):
        mesh.add_box(kx - 0.16, 0.0, -0.36, kx + 0.16, 0.38, 0.36, DARK_OAK)
    mesh.add_box(-2.35, 0.34, -0.14, 2.35, 0.58, 0.14, PALE_OAK)
    bow_pts = [
        np.array([2.22, 0.44, 0.0], dtype=np.float64),
        np.array([2.48, 1.32, 0.0], dtype=np.float64),
        np.array([2.54, 2.24, 0.0], dtype=np.float64),
        np.array([2.42, 3.10, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(bow_pts, [0.15, 0.14, 0.125, 0.095], 8, lambda _s, _i: WHITE_WOOD)
    stern_pts = [
        np.array([-2.22, 0.44, 0.0], dtype=np.float64),
        np.array([-2.42, 1.28, 0.0], dtype=np.float64),
        np.array([-2.38, 2.15, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(stern_pts, [0.15, 0.135, 0.105], 8, lambda _s, _i: WHITE_WOOD)
    for rx in (-1.80, -1.20, -0.60, 0.0, 0.60, 1.20, 1.80):
        w = 1.14 * (1.0 - 0.32 * (rx / 2.1) ** 2)
        for sz in (-1.0, 1.0):
            rib_pts = [
                np.array([rx, 0.44, 0.0], dtype=np.float64),
                np.array([rx, 0.72, sz * w * 0.62], dtype=np.float64),
                np.array([rx, 1.18, sz * w], dtype=np.float64),
                np.array([rx, 1.78, sz * w * 0.90], dtype=np.float64),
            ]
            mesh.add_tube(rib_pts, [0.068, 0.062, 0.058, 0.052], 6, lambda _s, _i: PALE_TIMBER)
    for sz in (-1.0, 1.0):
        mesh.add_box(-1.92, 0.64, sz * 0.88 - 0.04, 0.14, 0.96, sz * 0.88 + 0.04, FRESH_PLANK)
        mesh.add_box(0.20, 0.66, sz * 0.82 - 0.042, 1.92, 1.02, sz * 0.82 + 0.042, WHITE_WOOD)
    for bx in (1.18, 1.82):
        mesh.add_box(bx - 0.06, 0.0, -1.30, bx + 0.06, 0.38, -1.02, DARK_OAK)
    mesh.add_box(1.08, 0.37, -1.35, 1.92, 0.43, -0.97, FRESH_PLANK)
    _add_collar(mesh, 1.48, -1.16, 0.42, 0.63, 0.11, BRONZE, 10)
    _add_collar(mesh, 1.48, -1.16, 0.62, 0.66, 0.095, WHITE_WOOD, 10)
    return mesh


def build_hanging_sails_rack() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        ux = sx * 1.56
        mesh.add_box(ux - 0.12, 0.0, -0.72, ux + 0.12, 0.16, 0.72, DARK_OAK)
        for sz in (-1.0, 1.0):
            leg_pts = [
                np.array([ux, 0.12, sz * 0.58], dtype=np.float64),
                np.array([ux, 1.55, sz * 0.29], dtype=np.float64),
                np.array([ux, 2.98, 0.0], dtype=np.float64),
            ]
            mesh.add_tube(leg_pts, [0.092, 0.082, 0.072], 8, lambda _s, _i: PALE_OAK)
        mesh.add_box(ux - 0.07, 1.18, -0.36, ux + 0.07, 1.30, 0.36, PALE_TIMBER)
    mesh.add_box(-1.70, 2.92, -0.09, 1.70, 3.15, 0.09, PALE_OAK, PALE_TIMBER, DARK_OAK)
    for sail_idx, (x0, x1, billow, drop_y) in enumerate((
        (-1.22, -0.54, 0.28, 0.72),
        (-0.36, 0.36, 0.34, 0.58),
        (0.54, 1.22, 0.26, 0.78),
    )):
        for p_idx in range(4):
            px = x0 + (x1 - x0) * (p_idx + 0.5) / 4.0
            pb = billow + 0.018 * ((p_idx % 2) - 0.5) + 0.009 * (p_idx // 2)
            top_p = 2.92 - 0.010 * p_idx
            bot_p = drop_y + 0.022 * ((p_idx + sail_idx) % 3)
            sail_pts = [
                np.array([px, top_p, 0.006 * (p_idx % 2)], dtype=np.float64),
                np.array([px, 2.18 - 0.01 * p_idx, pb * 0.65], dtype=np.float64),
                np.array([px, 1.44 + 0.015 * p_idx, pb], dtype=np.float64),
                np.array([px, bot_p, pb * 0.42], dtype=np.float64),
            ]
            col = CANVAS if (sail_idx + p_idx) % 2 == 0 else CANVAS_SHADE
            mesh.add_tube(sail_pts, [0.095, 0.105, 0.105, 0.090], 8, lambda _s, _i, c=col: c)
            _add_collar(mesh, px, 0.0, 2.86, 2.98, 0.055, BRONZE, 8)
    for idx in range(4):
        yy = 0.065 + idx * 0.105
        rad = 0.30 - idx * 0.03
        coil = [
            np.array([
                -1.08 + rad * math.cos(math.tau * i / 12.0 + idx * 0.35),
                yy + 0.004 * (i % 3),
                -0.36 + rad * math.sin(math.tau * i / 12.0 + idx * 0.35),
            ], dtype=np.float64)
            for i in range(12)
        ]
        mesh.add_tube(coil, [0.044] * len(coil), 6, lambda _s, _i, c=HEMP_ROPE if idx % 2 == 0 else HEMP_DARK: c)
    for k in range(4):
        bx = 1.24 + k * 0.065
        pole_pts = [
            np.array([bx, 0.015, -0.42], dtype=np.float64),
            np.array([bx - 0.03, 1.25, -0.26], dtype=np.float64),
            np.array([bx - 0.06, 2.46 - k * 0.08, -0.10], dtype=np.float64),
        ]
        mesh.add_tube(pole_pts, [0.028, 0.020, 0.012], 6, lambda _s, _i, c=DARK_OAK if k == 0 else PALE_TIMBER: c)
    return mesh


SPECS: dict[str, list[tuple[str, str, str, object]]] = {
    "N1": [
        ("forlond_white_ship_mainmast", "white-ship-mainmast.glb", "post", build_white_ship_mainmast),
        ("forlond_white_ship_mizzen", "white-ship-mizzen.glb", "post", build_white_ship_mizzen),
        ("forlond_white_ship_helm", "white-ship-helm.glb", "item", build_white_ship_helm),
        ("forlond_white_ship_foremast", "white-ship-foremast.glb", "post", build_white_ship_foremast),
        ("forlond_white_ship_prow", "white-ship-prow.glb", "post", build_white_ship_prow),
    ],
    "N2": [
        ("forlond_crystal_tree_column", "crystal-tree-column.glb", "post", build_crystal_tree_column),
        ("forlond_crystal_bench", "crystal-bench.glb", "block", build_crystal_bench),
    ],
    "N3": [
        ("forlond_osse_uinen_sculpture", "osse-uinen-sculpture.glb", "post", build_osse_uinen_sculpture),
        ("forlond_sea_wave_fresco", "sea-wave-fresco.glb", "panel", build_sea_wave_fresco),
        ("forlond_glass_map_case", "glass-map-case.glb", "block", build_glass_map_case),
        ("forlond_fishnet_ceiling_swag", "fishnet-ceiling-swag.glb", "item", build_fishnet_ceiling_swag),
        ("forlond_meeting_bench", "meeting-bench.glb", "block", build_meeting_bench),
        ("forlond_ship_repair_hull", "ship-repair-hull.glb", "ship", build_ship_repair_hull),
        ("forlond_ship_ribcage_hull", "ship-ribcage-hull.glb", "ship", build_ship_ribcage_hull),
        ("forlond_hanging_sails_rack", "hanging-sails-rack.glb", "post", build_hanging_sails_rack),
    ],
}


def generate(out_dir: Path = OUT_DIR, batches: tuple[str, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = sorted(SPECS) if batches is None else list(batches)
    reports: list[dict] = []
    for batch in selected:
        for key, fname, shape, builder in SPECS[batch]:
            mesh = builder()
            path = out_dir / fname
            info = write_glb(path, mesh, key, GENERATOR, roughness=0.90)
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
