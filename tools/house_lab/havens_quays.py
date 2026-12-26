from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex, write_glb

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/havens_harbour"
BARRIER_MODEL = FOLDER / "pier-barrier.glb"
LOOP_MODEL = FOLDER / "mooring-loop.glb"
WOOD, PALE, STONE, IRON = "9c754b", "c8b08a", "d4d6d2", "43484e"


def box(mesh, x0, y0, z0, x1, y1, z1, colour):
    paint = srgb_hex(colour)
    p = [
        np.array([x0, y0, z0]), np.array([x1, y0, z0]), np.array([x1, y1, z0]), np.array([x0, y1, z0]),
        np.array([x0, y0, z1]), np.array([x1, y0, z1]), np.array([x1, y1, z1]), np.array([x0, y1, z1]),
    ]
    for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
        mesh.add_fan([p[i] for i in face], paint)


def tube_ring(mesh, centre, radius, tube_r, colour, major=16, minor=8):
    paint = srgb_hex(colour)
    cx, cy, cz = centre
    rings = []
    for i in range(major):
        a = 2.0 * pi * i / major
        ca, sa = cos(a), sin(a)
        ring = []
        for j in range(minor):
            b = 2.0 * pi * j / minor
            r = radius + tube_r * cos(b)
            ring.append(np.array([cx + r * ca, cy + r * sa, cz + tube_r * sin(b)]))
        rings.append(ring)
    for left, right in pairwise([*rings, rings[0]]):
        for k in range(minor):
            mesh.add_fan([left[k - 1], left[k], right[k], right[k - 1]], paint)


def pier_barrier():
    mesh = MeshBuilder()
    for x in (-1.1, 0.0, 1.1):
        box(mesh, x - 0.1, 0.0, -0.1, x + 0.1, 1.02, 0.1, WOOD)
        box(mesh, x - 0.12, 1.02, -0.12, x + 0.12, 1.08, 0.12, PALE)
    for y0, y1 in ((0.32, 0.46), (0.76, 0.90)):
        box(mesh, -1.2, y0, -0.05, 1.2, y1, 0.05, PALE)
    return mesh


def mooring_loop():
    mesh = MeshBuilder()
    box(mesh, -0.26, 0.0, -0.26, 0.26, 0.14, 0.26, STONE)
    box(mesh, -0.14, 0.14, -0.14, 0.14, 0.20, 0.14, IRON)
    box(mesh, -0.05, 0.20, -0.05, 0.05, 0.28, 0.05, IRON)
    tube_ring(mesh, (0.0, 0.31, 0.0), 0.11, 0.028, IRON)
    return mesh


def write_all(folder=FOLDER):
    folder = Path(folder)
    out = {}
    for path, builder, name in (
        (folder / BARRIER_MODEL.name, pier_barrier, "pier-barrier"),
        (folder / LOOP_MODEL.name, mooring_loop, "mooring-loop"),
    ):
        out[name] = write_glb(path, builder(), {"part": name})
    return out


if __name__ == "__main__":
    print(write_all())
