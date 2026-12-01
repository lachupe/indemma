"""A rigged body with other proportions: a bigger head, longer arms, shorter legs, a stoop (2026-10-28).

    $BLENDER_BIN -b --factory-startup -P tools/blender/reproportion.py -- \
        --input body.glb --output variant.glb [--preset snaga] [--set head=1.2,arms=1.15,legs=0.85,stoop=15]

The pose is changed bone group by bone group, the skin baked into it and the pose made the new rest pose, so the rig
stays the same rig: the game's retargeted clips (Tripo's 61-bone humanoid) and a body's own clips (the quadruped
beasts) still play. A group's factor scales its bones along their length (arms, legs, neck, torso, body, tail,
shoulders) or whole (head, hands, feet); `stoop` bends the upper spine forward by that many degrees; `girth` thickens
the torso without lengthening it. Keys that move a bone (a gallop's root) are scaled with the legs, so a short-legged
cub does not float. Nothing opens on a screen. Prints one line starting "PROPORTION " with what was changed.

Look at each result (render_views.py): clothes and armour stretch with the bones.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import math
import re
import sys

import bpy
from mathutils import Quaternion, Vector

## Bone groups by name, for Tripo's humanoid rig and the quadruped beasts (Quaternius animals' names).
GROUPS = {
    "head": [r"^head$", r"^Head$"],
    "neck": [r"^neck_\d+$", r"^Neck\d*$"],
    "shoulders": [r"^clavicle_[lr]$"],
    "arms": [r"^upperarm_[lr]$", r"^lowerarm_[lr]$"],
    "hands": [r"^hand_[lr]$"],
    "torso": [r"^spine_0[123]$"],
    "legs": [r"^thigh_[lr]$", r"^calf_[lr]$", r"^(Front|Hind)(Upper|Lower)\.[LR]$"],
    "feet": [r"^foot_[lr]$", r"^(Front|Hind)Foot\.[LR]$"],
    "body": [r"^Spine\d$", r"^Chest$"],
    "tail": [r"^Tail(Base|\d)$"],
}
## Scaled whole, not along their length.
WHOLE = {"head", "hands", "feet"}
## The upper spine a stoop bends, by rig.
STOOP = [r"^spine_02$", r"^spine_03$", r"^Spine3$", r"^Chest$"]
PRESETS = {
    # Snaga and cave orcs: small, stooped, long-armed, bow-legged (the Ohurk-uai, the orc soldier).
    "snaga": {"stoop": 28, "arms": 1.22, "hands": 1.15, "legs": 0.8, "head": 1.1, "shoulders": 0.9, "neck": 0.8},
    # Uruks: tall, straight-limbed, broad.
    "uruk": {"legs": 1.14, "torso": 1.08, "shoulders": 1.15, "arms": 1.06, "head": 0.95},
    # A troll brute: small head on massive shoulders, long arms, huge hands, short thick legs.
    "brute": {"head": 0.75, "shoulders": 1.3, "arms": 1.18, "hands": 1.5, "legs": 0.8, "stoop": 20, "girth": 1.2, "neck": 0.7},
    # Olog-hai: taller and more upright than other trolls.
    "olog": {"legs": 1.18, "torso": 1.1, "head": 0.88, "shoulders": 1.12},
    # A child of a people: big head, short limbs.
    "child": {"head": 1.4, "legs": 0.75, "arms": 0.8, "torso": 0.82, "hands": 0.85, "feet": 0.85},
    # A cub, foal, fawn or kid: big head, short body, short legs, short tail (with a pin's size for the height).
    "cub": {"head": 1.6, "neck": 0.75, "legs": 0.7, "feet": 1.15, "body": 0.72, "tail": 0.6},
}


def arguments():
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--preset", choices=sorted(PRESETS))
    p.add_argument("--set", default="", help="group=factor,... over the preset (stoop in degrees)")
    return write_guard.parse(p, sys.argv[sys.argv.index("--") + 1:])


def wanted(args):
    factors = dict(PRESETS.get(args.preset, {}))
    for part in filter(None, args.set.split(",")):
        name, _, value = part.partition("=")
        if name not in GROUPS and name not in ("stoop", "girth"):
            sys.exit("reproportion.py: no group %r (%s, stoop, girth)" % (name, ", ".join(GROUPS)))
        factors[name] = float(value)
    return factors


def matches(name, patterns):
    return any(re.match(p, name) for p in patterns)


def curves_of(action):
    """An action's F-curves, in Blender's layered actions (4.4 on) and the older flat ones alike."""
    if hasattr(action, "layers") and action.layers:
        return [c for layer in action.layers for strip in layer.strips for bag in strip.channelbags for c in bag.fcurves]
    return list(getattr(action, "fcurves", []))


def main():
    args = arguments()
    factors = wanted(args)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    armatures = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    if len(armatures) != 1:
        sys.exit("reproportion.py: %d armatures in %s, want one" % (len(armatures), args.input))
    armature = armatures[0]
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and any(
        m.type == "ARMATURE" and m.object == armature for m in o.modifiers)]
    inherit = {b.name: b.inherit_scale for b in armature.data.bones}
    for bone in armature.data.bones:
        bone.inherit_scale = "NONE"
    # Clips keyed on the import would hold the pose; this works on the rest pose alone.
    kept_action, kept_nla = None, None
    if armature.animation_data:
        kept_action, kept_nla = armature.animation_data.action, armature.animation_data.use_nla
        armature.animation_data.action = None
        armature.animation_data.use_nla = False
    changed = {}
    for pose in armature.pose.bones:
        pose.rotation_mode = "QUATERNION"
        for group, patterns in GROUPS.items():
            factor = factors.get(group)
            if factor is None or not matches(pose.name, patterns):
                continue
            pose.scale = Vector((factor, factor, factor)) if group in WHOLE else Vector((1.0, factor, 1.0))
            changed.setdefault(group, []).append(pose.name)
        if "girth" in factors and matches(pose.name, GROUPS["torso"] + GROUPS["body"]):
            pose.scale = Vector((factors["girth"], pose.scale.y, factors["girth"]))
            changed.setdefault("girth", []).append(pose.name)
        if factors.get("stoop") and matches(pose.name, STOOP):
            # Forward about the body's own left-right axis (the armature's X; the body faces -Y), put into the
            # bone's frame: a bone's own X is not that axis on every rig, and turning about it rolls the torso.
            share = math.radians(factors["stoop"]) / 2.0
            side = (pose.bone.matrix_local.to_3x3().inverted() @ Vector((1.0, 0.0, 0.0))).normalized()
            pose.rotation_quaternion = Quaternion(side, share) @ pose.rotation_quaternion
            changed.setdefault("stoop", []).append(pose.name)
    bpy.context.view_layer.update()
    # Bake the posed skin into each mesh, make the pose the rest pose, and skin the meshes to it again.
    # The posed shape is read from the evaluated mesh (an operator's context in a background run is not to be
    # trusted: modifier_apply left the meshes as they were and only the bones changed).
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for mesh in meshes:
        posed = mesh.evaluated_get(depsgraph).to_mesh()
        if len(posed.vertices) != len(mesh.data.vertices):
            sys.exit("reproportion.py: %s changed its vertex count when posed" % mesh.name)
        coordinates = [0.0] * (len(posed.vertices) * 3)
        posed.vertices.foreach_get("co", coordinates)
        mesh.evaluated_get(depsgraph).to_mesh_clear()
        if mesh.data.shape_keys:
            sys.exit("reproportion.py: %s has shape keys" % mesh.name)
        mesh.data.vertices.foreach_set("co", coordinates)
        mesh.data.update()
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in armature.data.bones:
        bone.inherit_scale = inherit[bone.name]
    # A bone's moving keys (a root bobbing in a gallop) follow the legs' length.
    legs = factors.get("legs", 1.0)
    if legs != 1.0:
        for action in bpy.data.actions:
            for curve in curves_of(action):
                if curve.data_path.endswith(".location"):
                    for point in curve.keyframe_points:
                        point.co.y *= legs
                        point.handle_left.y *= legs
                        point.handle_right.y *= legs
    if armature.animation_data is not None:
        armature.animation_data.action = kept_action
        armature.animation_data.use_nla = kept_nla
    # As tripo_quadruped_retarget.py exports the beasts, so their clips come out as they went in.
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_apply=False, export_skins=True,
                              export_def_bones=False, export_morph=False, export_animations=bool(bpy.data.actions),
                              export_animation_mode="ACTIONS", export_force_sampling=False, export_frame_range=False,
                              export_reset_pose_bones=True, export_yup=True, export_image_format="AUTO")
    print("PROPORTION " + json.dumps({"factors": factors, "bones": {k: len(v) for k, v in changed.items()},
                                      "meshes": len(meshes), "actions": len(bpy.data.actions)}))


if __name__ == "__main__":
    main()
