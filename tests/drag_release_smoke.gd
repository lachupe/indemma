# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const MOVED: float = 0.001

var app: Node3D
var failed: bool = false
var clicks: Array[Vector2] = []
var menus: Array[Vector2] = []

func _initialize() -> void: call_deferred("run")

func button(point: Vector2, index: MouseButton, pressed: bool, held: int, shift: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = index
	event.pressed = pressed
	event.shift_pressed = shift
	event.button_mask = held as MouseButtonMask
	root.push_input(event, true)

func motion(point: Vector2, relative: Vector2, held: int, shift: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = relative
	event.shift_pressed = shift
	event.button_mask = held as MouseButtonMask
	root.push_input(event, true)

func aim(id: String) -> Vector2:
	app.rig.follow_enabled = false
	app.rig.focus = app.window.center(id) + Vector3.UP * 0.7
	app.rig.camera.size = 48
	app.rig.camera.h_offset = 0
	app.rig.update_camera()
	return app.rig.camera.unproject_position(app.window.center(id) + Vector3(2, 0, 2))

func walk(point: Vector2, held: int, shift: bool = false) -> void:
	for step: int in range(3):
		motion(point + Vector2(12.0 * (step + 1), 0), Vector2(12, 0), held, shift)
	await process_frame

func still(label: String) -> void:
	var before: Vector3 = app.rig.focus
	motion(Vector2(300, 300), Vector2(40, 25), 0)
	motion(Vector2(340, 330), Vector2(40, 30), 0, true)
	await settle(2)
	check(app.rig.focus.distance_to(before) < MOVED, "%s: a motion with no button down does not move the camera" % label)

func stale(label: String, held: int) -> void:
	var before: Vector3 = app.rig.focus
	motion(Vector2(300, 300), Vector2(40, 25), held)
	motion(Vector2(340, 330), Vector2(40, 30), held, true)
	await settle(2)
	check(app.rig.focus.distance_to(before) < MOVED, "%s: a button the system still reports as down does not move the camera" % label)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	if not await SmallWorld.load_into(self, app):
		return
	check(app.rig.pointer != null and app.rig.pointer.camera_button.is_valid(), "the rig reads the buttons through the bindings")
	app.rig.middle_clicked.connect(func(at: Vector2) -> void: clicks.append(at))
	app.rig.room_context_requested.connect(func(at: Vector2) -> void: menus.append(at))
	var point: Vector2 = aim("5")
	var held_left: int = MOUSE_BUTTON_MASK_LEFT

	var before: Vector3 = app.rig.focus
	button(point, MOUSE_BUTTON_LEFT, true, held_left, true)
	await walk(point, held_left, true)
	check(app.rig.focus.distance_to(before) > MOVED, "Shift+Left drags the map")
	app.camera_controller.set_first_person(true)
	await settle(3)
	check(app.first_person, "V takes the view to first person")
	button(point, MOUSE_BUTTON_LEFT, false, 0)
	await process_frame
	app.camera_controller.set_first_person(false)
	await settle(3)
	check(not app.first_person, "and back to the map")
	await still("Shift+Left, first person, release, back")
	point = aim("5")

	button(point, MOUSE_BUTTON_LEFT, true, held_left, true)
	await walk(point, held_left, true)
	app.camera_controller.set_first_person(true)
	await settle(3)
	app.camera_controller.set_first_person(false)
	await settle(3)
	await stale("Shift+Left, first person and back, no release seen", held_left)
	button(point, MOUSE_BUTTON_LEFT, false, 0)
	await process_frame
	point = aim("5")

	button(point, MOUSE_BUTTON_LEFT, true, held_left)
	await walk(point, held_left)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = point
	panel.size = Vector2(200, 200)
	app.hud.add_child(panel)
	await process_frame
	motion(point + Vector2(36, 0), Vector2.ZERO, held_left)
	await process_frame
	check(OrbitRig.pointer_over_panel(root), "a window stands over the pointer")
	button(point + Vector2(36, 0), MOUSE_BUTTON_LEFT, false, 0)
	await process_frame
	panel.queue_free()
	await settle(2)
	await still("left released over a window")

	button(point, MOUSE_BUTTON_LEFT, true, held_left)
	await walk(point, held_left)
	app.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	await stale("focus lost with the button down", held_left)
	button(point, MOUSE_BUTTON_LEFT, false, 0)
	await process_frame

	button(point, MOUSE_BUTTON_LEFT, true, held_left)
	button(point, MOUSE_BUTTON_MIDDLE, true, held_left | MOUSE_BUTTON_MASK_MIDDLE)
	before = app.rig.focus
	await walk(point, held_left | MOUSE_BUTTON_MASK_MIDDLE)
	check(app.rig.focus.distance_to(before) > MOVED, "a second button down leaves the drag with the first")
	button(point, MOUSE_BUTTON_MIDDLE, false, held_left)
	await process_frame
	check(clicks.is_empty(), "and the second button's release is no click")
	before = app.rig.focus
	await walk(point, held_left)
	check(app.rig.focus.distance_to(before) > MOVED, "the first button goes on dragging")
	button(point, MOUSE_BUTTON_LEFT, false, 0)
	await process_frame
	await still("the first button released after a second")

	clicks.clear()
	button(point, MOUSE_BUTTON_MIDDLE, true, MOUSE_BUTTON_MASK_MIDDLE)
	motion(point, Vector2.ZERO, 0)
	button(point, MOUSE_BUTTON_MIDDLE, false, 0)
	await process_frame
	check_eq(clicks.size(), 1, "a middle click whose release comes after a motion without the button is still a click")
	await still("middle click")

	menus.clear()
	var yaw: float = app.rig.yaw
	button(point, MOUSE_BUTTON_RIGHT, true, MOUSE_BUTTON_MASK_RIGHT)
	motion(point, Vector2.ZERO, 0)
	button(point, MOUSE_BUTTON_RIGHT, false, 0)
	await process_frame
	check_eq(menus.size(), 1, "a right click whose release comes after a motion without the button still asks for the menu")
	check(is_equal_approx(app.rig.yaw, yaw), "and turns nothing")
	app.room_context.hide()
	await still("right click")

	menus.clear()
	button(point, MOUSE_BUTTON_RIGHT, true, MOUSE_BUTTON_MASK_RIGHT)
	for step: int in range(3):
		motion(point + Vector2(4, 0), Vector2(4, 0), MOUSE_BUTTON_MASK_RIGHT)
		motion(point, Vector2(-4, 0), MOUSE_BUTTON_MASK_RIGHT)
	button(point, MOUSE_BUTTON_RIGHT, false, 0)
	await process_frame
	check(menus.is_empty(), "a right drag counts the path it travelled, not how far it ended from where it began")
	check(not is_equal_approx(app.rig.yaw, yaw), "and turns the view")
	await still("right drag")

	print("PASS: a button released anywhere, out of the map's hands or with the window lost ends the drag; clicks stay clicks" if not failed else "FAIL: drag release")
	end_test(1 if failed else 0)

