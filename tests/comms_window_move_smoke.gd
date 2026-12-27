# tier: fast
extends "res://tests/window_move_resize_smoke.gd"

func start_app() -> MapExplorer:
	var app := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	await settle(4)
	return app

func comms_of(app: MapExplorer) -> CommsDrawer:
	for feature: Node in app.features:
		var dialogs := feature as TextDialogs
		if dialogs != null:
			dialogs.open_comms()
			await settle()
			return dialogs.comms_drawer
	return null

func title_of(drawer: CommsDrawer) -> Vector2:
	return drawer.title.get_global_rect().position + Vector2(12.0, drawer.title.size.y * 0.5)

func run() -> void:
	root.size = Vector2i(1280, 800)
	var app: MapExplorer = await start_app()
	var drawer: CommsDrawer = await comms_of(app)
	check(drawer != null and drawer.visible, "Communications opens")
	var home: Rect2 = drawer.get_global_rect()
	check(Rect2(Vector2.ZERO, app.hud.screen).encloses(home) and home.end.y <= app.hud.status_corner.rest_top() + 0.5,
		"it opens at its own place in the right corner, over the Stats panel: %s" % home)

	var shift := Vector2(-150.0, -70.0)
	var grab: Vector2 = title_of(drawer)
	await drag(grab, grab + shift)
	var moved: Rect2 = drawer.get_global_rect()
	check(moved.position.is_equal_approx(home.position + shift) and moved.size.is_equal_approx(home.size),
		"dragging its head moves it and keeps its size: %s -> %s" % [home, moved])
	app.hud.layout()
	await settle()
	check(drawer.get_global_rect().is_equal_approx(moved), "a layout of the HUD leaves it where it was dragged: %s" % drawer.get_global_rect())
	drawer.close()
	await settle()
	drawer.open()
	await settle()
	check(drawer.get_global_rect().is_equal_approx(moved), "closed and opened again it stands where it was left: %s" % drawer.get_global_rect())

	await key(KEY_ESCAPE)
	check(not drawer.visible, "Escape closes Communications")
	drawer.open()
	await settle()
	check(drawer.visible and drawer.get_global_rect().is_equal_approx(moved), "and it opens again where it was left")

	var far: Vector2 = title_of(drawer)
	await drag(far, Vector2(2.0, 2.0))
	check(drawer.get_global_rect().position.x >= app.hud.window_left() - 0.5,
		"dragged far to the left it stops at the Avatar, Room Info and Log edge %s: %s" % [app.hud.window_left(), drawer.get_global_rect()])
	await drag(title_of(drawer), title_of(drawer) + moved.position - drawer.get_global_rect().position)
	moved = drawer.get_global_rect()

	var saved: Dictionary = JSON.parse_string(JSON.stringify(app.hud.settings()))
	drawer = null
	app.queue_free()
	await settle()
	app = await start_app()
	app.hud.restore_settings(saved)
	drawer = await comms_of(app)
	check(drawer.get_global_rect().is_equal_approx(moved), "the next start opens it where it was left: %s vs %s" % [drawer.get_global_rect(), moved])

	grab = title_of(drawer)
	await pointer(grab)
	await button(grab, true)
	await button(grab, false)
	await button(grab, true, true)
	await button(grab, false)
	var corner: Vector2 = app.hud.corner_region(WindowPlace.CORNER_LEAST).end.round()
	check(not WindowFrame.kept(drawer) and drawer.get_global_rect().end.is_equal_approx(corner) and drawer.size.is_equal_approx(home.size),
		"a double-click on its head puts it back in the right corner: %s, corner %s" % [drawer.get_global_rect(), corner])

	drawer = null
	app.queue_free()
	app = null
	await settle()
	end_test(1 if failed else 0)
