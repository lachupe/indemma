class_name WindowPlace
extends Node


const LIFT: StringName = &"hud_popup_lift"

const SIZE_CLASS: StringName = &"hud_window_class"
const MAY_FOLD: StringName = &"hud_window_may_fold"
const PREFERRED_HEIGHT: StringName = &"hud_window_preferred_height"
const CLASSES: Dictionary[StringName, Dictionary] = {
	&"compact": {"least": 320.0, "preferred": 440.0, "most": 520.0, "tall": 0.78, "least_tall": 240.0},
	&"list": {"least": 480.0, "preferred": 880.0, "most": 1040.0, "tall": 0.92, "least_tall": 360.0},
	&"workspace": {"least": 720.0, "preferred": 1160.0, "most": 1360.0, "tall": 0.94, "least_tall": 440.0},
}
const LEAST_ROWS: int = 6
const OPENED: StringName = &"hud_window_opened"
const CASCADE_STEP := Vector2(32.0, 40.0)

const BOTTOM_BAND: StringName = &"hud_bottom_band"
const TOP_BAND: StringName = &"hud_top_band"
const FILL: StringName = &"hud_window_fill"
const FULL_HEIGHT: StringName = &"hud_window_full_height"
const WIDE: StringName = &"hud_window_wide"
const CORNER: StringName = &"hud_window_corner"
const CORNER_LEAST := Vector2(320.0, 180.0)
const BASE_MIN_SIZE: StringName = &"hud_popup_base_min_size"
const BASE_LABEL_MIN_X: StringName = &"hud_popup_base_label_min_x"
const BASE_WRAP_CONTROLS: StringName = &"hud_popup_base_wrap_controls"

var hud: Hud
var taken: Array[Control] = []

func _init(board: Hud) -> void:
	name = "WindowPlace"
	hud = board

func take(panel: Control, blocking: bool) -> void:
	assert(panel.is_in_group(HudStyle.WINDOW_GROUP),
		"Hud.add_popup(%s): a window takes its ground from HudStyle.window_ground() (FEAT.232)" % panel.name)
	var host := Control.new()
	host.name = panel.name + "Host"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_STOP if blocking else Control.MOUSE_FILTER_IGNORE
	if blocking:
		var shade := ColorRect.new()
		shade.color = HudStyle.ground(null, &"surface_corner", 0.25)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		host.add_child(shade)
	host.add_child(panel)
	host.visible = panel.visible
	panel.visibility_changed.connect(func() -> void:
		host.visible = panel.visible
		if panel.visible:
			panel.set_meta(OPENED, DialogStack.next())
			DialogStack.front(panel)
			place(panel))
	var placing := LayoutOnce.new(func() -> void:
		if is_instance_valid(panel) and panel.visible:
			place(panel), "window %s" % panel.name)
	panel.set_meta(&"layout_once", placing)
	panel.minimum_size_changed.connect(placing.request)
	for found: Node in panel.find_children("*", "ScrollContainer", true, false):
		var body := found as ScrollContainer
		if body.is_in_group(HudStyle.SCROLL_BODY_GROUP) and body.get_child_count() > 0:
			(body.get_child(0) as Control).minimum_size_changed.connect(placing.request)
	taken.append(panel)
	hud.popup_layer.add_child(host)
	if panel.visible:
		panel.set_meta(OPENED, DialogStack.next())
		DialogStack.front(panel)
		place(panel)

static func ask_again(panel: Control) -> void:
	if panel.has_meta(&"layout_once"):
		(panel.get_meta(&"layout_once") as LayoutOnce).request()

static func fit(panel: Control, size_class: StringName, may_fold: bool = false, preferred_height: float = 0.0) -> void:
	assert(CLASSES.has(size_class), "WindowPlace.fit(%s): no size class %s" % [panel.name, size_class])
	panel.set_meta(SIZE_CLASS, size_class)
	if may_fold:
		panel.set_meta(MAY_FOLD, true)
	else:
		panel.remove_meta(MAY_FOLD)
	if preferred_height > 0.0:
		panel.set_meta(PREFERRED_HEIGHT, preferred_height)
	else:
		panel.remove_meta(PREFERRED_HEIGHT)
	apply_class(panel, Vector2.ZERO)

static func set_preferred_height(panel: Control, height: float) -> void:
	if height > 0.0:
		panel.set_meta(PREFERRED_HEIGHT, height)
	else:
		panel.remove_meta(PREFERRED_HEIGHT)

static func class_min_height(size_class: StringName) -> float:
	var row: Dictionary = CLASSES.get(size_class, CLASSES[&"list"])
	return TypedRead.num(row, "least_tall", 240.0)

static func class_size(size_class: StringName, available: Vector2, preferred_height: float = 0.0, may_fold: bool = false) -> Vector2:
	var row: Dictionary = CLASSES.get(size_class, CLASSES[&"list"])
	var preferred_w: float = TypedRead.num(row, "preferred", 880.0)
	var least_w: float = TypedRead.num(CLASSES[&"compact"], "least", 320.0) if may_fold else TypedRead.num(row, "least", 480.0)
	var width: float = preferred_w if available.x <= 0.0 else clampf(preferred_w, minf(least_w, available.x), available.x)
	var least_h: float = TypedRead.num(row, "least_tall", 240.0)
	var tall_share: float = TypedRead.num(row, "tall", 0.92)
	var want_h: float = preferred_height if preferred_height > 0.0 else least_h
	var max_h: float = available.y * tall_share if available.y > 0.0 else want_h
	var height: float = want_h if available.y <= 0.0 else clampf(want_h, minf(least_h, available.y), maxf(minf(least_h, available.y), max_h))
	return Vector2(roundf(width), roundf(minf(height, available.y) if available.y > 0.0 else height))

static func apply_class(panel: Control, room_size: Vector2) -> void:
	if not panel.has_meta(SIZE_CLASS):
		return
	var size_class: Dictionary = CLASSES[StringName(panel.get_meta(SIZE_CLASS))]
	var preferred: float = TypedRead.num(size_class, "preferred", 880.0)
	var least: float = TypedRead.num(CLASSES[&"compact"], "least", 320.0) if panel.has_meta(MAY_FOLD) else TypedRead.num(size_class, "least", 480.0)
	var width: float = preferred if room_size.x <= 0.0 else clampf(room_size.x, minf(least, room_size.x), preferred)
	panel.custom_minimum_size.x = roundf(width)

static func class_width(size_class: StringName, room_size: Vector2) -> float:
	var row: Dictionary = CLASSES.get(size_class, CLASSES[&"list"])
	var preferred: float = float(row["preferred"])
	return roundf(preferred if room_size.x <= 0.0 else clampf(room_size.x, float(row["least"]), preferred))

static func bottom_band() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	return float(tree.root.get_meta(BOTTOM_BAND, 0.0)) if tree != null else 0.0

static func set_bottom_band(height: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.set_meta(BOTTOM_BAND, maxf(height, 0.0))

static func top_band() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	return float(tree.root.get_meta(TOP_BAND, 0.0)) if tree != null else 0.0

static func set_top_band(edge: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.set_meta(TOP_BAND, maxf(edge, 0.0))

static func lift(panel: Control, by: float) -> void:
	panel.set_meta(LIFT, by)

static func window_rect(region: Rect2, wanted: Vector2, lift_by: float = 0.0) -> Rect2:
	var corner: Vector2 = region.position + (region.size - wanted) * 0.5 - Vector2(0.0, lift_by)
	corner.x = maxf(corner.x, region.position.x)
	corner.y = maxf(corner.y, region.position.y)
	return Rect2(corner.round(), wanted)

static func beside_rect(panel: Rect2, screen: Vector2, wanted: Vector2, gap: float, least: Vector2 = Vector2.ZERO) -> Rect2:
	var size: Vector2 = wanted.min(screen).max(least)
	if not panel.has_area():
		var free := Vector2(clampf(gap, 0.0, maxf(screen.x - size.x, 0.0)), clampf(gap, 0.0, maxf(screen.y - size.y, 0.0)))
		return Rect2(free.round(), size)
	var right_room: float = screen.x - panel.end.x - gap * 2.0
	var left_room: float = panel.position.x - gap * 2.0
	var at := Vector2.ZERO
	if size.x <= right_room or right_room >= left_room:
		size.x = maxf(minf(size.x, right_room), least.x)
		at.x = panel.end.x + gap
	else:
		size.x = maxf(minf(size.x, left_room), least.x)
		at.x = panel.position.x - gap - size.x
	at.y = clampf(panel.position.y, 0.0, maxf(screen.y - size.y, 0.0))
	return Rect2(at.round(), size)

static func popup(window: Window, wanted: Vector2i = Vector2i.ZERO, kept_as: String = "") -> void:
	for part: Node in window.get_children():
		if part is Control:
			HudStyle.window_type(part as Control)
	if window is AcceptDialog:
		HudStyle.set_role((window as AcceptDialog).get_ok_button(), &"primary")
	if not window.has_meta(BASE_MIN_SIZE):
		window.set_meta(BASE_MIN_SIZE, window.min_size)
	if not window.has_meta(BASE_WRAP_CONTROLS):
		window.set_meta(BASE_WRAP_CONTROLS, window.wrap_controls)
	var board: Hud = hud_of(window)
	window.popup(_sized_rect(window, wanted, kept_as, board))
	var placed_rect: Rect2i = _sized_rect(window, wanted, kept_as, board)
	window.position = placed_rect.position
	window.size = placed_rect.size
	if window.is_embedded():
		WindowFrame.watch_dialog(window, board, kept_as, placed_rect.position)
		if board != null:
			WindowFrame.hold_dialog(window, board)

static func _sized_rect(window: Window, wanted: Vector2i, kept_as: String, board: Hud) -> Rect2i:
	var base_min: Vector2i = window.get_meta(BASE_MIN_SIZE)
	window.min_size = base_min
	window.max_size = Vector2i.ZERO
	window.wrap_controls = bool(window.get_meta(BASE_WRAP_CONTROLS))
	_restore_autowrap_width(window)
	var viewport_area: Rect2 = window.get_parent().get_viewport().get_visible_rect()
	var initial_area: Rect2 = board.windows.region(Vector2(wanted)) if board != null else viewport_area
	var max_w: int = int(floorf(initial_area.size.x))
	var explicit_both: bool = wanted.x > 0 and wanted.y > 0
	if explicit_both:
		window.wrap_controls = false
	if wanted.x > 0:
		var target_w: int = mini(wanted.x, max_w) if max_w > 0 else wanted.x
		if window.wrap_controls:
			window.min_size.x = mini(maxi(base_min.x, target_w), max_w) if max_w > 0 else maxi(base_min.x, target_w)
		window.size.x = target_w
		_fit_autowrap_width(window, target_w)
		if window.wrap_controls:
			window.reset_size()
	var size := Vector2(wanted.max(window.min_size).max(Vector2i(_laid_out_minimum(window).ceil())))
	var area: Rect2 = board.windows.region(size) if board != null else viewport_area
	if wanted.x > 0 and area.size.y > 0.0 and size.y > area.size.y and int(floorf(area.size.x)) > int(ceilf(size.x)):
		var wide_w: int = int(floorf(area.size.x))
		if window.wrap_controls:
			window.min_size.x = maxi(window.min_size.x, wide_w)
		window.size.x = wide_w
		_fit_autowrap_width(window, wide_w)
		if window.wrap_controls:
			window.reset_size()
		size = Vector2(wanted.max(window.min_size).max(Vector2i(_laid_out_minimum(window).ceil())))
		area = board.windows.region(size) if board != null else viewport_area
	if area.size.x > 0.0:
		size.x = minf(size.x, area.size.x)
		window.min_size.x = mini(window.min_size.x, int(floorf(area.size.x)))
	if area.size.y > 0.0:
		size.y = minf(size.y, area.size.y)
		window.min_size.y = mini(window.min_size.y, int(floorf(area.size.y)))
	if area.size.x > 0.0 and area.size.y > 0.0:
		window.max_size = Vector2i(maxi(int(floorf(area.size.x)), 1), maxi(int(floorf(area.size.y)), 1))
	var placed: Rect2 = window_rect(area, size)
	if window.is_embedded():
		placed = WindowFrame.dialog_rect(board, kept_as, placed, viewport_area)
	else:
		placed = window.get_parent().get_viewport().get_screen_transform() * placed
	return Rect2i(placed)

static func _laid_out_minimum(window: Window) -> Vector2:
	_lay_out(window)
	return window.get_contents_minimum_size()

static func _lay_out(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Window:
			continue
		if child is Control:
			(child as Control).update_minimum_size()
		if child is Container:
			(child as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		_lay_out(child)

static func _fit_autowrap_width(window: Window, target_w: int) -> void:
	if not window is AcceptDialog:
		return
	var dialog := window as AcceptDialog
	var label: Label = dialog.get_label()
	if not dialog.dialog_autowrap or label == null:
		return
	if not dialog.has_meta(BASE_LABEL_MIN_X):
		dialog.set_meta(BASE_LABEL_MIN_X, label.custom_minimum_size.x)
	var panel_style: StyleBox = dialog.get_theme_stylebox(&"panel", &"AcceptDialog")
	var pad: int = int(ceilf(panel_style.get_minimum_size().x)) if panel_style != null else 16
	var inner_w: float = float(maxi(target_w - pad, 1))
	label.custom_minimum_size.x = inner_w
	label.reset_size()
	label.get_line_count()
	label.update_minimum_size()

static func _restore_autowrap_width(window: Window) -> void:
	if not window is AcceptDialog or not window.has_meta(BASE_LABEL_MIN_X):
		return
	var label: Label = (window as AcceptDialog).get_label()
	if label != null:
		label.custom_minimum_size.x = float(window.get_meta(BASE_LABEL_MIN_X))
		label.reset_size()
		label.get_line_count()
		label.update_minimum_size()

static func menu_at(menu: PopupMenu, point: Vector2) -> void:
	menu.reset_size()
	var wanted := Vector2(menu.get_contents_minimum_size()).max(Vector2(menu.size))
	var host: Node = menu.get_parent()
	while host is Popup:
		host = host.get_parent()
	var area: Rect2 = host.get_viewport().get_visible_rect() if host != null else Rect2(Vector2.ZERO, wanted)
	var placed: Vector2 = flipped(point, wanted, area)
	if not menu.is_embedded() and host != null:
		placed = host.get_viewport().get_screen_transform() * placed
	menu.popup(Rect2i(Vector2i(placed), Vector2i.ZERO))

static func flipped(point: Vector2, wanted: Vector2, area: Rect2) -> Vector2:
	var at: Vector2 = point
	if at.x + wanted.x > area.end.x and point.x - wanted.x >= area.position.x:
		at.x = point.x - wanted.x
	if at.y + wanted.y > area.end.y and point.y - wanted.y >= area.position.y:
		at.y = point.y - wanted.y
	return at.clamp(area.position, (area.end - wanted).max(area.position))

static func hud_of(node: Node) -> Hud:
	var up: Node = node.get_parent()
	while up != null and not up is Hud:
		up = up.get_parent()
	return up as Hud

func place(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	if WindowFrame.kept(panel):
		place_kept(panel)
	elif panel.has_meta(FILL):
		fill(panel)
	elif panel.has_meta(FULL_HEIGHT):
		fill_height(panel)
	elif panel.has_meta(WIDE):
		place_wide(panel)
	elif panel.has_meta(CORNER):
		place_in_corner(panel)
	else:
		place_default(panel)
	WindowFrame.adopt(panel, place.bind(panel))

func place_kept(panel: Control) -> void:
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var rect: Rect2 = WindowFrame.rect_of(panel)
	if panel.has_method(&"fit_room"):
		panel.call(&"fit_room", rect.size)
	if panel.has_meta(SIZE_CLASS):
		apply_class(panel, Vector2(1.0, rect.size.y))
	fit_content(panel, rect.size.y)
	WindowFrame.settle(panel, place.bind(panel))

func place_default(panel: Control) -> void:
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var wanted := Vector2.ZERO
	var area := Rect2()
	var over: bool = false
	for over_roster: bool in [false, true]:
		over = over_roster
		wanted = fit_to(panel, room(over))
		area = region(wanted, over)
		if fits(wanted, area):
			break
		if not hud.roster_across():
			break
	if not fits(wanted, area):
		wanted = fit_to(panel, room(over))
		area = region(wanted, over)
	if over:
		area = low_in(area, wanted)
	var placed: Rect2 = window_rect(area, wanted, float(panel.get_meta(LIFT, 0.0)))
	placed = cascaded(hud.above_floor(placed), opened_before(panel), area.end)
	panel.position = placed.position
	panel.size = placed.size

func opened_before(panel: Control) -> Array[Rect2]:
	var found: Array[Control] = []
	for other: Control in taken:
		if is_instance_valid(other) and other != panel and other.visible and int(other.get_meta(OPENED, 0)) < int(panel.get_meta(OPENED, 0)):
			found.append(other)
	found.sort_custom(func(one: Control, two: Control) -> bool: return int(one.get_meta(OPENED, 0)) < int(two.get_meta(OPENED, 0)))
	var rects: Array[Rect2] = []
	for other: Control in found:
		rects.append(other.get_rect())
	return rects

static func cascaded(placed: Rect2, older: Array[Rect2], limit: Vector2) -> Rect2:
	var out: Rect2 = placed
	for under: Rect2 in older:
		var same_left: bool = absf(out.position.x - under.position.x) < CASCADE_STEP.x
		if same_left and out.position.y < under.position.y + CASCADE_STEP.y and out.end.y > under.position.y:
			out.position = under.position + CASCADE_STEP
	if out.position == placed.position:
		return placed
	out.position = out.position.min(limit - out.size).floor().max(placed.position)
	return out

static func set_fill(panel: Control) -> void:
	panel.set_meta(FILL, true)

static func set_full_height(panel: Control, margin: float = Hud.MARGIN) -> void:
	panel.set_meta(FULL_HEIGHT, maxf(margin, 0.0))

static func set_wide(panel: Control) -> void:
	panel.set_meta(WIDE, true)

func place_wide(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var area: Rect2 = hud.settings_region()
	apply_class(panel, area.size)
	var most_w: float = float(CLASSES[&"workspace"]["most"])
	var width: float = minf(area.size.x, most_w)
	var target_h: float = minf(area.size.y, area.size.y * 0.90)
	var fitted: Vector2 = fit_content(panel, target_h)
	width = minf(maxf(width, fitted.x), area.size.x)
	target_h = minf(maxf(target_h, fitted.y), area.size.y)
	var placed: Rect2 = window_rect(area, Vector2(width, target_h).floor())
	panel.position = placed.position
	panel.size = placed.size

static func set_corner(panel: Control) -> void:
	panel.set_meta(CORNER, true)

func place_in_corner(panel: Control) -> void:
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var area: Rect2 = hud.corner_region(CORNER_LEAST)
	apply_class(panel, area.size)
	var height: float = clampf(fit_content(panel, area.size.y).y, CORNER_LEAST.y, area.size.y)
	panel.size = Vector2(area.size.x, height).round()
	panel.position = (area.end - panel.size).round()

func fill_height(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var margin: float = minf(float(panel.get_meta(FULL_HEIGHT, Hud.MARGIN)), hud.screen.y * 0.25)
	var area: Rect2 = full_height_area(hud.window_area(), margin)
	if panel.has_method(&"fit_room"):
		panel.call(&"fit_room", area.size)
	apply_class(panel, area.size)
	var wanted: Vector2 = fit_content(panel, area.size.y)
	if not fits(wanted, area) and hud.roster_across():
		var over_area: Rect2 = full_height_area(hud.window_area(Vector2.ZERO, true), margin)
		if panel.has_method(&"fit_room"):
			panel.call(&"fit_room", over_area.size)
		apply_class(panel, over_area.size)
		wanted = fit_content(panel, over_area.size.y)
		area = low_in(over_area, wanted)
	var placed: Rect2 = hud.above_floor(window_rect(area, Vector2(wanted.x, maxf(wanted.y, area.size.y))))
	panel.position = placed.position
	panel.size = placed.size

func full_height_area(base: Rect2, margin: float) -> Rect2:
	var top: float = maxf(base.position.y, margin)
	var bottom: float = minf(base.end.y, hud.screen.y - margin)
	if bottom <= top:
		return base
	return Rect2(base.position.x, top, base.size.x, bottom - top)

static func place_in(region: Rect2, wanted: Vector2) -> Rect2:
	var extent := Vector2(maxf(wanted.x, region.size.x), maxf(wanted.y, region.size.y))
	var corner: Vector2 = region.position + (region.size - extent) * 0.5
	corner.x = maxf(corner.x, region.position.x)
	corner.y = maxf(corner.y, region.position.y)
	return Rect2(corner, extent)

func fill(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var area: Rect2 = hud.window_area()
	if panel.has_method(&"fit_room"):
		panel.call(&"fit_room", area.size)
	var wanted: Vector2 = fit_content(panel, area.size.y)
	if not fits(wanted, area) and hud.roster_across():
		var over_area: Rect2 = hud.window_area(Vector2.ZERO, true)
		if panel.has_method(&"fit_room"):
			panel.call(&"fit_room", over_area.size)
		wanted = fit_content(panel, over_area.size.y)
		area = low_in(over_area, wanted)
	var placed: Rect2 = cascaded(hud.above_floor(place_in(area, wanted)), opened_before(panel), area.end)
	panel.position = placed.position
	panel.size = placed.size

func region(wanted: Vector2, over_roster: bool = false) -> Rect2:
	var area: Rect2 = hud.dialog_region(wanted, over_roster)
	if area.size.x >= wanted.x and area.size.y >= wanted.y:
		return area
	return hud.window_area(wanted, over_roster)

static func low_in(area: Rect2, wanted: Vector2) -> Rect2:
	var top: float = maxf(area.position.y, area.end.y - wanted.y)
	return Rect2(area.position.x, top, area.size.x, area.end.y - top)

static func fit_content(panel: Control, tall: float) -> Vector2:
	var bodies: Array[Control] = []
	for found: Node in panel.find_children("*", "Control", true, false):
		if not found.is_in_group(HudStyle.SCROLL_BODY_GROUP) or not shown_within(found as Control, panel):
			continue
		if found.has_meta(HudStyle.BODY_FULL) or (found is ScrollContainer and found.get_child_count() > 0):
			bodies.append(found as Control)
	for body: Control in bodies:
		body.custom_minimum_size.y = float(body.get_meta(HudStyle.BODY_FULL)) if body.has_meta(HudStyle.BODY_FULL) \
			else (body.get_child(0) as Control).get_combined_minimum_size().y
	var wanted: Vector2 = panel.get_combined_minimum_size()
	if bodies.is_empty() or wanted.y <= tall:
		return wanted
	for body: Control in bodies:
		body.custom_minimum_size.y = maxf(0.0, body.custom_minimum_size.y - ceilf(wanted.y - tall))
	var minimum: Vector2 = panel.get_combined_minimum_size()
	return Vector2(minimum.x, maxf(minimum.y, tall))

static func shown_within(node: Control, panel: Control) -> bool:
	var up: Node = node
	while up != null and up != panel:
		if up is CanvasItem and not (up as CanvasItem).visible:
			return false
		up = up.get_parent()
	return true

func room(over_roster: bool = false) -> Vector2:
	return region(hud.screen, over_roster).size

func fit_to(panel: Control, room_now: Vector2) -> Vector2:
	if panel.has_method(&"fit_room"):
		panel.call(&"fit_room", room_now)
	apply_class(panel, room_now)
	var tall: float = room_now.y
	if panel.has_meta(SIZE_CLASS):
		tall *= float(CLASSES[StringName(panel.get_meta(SIZE_CLASS))]["tall"])
	return fit_content(panel, tall)

static func fits(wanted: Vector2, area: Rect2) -> bool:
	return wanted.x <= area.size.x + 0.5 and wanted.y <= area.size.y + 0.5

func place_all() -> void:
	for panel: Control in taken:
		if is_instance_valid(panel) and panel.visible:
			place(panel)
