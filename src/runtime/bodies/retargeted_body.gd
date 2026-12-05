class_name RetargetedBody
extends Node3D

# A character pack's body, animated by somebody else's animations.
#
# The Standout 7 bodies are rigged and ship no clips at all, so left alone they stand in the
# pose they were exported in, arms out. Quaternius's Universal Animation Library is the
# opposite: a large set of clips on a mannequin nobody wants to look at. Putting one on the
# other is retargeting, and the two rigs agree on nothing -- 65 bones against 27, Unreal
# naming against Rigify naming, and different rest poses.
#
# RetargetModifier3D does the actual work, in model space, which is what makes differing
# rests survivable. It wants both skeletons to name their bones after a SkeletonProfile, so
# both are renamed here, and the library's animation tracks are rewritten to follow, since a
# track addresses a bone by name.
#
# The arrangement the modifier requires is source-drives-child:
#
#     Skeleton3D (the library's rig, its mannequin hidden, driven by its AnimationPlayer)
#     └── RetargetModifier3D
#         └── Skeleton3D (the body, with its meshes)
#
# This costs a spare 65-bone skeleton per figure. The clips themselves are shared: they are
# rebuilt against the profile's bone names once, on the first figure, and every later figure
# uses that same library -- the tracks address bones by name relative to the player, which is
# the same in every instance. Baking the retarget into one AnimationLibrary per target rig
# would also drop the spare skeleton, and is the cheaper end state.

const LIBRARY: String = "res://assets/animations/quaternius/UAL1.glb"
## Merged into the same player. UAL2 shares UAL1's rig and adds the blocking, knockback and
## lying-down clips that MUME actually needs.
const EXTRA_LIBRARY: String = "res://assets/animations/quaternius/UAL2.glb"
## KayKit's weapon clips (two-handed swings, blocks, crossbow and one-handed ranged, dual wield,
## unarmed), already carried onto the library's rig by tools/bake_kaykit_clips.gd from KAYKIT_SOURCE.
## Merged under KayKit's own names, which no UAL clip shares. A baked file loads in a few
## milliseconds; carrying 28 clips across at runtime would cost more than the rest of the build.
const KAYKIT_LIBRARY: String = "res://assets/animations/kaykit/kaykit_weapon_clips.res"
## The clips it was baked from: KayKit Adventurers 1.0's Knight, stripped to its armature and the
## clips named in KAYKIT_CLIPS (the rest of its 76 are locomotion, sitting and lying the UAL has).
const KAYKIT_SOURCE: String = "res://assets/animations/kaykit/KayKit_Weapon_Clips.glb"
const KAYKIT_CLIPS: PackedStringArray = [
	"1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal",
	"1H_Melee_Attack_Stab", "1H_Ranged_Aiming", "1H_Ranged_Reload", "1H_Ranged_Shoot", "1H_Ranged_Shooting",
	"2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "2H_Melee_Attack_Stab", "2H_Melee_Idle",
	"2H_Ranged_Aiming", "2H_Ranged_Reload", "2H_Ranged_Shoot", "2H_Ranged_Shooting",
	"Block", "Block_Attack", "Block_Hit", "Blocking",
	"Dualwield_Melee_Attack_Chop", "Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Stab",
	"Throw", "Unarmed_Idle", "Unarmed_Melee_Attack_Kick", "Unarmed_Melee_Attack_Punch_A",
	"Unarmed_Melee_Attack_Punch_B",
]
## KayKit's bow, which the Adventurers do not have: Character Animations 1.1's Rig_Medium clips, baked
## the same way by the same tool into a library of their own, merged after KAYKIT_LIBRARY.
const KAYKIT_BOW_LIBRARY: String = "res://assets/animations/kaykit/character-animations-1.1/kaykit_bow_clips.res"
const KAYKIT_BOW_SOURCE: String = "res://assets/animations/kaykit/character-animations-1.1/Rig_Medium/Rig_Medium_CombatRanged.glb"
## The bow held low at the ready, held at full draw, drawn from the arms at the sides, and loosed from
## full draw back to the ready.
const KAYKIT_BOW_CLIPS: PackedStringArray = [
	"Ranged_Bow_Idle", "Ranged_Bow_Aiming_Idle", "Ranged_Bow_Draw", "Ranged_Bow_Release",
]
## Clips spliced from those before the bake, under names KayKit does not use: each is its parts in turn,
## a part being a clip, the stretch of it played, in seconds, -1 meaning its end, and how much faster
## than KayKit's pace. Draw starts with the arms at the sides and passes the ready pose (Ranged_Bow_Idle's)
## at 0.367 s, and Release ends in it, so a shot is the ready, the draw, the loose and the ready again,
## in 1.4 s where KayKit's pace would take 2.3 (a blow queued behind a longer one goes stale); an aim
## ends at full draw, held a moment.
const KAYKIT_BOW_SPLICED: Dictionary[String, Array] = {
	"Ranged_Bow_Shoot": [["Ranged_Bow_Draw", 0.367, -1.0, 1.6], ["Ranged_Bow_Release", 0.0, -1.0, 1.6]],
	"Ranged_Bow_Aim": [["Ranged_Bow_Draw", 0.367, -1.0, 1.5], ["Ranged_Bow_Aiming_Idle", 0.0, 0.6, 1.0]],
}
## The held ones, looped in the bake: the guard and the draw held.
const KAYKIT_BOW_LOOPED: PackedStringArray = ["Ranged_Bow_Idle", "Ranged_Bow_Aiming_Idle"]
## A weapon held in both hands: clips of the library's (its own or KayKit's baked above) with the left
## hand put on the grip, below the right fist along the weapon, in every frame (grip_clip()), baked by
## tools/bake_kaykit_clips.gd --only=grip into a library of their own, merged after the others. By the
## name each is baked under: the clip it is made from, and the stretch of it taken, in seconds, -1
## meaning its end. No clip in any pack holds both hands on one grip in a guard or a fighting swing
## (docs/current/assets-and-models.md, "Weapons").
const GRIP_LIBRARY: String = "res://assets/animations/grip/two_handed_grip_clips.res"
const GRIP_CLIPS: Dictionary[String, Array] = {
	# The guard: KayKit's two-handed guard, the weapon held up ahead.
	"Grip_2H_Idle": ["2H_Melee_Idle", 0.0, -1.0],
	# The heavy blows: the library's right-handed sword swings, which move the right wrist two to three
	# times as far as KayKit's two-handed ones (docs/current/assets-and-models.md, "Weapons").
	"Grip_Sword_Regular_B": ["Sword_Regular_B", 0.0, -1.0],
	"Grip_Sword_Attack": ["Sword_Attack", 0.0, -1.0],
	# A spear or a polearm thrust in both hands, and KayKit's two-handed stab for a body without the dash.
	"Grip_Sword_Dash": ["Sword_Dash", 0.0, -1.0],
	"Grip_2H_Stab": ["2H_Melee_Attack_Stab", 0.0, -1.0],
}
const GRIP_LOOPED: PackedStringArray = ["Grip_2H_Idle"]
## How far below the right wrist the left one closes on the grip, along the weapon, as a share of the
## figure's height: a fist's breadth.
const GRIP_GAP: float = 0.06
## Which way the left elbow points while both hands hold the grip, in the chest's frame: down, a little
## out to the left and back, the way an arm bent in front of the body hangs.
const GRIP_ELBOW: Vector3 = Vector3(0.5, -1.0, -0.3)
## How far an arm reaching for the grip is let straighten, as a share of its full length: a grip further
## than that from the left shoulder is brought in (grip_clip()).
const GRIP_STRETCH: float = 0.95
## The held poses built from the library's frames: see pose_library.gd.
const PoseLibrary = preload("res://src/runtime/bodies/pose_library.gd")

## Quaternius's rig, which is Unreal's naming, with its fingers. Tripo's biped rig v3.0 with spec "unreal" has the
## same names but its head's in lower case, and twist bones the library lacks, left at rest.
const SOURCE_BONES: Dictionary = {
	"root": "Root", "pelvis": "Hips", "spine_01": "Spine", "spine_02": "Chest",
	"spine_03": "UpperChest", "neck_01": "Neck", "Head": "Head", "head": "Head",
	"thumb_01_l": "LeftThumbMetacarpal", "thumb_02_l": "LeftThumbProximal", "thumb_03_l": "LeftThumbDistal",
	"index_01_l": "LeftIndexProximal", "index_02_l": "LeftIndexIntermediate", "index_03_l": "LeftIndexDistal",
	"middle_01_l": "LeftMiddleProximal", "middle_02_l": "LeftMiddleIntermediate", "middle_03_l": "LeftMiddleDistal",
	"ring_01_l": "LeftRingProximal", "ring_02_l": "LeftRingIntermediate", "ring_03_l": "LeftRingDistal",
	"pinky_01_l": "LeftLittleProximal", "pinky_02_l": "LeftLittleIntermediate", "pinky_03_l": "LeftLittleDistal",
	"thumb_01_r": "RightThumbMetacarpal", "thumb_02_r": "RightThumbProximal", "thumb_03_r": "RightThumbDistal",
	"index_01_r": "RightIndexProximal", "index_02_r": "RightIndexIntermediate", "index_03_r": "RightIndexDistal",
	"middle_01_r": "RightMiddleProximal", "middle_02_r": "RightMiddleIntermediate",
	"middle_03_r": "RightMiddleDistal",
	"ring_01_r": "RightRingProximal", "ring_02_r": "RightRingIntermediate", "ring_03_r": "RightRingDistal",
	"pinky_01_r": "RightLittleProximal", "pinky_02_r": "RightLittleIntermediate", "pinky_03_r": "RightLittleDistal",
	"clavicle_l": "LeftShoulder", "upperarm_l": "LeftUpperArm", "lowerarm_l": "LeftLowerArm",
	"hand_l": "LeftHand",
	"clavicle_r": "RightShoulder", "upperarm_r": "RightUpperArm", "lowerarm_r": "RightLowerArm",
	"hand_r": "RightHand",
	"thigh_l": "LeftUpperLeg", "calf_l": "LeftLowerLeg", "foot_l": "LeftFoot", "ball_l": "LeftToes",
	"thigh_r": "RightUpperLeg", "calf_r": "RightLowerLeg", "foot_r": "RightFoot", "ball_r": "RightToes",
}

## Standout 7's rig, which is Blender's Rigify naming. Every one of their packs ships this
## same 27-bone skeleton, so one mapping covers all of them. spine.006, pelvis.L/R and the
## heels have nothing to answer to in the profile and are left at rest.
const RIGIFY_BONES: Dictionary = {
	"spine": "Hips", "spine.001": "Spine", "spine.002": "Chest", "spine.003": "UpperChest",
	"spine.004": "Neck", "spine.005": "Head",
	"shoulder.L": "LeftShoulder", "upper_arm.L": "LeftUpperArm", "forearm.L": "LeftLowerArm",
	"hand.L": "LeftHand",
	"shoulder.R": "RightShoulder", "upper_arm.R": "RightUpperArm", "forearm.R": "RightLowerArm",
	"hand.R": "RightHand",
	"thigh.L": "LeftUpperLeg", "shin.L": "LeftLowerLeg", "foot.L": "LeftFoot", "toe.L": "LeftToes",
	"thigh.R": "RightUpperLeg", "shin.R": "RightLowerLeg", "foot.R": "RightFoot", "toe.R": "RightToes",
}

## Quaternius's Ultimate Modular Men and Women, whose rig names bones like Blender's defaults. Its
## hips come in two: Body, which the legs hang from, is the one that moves the body, and the bone
## the rig calls Hips hangs from it and carries only the pelvis, so it is named out of the way.
## The fingers and the IK pole targets are left at rest.
const MODULAR_BONES: Dictionary = {
	"Body": "Hips", "Hips": "Pelvis", "Abdomen": "Spine", "Torso": "Chest", "Chest": "UpperChest",
	"Neck": "Neck", "Head": "Head",
	"Shoulder.L": "LeftShoulder", "UpperArm.L": "LeftUpperArm", "LowerArm.L": "LeftLowerArm",
	"Wrist.L": "LeftHand",
	"Shoulder.R": "RightShoulder", "UpperArm.R": "RightUpperArm", "LowerArm.R": "RightLowerArm",
	"Wrist.R": "RightHand",
	"UpperLeg.L": "LeftUpperLeg", "LowerLeg.L": "LeftLowerLeg", "Foot.L": "LeftFoot",
	"UpperLeg.R": "RightUpperLeg", "LowerLeg.R": "RightLowerLeg", "Foot.R": "RightFoot",
}

## KayKit's rig (Adventurers, Skeletons, and the Character Animations' Rig_Medium): 41 bones in
## Blender's lowercase naming, of which these carry the body. wrist.* is the hand's joint (the
## forearm, elbow to wrist, is as long as the UAL's); hand.* is a palm bone and handslot.* a prop
## socket, left out. It has no neck, no clavicles and one chest bone, which is the arms' root as the
## profile's UpperChest is, so Chest, Neck and the shoulders follow their parents. The knee, elbow,
## heel and foot IK and control bones drive nothing once baked.
const KAYKIT_BONES: Dictionary = {
	"root": "Root", "hips": "Hips", "spine": "Spine", "chest": "UpperChest", "head": "Head",
	"upperarm.l": "LeftUpperArm", "lowerarm.l": "LeftLowerArm", "wrist.l": "LeftHand",
	"upperarm.r": "RightUpperArm", "lowerarm.r": "RightLowerArm", "wrist.r": "RightHand",
	"upperleg.l": "LeftUpperLeg", "lowerleg.l": "LeftLowerLeg", "foot.l": "LeftFoot", "toes.l": "LeftToes",
	"upperleg.r": "RightUpperLeg", "lowerleg.r": "RightLowerLeg", "foot.r": "RightFoot", "toes.r": "RightToes",
}

## Kevin Iglesias's rig (his Human and Dwarf animation packs, FBX): 56 bones named "B-", 75 on the dwarf with its hair,
## beard and cape. Its chest is the arms' root, as KayKit's is, so the profile's Chest follows its parent. B-handProp.*
## (a prop socket), B-jaw and B-spineProxy are left out. Read by tools/bake_animation_packs.gd only: no body has it.
const KEVIN_BONES: Dictionary = {
	"B-root": "Root", "B-hips": "Hips", "B-spine": "Spine", "B-chest": "UpperChest", "B-neck": "Neck", "B-head": "Head",
	"B-shoulder.L": "LeftShoulder", "B-upperArm.L": "LeftUpperArm", "B-forearm.L": "LeftLowerArm", "B-hand.L": "LeftHand",
	"B-shoulder.R": "RightShoulder", "B-upperArm.R": "RightUpperArm", "B-forearm.R": "RightLowerArm",
	"B-hand.R": "RightHand",
	"B-thigh.L": "LeftUpperLeg", "B-shin.L": "LeftLowerLeg", "B-foot.L": "LeftFoot", "B-toe.L": "LeftToes",
	"B-thigh.R": "RightUpperLeg", "B-shin.R": "RightLowerLeg", "B-foot.R": "RightFoot", "B-toe.R": "RightToes",
	"B-thumb01.L": "LeftThumbMetacarpal", "B-thumb02.L": "LeftThumbProximal", "B-thumb03.L": "LeftThumbDistal",
	"B-indexFinger01.L": "LeftIndexProximal", "B-indexFinger02.L": "LeftIndexIntermediate",
	"B-indexFinger03.L": "LeftIndexDistal",
	"B-middleFinger01.L": "LeftMiddleProximal", "B-middleFinger02.L": "LeftMiddleIntermediate",
	"B-middleFinger03.L": "LeftMiddleDistal",
	"B-ringFinger01.L": "LeftRingProximal", "B-ringFinger02.L": "LeftRingIntermediate", "B-ringFinger03.L": "LeftRingDistal",
	"B-pinky01.L": "LeftLittleProximal", "B-pinky02.L": "LeftLittleIntermediate", "B-pinky03.L": "LeftLittleDistal",
	"B-thumb01.R": "RightThumbMetacarpal", "B-thumb02.R": "RightThumbProximal", "B-thumb03.R": "RightThumbDistal",
	"B-indexFinger01.R": "RightIndexProximal", "B-indexFinger02.R": "RightIndexIntermediate",
	"B-indexFinger03.R": "RightIndexDistal",
	"B-middleFinger01.R": "RightMiddleProximal", "B-middleFinger02.R": "RightMiddleIntermediate",
	"B-middleFinger03.R": "RightMiddleDistal",
	"B-ringFinger01.R": "RightRingProximal", "B-ringFinger02.R": "RightRingIntermediate",
	"B-ringFinger03.R": "RightRingDistal",
	"B-pinky01.R": "RightLittleProximal", "B-pinky02.R": "RightLittleIntermediate", "B-pinky03.R": "RightLittleDistal",
}

## Meshy's auto-rig (docs/current/assets-and-models.md, "Bodies and creatures"): 24 bones in Mixamo's names without its prefix, in
## centimetres. Its spine counts down from the neck: Spine02 hangs from the hips and Spine carries the
## shoulders. head_end and headfront are markers, left out; the hands have no fingers.
const MESHY_BONES: Dictionary = {
	"Hips": "Hips", "Spine02": "Spine", "Spine01": "Chest", "Spine": "UpperChest", "neck": "Neck", "Head": "Head",
	"LeftShoulder": "LeftShoulder", "LeftArm": "LeftUpperArm", "LeftForeArm": "LeftLowerArm", "LeftHand": "LeftHand",
	"RightShoulder": "RightShoulder", "RightArm": "RightUpperArm", "RightForeArm": "RightLowerArm",
	"RightHand": "RightHand",
	"LeftUpLeg": "LeftUpperLeg", "LeftLeg": "LeftLowerLeg", "LeftFoot": "LeftFoot", "LeftToeBase": "LeftToes",
	"RightUpLeg": "RightUpperLeg", "RightLeg": "RightLowerLeg", "RightFoot": "RightFoot", "RightToeBase": "RightToes",
}

## Tripo's biped auto-rig with spec "mixamo" (docs/current/assets-and-models.md, "Tripo"): 22 bones in Mixamo's own names under a Root, the
## "mixamorig:" prefix arriving as "mixamorig_"; its spine counts up from the hips, as Mixamo's does. The rig before
## v3.0 has no fingers: the hands stay as modelled (the ranger's are closed round a grip). Rig v3.0 adds Mixamo's own
## finger bones (1 to 3 a finger; 4 is the tip, a marker), which the library's fingers then move.
const MIXAMO_BONES: Dictionary = {
	"mixamorig_Hips": "Hips", "mixamorig_Spine": "Spine", "mixamorig_Spine1": "Chest", "mixamorig_Spine2": "UpperChest",
	"mixamorig_Neck": "Neck", "mixamorig_Head": "Head",
	"mixamorig_LeftHandThumb1": "LeftThumbMetacarpal", "mixamorig_LeftHandThumb2": "LeftThumbProximal",
	"mixamorig_LeftHandThumb3": "LeftThumbDistal",
	"mixamorig_LeftHandIndex1": "LeftIndexProximal", "mixamorig_LeftHandIndex2": "LeftIndexIntermediate",
	"mixamorig_LeftHandIndex3": "LeftIndexDistal",
	"mixamorig_LeftHandMiddle1": "LeftMiddleProximal", "mixamorig_LeftHandMiddle2": "LeftMiddleIntermediate",
	"mixamorig_LeftHandMiddle3": "LeftMiddleDistal",
	"mixamorig_LeftHandRing1": "LeftRingProximal", "mixamorig_LeftHandRing2": "LeftRingIntermediate",
	"mixamorig_LeftHandRing3": "LeftRingDistal",
	"mixamorig_LeftHandPinky1": "LeftLittleProximal", "mixamorig_LeftHandPinky2": "LeftLittleIntermediate",
	"mixamorig_LeftHandPinky3": "LeftLittleDistal",
	"mixamorig_RightHandThumb1": "RightThumbMetacarpal", "mixamorig_RightHandThumb2": "RightThumbProximal",
	"mixamorig_RightHandThumb3": "RightThumbDistal",
	"mixamorig_RightHandIndex1": "RightIndexProximal", "mixamorig_RightHandIndex2": "RightIndexIntermediate",
	"mixamorig_RightHandIndex3": "RightIndexDistal",
	"mixamorig_RightHandMiddle1": "RightMiddleProximal", "mixamorig_RightHandMiddle2": "RightMiddleIntermediate",
	"mixamorig_RightHandMiddle3": "RightMiddleDistal",
	"mixamorig_RightHandRing1": "RightRingProximal", "mixamorig_RightHandRing2": "RightRingIntermediate",
	"mixamorig_RightHandRing3": "RightRingDistal",
	"mixamorig_RightHandPinky1": "RightLittleProximal", "mixamorig_RightHandPinky2": "RightLittleIntermediate",
	"mixamorig_RightHandPinky3": "RightLittleDistal",
	"mixamorig_LeftShoulder": "LeftShoulder", "mixamorig_LeftArm": "LeftUpperArm", "mixamorig_LeftForeArm": "LeftLowerArm",
	"mixamorig_LeftHand": "LeftHand",
	"mixamorig_RightShoulder": "RightShoulder", "mixamorig_RightArm": "RightUpperArm",
	"mixamorig_RightForeArm": "RightLowerArm", "mixamorig_RightHand": "RightHand",
	"mixamorig_LeftUpLeg": "LeftUpperLeg", "mixamorig_LeftLeg": "LeftLowerLeg", "mixamorig_LeftFoot": "LeftFoot",
	"mixamorig_LeftToeBase": "LeftToes",
	"mixamorig_RightUpLeg": "RightUpperLeg", "mixamorig_RightLeg": "RightLowerLeg", "mixamorig_RightFoot": "RightFoot",
	"mixamorig_RightToeBase": "RightToes",
}

## The rigs a body can have, each as a bone that identifies it, the mapping to use when it is
## present, whether the library is preferred even over clips the body ships (the Modular people's
## own 24 clips have no sitting, sleeping or casting), bones to hang from another parent before
## anything else (the Modular people's feet hang from the rig's root, for its IK, and would stay
## planted on the floor wherever the legs went), and whether its limbs' rests are turned to the
## library's before the retarget (match_rest(): the Modular people stand at rest with their arms
## down, 69 degrees from the library's T, and every pose carried that over), and whether the spine and neck are
## turned too (Meshy's bodies rest with the hips and head bowed forward: every pose leaned 16 and 24 degrees).
const TARGET_RIGS: Array[Array] = [
	["spine.001", RIGIFY_BONES],
	["Index1.L", MODULAR_BONES, true, [["Foot.L", "LowerLeg.L"], ["Foot.R", "LowerLeg.R"]], true],
	# Tripo's rig v3.0 with spec "unreal": the library's names, fingers included; its rest turned to the library's.
	["upperarm_twist_01_l", SOURCE_BONES, true, [], true, true],
	# Quaternius's Bestiary (Imp, Puglin) is on the library's own rig, less the pinkies.
	["upperarm_l", SOURCE_BONES],
	# A KayKit body ships its own clips and keeps them; the entry lets one without clips be animated.
	["upperarm.l", KAYKIT_BONES],
	# Meshy's own clip is a held pose; the library animates the body.
	["LeftForeArm", MESHY_BONES, true, [], true, true],
	# Tripo's Mixamo-named rig: the library animates it, its rest turned to the library's as Meshy's is.
	["mixamorig_LeftForeArm", MIXAMO_BONES, true, [], true, true],
]

## Metadata on a body's skeleton: the turn folded into its root bones' rests by turn_upright(),
## which its skinned meshes' own nodes no longer show.
const REST_TURN: StringName = &"retarget_rest_turn"
## How far the hips may travel sideways, as a share of the body's hip height. Enough for a fall
## to read as a fall, not enough to carry a mob out of its place.
const HIP_REACH: float = 0.3
## How far the neck may bend, in degrees, to keep a lying body's head out of the floor, and the
## steps it is tried in.
const HEAD_TURN: float = 60.0
const HEAD_STEP: float = 5.0
## How far the head may stay in the floor, as a share of hip height, once the neck has bent as
## far as it may, before the whole body is lifted instead. A little of the skull in the ground
## reads better than a body hovering over it.
const HEAD_GIVE: float = 0.08
## How far a leg may turn up about its hip joint, in degrees, to keep what it carries out of the floor under a
## body lying down, and the steps it is tried in; and how far it may stay in the floor, as a share of hip height.
## A robe skinned to the lower legs is wider than the legs: the Wizard pack's Skirt lay 0.020 to 0.052 of its
## body's height under the floor, the Medieval Woman's 0.061 (TODO T.9).
const LEG_TURN: float = 30.0
const LEG_STEP: float = 3.0
const LEG_GIVE: float = 0.02
## How much a bone must weigh on a vertex for the vertex to count towards that bone's outline.
## A vertex shared between bones counts for each of them: the skin drawn lies between where each
## of its bones would carry it, so this keeps the outline from riding above it.
const CONTACT_WEIGHT: float = 0.2
## Skin further from its bone than the bone's own length (to its furthest child) and this share of the head's height
## over the ankles is loose -- a cloak hanging from the shoulders, long hair -- and is no part of the outline that holds
## a body off the floor. A body's own skin lies along its bone and about a limb's thickness round it; the finger elf's
## cloak, skinned to its short shoulder bones, reaches the whole height from them and held the elf lying a metre in the
## air (the animation lab, 2026-10-22).
const LOOSE_SKIN: float = 0.2
## The most a body sitting upright on the floor is lifted to keep its skin out of it, as a share of
## hip height, and twice that the most it is let down onto the floor where it would sit above it;
## and how upright its trunk must be to count as sitting (the cosine of its lean). A body reclining
## on its hands, 49 degrees back, does not count: its back must be kept out of the floor as a lying
## body's is.
const SEAT_GIVE: float = 0.06
const SEATED_TRUNK: float = 0.7

## How much of the head's whole turn about the neck's line (looking aside: the neck's turn on the chest and the head's on
## the neck together) the neck joint carries, the head joint the rest. The library's clips turn the head mostly alone,
## up to 72 degrees on the neck (Sword_Regular_A_Rec; the cast's Spell_Simple_* 44, which a caster holds as long as the
## spell lasts), and a few the neck more than the head (Sword_Attack: 49 on the neck, 28 on the head); a body whose chin
## and beard are skinned partly to the neck, the chest and the collarbones (every Tripo and Meshy body: about 0.6 of
## the dwarf's beard) had its mouth and beard dragged round under a face that turned without them (FIX.917). Spread
## evenly, each joint carries half, and the head ends where the clip put it.
const NECK_SHARE: float = 0.5

## Spreads the head's turn about the neck's line over the neck and the head joints (NECK_SHARE of it on the neck), the
## head itself kept where the clip turned it. A modifier on the body's own skeleton, run after the retarget has set the
## rotations and before the hip motion (which may bend the neck to keep a lying head out of the floor).
class NeckShare extends SkeletonModifier3D:
	var neck: int = -1
	var head: int = -1
	## The neck's line, in the neck's own space: towards where the head stands on it.
	var axis: Vector3 = Vector3.UP
	var head_rest: Quaternion = Quaternion.IDENTITY
	var neck_rest: Quaternion = Quaternion.IDENTITY
	## The head's turn about the neck's line on the neck, in degrees, before and after the spread, in the last frame,
	## for tests and tools to read.
	var turned: float = 0.0
	var kept: float = 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton: Skeleton3D = get_skeleton()
		if skeleton == null or neck < 0 or head < 0:
			return
		var head_turn: Quaternion = skeleton.get_bone_pose_rotation(head)
		var neck_turn: Quaternion = skeleton.get_bone_pose_rotation(neck)
		var on_neck: float = RetargetedBody.twist_about(head_turn * head_rest.inverse(), axis)
		var on_chest: float = RetargetedBody.twist_about(neck_turn * neck_rest.inverse(), neck_rest * axis)
		var moved: float = (on_neck + on_chest) * RetargetedBody.NECK_SHARE - on_chest
		turned = rad_to_deg(on_neck)
		kept = rad_to_deg(on_neck - moved)
		if absf(moved) < 0.0001:
			return
		var share := Quaternion(axis, moved)
		# Turning the neck in its own space about the line the head stands on leaves the head where it is and turns it
		# with the neck; the head is turned back by as much, in the same space, so it faces where the clip had it.
		skeleton.set_bone_pose_rotation(neck, neck_turn * share)
		skeleton.set_bone_pose_rotation(head, share.inverse() * head_turn)

## The angle, in radians from -PI to PI, by which `turn` turns about `axis` (a unit vector): its twist, the swing taken
## off.
static func twist_about(turn: Quaternion, axis: Vector3) -> float:
	var along: float = Vector3(turn.x, turn.y, turn.z).dot(axis)
	var angle: float = 2.0 * atan2(along, turn.w)
	return wrapf(angle, -PI, PI)

## Adds the library's hip motion to the body's hips, scaled to the body: see add_hip_motion().
## A modifier on the body's own skeleton, run after the retarget has set the rotations.
class HipMotion extends SkeletonModifier3D:
	var source: Skeleton3D
	var source_hips: int = -1
	var target_hips: int = -1
	## The library's hips at rest, in its skeleton's space.
	var source_rest: Vector3
	## The body's hips at rest, in their parent's space.
	var rest_position: Vector3
	## From the library's skeleton space to the body's, scaled by the ratio of hip heights.
	var into_target: Basis = Basis.IDENTITY
	## From the body's skeleton space to that of the hips' parent bone, where they have one.
	var into_parent: Basis = Basis.IDENTITY
	## The furthest the hips go sideways, in the body's skeleton units.
	var reach: float = 0.0
	## Where the body's feet stand, in its skeleton's space: see RetargetedBody.contact_of().
	var floor_y: float = 0.0
	## The bones that can lie on the floor, and the outermost points of the skin each one moves,
	## in that bone's own space.
	var contact_bones: PackedInt32Array = []
	var contact_points: Array[PackedVector3Array] = []
	## For each contact bone, 1 where it is the neck or hangs from it: the head, which is kept out
	## of the floor by bending the neck rather than by lifting the body; 2 for a leg, which counts
	## only while the body sits upright.
	var contact_head: PackedByteArray = []
	## For each contact bone, 1 where it is the left upper leg or hangs from it, 2 for the right, else 0; the
	## two upper legs, which a lying body's legs turn up about; the most they turn, in radians (0 for never),
	## and how far they may stay in the floor, in the body's skeleton units (LEG_TURN, LEG_GIVE).
	var contact_leg: PackedByteArray = []
	var left_leg: int = -1
	var right_leg: int = -1
	var leg_turn: float = 0.0
	var leg_give: float = 0.0
	## How far the legs were turned up in the last frame, in degrees, the greater of the two, for tests.
	var raised: float = 0.0
	## The neck, which the head turns about, and the two upper arms, whose line across the body is
	## the axis it turns on.
	var neck: int = -1
	var left_arm: int = -1
	## A rider's SaddleLock (saddle_lock.gd), or null: while it holds, the hips are where the ride pose
	## puts them, by its `influence`, whatever the clip does. The lock runs in the library skeleton's
	## own pass, and what it wrote may be undone before this one reads it, so it is asked here.
	var saddle: Object
	var right_arm: int = -1
	## How far the hips must drop, in the body's skeleton units, before the floor is looked for.
	## Standing, walking and fighting never come near it, and are spared the looking.
	var low_enough: float = 0.0
	## How far the head may still reach into the floor once the neck has bent as far as it may,
	## in the body's skeleton units, before the whole body is lifted to clear it.
	var head_give: float = 0.0
	## How far the neck was bent in the last frame, in degrees, for tests and tools to read.
	var bent: float = 0.0
	## The most a body sitting upright is lifted, in the body's skeleton units: see SEAT_GIVE.
	var seat_give: float = 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton: Skeleton3D = get_skeleton()
		if skeleton == null or source == null:
			return
		var origin: Vector3 = source.get_bone_global_pose(source_hips).origin
		var saddle_influence: float = 0.0
		if saddle != null and is_instance_valid(saddle):
			saddle_influence = TypedRead.num_of(saddle.get("influence"))
		if saddle_influence > 0.0:
			var seat_origin: Vector3 = saddle.get("seat_origin")
			origin = origin.lerp(seat_origin, saddle_influence)
		var moved: Vector3 = into_target * (origin - source_rest)
		var sideways := Vector2(moved.x, moved.z).limit_length(reach)
		moved = Vector3(sideways.x, moved.y, sideways.y)
		skeleton.set_bone_pose_position(target_hips, rest_position + into_parent * moved)
		# The library's hips lie as low as its slim mannequin allows. A stockier body -- a big
		# head, a breastplate -- would sink into the floor there, so it is lifted until its skin
		# rests on it. Standing, the torso is nowhere near the floor and nothing changes.
		bent = 0.0
		raised = 0.0
		if moved.y > -low_enough:
			return
		# The body is lifted by its torso and arms alone. Most of these bodies have heads far
		# bigger than the mannequin's; lifting by the skull would leave the back, the pelvis and
		# the legs hanging clear of the floor, the figure resting on its head.
		var lowest: float = INF
		var legs: float = INF
		var head := PackedVector3Array()
		var leg_points: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
		for index: int in range(contact_bones.size()):
			var pose: Transform3D = skeleton.get_bone_global_pose(contact_bones[index])
			var part: int = contact_head[index]
			var side: int = contact_leg[index] if index < contact_leg.size() else 0
			for point: Vector3 in contact_points[index]:
				var at: Vector3 = pose * point
				if part == 1:
					head.append(at)
				elif part == 2:
					legs = minf(legs, at.y)
					if side > 0:
						leg_points[side - 1].append(at)
				else:
					lowest = minf(lowest, at.y)
		var lift: float = maxf(floor_y - lowest, 0.0) if lowest != INF else 0.0
		lift += clear_head(skeleton, head, lift)
		var trunk: Vector3 = skeleton.get_bone_global_pose(neck).origin - skeleton.get_bone_global_pose(target_hips).origin \
			if neck >= 0 else Vector3.ZERO
		if trunk.length_squared() > 0.000001 and trunk.normalized().y > SEATED_TRUNK:
			# Sitting up, the legs folded in front count too; but a robe or a loincloth hanging from the
			# hips reaches the floor at rest and would hold the body up in the air on it, and so may
			# thick boots. Skin in the floor is hidden; a body hovering is not. So a body sitting
			# upright is lifted no further than a seat's depth.
			if legs != INF:
				lift = maxf(lift, floor_y - legs)
			# And a body slighter below the hip joints than the library's mannequin would sit a little
			# above the floor: it is let down onto it, as far again.
			var resting: float = minf(lowest, legs)
			if resting != INF and resting > floor_y:
				lift = floor_y - resting
			lift = clampf(lift, -2.0 * seat_give, seat_give)
		elif leg_turn > 0.0 and legs + lift < floor_y - leg_give:
			# Lying, the legs are left where the clip lays them, and the body rests on its back; but what a
			# leg carries under the floor -- a robe's skirt, wider than the leg -- is turned up out of it.
			raise_leg(skeleton, left_leg, leg_points[0], lift)
			raise_leg(skeleton, right_leg, leg_points[1], lift)
		if lift != 0.0:
			moved.y += lift
			skeleton.set_bone_pose_position(target_hips, rest_position + into_parent * moved)

	## Turns a leg up about its hip joint, on the line across the hips, until what it carries rests on the
	## floor instead of in it (within `leg_give`), as someone lying in a long robe has the knees a little
	## raised; no further than `leg_turn`. `points` is the leg's outline in skeleton space before the body is
	## lifted by `lift`.
	func raise_leg(skeleton: Skeleton3D, leg: int, points: PackedVector3Array, lift: float) -> void:
		if leg < 0 or left_leg < 0 or right_leg < 0 or points.is_empty():
			return
		var pose: Transform3D = skeleton.get_bone_global_pose(leg)
		var across: Vector3 = skeleton.get_bone_global_pose(left_leg).origin - skeleton.get_bone_global_pose(right_leg).origin
		if across.length_squared() < 0.000001:
			return
		across = across.normalized()
		var turn: Vector2 = RetargetedBody.clearing_turn(points, pose.origin, across, floor_y - leg_give - lift,
			deg_to_rad(RetargetedBody.LEG_STEP), leg_turn)
		if turn.x == 0.0:
			return
		raised = maxf(raised, rad_to_deg(absf(turn.x)))
		var local_axis: Vector3 = (pose.basis.orthonormalized().inverse() * across).normalized()
		skeleton.set_bone_pose_rotation(leg, skeleton.get_bone_pose_rotation(leg) * Quaternion(local_axis, turn.x))

	## Bends the neck until the head rests on the floor instead of in it, as someone lying down
	## tucks or tips their head, and returns how much further the body must still be lifted:
	## nothing, unless the neck has bent as far as it may and the head is still more than
	## `head_give` into the floor. `head` is its outline in skeleton space before the body is
	## lifted by `lift`.
	func clear_head(skeleton: Skeleton3D, head: PackedVector3Array, lift: float) -> float:
		if neck < 0 or left_arm < 0 or right_arm < 0 or head.is_empty():
			return 0.0
		for index: int in range(head.size()):
			head[index].y += lift
		var neck_pose: Transform3D = skeleton.get_bone_global_pose(neck)
		var pivot: Vector3 = neck_pose.origin + Vector3(0.0, lift, 0.0)
		var low: float = RetargetedBody.lowest_turned(head, pivot, Basis.IDENTITY)
		if low >= floor_y:
			return 0.0
		var across: Vector3 = skeleton.get_bone_global_pose(left_arm).origin \
			- skeleton.get_bone_global_pose(right_arm).origin
		if across.length_squared() < 0.000001:
			return 0.0
		across = across.normalized()
		# Whether the head comes up by tucking the chin or by tipping it back depends on whether
		# the body lies on its back or its front, so both are tried.
		var turn: Vector2 = RetargetedBody.clearing_turn(head, pivot, across, floor_y,
			deg_to_rad(RetargetedBody.HEAD_STEP), deg_to_rad(RetargetedBody.HEAD_TURN))
		var best_low: float = maxf(turn.y, low)
		bent = rad_to_deg(absf(turn.x))
		if turn.x != 0.0:
			var local_axis: Vector3 = (neck_pose.basis.orthonormalized().inverse() * across).normalized()
			skeleton.set_bone_pose_rotation(neck, skeleton.get_bone_pose_rotation(neck) * Quaternion(local_axis, turn.x))
		return maxf(floor_y - best_low - head_give, 0.0)

## The library's clips, rebuilt against the profile's bone names. Built once and shared by
## every figure: 85 clips duplicated per mob in a crowded room would be most of the memory the
## room uses.
static var _shared: AnimationLibrary
## The library's imported scene, loaded once and kept. Nothing else holds on to it once a figure
## is built, so the loader used to drop it and read the whole file again for the next figure:
## about 37 ms of every body, against well under a millisecond to instantiate a kept copy.
static var _library_scene: PackedScene
## What contact_of() found for each body, by model path. Reading a body's skin takes a moment,
## and a room full of orcs is a room full of the same orc.
static var _contacts: Dictionary[String, Dictionary] = {}

var player: AnimationPlayer
var source_skeleton: Skeleton3D
var target_skeleton: Skeleton3D
## The modifier moving the body's hips (add_hip_motion()), or null.
var hip_motion: HipMotion
## The modifier spreading the head's turn over the neck and the head (add_neck_share()), or null.
var neck_share: NeckShare
var failure: String = ""

## Builds the figure. Returns false, with `failure` saying why, when the body's rig is not
## one this knows how to name.
## With `later_contact` a model whose skin has not been read yet (contact_of(), most of a model's first use) is
## built without the reading, which its maker then makes and hands over (take_contact()): RigPool, over some frames.
func build(model_path: String, later_contact: bool = false) -> bool:
	if not ResourceLoader.exists(model_path) or not ResourceLoader.exists(LIBRARY):
		failure = "missing model or animation library"
		return false
	if not build_source():
		return false
	return attach(model_path, later_contact)

func build_source() -> bool:
	if _library_scene == null:
		_library_scene = load(LIBRARY) as PackedScene
	var scene: Node3D = _library_scene.instantiate() as Node3D
	add_child(scene)
	source_skeleton = first_skeleton(scene)
	player = first_player(scene)
	if source_skeleton == null or player == null:
		failure = "the animation library has no skeleton or no player"
		return false
	# The mannequin is scaffolding; only the body attached below should be seen.
	for node: Node in scene.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).visible = false
	rename_rig(source_skeleton, SOURCE_BONES)
	rebuild_library(scene)
	return true

## Renaming the source's bones breaks every track that addressed them, so the clips are
## rebuilt against the new names. They are duplicated first: the originals are cached
## resources shared with every other instance of the library.
func rebuild_library(scene: Node3D) -> void:
	if _shared != null:
		for name: StringName in player.get_animation_library_list():
			player.remove_animation_library(name)
		player.add_animation_library("", _shared)
		return
	var rebuilt := AnimationLibrary.new()
	for clip: String in player.get_animation_list():
		var animation: Animation = player.get_animation(clip).duplicate(true)
		retarget_tracks(animation)
		rebuilt.add_animation(clip, animation)
	merge_extra(rebuilt)
	merge_kaykit(rebuilt)
	for name: StringName in player.get_animation_library_list():
		player.remove_animation_library(name)
	player.add_animation_library("", rebuilt)
	# Sitting on the ground, resting, lying, kneeling and riding have no clip of their own; they
	# are built from the library's frames on this first rig and shared like the rest.
	PoseLibrary.add_poses(player, source_skeleton, rebuilt)
	_shared = rebuilt

func merge_extra(into: AnimationLibrary) -> void:
	if not ResourceLoader.exists(EXTRA_LIBRARY):
		return
	var scene: Node3D = (load(EXTRA_LIBRARY) as PackedScene).instantiate() as Node3D
	var extra: AnimationPlayer = first_player(scene)
	if extra != null:
		for clip: String in extra.get_animation_list():
			if into.has_animation(clip):
				continue
			var animation: Animation = extra.get_animation(clip).duplicate(true)
			retarget_tracks(animation)
			into.add_animation(clip, animation)
	scene.free()

## Adds the baked KayKit clips, under their own names; a name the library already has keeps the
## library's clip. The baked tracks already address the library's skeleton by profile names.
func merge_kaykit(into: AnimationLibrary) -> void:
	for path: String in [KAYKIT_LIBRARY, KAYKIT_BOW_LIBRARY, GRIP_LIBRARY]:
		if not ResourceLoader.exists(path):
			continue
		var baked := load(path) as AnimationLibrary
		if baked == null:
			continue
		for clip: StringName in baked.get_animation_list():
			if not into.has_animation(clip):
				into.add_animation(clip, baked.get_animation(clip))

## Carries a KayKit clip onto the library's rig, for tools/bake_kaykit_clips.gd. Both rigs stand in
## a T-pose facing the same way, so each mapped bone's turn away from its rest, in model space, is
## handed to the same bone of the library's skeleton on its own rest; the library's bones KayKit has
## no answer to (Chest, Neck, the shoulders, the fingers) keep their rests and follow their parents.
## This is what RetargetModifier3D does between the library and a body, done once per frame here and
## kept. The hips also move: KayKit's hip travel scaled by the ratio of the two rigs' hip heights
## (KayKit's legs are a third of the library's), which HipMotion then scales again to the body.
## `kaykit` is KayKit's skeleton, renamed to profile names; `library` the library's, likewise;
## `kaykit_turn` and `library_turn` turn each skeleton's space into its scene's (glTF's Y-up, facing
## +Z); `prefix` is the node path the
## library's tracks use for its skeleton. Returns null when the rests do not look like T-poses
## facing the same way, which would make the carried turns meaningless.
static func bake_kaykit_clip(clip: Animation, kaykit: Skeleton3D, library: Skeleton3D,
		kaykit_turn: Basis, library_turn: Basis, prefix: String, fps: float = 30.0) -> Animation:
	return bake_rig_clip(clip, kaykit, library, kaykit_turn, library_turn, prefix, KAYKIT_BONES, fps)

## bake_kaykit_clip() for any rig standing in a T-pose: `kaykit` is that rig's skeleton, renamed to profile names
## by `bones` (KAYKIT_BONES, KEVIN_BONES, SOURCE_BONES for Mesh2Motion's copy of the library's rig, MIXAMO_BONES),
## which also names the clip's tracks. With `only_keyed` just the bones the clip turns are keyed, the rest left to
## whatever plays before it: a pose of the hands alone (Kevin Iglesias's masked poses). tools/bake_animation_packs.gd.
static func bake_rig_clip(clip: Animation, kaykit: Skeleton3D, library: Skeleton3D, kaykit_turn: Basis,
		library_turn: Basis, prefix: String, bones: Dictionary, fps: float = 30.0, only_keyed: bool = false) -> Animation:
	if not t_pose(kaykit, kaykit_turn) or not t_pose(library, library_turn):
		return null
	var turn: Basis = (library_turn.orthonormalized().inverse() * kaykit_turn.orthonormalized()).orthonormalized()
	var back: Basis = turn.inverse()
	# The clip's tracks by the profile name of their bone.
	var rotations: Dictionary[String, int] = {}
	var positions: Dictionary[String, int] = {}
	for track: int in range(clip.get_track_count()):
		var path: NodePath = clip.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone: String = str(path.get_subname(0))
		bone = str(bones.get(bone, bone))
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			rotations[bone] = track
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			positions[bone] = track
	var kaykit_rest: Array[Transform3D] = []
	for bone: int in range(kaykit.get_bone_count()):
		kaykit_rest.append(kaykit.get_bone_global_rest(bone))
	var library_rest: Array[Transform3D] = []
	for bone: int in range(library.get_bone_count()):
		library_rest.append(library.get_bone_global_rest(bone))
	var kaykit_hips: int = kaykit.find_bone("Hips")
	var library_hips: int = library.find_bone("Hips")
	var ratio: float = hip_height(library, library_hips) / maxf(hip_height(kaykit, kaykit_hips), 0.0001)
	# The library's bones each KayKit bone answers to.
	var answers: Dictionary[int, int] = {}
	for bone: int in range(library.get_bone_count()):
		var from: int = kaykit.find_bone(library.get_bone_name(bone))
		if from >= 0 and bones.values().has(library.get_bone_name(bone)):
			answers[bone] = from
	var baked := Animation.new()
	baked.length = clip.length
	var tracks: Dictionary[int, int] = {}
	for bone: int in range(library.get_bone_count()):
		var name: String = library.get_bone_name(bone)
		if not SOURCE_BONES.values().has(name):
			continue
		if only_keyed and not (answers.has(bone) and rotations.has(name)):
			continue
		var track: int = baked.add_track(Animation.TYPE_ROTATION_3D)
		baked.track_set_path(track, NodePath("%s:%s" % [prefix, name]))
		tracks[bone] = track
	var hips_track: int = -1
	if not only_keyed or positions.has("Hips"):
		hips_track = baked.add_track(Animation.TYPE_POSITION_3D)
		baked.track_set_path(hips_track, NodePath("%s:Hips" % prefix))
	var frames: int = maxi(ceili(clip.length * fps), 1)
	var previous: Dictionary[int, Quaternion] = {}
	for frame: int in range(frames + 1):
		var time: float = minf(frame / fps, clip.length)
		# KayKit's pose in its skeleton space, walked down from its roots.
		var kaykit_pose: Array[Transform3D] = []
		for bone: int in range(kaykit.get_bone_count()):
			var name: String = kaykit.get_bone_name(bone)
			var rest: Transform3D = kaykit.get_bone_rest(bone)
			var rotation: Quaternion = clip.rotation_track_interpolate(rotations[name], time) \
				if rotations.has(name) else rest.basis.get_rotation_quaternion()
			var position: Vector3 = clip.position_track_interpolate(positions[name], time) \
				if positions.has(name) else rest.origin
			var local := Transform3D(Basis(rotation), position)
			var parent: int = kaykit.get_bone_parent(bone)
			kaykit_pose.append(kaykit_pose[parent] * local if parent >= 0 else local)
		var library_pose: Array[Transform3D] = []
		for bone: int in range(library.get_bone_count()):
			var parent: int = library.get_bone_parent(bone)
			var above: Transform3D = library_pose[parent] if parent >= 0 else Transform3D.IDENTITY
			var pose: Transform3D = above * library.get_bone_rest(bone)
			if answers.has(bone):
				var from: int = answers[bone]
				var delta: Basis = kaykit_pose[from].basis.orthonormalized() \
					* kaykit_rest[from].basis.orthonormalized().inverse()
				pose.basis = (turn * delta * back) * library_rest[bone].basis.orthonormalized()
			if bone == library_hips and kaykit_hips >= 0:
				var moved: Vector3 = turn * (kaykit_pose[kaykit_hips].origin - kaykit_rest[kaykit_hips].origin)
				pose.origin = library_rest[bone].origin + moved * ratio
			library_pose.append(pose)
			if tracks.has(bone):
				var local: Transform3D = above.affine_inverse() * pose
				var turned: Quaternion = local.basis.orthonormalized().get_rotation_quaternion()
				# Kept on one side of the sphere, so no key interpolates the long way round.
				if previous.has(bone) and previous[bone].dot(turned) < 0.0:
					turned = -turned
				previous[bone] = turned
				baked.rotation_track_insert_key(tracks[bone], time, turned)
				if bone == library_hips and hips_track >= 0:
					baked.position_track_insert_key(hips_track, time, local.origin)
	return baked

## True when a skeleton's rest, turned by `turn`, stands in a T-pose facing +Z: the left upper arm
## runs along +X, the right along -X, and the head is above the hips.
static func t_pose(skeleton: Skeleton3D, turn: Basis) -> bool:
	var at: Callable = func(name: String) -> Vector3:
		var bone: int = skeleton.find_bone(name)
		return turn * skeleton.get_bone_global_rest(bone).origin if bone >= 0 else Vector3.INF
	var left: Vector3 = at.call("LeftLowerArm") - at.call("LeftUpperArm")
	var right: Vector3 = at.call("RightLowerArm") - at.call("RightUpperArm")
	var up: Vector3 = at.call("Head") - at.call("Hips")
	if not (left.is_finite() and right.is_finite() and up.is_finite()):
		return false
	return left.normalized().x > 0.9 and right.normalized().x < -0.9 and up.normalized().y > 0.9

## `clip` of the library's, with the left hand on the grip of a weapon held in the right, for
## tools/bake_kaykit_clips.gd (GRIP_CLIPS). `skeleton` is the library's, renamed to profile names;
## `height` the figure's height in its units; `from` and `to` the stretch taken (seconds, -1 for the end).
##
## In every frame the right hand's turn away from its rest turns its rest frame -- the way along the
## hand and the thumb's side, which is the weapon's line (weapon_props.gd) -- and the left wrist is put
## GRIP_GAP below the right one along that line, the left hand turned as the right is but mirrored about
## the line, so the two fists close on the grip one above the other. The left arm reaches it by a
## two-bone solve, its elbow down and out (GRIP_ELBOW, in the chest's frame); a grip beyond the arm's
## reach is reached for as far as it goes. Everything else is the clip's. Done once, on the library's
## rig: the retarget then carries the arms' turns to each body, where the hands meet within about a
## tenth of the height (animation_smoke's grip check), which no runtime reach has to make good.
static func grip_clip(clip: Animation, skeleton: Skeleton3D, height: float, from: float = 0.0,
		to: float = -1.0, fps: float = 30.0) -> Animation:
	var bone_of: Callable = func(name: String) -> int: return skeleton.find_bone(name)
	var upper: int = bone_of.call("LeftUpperArm")
	var lower: int = bone_of.call("LeftLowerArm")
	var hand: int = bone_of.call("LeftHand")
	var right: int = bone_of.call("RightHand")
	var chest: int = bone_of.call("UpperChest")
	var right_upper: int = bone_of.call("RightUpperArm")
	var right_lower: int = bone_of.call("RightLowerArm")
	if upper < 0 or lower < 0 or hand < 0 or right < 0 or chest < 0 or right_upper < 0 or right_lower < 0:
		return null
	var rest: Array[Transform3D] = []
	for bone: int in range(skeleton.get_bone_count()):
		rest.append(skeleton.get_bone_global_rest(bone))
	var right_frame: Basis = rest_hand_frame(skeleton, right, "r")
	var left_frame: Basis = rest_hand_frame(skeleton, hand, "l")
	if right_frame == Basis() or left_frame == Basis():
		return null
	# Mirrors the left hand's rest frame onto the right's: along to along, thumb to thumb.
	var mirror: Basis = (right_frame * left_frame.inverse()).orthonormalized()
	var right_rest: Basis = rest[right].basis.orthonormalized()
	var chest_rest: Basis = rest[chest].basis.orthonormalized()
	# The body's own directions at rest: up, to its left, ahead.
	var up: Vector3 = (rest[bone_of.call("Head")].origin - rest[bone_of.call("Hips")].origin).normalized()
	var leftward: Vector3 = (rest[upper].origin - rest[bone_of.call("RightUpperArm")].origin).normalized()
	var ahead: Vector3 = leftward.cross(up).normalized()
	var elbow_rest: Vector3 = leftward * GRIP_ELBOW.x + up * GRIP_ELBOW.y + ahead * GRIP_ELBOW.z
	var first_long: float = rest[upper].origin.distance_to(rest[lower].origin)
	var second_long: float = rest[lower].origin.distance_to(rest[hand].origin)
	var gap: float = GRIP_GAP * height
	# The clip's tracks by bone, and the path prefix they use.
	var rotations: Dictionary[int, int] = {}
	var positions: Dictionary[int, int] = {}
	var prefix: String = ""
	for track: int in range(clip.get_track_count()):
		var path: NodePath = clip.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone: int = skeleton.find_bone(str(path.get_subname(0)))
		if bone < 0:
			continue
		prefix = str(path.get_concatenated_names())
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			rotations[bone] = track
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			positions[bone] = track
	var start: float = clampf(from, 0.0, clip.length)
	var end: float = clip.length if to < 0.0 else clampf(to, start, clip.length)
	var out := Animation.new()
	out.length = maxf(end - start, 1.0 / fps)
	var tracks: Dictionary[int, int] = {}
	for bone: int in rotations:
		var track: int = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(track, NodePath("%s:%s" % [prefix, skeleton.get_bone_name(bone)]))
		tracks[bone] = track
	for bone: int in [upper, lower, hand, right_upper, right_lower, right]:
		if not tracks.has(bone):
			var track: int = out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(track, NodePath("%s:%s" % [prefix, skeleton.get_bone_name(bone)]))
			tracks[bone] = track
	var moved: Dictionary[int, int] = {}
	for bone: int in positions:
		var track: int = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(track, NodePath("%s:%s" % [prefix, skeleton.get_bone_name(bone)]))
		moved[bone] = track
	var frames: int = maxi(ceili((end - start) * fps), 1)
	var previous: Dictionary[int, Quaternion] = {}
	# The furthest the left wrist falls short of the grip, as a share of the height, kept on the clip
	# for the bake to report.
	var short: float = 0.0
	for frame: int in range(frames + 1):
		var time: float = minf(start + frame / fps, end)
		var at: float = time - start
		var local: Array[Transform3D] = []
		var pose: Array[Transform3D] = []
		for bone: int in range(skeleton.get_bone_count()):
			var own: Transform3D = skeleton.get_bone_rest(bone)
			var turn: Quaternion = clip.rotation_track_interpolate(rotations[bone], time) if rotations.has(bone) \
				else own.basis.get_rotation_quaternion()
			var origin: Vector3 = clip.position_track_interpolate(positions[bone], time) if positions.has(bone) \
				else own.origin
			var piece := Transform3D(Basis(turn), origin)
			local.append(piece)
			var parent: int = skeleton.get_bone_parent(bone)
			pose.append(pose[parent] * piece if parent >= 0 else piece)
		# The grip: where the left wrist goes and how the left hand is turned.
		var turned: Basis = pose[right].basis.orthonormalized() * right_rest.inverse()
		var line: Vector3 = (turned * right_frame.y).normalized()
		var goal: Vector3 = pose[right].origin - line * gap
		var hand_basis: Basis = turned * mirror * rest[hand].basis.orthonormalized()
		# A grip out of the left arm's reach -- the right hand far out on its own side -- is brought in
		# towards the left shoulder until it is in reach, the right hand with it, turned as the clip has
		# it: the weapon keeps its line, and the swing its shape.
		var shoulder: Vector3 = pose[upper].origin
		var longest: float = (first_long + second_long) * GRIP_STRETCH
		var shift := Vector3.ZERO
		if goal.distance_to(shoulder) > longest:
			shift = (shoulder - goal).normalized() * (goal.distance_to(shoulder) - longest)
		var locals: Dictionary[int, Quaternion] = {}
		if not shift.is_zero_approx():
			var right_shoulder: Vector3 = pose[right_upper].origin
			var right_pose: Array[Transform3D] = reach_arm(pose, local, right_upper, right_lower, right,
				pose[right].origin + shift, pose[right].basis, pose[right_lower].origin - right_shoulder)
			short = maxf(short, right_pose[3].origin.x / height)
			locals[right_upper] = (pose[skeleton.get_bone_parent(right_upper)].affine_inverse() * right_pose[0]).basis.orthonormalized().get_rotation_quaternion()
			locals[right_lower] = (right_pose[0].affine_inverse() * right_pose[1]).basis.orthonormalized().get_rotation_quaternion()
			locals[right] = (right_pose[1].affine_inverse() * right_pose[2]).basis.orthonormalized().get_rotation_quaternion()
			goal += shift
		# The left arm's reach, the elbow bent towards GRIP_ELBOW as the chest now turns it.
		var pole: Vector3 = (pose[chest].basis.orthonormalized() * chest_rest.inverse()) * elbow_rest
		var left_pose: Array[Transform3D] = reach_arm(pose, local, upper, lower, hand, goal, hand_basis, pole)
		short = maxf(short, left_pose[3].origin.x / height)
		locals[upper] = (pose[skeleton.get_bone_parent(upper)].affine_inverse() * left_pose[0]).basis.orthonormalized().get_rotation_quaternion()
		locals[lower] = (left_pose[0].affine_inverse() * left_pose[1]).basis.orthonormalized().get_rotation_quaternion()
		locals[hand] = (left_pose[1].affine_inverse() * left_pose[2]).basis.orthonormalized().get_rotation_quaternion()
		for bone: int in tracks:
			var key: Quaternion = locals[bone] if locals.has(bone) else local[bone].basis.get_rotation_quaternion()
			# Kept on one side of the sphere, so no key interpolates the long way round.
			if previous.has(bone) and previous[bone].dot(key) < 0.0:
				key = -key
			previous[bone] = key
			out.rotation_track_insert_key(tracks[bone], at, key)
		for bone: int in moved:
			out.position_track_insert_key(moved[bone], at, local[bone].origin)
	out.set_meta(&"grip_short", short)
	return out

## An arm of the pose `pose` (its bones' global transforms, `local` their own) reaching with its wrist
## for `goal`, the hand turned to `hand_basis`, the elbow bent towards `pole`: a two-bone solve, each bone
## turned by the shortest arc onto its new line. Returns the new global transforms of the upper arm, the
## forearm and the hand, and a fourth whose origin's x is how far the wrist fell short.
static func reach_arm(pose: Array[Transform3D], local: Array[Transform3D], upper: int, lower: int, hand: int,
		goal: Vector3, hand_basis: Basis, pole: Vector3) -> Array[Transform3D]:
	var shoulder: Vector3 = pose[upper].origin
	var first_long: float = shoulder.distance_to(pose[lower].origin)
	var second_long: float = pose[lower].origin.distance_to(pose[hand].origin)
	var reach: Vector3 = goal - shoulder
	var distance: float = clampf(reach.length(), absf(first_long - second_long) + 0.001,
		first_long + second_long - 0.001)
	var toward: Vector3 = reach.normalized() if reach.length_squared() > 0.0000001 else Vector3.DOWN
	pole = pole - toward * pole.dot(toward)
	if pole.length_squared() < 0.000001:
		pole = (pose[lower].origin - shoulder) - toward * (pose[lower].origin - shoulder).dot(toward)
	pole = pole.normalized()
	var along: float = (first_long * first_long - second_long * second_long + distance * distance) / (2.0 * distance)
	var elbow: Vector3 = shoulder + toward * along + pole * sqrt(maxf(first_long * first_long - along * along, 0.0))
	var wrist: Vector3 = shoulder + toward * distance
	var upper_pose: Transform3D = pose[upper]
	upper_pose.basis = Basis(shortest_arc(pose[lower].origin - shoulder, elbow - shoulder)) * upper_pose.basis
	var lower_pose: Transform3D = upper_pose * local[lower]
	var hand_now: Vector3 = (lower_pose * local[hand]).origin
	lower_pose.basis = Basis(shortest_arc(hand_now - lower_pose.origin, wrist - lower_pose.origin)) * lower_pose.basis
	var hand_pose := Transform3D(hand_basis.orthonormalized(), (lower_pose * local[hand]).origin)
	return [upper_pose, lower_pose, hand_pose, Transform3D(Basis(), Vector3(maxf(reach.length() - distance, 0.0), 0.0, 0.0))]

## A hand's frame at rest, in its skeleton's space: X along the hand to the middle finger, Y the thumb's
## side (the knuckle row, index to little finger, turned towards the thumb), Z their cross; the identity
## where the library's finger bones (`side` "l" or "r") are missing. The same frame weapon_props.gd reads
## on a body.
static func rest_hand_frame(skeleton: Skeleton3D, hand: int, side: String) -> Basis:
	var at: Callable = func(name: String) -> Vector3:
		var source: String = "%s_%s" % [name, side]
		var bone: int = skeleton.find_bone(source)
		# The library's own skeleton once renamed to profile names (tools/bake_kaykit_clips.gd).
		if bone < 0 and SOURCE_BONES.has(source):
			bone = skeleton.find_bone(str(SOURCE_BONES[source]))
		return skeleton.get_bone_global_rest(bone).origin if bone >= 0 else Vector3.INF
	var wrist: Vector3 = skeleton.get_bone_global_rest(hand).origin
	var middle: Vector3 = at.call("middle_01")
	var row: Vector3 = at.call("index_01") - at.call("pinky_01")
	var thumb_at: Vector3 = at.call("thumb_01")
	if not (middle.is_finite() and row.is_finite() and thumb_at.is_finite()):
		return Basis()
	var along: Vector3 = (middle - wrist).normalized()
	var thumb: Vector3 = (row - along * row.dot(along)).normalized()
	if (thumb_at - wrist).dot(thumb) < 0.0:
		thumb = -thumb
	return Basis(along, thumb, along.cross(thumb).normalized())

## The shortest turn taking direction `from` onto `to`.
static func shortest_arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.length_squared() < 0.0000001 or to.length_squared() < 0.0000001:
		return Quaternion.IDENTITY
	var a: Vector3 = from.normalized()
	var b: Vector3 = to.normalized()
	if a.dot(b) > 0.99999:
		return Quaternion.IDENTITY
	if a.dot(b) < -0.99999:
		var side: Vector3 = a.cross(Vector3.UP)
		if side.length_squared() < 0.000001:
			side = a.cross(Vector3.RIGHT)
		return Quaternion(side.normalized(), PI)
	return Quaternion(a, b)

func retarget_tracks(animation: Animation) -> void:
	for track: int in range(animation.get_track_count()):
		var path: NodePath = animation.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone: String = str(path.get_subname(0))
		if not SOURCE_BONES.has(bone):
			continue
		animation.track_set_path(track,
			NodePath("%s:%s" % [path.get_concatenated_names(), SOURCE_BONES[bone]]))

func attach(model_path: String, later_contact: bool = false) -> bool:
	var body: Node3D = (load(model_path) as PackedScene).instantiate() as Node3D
	# Before anything reads the skin: contact_of() skips a mesh bound to nothing, and what it
	# finds is kept for every later figure with this body.
	bind_skins(body)
	target_skeleton = first_skeleton(body)
	if target_skeleton == null:
		body.free()
		failure = "the body has no skeleton"
		return false

	var mapping: Dictionary = {}
	var matched: bool = false
	var straighten: bool = false
	for rig: Array in TARGET_RIGS:
		if target_skeleton.find_bone(str(rig[0])) >= 0:
			mapping = rig[1]
			if rig.size() > 3:
				for move: Array in rig[3]:
					reparent_bone(target_skeleton, str(move[0]), str(move[1]))
			matched = rig.size() > 4 and TypedRead.flag_of(rig[4])
			straighten = rig.size() > 5 and TypedRead.flag_of(rig[5])
			break
	if mapping.is_empty():
		body.free()
		failure = "unknown rig: no mapping matches its bone names"
		return false

	# The transform between the model's root and its skeleton belongs to the body, and is
	# lost when the skeleton is taken out of its own scene, so it is carried across.
	var carried: Transform3D = relative_transform(target_skeleton, body)
	rename_rig(target_skeleton, mapping)
	carried = turn_upright(target_skeleton, carried)
	if matched:
		match_rest(target_skeleton, source_skeleton,
			(relative_transform(source_skeleton, self).affine_inverse() * carried).basis, straighten)

	var modifier := RetargetModifier3D.new()
	modifier.profile = SkeletonProfileHumanoid.new()
	# The two rigs are different shapes and different sizes; only the pose should cross over,
	# not the bone lengths.
	modifier.use_global_pose = false
	# Rotation only. The library's hips move in world units sized for its own mannequin, and
	# the modifier's own position flag hands them over unscaled, so a shorter body lifts off
	# the floor or sinks through it. The hips are moved by HipMotion instead, scaled to the
	# body, once the skeleton is in place below.
	modifier.enable = RetargetModifier3D.TRANSFORM_FLAG_ROTATION
	source_skeleton.add_child(modifier)

	target_skeleton.get_parent().remove_child(target_skeleton)
	# The skeleton is leaving the scene it was imported in; keeping its old owner would
	# leave that scene claiming a node it no longer holds.
	clear_owner(target_skeleton)
	modifier.add_child(target_skeleton)
	target_skeleton.tree_exiting.connect(release_rests.bind(target_skeleton))
	body.free()
	# Undo the source rig's own placement, then reapply the body's.
	target_skeleton.transform = relative_transform(source_skeleton, self).affine_inverse() * carried
	add_neck_share()
	add_hip_motion(model_path, later_contact)
	return true

## Spreads the head's turn about the neck's line over the neck and the head (NeckShare), on a body with both bones
## and a head standing off its neck.
func add_neck_share() -> void:
	var neck: int = target_skeleton.find_bone("Neck")
	var head: int = target_skeleton.find_bone("Head")
	if neck < 0 or head < 0 or target_skeleton.get_bone_parent(head) != neck:
		return
	var rest: Transform3D = target_skeleton.get_bone_rest(head)
	if rest.origin.length_squared() < 0.0000001:
		return
	var share := NeckShare.new()
	share.neck = neck
	share.head = head
	share.axis = rest.origin.normalized()
	share.head_rest = rest.basis.get_rotation_quaternion()
	share.neck_rest = target_skeleton.get_bone_rest(neck).basis.get_rotation_quaternion()
	target_skeleton.add_child(share)
	neck_share = share

## Drops the retarget's watch on the body's rests as the body's skeleton leaves the tree, ahead of the
## RetargetModifier3D above it, which leaves after its children. The modifier connects each child skeleton's
## `rest_updated` to itself with the child's number bound, and drops it again when it leaves the tree, when its
## children change and when it is freed. In an export template's build (4.7.2, release) that drop does not find
## the connection: every body freed, given another body (rebody()) or taken out of the tree printed "Attempt to
## disconnect a nonexistent connection from 'Skeleton3D'. Signal: 'rest_updated'", and one put back into the tree
## "Signal 'rest_updated' is already connected" (the user's release play, 2026-10-01: twice at the profile
## screen, the player's body and its ghost, and twice at quit). The editor's build drops it and prints nothing.
## The connection as the signal lists it is dropped here instead, which both builds do; a body coming back into
## the tree is connected again by the modifier. tests/attachment_teardown_smoke.gd.
static func release_rests(skeleton: Skeleton3D) -> void:
	for connection: Dictionary in skeleton.get_signal_connection_list(&"rest_updated"):
		var watching: Callable = connection["callable"]
		if watching.get_object() is RetargetModifier3D:
			skeleton.disconnect(&"rest_updated", watching)

## Makes the body's skeleton space upright, the way the library's is, and returns what is left
## of `carried` to place it. An FBX body keeps its Z-up to Y-up turn on the node above the
## skeleton -- 22 of the 28 Standout 7 bodies -- so its skeleton space is Z-up. The retarget
## hands rotations across in skeleton space, so on such a body every one of them turned about
## the wrong axis: the upper arms came out 70 to 100 degrees off and the spine bowed. The turn
## is folded into the root bones' rests instead, which leaves what remains only the constant
## difference between the two rigs' rest poses. The bind poses are left alone: a skinned mesh
## is drawn by its bones, so turning the bones turns the mesh with them.
static func turn_upright(skeleton: Skeleton3D, carried: Transform3D) -> Transform3D:
	var turn := Transform3D(carried.basis.orthonormalized(), Vector3.ZERO)
	if turn.basis.is_equal_approx(Basis.IDENTITY):
		return carried
	for bone: int in range(skeleton.get_bone_count()):
		if skeleton.get_bone_parent(bone) == -1:
			skeleton.set_bone_rest(bone, turn * skeleton.get_bone_rest(bone))
	skeleton.reset_bone_poses()
	# What hangs off the skeleton keeps its place. A skinned mesh is drawn from its own node's
	# transform times the bones, which now carry the turn, so its node takes the turn off again
	# around it; anything else is simply turned back, and a BoneAttachment3D follows its bone.
	for child: Node in skeleton.get_children():
		var spatial := child as Node3D
		if spatial == null or spatial is BoneAttachment3D:
			continue
		var mesh := spatial as MeshInstance3D
		if mesh != null and mesh.skin != null:
			mesh.transform = turn * mesh.transform * turn.affine_inverse()
		else:
			spatial.transform = turn * spatial.transform
	# EntityView.measure() places a mesh by its nodes. For a skinned mesh here that is now off
	# by the turn, which the bones apply instead, so the skeleton says so.
	skeleton.set_meta(REST_TURN, turn)
	return carried * turn.affine_inverse()

## Moves the body's hips by the library's hip motion, scaled from the mannequin's hip height
## to the body's. The retarget copies rotation only, so without this every lying pose hung
## 0.4 to 0.48 of the body's height off the floor and a sitting figure sat on air. Up and down
## is kept whole; the sideways travel is clamped, because a fall that carried the hips a
## body's length back would slide a mob out of its place in the room.
func add_hip_motion(model_path: String, later_contact: bool = false) -> void:
	var source_hips: int = source_skeleton.find_bone("Hips")
	var target_hips: int = target_skeleton.find_bone("Hips")
	if source_hips < 0 or target_hips < 0:
		return
	var source_height: float = hip_height(source_skeleton, source_hips)
	var target_height: float = hip_height(target_skeleton, target_hips)
	if source_height <= 0.001 or target_height <= 0.001:
		return
	var motion := HipMotion.new()
	motion.source = source_skeleton
	motion.source_hips = source_hips
	motion.target_hips = target_hips
	motion.source_rest = source_skeleton.get_bone_global_rest(source_hips).origin
	motion.rest_position = target_skeleton.get_bone_rest(target_hips).origin
	# The target sits under the modifier, under the source skeleton, so its own transform is
	# its placement in the source's space. Only the turn is taken from it: the ratio of hip
	# heights, each in its own skeleton's units, already covers the difference in size.
	var into_target: Basis = target_skeleton.transform.basis.orthonormalized().inverse()
	motion.into_target = into_target * (target_height / source_height)
	var parent: int = target_skeleton.get_bone_parent(target_hips)
	if parent >= 0:
		motion.into_parent = target_skeleton.get_bone_global_rest(parent).basis.inverse()
	motion.reach = target_height * HIP_REACH
	motion.low_enough = target_height * 0.2
	motion.head_give = target_height * HEAD_GIVE
	motion.seat_give = target_height * SEAT_GIVE
	motion.neck = target_skeleton.find_bone("Neck")
	motion.left_arm = target_skeleton.find_bone("LeftUpperArm")
	motion.right_arm = target_skeleton.find_bone("RightUpperArm")
	motion.left_leg = target_skeleton.find_bone("LeftUpperLeg")
	motion.right_leg = target_skeleton.find_bone("RightUpperLeg")
	motion.leg_turn = deg_to_rad(LEG_TURN)
	motion.leg_give = target_height * LEG_GIVE
	target_skeleton.add_child(motion)
	hip_motion = motion
	if not _contacts.has(model_path) and not later_contact:
		_contacts[model_path] = contact_of(target_skeleton)
	if _contacts.has(model_path):
		take_contact(_contacts[model_path])

## Gives the hip motion what contact_of() read of this body's skin: at once in add_hip_motion(), or, for a body
## built with `later_contact`, when RigPool has read it over some frames (keep_contact()).
func take_contact(contact: Dictionary) -> void:
	if hip_motion == null:
		return
	hip_motion.floor_y = TypedRead.num(contact, "floor")
	hip_motion.contact_bones = contact["bones"]
	hip_motion.contact_points.assign(TypedRead.arr(contact, "points"))
	hip_motion.contact_head = contact["head"]
	hip_motion.contact_leg = PackedByteArray()
	for bone: int in hip_motion.contact_bones:
		hip_motion.contact_leg.append(1 if hip_motion.left_leg >= 0 and hangs_from(target_skeleton, bone, hip_motion.left_leg)
			else 2 if hip_motion.right_leg >= 0 and hangs_from(target_skeleton, bone, hip_motion.right_leg) else 0)

## Whether the skin of the model at `model_path` has been read (contact_of()), and the keeping of a reading made
## elsewhere, for every later body of that model.
static func has_contact(model_path: String) -> bool:
	return _contacts.has(model_path)

static func keep_contact(model_path: String, contact: Dictionary) -> void:
	_contacts[model_path] = contact

## Reads a body's skin for what HipMotion needs to keep it out of the floor: where the soles of
## its feet are at rest, in the skeleton's space, and for each bone above the legs the outermost
## points of the skin it carries, in the bone's own space -- the furthest along each of 26
## directions, which is close enough to the real outline for a body lying on the ground. A vertex
## counts for every bone that weighs at least CONTACT_WEIGHT on it. Each bone is also marked as
## belonging to the head (the neck and everything that hangs from it), to the legs, or to neither.
## The legs count only for a body sitting upright, so that a stride can never lift a walking figure
## and a lying one rests on its back.
static func contact_of(skeleton: Skeleton3D) -> Dictionary:
	var scan := ContactScan.new(skeleton)
	scan.step(-1)
	return scan.result()

## contact_of() in steps: the reading goes through every vertex of the body's skin, 9 to 33 ms for a model
## (archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)), which is most of a model's first use; RigPool takes it a frame's share at a
## time for a model it makes ready ahead. The same reading in the same order whatever the steps.
class ContactScan extends RefCounted:
	var skeleton: Skeleton3D
	var done: bool = false
	var _directions: Array[Vector3] = []
	var _neck: int = -1
	var _floor_y: float = INF
	## How far from each bone skin may lie and still count (LOOSE_SKIN), in the skeleton's units; none for no limit.
	var _loose := PackedFloat32Array()
	## Bone index to the best point found so far along each direction, and how far along it.
	var _best: Dictionary[int, PackedVector3Array] = {}
	var _reach: Dictionary[int, PackedFloat32Array] = {}
	var _meshes: Array[MeshInstance3D] = []
	var _mesh: int = 0
	var _surface: int = 0
	var _vertex: int = 0
	## The mesh in hand: its binds' bones, where each stands at rest, and its bind poses.
	var _opened: bool = false
	var _bones := PackedInt32Array()
	var _at_rest: Array[Transform3D] = []
	var _binds: Array[Transform3D] = []
	## The surface in hand.
	var _read: bool = false
	var _vertices := PackedVector3Array()
	var _weighted := PackedInt32Array()
	var _weights := PackedFloat32Array()

	func _init(body: Skeleton3D) -> void:
		skeleton = body
		for x: float in [-1.0, 0.0, 1.0]:
			for y: float in [-1.0, 0.0, 1.0]:
				for z: float in [-1.0, 0.0, 1.0]:
					if x != 0.0 or y != 0.0 or z != 0.0:
						_directions.append(Vector3(x, y, z).normalized())
		_neck = skeleton.find_bone("Neck")
		var head: int = skeleton.find_bone("Head")
		var ankle: float = RetargetedBody.lowest_ankle(skeleton)
		if head >= 0 and ankle != INF:
			var tall: float = RetargetedBody.global_rest(skeleton, head).origin.y - ankle
			if tall > 0.0:
				_loose.resize(skeleton.get_bone_count())
				for bone: int in range(skeleton.get_bone_count()):
					var length: float = 0.0
					for child: int in skeleton.get_bone_children(bone):
						length = maxf(length, skeleton.get_bone_rest(child).origin.length())
					_loose[bone] = length + tall * RetargetedBody.LOOSE_SKIN
		for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.skin == null or mesh.mesh == null or mesh.get_node_or_null(mesh.skeleton) != skeleton:
				continue
			_meshes.append(mesh)

	## Reads on for `budget` microseconds (to the end where it is negative); true once the whole skin is read.
	func step(budget: int) -> bool:
		var started: int = Time.get_ticks_usec()
		var directions: Array[Vector3] = _directions
		var count: int = directions.size()
		while _mesh < _meshes.size():
			var mesh: MeshInstance3D = _meshes[_mesh]
			var skin: Skin = mesh.skin
			if not _opened:
				_bones = PackedInt32Array()
				_at_rest = []
				_binds = []
				for bind: int in range(skin.get_bind_count()):
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = skeleton.find_bone(str(skin.get_bind_name(bind)))
					_bones.append(bone)
					_at_rest.append(skeleton.get_bone_global_rest(maxi(bone, 0)) * skin.get_bind_pose(bind))
					# The bind pose takes a vertex into its bone's own space.
					_binds.append(skin.get_bind_pose(bind))
				_opened = true
			while _surface < mesh.mesh.get_surface_count():
				if not _read:
					var arrays: Array = GpuReadback.arrays(mesh.mesh, _surface)
					_vertices = arrays[Mesh.ARRAY_VERTEX]
					_weighted = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
					_weights = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
					_vertex = 0
					_read = true
				var vertices: PackedVector3Array = _vertices
				var weighted: PackedInt32Array = _weighted
				var weights: PackedFloat32Array = _weights
				if vertices.is_empty() or weighted.size() != weights.size() or weighted.is_empty():
					_surface += 1
					_read = false
					continue
				var bones: PackedInt32Array = _bones
				var per: int = floori(float(weighted.size()) / vertices.size())
				var vertex: int = _vertex
				var floor_y: float = _floor_y
				while vertex < vertices.size():
					var heaviest: int = vertex * per
					for slot: int in range(vertex * per, vertex * per + per):
						if weights[slot] > weights[heaviest]:
							heaviest = slot
					if weighted[heaviest] < bones.size() and bones[weighted[heaviest]] >= 0:
						floor_y = minf(floor_y, (_at_rest[weighted[heaviest]] * vertices[vertex]).y)
					for slot: int in range(vertex * per, vertex * per + per):
						if weights[slot] < RetargetedBody.CONTACT_WEIGHT and slot != heaviest:
							continue
						var bind: int = weighted[slot]
						if bind >= bones.size() or bones[bind] < 0:
							continue
						var bone: int = bones[bind]
						var local: Vector3 = _binds[bind] * vertices[vertex]
						if not _loose.is_empty() and local.length() > _loose[bone]:
							continue
						if not _reach.has(bone):
							var start := PackedFloat32Array()
							start.resize(count)
							start.fill(-INF)
							_reach[bone] = start
							var points := PackedVector3Array()
							points.resize(count)
							_best[bone] = points
						var furthest: PackedFloat32Array = _reach[bone]
						var found: PackedVector3Array = _best[bone]
						var better: bool = false
						for index: int in range(count):
							var along: float = local.dot(directions[index])
							if along > furthest[index]:
								furthest[index] = along
								found[index] = local
								better = true
						if better:
							_reach[bone] = furthest
							_best[bone] = found
					vertex += 1
					if budget >= 0 and (vertex & 127) == 0 and Time.get_ticks_usec() - started >= budget:
						_vertex = vertex
						_floor_y = floor_y
						return false
				_floor_y = floor_y
				_surface += 1
				_read = false
			_mesh += 1
			_surface = 0
			_opened = false
		_vertices = PackedVector3Array()
		_weighted = PackedInt32Array()
		_weights = PackedFloat32Array()
		done = true
		return true

	## What contact_of() returns, once step() has said it is done.
	func result() -> Dictionary:
		var contact_bones := PackedInt32Array()
		var contact_points: Array[PackedVector3Array] = []
		var head := PackedByteArray()
		for bone: int in _best:
			contact_bones.append(bone)
			contact_points.append(_best[bone])
			if RetargetedBody.is_leg(skeleton.get_bone_name(bone)):
				head.append(2)
			else:
				head.append(1 if _neck >= 0 and RetargetedBody.hangs_from(skeleton, bone, _neck) else 0)
		return {"floor": _floor_y if _floor_y != INF else 0.0, "bones": contact_bones,
			"points": contact_points, "head": head}

## True when `bone` is `ancestor` or hangs from it.
static func hangs_from(skeleton: Skeleton3D, bone: int, ancestor: int) -> bool:
	while bone >= 0:
		if bone == ancestor:
			return true
		bone = skeleton.get_bone_parent(bone)
	return false

## The turn about `axis` through `pivot` that brings the lowest of `points` up to `floor`: x the angle, signed,
## the least that does it, tried in steps of `step` up to `most` and then closed in on, or the angle that
## brings them highest where none reaches it (0 where no turn helps); y the lowest of them once turned. Which
## way comes up depends on how the body lies, so both are tried.
static func clearing_turn(points: PackedVector3Array, pivot: Vector3, axis: Vector3, floor: float, step: float,
		most: float) -> Vector2:
	var low: float = lowest_turned(points, pivot, Basis.IDENTITY)
	if low >= floor or most <= 0.0 or step <= 0.0:
		return Vector2(0.0, low)
	var way: float = 1.0
	if lowest_turned(points, pivot, Basis(axis, -step)) > lowest_turned(points, pivot, Basis(axis, step)):
		way = -1.0
	var best: float = 0.0
	var best_low: float = low
	var below: float = 0.0
	var angle: float = 0.0
	while angle < most:
		angle = minf(angle + step, most)
		var now: float = lowest_turned(points, pivot, Basis(axis, way * angle))
		if now >= floor:
			# Close in on the angle at which it just touches.
			var above: float = angle
			for _i: int in range(5):
				var middle: float = (below + above) * 0.5
				if lowest_turned(points, pivot, Basis(axis, way * middle)) >= floor:
					above = middle
				else:
					below = middle
			return Vector2(way * above, floor)
		if now > best_low:
			best = angle
			best_low = now
		below = angle
	return Vector2(way * best, best_low)

## The lowest of `points` once turned by `turn` about `pivot`.
static func lowest_turned(points: PackedVector3Array, pivot: Vector3, turn: Basis) -> float:
	var lowest: float = INF
	for point: Vector3 in points:
		lowest = minf(lowest, pivot.y + (turn * (point - pivot)).y)
	return lowest

## True for a bone of the legs or feet, in the profile's naming or Rigify's.
static func is_leg(bone: String) -> bool:
	for part: String in ["UpperLeg", "LowerLeg", "Foot", "Toes", "thigh", "shin", "foot", "toe",
			"heel"]:
		if part in bone:
			return true
	return false

## How far above its feet a skeleton's hips stand at rest, in its own space and units.
static func hip_height(skeleton: Skeleton3D, hips: int) -> float:
	var floor_y: float = INF
	for bone: String in ["LeftFoot", "LeftToes", "RightFoot", "RightToes"]:
		var index: int = skeleton.find_bone(bone)
		if index >= 0:
			floor_y = minf(floor_y, skeleton.get_bone_global_rest(index).origin.y)
	if floor_y == INF:
		return 0.0
	return skeleton.get_bone_global_rest(hips).origin.y - floor_y

## True for a body that should be animated from the library: rigged in a way this knows how to
## map, and shipping no clips of its own. A body with its own animations keeps them.
static func wants_library(body: Node) -> bool:
	var skeleton: Skeleton3D = first_skeleton(body)
	if skeleton == null:
		return false
	var has_clips: bool = false
	for node: Node in body.find_children("*", "AnimationPlayer", true, false):
		if not (node as AnimationPlayer).get_animation_list().is_empty():
			has_clips = true
	for rig: Array in TARGET_RIGS:
		if skeleton.find_bone(str(rig[0])) >= 0:
			return not has_clips or (rig.size() > 2 and TypedRead.flag_of(rig[2]))
	return false

# -- Playing ---------------------------------------------------------------------------

func clips() -> PackedStringArray:
	return player.get_animation_list() if player != null else PackedStringArray()

func has_clip(clip: String) -> bool:
	return player != null and player.has_animation(clip)

func play(clip: String, loop: bool = true) -> void:
	if not has_clip(clip):
		return
	player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	player.play(clip)

## Holds a clip at one moment instead of running it, which is how a pose that only exists as
## the first frame of an animation -- lying down, at the start of LayToIdle -- is shown.
func pose(clip: String, at: float = 0.0) -> void:
	if not has_clip(clip):
		return
	player.play(clip)
	player.seek(at, true)
	player.pause()

# -- Helpers ---------------------------------------------------------------------------

static func first_skeleton(scene: Node) -> Skeleton3D:
	var found: Array[Node] = scene.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null

static func first_player(scene: Node) -> AnimationPlayer:
	var found: Array[Node] = scene.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null

## Binds each skinned mesh under `body` whose skeleton path resolves to nothing to the nearest
## Skeleton3D above it, and returns how many it had to bind. Godot 4.7 changed the default of
## MeshInstance3D.skeleton from ".." to "". A scene imported by 4.5 left the importer's ".."
## unsaved, because it equalled the default then, so under 4.7 its meshes load bound to nothing
## and are drawn in their bind pose -- a T-pose, for the Kenney bodies -- however the skeleton
## moves. Re-importing mends the cache on one machine; this mends it wherever a stale cache is.
static func bind_skins(body: Node) -> int:
	var fixed: int = 0
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null or mesh.get_node_or_null(mesh.skeleton) is Skeleton3D:
			continue
		var up: Node = mesh.get_parent()
		while up != null and not up is Skeleton3D and up != body:
			up = up.get_parent()
		# A pack that hangs its meshes beside the skeleton rather than under it still has only
		# the one skeleton they can mean.
		var skeleton: Skeleton3D = up as Skeleton3D if up is Skeleton3D else first_skeleton(body)
		if skeleton == null:
			continue
		mesh.skeleton = NodePath("..") if skeleton == mesh.get_parent() else mesh.get_path_to(skeleton)
		fixed += 1
	return fixed

## Renames a skeleton's bones and follows the rename through to the meshes hanging off it.
## A Skin names the bones it binds to, so renaming the skeleton alone silently unbinds every
## mesh and the body stops deforming.
static func rename_rig(skeleton: Skeleton3D, mapping: Dictionary) -> void:
	# In two passes, through names nothing uses, because a rig may give one bone the name another
	# is about to take: the Modular people's Body becomes Hips while their own Hips still has it.
	var renamed := PackedInt32Array()
	for index: int in range(skeleton.get_bone_count()):
		if mapping.has(skeleton.get_bone_name(index)):
			renamed.append(index)
	var finals := PackedStringArray()
	for index: int in renamed:
		finals.append(str(mapping[skeleton.get_bone_name(index)]))
		skeleton.set_bone_name(index, "__retarget_%d" % index)
	for at: int in range(renamed.size()):
		skeleton.set_bone_name(renamed[at], finals[at])
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null:
			continue
		# Duplicated because the imported skin is a cached resource shared with every other
		# instance of this model.
		var skin: Skin = mesh.skin.duplicate(true)
		for bind: int in range(skin.get_bind_count()):
			var bound: String = str(skin.get_bind_name(bind))
			if mapping.has(bound):
				skin.set_bind_name(bind, str(mapping[bound]))
		mesh.skin = skin

## The limbs whose rests match_rest() turns, each as a bone and the child its line runs to, in the
## humanoid profile's names, parents before children.
const LIMBS: Array[Array] = [
	["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"],
	["RightUpperArm", "RightLowerArm"], ["RightLowerArm", "RightHand"],
	["LeftUpperLeg", "LeftLowerLeg"], ["LeftLowerLeg", "LeftFoot"],
	["RightUpperLeg", "RightLowerLeg"], ["RightLowerLeg", "RightFoot"],
]

## The spine's and the neck's lines, which match_rest() turns before the limbs when a rig asks for it.
const SPINE: Array[Array] = [["Spine", "Neck"], ["Neck", "Head"]]

## Turns the rests of the body's limbs to point the way the library's do, by the shortest turn,
## leaving the bind poses as they were. The retarget hands each bone its turn away from rest, so
## a body whose rest holds its arms down where the library's hold them out level had every pose's
## arms 69 degrees too low. The skin now shows the library's T at rest, which nothing ever draws.
## `into_target` takes a direction from the library's skeleton space into the body's.
## With `spine`, the spine and the neck are turned first, the same way.
static func match_rest(target: Skeleton3D, source: Skeleton3D, into_target: Basis, spine: bool = false) -> void:
	var turn_in: Basis = into_target.orthonormalized().inverse()
	var ankles_before: float = lowest_ankle(target)
	for limb: Array in (SPINE + LIMBS) if spine else LIMBS:
		var bone: int = target.find_bone(str(limb[0]))
		var child: int = target.find_bone(str(limb[1]))
		var source_bone: int = source.find_bone(str(limb[0]))
		var source_child: int = source.find_bone(str(limb[1]))
		if bone < 0 or child < 0 or source_bone < 0 or source_child < 0:
			continue
		var wanted: Vector3 = turn_in * (source.get_bone_global_rest(source_child).origin
			- source.get_bone_global_rest(source_bone).origin)
		var rest: Transform3D = global_rest(target, bone)
		var now: Vector3 = global_rest(target, child).origin - rest.origin
		if wanted.length_squared() < 0.000001 or now.length_squared() < 0.000001:
			continue
		var turned := Transform3D(Basis(Quaternion(now.normalized(), wanted.normalized())) * rest.basis, rest.origin)
		var parent: int = target.get_bone_parent(bone)
		var above: Transform3D = global_rest(target, parent) if parent >= 0 else Transform3D.IDENTITY
		target.set_bone_rest(bone, above.affine_inverse() * turned)
	# Straightened, the legs reach further down than the skin's own stance, and the feet would stand
	# in the floor (0.022 of height on the Modular King): the hips are raised by what they gained.
	var gained: float = ankles_before - lowest_ankle(target)
	var hips: int = target.find_bone("Hips")
	if hips >= 0 and gained > 0.0 and ankles_before != INF:
		var raised: Transform3D = global_rest(target, hips)
		raised.origin.y += gained
		var parent: int = target.get_bone_parent(hips)
		var above: Transform3D = global_rest(target, parent) if parent >= 0 else Transform3D.IDENTITY
		target.set_bone_rest(hips, above.affine_inverse() * raised)
	target.reset_bone_poses()

## The height of the lower ankle at rest, in the skeleton's space, or INF where it has no feet.
static func lowest_ankle(skeleton: Skeleton3D) -> float:
	var lowest: float = INF
	for name: String in ["LeftFoot", "RightFoot"]:
		var bone: int = skeleton.find_bone(name)
		if bone >= 0:
			lowest = minf(lowest, global_rest(skeleton, bone).origin.y)
	return lowest

## A bone's rest in the skeleton's space, walked up from the bones' own rests, so that it follows
## rests changed a moment before.
static func global_rest(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var combined := Transform3D.IDENTITY
	while bone >= 0:
		combined = skeleton.get_bone_rest(bone) * combined
		bone = skeleton.get_bone_parent(bone)
	return combined

## Hangs `bone` from `parent` instead, keeping where it stands at rest, so the skin bound to it is
## unchanged. Godot wants a parent's index below its child's; a move that would break that is not
## made.
static func reparent_bone(skeleton: Skeleton3D, bone_name: String, parent_name: String) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var parent: int = skeleton.find_bone(parent_name)
	if bone < 0 or parent < 0 or parent >= bone:
		return
	var global_rest: Transform3D = skeleton.get_bone_global_rest(bone)
	skeleton.set_bone_parent(bone, parent)
	skeleton.set_bone_rest(bone, skeleton.get_bone_global_rest(parent).affine_inverse() * global_rest)
	skeleton.reset_bone_pose(bone)

static func clear_owner(node: Node) -> void:
	node.owner = null
	for child: Node in node.get_children():
		clear_owner(child)

## The transform of `node` expressed in `ancestor`'s space, walked rather than taken from
## global_transform so that it works before the scene is in the tree.
static func relative_transform(node: Node3D, ancestor: Node) -> Transform3D:
	var combined := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != ancestor:
		var spatial := walker as Node3D
		if spatial != null:
			combined = spatial.transform * combined
		walker = walker.get_parent()
	return combined
