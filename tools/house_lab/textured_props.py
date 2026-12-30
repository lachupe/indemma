"""Hand props that wear the house kit's scanned materials in place of flat colours: each GLB is one surface whose material names a finish of
data/house_kit/materials.json "pieces", whose UV2.x picks the slot of that finish and whose vertex colour is a light tint over the scan.
A mirror's glass is the exception: the wall shader draws its vertex colour as the reflection itself."""
from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import ring_parts
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, TURNED, Part, muted, unit

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "textured_props"
ARCADE, BOOKCASE = "rivendell_marble_gilt", "gondor_library_case"
SPRING, FAN_HALF, FAN_RISE = 3.05, 0.47, 0.29
PANE_LOW, PANE_HIGH = -2.25, -2.375
LOOKING_GLASS = -1.75
LEATHERS = ((0.23, 0.075, 0.05), (0.075, 0.11, 0.075), (0.07, 0.09, 0.15), (0.25, 0.14, 0.055), (0.13, 0.08, 0.055), (0.34, 0.23, 0.12), (0.17, 0.045, 0.05), (0.62, 0.5, 0.31))
BOUND = 1.35
GILDING, VELLUM, PAGES = (1.0, 0.82, 0.45), (0.86, 0.76, 0.56), (0.92, 0.86, 0.68)


def lathe(part, x, z, profile, tone, slot, seed, sides=14, flute=0.0):
    """A turned shaft about the upright at (x, z) through `profile` [(height, radius)], closed at both ends; `flute` cuts every other side in."""
    ways = [(math.cos(math.tau * k / sides), -math.sin(math.tau * k / sides)) for k in range(sides)]
    reach = [1.0 - flute * (k % 2) for k in range(sides)]
    spot = lambda k, y, r: (x + ways[k][0] * r * reach[k], y, z + ways[k][1] * r * reach[k])
    for (y0, r0), (y1, r1) in pairwise(profile):
        lean = (r0 - r1) / max(math.hypot(y1 - y0, r1 - r0), 1e-6)
        rise = (y1 - y0) / max(math.hypot(y1 - y0, r1 - r0), 1e-6)
        for k in range(sides):
            j = (k + 1) % sides
            corners = ((k, y0, r0), (j, y0, r0), (j, y1, r1), (k, y1, r1))
            ids = [part.vertex(spot(i, y, r), (ways[i][0] * rise, lean, ways[i][1] * rise), tone, slot, seed) for i, y, r in corners]
            part.turned(ids, np.array((ways[k][0] * rise, lean, ways[k][1] * rise)) + np.array((ways[j][0] * rise, lean, ways[j][1] * rise)))
    for (y, r), way in ((profile[0], -1.0), (profile[-1], 1.0)):
        ids = [part.vertex(spot(k, y, r), (0.0, way, 0.0), tone, slot, seed) for k in range(sides)]
        middle = part.vertex((x, y, z), (0.0, way, 0.0), tone, slot, seed)
        for k in range(sides):
            part.turned([middle, ids[k], ids[(k + 1) % sides]], np.array((0.0, way, 0.0)))


def arch_way(step, steps):
    """A point of the fan's ellipse and the way out of it."""
    angle = math.pi * (1.0 - step / steps)
    point = np.array((FAN_HALF * math.cos(angle), SPRING + FAN_RISE * math.sin(angle), 0.0))
    return point, unit((math.cos(angle) / FAN_HALF, math.sin(angle) / FAN_RISE, 0.0))


def moulding(part, profile, tone, slot, seed, drop=0.0, steps=24):
    """The convex `profile` [(out from the fan's edge, z)], counter-clockwise, run round the arch from one springing to the other."""
    path = [arch_way(i, steps) for i in range(steps + 1)]
    for end in (0, -1):
        path[end] = (path[end][0] - np.array((0.0, drop, 0.0)), path[end][1])
    front = np.array((0.0, 0.0, 1.0))
    for (r0, z0), (r1, z1) in pairwise([*profile, profile[0]]):
        face = unit((z1 - z0, r0 - r1))
        for (p, n), (q, m) in pairwise(path):
            corners = ((p, n, r0, z0), (q, m, r0, z0), (q, m, r1, z1), (p, n, r1, z1))
            ids = [part.vertex(at + way * r + front * z, way * face[0] + front * face[1], tone, slot, seed) for at, way, r, z in corners]
            part.turned(ids, (n + m) * face[0] + front * face[1])
    for (at, way), out in ((path[0], (0.0, -1.0, 0.0)), (path[-1], (0.0, -1.0, 0.0))):
        part.turned([part.vertex(at + way * r + front * z, out, tone, slot, seed) for r, z in profile], np.array(out))


def plate(part, rows, z0, z1, tone, slot, seed):
    """A flat slab over a net of points [[(x, y)]], rows from the bottom up and each from left to right, toned by place with `tone(x, y)`."""
    high, wide = len(rows), len(rows[0])
    for z, way in ((z1, 1.0), (z0, -1.0)):
        ids = [[part.vertex((x, y, z), (0.0, 0.0, way), tone(x, y), slot, seed) for x, y in row] for row in rows]
        for j in range(high - 1):
            for i in range(wide - 1):
                for face in (((j, i), (j, i + 1), (j + 1, i + 1)), ((j, i), (j + 1, i + 1), (j + 1, i))):
                    part.turned([ids[b][a] for b, a in face], np.array((0.0, 0.0, way)))
    ring = [*rows[0], *(row[-1] for row in rows[1:]), *rows[-1][-2::-1], *(row[0] for row in rows[-2:0:-1])]
    for (x0, y0), (x1, y1) in pairwise([*ring, ring[0]]):
        out = unit((y1 - y0, x0 - x1, 0.0))
        if np.linalg.norm((x1 - x0, y1 - y0)) > 1e-6:
            part.turned([part.vertex(p, out, tone(p[0], p[1]), slot, seed) for p in ((x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1))], out)


def pane_rows(low, high, half=0.52, wide=8, tall=10):
    return [[(-half + 2 * half * i / wide, low + (high - low) * j / tall) for i in range(wide + 1)] for j in range(tall + 1)]


def fan_rows(half, rise, wide=16, rings=8):
    """The half ellipse over the springing as a net: rows from the springing up, each as wide as the ellipse is there."""
    angles = [math.pi / 2 * 0.97 * j / rings for j in range(rings + 1)]
    return [[(half * math.cos(a) * (2.0 * i / wide - 1.0), SPRING + rise * math.sin(a)) for i in range(wide + 1)] for a in angles]


def arcade_frame(part, sill):
    """The marble bay of a Rivendell arcade, its opening from `sill` to the arch: plinth, gilt sill, two pilasters with engaged colonnettes and the archivolt."""
    rng = part.rng
    marble = lambda light=0.95: muted(rng, light, 0.04, 0.03)
    gilt = lambda light=0.92: muted(rng, light, 0.07, 0.04)
    seed = lambda: rng.uniform(0.0, 8.0)
    part.box((-0.65, 0.02, -0.06), (0.65, SPRING, 0.035), marble(0.8), BASE, seed())
    back = marble(0.82)
    plate(part, fan_rows(0.61, 0.43), -0.06, 0.035, lambda x, y: back, BASE, seed())
    part.box((-0.68, 0.0, -0.05), (0.68, 0.17, 0.215), marble(0.94), BASE, seed(), 0.022)
    part.box((-0.67, 0.165, -0.045), (0.67, 0.215, 0.195), marble(), BASE, seed(), 0.02)
    part.box((-0.66, 0.21, -0.04), (0.66, sill - 0.12, 0.155), marble(0.95), BASE, seed(), 0.012)
    if sill > 0.6:
        for x in (-0.33, 0.33):
            for low, high in (((x - 0.29, 0.255), (x + 0.29, 0.295)), ((x - 0.29, sill - 0.205), (x + 0.29, sill - 0.165)),
                              ((x - 0.29, 0.29), (x - 0.25, sill - 0.2)), ((x + 0.25, 0.29), (x + 0.29, sill - 0.2))):
                part.box((*low, 0.15), (*high, 0.182), marble(), BASE, seed(), 0.012)
    part.box((-0.665, sill - 0.125, -0.04), (0.665, sill - 0.08, 0.18), marble(), BASE, seed(), 0.018)
    part.box((-0.675, sill - 0.08, -0.04), (0.675, sill - 0.045, 0.2), gilt(0.8), OUTER, seed(), 0.012)
    part.box((-0.68, sill - 0.047, -0.03), (0.68, sill + 0.005, 0.215), marble(), BASE, seed(), 0.02)
    for side in (-1.0, 1.0):
        x = side * 0.6
        span = lambda half, side=side: (min(side * (0.6 - half), side * (0.6 + half)), max(side * (0.6 - half), side * (0.6 + half)))
        for low, high, half, deep, tone, slot in (
            (sill, sill + 0.09, 0.08, 0.205, marble(), BASE), (sill + 0.09, 2.86, 0.072, 0.15, marble(0.9), BASE),
            (2.9, 2.935, 0.072, 0.185, gilt(0.75), OUTER), (2.935, 2.99, 0.076, 0.205, marble(), BASE),
            (2.99, SPRING + 0.005, 0.08, 0.22, marble(0.97), BASE),
        ):
            x0, x1 = span(half)
            part.box((x0, low, -0.02), (x1, high, deep), tone, slot, seed(), 0.012)
        lathe(part, x, 0.158, [(sill + 0.085, 0.058), (sill + 0.115, 0.06), (sill + 0.135, 0.044), (sill + 0.165, 0.05), (sill + 0.19, 0.04)], marble(), TURNED, seed())
        lathe(part, x, 0.158, [(sill + 0.185, 0.04), (2.76, 0.035)], marble(), TURNED, seed(), 16, 0.16)
        lathe(part, x, 0.158, [(2.755, 0.035), (2.775, 0.048), (2.795, 0.038), (2.83, 0.042), (2.875, 0.058), (2.9, 0.062)], gilt(), OUTER, seed())
    stone, gold = marble(), gilt()
    moulding(part, [(0.0, 0.0), (0.135, 0.0), (0.135, 0.13), (0.125, 0.145), (0.01, 0.145), (0.0, 0.135)], marble(0.9), BASE, seed(), 0.004)
    moulding(part, [(0.002, 0.14), (0.04, 0.14), (0.04, 0.16), (0.03, 0.172), (0.012, 0.172), (0.002, 0.16)], stone, BASE, seed(), 0.001)
    moulding(part, [(0.058, 0.14), (0.082, 0.14), (0.085, 0.156), (0.077, 0.17), (0.063, 0.17), (0.055, 0.156)], gold, OUTER, seed(), 0.002)
    moulding(part, [(0.11, 0.14), (0.14, 0.14), (0.14, 0.18), (0.132, 0.192), (0.118, 0.192), (0.11, 0.18)], stone, BASE, seed(), 0.003)
    crown = SPRING + FAN_RISE
    part.hexa([(-0.05, crown - 0.005, 0.22), (0.05, crown - 0.005, 0.22), (0.05, crown - 0.005, 0.05), (-0.05, crown - 0.005, 0.05),
               (-0.09, 3.5, 0.22), (0.09, 3.5, 0.22), (0.09, 3.5, 0.05), (-0.09, 3.5, 0.05)], marble(0.98), BASE, seed(), 0.016)


def arcade_window():
    part = Part("textured-arcade-window")
    rng = part.rng
    arcade_frame(part, 0.9)
    clear = lambda x, y: (1.0, 1.0, 1.0)
    plate(part, pane_rows(0.9, 2.02, wide=1, tall=1), 0.035, 0.06, clear, PANE_LOW, 0.0)
    plate(part, pane_rows(2.02, SPRING, wide=1, tall=1), 0.035, 0.06, clear, PANE_HIGH, 0.0)
    plate(part, fan_rows(FAN_HALF + 0.005, FAN_RISE + 0.005), 0.035, 0.06, clear, PANE_HIGH, 0.0)
    lead = muted(rng, 0.85, 0.05, 0.03)
    for x in (-0.5, -0.17, 0.17, 0.5):
        part.box((x - 0.014, 0.9, 0.055), (x + 0.014, SPRING, 0.092), lead, OUTER, rng.uniform(0, 8), 0.008)
    for y in (0.92, 1.45, 1.98, 2.51, SPRING):
        deep, half = (0.118, 0.028) if y == SPRING else (0.098, 0.015)
        part.box((-0.52, y - half, 0.0562), (0.52, y + half, deep), lead, OUTER, rng.uniform(0, 8), 0.01)
    for i, angle in enumerate((0.25, 0.5, 0.75)):
        a = math.pi * angle
        end = np.array((FAN_HALF * math.cos(a), FAN_RISE * math.sin(a)))
        side = unit((-end[1], end[0])) * 0.012
        foot = np.array((0.0, SPRING + 0.01))
        ring = [foot + side, foot - side, foot + end - side, foot + end + side]
        part.hexa([(p[0], p[1], 0.0574 + 0.0008 * i) for p in ring] + [(p[0], p[1], 0.0875 - 0.0008 * i) for p in ring], lead, OUTER, rng.uniform(0, 8), 0.005)
    return part


def reflection(x, y):
    """What a dark silvered glass gives back at height `y`: the floor, the lit cream wall across the hall, the cooler ceiling, and two slanting gleams."""
    heights = (0.44, 1.1, 1.7, 2.4, 3.35)
    tones = ((0.035, 0.04, 0.052), (0.05, 0.058, 0.072), (0.125, 0.122, 0.118), (0.075, 0.1, 0.14), (0.12, 0.17, 0.235))
    band = x * 0.9 + y * 0.45
    gleam = 0.11 * math.exp(-((band - 0.95) / 0.16) ** 2) + 0.07 * math.exp(-((band - 1.55) / 0.09) ** 2)
    return tuple(float(np.interp(y, heights, [tone[k] for tone in tones])) + gleam * share for k, share in enumerate((0.85, 0.95, 1.05)))


def mirror_arcade():
    part = Part("textured-mirror-arcade")
    arcade_frame(part, 0.44)

    plate(part, pane_rows(0.44, SPRING, wide=12, tall=30), 0.035, 0.06, reflection, LOOKING_GLASS, 0.0)
    plate(part, fan_rows(FAN_HALF + 0.005, FAN_RISE + 0.005), 0.035, 0.06, reflection, LOOKING_GLASS, 0.0)
    gold = muted(part.rng, 0.9, 0.05, 0.04)
    for x in (-0.508, 0.508):
        part.box((x - 0.014, 0.44, 0.055), (x + 0.014, SPRING, 0.092), gold, OUTER, part.rng.uniform(0, 8), 0.009)
    for y, half, deep in ((0.455, 0.016, 0.094), (SPRING, 0.02, 0.1)):
        part.box((-0.5188, y - half, 0.0562), (0.5188, y + half, deep), gold, OUTER, part.rng.uniform(0, 8), 0.009)
    return part


def book(part, x, foot, wide, high, back, front, lean, leather):
    """A bound book standing on `foot`, its spine to the front, tipped sideways by `lean` metres at the head."""
    rng = part.rng
    seed = rng.uniform(0.0, 8.0)
    block = lambda x0, x1, y0, y1, z0, z1, tone, slot, bevel: part.hexa(
        [(x0 + lean * (y0 - foot) / high, y0, z1), (x1 + lean * (y0 - foot) / high, y0, z1), (x1 + lean * (y0 - foot) / high, y0, z0),
         (x0 + lean * (y0 - foot) / high, y0, z0), (x0 + lean * (y1 - foot) / high, y1, z1), (x1 + lean * (y1 - foot) / high, y1, z1),
         (x1 + lean * (y1 - foot) / high, y1, z0), (x0 + lean * (y1 - foot) / high, y1, z0)], tone, slot, seed, bevel)
    block(x, x + wide, foot, foot + high, back + 0.012, front, leather, FRAME, min(0.012, wide * 0.3))
    block(x + 0.006, x + wide - 0.006, foot + high - 0.004, foot + high + 0.004, back, front - 0.02, muted(rng, 0.9, 0.08, 0.03), FRAME, 0.002)
    if rng.random() < 0.6:
        for share in (0.16, 0.8) if rng.random() < 0.7 else (0.72,):
            block(x + 0.003, x + wide - 0.003, foot + high * share, foot + high * share + 0.014, front - 0.006, front + 0.004,
                  tuple(c * t for c, t in zip(GILDING, muted(rng, 0.42, 0.08, 0.02), strict=True)), FRAME, 0.002)


def leather_of(rng):
    faded = rng.uniform(0.8, 1.2)
    return tuple(c * faded * BOUND for c in rng.choice(LEATHERS))


def shelve(part, x, end, foot):
    """One shelf's run between two uprights: books of their own heights and depths, a few leaning, lying in a pile or scrolls in their place."""
    rng = part.rng
    while end - x > 0.05:
        room = end - x
        chance = rng.random()
        if chance < 0.06 and room > 0.26:
            level = foot
            long = rng.uniform(0.19, 0.25)
            for _ in range(rng.randrange(2, 5)):
                thick = rng.uniform(0.035, 0.065)
                slip = rng.uniform(-0.012, 0.012)
                part.box((x + 0.01 + slip, level, -0.14), (x + long + slip, level + thick, rng.uniform(0.11, 0.18)), leather_of(rng), FRAME, rng.uniform(0, 8), 0.01)
                part.box((x + long + slip - 0.004, level + 0.008, -0.13), (x + long + slip + 0.004, level + thick - 0.008, 0.09), muted(rng, 0.85, 0.06, 0.03), FRAME, rng.uniform(0, 8), 0.002)
                level += thick
            x += long + 0.025
        elif chance < 0.12 and room > 0.28:
            for i, (dx, dy) in enumerate(((0.045, 0.045), (0.135, 0.045), (0.09, 0.122), (0.228, 0.04))[:rng.randrange(3, 5)]):
                radius = dy if dy < 0.05 else 0.042
                scroll(part, x + dx, foot + dy, radius * rng.uniform(0.86, 0.98), rng.uniform(0.09, 0.17), i)
            x += 0.28
        else:
            wide, high = min(rng.uniform(0.038, 0.085), room), rng.uniform(0.23, 0.375)
            front = rng.uniform(0.09, 0.2)
            lean = 0.0
            if rng.random() < 0.05 and room > wide + 0.07:
                lean = rng.uniform(0.035, 0.06)
                x += 0.004
                book(part, x, foot, wide, high, -0.16, front, lean, leather_of(rng))
                x += wide + lean + 0.004
                continue
            book(part, x, foot, wide, high, rng.uniform(-0.175, -0.12), front, lean, leather_of(rng))
            x += wide + rng.uniform(0.001, 0.004)


def scroll(part, x, y, radius, front, turn):
    """A rolled scroll lying end on, its knob and tie toward the reader."""
    rng = part.rng
    seed, sides = rng.uniform(0.0, 8.0), 10
    tone = tuple(c * t for c, t in zip(VELLUM, muted(rng, 0.9, 0.1, 0.02), strict=True))
    for reach, z0, z1, colour in ((radius, -0.17 + 0.0007 * turn, front, tone), (radius * 1.06, front - 0.07, front - 0.045, leather_of(rng)),
                                  (radius * 0.32, front, front + 0.025, muted(rng, 0.45, 0.08, 0.04))):
        ways = [np.array((math.cos(math.tau * (k + turn * 0.3) / sides), math.sin(math.tau * (k + turn * 0.3) / sides), 0.0)) for k in range(sides)]
        rim = [(x + way[0] * reach, y + way[1] * reach) for way in ways]
        for k in range(sides):
            j = (k + 1) % sides
            part.turned([part.vertex((*rim[i], z), ways[i], colour, FRAME, seed) for i, z in ((k, z0), (j, z0), (j, z1), (k, z1))], ways[k] + ways[j])
        for z, way in ((z0, -1.0), (z1, 1.0)):
            ids = [part.vertex((*rim[k], z), (0.0, 0.0, way), [c * 0.82 for c in colour], FRAME, seed) for k in range(sides)]
            middle = part.vertex((x, y, z), (0.0, 0.0, way), [c * 0.55 for c in colour], FRAME, seed)
            for k in range(sides):
                part.turned([middle, ids[k], ids[(k + 1) % sides]], np.array((0.0, 0.0, way)))


def library_bookcase():
    part = Part("textured-library-bookcase")
    rng = part.rng
    wood = lambda light=0.92: muted(rng, light, 0.04, 0.02)
    # One seed for all the woodwork, so the scan runs on as one calm grain. The grain stands upright in BASE and lies along in TURNED.
    seed = 0.0
    for i, x in enumerate(np.linspace(-1.24, 1.24, 11)[:-1]):
        deep = 0.005 * (i % 2)
        part.box((x - 0.001, 0.1, -0.255 + deep), (x + 0.249, 2.466, -0.2 - 2 * deep), wood(0.74 if i % 3 else 0.66), BASE, seed, 0.008)
    for low, high, half, deep, light, bevel in (
        (0.0, 0.085, 1.32, 0.28, 0.8, 0.014), (0.08, 0.115, 1.295, 0.262, 0.95, 0.016),
        (2.46, 2.5, 1.27, 0.245, 0.85, 0.01), (2.495, 2.555, 1.29, 0.262, 0.95, 0.028), (2.55, 2.62, 1.32, 0.28, 0.9, 0.018),
    ):
        part.box((-half, low, -deep if deep == 0.28 else -0.27), (half, high, deep), wood(light), TURNED, seed, bevel)
    for x in (-1.235, 0.0, 1.235):
        half = 0.045 if x == 0.0 else 0.065
        for back, front in ((-0.265, -0.019), (-0.011, 0.235)):
            part.box((x - half, 0.11, back), (x + half, 2.47, front), wood(), BASE, seed, 0.009)
        part.box((x - half - 0.008, 0.108, 0.2), (x + half + 0.008, 0.23, 0.262), wood(), TURNED, seed, 0.012)
        part.box((x - half - 0.008, 2.34, 0.2), (x + half + 0.008, 2.468, 0.262), wood(), TURNED, seed, 0.012)
        lathe(part, x, 0.232, [(0.23, 0.028), (0.27, 0.032), (0.3, 0.022), (1.2, 0.026), (2.27, 0.02), (2.3, 0.032), (2.34, 0.028)], wood(), OUTER, seed, 12)
    for y in (0.56, 1.04, 1.52, 2.0):
        for low, high in ((-1.18, -0.04), (0.04, 1.18)):
            part.box((low, y - 0.036, -0.225), (high, y + 0.026, 0.222), wood(), TURNED, seed, 0.008)
            part.box((low, y - 0.028, 0.214), (high, y + 0.018, 0.236), wood(0.98), TURNED, seed, 0.012)
    for foot in (0.114, 0.585, 1.065, 1.545, 2.025):
        for low, high in ((-1.166, -0.05), (0.05, 1.166)):
            shelve(part, low + rng.uniform(0.0, 0.015), high, foot)
    return part


PARTS = {"arcade-window": (arcade_window, ARCADE), "mirror-arcade": (mirror_arcade, ARCADE), "library-bookcase": (library_bookcase, BOOKCASE)}


def build(name):
    make, finish = PARTS[name]
    rows, order = make().arrays()
    return ring_parts.glb(name, finish, rows, order)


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
