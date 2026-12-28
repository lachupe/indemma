class_name CharCreateWizard
extends VBoxContainer

signal cancelled
signal finished(created: Dictionary)

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const MUME_PANE_MIN_WIDTH: float = 340.0
const OUTPUT_MIN_HEIGHT: float = 260.0
const FOLDED_MIN_HEIGHT: float = 130.0

var send_command: Callable = Callable()
var parser := CharCreateParser.new()
var panes := BoxContainer.new()
var pane_rule: Control
var step_pane := VBoxContainer.new()
var step_title := HudStyle.text("Create a character", HudStyle.TITLE_SIZE, &"title")
var error_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var step_content := VBoxContainer.new()
var step_scroll: ScrollContainer
var step_body := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var summary_holder := VBoxContainer.new()
var stats_box := VBoxContainer.new()
var stats_chips := HFlowContainer.new()
var points_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var range_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var reset_stats_button := Button.new()
var done_stats_button := Button.new()
var options_box := VBoxContainer.new()
var name_box := VBoxContainer.new()
var name_input := LineEdit.new()
var name_send := Button.new()
var name_problem := HudStyle.text("", HudStyle.TINY_SIZE, &"warning")
var action_row := HBoxContainer.new()
var back_step_button := Button.new()
var help_button := Button.new()
var stop_button := Button.new()
var mume_pane := VBoxContainer.new()
var mume_header := HudStyle.text("MUME output & input", HudStyle.TINY_SIZE, &"text_dim")
var output_frame := PanelContainer.new()
var output_view := RichTextLabel.new()
var raw_input := LineEdit.new()
var raw_send := Button.new()

var _started: bool = false
var _shown_len: int = 0

func _init() -> void:
	name = "CharCreateWizard"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	panes.name = "Panes"
	panes.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(panes)
	_build_step_pane()
	pane_rule = HudStyle.rule(true)
	panes.add_child(pane_rule)
	_build_mume_pane()
	begin()

func _build_step_pane() -> void:
	step_pane.name = "StepPane"
	step_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	step_pane.size_flags_stretch_ratio = 1.15
	step_pane.add_theme_constant_override("separation", HudStyle.GAP)
	panes.add_child(step_pane)
	step_title.name = "StepTitle"
	step_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_pane.add_child(step_title)
	error_label.name = "ErrorLabel"
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	step_pane.add_child(error_label)
	step_content.name = "StepContent"
	step_content.add_theme_constant_override("separation", HudStyle.GAP)
	step_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_scroll = HudStyle.scroll_body(step_content)
	step_scroll.custom_minimum_size.y = OUTPUT_MIN_HEIGHT
	step_pane.add_child(step_scroll)
	step_body.name = "StepBody"
	step_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_content.add_child(step_body)
	summary_holder.name = "SummaryHolder"
	summary_holder.visible = false
	step_content.add_child(summary_holder)
	_build_stats_box()
	options_box.name = "OptionsBox"
	options_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_content.add_child(options_box)
	_build_name_box()
	action_row.name = "ActionRow"
	action_row.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(back_step_button, "Back", &"", func() -> void: _send("back"))
	back_step_button.name = "BackStepButton"
	HudStyle.window_button(help_button, "?", &"", func() -> void: _send("?"))
	help_button.name = "HelpButton"
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.window_button(stop_button, "Stop creating", &"", _on_stop_pressed)
	stop_button.name = "StopButton"
	action_row.add_child(back_step_button)
	action_row.add_child(help_button)
	action_row.add_child(gap)
	action_row.add_child(stop_button)
	step_pane.add_child(action_row)

func _build_stats_box() -> void:
	stats_box.name = "StatsBox"
	stats_box.visible = false
	stats_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	stats_chips.name = "StatsChips"
	stats_chips.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	stats_chips.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	stats_box.add_child(stats_chips)
	points_label.name = "PointsLabel"
	stats_box.add_child(points_label)
	range_label.name = "RangeLabel"
	range_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(range_label)
	var stats_actions := HBoxContainer.new()
	stats_actions.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(reset_stats_button, "Reset (R)", &"", func() -> void: _send("R"))
	reset_stats_button.name = "ResetStatsButton"
	HudStyle.window_button(done_stats_button, "Done (Q)", &"primary", func() -> void: _send("Q"))
	done_stats_button.name = "DoneStatsButton"
	stats_actions.add_child(reset_stats_button)
	stats_actions.add_child(done_stats_button)
	stats_box.add_child(stats_actions)
	step_content.add_child(stats_box)

func _build_name_box() -> void:
	name_box.name = "NameBox"
	name_box.visible = false
	name_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	name_input.name = "NameInput"
	name_input.placeholder_text = "Enter your character name"
	name_input.max_length = ProfileStoreScript.NAME_MAX
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	name_input.text_changed.connect(func(_text: String) -> void: _check_name())
	name_input.text_submitted.connect(func(_text: String) -> void: _submit_name())
	HudStyle.window_button(name_send, "Use name", &"primary", _submit_name)
	name_send.name = "NameSend"
	row.add_child(name_input)
	row.add_child(name_send)
	name_box.add_child(row)
	name_problem.name = "NameProblem"
	name_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_problem.visible = false
	name_box.add_child(name_problem)
	step_content.add_child(name_box)

func _build_mume_pane() -> void:
	mume_pane.name = "MumePane"
	mume_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mume_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mume_pane.size_flags_stretch_ratio = 1.0
	mume_pane.custom_minimum_size.x = MUME_PANE_MIN_WIDTH
	mume_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	panes.add_child(mume_pane)
	mume_header.name = "MumeHeader"
	mume_pane.add_child(mume_header)
	output_frame.name = "OutputFrame"
	output_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	output_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output_frame.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 6.0, true))
	mume_pane.add_child(output_frame)
	output_view.name = "OutputView"
	output_view.bbcode_enabled = false
	output_view.scroll_following = true
	output_view.selection_enabled = true
	output_view.custom_minimum_size.y = OUTPUT_MIN_HEIGHT
	output_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	output_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output_view.add_theme_font_override("normal_font", HudStyle.monospace())
	output_view.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	output_view.add_theme_color_override("default_color", HudStyle.ink(output_view, &"text"))
	HudStyle.on_theme(output_view, func() -> void:
		output_view.add_theme_color_override("default_color", HudStyle.ink(output_view, &"text")))
	output_frame.add_child(output_view)
	var raw_row := HBoxContainer.new()
	raw_row.name = "RawRow"
	raw_row.add_theme_constant_override("separation", HudStyle.GAP)
	raw_input.name = "RawInput"
	raw_input.placeholder_text = "Type for MUME (number, name, str 18, back, ?)…"
	raw_input.keep_editing_on_text_submit = true
	raw_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raw_input.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	raw_input.text_submitted.connect(_submit_raw)
	HudStyle.window_button(raw_send, "Send", &"", func() -> void: _submit_raw(raw_input.text))
	raw_send.name = "RawSend"
	raw_row.add_child(raw_input)
	raw_row.add_child(raw_send)
	mume_pane.add_child(raw_row)

func begin() -> void:
	parser.reset()
	_started = false
	_shown_len = 0
	output_view.clear()
	raw_input.text = ""
	name_input.text = ""
	name_problem.visible = false
	step_title.text = "Create a character"
	error_label.text = ""
	error_label.visible = false
	step_body.text = "Starting character creation…"
	step_body.visible = true
	_clear_children(summary_holder)
	summary_holder.visible = false
	_clear_children(stats_chips)
	stats_box.visible = false
	_clear_children(options_box)
	options_box.visible = false
	name_box.visible = false
	_check_name()
	_offer(false, false)
	stop_button.text = "Stop creating"
	HudStyle.set_role(stop_button, &"")

func set_folded(folded: bool) -> void:
	panes.vertical = folded
	pane_rule.visible = not folded
	mume_pane.custom_minimum_size.x = 0.0 if folded else MUME_PANE_MIN_WIDTH
	var min_height: float = FOLDED_MIN_HEIGHT if folded else OUTPUT_MIN_HEIGHT
	step_scroll.custom_minimum_size.y = min_height
	output_view.custom_minimum_size.y = min_height

func typing() -> bool:
	return raw_input.is_editing() or name_input.is_editing()

func release_typing_focus() -> void:
	raw_input.release_focus()
	name_input.release_focus()

func has_started() -> bool:
	return _started

func note_sent(line: String) -> void:
	parser.note_sent(line)
	_sync_output()

func feed_output(text: String, go_ahead: bool) -> void:
	if not AnsiText.strip(text).is_empty():
		_started = true
	var step: Dictionary = parser.feed(text, go_ahead)
	_sync_output()
	if not step.is_empty():
		_apply_step(step)

func on_account_prompt(table: ProfileRaces = null) -> void:
	var submitted: bool = parser.creation_submitted
	var summary: Dictionary = parser.last_summary()
	_started = false
	parser.reset()
	if submitted and not str(summary.get("name", "")).strip_edges().is_empty():
		var race_parts: Dictionary = CharCreateParser.parse_race_line(str(summary.get("race", "")), table)
		finished.emit({
			"name": str(summary.get("name", "")).strip_edges(),
			"sex": str(summary.get("sex", "")).strip_edges(),
			"physique": str(summary.get("physique", "")).strip_edges(),
			"hometown": str(summary.get("hometown", "")).strip_edges(),
			"alignment": str(summary.get("alignment", "")).strip_edges(),
			"allegiance": str(summary.get("allegiance", "")).strip_edges(),
			"race": str(race_parts.get("race", "")),
			"subrace": str(race_parts.get("subrace", "")),
			"difficulty": str(summary.get("difficulty", "")).strip_edges(),
		})
	else:
		cancelled.emit()

func request_cancel() -> void:
	if not _started:
		cancelled.emit()
		return
	_send("")

func _on_stop_pressed() -> void:
	request_cancel()

func _send(line: String) -> bool:
	if send_command.is_valid() and not bool(send_command.call(line)):
		return false
	parser.note_sent(line)
	_sync_output()
	return true

func _submit_raw(text: String) -> void:
	if _send(text):
		raw_input.text = ""

func _offer(can_back: bool, can_help: bool) -> void:
	HudStyle.block(back_step_button, "" if can_back else "MUME offers no step back here")
	HudStyle.block(help_button, "" if can_help else "MUME offers no help here", "Help")

func _check_name() -> String:
	var typed: String = name_input.text.strip_edges()
	var problem: String = "" if typed.is_empty() else ProfileStoreScript.spelling_problem(typed)
	name_problem.text = problem
	name_problem.visible = not problem.is_empty()
	HudStyle.block(name_send, "Type a name first" if typed.is_empty() else problem)
	return problem

func _submit_name() -> void:
	var typed: String = name_input.text.strip_edges()
	if typed.is_empty() or not _check_name().is_empty():
		return
	if _send(typed):
		name_input.text = ""
		_check_name()

func _sync_output() -> void:
	var full: String = parser.transcript()
	if full.length() < _shown_len:
		output_view.clear()
		_shown_len = 0
	if full.length() > _shown_len:
		output_view.add_text(full.substr(_shown_len))
		_shown_len = full.length()

func _apply_step(step: Dictionary) -> void:
	var kind: StringName = StringName(step.get("kind", &"freeform"))
	var heading: String = str(step.get("title", "")).strip_edges()
	step_title.text = heading if not heading.is_empty() else "Create a character"
	var errors: PackedStringArray = step.get("errors", PackedStringArray())
	error_label.text = "\n".join(errors)
	error_label.visible = not errors.is_empty()
	var body: String = str(step.get("body", ""))
	step_body.text = body
	step_body.visible = not body.is_empty()
	_fill_summary(kind, TypedRead.dict(step, "summary"))
	_fill_stats(kind, step)
	_fill_options(TypedRead.arr(step, "options"))
	name_box.visible = kind == &"name"
	if name_box.visible:
		_check_name()
	_offer(bool(step.get("can_back", false)), bool(step.get("can_help", false)))
	var stop_pending: bool = bool(step.get("stop_pending", false))
	stop_button.text = "Confirm stop" if stop_pending else "Stop creating"
	HudStyle.set_role(stop_button, &"danger" if stop_pending else &"")
	step_scroll.scroll_vertical = 0

func _fill_summary(kind: StringName, summary: Dictionary) -> void:
	_clear_children(summary_holder)
	if kind != &"confirm" or summary.is_empty():
		summary_holder.visible = false
		return
	var pairs: Array = []
	for key: String in CharCreateParser.SUMMARY_ORDER:
		var value: String = str(summary.get(key, "")).strip_edges()
		if not value.is_empty():
			pairs.append([CharCreateParser.SUMMARY_LABELS[key], value])
	if pairs.is_empty():
		summary_holder.visible = false
		return
	var grid: GridContainer = HudStyle.fact_rows(pairs)
	HudStyle.window_type(grid)
	summary_holder.add_child(grid)
	summary_holder.visible = true

func _fill_stats(kind: StringName, step: Dictionary) -> void:
	_clear_children(stats_chips)
	if kind != &"stats_edit":
		stats_box.visible = false
		return
	var stats: Array = step.get("stats", [])
	for item: Variant in stats:
		if not item is Dictionary:
			continue
		var stat: Dictionary = item
		var abbr: String = str(stat.get("abbr", ""))
		var key: String = str(stat.get("key", abbr.to_lower()))
		var value: String = str(stat.get("value", ""))
		var mark: String = "*" if bool(stat.get("modified", false)) else ""
		var chip := Button.new()
		chip.name = "Stat_" + key
		HudStyle.window_button(chip, "%s:%s%s" % [abbr, value, mark], &"", func() -> void:
			raw_input.text = key + " "
			raw_input.grab_focus()
			raw_input.edit()
			raw_input.caret_column = raw_input.text.length())
		stats_chips.add_child(chip)
	HudStyle.window_type(stats_chips)
	var points: String = str(step.get("points_left", ""))
	points_label.text = points
	points_label.visible = not points.is_empty()
	var hint: String = str(step.get("range_hint", ""))
	range_label.text = hint
	range_label.visible = not hint.is_empty()
	stats_box.visible = true

func _fill_options(options: Array) -> void:
	_clear_children(options_box)
	for item: Variant in options:
		if not item is Dictionary:
			continue
		var opt: Dictionary = item
		var key: String = str(opt.get("key", ""))
		var label_text: String = str(opt.get("label", ""))
		var is_primary: bool = key == "1" and (label_text.begins_with("Create ") or label_text == "Continue")
		var button := Button.new()
		button.name = "Option_" + key
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudStyle.window_button(button, "(%s) %s" % [key, label_text], &"primary" if is_primary else &"", func() -> void: _send(key))
		options_box.add_child(button)
	HudStyle.window_type(options_box)
	options_box.visible = options_box.get_child_count() > 0

static func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
