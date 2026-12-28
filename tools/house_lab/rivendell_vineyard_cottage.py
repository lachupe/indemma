from __future__ import annotations

import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, srgb_hex, write_glb

FOLDER = ROOT / "assets/house_parts/rivendell_landmarks"
OAK = srgb_hex("#825533")
BARK = srgb_hex("#482e20")
CUT = srgb_hex("#ad7c4c")
SLATE = srgb_hex("#667280")
STONE = srgb_hex("#ada590")
GREEN = srgb_hex("#5a8136")
PALE = srgb_hex("#ded5b4")
BACK = -3.50
EAVE = 4.54
RIDGE = 6.27


def vine(m: WatertightMesh, side: int) -> None:
    points = [np.array([side * 2.54, 0.075, -0.42])]
    for i in range(19):
        x = side * (2.54 + 0.08 * math.sin(i * 1.41))
        y = 0.23 + i * 0.22
        z = -0.37 + 0.035 * math.cos(i)
        points.append(np.array([x, y, z]))
        for s in (-1, 1):
            shade = 0.80 + 0.35 * math.cos(i * 0.82 + s)
            m.add_octa_cluster(np.array([x + 0.095 * s, y + 0.04 * s, z]), 0.18, 0.15, 0.105, GREEN * shade, yaw=i * 0.51)
        if i in (4, 9, 15):
            for j in range(3):
                r = 0.09 - j * 0.02
                m.add_octa_cluster(np.array([x, y - 0.08 * j, z + 0.09]), r, r, r, srgb_hex("#843149"))
    m.add_tube(points, [0.038] * len(points), 5, lambda _s, _i: BARK)


def lancet(x: float, y: float, radius: float, spring: float, tip: float) -> list[tuple[float, float]]:
    shoulder = spring + (tip - spring) * 0.52
    return [(x - radius, y), (x + radius, y), (x + radius, spring),
            (x + radius * 0.76, shoulder), (x, tip), (x - radius * 0.76, shoulder), (x - radius, spring)]


def window(m: WatertightMesh) -> None:
    glass = srgb_hex("#4c777e")
    m.add_extruded_xy(lancet(2.05, 1.51, 0.34, 2.26, 2.76), -0.54, -0.42, PALE)
    for x in (1.91, 2.19):
        m.add_extruded_xy(lancet(x, 1.58, 0.116, 2.13, 2.37), -0.44, -0.405, glass)

    def ring(radius: float) -> list[tuple[float, float]]:
        return [(2.05 + radius * math.cos(t), 2.46 + radius * math.sin(t))
                for t in (math.tau * i / 16 for i in range(16))]

    m.add_extruded_xy(ring(0.135), -0.43, -0.37, PALE)
    m.add_extruded_xy(ring(0.104), -0.38, -0.36, glass)
    m.add_extruded_xy([(2.05, 2.35), (2.10, 2.45), (2.05, 2.54), (2.00, 2.45)], -0.365, -0.34, PALE)
    m.add_box(1.67, 1.45, -0.56, 2.41, 1.56, -0.28, PALE)


def wing(side: int) -> WatertightMesh:
    m = WatertightMesh()
    a, b = sorted((side * 1.68, side * 2.68))
    x = side * 2.54
    m.add_box(a, 0.0, BACK + 0.38, b, 0.65, -0.44, STONE)
    m.add_box(a + 0.025, 0.60, BACK + 0.41, b - 0.025, EAVE, -0.55, BARK)
    for i in range(13):
        y = 0.62 + 0.30 * i
        m.add_box(a, y, BACK + 0.40, b, y + 0.286, -0.51, OAK * (1.0 + 0.11 * math.sin(2.7 * i)))
    for z in (-0.57, BACK + 0.61):
        m.add_box(x - 0.19, 0.0, z - 0.19, x + 0.19, 0.68, z + 0.19, STONE)
        m.add_box(x - 0.16, 0.64, z - 0.16, x + 0.16, EAVE + 0.05, z + 0.16, PALE)
        for y in (0.66, 3.99, 4.28):
            m.add_box(x - 0.20, y, z - 0.20, x + 0.20, y + 0.10, z + 0.20, PALE * 0.78)
    if side == 1:
        window(m)
    vine(m, side)
    return m


def roof() -> WatertightMesh:
    m = WatertightMesh()
    m.add_box(-2.75, 4.02, BACK - 0.53, 2.75, EAVE, -0.35, BARK)
    m.add_box(-2.79, 4.11, -0.38, 2.79, 4.23, -0.27, CUT)
    triangle = [(-2.76, EAVE - 0.03), (2.76, EAVE - 0.03), (0.0, RIDGE)]
    m.add_extruded_xy(triangle, BACK - 0.49, -0.44, OAK)
    for x in (-1.6, -0.8, 0.0, 0.8, 1.6):
        m.add_box(x - 0.07, 4.48, -0.46, x + 0.07, RIDGE - abs(x) * 0.61, -0.37, CUT)
    for s in (-1, 1):
        brace = [(s * 0.15, 4.52), (s * 1.24, 5.34), (s * 1.24, 5.50), (s * 0.02, 4.58)]
        m.add_extruded_xy(brace, -0.46, -0.365, CUT)
        for i in range(8):
            x0, x1 = s * 0.36 * (i - 0.035), s * 0.36 * (i + 1.045)
            y0, y1 = RIDGE - abs(x0) * 0.61, RIDGE - abs(x1) * 0.61
            row = [(x0, y0 - 0.13), (x1, y1 - 0.13), (x1, y1 + 0.10), (x0, y0 + 0.055)]
            m.add_extruded_xy(row, BACK - 0.72, 0.12, SLATE * (1.0 - 0.09 * (i % 3)))
    m.add_box(-0.15, RIDGE - 0.08, BACK - 0.73, 0.15, 6.44, 0.16, SLATE * 1.12)
    m.add_box(-2.28, 4.52, -3.1, -1.78, 6.09, -2.54, STONE)
    m.add_box(-2.34, 6.01, -3.16, -1.72, 6.17, -2.48, SLATE)
    m.add_box(-2.21, 6.165, -3.02, -1.85, 6.183, -2.62, BARK * 0.2)
    return m


def generate(folder: Path) -> dict:
    parts = {"west": wing(-1), "east": wing(1), "roof": roof()}
    return {key: write_glb(folder / f"vineyard-cottage-{key}.glb", mesh, f"vineyard-cottage-{key}",
                           "indemma-rivendell-vineyard-cottage") for key, mesh in parts.items()}


if __name__ == "__main__":
    generate(FOLDER)
