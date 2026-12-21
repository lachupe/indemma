# tier: fast
extends "res://tests/animation_support.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await weapon_hand_checks()
	finish("animation hands smoke", "the right hand strikes and two-handers are held in both hands")

const ONE_HANDED_BLOWS: Array[Array] = [
	["", "a thing nobody knows"], ["slash", "an engraved broadsword"], ["slash", "an engraved broadsword"],
	["pierce", "a black runed dagger"], ["cleave", "a mighty dwarven axe"], ["crush", "a mace"], ["punch", ""],
]
const TWO_HANDED_BLOWS: Array[Array] = [
	["slash", "a great warsword"], ["slash", "a great warsword"], ["pierce", "a halberd"],
]

func weapon_hand_checks() -> void:
	var works: Array[Callable] = []
	for model: String in HAND_BODIES:
		works.append(hand_check.bind(model, one_handed_checks))
		works.append(hand_check.bind(model, two_handed_checks))
	await side_by_side(works)

func hand_check(model: String, blows: Callable) -> void:
	var label: String = model.get_file().get_basename()
	var view: EntityView = build({"model": model})
	await create_timer(0.3).timeout
	var skeleton: Skeleton3D = view.skeleton
	if skeleton == null or skeleton.find_bone("LeftHand") < 0 or skeleton.find_bone("RightHand") < 0:
		check(false, "%s: a body with both hands" % label)
	else:
		view.set_engaged(true)
		await blows.call(view, label)
	view.queue_free()
	await process_frame

func one_handed_checks(view: EntityView, label: String) -> void:
	for blow: Array in ONE_HANDED_BLOWS:
		var bare: bool = str(blow[1]).is_empty()
		view.weapons.set_weapon(str(blow[1]), false, bare)
		await idle_out(view)
		var samples: Array[Dictionary] = await blow_samples(view, str(blow[0]))
		var what: String = "%s: %s %s (%s)" % [label, blow[0], blow[1],
			samples[0].get("clip", "?") if not samples.is_empty() else "nothing"]
		if samples.size() < 5:
			check(false, "%s plays" % what)
			continue
		var right_path: float = 0.0
		var left_path: float = 0.0
		var right_far: float = 0.0
		var left_far: float = 0.0
		for index: int in range(1, samples.size()):
			right_path += (samples[index]["right"] - samples[index - 1]["right"]).length()
			left_path += (samples[index]["left"] - samples[index - 1]["left"]).length()
			right_far = maxf(right_far, (samples[index]["right"] - samples[0]["right"]).length())
			left_far = maxf(left_far, (samples[index]["left"] - samples[0]["left"]).length())
		measured(right_path > left_path and right_far > left_far
			and (right_path > left_path * WRIST_LEAD or right_far > left_far * WRIST_LEAD),
			"%s: the right hand strikes (the right wrist travels %.2f of the height and reaches %.2f from where it began, the left %.2f and %.2f)"
			% [what, right_path, right_far, left_path, left_far])

func two_handed_checks(view: EntityView, label: String) -> void:
	for blow: Array in TWO_HANDED_BLOWS:
		view.weapons.set_weapon(str(blow[1]), true)
		await idle_out(view)
		var guarded: Dictionary = worst_grip(await pose_samples(view, 6))
		measured(current(view).begins_with("Grip_") and float(guarded["line"]) <= GRIP_NEAR
			and float(guarded["apart"]) <= GRIP_APART,
			"%s: %s on guard (%s) in both hands: the left wrist %.3f of the height off the weapon's line, %.3f from the right"
			% [label, blow[1], current(view), guarded["line"], guarded["apart"]])
		var samples: Array[Dictionary] = await blow_samples(view, str(blow[0]))
		if samples.size() < 5:
			check(false, "%s: %s's blow plays" % [label, blow[1]])
			continue
		var strike: int = 1
		var fastest_move: float = -1.0
		for index: int in range(1, samples.size()):
			var moved: float = (samples[index]["right"] - samples[index - 1]["right"]).length()
			if moved > fastest_move:
				fastest_move = moved
				strike = index
		var struck: Dictionary = samples[strike]
		measured(str(struck.get("clip", "")).begins_with("Grip_") and float(struck["line"]) <= GRIP_NEAR
			and float(struck["apart"]) <= GRIP_APART,
			"%s: %s's %s (%s) strikes in both hands: the left wrist %.3f of the height off the weapon's line, %.3f from the right"
			% [label, blow[1], blow[0], struck.get("clip", ""), struck["line"], struck["apart"]])

func pose_samples(view: EntityView, frames: int) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	var take: Callable = func() -> void: samples.append(hands_now(view))
	view.skeleton.skeleton_updated.connect(take)
	for _frame: int in range(frames):
		await process_frame
	view.skeleton.skeleton_updated.disconnect(take)
	return samples

func blow_samples(view: EntityView, verb: String) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	if not view.weapons.act_armed("swing", verb):
		return samples
	var action: String = view.actions.acting
	var take: Callable = func() -> void:
		if view.actions.acting == action:
			samples.append(hands_now(view))
	view.skeleton.skeleton_updated.connect(take)
	var began: int = Time.get_ticks_msec()
	while view.actions.acting == action and Time.get_ticks_msec() - began < 4000:
		await process_frame
	view.skeleton.skeleton_updated.disconnect(take)
	await idle_out(view)
	return samples

func hands_now(view: EntityView) -> Dictionary:
	var skeleton: Skeleton3D = view.skeleton
	var into: Transform3D = view.global_transform.affine_inverse() * skeleton.global_transform
	var right_bone: int = skeleton.find_bone("RightHand")
	var left: Vector3 = into * skeleton.get_bone_global_pose(skeleton.find_bone("LeftHand")).origin
	var right: Vector3 = into * skeleton.get_bone_global_pose(right_bone).origin
	var found: Dictionary = {"left": left / view._height, "right": right / view._height, "clip": current(view),
		"line": INF, "apart": left.distance_to(right) / view._height}
	var mount := skeleton.get_node_or_null("Worn_weapon") as BoneAttachment3D
	if mount != null and mount.get_child_count() > 0:
		var prop := mount.get_child(0) as Node3D
		var weapon: Transform3D = into * skeleton.get_bone_global_pose(right_bone) * prop.transform
		var line: Vector3 = weapon.basis.y.normalized()
		var off: Vector3 = left - weapon.origin
		found["line"] = (off - line * off.dot(line)).length() / view._height
	return found

func worst_grip(samples: Array[Dictionary]) -> Dictionary:
	var worst: Dictionary = {"line": 0.0 if not samples.is_empty() else INF, "apart": 0.0 if not samples.is_empty() else INF}
	for sample: Dictionary in samples:
		worst["line"] = maxf(float(worst["line"]), float(sample["line"]))
		worst["apart"] = maxf(float(worst["apart"]), float(sample["apart"]))
	return worst

func measured(condition: bool, message: String) -> void:
	print("  weapon hand: " + message)
	check(condition, message)
