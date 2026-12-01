# tier: parked
extends "res://tests/animation_support.gd"

# Quaternius's Modular people on the floor, and riding (split from tests/animation_smoke.gd; the helpers:
# tests/animation_support.gd).
#
#     ./run.sh --headless --script tests/animation_people_smoke.gd
#
# - Lying (asleep, knocked down, hurt) rests the trunk on the floor with the hips low, and sitting
#   on the ground neither hovers nor sinks; getting up ends standing: on Quaternius's Modular people, on a rig of
#   their own whose rest holds the arms down.
# - A rider sits on its mount's saddle point and stays on it through the mount's move, and fights
#   from the saddle: its one-shots move the upper body while the hips and legs keep the riding pose.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var people: Array[String] = []
	# Each model once: find_model_paths() lists a model and its .import alike.
	for path: String in CreatureCatalogue.find_model_paths("res://assets/creatures/quaternius/people"):
		if not path in people:
			people.append(path)
	check(not people.is_empty(), "the Modular people are installed")
	await floor_checks(people)
	await riding_checks()
	finish("animation people smoke", "the Modular people rest on the floor and get up standing; a rider stays on its mount and fights from the saddle")

# -- Riding ----------------------------------------------------------------------------

func riding_checks() -> void:
	var horse_path: String = creature_path(["Horse", "Horse_White"], "uaa/Horse.gltf")
	check(not horse_path.is_empty(), "a horse to ride is installed or downloaded")
	if horse_path.is_empty():
		return
	var horse: EntityView = build({"model": horse_path, "height": 2.0})
	var rider: EntityView = build({"model": KNIGHT})
	horse.position = Vector3(20.0, 0.0, 0.0)
	await create_timer(0.3).timeout
	rider.set_pose("riding")
	await process_frame
	check(rider.shown == "idle", "riding with nothing to ride stands")
	rider.saddle.set_mounted(horse)
	await create_timer(0.6).timeout
	check(rider.shown == "ride" and current(rider) == "Pose_Ride",
		"a mounted rider sits the saddle (%s, %s)" % [rider.shown, current(rider)])
	watch(rider)
	await create_timer(0.2).timeout
	var saddle: Vector3 = horse.saddle.saddle_point()
	var hips: Vector3 = seen.get("hips_at", Vector3.ZERO)
	check(Vector2(hips.x - saddle.x, hips.z - saddle.z).length() < 0.25,
		"its hips over the saddle (%.2f off)" % Vector2(hips.x - saddle.x, hips.z - saddle.z).length())
	check(absf(hips.y - saddle.y - rider._height * EntityView.SEAT_DEPTH) < 0.08,
		"and on it (hips %.2f above the back, %.2f wanted)" % [hips.y - saddle.y, rider._height * EntityView.SEAT_DEPTH])
	check(saddle.y > 0.9 and saddle.y < 2.0, "the saddle is on the horse's back (%.2f up)" % saddle.y)
	watched = null
	await saddle_fight_checks(rider)
	# The rider's move is the mount's.
	var goal: Vector3 = horse.position + Vector3(0.0, 0.0, 6.0)
	rider.move_to(goal, 1.2)
	check(horse.moving() and horse.target_position.distance_to(goal) < 0.01, "the rider's move goes to the mount")
	var drift: float = 0.0
	var heights: Array[float] = []
	# Sampled while the mount is still walking: 60 slow frames under load outlast the 1.2 s move.
	var walking: String = ""
	for _frame: int in range(60):
		await process_frame
		var seat: Vector3 = horse.saddle.saddle_point() - Vector3(0.0, rider.saddle.seat_height(), 0.0)
		drift = maxf(drift, rider.global_position.distance_to(seat))
		heights.append(rider.global_position.y)
		if horse.moving() and current(horse) != "" and horse._gait != "":
			walking = current(horse)
	check(drift < 0.05, "the rider stays in the saddle through the move (%.3f off)" % drift)
	check(heights.max() - heights.min() > 0.005, "rising and falling with the mount's gait (%.3f)" % (heights.max() - heights.min()))
	check(not walking.is_empty(), "the mount does the walking (%s)" % current(horse))
	await create_timer(0.8).timeout
	check(rider.global_position.distance_to(horse.saddle.saddle_point() - Vector3(0.0, rider.saddle.seat_height(), 0.0)) < 0.05,
		"and is still on it when the mount stops")
	rider.saddle.set_mounted(null)
	await create_timer(0.6).timeout
	check(rider.shown == "idle" and absf(rider.position.y - horse.position.y) < 0.01
		and rider.position.distance_to(horse.position) > 0.3,
		"dismounted, it stands on the ground beside the mount (%s)" % rider.shown)
	# Falling asleep, hurt or dead takes a rider out of the saddle.
	rider.saddle.set_mounted(horse)
	await process_frame
	rider.set_pose("incapacitated")
	check(rider.saddle.mount == null, "a rider going down leaves the saddle")
	watched = null
	rider.free()
	horse.free()
	await process_frame

## FIX.16.1 (the user, 2026-09-29): a rider fights from the saddle. Each one-shot plays from the waist
## up: the hips and the legs keep the riding pose, within SADDLE_TOLERANCE of the rider's height,
## while the hands move; the model is not slid along the saddle; and a figure on the floor still
## refuses a swing.
const SADDLE_TOLERANCE: float = 0.02
const SADDLE_HELD: PackedStringArray = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg",
	"RightLowerLeg", "RightFoot"]
const SADDLE_FREE: PackedStringArray = ["LeftHand", "RightHand", "Head"]

var saddle_seen: Dictionary = {}

## Where the rider's bones are, in the rider's own space (so the mount's bob is left out), as last posed.
func on_saddle_posed(skeleton: Skeleton3D, view: EntityView) -> void:
	if not is_instance_valid(view) or skeleton != view.skeleton or not skeleton.is_inside_tree():
		return
	var into: Transform3D = view.global_transform.affine_inverse() * skeleton.global_transform
	for bone: String in SADDLE_HELD + SADDLE_FREE:
		var index: int = skeleton.find_bone(bone)
		if index >= 0:
			saddle_seen[bone] = into * skeleton.get_bone_global_pose(index).origin

func saddle_fight_checks(rider: EntityView) -> void:
	check(rider.saddle.riding_fights(), "a Meshy rider's legs are held in the saddle (SaddleLock)")
	var skeleton: Skeleton3D = rider.skeleton
	var posed := on_saddle_posed.bind(skeleton, rider)
	skeleton.skeleton_updated.connect(posed)
	await create_timer(0.3).timeout
	var seat: Dictionary = saddle_seen.duplicate()
	check(seat.size() == SADDLE_HELD.size() + SADDLE_FREE.size(), "the rider's bones are read: %s" % str(seat.keys()))
	for action: String in ["attack", "hit_body", "parry", "dodge", "stagger", "lunge"]:
		if not rider.has_action(action):
			check(false, "the rider's body has %s" % action)
			continue
		check(rider.actions.act(action), "a rider %s from the saddle" % action)
		var legs: float = 0.0
		var arms: float = 0.0
		var model_moved: float = 0.0
		# At most 5 s: a one-shot that never ended would have held the test for ever.
		var until: int = Time.get_ticks_msec() + 5000
		while not rider.actions.acting.is_empty() and Time.get_ticks_msec() < until:
			await process_frame
			for bone: String in SADDLE_HELD:
				legs = maxf(legs, (saddle_seen[bone] as Vector3).distance_to(seat[bone]))
			for bone: String in SADDLE_FREE:
				arms = maxf(arms, (saddle_seen[bone] as Vector3).distance_to(seat[bone]))
			model_moved = maxf(model_moved, Vector2(rider.model.position.x, rider.model.position.z - rider.model_z).length())
		print("saddle %s: legs %.4f, arms %.4f, model %.4f" % [action, legs, arms, model_moved])
		check(legs < SADDLE_TOLERANCE * rider._height,
			"%s: the hips and legs stay in the riding pose (%.3f off, %.3f allowed)" % [action, legs, SADDLE_TOLERANCE * rider._height])
		check(arms > 0.05 * rider._height, "%s: the upper body moves (%.3f)" % [action, arms])
		check(model_moved < 0.001, "%s: the body is not slid along the saddle (%.3f)" % [action, model_moved])
		await create_timer(0.3).timeout
	check(current(rider) == "Pose_Ride", "and back in the riding pose after (%s)" % current(rider))
	skeleton.skeleton_updated.disconnect(posed)
	# Two blows bunched on a rider are both played, as on foot.
	check(rider.actions.act("hit_body") and rider.actions.act("hit_head"), "a rider takes two blows in a row")
	check(rider.actions.queue.size() == 1, "the second waits its turn")
	await create_timer(0.1).timeout
	if not await await_until(func() -> bool: return rider.actions.acting.is_empty() or rider.actions.acting == "hit_head", 5.0,
			"the first one-shot from the saddle to end"):
		return
	check(rider.actions.acting == "hit_head", "and plays after the first (%s)" % rider.actions.acting)
	await create_timer(0.6).timeout
	# A figure on the floor keeps today's rule: nothing but a death or a knockdown.
	var sitter: EntityView = build({"model": KNIGHT})
	sitter.position = Vector3(-20.0, 0.0, 0.0)
	await create_timer(0.3).timeout
	sitter.set_pose("sitting")
	await idle_out(sitter)
	check(not sitter.actions.act("attack") and not sitter.actions.act("dodge") and not sitter.saddle.riding_fights(),
		"a figure sitting on the floor still does not swing or dodge")
	sitter.free()
