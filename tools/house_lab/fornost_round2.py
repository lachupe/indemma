from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/fornost_round2"

STONE = "98948c"
STONE_DARK = "747068"
STONE_LIGHT = "b4b0a6"
MOSS = "586e46"
WOOD = "6e4e34"
WOOD_DARK = "483220"
RED_SIGN = "a82220"
GOLD = "d8ae42"
CANOPY_RED = "9e2a28"
CANOPY_GOLD = "cfa03a"
IRON = "3a4046"
SAND = "bfa97c"
MARBLE_WHITE = "e6e3da"
PARCHMENT = "d8c9a3"
SULPHUR_WATER = "c8c27a"
BRONZE = "a87c3c"
BOOK_RED = "8f2e28"
BOOK_BLUE = "2f4a73"
BOOK_GREEN = "3d6642"
BOOK_OCHRE = "a87e38"
FLASK_EMERALD = "3ca36a"
FLASK_COBALT = "3b6eb8"
FLASK_AMBER = "d48c2e"
FLASK_CRIMSON = "b8353a"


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


def _octa_cluster(mesh: MeshBuilder, centre: tuple[float, float, float], rx: float, ry: float, rz: float, colour: str) -> None:
    paint = srgb_hex(colour)
    cx, cy, cz = centre
    top = np.array([cx, cy + ry, cz])
    bot = np.array([cx, cy - ry, cz])
    eq = [np.array([cx + rx * cos(i * pi / 3.0), cy, cz + rz * sin(i * pi / 3.0)]) for i in range(6)]
    for p, q in pairwise([*eq, eq[0]]):
        mesh.add_fan([q, p, top], paint)
        mesh.add_fan([p, q, bot], paint)


def _ring_wall(mesh: MeshBuilder, y0: float, y1: float, r_in: float, r_out: float, sides: int, colour: str) -> None:
    paint = srgb_hex(colour)
    for i in range(sides):
        a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
        c0, s0, c1, s1 = cos(a0), -sin(a0), cos(a1), -sin(a1)
        p = [
            np.array([r_out * c0, y0, r_out * s0]), np.array([r_out * c1, y0, r_out * s1]),
            np.array([r_out * c1, y1, r_out * s1]), np.array([r_out * c0, y1, r_out * s0]),
            np.array([r_in * c0, y0, r_in * s0]), np.array([r_in * c1, y0, r_in * s1]),
            np.array([r_in * c1, y1, r_in * s1]), np.array([r_in * c0, y1, r_in * s0]),
        ]
        for face in ((0, 1, 2, 3), (5, 4, 7, 6), (3, 2, 6, 7), (4, 5, 1, 0), (0, 3, 7, 4), (1, 5, 6, 2)):
            mesh.add_fan([p[idx] for idx in face], paint)


def jesters_stage() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.70, 0.0, -1.45, 1.70, 0.28, 1.45, WOOD_DARK)
    _box(mesh, -1.66, 0.28, -1.41, 1.66, 0.34, 1.41, WOOD)
    for px in (-1.52, 1.52):
        _cylinder(mesh, (px, 0.32, 1.26), (px, 3.16, 1.26), 0.085, 0.075, WOOD_DARK, 8)
        _cylinder(mesh, (px, 0.32, -1.26), (px, 3.16, -1.26), 0.085, 0.075, WOOD_DARK, 8)
    _cylinder(mesh, (-1.05, 0.34, 0.55), (-1.05, 0.72, 0.55), 0.24, 0.24, CANOPY_RED, 10)
    _cylinder(mesh, (-1.05, 0.72, 0.55), (-1.05, 0.76, 0.55), 0.22, 0.22, SAND, 10)
    return mesh


def jesters_canopy() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.50, 0.0, -2.20, 2.50, 0.14, 2.20, WOOD_DARK)
    stripes = (-2.1, -1.4, -0.7, 0.0, 0.7, 1.4, 2.1)
    for idx, sx in enumerate(stripes):
        col = CANOPY_RED if idx % 2 == 0 else CANOPY_GOLD
        _box(mesh, sx - 0.34, 0.14, -2.14, sx + 0.34, 0.34, 2.14, col)
    _box(mesh, -1.85, 0.34, -1.45, 1.85, 0.58, 1.45, CANOPY_RED)
    _box(mesh, -1.15, 0.58, -0.75, 1.15, 0.80, 0.75, CANOPY_GOLD)
    _cylinder(mesh, (0.0, 0.78, 0.0), (0.0, 1.02, 0.0), 0.06, 0.02, GOLD, 8)
    return mesh


def old_gateway_pier() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.64, 0.0, -0.64, 0.64, 0.32, 0.64, STONE_DARK)
    _box(mesh, -0.54, 0.32, -0.54, 0.54, 2.95, 0.54, STONE)
    _box(mesh, -0.60, 2.95, -0.60, 0.60, 3.60, 0.60, STONE_LIGHT)
    _box(mesh, -0.58, 1.45, 0.50, 0.18, 1.92, 0.58, MOSS)
    _box(mesh, 0.12, 2.15, -0.58, 0.56, 2.68, -0.50, MOSS)
    return mesh


def old_gateway_lintel() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.58, 0.0, -4.18, 0.58, 0.62, 4.18, STONE)
    _box(mesh, -0.64, 0.62, -4.22, 0.64, 0.84, 4.22, STONE_DARK)
    for cz, h in ((-3.50, 0.36), (-1.95, 0.28), (-0.45, 0.20), (1.35, 0.34), (3.10, 0.38)):
        _box(mesh, -0.52, 0.84, cz - 0.52, 0.52, 0.84 + h, cz + 0.52, STONE_LIGHT)
    return mesh


def crown_inn_sign() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.26, 0.0, -0.26, 0.26, 0.26, 0.26, STONE_DARK)
    _cylinder(mesh, (0.0, 0.24, 0.0), (0.0, 3.62, 0.0), 0.065, 0.055, IRON, 8)
    _cylinder(mesh, (0.0, 3.36, 0.0), (1.68, 3.36, 0.0), 0.042, 0.036, IRON, 8)
    _cylinder(mesh, (0.0, 2.68, 0.0), (0.76, 3.36, 0.0), 0.030, 0.030, IRON, 8)
    for hx in (0.48, 1.44):
        _cylinder(mesh, (hx, 2.94, 0.0), (hx, 3.36, 0.0), 0.022, 0.022, IRON, 6)
    _box(mesh, 0.30, 1.98, -0.05, 1.62, 2.96, 0.05, IRON)
    _box(mesh, 0.36, 2.04, -0.065, 1.56, 2.90, 0.065, RED_SIGN)
    for sign in (-1.0, 1.0):
        z0 = sign * 0.065
        z1 = sign * 0.105
        za, zb = (z0, z1) if z0 < z1 else (z1, z0)
        _box(mesh, 0.64, 2.26, za, 1.28, 2.42, zb, GOLD)
        for px in (0.72, 0.96, 1.20):
            _box(mesh, px - 0.07, 2.42, za, px + 0.07, 2.68, zb, GOLD)
    return mesh


def fighting_pit() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.09, 0.0), 2.04, 2.04, SAND, 8)
    pts = [(2.18 * cos(i * pi / 4.0), 2.18 * sin(i * pi / 4.0)) for i in range(8)]
    for x, z in pts:
        _cylinder(mesh, (x, 0.0, z), (x, 0.84, z), 0.08, 0.072, WOOD_DARK, 6)
    for idx in range(8):
        x0, z0 = pts[idx]
        x1, z1 = pts[(idx + 1) % 8]
        r_rail = 0.050 if idx % 2 == 0 else 0.042
        dy = 0.0 if idx % 2 == 0 else 0.016
        _cylinder(mesh, (x0, 0.68 + dy, z0), (x1, 0.68 + dy, z1), r_rail, r_rail, WOOD, 6)
        _cylinder(mesh, (x0, 0.34 + dy, z0), (x1, 0.34 + dy, z1), r_rail, r_rail, WOOD_DARK, 6)
    return mesh


def valar_temple_statue() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.24, 0.0), 0.56, 0.52, STONE_DARK, 8)
    _cylinder(mesh, (0.0, 0.24, 0.0), (0.0, 1.04, 0.0), 0.44, 0.42, STONE_LIGHT, 8)
    _cylinder(mesh, (0.0, 1.04, 0.0), (0.0, 1.14, 0.0), 0.48, 0.48, MARBLE_WHITE, 8)
    _cylinder(mesh, (0.0, 1.12, 0.0), (0.0, 1.88, 0.0), 0.28, 0.19, MARBLE_WHITE, 10)
    _cylinder(mesh, (0.0, 1.86, 0.0), (0.0, 2.24, 0.0), 0.19, 0.22, MARBLE_WHITE, 10)
    _box(mesh, -0.32, 2.02, -0.15, 0.32, 2.26, 0.13, STONE_LIGHT)
    _cylinder(mesh, (0.0, 2.24, 0.0), (0.0, 2.34, 0.0), 0.08, 0.075, MARBLE_WHITE, 8)
    _octa_cluster(mesh, (0.0, 2.48, 0.01), 0.13, 0.16, 0.14, MARBLE_WHITE)
    _box(mesh, -0.025, 2.43, 0.11, 0.025, 2.51, 0.17, MARBLE_WHITE)
    _ring_wall(mesh, 2.55, 2.61, 0.10, 0.135, 8, GOLD)
    _cylinder(mesh, (-0.28, 2.14, 0.02), (-0.18, 1.82, 0.18), 0.068, 0.056, MARBLE_WHITE, 8)
    _cylinder(mesh, (-0.18, 1.82, 0.18), (-0.02, 1.86, 0.22), 0.052, 0.048, MARBLE_WHITE, 8)
    _box(mesh, -0.10, 1.76, 0.20, 0.08, 1.98, 0.26, GOLD)
    _cylinder(mesh, (0.28, 2.14, 0.02), (0.34, 1.88, 0.16), 0.068, 0.056, MARBLE_WHITE, 8)
    _cylinder(mesh, (0.34, 1.12, 0.16), (0.34, 2.68, 0.16), 0.026, 0.026, GOLD, 8)
    _octa_cluster(mesh, (0.34, 2.74, 0.16), 0.09, 0.11, 0.09, GOLD)
    return mesh


def council_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-1.85, 0.0, 1.85):
        for lz in (-0.62, 0.62):
            _box(mesh, lx - 0.08, 0.0, lz - 0.08, lx + 0.08, 0.76, lz + 0.08, WOOD_DARK)
    _box(mesh, -2.10, 0.76, -0.78, 2.10, 0.86, 0.78, WOOD)
    _box(mesh, -1.96, 0.86, -0.66, 1.96, 0.885, 0.66, GOLD)
    for sx in (-1.30, 0.0, 1.30):
        _box(mesh, sx - 0.22, 0.885, -0.16, sx + 0.22, 0.92, 0.16, PARCHMENT)
        for cz, back_z in ((-1.12, -1.32), (1.12, 1.32)):
            _box(mesh, sx - 0.24, 0.0, cz - 0.22, sx + 0.24, 0.48, cz + 0.22, WOOD_DARK)
            _box(mesh, sx - 0.24, 0.48, back_z - 0.06, sx + 0.24, 1.12, back_z + 0.06, WOOD)
    return mesh


def post_counter() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.90, 0.0, -0.36, 1.90, 0.98, 0.36, WOOD_DARK)
    _box(mesh, -1.96, 0.98, -0.42, 1.96, 1.06, 0.42, WOOD)
    _box(mesh, -1.86, 0.0, -1.16, 1.86, 2.18, -0.72, WOOD_DARK)
    for sy in (0.60, 1.10, 1.60):
        _box(mesh, -1.78, sy, -0.74, 1.78, sy + 0.06, -0.64, WOOD)
        for px in (-1.35, -0.45, 0.45, 1.35):
            _box(mesh, px - 0.24, sy + 0.06, -0.74, px + 0.24, sy + 0.24, -0.66, PARCHMENT)
    for lx in (-0.85, 0.85):
        _box(mesh, lx - 0.06, 0.0, 0.72, lx + 0.06, 0.76, 0.86, WOOD_DARK)
    _box(mesh, -0.96, 0.76, 0.42, 0.96, 0.84, 0.92, WOOD)
    _box(mesh, -0.30, 0.84, 0.54, 0.30, 0.88, 0.82, PARCHMENT)
    return mesh


def thermal_pool_rim() -> MeshBuilder:
    mesh = MeshBuilder()
    _ring_wall(mesh, 0.0, 0.14, 2.74, 3.28, 8, STONE_DARK)
    _ring_wall(mesh, 0.14, 0.22, 2.70, 3.20, 8, STONE)
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.08, 0.0), 2.74, 2.74, STONE_DARK, 8)
    _cylinder(mesh, (0.0, 0.08, 0.0), (0.0, 0.15, 0.0), 2.70, 2.70, SULPHUR_WATER, 8)
    return mesh


def wall_bronze_plaque() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.14, 0.0, -0.64, 0.14, 1.82, 0.64, STONE_DARK)
    _box(mesh, 0.12, 0.96, -0.52, 0.20, 1.66, 0.52, STONE_LIGHT)
    _box(mesh, 0.18, 1.04, -0.44, 0.24, 1.58, 0.44, BRONZE)
    return mesh


def passage_flank() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -2.44, 0.02, -7.88, 2.08, 4.54, 7.88, STONE_DARK)
    stone = ("afa99b", "b3afa5", "99978f", "b4b1a9", "a6a197")
    for row in range(7):
        y = 0.40 + row * 0.54
        cuts = [-7.87, *[i * 1.4 + (row % 2) * 0.7 for i in range(-5, 6)], 7.87]
        for i, (start, end) in enumerate(pairwise(cuts)):
            _box(mesh, 2.02, y, start + 0.014, 2.18 + (i + row) % 3 * 0.012, y + 0.514, end - 0.014, stone[(3 * i + row) % len(stone)])
    _box(mesh, -2.41, 0.0, -7.85, 2.36, 0.39, 7.85, "878375")
    _box(mesh, 1.96, 4.16, -7.86, 2.39, 4.56, 7.86, STONE_LIGHT)
    for z in (-6.85, -2.86, 2.86, 6.85):
        _box(mesh, 1.97, 0.16, z - 0.45, 2.40, 4.43, z + 0.45, STONE)
        _box(mesh, 2.05, 0.05, z - 0.56, 2.44, 0.64, z + 0.56, STONE_DARK)
        _box(mesh, 2.03, 3.80, z - 0.57, 2.43, 4.48, z + 0.57, STONE_LIGHT)
    return mesh


def tower_foot() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -7.65, 0.04, -7.65, 7.65, 4.52, 7.65, STONE)
    _box(mesh, -7.99, 0.0, -7.99, 7.99, 0.52, 7.99, STONE_DARK)
    _box(mesh, -7.94, 4.05, -7.94, 7.94, 4.56, 7.94, STONE_LIGHT)
    for edge in (-7.92, 7.92):
        _box(mesh, -7.98, 4.49, edge - 0.06, 7.98, 4.6, edge + 0.06, STONE)
        _box(mesh, edge - 0.06, 4.49, -7.85, edge + 0.06, 4.6, 7.85, STONE)
    for x in (-7.16, 7.16):
        for z in (-7.16, 7.16):
            _box(mesh, x - 0.70, 0.27, z - 0.70, x + 0.70, 4.32, z + 0.70, "b8b4aa")
    for y in (1.24, 2.23, 3.22):
        _box(mesh, -7.73, y, -7.73, 7.73, y + 0.13, 7.73, "aba699")
    return mesh


def overhead_machicolations() -> MeshBuilder:
    mesh = MeshBuilder()
    for cx in (-2.05, 2.05):
        _box(mesh, cx - 0.24, 0.0, -2.20, cx + 0.24, 0.36, 2.20, STONE_DARK)
    for cz in (-2.05, 2.05):
        _box(mesh, -1.84, 0.02, cz - 0.22, 1.84, 0.34, cz + 0.22, STONE)
    for bx in (-1.20, -0.40, 0.40, 1.20):
        _box(mesh, bx - 0.08, 0.08, -1.86, bx + 0.08, 0.28, 1.86, IRON)
    for bz in (-1.20, 0.0, 1.20):
        _box(mesh, -1.86, 0.10, bz - 0.07, 1.86, 0.26, bz + 0.07, IRON)
    return mesh


def briefing_lectern() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.26, 0.0, -0.34, -0.58, 0.08, 0.34, WOOD_DARK)
    _box(mesh, -1.04, 0.06, -0.14, -0.80, 1.12, 0.14, WOOD)
    _box(mesh, -1.24, 1.08, -0.28, -0.60, 1.24, 0.28, WOOD_DARK)
    _box(mesh, -1.16, 1.22, -0.20, -0.68, 1.27, 0.20, PARCHMENT)
    for bx in (-0.18, 1.14):
        _box(mesh, bx - 0.07, 0.0, -0.26, bx + 0.07, 0.44, 0.26, WOOD_DARK)
    _box(mesh, -0.30, 0.42, -0.29, 1.26, 0.50, 0.29, WOOD)
    _box(mesh, -0.26, 0.16, -0.05, 1.22, 0.24, 0.05, WOOD_DARK)
    return mesh


def writing_desk() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.76, 0.76):
        _box(mesh, sx - 0.06, 0.0, -0.44, sx + 0.06, 0.76, -0.32, WOOD_DARK)
        _box(mesh, sx - 0.06, 0.0, 0.18, sx + 0.06, 0.76, 0.30, WOOD_DARK)
        _box(mesh, sx - 0.05, 0.18, -0.34, sx + 0.05, 0.26, 0.20, WOOD_DARK)
    _box(mesh, -0.84, 0.74, -0.48, 0.84, 0.84, 0.34, WOOD)
    _box(mesh, -0.78, 0.82, -0.44, 0.78, 0.96, -0.12, WOOD_DARK)
    _box(mesh, -0.72, 0.83, -0.14, 0.44, 0.87, 0.24, PARCHMENT)
    _cylinder(mesh, (0.58, 0.83, 0.08), (0.58, 0.95, 0.08), 0.045, 0.032, IRON, 8)
    _cylinder(mesh, (0.58, 0.92, 0.08), (0.68, 1.04, -0.04), 0.012, 0.008, MARBLE_WHITE, 6)
    for sx in (-0.42, 0.42):
        _box(mesh, sx - 0.05, 0.0, 0.38, sx + 0.05, 0.46, 0.48, WOOD_DARK)
    _box(mesh, -0.52, 0.44, 0.32, 0.52, 0.51, 0.54, WOOD)
    return mesh


def alchemist_bench() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.06, 1.06):
        for sz in (-0.46, 0.46):
            _box(mesh, sx - 0.07, 0.0, sz - 0.07, sx + 0.07, 0.82, sz + 0.07, WOOD_DARK)
    _box(mesh, -1.10, 0.20, -0.48, 1.10, 0.27, 0.48, WOOD_DARK)
    _box(mesh, -1.18, 0.80, -0.58, 1.18, 0.90, 0.58, WOOD)
    _box(mesh, -1.04, 0.88, -0.52, 1.04, 1.24, -0.34, WOOD_DARK)
    for (fx, fz, h, r0, r1, col) in (
        (-0.82, 0.14, 0.36, 0.12, 0.045, FLASK_EMERALD),
        (-0.42, -0.06, 0.44, 0.14, 0.05, FLASK_COBALT),
        (0.04, 0.18, 0.38, 0.13, 0.048, FLASK_AMBER),
        (0.46, -0.04, 0.42, 0.13, 0.046, FLASK_CRIMSON),
        (0.84, 0.16, 0.32, 0.11, 0.042, FLASK_EMERALD),
    ):
        _cylinder(mesh, (fx, 0.89, fz), (fx, 0.89 + h * 0.62, fz), r0, r1, col, 8)
        _cylinder(mesh, (fx, 0.89 + h * 0.58, fz), (fx, 0.89 + h, fz), r1 * 0.92, r1 * 0.85, STONE_LIGHT, 8)
    _cylinder(mesh, (-0.14, 0.885, -0.20), (-0.14, 1.18, -0.20), 0.12, 0.07, BRONZE, 8)
    _cylinder(mesh, (-0.14, 1.14, -0.20), (0.18, 1.38, -0.20), 0.04, 0.025, BRONZE, 6)
    for k, vx in enumerate((-0.78, -0.48, -0.18, 0.12, 0.42, 0.72)):
        col = (FLASK_CRIMSON, FLASK_AMBER, FLASK_COBALT, FLASK_EMERALD)[k % 4]
        _cylinder(mesh, (vx, 1.22, -0.43), (vx, 1.39 + 0.012 * (k % 3), -0.43), 0.042, 0.032, col, 6)
    return mesh


def library_bookcase() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.32, 0.0, -0.28, 1.32, 0.12, 0.28, WOOD_DARK)
    _box(mesh, -1.32, 2.50, -0.28, 1.32, 2.62, 0.28, WOOD_DARK)
    for sx in (-1.25, 1.25):
        _box(mesh, sx - 0.055, 0.10, -0.26, sx + 0.055, 2.52, 0.26, WOOD)
    _box(mesh, -1.24, 0.105, -0.27, 1.24, 2.515, -0.19, WOOD_DARK)
    book_cols = (BOOK_RED, BOOK_BLUE, BOOK_GREEN, BOOK_OCHRE, PARCHMENT)
    for s_idx, sy in enumerate((0.56, 1.04, 1.52, 2.00)):
        _box(mesh, -1.22, sy - 0.035, -0.21, 1.22, sy + 0.035, 0.24, WOOD)
        base_y = sy + 0.028
        for b in range(10):
            bx = -1.10 + b * 0.23
            bh = 0.28 + 0.025 * ((b + s_idx) % 4)
            bd = 0.18 + 0.012 * (b % 3)
            _box(mesh, bx - 0.085, base_y, -0.16, bx + 0.085, base_y + bh, -0.16 + bd, book_cols[(b + s_idx) % len(book_cols)])
    for b in range(10):
        bx = -1.10 + b * 0.23
        bh = 0.29 + 0.022 * (b % 4)
        bd = 0.18 + 0.012 * ((b + 1) % 3)
        _box(mesh, bx - 0.085, 0.115, -0.16, bx + 0.085, 0.115 + bh, -0.16 + bd, book_cols[(b + 2) % len(book_cols)])
    return mesh


PARTS = {
    "jesters-stage": jesters_stage,
    "jesters-canopy": jesters_canopy,
    "old-gateway-pier": old_gateway_pier,
    "old-gateway-lintel": old_gateway_lintel,
    "crown-inn-sign": crown_inn_sign,
    "fighting-pit": fighting_pit,
    "valar-temple-statue": valar_temple_statue,
    "council-table": council_table,
    "post-counter": post_counter,
    "thermal-pool-rim": thermal_pool_rim,
    "wall-bronze-plaque": wall_bronze_plaque,
    "overhead-machicolations": overhead_machicolations,
    "briefing-lectern": briefing_lectern,
    "writing-desk": writing_desk,
    "passage-flank": passage_flank,
    "tower-foot": tower_foot,
    "alchemist-bench": alchemist_bench,
    "library-bookcase": library_bookcase,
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
        "asset": {"version": "2.0", "generator": "indemma-fornost-round2", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Fornost round-2 landmarks",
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
