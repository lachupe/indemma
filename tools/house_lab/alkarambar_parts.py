from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, model_stand_in_row, regular_ring, srgb_hex, write_glb

OUT = ROOT / "assets/house_parts/alkarambar"
IVORY = srgb_hex("f3f2ec")
SHADE = srgb_hex("ced7db")
VEIN = srgb_hex("8195a3")
SILVER = srgb_hex("b6cad2")
DARK = srgb_hex("43596b")


def star(mesh: WatertightMesh, x: float, y: float, z: float, radius: float, tint: np.ndarray) -> None:
    ring = []
    for i in range(16):
        r = radius * (1 if i % 4 == 0 else .7 if i % 2 == 0 else .33)
        ring.append((x + math.cos(math.pi * i / 8) * r, y + math.sin(math.pi * i / 8) * r))
    mesh.add_extruded_xy(ring, z, z + .032, tint, VEIN)


def door(hand: int) -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-.7, -1.8, -.1, .7, 1.8, .025, SHADE)
    for x in (-.635, .635):
        mesh.add_box(x - .065, -1.8, .022, x + .065, 1.8, .08, IVORY)
    for y in (-1.71, -1.25, 1.71):
        mesh.add_box(-.58, y - .09, .021, .58, y + .09, .084, IVORY)
    mesh.add_extruded_xy([(-.52, -1.16), (-.52, .98), (-.33, 1.33), (0, 1.59),
                          (.33, 1.33), (.52, .98), (.52, -1.16)], .022, .044, VEIN)
    star(mesh, 0, 1.12, .039, .31, IVORY)
    trunk = [(-.39, -1.12), (-.09, -.84), (-.04, -.11), (-.4, .44), (-.47, .83), (-.31, .49),
             (-.05, .25), (0, .8), (.05, .25), (.31, .49), (.47, .83), (.4, .44), (.04, -.11), (.09, -.84), (.39, -1.12)]
    mesh.add_extruded_xy(trunk, .04, .088, IVORY)
    for sign in (-1, 1):
        for i in range(2):
            lo = -.83 + .42 * i
            mesh.add_extruded_xy([(sign * x, lo + y) for x, y in ((.04, 0), (.38, .32), (.49, .56),
                                                                  (.29, .41), (.04, .12))], .043, .078, IVORY)
    x = -.47 * hand
    mesh.add_extruded_xy([(x - .062, -.36), (x, -.14), (x + .062, -.36), (x, -.58)], .04, .1, DARK)
    for x in (-.33, 0, .33):
        mesh.add_extruded_xy([(x - .08, -1.49), (x, -1.38), (x + .08, -1.49), (x, -1.60)], .021, .068, IVORY)
    return mesh


def turned(mesh: WatertightMesh, levels: list[tuple[float, float]], sides: int) -> None:
    rings = [[np.array((x, y, z)) for x, z in regular_ring(0, 0, radius, sides)] for y, radius in levels]
    mesh.add_loft(rings, lambda level, span: (SHADE if level in (1, 3) else IVORY) * (1 - .04 * ((span + level) % 3)))


def column() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-.56, 0, -.56, .56, .2, .56, SHADE)
    turned(mesh, [(.17, .51), (.28, .51), (.39, .38), (.45, .42), (.57, .41), (.62, .35),
                  (6.28, .29), (6.34, .35), (6.42, .35), (6.47, .3), (6.96, .47), (7.07, .5)], 16)
    for i in range(8):
        angle = math.tau * i / 8
        rib = [(6.33, .30, 0), (6.73, .41, .15), (7.04, .56, .39)]
        points = [np.array([r * math.cos(angle + a), y, r * math.sin(angle + a)]) for y, r, a in rib]
        mesh.add_tube(points, [.03, .082, .045], 6, lambda _l, _s: SILVER)
    mesh.add_box(-.54, 7.03, -.54, .54, 7.16, .54, IVORY)
    mesh.add_box(-.60, 7.15, -.60, .60, 7.6, .60, SHADE)
    return mesh


def pedestal() -> WatertightMesh:
    mesh = WatertightMesh()
    for i in range(3):
        reach = 1.1 - .19 * i
        mesh.add_box(-reach, .12 * i, -reach, reach, .12 * (i + 1), reach, SHADE, IVORY)
    turned(mesh, [(.34, .63), (.48, .63), (.56, .46), (.66, .52), (.72, .46),
                  (1.20, .40), (1.28, .56), (1.38, .56)], 8)
    mesh.add_box(-.62, 1.36, -.62, .62, 1.51, .62, IVORY)
    star(mesh, 0, 1.0, .418, .17, SILVER)
    return mesh


def inscription() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-2, 0, -.08, 2, .85, .013, IVORY)
    for y in (.05, .8):
        mesh.add_box(-2, y - .04, .01, 2, y + .04, .078, SILVER)
    star(mesh, 0, .425, .011, .29, VEIN)
    for sign in (-1, 1):
        for i in range(7):
            x = sign * (.43 + i * .23)
            mesh.add_box(x - .014, .18, .008, x + .014, .65, .025, VEIN)
            for j in range(1 + i % 3):
                y = .64 - .12 * j
                edge = x + sign * .14 * (-1 if i in (0, 4) else 1)
                mesh.add_extruded_xy([(x, y), (edge, y - .1), (edge, y - .14), (x, y - .04)], .009, .026, VEIN)
    return mesh


def lancet() -> WatertightMesh:
    mesh = WatertightMesh()
    for w, y, z, tone in ((.49, 2.68, -.045, IVORY), (.39, 2.51, -.004, VEIN), (.34, 2.42, .014, DARK)):
        shape = [(-w, .14), (-w, 1.71), (-w * .72, 2.06), (0, y), (w * .72, 2.06), (w, 1.71), (w, .14)]
        mesh.add_extruded_xy(shape, -.105, z, tone)
    mesh.add_box(-.59, 0, -.12, .59, .17, .16, IVORY)
    for i, tone in enumerate(("9bb5bf", "b6cdd3", "c4d9dc", "dae6e6")):
        mesh.add_box(-.29, .17 + i * .38, .012, .29, .54 + i * .38, .024, srgb_hex(tone))
    mesh.add_box(-.014, .16, .012, .014, 1.84, .061, IVORY)
    star(mesh, 0, 1.99, .01, .19, IVORY)
    return mesh


def generate(out: Path = OUT) -> dict:
    parts = {"door-left": ("door_leaf", door(-1)), "door-right": ("door_leaf", door(1)),
             "column": ("post", column()), "pedestal": ("block", pedestal()),
             "inscription": ("panel", inscription()), "lancet": ("panel", lancet())}
    result = {}
    for key, (shape, mesh) in parts.items():
        path = out / (key + ".glb")
        write_glb(path, mesh, "body" if shape == "door_leaf" else key, "indemma-alkarambar", .42)
        result[key] = model_stand_in_row(path, shape)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT)
    print(json.dumps(generate(parser.parse_args().out)))
