from __future__ import annotations

import argparse
import math
import random
from collections.abc import Callable
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, srgb_hex, write_glb

OUT_DIR = ROOT / "assets" / "house_parts" / "smial"
GENERATOR = "tools/house_lab/smial_things.py"
STAVES = tuple(srgb_hex(tone) for tone in ("#7a5433", "#6d4a2d", "#84603c", "#745031", "#694428"))
HEAD, OAK, OAK_DARK = srgb_hex("#8a6640"), srgb_hex("#6b4a2f"), srgb_hex("#4d3524")
IRON, BRASS, CORK = srgb_hex("#3a3836"), srgb_hex("#a5823f"), srgb_hex("#a88760")
GLASS, GLASS_LIP, DREGS = srgb_hex("#c3d2cf"), srgb_hex("#e2ebe8"), srgb_hex("#5e1220")
BOTTLES = tuple(srgb_hex(tone) for tone in ("#23331f", "#2c3a24", "#3a2a1c"))
SCARLET = srgb_hex("#a3161d")
Turn = Callable[[float, float, float], np.ndarray]


def turned(mesh: WatertightMesh, place: Turn, outline: list[tuple[float, float]], sides: int, tone: Callable[[int, int], np.ndarray]) -> None:
    """A round body about the z of `place`: `outline` holds (radius, along)."""
    rings = [[place(r * math.cos(math.tau * k / sides), r * math.sin(math.tau * k / sides), at) for k in range(sides)] for r, at in outline]
    mesh.add_loft(rings, tone)


def cask(mesh: WatertightMesh, x: float, y: float, radius: float, length: float, lot: random.Random) -> None:
    """A cask on its side, its head to the front (-z), a bung on top and a tap low in the head."""
    roll = lot.uniform(0.0, 0.3)
    tones = [STAVES[lot.randrange(len(STAVES))] * lot.uniform(0.9, 1.06) for _ in range(20)]

    def place(u: float, v: float, w: float) -> np.ndarray:
        c, s = math.cos(roll), math.sin(roll)
        return np.array([x + c * u - s * v, y + s * u + c * v, w])

    half = length / 2
    belly = [(radius * (1.0 - 0.17 * (at / half) ** 2), at) for at in np.linspace(-half, half, 9)]
    turned(mesh, place, belly, 20, lambda _ring, k: tones[k % 20])
    for at in (-0.86, -0.42, 0.42, 0.86):
        low, high = at * half - 0.022, at * half + 0.022
        line = [(radius * (1.0 - 0.17 * (spot / half) ** 2) + off, spot) for spot, off in ((low, -0.01), (low, 0.012), (high, 0.012), (high, -0.01))]
        turned(mesh, place, line, 20, lambda _ring, _k: IRON)
    end = radius * 0.83
    turned(mesh, place, [(end - 0.045, -half - 0.012), (end - 0.045, -half + 0.02)], 20, lambda _ring, k: HEAD * (0.93 + 0.07 * ((k // 2) % 2)))
    mesh.add_box(x - 0.022, y - end * 0.62, -half - 0.11, x + 0.022, y - end * 0.62 + 0.044, -half + 0.01, BRASS)
    mesh.add_box(x - 0.012, y - end * 0.62 + 0.03, -half - 0.085, x + 0.012, y - end * 0.62 + 0.12, -half - 0.055, BRASS)
    mesh.add_prism([(x + 0.035 * math.cos(math.tau * k / 8), 0.035 * math.sin(math.tau * k / 8)) for k in range(8)], y + radius - 0.02, y + radius + 0.03, CORK)


def cask_stack() -> WatertightMesh:
    """Three casks on a cradle and two in the hollows over them."""
    mesh, lot = WatertightMesh(), random.Random("cherry")
    radius, length, step, foot = 0.38, 0.98, 0.82, 0.12
    for z in (-0.30, 0.30):
        mesh.add_box(-1.28, 0.0, z - 0.06, 1.28, foot + 0.05, z + 0.06, OAK_DARK)
        for k in range(4):
            x = -1.5 * step + k * step
            mesh.add_extruded_xy([(x - 0.12, foot + 0.04), (x + 0.12, foot + 0.04), (x, foot + 0.27)], z - 0.055, z + 0.055, OAK)
    for k in range(3):
        cask(mesh, (k - 1) * step, foot + 0.05 + radius, radius, length, lot)
    lift = math.sqrt((2 * radius + 0.012) ** 2 - (step / 2) ** 2)
    for k in range(2):
        cask(mesh, (k - 0.5) * step, foot + 0.05 + radius + lift, radius, length, lot)
    return mesh


def wine_rack() -> WatertightMesh:
    """An oak rack of square holes with bottles lying in most of them."""
    mesh, lot = WatertightMesh(), random.Random("rack")
    wide, high, deep, cols, rows = 1.70, 1.66, 0.38, 9, 8
    post, foot = 0.07, 0.14
    for side in (-1, 1):
        for z in (-1, 1):
            x, at = side * (wide / 2 - post / 2), z * (deep / 2 - post / 2)
            mesh.add_box(x - post / 2, 0.0, at - post / 2, x + post / 2, high, at + post / 2, OAK_DARK)
    mesh.add_box(-wide / 2 - 0.04, high, -deep / 2 - 0.04, wide / 2 + 0.04, high + 0.05, deep / 2 + 0.04, OAK)
    left, right, top = -wide / 2 + post, wide / 2 - post, high - 0.02
    across, up = (right - left) / cols, (top - foot) / rows
    for row in range(rows + 1):
        y = foot + row * up
        for z in (-0.13, 0.13):
            mesh.add_box(left - 0.01, y - 0.011, z - 0.02, right + 0.01, y + 0.011, z + 0.02, OAK)
    for col in range(1, cols):
        x = left + col * across
        for z in (-0.17, 0.09):
            mesh.add_box(x - 0.009, foot + 0.004, z, x + 0.009, top - 0.004, z + 0.018, OAK)
    for row in range(rows):
        for col in range(cols):
            if lot.random() < 0.18:
                continue
            tone = BOTTLES[lot.randrange(3)] * lot.uniform(0.85, 1.2)
            x, y = left + (col + 0.5) * across, foot + row * up + 0.012 + 0.043

            def place(u: float, v: float, w: float, x: float = x, y: float = y) -> np.ndarray:
                return np.array([x + u, y + v, w])

            turned(mesh, place, [(0.018, -0.215), (0.018, -0.12), (0.042, -0.06), (0.042, 0.15)], 8, lambda ring, _k, tone=tone: CORK if ring == 0 else tone)
    return mesh


def glass(mesh: WatertightMesh, x: float, z: float, tall: float, used: bool) -> None:
    line = [(0.034, 0.0), (0.034, 0.006), (0.006, 0.014), (0.006, tall * 0.48), (0.026, tall * 0.58), (0.036, tall * 0.76), (0.031, tall), (0.027, tall), (0.030, tall * 0.76), (0.012, tall * 0.60)]

    def place(u: float, v: float, w: float) -> np.ndarray:
        return np.array([x + u, w, z + v])

    turned(mesh, place, line, 10, lambda ring, _k: GLASS_LIP if ring in (5, 6) else DREGS if used and ring >= 8 else GLASS)


def wine_glasses() -> WatertightMesh:
    """Empty glasses left on a floor, more than two hobbits need."""
    mesh, lot = WatertightMesh(), random.Random("glasses")
    spots: list[tuple[float, float]] = []
    while len(spots) < 17:
        spot = (lot.uniform(-0.48, 0.48), lot.uniform(-0.30, 0.30))
        if all(math.dist(spot, other) > 0.13 for other in spots):
            spots.append(spot)
    for x, z in spots:
        glass(mesh, x, z, lot.uniform(0.15, 0.18), lot.random() < 0.6)
    return mesh


def scarlet_blanket() -> WatertightMesh:
    """A large wool blanket thrown down in folds."""
    mesh = WatertightMesh()
    cols, rows = 34, 24
    lot = random.Random("blanket")
    waves = [(lot.uniform(2.0, 7.0), lot.uniform(-5.0, 5.0), lot.uniform(0.0, math.tau), lot.uniform(0.3, 1.0)) for _ in range(7)]

    def spot(i: int, j: int) -> tuple[float, float, float]:
        u, v = i / cols * 2 - 1, j / rows * 2 - 1
        x = u * (0.78 + 0.05 * math.sin(3.1 * v + 0.6)) + 0.05 * math.sin(5.0 * v)
        z = v * (0.56 + 0.06 * math.sin(2.7 * u + 1.9)) + 0.04 * math.sin(4.3 * u)
        fold = sum(size * math.sin(a * x * 1.6 + b * z * 1.6 + turn) for a, b, turn, size in waves) / 3.0
        heap = math.exp(-((x + 0.12) ** 2 / 0.22 + (z - 0.05) ** 2 / 0.12))
        hem = min(1.0, (1.0 - max(abs(u), abs(v))) * 5.0)
        return x, 0.022 + (0.075 * heap + 0.032 * (0.6 + fold) * (0.35 + 0.9 * heap)) * hem, z

    top = [[np.array(spot(i, j)) for i in range(cols + 1)] for j in range(rows + 1)]
    top = [[np.array((p[0], max(p[1], 0.016), p[2])) for p in line] for line in top]
    foot = [[np.array((p[0], 0.0, p[2])) for p in line] for line in top]
    tris = []
    for j in range(rows):
        for i in range(cols):
            edge = min(i, j, cols - 1 - i, rows - 1 - j)
            tone = SCARLET * (0.72 + 2.2 * float(np.mean([top[j][i][1], top[j + 1][i + 1][1]])) + 0.05 * ((i + j) % 2)) * (0.78 if edge == 1 else 1.0)
            a, b, c, d = top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i]
            tris += [(a, c, b, tone), (a, d, c, tone)]
            a, b, c, d = foot[j][i], foot[j][i + 1], foot[j + 1][i + 1], foot[j + 1][i]
            tris += [(a, b, c, SCARLET * 0.5), (a, c, d, SCARLET * 0.5)]
    rim = [(0, i) for i in range(cols)] + [(j, cols) for j in range(rows)] + [(rows, i) for i in range(cols, 0, -1)] + [(j, 0) for j in range(rows, 0, -1)]
    for (j, i), (n, m) in zip(rim, [*rim[1:], rim[0]], strict=True):
        tris += [(top[j][i], top[n][m], foot[n][m], SCARLET * 0.7), (top[j][i], foot[n][m], foot[j][i], SCARLET * 0.7)]
    mesh.add_solid(tris)
    return mesh


SPECS: tuple[tuple[str, str, str, Callable[[], WatertightMesh]], ...] = (
    ("smial_cask_stack", "cask-stack.glb", "block", cask_stack),
    ("smial_wine_rack", "wine-rack.glb", "block", wine_rack),
    ("smial_wine_glasses", "wine-glasses.glb", "block", wine_glasses),
    ("smial_scarlet_blanket", "scarlet-blanket.glb", "block", scarlet_blanket),
)


def generate(out_dir: Path = OUT_DIR) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    return [write_glb(out_dir / file, build(), key, GENERATOR, roughness=0.35 if "glass" in key else 0.88) | {"key": key, "file": file, "shape": shape} for key, file, shape, build in SPECS]


def main() -> None:
    parser = argparse.ArgumentParser(description="What the words of the cosy smial's cellar name and no pack has")
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    for row in generate(parser.parse_args().out):
        print(row["key"], row["triangles"], [round(v, 4) for v in row["size"]])


if __name__ == "__main__":
    main()
