# tier: fast
extends "res://tests/test_support.gd"

const EVENT: String = "MMapper.Combat.Event"
var now: float = 100.0

func run() -> void:
	table_checks()
	arc_checks()
	timing_checks()
	await stab_checks()
	await missed_checks()
	await kill_checks()
	await work_checks()
	await butcher_checks()
	await saddle_checks()
	await rite_checks()
	await sneak_checks()
	await veil_checks()
	await others_veil_checks()
	await fought_checks()
	await home_checks()
	await cut_checks()
	await avoided_checks()
	await absorbed_checks()
	await lookalike_checks()
	await gone_first_checks()
	await nobody_checks()
	await cast_checks()
	await shared_checks()
	end_test(0)

func table_checks() -> void:
	var stances: Array = EntityView.POSE_CLIPS.map(func(row: Array) -> String: return str(row[0]))
	var actions: Array = EntityView.ACTION_CLIPS.map(func(row: Array) -> String: return str(row[0]))
	check(SkillActs.names().size() > 10, "the table names the acts")
	for skill: String in SkillActs.names():
		var row: Dictionary = SkillActs.row_of(skill)
		check(TypedRead.num(row, "seconds") > 0.0 and str(row.get("pose", "")) in stances, "%s has a length and a pose figures know" % skill)
		var beats: Dictionary = TypedRead.dict(row, "beats")
		for stage: String in beats:
			var beat: Dictionary = beats[stage]
			check(not beat.has("pose") or str(beat["pose"]) in stances, "%s/%s: its pose is known" % [skill, stage])
			check(not beat.has("action") or str(beat["action"]) in actions, "%s/%s: its action is known" % [skill, stage])
			check(not beat.has("fx") or FxPlayer.drawn(str(beat["fx"])), "%s/%s: its effect is drawn" % [skill, stage])

func arc_checks() -> void:
	var ahead := Vector3(0.0, 0.0, 1.0)
	for from: Vector3 in [Vector3(0.0, 0.0, 3.0), Vector3(2.0, 0.0, 0.5), Vector3(-0.4, 0.0, 0.1), Vector3(0.0, 0.0, -4.0)]:
		var path: PackedVector3Array = SkillActs.arc_behind(from, Vector3.ZERO, ahead, 1.0)
		check(path[-1].distance_to(Vector3(0.0, 0.0, -1.0)) < 0.01, "the way from %s ends at the back: %s" % [from, path[-1]])
		var nearest: float = INF
		for point: Vector3 in path:
			nearest = minf(nearest, point.length())
		check(nearest > 0.99, "and never through the victim: %.2f" % nearest)

func timing_checks() -> void:
	var walking := MovementTiming.new()
	var sneaking := MovementTiming.new()
	walking.observe(1000)
	sneaking.observe(1000, true)
	check(sneaking.duration > walking.duration, "a sneaking step takes longer")
	check(sneaking.observe(1750, true) <= 0.75 and sneaking.observe(1800, true) <= 0.05, "and never falls behind the game")

func fight_room(names: Array) -> Dictionary:
	var chars := RoomChars.new()
	var entries: Array = []
	for index: int in range(names.size()):
		entries.append({"id": index + 10, "name": names[index], "position": "standing"})
	chars.apply_set(entries)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "You")
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	await process_frame
	return {"chars": chars, "occupants": occupants, "actor": actor, "vitals": vitals, "feed": feed, "director": director}

func end_room(room: Dictionary) -> void:
	for key: String in ["director", "actor", "occupants"]:
		(room[key] as Node).queue_free()
	for key: String in ["feed", "vitals", "chars"]:
		(room[key] as Node).free()
	await process_frame

func behindness(attacker: EntityView, victim: EntityView) -> float:
	var away: Vector3 = attacker.global_position - victim.global_position
	away.y = 0.0
	return away.normalized().dot(-FxShow.forward_of(victim))

func seconds(length: float) -> void:
	await create_timer(length).timeout

func until(done: Callable, most: float = 5.0) -> bool:
	var limit: int = Time.get_ticks_msec() + int(most * 1000.0)
	while Time.get_ticks_msec() < limit:
		if done.call():
			return true
		await process_frame
	return false

func stab_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var home: Vector3 = actor.global_position
	check(behindness(actor, orc) < 0.0, "the orc faces the player before the backstab")
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await process_frame
	check(actor.moving() and actor.gait() == "sneak", "the player sneaks round the victim: %s" % actor.gait())
	check(await until(func() -> bool: return not actor.moving()), "and gets there within the delay")
	check(behindness(actor, orc) > 0.95, "behind the back: %.2f" % behindness(actor, orc))
	var shown: String = actor.animator.current_animation if actor.animator != null else ""
	check(shown == str(actor.clips.get("crouch", "")), "crouched, waiting: %s" % shown)
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
	check(actor.actions.acting == "stab", "the blow is a stab: %s" % actor.actions.acting)
	var bled: float = orc.marks.bleed_at
	check(await until(func() -> bool: return orc.actions.acting == "stabbed"), "the victim takes it in the back")
	check(orc.marks.bleed_at > bled, "and bleeds")
	check(behindness(actor, orc) > 0.9, "before it turns")
	check(await until(func() -> bool: return behindness(actor, orc) < -0.8), "and then turns on the player")
	check(await until(func() -> bool: return director.acts.act_of(actor) == null and not actor.moving()), "the act ends")
	check(RoomOccupants.flat_distance(actor.global_position, home) < 0.05, "with the player back in place")
	await end_room(room)

func missed_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
	var home: Vector3 = actor.global_position
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await seconds(1.5)
	feed.receive(EVENT, {"kind": "backstab", "phase": "failed", "actor": "you", "detail": "sensed"})
	check(await until(func() -> bool: return behindness(actor, orc) < -0.8), "a victim that noticed whirls round")
	check(actor.actions.acting != "stab", "and nobody stabs")
	check(await until(func() -> bool: return director.acts.act_of(actor) == null and not actor.moving()), "the act ends")
	check(RoomOccupants.flat_distance(actor.global_position, home) < 0.05, "back in place")
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await seconds(0.5)
	feed.receive(EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "backstab"})
	check(director.acts.act_of(actor) == null and not actor.stalking, "a prompt with no result calls it off")
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await seconds(0.3)
	actor.move_to(Vector3(5.0, 0.0, 5.0), 0.3)
	director.body_moved(true)
	check(await until(func() -> bool: return not actor.moving()) and actor.position.distance_to(Vector3(5.0, 0.0, 5.0)) < 0.01,
		"a step out of the room is not walked back")
	await end_room(room)

func kill_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var slain: Array[bool] = []
	var told: Array[String] = []
	(room["director"] as CombatDirector).notice.connect(func(text: String, _kind: String) -> void: told.append(text))
	(room["director"] as CombatDirector).slain.connect(func(_event: Dictionary, _view: EntityView) -> void: slain.append(true))
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
	feed.receive(EVENT, {"kind": "death", "actor": "a burly orc"})
	(room["chars"] as RoomChars).apply_remove(10)
	check(orc.target() != "die" and slain.is_empty() and told.is_empty(), "the one killed stands until the blade is in")
	check(await until(func() -> bool: return orc.actions.acting == "stabbed"), "takes the stab")
	check(await until(func() -> bool: return orc.target() == "die"), "and then falls")
	check(told.size() == 1, "told once: %s" % [told])
	check(slain.size() == 1, "dying once: %d" % slain.size())
	check(actor.actions.acting != "", "the stab still plays")
	await end_room(room)

func work_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var man: EntityView = (room["occupants"] as RoomOccupants).views[11]
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "you", "detail": "track"})
	await seconds(0.5)
	check(actor.animator.current_animation == str(actor.clips["work"]), "tracking kneels: %s" % actor.animator.current_animation)
	feed.receive(EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "track"})
	await seconds(0.1)
	check(actor.held.is_empty() and actor.animator.current_animation != str(actor.clips["work"]), "the prompt gets the player up")
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "a tall man", "detail": "drain", "effect": "corpse"})
	check(director.acts.skill_of(man) == "drain", "another's work shows on them")
	director.acts.step(CombatBlows.now_seconds(director) + 60.0)
	check(director.acts.act_of(man) == null and man.held.is_empty(), "and ends by its own length")
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "you", "detail": "never-heard-of"})
	check(director.acts.act_of(actor) == null and feed.unrouted == 0, "a skill with no row shows nothing")
	await end_room(room)

func butcher(feed: CombatFeed, phase: String, who: String) -> void:
	feed.receive(EVENT, {"kind": "skill", "phase": phase, "actor": who, "detail": "butcher", "effect": "corpse of a brown fox"})

func butcher_checks() -> void:
	var room: Dictionary = await fight_room(["a brown fox", "a tall man"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var listed: Vector3 = actor.global_position + Vector3(2.0, 0.0, 1.0)
	director.acts.corpse_way = func(object: String) -> Vector3: return listed if object == "corpse of a brown fox" else Vector3.INF
	butcher(feed, "started", "you")
	check(await until(func() -> bool: return not actor.moving()), "the player goes to the corpse")
	check(RoomOccupants.flat_distance(actor.global_position, listed) <= EntityView.REACH * SkillActs.scale_of(actor) + 0.05,
		"and stands over the one named: %.2f" % RoomOccupants.flat_distance(actor.global_position, listed))
	director.acts.step(CombatBlows.now_seconds(director) + 20.0)
	check(director.acts.skill_of(actor) == "butcher", "a long butchering goes on until MUME ends it")
	butcher(feed, "done", "you")
	check(director.acts.act_of(actor) == null, "which it does")
	await end_room(room)

func saddle_checks() -> void:
	var room: Dictionary = await fight_room(["Kwarin", "a mountain mule"])
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var feed: CombatFeed = room["feed"]
	chars.apply_update({"id": 10, "driving": 11, "desc": "Kwarin is here riding a mountain mule."})
	chars.apply_update({"id": 11, "desc": "A mountain mule is standing here, ridden by Kwarin."})
	occupants.sync_pairs()
	var rider: EntityView = occupants.views[10]
	var mule: EntityView = occupants.views[11]
	check(rider.saddle.mount == mule, "the butcher rides in")
	butcher(feed, "started", "Kwarin")
	check(rider.saddle.mount == null, "and gets down to butcher")
	occupants.sync_pairs()
	occupants.relayout(true)
	check(rider.saddle.mount == null, "staying down while at it, whoever else comes")
	await seconds(1.0)
	check(rider.animator.current_animation == str(rider.clips["work"]), "bent over it: %s" % rider.animator.current_animation)
	butcher(feed, "done", "Kwarin")
	check(await until(func() -> bool: return rider.saddle.mount == mule), "and mounts again when finished")
	check(rider.held.is_empty(), "upright")
	await end_room(room)
	room = await fight_room(["a mountain mule"])
	chars = room["chars"]
	occupants = room["occupants"]
	feed = room["feed"]
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	mule = occupants.views[10]
	occupants.seat_player(mule)
	butcher(feed, "started", "you")
	check(actor.saddle.mount == null, "the player gets down too")
	occupants.seat_player(mule)
	check(actor.saddle.mount == null, "and is not put back mid-way")
	butcher(feed, "started", "you")
	director.acts.end(actor)
	check(actor.saddle.steed == null and actor.held.is_empty(), "cut off, nothing holds the player on foot")
	await end_room(room)

func rite_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	director.clock = func() -> float: return now
	director.fx.clock = director.clock
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "you", "detail": "corrupt"})
	feed.receive(EVENT, {"kind": "skill", "phase": "step", "actor": "you", "detail": "corrupt", "quality": "aura", "effect": "circlet"})
	for second: int in range(29):
		now += 1.0
		director.acts.step(now)
	check(director.acts.skill_of(actor) == "corrupt", "the rite holds until its next line")
	check(int(director.fx.played.get("act/gloom/dark", 0)) > 10, "the shadow keeps gathering")
	feed.receive(EVENT, {"kind": "skill", "phase": "step", "actor": "you", "detail": "corrupt", "quality": "lightning"})
	for turn: int in range(80):
		now += 0.25
		director.acts.step(now)
	check(int(director.fx.played.get("act/arcs/lightning", 0)) == 12, "the lightning strikes and stops: %d"
		% int(director.fx.played.get("act/arcs/lightning", 0)))
	feed.receive(EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "corrupt", "effect": "mithril circlet"})
	check(director.acts.act_of(actor) == null and int(director.fx.played.get("act/arcs/dark", 0)) == 1, "and the twist ends it")
	check(not actor.casting and director.find_children("*", "CastRing", true, false).is_empty(), "with no cast ring")
	await end_room(room)

func fought_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var place: Vector3 = orc.global_position
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	check(await until(func() -> bool: return not actor.moving()), "the player gets behind the orc")
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
	(room["chars"] as RoomChars).apply_update({"id": 10, "fighting": "you"})
	check(not orc.moving(), "an orc MUME says fights back keeps its place")
	check(await until(func() -> bool: return orc.actions.acting == "stabbed"), "until the blade is in")
	check(behindness(actor, orc) > 0.9 and RoomOccupants.flat_distance(orc.global_position, place) < 0.05, "its back still turned")
	check(await until(func() -> bool: return director.acts.act_of(actor) == null and not actor.moving() and not orc.moving()), "the act ends")
	await seconds(0.6)
	check(behindness(actor, orc) < -0.8, "and the orc faces the player at home: %.2f" % behindness(actor, orc))
	await end_room(room)

func home_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var home: Vector3 = actor.global_position
	for turn: int in range(2):
		feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
		await seconds(1.5)
		feed.receive(EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "backstab"})
		await seconds(0.15)
		check(actor.moving(), "the player walks home")
	check(await until(func() -> bool: return not actor.moving()), "and gets there")
	check(RoomOccupants.flat_distance(actor.global_position, home) < 0.05, "to the first place, not one on the way")
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await seconds(1.0)
	actor.set_pose("bashed")
	feed.receive(EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "backstab"})
	await seconds(0.2)
	check(not actor.moving(), "one knocked down lies there")
	actor.set_pose("standing")
	check(await until(func() -> bool: return director.acts.act_of(actor) == null and not actor.moving()), "and up again")
	check(RoomOccupants.flat_distance(actor.global_position, home) < 0.05, "goes home")
	await end_room(room)

func cut_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var man: EntityView = (room["occupants"] as RoomOccupants).views[11]
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "a tall man", "detail": "corrupt"})
	man.fidget_at = 0.0
	await seconds(0.3)
	check(man.actions.acting != "fidget", "nobody fidgets at a rite")
	feed.receive(EVENT, {"kind": "death", "actor": "a tall man"})
	check(director.acts.act_of(man) == null, "the dead one's rite ends")
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
	actor.move_to(Vector3(5.0, 0.0, 5.0), 0.5)
	director.body_moved(true)
	check(await until(func() -> bool: return not actor.moving()), "the player leaves before the thrust")
	await seconds(0.3)
	check(actor.actions.acting != "stab" and actor.position.distance_to(Vector3(5.0, 0.0, 5.0)) < 0.01, "which stays behind")
	await end_room(room)

func avoided_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
	var bled: float = orc.marks.bleed_at
	feed.receive(EVENT, {"kind": "backstab", "phase": "failed", "detail": "avoided", "actor": "you", "target": "a burly orc"})
	check(await until(func() -> bool: return actor.actions.acting == "stab"), "a stab that is avoided is still a stab")
	check(await until(func() -> bool: return orc.actions.acting == "dodge"), "which the victim dodges")
	check(await until(func() -> bool: return behindness(actor, orc) < -0.8), "and turns on the player")
	check(await until(func() -> bool: return orc.actions.acting.is_empty()) and is_equal_approx(orc.marks.bleed_at, bled), "unhurt")
	await end_room(room)
	room = await fight_room(["an experienced trapper"])
	actor = room["actor"]
	feed = room["feed"]
	feed.receive(EVENT, {"kind": "backstab", "phase": "failed", "detail": "avoided", "actor": "an experienced trapper", "target": "you"})
	check(await until(func() -> bool: return actor.actions.acting == "dodge"), "the player dodges one from behind too")
	await end_room(room)

func opacity(view: EntityView) -> Vector2:
	var span := Vector2(INF, 0.0)
	for node: Node in view.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_parent() is FireView or mesh.mesh == null:
			continue
		for surface: int in range(mesh.mesh.get_surface_count()):
			var look := mesh.get_active_material(surface) as BaseMaterial3D
			if look != null:
				span = Vector2(minf(span.x, look.albedo_color.a), maxf(span.y, look.albedo_color.a))
	return span

func veiled_all(view: EntityView) -> bool:
	return opacity(view).is_equal_approx(Vector2.ONE * (1.0 - BodyFade.VEIL))

func veil_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var modes := CharModes.new()
	modes.changed.connect(func(_key: String) -> void: SkillActs.wear(actor, modes))
	check(opacity(actor).is_equal_approx(Vector2.ONE), "a body is solid: %s" % opacity(actor))
	modes.receive(Protocol.CHAR_VITALS, {"hidden": true})
	check(veiled_all(actor), "one hidden is a little see-through, every part alike: %s" % opacity(actor))
	check(BodyFade.VEIL <= 0.4 and is_equal_approx(actor.plate.shown, 1.0), "but easy to find, its name whole")
	actor.fader.fade_to(1.0, 0.0)
	actor.fader.fade_to(0.0, 0.0)
	check(veiled_all(actor), "going out of sight and back leaves the veil")
	actor.rebody({"model": EntityView.MODEL_ROOT + EntityView.MODELS[1], "height": EntityView.HEIGHT}, "You")
	check(actor.model != null and veiled_all(actor), "a new body is veiled as the old one")
	check(actor.hang_accessory("light", {"at": "hand"}) != null and veiled_all(actor), "and what it takes in hand: %s" % opacity(actor))
	actor.marks.set_spirit(true)
	actor.marks.set_spirit(false)
	check(veiled_all(actor), "a spirit no more, it is veiled again")
	actor.dead = true
	check(opacity(actor).is_equal_approx(Vector2.ONE), "the dead are solid")
	actor.dead = false
	check(veiled_all(actor), "alive again and still hidden")
	modes.receive(Protocol.CHAR_VITALS, {"hidden": false})
	check(opacity(actor).is_equal_approx(Vector2.ONE), "found, it is solid")
	modes.receive(Protocol.CHAR_VITALS, {"hidden": true})
	modes.clear()
	check(opacity(actor).is_equal_approx(Vector2.ONE) and not actor.hiding, "a lost link leaves nobody hidden")
	modes.free()
	await end_room(room)

func others_veil_checks() -> void:
	var room: Dictionary = await fight_room(["a thief", "a thief"])
	var occupants: RoomOccupants = room["occupants"]
	var chars: RoomChars = room["chars"]
	var director: CombatDirector = room["director"]
	var first: EntityView = occupants.views[10]
	var second: EntityView = occupants.views[11]
	director.acts.on_stealth("sneak-arrive", "a thief", "west")
	check(second.sneaking and second.veiled and not first.veiled, "the one who came last is the one who sneaked in")
	director.acts.step(CombatBlows.now_seconds(director) + 60.0)
	check(not second.sneaking and not second.veiled, "standing there it is whole again")
	chars.apply_remove(10)
	director.acts.on_stealth("sneak-move", "a thief", "west")
	check(first.sneaking and first.veiled and not second.veiled, "one already out of Room.Chars is the one who sneaks off")
	director.acts.on_stealth("sneak-arrive", "a thief", "west")
	director.acts.on_stealth("hide-leave", "a thief", "")
	check(not second.veiled, "leaving a hiding place shows it whole")
	director.acts.on_stealth("sneak-arrive", "a thief", "west")
	director.acts.forget()
	check(not second.veiled and not second.sneaking, "and so does the session's end")
	await end_room(room)

func absorbed_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
	var bled: float = orc.marks.bleed_at
	var reactions: Array[String] = []
	feed.receive(EVENT, {"kind": "backstab", "phase": "failed", "detail": "absorbed", "actor": "you", "target": "a burly orc"})
	check(await until(func() -> bool: return actor.actions.acting == "stab"), "a stab absorbed is still a stab")
	var turned := func() -> bool:
		if not orc.actions.acting.is_empty() and orc.actions.acting not in reactions:
			reactions.append(orc.actions.acting)
		return behindness(actor, orc) < -0.8
	check(await until(turned), "and the victim turns on the player")
	check("stabbed" not in reactions and "hit_body" not in reactions and "dodge" not in reactions, "neither hurt nor dodging: %s" % [reactions])
	check(is_equal_approx(orc.marks.bleed_at, bled), "with no wound")
	await end_room(room)

func lookalike_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a burly orc"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var feed: CombatFeed = room["feed"]
	var first: EntityView = occupants.views[10]
	var second: EntityView = occupants.views[11]
	var stabbed: Array[EntityView] = []
	feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "2.orc"})
	check(await until(func() -> bool: return not actor.moving()), "the player gets behind the second orc")
	check(behindness(actor, second) > 0.95, "the one named: %.2f" % behindness(actor, second))
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "A burly orc"})
	var struck := func() -> bool:
		for orc: EntityView in [first, second]:
			if orc.actions.acting == "stabbed":
				stabbed.append(orc)
		return not stabbed.is_empty()
	check(await until(struck) and stabbed == [second], "and stabs that one, not its look-alike")
	await end_room(room)

func gone_first_checks() -> void:
	for names: Array in [["a burly orc", "a tall man"], ["a burly orc", "a burly orc"]]:
		var room: Dictionary = await fight_room(names)
		var actor: EntityView = room["actor"]
		var director: CombatDirector = room["director"]
		var feed: CombatFeed = room["feed"]
		var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
		var other: EntityView = (room["occupants"] as RoomOccupants).views[11]
		feed.receive(EVENT, {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
		check(await until(func() -> bool: return not actor.moving()), "the player gets behind the orc")
		(room["chars"] as RoomChars).apply_remove(10)
		feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
		feed.receive(EVENT, {"kind": "death", "actor": "a burly orc"})
		check(orc.target() != "die", "one taken out of the room before its death is told still stands")
		check(await until(func() -> bool: return orc.actions.acting == "stabbed"), "takes the stab")
		check(await until(func() -> bool: return orc.target() == "die"), "and then falls")
		check(other.actions.acting != "stabbed" and other.target() != "die", "nobody else does")
		check(await until(func() -> bool: return director.acts.act_of(actor) == null and not actor.moving()), "the act ends")
		await end_room(room)

func nobody_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	feed.receive(EVENT, {"kind": "skill", "phase": "step", "detail": "focus", "quality": "light"})
	check(director.acts.act_of(actor) == null and actor.held.is_empty(), "a rite nobody is named for is not the player's")
	await end_room(room)

func cast_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	feed.receive(EVENT, {"kind": "skill", "phase": "started", "actor": "you", "detail": "bash"})
	check(director.acts.skill_of(actor) == "bash", "a bash braces")
	feed.receive(EVENT, {"kind": "cast", "phase": "started", "actor": "you"})
	check(director.acts.act_of(actor) == null and actor.held.is_empty() and actor.casting, "and gives way to a cast")
	await end_room(room)
	room = await fight_room(["a burly orc"])
	actor = room["actor"]
	feed = room["feed"]
	var orc: EntityView = (room["occupants"] as RoomOccupants).views[10]
	feed.receive(EVENT, {"kind": "backstab", "actor": "you", "target": "a burly orc"})
	feed.receive(EVENT, {"kind": "cast", "phase": "started", "actor": "you"})
	check(await until(func() -> bool: return orc.actions.acting == "stabbed"), "a thrust under way still lands when a cast follows it")
	await end_room(room)

func shared_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var occupants: RoomOccupants = room["occupants"]
	var orc: EntityView = occupants.views[10]
	occupants.keep_still(10)
	occupants.keep_still(10)
	orc.position += Vector3(0.5, 0.0, 0.0)
	occupants.let_go(10)
	check(not orc.moving(), "one held by two stays while either holds it")
	occupants.let_go(10)
	check(orc.moving(), "and goes to its place when both let go")
	await end_room(room)

func sneak_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	actor.set_sneaking(true)
	actor.move_to(Vector3(3.0, 0.0, 0.0), 0.6)
	check(actor.gait() == "sneak", "sneaking on moves crouched: %s" % actor.gait())
	actor.set_sneaking(false)
	check(actor.gait() != "sneak", "and off, as before")
	actor.stop_moving()
	actor.set_hiding(true)
	await seconds(0.6)
	check(actor.animator.current_animation == str(actor.clips["crouch"]), "one hidden stays crouched")
	await end_room(room)
