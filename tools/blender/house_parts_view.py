import argparse
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
import bpy  # noqa: E402
from mathutils import Euler, Matrix, Vector

from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
PACK = os.path.join(ROOT, "assets", "house_materials")
TABLE = os.path.join(ROOT, "data", "house_kit", "materials.json")


def linear(code):
    values = [int(code[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values]


class Look:
    def __init__(self):
        with open(TABLE, encoding="utf-8") as handle:
            self.doc = json.load(handle)
        self.pictures = {}
        self.made = {}

    def picture(self, name, colour):
        if name not in self.pictures:
            image = bpy.data.images.load(os.path.join(PACK, name))
            image.alpha_mode = "CHANNEL_PACKED"
            image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
            self.pictures[name] = image
        return self.pictures[name]

    def material(self, kind, colour="", projected=False):
        key = (kind, colour, projected)
        if key in self.made:
            return self.made[key]
        row = self.doc["materials"][kind]
        made = bpy.data.materials.new("|".join(map(str, key)))
        made.use_nodes = True
        tree = made.node_tree
        shader = tree.nodes["Principled BSDF"]
        tint = linear(colour or row.get("tint") or row["colour"])
        shader.inputs["Roughness"].default_value = max(0.6, row["rough"])
        self.made[key] = made
        if "layer" not in row:
            shader.inputs["Base Color"].default_value = (*tint, 1.0)
            return made
        ids = [layer["id"] for layer in self.doc["layers"]]
        at, columns = ids.index(row["layer"]), self.doc["pack"]["columns"]
        rows = math.ceil(len(ids) / columns)
        place = tree.nodes.new("ShaderNodeUVMap" if not projected else "ShaderNodeTexCoord")
        source = place.outputs["UV" if not projected else "Object"]
        if projected:
            source = self.boxed(tree, source)
        scaled = tree.nodes.new("ShaderNodeVectorMath")
        scaled.operation = "SCALE"
        scaled.inputs["Scale"].default_value = 1.0 / row["metres"]
        tree.links.new(source, scaled.inputs[0])
        turned = scaled.outputs[0]
        if kind in ("timber", "ridge", "shutter") and not projected:
            turn = tree.nodes.new("ShaderNodeVectorRotate")
            turn.inputs["Angle"].default_value = math.pi / 2
            tree.links.new(turned, turn.inputs["Vector"])
            turned = turn.outputs[0]
        wrapped = tree.nodes.new("ShaderNodeVectorMath")
        wrapped.operation = "FRACTION"
        tree.links.new(turned, wrapped.inputs[0])
        fitted = tree.nodes.new("ShaderNodeVectorMath")
        fitted.operation = "MULTIPLY_ADD"
        fitted.inputs[1].default_value = (0.998 / columns, 0.998 / rows, 0)
        fitted.inputs[2].default_value = ((at % columns + 0.001) / columns, 1.0 - (at // columns + 1 - 0.001) / rows, 0)
        tree.links.new(wrapped.outputs[0], fitted.inputs[0])
        colours = tree.nodes.new("ShaderNodeTexImage")
        colours.image = self.picture(self.doc["pack"]["albedo"], True)
        tree.links.new(fitted.outputs[0], colours.inputs["Vector"])
        shade = tree.nodes.new("ShaderNodeVertexColor")
        product = tree.nodes.new("ShaderNodeVectorMath")
        product.operation = "MULTIPLY"
        tree.links.new(colours.outputs["Color"], product.inputs[0])
        product.inputs[1].default_value = tint
        last = tree.nodes.new("ShaderNodeVectorMath")
        last.operation = "MULTIPLY"
        tree.links.new(product.outputs[0], last.inputs[0])
        if projected:
            last.inputs[1].default_value = (1, 1, 1)
        else:
            tree.links.new(shade.outputs["Color"], last.inputs[1])
        tree.links.new(last.outputs[0], shader.inputs["Base Color"])
        bump = tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.5
        bump.inputs["Distance"].default_value = 0.02 * row["bump"]
        tree.links.new(colours.outputs["Alpha"], bump.inputs["Height"])
        tree.links.new(bump.outputs[0], shader.inputs["Normal"])
        return made

    @staticmethod
    def boxed(tree, source):
        split = tree.nodes.new("ShaderNodeSeparateXYZ")
        tree.links.new(source, split.inputs[0])
        geometry = tree.nodes.new("ShaderNodeNewGeometry")
        normal = tree.nodes.new("ShaderNodeSeparateXYZ")
        tree.links.new(geometry.outputs["Normal"], normal.inputs[0])
        across = []
        for axis in (0, 1, 2):
            size = tree.nodes.new("ShaderNodeMath")
            size.operation = "ABSOLUTE"
            tree.links.new(normal.outputs[axis], size.inputs[0])
            over = tree.nodes.new("ShaderNodeMath")
            over.operation = "GREATER_THAN"
            over.inputs[1].default_value = 0.6
            tree.links.new(size.outputs[0], over.inputs[0])
            across.append(over.outputs[0])
        u, v = tree.nodes.new("ShaderNodeMix"), tree.nodes.new("ShaderNodeMix")
        for mix, factor, a, b in ((u, across[0], 0, 1), (v, across[2], 2, 1)):
            tree.links.new(factor, mix.inputs["Factor"])
            tree.links.new(split.outputs[a], mix.inputs[2])
            tree.links.new(split.outputs[b], mix.inputs[3])
        joined = tree.nodes.new("ShaderNodeCombineXYZ")
        tree.links.new(u.outputs[0], joined.inputs[0])
        tree.links.new(v.outputs[0], joined.inputs[1])
        return joined.outputs[0]


def game(matrix):
    turn = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    return turn @ matrix @ turn.inverted()


def load(path, kinds, look, pose=None):
    if pose is None:
        pose = Matrix()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    for thing in set(bpy.data.objects) - before:
        if thing.type != "MESH":
            continue
        thing.data.transform(thing.matrix_world)
        thing.matrix_world = game(pose)
        for slot in thing.material_slots:
            kind = kinds.get(slot.material.name.split(".")[0], "timber")
            slot.material = look.material(*(kind if isinstance(kind, (list, tuple)) else (kind,)))


def studio(centre, span, turn, lift, out, size):
    scene = bpy.context.scene
    world = scene.world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.62, 0.8, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 3.6, 0.02
    sun.data.color = (1.0, 0.94, 0.84)
    sun.rotation_euler = Euler((math.radians(52), 0, math.radians(-22) + turn))
    scene.collection.objects.link(sun)
    lens = bpy.data.cameras.new("lens")
    lens.lens = 50
    camera = bpy.data.objects.new("camera", lens)
    scene.collection.objects.link(camera)
    away = Vector((math.sin(turn) * math.cos(lift), -math.cos(turn) * math.cos(lift), math.sin(lift)))
    middle = Vector((centre[0], -centre[2], centre[1]))
    camera.location = middle + away * span * 1.75
    camera.rotation_euler = (middle - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.threads_mode, scene.render.threads = "FIXED", 6
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 1.0
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = os.path.abspath(out)
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="One picture of a house part in the kit's own materials")
    parser.add_argument("--input", required=True, nargs="+")
    parser.add_argument("--kinds", default="{}", help="JSON: surface name to a material of materials.json, or [material, colour]")
    parser.add_argument("--out", required=True)
    parser.add_argument("--turn", type=float, default=28.0)
    parser.add_argument("--lift", type=float, default=16.0)
    args = parser.parse_args(argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    look = Look()
    for path in args.input:
        load(path, json.loads(args.kinds), look)
    bpy.context.view_layer.update()
    corners = [thing.matrix_world @ Vector(corner) for thing in bpy.data.objects if thing.type == "MESH" for corner in thing.bound_box]
    low = [min(c[i] for c in corners) for i in range(3)]
    high = [max(c[i] for c in corners) for i in range(3)]
    middle = [(a + b) / 2 for a, b in zip(low, high, strict=False)]
    studio((middle[0], middle[2], -middle[1]), max(b - a for a, b in zip(low, high, strict=False)), math.radians(args.turn), math.radians(args.lift), args.out, (640, 560))


if __name__ == "__main__":
    main()
