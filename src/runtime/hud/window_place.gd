class_name WindowPlace
extends Node


const LIFT: StringName = &"hud_popup_lift"
const SHORTEST_BODY: float = 160.0

const SIZE_CLASS: StringName = &"hud_window_class"
const MAY_FOLD: StringName = &"hud_window_may_fold"
const CLASSES: Dictionary[StringName, Dictionary] = {
	&"compact": {"least": 320.0, "preferred": 400.0, "most": 480.0, "tall": 0.7},
	&"list": {"least": 480.0, "preferred": 640.0, "most": 760.0, "tall": 0.8},
	&"workspace": {"least": 720.0, "preferred": 920.0, "most": 1080.0, "tall": 0.8},
	&"stage": {"least": 920.0, "preferred": 1400.0, "most": 1400.0, "tall": 1.0},
}
const LEAST_ROWS: int = 6

const BOTTOM_BAND: StringName = &"hud_bottom_band"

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
			DialogStack.raise(panel)
			place(panel))
	var placing := LayoutOnce.new(func() -> void:
		if is_instance_valid(panel) and panel.visible:
			place(panel), "window %s" % panel.name)
	panel.set_meta(&"layout_once", placing)
	panel.minimum_size_changed.connect(placing.request)
	taken.append(panel)
	hud.popup_layer.add_child(host)
	if panel.visible:
		place(panel)

static func fit(panel: Control, size_class: StringName, may_fold: bool = false) -> void:
	assert(CLASSES.has(size_class), "WindowPlace.fit(%s): no size class %s" % [panel.name, size_class])
	panel.set_meta(SIZE_CLASS, size_class)
	if may_fold:
		panel.set_meta(MAY_FOLD, true)
	else:
		panel.remove_meta(MAY_FOLD)
	apply_class(panel, Vector2.ZERO)

static func apply_class(panel: Control, room_size: Vector2) -> void:
	if not panel.has_meta(SIZE_CLASS):
		return
	var size_class: Dictionary = CLASSES[StringName(panel.get_meta(SIZE_CLASS))]
	if StringName(panel.get_meta(SIZE_CLASS)) == &"stage":
		panel.custom_minimum_size.x = 0.0
		return
	var preferred: float = float(size_class["preferred"])
	var least: float = float(CLASSES[&"compact"]["least"]) if panel.has_meta(MAY_FOLD) else float(size_class["least"])
	var width: float = preferred if room_size.x <= 0.0 else clampf(room_size.x, least, preferred)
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

static func popup(window: Window, wanted: Vector2i = Vector2i.ZERO) -> void:
	for part: Node in window.get_children():
		if part is Control:
			HudStyle.window_type(part as Control)
	if window is AcceptDialog:
		HudStyle.set_role((window as AcceptDialog).get_ok_button(), &"primary")
	var size := Vector2(wanted.max(window.min_size).max(Vector2i(window.get_contents_minimum_size().ceil())))
	var board: Hud = hud_of(window)
	var area: Rect2 = board.windows.region(size) if board != null else window.get_parent().get_viewport().get_visible_rect()
	var placed: Rect2 = window_rect(area, size)
	if not window.is_embedded():
		placed = window.get_parent().get_viewport().get_screen_transform() * placed
	window.popup(Rect2i(placed))

static func menu_at(menu: PopupMenu, point: Vector2) -> void:
	menu.reset_size()
	var wanted := Vector2(menu.get_contents_minimum_size()).max(Vector2(menu.size))
	var area: Rect2 = menu.get_parent().get_viewport().get_visible_rect() if menu.get_parent() != null else Rect2(Vector2.ZERO, wanted)
	var placed: Vector2 = flipped(point, wanted, area)
	if not menu.is_embedded() and menu.get_parent() != null:
		placed = menu.get_parent().get_viewport().get_screen_transform() * placed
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
	placed = hud.above_floor(placed)
	panel.position = placed.position
	panel.size = placed.size

func fill(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	HudStyle.window_type(panel)
	var area: Rect2 = hud.window_area()
	spread(panel, area.size)
	fit_bodies(panel, area.size.y)
	var wanted: Vector2 = panel.get_combined_minimum_size()
	if not fits(wanted, area) and hud.roster_across():
		area = low_in(hud.window_area(Vector2.ZERO, true), wanted)
	var placed: Rect2 = hud.above_floor(SheetHost.place_in(area, wanted))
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

static func fit_bodies(panel: Control, tall: float) -> void:
	var bodies: Array[Control] = bodies_of(panel)
	if bodies.is_empty():
		return
	full_bodies(panel)
	var over: float = panel.get_combined_minimum_size().y - tall
	if over <= 0.0:
		return
	var each: float = ceilf(over / float(bodies.size()))
	for body: Control in bodies:
		body.custom_minimum_size.y = maxf(body.custom_minimum_size.y - each, SHORTEST_BODY)

static func bodies_of(panel: Control) -> Array[Control]:
	var bodies: Array[Control] = []
	for found: Node in panel.find_children("*", "Control", true, false):
		if not found.is_in_group(HudStyle.SCROLL_BODY_GROUP) or not shown_within(found as Control, panel):
			continue
		if found.has_meta(HudStyle.BODY_FULL) or (found is ScrollContainer and found.get_child_count() > 0):
			bodies.append(found as Control)
	return bodies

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
	stage(panel, Vector2(room_now.x, tall))
	spread(panel, Vector2(room_now.x, tall))
	fit_bodies(panel, tall)
	return panel.get_combined_minimum_size()

static func stage(panel: Control, room: Vector2) -> void:
	for node: Node in panel.find_children("*", "Container", true, false):
		var found := node as WindowStage
		if found == null or not shown_within(found, panel):
			continue
		var ground: StyleBox = panel.get_theme_stylebox(&"panel")
		var across: float = ground.get_minimum_size().x if ground != null else 0.0
		var down: float = panel.get_combined_minimum_size().y - found.get_combined_minimum_size().y
		var most: float = float(CLASSES[&"stage"]["most"])
		found.fit(Vector2(minf(room.x, most) - across, room.y - down))

static func spread(panel: Control, room: Vector2) -> void:
	var found: Array[WindowColumns] = []
	for node: Node in panel.find_children("*", "Container", true, false):
		if node is WindowColumns and shown_within(node as Control, panel):
			found.append(node as WindowColumns)
	if found.is_empty():
		return
	WindowColumns.spread(found, room, func() -> Vector2:
		full_bodies(panel)
		return panel.get_combined_minimum_size())

static func full_bodies(panel: Control) -> void:
	for body: Control in bodies_of(panel):
		body.custom_minimum_size.y = float(body.get_meta(HudStyle.BODY_FULL)) if body.has_meta(HudStyle.BODY_FULL) \
			else (body.get_child(0) as Control).get_combined_minimum_size().y

static func fits(wanted: Vector2, area: Rect2) -> bool:
	return wanted.x <= area.size.x + 0.5 and wanted.y <= area.size.y + 0.5

func place_all() -> void:
	for panel: Control in taken:
		if is_instance_valid(panel) and panel.visible:
			place(panel)
