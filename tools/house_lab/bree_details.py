from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import (
    ROOT,
    STAND_TOO_WIDE,
    WatertightMesh,
    _effective_piece_cfg,
    exact_item_piece_scales,
    srgb_hex,
    write_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "bree_details"
GENERATOR = "tools/house_lab/bree_details.py"
ROOM_HALF = 8.0
INTO_ROOM = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
OUTWARD = {"north": (0.0, 0.0, -1.0), "east": (1.0, 0.0, 0.0), "south": (0.0, 0.0, 1.0), "west": (-1.0, 0.0, 0.0)}

OAK = srgb_hex("#5a412c")
OAK_DARK = srgb_hex("#3f2e20")
OAK_WORN = srgb_hex("#6d533c")
OAK_MOSS = srgb_hex("#474933")
STONE = srgb_hex("#77756d")
STONE_LIGHT = srgb_hex("#8d8b82")
STONE_DARK = srgb_hex("#5d5b54")
STONE_MOSS = srgb_hex("#595e4c")
SHINGLE = srgb_hex("#4a3f34")
IRON = srgb_hex("#33302e")
ROPE = srgb_hex("#877454")
MUD = srgb_hex("#46392c")
WOOD_CARVE = srgb_hex("#6a4b30")
WOOD_CARVE_LIGHT = srgb_hex("#815e3e")
LEAF_DARK = srgb_hex("#2d4224")
LEAF_MID = srgb_hex("#3e592f")
LEAF_LIGHT = srgb_hex("#536f3b")
BARK = srgb_hex("#4a3a2b")
BARK_DARK = srgb_hex("#362a1f")
STATUE_GREY = srgb_hex("#7f807b")
STATUE_LIGHT = srgb_hex("#9a9a94")
STATUE_DARK = srgb_hex("#5d5e59")
GRAVEL = srgb_hex("#9d9a92")
EARTH_DUG = srgb_hex("#554434")
LEATHER = srgb_hex("#4d2c1b")
FRESH_WOOD = srgb_hex("#b58a54")
SAWDUST = srgb_hex("#c7a261")
WATER_MILL = srgb_hex("#2d4a50")
PLAQUE_FACE = srgb_hex("#b79e79")
CHAR_TRACK = srgb_hex("#26201b")


def room_item_world_aabbs(
    item: dict,
    dims: list[float],
    piece_bounds: dict[str, tuple[np.ndarray, np.ndarray]],
    rules_kinds: dict,
    imported_pieces: dict,
    room_scale: float | None = None,
    holder_y: float = 0.0,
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
    effective_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1]))) if room_scale is None else float(room_scale)
    rendered_scale = holder_scale * effective_scale
    if item["anchor"] == "wall":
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
        pos_y = float(item["up"]) * effective_scale + float(holder_y)
        pos_z = (line_z - oz * off) * float(dims[1])
        yaw = math.radians(180.0 - (INTO_ROOM[side] + float(item.get("facing", 0.0))))
    else:
        pos_x = float(item["at"][0]) * float(dims[0])
        pos_y = float(holder_y)
        pos_z = -float(item["at"][1]) * float(dims[1])
        yaw = math.radians(180.0 - float(item.get("facing", 0.0)))
    c, s = math.cos(yaw), math.sin(yaw)
    shift_y = float(extent_lo[1])
    out: list[tuple[str, np.ndarray, np.ndarray]] = []
    for name, clo, chi in child_boxes:
        corners = []
        for x in (float(clo[0]), float(chi[0])):
            for y in (float(clo[1]), float(chi[1])):
                for z in (float(clo[2]), float(chi[2])):
                    rx = (c * x + s * z) * rendered_scale
                    ry = (y - shift_y) * rendered_scale
                    rz = (-s * x + c * z) * rendered_scale
                    corners.append((pos_x + rx, pos_y + ry, pos_z + rz))
        arr = np.array(corners, dtype=np.float64)
        wmin = arr.min(axis=0)
        wmax = arr.max(axis=0)
        if float(wmax[0] - wmin[0]) < STAND_TOO_WIDE or float(wmax[2] - wmin[2]) < STAND_TOO_WIDE:
            out.append((name, wmin, wmax))
    return out


def _add_angled_beam_xy(
    mesh: WatertightMesh,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    half_thick: float,
    z0: float,
    z1: float,
    col: np.ndarray,
    side_col: np.ndarray | None = None,
) -> None:
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    if length < 1e-5:
        return
    nx, ny = -dy / length * half_thick, dx / length * half_thick
    poly = [(x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny), (x0 + nx, y0 + ny)]
    mesh.add_extruded_xy(poly, z0, z1, col, col * 0.9 if side_col is None else side_col)


def _add_oriented_box(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    y1: float,
    length: float,
    width: float,
    yaw_deg: float,
    col: np.ndarray,
    top_col: np.ndarray | None = None,
    bot_col: np.ndarray | None = None,
) -> None:
    ang = math.radians(yaw_deg)
    ca, sa = math.cos(ang), math.sin(ang)
    hl, hw = length * 0.5, width * 0.5
    ring = [(cx + ca * u - sa * v, cz + sa * u + ca * v) for u, v in ((-hl, -hw), (hl, -hw), (hl, hw), (-hl, hw))]
    mesh.add_prism(ring, y0, y1, col, col * 0.96 if top_col is None else top_col, OAK_DARK if bot_col is None else bot_col)


def _add_strapped_band(
    mesh: WatertightMesh,
    x0: float,
    y0: float,
    z0: float,
    x1: float,
    y1: float,
    z1: float,
    stud_xs: tuple[float, ...],
) -> None:
    mesh.add_box(x0, y0, z0, x1, y1, z1, IRON)
    sy = 0.5 * (y0 + y1)
    for sx in stud_xs:
        mesh.add_box(sx - 0.025, sy - 0.025, z0 - 0.018, sx + 0.025, sy + 0.025, z0 + 0.01, IRON)
        mesh.add_box(sx - 0.025, sy - 0.025, z1 - 0.01, sx + 0.025, sy + 0.025, z1 + 0.018, IRON)


def _build_westhill_arch_pier(sign_local_x: float) -> WatertightMesh:
    mesh = WatertightMesh()
    cx = sign_local_x * 2.55
    mesh.add_box(cx - 0.47, 0.0, -0.55, cx + 0.47, 0.34, 0.55, STONE_DARK, STONE_MOSS, STONE_DARK)
    mesh.add_box(cx - 0.44, 0.34, -0.51, cx + 0.44, 0.48, 0.51, STONE, STONE_LIGHT, STONE_DARK)
    mesh.add_box(cx - 0.42, 0.48, -0.48, cx + 0.42, 0.56, 0.48, STONE_LIGHT, STONE_LIGHT, STONE_DARK)
    post_offsets = (-0.26, 0.26)
    for dx in post_offsets:
        px = cx + dx
        mesh.add_box(px - 0.13, 0.52, -0.16, px + 0.13, 3.28, 0.16, OAK, OAK_WORN, OAK_DARK)
        mesh.add_box(px - 0.145, 0.56, -0.175, px + 0.145, 0.68, 0.175, OAK_MOSS, OAK_DARK, OAK_DARK)
        _add_strapped_band(mesh, px - 0.15, 0.72, -0.18, px + 0.15, 0.80, 0.18, (px - 0.07, px + 0.07))
        _add_strapped_band(mesh, px - 0.15, 2.98, -0.18, px + 0.15, 3.06, 0.18, (px - 0.07, px + 0.07))
    for ry in (1.25, 2.35, 3.20):
        mesh.add_box(cx - 0.42, ry - 0.09, -0.22, cx + 0.42, ry + 0.09, 0.22, OAK_DARK, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, cx - 0.26, 1.30, cx + 0.26, 2.30, 0.075, -0.13, 0.13, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, cx + 0.26, 1.30, cx - 0.26, 2.30, 0.06, -0.09, 0.09, OAK_DARK)
    mesh.add_box(cx - 0.45, 3.25, -0.40, cx + 0.45, 3.44, 0.40, OAK, OAK_WORN, OAK_DARK)
    mesh.add_box(cx - 0.47, 3.44, -0.48, cx + 0.47, 3.60, 0.48, OAK_WORN, OAK_WORN, OAK_DARK)
    inward = -sign_local_x
    knee_x0 = cx + inward * 0.24
    knee_x1 = cx + inward * 0.42
    _add_angled_beam_xy(mesh, knee_x0, 2.96, knee_x1, 3.30, 0.065, -0.14, 0.14, OAK_DARK)
    return mesh


def build_westhill_arch_pier_west() -> WatertightMesh:
    return _build_westhill_arch_pier(1.0)


def build_westhill_arch_pier_east() -> WatertightMesh:
    return _build_westhill_arch_pier(-1.0)


def build_westhill_arch_beam() -> WatertightMesh:
    mesh = WatertightMesh()
    for sign in (-1.0, 1.0):
        px = sign * 2.55
        mesh.add_box(px - 0.43, 0.0, -0.43, px + 0.43, 0.26, 0.43, OAK_DARK, OAK_WORN, OAK_DARK)
        mesh.add_box(px - 0.455, 0.21, -0.455, px + 0.455, 0.29, 0.455, IRON)
        mesh.add_box(px - 0.24, 0.22, -0.32, px + 0.24, 0.72, 0.32, OAK, OAK_WORN, OAK_DARK)
    n_seg = 12
    span_x = 2.18
    arch_rise = 0.72
    outer_pts: list[tuple[float, float]] = []
    inner_pts: list[tuple[float, float]] = []
    trim_outer: list[tuple[float, float]] = []
    trim_inner: list[tuple[float, float]] = []
    for i in range(n_seg + 1):
        t = i / n_seg
        ang = math.pi * (1.0 - t)
        ca, sa = math.cos(ang), math.sin(ang)
        outer_pts.append((span_x * ca, arch_rise * sa + 0.24))
        inner_pts.append(((span_x - 0.24) * ca, max(0.0, (arch_rise - 0.22) * sa)))
        trim_outer.append(((span_x + 0.05) * ca, (arch_rise + 0.19) * sa + 0.26))
        trim_inner.append(((span_x - 0.06) * ca, (arch_rise + 0.05) * sa + 0.18))
    mesh.add_extruded_xy(outer_pts + list(reversed(inner_pts)), -0.28, 0.28, OAK, OAK_DARK)
    mesh.add_extruded_xy(trim_outer + list(reversed(trim_inner)), -0.32, 0.32, OAK_WORN, OAK_DARK)
    mesh.add_box(-3.16, 0.68, -0.34, 3.16, 1.02, 0.34, OAK_DARK, OAK_WORN, OAK_DARK)
    mesh.add_box(-3.26, 0.94, -0.42, 3.26, 1.12, 0.42, OAK_WORN, OAK_WORN, OAK_DARK)
    mesh.add_box(-0.16, 1.00, -0.22, 0.16, 1.56, 0.22, OAK, OAK_WORN, OAK_DARK)
    for sign in (-1.0, 1.0):
        _add_angled_beam_xy(mesh, sign * 0.08, 1.46, sign * 1.38, 1.04, 0.085, -0.17, 0.17, OAK, OAK_DARK)
        _add_angled_beam_xy(mesh, sign * 1.05, 1.04, sign * 2.15, 1.32, 0.075, -0.15, 0.15, OAK_WORN, OAK_DARK)
        mesh.add_box(sign * 1.48 - 0.12, 0.96, -0.20, sign * 1.48 + 0.12, 1.34, 0.20, OAK_DARK)
        mesh.add_box(sign * 2.86 - 0.12, 0.66, -0.38, sign * 2.86 + 0.12, 1.08, 0.38, IRON)
    for sign in (-1.0, 1.0):
        _add_angled_beam_xy(mesh, sign * 2.08, 0.08, sign * 2.16, 0.68, 0.10, -0.26, 0.26, OAK_DARK)
    gable_zy = [
        (-0.70, 1.28),
        (0.70, 1.28),
        (0.70, 1.39),
        (0.0, 1.78),
        (-0.70, 1.39),
    ]
    mesh.add_extruded_zy(gable_zy, -3.35, 3.35, SHINGLE, OAK_DARK)
    mesh.add_box(-3.34, 1.71, -0.12, 3.34, 1.80, 0.12, OAK_DARK, OAK_WORN, SHINGLE)
    for bx in (-3.38, 3.28):
        mesh.add_extruded_zy([(-0.72, 1.24), (0.0, 1.72), (0.72, 1.24), (0.72, 1.37), (0.0, 1.79), (-0.72, 1.37)], bx, bx + 0.10, OAK_WORN, OAK_DARK)
    mesh.add_box(-1.58, 0.72, -0.36, 1.58, 0.98, 0.36, OAK_WORN, OAK_DARK, OAK_DARK)
    return mesh


def _add_stone_wall_bay(
    mesh: WatertightMesh,
    x0: float,
    x1: float,
    height: float,
    half_z: float,
    courses: int,
    seed_shift: int,
) -> None:
    plinth_h = min(0.36, height * 0.35)
    mesh.add_box(x0, 0.0, -half_z - 0.06, x1, plinth_h, half_z + 0.06, STONE_DARK, STONE_MOSS, STONE_DARK)
    coping_h = 0.14
    body_h = height - coping_h
    mesh.add_box(x0, plinth_h, -half_z + 0.02, x1, body_h, half_z - 0.02, STONE, STONE_LIGHT, STONE_DARK)
    if courses > 0 and body_h > plinth_h + 0.10:
        band_h = (body_h - plinth_h) / courses
        for idx in range(courses):
            ry0 = plinth_h + idx * band_h + 0.02
            ry1 = min(body_h - 0.02, ry0 + band_h - 0.04)
            if ry1 <= ry0:
                continue
            tone = STONE_LIGHT if (idx + seed_shift) % 3 == 0 else (STONE_MOSS if (idx + seed_shift) % 4 == 1 else STONE_DARK)
            inset = 0.04 if (idx + seed_shift) % 2 == 0 else 0.09
            if x1 - x0 > inset * 2.0 + 0.08:
                mesh.add_box(x0 + inset, ry0, -half_z - 0.02, x1 - inset, ry1, half_z + 0.02, tone)
    mesh.add_box(x0 - 0.02, body_h, -half_z - 0.05, x1 + 0.02, height, half_z + 0.05, STONE_LIGHT, STONE_MOSS, STONE_DARK)


def build_stone_passage_east() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_stone_wall_bay(mesh, 0.20, 2.23, 3.45, 0.46, 6, 0)
    _add_stone_wall_bay(mesh, -1.45, 0.20, 3.15, 0.44, 5, 1)
    _add_stone_wall_bay(mesh, -2.23, -1.45, 3.25, 0.50, 6, 2)
    for idx in range(5):
        qy0 = 0.46 + idx * 0.50
        qy1 = qy0 + 0.30
        qx0 = -2.25 if idx % 2 == 0 else -2.22
        mesh.add_box(qx0, qy0, -0.55, -1.52 if idx % 2 == 0 else -1.66, qy1, 0.55, STONE_LIGHT if idx % 2 == 0 else STONE_DARK)
    return mesh


def build_stone_passage_west() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_stone_wall_bay(mesh, 1.45, 2.23, 2.25, 0.50, 4, 0)
    for idx in range(4):
        qy0 = 0.40 + idx * 0.42
        qy1 = qy0 + 0.24
        qx1 = 2.25 if idx % 2 == 0 else 2.22
        mesh.add_box(1.52 if idx % 2 == 0 else 1.66, qy0, -0.55, qx1, qy1, 0.55, STONE_LIGHT if idx % 2 == 0 else STONE_DARK)
    _add_stone_wall_bay(mesh, 0.25, 1.45, 1.72, 0.44, 3, 1)
    _add_stone_wall_bay(mesh, -0.95, 0.25, 1.30, 0.40, 2, 2)
    _add_stone_wall_bay(mesh, -2.23, -0.95, 0.96, 0.36, 2, 0)
    return mesh


def build_pond_pier() -> WatertightMesh:
    mesh = WatertightMesh()
    pile_xs = (-2.38, -1.24, -0.10, 1.04, 2.16)
    pile_zs = (-0.64, 0.64)
    bollard_tops = {
        (-2.38, -0.64): 1.08,
        (-2.38, 0.64): 0.96,
        (-0.10, -0.64): 0.98,
        (1.04, -0.64): 0.95,
    }
    for ix, px in enumerate(pile_xs):
        for iz, pz in enumerate(pile_zs):
            top = bollard_tops.get((px, pz), 0.40)
            tilt_x = ((ix + iz) % 3 - 1) * 0.025
            tilt_z = ((ix * 2 + iz) % 3 - 1) * 0.02
            w = 0.115
            mesh.add_box(px - w + tilt_x, 0.0, pz - w + tilt_z, px + w + tilt_x, min(0.24, top), pz + w + tilt_z, OAK_MOSS, OAK_DARK, MUD)
            if top > 0.24:
                mesh.add_box(px - w * 0.92, 0.22, pz - w * 0.92, px + w * 0.92, top, pz + w * 0.92, OAK_DARK if iz == 0 else OAK, OAK_WORN, OAK_MOSS)
            if top > 0.85:
                mesh.add_box(px - 0.125, top - 0.18, pz - 0.125, px + 0.125, top - 0.12, pz + 0.125, ROPE)
        mesh.add_box(px - 0.075, 0.20, -0.74, px + 0.075, 0.30, 0.74, OAK_DARK, OAK_MOSS, OAK_DARK)
    for sz in (-0.54, 0.54):
        mesh.add_box(-2.55, 0.28, sz - 0.07, 2.28, 0.37, sz + 0.07, OAK_DARK, OAK_WORN, OAK_MOSS)
    n_planks = 20
    x_start, x_end = -2.62, 2.22
    step = (x_end - x_start) / n_planks
    for i in range(n_planks):
        px = x_start + (i + 0.5) * step
        length = 1.48 + ((i * 5) % 4 - 1.5) * 0.04
        width = step - 0.044
        y0 = 0.354 + (i % 5) * 0.003
        y1 = 0.418 + ((i * 7) % 20) * 0.0014
        yaw = ((i * 7) % 5 - 2) * 0.5
        cz = ((i * 3) % 3 - 1) * 0.025
        tone = OAK_WORN if i % 4 == 0 else (OAK_MOSS if i % 5 == 2 else OAK)
        _add_oriented_box(mesh, px, cz, y0, y1, width, length, yaw, tone, OAK_WORN if i % 3 == 0 else tone, OAK_DARK)
    _add_oriented_box(mesh, -0.72, 0.12, 0.448, 0.482, 0.78, 0.24, 14.0, OAK_WORN, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, 2.18, 0.39, 2.68, 0.05, 0.05, -0.66, 0.66, OAK_WORN, OAK_DARK)
    mesh.add_box(2.50, 0.0, -0.72, 2.70, 0.12, 0.72, OAK_MOSS, MUD, MUD)
    mesh.add_box(-0.02, 0.82, -0.73, 1.08, 0.89, -0.59, OAK_WORN, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, -2.38, 0.94, -0.10, 0.88, 0.042, -0.68, -0.60, OAK_DARK, OAK_MOSS)
    return mesh


def build_wild_horse_statue() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.36, 0.0, -0.52, 0.36, 0.16, 0.52, OAK_DARK, OAK_MOSS, OAK_DARK)
    mesh.add_box(-0.32, 0.16, -0.46, 0.32, 0.62, 0.46, OAK, OAK_WORN, OAK_DARK)
    mesh.add_box(-0.35, 0.62, -0.49, 0.35, 0.72, 0.49, OAK_WORN, WOOD_CARVE, OAK_DARK)
    barrel_pts = [
        np.array([0.0, 1.48, -0.34], dtype=np.float64),
        np.array([0.0, 1.54, -0.12], dtype=np.float64),
        np.array([0.0, 1.58, 0.12], dtype=np.float64),
        np.array([0.0, 1.66, 0.30], dtype=np.float64),
    ]
    mesh.add_tube(barrel_pts, [0.22, 0.24, 0.23, 0.20], 10, lambda s, _i: WOOD_CARVE if s % 2 == 0 else WOOD_CARVE_LIGHT)
    for sx in (-0.14, 0.14):
        hind_pts = [
            np.array([sx, 0.70, -0.30], dtype=np.float64),
            np.array([sx, 1.00, -0.36], dtype=np.float64),
            np.array([sx, 1.28, -0.26], dtype=np.float64),
            np.array([sx * 0.9, 1.50, -0.24], dtype=np.float64),
        ]
        mesh.add_tube(hind_pts, [0.068, 0.062, 0.088, 0.12], 8, lambda _s, _i: WOOD_CARVE)
        mesh.add_box(sx - 0.07, 0.70, -0.37, sx + 0.07, 0.80, -0.22, OAK_DARK)
    front_l = [
        np.array([-0.14, 1.60, 0.26], dtype=np.float64),
        np.array([-0.16, 1.38, 0.42], dtype=np.float64),
        np.array([-0.16, 1.16, 0.50], dtype=np.float64),
        np.array([-0.16, 1.02, 0.44], dtype=np.float64),
    ]
    front_r = [
        np.array([0.14, 1.60, 0.26], dtype=np.float64),
        np.array([0.16, 1.26, 0.34], dtype=np.float64),
        np.array([0.16, 0.98, 0.46], dtype=np.float64),
        np.array([0.16, 0.88, 0.48], dtype=np.float64),
    ]
    mesh.add_tube(front_l, [0.10, 0.068, 0.056, 0.052], 8, lambda _s, _i: WOOD_CARVE_LIGHT)
    mesh.add_tube(front_r, [0.10, 0.068, 0.056, 0.052], 8, lambda _s, _i: WOOD_CARVE)
    mesh.add_box(-0.22, 0.96, 0.38, -0.10, 1.06, 0.51, OAK_DARK)
    mesh.add_box(0.10, 0.82, 0.42, 0.22, 0.92, 0.54, OAK_DARK)
    neck_pts = [
        np.array([0.0, 1.64, 0.24], dtype=np.float64),
        np.array([0.0, 1.94, 0.30], dtype=np.float64),
        np.array([0.0, 2.24, 0.32], dtype=np.float64),
        np.array([0.0, 2.38, 0.28], dtype=np.float64),
    ]
    mesh.add_tube(neck_pts, [0.19, 0.16, 0.13, 0.115], 10, lambda s, _i: WOOD_CARVE_LIGHT if s > 0 else WOOD_CARVE)
    head_pts = [
        np.array([0.0, 2.38, 0.22], dtype=np.float64),
        np.array([0.0, 2.34, 0.36], dtype=np.float64),
        np.array([0.0, 2.24, 0.48], dtype=np.float64),
        np.array([0.0, 2.18, 0.53], dtype=np.float64),
    ]
    mesh.add_tube(head_pts, [0.125, 0.11, 0.082, 0.062], 8, lambda _s, _i: WOOD_CARVE_LIGHT)
    for ex in (-0.065, 0.065):
        mesh.add_extruded_xy([(ex - 0.025, 2.40), (ex + 0.025, 2.40), (ex, 2.65)], 0.20, 0.26, OAK_WORN, WOOD_CARVE)
    mane_zy = [
        (0.08, 1.72),
        (0.24, 1.74),
        (0.28, 2.36),
        (0.14, 2.52),
        (0.06, 2.30),
        (0.02, 1.98),
    ]
    mesh.add_extruded_zy(mane_zy, -0.05, 0.05, OAK_DARK, OAK_WORN)
    tail_pts = [
        np.array([0.0, 1.50, -0.34], dtype=np.float64),
        np.array([0.0, 1.32, -0.46], dtype=np.float64),
        np.array([0.0, 1.00, -0.49], dtype=np.float64),
        np.array([0.0, 0.72, -0.43], dtype=np.float64),
    ]
    mesh.add_tube(tail_pts, [0.075, 0.095, 0.085, 0.062], 8, lambda _s, _i: OAK_DARK)
    return mesh


def build_lane_plank_border() -> WatertightMesh:
    mesh = WatertightMesh()
    for sz in (-2.25, -1.35, -0.45, 0.45, 1.35, 2.25):
        mesh.add_box(-0.24, 0.0, sz - 0.07, 0.24, 0.075, sz + 0.07, OAK_DARK, OAK_MOSS, OAK_DARK)
    for idx, px in enumerate((-0.175, 0.0, 0.175)):
        z_split = -0.55 if idx == 0 else (0.35 if idx == 1 else -0.15)
        y_top = 0.124 + (idx % 2) * 0.006
        tone_a = OAK_WORN if idx == 1 else OAK
        tone_b = OAK_MOSS if idx == 2 else WOOD_CARVE
        mesh.add_box(px - 0.072, 0.062, -2.50, px + 0.072, y_top, z_split - 0.014, tone_a, tone_b, OAK_DARK)
        mesh.add_box(px - 0.072, 0.062, z_split + 0.014, px + 0.072, y_top - 0.003, 2.50, tone_b, tone_a, OAK_DARK)
        for pz in (-2.25, -1.35, -0.45, 0.45, 1.35, 2.25):
            if abs(pz - z_split) > 0.09:
                mesh.add_box(px - 0.018, y_top - 0.01, pz - 0.018, px + 0.018, y_top + 0.005, pz + 0.018, OAK_DARK)
    return mesh


def build_road_oak_tree() -> WatertightMesh:
    mesh = WatertightMesh()
    collar = [(0.48 * math.cos(math.tau * i / 10), 0.48 * math.sin(math.tau * i / 10)) for i in range(10)]
    mesh.add_prism(collar, 0.0, 0.24, BARK_DARK, BARK, BARK_DARK)
    for i in range(6):
        ang = math.tau * i / 6.0 + 0.22
        ca, sa = math.cos(ang), math.sin(ang)
        root_pts = [
            np.array([ca * 0.20, 0.56, sa * 0.20], dtype=np.float64),
            np.array([ca * 0.46, 0.28, sa * 0.46], dtype=np.float64),
            np.array([ca * 0.68, 0.14, sa * 0.68], dtype=np.float64),
        ]
        mesh.add_tube(root_pts, [0.16, 0.14, 0.11], 7, lambda _s, _i: BARK_DARK)
    trunk_pts = [
        np.array([0.0, 0.08, 0.0], dtype=np.float64),
        np.array([0.04, 0.85, -0.02], dtype=np.float64),
        np.array([-0.03, 1.78, 0.04], dtype=np.float64),
        np.array([0.02, 2.75, -0.02], dtype=np.float64),
    ]
    mesh.add_tube(trunk_pts, [0.45, 0.40, 0.36, 0.33], 10, lambda s, _i: BARK if s % 2 == 0 else BARK_DARK)
    boughs = (
        (0.35, 0.92, 3.85, 0.20),
        (1.92, 0.86, 3.95, 0.18),
        (3.48, 0.90, 3.80, 0.19),
        (5.05, 0.84, 4.02, 0.18),
    )
    for ang, reach, top_y, rad in boughs:
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [
            np.array([ca * 0.12, 2.38, sa * 0.12], dtype=np.float64),
            np.array([ca * reach * 0.56, 3.05, sa * reach * 0.56], dtype=np.float64),
            np.array([ca * reach, top_y, sa * reach], dtype=np.float64),
        ]
        mesh.add_tube(pts, [rad, rad * 0.78, rad * 0.52], 7, lambda _s, _i: BARK)
    clusters = (
        ((0.0, 4.45, 0.0), 1.14, 1.05, 1.12, LEAF_MID, 0.15, 0.05),
        ((0.46, 3.95, 0.38), 0.78, 0.86, 0.76, LEAF_DARK, 0.42, -0.08),
        ((-0.48, 4.02, 0.34), 0.76, 0.84, 0.74, LEAF_DARK, -0.35, 0.06),
        ((-0.40, 4.08, -0.46), 0.78, 0.86, 0.76, LEAF_MID, 0.55, 0.07),
        ((0.44, 3.98, -0.44), 0.76, 0.84, 0.74, LEAF_DARK, -0.52, -0.06),
        ((0.28, 5.20, 0.24), 0.76, 0.84, 0.74, LEAF_LIGHT, 0.25, 0.08),
        ((-0.28, 5.18, -0.22), 0.74, 0.82, 0.72, LEAF_LIGHT, -0.30, -0.07),
        ((0.0, 5.56, 0.04), 0.66, 0.64, 0.64, LEAF_LIGHT, 0.62, 0.0),
    )
    for centre, rx, ry, rz, col, yaw, pitch in clusters:
        mesh.add_octa_cluster(np.array(centre, dtype=np.float64), rx, ry, rz, col, yaw=yaw, pitch=pitch)
    return mesh


def build_walking_stick_statue() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.39, 0.0, -0.39, 0.39, 0.18, 0.39, STATUE_DARK, STONE_MOSS, STATUE_DARK)
    mesh.add_box(-0.33, 0.18, -0.33, 0.33, 0.34, 0.33, STATUE_GREY, STATUE_LIGHT, STATUE_DARK)
    for bx in (-0.11, 0.11):
        mesh.add_box(bx - 0.065, 0.34, -0.09, bx + 0.065, 0.48, 0.14, STATUE_DARK)
    cloak_rings = [
        [
            np.array([0.24 * math.cos(math.tau * i / 10), 0.42, 0.20 * math.sin(math.tau * i / 10)], dtype=np.float64)
            for i in range(10)
        ],
        [
            np.array([0.21 * math.cos(math.tau * i / 10), 0.82, 0.18 * math.sin(math.tau * i / 10)], dtype=np.float64)
            for i in range(10)
        ],
        [
            np.array([0.24 * math.cos(math.tau * i / 10), 1.18, 0.19 * math.sin(math.tau * i / 10)], dtype=np.float64)
            for i in range(10)
        ],
        [
            np.array([0.14 * math.cos(math.tau * i / 10), 1.28, 0.13 * math.sin(math.tau * i / 10)], dtype=np.float64)
            for i in range(10)
        ],
    ]
    mesh.add_loft(cloak_rings, lambda r, _i: STATUE_GREY if r % 2 == 0 else STATUE_DARK)
    head_pts = [
        np.array([0.0, 1.25, 0.02], dtype=np.float64),
        np.array([0.0, 1.38, 0.03], dtype=np.float64),
        np.array([0.0, 1.50, 0.01], dtype=np.float64),
    ]
    mesh.add_tube(head_pts, [0.115, 0.11, 0.092], 10, lambda _s, _i: STATUE_LIGHT)
    beard = [(-0.075, 1.34), (0.075, 1.34), (0.045, 1.14), (0.0, 1.08), (-0.045, 1.14)]
    mesh.add_extruded_xy(beard, 0.08, 0.17, STATUE_LIGHT, STATUE_GREY)
    brim = [(0.19 * math.cos(math.tau * i / 10), 0.18 * math.sin(math.tau * i / 10)) for i in range(10)]
    mesh.add_prism(brim, 1.47, 1.52, STATUE_DARK, STATUE_GREY, STATUE_DARK)
    crown_pts = [
        np.array([0.0, 1.50, 0.0], dtype=np.float64),
        np.array([0.0, 1.60, -0.02], dtype=np.float64),
        np.array([0.0, 1.68, -0.05], dtype=np.float64),
    ]
    mesh.add_tube(crown_pts, [0.12, 0.095, 0.035], 10, lambda _s, _i: STATUE_GREY)
    arm_l = [
        np.array([-0.19, 1.14, 0.02], dtype=np.float64),
        np.array([-0.16, 1.00, 0.16], dtype=np.float64),
        np.array([0.14, 1.04, 0.24], dtype=np.float64),
    ]
    arm_r = [
        np.array([0.19, 1.14, 0.02], dtype=np.float64),
        np.array([0.23, 1.02, 0.15], dtype=np.float64),
        np.array([0.18, 1.08, 0.24], dtype=np.float64),
    ]
    mesh.add_tube(arm_l, [0.068, 0.058, 0.052], 7, lambda _s, _i: STATUE_GREY)
    mesh.add_tube(arm_r, [0.068, 0.058, 0.052], 7, lambda _s, _i: STATUE_LIGHT)
    stick_pts = [
        np.array([0.21, 0.34, 0.25], dtype=np.float64),
        np.array([0.20, 0.72, 0.24], dtype=np.float64),
        np.array([0.18, 1.12, 0.24], dtype=np.float64),
        np.array([0.17, 1.28, 0.25], dtype=np.float64),
    ]
    mesh.add_tube(stick_pts, [0.028, 0.032, 0.034, 0.042], 8, lambda _s, _i: STATUE_DARK)
    return mesh


def build_hitching_post() -> WatertightMesh:
    mesh = WatertightMesh()
    for idx, px in enumerate((-1.65, 0.0, 1.65)):
        top_y = 1.22 if idx == 1 else 1.18
        mound_ring = [
            (px + 0.36 * math.cos(math.tau * i / 8), 0.34 * math.sin(math.tau * i / 8))
            for i in range(8)
        ]
        mesh.add_prism(mound_ring, 0.0, 0.12 if idx == 1 else 0.10, EARTH_DUG, GRAVEL, EARTH_DUG)
        mesh.add_box(px - 0.10, 0.06, -0.10, px + 0.10, top_y - 0.06, 0.10, OAK, OAK_WORN, OAK_MOSS)
        mesh.add_box(px - 0.085, top_y - 0.06, -0.085, px + 0.085, top_y, 0.085, OAK_WORN, OAK_WORN, OAK_DARK)
        mesh.add_box(px - 0.11, top_y - 0.18, -0.11, px + 0.11, top_y - 0.11, 0.11, IRON)
        ring_pts = [
            np.array([px + 0.075 * math.cos(math.tau * i / 8), 0.78 + 0.075 * math.sin(math.tau * i / 8), 0.14], dtype=np.float64)
            for i in range(9)
        ]
        mesh.add_tube(ring_pts, [0.018] * len(ring_pts), 6, lambda _s, _i: IRON)
    mesh.add_box(-1.88, 0.92, -0.075, 1.88, 1.08, 0.075, OAK_WORN, OAK_WORN, OAK_DARK)
    mesh.add_box(-1.74, 0.46, -0.055, 1.74, 0.56, 0.055, OAK_DARK, OAK, OAK_DARK)
    for px in (-1.65, 0.0, 1.65):
        mesh.add_box(px - 0.115, 0.90, -0.095, px + 0.115, 1.10, 0.095, IRON)
    rope_a = [
        np.array([-1.65, 0.98, 0.10], dtype=np.float64),
        np.array([-1.25, 0.78, 0.16], dtype=np.float64),
        np.array([-0.82, 0.72, 0.18], dtype=np.float64),
        np.array([-0.38, 0.80, 0.15], dtype=np.float64),
        np.array([0.0, 0.98, 0.10], dtype=np.float64),
    ]
    rope_b = [
        np.array([0.0, 0.96, 0.10], dtype=np.float64),
        np.array([0.48, 0.74, 0.18], dtype=np.float64),
        np.array([0.92, 0.68, 0.20], dtype=np.float64),
        np.array([1.28, 0.76, 0.16], dtype=np.float64),
        np.array([1.65, 0.96, 0.10], dtype=np.float64),
    ]
    mesh.add_tube(rope_a, [0.022] * len(rope_a), 6, lambda _s, _i: ROPE)
    mesh.add_tube(rope_b, [0.022] * len(rope_b), 6, lambda _s, _i: ROPE)
    hoofs = (
        (-1.12, 0.56, 18.0),
        (-0.56, 0.78, -14.0),
        (0.42, 0.64, 22.0),
        (1.08, 0.82, -18.0),
        (-0.84, -0.62, 12.0),
        (0.76, -0.66, -10.0),
    )
    for hx, hz, yaw_deg in hoofs:
        _add_oriented_box(mesh, hx, hz, 0.0, 0.072, 0.20, 0.17, yaw_deg, EARTH_DUG, GRAVEL, EARTH_DUG)
    return mesh


def build_training_wooden_horse() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-0.24, 0.24):
        for sz in (-0.42, 0.42):
            leg_pts = [
                np.array([sx * 1.18, 0.04, sz * 1.18], dtype=np.float64),
                np.array([sx * 0.92, 0.42, sz * 0.96], dtype=np.float64),
                np.array([sx * 0.72, 0.74, sz * 0.80], dtype=np.float64),
            ]
            mesh.add_tube(leg_pts, [0.055, 0.052, 0.05], 6, lambda _s, _i: OAK_DARK)
            mesh.add_box(sx * 1.18 - 0.06, 0.0, sz * 1.18 - 0.06, sx * 1.18 + 0.06, 0.09, sz * 1.18 + 0.06, OAK_MOSS)
    for sz in (-0.46, 0.46):
        mesh.add_box(-0.28, 0.26, sz - 0.04, 0.28, 0.34, sz + 0.04, OAK)
    for sx in (-0.25, 0.25):
        mesh.add_box(sx - 0.04, 0.28, -0.44, sx + 0.04, 0.36, 0.44, OAK)
    barrel_pts = [
        np.array([0.0, 0.82, -0.54], dtype=np.float64),
        np.array([0.0, 0.83, -0.18], dtype=np.float64),
        np.array([0.0, 0.83, 0.18], dtype=np.float64),
        np.array([0.0, 0.85, 0.48], dtype=np.float64),
    ]
    mesh.add_tube(barrel_pts, [0.16, 0.175, 0.175, 0.16], 10, lambda s, _i: WOOD_CARVE if s % 2 == 0 else WOOD_CARVE_LIGHT)
    mesh.add_box(-0.21, 0.74, -0.22, 0.21, 1.015, 0.22, LEATHER, LEATHER, OAK_DARK)
    mesh.add_box(-0.18, 0.99, -0.24, 0.18, 1.04, -0.18, OAK_DARK)
    mesh.add_box(-0.17, 0.99, 0.18, 0.17, 1.05, 0.24, OAK_DARK)
    neck_pts = [
        np.array([0.0, 0.86, 0.42], dtype=np.float64),
        np.array([0.0, 1.02, 0.56], dtype=np.float64),
        np.array([0.0, 1.11, 0.64], dtype=np.float64),
    ]
    mesh.add_tube(neck_pts, [0.125, 0.10, 0.085], 8, lambda _s, _i: WOOD_CARVE_LIGHT)
    head_pts = [
        np.array([0.0, 1.10, 0.60], dtype=np.float64),
        np.array([0.0, 1.06, 0.76], dtype=np.float64),
        np.array([0.0, 0.99, 0.86], dtype=np.float64),
    ]
    mesh.add_tube(head_pts, [0.088, 0.072, 0.052], 8, lambda _s, _i: WOOD_CARVE)
    for ex in (-0.045, 0.045):
        mesh.add_extruded_xy([(ex - 0.018, 1.09), (ex + 0.018, 1.09), (ex, 1.18)], 0.59, 0.64, OAK_WORN)
    for sx in (-0.085, 0.085):
        rein = [
            np.array([sx, 1.00, 0.78], dtype=np.float64),
            np.array([sx * 1.6, 0.92, 0.48], dtype=np.float64),
            np.array([sx * 1.5, 1.02, 0.21], dtype=np.float64),
        ]
        mesh.add_tube(rein, [0.014, 0.014, 0.014], 6, lambda _s, _i: LEATHER)
    mane_pts = [
        np.array([0.0, 1.15, 0.60], dtype=np.float64),
        np.array([0.0, 1.06, 0.49], dtype=np.float64),
        np.array([0.0, 0.98, 0.36], dtype=np.float64),
    ]
    mesh.add_tube(mane_pts, [0.036, 0.04, 0.032], 6, lambda _s, _i: ROPE)
    tail_pts = [
        np.array([0.0, 0.82, -0.56], dtype=np.float64),
        np.array([0.0, 0.66, -0.70], dtype=np.float64),
        np.array([0.0, 0.44, -0.72], dtype=np.float64),
    ]
    mesh.add_tube(tail_pts, [0.04, 0.052, 0.036], 6, lambda _s, _i: ROPE)
    mesh.add_box(0.22, 0.0, -0.22, 0.44, 0.24, 0.22, OAK_WORN, FRESH_WOOD, OAK_DARK)
    return mesh


def build_climbing_wall() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.90, 0.0, -0.60, 1.90, 0.12, 0.17, OAK_DARK, EARTH_DUG, OAK_DARK)
    mesh.add_box(-1.86, 0.0, 0.17, 1.86, 0.10, 0.62, EARTH_DUG, SAWDUST, EARTH_DUG)
    for px in (-1.74, -0.58, 0.58, 1.74):
        mesh.add_box(px - 0.10, 0.06, -0.14, px + 0.10, 3.42, 0.04, OAK_DARK, OAK, OAK_DARK)
        butt_zy = [(-0.58, 0.09), (-0.42, 0.09), (-0.06, 2.38), (-0.18, 2.38)]
        mesh.add_extruded_zy(butt_zy, px - 0.075, px + 0.075, OAK, OAK_DARK)
    for ly in (0.72, 1.65, 2.58, 3.30):
        mesh.add_box(-1.81, ly - 0.07, -0.16, 1.81, ly + 0.07, 0.03, OAK_DARK)
    n_boards = 12
    board_w = 3.70 / n_boards
    for i in range(n_boards):
        x0 = -1.85 + i * board_w + 0.008
        x1 = -1.85 + (i + 1) * board_w - 0.008
        tone = OAK if i % 3 == 0 else (OAK_WORN if i % 3 == 1 else WOOD_CARVE)
        mesh.add_box(x0, 0.10, 0.02, x1, 3.38, 0.16, tone, OAK_WORN, OAK_DARK)
    mesh.add_box(-1.90, 3.34, -0.18, 1.90, 3.45, 0.24, OAK_DARK, OAK_WORN, OAK_DARK)
    spikes = (
        (-1.48, 0.56), (-0.82, 0.88), (-0.22, 0.58), (0.44, 0.84), (1.08, 0.54), (1.56, 0.92),
        (-1.32, 1.32), (-0.64, 1.58), (0.04, 1.28), (0.68, 1.62), (1.36, 1.34), (-1.58, 1.98),
        (-0.92, 2.26), (-0.18, 2.02), (0.52, 2.30), (1.18, 2.00), (-0.54, 2.86), (0.42, 2.94),
    )
    for sx, sy in spikes:
        mesh.add_box(sx - 0.07, sy - 0.024, 0.14, sx + 0.07, sy + 0.024, 0.34, IRON)
        mesh.add_box(sx - 0.095, sy - 0.042, 0.15, sx + 0.095, sy + 0.042, 0.19, IRON)
    return mesh


def build_animal_track_plaques() -> WatertightMesh:
    mesh = WatertightMesh()
    for ry in (0.34, 1.38):
        mesh.add_box(-2.20, ry - 0.07, -0.48, 2.20, ry + 0.07, -0.02, OAK_DARK, OAK, OAK_DARK)
    for idx, cx in enumerate((-1.48, 0.0, 1.48)):
        pw, ph = 0.63, 0.78
        y0, y1 = 0.0, 1.75
        cy = 0.88
        mesh.add_box(cx - pw + 0.04, y0 + 0.04, -0.06, cx + pw - 0.04, y1 - 0.04, 0.08, PLAQUE_FACE, OAK_WORN, OAK_DARK)
        mesh.add_box(cx - pw, y1 - 0.11, -0.04, cx + pw, y1, 0.14, OAK_DARK)
        mesh.add_box(cx - pw, y0, -0.04, cx + pw, y0 + 0.11, 0.14, OAK_DARK)
        mesh.add_box(cx - pw, y0 + 0.11, -0.04, cx - pw + 0.11, y1 - 0.11, 0.14, OAK_DARK)
        mesh.add_box(cx + pw - 0.11, y0 + 0.11, -0.04, cx + pw, y1 - 0.11, 0.14, OAK_DARK)
        if idx == 0:
            pad = [(cx + 0.24 * math.cos(math.tau * k / 8), cy - 0.16 + 0.18 * math.sin(math.tau * k / 8)) for k in range(8)]
            mesh.add_extruded_xy(pad, 0.07, 0.15, CHAR_TRACK)
            for dx, dy in ((-0.26, 0.14), (-0.13, 0.24), (0.0, 0.28), (0.13, 0.24), (0.26, 0.14)):
                toe = [(cx + dx + 0.055 * math.cos(math.tau * k / 6), cy + dy + 0.075 * math.sin(math.tau * k / 6)) for k in range(6)]
                mesh.add_extruded_xy(toe, 0.07, 0.155, CHAR_TRACK)
                mesh.add_extruded_xy([(cx + dx - 0.018, cy + dy + 0.07), (cx + dx + 0.018, cy + dy + 0.07), (cx + dx, cy + dy + 0.20)], 0.075, 0.16, CHAR_TRACK)
        elif idx == 1:
            pad = [(cx - 0.18, cy - 0.22), (cx + 0.18, cy - 0.22), (cx + 0.13, cy + 0.02), (cx, cy + 0.10), (cx - 0.13, cy + 0.02)]
            mesh.add_extruded_xy(pad, 0.07, 0.15, CHAR_TRACK)
            for dx, dy in ((-0.20, 0.16), (-0.07, 0.30), (0.07, 0.30), (0.20, 0.16)):
                toe = [(cx + dx + 0.062 * math.cos(math.tau * k / 6), cy + dy + 0.095 * math.sin(math.tau * k / 6)) for k in range(6)]
                mesh.add_extruded_xy(toe, 0.07, 0.155, CHAR_TRACK)
        else:
            for side in (-1.0, 1.0):
                hc = cx + side * 0.16
                left = [(hc - 0.02, cy - 0.24), (hc - 0.11, cy - 0.10), (hc - 0.09, cy + 0.16), (hc - 0.02, cy + 0.34)]
                right = [(hc + 0.02, cy - 0.24), (hc + 0.02, cy + 0.34), (hc + 0.09, cy + 0.16), (hc + 0.11, cy - 0.10)]
                mesh.add_extruded_xy(left, 0.07, 0.155, CHAR_TRACK)
                mesh.add_extruded_xy(right, 0.07, 0.155, CHAR_TRACK)
                mesh.add_box(hc - 0.08, cy - 0.42, 0.07, hc - 0.02, cy - 0.32, 0.15, CHAR_TRACK)
                mesh.add_box(hc + 0.02, cy - 0.42, 0.07, hc + 0.08, cy - 0.32, 0.15, CHAR_TRACK)
        _ = ph
    return mesh


def build_water_saw_frame() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(1.18, 0.0, -1.42, 2.70, 0.12, 1.42, STONE_DARK, STONE_MOSS, STONE_DARK)
    mesh.add_box(1.18, 0.12, -1.42, 2.70, 0.42, -1.04, STONE, STONE_LIGHT, STONE_DARK)
    mesh.add_box(1.18, 0.12, 1.04, 2.70, 0.42, 1.42, STONE, STONE_LIGHT, STONE_DARK)
    mesh.add_box(1.24, 0.12, -1.02, 2.64, 0.24, 1.02, WATER_MILL)
    wx, wy = 1.76, 1.20
    wheel_r = 0.88
    for rz in (-0.54, 0.54):
        rim_pts = [
            np.array([wx + wheel_r * math.cos(math.tau * i / 12), wy + wheel_r * math.sin(math.tau * i / 12), rz], dtype=np.float64)
            for i in range(13)
        ]
        mesh.add_tube(rim_pts, [0.055] * len(rim_pts), 6, lambda _s, _i: OAK_DARK)
    for k in range(10):
        ang = math.tau * k / 10.0
        ca, sa = math.cos(ang), math.sin(ang)
        mesh.add_tube(
            [np.array([wx, wy, -0.54], dtype=np.float64), np.array([wx + ca * wheel_r, wy + sa * wheel_r, -0.54], dtype=np.float64)],
            [0.04, 0.036],
            6,
            lambda _s, _i: OAK,
        )
        mesh.add_tube(
            [np.array([wx, wy, 0.54], dtype=np.float64), np.array([wx + ca * wheel_r, wy + sa * wheel_r, 0.54], dtype=np.float64)],
            [0.04, 0.036],
            6,
            lambda _s, _i: OAK,
        )
        p_in, p_out = wheel_r - 0.12, wheel_r + 0.08
        nx, ny = -sa * 0.03, ca * 0.03
        paddle_xy = [
            (wx + ca * p_in - nx, wy + sa * p_in - ny),
            (wx + ca * p_out - nx, wy + sa * p_out - ny),
            (wx + ca * p_out + nx, wy + sa * p_out + ny),
            (wx + ca * p_in + nx, wy + sa * p_in + ny),
        ]
        mesh.add_extruded_xy(paddle_xy, -0.62, 0.62, OAK_WORN if k % 2 == 0 else OAK_MOSS, OAK_DARK)
    mesh.add_tube([np.array([wx, wy, -1.32], dtype=np.float64), np.array([wx, wy, 1.32], dtype=np.float64)], [0.11, 0.11], 8, lambda _s, _i: OAK_DARK)
    for bz in (-1.22, 1.22):
        mesh.add_box(wx - 0.22, 0.36, bz - 0.16, wx + 0.22, 1.26, bz + 0.16, OAK_DARK)
        mesh.add_box(wx - 0.16, 1.12, bz - 0.18, wx + 0.16, 1.34, bz + 0.18, IRON)
    for gx in (-0.36, 0.96):
        for gz in (-1.04, 1.04):
            mesh.add_box(gx - 0.13, 0.0, gz - 0.13, gx + 0.13, 3.38, gz + 0.13, OAK_DARK, OAK, OAK_DARK)
    mesh.add_box(-0.52, 3.24, -1.24, 1.12, 3.55, 1.24, OAK, OAK_WORN, OAK_DARK)
    for gz in (-1.04, 1.04):
        _add_angled_beam_xy(mesh, -0.36, 2.38, 0.20, 3.28, 0.068, gz - 0.08, gz + 0.08, OAK_WORN)
        _add_angled_beam_xy(mesh, 0.96, 2.38, 0.40, 3.28, 0.068, gz - 0.08, gz + 0.08, OAK_WORN)
    _add_angled_beam_xy(mesh, wx, wy, 0.34, 2.48, 0.055, -1.15, -1.05, OAK_WORN)
    mesh.add_box(0.24, 2.40, -0.62, 0.44, 2.60, 0.62, OAK_DARK)
    mesh.add_box(0.24, 0.92, -0.62, 0.44, 1.08, 0.62, OAK_DARK)
    mesh.add_box(0.30, 0.95, -0.025, 0.38, 2.55, 0.025, IRON)
    for ty in range(10):
        yy = 1.02 + ty * 0.145
        mesh.add_box(0.22, yy, -0.032, 0.32, yy + 0.075, 0.032, IRON)
    sawdust_ring = [
        (0.34 + 0.56 * math.cos(math.tau * i / 8), 0.48 * math.sin(math.tau * i / 8))
        for i in range(8)
    ]
    mesh.add_prism(sawdust_ring, 0.0, 0.24, SAWDUST, SAWDUST, EARTH_DUG)
    for tx in (-2.55, -1.52, -0.48):
        for tz in (-0.54, 0.54):
            mesh.add_box(tx - 0.09, 0.0, tz - 0.09, tx + 0.09, 0.72, tz + 0.09, OAK_DARK)
        mesh.add_box(tx - 0.08, 0.68, -0.78, tx + 0.08, 0.84, 0.78, OAK)
    for rz in (-0.54, 0.54):
        mesh.add_box(-2.70, 0.78, rz - 0.07, 0.92, 0.90, rz + 0.07, OAK_WORN)
    log_pts = [np.array([-2.46, 1.12, 0.0], dtype=np.float64), np.array([0.62, 1.12, 0.0], dtype=np.float64)]
    mesh.add_tube(log_pts, [0.24, 0.24], 10, lambda _s, _i: BARK)
    mesh.add_box(0.56, 0.92, -0.20, 0.66, 1.32, 0.20, FRESH_WOOD)
    for i in range(3):
        py = 0.88 + i * 0.095
        mesh.add_box(-2.35, py, 0.56, -0.15, py + 0.068, 0.86, FRESH_WOOD if i % 2 == 0 else WOOD_CARVE_LIGHT)
    return mesh


def build_sawmill_log_bay() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-5.36, 3.62, -0.28, 5.36, 3.92, 0.28, OAK, OAK_WORN, OAK_DARK)
    for px in (-4.90, -2.45, 0.0, 2.45, 4.90):
        mesh.add_box(px - 0.34, 0.0, -0.34, px + 0.34, 0.16, 0.34, STONE_DARK, STONE, STONE_DARK)
        col_ring = [(px + 0.24 * math.cos(math.tau * i / 10), 0.24 * math.sin(math.tau * i / 10)) for i in range(10)]
        mesh.add_prism(col_ring, 0.14, 3.66, BARK, BARK_DARK, BARK_DARK)
        for sign in (-1.0, 1.0):
            if abs(px + sign * 0.62) <= 5.38:
                _add_angled_beam_xy(mesh, px + sign * 0.14, 2.94, px + sign * 0.62, 3.64, 0.072, -0.12, 0.12, OAK_DARK)
    mesh.add_box(-5.40, 3.92, -0.42, 5.40, 4.02, 0.42, OAK_DARK)
    return mesh


SPECS: dict[int, list[tuple[str, str, str, object]]] = {
    2: [
        ("bree_westhill_arch_pier_west", "westhill-arch-pier-west.glb", "post", build_westhill_arch_pier_west),
        ("bree_westhill_arch_pier_east", "westhill-arch-pier-east.glb", "post", build_westhill_arch_pier_east),
        ("bree_westhill_arch_beam", "westhill-arch-beam.glb", "arch", build_westhill_arch_beam),
        ("bree_stone_passage_east", "stone-passage-east.glb", "wall", build_stone_passage_east),
        ("bree_stone_passage_west", "stone-passage-west.glb", "wall", build_stone_passage_west),
        ("bree_pond_pier", "pond-pier.glb", "block", build_pond_pier),
    ],
    3: [
        ("bree_wild_horse_statue", "wild-horse-statue.glb", "post", build_wild_horse_statue),
        ("bree_lane_plank_border", "lane-plank-border.glb", "block", build_lane_plank_border),
        ("bree_road_oak_tree", "road-oak-tree.glb", "broadleaf", build_road_oak_tree),
        ("bree_walking_stick_statue", "walking-stick-statue.glb", "post", build_walking_stick_statue),
        ("bree_hitching_post", "hitching-post.glb", "fence", build_hitching_post),
    ],
    4: [
        ("bree_training_wooden_horse", "training-wooden-horse.glb", "bench", build_training_wooden_horse),
        ("bree_climbing_wall", "climbing-wall.glb", "wall", build_climbing_wall),
        ("bree_animal_track_plaques", "animal-track-plaques.glb", "wall", build_animal_track_plaques),
        ("bree_water_saw_frame", "water-saw-frame.glb", "block", build_water_saw_frame),
        ("bree_sawmill_log_bay", "sawmill-log-bay.glb", "post", build_sawmill_log_bay),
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
