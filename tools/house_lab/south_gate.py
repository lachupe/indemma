from __future__ import annotations

import math
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import hand_gatehouse
from tools.house_lab.city_stone import main, tone_of
from tools.house_lab.city_towers import COURSED, DARK, STONE, Coursed, masonry_damp
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, iron_tone, oak

KEY = "11507:south|11602:north"
HALF = float(hand_gatehouse.read()[KEY]["passage_half"])
SPRING = 3.5
LEAF_AT = 1.4
CROWN = SPRING + HALF
NEAR, FAR = -1.7, 5.2
INNER, OUTERX = HALF, 7.1
SKIRT, FOOTTOP, FLARE = -0.4, 1.0, 0.35
SHAFT, PARAPET, MERLON = 9.4, 10.4, 11.3
BRIDGE, BRIDGE_PARAPET = 7.8, 8.7
CORNICE = 0.3
VOUSSOIRS, VOUSSOIR = 15, 0.62
LEAF_THICK = 0.18
LEAF_GAP = 0.01
BANDS = (0.55, 1.75, 2.95)
PLANKS = 6


def quad_out(made, points, spots, out, tone=STONE, soil=0.0):
    p = [np.asarray(q, float) for q in points]
    if np.cross(p[1] - p[0], p[2] - p[0]) @ np.asarray(out, float) < 0:
        points, spots = points[::-1], spots[::-1]
    made.face(points, spots, tone, soil)


def cheek(made, a, b, c, spots, out):
    p = [np.asarray(q, float) for q in (a, b, c)]
    if np.cross(p[1] - p[0], p[2] - p[0]) @ np.asarray(out, float) < 0:
        p, spots = p[::-1], spots[::-1]
    flat = np.cross(p[1] - p[0], p[2] - p[0])
    ids = []
    for q, spot in zip(p, spots, strict=True):
        made.spot = spot
        ids.append(made.vertex(q, flat, STONE, COURSED, 0.0, 0.0))
    made.spot = (0.0, 0.0)
    made.fan(ids)


def wall(made, a, b, low, high, out, cell=3.0):
    (ax, az), (bx, bz) = a, b
    length = math.hypot(bx - ax, bz - az)
    across = max(1, round(length / cell))
    rise = max(1, round((high - low) / cell))
    for i in range(across):
        for k in range(rise):
            u0, u1 = length * i / across, length * (i + 1) / across
            v0, v1 = low + (high - low) * k / rise, low + (high - low) * (k + 1) / rise
            at = lambda u: (ax + (bx - ax) * u / length, az + (bz - az) * u / length)
            (x0, z0), (x1, z1) = at(u0), at(u1)
            quad_out(made, [(x0, v0, z0), (x1, v0, z1), (x1, v1, z1), (x0, v1, z0)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], out)


def foot(made, s):
    x0, x1 = s * INNER, s * OUTERX
    lean = s * FLARE
    far, side = FAR + FLARE, x1 + lean
    quad_out(made, [(x0, SKIRT, far), (side, SKIRT, far), (x1, FOOTTOP, FAR), (x0, FOOTTOP, FAR)],
             [(0.0, SKIRT), (abs(side - x0), SKIRT), (abs(x1 - x0), FOOTTOP), (0.0, FOOTTOP)], (0, FLARE / (FOOTTOP - SKIRT), 1))
    quad_out(made, [(side, SKIRT, NEAR), (side, SKIRT, far), (x1, FOOTTOP, FAR), (x1, FOOTTOP, NEAR)],
             [(0.0, SKIRT), (far - NEAR, SKIRT), (FAR - NEAR, FOOTTOP), (0.0, FOOTTOP)], (s, FLARE / (FOOTTOP - SKIRT), 0))
    cheek(made, (x0, SKIRT, FAR), (x0, SKIRT, far), (x0, FOOTTOP, FAR), [(0.0, SKIRT), (FLARE, SKIRT), (0.0, FOOTTOP)], (-s, 0, 0))
    cheek(made, (x1, SKIRT, NEAR), (side, SKIRT, NEAR), (x1, FOOTTOP, NEAR), [(0.0, SKIRT), (FLARE, SKIRT), (0.0, FOOTTOP)], (0, 0, -1))


def stone_box(made, low, high, light=0.9, bevel=0.03, skip=()):
    made.box(low, high, tone_of(made.rng, light, 0.04), BASE, made.rng.uniform(0, 8), bevel, skip=skip)


def slit(made, x, z, face_z, face_x, low, high):
    half = 0.11
    if face_z:
        z0 = face_z
        made.quad([(x - half, low, z0 + 0.012 * face_z / abs(face_z)), (x + half, low, z0 + 0.012 * face_z / abs(face_z)), (x + half, high, z0 + 0.012 * face_z / abs(face_z)), (x - half, high, z0 + 0.012 * face_z / abs(face_z))], DARK, BASE, 0.0)
        way = 1.0 if face_z > 0 else -1.0
        for hand in (-1, 1):
            stone_box(made, (x + hand * half - (0.0 if hand > 0 else 0.2), low, z0 - 0.04), (x + hand * half + (0.2 if hand > 0 else 0.0), high, z0 + 0.1 * way), 0.9, 0.02, ("under",))
        stone_box(made, (x - 0.42, low - 0.2, z0 - 0.04), (x + 0.42, low, z0 + 0.14 * way), 0.9, 0.025)
        stone_box(made, (x - 0.42, high, z0 - 0.04), (x + 0.42, high + 0.22, z0 + 0.12 * way), 0.9, 0.025)
    else:
        x0 = face_x
        way = 1.0 if face_x > 0 else -1.0
        made.quad([(x0 + 0.012 * way, low, z - half), (x0 + 0.012 * way, low, z + half), (x0 + 0.012 * way, high, z + half), (x0 + 0.012 * way, high, z - half)], DARK, BASE, 0.0)
        for hand in (-1, 1):
            stone_box(made, (x0 - 0.04, low, z + hand * half - (0.0 if hand > 0 else 0.2)), (x0 + 0.1 * way, high, z + hand * half + (0.2 if hand > 0 else 0.0)), 0.9, 0.02, ("under",))
        stone_box(made, (x0 - 0.04, low - 0.2, z - 0.42), (x0 + 0.14 * way, low, z + 0.42), 0.9, 0.025)
        stone_box(made, (x0 - 0.04, high, z - 0.42), (x0 + 0.12 * way, high + 0.22, z + 0.42), 0.9, 0.025)


def merlons(made, a, b, across, y0, y1, count):
    (ax, az), (bx, bz) = a, b
    for k in range(count):
        t = (k + 0.5) / count
        x, z = ax + (bx - ax) * t, az + (bz - az) * t
        wide = math.hypot(bx - ax, bz - az) / count * 0.56
        along = np.array((bx - ax, bz - az)) / math.hypot(bx - ax, bz - az)
        lo = (x - abs(along[0]) * wide / 2 - abs(across[0]) * 0.27, y0, z - abs(along[1]) * wide / 2 - abs(across[1]) * 0.27)
        hi = (x + abs(along[0]) * wide / 2 + abs(across[0]) * 0.27, y1 - made.rng.uniform(0.0, 0.04), z + abs(along[1]) * wide / 2 + abs(across[1]) * 0.27)
        stone_box(made, lo, hi, 0.92, 0.035, ("under",))


def tower(made, s):
    x0, x1 = s * INNER, s * OUTERX
    out_x = (s, 0.0, 0.0)
    wall(made, (x0, FAR), (x1, FAR), FOOTTOP, SHAFT, (0, 0, 1))
    wall(made, (x1, NEAR), (x1, FAR), FOOTTOP, SHAFT, out_x)
    wall(made, (x1, NEAR), (x0, NEAR), SKIRT, SHAFT, (0, 0, -1))
    wall(made, (x0, NEAR), (x0, FAR), SKIRT, SHAFT, (-s, 0, 0))
    foot(made, s)
    lo_x, hi_x = sorted((x0, x1 + s * CORNICE))
    stone_box(made, (lo_x, SHAFT, FAR - 0.02), (hi_x, SHAFT + 0.34, FAR + CORNICE), 0.9, 0.04)
    lo_x, hi_x = sorted((x1 - 0.02, x1 + s * CORNICE))
    stone_box(made, (lo_x, SHAFT, NEAR - CORNICE), (hi_x, SHAFT + 0.34, FAR + CORNICE), 0.9, 0.04)
    lo_x, hi_x = sorted((x0, x1 + s * CORNICE))
    stone_box(made, (lo_x, SHAFT, NEAR - CORNICE), (hi_x, SHAFT + 0.34, NEAR + 0.02), 0.9, 0.04)
    deck = SHAFT + 0.34
    wall(made, (x0, FAR - 0.05), (x1 - s * 0.05, FAR - 0.05), deck, PARAPET, (0, 0, 1))
    wall(made, (x1 - s * 0.05, NEAR + 0.05), (x1 - s * 0.05, FAR - 0.05), deck, PARAPET, out_x)
    wall(made, (x1 - s * 0.05, NEAR + 0.05), (x0, NEAR + 0.05), deck, PARAPET, (0, 0, -1))
    wall(made, (x0, NEAR + 0.05), (x0, FAR - 0.05), BRIDGE_PARAPET, PARAPET, (-s, 0, 0))
    quad_out(made, [(x0, deck, NEAR), (x1, deck, NEAR), (x1, deck, FAR), (x0, deck, FAR)], [(0.0, 0.0), (5.0, 0.0), (5.0, 6.9), (0.0, 6.9)], (0, 1, 0), (0.78, 0.775, 0.76), 0.2)
    top = PARAPET - 0.02
    merlons(made, (x0 + s * 0.4, FAR - 0.27), (x1 - s * 0.4, FAR - 0.27), (0, 0, 1), top, MERLON, 4)
    merlons(made, (x1 - s * 0.27, NEAR + 0.6), (x1 - s * 0.27, FAR - 0.6), (1, 0, 0), top, MERLON, 5)
    merlons(made, (x0 + s * 0.4, NEAR + 0.27), (x1 - s * 0.4, NEAR + 0.27), (0, 0, 1), top, MERLON, 4)
    middle = s * (INNER + OUTERX) / 2
    slit(made, middle, 0.0, FAR, 0.0, 4.3, 6.0)
    slit(made, 0.0, (NEAR + FAR) / 2 + 1.4, 0.0, x1, 4.3, 6.0)
    slit(made, middle, 0.0, FAR, 0.0, 7.4, 8.5)
    belts(made, s)


def belts(made, s):
    x0, x1 = s * INNER, s * OUTERX
    lo, hi = sorted((x0, x1 + s * 0.14))
    stone_box(made, (lo, 6.5, FAR - 0.02), (hi, 6.74, FAR + 0.14), 0.9, 0.025)
    lo, hi = sorted((x1 - 0.02, x1 + s * 0.14))
    stone_box(made, (lo, 6.5, NEAR), (hi, 6.74, FAR + 0.14), 0.9, 0.025)
    for k in range(5):
        x = s * (INNER + 0.45 + k * 1.0)
        stone_box(made, (x - 0.2, SHAFT - 0.55, FAR - 0.02), (x + 0.2, SHAFT, FAR + 0.24), 0.88, 0.03)
    for k in range(6):
        z = NEAR + 0.5 + k * 1.2
        stone_box(made, (s * OUTERX - 0.02 * s if s > 0 else s * OUTERX - 0.24, SHAFT - 0.55, z - 0.2), (s * OUTERX + 0.24 if s > 0 else s * OUTERX + 0.02, SHAFT, z + 0.2), 0.88, 0.03)


def arch_point(angle, radius):
    return radius * math.cos(angle), SPRING + radius * math.sin(angle)


def spandrel(made, z, out):
    steps = [math.pi * k / 18 for k in range(19)]
    for a, b in pairwise(steps):
        (xa, ya), (xb, yb) = arch_point(a, HALF), arch_point(b, HALF)
        quad_out(made, [(xa, ya, z), (xb, yb, z), (xb, BRIDGE, z), (xa, BRIDGE, z)], [(xa, ya), (xb, yb), (xb, BRIDGE), (xa, BRIDGE)], out)


def vault(made):
    steps = [math.pi * k / 18 for k in range(19)]
    cells = [NEAR + (FAR - NEAR) * i / 3 for i in range(4)]
    for a, b in pairwise(steps):
        (xa, ya), (xb, yb) = arch_point(a, HALF), arch_point(b, HALF)
        middle = (a + b) / 2
        inward = (-math.cos(middle), -math.sin(middle), 0.0)
        for z0, z1 in pairwise(cells):
            quad_out(made, [(xa, ya, z0), (xa, ya, z1), (xb, yb, z1), (xb, yb, z0)], [(z0, a * HALF), (z1, a * HALF), (z1, b * HALF), (z0, b * HALF)], inward, (0.8, 0.8, 0.79), 0.1)
    for s in (-1, 1):
        for z0, z1 in pairwise(cells):
            quad_out(made, [(s * HALF, SKIRT, z0), (s * HALF, SKIRT, z1), (s * HALF, SPRING, z1), (s * HALF, SPRING, z0)], [(z0, SKIRT), (z1, SKIRT), (z1, SPRING), (z0, SPRING)], (-s, 0, 0))


def voussoirs(made, z, way, rise, strong):
    rng = made.rng
    for k in range(VOUSSOIRS):
        a, b = math.pi * (1 - k / VOUSSOIRS), math.pi * (1 - (k + 1) / VOUSSOIRS)
        key = k == VOUSSOIRS // 2
        out_r = HALF + VOUSSOIR + (0.22 if key else rng.uniform(0.0, 0.05))
        near, far = (z - 0.04) * 1.0, z + rise * way + (0.1 * way if key else 0.0)
        low = [(*arch_point(t, HALF - 0.02), zz) for t, zz in ((a, far), (b, far), (b, near), (a, near))]
        high = [(*arch_point(t, out_r), zz) for t, zz in ((a, far), (b, far), (b, near), (a, near))]
        corners = [(x, y, zz) for x, y, zz in low] + [(x, y, zz) for x, y, zz in high]
        made.hexa(corners, tone_of(rng, 0.88, 0.05), BASE, rng.uniform(0, 8), 0.03)


def rib(made):
    z = 1.1
    for a, b in pairwise([math.pi * k / 10 for k in range(11)]):
        low = [(*arch_point(t, HALF - 0.26), zz) for t, zz in ((a, z + 0.3), (b, z + 0.3), (b, z - 0.3), (a, z - 0.3))]
        high = [(*arch_point(t, HALF + 0.01), zz) for t, zz in ((a, z + 0.3), (b, z + 0.3), (b, z - 0.3), (a, z - 0.3))]
        made.hexa(low + high, tone_of(made.rng, 0.9, 0.04), BASE, made.rng.uniform(0, 8), 0.025)


def bridge(made):
    cornice_low = BRIDGE
    spandrel(made, FAR, (0, 0, 1))
    spandrel(made, NEAR, (0, 0, -1))
    voussoirs(made, FAR, 1, 0.2, True)
    voussoirs(made, NEAR, -1, 0.14, False)
    stone_box(made, (-INNER, cornice_low, NEAR - CORNICE), (INNER, cornice_low + 0.34, FAR + CORNICE), 0.9, 0.04)
    deck = cornice_low + 0.34
    wall(made, (-INNER, FAR - 0.05), (INNER, FAR - 0.05), deck, BRIDGE_PARAPET, (0, 0, 1))
    wall(made, (-INNER, NEAR + 0.05), (INNER, NEAR + 0.05), deck, BRIDGE_PARAPET, (0, 0, -1))
    quad_out(made, [(-INNER, deck, NEAR), (INNER, deck, NEAR), (INNER, deck, FAR), (-INNER, deck, FAR)], [(0.0, 0.0), (4.2, 0.0), (4.2, 6.9), (0.0, 6.9)], (0, 1, 0), (0.78, 0.775, 0.76), 0.2)
    merlons(made, (-INNER + 0.35, FAR - 0.27), (INNER - 0.35, FAR - 0.27), (0, 0, 1), BRIDGE_PARAPET - 0.02, BRIDGE_PARAPET + 0.9, 3)
    rng = made.rng
    panel_low, panel_high, panel_half = 6.5, 7.55, 1.55
    for hand in (-1, 1):
        stone_box(made, (hand * panel_half - 0.09, panel_low, FAR), (hand * panel_half + 0.09, panel_high, FAR + 0.14), 0.9, 0.02)
    for y in (panel_low, panel_high - 0.18):
        stone_box(made, (-panel_half, y, FAR), (panel_half, y + 0.18, FAR + 0.14), 0.9, 0.02)
    centre = ((panel_low + panel_high) / 2)
    ring = [(0.4 * math.cos(math.tau * k / 16), centre + 0.4 * math.sin(math.tau * k / 16)) for k in range(16)]
    made.stone([tuple(p) for p in ring], lambda u, v, d: (u, v, FAR + d), tone_of(rng, 0.9, 0.04), rng.uniform(0, 8), bevel=0.05, proud=0.2, rough=0.006)
    inner = [(0.2 * math.cos(math.tau * k / 12), centre + 0.2 * math.sin(math.tau * k / 12)) for k in range(12)]
    made.stone([tuple(p) for p in inner], lambda u, v, d: (u, v, FAR + 0.2 + d), tone_of(rng, 0.84, 0.03), rng.uniform(0, 8), bevel=0.03, proud=0.1, rough=0.004)


def tympanum(made):
    rng = made.rng
    count = 12
    wide = 2 * (HALF + 0.03) / count
    for k in range(count):
        a = -(HALF + 0.03) + wide * k
        b = a + wide + 0.01
        inner = 0.0 if a < 0.0 < b else min(abs(a), abs(b))
        top = SPRING + math.sqrt(max(HALF * HALF - inner * inner, 0.0)) + 0.04
        tone = tuple(v * rng.uniform(0.9, 1.08) for v in oak(rng))
        made.box((a, SPRING - 0.2, LEAF_AT - 0.08 + (0.012 if k % 2 else 0.0)), (b, top, LEAF_AT + 0.08), tone, FRAME, rng.uniform(0, 8), 0.004)
    for radius in (0.75, 1.4):
        for a, b in pairwise([math.pi * k / 12 for k in range(13)]):
            (xa, ya), (xb, yb) = arch_point(a, radius), arch_point(b, radius)
            made.box((min(xa, xb) - 0.04, min(ya, yb) - 0.04, LEAF_AT + 0.07), (max(xa, xb) + 0.04, max(ya, yb) + 0.04, LEAF_AT + 0.12), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.008)
    made.box((-HALF - 0.03, SPRING - 0.2, LEAF_AT - 0.1), (HALF + 0.03, SPRING - 0.02, LEAF_AT + 0.12), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.012)


def gatehouse(name):
    made = Coursed(name)
    made.weather = True
    made.dirt = masonry_damp(SHAFT)
    made.hold = (7.6, 6.0)
    for s in (-1, 1):
        tower(made, s)
    vault(made)
    rib(made)
    bridge(made)
    tympanum(made)
    return made


def leaf_edge(x):
    return SPRING - 0.16


def leaf(name, hand):
    made = Coursed(name)
    rng = made.rng
    reach = HALF - LEAF_GAP
    wide = reach / PLANKS
    for k in range(PLANKS):
        a, b = sorted((hand * wide * k, hand * (wide * (k + 1) - 0.01)))
        high = leaf_edge(0.0)
        tone = tuple(v * rng.uniform(0.9, 1.08) for v in oak(rng))
        made.box((a, 0.02, -LEAF_THICK / 2), (b, high, LEAF_THICK / 2), tone, FRAME, rng.uniform(0, 8), 0.004)
    x0, x1 = sorted((0.0, hand * reach))
    made.box((x0, 0.0, -LEAF_THICK / 2 + 0.03), (x1, leaf_edge(0.0), LEAF_THICK / 2 - 0.03), oak(rng), FRAME, rng.uniform(0, 8), 0.004)
    if hand > 0:
        for face in (1, -1):
            z0, z1 = sorted((face * (LEAF_THICK / 2 + 0.005), face * (LEAF_THICK / 2 + 0.05)))
            made.box((-0.1, 0.0, z0), (0.05, SPRING - 0.2, z1), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.006)
    for y in BANDS:
        x0, x1 = sorted((hand * 0.03, hand * (reach - 0.02)))
        made.box((x0, y - 0.09, LEAF_THICK / 2 - 0.01), (x1, y + 0.09, LEAF_THICK / 2 + 0.045), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.01)
        made.box((x0, y - 0.09, -LEAF_THICK / 2 - 0.045), (x1, y + 0.09, -LEAF_THICK / 2 + 0.01), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.01)
    for x in (0.12, reach - 0.12):
        a, b = sorted((hand * (x - 0.05), hand * (x + 0.05)))
        high = leaf_edge(abs(x)) - 0.14
        made.box((a, 0.05, LEAF_THICK / 2 - 0.01), (b, high, LEAF_THICK / 2 + 0.04), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.01)
    for y in (0.3, 1.2, 2.35, 3.2):
        for x in (0.45, 0.9, 1.35, 1.8):
            if y > 3.0 and x > 1.2:
                continue
            at = hand * x
            made.box((at - 0.05, y - 0.05, LEAF_THICK / 2 + 0.03), (at + 0.05, y + 0.05, LEAF_THICK / 2 + 0.075), iron_tone(rng), OUTER, rng.uniform(0, 8), 0.01)
    return made


PARTS = {"south-gatehouse": gatehouse, "south-gate-leaf-left": lambda name: leaf(name, -1), "south-gate-leaf-right": lambda name: leaf(name, 1)}


if __name__ == "__main__":
    main(PARTS)
