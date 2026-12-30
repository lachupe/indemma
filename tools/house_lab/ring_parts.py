from __future__ import annotations

import argparse
import json
import math
import os
import random
import struct
from itertools import pairwise

import numpy as np

from tools.house_lab import gate_tower

BASE, OUTER, FRAME, TURNED = 0.0, 1.0, -1.0, 2.0
WALL_LONG, WALL_HIGH, WALL_HALF = 4.0, 6.0, 0.62
COPING, STANDS_OUT = 0.34, 0.08
ARCH_HALF, GATE_HALF, SPRING, RISE, ARCH_HIGH, ARCH_DEEP = 4.25, 2.2, 3.7, 0.85, 7.1, 0.95
VOUSSOIRS, VOUSSOIR = 13, 0.62
PALISADE_LONG, PALISADE_HIGH, PALISADE_HALF = 7.9305, 5.0, 0.483
STAKES, PLINTH = 15, 0.92
APRON_DEEP, APRON_SUNK = 2.6, 0.2
FRAME_HALF, FRAME_HIGH, FRAME_OPEN, FRAME_CLEAR = 3.4, 5.39, 2.8, 4.92
LEAF_LEFT, LEAF_RIGHT, LEAF_HIGH = -1.33, 1.36, 4.89
RAILS = (1.62, 3.72)


def unit(way):
    way = np.asarray(way, float)
    return way / max(float(np.linalg.norm(way)), 1e-9)


def turn_of(a, b, c):
    return float((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]))


def heart_of(ring):
    """A point from which every edge of the outline `ring` is seen from inside: its middle, or for a bent stone the best of the points between its corners."""
    around = [(a, ring[(i + 1) % len(ring)]) for i, a in enumerate(ring)]
    sees = lambda p: min(turn_of(a, b, p) for a, b in around)
    middle = ring.mean(0)
    return middle if sees(middle) > 0.0 else max([(a + b) / 2 for a in ring for b in ring], key=sees)


def worn_ring(ring, wear, heart):
    """The outline `ring` with each corner moved in by its `wear`, less where the stone is too narrow for it: every edge still turns the way it did."""
    wear, count = [np.array(w) for w in wear], len(ring)
    for _ in range(12):
        inner = [p + w for p, w in zip(ring, wear, strict=True)]
        crossed = set()
        for i in range(count):
            k = (i + 1) % count
            if min(turn_of(ring[i], ring[k], inner[k]), turn_of(ring[i], inner[k], inner[i]), turn_of(inner[i], inner[k], heart)) <= 0.0:
                crossed |= {i, k}
        if not crossed:
            break
        for i in crossed:
            wear[i] *= 0.6
    return inner


class Part:
    def __init__(self, name):
        self.name, self.rng = name, random.Random(name)
        self.rows, self.faces = [], []
        self.dirt = lambda p: 0.0
        self.hold = (1e6, 1e6)

    def vertex(self, at, normal, tone, slot, seed, soil=0.0):
        wet = min(1.0, max(0.0, self.dirt(at) + soil))
        at = (min(self.hold[0], max(-self.hold[0], at[0])), at[1], min(self.hold[1], max(-self.hold[1], at[2])))
        self.rows.append((*at, *unit(normal), *(min(1.0, max(0.0, c)) for c in tone), 1.0 - wet, slot, seed))
        return len(self.rows) - 1

    def fan(self, ids):
        self.faces += [(ids[0], b, c) for b, c in pairwise(ids[1:])]

    def quad(self, points, tone, slot, seed, normals=None, soil=0.0):
        p = [np.asarray(q, float) for q in points]
        flat = np.cross(p[1] - p[0], p[2] - p[0]) + np.cross(p[2] - p[0], p[-1] - p[0])
        self.fan([self.vertex(q, flat if normals is None else normals[i], tone, slot, seed, soil) for i, q in enumerate(p)])

    def stone(self, ring, put, tone, seed, bevel=0.045, proud=STANDS_OUT, slot=BASE, rough=0.012):
        """A dressed stone over the outline `ring` [(u, v)], counter-clockwise as `put(u, v, d)` shows it: an uneven face `proud` of the wall, its edges worn round."""
        rng = self.rng
        flat = np.array(ring, float)
        heart = heart_of(flat)
        lean = (rng.uniform(-1, 1) * rough, rng.uniform(-1, 1) * rough)
        face = proud + rng.uniform(-0.55, 0.35) * rough * 2
        chip = rng.randrange(len(ring)) if rng.random() < 0.3 else -1
        normal = unit(np.array(put(0, 0, 1.0), float) - np.array(put(0, 0, 0.0), float))
        near, wear, depths, sides = [], [], [], []
        for i, p in enumerate(flat):
            a, b = unit(flat[i - 1] - p), unit(flat[(i + 1) % len(flat)] - p)
            into = a + b
            straight = np.linalg.norm(into) < 0.25
            into = np.array((-b[1], b[0])) if straight else into
            worn = bevel * rng.uniform(0.6, 1.35) * (2.4 if i == chip else 1.0)
            wear.append(into * worn)
            depth = face + lean[0] * (p[0] - heart[0]) + lean[1] * (p[1] - heart[1]) + rng.uniform(-0.4, 0.4) * rough - (0.03 if i == chip else 0.0)
            side = unit(np.array(put(*(p - into), 0.0), float) - np.array(put(*p, 0.0), float))
            depths.append(max(depth, 0.014))
            sides.append(side)
            near.append(self.vertex(put(*p, 0.0), side * 0.85 + normal * 0.5, [c * 0.62 for c in tone], slot, seed, 0.12))
        inner = worn_ring(flat, wear, heart)
        far = [self.vertex(put(*p, depth), side * 0.32 + normal, tone, slot, seed) for p, depth, side in zip(inner, depths, sides, strict=True)]
        middle = self.vertex(put(*heart, face + rng.uniform(-0.2, 1.0) * rough), normal, tone, slot, seed)
        count = len(ring)
        for i in range(count):
            k = (i + 1) % count
            self.faces += [(near[i], near[k], far[k]), (near[i], far[k], far[i]), (far[i], far[k], middle)]

    def hexa(self, corners, tone, slot, seed, bevel=0.03, soil=0.0, skip=()):
        """A block with worn edges. `corners`: its four low ones, counter-clockwise from above, then the four over them."""
        c = [np.asarray(p, float) for p in corners]
        heart = sum(c) / 8
        sides = {"under": (3, 2, 1, 0), "top": (4, 5, 6, 7), "a": (0, 1, 5, 4), "b": (1, 2, 6, 5), "c": (2, 3, 7, 6), "d": (3, 0, 4, 7)}
        normals = {}
        for name, ring in sides.items():
            p = [c[i] for i in ring]
            n = unit(np.cross(p[2] - p[0], p[3] - p[1]))
            normals[name] = n if n @ (sum(p) / 4 - heart) > 0 else -n
        made = {}
        for name, ring in sides.items():
            for at, i in enumerate(ring):
                a, b = c[ring[at - 1]] - c[i], c[ring[(at + 1) % 4]] - c[i]
                into = a / max(np.linalg.norm(a), 1e-6) * min(bevel, np.linalg.norm(a) * 0.4) + b / max(np.linalg.norm(b), 1e-6) * min(bevel, np.linalg.norm(b) * 0.4)
                blend = normals[name] + 0.22 * sum(normals[other] for other, more in sides.items() if other != name and i in more)
                made[name, i] = self.vertex(c[i] + into, blend, tone, slot, seed, soil)
            if name not in skip:
                self.turned([made[name, i] for i in ring], normals[name])
        names = list(sides)
        for i, first in enumerate(names):
            for second in names[i + 1:]:
                shared = [k for k in sides[first] if k in sides[second]]
                if len(shared) == 2 and first not in skip and second not in skip:
                    self.turned([made[first, shared[0]], made[first, shared[1]], made[second, shared[1]], made[second, shared[0]]], normals[first] + normals[second])
        for k in range(8):
            meeting = [name for name in names if k in sides[name]]
            if not any(name in skip for name in meeting):
                self.turned([made[name, k] for name in meeting], sum(normals[name] for name in meeting))

    def turned(self, ids, out):
        p = [np.array(self.rows[i][:3]) for i in ids]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(n) < 1e-12:
            n = np.cross(p[2] - p[0], p[-1] - p[0])
        self.fan(ids if n @ out > 0 else ids[::-1])

    def box(self, low, high, tone, slot, seed, bevel=0.01, soil=0.0, skip=()):
        (x0, y0, z0), (x1, y1, z1) = low, high
        self.hexa([(x0, y0, z1), (x1, y0, z1), (x1, y0, z0), (x0, y0, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], tone, slot, seed, bevel, soil, skip)

    def round(self, rings, tone, slot, seed, sides=9, turn=0.0, tones=None, east=(1.0, 0.0, 0.0), capped=False):
        """A round thing through `rings` [(middle, radius, [share of the radius a side])], its last ring drawn to a point where the radius is 0."""
        laid = []
        path = [np.asarray(m, float) for m, _, _ in rings]
        last = None
        for i, (middle, radius, wave) in enumerate(rings):
            raw = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            ahead = unit(raw) if np.linalg.norm(raw) > 1e-9 or last is None else last
            sign = -1.0 if last is not None and ahead @ last < -0.99 else 1.0
            ahead, last = ahead * sign, ahead * sign
            first = unit(np.asarray(east, float) - ahead * (ahead @ np.asarray(east, float)))
            second = np.cross(ahead, first)
            before, after = rings[max(i - 1, 0)], rings[min(i + 1, len(rings) - 1)]
            rise = max(float(np.linalg.norm(np.asarray(after[0], float) - np.asarray(before[0], float))), 1e-6)
            tilt = (before[1] - after[1]) / rise
            row = []
            for k in range(sides + 1):
                angle = turn + math.tau * k / sides
                out = first * math.cos(angle) + second * math.sin(angle)
                bark = 0.86 + 0.28 * ((k % sides) * 0.618 % 1.0)
                row.append(self.vertex(np.asarray(middle, float) + out * radius * wave[k % sides], out * sign + ahead * tilt, [c * bark for c in (tones[i] if tones else tone)], slot, seed))
            laid.append(row)
        for low, high in pairwise(laid):
            for k in range(sides):
                self.faces += [(low[k], low[k + 1], high[k + 1]), (low[k], high[k + 1], high[k])]
        if capped:
            for row, way in ((laid[0], path[0] - path[1]), (laid[-1], path[-1] - path[-2])):
                flat = [self.vertex(self.rows[i][:3], way, tone, slot, seed) for i in row[:-1]]
                self.turned(flat, way)

    def beam(self, start, end, across, up, half_wide, half_high, tone, slot, seed, pieces=4, bevel=0.035, wander=0.012, foot_soil=0.0):
        """A hewn beam: a rectangle with chamfered edges walked from `start` to `end`, its faces a little out of true."""
        start, end, across, up = (np.asarray(v, float) for v in (start, end, across, up))
        outline = []
        for sx, sy in ((1, -1), (1, 1), (-1, 1), (-1, -1)):
            turn = ((sx * half_wide, sy * (half_high - bevel)), (sx * (half_wide - bevel), sy * half_high))
            outline += turn if sx * sy > 0 else turn[::-1]
        rng, rows, count = self.rng, [], len(outline)
        for i in range(pieces + 1):
            middle = start + (end - start) * i / pieces
            slack = 0.0 if i in (0, pieces) else 1.0
            off = [rng.uniform(-wander, wander) * slack for _ in range(2 * count)]
            rows.append([middle + across * (x + off[2 * k]) + up * (y + off[2 * k + 1]) for k, (x, y) in enumerate(outline)])
        ahead = unit(end - start)
        for low, high in pairwise(rows):
            for k in range(count):
                j = (k + 1) % count
                out = unit(np.cross(rows[0][j] - rows[0][k], ahead))
                heart = (sum(rows[0]) / count)
                out = out if out @ ((rows[0][j] + rows[0][k]) / 2 - heart) > 0 else -out
                shade = [c * (0.86 if k % 2 else 1.0) for c in tone]
                self.turned([self.vertex(p, out, shade, slot, seed, foot_soil) for p in (low[k], low[j], high[j], high[k])], out)
        for row, way in ((rows[0], -ahead), (rows[-1], ahead)):
            self.turned([self.vertex(p, way, [c * 0.8 for c in tone], slot, seed, foot_soil) for p in row], way)

    def arrays(self):
        index = {}
        order = []
        for face in self.faces:
            ids = [index.setdefault(tuple(round(v, 5) for v in self.rows[i]), len(index)) for i in face]
            if len(set(ids)) == 3:
                order.append(ids)
        rows = np.array(list(index), np.float32)
        return rows, np.array(order, np.uint32)


def muted(rng, light=0.86, spread=0.13, warm=0.05):
    tone, hue = light + rng.uniform(-spread, spread), rng.uniform(-0.25, 1.0) * warm
    return (tone * (1 + hue), tone, tone * (1 - hue * 1.3))


def iron_tone(rng):
    rust = rng.random() ** 2
    return (0.9, 0.86 - 0.16 * rust, 0.82 - 0.3 * rust)


def courses(top):
    out, low, i = [], 0.0, 0
    while low < top - 1e-6:
        high = low + gate_tower.COURSES[i % len(gate_tower.COURSES)] * 0.72
        high = top if top - high < 0.42 else high
        out.append((low, high))
        low, i = high, i + 1
    return out


def seams(rng, low, high, course, wide=1.15, loose=0.2):
    count = max(1, round((high - low) / wide))
    step = (high - low) / count
    cuts = [low, *(low + step * (i + 0.5) for i in range(count)), high] if course % 2 else [low + step * i for i in range(count + 1)]
    return [c if i in (0, len(cuts) - 1) else c + rng.uniform(-loose, loose) * step for i, c in enumerate(cuts)]


def rect(x0, y0, x1, y1, rng=None):
    ring = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    if x1 - x0 < 0.85 or rng is None:
        return ring
    a, b = x0 + (x1 - x0) * rng.uniform(0.35, 0.65), x0 + (x1 - x0) * rng.uniform(0.35, 0.65)
    return [(x0, y0), (a, y0), (x1, y0), (x1, y1), (b, y1), (x0, y1)]


def front(z, way):
    return lambda u, v, d: (u * way, v, (z + d) * way)


def flank(x, way):
    return lambda u, v, d: ((x + d) * way, v, -u * way)


def masonry_dirt(top):
    def dirt(p):
        foot = 0.95 * math.exp(-max(p[1], 0.0) / 0.75)
        eave = 0.62 * math.exp(-max(top - p[1], 0.0) / 1.0) if p[1] <= top + 0.02 else 0.42
        return max(foot, eave, 0.16)
    return dirt


MORTAR = (0.5, 0.47, 0.42)
JOINT = 0.011


def laid(made, low, high, top, put, tail=False, start=0):
    """Courses of stones over a face from `low` to `high`. With `tail` its two ends are joints a neighbour's stones go on across, else corners that
    every other course closes, `start` telling which."""
    rng = made.rng
    for i, (y0, y1) in enumerate(courses(top)):
        cuts = seams(rng, low, high, i + start)
        for k, (a, b) in enumerate(pairwise(cuts)):
            first, last = tail and k == 0, tail and k == len(cuts) - 2
            shared = i % 2 and (first or last)
            lot = random.Random("joint-%d" % i) if shared else rng
            tone, seed = muted(lot), lot.uniform(0.0, 8.0)
            ends = [0.0 if first and shared else JOINT, 0.0 if last and shared else JOINT]
            if not tail and (i + start) % 2 == 0:
                ends = [-STANDS_OUT if k == 0 else JOINT, -STANDS_OUT if k == len(cuts) - 2 else JOINT]
            ring = rect(a + ends[0], y0 + JOINT, b - ends[1], y1 - JOINT, None if shared else rng)
            proud = STANDS_OUT if shared else STANDS_OUT + rng.uniform(-0.045, 0.012)
            made.stone(ring, put, tone, seed, proud=proud, rough=0.0 if shared else 0.012)


def coping(made, low, high, half, bottom, top, count):
    rng, step = made.rng, (high - low) / count
    for k in range(count):
        a, b = low + step * k + 0.008, low + step * (k + 1) - 0.008
        over, sag = half - rng.uniform(0.0, 0.035) if 0 < k < count - 1 else half, rng.uniform(0.0, 0.03) if 0 < k < count - 1 else 0.0
        ridge = 0.34 + rng.uniform(-0.04, 0.04)
        shoulder = top - 0.17 - sag
        tone, seed = muted(rng, 0.8), rng.uniform(0.0, 8.0)
        made.hexa([(a, bottom, over), (b, bottom, over), (b, bottom, -over), (a, bottom, -over), (a, shoulder, over), (b, shoulder, over), (b, shoulder, -over), (a, shoulder, -over)], tone, BASE, seed, 0.03, skip=("top",))
        made.hexa([(a, shoulder - 0.02, over - 0.02), (b, shoulder - 0.02, over - 0.02), (b, shoulder - 0.02, -over + 0.02), (a, shoulder - 0.02, -over + 0.02), (a, top - sag, ridge), (b, top - sag, ridge), (b, top - sag, -ridge), (a, top - sag, -ridge)], tone, BASE, seed, 0.035, 0.3, skip=("under",))


def back_wall(made, low, high, half, top):
    for way in (1, -1):
        z = half * way
        ring = [(low, 0.0, z), (high, 0.0, z), (high, top, z), (low, top, z)]
        made.quad(ring if way > 0 else [ring[i] for i in (1, 0, 3, 2)], MORTAR, BASE, 0.0, soil=0.25)


def wall(name):
    made, half, top = Part(name), WALL_LONG / 2, WALL_HIGH - COPING
    made.dirt = masonry_dirt(top)
    back_wall(made, -half, half, WALL_HALF, top)
    for way in (1, -1):
        laid(made, -half, half, top, front(WALL_HALF, way), tail=True)
    coping(made, -half, half, WALL_HALF + STANDS_OUT + 0.1, top, WALL_HIGH, 4)
    return made


def pier(name):
    made, half, top = Part(name), 0.92, 6.35
    made.dirt = masonry_dirt(top)
    back_wall(made, -half, half, half, top)
    for way in (1, -1):
        made.quad([(half * way, 0.0, half * way), (half * way, 0.0, -half * way), (half * way, top, -half * way), (half * way, top, half * way)], MORTAR, BASE, 0.0)
        laid(made, -half, half, top, front(half, way), start=0)
        laid(made, -half, half, top, flank(half, way), start=1)
    out, tone, seed = half + STANDS_OUT + 0.12, muted(made.rng, 0.8), 3.3
    made.box((-out, top, -out), (out, top + 0.24, out), tone, BASE, seed, 0.035)
    low, cap, tip = out - 0.03, top + 0.2, 0.17
    made.hexa([(-low, cap, low), (low, cap, low), (low, cap, -low), (-low, cap, -low), (-tip, top + 0.62, tip), (tip, top + 0.62, tip), (tip, top + 0.62, -tip), (-tip, top + 0.62, -tip)], tone, BASE, seed, 0.04, 0.3, skip=("under",))
    return made


def bow(x):
    return SPRING + RISE * math.sqrt(max(0.0, 1.0 - (x / GATE_HALF) ** 2)) ** 1.25


def outer_bow(k):
    turn = math.pi * (1 - k / VOUSSOIRS)
    x = GATE_HALF * math.cos(turn)
    y = bow(x)
    nx, ny = math.cos(turn) * RISE, math.sin(turn) * GATE_HALF
    long = math.hypot(nx, ny)
    return (x, y), (x + nx / long * VOUSSOIR, y + ny / long * VOUSSOIR)


def arch(name):
    made, deep, top = Part(name), ARCH_DEEP - STANDS_OUT, ARCH_HIGH - COPING
    made.dirt = masonry_dirt(top)
    rng, body = made.rng, ARCH_HALF - STANDS_OUT
    crown = [p[1] for p in (outer_bow(k) for k in range(VOUSSOIRS + 1))]
    over = lambda x: float(np.interp(x, [p[0] for p in crown], [p[1] for p in crown])) if crown[0][0] < x < crown[-1][0] else SPRING
    xs = [GATE_HALF * math.cos(math.pi * (1 - k / 16)) for k in range(17)]
    for way in (1, -1):
        put = front(deep, way)
        for low, high in ((-body, -GATE_HALF - STANDS_OUT), (GATE_HALF + STANDS_OUT, body)):
            made.quad([put(low, 0.0, 0.0), put(high, 0.0, 0.0), put(high, SPRING, 0.0), put(low, SPRING, 0.0)], MORTAR, BASE, 0.0, soil=0.25)
            laid(made, low, high, SPRING, put, start=0 if low < 0 else 1)
        made.quad([put(-body, SPRING, 0.0), put(-GATE_HALF, SPRING, 0.0), put(-GATE_HALF, top, 0.0), put(-body, top, 0.0)], MORTAR, BASE, 0.0)
        made.quad([put(GATE_HALF, SPRING, 0.0), put(body, SPRING, 0.0), put(body, top, 0.0), put(GATE_HALF, top, 0.0)], MORTAR, BASE, 0.0)
        for a, b in pairwise(xs):
            made.quad([put(a, bow(a), 0.0), put(b, bow(b), 0.0), put(b, top, 0.0), put(a, top, 0.0)], MORTAR, BASE, 0.0)
        for k in range(VOUSSOIRS):
            (a, b), (d, c) = outer_bow(k), outer_bow(k + 1)
            ring = np.array((a, d, c, b))
            heart = ring.mean(0)
            key = k == VOUSSOIRS // 2
            ring = heart + (ring - heart) * (0.965, 0.965)
            if key:
                ring[2][1] += 0.12
                ring[3][1] += 0.12
            made.stone([tuple(p) for p in ring], put, muted(rng, 0.9), rng.uniform(0, 8), proud=STANDS_OUT + (0.07 if key else 0.035))
        edges = np.linspace(SPRING, top, 6)
        for i, (low, high) in enumerate(pairwise(edges)):
            for a, b in pairwise(seams(rng, -body, body, i, 1.1)):
                spots = np.linspace(a + JOINT, b - JOINT, 8)
                line = [(x, max(low + JOINT, over(x) + JOINT)) for x in spots]
                keep = [p for p in line if p[1] < high - 0.09]
                if len(keep) < 2 or keep[-1][0] - keep[0][0] < 0.14:
                    continue
                if all(p[1] <= low + JOINT + 1e-6 for p in keep):
                    keep = [keep[0], keep[-1]]
                ring = [*keep, (keep[-1][0], high - JOINT), (keep[0][0], high - JOINT)]
                made.stone(ring, put, muted(rng), rng.uniform(0, 8), proud=STANDS_OUT + rng.uniform(-0.04, 0.01), bevel=0.03)
    for way in (1, -1):
        side = flank(body, way)
        made.quad([side(-deep, 0.0, 0.0), side(deep, 0.0, 0.0), side(deep, top, 0.0), side(-deep, top, 0.0)], MORTAR, BASE, 0.0)
        laid(made, -deep, deep, top, side)
        inner = lambda u, v, d, way=way: ((GATE_HALF + STANDS_OUT - d) * way, v, u * way)
        made.quad([inner(-deep, 0.0, 0.0), inner(deep, 0.0, 0.0), inner(deep, SPRING, 0.0), inner(-deep, SPRING, 0.0)], MORTAR, BASE, 0.0)
        laid(made, -deep, deep, SPRING, inner, start=1)
        for y in (0.75, 2.6):
            made.box((GATE_HALF * way - 0.09, y, -0.07), (GATE_HALF * way + 0.09, y + 0.16, 0.07), iron_tone(rng), OUTER, 0.4)
    for a, b in pairwise(xs):
        tone, seed = muted(rng, 0.8), rng.uniform(0, 8)
        pull = unit(np.array((-(bow(b) - bow(a)), b - a, 0.0)))
        for z0, z1 in pairwise((-ARCH_DEEP, rng.uniform(-0.3, 0.3), ARCH_DEEP)):
            made.quad([(a, bow(a), z1), (a, bow(a), z0), (b, bow(b), z0), (b, bow(b), z1)], tone, BASE, seed, [-pull] * 4, 0.1)
    coping(made, -ARCH_HALF - 0.038, ARCH_HALF + 0.038, ARCH_DEEP + 0.1, top, ARCH_HIGH, 7)
    return made


def foot_dirt(reach=0.8, base=0.12, wet=0.95):
    return lambda p: max(base, wet * math.exp(-max(p[1], 0.0) / reach))


def rivet(made, at, way, size=0.034):
    x, y, z = at
    tone = iron_tone(made.rng)
    ring = [(x + size * math.cos(math.tau * k / 6), y + size * math.sin(math.tau * k / 6), z) for k in range(6)]
    tip = made.vertex((x, y, z + 0.028 * way), (0, 0, way), tone, OUTER, 0.7)
    ids = [made.vertex(p, (p[0] - x, p[1] - y, size * 0.8 * way), tone, OUTER, 0.7) for p in ring]
    for k in range(6):
        made.turned([ids[k], ids[(k + 1) % 6], tip], np.array((0.0, 0.0, way)))


def iron_leaf(name):
    made, wide, foot = Part(name), GATE_HALF - 0.05, 0.06
    made.dirt = foot_dirt(0.5, 0.05, 0.7)
    rng, middle = made.rng, GATE_HALF / 2
    height = lambda x: bow(max(x, 0.05) - GATE_HALF) - 0.07
    put = lambda x: x - middle
    even = [1.0] * 8
    for i, x in enumerate(np.linspace(0.05, wide - 0.05, 13)):
        ends = i in (0, 12)
        thick, high = (0.055, height(x)) if ends else (0.021, height(x) - 0.03)
        tone = iron_tone(rng)
        if ends:
            made.box((put(x - thick), foot, -thick), (put(x + thick), high, thick), tone, OUTER, 0.3 * i, 0.012)
            continue
        bend = [rng.uniform(-0.006, 0.006) for _ in range(3)]
        made.round([((put(x), foot + 0.05, 0.0), thick, even), ((put(x) + bend[0], 1.6, bend[1]), thick, even), ((put(x), high, 0.0), thick, even)], tone, OUTER, 0.3 * i, 6)
        for y in (2.02, 3.02):
            made.round([((put(x), y, 0.0), thick * 1.15, even), ((put(x), y + 0.035, 0.0), thick * 1.95, even), ((put(x), y + 0.07, 0.0), thick * 1.15, even)], tone, OUTER, 0.2, 6)
    for low, tall, deep in ((foot, 0.12, 0.05), (1.32, 0.1, 0.045), (2.5, 0.1, 0.045), (SPRING - 0.25, 0.1, 0.045)):
        made.box((put(0.0), low, -deep), (put(wide), low + tall, deep), iron_tone(rng), OUTER, low, 0.012)
        for x in np.linspace(0.05, wide - 0.05, 7):
            for way in (1, -1):
                rivet(made, (put(x), low + tall / 2, deep * way), way, 0.026)
    for a, b in pairwise(np.linspace(0.08, wide - 0.08, 5)):
        made.box((put(a + 0.004), foot + 0.1, -0.016), (put(b - 0.004), 1.34, 0.016), iron_tone(rng), OUTER, a, 0.006)
    for a, b in pairwise(np.linspace(0.0, wide, 9)):
        made.hexa([(put(a), height(a) - 0.12, 0.05), (put(b), height(b) - 0.12, 0.05), (put(b), height(b) - 0.12, -0.05), (put(a), height(a) - 0.12, -0.05),
                   (put(a), height(a), 0.05), (put(b), height(b), 0.05), (put(b), height(b), -0.05), (put(a), height(a), -0.05)], iron_tone(rng), OUTER, 0.9, 0.01)
    for x in np.linspace(0.3, wide - 0.3, 6):
        for y in (0.42, 1.12):
            for way in (1, -1):
                rivet(made, (put(x), y, 0.016 * way), way, 0.032)
    return made


def apron(name):
    """The slabs a gate's leaves turn over, on both sides of its arch; its ground is `APRON_SUNK` over its foot."""
    made, top = Part(name), APRON_SUNK + 0.05
    made.dirt = lambda p: 0.75 if p[1] < top - 0.03 else 0.3 + 0.25 * max(0.0, abs(p[2]) / APRON_DEEP - 0.6)
    rng, count = made.rng, 8
    cuts = [-APRON_DEEP + 2 * APRON_DEEP * i / count for i in range(count + 1)]
    cuts = [z if i in (0, count) else z + rng.uniform(-0.09, 0.09) for i, z in enumerate(cuts)]
    for i, (z0, z1) in enumerate(pairwise(cuts)):
        half = GATE_HALF + (0.02 if min(abs(z0), abs(z1)) < ARCH_DEEP + 0.12 or z0 * z1 < 0 else 0.38)
        made.quad([(-half + 0.05, top - 0.035, z1), (half - 0.05, top - 0.035, z1), (half - 0.05, top - 0.035, z0), (-half + 0.05, top - 0.035, z0)], MORTAR, BASE, 0.0, soil=0.4)
        for x0, x1 in pairwise(seams(rng, -half, half, i, 0.98, 0.17)):
            low = [top - rng.uniform(0.0, 0.012) for _ in range(4)]
            a, b, c, d = x0 + 0.011, x1 - 0.011, z0 + 0.011, z1 - 0.011
            made.hexa([(a, -0.022, d), (b, -0.022, d), (b, -0.022, c), (a, -0.022, c), (a, low[0], d), (b, low[1], d), (b, low[2], c), (a, low[3], c)],
                      muted(rng, 0.8, 0.15), BASE, rng.uniform(0.0, 8.0), 0.022, skip=("under",))
    return made


def bark_wave(rng, sides):
    return [1.0 + rng.uniform(-0.07, 0.07) for _ in range(sides)]


def oak(rng):
    red, green, blue = muted(rng, 0.84, 0.15, 0.04)
    return red * 0.66, green * 0.9, blue


def palisade(name):
    made, half = Part(name), PALISADE_LONG / 2
    made.hold = (half, PALISADE_HALF)
    made.dirt = lambda p: max(0.2, 0.9 * math.exp(-abs(p[1] - PLINTH) / 0.55) if p[1] > PLINTH - 0.03 else 0.9 * math.exp(-max(p[1], 0.0) / 0.5))
    rng, pitch = made.rng, PALISADE_LONG / STAKES
    tops = [PALISADE_HIGH - rng.uniform(0.0, 0.34) for _ in range(STAKES)]
    tops[rng.randrange(STAKES)] = PALISADE_HIGH
    for i in range(STAKES):
        x = -half + pitch * (i + 0.5)
        radius = pitch * 0.5 * rng.uniform(1.05, 1.16)
        z, tone, wave, seed = rng.uniform(-0.03, 0.03), oak(rng), bark_wave(rng, 10), rng.uniform(0.0, 8.0)
        lean, top = rng.uniform(-0.02, 0.02), tops[i]
        rows, tones = [], []
        for y, share in ((PLINTH - 0.12, 1.03), (1.75, 1.0), (3.1, 0.98), (top - 0.78, 0.95), (top - 0.42, 0.56), (top, 0.045)):
            hewn = y > top - 0.7
            rows.append(((x + lean * (y / 5.0) * (1.0 - share), y, z), radius * share, [1.0 + (w - 1.0) * (0.4 if hewn else rng.uniform(0.5, 1.5)) for w in wave]))
            tones.append([c * (1.12 if hewn else 1.0) for c in tone])
        made.round(rows, tone, BASE, seed, 10, rng.uniform(0, math.tau), tones)
    for way in (1, -1):
        for y in RAILS:
            split = rng.uniform(-0.8, 0.8)
            for a, b in ((-half, split - 0.006), (split + 0.006, half)):
                level, tone = y + rng.uniform(-0.015, 0.015), oak(rng)
                made.beam((a, level, 0.295 * way), (b, level, 0.295 * way), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.085, 0.125, tone, TURNED, rng.uniform(0, 8), 4, 0.03, 0.01, 0.08)
            made.box((split - 0.2, y - 0.045, 0.375 * way - 0.012), (split + 0.2, y + 0.045, 0.375 * way + 0.012), iron_tone(rng), OUTER, 0.1, 0.006)
            for i in range(STAKES):
                rivet(made, (-half + pitch * (i + 0.5), y + rng.uniform(-0.02, 0.02), 0.383 * way), way, 0.04)
    rubble_plinth(made, half)
    return made


def rubble_plinth(made, half):
    rng, deep = made.rng, PALISADE_HALF - 0.075
    for way in (1, -1):
        put = front(deep, way)
        made.quad([put(-half, 0.0, 0.0), put(half, 0.0, 0.0), put(half, PLINTH, 0.0), put(-half, PLINTH, 0.0)], (0.4, 0.38, 0.35), FRAME, 0.0, soil=0.4)
        for i, (y0, y1) in enumerate(((0.0, 0.36), (0.36, PLINTH - 0.16))):
            for a, b in pairwise(seams(rng, -half, half, i, 0.66, 0.28)):
                ring = rect(a + 0.012, y0 + 0.01, b - 0.012, y1 - 0.01 - rng.uniform(0.0, 0.03), rng)
                made.stone(ring, put, muted(rng, 0.78, 0.17), rng.uniform(0, 8), 0.055, 0.06 + rng.uniform(-0.03, 0.0), FRAME, 0.02)
    for i, (a, b) in enumerate(pairwise(seams(rng, -half, half, 0, 1.0, 0.25))):
        high, out = PLINTH - rng.uniform(0.0, 0.035), PALISADE_HALF - (rng.uniform(0.0, 0.03) if i else 0.0)
        made.box((a + 0.006, PLINTH - 0.17, -out), (b - 0.006, high, out), muted(rng, 0.74, 0.14), FRAME, rng.uniform(0, 8), 0.035, 0.25)


def band(made, x, half_x, half_z, y, tall=0.13):
    tone = iron_tone(made.rng)
    made.box((x - half_x - 0.012, y, -half_z - 0.012), (x + half_x + 0.012, y + tall, half_z + 0.012), tone, OUTER, y, 0.008)
    for way in (1, -1):
        for share in (-0.62, 0.0, 0.62):
            rivet(made, (x + half_x * share, y + tall / 2, (half_z + 0.012) * way), way, 0.034)


def gate_frame(name):
    made = Part(name)
    made.dirt = foot_dirt(0.7, 0.18)
    rng, deep = made.rng, 0.248
    wide = (FRAME_HALF - FRAME_OPEN) / 2 - 0.013
    for way in (1, -1):
        x = (FRAME_HALF + FRAME_OPEN) / 2 * way
        made.beam((x, 0.0, 0.0), (x, FRAME_CLEAR, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), wide, deep - 0.02, oak(rng), BASE, rng.uniform(0, 8), 7, 0.045, 0.012)
        for y in (0.55, 2.35, 4.3):
            band(made, x, wide, deep - 0.02, y)
    tone = oak(rng)
    made.beam((-FRAME_HALF, (FRAME_CLEAR + FRAME_HIGH) / 2, 0.0), (FRAME_HALF, (FRAME_CLEAR + FRAME_HIGH) / 2, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), deep, (FRAME_HIGH - FRAME_CLEAR) / 2, tone, TURNED, 2.2, 9, 0.045, 0.01, 0.1)
    for way in (1, -1):
        x = (FRAME_HALF + FRAME_OPEN) / 2 * way
        for side in (1, -1):
            made.box((x - 0.06, FRAME_CLEAR - 0.42, deep * side - 0.012), (x + 0.06, FRAME_HIGH - 0.09, deep * side + 0.012), iron_tone(rng), OUTER, 0.6, 0.006)
            for y in (FRAME_CLEAR - 0.33, FRAME_CLEAR - 0.12, FRAME_CLEAR + 0.12, FRAME_CLEAR + 0.31):
                rivet(made, (x, y, (deep + 0.012) * side), side, 0.034)
    return made


def gate_leaf(name):
    made = Part(name)
    made.dirt = foot_dirt(0.6, 0.2)
    rng, count = made.rng, 7
    edges = np.linspace(LEAF_LEFT, LEAF_RIGHT, count + 1)
    for i, (a, b) in enumerate(pairwise(edges)):
        slack = 0.0 if i in (0, count - 1) else 0.05
        half = (b - a) / 2 - rng.uniform(0.004, 0.009)
        deep = 0.05 + rng.uniform(-0.006, 0.006)
        made.beam(((a + b) / 2, 0.06 + rng.uniform(0, slack), 0.0), ((a + b) / 2, LEAF_HIGH - rng.uniform(0, slack), 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), half, deep, oak(rng), BASE, rng.uniform(0, 8), 5, 0.014, 0.006)
    ledges = (0.72, 2.46, 4.2)
    for y in ledges:
        made.beam((LEAF_LEFT + 0.03, y, -0.105), (LEAF_RIGHT - 0.03, y, -0.105), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.05, 0.13, oak(rng), TURNED, rng.uniform(0, 8), 4, 0.022, 0.008, 0.08)
    for low, high in pairwise(ledges):
        a, b = np.array((LEAF_LEFT + 0.14, low + 0.13, -0.095)), np.array((LEAF_RIGHT - 0.14, high - 0.13, -0.095))
        way = unit(b - a)
        made.beam(a, b, (0.0, 0.0, 1.0), np.cross((0.0, 0.0, 1.0), way), 0.04, 0.1, oak(rng), TURNED, rng.uniform(0, 8), 3, 0.02, 0.008, 0.05)
    for y in ledges:
        tone = iron_tone(rng)
        x0, x1, x2 = LEAF_LEFT - 0.02, LEAF_LEFT + 1.75, LEAF_LEFT + 2.05
        z0, z1 = 0.05, 0.076
        made.hexa([(x0, y - 0.075, z1), (x1, y - 0.042, z1), (x1, y - 0.042, z0), (x0, y - 0.075, z0), (x0, y + 0.075, z1), (x1, y + 0.042, z1), (x1, y + 0.042, z0), (x0, y + 0.075, z0)], tone, OUTER, y, 0.008)
        made.hexa([(x1 - 0.01, y - 0.1, z1), (x2, y - 0.012, z1), (x2, y - 0.012, z0), (x1 - 0.01, y - 0.1, z0), (x1 - 0.01, y + 0.1, z1), (x2, y + 0.012, z1), (x2, y + 0.012, z0), (x1 - 0.01, y + 0.1, z0)], tone, OUTER, y, 0.008)
        for k in range(6):
            rivet(made, (x0 + 0.18 + 0.3 * k, y + (0.02 if k % 2 else -0.02), z1), 1, 0.032)
        made.round([((LEAF_LEFT - 0.012, y + d, 0.0), 0.058, [1.0] * 8) for d in (-0.17, 0.0, 0.17)], tone, OUTER, 0.2, 8, capped=True)
    made.round([((LEAF_RIGHT - 0.3 + 0.1 * math.sin(math.tau * k / 8), 2.05 + 0.1 * math.cos(math.tau * k / 8), 0.085), 0.015, [1.0] * 5) for k in range(9)], iron_tone(rng), OUTER, 0.1, 5, east=(0.0, 0.0, 1.0))
    made.box((LEAF_RIGHT - 0.38, 2.12, 0.05), (LEAF_RIGHT - 0.22, 2.3, 0.074), iron_tone(rng), OUTER, 0.1, 0.006)
    return made


def post(name):
    made, half = Part(name), 0.46
    made.dirt = foot_dirt(0.7, 0.2)
    tone, seed = oak(made.rng), 4.4
    made.beam((0.0, 0.0, 0.0), (0.0, 5.5, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), half, half, tone, BASE, seed, 7, 0.09, 0.015)
    made.box((-half - 0.06, 5.48, -half - 0.06), (half + 0.06, 5.62, half + 0.06), oak(made.rng), TURNED, 1.1, 0.03, 0.2)
    low = half + 0.03
    made.hexa([(-low, 5.6, low), (low, 5.6, low), (low, 5.6, -low), (-low, 5.6, -low), (-0.05, 6.1, 0.05), (0.05, 6.1, 0.05), (0.05, 6.1, -0.05), (-0.05, 6.1, -0.05)], tone, BASE, 6.0, 0.02, 0.3, skip=("under",))
    for y in (1.1, 4.1):
        band(made, 0.0, half + 0.02, half + 0.02, y, 0.2)
    return made


MASONRY, TIMBER = "bree_masonry", "bree_timber"
PARTS = {"wall-a": (wall, MASONRY), "wall-b": (wall, MASONRY), "wall-c": (wall, MASONRY), "wall-pier": (pier, MASONRY), "wall-gate": (arch, MASONRY), "iron-leaf": (iron_leaf, MASONRY), "gate-apron": (apron, MASONRY),
         "palisade-a": (palisade, TIMBER), "palisade-b": (palisade, TIMBER), "gate-frame": (gate_frame, TIMBER), "gate-leaf": (gate_leaf, TIMBER), "timber-post": (post, TIMBER)}


def glb(name, finish, rows, order, pictures=(), level=False):
    """The part as one GLB of one surface. Its material's name is its `finish` (data/house_kit/materials.json "pieces"), and the last two columns of `rows` its slot and
    seed; with `pictures`, a colour and a normal picture beside the file, it is a two-sided cut-out and those columns are its coordinates; a `level` is a
    cut-out that brings no picture, the game draws it with those of the whole part."""
    cut = bool(pictures) or level
    blocks = [("POSITION", rows[:, 0:3].astype("<f4"), 5126, "VEC3", {"min": rows[:, 0:3].min(0).tolist(), "max": rows[:, 0:3].max(0).tolist()}),
              ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}),
              ("COLOR_0", np.round(rows[:, 6:10] * 255).astype("u1"), 5121, "VEC4", {"normalized": True}),
              ("TEXCOORD_0" if cut else "TEXCOORD_1", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {})]
    if not cut:
        joints = rows[:, 12:14].astype("<f4") if rows.shape[1] > 12 else np.zeros((len(rows), 2), "<f4")
        blocks.append(("TEXCOORD_0", joints, 5126, "VEC2", {}))
    blocks.append(("", order.astype("<u4").reshape(-1), 5125, "SCALAR", {}))
    data, views, accessors = b"", [], []
    for said, values, kind, shape, more in blocks:
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962 if said else 34963})
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **more})
        data += values.tobytes()
    look = {"name": finish, "pbrMetallicRoughness": {"baseColorFactor": [0.32, 0.27, 0.21, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.92}}
    doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": [{"attributes": {said: i for i, (said, *_) in enumerate(blocks) if said}, "indices": len(blocks) - 1, "material": 0}]}]}
    if cut:
        look = {"name": finish, "alphaMode": "MASK", "alphaCutoff": 0.5, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.92}}
    if pictures:
        look["normalTexture"], look["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 1}, {"index": 0}
        doc |= {"images": [{"name": os.path.splitext(p)[0], "uri": p} for p in pictures], "textures": [{"source": i} for i in range(len(pictures))]}
    doc |= {"materials": [look], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data
    return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks


def main():
    parser = argparse.ArgumentParser(description="Models the stone and timber parts of Bree's outer line (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glb(name, finish, rows, order))
        print("ring_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
