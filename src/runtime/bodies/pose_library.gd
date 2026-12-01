extends RefCounted

# Poses the animation library has no clip for, built once from its own frames.
#
# MUME puts a character on the floor far more often than the Universal Animation Library does:
# sitting, resting, asleep, knocked down, lying hurt, and riding. The library has a chair sit, a
# figure getting up off its back, and a mechanic kneeling at a job, but no one sitting on the
# ground, lying still, or astride anything. Each pose here is a single frame of a library clip,
# some of them with a few bones turned in code, and is written as a one-key looping Animation
# into the same shared library as the clips. A figure then binds and plays it like any other
# clip, and the retarget carries it onto every body.
#
# The frames were chosen by measuring the mannequin headlessly, not by eye (its hips and head
# over the clip, the lean of its trunk; the mannequin faces +Z, its left is +X):
#
#     LayToIdle 0.0   hips 0.04, head 0.09, trunk 84 degrees back    flat on its back
#     LayToIdle 0.4   hips 0.03, head 0.45, trunk 49 degrees back,   reclining on both hands,
#                     both hands on the floor, knees up              the hips still down
#     LayToIdle 0.5+  the hips leave the floor (0.09, then 0.19 at 0.6 and 0.29 at 0.7), one
#                     hand up: it is rising into a crouch, not sitting
#     Fixing_Kneeling 0.8 to 4.0   one knee on the floor, hips 0.41, trunk 44 degrees forward
#     Sitting_Idle    hips 0.54, trunk 13 degrees forward, hands in the lap: a chair

## Names the poses are added under. Each is also the clip name EntityView's rows look for.
const SIT: String = "Pose_Sit"
const REST: String = "Pose_Rest"
const LIE: String = "Pose_Lie"
const KNEEL: String = "Pose_Kneel"
const RIDE: String = "Pose_Ride"

## The frames, as measured above.
const LIE_FRAME: Array = ["LayToIdle", 0.0]
const REST_FRAME: Array = ["LayToIdle", 0.4]
const KNEEL_FRAME: Array = ["Fixing_Kneeling", 2.0]
const SEATED_FRAME: Array = ["Sitting_Idle", 0.0]

## How high the mannequin's hips sit on the ground cross-legged, in its metres: a little above
## where they lie (0.04), since sitting up puts the weight on the seat rather than the back.
const FLOOR_SIT_HIPS: float = 0.11
## The thighs of a cross-legged sit: how far each turns out from straight ahead, and how far it
## rises above level. The shins then cross in front, the left one ahead of the right.
const SIT_THIGH_OUT: float = 50.0
const SIT_THIGH_UP: float = 12.0
const SIT_SHIN_BACK: Vector2 = Vector2(20.0, 35.0)
const SIT_SHIN_DOWN: float = 3.0
## Straightening the kneel: each bone of the back and neck and how far it is turned back, in
## degrees. The clip leans 44 degrees over its work, hips to neck, with its head hung over it;
## turned back by these it kneels nearly upright, looking ahead. Only bones the clips animate are
## turned: the library never keys Spine, so a turn given to it would outlast the pose, carried into
## every clip played after it.
const KNEEL_STRAIGHTEN: Array = [["Chest", 30.0], ["UpperChest", 16.0], ["Neck", 30.0]]
## A rider astride: each thigh 35 degrees out from the middle and 70 forward of hanging, and the
## knee bent 80 degrees, so the shin hangs down the mount's flank a little behind the knee.
const RIDE_THIGH_OUT: float = 35.0
const RIDE_THIGH_FORWARD: float = 70.0
const RIDE_KNEE: float = 80.0
## How long each pose clip is. It holds one key, so this only sets how often a loop comes round.
const LENGTH: float = 1.0

## Builds every pose into `library` from the frames of its clips, through `player`, which must be
## playing `library` on `skeleton` (the library's own rig, named after the humanoid profile).
## Leaves the player stopped. A pose whose frame is missing is left out; EntityView falls back.
static func add_poses(player: AnimationPlayer, skeleton: Skeleton3D, library: AnimationLibrary) -> void:
	var template: Animation = library.get_animation("Idle") if library.has_animation("Idle") else null
	if template == null or skeleton == null:
		return
	if frame(player, LIE_FRAME):
		library.add_animation(LIE, record(skeleton, template))
	if frame(player, REST_FRAME):
		library.add_animation(REST, record(skeleton, template))
	if frame(player, KNEEL_FRAME):
		straighten(skeleton)
		library.add_animation(KNEEL, record(skeleton, template))
	if frame(player, SEATED_FRAME):
		sit_cross_legged(skeleton)
		library.add_animation(SIT, record(skeleton, template))
	if frame(player, SEATED_FRAME):
		sit_astride(skeleton)
		library.add_animation(RIDE, record(skeleton, template))
	player.stop()
	skeleton.reset_bone_poses()

## Puts the rig in one frame of a clip. False when the library has no such clip.
static func frame(player: AnimationPlayer, at: Array) -> bool:
	var clip: String = str(at[0])
	if not player.has_animation(clip):
		return false
	player.play(clip, 0.0)
	player.seek(TypedRead.num_of(at[1]), true)
	player.pause()
	return true

## The rig's pose as it stands now, as a one-key looping clip on the same tracks as `template`.
static func record(skeleton: Skeleton3D, template: Animation) -> Animation:
	var pose := Animation.new()
	pose.length = LENGTH
	pose.loop_mode = Animation.LOOP_LINEAR
	for track: int in range(template.get_track_count()):
		var path: NodePath = template.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone: int = skeleton.find_bone(str(path.get_subname(0)))
		if bone < 0:
			continue
		var kind: Animation.TrackType = template.track_get_type(track)
		if kind == Animation.TYPE_ROTATION_3D:
			var added: int = pose.add_track(Animation.TYPE_ROTATION_3D)
			pose.track_set_path(added, path)
			pose.rotation_track_insert_key(added, 0.0, skeleton.get_bone_pose_rotation(bone))
		elif kind == Animation.TYPE_POSITION_3D:
			var added: int = pose.add_track(Animation.TYPE_POSITION_3D)
			pose.track_set_path(added, path)
			pose.position_track_insert_key(added, 0.0, skeleton.get_bone_pose_position(bone))
	return pose

## Turns `bone` so that the line from it to `child` points along `direction`, in the skeleton's
## space, by the shortest turn from where it points now: whatever twist the frame gave it is kept.
static func aim(skeleton: Skeleton3D, bone_name: String, child_name: String, direction: Vector3) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var child: int = skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		return
	var pose: Transform3D = global_pose(skeleton, bone)
	var now: Vector3 = global_pose(skeleton, child).origin - pose.origin
	if now.length_squared() < 0.000001:
		return
	var turn := Quaternion(now.normalized(), direction.normalized())
	set_global_basis(skeleton, bone, Basis(turn) * pose.basis.orthonormalized())

## Turns `bone` about `axis`, in the skeleton's space, by `degrees`.
static func turn(skeleton: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose: Transform3D = global_pose(skeleton, bone)
	set_global_basis(skeleton, bone, Basis(axis.normalized(), deg_to_rad(degrees)) * pose.basis.orthonormalized())

static func set_global_basis(skeleton: Skeleton3D, bone: int, global_basis: Basis) -> void:
	var parent: int = skeleton.get_bone_parent(bone)
	var above: Basis = global_pose(skeleton, parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	skeleton.set_bone_pose_rotation(bone, (above.inverse() * global_basis).get_rotation_quaternion())

## A bone's pose in the skeleton's space, walked up from the bones' own local poses: what the
## animation or the code here last set, without any modifier's work on top.
static func global_pose(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var combined := Transform3D.IDENTITY
	while bone >= 0:
		var local := Transform3D(Basis(skeleton.get_bone_pose_rotation(bone)).scaled(skeleton.get_bone_pose_scale(bone)),
			skeleton.get_bone_pose_position(bone))
		combined = local * combined
		bone = skeleton.get_bone_parent(bone)
	return combined

## Moves the hips so that they are at `where` in the skeleton's space.
static func place_hips(skeleton: Skeleton3D, where: Vector3) -> void:
	var hips: int = skeleton.find_bone("Hips")
	if hips < 0:
		return
	var parent: int = skeleton.get_bone_parent(hips)
	var above: Transform3D = global_pose(skeleton, parent) if parent >= 0 else Transform3D.IDENTITY
	skeleton.set_bone_pose_position(hips, above.affine_inverse() * where)

## The kneel of Fixing_Kneeling, with the trunk turned back off the work it bends over.
static func straighten(skeleton: Skeleton3D) -> void:
	# The mannequin faces +Z, so leaning back is a negative turn about +X.
	for step: Array in KNEEL_STRAIGHTEN:
		turn(skeleton, str(step[0]), Vector3.RIGHT, -TypedRead.num_of(step[1]))
	# The clip's hands are busy at a job in front; here they hang, resting by the raised knee.
	for side: int in [1, -1]:
		var prefix: String = "Left" if side == 1 else "Right"
		aim(skeleton, prefix + "UpperArm", prefix + "LowerArm", Vector3(side * 0.2, -0.95, 0.2))
		aim(skeleton, prefix + "LowerArm", prefix + "Hand", Vector3(side * 0.1, -0.55, 0.8))

## Sitting on the ground, legs crossed: the chair sit's upright trunk and hands in the lap, with
## the hips dropped to the floor under where they stand and the legs folded in front.
static func sit_cross_legged(skeleton: Skeleton3D) -> void:
	var hips: int = skeleton.find_bone("Hips")
	if hips < 0:
		return
	var rest: Vector3 = skeleton.get_bone_global_rest(hips).origin
	place_hips(skeleton, Vector3(rest.x, FLOOR_SIT_HIPS, rest.z))
	var out: float = deg_to_rad(SIT_THIGH_OUT)
	var up: float = deg_to_rad(SIT_THIGH_UP)
	var down: float = deg_to_rad(SIT_SHIN_DOWN)
	for side: int in [1, -1]:
		var prefix: String = "Left" if side == 1 else "Right"
		aim(skeleton, prefix + "UpperLeg", prefix + "LowerLeg",
			Vector3(side * sin(out) * cos(up), sin(up), cos(out) * cos(up)))
		var back: float = deg_to_rad(SIT_SHIN_BACK.x if side == 1 else SIT_SHIN_BACK.y)
		aim(skeleton, prefix + "LowerLeg", prefix + "Foot",
			Vector3(-side * cos(back) * cos(down), -sin(down), -sin(back) * cos(down)))

## Astride a mount: the chair sit's trunk and hands low in the lap, holding the reins, the hips
## left where they stand -- EntityView sets the rider on the saddle by them -- and the legs round
## the mount's barrel.
static func sit_astride(skeleton: Skeleton3D) -> void:
	var hips: int = skeleton.find_bone("Hips")
	if hips < 0:
		return
	place_hips(skeleton, skeleton.get_bone_global_rest(hips).origin)
	var out: float = deg_to_rad(RIDE_THIGH_OUT)
	var forward: float = deg_to_rad(RIDE_THIGH_FORWARD)
	for side: int in [1, -1]:
		var prefix: String = "Left" if side == 1 else "Right"
		var thigh := Vector3(side * sin(out), -cos(out) * cos(forward), cos(out) * sin(forward)).normalized()
		aim(skeleton, prefix + "UpperLeg", prefix + "LowerLeg", thigh)
		# The knee bends about the line across the thigh, the shin swinging back under it.
		var across: Vector3 = thigh.cross(Vector3.DOWN).normalized()
		if across.length_squared() < 0.0001:
			across = Vector3.RIGHT
		var shin: Vector3 = thigh.rotated(across, deg_to_rad(RIDE_KNEE))
		if shin.z > thigh.z:
			shin = thigh.rotated(across, -deg_to_rad(RIDE_KNEE))
		aim(skeleton, prefix + "LowerLeg", prefix + "Foot", shin)
