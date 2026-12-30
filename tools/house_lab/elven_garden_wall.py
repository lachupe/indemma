from __future__ import annotations

import argparse
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import elven_battlement as E
from tools.house_lab import ring_parts as R
from tools.house_lab import stone_skin

HALF_LONG, HALF_DEEP, HIGH = 2.0, 0.25, 1.0
CORE_DEEP, BLOCK_DEEP = 0.13, 0.17
FOOT = ((0.22, 0.0), (0.22, 0.08), (0.18, 0.11), (CORE_DEEP, 0.13))
COURSES = ((0.12, 0.37), (0.37, 0.615), (0.615, 0.86))
JOINTS = ((-2.0, -0.7, 0.65, 2.0), (-2.0, -1.35, 0.0, 1.3, 2.0), (-2.0, -0.7, 0.65, 2.0))
COPING_JOINTS = (-2.0, -1.0, 0.25, 1.1, 2.0)
COPING_LOW = 0.855
GAP = 0.012


def block(made, x0, x1, y0, y1, deep, tone, seed, bevel):
    made.box((x0, y0, -deep), (x1, y1, deep), tone, R.BASE, seed, bevel)


def garden_wall(name):
    made = R.Part(name)
    core = (0.8, 0.795, 0.785)
    E.extruded(made, FOOT, -HALF_LONG, HALF_LONG, E.stone(made), 0.6)
    made.box((-HALF_LONG, 0.12, -CORE_DEEP), (HALF_LONG, COPING_LOW + 0.01, CORE_DEEP), core, R.BASE, 1.1, 0.004)
    for row, ((low, high), joints) in enumerate(zip(COURSES, JOINTS, strict=True)):
        for k, (a, b) in enumerate(pairwise(joints)):
            start = a if k == 0 else a + GAP / 2
            end = b if k == len(joints) - 2 else b - GAP / 2
            block(made, start, end, low, high - GAP / 2, BLOCK_DEEP, E.stone(made), 1.7 + row * 1.3 + k * 0.7, 0.022)
    for k, (a, b) in enumerate(pairwise(COPING_JOINTS)):
        block(made, a, b, COPING_LOW, HIGH, HALF_DEEP, E.stone(made), 5.4 + k * 0.6, 0.035)
    return made


PARTS = {"garden-wall": garden_wall}


def main():
    parser = argparse.ArgumentParser(description="Models the low garden wall of the Elves' stone (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        data, triangles, low, high = stone_skin.glb(name, rows, order)
        path = os.path.join(args.out, name + ".glb")
        with open(path + ".new", "wb") as handle:
            handle.write(data)
        os.replace(path + ".new", path)
        print("elven_garden_wall: %s %d triangles %s %s" % (name, triangles, np.round(low, 3).tolist(), np.round(high, 3).tolist()))


if __name__ == "__main__":
    main()
