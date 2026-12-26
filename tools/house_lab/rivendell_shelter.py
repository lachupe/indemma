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
PLINTH_NAME = "wayside-shelter-plinth"
BACK_NAME = "wayside-shelter-back"
COL_OUTER_W_NAME = "wayside-shelter-col-outer-w"
COL_INNER_W_NAME = "wayside-shelter-col-inner-w"
COL_INNER_E_NAME = "wayside-shelter-col-inner-e"
COL_OUTER_E_NAME = "wayside-shelter-col-outer-e"
ROOF_NAME = "wayside-shelter-roof"

STONE_LIT = srgb_hex("#efe3c4")
STONE_TRIM = srgb_hex("#dfd3b6")
STONE_PLINTH = srgb_hex("#c8bda4")
SHINGLE_TOP = srgb_hex("#8c9682")
SHINGLE_EAVE = srgb_hex("#5f6b5a")
PATINA_LIT = srgb_hex("#4e6a5a")
PATINA_DARK = srgb_hex("#3f6151")
WOOD_LIGHT = srgb_hex("#9c7948")
WOOD_DARK = srgb_hex("#68461e")

FRONT_COLS = (-1.48, -0.72, 0.72, 1.48)
FRONT_Z = 0.46
BACK_Z = -0.46
EAVE_Z = 0.68
ROOF_HALF_X = 1.80
COL_TOP_Y = 2.22
SPANDREL_SPRING_Y = 2.22
EAVE_Y = 2.72
CORNICE_TOP_Y = 2.82
RIDGE_Y = 3.44
FINIAL_TOP_Y = 3.55


def _lancet_curve(x0: float, x1: float, y_spring: float, y_apex: float, steps: int = 7) -> list[tuple[float, float]]:
    mid = 0.5 * (x0 + x1)
    half = 0.5 * (x1 - x0)
    rise = y_apex - y_spring
    pts: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / steps
        x = x0 + half * (1.0 - math.cos(0.5 * math.pi * t) ** 1.15)
        y = y_spring + rise * math.sin(0.5 * math.pi * t) ** 0.85
        pts.append((x, y))
    for i in range(1, steps + 1):
        t = i / steps
        x = mid + half * math.sin(0.5 * math.pi * t) ** 1.15
        y = y_spring + rise * math.cos(0.5 * math.pi * t) ** 0.85
        pts.append((x, y))
    return pts


def _vault_profile(half_z: float, y_eave: float, y_ridge: float, half_steps: int = 8) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    rise = y_ridge - y_eave
    for i in range(half_steps + 1):
        t = i / half_steps
        z = -half_z + half_z * t
        flick = 0.045 * (1.0 - t) ** 3 * math.sin(math.pi * min(1.0, (1.0 - t) * 2.0))
        arch = math.sin(0.5 * math.pi * t) ** 0.78
        pts.append((z, y_eave + rise * arch + flick))
    for i in range(1, half_steps + 1):
        t = 1.0 - i / half_steps
        z = half_z - half_z * t
        flick = 0.045 * (1.0 - t) ** 3 * math.sin(math.pi * min(1.0, (1.0 - t) * 2.0))
        arch = math.sin(0.5 * math.pi * t) ** 0.78
        pts.append((z, y_eave + rise * arch + flick))
    return pts


def _add_column(mesh: WatertightMesh, cx: float, cz: float, top_y: float = COL_TOP_Y) -> None:
    mesh.add_prism(regular_ring(cx, cz, 0.115, 8, math.pi / 8.0), 0.16, 0.24, STONE_PLINTH, STONE_TRIM)
    mesh.add_prism(regular_ring(cx, cz, 0.095, 8, math.pi / 8.0), 0.24, 0.30, STONE_TRIM, STONE_LIT)
    mesh.add_prism(regular_ring(cx, cz, 0.072, 8, math.pi / 8.0), 0.30, top_y - 0.16, STONE_LIT, STONE_TRIM)
    cap_rings = [
        [np.array([cx + r * math.cos(math.pi / 8.0 + 2.0 * math.pi * k / 8), y, cz + r * math.sin(math.pi / 8.0 + 2.0 * math.pi * k / 8)]) for k in range(8)]
        for r, y in ((0.072, top_y - 0.16), (0.096, top_y - 0.10), (0.116, top_y - 0.05))
    ]
    mesh.add_loft(cap_rings, lambda s, _i: STONE_TRIM if s == 0 else STONE_LIT)
    mesh.add_box(cx - 0.125, top_y - 0.05, cz - 0.125, cx + 0.125, top_y, cz + 0.125, STONE_TRIM, STONE_LIT)


def _add_spandrel_xy(
    mesh: WatertightMesh,
    x0: float,
    x1: float,
    open_x0: float,
    open_x1: float,
    y_spring: float,
    y_apex: float,
    y_top: float,
    z0: float,
    z1: float,
    col: np.ndarray,
    rib_col: np.ndarray,
) -> None:
    curve = _lancet_curve(open_x0, open_x1, y_spring, y_apex, steps=6)
    poly = [(x0, y_spring), (open_x0, y_spring), *curve[1:], (x1, y_spring), (x1, y_top), (x0, y_top)]
    mesh.add_extruded_xy(poly, z0, z1, col)
    pts = [np.array([px, py, 0.5 * (z0 + z1)], dtype=np.float64) for px, py in curve]
    radii = [0.036] * len(pts)
    mesh.add_tube(pts, radii, 6, lambda _s, _i: rib_col, up_hint=np.array([0.0, 0.0, 1.0]))


def _add_spandrel_zy(
    mesh: WatertightMesh,
    z0: float,
    z1: float,
    open_z0: float,
    open_z1: float,
    y_spring: float,
    y_apex: float,
    y_top: float,
    x0: float,
    x1: float,
    col: np.ndarray,
    rib_col: np.ndarray,
) -> None:
    curve = _lancet_curve(open_z0, open_z1, y_spring, y_apex, steps=6)
    poly = [(z0, y_spring), (open_z0, y_spring), *curve[1:], (z1, y_spring), (z1, y_top), (z0, y_top)]
    mesh.add_extruded_zy(poly, x0, x1, col)
    pts = [np.array([0.5 * (x0 + x1), py, pz], dtype=np.float64) for pz, py in curve]
    radii = [0.034] * len(pts)
    mesh.add_tube(pts, radii, 6, lambda _s, _i: rib_col, up_hint=np.array([1.0, 0.0, 0.0]))


def _add_bench(mesh: WatertightMesh) -> None:
    for lx in (-1.08, 0.0, 1.08):
        mesh.add_box(lx - 0.055, 0.16, -0.34, lx + 0.055, 0.46, -0.24, WOOD_DARK)
        mesh.add_box(lx - 0.055, 0.16, -0.06, lx + 0.055, 0.46, 0.04, WOOD_DARK)
        mesh.add_box(lx - 0.04, 0.24, -0.24, lx + 0.04, 0.30, -0.06, WOOD_DARK)
        mesh.add_box(lx - 0.045, 0.46, -0.40, lx + 0.045, 0.96, -0.33, WOOD_DARK)
    for k in range(4):
        sz0 = -0.34 + k * 0.098
        mesh.add_box(-1.26, 0.46, sz0, 1.26, 0.515, sz0 + 0.086, WOOD_LIGHT, WOOD_LIGHT * 1.06)
    mesh.add_box(-1.22, 0.64, -0.33, 1.22, 0.72, -0.29, WOOD_LIGHT)
    mesh.add_box(-1.22, 0.82, -0.33, 1.22, 0.92, -0.29, WOOD_LIGHT, WOOD_LIGHT * 1.05)
    for ax in (-1.18, 1.18):
        mesh.add_box(ax - 0.04, 0.515, -0.04, ax + 0.04, 0.66, 0.04, WOOD_DARK)
        mesh.add_box(ax - 0.055, 0.66, -0.33, ax + 0.055, 0.71, 0.06, WOOD_LIGHT, WOOD_LIGHT * 1.06)


def _add_vaulted_roof(mesh: WatertightMesh) -> None:
    outer = _vault_profile(EAVE_Z, EAVE_Y, RIDGE_Y, half_steps=8)
    thick = 0.075
    rings_x = (-ROOF_HALF_X, -0.90, 0.0, 0.90, ROOF_HALF_X)
    n_out = len(outer)
    for seg in range(len(rings_x) - 1):
        xa = rings_x[seg]
        xb = rings_x[seg + 1]
        for k in range(n_out - 1):
            za, ya = outer[k]
            zb, yb = outer[k + 1]
            t = min(1.0, max(0.0, (0.5 * (ya + yb) - EAVE_Y) / (RIDGE_Y - EAVE_Y)))
            shingle = (SHINGLE_EAVE * (1.0 - t) + SHINGLE_TOP * t) * (0.96 if (k + seg) % 2 == 0 else 1.04)
            p_a0 = np.array([xa, ya, za])
            p_a1 = np.array([xa, yb, zb])
            p_b0 = np.array([xb, ya, za])
            p_b1 = np.array([xb, yb, zb])
            q_a0 = np.array([xa, ya - thick, za * 0.94])
            q_a1 = np.array([xa, yb - thick, zb * 0.94])
            q_b0 = np.array([xb, ya - thick, za * 0.94])
            q_b1 = np.array([xb, yb - thick, zb * 0.94])
            tris = [
                (p_a0, p_b0, p_b1, shingle),
                (p_a0, p_b1, p_a1, shingle),
                (q_a0, q_a1, q_b1, WOOD_DARK),
                (q_a0, q_b1, q_b0, WOOD_DARK),
                (p_a0, q_a0, q_b0, WOOD_DARK),
                (p_a0, q_b0, p_b0, WOOD_DARK),
                (p_a1, p_b1, q_b1, WOOD_DARK),
                (p_a1, q_b1, q_a1, WOOD_DARK),
                (p_a0, p_a1, q_a1, STONE_TRIM),
                (p_a0, q_a1, q_a0, STONE_TRIM),
                (p_b0, q_b0, q_b1, STONE_TRIM),
                (p_b0, q_b1, p_b1, STONE_TRIM),
            ]
            mesh.add_solid(tris)
    for rx in FRONT_COLS:
        rib_pts = [np.array([rx, y - thick - 0.015, z * 0.93], dtype=np.float64) for z, y in outer[1:-1]]
        mesh.add_tube(rib_pts, [0.028] * len(rib_pts), 6, lambda _s, _i: WOOD_DARK, up_hint=np.array([1.0, 0.0, 0.0]))
    mesh.add_box(-1.74, RIDGE_Y - thick - 0.06, -0.04, 1.74, RIDGE_Y - thick + 0.01, 0.04, WOOD_DARK)
    for rx in FRONT_COLS:
        for side in (-1.0, 1.0):
            strut_pts = [
                np.array([rx, 2.28, side * 0.48]),
                np.array([rx, 2.48, side * 0.56]),
                np.array([rx, EAVE_Y - 0.01, side * 0.64]),
            ]
            mesh.add_tube(strut_pts, [0.026, 0.024, 0.022], 6, lambda _s, _i: WOOD_DARK, up_hint=np.array([1.0, 0.0, 0.0]))
    mesh.add_box(-ROOF_HALF_X, RIDGE_Y - 0.03, -0.045, ROOF_HALF_X, RIDGE_Y + 0.045, 0.045, PATINA_DARK, PATINA_LIT)
    for fx in (-1.68, 1.68):
        mesh.add_prism(regular_ring(fx, 0.0, 0.04, 6), RIDGE_Y + 0.04, RIDGE_Y + 0.075, PATINA_DARK, PATINA_LIT)
        mesh.add_octa_cluster(np.array([fx, RIDGE_Y + 0.09, 0.0]), 0.042, 0.02, 0.042, PATINA_LIT)
        tip_rings = [
            [np.array([fx + r * math.cos(2.0 * math.pi * k / 6), y, r * math.sin(2.0 * math.pi * k / 6)]) for k in range(6)]
            for r, y in ((0.032, RIDGE_Y + 0.075), (0.018, RIDGE_Y + 0.105), (0.004, FINIAL_TOP_Y))
        ]
        mesh.add_loft(tip_rings, lambda _s, _i: PATINA_LIT)


def build_shelter_plinth() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.62, 0.0, -0.58, 1.62, 0.08, 0.58, STONE_PLINTH, STONE_TRIM)
    mesh.add_box(-1.56, 0.08, -0.54, 1.56, 0.16, 0.54, STONE_TRIM, STONE_LIT)
    return mesh


def build_shelter_front_column(cx: float) -> WatertightMesh:
    mesh = WatertightMesh()
    _add_column(mesh, cx, FRONT_Z, COL_TOP_Y)
    return mesh


def build_shelter_back() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in FRONT_COLS:
        _add_column(mesh, cx, BACK_Z, COL_TOP_Y)
    mesh.add_box(-1.54, 0.16, -0.55, 1.54, 1.12, -0.43, STONE_PLINTH, STONE_TRIM)
    for x0, x1 in ((-1.38, -0.80), (-0.62, 0.62), (0.80, 1.38)):
        mesh.add_box(x0, 0.28, -0.43, x1, 0.98, -0.405, STONE_LIT)
    mesh.add_box(-1.54, 1.12, -0.55, 1.54, EAVE_Y, -0.49, STONE_TRIM)
    _add_spandrel_xy(mesh, -1.56, -0.72, -1.40, -0.80, 1.12, 2.54, EAVE_Y, -0.49, -0.43, STONE_LIT, STONE_TRIM)
    _add_spandrel_xy(mesh, -0.72, 0.72, -0.64, 0.64, 1.12, 2.64, EAVE_Y, -0.49, -0.43, STONE_LIT, STONE_TRIM)
    _add_spandrel_xy(mesh, 0.72, 1.56, 0.80, 1.40, 1.12, 2.54, EAVE_Y, -0.49, -0.43, STONE_LIT, STONE_TRIM)
    _add_bench(mesh)
    return mesh


def build_shelter_roof() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_spandrel_xy(mesh, -1.56, -0.72, -1.40, -0.80, SPANDREL_SPRING_Y, 2.62, EAVE_Y, FRONT_Z - 0.06, FRONT_Z + 0.06, STONE_LIT, STONE_TRIM)
    _add_spandrel_xy(mesh, -0.72, 0.72, -0.64, 0.64, SPANDREL_SPRING_Y, 2.70, EAVE_Y, FRONT_Z - 0.06, FRONT_Z + 0.06, STONE_LIT, STONE_TRIM)
    _add_spandrel_xy(mesh, 0.72, 1.56, 0.80, 1.40, SPANDREL_SPRING_Y, 2.62, EAVE_Y, FRONT_Z - 0.06, FRONT_Z + 0.06, STONE_LIT, STONE_TRIM)
    mesh.add_box(-1.62, EAVE_Y, FRONT_Z - 0.08, 1.62, CORNICE_TOP_Y, FRONT_Z + 0.10, STONE_TRIM, STONE_LIT)

    _add_spandrel_zy(mesh, -0.54, 0.54, -0.36, 0.36, SPANDREL_SPRING_Y, 2.62, EAVE_Y, -1.54, -1.42, STONE_LIT, STONE_TRIM)
    _add_spandrel_zy(mesh, -0.54, 0.54, -0.36, 0.36, SPANDREL_SPRING_Y, 2.62, EAVE_Y, 1.42, 1.54, STONE_LIT, STONE_TRIM)
    mesh.add_box(-1.62, EAVE_Y, -0.56, -1.38, CORNICE_TOP_Y, 0.56, STONE_TRIM, STONE_LIT)
    mesh.add_box(1.38, EAVE_Y, -0.56, 1.62, CORNICE_TOP_Y, 0.56, STONE_TRIM, STONE_LIT)
    mesh.add_box(-1.62, EAVE_Y, -0.56, 1.62, CORNICE_TOP_Y, -0.38, STONE_TRIM, STONE_LIT)

    _add_vaulted_roof(mesh)
    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        PLINTH_NAME: write_glb(out_dir / f"{PLINTH_NAME}.glb", build_shelter_plinth(), PLINTH_NAME, "indemma-rivendell-shelter", roughness=0.88),
        BACK_NAME: write_glb(out_dir / f"{BACK_NAME}.glb", build_shelter_back(), BACK_NAME, "indemma-rivendell-shelter", roughness=0.88),
        COL_OUTER_W_NAME: write_glb(out_dir / f"{COL_OUTER_W_NAME}.glb", build_shelter_front_column(FRONT_COLS[0]), COL_OUTER_W_NAME, "indemma-rivendell-shelter", roughness=0.88),
        COL_INNER_W_NAME: write_glb(out_dir / f"{COL_INNER_W_NAME}.glb", build_shelter_front_column(FRONT_COLS[1]), COL_INNER_W_NAME, "indemma-rivendell-shelter", roughness=0.88),
        COL_INNER_E_NAME: write_glb(out_dir / f"{COL_INNER_E_NAME}.glb", build_shelter_front_column(FRONT_COLS[2]), COL_INNER_E_NAME, "indemma-rivendell-shelter", roughness=0.88),
        COL_OUTER_E_NAME: write_glb(out_dir / f"{COL_OUTER_E_NAME}.glb", build_shelter_front_column(FRONT_COLS[3]), COL_OUTER_E_NAME, "indemma-rivendell-shelter", roughness=0.88),
        ROOF_NAME: write_glb(out_dir / f"{ROOF_NAME}.glb", build_shelter_roof(), ROOF_NAME, "indemma-rivendell-shelter", roughness=0.88),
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
