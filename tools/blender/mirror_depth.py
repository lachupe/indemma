"""Makes a flat piece's two faces alike: the half behind its middle plane (glTF -Z side, or +Z with --keep front) and
that half's mirror image, for a leaf seen from both rooms whose one face came out wrong (the iron gate's front plate
had a pale smear; docs/current/assets-and-models.md, "Semantic kits").

    $BLENDER_BIN -b --factory-startup -P tools/blender/mirror_depth.py -- \
        --input leaf.glb --output leaf.glb [--keep front] [--at 0]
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
    p.add_argument("--keep", default="back", choices=["back", "front"])
    p.add_argument("--at", type=float, default=None,
                   help="the mirror plane's glTF z, where it is not the middle of the piece's box: a doorway whose face "
                        "carries spikes or rubble is mirrored about the middle of its WALL (0 after body_depth.py)")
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
    ys = [v.co.y for v in piece.data.vertices]
    at = (min(ys) + max(ys)) * 0.5 if args.at is None else -args.at
    # glTF +Z (the front) is Blender -Y: keeping the back keeps Blender y above the middle.
    normal = (0.0, -1.0, 0.0) if args.keep == "back" else (0.0, 1.0, 0.0)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0.0, at, 0.0), plane_no=normal,
                           clear_outer=True, clear_inner=False)
    bm.to_mesh(piece.data)
    bm.free()
    twin = piece.copy()
    twin.data = piece.data.copy()
    bpy.context.collection.objects.link(twin)
    twin.matrix_world = Matrix.Translation((0.0, 2.0 * at, 0.0)) @ Matrix.Diagonal((1.0, -1.0, 1.0, 1.0))
    bpy.ops.object.select_all(action="DESELECT")
    twin.select_set(True)
    bpy.context.view_layer.objects.active = twin
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(twin.data)
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(twin.data)
    bm.free()
    piece.select_set(True)
    bpy.context.view_layer.objects.active = piece
    bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=False, export_apply=True)
    print("MIRRORED the %s half about the middle plane" % args.keep)


if __name__ == "__main__":
    main()
