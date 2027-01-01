from __future__ import annotations

import argparse
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import dwarven_parts as stone
from tools.house_lab import ring_parts as R

NAME, FINISH = "gate-breach", "dwarven_breach"
DRESSED, ROCK = R.BASE, R.OUTER
HALF, HIGH, DEEP = 2.2, 4.4, 0.7
CORE_FRONT, RIM, TOP_RIM, BACK_OF_BLOCKS = -0.42, 0.06, 0.61, -0.16
JOINT, BEVEL, SUNK = 0.013, 0.04, 0.05

HOLE = [((-1.25, 0), (-HALF, 0)), ((-1.12, 0.62), (-HALF, 0.62)), ((-1.31, 1.27), (-HALF, 1.27)), ((-1.02, 1.95), (-HALF, 1.95)),
        ((-1.24, 2.63), (-HALF, 2.63)), ((-0.9, 3.24), (-HALF, HIGH)), ((-0.33, 3.47), (-1.8, HIGH)), ((0.24, 3.91), (0.2, HIGH)),
        ((0.7, 3.78), (1.8, HIGH)), ((1.04, 3.22), (HALF, HIGH)), ((1.27, 2.55), (HALF, 2.55)), ((0.97, 1.88), (HALF, 1.88)),
        ((1.18, 1.05), (HALF, 1.05)), ((1.3, 0), (HALF, 0))]

LEFT = [(0, 0.65, (-1.3, -1.08)), (0.65, 1.31, (-1.1, -1.24, -1.36)), (1.31, 1.97, (-1.2, -0.93, -0.98)),
        (1.97, 2.66, (-1.13, -1.27, -1.17)), (2.66, 3.29, (-1.16, -0.97, -0.86)), (3.29, 3.86, (-0.83, -0.42, -0.27))]
RIGHT = [(0, 0.71, (1.24, 1.33, 1.17)), (0.71, 1.42, (1.07, 1.2, 1.09)), (1.42, 2.05, (1.0, 0.88, 1.06)),
         (2.05, 2.73, (1.18, 1.33, 1.24)), (2.73, 3.42, (1.28, 1.13, 0.99))]
HEAD = [[(-HALF, 3.87), (-0.6, 3.87), (-0.41, HIGH), (-HALF, HIGH)],
        [(-0.24, 3.99), (0.13, 3.86), (0.86, 3.69), (1.03, 4.19), (-0.12, HIGH)],
        [(0.93, 3.42), (HALF, 3.42), (HALF, HIGH), (1.05, HIGH), (0.87, 3.68)]]
FALLEN = [((-1.21, -0.36), (0.33, 0.23, 0.27), (0.12, 0.3, 0.1)), ((-1.14, 0.3), (0.26, 0.14, 0.22), (-0.1, -0.5, -0.14)),
          ((1.17, -0.33), (0.33, 0.17, 0.27), (0.08, -0.2, -0.42)), ((1.15, 0.36), (0.25, 0.19, 0.22), (0.12, 0.5, 0.08))]


def broken_rock(made):
    rng, rings = made.rng, []
    for i, (inner, outer) in enumerate(HOLE):
        inner, outer = np.array(inner, float), np.array(outer, float)
        run = outer - inner
        along = run / np.linalg.norm(run)
        swell = DEEP if i == 6 else rng.uniform(0.52, 0.68)
        rows = [(inner + along * 0.21, CORE_FRONT), (inner + along * rng.uniform(0.04, 0.12), -0.07), (inner + along * rng.uniform(0.0, 0.1), rng.uniform(0.27, 0.4)),
                (inner + run * rng.uniform(0.2, 0.32), swell), (inner + run * rng.uniform(0.52, 0.68), rng.uniform(0.3, 0.5)),
                (outer, TOP_RIM if outer[1] == HIGH and abs(outer[0]) < HALF else RIM), (outer, CORE_FRONT)]
        rings.append([(x, y, z) for (x, y), z in rows])
    stone.lid(made, rings[0], 0.7, ROCK)
    stone.lid(made, rings[-1][::-1], 0.7, ROCK)
    shades = (0.5, 0.66, 0.78, 0.9, 0.86, 0.7, 0.7)
    for low, high in pairwise(rings):
        for k in range(len(low)):
            a, b, c, d = low[k - 1], high[k - 1], high[k], low[k]
            light = shades[k] * rng.uniform(0.9, 1.06)
            if rng.random() < 0.5:
                a, b, c, d = b, c, d, a
            stone.face(made, (a, b, c), light, ROCK)
            stone.face(made, (a, c, d), light * rng.uniform(0.94, 1.0), ROCK)


def block(made, outline, broken, front=None):
    rng = made.rng
    outline = np.array(outline, float)
    middle = outline.mean(axis=0)
    front = -DEEP + rng.uniform(0.0, 0.09) if front is None else front
    inset = middle + (outline - middle) * (1 - BEVEL / np.abs(outline - middle).max(axis=0))
    back = outline.copy()
    for i in broken:
        back[i, 0] += rng.uniform(-0.09, 0.05) * (1 if middle[0] > 0 else -1)
    rings = [[(x, y, z) for x, y in ring] for ring, z in ((inset, front), (outline, front + BEVEL), (back, BACK_OF_BLOCKS))]
    light = rng.uniform(0.82, 1.0)
    stone.face(made, rings[0][::-1], light, DRESSED)
    stone.face(made, rings[2], 0.6, ROCK)
    for depth, (near, far) in enumerate(pairwise(rings)):
        for i in range(len(outline)):
            fresh = i in broken and (i - 1) % len(outline) in broken
            quad = (near[i - 1], near[i], far[i], far[i - 1])
            slot, shade = (ROCK, 1.0) if fresh else (DRESSED, light * (0.9 if depth == 0 else 0.7))
            stone.face(made, quad[:3], shade, slot)
            stone.face(made, (quad[0], *quad[2:]), shade, slot)


def standing_courses(made):
    for side, courses in ((-1, LEFT), (1, RIGHT)):
        for low, high, ends in courses:
            foot, top = low + (JOINT if low else 0), high - JOINT
            heights = np.linspace(foot, top, len(ends))
            heights[1:-1] += made.rng.uniform(-0.2, 0.2)
            outline = [(side * HALF, foot), *zip(ends, heights, strict=True), (side * HALF, top)]
            broken = range(1, len(ends) + 1)
            if side > 0:
                outline, broken = outline[::-1], [len(outline) - 1 - i for i in broken]
            block(made, outline, broken, None if low or side > 0 else -DEEP)
    for outline, broken in zip(HEAD, ((1, 2), (4, 0, 1), (3, 4, 0)), strict=True):
        block(made, outline, broken)


def turned(rx, ry, rz):
    (a, b, c), (d, e, f) = np.cos((rx, ry, rz)), np.sin((rx, ry, rz))
    return np.array([[1, 0, 0], [0, a, -d], [0, d, a]]) @ np.array([[b, 0, e], [0, 1, 0], [-e, 0, b]]) @ np.array([[c, -f, 0], [f, c, 0], [0, 0, 1]])


def fallen_blocks(made):
    rng = made.rng
    for (x, z), half, turn in FALLEN:
        corners = np.array([(a, b, c) for b in (-1, 1) for a, c in ((-1, -1), (-1, 1), (1, 1), (1, -1))], float) * half
        corners *= 1 + np.array([[rng.uniform(-0.13, 0.05) for _ in range(3)] for _ in corners])
        corners = corners @ turned(*turn).T
        corners += (x, -corners[:, 1].min() - SUNK, max(z, 0.01 - DEEP - corners[:, 2].min()))
        corners[:, 1] = corners[:, 1].clip(min=0)
        light = rng.uniform(0.8, 0.98)
        for quad, slot in (((0, 3, 2, 1), ROCK), ((4, 5, 6, 7), DRESSED), ((0, 1, 5, 4), ROCK), ((1, 2, 6, 5), DRESSED), ((2, 3, 7, 6), ROCK), ((3, 0, 4, 7), DRESSED)):
            points = [corners[i] for i in quad]
            stone.face(made, points[:3], light, slot)
            stone.face(made, (points[0], *points[2:]), light * 0.96, slot)


def breach():
    made = R.Part(NAME)
    broken_rock(made)
    standing_courses(made)
    fallen_blocks(made)
    return made


def model():
    return R.glb(NAME, FINISH, *breach().arrays())


def main():
    parser = argparse.ArgumentParser(description="Break the opening a cave-in left in a dwarven tunnel's wall: courses of block on its -Z face, raw rock on its +Z face")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    (args.out / (NAME + ".glb")).write_bytes(model())


if __name__ == "__main__":
    main()
