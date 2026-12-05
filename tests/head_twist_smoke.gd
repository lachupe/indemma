# tier: fast
extends "res://tests/test_support.gd"

# A head turned aside turns on the whole neck, never on one joint alone (FIX.917):
#
#     ./run.sh --headless --script tests/head_twist_smoke.gd
#
# The library's clips turn the head alone about the neck's line, up to 72 degrees, and the cast loop 46 for as long as a
# spell lasts. A body whose chin and beard are skinned partly to the neck, the chest and the collarbones -- the dwarves,
# and every Tripo and Meshy body more or less -- had its mouth and beard dragged round under a face that turned without
# them. The rule, on every installed player body built through the retarget: in the clips whose head turns furthest
# about the neck (read from the clips' own Head track) and in every cast clip, at the moment of the furthest turn, no
# joint of the neck turns the head about the neck's line by more than HEAD_ON_NECK_MOST; and the head still looks
# aside, turned about the neck's line on the chest by most of what the clip asked.

## The most a head may turn about the neck's line on one joint, in degrees: a neck's turn spreads over its joints.
const HEAD_ON_NECK_MOST: float = 40.0
## How much of the clip's turn of the head the body must still show on the chest: the look is kept, only spread.
const LOOK_KEPT: float = 0.8
## How many of the library's clips that turn the head furthest are tried, beside the cast clips.
const WORST: int = 6
const CAST: PackedStringArray = ["Spell_Simple_Enter", "Spell_Simple_Idle", "Spell_Simple_Shoot", "Spell_Simple_Exit"]

var failed: bool = false
var poses: Array[Transform3D] = []
var posed: bool = false

func run() -> void:
	var races := ProfileRaces.new()
	var bodies := PackedStringArray()
	for race: Dictionary in races.races:
		for path: String in races.bodies(str(race.get("id", ""))):
			if not path in bodies:
				bodies.append(path)
	check(bodies.size() > 5, "the races offer installed bodies (%d)" % bodies.size())
	var holder := Node3D.new()
	root.add_child(holder)
	var clips: Dictionary = {}
	var tried: int = 0
	for path: String in bodies:
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		if not rig.build(path):
			rig.queue_free()
			continue
		if clips.is_empty():
			clips = turning_clips(rig)
			check(clips.size() >= WORST, "the library has clips that turn the head (%d tried)" % clips.size())
		var skeleton: Skeleton3D = rig.target_skeleton
		var neck: int = skeleton.find_bone("Neck")
		var head: int = skeleton.find_bone("Head")
		var chest: int = skeleton.get_bone_parent(neck) if neck >= 0 else -1
		if neck < 0 or head < 0 or chest < 0 or skeleton.get_bone_parent(head) != neck:
			rig.queue_free()
			continue
		tried += 1
		skeleton.skeleton_updated.connect(on_updated.bind(skeleton))
		var axis: Vector3 = skeleton.get_bone_rest(head).origin.normalized()
		var library: Skeleton3D = rig.source_skeleton
		var worst: float = 0.0
		var worst_clip: String = ""
		var lost: String = ""
		for clip: String in clips:
			rig.pose(clip, float(clips[clip][0]))
			for frame: int in range(2):
				posed = false
				while not posed:
					await process_frame
			var on_neck: float = absf(rad_to_deg(twist_on(poses, skeleton, head, neck, axis)))
			if on_neck > worst:
				worst = on_neck
				worst_clip = clip
			# The head's turn about the neck's line on the chest, the neck's and the head's together, against the
			# library's own figure playing the same frame.
			var shown: float = absf(rad_to_deg(look(skeleton, poses, head, neck, chest)))
			var asked: float = absf(rad_to_deg(look(library, library_poses(library), library.find_bone("Head"),
				library.find_bone("Neck"), library.get_bone_parent(library.find_bone("Neck")))))
			if shown < asked * LOOK_KEPT - 5.0:
				lost += " %s: %.0f of the clip's %.0f degrees;" % [clip, shown, asked]
		var name: String = path.get_file().get_basename()
		print("head_twist: %s turns the head on one joint at most %.0f degrees (%s)" % [name, worst, worst_clip])
		check(worst <= HEAD_ON_NECK_MOST,
			"%s: no joint turns the head about the neck by more than %.0f degrees (%.0f in %s)" % [
				name, HEAD_ON_NECK_MOST, worst, worst_clip])
		check(lost.is_empty(), "%s: the head still looks aside as the clip has it (%s)" % [name, lost])
		skeleton.skeleton_updated.disconnect(on_updated)
		rig.queue_free()
		await process_frame
	check(tried > 5, "bodies with a neck and a head were tried (%d)" % tried)
	holder.queue_free()
	if not failed:
		print("head twist smoke OK: %d bodies, %d clips; a head turned aside turns on the neck as well" % [tried, clips.size()])
	end_test(1 if failed else 0)

func on_updated(skeleton: Skeleton3D) -> void:
	poses.clear()
	for bone: int in range(skeleton.get_bone_count()):
		poses.append(skeleton.get_bone_global_pose(bone))
	posed = true

static func library_poses(library: Skeleton3D) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for bone: int in range(library.get_bone_count()):
		found.append(library.get_bone_global_pose(bone))
	return found

## How far the head is turned about the neck's line on the chest, from where it stands at rest: what the eye reads as
## looking aside, whichever joints carry it.
static func look(skeleton: Skeleton3D, at: Array[Transform3D], head: int, neck: int, chest: int) -> float:
	var now: Basis = (at[chest].affine_inverse() * at[head]).basis.orthonormalized()
	var rest: Basis = (skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(head)).basis.orthonormalized()
	var line: Vector3 = (skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(head).origin
		- skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(neck).origin).normalized()
	return RetargetedBody.twist_about(now.get_rotation_quaternion() * rest.get_rotation_quaternion().inverse(), line)

## How far `bone` is turned about `axis` (in its parent's space, towards where it stands) on `parent`, from its rest.
static func twist_on(at: Array[Transform3D], skeleton: Skeleton3D, bone: int, parent: int, axis: Vector3) -> float:
	var local: Basis = (at[parent].affine_inverse() * at[bone]).basis.orthonormalized()
	var turn: Quaternion = local.get_rotation_quaternion() * skeleton.get_bone_rest(bone).basis.get_rotation_quaternion().inverse()
	return RetargetedBody.twist_about(turn, axis)

## The clips to try, each with the moment its head turns furthest about the neck and that turn in degrees, read from
## the clips' own Head track on the library's skeleton: the WORST furthest and the cast's.
static func turning_clips(rig: RetargetedBody) -> Dictionary:
	var library: Skeleton3D = rig.source_skeleton
	var head: int = library.find_bone("Head")
	var axis: Vector3 = library.get_bone_rest(head).origin.normalized()
	var rest: Quaternion = library.get_bone_rest(head).basis.get_rotation_quaternion()
	var found: Array[Array] = []
	for clip: String in rig.clips():
		var animation: Animation = rig.player.get_animation(clip)
		var track: int = -1
		for index: int in range(animation.get_track_count()):
			var path: NodePath = animation.track_get_path(index)
			if animation.track_get_type(index) == Animation.TYPE_ROTATION_3D and path.get_subname_count() > 0 \
					and str(path.get_subname(0)) == "Head":
				track = index
		if track < 0 or animation.length <= 0.0:
			continue
		var most: float = 0.0
		var when: float = 0.0
		for step: int in range(25):
			var at: float = animation.length * float(step) / 24.0
			var turn: float = absf(rad_to_deg(RetargetedBody.twist_about(
				animation.rotation_track_interpolate(track, at) * rest.inverse(), axis)))
			if turn > most:
				most = turn
				when = at
		found.append([most, clip, when])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var chosen: Dictionary = {}
	for index: int in range(found.size()):
		var entry: Array = found[index]
		if index < WORST or str(entry[1]) in CAST:
			chosen[str(entry[1])] = [float(entry[2]), float(entry[0])]
	return chosen
