from __future__ import annotations

import json
import struct
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/havens_landmarks"

MARBLE = "e8e6e0"
MARBLE_TRIM = "d5d2c8"
EARTH = "5e4a38"
BARK = "7a5e44"
LEAF = "4d7c4a"
LEAF_HI = "68985f"
BRASS = "c6a14a"
BRASS_DARK = "8f7032"
WOOD = "6b4d34"
WOOD_DARK = "4a3423"
DRAPE = "5a7288"
GLASS_BLUE = "6ca6c1"
GLASS_GREEN = "68a378"
GLASS_AMBER = "c88a42"
WINE = "6a2832"
WATER_CLEAR = "4d9fb5"
SLATE = "4c5c6a"
SLATE_DARK = "2b3842"
GOLD = "e0b84c"
GOLD_DARK = "a88228"
IRON = "3a4046"
SILVER = "dce4ea"
SEAWEED = "2f664b"
NET_CORD = "b9ad94"
CORK = "9c7248"
ELVEN_OAK = "b89e78"
ELVEN_OAK_DARK = "856d4d"
SAIL_CREAM = "ebe8df"
SNOW_WHITE = "f5f6f8"
FISH_BLUE = "5c8299"
SKYLIGHT = "c8e6f5"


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


def observatory_planter_tree() -> MeshBuilder:
    mesh = MeshBuilder()
    _ring_wall(mesh, 0.0, 0.44, 0.90, 1.08, 8, MARBLE)
    _ring_wall(mesh, 0.44, 0.50, 0.88, 1.10, 8, MARBLE_TRIM)
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.34, 0.0), 0.90, 0.90, EARTH, 8)
    _cylinder(mesh, (0.0, 0.32, 0.0), (0.0, 2.15, 0.0), 0.16, 0.08, BARK, 10)
    branches = (
        ((0.0, 1.65, 0.0), (0.62, 2.35, 0.25)),
        ((0.0, 1.75, 0.0), (-0.58, 2.40, 0.32)),
        ((0.0, 1.70, 0.0), (0.22, 2.38, -0.60)),
        ((0.0, 1.80, 0.0), (-0.45, 2.45, -0.45)),
        ((0.0, 2.00, 0.0), (0.0, 2.82, 0.0)),
    )
    for a, b in branches:
        _cylinder(mesh, a, b, 0.06, 0.03, BARK, 6)
        _octa_cluster(mesh, b, 0.48, 0.34, 0.48, LEAF)
        _octa_cluster(mesh, (b[0], b[1] + 0.16, b[2]), 0.36, 0.24, 0.36, LEAF_HI)
    _octa_cluster(mesh, (0.0, 2.96, 0.0), 0.42, 0.24, 0.42, LEAF_HI)
    return mesh


def observatory_telescope() -> MeshBuilder:
    mesh = MeshBuilder()
    hub = (0.0, 1.38, 0.0)
    for i in range(3):
        a = 2.0 * pi * i / 3.0 + pi / 6.0
        fx, fz = 0.58 * cos(a), 0.58 * sin(a)
        _box(mesh, fx - 0.06, 0.0, fz - 0.06, fx + 0.06, 0.06, fz + 0.06, BRASS_DARK)
        _cylinder(mesh, (fx, 0.05, fz), hub, 0.05, 0.04, WOOD, 8)
    _cylinder(mesh, (0.0, 1.32, 0.0), (0.0, 1.56, 0.0), 0.10, 0.08, BRASS_DARK, 10)
    _box(mesh, -0.14, 1.52, -0.06, 0.14, 1.66, 0.06, BRASS_DARK)
    _cylinder(mesh, (0.0, 1.24, -0.58), (0.0, 2.38, 0.92), 0.12, 0.18, BRASS, 12)
    _cylinder(mesh, (0.0, 1.06, -0.82), (0.0, 1.26, -0.56), 0.065, 0.085, BRASS_DARK, 10)
    _cylinder(mesh, (0.0, 2.34, 0.87), (0.0, 2.48, 1.05), 0.20, 0.20, BRASS_DARK, 12)
    return mesh


def observatory_lab_drape() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.55, 0.0, -0.36, 0.15, 0.88, 0.36, WOOD)
    _box(mesh, -1.60, 0.88, -0.40, 0.20, 0.94, 0.40, WOOD_DARK)
    for fx, fcol in ((-1.25, GLASS_BLUE), (-0.85, GLASS_GREEN), (-0.45, GLASS_AMBER), (-0.08, GLASS_BLUE)):
        _cylinder(mesh, (fx, 0.94, 0.0), (fx, 1.18, 0.0), 0.09, 0.04, fcol, 8)
        _cylinder(mesh, (fx, 1.18, 0.0), (fx, 1.30, 0.0), 0.035, 0.035, MARBLE, 8)
    _box(mesh, 0.30, 0.0, -0.36, 1.55, 0.10, 0.36, WOOD_DARK)
    _box(mesh, 0.30, 1.95, -0.36, 1.55, 2.05, 0.36, WOOD_DARK)
    _box(mesh, 0.30, 0.10, -0.36, 0.40, 1.95, 0.36, WOOD)
    _box(mesh, 1.45, 0.10, -0.36, 1.55, 1.95, 0.36, WOOD)
    for sy in (0.50, 0.95, 1.40):
        _box(mesh, 0.40, sy, -0.34, 1.45, sy + 0.05, 0.34, WOOD)
        for bx in (0.56, 0.80, 1.04, 1.28):
            _cylinder(mesh, (bx, sy + 0.05, 0.0), (bx, sy + 0.36, 0.0), 0.06, 0.04, WINE, 8)
    for px in (-1.64, 1.56):
        _box(mesh, px, 0.0, -0.42, px + 0.08, 2.30, -0.34, WOOD_DARK)
    _box(mesh, -1.66, 2.28, -0.43, 1.66, 2.36, -0.33, WOOD_DARK)
    for dx in (-1.50, -1.16, 1.16):
        _box(mesh, dx, 0.04, -0.415, dx + 0.32, 2.28, -0.35, DRAPE)
    return mesh


def osse_well() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.16, 0.0), 1.48, 1.48, MARBLE_TRIM, 8)
    _ring_wall(mesh, 0.16, 0.96, 0.98, 1.24, 8, MARBLE)
    _ring_wall(mesh, 0.96, 1.06, 0.94, 1.30, 8, MARBLE_TRIM)
    _cylinder(mesh, (0.0, 0.14, 0.0), (0.0, 0.88, 0.0), 0.98, 0.98, WATER_CLEAR, 8)
    for sx in (-1.12, 1.12):
        _cylinder(mesh, (sx, 1.04, 0.0), (sx, 2.74, 0.0), 0.11, 0.095, MARBLE, 10)
        _box(mesh, sx - 0.15, 2.72, -0.15, sx + 0.15, 2.84, 0.15, MARBLE_TRIM)
    _box(mesh, -1.36, 2.82, -0.78, 1.36, 2.94, 0.78, MARBLE_TRIM)
    _box(mesh, -1.42, 2.94, -0.72, 1.42, 3.12, 0.72, SLATE)
    _box(mesh, -1.24, 3.12, -0.44, 1.24, 3.28, 0.44, SLATE)
    _box(mesh, -1.06, 3.28, -0.14, 1.06, 3.38, 0.14, BRASS)
    _cylinder(mesh, (-1.12, 2.24, 0.0), (1.12, 2.24, 0.0), 0.036, 0.036, BRASS_DARK, 8)
    _cylinder(mesh, (1.12, 2.24, 0.0), (1.36, 2.24, 0.0), 0.028, 0.028, BRASS, 8)
    _cylinder(mesh, (1.36, 2.24, 0.0), (1.36, 1.98, 0.0), 0.025, 0.025, BRASS, 8)
    _cylinder(mesh, (0.0, 2.24, 0.0), (0.0, 1.40, 0.0), 0.018, 0.018, BRASS_DARK, 6)
    _cylinder(mesh, (0.0, 1.14, 0.0), (0.0, 1.44, 0.0), 0.14, 0.17, WOOD, 10)
    _ring_wall(mesh, 1.36, 1.42, 0.155, 0.18, 10, BRASS)
    return mesh


def old_statue_plaque() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0.0, 0.0, 0.0), (0.0, 0.22, 0.0), 1.38, 1.38, MARBLE_TRIM, 8)
    _cylinder(mesh, (0.0, 0.22, 0.0), (0.0, 0.44, 0.0), 1.14, 1.14, MARBLE, 8)
    _box(mesh, -0.62, 0.44, -0.62, 0.62, 1.86, 0.62, MARBLE)
    _box(mesh, -0.72, 1.86, -0.72, 0.72, 2.02, 0.72, MARBLE_TRIM)
    _box(mesh, -0.38, 0.88, 0.60, 0.38, 1.46, 0.65, GOLD_DARK)
    _box(mesh, -0.33, 0.93, 0.62, 0.33, 1.41, 0.68, GOLD)
    _cylinder(mesh, (0.0, 2.00, 0.0), (0.0, 3.18, 0.0), 0.44, 0.28, MARBLE, 10)
    _cylinder(mesh, (0.0, 3.14, 0.0), (0.0, 3.84, 0.0), 0.28, 0.34, MARBLE, 10)
    _box(mesh, -0.42, 3.56, -0.22, 0.42, 3.86, 0.20, MARBLE_TRIM)
    _cylinder(mesh, (0.0, 3.84, 0.0), (0.0, 3.98, 0.0), 0.11, 0.10, MARBLE, 8)
    _octa_cluster(mesh, (0.0, 4.16, 0.0), 0.17, 0.21, 0.18, MARBLE)
    _ring_wall(mesh, 4.24, 4.30, 0.13, 0.175, 10, GOLD)
    _cylinder(mesh, (-0.36, 3.66, 0.02), (-0.22, 3.24, 0.22), 0.085, 0.07, MARBLE, 8)
    _cylinder(mesh, (0.36, 3.66, 0.04), (0.40, 3.36, 0.18), 0.085, 0.07, MARBLE, 8)
    _cylinder(mesh, (0.40, 1.98, 0.18), (0.40, 4.46, 0.18), 0.032, 0.032, GOLD_DARK, 8)
    _octa_cluster(mesh, (0.40, 4.54, 0.18), 0.12, 0.14, 0.12, GOLD)
    return mesh


def swordfish_sign() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.22, 0.0, -0.22, 0.22, 0.22, 0.22, MARBLE_TRIM)
    _cylinder(mesh, (0.0, 0.20, 0.0), (0.0, 3.36, 0.0), 0.055, 0.048, IRON, 8)
    _octa_cluster(mesh, (0.0, 3.44, 0.0), 0.08, 0.10, 0.08, BRASS)
    _cylinder(mesh, (0.0, 3.12, 0.0), (1.24, 3.12, 0.0), 0.035, 0.030, IRON, 8)
    _cylinder(mesh, (0.0, 2.52, 0.0), (0.60, 3.12, 0.0), 0.026, 0.026, IRON, 8)
    for hx in (0.42, 1.04):
        _cylinder(mesh, (hx, 2.74, 0.0), (hx, 3.12, 0.0), 0.018, 0.018, IRON, 6)
    _box(mesh, 0.28, 2.00, -0.045, 1.18, 2.76, 0.045, IRON)
    _box(mesh, 0.33, 2.05, -0.052, 1.13, 2.71, 0.052, SLATE_DARK)
    for sign in (-1.0, 1.0):
        sz = sign * 0.064
        wz = sign * 0.088
        _cylinder(mesh, (0.37, 2.14, sz), (0.50, 2.24, sz), 0.026, 0.024, BRASS_DARK, 8)
        _cylinder(mesh, (0.44, 2.34, sz), (0.60, 2.12, sz), 0.024, 0.024, BRASS, 8)
        _cylinder(mesh, (0.48, 2.22, sz), (1.06, 2.64, sz), 0.042, 0.018, SILVER, 8)
        _cylinder(mesh, (0.54, 2.16, wz), (0.72, 2.48, wz), 0.020, 0.017, SEAWEED, 6)
        _cylinder(mesh, (0.68, 2.52, wz), (0.86, 2.32, wz), 0.018, 0.015, SEAWEED, 6)
        _cylinder(mesh, (0.84, 2.34, wz), (1.00, 2.62, wz), 0.018, 0.014, SEAWEED, 6)
    return mesh


def drying_nets() -> MeshBuilder:
    mesh = MeshBuilder()
    for px in (-2.15, 0.0, 2.15):
        _box(mesh, px - 0.12, 0.0, -0.52, px + 0.12, 0.10, 0.52, WOOD_DARK)
        _cylinder(mesh, (px, 0.08, 0.0), (px, 2.44, 0.0), 0.072, 0.064, WOOD, 8)
        for sz in (-0.42, 0.42):
            _cylinder(mesh, (px, 0.08, sz), (px, 0.86, 0.04 if sz > 0 else -0.04), 0.042, 0.036, WOOD, 6)
    _cylinder(mesh, (-2.30, 2.36, 0.0), (2.30, 2.36, 0.0), 0.055, 0.055, WOOD_DARK, 8)
    _cylinder(mesh, (-2.15, 0.42, 0.0), (2.15, 0.42, 0.0), 0.038, 0.038, WOOD, 8)
    for bx0, bx1 in ((-2.15, 0.0), (0.0, 2.15)):
        xm = 0.5 * (bx0 + bx1)
        for row_y, sag, bow in ((2.02, 0.14, 0.12), (1.56, 0.18, 0.16), (1.10, 0.16, 0.12), (0.68, 0.12, 0.08)):
            _cylinder(mesh, (bx0, row_y, 0.03), (xm, row_y - sag, bow), 0.022, 0.022, NET_CORD, 6)
            _cylinder(mesh, (xm, row_y - sag, bow), (bx1, row_y, 0.03), 0.020, 0.020, NET_CORD, 6)
            _cylinder(mesh, (bx0, row_y, -0.03), (xm, row_y - sag, -bow), 0.021, 0.021, NET_CORD, 6)
            _cylinder(mesh, (xm, row_y - sag, -bow), (bx1, row_y, -0.03), 0.019, 0.019, NET_CORD, 6)
        for u in (0.25, 0.5, 0.75):
            ux = bx0 + u * (bx1 - bx0)
            uz = 0.14 * (1.0 - abs(2.0 * u - 1.0)) + 0.02
            _cylinder(mesh, (ux, 2.36, 0.03), (ux, 0.42, uz), 0.018, 0.018, NET_CORD, 6)
            _cylinder(mesh, (ux, 2.36, -0.03), (ux, 0.42, -uz), 0.017, 0.017, NET_CORD, 6)
            _cylinder(mesh, (ux, 0.44, uz), (ux, 0.54, uz), 0.038, 0.038, CORK, 6)
    return mesh


def ship_ribcage() -> MeshBuilder:
    mesh = MeshBuilder()
    for cx in (-3.2, -1.1, 1.1, 3.2):
        _box(mesh, cx - 0.16, 0.0, -1.05, cx + 0.16, 0.28, 1.05, ELVEN_OAK_DARK)
        for sz in (-0.82, 0.82):
            _box(mesh, cx - 0.13, 0.26, sz - 0.14, cx + 0.13, 0.54, sz + 0.14, WOOD)
    _box(mesh, -3.95, 0.24, -0.14, 3.95, 0.46, 0.14, ELVEN_OAK_DARK)
    _cylinder(mesh, (3.85, 0.35, 0.0), (4.45, 1.38, 0.0), 0.135, 0.105, ELVEN_OAK, 8)
    _cylinder(mesh, (4.45, 1.38, 0.0), (4.72, 2.58, 0.0), 0.10, 0.06, ELVEN_OAK, 8)
    _cylinder(mesh, (-3.85, 0.35, 0.0), (-4.38, 1.32, 0.0), 0.135, 0.10, ELVEN_OAK, 8)
    _cylinder(mesh, (-4.38, 1.32, 0.0), (-4.52, 2.30, 0.0), 0.095, 0.065, ELVEN_OAK, 8)
    rib_xs = (-3.4, -2.72, -2.04, -1.36, -0.68, 0.0, 0.68, 1.36, 2.04, 2.72, 3.4)
    for rx in rib_xs:
        t = abs(rx) / 3.8
        beam = 1.52 * (1.0 - 0.58 * t * t)
        top_y = 2.04 - 0.22 * t * t
        mid_z = beam * 0.72
        mid_y = 0.86
        for s in (-1.0, 1.0):
            _cylinder(mesh, (rx, 0.36, s * 0.06), (rx, mid_y, s * mid_z), 0.068, 0.062, ELVEN_OAK, 6)
            _cylinder(mesh, (rx, mid_y, s * mid_z), (rx, top_y, s * beam), 0.056, 0.048, ELVEN_OAK, 6)
    for idx in range(len(rib_xs) - 1):
        x0, x1 = rib_xs[idx], rib_xs[idx + 1]
        t0, t1 = abs(x0) / 3.8, abs(x1) / 3.8
        z0 = 1.52 * (1.0 - 0.58 * t0 * t0)
        z1 = 1.52 * (1.0 - 0.58 * t1 * t1)
        r_low = 0.056 if idx % 2 == 0 else 0.048
        r_hi = 0.051 if idx % 2 == 0 else 0.043
        for s in (-1.0, 1.0):
            _cylinder(mesh, (x0, 0.68, s * z0 * 0.55), (x1, 0.68, s * z1 * 0.55), r_low, r_low, WOOD, 6)
            _cylinder(mesh, (x0, 1.02, s * z0 * 0.80), (x1, 1.02, s * z1 * 0.80), r_hi, r_hi, ELVEN_OAK_DARK, 6)
    return mesh


def fishing_boat_masts() -> MeshBuilder:
    mesh = MeshBuilder()
    masts = ((-4.2, 6.1), (-1.4, 7.1), (1.4, 7.1), (4.2, 6.1))
    for mx, mh in masts:
        _cylinder(mesh, (mx, 0.0, 0.0), (mx, 0.28, 0.0), 0.24, 0.20, ELVEN_OAK_DARK, 8)
        _cylinder(mesh, (mx, 0.26, 0.0), (mx, mh, 0.0), 0.13, 0.075, ELVEN_OAK, 8)
        yard_y = mh - 1.15
        boom_y = 2.65
        _cylinder(mesh, (mx - 0.92, yard_y, 0.12), (mx + 0.92, yard_y, 0.12), 0.048, 0.048, WOOD, 8)
        _cylinder(mesh, (mx - 0.96, boom_y, 0.24), (mx + 0.96, boom_y, 0.24), 0.042, 0.042, WOOD, 8)
        _box(mesh, mx - 0.86, boom_y + 0.04, 0.10, mx + 0.86, yard_y - 0.04, 0.30, SAIL_CREAM)
        for sz in (-0.98, 0.98):
            _box(mesh, mx - 0.10, 0.0, sz - 0.10, mx + 0.10, 0.14, sz + 0.10, WOOD_DARK)
            _cylinder(mesh, (mx, 0.12, sz), (mx, mh - 0.85, 0.04 if sz > 0 else -0.04), 0.022, 0.018, NET_CORD, 6)
    for x0, x1 in ((-4.2, -1.4), (1.4, 4.2)):
        xm = 0.5 * (x0 + x1)
        _cylinder(mesh, (x0, 2.35, -0.35), (x1, 2.35, -0.35), 0.024, 0.024, NET_CORD, 6)
        for ry in (2.05, 1.60, 1.15):
            _cylinder(mesh, (x0, ry, -0.35), (xm, ry - 0.16, -0.46), 0.020, 0.020, NET_CORD, 6)
            _cylinder(mesh, (xm, ry - 0.16, -0.46), (x1, ry, -0.35), 0.018, 0.018, NET_CORD, 6)
        for u in (0.25, 0.5, 0.75):
            ux = x0 + u * (x1 - x0)
            _cylinder(mesh, (ux, 2.35, -0.35), (ux, 0.95, -0.42), 0.016, 0.016, NET_CORD, 6)
    return mesh


def sailmaker_bench() -> MeshBuilder:
    mesh = MeshBuilder()
    for lx in (-2.05, 0.0, 2.05):
        for lz in (-0.72, 0.72):
            _box(mesh, lx - 0.08, 0.0, lz - 0.08, lx + 0.08, 0.86, lz + 0.08, ELVEN_OAK_DARK)
    _box(mesh, -2.10, 0.22, -0.70, 2.10, 0.28, 0.70, ELVEN_OAK)
    _box(mesh, -2.20, 0.86, -0.84, 2.20, 0.94, 0.84, ELVEN_OAK)
    _box(mesh, -2.06, 0.94, -0.74, 1.25, 1.00, 0.74, SNOW_WHITE)
    for sx in (-1.40, -0.50, 0.40):
        _box(mesh, sx - 0.02, 1.00, -0.72, sx + 0.02, 1.025, 0.72, MARBLE_TRIM)
    for rz in (-0.42, 0.0, 0.42):
        _cylinder(mesh, (-1.85, 0.42, rz), (0.35, 0.42, rz), 0.15, 0.15, SNOW_WHITE, 10)
    _cylinder(mesh, (1.42, 1.10, -0.70), (1.42, 1.10, 0.70), 0.17, 0.17, SNOW_WHITE, 10)
    _cylinder(mesh, (1.82, 1.08, -0.70), (1.82, 1.08, 0.70), 0.15, 0.15, SNOW_WHITE, 10)
    _box(mesh, 2.30, 0.0, -0.68, 2.95, 0.12, 0.68, ELVEN_OAK_DARK)
    for rz in (-0.42, 0.0, 0.42):
        _cylinder(mesh, (2.62, 0.10, rz), (2.62, 2.12, rz), 0.16, 0.16, SNOW_WHITE, 10)
    return mesh


def swordfish_trophies() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.90, 0.0, -0.22, 1.90, 0.14, 0.24, WOOD_DARK)
    _box(mesh, -1.86, 0.14, -0.18, 1.86, 2.62, 0.04, WOOD)
    _box(mesh, -1.92, 0.94, -0.15, 1.92, 1.04, 0.24, WOOD_DARK)
    _box(mesh, -1.92, 2.58, -0.20, 1.92, 2.68, 0.12, WOOD_DARK)
    _cylinder(mesh, (-0.18, 2.04, 0.10), (0.88, 2.04, 0.10), 0.15, 0.05, FISH_BLUE, 10)
    _cylinder(mesh, (-0.18, 2.04, 0.10), (-0.78, 2.04, 0.10), 0.15, 0.03, FISH_BLUE, 10)
    _cylinder(mesh, (0.86, 2.04, 0.10), (1.56, 2.04, 0.10), 0.035, 0.012, SILVER, 8)
    _box(mesh, 0.04, 2.12, 0.07, 0.46, 2.40, 0.13, FISH_BLUE)
    _box(mesh, -0.94, 1.82, 0.07, -0.74, 2.26, 0.13, FISH_BLUE)
    _cylinder(mesh, (-1.22, 1.24, 0.11), (-1.22, 2.34, 0.11), 0.042, 0.042, IRON, 8)
    _cylinder(mesh, (-1.54, 2.14, 0.11), (-0.90, 2.14, 0.11), 0.034, 0.034, IRON, 8)
    _cylinder(mesh, (-1.22, 1.26, 0.11), (-1.56, 1.54, 0.11), 0.038, 0.022, IRON, 8)
    _cylinder(mesh, (-1.22, 1.26, 0.11), (-0.88, 1.54, 0.11), 0.038, 0.022, IRON, 8)
    for nx in (0.95, 1.28, 1.60):
        _cylinder(mesh, (nx, 2.54, 0.10), (nx - 0.12, 1.24, 0.12), 0.018, 0.018, NET_CORD, 6)
    for ny in (1.52, 1.86, 2.22):
        _cylinder(mesh, (0.82, ny, 0.10), (1.72, ny - 0.10, 0.12), 0.018, 0.018, NET_CORD, 6)
    for dx in (-0.55, 0.0, 0.55):
        _cylinder(mesh, (dx, 1.02, 0.12), (dx, 1.28, 0.12), 0.048, 0.028, WOOD, 8)
        _cylinder(mesh, (dx, 1.24, 0.12), (dx, 1.32, 0.12), 0.034, 0.034, BRASS, 8)
    return mesh


def hunters_guild_post() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.25, 0.0, -0.25, 0.25, 0.22, 0.25, WOOD_DARK)
    _cylinder(mesh, (0.0, 0.20, 0.0), (0.0, 3.96, 0.0), 0.18, 0.16, WOOD, 10)
    _box(mesh, -0.25, 3.94, -0.25, 0.25, 4.12, 0.25, WOOD_DARK)
    return mesh


def hunters_guild_ceiling() -> MeshBuilder:
    mesh = MeshBuilder()
    y0 = 3.98
    for cz in (-4.6, 4.6):
        _box(mesh, -4.80, 4.00 - y0, cz - 0.14, 4.80, 4.22 - y0, cz + 0.14, WOOD_DARK)
    for cx in (-4.6, 0.0, 4.6):
        _box(mesh, cx - 0.12, 3.98 - y0, -4.76, cx + 0.12, 4.20 - y0, 4.76, WOOD_DARK)
        _cylinder(mesh, (cx, 4.16 - y0, -4.6), (cx, 5.64 - y0, -0.06), 0.14, 0.13, WOOD, 8)
        _cylinder(mesh, (cx, 4.16 - y0, 4.6), (cx, 5.64 - y0, 0.06), 0.135, 0.125, WOOD, 8)
        _cylinder(mesh, (cx, 4.16 - y0, 0.0), (cx, 5.62 - y0, 0.0), 0.11, 0.11, WOOD_DARK, 8)
    _box(mesh, -4.76, 5.56 - y0, -0.12, 4.76, 5.78 - y0, 0.12, WOOD_DARK)
    for pz in (-2.3, 2.3):
        _box(mesh, -4.72, 4.78 - y0, pz - 0.09, 4.72, 4.96 - y0, pz + 0.09, WOOD)
    for sx in (-2.3, 2.3):
        for sz in (-2.3, 2.3):
            _cylinder(mesh, (sx, 4.86 - y0, sz), (sx, 5.04 - y0, sz), 0.72, 0.72, WOOD_DARK, 12)
            _cylinder(mesh, (sx, 4.84 - y0, sz), (sx, 5.06 - y0, sz), 0.60, 0.60, SKYLIGHT, 12)
    return mesh


def _table(mesh: MeshBuilder, half: float, depth: float, high: float, timber: str = ELVEN_OAK) -> None:
    _box(mesh, -half, high - 0.1, -depth, half, high, depth, timber)
    _box(mesh, -half + 0.08, high - 0.21, -depth + 0.1, half - 0.08, high - 0.1, depth - 0.1, WOOD_DARK)
    for x in (-half + 0.16, half - 0.16):
        for z in (-depth + 0.15, depth - 0.15):
            _cylinder(mesh, (x, 0, z), (x, high - 0.12, z), 0.044, 0.075, WOOD, 6)
            _cylinder(mesh, (x, 0.055, z), (x, 0.1, z), 0.053, 0.062, BRASS_DARK, 6)


def auction_balance() -> MeshBuilder:
    mesh = MeshBuilder()
    _table(mesh, 1.24, 0.53, 0.96)
    _box(mesh, -1.05, 0.96, -0.25, -0.42, 1.03, 0.28, WINE)
    for x in (-0.88, -0.59):
        _box(mesh, x - 0.135, 1.03, -0.23, x + 0.135, 1.06, 0.26, SAIL_CREAM)
        for z in (-0.1, 0, 0.1):
            _box(mesh, x - 0.082, 1.06, z, x + 0.082, 1.066, z + 0.015, SLATE_DARK)
    _cylinder(mesh, (0.36, 0.96, 0), (0.36, 1.06, 0), 0.2, 0.12, BRASS_DARK)
    _cylinder(mesh, (0.36, 1.04, 0), (0.36, 1.91, 0), 0.043, 0.022, GOLD)
    _octa_cluster(mesh, (0.36, 1.92, 0), 0.065, 0.12, 0.065, GLASS_GREEN)
    _cylinder(mesh, (-0.17, 1.79, 0), (0.89, 1.79, 0), 0.024, 0.024, BRASS)
    for x in (-0.15, 0.87):
        _cylinder(mesh, (x, 1.22, 0), (x, 1.29, 0), 0.09, 0.22, GOLD, 12)
        for dx, dz in ((0, -0.2), (-0.17, 0.1), (0.17, 0.1)):
            _cylinder(mesh, (x, 1.79, 0), (x + dx, 1.28, dz), 0.009, 0.009, BRASS_DARK, 5)
    for x in (-0.48, 0.12):
        _box(mesh, x - 0.27, 0, -0.24, x + 0.27, 0.52, 0.24, ELVEN_OAK_DARK)
        for dx in (-0.16, 0.16):
            _box(mesh, x + dx - 0.03, 0.01, -0.25, x + dx + 0.03, 0.53, 0.25, WOOD_DARK)
    return mesh


def fishmongers_catch() -> MeshBuilder:
    mesh = MeshBuilder()
    _table(mesh, 1.6, 0.64, 0.8, WOOD)
    _box(mesh, -1.55, 0.8, -0.59, 1.55, 0.87, 0.59, SEAWEED)
    for x in (-1.54, -0.28, 0.84, 1.54):
        _box(mesh, x - 0.03, 0.79, -0.61, x + 0.03, 0.99, 0.61, ELVEN_OAK)
    for z in (-0.615, 0.615):
        _box(mesh, -1.58, 0.8, z - 0.023, 1.58, 0.96, z + 0.023, ELVEN_OAK_DARK)
    for z, colour in zip((-0.37, 0, 0.37), (FISH_BLUE, SILVER, SKYLIGHT), strict=True):
        _cylinder(mesh, (-1.25, 1, z), (-0.79, 1, z), 0.063, 0.145, colour, 8)
        _cylinder(mesh, (-0.79, 1, z), (-0.45, 1, z), 0.145, 0.04, colour, 8)
        _cylinder(mesh, (-1.23, 1, z), (-1.42, 1, z), 0.045, 0.12, SLATE, 6)
        _octa_cluster(mesh, (-0.62, 1.09, z), 0.035, 0.028, 0.035, SLATE_DARK)
    for z in (-0.27, 0.27):
        _octa_cluster(mesh, (0.28, 0.97, z), 0.22, 0.12, 0.2, "c55938")
        for sign in (-1, 1):
            for dz in (-0.13, 0, 0.13):
                _cylinder(mesh, (0.28 + sign * 0.09, 0.98, z), (0.28 + sign * 0.36, 0.89, z + dz), 0.037, 0.02, "d68748", 6)
            _octa_cluster(mesh, (0.28 + sign * 0.23, 0.975, z + 0.13), 0.12, 0.068, 0.082, "cd603d")
        for x in (1.05, 1.32):
            _octa_cluster(mesh, (x, 0.94, z), 0.126, 0.08, 0.18, MARBLE_TRIM)
            _octa_cluster(mesh, (x, 1.013, z), 0.063, 0.04, 0.096, SAIL_CREAM)
    return mesh


def silks_and_pegs() -> MeshBuilder:
    mesh = MeshBuilder()
    _table(mesh, 1.56, 0.52, 0.88)
    for x in (-1.4, 1.4):
        _box(mesh, x - 0.046, 0.88, -0.49, x + 0.046, 2.46, -0.4, WOOD)
    _box(mesh, -1.53, 2.24, -0.465, 1.53, 2.42, -0.35, ELVEN_OAK)
    colours = (WINE, SEAWEED, GLASS_AMBER, FISH_BLUE)
    for i, x in enumerate((-1.02, -0.34, 0.34, 1.02)):
        _cylinder(mesh, (x, 2.33, -0.36), (x, 2.38, -0.12), 0.026, 0.045, GOLD, 6)
        _cylinder(mesh, (x, 1.38, -0.2), (x, 2.36, -0.2), 0.225, 0.08, colours[i], 8)
        _cylinder(mesh, (x, 1.43, -0.2), (x, 1.47, -0.2), 0.228, 0.223, GOLD, 8)
        for j in range(2 + i % 2):
            y = 0.88 + j * 0.111
            _box(mesh, x - 0.29, y, 0.02, x + 0.29, y + 0.111, 0.46, colours[(i + j + 1) % 4])
            _box(mesh, x + 0.13, y + 0.006, 0.45, x + 0.17, y + 0.105, 0.469, SAIL_CREAM)
    return mesh


def clothiers_rail() -> MeshBuilder:
    mesh = MeshBuilder()
    for x in (-1.45, 1.45):
        _box(mesh, x - 0.09, 0, -0.44, x + 0.09, 0.11, 0.44, WOOD_DARK)
        _cylinder(mesh, (x, 0.1, 0), (x, 2.15, 0), 0.06, 0.042, ELVEN_OAK)
        _octa_cluster(mesh, (x, 2.15, 0), 0.084, 0.14, 0.084, GOLD)
    _cylinder(mesh, (-1.5, 2.04, 0), (1.5, 2.04, 0), 0.037, 0.037, BRASS)
    for i, colour in enumerate((FISH_BLUE, SEAWEED, WINE, SLATE, DRAPE)):
        x = (i - 2) * 0.52
        hem = 0.28 + (i % 3) * 0.14
        _cylinder(mesh, (x, 1.81, 0), (x, 2.05, 0), 0.022, 0.013, GOLD, 6)
        _cylinder(mesh, (x, hem, 0), (x, 1.81, 0), 0.199, 0.106, colour, 8)
        for side in (-1, 1):
            _cylinder(mesh, (x, 1.78, 0), (x + side * 0.18, 1.68, 0), 0.088, 0.068, colour, 6)
            _cylinder(mesh, (x + side * 0.18, 1.68, 0), (x + side * 0.2, 1.17, 0), 0.068, 0.057, colour, 6)
        _cylinder(mesh, (x, 1.22, 0), (x, 1.28, 0), 0.158, 0.152, GOLD_DARK, 8)
    return mesh


def clothiers_counter() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.13, 0, -0.38, 1.13, 0.92, 0.38, WOOD)
    _box(mesh, -1.22, 0.92, -0.45, 1.22, 1.0, 0.45, ELVEN_OAK)
    for x in (-0.7, 0, 0.7):
        _box(mesh, x - 0.29, 0.12, 0.375, x + 0.29, 0.8, 0.41, ELVEN_OAK_DARK)
        _octa_cluster(mesh, (x, 0.48, 0.41), 0.09, 0.22, 0.035, MARBLE_TRIM)
    _box(mesh, 0.28, 1, 0.03, 0.94, 1.05, 0.29, WOOD_DARK)
    _box(mesh, 0.32, 1.05, 0.13, 0.9, 1.43, 0.19, ELVEN_OAK_DARK)
    for s in (-1, 1):
        _cylinder(mesh, (0.61 + s * 0.135, 1.14, 0.19), (0.61 - s * 0.14, 1.35, 0.19), 0.02, 0.009, SAIL_CREAM, 6)
        _cylinder(mesh, (0.61 + s * 0.135, 1.14, 0.18), (0.61 + s * 0.135, 1.14, 0.213), 0.046, 0.046, GOLD, 8)
    return mesh


def arcane_inlay() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.62, 0, -0.15, 1.62, 1.68, 0.06, MARBLE_TRIM)
    _box(mesh, -1.54, 0.08, 0.05, 1.54, 1.6, 0.12, SNOW_WHITE)
    for y in (0.18, 1.46):
        _box(mesh, -1.46, y, 0.12, 1.46, y + 0.038, 0.15, GOLD)
    for row in range(3):
        y = 0.46 + row * 0.38
        for index in range(-5, 6):
            if index in (-2, 2):
                continue
            x = index * 0.264
            height = 0.09 + 0.028 * ((index + row) % 3)
            _octa_cluster(mesh, (x, y, 0.12), 0.083, height, 0.067, FISH_BLUE)
            _octa_cluster(mesh, (x, y, 0.165), 0.052, height * 0.76, 0.071, SKYLIGHT)
            _cylinder(mesh, (x, y, 0.135), (x + 0.116, y + (-1) ** (row + index) * 0.13, 0.125), 0.016, 0.009, BRASS_DARK, 5)
    return mesh


def armazacs_sorter() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (0, 0, 0), (0, 0.18, 0), 0.85, 0.7, SLATE, 12)
    _cylinder(mesh, (0, 0.18, 0), (0, 0.38, 0), 0.69, 0.48, BRASS, 12)
    _cylinder(mesh, (0, 0.38, 0), (0, 1.12, 0), 0.45, 0.24, SILVER, 12)
    _cylinder(mesh, (0, 1.12, 0), (0, 1.25, 0), 0.52, 0.59, BRASS, 12)
    _octa_cluster(mesh, (0, 1.82, 0), 0.32, 0.62, 0.32, "52cec8")
    for i in range(6):
        x, z = cos(i * pi / 3), sin(i * pi / 3)
        _cylinder(mesh, (x * 0.39, 1.21, z * 0.39), (x * 0.75, 1.86, z * 0.75), 0.056, 0.036, SILVER, 6)
        _cylinder(mesh, (x * 0.75, 1.86, z * 0.75), (x * 0.12, 2.45, z * 0.12), 0.036, 0.025, SILVER, 6)
        _octa_cluster(mesh, (x * 0.75, 1.86, z * 0.75), 0.09, 0.12, 0.09, GOLD)
        _cylinder(mesh, (x * 0.43, 0.42, z * 0.43), (x * 0.31, 0.99, z * 0.31), 0.053, 0.065, GLASS_BLUE, 6)
    _cylinder(mesh, (0, 2.39, 0), (0, 2.5, 0), 0.18, 0.22, GOLD)
    _octa_cluster(mesh, (0, 2.6, 0), 0.105, 0.18, 0.105, SKYLIGHT)
    return mesh


def redwood_rest() -> MeshBuilder:
    mesh = MeshBuilder()
    redwood = "934536"
    _table(mesh, 0.64, 0.39, 0.72, redwood)
    for sign in (-1, 1):
        z = sign * 1.1
        for x in (-0.52, 0.52):
            _box(mesh, x - 0.065, 0, z - 0.15, x + 0.065, 0.4, z + 0.15, WOOD_DARK)
            _cylinder(mesh, (x, 0.36, sign * 1.24), (x, 0.91, sign * 1.31), 0.039, 0.033, BRASS_DARK, 6)
        _box(mesh, -0.69, 0.4, z - 0.21, 0.69, 0.48, z + 0.21, redwood)
        _box(mesh, -0.66, 0.68, sign * 1.29 - 0.043, 0.66, 0.88, sign * 1.29 + 0.043, redwood)
        _octa_cluster(mesh, (0, 0.78, sign * 1.29), 0.28, 0.082, 0.098, BRASS)
    return mesh


def pipe_gallery() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.92, 0, -0.36, 1.92, 0.63, 0.36, WOOD)
    _box(mesh, -1.95, 0.63, -0.365, 1.95, 0.72, 0.375, BRASS_DARK)
    _box(mesh, -1.8, 0.71, -0.32, 1.8, 2.224, -0.19, SEAWEED)
    for x in (-1.84, 0, 1.84):
        _box(mesh, x - 0.074, 0.72, -0.34, x + 0.074, 2.21, 0.33, WOOD_DARK)
    _box(mesh, -1.95, 2.21, -0.36, 1.95, 2.31, 0.36, SKYLIGHT)
    _box(mesh, -1.99, 2.31, -0.38, 1.99, 2.36, 0.38, GOLD_DARK)
    _box(mesh, -1.88, 1.36, -0.25, 1.88, 1.42, 0.29, ELVEN_OAK)
    for i in range(6):
        x = (i - 2.5) * 0.59
        _cylinder(mesh, (x, 0.72, 0), (x, 1.06, 0), 0.154, 0.143, (GLASS_GREEN, WINE, GLASS_AMBER)[i % 3], 8)
        _cylinder(mesh, (x, 1.06, 0), (x, 1.13, 0), 0.15, 0.13, CORK, 8)
        _box(mesh, x - 0.08, 0.805, 0.12, x + 0.08, 0.94, 0.151, SAIL_CREAM)
        bowl = x - 0.134
        high = 1.64 + (i % 3) * 0.057
        _cylinder(mesh, (bowl, 1.42, 0), (bowl, high, 0), 0.055, 0.104, (ELVEN_OAK, MARBLE, WOOD)[i % 3], 8)
        _cylinder(mesh, (bowl, high, 0), (bowl, high + 0.032, 0), 0.11, 0.11, GOLD, 8)
        _cylinder(mesh, (bowl + 0.055, 1.49, 0), (x + 0.17, 1.66, 0), 0.038, 0.023, BRASS, 6)
        _cylinder(mesh, (x + 0.17, 1.66, 0), (x + 0.22, 1.83 + 0.196 * (i % 2), 0), 0.023, 0.015, SLATE_DARK, 6)
    return mesh


def velvet_settle() -> MeshBuilder:
    mesh = MeshBuilder()
    for x in (-1.09, 1.09):
        for z in (-0.35, 0.35):
            _cylinder(mesh, (x, 0, z), (x, 0.21, z), 0.044, 0.076, WOOD_DARK, 6)
        _cylinder(mesh, (x, 0.63, -0.37), (x, 0.63, 0.45), 0.154, 0.145, WINE)
        _octa_cluster(mesh, (x, 0.63, 0.447), 0.104, 0.104, 0.041, GOLD_DARK)
    _box(mesh, -1.23, 0.2, -0.45, 1.23, 0.36, 0.45, WOOD_DARK)
    _box(mesh, -1.19, 0.345, -0.46, 1.19, 0.98, -0.218, WINE)
    for x in (-0.49, 0.49):
        _box(mesh, x - 0.48, 0.36, -0.222, x + 0.48, 0.535, 0.47, "974050")
        _cylinder(mesh, (x - 0.46, 0.72, -0.205), (x + 0.46, 0.72, -0.205), 0.171, 0.171, "974050")
        _octa_cluster(mesh, (x, 0.72, -0.04), 0.04, 0.04, 0.025, GOLD)
    return mesh


def _crest(mesh: MeshBuilder, y: float, z: float, radius: float) -> None:
    for i in range(8):
        angle = pi * i / 4
        reach = radius if i % 2 == 0 else radius * 0.68
        _cylinder(mesh, (0, y, z), (reach * cos(angle), y + reach * sin(angle), z), 0.096, 0.012, GOLD, 6)
    _octa_cluster(mesh, (0, y, z + 0.035), 0.119, 0.175, 0.093, SILVER)


def tower_standard() -> MeshBuilder:
    mesh = MeshBuilder()
    _cylinder(mesh, (-1.11, 2.45, 0), (1.11, 2.45, 0), 0.046, 0.046, BRASS)
    for sign in (-1, 1):
        _octa_cluster(mesh, (sign * 1.11, 2.45, 0), 0.137, 0.088, 0.088, GOLD)
        _box(mesh, sign * 0.84 - 0.036, 0.46, 0.023, sign * 0.84 + 0.036, 2.37, 0.046, GOLD)
    _box(mesh, -0.91, 0.42, -0.03, 0.91, 2.45, 0.03, "a12632")
    for i in range(-4, 5):
        bottom = abs(i) * 0.089
        _box(mesh, i * 0.2 - 0.096, bottom, -0.026, i * 0.2 + 0.096, 0.42, 0.026, WINE)
        _box(mesh, i * 0.2 - 0.088, bottom + 0.014, 0.02, i * 0.2 + 0.088, bottom + 0.045, 0.039, GOLD)
    _crest(mesh, 1.49, 0.04, 0.703)
    return mesh


def vaulted_canopy() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.06, 0.19, -1.25, 1.06, 0.46, 1.25, WOOD_DARK)
    _box(mesh, -0.98, 0.46, -1.21, 0.98, 0.66, 1.21, SAIL_CREAM)
    _box(mesh, -1.007, 0.66, -0.47, 1.007, 0.755, 1.226, DRAPE)
    _box(mesh, -1.017, 0.755, 0.87, 1.017, 0.778, 0.963, GOLD)
    for x in (-0.48, 0.48):
        _box(mesh, x - 0.42, 0.66, -1.16, x + 0.42, 0.817, -0.68, SNOW_WHITE)
    for x in (-1, 1):
        for z in (-1.2, 1.2):
            _cylinder(mesh, (x, 0, z), (x, 2.66, z), 0.084, 0.057, ELVEN_OAK, 8)
            _octa_cluster(mesh, (x, 2.72, z), 0.089, 0.175, 0.089, GOLD)
            _cylinder(mesh, (x, 0.38, z * 0.79), (x, 2.52, z * 0.79), 0.143, 0.224, DRAPE, 8)
            _cylinder(mesh, (x, 1.18, z * 0.79), (x, 1.25, z * 0.79), 0.189, 0.19, GOLD_DARK, 8)
    _box(mesh, -1.143, 2.47, -1.31, 1.143, 2.56, 1.31, SLATE)
    _box(mesh, -1.164, 2.56, -1.337, 1.164, 2.605, 1.337, GOLD)
    _box(mesh, -1.12, 2.28, 1.235, 1.12, 2.47, 1.296, DRAPE)
    return mesh


def remembrance_drapes() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -1.49, 0.32, -0.22, 1.49, 3.47, -0.12, MARBLE_TRIM)
    _box(mesh, -1.38, 0.44, -0.12, 1.38, 3.35, -0.087, FISH_BLUE)
    _box(mesh, -0.042, 0.41, -0.09, 0.042, 3.38, -0.02, MARBLE)
    _box(mesh, -1.4, 2.32, -0.102, 1.4, 2.395, -0.029, MARBLE)
    _cylinder(mesh, (-1.87, 3.56, 0), (1.87, 3.56, 0), 0.038, 0.038, BRASS)
    for side in (-1, 1):
        _octa_cluster(mesh, (1.87 * side, 3.56, 0), 0.13, 0.084, 0.084, GOLD)
        for i in range(5):
            waist = (side * (1.21 + i * 0.092), 1.22, 0.087 + 0.024 * (i % 2))
            colour = SEAWEED if i % 2 == 0 else "488576"
            _cylinder(mesh, (side * (0.95 + i * 0.175), 0.035, 0.09), waist, 0.114, 0.075, colour, 8)
            _cylinder(mesh, waist, (side * (0.49 + i * 0.28), 3.52, 0.061 + 0.035 * (i % 2)), 0.075, 0.159, colour, 9 + i % 2)
        _cylinder(mesh, (side * 1.14, 1.22, 0.099), (side * 1.65, 1.22, 0.087), 0.102, 0.102, GOLD, 8)
    _box(mesh, -1.72, 3.46, -0.061, 1.72, 3.56, 0.09, SEAWEED)
    _box(mesh, -1.48, 0, -0.18, 1.48, 0.32, -0.127, MARBLE)
    return mesh


PARTS = {
    "observatory-planter-tree": observatory_planter_tree,
    "observatory-telescope": observatory_telescope,
    "observatory-lab-drape": observatory_lab_drape,
    "osse-well": osse_well,
    "old-statue-plaque": old_statue_plaque,
    "swordfish-sign": swordfish_sign,
    "drying-nets": drying_nets,
    "ship-ribcage": ship_ribcage,
    "fishing-boat-masts": fishing_boat_masts,
    "sailmaker-bench": sailmaker_bench,
    "swordfish-trophies": swordfish_trophies,
    "hunters-guild-post": hunters_guild_post,
    "hunters-guild-ceiling": hunters_guild_ceiling,
    "auction-balance": auction_balance,
    "fishmongers-catch": fishmongers_catch,
    "silks-and-pegs": silks_and_pegs,
    "clothiers-rail": clothiers_rail,
    "clothiers-counter": clothiers_counter,
    "arcane-inlay": arcane_inlay,
    "armazacs-sorter": armazacs_sorter,
    "redwood-rest": redwood_rest,
    "pipe-gallery": pipe_gallery,
    "velvet-settle": velvet_settle,
    "tower-standard": tower_standard,
    "vaulted-canopy": vaulted_canopy,
    "remembrance-drapes": remembrance_drapes,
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

    metallic, roughness = (0.65, 0.23) if extras["part"] == "armazacs-sorter" else (0.0, 0.90)
    doc = {
        "asset": {"version": "2.0", "generator": "indemma-havens-landmarks", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3},
                                    "indices": 4, "material": 0}]}],
        "materials": [{"name": "Grey Havens landmarks",
                       "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": metallic, "roughnessFactor": roughness}}],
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
