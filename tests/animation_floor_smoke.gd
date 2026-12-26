# tier: fast
extends "res://tests/animation_support.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await side_by_side(floor_works([TRAVELLER, WOMAN]) + ([bash_checks, dodge_checks, gait_checks] as Array[Callable]))
	finish("animation floor smoke", "the library's people rest on the floor and get up standing; a bash never jumps into a chair; a dodge ducks and stands where it stood; gaits follow ground speed and set_hurry")

func bash_checks() -> void:
	var view: EntityView = build({"model": TRAVELLER})
	var body: Dictionary = watch(view)
	await create_timer(0.3).timeout
	var played: Dictionary = {}
	view.actions.act("knockdown")
	view.set_pose("sitting")
	check(view.is_down(), "a bashed figure counts as down at once")
	for _frame: int in range(90):
		played[current(view)] = true
		await process_frame
	check(played.has("Hit_Knockback"), "a bash plays the knockback: %s" % str(played.keys()))
	check(not played.has("Sitting_Idle") and not played.has("Sitting_Enter"),
		"and never the chair: %s" % str(played.keys()))
	await create_timer(0.5).timeout
	check(view.shown == "bashed" and current(view) == "Pose_Lie",
		"it stays down on the floor (shows %s, plays %s)" % [view.shown, current(view)])
	await skin_read(body)
	check(float(body.get("hips", 1.0)) < 0.26 and absf(float(body.get("torso", 1.0))) < 0.03,
		"with its back on the floor (hips %.3f, trunk %.3f)" % [float(body.get("hips", 1.0)), float(body.get("torso", 1.0))])
	check(not view.actions.act("hit_body"), "a blow on a bashed figure plays no flinch")
	view.set_pose("sitting")
	await process_frame
	check(view.shown == "bashed", "a repeated sitting keeps it down")
	played.clear()
	view.set_pose("standing")
	for _frame: int in range(40):
		played[current(view)] = true
		await process_frame
	check(played.has("LayToIdle"), "standing gets it up off the floor: %s" % str(played.keys()))
	await idle_out(view)
	check(view.shown == "idle" and float(body.get("head", 0.0)) > 0.5,
		"and it ends standing (head %.3f)" % float(body.get("head", 0.0)))
	view.set_pose("bashed")
	await idle_out(view)
	check(view.shown == "bashed" and float(body.get("hips", 1.0)) < 0.26, "bashed puts a figure on the floor")
	view.set_pose("standing")
	await idle_out(view)
	check(view.action_clips.get("stumble", "") != "Hit_Knockback" and view.action_clips.has("stumble"),
		"a stumble is not the knockback: %s" % view.action_clips.get("stumble", ""))
	view.actions.act("stumble")
	await idle_out(view)
	check(view.shown == "idle" and float(body.get("head", 0.0)) > 0.5, "and leaves the figure on its feet")
	played.clear()
	view.set_pose("sitting")
	for _frame: int in range(60):
		played[current(view)] = true
		await process_frame
	check(not played.has("Sitting_Idle") and not played.has("Sitting_Enter"),
		"sitting down is on the ground: %s" % str(played.keys()))
	await idle_out(view)
	check(current(view) == "Pose_Sit", "sitting ends on the ground (%s)" % current(view))
	view.set_seat(true)
	await idle_out(view)
	check(current(view) == "Sitting_Idle", "on a seat, sitting is the chair (%s)" % current(view))
	view.set_seat(false)
	view.free()
	await process_frame

func dodge_checks() -> void:
	var view: EntityView = build({"model": TRAVELLER})
	var body: Dictionary = watch(view)
	await create_timer(0.3).timeout
	var standing: float = float(body.get("hips", 0.0))
	check(str(view.action_clips.get("dodge", "")).to_lower().ends_with("jump_land"),
		"a dodge is the duck, not the roll: %s" % str(view.action_clips.get("dodge", "")))
	var start: Vector3 = view.global_position
	check(view.actions.act("dodge"), "a dodge plays")
	var lowest: float = INF
	var widest: float = 0.0
	var played: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	while view.actions.acting == "dodge" and Time.get_ticks_msec() - began < 3000:
		lowest = minf(lowest, float(body.get("hips", INF)))
		widest = maxf(widest, absf(view.model.position.x))
		played[current(view)] = true
		await process_frame
	var took: float = (Time.get_ticks_msec() - began) / 1000.0
	check(not played.has("Roll"), "and never rolls: %s" % str(played.keys()))
	check(lowest < standing - 0.08 and lowest > standing * 0.3,
		"it ducks and stays on its feet (hips %.3f against %.3f standing)" % [lowest, standing])
	check(widest > EntityView.DODGE_SWAY * 0.5, "it steps aside (%.2f m)" % widest)
	check(view.actions.acting != "dodge", "dodge finishes")
	timing_check(took < 1.1, "and is over in under a second (%.2f s)" % took)
	await create_timer(0.3).timeout
	check(is_zero_approx(view.model.position.x) and view.global_position.is_equal_approx(start),
		"then stands where it stood")
	var side: float = view.moves._sway_side
	view.actions.act("dodge")
	check(view.moves._sway_side == -side, "the next dodge goes the other way")
	await idle_out(view)
	check(str(view.action_clips.get("totter", "")).to_lower().ends_with("idle_shield_break"),
		"a totter is the stagger that stays standing: %s" % str(view.action_clips.get("totter", "")))
	check(view.actions.act("totter"), "a totter plays")
	widest = 0.0
	lowest = INF
	began = Time.get_ticks_msec()
	while view.actions.acting == "totter" and Time.get_ticks_msec() - began < 3000:
		widest = maxf(widest, absf(view.model.position.x))
		lowest = minf(lowest, float(body.get("hips", INF)))
		await process_frame
	took = (Time.get_ticks_msec() - began) / 1000.0
	check(widest > 0.02 and widest <= EntityView.TOTTER_SWAY + 0.01 and widest < EntityView.DODGE_SWAY,
		"it sways a little, less than a dodge (%.2f m)" % widest)
	check(view.actions.acting != "totter", "totter finishes")
	timing_check(took < 0.8, "and is over quickly (%.2f s)" % took)
	check(lowest > standing * 0.6, "on its feet (hips %.3f against %.3f)" % [lowest, standing])
	await create_timer(0.3).timeout
	check(is_zero_approx(view.model.position.x) and view.global_position.is_equal_approx(start),
		"then stands where it stood")
	view.marks.set_affect("entangled", true)
	check(not view.actions.act("dodge") and not view.actions.act("attack") and not view.actions.act("totter"),
		"an entangled figure neither dodges, swings nor totters")
	check(view.actions.act("hit_body"), "but still takes a hit")
	await idle_out(view)
	view.marks.set_affect("entangled", false)
	check(view.actions.act("dodge"), "and dodges again once free")
	await idle_out(view)
	view.queue_free()

func gait_checks() -> void:
	var view: EntityView = build({"model": TRAVELLER})
	await create_timer(0.3).timeout
	view.move_to(view.position + Vector3(16.0, 0.0, 0.0), MovementTiming.STEP_SECONDS)
	await process_frame
	check(view._gait == "jog" and current(view) == "Jog_Fwd", "a room step jogs (%s, %s)" % [view._gait, current(view)])
	check(view.animator.speed_scale > 0.8 and view.animator.speed_scale < 1.3,
		"at close to the jog's own cadence (%.2f)" % view.animator.speed_scale)
	await create_timer(0.5).timeout
	check(current(view) == "Idle", "and stands once there (%s)" % current(view))
	view.move_to(view.position + Vector3(16.0, 0.0, 0.0), 0.12)
	await process_frame
	check(view._gait == "run" and current(view) == "Sprint", "quick steps sprint (%s)" % current(view))
	await create_timer(0.3).timeout
	view.move_to(view.position + Vector3(2.0, 0.0, 0.0), 0.5)
	await process_frame
	check(view._gait == "walk" and current(view) == "Walk", "stepping into place walks (%s)" % current(view))
	check(view.animator.speed_scale >= EntityView.GAIT_SCALE.x and view.animator.speed_scale <= EntityView.GAIT_SCALE.y,
		"at a matched cadence (%.2f)" % view.animator.speed_scale)
	await create_timer(0.7).timeout
	view.set_hurry(true)
	view.move_to(view.position + Vector3(16.0, 0.0, 0.0), MovementTiming.STEP_SECONDS)
	await process_frame
	check(view._gait == "run" and current(view) == "Sprint", "a hurried step sprints (%s)" % current(view))
	view.set_hurry(false)
	check(view._gait == "jog" and current(view) == "Jog_Fwd", "and jogs again once the hurry is off (%s)" % current(view))
	await create_timer(0.5).timeout
	view.set_pose("sleeping")
	await idle_out(view)
	var lay: Vector3 = view.position
	view.move_to(lay + Vector3(3.0, 0.0, 0.0), 0.5)
	check(view.position == lay + Vector3(3.0, 0.0, 0.0) and not view.moving(), "a sleeper is not walked, only put there")
	view.set_pose("standing")
	view.move_to(view.position + Vector3(3.0, 0.0, 0.0), 0.5)
	check(view.moving(), "a figure getting up is on its way")
	await process_frame
	check(current(view) == "LayToIdle", "but gets up first (%s)" % current(view))
	view.free()
	await process_frame
