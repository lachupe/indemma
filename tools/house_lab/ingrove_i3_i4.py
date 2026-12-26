from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import (
    ROOT,
    WatertightMesh,
    srgb_hex,
    write_glb,
)
from tools.house_lab.rivendell_residual_c import (
    _add_rod,
    model_stand_in_row,
    write_multi_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "ingrove_i3_i4"
GENERATOR = "tools/house_lab/ingrove_i3_i4.py"

ELM_DARK = srgb_hex("#4d3a28")
ELM_BARK = srgb_hex("#695037")
ELM_WOOD = srgb_hex("#8d6b46")
OAK_LIGHT = srgb_hex("#a88358")
OAK_DARK = srgb_hex("#5f442a")
LEAF_DEEP = srgb_hex("#2d4e29")
LEAF_MID = srgb_hex("#3f6c34")
LEAF_LIGHT = srgb_hex("#5a8844")
FIELDSTONE = srgb_hex("#7b7870")
FIELDSTONE_DARK = srgb_hex("#58554f")
FIELDSTONE_LIGHT = srgb_hex("#99958b")
SOOT = srgb_hex("#23211f")
CHARCOAL = srgb_hex("#352c26")
IRON_DULL = srgb_hex("#676d72")
IRON_DARK = srgb_hex("#3c3f44")
IRON_RUST = srgb_hex("#6e4733")
BRONZE_BATTERED = srgb_hex("#9b7341")
BRONZE_DARK = srgb_hex("#6a4b28")
BRONZE_BRIGHT = srgb_hex("#bd9356")
SACKCLOTH = srgb_hex("#b5a688")
LINEN_CREAM = srgb_hex("#dbd3c2")
WOOL_DARK = srgb_hex("#404c42")
ORE_BLUE = srgb_hex("#44576c")
ORE_VEIN = srgb_hex("#6a8aa8")
SIGN_AMBER = srgb_hex("#a67c46")
POTTERY_CLAY = srgb_hex("#9e6244")
POTTERY_GLAZE = srgb_hex("#527477")
REED_GOLD = srgb_hex("#b89d5b")


def _collar(
    mesh: WatertightMesh,
    cx: float,
    cz: float,
    y0: float,
    y1: float,
    radius: float,
    col: np.ndarray,
    sides: int = 10,
) -> None:
    ring = [
        (cx + radius * math.cos(math.tau * k / sides), cz + radius * math.sin(math.tau * k / sides))
        for k in range(sides)
    ]
    mesh.add_prism(ring, y0, y1, col, col * 1.04, col * 0.86)


def _shield_disc(
    mesh: WatertightMesh,
    cx: float,
    cy: float,
    z0: float,
    rx: float,
    ry: float,
    col: np.ndarray,
    rim_col: np.ndarray,
    sides: int = 14,
) -> None:
    rings = []
    for scale, depth in ((0.95, 0.0), (1.0, 0.036), (0.86, 0.078), (0.28, 0.10)):
        rings.append([
            np.array([cx + rx * scale * math.cos(math.tau * i / sides), cy + ry * scale * math.sin(math.tau * i / sides), z0 + depth], dtype=np.float64)
            for i in range(sides)
        ])
    mesh.add_loft(rings, lambda level, span: (rim_col if level == 0 else col) * (0.90 + 0.10 * ((level + span) % 3) / 2.0))


def _diag_blade(
    mesh: WatertightMesh,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    z0: float,
    z1: float,
    half_w: float,
    blade_col: np.ndarray,
    guard_col: np.ndarray,
) -> None:
    a = np.array([x0, y0], dtype=np.float64)
    b = np.array([x1, y1], dtype=np.float64)
    delta = b - a
    length = float(np.linalg.norm(delta))
    along = delta / length
    across = np.array([-along[1], along[0]], dtype=np.float64)
    tip_s = 0.14
    poly = [
        a - across * half_w,
        b - along * tip_s - across * (half_w * 0.72),
        b,
        b - along * tip_s + across * (half_w * 0.72),
        a + across * half_w,
    ]
    mesh.add_extruded_xy([tuple(p) for p in poly], z0, z1, blade_col, guard_col)
    g_hw = half_w * 2.5
    g_th = 0.030
    g_a = a + along * 0.12
    g_poly = [
        g_a - across * g_hw - along * g_th,
        g_a + across * g_hw - along * g_th,
        g_a + across * g_hw + along * g_th,
        g_a - across * g_hw + along * g_th,
    ]
    mesh.add_extruded_xy([tuple(p) for p in g_poly], z0 - 0.008, z1 + 0.008, guard_col)
    pom = a - along * 0.02
    mesh.add_octa_cluster(np.array([pom[0], pom[1], (z0 + z1) * 0.5], dtype=np.float64), 0.048, 0.048, 0.042, guard_col)


def build_watchtower_leaf_blind() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-2.05, -1.02, 0.0, 1.02, 2.05):
        mesh.add_box(px - 0.06, 0.0, -0.07, px + 0.06, 1.98, 0.07, ELM_DARK, ELM_BARK, ELM_DARK)
    mesh.add_box(-2.18, 0.16, -0.09, 2.18, 0.26, 0.09, ELM_BARK)
    mesh.add_box(-2.18, 1.14, -0.10, 2.18, 1.22, 0.10, ELM_WOOD)
    mesh.add_box(-2.18, 1.65, -0.10, 2.18, 1.73, 0.10, ELM_WOOD)
    cols = (LEAF_DEEP, LEAF_MID, LEAF_LIGHT)
    for row_i, ry in enumerate((0.36, 0.68, 0.98)):
        for k in range(11):
            cx = -1.96 + k * 0.392
            cz = 0.04 if (k + row_i) % 2 == 0 else -0.04
            col = cols[(k + row_i) % 3]
            mesh.add_octa_cluster(np.array([cx, ry, cz], dtype=np.float64), 0.34, 0.26, 0.23, col, yaw=0.22 * (k % 3))
    for k in range(10):
        cx = -1.90 + k * 0.422
        cz = -0.04 if k % 2 == 0 else 0.04
        col = cols[(k + 1) % 3]
        mesh.add_octa_cluster(np.array([cx, 1.84, cz], dtype=np.float64), 0.36, 0.21, 0.24, col, yaw=0.31 * (k % 4))
    mesh.add_box(-2.20, 1.74, -0.28, 2.20, 1.86, 0.28, ELM_BARK)
    mesh.add_octa_cluster(np.array([0.0, 1.87, 0.0], dtype=np.float64), 0.36, 0.18, 0.24, LEAF_LIGHT, yaw=0.4)
    return mesh


def build_watch_post_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.58
        mesh.add_box(lx - 0.06, 0.0, -0.26, lx + 0.06, 0.08, 0.26, ELM_DARK)
        mesh.add_box(lx - 0.045, 0.06, -0.20, lx + 0.045, 0.45, 0.20, ELM_BARK)
    mesh.add_box(-0.66, 0.18, -0.045, 0.66, 0.26, 0.045, ELM_DARK)
    mesh.add_box(-0.80, 0.42, -0.28, 0.80, 0.52, 0.28, ELM_WOOD, OAK_LIGHT, ELM_DARK)
    return mesh


def build_warrior_mantle() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.40, 0.0, -0.44, 1.40, 0.14, 0.44, FIELDSTONE_DARK, FIELDSTONE_LIGHT, FIELDSTONE_DARK)
    for sx in (-1.0, 1.0):
        x0, x1 = (sx * 0.92 - 0.34, sx * 0.92 + 0.34)
        mesh.add_box(x0, 0.12, -0.41, x1, 1.46, 0.31, FIELDSTONE)
        mesh.add_box(x0 - 0.02, 0.36, -0.39, x1 + 0.02, 0.62, 0.33, FIELDSTONE_LIGHT)
        mesh.add_box(x0 - 0.015, 0.88, -0.38, x1 + 0.015, 1.12, 0.325, FIELDSTONE_DARK)
    mesh.add_box(-0.64, 0.125, -0.42, 0.64, 1.44, -0.18, SOOT)
    mesh.add_box(-1.32, 1.14, -0.425, 1.32, 1.50, 0.34, FIELDSTONE_LIGHT, FIELDSTONE, FIELDSTONE_DARK)
    for gx in (-0.36, -0.18, 0.0, 0.18, 0.36):
        mesh.add_box(gx - 0.02, 0.12, -0.02, gx + 0.02, 0.42, 0.025, IRON_DARK)
    mesh.add_box(-0.44, 0.28, -0.04, 0.44, 0.33, 0.045, IRON_DARK)
    _add_rod(mesh, (-0.38, 0.22, -0.14), (0.36, 0.23, -0.10), 0.085, CHARCOAL, 8)
    _add_rod(mesh, (-0.30, 0.30, -0.16), (0.34, 0.36, -0.12), 0.068, ELM_DARK, 8)
    mesh.add_box(-1.40, 1.48, -0.44, 1.40, 1.62, 0.44, OAK_DARK, ELM_WOOD, ELM_DARK)
    return mesh


def build_crossed_swords_shields() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.18, 0.48, -0.05, 1.18, 0.70, 0.04, OAK_DARK, ELM_WOOD, ELM_DARK)
    _diag_blade(mesh, -0.34, 1.00, 0.46, 0.00, 0.015, 0.055, 0.045, IRON_DULL, IRON_DARK)
    _diag_blade(mesh, 0.34, 1.00, -0.46, 0.00, 0.058, 0.098, 0.045, IRON_DULL, IRON_DARK)
    mesh.add_box(-0.085, 0.50, 0.01, 0.085, 0.68, 0.125, IRON_DARK)
    for sx in (-1.0, 1.0):
        cx = sx * 0.85
        _shield_disc(mesh, cx, 0.59, 0.02, 0.45, 0.45, BRONZE_BATTERED, BRONZE_DARK, 14)
        mesh.add_octa_cluster(np.array([cx, 0.59, 0.11], dtype=np.float64), 0.105, 0.105, 0.04, BRONZE_BRIGHT)
        mesh.add_box(cx + sx * 0.24 - 0.03, 0.74, 0.04, cx + sx * 0.24 + 0.03, 0.83, 0.115, BRONZE_DARK)
        mesh.add_box(cx - sx * 0.18 - 0.025, 0.37, 0.04, cx - sx * 0.18 + 0.025, 0.43, 0.11, IRON_RUST)
    return mesh


def build_warrior_cot() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.42
        mesh.add_box(lx - 0.05, 0.0, -0.99, lx + 0.05, 0.68, -0.89, OAK_DARK)
        mesh.add_box(lx - 0.05, 0.0, 0.89, lx + 0.05, 0.52, 0.99, OAK_DARK)
        mesh.add_box(lx - 0.036, 0.225, -0.91, lx + 0.036, 0.34, 0.91, ELM_WOOD)
    mesh.add_box(-0.44, 0.24, -1.00, 0.44, 0.64, -0.90, ELM_BARK)
    mesh.add_box(-0.44, 0.215, 0.90, 0.44, 0.49, 1.00, ELM_BARK)
    mesh.add_box(-0.46, 0.30, -0.92, 0.46, 0.475, 0.92, SACKCLOTH)
    mesh.add_box(-0.40, 0.46, -0.86, 0.40, 0.60, -0.52, LINEN_CREAM)
    mesh.add_box(-0.48, 0.44, -0.02, 0.48, 0.55, 0.91, WOOL_DARK)
    return mesh


def build_simple_table() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            lx = sx * 0.68
            lz = sz * 0.36
            mesh.add_box(lx - 0.05, 0.0, lz - 0.05, lx + 0.05, 0.72, lz + 0.05, OAK_DARK)
    for sz in (-1.0, 1.0):
        mesh.add_box(-0.65, 0.60, sz * 0.36 - 0.032, 0.65, 0.69, sz * 0.36 + 0.032, ELM_BARK)
        mesh.add_box(-0.64, 0.18, sz * 0.36 - 0.028, 0.64, 0.24, sz * 0.36 + 0.028, OAK_DARK)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.68 - 0.032, 0.61, -0.34, sx * 0.68 + 0.032, 0.68, 0.34, ELM_BARK)
        mesh.add_box(sx * 0.68 - 0.028, 0.19, -0.33, sx * 0.68 + 0.028, 0.25, 0.33, OAK_DARK)
    mesh.add_box(-0.80, 0.70, -0.48, 0.80, 0.78, 0.48, ELM_WOOD, OAK_LIGHT, OAK_DARK)
    return mesh


def build_simple_chair() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        lx = sx * 0.21
        mesh.add_box(lx - 0.035, 0.0, 0.18, lx + 0.035, 0.44, 0.25, OAK_DARK)
        mesh.add_box(lx - 0.035, 0.0, -0.25, lx + 0.035, 0.94, -0.18, OAK_DARK)
        mesh.add_box(lx - 0.024, 0.14, -0.20, lx + 0.024, 0.19, 0.20, ELM_BARK)
    mesh.add_box(-0.26, 0.42, -0.26, 0.26, 0.49, 0.26, ELM_WOOD, OAK_LIGHT, OAK_DARK)
    for sy in (0.62, 0.80):
        mesh.add_box(-0.20, sy, -0.24, 0.20, sy + 0.09, -0.19, ELM_WOOD)
    mesh.add_box(-0.23, 0.90, -0.26, 0.23, 0.96, -0.175, OAK_DARK)
    return mesh


def _crooked_shelf(mesh: WatertightMesh, x0: float, x1: float, y_left: float, y_right: float, z0: float, z1: float, col: np.ndarray) -> None:
    poly = [(x0, y_left), (x1, y_right), (x1, y_right + 0.065), (x0, y_left + 0.065)]
    mesh.add_extruded_xy(poly, z0, z1, col, OAK_DARK)


def build_curio_shelves_fornost() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in (-1.10, 0.0, 1.10):
        mesh.add_box(cx - 0.05, 0.0, -0.05, cx + 0.05, 1.85, 0.06, OAK_DARK)
    _crooked_shelf(mesh, -1.45, 1.45, 0.28, 0.34, 0.02, 0.39, ELM_WOOD)
    _crooked_shelf(mesh, -1.42, 1.45, 0.90, 0.84, 0.025, 0.38, ELM_BARK)
    _crooked_shelf(mesh, -1.45, 1.40, 1.46, 1.52, 0.02, 0.37, OAK_LIGHT)
    mesh.add_box(-1.18, 0.31, 0.08, -0.78, 0.62, 0.34, FIELDSTONE)
    mesh.add_box(-0.92, 0.56, 0.11, -0.66, 0.72, 0.31, FIELDSTONE_LIGHT)
    mesh.add_box(-0.42, 0.32, 0.10, -0.04, 0.56, 0.33, FIELDSTONE_DARK)
    mesh.add_box(0.42, 0.33, 0.09, 0.84, 0.66, 0.34, FIELDSTONE_LIGHT)
    mesh.add_box(0.82, 0.35, 0.12, 1.18, 0.54, 0.32, FIELDSTONE)
    sign_poly = [(-1.02, 0.91), (-0.12, 0.89), (0.04, 1.18), (-0.08, 1.36), (-0.96, 1.34), (-1.10, 1.12)]
    mesh.add_extruded_xy(sign_poly, 0.09, 0.20, SIGN_AMBER, OAK_DARK)
    mesh.add_box(-0.78, 1.06, 0.18, -0.32, 1.21, 0.24, ELM_DARK)
    mesh.add_box(-0.40, 1.19, 0.185, -0.26, 1.29, 0.245, ELM_DARK)
    mesh.add_box(0.32, 0.86, 0.10, 0.76, 1.02, 0.32, LINEN_CREAM)
    _collar(mesh, 0.98, 0.21, 0.84, 1.16, 0.11, POTTERY_CLAY, 8)
    ore_c = np.array([-0.68, 1.66, 0.21], dtype=np.float64)
    mesh.add_octa_cluster(ore_c, 0.24, 0.20, 0.16, ORE_BLUE, yaw=0.35)
    mesh.add_octa_cluster(ore_c + np.array([0.11, 0.05, 0.05]), 0.12, 0.12, 0.10, ORE_VEIN, yaw=0.7)
    mesh.add_box(0.18, 1.49, 0.10, 0.64, 1.72, 0.33, BRONZE_BATTERED)
    mesh.add_box(0.84, 1.50, 0.11, 1.22, 1.69, 0.30, OAK_DARK)
    return mesh


def build_curio_shelves_relics() -> WatertightMesh:
    mesh = WatertightMesh()
    for cx in (-0.82, 0.82):
        mesh.add_box(cx - 0.05, 0.0, -0.05, cx + 0.05, 1.68, 0.05, OAK_DARK)
    _crooked_shelf(mesh, -1.20, 1.20, 0.22, 0.26, 0.02, 0.37, ELM_WOOD)
    _crooked_shelf(mesh, -1.18, 1.20, 0.80, 0.74, 0.025, 0.36, ELM_BARK)
    _crooked_shelf(mesh, -1.20, 1.18, 1.32, 1.36, 0.02, 0.35, OAK_LIGHT)
    _collar(mesh, -0.62, 0.20, 0.24, 0.58, 0.14, POTTERY_CLAY, 10)
    _collar(mesh, -0.22, 0.21, 0.25, 0.44, 0.10, POTTERY_GLAZE, 10)
    mesh.add_box(0.24, 0.26, 0.08, 0.74, 0.54, 0.31, OAK_DARK)
    mesh.add_octa_cluster(np.array([-0.55, 0.94, 0.19], dtype=np.float64), 0.18, 0.17, 0.14, IRON_RUST, yaw=0.25)
    mesh.add_box(-0.08, 0.77, 0.10, 0.38, 1.00, 0.30, FIELDSTONE_LIGHT)
    _add_rod(mesh, (0.58, 0.76, 0.18), (0.98, 1.06, 0.22), 0.068, REED_GOLD, 8)
    mesh.add_box(-0.92, 1.33, 0.10, -0.44, 1.56, 0.29, ELM_DARK)
    _collar(mesh, 0.14, 0.19, 1.34, 1.62, 0.11, POTTERY_GLAZE, 8)
    mesh.add_octa_cluster(np.array([0.66, 1.48, 0.20], dtype=np.float64), 0.15, 0.14, 0.12, FIELDSTONE, yaw=0.45)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "single", builder)


def _spec_multi(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "multi", builder)


SPECS = (
    _spec_single("ingrove_watchtower_leaf_blind", "watchtower-leaf-blind.glb", "bush", "I3", build_watchtower_leaf_blind),
    _spec_single("ingrove_watch_post_bench", "watch-post-bench.glb", "block", "I3", build_watch_post_bench),
    _spec_single("ingrove_warrior_mantle", "warrior-mantle.glb", "block", "I3", build_warrior_mantle),
    _spec_single("ingrove_crossed_swords_shields", "crossed-swords-shields.glb", "panel", "I3", build_crossed_swords_shields),
    _spec_single("ingrove_warrior_cot", "warrior-cot.glb", "block", "I3", build_warrior_cot),
    _spec_single("ingrove_simple_table", "simple-table.glb", "block", "I3", build_simple_table),
    _spec_single("ingrove_simple_chair", "simple-chair.glb", "block", "I3", build_simple_chair),
    _spec_single("ingrove_curio_shelves_fornost", "curio-shelves-fornost.glb", "panel", "I3", build_curio_shelves_fornost),
    _spec_single("ingrove_curio_shelves_relics", "curio-shelves-relics.glb", "panel", "I3", build_curio_shelves_relics),
)


def _emit_row(out_dir: Path, spec: tuple) -> dict:
    piece_id, filename, shape, batch, kind, builder = spec
    path = out_dir / filename
    if kind == "single":
        info = write_glb(path, builder(), piece_id, GENERATOR)
    else:
        parts, exts = builder()
        info = write_multi_glb(path, parts, piece_id, GENERATOR, extensions_used=exts)
    row = model_stand_in_row(path, shape)
    return {
        "piece_id": piece_id,
        "filename": filename,
        "batch": batch,
        "shape": shape,
        "stand_in_row": row,
        "triangles": info["triangles"],
        "min": info["min"],
        "max": info["max"],
        "sha256_16": row[3],
    }


def generate(out_dir: Path = OUT_DIR, batches: tuple[str, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = [s for s in SPECS if batches is None or s[3] in batches]
    return [_emit_row(out_dir, spec) for spec in selected]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--batch", action="append", choices=("I3", "I4"))
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    rows = generate(batches=batches)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
