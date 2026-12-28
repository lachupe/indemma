# tier: fast
extends "res://tests/test_support.gd"

var app: MapExplorer = null
var link: OfflineLink = null

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var looks := PlayerLooks.new()
	for item: Dictionary in looks.avatars.entries:
		var id: String = str(item["id"])
		var line: String = looks.greeting(id)
		check(looks.avatar_in(line) == id, "the greeting names its avatar: %s" % line)
		check(line.length() < 100 and "\n" not in line, "a short single line: %s" % line)
	check(looks.greeting("nobody").is_empty(), "no greeting for an unknown avatar")
	for damaged: String in ["at your service. [dwarf warrior male 99]", "at your service. [../../x]", "at your service. []",
			"[dwarf warrior male 01]", "at your service. [dwarf warrior male 01] and more", ""]:
		check(looks.avatar_in(damaged).is_empty(), "not a greeting: '%s'" % damaged)
	looks.free()
	await through_the_app()
	print("player looks smoke done")
	end_test(0)

func model_of(id: int) -> String:
	var controller: SessionController = app.session_controller
	return str(RoomOccupantsBodies.appearance_for(controller.occupants, controller.room_chars.occupants[id]).get("model", ""))

func portrait_of(id: int) -> String:
	var card: GroupFrames.CoreCard = app.hud.group.item_of(id)
	return card.portrait.avatar_id if card != null else "no card"

func says(speaker: String, words: String) -> void:
	link.feed([ProtocolFrames.comm_group(speaker, words)])

func through_the_app() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	var controller: SessionController = app.session_controller
	var looks: PlayerLooks = controller.occupants.looks
	check(controller.own_greeting().is_empty(), "nobody to greet without a group")
	link.feed([["Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 11, "name": "Kwarín", "type": "ally"},
		{"id": 12, "name": "Mirel", "type": "ally"}]]])
	link.feed([["Room.Chars.Add", {"id": 21, "name": "Kwarín", "desc": "Kwarín the Dwarf is standing here.", "type": "player",
		"flags": [], "labels": [], "position": "standing"}]])
	await settle(3)
	var before: String = model_of(21)
	var face: String = portrait_of(11)
	var elf: String = looks.greeting("elf--cleric--male--01")
	says("Kwarín", elf)
	await settle(3)
	check(model_of(21) == before and portrait_of(11) == face, "a dwarf who greets as an elf keeps the guess")
	says("Kwarín", "My pleasure! A dwarf at your service. [dwarf king 7]")
	await settle(3)
	check(model_of(21) == before and portrait_of(11) == face, "a damaged greeting changes nothing")
	var chosen: Dictionary = {}
	for item: Dictionary in looks.avatars.entries:
		if item["race"] == "dwarf" and item["body"] != before and ResourceLoader.exists(str(item["body"])):
			chosen = item
	says("Kwarín", looks.greeting(str(chosen["id"])))
	await settle(3)
	check(portrait_of(11) == str(chosen["id"]), "the portrait is the chosen one, got '%s'" % portrait_of(11))
	check(model_of(21) == str(chosen["body"]), "the body is the chosen one, got '%s'" % model_of(21))
	says("Mirel", elf)
	await settle(3)
	check(looks.avatar_of("Mirel") == "elf--cleric--male--01", "a player of no known race is taken at their word")
	says("you", elf)
	check(not looks.entries.has("you"), "the player's own greeting is not kept")
	var profile: Dictionary = {"name": "Tester", "race": "dwarf", "sex": "male", "avatar_id": "dwarf--warrior--male--01"}
	check(looks.avatar_in(looks.greeting(looks.avatars.avatar_for(profile))) == "dwarf--warrior--male--01", "the profile's avatar is greeted with")
	controller.group_window.open()
	await settle(2)
	var told := func() -> Array: return link.sent.filter(func(line: String) -> bool: return line.begins_with("gtell"))
	check(told.call().is_empty(), "nothing is told without a click: %s" % [link.sent])
	(controller.group_window.controls["introduce"] as Button).pressed.emit()
	check(told.call().size() == 1 and not looks.avatar_in(str(told.call()[0])).is_empty(), "one click tells the group once: %s" % [link.sent])
	app.queue_free()
	await settle(3)
