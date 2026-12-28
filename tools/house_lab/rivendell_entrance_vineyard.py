from __future__ import annotations

import argparse
import itertools
import math
import sys
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

DEFAULT_OUT_DIR = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
RAILING_NAME = "vineyard-railing"
ENTRANCE_PIER_WEST_NAME = "entrance-archway-pier-west"
ENTRANCE_PIER_EAST_NAME = "entrance-archway-pier-east"
ENTRANCE_SPAN_NAME = "entrance-archway-span"

RAILING_LENGTH = 6.40
VINEYARD_SLOPE = (15.6 - 2.5) / (5.5 * 16.0)

STONE_WHITE = srgb_hex("#f2ede0")
STONE_CARVED = srgb_hex("#f7f3ea")
STONE_WARM = srgb_hex("#e8dfc6")
STONE_SHADE = srgb_hex("#d4cab2")
WOOD_CARVED = srgb_hex("#8d6b3e")
WOOD_DARK = srgb_hex("#5f4424")
VERDIGRIS_DARK = srgb_hex("#3f6151")
JADE = srgb_hex("#7fe2ad")
GOLD_LIT = srgb_hex("#ffda7c")
AZURE = srgb_hex("#427ba1")
SILVER_PLAQUE = srgb_hex("#effaff")
SILVER_SHADE = srgb_hex("#aebac4")
IVORY = srgb_hex("#f4f0e4")

ENT_HALF_SPAN = 2.34
ENT_MAX_X = 3.40
ENT_SPRING_Y = 2.65
ENT_SOFFIT_APEX_Y = 3.35
ENT_EXTRADOS_APEX_Y = 3.92
ARCH_STEPS = (0, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 8, 9)


def _arch_point(side: float, t: float, half_span: float, y_spring: float, y_apex: float) -> tuple[float, float]:
    x = side * half_span * math.cos(0.5 * math.pi * t) ** 1.08
    y = y_spring + (y_apex - y_spring) * math.sin(0.5 * math.pi * t) ** 0.72
    return x, y


def _arch_chain(half_span: float, y_apex: float) -> np.ndarray:
    left = [_arch_point(-1, i / ARCH_STEPS[-1], half_span, ENT_SPRING_Y, y_apex) for i in ARCH_STEPS]
    right = [(-x, y) for x, y in reversed(left[:-1])]
    return np.array(left + right)


def _stone_grain(mesh: WatertightMesh) -> None:
    for i, (x, y, z) in enumerate(mesh.verts):
        r, g, b, alpha = mesh.cols[i]
        if b < 0.4 or r < b:
            continue
        band = 0.94 + 0.04 * math.sin(13 * y + 5 * x) + 0.02 * math.cos(31 * x + 17 * z)
        mesh.cols[i] = (r * band, g * band, b * band, alpha)


def build_vineyard_railing() -> WatertightMesh:
    mesh = WatertightMesh()
    post_zs = (0.0, 1.54, 3.08, 4.62, 6.16)
    post_w = 0.24
    for idx, z0 in enumerate(post_zs):
        zc = z0 + 0.5 * post_w
        y_ground = zc * VINEYARD_SLOPE
        y_bot = 0.0 if idx == 0 else z0 * VINEYARD_SLOPE - 0.02
        y_top = y_ground + 1.06
        mesh.add_box(-0.14, y_bot, z0, 0.14, y_bot + 0.22, z0 + post_w, STONE_SHADE, STONE_WARM)
        mesh.add_box(-0.11, y_bot + 0.22, z0 + 0.02, 0.11, y_top - 0.12, z0 + post_w - 0.02, STONE_WHITE, STONE_CARVED)
        mesh.add_box(-0.15, y_top - 0.12, z0 - 0.01 if idx > 0 else z0, 0.15, y_top - 0.04, z0 + post_w + (0.01 if idx < len(post_zs) - 1 else 0.0), STONE_WARM, STONE_CARVED)
        mesh.add_octa_cluster(np.array([0.0, y_top, zc]), 0.08, 0.04, 0.08, STONE_CARVED)

    for z_a, z_b in itertools.pairwise(post_zs):
        za = z_a + post_w
        zb = z_b
        for y_off, h, hw, col in (
            (0.92, 0.09, 0.075, WOOD_CARVED),
            (0.56, 0.055, 0.05, WOOD_DARK),
            (0.20, 0.075, 0.065, WOOD_CARVED),
        ):
            poly = [
                (za, za * VINEYARD_SLOPE + y_off),
                (zb, zb * VINEYARD_SLOPE + y_off),
                (zb, zb * VINEYARD_SLOPE + y_off + h),
                (za, za * VINEYARD_SLOPE + y_off + h),
            ]
            mesh.add_extruded_zy(poly, -hw, hw, col, WOOD_DARK)
        zm = 0.5 * (za + zb)
        ym = zm * VINEYARD_SLOPE
        for x_off in (-0.02, 0.02):
            p0 = np.array([x_off, za * VINEYARD_SLOPE + 0.24, za])
            p1 = np.array([x_off, ym + 0.90, zm])
            p2 = np.array([x_off, zb * VINEYARD_SLOPE + 0.24, zb])
            mesh.add_tube([p0, p1, p2], [0.026, 0.026, 0.026], 4, lambda _s, _i: WOOD_DARK, up_hint=np.array([1.0, 0.0, 0.0]))
            q0 = np.array([x_off, za * VINEYARD_SLOPE + 0.90, za])
            q1 = np.array([x_off, ym + 0.24, zm])
            q2 = np.array([x_off, zb * VINEYARD_SLOPE + 0.90, zb])
            mesh.add_tube([q0, q1, q2], [0.026, 0.026, 0.026], 4, lambda _s, _i: WOOD_CARVED, up_hint=np.array([1.0, 0.0, 0.0]))
    return mesh


def _leaf(mesh: WatertightMesh, face: float, base: tuple, tip: tuple, width: float, colour: np.ndarray, rise: float = 0.0) -> None:
    root = np.array([*base, face])
    axis = np.array([*tip, face + math.copysign(rise, face)]) - root
    across = np.array([-axis[1], axis[0], 0.0]) * width / np.linalg.norm(axis)
    normal = np.array([0.0, 0.0, math.copysign(1.0, face)])
    edge = [root + axis * u + across * v for u, v in (
        (0, 0), (0.32, 1), (0.65, 0.78), (1, 0), (0.65, -0.78), (0.32, -1),
    )]
    centre = root + 0.46 * axis
    ridge = centre + normal * (0.55 * width)
    back = centre - normal * 0.025
    facets = []
    for i, (a, b) in enumerate(itertools.pairwise(edge + edge[:1])):
        facets.append((a, b, ridge, colour if i < 3 else colour * 0.55))
        facets.append((b, a, back, VERDIGRIS_DARK))
    mesh.add_solid(facets)


def _spray(mesh: WatertightMesh, face: float, x: float, y: float) -> None:
    for dx, colour in ((0.0, GOLD_LIT), (-0.16, JADE), (0.16, JADE), (-0.29, AZURE), (0.29, AZURE)):
        _leaf(mesh, face, (x + 0.48 * dx, y), (x + dx, y + 0.14), 0.055, colour, rise=0.09)


def _add_silver_plaque(mesh: WatertightMesh) -> None:
    for scale, depth, colour in ((1.0, 0.39, AZURE), (0.94, 0.414, GOLD_LIT), (0.875, 0.45, SILVER_PLAQUE)):
        outline = [(x * scale, 3.77 + y * scale) for x, y in (
            (-1.20, 0), (-0.98, -0.21), (-0.38, -0.25), (0, -0.34), (0.38, -0.25),
            (0.98, -0.21), (1.20, 0), (0.98, 0.21), (0.38, 0.25), (0, 0.38),
            (-0.38, 0.25), (-0.98, 0.21),
        )]
        mesh.add_extruded_xy(outline, -depth, depth, colour, SILVER_SHADE)
    for sign in (-1, 1):
        star = []
        for i in range(16):
            angle = i * math.pi / 8
            radius = (0.235, 0.071, 0.173, 0.071)[i % 4]
            star.append(np.array([radius * math.cos(angle), 3.77 + radius * math.sin(angle), sign * 0.455]))
        front = np.array([0, 3.77, sign * 0.5275])
        back = np.array([0, 3.77, sign * 0.42])
        facets = []
        for i, (a, b) in enumerate(itertools.pairwise(star + star[:1])):
            facets.append((a, b, front, AZURE if i % 2 else VERDIGRIS_DARK))
            facets.append((b, a, back, SILVER_SHADE))
        mesh.add_solid(facets)
        for side in (-1, 1):
            for x, dx, dy in ((0.26, 0.30, 0.13), (0.26, 0.30, -0.13), (0.41, 0.47, 0)):
                _leaf(mesh, sign * 0.454, (side * x, 3.77), (side * (x + dx), 3.77 + dy), 0.045, AZURE)


def build_entrance_archway_pier(side: float) -> WatertightMesh:
    mesh = WatertightMesh()
    centre = side * (ENT_HALF_SPAN + ENT_MAX_X) / 2
    courses = (
        (0, 0.53, 0.46, STONE_SHADE), (0.13, 0.53, 0.46, STONE_CARVED),
        (0.23, 0.45, 0.39, AZURE), (0.28, 0.45, 0.39, GOLD_LIT),
        (0.32, 0.43, 0.37, STONE_WARM), (0.48, 0.36, 0.31, STONE_WHITE),
        (0.86, 0.36, 0.31, STONE_WHITE), (1.42, 0.36, 0.31, STONE_WHITE),
        (1.75, 0.36, 0.31, STONE_WHITE), (2.12, 0.36, 0.31, STONE_CARVED), (2.33, 0.42, 0.37, GOLD_LIT),
        (2.37, 0.42, 0.37, AZURE), (2.43, 0.42, 0.37, STONE_WARM),
        (2.57, 0.53, 0.46, IVORY), (ENT_SPRING_Y, 0.53, 0.46, IVORY),
    )
    corners = ((-0.7, -1), (0.7, -1), (1, -0.7), (1, 0.7), (0.7, 1), (-0.7, 1), (-1, 0.7), (-1, -0.7))
    rings = [[np.array([centre + dx * w, y, dz * d]) for dx, dz in corners] for y, w, d, _ in courses]
    mesh.add_loft(rings, lambda row, edge: courses[row][3] * (0.82 if edge % 2 else 1))
    for dx in (-0.29, 0.29):
        for dz in (-0.26, 0.26):
            ring = regular_ring(centre + dx, dz, 0.078, 8)
            mesh.add_prism(ring, 0.33, 2.32, STONE_CARVED, STONE_SHADE)
    _stone_grain(mesh)
    for scale, depth, colour in ((1, 0.325, GOLD_LIT), (0.89, 0.34, AZURE)):
        panel = [(centre + dx * scale, 1.31 + dy * scale) for dx, dy in (
            (0, -0.84), (0.19, -0.64), (0.19, 0.56), (0.14, 0.71), (0, 0.9),
            (-0.14, 0.71), (-0.19, 0.56), (-0.19, -0.64),
        )]
        mesh.add_extruded_xy(panel, -depth, depth, colour, VERDIGRIS_DARK)
    for sign in (-1, 1):
        for direction, colour in ((1, GOLD_LIT), (-1, JADE)):
            vine = [np.array([centre + side * direction * 0.112 * math.sin(i * math.pi / 4),
                              0.62 + 0.083 * i, sign * (0.352 + 0.012 * direction * math.cos(i * math.pi / 4))]) for i in range(17)]
            mesh.add_tube(vine, [0.018] * len(vine), 4, lambda _s, _i, tint=colour: tint, up_hint=np.array([0, 0, 1]))
        for i in range(4):
            y = 0.62 + i * 0.332
            _leaf(mesh, sign * 0.355, (centre, y + 0.05), (centre, y + 0.29), 0.058, IVORY if i % 2 else GOLD_LIT)
        _spray(mesh, sign * 0.368, centre, 2.43)
    return mesh


def build_entrance_archway_span() -> WatertightMesh:
    mesh = WatertightMesh()
    soffit = _arch_chain(ENT_HALF_SPAN, ENT_SOFFIT_APEX_Y)
    extrados = _arch_chain(ENT_MAX_X, ENT_EXTRADOS_APEX_Y)
    section = ((0, 0.34), (0.18, 0.34), (0.23, 0.359), (0.73, 0.359), (0.79, 0.34), (1, 0.34))
    profile = section + tuple((t, -z) for t, z in reversed(section))
    rings = [[np.array([*(a + (b - a) * t), z]) for t, z in profile] for a, b in zip(soffit, extrados, strict=True)]

    def paint(row: int, edge: int) -> np.ndarray:
        stone = (STONE_WHITE, STONE_WARM, STONE_CARVED)[row % 3]
        return (stone, GOLD_LIT, AZURE, GOLD_LIT, stone, STONE_SHADE,
                stone, GOLD_LIT, AZURE, GOLD_LIT, stone, STONE_WARM)[edge]

    mesh.add_loft(rings, paint)
    _stone_grain(mesh)
    for sign in (-1, 1):
        rim = [np.array([x, y, sign * 0.36]) for x, y in soffit]
        mesh.add_tube(rim, [0.055] * len(rim), 6, lambda _s, _i: GOLD_LIT, up_hint=np.array([0, 0, 1]))
        midline = soffit * 0.52 + extrados * 0.48
        stem = [np.array([x, y, sign * 0.363]) for x, y in midline]
        mesh.add_tube(stem, [0.015] * len(stem), 4, lambda _s, _i: GOLD_LIT, up_hint=np.array([0, 0, 1]))
        for direction in (-1, 1):
            nodes = [i for i, t in enumerate(ARCH_STEPS) if t == int(t) and t <= 7]
            vine = midline[::direction][nodes]
            across = (extrados - soffit)[::direction][nodes]
            for i, (a, b) in enumerate(itertools.pairwise(vine)):
                for shift, colour in ((0.18, JADE), (-0.18, IVORY)):
                    tip = b + shift * across[i + 1]
                    _leaf(mesh, sign * 0.364, a, tip, 0.048, colour)
    _add_silver_plaque(mesh)
    return mesh


def generate(out_dir: Path = DEFAULT_OUT_DIR) -> dict[str, dict]:
    return {
        RAILING_NAME: write_glb(out_dir / f"{RAILING_NAME}.glb", build_vineyard_railing(), RAILING_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.82),
        ENTRANCE_PIER_WEST_NAME: write_glb(out_dir / f"{ENTRANCE_PIER_WEST_NAME}.glb", build_entrance_archway_pier(-1.0), ENTRANCE_PIER_WEST_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
        ENTRANCE_PIER_EAST_NAME: write_glb(out_dir / f"{ENTRANCE_PIER_EAST_NAME}.glb", build_entrance_archway_pier(1.0), ENTRANCE_PIER_EAST_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
        ENTRANCE_SPAN_NAME: write_glb(out_dir / f"{ENTRANCE_SPAN_NAME}.glb", build_entrance_archway_span(), ENTRANCE_SPAN_NAME, "indemma-rivendell-entrance-vineyard", roughness=0.58),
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
