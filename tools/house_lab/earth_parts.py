from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import hewn_parts as H
from tools.house_lab import ring_parts as R

FINISH = "packed_earth"
TOP, THICK = 4.15, 0.66
STRATUM = 0.52
EDGE = 0.4
GATE_HALF, GATE_DEPTH, CLEAR, CLEAR_HIGH, POST = 2.2, 0.7, 1.475, 3.5, 0.18
SPRING, INSET = 2.52, 0.025


def course_of(x, y):
    return (y + 0.07 * H.noise(x * 1.3, y * 0.6, 3) + 0.03 * H.noise(x * 4.0, y, 4)) / STRATUM


def relief(x, y, seed, half, foot=True):
    at = course_of(x, y)
    groove = 0.035 * math.exp(-((at - round(at)) * STRATUM / 0.045) ** 2)
    spoil = -0.11 * math.exp(-y / 0.3) if foot else 0.0
    profile = 0.12 + spoil + groove
    lumps = 0.055 * H.noise(x * 1.7, y * 2.1, seed) + 0.028 * H.noise(x * 4.6, y * 5.0, seed + 1) + 0.012 * H.noise(x * 11.0, y * 10.0, seed + 2)
    window = min(1.0, max(0.0, (half - abs(x)) / EDGE)) if half else 1.0
    return min(0.25, max(0.0, profile + lumps * window * window * (3.0 - 2.0 * window)))


def soil_tone(x, y, depth):
    band = (0.1, -0.06, 0.02, -0.1, 0.07)[math.floor(course_of(x, y)) % 5]
    light = 1.02 + band - 0.9 * max(0.0, depth - 0.11) + 0.05 * H.noise(x * 5.0, y * 6.0, 9)
    return (light * 1.03, light, light * 0.95)


def rows_of(low, high, step=0.15):
    count = max(1, math.ceil((high - low) / step))
    return [low + (high - low) * k / count for k in range(count + 1)]


def stone(made, x, y, z, size, seed):
    light = made.rng.uniform(1.12, 1.35)
    rings = [((x, y + rise * size * 0.75, z), size * wide, [made.rng.uniform(0.78, 1.18) for _ in range(6)])
             for rise, wide in ((-0.6, 0.6), (-0.15, 1.0), (0.4, 0.82), (0.72, 0.0))]
    made.round(rings, (light, light * 1.02, light * 1.08), R.BASE, seed, sides=6, turn=made.rng.uniform(0.0, math.tau))


def root(made, depth, start, length, thick, lean, seed, front=1.0, shift=0.0):
    rng = made.rng
    x, y = start
    path = []
    steps = max(4, int(length / 0.2))
    for k in range(steps + 1):
        share = k / steps
        d = depth(x, min(TOP - 0.02, max(0.0, y)))
        path.append(((x, y, shift + front * (-d + thick * (0.55 - share * 0.75))), thick * (1.0 - 0.82 * share)))
        x += lean * length / steps + rng.uniform(-0.07, 0.07)
        y -= length / steps * rng.uniform(0.75, 1.1)
        y = max(0.05, y)
    rings = [(at, r, [rng.uniform(0.82, 1.18) for _ in range(6)]) for at, r in path]
    made.round(rings, (0.6, 0.52, 0.44), R.FRAME, seed, sides=6, turn=rng.uniform(0.0, math.tau))


def closing(made, x, way, ys, front, back, seed):
    rows = [[(x, y, front(y)), (x, y, (front(y) + back) / 2), (x, y, back)] for y in ys]
    H.grid(made, rows, (way, 0.0, 0.0), lambda j, i: soil_tone(i * 0.9, ys[j], 0.14), seed)


def top_cap(made, xs, front, back, seed, at=TOP):
    rows = []
    for j, share in enumerate((0.0, 0.14, 0.55, 1.0)):
        line = []
        for x in xs:
            drop = 0.0 if j in (0, 3) else 0.09 * abs(H.noise(x * 3.1, j * 2.7, seed))
            line.append((x, at - drop, front(x) * (1.0 - share) + back * share))
        rows.append(line)
    H.grid(made, rows, (0.0, 1.0, 0.0), lambda j, i: soil_tone(xs[i], at - 0.1 * j, 0.1), seed)


def wall(name, half, detail=False, foot=True):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.6 if foot else 0.0001, 0.05, 0.6 if foot else 0.0)
    seed = 5 + int(half * 3) + 4 * detail

    def depth(x, y):
        return relief(x, y, seed, half, foot)

    tag = seed / 19
    xs = rows_of(-half, half, 0.18)
    ys = rows_of(0.0, TOP, 0.17)
    H.grid(made, [[(x, y, -depth(x, y)) for x in xs] for y in ys], (0.0, 0.0, 1.0), lambda j, i: soil_tone(xs[i], ys[j], depth(xs[i], ys[j])), tag)
    rng = made.rng
    for _ in range(int(6 * half)):
        x, y, size = rng.uniform(-half + 0.2, half - 0.2), rng.uniform(0.15 if foot else 0.3, TOP - 0.3), rng.uniform(0.045, 0.1)
        stone(made, x, y, -depth(x, y) - size * 0.3, size, tag)
    for _ in range(int(2.5 * half)):
        x = rng.uniform(-half + 0.35, half - 0.35)
        root(made, depth, (x, TOP - rng.uniform(0.02, 0.5)), rng.uniform(0.6, 1.5), rng.uniform(0.035, 0.055), -0.25 if x > 0 else 0.25, tag)
    if detail:
        big = rng.uniform(-0.3, 0.3)
        stone(made, big - 0.35, 1.15, -depth(big, 1.15) - 0.14, 0.3, tag)
        for k, lean in enumerate((-0.45, -0.1, 0.35)):
            root(made, depth, (big + 0.45 + 0.08 * k, TOP - 0.05), 2.5 - 0.45 * k, 0.085 - 0.015 * k, lean, tag)
    top_cap(made, xs, lambda x: -depth(x, TOP), -THICK, tag)
    for x, way in ((-half, -1.0), (half, 1.0)):
        closing(made, x, way, ys, lambda y, x=x: -depth(x, y), -THICK, tag)
    H.grid(made, [[(x, y, -THICK) for x in (-half, 0.0, half)] for y in (0.0, TOP)], (0.0, 0.0, -1.0), lambda j, i: soil_tone(i, j, 0.15), tag)
    return made


def timber(made, start, end, across, up, half_wide, half_high, seed, pieces=5):
    made.beam(start, end, across, up, half_wide, half_high, [c * 0.96 for c in R.oak(made.rng)], R.OUTER, seed, pieces, 0.035, 0.014)


def wooden_pin(made, at, way):
    at, way = np.asarray(at, float), np.asarray(way, float)
    wave = [1.0] * 6
    made.round([(at - way * 0.02, 0.04, wave), (at + way * 0.05, 0.034, wave)], (0.55, 0.45, 0.35), R.OUTER, 2.6, 6,
               east=(0.0, 1.0, 0.0), capped=True)


def head(x):
    share = min(1.0, abs(x) / CLEAR)
    return SPRING + (CLEAR_HIGH - SPRING) * math.sqrt(1.0 - 0.985 * share * share)


def arch(made):
    xs = sorted({way * CLEAR * share for share in (1.0, 0.99, 0.97, 0.93, 0.86, 0.76, 0.62, 0.46, 0.3, 0.15, 0.0) for way in (-1.0, 1.0)})
    deep, high = GATE_DEPTH - 0.09, CLEAR_HIGH + 0.02
    boards = 6
    for k, (a, b) in enumerate(pairwise(xs)):
        mid = (a + b) / 2
        tone = [c * (0.8 + 0.07 * (k % 3)) for c in R.oak(made.rng)]
        for way in (1.0, -1.0):
            H.face(made, [(a, head(a), way * deep), (b, head(b), way * deep), (b, high, way * deep), (a, high, way * deep)],
                   np.array((0.0, 0.0, way)), tone, 0.37)
        down = np.array((-mid, -1.0, 0.0))
        for j in range(boards):
            near, far, next_one = (-deep + 2 * deep * at / boards for at in (j, j + 1 - 0.035, j + 1))
            H.face(made, [(a, head(a), far), (b, head(b), far), (b, head(b), next_one), (a, head(a), next_one)], down, (0.2, 0.17, 0.14), 0.37)
            H.face(made, [(a, head(a), near), (b, head(b), near), (b, head(b), far), (a, head(a), far)], down,
                   [c * (0.62 + 0.06 * (j % 2)) for c in R.oak(made.rng)], 0.37)
    for way in (1.0, -1.0):
        rib = [(x, head(x) + 0.115, way * (GATE_DEPTH - 0.09)) for x in xs]
        for k, (a, b) in enumerate(pairwise(rib)):
            along = R.unit(np.subtract(b, a))
            timber(made, a, b, (-along[1], along[0], 0.0), (0.0, 0.0, 1.0), 0.072, 0.075, 1.9 + 0.1 * k, 1)
        for x, y, z in (rib[3], rib[7], rib[-8], rib[-4]):
            wooden_pin(made, (x, y, z + way * 0.075), (0.0, 0.0, way))


def gate(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.6, 0.05, 0.6)
    rng = made.rng
    inner, outer = CLEAR + 2 * POST, CLEAR_HIGH + 0.34
    cols = sorted({*rows_of(-GATE_HALF, -inner, 0.19), *rows_of(-inner, inner, 0.3), *rows_of(inner, GATE_HALF, 0.19)})
    ys = rows_of(0.0, TOP, 0.2)
    for way in (1.0, -1.0):
        def depth(x, y, way=way):
            return relief(x, y, 31 + int(way), GATE_HALF)

        def place(x, y, way=way, depth=depth):
            return (x, y, way * (GATE_DEPTH - depth(x, y)))

        behind = inner - 0.06
        for xs, heights in (([x for x in cols if x <= -inner] + [-behind], ys), ([behind] + [x for x in cols if x >= inner], ys),
                            ([x for x in cols if -inner <= x <= inner], rows_of(outer, TOP, 0.16))):
            H.grid(made, [[place(x, y) for x in xs] for y in heights], (0.0, 0.0, way),
                   lambda j, i, xs=xs, heights=heights, depth=depth: soil_tone(xs[i], heights[j], depth(xs[i], heights[j])), 0.37)
        for _ in range(7):
            x, y = rng.choice((-1.0, 1.0)) * rng.uniform(inner + 0.07, GATE_HALF - 0.08), rng.uniform(0.15, TOP - 0.3)
            size = rng.uniform(0.04, 0.075)
            stone(made, x, y, way * (GATE_DEPTH - depth(x, y) - size * 0.3), size, 0.37)
        for x, lean in ((-1.99, 0.03), (1.97, -0.03), (-0.6, 0.45), (0.9, -0.4)):
            top = TOP - 0.02
            root(made, depth, (x, top), 1.6 if abs(x) > inner else 0.42, 0.045, lean, 0.37, way, way * GATE_DEPTH)
        z = way * (GATE_DEPTH - 0.13)
        for x in (-CLEAR - POST + INSET, CLEAR + POST - INSET):
            timber(made, (x, 0.0, z), (x, CLEAR_HIGH, z), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), POST - 0.004, 0.14, 0.9 + x)
            made.box((x - 0.24, -0.004, z - 0.17), (x + 0.24, 0.13, z + 0.17), (1.35, 1.37, 1.45), R.BASE, 0.5, 0.045)
        timber(made, (-2.12, CLEAR_HIGH + 0.17, z), (2.12, CLEAR_HIGH + 0.17, z), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.16, 0.17, 1.4 + way, 7)
        for x in (-CLEAR - POST, CLEAR + POST):
            for dx in (-0.08, 0.08):
                wooden_pin(made, (x + dx, CLEAR_HIGH + 0.17, z + way * 0.16), (0.0, 0.0, way))
        top_cap(made, cols, lambda x, depth=depth, way=way: way * (GATE_DEPTH - depth(x, TOP)), 0.0, 0.37)
        for x, out in ((-GATE_HALF, -1.0), (GATE_HALF, 1.0)):
            closing(made, x, out, ys, lambda y, x=x, depth=depth, way=way: way * (GATE_DEPTH - depth(x, y)), 0.0, 0.37)
    arch(made)
    for side in (-1.0, 1.0):
        for k in range(3):
            y = 0.04 + 1.15 * k
            timber(made, (side * (CLEAR + 0.05), y + 0.55, -0.44), (side * (CLEAR + 0.05), y + 0.55, 0.44), (0.0, 1.0, 0.0), (1.0, 0.0, 0.0),
                   0.54, 0.045, 2.3 + k + side, 2)
        H.face(made, [(side * (CLEAR + 0.11), 0.0, 0.45), (side * (CLEAR + 0.11), CLEAR_HIGH, 0.45), (side * (CLEAR + 0.11), CLEAR_HIGH, -0.45),
                      (side * (CLEAR + 0.11), 0.0, -0.45)], np.array((-side, 0.0, 0.0)), (0.6, 0.55, 0.5), 0.37)
    for k in range(4):
        x = -CLEAR + CLEAR / 2 * k
        timber(made, (x + CLEAR / 4, CLEAR_HIGH + 0.045, -0.44), (x + CLEAR / 4, CLEAR_HIGH + 0.045, 0.44), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0),
               CLEAR / 4 - 0.008, 0.045, 3.3 + k, 2)
    H.face(made, [(-CLEAR, CLEAR_HIGH + 0.1, 0.45), (CLEAR, CLEAR_HIGH + 0.1, 0.45), (CLEAR, CLEAR_HIGH + 0.1, -0.45), (-CLEAR, CLEAR_HIGH + 0.1, -0.45)],
           np.array((0.0, -1.0, 0.0)), (0.6, 0.55, 0.5), 0.37)
    return made


PARTS = {
    "wall": lambda: wall("wall", 2.0),
    "wall-half": lambda: wall("wall-half", 1.0),
    "wall-roots": lambda: wall("wall-roots", 2.0, True),
    "wall-course": lambda: wall("wall-course", 2.0, foot=False),
    "wall-half-course": lambda: wall("wall-half-course", 1.0, foot=False),
    "gate": lambda: gate("gate"),
}


def main():
    parser = argparse.ArgumentParser(description="Models the walls of packed earth (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make().arrays()
        if name.startswith("wall"):
            rows = H.faced_about(rows, THICK)
        with open(os.path.join(args.out, "%s.glb" % name), "wb") as out:
            out.write(R.glb(name, FINISH, rows, order))
        print(name, len(order))


if __name__ == "__main__":
    main()
