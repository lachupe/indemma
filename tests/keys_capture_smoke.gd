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

func row_of(dialog: KeysDialog, input: String) -> int:
	return dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == input and str(row[1]) == InputBindings.PLAY)

func item_at(dialog: KeysDialog, index: int) -> TreeItem:
	var item: TreeItem = dialog.list.get_root()
	while item != null and (item.get_metadata(0) == null or int(item.get_metadata(0)) != index):
		item = item.get_next_in_tree()
	return item

func play_command(keys: InputBindings, chord: String) -> String:
	return keys.command_for(InputBindings.PLAY, InputBindings.parse_chord(chord).event())

func moved_in_each_profile(dialog: KeysDialog, keys: InputBindings) -> void:
	var engine: CommandEngine = app.commands.engine
	for at: int in range(2):
		var profile: InputProfile = engine.core if at == 0 else engine.character
		var chord: String = "Ctrl+F%d" % (7 + at)
		var input: String = "U" if at == 0 else "C"
		var was: String = play_command(keys, input)
		check(not was.is_empty() and play_command(keys, chord).is_empty(), "%s is built-in and %s free" % [input, chord])
		dialog.pick(row_of(dialog, input))
		dialog.layer_picker.select(at)
		dialog.input_field.text = chord
		dialog.save_entry()
		check(play_command(keys, chord) == was and play_command(keys, input).is_empty() and profile.bindings.get("play|" + input, "?") == "",
			"%s: the command moves and %s is silent: %s" % [profile.name, input, profile.bindings])
		check(dialog.note.text.contains("%s now does nothing" % input), "%s: the note says so: '%s'" % [profile.name, dialog.note.text])
		dialog.pick(row_of(dialog, input))
		dialog.reset_entry()
		check(play_command(keys, input) == was, "%s: Reset brings %s back: '%s'" % [profile.name, input, dialog.note.text])

	dialog.new_entry()
	dialog.layer_picker.select(1)
	dialog.input_field.text = "U"
	dialog.command_field.text = "say character"
	dialog.save_entry()
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "U"
	dialog.command_field.text = "say core"
	dialog.save_entry()
	check(dialog.save_button.text == "Move it here" and dialog.note.text.contains("say character"),
		"a character line over a built-in key still asks: '%s'" % dialog.note.text)
	engine.run("#unbind -char U")
	engine.reset_binding("play|U")

func reset_under_an_include(dialog: KeysDialog) -> void:
	var engine: CommandEngine = app.commands.engine
	var path: String = ConfigTree.own_include_path(engine.tree.root, "held")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("#bind F=say included\n")
	file.close()
	engine.run("#include held")
	engine.run("#bind F=say mine")
	dialog.refresh()
	dialog.pick(row_of(dialog, "F"))
	dialog.reset_entry()
	check(not dialog.note.text.contains("built-in again") and dialog.note.text.contains("say included"),
		"Reset says what the included file holds: '%s'" % dialog.note.text)

func raw_line_over_built_in(dialog: KeysDialog) -> void:
	dialog.show_tab("vars")
	var found: int = dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "view" and str(row[1]) == "list" and str(row[3]) == "system")
	check(found >= 0, "the built-in view list is listed under Variables & Lists")
	if found < 0:
		dialog.show_tab("bindings")
		return
	dialog.pick(found)
	check(not dialog.raw_line and dialog.var_kind_picker.selected == 1, "view list opens as a structured cycle list")
	dialog.layer_picker.select(0)
	dialog.command_field.text = "transcript, log"
	dialog.check_syntax()
	dialog.save_entry()
	check(app.commands.engine.core.lists.get("view", "") == "transcript, log",
		"overriding a built-in cycle list saves to core: '%s'" % app.commands.engine.core.lists.get("view", ""))
	dialog.show_tab("bindings")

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
	var dialog: KeysDialog = app.commands.dialog
	check(dialog.is_visible_in_tree() and dialog.tab == "bindings", "the window opens on its Bindings tab")

	dialog.new_entry()
	check(dialog.state_label.text.begins_with("New entry: Save adds it to the"), "the editor says a new entry and its profile: %s" % dialog.state_label.text)
	dialog.command_field.text = "say first"
	await click(dialog.press_button)
	await key("F5")
	check(dialog.input_field.text == "F5" and dialog.is_dirty() and keys.command_for(InputBindings.PLAY, f5) == held,
		"Press capture fills F5 without silently auto-saving before Save is clicked")
	await click(dialog.save_button)
	check(app.commands.engine.core.bindings.get("play|F5", "") + app.commands.engine.character.bindings.get("play|F5", "") == "say first"
		and dialog.save_button.text == "Save", "Save writes the captured built-in override: '%s' / %s" % [dialog.note.text, dialog.save_button.text])
	check(dialog.note.text.contains("now does") and dialog.note.text.contains("over built-in: " + held) and not dialog.conflict_label.visible,
		"the note names the built-in command now covered: '%s'" % dialog.note.text)

	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.command_field.text = "open exit"
	await click(dialog.press_button)
	check(dialog.capturing and dialog.press_button.text == "Press a key…", "a click on Press… starts a capture")
	await key("F5")
	check(not dialog.capturing and dialog.input_field.text == "F5", "F5 is caught: '%s'" % dialog.input_field.text)
	check(dialog.save_button.text == "Move it here" and dialog.note.text.contains("taken") and dialog.note.text.contains("say first"),
		"F5 is shown as taken, by what holds it, with the choice to move it: '%s' / %s" % [dialog.note.text, dialog.save_button.text])
	check(keys.command_for(InputBindings.PLAY, f5) == "say first", "nothing moves before the choice")
	check(dialog.conflict_label.visible and dialog.conflict_label.text.contains("say first"),
		"the conflict stands under the input: %s" % dialog.conflict_label.text)
	await click(dialog.save_button)
	check(app.commands.engine.core.bindings.get("play|F5", "") == "open exit", "the move stores F5 for the door: %s" % [app.commands.engine.core.bindings])
	check(keys.command_for(InputBindings.PLAY, f5) == "open exit", "F5 opens the door now: %s" % keys.command_for(InputBindings.PLAY, f5))
	check(dialog.save_button.text == "Save", "Save is Save again")
	var mine: int = dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "F5" and str(row[1]) == InputBindings.PLAY)
	dialog.pick(mine)
	check(not dialog.conflict_label.visible and dialog.state_label.text.contains("yours, in the Core profile")
		and dialog.state_label.text.contains("over built-in: " + held), "the moved F5 is yours, over the built-in: %s" % dialog.state_label.text)
	var covering: TreeItem = item_at(dialog, mine)
	check(covering.get_text(2).contains("over built-in") and covering.get_tooltip_text(2) == "yours, over built-in: " + held,
		"the row says it covers a built-in: '%s' / '%s'" % [covering.get_text(2), covering.get_tooltip_text(2)])
	var shipped: int = row_of(dialog, "T")
	dialog.pick(shipped)
	check(item_at(dialog, shipped).get_text(2) == "built-in", "a built-in row is marked: '%s'" % item_at(dialog, shipped).get_text(2))
	check(dialog.state_label.text.contains("built-in") and not dialog.state_label.text.contains("system"),
		"the editor calls it built-in: %s" % dialog.state_label.text)
	check(not dialog.count_label.text.contains("system"), "the count line too: %s" % dialog.count_label.text)
	dialog.filter.text = "built-in"
	dialog.refresh()
	check(row_of(dialog, "T") >= 0, "the filter finds built-in rows by their marker")
	dialog.filter.text = ""
	dialog.refresh()

	var tee: String = play_command(keys, "T")
	check(not tee.is_empty(), "T is held by a built-in binding: '%s'" % tee)
	dialog.new_entry()
	dialog.command_field.text = "say tee"
	dialog.start_capture()
	await key("T")
	await click(dialog.save_button)
	check(play_command(keys, "T") == "say tee", "T is saved when Save is clicked: %s, '%s'" % [play_command(keys, "T"), dialog.note.text])
	dialog.pick(row_of(dialog, "T"))
	await click(dialog.reset_button)
	check(play_command(keys, "T") == tee and dialog.note.text.contains("built-in again"),
		"Reset brings the built-in command back: %s, '%s'" % [play_command(keys, "T"), dialog.note.text])

	dialog.pick(row_of(dialog, "T"))
	check(play_command(keys, "Ctrl+F10").is_empty(), "Ctrl+F10 is free")
	dialog.start_capture()
	await key("Ctrl+F10")
	await click(dialog.save_button)
	check(play_command(keys, "Ctrl+F10") == tee and play_command(keys, "T").is_empty(),
		"the command moves and T is silent: '%s' / '%s', '%s'" % [play_command(keys, "Ctrl+F10"), play_command(keys, "T"), dialog.note.text])

	check(dialog.note.text.contains("T now does nothing") and dialog.note.text.contains("Reset to built-in"),
		"the note names the silent old key and the way back: '%s'" % dialog.note.text)
	dialog.pick(row_of(dialog, "T"))
	await click(dialog.reset_button)
	check(play_command(keys, "T") == tee and dialog.note.text.contains("built-in again"),
		"Reset brings the moved command's old key back: %s, '%s'" % [play_command(keys, "T"), dialog.note.text])

	app.profiles_controller.apply_profile(app.profiles.create({"name": "Kili", "side": "free", "race": "dwarf", "class": "warrior"}))
	await settle(3)
	dialog.open()
	check(not dialog.layer_picker.is_item_disabled(1) and not app.commands.engine.character.character.is_empty(), "a character is played")
	moved_in_each_profile(dialog, keys)
	reset_under_an_include(dialog)
	raw_line_over_built_in(dialog)

	dialog.new_entry()
	dialog.command_field.text = "open exit"
	dialog.start_capture()
	await key("Ctrl+F11")
	await click(dialog.save_button)
	var ctrl_f11: InputEventKey = InputBindings.parse_chord("Ctrl+F11").event()
	check(keys.command_for(InputBindings.PLAY, ctrl_f11) == "open exit" and dialog.note.text.contains("now does"),
		"a free key is saved on Save: %s, '%s'" % [keys.command_for(InputBindings.PLAY, ctrl_f11), dialog.note.text])

	dialog.new_entry()
	dialog.start_capture()
	var placed := InputEventKey.new()
	placed.pressed = true
	placed.physical_keycode = KEY_F7
	await send_key(placed)
	check(dialog.input_field.text == "F7", "a key with only its place is read by it: '%s'" % dialog.input_field.text)
	dialog.start_capture()
	var nameless := InputEventKey.new()
	nameless.pressed = true
	await send_key(nameless)
	check(dialog.capturing and dialog.note.text.contains("no name"), "a key with no name is said so, and the capture waits: '%s'" % dialog.note.text)
	await key("F8")
	check(not dialog.capturing and dialog.input_field.text == "F8", "and takes the next key")
	dialog.close()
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
		print("PASS: a built-in key is taken at once and marked, the player's own asks first, Reset brings the built-in back and F5 opens the door in play")
	end_test(1 if failed else 0)
