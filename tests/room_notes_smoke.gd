# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func shown(info: InfoBar) -> Array[bool]:
	return [info.notes_lines.drawn.visible, info.notes_lines.missing.visible, info.notes_lines.read.visible]

func run() -> void:
	var map := MapCatalogue.new()
	map.bake_folder = BakeFolder.folder()
	var shipped: Variant = JsonFile.read(MapBake.in_map(map, RoomNotes.FILE))
	check(shipped is Dictionary and not ((shipped as Dictionary).get("rooms", {}) as Dictionary).is_empty(), "the shipped notes file loads")
	var key: String = str(((shipped as Dictionary)["rooms"] as Dictionary).keys()[0])
	check(not RoomNotes.of(map, key).is_empty() and RoomNotes.of(map, "mume:none").is_empty(), "a shipped room has notes, an unknown key none")

	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(4)
	var info: InfoBar = app.hud.info
	var notes: Dictionary = {"d": ["banner east (black dragon: generic)", "ash ground+ash fall"], "m": ["smoke thick west"]}
	info.show_room("Blackened Trail near a Camp", "Words.", "115249", "")
	info.show_exits([{"direction": "east"}], notes)
	check(info.room_props_box.text == "Room props info" and not info.room_props_box.button_pressed and shown(info) == [false, false, false],
		"Room props info is off as shipped and the card has no such line: %s" % [shown(info)])
	info.set_developer(true)
	check(shown(info) == [false, false, false], "the developer options alone show none: %s" % [shown(info)])
	info.set_developer(false)
	var told: Array[bool] = []
	info.room_props_toggled.connect(func(on: bool) -> void: told.append(on))
	info.room_props_box.button_pressed = true
	check(told == [true] and info.notes_lines.drawn.visible and info.notes_lines.missing.visible
		and info.notes_lines.drawn.get_parsed_text() == "Drawn: banner east (black dragon: generic) · ash ground+ash fall"
		and info.notes_lines.missing.get_parsed_text() == "Missing: smoke thick west",
		"ticked, both lines show: %s %s" % [told, info.notes_lines.drawn.get_parsed_text()])
	check(TypedRead.flag(app.settings.saved(Settings.CHARACTER, {}), "room_props_info", false), "and the character keeps it")
	var many: Dictionary = {"d": ["a", "b", "c", "d", "e", "f"], "r": ["toys sold"]}
	info.show_exits([{"direction": "east"}], many)
	check(info.notes_lines.drawn.get_parsed_text() == "Drawn: a · b · c · d · +2 more" and info.notes_lines.read.get_parsed_text() == "Read, not drawn: toys sold",
		"the card shows the first few of a long line, then +N more; the read line shows: %s" % info.notes_lines.drawn.get_parsed_text())
	check(shown(info) == [true, false, true], "a line with nothing in it is hidden: %s" % [shown(info)])
	var rows: Array = RoomNotesLines.section(many)["rows"]
	check(str((rows[0] as Dictionary)["value"]) == "a · b · c · d · e · f", "the dossier section lists every item")
	info.show_room("Another room", "Words.", "2", "")
	info.show_exits([])
	check(shown(info) == [false, false, false], "the next room starts with none")
	app.settings.restore_one(&"room_props_info", {})
	info.show_exits([{"direction": "east"}], notes)
	check(not info.room_props_box.button_pressed and shown(info) == [false, false, false], "a character who kept nothing has it off")
	app.settings.restore_one(&"room_props_info", {"room_props_info": true})
	check(info.room_props_box.button_pressed and info.notes_lines.drawn.visible, "and one who kept it on has it on")
	if not failed:
		print("PASS: the card's Drawn and Missing lines follow Room props info")
	end_test(1 if failed else 0)
