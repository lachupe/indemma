from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.beorn_farm import FOLDER, SUFFIX, linear, reach_of
from tools.house_lab.beorn_paint import painted_levels
from tools.house_lab.log_parts import Shape, unit

HIVE_ROOM = "mume:6673579"
HIVE_PIECE = "beorn_skep"
HIVE_STRIPE = ("c6a463", "d5b66e", "b8914f", "e1bd73")
HEIGHT = 1.64
PROFILE = ((0.13, 0.60), (0.25, 0.61), (0.55, 0.59), (0.90, 0.48), (1.25, 0.34), (1.49, 0.20), (1.60, 0.07), (HEIGHT, 0.0))


def hive_radius(y: float) -> float:
    return float(np.interp(y, [row[0] for row in PROFILE], [row[1] for row in PROFILE]))


def hive(level: int) -> Shape:
    made = Shape("beorn-skep")
    sides = (16, 10, 8)[level]
    angles = np.linspace(-math.pi, math.pi, sides + 1)
    board = [(0.0, 0.55), (0.035, 0.65), (0.11, 0.65), (0.13, 0.60)]
    bottom = []
    for y, radius in board:
        bottom.append([made.vertex((radius * math.sin(turn), y, radius * math.cos(turn)), (math.sin(turn), 0.1, math.cos(turn)), linear("59442b"), 1.0, (0.0, 0.0)) for turn in angles])
    for lower, upper in pairwise(bottom):
        for k in range(sides):
            at = (angles[k] + angles[k+1]) / 2
            made.face([lower[k], lower[k+1], upper[k+1], upper[k]], (math.sin(at), 0.0, math.cos(at)))
    for ring, sign in ((bottom[0], -1), (bottom[-1], 1)):
        made.flat([tuple(made.rows[i][:3]) for i in ring[:-1]], (0.0, sign, 0.0), linear("59442b"), 1.0, [(0.0, 0.0)] * sides)
    if level == 0:
        courses = 16
        marks = [(0.13, 0.0)]
        for i in range(courses):
            y = 0.13 + (HEIGHT - 0.13) * i / courses
            step = (HEIGHT - 0.13) / courses
            marks.extend(((y + 0.40 * step, 0.027), (y + 0.90 * step, -0.010)))
        marks.append((HEIGHT, 0.0))
    else:
        marks = [(y, 0.0) for y, _radius in PROFILE]
    rings = []
    for i, (y, proud) in enumerate(marks):
        radius = max(0.0, hive_radius(y) + proud)
        pitch = 0.0 if y < 0.55 else 0.30 + 1.0 * (y - 0.55)
        shade = 0.72 if proud < 0 else 0.95
        ring = []
        tone = HIVE_STRIPE[(i // 2 if level == 0 else i) % len(HIVE_STRIPE)]
        for k, turn in enumerate(angles):
            out = unit((math.sin(turn), pitch, math.cos(turn)))
            varied = radius * (1.0 + 0.018 * math.sin(3 * turn + y * 4))
            light = shade * (0.94 + 0.06 * math.cos(turn - 0.7))
            ring.append(made.vertex((varied * math.sin(turn), y, varied * math.cos(turn)), out, linear(tone, light), 1.0, (0.0, 0.0)))
        rings.append(ring)
    for i, (lower, upper) in enumerate(pairwise(rings)):
        for k in range(sides):
            at = (angles[k] + angles[k+1]) / 2
            if abs(at) < math.tau / sides * 0.55 and marks[i+1][0] <= (0.35 if level == 0 else 0.25):
                continue
            made.face([lower[k], lower[k+1], upper[k+1], upper[k]], (math.sin(at), 0.0, math.cos(at)))
    for side in (-1, 1):
        points = [(0.0, 0.13, 0.39), (side * 0.25, 0.13, 0.54), (side * 0.20, 0.35, 0.50), (0.0, 0.35, 0.39)]
        made.flat(points, (0.0, 0.0, 1.0), linear("3b2a16"), 1.0, [(0.0, 0.0)] * 4)
    return made


def hive_spots() -> list[tuple[float, float]]:
    xs = [-7.0 + 1.45 * i for i in range(9)]
    zs = [-5.3 + 1.45 * i for i in range(9)]
    return [(round(x, 2), round(z, 2)) for z in zs for x in xs
            if min(reach_of((x, z), (-16.0, 0.0), (0.0, 0.0)), reach_of((x, z), (0.0, 0.0), (0.0, 16.0))) >= 3.65]


def main() -> None:
    ask = argparse.ArgumentParser(description="Model the yard of Beorn's farmstead")
    ask.add_argument("--out", default=str(FOLDER))
    given = ask.parse_args()
    out = Path(given.out)
    out.mkdir(parents=True, exist_ok=True)
    shapes = [hive(level) for level in range(3)]
    for level, data in enumerate(painted_levels(shapes)):
        (out / f"beorn-skep{SUFFIX[level]}.glb").write_bytes(data)


if __name__ == "__main__":
    main()
