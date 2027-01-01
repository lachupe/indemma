"""What is seen through the holes over the gate of Fornost (17857): the cobbled passage between gate and portcullis (3855) by torchlight.
Usage: blender -b --factory-startup -P tools/blender/gate_glimpse.py -- --out PICTURE.png [--packs FOLDER]"""
import argparse
import itertools
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
WIDE, DEEP = 2.2, 1.0
EYE, SHAFT, FALL = 1.9, 0.55, 4.4
COBBLES, WALL = ("ground/ground_albedo_height.webp", 1024, 20), ("house_materials/house_albedo_height.webp", 1024, 0)


def given():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--packs", type=Path, default=ROOT / "assets")
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1:])


def layer(packs, name, size, index):
    sheet = bpy.data.images.load(str(packs / name))
    sheet.alpha_mode = "CHANNEL_PACKED"
    wide, high = sheet.size
    texels = np.empty(wide * high * 4, np.float32)
    sheet.pixels.foreach_get(texels)
    rows = texels.reshape(high, wide, 4)[::-1]
    across, down = index % (wide // size), index // (wide // size)
    field = rows[down * size:(down + 1) * size, across * size:(across + 1) * size][::-1]
    out = []
    for part, space in ((field[..., :3], "sRGB"), (np.repeat(field[..., 3:], 3, 2), "Non-Color")):
        image = bpy.data.images.new(f"{name}-{space}", size, size)
        image.colorspace_settings.name = space
        image.pixels.foreach_set(np.concatenate([part, np.ones((size, size, 1), np.float32)], 2).ravel())
        image.pack()
        out.append(image)
    return out


def stone(name, pictures, metres, tint, relief, rough):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    shade = nodes["Principled BSDF"]
    shade.inputs["Roughness"].default_value = rough
    place, spread = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeMapping")
    spread.inputs["Scale"].default_value = (1 / metres,) * 3
    links.new(place.outputs["Object"], spread.inputs[0])
    seen = []
    for picture in pictures:
        read = nodes.new("ShaderNodeTexImage")
        read.image, read.projection, read.projection_blend = picture, "BOX", 0.1
        links.new(spread.outputs[0], read.inputs[0])
        seen.append(read)
    mix = nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value, mix.inputs[7].default_value = 1.0, (*tint, 1.0)
    links.new(seen[0].outputs[0], mix.inputs[6])
    links.new(mix.outputs[2], shade.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = relief
    links.new(seen[1].outputs[0], bump.inputs["Height"])
    links.new(bump.outputs[0], shade.inputs["Normal"])
    return made


def slab(low, high, material):
    bpy.ops.mesh.primitive_cube_add(location=[(a + b) / 2 for a, b in zip(low, high, strict=True)])
    made = bpy.context.object
    made.scale = [(b - a) / 2 for a, b in zip(low, high, strict=True)]
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=True)
    made.data.materials.append(material)


def light(kind, at, power, colour, size):
    lamp = bpy.data.lights.new(kind, kind)
    lamp.energy, lamp.color, lamp.shadow_soft_size = power, colour, size
    held = bpy.data.objects.new(kind, lamp)
    held.location = at
    bpy.context.scene.collection.objects.link(held)


def main():
    args = given()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    cobbles = stone("cobbles", layer(args.packs, *COBBLES), 1.7, (0.8, 0.76, 0.7), 0.05, 0.62)
    wall = stone("wall", layer(args.packs, *WALL), 1.6, (0.5, 0.47, 0.42), 0.02, 0.9)
    slab((-9, -9, -FALL - 0.2), (9, 9, -FALL), cobbles)
    rng = random.Random(17857)
    x, z = WIDE / 2, DEEP / 2
    for level in range(2):
        top, low = -SHAFT * level / 2, -SHAFT * (level + 1) / 2 + 0.012
        for side in (-1, 1):
            cuts = [-x - 0.3, *sorted(rng.uniform(-0.15, 0.15) + c for c in (-0.55, 0.0, 0.55)), x + 0.3]
            for a, b in itertools.pairwise(cuts):
                off = rng.uniform(0.0, 0.018)
                slab((a + 0.006, min(side * (z - off), side * (z + 0.4)), low), (b - 0.006, max(side * (z - off), side * (z + 0.4)), top), wall)
            off = rng.uniform(0.0, 0.018)
            slab((min(side * (x - off), side * (x + 0.3)), -z, low), (max(side * (x - off), side * (x + 0.3)), z, top), wall)
    light("POINT", (-3.6, 1.5, -FALL + 2.1), 330, (1.0, 0.58, 0.25), 0.12)
    light("POINT", (4.2, -1.7, -FALL + 2.1), 170, (1.0, 0.62, 0.3), 0.12)
    light("POINT", (0.0, 0.0, EYE), 26, (1.0, 0.86, 0.7), 0.5)
    camera = bpy.data.cameras.new("eye")
    camera.sensor_width, camera.lens = 36.0, 36.0 * EYE / WIDE
    held = bpy.data.objects.new("eye", camera)
    held.location, held.rotation_euler = Vector((0, 0, EYE)), (0, 0, 0)
    scene.collection.objects.link(held)
    scene.camera = held
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.seed, scene.cycles.use_denoising = 256, 1, False
    scene.render.resolution_x, scene.render.resolution_y = 1056, math.ceil(1056 * DEEP / WIDE)
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.filepath = str(args.out.resolve())
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
