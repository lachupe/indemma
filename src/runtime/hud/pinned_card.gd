class_name PinnedCard
extends CanvasLayer

signal opened

const LAYER: int = 4

var anchor: Control
var panel := PanelContainer.new()

func _init(beside: Control, named: String, content: Control) -> void:
	name = named + "Layer"
	layer = LAYER
	anchor = beside
	panel.name = named
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(panel, 10.0)
	panel.add_child(content)
	DialogStack.join(panel, panel.hide)
	panel.set_meta(DialogStack.KEEPS_LOOK, true)
	panel.minimum_size_changed.connect(place)
	add_child(panel)
	anchor.mouse_filter = Control.MOUSE_FILTER_STOP
	anchor.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	anchor.gui_input.connect(_on_anchor_input)
	anchor.visibility_changed.connect(_on_anchor_shown)
	anchor.item_rect_changed.connect(place)

func toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		opened.emit()
		place()

func place() -> void:
	if not panel.visible or not is_inside_tree():
		return
	panel.size = panel.get_combined_minimum_size()
	panel.position = spot(anchor.get_global_rect(), panel.size, anchor.get_viewport_rect().size)

static func spot(beside: Rect2, card: Vector2, screen: Vector2) -> Vector2:
	var below := Vector2(clampf(beside.end.x - card.x, 0.0, maxf(screen.x - card.x, 0.0)), beside.end.y + HudStyle.GAP_ROW)
	if below.y + card.y <= screen.y:
		return below
	return Vector2(maxf(beside.position.x - HudStyle.GAP_ROW - card.x, 0.0), maxf(screen.y - card.y, 0.0))

func _on_anchor_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		anchor.accept_event()
		toggle()

func _on_anchor_shown() -> void:
	if not anchor.is_visible_in_tree():
		panel.hide()

func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or not panel.visible or click.button_index > MOUSE_BUTTON_MIDDLE:
		return
	if not panel.get_global_rect().has_point(click.position) and not anchor.get_global_rect().has_point(click.position):
		panel.hide()
