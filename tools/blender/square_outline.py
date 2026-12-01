"""Fills a rough wall piece's outline out towards its box, so that pieces in a row close up: a rock wall's model comes
with a ragged outline (narrower towards its top, its top dipping at both ends), and a row of them reads as a row of
separate slabs with a notch at every joint (the orcs' hacked wall, seen in the game 2026-10-08).

    $BLENDER_BIN -b --factory-startup -P tools/blender/square_outline.py -- \
        --input fitted.glb --output wall.glb [--sides 0.85] [--top 0.6] [--bands 14] [--reach 0.9]

After fit_box.py (glTF axes: X across, Y up). The piece is read in --bands bands of height: in each, how far its
outline reaches to the left and to the right; the vertices within --reach of the outline are moved across, most at the outline and none at
--reach from it, so that the band reaches --sides of the way out to the box's ends (1 is a straight end, 0 leaves
it). Then the same across: in each band of width, how high the top reaches, and the vertices under it (within one and
a half --reach) are raised so that the band's top comes --top of the way up to the box's. Neighbouring bands are blended, so no step shows. The rock keeps its facets; a top left a little
uneven (--top under 1) keeps a natural wall's line from running level.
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
    p.add_argument("--sides", type=float, default=0.85)
    p.add_argument("--top", type=float, default=0.6)
    p.add_argument("--bands", type=int, default=14)
    p.add_argument("--reach", type=float, default=0.9, help="metres from the outline within which vertices move")
    args = write_guard.parse(p, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    points = [v.co for o in meshes for v in o.data.vertices]
    n = args.bands

    def blended(values, t):
        # `values` at the bands' middles, read at t in 0..1.
        at = min(max(t * n - 0.5, 0.0), n - 1.0)
        i = min(int(at), n - 2)
        return values[i] + (values[i + 1] - values[i]) * (at - i)

    def fill(values):
        # A band with no vertex takes its neighbours'.
        known = [v for v in values if v is not None]
        last = known[0]
        for i, v in enumerate(values):
            if v is None:
                values[i] = last
            last = values[i]
        return values

    # Blender: X across, Z up.
    x0, x1 = min(c.x for c in points), max(c.x for c in points)
    z0, z1 = min(c.z for c in points), max(c.z for c in points)
    left, right = [None] * n, [None] * n
    for c in points:
        i = min(int((c.z - z0) / (z1 - z0) * n), n - 1)
        left[i] = c.x if left[i] is None else min(left[i], c.x)
        right[i] = c.x if right[i] is None else max(right[i], c.x)
    left, right = fill(left), fill(right)
    for c in points:
        t = (c.z - z0) / (z1 - z0)
        a, b = blended(left, t), blended(right, t)
        # Only what lies within --reach of the outline moves, most at the outline itself: what stands further in (an
        # opening, a timber prop) stays where it is.
        c.x += (x0 - a) * args.sides * max(0.0, 1.0 - (c.x - a) / args.reach) + (x1 - b) * args.sides * max(0.0, 1.0 - (b - c.x) / args.reach)
    tops = [None] * n
    for c in points:
        i = min(int((c.x - x0) / (x1 - x0) * n), n - 1)
        tops[i] = c.z if tops[i] is None else max(tops[i], c.z)
    tops = fill(tops)
    for c in points:
        top = blended(tops, (c.x - x0) / (x1 - x0))
        c.z += (z1 - top) * args.top * max(0.0, 1.0 - (top - c.z) / (args.reach * 1.5))
    for o in meshes:
        o.data.update()
    print("SQUARE the ends reached %.2f..%.2f of the width at the narrowest band, the top %.2f of the height at the lowest"
          % (max(left) - x0, x1 - min(right), (min(tops) - z0) / (z1 - z0)))
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)
    print("SQUARE wrote", args.output)


if __name__ == "__main__":
    main()
