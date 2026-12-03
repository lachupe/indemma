class_name WindowPlace
extends Node

# Where the HUD's windows stand (FIX.451; docs/current/ui-style.md, "Window frame"): every window Hud.add_popup() takes
# in stands in Hud.dialog_region(), clear of the room info panel (the user, 2026-10-16 and 2026-11-12: only the large
# map (M) covers it), on the window ground (HudStyle.window_ground(), asserted). One function places them all
# (window_rect() in region()), when a window shows, when its size changes and at each Hud.layout(); a window larger
# than the room beside the log stands over the log, and one larger than the free area runs right and down, never over
# the room panel. tests/window_region_smoke.gd holds the rule for every window. A child of the Hud, so that the windows'
# signals it listens on go with it.
#
# Fit before placement (FIX.739, the dialogs review of 2026-11-30): a window's wanted width is a limit, not a promise.
# Before it is measured, a window that has `fit_room(room: Vector2)` is told the most room any window has (room(): the
# free area right of the room panel, the log covered), and narrows itself to it: it sets its width within its size
# class (HudStyle.fitted_width()) and below HudStyle.NARROW_WIDTH collapses what is optional (a side pane, a column).
# tests/window_fit_smoke.gd holds every window whole on the screen at 1280x800 and 1920x1080 with the room panel at its
# standard and at its widest share.
#
# Two sizes (ADR 0194, the user 2026-11-30): a window that fits itself (fit_room()) is small, fitted to room() beside the
# room info panel, or large, fitted to the whole screen in large_region(), where it may stand over the room panel. A
# drawn button at its head's top right, left of the close "x", switches them while the room panel shows (size_button()),
# and the window keeps the choice until it closes. The default (default_large()): small while a character is in the
# game online, large offline and before a character is in.

## A window's meta: how far above its region's middle it stands (lift()).
const LIFT: StringName = &"hud_popup_lift"
## A window's meta: the player's size choice while it is open (true large, false small; none: default_large()).
const LARGE: StringName = &"hud_window_large"
## The least height a scrolling body is shortened to (fit_bodies()).
const SHORTEST_BODY: float = 160.0
## The size button's name in the window head (ADR 0194).
const SIZE_BUTTON: StringName = &"SizeButton"

## A window's meta: its size class (fit(), guide 8.2).
const SIZE_CLASS: StringName = &"hud_window_class"
## A window's meta: it folds a pane where narrow, so its least is the compact class's (fit()).
const MAY_FOLD: StringName = &"hud_window_may_fold"
## The three size classes (docs/current/ui-style.md 8.2): least, preferred and most width, and the most share of the
## room's height the window may take. A window names its class (fit()); place() fits it; the content gives the height.
const CLASSES: Dictionary[StringName, Dictionary] = {
	&"compact": {"least": 320.0, "preferred": 400.0, "most": 480.0, "tall": 0.7},
	&"list": {"least": 480.0, "preferred": 640.0, "most": 760.0, "tall": 0.8},
	&"workspace": {"least": 720.0, "preferred": 920.0, "most": 1080.0, "tall": 0.8},
}
## A list in a window shows at least this many rows (guide 8.3).
const LEAST_ROWS: int = 6

## The root window's meta: the band the loading line holds while it shows, from its top to the screen's bottom edge
## (guide 8.7), set by the loading panel (set_bottom_band()), before play and in play alike: every window region stops
## above it (Hud.window_floor()), so no window lies under the line.
const BOTTOM_BAND: StringName = &"hud_bottom_band"

var hud: Hud
## Every window taken in, in the order they came.
var taken: Array[Control] = []

func _init(board: Hud) -> void:
	name = "WindowPlace"
	hud = board

## Takes `panel` in on the HUD's popup layer, in a host as large as the screen (with a shade when `blocking`).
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
			place(panel)
		elif panel.has_meta(LARGE):
			# The choice lasts while the window is open (ADR 0194).
			panel.remove_meta(LARGE))
	if panel.has_method(&"fit_room") or panel.has_meta(SIZE_CLASS):
		add_size_button(panel)
	# Once per frame however often its minimum moves, with a lap cap (LayoutOnce, FIX.818).
	var placing := LayoutOnce.new(func() -> void:
		if is_instance_valid(panel) and panel.visible:
			place(panel), "window %s" % panel.name)
	# Kept by the panel: a signal's Callable does not keep its object alive.
	panel.set_meta(&"layout_once", placing)
	panel.minimum_size_changed.connect(placing.request)
	taken.append(panel)
	hud.popup_layer.add_child(host)
	if panel.visible:
		place(panel)

## Names `panel`'s size class (&"compact", &"list", &"workspace"; guide 8.2): its width runs between the class's least
## and most, preferred where the room allows, the content giving the height up to the class's share of the room. The one
## way a window sizes itself: no window sets custom_minimum_size.x from a constant of its own
## (tests/test_hud_style_contract.py). Called once when the window is built; place() applies it at every placing.
##
## `may_fold`: the window folds a pane where it is narrow (guide 8.5: details under the list below 720), so beside the
## room panel it may narrow below its class's least, down to the compact class's least.
static func fit(panel: Control, size_class: StringName, may_fold: bool = false) -> void:
	assert(CLASSES.has(size_class), "WindowPlace.fit(%s): no size class %s" % [panel.name, size_class])
	panel.set_meta(SIZE_CLASS, size_class)
	if may_fold:
		panel.set_meta(MAY_FOLD, true)
	else:
		panel.remove_meta(MAY_FOLD)
	apply_class(panel, Vector2.ZERO)

## Gives `panel` its class's width for `room` (Vector2.ZERO: no room known yet, the preferred width): the preferred,
## else the room, never under the least (a window narrower than its least runs off the screen's edge rather than over
## the room panel, as window_rect() rules), never over the most.
static func apply_class(panel: Control, room_size: Vector2) -> void:
	if not panel.has_meta(SIZE_CLASS):
		return
	var size_class: Dictionary = CLASSES[StringName(panel.get_meta(SIZE_CLASS))]
	var preferred: float = float(size_class["preferred"])
	var least: float = float(CLASSES[&"compact"]["least"]) if panel.has_meta(MAY_FOLD) else float(size_class["least"])
	var width: float = preferred if room_size.x <= 0.0 else clampf(room_size.x, least, preferred)
	panel.custom_minimum_size.x = roundf(width)

## The width of `size_class` for `room_size` (apply_class()'s rule), for a window that lays out its parts by it.
static func class_width(size_class: StringName, room_size: Vector2) -> float:
	var row: Dictionary = CLASSES.get(size_class, CLASSES[&"list"])
	var preferred: float = float(row["preferred"])
	return roundf(preferred if room_size.x <= 0.0 else clampf(room_size.x, float(row["least"]), preferred))

## The loading line's band (from its top to the bottom edge) while it shows, else 0 (guide 8.7).
static func bottom_band() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	return float(tree.root.get_meta(BOTTOM_BAND, 0.0)) if tree != null else 0.0

## Sets the band the loading line holds (the screen's height less the line's top; 0 when it hides). The loading panel
## alone calls it.
static func set_bottom_band(height: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.set_meta(BOTTOM_BAND, maxf(height, 0.0))

## Lifts a window `by` pixels above the middle of its region (FEAT.220: the character windows stand above the loading
## panel along the bottom). Taken at the window's next placing.
static func lift(panel: Control, by: float) -> void:
	panel.set_meta(LIFT, by)

## Where a window of `wanted` size stands in `region`: in its middle, `lift` pixels above it, never left of or above the
## region. A window larger than the region runs over its right and bottom, never over its left (the room panel).
static func window_rect(region: Rect2, wanted: Vector2, lift_by: float = 0.0) -> Rect2:
	var corner: Vector2 = region.position + (region.size - wanted) * 0.5 - Vector2(0.0, lift_by)
	corner.x = maxf(corner.x, region.position.x)
	corner.y = maxf(corner.y, region.position.y)
	return Rect2(corner.round(), wanted)

## Where a window of `wanted` size stands beside `panel` (the room info panel's global rect, empty where it is not up)
## on a `screen`, for the windows that stand beside the card rather than in region() (the room details window, the
## Zone card): at the panel's right, `gap` away, top-aligned with it; at its left where only that side has the room;
## narrowed to the room there is, never below `least`. Never over the panel (FIX.467; the user, 2026-10-16 and
## 2026-11-12): a window wider than the room runs off the screen's edge rather than back over the card.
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

## Pops a Godot Window (a dialog: the inventory's bulk and destination dialogs, the data program's question) up where
## window_rect() says, in region() of the Hud it hangs under, at `wanted` or the size its contents need, whichever is
## larger (FEAT.256): never over the room info panel, like the windows add_popup() takes in. The one way an in-game
## Window pops up; tests/test_hud_window_rules.py forbids popup_centered() in the game's folders. A Window under no Hud
## (a bare test) stands in its viewport by the same rule.
static func popup(window: Window, wanted: Vector2i = Vector2i.ZERO) -> void:
	for part: Node in window.get_children():
		if part is Control:
			HudStyle.window_type(part as Control)
	if window is AcceptDialog:
		# Its OK is the dialog's agreeable choice: the default mark (ADR 0227, amended by the user 2026-12-03).
		HudStyle.set_role((window as AcceptDialog).get_ok_button(), &"primary")
	var size := Vector2(wanted.max(window.min_size).max(Vector2i(window.get_contents_minimum_size().ceil())))
	var board: Hud = hud_of(window)
	var area: Rect2 = board.windows.region(size) if board != null else window.get_parent().get_viewport().get_visible_rect()
	var placed: Rect2 = window_rect(area, size)
	if not window.is_embedded():
		placed = window.get_parent().get_viewport().get_screen_transform() * placed
	window.popup(Rect2i(placed))

## Opens `menu` (a right-click or context menu) at `point` of the window it shows in (FEAT.437 slice 9): its corner
## at the point, flipped to the left of it or above it where it would cross the window's right or bottom edge, and
## kept inside the window. The one way a menu opens at a pointer.
static func menu_at(menu: PopupMenu, point: Vector2) -> void:
	menu.reset_size()
	var wanted := Vector2(menu.get_contents_minimum_size()).max(Vector2(menu.size))
	var area: Rect2 = menu.get_parent().get_viewport().get_visible_rect() if menu.get_parent() != null else Rect2(Vector2.ZERO, wanted)
	var placed: Vector2 = flipped(point, wanted, area)
	if not menu.is_embedded() and menu.get_parent() != null:
		placed = menu.get_parent().get_viewport().get_screen_transform() * placed
	menu.popup(Rect2i(Vector2i(placed), Vector2i.ZERO))

## Where a menu `wanted` in size opens at `point` of `area`: right of and under the point, else left of or above it,
## and inside the area.
static func flipped(point: Vector2, wanted: Vector2, area: Rect2) -> Vector2:
	var at: Vector2 = point
	if at.x + wanted.x > area.end.x and point.x - wanted.x >= area.position.x:
		at.x = point.x - wanted.x
	if at.y + wanted.y > area.end.y and point.y - wanted.y >= area.position.y:
		at.y = point.y - wanted.y
	return at.clamp(area.position, (area.end - wanted).max(area.position))

## The Hud `node` hangs under, or null.
static func hud_of(node: Node) -> Hud:
	var up: Node = node.get_parent()
	while up != null and not up is Hud:
		up = up.get_parent()
	return up as Hud

## Puts a window where window_rect() says, in region(), after it has fitted itself to room() (FIX.739).
func place(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	if hud.screen == Vector2.ZERO and hud.is_inside_tree():
		hud.layout()
	HudStyle.window_type(panel)
	var large: bool = is_large(panel)
	var button := panel.find_child(SIZE_BUTTON, true, false) as Button
	if button != null:
		# Only beside the room panel do the two sizes differ.
		button.visible = hud.room_panel_rect().has_area()
		button.tooltip_text = "Smaller: beside the room info" if large else "Larger: may cover the room info"
		button.queue_redraw()
	# The room under the minimap's foot, the whole width; where the window is then too tall for it, the narrower and
	# taller room left of the minimap (Hud.clear_of_map()), so that a window that narrows stands whole beside it.
	var rooms: Array[Vector2] = [room(large)]
	var beside: Vector2 = room_beside_map(large)
	if beside.x > 0.0 and beside != rooms[0]:
		rooms.append(beside)
	var wanted: Vector2 = fit_to(panel, rooms[0])
	var area: Rect2 = large_region(wanted) if large else region(wanted)
	if rooms.size() > 1 and not fits(wanted, area):
		var narrow: Vector2 = fit_to(panel, rooms[1])
		var narrow_area: Rect2 = large_region(narrow) if large else region(narrow)
		if fits(narrow, narrow_area):
			wanted = narrow
			area = narrow_area
		else:
			wanted = fit_to(panel, rooms[0])
	var placed: Rect2 = window_rect(area, wanted, float(panel.get_meta(LIFT, 0.0)))
	# A window taller than any room it has never runs under the loading line (Hud.window_floor()): it stands higher,
	# over the menu's row up to the screen's top edge, where that keeps it off the minimap.
	var floor_y: float = hud.window_floor() - Hud.MARGIN
	if placed.end.y > floor_y:
		var lifted := Rect2(Vector2(placed.position.x, maxf(floor_y - wanted.y, 0.0)), wanted)
		if not lifted.intersects(hud.shown_map()):
			placed = lifted
	panel.position = placed.position
	panel.size = placed.size

## Where a window of `wanted` size stands: Hud.dialog_region() where it fits there (above the log, or beside it); else
## over the log, from under the menu's row to the loading line (Hud.window_floor()), still right of the room panel (the
## log may be covered, the room panel never: the user, 2026-10-16) and clear of the minimap (Hud.clear_of_map()).
func region(wanted: Vector2) -> Rect2:
	var area: Rect2 = hud.dialog_region(wanted)
	if area.size.x >= wanted.x and area.size.y >= wanted.y:
		return area
	var left_edge: float = 0.0
	for side: Control in hud.left_side:
		if side.visible:
			left_edge = maxf(left_edge, side.get_rect().end.x)
	return Hud.sheet_region(Vector2(hud.screen.x, hud.window_floor()), hud.room_panel_rect(), left_edge, hud.window_top(), Rect2(),
		hud.shown_map(), wanted)

## Gives `panel`'s scrolling bodies (HudStyle.scroll_body()) their content's height, then shortens them, alike, by what
## the window is taller than `tall` (FEAT.431), never below SHORTEST_BODY.
func fit_bodies(panel: Control, tall: float) -> void:
	var bodies: Array[ScrollContainer] = []
	for found: Node in panel.find_children("*", "ScrollContainer", true, false):
		if found.is_in_group(HudStyle.SCROLL_BODY_GROUP) and (found as ScrollContainer).get_child_count() > 0:
			bodies.append(found as ScrollContainer)
	if bodies.is_empty():
		return
	for body: ScrollContainer in bodies:
		body.custom_minimum_size.y = (body.get_child(0) as Control).get_combined_minimum_size().y
	var over: float = panel.get_combined_minimum_size().y - tall
	if over <= 0.0:
		return
	var each: float = ceilf(over / float(bodies.size()))
	for body: ScrollContainer in bodies:
		body.custom_minimum_size.y = maxf(body.custom_minimum_size.y - each, SHORTEST_BODY)

## Where a large window of `wanted` size stands (ADR 0194): like region(), but the room info panel does not limit it
## (it may stand over it); any open left panel and the minimap still do.
func large_region(wanted: Vector2) -> Rect2:
	var left_edge: float = 0.0
	for side: Control in hud.left_side:
		if side.visible:
			left_edge = maxf(left_edge, side.get_rect().end.x)
	var top: float = hud.window_top()
	var log: Rect2 = hud.console.get_rect() if hud.console != null and hud.console.visible and hud.log_layer.visible else Rect2()
	# The loading line's band along the bottom edge is no window's (guide 8.7).
	var screen := Vector2(hud.screen.x, hud.window_floor())
	var area: Rect2 = Hud.sheet_region(screen, Rect2(), left_edge, top, log, hud.shown_map(), wanted)
	if area.size.x >= wanted.x and area.size.y >= wanted.y:
		return area
	return Hud.sheet_region(screen, Rect2(), left_edge, top, Rect2(), hud.shown_map(), wanted)

## The most room a window has (FIX.739): region() for a window as large as the screen, the free area right of the room
## panel and any open left panel, from under the menu to the bottom edge, the log covered; at the large size
## (ADR 0194) large_region()'s, the room panel's width included.
func room(large: bool = false) -> Vector2:
	return (large_region(hud.screen) if large else region(hud.screen)).size

## Fits `panel` to `room_now` (its fit_room(), its class's width, its bodies' height) and gives the size it wants.
func fit_to(panel: Control, room_now: Vector2) -> Vector2:
	if panel.has_method(&"fit_room"):
		panel.call(&"fit_room", room_now)
	apply_class(panel, room_now)
	var tall: float = room_now.y
	if panel.has_meta(SIZE_CLASS):
		tall *= float(CLASSES[StringName(panel.get_meta(SIZE_CLASS))]["tall"])
	fit_bodies(panel, tall)
	return panel.get_combined_minimum_size()

## Whether a window of `wanted` size stands whole in `area`.
static func fits(wanted: Vector2, area: Rect2) -> bool:
	return wanted.x <= area.size.x + 0.5 and wanted.y <= area.size.y + 0.5

## The room left of the minimap, from under the menu to the loading line (Hud.clear_of_map()'s first choice), or
## Vector2.ZERO where the minimap does not show.
func room_beside_map(large: bool = false) -> Vector2:
	if not hud.shown_map().has_area():
		return Vector2.ZERO
	var thin := Vector2(1.0, hud.screen.y)
	return (large_region(thin) if large else region(thin)).size

## Whether `panel` stands at its large size (ADR 0194): the player's choice while it is open, else default_large().
func is_large(panel: Control) -> bool:
	if panel.has_meta(LARGE):
		return bool(panel.get_meta(LARGE))
	return default_large()

## The default size (ADR 0194, the user 2026-11-30: "Default when logged in - min, default when offline - max"): small
## while a character is in the game online; large offline and before a character is in.
func default_large() -> bool:
	return not hud.gate.in_game or hud.gate.offline

## Switches `panel` between its sizes and places it again (the size button).
func toggle_size(panel: Control) -> void:
	panel.set_meta(LARGE, not is_large(panel))
	place(panel)

## Puts the size button into `panel`'s head, left of its close button (ADR 0194): drawn, not a glyph, the mouse only.
## Small, it draws one large frame (make larger); large, two small overlapping frames (make smaller).
func add_size_button(panel: Control) -> void:
	var head: HBoxContainer = null
	for found: Node in panel.find_children("*", "HBoxContainer", true, false):
		if found.is_in_group(HudStyle.HEAD_GROUP) and found.has_meta(&"close_button"):
			head = found as HBoxContainer
			break
	if head == null:
		return
	var close := head.get_meta(&"close_button") as Button
	var old: Node = head.find_child(SIZE_BUTTON, false, false)
	if old != null:
		# Taken in again (another Hud): the old button acts for the old one.
		head.remove_child(old)
		old.free()
	var button := HudStyle.close_button(Button.new())
	button.text = ""
	button.name = SIZE_BUTTON
	HudStyle.keep_keys_away(button)
	button.pressed.connect(func() -> void: toggle_size(panel))
	button.draw.connect(func() -> void: draw_size_mark(button, is_large(panel)))
	head.add_child(button)
	head.move_child(button, close.get_index())

## The size button's mark, in its words' colour: one frame, or two smaller overlapping ones.
static func draw_size_mark(button: Button, large: bool) -> void:
	var ink: Color = button.get_theme_color(&"font_hover_color" if button.is_hovered() else &"font_color")
	var side: float = floorf(minf(button.size.x, button.size.y) * 0.36)
	var middle: Vector2 = (button.size * 0.5).floor()
	if not large:
		button.draw_rect(Rect2(middle - Vector2(side, side) * 0.5, Vector2(side, side)), ink, false, 1.5)
		return
	var small: float = floorf(side * 0.7)
	var shift: float = floorf(side * 0.2)
	button.draw_rect(Rect2(middle - Vector2(small, small) * 0.5 + Vector2(shift, -shift), Vector2(small, small)), ink, false, 1.5)
	button.draw_rect(Rect2(middle - Vector2(small, small) * 0.5 + Vector2(-shift, shift), Vector2(small, small)), ink, false, 1.5)

## Places every open window again (Hud.layout()).
func place_all() -> void:
	for panel: Control in taken:
		if is_instance_valid(panel) and panel.visible:
			place(panel)
