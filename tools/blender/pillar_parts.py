"""Cuts a pillar into its three parts, so that a tall column is its foot, its shaft repeated and its head, and not
one model stretched (the user's coordinator, 2026-10-09: under the Hall of Lore's 17 m the 4.2 m dwarven pillar's foot
block became a tall box).

    $BLENDER_BIN -b --factory-startup -P tools/blender/pillar_parts.py -- \
        --input pillar.glb --output-stem assets/wallkits/dwarven/pillar --foot 2.0 --shaft 2.05,3.35 --head 3.4

On a fitted pillar (glTF axes, its foot on y = 0). Writes <stem>-foot.glb (what stands under --foot), <stem>-shaft.glb
(the slice between the two heights of --shaft, a stretch where the shaft is plain and of one thickness, set down on
y = 0: it is stood on itself as often as the height wants) and <stem>-head.glb (what stands over --head, set down on
y = 0). The cuts are open: each part stands on the one under it. Prints each part's box.
"""
import argparse
import sys

import bmesh
import bpy


def part(source, low, high, output, shift=(0.0, 0.0)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=source)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in meshes:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        # Blender: Z up.
        if low is not None:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, low), plane_no=(0, 0, 1),
                                   clear_inner=True, clear_outer=False)
        if high is not None:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, high), plane_no=(0, 0, 1),
                                   clear_inner=False, clear_outer=True)
        for v in bm.verts:
            v.co.z -= low or 0.0
            v.co.x -= shift[0]
            v.co.y -= shift[1]
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
    zs = [v.co.z for o in meshes for v in o.data.vertices]
    xs = [v.co.x for o in meshes for v in o.data.vertices]
    ys = [v.co.y for o in meshes for v in o.data.vertices]
    if output is None:
        return ((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5)
    print("PART %s: %.2f high, x %.2f..%.2f" % (output.split("/")[-1], max(zs) - min(zs), min(xs), max(xs)))
    bpy.ops.export_scene.gltf(filepath=output, export_format="GLB", export_yup=True)
    return shift


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output-stem", required=True)
    p.add_argument("--foot", type=float, required=True)
    p.add_argument("--shaft", required=True)
    p.add_argument("--head", type=float, required=True)
    args = p.parse_args(argv)
    a, b = (float(v) for v in args.shaft.split(","))
    # All three about the shaft's own middle, so that the parts stand on one axis at x = z = 0 whatever lies round
    # the foot (a fallen block, a prop).
    shift = part(args.input, a, b, None)
    part(args.input, None, args.foot, args.output_stem + "-foot.glb", shift)
    part(args.input, a, b, args.output_stem + "-shaft.glb", shift)
    part(args.input, args.head, None, args.output_stem + "-head.glb", shift)


if __name__ == "__main__":
    main()
