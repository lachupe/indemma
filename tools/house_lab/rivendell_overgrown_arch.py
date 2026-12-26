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
ARCH_PIER_WEST_NAME = "overgrown-arch-pier-west"
ARCH_PIER_EAST_NAME = "overgrown-arch-pier-east"
ARCH_SPAN_NAME = "overgrown-arch-span"
BANISTER_NAME = "overgrown-banister"

STONE_WHITE = srgb_hex("#f0eadc")
STONE_CARVED = srgb_hex("#f6f2e8")
STONE_WARM = srgb_hex("#e4dac0")
STONE_SHADE = srgb_hex("#d1c6ac")
CLAY_LIT = srgb_hex("#d8b48c")
CLAY_SHADE = srgb_hex("#b88e64")
SOIL_DARK = srgb_hex("#4b3928")
VINE_STEM = srgb_hex("#3a502d")
LEAF_DARK = srgb_hex("#304b28")
LEAF_MID = srgb_hex("#48693b")
LEAF_LIT = srgb_hex("#5e8048")
LEAF_GOLD = srgb_hex("#c8974d")
BLOSSOM_CREAM = srgb_hex("#f4ece0")
BLOSSOM_BLUSH = srgb_hex("#e6c4be")
BLOSSOM_MAUVE = srgb_hex("#cf9ec0")
CORD_BRONZE = srgb_hex("#6a5a44")

ARCH_HALF_SPAN = 2.94
ARCH_OUTER_X = 4.14
ARCH_MAX_X = 4.20
ARCH_MAX_Z = 0.59
ARCH_SPRING_Y = 2.86
ARCH_SOFFIT_APEX_Y = 3.60
ARCH_EXTRADOS_APEX_Y = 3.88
ARCH_FINIAL_Y = 3.92

BAN_HALF_X = 2.70
BAN_MAX_Z = 0.39
BAN_HEIGHT = 1.38


def _arch_point(side: float, t: float, half_span: float, y_spring: float, y_apex: float) -> tuple[float, float]:
    x = side * half_span * math.cos(0.5 * math.pi * t) ** 1.10
    y = y_spring + (y_apex - y_spring) * math.sin(0.5 * math.pi * t) ** 0.70
    return x, y


def _arch_chain(half_span: float, y_spring: float, y_apex: float, steps: int = 9) -> list[tuple[float, float]]:
    left = [_arch_point(-1.0, i / steps, half_span, y_spring, y_apex) for i in range(steps + 1)]
    right = [_arch_point(1.0, 1.0 - i / steps, half_span, y_spring, y_apex) for i in range(1, steps + 1)]
    return left + right


def _clamped_leaf(
    mesh: WatertightMesh,
    cx: float,
    cy: float,
    cz: float,
    rx: float,
    ry: float,
    rz: float,
    col: np.ndarray,
    yaw: float,
    pitch: float,
    side: float,
    min_inner_x: float,
    max_x: float,
    max_y: float,
    max_z: float,
    guard_y: float = 2.88,
    min_y: float = 0.06,
) -> None:
    span = max(rx, rz) + 0.005
    if cy < guard_y and abs(cx) - span < min_inner_x:
        cx = side * (min_inner_x + span)
    cx = max(-(max_x - span), min(max_x - span, cx))
    cy = max(min_y + ry, min(max_y - ry, cy))
    cz = max(-(max_z - span), min(max_z - span, cz))
    mesh.add_octa_cluster(np.array([cx, cy, cz], dtype=np.float64), rx, ry, rz, col, yaw=yaw, pitch=pitch)


def _add_hanging_pot(mesh: WatertightMesh, cx: float, top_y: float, pot_bottom_y: float) -> None:
    pot_top = pot_bottom_y + 0.16
    rings = [
        [np.array([cx + r * math.cos(2.0 * math.pi * k / 8), y, r * math.sin(2.0 * math.pi * k / 8)]) for k in range(8)]
        for r, y in ((0.085, pot_bottom_y), (0.115, pot_bottom_y + 0.11), (0.132, pot_top))
    ]
    mesh.add_loft(rings, lambda s, _i: CLAY_SHADE if s == 0 else CLAY_LIT)
    mesh.add_prism(regular_ring(cx, 0.0, 0.14, 8), pot_top, pot_top + 0.032, CLAY_LIT, CLAY_LIT * 1.04)
    mesh.add_prism(regular_ring(cx, 0.0, 0.115, 8), pot_top + 0.02, pot_top + 0.04, SOIL_DARK)
    for k in range(3):
        ang = 2.0 * math.pi * k / 3.0
        p0 = np.array([cx + 0.125 * math.cos(ang), pot_top + 0.02, 0.125 * math.sin(ang)])
        p1 = np.array([cx + 0.015 * math.cos(ang), top_y, 0.015 * math.sin(ang)])
        mesh.add_tube([p0, p1], [0.008, 0.008], 4, lambda _s, _i: CORD_BRONZE, up_hint=np.array([0.0, 0.0, 1.0]))
    for k in range(5):
        ang = 2.0 * math.pi * k / 5.0 + 0.3
        col = LEAF_LIT if k % 2 == 0 else LEAF_MID
        lx = cx + 0.10 * math.cos(ang)
        lz = 0.10 * math.sin(ang)
        mesh.add_octa_cluster(np.array([lx, pot_top + 0.06, lz]), 0.085, 0.065, 0.065, col, yaw=ang)
        if k % 2 == 0:
            mesh.add_octa_cluster(np.array([lx * 1.0 + 0.03 * math.cos(ang), pot_bottom_y + 0.06, lz + 0.03 * math.sin(ang)]), 0.055, 0.04, 0.04, BLOSSOM_BLUSH if k == 0 else BLOSSOM_CREAM)


def build_overgrown_arch_pier(side: float) -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_DARK, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOSSOM_CREAM, BLOSSOM_BLUSH, BLOSSOM_MAUVE)

    x_in = min(side * ARCH_HALF_SPAN, side * ARCH_OUTER_X)
    x_out = max(side * ARCH_HALF_SPAN, side * ARCH_OUTER_X)
    mesh.add_box(min(side * ARCH_HALF_SPAN, side * ARCH_MAX_X), 0.0, -0.44, max(side * ARCH_HALF_SPAN, side * ARCH_MAX_X), 0.22, 0.44, STONE_SHADE, STONE_WARM)
    mesh.add_box(x_in, 0.22, -0.39, x_out, 0.42, 0.39, STONE_WARM, STONE_WHITE)
    mesh.add_box(x_in + 0.08, 0.42, -0.34, x_out - 0.08, 2.52, 0.34, STONE_WHITE, STONE_WARM)
    mesh.add_box(x_in, 2.52, -0.40, x_out, 2.74, 0.40, STONE_WARM, STONE_WHITE)
    mesh.add_box(min(side * ARCH_HALF_SPAN, side * ARCH_MAX_X), 2.74, -0.44, max(side * ARCH_HALF_SPAN, side * ARCH_MAX_X), ARCH_SPRING_Y, 0.44, STONE_WHITE, STONE_CARVED)

    for col_x in (side * 3.06, side * 4.02):
        for col_z in (-0.29, 0.29):
            mesh.add_prism(regular_ring(col_x, col_z, 0.068, 6, math.pi / 6.0), 0.42, 2.52, STONE_WHITE, STONE_CARVED)
            mesh.add_prism(regular_ring(col_x, col_z, 0.095, 6, math.pi / 6.0), 2.52, 2.74, STONE_CARVED, STONE_WHITE)

    stem_pts = []
    stem_r = []
    for i in range(12):
        t = i / 11.0
        y = 0.22 + 2.54 * t
        ang = t * math.pi * 2.5 + (0.0 if side > 0 else 1.4)
        x = side * (3.55 + 0.48 * math.cos(ang))
        z = 0.44 * math.sin(ang)
        if y < ARCH_SPRING_Y and abs(x) < 2.95:
            x = side * 2.95
        stem_pts.append(np.array([x, y, max(-0.46, min(0.46, z))], dtype=np.float64))
        stem_r.append(0.038 * (1.0 - 0.3 * t))
    mesh.add_tube(stem_pts, stem_r, 5, lambda _s, _i: VINE_STEM, up_hint=np.array([0.0, 1.0, 0.0]))
    for idx, pt in enumerate(stem_pts[1:], 1):
        col = LEAF_GOLD if idx % 5 == 0 else leaf_cols[idx % 3]
        _clamped_leaf(mesh, float(pt[0]), float(pt[1]) + 0.04, float(pt[2]) + (0.04 if pt[2] >= 0 else -0.04), 0.145, 0.095, 0.08, col, idx * 0.8 * side, 0.2, side, 2.84, ARCH_MAX_X, ARCH_SPRING_Y, ARCH_MAX_Z)
        if idx % 2 == 0:
            bcol = bloom_cols[(idx // 2) % 3]
            _clamped_leaf(mesh, float(pt[0]) + side * 0.07, float(pt[1]) + 0.08, float(pt[2]) + (0.08 if pt[2] >= 0 else -0.08), 0.058, 0.058, 0.058, bcol, idx * 0.5, 0.1, side, 2.84, ARCH_MAX_X, ARCH_SPRING_Y, ARCH_MAX_Z)
    return mesh


def build_overgrown_arch_span() -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_DARK, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOSSOM_CREAM, BLOSSOM_BLUSH, BLOSSOM_MAUVE)

    for side in (-1.0, 1.0):
        mesh.add_box(min(side * 3.44, side * ARCH_OUTER_X), ARCH_SPRING_Y, -0.33, max(side * 3.44, side * ARCH_OUTER_X), 3.42, 0.33, STONE_WHITE, STONE_WARM)
        mesh.add_box(min(side * 3.36, side * ARCH_MAX_X), 3.42, -0.38, max(side * 3.36, side * ARCH_MAX_X), 3.55, 0.38, STONE_WARM, STONE_WHITE)

    soffit = _arch_chain(ARCH_HALF_SPAN, ARCH_SPRING_Y, ARCH_SOFFIT_APEX_Y, steps=9)
    extrados = _arch_chain(ARCH_HALF_SPAN + 0.44, ARCH_SPRING_Y, ARCH_EXTRADOS_APEX_Y, steps=9)
    for k in range(len(soffit) - 1):
        sx0, sy0 = soffit[k]
        sx1, sy1 = soffit[k + 1]
        ex0, ey0 = extrados[k]
        ex1, ey1 = extrados[k + 1]
        mesh.add_extruded_xy([(sx0, sy0), (sx1, sy1), (ex1, ey1), (ex0, ey0)], -0.32, 0.32, STONE_WHITE if k % 2 == 0 else STONE_WARM, STONE_SHADE)

    soffit_pts = [np.array([px, py + 0.01, 0.0], dtype=np.float64) for px, py in soffit]
    mesh.add_tube(soffit_pts, [0.055] * len(soffit_pts), 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
    for z_rib in (-0.34, 0.34):
        mesh.add_tube([np.array([px, py, z_rib], dtype=np.float64) for px, py in soffit], [0.052] * len(soffit), 6, lambda _s, _i: STONE_CARVED, up_hint=np.array([0.0, 0.0, 1.0]))
        mesh.add_tube([np.array([px, py, z_rib], dtype=np.float64) for px, py in extrados], [0.050] * len(extrados), 6, lambda _s, _i: STONE_WARM, up_hint=np.array([0.0, 0.0, 1.0]))

    for side in (-1.0, 1.0):
        px, py = _arch_point(side, 0.25, ARCH_HALF_SPAN, ARCH_SPRING_Y, ARCH_SOFFIT_APEX_Y)
        _add_hanging_pot(mesh, px, py + 0.06, 2.94)
        for i in range(6):
            t = 0.08 + i * 0.14
            ax, ay = _arch_point(side, t, ARCH_HALF_SPAN + 0.44, ARCH_SPRING_Y, ARCH_EXTRADOS_APEX_Y)
            az = 0.36 * math.sin(i * 1.1 + (0.0 if side > 0 else 1.5))
            _clamped_leaf(mesh, ax, ay + 0.02, az, 0.15, 0.085, 0.08, leaf_cols[i % 3], i * 0.7 * side, 0.15, side, 0.0, ARCH_MAX_X, ARCH_FINIAL_Y, ARCH_MAX_Z, guard_y=0.0, min_y=2.92)
            if i % 2 == 1:
                _clamped_leaf(mesh, ax, ay + 0.07, az + (0.06 if az >= 0 else -0.06), 0.055, 0.055, 0.055, bloom_cols[i % 3], i * 0.4, 0.1, side, 0.0, ARCH_MAX_X, ARCH_FINIAL_Y, ARCH_MAX_Z, guard_y=0.0, min_y=2.95)

    mesh.add_prism(regular_ring(0.0, 0.0, 0.09, 6), ARCH_EXTRADOS_APEX_Y - 0.08, ARCH_FINIAL_Y, STONE_CARVED, STONE_WHITE)
    return mesh


def build_overgrown_banister() -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_DARK, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOSSOM_CREAM, BLOSSOM_BLUSH, BLOSSOM_MAUVE)

    mesh.add_box(-BAN_HALF_X, 0.0, -0.34, BAN_HALF_X, 0.16, -0.06, STONE_SHADE, STONE_WARM)
    for nx in (-2.56, 0.0, 2.56):
        mesh.add_box(nx - 0.14, 0.16, -0.36, nx + 0.14, 1.18, -0.04, STONE_WHITE, STONE_CARVED)
        mesh.add_box(nx - 0.16, 1.18, -0.38, nx + 0.16, 1.28, -0.02, STONE_WARM, STONE_CARVED)
        mesh.add_octa_cluster(np.array([nx, 1.33, -0.20]), 0.09, 0.05, 0.09, STONE_CARVED)

    mesh.add_box(-BAN_HALF_X + 0.06, 1.02, -0.33, BAN_HALF_X - 0.06, 1.14, -0.07, STONE_WHITE, STONE_CARVED)
    mesh.add_box(-BAN_HALF_X + 0.08, 0.16, -0.29, BAN_HALF_X - 0.08, 0.25, -0.11, STONE_WARM, STONE_WHITE)

    for bx in np.linspace(-2.22, 2.22, 10):
        if abs(bx) < 0.24:
            continue
        mesh.add_prism(regular_ring(float(bx), -0.20, 0.048, 6, math.pi / 6.0), 0.25, 1.02, STONE_WHITE, STONE_CARVED)
        mesh.add_octa_cluster(np.array([float(bx), 0.64, -0.20]), 0.07, 0.08, 0.065, STONE_CARVED)

    for x0, x1 in ((-2.34, -0.28), (0.28, 2.34)):
        mesh.add_box(x0, 0.0, -0.02, x1, 0.38, 0.34, CLAY_SHADE, SOIL_DARK)
        mesh.add_box(x0 - 0.04, 0.34, -0.04, x1 + 0.04, 0.44, 0.37, CLAY_LIT, CLAY_LIT * 1.05)
        mesh.add_box(x0 + 0.04, 0.36, 0.02, x1 - 0.04, 0.45, 0.31, SOIL_DARK)

        for idx, px in enumerate(np.linspace(x0 + 0.18, x1 - 0.18, 7)):
            py = 0.56 + 0.08 * math.sin(idx * 1.3)
            pz = 0.14 + 0.06 * math.cos(idx * 1.1)
            col = LEAF_GOLD if idx == 4 else leaf_cols[idx % 3]
            _clamped_leaf(mesh, float(px), py, pz, 0.16, 0.14, 0.12, col, idx * 0.7, 0.2, 1.0, 0.0, BAN_HALF_X, BAN_HEIGHT, BAN_MAX_Z, guard_y=0.0, min_y=0.38)
            if idx % 2 == 0:
                _clamped_leaf(mesh, float(px), py + 0.14, pz + 0.02, 0.065, 0.065, 0.065, bloom_cols[idx % 3], idx * 0.5, 0.1, 1.0, 0.0, BAN_HALF_X, BAN_HEIGHT, BAN_MAX_Z, guard_y=0.0, min_y=0.44)

        vine_pts = [
            np.array([x0 + (x1 - x0) * (i / 7.0), 0.72 + 0.42 * math.sin(i * 0.8), -0.05 + 0.07 * math.cos(i * 1.2)], dtype=np.float64)
            for i in range(8)
        ]
        mesh.add_tube(vine_pts, [0.028] * len(vine_pts), 5, lambda _s, _i: VINE_STEM, up_hint=np.array([0.0, 1.0, 0.0]))
        for idx, pt in enumerate(vine_pts):
            _clamped_leaf(mesh, float(pt[0]), float(pt[1]), float(pt[2]) + 0.04, 0.15, 0.11, 0.09, leaf_cols[idx % 3], idx * 0.8, 0.18, 1.0, 0.0, BAN_HALF_X, BAN_HEIGHT, BAN_MAX_Z, guard_y=0.0, min_y=0.38)
            if idx in (1, 4, 6):
                _clamped_leaf(mesh, float(pt[0]), float(pt[1]) + 0.06, float(pt[2]) + 0.08, 0.06, 0.06, 0.06, bloom_cols[idx % 3], idx * 0.3, 0.1, 1.0, 0.0, BAN_HALF_X, BAN_HEIGHT, BAN_MAX_Z, guard_y=0.0, min_y=0.44)

    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        ARCH_PIER_WEST_NAME: write_glb(out_dir / f"{ARCH_PIER_WEST_NAME}.glb", build_overgrown_arch_pier(-1.0), ARCH_PIER_WEST_NAME, "indemma-rivendell-overgrown-arch", roughness=0.86),
        ARCH_PIER_EAST_NAME: write_glb(out_dir / f"{ARCH_PIER_EAST_NAME}.glb", build_overgrown_arch_pier(1.0), ARCH_PIER_EAST_NAME, "indemma-rivendell-overgrown-arch", roughness=0.86),
        ARCH_SPAN_NAME: write_glb(out_dir / f"{ARCH_SPAN_NAME}.glb", build_overgrown_arch_span(), ARCH_SPAN_NAME, "indemma-rivendell-overgrown-arch", roughness=0.86),
        BANISTER_NAME: write_glb(out_dir / f"{BANISTER_NAME}.glb", build_overgrown_banister(), BANISTER_NAME, "indemma-rivendell-overgrown-arch", roughness=0.86),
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
