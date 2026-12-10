# tier: map
extends "res://tests/combat_smoke.gd"

var PATH: String = test_path("spell-shots-smoke.cfg")

func run() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var spells := SpellSounds.new(engine.shots)
	engine.add_child(spells)
	catalogue_checks(spells)
	event_checks(spells)
	size_checks()
	moment_checks(engine, spells)
	print("spell shots smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func facts_of(group: String, voice: String, more: Dictionary = {}) -> Dictionary:
	var facts: Dictionary = {"yours": false, "spell": "", "group": group, "class": "mage", "voice": voice, "strained": false,
		"level": 10, "serial": 1}
	facts.merge(more, true)
	return facts

func catalogue_checks(spells: SpellSounds) -> void:
	for group: String in Spells.GROUPS:
		var id: String = spells.sounds.heard_on(SpellSounds.group_event(facts_of(group, "plain")))
		check(id == "spell." + group and not spells.sounds.playable(id).is_empty(), "the group %s has its own sound: %s" % [group, id])
	check(spells.sounds.heard_on(SpellSounds.group_event(facts_of("other", "plain"))) == "spell.other", "a cue of no group has the last one")
	for voice: String in CasterVoice.voices():
		var id: String = spells.sounds.heard_on(SpellSounds.cast_event("gather", facts_of("fire", voice)))
		check(id == "cast." + voice and not spells.sounds.playable(id).is_empty(), "the voice %s murmurs in its own: %s" % [voice, id])
		check(not spells.sounds.heard_on(SpellSounds.cast_event("fizzle", facts_of("fire", voice))).is_empty()
			and not spells.sounds.heard_on(SpellSounds.cast_event("backfire", facts_of("fire", voice))).is_empty(),
			"a %s cast can break and backfire" % voice)

func event_checks(spells: SpellSounds) -> void:
	check(SpellSounds.word("Black Breath") == "black_breath", "a spell's name is its word")
	check(spells.spell_id(facts_of("bane", "black", {"spell": "black breath"})) == "spell.black_breath", "a named spell has its own sound")
	check(spells.spell_id(facts_of("bane", "black", {"spell": "poison"})) == "spell.bane", "any other its group's")
	check(spells.spell_id(facts_of("ward", "west", {"spell": "dispel evil"})) == "spell.dispel_evil", "dispel evil cries out")
	check(spells.spell_id(facts_of("fire", "orc", {"spell": "fireball"})) == "spell.fire", "a voice with no row of its own has the group's")

func size_checks() -> void:
	var small := ShotVoices.Shot.new()
	var plain := ShotVoices.Shot.new()
	var great := ShotVoices.Shot.new()
	SpellSounds.sized(small, 3)
	SpellSounds.sized(plain, 10)
	SpellSounds.sized(great, 20)
	check(small.gain_db < 0.0 and small.pitch > 1.0, "a low spell is smaller and higher")
	check(plain.gain_db == 0.0 and plain.pitch == 1.0, "a middle one as recorded")
	check(great.pitch < 1.0, "a great one lower")

func ids(made: Array[ShotVoices.Shot]) -> PackedStringArray:
	var out := PackedStringArray()
	for shot: ShotVoices.Shot in made:
		out.append(shot.id)
	return out

func sounding(engine: SoundEngine, id: String) -> bool:
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null and voice.shot.id == id and voice.left > ShotVoices.FADE:
			return true
	return false

func moment_checks(engine: SoundEngine, spells: SpellSounds) -> void:
	var caster := EntityView.new()
	var you := EntityView.new()
	root.add_child(caster)
	root.add_child(you)
	spells.actor = func() -> EntityView: return you
	var at := Vector3(4.0, 1.0, 0.0)
	var theirs: Dictionary = facts_of("fire", "orc", {"spell": "fireball", "serial": 7})
	var gather: Array[ShotVoices.Shot] = spells.moment_shots("gather", caster, at, theirs)
	check(ids(gather) == PackedStringArray(["cast.orc"]) and gather[0].place.placed and gather[0].place.at == at,
		"another's gather murmurs at the caster: %s" % [ids(gather)])
	check(gather[0].gain_db == SpellSounds.OTHERS_DB, "quieter than your own")
	var own: Array[ShotVoices.Shot] = spells.moment_shots("gather", you, at, facts_of("fire", "west", {"yours": true}))
	check(ids(own) == PackedStringArray(["cast.west"]) and not own[0].place.placed and own[0].gain_db == 0.0, "your own has no place")
	var strained: Array[ShotVoices.Shot] = spells.moment_shots("gather", you, at, facts_of("fire", "orc", {"yours": true, "strained": true}))
	check(strained[0].pitch < 1.0, "a strained cast is lower")
	check(spells.moment_shots("release", caster, at, theirs).is_empty() and spells.moment_shots("ended", caster, at, theirs).is_empty()
		and spells.moment_shots("kill", caster, at, theirs).is_empty(), "release, kill and ended have no sound of their own")
	spells.on_sounded(&"cast/gather", &"gather", caster, at, theirs)
	check(sounding(engine, "cast.orc"), "the murmur sounds while the cast gathers")
	spells.on_sounded(&"cast/release", &"release", caster, at, theirs)
	check(not sounding(engine, "cast.orc"), "and ends at the release")
	engine.shots.stop_all()
	spells.on_sounded(&"spell", &"carrier", caster, at, theirs)
	check(sounding(engine, "spell.fire"), "the carrier sounds the spell's group at the caster")
	var landed: Array[ShotVoices.Shot] = spells.moment_shots("impact", you, Vector3.ZERO, theirs)
	check(ids(landed) == PackedStringArray(["spell.land.struck", "spell.land.received"]),
		"a carried spell lands with the strike, and on you with the thump: %s" % [ids(landed)])
	check(not landed[0].place.placed and not landed[1].place.placed, "on you neither has a place")
	var affect: Array[ShotVoices.Shot] = spells.moment_shots("impact", caster, at, facts_of("mend", "west", {"spell": "cure light", "serial": 9}))
	check(ids(affect) == PackedStringArray(["spell.mend"]) and affect[0].place.placed, "a spell with no carrier sounds its group where it lands: %s" % [ids(affect)])
	spells.forget()
	check(spells.murmurs.is_empty() and spells.carried.is_empty(), "leaving forgets the casts")
	caster.queue_free()
	you.queue_free()
	engine.queue_free()
