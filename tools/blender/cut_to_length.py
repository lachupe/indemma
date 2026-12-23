"""Cuts a wall run to an exact length with a clean, closed end at both ends and stands it at an exact height.

    $BLENDER_BIN -b --factory-startup -P tools/blender/cut_to_length.py -- \
        --input wall.glb --output run.glb --from X0 --length 4.0 --height 6.0

X0 is where the kept piece starts along the model's own X (glTF frame, model units). The piece is cut at X0 and at the plane that
leaves --length metres once the whole piece is scaled to --height metres; the last bit of length is made by a stretch along X
alone (printed, within a few thousandths). Each cut plane is a true bisection of the triangles (UVs interpolated), and the open
section is closed by a flat cap of stone that spans the section's front to back outline at every height, its UVs on a plain stone
texel of the model's own texture. Prints one line starting "CUT_TO_LENGTH". Never writes over the input.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

BIN = 0.002


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--from", dest="start", type=float, required=True)
    p.add_argument("--length", type=float, default=4.0)
    p.add_argument("--height", type=float, default=6.0)
    return p.parse_args(argv)


def kept_height(bm, x0, x1):
    zs = [v.co.z for v in bm.verts if x0 - 1e-9 <= v.co.x <= x1 + 1e-9]
    return max(zs) - min(zs)


def stone_uv(bm, uvl, image):
    pix = np.array(image.pixels[:], np.float32).reshape(image.size[1], image.size[0], 4)[..., :3]
    luma = pix @ np.array([0.299, 0.587, 0.114], np.float32)
    big = sorted((f for f in bm.faces if abs(f.normal.y) > 0.9), key=lambda f: -f.calc_area())[:60]
    best = None
    for f in big:
        uv = sum((l[uvl].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
        i = int(uv.x * image.size[0])
        j = int(uv.y * image.size[1])
        if not (4 <= i < image.size[0] - 4 and 4 <= j < image.size[1] - 4):
            continue
        patch = luma[j - 4:j + 5, i - 4:i + 5]
        score = float(patch.std()) + abs(float(patch.mean()) - float(np.median(luma))) * 0.5
        if best is None or score < best[0]:
            best = (score, uv.copy())
    return best[1]


def cap(bm, uvl, x, outward, uv):
    verts = [v for v in bm.verts if abs(v.co.x - x) < 1e-5]
    bins = {}
    for v in verts:
        bins.setdefault(round(v.co.z / BIN), []).append(v)
    levels = sorted(bins)
    front = []
    back = []
    for k in levels:
        group = bins[k]
        front.append(min(group, key=lambda v: v.co.y))
        back.append(max(group, key=lambda v: v.co.y))
    ring = []
    for v in front + back[::-1]:
        if not ring or ring[-1] is not v:
            ring.append(v)
    if ring[0] is ring[-1]:
        ring.pop()
    ordered = []
    for v in ring:
        if v not in ordered:
            ordered.append(v)
    face = bm.faces.new(ordered)
    faces = bmesh.ops.triangulate(bm, faces=[face])["faces"]
    for f in faces:
        if f.normal.x * outward < 0:
            f.normal_flip()
        f.smooth = False
        for l in f.loops:
            l[uvl].uv = uv
    return len(faces)


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    ob = [x for x in bpy.data.objects if x.type == "MESH"][0]
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    uvl = bm.loops.layers.uv.active
    image = ob.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node.image
    uv = stone_uv(bm, uvl, image)
    x0 = a.start
    x1 = x0 + a.length / (a.height / 0.95)
    for _ in range(12):
        s = a.height / kept_height(bm, x0, x1)
        x1 = x0 + a.length / s
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x0, 0, 0), plane_no=(1, 0, 0), clear_inner=True, dist=1e-7)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x1, 0, 0), plane_no=(1, 0, 0), clear_outer=True, dist=1e-7)
    for v in bm.verts:
        if abs(v.co.x - x0) < 1e-5:
            v.co.x = x0
        elif abs(v.co.x - x1) < 1e-5:
            v.co.x = x1
    n0 = cap(bm, uvl, x0, -1, uv)
    n1 = cap(bm, uvl, x1, 1, uv)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    zs = [v.co.z for v in bm.verts]
    s = a.height / (max(zs) - min(zs))
    sx = a.length / ((x1 - x0) * s)
    mid = (x0 + x1) / 2
    zlo = min(zs)
    for v in bm.verts:
        v.co = Vector(((v.co.x - mid) * s * sx, v.co.y * s, (v.co.z - zlo) * s))
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
    xs = [v.co.x for v in ob.data.vertices]
    zs = [v.co.z for v in ob.data.vertices]
    ys = [v.co.y for v in ob.data.vertices]
    print("CUT_TO_LENGTH", {"from": x0, "to": round(x1, 5), "scale": round(s, 4), "stretch_x": round(sx, 5), "length": round(max(xs) - min(xs), 4),
                            "height": round(max(zs) - min(zs), 4), "depth": round(max(ys) - min(ys), 4), "cap_tris": [n0, n1], "faces": len(ob.data.polygons)})
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB")


main()
