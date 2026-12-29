from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import ring_parts as R

FINISH = "bree_timber"
HALF, CHAMFER = 0.215, 0.062
SHAFT_HIGH, HEAD_HIGH, FOOT_HIGH = 2.2, 1.35, 0.3
REACH = 0.98


def outline(half_wide, half_high, bevel):
    ring = []
    for sx, sy in ((1, -1), (1, 1), (-1, 1), (-1, -1)):
        turn = ((sx * half_wide, sy * (half_high - bevel)), (sx * (half_wide - bevel), sy * half_high))
        ring += turn if sx * sy > 0 else turn[::-1]
    return ring


def sweep(made, path, across, half_wide, half_high, tone, seed, bevel=0.028):
    across = np.asarray(across, float)
    path = [np.asarray(p, float) for p in path]
    section = outline(half_wide, half_high, bevel)
    rows = []
    for i, middle in enumerate(path):
        ahead = R.unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        up = R.unit(np.cross(ahead, across))
        rows.append([middle + across * x + up * y for x, y in section])
    count = len(section)
    for low, high in pairwise(range(len(path))):
        for k in range(count):
            j = (k + 1) % count
            corners = (rows[low][k], rows[low][j], rows[high][j], rows[high][k])
            out = (corners[0] + corners[1] + corners[2] + corners[3]) / 4 - (path[low] + path[high]) / 2
            shade = [c * (0.86 if k % 2 else 1.0) for c in tone]
            made.turned([made.vertex(p, out, shade, R.BASE, seed) for p in corners], R.unit(out))
    for row, way in ((rows[0], path[0] - path[1]), (rows[-1], path[-1] - path[-2])):
        made.turned([made.vertex(p, way, [c * 0.8 for c in tone], R.BASE, seed) for p in row], R.unit(way))


def peg(made, at, way, tone, size=0.038):
    at, way = np.asarray(at, float), R.unit(way)
    east = (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)
    wave = [1.0] * 6
    made.round([(at - way * 0.02, size, wave), (at + way * 0.045, size * 0.88, wave)],
               [c * 0.62 for c in tone], R.TURNED, 2.6, 6, east=east, capped=True)


def upright(made, low, high, tone, pieces):
    made.beam((0.0, low, 0.0), (0.0, high, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), HALF, HALF, tone, R.BASE, 3.1, pieces, CHAMFER, 0.011)


def foot(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.35, 0.15, 0.8)
    stone, tone = R.muted(made.rng, 0.82, 0.04), R.oak(made.rng)
    low = [(x * made.rng.uniform(0.425, 0.445), -0.04, z * made.rng.uniform(0.425, 0.445)) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    high = [(x * made.rng.uniform(0.355, 0.385), made.rng.uniform(0.155, 0.175), z * made.rng.uniform(0.355, 0.385))
            for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    made.hexa(low + high, stone, R.FRAME, 5.3, 0.045, skip=("under",))
    made.beam((0.0, 0.15, 0.0), (0.0, 0.235, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), 0.285, 0.285, [c * 0.92 for c in tone], R.BASE, 1.7, 1, 0.06, 0.0)
    made.beam((0.0, 0.235, 0.0), (0.0, FOOT_HIGH, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), HALF + 0.018, HALF + 0.018, tone, R.BASE, 3.1, 1, CHAMFER, 0.0)
    for side in range(4):
        turn = side * math.pi / 2
        out = np.array((math.sin(turn), 0.0, math.cos(turn)))
        along = np.array((out[2], 0.0, -out[0]))
        shift = made.rng.uniform(-0.07, 0.07)
        sweep(made, [out * 0.37 + along * shift + (0.0, 0.185, 0.0), out * 0.232 + along * shift + (0.0, 0.265, 0.0)], along, 0.038, 0.022,
              R.oak(made.rng), 4.2, 0.009)
    return made


def shaft(name):
    made = R.Part(name)
    upright(made, 0.0, SHAFT_HIGH, R.oak(made.rng), 6)
    return made


def head(name):
    made = R.Part(name)
    tone = R.oak(made.rng)
    upright(made, 0.0, 1.0, tone, 3)
    iron = R.iron_tone(made.rng)
    made.box((-HALF - 0.01, 0.07, -HALF - 0.01), (HALF + 0.01, 0.16, HALF + 0.01), iron, R.OUTER, 0.1, 0.012)
    block = [(x * 0.235, 0.96, z * 0.235) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    made.hexa(block + [(x * 0.315, 1.125, z * 0.315) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))], R.oak(made.rng), R.BASE, 6.4, 0.035)
    for side in range(4):
        turn = side * math.pi / 2
        out = np.array((math.sin(turn), 0.0, math.cos(turn)))
        along = np.array((out[2], 0.0, -out[0]))
        wood = R.oak(made.rng)
        heel, knee, tip = np.array((0.2, 0.13)), np.array((0.25, 0.93)), np.array((0.82, 1.17))
        curve = [(1 - t) ** 2 * heel + 2 * t * (1 - t) * knee + t * t * tip for t in np.linspace(0.0, 1.0, 7)]
        sweep(made, [out * r + (0.0, y, 0.0) for r, y in curve], along, 0.072, 0.068, wood, 1.3 + side)
        for r, y in ((0.245, 0.36), (0.66, 1.075)):
            peg(made, out * r + along * 0.072 + (0.0, y, 0.0), along, wood)
    for along, top in (((1.0, 0.0, 0.0), HEAD_HIGH), ((0.0, 0.0, 1.0), HEAD_HIGH - 0.006)):
        along = np.array(along)
        across = np.array((along[2], 0.0, along[0]))
        wood = R.oak(made.rng)
        made.beam(along * -0.7 + (0.0, (1.12 + top) / 2, 0.0), along * 0.7 + (0.0, (1.12 + top) / 2, 0.0), across, (0.0, 1.0, 0.0),
                  0.125, (top - 1.12) / 2, wood, R.BASE, 2.2 + top, 3, 0.03, 0.006)
        for way in (1, -1):
            ring = [(0.69, 1.12), (0.82, 1.135), (0.91, 1.18), (REACH, 1.245), (REACH, top), (0.69, top)]
            faces = [[along * way * r + across * side * 0.125 + (0.0, y, 0.0) for r, y in ring] for side in (1, -1)]
            for side, face in zip((1, -1), faces, strict=True):
                made.turned([made.vertex(p, across * side, wood, R.BASE, 3.6) for p in face], across * side)
            heart = along * way * 0.82 + np.array((0.0, 1.27, 0.0))
            for i in range(len(ring)):
                k = (i + 1) % len(ring)
                quad = (faces[0][i], faces[0][k], faces[1][k], faces[1][i])
                out = R.unit((quad[0] + quad[1]) / 2 - across * 0.125 - heart)
                made.turned([made.vertex(p, out, [c * 0.82 for c in wood], R.BASE, 3.6) for p in quad], out)
    return made


PARTS = {"post-foot": foot, "post-shaft": shaft, "post-head": head}


def main():
    parser = argparse.ArgumentParser(description="Models the hewn oak post of Bree and the Mannish halls (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(R.glb(name, FINISH, rows, order))
        print("post_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
