class_name ActionsPage
extends VBoxContainer

signal file_asked(path: String)
signal guide_asked
signal assign_switch_asked(action_label: String)

const ALL_TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]
const TYPE_ACTION: int = 0
const TYPE_EVENT: int = 1
const FILTER_ALL: int = 0
const FILTER_ACTION: int = 1
const FILTER_EVENT: int = 2
const ON_COL: int = 0

var engine: CommandEngine = null
var character_label: String = ""
var shown: Array[Array] = []
var picked_from: String = ""
var picked_key: String = ""
var _syncing: bool = false
var _event_names: PackedStringArray = []

var shell := RuleEditorShell.new()
var kind_filter := OptionButton.new()
var type_row := HBoxContainer.new()
var type_picker := OptionButton.new()
var label_field := LineEdit.new()
var enabled_box := CheckBox.new()
var pattern_pane := VBoxContainer.new()
var pattern_field := LineEdit.new()
var test_line := LineEdit.new()
var test_result := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var event_pane := VBoxContainer.new()
var event_picker := OptionButton.new()
var event_field := LineEdit.new()
var event_desc := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var code_box := CommandCodeBox.new()
var switch_bar := HBoxContainer.new()
var switch_tip := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var put_switch_button := Button.new()

func _init() -> void:
	name = "ActionsPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(shell)
	shell.configure_columns(["On", "Trigger", "Runs", "From"], [0, 3, 3, 1], ON_COL)

	kind_filter.name = "ActionKindFilter"
	kind_filter.add_item("All triggers")
	kind_filter.add_item("Line actions")
	kind_filter.add_item("Game events")
	kind_filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(kind_filter)
	kind_filter.item_selected.connect(func(_i: int) -> void: refresh())
	shell.extra_bar.add_child(kind_filter)

	type_row.name = "TriggerHeader"
	type_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	type_picker.name = "TriggerType"
	type_picker.add_item("Line action (#action)")
	type_picker.add_item("Game event (#event)")
	type_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(type_picker)
	type_picker.item_selected.connect(_on_type_changed)
	type_row.add_child(type_picker)
	label_field.name = "RuleLabel"
	label_field.placeholder_text = "Optional label (e.g. hunger)"
	label_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_field.add_theme_font_override(&"font", HudStyle.monospace())
	label_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	label_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	type_row.add_child(label_field)
	enabled_box.name = "RuleEnabled"
	enabled_box.text = "Enabled"
	enabled_box.button_pressed = true
	enabled_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(enabled_box)
	enabled_box.toggled.connect(func(_on: bool) -> void: _on_edited())
	type_row.add_child(enabled_box)
	shell.detail_body.add_child(type_row)

	pattern_pane.name = "PatternPane"
	pattern_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(pattern_pane)
	var pat_head := HBoxContainer.new()
	pat_head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	pat_head.add_child(HudStyle.text("Pattern", HudStyle.TINY_SIZE, &"text_dim"))
	var pat_gap := Control.new()
	pat_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pat_head.add_child(pat_gap)
	for token: String in ["^", "$1", "&1", "\\="]:
		var chip := HudStyle.window_button(null, token, &"", _insert_pattern.bind(token))
		chip.add_theme_font_override(&"font", HudStyle.monospace())
		pat_head.add_child(chip)
	pattern_pane.add_child(pat_head)
	pattern_field.name = "Pattern"
	pattern_field.placeholder_text = "^You are hungry.  ($1 one word, &1 any text)"
	pattern_field.add_theme_font_override(&"font", HudStyle.monospace())
	pattern_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	pattern_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	pattern_pane.add_child(pattern_field)
	var test_card := PanelContainer.new()
	test_card.name = "PatternTestCard"
	test_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var test_col := VBoxContainer.new()
	test_col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_card.add_child(test_col)
	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	test_row.add_child(HudStyle.text("Test line:", HudStyle.TINY_SIZE, &"text_dim"))
	test_line.name = "PatternTestInput"
	test_line.placeholder_text = "Paste a sample MUME line to test match…"
	test_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_line.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	test_line.text_changed.connect(func(_t: String) -> void: _update_pattern_test())
	test_row.add_child(test_line)
	test_col.add_child(test_row)
	test_result.name = "PatternTestResult"
	test_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	test_col.add_child(test_result)
	pattern_pane.add_child(test_card)

	event_pane.name = "EventPane"
	event_pane.visible = false
	event_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	shell.detail_body.add_child(event_pane)
	var ev_row := HBoxContainer.new()
	ev_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	ev_row.add_child(HudStyle.text("Event:", HudStyle.SMALL_SIZE, &"text_dim"))
	event_picker.name = "EventPicker"
	event_picker.custom_minimum_size.x = 150.0
	event_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(event_picker)
	_populate_events()
	event_picker.item_selected.connect(_on_event_picked)
	ev_row.add_child(event_picker)
	event_field.name = "EventName"
	event_field.placeholder_text = "room, target, Char.Vitals, comm.tell…"
	event_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_field.add_theme_font_override(&"font", HudStyle.monospace())
	event_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	event_field.text_changed.connect(func(_t: String) -> void: _on_edited())
	ev_row.add_child(event_field)
	event_pane.add_child(ev_row)
	event_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_pane.add_child(event_desc)

	code_box.changed.connect(_on_edited)
	code_box.guide_asked.connect(func() -> void: guide_asked.emit())
	shell.detail_body.add_child(code_box)
	switch_bar.name = "SwitchRow"
	switch_bar.visible = false
	switch_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	switch_tip.name = "SwitchTip"
	switch_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	switch_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	switch_bar.add_child(switch_tip)
	HudStyle.window_button(put_switch_button, "Put switch on Slot…", &"", func() -> void:
		var lbl_now: String = label_field.text.strip_edges()
		if not lbl_now.is_empty():
			assign_switch_asked.emit(lbl_now))
	put_switch_button.name = "PutSwitchOnSlot"
	switch_bar.add_child(put_switch_button)
	shell.detail_body.add_child(switch_bar)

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
	shell.duplicate_asked.connect(duplicate_entry)
	shell.move_layer_asked.connect(move_layer_entry)

func _populate_events() -> void:
	event_picker.clear()
	_event_names.clear()
	event_picker.add_item("Pick an event…")
	_event_names.append("")
	for ev_name: String in EventNames.OWN:
		event_picker.add_item("Client · " + ev_name)
		_event_names.append(ev_name)
	var gmcp_names := PackedStringArray(ProtocolDecoder.known_names().keys())
	gmcp_names.sort()
	for pkg: String in gmcp_names:
		event_picker.add_item("GMCP · " + pkg)
		_event_names.append(pkg)
	for kind_id: String in ["comm.tell", "comm.gtell", "fight.engaged", "fight.death.other", "effect.spell.lost"]:
		event_picker.add_item("Kind · " + kind_id)
		_event_names.append(kind_id)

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
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, "actions", ALL_TABS), shell.filter.text, shell.current_scope, shell.show_overridden)
	if kind_filter.selected == FILTER_ACTION:
		rows = rows.filter(func(row: Array) -> bool: return str(row[RuleRows.INFO]["verb"]) == "action")
	elif kind_filter.selected == FILTER_EVENT:
		rows = rows.filter(func(row: Array) -> bool: return str(row[RuleRows.INFO]["verb"]) == "event")
	var order: String = shell.effective_sort()
	RuleRows.sort(rows, order, ["action", "event"], RuleRows.places_of(engine, order))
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
	shell.count_label.text = "%d %s%s" % [standing, "trigger" if standing == 1 else "triggers", " · %d overridden" % overridden_count if overridden_count > 0 else ""]
	if shown.is_empty():
		var none: TreeItem = shell.head_item(top, "No actions or events yet — click + New to add one." if shell.filter.text.strip_edges().is_empty() else "Nothing matches.")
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
		else:
			var grp_title: String = "Game events (#event)" if verb == "event" else "Line actions (#action)"
			if not heads.has(grp_title):
				heads[grp_title] = shell.head_item(top, grp_title)
			parent = heads[grp_title]
		var item: TreeItem = shell.list.create_item(parent)
		item.set_metadata(0, index)
		var off: bool = not bool(action.get("on", true))
		var label_str: String = str(action.get("label", ""))
		if over.is_empty() and not label_str.is_empty():
			item.set_cell_mode(ON_COL, TreeItem.CELL_MODE_CHECK)
			item.set_checked(ON_COL, not off)
			item.set_editable(ON_COL, true)
			item.set_tooltip_text(ON_COL, "Toggle #%s +%s / -%s" % [verb, label_str, label_str])
		if not over.is_empty():
			for at: int in [1, 2]:
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, shell.strike_cell.bind(at))
		var pat: String = str(action.get("pattern", str(row[0])))
		var display_trigger: String = ("[%s] %s" % [label_str, pat]) if not label_str.is_empty() else pat
		var cmd: String = str(row[2])
		item.set_text(1, display_trigger)
		item.set_text(2, RuleRows.summary(cmd, shell.filter.text))
		item.set_text(3, RuleRows.shown_source(engine, str(row[3]), played))
		item.set_tooltip_text(1, InputProfile.action_line(action) if not action.is_empty() else display_trigger)
		item.set_tooltip_text(2, "\n".join(CommandCodeBox.lines_of(cmd)))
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
	type_picker.select(TYPE_EVENT if kind_filter.selected == FILTER_EVENT else TYPE_ACTION)
	_apply_type(type_picker.selected)
	label_field.text = ""
	enabled_box.set_pressed_no_signal(true)
	pattern_field.text = ""
	event_picker.select(0)
	event_field.text = ""
	code_box.set_text_silent("")
	shell.layer_picker.select(1 if not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), true)
	shell.detail_title.text = "New game event" if type_picker.selected == TYPE_EVENT else "New line action"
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
	var is_ev: bool = verb == "event"
	type_picker.disabled = true
	type_picker.select(TYPE_EVENT if is_ev else TYPE_ACTION)
	_apply_type(TYPE_EVENT if is_ev else TYPE_ACTION)
	label_field.text = str(action.get("label", ""))
	enabled_box.set_pressed_no_signal(bool(action.get("on", true)))
	var pat: String = str(action.get("pattern", ""))
	if is_ev:
		event_field.text = pat
		var idx: int = _event_names.find(pat)
		event_picker.select(idx if idx >= 0 else 0)
	else:
		pattern_field.text = pat
	code_box.set_text_silent("\n".join(CommandCodeBox.lines_of(str(row[2]))))
	shell.layer_picker.select(1 if picked_from != "core" and not shell.layer_picker.is_item_disabled(1) else 0)
	shell.fill_sections(_target_layer(), false)
	shell.detail_title.text = str(action.get("label", pat)) if not str(action.get("label", "")).is_empty() else pat
	var played: String = RuleRows.played_name(engine, character_label)
	shell.set_origin(RuleRows.shown_source(engine, picked_from, played), &"good" if RuleRows.own(picked_from) else &"text_dim")
	shell.set_dirty(false)
	_syncing = false
	_validate_and_update()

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
	var lbl: String = str(action.get("label", ""))
	if lbl.is_empty():
		return
	engine.run("#%s %s%s" % [InputProfile.rule_of(action), "+" if on else "-", lbl])
	refresh()

func _on_type_changed(index: int) -> void:
	if _syncing:
		return
	_apply_type(index)
	shell.detail_title.text = "New game event" if index == TYPE_EVENT else "New line action"
	shell.set_dirty(true)
	_validate_and_update()

func _apply_type(index: int) -> void:
	var is_ev: bool = index == TYPE_EVENT
	pattern_pane.visible = not is_ev
	event_pane.visible = is_ev
	if is_ev:
		_sync_event_chips()
	else:
		code_box.set_chips(PackedStringArray(["$0", "$1", "$2", "$target", "$door"]))

func _on_event_picked(index: int) -> void:
	if index > 0 and index < _event_names.size():
		event_field.text = _event_names[index]
		_on_edited()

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

func _sync_event_chips() -> void:
	var ev: String = event_field.text.strip_edges()
	var chips := PackedStringArray(["$target", "$door"])
	if ev == EventNames.ROOM:
		chips = PackedStringArray(["$event.id", "$event.name", "$target"])
	elif ev == EventNames.TARGET:
		chips = PackedStringArray(["$event.word", "$event.name", "$target"])
	elif LineFates.is_kind_id(ev):
		chips = PackedStringArray(["$event.line", "$event.who", "$event.said", "$event.kind"])
	elif ProtocolDecoder.is_name(ev):
		chips = PackedStringArray(["$event.hp", "$event.mana", "$event.name", "$target"])
	code_box.set_chips(chips)

func _compose_head() -> String:
	var lbl: String = label_field.text.strip_edges()
	var on: bool = enabled_box.button_pressed
	if lbl.is_empty() and on:
		return ""
	return ">%s%s " % ["" if on else "-", lbl]

func _validate_and_update() -> void:
	var is_ev: bool = type_picker.selected == TYPE_EVENT
	var lbl: String = label_field.text.strip_edges()
	var problems: PackedStringArray = []
	if not lbl.is_empty() and not CommandEngine.valid_name(lbl):
		problems.append("%s is no label (letters, digits, _ . -)" % lbl)
	if is_ev:
		var ev: String = event_field.text.strip_edges()
		_sync_event_chips()
		if not ev.is_empty() and not EventNames.is_known(ev):
			problems.append("%s is not a known event name" % ev)
		if EventNames.OWN.has(ev):
			event_desc.text = EventNames.OWN[ev]
		elif LineFates.is_kind_id(ev):
			event_desc.text = "Line kind event: " + EventNames.KIND_FIELDS
		elif ProtocolDecoder.is_name(ev):
			event_desc.text = "GMCP package event: read fields via $event.<field>"
		else:
			event_desc.text = "Pick a client event, GMCP package, or line kind."
	else:
		var pat: String = pattern_field.text.strip_edges()
		if not pat.is_empty():
			var why: String = LineFates.pattern_error(pat)
			if not why.is_empty():
				problems.append(why)
		_update_pattern_test()
	problems.append_array(code_box.syntax_problems())
	switch_bar.visible = not lbl.is_empty() and not is_ev
	if switch_bar.visible:
		switch_tip.text = "Toggleable on any Action Bar slot as Switch: %s" % lbl
	var trigger_empty: bool = event_field.text.strip_edges().is_empty() if is_ev else pattern_field.text.strip_edges().is_empty()
	shell.delete_button.disabled = picked_key.is_empty() or not RuleRows.own(picked_from)
	shell.save_button.disabled = trigger_empty or code_box.joined_commands().is_empty() or not problems.is_empty()
	var can_move: bool = RuleRows.own(picked_from) and not picked_key.is_empty() and not shell.layer_picker.is_item_disabled(1)
	var move_label: String = "Move to %s" % (shell.layer_picker.get_item_text(1) if picked_from == "core" else "Core")
	shell.set_rule_actions(not picked_key.is_empty(), can_move, move_label)
	if not problems.is_empty():
		shell.set_status(" · ".join(problems), &"warning")
	else:
		var where: String = "Core" if shell.layer_picker.selected == 0 else shell.layer_picker.get_item_text(1)
		shell.set_status("Ready · saves to %s" % where, &"good" if shell.dirty else &"text_dim")

func _update_pattern_test() -> void:
	var pat: String = pattern_field.text.strip_edges()
	var sample: String = test_line.text
	if pat.is_empty():
		test_result.text = "Enter a pattern above to test it."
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
	var is_ev: bool = type_picker.selected == TYPE_EVENT
	var head: String = _compose_head()
	var commands: String = code_box.joined_commands()
	var into: InputProfile = _target_layer()
	var raw_line: String = "#event %s%s={%s}" % [head, event_field.text.strip_edges(), commands] if is_ev \
		else "#action %s%s={%s}" % [head, pattern_field.text.strip_edges().replace("\\=", "=").replace("=", "\\="), commands]
	var trial := InputProfile.new()
	var err: String = trial.read_line(raw_line)
	if not err.is_empty():
		shell.set_status(err, &"warning")
		return false
	var full_key: String = trial.taken_key
	var line_text: String = trial.line_of(full_key)
	if not (picked_from == into.name and full_key == picked_key) and into.has_line(full_key) and into.line_of(full_key) != line_text:
		shell.set_status("Not saved: %s already has this trigger." % RuleRows.shown_source(engine, into.name, RuleRows.played_name(engine, character_label)), &"warning")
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
	var layer_flag: String = "-char " if shell.layer_picker.selected == 1 else ""
	var verb: String = "event" if is_ev else "action"
	engine.run("#%s %s%s" % [verb, layer_flag, raw_line.trim_prefix("#%s " % verb)])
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
	shell.set_status("Saved %s." % ("game event" if is_ev else "line action"), &"good")
	return true

func remove_entry() -> void:
	if engine == null or picked_key.is_empty() or not RuleRows.own(picked_from):
		return
	var row: Array = picked_row()
	var action: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
	var verb: String = InputProfile.rule_of(action) if not action.is_empty() else ("event" if type_picker.selected == TYPE_EVENT else "action")
	var word: String = str(action.get("label", "")) if not str(action.get("label", "")).is_empty() else str(action.get("pattern", ""))
	var layer_flag: String = "-char " if picked_from.begins_with("character:") else "-core "
	engine.run("#un%s %s%s" % [verb, layer_flag, word])
	shell.set_dirty(false)
	refresh()
	new_entry()
	shell.set_status("Deleted rule.", &"text_dim")

func duplicate_entry() -> void:
	if picked_key.is_empty():
		return
	shell.clear_selection()
	picked_from = ""
	picked_key = ""
	type_picker.disabled = false
	shell.detail_title.text = "Duplicate game event" if type_picker.selected == TYPE_EVENT else "Duplicate line action"
	shell.set_origin("Duplicate", &"accent")
	shell.fill_sections(_target_layer(), true)
	shell.set_dirty(true)
	_validate_and_update()
	shell.set_status("Adjust the pattern, event, or label, then click Save to add a copy.", &"partial")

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
		shell.set_status("Not moved: %s already has this trigger." % target_name, &"warning")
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
		engine.changed.emit("actions", from_layer)
	refresh()
	var found: int = shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == saved_key and str(row[3]) == to_layer.name)
	if found >= 0:
		pick(found)
	var moved_to: String = "Core" if to_index == 0 else shell.layer_picker.get_item_text(1)
	shell.set_status("Moved trigger to %s." % moved_to, &"good")

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from if not picked_from.is_empty() else (shell.current_scope if shell.current_scope not in [RuleRows.ALL, RuleRows.CUSTOM, RuleRows.CHARACTER] else _target_layer().name)
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin or (shell.current_scope == RuleRows.CHARACTER and picked_from.is_empty() and layer == engine.character):
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(_target_layer()))
