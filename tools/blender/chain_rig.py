"""Rigs a long, limbless body (a leech, a worm, a slug, an eel) with one chain of bones along its own centre line, for
when Tripo will not rig it or rigs it badly (2026-10-29: the beasts-2 leech, "not riggable" to Tripo's rig check, and its
Studio rig let the head bone drag most of the body).

    $BLENDER_BIN -b --factory-startup -P tools/blender/chain_rig.py -- \
        --input body.glb --output rigged.glb [--bones 10] [--axis auto|X|Y|Z]

The body is cut into --bones slices along its longest horizontal axis (or --axis); each slice's middle is a joint, so the
chain follows the body's own curve; the skin is weighted by Blender's automatic (heat) weights, falling back to
envelope weights where those fail. Any rig the file had is dropped. The bones are named Spine1..N from one end. Prints
one line starting "CHAIN " with the joints and the share of vertices left without a bone. Nothing opens on a screen.
The result goes on to tools/blender/tripo_body_clips.py --kind serpentine like a Tripo rig.
"""
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import sys

import bpy
from mathutils import Vector


def arguments():
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--bones", type=int, default=10)
    p.add_argument("--axis", default="auto", choices=["auto", "X", "Y", "Z"])
    return write_guard.parse(p, sys.argv[sys.argv.index("--") + 1:])


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    for o in list(bpy.data.objects):
        if o.type != "MESH" or o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for m in meshes:
        for mod in list(m.modifiers):
            if mod.type == "ARMATURE":
                m.modifiers.remove(mod)
        world = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = world
        m.vertex_groups.clear()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    pts = [v.co.copy() for m in meshes for v in m.data.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    size = hi - lo
    axis = {"X": 0, "Y": 1, "Z": 2}.get(args.axis, 0 if size.x >= size.y else 1)
    n = args.bones
    joints = []
    for k in range(n + 1):
        a = lo[axis] + size[axis] * k / n
        band = size[axis] / n * 0.6
        near = [p for p in pts if abs(p[axis] - a) <= band]
        if not near:
            near = sorted(pts, key=lambda p: abs(p[axis] - a))[:50]
        mid = sum(near, Vector()) / len(near)
        mid[axis] = a
        joints.append(mid)
    data = bpy.data.armatures.new("Chain")
    arm = bpy.data.objects.new("Armature", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    parent = None
    for k in range(n):
        bone = data.edit_bones.new("Spine%d" % (k + 1))
        bone.head, bone.tail = joints[k], joints[k + 1]
        if parent is not None:
            bone.parent = parent
            bone.use_connect = True
        parent = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    unweighted = sum(1 for m in meshes for v in m.data.vertices if not any(g.weight > 0.01 for g in v.groups))
    total = sum(len(m.data.vertices) for m in meshes)
    if unweighted > 0.02 * total:
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
        unweighted = sum(1 for m in meshes for v in m.data.vertices if not any(g.weight > 0.01 for g in v.groups))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_skins=True, export_animations=False,
                              export_yup=True, export_image_format="AUTO")
    print("CHAIN " + json.dumps({"bones": n, "axis": "XYZ"[axis], "joints": [[round(v, 3) for v in j] for j in joints],
                                 "unweighted_pct": round(100 * unweighted / total, 2)}))


if __name__ == "__main__":
    main()
