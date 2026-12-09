# tier: fast
extends "res://tests/test_support.gd"

# MUME's login as a window (LoginDialog, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene with no map and a link
# that says it is attached and driving and records what would have been sent, fed MMapper.Session.State with its
# `login` by hand. With the capture mode on over a list that takes every command, the command line's history
# kept in a file, and a listener on everything the capture is told, so that each place a sent line can reach is
# one that really records:
#
#   - the name prompt: the window, the name field focused, the pass phrase field shut, and nothing sent until the
#     press; the press sends the name once; the character select neither shows nor sends its `list`;
#   - the pass phrase prompt (echo off): the masked field, focused; a state sent again leaves what is typed alone;
#     the press sends the pass phrase once, after the name, and the field is empty, with nothing to undo;
#   - "Wrong password." with the prompt again: shown, the field empty, and the next press sends once more;
#   - the pass phrase is nowhere: not in the transcript's tabs or their labels, the command history or its file,
#     what the capture was told, its windows or its file, the action model, the door names, or any property of
#     the window, the console and the features;
#   - the login over: the window goes, and the character select asks for its list only at MUME's account menu;
#   - the terminal still works: a line typed with echo on is sent, echoed and kept as before; with echo off it is
#     sent, not echoed, not kept, not undoable, and not taken for a command of the explorer's own;
#   - Escape puts the window away, and the command line still takes the answer; a pass phrase is not asked for
#     while MUME echoes; MUME going away takes the window with it.
#
#   ./run.sh --headless --script tests/login_dialog_smoke.gd

## The pass phrases of this test: one for the window, one for the command line. Looked for everywhere.
const SECRET: String = "Zx9-mellon-QUARTZ-77"
const SECOND_SECRET: String = "Zx9-mellon-QUARTZ-78"
const TYPED_SECRET: String = "Yq4-typed-ONYX-31"
const ACCOUNT: String = "dummyaccount"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var dialog: LoginDialog
var capture: LiveCapture
## Every command the capture was told of (ExamineCapture.command_noted).
var noted: Array[String] = []
var serial: int = 0

func _initialize() -> void:
	call_deferred("run")

## MMapper.Session.State as MMapper sends it at MUME's login; `kind` "" for a state with no `login`.
func state(game: String, kind: String = "", echo: bool = true, refused: String = "", again: bool = false,
		upstream: String = "connected") -> void:
	var payload: Dictionary = {"role": "driving", "upstream": upstream, "game": game, "echo": echo}
	if not kind.is_empty():
		# A prompt printed is the next serial; the state sent `again` carries the one it had.
		if not again:
			serial += 1
		var login: Dictionary = {"kind": kind, "serial": serial,
			"text": "By what name do you wish to be known?" if kind == "name" else "Account pass phrase:"}
		if not refused.is_empty():
			login["refused"] = {"reason": "wrong-password", "text": refused}
		payload["login"] = login
	link.feed([["MMapper.Session.State", payload]])

func press(keycode: Key, unicode: int = 0) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.unicode = unicode
	key.pressed = true
	root.push_input(key)

## A line typed on the command line and sent with Enter, as the field does it.
func type_line(text: String) -> void:
	app.console.input.text = text
	app.console.input.text_submitted.emit(text)

## Whether `value` holds `needle` anywhere: a String, or inside an Array or a Dictionary, keys too.
func value_holds(value: Variant, needle: String) -> bool:
	if value is String or value is StringName or value is NodePath:
		return str(value).contains(needle)
	if value is PackedStringArray:
		for item: String in value as PackedStringArray:
			if item.contains(needle):
				return true
		return false
	if value is Array:
		for item: Variant in value as Array:
			if value_holds(item, needle):
				return true
		return false
	if value is Dictionary:
		for key: Variant in value as Dictionary:
			if value_holds(key, needle) or value_holds((value as Dictionary)[key], needle):
				return true
	return false

## The properties of `object`, and of every node under it, that hold `needle`: "Node.property". Every property
## the engine lists is read, the script's own variables and the controls' text alike.
func holders(object: Object, needle: String, found: Array[String] = []) -> Array[String]:
	for property: Dictionary in object.get_property_list():
		var name_of: String = str(property["name"])
		if int(property["type"]) in [TYPE_STRING, TYPE_STRING_NAME, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_PACKED_STRING_ARRAY, TYPE_NIL] \
				and value_holds(object.get(name_of), needle):
			found.append("%s.%s" % [object.get("name") if object is Node else object.get_class(), name_of])
	if object is RichTextLabel and (object as RichTextLabel).get_parsed_text().contains(needle):
		found.append("%s (shown)" % (object as Node).name)
	if object is Node:
		for child: Node in (object as Node).get_children(true):
			holders(child, needle, found)
	return found

## Everywhere a sent line can reach, searched for `needle`: where it was found, one entry each.
func sinks(needle: String) -> Array[String]:
	var found: Array[String] = []
	# The console: every tab's lines and labels, the field, the history in memory.
	holders(app.console, needle, found)
	for tab: String in ConsolePanel.CHANNELS:
		if value_holds(app.console.lines_of(tab), needle):
			found.append("console tab " + tab)
		if value_holds(app.console.history_of(tab), needle):
			found.append("console history " + tab)
	# The history's file.
	if FileAccess.file_exists(app.console.history_path) and FileAccess.get_file_as_string(app.console.history_path).contains(needle):
		found.append("history file")
	# The capture: what it was told, its waiting looks, its windows, its files.
	if value_holds(noted, needle):
		found.append("capture.command_noted")
	holders(app.collector, needle, found)
	holders(app.collector.capture, needle, found)
	holders(capture, needle, found)
	# What the all-log has buffered is written first, so that the files are all it holds.
	capture.write_all(true)
	for file: String in DirAccess.get_files_at(capture.root.path_join("live")) if DirAccess.dir_exists_absolute(capture.root.path_join("live")) else PackedStringArray():
		if FileAccess.get_file_as_string(capture.root.path_join("live").path_join(file)).contains(needle):
			found.append("capture file " + file)
	# The action model, the window, the HUD and every feature (the doors' typed names among them).
	holders(app.session_controller.actions, needle, found)
	holders(dialog, needle, found)
	holders(app.hud, needle, found)
	for feature: Node in app.features:
		holders(feature, needle, found)
	return found

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	dialog = app.login_dialog
	var account: Control = app.account_screen
	var console: ConsolePanel = app.console
	check(dialog != null and not dialog.visible, "the login window is there and hidden while MUME has said nothing")
	check(dialog.password_field.secret and not dialog.password_field.context_menu_enabled,
		"its pass phrase field is masked and has no menu to copy from")

	# -- The places a line can reach, made to record: the history in a file, the capture on over every command.
	console.load_history(test_path("login-history.json"))
	for feature: Node in app.features:
		if feature is LiveCapture:
			capture = feature
	check(capture != null, "the capture mode is one of the explorer's features")
	check(capture.enabled, "and is on with nobody asking: a profile that said nothing captures everything")
	# Its all-log (every line, command and package, LiveCapture) begins again under the test's own folder.
	capture.close_all_log()
	capture.root = test_path("login-captures")
	DirAccess.make_dir_recursive_absolute(capture.root)
	var list: String = capture.root.path_join("wishlist.json")
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string(JSON.stringify({"entries": [{"id": "anything-sent", "need": "x", "do": "x", "trigger": {"sent": "."},
		"known": [], "before": 0, "after": 1, "kind": "text", "status": "wanted"}]}))
	file.close()
	capture.load_wishlist(list)
	capture.set_enabled(true)
	app.collector.capture.command_noted.connect(func(command: String) -> void: noted.append(command))

	# -- The name --
	state("unknown", "name")
	state("menu", "name", true, "", true)
	await settle()
	check(dialog.visible and dialog.kind == "name", "the name prompt shows the login window")
	check(dialog.name_field.has_focus() and dialog.name_field.is_editing(), "with the name field focused")
	check(dialog.name_field.editable and not dialog.password_field.editable, "the name is asked for, the pass phrase not yet")
	check(dialog.prompt_label.text.contains("By what name"), "MUME's own words are shown: %s" % dialog.prompt_label.text)
	# FEAT.436: a vertical form, one field at a time under its label; Continue on the name step; how long Remember me lasts.
	check(dialog.name_field.visible and not dialog.password_field.visible and dialog.field_label.text == "Account or character name"
		and dialog.login_button.text == "Continue" and dialog.terminal_button.visible,
		"the name step: its field alone, Continue, and Use the terminal: %s" % dialog.login_button.text)
	check(dialog.name_field.get_index() == dialog.field_label.get_index() + 1 and dialog.notice.get_index() > dialog.password_field.get_index(),
		"the label over the field, the refusal's place under it")
	check(not account.visible and link.sent.is_empty(), "the character select waits, and sends no `list` at the login: %s" % [link.sent])
	dialog.name_field.text = ACCOUNT
	state("menu", "name", true, "", true)
	await settle()
	check(link.sent.is_empty() and dialog.name_field.text == ACCOUNT, "nothing is sent before the press, and the state sent again leaves the name typed")
	dialog.login_button.pressed.emit()
	await settle()
	check(link.sent == [ACCOUNT], "Log in sends the name, once: %s" % [link.sent])
	check(dialog.waiting and dialog.login_button.disabled, "and waits for MUME")
	# FIX.776 L2: with no answer for ten seconds the button comes back and a line says so.
	var real_clock: Callable = dialog.clock_ms
	var later: int = int(real_clock.call()) + LoginDialog.WAIT_GIVE_UP_MS + 1
	dialog.clock_ms = func() -> int: return later
	dialog.check_wait()
	check(not dialog.waiting and not dialog.login_button.disabled and dialog.notice.text == LoginDialog.NO_ANSWER_WORDS,
		"no answer for ten seconds: the button again, and a line says so")
	dialog.clock_ms = real_clock
	dialog.waiting = true
	dialog.refresh()
	dialog.login_button.pressed.emit()
	dialog.name_field.text_submitted.emit(dialog.name_field.text)
	check(link.sent == [ACCOUNT], "a second press while waiting sends nothing")

	# -- The pass phrase --
	state("menu", "password", false)
	await settle()
	check(dialog.visible and dialog.kind == "password" and not dialog.waiting, "the pass phrase prompt is asked in the window")
	check(dialog.password_field.editable and dialog.password_field.secret and not dialog.name_field.editable,
		"in the masked field, the name's shut")
	check(dialog.password_field.has_focus(), "which has the caret")
	check(dialog.password_field.visible and not dialog.name_field.visible and dialog.field_label.text.begins_with("Account pass phrase for ")
		and dialog.login_button.text == "Log in" and not dialog.remember_words.visible,
		"the pass phrase step: its field alone, named for the name it is for (FIX.776 L2), and Log in: %s" % dialog.field_label.text)
	# FEAT.436 slice 8 (the user, 2026-12-01): the account's pass phrase and a character's own password are told apart.
	check(LoginDialog.password_label("MUME asks: Character password:") == "Character password"
		and LoginDialog.password_label("MUME asks: Please enter your account password:") == "Account pass phrase"
		and LoginDialog.password_label("MUME asks: Password:") == "Pass phrase", "the field's label follows MUME's prompt")
	check(console.input.secret, "the command line hides what is typed too")
	dialog.password_field.text = SECRET
	# MUME's echo and the map's state are sent again while it is typed: the same prompt, the same serial.
	state("menu", "password", false, "", true)
	await settle()
	check(dialog.password_field.text == SECRET and link.sent == [ACCOUNT], "the state sent again leaves what is typed, and sends nothing")
	var wired: Callable = dialog.entry_refusal
	check(wired.is_valid() and str(wired.call()).is_empty(), "the pass phrase is wired to the sink's entry gate, open with no start under way")
	var ready: Array[bool] = [false]
	dialog.entry_refusal = func() -> String: return "" if ready[0] else Contexts.MapContext.wait_words(func() -> bool: return false, func() -> float: return 0.4)
	await settle()
	check(dialog.login_button.disabled and dialog.login_button.text == "Preparing the world · 40 %",
		"while the world is prepared the pass phrase waits and says how far (FIX.1009): %s" % dialog.login_button.text)
	dialog.password_field.text_submitted.emit(dialog.password_field.text)
	await settle()
	check(link.sent == [ACCOUNT] and dialog.password_field.text == SECRET,
		"Enter sends nothing meanwhile, and what is typed stays: %s" % [link.sent])
	ready[0] = true
	await settle()
	check(not dialog.login_button.disabled and dialog.login_button.text == "Log in", "once ready, Log in again: %s" % dialog.login_button.text)
	dialog.entry_refusal = wired
	dialog.password_field.text_submitted.emit(dialog.password_field.text)
	await settle()
	check(link.sent == [ACCOUNT, SECRET], "Enter sends the pass phrase once, after the name: %d lines" % link.sent.size())
	check(dialog.password_field.text.is_empty(), "and the field is empty")
	dialog.password_field.menu_option(LineEdit.MENU_UNDO)
	check(dialog.password_field.text.is_empty() and not dialog.password_field.has_undo(), "with nothing for Ctrl+Z to bring back")
	check(dialog.waiting, "the window waits for MUME's answer")
	dialog.login_button.pressed.emit()
	check(link.sent.size() == 2, "and a press while it waits sends nothing")

	# -- Refused --
	# MUME echoes again after the line, says no, and asks again with its echo off.
	state("menu", "password", true, "", true)
	await settle()
	check(dialog.waiting and dialog.visible, "MUME's echo coming back is not a new prompt")
	state("menu", "password", false, "Wrong password.")
	await settle()
	check(dialog.visible and not dialog.waiting and dialog.notice.visible and dialog.notice.text == "Wrong password.",
		"a refusal is shown in the window: %s" % dialog.notice.text)
	check(dialog.password_field.text.is_empty() and dialog.password_field.editable, "over an empty field, asked again")
	check(link.sent.size() == 2, "and nothing was sent again by itself")
	check(sinks(SECRET).is_empty(), "the refused pass phrase is nowhere: %s" % [sinks(SECRET)])
	dialog.password_field.text = SECOND_SECRET
	dialog.login_button.pressed.emit()
	await settle()
	check(link.sent == [ACCOUNT, SECRET, SECOND_SECRET], "the next press sends the next pass phrase, once")

	# -- Nowhere --
	for phrase: String in [SECRET, SECOND_SECRET]:
		var found: Array[String] = sinks(phrase)
		check(found.is_empty(), "the pass phrase is in no transcript, history, capture, file or property: %s" % [found])
	check(not noted.has(SECRET) and not noted.has(ACCOUNT), "the capture was told of neither answer: %s" % [noted])
	check(value_holds(console.lines_of("main"), "&gt; " + ACCOUNT) or value_holds(console.lines_of("main"), "> " + ACCOUNT),
		"the name is echoed in the transcript, as a typed one is")
	check(not value_holds(console.history_of("main"), ACCOUNT), "and not kept in the command history")

	# -- The login over --
	state("menu")
	await settle()
	check(not dialog.visible and not dialog.active(), "the login over: the window goes")
	check(dialog.name_field.text.is_empty() and dialog.password_field.text.is_empty(), "with nothing left in its fields")
	check(not link.sent.has("list"), "the character select does not ask before MUME's menu is there: %s" % [link.sent.slice(3)])
	link.feed([["MMapper.Account.Menu", {"commands": [{"name": "list", "usage": "List [<sort>]"}], "sorts": ["level"]}]])
	await settle()
	check(account.visible and link.sent.count("list") == 1, "at MUME's account menu it shows and asks for its list, once")

	# -- The terminal, as before --
	state("menu", "name")
	await settle()
	check(dialog.visible, "a new login shows the window again")
	console.focus_input()
	# The capture's window still open over the character select's `list` is written, so that this line opens one.
	capture.flush()
	type_line("look")
	await settle()
	check(link.sent.back() == "look", "a line typed on the command line is sent as before")
	check(value_holds(console.lines_of("main"), "&gt; look") or value_holds(console.lines_of("main"), "> look"), "echoed")
	check(console.history_of("main").has("look") and noted.has("look"), "kept in the history, and told to the capture: %s" % [noted])
	check(FileAccess.get_file_as_string(console.history_path).contains("look"), "and the history's file is written")
	# The name answered on the command line: the window goes on to the pass phrase, and leaves the caret there.
	console.focus_input()
	state("menu", "password", false)
	await settle()
	check(dialog.visible and dialog.kind == "password" and console.input.has_focus() and not dialog.password_field.has_focus(),
		"a prompt does not take the caret out of the command line")
	check(console.input.secret, "the command line hides the pass phrase")
	type_line(TYPED_SECRET)
	await settle()
	check(link.sent.back() == TYPED_SECRET, "a pass phrase typed there is sent")
	check(console.input.text.is_empty(), "the field is empty")
	console.input.menu_option(LineEdit.MENU_UNDO)
	check(console.input.text.is_empty(), "and Ctrl+Z brings nothing back")
	var typed_found: Array[String] = sinks(TYPED_SECRET)
	check(typed_found.is_empty(), "it is not echoed, kept, captured or held anywhere: %s" % [typed_found])
	# A pass phrase that reads as one of the explorer's own commands still goes to MUME, and runs nothing here.
	var collecting: bool = app.collector.active()
	var before: int = console.lines_of("main").size()
	type_line("collect on")
	await settle()
	check(link.sent.back() == "collect on" and app.collector.active() == collecting and console.lines_of("main").size() == before,
		"with echo off a line is no command of the explorer's: sent, not run, not echoed")
	check(not noted.has("collect on") and not console.history_of("main").has("collect on"), "nor kept or captured")
	# What was half typed when MUME echoes again does not become readable.
	console.input.text = "half-" + TYPED_SECRET
	state("menu", "password", true, "", true)
	await settle()
	check(console.input.text.is_empty() and not console.input.secret, "what was still in the field when MUME echoes again is wiped, not shown")

	# -- Not while MUME echoes, and Escape --
	check(dialog.kind == "password" and not dialog.password_field.editable and dialog.login_button.disabled,
		"a pass phrase is not asked for in the window while MUME echoes what is typed")
	state("menu", "password", false, "", true)
	await settle()
	dialog.reopen()
	dialog.password_field.text = SECRET
	dialog.password_field.grab_focus()
	dialog.password_field.edit()
	var sent_before: int = link.sent.size()
	press(KEY_ESCAPE)
	await settle()
	check(not dialog.visible and dialog.dismissed and dialog.active(), "Escape puts the window away for this login")
	check(dialog.password_field.text.is_empty() and link.sent.size() == sent_before, "wipes what was typed, and sends nothing")
	state("menu", "password", false, "Wrong password.")
	await settle()
	check(not dialog.visible, "and it stays away while the login goes on in the terminal")

	# -- MUME gone --
	dialog.reopen()
	check(dialog.visible, "it can be brought back")
	link.link_state_changed.emit("disconnected")
	await settle()
	check(not dialog.visible and not dialog.active(), "the link gone: the window goes")
	state("menu", "name")
	await settle()
	check(dialog.visible, "the next login shows it again")
	state("playing", "name", true, "", true)
	await settle()
	check(not dialog.visible, "a character in the game: no login window, whatever the state carries")

	# -- At the end, once more, everywhere --
	capture.flush()
	for phrase: String in [SECRET, SECOND_SECRET, TYPED_SECRET]:
		var left: Array[String] = sinks(phrase)
		check(left.is_empty(), "at the end the pass phrase is still nowhere: %s" % [left])
	var captured: String = ""
	for name_of: String in DirAccess.get_files_at(capture.root.path_join("live")) if DirAccess.dir_exists_absolute(capture.root.path_join("live")) else PackedStringArray():
		captured += FileAccess.get_file_as_string(capture.root.path_join("live").path_join(name_of))
	check(captured.contains("look"), "while the capture did write the command typed with echo on: %d characters" % captured.length())
	# The all-log: the name and the commands are in it, and for each pass phrase only that something went.
	var all_log: String = ""
	for name_of: String in DirAccess.get_files_at(capture.root.path_join("live")):
		if name_of.begins_with("all-"):
			all_log += FileAccess.get_file_as_string(capture.root.path_join("live").path_join(name_of))
	check(all_log.contains(" > " + ACCOUNT + "\n") and all_log.contains(" > look\n") and all_log.contains(" gmcp MMapper.Session.State {"),
		"the all-log holds the account's name, the command typed with echo on and the packages: %d characters" % all_log.length())
	check(all_log.count(" > [not recorded]\n") >= 3 and not all_log.contains(SECRET) and not all_log.contains(SECOND_SECRET) and not all_log.contains(TYPED_SECRET),
		"and `> [not recorded]` for each pass phrase, from the window and from the command line, never the phrase: %d marks" % all_log.count(" > [not recorded]\n"))
	check(console.side_status.text.contains(LiveCapture.STATUS_WORDS), "the console's header says the capture is on: %s" % console.side_status.text)
	check(link.sent.count(SECRET) == 1 and link.sent.count(SECOND_SECRET) == 1 and link.sent.count(TYPED_SECRET) == 1 and link.sent.count(ACCOUNT) == 1,
		"and each answer went to MUME exactly once")
	end_test(0)
