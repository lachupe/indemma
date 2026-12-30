from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import post_parts
from tools.house_lab import ring_parts as R

ACROSS = np.array((1.0, 0.0, 0.0))
UP = np.array((0.0, 1.0, 0.0))


def inset(outline, by):
    points = [np.asarray(p, float) for p in outline]
    out = []
    for i, p in enumerate(points):
        a, b = R.unit(p - points[i - 1]), R.unit(points[(i + 1) % len(points)] - p)
        inward_a, inward_b = np.array((-a[1], a[0])), np.array((-b[1], b[0]))
        out.append(p + (inward_a + inward_b) * by / max(0.5, 1.0 + float(inward_a @ inward_b)))
    return out


def slab(made, outline, back, front, tone, slot, seed, bevel=0.012):
    points = [np.asarray(p, float) for p in outline]
    inner = inset(points, bevel)
    middle = sum(points) / len(points)

    def face(ring, z, way, shade):
        ids = [made.vertex((p[0], p[1], z), (0.0, 0.0, way), [c * shade for c in tone], slot, seed) for p in ring]
        for i in range(1, len(ids) - 1):
            made.turned([ids[0], ids[i], ids[i + 1]], np.array((0.0, 0.0, way)))

    def band(low, z_low, high, z_high, lean, shade):
        for i in range(len(points)):
            k = (i + 1) % len(points)
            edge = points[k] - points[i]
            side = R.unit((edge[1], -edge[0], 0.0))
            out = R.unit(side + (0.0, 0.0, lean))
            corners = ((*low[i], z_low), (*low[k], z_low), (*high[k], z_high), (*high[i], z_high))
            if (points[i] + points[k]) @ side[:2] / 2 - middle @ side[:2] < 0:
                out, side = -out, -side
            made.turned([made.vertex(p, out, [c * shade for c in tone], slot, seed) for p in corners], out)

    face(inner, front, 1.0, 1.0)
    face(inner, back, -1.0, 1.0)
    band(points, front - bevel, inner, front, 1.0, 0.8)
    band(inner, back, points, back + bevel, -1.0, 0.8)
    band(points, back + bevel, points, front - bevel, 0.0, 0.7)


def box_outline(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def planks(made, half, count, thick, top, tone, bevel=0.016, warp=0.006, arc=1):
    rng = made.rng
    widths = np.array([rng.uniform(0.82, 1.18) for _ in range(count)])
    cuts = -half + np.concatenate([[0.0], np.cumsum(widths / widths.sum() * 2 * half)])
    for a, b in pairwise(cuts):
        crown = [(x, top(x)) for x in np.linspace(b, a, arc + 1)]
        deep = thick - rng.uniform(0.0, warp)
        slab(made, [(a, 0.0), (b, 0.0), *crown], -deep, deep, tone(rng), R.BASE, rng.uniform(0, 8), bevel)


def strap(made, start, end, high, face, way, tone, tip=0.12):
    (x0, y0), (x1, y1) = start, end
    along = R.unit((x1 - x0, y1 - y0, 0.0))[:2]
    side = np.array((-along[1], along[0])) * high / 2
    heel, neck, point = np.array(start), np.array(end) - along * tip, np.array(end)
    outline = [heel - side, neck - side * 0.62, point, neck + side * 0.62, heel + side]
    slab(made, outline, min(face, face + 0.028 * way), max(face, face + 0.028 * way), tone, R.OUTER, made.rng.uniform(0, 8), 0.007)


def stud(made, x, y, face, way, size=0.026):
    R.rivet(made, (x, y, face), way, size)


def torus(made, centre, radius, thick, tone, slot, sides=5, pieces=10):
    centre = np.asarray(centre, float)
    rings = [(centre + (radius * math.sin(math.tau * k / pieces), radius * math.cos(math.tau * k / pieces), 0.0), thick, [1.0] * sides)
             for k in range(pieces + 1)]
    made.round(rings, tone, slot, 1.9, sides, east=(0.0, 0.0, 1.0))


def pull(made, x, y, face, way, tone):
    plate = [(x + 0.07 * math.cos(math.tau * k / 8), y + 0.07 * math.sin(math.tau * k / 8)) for k in range(8)]
    slab(made, plate, min(face, face + 0.014 * way), max(face, face + 0.014 * way), tone, R.OUTER, 2.4, 0.005)
    torus(made, (x, y - 0.075, face + 0.026 * way), 0.072, 0.012, tone, R.OUTER)
    R.rivet(made, (x, y, face), way, 0.026)


def spike(made, at, way, long, wide, tone, slot):
    at, way = np.asarray(at, float), np.asarray(way, float)
    east = (1.0, 0.0, 0.0) if abs(way[0]) < 0.9 else (0.0, 1.0, 0.0)
    made.round([(at, wide, [1.0] * 5), (at + way * long, 0.0, [1.0] * 5)], tone, slot, 3.3, 5, east=east)


def old_oak(rng):
    return tuple(c * rng.uniform(0.86, 1.08) for c in R.oak(rng))


def mannish_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.4, 0.06, 0.6)
    half, spring, crown, face = 1.31, 2.42, 3.36, 0.068

    def top(x):
        return spring + (crown - spring) * math.sqrt(max(0.0, 1.0 - (x / half) ** 2 * 0.985))

    planks(made, half, 9, face, lambda x: top(x) if abs(x) > 1e-3 else crown, old_oak, arc=3)
    iron = R.iron_tone(made.rng)
    for way in (1, -1):
        for y in (0.45, 1.55, 2.45):
            strap(made, (half - 0.012, y), (-0.72, y), 0.14, face * way - 0.004 * way, way, iron, 0.22)
            for x in (1.18, 0.8, 0.4, 0.0, -0.36):
                stud(made, x, y, (face + 0.026) * way, way)
        pull(made, -0.98, 1.34, (face - 0.004) * way, way, iron)
        for x in (-1.08, -0.54, 0.0, 0.54, 1.08):
            stud(made, x, 0.12, (face - 0.004) * way, way, 0.022)
    for way in (1, -1):
        made.box((-half + 0.005, 0.02, min(0.0, 0.125 * way)), (-half + 0.03, 0.05, max(0.0, 0.125 * way)), iron, R.OUTER, 0.4, 0.004)
    return made


def mannish_stone_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.5, 0.1, 0.85)
    rng = made.rng
    half, spring, crown, face, joint = 1.31, 2.42, 3.36, 0.125, 0.007

    def top(x):
        return spring + (crown - spring) * math.sqrt(max(0.0, 1.0 - (x / half) ** 2 * 0.985))

    def reach(y):
        rise = max(0.0, (y - spring) / (crown - spring))
        return min(half, half * math.sqrt(max(0.0, 1.0 - rise * rise) / 0.985))

    def block(x0, x1, y0, y1, deep):
        wide = reach(y0 + 0.12)
        left, right = max(x0, -wide), min(x1, wide)
        left, right = left + joint * (left > -half), right - joint * (right < half)
        low = y0 + joint * (y0 > 0)
        ragged = lambda: rng.uniform(0.0, 0.014)
        under = [(x, low + ragged() * (0 < i < 3) * (y0 > 0)) for i, x in enumerate(np.linspace(left, right, 4))]
        over = [(x, min(y1 - joint * (y1 < crown - 0.01), top(x)) - ragged() * (0 < i < 5) * (y1 < crown - 0.01)) for i, x in enumerate(np.linspace(right, left, 6 if y1 < crown - 0.01 else 7))]
        ends = [(right - ragged() * (right < half), (low + over[0][1]) / 2)], [(left + ragged() * (left > -half), (low + over[-1][1]) / 2)]
        tone = R.muted(rng, 0.84, 0.11, 0.035)
        slab(made, under + ends[0] + over + ends[1], -deep, deep, tone, R.BASE, rng.uniform(0, 8), rng.uniform(0.022, 0.034))

    core = [(-half + 0.004, 0.01), (half - 0.004, 0.01), *((x, top(x) - 0.004) for x in np.linspace(half - 0.004, 0.004 - half, 31))]
    slab(made, core, -0.075, 0.075, (0.5, 0.48, 0.45), R.BASE, 1.3, 0.006)
    low = 0.0
    courses = ((0.52, (0.18,)), (0.46, (-0.52, 0.66)), (0.5, (-0.08,)), (0.44, (-0.7, 0.44)), (0.5, (0.3,)), (0.46, (-0.4, 0.5)), (0.48, ()))
    for row, (high, cuts) in enumerate(courses):
        for i, (x0, x1) in enumerate(pairwise((-half, *cuts, half))):
            block(x0, x1, low, low + high, face if (row, i) == (0, 0) else face - rng.uniform(0.004, 0.022))
        low += high
    return made


def iron_gate_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.4, 0.05, 0.5)
    rng, half = made.rng, 0.66
    iron = R.iron_tone(rng)
    bars = np.linspace(-half + 0.058, half - 0.058, 7)

    def head(x):
        return 2.3 + 1.11 * math.sqrt(max(0.0, 1.0 - ((x + half) / (2 * half)) ** 2))

    for i, x in enumerate(bars):
        stile = i in (0, len(bars) - 1)
        wide = 0.03 if stile else 0.019
        crown = head(x) - 0.225
        sides = 4 if stile else 6
        made.round([((x, 0.0, 0.0), wide, [1.0] * sides), ((x, crown, 0.0), wide, [1.0] * sides)], iron, R.OUTER, 0.8 + i, sides, turn=math.pi / 4, capped=True)
        collar = [((x, crown - 0.03, 0.0), wide * 1.1, [1.0] * 6), ((x, crown, 0.0), wide * 1.7, [1.0] * 6), ((x, crown + 0.03, 0.0), wide * 0.9, [1.0] * 6),
                  ((x, crown + 0.09, 0.0), wide * 1.9, [1.0] * 6), ((x, crown + 0.22, 0.0), 0.0, [1.0] * 6)]
        made.round(collar, iron, R.OUTER, 1.4, 6)
    bend = [(x, head(x) - 0.32, 0.0) for x in np.linspace(-half, bars[-1], 14)]
    made.round([(point, 0.028, [1.0] * 6) for point in bend], iron, R.OUTER, 2.7, 6, east=(0.0, 0.0, 1.0))
    for y, high in ((0.1, 0.11), (0.52, 0.055), (1.34, 0.055), (1.58, 0.055), (2.34, 0.08)):
        made.box((-half, y - high / 2, -0.032), (half, y + high / 2, 0.032), iron, R.OUTER, y, 0.01)
    for way in (1, -1):
        for x in bars:
            stud(made, x, 0.1, 0.032 * way, way, 0.018)
            stud(made, x, 2.34, 0.032 * way, way, 0.018)
    for a, b in pairwise(bars):
        torus(made, ((a + b) / 2, 1.46, 0.0), 0.078, 0.011, iron, R.OUTER, 4, 8)
    for k in (1, 3, 5):
        torus(made, (bars[k], 2.0, 0.0), 0.105, 0.011, iron, R.OUTER, 4, 10)
    for x, z in ((-half + 0.03, 0.06), (half - 0.03, -0.06)):
        for y in (0.1, 2.34):
            made.box((x - 0.03, y - 0.03, min(0.0, z)), (x + 0.03, y + 0.03, max(0.0, z)), iron, R.OUTER, 0.6, 0.008)
    return made


def timber_gate_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.5, 0.07, 0.75)
    half, top, face = 0.715, 3.46, 0.048
    planks(made, half, 5, face, lambda x: top, old_oak, 0.022, 0.01)
    iron = R.iron_tone(made.rng)
    rng = made.rng
    for way in (1, -1):
        for low, high in ((0.56, 1.66), (2.06, 3.1)):
            post_parts.sweep(made, [(-half + 0.1, low, 0.055 * way), (half - 0.1, high, 0.055 * way)], (-0.6, 0.6, 0.0), 0.075, 0.018, old_oak(rng), 4.6, 0.008)
        for y in (0.4, 1.86, 3.26):
            strap(made, (half - 0.004, y), (-half + 0.03, y), 0.16, 0.046 * way, way, iron, 0.14)
            for x in np.linspace(-0.5, 0.6, 5):
                stud(made, x, y, 0.072 * way, way, 0.034)
        pull(made, -0.45, 1.34, (face + 0.004) * way, way, iron)
    for x in (-half + 0.012, half - 0.012):
        for y in (0.4, 3.26):
            made.box((x - 0.012, y - 0.09, -0.1), (x + 0.012, y + 0.09, 0.1), iron, R.OUTER, y, 0.006)
    return made


def old_stone_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.5, 0.1, 0.8)
    half, top, face = 0.55, 2.6, 0.026

    def weathered(rng):
        return tuple(c * rng.uniform(0.82, 1.02) for c in R.muted(rng, 0.66, 0.05, 0.03))

    planks(made, half, 5, face, lambda x: top, weathered, 0.012, 0.007)
    iron = R.iron_tone(made.rng)
    for way in (1, -1):
        for y in (0.34, 2.2):
            strap(made, (half - 0.004, y), (-0.34, y), 0.1, (face - 0.003) * way, way, iron, 0.18)
            for x in (0.43, 0.2, -0.04):
                stud(made, x, y, (face + 0.006) * way, way, 0.022)
        for x in (-0.44, -0.22, 0.0, 0.22, 0.44):
            stud(made, x, 1.27, face * way - 0.004 * way, way, 0.02)
        pull(made, -0.37, 1.16, (face - 0.007) * way, way, iron)
    made.box((-half, 0.0, -0.06), (-half + 0.03, 0.06, 0.06), iron, R.OUTER, 0.3, 0.006)
    return made


def orc_leaf(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.35, 0.03, 0.5)
    rng, half, top, face = made.rng, 0.69, 2.69, 0.062

    def black(rng):
        return tuple(c * rng.uniform(0.42, 0.66) for c in R.oak(rng))

    highs = {}
    planks(made, half, 5, face, lambda x: highs.setdefault(round(float(x), 4), top - rng.uniform(0.0, 0.07)), black, 0.026, 0.018)
    iron = tuple(c * 0.7 for c in R.iron_tone(rng))
    for way in (1, -1):
        for start, end in (((half - 0.006, 0.42), (-half + 0.06, 0.55)), ((-half + 0.006, 2.06), (half - 0.06, 2.22)), ((half - 0.09, 0.62), (-half + 0.1, 1.98))):
            strap(made, start, end, 0.13, (face - 0.01) * way, way, iron, 0.1)
            a, b = np.array(start), np.array(end)
            for t in (0.12, 0.38, 0.64, 0.86):
                x, y = a + (b - a) * t
                spike(made, (x, y, (face + 0.014) * way), (0.0, 0.0, way), 0.125 - face - 0.014, 0.03, iron, R.OUTER)
        pull(made, -0.42, 1.3, (face - 0.004) * way, way, iron)
    for y in (0.5, 2.1):
        made.box((half - 0.03, y - 0.1, -0.11), (half, y + 0.1, 0.11), iron, R.OUTER, y, 0.008)
    for x, high in ((-0.46, 2.69), (0.1, 2.66)):
        spike(made, (x, high - 0.14, 0.0), (0.0, 1.0, 0.0), 0.14, 0.035, iron, R.OUTER)
    return made


def timber_gate(name):
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.6, 0.1, 0.85)
    rng, half, top = made.rng, 1.475, 3.5
    iron = R.iron_tone(rng)
    for way in (1, -1):
        for deep, z in ((0.205, 0.44), (0.21, -0.44)):
            post_parts.sweep(made, [(way * (half + 0.2), 0.0, z), (way * (half + 0.2), top + 0.02, z)], ACROSS, 0.2, deep, old_oak(rng), 1.0 + z, 0.05)
        made.box((min(way * half, way * (half + 0.12)), 0.0, -0.25), (max(way * half, way * (half + 0.12)), top, 0.25), old_oak(rng), R.BASE, 2.7, 0.02)
        for k, (a, b) in enumerate(((1.87, 2.035), (2.035, 2.2))):
            x = way * (a + b) / 2
            made.round([((x, 0.0, 0.0), 0.082, [1.0] * 8), ((x, 3.9 - 0.12 * k, 0.0), 0.076, [1.0] * 8), ((x, 4.14 - 0.12 * k, 0.0), 0.0, [1.0] * 8)],
                       old_oak(rng), R.BASE, 3.0 + k, 8)
        for y in (0.55, 2.55):
            for z in (-0.658, 0.658):
                made.box((min(way * (half + 0.02), way * (half + 0.39)), y, min(z - 0.015, z + 0.015)), (max(way * (half + 0.02), way * (half + 0.39)), y + 0.12, max(z - 0.015, z + 0.015)), iron, R.OUTER, y, 0.008)
                for x in (half + 0.09, half + 0.31):
                    stud(made, way * x, y + 0.06, z + math.copysign(0.014, z), math.copysign(1, z), 0.03)
        made.box((min(way * (half + 0.1), way * 2.19), 0.0, -0.03), (max(way * (half + 0.1), way * 2.19), 3.9, 0.03), R.oak(rng), R.BASE, 4.0, 0.0)
    made.box((-2.19, 3.85, -0.03), (2.19, 4.1, 0.03), R.oak(rng), R.BASE, 4.5, 0.0)
    post_parts.sweep(made, [(-2.2, top + 0.2, 0.0), (0.0, top + 0.212, 0.0), (2.2, top + 0.2, 0.0)], UP, 0.2, 0.68, old_oak(rng), 5.2, 0.06)
    for k in range(12):
        a, b = -2.2 + 4.4 * k / 12, -2.2 + 4.4 * (k + 1) / 12
        high = 4.4 - 0.16 - (0.0 if k % 2 else rng.uniform(0.02, 0.09))
        slab(made, [(a + 0.004, 3.9), (b - 0.004, 3.9), (b - 0.004, high), ((a + b) / 2, high + 0.16), (a + 0.004, high)], -0.11, 0.11, old_oak(rng), R.BASE, rng.uniform(0, 8), 0.018)
    for z in (-0.14, 0.14):
        made.box((-2.2, 3.98, z - 0.04), (2.2, 4.08, z + 0.04), old_oak(rng), R.BASE, 6.0, 0.012)
    for x in (-half - 0.2, -0.55, 0.55, half + 0.2):
        for way in (1, -1):
            post_parts.peg(made, (x, top + 0.2, 0.655 * way), (0.0, 0.0, way), R.oak(rng), 0.05)
    return made


PARTS = {
    "mannish/door-leaf": (mannish_leaf, "bree_timber"),
    "mannish/door-leaf-stone": (mannish_stone_leaf, "old_stone"),
    "mannish/gate-leaf-iron": (iron_gate_leaf, "bree_timber"),
    "timber/gate-leaf": (timber_gate_leaf, "bree_timber"),
    "timber/gate": (timber_gate, "bree_timber"),
    "old_stone/door-leaf": (old_stone_leaf, "bree_timber"),
    "orc_camp/door-leaf-narrow": (orc_leaf, "orc_timber"),
}


def main():
    parser = argparse.ArgumentParser(description="Models the door leaves and timber gates that replace the old wall kits' (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    for path, (make, finish) in PARTS.items():
        folder, name = path.split("/")
        os.makedirs(os.path.join(args.out, folder), exist_ok=True)
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, path + ".glb"), "wb") as handle:
            handle.write(R.glb(name, finish, rows, order))
        print("leaf_parts: %s %d triangles %s %s" % (path, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
