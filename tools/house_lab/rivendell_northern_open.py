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
PAVILION_PLATFORM_NAME = "white-pavilion-platform"
PAVILION_CORNER_NE_NAME = "white-pavilion-corner-ne"
PAVILION_CORNER_NW_NAME = "white-pavilion-corner-nw"
PAVILION_CORNER_SE_NAME = "white-pavilion-corner-se"
PAVILION_CORNER_SW_NAME = "white-pavilion-corner-sw"
PAVILION_ROOF_NAME = "white-pavilion-roof"
HARP_NAME = "marble-harp"
HEDGE_NAME = "bridge-hedge"

WHITE_WOOD = srgb_hex("#ede8dc")
WHITE_WOOD_SHADE = srgb_hex("#d8d1c2")
FILIGREE_WOOD = srgb_hex("#b5905c")
FILIGREE_DARK = srgb_hex("#8f6d3d")
ROOF_WOOD_TOP = srgb_hex("#6e5638")
ROOF_WOOD_MID = srgb_hex("#58432b")
ROOF_WOOD_SHADE = srgb_hex("#4a3723")
MARBLE_LIT = srgb_hex("#f4f0e6")
MARBLE_MID = srgb_hex("#e4ddd0")
MARBLE_SHADE = srgb_hex("#cfc8ba")
SILVER_BRIGHT = srgb_hex("#d4dce2")
GOLD_TRIM = srgb_hex("#c8974d")
CLAY_LIT = srgb_hex("#d8b48c")
CLAY_SHADE = srgb_hex("#b88e64")
SOIL_DARK = srgb_hex("#4b3928")
LEAF_PINE = srgb_hex("#2f4a2f")
LEAF_MID = srgb_hex("#4a6b3e")
LEAF_LIT = srgb_hex("#5c7c48")
BLOOM_CREAM = srgb_hex("#f4ece0")
BLOOM_BLUSH = srgb_hex("#e6c4be")
BLOOM_MAUVE = srgb_hex("#cf9ec0")


def _octagon_ring(flat_half: float, diag_cut: float) -> list[tuple[float, float]]:
    d = flat_half - diag_cut
    return [
        (flat_half, -d),
        (flat_half, d),
        (d, flat_half),
        (-d, flat_half),
        (-flat_half, d),
        (-flat_half, -d),
        (-d, -flat_half),
        (d, -flat_half),
    ]


def build_white_pavilion_platform() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_prism(_octagon_ring(3.80, 1.35), 0.0, 0.08, WHITE_WOOD_SHADE, WHITE_WOOD)
    mesh.add_prism(_octagon_ring(3.66, 1.30), 0.08, 0.14, WHITE_WOOD, WHITE_WOOD * 1.03)
    return mesh


def build_white_pavilion_corner(sx: float, sz: float) -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_PINE, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOOM_CREAM, BLOOM_BLUSH, BLOOM_MAUVE, GOLD_TRIM)
    cx, cz = sx * 3.00, sz * 3.00
    posts = ((cx, cz, 0.085), (sx * 2.84, sz * 3.20, 0.058), (sx * 3.20, sz * 2.84, 0.058))
    for px, pz, pr in posts:
        mesh.add_prism(regular_ring(px, pz, pr, 6, math.pi / 6.0), 0.14, 2.86, FILIGREE_WOOD, FILIGREE_DARK)
        mesh.add_prism(regular_ring(px, pz, pr * 1.32, 6, math.pi / 6.0), 0.14, 0.24, WHITE_WOOD, WHITE_WOOD_SHADE)
        mesh.add_prism(regular_ring(px, pz, pr * 1.38, 6, math.pi / 6.0), 2.74, 2.86, FILIGREE_DARK, WHITE_WOOD)

    for y0, y1 in ((0.60, 1.30), (1.35, 2.05), (2.10, 2.72)):
        a = np.array([sx * 2.84, y0, sz * 3.20])
        b = np.array([sx * 3.20, y1, sz * 2.84])
        c_pt = np.array([sx * 3.20, y0, sz * 2.84])
        d_pt = np.array([sx * 2.84, y1, sz * 3.20])
        mesh.add_tube([a, b], [0.024, 0.024], 4, lambda _s, _i: FILIGREE_WOOD)
        mesh.add_tube([c_pt, d_pt], [0.024, 0.024], 4, lambda _s, _i: FILIGREE_WOOD)

    bx0, bx1 = sorted((sx * 2.82, sx * 3.44))
    bz0, bz1 = sorted((sz * 2.82, sz * 3.44))
    mesh.add_box(bx0, 0.14, bz0, bx1, 0.48, bz1, WHITE_WOOD_SHADE, SOIL_DARK)
    mesh.add_box(bx0 - 0.04, 0.44, bz0 - 0.04, bx1 + 0.04, 0.54, bz1 + 0.04, WHITE_WOOD, WHITE_WOOD * 1.03)
    mesh.add_box(bx0 + 0.05, 0.46, bz0 + 0.05, bx1 - 0.05, 0.55, bz1 - 0.05, SOIL_DARK)
    for k in range(5):
        lx = sx * (2.94 + 0.10 * k)
        lz = sz * (3.32 - 0.09 * k)
        mesh.add_octa_cluster(np.array([lx, 0.68 + 0.06 * (k % 2), lz]), 0.13, 0.12, 0.12, leaf_cols[k % 3], yaw=k * 0.8 * sx)
        if k % 2 == 0:
            mesh.add_octa_cluster(np.array([lx, 0.84, lz]), 0.06, 0.06, 0.06, bloom_cols[k % 4])

    mesh.add_tube(
        [np.array([sx * 3.00, 2.58, sz * 3.00]), np.array([sx * 3.22, 2.88, sz * 3.22])],
        [0.032, 0.028],
        5,
        lambda _s, _i: FILIGREE_DARK,
    )
    return mesh


def build_white_pavilion_roof() -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_PINE, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOOM_CREAM, BLOOM_BLUSH, BLOOM_MAUVE, GOLD_TRIM)

    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            px, pz = sx * 2.77, sz * 2.77
            pot_rings = [
                [np.array([px + r * math.cos(2.0 * math.pi * k / 8), y, pz + r * math.sin(2.0 * math.pi * k / 8)]) for k in range(8)]
                for r, y in ((0.09, 2.48), (0.125, 2.61), (0.145, 2.68))
            ]
            mesh.add_loft(pot_rings, lambda s, _i: CLAY_SHADE if s == 0 else CLAY_LIT)
            for k in range(3):
                ang = 2.0 * math.pi * k / 3.0
                p0 = np.array([px + 0.13 * math.cos(ang), 2.68, pz + 0.13 * math.sin(ang)])
                p1 = np.array([px + 0.02 * math.cos(ang), 2.90, pz + 0.02 * math.sin(ang)])
                mesh.add_tube([p0, p1], [0.008, 0.008], 4, lambda _s, _i: FILIGREE_DARK)
            for k in range(4):
                ang = 2.0 * math.pi * k / 4.0 + 0.4
                mesh.add_octa_cluster(np.array([px + 0.11 * math.cos(ang), 2.72, pz + 0.11 * math.sin(ang)]), 0.09, 0.075, 0.08, leaf_cols[k % 3], yaw=ang)

    mesh.add_prism(_octagon_ring(3.60, 1.28), 2.86, 3.04, FILIGREE_DARK, FILIGREE_WOOD)

    tiers = (
        (3.80, 1.35, 2.88),
        (3.38, 1.22, 3.06),
        (2.45, 0.88, 3.46),
        (1.42, 0.50, 3.92),
        (0.55, 0.20, 4.30),
        (0.14, 0.05, 4.48),
    )
    rings = [
        [np.array([x, y, z], dtype=np.float64) for x, z in _octagon_ring(fh, dc)]
        for fh, dc, y in tiers
    ]
    mesh.add_loft(rings, lambda s, i: (ROOF_WOOD_SHADE if s == 0 else ROOF_WOOD_MID if s < 3 else ROOF_WOOD_TOP) * (0.95 if i % 2 == 0 else 1.04), closed_caps=True)

    finial = [
        [np.array([r * math.cos(2.0 * math.pi * k / 6), y, r * math.sin(2.0 * math.pi * k / 6)]) for k in range(6)]
        for r, y in ((0.12, 4.44), (0.06, 4.52), (0.008, 4.60))
    ]
    mesh.add_loft(finial, lambda _s, _i: GOLD_TRIM)

    for k in range(16):
        ang = 2.0 * math.pi * k / 16.0
        r = 3.05 if k % 2 == 0 else 2.15
        y = 3.12 if k % 2 == 0 else 3.55
        mesh.add_octa_cluster(np.array([r * math.cos(ang), y, r * math.sin(ang)]), 0.22, 0.11, 0.18, leaf_cols[k % 3], yaw=ang)
        if k % 3 == 0:
            mesh.add_octa_cluster(np.array([(r + 0.08) * math.cos(ang), y + 0.08, (r + 0.08) * math.sin(ang)]), 0.08, 0.06, 0.08, bloom_cols[k % 4])

    cx, cz = 2.86, 3.36
    mesh.add_tube([np.array([cx, 2.88, cz]), np.array([cx, 2.76, cz])], [0.012, 0.012], 4, lambda _s, _i: SILVER_BRIGHT)
    mesh.add_prism(regular_ring(cx, cz, 0.095, 8), 2.74, 2.77, SILVER_BRIGHT, SILVER_BRIGHT)
    for k in range(5):
        ang = 2.0 * math.pi * k / 5.0
        tx = cx + 0.072 * math.cos(ang)
        tz = cz + 0.072 * math.sin(ang)
        drop = 2.46 + 0.04 * (k % 3)
        mesh.add_prism(regular_ring(tx, tz, 0.011, 5), drop, 2.74, SILVER_BRIGHT, SILVER_BRIGHT)

    return mesh


def build_marble_harp(herbs: bool = True) -> WatertightMesh:
    mesh = WatertightMesh()

    mesh.add_box(-0.40, 0.0, -0.17, 0.40, 0.14, 0.17, MARBLE_SHADE, MARBLE_MID)
    mesh.add_box(-0.34, 0.14, -0.145, 0.34, 0.26, 0.145, MARBLE_MID, MARBLE_LIT)

    for sx in (-1.0, 1.0) if herbs else ():
        bx0, bx1 = sorted((sx * 0.36, sx * 0.50))
        mesh.add_box(bx0, 0.0, -0.16, bx1, 0.22, 0.16, CLAY_SHADE, SOIL_DARK)
        mesh.add_box(bx0, 0.18, -0.17, bx1, 0.24, 0.17, CLAY_LIT, CLAY_LIT * 1.04)
        for kz in (-0.09, 0.0, 0.09):
            mesh.add_octa_cluster(np.array([0.5 * (bx0 + bx1), 0.29, kz]), 0.05, 0.065, 0.05, LEAF_LIT if kz == 0 else LEAF_MID)

    sound_pts = [
        np.array([-0.28, 0.26, 0.0]),
        np.array([-0.24, 0.76, 0.0]),
        np.array([-0.19, 1.35, 0.0]),
        np.array([-0.11, 1.95, 0.0]),
        np.array([0.02, 2.36, 0.0]),
    ]
    sound_r = [0.13, 0.11, 0.09, 0.072, 0.058]
    mesh.add_tube(sound_pts, sound_r, 8, lambda _s, _i: MARBLE_LIT, up_hint=np.array([0.0, 0.0, 1.0]))

    pillar_pts = [
        np.array([0.28, 0.26, 0.0]),
        np.array([0.30, 0.90, 0.0]),
        np.array([0.33, 1.60, 0.0]),
        np.array([0.32, 2.20, 0.0]),
        np.array([0.28, 2.54, 0.0]),
    ]
    pillar_r = [0.08, 0.062, 0.054, 0.062, 0.072]
    mesh.add_tube(pillar_pts, pillar_r, 8, lambda s, _i: MARBLE_MID if s % 2 == 0 else MARBLE_LIT, up_hint=np.array([0.0, 0.0, 1.0]))
    mesh.add_octa_cluster(np.array([0.28, 2.56, 0.0]), 0.055, 0.04, 0.055, GOLD_TRIM)

    neck_pts = [
        np.array([-0.02, 2.32, 0.0]),
        np.array([0.10, 2.24, 0.0]),
        np.array([0.20, 2.32, 0.0]),
        np.array([0.28, 2.50, 0.0]),
    ]
    mesh.add_tube(neck_pts, [0.054, 0.048, 0.050, 0.058], 6, lambda _s, _i: MARBLE_LIT, up_hint=np.array([0.0, 0.0, 1.0]))

    for k in range(8):
        t = (k + 1) / 9.0
        bx = -0.22 + 0.46 * t
        by = 0.32 + 0.26 * (1.0 - t)
        nx = -0.02 + 0.28 * t
        ny = 2.32 - 0.08 * math.sin(math.pi * t) + 0.16 * t
        mesh.add_tube([np.array([bx, by, 0.0]), np.array([nx, ny, 0.0])], [0.007, 0.007], 4, lambda _s, _i: SILVER_BRIGHT, up_hint=np.array([0.0, 0.0, 1.0]))

    for z_sign in (-1.0, 1.0):
        mesh.add_octa_cluster(np.array([0.0, 0.20, z_sign * 0.145]), 0.07, 0.045, 0.025, GOLD_TRIM)
    return mesh


def build_bridge_hedge() -> WatertightMesh:
    mesh = WatertightMesh()
    leaf_cols = (LEAF_PINE, LEAF_MID, LEAF_LIT)
    bloom_cols = (BLOOM_CREAM, BLOOM_BLUSH)

    mesh.add_box(-1.90, 0.0, -0.30, 1.90, 0.18, 0.30, MARBLE_SHADE, MARBLE_MID)
    mesh.add_box(-1.86, 0.18, -0.26, 1.86, 0.98, 0.26, LEAF_PINE, LEAF_MID)
    mesh.add_box(-1.80, 0.96, -0.20, 1.80, 1.12, 0.20, LEAF_MID, LEAF_LIT)

    for idx, hx in enumerate(np.linspace(-1.66, 1.66, 13)):
        for row, (ry, rz_base) in enumerate(((0.46, 0.24), (0.82, 0.22), (1.08, 0.08))):
            z_off = (1.0 if (idx + row) % 2 == 0 else -1.0) * rz_base
            col = leaf_cols[(idx + row) % 3]
            mesh.add_octa_cluster(np.array([float(hx), ry, max(-0.22, min(0.22, z_off))]), 0.20, 0.16, 0.135, col, yaw=idx * 0.5 + row * 0.4)
            if (idx + row) % 4 == 0:
                bz = max(-0.30, min(0.30, z_off + (0.09 if z_off >= 0 else -0.09)))
                mesh.add_octa_cluster(np.array([float(hx), ry + 0.06, bz]), 0.06, 0.055, 0.055, bloom_cols[(idx // 2) % 2])
    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        PAVILION_PLATFORM_NAME: write_glb(out_dir / f"{PAVILION_PLATFORM_NAME}.glb", build_white_pavilion_platform(), PAVILION_PLATFORM_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        PAVILION_CORNER_NE_NAME: write_glb(out_dir / f"{PAVILION_CORNER_NE_NAME}.glb", build_white_pavilion_corner(1.0, 1.0), PAVILION_CORNER_NE_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        PAVILION_CORNER_NW_NAME: write_glb(out_dir / f"{PAVILION_CORNER_NW_NAME}.glb", build_white_pavilion_corner(-1.0, 1.0), PAVILION_CORNER_NW_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        PAVILION_CORNER_SE_NAME: write_glb(out_dir / f"{PAVILION_CORNER_SE_NAME}.glb", build_white_pavilion_corner(1.0, -1.0), PAVILION_CORNER_SE_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        PAVILION_CORNER_SW_NAME: write_glb(out_dir / f"{PAVILION_CORNER_SW_NAME}.glb", build_white_pavilion_corner(-1.0, -1.0), PAVILION_CORNER_SW_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        PAVILION_ROOF_NAME: write_glb(out_dir / f"{PAVILION_ROOF_NAME}.glb", build_white_pavilion_roof(), PAVILION_ROOF_NAME, "indemma-rivendell-northern-open", roughness=0.84),
        HARP_NAME: write_glb(out_dir / f"{HARP_NAME}.glb", build_marble_harp(), HARP_NAME, "indemma-rivendell-northern-open", roughness=0.45),
        HEDGE_NAME: write_glb(out_dir / f"{HEDGE_NAME}.glb", build_bridge_hedge(), HEDGE_NAME, "indemma-rivendell-northern-open", roughness=0.92),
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
