"""A statue broken, and a statue fallen, cut from the whole model (no credits; the user, 2026-10-08: "required state
(unless doable with a shader)").

    $BLENDER_BIN -b --factory-startup -P tools/blender/statue_states.py -- \
        --input statue.glb --broken broken.glb --fallen fallen.glb [--cut 0.66] [--snap 0.45]

broken: the model cut level at --cut of its height (through the shoulders), the cut closed; what was above lies on
the ground beside the plinth, tipped over and turned a little. fallen: the whole statue snapped at --snap of its
height; the lower part still stands (the plinth and the legs) and the upper part lies on the ground
before it. Both keep the model's own size, texture and foot (y = 0), and its footprint grows towards +X and +Z only by
what lies beside it. The cut faces take the nearest texel (the stone's own colour), not a new material.
"""
import argparse
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:]
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--broken", required=True)
    p.add_argument("--fallen", required=True)
    p.add_argument("--cut", type=float, default=0.66)
    p.add_argument("--snap", type=float, default=0.45)
    return p.parse_args(argv)


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = world
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    piece = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return piece


def bounds(o):
    points = [o.matrix_world @ v.co for v in o.data.vertices]
    return (Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points))),
            Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points))))


def half(piece, level, upper):
    """A copy of `piece` above or below the plane z = level, its cut closed."""
    part = piece.copy()
    part.data = piece.data.copy()
    bpy.context.collection.objects.link(part)
    bm = bmesh.new()
    bm.from_mesh(part.data)
    cut = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0.0, 0.0, level),
                                 plane_no=(0.0, 0.0, 1.0), clear_outer=not upper, clear_inner=upper)
    edges = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if edges:
        bmesh.ops.holes_fill(bm, edges=edges)
    bm.to_mesh(part.data)
    bm.free()
    return part


def laid(part, turn_y, turn_z, at, ground):
    """`part` tipped over about Y by turn_y, turned about the vertical by turn_z, its lowest point on the ground, its
    middle at `at` (x, y)."""
    low, high = bounds(part)
    middle = (low + high) * 0.5
    part.matrix_world = Matrix.Rotation(turn_z, 4, "Z") @ Matrix.Rotation(turn_y, 4, "Y") @ Matrix.Translation(-middle)
    low, high = bounds(part)
    part.matrix_world = Matrix.Translation((at[0], at[1], ground - low.z)) @ part.matrix_world


def export(parts, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)


def main():
    args = arguments()
    # Broken: the top off, lying beside the plinth.
    piece = load(args.input)
    low, high = bounds(piece)
    tall = high.z - low.z
    wide = max(high.x - low.x, high.y - low.y)
    stump = half(piece, low.z + tall * args.cut, False)
    top = half(piece, low.z + tall * args.cut, True)
    laid(top, math.radians(100.0), math.radians(35.0), (high.x + wide * 0.35, low.y - wide * 0.1), low.z)
    bpy.data.objects.remove(piece)
    export([stump, top], args.broken)
    print("STATUE broken: cut at %.2f of %.2f" % (args.cut, tall))
    # Fallen: snapped low, the upper part on the ground before what still stands.
    piece = load(args.input)
    low, high = bounds(piece)
    foot = half(piece, low.z + tall * args.snap, False)
    body = half(piece, low.z + tall * args.snap, True)
    body_low, body_high = bounds(body)
    reach = (body_high.z - body_low.z) * 0.5
    # Glb front is Blender -Y: it falls forward and a little aside.
    middle = (body_low + body_high) * 0.5
    body.matrix_world = Matrix.Rotation(math.radians(20.0), 4, "Z") @ Matrix.Rotation(math.radians(-90.0), 4, "X") @ Matrix.Translation(-middle)
    lying_low, lying_high = bounds(body)
    body.matrix_world = Matrix.Translation((wide * 0.25, low.y - reach - wide * 0.15, low.z - lying_low.z)) @ body.matrix_world
    bpy.data.objects.remove(piece)
    export([foot, body], args.fallen)
    print("STATUE fallen: snapped at %.2f" % args.snap)


if __name__ == "__main__":
    main()
