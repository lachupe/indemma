class_name WindowPlace
extends Node

# Where the HUD's windows stand (FIX.451; docs/current/ui-style.md, "Window frame"): every window Hud.add_popup() takes
# in stands in Hud.dialog_region(), on the window ground (HudStyle.window_ground(), asserted). One function places them
# all (window_rect() in region()), when a window shows, when its size changes and at each Hud.layout(); a window larger
# than the room beside the log stands over the log. tests/window_region_smoke.gd holds the rule for every window. A
# child of the Hud, so that the windows' signals it listens on go with it.
#
# Fit before placement (FIX.739, the dialogs review of 2026-11-30): a window's wanted width is a limit, not a promise.
# Before it is measured, a window that has `fit_room(room: Vector2)` is told the most room any window has (room(): the
# whole window area, the log covered), and narrows itself to it: it sets its width within its size class
# (HudStyle.fitted_width()) and below HudStyle.NARROW_WIDTH collapses what is optional (a side pane, a column).
# tests/window_fit_smoke.gd holds every window whole in the window area at 1280x800 and 1920x1080.
#
# One area (ADR 0235, the user 2026-12-03: "Let inventory dialog take more space. Allow all dialogs to take space up to
# avatars HP bars."): every window stands in the area right of the player's frame (Hud.window_left()), under the
# menu's row (Hud.window_top()), above the action bar, the lower right's figures and buttons and the loading line
# (Hud.window_floor()), over the minimap where it needs the room (the user, 2026-12-03: "Dialogs may cover minimap");
# the room info panel no longer bounds it, so ADR
# 0194's two sizes and their size button are gone.

## A window's meta: how far above its region's middle it stands (lift()).
const LIFT: StringName = &"hud_popup_lift"
## The least height a scrolling body is shortened to (fit_bodies()).
const SHORTEST_BODY: float = 160.0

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
	# A window around one figure (WindowStage; FIX.918, the Fable review of 2026-12-05): it takes the room the HUD gives,
	# up to `most` wide and the whole height; its stage, not a width of the class, decides its size (apply_class()).
	&"stage": {"least": 920.0, "preferred": 1400.0, "most": 1400.0, "tall": 1.0},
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
			# In front of every window up now (FIX.920; DialogStack.raise() is the one owner of the order).
			DialogStack.raise(panel)
			place(panel))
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
	if StringName(panel.get_meta(SIZE_CLASS)) == &"stage":
		# Its WindowStage sizes it to the room (fit_to()).
		panel.custom_minimum_size.x = 0.0
		return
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
## region. A window larger than the region runs over its right and bottom, never over its left (the player's frame).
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
## larger (FEAT.256): in the window area, like the windows add_popup() takes in. The one way an in-game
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
	# The window area, over the minimap where it needs the room; where it does not stand whole under a group's roster,
	# over the roster's lower rows (Hud.window_top()).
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
			# No roster across the top: the area is the same over it.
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

## Places a window that fills the window area (the sheet: Hud.place_sheet(), ADR 0235): its scrolling bodies shortened
## to the area (fit_bodies(), as place() does for every window), then as large as the area (SheetHost.place_in()), kept above the floor (Hud.above_floor()).
func fill(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	HudStyle.window_type(panel)
	# The whole window area, over the minimap (the user, 2026-12-03: "I think the inventory may take more horizontal
	# space, much more really", "Dialogs may cover minimap").
	var area: Rect2 = hud.window_area()
	spread(panel, area.size)
	fit_bodies(panel, area.size.y)
	var wanted: Vector2 = panel.get_combined_minimum_size()
	if not fits(wanted, area) and hud.roster_across():
		# Too tall under a group's roster, its bodies shortened: over the roster's lower rows, as few as it needs (U4's
		# recommendation, pending the user's answer).
		area = low_in(hud.window_area(Vector2.ZERO, true), wanted)
	var placed: Rect2 = hud.above_floor(SheetHost.place_in(area, wanted))
	panel.position = placed.position
	panel.size = placed.size

## Where a window of `wanted` size stands: Hud.dialog_region() where it fits there (above the log, or beside it); else
## over the log, in the window area (ADR 0235: right of the player's frame, under the menu's row, above Hud.window_floor(),
## over the minimap where it needs the room).
func region(wanted: Vector2, over_roster: bool = false) -> Rect2:
	var area: Rect2 = hud.dialog_region(wanted, over_roster)
	if area.size.x >= wanted.x and area.size.y >= wanted.y:
		return area
	return hud.window_area(wanted, over_roster)

## `area` cut from the top to `wanted`'s height, standing on its foot: a window over a group's roster covers its lower
## rows only, as few as it needs (U4's recommendation, pending the user's answer).
static func low_in(area: Rect2, wanted: Vector2) -> Rect2:
	var top: float = maxf(area.position.y, area.end.y - wanted.y)
	return Rect2(area.position.x, top, area.size.x, area.end.y - top)

## Gives `panel`'s scrolling bodies (HudStyle.scroll_body(), HudStyle.shrinkable()) their content's (or full) height,
## then shortens them, alike, by what the window is taller than `tall` (FEAT.431), never below SHORTEST_BODY.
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

## `panel`'s scrolling bodies shown now (HudStyle.scroll_body(), HudStyle.shrinkable()).
static func bodies_of(panel: Control) -> Array[Control]:
	var bodies: Array[Control] = []
	for found: Node in panel.find_children("*", "Control", true, false):
		if not found.is_in_group(HudStyle.SCROLL_BODY_GROUP) or not shown_within(found as Control, panel):
			continue
		if found.has_meta(HudStyle.BODY_FULL) or (found is ScrollContainer and found.get_child_count() > 0):
			bodies.append(found as Control)
	return bodies

## Whether `node` shows within `panel` (it and every parent up to the panel visible): a hidden page's body (a sheet's
## other page) takes no share of what fit_bodies() shortens.
static func shown_within(node: Control, panel: Control) -> bool:
	var up: Node = node
	while up != null and up != panel:
		if up is CanvasItem and not (up as CanvasItem).visible:
			return false
		up = up.get_parent()
	return true

## The most room a window has (FIX.739): region() for a window as large as the screen, the whole window area (ADR
## 0235), the log covered.
func room(over_roster: bool = false) -> Vector2:
	return region(hud.screen, over_roster).size

## Fits `panel` to `room_now` (its fit_room(), its class's width, its sections' columns, its bodies' height) and gives
## the size it wants.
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

## A window around one figure (WindowStage, size class &"stage"): its stage told the room it has, up to the class's
## most width, less what the window takes around the stage (its head, foot and margins).
static func stage(panel: Control, room: Vector2) -> void:
	for node: Node in panel.find_children("*", "Container", true, false):
		var found := node as WindowStage
		if found == null or not shown_within(found, panel):
			continue
		# Around the stage: the window's ground's margins across (its own width, not the widest other part's), and
		# its head, foot and margins down (they stand over and under the stage).
		var ground: StyleBox = panel.get_theme_stylebox(&"panel")
		var across: float = ground.get_minimum_size().x if ground != null else 0.0
		var down: float = panel.get_combined_minimum_size().y - found.get_combined_minimum_size().y
		var most: float = float(CLASSES[&"stage"]["most"])
		found.fit(Vector2(minf(room.x, most) - across, room.y - down))

## The width before the height (FIX.918; the user, 2026-12-05: "There is enough horizontal space, but somehow we scroll
## down"): lays every WindowColumns shown in `panel` out in as few columns as keep the window within `room`'s height,
## adding one while the window is taller than that and the window with one more still stands within `room`'s width.
## Its bodies at their full height while it measures; fit_bodies() shortens them after, only where no column more fits.
## The count itself is WindowColumns.spread()'s, the one rule for a window's columns.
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

## Gives `panel`'s scrolling bodies their content's (or full) height (fit_bodies() with no limit).
static func full_bodies(panel: Control) -> void:
	for body: Control in bodies_of(panel):
		body.custom_minimum_size.y = float(body.get_meta(HudStyle.BODY_FULL)) if body.has_meta(HudStyle.BODY_FULL) \
			else (body.get_child(0) as Control).get_combined_minimum_size().y

## Whether a window of `wanted` size stands whole in `area`.
static func fits(wanted: Vector2, area: Rect2) -> bool:
	return wanted.x <= area.size.x + 0.5 and wanted.y <= area.size.y + 0.5

## Places every open window again (Hud.layout()).
func place_all() -> void:
	for panel: Control in taken:
		if is_instance_valid(panel) and panel.visible:
			place(panel)
