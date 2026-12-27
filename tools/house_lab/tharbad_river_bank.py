from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_quays import box, cylinder
from tools.house_lab.havens_small import MeshBuilder, srgb_hex, write_glb

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/tharbad_river"
BED = -1.65
BANK_TOP = 4.42
STONE = "827b6f"
MORTAR = "6b655a"
ASHLAR = ("a29c8d", "928a7a", "817a6e", "aaa18d", "968d7c")
PLASTER = ("afa28e", "a99a83", "9c998b")
TIMBER = "574537"
ROOF = "575b58"
ROOF_EDGE = "3f4645"
IRON = "454a46"
RUST = "8e4e34"
SEWAGE = "9b5b39"


def foundation(mesh, width, front, back, top):
    coping_base = top - 0.16
    box(mesh, -width / 2, BED, front, width / 2, coping_base, back, MORTAR)
    courses = max(1, round((coping_base - BED) / 0.53))
    brick_height = (coping_base - BED) / courses
    bricks = max(1, round(width / 0.91))
    for row in range(courses):
        n = bricks + row % 2
        for column in range(n):
            x0 = (column / n - 0.5) * width + 0.022
            x1 = ((column + 1) / n - 0.5) * width - 0.022
            y0 = BED + row * brick_height + 0.018
            y1 = y0 + brick_height - 0.036
            box(mesh, x0, y0, front - 0.045, x1, y1, front + 0.018,
                ASHLAR[(column * 7 + row * 3) % len(ASHLAR)])
    box(mesh, -width / 2, coping_base, front - 0.065, width / 2, top, back, STONE)


def slope_block(mesh, width, z0, z1, low_front, low_back, high_front, high_back, edge, top):
    x0, x1 = -width / 2, width / 2
    points = [np.array([x, y, z]) for x in (x0, x1) for y, z in
              ((low_front, z0), (low_back, z1), (high_back, z1), (high_front, z0))]
    for face, colour in (((0, 1, 2, 3), edge), ((4, 7, 6, 5), edge),
                         ((0, 4, 5, 1), edge), ((1, 5, 6, 2), edge),
                         ((2, 6, 7, 3), top), ((3, 7, 4, 0), edge)):
        mesh.add_fan([points[i] for i in face], srgb_hex(colour))


def roof(mesh, width):
    x0, x1 = -width / 2, width / 2
    z0, z1 = -0.91, 1.5
    high_front, high_back = 3.09, BANK_TOP
    slope_block(mesh, width, z0, z1, 2.98, 4.31, high_front, high_back, ROOF_EDGE, ROOF)
    for i in range(7):
        f = (i + 1) / 8
        z = z0 + (z1 - z0) * f
        y = high_front + (high_back - high_front) * f
        box(mesh, x0 + 0.01, y - 0.015, z - 0.022, x1 - 0.01, min(BANK_TOP, y + 0.022), z + 0.022, ROOF_EDGE)


def pipe(mesh, x, height):
    radius, inside = 0.126, 0.092
    rear, mouth = -0.71, -1.22
    sides = 16
    rings = [(cos(i * 2 * pi / sides), sin(i * 2 * pi / sides)) for i in range(sides)]

    def point(ray, r, z):
        return np.array([x + ray[0] * r, height + ray[1] * r, z])

    for a, b in zip(rings, rings[1:] + rings[:1], strict=True):
        outer = [point(a, radius, rear), point(b, radius, rear), point(b, radius, mouth), point(a, radius, mouth)]
        inner = [point(a, inside, mouth), point(b, inside, mouth), point(b, inside, rear), point(a, inside, rear)]
        mesh.add_fan(outer[::-1], srgb_hex(IRON))
        mesh.add_fan(inner[::-1], srgb_hex(IRON))
        mesh.add_fan([outer[3], outer[2], inner[1], inner[0]][::-1], srgb_hex(RUST))
        mesh.add_fan([outer[1], outer[0], inner[3], inner[2]][::-1], srgb_hex(IRON))
    cylinder(mesh, (x, height, -1.10), (x, height, -1.24), 0.073, 0.064, SEWAGE)
    cylinder(mesh, (x, height, -1.24), (x, height * 0.58, -1.34), 0.064, 0.065, SEWAGE)
    cylinder(mesh, (x, height * 0.58, -1.34), (x, 0.085, -1.34), 0.065, 0.083, RUST)
    cylinder(mesh, (x, 0.064, -1.34), (x, 0.09, -1.34), 0.16, 0.15, SEWAGE)


def shutter(mesh, x, y):
    box(mesh, x - 0.46, y - 0.54, -0.83, x + 0.46, y + 0.54, -0.70, TIMBER)
    for panel in (-1, 1):
        centre = x + panel * 0.21
        box(mesh, centre - 0.19, y - 0.48, -0.86, centre + 0.19, y + 0.48, -0.81, "3e3931")
        for yy in (y - 0.34, y + 0.34):
            box(mesh, centre - 0.19, yy - 0.045, -0.88, centre + 0.19, yy + 0.045, -0.85, TIMBER)
    box(mesh, x - 0.52, y - 0.56, -0.94, x + 0.52, y - 0.48, -0.68, ASHLAR[0])


def bank_house(width, broad):
    mesh = MeshBuilder()
    foundation(mesh, width, -0.69, 1.5, 1.20)
    half = width / 2
    box(mesh, -half, 1.20, -0.71, half, 3.00, 1.5, PLASTER[0 if broad else 2])
    slope_block(mesh, width, -0.71, 1.5, 3.0, 3.0, 3.0904, 4.31, PLASTER[1], PLASTER[1])
    for x in (-half + 0.12, 0, half - 0.12):
        box(mesh, x - 0.085, 1.20, -0.81, x + 0.085, 3.0, -0.68, TIMBER)
    for y in (1.29, 2.92):
        box(mesh, -half, y - 0.075, -0.82, half, y + 0.075, -0.69, TIMBER)
    for x in (-width * 0.26, width * 0.26):
        shutter(mesh, x, 2.12)
    roof(mesh, width)
    if broad:
        for x, height in ((-width * 0.27, 0.72), (width * 0.23, 0.92)):
            pipe(mesh, x, height)
    else:
        pipe(mesh, width * 0.10, 0.82)
    return mesh


def abutment():
    mesh = MeshBuilder()
    foundation(mesh, 5.0, -0.73, 0.8, BANK_TOP)
    return mesh


def write_all(folder=FOLDER):
    folder = Path(folder)
    parts = {"wide-front": bank_house(7.96, True), "narrow-front": bank_house(4.60, False),
             "bridge-abutment": abutment()}
    return {name: write_glb(folder / f"{name}.glb", mesh, {"generator": "tools/house_lab/tharbad_river_bank.py", "part": name})
            for name, mesh in parts.items()}


if __name__ == "__main__":
    print(write_all())
