# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("mob-voices-smoke.cfg")

const RACES: Dictionary = {"wolf": "beast.wolf", "bear": "beast.bear", "undead": "undead"}
const OF: Dictionary = {"a grey wolf": "wolf", "a brown bear": "bear", "a wight": "undead", "a willow": "plant"}

func run() -> void:
	voice_checks()
	rest_checks()
	fallback_checks()
	own_only_checks()
	special_checks()
	shipped_checks()
	shot_checks()
	end_test(0)

func made() -> MobVoices:
	return MobVoices.new({"races": RACES}, func(mob: String) -> String: return str(OF.get(mob, "")))

func voice_checks() -> void:
	var voices: MobVoices = made()
	check(voices.voice_of("a grey wolf") == "beast.wolf", "a mob speaks with its race's voice")
	check(voices.voice_of("a willow").is_empty(), "a race the table lacks is silent")
	check(voices.voice_of("Somebody").is_empty(), "one the mob database does not know is silent")
	check(voices.voice_of("you").is_empty() and voices.voice_of("").is_empty(), "your own character is no mob")
	check(voices.said(MobVoices.HURT, "a wight", 10.0) == "mob.hurt.undead", "the event is the moment, then the voice")

func rest_checks() -> void:
	var voices: MobVoices = made()
	voices.spoken("a grey wolf", 10.0)
	check(voices.said(MobVoices.HURT, "a grey wolf", 10.5).is_empty(), "a mob that just cried rests before it is hurt aloud again")
	check(not voices.said(MobVoices.HURT, "a grey wolf", 12.0).is_empty(), "after the rest it cries again")
	check(voices.said(MobVoices.ATTACK, "a grey wolf", 12.0).is_empty(), "its attack cry rests longer")
	check(voices.said(MobVoices.HURT, "a grey wolf", 10.5, true) == "mob.hurt.beast.wolf.heavy", "a heavy blow cries out even while it rests")
	check(not voices.said(MobVoices.DEATH, "a grey wolf", 10.1).is_empty(), "a death cry never waits")
	check(not voices.said(MobVoices.HURT, "a brown bear", 10.5).is_empty(), "each mob rests on its own")
	check(voices.said(MobVoices.ATTACK, "grey wolf", 10.5).is_empty(), "a mob rests by its name with or without the article")
	voices.forget()
	check(not voices.said(MobVoices.ATTACK, "a grey wolf", 10.1).is_empty(), "a new room forgets the rests")

func fallback_checks() -> void:
	var sounds := SoundCatalogue.new({
		"wolf.attack": {"files": ["a.ogg"]},
		"beast.attack": {"files": ["b.ogg"]},
		"beast.death": {"files": ["c.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.attack.beast.wolf sound=wolf.attack\n#reaction mob.attack.beast sound=beast.attack\n#reaction mob.death.beast sound=beast.death"))
	var voices: MobVoices = made()
	check(sounds.heard_on(voices.said(MobVoices.ATTACK, "a grey wolf", 0.0)) == "wolf.attack", "a voice's own cry plays")
	check(sounds.heard_on(voices.said(MobVoices.ATTACK, "a brown bear", 0.0)) == "beast.attack", "a voice without one takes its kind's")
	check(sounds.heard_on(voices.said(MobVoices.DEATH, "a grey wolf", 0.0)) == "beast.death", "moment by moment")
	check(sounds.heard_on(voices.said(MobVoices.HURT, "a wight", 0.0)).is_empty(), "a kind with no cry for the moment is silent")
	sounds = SoundCatalogue.new({
		"wolf.hurt": {"files": ["a.ogg"]},
		"bear.hurt.heavy": {"files": ["b.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.hurt.beast.wolf sound=wolf.hurt\n#reaction mob.hurt.beast.bear.heavy sound=bear.hurt.heavy"))
	check(sounds.heard_on(MobVoices.resolve_event(sounds, voices.said(MobVoices.HURT, "a grey wolf", 0.0, true))) == "wolf.hurt",
		"a voice with no heavy cry gives its hurt cry")
	check(sounds.heard_on(MobVoices.resolve_event(sounds, voices.said(MobVoices.HURT, "a brown bear", 0.0, true))) == "bear.hurt.heavy",
		"one with a heavy cry gives that")
	sounds = SoundCatalogue.new({
		"wolf.hurt": {"files": ["a.ogg"]},
		"beast.hurt.heavy": {"files": ["b.ogg"]},
		"bear.hurt.heavy": {"files": ["c.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.hurt.beast.wolf sound=wolf.hurt\n#reaction mob.hurt.beast.heavy sound=beast.hurt.heavy\n#reaction mob.hurt.beast.bear.heavy sound=bear.hurt.heavy"))
	check(sounds.heard_on(MobVoices.resolve_event(sounds, voices.said(MobVoices.HURT, "a grey wolf", 0.0, true))) == "beast.hurt.heavy",
		"a voiced mob reaches its kind's heavy cry before its own non-heavy cry")
	check(sounds.heard_on(MobVoices.resolve_event(sounds, voices.said(MobVoices.HURT, "a brown bear", 0.0, true))) == "bear.hurt.heavy",
		"a voice's own heavy cry still wins over its kind's heavy cry")

func special_checks() -> void:
	var voices: MobVoices = made()
	var details: Dictionary[String, String] = {"web-start": "web", "web": "web", "wind": "wind", "shriek": "shriek", "roar": "roar",
		"howl": "howl", "far-howl": "howl_far", "whip": "whip", "tail": "tail"}
	for detail: String in details:
		check(MobVoices.special_event(detail) == "mob.special." + details[detail], "%s is mob.special.%s" % [detail, details[detail]])
		check(voices.said_special(detail, "a creature nobody knows", "", 0.0) == "mob.special." + details[detail], "%s needs no race" % detail)
	check(MobVoices.special_event("mystery").is_empty(), "an attack this client does not know has no event")
	check(voices.said_special("wind", "you", "", 0.0).is_empty(), "the player's own character is never a mob")
	voices.special_spoken("web-start", "a grey wolf", "you", 10.0)
	check(voices.said_special("web", "a grey wolf", "you", 11.0).is_empty(), "a web after its start is the same attack")
	check(not voices.said_special("web", "a grey wolf", "a tall man", 11.0).is_empty(), "the same creature webbing somebody else is another attack")
	check(not voices.said_special("web", "a brown bear", "you", 11.0).is_empty(), "another creature's is its own")
	check(not voices.said_special("web", "a grey wolf", "you", 10.0 + MobVoices.SPECIAL_RESTS["web"]).is_empty(), "a later one sounds")
	voices.special_spoken("wind", "a grey wolf", "", 10.0)
	check(not voices.said_special("wind", "a grey wolf", "", 10.0).is_empty(), "two winds are two sounds")
	voices.forget()
	check(not voices.said_special("web", "a grey wolf", "you", 11.0).is_empty(), "a new room forgets them")
	check(MobVoices.way_of("east") == Vector3.RIGHT and MobVoices.way_of("north") == Vector3.FORWARD and MobVoices.way_of("up") == Vector3.UP, "east is +x, north is -z")
	check(MobVoices.way_of("sideways") == Vector3.ZERO, "no such way")

func own_only_checks() -> void:
	var files: Dictionary = {"files": ["a.ogg"]}
	var sounds := SoundCatalogue.new({"wolf.notice": files, "beast.notice": files, "beast.idle": files, "undead.attack": files},
		SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.notice.beast.wolf sound=wolf.notice\n#reaction mob.notice.beast sound=beast.notice\n#reaction mob.idle.beast sound=beast.idle\n#reaction mob.attack.undead sound=undead.attack"))
	var voices: MobVoices = made()
	var heard: Callable = func(moment: String, mob: String) -> String:
		return sounds.heard_on(MobVoices.resolve_event(sounds, voices.said(moment, mob, 0.0)))
	check(heard.call(MobVoices.NOTICE, "a grey wolf") == "wolf.notice", "a voice with its own notice plays it")
	check(heard.call(MobVoices.NOTICE, "a brown bear") == "", "one without is silent, not its kind's")
	check(heard.call(MobVoices.IDLE, "a grey wolf") == "", "nor does it idle with its kind's")
	check(heard.call(MobVoices.NOTICE, "a wight") == "" and heard.call(MobVoices.IDLE, "a wight") == "", "nor with its attack cry")

func shipped_checks() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	var table: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MobVoices.TABLE)), "races")
	check(not table.is_empty(), "the shipped table names races")
	for race: String in table:
		var voice: String = str(table[race])
		var id: String = sounds.heard_on(MobVoices.ATTACK + SoundCatalogue.PART + voice)
		check(not sounds.playable(id).is_empty(), "race %s (%s) has an attack cry with a file" % [race, voice])
		for moment: String in MobVoices.OWN_ONLY:
			var own: String = sounds.heard_on(MobVoices.resolve_event(sounds, moment + SoundCatalogue.PART + voice))
			var kind: String = moment.get_slice(SoundCatalogue.PART, 1)
			check(own.is_empty() or (own.ends_with(SoundCatalogue.PART + kind) and not sounds.playable(own).is_empty()),
				"race %s (%s) has a take of its own for %s or none: %s" % [race, voice, moment, own])
	var wanted: Dictionary[String, Array] = {"troll": ["mob.troll.notice", "mob.troll.idle"], "wolf": ["mob.wolf.notice", "mob.wolf.idle"],
		"undead": ["mob.undead.notice", "mob.undead.idle"]}
	for race: String in ["cat", "badger", "animal"]:
		wanted[race] = ["mob.beast.notice", ""]
	wanted["bear"] = ["", "mob.beast.idle"]
	for race: String in ["boar", "rat", "bat", "bird"]:
		wanted[race] = ["", ""]
	for race: String in wanted:
		check(table.has(race), "the table has the race %s" % race)
		for index: int in 2:
			var moment: String = [MobVoices.NOTICE, MobVoices.IDLE][index]
			var own: String = sounds.heard_on(MobVoices.resolve_event(sounds, moment + SoundCatalogue.PART + str(table.get(race, ""))))
			check(own == wanted[race][index], "%s of %s is '%s', not '%s'" % [moment, race, wanted[race][index], own])

func shot_checks() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var fights := FightSounds.new(engine.shots)
	fights.clock = func() -> float: return 50.0
	check(fights.voice_shot(MobVoices.HURT, "a wight", null, FightSounds.YOURS, 0) == null, "with no voices bound nothing cries")
	fights.mobs = made()
	var shot: ShotVoices.Shot = fights.voice_shot(MobVoices.HURT, "a wight", null, FightSounds.YOURS, 0)
	check(shot != null and shot.id == "mob.undead.hurt" and not shot.place.placed, "a wight hurt cries with the undead's voice: %s" % [shot.id if shot != null else ""])
	check(fights.voice_shot(MobVoices.HURT, "a wight", null, FightSounds.OTHERS, FightSounds.BUSY + 1) == null,
		"in a busy fight the cries of others are dropped")
	check(fights.voice_shot(MobVoices.HURT, "a wight", null, FightSounds.OTHERS, 0) != null, "in a quiet one they are heard")
	check(fights.voice_shot(MobVoices.HURT, "a willow", null, FightSounds.YOURS, 0) == null, "a silent race makes no shot")
	var heavy: ShotVoices.Shot = fights.voice_shot(MobVoices.HURT, "a wight", null, FightSounds.YOURS, 0, true)
	check(heavy != null and heavy.id == "mob.undead.hurt" and heavy.gain_db > shot.gain_db and heavy.pitch < 1.0 and heavy.rank > shot.rank,
		"a heavy blow makes the hurt cry louder, lower and more important while no heavy take exists")
	var kind_shots := ShotVoices.new(engine, SoundCatalogue.new({
		"wolf.hurt": {"files": ["a.ogg"]},
		"beast.hurt.heavy": {"files": ["b.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.hurt.beast.wolf sound=wolf.hurt\n#reaction mob.hurt.beast.heavy sound=beast.hurt.heavy")))
	engine.add_child(kind_shots)
	kind_shots.set_process(false)
	var kind_fights := FightSounds.new(kind_shots)
	kind_fights.clock = func() -> float: return 50.0
	kind_fights.mobs = made()
	var wolf_plain: ShotVoices.Shot = kind_fights.voice_shot(MobVoices.HURT, "a grey wolf", null, FightSounds.YOURS, 0, false)
	var wolf_kind_heavy: ShotVoices.Shot = kind_fights.voice_shot(MobVoices.HURT, "a grey wolf", null, FightSounds.YOURS, 0, true)
	check(wolf_plain != null and wolf_plain.id == "wolf.hurt" and wolf_kind_heavy != null and wolf_kind_heavy.id == "beast.hurt.heavy"
		and is_equal_approx(wolf_kind_heavy.gain_db, wolf_plain.gain_db) and is_equal_approx(wolf_kind_heavy.pitch, 1.0)
		and wolf_kind_heavy.rank == wolf_plain.rank,
		"a voiced mob hits a kind-level heavy row without adding the fallback heavy boost")
	var no_heavy_shots := ShotVoices.new(engine, SoundCatalogue.new({
		"wolf.hurt": {"files": ["a.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction mob.hurt.beast.wolf sound=wolf.hurt")))
	engine.add_child(no_heavy_shots)
	no_heavy_shots.set_process(false)
	var no_heavy_fights := FightSounds.new(no_heavy_shots)
	no_heavy_fights.clock = func() -> float: return 50.0
	no_heavy_fights.mobs = made()
	var wolf_boosted: ShotVoices.Shot = no_heavy_fights.voice_shot(MobVoices.HURT, "a grey wolf", null, FightSounds.YOURS, 0, true)
	check(wolf_boosted != null and wolf_boosted.id == "wolf.hurt" and wolf_boosted.gain_db > wolf_plain.gain_db
		and wolf_boosted.pitch < 1.0 and wolf_boosted.rank > wolf_plain.rank,
		"without any heavy row, a voiced mob falls back to its hurt cry with the heavy boost")
	kind_fights.free()
	no_heavy_fights.free()
	fights.free()
	engine.queue_free()
