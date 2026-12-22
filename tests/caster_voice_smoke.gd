# tier: fast
extends "res://tests/combat_smoke.gd"

func run() -> void:
	rule_checks()
	await figure_checks()
	print("caster voice smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func rule_checks() -> void:
	var plain: String = CasterVoice.PLAIN
	check(CasterVoice.fallback() == plain and plain in CasterVoice.voices(), "plain is the default voice")
	check(CasterVoice.of_race("orc", "shadow") == "orc", "an orc gives orc")
	check(CasterVoice.of_race("elf", "free") == "elven" and CasterVoice.of_race("half-elf", "free") == "elven", "an elf gives elven")
	check(CasterVoice.of_race("undead", "neutral") == "fell", "the undead give fell")
	check(CasterVoice.of_race("man", "shadow") == "black" and CasterVoice.of_race("dwarf", "free") == "west",
		"a man of the shadow is black, a dwarf of the free side west")
	check(CasterVoice.of_race("man", "") == plain, "a man of no side is plain")
	check(CasterVoice.of_race("bird", "neutral") == plain and CasterVoice.of_race("", "") == plain, "an unknown gives plain")
	check(CasterVoice.new().of_name("*Kråka the Orc*") == "orc", "a race word after the name: orc")
	check(CasterVoice.new().of_name("*an Elf*") == "elven", "an enemy elf by race: elven")
	check(CasterVoice.new().of_name("*a Black Númenórean*") == "black", "a Black Númenórean: black")
	check(CasterVoice.new().of_name("a hidden mage").is_empty() and CasterVoice.new().of_name("").is_empty(), "no race word, no voice by name")
	check(CasterVoice.of_kind(CasterVoice.ENEMY, "free") == "black" and CasterVoice.of_kind(CasterVoice.ALLY, "free") == "west",
		"an enemy of the free side is black, an ally west")
	check(CasterVoice.of_kind(CasterVoice.ENEMY, "shadow") == "west" and CasterVoice.of_kind("neutral", "free") == plain,
		"an enemy of the shadow is west; a neutral player plain")
	for voice: String in [CasterVoice.of_race("orc", ""), CasterVoice.of_side("free"), CasterVoice.of_side("neutral")]:
		check(voice in CasterVoice.voices(), "every answer is a voice: %s" % voice)

func figure_checks() -> void:
	var room: Dictionary = await fight_room(["an orc", "an elf", "a strange thing", "Grishnakh"])
	var director: CombatDirector = room["director"]
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var vitals: CharVitals = room["vitals"]
	var feed: CombatFeed = room["feed"]
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	check(db.load_file(), "the mob database is read")
	occupants.database = db
	chars.occupants[13]["type"] = RoomChars.TYPE_ENEMY
	var voices: CasterVoice = director.voices
	vitals.status = {"race": "Elf"}
	check(voices.of(occupants.views[10], "an orc") == "orc", "an orc mob sounds orc")
	check(voices.of(occupants.views[11], "an elf") == "elven", "an elf mob sounds elven")
	check(voices.of(occupants.views[12], "a strange thing") == CasterVoice.PLAIN, "an unknown mob sounds plain")
	check(voices.of(occupants.views[13], "Grishnakh") == "black", "an enemy of an elf, known only by type, sounds black")
	check(voices.of(occupants.views[13], "*Grishnakh the Orc*") == "orc", "a race word in the name wins over the type")
	check(voices.of(null, "a hidden mage") == CasterVoice.PLAIN, "a caster with no figure and no race word sounds plain")
	check(voices.of(null, "*an Elf*") == "elven", "a caster with no figure is known by the race word")
	check(voices.of(room["actor"], "you") == "elven", "the player sounds by their race")
	vitals.status = {"race": "Orc", "subrace": "Tarkhnarb Orc"}
	check(voices.of(room["actor"], "*an Elf*") == "orc", "the player's own race wins over any name")
	var heard: Array[Dictionary] = []
	director.fx.sounded.connect(func(cue: StringName, phase: StringName, _source: Node3D, _at: Vector3, facts: Dictionary) -> void:
		heard.append({"cue": String(cue), "phase": String(phase), "facts": facts}))
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("started", "an orc"))
	check(heard.size() >= 2 and heard[0]["facts"]["voice"] == "orc" and heard[-1]["facts"]["voice"] == "orc",
		"the player's and the orc's gathers carry the orc voice: %s" % [heard])
	director.forget()
	occupants.database = null
	db.queue_free()
	await end_fight(room)
