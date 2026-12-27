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

OUT_DIR = ROOT / "assets" / "house_parts" / "ingrove_i3_i4"
GENERATOR = "tools/house_lab/ingrove_i3_i4.py"

ELM_DARK = srgb_hex("#4d3a28")
ELM_BARK = srgb_hex("#695037")
ELM_WOOD = srgb_hex("#8d6b46")
OAK_LIGHT = srgb_hex("#a88358")
OAK_DARK = srgb_hex("#5f442a")
LEAF_DEEP = srgb_hex("#2d4e29")
LEAF_MID = srgb_hex("#3f6c34")
LEAF_LIGHT = srgb_hex("#5a8844")
FIELDSTONE = srgb_hex("#7b7870")
FIELDSTONE_DARK = srgb_hex("#58554f")
FIELDSTONE_LIGHT = srgb_hex("#99958b")
SOOT = srgb_hex("#23211f")
CHARCOAL = srgb_hex("#352c26")
IRON_DULL = srgb_hex("#676d72")
IRON_DARK = srgb_hex("#3c3f44")
IRON_RUST = srgb_hex("#6e4733")
BRONZE_BATTERED = srgb_hex("#9b7341")
BRONZE_DARK = srgb_hex("#6a4b28")
BRONZE_BRIGHT = srgb_hex("#bd9356")
SACKCLOTH = srgb_hex("#b5a688")
LINEN_CREAM = srgb_hex("#dbd3c2")
WOOL_DARK = srgb_hex("#404c42")
ORE_BLUE = srgb_hex("#44576c")
ORE_VEIN = srgb_hex("#6a8aa8")
SIGN_AMBER = srgb_hex("#a67c46")
POTTERY_CLAY = srgb_hex("#9e6244")
POTTERY_GLAZE = srgb_hex("#527477")
REED_GOLD = srgb_hex("#b89d5b")
FLOUR_WHITE = srgb_hex("#ddd8cc")
FLOUR_DUST = srgb_hex("#c7bfb0")
GLASS_TEAL = srgb_hex("#699392")
GLASS_AMBER = srgb_hex("#b68646")
GLASS_GREEN = srgb_hex("#6d8b63")
LANTERN_GLOW = srgb_hex("#f7cc78")
BRASS = srgb_hex("#b99249")
WOOL_RED = srgb_hex("#874138")
WOOL_BLUE = srgb_hex("#455a6f")
WOOL_OCHRE = srgb_hex("#b28b4a")
SMOKED_MEAT = srgb_hex("#52312a")
MEAT_DARK = srgb_hex("#3e241f")
BRICK_WARM = srgb_hex("#8f5944")
BREAD_CRUST = srgb_hex("#b68042")
EMBER_GLOW = srgb_hex("#ff7b24")
STOVE_BROWN = srgb_hex("#5e3926")
STOVE_RUSSET = srgb_hex("#77462d")
QUILT_ROSE = srgb_hex("#9c5856")
QUILT_CREAM = srgb_hex("#d9ceb8")
BABY_BLUE = srgb_hex("#89a6b8")
BABY_ROSE = srgb_hex("#c5969c")
BABY_SAGE = srgb_hex("#8ea48b")
DIAPER_WHITE = srgb_hex("#e4e0d6")


def _collar(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    y1: float,
    radius: float,
    col: np.ndarray,
    sides: int = 10,
) -> None:
    ring = [
        (cx + radius * math.cos(math.tau * k / sides), cz + radius * math.sin(math.tau * k / sides))
        for k in range(sides)
    ]
    mesh.add_prism(ring, y0, y1, col, col * 1.04, col * 0.86)


def _shield_disc(
    mesh: WatertightMesh,
    cx: float,
    cy: float,
    z0: float,
    rx: float,
    ry: float,
    col: np.ndarray,
    rim_col: np.ndarray,
    sides: int = 14,
) -> None:
    rings = []
    for scale, depth in ((0.95, 0.0), (1.0, 0.036), (0.86, 0.078), (0.28, 0.10)):
        rings.append([
            np.array([cx + rx * scale * math.cos(math.tau * i / sides), cy + ry * scale * math.sin(math.tau * i / sides), z0 + depth], dtype=np.float64)
            for i in range(sides)
        ])
    mesh.add_loft(rings, lambda level, span: (rim_col if level == 0 else col) * (0.90 + 0.10 * ((level + span) % 3) / 2.0))


def _diag_blade(
    mesh: WatertightMesh,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    z0: float,
    z1: float,
    half_w: float,
    blade_col: np.ndarray,
    guard_col: np.ndarray,
) -> None:
    a = np.array([x0, y0], dtype=np.float64)
    b = np.array([x1, y1], dtype=np.float64)
    delta = b - a
    length = float(np.linalg.norm(delta))
    along = delta / length
    across = np.array([-along[1], along[0]], dtype=np.float64)
    tip_s = 0.14
    poly = [
        a - across * half_w,
        b - along * tip_s - across * (half_w * 0.72),
        b,
        b - along * tip_s + across * (half_w * 0.72),
        a + across * half_w,
    ]
    mesh.add_extruded_xy([tuple(p) for p in poly], z0, z1, blade_col, guard_col)
    g_hw = half_w * 2.5
    g_th = 0.030
    g_a = a + along * 0.12
    g_poly = [
        g_a - across * g_hw - along * g_th,
        g_a + across * g_hw - along * g_th,
        g_a + across * g_hw + along * g_th,
        g_a - across * g_hw + along * g_th,
    ]
    mesh.add_extruded_xy([tuple(p) for p in g_poly], z0 - 0.008, z1 + 0.008, guard_col)
    pom = a - along * 0.02
    mesh.add_octa_cluster(np.array([pom[0], pom[1], (z0 + z1) * 0.5], dtype=np.float64), 0.048, 0.048, 0.042, guard_col)


def build_watchtower_leaf_blind() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-2.05, -1.02, 0.0, 1.02, 2.05):
        mesh.add_box(px - 0.06, 0.0, -0.07, px + 0.06, 1.98, 0.07, ELM_DARK, ELM_BARK, ELM_DARK)
    mesh.add_box(-2.18, 0.16, -0.09, 2.18, 0.26, 0.09, ELM_BARK)
    mesh.add_box(-2.18, 1.14, -0.10, 2.18, 1.22, 0.10, ELM_WOOD)
    mesh.add_box(-2.18, 1.65, -0.10, 2.18, 1.73, 0.10, ELM_WOOD)
    cols = (LEAF_DEEP, LEAF_MID, LEAF_LIGHT)
    for row_i, ry in enumerate((0.36, 0.68, 0.98)):
        for k in range(11):
            cx = -1.96 + k * 0.392
            cz = 0.04 if (k + row_i) % 2 == 0 else -0.04
            col = cols[(k + row_i) % 3]
            mesh.add_octa_cluster(np.array([cx, ry, cz], dtype=np.float64), 0.34, 0.26, 0.23, col, yaw=0.22 * (k % 3))
    for k in range(10):
        cx = -1.90 + k * 0.422
        cz = -0.04 if k % 2 == 0 else 0.04
        col = cols[(k + 1) % 3]
        mesh.add_octa_cluster(np.array([cx, 1.84, cz], dtype=np.float64), 0.36, 0.21, 0.24, col, yaw=0.31 * (k % 4))
    mesh.add_box(-2.20, 1.74, -0.28, 2.20, 1.86, 0.28, ELM_BARK)
    mesh.add_octa_cluster(np.array([0.0, 1.87, 0.0], dtype=np.float64), 0.36, 0.18, 0.24, LEAF_LIGHT, yaw=0.4)
    return mesh


def build_watch_post_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.58
        mesh.add_box(lx - 0.06, 0.0, -0.26, lx + 0.06, 0.08, 0.26, ELM_DARK)
        mesh.add_box(lx - 0.045, 0.06, -0.20, lx + 0.045, 0.45, 0.20, ELM_BARK)
    mesh.add_box(-0.66, 0.18, -0.045, 0.66, 0.26, 0.045, ELM_DARK)
    mesh.add_box(-0.80, 0.42, -0.28, 0.80, 0.52, 0.28, ELM_WOOD, OAK_LIGHT, ELM_DARK)
    return mesh


def build_warrior_mantle() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.40, 0.0, -0.44, 1.40, 0.14, 0.44, FIELDSTONE_DARK, FIELDSTONE_LIGHT, FIELDSTONE_DARK)
    for sx in (-1.0, 1.0):
        x0, x1 = (sx * 0.92 - 0.34, sx * 0.92 + 0.34)
        mesh.add_box(x0, 0.12, -0.41, x1, 1.46, 0.31, FIELDSTONE)
        mesh.add_box(x0 - 0.02, 0.36, -0.39, x1 + 0.02, 0.62, 0.33, FIELDSTONE_LIGHT)
        mesh.add_box(x0 - 0.015, 0.88, -0.38, x1 + 0.015, 1.12, 0.325, FIELDSTONE_DARK)
    mesh.add_box(-0.64, 0.125, -0.42, 0.64, 1.44, -0.18, SOOT)
    mesh.add_box(-1.32, 1.14, -0.425, 1.32, 1.50, 0.34, FIELDSTONE_LIGHT, FIELDSTONE, FIELDSTONE_DARK)
    for gx in (-0.36, -0.18, 0.0, 0.18, 0.36):
        mesh.add_box(gx - 0.02, 0.12, -0.02, gx + 0.02, 0.42, 0.025, IRON_DARK)
    mesh.add_box(-0.44, 0.28, -0.04, 0.44, 0.33, 0.045, IRON_DARK)
    _add_rod(mesh, (-0.38, 0.22, -0.14), (0.36, 0.23, -0.10), 0.085, CHARCOAL, 8)
    _add_rod(mesh, (-0.30, 0.30, -0.16), (0.34, 0.36, -0.12), 0.068, ELM_DARK, 8)
    mesh.add_box(-1.40, 1.48, -0.44, 1.40, 1.62, 0.44, OAK_DARK, ELM_WOOD, ELM_DARK)
    return mesh


def build_crossed_swords_shields() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.18, 0.48, -0.05, 1.18, 0.70, 0.04, OAK_DARK, ELM_WOOD, ELM_DARK)
    _diag_blade(mesh, -0.34, 1.00, 0.46, 0.00, 0.015, 0.055, 0.045, IRON_DULL, IRON_DARK)
    _diag_blade(mesh, 0.34, 1.00, -0.46, 0.00, 0.058, 0.098, 0.045, IRON_DULL, IRON_DARK)
    mesh.add_box(-0.085, 0.50, -0.002, 0.085, 0.68, 0.125, IRON_DARK)
    for sx in (-1.0, 1.0):
        cx = sx * 0.85
        _shield_disc(mesh, cx, 0.59, 0.02, 0.45, 0.45, BRONZE_BATTERED, BRONZE_DARK, 14)
        mesh.add_octa_cluster(np.array([cx, 0.59, 0.11], dtype=np.float64), 0.105, 0.105, 0.04, BRONZE_BRIGHT)
        mesh.add_box(cx + sx * 0.24 - 0.03, 0.74, 0.04, cx + sx * 0.24 + 0.03, 0.83, 0.115, BRONZE_DARK)
        mesh.add_box(cx - sx * 0.18 - 0.025, 0.37, 0.04, cx - sx * 0.18 + 0.025, 0.43, 0.11, IRON_RUST)
    return mesh


def build_warrior_cot() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.42
        mesh.add_box(lx - 0.05, 0.0, -0.99, lx + 0.05, 0.68, -0.89, OAK_DARK)
        mesh.add_box(lx - 0.05, 0.0, 0.89, lx + 0.05, 0.52, 0.99, OAK_DARK)
        mesh.add_box(lx - 0.036, 0.225, -0.91, lx + 0.036, 0.34, 0.91, ELM_WOOD)
    mesh.add_box(-0.44, 0.24, -1.00, 0.44, 0.64, -0.90, ELM_BARK)
    mesh.add_box(-0.44, 0.215, 0.90, 0.44, 0.49, 1.00, ELM_BARK)
    mesh.add_box(-0.448, 0.30, -0.92, 0.448, 0.475, 0.92, SACKCLOTH)
    mesh.add_box(-0.40, 0.46, -0.86, 0.40, 0.60, -0.52, LINEN_CREAM)
    mesh.add_box(-0.48, 0.44, -0.02, 0.48, 0.55, 0.91, WOOL_DARK)
    return mesh


def build_simple_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = sx * 0.68
            lz = sz * 0.36
            mesh.add_box(lx - 0.05, 0.0, lz - 0.05, lx + 0.05, 0.72, lz + 0.05, OAK_DARK)
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.65, 0.60, sz * 0.36 - 0.032, 0.65, 0.69, sz * 0.36 + 0.032, ELM_BARK)
        mesh.add_box(-0.64, 0.18, sz * 0.36 - 0.028, 0.64, 0.24, sz * 0.36 + 0.028, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.68 - 0.032, 0.61, -0.34, sx * 0.68 + 0.032, 0.68, 0.34, ELM_BARK)
        mesh.add_box(sx * 0.68 - 0.028, 0.19, -0.33, sx * 0.68 + 0.028, 0.25, 0.33, OAK_DARK)
    mesh.add_box(-0.80, 0.70, -0.48, 0.80, 0.78, 0.48, ELM_WOOD, OAK_LIGHT, OAK_DARK)
    return mesh


def build_simple_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.21
        mesh.add_box(lx - 0.035, 0.0, 0.18, lx + 0.035, 0.44, 0.25, OAK_DARK)
        mesh.add_box(lx - 0.035, 0.0, -0.25, lx + 0.035, 0.94, -0.18, OAK_DARK)
        mesh.add_box(lx - 0.024, 0.14, -0.20, lx + 0.024, 0.19, 0.20, ELM_BARK)
    mesh.add_box(-0.26, 0.42, -0.26, 0.26, 0.49, 0.26, ELM_WOOD, OAK_LIGHT, OAK_DARK)
    for sy in (0.62, 0.80):
        mesh.add_box(-0.20, sy, -0.24, 0.20, sy + 0.09, -0.19, ELM_WOOD)
    mesh.add_box(-0.23, 0.90, -0.26, 0.23, 0.96, -0.175, OAK_DARK)
    return mesh


def _crooked_shelf(mesh: WatertightMesh, x0: float, x1: float, y_left: float, y_right: float, z0: float, z1: float, col: np.ndarray) -> None:
    poly = [(x0, y_left), (x1, y_right), (x1, y_right + 0.065), (x0, y_left + 0.065)]
    mesh.add_extruded_xy(poly, z0, z1, col, OAK_DARK)


def build_curio_shelves_fornost() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in (-1.10, 0.0, 1.10):
        mesh.add_box(cx - 0.05, 0.0, -0.05, cx + 0.05, 1.85, 0.06, OAK_DARK)
    _crooked_shelf(mesh, -1.45, 1.45, 0.28, 0.34, 0.02, 0.39, ELM_WOOD)
    _crooked_shelf(mesh, -1.42, 1.45, 0.90, 0.84, 0.025, 0.38, ELM_BARK)
    _crooked_shelf(mesh, -1.45, 1.40, 1.46, 1.52, 0.02, 0.37, OAK_LIGHT)
    mesh.add_box(-1.18, 0.31, 0.08, -0.78, 0.62, 0.34, FIELDSTONE)
    mesh.add_box(-0.92, 0.56, 0.11, -0.66, 0.72, 0.31, FIELDSTONE_LIGHT)
    mesh.add_box(-0.42, 0.32, 0.10, -0.04, 0.56, 0.33, FIELDSTONE_DARK)
    mesh.add_box(0.42, 0.33, 0.09, 0.84, 0.66, 0.34, FIELDSTONE_LIGHT)
    mesh.add_box(0.82, 0.35, 0.12, 1.18, 0.54, 0.32, FIELDSTONE)
    sign_poly = [(-1.02, 0.91), (-0.12, 0.89), (0.04, 1.18), (-0.08, 1.36), (-0.96, 1.34), (-1.10, 1.12)]
    mesh.add_extruded_xy(sign_poly, 0.09, 0.20, SIGN_AMBER, OAK_DARK)
    mesh.add_box(-0.78, 1.06, 0.18, -0.32, 1.21, 0.24, ELM_DARK)
    mesh.add_box(-0.40, 1.19, 0.192, -0.26, 1.29, 0.252, ELM_DARK)
    mesh.add_box(0.32, 0.86, 0.10, 0.76, 1.02, 0.32, LINEN_CREAM)
    _collar(mesh, 0.98, 0.21, 0.84, 1.16, 0.11, POTTERY_CLAY, 8)
    ore_c = np.array([-0.68, 1.66, 0.21], dtype=np.float64)
    mesh.add_octa_cluster(ore_c, 0.24, 0.20, 0.16, ORE_BLUE, yaw=0.35)
    mesh.add_octa_cluster(ore_c + np.array([0.11, 0.05, 0.05]), 0.12, 0.12, 0.10, ORE_VEIN, yaw=0.7)
    mesh.add_box(0.18, 1.49, 0.10, 0.64, 1.72, 0.33, BRONZE_BATTERED)
    mesh.add_box(0.84, 1.50, 0.11, 1.22, 1.69, 0.30, OAK_DARK)
    return mesh


def build_curio_shelves_relics() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in (-0.82, 0.82):
        mesh.add_box(cx - 0.05, 0.0, -0.05, cx + 0.05, 1.68, 0.05, OAK_DARK)
    _crooked_shelf(mesh, -1.20, 1.20, 0.22, 0.26, 0.02, 0.37, ELM_WOOD)
    _crooked_shelf(mesh, -1.18, 1.20, 0.80, 0.74, 0.025, 0.36, ELM_BARK)
    _crooked_shelf(mesh, -1.20, 1.18, 1.32, 1.36, 0.02, 0.35, OAK_LIGHT)
    _collar(mesh, -0.62, 0.20, 0.24, 0.58, 0.14, POTTERY_CLAY, 10)
    _collar(mesh, -0.22, 0.21, 0.25, 0.44, 0.10, POTTERY_GLAZE, 10)
    mesh.add_box(0.24, 0.26, 0.08, 0.74, 0.54, 0.31, OAK_DARK)
    mesh.add_octa_cluster(np.array([-0.55, 0.94, 0.19], dtype=np.float64), 0.18, 0.17, 0.14, IRON_RUST, yaw=0.25)
    mesh.add_box(-0.08, 0.77, 0.10, 0.38, 1.00, 0.30, FIELDSTONE_LIGHT)
    _add_rod(mesh, (0.58, 0.76, 0.18), (0.98, 1.06, 0.22), 0.068, REED_GOLD, 8)
    mesh.add_box(-0.92, 1.33, 0.10, -0.44, 1.56, 0.29, ELM_DARK)
    _collar(mesh, 0.14, 0.19, 1.34, 1.62, 0.11, POTTERY_GLAZE, 8)
    mesh.add_octa_cluster(np.array([0.66, 1.48, 0.20], dtype=np.float64), 0.15, 0.14, 0.12, FIELDSTONE, yaw=0.45)
    return mesh


def build_flask_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = sx * 0.52
            lz = sz * 0.27
            mesh.add_box(lx - 0.045, 0.0, lz - 0.045, lx + 0.045, 0.72, lz + 0.045, OAK_DARK)
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.49, 0.60, sz * 0.27 - 0.028, 0.49, 0.68, sz * 0.27 + 0.028, ELM_BARK)
        mesh.add_box(-0.48, 0.16, sz * 0.27 - 0.024, 0.48, 0.22, sz * 0.27 + 0.024, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.52 - 0.028, 0.61, -0.25, sx * 0.52 + 0.028, 0.67, 0.25, ELM_BARK)
    mesh.add_box(-0.62, 0.70, -0.36, 0.62, 0.78, 0.36, ELM_WOOD, FLOUR_DUST, OAK_DARK)
    flask_cols = (GLASS_TEAL, GLASS_AMBER, GLASS_GREEN, POTTERY_CLAY)
    for row in range(3):
        for col_i in range(6):
            fx = -0.46 + col_i * 0.184 + (0.03 if row % 2 else -0.02)
            fz = -0.22 + row * 0.21
            h = 0.11 + ((row * 3 + col_i) % 4) * 0.025
            r = 0.040 + ((row + col_i) % 2) * 0.008
            fc = flask_cols[(row + col_i) % 4]
            _collar(mesh, fx, fz, 0.76, 0.76 + h, r, fc, 8)
            _collar(mesh, fx, fz, 0.75 + h, 0.79 + h, r * 0.42, OAK_DARK, 6)
    return mesh


def build_door_lantern_cluster() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    opaque = WatertightMesh()
    glow = WatertightMesh()
    opaque.add_box(-1.45, 0.46, -0.05, 1.45, 0.56, 0.156, OAK_DARK, ELM_BARK, OAK_DARK)
    for bx in (-1.15, 0.0, 1.15):
        opaque.add_box(bx - 0.06, 0.41, -0.042, bx + 0.06, 0.49, 0.18, IRON_DARK)
    specs = (
        (-1.18, 0.00, 0.10, 0.19, 0.11),
        (-0.78, 0.12, 0.12, 0.16, 0.09),
        (-0.38, 0.04, 0.09, 0.22, 0.12),
        (0.02, 0.14, 0.13, 0.17, 0.10),
        (0.42, 0.02, 0.10, 0.21, 0.11),
        (0.82, 0.10, 0.11, 0.18, 0.095),
        (1.18, 0.05, 0.10, 0.20, 0.105),
    )
    for idx, (lx, y0, cz, lh, rad) in enumerate(specs):
        rod_col = BRASS if idx % 2 else IRON_DARK
        opaque.add_box(lx - 0.018, y0 + lh + 0.02, cz - 0.018, lx + 0.018, 0.50, cz + 0.018, rod_col)
        _collar(opaque, lx, cz, y0 + lh, y0 + lh + 0.055, rad * 1.15, rod_col, 8)
        _collar(opaque, lx, cz, y0, y0 + 0.04, rad * 1.05, rod_col, 8)
        for k in range(3):
            ang = math.tau * k / 3.0 + idx * 0.4
            px = lx + rad * 0.88 * math.cos(ang)
            pz = cz + rad * 0.88 * math.sin(ang)
            opaque.add_box(px - 0.012, y0 + 0.03, pz - 0.012, px + 0.012, y0 + lh + 0.01, pz + 0.012, IRON_DARK)
        _collar(glow, lx, cz, y0 + 0.03, y0 + lh + 0.01, rad * 0.72, LANTERN_GLOW, 8)
    mat_opaque = {
        "name": "ingrove_door_lantern_cluster",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.25, "roughnessFactor": 0.76},
    }
    mat_glow = {
        "name": "ingrove_door_lantern_cluster_glow",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.24},
        "emissiveFactor": [1.0, 0.84, 0.52],
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 1.6}},
    }
    return [(opaque, mat_opaque), (glow, mat_glow)], ["KHR_materials_emissive_strength"]


def build_flour_shop_counter() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.34, 0.0, -0.39, 1.34, 0.10, 0.39, OAK_DARK)
    mesh.add_box(-1.30, 0.08, -0.36, 1.30, 0.91, 0.36, ELM_BARK, FLOUR_DUST, OAK_DARK)
    for px in (-1.00, -0.34, 0.34, 1.00):
        mesh.add_box(px - 0.05, 0.12, 0.33, px + 0.05, 0.88, 0.40, OAK_DARK)
    mesh.add_box(-1.40, 0.90, -0.43, 1.40, 0.98, 0.43, ELM_WOOD, FLOUR_WHITE, OAK_DARK)
    mesh.add_box(-1.22, 0.918, -0.26, -0.68, 1.24, 0.22, OAK_LIGHT, FLOUR_WHITE, ELM_BARK)
    _collar(mesh, -0.24, 0.02, 0.928, 1.15, 0.21, REED_GOLD, 10)
    mesh.add_box(0.18, 0.938, -0.24, 0.72, 1.18, 0.20, SACKCLOTH, FLOUR_WHITE, SACKCLOTH)
    _collar(mesh, 1.04, 0.04, 0.948, 1.22, 0.14, POTTERY_CLAY, 8)
    mesh.add_box(0.88, 0.958, -0.28, 1.20, 1.12, -0.06, IRON_DULL)
    return mesh


def build_wall_blanket_meat_rack() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-1.22, 0.0, 1.22):
        mesh.add_box(px - 0.075, 0.0, -0.34, px + 0.075, 0.12, 0.34, OAK_DARK)
        mesh.add_box(px - 0.055, 0.10, -0.07, px + 0.055, 2.20, 0.07, ELM_BARK)
    mesh.add_box(-1.26, 0.20, -0.06, 1.26, 0.28, 0.06, OAK_DARK)
    mesh.add_box(-1.30, 2.08, -0.08, 1.30, 2.25, 0.08, ELM_WOOD, FLOUR_DUST, OAK_DARK)
    mesh.add_box(-1.26, 1.18, -0.065, 1.26, 1.26, 0.065, OAK_DARK)
    mesh.add_box(-1.14, 0.62, 0.03, -0.64, 2.12, 0.13, WOOL_RED)
    mesh.add_box(-1.06, 0.98, 0.06, -0.72, 1.14, 0.155, WOOL_OCHRE)
    mesh.add_box(-0.56, 0.56, 0.035, -0.08, 2.12, 0.135, WOOL_BLUE)
    mesh.add_box(-0.48, 1.46, 0.065, -0.16, 1.64, 0.16, FLOUR_DUST)
    for k in range(5):
        mx = 0.20 + k * 0.21
        my0 = 1.44 if k % 2 == 0 else 1.52
        mc = SMOKED_MEAT if k % 2 == 0 else MEAT_DARK
        mesh.add_box(mx - 0.055, my0, 0.025, mx + 0.055, 2.14, 0.125, mc)
        my1 = 0.64 if k % 2 == 0 else 0.72
        mesh.add_box(mx - 0.050, my1, 0.03, mx + 0.050, 1.24, 0.13, mc)
    return mesh


def build_bread_stove() -> tuple[list[tuple[WatertightMesh, dict]], list[str]]:
    opaque = WatertightMesh()
    glow = WatertightMesh()
    opaque.add_box(-1.60, 0.0, -0.62, 1.60, 0.18, 0.62, FIELDSTONE_DARK, FLOUR_DUST, FIELDSTONE_DARK)
    opaque.add_box(-1.48, 0.16, -0.58, -0.68, 1.46, 0.46, BRICK_WARM, FLOUR_WHITE, FIELDSTONE_DARK)
    opaque.add_box(0.68, 0.16, -0.58, 1.48, 1.46, 0.46, BRICK_WARM, FLOUR_WHITE, FIELDSTONE_DARK)
    opaque.add_box(-0.74, 0.168, -0.57, 0.74, 1.44, -0.16, SOOT)
    opaque.add_box(-0.75, 0.150, -0.17, 0.75, 0.42, 0.42, FIELDSTONE)
    opaque.add_box(-1.54, 1.02, -0.60, 1.54, 1.18, 0.56, FIELDSTONE_LIGHT, FLOUR_WHITE, FIELDSTONE_DARK)
    opaque.add_box(-1.38, 1.16, -0.56, 1.38, 1.88, 0.42, BRICK_WARM, FLOUR_WHITE, BRICK_WARM)
    opaque.add_box(-0.72, 1.84, -0.52, 0.72, 2.28, 0.28, FIELDSTONE)
    opaque.add_box(-0.48, 2.24, -0.44, 0.48, 2.65, 0.20, IRON_DARK)
    for gx in (-0.42, -0.21, 0.0, 0.21, 0.42):
        opaque.add_box(gx - 0.025, 0.40, 0.24, gx + 0.025, 0.86, 0.30, IRON_DARK)
    opaque.add_box(-0.52, 0.82, 0.22, 0.52, 0.90, 0.33, IRON_DARK)
    for lx in (-1.22, -0.94, 0.96, 1.24):
        opaque.add_octa_cluster(np.array([lx, 1.24, 0.36], dtype=np.float64), 0.14, 0.08, 0.11, BREAD_CRUST, yaw=0.2)
    opaque.add_box(-0.56, 1.32, 0.36, 0.56, 1.66, 0.46, IRON_DARK)
    glow.add_box(-0.48, 0.40, -0.10, 0.48, 0.56, 0.20, EMBER_GLOW)
    for ex, ey in ((-0.28, 0.58), (0.02, 0.62), (0.28, 0.57)):
        glow.add_octa_cluster(np.array([ex, ey, 0.06], dtype=np.float64), 0.16, 0.09, 0.13, EMBER_GLOW, yaw=0.35)
    mat_opaque = {
        "name": "ingrove_bread_stove",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.1, "roughnessFactor": 0.86},
    }
    mat_glow = {
        "name": "ingrove_bread_stove_glow",
        "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.3},
        "emissiveFactor": [1.0, 0.44, 0.12],
        "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.0}},
    }
    return [(opaque, mat_opaque), (glow, mat_glow)], ["KHR_materials_emissive_strength"]


def build_flour_kitchen_counter() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = sx * 1.40
            lz = sz * 0.41
            mesh.add_box(lx - 0.065, 0.0, lz - 0.065, lx + 0.065, 0.82, lz + 0.065, OAK_DARK)
    mesh.add_box(-1.454, 0.14, -0.44, 1.454, 0.22, 0.44, ELM_BARK, FLOUR_WHITE, OAK_DARK)
    for sx in (-0.92, -0.34, 0.24):
        mesh.add_box(sx - 0.20, 0.20, -0.26, sx + 0.20, 0.56, 0.26, FLOUR_WHITE)
    mesh.add_box(-1.55, 0.80, -0.52, 1.55, 0.88, 0.52, FLOUR_DUST, FLOUR_WHITE, OAK_DARK)
    _collar(mesh, -1.16, -0.06, 0.86, 1.12, 0.15, POTTERY_CLAY, 10)
    _collar(mesh, -0.78, 0.12, 0.86, 1.07, 0.13, FLOUR_DUST, 10)
    _collar(mesh, 1.14, -0.08, 0.86, 1.10, 0.14, POTTERY_CLAY, 10)
    mesh.add_box(-0.34, 0.865, -0.24, 0.46, 0.915, 0.26, OAK_LIGHT, FLOUR_WHITE, OAK_DARK)
    _add_rod(mesh, (-0.18, 0.94, 0.08), (0.34, 0.94, 0.10), 0.036, ELM_WOOD, 8)
    mesh.add_octa_cluster(np.array([0.74, 0.94, 0.04], dtype=np.float64), 0.17, 0.09, 0.15, FLOUR_WHITE, yaw=0.2)
    return mesh


def build_family_clothesline() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 2.12
        mesh.add_box(px - 0.04, 0.88, -0.04, px + 0.04, 2.52, 0.04, REED_GOLD)
    _add_rod(mesh, (-2.20, 0.91, 0.0), (2.20, 0.91, 0.0), 0.025, REED_GOLD, 8)
    garments = (
        (-1.68, -0.96, 0.00, 0.94, WOOL_BLUE, 0.055),
        (-0.84, -0.26, 0.18, 0.935, LINEN_CREAM, 0.062),
        (-0.14, 0.36, 0.36, 0.945, WOOL_RED, 0.058),
        (0.48, 0.92, 0.42, 0.93, BABY_BLUE, 0.060),
        (1.04, 1.44, 0.48, 0.94, BABY_ROSE, 0.056),
        (1.56, 1.88, 0.56, 0.935, BABY_SAGE, 0.058),
    )
    for x0, x1, y0, y1, col, hz in garments:
        mesh.add_box(x0, y0, -hz, x1, y1, hz, col)
        mid_x = (x0 + x1) * 0.5
        mesh.add_box(mid_x - 0.025, 0.89, -hz - 0.02, mid_x + 0.025, 0.98, hz + 0.02, OAK_DARK)
    return mesh


def build_huge_brown_stove() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.80, 0.0, -1.20, 1.80, 0.24, 1.20, FIELDSTONE_DARK, STOVE_BROWN, FIELDSTONE_DARK)
    mesh.add_box(-1.72, 0.22, -1.12, 1.72, 1.54, 1.10, STOVE_BROWN, STOVE_RUSSET, STOVE_BROWN)
    mesh.add_box(-1.78, 1.48, -1.18, 1.78, 1.62, 1.16, STOVE_RUSSET, STOVE_BROWN, OAK_DARK)
    for cx, cz in ((-0.92, 0.08), (0.0, -0.06), (0.92, 0.12)):
        _collar(mesh, cx, cz, 1.57, 1.68, 0.34, IRON_DARK, 12)
    mesh.add_box(-1.26, 0.56, 1.06, -0.32, 1.26, 1.18, IRON_DARK)
    mesh.add_box(-0.46, 0.84, 1.15, -0.38, 1.00, 1.20, BRASS)
    mesh.add_box(0.32, 0.52, 1.06, 1.28, 1.22, 1.18, IRON_DARK)
    mesh.add_box(0.40, 0.82, 1.15, 0.48, 0.98, 1.20, BRASS)
    mesh.add_box(-1.12, 1.585, -0.82, 1.12, 2.18, 0.62, STOVE_RUSSET)
    mesh.add_box(-0.56, 2.14, -0.58, 0.56, 2.95, 0.34, STOVE_BROWN)
    for k in range(4):
        zoff = k * 0.008
        _add_rod(mesh, (-1.73, 0.34 + k * 0.14, -0.66 - zoff), (-1.73, 0.34 + k * 0.14, 0.58 - zoff), 0.068, ELM_DARK, 6)
    return mesh


def build_cosy_oak_bed() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.89
        mesh.add_box(lx - 0.07, 0.0, -1.09, lx + 0.07, 1.18, -0.95, OAK_DARK)
        mesh.add_box(lx - 0.07, 0.0, 0.95, lx + 0.07, 0.78, 1.09, OAK_DARK)
        mesh.add_box(lx - 0.055, 0.24, -0.97, lx + 0.055, 0.42, 0.97, ELM_WOOD)
    mesh.add_box(-0.92, 0.26, -1.10, 0.92, 1.12, -0.96, ELM_BARK)
    mesh.add_box(-0.92, 0.22, 0.96, 0.92, 0.74, 1.10, ELM_BARK)
    mesh.add_box(-0.88, 0.36, -0.98, 0.88, 0.62, 0.98, QUILT_CREAM)
    mesh.add_box(-0.95, 0.46, -0.18, 0.95, 0.66, 0.99, QUILT_ROSE)
    for px in (-0.42, 0.42):
        mesh.add_box(px - 0.32, 0.58, -0.92, px + 0.32, 0.78, -0.50, LINEN_CREAM)
    mesh.add_box(-0.62, 0.56, 0.78, 0.14, 0.80, 1.108, BABY_BLUE)
    mesh.add_box(0.18, 0.60, 0.82, 0.72, 0.81, 1.116, BABY_ROSE)
    return mesh


def build_nursery_clutter_chest() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.72, 0.0, -0.44, 0.28, 0.54, 0.34, OAK_DARK, ELM_WOOD, OAK_DARK)
    mesh.add_box(-0.70, 0.50, -0.46, 0.30, 0.60, 0.36, ELM_WOOD)
    mesh.add_box(-0.56, 0.56, -0.26, -0.02, 0.74, 0.28, BABY_BLUE)
    mesh.add_box(-0.18, 0.55, -0.18, 0.26, 0.76, 0.372, BABY_ROSE)
    mesh.add_box(0.30, 0.0, -0.34, 0.72, 0.36, 0.16, ELM_BARK)
    mesh.add_box(0.28, 0.34, -0.36, 0.715, 0.42, 0.18, OAK_LIGHT)
    mesh.add_box(0.18, 0.40, -0.24, 0.66, 0.548, 0.14, BABY_SAGE)
    mesh.add_box(-0.22, 0.012, 0.26, 0.248, 0.58, 0.46, QUILT_CREAM)
    return mesh


def build_baby_blanket_pile() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.58, 0.0, -0.44, 0.54, 0.09, 0.46, BABY_BLUE)
    mesh.add_box(-0.44, 0.072, -0.48, 0.58, 0.16, 0.36, BABY_ROSE)
    mesh.add_box(-0.28, 0.14, -0.26, 0.34, 0.22, 0.28, BABY_SAGE)
    mesh.add_box(-0.52, 0.08, 0.06, -0.12, 0.18, 0.48, DIAPER_WHITE)
    return mesh


def build_diaper_clothesline() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        px = sx * 1.35
        mesh.add_box(px - 0.09, 0.0, -0.28, px + 0.09, 0.14, 0.28, OAK_DARK)
        mesh.add_box(px - 0.055, 0.12, -0.06, px + 0.055, 1.72, 0.06, ELM_WOOD)
    for ly in (1.56, 1.02):
        _add_rod(mesh, (-1.45, ly, 0.0), (1.45, ly, 0.0), 0.022, REED_GOLD, 8)
    for row_i, ly in enumerate((1.56, 1.02)):
        for k in range(5):
            dx = -1.04 + k * 0.52
            hz = 0.048 if (k + row_i) % 2 == 0 else 0.042
            mesh.add_box(dx - 0.21, ly - 0.44, -hz, dx + 0.21, ly + 0.03, hz, DIAPER_WHITE)
            mesh.add_box(dx - 0.025, ly - 0.02, -hz - 0.02, dx + 0.025, ly + 0.07, hz + 0.02, OAK_DARK)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "single", builder)


def _spec_multi(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "multi", builder)


SPECS = (
    _spec_single("ingrove_watchtower_leaf_blind", "watchtower-bough-blind.glb", "bush", "I3", build_watchtower_leaf_blind),
    _spec_single("ingrove_watch_post_bench", "watch-post-bench.glb", "block", "I3", build_watch_post_bench),
    _spec_single("ingrove_warrior_mantle", "warrior-mantle.glb", "block", "I3", build_warrior_mantle),
    _spec_single("ingrove_crossed_swords_shields", "crossed-swords-shields.glb", "panel", "I3", build_crossed_swords_shields),
    _spec_single("ingrove_warrior_cot", "warrior-cot.glb", "block", "I3", build_warrior_cot),
    _spec_single("ingrove_simple_table", "simple-table.glb", "block", "I3", build_simple_table),
    _spec_single("ingrove_simple_chair", "simple-chair.glb", "block", "I3", build_simple_chair),
    _spec_single("ingrove_curio_shelves_fornost", "curio-shelves-fornost.glb", "panel", "I3", build_curio_shelves_fornost),
    _spec_single("ingrove_curio_shelves_relics", "curio-shelves-relics.glb", "panel", "I3", build_curio_shelves_relics),
    _spec_single("ingrove_flask_table", "flask-table.glb", "block", "I4", build_flask_table),
    _spec_multi("ingrove_door_lantern_cluster", "door-lantern-cluster.glb", "panel", "I4", build_door_lantern_cluster),
    _spec_single("ingrove_flour_shop_counter", "flour-shop-counter.glb", "block", "I4", build_flour_shop_counter),
    _spec_single("ingrove_wall_blanket_meat_rack", "wall-blanket-meat-rack.glb", "block", "I4", build_wall_blanket_meat_rack),
    _spec_multi("ingrove_bread_stove", "bread-stove.glb", "block", "I4", build_bread_stove),
    _spec_single("ingrove_flour_kitchen_counter", "flour-kitchen-counter.glb", "block", "I4", build_flour_kitchen_counter),
    _spec_single("ingrove_family_clothesline", "family-clothesline.glb", "panel", "I4", build_family_clothesline),
    _spec_single("ingrove_huge_brown_stove", "huge-brown-stove.glb", "block", "I4", build_huge_brown_stove),
    _spec_single("ingrove_cosy_oak_bed", "cosy-oak-bed.glb", "block", "I4", build_cosy_oak_bed),
    _spec_single("ingrove_nursery_clutter_chest", "nursery-clutter-chest.glb", "block", "I4", build_nursery_clutter_chest),
    _spec_single("ingrove_baby_blanket_pile", "baby-blanket-pile.glb", "block", "I4", build_baby_blanket_pile),
    _spec_single("ingrove_diaper_clothesline", "diaper-clothesline.glb", "block", "I4", build_diaper_clothesline),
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
    parser.add_argument("--batch", action="append", choices=("I3", "I4"))
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    rows = generate(batches=batches)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
