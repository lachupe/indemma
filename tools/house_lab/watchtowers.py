from __future__ import annotations

import argparse
import json
import math
import random
import struct
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab import forts, part_mesh

FINE, MIDDLE, CORE = 0.0, 0.7, 1.0
SURFACES = ("body", "trim", "accent")
HEXA = ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))
BURIED = (HEXA[0], HEXA[3], HEXA[5])
WEDGE = ((0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5))
DARK = (0.05, 0.05, 0.06)
WHITE_MORTAR, GREY_MORTAR, DARK_MORTAR = (0.72, 0.72, 0.72), (0.68, 0.68, 0.68), (0.62, 0.62, 0.63)
SIDES = 40


class Mesh:
    def __init__(self, name):
        self.rng = random.Random(name)
        self.rows = {surface: [] for surface in SURFACES}

    def face(self, points, tone, surface, level, bent=None):
        points = np.round(np.asarray(points, float), 5)
        way = sum(np.cross(points[i] - points[0], points[i + 1] - points[0]) for i in range(1, len(points) - 1))
        if np.linalg.norm(way) < 1e-9:
            return
        way = way / np.linalg.norm(way)
        flat = int(np.argmax(abs(way)))
        across = [axis for axis in range(3) if axis != flat]
        for i in range(1, len(points) - 1):
            if np.linalg.norm(np.cross(points[i] - points[0], points[i + 1] - points[0])) < 1e-9:
                continue
            for k in (0, i, i + 1):
                p = points[k]
                self.rows[surface].append((*p, *(way if bent is None else bent[k]), p[across[0]], p[across[1]], *tone, level))

    def solid(self, points, tone, surface="body", level=MIDDLE, faces=HEXA, round_face=None, near=(), far=()):
        points = np.asarray(points, float)
        heart = points.mean(axis=0)
        for face in faces:
            ring = points[list(face)]
            way = np.cross(ring[1] - ring[0], ring[2] - ring[0])
            ring = ring if way @ (ring.mean(axis=0) - heart) > 0 else ring[::-1]
            bent = [(x / math.hypot(x, z), 0.0, z / math.hypot(x, z)) for x, _, z in ring] if face == round_face else None
            self.face(ring, tone, surface, FINE if face in near else CORE if face in far else level, bent)

    def box(self, low, high, tone, surface="body", level=MIDDLE, far=()):
        (a, b, c), (d, e, f) = low, high
        self.solid([(a, b, c), (d, b, c), (d, b, f), (a, b, f), (a, e, c), (d, e, c), (d, e, f), (a, e, f)], tone, surface, level, far=far)

    def block(self, frame, s, y, d, tone, surface="body", level=MIDDLE, worn=0.0, near=(), far=()):
        back = [frame(a, b, d[0]) for a, b in ((s[0], y[0]), (s[1], y[0]), (s[1], y[1]), (s[0], y[1]))]
        front = [frame(a, b, d[1]) for a, b in ((s[0] + worn, y[0] + worn), (s[1] - worn, y[0] + worn), (s[1] - worn, y[1] - worn), (s[0] + worn, y[1] - worn))]
        self.solid(back + front, tone, surface, level, near=near, far=far, round_face=HEXA[1] if getattr(frame, "round", False) else None)

    def turned(self, outline, tone, surface="body", level=CORE):
        rings = [[(math.sin(math.tau * i / SIDES) * r, y, -math.cos(math.tau * i / SIDES) * r) for i in range(SIDES)] for r, y in outline]
        for ((r0, y0), low), ((r1, y1), high) in pairwise([*zip(outline, rings, strict=True), (outline[0], rings[0])]):
            long = math.hypot(r1 - r0, y1 - y0)
            out, up = (y1 - y0) / long, (r0 - r1) / long
            for i in range(SIDES):
                k = (i + 1) % SIDES
                here, there = ((math.sin(math.tau * j / SIDES) * out, up, -math.cos(math.tau * j / SIDES) * out) for j in (i, k))
                self.face([low[i], high[i], high[k], low[k]], tone(self.rng) if callable(tone) else tone, surface, level, [here, here, there, there])

    def slabs(self, corners, rise, long, tone, surface="body", level=MIDDLE, thick=0.05):
        a, b, c, d = np.asarray(corners, float)
        way = np.cross(b - a, d - a) + np.cross(c - b, d - b)
        way *= thick / np.linalg.norm(way)
        rows = max(1, round(np.linalg.norm((c + d - a - b) / 2) / rise))
        for row in range(rows):
            low, high = (row + 0.02) / rows, (row + 0.98) / rows
            wide = np.linalg.norm((b - a) * (1 - low) + (c - d) * low)
            n = max(1, round(wide / long))
            marks = [0.0, *((i + 0.5 * (row % 2) + self.rng.uniform(-0.14, 0.14)) / n for i in range(1 - row % 2, n)), 1.0]
            for s, e in pairwise(marks):
                s, e = s + 0.008 / wide, e - 0.008 / wide
                foot = [(a + (b - a) * u) * (1 - v) + (d + (c - d) * u) * v for u, v in ((s, low), (e, low), (e, high), (s, high))]
                lift = way * self.rng.uniform(0.7, 1.2)
                self.solid([p - way * 0.4 for p in foot] + [p + lift for p in foot], tone(self.rng), surface, level)

    def layers(self, box, low, high, rise, tone, surface="body"):
        x0, x1, z0, z1 = box
        ring = []
        for (xa, za), (xb, zb) in pairwise(((x0, z0), (x1, z0), (x1, z1), (x0, z1), (x0, z0))):
            shares = np.linspace(0.0, 1.0, max(1, round(math.hypot(xb - xa, zb - za) / 1.1)) + 1).tolist()[:-1]
            ring += [(xa + (xb - xa) * share, za + (zb - za) * share) for share in shares]
        sides = list(pairwise([*ring, ring[0]]))
        for a, b in pairwise(np.linspace(low, high, max(1, round((high - low) / rise)) + 1).tolist()):
            for (xa, za), (xb, zb) in sides:
                self.face([(xa, a, za), (xa, b, za), (xb, b, zb), (xb, a, zb)], tone, surface, CORE)
        x, z = (x0 + x1) / 2, (z0 + z1) / 2
        for (xa, za), (xb, zb) in sides:
            self.face([(x, high, z), (xb, high, zb), (xa, high, za)], tone, surface, CORE)
            self.face([(x, low, z), (xa, low, za), (xb, low, zb)], tone, surface, CORE)

    def glb(self, name):
        data, views, accessors, primitives, materials = b"", [], [], [], []

        def held(values, kind, shape, **more):
            nonlocal data
            views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes})
            accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **more})
            data += values.tobytes()
            return len(accessors) - 1

        for surface, rows in self.rows.items():
            if not rows:
                continue
            whole = np.round(np.array(rows), 5)
            corners, order = np.unique(whole, axis=0, return_inverse=True)
            spots = corners[:, :3].astype("<f4")
            attributes = {"POSITION": held(spots, 5126, "VEC3", min=spots.min(axis=0).tolist(), max=spots.max(axis=0).tolist()),
                          "NORMAL": held(corners[:, 3:6].astype("<f4"), 5126, "VEC3"),
                          "TEXCOORD_0": held(corners[:, 6:8].astype("<f4"), 5126, "VEC2"),
                          "COLOR_0": held(np.round(np.clip(corners[:, 8:12], 0.0, 1.0) * 255).astype("u1"), 5121, "VEC4", normalized=True)}
            primitives.append({"attributes": attributes, "indices": held(order.reshape(-1).astype("<u4"), 5125, "SCALAR"), "material": len(materials)})
            materials.append({"name": surface, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}})
        doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
               "meshes": [{"name": name, "primitives": primitives}], "materials": materials, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data
        return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks


def grey(tone, cool=0.0):
    return tone * (1.0 - cool), tone, min(1.0, tone * (1.0 + cool))


def drum(foot, top, high):
    def at(s, y, d):
        reach = foot + (top - foot) * y / high + d
        return math.sin(s) * reach, y, -math.cos(s) * reach
    at.round = True
    return at


def wall(x, z, way, lean=None):
    ahead, across = way, (-way[1], way[0])

    def at(s, y, d):
        reach = d + (lean(y) if lean else 0.0)
        return x + across[0] * s + ahead[0] * reach, y, z + across[1] * s + ahead[1] * reach
    return at


def courses(mesh, frame, start, end, low, high, rise, long, tone, holes=(), closed=False, deep=0.04, proud=0.05, joint=0.02, unit=1.0, surface="body", top=None, lost=0.0):
    rng, count = mesh.rng, max(1, round((high - low) / rise))
    step, y = (high - low) / count, low
    for row in range(count):
        n = max(1, round((end - start) / long))
        size, slide = (end - start) / n, (0.5 * (row % 2) + rng.uniform(-0.1, 0.1)) if closed else 0.0
        marks = [start + size * (i + slide + rng.uniform(-0.14, 0.14)) for i in range(n)] if closed else [start, *(start + size * (i + 0.5 * (row % 2) + rng.uniform(-0.14, 0.14)) for i in range(1 - row % 2, n)), end]
        for a, b in pairwise([*marks, marks[0] + end - start] if closed else marks):
            spans = [(a, b)]
            for left, right, floor, head in holes:
                if floor < y + step - 0.05 and head > y + 0.05:
                    spans = [(p, q) for s, t in spans for p, q in ((s, min(t, left)), (max(s, right), t))]
            for p, q in spans:
                fallen = (top is not None and y + step * 0.6 > top((p + q) / 2)) or (lost > 0.0 and rng.random() < lost)
                if (q - p) * unit > 0.14 and not fallen:
                    mesh.block(frame, (p + joint / unit, q - joint / unit), (y + joint, y + step - joint), (-deep, proud * rng.uniform(0.6, 1.2)), tone(rng), surface, MIDDLE, 0.012 / unit if unit == 1.0 else 0.006, BURIED, (HEXA[1],))
        y += step


def white_or_grey(rng):
    return grey(rng.uniform(0.9, 1.0)) if rng.random() < 0.62 else grey(rng.uniform(0.4, 0.58), 0.015)


def hard_grey(rng):
    return grey(rng.uniform(0.78, 1.0), 0.01)


def white_tower(shape):
    mesh, rng = Mesh(shape["file"]), random.Random(shape["file"] + "-crown")
    crown, high, door, window = shape["crown"] / 2, shape["high"], shape["door"], shape["window"]
    front = shape["across"] / 2
    foot, neck, deck, walk = crown - 0.4, crown - 0.75, high - 2.25, high - 2.0
    skin = drum(foot, neck, deck)
    mesh.turned([(0.0, 0.0), (foot - 0.03, 0.0), (neck - 0.03, deck), (0.0, deck)], WHITE_MORTAR)
    half, turn = door["wide"] / 2, math.radians(window["turn"])
    clear, spread = math.asin((half + 0.5) / foot), window["wide"] / 2 / foot
    holes = [(way - clear, way + clear, 0.0, door["tall"] + 1.0) for way in (0.0, math.tau)]
    holes += [(turn + way - spread - 0.05, turn + way + spread + 0.05, window["sill"] - 0.18, window["sill"] + window["tall"] + 0.3) for way in (0.0, math.tau)]
    slits = [(math.radians(angle), y) for angle, y in shape["slits"]]
    holes += [(s + way - 0.09, s + way + 0.09, y - 0.12, y + 1.42) for s, y in slits for way in (0.0, math.tau)]
    base = drum(foot + 0.12, foot + 0.1, 0.8)
    courses(mesh, base, 0.0, math.tau, 0.0, 0.8, 0.8, 1.5 / foot, lambda r: grey(r.uniform(0.62, 0.8), 0.015), holes, True, deep=0.16, proud=0.1, unit=foot)
    courses(mesh, skin, 0.0, math.tau, 0.8, deck - 0.6, 0.7, 1.25 / foot, white_or_grey, holes, True, proud=0.08, unit=foot)
    openings(mesh, skin, turn, spread, window["sill"], window["sill"] + window["tall"], foot, True)
    for s, y in slits:
        openings(mesh, skin, s, 0.1 / foot, y, y + 1.3, foot, False)
    mesh.turned([(neck - 0.3, deck - 0.6), (neck + 0.12, deck - 0.6), (crown - 0.3, deck), (crown - 0.3, deck + 0.24), (neck - 0.3, deck + 0.24)], lambda r: grey(r.uniform(0.86, 0.98)))
    for i in range(24):
        s, wide = math.tau * (i + 0.5) / 24, 0.17 / crown
        mesh.block(drum(neck, neck, deck), (s - wide, s + wide), (deck - 0.95, deck - 0.12), (-0.1, 0.34), grey(rng.uniform(0.82, 0.98)), "body", MIDDLE)
    rings = np.linspace(crown - 0.6, 0.0, 6).tolist()
    mesh.turned([(0.0, deck), *((reach, walk) for reach in rings)], lambda r: grey(r.uniform(0.66, 0.84), 0.01), "trim")
    breast = high - 0.85
    mesh.turned([(crown - 0.76, deck + 0.2), (crown - 0.36, deck + 0.2), (crown - 0.36, breast), (crown - 0.76, breast)], hard_grey, "trim")
    rim = drum(crown - 0.36, crown - 0.36, high)
    courses(mesh, rim, 0.0, math.tau, deck + 0.24, breast, 0.48, 0.95 / crown, hard_grey, (), True, proud=0.07, unit=crown, surface="trim")
    for i in range(14):
        s, wide = math.tau * (i + 0.5) / 14, 0.14
        mesh.block(rim, (s - wide, s + wide), (breast - 0.02, high - 0.12), (-0.38, 0.05), hard_grey(rng), "trim", CORE)
        mesh.block(rim, (s - wide - 0.012, s + wide + 0.012), (high - 0.12, high), (-0.42, 0.09), hard_grey(rng), "trim", MIDDLE)
    porch(mesh, half, door["tall"], front, -math.sqrt(foot ** 2 - (half + 0.5) ** 2) + 0.15)
    return mesh


def openings(mesh, frame, s, half, low, high, reach, barred):
    rng, side = mesh.rng, (0.2 if barred else 0.14) / reach
    mesh.block(frame, (s - half, s + half), (low, high), (-0.1, 0.03), DARK, "trim", CORE)
    for a, b in ((-half - side, -half), (half, half + side)):
        for y0, y1 in pairwise(np.linspace(low, high, 5 if barred else 3).tolist()):
            mesh.block(frame, (s + a, s + b), (y0 + 0.01, y1 - 0.01), (-0.05, 0.16), grey(rng.uniform(0.9, 1.0)), "body", MIDDLE if barred else FINE, far=(HEXA[1],))
    for y0, y1, out in ((low - 0.18, low, 0.22), (high, high + 0.26, 0.18)):
        mesh.block(frame, (s - half - side * 1.3, s + half + side * 1.3), (y0, y1), (-0.05, out), grey(rng.uniform(0.86, 0.96)), "body", MIDDLE, far=(HEXA[1],))
    if barred:
        mesh.block(frame, (s - 0.04 / reach, s + 0.04 / reach), (low, high), (0.0, 0.08), grey(1.0), "accent", FINE)
        for share in (0.3, 0.62):
            y = low + (high - low) * share
            mesh.block(frame, (s - half, s + half), (y - 0.03, y + 0.03), (0.0, 0.07), grey(0.9), "accent", FINE)


def doorway(mesh, half, tall, front, back, side, crown, rise, tone, surface="body"):
    dark = -front + 0.44
    mesh.box((-half - 0.02, 0.0, dark), (half + 0.02, tall + 0.05, max(back, dark + 0.05)), DARK, "trim", CORE)
    for way in (-1, 1):
        for i, (y0, y1) in enumerate(pairwise(np.linspace(0.0, tall - rise, max(3, round(tall / 0.55)) + 1).tolist())):
            x = sorted((way * half, way * (half + (side if i % 2 else side - 0.1))))
            mesh.box((x[0], y0 + 0.006, -front), (x[1], y1 - 0.006, back), tone(mesh.rng), surface, CORE)
    count = 2 * round((half + side) / 0.42) + 1
    marks = np.linspace(-1.0, 1.0, count + 1).tolist()

    def arch(share):
        return share * half, tall - rise * share * share

    top = tall + crown
    for i, (a, b) in enumerate(pairwise(marks)):
        (xa, ya), (xb, yb) = arch(a), arch(b)
        key = 0.06 if i == count // 2 else 0.0
        ring = [(xa, ya), (xb, yb), (b * (half + side), top + key), (a * (half + side), top + key)]
        mesh.solid([(x, y, z) for z in (-front - key, back) for x, y in ring], tone(mesh.rng), surface, CORE)
    for way in (-1, 1):
        ring = [(way * half, tall - rise), (way * (half + side), tall - rise), (way * (half + side), top)]
        flat = [(x, y, z) for z in (-front, back) for x, y in ring]
        mesh.solid(flat, tone(mesh.rng), surface, CORE, WEDGE)


def porch(mesh, half, tall, front, back):
    side, crown, inner = 0.5, 0.5, back + 0.5
    doorway(mesh, half, tall, front, inner, side, crown, 0.42, white_or_grey)
    wide, eave = half + side + 0.14, tall + crown + 0.05
    for way in (-1, 1):
        ring = [(way * wide, eave), (0.0, eave + 0.75), (0.0, eave + 0.95), (way * wide, eave + 0.2)]
        mesh.solid([(x, y, z) for z in (-front - 0.12, inner + 0.3) for x, y in ring], grey(0.86), "body", CORE)
        near, far = -front - 0.14, inner + 0.3
        corners = [(way * (wide + 0.03), eave + 0.2, near), (way * (wide + 0.03), eave + 0.2, far), (0.0, eave + 0.97, far), (0.0, eave + 0.97, near)]
        mesh.slabs(corners if way < 0 else [corners[k] for k in (1, 0, 3, 2)], 0.5, 0.75, white_or_grey)
    ring = [(-wide + 0.14, eave - 0.05), (wide - 0.14, eave - 0.05), (0.0, eave + 0.74)]
    mesh.solid([(x, y, z) for z in (-front + 0.04, inner) for x, y in ring], grey(0.8), "body", CORE, WEDGE)
    mesh.box((-half - 0.3, 0.0, -front - 0.24), (half + 0.3, 0.1, -front + 0.3), grey(0.8), "trim", MIDDLE)


def dark_stone(rng):
    return grey(rng.uniform(0.74, 1.0), 0.012)


def corner_stones(mesh, box, low, high, rise, size, surface="trim"):
    rng, (x0, x1, z0, z1) = mesh.rng, box
    count = max(1, round((high - low) / rise))
    for x, inward in ((x0, 1), (x1, -1)):
        for z, back in ((z0, 1), (z1, -1)):
            for i, (y0, y1) in enumerate(pairwise(np.linspace(low, high, count + 1).tolist())):
                long, wide = (size, size * 0.62) if i % 2 else (size * 0.62, size)
                a, b = sorted((x - inward * 0.022, x + inward * long)), sorted((z - back * 0.022, z + back * wide))
                outward = (HEXA[5] if inward > 0 else HEXA[3], HEXA[2] if back > 0 else HEXA[4])
                mesh.box((a[0], y0 + 0.008, b[0]), (a[1], y1 - 0.008, b[1]), dark_stone(rng), surface, MIDDLE if i % 2 else FINE, outward)


def grown(box, out):
    x0, x1, z0, z1 = box
    return x0 - out, x1 + out, z0 - out, z1 + out


def faces_of(box, lean=None):
    x0, x1, z0, z1 = box
    x, z = (x0 + x1) / 2, (z0 + z1) / 2
    return [(wall(x, z0, (0, -1), lean), (x1 - x0) / 2), (wall(x, z1, (0, 1), lean), (x1 - x0) / 2),
            (wall(x0, z, (-1, 0), lean), (z1 - z0) / 2), (wall(x1, z, (1, 0), lean), (z1 - z0) / 2)]


def ledge(mesh, box, low, high, out, tone, level=CORE):
    x0, x1, z0, z1 = box
    mesh.box((x0 - out, low, z0 - out), (x1 + out, high, z1 + out), grey(tone), "trim", level)


def isengard_guardtower(shape):
    mesh = Mesh(shape["file"])
    house, tower, light, high = shape["house"], shape["tower"], shape["lookout"], shape["high"]
    eave, sill, head = shape["eave"], light["sill"], light["sill"] + light["tall"]
    x0, x1, _, _ = house
    mesh.layers(house, 0.0, eave, 1.2, GREY_MORTAR)
    base = grown(house, 0.06)
    mesh.box((base[0], 0.0, base[2]), (base[1], 0.5, base[3]), GREY_MORTAR, "body", CORE)
    for frame, half in faces_of(base):
        courses(mesh, frame, -half, half, 0.0, 0.5, 0.5, 1.4, lambda r: grey(r.uniform(0.66, 0.82), 0.012), proud=0.012, joint=0.012)
    for frame, half in faces_of(house):
        courses(mesh, frame, -half + 0.25, half - 0.25, 0.5, eave, 0.58, 1.05, dark_stone, proud=0.012, joint=0.012)
    corner_stones(mesh, house, 0.5, eave, 0.58, 0.62)
    ledge(mesh, house, eave, eave + 0.2, 0.06, 0.9)
    a0, a1, b0, b1 = tower
    slope(mesh, (a1, x1 + 0.06), (b0, b1), eave + 0.2, 0.95)
    mesh.layers(tower, eave, sill - 0.1, 1.2, GREY_MORTAR)
    for frame, half in faces_of(tower):
        courses(mesh, frame, -half + 0.2, half - 0.2, eave + 0.2, sill - 0.2, 0.56, 1.0, dark_stone, proud=0.012, joint=0.012)
    corner_stones(mesh, tower, eave + 0.2, sill - 0.2, 0.56, 0.55)
    ledge(mesh, tower, sill - 0.2, sill, 0.09, 0.95)
    mesh.box((a0 + 0.1, sill, b0 + 0.1), (a1 - 0.1, sill + 0.05, b1 - 0.1), grey(0.8), "accent", CORE)
    lantern(mesh, tower, sill, head, light["wide"])
    mesh.box((a0, head, b0), (a1, head + 0.4, b1), grey(0.84), "body", CORE)
    for frame, half in faces_of(tower):
        courses(mesh, frame, -half, half, head + 0.12, head + 0.4, 0.28, 0.9, dark_stone, proud=0.015, joint=0.012)
    ledge(mesh, tower, head + 0.4, head + 0.6, 0.12, 0.95)
    points = [(x, head + 0.6, z) for x, z in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
    x, z = (a0 + a1) / 2, (b0 + b1) / 2
    points += [(x + s * 0.3, high, z + t * 0.3) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    mesh.solid(points, grey(0.7), "body", CORE)
    for i in range(4):
        k = (i + 1) % 4
        mesh.slabs([points[k], points[i], points[i + 4], points[k + 4]], 0.42, 0.62, dark_stone)
    for s in (-1, 1):
        for t in (-1, 1):
            c, d = x + s * ((a1 - a0) / 2 - 0.18), z + t * ((b1 - b0) / 2 - 0.18)
            foot = [(c + u * 0.24, head + 0.6, d + v * 0.24) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            tip = [(c + u * 0.05, high - 0.35, d + v * 0.05) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            mesh.solid(foot + tip, grey(0.88), "trim", CORE)
    return mesh


def slope(mesh, x, z, low, rise):
    outline = [(x[0], low), (x[1], low), (x[1], low + 0.1), (x[0], low + rise)]
    mesh.solid([(a, y, b) for b in z for a, y in outline], grey(0.7), "body", CORE)
    mesh.slabs([(x[1], low + 0.1, z[0]), (x[1], low + 0.1, z[1]), (x[0], low + rise, z[1]), (x[0], low + rise, z[0])], 0.42, 0.62, dark_stone)


def lantern(mesh, tower, sill, head, wide):
    a0, a1, b0, b1 = tower
    piers = {axis: ((end - start) - wide) / 2 for axis, start, end in (("x", a0, a1), ("z", b0, b1))}
    for xs in ((a0, a0 + piers["x"]), (a1 - piers["x"], a1)):
        for zs in ((b0, b0 + piers["z"]), (b1 - piers["z"], b1)):
            mesh.layers((*xs, *zs), sill, head, 0.6, GREY_MORTAR)
    half = wide / 2
    for frame, reach in faces_of(tower):
        for a, b in ((-reach, -half - 0.16), (half + 0.16, reach)):
            courses(mesh, frame, a, b, sill, head - 0.14, 0.5, 0.6, dark_stone, proud=0.012, joint=0.012)
        for a, b in ((-half - 0.16, -half + 0.012), (half - 0.012, half + 0.16)):
            mesh.block(frame, (a, b), (sill, head), (-0.3, 0.08), grey(0.96), "trim", MIDDLE)
        mesh.block(frame, (-half - 0.2, half + 0.2), (head - 0.14, head + 0.1), (-0.3, 0.1), grey(0.96), "trim", MIDDLE)
        for s in (-half + 0.05, 0.0, half - 0.05):
            mesh.block(frame, (s - 0.05, s + 0.05), (sill, head - 0.14), (-0.22, -0.12), grey(1.0), "accent", MIDDLE)
        for y in (sill + 0.1, sill + (head - sill) * 0.6, head - 0.19):
            mesh.block(frame, (-half, half), (y - 0.05, y + 0.05), (-0.21, -0.13), grey(0.92), "accent", MIDDLE)


def slate_grey(rng):
    return grey(rng.uniform(0.66, 1.0), 0.012)


def ragged(rng, count, low, high):
    steps = [rng.uniform(low, high) for _ in range(count)]
    return lambda share: steps[min(count - 1, max(0, int(share * count)))]


def dark_tower(shape):
    mesh = Mesh(shape["file"])
    rng, half, batter, foot = mesh.rng, shape["body"] / 2, shape["batter"], shape["foot"]
    door, light, slit = shape["door"], shape["window"], shape["slit"]
    deck, bite, fallen = shape["deck"], shape["fallen"]["wide"], shape["fallen"]["top"]
    body = (-half, half, -half, half)
    low = [(x * (half + batter), 0.0, z * (half + batter)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    mesh.solid(low + [(x / (half + batter) * half, foot, z / (half + batter) * half) for x, _, z in low], grey(0.72), "body", CORE)
    mesh.layers(body, foot, fallen, 1.3, DARK_MORTAR)
    mesh.layers((-half + bite, half, -half, half), fallen, deck, 1.2, DARK_MORTAR)
    mesh.layers((-half, -half + bite, -half + bite, half), fallen, deck, 1.2, DARK_MORTAR)
    front = door["wide"] / 2 + 0.75
    for i, (frame, _) in enumerate(faces_of(body, lambda y: batter * (1.0 - y / foot))):
        holes = [(-front, front, 0.0, foot)] if i == 0 else []
        courses(mesh, frame, -half - batter * 0.4, half + batter * 0.4, 0.0, foot, 0.68, 1.35, lambda r: grey(r.uniform(0.6, 0.84), 0.012), holes, proud=0.03, lost=0.03)
    for i, (frame, _) in enumerate(faces_of(body)):
        def broken(s, i=i):
            along = {0: s + half, 2: half - s}.get(i, half * 2)
            return deck if along > bite else fallen + 0.3 + (deck - fallen) * max(0.0, along / bite - 0.35)
        holes = [(at - 0.24, at + 0.24, slit["sill"] - 0.14, slit["sill"] + slit["tall"] + 0.22) for at in slit["at"]]
        holes += [(-light["wide"] / 2 - 0.26, light["wide"] / 2 + 0.26, light["sill"] - 0.2, light["sill"] + light["tall"] + 0.3)]
        if i == 0:
            holes.append((-front, front, 0.0, door["tall"] + 0.85))
        courses(mesh, frame, -half + 0.5, half - 0.5, foot, deck, 0.6, 1.15, slate_grey, holes, proud=0.02, joint=0.018, top=broken, lost=0.05)
        for at in slit["at"]:
            hollow(mesh, frame, at, slit["wide"] / 2, slit["sill"], slit["sill"] + slit["tall"], 0.12, FINE)
        hollow(mesh, frame, 0.0, light["wide"] / 2, light["sill"], light["sill"] + light["tall"], 0.24, MIDDLE)
        mesh.block(frame, (-half + 0.4, half - 0.4), (shape["string"], shape["string"] + 0.24), (-0.05, 0.14), grey(0.9), "trim", MIDDLE)
    battlements(mesh, shape, body)
    for (x, z), top in zip(((1, -1), (1, 1), (-1, 1), (-1, -1)), shape["turrets"], strict=True):
        turret(mesh, x * (half - 0.35), z * (half - 0.35), top, shape["turret"] / 2, min(top, fallen if (x, z) == (-1, -1) else deck))
    scar(mesh, half, bite, fallen, deck)
    outer = shape["across"] / 2
    doorway(mesh, door["wide"] / 2, door["tall"], outer, -half + 0.1, 0.62, 0.6, 0.0, slate_grey, "trim")
    mesh.box((-front - 0.1, door["tall"] + 0.6, -outer - 0.08), (front + 0.1, door["tall"] + 0.84, -half + 0.1), grey(0.9), "trim", CORE)
    mesh.box((-front, 0.0, -outer - 0.2), (front, 0.09, -outer + 0.3), grey(0.7), "trim", MIDDLE)
    plaque(mesh, -door["wide"] / 2 - 0.33, 1.55, -outer)
    for x, span, reach in ((-0.31, 0.14, 0.11), (-0.12, 0.21, 0.18), (0.25, 0.19, 0.14)):
        mesh.box((x, 0.083, -outer - reach), (x + span, 0.094, -outer + 0.22), grey(0.95), "trim", FINE)
    rubble(mesh, rng, shape["rubble"])
    return mesh


def plaque(mesh, x, y, z):
    mesh.box((x - 0.19, y - 0.14, z - 0.035), (x + 0.19, y + 0.14, z + 0.02), grey(0.74), "accent", MIDDLE)
    mesh.box((x - 0.163, y - 0.113, z - 0.042), (x + 0.163, y + 0.113, z - 0.03), (1.38, 1.4, 1.45), "accent", FINE)
    for dx in (-0.146, 0.146):
        for dy in (-0.096, 0.096):
            mesh.box((x + dx - 0.012, y + dy - 0.012, z - 0.054), (x + dx + 0.012, y + dy + 0.012, z - 0.04), grey(0.68), "accent", FINE)


def hollow(mesh, frame, at, half, low, high, side, level):
    mesh.block(frame, (at - half, at + half), (low, high), (-0.1, 0.02), DARK, "trim", CORE)
    for a, b in ((-half - side, -half), (half, half + side)):
        mesh.block(frame, (at + a, at + b), (low, high), (-0.05, 0.13), slate_grey(mesh.rng), "trim", level, far=(HEXA[1],))
    for y0, y1 in ((low - 0.16, low), (high, high + 0.24)):
        mesh.block(frame, (at - half - side - 0.04, at + half + side + 0.04), (y0, y1), (-0.05, 0.17), slate_grey(mesh.rng), "trim", level, far=(HEXA[1],))


def battlements(mesh, shape, body):
    rng, half, deck, bite = mesh.rng, shape["body"] / 2, shape["deck"], shape["fallen"]["wide"]
    walk, breast = deck + 0.3, deck + 1.35
    edge = half - 0.7
    for x0, x1, z0, z1 in ((-half + bite + 0.1, edge, -edge, edge), (-edge, -half + bite + 0.08, -half + bite + 0.1, edge)):
        mesh.slabs([(x1, deck, z0), (x0, deck, z0), (x0, deck, z1), (x1, deck, z1)], 0.8, 1.05, slate_grey, "trim", MIDDLE, 0.06)
    for i, (frame, _) in enumerate(faces_of(body)):
        start, end = {0: (-half + bite, half), 2: (-half, half - bite)}.get(i, (-half, half))
        mesh.block(frame, (start, end), (deck - 0.02, walk), (-0.75, 0.2), grey(0.86), "trim", CORE)
        count = round((end - start) / 0.95)
        size = (end - start) / count
        for k in range(count):
            a, near = start + k * size, min(k if i == 0 else 9, count - 1 - k if i == 2 else 9)
            top = breast + (0.8 if k % 2 == 0 and rng.random() > 0.3 else -rng.uniform(0.0, 0.45))
            if near < 2:
                top = walk + 0.25 + near * 0.45
            tone = slate_grey(rng)
            mesh.block(frame, (a, a + size), (walk - 0.02, min(top, breast)), (-0.55, 0.12), tone, "body", CORE)
            if top > breast:
                mesh.block(frame, (a + 0.04, a + size - 0.04), (breast - 0.02, top - rng.uniform(0.0, 0.2)), (-0.5, 0.1), slate_grey(rng), "body", CORE)


def turret(mesh, x, z, top, half, inner):
    rng, box = mesh.rng, (x - half, x + half, z - half, z + half)
    mesh.layers(box, 0.0, top - 0.7, 1.3, DARK_MORTAR)
    crest = [ragged(rng, 3, top - 0.7, top) for _ in range(4)]
    hidden = (z > 0, z < 0, x > 0, x < 0)
    for (frame, reach), edge, within in zip(faces_of(box), crest, hidden, strict=True):
        if within and top - inner < 0.6:
            continue
        courses(mesh, frame, -reach - 0.05, reach + 0.05, inner if within else 0.0, top, 0.62, 0.95, slate_grey, proud=0.02, joint=0.018, lost=0.03,
                top=lambda s, edge=edge, reach=reach: edge((s + reach) / (2 * reach)))
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = sorted((x, x + sx * half)), sorted((z, z + sz * half))
            mesh.box((a[0], top - 0.72, b[0]), (a[1], top - rng.uniform(0.0, 0.62), b[1]), slate_grey(rng), "body", CORE)


def scar(mesh, half, bite, low, high):
    rng, edge = mesh.rng, -half + bite
    for i in range(16):
        along, y = rng.uniform(-half + 0.5, edge), rng.uniform(low, high - 0.3)
        wide, tall, deep = rng.uniform(0.3, 0.6), rng.uniform(0.3, 0.5), rng.uniform(0.15, 0.5) * (1.2 - (y - low) / (high - low))
        level = CORE if i % 3 == 0 else MIDDLE
        x, z = ((edge - deep, edge + 0.1), (along - wide / 2, along + wide / 2))
        if i % 2:
            x, z = z, x
        mesh.box((x[0], y, z[0]), (x[1], min(y + tall, high - 0.05), z[1]), slate_grey(rng), "body", level)
    for _ in range(12):
        x, z, size = rng.uniform(-half + 0.3, edge - 0.4), rng.uniform(-half + 0.3, edge - 0.4), rng.uniform(0.4, 0.8)
        mesh.box((x, low - 0.1, z), (x + size, low + rng.uniform(0.15, 0.6), z + size * 0.8), slate_grey(rng), "body", CORE)


def apart(one, other):
    for axis in (*one[1], *other[1]):
        a, b = one[0] @ axis, other[0] @ axis
        if a.max() <= b.min() or b.max() <= a.min():
            return True
    return False


def rubble(mesh, rng, spec):
    lain = []
    for i in range(spec["stones"]):
        big = 1.0 - 0.6 * i / spec["stones"]
        size = np.array([rng.uniform(0.5, 0.85), rng.uniform(0.3, 0.5), rng.uniform(0.4, 0.65)]) * big
        x0, x1, z0, z1 = spec["boxes"][i % len(spec["boxes"])]
        for attempt in range(120):
            turn, tip = rng.uniform(0.0, math.tau), rng.uniform(-0.35, 0.35)
            spin = np.array([[math.cos(turn), 0.0, math.sin(turn)], [0.0, 1.0, 0.0], [-math.sin(turn), 0.0, math.cos(turn)]])
            lean = np.array([[math.cos(tip), -math.sin(tip), 0.0], [math.sin(tip), math.cos(tip), 0.0], [0.0, 0.0, 1.0]])
            corners = np.array([(x, y, z) for y in (-0.5, 0.5) for x, z in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5))]) * size * max(0.5, 1.0 - attempt / 160) @ (spin @ lean).T
            corners[:, 1] -= corners[:, 1].min()
            stone = corners + (rng.uniform(x0, x1), 0.0, rng.uniform(z0, z1))
            ground = stone[:, [0, 2]], spin[[0, 2]][:, [0, 2]].T
            if all(apart(ground, other) for other in lain):
                lain.append(ground)
                mesh.solid(stone, slate_grey(rng), "body", CORE if i < spec["stones"] // 4 else MIDDLE if i % 2 else FINE)
                break


def shifted(point, shape):
    x, y, z = point
    for name, bend in (("lean", lambda up: (0.13 * max(0.0, up - 5.5), 0.0)),
                       ("slump", lambda up: (0.14 * math.sin(math.pi * min(1.0, up / 4.6)), 0.22 * min(1.0, up / 4.45)))):
        way_x, way_z = shape[name]
        half = shape["body"] / 2
        near = max(0.0, 1.0 - math.hypot(x - way_x * half, z - way_z * half) / 2.2)
        out, sink = bend(y)
        x, y, z = x + way_x * out * near * 0.707, y - sink * near, z + way_z * out * near * 0.707
    return x, y, z


def shifted_frame(frame, shape):
    def at(s, y, d):
        return shifted(frame(s, y, d), shape)
    return at


def crest_of(points):
    along, high = zip(*points, strict=True)
    return lambda s: float(np.interp(s, along, high))


def broken_stone(mesh, frame, s, low, high, d, tone, level, worn, buried):
    (a, b), (left, right), (near, out) = s, high, d
    back = [frame(a, low, near), frame(b, low, near), frame(b, right, near), frame(a, left, near)]
    front = [frame(a + worn, low + worn, out), frame(b - worn, low + worn, out), frame(b - worn, right - worn, out), frame(a + worn, left - worn, out)]
    mesh.solid(back + front, tone, "body", level, near=BURIED if buried else (), far=(HEXA[1],))


def broken_wall(mesh, frame, shape, crest, holes, side):
    rng, half, thick, floor = mesh.rng, shape["body"] / 2, shape["thick"], shape["floor"]
    rise, long, joint, y, row = 0.58, 1.26, 0.016, 0.0, 0
    while y < max(crest(s) for s in np.linspace(-half, half, 60)) + 0.2:
        marks = [-half]
        step = long * (0.5 if row % 2 else 1.0)
        while marks[-1] + step < half - 0.35:
            marks.append(marks[-1] + step * rng.uniform(0.72, 1.28))
            step = long
        for a, b in pairwise([*marks, half]):
            spans = [(a, min(b, half))]
            for left, right, foot, head in holes:
                if foot < y + rise - 0.05 and head > y + 0.05:
                    spans = [(p, q) for s, t in spans for p, q in ((s, min(t, left)), (max(s, right), t))]
            for p, q in spans:
                middle = max(floor + 0.25, crest((p + q) / 2) + rng.uniform(-0.24, 0.24))
                deep = y + rise > middle - 0.65
                if q - p < 0.16 or middle < y + 0.24 or (not deep and y > 1.2 and rng.random() < 0.035):
                    continue
                tip = min(0.11, max(-0.11, (crest(q) - crest(p)) * 0.3)) + rng.uniform(-0.04, 0.04)
                tops = [min(y + rise - joint, max(high, y + 0.16)) for high in (middle - tip, middle + tip)]
                corner = side and min(p + half, half - q) < thick
                back = -thick * rng.uniform(0.82, 1.08) if deep and not corner else -0.04
                broken_stone(mesh, frame, (p + joint, q - joint), y + joint, tops, (back, rng.uniform(0.015, 0.075)), hard_grey(rng), MIDDLE, rng.uniform(0.012, 0.04), back > -0.1)
        y += rise
        row += 1


def broken_core(mesh, frame, shape, crest, reach, hole):
    half, thick, floor = shape["body"] / 2, shape["thick"], shape["floor"]
    marks = {round(v, 4) for v in np.linspace(-reach, reach, max(2, round(reach / 0.34)) + 1).tolist()}
    if hole:
        marks = {v for v in marks if abs(abs(v) - hole[0]) > 0.2} | {-hole[0], hole[0]}
    for a, b in pairwise(sorted(marks)):
        low = hole[1] if hole and abs(a + b) / 2 < hole[0] else 0.0
        top = [max(floor + 0.12, crest(s) - 0.55) for s in (a, b)]
        bent = min(half - abs(a), half - abs(b)) < 2.3
        breaks = [low, *(v for v in ((2.3, floor + 0.3, 5.5) if bent else ()) if low < v < min(top) - 0.1)]
        for k, start in enumerate(breaks):
            ends = [breaks[k + 1]] * 2 if k + 1 < len(breaks) else top
            points = [frame(s, v, d) for d in (-thick, -0.03) for s, v in ((a, start), (b, start), (b, ends[1]), (a, ends[0]))]
            mesh.solid(points, grey(mesh.rng.uniform(0.5, 0.64), 0.012), "body", CORE)


def arrow_slit(mesh, frame, at, low, tall):
    mesh.block(frame, (at - 0.09, at + 0.09), (low, low + tall), (-0.12, 0.012), DARK, "trim", CORE)
    for way in (-1, 1):
        for k, (a, b) in enumerate(pairwise(np.linspace(low, low + tall, 4).tolist())):
            wide = 0.32 if k % 2 else 0.22
            x = sorted((at + way * 0.09, at + way * (0.09 + wide)))
            mesh.block(frame, x, (a + 0.008, b - 0.008), (-0.05, 0.11), grey(mesh.rng.uniform(0.9, 1.0)), "body", MIDDLE, 0.014, far=(HEXA[1],))
    for y0, y1, out in ((low - 0.2, low, 0.17), (low + tall, low + tall + 0.3, 0.14)):
        mesh.block(frame, (at - 0.44, at + 0.44), (y0, y1), (-0.05, out), grey(mesh.rng.uniform(0.86, 0.96)), "body", MIDDLE, 0.02, far=(HEXA[1],))


def leaf_card(mesh, points, tone, level):
    mesh.face(points, tone, "accent", level)
    mesh.face([points[0], *points[:0:-1]], tone, "accent", level)


def moss(mesh, at, wide, tall, sides=8):
    rng = mesh.rng
    ring = [at(math.cos(math.tau * i / sides) * wide * rng.uniform(0.45, 1.2), math.sin(math.tau * i / sides) * tall * rng.uniform(0.45, 1.2)) for i in range(sides)]
    centre, tone = at(0.0, 0.0), grey(rng.uniform(0.7, 1.0), 0.03)
    for one, other in pairwise([*ring, ring[0]]):
        leaf_card(mesh, [centre, one, other], tone, MIDDLE)


def creeper(mesh, frame, strand):
    rng = mesh.rng
    _, along, high, spread, leaves = strand
    sway = lambda y: along + 0.28 * math.sin(y * 1.7 + along) + 0.12 * math.sin(y * 4.3)
    for a, b in pairwise(np.linspace(0.0, high * 0.92, max(3, round(high / 0.62))).tolist()):
        points = [frame(sway(v) + w, v, d) for d in (0.03, 0.1) for w, v in ((-0.03, a), (0.03, a), (0.022, b), (-0.022, b))]
        mesh.solid(points, grey(rng.uniform(0.5, 0.66)), "trim", FINE)
    for _ in range(leaves):
        share = rng.random() ** 1.35
        y = max(0.25, share * high + rng.uniform(-0.12, 0.12))
        s = sway(y) + rng.gauss(0.0, spread * (1.05 - 0.7 * share))
        d, turn, size = rng.uniform(0.09, 0.19), rng.uniform(-1.1, 1.1), rng.uniform(0.13, 0.23)
        u, v = (math.cos(turn) * size * 0.8, math.sin(turn) * size * 0.8), (-math.sin(turn) * size, math.cos(turn) * size)
        points = [frame(s - v[0], y - v[1], d), frame(s + u[0], y + u[1], d + 0.035), frame(s + v[0], y + v[1], d), frame(s - u[0], y - u[1], d - 0.02)]
        leaf_card(mesh, points, grey(rng.uniform(0.62, 1.0), 0.02), MIDDLE if rng.random() < 0.3 else FINE)


def chunk(mesh, centre, size, level):
    rng = mesh.rng
    turn, tip = rng.uniform(0.0, math.tau), rng.uniform(-0.3, 0.3)
    spin = np.array([[math.cos(turn), 0.0, math.sin(turn)], [0.0, 1.0, 0.0], [-math.sin(turn), 0.0, math.cos(turn)]])
    lean = np.array([[math.cos(tip), -math.sin(tip), 0.0], [math.sin(tip), math.cos(tip), 0.0], [0.0, 0.0, 1.0]])
    corners = np.array([(x + rng.uniform(-0.17, 0.17), y + rng.uniform(-0.2, 0.2), z + rng.uniform(-0.17, 0.17)) for y in (-0.5, 0.5) for x, z in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5))]) * size @ (spin @ lean).T
    corners[:, 1] -= corners[:, 1].min()
    mesh.solid(corners + centre, slate_grey(rng), "body", level)


def fallen(mesh, box, base, count, big):
    rng, (x0, x1, z0, z1) = mesh.rng, box
    for i in range(count):
        share = 1.0 - 0.6 * i / count
        size = np.array([rng.uniform(0.55, 0.9), rng.uniform(0.28, 0.46), rng.uniform(0.4, 0.62)]) * share * big
        chunk(mesh, (rng.uniform(x0, x1), base - 0.02, rng.uniform(z0, z1)), size, CORE if i == 0 else MIDDLE if i % 2 else FINE)


def ruined_watchtower(shape):
    mesh = Mesh(shape["file"])
    rng, half, thick, floor = mesh.rng, shape["body"] / 2, shape["thick"], shape["floor"]
    door, outer = shape["door"], shape["across"] / 2
    front, head = door["wide"] / 2 + 0.6, door["tall"] + 0.6
    faces = [shifted_frame(frame, shape) for frame, _ in faces_of((-half, half, -half, half))]
    crests = [crest_of(points) for points in shape["crest"]]
    for i, (frame, crest) in enumerate(zip(faces, crests, strict=True)):
        side = i >= 2
        holes = [(-front, front, 0.0, head)] if i == 0 else []
        holes += [(at - 0.3, at + 0.3, low - 0.2, low + tall + 0.3) for face, at, low, tall in shape["slits"] if face == i]
        broken_core(mesh, frame, shape, crest, half - thick if side else half, (front, head) if i == 0 else None)
        broken_wall(mesh, frame, shape, crest, holes, side)
        for face, at, low, tall in shape["slits"]:
            if face == i:
                arrow_slit(mesh, frame, at, low, tall)
        for _ in range(9):
            s, wide, tall = rng.uniform(-half + 0.5, half - 0.5), rng.uniform(0.22, 0.62), rng.uniform(0.16, 0.5)
            if i == 0 and abs(s) < front + wide + 0.1:
                continue
            moss(mesh, lambda u, v, frame=frame, s=s: frame(s + u, max(0.01, 0.16 + v), 0.092), wide, tall)
        for _ in range(2):
            s = rng.uniform(-half + 0.9, half - 0.9)
            x, y, z = frame(s, max(floor + 0.3, crest(s) - 0.16), -thick / 2)
            chunk(mesh, (x, y, z), np.array([rng.uniform(0.4, 0.6), 0.26, rng.uniform(0.34, 0.46)]), MIDDLE)
    for strand in shape["ivy"]:
        creeper(mesh, faces[strand[0]], strand)
    inner = half - thick
    mesh.box((-inner, floor - 0.22, -inner), (inner, floor - 0.04, inner), grey(0.5), "trim", CORE)
    marks = np.linspace(-inner, inner, 14).tolist()
    for a, b in pairwise(marks):
        mesh.box((a + 0.008, floor - 0.06, -inner), (b - 0.008, floor + rng.uniform(-0.008, 0.012), inner), grey(rng.uniform(0.66, 1.0), 0.015), "trim", MIDDLE)
    for heap in shape["inside"]:
        fallen(mesh, heap["box"], floor, heap["stones"], 0.95)
    for x, z, turn, long in shape["beams"]:
        way, over = np.array([math.cos(turn), 0.0, math.sin(turn)]), np.array([-math.sin(turn), 0.0, math.cos(turn)])
        points = [np.array([x, floor, z]) + way * a + over * b + (0.0, c + (a + long / 2) * 0.07, 0.0) for c in (0.0, 0.22) for a, b in ((-long / 2, -0.11), (long / 2, -0.11), (long / 2 - 0.2 * (c > 0), 0.11), (-long / 2, 0.11))]
        mesh.solid(points, grey(rng.uniform(0.55, 0.72)), "trim", MIDDLE)
    doorway(mesh, door["wide"] / 2, door["tall"], outer, -half + 0.1, 0.72, 0.62, 0.0, hard_grey)
    mesh.box((-front, 0.0, -outer - 0.2), (front, 0.09, -outer + 0.3), grey(0.7), "body", MIDDLE)
    for heap in shape["rubble"]:
        fallen(mesh, heap["box"], 0.0, heap["stones"], 1.0)
        x0, x1, z0, z1 = heap["box"]
        moss(mesh, lambda u, v, x=(x0 + x1) / 2, z=(z0 + z1) / 2: (x + u, 0.035, z + v), 0.55, 0.3, 7)
    return mesh


KINDS = {"white_tower": white_tower, "isengard_guardtower": isengard_guardtower, "dark_tower": dark_tower, "ruined_watchtower": ruined_watchtower}


def shapes():
    places = json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"]
    return [shape for place in places.values() for shape in place["shapes"] if shape["kind"] in KINDS]


def made(shape):
    return KINDS[shape["kind"]](shape).glb(shape["file"])


def main():
    parser = argparse.ArgumentParser(description="Models the White Tower, Isengard's guard tower, the Dark Tower and the ruined watchtower from data/house_kit/forts.json (docs/current/house-parts.md)")
    parser.add_argument("--out", type=Path, default=forts.FOLDER)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    for shape in shapes():
        path, data = args.out / (shape["file"] + ".glb"), made(shape)
        if args.check:
            if path.read_bytes() != data:
                raise SystemExit("%s is not what tools/house_lab/watchtowers.py makes" % path.name)
            continue
        path.write_bytes(data)
        mesh = part_mesh.read(path)
        low, high = part_mesh.bounds(mesh)
        print(shape["file"], part_mesh.triangles(mesh), part_mesh.bold(mesh), part_mesh.bold(mesh, part_mesh.CORE), np.round(low, 3).tolist(), np.round(high - low, 3).tolist())


if __name__ == "__main__":
    main()
