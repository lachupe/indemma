class_name WindowShell
extends VBoxContainer

signal refresh_requested
signal tab_selected(id: String)
signal close_requested
signal reset_position_requested

const SPLIT_BREAKPOINT: float = 720.0
const DETAIL_MIN_WIDTH: float = 280.0
const DETAIL_MAX_WIDTH: float = 360.0
const DEFAULT_DETAIL_WIDTH: float = 320.0
const TAB_HEIGHT: float = 32.0
const FOOT_HEIGHT: float = 24.0
const REFRESH_DEBOUNCE_MS: int = 350

var title_label := HudStyle.label("", HudStyle.WINDOW_SIZE, &"title")
var refresh_button := Button.new()
var reset_position_button := Button.new()
var close_button := Button.new()
var head_row: HBoxContainer = null

var tab_bar := TabBar.new()
var controls_row := HBoxContainer.new()
var body_box := VBoxContainer.new()
var foot_row := HBoxContainer.new()
var status_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var footer_actions_box := HBoxContainer.new()
var footer_hint_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")

var size_class: StringName = &"list"
var may_fold: bool = true

var _tab_ids: PackedStringArray = []
var _primary_control: Control = null
var _option_controls: Array[Control] = []
var _footer_actions: Array[Control] = []
var _body_mode: StringName = &"none"
var _single_pane: Control = null
var _master_pane: Control = null
var _detail_pane: Control = null
var _detail_width: float = DEFAULT_DETAIL_WIDTH
var _split_container: BoxContainer = null
var _split_rule: Control = null
var _side_by_side: bool = true
var _last_layout_width: float = 0.0
var _failed: CommandPress = null
var _status_words: String = ""
var _last_refresh_ms: int = -10000
var _status_tone: StringName = &"text_dim"

func _init() -> void:
	name = "WindowShell"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.on_theme(self, repaint)

	# 1. Title bar: title left, [↻, ↺, ×] right in exact order.
	HudStyle.window_button(refresh_button, "↻")
	refresh_button.name = "Refresh"
	refresh_button.custom_minimum_size = Vector2(HudStyle.WINDOW_HIT, HudStyle.WINDOW_HIT)
	refresh_button.tooltip_text = "Refresh"
	refresh_button.pressed.connect(_on_refresh_pressed)

	HudStyle.window_button(reset_position_button, "↺")
	reset_position_button.name = "ResetPosition"
	reset_position_button.custom_minimum_size = Vector2(HudStyle.WINDOW_HIT, HudStyle.WINDOW_HIT)
	reset_position_button.tooltip_text = "Put the window back in its own place and size"
	reset_position_button.visible = false
	reset_position_button.pressed.connect(_on_reset_pressed)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	head_row = HudStyle.window_head(title_label, _on_close_pressed, [refresh_button, reset_position_button], close_button)
	head_row.tooltip_text = "Drag to move · double-click to reset position"
	add_child(head_row)

	# 2. Tab bar directly under title bar, hidden when single-page.
	tab_bar.name = "ShellTabs"
	tab_bar.tab_alignment = TabBar.ALIGNMENT_LEFT
	tab_bar.clip_tabs = false
	tab_bar.custom_minimum_size.y = TAB_HEIGHT
	tab_bar.visible = false
	HudStyle.keep_keys_away(tab_bar)
	tab_bar.tab_selected.connect(_on_tab_selected)
	add_child(tab_bar)

	# 3. Controls strip directly under tabs, hidden when empty.
	controls_row.name = "ShellControls"
	controls_row.add_theme_constant_override("separation", HudStyle.GAP)
	controls_row.visible = false
	add_child(controls_row)

	# 4. Body: all remaining vertical space.
	body_box.name = "ShellBody"
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 0)
	add_child(body_box)

	# 5. Footer: dim status left, secondary actions / keyboard hint right.
	foot_row.name = "WindowFoot"
	foot_row.add_to_group(HudStyle.FOOT_GROUP)
	foot_row.custom_minimum_size.y = FOOT_HEIGHT
	foot_row.add_theme_constant_override("separation", HudStyle.GAP)
	status_label.name = "Status"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	HudStyle.cut_with_dots(status_label)
	foot_row.add_child(status_label)

	var gap := Control.new()
	gap.name = "Gap"
	gap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(gap)

	footer_hint_label.name = "Hint"
	footer_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer_hint_label.visible = false
	foot_row.add_child(footer_hint_label)

	footer_actions_box.name = "Actions"
	footer_actions_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	footer_actions_box.visible = false
	foot_row.add_child(footer_actions_box)
	HudStyle.draw_rule_beside(foot_row, true)
	add_child(foot_row)

	resized.connect(_on_resized)
	repaint()

func configure(window_title: String, cls: StringName = &"list", fold: bool = true) -> void:
	set_title(window_title)
	size_class = cls
	may_fold = fold
	var host := get_parent() as Control
	if host != null and WindowPlace.CLASSES.has(cls):
		WindowPlace.fit(host, cls, fold)

func set_title(window_title: String) -> void:
	title_label.text = window_title

func set_tabs(tabs: Array[Dictionary], active_id: String = "") -> void:
	forget_failed()
	_tab_ids.clear()
	tab_bar.set_block_signals(true)
	tab_bar.clear_tabs()
	for spec: Dictionary in tabs:
		var id: String = TypedRead.text(spec, "id")
		var label: String = TypedRead.text(spec, "label", id.capitalize())
		_tab_ids.append(id)
		tab_bar.add_tab(label)
	tab_bar.visible = _tab_ids.size() > 1
	if not active_id.is_empty():
		var idx: int = _tab_ids.find(active_id)
		if idx >= 0:
			tab_bar.current_tab = idx
	elif _tab_ids.size() > 0:
		tab_bar.current_tab = 0
	tab_bar.set_block_signals(false)

func select_tab(id: String, emit_signal_flag: bool = false) -> void:
	var idx: int = _tab_ids.find(id)
	if idx < 0:
		return
	if tab_bar.current_tab != idx:
		if emit_signal_flag:
			tab_bar.current_tab = idx
		else:
			tab_bar.set_block_signals(true)
			tab_bar.current_tab = idx
			tab_bar.set_block_signals(false)
	elif emit_signal_flag:
		tab_selected.emit(id)

func active_tab_id() -> String:
	if tab_bar.current_tab >= 0 and tab_bar.current_tab < _tab_ids.size():
		return _tab_ids[tab_bar.current_tab]
	return ""

func set_controls(primary: Control = null, options: Array[Control] = []) -> void:
	_detach_controls()
	_primary_control = primary
	_option_controls = options.duplicate()
	if primary != null:
		primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if primary.get_parent() != null:
			primary.get_parent().remove_child(primary)
		controls_row.add_child(primary)
	for opt: Control in _option_controls:
		if opt == null:
			continue
		if opt.get_parent() != null:
			opt.get_parent().remove_child(opt)
		controls_row.add_child(opt)
	controls_row.visible = primary != null or not _option_controls.is_empty()

func clear_body() -> void:
	if _single_pane != null and _single_pane.get_parent() != null:
		_single_pane.get_parent().remove_child(_single_pane)
	if _master_pane != null and _master_pane.get_parent() != null:
		_master_pane.get_parent().remove_child(_master_pane)
	if _detail_pane != null and _detail_pane.get_parent() != null:
		_detail_pane.get_parent().remove_child(_detail_pane)
	if _split_container != null:
		if _split_container.get_parent() != null:
			_split_container.get_parent().remove_child(_split_container)
		_split_container.queue_free()
		_split_container = null
		_split_rule = null
	_single_pane = null
	_master_pane = null
	_detail_pane = null
	_body_mode = &"none"

func set_body_single(pane: Control) -> void:
	clear_body()
	if pane == null:
		return
	_body_mode = &"single"
	_single_pane = pane
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if pane.get_parent() != null:
		pane.get_parent().remove_child(pane)
	body_box.add_child(pane)

func set_body_split(master: Control, detail: Control, detail_width: float = DEFAULT_DETAIL_WIDTH) -> void:
	clear_body()
	if master == null or detail == null:
		return
	_body_mode = &"split"
	_master_pane = master
	_detail_pane = detail
	_detail_width = clampf(detail_width, DETAIL_MIN_WIDTH, DETAIL_MAX_WIDTH)
	var width_now: float = _effective_width()
	_rebuild_split(width_now <= 0.0 or width_now >= SPLIT_BREAKPOINT)

func fit_width(available_width: float) -> void:
	_last_layout_width = available_width
	if _body_mode != &"split":
		return
	var want_side: bool = available_width >= SPLIT_BREAKPOINT
	if _split_container == null or want_side != _side_by_side:
		_rebuild_split(want_side)

func is_split_side_by_side() -> bool:
	return _body_mode == &"split" and _side_by_side

func set_status(words: String, tone: StringName = &"text_dim") -> void:
	_status_tone = tone
	_status_words = words
	show_status()

func show_status() -> void:
	status_label.text = _status_words if _failed == null else _failed.words()
	HudStyle.say_what_is_cut(status_label)
	HudStyle.tint(status_label, _status_tone if _failed == null else CommandButton.token_of(_failed))

func send(button: Button, sender: Callable) -> void:
	if CommandButton.awaits(button):
		return
	forget_failed()
	CommandButton.send(button, sender)
	var sent: CommandButton = CommandButton.joined(button)
	sent.press.window_open = button.is_visible_in_tree
	if not sent.ended.is_connected(_on_press_ended):
		sent.ended.connect(_on_press_ended)
	if not sent.press.waits():
		_on_press_ended(sent.press)

func forget_failed() -> void:
	_failed = null
	show_status()

func _on_press_ended(press: CommandPress) -> void:
	if press.failed():
		_failed = press
	elif press == _failed:
		_failed = null
	show_status()

func set_footer_hint(words: String) -> void:
	footer_hint_label.text = words
	footer_hint_label.visible = not words.is_empty()

func set_footer_actions(actions: Array[Control]) -> void:
	for act: Control in _footer_actions:
		if is_instance_valid(act) and act.get_parent() == footer_actions_box:
			footer_actions_box.remove_child(act)
	_footer_actions = actions.duplicate()
	for act: Control in _footer_actions:
		if act == null:
			continue
		if act.get_parent() != null:
			act.get_parent().remove_child(act)
		footer_actions_box.add_child(act)
	footer_actions_box.visible = not _footer_actions.is_empty()

func set_refresh_state(tooltip: String, available: bool = true, visible_btn: bool = true) -> void:
	refresh_button.visible = visible_btn
	refresh_button.tooltip_text = tooltip
	# Refresh never takes primary button styling.
	if refresh_button.get_meta(HudStyle.ROLE, &"") != &"":
		HudStyle.set_role(refresh_button, &"")
	HudStyle.allow(refresh_button, available)

func reset_refresh_debounce() -> void:
	_last_refresh_ms = -10000

func set_reset_visible(shown: bool) -> void:
	reset_position_button.visible = shown

func focus_primary() -> bool:
	if _primary_control == null or not is_instance_valid(_primary_control) or not _primary_control.is_visible_in_tree():
		return false
	_primary_control.grab_focus()
	if _primary_control is LineEdit:
		var edit := _primary_control as LineEdit
		edit.caret_column = edit.text.length()
	return true

func primary_control() -> Control:
	return _primary_control

func repaint() -> void:
	HudStyle.tint(title_label, &"title")
	show_status()
	HudStyle.tint(footer_hint_label, &"text_dim")

func _effective_width() -> float:
	if _last_layout_width > 0.0:
		return _last_layout_width
	var host := get_parent() as Control
	if host != null and host.size.x > 0.0:
		return host.size.x
	return size.x

func _rebuild_split(side_by_side: bool) -> void:
	_side_by_side = side_by_side
	if _master_pane.get_parent() != null:
		_master_pane.get_parent().remove_child(_master_pane)
	if _detail_pane.get_parent() != null:
		_detail_pane.get_parent().remove_child(_detail_pane)
	if _split_container != null:
		if _split_container.get_parent() != null:
			_split_container.get_parent().remove_child(_split_container)
		_split_container.queue_free()
		_split_container = null
		_split_rule = null

	if side_by_side:
		var row := HBoxContainer.new()
		row.name = "SplitSideBySide"
		row.add_theme_constant_override("separation", HudStyle.GAP)
		_split_container = row
		_split_rule = HudStyle.rule(true)
		_master_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_master_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail_pane.size_flags_horizontal = Control.SIZE_FILL
		_detail_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail_pane.custom_minimum_size.x = _detail_width
	else:
		var col := VBoxContainer.new()
		col.name = "SplitFolded"
		col.add_theme_constant_override("separation", HudStyle.GAP)
		_split_container = col
		_split_rule = HudStyle.rule(false)
		_master_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_master_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_detail_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail_pane.custom_minimum_size.x = 0.0

	_split_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split_container.add_child(_master_pane)
	_split_container.add_child(_split_rule)
	_split_container.add_child(_detail_pane)
	body_box.add_child(_split_container)

func _detach_controls() -> void:
	if _primary_control != null and is_instance_valid(_primary_control) and _primary_control.get_parent() == controls_row:
		controls_row.remove_child(_primary_control)
	for opt: Control in _option_controls:
		if is_instance_valid(opt) and opt.get_parent() == controls_row:
			controls_row.remove_child(opt)
	_primary_control = null
	_option_controls.clear()

func _on_resized() -> void:
	if _body_mode != &"split":
		return
	var host := get_parent() as Control
	var width_now: float = host.size.x if host != null and host.size.x > 0.0 else size.x
	if width_now > 0.0:
		fit_width(width_now)

func _on_refresh_pressed() -> void:
	if refresh_button.disabled:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_refresh_ms < REFRESH_DEBOUNCE_MS:
		return
	_last_refresh_ms = now_ms
	send(refresh_button, refresh_requested.emit)

func _on_reset_pressed() -> void:
	reset_position_requested.emit()

func _on_close_pressed() -> void:
	close_requested.emit()

func _on_tab_selected(index: int) -> void:
	if index >= 0 and index < _tab_ids.size():
		tab_selected.emit(_tab_ids[index])
