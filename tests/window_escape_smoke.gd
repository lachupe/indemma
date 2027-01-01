# tier: fast
extends "res://tests/window_move_resize_smoke.gd"

const LEFT_OUT: Dictionary[String, String] = {
	"StartScreen": "the first window of a run, with nothing under it: closed, it would leave only the veil; it goes when a"
		+ " character is in or Play offline is chosen (StartController)",
	"map": "the large map is a view of the world, not a window: it has no head to drag and Escape leaves it by the camera",
	"characters": "the account screen fills the screen and needs a login; it is not a window over the game",
	"profile": "the profile screen fills the screen and needs a login; it is not a window over the game",
	"Explanation": "the frame rate and ping cards beside their figures, no head to drag: Escape proved in top_strip_smoke",
	"ClockCard": "the calendar card beside the clock, no head to drag: Escape proved in top_strip_smoke",
	"ZoneCard": "a card tied to a place: it stands beside the room info panel, sized to its painting, and is never over it"
		+ " (place_beside); Escape closing it is proved by reading DialogStack.join in ZoneCard",
	"LogOffDialog": "opens only in a live session: proved by reading only",
	"logoff": "opens only in a live session: proved by reading only",
	"CommsDrawer": "proved by comms_window_move_smoke: its drag, its place, Escape and the double-click",
	"UnreadBanner": "a strip of the log, not a window",
	"DiscoveryNotice": "the same strip as UnreadBanner, no head to drag: Escape proved in discovery_notice_smoke",
	"PromptField": "the command line's own prompt, not a window",
	"ReverseSearch": "the command line's own reverse search strip: Escape proved in reverse_search_smoke",
	"SlotPopover": "an anchored popover over one action-bar cell: Escape proved by slot_panel_redesign_smoke",
	"DoorActions": "a menu tied to a door in the room",
	"StartupDetails": "the start screen's own details, closed with it",
	"LoginDialog": "needs a server to reach; the first window of a run",
	"AccountScreen": "needs a login",
	"OfflineScreen": "the first window of a run",
	"QuestionCard": "MUME's question, up only while it waits for an answer, with no head to drag: Escape proved in question_card_smoke",
	"ExaminePopup": "a card tied to a point (FEAT.684)",
	"ThingCard": "a card tied to a point (FEAT.684)",
	"HoverCard": "a card tied to a point (FEAT.684)",
	"RoomCard": "the room card (FEAT.684)",
	"Log": "the log (FEAT.684)",
	"report_dialog": "a short yes/no question about one run: it stays centred",
	"confirm": "a short yes/no question about one group member: it stays centred",
	"bulk_dialog": "a short yes/no question about one pile of items: it stays centred",
	"destination_dialog": "a short pick of one place for one item: it stays centred",
}

const KEPT_DIALOGS: Dictionary[String, String] = {
	"maprequests": "MapRequestsDialog",
	"data": "DataProgramDialog",
	"picture_request": "RequestPictureDialog",
}

const SHIFTS: Array[Vector2] = [Vector2(-60.0, 40.0), Vector2(60.0, 40.0), Vector2(60.0, -40.0), Vector2(-60.0, -40.0)]

class Surface extends RefCounted:
	var name: String = ""
	var open: Callable
	var find: Callable

class Seen extends RefCounted:
	var name: String = ""
	var rect: Rect2 = Rect2()
	var fills: bool = false
	var alias: String = ""

var app: MapExplorer

func start_app() -> MapExplorer:
	var made := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	made.auto_load = false
	made.persist_settings = false
	made.link.free()
	made.link = OfflineLink.new()
	root.add_child(made)
	await settle(5)
	return made

func top_dialog() -> Control:
	return DialogStack.top(app.get_tree())

func finds_share() -> FindsShare:
	for feature: Node in app.features:
		if feature is FindsShare:
			return feature as FindsShare
	return null

func routed(name: String, open: Callable, find: Callable = Callable()) -> Surface:
	var made := Surface.new()
	made.name = name
	made.open = open
	made.find = find if find.is_valid() else top_dialog
	return made

func surfaces() -> Array[Surface]:
	var found: Array[Surface] = []
	var windows: WindowRegistry = app.hud.menu.windows
	for named: String in windows.names():
		if LEFT_OUT.has(named):
			continue
		found.append(routed(named, func() -> void: windows.open(named)))
	var trade: TradeWindows = app.trade_windows
	found.append(routed("inn", func() -> void: trade.open_inn("the innkeeper")))
	found.append(routed("guild", func() -> void: trade.open_guild("the guildmaster")))
	found.append(routed("shop", func() -> void: trade.open_shop("the shopkeeper")))
	found.append(routed("loot", func() -> void: app.ground_loot.open()))
	found.append(routed("fate", func() -> void: app.session_controller.fate_dialog.open_for("a line of text")))
	found.append(routed("mobs", func() -> void: app.mob_panel.toggle()))
	found.append(routed("details", func() -> void: app.hud.info.open_details_for({"id": "1", "title": "A room"})))
	var share: FindsShare = finds_share()
	if share != null:
		found.append(routed("picture_request", func() -> void: share.picture_dialog.open(), func() -> Control: return null))
	return found

func opened_by(surface: Surface) -> Object:
	surface.open.call()
	await settle(3)
	return surface.find.call()

func head_of(panel: Control) -> Vector2:
	return panel.global_position + Vector2(HudStyle.WINDOW_MARGIN + 20.0, HudStyle.WINDOW_MARGIN + 8.0)

func drag_head(surface: Surface, panel: Control, seen: Seen) -> void:
	if panel.size.x >= app.hud.screen.x - 1.0 and panel.size.y >= app.hud.screen.y - 1.0:
		seen.fills = true
		return
	var home: Vector2 = panel.global_position
	var extent: Vector2 = panel.size
	for shift: Vector2 in SHIFTS:
		var want: Vector2 = WindowFrame.inside(panel, home + shift, extent)
		if want.is_equal_approx(home):
			continue
		var grab: Vector2 = head_of(panel)
		await drag(grab, grab + shift)
		check(panel.global_position.is_equal_approx(want),
			"%s: dragging its head moves it and keeps its size: %s -> %s, wanted %s, sizes %s -> %s, under the pointer %s" % [surface.name, home, panel.global_position, want, extent, panel.size, panel.get_viewport().gui_get_hovered_control()])
		seen.rect = panel.get_global_rect()
		return
	check(false, "%s: there is no room to drag it at all" % surface.name)

func escape_closes(surface: Surface, panel: Control) -> void:
	await key(KEY_ESCAPE)
	var closed: bool = not panel.visible or not DialogStack.open_now(panel)
	check(closed, "%s: Escape closes it (focus %s, top %s)" % [surface.name, panel.get_viewport().gui_get_focus_owner(), DialogStack.top(app.get_tree())])
	if not closed:
		panel.hide()
		await settle()

func shown_windows() -> Array[Window]:
	var out: Array[Window] = []
	for found: Node in app.find_children("*", "Window", true, false):
		var window := found as Window
		if window != null and window.visible:
			out.append(window)
	return out

func native_closes(surface: Surface) -> void:
	var open: Array[Window] = shown_windows()
	check(not open.is_empty(), "%s: opened by its route a window is shown" % surface.name)
	if open.is_empty():
		return
	var window: Window = open.back()
	var home: Vector2i = window.position
	await key(KEY_ESCAPE)
	var closed: bool = not window.visible
	check(closed, "%s: Escape closes the native window %s" % [surface.name, window.name])
	print("NATIVE %s: %s embedded %s at %s size %s, place after reopening is not kept by design of Window popup" % [surface.name, window.name, window.is_embedded(), home, window.size])
	if not closed:
		window.hide()
	await settle()

func place_of(window: Window) -> String:
	return str(window.position) if window != null else "none"

func native_window(surface: Surface) -> Window:
	surface.open.call()
	await settle(3)
	var open: Array[Window] = shown_windows()
	return open.back() if not open.is_empty() else null

func native_places(made: Array[Surface], targets: Dictionary[String, Vector2i]) -> void:
	for surface: Surface in made:
		if not KEPT_DIALOGS.has(surface.name):
			continue
		var window: Window = await native_window(surface)
		check(window != null, "%s: a native window is shown" % surface.name)
		if window == null:
			continue
		var centred: Vector2i = window.position
		var target: Vector2i = centred + Vector2i(0, 40)
		window.position = target
		window.hide()
		await settle(2)
		check(app.hud.window_rects.has(KEPT_DIALOGS[surface.name]), "%s: a moved window is kept in the one store of places" % surface.name)
		var again: Window = await native_window(surface)
		check(again != null and again.position == target, "%s: opened again it is where it was put: %s vs %s, size %s, put at %s %s, screen %s, kept %s, windows %s" % [surface.name, place_of(again), target, again.size if again != null else Vector2i.ZERO, centred, window.size, app.hud.screen, app.hud.window_rects.get(KEPT_DIALOGS[surface.name]), shown_windows().size()])
		targets[surface.name] = target
		if again != null:
			again.hide()
		await settle(2)

func native_back(made: Array[Surface], targets: Dictionary[String, Vector2i]) -> void:
	for surface: Surface in made:
		if not targets.has(surface.name):
			continue
		var window: Window = await native_window(surface)
		var wanted: Vector2i = Vector2i(WindowFrame.dialog_rect(app.hud, KEPT_DIALOGS[surface.name], Rect2(Vector2(targets[surface.name]), Vector2(window.size) if window != null else Vector2.ZERO), Rect2(Vector2.ZERO, app.hud.screen)).position)
		check(window != null and window.position == wanted and wanted.y == targets[surface.name].y, "%s: the native window's place comes back in a new start, inside the room of the new screen: %s vs %s kept %s" % [surface.name, place_of(window), wanted, targets[surface.name]])
		if window != null:
			window.hide()
		await settle(2)
		app.hud.window_rects[KEPT_DIALOGS[surface.name]] = Rect2(9000.0, 9000.0, 100.0, 100.0)
		var far: Window = await native_window(surface)
		if far != null:
			var screen := Rect2i(Vector2i.ZERO, Vector2i(app.hud.screen))
			check(screen.encloses(Rect2i(far.position, far.size)), "%s: a kept place off a smaller screen is brought inside it: %s %s on %s" % [surface.name, far.position, far.size, screen])
			far.hide()
		await settle(2)
		app.hud.window_rects.erase(KEPT_DIALOGS[surface.name])
		var centred: Window = await native_window(surface)
		check(centred != null and centred.position != targets[surface.name], "%s: with no kept place it is centred" % surface.name)
		if centred != null:
			centred.hide()
		await settle(2)

func grip_resizes(surface: Surface, panel: Control) -> bool:
	var shift := Vector2(40.0, 30.0)
	var bounds: Rect2 = WindowFrame.bounds_of(panel)
	if not bounds.encloses(Rect2(panel.global_position, panel.size + shift + Vector2(20.0, 20.0))):
		print("NO ROOM %s: %s in %s" % [surface.name, panel.get_global_rect(), bounds])
		return false
	var grips: Array[DockGrip] = WindowFrame.grips_of(panel)
	var corner: DockGrip = grips.back()
	var from: Vector2 = corner.global_position + corner.size * 0.5
	var home: Vector2 = panel.global_position
	var extent: Vector2 = panel.size
	await drag(from, from + shift)
	check(panel.global_position.is_equal_approx(home) and panel.size.x > extent.x + shift.x * 0.5 and panel.size.y > extent.y + shift.y * 0.5,
		"%s: dragging the corner grip makes it bigger and leaves its corner: %s -> %s at %s -> %s" % [surface.name, extent, panel.size, home, panel.global_position])
	check(WindowFrame.kept(panel) and WindowFrame.rect_of(panel).size.is_equal_approx(panel.size), "%s: the new size is kept" % surface.name)
	return true

func mobs_grip_and_bounds() -> void:
	app.mob_panel.toggle()
	await settle(2)
	var panel: Control = app.mob_panel
	check(panel.visible, "the Mobs panel opens for the grip and edge check")
	if not panel.visible:
		return
	var grips: Array[DockGrip] = WindowFrame.grips_of(panel)
	var corner: DockGrip = grips.back()
	var from: Vector2 = corner.global_position + corner.size * 0.5
	var home: Vector2 = panel.global_position
	var extent: Vector2 = panel.size
	await drag(from, from + Vector2(0.0, -40.0))
	check(panel.global_position.distance_to(home) < 1.0 and panel.size.y < extent.y - 10.0,
		"Mobs: dragging the corner grip makes it smaller and leaves its corner: %s -> %s at %s -> %s" % [extent, panel.size, home, panel.global_position])
	check(WindowFrame.kept(panel) and is_equal_approx(WindowFrame.rect_of(panel).size.y, panel.size.y), "Mobs: the new size is kept")
	var grab: Vector2 = head_of(panel)
	await drag(grab, Vector2(2.0, app.hud.screen.y - 2.0))
	var placed: Rect2 = panel.get_global_rect()
	check(placed.position.x >= app.hud.window_left() - 0.5,
		"Mobs: dragged far to the left it stops at the Avatar, Room Info and Log edge %s: %s" % [app.hud.window_left(), placed])
	check(placed.end.y <= app.hud.window_floor(placed.position.x, placed.end.x) + 0.5,
		"Mobs: dragged far down it stays above the bottom bars %s: %s" % [app.hud.window_floor(placed.position.x, placed.end.x), placed])
	app.hud.layout()
	await settle()
	check(panel.get_global_rect().is_equal_approx(placed), "Mobs: a layout of the HUD leaves it where it was dragged")
	await key(KEY_ESCAPE)
	check(not panel.visible, "Mobs: Escape closes it after it was moved and resized")

func order_of_escapes(made: Array[Surface]) -> void:
	var opened: Array[Control] = []
	for surface: Surface in made:
		if opened.size() == 3:
			break
		if KEPT_DIALOGS.has(surface.name) or surface.name == "picture_request":
			continue
		var panel := (await opened_by(surface)) as Control
		if panel == null:
			await native_closes(surface)
			continue
		if panel.size.x >= app.hud.screen.x - 1.0:
			await key(KEY_ESCAPE)
			continue
		var all_up: bool = true
		for earlier: Control in opened:
			all_up = all_up and earlier.visible and DialogStack.open_now(earlier)
		if not all_up:
			opened.clear()
		opened.append(panel)
	check(opened.size() == 3, "three windows are open together for the order check: %d" % opened.size())
	for at: int in range(opened.size() - 1, -1, -1):
		check(top_dialog() == opened[at], "the newest open window is the top dialog: %s vs %s" % [top_dialog(), opened[at]])
		await key(KEY_ESCAPE)
		check(not opened[at].visible or not DialogStack.open_now(opened[at]), "Escape closed %s, the newest of those left" % opened[at].name)
		for older: int in range(at):
			check(opened[older].visible and DialogStack.open_now(opened[older]), "and left the older %s open" % opened[older].name)
	for panel: Control in opened:
		if panel.visible:
			panel.hide()

func picker_closes() -> String:
	var picker: EmotePicker = app.console.emotes
	app.console.toggle_emotes()
	await settle()
	check(picker.visible and top_dialog() == picker and picker.search.has_focus(), "the emote picker opens over the command line as the top dialog, its search in focus")
	await key(KEY_ESCAPE)
	check(not picker.visible and top_dialog() != picker, "the emote picker: Escape closes it from its search")
	return String(picker.name)

func place_card_closes() -> String:
	var zones: ZoneController = app.zones
	var slug: String = zones.places.places.keys()[0]
	var room: String = TypedRead.strings(zones.places.entry_of(slug), "rooms")[0]
	app.show_mume_room({"id": int(room.get_slice(":", 1)), "name": "A room with a place card"})
	check(app.hud.place_button.visible and app.hud.place_slug == slug, "the room offers its place card: %s" % app.hud.place_slug)
	app.hud.place_button.pressed.emit()
	await settle()
	var card: ZoneCard = zones.place_card
	check(card.is_visible_in_tree() and card.zone == slug and top_dialog() == card, "the Place button opens the place card as the top dialog: %s, top %s" % [card.zone, top_dialog()])
	await key(KEY_ESCAPE)
	check(not card.visible and card.zone.is_empty() and top_dialog() != card, "the place card: Escape closes it")
	return String(card.name)

func grip_reaches_below_the_status_corner() -> void:
	app.hud.menu.windows.open("intel")
	await settle(5)
	var intel: SkillIntelWindow = app.hud.skill_intel
	var narrow := Vector2(360.0, 200.0)
	var beside := Vector2(app.hud.window_left(), 120.0)
	check(beside.x + narrow.x < app.hud.status_corner.left(), "there is room left of the status corner: %s of %s" % [beside.x + narrow.x, app.hud.status_corner.left()])
	WindowFrame.keep(intel, Rect2(beside, narrow))
	WindowFrame.replace_now(intel)
	await settle(3)
	var bottom: DockGrip = WindowFrame.grips_of(intel)[1]
	var at: Vector2 = bottom.get_global_rect().get_center()
	await drag(at, Vector2(at.x, app.hud.screen.y))
	await settle(3)
	check(intel.get_global_rect().end.y > app.hud.status_corner.window_top() + 0.5,
		"a window clear of the status corner resizes down past its top %s: %s" % [app.hud.status_corner.window_top(), intel.get_global_rect()])
	WindowFrame.forget(intel)
	intel.close()
	await settle(2)

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = await start_app()
	app.commands.join_known()
	await grip_reaches_below_the_status_corner()
	for named: String in LEFT_OUT:
		check(not str(LEFT_OUT[named]).is_empty(), "%s says why it is left out" % named)

	var seen: Array[Seen] = []
	var made: Array[Surface] = surfaces()
	var shown: Dictionary[String, bool] = {}
	var resized: int = 0
	for surface: Surface in made:
		var opened: Object = await opened_by(surface)
		var panel := opened as Control
		if panel == null:
			await native_closes(surface)
			continue
		var kept := Seen.new()
		kept.name = surface.name
		for earlier: Seen in seen.duplicate():
			if earlier.alias == String(panel.name):
				seen.erase(earlier)
		kept.alias = String(panel.name)
		seen.append(kept)
		check(panel.visible and DialogStack.open_now(panel) and DialogStack.top(app.get_tree()) == panel,
			"%s: opened by its route it is the top dialog" % surface.name)
		if resized < 2 and panel.size.x < app.hud.screen.x - 1.0:
			if await grip_resizes(surface, panel):
				resized += 1
		await drag_head(surface, panel, kept)
		shown[String(panel.name)] = true
		await escape_closes(surface, panel)

	check(resized == 2, "the corner grip resized two real windows: %d" % resized)
	var targets: Dictionary[String, Vector2i] = {}
	await native_places(made, targets)
	check(targets.size() == KEPT_DIALOGS.size(), "every native dialog that keeps its place was tried: %s" % [targets.keys()])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(app.hud.settings()))
	app.queue_free()
	app = null
	await settle(2)
	app = await start_app()
	app.hud.restore_settings(saved)
	app.commands.join_known()
	made = surfaces()
	for kept: Seen in seen:
		for surface: Surface in made:
			if surface.name != kept.name:
				continue
			var panel := (await opened_by(surface)) as Control
			if kept.fills:
				await key(KEY_ESCAPE)
				continue
			if panel == null:
				check(false, "%s: opens again in the next start" % kept.name)
				continue
			var extent: Vector2 = kept.rect.size.max(panel.get_combined_minimum_size())
			var back: Vector2 = WindowFrame.inside(panel, kept.rect.position, extent)
			check(panel.get_global_rect().is_equal_approx(Rect2(back, extent)),
				"%s: the place and size come back in a new start: %s vs %s" % [kept.name, panel.get_global_rect(), kept.rect])
			var grab: Vector2 = head_of(panel)
			await pointer(grab)
			await button(grab, true)
			await button(grab, false)
			await button(grab, true, true)
			await button(grab, false)
			check(not WindowFrame.kept(panel), "%s: a double-click on its head puts it back at its own place (under the pointer %s, rects %s)" % [kept.name, panel.get_viewport().gui_get_hovered_control(), WindowFrame.rects(panel).keys()])
			await key(KEY_ESCAPE)
			if panel.visible:
				panel.hide()

	await native_back(made, targets)
	await mobs_grip_and_bounds()
	await order_of_escapes(made)
	shown[await picker_closes()] = true
	shown[await place_card_closes()] = true

	var loose: Array[String] = []
	for node: Node in app.get_tree().get_nodes_in_group(DialogStack.GROUP):
		var named: String = String(node.name)
		if LEFT_OUT.has(named):
			continue
		if not shown.has(named):
			loose.append(named)
	check(loose.is_empty(), "every dialog on the stack has a route in this smoke or a reason to be left out: %s" % [loose])
	app.queue_free()
	await settle()
	end_test(1 if failed else 0)
