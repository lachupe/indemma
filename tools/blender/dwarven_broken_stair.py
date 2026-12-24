import argparse
import json
import math
import os
import random
import re
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

SIDE, FINE = 1024, 256.0
RADIUS, MIDDLE, FIRST = 8.2, (5.0, 4.2), math.radians(-4.0)
GRID = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "src", "shared", "core", "grid.gd")
with open(GRID, encoding="utf-8") as handle:
    STOREY = float(re.search(r"^const LEVEL_HEIGHT\b[^=]*=\s*([0-9.]+)", handle.read(), re.M)[1])
STEPS, TREAD = 20, 0.35
RISE = STOREY / STEPS
FLIGHT = STEPS * TREAD
LANDING = 3.2
LOWER = 17
FOOT = -16.0
THICK, SLAB, JUT, NOSE = 0.93, 0.15, 0.13, 0.045
COURSES = 2.0
END = FLIGHT + LANDING + LOWER * TREAD
STONE, TORN, SLABS, KNOT, IRON = range(5)
PLACES = {STONE: (4, 512), SLABS: (524, 184), TORN: (724, 152), KNOT: (892, 60), IRON: (966, 48)}
LEVELS = {
    "near": {"grain": 0.3, "along": 0.7, "bevel": 0.018, "halves": True, "small": True, "slabs": True},
    "middle": {"grain": 0.55, "along": 1.05, "bevel": 0.0, "halves": False, "small": False, "slabs": True},
    "far": {"grain": 1.3, "along": 2.1, "bevel": 0.0, "halves": False, "small": False, "slabs": False},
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


def pictures(folder):
    rng = np.random.default_rng(37489)
    wall, gate = G.picture("wall", folder), G.picture("gate", folder)
    stones = [G.cut(wall, *place) for place in G.STONES[:3]]
    light, dark = G.cut(gate, *G.LIGHT_FROM["gate"]), G.cut(gate, *G.GRANITE)
    tone = np.mean([s.mean((0, 1)) for s in stones], 0)

    def grain(high, wide):
        source = stones[rng.integers(len(stones))]
        y, x = rng.integers(max(1, source.shape[0] - high)), rng.integers(max(1, source.shape[1] - wide))
        patch = source[y:y + high, x:x + wide]
        patch = np.tile(patch, (math.ceil(high / patch.shape[0]), math.ceil(wide / patch.shape[1]), 1))[:high, :wide]
        return patch - patch.mean((0, 1))

    colour = np.full((SIDE, SIDE, 3), tone * 0.5, np.float32)
    relief = np.zeros((SIDE, SIDE))
    top, high = PLACES[STONE]
    colour[top - 4:top + high + 4] = tone * 0.3
    wobble = cloud(rng, 64, SIDE, 8, 1)
    for row in range(8):
        edges, x = [], 0
        while x < SIDE:
            wide = int(rng.integers(66, 170))
            if SIDE - x - wide < 66:
                wide = SIDE - x
            edges.append((x, wide))
            x += wide
        shift = int(rng.integers(SIDE))
        for x, wide in edges:
            yy, xx = np.mgrid[0:64, 0:wide]
            near = np.minimum(np.minimum(xx, wide - 1 - xx), np.minimum(yy, 63 - yy)).astype(float)
            corner = np.minimum(xx, wide - 1 - xx) + np.minimum(yy, 63 - yy)
            near = np.minimum(near, (corner - rng.uniform(0, 9)) * 0.8) + wobble[:, x:x + wide] * 0.9
            rise = np.clip((near - 1.6) / 5.0, 0.0, 1.0)
            patch = tone * rng.uniform(0.88, 1.08) + grain(64, wide) * 1.25
            lit = 0.42 + 0.58 * np.clip((near - 0.6) / 3.5, 0, 1)
            rim = 1.0 + 0.16 * np.exp(-((near - 6.0) / 2.2) ** 2)
            here = np.ix_(np.arange(top + row * 64, top + row * 64 + 64), (np.arange(x, x + wide) + shift) % SIDE)
            colour[here] = patch * (lit * rim)[..., None]
            relief[here] = rise * 5.0 + rng.uniform(-0.8, 0.8) + grain(64, wide).mean(2) * 14.0
    stain = cloud(rng, high, SIDE, 64)
    colour[top:top + high] *= (1.0 + 0.09 * np.clip(stain, -2, 2))[..., None]
    top, high = PLACES[SLABS]
    face = np.concatenate([grain(high, 256) for _ in range(4)], 1)
    worn = cloud(rng, high, SIDE, 24)
    picks = smooth((rng.random((high, SIDE)) > 0.985).astype(float), 2)
    picks = picks / picks.max()
    cracks = np.zeros((high, SIDE))
    for _ in range(5):
        x, y, course = rng.uniform(0, SIDE), rng.uniform(0, high), rng.uniform(0, 2 * math.pi)
        for step in range(int(rng.integers(60, 150))):
            if step % 9 == 0:
                aim = course + rng.normal(0, 0.45)
            x, y = x + math.cos(aim), y + math.sin(aim)
            if 1 <= y < high - 1:
                cracks[int(y), int(x) % SIDE] = 1.0
    cracks = np.clip(smooth(cracks, 1) * 2.4, 0, 1)
    face = face * 1.25 - picks[..., None] * 0.07 - cracks[..., None] * 0.1
    colour[top - 4:top + high + 4] = np.pad(light.mean((0, 1)) * (0.97 + 0.075 * worn[..., None]) + face * 1.3, ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = worn * 0.5 + face.mean(2) * 18.0
    top, high = PLACES[TORN]
    lumps = cloud(rng, high, SIDE, 16) * 2.4 + cloud(rng, high, SIDE, 8, 1) * 1.6 + rng.normal(0, 0.5, (high, SIDE))
    shade = np.clip(0.86 + 0.13 * cloud(rng, high, SIDE, 16) + 0.09 * cloud(rng, high, SIDE, 4, 1), 0.45, 1.35)
    colour[top - 4:top + high + 4] = np.pad(tone * 0.92 * shade[..., None] + rng.normal(0, 0.018, (high, SIDE, 1)), ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = lumps * 1.3
    top, high = PLACES[KNOT]
    band = G.weave(G.graded(np.tile(stones[0], (1, 2, 1)), light.mean((0, 1)), 1.2), dark, 4.0, high / FINE, 4.0 / 14)[:, :SIDE]
    colour[top - 4:top + high + 4] = np.pad(band, ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = band.mean(2) * 12.0
    top, high = PLACES[IRON]
    rust = np.clip(cloud(rng, high, SIDE, 8, 1), -1.5, 1.5)
    iron = np.array((0.115, 0.105, 0.1)) * (1 + 0.12 * rust[..., None]) + np.array((0.12, 0.05, 0.02)) * np.clip(rust - 0.4, 0, 1)[..., None]
    colour[top - 4:top + high + 4] = np.pad(iron, ((4, 4), (0, 0), (0, 0)), "edge")
    relief[top:top + high] = rust * 0.6
    dy, dx = (np.roll(relief, -1, 0) - np.roll(relief, 1, 0)) / 2, (np.roll(relief, -1, 1) - np.roll(relief, 1, 1)) / 2
    bump = np.stack([-dx, dy, np.full_like(dx, 1.6)], 2)
    bump = bump / np.linalg.norm(bump, axis=2, keepdims=True) * 0.5 + 0.5
    return np.clip(colour, 0, 1), bump


def saved(name, pixels, folder, plain):
    image = bpy.data.images.new(name, SIDE, SIDE)
    if plain:
        image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.concatenate([pixels[::-1], np.ones((SIDE, SIDE, 1))], 2).astype(np.float32).ravel())
    image.filepath_raw, image.file_format = os.path.join(folder, name + ".png"), "PNG"
    image.save()
    loaded = bpy.data.images.load(image.filepath_raw)
    if plain:
        loaded.colorspace_settings.name = "Non-Color"
    return loaded


def rough(at, size, seed):
    return noise.noise(Vector((at[0] / size + seed * 7.31, at[1] / size - seed * 3.7, at[2] / size + seed * 1.9)))


def top_at(along):
    if along < 0.0:
        return STOREY
    if along < FLIGHT:
        return STOREY - RISE * (math.floor(along / TREAD) + 1)
    if along < FLIGHT + LANDING:
        return 0.0
    return -RISE * (math.floor((along - FLIGHT - LANDING) / TREAD) + 1)


class Piece:
    def __init__(self, level):
        self.level = level
        self.rules = LEVELS[level]
        self.rng = random.Random("broken stair")
        self.parts, self.cutters = [], []

    def thing(self, bm, kind, name="part"):
        for face in bm.faces:
            face.material_index = kind
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for index in range(5):
            mesh.materials.append(bpy.data.materials.get("k%d" % index) or bpy.data.materials.new("k%d" % index))
        made = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(made)
        return made

    def profile(self, points, across, kind, cuts=True, name="wall"):
        bm = bmesh.new()
        rings = [[bm.verts.new((s, t, y)) for s, y in points] for t in across]
        bm.faces.new(rings[0])
        bm.faces.new(rings[1][::-1])
        for i in range(len(points)):
            j = (i + 1) % len(points)
            bm.faces.new((rings[0][i], rings[1][i], rings[1][j], rings[0][j]))
        if cuts:
            low, high = min(p[0] for p in points), max(p[0] for p in points)
            count = max(1, round((high - low) / self.rules["along"]))
            for i in range(1, count):
                self.slice(bm, (low + (high - low) * i / count, 0, 0), (1, 0, 0))
            y = FOOT
            while y < STOREY:
                self.slice(bm, (0, 0, y), (0, 0, 1))
                y += COURSES
        made = self.thing(bm, kind, name)
        self.parts.append(made)
        return made

    def slice(self, bm, at, along):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=along)

    def block(self, low, high, kind, bevel=None, turn=None, wear=0.0, name="slab", chips=0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        size, middle = [high[i] - low[i] for i in range(3)], Vector([(high[i] + low[i]) / 2 for i in range(3)])
        for v in bm.verts:
            v.co = Vector([v.co[i] * size[i] for i in range(3)])
        for _ in range(chips):
            aim = Vector([self.rng.choice((-1, 1)) * self.rng.uniform(0.5, 1.0) for _ in range(3)])
            reach = sum(abs(aim[i]) * size[i] / 2 for i in range(3)) * self.rng.uniform(0.62, 0.82)
            got = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=aim * reach / aim.length_squared, plane_no=aim, clear_outer=True)
            rim = [e for e in got["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if rim:
                bmesh.ops.holes_fill(bm, edges=rim, sides=0)
        bevel = self.rules["bevel"] if bevel is None else bevel
        if bevel:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
        if wear and self.rules["bevel"]:
            for t in (-0.55, 0.0, 0.55):
                if low[1] < t - 0.05 and high[1] > t + 0.05:
                    self.slice(bm, (0, t - middle.y, 0), (0, 1, 0))
            for v in bm.verts:
                if v.co.z > 0:
                    share = max(0.0, 1.0 - ((v.co.y + middle.y) / 0.95) ** 2)
                    v.co.z -= wear * share * (1.0 if v.co.x > 0 else 0.35)
        if turn is not None:
            bmesh.ops.transform(bm, matrix=turn.to_4x4(), verts=bm.verts)
        bmesh.ops.translate(bm, vec=middle, verts=bm.verts)
        made = self.thing(bm, kind, name)
        self.parts.append(made)
        return made

    def sheet_cutter(self, edge, reach, low, high, seed, side=1):
        grain = self.rules["grain"]
        ys = [high]
        while ys[-1] > low:
            depth = max(0.0, -2.5 - ys[-1])
            ys.append(ys[-1] - grain * (0.8 + depth * 0.16))
        columns = max(2, round(2.9 / grain))
        bm = bmesh.new()
        near, back = [], []
        for y in ys:
            near.append([])
            for k in range(columns + 1):
                t = -1.45 + 2.9 * k / columns
                at = (0.0, t, y)
                s = edge(y) + rough(at, 1.1, seed) * 0.55 + rough(at, 0.42, seed + 3) * 0.3 * min(1.0, 0.45 / grain)
                near[-1].append(bm.verts.new((s, t + rough(at, 0.5, seed + 5) * grain * 0.35 * (0 < k < columns), y + rough(at, 0.5, seed + 9) * grain * 0.35 * (0 < k < columns))))
        for k in (0, columns):
            back.append([bm.verts.new((edge(y) + side * reach, near[i][k].co.y, near[i][k].co.z)) for i, y in enumerate(ys)])
        faces = []
        for i in range(len(ys) - 1):
            for k in range(columns):
                a, b, c, d = near[i][k], near[i][k + 1], near[i + 1][k + 1], near[i + 1][k]
                faces += [(a, b, c), (a, c, d)] if (i * 7 + k * 5 + seed) % 3 else [(a, b, d), (b, c, d)]
            faces.append((near[i][0], near[i + 1][0], back[0][i + 1], back[0][i]))
            faces.append((near[i][-1], back[1][i], back[1][i + 1], near[i + 1][-1]))
            faces.append((back[0][i], back[0][i + 1], back[1][i + 1], back[1][i]))
        faces.append(near[0][::-1] + [back[0][0], back[1][0]])
        faces.append(near[-1] + [back[1][-1], back[0][-1]])
        for ring in faces:
            bm.faces.new(ring)
        return self.cutter(bm)

    def bite(self, at, size, seed):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions={"near": 3 if max(size) > 0.75 else 2, "middle": 2, "far": 1}[self.level], radius=1.0)
        for v in bm.verts:
            aim = v.co.normalized()
            v.co = Vector([at[i] + aim[i] * size[i] * (1.0 + 0.75 * rough(aim, 0.75, seed) + 0.35 * rough(aim, 0.3, seed + 4)) for i in range(3)])
        return self.cutter(bm)

    def cutter(self, bm):
        bmesh.ops.triangulate(bm, faces=bm.faces)
        made = self.thing(bm, TORN, "cutter")
        self.cutters.append(made)
        return made

    def broken(self):
        boxes = [self.box(c) for c in self.cutters]
        for part in self.parts:
            own = self.box(part)
            for cutter, box in zip(self.cutters, boxes, strict=True):
                if any(own[0][i] > box[1][i] or own[1][i] < box[0][i] for i in range(3)):
                    continue
                made = part.modifiers.new("broken", "BOOLEAN")
                made.object, made.operation, made.solver, made.material_mode = cutter, "DIFFERENCE", "EXACT", "INDEX"
                bpy.context.view_layer.objects.active = part
                bpy.ops.object.modifier_apply(modifier=made.name)
        for cutter in self.cutters:
            bpy.data.objects.remove(cutter)
        self.fallen()

    def fallen(self):
        for part in self.parts:
            self.islands(part, lambda group, whole: len(group) == max(whole) if part.name.startswith(("wall", "pier", "buttress")) else self.size(group) > 0.004)
        self.parts = [part for part in self.parts if len(part.data.polygons) > 0]
        bpy.context.view_layer.update()
        ground = [part for part in self.parts if part.name.startswith(("wall", "pier", "buttress"))]
        for _ in range(3):
            stands = list(ground)
            for part in self.parts:
                if part in ground:
                    continue
                self.islands(part, lambda group, whole: self.held(group, [other for other in self.parts if other is not part]))
                if len(part.data.polygons):
                    stands.append(part)
            self.parts = stands
            bpy.context.view_layer.update()

    @staticmethod
    def size(group):
        spots = [v.co for f in group for v in f.verts]
        return math.prod(max(p[i] for p in spots) - min(p[i] for p in spots) for i in range(3))

    @staticmethod
    def held(group, others):
        low = [f for f in group if f.normal.z < -0.5]
        area = sum(f.calc_area() for f in low)
        carried = 0.0
        for face in low:
            at = face.calc_center_median() + Vector((0, 0, 0.03))
            if any(other.ray_cast(at, Vector((0, 0, -1)), distance=0.09)[0] for other in others):
                carried += face.calc_area()
        return area > 0 and carried > 0.6 * area

    @staticmethod
    def islands(part, kept):
        bm = bmesh.new()
        bm.from_mesh(part.data)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        left, groups = set(bm.faces), []
        while left:
            stack = [left.pop()]
            group = list(stack)
            while stack:
                for edge in stack.pop().edges:
                    for other in edge.link_faces:
                        if other in left:
                            left.discard(other)
                            stack.append(other)
                            group.append(other)
            groups.append(group)
        whole = [len(group) for group in groups]
        gone = [face for group in groups if not kept(group, whole) for face in group]
        if gone:
            bmesh.ops.delete(bm, geom=gone, context="FACES")
            bm.to_mesh(part.data)
        bm.free()

    @staticmethod
    def box(part):
        spots = np.empty(len(part.data.vertices) * 3)
        part.data.vertices.foreach_get("co", spots)
        spots = spots.reshape(-1, 3)
        if not len(spots):
            return np.full(3, 1e9), np.full(3, -1e9)
        return spots.min(0), spots.max(0)

    def place(self, kind, corners, normal, shift):
        top, high = PLACES[kind]
        axis = max(range(3), key=lambda i: abs(normal[i]))
        axes = {0: (1, 2), 1: (0, 2), 2: (1, 0)}[axis]
        flat = [(c[axes[0]], c[axes[1]]) for c in corners]
        if kind == STONE and axis < 2:
            low = min(p[1] for p in flat)
            row = math.floor((low - FOOT + 0.001) / COURSES)
            off = (row * 0.37 + axis * 0.21) % 1.0
            return [(p[0] / 4.0 + off, 1.0 - (top + high - (p[1] - FOOT - row * COURSES) * FINE) / SIDE) for p in flat]
        low = [min(p[i] for p in flat) for i in (0, 1)]
        reach = [max(p[i] for p in flat) - low[i] for i in (0, 1)]
        if reach[1] * FINE > high and reach[0] < reach[1]:
            flat, low, reach = [(b, a) for a, b in flat], low[::-1], reach[::-1]
        scale = min(1.0, high / FINE / max(reach[1], 1e-6))
        slack = high / FINE - reach[1] * scale
        rise = 0.0 if kind == KNOT else slack * shift[1]
        across = 0.0 if kind == KNOT else shift[0]
        base = low[0] if kind == TORN else 0.0
        return [((p[0] - base) * scale / 4.0 + across, 1.0 - (top + high - (rise + (p[1] - low[1]) * scale) * FINE) / SIDE) for p in flat]

    def joined(self, material):
        verts, faces, uvs, shades = [], [], [], []
        open_edges = 0
        for part in self.parts:
            bm = bmesh.new()
            bm.from_mesh(part.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
            bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0004)
            wide = [f for f in bm.faces if len(f.verts) > 4 or f.material_index == TORN]
            bmesh.ops.triangulate(bm, faces=wide, quad_method="BEAUTY", ngon_method="BEAUTY")
            open_edges += sum(1 for e in bm.edges if len(e.link_faces) != 2)
            bm.verts.index_update()
            start = len(verts)
            verts += [v.co.copy() for v in bm.verts]
            slab = (self.rng.random(), self.rng.random())
            tone = self.rng.uniform(0.88, 1.06)
            for face in bm.faces:
                kind = face.material_index
                if kind == STONE and abs(face.normal.z) > 0.8:
                    kind = SLABS
                shift = (self.rng.random(), self.rng.random()) if kind == TORN else slab
                corners = [v.co for v in face.verts]
                faces.append([start + v.index for v in face.verts])
                uvs.append(self.place(kind, corners, face.normal, shift))
                shades.append([self.shade(c, face.normal) * (tone if kind == SLABS else 1.0) for c in corners])
            bm.free()
            bpy.data.objects.remove(part)
        mesh = bpy.data.meshes.new(self.level)
        mesh.from_pydata([bent(v) for v in verts], [], faces)
        mesh.materials.append(material)
        layer = mesh.uv_layers.new(name="UVMap")
        colour = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        for face, uv, shade in zip(mesh.polygons, uvs, shades, strict=True):
            for k, loop in enumerate(face.loop_indices):
                layer.data[loop].uv = uv[k]
                colour.data[loop].color = (shade[k], shade[k], shade[k], 1.0)
        mesh.color_attributes.active_color = colour
        made = bpy.data.objects.new("broken-stair-" + self.level, mesh)
        bpy.context.scene.collection.objects.link(made)
        for other in bpy.context.selected_objects:
            other.select_set(False)
        bpy.context.view_layer.objects.active = made
        made.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(24.0))
        made.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True
        count = sum(len(face) - 2 for face in faces)
        print("dwarven_broken_stair: %s %d triangles, %d open edges, %d parts" % (self.level, count, open_edges, len(self.parts)))
        return made

    @staticmethod
    def shade(at, normal):
        depth = min(1.0, max(0.0, (-1.5 - at.z) / 12.5))
        under = 0.6 if normal.z < -0.7 else 1.0
        return (1.0 - depth) ** 1.7 * under


def bent(v):
    angle = FIRST + v.x / RADIUS
    out = RADIUS + v.y
    x, z = MIDDLE[0] - out * math.sin(angle), MIDDLE[1] - out * math.cos(angle)
    return (x, -z, v.z)


def between(knots):
    def edge(y):
        for (high, a), (low, b) in zip(knots, knots[1:]):
            if y >= low:
                share = min(1.0, max(0.0, (high - y) / (high - low)))
                return a + (b - a) * share * share * (3 - 2 * share)
        return knots[-1][1]
    return edge


def built(level):
    piece = Piece(level)
    slabs = piece.rules["slabs"]
    under = SLAB if slabs else 0.0
    brink = FLIGHT + LANDING
    outline = [(-0.05, FOOT), (END, FOOT)]
    for i in range(LOWER, 0, -1):
        outline += [(brink + i * TREAD, -RISE * i - under), (brink + (i - 1) * TREAD, -RISE * i - under)]
    outline += [(brink, -under), (FLIGHT, -under)]
    for i in range(STEPS - 1, 0, -1):
        height = STOREY - RISE * i - under
        outline += [(i * TREAD, height), ((i - 1) * TREAD, height)]
    outline = [p for i, p in enumerate(outline) if p != outline[i - 1]]
    outline.append((-0.05, outline[-1][1]))
    piece.profile(outline, (-THICK, THICK), STONE)
    piece.profile([(-2.45, FOOT), (0.0, FOOT), (0.0, STOREY - 0.62), (-2.45, STOREY - 0.62)], (-1.4, 1.4), STONE, name="pier")
    piece.profile([(FLIGHT + 0.75, FOOT), (FLIGHT + 2.45, FOOT), (FLIGHT + 2.45, -0.72), (FLIGHT + 0.75, -0.72)], (-1.16, 1.16), STONE, name="buttress")
    if slabs:
        piece.block((-2.53, -1.48, STOREY - 0.62), (0.05, 1.48, STOREY - 0.4), KNOT, 0.0)
        for a, b in ((-2.62, -1.3), (-1.29, 0.1)):
            piece.block((a, -1.58, STOREY - 0.4), (b, 1.58, STOREY - 0.2), SLABS)
            piece.block((a, -1.5, STOREY - 0.2), (b, -0.02, STOREY), SLABS, wear=0.0)
            piece.block((a, 0.0, STOREY - 0.2), (b, 1.5, STOREY), SLABS, wear=0.0)
        piece.block((FLIGHT + 0.66, -1.24, -0.72), (FLIGHT + 2.54, 1.24, -0.5), KNOT, 0.0)
        piece.block((FLIGHT + 0.56, -1.32, -0.5), (FLIGHT + 2.64, 1.32, -0.2), SLABS)
    else:
        piece.block((-2.6, -1.55, STOREY - 0.62), (0.08, 1.55, STOREY), SLABS)
        piece.block((FLIGHT + 0.56, -1.3, -0.72), (FLIGHT + 2.64, 1.3, -0.2), SLABS)
    if slabs:
        for i in list(range(1, STEPS)) + list(range(STEPS + 1, STEPS + LOWER + 1)):
            start = (i - 1) * TREAD if i < STEPS else brink + (i - STEPS - 1) * TREAD
            top = STOREY - RISE * i if i < STEPS else -RISE * (i - STEPS)
            low, high = (start - 0.02, -THICK - JUT + piece.rng.uniform(-0.03, 0.03), top - SLAB), (start + TREAD + NOSE, THICK + JUT + piece.rng.uniform(-0.03, 0.03), top)
            if piece.rules["halves"]:
                joint = piece.rng.choice((-0.34, 0.0, 0.3)) + (0.12 if i % 2 else -0.12)
                sink = piece.rng.uniform(0.0, 0.022)
                tilts = [Matrix.Rotation(piece.rng.gauss(0.0, 0.009), 3, "X") @ Matrix.Rotation(piece.rng.gauss(0.0, 0.02), 3, "Z") for _ in range(2)]
                piece.block(low, (high[0], joint - 0.004, high[2] - sink), SLABS, None, tilts[0], 0.04)
                piece.block((low[0], joint + 0.004, low[2]), high, SLABS, None, tilts[1], 0.04)
            else:
                piece.block(low, high, SLABS)
        columns = (0.0, 0.62, 1.3, 1.92, 2.6, LANDING + NOSE)
        for i, (a, b) in enumerate(zip(columns, columns[1:])):
            joint = (0.25, -0.3, 0.12, -0.2, 0.35)[i]
            for low, high in ((-THICK - JUT - 0.03, joint - 0.005), (joint + 0.005, THICK + JUT + 0.03)):
                sink = piece.rng.uniform(0.0, 0.022)
                piece.block((FLIGHT + a + 0.004, low, -0.2 if 0.56 < a < 2.6 else -SLAB), (FLIGHT + b - 0.004, high, -sink), SLABS, wear=0.012)
    first = brink + 5.2 * TREAD
    notch = between([(1.0, first + 0.1), (-1.6, first), (-2.7, first - 0.95), (-4.2, first - 0.35), (-6.4, first + 0.85), (-7.6, first + 1.0)])
    far_side = between([(1.0, first + 1.75), (-1.9, first + 1.65), (-2.9, first + 1.95), (-4.6, first + 1.8), (-6.4, first + 1.35), (-7.6, first + 1.15)])
    gap_cutter(piece, notch, far_side)
    last = between([(0.5, END - 0.75), (-3.2, END - 0.85), (-4.6, END - 1.35), (-7.0, END - 0.9), (-10.0, END - 1.9), (-13.0, END - 1.2), (-17.0, END - 1.6)])
    piece.sheet_cutter(last, 4.0, -17.5, 0.5, 21)
    for at, size, seed in (
        ((brink + 1.55, 1.25, -1.0), (0.62, 0.72, 0.85), 2),
        ((brink + 0.85, -1.3, -0.5), (0.5, 0.45, 0.42), 5),
        ((FLIGHT + 2.75, 1.42, -0.12), (0.6, 0.5, 0.5), 8),
        ((FLIGHT + 0.15, -1.38, -0.05), (0.3, 0.34, 0.26), 11),
        ((3.6, 1.35, 2.3), (0.78, 0.62, 0.62), 14),
        ((1.2, 1.22, 3.85), (0.3, 0.3, 0.24), 33),
        ((6.35, 1.2, 0.55), (0.32, 0.34, 0.24), 35),
        ((2.3, -1.22, 3.1), (0.24, 0.3, 0.2), 39),
        ((5.3, -1.3, 1.1), (0.34, 0.36, 0.24), 17),
        ((FLIGHT - 1.6, -1.2, -2.4), (1.15, 0.5, 0.8), 23),
        ((3.1, -1.16, 0.4), (0.8, 0.38, 0.55), 26),
        ((brink + 5.2 * TREAD + 1.65, -1.0, -2.45), (0.8, 0.85, 0.62), 41),
        ((END - 1.3, -1.3, -4.4), (0.5, 0.45, 0.7), 29),
    ):
        if level != "far" or max(size) > 0.6:
            piece.bite(at, size, seed)
    if level != "far":
        rubble(piece, brink)
    piece.broken()
    if piece.rules["small"]:
        iron(piece)
    return piece


def gap_cutter(piece, near_edge, far_edge):
    middle = lambda y: (near_edge(y) + far_edge(y)) / 2
    grain = piece.rules["grain"]
    ys = [1.0]
    while ys[-1] > -7.4:
        ys.append(max(-7.4, ys[-1] - grain * 0.85))
    columns = max(2, round(2.9 / grain))
    bm = bmesh.new()
    sheets = []
    for side, edge, seed in ((-1, near_edge, 31), (1, far_edge, 37)):
        sheet = []
        for i, y in enumerate(ys):
            row = []
            for k in range(columns + 1):
                at = (side * 9.0, -1.45 + 2.9 * k / columns, y)
                inner = 0 < k < columns and 0 < i < len(ys) - 1
                push = rough(at, 1.1, seed) * 0.5 + rough(at, 0.42, seed + 3) * 0.3 * min(1.0, 0.45 / grain)
                s = edge(y) + push
                s = min(s, middle(y) - 0.12) if side < 0 else max(s, middle(y) + 0.12)
                row.append(bm.verts.new((s, at[1] + rough(at, 0.5, seed + 5) * grain * 0.35 * inner, y + rough(at, 0.5, seed + 9) * grain * 0.35 * inner)))
            sheet.append(row)
        sheets.append(sheet)
    a, b = sheets
    for i in range(len(ys) - 1):
        for k in range(columns):
            for sheet in (a, b):
                ring = (sheet[i][k], sheet[i][k + 1], sheet[i + 1][k + 1], sheet[i + 1][k])
                bm.faces.new(ring if sheet is a else ring[::-1])
        for k in (0, columns):
            bm.faces.new((a[i][k], a[i + 1][k], b[i + 1][k], b[i][k]))
    for k in range(columns):
        for i in (0, len(ys) - 1):
            bm.faces.new((a[i][k], a[i][k + 1], b[i][k + 1], b[i][k]))
    return piece.cutter(bm)


def rubble(piece, brink):
    rng = piece.rng
    lie = [
        ((FLIGHT + 2.55, 0.62, 0.0), (0.42, 0.3, 0.2), 0.5), ((FLIGHT + 2.86, 0.3, 0.0), (0.24, 0.2, 0.14), 1.1),
        ((FLIGHT + 2.2, 0.86, 0.0), (0.26, 0.2, 0.16), 2.0), ((FLIGHT + 0.28, 0.82, 0.0), (0.34, 0.26, 0.17), 0.3),
        ((FLIGHT + 0.62, 0.92, 0.0), (0.17, 0.14, 0.1), 1.4), ((brink + 0.52, -0.62, -2 * RISE), (0.2, 0.17, 0.12), 0.8),
        ((brink + 1.22, -0.2, -4 * RISE), (0.24, 0.2, 0.15), 2.3), ((1.9, 0.86, STOREY - 6 * RISE), (0.2, 0.16, 0.12), 0.9),
    ]
    if piece.rules["small"]:
        lie += [((FLIGHT + rng.uniform(1.9, 3.0), rng.uniform(-0.1, 1.0), 0.0), (0.09, 0.07, 0.05), rng.uniform(0, 3)) for _ in range(7)]
    for (s, t, y), size, turn in lie:
        size = [size[0], size[1], size[2]]
        lean = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(rng.uniform(-0.12, 0.12), 3, "X")
        piece.block((s - size[0] / 2, t - size[1] / 2, y - 0.03), (s + size[0] / 2, t + size[1] / 2, y + size[2] - 0.03), SLABS, 0.012 if piece.rules["small"] else 0.0, lean, name="rubble", chips=2)
    hang = Matrix.Rotation(0.42, 3, "Z") @ Matrix.Rotation(0.3, 3, "Y")
    piece.block((brink + 1.28, -0.85, -4.0 * RISE - 0.06), (brink + 1.86, -0.3, -4.0 * RISE + 0.13), SLABS, None, hang, name="rubble", chips=1)


def ring(piece, at, big, small, frame, stretch=1.0, around=10):
    bm = bmesh.new()
    loops = []
    for i in range(around):
        a = 2 * math.pi * i / around
        aim = Vector((math.cos(a), 0.0, math.sin(a)))
        middle = Vector((aim.x * big, 0.0, aim.z * big * stretch))
        loops.append([bm.verts.new(Vector(at) + frame @ (middle + aim * (small * math.cos(b)) + Vector((0, small * math.sin(b), 0)))) for b in (math.pi / 5 + 2 * math.pi * k / 5 for k in range(5))])
    for i in range(around):
        for k in range(5):
            bm.faces.new((loops[i][k], loops[i][(k + 1) % 5], loops[(i + 1) % around][(k + 1) % 5], loops[(i + 1) % around][k]))
    piece.parts.append(piece.thing(bm, IRON, "iron"))


def iron(piece):
    for s, t in ((FLIGHT + 1.3, -0.62), (FLIGHT + 1.92, 0.45), (FLIGHT + 1.92, -0.7)):
        piece.block((s - 0.2, t - 0.03, -0.01), (s + 0.2, t + 0.03, 0.018), IRON, 0.006, name="iron")
        for end in (-0.2, 0.2):
            piece.block((s + end - 0.03, t - 0.075, -0.01), (s + end + 0.03, t + 0.075, 0.02), IRON, 0.006, name="iron")
    s, t = FLIGHT + 1.6, -1.24
    piece.block((s - 0.13, t - 0.03, -0.46 - 0.62), (s + 0.13, t + 0.09, -0.46 - 0.36), IRON, 0.012, name="iron")
    ring(piece, (s, t - 0.07, -1.0), 0.15, 0.026, Matrix.Identity(3), 1.0, 12)
    y = -1.0 - 0.15 - 0.08
    for i in range(6):
        turned = Matrix.Rotation(math.pi / 2 if i % 2 == 0 else 0.0, 3, "Z") @ Matrix.Rotation(0.05 * (i % 3 - 1), 3, "Y")
        ring(piece, (s, t - 0.075, y), 0.055, 0.017, turned, 1.7, 8)
        y -= 0.145


def dressed(folder):
    colour, bump = pictures(folder)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("dwarven-broken-stair")
    material.use_nodes = True
    tree = material.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.88, 0.0
    look, relief, bend, tint, mix = (tree.nodes.new(k) for k in ("ShaderNodeTexImage", "ShaderNodeTexImage", "ShaderNodeNormalMap", "ShaderNodeVertexColor", "ShaderNodeMix"))
    look.image, relief.image = saved("stone", colour, folder, False), saved("relief", bump, folder, True)
    tint.layer_name = "Color"
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    tree.links.new(look.outputs["Color"], mix.inputs[6])
    tree.links.new(tint.outputs["Color"], mix.inputs[7])
    tree.links.new(mix.outputs[2], shader.inputs["Base Color"])
    tree.links.new(relief.outputs["Color"], bend.inputs["Color"])
    tree.links.new(bend.outputs["Normal"], shader.inputs["Normal"])
    return material


def view(name, out, eye, aim, lens=28.0, size=(1100, 720)):
    scene = bpy.context.scene
    camera = bpy.data.cameras.new(name)
    camera.lens = lens
    thing = bpy.data.objects.new(name, camera)
    scene.collection.objects.link(thing)
    flip = lambda p: Vector((p[0], -p[2], p[1]))
    thing.location = flip(eye)
    thing.rotation_euler = (flip(aim) - flip(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = thing
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)


def shown(out, names):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.use_denoising = 24, True
    scene.render.threads_mode, scene.render.threads = "FIXED", 6
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 1.7
    scene.world = bpy.data.worlds.new("dark")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.003, 0.0035, 0.005, 1)
    for at, power, tone, size in (((-1.5, 4.5, 2.5), 420, (1.0, 0.82, 0.6), 0.5), ((9, 9, 10), 900, (0.62, 0.74, 1.0), 4.0), ((-9, 5, -6), 350, (0.7, 0.78, 1.0), 3.0)):
        lamp = bpy.data.lights.new("lamp", "POINT")
        lamp.energy, lamp.color, lamp.shadow_soft_size = power, tone, size
        thing = bpy.data.objects.new("lamp", lamp)
        thing.location = (at[0], -at[2], at[1])
        scene.collection.objects.link(thing)
    views = {
        "play": ((-1.0, 14.0, 17.0), (-0.8, -0.6, 0.6), 34.0), "bridge": ((4.6, 6.4, -2.6), (-2.6, -1.6, 2.2), 26.0),
        "landing-up": ((-2.1, 1.65, 1.0), (3.2, 2.9, -4.2), 24.0), "edge": ((-1.9, 1.75, 0.3), (-3.5, -3.0, 5.2), 24.0),
        "side": ((9.5, 1.5, 9.0), (-1.2, -0.6, 0.4), 30.0), "break": ((1.5, -0.5, 8.6), (-3.3, -2.2, 4.0), 30.0),
        "back": ((-12.0, 3.0, 3.0), (-1.0, 0.0, 0.0), 30.0),
    }
    for name in names:
        view(name, out, *views[name])


def placed(along, across):
    turn = FIRST + along / RADIUS
    return MIDDLE[0] - (RADIUS + across) * math.sin(turn), MIDDLE[1] - (RADIUS + across) * math.cos(turn)


def floor_line():
    treads = [((k - 1) * TREAD, STOREY - k * RISE) for k in range(1, STEPS)]
    start, end = (STEPS - 1) * TREAD, FLIGHT + LANDING
    flags = [(start + (end - start) * k / 5, 0.0) for k in range(5)]
    lower = [(end, -RISE), (end + TREAD, -2 * RISE), (end + 2 * TREAD, -2 * RISE)]
    rows = [(-1.2, STOREY)] + treads + flags + lower
    line = [[round(placed(s, 0.0)[0], 3), round(y, 3), round(placed(s, 0.0)[1], 3)] for s, y in rows]
    return {"line": line, "half": 1.0, "stand": [4, len(rows) - 1], "foot": STEPS, "way": "up"}


def landing_zone():
    start, end = (STEPS - 1) * TREAD + 0.1, FLIGHT + LANDING - 0.05
    sides = [[(start + (end - start) * k / 5, across) for k in range(6)] for across in (0.97, -0.97)]
    return {"zone": [[round(v, 3) for v in placed(*p)] for p in sides[0] + sides[1][::-1]], "stand": [round(v, 3) for v in placed(FLIGHT + 1.7, -0.25)]}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models a broken stretch of Moria's great winding stair in the stone of the dwarven kit")
    parser.add_argument("--out", required=True)
    parser.add_argument("--levels", default="near,middle,far")
    parser.add_argument("--pictures", default="")
    parser.add_argument("--views", default="play,bridge,landing-up,edge,side,break,back")
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, "floor.json"), "w", encoding="utf-8") as handle:
        json.dump({"floor": floor_line(), "landing": landing_zone()}, handle)
    for level in args.levels.split(","):
        with tempfile.TemporaryDirectory() as folder:
            material = dressed(folder)
            built(level).joined(material)
            bpy.ops.export_scene.gltf(filepath=os.path.join(args.out, "broken-stair-%s.glb" % level), export_format="GLB", export_apply=True, export_yup=True, use_selection=True,
                                      export_image_format="JPEG" if level == "near" else "NONE", export_image_quality=88, export_animations=False, export_tangents=True, export_vertex_color="ACTIVE")
            if args.pictures:
                os.makedirs(os.path.join(args.pictures, level), exist_ok=True)
                shown(os.path.join(args.pictures, level), args.views.split(","))


if __name__ == "__main__":
    main()
