"""Which way a rigged body faces, and the turn about the vertical that faces it the game's way (glTF +Z).

    $BLENDER_BIN -b --factory-startup -P tools/blender/facing.py -- --input body.glb

Prints one line starting "FACING " with a JSON object: the forward direction read from the feet (ankle to toe, both
sides averaged), the turn in degrees for meshy_finish.py --turn (snapped to a quarter turn), and whether the left
hand stands on the body's left once turned. A Tripo Studio GLB faces +X (turn -90) while the Tripo Studio MCP's FBX
faces -X (turn 90), so the turn is read from each body, never assumed (FEAT.661, 2026-12-19: the wrong sign left the
bodies facing backwards and every clip twisted).
"""

import argparse
import json
import math
import sys

import bpy
from mathutils import Vector

FEET = {"Left": [("LeftFoot", "LeftToeBase"), ("foot_l", "ball_l"), ("LeftFoot", "LeftToe_End")],
        "Right": [("RightFoot", "RightToeBase"), ("foot_r", "ball_r"), ("RightFoot", "RightToe_End")]}
HANDS = {"Left": ["LeftHand", "hand_l"], "Right": ["RightHand", "hand_r"]}


def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    return p.parse_args(argv)


def bones(armature):
    return {b.name.split(":")[-1].replace("mixamorig_", ""): b for b in armature.data.bones}


def head(armature, bone):
    return armature.matrix_world @ bone.head_local


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.input)
    armature = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    found = bones(armature)
    forward = Vector()
    for side in FEET.values():
        pair = next(((a, b) for a, b in side if a in found and b in found), None)
        if pair:
            step = head(armature, found[pair[1]]) - head(armature, found[pair[0]])
            forward += Vector((step.x, step.y, 0.0))
    if forward.length < 1e-6:
        print("FACING " + json.dumps({"error": "no ankle and toe bones"}))
        return
    forward.normalize()
    turn = math.degrees(math.atan2(-1.0, 0.0) - math.atan2(forward.y, forward.x))
    turn = (turn + 180.0) % 360.0 - 180.0
    snapped = 90.0 * round(turn / 90.0)
    left = next((found[n] for n in HANDS["Left"] if n in found), None)
    right = next((found[n] for n in HANDS["Right"] if n in found), None)
    sides_right = None
    if left and right:
        across = head(armature, left) - head(armature, right)
        side = Vector((forward.y, -forward.x, 0.0))
        sides_right = across.dot(side) < 0.0
    print("FACING " + json.dumps({"forward": [round(forward.x, 3), round(forward.y, 3)], "turn": snapped,
                                  "turn_exact": round(turn, 1), "left_on_left": sides_right}))


if __name__ == "__main__":
    main()
