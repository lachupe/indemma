from __future__ import annotations

import argparse
import os
from functools import partial
from itertools import pairwise

import numpy as np

from tools.house_lab import earth_parts
from tools.house_lab import hewn_parts as H
from tools.house_lab import ring_parts as R

FINISH = "turf_bank"
HALF_LONG, HALF_DEEP, HIGH = 2.0, 0.5, 1.2
SHOULDER = 1.14
SECTION = ((0.0, 0.5), (0.06, 0.452), (0.16, 0.405), (0.32, 0.362), (0.5, 0.322), (0.68, 0.276), (0.83, 0.222), (0.93, 0.158), (0.985, 0.08), (1.0, 0.0))
HEM, LIP = 0.5, 0.028
UPPER = (0.0, 0.07, 0.34, 0.62, 0.84, 1.0)
STEP = 4.0 / 52
SEED = 11


def window(x):
    share = min(1.0, max(0.0, (HALF_LONG - abs(x)) / 0.4))
    return share * share * (3.0 - 2.0 * share)


def height(x):
    dip = 0.085 * max(0.0, H.noise(x * 2.9, 0.7, SEED) - 0.15)
    return SHOULDER + window(x) * (0.024 * H.noise(x * 1.7, 0.2, SEED + 1) + 0.016 * H.noise(x * 5.3, 0.4, SEED + 2) - dip)


def hem(x, side):
    """Where the hanging grass ends: a ragged edge, with tongues that reach well down."""
    ragged = 0.1 * H.noise(x * 1.8, side * 3.1, SEED + 3) + 0.09 * H.noise(x * 7.3, side * 1.7, SEED + 4)
    tongue = 0.42 * max(0.0, H.noise(x * 3.1, side * 2.3, SEED + 13) - 0.12)
    return HEM + 0.06 + window(x) * (ragged - tongue)


def bare(x, side):
    """How far down from the hem the earth shows, 0 where the turf runs on to the foot."""
    patch = max(0.0, H.noise(x * 1.6, side * 5.3, SEED + 5) + 0.3) * 0.46 + 0.09 * H.noise(x * 8.0, side * 2.0, SEED + 6)
    return max(0.0, patch) * window(x)


def shares(x, side):
    """The levels of one face from the foot to the top; the two at PATCH and PATCH + 1 bound the bare earth."""
    edge = hem(x, side)
    low = min(edge, max(0.14, edge - bare(x, side)))
    return [0.0, 0.06, min(0.14, low), low, edge, *(edge + (1.0 - edge) * part for part in UPPER[1:])]


PATCH = 3


def point(x, side, level, share):
    deep = float(np.interp(share, *zip(*SECTION, strict=True)))
    if level in (PATCH + 1, PATCH + 2):
        lip = LIP * min(1.0, bare(x, side) / 0.1)
        deep += lip * (1.0 if level == PATCH + 2 else 0.45)
    lumps = 0.03 * H.noise(x * 2.6, share * 4.0 + side, SEED + 7) + 0.014 * H.noise(x * 7.3, share * 11.0 + side, SEED + 8)
    lumps *= window(x) * min(1.0, share * 5.0) * min(1.0, (1.0 - share) * 7.0)
    return (x, share * height(x) + lumps * 0.4, side * max(0.0, min(HALF_DEEP, deep + lumps)))


def soil(x, share):
    light = 0.93 + 0.1 * window(x) * H.noise(x * 4.0, share * 9.0, SEED + 9) - 0.1 * max(0.0, 0.25 - share) * 4.0
    return (light * 1.0, light * 0.96, light * 0.9)


def turf(x, share, hang=True):
    mottle = 0.12 * H.noise(x * 3.3, share * 7.0, SEED + 10) + 0.07 * H.noise(x * 11.0, share * 19.0, SEED + 11)
    dry = max(0.0, H.noise(x * 2.1, share * 3.0, SEED + 12))
    light = (1.0 if hang else 0.82) + window(x) * mottle + 0.1 * share
    return (light * (1.0 + 0.16 * dry * window(x)), light, light * 0.9)


def crest(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.3, 0.02, 0.35)
    xs = earth_parts.rows_of(-HALF_LONG, HALF_LONG, STEP)
    faces = {side: np.array([[point(x, side, level, share) for level, share in enumerate(shares(x, side))] for x in xs]).transpose(1, 0, 2) for side in (1, -1)}
    peak = max(float(rows[:, :, 1].max()) for rows in faces.values())
    for side, rows in faces.items():
        rows[:, :, 1] *= HIGH / peak
        levels = [shares(x, side) for x in xs]
        for j in range(len(rows) - 1):
            slot, tones = (R.BASE, soil) if j == PATCH else (R.OUTER, partial(turf, hang=j > PATCH))
            for i in range(len(xs) - 1):
                corners = ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i))
                ids = [made.vertex(rows[a, b], smooth(rows, a, b, side), tones(xs[b], levels[b][a]), slot, 0.37) for a, b in corners]
                made.turned(ids, np.array((0.0, 0.3, side)))
    for i, x, way in ((0, -HALF_LONG, -1.0), (-1, HALF_LONG, 1.0)):
        for (front, back), (above, behind) in pairwise(zip(faces[1][:, i], faces[-1][:, i], strict=True)):
            ring = list(dict.fromkeys(tuple(p) for p in (front, above, behind, back)))
            if len(ring) > 2:
                made.turned([made.vertex(p, (way, 0.0, 0.0), turf(x, p[1] / HIGH), R.OUTER, 0.37) for p in ring], np.array((way, 0.0, 0.0)))
    for low, high in pairwise(xs):
        under = [(low, 0.0, -HALF_DEEP), (high, 0.0, -HALF_DEEP), (high, 0.0, HALF_DEEP), (low, 0.0, HALF_DEEP)]
        made.turned([made.vertex(p, (0.0, -1.0, 0.0), soil(p[0], 0.0), R.BASE, 0.37) for p in under], np.array((0.0, -1.0, 0.0)))
    return made


def smooth(rows, j, i, side):
    """The normal over the whole face, so that no line shows where the turf meets the earth."""
    last, far = len(rows) - 1, len(rows[0]) - 1
    across = rows[j, min(i + 1, far)] - rows[j, max(i - 1, 0)]
    low, high = max(j - 1, 0), min(j + 1, last)
    while high < last and np.linalg.norm(rows[high, i] - rows[low, i]) < 1e-6:
        high += 1
    up = rows[high, i] - rows[low, i]
    normal = np.cross(across, up) * side
    if i in (0, far):
        normal[0] = 0.0
    return normal if np.linalg.norm(normal) > 1e-9 else (0.0, 1.0, 0.0)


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
