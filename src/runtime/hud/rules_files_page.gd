class_name RulesFilesPage
extends VBoxContainer

signal file_asked(path: String)
signal asked(what: String)
signal rules_changed(character: String, words: String)
signal slots_copy_requested(from_character: String, to_character: String)
signal bindings_reset_asked

var engine: CommandEngine = null
var scripts_allowed: Callable
var set_scripts_allowed: Callable
var running_script_count: Callable
var stop_all_scripts: Callable
var character_label: String = ""
var user_root: String = ""
var class_id: String = ""
var race_id: String = ""
var other_labels: Dictionary = {}

var stack_list := VBoxContainer.new()
var include_list := VBoxContainer.new()
var include_layer := OptionButton.new()
var include_input := LineEdit.new()
var include_add := Button.new()
var reload_button := Button.new()
var reload_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var rules_choice := RulesChoice.new()
var reset_keys_button := Button.new()
var reset_confirm := VBoxContainer.new()
var reset_confirm_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var reset_keep := Button.new()
var reset_go := Button.new()
var reset_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var setup_button := Button.new()
var ai_button := Button.new()
var export_button := Button.new()
var scripts_toggle := CheckBox.new()
var scripts_list := VBoxContainer.new()
var _syncing_scripts: bool = false

func _init() -> void:
	name = "RulesFilesPage"
	add_theme_constant_override("separation", HudStyle.GAP_GROUP)

	var files_card := _make_card("Active Rule Files & Includes",
		"Precedence: built-in < Core < Character. Includes load where #include stands.")
	var files_body: VBoxContainer = files_card[1]
	stack_list.name = "LayerStack"
	stack_list.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	files_body.add_child(stack_list)
	var reload_row := HBoxContainer.new()
	reload_row.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(reload_button, "Reload files from disk", &"", func() -> void:
		asked.emit("reload")
		refresh())
	reload_button.name = "RulesReload"
	reload_row.add_child(reload_button)
	reload_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reload_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reload_row.add_child(reload_status)
	files_body.add_child(reload_row)
	files_body.add_child(HudStyle.rule())
	files_body.add_child(HudStyle.text("Included files", HudStyle.TINY_SIZE, &"text_dim"))
	include_list.name = "IncludesList"
	include_list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	files_body.add_child(include_list)
	var inc_add_row := HBoxContainer.new()
	inc_add_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	include_layer.name = "IncludeLayer"
	include_layer.add_item("Core")
	include_layer.add_item("Character")
	include_layer.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(include_layer)
	inc_add_row.add_child(include_layer)
	include_input.name = "IncludeName"
	include_input.placeholder_text = "include file name (e.g. warrior_pack)"
	include_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	include_input.add_theme_font_override(&"font", HudStyle.monospace())
	include_input.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	include_input.text_submitted.connect(func(_t: String) -> void: _add_include())
	inc_add_row.add_child(include_input)
	HudStyle.window_button(include_add, "+ Add include", &"", _add_include)
	include_add.name = "AddInclude"
	inc_add_row.add_child(include_add)
	files_body.add_child(inc_add_row)
	add_child(files_card[0])

	var starter_card := _make_card("Character Starter, Copy & Backups",
		"Switch starter, copy from another character, or restore a .bak backup. Graphics, Sound and HUD are untouched.")
	var starter_body: VBoxContainer = starter_card[1]
	rules_choice.allow_slot_copy = true
	rules_choice.changed.connect(func(ch: String, words: String) -> void:
		rules_changed.emit(ch, words)
		refresh())
	rules_choice.slots_copy_requested.connect(func(from_char: String, to_char: String) -> void:
		slots_copy_requested.emit(from_char, to_char))
	starter_body.add_child(rules_choice)
	starter_body.add_child(HudStyle.rule())
	var reset_row := HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", HudStyle.GAP)
	var reset_desc := HudStyle.text("Reset custom key & mouse bindings in Core and this character to built-in defaults.", HudStyle.SMALL_SIZE, &"text_dim")
	reset_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_row.add_child(reset_desc)
	HudStyle.window_button(reset_keys_button, "Reset bindings…", &"danger", _ask_reset_bindings)
	reset_keys_button.name = "ResetShippedKeys"
	reset_row.add_child(reset_keys_button)
	starter_body.add_child(reset_row)
	reset_confirm.name = "ResetConfirm"
	reset_confirm.visible = false
	reset_confirm.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	reset_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_confirm.add_child(reset_confirm_label)
	var reset_btns := HBoxContainer.new()
	reset_btns.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(reset_keep, "Keep them", &"", func() -> void: reset_confirm.visible = false)
	HudStyle.window_button(reset_go, "Reset them", &"danger", _confirm_reset_bindings)
	reset_btns.add_child(reset_keep)
	reset_btns.add_child(reset_go)
	reset_confirm.add_child(reset_btns)
	starter_body.add_child(reset_confirm)
	reset_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_status.visible = false
	starter_body.add_child(reset_status)
	add_child(starter_card[0])

	var import_card := _make_card("Import, Convert & Export",
		"Convert powwow, TinTin++, Mudlet or JMC configs with AI, run the starter wizard, or export all rules.")
	var import_body: VBoxContainer = import_card[1]
	var import_row := HFlowContainer.new()
	import_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	import_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	HudStyle.window_button(ai_button, "AI Setup & Convert…", &"primary", func() -> void: asked.emit("ai_docs"))
	ai_button.name = "AiSetup"
	HudStyle.window_button(setup_button, "Setup wizard…", &"", func() -> void: asked.emit("setup"))
	setup_button.name = "Setup"
	HudStyle.window_button(export_button, "Export rules to file", &"", func() -> void: asked.emit("export"))
	export_button.name = "ExportRules"
	import_row.add_child(ai_button)
	import_row.add_child(setup_button)
	import_row.add_child(export_button)
	import_body.add_child(import_row)
	add_child(import_card[0])

	var scripts_card := _make_card("Player Scripts (#script / #gd)",
		"Scripts run GDScript with full access to your computer account. Off until switched on.")
	var scripts_body: VBoxContainer = scripts_card[1]
	scripts_toggle.name = "PlayerScriptsToggle"
	scripts_toggle.text = "Allow player scripts in config/scripts/"
	scripts_toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(scripts_toggle)
	scripts_toggle.toggled.connect(_on_scripts_toggled)
	scripts_body.add_child(scripts_toggle)
	scripts_list.name = "ScriptsList"
	scripts_list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	scripts_body.add_child(scripts_list)
	add_child(scripts_card[0])

func _make_card(heading: String, subtitle: String) -> Array:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 12.0, true))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", HudStyle.GAP)
	card.add_child(col)
	HudStyle.group_heading(col, heading)
	var sub := HudStyle.text(subtitle, HudStyle.TINY_SIZE, &"text_dim")
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)
	return [card, col]

func bind(with_engine: CommandEngine, with_allowed: Callable, with_switch: Callable, with_running: Callable, with_stop: Callable,
		root_path: String, label: String, cls: String, race: String, labels: Dictionary) -> void:
	engine = with_engine
	scripts_allowed = with_allowed
	set_scripts_allowed = with_switch
	running_script_count = with_running
	stop_all_scripts = with_stop
	user_root = root_path
	character_label = label
	class_id = cls
	race_id = race
	other_labels = labels

func open() -> void:
	reset_confirm.visible = false
	refresh()
	if engine != null and not user_root.is_empty():
		rules_choice.show_for(user_root, engine.character.character, RuleRows.played_name(engine, character_label),
			class_id, race_id, other_labels)

func refresh() -> void:
	if engine == null:
		return
	var played: String = RuleRows.played_name(engine, character_label)
	var has_char: bool = not engine.character.character.is_empty()
	include_layer.set_item_disabled(1, not has_char)
	include_layer.set_item_text(1, played if has_char else "Character")
	if not has_char and include_layer.selected == 1:
		include_layer.select(0)
	_fill_stack(played, has_char)
	_fill_includes(played, has_char)
	_fill_scripts()

func _fill_stack(played: String, has_char: bool) -> void:
	for child: Node in stack_list.get_children():
		stack_list.remove_child(child)
		child.queue_free()
	var shipped_rules: int = 0
	for layer: InputProfile in engine.shipped:
		shipped_rules += layer.keys().size()
	_add_stack_row("1. Built-in (read-only)", "%d rules" % shipped_rules, "")
	_add_stack_row("2. Core (all characters)", "%d rules · core.txt" % engine.core.keys().size(), engine.tree.own_path(engine.core))
	if has_char:
		_add_stack_row("3. %s" % played, "%d rules · %s" % [engine.character.keys().size(), engine.tree.own_path(engine.character).get_file()],
			engine.tree.own_path(engine.character))
	else:
		_add_stack_row("3. Character", "No character played yet", "")

func _add_stack_row(title: String, detail_text: String, path: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	var lbl := HudStyle.text(title, HudStyle.SMALL_SIZE, &"text")
	lbl.custom_minimum_size.x = 170.0
	row.add_child(lbl)
	var info := HudStyle.text(detail_text, HudStyle.TINY_SIZE, &"text_dim")
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.clip_text = true
	row.add_child(info)
	if not path.is_empty():
		var copy_btn := HudStyle.window_button(null, "Copy path", &"", func() -> void: file_asked.emit(path))
		row.add_child(copy_btn)
	stack_list.add_child(row)

func _fill_includes(played: String, has_char: bool) -> void:
	for child: Node in include_list.get_children():
		include_list.remove_child(child)
		child.queue_free()
	var total: int = 0
	var targets: Array[Array] = [[engine.core, "Core", ""]]
	if has_char:
		targets.append([engine.character, played, "-char "])
	for pair: Array in targets:
		var layer: InputProfile = pair[0]
		var owner_label: String = str(pair[1])
		var flag: String = str(pair[2])
		for inc_name: String in layer.includes:
			if inc_name == ConfigTree.CORE:
				continue
			total += 1
			var inc_path: String = engine.tree.include_path(inc_name)
			var status_words: String = "Loaded" if not inc_path.is_empty() else "Missing"
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", HudStyle.GAP)
			var include_words: String = "#include " + inc_name
			var nm := HudStyle.text(include_words, HudStyle.SMALL_SIZE, &"accent")
			nm.add_theme_font_override(&"font", HudStyle.monospace())
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nm)
			row.add_child(HudStyle.text("%s · %s" % [owner_label, status_words], HudStyle.TINY_SIZE, &"good" if not inc_path.is_empty() else &"warning"))
			var rm := HudStyle.window_button(null, "Remove", &"", _remove_include.bind(flag, inc_name))
			row.add_child(rm)
			include_list.add_child(row)
	if total == 0:
		include_list.add_child(HudStyle.text("No #include files added yet.", HudStyle.TINY_SIZE, &"text_dim"))

func _add_include() -> void:
	if engine == null:
		return
	var inc_name: String = include_input.text.strip_edges().to_lower()
	if inc_name.is_empty():
		return
	var flag: String = "-char " if include_layer.selected == 1 and not include_layer.is_item_disabled(1) else ""
	engine.run("#include %s%s" % [flag, inc_name])
	if not engine.stopped():
		include_input.text = ""
		refresh()

func _remove_include(flag: String, inc_name: String) -> void:
	if engine == null:
		return
	engine.run("#uninclude %s%s" % [flag, inc_name])
	refresh()

func _ask_reset_bindings() -> void:
	var char_part: String = " and %s" % ConfigTree.character_path(user_root, engine.character.character).get_file() if engine != null and not engine.character.character.is_empty() else ""
	reset_confirm_label.text = "Every custom key & mouse binding will be removed from core.txt%s. Core bindings belong to all characters. Each file is backed up as .bak first." % char_part
	reset_confirm.visible = true

func _confirm_reset_bindings() -> void:
	reset_confirm.visible = false
	reset_keys_button.disabled = true
	bindings_reset_asked.emit()

func reset_done(words: String) -> void:
	reset_keys_button.disabled = false
	reset_status.text = words
	reset_status.visible = not words.is_empty()
	refresh()

func _on_scripts_toggled(on: bool) -> void:
	if _syncing_scripts or not set_scripts_allowed.is_valid():
		return
	set_scripts_allowed.call(on)
	_fill_scripts()

func _fill_scripts() -> void:
	for child: Node in scripts_list.get_children():
		scripts_list.remove_child(child)
		child.queue_free()
	if not scripts_allowed.is_valid():
		scripts_toggle.disabled = true
		return
	scripts_toggle.disabled = false
	_syncing_scripts = true
	scripts_toggle.set_pressed_no_signal(bool(scripts_allowed.call()))
	_syncing_scripts = false
	var running_count: int = int(running_script_count.call()) if running_script_count.is_valid() else 0
	if running_count == 0:
		scripts_list.add_child(HudStyle.text("No scripts running.", HudStyle.TINY_SIZE, &"text_dim"))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	var lbl := HudStyle.text("%d running %s" % [running_count, "script" if running_count == 1 else "scripts"], HudStyle.SMALL_SIZE, &"partial")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	row.add_child(HudStyle.window_button(null, "Stop all", &"danger", func() -> void:
		if stop_all_scripts.is_valid():
			stop_all_scripts.call()
		_fill_scripts()))
	scripts_list.add_child(row)
