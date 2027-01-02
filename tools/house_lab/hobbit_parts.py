from __future__ import annotations

import argparse
import collections
import json
import math
import random
import struct
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

FOLDER = ROOT / "assets" / "house_parts" / "hobbit"
WAYS = ROOT / "assets" / "house_parts" / "hobbit_way"
WAY_LEAVES = ("", "-blue", "-brown", "-green", "-grey", "-red", "-sky")
TABLE = ROOT / "data" / "house_kit" / "hobbit_houses.json"
SURFACES = ("body", "trim", "accent")
NEAR, MIDDLE, FAR = LEVELS = ("near", "middle", "far")
OVERHANG, THICK, REVEAL, MARGIN = 0.55, 0.26, 0.34, 0.12
SUNK = -0.45
COURSE = 1.0
STRAW = 3.4
SIDES = ("front", "east", "back", "west")
SIDE_TURN = dict(zip(SIDES, (0.0, math.pi / 2, math.pi, -math.pi / 2), strict=True))
HALL_TONE, HALL_HALF, HALL_TOP = (0.1, 0.085, 0.07), 1.3, 1.6
MOSSY = np.array((0.7, 0.74, 0.58))


def smoothstep(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


class Solid:
    def __init__(self, surface="body", tone=(1.0, 1.0, 1.0), smooth=42.0):
        self.surface, self.tone, self.smooth = surface, tone, smooth
        self.points, self.tones, self.marks, self.faces, self.known = [], [], [], [], {}
        self.laid, self.about = {}, 0.0
        self.over, self.rim, self.lifted = [], [], False

    def at(self, point, tone=None, mark=(0.0, 0.0)):
        key = tuple(round(float(c), 4) + 0.0 for c in point)
        if key not in self.known:
            self.known[key] = len(self.points)
            self.points.append(key)
            self.tones.append(tuple(self.tone if tone is None else tone))
            self.marks.append(mark)
        return self.known[key]

    def face(self, *ids):
        for b, c in pairwise(ids[1:]):
            if len({ids[0], b, c}) == 3:
                self.faces.append((ids[0], b, c))

    def loft(self, rings, caps=True, joined=False):
        for low, high in pairwise([*rings, rings[0]] if joined else rings):
            for k in range(len(low)):
                n = (k + 1) % len(low)
                self.face(low[k], low[n], high[n], high[k])
        if caps and not joined:
            for ring in (rings[0], rings[-1]):
                self.fan(ring)
        return self

    def fan(self, ring, tone=None, mark=(0.0, 0.0)):
        middle = self.at(np.mean([self.points[i] for i in ring], axis=0), self.tones[ring[0]] if tone is None else tone, mark)
        for k in range(len(ring)):
            self.face(middle, ring[k], ring[(k + 1) % len(ring)])

    def stitch(self, one, two, about):
        """Fills the ground between two closed lines of (angle, vertex) round the same middle."""
        first, second = sorted(one), sorted(two)
        i = j = 0
        while i < len(first) or j < len(second):
            a, b = first[i % len(first)], second[j % len(second)]
            nexts = [line[(k + 1) % len(line)][0] + math.tau * ((k + 1) // len(line)) if k < len(line) else math.inf for line, k in ((first, i), (second, j))]
            if nexts[0] <= nexts[1]:
                self.face(a[1], first[(i + 1) % len(first)][1], b[1])
                i += 1
            else:
                self.face(a[1], second[(j + 1) % len(second)][1], b[1])
                j += 1

    def settled(self):
        """The faces, all turned the same way and out of the body."""
        edges = collections.defaultdict(list)
        for f, face in enumerate(self.faces):
            for a, b in ((face[0], face[1]), (face[1], face[2]), (face[2], face[0])):
                edges[min(a, b), max(a, b)].append((f, a < b))
        for edge, held in edges.items():
            if len(held) != 2:
                raise ValueError(f"hobbit_parts: an open or doubled edge at {self.points[edge[0]]} {self.points[edge[1]]}, {len(held)} faces")
        near = collections.defaultdict(list)
        for one, two in edges.values():
            near[one[0]].append((two[0], one[1] == two[1]))
            near[two[0]].append((one[0], one[1] == two[1]))
        points, turned, made = np.array(self.points), {}, []
        for start in range(len(self.faces)):
            if start in turned:
                continue
            turned[start], held, queue = False, [start], [start]
            while queue:
                f = queue.pop()
                for other, same in near[f]:
                    if other not in turned:
                        turned[other] = turned[f] ^ same
                        held.append(other)
                        queue.append(other)
            faces = np.array([self.faces[f][::-1] if turned[f] else self.faces[f] for f in held])
            corners = points[faces] - points[faces[0][0]]
            volume = np.einsum("ij,ij->", corners[:, 0], np.cross(corners[:, 1], corners[:, 2]))
            made.append(faces[:, ::-1] if volume < 0 else faces)
        return np.concatenate(made)

    def rows(self):
        faces, points = self.settled(), np.array(self.points)
        corners = points[faces]
        flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        area = np.linalg.norm(flat, axis=1)
        way = flat / np.maximum(area, 1e-12)[:, None]
        around = collections.defaultdict(list)
        for f, face in enumerate(faces):
            for v in face:
                around[v].append(f)
        limit, found, rows, order = math.cos(math.radians(self.smooth)), {}, [], []
        for f, face in enumerate(faces):
            along = {}
            if all(v in self.laid for v in face):
                most = max(self.laid[v][0] for v in face)
                along = {v: self.laid[v][0] + self.about * (most - self.laid[v][0] > self.about / 2) for v in face}
            for v in face:
                held = [g for g in around[v] if way[g] @ way[f] > limit] or [f]
                normal = flat[held].sum(axis=0)
                size = np.linalg.norm(normal)
                normal = normal / size if size > 1e-12 else np.array((0.0, 1.0, 0.0))
                if normal @ way[f] <= 0:
                    normal = way[f] if area[f] > 1e-12 else normal
                if self.lifted and way[f][1] > -0.3:
                    normal = way[f] * 0.4 + np.array((0.0, 1.0, 0.0))
                    normal = normal / np.linalg.norm(normal)
                key = (v, tuple(np.round(normal, 3)), round(along.get(v, -1.0), 3))
                if key not in found:
                    found[key] = len(rows)
                    p = points[v]
                    side = int(np.argmax(np.abs(normal)))
                    uv = (self.laid[v][1], along[v]) if along else {0: (p[2], -p[1]), 1: (p[0], p[2]), 2: (p[0], -p[1])}[side]
                    rows.append((*p, *normal, *np.clip(self.tones[v], 0.0, 1.0), 1.0, *uv, *self.marks[v]))
                order.append(found[key])
        return np.array(rows, float), np.array(order, np.uint32).reshape(-1, 3)


def glb(name, solids, finish=""):
    data, views, accessors, primitives, looks = b"", [], [], [], []
    for surface in SURFACES:
        held = [solid.rows() for solid in solids if solid.surface == surface]
        if not held:
            continue
        rows, order, base = np.concatenate([r for r, _ in held]), [], 0
        for r, o in held:
            order.append(o + base)
            base += len(r)
        spots = rows[:, 0:3].astype("<f4")
        blocks = [("POSITION", spots, 5126, "VEC3", {"min": spots.min(0).tolist(), "max": spots.max(0).tolist()}), ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}),
                  ("COLOR_0", np.round(rows[:, 6:10] * 255).astype("u1"), 5121, "VEC4", {"normalized": True}), ("TEXCOORD_0", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {}),
                  ("TEXCOORD_1", rows[:, 12:14].astype("<f4"), 5126, "VEC2", {}), ("", np.concatenate(order).astype("<u4").reshape(-1), 5125, "SCALAR", {})]
        held_by = {}
        for said, values, kind, shape, extra in blocks:
            views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962 if said else 34963})
            accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **extra})
            held_by[said] = len(accessors) - 1
            data += values.tobytes()
        order_at = held_by.pop("")
        primitives.append({"attributes": held_by, "indices": order_at, "material": len(looks)})
        looks.append({"name": METALS.get(surface, finish) if finish else surface, "pbrMetallicRoughness": {"baseColorFactor": [0.7, 0.7, 0.65, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
    doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": primitives}], "materials": looks, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data
    return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks


def outline(spec, steps=20):
    """The line of an opening round its middle: points (x, y) and the way out at each; its foot lies at -high / 2."""
    half, high, kind = spec["half"], spec["high"], spec["kind"]
    foot = -high / 2
    centre = 0.0 if kind == "circle" else high / 2 - half
    spots = []
    if kind == "headed":
        spots = [(half, foot), *((half * math.cos(t), centre + half * math.sin(t)) for t in np.linspace(0.0, math.pi, steps)), (-half, foot)]
    elif kind == "round":
        start = -math.acos(math.sqrt(max(0.0, 1.0 - ((foot - centre) / half) ** 2)))
        spots = [(half * math.cos(t), centre + half * math.sin(t)) for t in np.linspace(start, math.pi - start, steps + 4)]
    else:
        spots = [(half * math.cos(t), half * math.sin(t)) for t in np.linspace(0.0, math.tau, steps, endpoint=False)]
    points = np.array(spots)
    before, after = points - np.roll(points, 1, axis=0), np.roll(points, -1, axis=0) - points
    ways = []
    for one, two in zip(before, after, strict=True):
        a, b = (np.array((v[1], -v[0])) / max(np.linalg.norm(v), 1e-9) for v in (one, two))
        ways.append((a + b) / max(1.0 + a @ b, 0.5))
    return points, np.array(ways)


class Walls:
    def __init__(self, table, block, coarse=False, arc=6):
        self.openings, self.block, self.coarse, self.arc = table["openings"], block, coarse, arc
        self.half, self.corner = block["half"], block["corner"]
        self.top = block["eave"] + 0.32
        self.made = Solid("body")
        self.marks = self.heights()

    def bays(self, side):
        return [] if self.coarse else sorted(self.block.get(side, []), key=lambda bay: bay[1])

    def heights(self):
        marks = set()
        for side in SIDES:
            for name, _, sill in self.bays(side):
                marks |= {round(sill - MARGIN, 3) + 0.0, round(sill + self.openings[name]["high"] + MARGIN, 3)}
        marks.add(SUNK)
        marks |= {mark for mark in (0.0, 0.3, 0.75, self.block["eave"] - 0.35) if all(abs(mark - other) > 0.26 for other in marks)}
        kept = []
        for mark in sorted(marks):
            if not kept or mark - kept[-1] > 0.02:
                kept.append(mark)
        return kept

    def frame(self, side):
        a, b = self.half
        middle, along, out = {"front": ((0, b), (1, 0), (0, 1)), "east": ((a, 0), (0, -1), (1, 0)), "back": ((0, -b), (-1, 0), (0, -1)), "west": ((-a, 0), (0, 1), (-1, 0))}[side]
        return np.array(middle, float), np.array(along, float), np.array(out, float), (a if side in ("front", "back") else b)

    def tone(self, y, top):
        shade = 1.0 - 0.34 * smoothstep(top - 0.95, top - 0.25, y)
        return np.ones(3) * shade * (1.0 - smoothstep(0.55, 0.0, y)) + MOSSY * shade * smoothstep(0.55, 0.0, y) if y < 0.55 else np.ones(3) * shade

    def spot(self, base, out, y, depth=0.0):
        lean = 0.12 * max(0.0, 1.0 - max(y, 0.0) / 0.95) ** 2
        flat = base + out * (lean - depth)
        return self.made.at((flat[0], y, flat[1]), self.tone(y, self.lift(base, out)) * (1.0 - 0.45 * min(1.0, depth / REVEAL)))

    def lift(self, base, out):
        return self.top + brow(self.block, self.openings, base[0], base[1], 0.0)

    def build(self):
        posts, spans = [], []
        for side in SIDES:
            middle, along, out, reach = self.frame(side)
            sign = 1.0 if side in ("front", "west") else -1.0
            stops = [(-reach + self.corner, None)]
            for name, at, sill in sorted(self.bays(side), key=lambda bay: sign * bay[1]):
                wide = self.openings[name]["half"] + MARGIN
                stops += [(sign * at - wide, (name, sill, sign * at)), (sign * at + wide, None)]
            stops.append((reach - self.corner, None))
            plain = [stops[0]]
            for (low, bay), (high, after) in pairwise(stops):
                bowed = side == "front" and any(name.startswith("door") for name, _, _ in self.block.get("front", []))
                gap = (1.0 if bowed else math.inf) if self.coarse else 1.6 if self.arc == 6 else 3.2 if bowed else math.inf
                count = 1 if bay else max(1, math.ceil((high - low) / gap))
                plain += [(low + (high - low) * i / count, None) for i in range(1, count)] + [(high, after)]
            for at, bay in plain:
                posts.append((middle + along * at, out))
                spans.append((bay, middle, along, out))
            _, _, turn, _ = self.frame(SIDES[(SIDES.index(side) + 1) % 4])
            centre = middle + along * (reach - self.corner) - out * self.corner
            count = self.arc
            for i in range(1, count):
                t = math.pi / 2 * i / count
                way = out * math.cos(t) + turn * math.sin(t)
                posts.append((centre + way * self.corner, way))
                spans.append((None, middle, along, out))
        columns = [[self.spot(base, out, y) for y in self.marks] + [self.spot(base, out, self.lift(base, out))] for base, out in posts]
        for k, column in enumerate(columns):
            following, (bay, middle, along, out) = columns[(k + 1) % len(columns)], spans[k]
            low = high = -1
            if bay:
                name, sill, at = bay
                low = min(range(len(self.marks)), key=lambda i: abs(self.marks[i] - (sill - MARGIN)))
                high = min(range(len(self.marks)), key=lambda i: abs(self.marks[i] - (sill + self.openings[name]["high"] + MARGIN)))
                self.niche(column[low:high + 1], following[low:high + 1], name, sill, at, middle, along, out)
            for i in range(len(column) - 1):
                if not low <= i < high:
                    self.made.face(column[i], following[i], following[i + 1], column[i + 1])
        self.made.fan([column[0] for column in columns])
        self.made.fan([column[-1] for column in columns])
        return self.made

    def niche(self, left, right, name, sill, at, middle, along, out):
        spec, made = self.openings[name], self.made
        centre = sill + spec["high"] / 2
        points, _ = outline(spec, 12 if self.arc == 6 else 6)
        def flat(depth):
            return [self.spot(middle + along * (at + x), out, centre + y, depth) for x, y in points]
        def turned(ids):
            rows = []
            for v in ids:
                p = np.array(made.points[v])
                rows.append((math.atan2(p[1] - centre, (np.array((p[0], p[2])) - middle) @ along - at), v))
            return rows
        front, deep = flat(0.0), flat(REVEAL)
        made.stitch(turned(front), turned(list(dict.fromkeys(left + right))), None)
        made.loft([front, deep], caps=False)
        made.fan(deep)

    def passage(self, near, far, name, sill, at, depth):
        """A doorway that runs through a straight wall: no back of a niche stands behind its leaf."""
        spec, made = self.openings[name], self.made
        centre = sill + spec["high"] / 2
        points, _ = outline(spec, 12 if self.arc == 6 else 6)
        def turned(ids):
            return [(math.atan2(made.points[v][1] - centre, made.points[v][0] - at), v) for v in ids]
        rings = [[made.at((at + x, centre + y, -deep), np.ones(3) * (1.0 - 0.75 * deep / depth)) for x, y in points] for deep in (0.0, REVEAL, depth)]
        made.stitch(turned(rings[0]), turned(list(dict.fromkeys(near))), None)
        made.loft(rings, caps=False)
        made.stitch(turned(rings[-1]), turned(list(dict.fromkeys(far))), None)


def brow(block, openings, x, z, inset):
    """How far the eave rises over the doors of a block, `inset` metres up the slope."""
    lift = 0.0
    for name, at, sill in block.get("front", []):
        need = sill + openings[name]["high"] + 0.55 - block["eave"]
        if name.startswith("door") and need > 0.0 and z > 0.0:
            reach = openings[name]["half"] + 0.75
            lift += need * math.exp(-abs((x - at) / reach) ** 3.0) * (1.0 - smoothstep(0.0, 2.6, inset))
    return lift


def loaf(block, openings, turf, level=NEAR):
    """A roof of straw or turf over a rounded house: one closed body, its rings running in from the eave."""
    coarse = level == FAR
    a, b = block["half"][0] + OVERHANG, block["half"][1] + OVERHANG
    short, long = min(a, b), max(a, b)
    deep, rise, steep = short - 0.35, block["rise"], block["steep_ends"]
    lot = random.Random(str(block["at"]))
    waves = [(lot.uniform(0.6, 1.7), lot.uniform(0.6, 1.7), lot.uniform(0.0, 6.0)) for _ in range(4)]
    made = Solid("body", smooth=62.0 if turf else 50.0)
    arc = {NEAR: 5, MIDDLE: 3, FAR: 3}[level]
    least = {NEAR: 2.8, MIDDLE: 8.0, FAR: 5.0}[level]
    doors = any(name.startswith("door") for name, _, _ in block.get("front", []))
    each = [max(1, math.ceil(2 * (half - block["corner"]) / gap)) for half, gap in zip((block["half"][1], block["half"][0]) * 2, (least, least, least, min(least, {NEAR: 0.9, FAR: 1.0}.get(level, 1.8)) if doors else least), strict=True)]
    slope = math.hypot(deep, rise)

    def ring(inset, up, drop=0.0, proud=0.0, shade=1.0, mark=None):
        inset -= proud
        share = inset / deep
        ends = inset * steep
        ha, hb = (a - inset, b - ends) if a < b else (a - ends, b - inset)
        first = block["corner"] + OVERHANG
        least = min(ha, hb)
        r = min(least * 0.985, first + (least * 0.95 - first) * smoothstep(0.0, short * 0.5, inset))
        r = max(r, 0.02)
        spots = []
        for (cx, cz), turn in (((ha - r, hb - r), 0.0), ((ha - r, r - hb), 1.0), ((r - ha, r - hb), 2.0), ((r - ha, hb - r), 3.0)):
            for i in range(arc + 1):
                t = math.pi / 2 * (turn + i / arc)
                spots.append(((cx + r * math.sin(t), cz + r * math.cos(t)), i == arc))
        made_ring = []
        for k, ((x, z), last) in enumerate(spots):
            ahead = spots[(k + 1) % len(spots)][0]
            count = each[k // (arc + 1)] if last else 1
            for i in range(count):
                px, pz = x + (ahead[0] - x) * i / count, z + (ahead[1] - z) * i / count
                lump = 0.0 if coarse else sum(math.sin(px * u + pz * v + w) for u, v, w in waves) * (0.03 if turf else 0.018) * min(1.0, 0.4 + inset)
                sag = 0.14 * share * (1.0 - (abs(px if a >= b else pz) / long) ** 2)
                y = block["eave"] + rise * (share + 0.13 * math.sin(math.pi * min(1.0, max(0.0, share)))) + brow(block, openings, px, pz, max(0.0, inset)) + lump - sag * (inset > 0) + up - drop
                grain = 1.0 if coarse else 0.94 + 0.09 * math.sin(k * 12.9 + i * 78.2 + share * 37.7)
                if turf:
                    grain = grain * meadow(px + block["at"][0], pz + block["at"][1])
                made_ring.append(made.at((px, y, pz), np.ones(3) * shade * grain, mark or (max(0.0, share * slope) + 0.01, max(0.0, (1.0 - share) * slope))))
        return made_ring

    under = [ring(OVERHANG + 0.22, 0.0, 0.5, shade=0.45), *([] if coarse else [ring(0.24, 0.0, THICK + 0.13, shade=0.5)]), ring(0.05, 0.0, THICK * 0.8, shade=0.62), ring(0.0, 0.0, THICK * 0.4, shade=0.8)]
    over = [ring(0.09, 0.0, -0.02, shade=0.98)]
    laid = not turf and level != FAR
    courses = round(slope / COURSE) if laid else {NEAR: round(slope / 0.9), MIDDLE: 3, FAR: 2}[level]
    for k in range(1, courses):
        inset = deep * k / courses
        if laid:
            over.append(ring(inset - 0.035, 0.0, shade=0.7))
            over.append(ring(inset, 0.075, shade=1.0))
        else:
            over.append(ring(inset, 0.0, shade=1.0 if turf else 0.93))
    over.append(ring(deep, 0.0))
    made.loft([*under, *over])
    made.over, made.rim = over, over[0]
    if not turf:
        steps = 1.0
        for ring_ids in (over[0], over[len(over) // 3]):
            girth = np.array([made.points[v] for v in ring_ids])[:, [0, 2]]
            steps = steps * np.sqrt(np.linalg.norm(np.roll(girth, -1, axis=0) - girth, axis=1))
        made.about = STRAW * round(steps.sum() / STRAW)
        starts = np.concatenate([[0.0], np.cumsum(steps)[:-1]]) * made.about / steps.sum()
        for ring_ids, hang in (*zip(under, (0.95, 0.5, 0.26, 0.12) if len(under) == 4 else (0.95, 0.26, 0.12), strict=True), *((ring_ids, 0.0) for ring_ids in over)):
            made.laid |= {v: (starts[k], made.marks[v][1] + hang) for k, v in enumerate(ring_ids)}
    return made


def meadow(x, z):
    """The uneven tone of grass: lush, dry and mossy patches that run into each other."""
    lush = 0.5 + 0.5 * math.sin(1.1 * x + 1.7 * math.sin(0.8 * z + 0.4)) * math.cos(0.9 * z + 1.3 * math.sin(0.7 * x))
    dry = smoothstep(0.55, 1.0, 0.5 + 0.5 * math.sin(2.3 * x - 1.9 * z + 1.4 * math.sin(1.3 * x + 0.9)))
    return np.array((0.72 + 0.1 * lush + 0.18 * dry, 0.8 + 0.12 * lush + 0.04 * dry, 0.6 + 0.12 * (1.0 - lush)))


def blades(name, spots):
    """Tufts of grass on given spots, (place, way the turf looks): each blade a thin closed spike that bends outward."""
    lot, made = random.Random(name), []
    for place, out in spots:
        grown = Solid("body", smooth=80.0)
        grown.lifted = True
        tone = meadow(place[0], place[2]) * lot.uniform(0.8, 1.12)
        side = np.array((out[2], 0.0, -out[0]))
        full = lot.random() ** 1.6
        for _ in range(8 + round(6 * full)):
            foot = np.array(place) + side * lot.uniform(-0.1, 0.1) * (1.0 + full) + np.array(out) * lot.uniform(-0.12, 0.03)
            high, lean, wide = lot.uniform(0.07, 0.16) * (1.0 + 1.1 * full), lot.uniform(0.02, 0.12) * (1.0 + full), lot.uniform(0.012, 0.02)
            tip = foot + np.array((0.0, high, 0.0)) + np.array(out) * lean + side * lot.uniform(-0.06, 0.06)
            low = [grown.at(foot + side * wide * a + np.array(out) * wide * b - np.array((0.0, 0.05, 0.0)), tone) for a, b in ((-1.0, -0.4), (1.0, -0.4), (0.0, 1.0))]
            top = grown.at(tip, np.minimum(tone * 1.12, 1.0))
            for k in range(3):
                grown.face(low[k], low[(k + 1) % 3], top)
            grown.face(*low)
        made.append(grown)
    return made


def ridge_line(block):
    a, b = block["half"][0] + OVERHANG, block["half"][1] + OVERHANG
    deep = min(a, b) - 0.35
    return max(a, b) - deep * block["steep_ends"] - 0.1, block["eave"] + block["rise"] - 0.12, a >= b


def comb(block, level=NEAR, highest=math.inf):
    """The straw laid over the ridge; `highest` is the height it may not pass."""
    reach, top, along_x = ridge_line(block)
    made, rings = Solid("trim", smooth=45.0), []
    count = 2 if level == FAR else 2 * max(3, round(reach / 0.66))
    kept = {NEAR: range(8), MIDDLE: (0, 2, 3, 4, 6, 7), FAR: (0, 2, 4, 6, 7)}[level]
    for i in range(count + 1):
        x = -reach - 0.12 + (2 * reach + 0.24) * i / count
        proud = 0.5 if level == FAR else i % 2
        wide, fall = 0.62 + 0.13 * proud, 0.5 + 0.13 * proud
        close = 0.8 if i in (0, count) else 1.0
        line = [(-wide, -fall), (-wide * 0.86, -fall + 0.16), (-0.3, 0.1), (0.0, 0.24), (0.3, 0.1), (wide * 0.86, -fall + 0.16), (wide, -fall), (0.0, -0.45)]
        sag = 0.14 * (x / (reach + OVERHANG)) ** 2
        ring = []
        for k in kept:
            z, y = line[k][0] * close, min(highest, top + sag + line[k][1] * close)
            ring.append(made.at((x, y, z) if along_x else (z, y, -x), np.ones(3) * (0.72 if k in (0, 6, 7) else 0.98), (-1.0, 0.18 + 0.2 * k)))
        rings.append(ring)
    return made.loft(rings)


def slab(poly, levels, surface="body", tone=(1.0, 1.0, 1.0), put=None, smooth=35.0):
    """A plate over a flat line: (inset towards its middle, height, shade) for each ring from its back to its face."""
    made = Solid(surface, smooth=smooth)
    poly = np.array(poly, float)
    middle = poly.mean(axis=0)
    put = put or (lambda x, y, z: (x, y, z))
    rings = []
    for inset, high, shade in levels:
        ways = middle - poly
        size = np.linalg.norm(ways, axis=1, keepdims=True)
        flat = poly + ways / np.maximum(size, 1e-9) * np.minimum(inset, size * 0.8)
        rings.append([made.at(put(x, y, high), np.array(tone) * shade) for x, y in flat])
    return made.loft(rings)


def border(spec, turns, surface, wide, back, front, tone=(1.0, 1.0, 1.0), steps=16, inner=0.0, wedge=False):
    """A band swept round an opening, closed on itself where it `turns` the whole way; a `wedge` has no outer side."""
    points, ways = outline(spec, steps)
    made, rings = Solid(surface, tone, 35.0), []
    faced = ((inner, front, 0.95), (wide, front, 1.0))
    section = ((inner + (wide - inner) * 0.7, back, 0.6), *faced) if wedge else ((inner, back, 0.6), *faced, (wide, back, 0.6))
    for (x, y), (wx, wy) in zip(points, ways, strict=True):
        rings.append([made.at((x + wx * off, y + wy * off, z), np.array(tone) * shade) for off, z, shade in section])
    return made.loft(rings, joined=turns)


def stones(spec, name, foot, level=NEAR):
    """The blocks round an opening over the plain band that stands for them far away, and the long one under it."""
    lot, made = random.Random(name), []
    door, bent = name.startswith("door"), spec["kind"] == "circle"
    band = 0.25 if door else 0.17
    if level != NEAR:
        made.append(border(spec, bent, "trim", band + 0.035, -0.2 if door else -0.1, 0.07, steps=8 if bent else 6, inner=-0.02))
    elif door:
        made.append(border(spec, bent, "trim", band, -0.2, 0.05, steps=9))
    if foot:
        reach, low = spec["half"] + (0.3 if spec["kind"] != "round" else 0.14), -spec["high"] / 2
        box = [(-reach, low - 0.15), (reach, low - 0.15), (reach, low + 0.004), (-reach, low + 0.004)]
        made.append(slab(box, ((0.0, -0.3, 0.6), (0.0, 0.17, 0.9), (0.025, 0.2, 1.0)), "trim"))
    if level != NEAR:
        return made
    points, ways = outline(spec, 33)
    if spec["kind"] == "circle":
        points, ways = np.vstack([points, points[:1]]), np.vstack([ways, ways[:1]])
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    count = 10 if spec["kind"] == "circle" else round(lengths[-1] / (0.43 if door else 0.5)) | 1
    marks = [lengths[-1] * i / count for i in range(count + 1)]
    marks = [m + (lot.uniform(-0.045, 0.045) if 0 < i < count else 0.0) for i, m in enumerate(marks)]
    def on(s, off):
        k = min(int(np.searchsorted(lengths, s, "right")) - 1, len(points) - 2)
        t = (s - lengths[k]) / max(lengths[k + 1] - lengths[k], 1e-9)
        way = ways[k] + (ways[k + 1] - ways[k]) * t
        way = way / np.linalg.norm(way)
        return points[k] + (points[k + 1] - points[k]) * t + way * off
    for k, (low, high) in enumerate(pairwise(marks)):
        wide = band + 0.07 * (k % 2) + lot.uniform(-0.02, 0.02)
        low, high = low + 0.008, high - 0.008
        half = [(low + high) / 2] if bent else []
        spots = [*(on(s, -0.02) for s in (low, *half, high)), *(on(s, wide) for s in (high, *half, low))]
        shade = lot.uniform(0.84, 1.0)
        face = 0.075 + lot.uniform(-0.012, 0.02)
        rings = ((0.0, -0.2, 0.55), (0.0, face - 0.03, 0.85), (0.035, face, 1.0)) if door else ((0.0, -0.1, 0.65), (0.03, face, 1.0))
        made.append(slab(spots, rings, "trim", tone=np.ones(3) * shade))
    return made


def bar(low, high, back, front, surface, tone=(1.0, 1.0, 1.0)):
    box = [(low[0], low[1]), (high[0], low[1]), (high[0], high[1]), (low[0], high[1])]
    return slab(box, ((0.0, back, 0.8), (0.006, front, 1.0)), surface, tone)


def rail(low, high, back, front):
    """A bar of a window without the sides nobody sees from afar: its face, and an edge behind it."""
    made, tall = Solid("accent", smooth=35.0), high[1] - low[1] > high[0] - low[0]
    middle = [(low[0] + high[0]) / 2, (low[1] + high[1]) / 2]
    rings = []
    for end in (0, 1):
        if tall:
            y = (low, high)[end][1]
            row = ((low[0], y, front, 1.0), (high[0], y, front, 1.0), (middle[0], y, back, 0.8))
        else:
            x = (low, high)[end][0]
            row = ((x, low[1], front, 1.0), (x, high[1], front, 1.0), (x, middle[1], back, 0.8))
        rings.append([made.at((x, y, z), np.ones(3) * shade) for x, y, z, shade in row])
    made.loft(rings, caps=False)
    for ring in rings:
        made.face(*ring)
    return made


def window(spec, name, level=NEAR):
    made = [*stones(spec, name, spec["kind"] == "headed", level), border({**spec, "half": spec["half"] - 0.085, "high": spec["high"] - 0.17}, True, "accent", 0.1, -0.3, -0.12, steps=(18 if spec["kind"] == "circle" else 9) if level == NEAR else 8 if spec["kind"] == "circle" else 6, wedge=level != NEAR)]
    half, high = spec["half"] - 0.06, spec["high"] / 2 - 0.06
    if level != NEAR:
        return [*made, rail((-0.026, -high), (0.026, high), -0.235, -0.155), rail((-half, -0.026), (half, 0.026), -0.235, -0.15), *([rail((-half, -0.36), (half, -0.32), -0.235, -0.165)] if spec["kind"] == "headed" else [])]
    made += [bar((-0.026, -high), (0.026, high), -0.235, -0.155, "accent"), bar((-half, -0.026), (half, 0.026), -0.235, -0.15, "accent")]
    if spec["kind"] == "headed":
        made.append(bar((-half, -0.36), (half, -0.32), -0.235, -0.165, "accent"))
    return made


def reach_at(points, x):
    """The lowest and highest spot of an opening's line at `x`."""
    found = []
    for (ax, ay), (bx, by) in pairwise([*points, points[0]]):
        if min(ax, bx) - 1e-9 <= x <= max(ax, bx) + 1e-9 and abs(bx - ax) > 1e-9:
            found.append(ay + (by - ay) * (x - ax) / (bx - ax))
    return min(found), max(found)


def knob(front):
    made, rings = Solid("accent", smooth=70.0), []
    for r, z in ((0.1, front - 0.02), (0.1, front + 0.012), (0.045, front + 0.025), (0.035, front + 0.06), (0.075, front + 0.085), (0.088, front + 0.12), (0.07, front + 0.155), (0.03, front + 0.172)):
        rings.append([made.at((r * math.cos(t), r * math.sin(t), z), BRASS) for t in np.linspace(0.0, math.tau, 10, endpoint=False)])
    return made.loft(rings)


def painted(solids, paint):
    for solid in solids:
        solid.tones = [tuple(np.array(tone) * paint) for tone in solid.tones]
    return solids


def leaf(spec, name, paint):
    """A door of upright boards within its opening, two iron straps and the brass knob in its middle."""
    lot, made = random.Random(name), []
    points, _ = outline({**spec, "half": spec["half"] - 0.03, "high": spec["high"] - 0.045}, 28)
    half = spec["half"] - 0.032
    marks = np.linspace(-half, half, 9)
    for low, high in pairwise(marks):
        xs = np.linspace(low + 0.006, high - 0.006, 3)
        spans = [reach_at(points, x) for x in xs]
        line = [(x, span[0]) for x, span in zip(xs, spans, strict=True)] + [(x, span[1]) for x, span in reversed(list(zip(xs, spans, strict=True)))]
        shade = lot.uniform(0.84, 1.0)
        made.append(slab(line, ((0.0, -0.05, 0.6), (0.0, 0.052, 0.5), (0.012, 0.065, 1.0)), tone=np.ones(3) * shade))
    made.append(slab([(x * 0.985, y * 0.985) for x, y in points], ((0.0, -0.06, 0.3), (0.0, 0.035, 0.3))))
    painted(made, paint)
    straps = []
    for y in (-0.52, 0.52):
        span = math.sqrt(max(0.0, half ** 2 - y ** 2)) - 0.1 if spec["kind"] == "round" else half - 0.05
        line = [(-span, y - 0.045), (span * 0.72, y - 0.03), (span * 0.86, y - 0.07), (span * 0.97, y), (span * 0.86, y + 0.07), (span * 0.72, y + 0.03), (-span, y + 0.045)]
        straps.append(slab(line, ((0.0, 0.04, 0.8), (0.0, 0.08, 0.9), (0.008, 0.087, 1.0)), "trim"))
    return [*made, *painted(straps, IRON), knob(0.065)]


def carved_leaf(spec, paint):
    """The oak door of the largest house: mouldings that follow its line, a flower of eight leaves round the brass knob."""
    points, _ = outline({**spec, "half": spec["half"] - 0.03, "high": spec["high"] - 0.045}, 30)
    angles, count = np.unwrap(np.arctan2(points[:, 1], points[:, 0])), 44
    turns, reaches = np.linspace(0.0, math.tau, count, endpoint=False), []
    for t in turns:
        way, met = np.array((math.cos(t), math.sin(t))), []
        for one, two in pairwise([*points, points[0]]):
            along = np.linalg.solve(np.column_stack((way, one - two)), one) if abs(way[0] * (one - two)[1] - way[1] * (one - two)[0]) > 1e-9 else (0.0, 9.0)
            if along[0] > 0 and -1e-9 <= along[1] <= 1.0 + 1e-9:
                met.append(way * along[0])
        reaches.append(met[0])
    line = np.array(reaches)
    for k in (0, len(points) - 1):
        line[round((angles[k] % math.tau) / math.tau * count) % count] = points[k]
    made = Solid("body", smooth=50.0)
    def carve(p, share):
        r, t = math.hypot(*p), math.atan2(p[1], p[0])
        z, shade = 0.0, 1.0
        for at in (0.9, 0.78):
            z += 0.035 * math.exp(-((share - at) / 0.022) ** 2)
        shade -= 0.4 * math.exp(-((share - 0.84) / 0.03) ** 2)
        if share < 0.74:
            petal = abs(math.cos(4.0 * t))
            edge = 0.18 + 0.48 * petal ** 1.3
            raised = smoothstep(edge + 0.03, edge - 0.05, r)
            z += 0.085 * raised * (0.45 + 0.55 * petal)
            shade *= 0.42 + 0.58 * raised
            shade -= 0.2 * math.exp(-((r - edge - 0.02) / 0.045) ** 2)
        return z, max(0.4, shade)
    rings = [[made.at((x, y, -0.06), np.ones(3) * 0.4) for x, y in line], [made.at((x, y, 0.04), np.ones(3) * 0.6) for x, y in line]]
    for share in (0.985, 0.94, 0.9, 0.86, 0.78, 0.74, 0.65, 0.54, 0.43, 0.3, 0.16):
        rings.append([made.at((p[0], p[1], 0.05 + z), np.ones(3) * shade) for p in line * share for z, shade in (carve(p, share),)])
    return [*painted([made.loft(rings)], paint), knob(0.085)]


def rounded(half_a, half_b, r, arc=3):
    return [(sx * (half_a - r) + r * math.cos(t), sy * (half_b - r) + r * math.sin(t)) for (sx, sy), turn in (((1, 1), 0), ((-1, 1), 1), ((-1, -1), 2), ((1, -1), 3)) for t in np.linspace(turn * math.pi / 2, (turn + 1) * math.pi / 2, arc + 1)]


def stack(high, level=NEAR):
    """A chimney of a stated height above its foot: a stout body leaning in, a stone cap and a clay pot."""
    up = lambda x, y, z: (x, z, -y)
    arc = 2 if level == NEAR else 1
    base = rounded(0.52, 0.44, 0.16, arc)
    body = slab(base, ((0.0, 0.0, 0.8), (0.0, high * 0.3, 0.95), (0.05, high * 0.72, 1.0), (0.075, high - 0.3, 0.85)), "body", put=up)
    cap = slab(rounded(0.56, 0.48, 0.16, arc), ((0.05, high - 0.36, 0.7), (0.0, high - 0.3, 0.9), (0.0, high - 0.17, 1.0), (0.1, high - 0.1, 0.8)), "trim", put=up)
    pots = []
    for x in (-0.2, 0.2):
        made, rings = Solid("accent", smooth=55.0), []
        for r, y, shade in ((0.13, -0.15, 0.8), (0.13, 0.12, 1.0), (0.105, 0.2, 1.0), (0.12, 0.3, 0.9), (0.085, 0.3, 0.5), (0.08, 0.1, 0.12))[:: 1 if level == NEAR else 2]:
            rings.append([made.at((x + r * math.cos(t), high + y, r * math.sin(t)), np.ones(3) * shade) for t in np.linspace(0.0, math.tau, 7 if level == NEAR else 5, endpoint=False)])
        pots.append(made.loft(rings))
    return [body, cap, *pots]


def flight(count, rise, bends=7):
    """Round steps before a door, each a slab with a worn edge; the top one level with the sill."""
    made = []
    for i in range(count):
        wide, deep, top = 1.2 + 0.3 * (count - 1 - i), 0.55 + 0.3 * (count - 1 - i), rise * (i + 1) / count
        line = [(-wide, 0.35), (-wide, -deep * 0.35), *((-wide * math.cos(t), -deep * 0.35 - deep * 0.65 * math.sin(t)) for t in np.linspace(0.0, math.pi, bends + 2)[1:-1]), (wide, -deep * 0.35), (wide, 0.35)]
        shade = 0.93 + 0.05 * (i % 2)
        made.append(slab(line, ((0.0, -0.25, 0.6), (0.0, top - 0.04, 0.72), (0.03, top, 1.0)), "trim", tone=np.ones(3) * shade, put=lambda x, y, z: (x, z, -y)))
    return made


def feet(block, level=NEAR):
    """The sloped feet that lean against a wall."""
    walls, made = Walls({"openings": {}}, {**block, **{side: [] for side in SIDES}}), []
    for side, at in block.get("feet", []):
        middle, along, out, _ = walls.frame(side)
        sign = 1.0 if side in ("front", "west") else -1.0
        base, foot, top = middle + along * at * sign, Solid("body", smooth=50.0), block["eave"] - 0.55
        rings = []
        for y, wide, deep, shade in ((0.0, 0.46, 0.62, 0.8), (0.35, 0.42, 0.54, 0.95), (top * 0.55, 0.35, 0.34, 1.0), (top * 0.88, 0.29, 0.15, 1.0), (top, 0.22, 0.02, 0.95))[:: 1 if level == NEAR else 2]:
            line = [(-wide, -0.25), (-wide, deep * 0.55), (-wide * 0.72, deep * 0.9), (0.0, deep), (wide * 0.72, deep * 0.9), (wide, deep * 0.55), (wide, -0.25)]
            row = []
            for x, z in line:
                flat = base + along * x + out * z
                row.append(foot.at((flat[0], y, flat[1]), (MOSSY if y == 0.0 else np.ones(3)) * shade))
            rings.append(row)
        made.append(foot.loft(rings))
    return made


def moved(solids, at):
    for solid in solids:
        solid.points = [(p[0] + at[0], p[1], p[2] + at[1]) for p in solid.points]
    return solids


def coloured(solid, tone):
    solid.surface, solid.tones = "accent", [tuple(tone)] * len(solid.points)
    return solid


METALS = {"trim": "iron", "accent": "brass"}
CREST = ((0.0, 0.34, 0.0), (-1.3, 0.36, 0.4), (1.3, 0.36, 0.3), (-0.1, 0.54, 0.45))
BRASS, IRON = np.array((1.0, 0.72, 0.3)), np.array((0.09, 0.085, 0.08))
GLASS_FAR = (0.1, 0.13, 0.17)


def openings_of(spec):
    """Every opening of a house: its name, its foot on the outside of the wall, the way it looks."""
    if "bank" in spec:
        return [(name, (at, sill, 0.0), 0.0) for name, at, sill in spec["bank"]["front"]]
    found = []
    for block in spec["blocks"]:
        a, b = block["half"]
        for side, turn in SIDE_TURN.items():
            for name, at, sill in block.get(side, []):
                x, z = {"front": (at, b), "back": (at, -b), "east": (a, at), "west": (-a, at)}[side]
                found.append((name, (x + block["at"][0], sill, z + block["at"][1]), turn))
    return found


def turned(x, z, turn):
    return x * math.cos(turn) + z * math.sin(turn), -x * math.sin(turn) + z * math.cos(turn)


def stood(solids, at, turn=0.0):
    for solid in solids:
        solid.points = [(at[0] + dx, at[1] + p[1], at[2] + dz) for p in solid.points for dx, dz in (turned(p[0], p[2], turn),)]
    return solids


def far_window(spec):
    points, _ = outline(spec, 7)
    return [coloured(slab(points, ((0.0, -0.1, 1.0), (0.0, 0.03, 1.0))), GLASS_FAR)]


def far_stack(high):
    return [slab([(-0.5, -0.42), (0.5, -0.42), (0.5, 0.42), (-0.5, 0.42)], ((0.0, 0.0, 1.0), (0.08, high + 0.1, 0.8)), "body", put=lambda x, y, z: (x, z, -y))]


class Bank:
    """The stone front of a hole: a wall that bends back into the slope at both ends, its top a bow under the turf."""

    def __init__(self, table, spec, level=NEAR):
        self.spec, self.level = spec, level
        self.block = {"half": [spec["half"] + spec["bend"], 0.0], "corner": 0.0, "eave": spec["top"], "front": spec["front"]}
        self.walls = Walls(table, self.block)

    def top(self, x):
        reach = self.spec["half"] + self.spec["bend"]
        return self.spec["foot"] + (self.spec["top"] - self.spec["foot"]) * max(0.0, math.cos(math.pi / 2 * min(1.0, abs(x) / reach) ** 1.5)) ** 0.8

    def line(self, x):
        over = max(0.0, abs(x) - self.spec["half"])
        turn = over / self.spec["bend"] * 1.0
        size = self.spec["bend"] / 1.0
        z = -size * (1.0 - math.cos(turn))
        return np.array((math.copysign(min(abs(x), self.spec["half"]) + size * math.sin(turn), x), z)), np.array((math.copysign(math.sin(turn), x), math.cos(turn)))

    def build(self):
        walls, made = self.walls, self.walls.made
        marks = [mark for mark in walls.marks if mark < self.spec["top"] - 0.25]
        reach = self.spec["half"] + self.spec["bend"]
        stops = [(-reach, None)]
        for name, at, sill in sorted(self.spec["front"], key=lambda bay: bay[1]):
            wide = walls.openings[name]["half"] + MARGIN
            stops += [(at - wide, (name, sill, at)), (at + wide, None)]
        stops.append((reach, None))
        posts = [stops[0]]
        for (low, bay), (high, after) in pairwise(stops):
            count = 1 if bay else max(1, math.ceil((high - low) / {NEAR: 0.6, MIDDLE: 1.1, FAR: 1.2}[self.level]))
            posts += [(low + (high - low) * i / count, None) for i in range(1, count)] + [(high, after)]
        front, back = [], []
        for x, _ in posts:
            base, out = self.line(x)
            top = self.top(x)
            held = self.spec.get("level_to", 0.0) if top > self.spec.get("level_to", 0.0) + 0.1 else 0.0
            share = min(1.0, (top - held) / (marks[-1] + 0.2 - held))
            for rows, depth in ((front, 0.0), (back, 0.75)):
                rows.append([self.spot(base, out, y if 0.0 < held >= y else held + (y - held) * share, depth, top) for y in marks] + [self.spot(base, out, top, depth, top)])
        for k in range(len(posts) - 1):
            bay, low, high, through = posts[k][1], -1, -1, False
            if bay:
                name, sill, at = bay
                low = min(range(len(marks)), key=lambda i: abs(marks[i] - (sill - MARGIN)))
                high = min(range(len(marks)), key=lambda i: abs(marks[i] - (sill + walls.openings[name]["high"] + MARGIN)))
                if through := "hall" in self.spec and name.startswith("door"):
                    walls.passage(front[k][low:high + 1] + front[k + 1][low:high + 1], back[k][low:high + 1] + back[k + 1][low:high + 1], name, sill, at, 0.75)
                else:
                    walls.niche(front[k][low:high + 1], front[k + 1][low:high + 1], name, sill, at, np.zeros(2), np.array((1.0, 0.0)), np.array((0.0, 1.0)))
            for i in range(len(marks)):
                if not low <= i < high:
                    made.face(front[k][i], front[k + 1][i], front[k + 1][i + 1], front[k][i + 1])
                if not (through and low <= i < high):
                    made.face(back[k][i], back[k + 1][i], back[k + 1][i + 1], back[k][i + 1])
            for i in (0, len(marks)):
                made.face(front[k][i], front[k + 1][i], back[k + 1][i], back[k][i])
        for k in (0, len(posts) - 1):
            for i in range(len(marks)):
                made.face(front[k][i], front[k][i + 1], back[k][i + 1], back[k][i])
        return made

    def spot(self, base, out, y, depth, top):
        lean = 0.12 * max(0.0, 1.0 - y / 0.95) ** 2 if depth == 0.0 else 0.0
        flat = base + out * (lean - depth)
        return self.walls.made.at((flat[0], y, flat[1]), self.walls.tone(y, top + 0.1))

    def brow(self, level=NEAR):
        """The turf that lies over the wall's head and hangs before it, and the mound of the hole behind it."""
        reach, made = self.spec["half"] + self.spec["bend"], Solid("body", smooth=60.0)
        rings, tufts, lot = [], [], random.Random("brow")
        for x in np.linspace(-reach, reach, {NEAR: 41, MIDDLE: 17, FAR: 13}[level]):
            base, out = self.line(x)
            top, sway = self.top(x), lot.uniform(-0.02, 0.02) if level == NEAR else 0.0
            row = []
            for off, up, shade in ((-1.5, -0.55, 0.6), (-1.5, 0.12, 1.0), (-0.75, 0.3, 1.0), (0.0, 0.27, 1.0), (0.26 + sway, 0.13, 1.0), (0.33 + sway, -0.03, 0.8), (0.24 + sway, -0.13, 0.5), (0.0, -0.1, 0.4)):
                flat = base + out * off
                row.append(made.at((flat[0], top + up, flat[1]), meadow(*flat) * shade))
            for off, up in ((0.24, 0.13), (-0.1, 0.27)):
                flat = base + out * off
                tufts.append(((flat[0], top + up, flat[1]), (out[0], 0.0, out[1])))
            rings.append(row)
        return [self.hill(level) if "hill" in self.spec else made.loft(rings), *([self.mound(level)] if "mound" in self.spec else []), *(blades("brow", tufts) if level == NEAR else [])]

    def mound(self, level):
        """The hole's own hill: it starts at the wall's back and runs out into the ground on the other sides."""
        reach, (deep, wide, crown) = self.spec["half"] + self.spec["bend"], self.spec["mound"]
        count, steps = {NEAR: (13, 8), MIDDLE: (9, 5), FAR: (9, 4)}[level]
        edge = []
        for x in np.linspace(-reach, reach, count):
            base, out = self.line(x)
            flat = base - out * 0.6
            edge.append((flat[0], self.top(x) + 0.05, flat[1]))
        start = edge[-1][2]
        for t in np.linspace(0.0, math.pi, count + 2)[1:-1]:
            edge.append((wide * math.cos(t) ** 3 * 0.12 + wide * math.cos(t) * 0.88, -0.05, start - (deep + start) * math.sin(t) ** 0.8))
        made, centre = Solid("body", smooth=70.0), (0.0, -deep * 0.42)
        rings = [[made.at((x, -0.35, z), meadow(x, z) * 0.6) for x, _, z in edge]]
        for step in range(steps):
            share = step / steps
            rise = math.sin(math.pi / 2 * share) ** 0.9
            row = []
            for x, y, z in edge:
                px, pz = x + (centre[0] - x) * share, z + (centre[1] - z) * share
                lump = 0.12 * math.sin(1.3 * px + 0.7) * math.sin(1.1 * pz) * min(1.0, 3.0 * share)
                row.append(made.at((px, y + (crown - y) * rise + lump, pz), meadow(px, pz)))
            rings.append(row)
        return made.loft(rings)

    def rim(self, level):
        """The line the turf of a whole hill hangs or ends on, as (place, way out, height of the wall's head, share of bank): along the front,
        past both ends of the wall until it lies in the ground, then round the back."""
        reach, hill, past = self.spec["half"] + self.spec["bend"], self.spec["hill"], 1.25
        front, side, back = {NEAR: (25, 5, 19), MIDDLE: (13, 2, 11), FAR: (9, 2, 9)}[level]
        foot, low = self.spec["foot"], -0.25
        (ex, ez), (ox, oz) = self.line(reach)
        outer = []
        for k in range(1, side + 1):
            share = k / side
            outer.append(((ex + oz * past * share, ez - ox * past * share), (ox, oz), low + (foot - low) * (1.0 - share) ** 1.4, 1.0))
        rows = []
        ends = [reach - gap for gap in ((0.0, 0.1, 0.2) if level == NEAR else (0.0,))]
        for x in [*(-x for x in ends), *np.linspace(0.3 - reach, reach - 0.3, front), *reversed(ends)]:
            base, out = self.line(x)
            rows.append((tuple(base), tuple(out), self.top(x), smoothstep(reach - 0.3, reach, abs(x))))
        (hx, hz), deep, wide = outer[-1][0], hill["deep"] - 0.15, hill["wide"] - 0.3
        knots = np.array([outer[-2][0], (hx, hz), (wide * 0.97, -0.38 * deep), (wide * 0.9, -0.62 * deep), (wide * 0.56, -0.88 * deep), (0.3, -deep),
                          (-wide * 0.6, -0.87 * deep), (-wide * 0.93, -0.6 * deep), (-wide * 0.96, -0.37 * deep), (-hx, hz), (-outer[-2][0][0], outer[-2][0][1])])
        line = []
        for k in range(1, len(knots) - 2):
            a, b, c, d = knots[k - 1:k + 3]
            line += [0.5 * (2 * b + (c - a) * s + (2 * a - 5 * b + 4 * c - d) * s * s + (3 * b - a - 3 * c + d) * s ** 3) for s in np.linspace(0.0, 1.0, 20, endpoint=False)]
        line = np.array([*line, knots[-2]])
        gone = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        behind = []
        for at in np.linspace(0.0, gone[-1], back + 2)[1:-1]:
            spot, near = (np.array([np.interp(at + d, gone, line[:, i]) for i in (0, 1)]) for d in (0.0, 0.05))
            way = near - spot
            behind.append((tuple(spot), tuple(np.array((-way[1], way[0])) / np.linalg.norm(way)), low, 1.0))
        return [*(((-x, z), (-u, v), top, share) for (x, z), (u, v), top, share in reversed(outer)), *rows, *outer, *behind]

    def lie(self):
        """The height of a whole hill's turf over a place: the smoothest sheet through its rim, a strip inside the rim and its long crest."""
        hill, held = self.spec["hill"], []
        for (x, z), (u, v), top, _ in self.rim(NEAR):
            held.append((x, z, top + 0.27))
            if top < 0.0 or top > 0.9 * self.spec["top"]:
                held.append((x - 0.85 * u, z - 0.85 * v, top + 0.27 + (0.5 + 0.03 * x if top < 0.0 else 0.08)))
        held += [(hill["aside"] + across, -hill["deep"] * back, hill["crown"] - down) for across, back, down in hill.get("crest", CREST)]
        spots = np.array(held)
        ground, count = spots[:, :2], len(spots)

        def pull(places):
            far = ((places[:, None] - ground[None]) ** 2).sum(axis=2)
            return np.hstack([far * np.log(np.maximum(far, 1e-12)), np.ones((len(places), 1)), places])

        plate = np.zeros((count + 3, count + 3))
        plate[:count] = pull(ground)
        plate[count:, :count] = plate[:count, count:].T
        weights = np.linalg.solve(plate, np.concatenate([spots[:, 2], np.zeros(3)]))
        return lambda places: self.shouldered(places, pull(places) @ weights)

    def shouldered(self, places, heights):
        """The turf raised to a level shoulder round a chimney's foot, as (x, z, height, reach)."""
        for x, z, level, reach in self.spec["hill"].get("shoulder", []):
            near = np.clip((reach - np.hypot(places[:, 0] - x, places[:, 1] - z)) / (reach * 0.75), 0.0, 1.0)
            heights = heights + np.maximum(0.0, level - heights) * near * near * (3.0 - 2.0 * near)
        return heights

    def hill(self, level):
        """One body of turf: it hangs over the wall's head, closes round both ends of the wall, runs back over a crest set aside from the
        wall's middle and out flat into the ground; behind the door it is hollow."""
        hill, hall, dark = self.spec["hill"], self.spec["hall"], np.array(HALL_TONE)
        deep, aside = hill["deep"], hill["aside"]
        steps = {NEAR: 11, MIDDLE: 7, FAR: 5}[level]
        (door,) = [at for name, at, _ in self.spec["front"] if name.startswith("door")]
        made, rim, lot = Solid("body", smooth=70.0), self.rim(level), random.Random("brow")
        below, lips, heads = [[] for _ in range(3)], [[] for _ in range(4)], []
        for (x, z), (u, v), top, bank in rim:
            held = bank == 0.0 and abs(x - door) < HALL_HALF
            sway = lot.uniform(-0.02, 0.02) if level == NEAR and bank == 0.0 else 0.0
            hang, droop = self.lip(x)
            toe = 0.36 + 0.6 * max(0.0, top + 0.1) ** 1.4
            def at(off, y, tone, x=x, z=z, u=u, v=v):
                return made.at((x + u * off, y, z + v * off), tone)
            def blend(hung, laid, share=bank):
                return [one + (two - one) * share for one, two in zip(hung, laid, strict=True)]
            green = meadow(x, z)
            below[0].append(made.at((x, -0.5, -hall), dark) if held else at(-0.45, -0.5, green * 0.6))
            below[1].append(made.at((x, HALL_TOP, -hall), dark) if held else at(-0.45, -0.42, green * 0.6))
            below[2].append(at(*blend((-0.45, top - 0.35), (-0.2, -0.4)), dark if held else green * 0.4))
            for k, (hung, laid, shade) in enumerate((((0.0, top - 0.1), (toe - 0.1, -0.36), 0.4), ((0.24 * hang + sway, top - 0.13 - droop), (toe, -0.16), 0.5),
                                                    ((0.33 * hang + sway, top - 0.03 - droop), (0.2 + (toe - 0.2) * 0.5, top * 0.52), 0.8), ((0.26 * hang + sway, top + 0.13 - droop * 0.5), (0.14, top + 0.2), 1.0))):
                lips[k].append(at(*blend(hung, laid), green * (shade + (1.0 - shade) * bank)))
            heads.append((x, top + 0.27, z))
        heads = np.array(heads)
        peak, height = np.array((aside, 0.0, -0.4 * deep)), self.lie()
        grid = [heads]
        for step in range(1, steps):
            ring = heads + (peak - heads) * step / (steps - 0.5)
            ring[:, 1] = height(ring[:, [0, 2]]) + self.swell(ring) * min(1.0, 3.0 * step / steps)
            grid.append(ring)
        made.over = below
        return made.loft([*below, *lips, *([made.at(p, meadow(p[0], p[2])) for p in row] for row in grid)])

    def lip(self, x):
        """How much farther the turf hangs out over a place of the front than it did at first, and how much lower."""
        ragged = self.spec["hill"].get("ragged")
        if ragged is None:
            return 1.0, 0.0
        wave = 0.5 + 0.5 * math.sin(2.9 * x + 1.7 * math.sin(1.3 * x + 0.6))
        return ragged[0] + 0.16 * (1.0 - wave), ragged[1] * wave

    def swell(self, places):
        """The uneven lie of old ground over a smooth hill."""
        x, z = places[:, 0], places[:, 2]
        return self.spec["hill"].get("swell", 0.0) * (np.sin(1.7 * x + 0.9 * np.sin(1.1 * z)) * np.sin(1.3 * z + 0.5) + 0.5 * np.sin(3.1 * z - 1.9 * x))

    def floor(self):
        """The boards of the hall one sees through the open door."""
        ((name, at, sill),) = [bay for bay in self.spec["front"] if bay[0].startswith("door")]
        half = self.walls.openings[name]["half"] - 0.05
        return slab([(at - half, -self.spec["hall"]), (at + half, -self.spec["hall"]), (at + half, -REVEAL), (at - half, -REVEAL)],
                    ((0.0, sill - 0.2, 0.5), (0.0, sill, 1.0)), "accent", np.array(HALL_TONE) * 3.0, lambda x, z, y: (x, y, z))


def grown(solid, block):
    """Grass on a turf roof: tufts along its eave and a few strewn over it."""
    lot, rim, spots = random.Random(f"grass {block['at']}"), solid.rim, []
    for one, two in zip(rim, [*rim[1:], rim[0]], strict=True):
        a, b = np.array(solid.points[one]), np.array(solid.points[two])
        for k in range(max(1, round(float(np.linalg.norm(b - a)) / 0.42))):
            spot = a + (b - a) * (k + lot.random()) / max(1, round(float(np.linalg.norm(b - a)) / 0.42))
            out = np.array((spot[0] / block["half"][0] ** 2, 0.0, spot[2] / block["half"][1] ** 2))
            spots.append((spot, out / np.linalg.norm(out)))
    for ring in solid.over[1:-1]:
        for v in ring[:: lot.choice((3, 4))]:
            spot = np.array(solid.points[v])
            out = np.array((spot[0], 0.0, spot[2]))
            spots.append((spot, out / max(np.linalg.norm(out), 1e-6)))
    return blades(str(block["at"]), spots)


def walls_of(table, house, level):
    spec, openings, made = table["houses"][house], table["openings"], []
    if spec.get("front") == "timber":
        from tools.house_lab import hobbit_front
        return hobbit_front.walls(table, spec, level)
    if "bank" in spec:
        made.append(Bank(table, spec["bank"] if level != FAR else {**spec["bank"], "front": []}, level).build())
        if "hall" in spec["bank"] and level != FAR:
            made.append(Bank(table, spec["bank"], level).floor())
    for block in spec.get("blocks", []):
        body = Walls(table, block, level == FAR, {NEAR: 6, MIDDLE: 3, FAR: 3}[level]).build()
        made += moved([body, *(feet(block, level) if level != FAR else [])], block["at"])
    for name, at, turn in openings_of(spec):
        shape = openings[name]
        door = name.startswith("door")
        held = (stones(shape, name, True, level) if door else window(shape, name, level)) if level != FAR else [] if door else far_window(shape)
        made += stood(held, (at[0], at[1] + shape["high"] / 2, at[2]), turn)
        if door:
            made += stood(flight(1 if level == FAR else spec["steps"], at[1], {NEAR: 7, MIDDLE: 3, FAR: 3}[level]), (at[0], 0.0, at[2]), turn)
    for x, z, high in spec["chimneys"]:
        made += moved(far_stack(high) if level == FAR else [solid for solid in stack(high, level) if solid.surface != "accent"], (x, z))
    return made


def roof_of(table, house, level):
    spec, made = table["houses"][house], []
    turf = table["looks"][spec["look"]]["roof"][0] == "turf"
    if "bank" in spec:
        made += Bank(table, {**spec["bank"], "front": [bay for bay in spec["bank"]["front"] if "hall" in spec["bank"] and bay[0].startswith("door")]}, level).brow(level)
    if spec.get("front") == "timber":
        from tools.house_lab import hobbit_front
        made += hobbit_front.weeds(table, spec, level) + hobbit_front.soil(table, spec, level)
    bodies = [(block, loaf(block, table["openings"], turf, level)) for block in spec.get("blocks", [])]
    highest = max((point[1] for _, body in bodies for point in body.points), default=0.0) if level == FAR else math.inf
    for block, body in bodies:
        extra = [comb(block, level, highest)] if not turf else grown(body, block) if level == NEAR else []
        made += moved([body, *extra], block["at"])
    for x, z, high in spec["chimneys"] if level != FAR else []:
        made += moved([solid for solid in stack(high, level) if solid.surface == "accent"], (x, z))
    return made


def glass_of(table, house):
    made = []
    for name, at, turn in openings_of(table["houses"][house]):
        if name.startswith("window"):
            shape = table["openings"][name]
            points, _ = outline({**shape, "half": shape["half"] - 0.05, "high": shape["high"] - 0.1}, 12 if shape["kind"] == "circle" else 6)
            made += stood([slab(points, ((0.0, -0.33, 1.0), (0.0, -0.21, 1.0)))], (at[0], at[1] + shape["high"] / 2, at[2]), turn)
    return made


def parts(table):
    from tools.house_lab import hobbit_front
    made = {}
    for house, spec in table["houses"].items():
        for level in LEVELS:
            made[f"{house}-walls-{level}"] = walls_of(table, house, level)
            made[f"{house}-roof-{level}"] = roof_of(table, house, level)
        made[house + "-glass"] = glass_of(table, house)
        door = next(name for name, _, _ in openings_of(spec) if name.startswith("door"))
        paint = np.array(spec["paint"])
        made[house + "-leaf"] = hobbit_front.leaf(table["openings"][door], spec["hewn"].get("seed", "")) if spec.get("front") == "timber" else carved_leaf(table["openings"][door], paint) if door == "door-carved" else leaf(table["openings"][door], house, paint)
    return made


def round_way():
    """The doorway a hand line gives a hobbit home's side, whose opening the bake takes for the way, and the round leaf of both faces that fills it, once in each finish of the homes' fronts."""
    from tools.house_lab import hobbit_front
    half, high, wide, tall, deep = 1.0, 2.0, 2.1, 4.15, 0.64
    panel = Solid(smooth=20.0)
    bows = [(half * math.cos(t), high - half + half * math.sin(t)) for t in np.linspace(math.pi, 0.0, 33)]
    low = [(-wide, 0.0), (-half, 0.0), *bows, (half, 0.0), (wide, 0.0)]
    panel.loft([[panel.at(spot) for spot in ((x, y, deep), (x, y, -deep), (x, tall, -deep), (x, tall, deep))] for x, y in low])
    spec = {"kind": "round", "half": half + 0.027, "high": high + 0.04}
    body = hobbit_front.two_faced_leaf(spec, "round way")
    return {"gate": ([panel], "bree_timber"), **{f"door-leaf{name}": (body, f"hobbit_leaf{name.replace('-', '_')}") for name in WAY_LEAVES}}


def main():
    parser = argparse.ArgumentParser(description="Makes the hobbit houses' parts in assets/house_parts/hobbit from data/house_kit/hobbit_houses.json")
    parser.add_argument("--out", type=Path, default=FOLDER)
    parser.add_argument("--ways", type=Path, default=WAYS)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name, solids in parts(json.loads(TABLE.read_text(encoding="utf-8"))).items():
        (args.out / f"{name}.glb").write_bytes(glb(name, solids))
        print(f"{name}: {sum(len(solid.faces) for solid in solids)} triangles")
    args.ways.mkdir(parents=True, exist_ok=True)
    for name, (solids, finish) in round_way().items():
        (args.ways / f"{name}.glb").write_bytes(glb(name, solids, finish))


if __name__ == "__main__":
    main()
