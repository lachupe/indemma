# Closes a rigged body's open hands into fists, for bodies whose rig has one bone a hand and no fingers (Meshy's biped
# rig): the fingers of each hand, past the knuckles, are bent round towards the palm like a bend deformer, so that the
# hand closes round where a weapon's grip goes (WeaponProps.grip()). The user, 2026-10-09: "the models generated
# somehow have open hands. This will probably cause issues holding swords and staves" ... "No credits for that. We
# will have to use existing ones. Try one model with the blender script."
#
#     $BLENDER_BIN -b --factory-startup -P tools/blender/close_fists.py -- \
#         --input BODY.glb --output OUT.glb [--bend 95] [--knuckle 0.42]
#
# The palm's side is read from the hand itself: the fingertips of a half-open Meshy hand already lean towards it.
#
# Each hand also gets four marker bones, weighted to nothing, at the knuckles of the middle, index and little fingers
# and at the thumb, under the names WeaponProps.FINGERS reads (RightMiddleProximal, ...): WeaponProps.hand_frame()
# lays a weapon's grip along the knuckle row, thumb up, where a rig has fingers, and guesses where it has none, so on
# a fingerless Meshy rig the weapon ran through the side of the hand. `--bend 0` adds the markers alone.
import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import math
import sys

import bpy
import mathutils

HANDS = ("LeftHand", "RightHand")
## The markers' names, as WeaponProps.FINGERS has them, by the side's word in the hand's name.
MARKERS = ("MiddleProximal", "IndexProximal", "LittleProximal", "ThumbProximal")


def arguments():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--bend", type=float, default=110.0, help="degrees the fingertips turn")
    parser.add_argument("--knuckle", type=float, default=0.55, help="share of the hand's length to the knuckles")
    parser.add_argument("--thumb", type=float, default=0.1, help="margin past the fingers' width that is thumb")
    parser.add_argument("--weight", type=float, default=0.5, help="least weight on the hand bone to bend a vertex")
    return write_guard.parse(parser, sys.argv[sys.argv.index("--") + 1:])


def close_hand(mesh_object, armature, bone_name, args):
    group = mesh_object.vertex_groups.get(bone_name)
    if group is None or bone_name not in armature.data.bones:
        return {"hand": bone_name, "bent": 0}
    bone = armature.data.bones[bone_name]
    to_world = mesh_object.matrix_world
    to_local = to_world.inverted()
    wrist = armature.matrix_world @ bone.head_local
    along = ((armature.matrix_world @ bone.tail_local) - wrist).normalized()
    hand = []
    for vertex in mesh_object.data.vertices:
        for slot in vertex.groups:
            if slot.group == group.index and slot.weight >= args.weight:
                hand.append((vertex, slot.weight))
                break
    if not hand:
        return {"hand": bone_name, "bent": 0}
    reach = {vertex.index: (to_world @ vertex.co - wrist).dot(along) for vertex, _ in hand}
    length = max(reach.values())
    knuckle = args.knuckle * length
    # The palm's side: where the outer fifth of the fingers leans, off the line along the hand.
    lean = mathutils.Vector()
    for vertex, _ in hand:
        if reach[vertex.index] > 0.8 * length:
            offset = to_world @ vertex.co - wrist
            lean += offset - along * offset.dot(along)
    if lean.length < 1e-6:
        return {"hand": bone_name, "bent": 0, "note": "no lean"}
    palm = lean.normalized()
    axis = along.cross(palm).normalized()
    pivot = wrist + along * knuckle
    # The thumb stands out sideways, across the knuckles, beyond the fingers' own width: it is left as it is, or it
    # would be dragged round with the fingers into a spike.
    side = {vertex.index: (to_world @ vertex.co - wrist).dot(axis) for vertex, _ in hand}
    tips = [side[vertex.index] for vertex, _ in hand if reach[vertex.index] > 0.75 * length]
    margin = args.thumb * (max(tips) - min(tips))
    low, high = min(tips) - margin, max(tips) + margin
    bent = 0
    thumb = 0
    for vertex, weight in hand:
        t = reach[vertex.index]
        if t <= knuckle:
            continue
        if t <= 0.75 * length and not low <= side[vertex.index] <= high:
            thumb += 1
            continue
        share = min(1.0, (t - knuckle) / max(length - knuckle, 1e-6))
        turn = mathutils.Matrix.Rotation(math.radians(args.bend) * share * min(1.0, weight), 3, axis)
        point = to_world @ vertex.co
        vertex.co = to_local @ (pivot + turn @ (point - pivot))
        bent += 1
    # The knuckles: the row across the hand at the knuckle line, its middle, the index at the thumb's end of it.
    outside_low = [to_world @ v.co for v, _ in hand if reach[v.index] <= 0.75 * length and side[v.index] < low]
    outside_high = [to_world @ v.co for v, _ in hand if reach[v.index] <= 0.75 * length and side[v.index] > high]
    thumb_points = outside_high if len(outside_high) >= len(outside_low) else outside_low
    towards_thumb = 1.0 if thumb_points is outside_high else -1.0
    middle = pivot + axis * (0.5 * (min(tips) + max(tips)))
    half = 0.5 * (max(tips) - min(tips))
    if thumb_points:
        thumb_at = sum(thumb_points, mathutils.Vector()) / len(thumb_points)
    else:
        thumb_at = middle + axis * towards_thumb * half * 1.5 - along * knuckle * 0.5
    markers = {"MiddleProximal": middle, "IndexProximal": middle + axis * towards_thumb * half * 0.7,
               "LittleProximal": middle - axis * towards_thumb * half * 0.7, "ThumbProximal": thumb_at}
    return {"hand": bone_name, "bent": bent, "thumb": thumb, "of": len(hand), "length": round(length, 4),
            "markers": {name: list(point) for name, point in markers.items()}, "along": list(along)}


def add_markers(armature, bone_name, report):
    side = bone_name[:-len("Hand")]
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    bones = armature.data.edit_bones
    to_local = armature.matrix_world.inverted()
    along = to_local.to_3x3() @ mathutils.Vector(report["along"])
    for name in MARKERS:
        full = side + name
        if full in bones:
            continue
        bone = bones.new(full)
        bone.head = to_local @ mathutils.Vector(report["markers"][name])
        bone.tail = bone.head + along.normalized() * 0.02
        bone.parent = bones[bone_name]
        bone.use_deform = False
    bpy.ops.object.mode_set(mode="OBJECT")


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    armatures = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    if not armatures:
        raise SystemExit("no armature in " + args.input)
    report = []
    for mesh_object in (o for o in bpy.data.objects if o.type == "MESH"):
        for bone_name in HANDS:
            report.append(close_hand(mesh_object, armatures[0], bone_name, args))
        mesh_object.data.update()
    for entry in report:
        if "markers" in entry:
            add_markers(armatures[0], entry["hand"], entry)
    for n, image in enumerate(image for image in bpy.data.images if image.size[0] > 0):
        image.name = "Image_%d" % n
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_skins=True,
                              export_animations=False, export_yup=True, export_apply=False,
                              export_image_format="JPEG", export_jpeg_quality=90)
    print("FISTS " + json.dumps([{k: v for k, v in e.items() if k not in ("markers", "along")} for e in report]))


if __name__ == "__main__":
    main()
