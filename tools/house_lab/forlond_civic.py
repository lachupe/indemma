from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/forlond_civic"

MARBLE = "e8e5dc"
MARBLE_SHADE = "cfc9bc"
MARBLE_TRIM = "b8b1a2"
SILVER = "bfc7cf"
GOLD = "d4ab46"
OAK = "7c5c3c"
OAK_DARK = "523b26"
PALE_WOOD = "b59c78"
PARCHMENT = "ded1ae"
BOOK_BLUE = "33547d"
BOOK_SILVER = "8e9aa6"
BOOK_RED = "8f302c"
BOOK_GREEN = "3e6946"
LORIEN_GREEN = "2e633a"
LORIEN_RED = "9c2628"
MALLORN_GOLD = "e0b84c"
BARK_SILVER = "a8a49c"
LEAF_LIGHT = "639148"
LEAF_DARK = "446b32"
WATER_BLUE = "5c9cb5"
PLUSH_BLUE = "3a5275"
GLASS_PALE = "c6dce6"
VELVET_NAVY = "26334d"
GEM_RUBY = "c72e3a"
GEM_EMERALD = "2fa366"
GEM_SAPPHIRE = "3266c4"
IRON_DARK = "3a4046"
EMBER = "e05b24"
LINEN = "ddd5c5"
STONE_GREY = "8f8c86"
STONE_GREY_DARK = "6e6b65"
STONE_GREY_LIGHT = "a6a39c"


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
    u = u / np.linalg.norm(u)
    v = np.cross(axis, u)
    ring0 = [pa + r0 * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * v) for i in range(sides)]
    ring1 = [pb + r1 * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * v) for i in range(sides)]
    paint = srgb_hex(colour)
    for (p0, p1), (q0, q1) in zip(pairwise(ring0 + [ring0[0]]), pairwise(ring1 + [ring1[0]])):
        mesh.add_fan([p0, p1, q1, q0], paint)
    mesh.add_fan(list(reversed(ring0)), paint)
    mesh.add_fan(ring1, paint)


def lore_bookcase() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.60, 0.0, -0.31, 1.60, 0.14, 0.31, PALE_WOOD)
    _box(mesh, -1.60, 2.94, -0.31, 1.60, 3.10, 0.31, PALE_WOOD)
    for sx in (-1.52, 1.52):
        _box(mesh, sx - 0.06, 0.12, -0.28, sx + 0.06, 2.96, 0.28, OAK)
    _box(mesh, -1.48, 0.13, -0.29, 1.48, 2.95, -0.21, OAK_DARK)
    cols = (BOOK_BLUE, BOOK_SILVER, BOOK_GREEN, BOOK_RED, PARCHMENT)
    for s_idx, sy in enumerate((0.64, 1.18, 1.72, 2.26)):
        _box(mesh, -1.47, sy - 0.035, -0.22, 1.47, sy + 0.035, 0.25, PALE_WOOD)
        by0 = sy + 0.03
        for b in range(11):
            bx = -1.32 + b * 0.264
            bh = 0.32 + 0.025 * ((b + s_idx) % 4)
            bd = 0.19 + 0.012 * (b % 3)
            _box(mesh, bx - 0.095, by0, -0.17, bx + 0.095, by0 + bh, -0.17 + bd, cols[(b + s_idx) % len(cols)])
    for b in range(11):
        bx = -1.32 + b * 0.264
        bh = 0.33 + 0.022 * (b % 4)
        bd = 0.19 + 0.012 * ((b + 1) % 3)
        _box(mesh, bx - 0.095, 0.135, -0.17, bx + 0.095, 0.135 + bh, -0.17 + bd, cols[(b + 2) % len(cols)])
    return mesh


def reading_desk() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.94, 0.94):
        _box(mesh, sx - 0.06, 0.0, -0.34, sx + 0.06, 0.78, 0.34, OAK_DARK)
    _box(mesh, -0.96, 0.20, -0.05, 0.96, 0.28, 0.05, OAK_DARK)
    _box(mesh, -1.05, 0.76, -0.44, 1.05, 0.85, 0.44, PALE_WOOD)
    _box(mesh, -0.78, 0.84, -0.24, -0.14, 0.90, 0.24, BOOK_BLUE)
    _box(mesh, -0.74, 0.89, -0.20, -0.18, 0.93, 0.20, PARCHMENT)
    for k, rx in enumerate((0.26, 0.44, 0.62)):
        _cylinder(mesh, (rx, 0.88 + 0.004 * k, -0.26), (rx, 0.88 + 0.004 * k, 0.22), 0.042, 0.042, PARCHMENT, 8)
    for sz in (-0.48, 0.48):
        for bx in (-0.72, 0.72):
            _box(mesh, bx - 0.05, 0.0, sz - 0.08, bx + 0.05, 0.46, sz + 0.08, OAK_DARK)
        _box(mesh, -0.84, 0.44, sz - 0.12, 0.84, 0.51, sz + 0.12, PALE_WOOD)
    return mesh


def lorien_standard() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.04, 1.04):
        _box(mesh, sx - 0.14, 0.0, -0.16, sx + 0.14, 0.24, 0.16, MARBLE_SHADE)
        _cylinder(mesh, (sx, 0.20, 0.0), (sx, 3.58, 0.0), 0.055, 0.045, SILVER, 8)
    _cylinder(mesh, (-1.18, 3.44, 0.0), (1.18, 3.44, 0.0), 0.048, 0.048, GOLD, 8)
    _box(mesh, -0.96, 0.48, -0.032, 0.96, 3.42, 0.032, LORIEN_GREEN)
    for sx in (-0.91, 0.91):
        _box(mesh, sx - 0.11, 0.54, -0.039, sx + 0.11, 3.36, 0.039, LORIEN_RED)
    _box(mesh, -0.94, 0.50, -0.048, 0.94, 0.74, 0.048, LORIEN_RED)
    _box(mesh, -0.94, 3.16, -0.048, 0.94, 3.40, 0.048, LORIEN_RED)
    _box(mesh, -0.09, 1.06, -0.056, 0.09, 2.26, 0.056, SILVER)
    _box(mesh, -0.52, 2.08, -0.066, 0.52, 2.86, 0.066, MALLORN_GOLD)
    _box(mesh, -0.34, 2.82, -0.074, 0.34, 3.04, 0.074, MALLORN_GOLD)
    return mesh


def foyer_tree() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.44, 0.0), 0.72, 0.68, MARBLE, 8)
    _cylinder(mesh, (0.0, 0.40, 0.0), (0.0, 0.50, 0.0), 0.74, 0.74, MARBLE_SHADE, 8)
    _cylinder(mesh, (0.0, 0.42, 0.0), (0.0, 0.48, 0.0), 0.62, 0.60, OAK_DARK, 8)
    _cylinder(mesh, (0.0, 0.44, 0.0), (0.0, 1.72, 0.0), 0.13, 0.08, BARK_SILVER, 8)
    _cylinder(mesh, (0.0, 1.62, 0.0), (0.0, 2.94, 0.0), 0.56, 0.12, LEAF_LIGHT, 8)
    for k in range(5):
        ang = k * (2.0 * pi / 5.0) + 0.2
        cx, cz = 0.26 * cos(ang), 0.26 * sin(ang)
        _cylinder(mesh, (cx * 0.4, 1.56 + 0.03 * k, cz * 0.4), (cx * 1.6, 2.22 + 0.08 * (k % 3), cz * 1.6), 0.34, 0.14, LEAF_DARK if k % 2 else LEAF_LIGHT, 7)
    return mesh


def study_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.38, 1.38):
        for sz in (-0.52, 0.52):
            _box(mesh, sx - 0.07, 0.0, sz - 0.07, sx + 0.07, 0.80, sz + 0.07, OAK_DARK)
    _box(mesh, -1.42, 0.20, -0.54, 1.42, 0.27, 0.54, OAK_DARK)
    _box(mesh, -1.60, 0.78, -0.66, 1.60, 0.88, 0.66, OAK)
    for k, (sx, sz) in enumerate(((-1.34, -0.26), (-1.34, 0.24), (-0.36, -0.22), (-0.36, 0.22))):
        _cylinder(mesh, (sx, 0.905 + 0.003 * k, sz - 0.18), (sx, 0.905 + 0.003 * k, sz + 0.18), 0.042, 0.042, PARCHMENT, 8)
    _box(mesh, -1.12, 0.87, -0.14, -0.56, 0.95, 0.26, BOOK_RED)
    _box(mesh, -1.04, 0.94, -0.08, -0.62, 1.00, 0.22, BOOK_BLUE)
    _box(mesh, 0.78, 0.87, -0.18, 1.24, 0.93, 0.16, BOOK_GREEN)
    _box(mesh, 0.86, 0.92, -0.12, 1.20, 0.97, 0.12, BOOK_RED)
    for sz, back_z in ((-0.78, -0.94), (0.78, 0.94)):
        for cx in (-0.28, 0.28):
            _box(mesh, cx - 0.05, 0.0, sz - 0.20, cx + 0.05, 0.48, sz + 0.20, OAK_DARK)
        _box(mesh, -0.36, 0.46, sz - 0.24, 0.36, 0.56, sz + 0.24, PLUSH_BLUE)
        z0, z1 = (back_z - 0.05, back_z + 0.05)
        _box(mesh, -0.34, 0.52, z0, 0.34, 1.18, z1, PLUSH_BLUE)
    return mesh


def court_fountain() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.20, 0.0), 2.20, 2.16, STONE_GREY_DARK, 8)
    for k in range(8):
        a0 = k * (2.0 * pi / 8.0)
        a1 = (k + 1) * (2.0 * pi / 8.0)
        mx, mz = 1.94 * cos((a0 + a1) * 0.5), 1.94 * sin((a0 + a1) * 0.5)
        tx, tz = cos(a1) - cos(a0), sin(a1) - sin(a0)
        ln = (tx * tx + tz * tz) ** 0.5
        tx, tz = tx / ln, tz / ln
        nx, nz = -tz, tx
        y0_k = 0.155 + 0.005 * k
        p0 = np.array([mx - tx * 0.84 - nx * 0.18, y0_k, mz - tz * 0.84 - nz * 0.18])
        p1 = np.array([mx + tx * 0.84 - nx * 0.18, y0_k, mz + tz * 0.84 - nz * 0.18])
        p2 = np.array([mx + tx * 0.84 + nx * 0.18, y0_k, mz + tz * 0.84 + nz * 0.18])
        p3 = np.array([mx - tx * 0.84 + nx * 0.18, y0_k, mz - tz * 0.84 + nz * 0.18])
        q0, q1, q2, q3 = [pt + np.array([0.0, 0.56 + 0.006 * k, 0.0]) for pt in (p0, p1, p2, p3)]
        paint = srgb_hex(STONE_GREY)
        for face in ((p0, p1, p2, p3), (q0, q3, q2, q1), (p0, q0, q1, p1), (p2, q2, q3, p3), (p0, p3, q3, q0), (p1, q1, q2, p2)):
            mesh.add_fan(list(face), paint)
    _cylinder(mesh, (0.0, 0.145, 0.0), (0.0, 0.64, 0.0), 1.78, 1.78, WATER_BLUE, 8)
    _cylinder(mesh, (0.0, 0.135, 0.0), (0.0, 1.56, 0.0), 0.42, 0.28, STONE_GREY, 8)
    _cylinder(mesh, (0.0, 1.48, 0.0), (0.0, 1.76, 0.0), 0.52, 0.96, STONE_GREY_DARK, 8)
    _cylinder(mesh, (0.0, 1.66, 0.0), (0.0, 1.73, 0.0), 0.84, 0.84, WATER_BLUE, 8)
    _cylinder(mesh, (0.0, 1.69, 0.0), (0.0, 2.22, 0.0), 0.18, 0.10, STONE_GREY, 8)
    _cylinder(mesh, (0.0, 2.18, 0.0), (0.0, 2.36, 0.0), 0.12, 0.03, STONE_GREY_LIGHT, 8)
    return mesh


def gem_case() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.30, 0.0, -0.46, 1.30, 0.86, 0.46, PALE_WOOD)
    _box(mesh, -1.24, 0.84, -0.40, 1.24, 0.90, 0.40, VELVET_NAVY)
    for k, (gx, col) in enumerate(((-0.90, GEM_RUBY), (-0.45, GEM_SAPPHIRE), (0.0, GOLD), (0.45, GEM_EMERALD), (0.90, GEM_RUBY))):
        _box(mesh, gx - 0.14, 0.89, -0.18, gx + 0.14, 0.96, 0.18, MARBLE)
        _cylinder(mesh, (gx, 0.95, 0.0), (gx, 1.04 + 0.008 * (k % 3), 0.0), 0.08, 0.03, col, 6)
    for sx in (-1.26, 1.26):
        for sz in (-0.42, 0.42):
            _box(mesh, sx - 0.03, 0.83, sz - 0.03, sx + 0.03, 1.19, sz + 0.03, SILVER)
    _box(mesh, -1.25, 1.14, -0.44, 1.25, 1.175, -0.40, SILVER)
    _box(mesh, -1.25, 1.14, 0.40, 1.25, 1.175, 0.44, SILVER)
    for sx in (-1.28, 1.28):
        _box(mesh, sx - 0.02, 1.14, -0.41, sx + 0.02, 1.175, 0.41, SILVER)
    return mesh


def potion_shelf() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.30, 0.0, -0.28, 1.30, 0.12, 0.28, OAK_DARK)
    _box(mesh, -1.30, 2.34, -0.28, 1.30, 2.45, 0.28, OAK_DARK)
    for sx in (-1.24, 1.24):
        _box(mesh, sx - 0.055, 0.10, -0.26, sx + 0.055, 2.36, 0.26, OAK)
    _box(mesh, -1.22, 0.11, -0.27, 1.22, 2.35, -0.19, OAK_DARK)
    cols = (GEM_EMERALD, GEM_SAPPHIRE, GEM_RUBY, MALLORN_GOLD, LEAF_DARK)
    for s_idx, sy in enumerate((0.64, 1.22, 1.80)):
        _box(mesh, -1.20, sy - 0.03, -0.21, 1.20, sy + 0.03, 0.24, PALE_WOOD)
        for b in range(7):
            bx = -0.96 + b * 0.32
            h = 0.24 + 0.025 * ((b + s_idx) % 4)
            _cylinder(mesh, (bx, sy + 0.02, 0.02), (bx, sy + 0.02 + h, 0.02), 0.065, 0.028, cols[(b + s_idx) % len(cols)], 7)
    for b in range(6):
        bx = -0.88 + b * 0.35
        _box(mesh, bx - 0.11, 0.11, -0.12, bx + 0.11, 0.34 + 0.02 * (b % 3), 0.14, LEAF_DARK if b % 2 else PALE_WOOD)
    return mesh


def arcane_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.08, 1.08):
        for sz in (-0.44, 0.44):
            _box(mesh, sx - 0.06, 0.0, sz - 0.06, sx + 0.06, 0.80, sz + 0.06, OAK_DARK)
    _box(mesh, -1.12, 0.20, -0.46, 1.12, 0.26, 0.46, OAK_DARK)
    _box(mesh, -1.20, 0.78, -0.55, 1.20, 0.88, 0.55, OAK)
    for k, (fx, fz, h, col) in enumerate((
        (-0.82, -0.16, 0.34, GEM_SAPPHIRE),
        (-0.46, 0.14, 0.28, GEM_EMERALD),
        (-0.12, -0.18, 0.38, GEM_RUBY),
        (0.24, 0.16, 0.30, MALLORN_GOLD),
    )):
        _cylinder(mesh, (fx, 0.87, fz), (fx, 0.87 + h, fz), 0.095, 0.034, col, 8)
    _box(mesh, -0.92, 0.875, 0.06, -0.56, 0.905, 0.40, PARCHMENT)
    _box(mesh, -0.22, 0.875, 0.04, 0.12, 0.905, 0.38, PARCHMENT)
    _cylinder(mesh, (0.76, 0.87, 0.0), (0.76, 1.12, 0.0), 0.18, 0.24, IRON_DARK, 8)
    _cylinder(mesh, (0.76, 1.06, 0.0), (0.76, 1.18, 0.0), 0.18, 0.12, EMBER, 8)
    return mesh


def mail_sorting_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.26, 1.26):
        for sz in (-0.44, 0.44):
            _box(mesh, sx - 0.06, 0.0, sz - 0.06, sx + 0.06, 0.80, sz + 0.06, OAK_DARK)
    _box(mesh, -1.40, 0.78, -0.55, 1.40, 0.88, 0.55, PALE_WOOD)
    _box(mesh, -1.32, 0.86, -0.52, 1.32, 1.48, -0.24, OAK)
    for px in (-0.88, -0.44, 0.0, 0.44, 0.88):
        _box(mesh, px - 0.03, 0.87, -0.26, px + 0.03, 1.47, -0.18, OAK_DARK)
    for k, (mx, mz, mh) in enumerate(((-1.02, 0.16, 0.22), (-0.54, 0.22, 0.30), (-0.08, 0.14, 0.18), (0.42, 0.20, 0.26))):
        _box(mesh, mx - 0.16, 0.87, mz - 0.14, mx + 0.16, 0.87 + mh, mz + 0.14, PARCHMENT)
    _box(mesh, 0.86, 0.87, 0.04, 1.26, 0.94, 0.26, OAK_DARK)
    _box(mesh, 0.90, 0.92, 0.12, 1.22, 1.32, 0.18, PARCHMENT)
    return mesh


def garrison_bunk_partition() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.40, 0.0, -0.68, 1.40, 1.94, -0.56, OAK_DARK)
    _box(mesh, -1.38, 0.0, -0.54, -1.26, 1.92, 0.68, OAK)
    _box(mesh, 1.26, 0.0, -0.54, 1.38, 1.92, 0.68, OAK)
    _box(mesh, -1.34, 1.72, -0.60, 1.34, 1.82, -0.48, OAK_DARK)
    for sx in (-1.06, 0.40):
        for sz in (-0.40, 0.40):
            _box(mesh, sx - 0.06, 0.0, sz - 0.06, sx + 0.06, 0.56, sz + 0.06, OAK_DARK)
    _box(mesh, -1.16, 0.36, -0.50, 0.50, 0.48, 0.50, OAK)
    _box(mesh, -1.08, 0.46, -0.44, 0.42, 0.64, 0.44, PLUSH_BLUE)
    _box(mesh, -1.04, 0.62, -0.36, -0.68, 0.74, 0.36, LINEN)
    _box(mesh, 0.62, 0.0, -0.36, 1.18, 0.46, 0.36, OAK_DARK)
    _box(mesh, 0.60, 0.44, -0.38, 1.20, 0.52, 0.38, IRON_DARK)
    return mesh


def garrison_dining_table() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-1.92, 0.0, 1.92):
        _box(mesh, sx - 0.08, 0.0, -0.44, sx + 0.08, 0.80, 0.44, OAK_DARK)
    _box(mesh, -1.96, 0.22, -0.06, 1.96, 0.30, 0.06, OAK_DARK)
    _box(mesh, -2.30, 0.78, -0.56, 2.30, 0.90, 0.56, OAK)
    for sz in (-0.82, 0.82):
        for bx in (-1.75, 0.0, 1.75):
            _box(mesh, bx - 0.06, 0.0, sz - 0.12, bx + 0.06, 0.46, sz + 0.12, OAK_DARK)
        _box(mesh, -2.10, 0.44, sz - 0.15, 2.10, 0.52, sz + 0.15, OAK)
    for k, mx in enumerate((-1.55, -0.80, 0.10, 0.95, 1.65)):
        _cylinder(mesh, (mx, 0.89, -0.18 if k % 2 else 0.18), (mx, 1.05 + 0.008 * (k % 3), -0.18 if k % 2 else 0.18), 0.065, 0.058, SILVER, 8)
    return mesh


def commander_bed() -> MeshBuilder:
    mesh = MeshBuilder()
    for sx in (-0.98, 0.98):
        _box(mesh, sx - 0.07, 0.0, -1.36, sx + 0.07, 1.42, -1.22, PALE_WOOD)
        _box(mesh, sx - 0.07, 0.0, 1.22, sx + 0.07, 0.96, 1.36, PALE_WOOD)
    _box(mesh, -0.94, 0.42, -1.34, 0.94, 1.34, -1.24, OAK)
    _box(mesh, -0.94, 0.34, 1.24, 0.94, 0.86, 1.34, OAK)
    _box(mesh, -1.02, 0.32, -1.26, 1.02, 0.52, 1.26, OAK_DARK)
    _box(mesh, -0.94, 0.50, -1.20, 0.94, 0.76, 1.20, PLUSH_BLUE)
    _box(mesh, -0.82, 0.74, -1.16, 0.82, 0.92, -0.68, LINEN)
    return mesh


def commander_armory_rack() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.40, 0.0, -0.23, 1.40, 0.14, 0.23, OAK_DARK)
    for sx in (-1.28, 1.28):
        _box(mesh, sx - 0.06, 0.12, -0.18, sx + 0.06, 2.24, 0.18, OAK)
    _box(mesh, -1.32, 0.96, -0.14, 1.32, 1.08, 0.14, OAK_DARK)
    _box(mesh, -1.32, 1.88, -0.14, 1.32, 2.00, 0.14, OAK_DARK)
    for sx in (-0.96, -0.58, 0.58, 0.96):
        _box(mesh, sx - 0.025, 0.12, 0.04, sx + 0.025, 1.72, 0.10, SILVER)
        _box(mesh, sx - 0.11, 1.48, 0.03, sx + 0.11, 1.54, 0.11, GOLD)
    for sx in (-0.22, 0.22):
        _box(mesh, sx - 0.18, 1.02, 0.06, sx + 0.18, 1.92, 0.15, PLUSH_BLUE)
        _box(mesh, sx - 0.12, 1.14, 0.13, sx + 0.12, 1.80, 0.18, GOLD)
    return mesh


PARTS = {
    "lore-bookcase": lore_bookcase,
    "reading-desk": reading_desk,
    "lorien-standard": lorien_standard,
    "foyer-tree": foyer_tree,
    "study-table": study_table,
    "court-fountain": court_fountain,
    "gem-case": gem_case,
    "potion-shelf": potion_shelf,
    "arcane-table": arcane_table,
    "mail-sorting-table": mail_sorting_table,
    "garrison-bunk-partition": garrison_bunk_partition,
    "garrison-dining-table": garrison_dining_table,
    "commander-bed": commander_bed,
    "commander-armory-rack": commander_armory_rack,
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
        "asset": {"version": "2.0", "generator": "indemma-forlond-civic", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Forlond civic landmarks",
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
