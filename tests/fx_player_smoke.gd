# tier: map
extends "res://tests/combat_smoke.gd"

# The fx layer (FxPlayer, FxShow; FEAT.520, facts row fx.event_look): what an event looks like, played by CombatDirector
# and its helpers, read off what the shows draw. Rules any correct build satisfies:
#
#   - every cue of data/fx/effects.json names a look the shows know, a school with a colour and a level;
#   - a spell's carrier arrives at the impact time CombatDirector computed for the blow (the answer's), between the
#     hands and the target before it, at the target then; with less time than a flight it is drawn already under way;
#   - the finish burst plays once per cast, whatever order the hit line and the prompt come in;
#   - the gather glow lives as long as the ring: gone after a release, a break and the timeout of somebody else's
#     silent break; a broken cast fizzles, a backfire pops;
#   - a higher-level spell draws larger and brighter through its level alone;
#   - off draws nothing, reduced draws smaller; never more shows live than the budget, the player's own kept longest;
#   - every look is short (none lasts past two seconds), so no effect hides the figures for long;
#   - every kind of surface a show draws is in the shader warm-up's shipped list (data/render/warm_kinds.json).
#
#     ./run.sh --headless --script tests/fx_player_smoke.gd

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

## Every surface a show draws, read as the warm-up reads a piece, is a kind of the shipped list.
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

## A fight room whose FxPlayer runs on a clock of the test's.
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
	var chest: Vector3 = FxShow.chest_of(orc)
	fx.advance(100.15)
	var mid: Vector3 = show.glow.global_position
	check(show.glow.visible and mid.distance_to(hands) > 0.5 and mid.distance_to(chest) > 0.5,
		"half way, the orb is between the hands and the target: %s" % mid)
	fx.advance(100.3)
	check(show.glow.visible and show.glow.global_position.distance_to(chest) < 0.05,
		"at the blow's impact it is at the target: %s from %s" % [show.glow.global_position, chest])
	fx.advance(100.0 + 0.3 + FxShow.AFTER["orb"] + 0.01)
	check(not show.live and not show.visible, "and is over soon after")
	# Less time than a flight: already under way, never late.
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
	# The budget: never more than it live, the player's own kept over a bystander's.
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
	# Short: no look plays past two seconds.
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
	# The hit line first, the prompt's completion after it: one burst.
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
	var answered: float = float(director._answered.get(orc.get_instance_id(), -1.0))
	check(carrier != null and carrier.target == orc and absf(carrier.lands_at - answered) < 0.02,
		"and lands when the orc answers the blow (%.3f, %.3f)" % [carrier.lands_at if carrier != null else -1.0, answered])
	# The completion first, then the hit line.
	director._released.clear()
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("done", "you"))
	feed.receive("MMapper.Combat.Event", hit)
	check(int(fx.played.get("cast/release", 0)) == 2, "once again, the prompt first: %s" % fx.played)
	# Broken, backfired.
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"text": "You lost your concentration."}))
	check(int(fx.played.get("cast/fizzle", 0)) == 1 and not fx.holding(actor), "a broken cast fizzles out")
	feed.receive("MMapper.Combat.Event", cast_event("started", "a burly orc"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "a burly orc", {"detail": "backfire"}))
	check(int(fx.played.get("cast/backfire", 0)) == 1 and not fx.holding(orc), "a backfire pops at the caster")
	# A heal.
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "heal"})
	check(int(fx.played.get("affect/heal", 0)) == 1, "a heal rises round the one healed")
	# A parry's clang.
	CombatBlows.clang(director, actor, orc)
	check(int(fx.played.get("blow/clang", 0)) == 1, "a parry's clang throws its sparks through the fx layer")
	await end_fight(room)

func gather_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var man: EntityView = room["occupants"].views[11]
	var fx: FxPlayer = director.fx
	# Somebody else's cast that just breaks says nothing: the ring's timeout ends the glow too.
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	check(fx.holding(man), "somebody else's cast gathers light too")
	director._casts[man.get_instance_id()][1] = 0.0
	director.process_frame_work(0.016)
	check(not fx.holding(man), "and the ring's timeout lets it go")
	fx.advance(Time.get_ticks_msec() / 1000.0 + FxShow.LET_GO + 0.05)
	var left: int = 0
	for show: FxShow in fx.live_shows():
		if show.caster == man:
			left += 1
	check(left == 0, "nothing of it is left once gone out")
	# forget() takes everything.
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	director.forget()
	check(fx.live_shows().is_empty(), "the link gone, nothing plays")
	await end_fight(room)
