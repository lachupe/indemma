# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://keys_capture_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for name: String in DirAccess.get_directories_at(path):
		wipe(path.path_join(name))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)

func click(control: Control) -> void:
	await settle(2)
	var at: Vector2 = root.get_final_transform() * control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await settle(1)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)
		await settle(2)

func send_key(down: InputEventKey) -> void:
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

func key(chord: String) -> void:
	await send_key(InputBindings.parse_chord(chord).event())

func row_of(page: BindingsPage, input: String) -> int:
	return page.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == input and str(row[1]) == InputBindings.PLAY)

func item_at(page: BindingsPage, index: int) -> TreeItem:
	var item: TreeItem = page.shell.list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != index):
		item = item.get_next_in_tree()
	return item

func play_command(keys: InputBindings, chord: String) -> String:
	return keys.command_for(InputBindings.PLAY, InputBindings.parse_chord(chord).event())

func moved_in_each_profile(page: BindingsPage, keys: InputBindings) -> void:
	var engine: CommandEngine = app.commands.engine
	for at: int in range(2):
		var profile: InputProfile = engine.core if at == 0 else engine.character
		var chord: String = "Ctrl+F%d" % (7 + at)
		var input: String = "U" if at == 0 else "C"
		var was: String = play_command(keys, input)
		check(not was.is_empty() and play_command(keys, chord).is_empty(), "%s is built-in and %s free" % [input, chord])
		page.pick(row_of(page, input))
		page.shell.layer_picker.select(at)
		page.capture.input_field.text = chord
		page.capture.input_field.text_changed.emit(chord)
		page.save_entry()
		check(play_command(keys, chord) == was and play_command(keys, input).is_empty() and profile.bindings.get("play|" + input, "?") == "",
			"%s: the command moves and %s is silent: %s" % [profile.name, input, profile.bindings])
		check(page.shell.status_label.text.contains("%s now does nothing" % input),
			"%s: the note says so: '%s'" % [profile.name, page.shell.status_label.text])
		page.pick(row_of(page, input))
		page.reset_entry()
		check(play_command(keys, input) == was, "%s: Reset brings %s back: '%s'" % [profile.name, input, page.shell.status_label.text])

	page.new_entry()
	page.shell.layer_picker.select(1)
	page.capture.input_field.text = "U"
	page.capture.input_field.text_changed.emit("U")
	page.code_box.edit.text = "say character"
	page.code_box.edit.text_changed.emit()
	page.save_entry()
	page.new_entry()
	page.shell.layer_picker.select(0)
	page.capture.input_field.text = "U"
	page.capture.input_field.text_changed.emit("U")
	page.code_box.edit.text = "say core"
	page.code_box.edit.text_changed.emit()
	check(page.conflict_banner.visible and page.conflict_banner.text.contains("say character"),
		"a character line over a built-in key warns live: '%s'" % page.conflict_banner.text)
	page.save_entry()
	check(page.shell.save_button.text == BindingsPage.REPLACE_WORDS,
		"first save asks confirmation: '%s'" % page.shell.save_button.text)
	engine.run("#unbind -char U")
	engine.reset_binding("play|U")

func reset_under_an_include(page: BindingsPage) -> void:
	var engine: CommandEngine = app.commands.engine
	var path: String = ConfigTree.own_include_path(engine.tree.root, "held")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("#bind F=say included\n")
	file.close()
	engine.run("#include held")
	engine.run("#bind F=say mine")
	page.refresh()
	page.pick(row_of(page, "F"))
	page.reset_entry()
	check(not page.shell.status_label.text.contains("built-in again") and page.shell.status_label.text.contains("say included"),
		"Reset says what the included file holds: '%s'" % page.shell.status_label.text)

func cycle_list_over_built_in(page: BindingsPage) -> void:
	var found: int = page.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "view" and str(row[RuleRows.INFO]["verb"]) == "list")
	check(found >= 0, "the built-in view list is listed")
	if found < 0:
		return
	page.pick(found)
	check(page.kind_picker.selected == BindingsPage.KIND_LIST and page.list_fields.visible, "view cycle list opens in structured Cycle list editor")
	page.shell.layer_picker.select(0)
	page.list_options_field.text = "transcript, log"
	page.list_options_field.text_changed.emit("transcript, log")
	page.save_entry()
	check(app.commands.engine.core.lists.get("view", "") == "transcript, log",
		"cycle list saves to core cleanly: '%s'" % app.commands.engine.core.lists.get("view", ""))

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
	app.profiles = ProfileStore.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(3)
	var keys: InputBindings = app.hud.bindings
	var fight: FightKeys = app.hud.fight_keys()
	fight.bind(keys, null, null, app.hud.skill_buttons, app.hud.spell_buttons, app.combat.targets, SessionGate.playing_when(func() -> bool: return true))
	app.console.input.grab_focus()
	await settle()
	var f5: InputEventKey = InputBindings.parse_chord("F5").event()
	var held: String = keys.command_for(InputBindings.PLAY, f5)
	check(not held.is_empty(), "F5 is held by a built-in binding: '%s'" % held)

	app.commands.open_dialog()
	await settle(3)
	var page: BindingsPage = app.commands.bindings_page
	check(page.is_visible_in_tree() and app.main_menu.settings.current() == SettingsWindow.BINDINGS, "the window opens on Keymap & Bindings")

	page.new_entry()
	page.code_box.edit.text = "say first"
	page.code_box.edit.text_changed.emit()
	await click(page.capture.record_button)
	await key("F5")
	check(not page.capture.capturing and page.capture.input_field.text == "F5", "F5 is captured cleanly without auto-saving")
	check(keys.command_for(InputBindings.PLAY, f5) == held, "capture does NOT auto-save over built-in before clicking Save")
	check(page.conflict_banner.visible and page.conflict_banner.text.contains("built-in") and page.conflict_banner.text.contains(held),
		"live banner warns F5 is built-in before Save: '%s'" % page.conflict_banner.text)
	page.save_entry()
	check(app.commands.engine.core.bindings.get("play|F5", "") + app.commands.engine.character.bindings.get("play|F5", "") == "say first"
		and page.shell.save_button.text == "Save", "Save commits override of built-in: '%s'" % page.shell.status_label.text)
	check(page.shell.status_label.text.contains("over built-in: " + held),
		"the receipt names the built-in command now covered: '%s'" % page.shell.status_label.text)

	page.new_entry()
	page.shell.layer_picker.select(0)
	page.code_box.edit.text = "open exit"
	page.code_box.edit.text_changed.emit()
	await click(page.capture.record_button)
	check(page.capture.capturing and page.capture.record_button.text == KeyCaptureControl.RECORD_WAIT, "a click on Record starts capture")
	await key("F5")
	check(not page.capture.capturing and page.capture.input_field.text == "F5", "F5 is caught: '%s'" % page.capture.input_field.text)
	check(page.conflict_banner.visible and page.conflict_banner.text.contains("say first"),
		"conflict banner warns F5 is already bound to say first: '%s'" % page.conflict_banner.text)
	check(keys.command_for(InputBindings.PLAY, f5) == "say first", "nothing moves before Save")
	await click(page.shell.save_button)
	check(page.shell.save_button.text == BindingsPage.REPLACE_WORDS and keys.command_for(InputBindings.PLAY, f5) == "say first",
		"first click on Save asks confirmation to replace user binding: '%s'" % page.shell.save_button.text)
	await click(page.shell.save_button)
	check(app.commands.engine.core.bindings.get("play|F5", "") == "open exit", "confirming stores F5 for open exit: %s" % [app.commands.engine.core.bindings])
	check(keys.command_for(InputBindings.PLAY, f5) == "open exit", "F5 opens the door now: %s" % keys.command_for(InputBindings.PLAY, f5))
	check(page.shell.save_button.text == "Save", "Save is Save again")
	var mine: int = row_of(page, "F5")
	page.pick(mine)
	check(not page.conflict_banner.visible and page.shell.origin_badge.text.contains("over built-in"),
		"the moved F5 is marked over built-in: %s" % page.shell.origin_badge.text)
	var covering: TreeItem = item_at(page, mine)
	check(covering.get_text(2).contains("over") and covering.get_tooltip_text(2).contains(held),
		"the row says it covers a built-in: '%s' / '%s'" % [covering.get_text(2), covering.get_tooltip_text(2)])
	var shipped: int = row_of(page, "T")
	page.pick(shipped)
	check(item_at(page, shipped).get_text(2) == "built-in", "a built-in row is marked: '%s'" % item_at(page, shipped).get_text(2))
	check(page.shell.origin_badge.text == "Built-in", "the editor calls it Built-in: %s" % page.shell.origin_badge.text)
	page.shell.filter.text = "built-in"
	page.refresh()
	check(row_of(page, "T") >= 0, "the filter finds built-in rows by their marker")
	page.shell.filter.text = ""
	page.refresh()

	var tee: String = play_command(keys, "T")
	check(not tee.is_empty(), "T is held by a built-in binding: '%s'" % tee)
	page.new_entry()
	page.code_box.edit.text = "say tee"
	page.code_box.edit.text_changed.emit()
	page.capture.start_capture()
	await key("T")
	page.save_entry()
	check(play_command(keys, "T") == "say tee", "T is saved after capture: %s, '%s'" % [play_command(keys, "T"), page.shell.status_label.text])
	page.pick(row_of(page, "T"))
	await click(page.shell.reset_button)
	check(play_command(keys, "T") == tee and page.shell.status_label.text.contains("built-in again"),
		"Reset brings the built-in command back: %s, '%s'" % [play_command(keys, "T"), page.shell.status_label.text])

	page.pick(row_of(page, "T"))
	check(play_command(keys, "Ctrl+F10").is_empty(), "Ctrl+F10 is free")
	page.capture.start_capture()
	await key("Ctrl+F10")
	page.save_entry()
	check(play_command(keys, "Ctrl+F10") == tee and play_command(keys, "T").is_empty(),
		"the command moves and T is silent: '%s' / '%s', '%s'" % [play_command(keys, "Ctrl+F10"), play_command(keys, "T"), page.shell.status_label.text])
	check(page.shell.status_label.text.contains("T now does nothing") and page.shell.status_label.text.contains("Reset to built-in"),
		"the note names the silent old key and the way back: '%s'" % page.shell.status_label.text)
	page.pick(row_of(page, "T"))
	await click(page.shell.reset_button)
	check(play_command(keys, "T") == tee and page.shell.status_label.text.contains("built-in again"),
		"Reset brings the moved command's old key back: %s, '%s'" % [play_command(keys, "T"), page.shell.status_label.text])

	app.profiles_controller.apply_profile(app.profiles.create({"name": "Kili", "side": "free", "race": "dwarf", "class": "warrior"}))
	await settle(3)
	page.open()
	check(not page.shell.layer_picker.is_item_disabled(1) and not app.commands.engine.character.character.is_empty(), "a character is played")
	moved_in_each_profile(page, keys)
	reset_under_an_include(page)
	cycle_list_over_built_in(page)

	page.new_entry()
	page.code_box.edit.text = "open exit"
	page.code_box.edit.text_changed.emit()
	page.capture.start_capture()
	await key("Ctrl+F11")
	page.save_entry()
	var ctrl_f11: InputEventKey = InputBindings.parse_chord("Ctrl+F11").event()
	check(keys.command_for(InputBindings.PLAY, ctrl_f11) == "open exit" and page.shell.status_label.text.contains("Saved"),
		"a free key is saved cleanly: %s, '%s'" % [keys.command_for(InputBindings.PLAY, ctrl_f11), page.shell.status_label.text])

	page.new_entry()
	page.capture.start_capture()
	var placed := InputEventKey.new()
	placed.pressed = true
	placed.physical_keycode = KEY_F7
	await send_key(placed)
	check(page.capture.input_field.text == "F7", "a key with only its place is read by it: '%s'" % page.capture.input_field.text)
	page.capture.start_capture()
	var nameless := InputEventKey.new()
	nameless.pressed = true
	await send_key(nameless)
	check(page.capture.capturing and page.shell.status_label.text.contains("no name"),
		"a key with no name is said so, and the capture waits: '%s'" % page.shell.status_label.text)
	await key("F8")
	check(not page.capture.capturing and page.capture.input_field.text == "F8", "and takes the next key")
	app.main_menu.close_settings()
	await settle(2)

	app.console.input.release_focus()
	await settle()
	link.sent.clear()
	await key("F5")
	check(link.sent.any(func(line: String) -> bool: return line.begins_with("open exit")), "F5 in play opens the door: %s" % [link.sent])

	app.queue_free()
	await settle(2)
	wipe(ROOT)
	if not failed:
		print("PASS: safe key capture, live override warnings, two-step confirmation for user bindings, Reset restores built-in, and F5 fires in play")
	end_test(1 if failed else 0)
