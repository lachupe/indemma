from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 280

YARD_HALF = 5.7
EREGION_GROUND = np.array([0.4358, 0.4618, 0.3620], dtype=np.float64) * 1.05
WORN_EARTH = np.array([0.44, 0.37, 0.28], dtype=np.float64)
DARK_EARTH = np.array([0.36, 0.30, 0.22], dtype=np.float64)
STONE_BASE = np.array([0.49, 0.47, 0.43], dtype=np.float64)
STONE_DARK = np.array([0.40, 0.39, 0.36], dtype=np.float64)
DAUB_LIGHT = np.array([0.62, 0.56, 0.46], dtype=np.float64)
DAUB_WARM = np.array([0.55, 0.48, 0.39], dtype=np.float64)
THATCH_MAIN = np.array([0.50, 0.43, 0.31], dtype=np.float64)
THATCH_DARK = np.array([0.40, 0.35, 0.26], dtype=np.float64)
TURF_ROOF = np.array([0.39, 0.41, 0.29], dtype=np.float64)
TIMBER_DARK = np.array([0.31, 0.24, 0.18], dtype=np.float64)
TIMBER_WORN = np.array([0.42, 0.34, 0.25], dtype=np.float64)
PLANK_ROOF = np.array([0.38, 0.32, 0.26], dtype=np.float64)
HIDE_TAN = np.array([0.58, 0.46, 0.32], dtype=np.float64)
HIDE_OCHRE = np.array([0.52, 0.39, 0.26], dtype=np.float64)
HIDE_PATCH = np.array([0.43, 0.33, 0.24], dtype=np.float64)
DOOR_DARK = np.array([0.23, 0.18, 0.13], dtype=np.float64)
ASH_COLOR = np.array([0.24, 0.23, 0.22], dtype=np.float64)
EMBER_COLOR = np.array([0.74, 0.34, 0.16], dtype=np.float64)
WELL_WATER = np.array([0.19, 0.24, 0.26], dtype=np.float64)
PEN_FLOOR = np.array([0.37, 0.31, 0.22], dtype=np.float64)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(edge1 - edge0, 1e-9)))
    return t * t * (3.0 - 2.0 * t)


def hash2(x: float, z: float) -> float:
    s = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return s - math.floor(s)


def input_fingerprint() -> str:
    h = hashlib.sha256()
    h.update(b"dunlending-small-v2\n")
    h.update(Path(__file__).read_bytes())
    return h.hexdigest()


class MeshBuilder:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.cols: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []

    def add_tri(
        self,
        p0: np.ndarray,
        p1: np.ndarray,
        p2: np.ndarray,
        c0: np.ndarray,
        c1: np.ndarray | None = None,
        c2: np.ndarray | None = None,
        n0: np.ndarray | None = None,
        n1: np.ndarray | None = None,
        n2: np.ndarray | None = None,
    ) -> None:
        e1 = p1 - p0
        e2 = p2 - p0
        cross = np.cross(e1, e2)
        length = float(np.linalg.norm(cross))
        if length < 1e-10:
            return
        flat = cross / length
        base = len(self.verts)
        for p, c, n in (
            (p0, c0, flat if n0 is None else n0),
            (p1, c0 if c1 is None else c1, flat if n1 is None else n1),
            (p2, c0 if c2 is None else c2, flat if n2 is None else n2),
        ):
            self.verts.append((-float(p[0]), float(p[1]), -float(p[2])))
            self.norms.append((-float(n[0]), float(n[1]), -float(n[2])))
            cc = np.clip(c, 0.0, 1.0)
            self.cols.append((float(cc[0]), float(cc[1]), float(cc[2]), 1.0))
        self.indices.extend((base, base + 1, base + 2))

    def add_oriented_tri(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, col: np.ndarray, outward: np.ndarray) -> None:
        cross = np.cross(p1 - p0, p2 - p0)
        if float(np.dot(cross, outward)) >= 0.0:
            self.add_tri(p0, p1, p2, col)
        else:
            self.add_tri(p0, p2, p1, col)

    def add_quad(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, p3: np.ndarray, col: np.ndarray) -> None:
        self.add_tri(p0, p1, p2, col)
        self.add_tri(p0, p2, p3, col)

    def add_oriented_quad(
        self,
        p0: np.ndarray,
        p1: np.ndarray,
        p2: np.ndarray,
        p3: np.ndarray,
        col: np.ndarray,
        outward: np.ndarray,
    ) -> None:
        self.add_oriented_tri(p0, p1, p2, col, outward)
        self.add_oriented_tri(p0, p2, p3, col, outward)

    def add_box(
        self,
        x0: float,
        y0: float,
        z0: float,
        x1: float,
        y1: float,
        z1: float,
        side_col: np.ndarray,
        top_col: np.ndarray | None = None,
        bottom: bool = False,
    ) -> None:
        if x1 <= x0 + 1e-5 or y1 <= y0 + 1e-5 or z1 <= z0 + 1e-5:
            return
        tc = side_col if top_col is None else top_col
        p000 = np.array([x0, y0, z0])
        p100 = np.array([x1, y0, z0])
        p101 = np.array([x1, y0, z1])
        p001 = np.array([x0, y0, z1])
        p010 = np.array([x0, y1, z0])
        p110 = np.array([x1, y1, z0])
        p111 = np.array([x1, y1, z1])
        p011 = np.array([x0, y1, z1])
        self.add_quad(p011, p111, p110, p010, tc)
        self.add_quad(p001, p101, p111, p011, side_col)
        self.add_quad(p100, p000, p010, p110, side_col * 0.94)
        self.add_quad(p101, p100, p110, p111, side_col * 0.97)
        self.add_quad(p000, p001, p011, p010, side_col * 0.92)
        if bottom:
            self.add_quad(p000, p100, p101, p001, side_col * 0.85)

    def add_oriented_box(
        self,
        center: np.ndarray,
        dx: float,
        dy: float,
        dz: float,
        yaw: float,
        side_col: np.ndarray,
        top_col: np.ndarray | None = None,
    ) -> None:
        tc = side_col if top_col is None else top_col
        ca, sa = math.cos(yaw), math.sin(yaw)
        ux = np.array([ca, 0.0, sa])
        uy = np.array([0.0, 1.0, 0.0])
        uz = np.array([-sa, 0.0, ca])
        hx, hy, hz = dx * 0.5, dy * 0.5, dz * 0.5

        def pt(sx: float, sy: float, sz: float) -> np.ndarray:
            return center + ux * (sx * hx) + uy * (sy * hy) + uz * (sz * hz)

        p000, p100, p101, p001 = pt(-1, -1, -1), pt(1, -1, -1), pt(1, -1, 1), pt(-1, -1, 1)
        p010, p110, p111, p011 = pt(-1, 1, -1), pt(1, 1, -1), pt(1, 1, 1), pt(-1, 1, 1)
        self.add_oriented_quad(p011, p111, p110, p010, tc, uy)
        self.add_oriented_quad(p001, p101, p111, p011, side_col, uz)
        self.add_oriented_quad(p100, p000, p010, p110, side_col * 0.94, -uz)
        self.add_oriented_quad(p101, p100, p110, p111, side_col * 0.97, ux)
        self.add_oriented_quad(p000, p001, p011, p010, side_col * 0.92, -ux)

    def add_cylinder(
        self,
        cx: float,
        cz: float,
        y0: float,
        y1: float,
        r0: float,
        r1: float,
        sides: int,
        side_col: np.ndarray,
        top_col: np.ndarray | None = None,
        jitter: float = 0.0,
        seed: float = 0.0,
    ) -> None:
        ring0 = []
        ring1 = []
        for i in range(sides):
            a = 2.0 * math.pi * i / sides
            j = 1.0 + jitter * (hash2(i + seed, seed * 3.1) - 0.5)
            ring0.append(np.array([cx + r0 * j * math.cos(a), y0, cz + r0 * j * math.sin(a)]))
            ring1.append(np.array([cx + r1 * j * math.cos(a), y1, cz + r1 * j * math.sin(a)]))
        for i in range(sides):
            k = (i + 1) % sides
            shade = 0.93 + 0.12 * hash2(i + seed * 1.7, y0 + seed)
            b0, b1 = ring0[i], ring0[k]
            t0, t1 = ring1[i], ring1[k]
            mid_dir = np.array([math.cos(2.0 * math.pi * (i + 0.5) / sides), 0.0, math.sin(2.0 * math.pi * (i + 0.5) / sides)])
            self.add_oriented_quad(b0, t0, t1, b1, side_col * shade, mid_dir)
        if top_col is not None:
            top_c = np.array([cx, y1, cz])
            for i in range(sides):
                k = (i + 1) % sides
                self.add_oriented_tri(ring1[i], top_c, ring1[k], top_col, np.array([0.0, 1.0, 0.0]))

    def add_cone(
        self,
        cx: float,
        cz: float,
        y0: float,
        y1: float,
        r0: float,
        r1: float,
        sides: int,
        col: np.ndarray,
        cap_bottom: bool = True,
        cap_top: bool = False,
        jitter: float = 0.0,
        seed: float = 0.0,
    ) -> None:
        ring0 = []
        ring1 = []
        for i in range(sides):
            a = 2.0 * math.pi * i / sides
            j = 1.0 + jitter * (hash2(i + seed, seed * 2.3) - 0.5)
            ring0.append(np.array([cx + r0 * j * math.cos(a), y0, cz + r0 * j * math.sin(a)]))
            if r1 > 1e-4:
                ring1.append(np.array([cx + r1 * j * math.cos(a), y1, cz + r1 * j * math.sin(a)]))
        tip = np.array([cx, y1, cz])
        for i in range(sides):
            k = (i + 1) % sides
            am = 2.0 * math.pi * (i + 0.5) / sides
            out = np.array([math.cos(am), 0.5, math.sin(am)])
            shade = 0.90 + 0.16 * hash2(i * 1.3 + seed, y0 + 0.7)
            if r1 > 1e-4:
                self.add_oriented_quad(ring0[i], ring1[i], ring1[k], ring0[k], col * shade, out)
            else:
                self.add_oriented_tri(ring0[i], tip, ring0[k], col * shade, out)
        if cap_bottom:
            bot_c = np.array([cx, y0, cz])
            for i in range(sides):
                k = (i + 1) % sides
                self.add_oriented_tri(ring0[i], ring0[k], bot_c, col * 0.62, np.array([0.0, -1.0, 0.0]))
        if cap_top and r1 > 1e-4:
            for i in range(sides):
                k = (i + 1) % sides
                self.add_oriented_tri(ring1[i], tip, ring1[k], col * 0.85, np.array([0.0, 1.0, 0.0]))

    def add_beam(self, p0: np.ndarray, p1: np.ndarray, radius: float, col: np.ndarray, sides: int = 4) -> None:
        axis = p1 - p0
        length = float(np.linalg.norm(axis))
        if length < 1e-5:
            return
        d = axis / length
        ref = np.array([0.0, 1.0, 0.0]) if abs(float(d[1])) < 0.9 else np.array([1.0, 0.0, 0.0])
        u = np.cross(d, ref)
        u /= float(np.linalg.norm(u))
        v = np.cross(d, u)
        ring0 = []
        ring1 = []
        for i in range(sides):
            a = 2.0 * math.pi * i / sides
            off = u * (radius * math.cos(a)) + v * (radius * math.sin(a))
            ring0.append(p0 + off)
            ring1.append(p1 + off)
        for i in range(sides):
            k = (i + 1) % sides
            am = 2.0 * math.pi * (i + 0.5) / sides
            out = u * math.cos(am) + v * math.sin(am)
            self.add_oriented_quad(ring0[i], ring1[i], ring1[k], ring0[k], col, out)
        for i in range(sides):
            k = (i + 1) % sides
            self.add_oriented_tri(ring0[i], ring0[k], p0, col * 0.8, -d)
            self.add_oriented_tri(ring1[i], p1, ring1[k], col * 0.9, d)

    def add_sloped_wall(
        self,
        x0: float,
        x1: float,
        z0: float,
        z1: float,
        y_top0: float,
        y_top1: float,
        col: np.ndarray,
    ) -> None:
        p000 = np.array([x0, 0.0, z0])
        p100 = np.array([x1, 0.0, z0])
        p101 = np.array([x1, 0.0, z1])
        p001 = np.array([x0, 0.0, z1])
        p010 = np.array([x0, y_top0, z0])
        p110 = np.array([x1, y_top0, z0])
        p111 = np.array([x1, y_top1, z1])
        p011 = np.array([x0, y_top1, z1])
        self.add_oriented_quad(p011, p111, p110, p010, col * 0.9, np.array([0.0, 1.0, 0.0]))
        self.add_oriented_quad(p001, p101, p111, p011, col, np.array([0.0, 0.0, 1.0]))
        self.add_oriented_quad(p100, p000, p010, p110, col * 0.94, np.array([0.0, 0.0, -1.0]))
        self.add_oriented_quad(p101, p100, p110, p111, col * 0.97, np.array([1.0, 0.0, 0.0]))
        self.add_oriented_quad(p000, p001, p011, p010, col * 0.92, np.array([-1.0, 0.0, 0.0]))

    def tri_count(self) -> int:
        return len(self.indices) // 3

    def bounds(self) -> tuple[list[float], list[float]]:
        arr = np.array(self.verts, dtype=np.float64)
        return arr.min(axis=0).tolist(), arr.max(axis=0).tolist()


def ground_height(bx: float, bz: float) -> float:
    edge = max(abs(bx), abs(bz))
    if edge >= YARD_HALF - 0.15:
        return 0.0
    dist = math.hypot(bx, bz)
    return 0.03 * (1.0 - smoothstep(2.6, YARD_HALF - 0.25, max(dist * 0.85, edge)))


def ground_color(bx: float, bz: float) -> np.ndarray:
    noise = hash2(math.floor(bx * 2.3), math.floor(bz * 2.3))
    circle_d = math.hypot(bx - 0.2, bz - 0.1)
    circle_w = 1.0 - smoothstep(1.3, 3.0, circle_d)
    lane_w = (1.0 - smoothstep(0.65, 1.45, abs(bx))) * (1.0 - smoothstep(0.2, 1.5, bz))
    pen_w = 0.0
    if -5.3 <= bx <= -1.6 and -4.9 <= bz <= -1.6:
        pen_w = 0.72
    earth = WORN_EARTH * (0.93 + 0.12 * noise)
    dark_earth = DARK_EARTH * (0.92 + 0.12 * noise)
    inside = EREGION_GROUND * (0.95 + 0.08 * noise)
    t = max(circle_w, lane_w * 0.92, pen_w)
    col = inside * (1.0 - t) + (earth * (1.0 - 0.4 * pen_w) + dark_earth * (0.4 * pen_w)) * t
    rim_t = smoothstep(4.0, YARD_HALF, max(abs(bx), abs(bz)))
    col = col * (1.0 - rim_t) + EREGION_GROUND * rim_t
    return np.clip(col, 0.0, 1.0)


def add_ground(b: MeshBuilder, steps: int) -> None:
    xs = np.linspace(-YARD_HALF, YARD_HALF, steps + 1)
    zs = np.linspace(-YARD_HALF, YARD_HALF, steps + 1)
    n = steps + 1
    hs = np.zeros((n, n), dtype=np.float64)
    cols = np.zeros((n, n, 3), dtype=np.float64)
    for j in range(n):
        for i in range(n):
            hs[j, i] = ground_height(float(xs[i]), float(zs[j]))
            cols[j, i] = ground_color(float(xs[i]), float(zs[j]))
    step = (2.0 * YARD_HALF) / steps
    norms = np.zeros((n, n, 3), dtype=np.float64)
    for j in range(n):
        for i in range(n):
            il, ir = max(0, i - 1), min(n - 1, i + 1)
            ju, jd = max(0, j - 1), min(n - 1, j + 1)
            dx = (hs[j, il] - hs[j, ir]) / max((ir - il) * step, 1e-6)
            dz = (hs[ju, i] - hs[jd, i]) / max((jd - ju) * step, 1e-6)
            nv = np.array([dx, 1.0, dz], dtype=np.float64)
            norms[j, i] = nv / np.linalg.norm(nv)
    for j in range(steps):
        for i in range(steps):
            p00 = np.array([xs[i], hs[j, i], zs[j]])
            p10 = np.array([xs[i + 1], hs[j, i + 1], zs[j]])
            p01 = np.array([xs[i], hs[j + 1, i], zs[j + 1]])
            p11 = np.array([xs[i + 1], hs[j + 1, i + 1], zs[j + 1]])
            b.add_tri(
                p01, p11, p10,
                cols[j + 1, i], cols[j + 1, i + 1], cols[j, i + 1],
                norms[j + 1, i], norms[j + 1, i + 1], norms[j, i + 1],
            )
            b.add_tri(
                p01, p10, p00,
                cols[j + 1, i], cols[j, i + 1], cols[j, i],
                norms[j + 1, i], norms[j, i + 1], norms[j, i],
            )


def add_round_hut(
    b: MeshBuilder,
    cx: float,
    cz: float,
    radius: float,
    wall_h: float,
    roof_h: float,
    eave_out: float,
    sides: int,
    wall_col: np.ndarray,
    roof_col: np.ndarray,
    door_angle: float,
    seed: float,
    detail: int,
) -> None:
    y0 = 0.0
    plinth_h = 0.28 if detail >= 1 else 0.0
    if detail >= 1:
        b.add_cylinder(cx, cz, y0, plinth_h, radius + 0.07, radius + 0.04, sides, STONE_BASE, None, 0.04 if detail == 2 else 0.0, seed)
    b.add_cylinder(cx, cz, max(0.0, plinth_h - 0.02), wall_h, radius, radius * 0.99, sides, wall_col, None, 0.03 if detail == 2 else 0.0, seed + 1.1)
    if detail == 2:
        b.add_cylinder(cx, cz, wall_h - 0.08, wall_h + 0.04, radius + 0.04, radius + 0.04, sides, TIMBER_DARK, None, 0.02, seed + 2.0)
        mid_y = wall_h - 0.14 + (roof_h - (wall_h - 0.14)) * 0.42
        mid_r = (radius + eave_out) * 0.62
        b.add_cone(cx, cz, wall_h - 0.14, mid_y + 0.14, radius + eave_out, mid_r, sides, roof_col * 0.95, True, False, 0.06, seed + 3.0)
        b.add_cone(cx, cz, mid_y, roof_h - 0.12, mid_r + 0.06, 0.22, sides, roof_col * 1.03, True, False, 0.05, seed + 4.2)
        b.add_cylinder(cx, cz, roof_h - 0.16, roof_h + 0.06, 0.23, 0.19, max(6, sides // 2), TIMBER_DARK, DOOR_DARK, 0.0, seed)
    else:
        b.add_cone(cx, cz, wall_h - 0.12, roof_h, radius + eave_out, 0.0, sides, roof_col, True, False, 0.03 if detail == 1 else 0.0, seed + 3.0)

    if detail >= 1:
        ux = math.cos(door_angle)
        uz = math.sin(door_angle)
        door_h = min(0.95, wall_h - 0.18)
        door_w = min(0.68, radius * 0.48)
        dc = np.array([cx + ux * (radius + 0.04), (door_h + 0.12) * 0.5, cz + uz * (radius + 0.04)])
        yaw = math.atan2(-ux, uz)
        b.add_oriented_box(dc, door_w + 0.18, door_h + 0.12, 0.16, yaw, TIMBER_WORN, TIMBER_DARK)
        dc_leaf = np.array([cx + ux * (radius + 0.11), door_h * 0.5, cz + uz * (radius + 0.11)])
        b.add_oriented_box(dc_leaf, door_w, door_h, 0.08, yaw, DOOR_DARK, TIMBER_DARK)
        if detail == 2:
            top_bar = np.array([cx + ux * (radius + 0.10), door_h + 0.12, cz + uz * (radius + 0.10)])
            b.add_oriented_box(top_bar, door_w + 0.28, 0.09, 0.24, yaw, TIMBER_DARK, PLANK_ROOF)


def add_byre_and_corral(b: MeshBuilder, detail: int) -> None:
    x0, x1, z0, z1 = -5.15, -3.15, -4.85, -3.15
    if detail >= 1:
        b.add_box(x0 + 0.05, 0.0, z0 + 0.05, x1 - 0.05, 0.05, z1 - 0.05, PEN_FLOOR, PEN_FLOOR)
    b.add_box(x0, 0.0, z0, x1, 1.56, z0 + 0.16, TIMBER_WORN, TIMBER_DARK)
    b.add_sloped_wall(x0, x0 + 0.16, z0 + 0.16, z1, 1.54, 1.08, TIMBER_WORN * 0.94)
    b.add_sloped_wall(x1 - 0.16, x1, z0 + 0.16, z1, 1.54, 1.08, TIMBER_WORN * 0.96)
    if detail == 2:
        for px in (x0 + 0.08, 0.5 * (x0 + x1), x1 - 0.08):
            b.add_box(px - 0.06, 0.0, z1 - 0.16, px + 0.06, 1.06, z1 - 0.04, TIMBER_DARK, TIMBER_DARK)
        b.add_box(x0, 0.92, z1 - 0.15, x1, 1.02, z1 - 0.05, TIMBER_DARK, TIMBER_DARK)
    elif detail == 1:
        b.add_box(x0, 0.92, z1 - 0.15, x1, 1.02, z1 - 0.05, TIMBER_DARK, TIMBER_DARK)

    rx0, rx1, rz0, rz1 = x0 - 0.16, x1 + 0.16, z0 - 0.16, z1 + 0.18
    y_back_top, y_front_top = 1.72, 1.12
    y_back_bot, y_front_bot = 1.60, 1.00
    p000 = np.array([rx0, y_back_bot, rz0])
    p100 = np.array([rx1, y_back_bot, rz0])
    p101 = np.array([rx1, y_front_bot, rz1])
    p001 = np.array([rx0, y_front_bot, rz1])
    p010 = np.array([rx0, y_back_top, rz0])
    p110 = np.array([rx1, y_back_top, rz0])
    p111 = np.array([rx1, y_front_top, rz1])
    p011 = np.array([rx0, y_front_top, rz1])
    b.add_oriented_quad(p011, p111, p110, p010, PLANK_ROOF, np.array([0.0, 1.0, 0.3]))
    b.add_oriented_quad(p000, p100, p101, p001, TIMBER_DARK, np.array([0.0, -1.0, -0.3]))
    b.add_oriented_quad(p001, p101, p111, p011, TIMBER_DARK, np.array([0.0, 0.0, 1.0]))
    b.add_oriented_quad(p100, p000, p010, p110, TIMBER_DARK, np.array([0.0, 0.0, -1.0]))
    b.add_oriented_quad(p101, p100, p110, p111, TIMBER_DARK * 0.94, np.array([1.0, 0.0, 0.0]))
    b.add_oriented_quad(p000, p001, p011, p010, TIMBER_DARK * 0.94, np.array([-1.0, 0.0, 0.0]))

    if detail == 2:
        b.add_box(rx0, y_front_bot - 0.04, rz1 - 0.08, rx1, y_front_bot + 0.02, rz1 - 0.01, TIMBER_DARK, TIMBER_DARK)
        for sx in (rx0 + 0.06, rx1 - 0.06):
            b.add_beam(np.array([sx, y_back_bot - 0.04, rz0]), np.array([sx, y_front_bot - 0.04, rz1]), 0.032, TIMBER_DARK, 4)

    if detail >= 1:
        posts = [
            (-5.10, -2.55), (-5.10, -1.80),
            (-4.20, -1.80), (-3.30, -1.80), (-2.45, -1.80), (-1.75, -1.80),
            (-1.75, -2.45), (-1.75, -3.15),
        ]
        for px, pz in posts:
            b.add_box(px - 0.055, 0.0, pz - 0.055, px + 0.055, 0.68, pz + 0.055, TIMBER_DARK, TIMBER_WORN)
        rail_ys = (0.28, 0.54) if detail == 2 else (0.44,)
        for ry in rail_ys:
            b.add_box(-5.13, ry, -3.15, -5.07, ry + 0.06, -1.80, TIMBER_WORN, TIMBER_WORN)
            b.add_box(-5.10, ry, -1.83, -1.75, ry + 0.06, -1.77, TIMBER_WORN, TIMBER_WORN)
            b.add_box(-1.78, ry, -3.15, -1.72, ry + 0.06, -1.80, TIMBER_WORN, TIMBER_WORN)


def add_dog_cage(b: MeshBuilder, detail: int) -> None:
    x0, x1, z0, z1 = -2.92, -1.80, -4.75, -3.65
    b.add_box(x0, 0.0, z0, x1, 0.98, z1, TIMBER_WORN * 0.92, PLANK_ROOF)
    if detail >= 1:
        b.add_box(x0 - 0.08, 0.98, z0 - 0.08, x1 + 0.08, 1.12, z1 + 0.08, PLANK_ROOF * 0.94, PLANK_ROOF)
        b.add_box(x1, 0.06, -4.40, x1 + 0.06, 0.78, -3.96, DOOR_DARK, TIMBER_DARK)
    if detail == 2:
        for corner_x in (x0, x1 - 0.08):
            for corner_z in (z0, z1 - 0.08):
                b.add_box(corner_x, 0.0, corner_z, corner_x + 0.08, 1.00, corner_z + 0.08, TIMBER_DARK, TIMBER_DARK)


def add_hide_tent(b: MeshBuilder, cx: float, cz: float, yaw: float, detail: int) -> None:
    ca, sa = math.cos(yaw), math.sin(yaw)
    ux = np.array([ca, 0.0, sa])
    uz = np.array([-sa, 0.0, ca])
    uy = np.array([0.0, 1.0, 0.0])

    hw = 0.86
    hd = 1.00
    ridge_h = 1.48

    def pt(lx: float, ly: float, lz: float) -> np.ndarray:
        return np.array([cx, 0.0, cz]) + ux * lx + uy * ly + uz * lz

    fl, fr = pt(-hw, 0.0, hd), pt(hw, 0.0, hd)
    bl, br = pt(-hw, 0.0, -hd), pt(hw, 0.0, -hd)
    rf, rb = pt(0.0, ridge_h, hd * 0.92), pt(0.0, ridge_h, -hd * 0.92)

    b.add_oriented_quad(fl, rf, rb, bl, HIDE_TAN, -ux + uy * 0.5)
    b.add_oriented_quad(fr, br, rb, rf, HIDE_OCHRE, ux + uy * 0.5)
    b.add_oriented_tri(fl, fr, rf, HIDE_PATCH, uz)
    b.add_oriented_tri(br, bl, rb, HIDE_PATCH * 0.92, -uz)

    if detail >= 1:
        b.add_oriented_box(pt(0.0, 0.36, hd * 0.96), 0.44, 0.72, 0.08, yaw, DOOR_DARK, TIMBER_DARK)
        pole_len = 0.28
        for lz_s in (hd * 0.92, -hd * 0.92):
            base_l = pt(-hw * 0.92, 0.05, lz_s)
            base_r = pt(hw * 0.92, 0.05, lz_s)
            apex_l = pt(0.18, ridge_h + pole_len, lz_s)
            apex_r = pt(-0.18, ridge_h + pole_len, lz_s)
            b.add_beam(base_l, apex_l, 0.042, TIMBER_DARK, 4)
            b.add_beam(base_r, apex_r, 0.042, TIMBER_DARK, 4)
    if detail == 2:
        b.add_beam(pt(0.0, ridge_h - 0.02, -hd * 1.05), pt(0.0, ridge_h - 0.02, hd * 1.05), 0.045, TIMBER_DARK, 4)
        def slope_l(u: float, v: float) -> np.ndarray:
            e = pt(-hw, 0.0, v * hd)
            r = pt(0.0, ridge_h, v * hd * 0.92)
            return e * (1.0 - u) + r * u

        def slope_r(u: float, v: float) -> np.ndarray:
            e = pt(hw, 0.0, v * hd)
            r = pt(0.0, ridge_h, v * hd * 0.92)
            return e * (1.0 - u) + r * u

        off_l = -ux * ridge_h + uy * hw
        off_l = off_l / float(np.linalg.norm(off_l)) * 0.010
        b.add_oriented_quad(
            slope_l(0.10, 0.08) + off_l,
            slope_l(0.62, 0.08) + off_l,
            slope_l(0.62, 0.64) + off_l,
            slope_l(0.10, 0.64) + off_l,
            HIDE_PATCH * 0.96,
            off_l,
        )
        off_r = ux * ridge_h + uy * hw
        off_r = off_r / float(np.linalg.norm(off_r)) * 0.010
        b.add_oriented_quad(
            slope_r(0.12, -0.62) + off_r,
            slope_r(0.12, -0.06) + off_r,
            slope_r(0.60, -0.06) + off_r,
            slope_r(0.60, -0.62) + off_r,
            HIDE_PATCH * 0.96,
            off_r,
        )


def add_hearth(b: MeshBuilder, cx: float, cz: float, detail: int) -> None:
    if detail == 0:
        b.add_cylinder(cx, cz, 0.0, 0.14, 0.56, 0.52, 6, STONE_DARK, ASH_COLOR, 0.0, 5.0)
        return
    sides = 10 if detail == 2 else 6
    b.add_cylinder(cx, cz, 0.0, 0.08, 0.44, 0.42, sides, ASH_COLOR, ASH_COLOR, 0.0, 5.0)
    for i in range(sides):
        a = 2.0 * math.pi * i / sides
        sx = cx + 0.48 * math.cos(a)
        sz = cz + 0.48 * math.sin(a)
        r = 0.15 + 0.04 * hash2(i, 7.1)
        h = 0.16 + 0.06 * hash2(i + 2.0, 3.3)
        b.add_cylinder(sx, sz, 0.0, h, r, r * 0.85, 5 if detail == 2 else 4, STONE_BASE if i % 2 == 0 else STONE_DARK, STONE_BASE, 0.08, i)
    if detail == 2:
        b.add_beam(np.array([cx - 0.26, 0.09, cz - 0.12]), np.array([cx + 0.26, 0.22, cz + 0.10]), 0.045, DOOR_DARK, 4)
        b.add_beam(np.array([cx - 0.14, 0.09, cz + 0.24]), np.array([cx + 0.20, 0.24, cz - 0.20]), 0.045, DOOR_DARK, 4)
        b.add_cylinder(cx, cz, 0.08, 0.18, 0.18, 0.06, 6, EMBER_COLOR, EMBER_COLOR, 0.05, 9.0)


def add_well(b: MeshBuilder, cx: float, cz: float, detail: int) -> None:
    if detail == 0:
        b.add_box(cx - 0.34, 0.0, cz - 0.34, cx + 0.34, 0.50, cz + 0.34, STONE_BASE, STONE_DARK)
        return
    sides = 10 if detail == 2 else 6
    b.add_cylinder(cx, cz, 0.0, 0.44, 0.40, 0.38, sides, STONE_BASE, STONE_DARK, 0.03, 12.0)
    b.add_cylinder(cx, cz, 0.44, 0.46, 0.27, 0.27, sides, WELL_WATER, WELL_WATER, 0.0, 12.0)
    if detail == 2:
        b.add_box(cx - 0.36, 0.42, cz - 0.04, cx - 0.28, 1.08, cz + 0.04, TIMBER_DARK, TIMBER_DARK)
        b.add_box(cx + 0.28, 0.42, cz - 0.04, cx + 0.36, 1.08, cz + 0.04, TIMBER_DARK, TIMBER_DARK)
        b.add_oriented_quad(
            np.array([cx - 0.44, 1.02, cz + 0.34]),
            np.array([cx + 0.44, 1.02, cz + 0.34]),
            np.array([cx + 0.44, 1.28, cz]),
            np.array([cx - 0.44, 1.28, cz]),
            PLANK_ROOF,
            np.array([0.0, 1.0, 0.5]),
        )
        b.add_oriented_quad(
            np.array([cx + 0.44, 1.02, cz - 0.34]),
            np.array([cx - 0.44, 1.02, cz - 0.34]),
            np.array([cx - 0.44, 1.28, cz]),
            np.array([cx + 0.44, 1.28, cz]),
            PLANK_ROOF * 0.94,
            np.array([0.0, 1.0, -0.5]),
        )
        b.add_oriented_quad(
            np.array([cx - 0.44, 1.02, cz - 0.34]),
            np.array([cx + 0.44, 1.02, cz - 0.34]),
            np.array([cx + 0.44, 1.02, cz + 0.34]),
            np.array([cx - 0.44, 1.02, cz + 0.34]),
            TIMBER_DARK,
            np.array([0.0, -1.0, 0.0]),
        )
        b.add_oriented_tri(
            np.array([cx - 0.44, 1.02, cz + 0.34]),
            np.array([cx - 0.44, 1.28, cz]),
            np.array([cx - 0.44, 1.02, cz - 0.34]),
            TIMBER_DARK,
            np.array([-1.0, 0.0, 0.0]),
        )
        b.add_oriented_tri(
            np.array([cx + 0.44, 1.02, cz - 0.34]),
            np.array([cx + 0.44, 1.28, cz]),
            np.array([cx + 0.44, 1.02, cz + 0.34]),
            TIMBER_DARK,
            np.array([1.0, 0.0, 0.0]),
        )


def build_level(detail: int) -> MeshBuilder:
    b = MeshBuilder()
    grid_steps = (2, 6, 14)[detail]
    hut_sides = (6, 8, 12)[detail]
    sec_sides = (6, 8, 10)[detail]
    add_ground(b, grid_steps)
    add_byre_and_corral(b, detail)
    add_dog_cage(b, detail)
    add_round_hut(b, -2.85, 2.55, 1.88, 1.32, 3.40, 0.32, hut_sides, DAUB_LIGHT, THATCH_MAIN, -0.78, 1.1, detail)
    add_round_hut(b, 3.20, 2.85, 1.44, 1.18, 2.82, 0.26, sec_sides, DAUB_WARM, THATCH_DARK, -2.35, 2.7, detail)
    add_round_hut(b, 3.80, -0.50, 1.10, 1.02, 2.15, 0.22, sec_sides, TIMBER_WORN, TURF_ROOF, 3.14, 4.3, detail)
    add_hide_tent(b, 3.40, -3.40, 0.65, detail)
    add_hearth(b, 0.60, 0.20, detail)
    add_well(b, -0.60, -0.20, detail)
    return b


def write_glb(path: Path, builder: MeshBuilder, name: str, fingerprint: str) -> None:
    verts = np.array(builder.verts, dtype="<f4")
    norms = np.array(builder.norms, dtype="<f4")
    cols = np.array(builder.cols, dtype="<f4")
    idx_dtype = "<u2" if len(verts) < 65535 else "<u4"
    idx_comp = 5123 if idx_dtype == "<u2" else 5125
    indices = np.array(builder.indices, dtype=idx_dtype)

    v_bytes = verts.tobytes()
    n_bytes = norms.tobytes()
    c_bytes = cols.tobytes()
    i_bytes = indices.tobytes()

    def pad4(buf: bytes) -> bytes:
        rem = len(buf) % 4
        return buf if rem == 0 else buf + b"\x00" * (4 - rem)

    off_v = 0
    off_n = off_v + len(v_bytes)
    off_c = off_n + len(n_bytes)
    off_i = off_c + len(c_bytes)
    blob = pad4(v_bytes + n_bytes + c_bytes + i_bytes)

    vmin = verts.min(axis=0).tolist()
    vmax = verts.max(axis=0).tolist()

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "indemma-dunlending-small",
            "extras": {"dunlending_small_fingerprint": fingerprint},
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [
            {
                "name": "dunlending_small_vcol",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.94,
                },
            }
        ],
        "meshes": [
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                        "indices": 3,
                        "material": 0,
                    }
                ],
            }
        ],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": off_v, "byteLength": len(v_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_n, "byteLength": len(n_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_c, "byteLength": len(c_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_i, "byteLength": len(i_bytes), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": vmin, "max": vmax},
            {"bufferView": 1, "componentType": 5126, "count": len(norms), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(cols), "type": "VEC4"},
            {"bufferView": 3, "componentType": idx_comp, "count": len(indices), "type": "SCALAR"},
        ],
    }

    j_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(j_bytes) % 4 != 0:
        j_bytes += b" "

    total = 12 + 8 + len(j_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total)
    j_chunk = struct.pack("<II", len(j_bytes), 0x4E4F534A) + j_bytes
    b_chunk = struct.pack("<II", len(blob), 0x004E4942) + blob
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + j_chunk + b_chunk)


def read_glb_fingerprint(path: Path) -> str:
    raw = path.read_bytes()
    jlen = struct.unpack_from("<I", raw, 12)[0]
    gltf = json.loads(raw[20:20 + jlen].decode("utf-8"))
    return str(gltf.get("asset", {}).get("extras", {}).get("dunlending_small_fingerprint", ""))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "assets/house_parts/small_towns")
    ap.add_argument("--name", default="dunlending_village")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)

    fp = input_fingerprint()
    p0 = args.out / f"{args.name}.glb"
    p1 = args.out / f"{args.name}_LOD1.glb"
    p2 = args.out / f"{args.name}_LOD2.glb"

    if args.check:
        missing = [str(p) for p in (p0, p1, p2) if not p.exists()]
        if missing:
            print(f"MISSING: {', '.join(missing)}", file=sys.stderr)
            return 1
        bad = [str(p) for p in (p0, p1, p2) if read_glb_fingerprint(p) != fp]
        if bad:
            print(f"STALE: {', '.join(bad)} != {fp[:12]}", file=sys.stderr)
            return 1
        print(f"OK: {p0} (+ LOD1/LOD2) matches current Dunlending village inputs ({fp[:12]})")
        return 0

    b0, b1, b2 = build_level(2), build_level(1), build_level(0)
    if b0.tri_count() > LOD0_LIMIT or b1.tri_count() > LOD1_LIMIT or b2.tri_count() > LOD2_LIMIT:
        raise RuntimeError(f"triangle budget exceeded: {b0.tri_count()}, {b1.tri_count()}, {b2.tri_count()}")
    write_glb(p0, b0, args.name, fp)
    write_glb(p1, b1, f"{args.name}_LOD1", fp)
    write_glb(p2, b2, f"{args.name}_LOD2", fp)
    mn, mx = b0.bounds()
    sz = [round(mx[i] - mn[i], 3) for i in range(3)]
    print(f"{args.name}: LOD0={b0.tri_count()} tris, LOD1={b1.tri_count()} tris, LOD2={b2.tri_count()} tris, size={sz}, min_y={mn[1]:.4f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
