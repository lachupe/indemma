# tier: fast
extends "res://tests/window_move_resize_smoke.gd"

const LEFT_OUT: Dictionary[String, String] = {
	"StartScreen": "the first window of a run, with nothing under it: closed, it would leave only the veil; it goes when a"
		+ " character is in or Play offline is chosen (StartController)",
	"map": "the large map is a view of the world, not a window: it has no head to drag and Escape leaves it by the camera",
	"characters": "the account screen fills the screen and needs a login; it is not a window over the game",
	"profile": "the profile screen fills the screen and needs a login; it is not a window over the game",
	"ZoneCard": "needs a zone book from the server, which an offline run has none of: proved by reading only",
	"LogOffDialog": "opens only in a live session: proved by reading only",
	"logoff": "opens only in a live session: proved by reading only",
	"CommsDrawer": "tested by comms_window_move_smoke, which also holds its pin and place",
	"UnreadBanner": "a strip of the log, not a window",
	"PromptField": "the command line's own prompt, not a window",
	"DoorActions": "a menu tied to a door in the room",
	"StartupDetails": "the start screen's own details, closed with it",
	"LoginDialog": "needs a server to reach; the first window of a run",
	"AccountScreen": "needs a login",
	"OfflineScreen": "the first window of a run",
	"ExaminePopup": "a card tied to a point (FEAT.684)",
	"ThingCard": "a card tied to a point (FEAT.684)",
	"HoverCard": "a card tied to a point (FEAT.684)",
	"RoomCard": "the room card (FEAT.684)",
	"Log": "the log (FEAT.684)",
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

func key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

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

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = await start_app()
	app.commands.join_known()
	for named: String in LEFT_OUT:
		check(not str(LEFT_OUT[named]).is_empty(), "%s says why it is left out" % named)

	var seen: Array[Seen] = []
	var made: Array[Surface] = surfaces()
	var shown: Dictionary[String, bool] = {}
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
		await drag_head(surface, panel, kept)
		shown[String(panel.name)] = true
		await escape_closes(surface, panel)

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
