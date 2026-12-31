import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "props")
CRAG = "meshy-urgent/Crest_Overhang_Crag.glb"
CHUNK = "meshy-lcplants/Boulder_Small_B.glb"
SLAB = "meshy-models-1121/Rock_Flat_Slab.glb"
BLOCK = "meshy-lcplants/Boulder_Mid_B.glb"


def source(rel, triangles):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, rel))
    made = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in made if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.data.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    weld = bmesh.new()
    weld.from_mesh(obj.data)
    bmesh.ops.remove_doubles(weld, verts=weld.verts, dist=0.001)
    weld.to_mesh(obj.data)
    weld.free()
    have = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if have > triangles:
        cut = obj.modifiers.new("cut", "DECIMATE")
        cut.ratio = triangles / have
        bpy.ops.object.modifier_apply(modifier="cut")
    points = [v.co for v in obj.data.vertices]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    middle = (low + high) / 2
    span = high - low
    obj.data.transform(Matrix.Diagonal((1 / span.x, 1 / span.y, 1 / span.z, 1)) @ Matrix.Translation(-middle))
    mesh = obj.data
    for o in [o for o in bpy.data.objects if o not in before]:
        bpy.data.objects.remove(o)
    return mesh


def put(parts, mesh, at, size, turn=(0.0, 0.0, 0.0)):
    copy = mesh.copy()
    copy.transform(Matrix.Translation(at) @ Euler(turn).to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1)))
    obj = bpy.data.objects.new("part", copy)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def cut_at(mesh, floor, ceiling=None):
    work = bmesh.new()
    work.from_mesh(mesh)
    planes = [(Vector((0, 0, floor)), Vector((0, 0, -1)))]
    if ceiling is not None:
        planes.append((Vector((0, 0, ceiling)), Vector((0, 0, 1))))
    for at, out in planes:
        bmesh.ops.bisect_plane(work, geom=work.verts[:] + work.edges[:] + work.faces[:], plane_co=at, plane_no=out, clear_outer=True)
    work.to_mesh(mesh)
    work.free()


def export(parts, out, name, ceiling=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    cut_at(obj.data, 0.0, ceiling)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, export_format="GLB",
                              export_image_format="JPEG", export_yup=True)
    low = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
    high = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]
    print("PIECE", name, "triangles", sum(len(p.vertices) - 2 for p in obj.data.polygons),
          "width", round(high[0] - low[0], 3), "height", round(high[2], 3), "depth", round(high[1] - low[1], 3),
          "materials", len(obj.data.materials))
    bpy.data.objects.remove(obj)


def rubble_slope(out, width=2.6, height=4.6, depth=4.0):
    random.seed(11)
    chunk = source(CHUNK, 64)
    parts = []
    rows, levels = 9, 0.62
    for row in range(rows):
        share = (row + 0.5) / rows
        y = -depth / 2 + depth * share
        top = height * share ** 1.1
        wide = width * (1.1 - 0.35 * share)
        layers = max(1, math.ceil(top / levels))
        for layer in range(layers):
            z = top - 0.22 - layer * levels
            count = 4 if layer == 0 else 2
            for k in range(count):
                x = -wide / 2 + wide * (k + 0.5) / count + random.uniform(-0.14, 0.14)
                size = random.uniform(0.62, 0.9) if layer == 0 else wide / count * random.uniform(1.15, 1.35)
                deep = random.uniform(0.6, 0.85) if layer == 0 else 0.95
                tall = random.uniform(0.4, 0.6) if layer == 0 else 0.85
                put(parts, chunk, Vector((x, y + random.uniform(-0.15, 0.15), max(z, 0.15))), (size, deep, tall),
                    (random.uniform(-0.35, 0.35), random.uniform(-0.35, 0.35), random.uniform(0, math.tau)))
    for k in range(9):
        size = random.uniform(0.22, 0.45)
        put(parts, chunk, Vector((random.uniform(-width / 2, width / 2), -depth / 2 + random.uniform(-0.3, 0.3), size * 0.28)),
            (size, size, size * 0.75), (0, 0, random.uniform(0, math.tau)))
    export(parts, out, "Way_Rubble_Climb")


def rock_face(out, width=2.4, height=4.6):
    random.seed(5)
    crag = source(CRAG, 900)
    shelf = source(BLOCK, 110)
    parts = []
    put(parts, crag, Vector((0, 0.22, height * 0.29)), (width, 0.75, height * 0.6))
    put(parts, crag, Vector((0.06, 0.3, height * 0.72)), (width * 0.9, 0.62, height * 0.56), (0, 0, 0.06))
    steps = 9
    for k in range(steps):
        z = 0.34 + k * (height - 0.55) / (steps - 1)
        x = (-0.42 if k % 2 == 0 else 0.34) + random.uniform(-0.1, 0.1)
        put(parts, shelf, Vector((x, -0.06 - 0.12 * (1 - z / height), z)), (random.uniform(0.6, 0.8), 0.5, 0.17),
            (random.uniform(-0.06, 0.06), random.uniform(-0.12, 0.12), random.uniform(-0.25, 0.25)))
    put(parts, shelf, Vector((-0.75, -0.3, 0.2)), (0.9, 0.7, 0.55), (0, 0, 0.4))
    put(parts, shelf, Vector((0.85, -0.22, 0.15)), (0.6, 0.55, 0.4), (0, 0, -0.5))
    export(parts, out, "Way_Rock_Face_Holds")


def tor(out, side=8.0, height=4.6):
    random.seed(3)
    crag = source(CRAG, 450)
    block = source(BLOCK, 120)
    slab = source(SLAB, 400)
    parts = []
    half = side / 2
    for quarter in range(4):
        turn = quarter * math.pi / 2
        spin = Matrix.Rotation(turn, 3, "Z")
        for along, wide, tall in ((-half * 0.42, side * 0.66, 1.16), (half * 0.45, side * 0.6, 1.1)):
            at = spin @ Vector((along, -half + 0.8, height * tall * 0.46))
            put(parts, crag, at, (wide, 1.7, height * tall), (0, 0, turn + random.uniform(-0.05, 0.05)))
    for x in (-1, 1):
        for y in (-1, 1):
            put(parts, block, Vector((x * (half - 1.0), y * (half - 1.0), height * 0.5)), (2.2, 2.2, height * 1.14),
                (0, 0, random.uniform(0, math.tau)))
    put(parts, slab, Vector((0, 0, height - 0.3)), (side * 1.12, side * 1.12, 0.6))
    steps = 8
    rise = height / steps
    for k in range(steps):
        top = rise * (k + 1)
        y = -half * 0.78 + (side * 0.8) * k / (steps - 1)
        level = top
        while level > 0.05:
            tall = min(1.15, level)
            put(parts, block, Vector((-half - 0.45 + random.uniform(-0.12, 0.12), y, level - tall * 0.5)),
                (random.uniform(1.3, 1.6), 1.25, tall * 1.15), (0, 0, random.uniform(-0.2, 0.2)))
            level -= tall * 0.9
    for k in range(9):
        size = random.uniform(0.6, 1.4)
        angle = random.uniform(-0.6, math.pi * 0.5 + 0.6) - math.pi * 0.25 * (k % 3)
        put(parts, block, Vector((math.cos(angle) * (half + 0.15), math.sin(angle) * (half + 0.15), size * 0.22)),
            (size, size * 0.9, size * 0.7), (0, 0, random.uniform(0, math.tau)))
    export(parts, out, "Rock_Tor_Flat_Top", height)


def main():
    out = sys.argv[sys.argv.index("--") + 1]
    for build in (rubble_slope, rock_face, tor):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        build(out)


main()
