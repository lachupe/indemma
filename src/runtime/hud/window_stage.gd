class_name WindowStage
extends Container

# A window around one figure (FIX.918; the user, 2026-12-05: "The profile ediotr window still does not take available
# space on the screen and packs stuff in a strange way ... There is space left and right of the figure. Figure selector
# up or below fogure the rest in sections left and right"; the layout from the Fable review of 2026-12-05): three
# zones by meaning, `left` and `right` equally wide, `centre` holding `figure` with its own controls under it (the
# selector, the poses), as wide as the figure. The figure scales with the room the window has, keeping `aspect`
# (width / height), between its least and most; the sides take what is left, between side_least and side_most. Where
# the sides at their least and the figure at its least do not fit side by side, `right` goes under `left` (stacked).
#
# WindowPlace.fit_to() tells it the room (fit()), as it tells WindowColumns theirs; the window's size class is
# &"stage" (WindowPlace.CLASSES). sizes() holds the arithmetic alone, for a test to call without a scene. The figure's
# controls in `centre` are made as wide as the figure, under it. tests/window_room_rule.gd holds the rule.
#
#   var stage := WindowStage.new()
#   stage.figure = preview          # stage.centre.add_child(preview) first, then its controls
#   stage.left.add_child(identity); stage.right.add_child(options)

## The figure's width over its height.
const ASPECT: float = 8.0 / 11.0
## The figure's least and most height, its least width, and the sides' least and most width.
const FIGURE_LEAST_TALL: float = 275.0
const FIGURE_MOST_TALL: float = 660.0
const FIGURE_LEAST_WIDE: float = 200.0
const SIDE_LEAST: float = 300.0
const SIDE_MOST: float = 420.0
## Between the zones, and between the figure and its controls.
const GAP: float = float(HudStyle.GAP_COLUMN)

var left := VBoxContainer.new()
var centre := VBoxContainer.new()
var right := VBoxContainer.new()
## The figure in `centre` (its first child): fit() gives it its size.
var figure: Control
## The sizes fit() chose (sizes()'s answer): {figure: Vector2, side: float, stacked: bool}.
var chosen: Dictionary = {"figure": Vector2(320.0, 440.0), "side": SIDE_LEAST, "stacked": false}

func _init() -> void:
	name = "Stage"
	for zone: VBoxContainer in [left, centre, right]:
		zone.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
		add_child(zone)
	left.name = "Left"
	centre.name = "Centre"
	right.name = "Right"
	centre.add_theme_constant_override("separation", HudStyle.GAP)

## The sizes for a stage given `room` (the room its zones have, the window's own head, foot and margins taken off) when
## the figure's controls under it take `below` in height: the figure (width, height), the sides' width, and whether
## the right zone stands under the left. Pure: no scene.
static func sizes(room: Vector2, below: float) -> Dictionary:
	var tall: float = clampf(room.y - below - GAP, FIGURE_LEAST_TALL, FIGURE_MOST_TALL)
	var wide: float = roundf(tall * ASPECT)
	var free: float = room.x - 2.0 * GAP
	var side: float = clampf(floorf((free - wide) * 0.5), SIDE_LEAST, SIDE_MOST)
	var stacked: bool = false
	if (free - wide) * 0.5 < SIDE_LEAST:
		# The sides at their least: the figure gives way, down to its least width; under that, right goes under left.
		wide = maxf(free - 2.0 * SIDE_LEAST, FIGURE_LEAST_WIDE)
		side = SIDE_LEAST
		if free - 2.0 * SIDE_LEAST < FIGURE_LEAST_WIDE:
			# Under that the right zone goes under the left, the figure at its least (it never grows as the room shrinks).
			stacked = true
			wide = FIGURE_LEAST_WIDE
		wide = roundf(wide)
		tall = roundf(wide / ASPECT)
	return {"figure": Vector2(wide, tall), "side": side, "stacked": stacked}

## Lays the stage out for `room` (WindowPlace.fit_to()): the figure's size and the sides' width.
func fit(room: Vector2) -> void:
	var below: float = 0.0
	for child: Node in centre.get_children():
		var control := child as Control
		if control != null and control != figure and control.visible:
			below += control.get_combined_minimum_size().y + GAP
	chosen = sizes(room, below)
	var shown: Vector2 = chosen["figure"]
	if figure != null:
		figure.custom_minimum_size = shown
		figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for child: Node in centre.get_children():
		var control := child as Control
		if control != null and control != figure:
			# The figure's controls stand under it, as wide as it.
			control.custom_minimum_size.x = shown.x
			control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for zone: Control in [left, right]:
		zone.custom_minimum_size.x = float(chosen["side"])
	update_minimum_size()
	queue_sort()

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
	# Both sides alike, so that the figure stands in the window's middle.
	var side_now: float = floorf(maxf(size.x - middle - 2.0 * GAP, 0.0) * 0.5)
	fit_child_in_rect(left, Rect2(0.0, 0.0, side_now, size.y))
	fit_child_in_rect(centre, Rect2(side_now + GAP, 0.0, middle, size.y))
	fit_child_in_rect(right, Rect2(side_now + middle + 2.0 * GAP, 0.0, side_now, size.y))
