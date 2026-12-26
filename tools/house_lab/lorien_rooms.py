from __future__ import annotations

import argparse
import json
import math
import random
from collections.abc import Callable
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb
from tools.house_lab.rivendell_northern_open import MARBLE_LIT, MARBLE_MID, MARBLE_SHADE, SILVER_BRIGHT, build_marble_harp

FOLDER = ROOT / "assets" / "house_parts" / "lorien_rooms"
BARK = tuple(srgb_hex(code) for code in ("#8f9088", "#a3a49b", "#7f8078"))
LEAF = tuple(srgb_hex(code) for code in ("#b59a45", "#a08a3c", "#c4ab58", "#8d8f4a"))
BRONZE, BRONZE_DARK = srgb_hex("#94713f"), srgb_hex("#6b5030")
PALE, PALE_DARK, SILVER, SILVER_DARK = srgb_hex("#cfc7b3"), srgb_hex("#b3a98f"), srgb_hex("#b9c2c6"), srgb_hex("#8a959b")
CORD, LEATHER, HONEY, CHERRY = srgb_hex("#8a7d62"), srgb_hex("#5c4a36"), srgb_hex("#b98a4c"), srgb_hex("#7c4a30")
STONES = tuple(srgb_hex(code) for code in ("#9c9a90", "#8b8a82", "#aaa89c", "#7f7e77"))
GREEN_CLOTH = srgb_hex("#5f7a5a")
DYES = tuple(srgb_hex(code) for code in ("#4e7a49", "#3f6190", "#cfae45", "#e6e3d8", "#8f9496", "#86466a", "#a4523c"))
EARTH, EARTH_DARK = srgb_hex("#a89a78"), srgb_hex("#8f8263")
TURF = tuple(srgb_hex(code) for code in ("#66713f", "#717c46", "#5c6839"))
GOLD_BLOOM, WHITE_BLOOM, PALE_BLOOM = srgb_hex("#d8b445"), srgb_hex("#ece9dc"), srgb_hex("#c9d6ae")
BOOKS = tuple(srgb_hex(code) for code in ("#4f5f46", "#6b4a35", "#4a5568", "#7a6438", "#6a3f3d", "#8a8069"))
PARCHMENT = srgb_hex("#ddd3b8")
WOOD = tuple(srgb_hex(code) for code in ("#b0a58c", "#a39880", "#bab097"))
GARDEN, PATH_HIGH = 7.3, 0.035
BASE_HIGH, HARP_HIGH = 0.32, 2.6
PAD_ACROSS, PAD_HIGH = 3.4, 0.06
TRUNK_HIGH, DAIS_HIGH = 7.75, 0.15
SCREEN_WIDE, SCREEN_HIGH = 3.4, 2.3
SHELF_WIDE, SHELF_HIGH, SHELF_DEEP = 2.2, 1.9, 0.5


def at(x: float, y: float, z: float) -> np.ndarray:
    return np.array((x, y, z), dtype=float)


def one(tone: np.ndarray) -> Callable:
    return lambda _s, _i: tone


def turned(mesh: WatertightMesh, x: float, z: float, rings, sides: int, tone: Callable) -> None:
    mesh.add_loft([[at(x + r * math.cos(math.tau * k / sides), y, z + r * math.sin(math.tau * k / sides)) for k in range(sides)] for r, y in rings], tone, closed_caps=True)


def laid(mesh: WatertightMesh, x: float, y: float, z: float, wide: float, tall: float, deep: float, sides: int, tone: np.ndarray) -> None:
    ring = [(x + wide * math.cos(math.tau * k / sides), y + tall * math.sin(math.tau * k / sides)) for k in range(sides)]
    mesh.add_loft([[at(px, py, z + side * deep / 2) for px, py in ring] for side in (-1, 1)], one(tone), closed_caps=True)


def marble_harp() -> WatertightMesh:
    return build_marble_harp(herbs=False)


def harp_statue() -> WatertightMesh:
    mesh = build_marble_harp(herbs=False)
    mesh.verts = [(x, y + BASE_HIGH, z) for x, y, z in mesh.verts]
    mesh.add_prism(regular_ring(0.0, 0.0, 0.95, 12), 0.0, BASE_HIGH / 2, MARBLE_SHADE, MARBLE_MID)
    mesh.add_prism(regular_ring(0.0, 0.0, 0.72, 12), BASE_HIGH / 2, BASE_HIGH, MARBLE_MID, MARBLE_LIT)
    return mesh


def bell(mesh: WatertightMesh, x: float, z: float, hung: float, size: float) -> None:
    drop = hung - 0.28
    mesh.add_tube([at(x, hung, z), at(x, drop, z)], [0.012, 0.012], 4, one(CORD))
    rings = [(share * size, drop - down * size) for share, down in ((0.18, 0.0), (0.46, 0.16), (0.56, 0.5), (0.64, 1.1), (0.8, 1.55), (1.0, 1.85))]
    turned(mesh, x, z, rings, 10, lambda s, _i: BRONZE_DARK if s in (0, 4) else BRONZE)
    turned(mesh, x, z, [(0.12 * size, drop - 1.75 * size), (0.2 * size, drop - 2.0 * size), (0.08 * size, drop - 2.2 * size)], 6, one(BRONZE_DARK))


def bronze_bells() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("bronze-bells")
    bark = lambda s, i: BARK[(s + i) % 3]
    trunk = [at(0.0, 0.0, 0.0), at(0.05, 0.5, 0.0), at(0.12, 1.7, 0.04), at(0.04, 3.0, 0.0), at(-0.12, 4.3, -0.05), at(-0.1, 5.3, 0.0)]
    mesh.add_tube(trunk, [0.3, 0.17, 0.145, 0.125, 0.08, 0.025], 8, bark, up_hint=at(1.0, 0.0, 0.0))
    bough = [at(0.02, 2.9, 0.0), at(0.7, 3.35, 0.05), at(1.6, 3.5, 0.0), at(2.6, 3.62, -0.05)]
    mesh.add_tube(bough, [0.1, 0.08, 0.06, 0.02], 6, bark)
    others = ([at(0.0, 3.7, 0.0), at(-0.8, 4.2, 0.35), at(-1.4, 4.4, 0.6)], [at(-0.08, 4.1, 0.0), at(0.3, 4.6, -0.6), at(0.5, 4.9, -1.1)])
    for limb in others:
        mesh.add_tube(limb, [0.07, 0.045, 0.02], 5, bark)
    for x, y, size in ((0.95, 3.4, 0.17), (1.55, 3.49, 0.14), (2.1, 3.56, 0.115)):
        bell(mesh, x, 0.0, y, size)
    spots = [(-1.3, 4.35, 0.55, 8), (-0.75, 4.2, 0.3, 4), (0.45, 4.85, -1.0, 8), (0.2, 4.5, -0.5, 4), (-0.1, 5.25, 0.0, 9), (-0.12, 4.7, 0.0, 6), (2.45, 3.58, 0.0, 5), (1.5, 3.52, 0.0, 4), (0.8, 3.42, 0.0, 3)]
    for x, y, z, count in spots:
        for _ in range(count):
            here = at(x + rng.uniform(-0.38, 0.38), y + rng.uniform(0.0, 0.22), z + rng.uniform(-0.38, 0.38))
            mesh.add_tube([at(x, y - 0.04, z), here], [0.012, 0.006], 3, bark)
            mesh.add_octa_cluster(here, rng.uniform(0.22, 0.36), rng.uniform(0.1, 0.18), rng.uniform(0.2, 0.34), rng.choice(LEAF), yaw=rng.uniform(0.0, math.pi))
    return mesh


def bonfire_stones() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("bonfire-stones")
    rows = ((0.0, 0.62, 5), (0.68, 1.3, 9), (1.36, 2.0, 14), (2.06, 2.7, 19), (2.76, PAD_ACROSS, 24))
    for near, far, count in rows:
        first = rng.uniform(0.0, 1.0)
        for k in range(count):
            a, b = (math.tau * (first + k + gap) / count for gap in (0.03, 0.97))
            out = far - rng.uniform(0.0, 0.05) if far < PAD_ACROSS else far - rng.uniform(0.0, 0.3)
            low = max(near + 0.02, 0.05)
            ring = [(r * math.cos(t), r * math.sin(t)) for r, t in ((low, a), (out, a), (out * 1.0, (a + b) / 2), (out, b), (low, b))]
            tone = rng.choice(STONES) * (0.62 if far < 0.7 else 0.8 if far < 1.4 else 1.0)
            mesh.add_prism(ring, 0.0, PAD_HIGH - rng.uniform(0.0, 0.018), tone * 0.8, tone)
    return mesh


def throne(mesh: WatertightMesh, x: float, z: float, cloth: np.ndarray) -> None:
    foot, half = DAIS_HIGH, 0.42
    mesh.add_box(x - half, foot, z - 0.36, x + half, foot + 0.12, z + 0.4, PALE_DARK, PALE)
    mesh.add_box(x - half + 0.05, foot + 0.12, z - 0.3, x + half - 0.05, foot + 0.42, z + 0.3, PALE, PALE)
    mesh.add_box(x - half + 0.08, foot + 0.42, z - 0.26, x + half - 0.08, foot + 0.5, z + 0.32, cloth, cloth)
    for side in (-1.0, 1.0):
        arm = x + side * (half - 0.03)
        mesh.add_tube([at(arm, foot + 0.1, z + 0.34), at(arm, foot + 0.7, z + 0.36), at(arm, foot + 0.74, z - 0.3)], [0.035, 0.04, 0.035], 6, one(SILVER))
        mesh.add_tube([at(arm, foot + 0.1, z - 0.32), at(arm, foot + 1.3, z - 0.36), at(x + side * 0.24, foot + 1.85, z - 0.36), at(x, foot + 2.12, z - 0.36)], [0.045, 0.045, 0.036, 0.02], 6, one(SILVER))
        mesh.add_octa_cluster(at(arm, foot + 1.34, z - 0.34), 0.07, 0.1, 0.05, SILVER_BRIGHT)
    mesh.add_box(x - half + 0.04, foot + 0.45, z - 0.37, x + half - 0.04, foot + 1.3, z - 0.31, PALE, PALE)
    laid(mesh, x, foot + 1.3, z - 0.34, 0.36, 0.52, 0.05, 12, PALE)
    laid(mesh, x, foot + 1.12, z - 0.3, 0.22, 0.4, 0.03, 10, cloth)
    for lean in (-0.5, 0.0, 0.5):
        tip = at(x + 0.22 * math.sin(lean), foot + 1.4 + 0.26 * math.cos(lean), z - 0.27)
        mesh.add_tube([at(x, foot + 0.95, z - 0.27), tip], [0.018, 0.008], 4, one(SILVER_BRIGHT))
        mesh.add_octa_cluster(tip, 0.045, 0.06, 0.018, SILVER_BRIGHT)


def twin_thrones() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("twin-thrones")
    bark = lambda s, i: BARK[(s * 2 + i) % 3]
    turned(mesh, 0.0, 0.0, [(1.12, 0.0), (0.92, 0.35), (0.82, 1.2), (0.74, 3.0), (0.62, 5.0), (0.42, TRUNK_HIGH)], 14, bark)
    mesh.add_box(-1.75, 0.0, 0.7, 1.75, DAIS_HIGH, 2.1, PALE_DARK, PALE)
    throne(mesh, -0.72, 1.35, GREEN_CLOTH)
    throne(mesh, 0.72, 1.35, srgb_hex("#d9d6c8"))
    for side in (-1.0, 1.0):
        limb = [at(side * 0.45, 2.9, 0.45), at(side * 1.15, 3.2, 0.95), at(side * 0.95, 3.32, 1.7), at(side * 0.2, 3.22, 2.05)]
        mesh.add_tube(limb, [0.12, 0.085, 0.06, 0.025], 6, bark)
        for start, end in ((1, (1.7, 3.1, 1.5)), (2, (1.35, 3.05, 2.15))):
            mesh.add_tube([limb[start], at(side * end[0], end[1], end[2])], [0.045, 0.015], 5, bark)
    for _ in range(46):
        here = at(rng.uniform(-1.75, 1.75), 0.0, rng.uniform(0.6, 2.2))
        here[1] = 3.22 + 0.2 * (1.0 - (here[0] / 1.75) ** 2) + rng.uniform(-0.1, 0.12)
        mesh.add_octa_cluster(here, rng.uniform(0.2, 0.32), rng.uniform(0.06, 0.11), rng.uniform(0.18, 0.3), rng.choice(LEAF), yaw=rng.uniform(0.0, math.pi))
    return mesh


def lute(mesh: WatertightMesh, x: float, y: float, z: float, size: float, tone: np.ndarray) -> None:
    laid(mesh, x, y, z, 0.17 * size, 0.23 * size, 0.09 * size, 10, tone)
    laid(mesh, x, y + 0.04 * size, z + 0.05 * size, 0.05 * size, 0.05 * size, 0.012, 8, LEATHER)
    mesh.add_box(x - 0.022 * size, y + 0.18 * size, z + 0.01, x + 0.022 * size, y + 0.66 * size, z + 0.045 * size, LEATHER, LEATHER)
    mesh.add_box(x - 0.045 * size, y + 0.64 * size, z, x + 0.045 * size, y + 0.76 * size, z + 0.04, tone, tone)


def small_harp(mesh: WatertightMesh, x: float, y: float, z: float) -> None:
    corner, top, end = at(x - 0.2, y, z), at(x - 0.22, y + 0.72, z), at(x + 0.26, y + 0.56, z)
    mesh.add_tube([corner, top], [0.03, 0.022], 6, one(PALE))
    mesh.add_tube([top, at(x + 0.02, y + 0.6, z), end], [0.026, 0.022, 0.026], 6, one(PALE))
    mesh.add_tube([corner, end], [0.05, 0.032], 6, one(HONEY))
    for k in range(1, 7):
        share = k / 7.0
        low = corner + (end - corner) * share
        high = top + (end - top) * share
        mesh.add_tube([low, at(low[0], high[1] - 0.03 * math.sin(math.pi * share), z)], [0.005, 0.005], 3, one(SILVER_BRIGHT))


def instrument_screen() -> WatertightMesh:
    mesh = WatertightMesh()
    half = SCREEN_WIDE / 2
    for x in (-half, 0.0, half):
        mesh.add_tube([at(x, 0.0, 0.0), at(x, SCREEN_HIGH, 0.0)], [0.055, 0.04], 6, one(PALE))
        mesh.add_box(x - 0.05, 0.0, -0.3, x + 0.05, 0.08, 0.3, PALE_DARK, PALE)
        mesh.add_octa_cluster(at(x, SCREEN_HIGH + 0.05, 0.0), 0.06, 0.1, 0.06, SILVER)
    for y in (0.4, 1.2, SCREEN_HIGH - 0.1):
        mesh.add_box(-half, y - 0.03, -0.025, half, y + 0.03, 0.025, PALE_DARK, PALE)
    for k in range(17):
        x = -half + SCREEN_WIDE * (k + 0.5) / 17
        mesh.add_box(x - 0.012, 0.4, -0.012, x + 0.012, SCREEN_HIGH - 0.1, 0.012, PALE_DARK, PALE)
    lute(mesh, -1.35, 1.0, 0.09, 1.25, HONEY)
    lute(mesh, -0.32, 1.25, 0.09, 1.0, CHERRY)
    small_harp(mesh, -0.85, 1.12, 0.08)
    small_harp(mesh, 1.3, 1.15, 0.08)
    for k, long in enumerate((0.72, 0.6, 0.48)):
        x = 0.24 + 0.12 * k
        mesh.add_tube([at(x, 1.95 - long, 0.07), at(x, 1.95, 0.07)], [0.018, 0.015], 6, one((HONEY, PALE, CHERRY)[k]))
    laid(mesh, 0.82, 1.55, 0.09, 0.26, 0.26, 0.1, 14, CHERRY)
    laid(mesh, 0.82, 1.55, 0.145, 0.235, 0.235, 0.012, 14, PALE)
    horn = [at(0.5, 0.72, 0.08), at(0.72, 0.62, 0.08), at(0.94, 0.68, 0.08), at(1.08, 0.86, 0.08)]
    mesh.add_tube(horn, [0.014, 0.026, 0.045, 0.09], 8, lambda s, _i: SILVER if s == 2 else PALE)
    return mesh


def helm(mesh: WatertightMesh, x: float, y: float, z: float, tone: np.ndarray) -> None:
    turned(mesh, x, z, [(0.13, y), (0.14, y + 0.12), (0.115, y + 0.22), (0.05, y + 0.31), (0.01, y + 0.38)], 10, one(tone))
    mesh.add_box(x - 0.015, y + 0.0, z + 0.12, x + 0.015, y + 0.14, z + 0.155, SILVER_BRIGHT, SILVER_BRIGHT)
    for side in (-1.0, 1.0):
        mesh.add_octa_cluster(at(x + side * 0.14, y + 0.2, z), 0.02, 0.1, 0.05, SILVER_BRIGHT)


def sword(mesh: WatertightMesh, x: float, y: float, z: float, long: float) -> None:
    mesh.add_box(x - 0.02, y, z - 0.006, x + 0.02, y + long * 0.76, z + 0.006, SILVER_BRIGHT, SILVER_BRIGHT)
    mesh.add_box(x - 0.09, y + long * 0.76, z - 0.015, x + 0.09, y + long * 0.79, z + 0.015, SILVER_DARK, SILVER)
    mesh.add_tube([at(x, y + long * 0.79, z), at(x, y + long * 0.96, z)], [0.016, 0.014], 5, one(LEATHER))
    mesh.add_octa_cluster(at(x, y + long, z), 0.025, 0.03, 0.02, SILVER)


def armour_shelf() -> WatertightMesh:
    mesh = WatertightMesh()
    half, deep = SHELF_WIDE / 2, SHELF_DEEP
    for x in (-half, half - 0.06):
        mesh.add_box(x, 0.0, 0.0, x + 0.06, SHELF_HIGH, deep, PALE_DARK, PALE)
    for y in (0.12, 0.62, 1.12):
        mesh.add_box(-half + 0.06, y, 0.0, half - 0.06, y + 0.045, deep, PALE_DARK, PALE)
    mesh.add_box(-half + 0.06, 0.12, 0.0, half - 0.06, SHELF_HIGH, 0.03, PALE_DARK, PALE_DARK)
    mesh.add_box(-half - 0.05, SHELF_HIGH, 0.0, half + 0.05, SHELF_HIGH + 0.06, deep, PALE_DARK, PALE)
    for x, tone in ((-0.8, SILVER), (-0.35, SILVER_DARK), (0.35, SILVER)):
        helm(mesh, x, 1.165, 0.27, tone)
    for x in (0.68, 0.8, 0.92):
        sword(mesh, x, 1.17, 0.07, 0.68)
    for x, tone in ((-0.72, GREEN_CLOTH), (-0.2, SILVER_DARK)):
        laid(mesh, x, 0.88, 0.09, 0.19, 0.21, 0.05, 12, tone)
        mesh.add_octa_cluster(at(x, 0.88, 0.12), 0.05, 0.05, 0.03, SILVER_BRIGHT)
    turned(mesh, 0.38, 0.27, [(0.15, 0.665), (0.14, 0.78), (0.19, 0.95), (0.17, 1.02), (0.07, 1.05)], 10, lambda s, _i: SILVER_DARK if s % 2 else SILVER)
    for side in (-1.0, 1.0):
        mesh.add_octa_cluster(at(0.38 + side * 0.19, 0.98, 0.27), 0.08, 0.055, 0.1, SILVER_BRIGHT)
    for x in (0.74, 0.92):
        turned(mesh, x, 0.27, [(0.055, 0.665), (0.05, 0.85), (0.065, 1.0)], 8, one(SILVER))
    for x in (-0.75, -0.35):
        for side in (-0.09, 0.09):
            turned(mesh, x + side, 0.24, [(0.06, 0.165), (0.05, 0.3), (0.065, 0.5)], 8, one(SILVER_DARK))
    mesh.add_box(0.15, 0.165, 0.1, 0.85, 0.27, 0.42, GREEN_CLOTH, GREEN_CLOTH)
    for k in range(5):
        mesh.add_tube([at(0.22 + 0.13 * k, 0.29, 0.12), at(0.24 + 0.13 * k, 0.29, 0.4)], [0.03, 0.03], 6, one(SILVER if k % 2 else SILVER_DARK))
    return mesh


def dye_buckets() -> WatertightMesh:
    mesh = WatertightMesh()
    spots = ((-1.2, 0.0), (-0.72, 0.42), (-0.6, -0.12), (-0.08, 0.2), (0.42, -0.1), (0.55, 0.42), (1.08, 0.1))
    for k, (x, z) in enumerate(spots):
        wide, high, dye = 0.2 + 0.015 * (k % 3), 0.36 + 0.03 * (k % 2), DYES[k]
        rings = ((wide * 0.82, 0.0), (wide * 0.92, high * 0.55), (wide, high), (wide * 0.86, high), (wide * 0.84, high - 0.05))
        turned(mesh, x, z, rings, 12, lambda s, i, dye=dye: dye if s >= 3 else PALE if (i + s) % 2 else PALE_DARK)
        for y in (high * 0.25, high * 0.78):
            r = wide * (0.82 + 0.18 * y / high) + 0.008
            turned(mesh, x, z, [(r, y - 0.014), (r, y + 0.014)], 12, one(SILVER_DARK))
        mesh.add_prism(regular_ring(x, z, wide * 0.84, 12), high - 0.06, high - 0.045, dye, dye)
        arc = [at(x + (wide + 0.012) * math.cos(t), high - 0.03 + 0.17 * math.sin(t), z) for t in np.linspace(0.0, math.pi, 6)]
        mesh.add_tube(arc, [0.009] * 6, 4, one(SILVER_DARK))
    return mesh


def bend(near: float, far: float, start: float, sweep: float, count: int = 18) -> list[tuple[float, float]]:
    spots = []
    for k in range(count + 1):
        r, turn = near + (far - near) * k / count, start + sweep * k / count
        spots.append((r * math.cos(turn), r * math.sin(turn)))
    return spots


def path_strip(mesh: WatertightMesh, spots: list[tuple[float, float]], wide: float, high: float) -> None:
    line = np.array(spots)
    along = np.gradient(line, axis=0)
    across = np.stack([-along[:, 1], along[:, 0]], axis=1) / np.linalg.norm(along, axis=1)[:, None] * wide / 2
    rings = [[at(x - ax, -0.03, z - az), at(x - ax * 0.8, high, z - az * 0.8), at(x + ax * 0.8, high, z + az * 0.8), at(x + ax, -0.03, z + az)] for (x, z), (ax, az) in zip(line, across, strict=True)]
    mesh.add_loft(rings, lambda s, i: EARTH if i == 1 else EARTH_DARK, closed_caps=True)


def flower(mesh: WatertightMesh, rng: random.Random, x: float, z: float, tone: np.ndarray) -> None:
    mesh.add_octa_cluster(at(x, 0.05, z), rng.uniform(0.3, 0.42), 0.09, rng.uniform(0.3, 0.42), rng.choice(TURF), yaw=rng.uniform(0.0, math.pi))
    first = rng.uniform(0.0, math.tau)
    for k in range(4):
        turn, out = first + k * math.tau / 4 + rng.uniform(-0.5, 0.5), rng.uniform(0.08, 0.3)
        mesh.add_octa_cluster(at(x + out * math.cos(turn), rng.uniform(0.13, 0.2), z + out * math.sin(turn)), 0.1, 0.04, 0.1, tone, yaw=rng.uniform(0.0, math.pi))


def garden(name: str, paths: list[tuple[list[tuple[float, float]], float]], tone: Callable, step: float) -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random(name)
    for k, (line, wide) in enumerate(paths):
        path_strip(mesh, line, wide, PATH_HIGH - 0.0015 * k)
    trodden = [(np.array(line), wide) for line, wide in paths]
    for across in np.arange(-GARDEN, GARDEN, step):
        for down in np.arange(-GARDEN, GARDEN, step):
            x, z = across + rng.uniform(0.1, 0.9) * step, down + rng.uniform(0.1, 0.9) * step
            if math.hypot(x, z) > GARDEN - 0.2 - 0.5 * rng.random() or any(np.hypot(line[:, 0] - x, line[:, 1] - z).min() < wide / 2 + 0.2 for line, wide in trodden):
                continue
            flower(mesh, rng, x, z, tone(rng, x, z))
    return mesh


def garden_knot() -> WatertightMesh:
    ring = [(bend(r, r, 0.0, math.tau, 40), wide) for r, wide in ((6.2, 0.5), (3.4, 0.45), (0.75, 1.48))]
    bows = [(bend(1.4, 6.0, math.tau * k / 6, side * math.tau / 6, 16), 0.42) for k in range(6) for side in (-1.0, 1.0)]
    ways = [(bend(6.2, 7.3, turn, 0.0, 3), 0.8) for turn in (0.0, -math.pi / 2)]

    def tone(rng: random.Random, x: float, z: float) -> np.ndarray:
        band = 0 if math.hypot(x, z) < 3.4 else 1 if math.hypot(x, z) < 6.2 else 2
        cell = int((math.atan2(z, x) + math.tau) / (math.tau / 12) + 0.5)
        return (WHITE_BLOOM, GOLD_BLOOM, PALE_BLOOM)[(band + cell) % 2 if band < 2 else 2 * (rng.random() < 0.5)]

    return garden("garden-knot", ring + bows + ways, tone, 0.6)


def garden_fields() -> WatertightMesh:
    arms = [(bend(0.4, 7.3, math.tau * k / 8 - 1.15, 1.15, 22), 0.7 if k % 2 == 0 else 0.42) for k in range(8)]
    loops = [(bend(4.3, 4.3, 0.0, math.tau, 36), 0.4), (bend(0.4, 0.4, 0.0, math.tau, 12), 0.9)]

    def tone(rng: random.Random, x: float, z: float) -> np.ndarray:
        r = math.hypot(x, z)
        turn = math.atan2(z, x) + 1.15 - 1.15 * (r - 0.4) / 6.9
        field = int((turn + 2 * math.tau) / (math.tau / 8)) + (r > 4.3)
        return (GOLD_BLOOM, WHITE_BLOOM, GOLD_BLOOM, PALE_BLOOM)[field % 4]

    return garden("garden-fields", arms + loops, tone, 0.6)


def knoll(name: str, wide: float, high: float, steps: int, across: float, run: float) -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random(name)
    sides, half, foot = 22, across / 2, wide - 0.1
    crest = foot - run * steps
    rough = [rng.uniform(0.95, 1.02) for _ in range(sides)]
    rings = ((wide, -0.05), (foot, 0.0), ((foot + crest) / 2, high * 0.47), (crest + 0.08, high * 0.9), (crest * 0.72, high * 0.99), (0.0, high))
    tones = [[TURF[0] * rng.uniform(0.95, 1.06) for _ in range(sides)] for _ in rings]
    mesh.add_loft([[at(max(r, 0.02) * rough[k] * math.cos(math.tau * k / sides), y, max(r, 0.02) * rough[k] * math.sin(math.tau * k / sides)) for k in range(sides)] for r, y in rings],
                  lambda s, i: tones[s][i % sides], closed_caps=True)
    for k in range(steps):
        top, near, deep = high * (k + 1) / steps + 0.04, foot + run * (0.75 - k), run + (0.9 if k == steps - 1 else 0.0)
        mesh.add_box(-half, max(-0.05, top - 0.4), near - deep, half, top - 0.05, near, MARBLE_SHADE, MARBLE_MID)
        mesh.add_box(-half - 0.04, top - 0.05, near - deep - 0.02, half + 0.04, top, near + 0.04, MARBLE_MID, MARBLE_LIT)
    return mesh


def hill_stair() -> WatertightMesh:
    return knoll("hill-stair", 2.8, 1.26, 7, 1.5, 0.27)


def hill_steps() -> WatertightMesh:
    return knoll("hill-steps", 1.7, 0.45, 3, 1.3, 0.32)


def table_top(mesh: WatertightMesh, wide: float, high: float) -> None:
    turned(mesh, 0.0, 0.0, [(wide - 0.05, high - 0.08), (wide, high - 0.05), (wide, high - 0.015), (wide - 0.02, high)], 24, lambda s, _i: PALE if s else PALE_DARK)
    for k in range(24):
        a, b = math.tau * (k + 0.1) / 24, math.tau * (k + 0.9) / 24
        ring = [(r * math.cos(t), r * math.sin(t)) for r, t in ((wide - 0.13, a), (wide - 0.09, a), (wide - 0.09, b), (wide - 0.13, b))]
        mesh.add_prism(ring, high - 0.005, high + 0.006, SILVER, SILVER_BRIGHT)


def round_table() -> WatertightMesh:
    mesh, wide, high = WatertightMesh(), 1.25, 0.8
    table_top(mesh, wide, high)
    turned(mesh, 0.0, 0.0, [(0.34, 0.0), (0.2, 0.12), (0.13, 0.35), (0.17, 0.6), (0.4, high - 0.07)], 12, lambda s, i: PALE_DARK if (s + i) % 2 else PALE)
    for k in range(6):
        t = math.tau * k / 6
        arm = [at(r * math.cos(t), y, r * math.sin(t)) for r, y in ((0.16, 0.14), (0.52, 0.12), (0.74, 0.0))]
        mesh.add_tube(arm, [0.06, 0.05, 0.03], 6, one(PALE_DARK))
        mesh.add_tube([at(0.12 * math.cos(t), 0.42, 0.12 * math.sin(t)), at(0.8 * math.cos(t), high - 0.09, 0.8 * math.sin(t))], [0.045, 0.03], 6, one(PALE_DARK))
    return mesh


def flet_table() -> WatertightMesh:
    mesh, high = WatertightMesh(), 0.72
    table_top(mesh, 0.62, high)
    for k in range(3):
        t = math.tau * k / 3 + 0.3
        leg = [at(r * math.cos(t), y, r * math.sin(t)) for r, y in ((0.46, 0.0), (0.24, 0.32), (0.4, high - 0.07))]
        mesh.add_tube(leg, [0.028, 0.034, 0.03], 6, one(PALE_DARK))
    turned(mesh, 0.0, 0.0, [(0.26, 0.3), (0.26, 0.33)], 10, one(PALE))
    return mesh


def flet_bench() -> WatertightMesh:
    mesh, half, high = WatertightMesh(), 0.75, 0.46
    mesh.add_box(-half, high - 0.055, -0.19, half, high, 0.19, PALE_DARK, PALE)
    for x in (-half + 0.18, half - 0.18):
        for side in (-1.0, 1.0):
            mesh.add_tube([at(x * 1.06, 0.0, side * 0.17), at(x, high - 0.05, side * 0.1)], [0.026, 0.034], 6, one(PALE_DARK))
    for x in (-0.59, 0.59):
        mesh.add_tube([at(x, 0.17, -0.15), at(x, 0.17, 0.15)], [0.024, 0.024], 6, one(PALE_DARK))
    mesh.add_tube([at(-0.6, 0.17, 0.0), at(0.0, 0.24, 0.0), at(0.6, 0.17, 0.0)], [0.022] * 3, 6, one(PALE_DARK))
    return mesh


def council_chair() -> WatertightMesh:
    mesh, half, seat, high = WatertightMesh(), 0.32, 0.46, 1.42
    mesh.add_box(-half, seat - 0.07, -0.28, half, seat, 0.3, PALE_DARK, PALE)
    mesh.add_box(-half + 0.05, seat, -0.23, half - 0.05, seat + 0.05, 0.26, GREEN_CLOTH, GREEN_CLOTH)
    for side in (-1.0, 1.0):
        x = side * (half - 0.03)
        mesh.add_tube([at(x, 0.0, 0.27), at(x, seat - 0.04, 0.25)], [0.03, 0.036], 6, one(PALE_DARK))
        mesh.add_tube([at(x, 0.0, -0.3), at(x, seat, -0.25), at(x * 0.96, 1.05, -0.29), at(x * 0.6, high - 0.1, -0.31), at(0.0, high, -0.32)], [0.03, 0.038, 0.034, 0.028, 0.018], 6, one(PALE_DARK))
        mesh.add_tube([at(x, seat - 0.04, 0.25), at(x, 0.7, 0.24), at(x, 0.72, -0.26)], [0.028, 0.03, 0.026], 6, one(PALE))
    for k in range(5):
        x = (k - 2) * 0.095
        mesh.add_box(x - 0.022, seat - 0.02, -0.32, x + 0.022, high - 0.03 - 0.075 * abs(k - 2), -0.265, PALE, PALE)
    mesh.add_octa_cluster(at(0.0, high - 0.16, -0.262), 0.06, 0.09, 0.02, SILVER_BRIGHT)
    return mesh


def book_case() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("book-case")
    half, deep, high = 0.75, 0.32, 2.05
    for x in (-half, half - 0.05):
        mesh.add_box(x, 0.0, -deep, x + 0.05, high, deep, PALE_DARK, PALE)
    mesh.add_box(-half + 0.05, 0.1, -0.012, half - 0.05, high - 0.03, 0.012, PALE_DARK, PALE_DARK)
    mesh.add_box(-half - 0.05, high, -deep - 0.04, half + 0.05, high + 0.06, deep + 0.04, PALE_DARK, PALE)
    levels = (0.1, 0.56, 1.02, 1.48)
    for y in levels:
        mesh.add_box(-half + 0.05, y, -deep, half - 0.05, y + 0.04, deep, PALE_DARK, PALE)
        for side in (-1.0, 1.0):
            x = -half + 0.07
            while x < half - 0.16:
                wide, tall, out = rng.uniform(0.05, 0.11), rng.uniform(0.24, 0.37), rng.uniform(0.2, 0.26)
                if rng.random() < 0.1:
                    x += 0.12
                    continue
                near, far = sorted((side * 0.02, side * out))
                tone = rng.choice(BOOKS) * rng.uniform(0.88, 1.08)
                mesh.add_box(x, y + 0.04, near, x + wide - 0.006, y + 0.04 + tall, far, tone, tone)
                x += wide
    for x in (-half - 0.0, half):
        mesh.add_octa_cluster(at(x, high + 0.12, 0.0), 0.05, 0.09, 0.05, SILVER)
    return mesh


def reading_table() -> WatertightMesh:
    mesh, half, high = WatertightMesh(), 0.95, 0.76
    mesh.add_box(-half, high - 0.06, -0.45, half, high, 0.45, PALE_DARK, PALE)
    for x in (-half + 0.16, half - 0.16):
        for side in (-1.0, 1.0):
            mesh.add_tube([at(x, 0.0, side * 0.36), at(x, 0.36, side * 0.26), at(x, high - 0.05, side * 0.37)], [0.034, 0.04, 0.034], 6, one(PALE_DARK))
    for x in (-half + 0.16, half - 0.16):
        mesh.add_box(x - 0.03, 0.3, -0.29, x + 0.03, 0.37, 0.29, PALE_DARK, PALE)
    mesh.add_box(-half + 0.15, 0.31, -0.025, half - 0.15, 0.36, 0.025, PALE_DARK, PALE)
    for x, turn, tone in ((-0.42, 1.0, BOOKS[0]), (0.34, -1.0, BOOKS[2])):
        mesh.add_box(x - 0.24, high, -0.17, x + 0.24, high + 0.015, 0.17, tone, tone)
        for side in (-1.0, 1.0):
            low, top = sorted((x + side * 0.01, x + side * 0.22))
            mesh.add_box(low, high + 0.015, -0.15, top, high + 0.04 + 0.006 * turn * side, 0.15, PARCHMENT, PARCHMENT)
    for k, (tall, tone) in enumerate(((0.07, BOOKS[3]), (0.06, BOOKS[1]), (0.05, BOOKS[4]))):
        low = high - 0.002 + sum((0.07, 0.06, 0.05)[:k])
        mesh.add_box(-0.05 + 0.01 * k, low, 0.16 - 0.36, 0.13 - 0.01 * k, low + tall + 0.002, 0.4 - 0.34, tone, tone)
    return mesh


SPAN = 3.0


def rope_planks() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("rope-span")
    wide, count = 1.35, 13
    for k in range(count):
        z = -SPAN / 2 + SPAN * (k + 0.5) / count
        tone = WOOD[k % 3] * rng.uniform(0.93, 1.05)
        slip = rng.uniform(-0.05, 0.05)
        mesh.add_box(-wide + slip, 0.0, z - 0.1, wide + slip, 0.06, z + 0.095, tone * 0.8, tone)
    for x in (-1.325, 1.325):
        mesh.add_tube([at(x, 0.03, -SPAN / 2), at(x, 0.03, SPAN / 2)], [0.03, 0.03], 6, one(CORD))
    return mesh


def rope_rail() -> WatertightMesh:
    mesh = WatertightMesh()
    for z in (-SPAN / 2 + 0.08, SPAN / 2 - 0.08):
        mesh.add_tube([at(0.0, 0.0, z), at(0.0, 1.18, z)], [0.065, 0.055], 8, one(BARK[1]))
        mesh.add_octa_cluster(at(0.0, 1.22, z), 0.06, 0.08, 0.06, SILVER)
        for y in (0.58, 1.06):
            turned(mesh, 0.0, z, [(0.078, y - 0.03), (0.078, y + 0.05)], 8, one(CORD))
    ropes = [[at(0.0, high - drop * math.sin(math.pi * t), (t - 0.5) * (SPAN - 0.16)) for t in np.linspace(0.0, 1.0, 9)] for high, drop in ((1.08, 0.2), (0.6, 0.14))]
    for rope in ropes:
        mesh.add_tube(rope, [0.022] * 9, 6, one(CORD))
    for k in range(1, 8):
        mesh.add_tube([at(0.0, 0.0, ropes[0][k][2]), ropes[0][k]], [0.011, 0.011], 4, one(CORD))
    return mesh


def strand(mesh: WatertightMesh, spots: list[tuple[float, float]], wide: float, high: float, tone: np.ndarray) -> None:
    line = np.array(spots)
    along = np.gradient(line, axis=0)
    across = np.stack([-along[:, 1], along[:, 0]], axis=1) / np.linalg.norm(along, axis=1)[:, None] * wide / 2
    rings = [[at(x - ax, -0.01, z - az), at(x - ax, high, z - az), at(x + ax, high, z + az), at(x + ax, -0.01, z + az)] for (x, z), (ax, az) in zip(line, across, strict=True)]
    mesh.add_loft(rings, one(tone), closed_caps=True)


def silver_inlay() -> WatertightMesh:
    mesh = WatertightMesh()
    for k, (r, wide) in enumerate(((6.3, 0.07), (6.0, 0.035), (3.2, 0.05), (1.0, 0.05))):
        strand(mesh, bend(r, r, 0.0, math.tau, 48), wide, 0.012 - 0.0005 * k, SILVER)
    for k in range(8):
        turn = math.tau * k / 8
        for side in (-1.0, 1.0):
            strand(mesh, bend(1.0, 6.0, turn, side * math.tau / 8, 20), 0.05, 0.0095 + 0.0004 * side, SILVER_BRIGHT)
        for r, off, size in ((2.1, 0.0, 0.34), (4.6, math.tau / 16, 0.52), (5.35, 0.0, 0.36)):
            t = turn + off
            middle, ahead, beside = np.array((r * math.cos(t), r * math.sin(t))), np.array((math.cos(t), math.sin(t))), np.array((-math.sin(t), math.cos(t)))
            leaf = [middle + ahead * size * a + beside * size * b for a, b in ((-1.0, 0.0), (-0.3, 0.32), (0.35, 0.24), (1.0, 0.0), (0.35, -0.24), (-0.3, -0.32))]
            mesh.add_prism([(float(x), float(z)) for x, z in leaf], -0.01, 0.013, SILVER_DARK, SILVER)
    return mesh


PARTS = {"marble-harp": (marble_harp, 0.45), "harp-statue": (harp_statue, 0.4), "bronze-bells": (bronze_bells, 0.7), "bonfire-stones": (bonfire_stones, 0.92),
         "twin-thrones": (twin_thrones, 0.6), "instrument-screen": (instrument_screen, 0.6), "armour-shelf": (armour_shelf, 0.5), "dye-buckets": (dye_buckets, 0.6),
         "garden-knot": (garden_knot, 0.95), "garden-fields": (garden_fields, 0.95), "hill-stair": (hill_stair, 0.6), "hill-steps": (hill_steps, 0.6),
         "round-table": (round_table, 0.55), "flet-table": (flet_table, 0.55), "flet-bench": (flet_bench, 0.6), "council-chair": (council_chair, 0.6),
         "book-case": (book_case, 0.7), "reading-table": (reading_table, 0.6), "rope-planks": (rope_planks, 0.8), "rope-rail": (rope_rail, 0.8), "silver-inlay": (silver_inlay, 0.35)}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the single pieces of the rooms of Caras Galadhon (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, (make, rough) in PARTS.items():
        mesh = make()
        write_glb(out / f"{name}.glb", mesh, name, "indemma-lorien-rooms", roughness=rough)
        spots = np.array(mesh.verts)
        print(f"lorien_rooms: {name} {len(mesh.indices) // 3} triangles {json.dumps([np.round(spots.min(0), 3).tolist(), np.round(spots.max(0), 3).tolist()])}")


if __name__ == "__main__":
    main()
