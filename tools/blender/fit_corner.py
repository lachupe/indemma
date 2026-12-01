"""Fit an L-shaped deck model to a cell by piecewise-linear maps of its footprint, keeping every triangle (2026-11-15).

    $BLENDER_BIN -b --factory-startup -P tools/blender/fit_corner.py -- \
        --input corner.glb --output fitted.glb --xmap -8,1.5,8:-8,-3.65,3.65 --zmap -8,-1,8:-3.65,3.65,8

Game axes (x, z; y up). `--xmap SRC:DST` lists knots, ascending, source then destination; positions between knots are
mapped linearly, outside the first or last knot by the end slope. The Great Causeway's corner (ks2-030, 16 x 16 m, its two
arms along the cell's edges) is moved so its arms run along the cell's middle like the span's (FEAT.120, the user,
2026-11-15: the L looked different from the straight pieces). No cut, no remesh, no decimate: vertices only move.
Prints one line starting "FIT " with the new bounds.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse, sys
import bpy


def knots(text):
    src, dst = text.split(":")
    return [float(v) for v in src.split(",")], [float(v) for v in dst.split(",")]


def mapped(v, ks):
    s, d = ks
    for i in range(len(s) - 1):
        if v <= s[i + 1] or i == len(s) - 2:
            return d[i] + (v - s[i]) * (d[i + 1] - d[i]) / (s[i + 1] - s[i])


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True)
    ap.add_argument("--output")
    ap.add_argument("--xmap")
    ap.add_argument("--zmap")
    args = write_guard.parse(ap, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        o.data.transform(o.matrix_world)
        o.matrix_world.identity()
    xm = knots(args.xmap) if args.xmap else None
    zm = knots(args.zmap) if args.zmap else None
    for o in meshes:
        for v in o.data.vertices:
            if xm: v.co[0] = mapped(v.co[0], xm)
            if zm: v.co[1] = -mapped(-v.co[1], zm)   # game z is Blender -Y
        o.data.update()
    xs = [v.co[0] for o in meshes for v in o.data.vertices]; zs = [-v.co[1] for o in meshes for v in o.data.vertices]
    print("FIT x %.2f..%.2f z %.2f..%.2f" % (min(xs), max(xs), min(zs), max(zs)))
    if args.output:
        bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB")


if __name__ == "__main__":
    main()
