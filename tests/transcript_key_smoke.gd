# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var ROOT: String = "user://transcript_key_smoke-%d" % OS.get_process_id()
var app: Node3D
var link: OfflineLink

func key_event(keycode: Key, down: bool, ctrl: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = down
	event.ctrl_pressed = ctrl
	return event

func ctrl_tap(keycode: Key) -> void:
	Input.parse_input_event(key_event(KEY_CTRL, true, true))
	await settle(2)
	Input.parse_input_event(key_event(keycode, true, true))
	await settle(2)
	Input.parse_input_event(key_event(keycode, false, true))
	await settle(2)
	Input.parse_input_event(key_event(KEY_CTRL, false, false))
	await settle(3)

func ctrl_held(keycode: Key, taps: int) -> void:
	Input.parse_input_event(key_event(KEY_CTRL, true, true))
	await settle(2)
	for tap: int in range(taps):
		Input.parse_input_event(key_event(keycode, true, true))
		await settle(2)
		Input.parse_input_event(key_event(keycode, false, true))
		await settle(2)
	Input.parse_input_event(key_event(KEY_CTRL, false, false))
	await settle(3)

func get_root_focus() -> Control:
	return root.gui_get_focus_owner()

func tap(keycode: Key) -> void:
	Input.parse_input_event(key_event(keycode, true, false))
	await settle(2)
	Input.parse_input_event(key_event(keycode, false, false))
	await settle(3)

func typed(line: String) -> void:
	app.console.submit(line)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	var hud: Hud = app.hud
	await settle()

	check(hud.view_mode == "log", "the Log to begin with: %s" % hud.view_mode)
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "transcript", "the shipped Ctrl+L opens the transcript: %s" % hud.view_mode)
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "log", "Ctrl+L again comes back to the Log: %s" % hud.view_mode)
	for full: bool in [false, true]:
		hud.set_full_transcript(full)
		await ctrl_held(KEY_L, 2)
		check(hud.view_mode == "log", "full %s: Ctrl held, L twice, comes round to the Log: %s" % [full, hud.view_mode])
		await ctrl_held(KEY_L, 3)
		check(hud.view_mode == "transcript" and hud.transcript_covers_screen() == full, "full %s: L three times ends on the transcript: %s" % [full, hud.view_mode])
		await ctrl_held(KEY_L, 2)
		check(hud.view_mode == "transcript", "full %s: and twice from there stays on it: %s" % [full, hud.view_mode])
		await ctrl_tap(KEY_L)
		check(hud.view_mode == "log", "full %s: a tap goes back: %s" % [full, hud.view_mode])

	var usual: Vector2i = root.size
	root.size = Vector2i(950, 1153)
	hud.layout(Vector2(950.0, 1153.0))
	await settle(3)
	for typing: bool in [false, true]:
		if typing:
			app.console.input.grab_focus()
		else:
			root.gui_release_focus()
		await settle(2)
		await ctrl_tap(KEY_L)
		check(hud.view_mode == "transcript" and app.console.visible,
			"on a narrow upright window, typing %s, Ctrl+L opens the Transcript: %s" % [typing, hud.view_mode])
		await ctrl_tap(KEY_L)
		check(hud.view_mode == "log", "typing %s: and back: %s" % [typing, hud.view_mode])
		for wanted: String in ["transcript", "log"]:
			await app.game_hands.press_keys("Ctrl+L")
			await settle(3)
			check(hud.view_mode == wanted and not Input.is_key_pressed(KEY_CTRL),
				"typing %s, the driver's key Ctrl+L goes to %s as a keyboard's does, and lets Ctrl go: %s" % [typing, wanted, hud.view_mode])
	root.size = usual
	hud.layout()
	await settle(3)

	typed("#mode transcript")
	await settle()
	check(hud.view_mode == "transcript", "#mode transcript opens it: %s" % hud.view_mode)
	typed("#mode world")
	await settle()
	check(hud.view_mode == "transcript", "#mode world is refused: %s" % hud.view_mode)
	typed("#mode log")
	await settle()
	check(hud.view_mode == "log", "#mode log is the Log: %s" % hud.view_mode)

	typed("#bind global:Ctrl+T=#cycle view")
	await settle()
	hud.set_view_mode("transcript")
	await settle()
	hud.set_view_mode("log")
	await settle()
	for round: int in range(3):
		await ctrl_tap(KEY_T)
		check(hud.view_mode == "transcript", "round %d: a player's global Ctrl+T=#cycle view opens the transcript: %s" % [round, hud.view_mode])
		await ctrl_tap(KEY_T)
		check(hud.view_mode == "log", "round %d: and Ctrl+T again comes back to the Log: %s" % [round, hud.view_mode])
	hud.set_view_mode("transcript")
	await settle()
	await ctrl_tap(KEY_T)
	check(hud.view_mode == "log", "from a transcript set by the menu, Ctrl+T leaves it: %s" % hud.view_mode)

	await ctrl_tap(KEY_T)
	app.console.input.grab_focus()
	await settle()
	await ctrl_tap(KEY_T)
	check(hud.view_mode == "log", "with the command line focused in the full transcript, Ctrl+T still comes back: %s" % hud.view_mode)

	hud.set_view_mode("transcript")
	await settle()
	hud.transcript_chip.pressed.emit()
	await settle()
	check(hud.view_mode == "log", "the Transcript chip goes back to the Log: %s" % hud.view_mode)
	hud.set_full_transcript(false)
	var moved: String = ROOT.path_join("moved")
	var config: String = ConfigTree.folder(moved)
	DirAccess.make_dir_recursive_absolute(config)
	var core := FileAccess.open(config.path_join("core.txt"), FileAccess.WRITE)
	core.store_string("#alias gt=tell group $0\n# Added in the editor\n#bind global:Ctrl+T=#cycle view\n#bind Ctrl+T=kick\n#bind F2=#cycle view\n")
	core.close()
	var said: PackedStringArray = RulesMigration.migrate_view_key(moved)
	var after: String = FileAccess.get_file_as_string(config.path_join("core.txt"))
	check(not after.contains("Ctrl+T=#cycle view") and after.contains("#bind Ctrl+T=kick") and after.contains("#bind F2=#cycle view")
		and after.contains("#alias gt="), "the player's own Ctrl+T on #cycle view goes, other lines stay: %s" % after)
	check(FileAccess.file_exists(config.path_join("core.txt.bak")) and said.size() == 1, "the file before is kept and the change said: %s" % [said])
	check(RulesMigration.migrate_view_key(moved).is_empty(), "it runs once")
	var modes: String = ROOT.path_join("modes")
	var kept: String = ConfigTree.folder(modes)
	DirAccess.make_dir_recursive_absolute(kept)
	var rules := FileAccess.open(kept.path_join("core.txt"), FileAccess.WRITE)
	rules.store_string("#bind F3=#mode world\n#bind F4=#mode log\n#alias peace=#mode world;look\n#bind F5=#mode transcript\n#list view=world, log, transcript\n  #list view = world, log\n#list stance=view, world\n")
	rules.close()
	said = RulesMigration.migrate_modes(modes)
	after = FileAccess.get_file_as_string(kept.path_join("core.txt"))
	check(after == "#bind F3=#mode log\n#bind F4=#mode transcript\n#alias peace=#mode log;look\n#bind F5=#mode transcript\n#list stance=view, world\n",
		"#mode world becomes #mode log, the old #mode log the transcript, and an own list of the views goes, so the shipped two stand: %s" % after)
	check(said.size() == 1 and FileAccess.file_exists(kept.path_join("core.txt.bak")), "the file before is kept and the change said: %s" % [said])
	check(RulesMigration.migrate_modes(modes).is_empty() and FileAccess.get_file_as_string(kept.path_join("core.txt")) == after,
		"the modes pass runs once, so a new #mode log stays")
	hud.set_view_mode("log")
	await settle()
	var own: String = ConfigTree.folder(ROOT)
	DirAccess.make_dir_recursive_absolute(own)
	var player := FileAccess.open(own.path_join("core.txt"), FileAccess.WRITE)
	player.store_string("# Added in the editor\n#bind global:Ctrl+T=#cycle view\n")
	player.close()
	DirAccess.remove_absolute(ROOT.path_join(RulesMigration.MARK_VIEW_KEY))
	RulesMigration.migrate_view_key(ROOT)
	typed("#reload")
	await settle()
	var prompt: PromptField = app.commands.prompt
	await ctrl_tap(KEY_T)
	check(hud.view_mode == "log" and not prompt.visible, "after the migration and a reload, Ctrl+T does nothing: %s, prompt %s" % [hud.view_mode, prompt.visible])
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "transcript", "and Ctrl+L switches the view: %s" % hud.view_mode)
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "log", "and back: %s" % hud.view_mode)
	hud.set_full_transcript(true)
	hud.set_view_mode("transcript")
	await settle()
	app.console.input.grab_focus()
	var answers: Array[String] = []
	for closing: String in ["submit", "cancel", "handler", "pick", "search", "enter", "escape"]:
		app.console.input.grab_focus()
		match closing:
			"handler":
				prompt.ask("report", "", "", func(text: String) -> void: answers.append(text))
			"pick":
				prompt.ask("tell", "tell $0", "", Callable(), PackedStringArray(["gandalf"]), true)
			"search":
				prompt.ask_search()
			_:
				prompt.ask("report", "")
		await settle()
		check(prompt.visible and get_root_focus() != app.console.input, "%s: the prompt has the focus while open" % closing)
		if closing == "enter":
			prompt.field.text = "hello"
			await tap(KEY_ENTER)
		elif closing == "escape":
			await tap(KEY_ESCAPE)
		elif closing == "cancel" or closing == "search":
			prompt.cancel()
		elif closing == "pick":
			prompt.pick.text = "gandalf"
			prompt.submit("hello")
		else:
			prompt.submit("text")
		await settle()
		check(not prompt.visible and get_root_focus() == app.console.input and app.console.is_typing(), "%s: the command line has the focus and the caret again in the full transcript" % closing)
	app.console.input.grab_focus()
	prompt.ask("report", "")
	await settle()
	root.gui_release_focus()
	await settle()
	prompt.cancel()
	await settle(3)
	check(not prompt.visible and get_root_focus() != app.console.input, "after a click on the world the closed prompt does not pull the keys back: %s" % get_root_focus())
	var dialog := RequestPictureDialog.new()
	hud.add_child(dialog)
	var picture_answers: Array[String] = []
	dialog.answered = func(choice: String) -> void: picture_answers.append(choice)
	for closing: String in ["attach", "without", "escape"]:
		app.console.input.grab_focus()
		await settle()
		dialog.open()
		await settle(3)
		check(dialog.visible, "%s: the picture question is open" % closing)
		match closing:
			"attach":
				dialog.get_ok_button().pressed.emit()
			"without":
				for button: Node in dialog.get_ok_button().get_parent().get_children():
					if button is Button and (button as Button).text == "Send without picture":
						(button as Button).pressed.emit()
			_:
				await tap(KEY_ESCAPE)
		await settle(3)
		check(not dialog.visible, "%s: the picture question is closed" % closing)
		check(get_root_focus() == app.console.input and app.console.is_typing(), "%s: the command line has the focus and the caret after the picture question: %s" % [closing, get_root_focus()])
	check(picture_answers == ["yes", "no", "no"], "the three ways close with their answers: %s" % [picture_answers])
	dialog.queue_free()
	hud.set_full_transcript(false)
	hud.set_view_mode("log")
	await settle()
	if failed:
		print("transcript key smoke FAILED")
		end_test(1)
		return
	print("transcript key smoke OK")
	end_test(0)
