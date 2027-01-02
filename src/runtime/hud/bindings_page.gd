class_name BindingsPage
extends VBoxContainer

signal file_asked(path: String)
signal keymap_asked
signal guide_asked

const ALL_TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]
const KIND_BIND: int = 0
const KIND_LIST: int = 1
const TRIGGER_MODES: Array[String] = ["", "press", "release", "hold"]
const TRIGGER_LABELS: PackedStringArray = ["Auto", "On press", "On release", "Hold"]
const CONTEXT_ORDER: Array[String] = [InputBindings.PLAY, InputBindings.GLOBAL, InputBindings.LINE, InputBindings.TEXT, InputBindings.DIALOG]
const CONTEXT_LABELS: Dictionary[String, String] = {
	InputBindings.PLAY: "Play",
	InputBindings.GLOBAL: "Everywhere (Global)",
	InputBindings.LINE: "Command line",
	InputBindings.TEXT: "Text fields",
	InputBindings.DIALOG: "In windows",
}
const GROUP_ORDER: Array[String] = [
	"play_move", "play_combat", "play_slots", "play_dialogs", "play_mouse",
	"combos", InputBindings.GLOBAL, InputBindings.LINE, InputBindings.TEXT, InputBindings.DIALOG, "lists",
]
const GROUP_TITLES: Dictionary[String, String] = {
	"play_move": "Play · Movement & Doors",
	"play_combat": "Play · Combat",
	"play_slots": "Play · Slots & Quick",
	"play_dialogs": "Play · Windows & Utility",
	"play_mouse": "Play · Mouse & Clicks",
	"combos": "Two-key Combos",
	InputBindings.GLOBAL: "Everywhere (Global)",
	InputBindings.LINE: "Command Line",
	InputBindings.TEXT: "While Typing in a Field",
	InputBindings.DIALOG: "In Windows",
	"lists": "Cycle Lists (#list)",
}
const MOVE_WORDS: String = "Move key here"
const REPLACE_WORDS: String = "Replace & Save"

var engine: CommandEngine = null
var bindings: InputBindings = null
var slot_name_of: Callable
var character_label: String = ""
var shown: Array[Array] = []
var picked_from: String = ""
var picked_key: String = ""
var picked_verb: String = "bind"
var picked_original_input: String = ""
var picked_original_context: String = ""
var picked_original_command: String = ""
var move_onto: String = ""
var _syncing: bool = false

var shell := RuleEditorShell.new()
var keyboard_button := Button.new()
var kind_row := HBoxContainer.new()
var kind_picker := OptionButton.new()
var bind_fields := VBoxContainer.new()
var capture := KeyCaptureControl.new()
var context_row := HBoxContainer.new()
var context_picker := OptionButton.new()
var trigger_picker := OptionButton.new()
var conflict_banner := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var combo_banner := HudStyle.text("", HudStyle.TINY_SIZE, &"partial")
var code_box := CommandCodeBox.new()
var list_fields := VBoxContainer.new()
var list_name_field := LineEdit.new()
var list_options_field := LineEdit.new()
var list_hint := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")

func _init() -> void:
	name = "BindingsPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(shell)
	shell.configure_columns(["Input", "Command", "From"], [2, 4, 1], -1)
	HudStyle.window_button(keyboard_button, "Visual keymap…", &"", func() -> void: keymap_asked.emit())
	keyboard_button.name = "VisualKeymap"
	keyboard_button.tooltip_text = "Open the interactive keyboard and mouse layout"
	shell.extra_bar.add_child(keyboard_button)
	shell.reset_button.visible = true
	shell.reset_button.text = "Reset to built-in"

	kind_row.name = "BindKindRow"
	kind_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	kind_row.add_child(HudStyle.text("Type:", HudStyle.SMALL_SIZE, &"text_dim"))
	kind_picker.name = "BindKind"
	kind_picker.add_item("Key / Mouse binding (#bind)")
	kind_picker.add_item("Cycle list (#list)")
	kind_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(kind_picker)
	kind_picker.item_selected.connect(_on_kind_changed)
	kind_row.add_child(kind_picker)
	shell.detail_body.add_child(kind_row)

	bind_fields.name = "BindFields"
	bind_fields.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bind_fields.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(bind_fields)
	capture.input_changed.connect(_on_capture_changed)
	capture.capture_note.connect(func(words: String) -> void: shell.set_status(words, &"text_dim"))
	bind_fields.add_child(capture)

	context_row.name = "ContextTriggerRow"
	context_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	context_row.add_child(HudStyle.text("Context:", HudStyle.SMALL_SIZE, &"text_dim"))
	context_picker.name = "Context"
	context_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	context_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(context_picker)
	for ctx: String in CONTEXT_ORDER:
		context_picker.add_item(CONTEXT_LABELS[ctx])
	context_picker.item_selected.connect(func(_idx: int) -> void: _on_bind_field_edited())
	context_row.add_child(context_picker)
	context_row.add_child(HudStyle.text("When:", HudStyle.SMALL_SIZE, &"text_dim"))
	trigger_picker.name = "TriggerMode"
	trigger_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(trigger_picker)
	for label: String in TRIGGER_LABELS:
		trigger_picker.add_item(label)
	trigger_picker.item_selected.connect(func(_idx: int) -> void: _on_bind_field_edited())
	context_row.add_child(trigger_picker)
	bind_fields.add_child(context_row)

	conflict_banner.name = "ConflictBanner"
	conflict_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conflict_banner.visible = false
	bind_fields.add_child(conflict_banner)

	combo_banner.name = "ComboBanner"
	combo_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_banner.visible = false
	bind_fields.add_child(combo_banner)

	code_box.changed.connect(_on_bind_field_edited)
	code_box.guide_asked.connect(func() -> void: guide_asked.emit())
	bind_fields.add_child(code_box)

	list_fields.name = "ListFields"
	list_fields.visible = false
	list_fields.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(list_fields)
	list_fields.add_child(HudStyle.text("List name", HudStyle.TINY_SIZE, &"text_dim"))
	list_name_field.name = "ListName"
	list_name_field.placeholder_text = "e.g. mood, cast, view"
	list_name_field.add_theme_font_override(&"font", HudStyle.monospace())
	list_name_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	list_name_field.text_changed.connect(func(_t: String) -> void: _on_list_field_edited())
	list_fields.add_child(list_name_field)
	list_fields.add_child(HudStyle.text("Options (comma-separated, at least 2)", HudStyle.TINY_SIZE, &"text_dim"))
	list_options_field.name = "ListOptions"
	list_options_field.placeholder_text = "e.g. wimpy, normal, aggressive, berserk"
	list_options_field.add_theme_font_override(&"font", HudStyle.monospace())
	list_options_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	list_options_field.text_changed.connect(func(_t: String) -> void: _on_list_field_edited())
	list_fields.add_child(list_options_field)
	list_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_fields.add_child(list_hint)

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
	shell.reset_asked.connect(reset_entry)
	shell.duplicate_asked.connect(duplicate_entry)
	shell.move_layer_asked.connect(move_layer_entry)

func bind(with_engine: CommandEngine, with_bindings: InputBindings, label: String) -> void:
	engine = with_engine
	bindings = with_bindings
	character_label = label
	code_box.engine = engine

func open() -> void:
	capture.end_capture()
	shell.fill_layers(engine, RuleRows.played_name(engine, character_label))
	refresh()
	if picked_row().is_empty():
		new_entry()

func open_for_key(query: String) -> void:
	open()
	var wanted: String = query.strip_edges()
	if wanted.is_empty():
		return
	shell.filter.text = ""
	shell.set_scope(RuleRows.ALL)
	var exact: int = shown.find_custom(func(row: Array) -> bool:
		return str(row[RuleRows.INFO]["verb"]) == "bind" and str(row[0]).to_lower() == wanted.to_lower())
	if exact >= 0:
		pick(exact)
		return
	shell.filter.text = wanted
	refresh()
	if not shown.is_empty():
		pick(0)
	else:
		new_entry()
		capture.set_input_text(wanted)
		_on_capture_changed(wanted)

func open_for_command(command: String) -> void:
	open()
	new_entry()
	code_box.set_text_silent(command)
	_on_bind_field_edited()
	shell.set_status("Pick a key or mouse input for '%s', then click Save." % command, &"partial")

func close_capture() -> void:
	capture.end_capture()

func refresh() -> void:
	if engine == null:
		return
	var played: String = RuleRows.played_name(engine, character_label)
	shell.fill_layers(engine, played)
	shell.fill_scopes(engine, func(origin: String) -> String: return RuleRows.shown_source(engine, origin, played))
	_fill_table()
	if picked_row().is_empty() and not picked_key.is_empty():
		_forget_pick()
	_validate_and_update()

func _target_layer() -> InputProfile:
	return engine.core if shell.layer_picker.selected == 0 else engine.character

func _entries() -> Array[Array]:
	if engine == null:
		return []
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "bindings", ALL_TABS), shell.filter.text, shell.current_scope, shell.show_overridden)
	var order: String = shell.effective_sort()
	RuleRows.sort(rows, order, CONTEXT_ORDER + [RuleRows.OTHER], RuleRows.places_of(engine, order))
	return rows

func _group_for(row: Array) -> String:
	if str(row[RuleRows.INFO]["verb"]) == "list":
		return "lists"
	var ctx: String = str(row[1])
	if ctx != InputBindings.PLAY:
		return ctx
	var spec: InputBindings.Spec = InputBindings.parse(str(row[0]))
	if spec != null and InputBindings.is_combo(spec):
		return "combos"
	if spec != null and spec.mouse:
		return "play_mouse"
	var cat: StringName = KeymapOverlay.category_of(str(row[2]))
	if cat == &"move":
		return "play_move"
	if cat == &"combat":
		return "play_combat"
	if cat == &"slots":
		return "play_slots"
	return "play_dialogs"

func _on_release_warnings() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if bindings == null:
		return out
	for entry: Dictionary in bindings.on_release_keys():
		out[str(entry["input"])] = "%s runs on release because %s uses it" % [entry["input"], entry["combo"]]
	return out

func _built_in_under(key: String) -> String:
	if engine == null:
		return ""
	var found: String = ""
	for layer: InputProfile in engine.shipped:
		if key.begins_with("bind|"):
			found = str(layer.bindings.get(RuleRows.id_of(key), found))
		elif key.begins_with("list|"):
			found = str(layer.lists.get(RuleRows.id_of(key), found))
	return found

func _fill_table() -> void:
	shell.list.clear()
	var top: TreeItem = shell.list.create_item()
	shown = _entries()
	var order: String = shell.effective_sort()
	var places: Dictionary = RuleRows.places_of(engine, order)
	var played: String = RuleRows.played_name(engine, character_label)
	var custom_count: int = 0
	var overridden_count: int = 0
	for row: Array in shown:
		if not str(row[RuleRows.INFO]["over"]).is_empty():
			overridden_count += 1
		elif str(row[3]) != "system":
			custom_count += 1
	var standing: int = shown.size() - overridden_count
	shell.count_label.text = "%d custom · %d total%s" % [custom_count, standing, " · %d overridden" % overridden_count if overridden_count > 0 else ""]
	if shown.is_empty():
		var empty_text: String = "No custom bindings yet." if shell.current_scope == RuleRows.CUSTOM and shell.filter.text.strip_edges().is_empty() else "Nothing matches."
		var none: TreeItem = shell.head_item(top, empty_text)
		none.set_custom_color(0, HudStyle.ink(shell.list, &"text_dim"))
		shell.fit_columns()
		return
	var heads: Dictionary[String, TreeItem] = {}
	var turned: Dictionary[String, String] = _on_release_warnings()
	var ordered_indices: Array[int] = []
	if order == RuleRows.BY_NAME:
		var buckets: Dictionary[String, Array] = {}
		for idx: int in range(shown.size()):
			var grp: String = _group_for(shown[idx])
			if not buckets.has(grp):
				buckets[grp] = []
			buckets[grp].append(idx)
		for grp: String in GROUP_ORDER:
			if buckets.has(grp):
				for idx: Variant in buckets[grp]:
					ordered_indices.append(int(idx))
	else:
		for idx: int in range(shown.size()):
			ordered_indices.append(idx)
	for index: int in ordered_indices:
		var row: Array = shown[index]
		var parent: TreeItem = top
		var over: String = str(row[RuleRows.INFO]["over"])
		var verb: String = str(row[RuleRows.INFO]["verb"])
		if order != RuleRows.BY_NAME:
			var section: String = RuleRows.heading_of(row, places)
			var file_name: String = RuleRows.shown_source(engine, str(row[3]), played)
			var words: String = "%s · %s" % [file_name, section] if not section.is_empty() else file_name
			if not heads.has(words):
				heads[words] = shell.head_item(top, words)
			parent = heads[words]
		else:
			var grp: String = _group_for(row)
			if not heads.has(grp):
				heads[grp] = shell.head_item(top, GROUP_TITLES.get(grp, grp))
				if grp == "combos" and not turned.is_empty():
					shell.warning_item(heads[grp], "Run on release (combo): " + ", ".join(turned.keys()))
			parent = heads[grp]
		var item: TreeItem = shell.list.create_item(parent)
		item.set_metadata(0, index)
		if not over.is_empty():
			for at: int in range(2):
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, shell.strike_cell.bind(at))
		var left_label: String = str(row[0]) if verb == "bind" else "#list " + str(row[0])
		var command: String = str(row[2])
		var shown_cmd: String = display_command(command, verb)
		item.set_text(0, left_label)
		item.set_text(1, RuleRows.summary(shown_cmd, shell.filter.text) if not command.is_empty() else "(silenced)")
		var covered: String = _built_in_under(str(row[RuleRows.INFO]["key"])) if over.is_empty() and str(row[3]) != "system" else ""
		var from_text: String = RuleRows.shown_source(engine, str(row[3]), played)
		item.set_text(2, from_text + (" · over" if not covered.is_empty() else ""))
		item.set_tooltip_text(0, left_label)
		item.set_tooltip_text(1, "\n".join(CommandCodeBox.lines_of(command)) if verb == "bind" else command)
		if not over.is_empty():
			item.set_tooltip_text(2, "%s wins" % RuleRows.shown_source(engine, over, played))
		elif not covered.is_empty():
			item.set_tooltip_text(2, "Overrides built-in: %s" % covered)
		var is_custom: bool = str(row[3]) != "system"
		for at: int in range(3):
			var col_token: StringName = &"text"
			if not over.is_empty() or command.is_empty():
				col_token = &"text_dim"
			elif at == 2:
				col_token = &"accent" if is_custom else &"text_dim"
			item.set_custom_color(at, HudStyle.ink(shell.list, col_token))
		if verb == "bind" and str(row[1]) == InputBindings.PLAY and turned.has(str(row[0])):
			shell.warning_item(item, turned[str(row[0])])
	shell.fit_columns()

func picked_row() -> Array:
	var item: TreeItem = shell.list.get_selected()
	if item == null or item.get_metadata(0) == null or int(item.get_metadata(0)) >= shown.size():
		return []
	return shown[int(item.get_metadata(0))]

func _forget_pick() -> void:
	picked_from = ""
	picked_key = ""
	picked_verb = "bind"
	picked_original_input = ""
	picked_original_context = ""
	picked_original_command = ""
	move_onto = ""
	shell.fill_sections(_target_layer(), true)

func new_entry() -> void:
	shell.clear_selection()
	capture.end_capture()
	_syncing = true
	_forget_pick()
	kind_picker.disabled = false
	kind_picker.select(KIND_BIND)
	_apply_kind_visibility(KIND_BIND)
	capture.set_input_text("")
	context_picker.select(0)
	trigger_picker.select(0)
	code_box.set_text_silent("")
	list_name_field.text = ""
	list_options_field.text = ""
	shell.layer_picker.select(1 if not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), true)
	shell.detail_title.text = "New binding"
	shell.set_origin("New", &"accent")
	shell.save_button.text = "Save"
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	var row: Array = shown[index]
	shell.select_index(index)
	capture.end_capture()
	_syncing = true
	move_onto = ""
	picked_from = str(row[3])
	picked_key = str(row[RuleRows.INFO]["key"])
	picked_verb = str(row[RuleRows.INFO]["verb"])
	shell.layer_picker.select(1 if picked_from != "core" and not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), false)
	kind_picker.disabled = true
	if picked_verb == "list":
		kind_picker.select(KIND_LIST)
		_apply_kind_visibility(KIND_LIST)
		list_name_field.text = str(row[0])
		list_options_field.text = str(row[2])
		shell.detail_title.text = "Cycle list · %s" % str(row[0])
	else:
		kind_picker.select(KIND_BIND)
		_apply_kind_visibility(KIND_BIND)
		var raw_input: String = str(row[0])
		var mode_idx: int = 0
		for at: int in range(1, TRIGGER_MODES.size()):
			var prefix: String = TRIGGER_MODES[at] + ":"
			if raw_input.begins_with(prefix):
				mode_idx = at
				raw_input = raw_input.trim_prefix(prefix)
				break
		trigger_picker.select(mode_idx)
		context_picker.select(maxi(CONTEXT_ORDER.find(str(row[1])), 0))
		capture.set_input_text(raw_input)
		var lines_text: String = "\n".join(CommandCodeBox.lines_of(str(row[2])))
		code_box.set_text_silent(lines_text)
		picked_original_input = _binding_input_text()
		picked_original_context = CONTEXT_ORDER[context_picker.selected]
		picked_original_command = code_box.joined_commands()
		shell.detail_title.text = str(row[0])
	_update_origin_badge(row)
	shell.save_button.text = "Save"
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

func revert_entry() -> void:
	var item: TreeItem = shell.list.get_selected()
	if item != null and item.get_metadata(0) != null:
		pick(int(item.get_metadata(0)))
	else:
		new_entry()

func _update_origin_badge(row: Array) -> void:
	var origin: String = str(row[3])
	var played: String = RuleRows.played_name(engine, character_label)
	var label: String = RuleRows.shown_source(engine, origin, played)
	var covered: String = _built_in_under(str(row[RuleRows.INFO]["key"])) if origin != "system" else ""
	if origin == "system":
		shell.set_origin("Built-in", &"text_dim")
	elif not covered.is_empty():
		shell.set_origin("%s · over built-in" % label, &"accent")
	elif RuleRows.own(origin):
		shell.set_origin(label, &"good")
	else:
		shell.set_origin("Include · " + label, &"text_dim")

func _on_kind_changed(index: int) -> void:
	if _syncing:
		return
	_apply_kind_visibility(index)
	shell.detail_title.text = "New cycle list" if index == KIND_LIST else "New binding"
	_validate_and_update()

func _apply_kind_visibility(kind_idx: int) -> void:
	bind_fields.visible = kind_idx == KIND_BIND
	list_fields.visible = kind_idx == KIND_LIST
	shell.reset_button.visible = kind_idx == KIND_BIND

func _on_capture_changed(_written: String) -> void:
	if _syncing:
		return
	move_onto = ""
	shell.save_button.text = "Save"
	shell.set_dirty(true)
	_validate_and_update()

func _on_bind_field_edited() -> void:
	if _syncing:
		return
	move_onto = ""
	shell.save_button.text = "Save"
	shell.set_dirty(true)
	_validate_and_update()

func _on_list_field_edited() -> void:
	if _syncing:
		return
	shell.set_dirty(true)
	_validate_and_update()

func _binding_input_text() -> String:
	var raw: String = capture.current_text()
	var mode: String = TRIGGER_MODES[trigger_picker.selected] if trigger_picker.selected >= 0 and trigger_picker.selected < TRIGGER_MODES.size() else ""
	if not mode.is_empty() and not raw.is_empty() and not (raw.begins_with("press:") or raw.begins_with("release:") or raw.begins_with("hold:")):
		return mode + ":" + raw
	return raw

func _binding_key() -> String:
	var raw: String = capture.current_text()
	if raw.is_empty():
		return ""
	var ctx: String = CONTEXT_ORDER[maxi(context_picker.selected, 0)]
	return InputBindings.key_of(ctx + ":" + _binding_input_text())

func _sync_chips_for_spec(spec: InputBindings.Spec) -> void:
	var chips := PackedStringArray(["$target", "$door", "$0"])
	if spec != null and spec.mouse and not spec.on.is_empty():
		var thing_var: String = "$" + spec.on
		if thing_var not in chips:
			chips.insert(0, thing_var)
		if spec.on == "door" and "$dir" not in chips:
			chips.insert(1, "$dir")
	code_box.set_chips(chips)

func _validate_and_update() -> void:
	if engine == null:
		return
	var is_list: bool = kind_picker.selected == KIND_LIST
	if is_list:
		_validate_list()
		return
	var raw: String = capture.current_text()
	var base_spec: InputBindings.Spec = InputBindings.parse(raw)
	_sync_chips_for_spec(base_spec)
	var is_combo_in: bool = base_spec != null and InputBindings.is_combo(base_spec)
	var is_mouse_in: bool = base_spec != null and base_spec.mouse
	var is_wheel_in: bool = is_mouse_in and CameraPointer.is_wheel(base_spec.button)
	var lock_trigger: bool = is_combo_in or is_wheel_in or (is_mouse_in and (base_spec.double or not base_spec.on.is_empty()))
	trigger_picker.disabled = lock_trigger
	if lock_trigger and trigger_picker.selected != 0:
		_syncing = true
		trigger_picker.select(0)
		_syncing = false
	trigger_picker.tooltip_text = "Combos always run on key release" if is_combo_in else ("Scroll and target clicks run on press" if lock_trigger else "When this binding fires")
	if is_combo_in and context_picker.selected != 0:
		_syncing = true
		context_picker.select(0)
		_syncing = false
	context_picker.disabled = is_combo_in or (is_mouse_in and not InputBindings.may_be_global_mouse(base_spec))
	if context_picker.disabled and context_picker.selected != 0:
		_syncing = true
		context_picker.select(0)
		_syncing = false
	var problems: PackedStringArray = []
	var key: String = _binding_key()
	if not raw.is_empty() and key.is_empty():
		problems.append("'%s' is not a valid key, combo, or mouse input" % raw)
	elif not key.is_empty() and bindings != null:
		var refused: String = bindings.refusal(key, code_box.joined_commands())
		if not refused.is_empty():
			problems.append(refused)
	problems.append_array(code_box.syntax_problems())
	_update_conflict_and_combo_banners(key, base_spec)
	var row: Array = picked_row()
	var origin: String = str(row[3]) if row.size() > 3 else ""
	var has_user_override: bool = not key.is_empty() and (engine.core.bindings.has(key) or engine.character.bindings.has(key))
	shell.reset_button.disabled = not has_user_override
	shell.delete_button.text = "Silence key" if origin == "system" else "Delete"
	shell.delete_button.disabled = raw.is_empty() or (row.is_empty() and not has_user_override)
	shell.save_button.disabled = raw.is_empty() or not problems.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	if not problems.is_empty():
		shell.set_status(" · ".join(problems), &"warning")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")

func _update_conflict_and_combo_banners(key: String, base_spec: InputBindings.Spec) -> void:
	conflict_banner.visible = false
	combo_banner.visible = false
	if key.is_empty() or bindings == null:
		return
	var owner: Dictionary = bindings.slot_owner(key)
	var wanted_cmd: String = code_box.joined_commands().strip_edges()
	var same_slot: bool = not picked_key.is_empty() and InputBindings.slot_of(RuleRows.id_of(picked_key)) == InputBindings.slot_of(key)
	if not owner.is_empty():
		var owner_cmd: String = str(owner["command"])
		var owner_src: String = str(owner["source"])
		var owner_key: String = str(owner["key"])
		var played: String = RuleRows.played_name(engine, character_label)
		var shown_input: String = InputBindings.shown_key(key)
		if owner_src == "system" and not owner_cmd.is_empty() and owner_cmd != wanted_cmd:
			conflict_banner.text = "%s is built-in (%s) — saving overrides it (Reset restores it anytime)." % [shown_input, owner_cmd]
			HudStyle.tint(conflict_banner, &"partial")
			conflict_banner.visible = true
		elif owner_src != "system" and not owner_cmd.is_empty() and not same_slot:
			conflict_banner.text = "%s is already bound to \"%s\" (%s)." % [shown_input, owner_cmd, RuleRows.shown_source(engine, owner_src, played)]
			HudStyle.tint(conflict_banner, &"warning")
			conflict_banner.visible = true
		elif owner_src.begins_with("character:") and shell.layer_picker.selected == 0 and not owner_cmd.is_empty() and owner_cmd != wanted_cmd:
			conflict_banner.text = "%s binds %s to \"%s\" and will win over Core." % [RuleRows.shown_source(engine, owner_src, played), shown_input, owner_cmd]
			HudStyle.tint(conflict_banner, &"warning")
			conflict_banner.visible = true
		elif owner_key != key and not owner_cmd.is_empty() and owner_cmd != wanted_cmd:
			conflict_banner.text = "Replaces %s (%s) on the same press slot." % [InputBindings.shown_key(owner_key), owner_cmd]
			HudStyle.tint(conflict_banner, &"warning")
			conflict_banner.visible = true
	var ctx: String = key.get_slice("|", 0)
	if ctx == InputBindings.GLOBAL:
		var play_match: Dictionary = bindings.slot_owner(InputBindings.PLAY + "|" + key.substr(key.find("|") + 1))
		if not play_match.is_empty() and not str(play_match["command"]).is_empty():
			combo_banner.text = "Everywhere (Global) runs ahead of Play (%s)." % str(play_match["command"])
			combo_banner.visible = true
	if base_spec != null and InputBindings.is_combo(base_spec):
		var notes: PackedStringArray = []
		for code: Key in base_spec.combo:
			var kname: String = InputBindings.key_name(code)
			var mods: PackedStringArray = []
			if base_spec.ctrl:
				mods.append("Ctrl")
			if base_spec.alt:
				mods.append("Alt")
			if base_spec.shift:
				mods.append("Shift")
			if base_spec.meta:
				mods.append("Meta")
			mods.append(kname)
			var member_text: String = "+".join(mods)
			var member_owner: Dictionary = bindings.slot_owner(InputBindings.PLAY + "|" + member_text)
			if not member_owner.is_empty() and not str(member_owner["command"]).is_empty():
				notes.append("%s (%s)" % [member_text, str(member_owner["command"])])
		if not notes.is_empty():
			combo_banner.text = "Combo keeps %s bound — tapped alone, %s run on clean release." % [" and ".join(notes), "it will" if notes.size() == 1 else "they will"]
			combo_banner.visible = true

func _validate_list() -> void:
	var lname: String = list_name_field.text.strip_edges().to_lower()
	var opts: PackedStringArray = InputBindings.list_options(list_options_field.text)
	var problems: PackedStringArray = []
	if not lname.is_empty() and not CommandEngine.valid_name(lname):
		problems.append("%s is not a valid list name" % lname)
	if not lname.is_empty() and opts.size() < 2:
		problems.append("Enter at least two comma-separated options")
	list_hint.text = "Bind any key to #cycle %s to toggle or step through these options." % (lname if not lname.is_empty() else "NAME")
	shell.delete_button.text = "Delete"
	shell.delete_button.disabled = picked_key.is_empty() or not RuleRows.own(picked_from)
	shell.save_button.disabled = lname.is_empty() or not problems.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	if not problems.is_empty():
		shell.set_status(" · ".join(problems), &"warning")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")

func _moved_from() -> String:
	if picked_original_input.is_empty():
		return ""
	var ctx: String = CONTEXT_ORDER[maxi(context_picker.selected, 0)]
	if picked_original_command != code_box.joined_commands() or code_box.joined_commands().strip_edges().is_empty() or picked_original_context != ctx:
		return ""
	if InputBindings.key_of(ctx + ":" + picked_original_input) == _binding_key():
		return ""
	return picked_original_input if ctx == InputBindings.PLAY else ctx + ":" + picked_original_input

func _hides_character_key(key: String) -> bool:
	if key.is_empty() or shell.layer_picker.selected != 0 or (picked_from == "core" and "bind|" + key == picked_key):
		return false
	return not str(engine.character.bindings.get(key, "")).is_empty() and engine.character.bindings[key] != code_box.joined_commands()

func save_entry() -> bool:
	if engine == null or shell.save_button.disabled:
		return false
	if kind_picker.selected == KIND_LIST:
		return _save_list()
	var key: String = _binding_key()
	if key.is_empty():
		return false
	var into: InputProfile = _target_layer()
	var full_key: String = "bind|" + key
	var commands: String = code_box.joined_commands()
	var owner: Dictionary = bindings.slot_owner(key) if bindings != null else {}
	var same_slot: bool = not picked_key.is_empty() and InputBindings.slot_of(RuleRows.id_of(picked_key)) == InputBindings.slot_of(key)
	var user_taken: bool = not owner.is_empty() and str(owner["source"]) != "system" and not str(owner["command"]).is_empty() and not same_slot
	var over_char: bool = _hides_character_key(key)
	if (user_taken or over_char) and move_onto != full_key:
		move_onto = full_key
		shell.save_button.text = MOVE_WORDS if not _moved_from().is_empty() else REPLACE_WORDS
		shell.set_status("Click \"%s\" again to confirm replacing %s." % [shell.save_button.text, InputBindings.shown_key(key)], &"warning")
		return false
	var moving: String = _moved_from()
	if over_char:
		engine.run("#unbind -char %s" % InputBindings.shown_key(key))
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	var ctx: String = CONTEXT_ORDER[maxi(context_picker.selected, 0)]
	var bound_input: String = _binding_input_text()
	var input_word: String = bound_input if ctx == InputBindings.PLAY else ctx + ":" + bound_input
	var line_text: String = "#bind %s=%s" % [InputBindings.shown_key(key), InputProfile.written_body(commands)]
	var move: Dictionary = {}
	var renamed: bool = not moving.is_empty() and not picked_key.is_empty() and picked_from == into.name and full_key != picked_key and not into.has_line(full_key) and into.has_line(picked_key)
	var old_val: Variant = into.held(picked_key).get(RuleRows.id_of(picked_key)) if renamed else null
	if renamed:
		move = {"from": picked_key, "key": full_key, "line": line_text}
		into.held(picked_key).erase(RuleRows.id_of(picked_key))
	elif picked_key.is_empty() and shell.section_picker.selected > 0 and not into.has_line(full_key):
		move = {"heading": shell.section_picker.get_item_text(shell.section_picker.selected), "key": full_key, "line": line_text}
	if not move.is_empty():
		into.moves.append(move)
	engine.run("#bind %s%s={%s}" % [layer_flag, input_word, commands])
	if engine.stopped():
		if not move.is_empty():
			into.moves.erase(move)
			if renamed:
				into.held(picked_key)[RuleRows.id_of(picked_key)] = old_val
		return false
	if not moving.is_empty():
		engine.run("#unbind %s%s" % [layer_flag, moving])
	move_onto = ""
	shell.save_button.text = "Save"
	shell.set_dirty(false)
	var saved_to: String = into.name
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool:
		return str(row[RuleRows.INFO]["key"]) == full_key and (str(row[3]) == saved_to or not shell.show_overridden))
	if found >= 0:
		pick(found)
	var covered: String = _built_in_under(full_key)
	var receipt: String = "Saved %s%s." % [InputBindings.shown_key(key), " (over built-in: %s)" % covered if not covered.is_empty() and covered != commands else ""]
	if not moving.is_empty():
		var old_key: String = InputBindings.key_of(moving)
		if not _built_in_under("bind|" + old_key).is_empty():
			receipt += " · %s now does nothing (Reset to built-in restores it)." % InputBindings.shown_key(old_key)
	shell.set_status(receipt, &"good")
	return true

func _save_list() -> bool:
	var lname: String = list_name_field.text.strip_edges().to_lower()
	var opts: String = list_options_field.text.strip_edges()
	var into: InputProfile = _target_layer()
	var full_key: String = "list|" + lname
	if not (picked_from == into.name and full_key == picked_key) and into.has_line(full_key):
		shell.set_status("Not saved: %s already has cycle list %s." % [RuleRows.shown_source(engine, into.name, RuleRows.played_name(engine, character_label)), lname], &"warning")
		return false
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	engine.run("#list %s%s=%s" % [layer_flag, lname, opts])
	if engine.stopped():
		return false
	shell.set_dirty(false)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == full_key and str(row[3]) == into.name)
	if found >= 0:
		pick(found)
	shell.set_status("Saved cycle list %s." % lname, &"good")
	return true

func remove_entry() -> void:
	if engine == null:
		return
	if kind_picker.selected == KIND_LIST:
		if not picked_key.is_empty() and RuleRows.own(picked_from):
			var from: InputProfile = engine.core if picked_from == "core" else engine.character
			engine.drop(from, picked_key)
			engine.changed.emit("bindings", from)
			refresh()
			new_entry()
		return
	var key: String = _binding_key()
	if key.is_empty():
		return
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	engine.run("#unbind %s%s" % [layer_flag, InputBindings.shown_key(key)])
	shell.set_dirty(false)
	refresh()
	new_entry()
	shell.set_status("Removed %s." % InputBindings.shown_key(key), &"text_dim")

func reset_entry() -> void:
	var key: String = _binding_key()
	if engine == null or key.is_empty():
		return
	engine.reset_binding(key)
	shell.set_dirty(false)
	refresh()
	var played: String = RuleRows.played_name(engine, character_label)
	shell.set_status(engine.reset_words(key, func(origin: String) -> String: return RuleRows.shown_source(engine, origin, played)), &"good")

func display_command(command: String, verb: String) -> String:
	if verb != "bind" or not slot_name_of.is_valid():
		return command
	var trimmed: String = command.strip_edges()
	if not trimmed.begins_with("#slot "):
		return command
	var rest: String = trimmed.trim_prefix("#slot ").strip_edges()
	if not rest.is_valid_int():
		return command
	var label: String = str(slot_name_of.call(rest.to_int()))
	return "%s → %s" % [trimmed, label] if not label.is_empty() else command

func duplicate_entry() -> void:
	if picked_key.is_empty():
		return
	shell.clear_selection()
	capture.end_capture()
	_forget_pick()
	kind_picker.disabled = false
	shell.detail_title.text = "Duplicate cycle list" if kind_picker.selected == KIND_LIST else "Duplicate binding"
	shell.set_origin("Duplicate", &"accent")
	shell.save_button.text = "Save"
	shell.set_dirty(true)
	_validate_and_update()
	shell.set_status("Change the key or list name, then click Save to add a copy.", &"partial")

func _layer_has_slot(layer: InputProfile, bind_id: String) -> bool:
	var wanted_slot: String = InputBindings.slot_of(bind_id)
	if wanted_slot.is_empty():
		return false
	for existing: String in layer.bindings:
		if InputBindings.slot_of(existing) == wanted_slot:
			return true
	return false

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
	var slot_clash: bool = kind_picker.selected == KIND_BIND and _layer_has_slot(to_layer, RuleRows.id_of(old_key))
	if to_layer.has_line(old_key) or slot_clash:
		var target_name: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Not moved: %s already has a binding on this key slot." % target_name if kind_picker.selected == KIND_BIND else "Not moved: %s already has this cycle list." % target_name, &"warning")
		return
	var prev_idx: int = shell.layer_picker.selected
	var prev_verb: String = picked_verb
	var prev_orig_input: String = picked_original_input
	var prev_orig_ctx: String = picked_original_context
	var prev_orig_cmd: String = picked_original_command
	shell.layer_picker.select(to_index)
	_forget_pick()
	if kind_picker.selected == KIND_BIND:
		var target_key: String = _binding_key()
		move_onto = "bind|" + target_key if not target_key.is_empty() else old_key
	if not save_entry():
		shell.layer_picker.select(prev_idx)
		picked_from = from_name
		picked_key = old_key
		picked_verb = prev_verb
		picked_original_input = prev_orig_input
		picked_original_context = prev_orig_ctx
		picked_original_command = prev_orig_cmd
		move_onto = ""
		return
	var saved_key: String = picked_key if not picked_key.is_empty() else old_key
	if from_layer.has_line(old_key):
		engine.drop(from_layer, old_key)
		engine.changed.emit("bindings", from_layer)
	if saved_key != old_key and from_layer == engine.character and from_layer.has_line(saved_key):
		engine.drop(from_layer, saved_key)
		engine.changed.emit("bindings", from_layer)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == saved_key and str(row[3]) == to_layer.name)
	if found >= 0:
		pick(found)
	var moved_to: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
	shell.set_status("Moved to %s." % moved_to, &"good")

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from
	if origin.is_empty():
		origin = shell.current_scope if shell.current_scope not in [RuleRows.ALL, RuleRows.CUSTOM, RuleRows.CHARACTER] else _target_layer().name
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin or (shell.current_scope == RuleRows.CHARACTER and picked_from.is_empty() and layer == engine.character):
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(_target_layer()))
