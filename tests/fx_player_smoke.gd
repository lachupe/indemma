# tier: map
extends "res://tests/combat_smoke.gd"

func run() -> void:
	table_checks()
	warm_kinds_checks()
	await carrier_checks()
	await level_and_setting_checks()
	await director_checks_fx()
	await gather_checks()
	print("fx player smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func table_checks() -> void:
	var schools: Dictionary = FxPlayer.table().get("schools", {})
	check(not FxPlayer.cues().is_empty(), "the effects table has cues")
	for cue: String in FxPlayer.cues():
		var spec: Dictionary = FxPlayer.effect(cue)
		check(str(spec.get("look", "")) in FxShow.LOOKS, "%s names a look the shows know: %s" % [cue, spec.get("look")])
		check(schools.has(str(spec.get("school", ""))), "%s names a school with a colour" % cue)
		check(spec.has("level"), "%s has a level" % cue)
	for spell: String in ["magic missile", "fireball", "lightning bolt", "burning hands", "shocking grasp"]:
		check(not FxPlayer.spell_cue(spell).is_empty(), "the attack spell %s has its look" % spell)
		check(spell in CombatDirector.SPELLS, "and is a spell the blows know: %s" % spell)

func warm_kinds_checks() -> void:
	var shipped: Dictionary[String, bool] = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		shipped[ShaderWarmup.kind_id(kind)] = true
	var warmup := ShaderWarmup.new()
	var show := FxShow.new()
	var missing: Array[String] = []
	var seen: int = 0
	for child: Node in show.get_children():
		if child is GeometryInstance3D:
			for kind: Dictionary in warmup.kinds_of(child as GeometryInstance3D):
				seen += 1
				if not shipped.has(ShaderWarmup.kind_id(kind)):
					missing.append("%s on %d" % [str(kind["m"]).get_file(), int(kind["f"])])
	check(seen >= 6, "a show's pieces have kinds (%d)" % seen)
	check(missing.is_empty(), "every kind a show draws is in the shipped warm-up list (missing: %s)" % [missing])
	show.free()
	warmup.free()

func fx_room() -> Dictionary:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	room["now"] = [100.0]
	var now: Array = room["now"]
	director.fx.clock = func() -> float: return float(now[0])
	director.fx.set_process(false)
	return room

func carrier_checks() -> void:
	var room: Dictionary = await fx_room()
	var director: CombatDirector = room["director"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	orc.global_position = actor.global_position + Vector3(0.0, 0.0, -4.0)
	var fx: FxPlayer = director.fx
	var show: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3})
	check(show != null and show.live, "a fireball plays")
	var hands: Vector3 = FxShow.hands_of(actor)
	var chest: Vector3 = FxShow.struck_at(orc, hands)
	fx.advance(100.15)
	var mid: Vector3 = show.glow.global_position
	check(show.glow.visible and mid.distance_to(hands) > 0.5 and mid.distance_to(chest) > 0.5,
		"half way, the orb is between the hands and the target: %s" % mid)
	fx.advance(100.3)
	check(show.glow.visible and show.glow.global_position.distance_to(chest) < 0.05,
		"at the blow's impact it is at the target: %s from %s" % [show.glow.global_position, chest])
	check(show.sparks.lifetime <= show.until - 100.3 + 0.001, "its dots live no longer than the show")
	fx.advance(100.45)
	var burning: int = 0
	for flame: MeshInstance3D in show.flames:
		if flame.visible and RoomOccupants.flat_distance(flame.global_position, orc.global_position) < 0.6:
			burning += 1
	check(burning >= 3, "the fireball's fire envelops the one struck (%d flames)" % burning)
	fx.advance(100.0 + 0.3 + FxShow.AFTER["fireball"] + 0.01)
	check(not show.live and not show.visible, "and is over soon after")
	check(not show.sparks.emitting and not show.puffs.emitting, "and its dots stop with it")
	show = fx.play("spell/magic missile", {"caster": actor, "target": orc, "lands_at": 100.5})
	fx.advance(100.45)
	check(show.flight(100.45) > 0.5 and show.glow.global_position.distance_to(hands) > 0.5,
		"a carrier with little time left is drawn already under way")
	fx.clear()
	await end_fight(room)

func glow_size(show: FxShow) -> float:
	return show.glow.global_transform.basis.get_scale().x

func level_and_setting_checks() -> void:
	var room: Dictionary = await fx_room()
	var director: CombatDirector = room["director"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	var fx: FxPlayer = director.fx
	check(FxPlayer.scale_of(15) > FxPlayer.scale_of(1) * 1.5, "a level-15 spell is half as large again as a level-1")
	var sizes: Dictionary[String, float] = {}
	var full_size: float = 0.0
	for cue: String in ["spell/fireball", "spell/magic missile"]:
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.0})
		fx.advance(100.1)
		sizes[cue] = glow_size(show) * float((show.glow.material_override as ShaderMaterial).get_shader_parameter("strength"))
		if cue == "spell/fireball":
			full_size = glow_size(show)
		fx.clear()
	check(sizes["spell/fireball"] > sizes["spell/magic missile"] * 1.4,
		"a fireball's impact is grander than a magic missile's: %s" % sizes)
	fx.set_mode("reduced")
	var reduced: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.0})
	fx.advance(100.1)
	check(glow_size(reduced) < full_size * 0.8, "reduced draws smaller: %.2f of %.2f" % [glow_size(reduced), full_size])
	fx.clear()
	fx.set_mode("off")
	check(fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3}) == null
		and fx.live_shows().is_empty(), "off draws nothing")
	fx.set_mode("full")
	fx.most = 3
	for index: int in range(8):
		fx.play("spell/lightning bolt", {"caster": orc, "target": room["occupants"].views[11], "lands_at": 100.3})
	check(fx.live_shows().size() <= 3, "never more effects live than the budget: %d" % fx.live_shows().size())
	var own: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3})
	for index: int in range(4):
		fx.play("spell/lightning bolt", {"caster": orc, "target": room["occupants"].views[11], "lands_at": 100.3})
	check(own.live and own.caster == actor, "the player's own effect outlasts bystanders' over the budget")
	fx.most = -1
	fx.clear()
	for cue: String in FxPlayer.cues():
		if str(FxPlayer.effect(cue)["look"]) == "gather":
			continue
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.3, "point": Vector3.ZERO})
		check(show != null and show.until - 100.0 <= 2.0, "%s is short" % cue)
		fx.clear()
	await end_fight(room)

func director_checks_fx() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	var fx: FxPlayer = director.fx
	var hit: Dictionary = {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc", "detail": "fireball"}
	feed.receive("MMapper.Combat.Event", cast_event("started", "you", {"text": "You start to concentrate..."}))
	check(fx.holding(actor), "the player's cast gathers light in the hands")
	feed.receive("MMapper.Combat.Event", hit)
	feed.receive("MMapper.Combat.Event", cast_event("done", "you"))
	check(int(fx.played.get("cast/release", 0)) == 1, "the finish burst plays once, hit line first: %s" % fx.played)
	check(not fx.holding(actor), "and the gather is let go")
	check(int(fx.played.get("spell/fireball", 0)) == 1, "the fireball's carrier plays")
	var carrier: FxShow = null
	for show: FxShow in fx.live_shows():
		if show.cue == "spell/fireball":
			carrier = show
	check(carrier != null and carrier.target == orc and carrier.lands_at > CombatBlows.now_seconds(director),
		"and flies at the orc, landing later")
	var first: float = carrier.lands_at if carrier != null else 0.0
	var man: EntityView = room["occupants"].views[11]
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	feed.receive("MMapper.Combat.Event", cast_event("done", "a tall man"))
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man", "target": "a burly orc",
		"detail": "fireball"})
	check(int(fx.played.get("cast/release", 0)) == 2, "once again, the prompt first: %s" % fx.played)
	var second: FxShow = null
	for show: FxShow in fx.live_shows():
		if show.cue == "spell/fireball" and show.caster == man:
			second = show
	check(second != null and second.lands_at >= first + CombatBlows.REACT_SPACING - 0.001,
		"a second spell at the same orc lands when its spaced answer comes (%.3f after %.3f)"
		% [second.lands_at if second != null else -1.0, first])
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"text": "You lost your concentration."}))
	check(int(fx.played.get("cast/fizzle", 0)) == 1 and not fx.holding(actor), "a broken cast fizzles out")
	feed.receive("MMapper.Combat.Event", cast_event("started", "a burly orc"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "a burly orc", {"detail": "backfire"}))
	check(int(fx.played.get("cast/backfire", 0)) == 1 and not fx.holding(orc), "a backfire pops at the caster")
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "heal"})
	check(int(fx.played.get("affect/heal", 0)) == 1, "a heal rises round the one healed")
	CombatBlows.clang(director, actor, orc)
	check(int(fx.played.get("blow/clang", 0)) == 1, "a parry's clang throws its sparks through the fx layer")
	await end_fight(room)

func gather_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var man: EntityView = room["occupants"].views[11]
	var fx: FxPlayer = director.fx
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	check(fx.holding(man), "somebody else's cast gathers light too")
	director.end_ring(man, "fading")
	check(not fx.holding(man), "and the ring's end lets it go")
	fx.advance(Time.get_ticks_msec() / 1000.0 + FxShow.LET_GO + 0.05)
	var left: int = 0
	for show: FxShow in fx.live_shows():
		if show.caster == man:
			left += 1
	check(left == 0, "nothing of it is left once gone out")
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	director.forget()
	check(fx.live_shows().is_empty(), "the link gone, nothing plays")
	await end_fight(room)
