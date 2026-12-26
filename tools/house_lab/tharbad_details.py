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
    room_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1])))
    rendered_scale = holder_scale * room_scale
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
    pos_y = float(item["up"]) * room_scale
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
    mesh.add_box(-1.55, 0.0, -0.25, 1.55, 0.12, 0.35, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    for sign in (-1.0, 1.0):
        px0, px1 = (sign * 1.55, sign * 2.15) if sign > 0 else (sign * 2.15, sign * 1.55)
        mesh.add_box(px0, 0.0, -1.35, px1, 0.42, 0.47, STONE_DARK, STONE_LIGHT, STONE_SOOT)
        mesh.add_box(px0, 0.42, -1.35, px1, 3.12, 0.45, STONE, STONE_LIGHT, STONE_DARK)
        mesh.add_box(px0, 3.12, -1.35, px1, 3.55, 0.45, STONE_DARK, STONE_LIGHT, STONE_SOOT)
        for row_idx in range(5):
            ry0 = 0.56 + row_idx * 0.50
            ry1 = ry0 + 0.30
            qx0, qx1 = (px0 - 0.02, px1 + 0.02) if row_idx % 2 == 0 else (px0 + 0.02, px1 - 0.02)
            mesh.add_box(qx0, ry0, 0.39, qx1, ry1, 0.48, STONE_LIGHT if row_idx % 2 == 0 else STONE_DARK)
    mesh.add_box(-2.22, 3.12, -0.30, 2.22, 3.55, 0.48, STONE_DARK, STONE_LIGHT, STONE_SOOT)
    mesh.add_box(-2.22, 3.55, -0.30, 2.22, 3.75, 0.48, STONE_LIGHT, STONE_LIGHT, STONE_DARK)
    mesh.add_box(-1.52, 0.12, -0.12, 1.52, 3.12, 0.08, TIMBER_CHAR)
    plank_count = 10
    plank_w = 3.00 / plank_count
    for i in range(plank_count):
        x0 = -1.50 + i * plank_w + 0.008
        x1 = -1.50 + (i + 1) * plank_w - 0.008
        if abs(0.5 * (x0 + x1)) < 0.14:
            tone = TIMBER_CHAR
        elif i % 3 == 0:
            tone = TIMBER_WORN
        else:
            tone = TIMBER_DARK
        mesh.add_box(x0, 0.13, 0.06, x1, 3.10, 0.15, tone)
    mesh.add_box(-0.045, 0.12, 0.08, 0.045, 3.12, 0.175, TIMBER_CHAR)
    for hy in (0.58, 1.62, 2.66):
        mesh.add_box(-1.52, hy - 0.055, 0.14, -0.18, hy + 0.055, 0.19, IRON)
        mesh.add_box(0.18, hy - 0.055, 0.14, 1.52, hy + 0.055, 0.19, IRON)
        for sx in (-1.34, -0.96, -0.58, -0.28, 0.28, 0.58, 0.96, 1.34):
            mesh.add_box(sx - 0.025, hy - 0.025, 0.18, sx + 0.025, hy + 0.025, 0.21, IRON_RUST)
    mesh.add_box(-0.68, 1.38, 0.16, 0.68, 1.46, 0.22, IRON_RUST)
    mesh.add_box(-0.62, 1.31, 0.14, -0.52, 1.53, 0.21, IRON)
    mesh.add_box(0.52, 1.31, 0.14, 0.62, 1.53, 0.21, IRON)
    for side_x in (-0.82, 0.82):
        mesh.add_box(side_x - 0.28, 2.25, 0.08, side_x + 0.28, 2.85, 0.16, GLASS_DEEP)
        mesh.add_box(side_x - 0.30, 2.23, 0.14, side_x + 0.30, 2.28, 0.20, IRON)
        mesh.add_box(side_x - 0.30, 2.82, 0.14, side_x + 0.30, 2.87, 0.20, IRON)
        mesh.add_box(side_x - 0.30, 2.23, 0.14, side_x - 0.25, 2.87, 0.20, IRON)
        mesh.add_box(side_x + 0.25, 2.23, 0.14, side_x + 0.30, 2.87, 0.20, IRON)
        for bx in (-0.14, 0.0, 0.14):
            mesh.add_box(side_x + bx - 0.018, 2.26, 0.15, side_x + bx + 0.018, 2.84, 0.20, IRON_RUST)
        mesh.add_box(side_x - 0.26, 2.53, 0.15, side_x + 0.26, 2.57, 0.20, IRON)
    return mesh


SPECS: dict[int, list[tuple[str, str, str, object]]] = {
    1: [
        ("tharbad_gloomy_window_lower", "gloomy-window-lower.glb", "wall", build_gloomy_window_lower),
        ("tharbad_gloomy_window_upper", "gloomy-window-upper.glb", "wall", build_gloomy_window_upper),
    ],
    2: [
        ("tharbad_alley_west_gate", "alley-west-gate.glb", "wall", build_alley_west_gate),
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
