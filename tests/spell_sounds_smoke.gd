# tier: fast
extends "res://tests/combat_smoke.gd"

const LINES_UP: PackedStringArray = ["armour", "shield", "sanctuary", "bless", "strength", "breath of briskness",
	"shroud", "sense life", "detect magic", "protection from evil", "watch room"]
const LINES_AGAIN: PackedStringArray = ["armour", "shield", "sanctuary", "bless", "strength", "breath of briskness",
	"shroud", "sense life", "detect magic"]

func run() -> void:
	spell_table_checks()
	await phase_order_checks()
	await kill_order_checks()
	await pairing_checks()
	await drawn_or_not_checks()
	await undrawn_spell_checks()
	await unseen_caster_checks()
	await no_blow_checks()
	await strained_checks()
	await touch_checks()
	await own_landing_checks()
	await every_spell_checks()
	print("spell sounds smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func listen(fx: FxPlayer, heard: Array[Dictionary]) -> Callable:
	var hear: Callable = func(cue: StringName, phase: StringName, source: Node3D, at: Vector3, facts: Dictionary) -> void:
		facts_whole(String(cue), String(phase), facts)
		heard.append({"cue": String(cue), "phase": String(phase), "source": source, "at": at, "facts": facts})
	fx.sounded.connect(hear)
	return hear

func facts_whole(cue: String, phase: String, facts: Dictionary) -> void:
	check(facts.has("group") and facts.has("class") and facts.has("voice") and facts.has("strained"),
		"%s:%s carries group, class, voice and strained: %s" % [cue, phase, facts])
	check(str(facts.get("voice", "")) in CasterVoice.voices(), "%s:%s has a voice: %s" % [cue, phase, facts.get("voice")])
	check(facts.get("strained") is bool, "%s:%s says whether it is strained" % [cue, phase])

func phases_of(heard: Array[Dictionary]) -> PackedStringArray:
	var said := PackedStringArray()
	for one: Dictionary in heard:
		said.append("%s:%s" % [one["cue"], one["phase"]])
	return said

func serials_paired(heard: Array[Dictionary], opening: String) -> bool:
	var open: Dictionary[int, int] = {}
	for one: Dictionary in heard:
		var serial: int = int(one["facts"]["serial"])
		if one["phase"] == opening:
			open[serial] = int(open.get(serial, 0)) + 1
		elif one["phase"] == "ended" and open.has(serial):
			open[serial] -= 1
	for serial: int in open:
		if open[serial] != 0:
			return false
	return not open.is_empty()

func spell_table_checks() -> void:
	var schools: Dictionary = FxPlayer.schools()
	check(Spells.names().size() >= 73, "the spell table holds MUME's spells: %d" % Spells.names().size())
	for spell: String in Spells.names():
		check(schools.has(Spells.school_of(spell)), "%s has a school with a colour: %s" % [spell, Spells.school_of(spell)])
		check(Spells.class_of(spell) in ["cleric", "mage", "shaman", "all"], "%s has its guild" % spell)
		check(Spells.level_of(spell) == -1 or Spells.level_of(spell) in range(1, 51), "%s has a level or none" % spell)
		check(Spells.named(spell) == spell, "%s names itself" % spell)
		check(Spells.group_of(spell) in Spells.GROUPS, "%s has one of the groups: %s" % [spell, Spells.group_of(spell)])
	check(Spells.named("color spray") == "colour spray" and Spells.named("dark powers") == "harm",
		"an alias names its spell")
	check(Spells.named("judicandus dies").is_empty() and Spells.school_of("") == Spells.NEUTRAL,
		"a word that is no spell has none, and the neutral school")

func phase_order_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc",
		"detail": "fireball"})
	feed.receive("MMapper.Combat.Event", cast_event("done", "you"))
	await impact(director)
	director.fx.advance(Time.get_ticks_msec() / 1000.0 + 3.0)
	var want := PackedStringArray(["cast/gather:gather", "cast/gather:ended", "cast/release:release",
		"spell/fireball:carrier", "spell/fireball:impact", "spell/fireball:ended"])
	check(phases_of(heard) == want, "the player's fireball sounds its moments in order: %s" % [phases_of(heard)])
	check(serials_paired(heard, "gather") and serials_paired(heard, "carrier"), "gather and carrier each end once, by serial")
	for one: Dictionary in heard:
		var facts: Dictionary = one["facts"]
		check(facts.get("caster_is_player") == true and not TypedRead.flag(facts, "target_is_player"), "%s:%s is the player's" % [one["cue"], one["phase"]])
		if one["cue"] != "cast/gather":
			check(facts["spell"] == "fireball" and facts["school"] == "fire" and int(facts["level"]) == 15,
				"%s:%s names the fireball, its school and level from the spell table: %s" % [one["cue"], one["phase"], facts])
	var carrier: Dictionary = heard[3] if heard.size() > 3 else {}
	check(not carrier.is_empty() and carrier["source"] == actor and carrier["facts"].has("to")
		and float(carrier["facts"]["lands_at"]) > 0.0, "the carrier leaves the caster with its landing time and place")
	var struck: Dictionary = heard[4] if heard.size() > 4 else {}
	check(not struck.is_empty() and struck["source"] == room["occupants"].views[10], "the impact is at the one struck")
	await end_fight(room)

func kill_order_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var fx: FxPlayer = director.fx
	var man: EntityView = room["occupants"].views[11]
	var orc: EntityView = room["occupants"].views[10]
	var heard: Array[Dictionary] = []
	listen(fx, heard)
	var now: float = Time.get_ticks_msec() / 1000.0
	director.play_fx(FxPlayer.spell_cue("lightning bolt"), {"caster": man, "target": orc, "lands_at": now + 0.3})
	fx.slain(orc, now + 0.1)
	fx.advance(now + 3.0)
	check(phases_of(heard) == PackedStringArray(["spell/lightning bolt:carrier", "spell/lightning bolt:impact",
		"spell/lightning bolt:kill", "spell/lightning bolt:ended"]), "a killing bolt: carrier, impact, kill, ended: %s" % [phases_of(heard)])
	check(heard.size() == 4 and heard[1]["facts"]["serial"] == heard[3]["facts"]["serial"] and heard[0]["facts"].get("caster_is_player") == false
		and heard[0]["facts"].get("target_is_player") == false,
		"one serial through the bolt's moments, not the player's")
	await end_fight(room)

func pairing_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var man: EntityView = room["occupants"].views[11]
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "a tall man"))
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	feed.receive("MMapper.Combat.Event", cast_event("done", "a tall man", {"detail": "cure light"}))
	await create_timer(CombatBlows.RELEASE_WINDOW + 0.05).timeout
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	var parent: Node = man.get_parent()
	parent.remove_child(man)
	director.prune_rings()
	parent.add_child(man)
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	feed.receive("MMapper.Combat.Event", cast_event("started", "a grey ghost"))
	var real: Callable = director.clock
	var later: float = CombatBlows.now_seconds(director) + CastRing.CAST_TIMEOUT + 1.0
	director.clock = func() -> float: return later
	director.process_frame_work(0.0)
	director.clock = real
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	director.forget()
	var gathers: int = phases_of(heard).count("cast/gather:gather")
	check(gathers == 6, "six casts gathered: %s" % [phases_of(heard)])
	check(serials_paired(heard, "gather"), "every gather is ended once: broken, finished, gone, timed out, seen or not, forgotten")
	check(phases_of(heard).count("cast/fizzle:fizzle") == 1 and phases_of(heard).count("cast/release:release") == 1,
		"the break fizzles and the finish releases")
	for one: Dictionary in heard:
		if one["cue"] == "cast/release":
			check(one["facts"]["spell"] == "cure light" and one["facts"]["school"] == "holy", "the words heard name the spell: %s" % one["facts"])
	await end_fight(room)

func scripted(fx: FxPlayer, man: EntityView, orc: EntityView) -> PackedStringArray:
	var heard: Array[Dictionary] = []
	var hear: Callable = listen(fx, heard)
	fx.play("cast/gather", {"caster": man})
	fx.play("cast/release", {"caster": man, "spell": "fireball"})
	var carried: FxCue = fx.play(FxPlayer.spell_cue("fireball"), {"caster": man, "target": orc, "lands_at": 100.3})
	fx.advance(100.2)
	fx.land(carried, 100.3)
	fx.slain(orc, 100.35)
	fx.play(FxPlayer.affect_cue("heal"), {"target": man})
	fx.play("cast/gather", {"caster": man})
	fx.play("cast/backfire", {"caster": man})
	fx.advance(103.0)
	fx.sounded.disconnect(hear)
	var said := PackedStringArray()
	for one: Dictionary in heard:
		said.append("%s:%s:%s:%s" % [one["cue"], one["phase"], one["source"] == man or one["source"] == orc, one["facts"]["school"]])
	return said

func drawn_or_not_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var actor: EntityView = room["actor"]
	var fx: FxPlayer = director.fx
	var man: EntityView = room["occupants"].views[11]
	var orc: EntityView = room["occupants"].views[10]
	var clock: Array[float] = [100.0]
	fx.clock = func() -> float: return clock[0]
	fx.set_process(false)
	var full: PackedStringArray = scripted(fx, man, orc)
	check(full.size() == 11, "the script sounds eleven moments: %s" % [full])
	var shown: FxShow = fx.play(FxPlayer.spell_cue("fireball"), {"caster": man, "target": orc, "lands_at": 100.3}).show
	check(shown != null and shown.colour.is_equal_approx(Color.html(str(FxPlayer.schools()["fire"]))),
		"what is drawn takes the spell table's school colour")
	fx.forget()
	fx.set_mode("off")
	var off: PackedStringArray = scripted(fx, man, orc)
	check(off == full, "with spell effects off the same moments sound: %s" % [off])
	check(fx.live_shows().is_empty(), "and nothing is drawn")
	fx.set_mode("full")
	fx.most = 1
	fx.play("cast/gather", {"caster": actor})
	var crowded: PackedStringArray = scripted(fx, man, orc)
	check(crowded == full, "with the budget full the same moments sound: %s" % [crowded])
	check(fx.live_shows().size() == 1 and fx.live_shows()[0].caster == actor, "and only the player's own is drawn")
	fx.most = -1
	fx.forget()
	await end_fight(room)

func undrawn_spell_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var fx: FxPlayer = director.fx
	var man: EntityView = room["occupants"].views[11]
	var orc: EntityView = room["occupants"].views[10]
	var heard: Array[Dictionary] = []
	listen(fx, heard)
	check(not FxPlayer.drawn(FxPlayer.spell_cue("energy drain")), "energy drain has no look")
	fx.play(FxPlayer.spell_cue("energy drain"), {"caster": man, "target": orc})
	check(heard.size() == 1 and heard[0]["phase"] == "carrier" and heard[0]["facts"]["school"] == "dark"
		and int(heard[0]["facts"]["level"]) == 13, "a spell with no look sounds with its school and level: %s" % [heard])
	heard.clear()
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "a tall man", "detail": "bless"})
	check(heard.size() == 1 and heard[0]["cue"] == "affect/bless" and heard[0]["phase"] == "impact"
		and heard[0]["source"] == man and heard[0]["facts"]["school"] == "holy", "an affect with no look sounds where it takes hold: %s" % [heard])
	heard.clear()
	fx.play("cast/release", {"caster": man, "spell": "dark powers"})
	check(heard.size() == 1 and heard[0]["facts"]["spell"] == "harm", "an alias sounds as its spell")
	fx.forget()
	await end_fight(room)

func unseen_caster_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	var unknown: FxCue = director.play_fx("affect/heal", {"target_name": "you"})
	check(not unknown.facts.has("caster_is_player") and unknown.facts.get("target_is_player") == true,
		"an unseen target keeps its role without inventing a caster")
	director.fx.forget()
	heard.clear()
	feed.receive("MMapper.Combat.Event", cast_event("started", "a hidden mage"))
	check(heard.size() == 1 and heard[0]["phase"] == "gather" and heard[0]["source"] == null
		and (heard[0]["at"] as Vector3).is_equal_approx(FxShow.chest_of(actor)),
		"a cast by somebody with no figure gathers at the listener: %s" % [heard])
	check(director.fx.holding(null, "a hidden mage"), "and is held by name")
	feed.receive("MMapper.Combat.Event", cast_event("done", "a hidden mage", {"detail": "fireball"}))
	check(phases_of(heard) == PackedStringArray(["cast/gather:gather", "cast/gather:ended", "cast/release:release"])
		and heard[2]["facts"]["spell"] == "fireball", "its finish ends the gather and releases the named spell: %s" % [phases_of(heard)])
	heard.clear()
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a hidden mage", "target": "a burly orc",
		"detail": "lightning bolt"})
	check(phases_of(heard).has("spell/lightning bolt:carrier"), "its bolt still flies: %s" % [phases_of(heard)])
	await impact(director)
	check(phases_of(heard).has("spell/lightning bolt:impact"), "and lands")
	director.forget()
	await end_fight(room)

func no_blow_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	for outcome: String in ["hit", "parry", "miss", "dodge"]:
		feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": outcome, "actor": "a burly orc", "target": "you",
			"verb": "slash", "part": "body"})
		feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": outcome, "actor": "you", "target": "a burly orc",
			"verb": "pierce", "part": "body"})
		await impact(director)
	CombatBlows.clang(director, {}, room["actor"], room["occupants"].views[10])
	check(int(director.fx.played.get("blow/clang", 0)) >= 1, "the parries' sparks played")
	check(heard.is_empty(), "no blow, swing or clang sounds through the spell moments: %s" % [phases_of(heard)])
	await end_fight(room)

func strained_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	feed.receive("MMapper.Combat.Event", cast_event("started", "you", {"quality": CombatFeed.SUN}))
	feed.receive("MMapper.Combat.Event", cast_event("done", "you", {"detail": "cure light"}))
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man", {"quality": CombatFeed.SUN}))
	await create_timer(CombatBlows.RELEASE_WINDOW + 0.05).timeout
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"quality": CombatFeed.SUN}))
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	var said := PackedStringArray()
	for one: Dictionary in heard:
		if one["phase"] != "ended":
			said.append("%s:%s" % [one["cue"], one["facts"]["strained"]])
	check(said == PackedStringArray(["cast/gather:true", "cast/release:true", "cast/land:true", "cast/gather:false", "cast/gather:false",
		"cast/fizzle:true", "cast/gather:false"]),
		"the player's cast begun or broken under the sun is strained, nobody else's and no later one: %s" % [said])
	director.forget()
	await end_fight(room)

func touch_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var engine := SoundEngine.new(SoundSettings.new(test_path("touch-outcomes.cfg"), false), true)
	root.add_child(engine)
	engine.set_process(false)
	var time: Array[float] = [100.0]
	engine.clock = func() -> float: return time[0]
	var shots := ShotVoices.new(engine)
	engine.add_child(shots)
	var spells := SpellSounds.new(shots)
	engine.add_child(spells)
	spells.bind(director.fx)
	director.fx.set_mode("off")
	for spell: String in ["darkness", "hold", "black breath"]:
		for phase: String in ["done", "broken", "refused"]:
			feed.receive("MMapper.Combat.Event", cast_event("started", "you", {"detail": spell}))
			feed.receive("MMapper.Combat.Event", cast_event(phase, "you", {"detail": spell}))
			check(not engine.touched, "%s %s alone cannot change the mix" % [spell, phase])
	for phase: String in ["refresh", "down", "resisted"]:
		feed.receive("MMapper.Combat.Event", {"kind": "affect", "detail": "hold", "phase": phase, "actor": "you"})
	for effect: String in ["paralysis", "black breath"]:
		feed.receive("MMapper.Combat.Event", {"kind": "affect", "detail": effect, "phase": "up", "actor": "you"})
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "detail": "black breath", "actor": "you", "outcome": "miss"})
	await impact(director)
	check(not engine.touched, "resistance, non-specific paralysis and an unconfirmed attack leave the mix unchanged")
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "detail": "black breath", "actor": "you", "outcome": "hit"})
	check(not engine.touched, "the release and carrier precede the hit")
	await impact(director)
	check(engine.touches.live.size() == 1 and is_equal_approx(engine.touches.db_of("music", 101.0), -3.0),
		"a confirmed black breath lowers music once at impact even with visuals off")
	engine.forget()
	var heard: Array[Dictionary] = []
	listen(director.fx, heard)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "detail": "darkness", "phase": "up", "actor": "you"})
	check(engine.touches.live.size() == 1 and is_equal_approx(engine.touches.cutoff(101.0), 1800.0),
		"an explicit darkness effect closes the filter")
	for sound: Dictionary in heard:
		if sound["phase"] == &"impact":
			spells.on_sounded(sound["cue"], sound["phase"], sound["source"], sound["at"], sound["facts"])
	check(engine.touches.live.size() == 1, "a repeated impact serial cannot start another touch")
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "detail": "hold", "phase": "up", "actor": "you"})
	check(engine.touches.live.size() == 2 and is_zero_approx(engine.touches.db_of("world", 100.3))
		and is_equal_approx(engine.touches.db_of("world", 100.65), -24.0), "an explicit hold effect hushes the world after the clicks")
	engine.forget()
	engine.free()
	await end_fight(room)

func own_landing_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var engine := SoundEngine.new(SoundSettings.new(test_path("own-landings.cfg"), false), true)
	root.add_child(engine)
	engine.set_process(false)
	var shots := ShotVoices.new(engine)
	engine.add_child(shots)
	var spells := SpellSounds.new(shots)
	engine.add_child(spells)
	var landed: Array[String] = []
	director.fx.sounded.connect(func(_cue: StringName, phase: StringName, _source: Node3D, at: Vector3, facts: Dictionary) -> void:
		if phase == &"impact":
			for shot: ShotVoices.Shot in spells.moment_shots(String(phase), at, facts):
				landed.append(shot.id))
	var prompt: Dictionary = {"tag": "prompt"}

	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"detail": "backfire"}))
	check(landed.is_empty(), "a backfire lands nothing: %s" % [landed])
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "shield"})
	director.on_element(prompt)
	feed.receive("MMapper.Combat.Event", cast_event("done", "you", {"detail": "shield"}))
	director.on_element(prompt)
	check(landed.size() == 1, "a shield whose done follows the prompt lands once: %s" % [landed])
	landed.clear()
	director.forget()

	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "breath of briskness"})
	director.on_element(prompt)
	feed.receive("MMapper.Combat.Event", cast_event("done", "you"))
	director.on_element(prompt)
	check(landed == ["spell.travel"], "breath of briskness cast by its short name lands with a sound that carries: %s" % [landed])
	landed.clear()
	director.forget()

	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	director.on_element(prompt)
	feed.receive("MMapper.Combat.Event", cast_event("done", "you", {"detail": "bless"}))
	check(landed.size() == 1, "your spell with no line of its own lands at its done, not at a later prompt: %s" % [landed])
	director.on_element(prompt)
	check(landed.size() == 1, "and once: %s" % [landed])
	director.forget()
	engine.forget()
	engine.free()
	await end_fight(room)

func every_spell_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var engine := SoundEngine.new(SoundSettings.new(test_path("every-spell.cfg"), false), true)
	root.add_child(engine)
	engine.set_process(false)
	var shots := ShotVoices.new(engine)
	engine.add_child(shots)
	var spells := SpellSounds.new(shots)
	engine.add_child(spells)
	var heard: Dictionary[String, int] = {}
	var said := PackedStringArray()
	director.fx.sounded.connect(func(cue: StringName, phase: StringName, _source: Node3D, at: Vector3, facts: Dictionary) -> void:
		said.append("%s:%s" % [cue, phase])
		if phase == &"impact" or phase == &"backfire":
			heard[String(phase)] = int(heard.get(String(phase), 0)) + spells.moment_shots(String(phase), at, facts).size())
	var prompt: Dictionary = {"tag": "prompt"}
	for spell: String in Spells.names():
		for how: String in ["landed", "backfired", "refreshed"]:
			if how == "refreshed" and not spell in LINES_AGAIN:
				continue
			director.forget()
			actor.actions.cut()
			heard.clear()
			said.clear()
			var named: Dictionary = {"detail": spell}
			feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
			if how == "backfired":
				feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"detail": "backfire"}))
			else:
				if spell in CombatDirector.SPELLS:
					feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
						"target": "a burly orc", "detail": spell})
				elif spell in SpellLandings.HEALS:
					feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you",
						"detail": "heal", "effect": spell})
				elif how == "refreshed" or spell in LINES_UP:
					feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "refresh" if how == "refreshed" else "up",
						"actor": "you", "detail": spell})
				director.on_element(prompt)
				feed.receive("MMapper.Combat.Event", cast_event("done", "you", named))
				if spell in CombatDirector.SPELLS:
					await impact(director)
			director.on_element(prompt)
			var landings: int = 0 if how == "backfired" else 1
			var breaks: int = 1 if how == "backfired" else 0
			check(int(heard.get("impact", 0)) == landings and int(heard.get("backfire", 0)) == breaks,
				"%s %s plays %d landing and %d backfire sounds: %s of %s" % [spell, how, landings, breaks, heard, said])
	director.forget()
	engine.forget()
	engine.free()
	await end_fight(room)
