# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_settings_redesign_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: MapExplorer
var link: OfflineLink

func _initialize() -> void:
	run.call_deferred()

func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for name: String in DirAccess.get_directories_at(path):
		wipe(path.path_join(name))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)

func make_key(code: Key, pressed: bool, ctrl: bool = false, alt: bool = false, shift: bool = false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.ctrl_pressed = ctrl
	ev.alt_pressed = alt
	ev.shift_pressed = shift
	return ev

func make_mouse(btn: MouseButton, pressed: bool, pos: Vector2, shift: bool = false, double_click: bool = false) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	ev.pressed = pressed
	ev.shift_pressed = shift
	ev.double_click = double_click
	ev.position = pos
	ev.global_position = pos
	return ev

func run() -> void:
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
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
	var hero: Dictionary = app.profiles.create({"name": "Aran", "side": "free", "race": "elf", "class": "mage"})
	app.profiles_controller.apply_profile(hero)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)

	await check_engine_mouse_upgrades()
	await check_promoted_rail_and_log()
	await check_safe_capture_and_combos()
	await check_mouse_capture_and_conflicts()
	await check_aliases_actions_line_rules()
	await check_variables_files_dirty_guard()
	await check_keymap_overlay_upgrades()

	app.queue_free()
	await settle(2)
	wipe(ROOT)
	if not failed:
		print("PASS: client_settings_redesign_smoke")
	end_test(1 if failed else 0)

func check_engine_mouse_upgrades() -> void:
	var b := InputBindings.new()
	check(InputBindings.key_of("global:Mouse 4") == "global|Mouse 4", "global:Mouse 4 parses")
	check(InputBindings.key_of("global:Shift+Wheel Up") == "global|Shift+Wheel Up", "global:Shift+Wheel Up parses")
	check(InputBindings.parse("hold:Mouse 4") != null, "hold:Mouse 4 parses")
	check(InputBindings.parse("release:Mouse 5") != null, "release:Mouse 5 parses")
	check(InputBindings.parse("Double Mouse 4") != null, "Double Mouse 4 parses")
	check(InputBindings.parse("Double Mouse 5") != null, "Double Mouse 5 parses")
	check(InputBindings.parse("Wheel Left") != null and InputBindings.parse("Wheel Right") != null, "Wheel Left/Right parse")
	check(not b.refusal(InputBindings.key_of("global:Mouse Left"), "look").is_empty(), "plain global:Mouse Left is refused")
	check(not b.refusal(InputBindings.key_of("global:Mouse Right"), "look").is_empty(), "plain global:Mouse Right is refused")
	check(not b.refusal(InputBindings.key_of("global:Double Left"), "look").is_empty(), "global:Double Left is refused to protect GUI selection")
	check(b.refusal(InputBindings.key_of("global:Mouse 4"), "look").is_empty(), "global:Mouse 4 is allowed")
	check(b.refusal(InputBindings.key_of("global:Shift+Wheel Up"), "look").is_empty(), "global:Shift+Wheel Up is allowed")
	check(b.refusal(InputBindings.key_of("hold:Mouse 4"), "look").is_empty(), "hold:Mouse 4 is allowed")
	check(b.refusal(InputBindings.key_of("release:Mouse 5"), "look").is_empty(), "release:Mouse 5 is allowed")

	app.commands.run("#bind global:Mouse 4=say gmouse4")
	app.commands.run("#bind release:Mouse 5=say relmouse5")
	app.commands.run("#bind hold:Mouse 5=#aim flee")
	var cover := PanelContainer.new()
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.position = Vector2.ZERO
	cover.size = Vector2(120.0, 120.0)
	app.hud.add_child(cover)
	await settle(1)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(20.0, 20.0)
	motion.global_position = Vector2(20.0, 20.0)
	Input.parse_input_event(motion)
	await settle(1)
	link.sent.clear()
	var g4_down := make_mouse(MOUSE_BUTTON_XBUTTON1, true, Vector2(20.0, 20.0))
	check(app.commands.mouse(g4_down), "global:Mouse 4 fires even when HUD covers pointer")
	check(link.sent.has("say gmouse4"), "global:Mouse 4 ran its command: %s" % [link.sent])
	cover.queue_free()
	await settle(1)
	motion.position = Vector2(600.0, 350.0)
	motion.global_position = Vector2(600.0, 350.0)
	Input.parse_input_event(motion)
	await settle(1)
	link.sent.clear()
	app.console.input.grab_focus()
	await settle(1)
	var m5_down := make_mouse(MOUSE_BUTTON_XBUTTON2, true, Vector2(600.0, 350.0))
	var m5_up := make_mouse(MOUSE_BUTTON_XBUTTON2, false, Vector2(600.0, 350.0))
	check(app.commands.mouse(m5_down), "hold:Mouse 5 taken on press even when console had focus")
	await settle(2)
	check(app.commands.has_mouse_holds() and app.input_controller.flee_held(),
		"hold:Mouse 5=#aim flee stays active across frames after releasing console focus")
	check(app.commands.mouse(m5_up), "release:Mouse 5 taken on release")
	check(not app.commands.has_mouse_holds() and link.sent.has("say relmouse5"),
		"release:Mouse 5 ends hold and runs release command: %s" % [link.sent])
	app.commands.run("#unbind global:Mouse 4")
	app.commands.run("#unbind hold:Mouse 5")
	app.commands.run("#unbind release:Mouse 5")
	await settle()

func check_promoted_rail_and_log() -> void:
	app.main_menu.open_settings(SettingsWindow.LOG)
	await settle(2)
	var settings: SettingsWindow = app.main_menu.settings
	var log_page: LogSettingsDialog = app.main_menu.log_page
	check(settings.visible and settings.current() == SettingsWindow.LOG and log_page != null and log_page.is_visible_in_tree(),
		"Settings › Log & Transcript embeds LogSettingsDialog visibly")
	var jump_btn: Button = log_page.find_child("ManageLineRules", true, false) as Button
	check(jump_btn != null and jump_btn.is_visible_in_tree(), "Log & Transcript has Manage all line rules button")
	if jump_btn != null:
		jump_btn.pressed.emit()
		await settle(2)
		check(settings.current() == SettingsWindow.LINE_RULES and app.commands.line_rules_page.is_visible_in_tree(),
			"Manage all line rules jumps straight to Gags, Marks & Reactions")
		settings.open(SettingsWindow.LOG)
		await settle(2)
		check(log_page.is_visible_in_tree(), "returning to Settings › Log & Transcript stays visible and non-blank")

func check_safe_capture_and_combos() -> void:
	var settings: SettingsWindow = app.main_menu.settings
	settings.open(SettingsWindow.BINDINGS)
	await settle(2)
	var page: BindingsPage = app.commands.bindings_page
	page.new_entry()
	page.capture.start_capture()
	check(page.capture.capturing and page.capture.bind_esc_button.visible, "capture starts and shows Bind Esc button")
	Input.parse_input_event(make_key(KEY_ESCAPE, true))
	await settle(2)
	Input.parse_input_event(make_key(KEY_ESCAPE, false))
	await settle(2)
	check(not page.capture.capturing and page.capture.current_text().is_empty(), "Esc cancels key capture safely without binding Escape")

	page.capture.start_capture()
	page.capture.bind_esc_button.pressed.emit()
	await settle(1)
	check(not page.capture.capturing and page.capture.current_text() == "Escape", "Bind Esc button explicitly sets Escape")

	page.capture.set_input_text("")
	page.capture.start_capture()
	Input.parse_input_event(make_mouse(MOUSE_BUTTON_LEFT, true, Vector2(2.0, 2.0)))
	await settle(2)
	check(not page.capture.capturing and page.capture.current_text().is_empty(), "outside click cancels capture instead of binding Mouse Left")

	page.capture.start_capture()
	Input.parse_input_event(make_key(KEY_ALT, true, false, true))
	await settle(1)
	Input.parse_input_event(make_key(KEY_ALT, false, false, false))
	await settle(2)
	check(not page.capture.capturing and page.capture.current_text() == "Alt", "tapping a bare modifier captures Alt: '%s'" % page.capture.current_text())

	page.capture.start_capture()
	Input.parse_input_event(make_key(KEY_W, true))
	await settle(1)
	Input.parse_input_event(make_key(KEY_E, true))
	await settle(1)
	Input.parse_input_event(make_key(KEY_E, false))
	await settle(1)
	Input.parse_input_event(make_key(KEY_W, false))
	await settle(2)
	check(not page.capture.capturing and page.capture.current_text() == "W+E", "hold W + tap E captures W+E combo: '%s'" % page.capture.current_text())
	check(page.combo_banner.visible and page.combo_banner.text.contains("W") and page.combo_banner.text.contains("release"),
		"combo shows live on-release banner keeping W bound: '%s'" % page.combo_banner.text)

	page.capture.set_input_text("F5")
	page.capture.physical_box.button_pressed = true
	await settle(1)
	check(page.capture.current_text() == "Physical F5", "By position toggles Physical prefix: '%s'" % page.capture.current_text())
	page.capture.physical_box.button_pressed = false
	await settle(1)
	check(page.capture.current_text() == "F5", "turning By position off removes Physical prefix: '%s'" % page.capture.current_text())

func check_mouse_capture_and_conflicts() -> void:
	var page: BindingsPage = app.commands.bindings_page
	page.new_entry()
	page.capture.set_mode(KeyCaptureControl.MODE_MOUSE)
	await settle(1)
	page.capture.mouse_pad.set_armed(true)
	var pad_pos: Vector2 = root.get_final_transform() * page.capture.mouse_pad.get_global_rect().get_center()
	Input.parse_input_event(make_mouse(MOUSE_BUTTON_WHEEL_UP, true, pad_pos, true))
	await settle(1)
	check(page.capture.current_text() == "Shift+Wheel Up", "MouseRecordPad records Shift+Wheel Up: '%s'" % page.capture.current_text())
	page.capture.mouse_button_picker.select(0)
	page.capture.mouse_button_picker.item_selected.emit(0)
	page.capture.mod_shift.button_pressed = false
	page.capture.double_box.button_pressed = true
	page.capture.target_picker.select(1)
	page.capture.target_picker.item_selected.emit(1)
	await settle(1)
	check(page.capture.current_text() == "Double Left on mob", "structured mouse controls compose Double Left on mob: '%s'" % page.capture.current_text())
	check(page.code_box.find_child("Chip_mob", true, false) != null, "mouse on mob surfaces $mob variable chip")

	app.commands.run("#bind -core Space=say spacepress")
	await settle()
	page.new_entry()
	page.capture.input_field.text = "Space"
	page.capture.input_field.text_changed.emit("Space")
	page.trigger_picker.select(3)
	page.trigger_picker.item_selected.emit(3)
	page.code_box.edit.text = "say spacehold"
	page.code_box.edit.text_changed.emit()
	await settle(1)
	check(page.conflict_banner.visible and page.conflict_banner.text.contains("spacepress"),
		"hold:Space warns live about press-slot collision with Space: '%s'" % page.conflict_banner.text)

	page.new_entry()
	page.capture.input_field.text = "F6"
	page.capture.input_field.text_changed.emit("F6")
	page.context_picker.select(1)
	page.context_picker.item_selected.emit(1)
	page.code_box.edit.text = "say globalf6"
	page.code_box.edit.text_changed.emit()
	await settle(1)
	check(page.combo_banner.visible and page.combo_banner.text.contains("ahead of Play"),
		"global:F6 warns that it shadows Play F6: '%s'" % page.combo_banner.text)
	app.commands.run("#unbind -core Space")

func check_aliases_actions_line_rules() -> void:
	var settings: SettingsWindow = app.main_menu.settings
	settings.open(SettingsWindow.ALIASES)
	await settle(2)
	var aliases: AliasesPage = app.commands.aliases_page
	aliases.new_entry()
	aliases.name_field.text = "hi"
	aliases.name_field.text_changed.emit("hi")
	aliases.code_box.edit.text = "tell $1 hello $2 ($0)"
	aliases.code_box.edit.text_changed.emit()
	aliases.test_args.text = "Kili friend"
	aliases.test_args.text_changed.emit("Kili friend")
	check(aliases.test_output.text.contains("tell Kili hello friend (Kili friend)"),
		"Aliases live preview expands $0/$1/$2: '%s'" % aliases.test_output.text)
	check(aliases.code_box.edit.code_completion_prefixes.has("#") and aliases.code_box.edit.code_completion_prefixes.has("$"),
		"CommandCodeBox enables # and $ autocomplete prefixes")
	check(aliases.code_box.var_button.is_visible_in_tree() and aliases.code_box.insert_button.is_visible_in_tree()
		and not aliases.code_box.help_card.visible, "CommandCodeBox shows + $var, + #client, and collapsed ? help")
	aliases.code_box.help_button.button_pressed = true
	aliases.code_box.help_button.pressed.emit()
	check(aliases.code_box.help_card.visible, "clicking ? opens inline command & variable quick help")
	aliases.code_box.help_button.button_pressed = false
	aliases.code_box.help_button.pressed.emit()

	settings.open(SettingsWindow.ACTIONS)
	await settle(2)
	var actions: ActionsPage = app.commands.actions_page
	actions.new_entry()
	actions.pattern_field.text = "^You feel hungry"
	actions.pattern_field.text_changed.emit("^You feel hungry")
	actions.test_line.text = "You feel hungry."
	actions.test_line.text_changed.emit("You feel hungry.")
	check(actions.test_result.text.contains("Matches"), "Actions live tester matches sample line: '%s'" % actions.test_result.text)
	actions.test_line.text = "You feel full."
	actions.test_line.text_changed.emit("You feel full.")
	check(actions.test_result.text.contains("Does not match"), "Actions live tester rejects non-matching line: '%s'" % actions.test_result.text)
	actions.type_picker.select(ActionsPage.TYPE_EVENT)
	actions.type_picker.item_selected.emit(ActionsPage.TYPE_EVENT)
	actions.label_field.text = "onroom"
	actions.label_field.text_changed.emit("onroom")
	actions.event_field.text = EventNames.ROOM
	actions.event_field.text_changed.emit(EventNames.ROOM)
	actions.code_box.edit.text = "#status $event.name"
	actions.code_box.edit.text_changed.emit()
	check(actions.code_box.find_child("Chip_event_name", true, false) != null, "room event surfaces $event.name chip")
	actions.save_entry()
	await settle()
	check(app.commands.engine.character.actions.values().any(func(a: Dictionary) -> bool: return str(a.get("label", "")) == "onroom"),
		"structured #event saved to character rules")

	settings.open(SettingsWindow.LINE_RULES)
	await settle(2)
	var rules: LineRulesPage = app.commands.line_rules_page
	check(rules.view_mode == LineRulesPage.VIEW_MINE and rules.shown.size() < 20,
		"Gags, Marks & Reactions defaults to My rules without 290-reaction flood: %d" % rules.shown.size())
	rules.set_view_mode(LineRulesPage.VIEW_SHIPPED)
	await settle(1)
	check(rules.shown.size() > 100 and rules.reaction_group_picker.visible,
		"Built-in reactions mode shows shipped reactions (%d) and group filter" % rules.shown.size())
	rules.set_view_mode(LineRulesPage.VIEW_MINE)
	await settle(1)
	rules.new_entry()
	rules.type_picker.select(LineRulesPage.TYPE_MARK)
	rules.type_picker.item_selected.emit(LineRulesPage.TYPE_MARK)
	rules.pattern_field.text = "^A troll arrives"
	rules.pattern_field.text_changed.emit("^A troll arrives")
	rules.colour_picker.select(1)
	rules.colour_picker.item_selected.emit(1)
	rules.bold_box.button_pressed = true
	rules.attention_picker.select(1)
	rules.attention_picker.item_selected.emit(1)
	rules.save_entry()
	await settle()
	check(app.commands.engine.character.actions.values().any(func(a: Dictionary) -> bool: return str(a.get("pattern", "")) == "^A troll arrives"),
		"structured #mark saved cleanly")

func check_variables_files_dirty_guard() -> void:
	var settings: SettingsWindow = app.main_menu.settings
	app.commands.engine.set_var("temp_mob", "uruk")
	settings.open(SettingsWindow.VARIABLES)
	await settle(2)
	var vars_page: VariablesPage = app.commands.variables_page
	var idx: int = vars_page.shown.find_custom(func(r: Array) -> bool: return str(r[0]) == "temp_mob")
	check(idx >= 0, "Variables lists session variable temp_mob")
	if idx >= 0:
		vars_page.pick(idx)
		check(vars_page.persist_button.visible, "Session variable offers Save as default")
		vars_page.persist_button.pressed.emit()
		await settle()
		check(app.commands.engine.character.vars.get("temp_mob", "") == "uruk",
			"Save as default persists temp_mob to character rules: '%s'" % app.commands.engine.character.vars.get("temp_mob", ""))
	check(not vars_page.ref_well.visible, "Built-in variables reference starts collapsed")
	vars_page.ref_toggle.pressed.emit()
	check(vars_page.ref_well.visible, "Built-in variables reference expands on click")

	settings.open(SettingsWindow.ALIASES)
	await settle(1)
	var aliases: AliasesPage = app.commands.aliases_page
	aliases.new_entry()
	aliases.name_field.text = "unsaved_alias"
	aliases.name_field.text_changed.emit("unsaved_alias")
	aliases.code_box.edit.text = "look"
	aliases.code_box.edit.text_changed.emit()
	check(aliases.shell.dirty, "editing marks RuleEditorShell dirty")
	aliases.shell.new_button.pressed.emit()
	check(aliases.shell.dirty_bar.visible, "clicking New while dirty opens inline dirty guard bar")
	aliases.shell.dirty_discard.pressed.emit()
	check(not aliases.shell.dirty and not aliases.shell.dirty_bar.visible and aliases.name_field.text.is_empty(),
		"Discard clears dirty state and proceeds to new entry")

	settings.open(SettingsWindow.FILES)
	await settle(2)
	var files: RulesFilesPage = app.commands.files_page
	check(files.export_button.is_visible_in_tree() and files.scripts_toggle.is_visible_in_tree(),
		"Files & Setup exposes Export and Player Scripts toggle")
	check(SetupPage.USE == "Use starter setup" and files.rules_choice.allow_slot_copy,
		"Setup uses generic starter label (ADR 0480) and Files enables action-bar slot copy")

	settings.open(SettingsWindow.VARIABLES)
	await settle(2)
	vars_page = app.commands.variables_page
	if not vars_page.ref_well.visible:
		vars_page.ref_toggle.pressed.emit()
		await settle(1)
	check(vars_page.ref_well.visible and vars_page.ref_values.has("selected") and vars_page.ref_values.has("effort")
		and "selected" in CommandCodeBox.BUILTIN_VARS and "effort" in CommandCodeBox.BUILTIN_VARS,
		"Variables reference and CommandCodeBox expose FEAT.942 selected and effort variables")
	app.commands.run("#var -core myvar=flask")
	await settle(1)
	vars_page.refresh()
	var mv_idx: int = vars_page.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "myvar" and str(row[3]) == "core")
	check(mv_idx >= 0 and not vars_page.shell.layer_picker.is_item_disabled(1), "core variable myvar appears and character layer is active")
	vars_page.pick(mv_idx)
	vars_page.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.character.vars.get("myvar", "") == "flask" and not app.commands.engine.core.vars.has("myvar"),
		"Move layer moves variable cleanly from Core to Character")
	app.commands.run("#unvar -char myvar")

	settings.open(SettingsWindow.ALIASES)
	await settle(2)
	aliases = app.commands.aliases_page
	app.commands.run("#alias -core myheal=say $selected $selected_kind")
	app.commands.run("#bind -core F6=myheal")
	await settle(1)
	aliases.refresh()
	var mh_idx: int = aliases.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "myheal")
	check(mh_idx >= 0, "new core alias myheal appears in AliasesPage")
	aliases.pick(mh_idx)
	check(aliases.usage_label.text.contains("F6"), "AliasesPage shows Used-by back-link for F6: %s" % aliases.usage_label.text)
	check(not aliases.test_output.text.contains("_kind"),
		"AliasesPage preview does not corrupt $selected_kind via $selected prefix: %s" % aliases.test_output.text)
	aliases.shell.duplicate_button.pressed.emit()
	check(aliases.shell.dirty and aliases.picked_key.is_empty() and aliases.name_field.text == "myheal",
		"Duplicate prepares a dirty copy of the picked alias")
	aliases.shell.set_dirty(false)
	aliases.pick(mh_idx)
	aliases.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.character.aliases.has("myheal") and not app.commands.engine.core.aliases.has("myheal"),
		"Move layer moves alias cleanly from Core to Character")
	aliases.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.core.aliases.has("myheal") and not app.commands.engine.character.aliases.has("myheal"),
		"Move layer moves alias back cleanly from Character to Core")
	aliases.assign_slot_button.pressed.emit()
	await settle(1)
	check(settings.current() == SettingsWindow.SLOTS, "Assign to Slot… jumps to Slots & Quick")
	settings.open(SettingsWindow.ALIASES)
	await settle(1)
	aliases.pick(aliases.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "myheal"))
	aliases.bind_key_button.pressed.emit()
	await settle(1)
	check(settings.current() == SettingsWindow.BINDINGS and app.commands.bindings_page.code_box.joined_commands() == "myheal",
		"Bind Key… jumps to BindingsPage pre-filled with the alias name")
	app.commands.run("#unalias -core myheal")
	app.commands.engine.reset_binding("play|F6")

	settings.open(SettingsWindow.ACTIONS)
	await settle(2)
	var actions: ActionsPage = app.commands.actions_page
	actions.new_entry()
	actions.label_field.text = "autoeat"
	actions.pattern_field.text = "^You are hungry"
	actions.code_box.set_text_silent("eat bread")
	actions.label_field.text_changed.emit("autoeat")
	check(actions.switch_bar.visible and actions.put_switch_button.is_visible_in_tree(),
		"ActionsPage shows Put switch on Slot… button when action has a label")
	actions.put_switch_button.pressed.emit()
	await settle(1)
	check(settings.current() == SettingsWindow.SLOTS and app.commands.slots_page.command_field.text == "#action !autoeat",
		"Put switch on Slot… jumps to Slots & Quick pre-filled with #action !autoeat")

	app.hud.skill_buttons.put(0, "escape")
	await settle(1)
	settings.open(SettingsWindow.BINDINGS)
	await settle(2)
	var bpage: BindingsPage = app.commands.bindings_page
	check(bpage.display_command("#slot 1", "bind").to_lower().contains("escape"),
		"BindingsPage resolves #slot 1 to slot label: %s" % bpage.display_command("#slot 1", "bind"))
	app.commands.run("#bind -core F7=say movebind")
	await settle(1)
	bpage.refresh()
	var f7_idx: int = bpage.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "F7" and str(row[3]) == "core")
	check(f7_idx >= 0, "F7 core binding appears in BindingsPage")
	bpage.pick(f7_idx)
	bpage.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.character.bindings.get("play|F7", "") == "say movebind"
		and not app.commands.engine.core.bindings.has("play|F7"),
		"Move layer moves F7 binding cleanly from Core to Character")
	app.commands.run("#bind -core press:F7=say slotclash")
	await settle(1)
	bpage.refresh()
	var f7_char_idx: int = bpage.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "F7" and str(row[3]).begins_with("character:"))
	check(f7_char_idx >= 0, "F7 character binding appears in BindingsPage")
	bpage.pick(f7_char_idx)
	bpage.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.core.bindings.get("play|press:F7", "") == "say slotclash"
		and app.commands.engine.character.bindings.get("play|F7", "") == "say movebind",
		"Move layer refuses to displace a same-slot press:F7 binding in Core")
	app.commands.engine.reset_binding("play|press:F7")
	await settle(1)
	bpage.refresh()
	f7_char_idx = bpage.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == "F7" and str(row[3]).begins_with("character:"))
	bpage.pick(f7_char_idx)
	bpage.shell.move_layer_button.pressed.emit()
	await settle(1)
	check(app.commands.engine.core.bindings.get("play|F7", "") == "say movebind"
		and not app.commands.engine.character.bindings.has("play|F7"),
		"Move layer moves F7 binding cleanly back from Character to Core without leaving silence override")
	app.commands.engine.reset_binding("play|F7")

func check_keymap_overlay_upgrades() -> void:
	app.commands.run("#bind -core F4=say coref4")
	await settle()
	var overlay := KeymapOverlay.new()
	overlay.bindings = app.hud.bindings
	root.add_child(overlay)
	await settle(1)
	overlay.open()
	await settle(1)
	check(overlay.cap_by_id.has("Mouse Wheel Left") and overlay.cap_by_id.has("Mouse Wheel Right"),
		"KeymapOverlay renders Wheel Left and Wheel Right caps")
	var f4_cap: KeymapOverlay.Cap = overlay.cap_by_id["F4"][0]
	check(f4_cap.custom, "KeymapOverlay marks core custom binding with custom dot")
	var jumped: Array[String] = []
	overlay.edit_requested_key.connect(func(k: String) -> void: jumped.append(k))
	overlay.pick_cap(f4_cap)
	overlay.edit_button.pressed.emit()
	check(jumped == ["F4"], "Edit bindings with pinned cap emits edit_requested_key('F4'): %s" % [jumped])
	jumped.clear()
	overlay.open()
	await settle(1)
	var mid_cap: KeymapOverlay.Cap = overlay.cap_by_id["Mouse Middle"][0]
	overlay.pick_cap(mid_cap)
	overlay.edit_button.pressed.emit()
	check(jumped == ["Middle"], "Edit bindings with Mouse Middle cap emits canonical 'Middle': %s" % [jumped])
	overlay.queue_free()
	app.commands.run("#unbind -core F4")
	app.main_menu.close_settings()
	await settle()
