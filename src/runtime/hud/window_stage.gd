class_name WindowStage
extends Container

const ASPECT: float = 8.0 / 11.0
const FIGURE_LEAST_TALL: float = 275.0
const FIGURE_MOST_TALL: float = 660.0
const FIGURE_LEAST_WIDE: float = 200.0
const SIDE_MOST: float = 420.0
const GAP: float = float(HudStyle.GAP_COLUMN)

var left := VBoxContainer.new()
var centre := VBoxContainer.new()
var right := VBoxContainer.new()
var figure: Control
var chosen: Dictionary = {"figure": Vector2(320.0, 440.0), "side": 0.0, "stacked": false}

func _init() -> void:
	name = "Stage"
	for zone: VBoxContainer in [left, centre, right]:
		zone.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
		add_child(zone)
	left.name = "Left"
	centre.name = "Centre"
	right.name = "Right"
	centre.add_theme_constant_override("separation", HudStyle.GAP)

static func sizes(room: Vector2, below: float, side_least: float) -> Dictionary:
	var tall: float = clampf(room.y - below - GAP, FIGURE_LEAST_TALL, FIGURE_MOST_TALL)
	var wide: float = roundf(tall * ASPECT)
	var free: float = room.x - 2.0 * GAP
	var side_most: float = maxf(SIDE_MOST, side_least)
	var side: float = clampf(floorf((free - wide) * 0.5), side_least, side_most)
	var stacked: bool = false
	if (free - wide) * 0.5 < side_least:
		wide = maxf(free - 2.0 * side_least, FIGURE_LEAST_WIDE)
		side = side_least
		if free - 2.0 * side_least < FIGURE_LEAST_WIDE:
			stacked = true
			wide = FIGURE_LEAST_WIDE
		wide = roundf(wide)
		tall = roundf(wide / ASPECT)
	return {"figure": Vector2(wide, tall), "side": side, "stacked": stacked}

func fit(room: Vector2) -> void:
	var below: float = 0.0
	for child: Node in centre.get_children():
		var control := child as Control
		if control != null and control != figure and control.visible:
			below += control.get_combined_minimum_size().y + GAP
	chosen = sizes(room, below, maxf(content_width(left), content_width(right)))
	var shown: Vector2 = chosen["figure"]
	if figure != null:
		figure.custom_minimum_size = shown
		figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for child: Node in centre.get_children():
		var control := child as Control
		if control != null and control != figure:
			control.custom_minimum_size.x = shown.x
			control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for zone: Control in [left, right]:
		zone.custom_minimum_size.x = float(chosen["side"])
	update_minimum_size()
	queue_sort()

static func content_width(zone: Container) -> float:
	var widest: float = 0.0
	for child: Node in zone.get_children():
		var control := child as Control
		if control != null and control.visible:
			widest = maxf(widest, control.get_combined_minimum_size().x)
	return ceilf(widest)

func _get_minimum_size() -> Vector2:
	var side: float = maxf(left.get_combined_minimum_size().x, right.get_combined_minimum_size().x)
	var middle: float = centre.get_combined_minimum_size().x
	if bool(chosen["stacked"]):
		var column: float = left.get_combined_minimum_size().y + GAP + right.get_combined_minimum_size().y
		return Vector2(side + GAP + middle, maxf(column, centre.get_combined_minimum_size().y))
	var tallest: float = maxf(centre.get_combined_minimum_size().y,
		maxf(left.get_combined_minimum_size().y, right.get_combined_minimum_size().y))
	return Vector2(2.0 * side + 2.0 * GAP + middle, tallest)

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var middle: float = centre.get_combined_minimum_size().x
	if bool(chosen["stacked"]):
		var side: float = maxf(size.x - GAP - middle, 0.0)
		var upper: float = left.get_combined_minimum_size().y
		fit_child_in_rect(left, Rect2(0.0, 0.0, side, upper))
		fit_child_in_rect(right, Rect2(0.0, upper + GAP, side, right.get_combined_minimum_size().y))
		fit_child_in_rect(centre, Rect2(side + GAP, 0.0, middle, size.y))
		return
	var side_now: float = floorf(maxf(size.x - middle - 2.0 * GAP, 0.0) * 0.5)
	fit_child_in_rect(left, Rect2(0.0, 0.0, side_now, size.y))
	fit_child_in_rect(centre, Rect2(side_now + GAP, 0.0, middle, size.y))
	fit_child_in_rect(right, Rect2(side_now + middle + 2.0 * GAP, 0.0, side_now, size.y))
