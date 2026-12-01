"""Squares up a wall piece that came leaning or tapered: Meshy reads a picture with a little perspective left in it as
a wall whose top is narrower than its foot, or whose courses run a few degrees off level (the defiled dwarven doorway
and the wall with chains, 2026-10-08). A piece fitted to its box as it is leaves wedges of daylight at its joints.

    $BLENDER_BIN -b --factory-startup -P tools/blender/straighten.py -- \
        --input finished.glb --output straight.glb

Before fit_box.py, for a piece of masonry (it reads the directions of the mesh's own edges, which a rock has not):
the roll is the length-weighted median slope of the edges within 12 degrees of level, seen from the front, and the
piece is sheared back by it (each vertex moved up or down by its place across: the uprights of such a piece stand
upright already, its courses alone run off level, so a turn would tip them); the taper is how the slope of the nearly upright edges grows with
their place across (a wall narrowing upward has its left edges leaning right and its right edges leaning left), and
every vertex is moved across so that upright edges stand upright. Prints both; a roll under 0.3 degrees and a taper
under 1 % of the width over the height are left alone.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import math
import sys

import bpy


def median(pairs):
    pairs.sort()
    total = sum(w for _, w in pairs)
    run = 0.0
    for value, weight in pairs:
        run += weight
        if run >= total * 0.5:
            return value
    return 0.0


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    args = write_guard.parse(p, argv)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Blender: X across, Z up, Y depth. An edge's slope seen from the front.
    def edges():
        for o in meshes:
            vs = o.data.vertices
            for e in o.data.edges:
                a, b = vs[e.vertices[0]].co, vs[e.vertices[1]].co
                yield a, b

    level = []
    for a, b in edges():
        dx, dz = b.x - a.x, b.z - a.z
        length = math.hypot(dx, dz)
        if length > 0.02 and abs(dz) < abs(dx) * math.tan(math.radians(12.0)):
            level.append((math.atan2(dz, dx) if dx > 0 else math.atan2(-dz, -dx), length))
    roll = median(level) if level else 0.0
    print("STRAIGHTEN roll %.2f degrees (%d level edges)" % (math.degrees(roll), len(level)))
    if abs(math.degrees(roll)) > 0.3:
        slope = math.tan(roll)
        for o in meshes:
            for v in o.data.vertices:
                v.co.z -= slope * v.co.x
            o.data.update()
    xs = [v.co.x for o in meshes for v in o.data.vertices]
    zs = [v.co.z for o in meshes for v in o.data.vertices]
    mid = (min(xs) + max(xs)) * 0.5
    z0, height, width = min(zs), max(zs) - min(zs), max(xs) - min(xs)
    # Upright edges: slope dx/dz against the place across, a line through the middle by least squares.
    sxx = sxy = 0.0
    count = 0
    for a, b in edges():
        dx, dz = b.x - a.x, b.z - a.z
        length = math.hypot(dx, dz)
        if length > 0.02 and abs(dx) < abs(dz) * math.tan(math.radians(12.0)):
            x = (a.x + b.x) * 0.5 - mid
            sxx += length * x * x
            sxy += length * x * (dx / dz)
            count += 1
    k = sxy / sxx if sxx > 0.0 else 0.0
    # x(z) = x0 * (1 + k * (z - z0)): the width at the top is 1 + k * height of the foot's.
    print("STRAIGHTEN taper %.3f (the top's width over the foot's; %d upright edges)" % (1.0 + k * height, count))
    if abs(k * height) > 0.01:
        for o in meshes:
            for v in o.data.vertices:
                v.co.x = mid + (v.co.x - mid) / (1.0 + k * (v.co.z - z0))
            o.data.update()
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_yup=True)
    print("STRAIGHTEN wrote", args.output)


if __name__ == "__main__":
    main()
