from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

OUT = ROOT / "assets/house_parts/vale_village"
BRONZE = srgb_hex("ae7740")
BRONZE_LIGHT = srgb_hex("d3a661")
BRONZE_DARK = srgb_hex("704721")
BRONZE_EDGE = srgb_hex("edc988")
IRON = srgb_hex("444547")
STEEL = srgb_hex("92999f")
WOOD = srgb_hex("49301e")
LEATHER = srgb_hex("80502c")


def ellipsoid(mesh, centre, radii, colour, sides=12, layers=6):
    x, y, z = centre
    rx, ry, rz = radii
    rings = []
    for k in range(layers + 1):
        latitude = -math.pi / 2 + math.pi * k / layers
        cross = max(.035, math.cos(latitude))
        rings.append([np.array([x + rx * cross * math.cos(math.tau * i / sides),
                                y + ry * math.sin(latitude),
                                z + rz * cross * math.sin(math.tau * i / sides)]) for i in range(sides)])
    mesh.add_loft(rings, lambda level, span: colour * (.89 + .12 * ((level + span) % 4) / 3))


def oval_plate(mesh, x, y, z, width, height, colour, front=1, sides=12):
    rings = []
    for scale, depth in ((.93, -.045), (1.0, .0), (.88, .055), (.25, .085)):
        rings.append([np.array([x + width * scale * math.cos(math.tau * i / sides),
                                y + height * scale * math.sin(math.tau * i / sides),
                                z + front * depth]) for i in range(sides)])
    mesh.add_loft(rings, lambda level, span: (BRONZE_EDGE if level == 1 else colour) * (.93 + .07 * (span % 3) / 2))
    ellipsoid(mesh, (x, y, z + front * .09), (width * .20, height * .20, .04), colour * 1.08, 8, 4)


def bar(mesh, a, b, radius, colour, sides=6):
    mesh.add_tube([np.asarray(a, float), np.asarray(b, float)], [radius, radius], sides, lambda _s, _i: colour)


def sword(mesh, hilt, tip, depth, width, blade, guard):
    a, b = np.asarray(hilt, float), np.asarray(tip, float)
    delta = b - a
    length = np.linalg.norm(delta)
    along = delta / length
    shoulder = min(.12, length * .35)
    across = np.array([-along[1], along[0]])
    points = [a - across * width, b - along * shoulder - across * width * .65, b,
              b - along * shoulder + across * width * .65, a + across * width]
    mesh.add_extruded_xy([tuple(p) for p in points], depth - .025, depth + .025, blade, guard)
    cross = .115
    cross_thick = .022
    points = [a - across * cross - along * cross_thick, a + across * cross - along * cross_thick,
              a + across * cross + along * cross_thick, a - across * cross + along * cross_thick]
    mesh.add_extruded_xy([tuple(p) for p in points], depth - .032, depth + .032, guard)
    grip_end = a - along * .16
    bar(mesh, (*a, depth), (*grip_end, depth), .03, guard)
    ellipsoid(mesh, (*grip_end, depth), (.042, .042, .042), guard, 6, 4)


def sculpture() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_prism(regular_ring(0.0, 0.0, .70, 10), 0.0, .07, BRONZE_DARK, BRONZE)
    for sign in (-1, 1):
        x = sign * .32
        ellipsoid(mesh, (x, .20, .16), (.25, .13, .33), BRONZE_DARK)
        mesh.add_tube([np.array([x, .27, .02]), np.array([sign * .38, .52, -.04]), np.array([sign * .31, .87, .04])],
                      [.19, .23, .27], 10, lambda level, span: BRONZE if (level + span) % 3 else BRONZE_DARK)
        oval_plate(mesh, x, .48, .19, .19, .25, BRONZE_LIGHT)
        sword(mesh, (x - sign * .09, .35), (x + sign * .10, .93), .32, .043, BRONZE_LIGHT, BRONZE_DARK)
        for k in range(3):
            bx = x + (k - 1) * .10
            sword(mesh, (bx, .22), (bx + (k - 1) * .03, .11), .43, .025, BRONZE_EDGE, BRONZE)
    body_rings = []
    for y, rx, rz in ((.65, .34, .23), (.87, .48, .33), (1.16, .55, .38), (1.49, .57, .41), (1.77, .49, .35), (2.03, .30, .24)):
        body_rings.append([np.array([rx * math.cos(math.tau * i / 12), y, rz * math.sin(math.tau * i / 12)]) for i in range(12)])
    mesh.add_loft(body_rings, lambda level, span: BRONZE * (.85 + .15 * ((level + span) % 4) / 3))
    for front in (-1, 1):
        oval_plate(mesh, 0.0, 1.27, front * .40, .37, .50, BRONZE_LIGHT, front)
        for sign in (-1, 1):
            oval_plate(mesh, sign * .35, 1.67, front * .28, .23, .28, BRONZE, front, 10)
            sword(mesh, (sign * .22, .82), (sign * .48, 1.73), front * .38, .055, BRONZE_EDGE, BRONZE_DARK)
            sword(mesh, (sign * .44, 1.52), (sign * .06, 1.02), front * .48, .042, BRONZE_LIGHT, BRONZE_DARK)
    for sign in (-1, 1):
        mesh.add_tube([np.array([sign * .42, 1.65, 0.0]), np.array([sign * .74, 1.94, .03]), np.array([sign * .90, 2.30, .14])],
                      [.26, .21, .17], 12, lambda level, span: BRONZE_LIGHT if span % 3 else BRONZE)
        oval_plate(mesh, sign * .55, 1.78, .24, .20, .22, BRONZE_LIGHT)
        oval_plate(mesh, sign * .79, 2.07, .20, .16, .24, BRONZE_DARK)
        ellipsoid(mesh, (sign * .91, 2.38, .15), (.20, .18, .18), BRONZE)
        for k in range(3):
            x = sign * (.78 + k * .13)
            sword(mesh, (x, 2.40), (x + sign * (.035 + .035 * k), 2.71 - .045 * k), .25, .029, BRONZE_EDGE, BRONZE_DARK)
    ellipsoid(mesh, (0.0, 2.06, .02), (.32, .26, .27), BRONZE_DARK)
    ellipsoid(mesh, (0.0, 2.45, .05), (.41, .40, .35), BRONZE_LIGHT)
    for sign in (-1, 1):
        ellipsoid(mesh, (sign * .285, 2.85, .01), (.165, .20, .13), BRONZE)
        oval_plate(mesh, sign * .286, 2.85, .13, .09, .11, BRONZE_DARK, 1, 8)
        ellipsoid(mesh, (sign * .19, 2.53, .34), (.058, .047, .035), BRONZE_DARK, 8, 4)
        ellipsoid(mesh, (sign * .19, 2.54, .371), (.024, .024, .016), BRONZE_EDGE, 8, 4)
        oval_plate(mesh, sign * .29, 2.31, .22, .13, .18, BRONZE, 1, 8)
    ellipsoid(mesh, (0.0, 2.31, .39), (.23, .16, .24), BRONZE_DARK)
    ellipsoid(mesh, (0.0, 2.37, .57), (.13, .08, .09), BRONZE)
    return mesh


def hook_rack() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-2.20, .94, -.075, 2.20, 1.12, .035, WOOD)
    mesh.add_box(-2.20, .18, -.075, 2.20, .31, .035, WOOD)
    for index, x in enumerate((-1.90, -1.35, -.80, -.25, .30, .85, 1.40, 1.95)):
        mesh.add_tube([np.array([x, 1.06, .04]), np.array([x, .91, .11]), np.array([x, .94, .19])], [.024] * 3, 6, lambda _s, _i: IRON)
        if index % 3 == 0:
            oval_plate(mesh, x, .61, .15, .20, .28, STEEL, 1, 10)
        elif index % 3 == 1:
            sword(mesh, (x, .88), (x + .035, .12), .16, .035, STEEL, WOOD)
        else:
            points = [(x - .19, .40), (x - .23, .77), (x - .13, .94), (x + .13, .94), (x + .23, .77), (x + .19, .40)]
            mesh.add_extruded_xy(points, .07, .16, STEEL, IRON)
            bar(mesh, (x - .15, .69, .18), (x + .15, .69, .18), .016, BRONZE_DARK)
    return mesh


def write(path: Path, mesh: WatertightMesh, name: str, metal: float, roughness: float) -> None:
    write_glb(path, mesh, name, "indemma-ingrove-interiors", roughness)
    doc, binary = glb_share_picture.read(path.read_bytes())
    doc["materials"][0]["pbrMetallicRoughness"]["metallicFactor"] = metal
    path.write_bytes(glb_share_picture.write(doc, binary))


def generate(out: Path = OUT) -> None:
    write(out / "bronze-sword-bear.glb", sculpture(), "Bronze sword bear", .78, .30)
    write(out / "smith-wall-hooks.glb", hook_rack(), "Smithy wall hooks", .35, .50)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=OUT)
    generate(ap.parse_args().out)


if __name__ == "__main__":
    main()
