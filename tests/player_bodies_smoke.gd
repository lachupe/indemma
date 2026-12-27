# tier: fast
extends "res://tests/occupant_bodies_smoke.gd"

const STORE: String = "user://play/players_smoke.json"

func run() -> void:
	DirAccess.remove_absolute(ScriptRun.players(STORE))
	stage()
	keep_store()
	add(1, "Kwarin", "Kwarin the Broadbeam, wielding a woodsman's axe, is standing here.")
	add(2, "Dego", "Dego the Hobbit Archer (B) is resting here.")
	add(3, "Uldin", "Uldin the Dwarf Slayer is standing here.")
	add(4, "Ennor", "Ennor the Stubborn is standing here.")
	add(5, "*a Dwarf*", "*a Dwarf* is standing here.")
	add(6, "*Jarvik the Orc*", "*Jarvik the Orc* is standing here.")
	await bodied()
	drawn_as(1, "dwarf", "a house in the room line")
	drawn_as(2, "hobbit", "a race and a class in the room line")
	drawn_as(3, "", "a title that only mentions a race")
	drawn_as(4, "", "a player of no known race")
	drawn_as(5, "dwarf", "a player seen only as a race")
	drawn_as(6, "orc", "an enemy's name with its race")
	var kwarin: String = body_path(occupants.views[1])
	var enemy: String = body_path(occupants.views[6])
	var unknown: String = body_path(occupants.views[4])
	hear("Bob narrates 'Ennor is a male Orc.'\nBob thinks Ennor is an Orc.\n")
	drawn_as(4, "", "chat about a player")
	check(body_path(occupants.views[4]) == unknown, "chat leaves the body")
	hear("Ennor is a male Firebeard.\n")
	await bodied()
	drawn_as(4, "dwarf", "a whois answer")
	hear("      Uldin the Troll Brute\nLummó Asgar is a level forty-two Dwarven Ranger.\n  <WC> Adûnaic the Half-elf Adventurer\n\u001b[1mTekkûn\u001b[0m the Man Warden is in an excellent condition.\n")
	await bodied()
	drawn_as(3, "troll", "a who line")
	occupants.races.save_file()
	await strike()

	stage()
	keep_store()
	add(11, "Kwarin", "Kwarin is sleeping here.")
	add(12, "Jarvik", "Jarvik is standing here.")
	add(13, "Lummó", "Lummó is standing here.")
	add(14, "Adûnaic", "Adûnaic is standing here.")
	add(15, "Tekkûn", "Tekkûn is standing here.")
	await bodied()
	drawn_as(11, "dwarf", "a race remembered after a restart")
	check(body_path(occupants.views[11]) == kwarin, "one body for one player")
	drawn_as(12, "orc", "a remembered enemy without its asterisks")
	check(body_path(occupants.views[12]) == enemy, "the same body with and without asterisks")
	drawn_as(13, "dwarf", "a whois answer for a player not yet met")
	drawn_as(14, "half-elf", "a who line behind a clan tag")
	drawn_as(15, "man", "an examine answer")
	await strike()
	DirAccess.remove_absolute(ScriptRun.players(STORE))
	print("player bodies smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func keep_store() -> void:
	occupants.races.local_path = STORE
	occupants.races.load_file()

func add(id: int, name: String, desc: String) -> void:
	link.receive("Room.Chars.Add %s" % JSON.stringify(
		{"id": id, "name": name, "desc": desc, "type": "enemy" if name.begins_with("*") else "player",
		"flags": [], "labels": [], "position": "standing"}))

func hear(lines: String) -> void:
	var readers := SessionReaders.new()
	readers.races = occupants.races
	readers.feed_terminal(lines, false)
	readers.free()

func drawn_as(id: int, race: String, what: String) -> void:
	var drawn: String = str(RoomOccupantsBodies.appearance_for(occupants, chars.occupants[id]).get("archetype", ""))
	check(drawn == race, "%s: %s is drawn as '%s', got '%s'" % [what, chars.occupants[id].get("name"), race, drawn])
