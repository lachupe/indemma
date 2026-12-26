"""Rigging of the docked elven sailing ferry. The vessel deck already owns the hull."""

from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex, write_glb

ROOT = Path(__file__).resolve().parents[2]
MODEL = ROOT / "assets/house_parts/grey_havens/furled-sail.glb"
WOOD, PALE, BRONZE = "a47747", "cdac7e", "96703e"
ROPE, LINEN, TRIM = "705338", "e8dfbc", "387578"


def spar(mesh, a, b, r0, r1, colour, sides=8):
    a, b = np.array(a), np.array(b)
    axis = b - a
    axis = axis / np.linalg.norm(axis)
    u = np.cross(axis, [1, 0, 0] if abs(axis[0]) < 0.9 else [0, 1, 0])
    u /= np.linalg.norm(u)
    v = np.cross(axis, u)
    ring = [cos(i * 2 * pi / sides) * u + sin(i * 2 * pi / sides) * v for i in range(sides)]
    paint = srgb_hex(colour)
    for p, q in pairwise([*ring, ring[0]]):
        mesh.add_fan([a + r0 * p, a + r0 * q, b + r1 * q, b + r1 * p], paint)
    mesh.add_fan([a + r0 * p for p in reversed(ring)], paint)
    mesh.add_fan([b + r1 * p for p in ring], paint)


def rigging():
    mesh = MeshBuilder()
    spar(mesh, (0, 0, 0), (0, 8.4, 0), 0.21, 0.092, PALE, 12)
    for y, radius, height in ((0, 0.34, 0.28), (0.32, 0.25, 0.07), (5.8, 0.16, 0.09), (7.85, 0.13, 0.11), (8.3, 0.12, 0.1)):
        spar(mesh, (0, y, 0), (0, y + height, 0), radius, radius, BRONZE, 12)
    spar(mesh, (-3.65, 6.5, 0.2), (3.65, 6.5, 0.2), 0.09, 0.09, WOOD)
    for sign in (-1, 1):
        spar(mesh, (0, 7.9, 0), (sign * 3.48, 6.5, 0.2), 0.026, 0.026, ROPE, 5)
        spar(mesh, (0, 7.8, 0), (0, 0.03, sign * 2.85), 0.029, 0.029, ROPE, 5)
        spar(mesh, (0, 0, sign * 2.85), (0, 0.15, sign * 2.85), 0.105, 0.08, BRONZE)
    # Canvas hangs in shallow folds between the lashings along the yard.
    for y, z, radius, colour in ((6.37, 0.29, 0.135, LINEN), (6.28, 0.31, 0.105, "c4ba96"), (6.22, 0.38, 0.06, TRIM)):
        rings = []
        for j in range(33):
            x = (j - 16) * 0.21
            drop = 0.105 * abs(sin(pi * j / 4))
            rings.append([np.array([x, y - drop + radius * cos(a), z + radius * sin(a)]) for a in np.arange(6) * pi / 3])
        paint = srgb_hex(colour)
        mesh.add_fan(rings[0][::-1], paint)
        mesh.add_fan(rings[-1], paint)
        for left, right in pairwise(rings):
            for k in range(6):
                mesh.add_fan([left[k - 1], left[k], right[k], right[k - 1]], paint)
    for i in range(-4, 5):
        x = i * 0.84
        spar(mesh, (x - 0.034, 6.365, 0.27), (x + 0.034, 6.365, 0.27), 0.249, 0.249, ROPE)
    return mesh


def write(path=MODEL):
    return write_glb(path, rigging(), {"part": "furled-sail"})


if __name__ == "__main__":
    print(write())
