from __future__ import annotations

import argparse
import json
import math
import os
import random
import struct
from pathlib import Path

import numpy as np

from tools.house_lab.part_mesh import CORE

ROOT = Path(__file__).resolve().parents[2]
PLACES = ROOT / "data" / "house_kit" / "forts.json"
FOLDER = ROOT / "assets" / "house_parts" / "fort"
FINE, MIDDLE, SOLID = 0.0, 0.7, 1.0
SURFACES = ("body", "trim", "accent")
SIDES = 32
UP = np.array([0.0, 1.0, 0.0])


class Mesh:
    def __init__(self, seed: str):
        self.rng = random.Random(seed)
        self.held = {name: {"points": [], "normals": [], "coords": [], "tones": [], "triangles": []} for name in SURFACES}

    def face(self, points, normals, surface, level, tone, coords=None):
        points = [np.asarray(p, dtype=float) for p in points]
        normals = [np.asarray(n, dtype=float) for n in normals]
        flat = np.cross(points[1] - points[0], points[2] - points[0])
        if len(points) == 4:
            flat = flat + np.cross(points[2] - points[0], points[3] - points[0])
        if np.dot(flat, sum(normals)) < 0:
            points, normals = points[::-1], normals[::-1]
            coords = None if coords is None else coords[::-1]
        if coords is None:
            out = np.abs(sum(normals))
            axes = (0, 2) if out[1] >= max(out[0], out[2]) else ((2, 1) if out[0] > out[2] else (0, 1))
            coords = [(p[axes[0]], p[axes[1]] if axes == (0, 2) else -p[1]) for p in points]
        store = self.held[surface]
        base = len(store["points"])
        store["points"] += points
        store["normals"] += [n / max(np.linalg.norm(n), 1e-9) for n in normals]
        store["coords"] += list(coords)
        store["tones"] += [(tone, level)] * len(points)
        store["triangles"] += [(base, base + i, base + i + 1) for i in range(1, len(points) - 1)]

    def flat(self, points, surface, level, tone, out):
        points = [np.asarray(p, dtype=float) for p in points]
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        if np.dot(normal, out) < 0:
            normal = -normal
        self.face(points, [normal] * len(points), surface, level, tone)

    def solid(self, points, surface, level, tone):
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        self.face(points, [normal] * len(points), surface, level, tone)

    def both(self, points, out, surface, level, tone):
        points = turned(points, out)
        self.face(points, [out] * len(points), surface, level, tone)
        self.face(points[::-1], [-np.asarray(out, dtype=float)] * len(points), surface, level, tone)

    def cap(self, points, out, depth, surface, level, tone):
        points = turned(points, out)
        self.face(points, [out] * len(points), surface, level, tone)
        apex = sum(points) / len(points) - np.asarray(out, dtype=float) * depth
        for a, b in zip(points, points[1:] + points[:1], strict=True):
            self.solid([b, a, apex], surface, level, tone)

    def extrude(self, cells, out, thick, surface, level, tone):
        out = np.asarray(out, dtype=float)
        back = -out * thick
        cells = [turned(cell, out) for cell in cells]
        key = lambda point: tuple(np.round(point, 4))
        edges = [(a, b) for cell in cells for a, b in zip(cell, cell[1:] + cell[:1], strict=True)]
        taken = {(key(a), key(b)) for a, b in edges}
        for cell in cells:
            self.face(cell, [out] * len(cell), surface, level, tone)
            self.face([p + back for p in cell[::-1]], [-out] * len(cell), surface, level, tone)
        for a, b in edges:
            if (key(b), key(a)) not in taken:
                self.solid([b, a, a + back, b + back], surface, level, tone)

    def box(self, centre, half, surface, level, tone, turn=0.0):
        u = np.array([math.cos(turn), 0.0, math.sin(turn)])
        w = np.array([-math.sin(turn), 0.0, math.cos(turn)])
        axes = (u, UP, w)
        centre = np.asarray(centre, dtype=float)
        for axis in range(3):
            a, b = (axis + 1) % 3, (axis + 2) % 3
            for side in (-1.0, 1.0):
                middle = centre + axes[axis] * half[axis] * side
                corners = [middle + axes[a] * half[a] * i + axes[b] * half[b] * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                self.face(corners, [axes[axis] * side] * 4, surface, level, tone)

    def lathe(self, profile, surface, level, tone, sides=SIDES, centre=(0.0, 0.0), turn=0.0):
        cx, cz = centre
        profile = list(profile)
        if profile[0] != profile[-1]:
            if profile[0][0] > 1e-6:
                profile.insert(0, (0.0, profile[0][1]))
            if profile[-1][0] > 1e-6:
                profile.append((0.0, profile[-1][1]))
        for (r0, y0), (r1, y1) in zip(profile, profile[1:], strict=False):
            run = math.hypot(r1 - r0, y1 - y0)
            if run < 1e-6:
                continue
            out, rise = (y1 - y0) / run, (r0 - r1) / run
            for i in range(sides):
                corners, normals, coords = [], [], []
                for j, r, y in ((i, r0, y0), (i + 1, r0, y0), (i + 1, r1, y1), (i, r1, y1)):
                    a = turn + math.tau * j / sides
                    s, c = math.sin(a), -math.cos(a)
                    corners.append((cx + r * s, y, cz + r * c))
                    normals.append((out * s, rise, out * c))
                    coords.append((math.tau * j / sides * max(r0, r1), -y if abs(y1 - y0) > 1e-6 else -r))
                if r0 < 1e-6:
                    del corners[1], normals[1], coords[1]
                elif r1 < 1e-6:
                    del corners[3], normals[3], coords[3]
                self.face(corners, normals, surface, level, tone, coords)

    def block(self, a0, a1, y0, y1, r0, r1, proud, surface, level, tone):
        step = math.tau / SIDES
        angles = [a0, *(step * k for k in range(math.floor(a0 / step + 1e-3) + 1, math.ceil(a1 / step - 1e-3))), a1]
        rim = lambda a: math.cos(step / 2) / math.cos(a % step - step / 2)
        at = lambda a, r, y: np.array([r * rim(a) * math.sin(a), y, -r * rim(a) * math.cos(a)])
        out = lambda a: np.array([math.sin(a), 0.0, -math.cos(a)])
        for a, b in zip(angles, angles[1:], strict=False):
            self.face([at(a, r0 + proud, y0), at(b, r0 + proud, y0), at(b, r1 + proud, y1), at(a, r1 + proud, y1)], [out(a), out(b), out(b), out(a)], surface, level, tone,
                      [(a * r0, -y0), (b * r0, -y0), (b * r0, -y1), (a * r0, -y1)])
        self.face([at(a0, r0 - 0.02, y0), at(a1, r0 - 0.02, y0), at(a1, r1 - 0.02, y1), at(a0, r1 - 0.02, y1)], [-out(a0), -out(a1), -out(a1), -out(a0)], surface, level, tone)
        for y, r, way in ((y0, r0, -1.0), (y1, r1, 1.0)):
            ring = [at(a0, r - 0.02, y), *(at(a, r + proud, y) for a in angles), at(a1, r - 0.02, y)]
            self.face(ring, [UP * way] * len(ring), surface, level, tone)
        for a, way in ((a0, -1.0), (a1, 1.0)):
            side = np.array([math.cos(a), 0.0, math.sin(a)]) * way
            self.face([at(a, r0 - 0.02, y0), at(a, r0 + proud, y0), at(a, r1 + proud, y1), at(a, r1 - 0.02, y1)], [side] * 4, surface, level, tone)

    def courses(self, radius, low, high, rise, long, surface, tones, proud=0.012, joint=0.03, holes=(), level=FINE, every=4):
        count = max(1, round((high - low) / rise))
        for row in range(count):
            y0, y1 = low + (high - low) * row / count, low + (high - low) * (row + 1) / count
            r0, r1 = radius(y0), radius(y1)
            stones = max(8, round(math.tau * r0 / long))
            shift = (row % 2) * 0.5 + self.rng.uniform(-0.1, 0.1)
            gap = joint / r0
            for i in range(stones):
                a0, a1 = math.tau * (i + shift) / stones + gap / 2, math.tau * (i + 1 + shift) / stones - gap / 2
                spans = [(a0, a1)]
                for angle, half, h0, h1 in holes:
                    if y1 <= h0 or y0 >= h1:
                        continue
                    kept = []
                    for start, end in spans:
                        middle = angle + math.tau * round(((start + end) / 2 - angle) / math.tau)
                        kept += [(s, e) for s, e in ((start, min(end, middle - half)), (max(start, middle + half), end)) if e - s > 0.06]
                    spans = kept
                tone = self.rng.uniform(*tones)
                for start, end in spans:
                    self.block(start, end, y0 + joint / 2, y1 - joint / 2, r0, r1, proud, surface, MIDDLE if (i + row) % every == 0 else level, tone)

    def glb(self) -> bytes:
        used = [(name, store) for name, store in self.held.items() if store["points"]]
        views, accessors, primitives, held = [], [], [], bytearray()

        def put(values, kind, part, target, **more):
            data = np.asarray(values, dtype=kind).tobytes()
            views.append({"buffer": 0, "byteOffset": len(held), "byteLength": len(data), "target": target})
            held.extend(data + b"\0" * (-len(data) % 4))
            accessors.append({"bufferView": len(views) - 1, "componentType": {"<f4": 5126, "|u1": 5121, "<u4": 5125}[np.dtype(kind).str],
                              "count": len(values), "type": part, **more})
            return len(accessors) - 1

        for index, (_, store) in enumerate(used):
            points = np.round(np.array(store["points"], dtype="<f4"), 4)
            tones = [[round(max(0.0, min(1.0, tone)) * 255)] * 3 + [round(level * 255)] for tone, level in store["tones"]]
            primitives.append({"material": index, "indices": put(np.array(store["triangles"]).reshape(-1), "<u4", "SCALAR", 34963), "attributes": {
                "POSITION": put(points, "<f4", "VEC3", 34962, min=points.min(axis=0).tolist(), max=points.max(axis=0).tolist()),
                "NORMAL": put(store["normals"], "<f4", "VEC3", 34962), "TEXCOORD_0": put(store["coords"], "<f4", "VEC2", 34962),
                "COLOR_0": put(tones, "|u1", "VEC4", 34962, normalized=True)}})
        doc = {"asset": {"version": "2.0", "generator": "tools.house_lab.elven_landmarks"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
               "meshes": [{"primitives": primitives}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(held)}],
               "materials": [{"name": name, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}} for name, _ in used]}
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        return (struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(held)) + struct.pack("<II", len(text), 0x4E4F534A) + text
                + struct.pack("<II", len(held), 0x004E4942) + bytes(held))


def taper(points):
    heights, radii = [y for y, _ in points], [r for _, r in points]
    return lambda y: float(np.interp(y, heights, radii))


def turned(points, out):
    points = [np.asarray(p, dtype=float) for p in points]
    normal = sum(np.cross(points[i] - points[0], points[i + 1] - points[0]) for i in range(1, len(points) - 1))
    return points[::-1] if np.dot(normal, out) < 0 else points


def outline(wide, tall, steps=12):
    half, spring = wide / 2, tall - wide / 2
    return [(-half, 0.0), (half, 0.0), *((half * math.cos(math.pi * i / steps), spring + half * math.sin(math.pi * i / steps)) for i in range(steps + 1))]


def window(mesh, angle, radius, sill, wide, tall, surface="trim", band=0.16, proud=0.2):
    out = np.array([math.sin(angle), 0.0, -math.cos(angle)])
    across = np.array([math.cos(angle), 0.0, math.sin(angle)])
    at = lambda x, y, deep: across * x + UP * (sill + y) + out * (radius + deep)
    half, spring = wide / 2, tall - wide / 2
    mesh.cap([at(x, y, 0.06) for x, y in outline(wide, tall)], out, 0.06, "accent", SOLID, 0.55)
    turn = angle
    for side in (-1.0, 1.0):
        mesh.box(at(side * (half + band / 2), spring / 2, proud / 2), (band / 2, spring / 2, proud / 2 + 0.04), surface, MIDDLE, 0.95, turn)
    mesh.box(at(0.0, -band / 2, proud / 2 + 0.03), (half + band, band / 2, proud / 2 + 0.07), surface, MIDDLE, 0.9, turn)
    steps = 10
    ring = lambda i, r: at(r * math.cos(math.pi * i / steps), spring + r * math.sin(math.pi * i / steps), proud)
    mesh.extrude([[ring(i, half), ring(i, half + band), ring(i + 1, half + band), ring(i + 1, half)] for i in range(steps)], out, proud, surface, MIDDLE, 0.92)
    mesh.box(at(0.0, spring / 2, 0.09), (0.04, spring / 2, 0.04), surface, FINE, 0.8, turn)
    return (angle, math.asin(min(0.99, (half + band) / radius)), sill - band, sill + tall + band)


def doorway(mesh, radius, front, floor, wide, tall, pier, top, surface, tone, dark=0.3, steps=14):
    half, spring = wide / 2, floor + tall - wide / 2
    outer = half + pier
    back = -(radius - 0.35)
    arch = [(half * math.cos(math.pi * i / steps), spring + half * math.sin(math.pi * i / steps)) for i in range(steps + 1)]
    ahead = np.array([0.0, 0.0, -1.0])
    at = lambda x, y, z=-front: (x, y, z)
    cells = []
    for side in (-1.0, 1.0):
        cells.append([at(side * half, floor), at(side * outer, floor), at(side * outer, spring), at(side * half, spring)])
        cells.append([at(side * outer, spring), at(side * outer, top), at(side * half, top), at(side * half, spring)])
    for (x0, y0), (x1, y1) in zip(arch, arch[1:], strict=False):
        cells.append([at(x0, y0), at(x0, top), at(x1, top), at(x1, y1)])
    mesh.extrude(cells, ahead, back + front, surface, SOLID, tone)
    mesh.cap([at(x, floor + y, -(radius + 0.06)) for x, y in outline(wide, tall)], ahead, 0.06, "accent", SOLID, dark)
    ring = half + pier * 0.45
    for i in range(11):
        t = math.pi * (i + 0.5) / 11
        width = math.pi * ring / 11 * 0.46
        centre = np.array([ring * math.cos(t), spring + ring * math.sin(t), -front - 0.04])
        along, radial = np.array([-math.sin(t), math.cos(t), 0.0]), np.array([math.cos(t), math.sin(t), 0.0])
        deep = pier * 0.28
        corners = [centre + along * width * i1 + radial * deep * j for i1, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        mesh.extrude([corners], ahead, 0.06, "trim", MIDDLE, mesh.rng.uniform(0.88, 1.0))
    mesh.box((0.0, top + 0.12, (back - front) / 2), (outer + 0.15, 0.14, (front + back) / 2 + 0.15), "trim", MIDDLE, 0.95)


def parapet(mesh, radius, low, high, merlons, surface="trim", tone=0.95, level=MIDDLE):
    mesh.lathe([(radius, low), (radius, high), (radius - 0.3, high), (radius - 0.3, low), (radius, low)], surface, SOLID, tone)
    for i in range(merlons):
        a = math.tau * (i + 0.5) / merlons
        r = radius - 0.15
        mesh.box((r * math.sin(a), high + 0.22, -r * math.cos(a)), (math.pi * radius / merlons * 0.55, 0.22, 0.16), surface, level, tone, a)


def corbels(mesh, inner, outer, y, count, surface="trim", drop=0.55):
    for i in range(count):
        a = math.tau * (i + 0.5) / count
        for r, height, level in (((inner + outer) / 2, drop * 0.45, MIDDLE), (inner + (outer - inner) * 0.2, drop, FINE)):
            reach = (outer - inner) / 2 if level == MIDDLE else (outer - inner) * 0.2
            mesh.box((r * math.sin(a), y - height / 2, -r * math.cos(a)), (0.14, height / 2, reach), surface, level, 0.82, a)


def mindon(mesh, shape):
    base, front = shape["base"], shape["across"] / 2
    floor, lift = 0.5, shape["high"] - 33.65
    over = lambda y: y + lift
    mesh.lathe([(base + 1.2, 0.0), (base + 1.2, floor), (base - 0.2, floor)], "trim", SOLID, 0.9)
    mesh.box((0.0, 0.125, -(front + 0.35)), (2.6, 0.125, 0.35), "trim", SOLID, 0.95)
    drum = taper([(floor, base), (8.0, base - 0.2)])
    mesh.lathe([(drum(floor), floor), (drum(8.0), 8.0)], "body", SOLID, 0.93)
    holes = [window(mesh, math.tau * i / 8, drum(4.0), 2.0, 1.55, 4.6) for i in range(1, 8)]
    doorway(mesh, drum(floor), front, floor, 3.0, 4.3, 0.95, floor + 5.4, "body", 1.0)
    holes.append((0.0, math.asin(2.55 / base), 0.0, floor + 5.6))
    mesh.courses(drum, floor, 7.7, 0.62, 1.8, "body", (0.93, 1.0), holes=holes)
    mesh.lathe([(drum(7.7), 7.7), (base + 0.25, 7.85), (base + 0.25, 8.3), (3.45, 8.5)], "trim", SOLID, 0.95)
    shaft = taper([(8.4, 3.35), (over(25.0), 2.75)])
    mesh.lathe([(shaft(8.4), 8.4), (shaft(over(25.0)), over(25.0))], "body", SOLID, 0.93)
    holes = []
    for level, (sill, turn) in enumerate(((10.4, 0.0), (15.2, 0.5), (20.0, 0.0), (24.8, 0.5))):
        holes += [window(mesh, math.tau * (i + turn) / 4, shaft(sill), sill, 0.72, 2.2 - level * 0.12, band=0.12, proud=0.14) for i in range(4)]
    mesh.courses(shaft, 8.45, over(24.6), 0.62, 1.7, "body", (0.93, 1.0), holes=holes)
    corbels(mesh, 2.7, 3.55, over(25.2), 16, drop=0.9)
    mesh.lathe([(2.75, over(24.9)), (3.65, over(25.2)), (3.65, over(25.5)), (0.0, over(25.5))], "trim", SOLID, 0.95)
    parapet(mesh, 3.65, over(25.5), over(26.15), 16)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        spot = (2.3 * math.sin(a), -2.3 * math.cos(a))
        mesh.lathe([(0.22, over(25.5)), (0.16, over(25.8)), (0.14, over(28.7)), (0.24, over(28.95))], "body", SOLID, 1.0, sides=8, centre=spot)
    mesh.lathe([(0.9, over(25.5)), (0.75, over(26.3)), (0.0, over(26.3))], "trim", MIDDLE, 0.85, sides=16)
    mesh.lathe([(0.0, over(28.75)), (2.15, over(28.9)), (2.55, over(29.0)), (2.75, over(29.35)), (2.55, over(29.45)), (2.1, over(30.2)), (1.35, over(30.95)), (0.55, over(31.45)), (0.28, over(31.7)), (0.0, over(31.75))], "trim", SOLID, 0.97)
    mesh.lathe([(0.14, over(31.7)), (0.3, over(32.1)), (0.08, over(32.45)), (0.05, over(33.6)), (0.0, over(33.65))], "trim", MIDDLE, 1.0, sides=8)


def elostirion(mesh, shape):
    base, top = shape["base"], shape["high"]
    radius = taper([(0.0, base + 0.55), (0.9, base + 0.2), (2.2, base), (top - 1.6, base - 0.85)])
    mesh.lathe([(radius(y), y) for y in (0.0, 0.9, 2.2, top - 1.6)], "body", SOLID, 0.92)
    holes = [window(mesh, 0.0, radius(top - 6.0), top - 6.0, 1.5, 3.4),
             window(mesh, math.pi / 2, radius(top - 9.0), top - 9.0, 1.4, 3.0)]
    for sill, angle in ((7.0, 2.4), (12.5, 4.4), (18.0, 0.9), (23.5, 3.3)):
        holes.append(window(mesh, angle, radius(sill), sill, 0.34, 1.5, band=0.1, proud=0.1))
    mesh.courses(radius, 0.05, top - 1.7, 0.6, 1.65, "body", (0.9, 1.0), holes=holes)
    crown = base - 0.85
    corbels(mesh, crown, crown + 0.6, top - 0.95, 20, drop=0.75)
    mesh.lathe([(crown, top - 1.6), (crown + 0.62, top - 0.95), (crown + 0.62, top - 0.7), (0.0, top - 0.7)], "trim", SOLID, 0.95)
    parapet(mesh, crown + 0.62, top - 0.7, top + 0.25, 14)
    mesh.lathe([(crown - 0.55, top - 0.7), (crown - 0.55, top + 0.3), (crown - 0.9, top + 0.85), (0.0, top + 1.15)], "body", SOLID, 0.96)


def ivy(mesh, radius, angle, low, high, spread, leaves, keep=None):
    for _ in range(leaves):
        share = mesh.rng.random()
        y = low + (high - low) * share
        a = angle + mesh.rng.gauss(0.0, spread * (1.0 - 0.6 * share)) + 0.18 * math.sin(y * 1.1 + angle * 3)
        if keep and not keep(a, y):
            continue
        r = radius(y) + mesh.rng.uniform(0.09, 0.2)
        out = np.array([math.sin(a), 0.0, -math.cos(a)])
        along = np.array([math.cos(a), 0.0, math.sin(a)])
        spot = out * r + UP * max(y, 0.3)
        tilt = mesh.rng.uniform(-1.0, 1.0)
        u = along * math.cos(tilt) + UP * math.sin(tilt)
        v = UP * math.cos(tilt) - along * math.sin(tilt) + out * mesh.rng.uniform(-0.25, 0.45)
        size = mesh.rng.uniform(0.15, 0.28)
        corners = [spot - v * size, spot + u * size * 0.75, spot + v * size, spot - u * size * 0.75]
        roll = mesh.rng.random()
        mesh.both(corners, out + UP * 0.4, "accent", SOLID if roll < 0.12 else (MIDDLE if roll < 0.4 else FINE), mesh.rng.uniform(0.55, 1.0))


def black_tower(mesh, shape):
    base, front, top = shape["base"], shape["across"] / 2, shape["high"]
    radius = taper([(0.0, base + 0.2), (1.4, base), (top, base - 0.2)])
    mesh.lathe([(radius(y) - 0.06, y) for y in (0.0, 1.4, top)], "body", SOLID, 0.36)
    mesh.lathe([(radius(y), y) for y in (0.0, 1.4, top)], "trim", MIDDLE, 0.62)
    doorway(mesh, radius(0.0) - 0.15, front, 0.0, shape["door"]["wide"] + 0.05, shape["door"]["tall"] + 0.05, 0.42, 2.95, "trim", 0.95, dark=0.2)
    holes = [(0.0, math.asin(1.1 / base), 0.0, 3.2)]
    for i in range(4):
        angle = math.tau * i / 4
        out = np.array([math.sin(angle), 0.0, -math.cos(angle)])
        across = np.array([math.cos(angle), 0.0, math.sin(angle)])
        sill = top - 1.9
        at = lambda t, r, deep, out=out, across=across, sill=sill: across * r * math.cos(t) + UP * (sill + r * math.sin(t)) + out * (radius(sill) + deep)
        turns = [math.tau * k / 16 for k in range(16)]
        mesh.cap([at(t, 0.42, 0.11) for t in turns], out, 0.11, "body", SOLID, 0.08)
        rim = [[at(turns[k], 0.42, 0.17), at(turns[k], 0.56, 0.17), at(turns[(k + 1) % 16], 0.56, 0.17), at(turns[(k + 1) % 16], 0.42, 0.17)] for k in range(16)]
        mesh.extrude(rim, out, 0.17, "body", MIDDLE, 0.7)
        for turn in (0.0, math.pi / 2):
            mesh.extrude([[at(turn + 0.07, 0.43, 0.15), at(turn - 0.07, 0.43, 0.15), at(turn + math.pi + 0.07, 0.43, 0.15), at(turn + math.pi - 0.07, 0.43, 0.15)]], out, 0.05, "body", FINE, 0.75)
        holes.append((angle, 0.6 / base, sill - 0.6, sill + 0.6))
    mesh.courses(radius, 0.02, top - 0.25, 0.42, 0.85, "body", (0.3, 0.5), proud=0.07, joint=0.06, holes=holes, every=3)
    eave = base + 0.25
    mesh.lathe([(base - 0.2, top - 0.25), (eave, top), (eave, top + 0.22), (base - 0.2, top + 0.35)], "body", SOLID, 0.4)
    peak = top + shape["roof"]
    mesh.lathe([(eave + 0.12, top + 0.2), (base * 0.55, top + shape["roof"] * 0.55), (0.12, peak), (0.0, peak + 0.05)], "body", SOLID, 0.45)
    open_front = lambda a, y: not (abs(math.remainder(a, math.tau)) * base < 0.75 and y < 2.4)
    clear = lambda a, y: open_front(a, y) and not (top - 2.4 < y < top - 1.4 and abs(math.remainder(a, math.tau / 4)) * base < 0.4)
    door_face = lambda y: front if y < 2.95 else radius(y)
    ivy(mesh, lambda y: door_face(y), 0.0, 2.45, 3.5, 0.28, 110, open_front)
    for angle, high, spread, leaves in ((-0.75, 8.5, 0.28, 350), (0.95, 6.0, 0.3, 250), (2.3, 10.5, 0.35, 450), (3.9, 7.0, 0.3, 275), (5.0, top + 0.3, 0.18, 175)):
        ivy(mesh, radius, angle, 0.05, high, spread, leaves, clear)
    ivy(mesh, lambda y: float(np.interp(y, [top + 0.2, top + shape["roof"]], [eave + 0.1, 0.15])), 2.6, top + 0.2, top + 2.0, 0.5, 130)


def lump(mesh, centre, size, surface, level, tone, rings, sides, swell):
    cx, cy, cz = centre
    at = []
    for j in range(rings + 1):
        up = -0.5 * math.pi + math.pi * j / rings
        row = []
        for i in range(sides):
            a = math.tau * i / sides
            bump = 1.0 + swell * math.sin(3 * a + cx) * math.sin(2 * up + cz) * math.cos(up)
            unit = np.array([math.cos(up) * math.cos(a), math.sin(up), math.cos(up) * math.sin(a)])
            row.append((np.array([cx, cy, cz]) + unit * np.array(size) * bump, unit / np.array(size)))
        at.append(row)
    for j in range(rings):
        for i in range(sides):
            quad = [at[j][i], at[j][(i + 1) % sides], at[j + 1][(i + 1) % sides], at[j + 1][i]]
            if j == 0:
                del quad[1]
            elif j == rings - 1:
                del quad[3]
            normals = [n for _, n in quad]
            mossy = surface == "body" and np.mean([n[1] / np.linalg.norm(n) for n in normals]) > 0.7
            mesh.face([np.array([p[0], max(p[1], 0.0), p[2]]) for p, _ in quad], normals, "trim" if mossy else surface, level, tone)


def root_stones(mesh, shape):
    for x, z, size, turn in shape["stones"]:
        half = (size, size * 0.8, size * 0.8)
        lump(mesh, (x, size * 0.3, z), tuple(v * 0.86 for v in half), "body", SOLID, 0.75 + turn * 0.02, 3, 6, 0.0)
        lump(mesh, (x, size * 0.3, z), half, "body", FINE, 0.85, 8, 14, 0.24)
        lump(mesh, (x + size * 0.8, size * 0.1, z + size * 0.35), tuple(v * 0.45 for v in half), "body", MIDDLE, 0.7, 4, 8, 0.12)
        for i in range(26):
            a = math.tau * i / 26 + turn
            spot = np.array([x + size * 1.15 * math.cos(a), 0.0, z + size * 0.95 * math.sin(a)])
            tip = spot + np.array([mesh.rng.uniform(-0.12, 0.12), mesh.rng.uniform(0.18, 0.4), mesh.rng.uniform(-0.12, 0.12)])
            side = np.array([-math.sin(a), 0.0, math.cos(a)]) * 0.07
            mesh.both([spot - side, spot + side, tip], np.array([math.cos(a), 0.0, math.sin(a)]), "trim", MIDDLE if i % 2 else FINE, mesh.rng.uniform(0.6, 1.0))


KINDS = {"mindon": mindon, "elostirion": elostirion, "black_tower": black_tower, "root_stones": root_stones}


def shapes() -> list[dict]:
    places = json.loads(PLACES.read_text(encoding="utf-8"))["places"]
    return [shape for spec in places.values() for shape in spec["shapes"] if shape["kind"] in KINDS]


def made(shape: dict) -> bytes:
    mesh = Mesh(shape["file"])
    KINDS[shape["kind"]](mesh, shape)
    return mesh.glb()


def main() -> None:
    parser = argparse.ArgumentParser(description="Draws the elven landmarks of data/house_kit/forts.json into assets/house_parts/fort")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--out", type=Path, default=FOLDER)
    args = parser.parse_args()
    for shape in shapes():
        data, path = made(shape), args.out / f"{shape['file']}.glb"
        if args.check:
            if path.read_bytes() != data:
                raise SystemExit(f"{path.name} is older than forts.json: python3 -m tools.house_lab.elven_landmarks")
            continue
        fresh = path.with_suffix(".new")
        fresh.write_bytes(data)
        os.replace(fresh, path)
        print(path.name, len(data) // 1024, "KB")


assert SOLID > CORE > MIDDLE > 0.5 > FINE

if __name__ == "__main__":
    main()
