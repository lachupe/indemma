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
DARK = (0.05, 0.05, 0.06)
SIDES = 24


class Mesh:
    def __init__(self, name):
        self.rng = random.Random(name)
        self.rows = {surface: [] for surface in SURFACES}

    def face(self, points, tone, surface, level):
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
            for p in (points[0], points[i], points[i + 1]):
                self.rows[surface].append((*p, *way, p[across[0]], p[across[1]], *tone, level))

    def solid(self, points, tone, surface="body", level=MIDDLE, faces=HEXA):
        points = np.asarray(points, float)
        heart = points.mean(axis=0)
        for face in faces:
            ring = points[list(face)]
            way = np.cross(ring[1] - ring[0], ring[2] - ring[0])
            self.face(ring if way @ (ring.mean(axis=0) - heart) > 0 else ring[::-1], tone, surface, level)

    def box(self, low, high, tone, surface="body", level=MIDDLE):
        (a, b, c), (d, e, f) = low, high
        self.solid([(a, b, c), (d, b, c), (d, b, f), (a, b, f), (a, e, c), (d, e, c), (d, e, f), (a, e, f)], tone, surface, level)

    def block(self, frame, s, y, d, tone, surface="body", level=MIDDLE, worn=0.0):
        near = [frame(a, b, d[0]) for a, b in ((s[0], y[0]), (s[1], y[0]), (s[1], y[1]), (s[0], y[1]))]
        far = [frame(a, b, d[1]) for a, b in ((s[0] + worn, y[0] + worn), (s[1] - worn, y[0] + worn), (s[1] - worn, y[1] - worn), (s[0] + worn, y[1] - worn))]
        self.solid(near + far, tone, surface, level)

    def turned(self, outline, tone, surface="body", level=CORE):
        rings = [[(math.sin(math.tau * i / SIDES) * r, y, -math.cos(math.tau * i / SIDES) * r) for i in range(SIDES)] for r, y in outline]
        for low, high in pairwise([*rings, rings[0]]):
            for i in range(SIDES):
                k = (i + 1) % SIDES
                self.face([low[i], high[i], high[k], low[k]], tone, surface, level)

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
    return at


def wall(x, z, way):
    ahead, across = way, (-way[1], way[0])
    return lambda s, y, d: (x + across[0] * s + ahead[0] * d, y, z + across[1] * s + ahead[1] * d)


def courses(mesh, frame, start, end, low, high, rise, long, tone, holes=(), closed=False, deep=0.04, proud=0.05, joint=0.02, keep=0.4, unit=1.0, surface="body"):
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
                if (q - p) * unit > 0.14:
                    level = MIDDLE if rng.random() < keep else FINE
                    mesh.block(frame, (p + joint / unit, q - joint / unit), (y + joint, y + step - joint), (-deep, proud * rng.uniform(0.6, 1.2)), tone(rng), surface, level, 0.012 / unit if unit == 1.0 else 0.006)
        y += step


def white_or_grey(rng):
    return grey(rng.uniform(0.9, 1.0)) if rng.random() < 0.62 else grey(rng.uniform(0.6, 0.76), 0.015)


def hard_grey(rng):
    return grey(rng.uniform(0.78, 1.0), 0.01)


def white_tower(shape):
    mesh, rng = Mesh(shape["file"]), random.Random(shape["file"] + "-crown")
    front, high, door, window = shape["across"] / 2, shape["high"], shape["door"], shape["window"]
    foot, neck, deck, walk = front - 0.42, front - 0.72, high - 2.2, high - 1.95
    skin = drum(foot, neck, deck)
    mesh.turned([(0.0, 0.0), (foot - 0.03, 0.0), (neck - 0.03, deck), (0.0, deck)], grey(0.8))
    half, turn = door["wide"] / 2, math.radians(window["turn"])
    clear, spread = math.asin((half + 0.4) / foot), window["wide"] / 2 / foot
    holes = [(way - clear, way + clear, 0.0, door["tall"] + 0.6) for way in (0.0, math.tau)]
    holes += [(turn + way - spread - 0.08, turn + way + spread + 0.08, window["sill"] - 0.22, window["sill"] + window["tall"] + 0.3) for way in (0.0, math.tau)]
    slits = [(math.radians(angle), y) for angle, y in shape["slits"]]
    holes += [(s + way - 0.11, s + way + 0.11, y - 0.12, y + 1.32) for s, y in slits for way in (0.0, math.tau)]
    base = drum(foot + 0.1, foot + 0.08, 0.7)
    courses(mesh, base, 0.0, math.tau, 0.0, 0.7, 0.7, 1.35 / foot, lambda r: grey(r.uniform(0.62, 0.8), 0.015), holes, True, deep=0.14, proud=0.1, keep=0.8, unit=foot)
    courses(mesh, skin, 0.0, math.tau, 0.7, deck - 0.5, 0.62, 1.08 / foot, white_or_grey, holes, True, proud=0.08, unit=foot)
    lit = (window["sill"], window["sill"] + window["tall"])
    openings(mesh, skin, turn, spread, *lit, foot, True)
    for s, y in slits:
        openings(mesh, skin, s, 0.09 / foot, y, y + 1.2, foot, False)
    mesh.turned([(neck - 0.3, deck - 0.5), (neck + 0.12, deck - 0.5), (front - 0.3, deck), (front - 0.3, deck + 0.22), (neck - 0.3, deck + 0.22)], grey(0.96))
    mesh.turned([(0.0, deck), (front - 0.6, deck), (front - 0.6, walk), (0.0, walk)], grey(0.72), "trim")
    breast = high - 0.68
    mesh.turned([(front - 0.72, deck + 0.2), (front - 0.36, deck + 0.2), (front - 0.36, breast), (front - 0.72, breast)], grey(0.74), "trim")
    rim = drum(front - 0.36, front - 0.36, high)
    courses(mesh, rim, 0.0, math.tau, deck + 0.22, breast, 0.48, 0.9 / front, hard_grey, (), True, proud=0.07, keep=0.35, unit=front, surface="trim")
    for i in range(12):
        s, wide = math.tau * (i + 0.5) / 12, 0.155
        mesh.block(rim, (s - wide, s + wide), (breast - 0.02, high - 0.1), (-0.38, 0.05), hard_grey(rng), "trim", CORE if i % 2 else MIDDLE)
        mesh.block(rim, (s - wide - 0.015, s + wide + 0.015), (high - 0.1, high), (-0.42, 0.09), hard_grey(rng), "trim", MIDDLE)
    porch(mesh, half, door["tall"], front, foot)
    return mesh


def openings(mesh, frame, s, half, low, high, reach, barred):
    rng, side = mesh.rng, (0.2 if barred else 0.14) / reach
    mesh.block(frame, (s - half, s + half), (low, high), (-0.1, 0.03), DARK, "trim", MIDDLE)
    for a, b in ((-half - side, -half), (half, half + side)):
        for y0, y1 in pairwise(np.linspace(low, high, 4 if barred else 3).tolist()):
            mesh.block(frame, (s + a, s + b), (y0 + 0.01, y1 - 0.01), (-0.05, 0.13), grey(rng.uniform(0.9, 1.0)), "body", FINE)
    for y0, y1, out in ((low - 0.16, low, 0.18), (high, high + 0.22, 0.14)):
        mesh.block(frame, (s - half - side * 1.3, s + half + side * 1.3), (y0, y1), (-0.05, out), grey(rng.uniform(0.86, 0.96)), "body", MIDDLE)
    if barred:
        mesh.block(frame, (s - 0.04 / reach, s + 0.04 / reach), (low, high), (0.0, 0.08), (1.0, 1.0, 1.0), "accent", FINE)
        for share in (0.36, 0.7):
            y = low + (high - low) * share
            mesh.block(frame, (s - half, s + half), (y - 0.03, y + 0.03), (0.0, 0.07), (0.9, 0.9, 0.9), "accent", FINE)


def porch(mesh, half, tall, front, foot):
    rng, back, out = mesh.rng, -math.sqrt(foot ** 2 - half ** 2) + 0.75, 0.46
    for way in (-1, 1):
        for i, (y0, y1) in enumerate(pairwise(np.linspace(0.0, tall, 7).tolist())):
            reach = out if i % 2 else out - 0.1
            x = sorted((way * half, way * (half + reach)))
            mesh.box((x[0], y0 + 0.006, -front), (x[1], y1 - 0.006, back), white_or_grey(rng), "body", CORE if i % 2 else MIDDLE)
    count = 7
    for i in range(count):
        a, b = (-half - out + (2 * half + 2 * out) * k / count for k in (i, i + 1))
        lean = 0.1 * (i - count // 2) / count
        crown = 0.62 if i == count // 2 else 0.5
        z = -front - (0.05 if i == count // 2 else 0.0)
        points = [(x, y, d) for d in (z, back) for x, y in ((a - lean, tall), (b - lean, tall), (b + lean, tall + crown), (a + lean, tall + crown))]
        points = [(min(half + out, max(-half - out, x)), y, d) for x, y, d in points]
        mesh.solid(points, grey(0.98 if i % 2 else 0.74), "body", CORE)
    mesh.box((-half - out - 0.08, tall + 0.62, -front - 0.04), (half + out + 0.08, tall + 0.78, back + 0.25), grey(0.94), "body", MIDDLE)
    for way in (-1, 1):
        x = sorted((way * half, way * (half - 0.09)))
        mesh.box((x[0], 0.0, -front + 0.1), (x[1], tall, -front + 0.2), (0.8, 0.8, 0.8), "accent", MIDDLE)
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
                a, b = sorted((x - inward * 0.06, x + inward * long)), sorted((z - back * 0.06, z + back * wide))
                mesh.box((a[0], y0 + 0.008, b[0]), (a[1], y1 - 0.008, b[1]), dark_stone(rng), surface, MIDDLE if i % 2 else FINE)


def faces_of(box):
    x0, x1, z0, z1 = box
    x, z = (x0 + x1) / 2, (z0 + z1) / 2
    return [(wall(x, z0, (0, -1)), (x1 - x0) / 2), (wall(x, z1, (0, 1)), (x1 - x0) / 2), (wall(x0, z, (-1, 0)), (z1 - z0) / 2), (wall(x1, z, (1, 0)), (z1 - z0) / 2)]


def ledge(mesh, box, low, high, out, tone, level=CORE):
    x0, x1, z0, z1 = box
    mesh.box((x0 - out, low, z0 - out), (x1 + out, high, z1 + out), grey(tone), "trim", level)


def isengard_guardtower(shape):
    mesh = Mesh(shape["file"])
    house, tower, light, high = shape["house"], shape["tower"], shape["lookout"], shape["high"]
    eave, sill, head = shape["eave"], light["sill"], light["sill"] + light["tall"]
    x0, x1, z0, z1 = house
    mesh.box((x0, 0.0, z0), (x1, eave, z1), grey(0.72), "body", CORE)
    for frame, half in faces_of(house):
        courses(mesh, frame, -half + 0.25, half - 0.25, 0.5, eave, 0.58, 1.05, dark_stone, proud=0.035, joint=0.012, keep=0.35)
        courses(mesh, frame, -half - 0.03, half + 0.03, 0.0, 0.5, 0.5, 1.4, lambda r: grey(r.uniform(0.66, 0.82), 0.012), proud=0.08, joint=0.012, keep=0.8)
    corner_stones(mesh, house, 0.5, eave, 0.58, 0.62)
    ledge(mesh, house, eave, eave + 0.2, 0.06, 0.9)
    a0, a1, b0, b1 = tower
    slope(mesh, (a1, x1 + 0.06), (b0, b1), eave + 0.2, 0.95)
    mesh.box((a0, eave, b0), (a1, sill - 0.1, b1), grey(0.72), "body", CORE)
    for frame, half in faces_of(tower):
        courses(mesh, frame, -half + 0.2, half - 0.2, eave + 0.2, sill - 0.2, 0.56, 1.0, dark_stone, proud=0.035, joint=0.012, keep=0.35)
    corner_stones(mesh, tower, eave + 0.2, sill - 0.2, 0.56, 0.55)
    ledge(mesh, tower, sill - 0.2, sill, 0.09, 0.95)
    lantern(mesh, tower, sill, head, light["wide"])
    mesh.box((a0, head, b0), (a1, head + 0.4, b1), grey(0.84), "body", CORE)
    ledge(mesh, tower, head + 0.4, head + 0.6, 0.12, 0.95)
    points = [(x, head + 0.6, z) for x, z in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
    x, z = (a0 + a1) / 2, (b0 + b1) / 2
    points += [(x + s * 0.3, high, z + t * 0.3) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    mesh.solid(points, grey(0.62), "body", CORE)
    for s in (-1, 1):
        for t in (-1, 1):
            c, d = x + s * ((a1 - a0) / 2 - 0.18), z + t * ((b1 - b0) / 2 - 0.18)
            foot = [(c + u * 0.24, head + 0.6, d + v * 0.24) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            tip = [(c + u * 0.05, high - 0.35, d + v * 0.05) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            mesh.solid(foot + tip, grey(0.88), "trim", MIDDLE)
    return mesh


def slope(mesh, x, z, low, rise):
    outline = [(x[0], low), (x[1], low), (x[1], low + 0.1), (x[0], low + rise)]
    mesh.solid([(a, y, b) for b in z for a, y in outline], grey(0.6), "body", CORE)


def lantern(mesh, tower, sill, head, wide):
    a0, a1, b0, b1 = tower
    pier = ((a1 - a0) - wide) / 2
    for xs in ((a0, a0 + pier), (a1 - pier, a1)):
        for zs in ((b0, b0 + pier), (b1 - pier, b1)):
            mesh.box((xs[0], sill, zs[0]), (xs[1], head, zs[1]), grey(0.84), "body", CORE)
    half = wide / 2
    for frame, _ in faces_of(tower):
        for a, b in ((-half - 0.16, -half + 0.012), (half - 0.012, half + 0.16)):
            mesh.block(frame, (a, b), (sill, head), (-0.3, 0.08), grey(0.96), "trim", MIDDLE)
        mesh.block(frame, (-half - 0.2, half + 0.2), (head - 0.14, head + 0.1), (-0.3, 0.1), grey(0.96), "trim", MIDDLE)
        for s in (-half / 3, half / 3):
            mesh.block(frame, (s - 0.03, s + 0.03), (sill, head - 0.14), (-0.2, -0.13), (1.0, 1.0, 1.0), "accent", MIDDLE)
        y = sill + (head - sill) * 0.6
        mesh.block(frame, (-half, half), (y - 0.03, y + 0.03), (-0.21, -0.12), (1.0, 1.0, 1.0), "accent", MIDDLE)


KINDS = {"white_tower": white_tower, "isengard_guardtower": isengard_guardtower}


def shapes():
    places = json.loads(forts.PLACES.read_text(encoding="utf-8"))["places"]
    return [shape for place in places.values() for shape in place["shapes"] if shape["kind"] in KINDS]


def made(shape):
    return KINDS[shape["kind"]](shape).glb(shape["file"])


def main():
    parser = argparse.ArgumentParser(description="Models the White Tower and Isengard's guard tower from data/house_kit/forts.json (docs/current/house-parts.md)")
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
