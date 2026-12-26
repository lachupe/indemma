from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import (
    ROOT,
    WatertightMesh,
    srgb_hex,
    write_glb,
)

OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_residual_c"
GENERATOR = "tools/house_lab/rivendell_residual_c.py"

MARBLE_WHITE = srgb_hex("#ebe8e1")
MARBLE_VEIN = srgb_hex("#cfc9be")
BRONZE = srgb_hex("#8d6b3c")
GILDED_GOLD = srgb_hex("#cfa44a")
GOLD_BRIGHT = srgb_hex("#e4c062")
MIRROR_SILVER = srgb_hex("#c9d8e2")
MIRROR_SHEEN = srgb_hex("#e6f1f7")
PAINT_SKY = srgb_hex("#354d66")
PAINT_PEAK = srgb_hex("#222b36")
PAINT_SUN = srgb_hex("#d9a94e")
PAINT_BANNER = srgb_hex("#8c312b")
SILVER_BRIGHT = srgb_hex("#d4dce2")
CANDLE_WAX = srgb_hex("#f2ecdc")
CANDLE_GLOW = srgb_hex("#ffe29a")
CRYSTAL_PRISM = srgb_hex("#d6ecff")


def _ring_xz(cx: float, cz: float, rx: float, rz: float, sides: int = 12) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.tau * i / sides), cz + rz * math.sin(math.tau * i / sides)) for i in range(sides)]


def _add_collar(mesh: WatertightMesh, cx: float, cz: float, y0: float, y1: float, radius: float, col: np.ndarray, sides: int = 10) -> None:
    mesh.add_prism(_ring_xz(cx, cz, radius, radius, sides), y0, y1, col, col * 0.94, col * 0.85)


def _add_rod(mesh: WatertightMesh, p0: tuple[float, float, float], p1: tuple[float, float, float], rad: float, col: np.ndarray, sides: int = 6) -> None:
    mesh.add_tube(
        [np.array(p0, dtype=np.float64), np.array(p1, dtype=np.float64)],
        [rad, rad],
        sides,
        lambda _s, _i, c=col: c,
    )


def build_mirror_arcade() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-0.84, 0.02, -0.06, 0.84, 3.30, 0.04, MARBLE_VEIN)
    mesh.add_box(-0.88, 0.0, -0.04, 0.88, 0.22, 0.20, MARBLE_WHITE, MARBLE_WHITE, MARBLE_VEIN)
    mesh.add_box(-0.85, 0.21, -0.03, 0.85, 0.36, 0.16, MARBLE_VEIN)
    mesh.add_box(-0.86, 0.35, -0.02, 0.86, 0.44, 0.185, GILDED_GOLD)
    for sx in (-1.0, 1.0):
        px0 = -0.88 if sx < 0 else 0.68
        px1 = -0.68 if sx < 0 else 0.88
        cx = sx * 0.78
        mesh.add_box(px0, 0.435, -0.015, px1, 2.94, 0.17, MARBLE_WHITE)
        for dx in (-0.055, 0.0, 0.055):
            mesh.add_box(cx + dx - 0.014, 0.50, 0.162, cx + dx + 0.014, 2.86, 0.195 + (0.008 if dx == 0.0 else 0.0), MARBLE_VEIN)
        mesh.add_box(px0 + 0.008, 2.93, -0.01, px1 - 0.008, 3.05, 0.21, GILDED_GOLD)
    mesh.add_box(-0.67, 0.445, 0.035, 0.67, 2.97, 0.095, MIRROR_SILVER)
    for idx, (x0, y0, x1, y1, z1) in enumerate((
        (-0.56, 0.78, -0.10, 1.98, 0.106),
        (-0.34, 1.38, 0.26, 2.52, 0.114),
        (0.08, 0.90, 0.52, 1.84, 0.110),
    )):
        pts = [
            np.array([x0, y0, z1 - 0.006], dtype=np.float64),
            np.array([x1, y1, z1 - 0.006], dtype=np.float64),
        ]
        mesh.add_tube(pts, [0.022 + 0.002 * idx, 0.018], 6, lambda _s, _i: MIRROR_SHEEN)
    arch_pts = [
        np.array([-0.74 * math.cos(math.pi * i / 12.0), 2.96 + 0.46 * math.sin(math.pi * i / 12.0), 0.155], dtype=np.float64)
        for i in range(13)
    ]
    mesh.add_tube(arch_pts, [0.085] * len(arch_pts), 8, lambda s, _i: GILDED_GOLD if s % 2 == 0 else BRONZE)
    mesh.add_box(-0.88, 3.045, -0.03, 0.88, 3.16, 0.20, MARBLE_WHITE)
    mesh.add_box(-0.18, 3.30, 0.08, 0.18, 3.50, 0.24, GOLD_BRIGHT)
    mesh.add_octa_cluster(np.array([0.0, 3.32, 0.19], dtype=np.float64), 0.14, 0.12, 0.05, BRONZE, yaw=0.0)
    return mesh


def build_victory_painting() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-1.02, 0.02, -0.06, 1.02, 2.22, 0.04, MARBLE_VEIN)
    mesh.add_box(-1.05, 0.0, -0.03, 1.05, 0.14, 0.13, GILDED_GOLD)
    mesh.add_box(-1.05, 2.11, -0.03, 1.05, 2.25, 0.13, GILDED_GOLD)
    mesh.add_box(-1.04, 0.145, -0.02, -0.90, 2.105, 0.12, BRONZE)
    mesh.add_box(0.90, 0.145, -0.02, 1.04, 2.105, 0.12, BRONZE)
    mesh.add_box(-0.89, 0.15, 0.035, 0.89, 2.10, 0.075, PAINT_SKY)
    for idx, (px0, px1, py1, zf) in enumerate((
        (-0.86, -0.18, 1.18, 0.092),
        (-0.28, 0.42, 1.46, 0.088),
        (0.24, 0.86, 1.10, 0.096),
    )):
        mesh.add_box(px0, 0.16 + 0.008 * idx, 0.064 + 0.006 * idx, px1, py1, zf, PAINT_PEAK)
    for idx in range(5):
        ang = 0.25 + idx * 0.22
        pts = [
            np.array([0.0, 1.38, 0.105 + idx * 0.004], dtype=np.float64),
            np.array([math.cos(ang) * 0.72, 1.38 + math.sin(ang) * 0.56, 0.105 + idx * 0.004], dtype=np.float64),
        ]
        mesh.add_tube(pts, [0.028, 0.012], 6, lambda _s, _i: PAINT_SUN)
    for sx, top_y, z_off in ((-0.54, 1.82, 0.128), (-0.12, 1.94, 0.136), (0.38, 1.86, 0.144)):
        _add_rod(mesh, (sx, 0.22, z_off), (sx, top_y, z_off), 0.020, SILVER_BRIGHT, 6)
        mesh.add_box(sx + 0.015, top_y - 0.54, z_off - 0.016, sx + 0.28, top_y - 0.14, z_off + 0.018, PAINT_BANNER)
        mesh.add_octa_cluster(np.array([sx, top_y + 0.04, z_off], dtype=np.float64), 0.036, 0.08, 0.028, GOLD_BRIGHT, yaw=0.0)
    return mesh


def build_grand_chandelier() -> WatertightMesh:
    mesh = WatertightMesh()
    _add_collar(mesh, 0.0, 0.0, 1.30, 1.40, 0.22, BRONZE, 12)
    _add_collar(mesh, 0.0, 0.0, 0.28, 1.32, 0.045, GILDED_GOLD, 10)
    mesh.add_octa_cluster(np.array([0.0, 0.14, 0.0], dtype=np.float64), 0.11, 0.14, 0.11, CRYSTAL_PRISM, yaw=0.2)
    _add_collar(mesh, 0.0, 0.0, 0.0, 0.08, 0.042, GOLD_BRIGHT, 8)
    for ring_y, rad, tube_r, spokes, count, candle_h in (
        (0.42, 1.04, 0.052, 4, 8, 0.20),
        (0.84, 0.62, 0.044, 4, 4, 0.18),
    ):
        hoop_pts = [
            np.array([
                rad * math.cos(math.tau * i / 16.0),
                ring_y + 0.004 * (i % 3),
                rad * math.sin(math.tau * i / 16.0),
            ], dtype=np.float64)
            for i in range(16)
        ]
        mesh.add_tube(hoop_pts, [tube_r] * len(hoop_pts), 8, lambda s, _i: GILDED_GOLD if s % 2 == 0 else BRONZE)
        for k in range(spokes):
            ang = math.tau * k / spokes + (0.0 if rad > 0.8 else math.pi * 0.25)
            ca, sa = math.cos(ang), math.sin(ang)
            _add_rod(mesh, (ca * 0.04, ring_y, sa * 0.04), (ca * rad, ring_y, sa * rad), 0.024, BRONZE, 6)
            _add_rod(mesh, (ca * rad, ring_y + 0.03, sa * rad), (ca * 0.12, 1.28, sa * 0.12), 0.016, GILDED_GOLD, 6)
        for c_idx in range(count):
            ang = math.tau * c_idx / count + (0.0 if count == 8 else math.pi * 0.25)
            cx = (rad + 0.02) * math.cos(ang)
            cz = (rad + 0.02) * math.sin(ang)
            _add_collar(mesh, cx, cz, ring_y + 0.02, ring_y + 0.08, 0.062, BRONZE, 8)
            _add_collar(mesh, cx, cz, ring_y + 0.075, ring_y + 0.075 + candle_h, 0.036, CANDLE_WAX, 8)
            mesh.add_octa_cluster(
                np.array([cx, ring_y + 0.12 + candle_h, cz], dtype=np.float64),
                0.038,
                0.065,
                0.038,
                CANDLE_GLOW,
                yaw=ang,
            )
    return mesh


SPECS: dict[str, list[tuple[str, str, str, object]]] = {
    "C1": [
        ("rivendell_mirror_arcade", "mirror-arcade.glb", "panel", build_mirror_arcade),
        ("rivendell_victory_painting", "victory-painting.glb", "panel", build_victory_painting),
        ("rivendell_grand_chandelier", "grand-chandelier.glb", "item", build_grand_chandelier),
    ],
}


def generate(out_dir: Path = OUT_DIR, batches: tuple[str, ...] | None = None) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    selected = sorted(SPECS) if batches is None else list(batches)
    reports: list[dict] = []
    for batch in selected:
        for key, fname, shape, builder in SPECS[batch]:
            mesh = builder()
            path = out_dir / fname
            info = write_glb(path, mesh, key, GENERATOR, roughness=0.88)
            info["key"] = key
            info["file"] = fname
            info["shape"] = shape
            info["batch"] = batch
            reports.append(info)
    return reports


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    parser.add_argument("--batch", action="append", default=None)
    args = parser.parse_args()
    batches = tuple(args.batch) if args.batch else None
    for row in generate(args.out, batches):
        size = [round(b - a, 4) for a, b in zip(row["min"], row["max"], strict=True)]
        print(f"{row['key']} -> {row['file']} tris={row['triangles']} size={size}")


if __name__ == "__main__":
    main()
