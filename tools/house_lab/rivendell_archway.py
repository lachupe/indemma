from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

DEFAULT_OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
PIER_WEST_NAME = "carved-archway-pier-west"
PIER_EAST_NAME = "carved-archway-pier-east"
SPAN_NAME = "carved-archway-span"

STONE_WHITE = srgb_hex("#f2ede0")
STONE_CARVED = srgb_hex("#f7f3ea")
STONE_WARM = srgb_hex("#e8dfc6")
STONE_SHADE = srgb_hex("#d8ceb4")
PATINA_ACCENT = srgb_hex("#4e6a5a")
VINE_STEM = srgb_hex("#3f5432")
LEAF_DARK = srgb_hex("#35502d")
LEAF_MID = srgb_hex("#4a6b3e")
LEAF_LIT = srgb_hex("#5c7c48")
LEAF_GOLD = srgb_hex("#c8974d")
BLOSSOM_CREAM = srgb_hex("#f4ece0")
BLOSSOM_BLUSH = srgb_hex("#e6c8c0")

HALF_SPAN = 3.50
PIER_OUTER_X = 4.74
MAX_X = 4.80
BASE_HALF_Z = 0.45
MAX_Z = 0.55
Z_SHIFT = 0.70
SPRING_Y = 3.62
SOFFIT_APEX_Y = 5.46
EXTRADOS_APEX_Y = 6.10
FINIAL_TOP_Y = 6.20


def _arch_point(side: float, t: float, half_span: float, y_spring: float, y_apex: float) -> tuple[float, float]:
    x = side * half_span * math.cos(0.5 * math.pi * t) ** 1.12
    y = y_spring + (y_apex - y_spring) * math.sin(0.5 * math.pi * t) ** 0.80
    return x, y


def _arch_chain(half_span: float, y_spring: float, y_apex: float, steps: int = 10) -> list[tuple[float, float]]:
    left = [_arch_point(-1.0, i / steps, half_span, y_spring, y_apex) for i in range(steps + 1)]
    right = [_arch_point(1.0, 1.0 - i / steps, half_span, y_spring, y_apex) for i in range(1, steps + 1)]
    return left + right


def _add_rosette(mesh: WatertightMesh, cx: float, cy: float, cz_face: float, out_sign: float, radius: float = 0.14) -> None:
    z0 = cz_face if out_sign > 0 else cz_face - 0.055
    z1 = cz_face + 0.055 if out_sign > 0 else cz_face
    for k in range(5):
        ang = 2.0 * math.pi * k / 5.0 + 0.3
        px = cx + math.cos(ang) * radius * 0.62
        py = cy + math.sin(ang) * radius * 0.62
        mesh.add_octa_cluster(np.array([px, py, 0.5 * (z0 + z1)]), radius * 0.42, radius * 0.42, 0.028, STONE_CARVED, pitch=0.15)
    mesh.add_octa_cluster(np.array([cx, cy, cz_face + out_sign * 0.042]), radius * 0.28, radius * 0.28, 0.028, STONE_WARM)


def _add_leaf_scroll(mesh: WatertightMesh, side: float, y0: float, y1: float, z_face: float, out_sign: float) -> None:
    x_mid = side * 4.16
    pts = []
    for i in range(7):
        t = i / 6.0
        px = x_mid + math.sin(t * math.pi * 2.0) * 0.22 * side
        py = y0 + (y1 - y0) * t
        pz = z_face + out_sign * 0.028
        pts.append(np.array([px, py, pz], dtype=np.float64))
    mesh.add_tube(pts, [0.024] * len(pts), 4, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
    for idx in (1, 3, 5):
        pt = pts[idx]
        tilt = 0.5 if idx % 2 == 1 else -0.5
        mesh.add_octa_cluster(
            pt + np.array([side * 0.09 * (1 if idx == 3 else -1), 0.02, out_sign * 0.015]),
            0.09,
            0.045,
            0.024,
            STONE_CARVED,
            yaw=tilt,
        )


def _add_pier(mesh: WatertightMesh, side: float) -> None:
    x_in = min(side * HALF_SPAN, side * PIER_OUTER_X)
    x_out = max(side * HALF_SPAN, side * PIER_OUTER_X)
    x_mid = 0.5 * (x_in + x_out)

    mesh.add_box(min(side * HALF_SPAN, side * MAX_X), 0.0, -BASE_HALF_Z, max(side * HALF_SPAN, side * MAX_X), 0.28, BASE_HALF_Z, STONE_SHADE, STONE_WARM)
    mesh.add_box(x_in, 0.28, -0.41, x_out, 0.52, 0.41, STONE_WARM, STONE_WHITE)
    mesh.add_box(x_in + 0.08, 0.52, -0.37, x_out - 0.08, 3.22, 0.37, STONE_WHITE, STONE_WARM)
    mesh.add_box(x_in, 3.22, -0.42, x_out, 3.42, 0.42, STONE_WARM, STONE_WHITE)
    mesh.add_box(min(side * HALF_SPAN, side * MAX_X), 3.42, -BASE_HALF_Z, max(side * HALF_SPAN, side * MAX_X), 3.62, BASE_HALF_Z, STONE_WHITE, STONE_CARVED)

    for col_x in (side * 3.62, side * 4.62):
        for col_z in (-0.32, 0.32):
            mesh.add_prism(regular_ring(col_x, col_z, 0.088, 6, math.pi / 6.0), 0.52, 3.16, STONE_WHITE, STONE_CARVED)
            mesh.add_prism(regular_ring(col_x, col_z, 0.115, 6, math.pi / 6.0), 3.16, 3.30, STONE_WARM, STONE_CARVED)
            mesh.add_prism(regular_ring(col_x, col_z, 0.13, 6, math.pi / 6.0), 3.30, 3.42, STONE_CARVED, STONE_WHITE)

    for z_sign in (-1.0, 1.0):
        z_face = z_sign * 0.37
        _add_leaf_scroll(mesh, side, 0.72, 2.95, z_face, z_sign)
        for ry in (1.05, 1.88, 2.72):
            _add_rosette(mesh, x_mid, ry, z_face, z_sign, radius=0.145)

    for jy in (1.15, 2.05, 2.90):
        jx = side * (HALF_SPAN + 0.05)
        mesh.add_octa_cluster(np.array([jx, jy, 0.0]), 0.04, 0.12, 0.11, STONE_CARVED)


def _add_arch_span(mesh: WatertightMesh) -> None:
    soffit = _arch_chain(HALF_SPAN, SPRING_Y, SOFFIT_APEX_Y, steps=10)
    extrados = _arch_chain(HALF_SPAN + 0.48, SPRING_Y, EXTRADOS_APEX_Y, steps=10)
    n = len(soffit)
    for k in range(n - 1):
        sx0, sy0 = soffit[k]
        sx1, sy1 = soffit[k + 1]
        ex0, ey0 = extrados[k]
        ex1, ey1 = extrados[k + 1]
        ring_poly = [(sx0, sy0), (sx1, sy1), (ex1, ey1), (ex0, ey0)]
        col = STONE_WHITE if k % 2 == 0 else STONE_WARM
        mesh.add_extruded_xy(ring_poly, -0.34, 0.34, col, STONE_SHADE)

    soffit_pts = [np.array([px, py, 0.0], dtype=np.float64) for px, py in soffit]
    mesh.add_tube(soffit_pts, [0.11] * len(soffit_pts), 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
    for z_rib in (-0.36, 0.36):
        rib_pts = [np.array([px, py, z_rib], dtype=np.float64) for px, py in soffit]
        mesh.add_tube(rib_pts, [0.068] * len(rib_pts), 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
        outer_pts = [np.array([px, py, z_rib], dtype=np.float64) for px, py in extrados]
        mesh.add_tube(outer_pts, [0.062] * len(outer_pts), 6, lambda _s, _i: STONE_WARM, up_hint=np.array([0.0, 0.0, 1.0]))

    for side in (-1.0, 1.0):
        px_out = side * PIER_OUTER_X
        mesh.add_box(min(side * 3.98, px_out), 3.62, -0.36, max(side * 3.98, px_out), 4.66, 0.36, STONE_WHITE, STONE_WARM)
        mesh.add_box(min(side * 3.90, side * MAX_X), 4.66, -0.42, max(side * 3.90, side * MAX_X), 4.82, 0.42, STONE_WARM, STONE_WHITE)
        for z_sign in (-1.0, 1.0):
            _add_rosette(mesh, side * 4.35, 4.18, z_sign * 0.36, z_sign, radius=0.14)
        for t in (0.28, 0.56):
            sx, sy = _arch_point(side, t, HALF_SPAN + 0.24, SPRING_Y, SOFFIT_APEX_Y + 0.30)
            strut_a = np.array([side * 4.50, 4.66, 0.0])
            strut_b = np.array([sx, sy, 0.0])
            mesh.add_tube([strut_a, 0.5 * (strut_a + strut_b) + np.array([0.0, 0.14, 0.0]), strut_b], [0.055, 0.048, 0.052], 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
        haunch_x, haunch_y = _arch_point(side, 0.42, HALF_SPAN + 0.48, SPRING_Y, EXTRADOS_APEX_Y)
        mesh.add_tube([np.array([side * 4.74, 4.82, 0.0]), np.array([haunch_x, haunch_y, 0.0])], [0.065, 0.058], 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))

    mesh.add_prism(regular_ring(0.0, 0.0, 0.11, 6), EXTRADOS_APEX_Y - 0.12, EXTRADOS_APEX_Y + 0.02, PATINA_ACCENT, STONE_CARVED)
    finial_rings = [
        [np.array([r * math.cos(2.0 * math.pi * k / 6), y, r * math.sin(2.0 * math.pi * k / 6)]) for k in range(6)]
        for r, y in ((0.085, EXTRADOS_APEX_Y + 0.01), (0.045, EXTRADOS_APEX_Y + 0.06), (0.008, FINIAL_TOP_Y))
    ]
    mesh.add_loft(finial_rings, lambda _s, _i: STONE_CARVED)


def _add_pier_vines(mesh: WatertightMesh, side: float) -> None:
    leaf_cols = (LEAF_DARK, LEAF_MID, LEAF_LIT, LEAF_GOLD)
    stem_pts: list[np.ndarray] = []
    stem_r: list[float] = []
    for i in range(13):
        t = i / 12.0
        y = 0.25 + 3.25 * t
        ang = t * math.pi * 2.4 + (0.0 if side > 0 else math.pi * 0.6)
        x = side * (4.16 + 0.44 * math.cos(ang))
        z = 0.46 * math.sin(ang)
        if y < 3.60 and abs(x) < 3.55:
            x = side * 3.55
        z = max(-0.46, min(0.46, z))
        stem_pts.append(np.array([x, y, z], dtype=np.float64))
        stem_r.append(0.036 * (1.0 - 0.35 * t))
    mesh.add_tube(stem_pts, stem_r, 5, lambda _s, _i: VINE_STEM, up_hint=np.array([0.0, 1.0, 0.0]))

    for idx in range(1, 13):
        pt = stem_pts[idx]
        col = leaf_cols[(idx + (1 if side > 0 else 0)) % len(leaf_cols)] if idx % 5 == 0 else leaf_cols[idx % 3]
        rx, ry, rz = 0.14, 0.085, 0.075
        reach_z = max(rx, rz) + 0.005
        cx = pt[0]
        cy = min(SPRING_Y - ry, pt[1] + 0.05)
        cz = max(-(MAX_Z - reach_z), min(MAX_Z - reach_z, pt[2] + (0.04 if pt[2] >= 0 else -0.04)))
        if abs(cx) - rx < 3.44:
            cx = side * (3.44 + rx)
        if abs(cx) + rx > MAX_X:
            cx = side * (MAX_X - rx)
        mesh.add_octa_cluster(np.array([cx, cy, cz]), rx, ry, rz, col, yaw=idx * 0.9 * side, pitch=0.25)
        if idx in (3, 7, 11):
            bcol = BLOSSOM_CREAM if idx % 2 == 1 else BLOSSOM_BLUSH
            bx = cx + side * 0.06
            if abs(bx) + 0.055 > MAX_X:
                bx = side * (MAX_X - 0.055)
            bz = max(-(MAX_Z - 0.065), min(MAX_Z - 0.065, cz + (0.04 if cz >= 0 else -0.04)))
            mesh.add_octa_cluster(np.array([bx, min(SPRING_Y - 0.055, cy + 0.06), bz]), 0.055, 0.055, 0.055, bcol, yaw=idx * 0.5)


def _add_haunch_vines(mesh: WatertightMesh, side: float) -> None:
    leaf_cols = (LEAF_DARK, LEAF_MID, LEAF_LIT, LEAF_GOLD)
    haunch_pts = []
    haunch_r = []
    for i in range(9):
        t = i / 8.0 * 0.72
        ax, ay = _arch_point(side, t, HALF_SPAN + 0.48, SPRING_Y, EXTRADOS_APEX_Y)
        az = 0.40 * math.sin(i * 0.9 + (0.0 if side > 0 else 1.2))
        haunch_pts.append(np.array([ax, ay + 0.04, az], dtype=np.float64))
        haunch_r.append(0.028 * (1.0 - 0.4 * (i / 8.0)))
    mesh.add_tube(haunch_pts, haunch_r, 5, lambda _s, _i: VINE_STEM, up_hint=np.array([0.0, 0.0, 1.0]))
    for idx in (1, 3, 5, 7):
        pt = haunch_pts[idx]
        col = LEAF_GOLD if idx == 5 else leaf_cols[idx % 3]
        bz = max(-0.41, min(0.41, pt[2]))
        mesh.add_octa_cluster(np.array([pt[0], pt[1] + 0.03, bz]), 0.13, 0.075, 0.075, col, yaw=idx * 0.7 * side)
        if idx in (3, 7):
            mesh.add_octa_cluster(np.array([pt[0], pt[1] + 0.08, bz + (0.035 if bz >= 0 else -0.035)]), 0.052, 0.052, 0.052, BLOSSOM_BLUSH if idx == 3 else BLOSSOM_CREAM)


def build_archway_pier(side: float) -> WatertightMesh:
    mesh = WatertightMesh()
    _add_pier(mesh, side)
    _add_pier_vines(mesh, side)
    mesh.verts = [(x, y, z + Z_SHIFT) for x, y, z in mesh.verts]
    return mesh


def build_archway_span() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_arch_span(mesh)
    _add_haunch_vines(mesh, -1.0)
    _add_haunch_vines(mesh, 1.0)
    mesh.verts = [(x, y, z + Z_SHIFT) for x, y, z in mesh.verts]
    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        PIER_WEST_NAME: write_glb(out_dir / f"{PIER_WEST_NAME}.glb", build_archway_pier(-1.0), PIER_WEST_NAME, "indemma-rivendell-archway", roughness=0.84),
        PIER_EAST_NAME: write_glb(out_dir / f"{PIER_EAST_NAME}.glb", build_archway_pier(1.0), PIER_EAST_NAME, "indemma-rivendell-archway", roughness=0.84),
        SPAN_NAME: write_glb(out_dir / f"{SPAN_NAME}.glb", build_archway_span(), SPAN_NAME, "indemma-rivendell-archway", roughness=0.84),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    args = parser.parse_args(argv)
    for name, info in generate(args.out_dir).items():
        print(f"{args.out_dir / (name + '.glb')}: tris={info['triangles']} min={info['min']} max={info['max']} size={info['size']} sha={info['sha256_16']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
