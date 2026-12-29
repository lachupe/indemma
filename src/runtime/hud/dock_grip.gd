class_name DockGrip
extends Control


signal dragged(y: float)
signal resized_to(point: Vector2)
signal drag_started(point: Vector2)
signal drag_ended
signal double_clicked

const REACH: float = 4.0

const LINE_COLOUR := Color(0.90, 0.82, 0.58, 0.55)
const NOTCH_HOVER := Color(0.90, 0.82, 0.58, 0.75)

var dragging: bool = false
var axes: Vector2 = Vector2(0, 1)
var hovered: bool = false
var corner_marker: bool = false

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

func lit() -> bool:
	return hovered or dragging

func _draw() -> void:
	if corner_marker:
		var origin := Vector2(2.5, size.y - 2.5)
		var tone: Color = HudStyle.ink(self, &"title" if lit() else &"accent")
		var ink: Color = Color(tone.r, tone.g, tone.b, 0.95 if lit() else 0.45)
		for step: float in [4.0, 7.5, 11.0]:
			draw_line(origin + Vector2(0.0, -step), origin + Vector2(step, 0.0), ink, 1.15, true)
		return
	if not lit():
		return
	if axes.x != 0 and axes.y != 0:
		var corner: Vector2 = size * 0.5
		var inward := Vector2(-1.0, -signf(axes.y))
		for step: float in [3.0, 6.0, 9.0]:
			draw_line(corner + Vector2(inward.x * step, 0.0), corner + Vector2(0.0, inward.y * step), NOTCH_HOVER, 1.0, true)
		return
	if axes.x != 0:
		draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), LINE_COLOUR, 2.0)
	else:
		draw_line(Vector2(0.0, size.y * 0.5), Vector2(size.x, size.y * 0.5), LINE_COLOUR, 2.0)

func configure(direction: Vector2) -> void:
	axes = direction
	mouse_default_cursor_shape = (Control.CURSOR_FDIAGSIZE if axes.x * axes.y > 0 else Control.CURSOR_BDIAGSIZE) if axes.x != 0 and axes.y != 0 else \
		Control.CURSOR_HSIZE if axes.x != 0 else Control.CURSOR_VSIZE

func offer_auto(take_auto: Callable) -> void:
	tooltip_text = "Drag to resize this window; double-click to let it resize itself"
	double_clicked.connect(take_auto)

static func place_edges(handles: Array[DockGrip], rect: Rect2, bottom_up: bool, shown: bool) -> void:
	for handle: DockGrip in handles:
		handle.visible = shown
		var edge_y: float = rect.position.y if bottom_up else rect.end.y
		if handle.axes.y == 0:
			handle.position = Vector2(rect.end.x - REACH, rect.position.y + REACH)
			handle.size = Vector2(REACH * 2, maxf(rect.size.y - REACH * 2, 0))
		elif handle.axes.x == 0:
			handle.cover(rect.position.x, edge_y, rect.size.x)
		else:
			handle.position = Vector2(rect.end.x - 8, edge_y - 8)
			handle.size = Vector2(16, 16)

func cover(left: float, border: float, width: float) -> void:
	position = Vector2(left, border - REACH)
	size = Vector2(width, REACH * 2.0)

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		var was_dragging: bool = dragging
		dragging = button.pressed and not button.double_click
		queue_redraw()
		if dragging:
			drag_started.emit(get_global_transform() * button.position)
		elif button.pressed:
			double_clicked.emit()
		elif was_dragging:
			drag_ended.emit()
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and dragging:
		var point: Vector2 = get_global_transform() * motion.position
		dragged.emit(point.y)
		resized_to.emit(point)
		accept_event()
