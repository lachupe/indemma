from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import hewn_parts as H
from tools.house_lab import ring_parts as R
from tools.house_lab.bree_stone_parts import DEEP, HALF, HIGH

PARTS = {"living-wall": HALF, "living-half": HALF / 2, "living-corner": None}
LEVELS = (0, 0.12, 0.35, 0.67, 1.05, 1.47, 1.85, 2.2, 2.56, 2.9, 3.19, 3.5, 3.76, 3.99, HIGH)
BARK = np.array((0.82, 0.65, 0.48))
BRANCH = (0.83, 0.62, 0.39)
GREENS = ((0.38, 0.69, 0.19), (0.53, 0.8, 0.27), (0.86, 0.85, 0.35))


def bark(made, put, half, depth, out, seed):
    ribs = round(half * 7)
    positions, colours = [], []
    for y in LEVELS:
        ring, tones = [], []
        flare = (1 - 2 * y / HIGH) ** 8
        for i in range(4 * ribs + 1):
            t = i / (4 * ribs)
            s = (2 * t - 1) * half
            grain = H.noise(s * 2.4, y * 0.9, seed)
            twist = 0.098 * math.sin(1.7 * y + 2.2 * s + seed) + 0.142 * H.noise(s, y * 0.67, seed)
            x = s + twist * math.sin(math.pi * t)
            crack = H.noise(s * 11, y * 1.8, seed)
            ridge = (0, 0.83, 1, 0.64)[i % 4] * (0.8 + 0.2 * crack)
            relief = 0.015 + 0.067 * ridge + 0.025 * grain
            seam = min(1.0, min(i, 4 * ribs - i) / 3)
            d = depth - (0.178 - relief) * (1 - flare) * seam
            ring.append(put(x, y, d))
            shade = 0.35 + 0.68 * ridge + 0.17 * grain + 0.10 * math.sin(3.2 * s + seed) + 0.08 * crack
            moss = math.exp(-y * 2.5) * (1 + grain)
            tones.append((BARK + moss * np.array((-0.16, 0.008, -0.105))) * shade)
        positions.append(ring)
        colours.append(tones)
    H.grid(made, positions, out, lambda j, i: colours[j][i], 0.42)
    return positions


def leaf(made, base, tip, wide, tone):
    along = tip - base
    middle = base + 0.44 * along
    side = R.unit(np.cross(along, (0, 0, 1))) * wide
    points = [base, middle + side, tip, middle - side]
    for sign, value in ((1, 1.0), (-1, 0.64)):
        vein = middle + np.array((0, 0, 0.018 * sign))
        for i, (a, b) in enumerate(pairwise(points + [base])):
            face = [a, b, vein]
            made.quad(face[::sign], np.asarray(tone) * value * (0.78 if i < 2 else 1), R.BASE, 0.25)


def crown(made, half, depth):
    for sign in (-1, 1):
        limb = []
        for i in range(25):
            t = i / 24
            x = sign * half * (0.35 + 0.18 * math.sin(2.2 * t + 0.65) - 0.60 * math.sin(math.pi * t ** 4))
            x += 0.1 * math.sin(9 * t) * (1 - t)
            y = 0.12 + 3.89 * t + sign * 0.078 * math.sin(math.pi * t)
            root = 0.18 * (1 - t) ** 4
            z = depth - 0.094 - root + 0.072 * t - 0.16 * t ** 32 - (1 - sign) * 0.015 * t ** 3
            limb.append((np.array((x, y, z)), 0.092 - 0.078 * t, [1.0] * 6))
        made.round(limb, BRANCH, R.BASE, 0.1, 6, east=(0, 0, 1), capped=True)
        for i in (10 + sign, 13, 16, 18, 21):
            origin = limb[i][0]
            reach = sign * min(0.42, 0.23 * half) * (-1 if i in (9, 11, 16, 18) else 1)
            elbow = origin + (reach * 0.36, 0.18, depth - 0.040 - origin[2])
            end = elbow + (reach * 0.64, 0.12 if i > 13 else 0.31, -0.003)
            made.round([(origin, 0.029, [1] * 5), (elbow, 0.021, [1] * 5), (end, 0.009, [1] * 5)],
                       BRANCH, R.BASE, 0.32, 5, east=(0, 0, 1), capped=True)
            for j, (base, dx, dy) in enumerate(((elbow, -0.13, 0.21), (elbow, 0.15, -0.11), (end, 0.14, 0.16), (end, 0.17, -0.06))):
                tip = base + (dx * math.copysign(1, reach), dy, 0.023)
                leaf(made, base, tip, 0.067, GREENS[(i + j) % 3])


def model(name):
    half = PARTS[name]
    corner = half is None
    depth = 0.65 if corner else DEEP / 2
    centre = np.array((-0.5, 0.0, -0.5) if corner else (0, 0, -depth))
    made = R.Part(name)
    for side in range(4):
        out = np.array(((0, 0, 1), (1, 0, 0), (0, 0, -1), (-1, 0, 0))[side])
        right = np.cross((0, 1, 0), out)
        turn = np.stack((right, (0, 1, 0), out))

        def put(x, y, d, turn=turn):
            return centre + (x, y, d) @ turn

        if corner or side % 2 == 0:
            wide = depth if corner else half
            skin = bark(made, put, wide, depth, out, 9 + side)
            first = len(made.rows)
            crown(made, wide, depth)
            for i in range(first, len(made.rows)):
                row = made.rows[i]
                made.rows[i] = (*put(*row[:3]), *(row[3:6] @ turn), *row[6:])
        else:
            skin = [[put(x, y, half) for x in (-depth, depth)] for y in LEVELS]
            H.grid(made, skin, out, lambda j, i: BARK, 0.42)
        for ring, sign in ((skin[0], -1), (skin[-1], 1)):
            for a, b in pairwise(ring):
                points = [centre + (0, a[1], 0), a, b]
                made.quad(points[::sign], BARK, R.BASE, 0.42)
    rows, order = made.arrays()
    return R.glb(name, "lorien_mallorn", rows, order)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    for name in PARTS:
        (args.out / (name + ".glb")).write_bytes(model(name))


if __name__ == "__main__":
    main()
