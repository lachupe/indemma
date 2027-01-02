class_name WindowFrame
extends RefCounted


const KEPT: StringName = &"hud_window_rects"
const REPLACE: StringName = &"hud_window_replace"
const GRIPS: StringName = &"hud_window_grips"
const MOVING: StringName = &"hud_window_moving"
const DIALOG_AT: StringName = &"hud_dialog_placed_at"
const DIALOG_WATCHED: StringName = &"hud_dialog_watched"
const DIALOG_HELD: StringName = &"hud_dialog_held"
const ABOVE_BARS: StringName = &"hud_window_above_bars"
const LEAST := Vector2(240.0, 140.0)
const GRIP_CORNER: float = 16.0

static func settle(panel: Control, replace: Callable) -> void:
	adopt(panel, replace)
	if not kept(panel):
		return
	var rect: Rect2 = rect_of(panel)
	var bounds: Rect2 = bounds_of(panel, rect)
	var least: Vector2 = panel.get_combined_minimum_size().max(LEAST).min(bounds.size)
	var extent: Vector2 = rect.size.max(least).min(bounds.size)
	panel.global_position = inside(panel, rect.position, extent)
	panel.size = extent

static func inside(panel: Control, corner: Vector2, extent: Vector2) -> Vector2:
	return inside_bounds(bounds_of(panel, Rect2(corner, extent)), corner, extent)

static func inside_block(panel: Control, corner: Vector2, extent: Vector2) -> Vector2:
	var board: Hud = WindowPlace.hud_of(panel)
	if board == null or board.screen == Vector2.ZERO:
		return inside(panel, corner, extent)
	var at: Vector2 = inside_bounds(Rect2(0.0, 0.0, board.window_right(), board.screen.y), corner, extent)
	at.x = maxf(at.x, ceilf(board.block_left(at.y, at.y + extent.y)))
	return at

static func inside_bounds(bounds: Rect2, corner: Vector2, extent: Vector2) -> Vector2:
	var least: Vector2 = bounds.position.ceil()
	return corner.round().clamp(least, (bounds.end - extent).floor().max(least))

static func adopt(panel: Control, replace: Callable) -> void:
	panel.set_meta(REPLACE, replace)
	if panel.has_meta(GRIPS):
		return
	var grips: Array[DockGrip] = []
	for direction: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var grip := DockGrip.new()
		grip.name = "WindowGrip%d%d" % [int(direction.x), int(direction.y)]
		grip.configure(direction)
		grip.top_level = true
		grip.tooltip_text = "Drag to resize this window; double-click the window to put it back"
		grip.resized_to.connect(func(point: Vector2) -> void: resize(panel, point, direction))
		grip.drag_ended.connect(func() -> void: remember(panel))
		panel.add_child(grip, false, Node.INTERNAL_MODE_BACK)
		grips.append(grip)
	panel.set_meta(GRIPS, grips)
	panel.gui_input.connect(func(event: InputEvent) -> void: moving(panel, event))
	panel.item_rect_changed.connect(func() -> void: place_grips(panel))
	panel.visibility_changed.connect(func() -> void:
		if not panel.visible:
			panel.remove_meta(MOVING)
		place_grips(panel))
	place_grips(panel)

static func grips_of(panel: Control) -> Array[DockGrip]:
	var found: Array[DockGrip] = []
	found.assign(panel.get_meta(GRIPS, []))
	return found

static func place_grips(panel: Control) -> void:
	var rect := Rect2(panel.global_position, panel.size)
	for grip: DockGrip in grips_of(panel):
		grip.visible = panel.visible
		if grip.axes.y == 0:
			grip.position = Vector2(rect.end.x - DockGrip.REACH, rect.position.y + DockGrip.REACH)
			grip.size = Vector2(DockGrip.REACH * 2.0, maxf(rect.size.y - DockGrip.REACH * 2.0, 0.0))
		elif grip.axes.x == 0:
			grip.cover(rect.position.x, rect.end.y, rect.size.x)
		else:
			grip.position = rect.end - Vector2(GRIP_CORNER, GRIP_CORNER) * 0.5
			grip.size = Vector2(GRIP_CORNER, GRIP_CORNER)

static func moving(panel: Control, event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed and button.double_click:
			panel.remove_meta(MOVING)
			forget(panel)
			panel.accept_event()
			return
		if button.pressed:
			panel.set_meta(MOVING, [button.global_position, panel.global_position])
			DialogStack.raise(panel)
			panel.accept_event()
		elif panel.has_meta(MOVING):
			panel.remove_meta(MOVING)
			remember(panel)
			panel.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and panel.has_meta(MOVING):
		var start: Array = panel.get_meta(MOVING)
		var corner: Vector2 = Vector2(start[1]) + motion.global_position - Vector2(start[0])
		keep(panel, Rect2(corner, panel.size))
		settle(panel, panel.get_meta(REPLACE, Callable()))
		keep(panel, Rect2(panel.global_position, panel.size))
		panel.accept_event()

static func resize(panel: Control, point: Vector2, axes: Vector2) -> void:
	var extent: Vector2 = panel.size
	var wide: float = point.x - panel.global_position.x if axes.x != 0 else extent.x
	var edge: Vector2 = point.min(bounds_of(panel, Rect2(panel.global_position, Vector2(maxf(wide, LEAST.x), extent.y))).end)
	if axes.x != 0:
		extent.x = edge.x - panel.global_position.x
	if axes.y != 0:
		extent.y = edge.y - panel.global_position.y
	keep(panel, Rect2(panel.global_position, extent.max(LEAST)))
	replace_now(panel)

static func replace_now(panel: Control) -> void:
	var replace: Variant = panel.get_meta(REPLACE, Callable())
	if replace is Callable and (replace as Callable).is_valid():
		(replace as Callable).call()
	else:
		settle(panel, Callable())

static func key_of(panel: Control) -> String:
	return String(panel.name)

static func rects(panel: Control) -> Dictionary:
	var board: Hud = WindowPlace.hud_of(panel)
	if board != null:
		return board.window_rects
	if not panel.has_meta(KEPT):
		panel.set_meta(KEPT, {})
	return panel.get_meta(KEPT)

static func kept(panel: Control) -> bool:
	return rects(panel).has(key_of(panel))

static func rect_of(panel: Control) -> Rect2:
	return rects(panel).get(key_of(panel), Rect2())

static func keep(panel: Control, rect: Rect2) -> void:
	rects(panel)[key_of(panel)] = rect

static func forget(panel: Control) -> void:
	rects(panel).erase(key_of(panel))
	replace_now(panel)
	remember(panel)

static func remember(panel: Control) -> void:
	var board: Hud = WindowPlace.hud_of(panel)
	if board != null:
		board.windows_resized.emit()

static func bounds_of(panel: Control, over: Rect2 = Rect2()) -> Rect2:
	var fallback: Rect2 = panel.get_viewport_rect() if panel.is_inside_tree() else Rect2(Vector2.ZERO, Vector2(1600, 900))
	var span: Rect2 = over if over.has_area() else Rect2(panel.global_position, panel.size)
	var wide_left: bool = panel.has_meta(WindowPlace.WIDE) or panel is SettingsWindow
	return bounds_in(WindowPlace.hud_of(panel), fallback, bool(panel.get_meta(ABOVE_BARS, false)), span.position.x, span.end.x, wide_left)

static func bounds_in(board: Hud, fallback: Rect2, above_bars: bool = false, from_x: float = -INF, to_x: float = INF, wide_left: bool = false) -> Rect2:
	if board != null and board.screen != Vector2.ZERO:
		var right: float = floorf(board.window_right())
		var left_raw: float = board.settings_region().position.x if wide_left else board.window_left()
		var left: float = minf(ceilf(left_raw), right)
		var bottom: float = board.screen.y
		if above_bars:
			bottom = clampf(board.window_floor(from_x, to_x), 0.0, board.screen.y)
		return Rect2(left, 0.0, right - left, bottom)
	return fallback

static func dialog_rect(board: Hud, key: String, placed: Rect2, fallback: Rect2) -> Rect2:
	if board == null or key.is_empty() or not board.window_rects.has(key):
		return placed
	var bounds: Rect2 = bounds_in(board, fallback)
	var kept_rect: Rect2 = board.window_rects[key]
	return Rect2(inside_bounds(bounds, kept_rect.position, placed.size), placed.size)

static func watch_dialog(window: Window, board: Hud, key: String, placed_at: Vector2i) -> void:
	if board == null or key.is_empty():
		return
	window.set_meta(DIALOG_AT, placed_at)
	if window.has_meta(DIALOG_WATCHED):
		return
	window.set_meta(DIALOG_WATCHED, true)
	window.visibility_changed.connect(board.keep_dialog.bind(window, key))

static func hold_dialog(window: Window, board: Hud) -> void:
	if window.has_meta(DIALOG_HELD):
		return
	window.set_meta(DIALOG_HELD, true)
	window.add_child(DialogHold.new(board), false, Node.INTERNAL_MODE_BACK)

static func keep_dialog_off_column(window: Window, board: Hud) -> void:
	if board.strip_reserve() <= 0.0:
		return
	var border := window.get_theme_stylebox(&"embedded_border") as StyleBoxFlat
	var frame: float = border.expand_margin_right if border != null and not window.borderless else 0.0
	var most: int = maxi(floori(board.window_right() - frame) - window.size.x, 0)
	if window.position.x > most:
		window.position.x = most

class DialogHold extends Node:
	var board: Hud

	func _init(held_by: Hud) -> void:
		board = held_by
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		var window := get_parent() as Window
		if window.visible:
			WindowFrame.keep_dialog_off_column(window, board)

static func dialog_moved(window: Window) -> bool:
	return not window.visible and window.position != Vector2i(window.get_meta(DIALOG_AT, window.position))

static func to_settings(all: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in all:
		var rect: Rect2 = all[key]
		out[key] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	return out

static func from_settings(kept_rects: Variant) -> Dictionary:
	var all: Dictionary = {}
	if not kept_rects is Dictionary:
		return all
	for key: Variant in kept_rects:
		var row: Variant = kept_rects[key]
		if row is Array and (row as Array).size() == 4:
			var values: Array = row
			all[String(key)] = Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
	return all
