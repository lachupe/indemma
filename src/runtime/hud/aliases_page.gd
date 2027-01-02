class_name AliasesPage
extends VBoxContainer

signal file_asked(path: String)
signal guide_asked
signal assign_slot_asked(alias_name: String)
signal bind_key_asked(alias_name: String)

const ALL_TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]

var engine: CommandEngine = null
var usages_of: Callable
var character_label: String = ""
var shown: Array[Array] = []
var picked_from: String = ""
var picked_key: String = ""
var _syncing: bool = false

var shell := RuleEditorShell.new()
var name_field := LineEdit.new()
var usage_row := HBoxContainer.new()
var usage_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var assign_slot_button := Button.new()
var bind_key_button := Button.new()
var code_box := CommandCodeBox.new()
var test_card := PanelContainer.new()
var test_args := LineEdit.new()
var test_output := HudStyle.text("", HudStyle.TINY_SIZE, &"accent")

func _init() -> void:
	name = "AliasesPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(shell)
	shell.configure_columns(["Alias", "Runs", "From"], [2, 5, 1], -1)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	name_row.add_child(HudStyle.text("Name:", HudStyle.SMALL_SIZE, &"text_dim"))
	name_field.name = "AliasName"
	name_field.placeholder_text = "e.g. gt, bs, prep"
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_field.add_theme_font_override(&"font", HudStyle.monospace())
	name_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	name_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	name_row.add_child(name_field)
	shell.detail_body.add_child(name_row)

	usage_row.name = "AliasUsageRow"
	usage_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	usage_label.name = "AliasUsage"
	usage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	usage_label.clip_text = true
	usage_row.add_child(usage_label)
	HudStyle.window_button(assign_slot_button, "Assign to Slot…", &"", func() -> void:
		var nm: String = name_field.text.strip_edges()
		if not nm.is_empty():
			assign_slot_asked.emit(nm))
	assign_slot_button.name = "AssignAliasToSlot"
	usage_row.add_child(assign_slot_button)
	HudStyle.window_button(bind_key_button, "Bind Key…", &"", func() -> void:
		var nm: String = name_field.text.strip_edges()
		if not nm.is_empty():
			bind_key_asked.emit(nm))
	bind_key_button.name = "BindAliasToKey"
	usage_row.add_child(bind_key_button)
	shell.detail_body.add_child(usage_row)

	code_box.set_chips(PackedStringArray(["$0", "$1", "$2", "$target", "$door", "$tell"]))
	code_box.changed.connect(_on_edited)
	code_box.guide_asked.connect(func() -> void: guide_asked.emit())
	shell.detail_body.add_child(code_box)

	test_card.name = "AliasPreviewCard"
	test_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var test_col := VBoxContainer.new()
	test_col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_card.add_child(test_col)
	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_row.add_child(HudStyle.text("Preview:", HudStyle.TINY_SIZE, &"text_dim"))
	test_args.name = "AliasTestArgs"
	test_args.placeholder_text = "Sample words after alias (e.g. hello all)"
	test_args.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_args.add_theme_font_override(&"font", HudStyle.monospace())
	test_args.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	test_args.text_changed.connect(func(_t: String) -> void: _update_preview())
	test_row.add_child(test_args)
	test_col.add_child(test_row)
	test_output.name = "AliasTestOutput"
	test_output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	test_output.add_theme_font_override(&"font", HudStyle.monospace())
	test_col.add_child(test_output)
	shell.detail_body.add_child(test_card)

	shell.filter_changed.connect(func(_t: String) -> void: refresh())
	shell.scope_changed.connect(func(_s: String) -> void: refresh())
	shell.sort_changed.connect(func(_s: String) -> void: refresh())
	shell.overridden_changed.connect(func(_o: bool) -> void: refresh())
	shell.copy_path_asked.connect(open_file)
	shell.new_asked.connect(new_entry)
	shell.row_picked.connect(pick)
	shell.layer_changed.connect(func(_i: int) -> void:
		shell.fill_sections(_target_layer(), picked_key.is_empty())
		_validate_and_update())
	shell.save_asked.connect(save_entry)
	shell.revert_asked.connect(revert_entry)
	shell.delete_asked.connect(remove_entry)
	shell.duplicate_asked.connect(duplicate_entry)
	shell.move_layer_asked.connect(move_layer_entry)

func bind(with_engine: CommandEngine, label: String) -> void:
	engine = with_engine
	character_label = label
	code_box.engine = engine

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
	_fill_table()
	if picked_row().is_empty() and not picked_key.is_empty():
		picked_from = ""
		picked_key = ""
		shell.fill_sections(_target_layer(), true)
	_validate_and_update()

func _target_layer() -> InputProfile:
	return engine.core if shell.layer_picker.selected == 0 else engine.character

func _entries() -> Array[Array]:
	if engine == null:
		return []
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "aliases", ALL_TABS), shell.filter.text, shell.current_scope, shell.show_overridden)
	var order: String = shell.effective_sort()
	RuleRows.sort(rows, order, [InputBindings.PLAY], RuleRows.places_of(engine, order))
	return rows

func _fill_table() -> void:
	shell.list.clear()
	var top: TreeItem = shell.list.create_item()
	shown = _entries()
	var order: String = shell.effective_sort()
	var places: Dictionary = RuleRows.places_of(engine, order)
	var played: String = RuleRows.played_name(engine, character_label)
	var overridden_count: int = shown.filter(func(row: Array) -> bool: return not str(row[RuleRows.INFO]["over"]).is_empty()).size()
	var standing: int = shown.size() - overridden_count
	shell.count_label.text = "%d %s%s" % [standing, "alias" if standing == 1 else "aliases", " · %d overridden" % overridden_count if overridden_count > 0 else ""]
	if shown.is_empty():
		var none: TreeItem = shell.head_item(top, "No aliases yet — click + New to add one." if shell.filter.text.strip_edges().is_empty() else "Nothing matches.")
		none.set_custom_color(0, HudStyle.ink(shell.list, &"text_dim"))
		shell.fit_columns()
		return
	var heads: Dictionary[String, TreeItem] = {}
	for index: int in range(shown.size()):
		var row: Array = shown[index]
		var parent: TreeItem = top
		var over: String = str(row[RuleRows.INFO]["over"])
		if order != RuleRows.BY_NAME:
			var section: String = RuleRows.heading_of(row, places)
			var file_name: String = RuleRows.shown_source(engine, str(row[3]), played)
			var words: String = "%s · %s" % [file_name, section] if not section.is_empty() else file_name
			if not heads.has(words):
				heads[words] = shell.head_item(top, words)
			parent = heads[words]
		var item: TreeItem = shell.list.create_item(parent)
		item.set_metadata(0, index)
		if not over.is_empty():
			for at: int in range(2):
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, shell.strike_cell.bind(at))
		var cmd: String = str(row[2])
		item.set_text(0, str(row[0]))
		item.set_text(1, RuleRows.summary(cmd, shell.filter.text))
		item.set_text(2, RuleRows.shown_source(engine, str(row[3]), played))
		item.set_tooltip_text(0, str(row[0]))
		item.set_tooltip_text(1, "\n".join(CommandCodeBox.lines_of(cmd)))
		if not over.is_empty():
			item.set_tooltip_text(2, "%s wins" % RuleRows.shown_source(engine, over, played))
		for at: int in range(3):
			var token: StringName = &"text_dim" if not over.is_empty() or (at == 2 and str(row[3]) == "system") else (&"accent" if at == 2 else &"text")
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
	name_field.text = ""
	code_box.set_text_silent("")
	shell.layer_picker.select(1 if not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), true)
	shell.detail_title.text = "New alias"
	shell.set_origin("New", &"accent")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()
	if name_field.is_inside_tree() and name_field.is_visible_in_tree():
		name_field.grab_focus()

func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	var row: Array = shown[index]
	shell.select_index(index)
	_syncing = true
	picked_from = str(row[3])
	picked_key = str(row[RuleRows.INFO]["key"])
	name_field.text = str(row[0])
	code_box.set_text_silent("\n".join(CommandCodeBox.lines_of(str(row[2]))))
	shell.layer_picker.select(1 if picked_from != "core" and not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), false)
	shell.detail_title.text = str(row[0])
	var played: String = RuleRows.played_name(engine, character_label)
	var label: String = RuleRows.shown_source(engine, picked_from, played)
	shell.set_origin("Built-in" if picked_from == "system" else label, &"good" if RuleRows.own(picked_from) else &"text_dim")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func revert_entry() -> void:
	var item: TreeItem = shell.list.get_selected()
	if item != null and item.get_metadata(0) != null:
		pick(int(item.get_metadata(0)))
	else:
		new_entry()

func _on_edited() -> void:
	if _syncing:
		return
	shell.set_dirty(true)
	_validate_and_update()

func _validate_and_update() -> void:
	var alias_name: String = name_field.text.strip_edges()
	var problems: PackedStringArray = []
	if not alias_name.is_empty() and not CommandEngine.valid_name(alias_name):
		problems.append("%s is no name (letters, digits, _ . -)" % alias_name)
	problems.append_array(code_box.syntax_problems())
	shell.delete_button.disabled = picked_key.is_empty() or not RuleRows.own(picked_from)
	shell.save_button.disabled = alias_name.is_empty() or code_box.joined_commands().is_empty() or not problems.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	_update_usage(alias_name)
	if not problems.is_empty():
		shell.set_status(" · ".join(problems), &"warning")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")
	_update_preview()

func _update_usage(alias_name: String) -> void:
	assign_slot_button.disabled = alias_name.is_empty()
	bind_key_button.disabled = alias_name.is_empty()
	if alias_name.is_empty():
		usage_label.text = ""
		return
	var uses: PackedStringArray = usages_of.call(alias_name) if usages_of.is_valid() else PackedStringArray()
	usage_label.text = "Used by: %s" % ", ".join(uses) if not uses.is_empty() else "Not assigned to any slot or key yet."

func duplicate_entry() -> void:
	if picked_key.is_empty():
		return
	shell.clear_selection()
	picked_from = ""
	picked_key = ""
	shell.detail_title.text = "Duplicate alias"
	shell.set_origin("Duplicate", &"accent")
	shell.fill_sections(_target_layer(), true)
	shell.set_dirty(true)
	_validate_and_update()
	shell.set_status("Change the alias name, then click Save to add a copy.", &"partial")
	if name_field.is_inside_tree() and name_field.is_visible_in_tree():
		name_field.grab_focus()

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
	var alias_name: String = name_field.text.strip_edges()
	var full_key: String = "alias|" + alias_name
	if to_layer.has_line(full_key):
		var target_name: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Not moved: %s already has %s." % [target_name, alias_name], &"warning")
		return
	var prev_idx: int = shell.layer_picker.selected
	shell.layer_picker.select(to_index)
	picked_from = ""
	picked_key = ""
	save_entry()
	if engine.stopped() or shell.dirty:
		shell.layer_picker.select(prev_idx)
		return
	if from_layer.has_line(old_key):
		engine.drop(from_layer, old_key)
		engine.changed.emit("aliases", from_layer)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[0]) == alias_name and str(row[3]) == to_layer.name)
	if found >= 0:
		pick(found)
	var moved_to: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
	shell.set_status("Moved alias %s to %s." % [alias_name, moved_to], &"good")

func _update_preview() -> void:
	var steps: PackedStringArray = CommandCodeBox.lines_of(code_box.joined_commands())
	if steps.is_empty():
		test_output.text = "Type commands above to preview expansion."
		HudStyle.tint(test_output, &"text_dim")
		return
	var sample: String = test_args.text.strip_edges()
	var words: PackedStringArray = sample.split(" ", false)
	var rendered: PackedStringArray = []
	for step: String in steps:
		var line: String = step
		line = line.replace("$0", sample)
		for at: int in range(1, 10):
			var val: String = words[at - 1] if at - 1 < words.size() else ""
			line = line.replace("$%d" % at, val)
		if engine != null:
			for vname: String in ["target", "selected", "selected_kind", "door", "effort", "cast_effort", "tell", "me"]:
				var raw_val: Variant = engine.value_of(vname, {})
				var live_val: String = str(raw_val) if raw_val != null else ""
				if not live_val.is_empty():
					line = line.replace("$" + vname, live_val)
		rendered.append("→ " + line.strip_edges())
	test_output.text = "\n".join(rendered)
	HudStyle.tint(test_output, &"accent")

func save_entry() -> void:
	if engine == null or shell.save_button.disabled:
		return
	var alias_name: String = name_field.text.strip_edges()
	var commands: String = code_box.joined_commands()
	var into: InputProfile = _target_layer()
	var full_key: String = "alias|" + alias_name
	var line_text: String = "#alias %s=%s" % [alias_name, InputProfile.written_body(commands)]
	if not (picked_from == into.name and full_key == picked_key) and into.has_line(full_key) and into.line_of(full_key) != line_text:
		shell.set_status("Not saved: %s already has %s." % [RuleRows.shown_source(engine, into.name, RuleRows.played_name(engine, character_label)), alias_name], &"warning")
		return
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
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	engine.run("#alias %s%s={%s}" % [layer_flag, alias_name, commands])
	if engine.stopped():
		if not move.is_empty():
			into.moves.erase(move)
			if renamed:
				into.held(picked_key)[RuleRows.id_of(picked_key)] = old_val
		return
	shell.set_dirty(false)
	var saved_to: String = into.name
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool:
		return str(row[0]) == alias_name and (str(row[3]) == saved_to or not shell.show_overridden))
	if found >= 0:
		pick(found)
	shell.set_status("Saved alias %s." % alias_name, &"good")

func remove_entry() -> void:
	if engine == null or picked_key.is_empty() or not RuleRows.own(picked_from):
		return
	var alias_name: String = name_field.text.strip_edges()
	var layer_flag: String = "-char " if picked_from.begins_with("character:") else ""
	engine.run("#unalias %s%s" % [layer_flag, alias_name])
	shell.set_dirty(false)
	refresh()
	new_entry()
	shell.set_status("Deleted alias %s." % alias_name, &"text_dim")

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from if not picked_from.is_empty() else (shell.current_scope if shell.current_scope not in [RuleRows.ALL, RuleRows.CUSTOM, RuleRows.CHARACTER] else _target_layer().name)
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin or (shell.current_scope == RuleRows.CHARACTER and picked_from.is_empty() and layer == engine.character):
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(_target_layer()))
