extends SkeletonModifier3D

# A little life in a held pose. A figure sitting, resting, asleep or lying hurt is shown by a pose
# clip of a single frame, and a body that does not move at all reads as a statue, or as dead. This
# turns the chest and the head a few degrees in the rhythm of breathing, and for a figure that is
# down and dazed, rolls the head slowly from side to side. A standing figure's clips already
# breathe, so EntityView turns this off for them.
#
# It is a modifier on the body's own skeleton, run before RetargetedBody's hip motion, so that the
# neck bend which keeps a lying head out of the floor allows for it. Like every modifier its work
# is undone once the frame's skeleton update is over, so nothing builds up while a pose is held.

## How far the chest turns with each breath, in degrees, and how long a breath takes.
var breathe: float = 0.0
const BREATH_SECONDS: float = 4.2
## How far the head rolls while dazed, in degrees, and how long one sway takes.
var daze: float = 0.0
const DAZE_SECONDS: float = 3.1

var chest: int = -1
var neck: int = -1
var head: int = -1
## The two bones whose line runs across the body, the axis a breath turns on; -1 where the body has
## no arms, when the skeleton's own X axis is used.
var left: int = -1
var right: int = -1
var hips: int = -1
var clock: float = 0.0

## Finds the bones by the names the rigs in use give them: the humanoid profile's (every retargeted
## body), Quaternius's animals and monsters, and Kenney's.
func find_bones(skeleton: Skeleton3D) -> void:
	chest = first_bone(skeleton, ["UpperChest", "Chest", "Torso", "Torso2", "Spine", "chest", "torso", "spine"])
	neck = first_bone(skeleton, ["Neck", "Neck1", "neck"])
	head = first_bone(skeleton, ["Head", "head"])
	left = first_bone(skeleton, ["LeftUpperArm", "UpperArm.L", "arm-left"])
	right = first_bone(skeleton, ["RightUpperArm", "UpperArm.R", "arm-right"])
	hips = first_bone(skeleton, ["Hips", "Body", "hips", "root"])

static func first_bone(skeleton: Skeleton3D, names: Array) -> int:
	for bone_name: Variant in names:
		var index: int = skeleton.find_bone(str(bone_name))
		if index >= 0:
			return index
	return -1

func _process_modification_with_delta(delta: float) -> void:
	clock += delta
	if breathe <= 0.0 and daze <= 0.0:
		return
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	var across := Vector3.RIGHT
	if left >= 0 and right >= 0:
		var line: Vector3 = skeleton.get_bone_global_pose(left).origin - skeleton.get_bone_global_pose(right).origin
		if line.length_squared() > 0.000001:
			across = line.normalized()
	if breathe > 0.0:
		var breath: float = deg_to_rad(breathe) * sin(clock * TAU / BREATH_SECONDS)
		turn(skeleton, chest, across, breath)
		# The head keeps its gaze while the chest rises under it.
		turn(skeleton, head, across, -breath * 0.5)
	if daze > 0.0 and neck >= 0:
		# Rolled about the line of the spine, whichever way the body lies.
		var along := Vector3.UP
		if hips >= 0:
			var spine: Vector3 = skeleton.get_bone_global_pose(neck).origin - skeleton.get_bone_global_pose(hips).origin
			if spine.length_squared() > 0.000001:
				along = spine.normalized()
		turn(skeleton, neck, along, deg_to_rad(daze) * sin(clock * TAU / DAZE_SECONDS))

## Turns `bone` by `angle` about `axis`, given in the skeleton's space.
static func turn(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if bone < 0 or absf(angle) < 0.00001:
		return
	var global: Basis = skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var local_axis: Vector3 = (global.inverse() * axis).normalized()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion(local_axis, angle))
