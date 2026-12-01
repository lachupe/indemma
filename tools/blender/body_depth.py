"""Lays a doorway piece's BODY on its depth, whatever sticks out of its face: a doorway with skulls on spikes or
rubble before it, fitted to its box by fit_box.py, has its wall squeezed thin and pushed back, because the box took
the spikes for the wall (the defiled dwarven doorway, 2026-10-08: a wall 0.8 thick in a side 1.4 thick).

    $BLENDER_BIN -b --factory-startup -P tools/blender/body_depth.py -- \
        --input fitted.glb --output gate.glb --body=-0.7,0.7 [--relief 0.35]

In glTF axes, the piece facing -Z. The body's face is found as the depth where most of the area that looks out of
the face lies (a histogram of the faces whose normal is within 25 degrees of -Z, by area); what lies behind it is
stretched onto --body, and what stands before it (the relief: spikes, skulls, fallen blocks) onto --relief metres
before the body's face. Prints the face it found and both scales.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bpy


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--body", required=True)
    p.add_argument("--relief", type=float, default=0.35)
    args = write_guard.parse(p, argv)
    front, back = (float(v) for v in args.body.split(","))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Blender: glTF -Z is +Y. The face looks along +Y; `d` below is glTF z = -y.
    zs = [-v.co.y for o in meshes for v in o.data.vertices]
    z0, z1 = min(zs), max(zs)
    bins = [0.0] * 60
    for o in meshes:
        for f in o.data.polygons:
            if f.normal.y > 0.9:
                at = int((-f.center.y - z0) / (z1 - z0) * 59.999)
                bins[at] += f.area
    face = z0 + (bins.index(max(bins)) + 0.5) / 60.0 * (z1 - z0)
    body = (back - front) / (z1 - face)
    relief = args.relief / (face - z0) if face - z0 > 1e-6 else 1.0
    print("BODY face at %.3f of %.3f..%.3f: the body x %.3f, the relief x %.3f" % (face, z0, z1, body, relief))
    for o in meshes:
        for v in o.data.vertices:
            z = -v.co.y
            z = front + (z - face) * (body if z >= face else relief)
            v.co.y = -z
        o.data.update()
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)
    print("BODY wrote", args.output)


if __name__ == "__main__":
    main()
