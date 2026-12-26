from __future__ import annotations

import argparse
import json
from pathlib import Path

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

OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_shelter_shrine_pet"
GENERATOR = "tools/house_lab/rivendell_shelter_shrine_pet.py"

ASH_WOOD = srgb_hex("#b2946d")
ASH_DARK = srgb_hex("#765c3e")
CLAY_WITHE = srgb_hex("#b8a586")
CLAY_WITHE_LIGHT = srgb_hex("#cfc0a4")
SILK_IVORY = srgb_hex("#ece8de")
SILK_PALE = srgb_hex("#d9d6cc")
SILK_SILVER = srgb_hex("#c7ccd0")
SILK_SASH_SAGE = srgb_hex("#8da08e")
SILK_SASH_CREAM = srgb_hex("#e0d8c4")
SILK_SASH_GOLD = srgb_hex("#c9ab65")
RUSH_GOLD = srgb_hex("#bfa05a")
RUSH_LIGHT = srgb_hex("#d5ba76")
LINEN_CREAM = srgb_hex("#dfd8c7")
LINEN_WARM = srgb_hex("#c8bba0")
LINEN_OCHRE = srgb_hex("#b89c70")
BLANKET_SAGE = srgb_hex("#5a705b")
BLANKET_SLATE = srgb_hex("#4b5f6b")
LEATHER_BROWN = srgb_hex("#69462d")
CRATE_OAK = srgb_hex("#8e6b43")
IRON_DARK = srgb_hex("#3c3f44")
ROPE_HEMP = srgb_hex("#a88e5f")


def build_silk_pavilion_drape() -> WatertightMesh:
    mesh = WatertightMesh()
    for px in (-2.72, 0.0, 2.72):
        mesh.add_box(px - 0.08, 0.0, -0.12, px + 0.08, 0.14, 0.12, ASH_DARK, ASH_WOOD, ASH_DARK)
        mesh.add_box(px - 0.055, 0.12, -0.075, px + 0.055, 2.74, 0.075, ASH_WOOD)
        mesh.add_box(px - 0.08, 2.66, -0.108, px + 0.08, 2.76, 0.108, ASH_DARK)
    mesh.add_box(-2.74, 0.015, -0.09, 2.74, 0.115, 0.09, ASH_DARK, ASH_WOOD, ASH_DARK)
    mesh.add_box(-2.75, 2.65, -0.115, 2.75, 2.735, 0.115, ASH_WOOD)
    mesh.add_box(-2.78, 2.72, -0.096, 2.78, 2.94, 0.096, CLAY_WITHE, CLAY_WITHE_LIGHT, ASH_DARK)
    mesh.add_box(-2.80, 2.92, -0.14, 2.80, 3.00, 0.14, ASH_DARK, CLAY_WITHE_LIGHT, ASH_DARK)
    for k in range(11):
        wx = -2.40 + k * 0.48
        y0 = 2.76 if k % 2 == 0 else 2.83
        mesh.add_box(wx - 0.14, y0, 0.095, wx + 0.14, y0 + 0.045, 0.125, ASH_DARK)
    for bx0, bx1 in ((-2.62, -0.09), (0.09, 2.62)):
        mesh.add_box(bx0, 0.09, -0.055, bx1, 2.69, 0.035, SILK_SILVER)
        pleat_count = 9
        step = (bx1 - bx0) / float(pleat_count)
        for idx in range(pleat_count):
            sx0 = bx0 + idx * step + 0.012
            sx1 = bx0 + (idx + 1) * step - 0.012
            z1 = 0.102 if idx % 2 == 0 else 0.072
            col = SILK_IVORY if idx % 2 == 0 else SILK_PALE
            mesh.add_box(sx0, 0.095, 0.025, sx1, 2.685, z1, col, SILK_IVORY, SILK_SILVER)
        mesh.add_box(bx0 + 0.02, 0.96, 0.05, bx1 - 0.02, 1.12, 0.126, SILK_SASH_SAGE)
        mesh.add_box(bx0 + 0.01, 2.38, 0.04, bx1 - 0.01, 2.62, 0.132, SILK_SASH_CREAM)
        for tx in (bx0 + 0.06, bx1 - 0.06):
            mesh.add_box(tx - 0.05, 0.88, -0.065, tx + 0.05, 1.20, 0.138, SILK_SASH_GOLD)
    return mesh


def build_refugee_pallet() -> WatertightMesh:
    mesh = WatertightMesh()
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.50 - 0.05, 0.0, -1.05, sx * 0.50 + 0.05, 0.10, 1.05, ASH_DARK, ASH_WOOD, ASH_DARK)
    for k in range(7):
        sz = -0.90 + k * 0.30
        mesh.add_box(-0.52, 0.085, sz - 0.08, 0.52, 0.145, sz + 0.08, ASH_WOOD)
    mesh.add_box(-0.49, 0.135, -0.985, 0.49, 0.285, 0.985, RUSH_GOLD, RUSH_LIGHT, ASH_DARK)
    for k in range(3):
        rz = -0.44 + k * 0.22
        mesh.add_box(-0.46, 0.275, rz - 0.06, 0.46, 0.302, rz + 0.06, RUSH_LIGHT)
    mesh.add_box(-0.44, 0.27, -0.92, 0.44, 0.42, -0.52, LINEN_CREAM, SILK_IVORY, LINEN_WARM)
    for sx in (-1.0, 1.0):
        mesh.add_box(sx * 0.445 - 0.025, 0.285, -0.88, sx * 0.445 + 0.025, 0.405, -0.56, LINEN_WARM)
    mesh.add_box(-0.51, 0.26, 0.04, 0.51, 0.37, 0.98, BLANKET_SAGE)
    mesh.add_box(-0.47, 0.355, 0.12, 0.47, 0.405, 0.54, BLANKET_SLATE)
    for sx in (-1.0, 1.0):
        lx = sx * 0.26
        mesh.add_box(lx - 0.038, 0.25, 0.10, lx + 0.038, 0.415, 0.996, LEATHER_BROWN)
    return mesh


def build_refugee_bundles() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.91, 0.0, -0.62, 0.04, 0.60, 0.38, CRATE_OAK, ASH_WOOD, ASH_DARK)
    for bx0, bx1 in ((-0.95, -0.83), (-0.04, 0.08)):
        for bz0, bz1 in ((-0.66, -0.54), (0.30, 0.42)):
            mesh.add_box(bx0, 0.02, bz0, bx1, 0.58, bz1, ASH_DARK)
    mesh.add_box(-0.94, 0.26, -0.65, 0.07, 0.34, 0.41, ASH_WOOD)
    for cx in (-0.62, -0.24):
        mesh.add_box(cx - 0.045, 0.46, 0.36, cx + 0.045, 0.55, 0.435, IRON_DARK)
    mesh.add_box(-0.82, 0.59, -0.54, -0.08, 1.12, 0.16, ASH_WOOD, CLAY_WITHE_LIGHT, ASH_DARK)
    mesh.add_box(-0.85, 1.10, -0.56, -0.05, 1.18, 0.18, CRATE_OAK, ASH_WOOD, ASH_DARK)
    for cx in (-0.70, -0.20):
        mesh.add_box(cx - 0.035, 0.96, 0.145, cx + 0.035, 1.13, 0.195, IRON_DARK)
    mesh.add_box(0.14, 0.0, -0.60, 0.91, 0.50, 0.24, LINEN_OCHRE, LINEN_CREAM, LINEN_WARM)
    mesh.add_box(0.10, 0.06, -0.64, 0.95, 0.44, 0.28, LINEN_CREAM, SILK_IVORY, LINEN_WARM)
    for sx in (0.33, 0.68):
        mesh.add_box(sx - 0.025, 0.02, -0.66, sx + 0.025, 0.515, 0.30, ROPE_HEMP)
    mesh.add_box(0.22, 0.49, -0.46, 0.78, 0.80, 0.06, LEATHER_BROWN, CRATE_OAK, ASH_DARK)
    mesh.add_box(0.46, 0.58, 0.04, 0.54, 0.67, 0.085, SILK_SASH_GOLD)
    _add_rod(mesh, (0.16, 0.17, 0.51), (0.88, 0.17, 0.51), 0.155, RUSH_GOLD, 10)
    for sx in (0.32, 0.72):
        _add_rod(mesh, (sx - 0.022, 0.17, 0.51), (sx + 0.022, 0.17, 0.51), 0.17, LEATHER_BROWN, 10)
    return mesh


def _spec_single(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "single", builder)


def _spec_multi(piece_id: str, filename: str, shape: str, batch: str, builder) -> tuple:
    return (piece_id, filename, shape, batch, "multi", builder)


SPECS = (
    _spec_single("rivendell_silk_pavilion_drape", "silk-pavilion-drape.glb", "block", "S1", build_silk_pavilion_drape),
    _spec_single("rivendell_refugee_pallet", "refugee-pallet.glb", "block", "S1", build_refugee_pallet),
    _spec_single("rivendell_refugee_bundles", "refugee-bundles.glb", "block", "S1", build_refugee_bundles),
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
    parser.add_argument("--batch", action="append", choices=("S1", "S2", "S3"))
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    rows = generate(batches=batches)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
