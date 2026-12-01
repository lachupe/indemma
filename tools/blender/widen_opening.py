"""Widens a doorway piece's opening without moving its ends: the middle strip |x| < --inner is spread to --clear, the
flanks squeezed between that and the piece's ends (docs/current/assets-and-models.md, "Semantic kits": a doorway's clear opening is what the leaf and the
figures are sized to; the timber doorway came 2.0 wide where the dungeon arch leaves 2.70).

    $BLENDER_BIN -b --factory-startup -P tools/blender/widen_opening.py -- \
        --input gate.glb --output gate.glb --inner 1.0 --clear 1.37 [--centre 0.07] [--lift 2.6,2.85]

Across (glTF X); depth stays, and heights too but for --lift. Prints the flanks' squeeze: under about 0.6 the posts read thin.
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
    p.add_argument("--inner", type=float, required=True, help="half the opening as modelled")
    p.add_argument("--clear", type=float, required=True, help="half the opening wanted")
    p.add_argument("--centre", type=float, default=0.0,
                   help="where the opening's middle is as modelled: moved to 0 first, both ends staying where they are "
                        "(the defiled dwarven doorway came 0.07 off its middle)")
    p.add_argument("--lift", default="",
                   help="FROM,TO: what lies under the height FROM is stretched up to TO, what lies over it squeezed "
                        "under the piece's top, which stays (an opening that came lower than its leaf)")
    args = write_guard.parse(p, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    end = max(abs((o.matrix_world @ v.co).x) for o in meshes for v in o.data.vertices)
    squeeze = (end - args.clear) / (end - args.inner)
    top = max((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
    lift = [float(v) for v in args.lift.split(",")] if args.lift else []
    for o in meshes:
        for v in o.data.vertices:
            x = v.co.x
            if args.centre != 0.0:
                # The middle to 0, each end kept: each side's stretch its own.
                x = (x - args.centre) * (end / (end - args.centre) if x >= args.centre else end / (end + args.centre))
            if lift:
                z = v.co.z
                v.co.z = z * lift[1] / lift[0] if z <= lift[0] else lift[1] + (z - lift[0]) * (top - lift[1]) / (top - lift[0])
            side = 1.0 if x >= 0.0 else -1.0
            v.co.x = x * args.clear / args.inner if abs(x) <= args.inner else side * (args.clear + (abs(x) - args.inner) * squeeze)
        o.data.update()
    print("WIDEN the opening %.2f -> %.2f wide, the flanks squeezed to %.2f" % (2 * args.inner, 2 * args.clear, squeeze))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=False, export_apply=True)


if __name__ == "__main__":
    main()
