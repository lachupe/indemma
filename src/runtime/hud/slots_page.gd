class_name SlotsPage
extends VBoxContainer

signal key_asked

const CELL := Vector2(56.0, 48.0)
const PREVIEW_SIDE: float = 42.0
const EMPTY_WORDS: String = "Empty"
const COMMAND_WORDS: String = "Command…"
const ALIAS_PREFIX: String = "Alias: "
const SWITCH_PREFIX: String = "Switch: "
const QUICK_HELP: String = "Text-first buttons over the cells, made by #quick LABEL=COMMAND (an action may make them); #unquick LABEL takes one away."
const HOLD_EMPTY: int = 0
const HOLD_COMMAND: int = 1
const TYPE_EMPTY: int = 0
const TYPE_SKILL: int = 1
const TYPE_ALIAS: int = 2
const TYPE_SWITCH: int = 3
const TYPE_COMMAND: int = 4
const KEY_WORDS: String = "Set key…"
const KEY_WAIT_WORDS: String = "Press a key… (Esc cancels)"
const NO_ICON_WORDS: String = "Usual picture"
const ICON_SIDE: int = 18
const GRID_ICON_SIDE: int = 22

class GridCell extends Button:
	signal cell_dropped(from_slot: int, to_slot: int)

	var slot_number: int = 0
	var has_entry: bool = false
	var _drop_lit: bool = false

	func drag_payload() -> Variant:
		if slot_number <= 0 or not has_entry:
			return null
		return {"kind": "indemma_slot", "slot": slot_number}

	func accepts_drop(data: Variant) -> bool:
		if not data is Dictionary:
			return false
		var payload: Dictionary = data
		return TypedRead.text(payload, "kind") == "indemma_slot" and TypedRead.int_of(payload, "slot") != slot_number

	func receive_drop(data: Variant) -> void:
		if not accepts_drop(data):
			return
		var payload: Dictionary = data
		cell_dropped.emit(TypedRead.int_of(payload, "slot"), slot_number)

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var payload: Variant = drag_payload()
		if payload == null:
			return null
		if is_inside_tree() and get_viewport().gui_is_dragging():
			var preview := Button.new()
			preview.custom_minimum_size = CELL
			preview.size = CELL
			preview.text = text
			preview.icon = icon
			preview.expand_icon = true
			preview.clip_text = true
			preview.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			preview.add_theme_constant_override("icon_max_width", GRID_ICON_SIDE)
			preview.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			preview.modulate = HudStyle.fade(0.85)
			set_drag_preview(preview)
		return payload

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return accepts_drop(data)

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		receive_drop(data)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_BEGIN:
			_drop_lit = is_inside_tree() and _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
			queue_redraw()
		elif what == NOTIFICATION_DRAG_END:
			_drop_lit = false
			queue_redraw()

	func _draw() -> void:
		if _drop_lit:
			draw_rect(Rect2(Vector2.ZERO, size), HudStyle.ink(self, &"focus"), false, 2.0)

var rows: Array[ActionButtons] = []
var engine: CommandEngine = null
var bindings: InputBindings = null
var quick: QuickButtons = null
var action_bar: ActionBar = null

var cells := VBoxContainer.new()
var cell_buttons: Dictionary[int, Button] = {}
var lock_box := CheckBox.new()
var reset_button := Button.new()
var reset_confirm := HBoxContainer.new()
var preview_button := Button.new()
var preview_face := ActionButtons.Face.new()
var detail_title := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var key_layer := OptionButton.new()
var key_button := Button.new()
var unbind_key_button := Button.new()
var exchange_bar := HBoxContainer.new()
var speed_bar := HBoxContainer.new()
var speed_picker := OptionButton.new()
var type_picker := OptionButton.new()
var pick_filter := LineEdit.new()
var holds := OptionButton.new()
var label_field := LineEdit.new()
var command_field := LineEdit.new()
var customize_button := Button.new()
var ask_toggle := CheckBox.new()
var ask_field := LineEdit.new()
var icon_picker := OptionButton.new()
var icon_grid_button := Button.new()
var icon_popup := SlotIconPicker.new()
var icon_names: PackedStringArray = []
var move_key: String = ""
var swap_button := Button.new()
var dup_button := Button.new()
var swap_menu := PopupMenu.new()
var _swap_duplicate: bool = false
var set_button := Button.new()
var clear_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var quick_list := VBoxContainer.new()
var place_list := VBoxContainer.new()
var quick_label_in := LineEdit.new()
var quick_cmd_in := LineEdit.new()
var quick_sec_in := LineEdit.new()
var quick_pri_in := SpinBox.new()
var place_kind_in := OptionButton.new()
var place_word_in := LineEdit.new()
var place_label_in := LineEdit.new()
var place_cmd_in := LineEdit.new()
var place_pri_in := SpinBox.new()
var place_layer_in := OptionButton.new()
var slot: int = 1
var hold_names: PackedStringArray = []
var _group := ButtonGroup.new()
var _filling: bool = false
var _dirty: bool = false
var _capturing: bool = false

func _init() -> void:
	name = "SlotsPage"
	add_to_group(SettingsWindow.ROWS_PAGE)
	add_theme_constant_override("separation", HudStyle.GAP)
	var bar_head := HBoxContainer.new()
	bar_head.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(bar_head)
	var heading_wrap := VBoxContainer.new()
	heading_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_wrap.add_theme_constant_override("separation", 2)
	HudStyle.group_heading(heading_wrap, "Action bar slots")
	var slots_note: Label = HudStyle.text("Click a slot to edit, or drag one cell onto another to swap.", HudStyle.TINY_SIZE, &"text_dim")
	slots_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_wrap.add_child(slots_note)
	bar_head.add_child(heading_wrap)
	lock_box.name = "LockBar"
	lock_box.text = "Lock HUD bar"
	lock_box.tooltip_text = "Prevent dragging action bar cells in play"
	lock_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(lock_box)
	lock_box.toggled.connect(func(on: bool) -> void:
		if action_bar != null:
			action_bar.set_locked(on))
	bar_head.add_child(lock_box)
	HudStyle.window_button(reset_button, "Reset bar…", &"", func() -> void: reset_confirm.visible = not reset_confirm.visible)
	reset_button.name = "ResetBar"
	bar_head.add_child(reset_button)
	reset_confirm.name = "ResetConfirm"
	reset_confirm.visible = false
	reset_confirm.add_theme_constant_override("separation", HudStyle.GAP)
	var confirm_label := HudStyle.text("Reset all 24 slots to this character's defaults?", HudStyle.SMALL_SIZE, &"warning")
	confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_confirm.add_child(confirm_label)
	reset_confirm.add_child(HudStyle.window_button(null, "Cancel", &"", func() -> void: reset_confirm.visible = false))
	var confirm_go := HudStyle.window_button(null, "Reset defaults", &"danger", _reset_bar)
	confirm_go.name = "ConfirmResetBar"
	reset_confirm.add_child(confirm_go)
	add_child(reset_confirm)
	cells.name = "Cells"
	cells.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(cells)
	_build_detail_card()
	var quick_gap := Control.new()
	quick_gap.custom_minimum_size.y = float(HudStyle.GAP_ROW)
	add_child(quick_gap)
	_build_quick_sections()
	swap_menu.name = "SlotSwapMenu"
	swap_menu.id_pressed.connect(_on_swap_or_dup_picked)
	add_child(swap_menu)
	icon_popup.icon_picked.connect(_on_icon_grid_picked)
	add_child(icon_popup)

func _build_detail_card() -> void:
	var detail_card := PanelContainer.new()
	detail_card.name = "SlotDetailCard"
	detail_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	add_child(detail_card)
	var detail := VBoxContainer.new()
	detail.name = "SlotDetail"
	detail.add_theme_constant_override("separation", HudStyle.GAP)
	detail_card.add_child(detail)
	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(title_line)
	preview_button.name = "SlotPreview"
	preview_button.tooltip_text = "Preview of this slot"
	preview_button.custom_minimum_size = Vector2(PREVIEW_SIDE, PREVIEW_SIDE)
	preview_button.focus_mode = Control.FOCUS_NONE
	preview_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_button.clip_text = true
	preview_button.expand_icon = true
	preview_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	preview_face.corner = true
	preview_button.add_child(preview_face)
	title_line.add_child(preview_button)
	detail_title.name = "SlotTitle"
	detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_line.add_child(detail_title)
	key_layer.name = "KeyLayer"
	key_layer.add_item("Core")
	key_layer.add_item("Character")
	key_layer.tooltip_text = "Profile file where Set key saves"
	title_line.add_child(key_layer)
	HudStyle.window_button(key_button, KEY_WORDS, &"", _on_key_button_pressed)
	key_button.name = "SetKey"
	title_line.add_child(key_button)
	HudStyle.window_button(unbind_key_button, "Unbind key", &"", unbind_key)
	unbind_key_button.name = "UnbindKey"
	title_line.add_child(unbind_key_button)
	exchange_bar.name = "ExchangeBar"
	exchange_bar.visible = false
	exchange_bar.add_theme_constant_override("separation", HudStyle.GAP)
	var ex_text := HudStyle.text("Put here by an action until the game closes.", HudStyle.TINY_SIZE, &"partial")
	ex_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ex_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	exchange_bar.add_child(ex_text)
	exchange_bar.add_child(HudStyle.window_button(null, "Restore saved", &"", _restore_saved))
	exchange_bar.add_child(HudStyle.window_button(null, "Keep permanently", &"", _keep_exchanged))
	detail.add_child(exchange_bar)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(line)
	line.add_child(HudStyle.text("Type:", HudStyle.SMALL_SIZE, &"text_dim"))
	type_picker.name = "SlotType"
	for kind_label: String in ["Empty", "Skill / Spell", "Alias", "Switch", "Command"]:
		type_picker.add_item(kind_label)
	type_picker.tooltip_text = "Choose what kind of action this slot holds"
	type_picker.item_selected.connect(_on_type_selected)
	line.add_child(type_picker)
	pick_filter.name = "HoldsFilter"
	pick_filter.placeholder_text = "Filter…"
	pick_filter.clear_button_enabled = true
	pick_filter.custom_minimum_size.x = 100.0
	pick_filter.text_changed.connect(func(_t: String) -> void: _refilter_holds())
	pick_filter.text_submitted.connect(func(_t: String) -> void: _submit_holds_filter())
	line.add_child(pick_filter)
	holds.name = "Holds"
	holds.fit_to_longest_item = false
	holds.custom_minimum_size.x = 160.0
	holds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holds.item_selected.connect(func(_index: int) -> void:
		icon_picker.select(0)
		show_fields()
		_mark_dirty())
	line.add_child(holds)
	label_field.name = "SlotLabel"
	label_field.placeholder_text = "Label"
	label_field.custom_minimum_size.x = 84.0
	line.add_child(label_field)
	icon_picker.name = "SlotIcon"
	icon_picker.fit_to_longest_item = false
	icon_picker.custom_minimum_size.x = 120.0
	icon_picker.tooltip_text = "The picture of a command's cell"
	icon_picker.get_popup().add_theme_constant_override("icon_max_width", ICON_SIDE)
	icon_picker.add_theme_constant_override("icon_max_width", ICON_SIDE)
	icon_picker.item_selected.connect(func(_index: int) -> void:
		if not _filling:
			_mark_dirty())
	line.add_child(icon_picker)
	HudStyle.window_button(icon_grid_button, "Grid…", &"", _open_icon_grid)
	icon_grid_button.name = "IconGrid"
	icon_grid_button.tooltip_text = "Browse icons in a visual grid"
	line.add_child(icon_grid_button)
	var run_line := HBoxContainer.new()
	run_line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(run_line)
	run_line.add_child(HudStyle.text("Runs:", HudStyle.SMALL_SIZE, &"text_dim"))
	command_field.name = "SlotCommand"
	command_field.placeholder_text = "Command line ($target, $door, $0 …)"
	command_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_field.add_theme_font_override(&"font", HudStyle.monospace())
	command_field.text_submitted.connect(func(_t: String) -> void: set_slot())
	label_field.text_changed.connect(func(_t: String) -> void:
		if not _filling:
			_mark_dirty())
	command_field.text_changed.connect(func(_t: String) -> void:
		if not _filling:
			_mark_dirty())
	run_line.add_child(command_field)
	HudStyle.window_button(customize_button, "Customize as command", &"", customize_as_command)
	customize_button.name = "CustomizeCommand"
	customize_button.tooltip_text = "Convert this slot into an editable custom command"
	customize_button.visible = false
	run_line.add_child(customize_button)
	speed_bar.name = "SpeedBar"
	speed_bar.visible = false
	speed_bar.add_theme_constant_override("separation", HudStyle.GAP)
	speed_bar.add_child(HudStyle.text("Casting speed:", HudStyle.SMALL_SIZE, &"text_dim"))
	speed_picker.name = "CastingSpeed"
	for item_label: String in ActionBar.EFFORT_LABELS:
		speed_picker.add_item(item_label)
	speed_picker.tooltip_text = "Choose whether HUD casting speed affects this spell"
	speed_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(speed_picker)
	speed_picker.item_selected.connect(_on_speed_selected)
	speed_bar.add_child(speed_picker)
	detail.add_child(speed_bar)
	ask_toggle.name = "AskToggle"
	ask_toggle.text = "Ask"
	ask_toggle.tooltip_text = "Ask for input before running"
	ask_toggle.toggled.connect(func(on: bool) -> void:
		if not _filling:
			if not on:
				ask_field.text = ""
			_mark_dirty())
	run_line.add_child(ask_toggle)
	ask_field.name = "SlotAsk"
	ask_field.placeholder_text = "Asks (e.g. tell:)"
	ask_field.custom_minimum_size.x = 120.0
	ask_field.text_changed.connect(func(t: String) -> void:
		if not _filling:
			ask_toggle.set_pressed_no_signal(not t.strip_edges().is_empty())
			_mark_dirty())
	run_line.add_child(ask_field)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(actions)
	HudStyle.window_button(clear_button, "Clear slot", &"danger", clear_slot)
	clear_button.name = "ClearSlot"
	actions.add_child(clear_button)
	HudStyle.window_button(swap_button, "Swap with…", &"", func() -> void: _open_slot_menu(false))
	swap_button.name = "SwapSlot"
	actions.add_child(swap_button)
	HudStyle.window_button(dup_button, "Duplicate to…", &"", func() -> void: _open_slot_menu(true))
	dup_button.name = "DuplicateSlot"
	actions.add_child(dup_button)
	note.name = "SlotNote"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.add_child(note)
	HudStyle.window_button(set_button, "Set", &"primary", set_slot)
	set_button.name = "SetSlot"
	actions.add_child(set_button)
	for control: Control in [type_picker, pick_filter, holds, label_field, icon_picker, command_field, ask_field, ask_toggle, key_layer]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	for control: Control in [type_picker, holds, icon_picker, key_layer, ask_toggle]:
		HudStyle.keep_keys_away(control)

func _build_quick_sections() -> void:
	HudStyle.group_heading(self, "Quick actions · Session (Alt+1 to Alt+6)")
	var add_quick := HBoxContainer.new()
	add_quick.name = "AddQuickRow"
	add_quick.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	quick_label_in.name = "QuickLabel"
	quick_label_in.placeholder_text = "Label"
	quick_label_in.custom_minimum_size.x = 96.0
	quick_cmd_in.name = "QuickCommand"
	quick_cmd_in.placeholder_text = "Command"
	quick_cmd_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_cmd_in.add_theme_font_override(&"font", HudStyle.monospace())
	quick_sec_in.name = "QuickSeconds"
	quick_sec_in.placeholder_text = "Sec (opt)"
	quick_sec_in.custom_minimum_size.x = 68.0
	quick_pri_in.name = "QuickPriority"
	quick_pri_in.min_value = QuickButtons.PRIORITY_LEAST
	quick_pri_in.max_value = QuickButtons.PRIORITY_MOST
	quick_pri_in.value = QuickButtons.PRIORITY_USUAL
	quick_pri_in.prefix = "Pri "
	var add_quick_btn := HudStyle.window_button(null, "+ Add", &"", _add_session_quick)
	add_quick_btn.name = "AddQuickButton"
	for ctrl: Control in [quick_label_in, quick_cmd_in, quick_sec_in, quick_pri_in, add_quick_btn]:
		ctrl.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		add_quick.add_child(ctrl)
	add_child(add_quick)
	quick_list.name = "QuickActions"
	quick_list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	add_child(quick_list)
	var place_gap := Control.new()
	place_gap.custom_minimum_size.y = float(HudStyle.GAP_ROW)
	add_child(place_gap)
	HudStyle.group_heading(self, "Saved place quick buttons (-room / -mob / -item)")
	var add_place := HFlowContainer.new()
	add_place.name = "AddPlaceRow"
	add_place.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	add_place.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	place_kind_in.name = "PlaceKind"
	for label: String in ["This room", "Room ID", "Mob word", "Item word"]:
		place_kind_in.add_item(label)
	place_kind_in.item_selected.connect(func(idx: int) -> void:
		place_word_in.visible = idx > 0
		place_word_in.placeholder_text = "mume:ID" if idx == 1 else "word")
	place_word_in.name = "PlaceWord"
	place_word_in.custom_minimum_size.x = 100.0
	place_word_in.visible = false
	place_label_in.name = "PlaceLabel"
	place_label_in.placeholder_text = "Button label"
	place_label_in.custom_minimum_size.x = 100.0
	place_cmd_in.name = "PlaceCommand"
	place_cmd_in.placeholder_text = "Command"
	place_cmd_in.custom_minimum_size.x = 150.0
	place_cmd_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place_cmd_in.add_theme_font_override(&"font", HudStyle.monospace())
	place_pri_in.name = "PlacePriority"
	place_pri_in.min_value = QuickButtons.PRIORITY_LEAST
	place_pri_in.max_value = QuickButtons.PRIORITY_MOST
	place_pri_in.value = QuickButtons.PRIORITY_USUAL
	place_pri_in.prefix = "Pri "
	place_layer_in.name = "PlaceLayer"
	place_layer_in.add_item("Core")
	place_layer_in.add_item("Character")
	var add_place_btn := HudStyle.window_button(null, "+ Save place button", &"", _add_place_quick)
	add_place_btn.name = "AddPlaceButton"
	for ctrl: Control in [place_kind_in, place_word_in, place_label_in, place_cmd_in, place_pri_in, place_layer_in, add_place_btn]:
		ctrl.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		add_place.add_child(ctrl)
	HudStyle.keep_keys_away(place_kind_in)
	HudStyle.keep_keys_away(place_layer_in)
	add_child(add_place)
	place_list.name = "PlaceActions"
	place_list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	add_child(place_list)

func bind(cell_rows: Array[ActionButtons], with_engine: CommandEngine, with_bindings: InputBindings, quick_bar: QuickButtons,
		with_bar: ActionBar = null) -> void:
	if action_bar != null and action_bar != with_bar and action_bar.lock_changed.is_connected(_on_lock_changed):
		action_bar.lock_changed.disconnect(_on_lock_changed)
	rows = cell_rows
	engine = with_engine
	bindings = with_bindings
	quick = quick_bar
	action_bar = with_bar
	if action_bar != null and not action_bar.lock_changed.is_connected(_on_lock_changed):
		action_bar.lock_changed.connect(_on_lock_changed)

func _on_lock_changed(on: bool) -> void:
	lock_box.set_pressed_no_signal(on)

func row_of_slot(number: int) -> ActionButtons:
	for row: ActionButtons in rows:
		if number >= row.first_slot and number < row.first_slot + row.places:
			return row
	return null

func slots() -> PackedInt32Array:
	var out: PackedInt32Array = []
	for row: ActionButtons in rows:
		for place: int in range(row.places):
			out.append(row.first_slot + place)
	return out

func entry_of_slot(number: int) -> Dictionary:
	var row: ActionButtons = row_of_slot(number)
	return row.entry_at(number - row.first_slot) if row != null else {}

func key_of_slot(number: int) -> String:
	var own: String = bindings.own_hint(FightKeys.slot_command(number)) if bindings != null else ""
	return own if not own.is_empty() else ActionButtons.key_in(bindings, entry_of_slot(number), number)

static func slot_keys(bindings_in: InputBindings, number: int) -> PackedStringArray:
	return bindings_in.hints(FightKeys.slot_command(number)) if bindings_in != null else PackedStringArray()

static func cell_words(entry: Dictionary) -> String:
	if entry.is_empty():
		return "+"
	return ActionButtons.short_of(entry)

func _cell_picture(row: ActionButtons, entry: Dictionary) -> Texture2D:
	if row == null or entry.is_empty():
		return null
	if ActionButtons.is_command(entry):
		var icon_id: String = str(entry.get("icon", ""))
		if icon_id.is_empty():
			var skill: String = row.skill_run(entry)
			icon_id = ActionButtons.ART_PREFIX + skill if not skill.is_empty() else ""
		return row.picture_of(icon_id) if not icon_id.is_empty() else null
	return row.picture_of(ActionButtons.ART_PREFIX + str(entry.get("name", "")))

func refresh() -> void:
	reset_confirm.visible = false
	var has_char: bool = engine != null and not engine.character.character.is_empty()
	key_layer.set_item_disabled(1, not has_char)
	place_layer_in.set_item_disabled(1, not has_char)
	if not has_char:
		key_layer.select(0)
		place_layer_in.select(0)
	if action_bar != null:
		lock_box.set_pressed_no_signal(action_bar.is_locked())
	lock_box.visible = action_bar != null
	reset_button.visible = action_bar != null
	for child: Node in cells.get_children():
		cells.remove_child(child)
		child.queue_free()
	cell_buttons.clear()
	var main_head := HudStyle.text("Main bar · Slots 1–12", HudStyle.TINY_SIZE, &"text_dim")
	cells.add_child(main_head)
	var main_wrap := HFlowContainer.new()
	main_wrap.name = "MainBarGrid"
	main_wrap.add_theme_constant_override("h_separation", HudStyle.GAP)
	main_wrap.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	cells.add_child(main_wrap)
	for row: ActionButtons in rows:
		if row.first_slot == 13:
			var extra_head := HudStyle.text("Extra row · Slots 13–24 (shown on HUD when filled)", HudStyle.TINY_SIZE, &"text_dim")
			cells.add_child(extra_head)
		var flow: Container = null
		if row.first_slot < 13:
			var hbox := HBoxContainer.new()
			hbox.name = "Row%d" % row.first_slot
			hbox.add_theme_constant_override("separation", HudStyle.GAP_ROW)
			main_wrap.add_child(hbox)
			flow = hbox
		else:
			var extra_flow := HFlowContainer.new()
			extra_flow.name = "Row%d" % row.first_slot
			extra_flow.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
			extra_flow.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
			cells.add_child(extra_flow)
			flow = extra_flow
		for place: int in range(row.places):
			var number: int = row.first_slot + place
			var entry: Dictionary = row.entry_at(place)
			var key: String = key_of_slot(number)
			var cell := GridCell.new()
			cell.name = "Slot%d" % number
			cell.slot_number = number
			cell.has_entry = not entry.is_empty()
			cell.toggle_mode = true
			cell.button_group = _group
			cell.custom_minimum_size = CELL
			cell.clip_text = true
			cell.expand_icon = true
			cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var pic: Texture2D = _cell_picture(row, entry)
			if pic != null:
				cell.icon = pic
				cell.add_theme_constant_override("icon_max_width", GRID_ICON_SIDE)
				cell.text = ""
			else:
				cell.text = cell_words(entry)
			var face := ActionButtons.Face.new()
			face.corner = true
			face.hint = key if not key.is_empty() else str(number)
			var mark: String = row.mark_of(entry)
			face.mark = mark if not mark.is_empty() else ("*" if row.is_exchanged(place) else "")
			cell.add_child(face)
			cell.tooltip_text = "Slot %d%s: %s" % [number, " [%s]" % key if not key.is_empty() else "",
				describe(entry) if not entry.is_empty() else "empty"]
			var state: String = row.state_words(entry)
			if not state.is_empty():
				cell.tooltip_text += ", " + state
			cell.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			HudStyle.keep_keys_away(cell)
			HudStyle.tint(cell, &"text" if not entry.is_empty() else &"text_dim")
			cell.pressed.connect(func() -> void: pick(number))
			cell.cell_dropped.connect(_on_cell_dropped)
			flow.add_child(cell)
			cell_buttons[number] = cell
	if not slots().has(slot) and not slots().is_empty():
		slot = slots()[0]
	pick(slot)
	fill_quick()
	fill_places()

static func describe(entry: Dictionary) -> String:
	if ActionButtons.is_command(entry):
		return "%s = %s" % [entry["name"], entry["command"]]
	return str(entry.get("name", ""))

func pick(number: int) -> void:
	slot = number
	move_key = ""
	_dirty = false
	pick_filter.text = ""
	if cell_buttons.has(number):
		cell_buttons[number].set_pressed_no_signal(true)
	var entry: Dictionary = entry_of_slot(number)
	var row: ActionButtons = row_of_slot(number)
	var place: int = number - row.first_slot if row != null else -1
	_update_title(entry)
	_update_preview(row, entry, number)
	_filling = true
	fill_holds(entry)
	_filling = false
	exchange_bar.visible = row != null and place >= 0 and row.is_exchanged(place)
	_sync_key_layer(number)
	unbind_key_button.disabled = engine == null or slot_keys(bindings, number).is_empty()
	dup_button.disabled = entry.is_empty() or not ActionButtons.is_command(entry) or action_bar == null
	swap_button.disabled = action_bar == null
	var state: String = row.state_words(entry) if row != null else ""
	var words: PackedStringArray = []
	if not state.is_empty():
		words.append("Now %s." % state)
	if row != null and place >= 0 and row.is_exchanged(place):
		words.append("Put here by an action until the game closes; Set or Clear replaces it.")
	note.text = " ".join(words)

func _update_title(entry: Dictionary) -> void:
	var key: String = key_of_slot(slot)
	var extra_cmd_key: String = ""
	if ActionButtons.is_command(entry) and bindings != null:
		var cmd_key: String = bindings.own_hint(str(entry.get("command", "")))
		if not cmd_key.is_empty() and cmd_key != key:
			extra_cmd_key = " · cmd key: %s" % cmd_key
	var dirty_mark: String = " *" if _dirty else ""
	detail_title.text = "Slot %d · %s%s%s" % [slot, "bound key: %s" % key if not key.is_empty() else "no key", extra_cmd_key, dirty_mark]

func _update_preview(row: ActionButtons, entry: Dictionary, number: int) -> void:
	if row != null:
		row.cell_style(preview_button, entry.is_empty())
	var pic: Texture2D = _cell_picture(row, entry)
	preview_button.icon = pic
	preview_button.text = "" if pic != null else ("+" if entry.is_empty() else ActionButtons.short_of(entry))
	preview_face.hint = key_of_slot(number)
	preview_face.mark = row.mark_of(entry) if row != null else ""
	preview_face.queue_redraw()

func _mark_dirty() -> void:
	_dirty = true
	_update_title(entry_of_slot(slot))

func _sync_key_layer(number: int) -> void:
	if key_layer.is_item_disabled(1):
		key_layer.select(0)
		return
	var prefer_char: bool = false
	if engine != null:
		var command: String = FightKeys.slot_command(number)
		var laid: Dictionary = engine.effective_bindings()
		for key: String in laid:
			var info: Array = TypedRead.arr(laid, key)
			if info.size() >= 2 and str(info[0]) == command and str(info[1]).begins_with("character:"):
				prefer_char = true
				break
	key_layer.select(1 if prefer_char else 0)

func _refilter_holds() -> void:
	var kept_name: String = picked_name()
	var kept_idx: int = holds.selected
	var kept_label: String = label_field.text
	var kept_cmd: String = command_field.text
	var kept_ask: String = ask_field.text
	var kept_ask_on: bool = ask_toggle.button_pressed
	var kept_icon: String = picked_icon()
	var needle: String = pick_filter.text.strip_edges().to_lower()
	_filling = true
	_populate_holds_items(needle, kept_name)
	var back_at: int = hold_names.find(kept_name) if not kept_name.is_empty() else kept_idx
	if back_at >= 0 and back_at < holds.item_count:
		holds.select(back_at)
	elif kept_idx == HOLD_EMPTY:
		holds.select(HOLD_EMPTY)
	else:
		holds.select(HOLD_COMMAND)
	label_field.text = kept_label
	command_field.text = kept_cmd
	ask_field.text = kept_ask
	ask_toggle.set_pressed_no_signal(kept_ask_on)
	var icon_at: int = icon_names.find(kept_icon)
	if icon_at >= 0:
		icon_picker.select(icon_at)
	_filling = false

func _submit_holds_filter() -> void:
	var needle: String = pick_filter.text.strip_edges().to_lower()
	if needle.is_empty():
		return
	for at: int in range(HOLD_COMMAND + 1, hold_names.size()):
		var candidate: String = hold_names[at]
		if not candidate.is_empty() and candidate.to_lower().contains(needle):
			holds.select(at)
			icon_picker.select(0)
			show_fields()
			_mark_dirty()
			return

func _populate_holds_items(needle: String = "", pin_name: String = "") -> void:
	holds.clear()
	hold_names.clear()
	holds.add_item(EMPTY_WORDS)
	hold_names.append("")
	holds.add_item(COMMAND_WORDS)
	hold_names.append("")
	var aliases: Array = engine.effective_aliases().keys() if engine != null else []
	aliases.sort()
	var filtered_aliases: PackedStringArray = []
	for alias: Variant in aliases:
		var a_name: String = str(alias)
		if needle.is_empty() or a_name.to_lower().contains(needle) or (ALIAS_PREFIX + a_name) == pin_name:
			filtered_aliases.append(a_name)
	if not filtered_aliases.is_empty():
		holds.add_separator("Aliases")
		hold_names.append("")
		for alias_name: String in filtered_aliases:
			holds.add_item(ALIAS_PREFIX + alias_name)
			hold_names.append(ALIAS_PREFIX + alias_name)
	var row: ActionButtons = row_of_slot(slot)
	var known_names: PackedStringArray = []
	if row != null and row.known != null and row.known.known:
		for skill: String in row.known.rows:
			if row.usable_skill(skill):
				known_names.append(skill)
		known_names.sort()
	var shown_known: PackedStringArray = []
	for skill: String in known_names:
		if needle.is_empty() or skill.to_lower().contains(needle) or skill == pin_name:
			shown_known.append(skill)
	if not shown_known.is_empty():
		holds.add_separator("Yours")
		hold_names.append("")
		for skill: String in shown_known:
			holds.add_item(skill)
			hold_names.append(skill)
	var others: PackedStringArray = []
	if row != null:
		for skill: String in row.usable_table_names():
			if not skill in known_names and (needle.is_empty() or skill.to_lower().contains(needle) or skill == pin_name):
				others.append(skill)
	if not others.is_empty():
		holds.add_separator("Skills and spells")
		hold_names.append("")
		for skill: String in others:
			holds.add_item(skill)
			hold_names.append(skill)
	add_switches(needle, pin_name)

func fill_holds(entry: Dictionary, needle: String = "") -> void:
	_populate_holds_items(needle)
	fill_icons(TypedRead.text(entry, "icon"))
	label_field.text = ""
	command_field.text = ""
	ask_field.text = ""
	ask_toggle.set_pressed_no_signal(false)
	if entry.is_empty():
		holds.select(HOLD_EMPTY)
	elif ActionButtons.is_command(entry):
		var alias_at: int = hold_names.find(ALIAS_PREFIX + TypedRead.text(entry, "command"))
		var switch: Array[String] = CommandEngine.switch_of(TypedRead.text(entry, "command"))
		var switch_at: int = -1
		if not switch.is_empty() and TypedRead.text(entry, "name") == switch[1]:
			switch_at = hold_names.find(SWITCH_PREFIX + switch_command(switch[0], switch[1]))
		if switch_at >= 0:
			holds.select(switch_at)
		else:
			holds.select(alias_at if alias_at >= 0 and TypedRead.text(entry, "name") == TypedRead.text(entry, "command") else HOLD_COMMAND)
		label_field.text = TypedRead.text(entry, "name")
		command_field.text = TypedRead.text(entry, "command")
		ask_field.text = TypedRead.text(entry, "ask")
		ask_toggle.set_pressed_no_signal(not ask_field.text.is_empty())
	else:
		var at: int = hold_names.find(TypedRead.text(entry, "name"))
		holds.select(at if at >= 0 else HOLD_EMPTY)
	show_fields()

func add_switches(needle: String = "", pin_name: String = "") -> void:
	var switches: Dictionary[String, Dictionary] = switch_commands()
	var kept: Array[String] = []
	for command: String in switches:
		var switch: Array[String] = CommandEngine.switch_of(command)
		if needle.is_empty() or switch[1].to_lower().contains(needle) or command.to_lower().contains(needle) or (SWITCH_PREFIX + command) == pin_name:
			kept.append(command)
	if kept.is_empty():
		return
	holds.add_separator("Switch an action on or off")
	hold_names.append("")
	for command: String in kept:
		var switch: Array[String] = CommandEngine.switch_of(command)
		var action: Dictionary = switches[command]
		var named: String = switch[1] if switch[0] == "action" else "%s (%s)" % [switch[1], switch[0]]
		holds.add_item("%s%s · %s" % [SWITCH_PREFIX, named, RuleRows.source_words(str(action.get("layer", "")))])
		holds.set_item_tooltip(holds.item_count - 1, "%s\n%s" % [action.get("pattern", ""), action.get("commands", "")])
		hold_names.append(SWITCH_PREFIX + command)

func fill_icons(chosen: String) -> void:
	icon_picker.clear()
	icon_names.clear()
	icon_picker.add_item(NO_ICON_WORDS)
	icon_names.append("")
	for glyph: Array in AliasButtons.ICONS:
		icon_picker.add_icon_item(AliasButtons.icon_texture(str(glyph[0])), str(glyph[1]))
		icon_names.append(str(glyph[0]))
	var row: ActionButtons = row_of_slot(slot)
	if row != null:
		icon_picker.add_separator("Pictures of skills and spells")
		icon_names.append("")
		var pictured: Array = row.table.keys()
		pictured.sort()
		for skill: Variant in pictured:
			var picture: Texture2D = row.picture_of(ActionButtons.ART_PREFIX + str(skill))
			if picture != null:
				icon_picker.add_icon_item(picture, str(skill))
				icon_names.append(ActionButtons.ART_PREFIX + str(skill))
	icon_picker.select(maxi(icon_names.find(chosen), 0))

func picked_icon() -> String:
	return icon_names[icon_picker.selected] if icon_picker.selected >= 0 and icon_picker.selected < icon_names.size() else ""

func holds_skill() -> bool:
	var named: String = picked_name()
	return holds.selected > HOLD_COMMAND and not named.begins_with(ALIAS_PREFIX) and not named.begins_with(SWITCH_PREFIX)

func _type_for_holds() -> int:
	if holds.selected == HOLD_EMPTY:
		return TYPE_EMPTY
	if holds.selected == HOLD_COMMAND:
		return TYPE_COMMAND
	var named: String = picked_name()
	if named.begins_with(ALIAS_PREFIX):
		return TYPE_ALIAS
	if named.begins_with(SWITCH_PREFIX):
		return TYPE_SWITCH
	return TYPE_SKILL

func _first_hold_of_type(kind: int) -> int:
	for at: int in range(HOLD_COMMAND + 1, hold_names.size()):
		var named: String = hold_names[at]
		if named.is_empty():
			continue
		if kind == TYPE_ALIAS and named.begins_with(ALIAS_PREFIX):
			return at
		if kind == TYPE_SWITCH and named.begins_with(SWITCH_PREFIX):
			return at
		if kind == TYPE_SKILL and not named.begins_with(ALIAS_PREFIX) and not named.begins_with(SWITCH_PREFIX):
			return at
	return -1

func _on_type_selected(kind: int) -> void:
	if _filling:
		return
	if kind == TYPE_EMPTY:
		holds.select(HOLD_EMPTY)
		show_fields()
		_mark_dirty()
		return
	if kind == TYPE_COMMAND:
		customize_as_command()
		return
	if _type_for_holds() == kind:
		return
	var target_at: int = _first_hold_of_type(kind)
	if target_at >= 0:
		holds.select(target_at)
		icon_picker.select(0)
		show_fields()
		_mark_dirty()
	else:
		type_picker.select(_type_for_holds())
		note.text = "No matching items of that type are defined yet."

func customize_as_command() -> void:
	if holds.selected == HOLD_COMMAND:
		type_picker.select(TYPE_COMMAND)
		return
	var was_skill: bool = holds_skill()
	var prev_label: String = label_field.text
	var prev_cmd: String = command_field.text
	holds.select(HOLD_COMMAND)
	show_fields()
	if not prev_label.is_empty():
		label_field.text = prev_label
	if not prev_cmd.is_empty():
		command_field.text = prev_cmd
	_mark_dirty()
	if was_skill:
		note.text = "Customized as a command (no auto-target or mana dimming)."

func take_key(written: String) -> void:
	var forced: String = "-char " if key_layer.selected == 1 and not key_layer.is_item_disabled(1) else "core"
	var result: Dictionary = bind_slot_key(engine, bindings, slot, written, forced, move_key)
	move_key = TypedRead.text(result, "move_key")
	var kept: int = slot
	if not TypedRead.flag(result, "conflict"):
		refresh()
		pick(kept)
	note.text = TypedRead.text(result, "note")

func unbind_key() -> void:
	if engine == null:
		return
	var kept: int = slot
	var text: String = unbind_slot_keys(engine, bindings, kept)
	refresh()
	pick(kept)
	note.text = text

static func bind_slot_key(eng: CommandEngine, bindings_in: InputBindings, number: int, written: String, forced_layer: String, prev_move_key: String) -> Dictionary:
	var command: String = FightKeys.slot_command(number)
	var key: String = InputBindings.key_of(written)
	var bound: Array = eng.effective_bindings().get(key, ["", ""])
	var was: String = str(bound[0])
	if not was.is_empty() and was != command and str(bound[1]) != "system" and prev_move_key != key:
		return {
			"conflict": true,
			"move_key": key,
			"note": "%s runs %s (%s): nothing changed. %s and press %s again to move it here." % [
				InputBindings.shown_key(key), was, RuleRows.source_words(str(bound[1])), KEY_WORDS, InputBindings.shown_key(key)],
		}
	var old: String = replaced_key_for(eng, bindings_in, number, key, command)
	var layer: String = "" if forced_layer == "core" else (forced_layer if not forced_layer.is_empty() else ("-char " if eng.character.bindings.has(key) else ""))
	eng.run("#bind %s%s={%s}" % [layer, InputBindings.shown_key(key), command])
	var wrote_core: bool = forced_layer == "core" and str(eng.core.bindings.get(key, "")) == command
	if wrote_core and eng.character.bindings.has(key):
		eng.run("#unbind -char %s" % InputBindings.shown_key(key))
	var bound_now: bool = str(eng.effective_bindings().get(key, ["", ""])[0]) == command
	if bound_now and not old.is_empty():
		var old_layer: String = "-char " if eng.character.bindings.has(old) else ""
		eng.run("#unbind %s%s" % [old_layer, InputBindings.shown_key(old)])
	if not bound_now:
		return {"conflict": false, "move_key": "", "note": "%s was not bound: slot %d keeps its keys." % [InputBindings.shown_key(key), number]}
	var others: PackedStringArray = bindings_in.hints(command) if bindings_in != null else PackedStringArray()
	var parsed: InputBindings.Spec = InputBindings.parse(written)
	var new_at: int = others.find(parsed.chord.shown()) if parsed != null and parsed.chord != null else -1
	if new_at >= 0:
		others.remove_at(new_at)
	return {
		"conflict": false,
		"move_key": "",
		"note": "%s now presses slot %d%s%s." % [InputBindings.shown_key(key), number,
			"" if was.is_empty() or was == command else " (it ran %s)" % was,
			"" if others.is_empty() else "; also on it: " + ", ".join(others)],
	}

static func replaced_key_for(eng: CommandEngine, bindings_in: InputBindings, _number: int, key: String, command: String) -> String:
	var shown: String = bindings_in.own_hint(command) if bindings_in != null else ""
	if shown.is_empty() and bindings_in != null:
		shown = bindings_in.hint(command)
	var laid: Dictionary = eng.effective_bindings()
	for other: String in laid:
		if other == key or other.get_slice("|", 0) != key.get_slice("|", 0) or str(laid[other][0]) != command or str(laid[other][1]) == "system":
			continue
		var spec: InputBindings.Spec = InputBindings.parse(other.substr(other.find("|") + 1))
		if spec != null and spec.chord != null and spec.chord.shown() == shown:
			return other
	return ""

static func unbind_slot_keys(eng: CommandEngine, _bindings_in: InputBindings, number: int) -> String:
	var command: String = FightKeys.slot_command(number)
	var laid: Dictionary = eng.effective_bindings()
	var removed: PackedStringArray = []
	for key: String in laid:
		if str(laid[key][0]) != command:
			continue
		var origin: String = str(laid[key][1])
		var shown: String = InputBindings.shown_key(key)
		if origin == "core":
			eng.run("#unbind %s" % shown)
		elif origin.begins_with("character:"):
			eng.run("#unbind -char %s" % shown)
		else:
			eng.run("#bind %s=" % shown)
		removed.append(shown)
	if removed.is_empty():
		return "Slot %d has no key bound." % number
	return "Unbound %s from slot %d." % [", ".join(removed), number]

static func switch_command(verb: String, label: String) -> String:
	return "#%s !%s" % [verb, label]

static func switch_commands_of(eng: CommandEngine) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if eng == null:
		return found
	for action: Dictionary in eng.effective_actions():
		var command: String = switch_command(InputProfile.rule_of(action), str(action.get("label", "")))
		if not CommandEngine.switch_of(command).is_empty() and not found.has(command):
			found[command] = action
	return found

func switch_commands() -> Dictionary[String, Dictionary]:
	return switch_commands_of(engine)

func show_fields() -> void:
	var is_empty: bool = holds.selected == HOLD_EMPTY
	var command: bool = holds.selected == HOLD_COMMAND
	var alias: bool = picked_name().begins_with(ALIAS_PREFIX)
	var is_switch: bool = picked_name().begins_with(SWITCH_PREFIX)
	var skill: bool = holds_skill()
	var can_ask: bool = command or alias
	type_picker.select(_type_for_holds())
	label_field.editable = command
	command_field.editable = command
	customize_button.visible = skill or alias or is_switch
	ask_toggle.disabled = not can_ask
	ask_field.editable = can_ask
	icon_picker.disabled = skill or is_empty
	icon_grid_button.disabled = skill or is_empty
	var was_filling: bool = _filling
	_filling = true
	if not can_ask:
		ask_field.text = ""
		ask_toggle.set_pressed_no_signal(false)
	if is_empty:
		label_field.text = ""
		command_field.text = ""
	elif alias:
		var named: String = picked_name().trim_prefix(ALIAS_PREFIX)
		label_field.text = named
		command_field.text = named
	elif is_switch:
		command_field.text = picked_name().trim_prefix(SWITCH_PREFIX)
		label_field.text = CommandEngine.switch_of(command_field.text)[1]
	elif not command:
		var row: ActionButtons = row_of_slot(slot)
		label_field.text = picked_name()
		command_field.text = row.command_for({"name": picked_name()}, "") if skill and row != null else ""
	_filling = was_filling
	_sync_speed_bar(skill)
	set_button.disabled = rows.is_empty()
	key_button.disabled = rows.is_empty() or engine == null

func _sync_speed_bar(skill: bool) -> void:
	var row: ActionButtons = row_of_slot(slot)
	var spell_name: String = picked_name()
	var is_spell_now: bool = skill and row != null and action_bar != null and row.is_spell({"name": spell_name})
	speed_bar.visible = is_spell_now
	if is_spell_now:
		var mode: String = action_bar.spell_effort_of(spell_name)
		var idx: int = ActionBar.EFFORT_MODES.find(mode)
		speed_picker.select(idx if idx >= 0 else 1)

func _on_speed_selected(index: int) -> void:
	if _filling or action_bar == null or not holds_skill():
		return
	if index < 0 or index >= ActionBar.EFFORT_MODES.size():
		return
	var spell_name: String = picked_name()
	if action_bar.set_spell_effort(spell_name, ActionBar.EFFORT_MODES[index]):
		var row: ActionButtons = row_of_slot(slot)
		if row != null:
			command_field.text = row.command_for({"name": spell_name}, "")
		note.text = "Casting speed for %s set to %s." % [spell_name, speed_picker.get_item_text(index)]

func picked_name() -> String:
	return hold_names[holds.selected] if holds.selected >= 0 and holds.selected < hold_names.size() else ""

func set_slot() -> void:
	var row: ActionButtons = row_of_slot(slot)
	if row == null:
		return
	var place: int = slot - row.first_slot
	var named: String = picked_name()
	var ask_value: String = ask_field.text.strip_edges()
	if ask_toggle.button_pressed and ask_value.is_empty():
		var lbl: String = label_field.text.strip_edges()
		ask_value = (lbl if not lbl.is_empty() else ActionButtons.command_label(command_field.text)).to_lower() + ":"
	if holds.selected == HOLD_EMPTY:
		row.put(place, "")
	elif holds.selected == HOLD_COMMAND:
		if not row.put_command(place, label_field.text, command_field.text, picked_icon(), ask_value):
			note.text = "A command cell needs a command line."
			return
	elif named.begins_with(ALIAS_PREFIX):
		var alias: String = named.trim_prefix(ALIAS_PREFIX)
		row.put_command(place, alias, alias, picked_icon(), ask_value)
	elif named.begins_with(SWITCH_PREFIX):
		row.put_command(place, label_field.text, command_field.text, picked_icon())
	elif not named.is_empty():
		if not ask_field.text.strip_edges().is_empty():
			note.text = "A skill or a spell asks for nothing; asks are for commands and aliases."
			return
		if action_bar != null:
			action_bar.put_skill_unique(slot, named)
		else:
			row.put(place, named)
	var kept: int = slot
	_dirty = false
	refresh()
	pick(kept)
	note.text = "Slot %d now holds %s." % [kept, describe(entry_of_slot(kept)) if not entry_of_slot(kept).is_empty() else "nothing"]

func clear_slot() -> void:
	holds.select(HOLD_EMPTY)
	show_fields()
	set_slot()

func _on_cell_dropped(from_slot: int, to_slot: int) -> void:
	if action_bar != null and action_bar.swap_slots(from_slot, to_slot):
		refresh()
		pick(to_slot)
		note.text = "Swapped slot %d and slot %d." % [from_slot, to_slot]

func _open_slot_menu(duplicate_mode: bool) -> void:
	_swap_duplicate = duplicate_mode
	swap_menu.clear()
	for row: ActionButtons in rows:
		if row.first_slot == 13:
			swap_menu.add_separator("Extra row (13–24)")
		for place: int in range(row.places):
			var num: int = row.first_slot + place
			var entry: Dictionary = row.entry_at(place)
			var text: String = "Slot %d" % num if entry.is_empty() else "Slot %d · %s" % [num, str(entry.get("name", ""))]
			swap_menu.add_item(text, num)
			swap_menu.set_item_disabled(swap_menu.get_item_count() - 1, num == slot)
	var anchor: Button = dup_button if duplicate_mode else swap_button
	WindowPlace.menu_at(swap_menu, anchor.get_global_rect().position)

func _on_swap_or_dup_picked(target_slot: int) -> void:
	if action_bar == null:
		return
	var ok: bool = action_bar.duplicate_slot(slot, target_slot) if _swap_duplicate else action_bar.swap_slots(slot, target_slot)
	if ok:
		var verb: String = "Duplicated slot %d to slot %d." if _swap_duplicate else "Swapped slot %d and slot %d."
		var old_slot: int = slot
		refresh()
		pick(target_slot)
		note.text = verb % [old_slot, target_slot]

func _open_icon_grid() -> void:
	icon_popup.open_at(icon_grid_button, row_of_slot(slot), picked_icon())

func _on_icon_grid_picked(icon_id: String) -> void:
	var at: int = icon_names.find(icon_id)
	if at >= 0:
		icon_picker.select(at)
		_mark_dirty()

func _restore_saved() -> void:
	if action_bar != null and action_bar.restore_saved(slot):
		var kept: int = slot
		refresh()
		pick(kept)
		note.text = "Restored saved content on slot %d." % kept

func _keep_exchanged() -> void:
	if action_bar != null and action_bar.keep_exchanged(slot):
		var kept: int = slot
		refresh()
		pick(kept)
		note.text = "Kept temporary content permanently on slot %d." % kept

func _on_key_button_pressed() -> void:
	if key_asked.get_connections().is_empty():
		start_capture()
	else:
		key_asked.emit()

func is_capturing() -> bool:
	return _capturing

func start_capture() -> void:
	_capturing = true
	key_button.text = KEY_WAIT_WORDS

func end_capture() -> void:
	_capturing = false
	key_button.text = KEY_WORDS

func _input(event: InputEvent) -> void:
	if not _capturing or not is_visible_in_tree():
		_capturing = _capturing and is_visible_in_tree()
		return
	if KeyCaptureControl.is_capture_left(event):
		if event is InputEventKey or (event is InputEventMouseButton and key_button.get_global_rect().has_point((event as InputEventMouseButton).position)):
			get_viewport().set_input_as_handled()
		end_capture()
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		var key: InputEventKey = event
		if KeyCaptureControl.is_modifier_key(key):
			return
		var written: String = KeyCaptureControl.key_input(key)
		if written.is_empty():
			note.text = "That key has no name a binding can use (%s); press another." % KeyCaptureControl.key_label(key)
			return
		end_capture()
		take_key(written)
	elif event is InputEventMouseButton and event.is_pressed():
		get_viewport().set_input_as_handled()
		var written: String = InputBindings.of_mouse(event)
		if written.is_empty():
			return
		end_capture()
		take_key(written)

func _reset_bar() -> void:
	reset_confirm.visible = false
	if action_bar != null and action_bar.reset_defaults():
		var kept: int = slot
		refresh()
		pick(kept)
		note.text = "Action bar reset to defaults."

func _run_engine_command(command: String) -> Dictionary:
	var out: Dictionary = {"bad": false, "message": ""}
	var capture: Callable = func(text: String, is_bad: bool) -> void:
		out["message"] = text
		if is_bad:
			out["bad"] = true
	engine.said.connect(capture)
	engine.run(command)
	if engine.said.is_connected(capture):
		engine.said.disconnect(capture)
	if engine.stopped():
		out["bad"] = true
	return out

func _add_session_quick() -> void:
	if engine == null:
		return
	var label: String = quick_label_in.text.strip_edges()
	var cmd: String = quick_cmd_in.text.strip_edges()
	if label.is_empty() or cmd.is_empty():
		note.text = "A quick button needs both a label and a command."
		return
	var opts: String = ""
	var sec_text: String = quick_sec_in.text.strip_edges()
	if not sec_text.is_empty():
		opts += "-for %s " % sec_text
	var pri: int = int(quick_pri_in.value)
	if pri != QuickButtons.PRIORITY_USUAL:
		opts += "-pri %d " % pri
	var res: Dictionary = _run_engine_command("#quick %s%s=%s" % [opts, label, cmd])
	if TypedRead.flag(res, "bad"):
		note.text = TypedRead.text(res, "message", "Could not add quick button.")
		return
	quick_label_in.text = ""
	quick_cmd_in.text = ""
	quick_sec_in.text = ""
	if not TypedRead.text(res, "message").is_empty():
		note.text = TypedRead.text(res, "message")
	fill_quick()

func _edit_session_quick(entry: QuickButtons.Entry) -> void:
	quick_label_in.text = entry.label
	quick_cmd_in.text = entry.command
	quick_sec_in.text = str(maxi(1, int(ceil(entry.left)))) if entry.left < INF else ""
	quick_pri_in.value = entry.priority
	if quick_cmd_in.is_inside_tree():
		quick_cmd_in.grab_focus()

func _remove_session_quick(label: String) -> void:
	if engine == null:
		return
	engine.run("#unquick %s" % label)
	fill_quick()

func fill_quick() -> void:
	for child: Node in quick_list.get_children():
		quick_list.remove_child(child)
		child.queue_free()
	var standing: Array = quick.standing() if quick != null else []
	if standing.is_empty():
		var none: Label = HudStyle.text("None standing now. " + QUICK_HELP, HudStyle.TINY_SIZE, &"text_dim")
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quick_list.add_child(none)
		return
	for entry: QuickButtons.Entry in standing:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP)
		var key_text: String = quick.key_of(entry) if quick != null else ""
		var key_lbl := HudStyle.text(key_text if not key_text.is_empty() else "Slot %d" % entry.number, HudStyle.TINY_SIZE, &"text_dim")
		key_lbl.custom_minimum_size.x = 46.0
		line.add_child(key_lbl)
		var label: Label = HudStyle.text(entry.label, HudStyle.SMALL_SIZE, &"text")
		label.custom_minimum_size.x = 110.0
		line.add_child(label)
		var command: Label = HudStyle.text(QuickButtons.shown(entry), HudStyle.SMALL_SIZE, &"accent")
		command.add_theme_font_override(&"font", HudStyle.monospace())
		command.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		command.clip_text = true
		line.add_child(command)
		line.add_child(HudStyle.text("%d s left" % int(entry.left) if entry.left < INF else "until taken away", HudStyle.TINY_SIZE, &"text_dim"))
		if engine != null and not entry.owned and entry.key == entry.label:
			var ed := HudStyle.window_button(null, "Edit", &"", _edit_session_quick.bind(entry))
			ed.name = "EditQuick_" + InputProfile.slug(entry.label)
			line.add_child(ed)
			var rm := HudStyle.window_button(null, "Remove", &"", _remove_session_quick.bind(entry.label))
			rm.name = "RemoveQuick_" + InputProfile.slug(entry.label)
			line.add_child(rm)
		quick_list.add_child(line)
	var help: Label = HudStyle.text(QUICK_HELP, HudStyle.TINY_SIZE, &"text_dim")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick_list.add_child(help)

func _effective_places() -> Array[Dictionary]:
	var by_key: Dictionary[String, Dictionary] = {}
	if engine == null:
		return []
	for layer: InputProfile in engine.layers():
		for qkey: String in layer.quicks:
			var ql: QuickLine = layer.quicks[qkey]
			by_key[qkey] = {"quick": ql, "origin": layer.name}
	var out: Array[Dictionary] = []
	var sorted_keys: Array = by_key.keys()
	sorted_keys.sort()
	for qkey: Variant in sorted_keys:
		out.append(by_key[str(qkey)])
	return out

func _add_place_quick() -> void:
	if engine == null:
		return
	var label: String = place_label_in.text.strip_edges()
	var cmd: String = place_cmd_in.text.strip_edges()
	if label.is_empty() or cmd.is_empty():
		note.text = "A place quick button needs both a label and a command."
		return
	var idx: int = place_kind_in.selected
	var word: String = place_word_in.text.strip_edges()
	if idx > 0 and word.is_empty():
		note.text = "Enter a room ID or word for this place button."
		return
	var where: String = QuickLine.ROOM
	if idx == 1:
		if not QuickLine.is_room(word):
			note.text = "Enter a room ID such as mume:1234."
			return
		where = "%s %s" % [QuickLine.ROOM, word]
	elif idx == 2:
		where = "%s %s" % [QuickLine.MOB, word]
	elif idx == 3:
		where = "%s %s" % [QuickLine.ITEM, word]
	var layer: String = "-char " if place_layer_in.selected == 1 and not place_layer_in.is_item_disabled(1) else "-core "
	var pri: int = int(place_pri_in.value)
	var pri_part: String = "-pri %d " % pri if pri != QuickButtons.PRIORITY_USUAL else ""
	var res: Dictionary = _run_engine_command("#quick %s%s %s%s=%s" % [layer, where, pri_part, label, cmd])
	if TypedRead.flag(res, "bad"):
		note.text = TypedRead.text(res, "message", "Could not save place quick button.")
		return
	place_label_in.text = ""
	place_cmd_in.text = ""
	place_word_in.text = ""
	if not TypedRead.text(res, "message").is_empty():
		note.text = TypedRead.text(res, "message")
	fill_places()

func _edit_place_quick(ql: QuickLine, origin: String) -> void:
	if ql.place == QuickLine.MOB:
		place_kind_in.select(2)
	elif ql.place == QuickLine.ITEM:
		place_kind_in.select(3)
	elif not ql.word.is_empty():
		place_kind_in.select(1)
	else:
		place_kind_in.select(0)
	place_word_in.visible = place_kind_in.selected > 0
	place_word_in.placeholder_text = "mume:ID" if place_kind_in.selected == 1 else "word"
	place_word_in.text = ql.word
	place_label_in.text = ql.label
	place_cmd_in.text = ql.command
	place_pri_in.value = ql.priority
	place_layer_in.select(1 if origin.begins_with("character:") and not place_layer_in.is_item_disabled(1) else 0)
	if place_cmd_in.is_inside_tree():
		place_cmd_in.grab_focus()

func _remove_place_quick(ql: QuickLine, origin: String) -> void:
	if engine == null:
		return
	var layer: String = "-char " if origin.begins_with("character:") else ""
	engine.run("#unquick %s%s %s" % [layer, ql.where(), ql.label])
	fill_places()

func fill_places() -> void:
	for child: Node in place_list.get_children():
		place_list.remove_child(child)
		child.queue_free()
	var found: Array[Dictionary] = _effective_places()
	if found.is_empty():
		place_list.add_child(HudStyle.text("No saved place quick buttons.", HudStyle.TINY_SIZE, &"text_dim"))
		return
	var shown_count: int = 0
	for item: Dictionary in found:
		var raw_ql: Variant = item.get("quick")
		if not raw_ql is QuickLine:
			continue
		var ql: QuickLine = raw_ql
		var origin: String = TypedRead.text(item, "origin")
		if ql.is_off():
			continue
		shown_count += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP)
		var where_lbl := HudStyle.text(ql.where(), HudStyle.TINY_SIZE, &"text_dim")
		where_lbl.custom_minimum_size.x = 130.0
		where_lbl.clip_text = true
		where_lbl.tooltip_text = ql.where()
		line.add_child(where_lbl)
		var label_lbl := HudStyle.text(ql.label, HudStyle.SMALL_SIZE, &"text")
		label_lbl.custom_minimum_size.x = 100.0
		label_lbl.clip_text = true
		line.add_child(label_lbl)
		var cmd_lbl := HudStyle.text(ql.command, HudStyle.SMALL_SIZE, &"accent")
		cmd_lbl.add_theme_font_override(&"font", HudStyle.monospace())
		cmd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cmd_lbl.clip_text = true
		line.add_child(cmd_lbl)
		line.add_child(HudStyle.text(RuleRows.source_words(origin), HudStyle.TINY_SIZE, &"text_dim"))
		var ed := HudStyle.window_button(null, "Edit", &"", _edit_place_quick.bind(ql, origin))
		ed.name = "EditPlace_" + InputProfile.slug(ql.label)
		line.add_child(ed)
		var rm := HudStyle.window_button(null, "Disable" if origin == "system" else "Remove", &"", _remove_place_quick.bind(ql, origin))
		rm.name = "RemovePlace_" + InputProfile.slug(ql.label)
		line.add_child(rm)
		place_list.add_child(line)
	if shown_count == 0:
		place_list.add_child(HudStyle.text("No saved place quick buttons.", HudStyle.TINY_SIZE, &"text_dim"))
