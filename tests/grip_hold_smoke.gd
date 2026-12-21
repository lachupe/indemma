# tier: fast
extends "res://tests/animation_hands_smoke.gd"

const WEAPONS: PackedStringArray = ["a great warsword", "a halberd"]
const ONE_SHOTS: PackedStringArray = ["parry", "block", "hit_body", "hit_head", "flinch", "stagger", "reel", "dodge"]
const GAITS: PackedStringArray = ["walk", "jog", "run"]
const GAIT_SECONDS: float = 0.9
const WRIST_SPEED: float = 10.0
const SPEED_OVER: float = 0.03

var _posed_seconds: float = 0.0
var _posed_frame: int = -1
var fastest: float = 0.0
var fastest_in: String = ""

func run() -> void:
	var works: Array[Callable] = []
	for model: String in HAND_BODIES:
		for weapon: String in WEAPONS:
			works.append(hold_check.bind(model, weapon, 3.0 * works.size(), fight_checks))
			works.append(hold_check.bind(model, weapon, 3.0 * works.size(), let_go_checks))
	await side_by_side(works)
	finish("grip hold smoke", "a two-hander stays in both hands through the guard, the gaits and the reactions (the wrist's fastest %.2f heights/s: %s)" % [fastest, fastest_in])

func hold_check(model: String, weapon: String, at: float, turns: Callable) -> void:
	var label: String = "%s, %s" % [model.get_file().get_basename(), weapon]
	var view: EntityView = build({"model": model})
	view.position.x = at
	await create_timer(0.3).timeout
	var skeleton: Skeleton3D = view.skeleton
	if skeleton == null or skeleton.find_bone("LeftHand") < 0 or skeleton.find_bone("RightHand") < 0:
		check(false, "%s: a body with both hands" % label)
		view.queue_free()
		return
	view.fidget_at = Time.get_ticks_msec() / 1000.0 + 600.0
	view.weapons.set_weapon(weapon, true)
	var reach: Node = skeleton.get_node_or_null("Worn_weapon_grip")
	check(reach != null, "%s: the two-hander has its reach" % label)
	if reach != null:
		await create_timer(0.4).timeout
		var taken: Array[Dictionary] = []
		var take: Callable = func() -> void: taken.append(sample(view))
		skeleton.skeleton_updated.connect(take)
		await held(taken, label, "idle", 0.5)
		await turns.call(view, label, taken)
		skeleton.skeleton_updated.disconnect(take)
	view.queue_free()
	await process_frame

func fight_checks(view: EntityView, label: String, taken: Array[Dictionary]) -> void:
	view.set_engaged(true)
	await held(taken, label, "guard", 0.5)
	for action: String in ONE_SHOTS:
		if not view.has_action(action):
			continue
		begin(taken)
		view.actions.act(action)
		var began: int = Time.get_ticks_msec()
		while view.actions.acting == action and Time.get_ticks_msec() - began < 4000:
			await process_frame
		judge(taken, label, action)
		await held(taken, label, "guard after " + action, 0.4)
	view.set_engaged(false)
	await held(taken, label, "idle again", 0.4)
	for gait: String in GAITS:
		view.actions.play(gait)
		await held(taken, label, gait, GAIT_SECONDS)
	view.actions.play("idle")
	await held(taken, label, "idle after the gaits", 0.4)

func let_go_checks(view: EntityView, label: String, taken: Array[Dictionary]) -> void:
	var skeleton: Skeleton3D = view.skeleton
	var reach: Node = skeleton.get_node_or_null("Worn_weapon_grip")
	for word: String in ["sitting", "resting", "sleeping"]:
		begin(taken)
		view.set_pose(word)
		await idle_out(view)
		check(float(reach.get("weight")) <= 0.0, "%s: %s lets go of the grip (weight %.2f)" % [label, word, float(reach.get("weight"))])
		view.set_pose("standing")
		await idle_out(view)
		jumps(taken, label, "%s and up again" % word)
		await held(taken, label, "standing after " + word, 0.3)
	begin(taken)
	view.set_casting(true)
	await create_timer(0.5).timeout
	check(float(reach.get("weight")) <= 0.0, "%s: holding a spell lets go of the grip (weight %.2f)" % [label, float(reach.get("weight"))])
	view.set_casting(false)
	await idle_out(view)
	jumps(taken, label, "a spell held and let go")
	await held(taken, label, "after the spell", 0.3)
	view.weapons.set_shield("a small shield")
	reach = skeleton.get_node_or_null("Worn_weapon_grip")
	await create_timer(0.4).timeout
	check(reach == null or float(reach.get("weight")) <= 0.0, "%s: a shield on the left arm keeps it off the grip" % label)
	view.weapons.set_shield("")
	reach = skeleton.get_node_or_null("Worn_weapon_grip")
	await create_timer(0.4).timeout
	check(reach != null and float(reach.get("weight")) >= 1.0, "%s: and the grip is taken again without it" % label)
	view.actions.act("die")
	await create_timer(0.5).timeout
	check(reach != null and float(reach.get("weight")) <= 0.0, "%s: dying lets go of the grip" % label)

func held(taken: Array[Dictionary], label: String, name: String, seconds: float) -> void:
	begin(taken)
	await create_timer(seconds).timeout
	judge(taken, label, name)

func begin(taken: Array[Dictionary]) -> void:
	if taken.size() > 1:
		var last: Dictionary = taken[-1]
		taken.clear()
		taken.append(last)

func judge(taken: Array[Dictionary], label: String, name: String) -> void:
	var worst: Dictionary = worst_grip(taken)
	measured(taken.size() >= 3 and float(worst["line"]) <= GRIP_NEAR and float(worst["apart"]) <= GRIP_APART,
		"%s: %s in both hands over %d frames: the left wrist at most %.3f of the height off the weapon's line, %.3f from the right"
		% [label, name, taken.size(), worst["line"], worst["apart"]])
	jumps(taken, label, name)

func jumps(taken: Array[Dictionary], label: String, name: String) -> void:
	var speed: float = 0.0
	var from: int = 0
	for index: int in range(1, taken.size()):
		while from < index - 1 and float(taken[index]["at"]) - float(taken[from + 1]["at"]) >= SPEED_OVER:
			from += 1
		var seconds: float = float(taken[index]["at"]) - float(taken[from]["at"])
		if seconds >= SPEED_OVER:
			speed = maxf(speed, ((taken[index]["rel"] as Vector3) - (taken[from]["rel"] as Vector3)).length() / seconds)
	if speed > fastest:
		fastest = speed
		fastest_in = "%s, %s" % [label, name]
	measured(taken.size() >= 3 and speed <= WRIST_SPEED,
		"%s: %s without a jump: the left wrist moves at most %.2f heights a second against the chest" % [label, name, speed])

func sample(view: EntityView) -> Dictionary:
	var found: Dictionary = hands_now(view)
	var skeleton: Skeleton3D = view.skeleton
	var into: Transform3D = view.global_transform.affine_inverse() * skeleton.global_transform
	var chest: int = skeleton.find_bone("UpperChest")
	if chest < 0:
		chest = skeleton.find_bone("Chest")
	var frame: Transform3D = (into * skeleton.get_bone_global_pose(maxi(chest, 0))).orthonormalized()
	found["rel"] = frame.affine_inverse() * ((found["left"] as Vector3) * view._height) / view._height
	found["at"] = posed_at()
	return found

func posed_at() -> float:
	var frame: int = Engine.get_process_frames()
	if frame != _posed_frame:
		_posed_frame = frame
		_posed_seconds += root.get_process_delta_time()
	return _posed_seconds
