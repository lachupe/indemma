from __future__ import annotations

import math
from functools import partial
from itertools import pairwise

import numpy as np

from tools.house_lab import joint_caps as J
from tools.house_lab import ring_parts as R
from tools.house_lab.post_parts import sweep

FOOT_HIGH, SHAFT_HIGH, HEAD_HIGH = 0.6, 3.0, 0.6
NECK = 0.4
FLUTES, PER_FLUTE, HOLLOW = 14, 3, 0.085
ROUND = 24


def stone_tone(rng):
    return R.muted(rng, 0.85, 0.07, 0.025)


def flutes():
    return [1.0 - HOLLOW * math.sin(math.pi * (k % PER_FLUTE) / PER_FLUTE) ** 0.7 for k in range(FLUTES * PER_FLUTE)]


def revolved(made, profile, waves, tone, seed, bites=()):
    sides = len(waves[0])
    for i, ((r0, y0), (r1, y1)) in enumerate(pairwise(profile)):
        rings = []
        for (radius, y), wave in (((r0, y0), waves[i]), ((r1, y1), waves[i + 1])):
            row = []
            for k in range(sides):
                angle = math.tau * k / sides
                out = np.array((math.sin(angle), 0.0, math.cos(angle)))
                reach = radius * wave[k]
                for turn, low, high, deep in bites:
                    near = math.cos(angle - turn)
                    if low < y < high and near > 0.8:
                        reach -= deep * ((near - 0.8) / 0.2) ** 0.6
                row.append(out * reach + (0.0, y, 0.0))
            rings.append(row)
        slope = np.array((0.0, r0 - r1, 0.0)) / max(y1 - y0, abs(r0 - r1), 1e-6)
        ids = []
        for row in rings:
            laid = []
            for k in range(sides):
                along = row[(k + 1) % sides] - row[k - 1]
                flat = R.unit(np.array((-along[2], 0.0, along[0])))
                if flat @ (row[k] * (1.0, 0.0, 1.0)) < 0:
                    flat = -flat
                lean = 1.0 if y1 - y0 > 1e-6 else 0.0
                normal = flat * lean + slope if y1 - y0 > 1e-6 else (0.0, 1.0 if r0 > r1 else -1.0, 0.0)
                laid.append(made.vertex(row[k], normal, tone, R.BASE, seed))
            ids.append(laid)
        low_ids, high_ids = ids
        for k in range(sides):
            j = (k + 1) % sides
            out = (rings[0][k] + rings[1][j]) * (0.5, 0.0, 0.5)
            out = R.unit(out) + slope * 2 if y1 - y0 > 1e-6 else np.array((0.0, 1.0 if r0 > r1 else -1.0, 0.0))
            for face in ((low_ids[k], low_ids[j], high_ids[j]), (low_ids[k], high_ids[j], high_ids[k])):
                made.turned(list(face), out)


def mouldings(made, profile, tone, seed, sides=ROUND, bites=()):
    revolved(made, profile, [[1.0] * sides] * len(profile), tone, seed, bites)


def slab(made, half, low, high, tone, seed, bevel=0.035, skip=(), broken=()):
    corners = []
    for y in (low, high):
        for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
            bite = next((deep for at, deep in broken if at == (sx, sz) and y == high), 0.0)
            corners.append((sx * (half - bite), y - bite * 0.7, sz * (half - bite)))
    made.hexa(corners, tone, R.BASE, seed, bevel, skip=skip)


def foot(name, worn=False):
    made = R.Part("pillar-foot-worn" if worn else "pillar-foot")
    made.dirt = R.foot_dirt(0.45, 0.16, 0.85)
    rng = made.rng
    slab(made, 0.56, -0.04, 0.2, stone_tone(rng), 1.4, 0.04, ("under",), (((1, 1), 0.11),) if worn else ())
    low = [(x * 0.515, 0.2, z * 0.515) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    made.hexa(low + [(x * 0.455, 0.275, z * 0.455) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))], stone_tone(rng), R.BASE, 2.2, 0.02, skip=("under",))
    mouldings(made, [(0.465, 0.27), (0.505, 0.3), (0.512, 0.34), (0.49, 0.38), (0.44, 0.4), (0.432, 0.46), (0.462, 0.49), (0.466, 0.52), (0.44, 0.55),
                     (NECK, 0.565), (NECK, FOOT_HIGH)], stone_tone(rng), 3.3, bites=((0.7, 0.25, 0.505, 0.09), (3.9, 0.25, 0.505, 0.06)) if worn else ())
    return J.close_part(made, J.UP)


def shaft(name, worn=False):
    made = R.Part("pillar-shaft-worn" if worn else "pillar-shaft")
    made.dirt = lambda p: 0.14
    rng = made.rng
    wave, plain = flutes(), [1.0 - HOLLOW * 0.45] * (FLUTES * PER_FLUTE)
    for i, (low, high) in enumerate(pairwise((0.0, 1.08, 2.02, SHAFT_HIGH))):
        tone, seed = stone_tone(rng), 1.1 + i * 2.3
        heights = [low, low + 0.014, *(np.linspace(low, high, 6)[1:-1].tolist() if worn else []), high - 0.014, high]
        radii = [NECK - 0.016, *[NECK] * (len(heights) - 2), NECK - 0.016]
        bites = ((1.9, low + 0.12, low + 0.7, 0.085), (4.6, high - 0.5, high - 0.05, 0.065)) if worn and i != 1 else (((0.3, 1.2, 1.8, 0.1),) if worn else ())
        rows = [list(wave) for _ in heights]
        if worn:
            for row in rows[2:-2]:
                for k in range(len(row)):
                    row[k] = min(row[k], plain[k] + 0.035 + rng.uniform(-0.012, 0.012))
        revolved(made, list(zip(radii, heights, strict=True)), rows, tone, seed, bites)
    return J.close_part(J.close_part(made, J.DOWN), J.UP)


def head(name, worn=False):
    made = R.Part("pillar-head-worn" if worn else "pillar-head")
    made.dirt = lambda p: 0.16 + 0.3 * math.exp(-max(HEAD_HIGH - p[1], 0.0) / 0.25)
    rng = made.rng
    mouldings(made, [(NECK, 0.0), (NECK, 0.05), (0.437, 0.07), (0.437, 0.11), (NECK, 0.13), (0.408, 0.2), (0.438, 0.28), (0.515, 0.36)],
              stone_tone(rng), 2.7, bites=((2.4, 0.04, 0.37, 0.085),) if worn else ())
    leaf = stone_tone(rng)
    for k in range(8):
        if worn and k in (3, 4):
            continue
        angle = math.tau * (k + 0.5) / 8
        out = np.array((math.sin(angle), 0.0, math.cos(angle)))
        along = np.array((out[2], 0.0, -out[0]))
        curve = [(0.405, 0.13), (0.43, 0.23), (0.51, 0.335), (0.558, 0.308)]
        sweep(made, [out * r + (0.0, y, 0.0) for r, y in curve], along, 0.055, 0.02, leaf, 4.0 + k * 0.3, 0.012)
    broken = (((-1, 1), 0.13), ((1, -1), 0.05)) if worn else ()
    top = [(x * 0.485, 0.36, z * 0.485) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    made.hexa(top + [(x * 0.545, 0.44, z * 0.545) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))], stone_tone(rng), R.BASE, 5.1, 0.02)
    slab(made, 0.565, 0.44, HEAD_HIGH, stone_tone(rng), 6.2, 0.035, (), broken)
    return J.close_part(made, J.DOWN)


PARTS = {"pillar-foot": foot, "pillar-shaft": shaft, "pillar-head": head,
         "pillar-foot-worn": partial(foot, worn=True), "pillar-shaft-worn": partial(shaft, worn=True), "pillar-head-worn": partial(head, worn=True)}
