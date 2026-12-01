"""Set a T-posed player body's proportions in the model itself: legs, then arms (FEAT.110, 2026-10-25 and 2026-11-02).

The user, 2026-10-25: "Is it possible to manually pull the arms a bit to fit the 1.0 rule?" The first Tripo player
bodies were made from T-pose pictures drawn on a tall canvas, which shortened the arms to fit: fingertip span 0.73 to
0.90 of the height, a real adult's about 1.0. The user, 2026-11-02: "at least man female models have way too long legs.
If possible this could be fixed by changing both directions at the same time."

In one pass, from the body's master:
- legs: a body whose leg (hip joint to sole) is over --leg-line of its height has each thigh and shin shortened along
  its own axis by one factor, chosen so the leg reaches --leg-target of the new height, at least --leg-floor; the feet
  keep their size and the hips come down by what the legs lost, so the soles stay on the floor;
- arms: then each upper arm and forearm is lengthened along its own axis by one factor, chosen so the span reaches
  --target of the new height, at most --cap; the clavicles, hands and fingers keep their size (the hand moves out, it
  does not grow).
Each step is applied to the meshes and then as the rest pose, so the skin, the bind poses and the rig all agree:
nothing is scaled at runtime.

    $BLENDER_BIN -b --factory-startup -P tools/blender/body_proportions.py -- --input X.glb --output Y.glb \\
        [--target 0.985] [--cap 1.4] [--leg-target 0.50] [--leg-line 0.505] [--leg-floor 0.8] [--measure]

The span is measured as if the arms were held out straight and level: the breadth between the shoulder joints and, on
each side, the reach from the shoulder joint to the vertex of the hand and its fingers furthest from it; the height is
the mesh's from sole to crown; the leg from the hip joints (the thighs' heads) down to the sole; the torso from the hip
joints up to the neck's base. --measure only prints. Prints one line "PROPORTIONS {json}": each measure over the height
before and after, and the two factors and whether a limit held them.
"""

import os as _guard_os, sys as _guard_sys  # tools/write_guard.py: never over the input without --in-place
_guard_sys.path.insert(0, _guard_os.path.join(_guard_os.path.dirname(_guard_os.path.abspath(__file__)), ".."))
import write_guard  # noqa: E402
import argparse
import json
import sys

import bpy
from mathutils import Matrix, Vector

## Per rig: each side's upper arm, forearm, hand; thigh, shin, foot; the bone the legs and spine hang from; the neck.
RIGS = {
    "unreal": {"arms": {"l": ("upperarm_l", "lowerarm_l", "hand_l"), "r": ("upperarm_r", "lowerarm_r", "hand_r")},
               "legs": {"l": ("thigh_l", "calf_l", "foot_l"), "r": ("thigh_r", "calf_r", "foot_r")},
               "hips": "pelvis", "neck": "neck_01"},
    "mixamo": {"arms": {"l": ("mixamorig:LeftArm", "mixamorig:LeftForeArm", "mixamorig:LeftHand"),
                        "r": ("mixamorig:RightArm", "mixamorig:RightForeArm", "mixamorig:RightHand")},
               "legs": {"l": ("mixamorig:LeftUpLeg", "mixamorig:LeftLeg", "mixamorig:LeftFoot"),
                        "r": ("mixamorig:RightUpLeg", "mixamorig:RightLeg", "mixamorig:RightFoot")},
               "hips": "mixamorig:Hips", "neck": "mixamorig:Neck"},
    "meshy": {"arms": {"l": ("LeftArm", "LeftForeArm", "LeftHand"), "r": ("RightArm", "RightForeArm", "RightHand")},
              "legs": {"l": ("LeftUpLeg", "LeftLeg", "LeftFoot"), "r": ("RightUpLeg", "RightLeg", "RightFoot")},
              "hips": "Hips", "neck": "neck"},
}


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--output", default="")
    p.add_argument("--target", type=float, default=0.985, help="the fingertip span wanted, over the height")
    p.add_argument("--cap", type=float, default=1.4, help="the most an arm bone is lengthened by")
    p.add_argument("--leg-target", type=float, default=0.0, help="the leg wanted, over the height (0: legs as they are)")
    p.add_argument("--leg-line", type=float, default=0.0, help="legs over this share of the height are shortened "
                   "(0: over --leg-target)")
    p.add_argument("--leg-floor", type=float, default=0.8, help="the most a leg bone is shortened to")
    p.add_argument("--measure", action="store_true")
    return write_guard.parse(p, argv)


def descendants(bone):
    found = [bone.name]
    for child in bone.children:
        found += descendants(child)
    return found


def world_head(armature, name):
    return armature.matrix_world @ armature.pose.bones[name].head


def measure(armature, meshes, rig):
    """Each measure in world units: span, height, the floor, arm (shoulder joint to wrist, the two's mean), leg (hip
    joints to sole), shank (hip joints to ankles), torso (hip joints to neck)."""
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    arms = rig["arms"]
    low, high = float("inf"), float("-inf")
    best = {side: -1.0 for side in arms}
    hands = {side: set(descendants(armature.data.bones[names[2]])) for side, names in arms.items()}
    shoulders = {side: world_head(armature, names[0]) for side, names in arms.items()}
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        groups = {g.index: g.name for g in obj.vertex_groups}
        for v in mesh.vertices:
            at = obj.matrix_world @ v.co
            low, high = min(low, at.z), max(high, at.z)
            for side in arms:
                weight = sum(g.weight for g in v.groups if groups.get(g.group) in hands[side])
                if weight >= 0.5:
                    best[side] = max(best[side], (at - shoulders[side]).length)
        evaluated.to_mesh_clear()
    # Laid out straight, whatever the pose the model stands in (a T, or an A with the arms 40 degrees down): the
    # shoulders' breadth and each shoulder's reach to its furthest fingertip.
    span = 0.0
    if all(b > 0 for b in best.values()):
        span = (shoulders["l"] - shoulders["r"]).length + best["l"] + best["r"]
    arm = 0.0
    for upper, lower, hand in arms.values():
        u, l, h = (world_head(armature, n) for n in (upper, lower, hand))
        arm += ((u - l).length + (l - h).length) / 2.0
    hip = sum(world_head(armature, legs[0]).z for legs in rig["legs"].values()) / 2.0
    ankle = sum(world_head(armature, legs[2]).z for legs in rig["legs"].values()) / 2.0
    neck = world_head(armature, rig["neck"]).z
    return {"span": span, "height": high - low, "floor": low, "arm": arm, "leg": hip - low, "shank": hip - ankle,
            "torso": neck - hip}


def ratios(m):
    h = m["height"]
    return {"height": round(h, 4), "span": round(m["span"] / h, 3), "arm": round(m["arm"] / h, 3),
            "leg": round(m["leg"] / h, 3), "torso": round(m["torso"] / h, 3)}


def apply_pose(armature, meshes):
    """The pose as it stands applied to the skinned meshes and then as the armature's rest pose."""
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()
    for obj in meshes:
        modifier = next((m for m in obj.modifiers if m.type == "ARMATURE"), None)
        if modifier is None:
            continue
        if obj.data.shape_keys is not None:
            raise SystemExit("body_proportions.py: %s has shape keys; the armature cannot be applied to it" % obj.name)
        bpy.context.view_layer.objects.active = obj
        name = modifier.name
        bpy.ops.object.modifier_apply(modifier=name)
        added = obj.modifiers.new(name=name, type="ARMATURE")
        added.object = armature
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()


def lengthen(armature, meshes, chains, factor, rig=None):
    """Each chain's first two bones scaled along their own axis by factor, the bone after them keeping its size; with
    rig, the hips then brought down by what that lifted the feet (a leg made shorter must not leave the soles in the
    air)."""
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="POSE")
    kept = {}
    feet = {}
    for first, second, end in chains.values():
        feet[end] = world_head(armature, end).z
        for name in (second, end):
            kept[name] = armature.data.bones[name].inherit_scale
            armature.data.bones[name].inherit_scale = "NONE"
        # A bone's own Y runs along it, head to tail.
        armature.pose.bones[first].scale = Vector((1.0, factor, 1.0))
        armature.pose.bones[second].scale = Vector((1.0, factor, 1.0))
    bpy.context.view_layer.update()
    if rig is not None:
        rise = sum(world_head(armature, end).z - z for end, z in feet.items()) / len(feet)
        into = armature.matrix_world.inverted().to_3x3()
        hips = armature.pose.bones[rig["hips"]]
        hips.matrix = Matrix.Translation(into @ Vector((0.0, 0.0, -rise))) @ hips.matrix
        bpy.context.view_layer.update()
    apply_pose(armature, meshes)
    for name, inherit in kept.items():
        armature.data.bones[name].inherit_scale = inherit


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    armature = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    # The skinned meshes only: a stray unskinned one (an Icosphere rides along in some Tripo downloads) is no part of
    # the body.
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
    found = next((name for name, rig in RIGS.items()
                  if all(n in armature.data.bones for part in ("arms", "legs") for names in rig[part].values()
                         for n in names) and rig["hips"] in armature.data.bones and rig["neck"] in armature.data.bones),
                 None)
    if found is None:
        raise SystemExit("body_proportions.py: no arm, leg, hip and neck bones this knows: %s" %
                         ", ".join(b.name for b in armature.data.bones))
    rig = RIGS[found]
    before = measure(armature, meshes, rig)
    # The legs first: a leg of thighs and shins scaled by f and feet kept is leg' = f * shank + (leg - shank), standing
    # on a body height' = height - (1 - f) * shank; leg' / height' = target gives f.
    legs = 1.0
    if args.leg_target > 0 and before["leg"] / before["height"] > max(args.leg_line, args.leg_target):
        h, k, t = before["height"], before["shank"], args.leg_target
        foot = before["leg"] - k
        legs = (t * (h - k) - foot) / (k * (1.0 - t))
    legs_wanted = legs
    legs = max(legs, args.leg_floor)
    report = {"rig": found, "before": ratios(before), "legs": round(legs, 3), "legs_wanted": round(legs_wanted, 3),
              "legs_held": legs_wanted < args.leg_floor}
    middle = before
    if not args.measure and legs < 0.9999:
        lengthen(armature, meshes, rig["legs"], legs, rig)
        middle = measure(armature, meshes, rig)
        report["sole_moved"] = round(middle["floor"] - before["floor"], 4)
        report["legs_done"] = ratios(middle)
    # Then the arms, to the new height (with --measure, the height the legs would leave).
    height = middle["height"] if middle is not before else before["height"] - (1.0 - legs) * before["shank"]
    wanted = 1.0 + (args.target * height - middle["span"]) / (2.0 * middle["arm"]) if middle["arm"] > 0 else 1.0
    arms = min(max(1.0, wanted), args.cap)
    report.update({"arms": round(arms, 3), "arms_wanted": round(wanted, 3), "arms_held": wanted > args.cap})
    if not args.measure and arms > 1.0001:
        lengthen(armature, meshes, rig["arms"], arms)
    if not args.measure:
        report["after"] = ratios(measure(armature, meshes, rig))
    if args.output and not args.measure:
        bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", export_animations=False,
                                  export_yup=True, export_skins=True, export_image_format="AUTO")
    print("PROPORTIONS " + json.dumps(report))


if __name__ == "__main__":
    main()
