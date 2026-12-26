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
LOD2_LIMIT = 300

WALL_CREAM = np.array([0.84, 0.82, 0.78], dtype=np.float64)
WALL_SHADE = np.array([0.76, 0.74, 0.70], dtype=np.float64)
STONE_PLINTH = np.array([0.73, 0.71, 0.67], dtype=np.float64)
BRIDGE_STONE = np.array([0.85, 0.84, 0.80], dtype=np.float64)
BRIDGE_SOFFIT = np.array([0.72, 0.71, 0.67], dtype=np.float64)
ROOF_TILE = np.array([0.66, 0.67, 0.64], dtype=np.float64)
ROOF_RIDGE = np.array([0.74, 0.74, 0.70], dtype=np.float64)
ROOF_DARK = np.array([0.56, 0.58, 0.55], dtype=np.float64)
TIMBER = np.array([0.46, 0.38, 0.30], dtype=np.float64)
WINDOW_GLOW = np.array([0.76, 0.67, 0.46], dtype=np.float64)
GARDEN_GREEN = np.array([0.38, 0.46, 0.30], dtype=np.float64)
IVY_GREEN = np.array([0.31, 0.40, 0.25], dtype=np.float64)
TREE_DARK = np.array([0.24, 0.34, 0.22], dtype=np.float64)
GLASS_PALETTE = tuple(np.array(rgb, dtype=np.float64) for rgb in (
    (0.50, 0.73, 0.76), (0.43, 0.65, 0.70), (0.59, 0.78, 0.80),
))
OBSERVATORY_CENTRE = (-0.35, 0.0)
OBSERVATORY_HALF = 0.8
OBSERVATORY_FLOOR = 2.22
OBSERVATORY_Y_SCALE = 0.19
OBSERVATORY_ROOF = ROOT / "data/house_kit/elven_roofs.json"


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def input_fingerprint() -> str:
    source = Path(__file__).read_bytes().replace(b"\r\n", b"\n")
    roof = json.dumps(observatory_plan(), sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(b"rivendell-small-v3\n" + source + roof).hexdigest()


def observatory_plan() -> dict:
    return json.loads(OBSERVATORY_ROOF.read_text(encoding="utf-8"))["roofs"]["8058"]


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

    def add_quad(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, p3: np.ndarray, col: np.ndarray) -> None:
        self.add_tri(p0, p1, p2, col)
        self.add_tri(p0, p2, p3, col)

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
        self.add_quad(p100, p000, p010, p110, side_col)
        self.add_quad(p101, p100, p110, p111, side_col * 0.96)
        self.add_quad(p000, p001, p011, p010, side_col * 0.96)
        if bottom:
            self.add_quad(p000, p100, p101, p001, side_col * 0.85)

    def add_elven_roof(
        self,
        x0: float,
        z0: float,
        x1: float,
        z1: float,
        yeave: float,
        yridge: float,
        eave_out: float,
        col_main: np.ndarray,
        col_top: np.ndarray,
        along_x: bool,
        tiered: bool,
    ) -> None:
        rx0, rx1 = x0 - eave_out, x1 + eave_out
        rz0, rz1 = z0 - eave_out, z1 + eave_out
        if along_x:
            inset = min((rx1 - rx0) * 0.24, (rz1 - rz0) * 0.42)
            kx0, kx1 = rx0 + inset, rx1 - inset
            kz = 0.5 * (rz0 + rz1)
            r0 = np.array([kx0, yridge, kz])
            r1 = np.array([kx1, yridge, kz])
        else:
            inset = min((rz1 - rz0) * 0.24, (rx1 - rx0) * 0.42)
            kz0, kz1 = rz0 + inset, rz1 - inset
            kx = 0.5 * (rx0 + rx1)
            r0 = np.array([kx, yridge, kz0])
            r1 = np.array([kx, yridge, kz1])

        if tiered:
            ymid = yeave + (yridge - yeave) * 0.28
            mx0 = rx0 + (x0 - rx0) * 0.92 + (rx1 - rx0) * 0.05
            mx1 = rx1 - (rx1 - x1) * 0.92 - (rx1 - rx0) * 0.05
            mz0 = rz0 + (z0 - rz0) * 0.92 + (rz1 - rz0) * 0.05
            mz1 = rz1 - (rz1 - z1) * 0.92 - (rz1 - rz0) * 0.05
            b00 = np.array([rx0, yeave, rz0])
            b10 = np.array([rx1, yeave, rz0])
            b11 = np.array([rx1, yeave, rz1])
            b01 = np.array([rx0, yeave, rz1])
            m00 = np.array([mx0, ymid, mz0])
            m10 = np.array([mx1, ymid, mz0])
            m11 = np.array([mx1, ymid, mz1])
            m01 = np.array([mx0, ymid, mz1])
            self.add_quad(b01, b11, m11, m01, col_main)
            self.add_quad(b10, b00, m00, m10, col_main)
            self.add_quad(b11, b10, m10, m11, col_main * 0.96)
            self.add_quad(b00, b01, m01, m00, col_main * 0.96)
            c00, c10, c11, c01 = m00, m10, m11, m01
            top_col = col_top
        else:
            c00 = np.array([rx0, yeave, rz0])
            c10 = np.array([rx1, yeave, rz0])
            c11 = np.array([rx1, yeave, rz1])
            c01 = np.array([rx0, yeave, rz1])
            top_col = col_main

        if along_x:
            self.add_quad(c01, c11, r1, r0, top_col)
            self.add_quad(c10, c00, r0, r1, top_col)
            self.add_tri(c11, c10, r1, top_col * 0.94)
            self.add_tri(c00, c01, r0, top_col * 0.94)
        else:
            self.add_quad(c11, c10, r0, r1, top_col * 0.96)
            self.add_quad(c00, c01, r1, r0, top_col * 0.96)
            self.add_tri(c01, c11, r1, top_col)
            self.add_tri(c10, c00, r0, top_col)

    def add_bridge(
        self,
        cx: float,
        half_w: float,
        z0: float,
        z1: float,
        y_end: float,
        arch_rise: float,
        crown_thick: float,
        end_thick: float,
        segs: int,
    ) -> None:
        zs = np.linspace(z0, z1, segs + 1)
        top_ys = []
        bot_ys = []
        for i in range(segs + 1):
            t = i / segs
            s = math.sin(math.pi * t)
            ty = y_end + arch_rise * (s ** 0.85)
            thick = end_thick * (1.0 - s) + crown_thick * s
            by = max(0.0, ty - thick)
            top_ys.append(ty)
            bot_ys.append(by)
        x0, x1 = cx - half_w, cx + half_w
        for i in range(segs):
            za, zb = float(zs[i]), float(zs[i + 1])
            ta, tb = top_ys[i], top_ys[i + 1]
            ba, bb = bot_ys[i], bot_ys[i + 1]
            t00 = np.array([x0, ta, za])
            t10 = np.array([x1, ta, za])
            t11 = np.array([x1, tb, zb])
            t01 = np.array([x0, tb, zb])
            b00 = np.array([x0, ba, za])
            b10 = np.array([x1, ba, za])
            b11 = np.array([x1, bb, zb])
            b01 = np.array([x0, bb, zb])
            self.add_quad(t01, t11, t10, t00, BRIDGE_STONE)
            self.add_quad(b00, b10, b11, b01, BRIDGE_SOFFIT)
            self.add_quad(b11, b10, t10, t11, BRIDGE_STONE * 0.94)
            self.add_quad(b00, b01, t01, t00, BRIDGE_STONE * 0.94)
        self.add_quad(
            np.array([x1, bot_ys[0], z0]),
            np.array([x0, bot_ys[0], z0]),
            np.array([x0, top_ys[0], z0]),
            np.array([x1, top_ys[0], z0]),
            BRIDGE_STONE * 0.9,
        )
        self.add_quad(
            np.array([x0, bot_ys[-1], z1]),
            np.array([x1, bot_ys[-1], z1]),
            np.array([x1, top_ys[-1], z1]),
            np.array([x0, top_ys[-1], z1]),
            BRIDGE_STONE * 0.9,
        )

    def add_tree_tuft(self, cx: float, y0: float, cz: float, r: float, h: float, col: np.ndarray, sides: int) -> None:
        tr = r * 0.16
        self.add_box(cx - tr, y0, cz - tr, cx + tr, y0 + h * 0.30, cz + tr, TIMBER, TIMBER)
        for tier, (ty0, th, tr_f, shade_t) in enumerate((
            (y0 + h * 0.18, h * 0.52, r * 1.0, 0.95),
            (y0 + h * 0.46, h * 0.54, r * 0.72, 1.05),
        )):
            tip = np.array([cx, ty0 + th, cz])
            ring = []
            for i in range(sides):
                a = 2.0 * math.pi * (i + 0.5 * tier) / sides
                ring.append(np.array([cx + tr_f * math.cos(a), ty0 + th * 0.18, cz + tr_f * math.sin(a)]))
            for i in range(sides):
                p0 = ring[i]
                p1 = ring[(i + 1) % sides]
                shade = shade_t * (0.92 + 0.12 * (i % 2))
                self.add_tri(p1, p0, tip, col * shade)
            base_pt = np.array([cx, ty0, cz])
            for i in range(sides):
                p0 = ring[i]
                p1 = ring[(i + 1) % sides]
                self.add_tri(p0, p1, base_pt, col * 0.78)

    def tri_count(self) -> int:
        return len(self.indices) // 3

    def bounds(self) -> tuple[list[float], list[float]]:
        arr = np.array(self.verts, dtype=np.float64)
        return arr.min(axis=0).tolist(), arr.max(axis=0).tolist()


def add_windows(
    b: MeshBuilder,
    x0: float,
    x1: float,
    z_face: float,
    y0: float,
    y1: float,
    count: int,
    south: bool,
) -> None:
    span = x1 - x0
    step = span / (count + 1)
    hw = min(0.14, step * 0.24)
    dz = 0.025 if south else -0.025
    for i in range(1, count + 1):
        cx = x0 + step * i
        if south:
            b.add_box(cx - hw, y0, z_face, cx + hw, y1, z_face + dz, WINDOW_GLOW, TIMBER)
        else:
            b.add_box(cx - hw, y0, z_face + dz, cx + hw, y1, z_face, WINDOW_GLOW, TIMBER)


def add_main_house_roofs(b: MeshBuilder, z_south: float, detail: int) -> None:
    x, z = OBSERVATORY_CENTRE
    half = OBSERVATORY_HALF
    b.add_elven_roof(x + half, -1.65, 2.65, z_south, 2.22, 3.85, 0.25, ROOF_TILE, ROOF_RIDGE, True, detail == 0)
    for z0, z1 in ((-1.65, z - half), (z + half, z_south)):
        b.add_elven_roof(-1.15, z0, x + half, z1, 2.22, 2.72, 0.13, ROOF_TILE, ROOF_RIDGE, True, False)


def add_observatory(b: MeshBuilder, detail: int) -> None:
    plan = observatory_plan()
    centre_x, centre_z = OBSERVATORY_CENTRE
    half = OBSERVATORY_HALF
    cross = 2 * half / (plan["size"][0] * 16)
    rise = OBSERVATORY_Y_SCALE
    scale = np.array([cross, rise, cross])
    at = np.array([centre_x, OBSERVATORY_FLOOR, centre_z])
    wall_top = OBSERVATORY_FLOOR + plan["wall_top"] * rise
    b.add_box(centre_x - half, OBSERVATORY_FLOOR, centre_z - half,
              centre_x + half, wall_top, centre_z + half, WALL_CREAM, WALL_SHADE)
    if detail < 2:
        add_windows(b, centre_x - half, centre_x + half, centre_z + half, OBSERVATORY_FLOOR + 0.19, wall_top - 0.14, 3, True)
        add_windows(b, centre_x - half, centre_x + half, centre_z - half, OBSERVATORY_FLOOR + 0.19, wall_top - 0.14, 3, False)

    def colour(row: dict) -> np.ndarray:
        if row["material"] == "clear_glass":
            sector = int(row["key"].rsplit("-", 1)[1])
            return GLASS_PALETTE[sector % len(GLASS_PALETTE)]
        return srgb_hex(row.get("colour", "efe2c6"))

    def points_of(row: dict) -> np.ndarray:
        return (np.asarray(row["points"]) + np.asarray(row["origin"])) * scale + at

    def face(points: np.ndarray, indices: list[int], paint: np.ndarray) -> None:
        for i in range(1, len(indices) - 1):
            b.add_tri(points[indices[0]], points[indices[i]], points[indices[i + 1]], paint)

    def outer_face(points: np.ndarray, indices: list[int], paint: np.ndarray) -> None:
        polygon = points[indices]
        middle = polygon.mean(axis=0)
        outward = middle - np.array([centre_x, wall_top, centre_z])
        normal = np.cross(polygon[1] - polygon[0], polygon[2] - polygon[0])
        if float(np.dot(normal, outward)) < 0:
            indices = list(reversed(indices))
        face(points, indices, paint)

    rows = {row["key"]: row for row in plan["placements"]}
    if detail == 2:
        b.add_box(centre_x - half, wall_top, centre_z - half,
                  centre_x + half, wall_top + 0.42 * rise, centre_z + half, srgb_hex("efe2c6"), srgb_hex("c6eaca"))
    for key, row in rows.items():
        paint = colour(row)
        if row["shape"] == "box":
            if detail == 2 and not key.startswith("dome/finial"):
                continue
            if detail == 2 and key == "dome/finial-base":
                continue
            midpoint = np.asarray(row["origin"]) * scale + at
            radius = np.asarray(row["size"]) * scale * 0.5
            if key == "dome/finial-spire":
                radius[[0, 2]] = np.maximum(radius[[0, 2]], 0.025)
            lo, hi = midpoint - radius, midpoint + radius
            if detail == 2 and key == "dome/finial-spire":
                base = rows["dome/finial-base"]
                lo[1] = OBSERVATORY_FLOOR + (base["origin"][1] - base["size"][1] * 0.5) * rise
            b.add_box(lo[0], lo[1], lo[2], hi[0], hi[1], hi[2], paint)
            continue
        if detail == 2:
            if key.startswith(("infill/", "dome/ring-")):
                continue
            sector = int(key.rsplit("-", 1)[1])
            if sector % 2:
                continue
            if key.startswith(("dome/glass-", "dome/crown-", "drum/")):
                next_row = rows[key.rsplit("-", 1)[0] + f"-{sector + 1}"]
                p = points_of(row)
                q = points_of(next_row)
                merged = np.stack((p[0], q[1], q[2], p[3]))
                outer_face(merged, [0, 1, 2, 3], paint)
                continue
        points = points_of(row)
        if key.startswith("dome/rib-"):
            for start in (0, 2, 4, 6):
                midpoint = (points[start] + points[start + 1]) * 0.5
                relative = points[start:start + 2] - midpoint
                distance = float(np.linalg.norm(relative[0]))
                if distance > 0.0:
                    points[start:start + 2] = midpoint + relative * (max(distance, 0.016 if detail < 2 else 0.026) / distance)
        if detail == 0 and row["material"] != "clear_glass":
            for indices in row["faces"]:
                face(points, indices, paint)
        else:
            outer_face(points, row["faces"][0], paint)


def add_painted_arch(b: MeshBuilder, detail: int) -> None:
    centre, z = -2.0, 1.35
    spring, floor = 1.03, 0.52 if detail == 0 else 0.38
    inner, outer = 0.48, 0.58
    inner_rise, outer_rise = 0.43, 0.53
    z0, z1 = z - 0.075, z + 0.075
    for side in (-1, 1):
        x0, x1 = sorted((centre + side * inner, centre + side * outer))
        b.add_box(x0, floor, z0, x1, spring, z1, WALL_CREAM, STONE_PLINTH)
    count = (12, 6, 3)[detail]
    for i in range(count):
        a, c = math.pi * i / count, math.pi * (i + 1) / count
        def point(angle: float, radius: float, height: float, depth: float) -> np.ndarray:
            return np.array([centre + radius * math.cos(angle), spring + height * math.sin(angle), depth])
        a0, c0 = point(a, outer, outer_rise, z0), point(c, outer, outer_rise, z0)
        ai0, ci0 = point(a, inner, inner_rise, z0), point(c, inner, inner_rise, z0)
        a1, c1 = point(a, outer, outer_rise, z1), point(c, outer, outer_rise, z1)
        ai1, ci1 = point(a, inner, inner_rise, z1), point(c, inner, inner_rise, z1)
        paint = WALL_CREAM if i % 2 == 0 else srgb_hex("b8ad8c")
        b.add_quad(a1, c1, ci1, ai1, paint)
        b.add_quad(ai0, ci0, c0, a0, paint)
        b.add_quad(a0, c0, c1, a1, WALL_SHADE)
        b.add_quad(ai1, ci1, ci0, ai0, TIMBER)
    if detail < 2:
        b.add_box(centre - 0.12, spring + outer_rise - 0.08, z1, centre + 0.12, spring + outer_rise + 0.08, z1 + 0.018,
                  srgb_hex("cfd1cd"), srgb_hex("e0e0d9"))


def add_east_colonnade(b: MeshBuilder, detail: int) -> None:
    b.add_box(4.95, 0.44, -0.85, 5.30, 0.60, 0.65, STONE_PLINTH, BRIDGE_STONE)
    for z in (-0.75, -0.10, 0.55):
        if detail == 0:
            b.add_box(5.12, 0.60, z - 0.08, 5.28, 0.69, z + 0.08, WALL_SHADE, WALL_CREAM)
            b.add_box(5.155, 0.69, z - 0.045, 5.245, 1.59, z + 0.045, WALL_CREAM, WALL_CREAM)
            b.add_box(5.12, 1.59, z - 0.08, 5.28, 1.68, z + 0.08, WALL_SHADE, WALL_CREAM)
        else:
            b.add_box(5.14, 0.60, z - 0.06, 5.26, 1.68, z + 0.06, WALL_CREAM)
    b.add_box(5.1, 1.68, -0.85, 5.30, 1.84, 0.65, WALL_CREAM, TIMBER)


def build_lod0() -> MeshBuilder:
    b = MeshBuilder()

    b.add_box(-3.0, 0.0, -2.1, 5.3, 0.36, 2.0, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-2.9, 0.36, 1.72, -2.51, 0.56, 1.98, STONE_PLINTH, BRIDGE_STONE)
    b.add_box(-1.49, 0.36, 1.72, 5.2, 0.56, 1.98, STONE_PLINTH, BRIDGE_STONE)
    b.add_box(-2.6, 0.36, -1.9, 4.9, 0.44, 1.72, STONE_PLINTH, BRIDGE_STONE * 0.96)
    b.add_box(2.5, 0.36, 1.15, 5.1, 0.54, 1.72, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-2.85, 0.36, 0.95, -1.05, 0.52, 1.72, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-2.48, 0.36, 1.79, -1.52, 0.46, 1.85, STONE_PLINTH, BRIDGE_STONE)
    b.add_box(-2.48, 0.36, 1.72, -1.52, 0.49, 1.79, STONE_PLINTH, BRIDGE_STONE)
    b.add_box(-2.48, 0.52, 0.95, -1.52, 0.54, 1.72, STONE_PLINTH, BRIDGE_STONE)

    b.add_box(-1.15, 0.44, -1.65, 2.65, 2.25, 0.95, WALL_CREAM, WALL_SHADE)
    b.add_box(-1.22, 1.32, -1.70, 2.72, 1.44, 1.00, TIMBER, TIMBER)
    b.add_box(-1.22, 2.15, -1.70, 2.72, 2.27, 1.00, TIMBER, TIMBER)
    add_windows(b, -1.0, 2.5, 0.95, 0.68, 1.18, 5, True)
    add_windows(b, -1.0, 2.5, 0.95, 1.56, 2.04, 5, True)
    add_windows(b, -1.0, 2.5, -1.65, 1.56, 2.02, 4, False)

    b.add_box(-1.15, 0.44, 0.95, 2.65, 0.62, 1.68, STONE_PLINTH, BRIDGE_STONE)
    b.add_box(-1.15, 1.28, 0.95, 2.65, 1.42, 1.66, TIMBER, BRIDGE_STONE * 0.95)
    b.add_box(-1.15, 1.42, 1.56, 2.65, 1.62, 1.66, WALL_CREAM, TIMBER)
    for i in range(6):
        px = -1.05 + i * (3.60 / 5.0)
        b.add_box(px - 0.07, 0.62, 1.50, px + 0.07, 1.28, 1.64, WALL_CREAM, WALL_CREAM)
        b.add_box(px - 0.06, 1.42, 1.51, px + 0.06, 2.16, 1.63, WALL_CREAM, WALL_CREAM)
    add_main_house_roofs(b, 1.66, 0)
    add_observatory(b, 0)

    b.add_box(2.50, 0.44, -1.45, 5.00, 1.85, 1.10, WALL_CREAM * 0.98, WALL_SHADE)
    b.add_box(2.46, 1.18, -1.49, 5.04, 1.28, 1.14, TIMBER, TIMBER)
    add_windows(b, 2.65, 4.85, 1.10, 0.65, 1.06, 3, True)
    add_windows(b, 2.65, 4.85, 1.10, 1.38, 1.74, 3, True)
    add_east_colonnade(b, 0)
    b.add_elven_roof(2.50, -1.45, 5.26, 1.10, 1.82, 3.05, 0.34, ROOF_DARK, ROOF_TILE, False, True)

    b.add_box(-2.85, 0.44, -1.40, -1.05, 1.80, 0.92, WALL_CREAM * 0.98, WALL_SHADE)
    b.add_box(-2.89, 1.15, -1.44, -1.01, 1.25, 0.96, TIMBER, TIMBER)
    add_windows(b, -2.70, -1.20, 0.92, 0.65, 1.04, 2, True)
    add_windows(b, -2.70, -1.20, 0.92, 1.35, 1.70, 2, True)
    b.add_elven_roof(-2.85, -1.40, -1.05, 0.92, 1.78, 2.95, 0.34, ROOF_TILE * 0.96, ROOF_RIDGE, False, True)

    b.add_box(-0.70, 0.36, -3.35, 3.25, 1.15, -1.55, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-0.35, 1.15, -3.15, 2.15, 2.45, -1.65, WALL_CREAM, WALL_SHADE)
    add_windows(b, -0.20, 2.00, -1.65, 1.40, 1.95, 3, True)
    b.add_elven_roof(-0.35, -3.15, 2.15, -1.65, 2.42, 3.55, 0.32, ROOF_TILE, ROOF_RIDGE, True, True)
    b.add_box(2.25, 1.15, -2.95, 3.15, 2.05, -1.75, WALL_CREAM * 0.97, WALL_SHADE)
    b.add_elven_roof(2.25, -2.95, 3.15, -1.75, 2.02, 2.88, 0.24, ROOF_DARK, ROOF_TILE, True, False)

    b.add_bridge(-2.00, 0.44, 1.85, 11.55, 0.42, 1.25, 0.36, 0.92, 14)
    add_painted_arch(b, 0)

    for tx, ty, tz, r, h, c in (
        (-2.65, 0.44, -2.05, 0.48, 1.45, TREE_DARK),
        (-1.45, 0.85, -2.85, 0.55, 1.65, IVY_GREEN),
        (3.65, 0.85, -2.45, 0.52, 1.55, TREE_DARK),
        (4.65, 0.55, -2.05, 0.48, 1.35, IVY_GREEN),
        (4.55, 0.54, 1.45, 0.38, 0.95, GARDEN_GREEN),
        (-0.85, 0.85, -3.15, 0.45, 1.35, TREE_DARK),
    ):
        b.add_tree_tuft(tx, ty, tz, r, h, c, 6)

    return b


def build_lod1() -> MeshBuilder:
    b = MeshBuilder()
    b.add_box(-3.0, 0.0, -2.1, 5.3, 0.38, 2.0, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-1.15, 0.38, -1.65, 2.65, 2.25, 1.55, WALL_CREAM, WALL_SHADE)
    add_main_house_roofs(b, 1.55, 1)
    add_observatory(b, 1)
    b.add_box(2.50, 0.38, -1.45, 5.00, 1.85, 1.10, WALL_CREAM * 0.98, WALL_SHADE)
    add_east_colonnade(b, 1)
    b.add_elven_roof(2.50, -1.45, 5.15, 1.10, 1.82, 3.05, 0.32, ROOF_DARK, ROOF_TILE, False, False)
    b.add_box(-2.85, 0.38, -1.40, -1.05, 1.80, 0.92, WALL_CREAM * 0.98, WALL_SHADE)
    b.add_elven_roof(-2.85, -1.40, -1.05, 0.92, 1.78, 2.95, 0.32, ROOF_TILE * 0.96, ROOF_RIDGE, False, False)
    b.add_box(-0.70, 0.36, -3.35, 3.25, 1.15, -1.55, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-0.35, 1.15, -3.15, 2.15, 2.45, -1.65, WALL_CREAM, WALL_SHADE)
    b.add_elven_roof(-0.35, -3.15, 2.15, -1.65, 2.42, 3.55, 0.30, ROOF_TILE, ROOF_RIDGE, True, False)
    b.add_bridge(-2.00, 0.44, 1.85, 11.55, 0.42, 1.25, 0.36, 0.92, 8)
    add_painted_arch(b, 1)
    for tx, ty, tz, r, h, c in (
        (-2.65, 0.44, -2.05, 0.48, 1.45, TREE_DARK),
        (-1.45, 0.85, -2.85, 0.55, 1.65, IVY_GREEN),
        (3.65, 0.85, -2.45, 0.52, 1.55, TREE_DARK),
    ):
        b.add_tree_tuft(tx, ty, tz, r, h, c, 5)
    return b


def build_lod2() -> MeshBuilder:
    b = MeshBuilder()
    b.add_box(-3.0, 0.0, -2.1, 5.3, 0.38, 2.0, STONE_PLINTH, GARDEN_GREEN)
    b.add_box(-1.15, 0.38, -1.65, 2.65, 2.25, 1.55, WALL_CREAM, WALL_SHADE)
    add_main_house_roofs(b, 1.55, 2)
    add_observatory(b, 2)
    b.add_box(2.50, 0.38, -1.45, 5.15, 1.85, 1.10, WALL_CREAM, WALL_SHADE)
    b.add_elven_roof(2.50, -1.45, 5.15, 1.10, 1.82, 3.05, 0.30, ROOF_DARK, ROOF_TILE, False, False)
    b.add_box(-2.85, 0.38, -1.40, -1.05, 1.80, 0.92, WALL_CREAM, WALL_SHADE)
    b.add_elven_roof(-2.85, -1.40, -1.05, 0.92, 1.78, 2.95, 0.30, ROOF_TILE, ROOF_RIDGE, False, False)
    b.add_box(-0.35, 0.38, -3.15, 2.15, 2.45, -1.65, WALL_CREAM, ROOF_TILE)
    b.add_bridge(-2.00, 0.44, 1.85, 11.55, 0.42, 1.25, 0.36, 0.92, 5)
    add_painted_arch(b, 2)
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

    def pad4(b: bytes) -> bytes:
        rem = len(b) % 4
        return b if rem == 0 else b + b"\x00" * (4 - rem)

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
            "generator": "indemma-rivendell-small",
            "extras": {"rivendell_small_fingerprint": fingerprint},
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [
            {
                "name": "rivendell_small_vcol",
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
    return str(gltf.get("asset", {}).get("extras", {}).get("rivendell_small_fingerprint", ""))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "assets/house_parts/small_towns")
    ap.add_argument("--name", default="rivendell")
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
        print(f"OK: {p0} (+ LOD1/LOD2) matches current Rivendell inputs ({fp[:12]})")
        return 0

    b0, b1, b2 = build_lod0(), build_lod1(), build_lod2()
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
