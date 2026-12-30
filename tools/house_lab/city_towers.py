from __future__ import annotations

import math
from functools import partial
from itertools import pairwise

import numpy as np

from tools.house_lab.city_stone import JOINT, MORTAR, dressed, main, tone_of
from tools.house_lab.ring_parts import BASE, FRAME, OUTER, Part, iron_tone, oak

COURSED = 0.3
STONE, DARK = (0.84, 0.84, 0.835), (0.12, 0.115, 0.11)
HALF_WIDE, HALF_DEEP, HIGH = 15.4148, 11.96835, 17.5
FOOT_TOP, WALL_TOP, BREAST_TOP, MERLON_TOP, DECK = 1.8, 12.1, 13.1, 14.2, 12.45
FOOT_PLAN, LOW_PLAN, HIGH_PLAN, BREAST_PLAN = (11.36, 11.7, 1.5), (11.0, 11.2, 1.5), (10.55, 10.25, 1.5), (10.75, 10.45, 1.5)
SPRING, RADIUS, RING, JAMB, IMPOST, PIER = 5.68, 3.5, 1.12, 3.35, (5.45, 5.85), 4.8
FLOOR = 0.27
STUB_HALF, STUB_TOP, STUB_COPING = (3.55, 3.3), 6.9, 7.8
SLIT_AT, SLIT = 7.4, (0.17, 7.4, 9.3)
PATCH = (5.95, 4.75, 8.85, 6.9)
SLOT = (0.26, 10.3, 11.95)
LEDGES = (0.64, 6.24, 11.72, 12.12)
CUT, COPING, SIDE_FACES = 10.55, 0.2, 1.5


def weathered(at, tone, slot):
    if slot not in (BASE, COURSED) or max(tone) < 0.3:
        return tone
    x, y, z = at
    foot = 1.0 - 0.16 * math.exp(-max(y, 0.0) / 3.0)
    under = 1.0 - 0.12 * math.exp(-max(WALL_TOP - y, 0.0) / 1.2) if y <= WALL_TOP else 1.0
    patch = 1.0 + 0.05 * math.sin(0.55 * x + 1.7) * math.sin(0.5 * z + 0.35 * y + 0.4) + 0.025 * math.sin(1.9 * x - 1.1 * z + 0.8 * y)
    warm = 0.012 * math.sin(0.37 * x + 0.9 * y) * math.cos(0.43 * z)
    light = foot * under * patch
    return (tone[0] * light * (1 + warm), tone[1] * light, tone[2] * light * (1 - warm * 1.4))


class Coursed(Part):
    """A part some faces of which have their joints drawn by the scan's shader: their first coordinates are metres along the wall and up it."""

    def __init__(self, name):
        super().__init__(name)
        self.spot = (0.0, 0.0)
        self.weather = False

    def vertex(self, at, normal, tone, slot, seed, soil=0.0):
        index = super().vertex(at, normal, weathered(at, tone, slot) if self.weather else tone, slot, seed, soil)
        self.rows[index] = (*self.rows[index], *self.spot)
        return index

    def face(self, points, spots, tone=STONE, soil=0.0, normals=None):
        p = [np.asarray(q, float) for q in points]
        flat = np.cross(p[2] - p[0], p[3] - p[1])
        ids = []
        for i, (q, spot) in enumerate(zip(p, spots, strict=True)):
            self.spot = spot
            ids.append(self.vertex(q, flat if normals is None else normals[i], tone, COURSED, 0.0, soil))
        self.spot = (0.0, 0.0)
        self.fan(ids)

    def panel(self, put, u0, v0, u1, v1, cell=2.6):
        if u1 - u0 < 1e-6 or v1 - v0 < 1e-6:
            return
        high = max(1, math.ceil((v1 - v0) / cell))
        for i in range(high):
            a, b = v0 + (v1 - v0) * i / high, v0 + (v1 - v0) * (i + 1) / high
            self.face([put(u0, a, 0.0), put(u1, a, 0.0), put(u1, b, 0.0), put(u0, b, 0.0)], [(u0, a), (u1, a), (u1, b), (u0, b)])


def plan_at(y, low=LOW_PLAN, high=HIGH_PLAN, bottom=FOOT_TOP, top=WALL_TOP):
    share = min(1.0, max(0.0, (y - bottom) / (top - bottom)))
    return tuple(a + (b - a) * share for a, b in zip(low, high, strict=True))


def corners_of(plan):
    x, z, cut = plan
    return [np.array(p) for p in ((x, z - cut), (x - cut, z), (-x + cut, z), (-x, z - cut), (-x, -z + cut), (-x + cut, -z), (x - cut, -z), (x, -z + cut))]


def side_of(index, plan_of):
    """The face `index` of the eight-sided body whose plan at height v is `plan_of(v)`: put(u, v, d), u metres along it from its middle, and its half length at v."""
    def ends(v):
        spots = corners_of(plan_of(v))
        return spots[(index + 1) % 8], spots[index]

    def put(u, v, d):
        a, b = ends(v)
        along = (b - a) / np.linalg.norm(b - a)
        x, z = (a + b) / 2 + along * u + np.array((-along[1], along[0])) * d
        return float(x), v, float(z)

    def half(v):
        a, b = ends(v)
        return float(np.linalg.norm(b - a)) / 2
    return put, half


def block(made, put, u0, v0, u1, v1, near, far, slot=BASE, light=0.84, bevel=0.035, skip=(), spread=0.06, tone=None):
    """One solid stone (u0, v0, u1, v1) that stands from `near` to `far` out of the face."""
    tone, seed = tone or tone_of(made.rng, light, spread), made.rng.uniform(0.0, 8.0)
    made.hexa([put(u0, v0, far), put(u1, v0, far), put(u1, v0, near), put(u0, v0, near), put(u0, v1, far), put(u1, v1, far), put(u1, v1, near), put(u0, v1, near)], tone, slot, seed, bevel, skip=skip)


def lengths(rng, low, high, wide, loose=0.12):
    count = max(1, round((high - low) / wide))
    step = (high - low) / count
    cuts = [low + step * i for i in range(count + 1)]
    return pairwise([c if i in (0, count) else c + rng.uniform(-loose, loose) * step for i, c in enumerate(cuts)])


def recess(made, put, half, low, high, deep, centre=0.0):
    a, b = centre - half, centre + half
    ring = [(a, low), (b, low), (b, high), (a, high)]
    made.quad([put(u, v, -deep) for u, v in ring], DARK, BASE, 0.0)
    for (u0, v0), (u1, v1) in pairwise([*ring, ring[0]]):
        made.quad([put(u0, v0, 0.0), put(u1, v1, 0.0), put(u1, v1, -deep), put(u0, v0, -deep)], (0.5, 0.49, 0.47), BASE, 1.0)


def arch_y(x, radius):
    return SPRING + math.sqrt(max(0.0, radius * radius - x * x))


def gate_front(made, index, top_at=WALL_TOP):
    put, half = side_of(index, plan_at)
    rng, outer = made.rng, RADIUS + RING
    slit, sill, head = SLIT
    for way in (-1, 1):
        def panel(u0, v0, u1, v1, way=way):
            made.panel(put, *((u0, v0, u1, v1) if way > 0 else (-u1, v0, -u0, v1)))
        lean = lambda v: half(v) - half(WALL_TOP)
        top = half(WALL_TOP)
        rows = [FOOT_TOP, 4.4, sill, head, top_at]
        for v0, v1 in pairwise(rows):
            u0 = max(PIER if v1 <= IMPOST[1] else 0.0, outer)
            if v0 == sill:
                panel(u0, v0, SLIT_AT - slit, v1)
                panel(SLIT_AT + slit, v0, top, v1)
            else:
                panel(u0, v0, top, v1)
            ring = [(top, v0), (top + lean(v0), v0), (top + lean(v1), v1), (top, v1)]
            ring = ring if way > 0 else [(-u, v) for u, v in ring][::-1]
            made.face([put(u, v, 0.0) for u, v in ring], ring)
        spots = [outer * math.cos(math.pi / 2 * k / 10) for k in range(11)]
        for a, b in pairwise(spots):
            ring = [(b, arch_y(b, outer - 0.05)), (a, arch_y(a, outer - 0.05)), (a, top_at), (b, top_at)]
            ring = ring if way > 0 else [(-u, v) for u, v in ring][::-1]
            made.face([put(u, v, 0.0) for u, v in ring], ring)
        at = SLIT_AT * way
        recess(made, lambda u, v, d: put(u, v, d + 0.012), slit, sill, head, 0.5, at)
        for hand in (-1, 1):
            for low, high in pairwise((sill, (sill + head) / 2, head)):
                block(made, put, *sorted_box(at + hand * slit, low + 0.004, at + hand * (slit + 0.26), high - 0.004), -0.05, 0.1)
        block(made, put, at - 0.72, sill - 0.34, at + 0.72, sill, -0.05, 0.2)
        block(made, put, at - 0.62, head, at + 0.62, head + 0.4, -0.05, 0.16)
        repair(made, put, way)
        block(made, put, *sorted_box(way * (JAMB - 0.12), 0.0, way * (PIER + 0.15), 1.9), -0.3, 0.75, bevel=0.06)
        for low, high in pairwise((1.9, 3.15, 4.3, IMPOST[0])):
            block(made, put, *sorted_box(way * (JAMB - 0.05), low + 0.005, way * PIER, high - 0.005), -0.3, 0.3, bevel=0.03)
        block(made, put, *sorted_box(way * (JAMB - 0.12), IMPOST[0], way * (PIER + 0.15), IMPOST[1]), -0.3, 0.42, bevel=0.05)
        if top_at == WALL_TOP:
            near, far, low, high = LEDGES
            reach = HALF_DEEP - plan_at(high)[1]
            for a, b in pairwise((near, (near + far) / 2 + 0.2, far)):
                block(made, put, *sorted_box(way * a, low, way * b, high), -0.05, reach, bevel=0.04)
            for at_corbel, wide in ((4.24, 0.98), (1.12, 0.5)):
                tone, seed, foot = tone_of(rng), rng.uniform(0, 8), 10.05 if wide > 0.6 else 10.75
                u0, u1 = sorted((way * (at_corbel - wide / 2), way * (at_corbel + wide / 2)))
                deep = 0.28 if wide > 0.6 else 0.2
                made.hexa([put(u0, foot, deep), put(u1, foot, deep), put(u1, foot, -0.05), put(u0, foot, -0.05),
                           put(u0, low, reach - 0.3), put(u1, low, reach - 0.3), put(u1, low, -0.05), put(u0, low, -0.05)], tone, BASE, seed, 0.04, skip=("top",))
    count = 15
    for k in range(count):
        a, b = math.pi * (1 - k / count), math.pi * (1 - (k + 1) / count)
        key = k == count // 2
        far = outer + (0.18 if key else 0.0)
        ring = [(r * math.cos(t), SPRING + r * math.sin(t)) for r, t in ((RADIUS, a), (RADIUS, b), (far, b), (far, a))]
        heart = np.mean(ring, axis=0)
        made.quad([put(u, v, 0.06) for u, v in ring], MORTAR, BASE, 0.0)
        made.stone([tuple(heart + (np.array(p) - heart) * 0.988) for p in ring], put, tone_of(rng, 0.88, 0.06), rng.uniform(0, 8), bevel=0.045, proud=0.2 + (0.08 if key else rng.uniform(0.0, 0.03)), rough=0.008)
    if top_at == WALL_TOP:
        slot_window(made, put)
    footing(made, index, ((-half(FOOT_TOP), -PIER - 0.15), (PIER + 0.15, half(FOOT_TOP))))


def slot_window(made, put):
    wide, low, high = SLOT
    recess(made, lambda u, v, d: put(u, v, d + 0.012), wide, low, high, 0.7)
    for hand in (-1, 1):
        block(made, put, *sorted_box(hand * wide, low, hand * (wide + 0.3), high), -0.05, 0.12)
    for u in (-0.11, 0.11):
        block(made, put, u - 0.035, low + 0.05, u + 0.035, high, -0.42, -0.35, OUTER, tone=iron_tone(made.rng), bevel=0.008)
    for v in (10.7, 11.15, 11.6):
        block(made, put, -wide, v, wide, v + 0.07, -0.35, -0.31, OUTER, tone=iron_tone(made.rng), bevel=0.008)


def repair(made, put, way):
    """A breach walled up with smaller stone."""
    rng, (x0, y0, x1, y1) = made.rng, PATCH
    left, right = sorted((way * x0, way * x1))
    made.quad([put(u, v, 0.012) for u, v in ((left, y0), (right, y0), (right, y1), (left, y1))], MORTAR, BASE, 0.0)
    for v0, v1 in lengths(rng, y0, y1, 0.42, 0.1):
        for u0, u1 in lengths(rng, x0, x1, 0.72, 0.25):
            a, b = sorted((way * u0, way * u1))
            dressed(made, (a, v0, b, v1), lambda u, v, d: put(u, v, d + 0.01), tone_of(rng, 0.9, 0.1), rng.uniform(0, 8), rng.uniform(0.05, 0.09), edge=0.035)


def sorted_box(u0, v0, u1, v1):
    return min(u0, u1), v0, max(u0, u1), v1


def footing(made, index, spans):
    low, foot_half = side_of(index, lambda v: FOOT_PLAN)
    upper, upper_half = side_of(index, lambda v: LOW_PLAN)
    held = lambda u: max(-upper_half(FOOT_TOP), min(upper_half(FOOT_TOP), u))
    grow = foot_half(0.0) - side_of(index, plan_at)[1](FOOT_TOP)
    for a, b in spans:
        a, b = (a - grow if a < 0 and a == min(s[0] for s in spans) else a), (b + grow if b > 0 and b == max(s[1] for s in spans) else b)
        made.quad([low(a, 0.0, -0.05), low(b, 0.0, -0.05), low(b, FOOT_TOP - 0.3, -0.05), low(a, FOOT_TOP - 0.3, -0.05)], MORTAR, BASE, 0.0, soil=0.2)
        for u0, u1 in lengths(made.rng, a, b, 2.3):
            dressed(made, (u0, 0.0, u1, FOOT_TOP - 0.3), lambda u, v, d: low(u, v, d - 0.05), tone_of(made.rng), made.rng.uniform(0, 8), 0.05, edge=0.05)
            made.face([low(u0, FOOT_TOP - 0.3, -0.03), low(u1, FOOT_TOP - 0.3, -0.03), upper(held(u1), FOOT_TOP + 0.05, 0.02), upper(held(u0), FOOT_TOP + 0.05, 0.02)], [(0.3, 0.1), (0.4, 0.1), (0.4, 0.2), (0.3, 0.2)], tone_of(made.rng, 0.9), 0.1)


def breastwork(made, index):
    put, half = side_of(index, lambda v: BREAST_PLAN)
    inner, _ = side_of(index, lambda v: tuple(a - b for a, b in zip(BREAST_PLAN, (0.95, 0.95, 0.4), strict=True)))
    h = half(BREAST_TOP)
    short = side_of(index, lambda v: tuple(a - b for a, b in zip(BREAST_PLAN, (0.95, 0.95, 0.4), strict=True)))[1](BREAST_TOP)
    under, under_half = side_of(index, plan_at)
    e = under_half(WALL_TOP)
    made.quad([put(-h, WALL_TOP, -0.03), under(-e, WALL_TOP, 0.0), under(e, WALL_TOP, 0.0), put(h, WALL_TOP, -0.03)], (0.5, 0.49, 0.47), BASE, 0.0)
    made.quad([put(-h, WALL_TOP, -0.03), put(h, WALL_TOP, -0.03), put(h, BREAST_TOP, -0.03), put(-h, BREAST_TOP, -0.03)], MORTAR, BASE, 0.0)
    for u0, u1 in lengths(made.rng, -h, h, 1.9):
        dressed(made, (u0, WALL_TOP, u1, BREAST_TOP), lambda u, v, d: put(u, v, d - 0.03), tone_of(made.rng), made.rng.uniform(0, 8), 0.03, edge=0.035)
        s0, s1 = u0 * short / h, u1 * short / h
        made.quad([put(u0, BREAST_TOP, -0.03), put(u1, BREAST_TOP, -0.03), inner(s1, BREAST_TOP, 0.0), inner(s0, BREAST_TOP, 0.0)], tone_of(made.rng, 0.9), BASE, made.rng.uniform(0, 8))
    made.face([inner(short, DECK, 0.0), inner(-short, DECK, 0.0), inner(-short, BREAST_TOP, 0.0), inner(short, BREAST_TOP, 0.0)], [(-short, 0.0), (short, 0.0), (short, BREAST_TOP - DECK), (-short, BREAST_TOP - DECK)])
    middles = {0: (0.0,), 1: (-7.04, -3.42, 0.0, 3.42, 7.04), 3: (-5.25, -1.88, 1.88, 5.25)}[1 if index % 4 == 1 else 3 if index % 4 == 3 else 0]
    for at in middles:
        wide = 0.87 if index % 2 else 1.12
        block(made, put, at - wide, BREAST_TOP - 0.1, at + wide, MERLON_TOP - made.rng.uniform(0.0, 0.05), -0.93 if index % 2 else -0.8, -0.02, bevel=0.075, skip=("under",))


def deep(y):
    return plan_at(y)[1] + 0.05


def inner_end(y):
    return plan_at(y)[1] - SIDE_FACES


def turned_to(made, ring, spots, way, tone=STONE, soil=0.0):
    if ring_faces(ring, way) < 0:
        ring, spots = ring[::-1], spots[::-1]
    made.face(ring, spots, tone, soil)


def jambs(made, near, far, lifts, x=JAMB):
    for way in (-1, 1):
        for low, high in pairwise(lifts):
            ring = [(way * x, low, near(low)), (way * x, low, far(low)), (way * x, high, far(high)), (way * x, high, near(high))]
            turned_to(made, ring, [(p[2], p[1]) for p in ring], (-way, 0, 0))


def ledges(made, near, far):
    made.quad([(-RADIUS, SPRING, far(SPRING)), (-JAMB, SPRING, far(SPRING)), (-JAMB, SPRING, near(SPRING)), (-RADIUS, SPRING, near(SPRING))], STONE, BASE, 0.0)
    made.quad([(JAMB, SPRING, far(SPRING)), (RADIUS, SPRING, far(SPRING)), (RADIUS, SPRING, near(SPRING)), (JAMB, SPRING, near(SPRING))], STONE, BASE, 0.0)


def vault_turns():
    return [math.pi * k / 20 for k in range(21)]


def vault(made, near, far):
    for a, b in pairwise(vault_turns()):
        pa, pb = ((RADIUS * math.cos(t), SPRING + RADIUS * math.sin(t)) for t in (a, b))
        ring = [(*pa, far(pa[1])), (*pa, near(pa[1])), (*pb, near(pb[1])), (*pb, far(pb[1]))]
        spots = [(ring[0][2], a * RADIUS), (ring[1][2], a * RADIUS), (ring[2][2], b * RADIUS), (ring[3][2], b * RADIUS)]
        ways = [np.array((-math.cos(t), -math.sin(t), 0.0)) for t in (a, a, b, b)]
        if ring_faces(ring, ways[0]) < 0:
            ring, spots, ways = ring[::-1], spots[::-1], ways[::-1]
        made.face(ring, spots, (0.8, 0.8, 0.79), 0.1, ways)


def floor(made):
    z = FOOT_PLAN[1] - 0.1
    made.face([(-JAMB, FLOOR, z), (JAMB, FLOOR, z), (JAMB, FLOOR, -z), (-JAMB, FLOOR, -z)], [(-JAMB * 0.7, z * 0.7), (JAMB * 0.7, z * 0.7), (JAMB * 0.7, -z * 0.7), (-JAMB * 0.7, -z * 0.7)], (0.72, 0.71, 0.69), 0.3)
    for way in (-1, 1):
        ring = [(-JAMB * way, 0.0, z * way), (JAMB * way, 0.0, z * way), (JAMB * way, FLOOR, z * way), (-JAMB * way, FLOOR, z * way)]
        made.quad(ring, (0.7, 0.69, 0.67), BASE, 0.0, soil=0.4)


def passage(made):
    near, far = lambda y: -deep(y), deep
    jambs(made, near, far, (0.0, 2.7, SPRING))
    ledges(made, near, far)
    vault(made, lambda y: -(deep(y) + 0.05), lambda y: deep(y) + 0.05)
    floor(made)


def ring_faces(ring, way):
    p = [np.asarray(q, float) for q in ring]
    return float(np.cross(p[1] - p[0], p[2] - p[0]) @ np.asarray(way, float))


def stub(made, way):
    low, high = STUB_HALF
    lean = lambda y: low + (high - low) * y / STUB_TOP
    near, far = 10.4, HALF_WIDE - 0.02
    for hand in (-1, 1):
        put = lambda u, v, d, hand=hand: (u, v, (lean(v) + d) * hand)
        ends = (near * way, far * way) if way > 0 else (far * way, near * way)
        for v0, v1 in pairwise((0.0, 2.3, 4.6, STUB_TOP)):
            ring = [(ends[0], v0), (ends[1], v0), (ends[1], v1), (ends[0], v1)]
            ring = ring if hand > 0 else ring[::-1]
            made.face([put(u, v, 0.0) for u, v in ring], ring)
    for v0, v1 in pairwise((0.0, 2.3, 4.6, STUB_TOP)):
        ring = [(far * way, v0, lean(v0) * way), (far * way, v0, -lean(v0) * way), (far * way, v1, -lean(v1) * way), (far * way, v1, lean(v1) * way)]
        made.face(ring, [(p[2], p[1]) for p in ring])
    over = high + 0.12
    for a, b in pairwise((near, 12.3, 13.9, HALF_WIDE)):
        for z0, z1 in pairwise((-over, -1.1, 1.1, over)):
            x0, x1 = sorted((way * a, way * b))
            made.box((x0 + JOINT, STUB_TOP, z0 + JOINT), (x1 - (0.0 if b == HALF_WIDE and way > 0 else JOINT), STUB_COPING - made.rng.uniform(0.0, 0.03), z1 - JOINT), tone_of(made.rng, 0.9), BASE, made.rng.uniform(0, 8), 0.05)


def hut(made):
    rng = made.rng
    a, b, c, d = (np.array(p) for p in ((7.15, 0.35), (9.2, 2.95), (6.1, 5.45), (4.05, 2.85)))
    at = lambda p, y: (float(p[0]), y, float(p[1]))
    grey = lambda: tuple(v * 1.15 for v in oak(rng))
    for p in (a, b, c, d):
        made.beam(at(p, DECK), at(p, 15.75), (1, 0, 0), (0, 0, 1), 0.13, 0.13, grey(), FRAME, rng.uniform(0, 8), 2, 0.02, 0.008)
    for p, q in ((a, b), (b, c), (c, d), (d, a)):
        along = np.array((q[0] - p[0], 0.0, q[1] - p[1])) / np.linalg.norm(q - p)
        across = np.cross(along, (0, 1, 0))
        for y, high in ((DECK + 0.12, 0.11), (14.2, 0.1), (15.7, 0.12)):
            made.beam(at(p, y), at(q, y), across, (0, 1, 0), 0.09, high, grey(), FRAME, rng.uniform(0, 8), 2, 0.018, 0.006)
        count = 7
        for k in range(count):
            m = p + (q - p) * (k + 0.5) / count
            if (p is c) and k in (2, 3, 4):
                continue
            made.beam(at(m, DECK + 0.1), at(m, 14.16), along, across, np.linalg.norm(q - p) / count / 2 - 0.008, 0.03, grey(), FRAME, rng.uniform(0, 8), 1, 0.006, 0.0)
    long, wide = (c - b) / np.linalg.norm(c - b), (a - b) / np.linalg.norm(a - b)
    middle = (a + b + c + d) / 4
    half, reach, eave, ridge = np.linalg.norm(c - b) / 2 + 0.45, np.linalg.norm(a - b) / 2 + 0.45, 15.62, HIGH - 0.06
    up = lambda p, y: np.array((p[0], y, p[1]))
    for hand in (-1, 1):
        rows = 5
        for k in range(rows):
            low, high = k / rows, min(1.0, (k + 1.18) / rows)
            start, stop = (middle + wide * hand * reach * (1 - s) for s in (low, high))
            y0, y1 = eave + (ridge - eave) * low + 0.03, eave + (ridge - eave) * high
            centre0, centre1 = (start + stop) / 2 - long * half, (start + stop) / 2 + long * half
            slope = up(stop, y1) - up(start, y0)
            normal = np.cross(slope, np.array((long[0], 0.0, long[1])))
            normal *= 1.0 if normal[1] > 0 else -1.0
            made.beam(up(centre0, (y0 + y1) / 2), up(centre1, (y0 + y1) / 2), slope / np.linalg.norm(slope), normal / np.linalg.norm(normal), np.linalg.norm(slope) / 2, 0.028, tuple(v * 0.72 for v in oak(rng)), FRAME, rng.uniform(0, 8), 2, 0.01, 0.004)
    made.beam(up(middle - long * (half + 0.04), HIGH - 0.09), up(middle + long * (half + 0.04), HIGH - 0.09), (wide[0], 0.0, wide[1]), (0, 1, 0), 0.11, 0.09, grey(), FRAME, 1.0, 1, 0.02, 0.0)
    for end in (-1, 1):
        p = middle + long * end * (half - 0.45)
        corners = [up(p - wide * (reach - 0.5), 15.8), up(p + wide * (reach - 0.5), 15.8), up(p, ridge - 0.15)]
        for ring, way in ((corners, 1), (corners, -1)):
            made.quad(ring[::way], tuple(v * 0.8 for v in oak(rng)), FRAME, 2.0)


def masonry_damp(top):
    return lambda p: max(0.1, 0.8 * math.exp(-max(p[1], 0.0) / 1.1), 0.4 * math.exp(-abs(top - p[1]) / 0.6))


def tower_stone(name):
    made = Coursed(name)
    made.weather = True
    made.dirt = masonry_damp(WALL_TOP)
    made.hold = (HALF_WIDE, HALF_DEEP)
    return made


def plain_face(made, index, top):
    put, half = side_of(index, plan_at)
    for v0, v1 in pairwise(np.linspace(FOOT_TOP, top, 5)):
        a, b = half(v0), half(v1)
        made.face([put(-a, v0, 0.0), put(a, v0, 0.0), put(b, v1, 0.0), put(-b, v1, 0.0)], [(-a, v0), (a, v0), (b, v1), (-b, v1)])
    footing(made, index, ((-half(FOOT_TOP), half(FOOT_TOP)),))


def cross_wall(made, along, side, facing):
    way = (0, 0, facing)
    for low, high in pairwise((0.0, FOOT_TOP, SPRING, CUT)):
        inner = JAMB if high <= SPRING else RADIUS
        ring = [(side * inner, low, along * inner_end(low)), (side * plan_at(low)[0], low, along * inner_end(low)),
                (side * plan_at(high)[0], high, along * inner_end(high)), (side * inner, high, along * inner_end(high))]
        turned_to(made, ring, [(p[0], p[1]) for p in ring], way)


def arch_wall(made, along, facing):
    spots = [RADIUS * math.cos(t) for t in vault_turns()]
    for a, b in pairwise(spots):
        ring = [(x, y, along * inner_end(y)) for x, y in ((a, arch_y(a, RADIUS)), (b, arch_y(b, RADIUS)), (b, CUT), (a, CUT))]
        turned_to(made, ring, [(p[0], p[1]) for p in ring], (0, 0, facing))


def coping(made, corners):
    (x0, z0), (x1, z1), (x2, z2), (x3, z3) = corners
    low, high = CUT, CUT + COPING - made.rng.uniform(0.0, 0.03)
    made.hexa([(x0, low, z0), (x1, low, z1), (x2, low, z2), (x3, low, z3),
               (x0, high, z0), (x1, high, z1), (x2, high, z2), (x3, high, z3)], tone_of(made.rng, 0.9), BASE, made.rng.uniform(0, 8), 0.05, skip=("under",))


def gate_end(name, along):
    made = tower_stone(name)
    front_face = 1 if along > 0 else 5
    gate_front(made, front_face, CUT)
    for index in (front_face - 1, front_face + 1):
        plain_face(made, index, CUT)
    near, far = (inner_end, deep) if along > 0 else (lambda y: -deep(y), lambda y: -inner_end(y))
    jambs(made, near, far, (0.0, 2.7, SPRING))
    ledges(made, near, far)
    vault(made, near if along > 0 else lambda y: -(deep(y) + 0.05), far if along < 0 else lambda y: deep(y) + 0.05)
    for side in (-1, 1):
        cross_wall(made, along, side, -along)
    arch_wall(made, along, -along)
    x, z, cut = plan_at(CUT)
    zi = z - cut
    made.quad([(x3, CUT, z3 * along) for x3, z3 in ((-x, zi), (x, zi), (x - cut, z), (-x + cut, z))][::-int(along)], MORTAR, BASE, 0.0)
    over, flat = 0.1, x - cut
    far_at = lambda u: z + over - max(0.0, abs(u) - flat)
    for a, b in [(-x - over, -flat), *lengths(made.rng, -flat, flat, 4.6), (flat, x + over)]:
        a, b = a + JOINT, b - JOINT
        ring = [(a, far_at(a)), (b, far_at(b)), (b, zi), (a, zi)]
        coping(made, ring if along > 0 else [(u, -v) for u, v in ring][::-1])
    return made


def gate_side(name, side):
    made = tower_stone(name)
    plain_face(made, 7 if side > 0 else 3, CUT)
    near, far = lambda y: -inner_end(y), inner_end
    for low, high, x in ((0.0, SPRING, JAMB), (SPRING, CUT, RADIUS)):
        for a, b in pairwise((low, 2.7, high) if x == JAMB else (low, high)):
            ring = [(side * x, a, near(a)), (side * x, a, far(a)), (side * x, b, far(b)), (side * x, b, near(b))]
            turned_to(made, ring, [(p[2], p[1]) for p in ring], (-side, 0, 0))
    ring = [(side * a, SPRING, z) for a, z in ((JAMB, far(SPRING)), (RADIUS, far(SPRING)), (RADIUS, near(SPRING)), (JAMB, near(SPRING)))]
    turned_to(made, ring, [(p[0], p[2]) for p in ring], (0, 1, 0))
    for along in (-1, 1):
        cross_wall(made, along, side, along)
    x, z, cut = plan_at(CUT)
    zi = z - cut
    ring = [(side * a, CUT, b) for a, b in ((RADIUS, -zi), (x, -zi), (x, zi), (RADIUS, zi))]
    made.quad(ring if ring_faces(ring, (0, 1, 0)) > 0 else ring[::-1], MORTAR, BASE, 0.0)
    for a, b in lengths(made.rng, RADIUS, x + 0.1, 3.9):
        x0, x1 = sorted((side * a, side * b))
        for c, d in lengths(made.rng, -zi, zi, 3.9):
            coping(made, [(x0 + JOINT, d - JOINT), (x1 - JOINT, d - JOINT), (x1 - JOINT, c + JOINT), (x0 + JOINT, c + JOINT)])
    stub(made, side)
    return made


def gate_floor(name):
    made = tower_stone(name)
    floor(made)
    return made


def gate_tower(name):
    made = tower_stone(name)
    for index in (1, 5):
        gate_front(made, index)
    for index in (0, 2, 3, 4, 6, 7):
        plain_face(made, index, WALL_TOP)
    for index in range(8):
        breastwork(made, index)
    x, z = BREAST_PLAN[0] - 0.9, BREAST_PLAN[1] - 0.9
    made.face([(-x, DECK, z), (x, DECK, z), (x, DECK, -z), (-x, DECK, -z)], [(-x * 0.7, z * 0.7), (x * 0.7, z * 0.7), (x * 0.7, -z * 0.7), (-x * 0.7, -z * 0.7)], (0.78, 0.775, 0.76), 0.2)
    passage(made)
    for way in (-1, 1):
        stub(made, way)
    hut(made)
    return made


ROUND_WIDE, ROUND_DEEP, ROUND_HIGH = 4.9561, 3.413, 9.0
SHAFT, FLARE, CROWN = 3.12, 3.40, 3.36
ROUND_TOP, ROUND_BREAST, ROUND_MERLON, ROUND_DECK = 6.35, 7.3, 7.92, 6.62
SIDES = 28


def corner_tower(name):
    made = Coursed(name)
    made.dirt = masonry_damp(ROUND_TOP)
    made.hold = (ROUND_WIDE, ROUND_DEEP)
    rng = made.rng
    way = lambda turn: np.array((math.sin(turn), 0.0, math.cos(turn)))
    spot = lambda turn, out, y: way(turn) * out + np.array((0.0, y, 0.0))

    def drum(low, high, near, far, inward=False, tone=STONE, slope=0.0, sides=SIDES, centre=(0.0, 0.0), radius=None):
        middle = np.array((centre[0], 0.0, centre[1]))
        for k in range(sides):
            a, b = math.tau * k / sides, math.tau * (k + 1) / sides
            ring = [(a, near, low), (b, near, low), (b, far, high), (a, far, high)]
            ring = ring[::-1] if inward else ring
            sign = -1.0 if inward else 1.0
            made.face([spot(*p) + middle for p in ring], [(t * (radius or SHAFT), y) for t, _, y in ring], tone, 0.0, [way(t) * sign + np.array((0.0, slope, 0.0)) for t, _, _ in ring])

    drum(0.0, 0.7, FLARE, FLARE - 0.08)
    drum(0.7, 0.86, FLARE - 0.08, SHAFT, slope=0.9)
    for low, high in pairwise((0.86, 2.7, 4.5, ROUND_TOP)):
        drum(low, high, SHAFT, SHAFT)
    drum(ROUND_TOP, ROUND_TOP + 0.13, SHAFT, CROWN, slope=-0.9)
    count = 14
    for k in range(count):
        a, b = math.tau * k / count, math.tau * (k + 1) / count
        tone, seed, slack = tone_of(rng), rng.uniform(0, 8), JOINT / CROWN
        for a0, b0 in pairwise((a + slack, (a + b) / 2, b - slack)):
            low, high = ROUND_TOP + 0.12, ROUND_BREAST - 0.03
            made.quad([spot(a0, CROWN, low), spot(b0, CROWN, low), spot(b0, CROWN, high), spot(a0, CROWN, high)], tone, BASE, seed, [way(t) for t in (a0, b0, b0, a0)])
            made.quad([spot(a0, CROWN, high), spot(b0, CROWN, high), spot(b0, CROWN - 0.03, ROUND_BREAST), spot(a0, CROWN - 0.03, ROUND_BREAST)], tone, BASE, seed, [way(t) + np.array((0, 1.0, 0)) for t in (a0, b0, b0, a0)])
            made.quad([spot(a0, CROWN - 0.03, ROUND_BREAST), spot(b0, CROWN - 0.03, ROUND_BREAST), spot(b0, CROWN - 0.5, ROUND_BREAST), spot(a0, CROWN - 0.5, ROUND_BREAST)], tone, BASE, seed)
    drum(ROUND_TOP + 0.1, ROUND_BREAST - 0.05, CROWN - 0.025, CROWN - 0.025, tone=(0.45, 0.44, 0.42))
    drum(ROUND_DECK, ROUND_BREAST, CROWN - 0.5, CROWN - 0.5, inward=True)
    for k in range(SIDES // 2):
        a = [math.tau * (2 * k + i) / SIDES for i in range(3)]
        points = [np.array((0.0, ROUND_DECK, 0.0)), *(spot(t, CROWN - 0.48, ROUND_DECK) for t in a)]
        made.face(points, [(p[0] * 0.8, p[2] * 0.8) for p in points], (0.78, 0.775, 0.76), 0.2)
    for k in range(10):
        turn, half = math.tau * (k + 0.5) / 10, 0.52
        side = np.cross((0.0, 1.0, 0.0), way(turn))
        put = lambda u, v, d, turn=turn, side=side: tuple(way(turn) * (CROWN - 0.05 + d) + side * u + np.array((0.0, v, 0.0)))
        block(made, put, -half, ROUND_BREAST - 0.08, half, ROUND_MERLON - rng.uniform(0.0, 0.03), -0.42, 0.0, bevel=0.05, skip=("under",))
    for turn in (0.0, math.pi / 4, 3 * math.pi / 4, math.pi, 5 * math.pi / 4, 7 * math.pi / 4):
        side = np.cross((0.0, 1.0, 0.0), way(turn))
        put = lambda u, v, d, turn=turn, side=side: tuple(way(turn) * (SHAFT + 0.03 + d) + side * u + np.array((0.0, v, 0.0)))
        made.quad([put(-0.12, 3.5, 0.0), put(0.12, 3.5, 0.0), put(0.12, 4.75, 0.0), put(-0.12, 4.75, 0.0)], DARK, BASE, 0.0)
        for hand in (-1, 1):
            block(made, put, *sorted_box(hand * 0.12, 3.5, hand * 0.33, 4.75), -0.25, 0.09, bevel=0.02)
        block(made, put, -0.42, 3.28, 0.42, 3.5, -0.25, 0.14, bevel=0.025)
        block(made, put, -0.42, 4.75, 0.42, 5.02, -0.25, 0.12, bevel=0.025)
    for hand in (-1, 1):
        put = {1: lambda u, v, d: (u, v, 0.55 + d), -1: lambda u, v, d: (-u, v, -1.85 - d)}
        for face in (1, -1):
            u0, u1 = sorted((hand * face * 2.5, hand * face * (ROUND_WIDE - 0.02)))
            made.panel(put[face], u0, 0.0, u1, 5.1)
        x = hand * (ROUND_WIDE - 0.02)
        ring = [(x, 0.0, 0.55 if hand > 0 else -1.85), (x, 0.0, -1.85 if hand > 0 else 0.55), (x, 5.1, -1.85 if hand > 0 else 0.55), (x, 5.1, 0.55 if hand > 0 else -1.85)]
        made.face(ring, [(-p[2], p[1]) for p in ring])
        x0, x1 = sorted((hand * 2.6, hand * ROUND_WIDE))
        for z0, z1 in pairwise((-1.93, -0.7, 0.63)):
            made.box((x0, 5.1, z0 + JOINT), (x1, 5.5 - rng.uniform(0, 0.02), z1 - JOINT), tone_of(rng, 0.9), BASE, rng.uniform(0, 8), 0.035)
    centre = (-1.75, 0.6)
    drum(ROUND_DECK, 8.05, 1.12, 1.12, sides=14, centre=centre, radius=1.12)
    x, z = centre
    turn = math.atan2(1.0, -0.6)
    side = np.cross((0.0, 1.0, 0.0), way(turn))
    put = lambda u, v, d: tuple(way(turn) * (1.13 + d) + side * u + np.array((x, v, z)))
    made.quad([put(-0.32, ROUND_DECK, 0.0), put(0.32, ROUND_DECK, 0.0), put(0.32, 7.75, 0.0), put(-0.32, 7.75, 0.0)], DARK, BASE, 0.0)
    for hand in (-1, 1):
        block(made, put, *sorted_box(hand * 0.32, ROUND_DECK, hand * 0.48, 7.75), -0.2, 0.06, bevel=0.015)
    block(made, put, -0.52, 7.75, 0.52, 7.95, -0.2, 0.08, bevel=0.02)
    tip = np.array((x, ROUND_HIGH, z))
    for low, high in pairwise((0.0, 0.36, 0.7, 1.0)):
        for k in range(14):
            a, b = math.tau * k / 14, math.tau * (k + 1) / 14
            radii = [1.42 * (1 - low) + 0.02, 1.42 * (1 - high)]
            tone = tuple(v * 0.7 for v in oak(rng))
            ring = [(a, radii[0], low), (b, radii[0], low), (b, radii[1], high), (a, radii[1], high)]
            points = [tip + way(t) * r - np.array((0.0, (1 - s) * 1.02, 0.0)) for t, r, s in ring]
            points = points[:3] if high == 1.0 else points
            made.quad(points, tone, FRAME, rng.uniform(0, 8), [way(t) * 0.6 + np.array((0.0, 0.8, 0.0)) for t, _, _ in ring][:len(points)])
    for k in range(14):
        a, b = math.tau * k / 14, math.tau * (k + 1) / 14
        base = tip - np.array((0.0, 1.02, 0.0))
        made.quad([base + way(b) * 1.44, base + way(a) * 1.44, base + way(a) * 1.0, base + way(b) * 1.0], (0.35, 0.33, 0.3), FRAME, 0.0)
    return made


OPEN_PARTS = {
    "gate-tower-front": partial(gate_end, along=1),
    "gate-tower-back": partial(gate_end, along=-1),
    "gate-tower-right": partial(gate_side, side=1),
    "gate-tower-left": partial(gate_side, side=-1),
    "gate-tower-floor": gate_floor,
}
PARTS = {"gate-tower": gate_tower, **OPEN_PARTS, "corner-tower": corner_tower}


if __name__ == "__main__":
    main(PARTS)
