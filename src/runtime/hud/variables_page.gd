class_name VariablesPage
extends VBoxContainer

signal file_asked(path: String)

const ALL_TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]
const BUILTIN_REF: Array[Array] = [
	["target", "Current combat target (red target)"],
	["selected", "Current blue selection word (ally, item, or door)"],
	["selected_kind", "Kind of blue selection (self, figure, room_item, inventory, door)"],
	["door", "Current door word (set by door clicks or Shift+keypad)"],
	["effort", "Client-local spellcasting speed (quick, fast, normal, careful, thorough)"],
	["cast_effort", "Current spellcasting speed alias (same value as $effort)"],
	["me", "Your character's name"],
	["tell", "Player who sent you the last private tell"],
	["tellers", "Comma-separated list of recent tellers"],
	["follower", "Currently addressed follower for orders"],
	["map.door.north", "Known door name in a direction (map.door.<dir>)"],
	["gmcp.hp", "Live GMCP vital value (gmcp.*, read-only)"],
]

var engine: CommandEngine = null
var character_label: String = ""
var shown: Array[Array] = []
var picked_from: String = ""
var picked_key: String = ""
var _syncing: bool = false

var shell := RuleEditorShell.new()
var name_field := LineEdit.new()
var value_field := LineEdit.new()
var session_only_box := CheckBox.new()
var usage_chip := Button.new()
var persist_button := Button.new()
var ref_toggle := Button.new()
var ref_well := PanelContainer.new()
var ref_values: Dictionary[String, Label] = {}

func _init() -> void:
	name = "VariablesPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(shell)
	shell.configure_columns(["Variable", "Value", "From"], [2, 4, 1], -1)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	name_row.add_child(HudStyle.text("Name:", HudStyle.SMALL_SIZE, &"text_dim"))
	name_field.name = "VarName"
	name_field.placeholder_text = "e.g. pack, mount, drink"
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_field.add_theme_font_override(&"font", HudStyle.monospace())
	name_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	name_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	name_row.add_child(name_field)
	HudStyle.window_button(usage_chip, "$name", &"", _copy_usage)
	usage_chip.name = "CopyVarUsage"
	usage_chip.add_theme_font_override(&"font", HudStyle.monospace())
	usage_chip.tooltip_text = "Copy variable reference to clipboard"
	name_row.add_child(usage_chip)
	shell.detail_body.add_child(name_row)

	var val_row := HBoxContainer.new()
	val_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	val_row.add_child(HudStyle.text("Value:", HudStyle.SMALL_SIZE, &"text_dim"))
	value_field.name = "VarValue"
	value_field.placeholder_text = "Value stored in this variable"
	value_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_field.add_theme_font_override(&"font", HudStyle.monospace())
	value_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	value_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	val_row.add_child(value_field)
	shell.detail_body.add_child(val_row)

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", HudStyle.GAP)
	session_only_box.name = "SessionOnly"
	session_only_box.text = "This session only (do not write to file)"
	session_only_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(session_only_box)
	session_only_box.toggled.connect(func(_on: bool) -> void: _on_edited())
	opt_row.add_child(session_only_box)
	HudStyle.window_button(persist_button, "Save as default", &"", _persist_session_var)
	persist_button.name = "SaveAsDefault"
	persist_button.visible = false
	opt_row.add_child(persist_button)
	shell.detail_body.add_child(opt_row)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.detail_body.add_child(spacer)

	HudStyle.bare_button(ref_toggle, "▸ Built-in & live variables ($target, $selected, $effort, $gmcp…)", HudStyle.SMALL_SIZE)
	ref_toggle.name = "BuiltinVarsToggle"
	ref_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ref_toggle.pressed.connect(_toggle_ref)
	shell.detail_body.add_child(ref_toggle)
	ref_well.name = "BuiltinVarsRef"
	ref_well.visible = false
	ref_well.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var ref_col := VBoxContainer.new()
	ref_col.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	ref_well.add_child(ref_col)
	for entry: Array in BUILTIN_REF:
		var var_key: String = str(entry[0])
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP)
		var tok := HudStyle.text("$" + var_key, HudStyle.TINY_SIZE, &"accent")
		tok.add_theme_font_override(&"font", HudStyle.monospace())
		tok.custom_minimum_size.x = 128.0
		line.add_child(tok)
		var live_lbl := HudStyle.text("—", HudStyle.TINY_SIZE, &"text")
		live_lbl.add_theme_font_override(&"font", HudStyle.monospace())
		live_lbl.custom_minimum_size.x = 84.0
		live_lbl.clip_text = true
		ref_values[var_key] = live_lbl
		line.add_child(live_lbl)
		var desc := HudStyle.text(str(entry[1]), HudStyle.TINY_SIZE, &"text_dim")
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(desc)
		ref_col.add_child(line)
	shell.detail_body.add_child(ref_well)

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
	if ref_well.visible:
		_refresh_builtin_ref()
	_validate_and_update()

func _target_layer() -> InputProfile:
	return engine.core if shell.layer_picker.selected == 0 else engine.character

func _entries() -> Array[Array]:
	if engine == null:
		return []
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "vars", ALL_TABS), shell.filter.text, shell.current_scope, shell.show_overridden)
	var order: String = shell.effective_sort()
	RuleRows.sort(rows, order, [""], RuleRows.places_of(engine, order))
	return rows

func _fill_table() -> void:
	shell.list.clear()
	var top: TreeItem = shell.list.create_item()
	shown = _entries()
	var played: String = RuleRows.played_name(engine, character_label)
	var saved_count: int = 0
	var live_count: int = 0
	for row: Array in shown:
		if str(row[3]) == RuleRows.SESSION:
			live_count += 1
		else:
			saved_count += 1
	shell.count_label.text = "%d saved · %d session" % [saved_count, live_count]
	if shown.is_empty():
		var none: TreeItem = shell.head_item(top, "No variables yet — click + New to add one." if shell.filter.text.strip_edges().is_empty() else "Nothing matches.")
		none.set_custom_color(0, HudStyle.ink(shell.list, &"text_dim"))
		shell.fit_columns()
		return
	var saved_head: TreeItem = null
	var live_head: TreeItem = null
	for index: int in range(shown.size()):
		var row: Array = shown[index]
		var over: String = str(row[RuleRows.INFO]["over"])
		var is_session: bool = str(row[3]) == RuleRows.SESSION
		var parent: TreeItem = top
		if is_session:
			if live_head == null:
				live_head = shell.head_item(top, "Session & live")
			parent = live_head
		else:
			if saved_head == null:
				saved_head = shell.head_item(top, "Saved defaults")
			parent = saved_head
		var item: TreeItem = shell.list.create_item(parent)
		item.set_metadata(0, index)
		if not over.is_empty():
			for at: int in range(2):
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, shell.strike_cell.bind(at))
		item.set_text(0, "$" + str(row[0]))
		item.set_text(1, str(row[2]))
		item.set_text(2, "session" if is_session else RuleRows.shown_source(engine, str(row[3]), played))
		item.set_tooltip_text(0, "$" + str(row[0]))
		item.set_tooltip_text(1, str(row[2]))
		for at: int in range(3):
			var token: StringName = &"text_dim" if not over.is_empty() or (at == 2 and is_session) else (&"accent" if at == 2 else &"text")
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
	value_field.text = ""
	session_only_box.set_pressed_no_signal(false)
	persist_button.visible = false
	shell.layer_picker.select(1 if not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), true)
	shell.detail_title.text = "New variable"
	shell.set_origin("New", &"accent")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	var row: Array = shown[index]
	shell.select_index(index)
	_syncing = true
	picked_from = str(row[3])
	picked_key = str(row[RuleRows.INFO]["key"])
	var is_session: bool = picked_from == RuleRows.SESSION
	name_field.text = str(row[0])
	value_field.text = str(row[2])
	session_only_box.set_pressed_no_signal(is_session)
	persist_button.visible = is_session
	shell.layer_picker.select(1 if picked_from != "core" and not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), false)
	shell.detail_title.text = "$" + str(row[0])
	var played: String = RuleRows.played_name(engine, character_label)
	shell.set_origin("Session only" if is_session else RuleRows.shown_source(engine, picked_from, played),
		&"partial" if is_session else &"good")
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

func _toggle_ref() -> void:
	ref_well.visible = not ref_well.visible
	ref_toggle.text = ("▾ " if ref_well.visible else "▸ ") + "Built-in & live variables ($target, $selected, $effort, $gmcp…)"
	if ref_well.visible:
		_refresh_builtin_ref()

func _refresh_builtin_ref() -> void:
	for var_key: String in ref_values:
		var lbl: Label = ref_values[var_key]
		var live_val: String = ""
		if engine != null:
			var raw: Variant = engine.value_of(var_key, {})
			if raw != null:
				live_val = str(raw)
		lbl.text = live_val if not live_val.is_empty() else "—"
		HudStyle.tint(lbl, &"text" if not live_val.is_empty() else &"text_dim")

func duplicate_entry() -> void:
	if picked_key.is_empty():
		return
	shell.clear_selection()
	picked_from = ""
	picked_key = ""
	shell.detail_title.text = "Duplicate variable"
	shell.set_origin("Duplicate", &"accent")
	shell.fill_sections(_target_layer(), true)
	shell.set_dirty(true)
	_validate_and_update()
	shell.set_status("Change the variable name, then click Save to add a copy.", &"partial")
	if name_field.is_inside_tree() and name_field.is_visible_in_tree():
		name_field.grab_focus()

func move_layer_entry() -> void:
	if engine == null or not RuleRows.own(picked_from) or picked_key.is_empty() or session_only_box.button_pressed or shell.dirty:
		return
	if shell.layer_picker.is_item_disabled(1) or shell.save_button.disabled:
		return
	var from_name: String = picked_from
	var old_key: String = picked_key
	var from_layer: InputProfile = engine.core if from_name == "core" else engine.character
	var to_index: int = 1 if from_name == "core" else 0
	var to_layer: InputProfile = engine.core if to_index == 0 else engine.character
	var vname: String = name_field.text.strip_edges()
	var full_key: String = "var|" + vname
	if to_layer.has_line(full_key):
		var target_name: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Not moved: %s already defines $%s." % [target_name, vname], &"warning")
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
	if from_layer.has_line(old_key):
		engine.drop(from_layer, old_key)
		engine.changed.emit("vars", from_layer)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[0]) == vname and str(row[3]) == to_layer.name)
	if found >= 0:
		pick(found)
	var moved_to: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
	shell.set_status("Moved $%s to %s." % [vname, moved_to], &"good")

func _copy_usage() -> void:
	var vname: String = name_field.text.strip_edges()
	var token: String = "$" + (vname if not vname.is_empty() else "name")
	DisplayServer.clipboard_set(token)
	shell.set_status("Copied %s to clipboard." % token, &"good")

func _persist_session_var() -> void:
	session_only_box.button_pressed = false
	save_entry()

func _validate_and_update() -> void:
	var vname: String = name_field.text.strip_edges()
	usage_chip.text = "$" + (vname if not vname.is_empty() else "name")
	shell.layer_picker.disabled = session_only_box.button_pressed
	var problems: PackedStringArray = []
	if not vname.is_empty() and not CommandEngine.valid_name(vname):
		problems.append("%s is no variable name (letters, digits, _ . -)" % vname)
	shell.delete_button.disabled = vname.is_empty() or (picked_from != RuleRows.SESSION and not RuleRows.own(picked_from))
	shell.save_button.disabled = vname.is_empty() or not problems.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not session_only_box.button_pressed and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	if not problems.is_empty():
		shell.set_status(" · ".join(problems), &"warning")
	elif session_only_box.button_pressed:
		shell.set_status("Ready · applies to this session only", &"partial" if shell.dirty else &"text_dim")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")

func save_entry() -> bool:
	if engine == null or shell.save_button.disabled:
		return false
	var vname: String = name_field.text.strip_edges()
	var val: String = value_field.text.strip_edges()
	if session_only_box.button_pressed:
		engine.run("#var %s={%s}" % [vname, val])
	else:
		var where_flag: String = "-char " if shell.layer_picker.selected == 1 else "-core "
		var into: InputProfile = _target_layer()
		var full_key: String = "var|" + vname
		var line_text: String = "#var %s=%s" % [vname, InputProfile.written_body(val)]
		if not (picked_from == into.name and full_key == picked_key) and into.has_line(full_key) and into.line_of(full_key) != line_text:
			shell.set_status("Not saved: %s already defines $%s." % [RuleRows.shown_source(engine, into.name, RuleRows.played_name(engine, character_label)), vname], &"warning")
			return false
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
		engine.run("#var %s%s={%s}" % [where_flag, vname, val])
		if engine.stopped() and not move.is_empty():
			into.moves.erase(move)
			if renamed:
				into.held(picked_key)[RuleRows.id_of(picked_key)] = old_val
			return false
	if engine.stopped():
		return false
	shell.set_dirty(false)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[0]) == vname)
	if found >= 0:
		pick(found)
	shell.set_status("Saved $%s." % vname, &"good")
	return true

func remove_entry() -> void:
	if engine == null:
		return
	var vname: String = name_field.text.strip_edges()
	if vname.is_empty():
		return
	if picked_from == RuleRows.SESSION:
		engine.run("#unvar %s" % vname)
	else:
		var where_flag: String = "-char " if picked_from.begins_with("character:") else "-core "
		engine.run("#unvar %s%s" % [where_flag, vname])
	shell.set_dirty(false)
	refresh()
	new_entry()
	shell.set_status("Removed $%s." % vname, &"text_dim")

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from if not picked_from.is_empty() and picked_from != RuleRows.SESSION else _target_layer().name
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin:
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(_target_layer()))
