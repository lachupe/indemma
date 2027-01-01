"""The wreck of a dwarven forge as hand props: a dry sluice, the lower half of the cogwheel that ran in it, the fallen hearth, its whole bellows and
two pieces of anvil. Each GLB is one surface wearing a finish of data/house_kit/materials.json "pieces", as in textured_props."""
from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import ring_parts
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, muted
from tools.house_lab.solids import box_of, chipped, faces_of, loft, moved, noise, prism, set_in, turn

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "dwarven_forge"
STONE, TIMBER = "dwarven_stone", "bree_timber"
BED = 0.06
TROUGH_HALF, CHEEK_IN, CHEEK_OUT = 4.5, 0.5, 0.765
CHEEK, COPING = 0.3, 0.5
TEETH, TIP, RIM_OUT, RIM_IN, RIM_HALF = 26, 2.1, 1.87, 1.5, 0.27
PITCH = 360.0 / TEETH
TUYERE = (0.5, 0.18)
SOOT, CHARCOAL, ASH = (0.3, 0.28, 0.27), (0.13, 0.12, 0.12), (0.62, 0.6, 0.58)
LEATHER = (0.35, 0.22, 0.14)


def weathered(rng, tone, size=0.4, deep=0.17, foot=0.0, black=None):
    """The `tone` gone uneven over the stone: darker beneath, towards the floor by `foot`, and sooted where `black(point)` says so."""
    field = noise(rng, size)

    def said(p, way):
        light = (1.0 + deep * field(p)) * (0.66 if way[1] < -0.5 else 1.0) * (1.0 - foot * math.exp(-max(float(p[1]), 0.0) / 0.16))
        burnt = black(p) if black else 0.0
        return [(c * (1.0 - burnt) + s * burnt) * light for c, s in zip(tone, SOOT, strict=True)]
    return said


def rusted(rng, light=0.8, size=0.3):
    """Old iron: dull and dark, going over to rust in patches."""
    field, fine = noise(rng, size), noise(rng, size / 4)

    def said(p, _way):
        rust = min(1.0, max(0.0, 0.5 + 0.75 * field(p) + 0.3 * fine(p)))
        return [light * (a + (b - a) * rust) for a, b in zip((0.86, 0.86, 0.88), (1.0, 0.7, 0.5), strict=True)]
    return said


def tarnished(rng, light=0.36):
    """Old bronze, brown with a little green in it."""
    field = noise(rng, 0.25)
    return lambda p, _way: [light * c * (1.0 + 0.16 * field(p)) for c in (0.86, 0.98, 1.05)]


def stone(part, size, at, tone=None, yaw=0.0, pitch=0.0, roll=0.0, worn=0.022, chips=2, deep=0.07, foot=0.3, black=None, edges=None, sink=None, dirt=0.05):
    """One worn block of `size` whose floor's middle stands at `at`; with `sink` its lowest corner goes to that height instead."""
    rng, by = part.rng, turn(yaw, pitch, roll)
    sides = moved(chipped(rng, box_of(*size), worn, chips, deep, edges), by, at)
    if sink is not None:
        sides = moved(sides, np.eye(3), (0.0, sink - min(float(p[1]) for side in sides for p in side), 0.0))
    return set_in(part, faces_of(sides), weathered(rng, tone or muted(rng, 0.8, 0.1), foot=foot, black=black), BASE, rng.uniform(0.0, 8.0), dirt)


def bar(part, path, half, tone, slot, flat=(0.0, 1.0, 0.0), sides=6, hollow=0.0):
    """A bar through the points of `path`, `half` = (across, along `flat`), its edges worn round."""
    rng, rings = part.rng, []
    path = [np.asarray(p, float) for p in path]
    for i, p in enumerate(path):
        ahead = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        across = np.cross(np.asarray(flat, float), ahead)
        across /= max(np.linalg.norm(across), 1e-9)
        up = np.cross(ahead, across)
        up /= max(np.linalg.norm(up), 1e-9)
        ways = [(math.cos(math.tau * (k + 0.5) / sides), math.sin(math.tau * (k + 0.5) / sides)) for k in range(sides)]
        rings.append([p + across * half[0] * x * rng.uniform(0.94, 1.06) + up * half[1] * y * rng.uniform(0.94, 1.06) for x, y in ways])
    return set_in(part, loft(rings, hollow=(hollow, hollow)), tone, slot, rng.uniform(0.0, 8.0))


def lengths(rng, low, high, near):
    """Joints from `low` to `high` for blocks of about `near`."""
    count = max(1, round((high - low) / near))
    step = (high - low) / count
    return [low, *(low + step * (i + rng.uniform(-0.17, 0.17)) for i in range(1, count)), high]


def upward(n, m):
    """Edges that do not lie on the floor."""
    return n[1] > -0.5 and m[1] > -0.5


def sluice():
    """Its run lies along Z; the end at -Z is the one that goes under the rubble."""
    part = Part("dwarven-forge-sluice")
    rng = part.rng
    bed = lengths(rng, -TROUGH_HALF + 0.05, TROUGH_HALF - 0.28, 0.88)
    for low, high in pairwise(bed):
        dark = muted(rng, 0.34, 0.05, 0.03)
        stone(part, (2 * CHEEK_IN - 0.014, BED - rng.uniform(0.0, 0.005), high - low - 0.014), (0.0, 0.0, (low + high) / 2), dark, worn=0.012, chips=1, deep=0.035, foot=0.0, edges=upward, dirt=0.12)
    missing = {-1: ((-4.6, -3.3), (0.15, 1.95), (3.7, 4.6)), 1: ((-4.6, -3.75), (-1.3, -0.35), (2.75, 3.3))}
    for side in (-1, 1):
        middle, wide = side * (CHEEK_IN + CHEEK_OUT) / 2, CHEEK_OUT - CHEEK_IN
        ends = lengths(rng, -TROUGH_HALF, TROUGH_HALF - (0.0 if side > 0 else 0.34), 1.05)
        for i, (low, high) in enumerate(pairwise(ends)):
            tall = CHEEK if i else 0.2
            stone(part, (wide - rng.uniform(0.0, 0.016), tall, high - low - 0.012), (middle + side * rng.uniform(-0.006, 0.0), 0.0, (low + high) / 2), worn=0.02, chips=3 if i in (0, len(ends) - 2) else 1, deep=0.1, edges=upward)
        for low, high in pairwise(lengths(rng, -TROUGH_HALF + 0.1, TROUGH_HALF - 0.2, 0.8)):
            heart = (low + high) / 2
            if any(a < heart < b for a, b in missing[side]):
                continue
            torn = any(abs(low - b) < 0.5 or abs(high - a) < 0.5 for a, b in missing[side])
            high_by = COPING - CHEEK - rng.uniform(0.0, 0.018)
            stone(part, (wide + 0.03, high_by, high - low - 0.014), (middle - side * 0.005, CHEEK, heart), muted(rng, 0.86, 0.09), yaw=rng.uniform(-1.3, 1.3), worn=0.03, chips=4 if torn else 2, deep=0.13 if torn else 0.06, foot=0.0, edges=upward)
            if high < TROUGH_HALF - 0.4 and not any(a < high + 0.3 < b for a, b in missing[side]) and rng.random() < 0.75:
                bar(part, [(middle, COPING - 0.012, high - 0.13), (middle, COPING - 0.002, high - 0.1), (middle, COPING - 0.002, high + 0.1), (middle, COPING - 0.012, high + 0.13)], (0.026, 0.017), rusted(rng, 0.72), FRAME, sides=4)
    for side, runs in ((-1, ((-2.9, -0.9), (2.2, 3.5))), (1, ((-3.0, -1.5), (0.1, 2.3)))):
        for low, high in runs:
            x = side * (CHEEK_OUT + 0.002)
            steps = np.linspace(low, high, 5)
            bar(part, [(x + side * (0.02 if i in (0, 4) else 0.0), 0.215 + rng.uniform(-0.004, 0.004), z) for i, z in enumerate(steps)], (0.014, 0.04), tarnished(rng), OUTER, sides=4)
            for z in steps[1:-1]:
                stud(part, (side * (CHEEK_OUT + 0.01), 0.215, z + 0.1), (side, 0.0, 0.0), 0.022, tarnished(rng, 0.42), OUTER)
    stone(part, (0.66, 0.2, 0.3), (-0.2, 0.17, -2.35), muted(rng, 0.84, 0.05), yaw=12.0, roll=-27.0, worn=0.03, chips=4, deep=0.1, sink=BED - 0.004)
    stone(part, (0.24, 0.17, 0.3), (0.3, 0.1, -2.05), muted(rng, 0.74, 0.05), yaw=40.0, pitch=8.0, worn=0.03, chips=4, deep=0.07, sink=BED - 0.004)
    stone(part, (0.2, 0.13, 0.26), (-0.28, 0.1, 3.3), muted(rng, 0.74, 0.05), yaw=-25.0, pitch=6.0, worn=0.03, chips=4, deep=0.06, sink=BED - 0.004)
    return part


def stud(part, at, way, size, tone, slot):
    """A flat rivet head standing out of a face along `way`."""
    at, way = np.asarray(at, float), np.asarray(way, float)
    first = np.cross(way, (0.3, 0.9, 0.2))
    first /= np.linalg.norm(first)
    second = np.cross(way, first)
    ring = lambda r, out: [at + way * out + (first * math.cos(math.tau * k / 6) + second * math.sin(math.tau * k / 6)) * r for k in range(6)]
    return set_in(part, loft([ring(size, -0.012), ring(size * 0.72, 0.5 * size)]), tone, slot, part.rng.uniform(0.0, 8.0))


def round_at(angle, r, x):
    """A point of the wheel, `angle` in degrees up from its lowest spot towards +Z."""
    return np.array((x, -r * math.cos(math.radians(angle)), r * math.sin(math.radians(angle))))


def swept(rng, profile, low, high, steps, torn=(0.0, 0.0)):
    """The outline `profile` [(r, x)] swept round the wheel; an end with `torn` degrees breaks off ragged."""
    heart, rough, fine = np.mean(profile, axis=0), noise(rng, 0.34), noise(rng, 0.09)
    ragged = lambda p, angle: 0.95 * rough((angle, *p)) + 0.45 * fine((angle, *p))
    at = lambda angle, share, jag: [round_at(angle + jag * ragged(p, math.copysign(5.0, angle)), *(heart + (np.array(p) - heart) * share)) for p in profile]
    rings = [at(angle, 1.0, 0.0) for angle in np.linspace(low + torn[0] * 1.6, high - torn[1] * 1.6, steps + 1)]
    if torn[0]:
        rings = [at(low + torn[0] * 0.5, 0.42, torn[0]), at(low + torn[0] * 0.4, 0.8, torn[0] * 0.8), at(low, 1.0, torn[0]), *rings]
    if torn[1]:
        rings += [at(high, 1.0, torn[1]), at(high - torn[1] * 0.4, 0.8, torn[1] * 0.8), at(high - torn[1] * 0.5, 0.42, torn[1])]
    return loft(rings)


def tooth(rng, angle, tip, worn):
    """A cast tooth across the rim, narrower to its tip; `worn` takes its ends down unevenly."""
    half, rings = 0.235, []
    for x, draw in ((-half, 0.022), (-half + 0.03, 0.0), (half - 0.03, 0.0), (half, 0.022)):
        ring = []
        for r, wide in ((RIM_OUT - 0.05, 0.172), (RIM_OUT + 0.02, 0.15), (tip - 0.045, 0.108), (tip, 0.072)):
            low = draw + (rng.uniform(0.0, worn) if r > RIM_OUT + 0.1 else 0.0)
            ring.append((r - low, wide - draw))
        outline = [(r, wide) for r, wide in ring] + [(r, -wide) for r, wide in ring[::-1]]
        rings.append([round_at(angle, r, x) + np.array((0.0, math.sin(math.radians(angle)), math.cos(math.radians(angle)))) * wide for r, wide in outline])
    return loft(rings)


def spoke(rng, angle, low, high, torn=""):
    """A flat arm with a rib along it, from the hub at `low` out to the rim at `high`; `torn` names the end that is broken."""
    section = ((0.1, 0.035), (0.045, 0.06), (0.03, 0.14), (-0.03, 0.14), (-0.045, 0.06), (-0.1, 0.035), (-0.1, -0.035), (-0.045, -0.06), (-0.03, -0.14), (0.03, -0.14), (0.045, -0.06), (0.1, -0.035))
    aside = np.array((0.0, math.sin(math.radians(angle)), math.cos(math.radians(angle))))
    rough = noise(rng, 0.17)
    at = lambda r, share, jag: [round_at(angle, r + jag * (rough((w, x, 0.0)) + 0.5 * share * w / 0.14), x * share) + aside * w * share for w, x in section]
    swell = lambda r: 1.0 + 0.28 * abs((r - low) / (high - low) * 2.0 - 1.0) ** 3
    rows = [at(r, swell(r), 0.0) for r in np.linspace(low + (0.09 if torn == "low" else 0.0), high - (0.09 if torn == "high" else 0.0), 3)]
    if torn == "low":
        rows = [at(low + 0.03, 0.45, 0.05), at(low, 1.02, 0.07), *rows]
    if torn == "high":
        rows = [*rows, at(high, 1.02, 0.07), at(high - 0.03, 0.45, 0.05)]
    return loft(rows)


def half_cogwheel():
    """Stands in the sluice, its axle along X: the lowest tooth bears on a bed BED above the floor, the stones that hold it go down through the bed."""
    part = Part("dwarven-forge-half-cogwheel")
    rng = part.rng
    bent, pitted = noise(rng, 1.9), noise(rng, 0.16)
    sway = lambda p: np.array((0.022 * bent(p) + 0.004 * pitted(p), 0.004 * pitted(p[::-1]), 0.004 * pitted(p + 3.0)))
    face = ((RIM_OUT, 0.235), (RIM_OUT - 0.03, RIM_HALF), (RIM_OUT - 0.085, RIM_HALF), (RIM_OUT - 0.1, 0.212), (RIM_IN + 0.1, 0.212), (RIM_IN + 0.085, RIM_HALF), (RIM_IN + 0.025, RIM_HALF), (RIM_IN, 0.235))
    rim = [*face, *((r, -x) for r, x in face[::-1])]
    iron = rusted(rng, 0.84, 0.55)
    made = [(swept(rng, rim, -109.0, 91.0, 18, (3.4, 3.4)), iron, FRAME)]
    for k in range(-7, 7):
        angle = k * PITCH
        if k == 4:
            continue
        tip = {-3: TIP - 0.13, 6: TIP - 0.1, -7: TIP - 0.06}.get(k, TIP)
        made.append((tooth(rng, angle, tip, 0.07 if tip < TIP else 0.0 if k == 0 else 0.016), rusted(rng, 0.9, 0.3), FRAME))
    hub = ((0.47, 0.2), (0.44, 0.285), (0.205, 0.285), (0.205, -0.285), (0.44, -0.285), (0.47, -0.2))
    made.append((swept(rng, hub, -118.0, 92.0, 10, (9.0, 8.0)), rusted(rng, 0.8), FRAME))
    sleeve = ((0.225, 0.25), (0.225, 0.305), (0.155, 0.305), (0.15, 0.25), (0.15, -0.25), (0.155, -0.305), (0.225, -0.305), (0.225, -0.25))
    made.append((swept(rng, sleeve, -101.0, 84.0, 9, (7.0, 9.0)), tarnished(rng), OUTER))
    for angle, low, high, torn in ((0.0, 0.42, 1.56, ""), (45.0, 0.42, 1.56, ""), (-45.0, 0.42, 0.86, "high"), (-45.0, 1.17, 1.56, "low"), (88.0, 1.02, 1.56, "low"), (-90.0, 0.42, 1.56, ""), (88.0, 0.42, 0.68, "high")):
        made.append((spoke(rng, angle, low, high, torn), rusted(rng, 0.82, 0.4), FRAME))
    for way in (-1, 1):
        for low, high in ((-94.0, -71.0), (-41.0, 17.0), (49.0, 70.0)):
            strip = [(1.735, way * 0.2), (1.735, way * 0.228), (1.635, way * 0.228), (1.635, way * 0.2)]
            made.append((swept(rng, strip, low, high, max(3, round((high - low) / 14.5)), (0.7, 0.7)), tarnished(rng, 0.34), OUTER))
    made = [([tuple(p + sway(p) for p in side) for side in faces], tone, slot) for faces, tone, slot in made]
    lift = np.array((0.0, BED - min(float(p[1]) for faces, _, _ in made for side in faces for p in side), 0.0))
    for faces, tone, slot in made:
        set_in(part, [tuple(p + lift for p in side) for side in faces], tone, slot, rng.uniform(0.0, 8.0), 0.06)
    for angle in (-90.0, -45.0, 0.0, 45.0, 88.0):
        for way in (-1, 1):
            for aside in (-3.2, 3.2) if way < 0 else (0.0,):
                spot = round_at(angle + aside, 1.555, way * RIM_HALF)
                stud(part, spot + sway(spot) + lift, (way, 0.0, 0.0), 0.027, rusted(rng, 0.9), FRAME)
    for way, wide, tall in ((1, 0.74, 0.35), (-1, 0.62, 0.33)):
        stone(part, (wide, tall, 0.34), (0.03 * way, 0.0, way * 1.21), muted(rng, 0.66, 0.05), yaw=7.0 * way, worn=0.03, chips=3, deep=0.08, edges=upward)
    for x, z, tall in ((-0.375, 0.62, 0.37), (0.38, -0.55, 0.42), (0.385, 0.7, 0.28), (-0.38, -0.66, 0.31)):
        stone(part, (0.2, tall, 0.3), (x, 0.0, z), muted(rng, 0.68, 0.06), yaw=rng.uniform(-5.0, 5.0), worn=0.03, chips=2, deep=0.06, edges=upward)
    return part


def heap(part, xs, zs, high, tone, black=None):
    """A closed block of packed stone over the grid `xs` x `zs`, its top at `high(x, z)`."""
    top = [[np.array((x, high(x, z), z)) for z in zs] for x in xs]
    rim = [(i, 0) for i in range(len(xs))] + [(len(xs) - 1, k) for k in range(1, len(zs))] + [(i, len(zs) - 1) for i in range(len(xs) - 2, -1, -1)] + [(0, k) for k in range(len(zs) - 2, 0, -1)]
    middle, faces = np.array(((xs[0] + xs[-1]) / 2, 0.01, (zs[0] + zs[-1]) / 2)), []
    for i in range(len(xs) - 1):
        for k in range(len(zs) - 1):
            a, b, c, d = top[i][k], top[i][k + 1], top[i + 1][k + 1], top[i + 1][k]
            faces += [(a, b, c), (a, c, d)] if (i + k) % 2 else [(a, b, d), (b, c, d)]
    for (i, k), (j, m) in pairwise([*rim, rim[0]]):
        a, b = top[i][k], top[j][m]
        low_a, low_b = a * (1, 0, 1) + middle * (0, 1, 0), b * (1, 0, 1) + middle * (0, 1, 0)
        faces += [(a, b, low_b), (a, low_b, low_a), (low_a, low_b, middle)]
    return set_in(part, faces, weathered(part.rng, tone, 0.3, 0.3, black=black), BASE, part.rng.uniform(0.0, 8.0), 0.15, crease=math.cos(math.radians(28.0)))


def collapsed_forge():
    """Its back is at -Z against the wall, its fire pan near the +X end where the blast came in at TUYERE (height, z)."""
    part = Part("dwarven-forge-collapsed-forge")
    rng = part.rng
    pan, pan_low = (0.72, 1.92, -0.52, 0.42), 0.43
    near = lambda p: math.hypot(max(pan[0] - p[0], 0.0, p[0] - pan[1]), max(pan[2] - p[2], 0.0, p[2] - pan[3]))
    black = lambda p: min(0.93, 1.05 * math.exp(-near(p) / 0.34)) * min(1.0, max(0.0, float(p[1]) / 0.4))
    rough, fine = noise(rng, 1.1), noise(rng, 0.3)

    def high(x, z):
        slope = 1.2 - 0.3 * (x + 2.2) - 0.42 * (z + 0.9) * (1.0 if x > -1.3 else 0.72)
        level = max(0.3, min(1.16, slope + 0.1 * rough((x, 0.0, z)) + 0.07 * fine((x, 0.0, z))))
        level = max(level, 0.5) if z < 0.45 else level
        level = min(level, max(0.3, 0.3 + 1.05 * (0.5 - z))) if -1.35 < x < 0.2 else level
        edge = near((x, 0.0, z))
        return pan_low - 0.03 if edge < 1e-6 else min(level, 0.62 + 0.9 * edge)
    xs = [*np.linspace(-2.28, 0.6, 9), 0.74, 1.1, 1.5, 1.9, 2.04, 2.26]
    zs = [-0.98, -0.78, -0.54, -0.5, -0.1, 0.4, 0.44, 0.66]
    heap(part, xs, zs, high, (0.5, 0.48, 0.45), black)

    rows = ((0.0, 0.36), (0.36, 0.67), (0.67, 0.98), (0.98, 1.32))
    seen = {name: lambda n, m, out=out: upward(n, m) and max(n[2] * out, m[2] * out) > 0.5 for name, out in (("front", 1), ("back", 1), ("north", -1), ("south", 1))}
    runs = {
        "front": ([(-2.5, 2.5)], [(-2.5, -1.25), (0.1, 2.5)], [(-2.5, -1.9)], []),
        "back": ([(-2.5, 2.5)], [(-2.5, 2.5)], [(-2.5, 0.75)], [(-2.5, -0.9)]),
        "north": ([(-0.865, 0.535)], [(-0.865, 0.535)], [(-0.865, 0.1)], [(-0.865, -0.35)]),
        "south": ([(-0.865, 0.535)], [(-0.865, 0.535)], [], []),
    }
    for name, courses in runs.items():
        for i, ((low, top), spans) in enumerate(zip(rows, courses, strict=True)):
            last = [b for _, b in courses[i + 1]] if i < 3 else []
            for a, b in spans:
                for start, end in pairwise(lengths(rng, a, b, 1.3 if name == "back" and i < 2 else 0.84 if i % 2 else 0.7)):
                    bare = not last or max(last) < (start + end) / 2
                    size = (end - start - 0.012, top - low - (rng.uniform(0.0, 0.05) if bare else rng.uniform(0.001, 0.004)), 0.3)
                    along, out = (start + end) / 2, rng.uniform(-0.018, 0.0)
                    at, yaw = {"front": ((along, low, 0.72 + out), 0.0), "back": ((along, low, -1.05 - out), 0.0), "north": ((-2.35 - out, low, along), 90.0), "south": ((2.35 + out, low, along), 90.0)}[name]
                    stone(part, size, at, muted(rng, 0.78, 0.1), yaw=yaw + rng.uniform(-1.0, 1.0) * (2.2 if bare else 0.4), worn=0.024, chips=3 if bare else 1, deep=0.12 if bare else 0.05, foot=0.3 if i == 0 else 0.0, black=black, edges=upward if bare else seen[name])
    for a, b in pairwise(np.linspace(pan[0] - 0.02, pan[1] + 0.02, 4)):
        for z, lean in ((pan[2] - 0.06, 3.0), (pan[3] + 0.06, -4.0)):
            stone(part, (b - a - 0.012, 0.27, 0.15), ((a + b) / 2, pan_low - 0.04, z), (0.5, 0.46, 0.44), pitch=lean, yaw=rng.uniform(-3.0, 3.0), worn=0.022, chips=3, deep=0.06, foot=0.0, black=black, edges=upward)
    for a, b in pairwise(np.linspace(pan[2], pan[3], 3)):
        stone(part, (b - a - 0.012, 0.25, 0.15), (pan[0] - 0.05, pan_low - 0.04, (a + b) / 2), (0.5, 0.46, 0.44), yaw=90.0 + rng.uniform(-4.0, 4.0), worn=0.022, chips=3, deep=0.07, foot=0.0, black=black, edges=upward)
    drift = noise(rng, 0.4)
    ashes = [[np.array((1.32 + 0.56 * s * math.cos(t) * (1 + 0.08 * math.sin(3 * t)), pan_low + y + (0.012 * drift((s * math.cos(t) * 2, y, s * math.sin(t) * 2)) if y > 0 else 0.0), -0.05 + 0.44 * s * math.sin(t))) for t in np.linspace(0.0, math.tau, 15)[:-1]] for s, y in ((1.0, -0.05), (1.0, 0.005), (0.7, 0.045), (0.34, 0.07))]
    grey = noise(rng, 0.22)
    set_in(part, loft(ashes), lambda p, _n: [a + (b - a) * min(1.0, max(0.0, 0.42 + 0.8 * grey(p))) for a, b in zip(CHARCOAL, ASH, strict=True)], BASE, 2.1, 0.1)
    for _ in range(6):
        angle, r = rng.uniform(0.0, math.tau), rng.uniform(0.1, 0.95)
        size = rng.uniform(0.07, 0.12)
        stone(part, (size, size * 0.7, size * 0.8), (1.32 + 0.45 * r * math.cos(angle), 0.0, -0.05 + 0.33 * r * math.sin(angle)), CHARCOAL, yaw=rng.uniform(0, 180), pitch=rng.uniform(-20, 20), worn=0.0, chips=2, deep=0.03, foot=0.0, sink=pan_low + 0.055 * (1.0 - r) - 0.005)

    collar = lambda x, r: [np.array((x, TUYERE[0] + r * math.sin(t), TUYERE[1] + r * math.cos(t))) for t in np.linspace(0.0, math.tau, 11)[:-1]]
    set_in(part, loft([collar(2.3, 0.15), collar(2.515, 0.15), collar(2.53, 0.135), collar(2.53, 0.085), collar(2.4, 0.075)]), rusted(rng, 0.7), FRAME, 3.0)
    set_in(part, loft([collar(1.84, 0.06), collar(1.84, 0.095), collar(2.1, 0.1), collar(2.3, 0.1)]), rusted(rng, 0.45), FRAME, 3.4)
    bar(part, [(0.12, 0.585, 0.885), (0.6, 0.58, 0.884), (1.2, 0.585, 0.886), (1.8, 0.58, 0.884), (2.25, 0.585, 0.886), (2.47, 0.585, 0.9)], (0.016, 0.04), rusted(rng, 0.78), FRAME, sides=4)
    bar(part, [(0.14, 0.58, 0.88), (-0.06, 0.6, 0.9), (-0.25, 0.53, 0.97), (-0.37, 0.4, 1.05), (-0.42, 0.24, 1.1)], (0.014, 0.04), rusted(rng, 0.78), FRAME, sides=4)
    for x in (0.45, 1.3, 2.1):
        stud(part, (x, 0.583, 0.895), (0.0, 0.0, 1.0), 0.03, rusted(rng, 0.9), FRAME)
    bar(part, [(-2.46, 0.825, 0.878), (-2.2, 0.825, 0.871), (-1.95, 0.825, 0.869)], (0.014, 0.05), tarnished(rng), OUTER, sides=4)

    fallen = (
        (-0.95, 0.35, 0.62, 0.33, 0.3, 24, 17, -8), (-0.35, 0.3, 0.55, 0.3, 0.3, -35, -14, 20), (-0.55, -0.32, 0.6, 0.3, 0.32, 62, 12, 10), (0.15, -0.4, 0.44, 0.27, 0.3, -12, 20, -14),
        (-1.4, 0.05, 0.42, 0.28, 0.27, 40, -12, 14), (0.3, 0.42, 0.34, 0.22, 0.24, 15, 10, 24), (-1.7, 0.36, 0.3, 0.2, 0.24, -50, 14, 9), (2.1, -0.62, 0.34, 0.22, 0.26, 30, 10, -12),
    )
    for x, z, long, tall, deep, yaw, pitch, roll in fallen:
        seat = min(high(x + a, z + b) for a in (-0.14, 0.0, 0.14) for b in (-0.1, 0.0, 0.1))
        stone(part, (long, tall, deep), (x, 0.0, z), muted(rng, 0.8, 0.1), yaw, pitch, roll, 0.03, 4, 0.09, 0.0, black, upward, seat - 0.04)
    for k in range(20):
        x, z = (rng.uniform(-1.5, 0.3), rng.uniform(-0.4, 0.6)) if k % 4 else (rng.uniform(-2.1, -0.9), rng.uniform(-0.8, -0.3))
        size = rng.choice((0.13, 0.17, 0.21, 0.27))
        stone(part, (size * rng.uniform(1.0, 1.5), size * 0.7, size), (x, 0.0, z), muted(rng, 0.7, 0.14), rng.uniform(0.0, 180.0), rng.uniform(-24.0, 24.0), rng.uniform(-24.0, 24.0), 0.0, 4, 0.3 * size, 0.0, black, sink=high(x, z) - 0.4 * size)
    for x, z, long, tall, deep, yaw in ((-0.78, 1.12, 0.56, 0.27, 0.3, 14), (-1.45, 1.07, 0.34, 0.2, 0.26, -28), (0.02, 1.06, 0.3, 0.19, 0.2, 38), (-0.35, 1.08, 0.2, 0.13, 0.17, 70)):
        stone(part, (long, tall, deep), (x, 0.0, z), yaw=yaw, worn=0.03, chips=4, deep=0.08, edges=upward, sink=0.0)
    return part


def pear(t):
    """The half width of a bellows board at `t` from its throat (0) to its tail (1)."""
    return 0.1 + 0.375 * math.sin(math.pi / 2 * min(1.0, t / 0.68)) ** 1.35 if t < 0.68 else 0.475 * math.sqrt(max(0.0, 1.0 - ((t - 0.68) / 0.32) ** 2 * 0.93))


def bellows():
    """A great bellows at rest on its cradle, its iron pipe towards +Z at the height of the forge's TUYERE."""
    part = Part("dwarven-forge-bellows")
    rng = part.rng
    throat, tail = 0.5, -0.78
    stations = (0.0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.78, 0.9, 0.97, 1.0)
    ring = [(pear(t), throat + (tail - throat) * t) for t in stations] + [(-pear(t), throat + (tail - throat) * t) for t in stations[::-1]]
    under = lambda z: 0.425
    over = lambda z: 0.565 + 0.235 * (throat - z) / (throat - tail)
    at = lambda height, out: [np.array((x * (1 + out / 0.475), height(z) if callable(height) else height, z - (out if z < tail + 0.1 else -out / 2 if z > throat - 0.01 else 0.0))) for x, z in ring]
    grain, wood = noise(rng, 0.5), (0.72, 0.62, 0.52)
    plank = lambda light: lambda p, n: [c * light * (1.0 + 0.12 * grain(p)) * (0.94 + 0.12 * (math.floor(p[0] / 0.19) % 2)) * (0.6 if n[1] < -0.5 else 1.0) for c in wood]
    board = lambda level: loft([at(lambda z: level(z) - 0.028, -0.008), at(lambda z: level(z) - 0.018, 0.012), at(lambda z: level(z) + 0.018, 0.012), at(lambda z: level(z) + 0.028, -0.008)])
    set_in(part, board(under), plank(0.85), TURNED, 0.7)
    set_in(part, board(over), plank(1.0), TURNED, 1.9)
    folds, count = [], 3
    sag = noise(rng, 0.35)
    for i in range(4 * count + 1):
        share = i / (4 * count)
        out = (-0.07, -0.035, -0.008, -0.035)[i % 4] if 0 < i < 4 * count else -0.03
        level = lambda z, share=share: under(z) + 0.02 + (over(z) - under(z) - 0.04) * share
        folds.append([p + np.array((0.0, 0.01 * sag(p) * math.sin(math.pi * share), 0.0)) for p in at(level, out)])
    hide = noise(rng, 0.18)

    def leather(p, _n):
        share = (p[1] - under(p[2]) - 0.02) / max(over(p[2]) - under(p[2]) - 0.04, 1e-6)
        ridge = 0.5 - 0.5 * math.cos(math.tau * count * share)
        return [c * (0.5 + 0.6 * ridge) * (1.0 + 0.18 * hide(p)) for c in LEATHER]
    set_in(part, loft(folds), leather, FRAME, 4.0, crease=math.cos(math.radians(75.0)))
    for level, out in ((under, 0.019), (over, 0.019)):
        line = at(level, 0.0)
        for a, b in pairwise([*line[:10]]):
            for s in (0.25, 0.75):
                for side in (1, -1):
                    spot = a + (b - a) * s
                    along = (b - a) / np.linalg.norm(b - a)
                    way = np.array((along[2] * -1.0, 0.0, along[0]))
                    way = way if way[0] > 0 or way[2] < 0 else -way
                    spot, way = spot * (side, 1, 1), way * (side, 1, 1)
                    nail(part, spot + way * out * 0.55, way, 0.013, rusted(rng, 0.7))
    lift = lambda z, more: over(z) + 0.028 + more
    for z, half in ((-0.52, 0.4), (-0.02, 0.33)):
        bar(part, [(x, lift(z, 0.018), z) for x in (-half, 0.0, half)], (0.05, 0.028), plank(0.8), TURNED, sides=8)
        for x in (-half * 0.75, 0.0, half * 0.75):
            stud(part, (x, lift(z, 0.043), z), (0.0, 1.0, 0.0), 0.02, rusted(rng, 0.7), OUTER)
    bar(part, [(0.0, lift(z, 0.03), z) for z in (0.2, -0.2, -0.6, -0.8)] + [(0.0, 0.875, -0.93), (0.0, 0.87, -1.0)], (0.042, 0.036), plank(0.9), BASE, sides=8, hollow=-0.01)
    for z in (-0.3, -0.72):
        bar(part, [(-0.062, lift(z, 0.0), z), (-0.055, lift(z, 0.062), z), (0.0, lift(z, 0.072), z), (0.055, lift(z, 0.062), z), (0.062, lift(z, 0.0), z)], (0.022, 0.006), rusted(rng, 0.66), OUTER, flat=(0.0, 0.0, 1.0), sides=4)
    throat_block = prism([(-0.125, 0.42), (0.125, 0.42), (0.1, 0.62), (-0.1, 0.62)], 0.39, 0.61)
    set_in(part, faces_of(chipped(rng, throat_block, 0.016, 1, 0.03)), plank(0.82), BASE, 5.0)
    tube = lambda z, r: [np.array((r * math.cos(t), TUYERE[0], z)) + np.array((0.0, r * math.sin(t), 0.0)) for t in np.linspace(0.0, math.tau, 13)[:-1]]
    set_in(part, loft([tube(0.55, 0.09), tube(0.64, 0.09), tube(0.655, 0.075), tube(0.83, 0.058), tube(0.93, 0.05), tube(0.935, 0.062), tube(0.985, 0.062), tube(1.0, 0.055), tube(1.0, 0.036), tube(0.9, 0.032)]), rusted(rng, 0.72), OUTER, 2.0)
    for way in (-1, 1):
        bar(part, [(way * 0.07, 0.625, 0.3), (way * 0.07, 0.628, 0.42), (way * 0.07, 0.6, 0.6)], (0.022, 0.007), rusted(rng, 0.66), OUTER, sides=4)
    for z, half in ((-0.5, 0.42), (0.28, 0.3)):
        squared = lambda size, spot, tone: set_in(part, faces_of(moved(chipped(rng, box_of(*size), 0.01, 1, 0.025), np.eye(3), spot)), tone, TURNED if size[0] > size[1] else BASE, rng.uniform(0.0, 8.0))
        squared((2 * half + 0.16, 0.085, 0.11), (0.0, 0.318, z), plank(0.72))
        squared((2 * half + 0.2, 0.07, 0.14), (0.0, 0.0, z), plank(0.62))
        for way in (-1, 1):
            squared((0.1, 0.27, 0.1), (way * (half - 0.02), 0.06, z), plank(0.7))
    for way in (-1, 1):
        bar(part, [(way * 0.27, 0.17, -0.52), (way * 0.27, 0.172, -0.1), (way * 0.27, 0.17, 0.3)], (0.035, 0.045), plank(0.66), BASE, sides=8)
    return part


def nail(part, at, way, size, tone):
    """A nail's head: a low point over three corners, closed behind."""
    side = np.array((0.0, 1.0, 0.0))
    aside = np.cross(way, side)
    ring = [at + (aside * math.cos(t) + side * math.sin(t)) * size - way * 0.006 for t in (0.5, 2.07, 3.64, 5.21)]
    tip = at + way * size * 0.7
    back = at - way * 0.012
    faces = [(ring[k], ring[(k + 1) % 4], tip) for k in range(4)] + [(ring[(k + 1) % 4], ring[k], back) for k in range(4)]
    volume = sum(float(np.cross(a - back, b - back) @ (c - back)) for a, b, c in faces)
    return set_in(part, faces if volume > 0 else [(a, c, b) for a, b, c in faces], tone, OUTER, 1.0)


def anvil_body():
    """An anvil cracked across its waist, what is left of it still on its stone: the heel stands, the horn is gone."""
    part = Part("dwarven-forge-anvil-heel")
    rng = part.rng
    top = 0.4
    stone(part, (0.72, top, 0.6), (0.0, 0.0, 0.0), muted(rng, 0.74, 0.04), yaw=4.0, worn=0.03, chips=5, deep=0.12)
    stone(part, (0.26, 0.15, 0.2), (0.51, 0.0, 0.2), muted(rng, 0.72, 0.04), yaw=33.0, worn=0.02, chips=3, deep=0.06, sink=0.0)
    shape = ((0.0, 0.2, 0.17), (0.015, 0.215, 0.185), (0.075, 0.21, 0.18), (0.11, 0.165, 0.14), (0.16, 0.13, 0.108), (0.21, 0.13, 0.105), (0.255, 0.17, 0.115), (0.29, 0.255, 0.13), (0.305, 0.285, 0.137), (0.375, 0.29, 0.14), (0.392, 0.28, 0.13))
    jag, rough = noise(rng, 0.16), noise(rng, 0.055)
    rings = []
    for y, long, wide in shape:
        torn = lambda z, y=y: 0.045 + 0.1 * (y / 0.39) + 0.045 * jag((0.0, y, z)) + 0.02 * rough((0.0, y, z))
        ring = [(torn(z * wide), z * wide) for z in (-1.0, -0.72, -0.42, -0.14, 0.14, 0.42, 0.72, 1.0)] + [(-0.05, wide), (-long + 0.03, wide), (-long, wide - 0.03), (-long, -wide + 0.03), (-long + 0.03, -wide), (-0.05, -wide)]
        rings.append([np.array((x, y, z)) for x, z in ring])
    by = turn(-9.0, 0.0, 0.0)
    pits = noise(rng, 0.12)
    faces = [tuple(by @ (p + np.array((0.0, 0.0, 0.003 * pits(p)))) + np.array((0.03, top - 0.006, 0.0)) for p in face) for face in loft(rings)]
    old = rusted(rng, 0.7, 0.2)
    fresh = lambda p, n: [c * (1.25 if n @ by[:, 0] > 0.55 else 1.1 if n[1] > 0.8 else 0.9) for c in old(p, n)]
    set_in(part, faces, fresh, FRAME, 1.5, 0.05, crease=math.cos(math.radians(38.0)))
    return part


def anvil_horn():
    """The torn-off horn of another anvil with a corner of its table, lying where it fell."""
    part = Part("dwarven-forge-anvil-horn")
    rng = part.rng
    jag, rough, pits = noise(rng, 0.17), noise(rng, 0.06), noise(rng, 0.1)
    ways = [math.tau * (k + 0.5) / 16 for k in range(16)]
    square = lambda t: 1.0 / max(abs(math.cos(t)), abs(math.sin(t))) ** 0.86

    def ring(x, wide, low, high, block, share=1.0, torn=0.0):
        out = []
        for t in ways:
            reach = (1.0 - block) + block * square(t)
            y = math.sin(t) * reach * (high - low) / 2
            z = math.cos(t) * reach * wide
            y, z = y * share, z * share
            slip = torn * (0.07 * jag((0.0, y, z)) + 0.045 * rough((0.0, y, z)))
            out.append(np.array((x + slip, (low + high) / 2 + y, z + 0.002 * pits((x, y, z)))))
        return out
    rings = [
        ring(-0.3, 0.125, -0.15, 0.1, 1.0, 0.4, 1.0), ring(-0.31, 0.125, -0.15, 0.1, 1.0, 0.75, 1.0), ring(-0.3, 0.125, -0.15, 0.1, 1.0, 1.0, 1.0),
        ring(-0.16, 0.13, -0.14, 0.1, 1.0), ring(-0.1, 0.128, -0.13, 0.098, 1.0), ring(-0.085, 0.118, -0.11, 0.07, 0.35), ring(0.02, 0.108, -0.085, 0.07, 0.0),
        ring(0.14, 0.087, -0.05, 0.072, 0.0), ring(0.25, 0.058, -0.012, 0.075, 0.0), ring(0.32, 0.033, 0.026, 0.078, 0.0), ring(0.345, 0.014, 0.045, 0.072, 0.0),
    ]
    faces = loft(rings)
    spots = np.array([p for face in faces for p in face])
    roll = turn(0.0, 104.0, 0.0)
    low = lambda lean, ahead: min(float((turn(0.0, 0.0, lean) @ roll @ p)[1]) for p in spots if (p[0] > 0.1) == ahead)
    near, far = -40.0, 40.0
    for _ in range(40):
        lean = (near + far) / 2
        near, far = (lean, far) if low(lean, True) < low(lean, False) else (near, lean)
    by = turn(0.0, 0.0, lean) @ roll
    drop = min(low(lean, True), low(lean, False))
    old = rusted(rng, 0.72, 0.2)
    torn = lambda p, n: [c * (1.25 if n[0] < -0.6 else 1.0) for c in old(p, n)]
    set_in(part, [tuple(by @ p - np.array((0.0, drop, 0.0)) for p in face) for face in faces], torn, FRAME, 6.0, 0.05, crease=math.cos(math.radians(40.0)))
    return part


PARTS = {
    "sluice": (sluice, STONE), "half-cogwheel": (half_cogwheel, STONE), "collapsed-forge": (collapsed_forge, STONE),
    "bellows": (bellows, TIMBER), "anvil-heel": (anvil_body, STONE), "anvil-horn": (anvil_horn, STONE),
}


def build(name):
    make, finish = PARTS[name]
    rows, order = make().arrays()
    rows[:, 1] -= rows[:, 1].min()
    return ring_parts.glb(f"dwarven-forge-{name}", finish, rows, order)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    for name in PARTS:
        fresh = out / f"{name}.glb.new"
        fresh.write_bytes(build(name))
        fresh.replace(out / f"{name}.glb")
        print(out / f"{name}.glb")


if __name__ == "__main__":
    main()
