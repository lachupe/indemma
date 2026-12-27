from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

MODEL = ROOT / "assets/house_parts/tharbad/merchant-vessel.glb"
HULL_LENGTH = 6.4
WATERLINE = 0.48
STATIONS = ((-3.00, 0.13), (-2.82, 0.43), (-2.42, 0.79), (-1.88, 1.01), (-1.20, 1.15), (-0.45, 1.21),
            (0.32, 1.20), (1.13, 1.10), (1.87, 0.89), (2.43, 0.63), (2.82, 0.32), (3.10, 0.06))
WOOD = tuple(srgb_hex(c) for c in ("#594333", "#735337", "#846245", "#976f47", "#ad865a"))
DARK = srgb_hex("#3d3026")
TAR = srgb_hex("#44372c")
IRON = srgb_hex("#5a5550")
ROPE = srgb_hex("#978064")
CANVAS = srgb_hex("#c7b995")
CANVAS_SHADE = srgb_hex("#9f9376")


def hull_ring(y: float, beam: float, side: float) -> list[np.ndarray]:
    return [np.array([side * x * beam, y + 0.18 * (abs(z) / 3.10) ** 4, z]) for z, x in STATIONS]


def line(mesh: WatertightMesh, points: list[tuple[float, float, float] | np.ndarray], radius: float, colour: np.ndarray, sides: int = 6) -> None:
    mesh.add_tube([np.asarray(point, dtype=float) for point in points], [radius] * len(points), sides, lambda _s, _i: colour)


def cargo_barrel(mesh: WatertightMesh, x: float, z: float, base: float, radius: float, height: float) -> None:
    rings = [[np.array([px, base + h * height, pz]) for px, pz in regular_ring(x, z, radius * r, 10)]
             for h, r in ((0.0, 0.83), (0.2, 0.97), (0.5, 1.0), (0.8, 0.97), (1.0, 0.83))]
    mesh.add_loft(rings, lambda _s, i: WOOD[1 + i % 3])
    for y, r in ((0.16, 0.99), (0.78, 0.99)):
        mesh.add_prism(regular_ring(x, z, radius * r, 10), base + y * height, base + y * height + 0.035, IRON)


def cargo_crate(mesh: WatertightMesh, x: float, z: float, width: float, depth: float, base: float) -> None:
    top = base + 0.43
    mesh.add_box(x - width / 2, base, z - depth / 2, x + width / 2, top, z + depth / 2, WOOD[2])
    for sign in (-1, 1):
        rail = x + sign * (width / 2 - 0.065)
        mesh.add_box(rail - 0.036, base + 0.015, z - depth / 2 - 0.025, rail + 0.036, top + 0.035, z + depth / 2 + 0.025, WOOD[4])
    for shift in (-0.25, 0.0, 0.25):
        seam = x + shift * width
        mesh.add_box(seam - 0.007, top, z - depth / 2 + 0.02, seam + 0.007, top + 0.007, z + depth / 2 - 0.02, DARK)


def hull(mesh: WatertightMesh) -> None:
    tiers = ((0.05, 0.19), (0.20, 0.59), (WATERLINE, 0.88), (0.73, 1.0), (0.98, 1.0), (1.22, 0.93))
    rings = [hull_ring(y, beam, 1.0) + hull_ring(y, beam, -1.0)[::-1] for y, beam in tiers]
    mesh.add_loft(rings, lambda s, i: (TAR if s < 2 else WOOD[s - 2]) * (0.93 + 0.07 * math.cos(i * 1.9)))
    for side in (-1.0, 1.0):
        for y, beam in tiers[2:-1]:
            line(mesh, hull_ring(y, beam, side), 0.022, DARK, 5)
        line(mesh, hull_ring(1.25, 0.94, side), 0.065, WOOD[4], 6)
        line(mesh, hull_ring(1.11, 0.99, side), 0.04, DARK, 5)
        for z, width in STATIONS[2:-2]:
            y = 1.18 + 0.18 * (abs(z) / 3.1) ** 4
            line(mesh, [(side * width * 0.86, 0.95, z), (side * width * 0.88, y + 0.03, z)], 0.04, WOOD[4], 5)
    for z, width in STATIONS[2:-2]:
        mesh.add_box(-width * 0.78, 1.22, z - 0.15, width * 0.78, 1.245, z + 0.15, WOOD[3], WOOD[4])
    for x in (-0.42, -0.21, 0.0, 0.21, 0.42):
        line(mesh, [(x, 1.246, -1.7), (x, 1.246, 1.7)], 0.008, DARK, 4)
    line(mesh, [(0, 0.06, 2.92), (0, 0.35, 3.07), (0, 0.95, 3.18), (0, 1.53, 3.18)], 0.065, DARK)
    line(mesh, [(0, 0.08, -2.96), (0, 0.40, -3.07), (0, 1.36, -3.08)], 0.07, DARK)
    mesh.add_extruded_zy([(-3.18, 0.17), (-2.99, 0.12), (-2.92, 0.75), (-3.03, 1.40), (-3.14, 1.38)], -0.055, 0.055, WOOD[1])
    line(mesh, [(0, 1.42, -3.09), (0, 1.56, -2.65), (0.03, 1.52, -2.37)], 0.05, WOOD[3])
    mesh.add_box(-0.49, 1.245, -0.92, 0.49, 1.43, 0.37, WOOD[1], WOOD[3])
    for z in np.linspace(-0.80, 0.24, 6):
        mesh.add_box(-0.45, 1.43, z - 0.009, 0.45, 1.438, z + 0.009, DARK)
    cargo_crate(mesh, -0.42, 1.47, 0.57, 0.64, 1.245)
    cargo_crate(mesh, 0.37, 1.53, 0.53, 0.52, 1.245)
    cargo_barrel(mesh, -0.48, -1.51, 1.245, 0.25, 0.55)
    cargo_barrel(mesh, 0.48, -1.61, 1.245, 0.23, 0.50)
    for sx in (-1.0, 1.0):
        for z in (-2.05, 2.05):
            x = sx * 0.66
            mesh.add_box(x - 0.07, 1.23, z - 0.07, x + 0.07, 1.43, z + 0.07, DARK)
            line(mesh, [(x - 0.12, 1.43, z), (x + 0.12, 1.43, z)], 0.04, WOOD[3])
            points = [(x + (0.105 + 0.0025 * k) * math.cos(k * math.pi / 6), 1.46 - 0.0015 * k,
                       z + (0.105 + 0.0025 * k) * math.sin(k * math.pi / 6)) for k in range(24)]
            line(mesh, points, 0.018, ROPE, 5)


def rig(mesh: WatertightMesh) -> None:
    z = 0.57
    mast = [np.array([0.0, y, z + shift]) for y, shift in ((1.24, 0.0), (2.0, 0.0), (3.55, -0.035), (4.72, -0.07))]
    mesh.add_tube(mast, [0.115, 0.102, 0.075, 0.043], 10, lambda _s, i: WOOD[2 + i % 2])
    for y, radius in ((1.26, 0.18), (1.53, 0.12), (3.54, 0.09), (4.61, 0.064)):
        mesh.add_prism(regular_ring(0, z, radius, 10), y, y + 0.06, IRON)
    line(mesh, [(-1.16, 3.79, z - 0.12), (0, 3.83, z - 0.12), (1.16, 3.79, z - 0.12)], 0.06, WOOD[3], 8)
    rings = []
    for i, x in enumerate(np.linspace(-1.03, 1.03, 21)):
        bulge = 0.102 + 0.028 * math.cos(i * 1.4) + 0.015 * math.sin(i * 2.2)
        middle = 3.65 - 0.045 * abs(math.sin(i * math.pi / 4))
        rings.append([np.array([x, middle + bulge * math.cos(a), z - 0.12 + bulge * math.sin(a)]) for a in np.arange(10) * math.pi / 5])
    mesh.add_loft(rings, lambda s, i: (CANVAS if i % 4 else CANVAS_SHADE) * (0.95 + 0.05 * math.cos(s)))
    for x in (-0.87, -0.55, -0.22, 0.22, 0.55, 0.87):
        tie = [(x, 3.65 + 0.135 * math.cos(a), z - 0.12 + 0.135 * math.sin(a)) for a in np.linspace(0.0, 2 * math.pi, 11)]
        tie[-1] = (x + 0.01, tie[-1][1], tie[-1][2])
        line(mesh, tie, 0.012, ROPE, 5)
    for sx in (-1.0, 1.0):
        line(mesh, [(0, 4.59, z - 0.06), (sx * 1.08, 3.79, z - 0.12)], 0.015, ROPE, 5)
        for anchor in (-0.7, 0.67):
            line(mesh, [(0, 4.34, z - 0.06), (sx * 0.96, 1.32, anchor)], 0.018, ROPE, 5)
            mesh.add_prism(regular_ring(sx * 0.96, anchor, 0.06, 6), 1.22, 1.35, DARK)
    line(mesh, [(0, 4.64, z - 0.06), (0, 1.50, 2.99)], 0.019, ROPE, 5)
    line(mesh, [(0, 4.64, z - 0.06), (0, 1.49, -2.60)], 0.019, ROPE, 5)


def build() -> WatertightMesh:
    mesh = WatertightMesh()
    hull(mesh)
    rig(mesh)
    return mesh


def generate(path: Path = MODEL) -> dict:
    return write_glb(path, build(), "tharbad-merchant-vessel", "indemma-tharbad-vessel", roughness=0.86)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=MODEL)
    print(generate(parser.parse_args().out))
