import argparse
import json
import math
import os
import random
import re
import shutil
import struct
import sys
import tempfile
from itertools import pairwise

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import drawn_leaves as D  # noqa: E402

PICTURE = "leaves.png"
CAP, TRIES = 500, 24
GRID = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "src", "shared", "core", "grid.gd")
with open(GRID, encoding="utf-8") as handle:
    STOREY = float(re.search(r"^const LEVEL_HEIGHT\b[^=]*=\s*([0-9.]+)", handle.read(), re.M)[1])
TIE = 0.12
SPRAY = {"ivy": "white", "briar": "rose"}
OPENING, SPRINGING, PITCH, CAPITAL = 1.4, 2.2, 2.0, 0.6
PIER = ((0.0, 0.31), (0.27, 0.31), (0.34, 0.225), (1.72, 0.225), (1.84, 0.275), (2.1, 0.31), (2.2, 0.31), (2.25, 0.255),
        (3.8, 0.255), (3.86, 0.335), (4.15, 0.335), (4.2, 0.255), (STOREY, 0.255))
WALL = ((0.0, 0.03), (0.33, 0.03), (0.36, 0.01), (3.8, 0.01), (3.86, 0.095), (4.15, 0.095), (4.2, 0.01), (STOREY, 0.01))
RAIL = ((-0.9, 0.265), (-0.77, 0.265), (-0.74, 0.345), (-0.45, 0.345), (-0.42, 0.265), (-0.01, 0.265), (0.0, 0.17), (1.0, 0.16))
POST = ((-1.0, 0.265), (-0.77, 0.265), (-0.74, 0.345), (-0.45, 0.345), (-0.42, 0.265), (-0.01, 0.265), (0.0, 0.21), (0.12, 0.21), (0.16, 0.175), (0.93, 0.175), (0.99, 0.21), (1.1, 0.2))


def front(profile):
    return lambda y: float(np.interp(y, *zip(*profile, strict=True)))


def beside_arch(points):
    x, y = PITCH - np.abs(points[:, 0]), points[:, 1]
    return bool(np.where(y < SPRINGING, np.abs(points[:, 0]) <= CAPITAL, (y > SPRINGING + OPENING) | (np.hypot(x, y - SPRINGING) >= OPENING)).all())


class Growth:
    def __init__(self, name, sheet, low, high, free=lambda points: True):
        self.name, self.sheet = name, sheet
        self.low, self.high, self.free = np.array(low), np.array(high), free
        self.rng = random.Random(name)
        self.verts, self.faces, self.uvs = [], [], []

    def holds(self, corners):
        a, b, c, d = corners
        points = np.array([a, b, c, d, (a + b) / 2, (b + c) / 2, (c + d) / 2, (d + a) / 2, (a + c) / 2])
        return bool((points >= self.low).all() and (points <= self.high).all()) and self.free(points)

    def face(self, corners, kind, spots):
        start = len(self.verts)
        self.verts += [tuple(float(v) for v in corner) for corner in corners]
        for ring in ((0, 1, 2), (0, 2, 3)):
            if min(float(np.abs(corners[i] - corners[k]).max()) for i, k in pairwise((*ring, ring[0]))) < 1e-6:
                continue
            self.faces.append([start + i for i in ring])
            self.uvs.append([self.sheet.spot(kind, *spots[i]) for i in ring])

    def card(self, root, along, out, kind, high, sunk=0.0):
        _, _, wide, tall = self.sheet.places[kind]
        half = high * wide / tall / 2
        along = np.array(along, float) / np.linalg.norm(along)
        out = np.array(out, float) - along * (np.array(out) @ along)
        side = np.cross(along, out)
        side /= np.linalg.norm(side)
        root = np.array(root, float) - along * high * sunk
        corners = [root - side * half, root + side * half, root + side * half + along * high, root - side * half + along * high]
        if not self.holds(corners):
            return False
        self.face(corners, kind, ((0, 0), (1, 0), (1, 1), (0, 1)))
        return True

    def spray(self, root, along, kind, size):
        rng = self.rng
        for tried in range(TRIES):
            loose = 0.25 + 0.03 * tried
            aim = np.array(along) + np.array([rng.uniform(-loose, loose), rng.uniform(-loose, loose), rng.uniform(-0.3, 0.1)])
            facing = (rng.uniform(-0.5, 0.5), rng.uniform(-0.1, 0.6), -1.0)
            if self.card(root, aim, facing, "%s-%d" % (kind, rng.randrange(4)), rng.uniform(*size) * (1.0 - 0.02 * tried), 0.12):
                return

    def bloom(self, root, kind, size):
        rng = self.rng
        for tried in range(TRIES):
            loose = 0.06 + 0.01 * tried
            at = np.array(root) + np.array([rng.uniform(-loose, loose), rng.uniform(-loose, loose), -rng.uniform(0.05, 0.11)])
            turn = rng.uniform(-0.7, 0.7)
            facing = rng.uniform(-0.45, 0.45), rng.uniform(0.0, 0.5), -1.0
            if self.card(at, (math.sin(turn), math.cos(turn), -0.2), facing, "%s-%d" % (kind, rng.randrange(2)), rng.uniform(*size), 0.5):
                return

    def stem(self, path, wide):
        path = [np.array(p, float) for p in path]
        rows = []
        for i, point in enumerate(path):
            ahead = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            across = np.cross(ahead, (0.0, 0.25, -1.0))
            half = wide / 2 * (1.0 - 0.55 * i / (len(path) - 1))
            rows.append((point - across / np.linalg.norm(across) * half, point + across / np.linalg.norm(across) * half))
        for i, ((a, b), (c, d)) in enumerate(pairwise(rows)):
            if self.holds([a, b, d, c]):
                self.face([a, b, d, c], "stem", ((0, i % 2), (1, i % 2), (1, 1 - i % 2), (0, 1 - i % 2)))

    def object(self, image):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.verts], [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for face, uvs in zip(mesh.polygons, self.uvs, strict=True):
            for loop, uv in zip(face.loop_indices, uvs, strict=True):
                layer.data[loop].uv = uv
        made = bpy.data.materials.new("leaves")
        made.use_nodes = True
        nodes, links = made.node_tree.nodes, made.node_tree.links
        shader, look, edge = nodes["Principled BSDF"], nodes.new("ShaderNodeTexImage"), nodes.new("ShaderNodeMath")
        shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.9, 0.0
        look.image, edge.operation = image, "ROUND"
        links.new(look.outputs["Color"], shader.inputs["Base Color"])
        links.new(look.outputs["Alpha"], edge.inputs[0])
        links.new(edge.outputs[0], shader.inputs["Alpha"])
        mesh.materials.append(made)
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)


def along(path, share):
    at = min(max(share, 0.0), 1.0) * (len(path) - 1)
    k = min(int(at), len(path) - 2)
    a, b = (np.array(p, float) for p in path[k:k + 2])
    return a + (b - a) * (at - k), (b - a) / np.linalg.norm(b - a)


def trunk(rng, face, start, end, low, high, sway, steps):
    shift, waves = rng.uniform(0.0, math.tau), rng.uniform(1.0, 1.7)
    out = []
    for i in range(steps + 1):
        share = i / steps
        y = low + (high - low) * share
        out.append((start + (end - start) * share + sway * math.sin(shift + math.tau * waves * share) * math.sin(math.pi * share), y, -face(y) - 0.015))
    return out


def branch(face, root, turn, long, droop, lean, steps=3):
    out = []
    for i in range(steps + 1):
        share = i / steps
        y = root[1] + long * (math.cos(turn) * share - droop * share ** 2.2)
        out.append((root[0] + long * math.sin(turn) * share ** 0.9, y, -face(y) - 0.02 - lean * math.sin(0.66 * math.pi * share)))
    return out


def climb(growth, face, kind, trunks, reach, branches, knots, size=(0.31, 0.46), open_top=False):
    rng, flower = growth.rng, SPRAY[kind]
    low, high = trunks[0][0][1], max(path[-1][1] for path in trunks)
    for path in trunks:
        growth.stem(path, 0.05)
    masses = [(rng.uniform(0.0, 1.0) + k) / 5 for k in range(5)]
    made = []
    for i in range(branches):
        share = (i + rng.uniform(0.1, 0.9)) / branches
        near = min(masses, key=lambda mass, share=share: abs(mass - share))
        share += 0.45 * (near - share)
        path = trunks[i % len(trunks)]
        root, _ = along(path, share)
        side = (-1, 1)[(i // len(trunks) + i) % 2]
        wide = reach((root[1] - low) / (high - low)) * rng.uniform(0.45, 1.0)
        turn = side * rng.uniform(0.45, 1.35)
        long = max(wide - side * root[0], 0.14) / abs(math.sin(turn)) ** 0.7
        grown = branch(face, root, turn, long, rng.uniform(0.5, 1.15), rng.uniform(0.05, 0.16) + 0.3 * wide * rng.random())
        growth.stem(grown[:-1], 0.022)
        shares = (0.2, 0.5, 0.78, 0.95) if long > 0.62 else (0.2, 0.6, 0.85) if long > 0.4 else (0.1, 0.6)
        for step in shares:
            at, ahead = along(grown, step - rng.uniform(0.0, 0.12))
            growth.spray(at, ahead + np.array((rng.uniform(-0.55, 0.55), rng.uniform(-0.5, 0.5), 0.0)), kind, size)
        made.append(grown)
    for i in range(branches // 2):
        at, ahead = along(trunks[i % len(trunks)], (i + rng.uniform(0.0, 0.9)) / (branches // 2) * 0.94)
        growth.spray(at, ahead + np.array((rng.uniform(-0.9, 0.9), 0.0, 0.0)), kind, size)
    if open_top:
        for x in (-TIE, TIE):
            growth.spray((x, high - 0.42, -face(high) - 0.03), (0.0, 1.0, 0.0), kind, size)
    for i in range(knots):
        grown = made[int((i + rng.uniform(0.2, 0.8)) / knots * len(made))]
        for _ in range(rng.choice((1, 2, 3))):
            at, _ = along(grown, rng.uniform(0.3, 0.9))
            growth.bloom(at, flower, (0.21, 0.31) if flower == "rose" else (0.14, 0.2))


def hang(growth, face, kind, roots, longest, knots, size=(0.26, 0.38), spread=0.16):
    rng, flower = growth.rng, SPRAY[kind]
    made = []
    for root in roots:
        long = longest(root[0]) * rng.uniform(0.55, 1.0)
        drift, lean = rng.uniform(-spread, spread), rng.uniform(0.05, 0.17)
        path = []
        steps = max(2, round(long / 0.3))
        for i in range(steps + 1):
            share = i / steps
            y = root[1] + 0.07 * math.sin(math.pi * min(1.0, 3.0 * share)) - long * share
            path.append((root[0] + drift * share ** 1.5, y, min(root[2] - 0.12 * min(1.0, 4.0 * share), -face(y) - 0.02 - lean * math.sin(math.pi * (0.25 + 0.6 * share)))))
        growth.stem(path[:-1], 0.02)
        cards = max(2, round(long / 0.17))
        for i in range(cards):
            at, ahead = along(path, (i + rng.uniform(0.0, 0.6)) / cards * 0.86)
            growth.spray(at, ahead + np.array((rng.choice((-1, 1)) * rng.uniform(0.15, 0.75), 0.0, 0.0)), kind, size)
        made.append(path)
    for _ in range(knots):
        path = rng.choice(made)
        for _ in range(rng.choice((1, 2))):
            at, _ = along(path, rng.uniform(0.05, 0.8))
            growth.bloom(at, flower, (0.18, 0.26) if flower == "rose" else (0.12, 0.17))


def swell(*points):
    return front(points)


def pier(sheet, name, kind):
    growth = Growth(name, sheet, (-1.1, 0.0, -0.8), (1.1, STOREY, -0.2), beside_arch)
    face = front(PIER)
    trunks = [trunk(growth.rng, face, side * TIE, side * TIE, 0.0, STOREY, 0.09, 12) for side in (-1, 1)]
    climb(growth, face, kind, trunks, swell((0.0, 0.42), (0.2, 0.34), (0.42, 0.42), (0.6, 0.72), (0.78, 1.0), (0.9, 0.7), (1.0, 0.4)), 36, 10, open_top=True)
    return growth


def wall(sheet, name, kind):
    growth = Growth(name, sheet, (-0.8, 0.0, -0.6), (0.8, 3.8, 0.0))
    face = front(WALL)
    trunks = [trunk(growth.rng, face, side * TIE, end, 0.0, high, 0.08, 9) for side, end, high in ((-1, -0.3, 3.35), (1, 0.2, 2.9))]
    climb(growth, face, kind, trunks, swell((0.0, 0.35), (0.3, 0.6), (0.55, 0.78), (0.75, 0.6), (1.0, 0.25)), 36, 10)
    return growth


def through(sheet, name, kind):
    growth = Growth(name, sheet, (-0.8, 0.0, -0.6), (0.8, STOREY, 0.0))
    face = front(WALL)
    trunks = [trunk(growth.rng, face, side * TIE, side * TIE, 0.0, STOREY, 0.12, 12) for side in (-1, 1)]
    climb(growth, face, kind, trunks, swell((0.0, 0.4), (0.25, 0.6), (0.5, 0.78), (0.8, 0.55), (1.0, 0.4)), 36, 10, open_top=True)
    return growth


def eave(sheet, name, kind):
    growth = Growth(name, sheet, (-0.85, -2.3, -0.6), (0.85, 0.0, 0.0))
    rng = growth.rng
    roots = [(-0.6 + 1.2 * i / 14 + rng.uniform(-0.03, 0.03), -0.05, -0.05) for i in range(15)]
    hang(growth, lambda y: 0.095 if y > -0.32 else 0.01, kind, roots, swell((-0.6, 0.9), (-0.25, 2.3), (0.05, 1.6), (0.3, 2.1), (0.6, 0.8)), 12)
    return growth


def rail(sheet, name, kind):
    growth = Growth(name, sheet, (-1.1, -1.0, -0.65), (1.1, 1.3, 0.15))
    rng = growth.rng
    roots = [(-0.86 + 1.72 * i / 18 + rng.uniform(-0.04, 0.04), 1.02, -0.02) for i in range(19)]
    hang(growth, front(RAIL), kind, roots, swell((-0.9, 0.8), (-0.6, 1.75), (-0.25, 1.0), (0.05, 0.6), (0.4, 1.5), (0.65, 2.1), (0.9, 1.1)), 13)
    for x in (-0.75, -0.5, -0.2, 0.1, 0.4, 0.7):
        growth.spray((x, 1.0, -0.06), (rng.uniform(-1.0, 1.0), 0.45, -0.3), kind, (0.26, 0.36))
    return growth


def post(sheet, name, kind, fall):
    growth = Growth(name, sheet, (-0.6, -fall, -0.7), (0.6, 1.35, 0.0))
    rng, face = growth.rng, front(POST)
    trunks = [trunk(rng, face, side * 0.06, side * 0.1, 0.0, 1.08, 0.05, 4) for side in (-1, 1)]
    climb(growth, face, kind, trunks, swell((0.0, 0.3), (0.6, 0.4), (1.0, 0.45)), 12, 4, (0.24, 0.34))
    roots = [(-0.26 + 0.52 * i / 8, 1.08 - 0.5 * (i % 3 == 1), -0.17) for i in range(9)]
    hang(growth, face, kind, roots, swell((-0.26, fall * 0.8), (-0.05, fall + 0.85), (0.12, fall + 0.4), (0.26, fall * 0.9)), 5, (0.24, 0.34), 0.2)
    return growth


def planted(growth, inside, foot, herbs, blooms, kind):
    rng = growth.rng
    for i in range(herbs):
        x, z = inside(rng, i / herbs)
        lean = np.array((0.7 * x, 1.0, 0.7 * (z - growth.high[2] + 0.15)))
        for _ in range(TRIES):
            turn = rng.uniform(-1.0, 1.0)
            name = "herb-%d" % (rng.random() < 0.45) if rng.random() < 0.72 else "%s-%d" % (kind, rng.randrange(4))
            if growth.card((x, foot, z), lean + np.array((rng.uniform(-0.3, 0.3), 0.0, rng.uniform(-0.35, 0.1))), (math.sin(turn), 0.3, -math.cos(turn)), name, rng.uniform(0.2, 0.36)):
                break
    for i in range(blooms):
        x, z = inside(rng, i / blooms)
        for _ in range(TRIES):
            root, up, facing = (x, foot + rng.uniform(0.17, 0.3), z), (rng.uniform(-0.4, 0.4), 1.0, -0.5), (rng.uniform(-0.4, 0.4), 0.8, -1.0)
            if growth.card(root, up, facing, "%s-%d" % (SPRAY[kind], rng.randrange(2)), rng.uniform(0.14, 0.24), 0.5):
                break


def bed(sheet, name, kind):
    growth = Growth(name, sheet, (-0.6, 0.0, -1.15), (0.6, 0.55, -0.27))
    ring = lambda reach, y: [np.array((0.6 * reach * math.cos(t), y, -0.28 - 0.84 * reach * math.sin(t))) for t in (math.pi * k / 10 for k in range(11))]
    kerb, top, lip = ring(1.0, 0.0), ring(0.99, 0.07), ring(0.87, 0.07)
    for low, high in ((kerb, top), (top, lip)):
        for (a, b), (c, d) in zip(pairwise(low), pairwise(high), strict=True):
            growth.face([a, b, d, c], "stone", ((0, 0), (1, 0), (1, 1), (0, 1)))
    soil = ring(0.88, 0.05)
    for i in range(5):
        growth.face([soil[i], soil[i + 1], soil[9 - i], soil[10 - i]], "soil", ((0, 0), (1, 0), (1, 1), (0, 1)))

    def inside(rng, share):
        turn, reach = math.pi * rng.uniform(0.04, 0.96), 0.82 * math.sqrt(share + 0.02)
        return 0.6 * reach * math.cos(turn), -0.3 - 0.8 * reach * math.sin(turn)

    planted(growth, inside, 0.05, 150, 38, kind)
    return growth


def box(sheet, name, kind):
    growth = Growth(name, sheet, (-0.7, 0.0, -0.55), (0.7, 0.55, 0.0))
    long, deep, high, rim = 0.6, 0.4, 0.15, 0.05
    flat = ((0, 0), (1, 0), (1, 1), (0, 1))
    outer = [np.array(p) for p in ((-long, 0.0, 0.0), (-long, 0.0, -deep), (long, 0.0, -deep), (long, 0.0, 0.0))]
    inner = [np.array(p) for p in ((-long + rim, high, 0.0), (-long + rim, high, -deep + rim), (long - rim, high, -deep + rim), (long - rim, high, 0.0))]
    lift, sink = np.array((0.0, high, 0.0)), np.array((0.0, -0.03, 0.0))
    for (a, b), (c, d) in zip(pairwise(outer), pairwise(inner), strict=True):
        growth.face([a, b, b + lift, a + lift], "stone", flat)
        growth.face([a + lift, b + lift, d, c], "stone", flat)
    growth.face([p + sink for p in inner], "soil", flat)
    planted(growth, lambda rng, share: (-0.5 + ((share * 97 * 0.618) % 1.0), -rng.uniform(0.07, 0.32)), high - 0.03, 130, 34, kind)
    return growth


PARTS = {"green-pier-ivy": lambda sheet, name: pier(sheet, name, "ivy"), "green-pier-rose": lambda sheet, name: pier(sheet, name, "briar"),
         "green-wall-ivy": lambda sheet, name: wall(sheet, name, "ivy"), "green-wall-rose": lambda sheet, name: wall(sheet, name, "briar"),
         "green-through-ivy": lambda sheet, name: through(sheet, name, "ivy"), "green-through-rose": lambda sheet, name: through(sheet, name, "briar"),
         "green-hang-eave": lambda sheet, name: eave(sheet, name, "ivy"), "green-hang-rail": lambda sheet, name: rail(sheet, name, "ivy"),
         "green-post-a": lambda sheet, name: post(sheet, name, "ivy", 0.95), "green-post-b": lambda sheet, name: post(sheet, name, "briar", 0.5),
         "green-bed": lambda sheet, name: bed(sheet, name, "ivy"), "green-box": lambda sheet, name: box(sheet, name, "briar")}


def grown(name, sheet):
    growth = PARTS[name](sheet, name)
    points = np.array(growth.verts)
    if len(growth.faces) > CAP or (points < growth.low - 1e-6).any() or (points > growth.high + 1e-6).any():
        raise ValueError("%s: %d triangles, %s to %s" % (name, len(growth.faces), points.min(0).round(3), points.max(0).round(3)))
    return growth


def linked(path, picture, cut=True):
    with open(path, "rb") as file:
        data = file.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc, held = json.loads(data[20:20 + size]), data[28 + size:]
    made = doc["materials"][0]
    if len(doc["images"]) != 1 or (made.get("alphaMode") == "MASK") != cut or bool(made.get("doubleSided")) != cut:
        raise ValueError("%s is not %s with one picture" % (path, "a two-sided cut-out" if cut else "a solid"))
    gone = doc["images"][0]["bufferView"]
    doc["images"] = [{"name": os.path.splitext(picture)[0], "uri": picture}]
    views, packed = [], b""
    for at, view in enumerate(doc["bufferViews"]):
        if at == gone:
            continue
        start = view.get("byteOffset", 0)
        views.append({**view, "byteOffset": len(packed)})
        packed += held[start:start + view["byteLength"]]
        packed += b"\0" * (-len(packed) % 4)
    for accessor in doc["accessors"]:
        accessor["bufferView"] -= accessor["bufferView"] > gone
    doc["bufferViews"], doc["buffers"] = views, [{"byteLength": len(packed)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(packed)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(packed), b"BIN\0") + packed)


def painted(sheet, path):
    image = bpy.data.images.new("leaves", D.WIDE, D.HIGH, alpha=True)
    image.pixels.foreach_set(sheet.pixels[::-1].astype(np.float32).ravel())
    image.filepath_raw, image.file_format = path, "PNG"
    image.save()


def write(growth, picture, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    growth.object(bpy.data.images.load(picture))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_image_format="AUTO", export_animations=False)
    linked(path, os.path.basename(picture))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the living green of Rivendell's great house (docs/current/house-parts.md): one picture and one GLB each that names it")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    sheet = D.drawn()
    growths = [grown(name, sheet) for name in PARTS]
    with tempfile.TemporaryDirectory() as folder:
        picture = os.path.join(folder, PICTURE)
        painted(sheet, picture)
        for growth in growths:
            write(growth, picture, os.path.join(folder, growth.name + ".glb"))
        os.makedirs(args.out, exist_ok=True)
        for name in (PICTURE, *(growth.name + ".glb" for growth in growths)):
            shutil.copyfile(os.path.join(folder, name), os.path.join(args.out, name))
    for growth in growths:
        print("rivendell_green: %s %d triangles" % (growth.name, len(growth.faces)))


if __name__ == "__main__":
    main()
