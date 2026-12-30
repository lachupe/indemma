from __future__ import annotations

import argparse
import itertools
import math
import sys
from pathlib import Path

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import numpy as np

from bake.shared import grid  # noqa: E402
from tools.house_lab.rivendell_landmarks import (  # noqa: E402
    ROOT,
    STAND_TOO_WIDE,
    WatertightMesh,
    _effective_piece_cfg,
    exact_item_piece_scales,
    srgb_hex,
    write_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "tharbad_details"
GENERATOR = "tools/house_lab/tharbad_details.py"
ROOM_HALF = 8.0
INTO_ROOM = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
OUTWARD = {"north": (0.0, 0.0, -1.0), "east": (1.0, 0.0, 0.0), "south": (0.0, 0.0, 1.0), "west": (-1.0, 0.0, 0.0)}

STONE = srgb_hex("#76726c")
STONE_DARK = srgb_hex("#64605b")
STONE_LIGHT = srgb_hex("#86827a")
STONE_SOOT = srgb_hex("#4b4742")
TIMBER_DARK = srgb_hex("#3c3630")
TIMBER_CHAR = srgb_hex("#2d2722")
TIMBER_WORN = srgb_hex("#4a3e33")
GLASS_DARK = srgb_hex("#14181c")
GLASS_DEEP = srgb_hex("#0d1014")
MARBLE = srgb_hex("#cbc6bc")
MARBLE_SHADE = srgb_hex("#b8b3a8")
IRON = srgb_hex("#3a3431")
IRON_RUST = srgb_hex("#523c30")
BRONZE = srgb_hex("#7d613c")
BRONZE_DARK = srgb_hex("#5e482c")
RED_MARK = srgb_hex("#5e1d19")
RED_BRIGHT = srgb_hex("#782620")
RED_DEEP = srgb_hex("#451311")
MUD = srgb_hex("#3b3228")
MUD_DARK = srgb_hex("#2b241c")
CHALK = srgb_hex("#b9b3a6")
CHARCOAL = srgb_hex("#34302c")


def wall_anchor_world_aabbs(
    item: dict,
    dims: list[float],
    piece_bounds: dict[str, tuple[np.ndarray, np.ndarray]],
    rules_kinds: dict,
    imported_pieces: dict,
) -> list[tuple[str, np.ndarray, np.ndarray]]:
    scales = exact_item_piece_scales(item, rules_kinds, imported_pieces)
    child_boxes: list[tuple[str, np.ndarray, np.ndarray]] = []
    extent_lo: np.ndarray | None = None
    extent_hi: np.ndarray | None = None
    for index, name in enumerate(item["pieces"]):
        cfg = _effective_piece_cfg(item, index, rules_kinds)
        lo, hi = piece_bounds[name]
        scale = scales[index]
        stretch = float(cfg.get("stretch", 1.0))
        base = float(imported_pieces[name].get("base", 0.0))
        dx = float(cfg.get("dx", 0.0))
        dy = float(cfg.get("dy", 0.0))
        dz = float(cfg.get("dz", 0.0))
        piece_yaw = float(cfg.get("yaw", 0.0))
        pc, ps = math.cos(piece_yaw), math.sin(piece_yaw)
        corners = []
        for x in (float(lo[0]), float(hi[0])):
            for y in (float(lo[1]), float(hi[1])):
                for z in (float(lo[2]), float(hi[2])):
                    lx = x * scale * stretch
                    ly = y * scale - base * scale
                    lz = z * scale
                    corners.append((pc * lx + ps * lz + dx, ly + dy, -ps * lx + pc * lz + dz))
        arr = np.array(corners, dtype=np.float64)
        clo = arr.min(axis=0)
        chi = arr.max(axis=0)
        child_boxes.append((name, clo, chi))
        extent_lo = clo if extent_lo is None else np.minimum(extent_lo, clo)
        extent_hi = chi if extent_hi is None else np.maximum(extent_hi, chi)
    if extent_lo is None or extent_hi is None:
        return []
    extent_h = float(extent_hi[1] - extent_lo[1])
    if extent_h <= 0.0:
        return []
    holder_scale = float(item["height"]) / extent_h
    side = str(item["side"])
    ox, _oy, oz = OUTWARD[side]
    along = max(0.0, min(1.0, float(item["along"])))
    run = -ROOM_HALF + along * ROOM_HALF * 2.0
    if side in ("north", "south"):
        line_x, line_z = run, oz * ROOM_HALF
    else:
        line_x, line_z = ox * ROOM_HALF, run
    off = float(item["off"])
    pos_x = (line_x - ox * off) * float(dims[0])
    pos_y = float(item["up"])
    pos_z = (line_z - oz * off) * float(dims[1])
    yaw = math.radians(180.0 - (INTO_ROOM[side] + float(item.get("facing", 0.0))))
    c, s = math.cos(yaw), math.sin(yaw)
    shift_y = float(extent_lo[1])
    out: list[tuple[str, np.ndarray, np.ndarray]] = []
    for name, clo, chi in child_boxes:
        corners = []
        for x in (float(clo[0]), float(chi[0])):
            for y in (float(clo[1]), float(chi[1])):
                for z in (float(clo[2]), float(chi[2])):
                    rx = (c * x + s * z) * holder_scale
                    ry = (y - shift_y) * holder_scale
                    rz = (-s * x + c * z) * holder_scale
                    corners.append((pos_x + rx, pos_y + ry, pos_z + rz))
        arr = np.array(corners, dtype=np.float64)
        wmin = arr.min(axis=0)
        wmax = arr.max(axis=0)
        if float(wmax[0] - wmin[0]) < STAND_TOO_WIDE or float(wmax[2] - wmin[2]) < STAND_TOO_WIDE:
            out.append((name, wmin, wmax))
    return out


def _add_sloped_hood(
    mesh: WatertightMesh,
    x0: float,
    x1: float,
    y_bot: float,
    y_top: float,
    z_back: float,
    z_front_bot: float,
    z_front_top: float,
    col: np.ndarray,
) -> None:
    poly_zy = [
        (z_back, y_bot),
        (z_front_bot, y_bot),
        (z_front_top, y_top),
        (z_back, y_top),
    ]
    mesh.add_extruded_zy(poly_zy, x0, x1, col, col * 0.9)


def _add_canted_shutter(
    mesh: WatertightMesh,
    hinge_x: float,
    sign_x: float,
    y0: float,
    y1: float,
    z_hinge: float,
    width: float,
    thick: float,
    angle_deg: float,
) -> None:
    ang = math.radians(angle_deg)
    dx = math.cos(ang) * sign_x
    dz = math.sin(ang)
    nx = -math.sin(ang) * sign_x
    nz = math.cos(ang)
    ring = [
        (hinge_x, z_hinge),
        (hinge_x + dx * width, z_hinge + dz * width),
        (hinge_x + dx * width + nx * thick, z_hinge + dz * width + nz * thick),
        (hinge_x + nx * thick, z_hinge + nz * thick),
    ]
    mesh.add_prism(ring, y0, y1, TIMBER_DARK, TIMBER_CHAR, TIMBER_CHAR)
    band_h = 0.08
    for frac in (0.18, 0.50, 0.82):
        by = y0 + (y1 - y0) * frac
        b_ring = [
            (hinge_x + nx * thick, z_hinge + nz * thick),
            (hinge_x + dx * (width * 0.94) + nx * thick, z_hinge + dz * (width * 0.94) + nz * thick),
            (hinge_x + dx * (width * 0.94) + nx * (thick + 0.025), z_hinge + dz * (width * 0.94) + nz * (thick + 0.025)),
            (hinge_x + nx * (thick + 0.025), z_hinge + nz * (thick + 0.025)),
        ]
        mesh.add_prism(b_ring, by - band_h * 0.5, by + band_h * 0.5, IRON, IRON_RUST, IRON_RUST)


def _build_gloomy_window(
    z_back: float,
    z_face: float,
    half_w: float,
    total_h: float,
) -> WatertightMesh:
    mesh = WatertightMesh()
    sill_h = 0.16
    hood_y0 = total_h - 0.23
    jamb_w = 0.19
    inner_w = half_w - jamb_w
    z_recess = z_face - 0.10
    z_jamb_front = z_face + 0.04
    z_sill_front = z_face + 0.09
    z_hood_front_bot = z_face + 0.10
    z_hood_front_top = z_face + 0.02
    mesh.add_box(-half_w, 0.0, z_back, half_w, sill_h, z_sill_front, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    mesh.add_box(-half_w + 0.06, 0.02, z_back + 0.02, half_w - 0.06, sill_h - 0.04, z_sill_front + 0.02, STONE_SOOT)
    mesh.add_box(-half_w + 0.02, sill_h, z_back, -inner_w, hood_y0, z_jamb_front, STONE, STONE_LIGHT, STONE_DARK)
    mesh.add_box(inner_w, sill_h, z_back, half_w - 0.02, hood_y0, z_jamb_front, STONE, STONE_LIGHT, STONE_DARK)
    for row_idx in range(4):
        ry0 = sill_h + 0.12 + row_idx * ((hood_y0 - sill_h - 0.24) / 4.0)
        ry1 = ry0 + 0.22
        if row_idx % 2 == 0:
            mesh.add_box(-half_w, ry0, z_face - 0.06, -inner_w - 0.02, ry1, z_jamb_front + 0.02, STONE_LIGHT)
            mesh.add_box(inner_w + 0.02, ry0, z_face - 0.06, half_w, ry1, z_jamb_front + 0.02, STONE_LIGHT)
        else:
            mesh.add_box(-half_w + 0.01, ry0, z_face - 0.06, -inner_w - 0.05, ry1, z_jamb_front + 0.02, STONE_DARK)
            mesh.add_box(inner_w + 0.05, ry0, z_face - 0.06, half_w - 0.01, ry1, z_jamb_front + 0.02, STONE_DARK)
    mesh.add_box(-inner_w - 0.01, sill_h, z_back, inner_w + 0.01, hood_y0, z_recess, GLASS_DEEP)
    mesh.add_box(-inner_w, sill_h + 0.03, z_recess - 0.01, inner_w, hood_y0 - 0.03, z_recess + 0.02, GLASS_DARK)
    pane_mid_y = 0.5 * (sill_h + hood_y0) + 0.08
    mesh.add_box(-inner_w, sill_h, z_recess + 0.01, -inner_w + 0.07, hood_y0, z_face + 0.01, TIMBER_CHAR)
    mesh.add_box(inner_w - 0.07, sill_h, z_recess + 0.01, inner_w, hood_y0, z_face + 0.01, TIMBER_CHAR)
    mesh.add_box(-inner_w, hood_y0 - 0.08, z_recess + 0.01, inner_w, hood_y0, z_face + 0.01, TIMBER_CHAR)
    mesh.add_box(-inner_w, sill_h, z_recess + 0.01, inner_w, sill_h + 0.07, z_face + 0.01, TIMBER_CHAR)
    mesh.add_box(-0.045, sill_h + 0.04, z_recess + 0.01, 0.045, hood_y0 - 0.04, z_face + 0.02, TIMBER_DARK)
    mesh.add_box(-inner_w + 0.04, pane_mid_y - 0.035, z_recess + 0.01, inner_w - 0.04, pane_mid_y + 0.035, z_face + 0.02, TIMBER_DARK)
    for lx in (-inner_w * 0.5, inner_w * 0.5):
        mesh.add_box(lx - 0.018, sill_h + 0.06, z_recess + 0.015, lx + 0.018, hood_y0 - 0.06, z_recess + 0.04, TIMBER_CHAR)
    for frac in (0.28, 0.72):
        by = sill_h + (hood_y0 - sill_h) * frac
        mesh.add_box(-inner_w + 0.06, by - 0.018, z_recess + 0.015, inner_w - 0.06, by + 0.018, z_recess + 0.04, TIMBER_CHAR)
    _add_sloped_hood(mesh, -half_w - 0.04, half_w + 0.04, hood_y0, total_h, z_back, z_hood_front_bot, z_hood_front_top, STONE_DARK)
    mesh.add_box(-half_w - 0.01, hood_y0 - 0.05, z_face - 0.02, half_w + 0.01, hood_y0 + 0.02, z_hood_front_bot - 0.01, STONE_SOOT)
    shutter_w = 0.34
    _add_canted_shutter(mesh, -inner_w - 0.03, -1.0, sill_h + 0.02, hood_y0 - 0.02, z_jamb_front, shutter_w, 0.055, 22.0)
    _add_canted_shutter(mesh, inner_w + 0.03, 1.0, sill_h + 0.02, hood_y0 - 0.02, z_jamb_front, shutter_w, 0.055, 24.0)
    return mesh


def build_gloomy_window_lower() -> WatertightMesh:
    return _build_gloomy_window(z_back=-0.65, z_face=0.58, half_w=0.66, total_h=2.15)


def build_gloomy_window_upper() -> WatertightMesh:
    return _build_gloomy_window(z_back=-1.25, z_face=-0.82, half_w=0.63, total_h=2.25)


def build_alley_west_gate() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.68, 0.0, -0.25, 1.68, 0.12, 0.35, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    for sign in (-1.0, 1.0):
        px0, px1 = (sign * 1.68, sign * 2.28) if sign > 0 else (sign * 2.28, sign * 1.68)
        mesh.add_box(px0, 0.0, -1.35, px1, 0.42, 0.47, STONE_DARK, STONE_LIGHT, STONE_SOOT)
        mesh.add_box(px0, 0.42, -1.35, px1, 3.12, 0.45, STONE, STONE_LIGHT, STONE_DARK)
        mesh.add_box(px0, 3.12, -1.35, px1, 3.55, 0.45, STONE_DARK, STONE_LIGHT, STONE_SOOT)
        for row_idx in range(5):
            ry0 = 0.56 + row_idx * 0.50
            ry1 = ry0 + 0.30
            qx0, qx1 = (px0 - 0.02, px1 + 0.02) if row_idx % 2 == 0 else (px0 + 0.02, px1 - 0.02)
            mesh.add_box(qx0, ry0, 0.39, qx1, ry1, 0.48, STONE_LIGHT if row_idx % 2 == 0 else STONE_DARK)
    mesh.add_box(-2.35, 3.12, -0.30, 2.35, 3.55, 0.48, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    mesh.add_box(-2.35, 3.55, -0.30, 2.35, 3.75, 0.48, STONE_LIGHT, STONE_LIGHT, STONE_DARK)
    mesh.add_box(-1.65, 0.12, -0.12, 1.65, 3.12, 0.08, TIMBER_CHAR)
    plank_count = 10
    plank_w = 3.26 / plank_count
    for i in range(plank_count):
        x0 = -1.63 + i * plank_w + 0.008
        x1 = -1.63 + (i + 1) * plank_w - 0.008
        if abs(0.5 * (x0 + x1)) < 0.14:
            tone = TIMBER_CHAR
        elif i % 3 == 0:
            tone = TIMBER_WORN
        else:
            tone = TIMBER_DARK
        mesh.add_box(x0, 0.13, 0.06, x1, 3.10, 0.15, tone)
    mesh.add_box(-0.045, 0.12, 0.08, 0.045, 3.12, 0.175, TIMBER_CHAR)
    for hy in (0.58, 1.62, 2.66):
        mesh.add_box(-1.65, hy - 0.055, 0.14, -0.18, hy + 0.055, 0.19, IRON)
        mesh.add_box(0.18, hy - 0.055, 0.14, 1.65, hy + 0.055, 0.19, IRON)
        for sx in (-1.46, -1.06, -0.64, -0.28, 0.28, 0.64, 1.06, 1.46):
            mesh.add_box(sx - 0.025, hy - 0.025, 0.18, sx + 0.025, hy + 0.025, 0.21, IRON_RUST)
    mesh.add_box(-0.68, 1.38, 0.16, 0.68, 1.46, 0.22, IRON_RUST)
    mesh.add_box(-0.62, 1.31, 0.14, -0.52, 1.53, 0.21, IRON)
    mesh.add_box(0.52, 1.31, 0.14, 0.62, 1.53, 0.21, IRON)
    for side_x in (-0.88, 0.88):
        mesh.add_box(side_x - 0.28, 2.25, 0.08, side_x + 0.28, 2.85, 0.16, GLASS_DEEP)
        mesh.add_box(side_x - 0.30, 2.23, 0.14, side_x + 0.30, 2.28, 0.20, IRON)
        mesh.add_box(side_x - 0.30, 2.82, 0.14, side_x + 0.30, 2.87, 0.20, IRON)
        mesh.add_box(side_x - 0.30, 2.23, 0.14, side_x - 0.25, 2.87, 0.20, IRON)
        mesh.add_box(side_x + 0.25, 2.23, 0.14, side_x + 0.30, 2.87, 0.20, IRON)
        for bx in (-0.14, 0.0, 0.14):
            mesh.add_box(side_x + bx - 0.018, 2.26, 0.15, side_x + bx + 0.018, 2.84, 0.20, IRON_RUST)
        mesh.add_box(side_x - 0.26, 2.53, 0.15, side_x + 0.26, 2.57, 0.20, IRON)
    return mesh


def _add_relief_sword(
    mesh: WatertightMesh,
    cx: float,
    cy: float,
    cz: float,
    length: float,
    angle_rad: float,
) -> None:
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)

    def pt(u: float, v: float) -> tuple[float, float]:
        return (cx + ca * u - sa * v, cy + sa * u + ca * v)

    half_l = length * 0.5
    blade_w = 0.052
    blade = [
        pt(-blade_w, -half_l * 0.45),
        pt(blade_w, -half_l * 0.45),
        pt(blade_w * 0.72, half_l * 0.76),
        pt(0.0, half_l),
        pt(-blade_w * 0.72, half_l * 0.76),
    ]
    mesh.add_extruded_xy(blade, cz, cz + 0.055, IRON, IRON_RUST)
    fuller = [
        pt(-0.014, -half_l * 0.36),
        pt(0.014, -half_l * 0.36),
        pt(0.010, half_l * 0.66),
        pt(-0.010, half_l * 0.66),
    ]
    mesh.add_extruded_xy(fuller, cz + 0.04, cz + 0.068, STONE_LIGHT, IRON)
    guard = [
        pt(-0.22, -half_l * 0.52),
        pt(0.22, -half_l * 0.52),
        pt(0.20, -half_l * 0.42),
        pt(-0.20, -half_l * 0.42),
    ]
    mesh.add_extruded_xy(guard, cz, cz + 0.075, BRONZE, BRONZE_DARK)
    grip = [
        pt(-0.036, -half_l * 0.84),
        pt(0.036, -half_l * 0.84),
        pt(0.036, -half_l * 0.50),
        pt(-0.036, -half_l * 0.50),
    ]
    mesh.add_extruded_xy(grip, cz, cz + 0.06, TIMBER_CHAR, TIMBER_DARK)
    pommel = [pt(0.062 * math.cos(2.0 * math.pi * i / 8), -half_l * 0.90 + 0.062 * math.sin(2.0 * math.pi * i / 8)) for i in range(8)]
    mesh.add_extruded_xy(pommel, cz, cz + 0.08, BRONZE, BRONZE_DARK)


def _build_chief_arch_pier(sign: float) -> WatertightMesh:
    mesh = WatertightMesh()
    x0, x1 = (1.42, 2.55) if sign > 0 else (-2.55, -1.42)
    cx = 0.5 * (x0 + x1)
    mesh.add_box(x0 - 0.04, 0.0, -0.55, x1 + 0.04, 0.24, 0.58, MARBLE_SHADE, MARBLE, STONE_DARK)
    mesh.add_box(x0, 0.24, -0.55, x1, 0.52, 0.54, MARBLE, MARBLE, MARBLE_SHADE)
    mesh.add_box(x0 + 0.03, 0.52, -0.55, x1 - 0.03, 3.12, 0.44, MARBLE, MARBLE_SHADE, STONE_DARK)
    col_r = 0.26
    col_cz = 0.34
    ring_pts = [
        (cx + col_r * math.cos(2.0 * math.pi * i / 12), col_cz + col_r * 0.72 * math.sin(2.0 * math.pi * i / 12))
        for i in range(12)
    ]
    mesh.add_prism(ring_pts, 0.48, 3.16, MARBLE, MARBLE_SHADE, MARBLE_SHADE)
    for ang_deg in (-65.0, -32.0, 0.0, 32.0, 65.0):
        ang = math.radians(ang_deg)
        fx = cx + math.sin(ang) * (col_r - 0.015)
        fz = col_cz + math.cos(ang) * (col_r * 0.72 - 0.01)
        mesh.add_box(fx - 0.02, 0.62, fz - 0.025, fx + 0.02, 3.04, fz + 0.035, MARBLE_SHADE)
    cap_x0 = x0 - (0.03 if sign < 0 else 0.01)
    cap_x1 = x1 + (0.01 if sign < 0 else 0.03)
    top_x0 = x0 - (0.05 if sign < 0 else 0.02)
    top_x1 = x1 + (0.02 if sign < 0 else 0.05)
    mesh.add_box(cap_x0, 3.12, -0.55, cap_x1, 3.38, 0.56, MARBLE, MARBLE, MARBLE_SHADE)
    mesh.add_box(top_x0, 3.38, -0.55, top_x1, 3.65, 0.58, MARBLE_SHADE, MARBLE, MARBLE_SHADE)
    _add_relief_sword(mesh, cx, 1.84, 0.51, 1.85, 0.0)
    return mesh


def build_chief_arch_pier_west() -> WatertightMesh:
    return _build_chief_arch_pier(-1.0)


def build_chief_arch_pier_east() -> WatertightMesh:
    return _build_chief_arch_pier(1.0)


def build_chief_arch_crown() -> WatertightMesh:
    mesh = WatertightMesh()
    for sign in (-1.0, 1.0):
        sx0, sx1 = (1.42, 2.65) if sign > 0 else (-2.65, -1.42)
        mesh.add_box(sx0, 0.0, -0.55, sx1, 0.44, 0.50, MARBLE, MARBLE_SHADE, MARBLE_SHADE)
        mesh.add_box(sx0 - 0.05, 0.44, -0.55, sx1 + 0.05, 0.78, 0.52, MARBLE_SHADE, MARBLE, MARBLE_SHADE)
    mesh.add_box(-2.70, 0.54, -0.55, 2.70, 1.38, 0.48, MARBLE, MARBLE, MARBLE_SHADE)
    mesh.add_box(-2.75, 1.38, -0.55, 2.75, 1.72, 0.56, MARBLE_SHADE, MARBLE, MARBLE_SHADE)
    mesh.add_box(-2.62, 1.72, -0.50, 2.62, 2.03, 0.62, MARBLE, MARBLE, MARBLE_SHADE)
    n_vous = 11
    inner_r = 1.44
    outer_r = 1.98
    cy = 0.04
    for i in range(n_vous):
        a0 = math.pi * i / n_vous + 0.015
        a1 = math.pi * (i + 1) / n_vous - 0.015
        if i == n_vous // 2:
            r_out = outer_r + 0.14
            z_front = 0.50
            col = MARBLE
        else:
            r_out = outer_r
            z_front = 0.46
            col = MARBLE if i % 2 == 0 else MARBLE_SHADE
        poly_xy = [
            (inner_r * math.cos(a1), max(0.0, cy + 0.54 * inner_r * math.sin(a1))),
            (r_out * math.cos(a1), max(0.0, cy + 0.54 * r_out * math.sin(a1))),
            (r_out * math.cos(a0), max(0.0, cy + 0.54 * r_out * math.sin(a0))),
            (inner_r * math.cos(a0), max(0.0, cy + 0.54 * inner_r * math.sin(a0))),
        ]
        mesh.add_extruded_xy(poly_xy, -0.55, z_front, col, MARBLE_SHADE)
    _add_relief_sword(mesh, 0.0, 1.34, 0.54, 1.46, math.radians(58.0))
    _add_relief_sword(mesh, 0.0, 1.34, 0.55, 1.46, math.radians(-58.0))
    return mesh


def build_chief_bronze_sign() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.64, 0.0, -0.10, 0.64, 0.52, 0.08, BRONZE_DARK, BRONZE, BRONZE_DARK)
    mesh.add_box(-0.56, 0.08, 0.06, 0.56, 0.44, 0.12, BRONZE, BRONZE, BRONZE_DARK)
    mesh.add_box(-0.64, 0.44, 0.08, 0.64, 0.52, 0.15, BRONZE_DARK)
    mesh.add_box(-0.64, 0.0, 0.08, 0.64, 0.08, 0.15, BRONZE_DARK)
    mesh.add_box(-0.64, 0.08, 0.08, -0.56, 0.44, 0.15, BRONZE_DARK)
    mesh.add_box(0.56, 0.08, 0.08, 0.64, 0.44, 0.15, BRONZE_DARK)
    for rx in (-0.59, 0.59):
        for ry in (0.04, 0.48):
            mesh.add_box(rx - 0.025, ry - 0.025, 0.14, rx + 0.025, ry + 0.025, 0.175, IRON)
    diamond = [(-0.18, 0.26), (0.0, 0.09), (0.18, 0.26), (0.0, 0.43)]
    mesh.add_extruded_xy(diamond, 0.11, 0.16, BRONZE_DARK, BRONZE)
    inner = [(-0.10, 0.26), (0.0, 0.17), (0.10, 0.26), (0.0, 0.35)]
    mesh.add_extruded_xy(inner, 0.15, 0.19, IRON_RUST, IRON)
    for lx in (-0.42, 0.24):
        mesh.add_box(lx, 0.20, 0.11, lx + 0.18, 0.24, 0.145, BRONZE_DARK)
        mesh.add_box(lx, 0.29, 0.11, lx + 0.18, 0.33, 0.145, BRONZE_DARK)
    return mesh


def build_wall_iron_ring() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.12, 0.34, -0.60, 0.12, 0.62, -0.02, STONE_DARK, STONE, STONE_SOOT)
    mesh.add_box(-0.18, 0.28, -0.04, 0.18, 0.78, 0.03, IRON, IRON_RUST, IRON_RUST)
    for rx in (-0.12, 0.12):
        for ry in (0.34, 0.72):
            mesh.add_box(rx - 0.025, ry - 0.025, 0.02, rx + 0.025, ry + 0.025, 0.06, IRON_RUST)
    staple_pts = [
        np.array([0.0, 0.52, 0.0], dtype=np.float64),
        np.array([0.0, 0.52, 0.14], dtype=np.float64),
        np.array([0.0, 0.43, 0.16], dtype=np.float64),
        np.array([0.0, 0.38, 0.10], dtype=np.float64),
        np.array([0.0, 0.38, 0.0], dtype=np.float64),
    ]
    mesh.add_tube(staple_pts, [0.038] * len(staple_pts), 8, lambda _s, _i: IRON)
    major = 0.205
    ring_y = 0.241
    ring_z = 0.14
    n_seg = 16
    ring_pts = [
        np.array([major * math.cos(2.0 * math.pi * i / n_seg), ring_y + major * math.sin(2.0 * math.pi * i / n_seg), ring_z], dtype=np.float64)
        for i in range(n_seg + 1)
    ]
    mesh.add_tube(ring_pts, [0.036] * len(ring_pts), 8, lambda s, _i: IRON_RUST if s % 3 == 0 else IRON)
    return mesh


def _add_oriented_plank(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    length: float,
    width: float,
    thick: float,
    yaw_deg: float,
    col: np.ndarray,
) -> None:
    ang = math.radians(yaw_deg)
    ca, sa = math.cos(ang), math.sin(ang)
    hl, hw = length * 0.5, width * 0.5
    ring = [
        (cx + ca * u - sa * v, cz + sa * u + ca * v)
        for u, v in ((-hl, -hw), (hl, -hw), (hl, hw), (-hl, hw))
    ]
    mesh.add_prism(ring, y0, y0 + thick, col, col * 0.94, MUD_DARK)


def build_worm_eaten_planks() -> WatertightMesh:
    mesh = WatertightMesh()
    mud_ring = [
        (-1.26, -0.34), (-0.82, -0.50), (0.05, -0.48), (0.98, -0.52),
        (1.30, -0.22), (1.24, 0.32), (0.48, 0.50), (-0.42, 0.48), (-1.18, 0.36),
    ]
    mesh.add_prism(mud_ring, 0.0, 0.085, MUD, MUD_DARK, MUD_DARK)
    _add_oriented_plank(mesh, -0.18, -0.16, 0.075, 2.38, 0.28, 0.075, 4.0, TIMBER_WORN)
    _add_oriented_plank(mesh, 0.14, 0.14, 0.078, 2.16, 0.26, 0.072, -6.5, TIMBER_DARK)
    _add_oriented_plank(mesh, -0.32, 0.08, 0.14, 1.92, 0.25, 0.070, 9.0, TIMBER_CHAR)
    _add_oriented_plank(mesh, 0.36, -0.10, 0.145, 1.62, 0.24, 0.068, -11.0, TIMBER_WORN)
    for hx, hz, hy in ((-0.82, -0.15, 0.15), (-0.18, 0.10, 0.21), (0.58, -0.06, 0.215), (0.92, 0.14, 0.15)):
        mesh.add_box(hx - 0.06, hy - 0.03, hz - 0.05, hx + 0.06, hy + 0.02, hz + 0.05, MUD_DARK)
    leaning_poly = [(-0.28, 0.07), (-0.18, 0.07), (0.22, 0.42), (0.12, 0.42)]
    mesh.add_extruded_zy(leaning_poly, -0.78, -0.46, TIMBER_DARK, TIMBER_CHAR)
    leaning_b = [(-0.22, 0.07), (-0.12, 0.07), (0.28, 0.38), (0.18, 0.38)]
    mesh.add_extruded_zy(leaning_b, 0.24, 0.56, TIMBER_WORN, TIMBER_DARK)
    return mesh


def build_river_planks() -> WatertightMesh:
    mesh = WatertightMesh()
    timber = srgb_hex("#765336")
    dark = srgb_hex("#443124")
    foot = 6.25
    for side in (-1, 1):
        x = side * 0.62
        for z in (-3.05, 1.98):
            mesh.add_tube([np.array([x, level, z]) for level in (0.0, 1.66, foot - 0.44)], [0.17, 0.155, 0.14], 8,
                          lambda j, k: dark * (0.65 if j == 0 else 0.86 + 0.04 * (k % 3)))
            mesh.add_box(x - 0.165, foot - 0.69, z - 0.17, x + 0.165, foot - 0.53, z + 0.17, IRON_RUST)
        mesh.add_box(x - 0.09, foot - 0.32, -4.96, x + 0.09, foot - 0.076, 4.96, dark)
    for z in (-3.05, 1.98):
        mesh.add_box(-0.88, foot - 0.465, z - 0.12, 0.88, foot - 0.31, z + 0.12, timber)
        for side in (-1, 1):
            profile = [(z + side * u, foot - v) for u, v in ((0.06, 1.36), (1.13, 0.32), (0.91, 0.32), (0.06, 1.13))]
            for x in (0.62, -0.62):
                mesh.add_extruded_zy(profile, x - 0.09, x + 0.09, dark)
    for i in range(40):
        z = -4.875 + 0.25 * i
        yaw = 0.0 if i in (0, 39) else math.sin(1.81 * i) * 0.65
        length = 1.8 - 0.045 * (i % 3)
        tone = timber * (0.73 + 0.07 * (i * 3 % 7))
        y = foot + 0.013 + 0.002 * (i % 4)
        _add_oriented_plank(mesh, 0.0, z, foot - 0.084, length, 0.25 if i in (0, 39) else 0.228, y - foot + 0.084, yaw, tone)
        for x in (-0.62, 0.62):
            mesh.add_box(x - 0.014, y - 0.005, z - 0.014, x + 0.014, y + 0.005, z + 0.014, IRON)
    return mesh


def build_lane_front() -> WatertightMesh:
    mesh = WatertightMesh()
    roof = srgb_hex("#5c534c")
    for bay, start in enumerate((-7.45, 0.02)):
        end = start + 7.43
        top = 5.7 + 0.5 * bay
        face = 0.86 + 0.09 * bay
        mesh.add_box(-1.04, 0.0, start, face, 3.08, end, STONE_DARK if bay else STONE)
        mesh.add_box(-1.04, 3.06, start, 1.00, top, end, STONE_LIGHT if bay else STONE)
        mesh.add_box(-1.065, 0.02, start - 0.005, face + 0.06, 0.35, end + 0.005, STONE_SOOT)
        mesh.add_box(-1.055, 2.94, start - 0.01, 1.10, 3.15, end + 0.01, TIMBER_DARK)
        for k in range(5):
            z = start + 0.1 + 1.8 * k
            mesh.add_box(0.935, 3.13, z - 0.07, 1.055, top, z + 0.07, TIMBER_CHAR)
            mesh.add_box(face - 0.04, 2.64, z - 0.084, 1.06, 2.96, z + 0.084, TIMBER_DARK)
        for k in range(4):
            z = start + 1.0 + 1.8 * k
            mesh.add_box(0.99, 3.95, z - 0.37, 1.036, 5.05, z + 0.37, GLASS_DEEP)
            for rail in (-0.36, 0.0, 0.36):
                mesh.add_box(1.025, 3.92, z + rail - 0.03, 1.075, 5.09, z + rail + 0.03, TIMBER_WORN)
            for y in (3.91, 4.6, 5.03):
                mesh.add_box(1.015, y, z - 0.39, 1.10, y + 0.07, z + 0.39, TIMBER_CHAR)
            if (k + bay) % 2:
                mesh.add_box(face - 0.03, 1.38, z - 0.38, face + 0.02, 2.28, z + 0.38, GLASS_DARK)
                for slat in range(5):
                    a = z - 0.37 + slat * 0.15
                    mesh.add_box(face + 0.01, 1.39, a, face + 0.055, 2.26, a + 0.135, TIMBER_WORN * (0.85 + 0.04 * slat))
                mesh.add_box(face - 0.02, 1.28, z - 0.44, face + 0.12, 1.4, z + 0.44, STONE_LIGHT)
        mesh.add_extruded_xy([(-1.04, top - 0.02), (1.0, top - 0.02), (-1.04, top + 0.91)], start + 0.01, end - 0.01, STONE_DARK)
        for row in range(8):
            x = -1.12 + 0.29 * row
            y = top + 0.895 - 0.132 * row
            mesh.add_extruded_xy([(x, y), (x + 0.32, y - 0.15), (x + 0.32, y - 0.06), (x, y + 0.06)], start - 0.017, end + 0.017, roof * (1.0 - 0.06 * (row % 3)))
    arch = [(7.0 * math.cos(i * math.pi / 18), -2.62 + 2.24 * math.sin(i * math.pi / 18)) for i in range(19)]
    outline = [(-7.45, 0.01), (7.45, 0.01), (7.45, -grid.LEVEL_HEIGHT), (7, -grid.LEVEL_HEIGHT),
               *arch, (-7, -grid.LEVEL_HEIGHT), (-7.45, -grid.LEVEL_HEIGHT)]
    mesh.add_extruded_zy(outline, -1.04, 1.0, STONE_DARK, STONE_SOOT)
    for i, (start, end) in enumerate(itertools.pairwise(arch)):
        outer = [(z * 1.05, y + 0.24 * (1.0 - (z / 7.0) ** 2)) for z, y in (end, start)]
        mesh.add_extruded_zy([start, end, *outer], -1.09, 1.05, STONE * (0.83 + 0.06 * (i % 3)))
    mesh.verts = [(x, y + grid.LEVEL_HEIGHT, z) for x, y, z in mesh.verts]
    return mesh


def build_mud_tracks() -> WatertightMesh:
    mesh = WatertightMesh()
    prints = [
        (-0.34, 1.15, -8.0),
        (0.28, 0.68, 7.0),
        (-0.30, 0.20, -6.0),
        (0.32, -0.26, 9.0),
        (-0.26, -0.74, -5.0),
        (0.28, -1.20, 6.0),
    ]
    for cx, cz, yaw_deg in prints:
        ang = math.radians(yaw_deg)
        ca, sa = math.cos(ang), math.sin(ang)

        def rot(u: float, v: float, cx: float = cx, cz: float = cz, ca: float = ca, sa: float = sa) -> tuple[float, float]:
            return (cx + ca * u - sa * v, cz + sa * u + ca * v)

        ridge = [rot(u, v) for u, v in ((-0.21, -0.32), (0.21, -0.32), (0.24, 0.05), (0.17, 0.31), (-0.17, 0.31), (-0.24, 0.05))]
        mesh.add_prism(ridge, 0.0, 0.068, MUD, MUD_DARK, MUD_DARK)
        sole = [rot(u, v) for u, v in ((-0.12, -0.02), (0.12, -0.02), (0.14, 0.23), (-0.14, 0.23))]
        mesh.add_prism(sole, 0.060, 0.090, MUD_DARK, MUD_DARK, MUD_DARK)
        heel = [rot(u, v) for u, v in ((-0.10, -0.24), (0.10, -0.24), (0.10, -0.08), (-0.10, -0.08))]
        mesh.add_prism(heel, 0.060, 0.086, MUD_DARK, MUD_DARK, MUD_DARK)
    return mesh


def _add_angled_stroke(
    mesh: WatertightMesh,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    width: float,
    z0: float,
    z1: float,
    col: np.ndarray,
) -> None:
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    if length < 1e-5:
        return
    nx, ny = -dy / length * (width * 0.5), dx / length * (width * 0.5)
    poly = [(x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny), (x0 + nx, y0 + ny)]
    mesh.add_extruded_xy(poly, z0, z1, col, col * 0.88)


def build_wall_marks() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.40, 0.0, -1.62, 1.40, 1.55, -1.44, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    for row in range(3):
        by = 0.16 + row * 0.44
        mesh.add_box(-1.38, by, -1.46, 1.38, by + 0.36, -1.425, STONE if row % 2 == 0 else STONE_SOOT)
    for tx in (-1.08, -0.92, -0.76, -0.60):
        _add_angled_stroke(mesh, tx, 0.42, tx + 0.06, 0.96, 0.045, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, -1.14, 0.62, -0.52, 0.78, 0.042, -1.44, -1.388, CHARCOAL)
    _add_angled_stroke(mesh, -0.18, 0.72, 0.14, 1.18, 0.048, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, 0.14, 1.18, 0.46, 0.72, 0.048, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, -0.18, 0.72, 0.14, 0.34, 0.045, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, 0.14, 0.34, 0.46, 0.72, 0.045, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, -0.02, 0.72, 0.30, 0.72, 0.04, -1.44, -1.385, CHARCOAL)
    _add_angled_stroke(mesh, 0.68, 0.98, 1.18, 0.56, 0.046, -1.44, -1.39, CHALK)
    _add_angled_stroke(mesh, 0.68, 0.52, 1.16, 1.02, 0.046, -1.44, -1.39, CHARCOAL)
    _add_angled_stroke(mesh, 0.74, 0.28, 1.16, 0.30, 0.038, -1.44, -1.392, CHALK)
    return mesh


def build_red_wall_marks() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.30, 0.0, -0.14, 1.30, 1.50, 0.05, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    for idx, (x0, y0, x1, y1, w, col) in enumerate((
        (-1.05, 1.18, -0.58, 0.68, 0.085, RED_MARK),
        (-0.98, 0.62, -0.52, 1.16, 0.078, RED_BRIGHT),
        (-0.34, 1.24, -0.12, 0.58, 0.09, RED_DEEP),
        (-0.08, 1.18, 0.24, 0.62, 0.082, RED_MARK),
        (-0.26, 0.92, 0.22, 0.94, 0.068, RED_BRIGHT),
        (0.46, 1.12, 0.98, 0.88, 0.084, RED_MARK),
        (0.56, 0.76, 1.04, 0.56, 0.074, RED_DEEP),
    )):
        _add_angled_stroke(mesh, x0, y0, x1, y1, w, 0.03, 0.095 + (idx % 2) * 0.01, col)
    for dx, dy0, dy1 in (
        (-0.84, 0.16, 0.76),
        (-0.62, 0.24, 0.72),
        (-0.22, 0.12, 0.68),
        (0.10, 0.28, 0.74),
        (0.68, 0.18, 0.66),
        (0.92, 0.30, 0.62),
    ):
        _add_angled_stroke(mesh, dx, dy0, dx + 0.01, dy1, 0.042, 0.035, 0.088, RED_DEEP)
    return mesh


def build_wall_letters() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.20, 0.0, -0.65, 1.20, 1.15, 0.61, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    mesh.add_box(-1.14, 0.10, 0.58, 1.14, 1.04, 0.625, STONE)
    top_glyphs = (
        (-0.98, 0.62, -0.94, 0.92), (-0.98, 0.92, -0.82, 0.82), (-0.82, 0.82, -0.92, 0.70),
        (-0.70, 0.62, -0.62, 0.92), (-0.62, 0.92, -0.54, 0.62), (-0.68, 0.76, -0.56, 0.76),
        (-0.42, 0.92, -0.42, 0.62), (-0.42, 0.62, -0.28, 0.64),
        (-0.14, 0.62, -0.14, 0.92), (-0.14, 0.92, 0.02, 0.90), (-0.14, 0.77, -0.02, 0.77),
        (0.16, 0.62, 0.16, 0.92), (0.16, 0.78, 0.32, 0.92), (0.16, 0.76, 0.32, 0.62),
        (0.46, 0.92, 0.62, 0.92), (0.54, 0.92, 0.54, 0.62),
        (0.74, 0.62, 0.78, 0.92), (0.78, 0.92, 0.94, 0.62), (0.94, 0.62, 0.98, 0.92),
    )
    bot_glyphs = (
        (-0.88, 0.24, -0.88, 0.50), (-0.88, 0.50, -0.72, 0.42), (-0.88, 0.36, -0.72, 0.24),
        (-0.56, 0.24, -0.56, 0.50), (-0.56, 0.50, -0.40, 0.50), (-0.56, 0.37, -0.44, 0.37), (-0.56, 0.24, -0.40, 0.24),
        (-0.24, 0.50, -0.12, 0.24), (-0.12, 0.24, 0.00, 0.50),
        (0.18, 0.24, 0.18, 0.50), (0.18, 0.37, 0.34, 0.37), (0.34, 0.24, 0.34, 0.50),
        (0.52, 0.24, 0.66, 0.50), (0.52, 0.50, 0.66, 0.24),
        (0.80, 0.24, 0.94, 0.26), (0.80, 0.50, 0.94, 0.48), (0.80, 0.24, 0.80, 0.50),
    )
    for idx, (x0, y0, x1, y1) in enumerate(top_glyphs):
        _add_angled_stroke(mesh, x0, y0, x1, y1, 0.036, 0.61, 0.66, CHALK if idx % 3 != 2 else CHARCOAL)
    for idx, (x0, y0, x1, y1) in enumerate(bot_glyphs):
        _add_angled_stroke(mesh, x0, y0, x1, y1, 0.034, 0.61, 0.658, CHARCOAL if idx % 2 == 0 else CHALK)
    return mesh


SPECS: dict[int, list[tuple[str, str, str, object]]] = {
    1: [
        ("tharbad_gloomy_window_lower", "gloomy-window-lower.glb", "wall", build_gloomy_window_lower),
        ("tharbad_gloomy_window_upper", "gloomy-window-upper.glb", "wall", build_gloomy_window_upper),
    ],
    2: [
        ("tharbad_alley_west_gate", "alley-west-gate.glb", "wall", build_alley_west_gate),
    ],
    3: [
        ("tharbad_chief_arch_pier_west", "chief-arch-pier-west.glb", "post", build_chief_arch_pier_west),
        ("tharbad_chief_arch_pier_east", "chief-arch-pier-east.glb", "post", build_chief_arch_pier_east),
        ("tharbad_chief_arch_crown", "chief-arch-crown.glb", "arch", build_chief_arch_crown),
        ("tharbad_chief_bronze_sign", "chief-bronze-sign.glb", "wall", build_chief_bronze_sign),
        ("tharbad_wall_iron_ring", "wall-iron-ring.glb", "wall", build_wall_iron_ring),
        ("tharbad_worm_eaten_planks", "worm-eaten-planks.glb", "block", build_worm_eaten_planks),
        ("tharbad_mud_tracks", "mud-tracks.glb", "block", build_mud_tracks),
        ("tharbad_wall_marks", "wall-marks.glb", "wall", build_wall_marks),
        ("tharbad_red_wall_marks", "red-wall-marks.glb", "wall", build_red_wall_marks),
        ("tharbad_wall_letters", "wall-letters.glb", "wall", build_wall_letters),
    ],
    4: [
        ("tharbad_river_planks", "river-planks.glb", "block", build_river_planks),
        ("tharbad_lane_front", "lane-front.glb", "wall", build_lane_front),
    ],
}


def generate(out_dir: Path = OUT_DIR, batches: tuple[int, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = sorted(SPECS) if batches is None else sorted(batches)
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
    parser.add_argument("--batch", type=int, action="append", default=None)
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    for row in generate(args.out, batches):
        print(f"{row['key']} -> {row['file']} tris={row['triangles']} size={[round(b - a, 4) for a, b in zip(row['min'], row['max'], strict=True)]}")


if __name__ == "__main__":
    main()
