import argparse
import json
import math
import os
import random
import struct
import sys
import tempfile
from itertools import pairwise

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import dwarven_gates as G  # noqa: E402

LEAVES = os.path.join(G.ROOT, "assets", "props", "tevy-shrubs", "Tevy_Hazel_Shrub_hazel_leaves_color_1024.png")
FLOWERS = os.path.join(G.ROOT, "assets", "nature", "megakit-bushes", "Flowers.png")
WIDE, HIGH = 1024, 512
CUT = 0.5
SPRAYS = ((0.44, 0.405, 0.585, 0.665), (0.415, 0.69, 0.585, 1.0), (0.735, 0.69, 0.92, 1.0), (0.07, 0.69, 0.3, 1.0), (0.725, 0.03, 0.915, 0.335), (0.02, 0.02, 0.31, 0.295))
BLOOMS = {"white": (0.0, 0.0, 0.465, 0.445), "rose": (0.339, 0.342, 0.699, 0.708)}
IVY, BRIAR, STEM = (0.36, 0.44, 0.275), (0.425, 0.485, 0.3), (0.36, 0.31, 0.24)
PETALS = {"white": (0.87, 0.865, 0.81), "rose": (0.88, 0.745, 0.725)}
STONE, SOIL = (0.86, 0.85, 0.825), (0.27, 0.22, 0.17)


def loaded(path):
    image = bpy.data.images.load(path)
    wide, high = image.size
    pixels = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(high, wide, 4)[::-1]


def cut(sheet, place, wide, high):
    rows, columns = sheet.shape[:2]
    x = (place[0] + (place[2] - place[0]) * (np.arange(wide * 2) + 0.5) / (wide * 2)) * columns
    y = (place[1] + (place[3] - place[1]) * (np.arange(high * 2) + 0.5) / (high * 2)) * rows
    fine = sheet[np.ix_(np.clip(y.astype(int), 0, rows - 1), np.clip(x.astype(int), 0, columns - 1))].astype(float)
    fine[..., :3] *= fine[..., 3:]
    small = fine.reshape(high, 2, wide, 2, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:], 1e-3)
    return small


def tinted(patch, colour, spread):
    shown = patch[..., 3] > CUT
    grey = patch[..., :3].mean(2)
    tone = 1.0 + spread * (grey / grey[shown].mean() - 1.0)
    out = np.empty_like(patch)
    out[..., :3] = np.clip(np.array(colour) * np.where(shown, tone, 1.0)[..., None], 0.0, 1.0)
    out[..., 3] = patch[..., 3]
    return out


def flower(patch, colour):
    out = tinted(patch, colour, 0.5)
    y, x = np.mgrid[0:patch.shape[0], 0:patch.shape[1]]
    reach = np.hypot(x / patch.shape[1] - 0.5, y / patch.shape[0] - 0.5)
    heart = np.clip(1.0 - (reach - 0.07) / 0.03, 0.0, 1.0)[..., None]
    out[..., 3] *= reach < 0.5
    out[..., :3] = out[..., :3] * (1.0 - heart) + np.array((0.72, 0.62, 0.36)) * heart
    return out


class Sheet:
    def __init__(self):
        self.pixels = np.zeros((HIGH, WIDE, 4), np.float32)
        self.pixels[..., :3] = IVY
        self.places = {}
        self.x = self.y = self.row = 0

    def put(self, kind, patch, frame=6):
        high, wide = patch.shape[:2]
        if self.x + wide + 2 * frame > WIDE:
            self.x, self.y, self.row = 0, self.y + self.row, 0
        block = self.pixels[self.y:self.y + high + 2 * frame, self.x:self.x + wide + 2 * frame]
        block[..., :3] = patch[..., :3][patch[..., 3] > CUT].mean(0)
        block[frame:-frame, frame:-frame] = patch
        if patch[..., 3].min() > CUT:
            block[...] = np.pad(patch, ((frame, frame), (frame, frame), (0, 0)), "edge")
        self.places[kind] = (self.x + frame, self.y + frame, wide, high)
        self.x += wide + 2 * frame
        self.row = max(self.row, high + 2 * frame)

    def spot(self, kind, across, up):
        x, y, wide, high = self.places[kind]
        return (x + across * wide) / WIDE, 1.0 - (y + (1.0 - up) * high) / HIGH


def plain(colour, size=64):
    y, x = np.mgrid[0:size, 0:size] / size
    tone = 1.0 + 0.02 * np.sin(math.tau * (3 * x + 0.3 * np.sin(math.tau * y))) * np.sin(math.tau * (2 * y + 0.2))
    return np.dstack([np.clip(np.array(colour) * tone[..., None], 0.0, 1.0), np.ones((size, size))])


def sheet_of(leaves, flowers, kind):
    sheet, (name, colour) = Sheet(), {"white": ("ivy", IVY), "rose": ("briar", BRIAR)}[kind]
    for i, place in enumerate(SPRAYS):
        high = 224
        wide = round(high * (place[2] - place[0]) / (place[3] - place[1]))
        sheet.put("%s-%d" % (name, i), tinted(cut(leaves, place, wide, high), colour, 0.9))
    sheet.put(kind, flower(cut(flowers, BLOOMS[kind], 128, 128), PETALS[kind]))
    for plate, tone in (("stem", STEM), ("stone", STONE), ("soil", SOIL)):
        sheet.put(plate, plain(tone))
    return sheet


def kind_of(name):
    return "rose" if "rose" in name else "white"


class Growth:
    def __init__(self, name, sheet):
        self.name, self.sheet = name, sheet
        self.rng = random.Random(name)
        self.verts, self.faces, self.uvs = [], [], []

    def face(self, corners, kind, spots):
        start = len(self.verts)
        self.verts += [tuple(float(v) for v in corner) for corner in corners]
        for ring in ((0, 1, 2), (0, 2, 3)):
            self.faces.append([start + i for i in ring])
            self.uvs.append([self.sheet.spot(kind, *spots[i]) for i in ring])

    def card(self, root, along, out, kind, high):
        x, y, wide, tall = self.sheet.places[kind]
        half = high * wide / tall / 2
        along, out = (np.array(v) / np.linalg.norm(v) for v in (along, out))
        side = np.cross(along, out)
        side /= np.linalg.norm(side)
        root = np.array(root)
        self.face([root - side * half, root + side * half, root + side * half + along * high, root - side * half + along * high], kind, ((0, 0), (1, 0), (1, 1), (0, 1)))

    def spray(self, ground, u, v, turn, high, name, lean=(0.12, 0.5)):
        rng = self.rng
        point, right, up, out = ground(u, v)
        along = math.sin(turn) * right + math.cos(turn) * up + rng.uniform(*lean) * out
        facing = out + rng.uniform(-0.35, 0.35) * right + rng.uniform(-0.1, 0.45) * up
        facing -= along * (facing @ along) / (along @ along)
        self.card(point + out * rng.uniform(0.012, 0.05), along, facing, "%s-%d" % (name, rng.randrange(len(SPRAYS))), high)

    def bloom(self, ground, u, v, size, kind, lift=(0.09, 0.16)):
        rng = self.rng
        point, right, up, out = ground(u, v)
        facing = out + rng.uniform(-0.4, 0.4) * right + rng.uniform(-0.1, 0.5) * up
        facing /= np.linalg.norm(facing)
        point = point + out * rng.uniform(*lift)
        layers = ((1.0, 0.0, 0.0), (0.62, 0.63, 0.012)) if kind == "rose" else ((1.0, 0.0, 0.0),)
        first = rng.uniform(0.0, math.tau)
        for share, turn, rise in layers:
            along = math.cos(first + turn) * up + math.sin(first + turn) * right
            along = along - facing * (along @ facing)
            along /= np.linalg.norm(along)
            self.card(point + facing * rise - along * size * share / 2, along, facing, kind, size * share)

    def stem(self, ground, path, wide):
        rows = []
        for i, (u, v) in enumerate(path):
            point, right, up, out = ground(u, v)
            ahead, before = path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)]
            du, dv = ahead[0] - before[0], ahead[1] - before[1]
            across = (dv * right - du * up) / math.hypot(du, dv)
            half = wide / 2 * (1.0 - 0.6 * i / len(path))
            rows.append([point + across * half * side + out * lift for side, lift in ((-1, 0.004), (0, 0.028), (1, 0.004))])
        for i, (a, b) in enumerate(pairwise(rows)):
            for k in (0, 1):
                self.face([a[k], a[k + 1], b[k + 1], b[k]], "stem", ((k / 2, i % 2), (k / 2 + 0.5, i % 2), (k / 2 + 0.5, 1 - i % 2), (k / 2, 1 - i % 2)))

    def slab(self, low, high, kind, floor=False):
        (x0, y0, z0), (x1, y1, z1) = low, high
        spots = ((0, 0), (1, 0), (1, 1), (0, 1))
        self.face([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], kind, spots)
        if not floor:
            self.face([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], kind, spots)
            self.face([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], kind, spots)
            self.face([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], kind, spots)
            self.face([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], kind, spots)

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


def flat(u, v):
    return np.array((u, v, 0.0)), np.array((1.0, 0.0, 0.0)), np.array((0.0, 1.0, 0.0)), np.array((0.0, 0.0, -1.0))


def square(profile):
    def ground(u, v):
        half = float(np.interp(v, *zip(*profile, strict=True)))
        turn = math.tau * u
        reach = half / max(abs(math.cos(turn)), abs(math.sin(turn)))
        reach = min(reach, half * 1.22)
        out = np.array((math.sin(turn), 0.0, -math.cos(turn)))
        return np.array((out[0] * reach, v, out[2] * reach)), np.array((math.cos(turn), 0.0, math.sin(turn))), np.array((0.0, 1.0, 0.0)), out
    return ground


SHAFT = square(((0.0, 0.3), (0.24, 0.3), (0.32, 0.22), (1.74, 0.22), (1.84, 0.27), (2.2, 0.3)))
LEDGE = ((3.7, 0.0), (3.85, 0.08), (4.15, 0.08), (4.25, 0.0))
POST = square(((-1.2, 0.2), (0.12, 0.2), (0.16, 0.17), (0.92, 0.17), (0.99, 0.205), (1.06, 0.205), (1.15, 0.12)))


def pier(u, v):
    if v < 2.1:
        return SHAFT(u, v)
    return flat(1.9 * u, v)[0] + np.array((0.0, 0.0, -0.255 - 0.05 * max(0.0, 2.25 - v) / 0.15 - float(np.interp(v, *zip(*LEDGE, strict=True))))), *flat(u, v)[1:]


def wandering(rng, start, end, low, high, sway, steps):
    shift, waves = rng.uniform(0.0, math.tau), rng.uniform(1.2, 2.0)
    return [(start + (end - start) * i / steps + sway * math.sin(shift + math.tau * waves * i / steps) * min(1.0, 3.0 * i / steps), low + (high - low) * i / steps) for i in range(steps + 1)]


def climbed(growth, ground, stems, sprays, name, size, blooms, kind, bloom_size, spread, floor=0.0):
    rng = growth.rng
    for path, wide in stems:
        growth.stem(ground, path[:-1], wide)
    paths = [path for path, _ in stems]
    for i in range(sprays):
        path = paths[i % len(paths)]
        share = (i // len(paths) + rng.uniform(0.1, 0.9)) / math.ceil(sprays / len(paths))
        at = share * (len(path) - 1)
        k = min(int(at), len(path) - 2)
        u, v = (path[k][j] + (path[k + 1][j] - path[k][j]) * (at - k) for j in (0, 1))
        away = rng.choice((-1, 1))
        high = rng.uniform(*size)
        turn = away * rng.uniform(0.1, 1.45) * (1.0 if v > 2.3 or ground is not pier else 0.7)
        growth.spray(ground, u + away * rng.uniform(0.0, spread), max(v - high * 0.3, floor), turn, high, name)
        if i * blooms // sprays != (i + 1) * blooms // sprays:
            reach = high * rng.uniform(0.3, 0.7) * (0.55 if ground is not flat else 1.0)
            growth.bloom(ground, u + math.sin(turn) * reach, max(v - high * 0.3, floor) + math.cos(turn) * reach, rng.uniform(*bloom_size), kind)


def pier_ivy(growth):
    rng = growth.rng
    stems = [(wandering(rng, -0.05, 0.2, 0.0, 4.0, 0.05, 11), 0.05), (wandering(rng, 0.06, -0.2, 0.0, 3.5, 0.05, 10), 0.04), (wandering(rng, -0.12, -0.32, 0.0, 2.0, 0.04, 7), 0.035)]
    climbed(growth, pier, stems, 150, "ivy", (0.24, 0.38), 38, "white", (0.06, 0.085), 0.05)


def pier_rose(growth):
    rng = growth.rng
    stems = [(wandering(rng, 0.03, -0.18, 0.0, 4.5, 0.05, 12), 0.055), (wandering(rng, -0.05, 0.2, 0.0, 4.2, 0.05, 11), 0.045)]
    climbed(growth, pier, stems, 126, "briar", (0.24, 0.38), 36, "rose", (0.11, 0.15), 0.05)


def wall_ivy(growth):
    rng = growth.rng
    stems = [(wandering(rng, 0.0, -0.2, 0.0, 3.5, 0.07, 10), 0.05), (wandering(rng, 0.05, 0.2, 0.0, 3.2, 0.06, 9), 0.045), (wandering(rng, -0.05, -0.1, 0.0, 2.2, 0.08, 7), 0.035)]
    climbed(growth, flat, stems, 152, "ivy", (0.24, 0.36), 40, "white", (0.06, 0.085), 0.08)


def wall_rose(growth):
    rng = growth.rng
    stems = [(wandering(rng, 0.0, 0.17, 0.0, 3.45, 0.07, 10), 0.055), (wandering(rng, -0.03, -0.2, 0.0, 3.0, 0.06, 9), 0.045)]
    climbed(growth, flat, stems, 128, "briar", (0.24, 0.36), 38, "rose", (0.11, 0.15), 0.09)


def post_vine(growth, turn, fall):
    rng = growth.rng
    stems = [(wandering(rng, turn - 0.3, turn + 0.35, 0.02, 1.08, 0.03, 8), 0.035), (wandering(rng, turn + 0.05, turn - 0.05, 1.0, -fall, 0.05, 9), 0.03),
             (wandering(rng, turn - 0.12, turn + 0.12, 0.7, -fall * 0.6, 0.05, 7), 0.03)]
    climbed(growth, POST, stems, 138, "ivy", (0.17, 0.27), 18, "white", (0.05, 0.07), 0.05, -fall)


def bed(growth, kind, name, bloom_size):
    rng = growth.rng
    long, deep, high, wall = 0.6, 0.4, 0.3, 0.07
    growth.slab((-long, 0.0, -deep), (long, high, -deep + wall), "stone")
    for side in (-1, 1):
        low, top = sorted((side * long, side * (long - wall)))
        growth.slab((low, 0.0, -deep + wall), (top, high, 0.0), "stone")
    growth.slab((-long + wall, 0.0, -deep + wall), (long - wall, high - 0.05, 0.0), "soil", True)
    for i in range(110):
        x, z = -0.43 + 0.86 * ((i * 0.618) % 1.0), -rng.uniform(0.08, 0.3)
        turn = rng.uniform(0.0, math.tau)
        out = np.array((math.sin(turn), 0.0, -abs(math.cos(turn)) * 0.8 - 0.1))
        ground = lambda u, v, x=x, z=z, out=out: (np.array((x, high - 0.09, z)), np.array((-out[2], 0.0, out[0])), np.array((0.0, 1.0, 0.0)), out)
        growth.spray(ground, 0.0, 0.0, rng.uniform(-0.5, 0.5), rng.uniform(0.24, 0.42), name, (0.15, 0.9))
        if i % 3 == 0:
            tall = rng.uniform(0.14, 0.27)
            ground = lambda u, v, x=x, z=z, out=out, tall=tall: (np.array((x, high + tall - 0.08, z)) + out * 0.1, np.array((-out[2], 0.0, out[0])), np.array((0.0, 1.0, 0.0)), out)
            growth.bloom(ground, 0.0, 0.0, rng.uniform(*bloom_size), kind, (0.0, 0.05))


PARTS = {"green-pier-ivy": pier_ivy, "green-pier-rose": pier_rose, "green-wall-ivy": wall_ivy, "green-wall-rose": wall_rose,
         "green-post-a": lambda growth: post_vine(growth, 0.0, 0.9), "green-post-b": lambda growth: post_vine(growth, 0.06, 0.5),
         "green-bed-white": lambda growth: bed(growth, "white", "ivy", (0.06, 0.09)), "green-bed-rose": lambda growth: bed(growth, "rose", "briar", (0.1, 0.13))}


def grown(name, sheet):
    growth = Growth(name, sheet)
    PARTS[name](growth)
    return growth


def cutout(path):
    with open(path, "rb") as file:
        data = file.read()
    made = json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])["materials"][0]
    return made.get("alphaMode") == "MASK" and made.get("doubleSided", False)


def write(growth, folder, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    image = bpy.data.images.new(growth.name, WIDE, HIGH, alpha=True)
    image.pixels.foreach_set(growth.sheet.pixels[::-1].astype(np.float32).ravel())
    image.filepath_raw, image.file_format = os.path.join(folder, "leaves.png"), "PNG"
    image.save()
    growth.object(bpy.data.images.load(image.filepath_raw))
    path = os.path.join(out, growth.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True, export_image_format="AUTO", export_animations=False)
    if not cutout(path):
        raise ValueError("%s is not a two-sided cut-out" % path)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the living green of Rivendell's great house (docs/current/house-parts.md) and writes one GLB each")
    parser.add_argument("--out", required=True)
    parser.add_argument("--part", action="append", choices=sorted(PARTS))
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    pictures = loaded(LEAVES), loaded(FLOWERS)
    sheets = {kind: sheet_of(*pictures, kind) for kind in BLOOMS}
    with tempfile.TemporaryDirectory() as folder:
        for name in args.part or PARTS:
            growth = grown(name, sheets[kind_of(name)])
            write(growth, folder, args.out)
            print("rivendell_green: %s %d triangles" % (name, len(growth.faces)))


if __name__ == "__main__":
    main()
