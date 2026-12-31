class_name TopStrip
extends HBoxContainer

enum Mark { PK, EXAMINE, FPS, DELAY }

const FIGURES: Array[Mark] = [Mark.FPS, Mark.DELAY]

const TOP: float = 2.0
const GAP: float = 1.0

var status := HBoxContainer.new()
var sound_rule: Control = HudStyle.rule(true)
var marks_rule: Control = HudStyle.rule(true)
var fps_rule: Control = HudStyle.rule(true)
var link_rule: Control = HudStyle.rule(true)
var _ranks: Dictionary[Control, int] = {}
var _sound: Control = null

func _init() -> void:
	name = "TopStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", int(GAP))
	status.name = "TopStatus"
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.alignment = BoxContainer.ALIGNMENT_END
	status.add_theme_constant_override("separation", int(GAP))
	add_child(status)
	for rule: Control in [sound_rule, marks_rule, fps_rule]:
		status.add_child(rule)
	rule_off()

func hold(sound: Control, linked: Array[Control], closing: Control) -> void:
	_sound = sound
	add_child(sound)
	move_child(sound, 0)
	for part: Control in linked:
		status.add_child(part)
	status.add_child(link_rule)
	status.add_child(closing)
	sound.visibility_changed.connect(rule_off)
	rule_off()

func add_mark(mark: Control, rank: Mark) -> void:
	if mark.get_parent() != null:
		mark.reparent(status)
	else:
		status.add_child(mark)
	mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var at: int = (fps_rule if rank in FIGURES else marks_rule).get_index()
	for other: Control in _ranks:
		if other != mark and is_instance_valid(other) and _ranks[other] > int(rank) and (_ranks[other] in FIGURES) == (rank in FIGURES):
			at = mini(at, other.get_index())
	_ranks[mark] = int(rank)
	status.move_child(mark, at)
	mark.visibility_changed.connect(rule_off)
	rule_off()

func rule_off() -> void:
	var marks: bool = false
	var figures: bool = false
	for mark: Control in _ranks:
		if not is_instance_valid(mark) or not mark.visible:
			continue
		if _ranks[mark] in FIGURES:
			figures = true
		else:
			marks = true
	sound_rule.visible = _sound != null and _sound.visible
	marks_rule.visible = marks
	fps_rule.visible = figures

func place(right: float, top: float, height: float) -> void:
	var wide: float = get_combined_minimum_size().x
	size = Vector2(wide, maxf(height, get_combined_minimum_size().y))
	position = Vector2(right - wide, top)
