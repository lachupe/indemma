"""Makes a wall's plain upper course from the wall itself: a level slice of it, where it is plain, stretched or stood
on itself to the wall's own height. A wall raised with its ceiling stacks a piece on the wall (RoomSides.raise_walls()),
and the wall's own piece repeats its footing, its rails or its coping up the wall, which reads as storeys (the
Towering Stable's timber band, 2026-10-09).

    $BLENDER_BIN -b --factory-startup -P tools/blender/wall_course.py -- \
        --input wall.glb --output wall-course.glb --slice 0.6,3.5 [--repeat 2]

On a fitted wall (glTF axes, its foot on y = 0). What lies between the two heights of --slice is kept and laid on the
wall's whole height: stretched (upright planks, big blocks), or with --repeat N stood on itself N times, every other
copy turned upside down so that the courses meet (small stones, which a stretch would draw tall).
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bmesh
import bpy


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--slice", required=True)
    p.add_argument("--repeat", type=int, default=1)
    args = write_guard.parse(p, argv)
    low, high = (float(v) for v in args.slice.split(","))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.objects.active = meshes[0]
    for o in meshes:
        o.select_set(True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    piece = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    top = max(v.co.z for v in piece.data.vertices)
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    everything = lambda: bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=everything(), plane_co=(0, 0, low), plane_no=(0, 0, 1), clear_inner=True)
    bmesh.ops.bisect_plane(bm, geom=everything(), plane_co=(0, 0, high), plane_no=(0, 0, 1), clear_outer=True)
    each = top / args.repeat
    for v in bm.verts:
        v.co.z = (v.co.z - low) / (high - low) * each
    for k in range(1, args.repeat):
        copy = bmesh.ops.duplicate(bm, geom=[f for f in bm.faces if all(v.co.z <= each + 1e-5 for v in f.verts)])
        made = [g for g in copy["geom"] if isinstance(g, bmesh.types.BMVert)]
        for v in made:
            v.co.z = (each - v.co.z if k % 2 == 1 else v.co.z) + k * each
        if k % 2 == 1:
            bmesh.ops.reverse_faces(bm, faces=[g for g in copy["geom"] if isinstance(g, bmesh.types.BMFace)])
    bm.to_mesh(piece.data)
    bm.free()
    piece.data.update()
    print("COURSE %.2f..%.2f of %.2f, %d times" % (low, high, top, args.repeat))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)


if __name__ == "__main__":
    main()
