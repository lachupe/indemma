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
ROUND, HOOP = 16, 0.012
STEPS, CLIMB, STAIR_OUT = 18, 4.6, 1.5
GUARD_OPEN = 26.0
Turn = Callable[[float, float, float], np.ndarray]


def turned(mesh: WatertightMesh, place: Turn, outline: list[tuple[float, float]], sides: int, tone: Callable[[int, int], np.ndarray]) -> None:
    rings = [[place(r * math.cos(math.tau * k / sides), r * math.sin(math.tau * k / sides), at) for k in range(sides)] for r, at in outline]
    mesh.add_loft(rings, tone)


def cask(mesh: WatertightMesh, x: float, y: float, radius: float, length: float, lot: random.Random) -> None:
    roll = lot.uniform(0.0, 0.3)
    tones = [STAVES[lot.randrange(len(STAVES))] * lot.uniform(0.9, 1.06) for _ in range(ROUND)]

    def place(u: float, v: float, w: float) -> np.ndarray:
        c, s = math.cos(roll), math.sin(roll)
        return np.array([x + c * u - s * v, y + s * u + c * v, w])

    half = length / 2

    def belly(at: float) -> float:
        return radius * (1.0 - 0.17 * (at / half) ** 2)

    line, iron = [(belly(-half), -half)], set()
    for middle, step in ((-0.86, True), (-0.42, True), (0.42, False), (0.86, False)):
        low, high = middle * half - 0.022, middle * half + 0.022
        if step:
            iron.add(len(line))
            line.append((belly(low), low))
        iron.add(len(line))
        line += [(belly(low) + HOOP, low + 0.001), (belly(high) + HOOP, high)]
    line.append((belly(half), half))
    turned(mesh, place, line, ROUND, lambda ring, k: IRON if ring in iron else tones[k % ROUND])
    end = radius * 0.83
    turned(mesh, place, [(end - 0.045, -half - 0.012), (end - 0.045, -half + 0.02)], ROUND, lambda _ring, k: HEAD * (0.93 + 0.07 * ((k // 2) % 2)))
    mesh.add_box(x - 0.022, y - end * 0.62, -half - 0.11, x + 0.022, y - end * 0.62 + 0.044, -half + 0.01, BRASS)
    mesh.add_box(x - 0.012, y - end * 0.62 + 0.03, -half - 0.085, x + 0.012, y - end * 0.62 + 0.12, -half - 0.055, BRASS)
    mesh.add_box(x - 0.033, y + radius - 0.02, -0.033, x + 0.033, y + radius + 0.03, 0.033, CORK)


def cask_stack() -> WatertightMesh:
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


def lozenge(mesh: WatertightMesh, middle: np.ndarray, along: np.ndarray, up: np.ndarray, out: np.ndarray, half: tuple[float, float, float], tone: np.ndarray) -> None:
    rim = [middle + along * half[0], middle + up * half[1], middle - along * half[0], middle - up * half[1]]
    peak, back = middle + out * half[2], middle - out * half[2]
    mesh.add_solid([side for k in range(4) for side in ((rim[k], rim[(k + 1) % 4], peak, tone), (rim[(k + 1) % 4], rim[k], back, tone))])


def turned_post(mesh: WatertightMesh, degrees: float, foot: float, line: list[tuple[float, float]], sides: int, tone: np.ndarray, radius: float = 1.455) -> None:
    middle = spoke(degrees, radius, 0.0)

    def place(u: float, v: float, w: float) -> np.ndarray:
        return middle + np.array([u, foot + w, v])

    turned(mesh, place, line, sides, lambda ring, _k: tone * (0.94 + 0.06 * (ring % 2)))


def spoke(degrees: float, radius: float, y: float) -> np.ndarray:
    at = math.radians(degrees)
    return np.array([radius * math.sin(at), y, -radius * math.cos(at)])


def carved_stair() -> WatertightMesh:
    mesh, lot = WatertightMesh(), random.Random("stair")
    turn, rise, rail = 360.0 / STEPS, CLIMB / STEPS, 0.80
    first, last, rail_end = turn, turn * (STEPS - 2), turn * 13

    def nosing(degrees: float) -> float:
        return (degrees / turn + 1.0) * rise

    newel = []
    for k in range(19):
        y = CLIMB * k / 18 * 0.998
        newel.append([spoke(-20.0 * k + 30.0 * j, 0.165 if j % 2 else 0.125, y) for j in range(12)])
    mesh.add_loft(newel, lambda _ring, j: (OAK, OAK_DARK)[(j // 2) % 2] * (1.0 if j % 2 else 0.88))
    for i in range(STEPS):
        low, high = i * turn - 1.6, (i + 1) * turn + 1.4
        wide = STAIR_OUT if low < first - 2.0 or high > last + 2.0 else 1.46
        rim = [low, *(i * turn, (i + 0.5) * turn, (i + 1) * turn), high]
        tone, top = STAVES[lot.randrange(len(STAVES))] * lot.uniform(0.95, 1.1), (i + 1) * rise
        rings = []
        for y, less in ((top - 0.055, 0.7), (top - 0.03, 0.0), (top - 0.008, 0.0), (top, 0.4)):
            ends = [low + less, *rim[1:-1], high - less * 0.5]
            rings.append([spoke(ends[0], 0.08, y), *[spoke(d, wide - (0.006 * less if d not in rim[1:-1] else 0.0), y) for d in ends], spoke(ends[-1], 0.08, y)])
        mesh.add_loft(rings, lambda _ring, _k, tone=tone: tone)
        near, far = i * turn + 0.3, i * turn + 1.0
        foot, head = max(0.004, i * rise - 0.02), top - 0.03
        flat = [spoke(near, 0.09, 0.0), spoke(near, 1.448, 0.0), spoke(far, 1.448, 0.0), spoke(far, 0.09, 0.0)]
        mesh.add_loft([[p + np.array([0.0, y, 0.0]) for p in flat] for y in (foot, head)], lambda _ring, _k: OAK_DARK * 1.12)
        along = spoke(i * turn, 1.0, 0.0)
        out = spoke(i * turn - 90.0, 1.0, 0.0)
        for r, half in ((0.52, 0.17), (0.82, 0.10), (1.13, 0.17)):
            lozenge(mesh, spoke(near, r, i * rise + 0.105), along, np.array([0.0, 1.0, 0.0]), out, (half, 0.062, 0.018), HEAD)
    spans = [first + (last - first) * k / 30 for k in range(31)]
    profile = ((1.438, -0.33), (1.485, -0.33), (1.5, -0.315), (1.5, -0.275), (1.485, -0.26), (1.485, -0.03), (1.5, -0.015), (1.5, 0.035), (1.438, 0.035), (1.438, -0.09), (1.438, -0.21))
    mesh.add_loft([[spoke(d, min(r, 1.485) if d in (first, last) else r, nosing(d) + y) for r, y in profile] for d in spans], lambda _ring, j: HEAD if j in (2, 6, 7) else OAK)
    for i in range(1, STEPS - 2):
        middle = (i + 0.5) * turn
        on = spoke(middle, 1.482, nosing(middle) - 0.145)
        slope = spoke(middle + 90.0, 1.0, rise / math.radians(turn) / 1.48)
        lozenge(mesh, on, slope / np.linalg.norm(slope), np.array([0.0, 1.0, 0.0]), spoke(middle, 1.0, 0.0), (0.13, 0.075, 0.017), HEAD)
        if middle < rail_end - 5.0:
            tall = rail + 0.01
            line = [(0.026, 0.0), (0.026, 0.10), (0.013, 0.13), (0.027, 0.27), (0.013, 0.50), (0.022, 0.55), (0.014, 0.60), (0.018, tall)]
            turned_post(mesh, middle, nosing(middle), line, 6, HEAD)
    held = [first + (rail_end - first) * k / 25 for k in range(26)]
    mesh.add_tube([spoke(d, 1.455, nosing(d) + rail) for d in held], [0.034] * 26, 6, lambda _ring, _k: OAK)
    for degrees in (first, rail_end):
        foot = nosing(degrees) - 0.10
        line = [(0.043, 0.0), (0.043, 0.30), (0.026, 0.34), (0.040, 0.50), (0.026, 0.72), (0.043, 0.78), (0.043, 0.95), (0.020, 0.97), (0.040, 1.005), (0.018, 1.04)]
        turned_post(mesh, degrees, foot, line, 8, OAK_DARK)
    return mesh


def arc_loft(mesh: WatertightMesh, start: float, end: float, steps: int, profile: tuple[tuple[float, float], ...], tone: Callable[[int, int], np.ndarray]) -> None:
    mesh.add_loft([[spoke(start + (end - start) * k / steps, r, y) for r, y in profile] for k in range(steps + 1)], tone)


def stair_guard() -> WatertightMesh:
    mesh = WatertightMesh()
    start, end, ring = GUARD_OPEN, 360.0 - GUARD_OPEN, 1.665
    arc_loft(mesh, start, end, 44, ((1.55, 0.0), (1.78, 0.0), (1.78, 0.15), (1.765, 0.19), (1.565, 0.19), (1.55, 0.15)), lambda _ring, j: HEAD if j in (2, 4) else OAK)
    arc_loft(mesh, start, end, 44, ((ring - 0.035, 0.81), (ring + 0.035, 0.81), (ring + 0.05, 0.845), (ring + 0.03, 0.88), (ring - 0.03, 0.88), (ring - 0.05, 0.845)), lambda _ring, j: HEAD if j == 3 else OAK)
    posts, between = 6, 9
    apart = (end - start) / (posts * between)
    baluster = [(0.021, 0.17), (0.021, 0.25), (0.012, 0.29), (0.024, 0.42), (0.012, 0.62), (0.020, 0.68), (0.016, 0.83)]
    post = [(0.05, 0.004), (0.05, 0.36), (0.032, 0.40), (0.048, 0.55), (0.032, 0.72), (0.052, 0.77), (0.052, 0.91), (0.024, 0.93), (0.046, 0.97), (0.020, 1.01)]
    for k in range(posts * between + 1):
        at = start + k * apart
        if k % between:
            turned_post(mesh, at, 0.0, baluster, 5, HEAD, ring)
        else:
            turned_post(mesh, at, 0.0, post, 8, OAK_DARK, ring)
    for k in range(18):
        middle = start + (end - start) * (k + 0.5) / 18
        for r, way in ((1.776, 1.0), (1.554, -1.0)):
            lozenge(mesh, spoke(middle, r, 0.078), spoke(middle + 90.0, 1.0, 0.0), np.array([0.0, 1.0, 0.0]), spoke(middle, way, 0.0), (0.15, 0.05, 0.018), HEAD)
    return mesh


SPECS: tuple[tuple[str, str, str, Callable[[], WatertightMesh]], ...] = (
    ("smial_cask_stack", "cask-stack.glb", "block", cask_stack),
    ("smial_wine_rack", "wine-rack.glb", "block", wine_rack),
    ("smial_wine_glasses", "wine-glasses.glb", "block", wine_glasses),
    ("smial_scarlet_blanket", "scarlet-blanket.glb", "block", scarlet_blanket),
    ("winding_wood_carved", "winding-carved.glb", "block", carved_stair),
    ("smial_stair_guard", "stair-guard.glb", "block", stair_guard),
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
