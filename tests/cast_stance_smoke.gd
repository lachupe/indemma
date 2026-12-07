# tier: map own
extends "res://tests/test_support.gd"

const CAST_ACTIONS: PackedStringArray = ["cast_start", "cast_release", "cast_break"]
const SLACK_DEGREES: float = 5.0
const STEPS: int = 10

var failed: bool = false
var poses: Array[Transform3D] = []
var posed: bool = false

func run() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--model="):
			only = arg.substr(8)
	anchor_rows()
	var paths: PackedStringArray = [only] if not only.is_empty() else CreatureCatalogue.find_models("res://assets/creatures")
	var holder := Node3D.new()
	root.add_child(holder)
	var measured: int = 0
	var worst: float = 0.0
	var worst_where: String = ""
	var worst_away: float = 0.0
	for path: String in paths:
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var probe: Node = scene.instantiate()
		var wanted: bool = RetargetedBody.wants_library(probe)
		probe.free()
		if not wanted:
			continue
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		if not rig.build(path):
			rig.queue_free()
			continue
		var skeleton: Skeleton3D = rig.target_skeleton
		var name: String = path.get_file().get_basename()
		var bones: PackedInt32Array = []
		for bone: String in ["LeftUpperLeg", "RightUpperLeg", "LeftUpperArm", "RightUpperArm"]:
			bones.append(skeleton.find_bone(bone))
		var clips: Dictionary = clips_of(rig.player)
		if bones.has(-1) or not clips.has("idle"):
			rig.queue_free()
			await process_frame
			continue
		for wanted_clip: String in ["cast"] + Array(CAST_ACTIONS):
			check(clips.has(wanted_clip), "%s: the body has a clip for %s" % [name, wanted_clip])
		skeleton.skeleton_updated.connect(on_updated.bind(skeleton))
		var rest: Vector2 = yaws(skeleton, bones, true)
		var idle: Vector4 = await band(rig, str(clips["idle"]), skeleton, bones, rest)
		for key: String in ["cast_start", "cast", "cast_release", "cast_break"]:
			if not clips.has(key):
				continue
			var clip: String = clips[key]
			var length: float = rig.player.get_animation(clip).length
			for step: int in range(STEPS + 1):
				await posed_at(rig, clip, length * float(step) / float(STEPS))
				var turn: Vector2 = yaws(skeleton, bones, false) - rest
				var off: Vector2 = Vector2(outside(wrapped(turn.x), idle.x, idle.y), outside(wrapped(turn.y), idle.z, idle.w))
				if maxf(off.x, off.y) > worst:
					worst = maxf(off.x, off.y)
					worst_where = "%s in %s at %.2f s" % [name, clip, length * float(step) / float(STEPS)]
				var away: Vector2 = Vector2(beyond(wrapped(turn.x), idle.x, idle.y), beyond(wrapped(turn.y), idle.z, idle.w))
				if maxf(away.x, away.y) > worst_away:
					worst_away = maxf(away.x, away.y)
				if away.x > SLACK_DEGREES or away.y > SLACK_DEGREES:
					check(false, "%s: in %s the hips (%.1f) and chest (%.1f) turn no more than %.0f degrees further from the target than the idle's own turn (hips %.1f to %.1f, chest %.1f to %.1f)"
						% [name, clip, wrapped(turn.x), wrapped(turn.y), SLACK_DEGREES, idle.x, idle.y, idle.z, idle.w])
					break
		measured += 1
		skeleton.skeleton_updated.disconnect(on_updated)
		rig.queue_free()
		await process_frame
	check(measured > 5 or not only.is_empty(), "bodies the library animates were measured (%d)" % measured)
	holder.queue_free()
	print("cast_stance: %d bodies; the cast clips turn further from the target than the idle by at most %.1f degrees, and differ from the idle's turn either way by at most %.1f degrees (%s)"
		% [measured, worst_away, worst, worst_where])
	if not failed:
		print("cast stance smoke OK: casters stand as square as they idle")
	end_test(1 if failed else 0)

func anchor_rows() -> void:
	for row: Array in EntityView.ACTION_CLIPS + EntityView.POSE_CLIPS:
		if not str(row[0]) in ["cast"] + Array(CAST_ACTIONS):
			continue
		for index: int in range(1, row.size()):
			var clip: String = str(row[index])
			check(EntityView.HAND_ANCHORS.has(clip), "the cast row %s names the hand anchor of %s" % [row[0], clip])
			check(EntityView.anchor_of(clip) in [EntityView.LEFT, EntityView.RIGHT, EntityView.BETWEEN],
				"the anchor of %s is a hand or between them: %s" % [clip, EntityView.anchor_of(clip)])
	for clip: String in EntityView.HAND_ANCHORS:
		check(EntityView.anchor_of(clip.to_upper()) == EntityView.HAND_ANCHORS[clip], "the anchor is read from the clip's row whatever its case: %s" % clip)
		check(EntityView.anchor_of("Library/" + clip) == EntityView.HAND_ANCHORS[clip], "and whatever its library: %s" % clip)

static func clips_of(player: AnimationPlayer) -> Dictionary:
	var available: Dictionary[String, String] = BodyModel.available_clips(player.get_animation_list())
	var found: Dictionary = {}
	for row: Array in EntityView.POSE_CLIPS + EntityView.ACTION_CLIPS:
		if str(row[0]) in ["idle", "cast"] + Array(CAST_ACTIONS):
			var clip: String = BodyModel.row_clip(row, available)
			if not clip.is_empty():
				found[str(row[0])] = clip
	return found

static func cast_clips(player: AnimationPlayer) -> PackedStringArray:
	var found: Dictionary = clips_of(player)
	var clips: PackedStringArray = []
	for key: String in ["cast_start", "cast", "cast_release", "cast_break"]:
		if found.has(key):
			clips.append(str(found[key]))
	return clips

func band(rig: RetargetedBody, clip: String, skeleton: Skeleton3D, bones: PackedInt32Array, rest: Vector2) -> Vector4:
	var length: float = rig.player.get_animation(clip).length
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for step: int in range(STEPS + 1):
		await posed_at(rig, clip, length * float(step) / float(STEPS))
		var turn: Vector2 = yaws(skeleton, bones, false) - rest
		turn = Vector2(wrapped(turn.x), wrapped(turn.y))
		low = Vector2(minf(low.x, turn.x), minf(low.y, turn.y))
		high = Vector2(maxf(high.x, turn.x), maxf(high.y, turn.y))
	return Vector4(low.x, high.x, low.y, high.y)

func yaws(skeleton: Skeleton3D, bones: PackedInt32Array, at_rest: bool) -> Vector2:
	var at: Array[Vector3] = []
	for bone: int in bones:
		var local: Transform3D = skeleton.get_bone_global_rest(bone) if at_rest else poses[bone]
		at.append(skeleton.global_transform * local.origin)
	return Vector2(azimuth(at[1] - at[0]), azimuth(at[3] - at[2]))

static func azimuth(line: Vector3) -> float:
	return rad_to_deg(atan2(line.x, line.z))

static func wrapped(degrees: float) -> float:
	return fposmod(degrees + 180.0, 360.0) - 180.0

static func outside(value: float, low: float, high: float) -> float:
	return maxf(0.0, maxf(low - value, value - high))

static func beyond(value: float, low: float, high: float) -> float:
	return maxf(0.0, absf(value) - maxf(absf(low), absf(high)))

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
