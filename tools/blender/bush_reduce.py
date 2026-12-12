"""A reduced copy of a bush model for hedges, distance and the Light setting (the bushes record, NatureKit.BUSH_LODS).

Run headless, at the machine's NICE:

    $BLENDER_BIN -b --factory-startup -P tools/blender/bush_reduce.py -- \
        --input assets/props/meshy-rustic/Rustic_Bush_A.glb --output assets/props/meshy-rustic-lod/Rustic_Bush_A_Lod.glb \
        --tris 650

Decimates the model (collapse, its UVs kept) to about --tris triangles and writes its geometry only: positions, normals
and texture coordinates, in exactly the frame of the source (no node moved or scaled, nothing re-centred), and no
image (export_image_format NONE). NatureKit draws a reduced copy in its source's own material, read from the source,
so the copy carries no texture of its own and lines up with its source vertex for vertex where the game appends it to
the source as its level of detail (NatureMeshes.with_lod()).

Prints one line starting "BUSH " with a JSON object: input, output, triangles before and after, the bounds of each.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import sys

import bpy


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--tris", type=int, default=650, help="about this many triangles")
    p.add_argument("--weld", type=float, default=0.0,
                   help="join vertices closer than this (model units) before decimating: Meshy's seams (0.0005 for the rustic bushes)")
    return write_guard.parse(p, argv)


def bounds():
    points = [ob.matrix_world @ v.co for ob in bpy.data.objects if ob.type == "MESH" for v in ob.data.vertices]
    return [[round(min(p[i] for p in points), 5) for i in range(3)], [round(max(p[i] for p in points), 5) for i in range(3)]]


def triangles():
    return sum(len(poly.vertices) - 2 for ob in bpy.data.objects if ob.type == "MESH" for poly in ob.data.polygons)


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    report = {"input": args.input, "output": args.output, "before": triangles(), "bounds_before": bounds()}
    meshes = [ob for ob in bpy.data.objects if ob.type == "MESH"]
    if args.weld:
        # Meshy splits its vertices along every texture seam: unwelded, each triangle is an island's border to the collapse,
        # which then keeps loose shards (the user, 2026-10-25: "burned by the fire"). Welded first (UVs stay per corner), it
        # collapses a closed surface.
        for ob in meshes:
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.mesh.remove_doubles(threshold=args.weld)
            bpy.ops.object.mode_set(mode="OBJECT")
    have = report["before"]
    for ob in meshes:
        if have > args.tris:
            bpy.context.view_layer.objects.active = ob
            modifier = ob.modifiers.new("decimate", "DECIMATE")
            modifier.decimate_type = "COLLAPSE"
            modifier.ratio = args.tris / have
            modifier.use_collapse_triangulate = True
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    report["after"] = triangles()
    report["bounds_after"] = bounds()
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_skins=False, export_animations=False,
                              export_yup=True, export_apply=False, export_image_format="NONE", export_materials="EXPORT")
    print("BUSH " + json.dumps(report))


if __name__ == "__main__":
    main()
