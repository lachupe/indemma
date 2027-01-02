class_name LineRulesPage
extends VBoxContainer

signal file_asked(path: String)

const ALL_TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]
const VIEW_MINE: int = 0
const VIEW_SHIPPED: int = 1
const TYPE_GAG: int = 0
const TYPE_MARK: int = 1
const TYPE_LEVEL: int = 2
const TYPE_REACTION: int = 3
const ON_COL: int = 0

var engine: CommandEngine = null
var character_label: String = ""
var shown: Array[Array] = []
var picked_from: String = ""
var picked_key: String = ""
var view_mode: int = VIEW_MINE
var _syncing: bool = false
var _group_keys: PackedStringArray = []

var shell := RuleEditorShell.new()
var mode_mine_button := Button.new()
var mode_shipped_button := Button.new()
var mode_group := ButtonGroup.new()
var reaction_group_picker := OptionButton.new()
var type_row := HBoxContainer.new()
var type_picker := OptionButton.new()
var label_field := LineEdit.new()
var enabled_box := CheckBox.new()
var pattern_pane := VBoxContainer.new()
var pattern_field := LineEdit.new()
var test_line := LineEdit.new()
var test_result := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var level_row := HBoxContainer.new()
var level_picker := OptionButton.new()
var mark_pane := VBoxContainer.new()
var colour_picker := OptionButton.new()
var custom_hex := LineEdit.new()
var bold_box := CheckBox.new()
var attention_picker := OptionButton.new()
var part_kind_picker := OptionButton.new()
var part_value_field := LineEdit.new()
var reaction_pane := VBoxContainer.new()
var reaction_kind_field := LineEdit.new()
var reaction_default_note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var reaction_off_box := CheckBox.new()
var reaction_zone_picker := OptionButton.new()
var reaction_sound_field := LineEdit.new()
var reaction_level_picker := OptionButton.new()

func _init() -> void:
	name = "LineRulesPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(shell)
	shell.configure_columns(["On", "Pattern / Kind", "Effect", "From"], [0, 3, 2, 1], ON_COL)
	shell.reset_button.text = "Reset to built-in"

	HudStyle.window_button(mode_mine_button, "My rules", &"", func() -> void: set_view_mode(VIEW_MINE))
	mode_mine_button.name = "MyRulesMode"
	mode_mine_button.toggle_mode = true
	mode_mine_button.button_group = mode_group
	HudStyle.window_button(mode_shipped_button, "Built-in reactions", &"", func() -> void: set_view_mode(VIEW_SHIPPED))
	mode_shipped_button.name = "ShippedReactionsMode"
	mode_shipped_button.toggle_mode = true
	mode_shipped_button.button_group = mode_group
	shell.extra_bar.add_child(mode_mine_button)
	shell.extra_bar.add_child(mode_shipped_button)
	reaction_group_picker.name = "ReactionGroup"
	reaction_group_picker.visible = false
	reaction_group_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(reaction_group_picker)
	_populate_reaction_groups()
	reaction_group_picker.item_selected.connect(func(_i: int) -> void: refresh())
	shell.extra_bar.add_child(reaction_group_picker)
	mode_mine_button.set_pressed_no_signal(true)

	type_row.name = "LineRuleHead"
	type_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	type_picker.name = "LineRuleType"
	type_picker.add_item("Gag (hide from Log)")
	type_picker.add_item("Highlight / Mark")
	type_picker.add_item("Log Level (0–10)")
	type_picker.add_item("Client Reaction")
	type_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(type_picker)
	type_picker.item_selected.connect(_on_type_changed)
	type_row.add_child(type_picker)
	label_field.name = "LineRuleLabel"
	label_field.placeholder_text = "Optional label"
	label_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_field.add_theme_font_override(&"font", HudStyle.monospace())
	label_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	label_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	type_row.add_child(label_field)
	enabled_box.name = "LineRuleEnabled"
	enabled_box.text = "Enabled"
	enabled_box.button_pressed = true
	enabled_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(enabled_box)
	enabled_box.toggled.connect(func(_on: bool) -> void: _on_edited())
	type_row.add_child(enabled_box)
	shell.detail_body.add_child(type_row)

	pattern_pane.name = "LinePatternPane"
	pattern_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(pattern_pane)
	var pat_head := HBoxContainer.new()
	pat_head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	pat_head.add_child(HudStyle.text("Pattern (or kind ID for Level)", HudStyle.TINY_SIZE, &"text_dim"))
	var pat_gap := Control.new()
	pat_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pat_head.add_child(pat_gap)
	for token: String in ["^", "$1", "&1"]:
		var chip := HudStyle.window_button(null, token, &"", _insert_pattern.bind(token))
		chip.add_theme_font_override(&"font", HudStyle.monospace())
		pat_head.add_child(chip)
	pattern_pane.add_child(pat_head)
	pattern_field.name = "LinePattern"
	pattern_field.placeholder_text = "^Rain falls   or   comm.tell"
	pattern_field.add_theme_font_override(&"font", HudStyle.monospace())
	pattern_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	pattern_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	pattern_pane.add_child(pattern_field)

	level_row.name = "LevelRow"
	level_row.visible = false
	level_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	level_row.add_child(HudStyle.text("Log level:", HudStyle.SMALL_SIZE, &"text_dim"))
	level_picker.name = "LevelValue"
	level_picker.add_item("0 · Gagged")
	for lv: int in range(1, 11):
		level_picker.add_item(str(lv))
	level_picker.select(5)
	level_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(level_picker)
	level_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	level_row.add_child(level_picker)
	shell.detail_body.add_child(level_row)

	reaction_pane.name = "ReactionPane"
	reaction_pane.visible = false
	reaction_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(reaction_pane)
	var rk_row := HBoxContainer.new()
	rk_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	rk_row.add_child(HudStyle.text("Event kind:", HudStyle.SMALL_SIZE, &"text_dim"))
	reaction_kind_field.name = "ReactionKind"
	reaction_kind_field.placeholder_text = "e.g. comm.tell, call.flee.leader, blow.parry"
	reaction_kind_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reaction_kind_field.add_theme_font_override(&"font", HudStyle.monospace())
	reaction_kind_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	reaction_kind_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	rk_row.add_child(reaction_kind_field)
	reaction_off_box.name = "ReactionOff"
	reaction_off_box.text = "Mute completely (off)"
	reaction_off_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(reaction_off_box)
	reaction_off_box.toggled.connect(func(_on: bool) -> void: _on_edited())
	rk_row.add_child(reaction_off_box)
	reaction_pane.add_child(rk_row)
	reaction_default_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reaction_pane.add_child(reaction_default_note)
	var rz_row := HBoxContainer.new()
	rz_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	rz_row.add_child(HudStyle.text("Zone:", HudStyle.SMALL_SIZE, &"text_dim"))
	reaction_zone_picker.name = "ReactionZone"
	reaction_zone_picker.add_item("Default")
	for z: String in Reactions.ZONES:
		reaction_zone_picker.add_item(z)
	reaction_zone_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(reaction_zone_picker)
	reaction_zone_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	rz_row.add_child(reaction_zone_picker)
	rz_row.add_child(HudStyle.text("Sound:", HudStyle.SMALL_SIZE, &"text_dim"))
	reaction_sound_field.name = "ReactionSound"
	reaction_sound_field.placeholder_text = "default, off, or sound id"
	reaction_sound_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reaction_sound_field.add_theme_font_override(&"font", HudStyle.monospace())
	reaction_sound_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	reaction_sound_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	rz_row.add_child(reaction_sound_field)
	rz_row.add_child(HudStyle.text("Level:", HudStyle.SMALL_SIZE, &"text_dim"))
	reaction_level_picker.name = "ReactionLevel"
	reaction_level_picker.add_item("Default")
	for lv: int in range(0, 11):
		reaction_level_picker.add_item(str(lv))
	reaction_level_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(reaction_level_picker)
	reaction_level_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	rz_row.add_child(reaction_level_picker)
	reaction_pane.add_child(rz_row)

	mark_pane.name = "StylePane"
	mark_pane.visible = false
	mark_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(mark_pane)
	var style_row := HFlowContainer.new()
	style_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	style_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	mark_pane.add_child(style_row)
	style_row.add_child(HudStyle.text("Colour:", HudStyle.SMALL_SIZE, &"text_dim"))
	colour_picker.name = "MarkColour"
	colour_picker.add_item("None")
	for cname: String in LineFates.PALETTE:
		colour_picker.add_item(cname)
	colour_picker.add_item("Custom hex…")
	colour_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(colour_picker)
	colour_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	style_row.add_child(colour_picker)
	custom_hex.name = "CustomHex"
	custom_hex.placeholder_text = "#rrggbb"
	custom_hex.custom_minimum_size.x = 84.0
	custom_hex.visible = false
	custom_hex.add_theme_font_override(&"font", HudStyle.monospace())
	custom_hex.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	custom_hex.text_changed.connect(func(_t: String) -> void: _on_edited())
	style_row.add_child(custom_hex)
	bold_box.name = "MarkBold"
	bold_box.text = "Bold"
	bold_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(bold_box)
	bold_box.toggled.connect(func(_on: bool) -> void: _on_edited())
	style_row.add_child(bold_box)
	attention_picker.name = "MarkAttention"
	for words: String in ["Colour only", "Pulse", "Notice"]:
		attention_picker.add_item(words)
	attention_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(attention_picker)
	attention_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	style_row.add_child(attention_picker)
	var part_row := HBoxContainer.new()
	part_row.name = "MarkPartRow"
	part_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	part_row.add_child(HudStyle.text("Highlight:", HudStyle.SMALL_SIZE, &"text_dim"))
	part_kind_picker.name = "MarkPartKind"
	part_kind_picker.add_item("Whole line")
	part_kind_picker.add_item("Capture slot ($1…$9)")
	part_kind_picker.add_item("Specific words")
	part_kind_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(part_kind_picker)
	part_kind_picker.item_selected.connect(func(_i: int) -> void: _on_edited())
	part_row.add_child(part_kind_picker)
	part_value_field.name = "MarkPartValue"
	part_value_field.placeholder_text = "$1 or words"
	part_value_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	part_value_field.visible = false
	part_value_field.add_theme_font_override(&"font", HudStyle.monospace())
	part_value_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	part_value_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	part_row.add_child(part_value_field)
	mark_pane.add_child(part_row)

	var test_card := PanelContainer.new()
	test_card.name = "LineTestCard"
	test_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var test_col := VBoxContainer.new()
	test_col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_card.add_child(test_col)
	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_row.add_child(HudStyle.text("Test line:", HudStyle.TINY_SIZE, &"text_dim"))
	test_line.name = "LineTestInput"
	test_line.placeholder_text = "Paste a sample MUME line to check match…"
	test_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_line.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	test_line.text_changed.connect(func(_t: String) -> void: _update_test())
	test_row.add_child(test_line)
	test_col.add_child(test_row)
	test_result.name = "LineTestResult"
	test_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	test_col.add_child(test_result)
	pattern_pane.add_child(test_card)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.detail_body.add_child(spacer)

	shell.filter_changed.connect(func(_t: String) -> void: refresh())
	shell.scope_changed.connect(func(_s: String) -> void: refresh())
	shell.sort_changed.connect(func(_s: String) -> void: refresh())
	shell.overridden_changed.connect(func(_o: bool) -> void: refresh())
	shell.copy_path_asked.connect(open_file)
	shell.new_asked.connect(new_entry)
	shell.row_picked.connect(pick)
	shell.row_toggled.connect(switch_row)
	shell.layer_changed.connect(func(_i: int) -> void:
		shell.fill_sections(_target_layer(), picked_key.is_empty())
		_validate_and_update())
	shell.save_asked.connect(save_entry)
	shell.revert_asked.connect(revert_entry)
	shell.delete_asked.connect(remove_entry)
	shell.reset_asked.connect(reset_entry)
	shell.duplicate_asked.connect(duplicate_entry)
	shell.move_layer_asked.connect(move_layer_entry)

func _populate_reaction_groups() -> void:
	reaction_group_picker.clear()
	_group_keys.clear()
	reaction_group_picker.add_item("All groups")
	_group_keys.append("")
	for key: String in Reactions.GROUPS:
		reaction_group_picker.add_item("%s · %s" % [key, Reactions.GROUPS[key]])
		_group_keys.append(key)

func bind(with_engine: CommandEngine, label: String) -> void:
	engine = with_engine
	character_label = label

func set_view_mode(wanted: int) -> void:
	view_mode = wanted
	mode_mine_button.set_pressed_no_signal(view_mode == VIEW_MINE)
	mode_shipped_button.set_pressed_no_signal(view_mode == VIEW_SHIPPED)
	reaction_group_picker.visible = view_mode == VIEW_SHIPPED
	refresh()

func open() -> void:
	shell.fill_layers(engine, RuleRows.played_name(engine, character_label))
	refresh()
	if picked_row().is_empty():
		new_entry()

func refresh() -> void:
	if engine == null:
		return
	var played: String = RuleRows.played_name(engine, character_label)
	shell.fill_layers(engine, played)
	shell.fill_scopes(engine, func(origin: String) -> String: return RuleRows.shown_source(engine, origin, played))
	_update_mode_counts()
	_fill_table()
	if picked_row().is_empty() and not picked_key.is_empty():
		picked_from = ""
		picked_key = ""
		shell.fill_sections(_target_layer(), true)
	_validate_and_update()

func _update_mode_counts() -> void:
	var all_rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "gags", ALL_TABS), "", RuleRows.ALL, false)
	var mine_count: int = 0
	var shipped_count: int = 0
	for row: Array in all_rows:
		if str(row[3]) == "system" and str(row[RuleRows.INFO]["verb"]) == "reaction":
			shipped_count += 1
		else:
			mine_count += 1
	mode_mine_button.text = "My rules (%d)" % mine_count
	mode_shipped_button.text = "Built-in reactions (%d)" % shipped_count

func _target_layer() -> InputProfile:
	return engine.core if shell.layer_picker.selected == 0 else engine.character

func _entries() -> Array[Array]:
	if engine == null:
		return []
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "gags", ALL_TABS), shell.filter.text, shell.current_scope, shell.show_overridden)
	if view_mode == VIEW_MINE:
		rows = rows.filter(func(row: Array) -> bool: return not (str(row[3]) == "system" and str(row[RuleRows.INFO]["verb"]) == "reaction"))
	else:
		var grp: String = _group_keys[maxi(reaction_group_picker.selected, 0)]
		rows = rows.filter(func(row: Array) -> bool:
			if str(row[RuleRows.INFO]["verb"]) != "reaction":
				return false
			if grp.is_empty():
				return true
			var pat: String = str(row[4].get("pattern", "")) if row[4] is Dictionary else ""
			return pat == grp or pat.begins_with(grp + "."))
	var order: String = shell.effective_sort()
	RuleRows.sort(rows, order, ["gag", "mark", "level", "reaction"], RuleRows.places_of(engine, order))
	return rows

func _effect_summary(verb: String, action: Dictionary, row: Array) -> String:
	match verb:
		"gag":
			var hits: String = str(row[2])
			return "Gag · " + hits if not hits.is_empty() else "Gag"
		"level":
			return "Level %d" % int(action.get("level", 0))
		"mark":
			return InputProfile.mark_words(action)
		"reaction":
			return InputProfile.reaction_words(action)
	return str(row[2])

func _fill_table() -> void:
	shell.list.clear()
	var top: TreeItem = shell.list.create_item()
	shown = _entries()
	var order: String = shell.effective_sort()
	var places: Dictionary = RuleRows.places_of(engine, order)
	var played: String = RuleRows.played_name(engine, character_label)
	shell.count_label.text = "%d %s" % [shown.size(), "rule" if shown.size() == 1 else "rules"]
	if shown.is_empty():
		var msg: String = "No custom gags, marks, levels or reaction tweaks yet — click + New." if view_mode == VIEW_MINE and shell.filter.text.strip_edges().is_empty() else "Nothing matches."
		var none: TreeItem = shell.head_item(top, msg)
		none.set_custom_color(0, HudStyle.ink(shell.list, &"text_dim"))
		shell.fit_columns()
		return
	var heads: Dictionary[String, TreeItem] = {}
	for index: int in range(shown.size()):
		var row: Array = shown[index]
		var parent: TreeItem = top
		var over: String = str(row[RuleRows.INFO]["over"])
		var verb: String = str(row[RuleRows.INFO]["verb"])
		var action: Dictionary = row[4] if row[4] is Dictionary else {}
		if order != RuleRows.BY_NAME:
			var section: String = RuleRows.heading_of(row, places)
			var file_name: String = RuleRows.shown_source(engine, str(row[3]), played)
			var words: String = "%s · %s" % [file_name, section] if not section.is_empty() else file_name
			if not heads.has(words):
				heads[words] = shell.head_item(top, words)
			parent = heads[words]
		elif view_mode == VIEW_SHIPPED:
			var pat_id: String = str(action.get("pattern", ""))
			var grp: String = pat_id.get_slice(".", 0)
			var grp_title: String = "%s · %s" % [grp, Reactions.GROUPS[grp]] if Reactions.GROUPS.has(grp) else grp
			if not heads.has(grp_title):
				heads[grp_title] = shell.head_item(top, grp_title)
			parent = heads[grp_title]
		else:
			var title_map: Dictionary[String, String] = {"gag": "Gags (hidden from Log)", "mark": "Highlights & Marks", "level": "Log Levels (0–10)", "reaction": "Custom Reactions"}
			var grp_title: String = title_map.get(verb, verb)
			if not heads.has(grp_title):
				heads[grp_title] = shell.head_item(top, grp_title)
			parent = heads[grp_title]
		var item: TreeItem = shell.list.create_item(parent)
		item.set_metadata(0, index)
		var off: bool = not bool(action.get("on", true)) or bool(action.get("off", false))
		var lbl: String = str(action.get("label", ""))
		if over.is_empty() and (not lbl.is_empty() or verb == "reaction"):
			item.set_cell_mode(ON_COL, TreeItem.CELL_MODE_CHECK)
			item.set_checked(ON_COL, not off)
			item.set_editable(ON_COL, true)
		if not over.is_empty():
			for at: int in [1, 2]:
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, shell.strike_cell.bind(at))
		var pat: String = str(action.get("pattern", str(row[0])))
		var display_pat: String = ("[%s] %s" % [lbl, pat]) if not lbl.is_empty() else pat
		var effect: String = _effect_summary(verb, action, row)
		item.set_text(1, display_pat)
		item.set_text(2, effect)
		item.set_text(3, RuleRows.shown_source(engine, str(row[3]), played))
		item.set_tooltip_text(1, InputProfile.action_line(action) if not action.is_empty() else display_pat)
		item.set_tooltip_text(2, effect)
		for at: int in range(1, 4):
			var dim: bool = off or not over.is_empty() or (at == 3 and str(row[3]) == "system")
			var token: StringName = &"text_dim" if dim else (&"accent" if at == 3 else &"text")
			item.set_custom_color(at, HudStyle.ink(shell.list, token))
	shell.fit_columns()

func picked_row() -> Array:
	var item: TreeItem = shell.list.get_selected()
	if item == null or item.get_metadata(0) == null or int(item.get_metadata(0)) >= shown.size():
		return []
	return shown[int(item.get_metadata(0))]

func new_entry() -> void:
	shell.clear_selection()
	_syncing = true
	picked_from = ""
	picked_key = ""
	type_picker.disabled = false
	type_picker.select(TYPE_REACTION if view_mode == VIEW_SHIPPED else TYPE_GAG)
	_apply_type(type_picker.selected)
	label_field.text = ""
	enabled_box.set_pressed_no_signal(true)
	pattern_field.text = ""
	level_picker.select(5)
	colour_picker.select(1)
	custom_hex.text = ""
	bold_box.set_pressed_no_signal(false)
	attention_picker.select(0)
	part_kind_picker.select(0)
	part_value_field.text = ""
	reaction_kind_field.text = ""
	reaction_off_box.set_pressed_no_signal(false)
	reaction_zone_picker.select(0)
	reaction_sound_field.text = ""
	reaction_level_picker.select(0)
	shell.layer_picker.select(1 if not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), true)
	shell.detail_title.text = "New line rule"
	shell.set_origin("New", &"accent")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	var row: Array = shown[index]
	var action: Dictionary = row[4] if row[4] is Dictionary else {}
	var verb: String = str(row[RuleRows.INFO]["verb"])
	shell.select_index(index)
	_syncing = true
	picked_from = str(row[3])
	picked_key = str(row[RuleRows.INFO]["key"])
	var type_idx: int = TYPE_GAG
	if verb == "mark":
		type_idx = TYPE_MARK
	elif verb == "level":
		type_idx = TYPE_LEVEL
	elif verb == "reaction":
		type_idx = TYPE_REACTION
	type_picker.disabled = true
	type_picker.select(type_idx)
	_apply_type(type_idx)
	label_field.text = str(action.get("label", ""))
	enabled_box.set_pressed_no_signal(bool(action.get("on", true)))
	var pat: String = str(action.get("pattern", ""))
	pattern_field.text = pat
	if type_idx == TYPE_LEVEL:
		level_picker.select(clampi(int(action.get("level", 0)), 0, 10))
	elif type_idx == TYPE_MARK:
		_load_style_fields(action)
		var slot_n: int = int(action.get("part_slot", 0))
		var ptext: String = str(action.get("part_text", ""))
		if slot_n > 0:
			part_kind_picker.select(1)
			part_value_field.text = "$%d" % slot_n
		elif not ptext.is_empty():
			part_kind_picker.select(2)
			part_value_field.text = ptext
		else:
			part_kind_picker.select(0)
			part_value_field.text = ""
	elif type_idx == TYPE_REACTION:
		reaction_kind_field.text = pat
		reaction_off_box.set_pressed_no_signal(bool(action.get("off", false)))
		var z: String = str(action.get("zone", ""))
		var z_idx: int = Reactions.ZONES.find(z)
		reaction_zone_picker.select(z_idx + 1 if z_idx >= 0 else 0)
		reaction_sound_field.text = "off" if action.has("sound") and str(action["sound"]).is_empty() else str(action.get("sound", ""))
		reaction_level_picker.select(int(action["level"]) + 1 if action.has("level") else 0)
		_load_style_fields(action)
	shell.layer_picker.select(1 if picked_from != "core" and not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), false)
	shell.detail_title.text = pat
	var played: String = RuleRows.played_name(engine, character_label)
	shell.set_origin("Built-in" if picked_from == "system" else RuleRows.shown_source(engine, picked_from, played),
		&"good" if RuleRows.own(picked_from) else &"text_dim")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func _load_style_fields(action: Dictionary) -> void:
	var col: String = str(action.get("colour", ""))
	var palette_keys: Array = LineFates.PALETTE.keys()
	var idx: int = palette_keys.find(col)
	if col.is_empty():
		colour_picker.select(0)
		custom_hex.text = ""
	elif idx >= 0:
		colour_picker.select(idx + 1)
		custom_hex.text = ""
	else:
		colour_picker.select(colour_picker.item_count - 1)
		custom_hex.text = col
	bold_box.set_pressed_no_signal(bool(action.get("bold", false)))
	attention_picker.select(clampi(int(action.get("attention", 1)) - 1, 0, 2))

func revert_entry() -> void:
	var item: TreeItem = shell.list.get_selected()
	if item != null and item.get_metadata(0) != null:
		pick(int(item.get_metadata(0)))
	else:
		new_entry()

func switch_row(index: int, on: bool) -> void:
	if engine == null or index < 0 or index >= shown.size():
		return
	var action: Dictionary = shown[index][4] if shown[index][4] is Dictionary else {}
	if action.is_empty():
		return
	engine.set_key_on(str(action["key"]), on)
	refresh()

func _on_type_changed(index: int) -> void:
	if _syncing:
		return
	_apply_type(index)
	shell.set_dirty(true)
	_validate_and_update()

func _apply_type(index: int) -> void:
	pattern_pane.visible = index != TYPE_REACTION
	level_row.visible = index == TYPE_LEVEL
	mark_pane.visible = index in [TYPE_MARK, TYPE_REACTION]
	var part_row: Node = mark_pane.get_node_or_null(^"MarkPartRow")
	if part_row is Control:
		(part_row as Control).visible = index == TYPE_MARK
	reaction_pane.visible = index == TYPE_REACTION
	shell.reset_button.visible = index == TYPE_REACTION

func _insert_pattern(token: String) -> void:
	if token == "^" and not pattern_field.text.begins_with("^"):
		pattern_field.text = "^" + pattern_field.text
		pattern_field.caret_column = pattern_field.text.length()
	else:
		pattern_field.insert_text_at_caret(token)
	if pattern_field.is_inside_tree():
		pattern_field.grab_focus()
	_on_edited()

func _on_edited() -> void:
	if _syncing:
		return
	shell.set_dirty(true)
	_validate_and_update()

func _chosen_colour() -> String:
	var idx: int = colour_picker.selected
	if idx <= 0:
		return ""
	if idx == colour_picker.item_count - 1:
		return custom_hex.text.strip_edges().to_lower()
	return colour_picker.get_item_text(idx)

func _build_rule_line() -> String:
	var lbl: String = label_field.text.strip_edges()
	var on: bool = enabled_box.button_pressed
	var head: String = "" if lbl.is_empty() and on else ">%s%s " % ["" if on else "-", lbl]
	var idx: int = type_picker.selected
	if idx == TYPE_GAG:
		return "#gag %s%s" % [head, pattern_field.text.strip_edges()]
	if idx == TYPE_LEVEL:
		return "#level %s%s=%d" % [head, pattern_field.text.strip_edges().replace("\\=", "=").replace("=", "\\="), level_picker.selected]
	if idx == TYPE_MARK:
		var words: PackedStringArray = []
		var col: String = _chosen_colour()
		if not col.is_empty():
			words.append(col)
		if bold_box.button_pressed:
			words.append("bold")
		if attention_picker.selected == 1:
			words.append("pulse")
		elif attention_picker.selected == 2:
			words.append("notice")
		var tail: String = " ".join(words)
		var pv: String = part_value_field.text.strip_edges()
		if part_kind_picker.selected > 0 and not pv.is_empty():
			tail += " {%s}" % pv
		return "#mark %s%s=%s" % [head, pattern_field.text.strip_edges().replace("\\=", "=").replace("=", "\\="), tail]
	var rwords: PackedStringArray = []
	if reaction_off_box.button_pressed:
		rwords.append("off")
	else:
		if reaction_level_picker.selected > 0:
			rwords.append("level=%d" % (reaction_level_picker.selected - 1))
		if reaction_zone_picker.selected > 0:
			rwords.append("zone=%s" % reaction_zone_picker.get_item_text(reaction_zone_picker.selected))
		var rcol: String = _chosen_colour()
		if not rcol.is_empty():
			rwords.append("colour=%s" % rcol)
		if bold_box.button_pressed:
			rwords.append("bold")
		if attention_picker.selected == 1:
			rwords.append("pulse")
		elif attention_picker.selected == 2:
			rwords.append("notice")
		var snd: String = reaction_sound_field.text.strip_edges()
		if not snd.is_empty():
			rwords.append("sound=%s" % snd)
	if rwords.is_empty():
		rwords.append("on")
	return "#reaction %s%s %s" % [head, reaction_kind_field.text.strip_edges(), " ".join(rwords)]

func _shipped_reaction_text(kind: String) -> String:
	if engine == null or kind.is_empty():
		return ""
	for layer: InputProfile in engine.shipped:
		var k: String = "reaction " + kind
		if layer.actions.has(k):
			return InputProfile.reaction_words(layer.actions[k])
	return ""

func _validate_and_update() -> void:
	var idx: int = type_picker.selected
	custom_hex.visible = colour_picker.selected == colour_picker.item_count - 1
	part_value_field.visible = idx == TYPE_MARK and part_kind_picker.selected > 0
	var rx_disabled: bool = idx == TYPE_REACTION and reaction_off_box.button_pressed
	reaction_zone_picker.disabled = rx_disabled
	reaction_sound_field.editable = not rx_disabled
	reaction_level_picker.disabled = rx_disabled
	if idx == TYPE_REACTION:
		var kind_id: String = reaction_kind_field.text.strip_edges()
		var shipped_desc: String = _shipped_reaction_text(kind_id)
		reaction_default_note.text = ("Built-in default: " + shipped_desc) if not shipped_desc.is_empty() else "Custom reaction override for any event kind id."
	var raw_line: String = _build_rule_line()
	var trial := InputProfile.new()
	var err: String = trial.read_line(raw_line)
	var empty_target: bool = reaction_kind_field.text.strip_edges().is_empty() if idx == TYPE_REACTION else pattern_field.text.strip_edges().is_empty()
	shell.delete_button.disabled = picked_key.is_empty() or not RuleRows.own(picked_from)
	shell.reset_button.disabled = idx != TYPE_REACTION or picked_key.is_empty() or not RuleRows.own(picked_from)
	shell.save_button.disabled = empty_target or not err.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	if not empty_target and not err.is_empty():
		shell.set_status(err, &"warning")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")
	_update_test()

func _update_test() -> void:
	if type_picker.selected == TYPE_REACTION:
		return
	var pat: String = pattern_field.text.strip_edges()
	var sample: String = test_line.text
	if pat.is_empty():
		test_result.text = "Enter a pattern above to test it."
		HudStyle.tint(test_result, &"text_dim")
		return
	if type_picker.selected == TYPE_LEVEL and LineFates.is_kind_id(pat):
		test_result.text = "Applies to all lines of kind %s." % pat
		HudStyle.tint(test_result, &"text_dim")
		return
	var why: String = LineFates.pattern_error(pat)
	if not why.is_empty():
		test_result.text = why
		HudStyle.tint(test_result, &"warning")
		return
	if sample.is_empty():
		test_result.text = "Pattern syntax OK."
		HudStyle.tint(test_result, &"text_dim")
		return
	var fates: LineFates = engine.rule_fates() if engine != null else null
	if fates != null and fates.matches_in(pat, sample):
		test_result.text = "✓ Matches sample line"
		HudStyle.tint(test_result, &"good")
	else:
		test_result.text = "✗ Does not match sample line"
		HudStyle.tint(test_result, &"warning")

func save_entry() -> bool:
	if engine == null or shell.save_button.disabled:
		return false
	var raw_line: String = _build_rule_line()
	var trial := InputProfile.new()
	var err: String = trial.read_line(raw_line)
	if not err.is_empty():
		shell.set_status(err, &"warning")
		return false
	var full_key: String = trial.taken_key
	var into: InputProfile = _target_layer()
	var line_text: String = trial.line_of(full_key)
	if not (picked_from == into.name and full_key == picked_key) and into.has_line(full_key) and into.line_of(full_key) != line_text:
		shell.set_status("Not saved: %s already has this line rule." % RuleRows.shown_source(engine, into.name, RuleRows.played_name(engine, character_label)), &"warning")
		return false
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	var verb: String = raw_line.get_slice(" ", 0).trim_prefix("#")
	var args: String = raw_line.substr(raw_line.find(" ") + 1)
	var move: Dictionary = {}
	var renamed: bool = not picked_key.is_empty() and picked_from == into.name and full_key != picked_key and not into.has_line(full_key) and into.has_line(picked_key)
	var old_val: Variant = into.held(picked_key).get(RuleRows.id_of(picked_key)) if renamed else null
	if renamed:
		move = {"from": picked_key, "key": full_key, "line": line_text}
		into.held(picked_key).erase(RuleRows.id_of(picked_key))
	elif picked_key.is_empty() and shell.section_picker.selected > 0 and not into.has_line(full_key):
		move = {"heading": shell.section_picker.get_item_text(shell.section_picker.selected), "key": full_key, "line": line_text}
	if not move.is_empty():
		into.moves.append(move)
	engine.run("#%s %s%s" % [verb, layer_flag, args])
	if engine.stopped():
		if not move.is_empty():
			into.moves.erase(move)
			if renamed:
				into.held(picked_key)[RuleRows.id_of(picked_key)] = old_val
		return false
	shell.set_dirty(false)
	var saved_to: String = into.name
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool:
		return str(row[RuleRows.INFO]["key"]) == full_key and (str(row[3]) == saved_to or not shell.show_overridden))
	if found >= 0:
		pick(found)
	shell.set_status("Saved rule.", &"good")
	return true

func remove_entry() -> void:
	if engine == null or picked_key.is_empty() or not RuleRows.own(picked_from):
		return
	var row: Array = picked_row()
	var action: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
	if not action.is_empty():
		engine.remove_rule_of(action)
	shell.set_dirty(false)
	refresh()
	new_entry()
	shell.set_status("Removed rule.", &"text_dim")

func reset_entry() -> void:
	var has_shipped: bool = not _shipped_reaction_text(reaction_kind_field.text.strip_edges()).is_empty()
	remove_entry()
	shell.set_status("Restored built-in reaction." if has_shipped else "Removed reaction.", &"good" if has_shipped else &"text_dim")

func duplicate_entry() -> void:
	if picked_key.is_empty():
		return
	shell.clear_selection()
	picked_from = ""
	picked_key = ""
	type_picker.disabled = false
	shell.detail_title.text = "Duplicate line rule"
	shell.set_origin("Duplicate", &"accent")
	shell.fill_sections(_target_layer(), true)
	shell.set_dirty(true)
	_validate_and_update()
	shell.set_status("Adjust the pattern, event kind, or label, then click Save to add a copy.", &"partial")

func move_layer_entry() -> void:
	if engine == null or not RuleRows.own(picked_from) or picked_key.is_empty() or shell.dirty:
		return
	if shell.layer_picker.is_item_disabled(1) or shell.save_button.disabled:
		return
	var from_name: String = picked_from
	var old_key: String = picked_key
	var from_layer: InputProfile = engine.core if from_name == "core" else engine.character
	var to_index: int = 1 if from_name == "core" else 0
	var to_layer: InputProfile = engine.core if to_index == 0 else engine.character
	if to_layer.has_line(old_key):
		var target_name: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Not moved: %s already has this line rule." % target_name, &"warning")
		return
	var prev_idx: int = shell.layer_picker.selected
	shell.layer_picker.select(to_index)
	picked_from = ""
	picked_key = ""
	if not save_entry():
		shell.layer_picker.select(prev_idx)
		picked_from = from_name
		picked_key = old_key
		return
	var saved_key: String = picked_key if not picked_key.is_empty() else old_key
	if from_layer.has_line(old_key):
		engine.drop(from_layer, old_key)
		engine.changed.emit("gags", from_layer)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == saved_key and str(row[3]) == to_layer.name)
	if found >= 0:
		pick(found)
	var moved_to: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
	shell.set_status("Moved line rule to %s." % moved_to, &"good")

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from if not picked_from.is_empty() else (shell.current_scope if shell.current_scope not in [RuleRows.ALL, RuleRows.CUSTOM, RuleRows.CHARACTER] else _target_layer().name)
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin or (shell.current_scope == RuleRows.CHARACTER and picked_from.is_empty() and layer == engine.character):
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(_target_layer()))
