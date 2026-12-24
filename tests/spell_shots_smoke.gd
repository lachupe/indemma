# tier: fast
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
	moment_checks(engine, spells)
	for mode: String in ["full", "off"]:
		await spell_feed_checks(mode, "a burly orc", "you")
		await spell_feed_checks(mode, "you", "a burly orc")
		await spell_feed_checks(mode, "a burly orc", "a tall man")
		await spell_feed_checks(mode, "you", "you")
		await spell_feed_checks(mode, "a hidden mage", "you")
	print("spell shots smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func facts_of(group: String, voice: String, more: Dictionary = {}) -> Dictionary:
	var facts: Dictionary = {"positioned": true, "spell": "", "group": group, "class": "mage", "voice": voice, "strained": false,
		"level": 10, "serial": 1}
	facts.merge(more, true)
	return facts

func catalogue_checks(spells: SpellSounds) -> void:
	for group: String in Spells.GROUPS:
		var id: String = spells.sounds.heard_on(SpellSounds.group_event(facts_of(group, "plain")))
		check(id == "spell." + group and not spells.sounds.playable(id).is_empty(), "the group %s has its own sound: %s" % [group, id])
	check(spells.sounds.heard_on(SpellSounds.group_event(facts_of("other", "plain"))) .is_empty(), "a cue of no group has no sound of its own")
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
	check(spells.spell_id(facts_of("fire", "orc", {"spell": "fireball"})) == "spell.fireball", "an own sound beats the group's")
	check(spells.spell_id(facts_of("fire", "orc", {"spell": "flamestrike"})) == "spell.fire", "a spell with no row of its own has the group's")
	check(spells.landing_id(facts_of("other", "plain", {"spell": "mystery"})) == spells.sounds.heard_on(SpellSounds.LAND), "a spell with no sound at all lands with the generic strike")
	check(spells.landing_id(facts_of("fire", "plain")).is_empty(), "no spell, no landing")

func ids(made: Array[ShotVoices.Shot]) -> PackedStringArray:
	var out := PackedStringArray()
	for shot: ShotVoices.Shot in made:
		out.append(shot.id)
	return out

func sounding(engine: SoundEngine, id: String) -> bool:
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null and voice.shot.id == id and voice.ends_at > engine.shots.clock + ShotVoices.FADE:
			return true
	return false

func moment_checks(engine: SoundEngine, spells: SpellSounds) -> void:
	var at := Vector3(4.0, 1.0, 0.0)
	var theirs: Dictionary = facts_of("fire", "orc", {"spell": "fireball", "serial": 7, "carried": true, "caster_is_player": false, "target_is_player": true})
	var gather: Array[ShotVoices.Shot] = spells.moment_shots("gather", at, theirs)
	check(ids(gather) == PackedStringArray(["cast.orc"]) and gather[0].place.placed and gather[0].place.at == at,
		"another's gather murmurs at the caster: %s" % [ids(gather)])
	check(gather[0].gain_db == SpellSounds.OTHERS_DB, "quieter than your own")
	var own: Array[ShotVoices.Shot] = spells.moment_shots("gather", at, facts_of("fire", "west", {"caster_is_player": true}))
	check(ids(own) == PackedStringArray(["cast.west"]) and not own[0].place.placed and own[0].gain_db == 0.0, "your own has no place")
	var strained: Array[ShotVoices.Shot] = spells.moment_shots("gather", at, facts_of("fire", "orc", {"caster_is_player": true, "strained": true}))
	check(strained[0].pitch < 1.0, "a strained cast is lower")
	check(spells.moment_shots("release", at, theirs).is_empty() and spells.moment_shots("ended", at, theirs).is_empty()
		and spells.moment_shots("kill", at, theirs).is_empty(), "a carried spell's release, kill and ended have no sound")
	spells.on_sounded(&"cast/gather", &"gather", null, at, theirs)
	check(sounding(engine, "cast.orc"), "the murmur sounds while the cast gathers")
	spells.on_sounded(&"cast/release", &"release", null, at, theirs)
	check(not sounding(engine, "cast.orc"), "and ends at the release")
	engine.shots.stop_all()
	spells.on_sounded(&"spell", &"carrier", null, at, theirs)
	check(engine.shots.sounding() == 0, "the carrier is silent")
	var landed: Array[ShotVoices.Shot] = spells.moment_shots("impact", Vector3.ZERO, theirs)
	check(ids(landed) == PackedStringArray(["spell.fireball"]), "a carried spell lands with one sound, its own: %s" % [ids(landed)])
	check(not landed[0].place.placed, "on you it has no place")
	var instant: Dictionary = facts_of("mend", "west", {"spell": "cure light", "serial": 9, "lands_here": true})
	check(ids(spells.moment_shots("release", at, instant)) == PackedStringArray(["spell.cure_light"]), "an instant spell lands at the release")
	var affect: Array[ShotVoices.Shot] = spells.moment_shots("impact", at, facts_of("mend", "west", {"spell": "cure light", "serial": 9}))
	check(ids(affect) == PackedStringArray(["spell.cure_light"]) and affect[0].place.placed, "a spell with no carrier sounds its own where it lands: %s" % [ids(affect)])
	var heal: Array[ShotVoices.Shot] = spells.moment_shots("impact", at, facts_of("mend", "west", {"target_is_player": true}))
	check(ids(heal) == PackedStringArray(["spell.mend"]) and not heal[0].place.placed, "a heal on you stays centred")
	spells.forget()
	check(spells.murmurs.is_empty(), "leaving forgets the casts")
	engine.queue_free()

func spell_feed_checks(mode: String, from: String, to: String) -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	director.fx.set_mode(mode)
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	var shots := ShotVoices.new(engine)
	engine.add_child(shots)
	shots.set_process(false)
	var spells := SpellSounds.new(shots)
	engine.add_child(spells)
	spells.bind(director.fx)
	var caster: EntityView = director.figure(from)
	var target: EntityView = director.figure(to)
	var own: bool = from == "you"
	var received: bool = to == "you"
	var label: String = "%s to %s (%s)" % [from, to, mode]
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": from, "target": to, "detail": "fireball"})
	check(shots.sounding() == 0, label + " the flight is silent")
	await impact(director)
	var hit: ShotVoices.Voice = voice_for(shots, "spell.fireball")
	check(hit != null and hit.shot.gain_db == (0.0 if own or received else -6.0), label + " impact gain")
	check(centred(hit) if received else at_figure(hit, target), label + " impact follows target")
	check(shots.sounding() == 1, label + " one sound for the landing")
	engine.queue_free()
	await end_fight(room)

func voice_for(shots: ShotVoices, id: String) -> ShotVoices.Voice:
	for voice: ShotVoices.Voice in shots.voices():
		if voice.playing == id and voice.started:
			return voice
	return null

func centred(voice: ShotVoices.Voice) -> bool:
	return voice != null and voice.flat != null and voice.flat.bus == SoundMix.WORLD

func at_figure(voice: ShotVoices.Voice, view: EntityView) -> bool:
	return voice != null and voice.spot != null and voice.spot.bus == SoundMix.WORLD and view != null \
		and voice.shot.place.at.is_equal_approx(FxShow.chest_of(view))
