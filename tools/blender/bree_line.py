import argparse
import json
import math
import os
import random
import sys
import tempfile
from itertools import pairwise

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path[:0] = [HERE, ROOT]
from rivendell_green import linked  # noqa: E402

from tools.house_lab import gate_tower  # noqa: E402

SHEET = 1024
LAYERS = os.path.join(ROOT, "assets", "house_materials")
GREEN, STONE = "green.png", "stone.png"
HEDGE_LONG, HEDGE_LAP = 4.0, 0.12
SKIN = ((0.72, 1.12), (1.3, 1.42), (1.9, 1.6), (2.6, 1.7), (3.3, 1.66), (4.0, 1.56), (4.55, 1.34), (4.88, 0.95), (5.0, 0.42))
SKIN_ROWS = 21
LEAF_OUT, LEAF_TOP = 1.95, 5.3
LEAF = ((0.0, 0.0), (0.16, 0.2), (0.4, 0.29), (0.68, 0.22), (0.88, 0.09), (1.0, 0.0))
GREENS = ((0.36, 0.44, 0.2), (0.3, 0.385, 0.17), (0.42, 0.47, 0.23), (0.25, 0.335, 0.155), (0.47, 0.475, 0.25))
DRY = (0.45, 0.36, 0.2)
WALL_LONG, WALL_HIGH, WALL_HALF = 4.0, 6.0, 0.62
COPING, PROUD = 0.32, 0.08
ARCH_HALF, GATE_HALF, SPRING, RISE, ARCH_HIGH, ARCH_DEEP = 4.25, 2.2, 3.7, 0.85, 7.1, 0.95
IRON, WOOD = (0.17, 0.165, 0.16), (0.42, 0.32, 0.225)


def linear(colour):
    colour = np.asarray(colour, float)
    return np.where(colour <= 0.04045, colour / 12.92, ((colour + 0.055) / 1.055) ** 2.4)


def hexed(text):
    return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))


def noise(rng, wide, high, across, down):
    out, share, total = np.zeros((high, wide)), 1.0, 0.0
    for _ in range(4):
        grid = rng.random((max(down, 1), max(across, 1)))
        x, y = np.arange(wide) * grid.shape[1] / wide, np.arange(high) * grid.shape[0] / high
        i, j = x.astype(int), y.astype(int)
        s, t = x - i, (y - j)[:, None]
        s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
        a, b = grid[j % grid.shape[0]], grid[(j + 1) % grid.shape[0]]
        i2 = (i + 1) % grid.shape[1]
        out += share * ((a[:, i] * (1 - s) + a[:, i2] * s) * (1 - t) + (b[:, i] * (1 - s) + b[:, i2] * s) * t)
        total, share, across, down = total + share, share / 2, across * 2, down * 2
    return out / total


def pixels_of(path):
    image = bpy.data.images.load(path)
    wide, high = image.size
    data = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(data)
    return data.reshape(high, wide, 4)


def save(pixels, path):
    high, wide = pixels.shape[:2]
    image = bpy.data.images.new("sheet", wide, high, alpha=True)
    image.pixels.foreach_set(pixels.astype(np.float32).ravel())
    image.filepath_raw, image.file_format = path, "PNG"
    image.save()


def emitting(name, colour):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = made.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*linear(colour), 1.0)
    shader.inputs["Roughness"].default_value = 0.85
    return made


def leaf_rows(at, turn, size, tilt, roll, height):
    along = np.array((math.sin(turn) * math.cos(tilt), math.cos(turn) * math.cos(tilt), math.sin(tilt)))
    side = np.cross(along, (0.0, 0.0, 1.0))
    side /= np.linalg.norm(side)
    up = np.cross(side, along)
    side, up = side * math.cos(roll) + up * math.sin(roll), up * math.cos(roll) - side * math.sin(roll)
    base = np.array((*at, height))
    spine = [base + along * size * share + up * size * (0.12 * math.sin(math.pi * share)) for share, _ in LEAF]
    return [(s - side * size * w + up * size * w * 0.35, s, s + side * size * w + up * size * w * 0.35) for s, (_, w) in zip(spine, LEAF, strict=True)]


def leaves(name, placed, tones):
    verts, faces, looks = [], [], []
    for rows, tone in placed:
        start = len(verts)
        verts += [tuple(p) for row in rows for p in row]
        for i in range(len(rows) - 1):
            for k in (0, 1):
                a = start + i * 3 + k
                faces.append((a, a + 1, a + 4, a + 3))
                looks.append(tone)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for tone in tones:
        mesh.materials.append(tone)
    mesh.polygons.foreach_set("material_index", looks)
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def stage(wide, high, across, clear):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.seed = "CPU", 48, 1
    scene.cycles.use_denoising = False
    scene.render.threads_mode, scene.render.threads = "FIXED", 4
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = wide, high, 100
    scene.render.film_transparent = clear
    scene.render.image_settings.file_format, scene.render.image_settings.color_mode = "PNG", "RGBA"
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.95
    scene.world = world
    camera = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", across
    camera.location = (0.0, 0.0, 3.0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.rotation_euler = 0.9, 0.6, (-0.75, 0.25, 0.0)
    scene.collection.objects.link(sun)


def shot(folder, name):
    bpy.context.scene.render.filepath = os.path.join(folder, name + ".png")
    bpy.ops.render.render(write_still=True)
    return pixels_of(bpy.context.scene.render.filepath)


def leaf_tones():
    return [emitting("leaf-%d" % i, colour) for i, colour in enumerate((*GREENS, DRY))]


def foliage(folder):
    stage(SHEET, SHEET // 2, 2.0, False)
    rng = random.Random("bree-foliage")
    tones = leaf_tones()
    ground = bpy.data.meshes.new("dark")
    ground.from_pydata([(-3, -2, -0.12), (3, -2, -0.12), (3, 2, -0.12), (-3, 2, -0.12)], [], [(0, 1, 2, 3)])
    ground.materials.append(emitting("dark", (0.1, 0.105, 0.065)))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("dark", ground))
    placed = []
    for i in range(1500):
        x, y = rng.uniform(-1.0, 1.0), rng.uniform(-0.6, 0.6)
        turn = math.pi + rng.gauss(0.0, 0.75)
        rows = leaf_rows((x, y), turn, rng.uniform(0.085, 0.13), rng.uniform(-0.15, 0.55), rng.uniform(-0.5, 0.5), -0.1 + 0.16 * i / 1500)
        tone = 5 if rng.random() < 0.02 else rng.choices(range(5), (5, 5, 3, 4, 1))[0]
        for shift in (-2.0, 0.0, 2.0):
            if abs(x + shift) < 1.2:
                placed.append(([tuple(p + np.array((shift, 0.0, 0.0)) for p in row) for row in rows], tone))
    leaves("foliage", placed, tones)
    return shot(folder, "foliage")


def spray(folder, number):
    stage(SHEET // 4, SHEET // 4, 0.8, True)
    rng = random.Random("bree-spray-%d" % number)
    tones = [*leaf_tones(), emitting("twig", (0.27, 0.21, 0.14))]
    placed = []
    for branch in range(5):
        lean = (branch - 2) * 0.36 + rng.uniform(-0.12, 0.12)
        long = 0.62 - 0.07 * abs(branch - 2)
        for i in range(7):
            share = (i + 1) / 7
            x, y = math.sin(lean) * long * share, -0.37 + math.cos(lean) * long * share
            for hand in (-1, 1):
                size = rng.uniform(0.1, 0.14)
                rows = leaf_rows((x, y), lean + hand * rng.uniform(0.35, 1.0), size, rng.uniform(0.0, 0.5), rng.uniform(-0.4, 0.4), 0.02 * i + 0.01 * branch)
                placed.append((rows, 5 if rng.random() < 0.02 else rng.choices(range(5), (4, 4, 4, 3, 2))[0]))
        a, b = np.array((0.0, -0.4, 0.0)), np.array((math.sin(lean) * long, -0.37 + math.cos(lean) * long, 0.02))
        wide = np.array((math.cos(lean), -math.sin(lean), 0.0)) * 0.007
        placed.append(([(a - wide, a, a + wide), (b - wide, b, b + wide)], 6))
    leaves("spray", placed, tones)
    return shot(folder, "spray-%d" % number)


def barked(rng):
    ridges = noise(rng, 512, 256, 26, 3)
    fine = noise(rng, 512, 256, 60, 14)
    tone = 0.45 + 0.75 * np.abs(ridges - 0.5) * 2 + 0.3 * (fine - 0.5)
    moss = np.clip((noise(rng, 512, 256, 5, 3) - 0.52) * 5, 0, 0.6)[..., None]
    return np.clip(np.array((0.36, 0.31, 0.24)) * tone[..., None] * (1 - moss) + np.array((0.27, 0.3, 0.16)) * tone[..., None] * moss, 0, 1)


def bled(tile):
    solid = tile[..., 3] > 0.5
    plain = tile[solid][:, :3].mean(0)
    colour = np.where(tile[..., 3:] > 0.02, tile[..., :3], plain)
    return np.dstack([colour, tile[..., 3]])


def green_sheet(folder, path):
    sheet = np.ones((SHEET, SHEET, 4))
    sheet[SHEET // 2:, :, :3] = foliage(folder)[..., :3]
    for i in range(4):
        sheet[256:512, i * 256:(i + 1) * 256] = bled(spray(folder, i))
    rng = np.random.default_rng(739)
    sheet[0:256, 0:512, :3] = barked(rng)
    twigs = 0.55 + 0.9 * np.abs(noise(rng, 512, 256, 40, 24) - 0.5) * 2
    sheet[0:256, 512:, :3] = np.array((0.25, 0.22, 0.145)) * twigs[..., None]
    save(sheet, path)


def layer(name):
    with open(os.path.join(LAYERS, "house_layers.json"), encoding="utf-8") as handle:
        names = [row.split()[0] for row in json.load(handle)["made_of"]["layers"]]
    sheet = pixels_of(os.path.join(LAYERS, "house_albedo_height.webp"))
    at = names.index(name)
    x, y = at % 3 * 1024, sheet.shape[0] - (at // 3 + 1) * 1024
    tile = sheet[y:y + 1024, x:x + 1024, :3]
    return tile.reshape(512, 2, 512, 2, 3).mean((1, 3))


def stone_sheet(path):
    sheet = np.ones((SHEET, SHEET, 4))
    ashlar = layer("worn_mossy_plasterwall")
    plain = ashlar / ashlar.mean((0, 1))
    for i, (x, y) in enumerate(((0, 512), (512, 512), (0, 0))):
        turned = np.rot90(plain, i)
        sheet[y:y + 512, x:x + 512, :3] = np.clip(np.array(hexed(gate_tower.STONES[i])) * (0.25 + 0.75 * turned), 0, 1)
    wood = layer("weathered_brown_planks")
    sheet[256:512, 512:, :3] = np.clip(np.array(WOOD) * (np.rot90(wood)[:256] / wood.mean((0, 1))) ** 1.4, 0, 1)
    rng = np.random.default_rng(740)
    sheet[0:256, 512:768, :3] = np.clip(np.array(hexed(gate_tower.MORTAR)) * (0.75 + 0.5 * noise(rng, 256, 256, 12, 12))[..., None], 0, 1)
    iron = noise(rng, 256, 256, 10, 10)[..., None]
    rust = np.clip((noise(rng, 256, 256, 5, 5)[..., None] - 0.6) * 4, 0, 0.5)
    sheet[0:256, 768:, :3] = np.clip((np.array(IRON) * (1 - rust) + np.array((0.3, 0.19, 0.12)) * rust) * (0.7 + 0.6 * iron), 0, 1)
    save(sheet, path)


def unit(way):
    return way / max(np.linalg.norm(way), 1e-9)


class Shape:
    def __init__(self, name):
        self.name, self.rng = name, random.Random(name)
        self.verts, self.faces, self.uvs, self.normals = [], [], [], []

    def face(self, points, uvs, normals=None):
        start = len(self.verts)
        self.verts += [tuple(float(v) for v in p) for p in points]
        self.faces.append(tuple(range(start, start + len(points))))
        self.uvs.append([tuple(uv) for uv in uvs])
        if normals is None:
            p = [np.array(q, float) for q in points]
            n = np.cross(p[1] - p[0], p[2] - p[0])
            if np.linalg.norm(n) < 1e-9:
                n = np.cross(p[2] - p[0], p[-1] - p[0])
            n = n / max(np.linalg.norm(n), 1e-9)
            normals = [n] * len(points)
        self.normals.append([tuple(n) for n in normals])

    def triangles(self):
        return sum(len(face) - 2 for face in self.faces)

    def object(self, image, cut):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.verts], [], self.faces)
        layer_ = mesh.uv_layers.new(name="UVMap")
        for face, uvs in zip(mesh.polygons, self.uvs, strict=True):
            for loop, uv in zip(face.loop_indices, uvs, strict=True):
                layer_.data[loop].uv = uv
        mesh.normals_split_custom_set([(x, -z, y) for row in self.normals for x, y, z in row])
        made = bpy.data.materials.new("leaves" if cut else "stone")
        made.use_nodes = True
        nodes, links = made.node_tree.nodes, made.node_tree.links
        shader, look = nodes["Principled BSDF"], nodes.new("ShaderNodeTexImage")
        shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.92, 0.0
        look.image = image
        links.new(look.outputs["Color"], shader.inputs["Base Color"])
        made.use_backface_culling = not cut
        if cut:
            edge = nodes.new("ShaderNodeMath")
            edge.operation = "ROUND"
            links.new(look.outputs["Alpha"], edge.inputs[0])
            links.new(edge.outputs[0], shader.inputs["Alpha"])
        mesh.materials.append(made)
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)


class Hedge(Shape):
    def __init__(self, name):
        super().__init__(name)
        self.waves = [(self.rng.uniform(0.7, 2.3), self.rng.uniform(0.6, 1.9), self.rng.uniform(0, math.tau), self.rng.uniform(0.06, 0.13)) for _ in range(5)]
        self.top = [self.rng.uniform(-0.16, 0.2) for _ in range(3)]
        self.skin()
        self.sprays(210)
        self.core()
        self.stems()

    def held(self, x):
        edge = HEDGE_LONG / 2 - abs(x)
        return min(1.0, max(0.0, edge / 0.9)) ** 0.7

    def swell(self, x, y, side):
        return self.held(x) * sum(a * math.sin(f * x + g * y + p + side * 1.7) for f, g, p, a in self.waves)

    def at(self, x, y, across):
        side, half = (1 if across > 0 else -1), abs(across)
        out = half + self.swell(x, y, side) * min(1.0, half / 1.3)
        lift = self.held(x) * float(np.interp(x, (-1.4, 0.0, 1.4), self.top)) * max(0.0, (y - 3.0) / 2.0)
        drop = self.held(x) * 0.3 * math.sin(2.1 * x + self.waves[0][2] + side) * max(0.0, (1.6 - y) / 0.88)
        return np.array((x, y + lift + drop, side * out))

    def grid(self):
        half = HEDGE_LONG / 2 + HEDGE_LAP / 2
        xs = [-half, -1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5, half]
        outline = [*SKIN, *((y, -half) for y, half in reversed(SKIN))]
        far = np.cumsum([0.0, *(math.dist(a, b) for a, b in pairwise(outline))])
        spots = np.linspace(0.0, far[-1], SKIN_ROWS)
        rows = [[self.at(x, float(np.interp(f, far, [p[0] for p in outline])), float(np.interp(f, far, [p[1] for p in outline]))) for x in xs] for f in spots]
        return xs, rows

    def skin(self):
        xs, rows = self.grid()
        points = np.array(rows)
        across, down = np.gradient(points, axis=1), np.gradient(points, axis=0)
        normals = np.cross(across, down)
        normals = -normals / np.linalg.norm(normals, axis=2)[..., None]
        if normals[2][4][2] < 0:
            normals = -normals
        self.points, self.bent = points, normals
        tile = [0.505 + 0.49 * abs((i / 2 + 1.0) % 2.0 - 1.0) for i in range(len(rows))]
        for i in range(len(rows) - 1):
            for k in range(len(xs) - 1):
                corner = ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))
                self.face([points[a][b] for a, b in corner], [(xs[b] / 2.0, tile[a]) for a, b in corner], [normals[a][b] for a, b in corner])
        for k, way in ((0, -1.0), (len(xs) - 1, 1.0)):
            ring = [points[i][k] for i in range(len(rows))]
            last, heart = len(ring) - 1, np.array((ring[0][0], 2.8, 0.0))
            soft = [unit(np.array((way * 1.2, 0.0, 0.0)) + (p - heart) / 2.8) for p in ring]
            for i in range(last // 2):
                strip = (i, last - i, last - i - 1, i + 1)
                strip = strip if way > 0 else strip[::-1]
                kept = [k for n, k in enumerate(strip) if k != strip[n - 1]]
                self.face([ring[k] for k in kept], [(ring[k][2] / 2.0, tile[min(k, last - k)]) for k in kept], [soft[k] for k in kept])
        for k in range(len(xs) - 1):
            a, b, c, d = points[0][k], points[0][k + 1], points[-1][k + 1], points[-1][k]
            self.face((d, c, b, a), [(0.52, 0.02), (0.98, 0.02), (0.98, 0.23), (0.52, 0.23)], [(0.0, -1.0, 0.0)] * 4)

    def sprays(self, count):
        rng = self.rng
        rows, columns = self.points.shape[:2]
        for i in range(count):
            r = (i + rng.random()) / count * (rows - 1.001)
            c = rng.uniform(0.12, columns - 1.12)
            y, x, s, t = int(r), int(c), r - int(r), c - int(c)
            mix = lambda f, y=y, x=x, s=s, t=t: (f[y][x] * (1 - t) + f[y][x + 1] * t) * (1 - s) + (f[y + 1][x] * (1 - t) + f[y + 1][x + 1] * t) * s
            root, out = mix(self.points), mix(self.bent)
            out = out / np.linalg.norm(out)
            fall = np.array((rng.uniform(-0.6, 0.6), rng.uniform(-0.9, 0.35) if abs(out[1]) < 0.8 else rng.uniform(-0.3, 0.3), rng.uniform(-0.5, 0.5) if abs(out[1]) > 0.8 else 0.0))
            fall -= out * (fall @ out)
            aim = fall / max(np.linalg.norm(fall), 0.2) + out * rng.uniform(0.18, 0.6)
            aim /= np.linalg.norm(aim)
            side = np.cross(aim, out)
            side /= max(np.linalg.norm(side), 1e-6)
            size = rng.uniform(0.5, 0.78)
            base = root - out * 0.05 - aim * size * 0.12
            cell = rng.randrange(4)
            u, v = cell / 4, 0.25
            corners = [base - side * size / 2, base + side * size / 2, base + side * size / 2 + aim * size, base - side * size / 2 + aim * size]
            if any(abs(c[0]) > HEDGE_LONG / 2 + HEDGE_LAP / 2 or abs(c[2]) > LEAF_OUT or c[1] > LEAF_TOP for c in corners):
                continue
            soft = out * 0.8 + np.array((0.0, 0.25, 0.0))
            soft /= np.linalg.norm(soft)
            self.face(corners, [(u + 0.004, v + 0.004), (u + 0.246, v + 0.004), (u + 0.246, v + 0.246), (u + 0.004, v + 0.246)], [soft] * 4)

    def core(self):
        half, low, high = HEDGE_LONG / 2 + HEDGE_LAP / 2, -0.9, 1.4
        plan = ((-half, 0.12), (-1.2, 0.5), (1.2, 0.5), (half, 0.12))
        around = [*((x, z) for x, z in plan), *((x, -z) for x, z in reversed(plan))]
        for i, (x, z) in enumerate(around):
            onward = around[(i + 1) % len(around)]
            wide = min(0.48, math.dist((x, z), onward) / 8.5)
            self.face([(x, low, z), (onward[0], low, onward[1]), (onward[0], high, onward[1]), (x, high, z)], [(0.51, 0.02), (0.51 + wide, 0.02), (0.51 + wide, 0.24), (0.51, 0.24)])

    def tube(self, path, radii, sides=6):
        rings = []
        for i, (point, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = np.array(path[min(i + 1, len(path) - 1)]) - np.array(path[max(i - 1, 0)])
            ahead = ahead / np.linalg.norm(ahead)
            east = np.cross(ahead, (0.0, 0.0, 1.0))
            east /= np.linalg.norm(east)
            north = np.cross(east, ahead)
            rings.append([(np.array(point) + (east * math.cos(t) + north * math.sin(t)) * reach, east * math.cos(t) + north * math.sin(t)) for t in (math.tau * k / sides for k in range(sides + 1))])
        for i, (low, high) in enumerate(pairwise(rings)):
            for k in range(sides):
                quad = (low[k], low[k + 1], high[k + 1], high[k])
                uv = [((k + dk) / sides * 0.24 + 0.01, 0.01 + (i + di) / len(path) * 0.23) for dk, di in ((0, 0), (1, 0), (1, 1), (0, 1))]
                points = [p for p, _ in quad]
                turned = np.cross(points[1] - points[0], points[3] - points[0]) @ quad[0][1] < 0
                order = (3, 2, 1, 0) if turned else (0, 1, 2, 3)
                self.face([points[o] for o in order], [uv[o] for o in order], [quad[o][1] for o in order])

    def stems(self):
        rng = self.rng
        for side in (-1, 1):
            for i in range(4):
                x = -1.62 + 1.08 * i + rng.uniform(-0.2, 0.2)
                z = side * rng.uniform(0.62, 0.86)
                lean, reach = rng.uniform(-0.22, 0.22), rng.uniform(0.13, 0.21)
                knee = np.array((x + lean, rng.uniform(0.42, 0.62), z + side * rng.uniform(0.0, 0.08)))
                self.tube([(x - 0.03, -0.85, z), (x, 0.02, z), knee], (reach * 1.7, reach * 1.35, reach), 6)
                for hand in (-1, 1):
                    end = knee + np.array((hand * rng.uniform(0.24, 0.42), rng.uniform(0.65, 0.95), side * rng.uniform(-0.1, 0.12)))
                    end[0] = max(-HEDGE_LONG / 2 + 0.05, min(HEDGE_LONG / 2 - 0.05, end[0]))
                    middle = (knee + end) / 2 + np.array((hand * 0.07, -0.04, 0.0))
                    self.tube([knee - (0.0, 0.05, 0.0), middle, end], (reach * 0.8, reach * 0.6, reach * 0.45), 5)


class Masonry(Shape):
    CELLS = ((0.0, 0.5), (0.5, 0.5), (0.0, 0.0))

    def window(self, tone, wide, high):
        u, v = self.CELLS[tone]
        w, h = min(0.46, wide / 2.4 / 2), min(0.46, high / 2.4 / 2)
        a, b = u + 0.01 + self.rng.random() * (0.48 - w), v + 0.01 + self.rng.random() * (0.48 - h)
        return a, b, w, h

    def flat(self, points, tone):
        p = np.array(points, float)
        wide, high = np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[-1] - p[0])
        a, b, w, h = self.window(tone, wide, high)
        self.face(points, [(a, b), (a + w, b), (a + w, b + h), (a, b + h)])

    def patch(self, points, cell):
        a, b, w, h = {"mortar": (0.51, 0.01, 0.23, 0.23), "iron": (0.76, 0.01, 0.23, 0.23), "wood": (0.51, 0.26, 0.24, 0.23)}[cell]
        self.face(points, [(a, b), (a + w, b), (a + w, b + h), (a, b + h)])

    def block(self, span, heights, z, way, tone, bevel=gate_tower.BEVEL, ends=(True, True), out=PROUD):
        joint = gate_tower.JOINT / 2
        x0, x1 = span[0] + (joint if ends[0] else 0.0), span[1] - (joint if ends[1] else 0.0)
        y0, y1 = heights[0] + joint, heights[1] - joint
        a, b = bevel if ends[0] else 0.0, bevel if ends[1] else 0.0
        near, far = z * way, (z + out) * way
        put = lambda x, y, d: (x * way, y, d) if way > 0 else (x, y, d)
        outer, inner = ((x0, y0), (x1, y0), (x1, y1), (x0, y1)), ((x0 + a, y0 + bevel), (x1 - b, y0 + bevel), (x1 - b, y1 - bevel), (x0 + a, y1 - bevel))
        order = (0, 1, 2, 3) if way > 0 else (1, 0, 3, 2)
        self.flat([put(*inner[i], far) for i in order], tone)
        for i, k in ((0, 1), (1, 2), (2, 3), (3, 0)):
            if (i, k) == (3, 0) and not ends[0] or (i, k) == (1, 2) and not ends[1]:
                continue
            ring = [put(*outer[i], near), put(*outer[k], near), put(*inner[k], far), put(*inner[i], far)]
            self.flat(ring if way > 0 else ring[::-1], tone)

    def box(self, low, high, cell, skip=()):
        (x0, y0, z0), (x1, y1, z1) = low, high
        sides = {"front": ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)), "back": ((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)),
                 "right": ((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)), "left": ((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)),
                 "top": ((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)), "under": ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))}
        for side, ring in sides.items():
            if side not in skip:
                self.patch(ring, cell) if isinstance(cell, str) else self.flat(ring, cell)

    def seams(self, low, high, course, joined=False):
        long = high - low
        count = max(1, round(long / 1.6))
        step = long / count
        if course % 2 and count > 0:
            cuts = [low, *(low + step * (i + 0.5) for i in range(count)), high]
        else:
            cuts = [low + step * i for i in range(count + 1)]
        return [c if i in (0, len(cuts) - 1) else c + self.rng.uniform(-0.14, 0.14) for i, c in enumerate(cuts)]


def courses(top):
    out, low, i = [], 0.0, 0
    while low < top - 1e-6:
        high = low + gate_tower.COURSES[i % len(gate_tower.COURSES)]
        high = top if top - high < 0.45 else high
        out.append((low, high))
        low, i = high, i + 1
    return out


def wall(name):
    made, half, top = Masonry(name), WALL_LONG / 2, WALL_HIGH - COPING
    made.box((-half, 0.0, -WALL_HALF), (half, top, WALL_HALF), "mortar", ("top", "under"))
    for way in (1, -1):
        for i, row in enumerate(courses(top)):
            cuts = made.seams(-half, half, i)
            for k, span in enumerate(pairwise(cuts)):
                first, last = k == 0, k == len(cuts) - 2
                tone = i % 3 if i % 2 and (first or last) else made.rng.randrange(3)
                made.block(span, row, WALL_HALF, way, tone, ends=(not (i % 2 and first), not (i % 2 and last)))
    cope(made, -half, half, WALL_HALF + PROUD + 0.1, top, WALL_HIGH, 3)
    return made


def cope(made, low, high, half, bottom, top, count):
    for k in range(count):
        a, b = low + (high - low) * k / count, low + (high - low) * (k + 1) / count
        gap = 0.012
        tone = k % 3
        for way in (1, -1):
            ring = [(a + gap, bottom, half * way), (b - gap, bottom, half * way), (b - gap, top - 0.1, half * way), (a + gap, top - 0.1, half * way)]
            made.flat(ring if way > 0 else [ring[i] for i in (1, 0, 3, 2)], tone)
            slope = [(a + gap, top - 0.1, half * way), (b - gap, top - 0.1, half * way), (b - gap, top, 0.0), (a + gap, top, 0.0)]
            made.flat(slope if way > 0 else [slope[i] for i in (1, 0, 3, 2)], tone)
        made.flat([(b - gap, bottom, -half), (a + gap, bottom, -half), (a + gap, bottom, half), (b - gap, bottom, half)][::-1], tone)
        for x, way in ((a + gap, -1), (b - gap, 1)):
            ring = [(x, bottom, half * way), (x, bottom, -half * way), (x, top - 0.1, -half * way), (x, top, 0.0), (x, top - 0.1, half * way)]
            made.face(ring, [(0.3, 0.6), (0.4, 0.6), (0.4, 0.65), (0.35, 0.67), (0.3, 0.65)])


def round_pier(made, low, high, half, top):
    made.box((low, 0.0, -half), (high, top, half), "mortar", ("top", "under"))
    for i, row in enumerate(courses(top)):
        for way in (1, -1):
            for span in pairwise(made.seams(low, high, i)):
                made.block(span, row, half, way, made.rng.randrange(3))


def pier(name):
    made, half, top = Masonry(name), 0.92, 6.35
    made.box((-half, 0.0, -half), (half, top, half), "mortar", ("top", "under"))
    for i, row in enumerate(courses(top)):
        for turn in range(4):
            face = Masonry("%s-%d-%d" % (name, i, turn))
            for span in pairwise(face.seams(-half, half, i + turn)):
                face.block(span, row, half, 1, face.rng.randrange(3))
            for points, uvs in zip([[face.verts[k] for k in f] for f in face.faces], face.uvs, strict=True):
                c, s = ((1, 0), (0, 1), (-1, 0), (0, -1))[turn]
                made.face([(x * c + z * s, y, -x * s + z * c) for x, y, z in points], uvs)
    out = half + PROUD + 0.12
    made.box((-out, top, -out), (out, top + 0.22, out), 0, ("top",))
    for k in range(4):
        ring = [(-out, -out), (out, -out), (out, out), (-out, out)]
        (ax, az), (bx, bz) = ring[(k + 1) % 4], ring[k]
        made.face([(ax, top + 0.22, az), (bx, top + 0.22, bz), (0.0, top + 0.62, 0.0)], [(0.02, 0.52), (0.4, 0.52), (0.2, 0.7)])
    return made


def bow(x):
    return SPRING + RISE * math.sqrt(max(0.0, 1.0 - (x / GATE_HALF) ** 2)) ** 1.25


def arch(name):
    made, deep, top = Masonry(name), ARCH_DEEP - PROUD, ARCH_HIGH - COPING
    for low, high in ((-ARCH_HALF, -GATE_HALF), (GATE_HALF, ARCH_HALF)):
        round_pier(made, low + PROUD, high - PROUD, deep, SPRING)
        for i, row in enumerate(courses(SPRING)):
            for x, way in ((low, -1), (high, 1)):
                near = x - PROUD * way
                spans = pairwise(np.linspace(-deep, deep, 2 + i % 2))
                for a, b in spans:
                    j = gate_tower.JOINT / 2
                    ring = [(x, row[0] + j, b - j), (x, row[0] + j, a + j), (x, row[1] - j, a + j), (x, row[1] - j, b - j)]
                    made.flat(ring if way > 0 else [ring[k] for k in (1, 0, 3, 2)], made.rng.randrange(3))
                    for q in ((0, 1), (2, 3)):
                        lip = [ring[q[0]], (near, *ring[q[0]][1:]), (near, *ring[q[1]][1:]), ring[q[1]]]
                        made.flat(lip if way > 0 else lip[::-1], 0)
    xs = [GATE_HALF * math.cos(math.pi * (1 - k / 12)) for k in range(13)]
    for a, b in pairwise(xs):
        made.flat([(a, bow(a), -deep), (b, bow(b), -deep), (b, bow(b), deep), (a, bow(a), deep)][::-1], made.rng.randrange(3))
        for way in (1, -1):
            z = deep * way
            ring = [(a, bow(a), z), (b, bow(b), z), (b, top, z), (a, top, z)]
            made.patch(ring if way > 0 else [ring[k] for k in (1, 0, 3, 2)], "mortar")
    for way in (1, -1):
        z = deep * way
        for low, high in ((-ARCH_HALF + PROUD, -GATE_HALF), (GATE_HALF, ARCH_HALF - PROUD)):
            ring = [(low, SPRING, z), (high, SPRING, z), (high, top, z), (low, top, z)]
            made.patch(ring if way > 0 else [ring[k] for k in (1, 0, 3, 2)], "mortar")
        ring_stones(made, deep, way)
        spandrel(made, deep, way, top)
    for x, way in ((-ARCH_HALF + PROUD, -1), (ARCH_HALF - PROUD, 1)):
        for i, (a, b) in enumerate(pairwise(np.linspace(SPRING, top, 5))):
            ring = [(x + PROUD * way * (i % 2), a, deep), (x + PROUD * way * (i % 2), a, -deep), (x + PROUD * way * (i % 2), b, -deep), (x + PROUD * way * (i % 2), b, deep)]
            made.flat(ring if way > 0 else [ring[k] for k in (1, 0, 3, 2)], i % 3)
    cope(made, -ARCH_HALF - 0.05, ARCH_HALF + 0.05, ARCH_DEEP + 0.1, top, ARCH_HIGH, 6)
    return made


VOUSSOIRS, VOUSSOIR = 13, 0.62


def outer_bow(k):
    turn = math.pi * (1 - k / VOUSSOIRS)
    x = GATE_HALF * math.cos(turn)
    y = bow(x)
    nx, ny = math.cos(turn) * RISE, math.sin(turn) * GATE_HALF
    long = math.hypot(nx, ny)
    return (x, y), (x + nx / long * VOUSSOIR, y + ny / long * VOUSSOIR)


def ring_stones(made, deep, way):
    z, far = deep * way, (deep + PROUD + 0.05) * way
    for k in range(VOUSSOIRS):
        (a, b), (d, c) = outer_bow(k), outer_bow(k + 1)
        ring = [np.array((*p, 0.0)) for p in (a, d, c, b)]
        mid = sum(ring) / 4
        shut = [mid + (p - mid) * 0.95 for p in ring]
        front, back = [(p[0], p[1], far) for p in shut], [(p[0], p[1], z) for p in shut]
        made.flat(front if way > 0 else [front[i] for i in (1, 0, 3, 2)], k % 3)
        for i in range(4):
            j = (i + 1) % 4
            lip = [back[i], back[j], front[j], front[i]]
            made.flat(lip if way > 0 else lip[::-1], k % 3)


def spandrel(made, deep, way, top):
    crown = [p[1] for p in (outer_bow(k) for k in range(VOUSSOIRS + 1))]

    def over(x):
        return float(np.interp(x, [p[0] for p in crown], [p[1] for p in crown])) if crown[0][0] < x < crown[-1][0] else SPRING

    edges = np.linspace(SPRING, top, 5)
    for i, (low, high) in enumerate(pairwise(edges)):
        cuts = made.seams(-ARCH_HALF + PROUD, ARCH_HALF - PROUD, i)
        for a, b in pairwise(cuts):
            j = gate_tower.JOINT / 2
            xs = [x for x in np.linspace(a + j, b - j, 9) if over(x) < high - j - 0.03]
            if max((over(x) for x in np.linspace(a, b, 9)), default=0.0) <= low:
                made.block((a, b), (low, high), deep, way, made.rng.randrange(3))
                continue
            tone, z = made.rng.randrange(3), (deep + PROUD) * way
            for c, d in pairwise(xs):
                if d - c < (b - a) / 7:
                    ring = [(c, max(low + j, over(c)), z), (d, max(low + j, over(d)), z), (d, high - j, z), (c, high - j, z)]
                    u, v = made.CELLS[tone]
                    spots = [(u + 0.02 + (x + ARCH_HALF) / 20.0, v + 0.02 + (y - SPRING) / 8.0) for x, y, _ in ring]
                    order = (0, 1, 2, 3) if way > 0 else (1, 0, 3, 2)
                    made.face([ring[i] for i in order], [spots[i] for i in order])


def iron_leaf(name):
    made, wide, foot = Masonry(name), GATE_HALF - 0.05, 0.06
    middle = GATE_HALF / 2
    height = lambda x: bow(x - GATE_HALF) - 0.07
    put = lambda x: x - middle
    bars = np.linspace(0.05, wide - 0.05, 12)
    for i, x in enumerate(bars):
        thick = 0.055 if i in (0, len(bars) - 1) else 0.022
        made.box((put(x - thick), foot, -thick), (put(x + thick), height(max(x, 0.05)), thick), "iron", ("top", "under"))
    for low, tall, deep in ((foot, 0.12, 0.05), (1.32, 0.1, 0.045), (2.55, 0.1, 0.045), (SPRING - 0.25, 0.1, 0.045)):
        made.box((put(0.0), low, -deep), (put(wide), low + tall, deep), "iron", ("left", "right"))
    made.box((put(0.05), foot + 0.1, -0.015), (put(wide - 0.05), 1.34, 0.015), "iron", ("left", "right", "top", "under"))
    for a, b in pairwise(np.linspace(0.02, wide, 7)):
        for way in (1, -1):
            z = 0.05 * way
            ring = [(put(a), height(a) - 0.12, z), (put(b), height(b) - 0.12, z), (put(b), height(b), z), (put(a), height(a), z)]
            made.patch(ring if way > 0 else [ring[k] for k in (1, 0, 3, 2)], "iron")
        made.patch([(put(a), height(a), 0.05), (put(b), height(b), 0.05), (put(b), height(b), -0.05), (put(a), height(a), -0.05)], "iron")
    for x in np.linspace(0.3, wide - 0.3, 6):
        for y in (0.42, 1.12):
            made.box((put(x - 0.04), y - 0.04, -0.045), (put(x + 0.04), y + 0.04, 0.045), "iron")
    return made


def post(name):
    made, half = Masonry(name), 0.46
    made.box((-half, 0.0, -half), (half, 5.55, half), "wood", ("top", "under"))
    made.box((-half - 0.06, 1.1, -half - 0.06), (half + 0.06, 1.34, half + 0.06), "iron")
    made.box((-half - 0.06, 4.1, -half - 0.06), (half + 0.06, 4.34, half + 0.06), "iron")
    ring = [(-half, -half), (half, -half), (half, half), (-half, half)]
    for k in range(4):
        (ax, az), (bx, bz) = ring[(k + 1) % 4], ring[k]
        made.face([(ax, 5.55, az), (bx, 5.55, bz), (0.0, 6.1, 0.0)], [(0.52, 0.27), (0.7, 0.27), (0.6, 0.35)])
    return made


PARTS = {"hedge-a": (Hedge, GREEN), "hedge-b": (Hedge, GREEN), "hedge-c": (Hedge, GREEN), "hedge-d": (Hedge, GREEN),
         "wall": (wall, STONE), "wall-pier": (pier, STONE), "wall-gate": (arch, STONE), "iron-leaf": (iron_leaf, STONE), "timber-post": (post, STONE)}


def write(made, picture, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made.object(bpy.data.images.load(picture), os.path.basename(picture) == GREEN)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_image_format="AUTO", export_animations=False)
    linked(path, os.path.basename(picture), os.path.basename(picture) == GREEN)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models Bree's outer line (docs/current/house-parts.md): the great hedge, the stone wall with its gate, the timber gate's posts")
    parser.add_argument("--out", required=True)
    parser.add_argument("--keep-pictures", action="store_true")
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    if not args.keep_pictures:
        with tempfile.TemporaryDirectory() as folder:
            green_sheet(folder, os.path.join(args.out, GREEN))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        stone_sheet(os.path.join(args.out, STONE))
    for name, (make, picture) in PARTS.items():
        made = make(name)
        write(made, os.path.join(args.out, picture), os.path.join(args.out, name + ".glb"))
        print("bree_line: %s %d triangles" % (name, made.triangles()))


if __name__ == "__main__":
    main()
