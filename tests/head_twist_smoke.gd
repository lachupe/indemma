# tier: fast
extends "res://tests/test_support.gd"

# A head turned aside turns on the whole neck, never on one joint alone (FIX.917):
#
#     ./run.sh --headless --script tests/head_twist_smoke.gd
#
# The library's clips turn the head mostly alone about the neck's line, up to 72 degrees on the neck, and the cast loop
# 44 for as long as a spell lasts. A body whose chin and beard are skinned partly to the neck, the chest and the
# collarbones -- the dwarves, and every Tripo and Meshy body more or less -- had its mouth and beard dragged round under
# a face that turned without them. The rule, on every installed player body built through the retarget, in every cast
# clip and the library's clips that turn the head furthest (read from the clips' own Neck and Head tracks), at the
# moment of the furthest turn:
#   - spread: neither the neck joint (on the chest) nor the head joint (on the neck) turns about the neck's line by
#     more than half the whole look, give or take SPREAD_SLACK: two joints, the turn spread evenly over them;
#   - look kept: the head's turn about the neck's line on the chest -- what the eye reads as looking aside -- is the
#     same, within LOOK_SLACK, as the same body shows with the spread switched off: the look is spread, never lost.
# No absolute limit: a body has two joints in its neck, so a look of 97 degrees (Sword_Light_C) leaves 48 on each, and
# no retarget can make it less without losing the look.

## How far a joint may carry more than its share, in degrees: the neck's and the head's lines differ by a few degrees,
## and the head turned back on the neck is a twist only to first order.
const SPREAD_SLACK: float = 5.0
## How far the look may move when the turn is spread, in degrees: the head is put back where the clip had it exactly,
## so only rounding is left.
const LOOK_SLACK: float = 1.0
## How many of the library's clips that turn the head furthest are tried, beside the cast clips.
const WORST: int = 8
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
	var most_on_joint: float = 0.0
	var most_where: String = ""
	for path: String in bodies:
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		if not rig.build(path):
			rig.queue_free()
			continue
		if clips.is_empty():
			clips = turning_clips(rig)
			check(clips.size() >= WORST + CAST.size(), "the library has the cast clips and clips that turn the head (%d tried)" % clips.size())
		var skeleton: Skeleton3D = rig.target_skeleton
		var neck: int = skeleton.find_bone("Neck")
		var head: int = skeleton.find_bone("Head")
		var chest: int = skeleton.get_bone_parent(neck) if neck >= 0 else -1
		if neck < 0 or head < 0 or chest < 0 or skeleton.get_bone_parent(head) != neck:
			rig.queue_free()
			continue
		var name: String = path.get_file().get_basename()
		check(rig.neck_share != null, "%s: a body with a neck and a head spreads the head's turn" % name)
		if rig.neck_share == null:
			rig.queue_free()
			continue
		tried += 1
		skeleton.skeleton_updated.connect(on_updated.bind(skeleton))
		# The neck's line: in the neck's space for the head's turn, in the chest's for the neck's.
		var axis: Vector3 = skeleton.get_bone_rest(head).origin.normalized()
		var neck_axis: Vector3 = skeleton.get_bone_rest(neck).basis * axis
		var uneven: String = ""
		var lost: String = ""
		for clip: String in clips:
			rig.neck_share.active = false
			await posed_at(rig, clip, float(clips[clip]))
			var unspread: float = look(skeleton, poses, head, neck, chest)
			rig.neck_share.active = true
			await posed_at(rig, clip, float(clips[clip]))
			var whole: float = absf(rad_to_deg(look(skeleton, poses, head, neck, chest)))
			var on_neck: float = absf(rad_to_deg(twist_on(poses, skeleton, head, neck, axis)))
			var on_chest: float = absf(rad_to_deg(twist_on(poses, skeleton, neck, chest, neck_axis)))
			if maxf(on_chest, on_neck) > whole * 0.5 + SPREAD_SLACK:
				uneven += " %s: %.0f on the neck, %.0f on the head of %.0f;" % [clip, on_chest, on_neck, whole]
			var moved: float = absf(rad_to_deg(angle_difference(unspread, look(skeleton, poses, head, neck, chest))))
			if moved > LOOK_SLACK:
				lost += " %s: the look moved %.1f degrees;" % [clip, moved]
			if maxf(on_neck, on_chest) > most_on_joint:
				most_on_joint = maxf(on_neck, on_chest)
				most_where = "%s in %s" % [name, clip]
		check(uneven.is_empty(), "%s: the head's turn is spread over the neck's joints (%s)" % [name, uneven])
		check(lost.is_empty(), "%s: the head still looks aside as the clip has it (%s)" % [name, lost])
		skeleton.skeleton_updated.disconnect(on_updated)
		rig.queue_free()
		await process_frame
	check(tried > 5, "bodies with a neck and a head were tried (%d)" % tried)
	holder.queue_free()
	print("head_twist: the most one joint turns the head about the neck's line: %.0f degrees (%s)" % [most_on_joint, most_where])
	if not failed:
		print("head twist smoke OK: %d bodies, %d clips; a head turned aside turns on the neck as well" % [tried, clips.size()])
	end_test(1 if failed else 0)

## Poses `rig` at `clip`'s moment `at` and waits for two skeleton updates, the modifiers run.
func posed_at(rig: RetargetedBody, clip: String, at: float) -> void:
	rig.pose(clip, at)
	for frame: int in range(2):
		posed = false
		while not posed:
			await process_frame

func on_updated(skeleton: Skeleton3D) -> void:
	poses.clear()
	for bone: int in range(skeleton.get_bone_count()):
		poses.append(skeleton.get_bone_global_pose(bone))
	posed = true

## How far the head is turned about the neck's line on the chest, from where it stands at rest: what the eye reads as
## looking aside, whichever joints carry it.
static func look(skeleton: Skeleton3D, at: Array[Transform3D], head: int, neck: int, chest: int) -> float:
	var now: Basis = (at[chest].affine_inverse() * at[head]).basis.orthonormalized()
	var rest: Basis = (skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(head)).basis.orthonormalized()
	var line: Vector3 = (skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(head).origin
		- skeleton.get_bone_global_rest(chest).affine_inverse() * skeleton.get_bone_global_rest(neck).origin).normalized()
	return RetargetedBody.twist_about(now.get_rotation_quaternion() * rest.get_rotation_quaternion().inverse(), line)

## How far `bone` is turned about `axis` (in its parent's space) on `parent`, from its rest.
static func twist_on(at: Array[Transform3D], skeleton: Skeleton3D, bone: int, parent: int, axis: Vector3) -> float:
	var local: Basis = (at[parent].affine_inverse() * at[bone]).basis.orthonormalized()
	var turn: Quaternion = local.get_rotation_quaternion() * skeleton.get_bone_rest(bone).basis.get_rotation_quaternion().inverse()
	return RetargetedBody.twist_about(turn, axis)

## The clips to try, each with the moment its head turns furthest about the neck's line on the chest (the clip's own
## Neck and Head tracks together, on the library's skeleton): the WORST furthest and the cast's.
static func turning_clips(rig: RetargetedBody) -> Dictionary:
	var library: Skeleton3D = rig.source_skeleton
	var head: int = library.find_bone("Head")
	var neck: int = library.find_bone("Neck")
	var axis: Vector3 = library.get_bone_rest(head).origin.normalized()
	var neck_axis: Vector3 = library.get_bone_rest(neck).basis * axis
	var head_rest: Quaternion = library.get_bone_rest(head).basis.get_rotation_quaternion()
	var neck_rest: Quaternion = library.get_bone_rest(neck).basis.get_rotation_quaternion()
	var found: Array[Array] = []
	for clip: String in rig.clips():
		var animation: Animation = rig.player.get_animation(clip)
		var head_track: int = -1
		var neck_track: int = -1
		for index: int in range(animation.get_track_count()):
			var path: NodePath = animation.track_get_path(index)
			if animation.track_get_type(index) != Animation.TYPE_ROTATION_3D or path.get_subname_count() == 0:
				continue
			if str(path.get_subname(0)) == "Head":
				head_track = index
			elif str(path.get_subname(0)) == "Neck":
				neck_track = index
		if head_track < 0 or animation.length <= 0.0:
			continue
		var most: float = 0.0
		var when: float = 0.0
		for step: int in range(49):
			var at: float = animation.length * float(step) / 48.0
			var turn: float = RetargetedBody.twist_about(
				animation.rotation_track_interpolate(head_track, at) * head_rest.inverse(), axis)
			if neck_track >= 0:
				turn += RetargetedBody.twist_about(
					animation.rotation_track_interpolate(neck_track, at) * neck_rest.inverse(), neck_axis)
			if absf(turn) > most:
				most = absf(turn)
				when = at
		found.append([most, clip, when])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var chosen: Dictionary = {}
	for index: int in range(found.size()):
		var entry: Array = found[index]
		if index < WORST or str(entry[1]) in CAST:
			chosen[str(entry[1])] = float(entry[2])
	return chosen
