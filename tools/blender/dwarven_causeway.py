import argparse
import json
import math
import os
import random
import struct
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

SIDE, FINE = 1024, 256.0
HALF, CELL, FOOT = 3.5, 8.0, -14.0
KERB_OUT, KERB_IN = 0.05, 0.43
STONE, SLABS, TORN, KNOT = range(4)
PLACES = {STONE: (4, 512), SLABS: (524, 300), TORN: (832, 92), KNOT: (932, 76)}
COURSE = 128
SHAPES = {
    "tee": {"outline": [(-8, 3.5), (-8, -3.5), (-3.5, -3.5), (-3.5, -8), (3.5, -8), (3.5, -3.5), (8, -3.5), (8, 3.5)],
            "decks": [((-8, 8), (-3.5, 3.5), 0), ((-3.5, 3.5), (-8, -3.5), 1)],
            "piers": [(-6, 3.5), (-2, 3.5), (2, 3.5), (6, 3.5), (-6, -3.5), (6, -3.5), (-3.5, -6), (3.5, -6)]},
    "bend": {"outline": [(-8, 3.5), (-8, -3.5), (-3.5, -3.5), (-3.5, -8), (3.5, -8), (3.5, 3.5)],
             "decks": [((-8, 3.5), (-3.5, 3.5), 0), ((-3.5, 3.5), (-8, -3.5), 1)],
             "piers": [(-6, 3.5), (-2, 3.5), (2, 3.5), (3.5, 2), (3.5, -2), (3.5, -6), (-6, -3.5), (-3.5, -6)]},
}
LEVELS = {
    "": {"along": 2.0, "rise": 2.0, "paving": True, "kerb": 1.3, "chamfer": True, "dust": 0.55, "stones": 58, "band": True},
    "_LOD1": {"along": 4.0, "rise": 2.0, "paving": True, "kerb": 1.3, "chamfer": False, "dust": 1.6, "stones": 14, "band": True},
    "_LOD2": {"along": 16.0, "rise": 4.0, "paving": False, "kerb": 16.0, "chamfer": False, "dust": 0.0, "stones": 0, "band": False},
}


def smooth(a, rounds):
    for _ in range(rounds):
        a = (a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5.0
    return a


def cloud(rng, high, wide, cell, rounds=2):
    rough = rng.random((max(1, high // cell), max(1, wide // cell)))
    big = np.kron(rough, np.ones((cell, cell)))
    big = np.tile(big, (high // big.shape[0] + 1, wide // big.shape[1] + 1))[:high, :wide]
    big = smooth(big, rounds * cell * cell // 6 + 2)
    return (big - big.mean()) / (big.std() + 1e-6)


def pictures(folder, kit):
    rng = np.random.default_rng(118667)
    wall, gate = G.picture("wall", folder, kit), G.picture("gate", folder, kit)
    stones = [G.cut(wall, *place) for place in G.STONES[:3]]
    light, dark = G.cut(gate, *G.LIGHT_FROM["gate"]), G.cut(gate, *G.GRANITE)
    tone = np.mean([s.mean((0, 1)) for s in stones], 0)

    def grain(high, wide):
        source = stones[rng.integers(len(stones))]
        patch = np.tile(np.concatenate([source, source[::-1]], 0), (math.ceil(high / source.shape[0]), math.ceil(wide / source.shape[1]) + 1, 1))
        y, x = rng.integers(max(1, patch.shape[0] - high)), rng.integers(max(1, patch.shape[1] - wide))
        patch = patch[y:y + high, x:x + wide]
        return patch - patch.mean((0, 1))

    colour = np.full((SIDE, SIDE, 3), tone * 0.5, np.float32)
    relief = np.zeros((SIDE, SIDE))
    top, high = PLACES[STONE]
    colour[top - 4:top + high + 4] = tone * 0.25
    wobble = cloud(rng, COURSE, SIDE, 16, 1)
    for row in range(high // COURSE):
        x, edges = 0, []
        while x < SIDE:
            wide = int(rng.integers(150, 330))
            if SIDE - x - wide < 150:
                wide = SIDE - x
            edges.append((x, wide))
            x += wide
        shift = int(rng.integers(SIDE))
        for x, wide in edges:
            yy, xx = np.mgrid[0:COURSE, 0:wide]
            near = np.minimum(np.minimum(xx, wide - 1 - xx), np.minimum(yy, COURSE - 1 - yy)).astype(float)
            corner = np.minimum(xx, wide - 1 - xx) + np.minimum(yy, COURSE - 1 - yy)
            near = np.minimum(near, (corner - rng.uniform(0, 16)) * 0.8) + wobble[:, x:x + wide] * 1.3
            rise = np.clip((near - 2.0) / 8.0, 0.0, 1.0)
            patch = tone * rng.uniform(0.82, 1.14) + grain(COURSE, wide) * 1.3
            lit = 0.28 + 0.72 * np.clip((near - 0.8) / 4.5, 0, 1)
            rim = 1.0 + 0.18 * np.exp(-((near - 9.0) / 3.0) ** 2)
            here = np.ix_(np.arange(top + row * COURSE, top + (row + 1) * COURSE), (np.arange(x, x + wide) + shift) % SIDE)
            colour[here] = patch * (lit * rim)[..., None]
            relief[here] = rise * 7.0 + rng.uniform(-0.8, 0.8) + grain(COURSE, wide).mean(2) * 16.0
    colour[top:top + high] *= (1.0 + 0.1 * np.clip(cloud(rng, high, SIDE, 64), -2, 2))[..., None]
    top, high = PLACES[SLABS]
    face = np.concatenate([grain(high, 256) for _ in range(4)], 1)
    worn = cloud(rng, high, SIDE, 32)
    cracks = np.zeros((high, SIDE))
    for _ in range(7):
        x, y, course = rng.uniform(0, SIDE), rng.uniform(0, high), rng.uniform(0, 2 * math.pi)
        for step in range(int(rng.integers(60, 170))):
            if step % 9 == 0:
                aim = course + rng.normal(0, 0.45)
            x, y = x + math.cos(aim), y + math.sin(aim)
            if 1 <= y < high - 1:
                cracks[int(y), int(x) % SIDE] = 1.0
    cracks = np.clip(smooth(cracks, 1) * 2.4, 0, 1)
    flags = light.mean((0, 1)) * 0.55 + tone * 0.45
    colour[top - 4:top + high + 4] = np.pad(flags * (0.97 + 0.07 * worn[..., None]) + face * 1.2 - cracks[..., None] * 0.1, ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = worn * 0.4 + face.mean(2) * 12.0 - cracks * 1.5
    top, high = PLACES[TORN]
    lumps = cloud(rng, high, SIDE, 8, 1) * 1.6 + cloud(rng, high, SIDE, 4, 1) + rng.normal(0, 0.5, (high, SIDE))
    shade = np.clip(0.92 + 0.08 * cloud(rng, high, SIDE, 16) + 0.09 * cloud(rng, high, SIDE, 4, 1), 0.5, 1.35)
    dusty = tone * 0.6 + np.array((0.42, 0.385, 0.33)) * 0.4
    colour[top - 4:top + high + 4] = np.pad(dusty * shade[..., None] + rng.normal(0, 0.02, (high, SIDE, 1)), ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = lumps * 1.2
    top, high = PLACES[KNOT]
    band = G.weave(G.graded(np.tile(stones[0], (1, 2, 1)), light.mean((0, 1)), 1.2), dark, 4.0, high / FINE, 4.0 / 12)[:, :SIDE]
    colour[top - 4:top + high + 4] = np.pad(band, ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = band.mean(2) * 12.0
    dy, dx = (np.roll(relief, -1, 0) - np.roll(relief, 1, 0)) / 2, (np.roll(relief, -1, 1) - np.roll(relief, 1, 1)) / 2
    bump = np.stack([-dx, dy, np.full_like(dx, 1.6)], 2)
    return np.clip(colour, 0, 1), bump / np.linalg.norm(bump, axis=2, keepdims=True) * 0.5 + 0.5


def saved(path, pixels, plain):
    image = bpy.data.images.new(os.path.basename(path), pixels.shape[1], pixels.shape[0])
    if plain:
        image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.concatenate([pixels[::-1], np.ones((*pixels.shape[:2], 1))], 2).astype(np.float32).ravel())
    image.filepath_raw, image.file_format = path, "JPEG"
    image.save(quality=90)


def inset(outline, by):
    made = []
    for i, at in enumerate(outline):
        before, after = outline[i - 1], outline[(i + 1) % len(outline)]
        shift = [0.0, 0.0]
        for a, b in ((before, at), (at, after)):
            run = (b[0] - a[0], b[1] - a[1])
            long = math.hypot(*run)
            shift[0] -= run[1] / long * by
            shift[1] += run[0] / long * by
        made.append((at[0] + shift[0] * (abs(at[0]) < CELL), at[1] + shift[1] * (abs(at[1]) < CELL)))
    return made


def is_end(a, b):
    return any(abs(a[i]) == CELL and a[i] == b[i] for i in (0, 1))


class Piece:
    def __init__(self, name, level):
        self.name, self.rules = name, LEVELS[level]
        self.rng = random.Random("causeway " + name)
        self.faces = []

    def put(self, corners, kind, shift=(0.0, 0.0), tone=1.0, soft=False):
        normal = (Vector(corners[1]) - Vector(corners[0])).cross(Vector(corners[2]) - Vector(corners[0])).normalized()
        self.faces.append(([tuple(c) for c in corners], self.pinned(kind, corners, normal, shift), [shade(c) * tone for c in corners], soft))

    @staticmethod
    def pinned(kind, corners, normal, shift):
        top, high = PLACES[kind]
        axis = max(range(3), key=lambda i: abs(normal[i]))
        axes = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[axis]
        flat = [(c[axes[0]], c[axes[1]]) for c in corners]
        low = [min(p[i] for p in flat) for i in (0, 1)]
        reach = [max(p[i] for p in flat) - low[i] for i in (0, 1)]
        if kind == STONE:
            return [(p[0] / 4.0 + shift[0], (top + high - (p[1] - low[1]) / max(2.0, reach[1]) * high) / SIDE) for p in flat]
        if kind == KNOT:
            return [(p[0] / 4.0, (top + high * (1.0 - (p[1] - low[1]) / reach[1])) / SIDE) for p in flat]
        if reach[1] > high / FINE and reach[0] < reach[1]:
            flat, low, reach = [(b, a) for a, b in flat], low[::-1], reach[::-1]
        scale = min(1.0, high / FINE / max(reach[1], 1e-6))
        slack = high / FINE - reach[1] * scale
        return [((p[0] - low[0]) * scale / 4.0 + shift[0], (top + (slack * shift[1] + (p[1] - low[1]) * scale) * FINE) / SIDE) for p in flat]

    def shift(self):
        return self.rng.random(), self.rng.random()

    def strips(self, outline, low, high, low_z, high_z, kind, tone=1.0):
        a, b = inset(outline, low), inset(outline, high)
        for i in range(len(outline)):
            j = (i + 1) % len(outline)
            if is_end(outline[i], outline[j]):
                continue
            long = math.dist(a[i], a[j])
            count = max(1, round(long / self.rules["along"]))
            for k in range(count):
                s, t = k / count, (k + 1) / count
                spot = lambda ring, share, z: (ring[i][0] + (ring[j][0] - ring[i][0]) * share, ring[i][1] + (ring[j][1] - ring[i][1]) * share, z)
                self.put([spot(a, s, low_z), spot(a, t, low_z), spot(b, t, high_z), spot(b, s, high_z)], kind, (0.31 * (i % 3), 0.5), tone)

    def heights(self, top):
        rows = [FOOT]
        while rows[-1] + self.rules["rise"] < top - 0.3:
            rows.append(rows[-1] + self.rules["rise"])
        return rows + [top]

    def body(self, shape):
        outline = shape["outline"]
        foot = -0.86 if self.rules["band"] else -0.3
        rows = self.heights(foot)
        for low, high in zip(rows, rows[1:], strict=False):
            self.strips(outline, 0.24, 0.24, low, high, STONE)
        if self.rules["band"]:
            self.strips(outline, 0.24, 0.08, -0.86, -0.8, SLABS, 0.55)
            self.strips(outline, 0.08, 0.08, -0.8, -0.68, SLABS, 0.85)
            self.strips(outline, 0.08, 0.15, -0.68, -0.64, SLABS, 0.95)
            self.strips(outline, 0.15, 0.15, -0.64, -0.34, KNOT)
            self.strips(outline, 0.15, 0.0, -0.34, -0.3, SLABS, 0.45)
        else:
            self.strips(outline, 0.24, 0.0, -0.3, -0.3, SLABS, 0.45)
        self.strips(outline, 0.0, 0.0, -0.3, -0.04, SLABS, 0.95)
        self.strips(outline, 0.0, 0.04, -0.04, 0.0, SLABS)
        for at in shape["piers"]:
            self.pier(at, foot)
        self.ends(outline)

    def pier(self, at, foot):
        out = (0, 1 if at[1] > 0 else -1) if abs(at[1]) == HALF else (1 if at[0] > 0 else -1, 0)
        if abs(at[0]) == HALF and abs(at[1]) == HALF:
            raise ValueError("a pier on a corner")
        side = (-out[1], out[0])
        spot = lambda s, t, z: (at[0] + side[0] * s + out[0] * t, at[1] + side[1] * s + out[1] * t, z)
        rows = self.heights(foot)
        for low, high in zip(rows, rows[1:], strict=False):
            for a, b in (((-0.55, -0.24), (-0.55, -0.04)), ((-0.55, -0.04), (0.55, -0.04)), ((0.55, -0.04), (0.55, -0.24))):
                self.put([spot(*a, low), spot(*b, low), spot(*b, high), spot(*a, high)], STONE, (0.17, 0), 1.06)
        self.put([spot(-0.55, -0.04, foot), spot(0.55, -0.04, foot), spot(0.55, -0.24, foot + 0.06), spot(-0.55, -0.24, foot + 0.06)], SLABS, tone=0.8)

    def ends(self, outline):
        ring = inset(outline, 0.24)
        for i in range(len(outline)):
            a, b = ring[i], ring[(i + 1) % len(ring)]
            if is_end(outline[i], outline[(i + 1) % len(ring)]):
                rows = self.heights(-0.04)
                for low, high in zip(rows, rows[1:], strict=False):
                    self.put([(*a, low), (*b, low), (*b, high), (*a, high)], STONE, tone=0.6)

    def deck(self, shape):
        for across, along, turned in shape["decks"]:
            low, high = (across[0], along[0]), (across[1], along[1])
            level = -0.03 if self.rules["paving"] else 0.0
            self.put([(low[0], low[1], level), (high[0], low[1], level), (high[0], high[1], level), (low[0], high[1], level)], SLABS, tone=0.3 if self.rules["paving"] else 0.9)
            if not self.rules["paving"]:
                continue
            open_low, open_high = [low[i] + (0.0 if abs(low[i]) == CELL else KERB_IN - 0.04) for i in (0, 1)], [high[i] - (0.0 if abs(high[i]) == CELL else KERB_IN - 0.04) for i in (0, 1)]
            if turned:
                open_high[1] = high[1] + KERB_IN - 0.05
            long, wide = (1, 0) if turned else (0, 1)
            rows = 5
            for row in range(rows):
                deep = (open_high[wide] - open_low[wide]) / rows
                at, end = open_low[long], open_high[long]
                first = True
                while at < end - 0.01:
                    size = self.rng.uniform(1.05, 2.1) * (0.6 if first and row % 2 else 1.0)
                    if end - at - size < 0.8:
                        size = end - at
                    a, b = [0.0, 0.0], [0.0, 0.0]
                    a[long], b[long] = at, at + size
                    a[wide], b[wide] = open_low[wide] + row * deep, open_low[wide] + (row + 1) * deep
                    self.slab(a, b)
                    at += size
                    first = False

    def slab(self, low, high, base=-0.03, top=0.0, trim=0.013, joint=0.004, kind=SLABS, tone=None):
        tone = self.rng.uniform(0.84, 1.0) if tone is None else tone
        shift = self.shift()
        low, high = [v + joint for v in low], [v - joint for v in high]
        ring = [(low[0], low[1]), (high[0], low[1]), (high[0], high[1]), (low[0], high[1])]
        if not self.rules["chamfer"]:
            trim = 0.0
        inner = [(low[0] + trim, low[1] + trim), (high[0] - trim, low[1] + trim), (high[0] - trim, high[1] - trim), (low[0] + trim, high[1] - trim)]
        self.put([(*p, top) for p in inner], kind, shift, tone)
        if trim or top - base > 0.05:
            for i in range(4):
                j = (i + 1) % 4
                self.put([(*ring[i], base), (*ring[j], base), (*inner[j], top), (*inner[i], top)], kind, shift, tone * 0.78)

    def rails(self, shape):
        outline = shape["outline"]
        for i, a in enumerate(outline):
            b = outline[(i + 1) % len(outline)]
            if not is_end(a, b):
                yield a, b

    def kerb(self, shape):
        for a, b in self.rails(shape):
            long, run = math.dist(a, b), [(b[k] - a[k]) / math.dist(a, b) for k in (0, 1)]
            into = (-run[1], run[0])
            inner = [KERB_IN if self.turns(shape, p, into, run) else 0.0 for p in (a, b)]
            ends = [abs(p[0]) == CELL or abs(p[1]) == CELL for p in (a, b)]
            at = 0.0 if ends[0] else KERB_IN if inner[0] else -KERB_OUT
            end = long if ends[1] else long - KERB_OUT if inner[1] else long + KERB_IN
            while at < end - 0.01:
                size = self.rules["kerb"] * self.rng.uniform(0.75, 1.25)
                if end - at - size < 0.6:
                    size = end - at
                lost = self.rng.random() < 0.09 and self.rules["kerb"] < 2
                high = self.rng.uniform(0.15, 0.2) if not lost else self.rng.uniform(0.03, 0.07)
                spots = [[a[k] + run[k] * s + into[k] * t for k in (0, 1)] for s, t in ((at, KERB_OUT), (at + size, KERB_IN - self.rng.uniform(0, 0.02)))]
                self.slab([min(p[k] for p in spots) for k in (0, 1)], [max(p[k] for p in spots) for k in (0, 1)], -0.02, high, 0.035, 0.005, tone=self.rng.uniform(0.78, 0.98))
                at += size

    @staticmethod
    def turns(shape, at, into, run):
        outline = shape["outline"]
        i = outline.index(at)
        before, after = outline[i - 1], outline[(i + 1) % len(outline)]
        cross = (at[0] - before[0]) * (after[1] - at[1]) - (at[1] - before[1]) * (after[0] - at[0])
        return cross > 0

    def swept(self, shape):
        for a, b in self.rails(shape):
            long, run = math.dist(a, b), [(b[k] - a[k]) / math.dist(a, b) for k in (0, 1)]
            into = (-run[1], run[0])
            spot = lambda s, t, z: (a[0] + run[0] * s + into[0] * t, a[1] + run[1] * s + into[1] * t, z)
            start = KERB_IN if self.turns(shape, a, into, run) else -KERB_IN if abs(a[0]) < CELL and abs(a[1]) < CELL else 0.0
            stop = long - (KERB_IN if self.turns(shape, b, into, run) else -KERB_IN if abs(b[0]) < CELL and abs(b[1]) < CELL else 0.0)
            if self.rules["dust"]:
                count = max(2, round((stop - start) / self.rules["dust"]))
                rows = []
                for k in range(count + 1):
                    s = start + (stop - start) * k / count
                    at = spot(s, 0, 0)
                    lump = 0.5 + 0.5 * noise.noise(Vector((at[0] * 0.55, at[1] * 0.55, 3.1))) + 0.35 * noise.noise(Vector((at[0] * 1.7, at[1] * 1.7, 9.4)))
                    lump = min(1.0, max(0.04, lump))
                    rows.append((spot(s, KERB_IN - 0.02, 0.012 + 0.075 * lump), spot(s, KERB_IN + 0.1 + 0.2 * lump, 0.012 + 0.03 * lump), spot(s, KERB_IN + 0.12 + 0.52 * lump, -0.006)))
                for left, right in zip(rows, rows[1:], strict=False):
                    for k in (0, 1):
                        self.put([left[k], right[k], right[k + 1], left[k + 1]], TORN, (left[0][0] / 4.0 + left[0][1] / 4.0, 0.4 * k), 0.9, True)
            for _ in range(round(self.rules["stones"] * (stop - start) / 34.0)):
                s, near = self.rng.uniform(start + 0.1, stop - 0.1), self.rng.random() ** 1.8
                size = self.rng.choice((0.05, 0.06, 0.08, 0.1, 0.15)) * self.rng.uniform(0.8, 1.25) * (1.3 if self.rules["stones"] < 20 else 1.0)
                self.stone(spot(s, KERB_IN + size * 0.8 + near * 0.5, size * 0.42), size)

    def stone(self, at, size):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        seed = self.rng.random() * 40.0
        stretch = [size * self.rng.uniform(0.75, 1.35), size * self.rng.uniform(0.7, 1.2), size * self.rng.uniform(0.55, 0.85)]
        turn = self.rng.uniform(0, math.pi)
        spots = []
        for v in bm.verts:
            r = 1.0 + 0.5 * noise.noise(v.co * 1.1 + Vector((seed, 0, 0)))
            x, y, z = (v.co[i] * stretch[i] * r for i in range(3))
            spots.append((at[0] + x * math.cos(turn) - y * math.sin(turn), at[1] + x * math.sin(turn) + y * math.cos(turn), at[2] + z))
        shift, tone = self.shift(), self.rng.uniform(0.75, 1.0)
        for face in bm.faces:
            corners = [spots[v.index] for v in face.verts]
            if min(c[2] for c in corners) > -0.01:
                self.put(corners, TORN, shift, tone)
        bm.free()


def shade(at):
    depth = min(1.0, max(0.0, (-0.9 - at[2]) / 11.6))
    return (1.0 - depth) ** 1.6


def material_of(name, folder, colour, relief):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.9, 0.0
    look, tint, mix = (tree.nodes.new(k) for k in ("ShaderNodeTexImage", "ShaderNodeVertexColor", "ShaderNodeMix"))
    look.image = bpy.data.images.load(os.path.join(folder, colour))
    tint.layer_name = "Color"
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    tree.links.new(look.outputs["Color"], mix.inputs[6])
    tree.links.new(tint.outputs["Color"], mix.inputs[7])
    tree.links.new(mix.outputs[2], shader.inputs["Base Color"])
    if relief:
        bump, bend = tree.nodes.new("ShaderNodeTexImage"), tree.nodes.new("ShaderNodeNormalMap")
        bump.image = bpy.data.images.load(os.path.join(folder, relief))
        bump.image.colorspace_settings.name = "Non-Color"
        tree.links.new(bump.outputs["Color"], bend.inputs["Color"])
        tree.links.new(bend.outputs["Normal"], shader.inputs["Normal"])
    return material


def made_object(name, faces, material):
    verts, index, rings = [], {}, []
    for corners, _, _, soft in faces:
        ring = []
        for c in corners:
            key = tuple(round(v, 4) for v in c) if soft else (len(verts), "own")
            if key not in index:
                index[key] = len(verts)
                verts.append(c)
            ring.append(index[key])
        rings.append(ring)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], rings)
    mesh.materials.append(material)
    layer = mesh.uv_layers.new(name="UVMap")
    colour = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    for face, (_, uv, tones, soft) in zip(mesh.polygons, faces, strict=True):
        face.use_smooth = soft
        for k, loop in enumerate(face.loop_indices):
            layer.data[loop].uv = (uv[k][0], 1.0 - uv[k][1])
            colour.data[loop].color = (tones[k], tones[k], tones[k], 1.0)
    mesh.color_attributes.active_color = colour
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    print("dwarven_causeway: %s %d triangles, %s to %s" % (name, sum(len(f[0]) - 2 for f in faces), [round(min(v[i] for v in verts), 3) for i in range(3)], [round(max(v[i] for v in verts), 3) for i in range(3)]))
    return made


def causeway(name, level, material):
    piece, shape = Piece(name, level), SHAPES[name]
    piece.body(shape)
    piece.deck(shape)
    piece.kerb(shape)
    piece.swept(shape)
    return made_object("causeway-" + name + level, piece.faces, material)


def blade(level, material):
    rings, around = {"": (17, 9), "_LOD1": (8, 7), "_LOD2": (4, 5)}[level]
    rng, faces, tube = random.Random("white rock"), [], []
    bites = [(0.3, 0.9, 0.55, 0.05), (0.5, 4.5, 0.6, 0.045), (0.68, 1.5, 0.5, 0.04)]
    for i in range(rings):
        share = i / (rings - 1)
        size = (1.0 - share ** 1.5) * 0.95 + 0.02
        middle = Vector((0.0, -share * 3.7 + 0.25, 1.85 + share * 0.75))
        ring = []
        for k in range(around):
            angle = 2 * math.pi * k / around + 0.2
            edge = 1.0 / (abs(math.cos(angle)) + abs(math.sin(angle)))
            aim = Vector((math.cos(angle) * edge * 0.42, 0.0, math.sin(angle) * edge * 0.8))
            reach = size * (1.0 + 0.16 * noise.noise(Vector((share * 3.0, math.cos(angle) * 1.4, math.sin(angle) * 1.4 + 7.0))) + 0.07 * noise.noise(Vector((share * 14.0, angle * 2.0, 2.0))))
            for at, side, wide, long in bites:
                apart = abs((angle - side + math.pi) % (2 * math.pi) - math.pi)
                if abs(share - at) < long and apart < wide * 1.6:
                    reach *= 0.68
            ring.append(middle + aim * reach + Vector((0, 0.1 * noise.noise(Vector((k * 1.7, share * 6.0, 1.0))), 0)))
        tube.append(ring)
    for i in range(rings - 1):
        for k in range(around):
            j = (k + 1) % around
            a, b, c, d = tube[i][k], tube[i][j], tube[i + 1][j], tube[i + 1][k]
            for tri in ((a, b, c), (a, c, d)) if (i + k) % 2 else ((a, b, d), (b, c, d)):
                tone, at = rng.uniform(0.86, 1.0), (rng.random(), rng.random())
                faces.append(([tuple(p) for p in tri], [(p.y * 0.4 + at[0], p.z * 0.4 + p.x * 0.4 + at[1]) for p in tri], [tone] * 3, False))
    tip = [tuple(p) for p in tube[-1]]
    faces.append((tip, [(p[0], p[2]) for p in tip], [1.0] * around, False))
    return made_object("white-rock" + level, faces, material)


def pictures_of(path):
    with open(path, "rb") as file:
        data = file.read()
    return [image["name"] for image in json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])["images"]]


def outside(path, pictures):
    with open(path, "rb") as file:
        data = file.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc, held = json.loads(data[20:20 + size]), data[28 + size:]
    if len(doc["images"]) != len(pictures):
        raise ValueError("%s holds %d pictures" % (path, len(doc["images"])))
    gone = [image["bufferView"] for image in doc["images"]]
    doc["images"] = [{"name": os.path.splitext(name)[0], "uri": name} for name in pictures]
    kept, views, packed = {}, [], b""
    for at, view in enumerate(doc["bufferViews"]):
        if at not in gone:
            kept[at] = len(views)
            start = view.get("byteOffset", 0)
            views.append({**view, "byteOffset": len(packed)})
            packed += held[start:start + view["byteLength"]]
            packed += b"\0" * (-len(packed) % 4)
    for accessor in doc["accessors"]:
        accessor["bufferView"] = kept[accessor["bufferView"]]
    doc["bufferViews"], doc["buffers"] = views, [{"byteLength": len(packed)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(packed)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(packed), b"BIN\0") + packed)


def white(path):
    rng = np.random.default_rng(118675)
    veins = np.abs(cloud(rng, 256, 256, 64)) < 0.07
    value = 0.86 + 0.035 * cloud(rng, 256, 256, 32) + 0.02 * cloud(rng, 256, 256, 8) + 0.018 * rng.normal(0, 1, (256, 256)) - 0.1 * smooth(veins.astype(float), 2)
    saved(path, np.clip(value[..., None] * np.array((0.98, 1.0, 0.985)), 0, 1), False)


def view(name, out, eye, aim, lens=26.0):
    scene = bpy.context.scene
    camera = bpy.data.cameras.new(name)
    camera.lens = lens
    thing = bpy.data.objects.new(name, camera)
    scene.collection.objects.link(thing)
    thing.location = eye
    thing.rotation_euler = (Vector(aim) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = thing
    scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)


def shown(out, pieces):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.use_denoising = 20, True
    scene.render.threads_mode, scene.render.threads = "FIXED", 6
    scene.render.resolution_x, scene.render.resolution_y = 1000, 640
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 1.4
    scene.world = bpy.data.worlds.new("dark")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.022, 0.028, 1)
    for at, power, tone in (((-6, 7, 3), 700, (1.0, 0.75, 0.45)), ((7, -7, 3), 700, (1.0, 0.75, 0.45)), ((0, 0, 12), 1200, (0.7, 0.8, 1.0)), ((0, 24, 3), 700, (1.0, 0.75, 0.45))):
        lamp = bpy.data.lights.new("lamp", "POINT")
        lamp.energy, lamp.color, lamp.shadow_soft_size = power, tone, 0.6
        thing = bpy.data.objects.new("lamp", lamp)
        thing.location = at
        scene.collection.objects.link(thing)
    tee, turned, bend, rock = pieces
    tee.rotation_euler.z, turned.rotation_euler.z, bend.rotation_euler.z = math.pi / 2, -math.pi / 2, 0.0
    turned.location.y, bend.location.y = -16, 16
    rock.location, rock.rotation_euler.z = (8, 16, 0), -math.pi / 2
    view("play", out, (0, -15, 17), (0, 0.5, 0))
    view("edge", out, (-1.5, 1.0, 1.7), (-7.5, -4.0, -4.5), 22.0)
    view("north", out, (0.6, -14, 1.7), (0, 12, -0.6), 24.0)
    view("bend", out, (-1.6, 10.5, 1.8), (5.2, 18.0, 0.6), 22.0)
    view("side", out, (-12, -10, 3), (0, 2, -3), 24.0)
    view("rock", out, (2.4, 12.2, 1.8), (6.4, 16.0, 2.0), 30.0)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models a solid dwarven causeway, its three-way junction and its bend, and the white rock of 118675, in the stone of the dwarven kit")
    parser.add_argument("--out", required=True)
    parser.add_argument("--pictures", default="")
    parser.add_argument("--kit", default=G.KIT)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        colour, bump = pictures(folder, args.kit)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    saved(os.path.join(args.out, "causeway_stone.jpg"), colour, False)
    saved(os.path.join(args.out, "causeway_relief.jpg"), bump, True)
    white(os.path.join(args.out, "white-rock_stone.jpg"))
    stone = material_of("dwarven-causeway", args.out, "causeway_stone.jpg", "causeway_relief.jpg")
    pale = material_of("white-rock", args.out, "white-rock_stone.jpg", "")
    pale.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (0.8, 0.86, 0.84, 1.0)
    pale.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.07
    near = {}
    for name, build in {"tee": lambda level: causeway("tee", level, stone), "bend": lambda level: causeway("bend", level, stone), "rock": lambda level: blade(level, pale)}.items():
        for level in LEVELS:
            made = build(level)
            for other in bpy.context.selected_objects:
                other.select_set(False)
            made.select_set(True)
            bpy.context.view_layer.objects.active = made
            path = os.path.join(args.out, made.name + ".glb")
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, use_selection=True, export_image_format="JPEG", export_animations=False, export_tangents=name != "rock", export_vertex_color="ACTIVE")
            names = {"stone": "white-rock_stone.jpg" if name == "rock" else "causeway_stone.jpg", "relief": "causeway_relief.jpg"}
            outside(path, [names["relief" if "relief" in held else "stone"] for held in pictures_of(path)])
            if level:
                bpy.data.objects.remove(made)
            else:
                near[name] = made
    if args.pictures:
        os.makedirs(args.pictures, exist_ok=True)
        second = near["tee"].copy()
        bpy.context.scene.collection.objects.link(second)
        shown(args.pictures, [near["tee"], second, near["bend"], near["rock"]])


if __name__ == "__main__":
    main()
