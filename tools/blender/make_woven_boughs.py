"""Makes the floor of a tunnel woven of web among boughs: a seamless picture of thin branches laid over each other, matted with web.

    $BLENDER_BIN -b --factory-startup -P tools/blender/make_woven_boughs.py -- --bark Limb_Bark.png --web web.png --metres 13 --output DIR [--threads 2]

Rods with a few slow bends lie in layers over a square of --metres, thick ones below and twigs on top, most of them leaning one way as the lay of
the branches goes; every rod that crosses an edge is laid again on the far side, so the picture repeats without a seam. The bark picture wraps
each rod, and most carry a shoot or two. Sheets of spun web (--web: tools/pack_cave_stone.py web_maps(), its alpha the silk) hang between the
layers and lie thinner over the top ones. Rendered straight from
above into WovenBoughs_1K-JPG_Color.jpg (even light from everywhere, so the gaps are dark and no sun is baked in), _Displacement.jpg (height)
and _NormalGL.jpg (from that height): the names tools/pack_cave_stone.py reads.
"""
import argparse
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402

SIZE = 1024
SEED = 761
LAYERS = ((0.11, 0.17, 150, 0.0), (0.07, 0.11, 170, 0.12), (0.04, 0.06, 150, 0.24), (0.02, 0.03, 130, 0.3))
LEAN, SPREAD = 0.35, 0.6
FORKS = 3
WEBS = ((0.1, 1.3, 0.0), (0.33, 1.1, 0.37))
STRANDS = 3.0
DEEP = 0.46


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--bark", required=True)
    p.add_argument("--web", required=True)
    p.add_argument("--metres", type=float, default=13.0)
    p.add_argument("--threads", type=int, default=2)
    p.add_argument("--samples", type=int, default=48)
    p.add_argument("--output", required=True)
    return write_guard.parse(p, argv)


def rods(rng, side):
    """(spots, radii) of every rod, its middle inside the square."""
    out = []
    for thin, thick, count, height in LAYERS:
        for _ in range(count):
            r = rng.uniform(thin, thick)
            turn = rng.gauss(LEAN, SPREAD) if rng.random() < 0.7 else rng.uniform(0.0, math.pi)
            length = min(side * 0.9, r * rng.uniform(38.0, 70.0))
            way, across = Vector((math.cos(turn), math.sin(turn), 0.0)), Vector((-math.sin(turn), math.cos(turn), 0.0))
            at = Vector((rng.uniform(0.0, side), rng.uniform(0.0, side), height + rng.uniform(0.0, 0.05)))
            bend, phase, dip = rng.uniform(0.05, 0.12) * length, rng.uniform(0.0, 6.283), rng.uniform(-0.06, 0.06)
            n = 13
            spots = [at + way * length * (i / (n - 1) - 0.5) + across * (bend * math.sin(phase + 4.5 * i / (n - 1)) + rng.gauss(0.0, 0.007 * length))
                     + Vector((0.0, 0.0, dip * math.sin(phase + 5.0 * i / (n - 1)))) for i in range(n)]
            radii = [r * (1.0 - 0.6 * i / (n - 1)) * rng.uniform(0.9, 1.12) for i in range(n)]
            out.append((spots, radii))
            out.extend(fork(rng, spots, radii, length, i) for i in rng.sample(range(3, n - 2), rng.randint(1, FORKS)))
    return out


def fork(rng, spots, radii, length, i):
    """A side shoot leaving the rod at spot `i`, bending back toward the rod's own way."""
    ahead = (spots[i + 1] - spots[i - 1]).normalized()
    aside = Vector((-ahead.y, ahead.x, 0.0)) * rng.choice((-1.0, 1.0))
    reach, r, n = length * rng.uniform(0.15, 0.32), radii[i] * rng.uniform(0.45, 0.65), 6
    line = [spots[i] + ahead * reach * (k / (n - 1)) + aside * reach * 0.6 * (k / (n - 1)) ** 0.7
            + Vector((rng.gauss(0.0, 0.012 * reach), rng.gauss(0.0, 0.012 * reach), 0.04 * k / (n - 1))) for k in range(n)]
    return line, [r * (1.0 - 0.7 * k / (n - 1)) for k in range(n)]


def sheet(side, high, dense, shift, picture):
    """A sheet of spun web over the square at `high`, sagging and rising by whole waves so that it wraps; as clear as the web picture is dark."""
    n, wide = 97, side * 1.5
    spots = [(-side * 0.25 + wide * i / (n - 1), -side * 0.25 + wide * j / (n - 1)) for j in range(n) for i in range(n)]
    turn = 2.0 * math.pi / side
    rise = lambda x, y: 0.05 * math.sin(turn * (3 * x + 2 * y) + 9.0 * shift) * math.sin(turn * (2 * x - 4 * y)) + 0.03 * math.sin(turn * (7 * x + 5 * y))
    data = bpy.data.meshes.new("Web")
    data.from_pydata([(x, y, high + rise(x, y)) for x, y in spots], [], [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(n - 1) for i in range(n - 1)])
    uv = data.uv_layers.new(name="UVMap")
    for loop in data.loops:
        x, y = spots[loop.vertex_index]
        uv.data[loop.index].uv = (x / side + shift, y / side + shift * 0.6)
    made = shaded("Web", colour=(0.62, 0.62, 0.6, 1.0))
    nodes, links = made.node_tree.nodes, made.node_tree.links
    image, strands, curve = nodes.new("ShaderNodeTexImage"), nodes.new("ShaderNodeMath"), nodes.new("ShaderNodeMath")
    image.image = bpy.data.images.load(picture, check_existing=True)
    image.image.alpha_mode = "CHANNEL_PACKED"
    strands.operation, curve.operation, curve.use_clamp = "POWER", "MULTIPLY", True
    strands.inputs[1].default_value, curve.inputs[1].default_value = STRANDS, dense
    links.new(image.outputs["Alpha"], strands.inputs[0])
    links.new(strands.outputs["Value"], curve.inputs[0])
    links.new(curve.outputs["Value"], nodes["Principled BSDF"].inputs["Alpha"])
    data.materials.append(made)
    thing = bpy.data.objects.new("Web", data)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def wrapped(items, side):
    for spots, radii in items:
        reach = max(radii)
        xs, ys = [p.x for p in spots], [p.y for p in spots]
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if max(xs) + i * side + reach > 0.0 and min(xs) + i * side - reach < side and max(ys) + j * side + reach > 0.0 and min(ys) + j * side - reach < side:
                    yield [p + Vector((i * side, j * side, 0.0)) for p in spots], radii


def curves(name, items, side, material, rounds):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions, data.bevel_depth, data.bevel_resolution, data.resolution_u = "3D", 1.0, rounds, 3
    for spots, radii in wrapped(items, side):
        line = data.splines.new("NURBS")
        line.points.add(len(spots) - 1)
        line.use_endpoint_u, line.order_u = True, 3
        for point, spot, r in zip(line.points, spots, radii, strict=True):
            point.co, point.radius = (*spot, 1.0), r
    data.materials.append(material)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, data))


def shaded(name, colour=None, picture=None):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    shade = nodes["Principled BSDF"]
    shade.inputs["Roughness"].default_value = 1.0
    if picture is None:
        shade.inputs["Base Color"].default_value = colour
        return made
    image, place, spot, tone = (nodes.new(k) for k in ("ShaderNodeTexImage", "ShaderNodeMapping", "ShaderNodeTexCoord", "ShaderNodeHueSaturation"))
    image.image = bpy.data.images.load(picture)
    place.inputs["Scale"].default_value = (3.0, 1.0, 1.0)
    links.new(spot.outputs["UV"], place.inputs["Vector"])
    links.new(place.outputs["Vector"], image.inputs["Vector"])
    links.new(image.outputs["Color"], tone.inputs["Color"])
    tone.inputs["Value"].default_value, tone.inputs["Saturation"].default_value = 2.1, 0.8
    links.new(tone.outputs["Color"], shade.inputs["Base Color"])
    return made


def main():
    a = arguments()
    side = a.metres
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rng = random.Random(SEED)
    curves("Boughs", rods(rng, side), side, shaded("Bark", picture=os.path.abspath(a.bark)), 3)
    webs = [sheet(side, *w, os.path.abspath(a.web)) for w in WEBS]
    bpy.ops.mesh.primitive_plane_add(size=side * 3.0, location=(side / 2.0, side / 2.0, -0.12))
    bpy.context.object.data.materials.append(shaded("Under", colour=(0.012, 0.010, 0.008, 1.0)))
    scene = bpy.context.scene
    scene.render.engine, scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = "CYCLES", "CPU", a.samples, True
    scene.cycles.diffuse_bounces = 0
    scene.render.threads_mode, scene.render.threads = "FIXED", a.threads
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Sky")
    scene.world, world.use_nodes = world, True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
    lens = bpy.data.cameras.new("Above")
    lens.type, lens.ortho_scale, lens.clip_end = "ORTHO", side, 20.0
    eye = bpy.data.objects.new("Above", lens)
    eye.location = (side / 2.0, side / 2.0, 5.0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    os.makedirs(a.output, exist_ok=True)
    base = os.path.join(a.output, "WovenBoughs_1K-JPG_")
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 95
    scene.render.filepath = base + "Color.jpg"
    bpy.ops.render.render(write_still=True)
    for web in webs:
        bpy.data.objects.remove(web)
    tops(side, base)


def tops(side, base):
    """The height picture, by a ray straight down at every point, and the normals from it (both wrap)."""
    graph = bpy.context.evaluated_depsgraph_get()
    scene = bpy.context.scene
    high = np.zeros((SIZE, SIZE), np.float32)
    for row in range(SIZE):
        for col in range(SIZE):
            hit, spot, *_ = scene.ray_cast(graph, Vector(((col + 0.5) * side / SIZE, (row + 0.5) * side / SIZE, 4.0)), Vector((0.0, 0.0, -1.0)))
            high[row, col] = spot.z if hit else -0.12
    level = np.clip((high + 0.12) / (DEEP + 0.12), 0.0, 1.0)
    gx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * SIZE / (2.0 * side)
    gy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * SIZE / (2.0 * side)
    normal = np.stack([-gx, -gy, np.ones_like(high)], -1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    for name, picture in (("Displacement", np.repeat(level[..., None], 3, -1)), ("NormalGL", normal * 0.5 + 0.5)):
        image = bpy.data.images.new(name, SIZE, SIZE)
        image.colorspace_settings.name = "Non-Color"
        image.pixels = np.concatenate([picture, np.ones((SIZE, SIZE, 1), np.float32)], -1).astype(np.float32).ravel()
        image.filepath_raw, image.file_format = base + name + ".jpg", "JPEG"
        image.save()
    print("WOVEN", {"mean_height": round(float(level.mean()), 3), "bare": round(float((high < -0.1).mean()), 3)})


if __name__ == "__main__":
    main()
