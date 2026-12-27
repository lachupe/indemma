# tier: fast
extends "res://tests/window_move_resize_smoke.gd"

const LEFT_OUT: Dictionary[String, String] = {
	"StartScreen": "the first window of a run, with nothing under it: closed, it would leave only the veil; it goes when a"
		+ " character is in or Play offline is chosen (StartController)",
	"map": "the large map is a view of the world, not a window: it has no head to drag and Escape leaves it by the camera",
	"characters": "the account screen fills the screen and needs a login; it is not a window over the game",
	"profile": "the profile screen fills the screen and needs a login; it is not a window over the game",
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
	var home: Vector2 = panel.global_position
	var extent: Vector2 = panel.size
	for shift: Vector2 in SHIFTS:
		var want: Vector2 = WindowFrame.inside(panel, home + shift, extent)
		if want.is_equal_approx(home):
			continue
		var grab: Vector2 = head_of(panel)
		await drag(grab, grab + shift)
		check(panel.global_position.is_equal_approx(want) and panel.size.is_equal_approx(extent),
			"%s: dragging its head moves it and keeps its size: %s -> %s, wanted %s" % [surface.name, home, panel.global_position, want])
		seen.rect = panel.get_global_rect()
		return
	check(false, "%s: there is no room to drag it at all" % surface.name)

func escape_closes(surface: Surface, panel: Control) -> void:
	await key(KEY_ESCAPE)
	var closed: bool = not panel.visible or not DialogStack.open_now(panel)
	check(closed, "%s: Escape closes it" % surface.name)
	if not closed:
		panel.hide()
		await settle()

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = await start_app()
	app.commands.join_known()
	for named: String in LEFT_OUT:
		check(not str(LEFT_OUT[named]).is_empty(), "%s says why it is left out" % named)

	var seen: Array[Seen] = []
	var made: Array[Surface] = surfaces()
	var shown: Dictionary[String, Control] = {}
	for surface: Surface in made:
		var opened: Object = await opened_by(surface)
		var panel := opened as Control
		if panel == null:
			print("PROBE %s: no control (%s)" % [surface.name, opened])
			continue
		var kept := Seen.new()
		kept.name = surface.name
		seen.append(kept)
		check(panel.visible and DialogStack.open_now(panel) and DialogStack.top(app.get_tree()) == panel,
			"%s: opened by its route it is the top dialog" % surface.name)
		await drag_head(surface, panel, kept)
		shown[surface.name] = panel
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
			if panel == null:
				check(false, "%s: opens again in the next start" % kept.name)
				continue
			check(panel.get_global_rect().is_equal_approx(kept.rect),
				"%s: the place and size come back in a new start: %s vs %s" % [kept.name, panel.get_global_rect(), kept.rect])
			var grab: Vector2 = head_of(panel)
			await pointer(grab)
			await button(grab, true)
			await button(grab, false)
			await button(grab, true, true)
			await button(grab, false)
			check(not WindowFrame.kept(panel), "%s: a double-click on its head puts it back at its own place" % kept.name)
			await key(KEY_ESCAPE)
			if panel.visible:
				panel.hide()

	var loose: Array[String] = []
	for node: Node in app.get_tree().get_nodes_in_group(DialogStack.GROUP):
		var named: String = String(node.name)
		if LEFT_OUT.has(named):
			continue
		var listed: bool = false
		for name: String in shown:
			if shown[name] == node:
				listed = true
		if not listed:
			loose.append(named)
	check(loose.is_empty(), "every dialog on the stack has a route in this smoke or a reason to be left out: %s" % [loose])
	app.queue_free()
	await settle()
	end_test(1 if failed else 0)
