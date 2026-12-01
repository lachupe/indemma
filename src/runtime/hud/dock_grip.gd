class_name DockGrip
extends Control

# A resize handle laid over a window edge or corner. Mouse capture keeps the
# drag active after the pointer leaves the moving handle.
#
# The windows have no drawn border, so a handle shows itself (FEAT.26; the user, 2026-10-13: "the window border is not
# quite visible"): under the pointer or while dragged, a thin line along its edge or a corner notch.
# FIX.149: inactive handles draw nothing; their hit areas remain available for the next resize.

## The pointer, pressed on the border, moved to `y` (in the canvas) while held, and was let go.
signal dragged(y: float)
signal resized_to(point: Vector2)
signal drag_ended

## How far the strip reaches each side of the border, in pixels.
const REACH: float = 4.0

## The line and the notch: the title's gold, clear under the pointer.
const LINE_COLOUR := Color(0.90, 0.82, 0.58, 0.55)
const NOTCH_HOVER := Color(0.90, 0.82, 0.58, 0.75)

var dragging: bool = false
var axes: Vector2 = Vector2(0, 1)
## Whether the pointer is over the handle.
var hovered: bool = false

func _init() -> void:
	name = "DockGrip"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_VSIZE
	tooltip_text = "Drag to resize this window"
	HudStyle.keep_keys_away(self)
	mouse_entered.connect(func() -> void: _hover(true))
	mouse_exited.connect(func() -> void: _hover(false))
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_hover(false)
			if dragging:
				dragging = false
				drag_ended.emit()
			queue_redraw())

func _hover(on: bool) -> void:
	hovered = on
	queue_redraw()

## Whether the handle draws its edge line now: under the pointer or while dragged.
func lit() -> bool:
	return hovered or dragging

func _draw() -> void:
	if not lit():
		return
	if axes.x != 0 and axes.y != 0:
		# The corner sits at the handle's middle; the window lies left of it, above for a bottom corner (axes.y > 0)
		# and below for a top one.
		var corner: Vector2 = size * 0.5
		var inward := Vector2(-1.0, -signf(axes.y))
		for step: float in [3.0, 6.0, 9.0]:
			draw_line(corner + Vector2(inward.x * step, 0.0), corner + Vector2(0.0, inward.y * step), NOTCH_HOVER, 1.0, true)
		return
	if axes.x != 0:
		draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), LINE_COLOUR, 2.0)
	else:
		draw_line(Vector2(0.0, size.y * 0.5), Vector2(size.x, size.y * 0.5), LINE_COLOUR, 2.0)

## Configure a horizontal edge, vertical edge, or corner handle.
func configure(direction: Vector2) -> void:
	axes = direction
	mouse_default_cursor_shape = (Control.CURSOR_FDIAGSIZE if axes.y > 0 else Control.CURSOR_BDIAGSIZE) if axes.x != 0 and axes.y != 0 else \
		Control.CURSOR_HSIZE if axes.x != 0 else Control.CURSOR_VSIZE

## Lays the strip over a border `width` long whose left end is at `left`, at height `border`.
func cover(left: float, border: float, width: float) -> void:
	position = Vector2(left, border - REACH)
	size = Vector2(width, REACH * 2.0)

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		dragging = button.pressed
		queue_redraw()
		if not dragging:
			drag_ended.emit()
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and dragging:
		# Where the pointer is on the canvas, not on this strip, which moves as it is dragged. The
		# strip keeps the pointer from the press to the release, even once it has left the strip.
		var point: Vector2 = get_global_transform() * motion.position
		dragged.emit(point.y)
		resized_to.emit(point)
		accept_event()
