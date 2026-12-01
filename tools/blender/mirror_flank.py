"""A plain wall from a wall that has something standing against its middle: its left flank and that flank's mirror.

    $BLENDER_BIN -b --factory-startup -P tools/blender/mirror_flank.py -- \
        --input wall-buttress.glb --output wall-plain.glb --cut 0.0

The Mannish stone wall's own model came twice with a smeared texture while the wall with a buttress came crisp
(docs/current/assets-and-models.md, "Semantic kits"): the plain wall is the buttress wall's left flank (everything left of
--cut, a share of the width from the middle, -0.5..0.5) beside its own mirror image, which meets it stone for stone
at the cut, so the seam shows as a symmetry and not as a break. The width is the model's again.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bmesh
import bpy
from mathutils import Matrix


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--cut", type=float, default=0.0)
    args = write_guard.parse(p, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = world
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    piece = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    xs = [v.co.x for v in piece.data.vertices]
    low, high = min(xs), max(xs)
    at = (low + high) * 0.5 + args.cut * (high - low)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(at, 0.0, 0.0), plane_no=(1.0, 0.0, 0.0),
                           clear_outer=True, clear_inner=False)
    bm.to_mesh(piece.data)
    bm.free()
    twin = piece.copy()
    twin.data = piece.data.copy()
    bpy.context.collection.objects.link(twin)
    # Mirrored in the cut's plane; the faces turned back out.
    twin.matrix_world = Matrix.Translation((2.0 * at, 0.0, 0.0)) @ Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0))
    bpy.ops.object.select_all(action="DESELECT")
    twin.select_set(True)
    bpy.context.view_layer.objects.active = twin
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(twin.data)
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    # Its far part beyond the model's own width is cut away, so the wall is as wide as it was.
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(high, 0.0, 0.0), plane_no=(1.0, 0.0, 0.0),
                           clear_outer=True, clear_inner=False)
    bm.to_mesh(twin.data)
    bm.free()
    piece.select_set(True)
    bpy.context.view_layer.objects.active = piece
    bpy.ops.object.join()
    print("MIRROR cut at %.3f of %.3f..%.3f" % (at, low, high))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=False, export_apply=True)


if __name__ == "__main__":
    main()
