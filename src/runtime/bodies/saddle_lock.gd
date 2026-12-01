extends SkeletonModifier3D

# A rider's legs held in the saddle while its arms fight (FIX.16.1).
#
# A figure on a mount sits the ride pose (PoseLibrary.RIDE), and a swing, a hit or a dodge played
# over it would stand it up in the stirrups: every one-shot is a whole-body clip. This modifier sits
# on the library's skeleton, ahead of the retarget, and writes the ride pose back onto the root, the
# hips and the legs after the clip has posed them, so what reaches the body is the clip from the
# waist up and the saddle below. The pose is read once from the ride clip's own keys, not recorded
# from whatever was showing, so a crossfade or a breath under way is never frozen into the legs.
#
# Held hips would take the swing's twist and the duck's lean out of the trunk with them, since that
# is where much of it happens; the hips' turn in the clip is handed on to the spine instead, no more
# than SPINE_REACH, so the upper body still turns the way the clip meant and a stagger cannot fold
# the rider over its mount's neck.
#
# EntityView keeps it for as long as the figure is mounted and fades it in and out through the
# modifier's own `influence`, so the crossfade into a one-shot, its end on a timer and the crossfade
# back to the ride pose are all covered without following the one-shot itself. While the ride pose
# itself shows, it writes what is there already. Like every modifier its work is undone once the
# frame's skeleton update is over.
#
# A rider fighting turns in the saddle (2026-10-01): `aim` turns the trunk towards the one fought, about the
# skeleton's up axis, and `bend` leans it into a blow, back from one taken or aside in a dodge, in the turned
# trunk's own frame. Both are spread over the spine and the chest's bones, and the neck takes a share of the turn so the
# head looks where the arms strike. The clip's hip turn handed on and the aim together stay within TRUNK_REACH.

## The bones held, by the humanoid profile's names: position and turn for the root and the hips,
## the turn alone for the legs.
const HELD: PackedStringArray = ["Root", "Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
const PLACED: PackedStringArray = ["Root", "Hips"]
## The most of the clip's hip turn handed on to the spine, in degrees.
const SPINE_REACH: float = 35.0

## The most the trunk turns from the saddle's line, the clip's hip turn and the aim together, in degrees.
const TRUNK_REACH: float = 75.0
## The share of the aim the neck adds on top of the trunk's.
const NECK_SHARE: float = 0.2

## The trunk's turn towards the one fought, in radians about the skeleton's up axis: positive to the figure's
## left. Set by EntityView every frame.
var aim: float = 0.0
## The trunk's lean in the aimed frame, in radians: x to the figure's right, y forward.
var bend := Vector2.ZERO
var chest: int = -1
var upper_chest: int = -1
var neck: int = -1

var bones: PackedInt32Array = []
var turns: Array[Quaternion] = []
var places: Array = []
var root: int = -1
var hips: int = -1
var spine: int = -1
## The ride pose's own turn of the root and the hips together, which the clip's is measured from.
var seat_turn := Quaternion.IDENTITY
## Where the ride pose puts the hips, in the skeleton's space: RetargetedBody's hip motion moves the
## body's hips by it while the lock holds.
var seat_origin := Vector3.ZERO

## Reads the ride pose from `clip`, whose tracks address `skeleton`'s bones by name, and returns
## whether it found the hips: a body the lock cannot hold is left to today's rule (EntityView.act()).
func take(skeleton: Skeleton3D, clip: Animation) -> bool:
	bones.clear()
	turns.clear()
	places.clear()
	root = skeleton.find_bone("Root")
	hips = skeleton.find_bone("Hips")
	spine = skeleton.find_bone("Spine")
	chest = skeleton.find_bone("Chest")
	upper_chest = skeleton.find_bone("UpperChest")
	neck = skeleton.find_bone("Neck")
	if hips < 0 or clip == null:
		return false
	for name: String in HELD:
		var bone: int = skeleton.find_bone(name)
		if bone < 0:
			continue
		var turn: Quaternion = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var place: Variant = null
		for track: int in range(clip.get_track_count()):
			var path: NodePath = clip.track_get_path(track)
			if path.get_subname_count() == 0 or str(path.get_subname(0)) != name:
				continue
			match clip.track_get_type(track):
				Animation.TYPE_ROTATION_3D:
					turn = clip.rotation_track_interpolate(track, 0.0)
				Animation.TYPE_POSITION_3D:
					if name in PLACED:
						place = clip.position_track_interpolate(track, 0.0)
		if place == null and name in PLACED:
			place = skeleton.get_bone_rest(bone).origin
		bones.append(bone)
		turns.append(turn)
		places.append(place)
	var root_turn: Quaternion = turn_of(root)
	seat_turn = root_turn * turn_of(hips)
	seat_origin = seat_pose(skeleton, hips).origin
	return true

## A bone's place in the skeleton's space in the ride pose: the held bones as held, the others at rest.
func seat_pose(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var at: int = bones.find(bone)
	var own: Transform3D = skeleton.get_bone_rest(bone)
	if at >= 0:
		own.basis = Basis(turns[at]) * Basis.from_scale(own.basis.get_scale())
		if places[at] != null:
			own.origin = places[at]
	var parent: int = skeleton.get_bone_parent(bone)
	return seat_pose(skeleton, parent) * own if parent >= 0 else own

func turn_of(bone: int) -> Quaternion:
	var at: int = bones.find(bone)
	return turns[at] if at >= 0 else Quaternion.IDENTITY

func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or hips < 0:
		return
	var clip_turn: Quaternion = skeleton.get_bone_pose_rotation(hips)
	if root >= 0:
		clip_turn = skeleton.get_bone_pose_rotation(root) * clip_turn
	for index: int in range(bones.size()):
		skeleton.set_bone_pose_rotation(bones[index], turns[index])
		if places[index] != null:
			var bone_place: Vector3 = places[index]
			skeleton.set_bone_pose_position(bones[index], bone_place)
	if spine < 0:
		return
	# The clip's hip turn, from the seat's, carried by the spine: spine' = seat^-1 * clip * spine.
	var handed: Quaternion = (seat_turn.inverse() * clip_turn).normalized()
	if handed.w < 0.0:
		handed = -handed
	var angle: float = handed.get_angle()
	var most: float = deg_to_rad(SPINE_REACH)
	if angle > most:
		handed = Quaternion.IDENTITY.slerp(handed, most / angle)
		angle = most
	skeleton.set_bone_pose_rotation(spine, handed * skeleton.get_bone_pose_rotation(spine))
	if is_zero_approx(aim) and bend == Vector2.ZERO:
		return
	# The turn in the saddle and the lean, about the skeleton's own axes whatever the trunk's pose: half on the
	# spine and half on the chest where the rig has one.
	var room: float = maxf(0.0, deg_to_rad(TRUNK_REACH) - angle)
	var turn: float = clampf(aim, -room, room)
	var trunk := PackedInt32Array([spine])
	for bone: int in [chest, upper_chest]:
		if bone >= 0:
			trunk.append(bone)
	var share: float = 1.0 / float(trunk.size())
	var lean: Quaternion = Quaternion(Vector3.RIGHT, bend.y * share) * Quaternion(Vector3.BACK, bend.x * share)
	# Each bone turns its share further and leans its share in the frame turned so far, so that the whole is
	# the full turn and then the full lean towards where the trunk now faces.
	var turned: float = 0.0
	for bone: int in trunk:
		var before: float = turned
		turned += turn * share
		turn_in_space(skeleton, bone, Quaternion(Vector3.UP, turned) * lean * Quaternion(Vector3.UP, -before))
	if neck >= 0:
		turn_in_space(skeleton, neck, Quaternion(Vector3.UP, aim * NECK_SHARE))

## Turns `bone` by `by`, a turn in the skeleton's space, on top of its pose.
static func turn_in_space(skeleton: Skeleton3D, bone: int, by: Quaternion) -> void:
	var parent: int = skeleton.get_bone_parent(bone)
	var above := Quaternion.IDENTITY
	if parent >= 0:
		above = skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, (above.inverse() * by * above * skeleton.get_bone_pose_rotation(bone)).normalized())
