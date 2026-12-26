class_name TopStrip
extends HBoxContainer

enum Mark { PK, CAPTURE, FPS, EXAMINE }

const TOP: float = 2.0
const GAP: float = 8.0

var status := HBoxContainer.new()
var right_edge: float = 0.0
var left_limit: float = 0.0
var _ranks: Dictionary[Control, int] = {}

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

func hold(sound: Control, parts: Array[Control]) -> void:
	add_child(sound)
	move_child(sound, 0)
	for part: Control in parts:
		status.add_child(part)

func add_mark(mark: Control, rank: Mark) -> void:
	if mark.get_parent() != null:
		mark.reparent(status)
	else:
		status.add_child(mark)
	mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var at: int = 1
	for child: Node in status.get_children():
		if child != mark and _ranks.has(child as Control) and _ranks[child as Control] < int(rank):
			at = child.get_index() + 1
	_ranks[mark] = int(rank)
	status.move_child(mark, at)

func place(right: float, top: float, height: float) -> void:
	right_edge = right
	var wide: float = get_combined_minimum_size().x
	size = Vector2(wide, maxf(height, get_combined_minimum_size().y))
	position = Vector2(right - wide, top)

func has_room(extra: float) -> bool:
	return right_edge - get_combined_minimum_size().x - extra >= left_limit
