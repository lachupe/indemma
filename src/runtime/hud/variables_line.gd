class_name VariablesLine
extends HBoxContainer

signal refreshed

const NONE: String = "—"
const TARGET_LABEL: String = "target: "
const DOOR_LABEL: String = "door: "

var targets: TargetState
var doors: DoorRow
var gate: SessionGate
var held_back: bool = false:
	set(value):
		held_back = value
		refresh()
var target_value := Button.new()
var door_value := Button.new()
var _inputs: HudInputs
var _said: Dictionary = {}

func _init() -> void:
	name = "TargetAndDoor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", HudStyle.GAP)
	for value: Button in [target_value, door_value]:
		HudStyle.variable_pill(value, "")
		HudStyle.tint(value, &"title")
		HudStyle.shadowed(value)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.custom_minimum_size.y = HudStyle.HIT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_value.name = "Target"
	door_value.name = "CurrentDoor"
	add_child(target_value)
	add_child(door_value)
	target_value.pressed.connect(func() -> void:
		if targets != null and playing():
			targets.cycle(1)
			refresh())
	door_value.pressed.connect(func() -> void:
		if doors != null and playing():
			doors.toggle_actions())
	_inputs = HudInputs.on(self, &"hud.variables_line", refresh)
	_inputs.follow_fight(func() -> Object: return targets)
	_inputs.fact(playing)
	_inputs.fact(func() -> Variant:
		if doors == null or doors.model == null:
			return null
		return [doors.current, doors.model.revision, doors.explicit_word()])
	hide()

func bind(source: TargetState, door_actions: DoorRow, session_gate: SessionGate) -> void:
	targets = source
	doors = door_actions
	gate = session_gate
	_inputs.touch()
	refresh()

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

func door_text() -> String:
	if doors == null or not playing():
		return NONE
	var words: String = doors.selection_text()
	return words if not words.is_empty() else NONE

func refresh() -> void:
	visible = not held_back and playing()
	var target_now: String = target_text()
	var door_now: String = door_text()
	target_value.text = TARGET_LABEL + target_now
	target_value.tooltip_text = "Cycle target" if target_now == NONE else "Cycle target (%s)" % target_now
	target_value.disabled = targets == null or (target_now == NONE and not targets.has_targets())
	door_value.text = DOOR_LABEL + door_now
	door_value.tooltip_text = "Open door actions" if door_now == NONE else "Door actions (%s)" % door_now
	door_value.disabled = doors == null or not doors.has_door() or not visible
	light(target_value, target_now)
	light(door_value, door_now)
	refreshed.emit()

func light(value: Button, now: String) -> void:
	var before: String = str(_said.get(value, ""))
	_said[value] = now if visible else ""
	if visible and not before.is_empty() and now != before and now != NONE:
		ActionNotice.flash(value, ActionNotice.LIT_TINT, ActionNotice.LIT_SECONDS)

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
	for entry: Array in [[target_value, TARGET_LABEL + NONE], [door_value, DOOR_LABEL + NONE]]:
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
	var avail: float = maxf(most - sep, 0.0)
	var a_floor: float = minf(float(items[0][2]), floorf(avail * 0.45))
	var b_floor: float = minf(float(items[1][2]), floorf(avail * 0.45))
	(items[0][0] as Button).custom_minimum_size.x = a_floor
	(items[1][0] as Button).custom_minimum_size.x = b_floor
	var total: float = float(items[0][1]) + float(items[1][1]) + sep
	(items[0][0] as Button).size_flags_stretch_ratio = maxf(float(items[0][1]), a_floor)
	(items[1][0] as Button).size_flags_stretch_ratio = maxf(float(items[1][1]), b_floor)
	return minf(most, total)
