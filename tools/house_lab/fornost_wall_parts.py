from __future__ import annotations

import argparse
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import old_stone_parts as O
from tools.house_lab import pillar_parts as P
from tools.house_lab import ring_parts as R

FINISH = "fornost_ashlar"
LONG, HIGH, DEEP = O.LONG, O.HIGH, O.DEEP
CORNER_HALF = 0.55
HALF = LONG / 2
CORE = DEEP - 0.09
PLINTH, STRING_LOW, STRING_HIGH = 0.52, 3.3, 3.48
ROWS = ((0.52, 0.99), (0.99, 1.45), (1.45, 1.92), (1.92, 2.38), (2.38, 2.85), (2.85, 3.3), (3.48, 3.82), (3.82, HIGH))
BLOCK = 0.98
STONE_PROUD, PLINTH_PROUD, STRING_PROUD = 0.05, 0.085, 0.09
BEVEL = 0.011
WINDOW = (-0.45, 0.45, 2.38, 3.3)
GATE_LONG, GATE_HIGH, GATE_DEEP = 2.2, HIGH, 0.7
CLEAR_HALF, CLEAR_TOP = 1.2, 2.55
OLD, NEW, IRON = 0.86, 1.0, (0.5, 0.5, 0.5)
FILLED, CORED = (0.7, 0.024, 0.042), (0.5, 0.012, 0.02)


def old(rng):
    return R.muted(rng, OLD, 0.055, 0.035)


def new(rng):
    return R.muted(rng, NEW - 0.03, 0.025, 0.06)


def seed_of(made):
    return made.rng.uniform(0.0, 8.0)


def facing(core=CORE, way=-1):
    return R.front(core, way)


def dirty(high=HIGH):
    foul = R.masonry_dirt(high)
    return lambda p: foul(p) * 0.6


def part(name, high=HIGH):
    made = R.Part(name)
    made.dirt = dirty(high)
    return made


def lay(made, put, a, b, y0, y1, proud, tone=None, bevel=BEVEL, rough=0.004):
    if b - a > 0.05 and y1 - y0 > 0.05:
        made.stone(R.rect(a + R.JOINT * 0.7, y0 + R.JOINT * 0.7, b - R.JOINT * 0.7, y1 - R.JOINT * 0.7), put, tone or old(made.rng), seed_of(made), bevel=bevel, proud=proud, rough=rough)


def band(made, put, low, high, y0, y1, proud, wide=1.9, holes=()):
    for a, b in pairwise(R.seams(made.rng, low, high, 0, wide, 0.05)):
        for x0, x1 in clear((a, b), holes):
            lay(made, put, x0, x1, y0, y1, proud, bevel=0.022)


def clear(span, holes):
    out = [span]
    for low, high in holes:
        out = [(a, b) for x0, x1 in out for a, b in ((x0, min(x1, low)), (max(x0, high), x1)) if b - a > 0.02]
    return out


def ashlar(made, put, low, high, hole=None, mended=(), filled=(), gone=(), rows=ROWS):
    for i, (y0, y1) in enumerate(rows):
        for k, (a, b) in enumerate(pairwise(R.seams(made.rng, low, high, i, BLOCK, 0.07))):
            if (i, k) in gone or (i, k) in filled:
                rubble(made, put, a, b, y0, y1, *(CORED if (i, k) in gone else FILLED))
                continue
            fresh = (i, k) in mended
            for x0, x1, v0, v1 in O.cut_round((a, b, y0, y1), hole):
                lay(made, put, x0, x1, v0, v1, STONE_PROUD + (0.012 if fresh else made.rng.uniform(-0.007, 0.004)), new(made.rng) if fresh else None)


def rubble(made, put, a, b, y0, y1, light, near, far):
    rows = 3
    tall = (y1 - y0) / rows
    for j in range(rows):
        for x0, x1 in pairwise(R.seams(made.rng, a, b, j, 0.27, 0.22)):
            made.stone(R.rect(x0 + 0.014, y0 + j * tall + 0.012, x1 - 0.014, y0 + (j + 1) * tall - 0.012), put, R.muted(made.rng, light, 0.12, 0.09), seed_of(made), bevel=0.03,
                       proud=made.rng.uniform(near, far), rough=0.012)


def body(made, half, core=CORE, high=HIGH):
    O.flat_box(made, (-half, 0.0, -core), (half, high, 0.0), skip=("under",))


def dressed(made, half, **more):
    put = facing()
    band(made, put, -half, half, 0.0, PLINTH, PLINTH_PROUD, 1.3)
    ashlar(made, put, -half, half, **more)
    band(made, put, -half, half, STRING_LOW, STRING_HIGH, STRING_PROUD)
    return made


def wall(name):
    made = part(name)
    body(made, HALF)
    return dressed(made, HALF, mended={(3, 1)})


def half_wall(name):
    made = part(name)
    body(made, HALF / 2)
    return dressed(made, HALF / 2)


def patched(name):
    made = part(name)
    body(made, HALF)
    return dressed(made, HALF, mended={(1, 1), (1, 2), (2, 1), (2, 2), (5, 3)}, filled={(3, 2), (0, 3)})


def window(name):
    made = part(name)
    x0, x1, y0, y1 = WINDOW
    for low, high in (((-HALF, 0.0), (x0, HIGH)), ((x1, 0.0), (HALF, HIGH)), ((x0, 0.0), (x1, y0)), ((x0, y1), (x1, HIGH))):
        O.flat_box(made, (*low, -CORE), (*high, 0.0), skip=("under", "west", "east") if low[0] == x0 else ("under",))
    dressed(made, HALF, hole=(x0 - 0.2, x1 + 0.2, y0 - 0.16, y1), mended={(1, 3)})
    out = -CORE - STONE_PROUD - 0.02
    tone = old(made.rng)
    made.box((x0 - 0.2, y0 - 0.155, out - 0.03), (x1 + 0.2, y0 + 0.008, -CORE + 0.05), tone, R.BASE, seed_of(made), 0.02, 0.1)
    for way in (-1, 1):
        a, b = sorted((way * (x1 - 0.008), way * (x1 + 0.195)))
        made.box((a, y0 + 0.012, out), (b, y1 - 0.006, -CORE + 0.05), old(made.rng), R.BASE, seed_of(made), 0.018)
    made.box((x0 - 0.01, y0, -0.3), (x1 + 0.01, y1, -0.26), (0.1, 0.11, 0.13), R.BASE, 0.0, 0.004)
    for i in range(5):
        x = x0 + (x1 - x0) * (i + 1) / 6
        made.box((x - 0.017, y0 - 0.01, -0.62), (x + 0.017, y1 + 0.01, -0.586), IRON, R.OUTER, seed_of(made), 0.006)
    made.box((x0 - 0.01, (y0 + y1) / 2 - 0.018, -0.63), (x1 + 0.01, (y0 + y1) / 2 + 0.018, -0.576), IRON, R.OUTER, seed_of(made), 0.006)
    return made


def worn(name):
    made = part(name)
    body(made, HALF)
    return dressed(made, HALF, gone={(6, 1), (7, 1), (7, 2), (4, 3), (1, 0)}, filled={(2, 2)})


def broken(name):
    made = part(name)
    top = O.broken_line(((-2.0, 4.2), (-1.3, 4.2), (-0.8, 3.0), (0.1, 2.3), (0.8, 2.9), (1.4, 4.2), (2.0, 4.2)))
    rows = ((0.0, PLINTH), *ROWS[:6], (STRING_LOW, STRING_HIGH), *ROWS[6:])
    cells = list(pairwise(np.linspace(-HALF, HALF, 9).tolist()))
    put = facing()
    stood = []
    for i, (low, high) in enumerate(rows):
        runs = O.joined([(a, b) for a, b in cells if top((a + b) / 2) >= high - 0.1])
        stood.append((high, runs))
        for a, b in runs:
            O.flat_box(made, (a, low, -CORE), (b, high, 0.0), skip=("under",))
            wide, proud = (1.3, PLINTH_PROUD) if i == 0 else (1.9, STRING_PROUD) if low == STRING_LOW else (BLOCK, STONE_PROUD)
            for x0, x1 in pairwise(R.seams(made.rng, a, b, i, wide, 0.07)):
                lay(made, put, x0, x1, low, high, proud, bevel=0.03, rough=0.01)
    for _ in range(10):
        x, size = made.rng.uniform(-1.4, 1.5), made.rng.uniform(0.12, 0.26)
        base = max([0.0, *(high for high, runs in stood if any(a <= x - size and x + size <= b for a, b in runs))])
        if base + size * 0.8 < HIGH:
            z = made.rng.uniform(-0.6, -0.3)
            made.box((x - size, base - 0.05, z - size * 0.6), (x + size, base + size * 0.75, z + size * 0.6), old(made.rng), R.BASE, seed_of(made), 0.04, 0.3)
    return made


def corner(name):
    made, half = part(name), CORNER_HALF
    for i, (low, high) in enumerate(((0.0, PLINTH), *ROWS[:6], (STRING_LOW, STRING_HIGH), *ROWS[6:])):
        out = half if i == 0 or low == STRING_LOW else half - (0.035 if i % 2 else 0.05)
        made.box((-out, low + 0.003, -out), (out, high + (0.01 if high == HIGH else -0.003), out), old(made.rng), R.BASE, seed_of(made), 0.022, skip=("under",) if i == 0 else ())
    return made


def gate(name):
    made = part(name)
    deep = GATE_DEEP - 0.09
    jamb = CLEAR_HALF + 0.3
    for low, high in (((-GATE_LONG, 0.0), (-CLEAR_HALF, GATE_HIGH)), ((CLEAR_HALF, 0.0), (GATE_LONG, GATE_HIGH)), ((-CLEAR_HALF, CLEAR_TOP), (CLEAR_HALF, GATE_HIGH))):
        O.flat_box(made, (*low, -deep), (*high, deep), skip=("under",) if low[1] == 0.0 else ("west", "east"))
    for way in (-1, 1):
        put = facing(deep, way)
        hole = (-jamb, jamb, 0.0, CLEAR_TOP + 0.42)
        band(made, put, -GATE_LONG, GATE_LONG, 0.0, PLINTH, PLINTH_PROUD, 1.3, holes=((-jamb, jamb),))
        ashlar(made, put, -GATE_LONG, GATE_LONG, hole=hole)
        band(made, put, -GATE_LONG, GATE_LONG, STRING_LOW, STRING_HIGH, STRING_PROUD)
        for side in (-1, 1):
            a, b = sorted((side * CLEAR_HALF, side * jamb))
            for low, high in pairwise((0.0, 0.85, 1.7, CLEAR_TOP)):
                lay(made, put, a, b, low, high, STRING_PROUD, bevel=0.022)
        for x0, x1 in ((-jamb, -0.24), (-0.24, 0.24), (0.24, jamb)):
            lay(made, put, x0, x1, CLEAR_TOP, CLEAR_TOP + 0.42, STRING_PROUD + (0.015 if x0 == -0.24 else 0.0), bevel=0.022)
    return made


PARTS = {"wall": wall, "wall-half": half_wall, "wall-patched": patched, "wall-window": window, "wall-worn": worn, "wall-broken": broken, "corner": corner, "gate": gate, **P.PARTS}


def main():
    parser = argparse.ArgumentParser(description="Models the pale, mended ashlar of Fornost's houses inside and its ruined kind (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(R.glb(name, FINISH, rows, order))
        print("fornost_wall_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
