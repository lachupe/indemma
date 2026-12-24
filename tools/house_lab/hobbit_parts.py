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
TABLE = ROOT / "data" / "house_kit" / "hobbit_houses.json"
SURFACES = ("body", "trim", "accent")
FINE, KEPT = 0.0, 1.0
OVERHANG, THICK, REVEAL, MARGIN = 0.55, 0.26, 0.34, 0.12
COURSE = 0.78
SIDES = ("front", "east", "back", "west")
MOSSY = np.array((0.7, 0.74, 0.58))


def smoothstep(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


class Solid:
    def __init__(self, surface="body", level=KEPT, tone=(1.0, 1.0, 1.0), smooth=42.0):
        self.surface, self.level, self.tone, self.smooth = surface, level, tone, smooth
        self.points, self.tones, self.marks, self.faces, self.known = [], [], [], [], {}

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
            for v in face:
                held = [g for g in around[v] if way[g] @ way[f] > limit] or [f]
                normal = flat[held].sum(axis=0)
                size = np.linalg.norm(normal)
                normal = normal / size if size > 1e-12 else np.array((0.0, 1.0, 0.0))
                if normal @ way[f] <= 0:
                    normal = way[f] if area[f] > 1e-12 else normal
                key = (v, tuple(np.round(normal, 3)))
                if key not in found:
                    found[key] = len(rows)
                    p = points[v]
                    side = int(np.argmax(np.abs(normal)))
                    uv = {0: (p[2], -p[1]), 1: (p[0], p[2]), 2: (p[0], -p[1])}[side]
                    rows.append((*p, *normal, *np.clip(self.tones[v], 0.0, 1.0), self.level, *uv, *self.marks[v]))
                order.append(found[key])
        return np.array(rows, float), np.array(order, np.uint32).reshape(-1, 3)


def glb(name, solids):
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
        looks.append({"name": surface, "pbrMetallicRoughness": {"baseColorFactor": [0.7, 0.7, 0.65, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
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
    def __init__(self, table, block, coarse=False):
        self.openings, self.block, self.coarse = table["openings"], block, coarse
        self.half, self.corner = block["half"], block["corner"]
        self.top = block["eave"] + 0.32
        self.made = Solid("body")
        self.marks = self.heights()

    def bays(self, side):
        return [] if self.coarse else sorted(self.block.get(side, []), key=lambda bay: bay[1])

    def heights(self):
        marks = {0.0, 0.3, 0.75, self.block["eave"] - 0.35}
        for side in SIDES:
            for name, _, sill in self.bays(side):
                marks |= {round(sill - MARGIN, 3) + 0.0, round(sill + self.openings[name]["high"] + MARGIN, 3)}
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
        lean = 0.12 * max(0.0, 1.0 - y / 0.95) ** 2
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
                count = 1 if bay or self.coarse else max(1, math.ceil((high - low) / 1.6))
                plain += [(low + (high - low) * i / count, None) for i in range(1, count)] + [(high, after)]
            for at, bay in plain:
                posts.append((middle + along * at, out))
                spans.append((bay, middle, along, out))
            _, _, turn, _ = self.frame(SIDES[(SIDES.index(side) + 1) % 4])
            centre = middle + along * (reach - self.corner) - out * self.corner
            count = 3 if self.coarse else 6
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
        points, _ = outline(spec)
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


def brow(block, openings, x, z, inset):
    """How far the eave rises over the doors of a block, `inset` metres up the slope."""
    lift = 0.0
    for name, at, sill in block.get("front", []):
        need = sill + openings[name]["high"] + 0.55 - block["eave"]
        if name.startswith("door") and need > 0.0 and z > 0.0:
            reach = openings[name]["half"] + 0.75
            lift += need * math.exp(-abs((x - at) / reach) ** 3.0) * (1.0 - smoothstep(0.0, 2.6, inset))
    return lift


def loaf(block, openings, turf, coarse=False):
    """A roof of straw or turf over a rounded house: one closed body, its rings running in from the eave."""
    a, b = block["half"][0] + OVERHANG, block["half"][1] + OVERHANG
    short, long = min(a, b), max(a, b)
    deep, rise, steep = short - 0.3, block["rise"], block["steep_ends"]
    lot = random.Random(str(block["at"]))
    waves = [(lot.uniform(0.6, 1.7), lot.uniform(0.6, 1.7), lot.uniform(0.0, 6.0)) for _ in range(4)]
    made = Solid("body", smooth=62.0 if turf else 50.0)
    arc = 2 if coarse else 5
    each = [max(1, math.ceil(2 * (half - block["corner"]) / (2.2 if coarse else 1.25))) for half in (block["half"][1], block["half"][0])]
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
            count = each[k // (arc + 1) % 2] if last else 1
            for i in range(count):
                px, pz = x + (ahead[0] - x) * i / count, z + (ahead[1] - z) * i / count
                lump = 0.0 if coarse else sum(math.sin(px * u + pz * v + w) for u, v, w in waves) * (0.03 if turf else 0.018) * min(1.0, 0.4 + inset)
                sag = 0.14 * share * (1.0 - (abs(px if a >= b else pz) / long) ** 2)
                y = block["eave"] + rise * (share + 0.13 * math.sin(math.pi * min(1.0, max(0.0, share)))) + brow(block, openings, px, pz, max(0.0, inset)) + lump - sag * (inset > 0) + up - drop
                grain = 1.0 if coarse else 0.94 + 0.09 * math.sin(k * 12.9 + i * 78.2 + share * 37.7)
                made_ring.append(made.at((px, y, pz), np.ones(3) * shade * grain, mark or (max(0.0, share * slope) + 0.01, max(0.0, (1.0 - share) * slope))))
        return made_ring

    under = [ring(OVERHANG + 0.22, 0.0, 0.55, shade=0.45), ring(0.07, 0.0, THICK + 0.1, shade=0.55), ring(0.0, 0.0, THICK * 0.6, shade=0.72)]
    over = [ring(0.05, 0.0, 0.0, shade=0.98)]
    courses = 3 if coarse else round(slope / (COURSE if not turf else 0.8))
    for k in range(1, courses):
        inset = deep * k / courses
        if turf or coarse:
            over.append(ring(inset, 0.0))
        else:
            over.append(ring(inset - 0.035, 0.0, shade=0.7))
            over.append(ring(inset, 0.075, shade=1.0))
    over.append(ring(deep, 0.0))
    made.loft([*under, *over])
    return made


def ridge_line(block):
    a, b = block["half"][0] + OVERHANG, block["half"][1] + OVERHANG
    deep = min(a, b) - 0.3
    return max(a, b) - deep * block["steep_ends"] - 0.1, block["eave"] + block["rise"] - 0.12, a >= b


def comb(block):
    reach, top, along_x = ridge_line(block)
    made, rings = Solid("trim", smooth=45.0), []
    count = 2 * max(3, round(reach / 0.42))
    for i in range(count + 1):
        x = -reach - 0.12 + (2 * reach + 0.24) * i / count
        wide = 0.62 + 0.13 * (i % 2)
        fall = 0.5 + 0.13 * (i % 2)
        close = 0.8 if i in (0, count) else 1.0
        line = [(-wide, -fall), (-wide * 0.86, -fall + 0.16), (-0.3, 0.1), (0.0, 0.24), (0.3, 0.1), (wide * 0.86, -fall + 0.16), (wide, -fall), (0.0, -0.45)]
        sag = 0.14 * (x / (reach + OVERHANG)) ** 2
        rings.append([made.at((x, top + sag + y * close, z * close) if along_x else (z * close, top + sag + y * close, -x), np.ones(3) * (0.72 if k in (0, 6, 7) else 0.98), (-1.0, 0.18 + 0.2 * k)) for k, (z, y) in enumerate(line)])
    return made.loft(rings)


def slab(poly, levels, surface="body", level=KEPT, tone=(1.0, 1.0, 1.0), put=None, smooth=35.0):
    """A plate over a flat line: (inset towards its middle, height, shade) for each ring from its back to its face."""
    made = Solid(surface, level, smooth=smooth)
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


def border(spec, turns, surface, wide, back, front, level=KEPT, tone=(1.0, 1.0, 1.0), steps=16):
    """A band swept round an opening, closed on itself where it `turns` the whole way."""
    points, ways = outline(spec, steps)
    made, rings = Solid(surface, level, tone, 35.0), []
    for (x, y), (wx, wy) in zip(points, ways, strict=True):
        rings.append([made.at((x + wx * off, y + wy * off, z), np.array(tone) * shade) for off, z, shade in ((0.0, back, 0.6), (0.0, front, 0.95), (wide, front, 1.0), (wide, back, 0.6))])
    return made.loft(rings, joined=turns)


def stones(spec, name, foot):
    """The blocks round an opening over the plain band that stands for them far away, and the long one under it."""
    lot, made = random.Random(name), []
    band = 0.25 if name.startswith("door") else 0.17
    made.append(border(spec, spec["kind"] == "circle", "trim", band, -0.2, 0.05, steps=14))
    points, ways = outline(spec, 33)
    if spec["kind"] == "circle":
        points, ways = np.vstack([points, points[:1]]), np.vstack([ways, ways[:1]])
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    count = round(lengths[-1] / 0.36) | 1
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
        spots = [on(low + (high - low) * t, -0.015) for t in (0.0, 0.5, 1.0)] + [on(low + (high - low) * t, wide) for t in (1.0, 0.5, 0.0)]
        shade = lot.uniform(0.84, 1.0)
        face = 0.075 + lot.uniform(-0.012, 0.02)
        made.append(slab(spots, ((0.0, -0.2, 0.55), (0.0, face - 0.03, 0.85), (0.035, face, 1.0)), "trim", FINE, np.ones(3) * shade))
    if foot:
        reach, low = spec["half"] + (0.3 if spec["kind"] != "round" else 0.14), -spec["high"] / 2
        box = [(-reach, low - 0.15), (reach, low - 0.15), (reach, low + 0.004), (-reach, low + 0.004)]
        made.append(slab(box, ((0.0, -0.3, 0.6), (0.0, 0.17, 0.9), (0.025, 0.2, 1.0)), "trim"))
    return made


def bar(low, high, back, front, surface, level=KEPT, tone=(1.0, 1.0, 1.0)):
    box = [(low[0], low[1]), (high[0], low[1]), (high[0], high[1]), (low[0], high[1])]
    return slab(box, ((0.0, back, 0.8), (0.0, front - 0.008, 0.95), (0.008, front, 1.0)), surface, level, tone)


def window(spec, name):
    made = [*stones(spec, name, spec["kind"] == "headed"), border({**spec, "half": spec["half"] - 0.085, "high": spec["high"] - 0.17}, True, "body", 0.1, -0.3, -0.12)]
    points, _ = outline({**spec, "half": spec["half"] - 0.05, "high": spec["high"] - 0.1})
    made.append(slab(points, ((0.0, -0.3, 1.0), (0.0, -0.22, 1.0)), "accent"))
    half, high = spec["half"] - 0.06, spec["high"] / 2 - 0.06
    made += [bar((-0.026, -high), (0.026, high), -0.235, -0.155, "body"), bar((-half, -0.026), (half, 0.026), -0.235, -0.15, "body")]
    if spec["kind"] == "headed":
        made.append(bar((-half, -0.36), (half, -0.32), -0.235, -0.165, "body", FINE))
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
        rings.append([made.at((r * math.cos(t), r * math.sin(t), z)) for t in np.linspace(0.0, math.tau, 12, endpoint=False)])
    return made.loft(rings)


def leaf(spec, name):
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
        made.append(slab(line, ((0.0, -0.3, 0.6), (0.0, -0.198, 0.5), (0.012, -0.185, 1.0)), "body", tone=np.ones(3) * shade))
    backing = [(x * 0.985, y * 0.985) for x, y in points]
    made.append(slab(backing, ((0.0, -0.31, 0.3), (0.0, -0.215, 0.3)), "body"))
    for y in (-0.52, 0.52):
        span = math.sqrt(max(0.0, half ** 2 - y ** 2)) - 0.1 if spec["kind"] == "round" else half - 0.05
        line = [(-span, y - 0.045), (span * 0.72, y - 0.03), (span * 0.86, y - 0.07), (span * 0.97, y), (span * 0.86, y + 0.07), (span * 0.72, y + 0.03), (-span, y + 0.045)]
        made.append(slab(line, ((0.0, -0.21, 0.8), (0.0, -0.17, 0.9), (0.008, -0.163, 1.0)), "trim"))
    made.append(knob(-0.185))
    return made


def carved_leaf(spec):
    """The oak door of the largest house: mouldings that follow its line, a flower of eight leaves round the brass knob."""
    points, _ = outline({**spec, "half": spec["half"] - 0.03, "high": spec["high"] - 0.045}, 34)
    angles, count = np.unwrap(np.arctan2(points[:, 1], points[:, 0])), 72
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
    made = Solid("body", FINE, smooth=50.0)
    def carve(p, share):
        r, t = math.hypot(*p), math.atan2(p[1], p[0])
        z, shade = 0.0, 1.0
        for at in (0.9, 0.78):
            z += 0.035 * math.exp(-((share - at) / 0.022) ** 2)
        shade -= 0.4 * math.exp(-((share - 0.84) / 0.03) ** 2)
        if share < 0.74:
            petal = abs(math.cos(4.0 * t))
            edge = 0.2 + 0.46 * petal ** 0.8
            z += 0.04 * smoothstep(edge + 0.03, edge - 0.06, r) * (0.45 + 0.55 * petal)
            shade -= 0.42 * math.exp(-((r - edge - 0.02) / 0.045) ** 2)
        return z, max(0.4, shade)
    rings = [[made.at((x, y, -0.31), np.ones(3) * 0.4) for x, y in line], [made.at((x, y, -0.21), np.ones(3) * 0.6) for x, y in line]]
    for share in (0.985, 0.94, 0.9, 0.86, 0.82, 0.78, 0.74, 0.68, 0.61, 0.54, 0.47, 0.4, 0.33, 0.25, 0.16):
        row = []
        for p in line * share:
            z, shade = carve(p, share)
            row.append(made.at((p[0], p[1], -0.2 + z), np.ones(3) * shade))
        rings.append(row)
    made.loft(rings)
    core = slab([(x * 0.93, y * 0.93) for x, y in points], ((0.0, -0.3, 0.6), (0.0, -0.202, 0.7), (0.13, -0.202, 0.9), (0.15, -0.215, 0.62), (0.3, -0.212, 0.9)), "body")
    return [made, core, knob(-0.165)]


def rounded(half_a, half_b, r, arc=3):
    return [(sx * (half_a - r) + r * math.cos(t), sy * (half_b - r) + r * math.sin(t)) for (sx, sy), turn in (((1, 1), 0), ((-1, 1), 1), ((-1, -1), 2), ((1, -1), 3)) for t in np.linspace(turn * math.pi / 2, (turn + 1) * math.pi / 2, arc + 1)]


def stack(name, high):
    """A chimney of a stated height above its foot: a stout body leaning in, a stone cap and a clay pot."""
    up = lambda x, y, z: (x, z, -y)
    base = rounded(0.52, 0.44, 0.16)
    body = slab(base, ((0.0, 0.0, 0.8), (0.0, high * 0.3, 0.95), (0.05, high * 0.72, 1.0), (0.075, high - 0.3, 0.85)), "body", put=up)
    cap = slab(rounded(0.56, 0.48, 0.16), ((0.05, high - 0.36, 0.7), (0.0, high - 0.3, 0.9), (0.0, high - 0.17, 1.0), (0.1, high - 0.1, 0.8)), "trim", put=up)
    pots = []
    for x in (-0.2, 0.2):
        made, rings = Solid("accent", smooth=55.0), []
        for r, y, shade in ((0.13, -0.15, 0.8), (0.13, 0.12, 1.0), (0.105, 0.2, 1.0), (0.12, 0.3, 0.9), (0.085, 0.3, 0.5), (0.08, 0.1, 0.12)):
            rings.append([made.at((x + r * math.cos(t), high + y, r * math.sin(t)), np.ones(3) * shade) for t in np.linspace(0.0, math.tau, 8, endpoint=False)])
        pots.append(made.loft(rings))
    return [body, cap, *pots]


def flight(count, rise):
    """Round steps before a door, each a slab with a worn edge; the top one level with the sill."""
    made = []
    for i in range(count):
        wide, deep, top = 1.2 + 0.3 * (count - 1 - i), 0.55 + 0.3 * (count - 1 - i), rise * (i + 1) / count
        line = [(-wide, 0.35), (-wide, -deep * 0.35), *((-wide * math.cos(t), -deep * 0.35 - deep * 0.65 * math.sin(t)) for t in np.linspace(0.0, math.pi, 13)[1:-1]), (wide, -deep * 0.35), (wide, 0.35)]
        shade = 0.93 + 0.05 * (i % 2)
        made.append(slab(line, ((0.0, -0.25, 0.6), (0.0, top - 0.04, 0.72), (0.03, top, 1.0)), "trim", tone=np.ones(3) * shade, put=lambda x, y, z: (x, z, -y)))
    return made


def feet(block):
    """The sloped feet that lean against a wall."""
    walls, made = Walls({"openings": {}}, {**block, **{side: [] for side in SIDES}}), []
    for side, at in block.get("feet", []):
        middle, along, out, _ = walls.frame(side)
        sign = 1.0 if side in ("front", "west") else -1.0
        base, foot, top = middle + along * at * sign, Solid("body", smooth=50.0), block["eave"] - 0.55
        rings = []
        for y, wide, deep, shade in ((0.0, 0.46, 0.62, 0.8), (0.35, 0.42, 0.54, 0.95), (top * 0.55, 0.35, 0.34, 1.0), (top * 0.88, 0.29, 0.15, 1.0), (top, 0.22, 0.02, 0.95)):
            line = [(-wide, -0.25), (-wide, deep * 0.55), (-wide * 0.72, deep * 0.9), (0.0, deep), (wide * 0.72, deep * 0.9), (wide, deep * 0.55), (wide, -0.25)]
            row = []
            for x, z in line:
                flat = base + along * x + out * z
                row.append(foot.at((flat[0], y, flat[1]), (MOSSY if y == 0.0 else np.ones(3)) * shade))
            rings.append(row)
        made.append(foot.loft(rings))
    return made


def blades(rows, name):
    """Tufts of grass that hang over an edge, each one closed blade."""
    lot, made = random.Random(name), []
    for spot, out in rows:
        spot, out = np.array(spot, float), np.array(out, float)
        side = np.array((out[2], 0.0, -out[0]))
        for _ in range(3):
            root = spot + side * lot.uniform(-0.16, 0.16) - out * lot.uniform(0.0, 0.18)
            tip = root + out * lot.uniform(0.08, 0.22) + side * lot.uniform(-0.08, 0.08) + np.array((0.0, lot.uniform(-0.2, 0.1), 0.0))
            blade = Solid("body", FINE, np.array((0.95, 1.0, 0.8)) * lot.uniform(0.8, 1.15), 20.0)
            ids = [blade.at(p) for p in (root - side * 0.02, root + side * 0.02, root + np.array((0.0, 0.03, 0.0)), tip)]
            for a, b, c in ((0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)):
                blade.face(ids[a], ids[b], ids[c])
            made.append(blade)
    return made


def moved(solids, at):
    for solid in solids:
        solid.points = [(p[0] + at[0], p[1], p[2] + at[1]) for p in solid.points]
    return solids


def coloured(solid, tone):
    solid.surface, solid.tones = "accent", [tuple(tone)] * len(solid.points)
    return solid


GLASS_FAR, LEAF_FAR = (0.13, 0.16, 0.2), {"great-house": (0.36, 0.25, 0.16), "stone-cottage": (0.14, 0.27, 0.12), "smial-front": (0.55, 0.38, 0.11)}


def far_openings(table, house, block):
    walls, made = Walls(table, block), []
    for side in SIDES:
        middle, along, out, _ = walls.frame(side)
        sign = 1.0 if side in ("front", "west") else -1.0
        for name, at, sill in block.get(side, []):
            spec = table["openings"][name]
            points, _ = outline(spec, 7)
            def put(x, y, z, middle=middle, along=along, out=out, at=at, sill=sill, sign=sign, high=spec["high"]):
                flat = middle + along * (sign * at + x) + out * (z + 0.03)
                return (flat[0], sill + high / 2 + y, flat[1])
            made.append(coloured(slab(points, ((0.0, -0.1, 1.0), (0.0, 0.03, 1.0)), put=put), LEAF_FAR[house] if name.startswith("door") else GLASS_FAR))
    return made


def far_stack(at, foot=0.0):
    up = lambda x, y, z: (x, z, -y)
    return moved([slab([(-0.5, -0.42), (0.5, -0.42), (0.5, 0.42), (-0.5, 0.42)], ((0.0, foot, 1.0), (0.08, at[2] + 0.1, 0.8)), "body", put=up)], at[:2])


class Bank:
    """The stone front of a hole: a wall that bends back into the slope at both ends, its top a bow under the turf."""

    def __init__(self, table, spec, coarse=False):
        self.spec, self.coarse = spec, coarse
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
            count = 1 if bay else max(1, math.ceil((high - low) / (1.6 if self.coarse else 0.45)))
            posts += [(low + (high - low) * i / count, None) for i in range(1, count)] + [(high, after)]
        front, back = [], []
        for x, _ in posts:
            base, out = self.line(x)
            top = self.top(x)
            share = min(1.0, top / (marks[-1] + 0.2))
            for rows, depth in ((front, 0.0), (back, 0.75)):
                rows.append([self.spot(base, out, y * share, depth, top) for y in marks] + [self.spot(base, out, top, depth, top)])
        for k in range(len(posts) - 1):
            bay, low, high = posts[k][1], -1, -1
            if bay:
                name, sill, at = bay
                low = min(range(len(marks)), key=lambda i: abs(marks[i] - (sill - MARGIN)))
                high = min(range(len(marks)), key=lambda i: abs(marks[i] - (sill + walls.openings[name]["high"] + MARGIN)))
                walls.niche(front[k][low:high + 1], front[k + 1][low:high + 1], name, sill, at, np.zeros(2), np.array((1.0, 0.0)), np.array((0.0, 1.0)))
            for i in range(len(marks)):
                if not low <= i < high:
                    made.face(front[k][i], front[k + 1][i], front[k + 1][i + 1], front[k][i + 1])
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

    def brow(self, coarse=False):
        """The turf that lies over the wall's head and hangs before it."""
        reach, made, edge = self.spec["half"] + self.spec["bend"], Solid("body", smooth=60.0), []
        rings, lot = [], random.Random("brow")
        for x in np.linspace(-reach, reach, 7 if coarse else 41):
            base, out = self.line(x)
            top, sway = self.top(x), 0.0 if coarse else lot.uniform(-0.035, 0.035)
            row = []
            for off, up, shade in ((-1.5, -0.55, 0.6), (-1.5, 0.12, 1.0), (-0.75, 0.3, 1.0), (0.0, 0.27, 1.0), (0.26 + sway, 0.13, 1.0), (0.33 + sway, -0.03, 0.8), (0.24 + sway, -0.13 + sway, 0.5), (0.0, -0.1, 0.4)):
                flat = base + out * off
                row.append(made.at((flat[0], top + up, flat[1]), np.ones(3) * shade))
            rings.append(row)
            flat = base + out * 0.3
            edge += [((flat[0], top + 0.08, flat[1]), (out[0], 0.0, out[1])), ((flat[0] - out[0] * 0.25, top + 0.24, flat[1] - out[1] * 0.25), (out[0], 0.0, out[1]))]
        return [made.loft(rings), *([] if coarse else blades(edge, "brow"))]


def eave_edge(block, openings):
    a, b, r = block["half"][0] + OVERHANG, block["half"][1] + OVERHANG, block["corner"] + OVERHANG
    rows = []
    for x in np.arange(-a + r, a - r, 0.3):
        rows += [((x, block["eave"] - 0.02 + brow(block, openings, x, z, 0.0), z), (0.0, 0.0, math.copysign(1.0, z))) for z in (b - 0.01, 0.01 - b)]
    for z in np.arange(-b + r, b - r, 0.3):
        rows += [((x, block["eave"] - 0.02, z), (math.copysign(1.0, x), 0.0, 0.0)) for x in (a - 0.01, 0.01 - a)]
    for sx, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        for t in np.linspace(0.1, math.pi / 2 - 0.1, 7):
            way = np.array((sx * math.cos(t), 0.0, sz * math.sin(t)))
            rows.append(((sx * (a - r) + way[0] * (r - 0.01), block["eave"] - 0.02, sz * (b - r) + way[2] * (r - 0.01)), way))
    return rows


def parts(table):
    openings, made = table["openings"], {}
    for name in ("window-round", "window-headed"):
        made[name] = window(openings[name], name)
    for name in ("door-round", "door-carved"):
        made[name] = stones(openings[name], name, True)
    made["leaf-round"] = leaf(openings["door-round"], "leaf-round")
    made["leaf-carved"] = carved_leaf(openings["door-carved"])
    for house, spec in table["houses"].items():
        turf = table["looks"][spec["look"]]["roof"][0] == "turf"
        if "bank" in spec:
            bank = Bank(table, spec["bank"])
            made[house + "-walls"], made[house + "-roof"] = [bank.build()], bank.brow()
            plain = Bank(table, {**spec["bank"], "front": []}, True)
            roof = [solid for solid in plain.brow(True)]
            walls, doors = [plain.build()], far_openings(table, house, plain.block | {"front": spec["bank"]["front"]})
        else:
            made[house + "-walls"], made[house + "-roof"], walls, roof, doors = [], [], [], [], []
            for block in spec["blocks"]:
                made[house + "-walls"] += moved([Walls(table, block).build(), *feet(block)], block["at"])
                made[house + "-roof"] += moved([loaf(block, openings, turf), *(blades(eave_edge(block, openings), house) if turf else [comb(block)])], block["at"])
                walls += moved([Walls(table, block, True).build()], block["at"])
                roof += moved([loaf(block, openings, turf, True)], block["at"])
                doors += moved(far_openings(table, house, block), block["at"])
        for solid in roof:
            solid.surface = "trim"
        made[house + "-far"] = [*walls, *roof, *doors, *(solid for at in spec["chimneys"] for solid in far_stack(at))]
        sill = next(bay[2] for block in spec.get("blocks", [spec.get("bank")]) for bay in block["front"] if bay[0].startswith("door"))
        made[house + "-steps"] = flight(spec["steps"], sill)
        for i, at in enumerate(spec["chimneys"]):
            made[f"{house}-chimney-{i + 1}"] = stack(house, at[2])
    return made


def main():
    parser = argparse.ArgumentParser(description="Makes the hobbit houses' parts in assets/house_parts/hobbit from data/house_kit/hobbit_houses.json")
    parser.add_argument("--out", type=Path, default=FOLDER)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name, solids in parts(json.loads(TABLE.read_text(encoding="utf-8"))).items():
        (args.out / f"{name}.glb").write_bytes(glb(name, solids))
        kept = sum(len(solid.faces) for solid in solids if solid.level == KEPT)
        print(f"{name}: {sum(len(solid.faces) for solid in solids)} triangles, {kept} at the middle level")


if __name__ == "__main__":
    main()
