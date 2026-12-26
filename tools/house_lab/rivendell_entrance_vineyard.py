from __future__ import annotations

import argparse
import itertools
import math
import sys
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

DEFAULT_OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
RAILING_NAME = "vineyard-railing"
ENTRANCE_PIER_WEST_NAME = "entrance-archway-pier-west"
ENTRANCE_PIER_EAST_NAME = "entrance-archway-pier-east"
ENTRANCE_SPAN_NAME = "entrance-archway-span"

RAILING_LENGTH = 6.40
VINEYARD_SLOPE = (15.6 - 2.5) / (5.5 * 16.0)

STONE_WHITE = srgb_hex("#f2ede0")
STONE_CARVED = srgb_hex("#f7f3ea")
STONE_WARM = srgb_hex("#e8dfc6")
STONE_SHADE = srgb_hex("#d4cab2")
WOOD_CARVED = srgb_hex("#8d6b3e")
WOOD_DARK = srgb_hex("#5f4424")
VERDIGRIS_DARK = srgb_hex("#3f6151")
VERDIGRIS_LIT = srgb_hex("#4e6a5a")
GOLD_MID = srgb_hex("#c8974d")
GOLD_LIT = srgb_hex("#e5b767")
BLUE_SILVER = srgb_hex("#8ea8b8")
SILVER_PLAQUE = srgb_hex("#d8e0e6")
SILVER_SHADE = srgb_hex("#aebac4")
IVORY = srgb_hex("#f4f0e4")

ENT_HALF_SPAN = 2.34
ENT_OUTER_X = 3.34
ENT_MAX_X = 3.40
ENT_SPRING_Y = 3.62
ENT_SOFFIT_APEX_Y = 4.44
ENT_EXTRADOS_APEX_Y = 4.82


def _arch_point(side: float, t: float, half_span: float, y_spring: float, y_apex: float) -> tuple[float, float]:
    x = side * half_span * math.cos(0.5 * math.pi * t) ** 1.08
    y = y_spring + (y_apex - y_spring) * math.sin(0.5 * math.pi * t) ** 0.72
    return x, y


def _arch_chain(half_span: float, y_spring: float, y_apex: float, steps: int = 9) -> list[tuple[float, float]]:
    left = [_arch_point(-1.0, i / steps, half_span, y_spring, y_apex) for i in range(steps + 1)]
    right = [_arch_point(1.0, 1.0 - i / steps, half_span, y_spring, y_apex) for i in range(1, steps + 1)]
    return left + right


def build_vineyard_railing() -> WatertightMesh:
    mesh = WatertightMesh()
    post_zs = (0.0, 1.54, 3.08, 4.62, 6.16)
    post_w = 0.24
    for idx, z0 in enumerate(post_zs):
        zc = z0 + 0.5 * post_w
        y_ground = zc * VINEYARD_SLOPE
        y_bot = 0.0 if idx == 0 else z0 * VINEYARD_SLOPE - 0.02
        y_top = y_ground + 1.06
        mesh.add_box(-0.14, y_bot, z0, 0.14, y_bot + 0.22, z0 + post_w, STONE_SHADE, STONE_WARM)
        mesh.add_box(-0.11, y_bot + 0.22, z0 + 0.02, 0.11, y_top - 0.12, z0 + post_w - 0.02, STONE_WHITE, STONE_CARVED)
        mesh.add_box(-0.15, y_top - 0.12, z0 - 0.01 if idx > 0 else z0, 0.15, y_top - 0.04, z0 + post_w + (0.01 if idx < len(post_zs) - 1 else 0.0), STONE_WARM, STONE_CARVED)
        mesh.add_octa_cluster(np.array([0.0, y_top, zc]), 0.08, 0.04, 0.08, STONE_CARVED)

    for z_a, z_b in itertools.pairwise(post_zs):
        za = z_a + post_w
        zb = z_b
        for y_off, h, hw, col in (
            (0.92, 0.09, 0.075, WOOD_CARVED),
            (0.56, 0.055, 0.05, WOOD_DARK),
            (0.20, 0.075, 0.065, WOOD_CARVED),
        ):
            poly = [
                (za, za * VINEYARD_SLOPE + y_off),
                (zb, zb * VINEYARD_SLOPE + y_off),
                (zb, zb * VINEYARD_SLOPE + y_off + h),
                (za, za * VINEYARD_SLOPE + y_off + h),
            ]
            mesh.add_extruded_zy(poly, -hw, hw, col, WOOD_DARK)
        zm = 0.5 * (za + zb)
        ym = zm * VINEYARD_SLOPE
        for x_off in (-0.02, 0.02):
            p0 = np.array([x_off, za * VINEYARD_SLOPE + 0.24, za])
            p1 = np.array([x_off, ym + 0.90, zm])
            p2 = np.array([x_off, zb * VINEYARD_SLOPE + 0.24, zb])
            mesh.add_tube([p0, p1, p2], [0.026, 0.026, 0.026], 4, lambda _s, _i: WOOD_DARK, up_hint=np.array([1.0, 0.0, 0.0]))
            q0 = np.array([x_off, za * VINEYARD_SLOPE + 0.90, za])
            q1 = np.array([x_off, ym + 0.24, zm])
            q2 = np.array([x_off, zb * VINEYARD_SLOPE + 0.90, zb])
            mesh.add_tube([q0, q1, q2], [0.026, 0.026, 0.026], 4, lambda _s, _i: WOOD_CARVED, up_hint=np.array([1.0, 0.0, 0.0]))
    return mesh


def _add_silver_plaque(mesh: WatertightMesh, z_face: float, out_sign: float) -> None:
    z0 = z_face if out_sign > 0 else z_face - 0.08
    z1 = z_face + 0.08 if out_sign > 0 else z_face
    mesh.add_box(-0.98, 4.46, z0, 0.98, 5.14, z1, GOLD_MID, GOLD_LIT)
    pz0 = z_face + 0.04 if out_sign > 0 else z_face - 0.115
    pz1 = z_face + 0.115 if out_sign > 0 else z_face - 0.04
    mesh.add_box(-0.88, 4.54, pz0, 0.88, 5.06, pz1, SILVER_SHADE, SILVER_PLAQUE)
    cz = z_face + out_sign * 0.125
    mesh.add_octa_cluster(np.array([0.0, 4.80, cz]), 0.14, 0.14, 0.032, SILVER_PLAQUE)
    for k in range(8):
        ang = 2.0 * math.pi * k / 8.0
        reach = 0.21 if k % 2 == 0 else 0.15
        sx = math.cos(ang) * reach
        sy = 4.80 + math.sin(ang) * reach
        mesh.add_octa_cluster(np.array([sx, sy, cz]), 0.042, 0.042, 0.024, IVORY if k % 2 == 0 else GOLD_LIT)
    for sx in (-0.52, 0.52):
        mesh.add_octa_cluster(np.array([sx, 4.80, cz]), 0.12, 0.055, 0.024, GOLD_LIT, yaw=0.3 * (-1 if sx < 0 else 1))


def build_entrance_archway_pier(side: float) -> WatertightMesh:
    mesh = WatertightMesh()
    x_in = min(side * ENT_HALF_SPAN, side * ENT_OUTER_X)
    x_out = max(side * ENT_HALF_SPAN, side * ENT_OUTER_X)
    x_mid = 0.5 * (x_in + x_out)

    mesh.add_box(min(side * ENT_HALF_SPAN, side * ENT_MAX_X), 0.0, -0.46, max(side * ENT_HALF_SPAN, side * ENT_MAX_X), 0.28, 0.46, STONE_SHADE, STONE_WARM)
    mesh.add_box(x_in, 0.28, -0.42, x_out, 0.52, 0.42, STONE_WARM, STONE_WHITE)
    mesh.add_box(x_in + 0.06, 0.52, -0.37, x_out - 0.06, 3.24, 0.37, STONE_WHITE, STONE_WARM)
    mesh.add_box(x_in, 3.24, -0.42, x_out, 3.44, 0.42, GOLD_MID, GOLD_LIT)
    mesh.add_box(min(side * ENT_HALF_SPAN, side * ENT_MAX_X), 3.44, -0.46, max(side * ENT_HALF_SPAN, side * ENT_MAX_X), ENT_SPRING_Y, 0.46, STONE_WHITE, STONE_CARVED)

    for col_x in (side * 2.46, side * 3.22):
        for col_z in (-0.31, 0.31):
            mesh.add_prism(regular_ring(col_x, col_z, 0.075, 6, math.pi / 6.0), 0.52, 3.16, IVORY, GOLD_LIT)
            mesh.add_prism(regular_ring(col_x, col_z, 0.105, 6, math.pi / 6.0), 3.16, 3.44, GOLD_MID, STONE_CARVED)

    for z_sign in (-1.0, 1.0):
        zf = z_sign * 0.37
        z0 = zf if z_sign > 0 else zf - 0.032
        z1 = zf + 0.032 if z_sign > 0 else zf
        mesh.add_box(x_mid - 0.22, 0.72, z0, x_mid + 0.22, 1.56, z1, VERDIGRIS_DARK, VERDIGRIS_LIT)
        mesh.add_box(x_mid - 0.22, 1.68, z0, x_mid + 0.22, 2.38, z1, BLUE_SILVER, IVORY)
        mesh.add_box(x_mid - 0.22, 2.50, z0, x_mid + 0.22, 3.06, z1, VERDIGRIS_LIT, GOLD_LIT)
        for py in (1.14, 2.03, 2.78):
            mesh.add_octa_cluster(np.array([x_mid, py, zf + z_sign * 0.036]), 0.11, 0.11, 0.025, GOLD_LIT)
    return mesh


def build_entrance_archway_span() -> WatertightMesh:
    mesh = WatertightMesh()
    for side in (-1.0, 1.0):
        mesh.add_box(min(side * 2.86, side * ENT_OUTER_X), ENT_SPRING_Y, -0.37, max(side * 2.86, side * ENT_OUTER_X), 4.78, 0.37, STONE_WHITE, VERDIGRIS_LIT)
        mesh.add_box(min(side * 2.78, side * ENT_MAX_X), 4.78, -0.42, max(side * 2.78, side * ENT_MAX_X), 4.94, 0.42, GOLD_MID, GOLD_LIT)

    soffit = _arch_chain(ENT_HALF_SPAN, ENT_SPRING_Y, ENT_SOFFIT_APEX_Y, steps=9)
    extrados = _arch_chain(ENT_HALF_SPAN + 0.48, ENT_SPRING_Y, ENT_EXTRADOS_APEX_Y, steps=9)
    colours = (VERDIGRIS_DARK, BLUE_SILVER, GOLD_MID, IVORY)
    for k in range(len(soffit) - 1):
        sx0, sy0 = soffit[k]
        sx1, sy1 = soffit[k + 1]
        ex0, ey0 = extrados[k]
        ex1, ey1 = extrados[k + 1]
        mesh.add_extruded_xy([(sx0, sy0), (sx1, sy1), (ex1, ey1), (ex0, ey0)], -0.34, 0.34, STONE_WHITE if k % 2 == 0 else STONE_WARM, STONE_SHADE)
        mx = 0.25 * (sx0 + sx1 + ex0 + ex1)
        my = 0.25 * (sy0 + sy1 + ey0 + ey1)
        if abs(mx) > 0.90:
            for z_sign in (-1.0, 1.0):
                mesh.add_octa_cluster(np.array([mx, my, z_sign * 0.355]), 0.11, 0.085, 0.025, colours[k % 4])

    soffit_pts = [np.array([px, py + 0.02, 0.0], dtype=np.float64) for px, py in soffit]
    mesh.add_tube(soffit_pts, [0.068] * len(soffit_pts), 6, lambda _s, _i: GOLD_LIT, up_hint=np.array([0.0, 0.0, 1.0]))
    for z_rib in (-0.36, 0.36):
        mesh.add_tube([np.array([px, py, z_rib], dtype=np.float64) for px, py in soffit], [0.055] * len(soffit), 6, lambda _s, _i: GOLD_MID, up_hint=np.array([0.0, 0.0, 1.0]))
        mesh.add_tube([np.array([px, py, z_rib], dtype=np.float64) for px, py in extrados], [0.055] * len(extrados), 6, lambda _s, _i: VERDIGRIS_LIT, up_hint=np.array([0.0, 0.0, 1.0]))

    mesh.add_box(-1.55, 4.46, -0.37, 1.55, 5.14, 0.37, STONE_WHITE, VERDIGRIS_DARK)
    mesh.add_box(-1.62, 5.14, -0.43, 1.62, 5.28, 0.43, GOLD_MID, GOLD_LIT)
    mesh.add_prism(regular_ring(0.0, 0.0, 0.12, 6), 5.26, 5.40, SILVER_PLAQUE, IVORY)
    _add_silver_plaque(mesh, 0.37, 1.0)
    _add_silver_plaque(mesh, -0.37, -1.0)
    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        RAILING_NAME: write_glb(out_dir / f"{RAILING_NAME}.glb", build_vineyard_railing(), RAILING_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.82),
        ENTRANCE_PIER_WEST_NAME: write_glb(out_dir / f"{ENTRANCE_PIER_WEST_NAME}.glb", build_entrance_archway_pier(-1.0), ENTRANCE_PIER_WEST_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
        ENTRANCE_PIER_EAST_NAME: write_glb(out_dir / f"{ENTRANCE_PIER_EAST_NAME}.glb", build_entrance_archway_pier(1.0), ENTRANCE_PIER_EAST_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
        ENTRANCE_SPAN_NAME: write_glb(out_dir / f"{ENTRANCE_SPAN_NAME}.glb", build_entrance_archway_span(), ENTRANCE_SPAN_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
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
