from __future__ import annotations

import argparse
import math
import os

import numpy as np

from tools.house_lab import hewn_parts as H
from tools.house_lab import joint_caps as J
from tools.house_lab import lorien_parts as L
from tools.house_lab import ring_parts as R

FOOT_HIGH, SHAFT_HIGH, HEAD_HIGH = 0.75, 2.0, 0.9
RIBS, RADIUS, SWELL = 8, 0.33, 0.034
COLUMNS = RIBS * 4


def rib(angle, twist=0.0):
    return RADIUS + SWELL * abs(math.cos(RIBS / 2 * (angle - twist))) ** 0.6


def turned_surface(made, heights, reach, tones, seed, slot=R.BASE, columns=COLUMNS):
    angles = [math.tau * k / columns for k in range(columns + 1)]
    points = [[(reach(a, y) * math.sin(a), y, reach(a, y) * math.cos(a)) for a in angles] for y in heights]
    H.grid(made, points, lambda j, i: (math.sin(angles[min(i, columns)]), 0.0, math.cos(angles[min(i, columns)])),
           lambda j, i: tones(angles[i % columns], heights[j]), seed, slot)


def wood(light):
    def tone(angle, y):
        shade = light + 0.05 * H.noise(angle * 2.6, y * 1.3, 6) + 0.1 * (abs(math.cos(RIBS / 2 * (angle - y / SHAFT_HIGH * math.tau / RIBS))) - 0.6)
        return (shade * 1.015, shade, shade * 0.975)
    return tone


def band(made, low, high, inner, proud, columns=COLUMNS):
    profile = ((low, 0.0), ((low + high) / 2, proud), (high, 0.0))
    angles = [math.tau * k / columns for k in range(columns + 1)]
    points = [[((inner(a) + lift) * math.sin(a), y, (inner(a) + lift) * math.cos(a)) for a in angles] for y, lift in profile]
    silver = L.silver(made.rng)
    H.grid(made, points, lambda j, i: (math.sin(angles[min(i, columns)]), 0.0, math.cos(angles[min(i, columns)])),
           lambda j, i: silver, 0.9, R.OUTER)


def flat(made, y, reach, way, tone, columns=COLUMNS, slot=R.BASE):
    angles = [math.tau * k / columns for k in range(columns + 1)]
    points = [[(reach(a) * share * math.sin(a), y, reach(a) * share * math.cos(a)) for a in angles] for share in (0.0, 1.0)]
    H.grid(made, points, (0.0, way, 0.0), lambda j, i: tone, 1.4, slot)


def shaft(name):
    made = R.Part(name)
    heights = [SHAFT_HIGH * k / 10 for k in range(11)]
    turned_surface(made, heights, lambda a, y: rib(a, y / SHAFT_HIGH * math.tau / RIBS), wood(0.96), 2.1)
    return J.close_part(J.close_part(made, J.DOWN), J.UP)


def foot(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.35, 0.1, 0.55)
    heights = [0.0, 0.05, 0.12, 0.22, 0.35, 0.5, 0.62, FOOT_HIGH]

    def reach(angle, y):
        low = max(0.0, 1.0 - y / 0.62)
        root = max(0.0, math.cos(3.0 * angle)) ** 8
        swell = 1.0 + 0.14 * H.noise(angle * 2.1, 0.5, 11)
        return rib(angle) + 0.09 * low ** 2 + 0.44 * root * low ** 2.2 * swell

    turned_surface(made, heights, reach, wood(0.92), 3.2, columns=40)
    flat(made, 0.0, lambda a: reach(a, 0.0), -1.0, (0.7, 0.68, 0.64), 40)
    band(made, 0.6, 0.69, rib, 0.028)
    return J.close_part(made, J.UP)


def head(name):
    made = R.Part(name)
    shape = ((0.0, 0.0), (0.22, 0.0), (0.36, 0.008), (0.48, 0.035), (0.6, 0.08), (0.7, 0.15), (0.78, 0.23))

    def reach(angle, y):
        return rib(angle) + float(np.interp(y, [h for h, _ in shape], [w for _, w in shape]))

    turned_surface(made, [h for h, _ in shape], reach, wood(0.95), 2.5)
    band(made, 0.07, 0.17, rib, 0.028)

    def top(angle):
        return 0.62 + 0.05 * abs(math.cos(RIBS / 2 * angle)) ** 3

    turned_surface(made, (0.77, 0.81, 0.86, HEAD_HIGH), lambda a, y: top(a) - (0.03 if y in (0.77, HEAD_HIGH) else 0.0), wood(1.0), 4.4)
    flat(made, 0.77, lambda a: top(a) - 0.03, -1.0, (0.85, 0.83, 0.8))
    flat(made, HEAD_HIGH, lambda a: top(a) - 0.03, 1.0, (0.98, 0.96, 0.92))
    band(made, 0.81, 0.86, top, 0.016)
    wave = [1.0] * 5
    for k in range(RIBS):
        angle = math.tau * k / RIBS
        out = np.array((math.sin(angle), 0.0, math.cos(angle)))
        path = ((0.33, 0.18, 0.052), (0.385, 0.34, 0.056), (0.42, 0.48, 0.052), (0.475, 0.61, 0.045), (0.55, 0.715, 0.038), (0.64, 0.775, 0.028))
        made.round([(out * r + (0.0, y, 0.0), thick, wave) for r, y, thick in path], L.pale(made.rng, 1.02, 0.02), R.BASE, 1.3 + k, sides=5)
        silver = L.silver(made.rng)
        tip = out * 0.645 + (0.0, 0.765, 0.0)
        made.round([(tip + (0.0, lift, 0.0), size, wave) for lift, size in ((-0.085, 0.0), (-0.05, 0.028), (-0.02, 0.034), (0.01, 0.018))],
                   silver, R.OUTER, 0.6, sides=5)
    return J.close_part(made, J.DOWN)


PARTS = {"pillar-foot": foot, "pillar-shaft": shaft, "pillar-head": head}


def main():
    parser = argparse.ArgumentParser(description="Models the pillar of the mallorn-timber guard posts (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, "%s.glb" % name), "wb") as out:
            out.write(R.glb(name, L.FLET, rows, order))
        print(name, len(order))


if __name__ == "__main__":
    main()
