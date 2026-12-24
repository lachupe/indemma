# tier: nightly serial
extends "res://tests/combat_smoke.gd"

# The fight's checks that measure wall-clock time closely, split from tests/combat_smoke.gd (whose helpers it uses) so
# that only these run alone, after the other tests (tests/tiers.txt `serial`): under load a frame late is a check
# failed.
#
#     ./run.sh --headless --script tests/combat_timing_smoke.gd
#
# - The camera shakes for an earthquake and jolts for a hard blow, slighter and shorter, and stands exactly where it
#   was after; it waits CombatCamera.DELAY_SECONDS before closing in on a fight (its framing: combat_smoke).
# - The swing's shape: impact_seconds() is when the blade meets, the hit-stop holds it there within 0.07 s and lets go;
#   a parried blow springs back; the step in keeps the upper body clear of the other.
# - A severe hit throws the one struck back, holds it at contact and brings it back to its place; a light one barely.

func run() -> void:
	fast_rooms_off() # serial: its time budgets were set without fast rooms (test_support.fast_rooms_off())
	await swing_shape_checks()
	await recoil_checks()
	await camera_timing_checks()
	print("combat timing smoke OK")
	end_test(0)

## The camera's shake for an earthquake and jolt for a hard blow, and its wait before closing in on a fight.
func camera_timing_checks() -> void:
	var fight: Dictionary = await camera_fight()
	await shake_checks(fight["camera"], fight["director"], fight["rig"])
	await camera_delay_checks(fight["camera"], fight["vitals"], fight["rig"])
	end_camera_fight(fight)

## FIX.16 step 2: an earthquake shakes the view by a small offset in the camera's own plane that dies
## away, fainter when it is only felt from nearby, and gives the camera back the offsets it had --
## including one the view's framing gave it during the shake.
func shake_checks(camera: CombatCamera, director: CombatDirector, rig: OrbitRig) -> void:
	check(root.get_viewport().get_camera_3d() == rig.camera, "the map camera is the one in use")
	rig.camera.v_offset = -0.75
	var own := Vector2(rig.camera.h_offset, rig.camera.v_offset)
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "actor": "you", "detail": "earthquake"})
	check(camera.shaking(), "an earthquake shakes the view")
	var widest: float = 0.0
	var began: int = Time.get_ticks_msec()
	while camera.shaking() and Time.get_ticks_msec() - began < 200:
		await process_frame
		widest = maxf(widest, (Vector2(rig.camera.h_offset, rig.camera.v_offset) - own).length())
	check(widest > 0.0, "the view moves")
	check(widest <= rig.camera.size * CombatCamera.SHAKE_REACH * 1.5, "a little: %.3f" % widest)
	await create_timer(CombatCamera.SHAKE_SECONDS).timeout
	check(not camera.shaking() and Vector2(rig.camera.h_offset, rig.camera.v_offset) == own,
		"then stands exactly where it was: %s" % str(Vector2(rig.camera.h_offset, rig.camera.v_offset)))
	# Felt from nearby: fainter. The framing lifting the view meanwhile is kept.
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "detail": "earthquake"})
	var faint: float = 0.0
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 200:
		await process_frame
		faint = maxf(faint, (Vector2(rig.camera.h_offset, rig.camera.v_offset) - own).length())
	check(faint > 0.0 and faint < widest, "one felt from nearby is fainter: %.3f against %.3f" % [faint, widest])
	rig.camera.v_offset = -0.5
	await create_timer(CombatCamera.SHAKE_SECONDS).timeout
	check(not camera.shaking() and rig.camera.v_offset == -0.5 and rig.camera.h_offset == own.x,
		"a framing given meanwhile is kept: %.3f" % rig.camera.v_offset)
	rig.camera.v_offset = 0.0
	await jolt_checks(camera, director, rig, widest)

## FIX.16 (the user, 2026-09-30): a hard blow on or by the player jolts the view slightly -- weaker
## and shorter than an earthquake -- and a hard blow between two others, or a light one on the
## player, does not; a jolt during an earthquake does not cut its shake short.
func jolt_checks(camera: CombatCamera, director: CombatDirector, rig: OrbitRig, quake_widest: float) -> void:
	check(CombatDirector.JOLT < CombatDirector.QUAKE and CombatCamera.JOLT_SECONDS < CombatCamera.SHAKE_SECONDS * 0.5,
		"a jolt is slight and short")
	check(CombatBlows.hard_blow({"outcome": "hit", "severity": "extremely hard"})
		and CombatBlows.hard_blow({"outcome": "hit", "severity": "very hard", "effect": "shatter"})
		and CombatBlows.hard_blow({"outcome": "hit", "quality": "savagely"})
		and not CombatBlows.hard_blow({"outcome": "hit", "severity": "very hard"})
		and not CombatBlows.hard_blow({"outcome": "parry", "severity": "extremely hard"})
		and not CombatBlows.hard_blow({"outcome": "hit", "phase": "attempt", "effect": "shatter"}),
		"the threshold: extremely or incredibly hard, a shatter, savagely")
	var jolts: Array[float] = []
	var count := func(strength: float) -> void: jolts.append(strength)
	director.jolt.connect(count)
	var own := Vector2(rig.camera.h_offset, rig.camera.v_offset)
	# Between two others: nothing.
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "actor": "a burly orc", "target": "a goblin",
		"verb": "pound", "part": "body", "severity": "extremely hard", "effect": "shatter"})
	# A light blow on the player: nothing.
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "actor": "the one-eyed orc", "target": "you",
		"verb": "pound", "part": "body", "severity": "hard"})
	await impact(director)
	check(jolts.is_empty() and not camera.shaking(), "no jolt for others' fights or a light blow: %s" % str(jolts))
	# Taken: a jolt, slight and short.
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "actor": "the one-eyed orc", "target": "you",
		"verb": "pound", "part": "body", "severity": "extremely hard"})
	check(jolts.is_empty(), "the jolt waits for the blow to land")
	await impact(director)
	check(jolts == [CombatDirector.JOLT] and camera.shaking(), "a hard blow taken jolts the view: %s" % str(jolts))
	var widest: float = 0.0
	var began: int = Time.get_ticks_msec()
	while camera.shaking() and Time.get_ticks_msec() - began < 1000:
		await process_frame
		widest = maxf(widest, (Vector2(rig.camera.h_offset, rig.camera.v_offset) - own).length())
	var lasted: float = (Time.get_ticks_msec() - began) / 1000.0
	check(widest > 0.0 and widest < quake_widest * 0.6, "slighter than an earthquake: %.4f against %.4f" % [widest, quake_widest])
	check(lasted < CombatCamera.SHAKE_SECONDS, "and shorter: %.2f s" % lasted)
	check(Vector2(rig.camera.h_offset, rig.camera.v_offset) == own, "then the view stands where it was")
	# Dealt: a jolt too.
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": "hit", "actor": "you", "target": "the one-eyed orc",
		"verb": "pound", "part": "left arm", "severity": "very hard", "effect": "shatter"})
	await impact(director)
	check(jolts.size() == 2, "a hard blow dealt jolts the view")
	await create_timer(CombatCamera.JOLT_SECONDS + 0.1).timeout
	# FIX.16.4: a bash landing on the player jolts the view, the same slight jolt; the player's own bash
	# and a bash between two others do not.
	CombatStates.on_bash(director, {"kind": "bash", "actor": "a burly orc", "target": "a goblin"})
	CombatStates.on_bash(director, {"kind": "bash", "actor": "you", "target": "the one-eyed orc"})
	check(jolts.size() == 2, "no jolt for the player's own bash or others': %s" % str(jolts))
	CombatStates.on_bash(director, {"kind": "bash", "actor": "the one-eyed orc", "target": "you"})
	check(jolts.size() == 3 and jolts[2] == CombatDirector.JOLT and camera.shaking(),
		"a bash landing on the player jolts the view: %s" % str(jolts))
	var bash_widest: float = 0.0
	began = Time.get_ticks_msec()
	while camera.shaking() and Time.get_ticks_msec() - began < 1000:
		await process_frame
		bash_widest = maxf(bash_widest, (Vector2(rig.camera.h_offset, rig.camera.v_offset) - own).length())
	check(bash_widest > 0.0 and bash_widest < quake_widest * 0.6,
		"the bash's jolt is slight: %.4f against %.4f" % [bash_widest, quake_widest])
	check(Vector2(rig.camera.h_offset, rig.camera.v_offset) == own, "then the view stands where it was after the bash")
	director.get_actor_up()
	# The player's death jolts it once; somebody else's does not, nor a second line about the player's.
	CombatStates.on_death(director, {"kind": "death", "actor": "a goblin"})
	check(jolts.size() == 3, "no jolt for somebody else's death")
	CombatStates.on_death(director, {"kind": "death", "actor": "you"})
	check(jolts.size() == 4 and jolts[3] == CombatDirector.JOLT and camera.shaking(),
		"the player's death jolts the view: %s" % str(jolts))
	CombatStates.on_death(director, {"kind": "death", "actor": "you"})
	check(jolts.size() == 4, "a second death line before the relocation does not jolt again")
	await create_timer(CombatCamera.JOLT_SECONDS + 0.1).timeout
	check(not camera.shaking() and Vector2(rig.camera.h_offset, rig.camera.v_offset) == own,
		"the death's jolt is over within JOLT_SECONDS and the view stands where it was")
	director.revive()
	# During an earthquake: the shake keeps its length.
	camera.shake(CombatDirector.QUAKE)
	await process_frame
	camera.jolt(CombatDirector.JOLT)
	await create_timer(CombatCamera.JOLT_SECONDS + 0.1).timeout
	check(camera.shaking(), "a jolt does not cut an earthquake's shake short")
	await create_timer(CombatCamera.SHAKE_SECONDS).timeout
	check(not camera.shaking() and Vector2(rig.camera.h_offset, rig.camera.v_offset) == own, "and it ends as before")
	director.jolt.disconnect(count)

## Camera delay: a fight, begun by a blow out of nowhere or any other way, is closed in on only
## once it has lasted CombatCamera.DELAY_SECONDS, and one over before that is not closed in on at
## all. The blows are played at once all the same; only the camera waits.
func camera_delay_checks(camera: CombatCamera, vitals: CharVitals, rig: OrbitRig) -> void:
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	camera.delay = CombatCamera.DELAY_SECONDS
	check(CombatCamera.DELAY_SECONDS >= 0.5 and CombatCamera.DELAY_SECONDS <= 0.8, "the camera waits a short moment")
	var before: float = rig.camera.size
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	check(not camera.framing and camera.waiting(), "a fight just begun is not closed in on yet")
	check(is_equal_approx(rig.camera.size, before), "and the camera has not moved: %.1f" % rig.camera.size)
	await create_timer(CombatCamera.DELAY_SECONDS + 0.15).timeout
	check(camera.framing, "a moment later it closes in")
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	check(not camera.framing and is_equal_approx(rig.camera.size, before), "and goes back once it is over: %.1f" % rig.camera.size)
	# Over before the moment is up: never closed in on.
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(CombatCamera.DELAY_SECONDS * 0.4).timeout
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(CombatCamera.DELAY_SECONDS + 0.15).timeout
	check(not camera.framing and not camera.waiting() and is_equal_approx(rig.camera.size, before),
		"a fight over before the moment is up is not closed in on at all: %.1f" % rig.camera.size)

## The swing's shape (EntityView._swing_plan()): impact_seconds() is when the blade meets, by the speed curve --
## the clip stands at its contact share then, and the hit-stop holds it there -- and the stop lets go again. A
## heavier blow winds up slower; a dagger's is quicker than a two-hander's.
func swing_shape_checks() -> void:
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb",
		"height": 1.8, "tint": Color.WHITE}, "Knight")
	view.set_engaged(true)
	await create_timer(0.3).timeout
	for action: String in ["attack_slash", "attack_slash", "attack_thrust", "attack_bash"]:
		await until_idle(view)
		view.actions.brace(0.85, "hit")
		var lands: float = view.actions.impact_seconds(action)
		var plan: Dictionary = view.actions.swing_plan(action, {"weight": 0.85, "outcome": "hit"})
		var clip: String = str(plan["clip"])
		var length: float = view.animator.get_animation(clip).length
		var shape: Vector2 = EntityView.STRIKES.get(clip.to_lower(), EntityView.STRIKE_DEFAULT)
		check(is_equal_approx(lands, float(plan["impact"])), "%s: impact_seconds() is the plan's" % clip)
		var began: float = Time.get_ticks_msec() / 1000.0
		check(view.actions.act(action), "%s plays" % action)
		var stopped_at: float = -1.0
		var stopped_pos: float = -1.0
		var resumed_at: float = -1.0
		var resumed_pos: float = -1.0
		while Time.get_ticks_msec() / 1000.0 - began < 2.0 and view.actions.acting == action:
			await process_frame
			var now: float = Time.get_ticks_msec() / 1000.0
			if stopped_at < 0.0 and view.animator.speed_scale == 0.0:
				stopped_at = now - began
				stopped_pos = view.animator.current_animation_position
			elif stopped_at >= 0.0 and resumed_at < 0.0 and view.animator.speed_scale > 0.0:
				resumed_at = now - began
				await process_frame
				resumed_pos = view.animator.current_animation_position
		print("swing shape: %s impact_seconds %.3f, stopped at %.3f on clip %.3f (contact %.3f), resumed %.3f" % [clip, lands,
			stopped_at, stopped_pos, length * shape.y, resumed_at])
		check(stopped_at >= 0.0 and absf(stopped_pos - length * shape.y) < 0.012,
			"%s stops at its contact, %.3f s of the clip: %.3f" % [clip, length * shape.y, stopped_pos])
		check(absf(stopped_at - lands) < 0.07, "%s: at impact_seconds() %.3f: %.3f" % [clip, lands, stopped_at])
		check(resumed_at > stopped_at and resumed_at - stopped_at < float(plan["stop"]) + 0.08 and resumed_pos > stopped_pos,
			"%s: the hit-stop (%.3f s) lets go: stopped %.3f, resumed %.3f at %.3f" % [clip, plan["stop"], stopped_at,
			resumed_at, resumed_pos])
	# Heavier is slower to wind up and snaps through faster; a dagger quicker than a greatsword.
	var light: Dictionary = view.actions.swing_plan("attack_chop", {"weight": 0.1})
	var heavy: Dictionary = view.actions.swing_plan("attack_chop", {"weight": 1.0})
	check(float(heavy["windup"]) > float(light["windup"]) and float(heavy["impact"]) > float(light["impact"]),
		"a heavier blow gathers longer: %.3f / %.3f" % [light["windup"], heavy["windup"]])
	view.weapons.set_weapon("a dagger")
	var dagger: float = float(view.actions.swing_plan("attack_chop", {})["windup"])
	view.weapons.set_weapon("a greatsword", true)
	var great: float = float(view.actions.swing_plan("attack_chop", {})["windup"])
	check(dagger < great, "a dagger winds up quicker than a two-hander: %.3f / %.3f" % [dagger, great])
	# A parried blow springs back: the clip runs backwards after the stop.
	view.weapons.set_weapon("a longsword")
	await until_idle(view)
	view.actions.brace(0.4, "parry")
	view.actions.act("attack_chop")
	var backwards: bool = false
	var limit: int = Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < limit and view.actions.acting == "attack_chop":
		backwards = backwards or view.animator.speed_scale < 0.0
		await process_frame
	check(backwards, "a parried blow's blade springs back")
	# The step in never takes the upper body into the other: at close range a lunging clip is held back, at a
	# distance the body steps and drives in; the upper body ends BODY_GAP of the height from the other either way.
	for apart: float in [1.0, 1.4, 3.0]:
		await until_idle(view)
		view.actions.brace(0.85, "hit")
		view.actions.act("attack_chop")
		var lunge: float = float(EntityView.STRIKE_TRAVEL[str(view.actions.asked_plan["clip"]).to_lower()]) * view.figure_height()
		view.moves.step_in(apart, 0.2, 0.35, 0.85)
		var most: float = -9.0
		var least: float = 9.0
		var until: int = Time.get_ticks_msec() + 400
		while Time.get_ticks_msec() < until:
			await process_frame
			most = maxf(most, view.moves.nudge_z)
			least = minf(least, view.moves.nudge_z)
		var nearest: float = apart - (most if most > 0.0 else least) - lunge
		print("step in at %.1f: step %.3f, lunge %.3f, upper body %.3f from the other" % [apart, most if most > 0.0 else least, lunge, nearest])
		check(nearest >= EntityView.BODY_GAP * view.figure_height() - 0.01,
			"at %.1f apart the upper body stays %.2f clear: %.3f" % [apart, EntityView.BODY_GAP * view.figure_height(), nearest])
		if apart <= 1.0:
			check(least < -0.02, "and a lunging clip is held back at close range: %.3f" % least)
		if apart >= 3.0:
			check(most > EntityView.STEP_IN, "and steps and drives in from afar: %.3f" % most)
	view.queue_free()
	await process_frame

## A severe hit throws the one struck back, away from the one who struck, holds it a moment at contact and brings it
## back to its place; a light one barely.
func recoil_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
	vitals.receive("Char.Vitals", {"opponent": "a burly orc"})
	await all_idle([actor, orc])
	await create_timer(0.3).timeout
	var widest: Dictionary = {}
	for severity: String in ["", "very hard"]:
		var start: float = actor.global_position.distance_to(orc.model.global_position)
		var base: float = actor.global_position.distance_to(orc.global_position)
		feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
			"target": "a burly orc", "verb": "slash", "part": "body", "severity": severity})
		var farthest: float = 0.0
		var held: bool = false
		var limit: int = Time.get_ticks_msec() + 2500
		while Time.get_ticks_msec() < limit:
			await process_frame
			farthest = maxf(farthest, actor.global_position.distance_to(orc.model.global_position) - start)
			held = held or (orc.animator != null and orc.animator.speed_scale == 0.0)
		widest[severity] = farthest
		check(held or orc.animator == null, "%s: the one struck is held a moment at contact" % severity)
		check(absf(actor.global_position.distance_to(orc.model.global_position) - start) < 0.01
			and is_equal_approx(actor.global_position.distance_to(orc.global_position), base),
			"%s: and comes back to its place" % severity)
		await all_idle([actor, orc])
	var scale: float = orc.global_transform.basis.get_scale().z
	print("recoil: plain %.3f, very hard %.3f (scale %.2f)" % [widest[""], widest["very hard"], scale])
	check(float(widest["very hard"]) > 0.25 * scale, "a very hard hit throws the one struck back: %.3f" % widest["very hard"])
	check(float(widest["very hard"]) > float(widest[""]) + 0.06 * scale,
		"further than a plain one: %.3f / %.3f" % [widest[""], widest["very hard"]])
	await end_fight(room)
