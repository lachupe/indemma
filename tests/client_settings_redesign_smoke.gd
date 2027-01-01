# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

var ROOT: String = "user://client_settings_redesign_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	run.call_deferred()

func typed(line: String) -> void:
	app.console.submit(line)

func row_named(dialog: KeysDialog, named: String) -> int:
	return dialog.shown.find_custom(func(row: Array) -> bool: return str(row[0]) == named)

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
	var tester: Dictionary = app.profiles.create({"name": "Arwen", "side": "free", "race": "elf", "class": "mage"})
	var alt: Dictionary = app.profiles.create({"name": "Elrond", "side": "free", "race": "elf", "class": "mage"})
	app.profiles_controller.apply_profile(tester)
	await settle()

	check(SetupPage.USE == "Use starter setup" and not SetupPage.USE.contains("Azazello"),
		"SetupPage uses generic starter label: '%s'" % SetupPage.USE)

	app.commands.open_dialog()
	await settle(2)
	var settings: SettingsWindow = app.main_menu.settings
	var dialog: KeysDialog = app.commands.dialog
	var engine: CommandEngine = app.commands.engine

	settings.show_category(SettingsWindow.INTERFACE)
	settings.fit_categories(800.0)
	check(settings.rail_frame.visible and not settings.selector.visible,
		"non-Client Settings tab keeps Settings rail visible at 800 px")
	settings.show_category(SettingsWindow.CLIENT)
	settings.fit_categories(800.0)
	check(not settings.rail_frame.visible and settings.selector.visible,
		"Client Settings auto-collapses Settings rail to top selector below 960 px")
	settings.fit_categories(1100.0)
	check(settings.rail_frame.visible and not settings.selector.visible,
		"Client Settings restores Settings rail at 1100 px")

	dialog.show_tab("actions")
	await settle()
	var list_in_actions: bool = dialog.shown.any(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]).begins_with("list|"))
	check(not list_in_actions, "Actions tab contains no #list entries")

	dialog.show_tab("vars")
	await settle()
	var list_in_vars: bool = dialog.shown.any(func(row: Array) -> bool: return str(row[1]) == "list" and str(row[0]) == "cast")
	check(list_in_vars, "Variables & Lists tab owns shipped #list entries (cast)")

	dialog.new_entry()
	dialog.var_kind_picker.select(0)
	dialog.var_kind_picker.item_selected.emit(0)
	dialog.layer_picker.select(0)
	dialog.input_field.text = "keep_me"
	dialog.command_field.text = "value1"
	dialog.save_entry()
	await settle()
	dialog.session_only_box.button_pressed = true
	check(dialog.move_layer_button.disabled, "Move layer disables when Session only is ticked")
	dialog.move_layer_entry()
	await settle()
	check(engine.core.vars.get("keep_me", "") == "value1",
		"move_layer_entry does not drop saved #var when Session only is ticked")
	dialog.session_only_box.button_pressed = false

	dialog.new_entry()
	dialog.var_kind_picker.select(0)
	dialog.var_kind_picker.item_selected.emit(0)
	dialog.session_only_box.button_pressed = true
	dialog.input_field.text = "temp_loot"
	dialog.command_field.text = "chest"
	dialog.save_entry()
	await settle()
	check(engine.vars.get("temp_loot", "") == "chest" and not engine.core.vars.has("temp_loot") and not engine.character.vars.has("temp_loot"),
		"Session only #var sets live value without saving to core or character files")

	dialog.new_entry()
	dialog.var_kind_picker.select(1)
	dialog.var_kind_picker.item_selected.emit(1)
	dialog.input_field.text = "stances"
	dialog.command_field.text = "onlyone"
	dialog.check_syntax()
	check(not dialog.problems.is_empty() and dialog.save_button.disabled,
		"Cycle list validation requires at least two comma-separated options")
	dialog.command_field.text = "normal, defensive, aggressive"
	dialog.check_syntax()
	check(dialog.problems.is_empty(), "Valid cycle list checks clean")
	dialog.save_entry()
	await settle()
	check(engine.character.lists.get("stances", "") == "normal, defensive, aggressive",
		"Cycle list saves cleanly into character profile: '%s'" % engine.character.lists.get("stances", ""))
	dialog.var_kind_picker.select(0)
	dialog.remove_entry()
	await settle()
	check(not engine.character.lists.has("stances"), "Deleting cycle list drops picked #list even if kind picker changed")

	dialog.set_builtin_vars_open(true)
	await settle()
	check(dialog.builtin_vars_panel.visible and dialog.builtin_vars_panel.get_child_count() >= 10,
		"Built-in & Live Variables panel lists built-in game variables")

	dialog.show_tab("gags")
	await settle()
	dialog.new_entry()
	dialog.line_rule_form.set_kind("mark")
	dialog.line_rule_form.label_field.text = "crit"
	dialog.input_field.text = "^$1 strikes you hard!"
	dialog.line_rule_form.update_parts(dialog.input_field.text)
	dialog.line_rule_form.colour_picker.select(1)
	dialog.line_rule_form.bold_box.button_pressed = true
	dialog.line_rule_form.attention_picker.select(2)
	dialog.line_rule_form.sample_field.text = "Orc strikes you hard!"
	dialog.line_rule_form.update_sample(dialog.input_field.text, engine.fates)
	check(dialog.line_rule_form.sample_result.text.begins_with("Matches"),
		"LineRuleForm sample tester confirms match: '%s'" % dialog.line_rule_form.sample_result.text)
	dialog.save_entry()
	await settle()
	var mark_rules: Array[Dictionary] = engine.rules_of("mark")
	check(mark_rules.any(func(r: Dictionary) -> bool: return str(r.get("label", "")) == "crit" and bool(r.get("bold", false))),
		"Structured Mark line rule saves cleanly through LineRuleForm")

	dialog.new_entry()
	dialog.line_rule_form.set_kind("level")
	dialog.input_field.text = "^The wind whispers"
	dialog.line_rule_form.level_picker.select(dialog.line_rule_form.level_picker.get_item_index(8))
	dialog.save_entry()
	await settle()
	check(engine.rules_of("level").any(func(r: Dictionary) -> bool: return str(r.get("pattern", "")) == "^The wind whispers" and int(r.get("level", 0)) == 8),
		"Structured Level line rule saves cleanly through LineRuleForm")

	dialog.new_entry()
	dialog.line_rule_form.set_kind("level")
	dialog.input_field.text = "^Muted spam"
	dialog.line_rule_form.level_picker.select(dialog.line_rule_form.level_picker.get_item_index(0))
	dialog.save_entry()
	await settle()
	var lvl0_idx: int = row_named(dialog, "^Muted spam")
	check(lvl0_idx >= 0, "Structured Level 0 rule saved and listed")
	if lvl0_idx >= 0:
		dialog.pick(lvl0_idx)
		check(dialog.line_rule_form.level_picker.get_selected_id() == 0 and dialog.line_rule_form.build_line("^Muted spam", "") == "#level ^Muted spam=0",
			"Level 0 round-trips cleanly through LineRuleForm without clamping to 1")
		dialog.line_rule_form.set_kind("mark")
		dialog.line_rule_form.label_field.text = "changed"
		dialog.remove_entry()
		await settle()
		check(not engine.rules_of("level").any(func(r: Dictionary) -> bool: return str(r.get("pattern", "")) == "^Muted spam"),
			"Delete on Line Rules removes the picked rule even if form kind/label were edited")

	dialog.new_entry()
	dialog.line_rule_form.set_kind("reaction")
	dialog.input_field.text = "comm.tell"
	dialog.line_rule_form.zone_picker.select(Reactions.ZONES.find(Reactions.TOAST) + 1)
	dialog.line_rule_form.sound_field.text = "off"
	dialog.save_entry()
	await settle()
	check(engine.rules_of("reaction").any(func(r: Dictionary) -> bool: return str(r.get("pattern", "")) == "comm.tell" and str(r.get("zone", "")) == Reactions.TOAST),
		"Structured Reaction line rule saves cleanly through LineRuleForm")

	dialog.new_entry()
	dialog.line_rule_form.set_kind("reaction")
	dialog.input_field.text = "combat.flee"
	dialog.save_entry()
	await settle()
	check(engine.rules_of("reaction").any(func(r: Dictionary) -> bool: return str(r.get("pattern", "")) == "combat.flee"),
		"Structured Reaction with default options writes valid #reaction ID on")

	dialog.new_entry()
	dialog.line_rule_form.set_kind("reaction")
	dialog.input_field.text = "comm.say"
	dialog.line_rule_form.level_picker.select(dialog.line_rule_form.level_picker.get_item_index(0))
	dialog.save_entry()
	await settle()
	var say_idx: int = row_named(dialog, "comm.say")
	check(say_idx >= 0, "Reaction with level=0 saved and listed")
	if say_idx >= 0:
		dialog.pick(say_idx)
		check(dialog.line_rule_form.level_picker.get_selected_id() == 0 and dialog.line_rule_form.build_line("comm.say", "").contains("level=0"),
			"Reaction level=0 round-trips cleanly through load_rule and build_line")

	dialog.set_line_filter("mark")
	check(dialog.shown.all(func(row: Array) -> bool: return str(row[1]) == "mark") and not dialog.shown.is_empty(),
		"Line Rules mark filter shows marks only")
	dialog.set_line_filter("all")

	var log_dlg: LogSettingsDialog = app.session_controller.log_settings
	log_dlg.open()
	await settle()
	check(log_dlg.controls.has("manage_line_rules"), "LogSettingsDialog offers Manage in Client Settings button")
	(log_dlg.controls["manage_line_rules"] as Button).pressed.emit()
	await settle()
	check(not log_dlg.visible and settings.visible and dialog.tab == "gags",
		"Manage in Client Settings opens Client Settings on Line Rules")

	dialog.show_tab("actions")
	await settle()
	dialog.new_entry()
	dialog.action_label_field.text = "healme"
	dialog.action_enabled_box.button_pressed = true
	dialog.input_field.text = "^$1 hits you for &2!"
	dialog.command_field.text = "cast 'cure serious'"
	dialog.action_sample_field.text = "Orc hits you for massive damage!"
	dialog.update_action_sample()
	check(dialog.action_sample_result.text.begins_with("Matches") and dialog.action_sample_result.text.contains("$1=Orc"),
		"Action sample tester matches and displays captures: '%s'" % dialog.action_sample_result.text)
	dialog.save_entry()
	await settle()
	check(engine.effective_actions().any(func(a: Dictionary) -> bool: return str(a.get("label", "")) == "healme"),
		"Action with separate Label field saves cleanly")
	dialog.action_slot_button.pressed.emit()
	await settle()
	check(dialog.tab == "slots" and dialog.slots_page.command_field.text == "#action !healme",
		"Put switch on Slot opens Slots & Quick prefilled with #action !healme")

	dialog.show_tab("actions")
	await settle()
	typed("#event >enter room=#status $event.name")
	await settle()
	dialog.refresh()
	var raw_evt_idx: int = dialog.shown.find_custom(func(r: Array) -> bool: return bool(r[RuleRows.INFO]["raw"]))
	check(raw_evt_idx >= 0, "Raw #event line listed on Actions tab")
	if raw_evt_idx >= 0:
		dialog.pick(raw_evt_idx)
		check(dialog.raw_line and dialog.duplicate_button.disabled, "Duplicate is disabled on raw #event lines")
		dialog.duplicate_entry()
		check(dialog.raw_line, "duplicate_entry refuses raw lines without switching to structured mode")

	dialog.show_tab("aliases")
	await settle()
	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "fb"
	dialog.command_field.text = "cast 'fireball' $1\nlook"
	dialog.alias_args_field.text = "orc"
	dialog.update_alias_preview()
	check(dialog.alias_preview_label.text == "Sends: cast 'fireball' orc ; look",
		"Alias expansion preview expands arguments accurately: '%s'" % dialog.alias_preview_label.text)
	dialog.save_entry()
	await settle()
	typed("#bind -char F7=fb")
	await settle()
	dialog.pick(row_named(dialog, "fb"))
	check(dialog.alias_usage_label.text.contains("F7"),
		"Alias usage back-links report bindings using the alias: '%s'" % dialog.alias_usage_label.text)
	dialog.alias_slot_button.pressed.emit()
	await settle()
	check(dialog.tab == "slots" and dialog.slots_page.command_field.text == "fb",
		"Assign to Slot pre-selects the alias in Slots & Quick")
	dialog.show_tab("aliases")
	await settle()
	dialog.pick(row_named(dialog, "fb"))
	dialog.alias_bind_button.pressed.emit()
	await settle()
	check(dialog.tab == "bindings" and dialog.command_field.text == "fb",
		"Bind Key jumps to Bindings with the alias pre-filled")
	dialog.show_tab("aliases")
	await settle()
	dialog.pick(row_named(dialog, "fb"))

	dialog.new_entry()
	dialog.layer_picker.select(0)
	dialog.input_field.text = "aaa_first"
	dialog.command_field.text = "look"
	dialog.mark_dirty()
	var fb_before: int = row_named(dialog, "fb")
	dialog.request_pick(fb_before)
	check(dialog.dirty_bar.visible, "request_pick shows dirty bar when switching away from dirty draft")
	dialog.save_and_continue()
	await settle()
	check(engine.core.aliases.has("aaa_first") and dialog.input_field.text == "fb",
		"save_and_continue saves draft and picks intended row even after re-sort: '%s'" % dialog.input_field.text)

	dialog.duplicate_entry()
	check(dialog.detail_title.text == "Duplicate alias" and dialog.input_field.text == "fb" and dialog.is_dirty(),
		"Duplicate clones the picked rule into a dirty new draft")
	dialog.tabs.current_tab = KeysDialog.TABS.find("bindings")
	check(dialog.dirty_bar.visible and dialog.tab == "aliases" and dialog.tabs.current_tab == KeysDialog.TABS.find("aliases"),
		"Dirty-state guard intercepts TabBar tab_changed and displays Discard/Save strip")
	dialog.discard_and_continue()
	await settle()
	check(not dialog.dirty_bar.visible and dialog.tab == "bindings",
		"Discard completes pending tab switch")

	dialog.show_tab("aliases")
	await settle()
	dialog.pick(row_named(dialog, "fb"))
	check(engine.core.aliases.has("fb") and not engine.character.aliases.has("fb"), "fb starts in core")
	dialog.move_layer_entry()
	await settle()
	check(not engine.core.aliases.has("fb") and engine.character.aliases.has("fb"),
		"Move to Character atomically transfers alias without leaving shadow in core")
	dialog.move_layer_entry()
	await settle()
	check(engine.core.aliases.has("fb") and not engine.character.aliases.has("fb"),
		"Move to Core atomically transfers alias back from character to core")

	typed("#alias clash=look")
	typed("#alias -char clash=score")
	await settle()
	dialog.refresh()
	var clash_idx: int = dialog.shown.find_custom(func(r: Array) -> bool: return str(r[0]) == "clash" and str(r[3]) == "core")
	if clash_idx < 0:
		dialog.overridden_box.button_pressed = true
		dialog.refresh()
		clash_idx = dialog.shown.find_custom(func(r: Array) -> bool: return str(r[0]) == "clash" and str(r[3]) == "core")
	dialog.pick(clash_idx)
	dialog.move_layer_entry()
	await settle()
	check(engine.core.aliases.get("clash", "") == "look" and engine.character.aliases.get("clash", "") == "score",
		"Move to Character refuses collision without losing source alias")
	dialog.overridden_box.button_pressed = false
	dialog.refresh()

	dialog.show_tab("bindings")
	await settle()
	check(dialog.context_picker.get_item_text(InputBindings.CONTEXTS.find(InputBindings.PLAY)) == "Play",
		"Bindings context picker uses human-readable labels: '%s'" % dialog.context_picker.get_item_text(InputBindings.CONTEXTS.find(InputBindings.PLAY)))
	var resolved_f1: String = RuleHelpers.resolve_binding_command("#slot 1", dialog.slots_page.rows)
	check(resolved_f1.contains("→"), "Resolved #slot command shows live slot label: '%s'" % resolved_f1)

	dialog.new_entry()
	dialog.command_field.text = "say test"
	var before_f6: String = engine.binding("play", "F6")
	dialog.take("F6")
	check(dialog.input_field.text == "F6" and engine.binding("play", "F6") == before_f6 and dialog.is_dirty(),
		"Press capture fills input without silently auto-saving")

	dialog.physical_box.button_pressed = true
	check(dialog.input_field.text == "Physical F6", "Physical checkbox toggles Physical prefix: '%s'" % dialog.input_field.text)
	dialog.physical_box.button_pressed = false
	check(dialog.input_field.text == "F6", "Unticking Physical removes Physical prefix: '%s'" % dialog.input_field.text)

	dialog.input_field.text = "Ctrl+F6"
	dialog.sync_physical_box()
	dialog.physical_box.button_pressed = true
	check(dialog.input_field.text == "Ctrl+Physical F6" and InputBindings.parse_chord(dialog.input_field.text) != null,
		"Physical puts Physical before key token on modified chords: '%s'" % dialog.input_field.text)
	dialog.physical_box.button_pressed = false
	check(dialog.input_field.text == "Ctrl+F6", "Unticking Physical strips Physical from modified chord: '%s'" % dialog.input_field.text)

	dialog.start_combo_capture()
	var key_w := InputEventKey.new()
	key_w.keycode = KEY_W
	key_w.physical_keycode = KEY_W
	key_w.pressed = true
	var key_r := InputEventKey.new()
	key_r.keycode = KEY_R
	key_r.physical_keycode = KEY_R
	key_r.pressed = true
	Input.parse_input_event(key_w)
	await settle(2)
	Input.parse_input_event(key_r)
	await settle(2)
	check(dialog.input_field.text == "W+R" and not dialog.capturing and dialog.physical_box.disabled,
		"Combo capture records two-key chord W+R and disables Physical: '%s'" % dialog.input_field.text)

	dialog.mouse_btn_picker.select(3)
	dialog.mouse_target_picker.select(0)
	dialog.apply_mouse_builder()
	check(dialog.input_field.text == "Middle" and InputBindings.parse("Middle") != null,
		"Mouse/World builder composes valid 'Middle': '%s'" % dialog.input_field.text)

	dialog.mouse_btn_picker.select(2)
	dialog.mouse_target_picker.select(3)
	dialog.apply_mouse_builder()
	check(dialog.input_field.text == "Right on item",
		"Mouse/World builder composes 'Right on item': '%s'" % dialog.input_field.text)

	app.main_menu.open_keymap()
	await settle()
	var overlay: KeymapOverlay = app.main_menu.keymap
	var f7_cap: KeymapOverlay.Cap = (overlay.cap_by_id["F7"] as Array)[0]
	overlay.pick_cap(f7_cap)
	await settle()
	check(overlay.bar_edit_button.visible and overlay.bar_edit_button.text.contains("F7"),
		"KeymapOverlay shows contextual Edit button for pinned key: '%s'" % overlay.bar_edit_button.text)
	overlay.bar_edit_button.pressed.emit()
	await settle()
	check(not overlay.visible and dialog.tab == "bindings" and dialog.input_field.text == "F7",
		"Clicking Edit key in KeymapOverlay jumps straight to that key in Bindings: '%s'" % dialog.input_field.text)

	dialog.open_files_popup()
	await settle()
	check(dialog.files_popup.visible and dialog.files_popup.list_box.get_child_count() >= 2,
		"Files & Includes popup displays active config layers")
	dialog.files_popup.hide()

	var alt_loaded: Dictionary = app.profiles.load_profile(str(alt["slug"]))
	app.profiles.set_field_now(alt_loaded, "slots", {Store.plays_of(alt_loaded): {"skills": ["Kill", "kick", "bash", "rescue", "Open", "Close"]}})
	app.commands.copy_character_slots("Elrond", "Arwen")
	var arwen_after: Dictionary = app.profiles.load_profile(str(tester["slug"]))
	check(TypedRead.dict(TypedRead.dict(arwen_after, "slots"), Store.plays_of(arwen_after)).get("skills", []) == ["Kill", "kick", "bash", "rescue", "Open", "Close"],
		"copy_character_slots copies action bar slots between characters under destination plays_of key")

	settings.close()
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: Client Settings tabs redesign: Line Rules, Actions, Aliases, Variables & Lists, Bindings, two-way Keymap, Footer")
	end_test(1 if failed else 0)
