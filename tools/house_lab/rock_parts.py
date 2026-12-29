from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import dwarven_parts as stone
from tools.house_lab import ring_parts


def strata(made, rings, light):
    stone.lid(made, rings[0][::-1], light * 0.6)
    for lower, upper in pairwise(rings):
        for i in range(len(lower)):
            a, b, c, d = lower[i - 1], lower[i], upper[i], upper[i - 1]
            tone = light * made.rng.uniform(0.91, 1.0)
            stone.face(made, [a, b, c], tone)
            stone.face(made, [a, c, d], tone)
    stone.lid(made, rings[-1], light)


def crag(made, outline, levels, low, high, rough=0.1, light=0.96, at=(0, 0)):
    size = len(outline)
    rings = []
    for y, scale, drift in levels:
        heights = low + (high - low) * y
        ring = []
        for i, (x, z) in enumerate(outline):
            f = scale + made.rng.uniform(-rough, rough)
            h = heights + (high - low) * min(y, 1 - y, 0.28) * rough * math.sin(i * 2.4 + y)
            ring.append((x * f + drift, h, z * f))
        rings.append(ring[::-1])
    points = np.array(rings).reshape(-1, 3)
    span = np.ptp(points, axis=0)
    for k in (0, 2):
        ends = [xy[k // 2] for xy in outline]
        points[:, k] = at[k // 2] + min(ends) + (points[:, k] - points[:, k].min()) * (max(ends) - min(ends)) / span[k]
    strata(made, points.reshape(-1, size, 3).tolist(), light)


def pillar(made, natural):
    if natural:
        profile = [(0, 1, 0), (0.07, 0.93, -0.02), (0.21, 0.73, 0.04), (0.38, 0.61, 0.13),
                   (0.56, 0.6, 0.08), (0.59, 0.55, 0.11), (0.73, 0.64, 0.06), (0.9, 0.81, -0.07), (1, 0.98, 0)]
        outline = [(1.32 * math.cos(i * math.pi / 8), 1.4 * math.sin(i * math.pi / 8)) for i in range(16)]
        crag(made, outline, profile, 0, 4.35, 0.14)
        return
    levels = [(0, 0.895), (0.23, 0.895), (0.3, 0.83), (0.36, 0.83), (0.39, 0.76), (0.49, 0.76),
              (0.67, 0.58), (0.74, 0.58), (0.77, 0.54), (3.47, 0.54), (3.51, 0.58), (3.61, 0.58),
              (3.66, 0.64), (3.73, 0.64), (3.94, 0.83), (4.02, 0.83), (4.08, 0.895), (4.23, 0.895)]
    strata(made, [[(x, y, z) for x, z in stone.clipped(-r, -r, r, r, 0.34 * r)[::-1]] for y, r in levels], 1)


def rubble(made, natural):
    for x, z, size in [(-1.6, -0.8, 0.4), (0.8, 1.68, 0.32), (1.72, -0.6, 0.28), (0.05, -1.78, 0.22),
                       (0, 0, 0.48), (-0.78, 0.19, 0.23), (0.7, -0.36, 0.14), (0.38, 0.73, 0.16),
                       (-0.9, 1.44, 0.18), (1.25, 0.29, 0.21), (-1.35, 0.86, 0.12), (-0.7, -1.38, 0.15)]:
        corners = stone.clipped(-size, -size, size, size, size * (0.52 if natural else 0.18))
        angle = made.rng.uniform(0, math.pi)
        c, s = math.cos(angle), math.sin(angle)
        turned = np.array([(u * c - v * s, v * c + u * s) for u, v in corners])
        outline = turned * size / turned.max(axis=0)
        crag(made, outline, [(0, 0.88, 0), (0.46, 1, 0), (1, 0.66, 0)], 0, 0.04 + size / 8,
             0.22 if natural else 0.075, made.rng.uniform(0.71, 1), (x, z))


def shelf(made, natural):
    if natural:
        crag(made, stone.clipped(-2, -2, 2, 2, 0.51),
             [(0, 1, 0), (0.3, 0.96, 0.09), (0.71, 0.86, 0.04), (0.78, 0.96, 0.01), (0.94, 1, 0), (1, 0.92, 0)], 0, 3, 0.06)
    else:
        levels = [(0, 2), (0.23, 2), (0.36, 1.9), (2.68, 1.9), (2.77, 2), (2.95, 2), (3, 1.95)]
        strata(made, [[(x, y, z) for x, z in stone.clipped(-r, -r, r, r, 0.14)[::-1]] for y, r in levels], 0.96)


def overhang(made, natural):
    outline = [(-2, -0.55), (-1.62, -0.9), (-1.09, -0.84), (-0.38, -1.02), (0.24, -0.88),
               (1.18, -1.027), (1.8, -0.91), (2, -0.48), (1.89, 0.79), (1.35, 1.027), (0.86, 0.89),
               (0.22, 1.02), (-0.51, 0.95), (-1.09, 1.025), (-1.84, 0.83)]
    crag(made, outline, [(0, 0.72, -0.11), (0.36, 0.98, -0.02), (0.7, 1, 0), (1, 0.91, 0.06)], 3.25, 4.05, 0.08)


def stairs(made, natural):
    count = 28
    path = [(0, -6)]
    for i in range(count):
        y, z = (i + 1) * 8.6 / count, i * 8 / count - 6
        path.extend([(y - 0.024, z), (y, z + 0.024), (y, (i + 1) * 8 / count - 6)])
    path.append((0, 2))
    left, right = [[(x, y, z) for y, z in path] for x in (-2, 2)]
    stone.join(made, left, right, 0.96)
    for side in [left[::-1], [right[-1], *right[:-1]]]:
        for a, b in pairwise(side[1:]):
            stone.face(made, [side[0], a, b], 0.82)


def main():
    parser = argparse.ArgumentParser(description="Cut rock and cave fittings for the house kits")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    for folder in ("hewn", "rock"):
        natural = folder == "rock"
        dest = args.out / folder
        dest.mkdir(exist_ok=True, parents=True)
        for build in (pillar, rubble, shelf, overhang if natural else stairs):
            made = ring_parts.Part(build.__name__)
            build(made, natural)
            rows, faces = made.arrays()
            (dest / (made.name + ".glb")).write_bytes(ring_parts.glb(made.name, "stone", rows, faces))


if __name__ == "__main__":
    main()
