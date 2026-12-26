from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/bree_landmarks"

WOOD = "6e4f35"
WOOD_DARK = "4a3423"
WHITE_PAINT = "e6e3da"
STRAW = "c9a85c"
RED_TARGET = "b82b24"
STONE_A = "8a857c"
STONE_B = "767168"
STONE_C = "999388"
EARTH = "6b5642"
EARTH_DARK = "544333"
IRON = "444a50"
STEEL = "a4aeb6"
RUST = "7a4832"
OAK_WARM = "8a623c"
OAK_DARK = "523722"
GOLD_TRIM = "c49a42"
ASH_PALE = "c8b48e"
EMBER = "e0521c"
COAL = "242224"
PARCHMENT = "d8c9a3"
MAP_GREEN = "5e7a52"
GRIME_WOOD = "3b332b"
WATER_GREY = "58899c"


def _box(mesh: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, colour: str) -> None:
    paint = srgb_hex(colour)
    p = [
        np.array([x0, y0, z0]), np.array([x1, y0, z0]), np.array([x1, y1, z0]), np.array([x0, y1, z0]),
        np.array([x0, y0, z1]), np.array([x1, y0, z1]), np.array([x1, y1, z1]), np.array([x0, y1, z1]),
    ]
    for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
        mesh.add_fan([p[i] for i in face], paint)


def _cylinder(mesh: MeshBuilder, a: tuple[float, float, float], b: tuple[float, float, float], r0: float, r1: float, colour: str, sides: int = 10) -> None:
    pa, pb = np.array(a, float), np.array(b, float)
    axis = pb - pa
    axis = axis / np.linalg.norm(axis)
    u = np.cross(axis, [1.0, 0.0, 0.0] if abs(axis[0]) < 0.9 else [0.0, 1.0, 0.0])
    u /= np.linalg.norm(u)
    v = np.cross(axis, u)
    ring = [cos(i * 2.0 * pi / sides) * u + sin(i * 2.0 * pi / sides) * v for i in range(sides)]
    paint = srgb_hex(colour)
    for p, q in pairwise([*ring, ring[0]]):
        mesh.add_fan([pa + r0 * p, pa + r0 * q, pb + r1 * q, pb + r1 * p], paint)
    mesh.add_fan([pa + r0 * p for p in reversed(ring)], paint)
    mesh.add_fan([pb + r1 * p for p in ring], paint)


def archery_targets_row() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.32, 0.0, -5.25, 0.32, 0.12, 5.25, WOOD_DARK)
    _box(mesh, -0.06, 0.96, -5.15, 0.08, 1.12, 5.15, WOOD)
    zs = (-4.375, -2.625, -0.875, 0.875, 2.625, 4.375)
    for tz in zs:
        _cylinder(mesh, (-0.18, 0.10, tz), (0.04, 1.62, tz), 0.055, 0.048, WOOD_DARK, 6)
        _cylinder(mesh, (0.24, 0.10, tz), (0.04, 1.56, tz), 0.050, 0.044, WOOD_DARK, 6)
        _cylinder(mesh, (-0.12, 1.16, tz), (0.14, 1.16, tz), 0.62, 0.62, STRAW, 14)
        _cylinder(mesh, (-0.15, 1.16, tz), (-0.11, 1.16, tz), 0.48, 0.48, RED_TARGET, 14)
        _cylinder(mesh, (-0.18, 1.16, tz), (-0.14, 1.16, tz), 0.34, 0.34, WHITE_PAINT, 14)
        _cylinder(mesh, (-0.21, 1.16, tz), (-0.17, 1.16, tz), 0.20, 0.20, RED_TARGET, 14)
        _cylinder(mesh, (-0.24, 1.16, tz), (-0.20, 1.16, tz), 0.09, 0.09, WHITE_PAINT, 10)
    return mesh


def archery_distance_logs() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-2.4, 0.0, 2.4):
        _box(mesh, lx - 0.14, 0.0, -4.10, lx + 0.14, 0.06, 4.10, WOOD_DARK)
        _box(mesh, lx - 0.11, 0.06, -4.06, lx + 0.11, 0.11, 4.06, WHITE_PAINT)
    return mesh


def highbluff_dais() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.42, 0.0, -2.42, 2.42, 0.14, 2.42, STONE_B)
    _box(mesh, -1.96, 0.14, -1.96, 1.96, 0.30, 1.96, STONE_A)
    blocks = (
        (-2.34, 0.14, -2.30, -1.22, 0.20, -1.98, STONE_C),
        (-1.16, 0.14, -2.36, 0.18, 0.22, -1.98, STONE_A),
        (0.24, 0.14, -2.28, 1.38, 0.19, -1.98, STONE_C),
        (1.44, 0.14, -2.34, 2.34, 0.21, -1.98, STONE_B),
        (-2.34, 0.14, 1.98, -1.04, 0.21, 2.34, STONE_A),
        (-0.98, 0.14, 1.98, 0.42, 0.19, 2.32, STONE_C),
        (0.48, 0.14, 1.98, 1.54, 0.22, 2.36, STONE_A),
        (1.60, 0.14, 1.98, 2.32, 0.20, 2.28, STONE_B),
        (-2.32, 0.14, -1.86, -1.98, 0.20, -0.32, STONE_C),
        (-2.36, 0.14, -0.26, -1.98, 0.22, 1.84, STONE_A),
        (1.98, 0.14, -1.82, 2.34, 0.21, 0.16, STONE_C),
        (1.98, 0.14, 0.22, 2.32, 0.19, 1.86, STONE_A),
        (-1.76, 0.30, -1.72, -0.22, 0.35, -0.18, STONE_C),
        (0.06, 0.30, -1.68, 1.74, 0.34, -0.06, STONE_B),
        (-1.72, 0.30, 0.08, 0.18, 0.36, 1.72, STONE_A),
        (0.28, 0.30, 0.14, 1.70, 0.35, 1.68, STONE_C),
    )
    for x0, y0, z0, x1, y1, z1, col in blocks:
        _box(mesh, x0, y0, z0, x1, y1, z1, col)
    _cylinder(mesh, (0.0, 0.28, 0.0), (0.0, 0.44, 0.0), 1.38, 1.32, STONE_B, 10)
    _cylinder(mesh, (0.0, 0.44, 0.0), (0.0, 0.96, 0.0), 1.24, 1.28, STONE_A, 10)
    _cylinder(mesh, (0.0, 0.94, 0.0), (0.0, 1.04, 0.0), 1.34, 1.34, STONE_C, 10)
    _cylinder(mesh, (0.0, 0.96, 0.0), (0.0, 1.08, 0.0), 1.12, 1.12, WATER_GREY, 10)
    _cylinder(mesh, (0.0, 1.06, 0.0), (0.0, 1.62, 0.0), 0.32, 0.24, STONE_A, 10)
    _cylinder(mesh, (0.0, 1.62, 0.0), (0.0, 1.78, 0.0), 0.56, 0.62, STONE_C, 10)
    _cylinder(mesh, (0.0, 1.76, 0.0), (0.0, 1.82, 0.0), 0.48, 0.48, WATER_GREY, 10)
    _cylinder(mesh, (0.0, 1.80, 0.0), (0.0, 2.08, 0.0), 0.14, 0.06, STONE_B, 8)
    return mesh


def scrap_metal_mound() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.34, 0.0), 1.32, 0.96, EARTH_DARK, 10)
    _cylinder(mesh, (0.0, 0.32, 0.0), (0.0, 0.62, 0.0), 0.96, 0.50, EARTH, 10)
    for ix, iy, iz in ((-0.52, 0.34, 0.36), (-0.28, 0.36, 0.42), (-0.40, 0.44, 0.38)):
        _box(mesh, ix - 0.14, iy, iz - 0.06, ix + 0.14, iy + 0.09, iz + 0.06, STEEL)
    _cylinder(mesh, (0.18, 0.48, -0.28), (0.64, 0.92, -0.64), 0.055, 0.018, STEEL, 6)
    _cylinder(mesh, (-0.12, 0.50, -0.18), (-0.54, 0.96, -0.48), 0.050, 0.016, IRON, 6)
    _box(mesh, 0.14, 0.34, 0.18, 0.62, 0.68, 0.30, IRON)
    _box(mesh, -0.78, 0.24, -0.32, -0.36, 0.56, -0.18, RUST)
    _cylinder(mesh, (0.68, 0.18, 0.04), (0.98, 0.56, 0.28), 0.045, 0.025, RUST, 6)
    return mesh


def dual_height_tables() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-1.55, -0.15):
        for lz in (-0.36, 0.36):
            _box(mesh, lx - 0.05, 0.0, lz - 0.05, lx + 0.05, 0.76, lz + 0.05, OAK_DARK)
    _box(mesh, -1.70, 0.76, -0.46, 0.0, 0.84, 0.46, OAK_WARM)
    _box(mesh, -1.66, 0.84, -0.42, -0.04, 0.865, 0.42, GOLD_TRIM)
    for sx in (-1.25, -0.45):
        for sz in (-0.68, 0.68):
            _cylinder(mesh, (sx, 0.0, sz), (sx, 0.48, sz), 0.12, 0.10, OAK_DARK, 8)
            _cylinder(mesh, (sx, 0.48, sz), (sx, 0.54, sz), 0.18, 0.18, OAK_WARM, 10)
    for lx in (0.45, 1.55):
        for lz in (-0.30, 0.30):
            _box(mesh, lx - 0.045, 0.0, lz - 0.045, lx + 0.045, 0.48, lz + 0.045, OAK_DARK)
    _box(mesh, 0.32, 0.48, -0.38, 1.68, 0.55, 0.38, OAK_WARM)
    _box(mesh, 0.36, 0.55, -0.34, 1.64, 0.575, 0.34, GOLD_TRIM)
    for sx in (0.68, 1.32):
        for sz in (-0.58, 0.58):
            _cylinder(mesh, (sx, 0.0, sz), (sx, 0.30, sz), 0.10, 0.085, OAK_DARK, 8)
            _cylinder(mesh, (sx, 0.30, sz), (sx, 0.35, sz), 0.15, 0.15, OAK_WARM, 10)
    return mesh


def taphouse_bar() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.32, 0.0, -3.30, 0.32, 1.00, 3.30, OAK_DARK)
    _box(mesh, -0.38, 1.00, -3.38, 0.42, 1.08, 3.38, OAK_WARM)
    for sz in (-2.25, -0.75, 0.75, 2.25):
        _cylinder(mesh, (0.68, 0.0, sz), (0.68, 0.62, sz), 0.11, 0.09, OAK_DARK, 8)
        _cylinder(mesh, (0.68, 0.62, sz), (0.68, 0.68, sz), 0.18, 0.18, OAK_WARM, 10)
    _box(mesh, -1.28, 0.0, -2.50, -0.56, 0.16, 2.50, WOOD_DARK)
    for bz in (-1.65, 0.0, 1.65):
        _cylinder(mesh, (-0.92, 0.16, bz), (-0.92, 0.94, bz), 0.30, 0.30, WOOD, 12)
        _cylinder(mesh, (-0.92, 0.32, bz), (-0.92, 0.38, bz), 0.315, 0.315, STEEL, 12)
        _cylinder(mesh, (-0.92, 0.74, bz), (-0.92, 0.80, bz), 0.315, 0.315, STEEL, 12)
        _cylinder(mesh, (-0.64, 0.54, bz), (-0.48, 0.54, bz), 0.032, 0.024, GOLD_TRIM, 6)
    return mesh


def taphouse_round_table() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.10, 0.0), 0.32, 0.24, OAK_DARK, 10)
    _cylinder(mesh, (0.0, 0.10, 0.0), (0.0, 0.74, 0.0), 0.10, 0.09, OAK_DARK, 8)
    _cylinder(mesh, (0.0, 0.74, 0.0), (0.0, 0.80, 0.0), 0.58, 0.58, OAK_WARM, 12)
    for i in range(3):
        a = 2.0 * pi * i / 3.0
        sx, sz = 0.78 * cos(a), 0.78 * sin(a)
        _cylinder(mesh, (sx, 0.0, sz), (sx, 0.44, sz), 0.10, 0.085, OAK_DARK, 8)
        _cylinder(mesh, (sx, 0.44, sz), (sx, 0.50, sz), 0.17, 0.17, OAK_WARM, 10)
    return mesh


def long_anvil() -> MeshBuilder:
    mesh = MeshBuilder()
    for bx in (-0.58, 0.58):
        _box(mesh, bx - 0.26, 0.0, -0.32, bx + 0.26, 0.50, 0.32, WOOD_DARK)
    _box(mesh, -0.84, 0.50, -0.22, 0.84, 0.64, 0.22, IRON)
    _box(mesh, -0.68, 0.64, -0.15, 0.68, 0.80, 0.15, IRON)
    _box(mesh, -0.92, 0.80, -0.22, 0.76, 0.96, 0.22, STEEL)
    _cylinder(mesh, (0.74, 0.88, 0.0), (1.18, 0.89, 0.0), 0.14, 0.03, STEEL, 8)
    return mesh


def twin_furnaces() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.20, 0.0, -0.82, 2.20, 0.22, 0.82, STONE_B)
    for fx in (-1.08, 1.08):
        _box(mesh, fx - 0.92, 0.22, -0.76, fx + 0.92, 1.48, 0.76, STONE_A)
        _box(mesh, fx - 0.72, 1.48, -0.62, fx + 0.72, 1.98, 0.62, STONE_C)
        _box(mesh, fx - 0.50, 1.98, -0.44, fx + 0.50, 2.48, 0.44, STONE_B)
        _box(mesh, fx - 0.52, 0.36, 0.68, fx + 0.52, 0.96, 0.80, COAL)
        _box(mesh, fx - 0.44, 0.40, 0.74, fx + 0.44, 0.72, 0.84, EMBER)
    return mesh


def fletcher_shaft_rack() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.35, 0.0, -0.36, 2.35, 0.12, 0.36, WOOD_DARK)
    for px in (-2.20, 0.0, 2.20):
        _box(mesh, px - 0.08, 0.12, -0.32, px + 0.08, 2.55, -0.18, WOOD_DARK)
    _box(mesh, -2.28, 1.32, -0.18, 2.28, 1.44, 0.28, WOOD)
    _box(mesh, -2.28, 2.38, -0.18, 2.28, 2.50, 0.28, WOOD)
    for sx in (-1.90, -1.55, -1.20, -0.85, -0.50, 0.50, 0.85, 1.20, 1.55, 1.90):
        _cylinder(mesh, (sx, 0.12, 0.05), (sx, 3.08, -0.06), 0.045, 0.036, ASH_PALE, 6)
    for bx in (-1.45, 1.45):
        _box(mesh, bx - 0.38, 0.0, 0.42, bx + 0.38, 0.42, 0.94, WOOD)
        _box(mesh, bx - 0.32, 0.42, 0.48, bx + 0.32, 0.48, 0.88, STEEL)
    return mesh


def guard_maps_board() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.72, 0.0, -0.18, 1.72, 0.14, 0.18, WOOD_DARK)
    _box(mesh, -1.66, 0.14, -0.12, 1.66, 2.34, 0.08, WOOD)
    _box(mesh, -1.72, 2.34, -0.16, 1.72, 2.44, 0.14, WOOD_DARK)
    for mx, my in ((-1.10, 1.78), (0.0, 1.82), (1.10, 1.76), (-0.55, 1.18), (0.60, 1.20)):
        _box(mesh, mx - 0.44, my - 0.24, 0.08, mx + 0.44, my + 0.24, 0.13, PARCHMENT)
        _box(mesh, mx - 0.34, my - 0.14, 0.13, mx + 0.26, my + 0.12, 0.155, MAP_GREEN)
        _box(mesh, mx - 0.30, my - 0.02, 0.155, mx + 0.32, my + 0.02, 0.175, RED_TARGET)
    for lx in (-0.90, 0.90):
        for lz in (0.28, 0.86):
            _box(mesh, lx - 0.05, 0.0, lz - 0.05, lx + 0.05, 0.74, lz + 0.05, OAK_DARK)
    _box(mesh, -1.04, 0.74, 0.20, 1.04, 0.82, 0.94, OAK_WARM)
    _box(mesh, -0.32, 0.82, 0.40, 0.32, 0.88, 0.76, PARCHMENT)
    return mesh


def ferny_grimy_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-0.78, 0.78):
        for lz in (-0.36, 0.36):
            _box(mesh, lx - 0.05, 0.0, lz - 0.05, lx + 0.05, 0.72, lz + 0.05, GRIME_WOOD)
    _box(mesh, -0.92, 0.72, -0.48, 0.92, 0.80, 0.48, WOOD_DARK)
    _cylinder(mesh, (-0.34, 0.80, 0.10), (-0.34, 0.96, 0.10), 0.065, 0.055, EARTH, 8)
    _cylinder(mesh, (0.28, 0.80, -0.08), (0.28, 0.94, -0.08), 0.032, 0.028, PARCHMENT, 8)
    _cylinder(mesh, (0.98, 0.18, 0.42), (1.36, 0.18, 0.42), 0.18, 0.18, GRIME_WOOD, 10)
    _cylinder(mesh, (0.98, 0.18, 0.42), (0.58, 0.34, 0.56), 0.036, 0.030, WOOD_DARK, 6)
    _cylinder(mesh, (0.98, 0.18, 0.42), (0.58, 0.08, 0.26), 0.036, 0.030, WOOD_DARK, 6)
    return mesh


def white_timber_wall_cross() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -3.40, 0.0, -0.10, 3.40, 0.16, 0.10, WHITE_PAINT)
    _box(mesh, -3.40, 3.74, -0.10, 3.40, 3.90, 0.10, WHITE_PAINT)
    for px in (-3.30, 0.0, 3.30):
        _box(mesh, px - 0.09, 0.16, -0.09, px + 0.09, 3.74, 0.09, WHITE_PAINT)
    _box(mesh, -3.21, 1.88, -0.08, 3.21, 2.02, 0.08, WHITE_PAINT)
    for bx0, bx1 in ((-3.22, -0.08), (0.08, 3.22)):
        _cylinder(mesh, (bx0, 0.16, 0.02), (bx1, 1.88, 0.02), 0.068, 0.068, WHITE_PAINT, 6)
        _cylinder(mesh, (bx0, 1.88, -0.02), (bx1, 0.16, -0.02), 0.062, 0.062, WHITE_PAINT, 6)
        _cylinder(mesh, (bx0, 2.02, 0.02), (bx1, 3.74, 0.02), 0.068, 0.068, WHITE_PAINT, 6)
        _cylinder(mesh, (bx0, 3.74, -0.02), (bx1, 2.02, -0.02), 0.062, 0.062, WHITE_PAINT, 6)
    return mesh


def white_timber_ceiling() -> MeshBuilder:
    mesh = MeshBuilder()
    for cz in (0.2, 3.2):
        _box(mesh, -9.28, 0.0, cz - 0.12, 9.28, 0.20, cz + 0.12, WHITE_PAINT)
    for cx in (-4.4, 4.4):
        _box(mesh, cx - 0.10, 0.02, -3.14, cx + 0.10, 0.22, 3.14, WHITE_PAINT)
    _box(mesh, -4.56, 0.0, -3.32, 4.56, 0.20, -3.08, WHITE_PAINT)
    _box(mesh, -0.08, 0.06, -3.14, 0.08, 0.26, 3.14, WHITE_PAINT)
    _cylinder(mesh, (-4.35, 0.24, -3.15), (4.35, 0.24, 3.15), 0.085, 0.085, WHITE_PAINT, 6)
    _cylinder(mesh, (-4.35, 0.28, 3.15), (4.35, 0.28, -3.15), 0.075, 0.075, WHITE_PAINT, 6)
    for a, b in (((0.0, 0.20, -3.10), (4.32, 0.20, 0.0)), ((4.32, 0.22, 0.0), (0.0, 0.22, 3.10)),
                 ((0.0, 0.20, 3.10), (-4.32, 0.20, 0.0)), ((-4.32, 0.22, 0.0), (0.0, 0.22, -3.10))):
        _cylinder(mesh, a, b, 0.072, 0.072, WHITE_PAINT, 6)
    return mesh


PARTS = {
    "archery-targets-row": archery_targets_row,
    "archery-distance-logs": archery_distance_logs,
    "highbluff-dais": highbluff_dais,
    "scrap-metal-mound": scrap_metal_mound,
    "dual-height-tables": dual_height_tables,
    "taphouse-bar": taphouse_bar,
    "taphouse-round-table": taphouse_round_table,
    "long-anvil": long_anvil,
    "twin-furnaces": twin_furnaces,
    "fletcher-shaft-rack": fletcher_shaft_rack,
    "guard-maps-board": guard_maps_board,
    "ferny-grimy-table": ferny_grimy_table,
    "white-timber-wall-cross": white_timber_wall_cross,
    "white-timber-ceiling": white_timber_ceiling,
}


def _write_uv_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    pos = np.asarray(builder.verts, dtype="<f4")
    nor = np.asarray(builder.norms, dtype="<f4")
    col = np.asarray(builder.cols, dtype="<f4")
    idx = np.asarray(builder.indices, dtype="<u4")
    uv = np.zeros((len(pos), 2), dtype="<f4")
    low, high = pos.min(axis=0), pos.max(axis=0)
    span = np.maximum(high - low, 1e-4)
    abs_n = np.abs(nor)
    top_mask = (abs_n[:, 1] >= abs_n[:, 0]) & (abs_n[:, 1] >= abs_n[:, 2])
    x_mask = (~top_mask) & (abs_n[:, 0] >= abs_n[:, 2])
    z_mask = (~top_mask) & (~x_mask)
    uv[top_mask, 0] = (pos[top_mask, 0] - low[0]) / span[0]
    uv[top_mask, 1] = (pos[top_mask, 2] - low[2]) / span[2]
    uv[x_mask, 0] = (pos[x_mask, 2] - low[2]) / span[2]
    uv[x_mask, 1] = (pos[x_mask, 1] - low[1]) / span[1]
    uv[z_mask, 0] = (pos[z_mask, 0] - low[0]) / span[0]
    uv[z_mask, 1] = (pos[z_mask, 1] - low[1]) / span[1]

    chunks = [pos.tobytes(), nor.tobytes(), col.tobytes(), uv.tobytes(), idx.tobytes()]
    offsets, total = [], 0
    for chunk in chunks:
        offsets.append(total)
        total += len(chunk)
    blob = b"".join(chunks)
    if total % 4:
        blob += b"\x00" * (4 - total % 4)

    doc = {
        "asset": {"version": "2.0", "generator": "indemma-bree-landmarks", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Bree landmarks",
                       "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.90}}],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": offsets[0], "byteLength": len(chunks[0]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[1], "byteLength": len(chunks[1]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[2], "byteLength": len(chunks[2]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[3], "byteLength": len(chunks[3]), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[4], "byteLength": len(chunks[4]), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3",
             "min": low.tolist(), "max": high.tolist()},
            {"bufferView": 1, "componentType": 5126, "count": len(nor), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(col), "type": "VEC4"},
            {"bufferView": 3, "componentType": 5126, "count": len(uv), "type": "VEC2"},
            {"bufferView": 4, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
        ],
    }
    raw_json = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    if len(raw_json) % 4:
        raw_json += b" " * (4 - len(raw_json) % 4)
    header = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(raw_json) + 8 + len(blob))
    body = struct.pack("<II", len(raw_json), 0x4E4F534A) + raw_json + struct.pack("<II", len(blob), 0x004E4942) + blob
    path.write_bytes(header + body)
    return {"tris": len(idx) // 3, "min": low.tolist(), "max": high.tolist()}


def write_all(folder: Path = FOLDER) -> dict:
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    out = {}
    for name, builder in PARTS.items():
        out[name] = _write_uv_glb(folder / f"{name}.glb", builder(), {"part": name})
    return out


if __name__ == "__main__":
    print(write_all())
