# tier: fast
extends "res://tests/animation_hands_smoke.gd"

# A weapon held in both hands stays in both (TODO 8.12; WeaponProps.GripReach, BodyWeapons.both_hands()).
#
#     ./run.sh --headless --script tests/grip_hold_smoke.gd
#
# On a Meshy scout, a Modular person and a Meshy orc, with a greatsword and with a halberd (the six
# figures side by side, each going through the same turns):
# - standing, on guard, walking, jogging and running, and through a parry, a block, the hit reactions, a
#   stagger, a reel and a dodge, the left wrist is within GRIP_NEAR of the height of the weapon's line and
#   within GRIP_APART of the right wrist in every frame the skeleton is posed, the changes of clip included;
# - the hand never jumps: through every change of clip, and where it lets go of the grip and takes it again,
#   the left wrist moves no faster against the chest than WRIST_SPEED heights a second;
# - where two hands on the weapon would be wrong the left hand lets go (the reach's weight falls to 0):
#   sitting, resting, asleep, holding a spell, with a shield on the arm, dead.

const WEAPONS: PackedStringArray = ["a great warsword", "a halberd"]
## The one-shots a fight plays over the guard.
const ONE_SHOTS: PackedStringArray = ["parry", "block", "hit_body", "hit_head", "flinch", "stagger", "reel", "dodge"]
## The gaits, each held this long.
const GAITS: PackedStringArray = ["walk", "jog", "run"]
const GAIT_SECONDS: float = 0.9
## The fastest the left wrist may move against the chest, in heights a second, over any two posed frames at
## least SPEED_OVER apart (a frame's own time is too short to divide by). Letting go of the grip and taking it
## again over WeaponProps.GRIP_FADE carries the hand at 2 to 8 (the orc's arms are widest); a hand that jumped
## the 0.25 to 0.8 of the height between the grip and where its clip has it would pass at 8 to 27.
const WRIST_SPEED: float = 10.0
const SPEED_OVER: float = 0.03

## The frames' deltas summed, and the frame last added (posed_at()).
var _posed_seconds: float = 0.0
var _posed_frame: int = -1
## The fastest the left wrist was seen to move against the chest, and where.
var fastest: float = 0.0
var fastest_in: String = ""
var running: int = 0

func run() -> void:
	var at: float = 0.0
	for model: String in HAND_BODIES:
		for weapon: String in WEAPONS:
			running += 1
			hold_checks(model, weapon, at)
			at += 3.0
	while running > 0:
		await process_frame
	finish("grip hold smoke", "a two-hander stays in both hands through the guard, the gaits and the reactions (the wrist's fastest %.2f heights/s: %s)" % [fastest, fastest_in])

func hold_checks(model: String, weapon: String, at: float) -> void:
	var label: String = "%s, %s" % [model.get_file().get_basename(), weapon]
	var view: EntityView = build({"model": model})
	view.position.x = at
	await create_timer(0.3).timeout
	var skeleton: Skeleton3D = view.skeleton
	if skeleton == null or skeleton.find_bone("LeftHand") < 0 or skeleton.find_bone("RightHand") < 0:
		check(false, "%s: a body with both hands" % label)
		view.queue_free()
		running -= 1
		return
	view.fidget_at = Time.get_ticks_msec() / 1000.0 + 600.0
	view.weapons.set_weapon(weapon, true)
	var reach: Node = skeleton.get_node_or_null("Worn_weapon_grip")
	check(reach != null, "%s: the two-hander has its reach" % label)
	if reach == null:
		view.queue_free()
		running -= 1
		return
	# The reach comes in over its fade; the hold is measured once it is in.
	await create_timer(0.4).timeout
	# The samples of the stretch being read: hands_now() with "at" (seconds) and "rel" (the left wrist against
	# the chest, in heights).
	var taken: Array[Dictionary] = []
	var take: Callable = func() -> void: taken.append(sample(view))
	skeleton.skeleton_updated.connect(take)
	# Standing, then on guard.
	await held(taken, label, "idle", 0.5)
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
		# Back into the guard, the crossfade included.
		await held(taken, label, "guard after " + action, 0.4)
	view.set_engaged(false)
	await held(taken, label, "idle again", 0.4)
	for gait: String in GAITS:
		view.actions.play(gait)
		await held(taken, label, gait, GAIT_SECONDS)
	view.actions.play("idle")
	await held(taken, label, "idle after the gaits", 0.4)
	# Where two hands on the weapon are wrong, the left lets go, without a jump, and takes the grip again.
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
	skeleton.skeleton_updated.disconnect(take)
	# A shield on the left arm: the weapon is hung afresh, with its reach, which never comes in.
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
	view.queue_free()
	await process_frame
	running -= 1

## Reads the hands for `seconds` as `name` and judges them.
func held(taken: Array[Dictionary], label: String, name: String, seconds: float) -> void:
	begin(taken)
	await create_timer(seconds).timeout
	judge(taken, label, name)

## A new stretch: the last sample of the one before stays, so that the change of clip itself is judged.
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

## The stretch read so far has no jump of the left wrist in it.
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

## The time the figures' poses stand at: the frames' own deltas summed, which is what moved the hands. Not the
## clock: beside other runs a long frame's pose is followed by a short frame's a few milliseconds later by the
## clock, and the hand's whole move of the long frame divided by those read as a jump (10.25 against 10, once).
func posed_at() -> float:
	var frame: int = Engine.get_process_frames()
	if frame != _posed_frame:
		_posed_frame = frame
		_posed_seconds += root.get_process_delta_time()
	return _posed_seconds
