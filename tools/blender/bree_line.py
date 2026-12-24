import argparse
import math
import os
import random
import sys
import tempfile

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, ROOT)
from tools.house_lab.hedge_parts import NORMAL, PICTURE  # noqa: E402

SHEET = 1024
LEAF = ((0.0, 0.0), (0.16, 0.2), (0.4, 0.29), (0.68, 0.22), (0.88, 0.09), (1.0, 0.0))
GREENS = ((0.36, 0.44, 0.2), (0.3, 0.385, 0.17), (0.42, 0.47, 0.23), (0.25, 0.335, 0.155), (0.47, 0.475, 0.25))
DRY = (0.45, 0.36, 0.2)


def linear(colour):
    colour = np.asarray(colour, float)
    return np.where(colour <= 0.04045, colour / 12.92, ((colour + 0.055) / 1.055) ** 2.4)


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


def save(pixels, path, data=False):
    high, wide = pixels.shape[:2]
    image = bpy.data.images.new("sheet", wide, high, alpha=not data, is_data=data)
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


def facing(folder, name):
    made = bpy.data.materials.new("facing")
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    way, half, light = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeVectorMath"), nodes.new("ShaderNodeEmission")
    half.operation, half.inputs[1].default_value, half.inputs[2].default_value = "MULTIPLY_ADD", (0.5, 0.5, 0.5), (0.5, 0.5, 0.5)
    links.new(way.outputs["Normal"], half.inputs[0])
    links.new(half.outputs[0], light.inputs["Color"])
    links.new(light.outputs[0], nodes["Material Output"].inputs["Surface"])
    for mesh in bpy.data.meshes:
        for i in range(len(mesh.materials)):
            mesh.materials[i] = made
    bpy.context.scene.view_settings.view_transform = "Raw"
    return shot(folder, name + "-facing")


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
    return shot(folder, "foliage"), facing(folder, "foliage")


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
    return shot(folder, "spray-%d" % number), facing(folder, "spray-%d" % number)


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


def bent(height, strength):
    across, down = np.gradient(height, axis=1) * strength, np.gradient(height, axis=0) * strength
    way = np.dstack([-across, -down, np.ones_like(height)])
    return way / np.linalg.norm(way, axis=2)[..., None] * 0.5 + 0.5


def green_sheets(folder, out):
    sheet, ways = np.ones((SHEET, SHEET, 4)), np.ones((SHEET, SHEET, 4))
    ways[..., :3] = (0.5, 0.5, 1.0)
    look, way = foliage(folder)
    sheet[SHEET // 2:, :, :3], ways[SHEET // 2:, :, :3] = look[..., :3], way[..., :3]
    for i in range(4):
        look, way = spray(folder, i)
        sheet[256:512, i * 256:(i + 1) * 256] = bled(look)
        ways[256:512, i * 256:(i + 1) * 256, :3] = np.where(look[..., 3:] > 0.5, way[..., :3], (0.5, 0.5, 1.0))
    rng = np.random.default_rng(739)
    sheet[0:256, 0:512, :3] = barked(rng)
    twigs = 0.55 + 0.9 * np.abs(noise(rng, 512, 256, 40, 24) - 0.5) * 2
    sheet[0:256, 512:, :3] = np.array((0.25, 0.22, 0.145)) * twigs[..., None]
    ways[0:256, :, :3] = bent(sheet[0:256, :, :3].mean(2), 9.0)
    save(sheet, os.path.join(out, PICTURE))
    save(ways, os.path.join(out, NORMAL), True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Draws the leaves of Bree's great hedge, a colour and a normal picture (docs/current/house-parts.md); tools/house_lab/hedge_parts.py models it")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        green_sheets(folder, args.out)


if __name__ == "__main__":
    main()
