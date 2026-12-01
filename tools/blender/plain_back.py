"""Makes a wall piece's back bare: every face that looks out of its back takes one plain texel of the piece's own rock,
so that a mark the model carried round to its back (the Red Eye on the orcs' wall: Meshy paints a daub on both faces of
a slab) is gone from it. The user, 2026-10-08: "the walls have sauron eyes on both sides, even if the wall is facing
outside (cave side)". A rough wall's back shows wherever the piece behind it does not cover it: over a ragged top,
between leaning pieces, from above.

    $BLENDER_BIN -b --factory-startup -P tools/blender/plain_back.py -- \
        --input wall.glb --output wall.glb [--within 60] [--texel u,v]

On a fitted piece (glTF axes: its carved face looks along -Z, its back along +Z). A face whose normal is within
--within degrees of +Z is the back's; its corners' UVs all go to one texel: --texel, or the grey of middle brightness
among a 24 x 24 sample of the texture (the rock, not a timber's brown, a bone's white or a daub's red).
Prints how many faces it took.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import sys

import bpy


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--within", type=float, default=60.0)
    p.add_argument("--texel", default="")
    args = write_guard.parse(p, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    uv = tuple(float(v) for v in args.texel.split(",")) if args.texel else None
    if uv is None:
        image = next((n.image for m in bpy.data.materials if m.use_nodes for n in m.node_tree.nodes
                      if n.type == "TEX_IMAGE" and n.image), None)
        greys = []
        if image is not None:
            w, h = image.size
            px = image.pixels[:]
            for i in range(24):
                for j in range(24):
                    x, y = int((i + 0.5) / 24 * w), int((j + 0.5) / 24 * h)
                    at = (y * w + x) * 4
                    if max(px[at:at + 3]) - min(px[at:at + 3]) < 0.02 and px[at + 3] > 0.5:
                        greys.append((px[at] + px[at + 1] + px[at + 2], ((i + 0.5) / 24, (j + 0.5) / 24)))
        greys.sort()
        uv = greys[len(greys) // 2][1] if greys else (0.5, 0.5)
    limit = math.cos(math.radians(args.within))
    taken = total = 0
    for o in meshes:
        layer = o.data.uv_layers.active
        for f in o.data.polygons:
            total += 1
            # glTF +Z is Blender -Y.
            if -f.normal.y > limit:
                taken += 1
                for li in f.loop_indices:
                    layer.data[li].uv = uv
        o.data.update()
    print("PLAIN %d of %d faces are the back's, on texel %.3f,%.3f" % (taken, total, uv[0], uv[1]))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)


if __name__ == "__main__":
    main()
