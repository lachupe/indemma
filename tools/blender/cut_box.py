"""Removes the faces of a model that a separate part of the same place stands over (the user, 2026-11-24, on the Old Castle of the
Lone-lands: "Try", cutting the whole model's melted gate so the gatehouse made as its own part replaces it).

    $BLENDER_BIN -b --factory-startup -P tools/blender/cut_box.py -- \
        --input model.glb --output cut.glb --box X0 X1 Y0 Y1 Z0 Z1 [--box ...] [--boxes boxes.json]

The box is in the file's own glTF frame and metres (x, y up, z toward the model's front). Every face whose centre lies inside
any box is deleted (`--box` repeated, or `--boxes` a JSON list of [x0, x1, y0, y1, z0, z1]); nothing else changes (no decimation, no remesh, no fill). Give the box a little inside the part that
replaces it, so the cut edges stay hidden in that part. Never writes over the input (refuses the same path). Prints one line
starting "CUT_BOX" with the faces before and after.

This is the second exception to "never cut a generated model" (docs/current/model-process.md), after the base plate
(tools/blender/drop_plate.py). Keep the uncut source in keep/meshy.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import os
import sys

import bmesh
import bpy


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--box", type=float, nargs=6, action="append", default=[], metavar=("X0", "X1", "Y0", "Y1", "Z0", "Z1"))
    p.add_argument("--boxes", help="a JSON file: a list of [x0, x1, y0, y1, z0, z1]")
    a = write_guard.parse(p, argv)
    if a.boxes:
        import json
        with open(a.boxes) as handle:
            a.box += [[float(v) for v in b] for b in json.load(handle)]
    if not a.box:
        sys.exit("CUT_BOX needs a --box or --boxes")
    return a


def main():
    a = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.input)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    before = sum(len(o.data.polygons) for o in meshes)
    for ob in meshes:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        world = ob.matrix_world
        doomed = []
        for f in bm.faces:
            c = world @ f.calc_center_median()
            gx, gy, gz = c.x, c.z, -c.y        # Blender (Z up, -Y forward) to the glTF frame
            if any(x0 <= gx <= x1 and y0 <= gy <= y1 and z0 <= gz <= z1 for x0, x1, y0, y1, z0, z1 in a.box):
                doomed.append(f)
        bmesh.ops.delete(bm, geom=doomed, context="FACES")
        bm.to_mesh(ob.data)
        bm.free()
    after = sum(len(o.data.polygons) for o in meshes)
    print("CUT_BOX", os.path.basename(a.input), "| boxes", len(a.box), f"| faces {before} -> {after}")
    bpy.ops.export_scene.gltf(filepath=a.output, export_format="GLB")


if __name__ == "__main__":
    main()
