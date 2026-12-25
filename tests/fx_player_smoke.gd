# tier: fast
extends "res://tests/combat_smoke.gd"

func run() -> void:
	table_checks()
	warm_kinds_checks()
	unborn_dot_checks()
	await carrier_checks()
	await level_and_setting_checks()
	await director_checks_fx()
	await gather_checks()
	await kill_checks()
	await impact_first_checks()
	await quake_checks()
	await shell_checks()
	print("fx player smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func table_checks() -> void:
	var schools: Dictionary = FxPlayer.schools()
	check(not FxPlayer.cues().is_empty(), "the effects table has cues")
	for cue: String in FxPlayer.cues():
		var spec: Dictionary = FxPlayer.effect(cue)
		check(str(spec.get("look", "")) in FxShow.LOOKS, "%s names a look the shows know: %s" % [cue, spec.get("look")])
		check(not spec.has("school") and not spec.has("level"), "%s leaves its school and level to the spell table" % cue)
		check(FxPlayer.spell_of(cue).is_empty() == spec.has("tint"), "%s has a tint exactly when it names no spell" % cue)
		check(schools.has(FxPlayer.school_of(cue)), "%s has a school with a colour" % cue)
	for spell: String in CombatDirector.SPELLS:
		check(not Spells.named(spell).is_empty(), "the blows' spell %s is in the spell table" % spell)
		check(FxPlayer.drawn(FxPlayer.spell_cue(spell)) or FxPlayer.undrawn().has(spell),
			"the spell %s has a look or is listed as undrawn" % spell)
	for spell: Variant in FxPlayer.undrawn():
		check(not FxPlayer.drawn(FxPlayer.spell_cue(str(spell))), "an undrawn spell has no look: %s" % spell)
	for word: String in BodyMarks.SHELL_ORDER:
		check(word in CombatFeed.AFFECTS, "a shell is an affect MUME names: %s" % word)
		check(FxPlayer.drawn(FxPlayer.affect_cue(word)), "and its taking hold has a look: %s" % word)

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

func unborn_dot_checks() -> void:
	var show := FxShow.new()
	var blended: int = 0
	for dots: CPUParticles3D in show.emitters():
		var material := dots.material_override as BaseMaterial3D
		if material != null and material.blend_mode != BaseMaterial3D.BLEND_MODE_ADD:
			blended += 1
			check(material.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES and material.billboard_keep_scale,
				"a show's blended particles keep their scale, so an unborn one is not drawn as a black quad")
	check(blended >= 2, "a show has blended particles (%d)" % blended)
	check(not FireView.smoke_material().billboard_keep_scale, "the fires' smoke keeps the scale it grows by")
	show.free()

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
	var show: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3}).show
	check(show != null and show.live, "a fireball plays")
	var hands: Vector3 = actor.hand_anchor()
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
	show = fx.play("spell/magic missile", {"caster": actor, "target": orc, "lands_at": 100.5}).show
	fx.advance(100.45)
	check(show.flight(100.45) > 0.5 and show.glow.global_position.distance_to(hands) > 0.5,
		"a carrier with little time left is drawn already under way")
	fx.forget()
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
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.0}).show
		fx.advance(100.1)
		sizes[cue] = glow_size(show) * float((show.glow.material_override as ShaderMaterial).get_shader_parameter("strength"))
		if cue == "spell/fireball":
			full_size = glow_size(show)
		fx.forget()
	check(sizes["spell/fireball"] > sizes["spell/magic missile"] * 1.4,
		"a fireball's impact is grander than a magic missile's: %s" % sizes)
	fx.set_mode("reduced")
	var reduced: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.0}).show
	fx.advance(100.1)
	check(glow_size(reduced) < full_size * 0.8, "reduced draws smaller: %.2f of %.2f" % [glow_size(reduced), full_size])
	fx.forget()
	fx.set_mode("off")
	check(fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3}).show == null
		and fx.live_shows().is_empty(), "off draws nothing")
	fx.set_mode("full")
	fx.most = 3
	for index: int in range(8):
		fx.play("spell/lightning bolt", {"caster": orc, "target": room["occupants"].views[11], "lands_at": 100.3})
	check(fx.live_shows().size() <= 3, "never more effects live than the budget: %d" % fx.live_shows().size())
	var own: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.3}).show
	for index: int in range(4):
		fx.play("spell/lightning bolt", {"caster": orc, "target": room["occupants"].views[11], "lands_at": 100.3})
	check(own.live and own.caster == actor, "the player's own effect outlasts bystanders' over the budget")
	fx.most = -1
	fx.forget()
	for cue: String in FxPlayer.cues():
		if str(FxPlayer.effect(cue)["look"]) == "gather":
			continue
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.3, "point": Vector3.ZERO}).show
		check(show != null and show.until - 100.0 <= 2.0, "%s is short" % cue)
		fx.forget()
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
	CombatBlows.clang(director, {}, actor, orc)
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
	check(man.has_action("cast_start") and EntityView.anchor_of(man.animator.current_animation) == EntityView.BETWEEN,
		"the wind-up's clip row names its anchor between the hands: %s" % man.animator.current_animation)
	var between: Vector3 = (man.hand_point(EntityView.LEFT) + man.hand_point(EntityView.RIGHT)) * 0.5
	var gathered: FxShow = null
	for show: FxShow in fx.live_shows():
		if show.caster == man:
			gathered = show
	check(gathered != null and gathered.origin().distance_to(between) < 0.001
		and man.hand_point(EntityView.LEFT).distance_to(man.hand_point(EntityView.RIGHT)) > 0.01,
		"and the gather glows there, between the hands, not at either: %s" % between)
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

func kill_checks() -> void:
	var room: Dictionary = await fx_room()
	var director: CombatDirector = room["director"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	var fx: FxPlayer = director.fx
	for cue: String in FxPlayer.cues():
		var look: String = str(FxPlayer.effect(cue)["look"])
		if not look in FxShow.CARRIERS:
			continue
		check(FxShow.KILL_AFTER.has(look), "%s has a kill variant" % cue)
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.3}).show
		var plain_until: float = show.until
		fx.slain(orc, 100.2)
		check(show.kill and is_equal_approx(show.lands_at, 100.2), "%s: a death lands it at once as a kill" % cue)
		check(show.until > plain_until - 0.1 + 0.001, "%s: the kill lasts longer than the plain impact" % cue)
		check(show.until - 100.0 <= 2.0, "%s: and is still short (%.2f s)" % [cue, show.until - 100.0])
		fx.forget()
	var harmed: FxCue = fx.play("spell/harm", {"caster": actor, "target": orc, "lands_at": 100.3})
	var other: FxShow = harmed.show
	fx.slain(actor, 100.1)
	check(not other.kill, "a death of somebody else leaves the show as it is")
	fx.forget()
	var reused: FxShow = fx.play("spell/fireball", {"caster": actor, "target": orc, "lands_at": 100.5}).show
	fx.land(harmed, 100.2)
	check(reused != other or is_equal_approx(reused.lands_at, 100.5), "a landing for a show since reused changes nothing")
	fx.forget()
	await end_fight(room)

func impact_first_checks() -> void:
	var room: Dictionary = await fx_room()
	var director: CombatDirector = room["director"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	orc.global_position = actor.global_position + Vector3(0.0, 0.0, -4.0)
	var fx: FxPlayer = director.fx
	for cue: String in ["spell/harm", "spell/dispel evil"]:
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.3}).show
		fx.advance(100.35)
		var near: int = 0
		var drawn: int = 0
		for piece: MeshInstance3D in show.pieces():
			if piece.visible:
				drawn += 1
				if RoomOccupants.flat_distance(piece.global_position, orc.global_position) < 0.8:
					near += 1
		check(drawn > 0 and near == drawn, "%s at its impact is drawn round the one struck (%d of %d)" % [cue, near, drawn])
		fx.forget()
	var lv: Dictionary[String, float] = {}
	for cue: String in ["spell/harm", "spell/chill touch", "spell/smother"]:
		var show: FxShow = fx.play(cue, {"caster": actor, "target": orc, "lands_at": 100.0}).show
		lv[cue] = show.size
		fx.forget()
	check(lv["spell/harm"] > lv["spell/chill touch"] * 1.4 and lv["spell/harm"] > lv["spell/smother"] * 1.4,
		"harm is grander than chill touch and smother: %s" % lv)
	var feed: CombatFeed = room["feed"]
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc",
		"detail": "harm"})
	var harm: FxShow = null
	for show: FxShow in fx.live_shows():
		if show.cue == "spell/harm":
			harm = show
	check(harm != null and harm.target == orc, "a harm blow plays harm on the one struck")
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "a burly orc"})
	check(harm != null and harm.kill and harm.lands_at <= CombatBlows.now_seconds(director) + 0.001,
		"its death line lands it at once, with the answer the death flushes, as a kill")
	await end_fight(room)

func quake_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var fx: FxPlayer = director.fx
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man", "detail": "earthquake"})
	check(int(fx.played.get("area/earthquake", 0)) == 1, "an earthquake with nobody struck runs its wave on the floor")
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "target": "you", "detail": "earthquake"})
	var debris: FxShow = null
	for show: FxShow in fx.live_shows():
		if show.cue == "spell/earthquake":
			debris = show
	check(debris != null and debris.target == actor and debris.caster == null, "debris falls on the one struck, from no caster")
	feed.receive("MMapper.Combat.Event", {"kind": "self", "phase": "fell", "actor": "you", "detail": "earthquake"})
	check(int(fx.played.get("self/fell", 0)) == 1, "a fall in an earthquake throws up dust")
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "detail": "earthquake"})
	check(int(fx.played.get("area/earthquake", 0)) == 1, "one felt from nearby draws nothing")
	await end_fight(room)

func shell_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man", "a dark shadow"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var fx: FxPlayer = director.fx
	var orc: EntityView = room["occupants"].views[10]
	orc.marks.set_affect("blind", true)
	orc.marks.set_affect("sanctuary", true)
	await create_timer(BodyMarks.SHELL_IN + 0.15).timeout
	var tinted: int = 0
	var meshes: int = 0
	for node: Node in orc.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_parent() is FireView:
			continue
		meshes += 1
		var over: Material = mesh.material_overlay
		if over != null and over.next_pass != null and (over.next_pass as ShaderMaterial).shader == BodyMarks.SHELL_SHADER:
			tinted += 1
	check(meshes > 0 and tinted == meshes, "a condition's tint and the sanctuary shell are one overlay, the shell its next pass (%d of %d)" % [tinted, meshes])
	var shipped: Dictionary[String, bool] = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		shipped[ShaderWarmup.kind_id(kind)] = true
	var warmup := ShaderWarmup.new()
	var missing: Array[String] = []
	for node: Node in orc.model.find_children("*", "MeshInstance3D", true, false):
		for kind: Dictionary in warmup.kinds_of(node as MeshInstance3D):
			if str(kind["m"]).contains("body_shell") and not shipped.has(ShaderWarmup.kind_id(kind)):
				missing.append(JSON.stringify(kind))
	warmup.free()
	check(missing.is_empty(), "the shell's kinds are in the shipped warm-up list (missing: %s)" % [missing])
	orc.marks.set_affect("blind", false)
	await process_frame
	var bare: int = 0
	for node: Node in orc.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.material_overlay is ShaderMaterial and (mesh.material_overlay as ShaderMaterial).shader == BodyMarks.SHELL_SHADER:
			bare += 1
	check(bare > 0, "the tint gone, the shell alone is the overlay")
	orc.marks.set_affect("sanctuary", false)
	await create_timer(BodyMarks.SHELL_OUT + 0.15).timeout
	check(not orc.marks.overlaid(), "the sanctuary over, nothing is left on the body")
	var views: Array[EntityView] = [actor]
	for id: int in [10, 11, 12]:
		views.append(room["occupants"].views[id])
	for index: int in range(views.size()):
		views[index].global_position = Vector3(0.0, 0.0, -1.0 - 2.0 * index)
	for view: EntityView in views:
		view.marks.set_affect("armour", true)
	var picked: EntityView = views[3]
	var chosen: Array[EntityView] = FxPlayer.shells_shown(views, actor, picked, 2)
	var want: Array[EntityView] = [actor, picked]
	check(chosen == want, "the shells go to the player, then the target, within the budget")
	chosen = FxPlayer.shells_shown(views, actor, null, 3)
	want = [actor, views[1], views[2]]
	check(chosen == want, "then to the nearest")
	fx.shells = 2
	fx.fit_shells(views, picked)
	check(views[0].marks.shell_allowed and views[3].marks.shell_allowed and not views[1].marks.shell_allowed
		and not views[2].marks.shell_allowed, "over the budget the others wear none")
	fx.set_mode("off")
	fx.fit_shells(views, picked)
	check(not views[0].marks.shell_allowed, "with effects off nobody wears a shell")
	fx.set_mode("full")
	fx.shells = -1
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "a tall man", "detail": "sanctuary"})
	check(int(fx.played.get("affect/sanctuary", 0)) == 1, "a sanctuary taking hold blooms once")
	await end_fight(room)
