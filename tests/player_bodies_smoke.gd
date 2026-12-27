# tier: fast
extends "res://tests/occupant_bodies_smoke.gd"

var STORE: String = "user://play/players_smoke_%d.json" % OS.get_process_id()

const PROMPT: String = "o HP:Fine>"

var intel: SkillIntelState = null
var capture: ExamineCapture = null
var quiet: QuietRead = null
var app: MapExplorer = null

func run() -> void:
	DirAccess.remove_absolute(ScriptRun.players(STORE))
	stage()
	keep_store()
	every_subrace()
	add(1, "Kwarín", "Kwarín the Broadbeam, wielding a woodsman's axe, is standing here.")
	add(2, "Dego", "Dego the Hobbit (B) is resting here.")
	add(3, "Uldin", "Uldin the Dwarf Slayer is standing here.")
	add(4, "Ennor", "Ennor the Stubborn is standing here.")
	add(5, "*a Dwarf*", "*a Dwarf* is standing here.")
	add(6, "*Jarvik the Orc*", "*Jarvik the Orc* is standing here.")
	add(7, "Cthar", "Cthar the Hill Troll is standing here.")
	add(8, "Grish", "Grish the Orc Hunter is standing here.")
	add(9, "Arvel", "Arvel the Man in Black is standing here.")
	add(10, "Mirel", "Mirel the Elf is standing here.")
	add(20, "Sela", "Sela the Elf is standing here.")
	add(21, "Bimbarin", "Bimbarin the Dwarf Adventurer is standing here.")
	add(22, "Beolin", "Beolin the Man Warden is standing here.")
	add(23, "Marlo", "Marlo the Eriadorian Hunter is standing here.")
	await bodied()
	drawn_as(1, "dwarf", "a house in the room line")
	drawn_as(2, "hobbit", "a race in the room line")
	drawn_as(3, "", "a title that only mentions a race")
	drawn_as(4, "", "a player of no known race")
	drawn_as(5, "dwarf", "a player seen only as a race")
	drawn_as(6, "orc", "an enemy's name with its race")
	drawn_as(7, "troll", "a troll subrace")
	drawn_as(8, "", "a title of a hunter")
	drawn_as(9, "", "a title that begins with a race word")
	drawn_as(10, "elf", "a race as a title")
	drawn_as(21, "dwarf", "a default title")
	drawn_as(22, "man", "another default title")
	drawn_as(23, "", "a word that is no default title")
	var kwarin: String = body_path(occupants.views[1])
	var enemy: String = body_path(occupants.views[6])
	var unknown: String = body_path(occupants.views[4])
	intel.feed_terminal("Ennor is a level one Orc Warrior.\n", false)
	intel.feed_terminal(PROMPT, true)
	drawn_as(4, "", "a line that answers no whois")
	check(body_path(occupants.views[4]) == unknown, "and leaves the body")
	asked("whois ennor", "Ennor the Stubborn is a level forty-two Firebeard Warrior.\n")
	asked("whois bimbarin", "Bimbarin the Dwarf Adventurer is a level thirty Elf Mage.\n")
	asked("whois mirel", "Mirel the Elf is a level thirty Dwarf Warrior.\n")
	asked("whois trix", "Trix the Wabbit is a level forty-eight Mountain Troll Warrior [Retired].\nBob is a level one Elf Mage.\n")
	asked("who", "      Uldin the Troll\n <WC> Adûnaic the Half-elf\n      Mirel the Elf\n")
	await bodied()
	drawn_as(4, "dwarf", "a whois answer")
	drawn_as(21, "elf", "whois over a default title that still shows")
	drawn_as(3, "troll", "a who line")
	drawn_as(10, "dwarf", "whois over the title that still shows")
	examined("tekkûn", "Tekkûn the Man is in an excellent condition.")
	examined("mirel", "Mirel the Elf is in an excellent condition.")
	examined("sela", "Sela the Man is in an excellent condition.")
	quiet.ended.emit({"status": "done", "text": "examine lummó", "lines": ["Lummó the Dwarf is in a fine condition."]})
	await bodied()
	drawn_as(10, "dwarf", "whois over a later examine and title")
	drawn_as(20, "man", "examine over the title that still shows")
	occupants.races.save_file()
	await strike()
	drop_readers()

	stage()
	keep_store()
	add(11, "Kwarín", "Kwarín is sleeping here.")
	add(12, "Jarvik", "Jarvik is standing here.")
	add(13, "Lummó", "Lummó is standing here.")
	add(14, "Adûnaic", "Adûnaic is standing here.")
	add(15, "Tekkûn", "Tekkûn is standing here.")
	add(16, "Trix", "Trix is standing here.")
	add(17, "Mirel", "Mirel the Elf is standing here.")
	await bodied()
	drawn_as(11, "dwarf", "a race remembered after a restart")
	check(body_path(occupants.views[11]) == kwarin, "one body for one player")
	drawn_as(12, "orc", "a remembered enemy without its asterisks")
	check(body_path(occupants.views[12]) == enemy, "the same body with and without asterisks")
	drawn_as(13, "dwarf", "a quiet examine of a player not yet met")
	drawn_as(14, "half-elf", "a who line behind a clan tag")
	drawn_as(15, "man", "an examine answer")
	drawn_as(16, "troll", "a whois answer with a retired subrace")
	drawn_as(17, "dwarf", "whois over a title after a restart")
	await strike()
	drop_readers()
	DirAccess.remove_absolute(ScriptRun.players(STORE))
	await through_the_app()
	print("player bodies smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func through_the_app() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var offline := OfflineLink.new()
	app.link.free()
	app.link = offline
	root.add_child(app)
	await settle(5)
	offline.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	live_add(offline, 1, "Kwarín", "Kwarín the Broadbeam, wielding a woodsman's axe, is standing here.")
	live_add(offline, 2, "Uldin", "Uldin is standing here.")
	await settle(2)
	app_drawn_as(1, "dwarf", "the room line of a player")
	app_drawn_as(2, "", "a player before the who list")
	app.session_controller.sink.send("who")
	offline.feed([ProtocolFrames.terminal_output("Allies\r\n-------\r\n      Uldin the Dwarf Adventurer\r\n\r\n1 ally on.\r\n")])
	offline.feed([ProtocolFrames.terminal_output("o HP:Fine>", "mud", true)])
	await settle(2)
	app_drawn_as(2, "dwarf", "a who reply")
	app.queue_free()
	await settle(3)

func live_add(offline: OfflineLink, id: int, name: String, desc: String) -> void:
	offline.feed([["Room.Chars.Add", {"id": id, "name": name, "desc": desc, "type": "player", "flags": [], "labels": [],
		"position": "standing"}]])

func app_drawn_as(id: int, race: String, what: String) -> void:
	var controller: SessionController = app.session_controller
	var mob: Dictionary = controller.room_chars.occupants.get(id, {})
	var drawn: String = str(RoomOccupantsBodies.appearance_for(controller.occupants, mob).get("archetype", ""))
	check(not mob.is_empty() and drawn == race, "in the app, %s: drawn as '%s', got '%s'" % [what, race, drawn])

func every_subrace() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races.json"))
	for race: Dictionary in table["races"]:
		var words: Array = race["mume"].duplicate()
		for subrace: Dictionary in race["subraces"]:
			words.append(subrace["mume"])
		for word: String in words:
			var expected: String = "man" if word == "Man" else str(race["id"])
			var got: String = occupants.catalogue.race_titled(word)
			check(got == expected, "the title '%s' is a %s, got '%s'" % [word, expected, got])
			for level: String in occupants.catalogue.title_level_words:
				var titled: String = occupants.catalogue.race_titled("%s %s" % [word, level])
				check(titled == expected, "the title '%s %s' is a %s, got '%s'" % [word, level, expected, titled])
	check(occupants.catalogue.title_level_words.size() > 0, "the level words are loaded")

func asked(command: String, reply: String) -> void:
	intel.note_command(command)
	intel.feed_terminal(reply, false)
	intel.feed_terminal(PROMPT, true)

func examined(word: String, line: String) -> void:
	capture.command_sent("examine " + word)
	capture.output_received(line + "\n", "mud", false)
	capture.output_received(PROMPT, "mud", true)

func drop_readers() -> void:
	intel.free()
	quiet.free()

func keep_store() -> void:
	occupants.races.local_path = STORE
	occupants.races.load_file()
	intel = SkillIntelState.new()
	capture = ExamineCapture.new()
	capture.add_resolver(func(command: String) -> Dictionary: return {"kind": "player", "key": command})
	quiet = QuietRead.new()
	occupants.races.listen(intel, capture, quiet)

func add(id: int, name: String, desc: String) -> void:
	link.receive("Room.Chars.Add %s" % JSON.stringify(
		{"id": id, "name": name, "desc": desc, "type": "enemy" if name.begins_with("*") else "player",
		"flags": [], "labels": [], "position": "standing"}))

func drawn_as(id: int, race: String, what: String) -> void:
	var drawn: String = str(RoomOccupantsBodies.appearance_for(occupants, chars.occupants[id]).get("archetype", ""))
	check(drawn == race, "%s: %s is drawn as '%s', got '%s'" % [what, chars.occupants[id].get("name"), race, drawn])
