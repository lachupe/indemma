from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import ring_parts as R
from tools.house_lab import stone_skin

HALF_LONG, BODY, FOOT_HIGH = 2.0, 0.15, 0.16
EMBRASURE, DIP, PEAK, MERLON_HALF = 0.9, 0.04, 1.305, 0.58
OPENINGS = tuple(-1.75 + 0.5 * k for k in range(8))
OPEN_HALF, SILL, SPRING, APEX = 0.15, 0.24, 0.46, 0.66
STRING_LOW, STRING_HIGH = 0.715, 0.775
MERLON_MARKS = (0.0, 0.25, 0.43, MERLON_HALF, 0.79)
BREACH = ((-0.3, 1.45), (0.12, 0.93), (0.42, 0.7), (0.68, 0.88), (0.92, 0.52), (1.18, 0.6), (1.4, 0.43), (1.68, 0.77), (1.96, 1.45))

FOOT = ((0.3, 0.0), (0.3, 0.085), (0.235, 0.115), (0.205, 0.15), (BODY, FOOT_HIGH + 0.02))
STRING = ((BODY, STRING_LOW), (0.2, STRING_LOW + 0.022), (0.2, STRING_HIGH - 0.014), (BODY, STRING_HIGH))
COPING = ((-0.155, -0.045), (-0.245, -0.008), (-0.2, 0.03), (0.0, 0.045), (0.2, 0.03), (0.245, -0.008), (0.155, -0.045))


def crest(x):
    off = abs((x % 2.0) - 1.0)
    if off >= MERLON_HALF:
        return EMBRASURE - DIP * math.sin((off - MERLON_HALF) / (1.0 - MERLON_HALF) * math.pi / 2)
    u = off / MERLON_HALF
    return EMBRASURE + (PEAK - EMBRASURE) * (0.62 * (1 - u ** 4) + 0.38 * (1 - u) ** 1.5)


def breach(x):
    return float(np.interp(x, [a for a, _ in BREACH], [b for _, b in BREACH], left=9.0, right=9.0))


def arch(x, middle):
    u = min(abs(x - middle) / OPEN_HALF, 1.0)
    return SPRING + (APEX - SPRING) * (0.5 * (1 - u * u) + 0.5 * (1 - u))


def marks(ruined):
    found = {-HALF_LONG, HALF_LONG}
    for merlon in (-1.0, 1.0):
        for off in MERLON_MARKS:
            found |= {merlon - off, merlon + off}
    for middle in OPENINGS:
        found |= {middle + OPEN_HALF * t for t in (-1.0, -0.6, 0.0, 0.6, 1.0)}
    if ruined:
        found |= {x for x, _ in BREACH if -HALF_LONG < x < HALF_LONG}
    return sorted({round(x, 4) for x in found})


def face(made, points, out, tone, seed, slot=R.BASE):
    made.turned([made.vertex(p, out, tone, slot, seed) for p in points], R.unit(np.asarray(out, float)))


def stone(made):
    return R.muted(made.rng, 0.94, 0.04, 0.015)


def extruded(made, profile, low, high, tone, seed, slot=R.BASE):
    for side in (1, -1):
        for (z0, y0), (z1, y1) in pairwise(profile):
            out = np.array((0.0, z0 - z1, side * (y1 - y0)))
            face(made, [(low, y0, side * z0), (high, y0, side * z0), (high, y1, side * z1), (low, y1, side * z1)], out, tone, seed, slot)
    for x, way in ((low, -1.0), (high, 1.0)):
        ring = [(x, y, z) for z, y in profile] + [(x, y, -z) for z, y in reversed(profile)]
        face(made, ring, (way, 0.0, 0.0), [c * 0.9 for c in tone], seed, slot)


def body(made, xs, top, ruined):
    for a, b in pairwise(xs):
        tone, seed = (0.94, 0.935, 0.925), 1.3
        middle = next((m for m in OPENINGS if abs((a + b) / 2 - m) < OPEN_HALF), None)
        spans = [((FOOT_HIGH, FOOT_HIGH), (top(a), top(b)))]
        if middle is not None:
            spans = [((FOOT_HIGH, FOOT_HIGH), (SILL, SILL))]
            over = (arch(a, middle), arch(b, middle))
            if top(a) > over[0] and top(b) > over[1]:
                spans.append((over, (top(a), top(b))))
                out = np.array((over[1] - over[0], -(b - a), 0.0))
                face(made, [(a, over[0], BODY), (b, over[1], BODY), (b, over[1], -BODY), (a, over[0], -BODY)], out, [c * 0.86 for c in tone], seed)
            face(made, [(a, SILL, BODY), (b, SILL, BODY), (b, SILL, -BODY), (a, SILL, -BODY)], (0.0, 1.0, 0.0), tone, seed)
        for z in (BODY, -BODY):
            for low, high in spans:
                face(made, [(a, low[0], z), (b, low[1], z), (b, high[1], z), (a, high[0], z)], (0.0, 0.0, z), tone, seed)
        if ruined and min(top(a), top(b)) < crest((a + b) / 2) - 0.01:
            over_top = (middle is None) or (top(a) > arch(a, middle) and top(b) > arch(b, middle))
            if over_top:
                face(made, [(a, top(a), BODY), (b, top(b), BODY), (b, top(b), -BODY), (a, top(a), -BODY)], (top(a) - top(b), b - a, 0.0),
                     [c * 0.82 for c in tone], 4.7)
    for middle in OPENINGS:
        for way in (1.0, -1.0):
            x = middle - way * OPEN_HALF
            high = min(SPRING, top(x))
            face(made, [(x, SILL, BODY), (x, high, BODY), (x, high, -BODY), (x, SILL, -BODY)], (way, 0.0, 0.0), (0.82, 0.815, 0.8), 2.2)
    for x, way in ((-HALF_LONG, -1.0), (HALF_LONG, 1.0)):
        face(made, [(x, FOOT_HIGH, BODY), (x, top(x), BODY), (x, top(x), -BODY), (x, FOOT_HIGH, -BODY)], (way, 0.0, 0.0), (0.85, 0.845, 0.83), 2.9)


def coping(made, run, tone, seed):
    bends = {round(m + way * off, 4) for m in (-1.0, 1.0) for off in MERLON_MARKS for way in (-1.0, 1.0)} | {0.0}
    run = [run[0], *(x for x in run[1:-1] if x in bends), run[-1]]
    path = [np.array((x, crest(x), 0.0)) for x in run]
    rows = [[middle + (0.0, y, z) for z, y in COPING] for middle in path]
    count = len(COPING)
    for low, high in pairwise(range(len(path))):
        for k in range(count):
            j = (k + 1) % count
            quad = (rows[low][k], rows[low][j], rows[high][j], rows[high][k])
            out = R.unit(sum(quad) / 4 - (path[low] + path[high]) / 2)
            face(made, quad, out, tone, seed, R.FRAME)
    for row, way in ((rows[0], path[0] - path[1]), (rows[-1], path[-1] - path[-2])):
        face(made, row, way, [c * 0.88 for c in tone], seed, R.FRAME)


def colonnette(made, x, side, tone, seed):
    z = side * (BODY + 0.012)
    wave = [1.0] * 5
    rings = [((x, FOOT_HIGH - 0.01, z), 0.052, wave), ((x, FOOT_HIGH + 0.055, z), 0.027, wave),
             ((x, SPRING + 0.035, z), 0.055, wave)]
    made.round(rings, tone, R.FRAME, seed, 5, capped=True)


def leaf(made, x, side, tone, seed):
    z = side * BODY
    outline = ((0.0, 0.84), (0.062, 0.96), (0.038, 1.09), (0.0, 1.2), (-0.038, 1.09), (-0.062, 0.96))
    heart = np.array((x, 1.0, z + side * 0.035))
    for i, (dx, y) in enumerate(outline):
        ex, ey = outline[(i + 1) % len(outline)]
        a, b = np.array((x + dx, y, z)), np.array((x + ex, ey, z))
        out = np.cross(a - heart, b - heart)
        if out[2] * side < 0:
            out = -out
        face(made, [a, b, heart], out, tone, seed, R.FRAME)


def parapet(name, ruined):
    made = R.Part(name)
    made.dirt = lambda p: (0.2 if ruined else 0.07) + 0.3 * math.exp(-max(p[1], 0.0) / 0.2)

    def top(x):
        return min(crest(x), breach(x)) if ruined else crest(x)

    xs = marks(ruined)
    for k in range(4):
        low = -HALF_LONG + k
        extruded(made, FOOT, low, low + 1.0, stone(made), 0.6 + k * 1.7)
    body(made, xs, top, ruined)
    run = []
    for x in xs:
        if top(x) >= crest(x) - 0.012:
            run.append(x)
        else:
            if len(run) > 1:
                coping(made, run, stone(made), 5.4)
            run = []
    if len(run) > 1:
        coping(made, run, stone(made), 5.4)
    strung = []
    for a, b in pairwise(xs):
        if min(top(a), top(b)) > STRING_HIGH + 0.02:
            if strung and abs(strung[-1][1] - a) < 1e-6 and b - strung[-1][0] <= 1.01:
                strung[-1][1] = b
            else:
                strung.append([a, b])
    for i, (a, b) in enumerate(strung):
        extruded(made, STRING, a, b, stone(made), 3.3 + i, R.FRAME)
    for k in range(7):
        x = -1.5 + 0.5 * k
        for side in (1, -1):
            if top(x) > SPRING + 0.08:
                colonnette(made, x, side, stone(made), 6.0 + k * 0.4)
    for x in (-1.0, 1.0):
        for side in (1, -1):
            if top(x) > 1.24:
                leaf(made, x, side, stone(made), 7.1)
    if ruined:
        for x, z, size, turn in ((0.55, 0.17, 0.12, 0.4), (0.98, -0.18, 0.1, 1.1), (1.34, 0.15, 0.085, 2.3), (1.5, -0.16, 0.11, 0.2), (0.2, -0.19, 0.075, 1.8)):
            way = np.array((math.cos(turn), 0.0, math.sin(turn)))
            across = np.array((-way[2], 0.0, way[0]))
            corners = []
            for y, shrink in ((0.08, 1.0), (0.08 + size, 0.78)):
                for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
                    p = way * sx * size * shrink + across * sz * size * 0.62 * shrink + (x, y + made.rng.uniform(-0.015, 0.015), z)
                    p[2] = min(0.3, max(-0.3, p[2]))
                    corners.append(tuple(p))
            made.hexa(corners, stone(made), R.BASE, made.rng.uniform(0, 8), 0.022)
    return made


def battlement(name):
    return parapet(name, False)


def battlement_ruined(name):
    return parapet(name, True)


PARTS = {"battlement": battlement, "battlement-ruined": battlement_ruined}


def main():
    parser = argparse.ArgumentParser(description="Models the low open parapet of the Elves' stone (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        data, triangles, low, high = stone_skin.glb(name, rows, order)
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(data)
        print("elven_battlement: %s %d triangles %s %s" % (name, triangles, np.round(low, 3).tolist(), np.round(high, 3).tolist()))


if __name__ == "__main__":
    main()
