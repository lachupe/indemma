# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("skill-sounds-smoke.cfg")

func run() -> void:
	event_checks()
	shipped_checks()
	shot_checks()
	end_test(0)

func event_checks() -> void:
	check(SkillSounds.rescue_event("") == SkillSounds.RESCUE, "a rescue done sounds")
	check(SkillSounds.rescue_event("failed").is_empty() and SkillSounds.rescue_event("refused").is_empty(), "one failed or refused does not")
	check(SkillSounds.flee_event("attempt") == SkillSounds.FLEE and SkillSounds.flee_event("fled").is_empty(), "a flee sounds as it is tried")
	check(SkillSounds.use_event("started", "hide") == "skill.use.hide", "a skill started sounds by its name")
	check(SkillSounds.use_event("done", "hide").is_empty() and SkillSounds.use_event("broken", "hide").is_empty()
		and SkillSounds.use_event("started", "").is_empty(), "its end, its break and a nameless one are silent")

func shipped_checks() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	for event: String in [SkillSounds.BASH, SkillSounds.BASH_DODGED, SkillSounds.BACKSTAB, SkillSounds.RESCUE, SkillSounds.FLEE,
			SkillSounds.SHOOT + ".aim", SkillSounds.SHOOT + ".nock", SkillSounds.SHOOT + ".load", SkillSounds.USE + ".anything"]:
		check(not sounds.playable(sounds.heard_on(event)).is_empty(), "%s has a sound with a file" % event)
	check(sounds.heard_on(SkillSounds.BASH_DODGED) != sounds.heard_on(SkillSounds.BASH), "a dodged bash is not a bash landing")
	check(sounds.heard_on(SkillSounds.SHOOT + ".load") != sounds.heard_on(SkillSounds.SHOOT + ".aim"), "loading is not aiming")
	for skill: String in ["hide", "track"]:
		var event: String = SkillSounds.use_event("started", skill)
		check(sounds.heard_on(event) != sounds.heard_on(SkillSounds.USE) and not sounds.playable(sounds.heard_on(event)).is_empty(),
			"%s has its own sound, not the plain rustle" % skill)
	check(FightSounds.blow_event(FightSounds.HIT, "kicks") == "blow.hit.natural.kick", "a blow's event carries its class and its verb")
	check(FightSounds.blow_event(FightSounds.HIT, "glows") == FightSounds.HIT,
		"a verb of no class is the plain blow")
	var kick: String = sounds.heard_on(FightSounds.blow_event(FightSounds.HIT, "kicks"))
	check(kick != sounds.heard_on(FightSounds.blow_event(FightSounds.HIT, "bites")) and kick != sounds.heard_on(FightSounds.blow_event(FightSounds.HIT, "pounds")),
		"a kick lands as its own thud, neither a bite nor a pound")
	check(kick == "fight.kick" and not sounds.playable(kick).is_empty(), "a kick has a sound with a file: %s" % kick)
	check(sounds.heard_on(FightSounds.blow_event(FightSounds.SWING, "shoots")) == sounds.heard_on(FightSounds.SWING + ".missile"),
		"a missile's swing keeps the bow's release")

func shot_checks() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var skills := SkillSounds.new(engine.shots)
	var own: ShotVoices.Shot = skills.skill_shot(SkillSounds.BASH, "you", null, 9)
	check(own != null and not own.place.placed and is_zero_approx(own.gain_db), "the player's own skill sounds whole, with no place, however busy")
	var other: ShotVoices.Shot = skills.skill_shot(SkillSounds.BASH, "a burly orc", null, 0)
	check(other != null and is_equal_approx(other.gain_db, SkillSounds.OTHERS_DB) and other.rank < own.rank,
		"another's is quieter and ranks lower")
	check(skills.skill_shot(SkillSounds.BASH, "a burly orc", null, SkillSounds.BUSY + 1) == null, "and is dropped in a busy fight")
	check(skills.skill_shot("", "you", null, 0) == null and skills.skill_shot("nothing.known", "you", null, 0) == null,
		"no event, no sound")
	check(skills.told_event("step", "corrupt", "lightning") == "skill.use.corrupt.lightning", "a stage with a row of its own sounds")
	check(skills.told_event("step", "corrupt", "contest").is_empty() and skills.told_event("done", "hide", "").is_empty(),
		"a stage or an end with no row is silent")
	skills.free()
	engine.queue_free()
