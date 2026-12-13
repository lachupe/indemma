class_name VariablesLine
extends HBoxContainer

signal refreshed

const NONE: String = "—"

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

func _init() -> void:
	name = "TargetAndDoor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	for value: Button in [target_value, door_value]:
		HudStyle.bare_button(value, "", HudStyle.SMALL_SIZE)
		HudStyle.tint(value, &"title")
		HudStyle.shadowed(value)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.custom_minimum_size.y = HudStyle.HIT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_value.name = "Target"
	door_value.name = "CurrentDoor"
	add_child(target_value)
	var divider: Label = HudStyle.text("|", HudStyle.SMALL_SIZE, &"text_dim")
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(divider)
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
	target_value.text = "Tgt: " + target_now
	target_value.tooltip_text = target_value.text
	target_value.disabled = targets == null or (target_now == NONE and not targets.has_targets())
	door_value.text = "Door: " + door_now
	door_value.tooltip_text = door_value.text
	door_value.disabled = doors == null or not doors.has_door() or not visible
	refreshed.emit()

func wanted_width(most: float) -> float:
	var font: Font = target_value.get_theme_font(&"font")
	var font_size: int = target_value.get_theme_font_size(&"font_size")
	var sep: float = float(get_theme_constant(&"separation"))
	var target_w: float = ceilf(font.get_string_size(target_value.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 12.0
	var door_w: float = ceilf(font.get_string_size(door_value.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 12.0
	var div_w: float = ceilf(font.get_string_size("|", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 4.0
	return minf(most, target_w + door_w + div_w + sep * 2.0)
