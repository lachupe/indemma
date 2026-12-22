# tier: map
extends "res://tests/test_support.gd"

const CaptureDir = preload("res://tests/capture_dir.gd")
const MapSource = preload("res://tests/map_source.gd")
var app: Node3D
var failed: bool = false

func _initialize() -> void: call_deferred("run")
func mouse_button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_RIGHT
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)

func right_click(point: Vector2) -> void:
	mouse_button(point, true)
	mouse_button(point, false)
	await process_frame

func aim(id: String) -> Vector2:
	app.rig.follow_enabled = false
	app.rig.focus = app.window.center(id) + Vector3.UP * 0.7
	app.rig.camera.size = 48
	app.rig.camera.h_offset = 0
	app.rig.update_camera()
	return app.rig.camera.unproject_position(app.window.center(id) + Vector3(2, 0, 2))

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null: check(false, "Map loaded"); end_test(1); return
	var point: Vector2 = aim("5")
	check(app.room_menu.room_at_screen(point) == "5", "Perspective picking matches room coordinates")
	var yaw: float = app.rig.yaw
	await right_click(point)
	check(app.room_context.visible and app.room_menu.room_id == "5", "Right-click opens room menu through viewport input")
	check(app.room_context.get_item_text(1) == "Go to this room", "Requested action is present")
	# FEAT.437 slice 9: a menu at a pointer flips at the window's edges and stays inside it (WindowPlace.menu_at()).
	var area := Rect2(0, 0, 1000, 700)
	check(WindowPlace.flipped(Vector2(100, 100), Vector2(200, 300), area) == Vector2(100, 100), "a menu opens right of and under the pointer")
	check(WindowPlace.flipped(Vector2(950, 650), Vector2(200, 300), area) == Vector2(750, 350), "at the lower right it flips left and up")
	check(WindowPlace.flipped(Vector2(950, 100), Vector2(200, 300), area) == Vector2(750, 100), "at the right edge it flips left only")
	check(WindowPlace.flipped(Vector2(50, 650), Vector2(200, 900), area) == Vector2(50, 0), "a menu taller than the window stays inside it")
	var menu_rect := Rect2(Vector2(app.room_context.position), Vector2(app.room_context.size))
	check(Rect2(Vector2.ZERO, app.get_viewport().get_visible_rect().size).grow(1.0).encloses(menu_rect) or not app.room_context.is_embedded(),
		"the room menu opens inside the window: %s" % menu_rect)
	check(is_equal_approx(app.rig.yaw, yaw), "Click does not orbit")
	app.room_context.hide()
	check(app.body_view.current == "1", "Dismissing menu does not move")
	mouse_button(point, true)
	var motion := InputEventMouseMotion.new()
	motion.position = point + Vector2(28, 0)
	motion.relative = Vector2(28, 0)
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(motion, true)
	mouse_button(motion.position, false)
	await process_frame
	check(not app.room_context.visible and not is_equal_approx(app.rig.yaw, yaw), "Right-drag orbits without a popup")
	app.rig.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	point = aim("5")
	check(app.room_menu.room_at_screen(point) == "5", "Orthographic picking works")
	app.rig.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	# The map's first rooms are the Blue Mountains city's, a local space of its own: the distant map is
	# the world's from a room of the world.
	app.navigator.confirm_room("90", true)
	await await_frames_until(func() -> bool:
		return app.window.horizon.frame == MapLayout.WORLD and not app.window.horizon.building \
			and not app.window.horizon.making_any() and not app.window.horizon.indices.is_empty())
	var remote: String = ""
	for id: String in app.window.horizon.indices:
		if app.catalogue.room_table.coordinate(id).distance_to(app.catalogue.room_table.coordinate(app.body_view.current)) > 300:
			remote = id
			break
	check(not remote.is_empty() and not app.window.views.has(remote), "Target initially exists only in distant terrain")
	point = aim(remote)
	await right_click(point)
	check(app.room_context.visible and app.room_menu.room_id == remote, "Distant terrain uses the same room menu")
	if app.room_context.is_embedded():
		check(Vector2(app.room_context.position).distance_to(point) < 2, "Menu stays beside the pointer in a scaled viewport")
	if "--capture" in OS.get_cmdline_user_args():   # the menu over the view as it stands: a UI-only wait (FEAT.355), no sleep
		var console := CaptureConsole.new(app as MapExplorer, self, CaptureDir.path("room-context-menu").get_base_dir())
		console.events.ui_changed()
		check(bool((await console.run("#shot room-context-menu ui"))["ok"]), "The console took room-context-menu")
	app.room_context.set_focused_item(1)
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key.pressed = false
	Input.parse_input_event(key)
	check(app.body_view.current == remote, "Activating menu relocates to the captured room")
	# Snapped to the room's arrival spot (Walker.player_spot(): its middle, moved off anything drawn there by StandClear since 16ed8c355;
	# at 5840 that spot stands 1.5 off the middle), never left where it was
	check(app.actor.position.is_equal_approx(app.walker.player_spot(remote, "")) and app.actor.position.distance_to(app.window.center(remote)) < Grid.SIZE * 0.5,
		"Relocation snaps actor")
	check(app.rig.follow_enabled and app.rig.camera.size < 30, "Go restores close room framing and follow")
	check(app.window.views.has(remote) or (not app.window.pending.is_empty() and app.window.pending[0] == remote),
		"The destination is the first room the window builds")
	var frames: int = 0
	while not app.window.views.has(remote) and frames < 30:
		await process_frame
		frames += 1
	check(app.window.views.has(remote), "Destination detail exists within a few frames: %d" % frames)
	app.room_context.hide()
	var empty := Vector3(app.window.horizon.maximum.x + 32, app.window.center(remote).y, app.window.center(remote).z)
	app.rig.follow_enabled = false
	app.rig.focus = empty
	app.rig.update_camera()
	point = app.rig.camera.unproject_position(empty)
	await right_click(point)
	check(not app.room_context.visible, "Empty space offers no room action")
	await process_frame
	var panel_point: Vector2 = app.hud.info.get_global_rect().get_center()
	await right_click(panel_point)
	check(not app.room_context.visible, "GUI panel blocks scene picking")
	print("PASS: right-click context menu, near/distant picking, perspective/orthographic, drag orbit, menu relocation and GUI exclusion" if not failed else "FAIL: context menu")
	end_test(1 if failed else 0)
