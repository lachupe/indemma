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
        mesh.add_box(px - 0.13, 0.54, -0.16, px + 0.13, 3.28, 0.16, OAK, OAK_WORN, OAK_DARK)
        mesh.add_box(px - 0.145, 0.54, -0.175, px + 0.145, 0.66, 0.175, OAK_MOSS, OAK_DARK, OAK_DARK)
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
        mesh.add_box(px - 0.45, 0.0, -0.45, px + 0.45, 0.24, 0.45, OAK_DARK, OAK_WORN, OAK_DARK)
        mesh.add_box(px - 0.47, 0.18, -0.47, px + 0.47, 0.27, 0.47, IRON)
        mesh.add_box(px - 0.24, 0.24, -0.32, px + 0.24, 0.72, 0.32, OAK, OAK_WORN, OAK_DARK)
    n_seg = 12
    span_x = 2.18
    arch_rise = 0.72
    rib_half = 0.13
    pts: list[tuple[float, float]] = []
    for i in range(n_seg + 1):
        t = i / n_seg
        ang = math.pi * (1.0 - t)
        x = span_x * math.cos(ang)
        y = max(rib_half, arch_rise * math.sin(ang) + rib_half * 0.2)
        pts.append((x, y))
    for i in range(n_seg):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        _add_angled_beam_xy(mesh, x0, y0, x1, y1, rib_half, -0.28, 0.28, OAK, OAK_DARK)
        _add_angled_beam_xy(mesh, x0, y0 + 0.05, x1, y1 + 0.05, 0.055, -0.33, 0.33, OAK_WORN, OAK_DARK)
    mesh.add_box(-3.16, 0.68, -0.34, 3.16, 1.02, 0.34, OAK_DARK, OAK_WORN, OAK_DARK)
    mesh.add_box(-3.26, 0.94, -0.42, 3.26, 1.12, 0.42, OAK_WORN, OAK_WORN, OAK_DARK)
    mesh.add_box(-0.16, 1.00, -0.22, 0.16, 1.56, 0.22, OAK, OAK_WORN, OAK_DARK)
    for sign in (-1.0, 1.0):
        _add_angled_beam_xy(mesh, 0.0, 1.46, sign * 1.38, 1.04, 0.085, -0.17, 0.17, OAK, OAK_DARK)
        _add_angled_beam_xy(mesh, sign * 1.05, 1.04, sign * 2.15, 1.32, 0.075, -0.16, 0.16, OAK_WORN, OAK_DARK)
        mesh.add_box(sign * 1.48 - 0.12, 0.96, -0.20, sign * 1.48 + 0.12, 1.34, 0.20, OAK_DARK)
        mesh.add_box(sign * 2.86 - 0.12, 0.66, -0.38, sign * 2.86 + 0.12, 1.08, 0.38, IRON)
    for sign in (-1.0, 1.0):
        _add_angled_beam_xy(mesh, sign * 2.08, 0.08, sign * 2.16, 0.68, 0.10, -0.26, 0.26, OAK_DARK)
    gable_zy = [
        (-0.72, 1.28),
        (0.72, 1.28),
        (0.72, 1.39),
        (0.0, 1.80),
        (-0.72, 1.39),
    ]
    mesh.add_extruded_zy(gable_zy, -3.38, 3.38, SHINGLE, OAK_DARK)
    mesh.add_box(-3.36, 1.69, -0.12, 3.36, 1.80, 0.12, OAK_DARK, OAK_WORN, SHINGLE)
    for bx in (-3.38, 3.28):
        mesh.add_extruded_zy([(-0.72, 1.24), (0.0, 1.72), (0.72, 1.24), (0.72, 1.37), (0.0, 1.80), (-0.72, 1.37)], bx, bx + 0.10, OAK_WORN, OAK_DARK)
    mesh.add_box(-1.60, 0.72, -0.36, 1.60, 0.98, 0.36, OAK_WORN, OAK_DARK, OAK_DARK)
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
        (1.04, -0.64): 0.92,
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
        mesh.add_box(px - 0.09, 0.20, -0.74, px + 0.09, 0.30, 0.74, OAK_DARK, OAK_MOSS, OAK_DARK)
    for sz in (-0.54, 0.54):
        mesh.add_box(-2.55, 0.28, sz - 0.07, 2.28, 0.37, sz + 0.07, OAK_DARK, OAK_WORN, OAK_MOSS)
    n_planks = 20
    x_start, x_end = -2.62, 2.22
    step = (x_end - x_start) / n_planks
    for i in range(n_planks):
        px = x_start + (i + 0.5) * step
        length = 1.48 + ((i * 5) % 4 - 1.5) * 0.04
        width = step - 0.028
        y0 = 0.36 + (i % 3 - 1) * 0.008
        y1 = y0 + 0.068 + (i % 2) * 0.008
        yaw = ((i * 7) % 5 - 2) * 1.4
        cz = ((i * 3) % 3 - 1) * 0.025
        tone = OAK_WORN if i % 4 == 0 else (OAK_MOSS if i % 5 == 2 else OAK)
        _add_oriented_box(mesh, px, cz, y0, y1, width, length, yaw, tone, OAK_WORN if i % 3 == 0 else tone, OAK_DARK)
    _add_oriented_box(mesh, -0.72, 0.12, 0.425, 0.46, 0.78, 0.24, 14.0, OAK_WORN, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, 2.18, 0.39, 2.68, 0.05, 0.05, -0.66, 0.66, OAK_WORN, OAK_DARK)
    mesh.add_box(2.50, 0.0, -0.72, 2.70, 0.12, 0.72, OAK_MOSS, MUD, MUD)
    mesh.add_box(-0.18, 0.84, -0.74, 1.12, 0.92, -0.58, OAK_WORN, OAK_WORN, OAK_DARK)
    _add_angled_beam_xy(mesh, -2.38, 0.94, -0.10, 0.88, 0.042, -0.69, -0.60, OAK_DARK, OAK_MOSS)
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
