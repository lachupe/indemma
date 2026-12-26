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


SPECS: dict[str, list[tuple[str, str, str, object]]] = {
    "N1": [
        ("forlond_white_ship_mainmast", "white-ship-mainmast.glb", "post", build_white_ship_mainmast),
        ("forlond_white_ship_mizzen", "white-ship-mizzen.glb", "post", build_white_ship_mizzen),
        ("forlond_white_ship_helm", "white-ship-helm.glb", "bench", build_white_ship_helm),
        ("forlond_white_ship_foremast", "white-ship-foremast.glb", "post", build_white_ship_foremast),
        ("forlond_white_ship_prow", "white-ship-prow.glb", "post", build_white_ship_prow),
    ],
    "N2": [
        ("forlond_crystal_tree_column", "crystal-tree-column.glb", "post", build_crystal_tree_column),
        ("forlond_crystal_bench", "crystal-bench.glb", "bench", build_crystal_bench),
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
