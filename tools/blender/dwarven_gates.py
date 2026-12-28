import argparse
import math
import os
import random
import sys
import tempfile
from itertools import pairwise

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
KIT = os.path.join(ROOT, "assets", "wallkits", "dwarven")
SPAN, PIXELS, SIDE, FINE = 4.6, 2048, 1024, 256.0
COURSES = (0.49, 0.99, 1.635, 2.27, 2.885, 3.525, 3.92, 4.15)
CLEAR, CROWN, END, DEEP = 1.38, 3.45, 2.2, 0.7
STONES = ((1.13, 1.02, 1.15, 0.55), (1.68, 1.65, 1.32, 0.54), (1.12, 2.27, 1.28, 0.54), (2.34, 1.02, 1.15, 0.55))
GRANITE = (0.15, 2.0, 0.74, 1.4)
LIGHT_FROM = {"gate": (0.18, 3.53, 0.85, 0.18), "gate-ruined": (0.15, 3.4, 0.85, 0.2)}


def picture(name, folder, kit=KIT):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(kit, name + ".glb"))
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light, scene.display.shading.color_type = "FLAT", "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = PIXELS
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("plain")
    lens = bpy.data.cameras.new("eye")
    eye = bpy.data.objects.new("eye", lens)
    scene.collection.objects.link(eye)
    scene.camera = eye
    lens.type, lens.ortho_scale = "ORTHO", SPAN
    eye.location, eye.rotation_euler = (0.0, 20.0, 2.2), (math.pi / 2, 0.0, math.pi)
    path = os.path.join(folder, name + ".png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path)
    pixels = np.empty(PIXELS * PIXELS * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(PIXELS, PIXELS, 4)[::-1, :, :3]


def cut(sheet, x, y, wide, high):
    scale = PIXELS / SPAN
    rows = ((y + (np.arange(int(high * FINE)) + 0.5) / FINE) * scale).astype(int)
    columns = ((x + (np.arange(int(wide * FINE)) + 0.5) / FINE) * scale).astype(int)
    return sheet[np.ix_(rows, columns)]


def graded(patch, mean, contrast=1.0):
    return np.clip(mean + (patch - patch.mean((0, 1))) * contrast, 0.0, 1.0)


def weave(light, dark, wide, high, period):
    rows, columns = int(high * FINE), int(wide * FINE)
    y, x = np.mgrid[0:rows, 0:columns] / FINE
    lay = lambda patch: np.tile(patch, (math.ceil(rows / patch.shape[0]), math.ceil(columns / patch.shape[1]), 1))[:rows, :columns]
    out = lay(dark) * 0.72
    slope, half = 2 * high / period, 0.034
    lines = [(x + turn * (y - high / 2) / slope) / (period / 2) for turn in (1.0, -1.0)]
    first = (np.floor(lines[0]) + np.floor(lines[1])) % 2 == 0
    reach = [np.abs(line % 1.0 - 0.5) * period / 2 * slope / math.hypot(1.0, slope) for line in lines]
    for own, other, over in ((reach[0], reach[1], first), (reach[1], reach[0], ~first)):
        shown = (own < half) & (over | (other >= half))
        shadow = (own >= half) & (own < half + 0.014) & over
        tone = 0.74 + 0.36 * np.clip((half - own) / 0.012, 0.0, 1.0)
        under = np.where(~over & (other < half + 0.016), 0.72, 1.0)
        out[shadow] *= 0.62
        out[shown] = (lay(light) * (tone * under)[..., None])[shown]
    return np.clip(out, 0.0, 1.0)


def bent(patch, steep):
    down, right = np.gradient(patch.mean(2) * steep)
    normal = np.stack([-right, down, np.ones(down.shape)], 2)
    return normal / np.linalg.norm(normal, axis=2, keepdims=True) * 0.5 + 0.5


class Sheet:
    def __init__(self):
        self.pixels = np.full((SIDE, SIDE, 3), 0.4, np.float32)
        self.normals = None
        self.places = {}
        self.x = self.y = self.row = 0

    def put(self, kind, patch, steep=0.0):
        high, wide = patch.shape[:2]
        if self.x + wide + 8 > SIDE:
            self.x, self.y, self.row = 0, self.y + self.row, 0
        if self.y + high + 8 > SIDE:
            raise ValueError("no room for %s" % kind)
        self.pixels[self.y:self.y + high + 8, self.x:self.x + wide + 8] = np.pad(patch, ((4, 4), (4, 4), (0, 0)), "edge")
        if steep:
            if self.normals is None:
                self.normals = np.full((SIDE, SIDE, 3), (0.5, 0.5, 1.0), np.float32)
            self.normals[self.y:self.y + high + 8, self.x:self.x + wide + 8] = np.pad(bent(patch, steep), ((4, 4), (4, 4), (0, 0)), "edge")
        self.places.setdefault(kind, []).append((self.x + 4, self.y + 4, wide, high))
        self.x += wide + 8
        self.row = max(self.row, high + 8)


def sheet_of(ruined, folder):
    wall = picture("wall", folder)
    name = "gate-ruined" if ruined else "gate"
    gate = picture(name, folder)
    light = cut(gate, *LIGHT_FROM[name]).mean((0, 1))
    dark = cut(picture("gate", folder) if ruined else gate, *GRANITE)
    dark = graded(dark, dark.mean((0, 1)) * (light.mean() / 0.44 if ruined else 1.0) ** 0.5, 1.15)
    sheet = Sheet()
    stones = [cut(wall, *place) for place in STONES]
    sheet.put("dark", dark)
    sheet.put("dark", dark[::-1, ::-1])
    for stone in stones[:3]:
        sheet.put("light", graded(stone, light, 1.2))
    sheet.put("knot", weave(graded(stones[0], light, 1.2), dark, 0.6 * 2, 0.26, 0.3))
    sheet.put("stone", stones[1])
    return sheet


def settle(bm):
    bm.verts.index_update()
    spots = [tuple(round(x, 5) for x in v.co) for v in bm.verts]
    order = sorted(range(len(spots)), key=spots.__getitem__)
    rank = {old: new for new, old in enumerate(order)}
    rings = []
    for face in bm.faces:
        ring = [rank[v.index] for v in face.verts]
        first = ring.index(min(ring))
        rings.append(ring[first:] + ring[:first])
    bm.clear()
    verts = [bm.verts.new(spots[old]) for old in order]
    for ring in sorted(rings):
        bm.faces.new([verts[i] for i in ring])
    bm.verts.index_update()
    bm.normal_update()


class Gate:
    def __init__(self, name, sheet, ruined):
        self.name, self.sheet, self.ruined = name, sheet, ruined
        self.rng = random.Random(name)
        self.verts, self.faces, self.uvs = [], [], []

    def uv(self, corners, axes, kind):
        x, y, wide, high = self.rng.choice(self.sheet.places[kind])
        flat = [(c[axes[0]], c[axes[1]]) for c in corners]
        low = [min(p[i] for p in flat) for i in (0, 1)]
        reach = [max(p[i] for p in flat) - low[i] for i in (0, 1)]
        turned = kind != "knot" and reach[1] * FINE > high and reach[0] * FINE < reach[1] * FINE
        if turned:
            flat = [(b, a) for a, b in flat]
            low, reach = low[::-1], reach[::-1]
        scale = min(FINE, wide / max(reach[0], 1e-6), high / max(reach[1], 1e-6))
        free = [wide - reach[0] * scale, high - reach[1] * scale]
        shift = [self.rng.uniform(0.0, f) for f in free]
        return [((x + shift[0] + (p[0] - low[0]) * scale) / SIDE, 1.0 - (y + shift[1] + (reach[1] - p[1] + low[1]) * scale) / SIDE) for p in flat]

    def solid(self, bm, kind, front=None):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        start = len(self.verts)
        self.verts += [v.co.copy() for v in bm.verts]
        for face in bm.faces:
            normal = face.normal
            axis = max(range(3), key=lambda i: abs(normal[i]))
            axes = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[axis]
            worn = front if front and axis == 2 and abs(normal.z) > 0.99 else kind
            self.faces.append([start + v.index for v in face.verts])
            self.uvs.append(self.uv([v.co for v in face.verts], axes, worn))
        bm.free()

    def block(self, low, high, kind, chamfer=0.014, shape=None, chips=0, sway=1.0, front=None):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector([(low[i] + high[i]) / 2 + v.co[i] * (high[i] - low[i]) for i in range(3)])
            if shape:
                v.co = shape(v.co)
        if chamfer:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chamfer, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
        middle = Vector([(low[i] + high[i]) / 2 for i in range(3)])
        if self.ruined:
            for _ in range(chips):
                self.chip(bm, low, high)
            turn = Matrix.Translation(middle) @ Matrix.Rotation(self.rng.gauss(0.0, 0.006) * sway, 4, "Z") @ Matrix.Translation(-middle)
            bmesh.ops.transform(bm, matrix=turn, verts=bm.verts)
        self.solid(bm, kind, front)

    def chip(self, bm, low, high):
        rng = self.rng
        size = [high[i] - low[i] for i in range(3)]
        sign = [rng.choice((-1, 1)) for _ in range(3)]
        corner = Vector([high[i] if sign[i] > 0 else low[i] for i in range(3)])
        reach = [min(size[i] * 0.45, rng.uniform(0.05, 0.2)) for i in range(3)]
        points = [corner - Vector([sign[i] * reach[i] if i == k else 0.0 for i in range(3)]) for k in range(3)]
        normal = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
        if normal.dot(corner - points[0]) < 0.0:
            normal.negate()
        for at in (Vector((0, 0, 0)), normal * 0.02):
            tilt = Vector([rng.uniform(-0.25, 0.25) for _ in range(3)])
            aim = (normal + tilt).normalized()
            got = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=points[0] - at, plane_no=aim, clear_outer=True)
            rim = [e for e in got["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if rim:
                bmesh.ops.holes_fill(bm, edges=rim, sides=0)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
        settle(bm)

    def both(self, x0, x1, y0, y1, deep, kind, **more):
        for side in (-1, 1):
            low, high = sorted((side * x0, side * x1))
            self.block((low, y0, -deep), (high, y1, deep), kind, **more)

    def object(self, image, normals=None):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(v.x, -v.z, v.y) for v in self.verts], [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for face, uvs in zip(mesh.polygons, self.uvs, strict=True):
            for loop, uv in zip(face.loop_indices, uvs, strict=True):
                layer.data[loop].uv = uv
        made = bpy.data.materials.new("stone")
        made.use_nodes = True
        shader = made.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value, shader.inputs["Metallic"].default_value = 0.8, 0.0
        look = made.node_tree.nodes.new("ShaderNodeTexImage")
        look.image = image
        made.node_tree.links.new(look.outputs["Color"], shader.inputs["Base Color"])
        if normals:
            relief, bend = made.node_tree.nodes.new("ShaderNodeTexImage"), made.node_tree.nodes.new("ShaderNodeNormalMap")
            relief.image = normals
            made.node_tree.links.new(relief.outputs["Color"], bend.inputs["Color"])
            made.node_tree.links.new(bend.outputs["Normal"], shader.inputs["Normal"])
        mesh.materials.append(made)
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        bpy.context.view_layer.objects.active = thing
        thing.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50.0))
        weighted = thing.modifiers.new("weighted", "WEIGHTED_NORMAL")
        weighted.keep_sharp, weighted.weight = True, 100
        thing.modifiers.new("triangles", "TRIANGULATE").keep_custom_normals = True


def knot_run(gate, x0, x1, y0, y1, deep):
    count = max(1, round((x1 - x0) / 0.9))
    step = (x1 - x0) / count
    for i in range(count):
        gate.block((x0 + i * step, y0, -deep), (x0 + (i + 1) * step, y1, deep), "dark", chamfer=0.0, sway=0.0, front="knot")


def corbel(side, out):
    def shape(co):
        if co.y < out[0] + 0.01 and side * co.x < out[2]:
            co.x = side * (out[1] + 0.13)
        return co
    return shape


def gate(name, sheet, ruined):
    made = Gate(name, sheet, ruined)
    inner, frame = 1.72, 1.86
    made.both(frame - 0.03, END, 0.0, 0.34, 0.69, "dark", chips=1)
    for side in (-1, 1):
        x0, x1 = sorted((side * (frame - 0.02), side * END))
        knot_run(made, x0, x1, 0.38, 0.64, 0.63)
    made.both(frame - 0.02, END, 0.33, 0.39, 0.67, "light", chamfer=0.01)
    made.both(frame - 0.02, END, 0.63, 0.8, 0.67, "light", chips=1)
    for low, high in zip((0.8,) + COURSES[2:5], COURSES[2:6], strict=True):
        made.both(frame - 0.02, END, low + 0.003, high - 0.003, 0.64, "dark", chips=1)
    made.both(inner - 0.02, frame, 0.0, CROWN + 0.24, 0.675, "light", chamfer=0.02, sway=0.3, chips=2)
    for low, high in zip((0.7,) + COURSES[2:4], COURSES[2:5], strict=True):
        made.both(CLEAR + 0.005, inner - 0.06, low + 0.002, high - 0.002, 0.565, "light", chamfer=0.016, sway=0.0, chips=1)
    made.both(inner - 0.09, inner + 0.01, 0.0, CROWN + 0.02, 0.5, "dark", chamfer=0.0, sway=0.0)
    made.both(CLEAR, inner - 0.05, 0.0, 0.7, 0.61, "light", chamfer=0.022, sway=0.0, chips=1)
    for side in (-1, 1):
        broken = ruined and side < 0
        for low, high, reach in ((COURSES[4] - 0.01, 3.19, 1.2), (3.17, CROWN + 0.03, 1.02)):
            if broken and reach < 1.1:
                reach = 1.08
            x0, x1 = sorted((side * reach, side * (inner - 0.05)))
            made.block((x0, low, -0.59), (x1, high, 0.59), "light", 0.016, corbel(side, (low, reach, reach + 0.05)), chips=3 if broken else 1, sway=0.0)
    made.block((-inner - 0.01, CROWN, -0.58), (inner + 0.01, CROWN + 0.12, 0.58), "dark", 0.012, sway=0.0)
    for side in (-1, 1):
        x0, x1 = sorted((side * 0.2, side * (frame + 0.001)))
        made.block((x0, CROWN + 0.08, -0.672), (x1, CROWN + 0.24, 0.672), "light", 0.02, chips=1)
        x0, x1 = sorted((side * 0.2, side * END))
        knot_run(made, x0, x1, COURSES[5] + 0.15, COURSES[6] - 0.01, 0.63)
        x0, x1 = sorted((side * (frame - 0.02), side * END))
        made.block((x0, COURSES[5], -0.655), (x1, CROWN + 0.24, 0.655), "light", 0.012)
    edges = (-END, -1.3, -0.42, 0.5, 1.42, END)
    for i, (x0, x1) in enumerate(pairwise(edges)):
        low, high = COURSES[6] - 0.02, COURSES[7]
        made.block((x0 + 0.003, low, -0.66), (x1 - 0.003, high, 0.66), "dark", 0.018, chips=3 if i == 1 else 1, sway=2.0 if i == 1 else 0.0)
    drop, lean = (0.045, 0.05) if ruined else (0.0, 0.0)

    def wedge(low, high, half_low, half_high):
        def shape(co):
            share = (co.y - low) / (high - low)
            half = half_low + (half_high - half_low) * share
            x, y = math.copysign(half, co.x), co.y - drop
            return Vector((x * math.cos(lean) - (y - 3.7) * math.sin(lean), 3.7 + x * math.sin(lean) + (y - 3.7) * math.cos(lean), co.z))
        return shape

    made.block((-0.3, CROWN + 0.006, -0.69), (0.3, 4.06, 0.69), "light", 0.02, wedge(CROWN + 0.006, 4.06, 0.27, 0.4), sway=0.0)
    made.block((-0.2, CROWN + 0.1, -0.695), (0.2, 3.97, 0.695), "dark", 0.006, wedge(CROWN + 0.1, 3.97, 0.19, 0.285), sway=0.0)
    for low, high, half_low, half_high in ((3.62, 3.655, 0.13, 0.13), (3.69, 3.79, 0.05, 0.05), (3.79, 3.92, 0.13, 0.012)):
        made.block((-0.1, low, -DEEP), (0.1, high, DEEP), "light", 0.003, wedge(low, high, half_low, half_high), sway=0.0)
    return made


def pictured(name, pixels, folder, colours="sRGB"):
    image = bpy.data.images.new(name, SIDE, SIDE, is_data=colours != "sRGB")
    image.pixels.foreach_set(np.concatenate([pixels[::-1], np.ones((SIDE, SIDE, 1), np.float32)], 2).astype(np.float32).ravel())
    image.filepath_raw, image.file_format = os.path.join(folder, name + ".png"), "PNG"
    image.save()
    loaded = bpy.data.images.load(image.filepath_raw)
    loaded.colorspace_settings.name = colours
    return loaded


def modelled(build, name, sheet):
    part = Gate(name, sheet, False)
    build[name][0](part)
    return part


def write(name, sheet, folder, out, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone = pictured("stone", sheet.pixels, folder)
    normals = pictured("relief", sheet.normals, folder, "Non-Color") if sheet.normals is not None else None
    made = build(sheet)
    made.object(stone, normals)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", export_apply=True, export_yup=True,
                              export_image_format="JPEG", export_image_quality=90, export_animations=False)
    return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Models the dwarven kit's wide doorways in the stone of its own walls (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    for name, ruined in (("gate-wide", False), ("gate-wide-ruined", True)):
        with tempfile.TemporaryDirectory() as folder:
            made = write(name, sheet_of(ruined, folder), folder, args.out, lambda sheet, name=name, ruined=ruined: gate(name, sheet, ruined))
            print("dwarven_gates: %s %d triangles" % (name, sum(len(face) - 2 for face in made.faces)))


if __name__ == "__main__":
    main()
