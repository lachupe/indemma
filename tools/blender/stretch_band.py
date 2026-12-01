"""Stretch one band of a model along an axis, and/or scale it along one axis, keeping every triangle (2026-11-12).

    $BLENDER_BIN -b --factory-startup -P tools/blender/stretch_band.py -- \
        --input piece.glb --output piece.glb [--profile] [--band LO:HI:NEWHI] [--scale AXIS=F,...]

For pieces whose plain parts are straight runs (columns, shafts, a deck's width): the user, 2026-11-12, on the Great
Causeway span whose columns came out short: "Can you just scale the linear parts a bit?". No cut, no remesh, no
decimate: vertices only move.

Axes are the game's (glTF): x, y up, z. `--band LO:HI:NEWHI` maps heights LO..HI linearly onto LO..NEWHI and lifts
everything above HI by NEWHI - HI (pick LO and HI inside a straight run, e.g. a column shaft between its foot and its
capital, so only that run's faces stretch). `--scale z=1.4` scales about the model's centre on that axis. `--profile`
prints how many vertices sit at each height (0.25 m bins), to find a band whose faces are straight. Prints one line
starting "STRETCH " with the new bounds.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import sys

import bpy

# The game's axis -> (Blender axis index, sign): glTF Y up is Blender Z, glTF Z is Blender -Y.
AXES = {"x": (0, 1.0), "y": (2, 1.0), "z": (1, -1.0)}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True)
    ap.add_argument("--output")
    ap.add_argument("--profile", action="store_true")
    ap.add_argument("--band")
    ap.add_argument("--scale", default="")
    args = write_guard.parse(ap, argv)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:  # world space, so the bands are in metres as the game sees them
        o.data.transform(o.matrix_world)
        o.matrix_world.identity()
    verts = [v for o in meshes for v in o.data.vertices]

    def lo_hi(i):
        vals = [v.co[i] for v in verts]
        return min(vals), max(vals)

    if args.profile:
        lo, hi = lo_hi(2)
        bins = {}
        for v in verts:
            bins[int((v.co[2] - lo) / 0.25)] = bins.get(int((v.co[2] - lo) / 0.25), 0) + 1
        for b in sorted(bins):
            print("PROFILE %6.2f %5d %s" % (lo + b * 0.25, bins[b], "#" * min(80, bins[b] // 10)))
    if args.band:
        lo, hi, new = (float(x) for x in args.band.split(":"))
        k = (new - lo) / (hi - lo)
        for v in verts:
            y = v.co[2]
            if y > hi:
                v.co[2] = y + new - hi
            elif y > lo:
                v.co[2] = lo + (y - lo) * k
    for part in filter(None, args.scale.split(",")):
        axis, f = part.split("=")
        i, _ = AXES[axis]
        a, b = lo_hi(i)
        mid = (a + b) / 2
        for v in verts:
            v.co[i] = mid + (v.co[i] - mid) * float(f)
    for o in meshes:
        o.data.update()
    size = [lo_hi(i) for i in (0, 2, 1)]
    print("STRETCH x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (size[0] + size[1] + (-size[2][1], -size[2][0])))
    if args.output:
        bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB")


if __name__ == "__main__":
    main()
