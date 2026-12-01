"""Blender: a variant of a rock-entrance GLB whose hollow is black (the source file is never changed).

    blender -b --python tools/meshy_kit/dark_hollow.py -- SOURCE.glb VARIANT.glb --eyes="x,y,z;x,y,z"

`eyes`: points inside the hollow, in the GLB's own (y up) units. A face is the hollow's when a ray from one of the eyes meets it
first: the walls, floor and roof seen from inside, never the rock's outside (a ray that leaves by the opening meets nothing). Those
faces' texture points are moved onto one black patch painted into an unused part of the model's own texture. The geometry, the other
faces and the rest of the picture stay as they are."""
import math
import sys

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
eyes = [tuple(float(v) for v in e.split(",")) for e in next(a.split("=", 1)[1] for a in args if a.startswith("--eyes=")).split(";")]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
mesh = obj.data
bm = bmesh.new()
bm.from_mesh(mesh)
bm.faces.ensure_lookup_table()
tree = BVHTree.FromBMesh(bm)
size = max(obj.dimensions)
seen = set()
n = 20000
for gx, gy, gz in eyes:
    eye = obj.matrix_world.inverted() @ Vector((gx, -gz, gy))      # the GLB's y up is Blender's z up
    for i in range(n):
        z = 1.0 - 2.0 * (i + 0.5) / n
        r = math.sqrt(1.0 - z * z)
        a = i * 2.399963
        hit = tree.ray_cast(eye, Vector((r * math.cos(a), r * math.sin(a), z)), size * 2.0)
        if hit[0] is not None:
            seen.add(hit[2])
for _round in range(2):                             # a small face between seen ones is the hollow's too
    more = set()
    for f in bm.faces:
        if f.index not in seen:
            near = [g.index for e in f.edges for g in e.link_faces if g is not f]
            if near and sum(1 for g in near if g in seen) >= max(len(near) - 1, 2):
                more.add(f.index)
    seen |= more
inner = sorted(seen)
print("dark_hollow: %d of %d faces are the hollow's (%d eyes)" % (len(inner), len(bm.faces), len(eyes)))
image = next(node.image for node in mesh.materials[0].node_tree.nodes if node.type == "TEX_IMAGE" and node.image)
w, h = image.size
uv = bm.loops.layers.uv.active
import numpy as np
res = 512                                           # the texture's used points, drawn at this size (each triangle a little fat)
mask = np.zeros((res, res), bool)
for f in bm.faces:
    p = np.array([[l[uv].uv.x * res, l[uv].uv.y * res] for l in f.loops][:3])
    x0, y0 = np.floor(p.min(0)).astype(int) - 1
    x1, y1 = np.ceil(p.max(0)).astype(int) + 1
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, res), min(y1, res)
    if x0 >= x1 or y0 >= y1:
        continue
    gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    (ax, ay), (bx, by), (cx_, cy_) = p
    det = (by - cy_) * (ax - cx_) + (cx_ - bx) * (ay - cy_)
    if abs(det) < 1e-9:
        mask[y0:y1, x0:x1] = True
        continue
    l1 = ((by - cy_) * (gx - cx_) + (cx_ - bx) * (gy - cy_)) / det
    l2 = ((cy_ - ay) * (gx - cx_) + (ax - cx_) * (gy - cy_)) / det
    edge = 1.5 / max(math.sqrt(abs(det)), 1e-6)
    mask[y0:y1, x0:x1] |= (l1 >= -edge) & (l2 >= -edge) & (1.0 - l1 - l2 >= -edge)
block = 6                                           # points of `res` the black patch is across
found = None
for by_ in range(0, res - block, 2):
    for bx_ in range(0, res - block, 2):
        if not mask[by_:by_ + block, bx_:bx_ + block].any():
            found = (bx_, by_)
            break
    if found:
        break
if not found:
    sys.exit("dark_hollow: no unused patch in the texture")
print("dark_hollow: texture %.0f%% used; the black patch at %s of %d" % (mask.mean() * 100, found, res))
k = w // res
pixels = np.array(image.pixels[:]).reshape(h, w, 4)
pixels[found[1] * k:(found[1] + block) * k, found[0] * k:(found[0] + block) * k] = (0.0, 0.0, 0.0, 1.0)
image.pixels[:] = pixels.ravel().tolist()
image.pack()
spot = Vector(((found[0] + block / 2) / res, (found[1] + block / 2) / res))
for index in inner:
    for loop in bm.faces[index].loops:
        loop[uv].uv = spot
bm.to_mesh(mesh)
bm.free()
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=False)
print("dark_hollow: wrote " + dst)
