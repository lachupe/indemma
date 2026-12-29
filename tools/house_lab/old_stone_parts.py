from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import pillar_parts as P
from tools.house_lab import ring_parts as R

FINISH = "old_stone"
LONG, HIGH, DEEP = 4.0, 4.15, 1.0
STANDS_OUT = 0.1
CORE = DEEP - STANDS_OUT
COURSES = (0.78, 0.62, 0.7, 0.55, 0.6, 0.5, 0.4)
WIDE = 1.35
SLIT_HALF, SLIT_LOW, SLIT_HIGH, SPLAY = 0.14, 1.15, 2.85, 0.5
GATE_HALF_LONG, GATE_HIGH, GATE_DEEP, CLEAR_HALF, CLEAR_TOP, SPRING = 2.2, 4.4, 0.7, 1.4, 3.41, 2.3
VOUSSOIRS, VOUSSOIR = 11, 0.5
BREAST, MERLON_TOP, RUN_DEEP = 0.78, 1.38, 0.3
MERLONS = ((-1.58, -0.42), (0.42, 1.58))


def course_rows(top=HIGH):
    return [(low, min(top, high)) for low, high in pairwise(np.cumsum((0.0, *COURSES)).round(3).tolist()) if low < top - 0.05]


def tone_of(rng):
    return R.muted(rng, 0.84, 0.1, 0.025)


def flat_box(made, low, high, skip=(), soil=0.15):
    (x0, y0, z0), (x1, y1, z1) = low, high
    corners = {"front": ((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)), "back": ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)),
               "west": ((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)), "east": ((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)),
               "top": ((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)), "under": ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))}
    for name, ring in corners.items():
        if name not in skip:
            made.quad(ring, R.MORTAR, R.BASE, 0.0, soil=soil)


def masonry(made, low, high, put, hole=None, spans=None, tail=True, start=0, rows=None):
    for i, (y0, y1) in enumerate(rows or course_rows()):
        cuts = R.seams(made.rng, low, high, i + start, WIDE, 0.16)
        for k, (a, b) in enumerate(pairwise(cuts)):
            edge = tail and (i + start) % 2 == 1 and k in (0, len(cuts) - 2)
            lot = random.Random("old-stone-joint-%d" % i) if edge else made.rng
            tone, seed, proud = tone_of(lot), lot.uniform(0.0, 8.0), STANDS_OUT - (0.03 if edge else made.rng.uniform(0.012, 0.045))
            for x0, x1, v0, v1 in cut_round((a, b, y0, y1), hole):
                for x2, x3 in [(x0, x1)] if spans is None else within((x0, x1), spans[i]):
                    left = 0.0 if edge and k == 0 and x2 == a else R.JOINT
                    right = 0.0 if edge and k == len(cuts) - 2 and x3 == b else R.JOINT
                    made.stone(R.rect(x2 + left, v0 + R.JOINT, x3 - right, v1 - R.JOINT), put, tone, seed, bevel=0.03, proud=proud, rough=0.0 if edge else 0.01)


def within(stone, spans):
    cut = [(max(stone[0], low), min(stone[1], high)) for low, high in spans]
    return [(low, high) for low, high in cut if high - low > 0.12]


def cut_round(stone, hole):
    if hole is None:
        return [stone]
    x0, x1, y0, y1 = stone
    h0, h1, v0, v1 = hole
    if x1 <= h0 or x0 >= h1 or y1 <= v0 or y0 >= v1:
        return [stone]
    out = [(x0, h0, y0, y1), (h1, x1, y0, y1), (max(x0, h0), min(x1, h1), y0, v0), (max(x0, h0), min(x1, h1), v1, y1)]
    return [(a, b, c, d) for a, b, c, d in out if b - a > 0.1 and d - c > 0.1]


def facing():
    return R.front(CORE, -1)


def wall(name, half=LONG / 2):
    made = R.Part(name)
    made.dirt = R.masonry_dirt(HIGH)
    flat_box(made, (-half, 0.0, -CORE), (half, HIGH, 0.0), skip=("under",))
    masonry(made, -half, half, facing())
    return made


def half_wall(name):
    return wall(name, 1.0)


def slit(name):
    made = R.Part(name)
    made.dirt = R.masonry_dirt(HIGH)
    half = LONG / 2
    wide = SPLAY + 0.02
    for low, high in (((-half, 0.0), (-wide, HIGH)), ((wide, 0.0), (half, HIGH)), ((-wide, 0.0), (wide, SLIT_LOW)), ((-wide, SLIT_HIGH), (wide, HIGH))):
        flat_box(made, (*low, -CORE), (*high, 0.0), skip=("under", "west", "east") if low[0] == -wide else ("under",))
    for way in (-1, 1):
        near, far = SPLAY * way, SLIT_HALF * way
        ring = [(near, SLIT_LOW, -CORE), (far, SLIT_LOW, 0.0), (far, SLIT_HIGH, 0.0), (near, SLIT_HIGH, -CORE)]
        made.quad(ring if way > 0 else ring[::-1], tone_of(made.rng), R.BASE, 1.7, soil=0.3)
        rim = [(wide * way, SLIT_LOW, 0.0), (wide * way, SLIT_HIGH, 0.0), (far, SLIT_HIGH, 0.0), (far, SLIT_LOW, 0.0)]
        made.quad(rim if way > 0 else rim[::-1], R.MORTAR, R.BASE, 0.0)
    masonry(made, -half, half, facing(), hole=(-0.86, 0.86, SLIT_LOW - 0.3, SLIT_HIGH + 0.36))
    out = -DEEP
    for low, high in (((-0.85, SLIT_LOW - 0.29), (0.85, SLIT_LOW)), ((-0.85, SLIT_HIGH), (0.85, SLIT_HIGH + 0.35))):
        made.box((*low, out), (*high, -CORE + 0.02), tone_of(made.rng), R.BASE, made.rng.uniform(0, 8), 0.03, 0.2)
    for way in (-1, 1):
        for y0, y1 in ((SLIT_LOW, SLIT_LOW + 0.9), (SLIT_LOW + 0.9, SLIT_HIGH)):
            a, b = sorted((SPLAY * way, 0.85 * way))
            made.box((a, y0 + 0.008, out), (b, y1 - 0.008, -CORE + 0.02), tone_of(made.rng), R.BASE, made.rng.uniform(0, 8), 0.03)
    return made


def broken_line(points):
    xs, ys = zip(*points, strict=True)
    return lambda x: float(np.interp(x, xs, ys))


def broken(name, points):
    made, half = R.Part(name), LONG / 2
    made.dirt = R.masonry_dirt(HIGH)
    top, rows = broken_line(points), course_rows()
    cells = list(pairwise(np.linspace(-half, half, 9).tolist()))
    spans = [joined([(a, b) for a, b in cells if top((a + b) / 2) >= high - 0.12]) for _, high in rows]
    for (low, high), runs in zip(rows, spans, strict=True):
        for a, b in runs:
            flat_box(made, (a, low, -CORE), (b, high, 0.0), skip=("under",))
    masonry(made, -half, half, facing(), spans=spans)
    for _ in range(9):
        x = made.rng.uniform(-half + 0.4, half - 0.4)
        size = made.rng.uniform(0.16, 0.36)
        z = made.rng.uniform(-CORE + 0.24, -0.25)
        base = max([0.0, *[high for (_, high), runs in zip(rows, spans, strict=True) if any(a <= x - size and x + size <= b for a, b in runs)]])
        if base + size * 0.75 > HIGH:
            continue
        made.box((x - size, base - 0.05, z - size * 0.6), (x + size, base + size * 0.75, z + size * 0.6), tone_of(made.rng), R.BASE, made.rng.uniform(0, 8), 0.05, 0.3)
    return made


def joined(cells):
    out = []
    for low, high in cells:
        if out and out[-1][1] == low:
            out[-1] = (out[-1][0], high)
        else:
            out.append((low, high))
    return out


def broken_high(name):
    return broken(name, ((-2.0, 4.2), (-1.0, 4.2), (-0.55, 3.0), (0.2, 2.7), (0.9, 3.4), (1.5, 4.2), (2.0, 4.2)))


def bow(x):
    return SPRING + (CLEAR_TOP - SPRING) * math.sqrt(max(0.0, 1.0 - (x / CLEAR_HALF) ** 2))


def outer_bow(k):
    turn = math.pi * (1 - k / VOUSSOIRS)
    x, y = CLEAR_HALF * math.cos(turn), SPRING + (CLEAR_TOP - SPRING) * math.sin(turn)
    nx, ny = math.cos(turn) * (CLEAR_TOP - SPRING), math.sin(turn) * CLEAR_HALF
    long = math.hypot(nx, ny)
    return (x, y), (x + nx / long * VOUSSOIR, y + ny / long * VOUSSOIR)


def gate(name):
    made, deep, body = R.Part(name), GATE_DEEP - STANDS_OUT, GATE_HALF_LONG
    made.dirt = R.masonry_dirt(GATE_HIGH)
    rng = made.rng
    xs = [CLEAR_HALF * math.cos(math.pi * (1 - k / 14)) for k in range(15)]
    crown = [outer_bow(k)[1] for k in range(VOUSSOIRS + 1)]
    over = lambda x: float(np.interp(x, [p[0] for p in crown], [p[1] for p in crown])) if crown[0][0] < x < crown[-1][0] else SPRING
    rows = [(0.0, 0.8), (0.8, 1.55), (1.55, SPRING)]
    for way in (1, -1):
        put = R.front(deep, way)
        for low, high in ((-body, -CLEAR_HALF), (CLEAR_HALF, body)):
            made.quad([put(low, 0.0, 0.0), put(high, 0.0, 0.0), put(high, GATE_HIGH, 0.0), put(low, GATE_HIGH, 0.0)], R.MORTAR, R.BASE, 0.0)
            masonry(made, low, high, put, tail=False, rows=rows)
        for a, b in pairwise(xs):
            made.quad([put(a, bow(a), 0.0), put(b, bow(b), 0.0), put(b, GATE_HIGH, 0.0), put(a, GATE_HIGH, 0.0)], R.MORTAR, R.BASE, 0.0)
        for k in range(VOUSSOIRS):
            (a, b), (d, c) = outer_bow(k), outer_bow(k + 1)
            ring = np.array((a, d, c, b))
            ring = ring.mean(0) + (ring - ring.mean(0)) * 0.965
            made.stone([tuple(p) for p in ring], put, tone_of(rng), rng.uniform(0, 8), bevel=0.03, proud=STANDS_OUT)
        for i, (low, high) in enumerate(((SPRING, 3.05), (3.05, 3.65), (3.65, GATE_HIGH))):
            for a, b in pairwise(R.seams(rng, -body, body, i, WIDE, 0.1)):
                line = [(x, max(low + R.JOINT, over(x) + R.JOINT)) for x in np.linspace(a + R.JOINT, b - R.JOINT, 7)]
                keep = [p for p in line if p[1] < high - 0.09]
                if len(keep) < 2 or keep[-1][0] - keep[0][0] < 0.14:
                    continue
                if all(p[1] <= low + R.JOINT + 1e-6 for p in keep):
                    keep = [keep[0], keep[-1]]
                made.stone([*keep, (keep[-1][0], high - R.JOINT), (keep[0][0], high - R.JOINT)], put, tone_of(rng), rng.uniform(0, 8), bevel=0.03, proud=STANDS_OUT - 0.03)
    for way in (1, -1):
        x = CLEAR_HALF * way
        ring = [(x, 0.0, -deep), (x, 0.0, deep), (x, SPRING, deep), (x, SPRING, -deep)]
        made.quad(ring[::-1] if way > 0 else ring, tone_of(rng), R.BASE, 2.1, soil=0.2)
        end = [(body * way, 0.0, deep), (body * way, 0.0, -deep), (body * way, GATE_HIGH, -deep), (body * way, GATE_HIGH, deep)]
        made.quad(end if way > 0 else end[::-1], R.MORTAR, R.BASE, 0.0)
        for z in (1, -1):
            a, b = sorted((x, x + 0.34 * way))
            lo, hi = sorted((deep * z, GATE_DEEP * z))
            made.box((a, SPRING - 0.2, lo), (b, SPRING, hi), tone_of(rng), R.BASE, rng.uniform(0, 8), 0.02)
    for a, b in pairwise(xs):
        pull = R.unit(np.array((-(bow(b) - bow(a)), b - a, 0.0)))
        made.quad([(a, bow(a), deep), (a, bow(a), -deep), (b, bow(b), -deep), (b, bow(b), deep)], tone_of(rng), R.BASE, rng.uniform(0, 8), [-pull] * 4, 0.1)
    made.quad([(-body, GATE_HIGH, deep), (body, GATE_HIGH, deep), (body, GATE_HIGH, -deep), (-body, GATE_HIGH, -deep)], R.MORTAR, R.BASE, 0.0)
    return made


def corner(name):
    made, half = R.Part(name), 0.52
    made.dirt = R.masonry_dirt(HIGH)
    for i, (low, high) in enumerate(course_rows()):
        out = half - (0.0 if i % 2 else 0.03)
        made.box((-out, low + 0.004, -out), (out, high - 0.004, out), tone_of(made.rng), R.BASE, made.rng.uniform(0, 8), 0.035, skip=("under",) if i == 0 else ())
    return made


def merlon_run(name, tops):
    made = R.Part(name)
    made.dirt = R.masonry_dirt(MERLON_TOP)
    rng, half = made.rng, LONG / 2
    marks = (-2.0, -1.0, 0.0, 1.0, 2.0)
    for low, high in ((0.0, 0.42), (0.42, BREAST)):
        for a, b in pairwise(marks if low == 0.0 else (-2.0, -1.45, -0.55, 0.55, 1.45, 2.0)):
            made.box((a + 0.004, low, -RUN_DEEP), (b - 0.004, high, RUN_DEEP), tone_of(rng), R.BASE, rng.uniform(0, 8), 0.03, skip=("under",) if low == 0.0 else ())
    for (a, b), top in zip(MERLONS, tops, strict=True):
        if top <= BREAST + 0.05:
            continue
        made.box((max(a, -half), BREAST - 0.05, -RUN_DEEP + 0.03), (min(b, half), top - 0.13, RUN_DEEP - 0.03), tone_of(rng), R.BASE, rng.uniform(0, 8), 0.035, skip=("under",))
        if top > MERLON_TOP - 0.02:
            low, x0, x1, out = top - 0.15, a - 0.04, b + 0.04, RUN_DEEP
            made.hexa([(x0, low, out), (x1, low, out), (x1, low, -out), (x0, low, -out), (x0, top, 0.09), (x1, top, 0.09), (x1, top, -0.09), (x0, top, -0.09)], tone_of(rng), R.BASE, rng.uniform(0, 8), 0.02)
    return made


def battlement(name):
    return merlon_run(name, (MERLON_TOP,) * 2)


def battlement_ruined(name):
    made = merlon_run(name, (MERLON_TOP, 1.02))
    for _ in range(4):
        x, size = made.rng.uniform(0.3, 1.8), made.rng.uniform(0.1, 0.2)
        made.box((x - size, BREAST - 0.06, -0.18), (x + size, BREAST + size, 0.14), tone_of(made.rng), R.BASE, made.rng.uniform(0, 8), 0.04)
    return made


PARTS = {"wall": wall, "wall-half": half_wall, "wall-slit": slit, "wall-broken": broken_high, "gate": gate, "corner": corner,
         "battlement": battlement, "battlement-ruined": battlement_ruined, **P.PARTS}


def main():
    parser = argparse.ArgumentParser(description="Models the old stone of the forts and towers of the open land (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(R.glb(name, FINISH, rows, order))
        print("old_stone_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
