class_name VariablesLine
extends HBoxContainer

signal refreshed

const NONE: String = "—"
const TARGET_LABEL: String = "target: "
const SELECTED_LABEL: String = "sel: "
const DOOR_LABEL: String = "door: "

var targets: TargetState
var doors: DoorRow
var gate: SessionGate
var held_back: bool = false:
	set(value):
		held_back = value
		refresh()
var target_value := Button.new()
var selected_value := Button.new()
var door_value := Button.new()
var _inputs: HudInputs
var _said: Dictionary = {}

func _init() -> void:
	name = "TargetAndDoor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", HudStyle.GAP)
	for value: Button in [target_value, selected_value, door_value]:
		HudStyle.variable_pill(value, "")
		HudStyle.tint(value, &"accent" if value == selected_value else &"title")
		HudStyle.shadowed(value)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.custom_minimum_size.y = HudStyle.HIT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_value.name = "Target"
	selected_value.name = "Selected"
	selected_value.visible = false
	door_value.name = "CurrentDoor"
	add_child(target_value)
	add_child(selected_value)
	add_child(door_value)
	target_value.pressed.connect(func() -> void:
		if targets != null and playing():
			targets.cycle(1)
			refresh())
	selected_value.pressed.connect(func() -> void:
		if targets != null and playing():
			targets.clear_selection()
			refresh())
	door_value.pressed.connect(func() -> void:
		if doors != null and playing():
			doors.toggle_actions())
	_inputs = HudInputs.on(self, &"hud.variables_line", refresh)
	_inputs.follow_fight(func() -> Object: return targets)
	_inputs.fact(playing)
	_inputs.fact(func() -> Variant:
		if targets == null:
			return null
		return [targets.selection_kind(), targets.selection_title(), targets.target_kind, targets.target_title()])
	_inputs.fact(func() -> Variant:
		if doors == null or doors.model == null:
			return null
		return [doors.current, doors.model.revision, doors.explicit_word()])
	hide()

func bind(source: TargetState, door_actions: DoorRow, session_gate: SessionGate) -> void:
	if targets != null and targets != source:
		if targets.selection_changed.is_connected(_on_selection_or_target):
			targets.selection_changed.disconnect(_on_selection_or_target)
		if targets.target_changed.is_connected(_on_target_changed):
			targets.target_changed.disconnect(_on_target_changed)
	targets = source
	if targets != null:
		if not targets.selection_changed.is_connected(_on_selection_or_target):
			targets.selection_changed.connect(_on_selection_or_target)
		if not targets.target_changed.is_connected(_on_target_changed):
			targets.target_changed.connect(_on_target_changed)
	doors = door_actions
	gate = session_gate
	_inputs.touch()
	refresh()

func _on_selection_or_target(_info: Dictionary) -> void:
	_inputs.touch()

func _on_target_changed() -> void:
	_inputs.touch()

func playing() -> bool:
	return gate != null and gate.playing()

func target_text() -> String:
	if targets == null or not playing():
		return NONE
	var title: String = targets.target_title()
	if not title.is_empty():
		return title
	var word: String = targets.target_word()
	return word if not word.is_empty() else NONE

func selected_text() -> String:
	if targets == null or not playing():
		return ""
	return targets.selection_title()

func door_text() -> String:
	if doors == null or not playing():
		return NONE
	var words: String = doors.selection_text()
	return words if not words.is_empty() else NONE

func refresh() -> void:
	visible = not held_back and playing()
	var target_now: String = target_text()
	var sel_now: String = selected_text()
	var door_now: String = door_text()
	target_value.text = TARGET_LABEL + target_now
	target_value.tooltip_text = "Cycle target" if target_now == NONE else "Cycle target (%s)" % target_now
	target_value.disabled = targets == null or (target_now == NONE and not targets.has_targets())
	selected_value.visible = not sel_now.is_empty()
	selected_value.text = SELECTED_LABEL + sel_now if not sel_now.is_empty() else ""
	selected_value.tooltip_text = "Clear selection (%s)" % sel_now if not sel_now.is_empty() else "Selection"
	door_value.text = DOOR_LABEL + door_now
	door_value.tooltip_text = "Open door actions" if door_now == NONE else "Door actions (%s)" % door_now
	door_value.disabled = doors == null or not doors.has_door() or not visible
	light(target_value, target_now)
	light(selected_value, sel_now if not sel_now.is_empty() else NONE)
	light(door_value, door_now)
	refreshed.emit()

func light(value: Button, now: String) -> void:
	var before: String = str(_said.get(value, ""))
	_said[value] = now if visible else ""
	if visible and not before.is_empty() and now != before and now != NONE:
		ActionNotice.flash(value, HudStyle.LIT_TINT, ActionNotice.LIT_SECONDS)

func button_pad(button: Button) -> float:
	var box: StyleBox = button.get_theme_stylebox(&"normal")
	if box != null:
		return ceilf(box.content_margin_left + box.content_margin_right) + 4.0
	return 26.0

func button_span(button: Button, text_of: String) -> float:
	var font: Font = button.get_theme_font(&"font")
	var font_size: int = button.get_theme_font_size(&"font_size")
	return ceilf(font.get_string_size(text_of, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + button_pad(button)

func wanted_width(most: float) -> float:
	var items: Array = []
	for entry: Array in [[target_value, TARGET_LABEL + NONE], [selected_value, SELECTED_LABEL + NONE], [door_value, DOOR_LABEL + NONE]]:
		var button: Button = entry[0]
		if button.visible:
			var full_w: float = button_span(button, button.text)
			var floor_w: float = minf(full_w, button_span(button, str(entry[1])))
			items.append([button, full_w, floor_w])
	if items.is_empty():
		return 0.0
	if items.size() == 1:
		var sole: Button = items[0][0]
		sole.custom_minimum_size.x = 0.0
		sole.size_flags_stretch_ratio = 1.0
		return minf(most, float(items[0][1]))
	var sep: float = float(get_theme_constant(&"separation"))
	var avail: float = maxf(most - sep * float(items.size() - 1), 0.0)
	var share: float = floorf(avail / float(items.size()))
	var total: float = sep * float(items.size() - 1)
	for entry: Array in items:
		var button: Button = entry[0]
		var full_w: float = float(entry[1])
		var floor_w: float = minf(float(entry[2]), share)
		button.custom_minimum_size.x = floor_w
		button.size_flags_stretch_ratio = maxf(full_w, floor_w)
		total += full_w
	return minf(most, total)
