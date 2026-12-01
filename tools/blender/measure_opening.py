"""Measures a doorway piece's clear opening (docs/current/assets-and-models.md, "Semantic kits"; the laptop's mossy
archway stood 0.67 m clear and nobody could pass).

    $BLENDER_BIN -b --factory-startup -P tools/blender/measure_opening.py -- --input gate.glb [--depth 0.6]

In glTF axes, the piece on its box (X across, Y up, Z through the wall): at every 0.25 m of height, rays are cast to
both sides from the middle of the opening, at seven depths through the wall within --depth of its middle, and the
narrowest pair is the clear width there. Prints a line a height ("OPENING y 1.50: -0.74 .. 0.76 = 1.50") and the
height of the crown over the middle.
"""
import argparse
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--depth", type=float, default=0.6)
    args = p.parse_args(argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    verts, polys = [], []
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[base + i for i in f.vertices] for f in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, polys)
    depths = [args.depth * (i - 3) / 3.0 for i in range(7)]
    y = 0.25
    while y < 4.5:
        left, right = -9.0, 9.0
        for d in depths:
            # Blender: X across, Z up, Y = -glTF z.
            origin = Vector((0.0, -d, y))
            for way in (-1.0, 1.0):
                hit = tree.ray_cast(origin, Vector((way, 0.0, 0.0)))
                x = hit[0].x if hit[0] is not None else way * 9.0
                if way < 0:
                    left = max(left, x)
                else:
                    right = min(right, x)
        print("OPENING y %.2f: %.2f .. %.2f = %.2f" % (y, left, right, right - left))
        y += 0.25
    crown = 9.0
    for d in depths:
        hit = tree.ray_cast(Vector((0.0, -d, 0.3)), Vector((0.0, 0.0, 1.0)))
        if hit[0] is not None:
            crown = min(crown, hit[0].z)
    print("OPENING crown over the middle: %.2f" % crown)


if __name__ == "__main__":
    main()
