from __future__ import annotations

import argparse
import math
import os
from itertools import pairwise

import numpy as np

from tools.house_lab import ring_parts as R
from tools.house_lab import stone_skin
from tools.house_lab.post_parts import sweep

TOP = 4.15
BACK, FACE, SUNK = -0.6, -0.05, 0.075
FOOT = ((-0.02, 0.0), (0.0, 0.02), (0.0, 0.27), (-0.022, 0.3), (-0.022, 0.325), (FACE, 0.34))
BAND = ((FACE, 3.79), (-0.012, 3.805), (0.0, 3.835), (0.0, 3.85), (-0.03, 3.866), (-0.03, 4.054), (0.0, 4.07), (0.0, TOP))
FOOT_HIGH, BAND_LOW = 0.34, 3.79
CLEAR, SPRING, CROWN = 0.85, 2.04, 3.6
GATE_HALF, GATE_FACE, GATE_OUT = 2.2, 0.65, 0.7
CORNER_AT = -0.5

TOPS = {
    "wall": ((-2.0, TOP), (-0.75, TOP), (-0.66, 3.82), (-0.34, 3.74), (-0.27, 3.47), (0.14, 3.51), (0.22, 3.7), (0.56, 3.76), (0.66, TOP), (2.0, TOP)),
    "wall-broken": ((-2.0, TOP), (-1.62, TOP), (-1.55, 3.64), (-1.16, 3.55), (-1.08, 3.05), (-0.6, 2.93), (-0.52, 2.5), (0.12, 2.38), (0.2, 2.68), (0.68, 2.77),
                    (0.76, 3.33), (1.24, 3.46), (1.34, 3.8), (1.58, TOP), (2.0, TOP)),
    "wall-window": ((-2.0, TOP), (0.5, TOP), (0.6, 3.84), (1.02, 3.73), (1.1, 3.62), (1.5, 3.68), (1.6, TOP), (2.0, TOP)),
    "wall-half": ((-1.0, TOP), (-0.3, TOP), (-0.22, 3.8), (0.16, 3.72), (0.24, 3.52), (0.56, 3.6), (0.64, TOP), (1.0, TOP)),
    "gate": ((-GATE_HALF, TOP), (-1.9, TOP), (-1.82, 3.82), (-1.35, 3.74), (-1.27, TOP), (0.72, TOP), (0.8, 3.66), (1.2, 3.56), (1.27, 3.14),
             (1.68, 3.2), (1.76, 3.7), (1.95, TOP), (GATE_HALF, TOP)),
}
NICHES = {
    "wall": ((-1.0, 0.56, 0.62, 2.35, 3.25), (1.0, 0.56, 0.62, 2.35, 3.25)),
    "wall-broken": ((-1.0, 0.52, 0.62, 1.55, 2.25), (1.0, 0.52, 0.62, 1.55, 2.25)),
    "wall-window": ((-0.62, 0.44, 1.12, 2.55, 3.3), (0.62, 0.44, 1.12, 2.55, 3.3)),
    "wall-half": ((0.0, 0.52, 0.62, 2.35, 3.2),),
    "gate": (),
}


def pointed(half, spring, crown):
    high = crown - spring
    radius = (high * high + half * half) / (2 * half)
    return half - radius, radius


def arch_at(off, half, spring, crown, out=0.0):
    middle, radius = pointed(half, spring, crown)
    return spring + math.sqrt(max((radius + out) ** 2 - (off - middle) ** 2, 0.0))


def arch_path(centre, half, spring, crown, out, steps=5):
    middle, radius = pointed(half, spring, crown)
    most = math.acos(-middle / (radius + out))
    right = [(middle + (radius + out) * math.cos(most * k / steps), spring + (radius + out) * math.sin(most * k / steps)) for k in range(steps + 1)]
    right[-1] = (0.0, right[-1][1])
    return [(centre - x, y) for x, y in right] + [(centre + x, y) for x, y in right[-2::-1]]


def mottle(p):
    return 1.0 + 0.04 * math.sin(2.9 * p[0] + 1.3 * p[1] + 2.0 * p[2]) * math.sin(2.1 * p[1] - 1.7 * p[0]) + 0.025 * math.sin(7.3 * p[0] + 5.1 * p[1])


def stone(made, light=0.93):
    return R.muted(made.rng, light, 0.04, 0.015)


def mossed(tone, share):
    return tuple(c * (1.0 - share) + g * share for c, g in zip(tone, (0.55, 0.64, 0.4), strict=True))


def face(made, points, out, tone, seed, slot=R.BASE):
    out = R.unit(np.asarray(out, float))
    made.turned([made.vertex(p, out, [c * mottle(p) for c in tone], slot, seed) for p in points], out)


def sheet(made, a, b, low, high, z, way, tone, seed):
    rows = max(1, math.ceil(max(high[0] - low[0], high[1] - low[1]) / 0.95))
    for i in range(rows):
        s, t = i / rows, (i + 1) / rows
        left = (low[0] + (high[0] - low[0]) * s, low[0] + (high[0] - low[0]) * t)
        right = (low[1] + (high[1] - low[1]) * s, low[1] + (high[1] - low[1]) * t)
        face(made, [(a, left[0], z), (b, right[0], z), (b, right[1], z), (a, left[1], z)], (0.0, 0.0, way), tone, seed)


def marks(low, high, top, niches, extra=()):
    found = {low, high, *(x for x, _ in top), *extra}
    for centre, half, *_ in niches:
        found |= {centre + half * t for t in (-1.0, -0.78, -0.52, -0.26, 0.0, 0.26, 0.52, 0.78, 1.0)}
    found |= {float(x) for x in np.arange(math.ceil(low / 0.5) * 0.5, high, 0.5)}
    out = []
    for x in sorted(x for x in found if low <= x <= high):
        if not out or x - out[-1] > 0.012:
            out.append(x)
        elif x == high:
            out[-1] = x
    return out


def heights(top):
    return lambda x: float(np.interp(x, [a for a, _ in top], [b for _, b in top]))


def extruded(made, profile, a, b, middle, tone, seed, slot=R.BASE, sides=(1, -1)):
    for side in sides:
        laid = [(middle + side * (z - middle), y) for z, y in profile]
        for (z0, y0), (z1, y1) in pairwise(laid):
            out = (0.0, -side * (z1 - z0), side * (y1 - y0))
            face(made, [(a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1)], out, tone, seed, slot)
        spine = laid[0][0] - side * 0.06
        for x, way in ((a, -1.0), (b, 1.0)):
            for (z0, y0), (z1, y1) in pairwise(laid):
                face(made, [(x, y0, spine), (x, y0, z0), (x, y1, z1), (x, y1, spine)], (way, 0.0, 0.0), [c * 0.9 for c in tone], seed, slot)


def body(made, xs, top, niches, front, back, window):
    tone, deep = (0.93, 0.915, 0.89), SUNK
    for a, b in pairwise(xs):
        middle = (a + b) / 2
        niche = next((n for n in niches if abs(middle - n[0]) < n[1]), None)
        tops = (top(a), top(b))
        if niche:
            centre, half, sill, spring, crown = niche
            over = tuple(min(arch_at(abs(x - centre), half, spring, crown), y) for x, y in zip((a, b), tops, strict=True))
        for z, way in ((front, 1.0), (back, -1.0)):
            if not niche:
                sheet(made, a, b, (FOOT_HIGH, FOOT_HIGH), tops, z, way, tone, 1.3)
                continue
            sheet(made, a, b, (FOOT_HIGH, FOOT_HIGH), (sill, sill), z, way, tone, 1.3)
            if tops[0] > over[0] + 1e-3 or tops[1] > over[1] + 1e-3:
                sheet(made, a, b, over, tops, z, way, tone, 1.3)
            if not window:
                sheet(made, a, b, (sill, sill), over, z - way * deep, way, [c * 0.88 for c in tone], 2.1)
                face(made, [(a, sill, z), (b, sill, z), (b, sill, z - way * deep), (a, sill, z - way * deep)], (0.0, 1.0, 0.0), tone, 2.4)
                face(made, [(a, over[0], z), (b, over[1], z), (b, over[1], z - way * deep), (a, over[0], z - way * deep)], (over[1] - over[0], a - b, 0.0),
                     [c * 0.8 for c in tone], 2.4)
        if niche and window:
            face(made, [(a, sill, front), (b, sill, front), (b, sill, back), (a, sill, back)], (0.0, 1.0, 0.0), tone, 2.4)
            face(made, [(a, over[0], front), (b, over[1], front), (b, over[1], back), (a, over[0], back)], (over[1] - over[0], a - b, 0.0), [c * 0.82 for c in tone], 2.4)
        if min(tops) < TOP - 1e-3:
            face(made, [(a, tops[0], front), (b, tops[1], front), (b, tops[1], back), (a, tops[0], back)], (tops[0] - tops[1], b - a, 0.0), [c * 0.8 for c in tone], 4.7)
        else:
            face(made, [(a, TOP, 0.0 if front == FACE else front), (b, TOP, 0.0 if front == FACE else front), (b, TOP, BACK if back == BACK - FACE else back),
                        (a, TOP, BACK if back == BACK - FACE else back)], (0.0, 1.0, 0.0), tone, 4.2)
    for centre, half, sill, spring, _crown in niches:
        for way in (1.0, -1.0):
            x = centre - way * half
            high = min(spring, top(x))
            for z0, z1 in ([(front, back)] if window else [(front, front - deep), (back + deep, back)]):
                face(made, [(x, sill, z0), (x, high, z0), (x, high, z1), (x, sill, z1)], (way, 0.0, 0.0), (0.8, 0.79, 0.765), 2.2)


def ends(made, xs, top, front, back):
    for x, way in ((xs[0], -1.0), (xs[-1], 1.0)):
        face(made, [(x, 0.0, front), (x, top(x), front), (x, top(x), back), (x, 0.0, back)], (way, 0.0, 0.0), (0.85, 0.835, 0.81), 2.9)


def runs(xs, top, floor):
    found = []
    for a, b in pairwise(xs):
        if min(top(a), top(b)) >= floor - 1e-3:
            if found and abs(found[-1][1] - a) < 1e-6 and b - found[-1][0] <= 1.01:
                found[-1][1] = b
            else:
                found.append([a, b])
    return found


def clipped(path, top, spare=0.05):
    pieces, run = [], []
    for x, y in path:
        if y <= top(x) - spare:
            run.append((x, y))
            continue
        if len(run) > 1:
            pieces.append(run)
        run = []
    if len(run) > 1:
        pieces.append(run)
    return pieces


def carved(made, x, y, z, side, size, tone, seed):
    outline = ((0.0, -1.0), (0.36, -0.38), (0.27, 0.34), (0.0, 1.0), (-0.27, 0.34), (-0.36, -0.38))
    heart = np.array((x, y, z + side * 0.032))
    for i, (dx, dy) in enumerate(outline):
        ex, ey = outline[(i + 1) % len(outline)]
        a, b = np.array((x + dx * size, y + dy * size, z)), np.array((x + ex * size, y + ey * size, z))
        out = np.cross(a - heart, b - heart)
        if out[2] * side < 0:
            out = -out
        face(made, [a, b, heart], out, [c * (1.04 if dx >= 0 else 0.9) for c in tone], seed, R.FRAME)


def frieze(made, xs, top, front, back):
    for i, x in enumerate(np.arange(math.ceil(xs[0] / 0.4) * 0.4 + 0.2, xs[-1] - 0.1, 0.4)):
        if min(top(x - 0.1), top(x + 0.1)) < TOP - 1e-3:
            continue
        for z, side in ((front, 1), (back, -1)):
            carved(made, x, 3.96 + (0.022 if i % 2 else -0.022), z, side, 0.078, stone(made, 0.96), 7.1)


def colonnette(made, x, z, low, high, tone, seed):
    wave = [1.0] * 6
    rings = [((x, low, z), 0.06, wave), ((x, low + 0.07, z), 0.031, wave), ((x, high - 0.08, z), 0.029, wave), ((x, high - 0.02, z), 0.062, wave), ((x, high + 0.02, z), 0.066, wave)]
    made.round(rings, tone, R.FRAME, seed, 6, capped=True)


def hoods(made, top, niches, front, back, window):
    for i, (centre, half, sill, spring, crown) in enumerate(niches):
        for z, side in ((front, 1), (back, -1)):
            for out, deep, high, shade in ((0.035, 0.035, 0.035, 0.98), (0.135, 0.022, 0.022, 0.93))[:1 if window else 2]:
                for part in clipped(arch_path(centre, half, spring, crown, out), top, high + 0.02):
                    sweep(made, [(x, y, z + side * deep * 0.7) for x, y in part], (0.0, 0.0, 1.0), deep, high, stone(made, shade), 3.0 + i, 0.012)
            for way in (-1, 1):
                x = centre + way * (half + 0.035)
                if top(x) > spring + 0.1:
                    colonnette(made, x, z + side * 0.012, sill, spring, stone(made, 0.95), 6.0 + i)
            sweep(made, [(centre - half - 0.13, sill - 0.035, z + side * 0.02), (centre + half + 0.13, sill - 0.035, z + side * 0.02)], (0.0, 0.0, 1.0), 0.035, 0.04,
                  stone(made, 0.95), 6.6, 0.014)
            for way in (-1, 1):
                x, y = centre + way * half * 0.86, arch_at(half * 0.86, half, spring, crown) + 0.34
                if top(x) > y + 0.22 and abs(x) < 1.85:
                    carved(made, x, y, z, side, 0.13, stone(made, 0.96), 7.4)
        if window:
            stem = [(centre, sill, (front + back) / 2), (centre, min(spring + 0.3, top(centre) - 0.1), (front + back) / 2)]
            sweep(made, stem, (0.0, 0.0, 1.0), 0.05, 0.035, stone(made, 0.95), 6.2, 0.012)
            for way in (-1, 1):
                branch = [(centre, spring - 0.12), (centre + way * half * 0.4, spring + 0.12), (centre + way * half * 0.78, spring + 0.36)]
                sweep(made, [(x, y, (front + back) / 2) for x, y in branch], (0.0, 0.0, 1.0), 0.04, 0.026, stone(made, 0.95), 6.4, 0.01)


def block(made, x, y, z, half, high, deep, turn, tilt, tone):
    along = np.array((math.cos(turn) * math.cos(tilt), math.sin(tilt), math.sin(turn)))
    up = R.unit(np.array((-math.sin(tilt), math.cos(tilt), 0.0)))
    across = np.cross(along, up)
    corners = []
    for dy, shrink in ((0.0, 1.0), (high, 0.88)):
        for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
            p = np.array((x, y, z)) + along * sx * half * shrink + up * dy + across * sz * deep * shrink
            corners.append(tuple(p + [made.rng.uniform(-0.018, 0.018) for _ in range(3)]))
    made.hexa(corners, tone, R.BASE, made.rng.uniform(0, 8), 0.018)


def broken(made, xs, top, front, back):
    middle, reach = (front + back) / 2, (front - back) / 2
    x = xs[0] + 0.05
    while x < xs[-1] - 0.1:
        wide = made.rng.uniform(0.1, 0.19)
        here = min(top(x), top(x + 2 * wide))
        if here < TOP - 0.02:
            high = min(made.rng.uniform(0.09, 0.19), TOP - here)
            block(made, x + wide, here - 0.06, middle + made.rng.uniform(-0.04, 0.04), wide, high, reach * made.rng.uniform(0.62, 0.86),
                  made.rng.uniform(-0.09, 0.09), made.rng.uniform(-0.1, 0.1), mossed(stone(made, 0.88), made.rng.uniform(0.0, 0.55)))
        x += 2 * wide + made.rng.uniform(0.02, 0.09)


def crack(made, points, z, side):
    tone = (0.45, 0.43, 0.4)
    for (x0, y0, w0), (x1, y1, w1) in pairwise(points):
        out = R.unit(np.array((y1 - y0, x0 - x1, 0.0)))
        at = z + side * 0.004
        face(made, [(x0 - out[0] * w0, y0 - out[1] * w0, at), (x0 + out[0] * w0, y0 + out[1] * w0, at),
                    (x1 + out[0] * w1, y1 + out[1] * w1, at), (x1 - out[0] * w1, y1 - out[1] * w1, at)], (0.0, 0.0, side), tone, 5.5)


CRACKS = {
    "wall": ((-0.05, 3.46, 0.02), (0.07, 3.05, 0.015), (-0.09, 2.6, 0.012), (0.02, 2.05, 0.01), (-0.12, 1.55, 0.002)),
    "wall-broken": ((-0.18, 2.36, 0.022), (-0.05, 1.95, 0.016), (-0.22, 1.5, 0.012), (-0.1, 1.0, 0.009), (-0.2, 0.55, 0.002)),
    "wall-window": ((1.32, 3.62, 0.018), (1.44, 3.0, 0.014), (1.3, 2.45, 0.011), (1.5, 1.75, 0.008), (1.42, 1.3, 0.002)),
    "wall-half": ((0.4, 3.52, 0.015), (0.66, 3.1, 0.011), (0.72, 2.45, 0.008), (0.9, 2.0, 0.002)),
}


def dirt(p):
    return 0.1 + 0.34 * math.exp(-max(p[1], 0.0) / 0.45) + 0.09 * math.exp(-max(TOP - p[1], 0.0) / 0.5)


def straight(kind):
    made = R.Part("ruin-" + kind)
    made.dirt = dirt
    top, niches, window = heights(TOPS[kind]), NICHES[kind], kind == "wall-window"
    half = TOPS[kind][-1][0]
    xs = marks(-half, half, TOPS[kind], niches)
    back = BACK - FACE
    body(made, xs, top, niches, FACE, back, window)
    ends(made, xs, top, FACE, back)
    for k in range(int(half * 2)):
        extruded(made, FOOT, -half + k, -half + k + 1.0, BACK / 2, stone(made), 0.6 + k * 1.7)
    for i, (a, b) in enumerate(runs(xs, top, TOP)):
        extruded(made, BAND, a, b, BACK / 2, stone(made), 3.3 + i, R.FRAME)
    hoods(made, top, niches, FACE, back, window)
    frieze(made, xs, top, -0.03, BACK + 0.03)
    broken(made, xs, top, FACE, back)
    crack(made, CRACKS[kind], FACE, 1)
    crack(made, [(-x, y, w) for x, y, w in CRACKS[kind]], back, -1)
    return made


def gate_arch(x, top):
    return min(arch_at(abs(x), CLEAR, SPRING, CROWN), top)


def gate(name):
    made = R.Part(name)
    made.dirt = dirt
    top = heights(TOPS["gate"])
    arched = [s * CLEAR * t for s in (-1.0, 1.0) for t in (0.0, 0.16, 0.34, 0.52, 0.68, 0.82, 0.92, 1.0)]
    xs = marks(-GATE_HALF, GATE_HALF, TOPS["gate"], (), arched)
    tone = (0.93, 0.915, 0.89)
    for a, b in pairwise(xs):
        inside = abs((a + b) / 2) < CLEAR
        low = (gate_arch(a, top(a)), gate_arch(b, top(b))) if inside else (0.0, 0.0)
        tops = (top(a), top(b))
        for z, way in ((GATE_FACE, 1.0), (-GATE_FACE, -1.0)):
            sheet(made, a, b, low, tops, z, way, tone, 1.3)
        if inside:
            face(made, [(a, low[0], GATE_FACE), (b, low[1], GATE_FACE), (b, low[1], -GATE_FACE), (a, low[0], -GATE_FACE)], (low[1] - low[0], a - b, 0.0),
                 [c * 0.84 for c in tone], 2.4)
        ledge = GATE_OUT if min(tops) >= TOP - 1e-3 else GATE_FACE
        face(made, [(a, tops[0], ledge), (b, tops[1], ledge), (b, tops[1], -ledge), (a, tops[0], -ledge)], (tops[0] - tops[1], b - a, 0.0),
             [c * 0.8 for c in tone], 4.7)
    for hand in (-1.0, 1.0):
        x = hand * CLEAR
        for z0, z1 in pairwise((GATE_FACE, 0.0, -GATE_FACE)):
            face(made, [(x, 0.0, z0), (x, SPRING, z0), (x, SPRING, z1), (x, 0.0, z1)], (-hand, 0.0, 0.0), (0.84, 0.825, 0.8), 2.2)
        end = hand * GATE_HALF
        face(made, [(end, 0.0, GATE_FACE), (end, TOP, GATE_FACE), (end, TOP, -GATE_FACE), (end, 0.0, -GATE_FACE)], (hand, 0.0, 0.0), (0.85, 0.835, 0.81), 2.9)
        foot = [(z + GATE_OUT if z < 0 else GATE_OUT, y) for z, y in FOOT]
        for k, (a, b) in enumerate(pairwise((CLEAR, 1.5, GATE_HALF))):
            extruded(made, foot, *sorted((hand * a, hand * b)), 0.0, stone(made), 0.6 + k + hand)
        sweep(made, [(x, SPRING + 0.02, z) for z in (-GATE_OUT + 0.03, GATE_OUT - 0.03)], (1.0, 0.0, 0.0), 0.06, 0.055, stone(made, 0.96), 6.6, 0.018)
    band = [(GATE_OUT + z, y) for z, y in BAND]
    for i, (a, b) in enumerate(runs(xs, top, TOP)):
        extruded(made, band, a, b, 0.0, stone(made), 3.3 + i, R.FRAME)
    for z, side in ((GATE_FACE, 1), (-GATE_FACE, -1)):
        for out, deep, high, shade in ((0.055, 0.024, 0.055, 1.0), (0.19, 0.012, 0.03, 0.9), (0.3, 0.024, 0.036, 0.97)):
            for part in clipped(arch_path(0.0, CLEAR, SPRING, CROWN, out, 8), top, high + 0.02):
                path = [(x, y, z + side * deep) for x, y in part]
                sweep(made, path, (0.0, 0.0, 1.0), deep, high, stone(made, shade), 3.0 + out * 8, 0.01)
        for hand in (-1.0, 1.0):
            for off, shade in ((0.075, 0.95), (0.3, 0.97)):
                colonnette(made, hand * (CLEAR + off), z + side * 0.01, FOOT_HIGH - 0.02, SPRING - 0.02, stone(made, shade), 6.0 + off)
            for k, y in enumerate((0.75, 1.12, 1.49)):
                carved(made, hand * (CLEAR + 0.19), y, z, side, 0.16, stone(made, 0.94), 7.2 + k)
            for dx, dy, size in ((1.62, 2.78, 0.2), (1.82, 2.55, 0.13), (1.42, 3.0, 0.13)):
                if top(hand * dx) > dy + size + 0.05:
                    carved(made, hand * dx, dy, z, side, size, stone(made, 0.96), 7.6)
        for i, x in enumerate(np.arange(-2.0, 2.05, 0.4)):
            if min(top(x - 0.1), top(x + 0.1)) >= TOP - 1e-3:
                carved(made, x, 3.96 + (0.022 if i % 2 else -0.022), side * 0.67, side, 0.078, stone(made, 0.96), 7.1)
    broken(made, xs, top, GATE_FACE, -GATE_FACE)
    crack(made, ((-1.55, 3.74, 0.018), (-1.66, 3.15, 0.012), (-1.5, 2.6, 0.01), (-1.7, 1.85, 0.002)), GATE_FACE, 1)
    crack(made, ((1.45, 3.14, 0.018), (1.6, 2.5, 0.012), (1.48, 1.9, 0.01), (1.65, 1.3, 0.002)), -GATE_FACE, -1)
    return made


def square(half, y):
    return [(CORNER_AT + x * half, y, CORNER_AT + z * half) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]


def corner(name):
    made = R.Part(name)
    made.dirt = dirt
    for (h0, y0), (h1, y1), h in (((0.65, 0.0), (0.65, 0.3), 1.0), ((0.628, 0.3), (0.58, 0.345), 0.96), ((0.56, 0.345), (0.535, 0.62), 1.0), ((0.535, 0.62), (0.5, 0.65), 0.9)):
        made.hexa(square(h0, y0) + square(h1, y1), [c * h for c in stone(made)], R.BASE, 1.0 + y0, 0.02, skip=("under",))
    half = 0.5
    for i, (y0, y1) in enumerate(pairwise((0.65, 1.45, 2.25, 3.05, 3.5))):
        made.hexa(square(half, y0) + square(half, y1), stone(made), R.BASE, 2.0 + i, 0.012, skip=("under",))
    for x, z, high in ((-1, -1, TOP), (1, -1, 3.95), (-1, 1, 3.86), (1, 1, 3.58)):
        low = [(CORNER_AT + (x + dx) * 0.25, 3.5, CORNER_AT + (z + dz) * 0.25) for dx, dz in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        tip = [(px, high if high >= TOP else max(3.6, high - made.rng.uniform(0.0, 0.14)), pz) for px, _, pz in low]
        made.hexa(low + tip, mossed(stone(made, 0.9), 0.0 if high >= TOP else 0.3), R.BASE, 4.0 + x + z * 2, 0.03, skip=("under",))
        if high >= TOP:
            for (h0, y0), (h1, y1) in pairwise(((0.5, 3.79), (0.55, 3.835), (0.55, 3.866), (0.53, 3.9), (0.53, 4.05), (0.6, 4.09), (0.6, TOP))):
                lows, highs = [], []
                for h, y, into in ((h0, y0, lows), (h1, y1, highs)):
                    into += [(CORNER_AT + x * h if dx * x > 0 else CORNER_AT, y, CORNER_AT + z * h if dz * z > 0 else CORNER_AT) for dx, dz in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
                made.hexa(lows + highs, stone(made), R.FRAME, 3.3, 0.008, skip=("under",))
    centre = np.array((CORNER_AT, 0.0, CORNER_AT))
    for k in range(4):
        turn = k * math.pi / 2
        out = np.array((math.sin(turn), 0.0, math.cos(turn)))
        along = np.array((out[2], 0.0, -out[0]))
        for reach, deep, shade in ((0.035, 0.022, 0.98), (0.12, 0.014, 0.92)):
            path = [centre + along * u + out * (0.5 + deep * 0.8) + (0.0, y, 0.0) for u, y in arch_path(0.0, 0.25, 2.45, 3.1, reach, 5)]
            sweep(made, path, out, deep, 0.024, stone(made, shade), 3.0 + k, 0.008)
        for way in (-1, 1):
            foot = centre + along * way * 0.285 + out * 0.512
            colonnette(made, float(foot[0]), float(foot[2]), 0.86, 2.45, stone(made, 0.95), 6.0 + k)
        sill = [centre + along * u + out * 0.515 + (0.0, 0.83, 0.0) for u in (-0.38, 0.38)]
        sweep(made, sill, out, 0.03, 0.035, stone(made, 0.95), 6.6, 0.012)
        for n, (y, size) in enumerate(((1.45, 0.17), (1.85, 0.14), (2.2, 0.11))):
            outline = ((0.0, -1.0), (0.36, -0.38), (0.27, 0.34), (0.0, 1.0), (-0.27, 0.34), (-0.36, -0.38))
            base = centre + out * 0.5 + (0.0, y, 0.0)
            heart = base + out * 0.035
            for i, (dx, dy) in enumerate(outline):
                ex, ey = outline[(i + 1) % len(outline)]
                a, b = base + along * dx * size + (0.0, dy * size, 0.0), base + along * ex * size + (0.0, ey * size, 0.0)
                normal = np.cross(a - heart, b - heart)
                if normal @ out < 0:
                    normal = -normal
                face(made, [a, b, heart], normal, stone(made, 0.95), 7.0 + n, R.FRAME)
    block(made, CORNER_AT + 0.22, 3.56, CORNER_AT + 0.2, 0.17, 0.15, 0.14, 0.5, -0.14, mossed(stone(made, 0.88), 0.4))
    block(made, CORNER_AT - 0.24, 3.8, CORNER_AT + 0.26, 0.14, 0.12, 0.16, -0.3, 0.08, mossed(stone(made, 0.88), 0.2))
    return made


PARTS = {"ruin-wall": lambda name: straight("wall"), "ruin-wall-broken": lambda name: straight("wall-broken"), "ruin-wall-window": lambda name: straight("wall-window"),
         "ruin-wall-half": lambda name: straight("wall-half"), "ruin-gate": gate, "ruin-corner": corner}


def main():
    parser = argparse.ArgumentParser(description="Models the ruined carved walls of Ost-in-Edhil (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        data, triangles, low, high = stone_skin.glb(name, rows, order)
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(data)
        print("edhil_ruins: %s %d triangles %s %s" % (name, triangles, np.round(low, 3).tolist(), np.round(high, 3).tolist()))


if __name__ == "__main__":
    main()
