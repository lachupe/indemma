# tier: fast
extends "res://tests/test_support.gd"

const SHIPPED: Array[String] = ["res://data/config/system/keys.txt", "res://data/config/docs/CONVERT.txt", "res://data/config/docs/MANUAL.txt"]
const TEMPLATES: String = "res://data/config/templates"
const EARLIER: Array[String] = ["map", "inventory", "sheet", "skills", "news", "reader", "comms", "intel", "keys", "keymap", "settings", "group", "grid", "line"]

var failed: bool = false
var app: MapExplorer = null
var windows: WindowRegistry = null
var notes: Array[String] = []
var refusals: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	registry_checks()
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(4)
	windows = app.hud.menu.windows
	app.commands.engine.said.connect(take)
	lazy_checks()
	log_off_refused()
	link.attached = true
	link.set_state("connected")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	app.profiles = ProfileStore.new("user://window_registry_smoke_nowhere", false)
	await settle(2)
	await walk()
	await key_checks()
	await switch_checks()
	word_checks()
	refusal_checks()
	completion_checks()
	shipped_checks()
	app.commands.engine.said.disconnect(take)
	windows = null
	app.queue_free()
	app = null
	await settle(3)
	end_test(1 if failed else 0)

func take(text: String, bad: bool) -> void:
	if bad:
		refusals.append(text)
	else:
		notes.append(text)

func typed(line: String) -> void:
	notes.clear()
	refusals.clear()
	app.commands.run_typed(line)

func open_names() -> PackedStringArray:
	var found: PackedStringArray = []
	for name: String in windows.names():
		if windows.is_open(name):
			found.append(name)
	return found

func registry_checks() -> void:
	var registry := WindowRegistry.new()
	var state: Dictionary[String, bool] = {"open": false, "allowed": false, "stuck": false}
	var told: Array[int] = [0]
	registry.changed.connect(func() -> void: told[0] += 1)
	registry.add("lamp", "Lamp", func() -> void: state["open"] = not state["stuck"], func() -> void: state["open"] = false,
		func() -> bool: return state["open"]).when(func() -> bool: return state["allowed"], "no oil")
	registry.add_word("spark", "a spark", func() -> void: told[0] += 10)
	check(told[0] == 2, "each registration is told once: %d" % told[0])
	check(registry.run("lamp") == "no oil" and not registry.is_open("lamp"), "a window that may not open says why")
	check(registry.run("lamp off").is_empty(), "closing a closed window is no fault")
	state["allowed"] = true
	check(registry.run("LAMP on").is_empty() and registry.is_open("lamp"), "it opens where it may, in any case of letters")
	check(registry.run("lamp on").is_empty() and registry.is_open("lamp"), "on leaves an open one open")
	state["allowed"] = false
	check(registry.run("lamp").is_empty() and not registry.is_open("lamp"), "an open one closes even where it may not open")
	state["allowed"] = true
	state["stuck"] = true
	check(not registry.run("lamp on").is_empty(), "one that stays closed is a refusal")
	check(registry.run("spark").is_empty() and told[0] == 12, "a word runs its action")
	check(not registry.run("spark on").is_empty() and told[0] == 12, "and takes no on or off")
	check(not registry.has("spark") and registry.names() == PackedStringArray(["lamp"]), "a word is no window")

func lazy_checks() -> void:
	var dialogs: TextDialogs = null
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature as TextDialogs
	check(dialogs != null, "the text dialogs are there")
	if dialogs == null:
		return
	typed("#window")
	windows.help_text()
	windows.completion("#window ")
	check(open_names().is_empty(), "no window is open at the start: %s" % [open_names()])
	check(dialogs.global_reader == null and dialogs.room_reader == null and dialogs.comms_drawer == null and dialogs.skill_intel == null,
		"registering and listing builds no text dialog")
	check(app.trade_windows.trophies == null and app.main_menu.settings == null and app.main_menu.keymap == null and app.main_menu.map_requests == null,
		"nor the trophies, Settings, the keymap or the map requests page")
	check(app.commands.docs_dialog == null and app.commands.copy_reset == null, "nor the documents or the copy dialog")

func walk() -> void:
	for name: String in windows.names():
		typed("#window %s on" % name)
		await settle(1)
		var opened: bool = windows.is_open(name)
		check(opened and refusals.is_empty(), "%s opens by its name: %s" % [name, refusals])
		if not opened:
			continue
		typed("#window")
		var listed: String = "\n".join(notes)
		check(listed.contains("  %s: %s (open)" % [name, windows.find(name).title]), "the list shows %s open: %s" % [name, listed])
		typed("#window %s on" % name)
		check(windows.is_open(name) and refusals.is_empty(), "%s on again leaves it open" % name)
		if name == "profile":
			app.contexts.ui.profile_screen().active_slug = "probe"
		typed("#window %s off" % name)
		await settle(1)
		check(refusals.is_empty() and open_names().is_empty(), "%s off leaves nothing open: %s %s" % [name, open_names(), refusals])
		typed("#window %s off" % name)
		check(refusals.is_empty() and open_names().is_empty(), "%s off again is no fault: %s" % [name, refusals])

func switch_checks() -> void:
	for name: String in ["map", "news", "group"]:
		typed("#window " + name)
		await settle(1)
		check(windows.is_open(name), "%s alone opens it" % name)
		typed("#window " + name)
		await settle(1)
		check(not windows.is_open(name), "%s alone again closes it" % name)
	typed("#comms")
	await settle(1)
	check(windows.is_open("comms"), "#comms alone opens Communications")
	typed("#comms")
	await settle(1)
	check(not windows.is_open("comms"), "and again closes it")
	typed("#window settings")
	await settle(1)
	app.main_menu.settings.open(SettingsWindow.CAMERA)
	typed("#window keys")
	await settle(1)
	check(windows.is_open("settings") and windows.is_open("keys"), "keys turns an open Settings to its tab")
	typed("#window keys")
	await settle(1)
	check(open_names().is_empty(), "and alone again closes it: %s" % [open_names()])

func word_checks() -> void:
	var before: String = app.window.grid_mode
	typed("#window grid on")
	check(refusals.size() == 1 and app.window.grid_mode == before, "grid takes no on: %s" % [refusals])
	typed("#window grid")
	check(refusals.is_empty() and app.window.grid_mode != before, "grid steps the room grid's mode")
	typed("#window line")
	check(refusals.is_empty() and app.console.input.has_focus(), "line takes the caret to the command line")
	app.console.input.release_focus()

func log_off_refused() -> void:
	typed("#window logoff")
	check(refusals == ["#window: Log off needs a character of this client in the game"] and not windows.is_open("logoff"),
		"log off is refused with no character in the game: %s" % [refusals])

func press(code: Key, unicode: int = 0) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.unicode = unicode
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func close_every() -> void:
	for name: String in open_names():
		windows.close(name)
	await settle(1)

func key_checks() -> void:
	root.gui_release_focus()
	await press(KEY_I)
	check(windows.is_open("inventory"), "I opens the inventory")
	await press(KEY_P)
	check(windows.is_open("sheet") and not windows.is_open("inventory"), "P opens the sheet over an open inventory: %s" % [open_names()])
	await press(KEY_I)
	check(windows.is_open("inventory") and not windows.is_open("sheet"), "and I the inventory over an open sheet: %s" % [open_names()])
	await press(KEY_I)
	check(not windows.is_open("inventory"), "and I again closes it")
	var own := InputProfile.new()
	own.bindings["play|J"] = "  #window   skills "
	own.bindings["play|K"] = "#window group on"
	own.bindings["play|L"] = "#mode transcript"
	var bindings: InputBindings = app.hud.bindings
	bindings.lay([own])
	for under: String in ["inventory", "sheet", "skills"]:
		for pressed: Array in [[KEY_J, "skills"], [KEY_K, "group"], [KEY_M, "map"]]:
			await close_every()
			windows.open(under)
			await settle(1)
			var code: Key = pressed[0]
			var name: String = pressed[1]
			var before: bool = windows.is_open(name)
			await press(code)
			check(windows.is_open(name) != before, "%s answers its key with %s open: %s" % [name, under, open_names()])
	await close_every()
	app.commands.run_typed("#mode log")
	await press(KEY_L)
	check(app.hud.view_mode == "transcript", "a play key works with no window open")
	app.commands.run_typed("#mode log")
	for under: String in ["inventory", "sheet"]:
		await close_every()
		windows.open(under)
		await settle(1)
		await press(KEY_L)
		check(app.hud.view_mode == "log" and windows.is_open(under), "%s keeps the letters of the other play keys" % under)
		var field := LineEdit.new()
		root.add_child(field)
		field.grab_focus()
		field.edit()
		await settle(1)
		await press(KEY_J, "j".unicode_at(0))
		await press(KEY_P)
		check(field.text == "j" and open_names() == PackedStringArray([under]),
			"a text field typed in keeps its letters with %s open: '%s' %s" % [under, field.text, open_names()])
		field.release_focus()
		field.queue_free()
		await settle(1)
	await close_every()
	bindings.lay([])

func refusal_checks() -> void:
	typed("#window keympa")
	check(refusals.size() == 1 and refusals[0].contains("did you mean keymap?"), "a near name is offered: %s" % [refusals])
	typed("#window zzqqzz")
	check(refusals.size() == 1, "an unknown name is refused: %s" % [refusals])
	for name: String in windows.words():
		check(not refusals.is_empty() and refusals[0].contains(name), "and the list names %s" % name)
	typed("#window map maybe")
	check(refusals.size() == 1 and not windows.is_open("map"), "a second word is on or off: %s" % [refusals])
	typed("#window map on off")
	check(refusals.size() == 1 and not windows.is_open("map"), "and only one: %s" % [refusals])

func completion_checks() -> void:
	check(windows.completion("#window ") == windows.words(), "#window offers every name")
	check(windows.completion("look;#window ") == windows.words(), "after another command too")
	check(windows.completion("#window map ") == PackedStringArray(["on", "off"]), "a window offers on and off")
	check(windows.completion("#window grid ").is_empty() and windows.completion("tell ").is_empty(), "a word and another command offer nothing")
	app.console.input.text = "#window keym"
	app.console.input.caret_column = app.console.input.text.length()
	check(app.console.complete() and app.console.input.text == "#window keymap", "the command line completes a name: %s" % app.console.input.text)
	app.console.input.text = ""
	var help: String = str(app.commands.engine.help.get("window", ""))
	for name: String in windows.words():
		check(help.contains(name), "#help window names %s" % name)

func shipped_checks() -> void:
	for name: String in EARLIER:
		check(name in windows.words(), "%s keeps its name" % name)
	var files: Array[String] = SHIPPED.duplicate()
	for folder: String in [TEMPLATES, TEMPLATES.path_join("characters")]:
		for file: String in DirAccess.get_files_at(folder):
			files.append(folder.path_join(file))
	var pattern := RegEx.create_from_string("#window[ \\t]+([a-z]+)")
	var found: int = 0
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		check(not text.is_empty(), "%s is read" % path)
		for hit: RegExMatch in pattern.search_all(text):
			found += 1
			check(hit.get_string(1) in windows.words(), "%s: #window %s is a name" % [path.get_file(), hit.get_string(1)])
	check(found > 0, "the shipped files open windows by name")
