from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import earth_parts
from tools.house_lab import hewn_parts as H
from tools.house_lab import ring_parts as R

FINISH = "turf_bank"
HALF_LONG, HALF_DEEP, HIGH, SAG = 2.0, 0.5, 1.2, 0.28
BANK = ((-0.5, 0.0), (-0.485, 0.14), (-0.445, 0.34), (-0.385, 0.54), (-0.315, 0.72))
TURF = ((-0.315, 0.72), (-0.245, 0.85), (-0.155, 0.945), (-0.06, 0.99), (0.0, 1.0),
        (0.06, 0.99), (0.155, 0.945), (0.245, 0.85), (0.315, 0.72))
STEP = 4.0 / 24
SEED = 11


def height(x):
    return HIGH - SAG * (1.0 + math.cos(math.pi * x)) / 2.0


def window(x):
    share = min(1.0, max(0.0, (HALF_LONG - abs(x)) / 0.4))
    return share * share * (3.0 - 2.0 * share)


def point(x, z, share):
    lumps = 0.035 * H.noise(x * 2.3, share * 4.0 + z * 3.0, SEED) + 0.015 * H.noise(x * 7.0, share * 11.0 + z * 9.0, SEED + 1)
    lumps *= window(x) * min(1.0, share * 4.0) * min(1.0, (1.0 - share) * 6.0)
    deep = max(-HALF_DEEP, min(HALF_DEEP, z + math.copysign(lumps, z)))
    return (x, min(HIGH, share * height(x) + lumps * 0.5), deep)


def soil(x, share):
    light = 0.98 + 0.07 * H.noise(x * 4.0, share * 9.0, SEED + 2) - 0.14 * max(0.0, 0.25 - share) * 4.0
    return (light * 1.02, light, light * 0.95)


def turf(x, share):
    light = 1.0 + 0.11 * H.noise(x * 3.3, share * 8.0, SEED + 3) + 0.05 * H.noise(x * 11.0, share * 23.0, SEED + 4)
    return (light * 0.98, light, light * 0.92)


def crest(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.35, 0.03, 0.5)
    xs = earth_parts.rows_of(-HALF_LONG, HALF_LONG, STEP)
    mirrored = tuple((-z, share) for z, share in reversed(BANK))
    for section, tones, slot in ((BANK, soil, R.BASE), (TURF, turf, R.OUTER), (mirrored, soil, R.BASE)):
        rows = [[point(x, z, share) for x in xs] for z, share in section]

        def out(j, i, section=section):
            (z0, y0), (z1, y1) = section[min(j, len(section) - 2)], section[min(j, len(section) - 2) + 1]
            return (0.0, z1 - z0, -(y1 - y0))

        H.grid(made, rows, out, lambda j, i, section=section, tones=tones: tones(xs[i], section[j][1]), 0.37, slot)
    whole = (*BANK, *TURF[1:], *mirrored[1:])
    for x, way in ((-HALF_LONG, -1.0), (HALF_LONG, 1.0)):
        ring = [point(x, z, share) for z, share in whole]
        made.turned([made.vertex(p, (way, 0.0, 0.0), soil(x, p[1] / HIGH), R.BASE, 0.37) for p in ring], np.array((way, 0.0, 0.0)))
    for low, high in pairwise(xs):
        under = [(low, 0.0, -HALF_DEEP), (high, 0.0, -HALF_DEEP), (high, 0.0, HALF_DEEP), (low, 0.0, HALF_DEEP)]
        made.turned([made.vertex(p, (0.0, -1.0, 0.0), soil(p[0], 0.0), R.BASE, 0.37) for p in under], np.array((0.0, -1.0, 0.0)))
    return made


PARTS = {"bank-crest": crest}


def main():
    parser = argparse.ArgumentParser(description="Models the grassed crest of an earth rampart (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        path = os.path.join(args.out, name + ".glb")
        with open(path + ".new", "wb") as handle:
            handle.write(R.glb(name, FINISH, rows, order))
        os.replace(path + ".new", path)
        print(name, len(order))


if __name__ == "__main__":
    main()
