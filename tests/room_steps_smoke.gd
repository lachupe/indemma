# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")

const LANE: String = "5"
const EAST_OF_LANE: String = "7"
const BRINK: String = "14"
const PIT: String = "15"
const GUARD: int = 31

var failed: bool = false
var app: Node3D
var least_inside: bool = true

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	var held: Dictionary = await SmallWorld.made(world_text())
	check(not held.has("error"), "the world bakes: %s" % held.get("error", ""))
	if held.has("error"):
		end_test(1)
		return
	await BakedFixture.within(held["bake"], func() -> void:
		app.startup_watch.begin_load(held["map"], "")
		while app.loading:
			await app.get_tree().process_frame)
	await settle(5)
	var steps: RoomSteps = app.input_controller.steps
	check(not steps.on, "off as shipped")
	await stand(LANE)
	await hold(KEY_D, 2)
	await let_go(KEY_D)
	await await_until(func() -> bool: return app.body_view.body_room != LANE, 2.0, "off, Shift and D take a step")
	check(app.body_view.body_room == EAST_OF_LANE and not steps.about, "off, Shift and a letter take the step they always took")
	steps.set_on(true)
	await stays_in(steps)
	await leaves_by_the_near_way(steps)
	await cut_off_goes_nowhere(steps)
	await never_over_the_brink(steps)
	await others_keep_their_place(steps)
	steps.set_on(false)
	print("Room steps smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

static func world_text() -> String:
	return SeedMaps.join([SmallWorld.rooms_text(),
		SmallWorld._room(BRINK, "A Brink", Vector3i(1, -5, 0), "FIELD", {"east": PIT}),
		SmallWorld._room(PIT, "A Pit", Vector3i(2, -5, 0), "FIELD", {}, [["loadflag", "DEATHTRAP"]])])

func stays_in(steps: RoomSteps) -> void:
	await stand(LANE)
	var from: Vector3 = app.actor.position
	await hold(KEY_W, 8)
	check(steps.about and app.actor.strolling, "Shift and W step about")
	check(RoomOccupants.flat_distance(app.actor.position, from) > 0.2, "the figure moves: %s from %s" % [app.actor.position, from])
	await let_go(KEY_W)
	check(not steps.about and not app.actor.strolling and not app.actor.moving(), "letting go ends it")
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await stand(LANE)
		await hold(code, 1)
		for frame: int in range(150):
			await process_frame
			var view: MapRoomView = app.window.view_of(LANE)
			least_inside = least_inside and steps.on_floor(view, app.actor.global_position)
		check(app.body_view.body_room == LANE, "held against the side, %s stays in the room" % OS.get_keycode_string(code))
		app.input_controller.cancel_holds()
		await settle(2)
	check(least_inside, "the figure never leaves the room's floor")

func leaves_by_the_near_way(steps: RoomSteps) -> void:
	await stand(LANE)
	await hold(KEY_D, 1)
	await await_until(func() -> bool: return steps.door == "east", 5.0, "the east way is pointed out")
	check(app.body_view.body_room == LANE, "still in the room with Shift down")
	await let_go(KEY_D)
	await await_until(func() -> bool: return app.body_view.body_room != LANE, 2.0, "let go at the east way")
	check(app.body_view.body_room == EAST_OF_LANE, "leaves by it: in %s" % app.body_view.body_room)

func cut_off_goes_nowhere(steps: RoomSteps) -> void:
	await stand(LANE)
	await hold(KEY_D, 1)
	await await_until(func() -> bool: return steps.door == "east", 5.0, "the east way again")
	app.input_controller.cancel_holds()
	await settle(4)
	check(not steps.about and app.body_view.body_room == LANE, "the window losing the keyboard walks nobody out")

func never_over_the_brink(steps: RoomSteps) -> void:
	check(BakedRooms.deathtrap(app.catalogue, PIT), "the pit is a deathtrap")
	check(not app.catalogue.known_targets(BRINK, "east").is_empty(), "the brink has a way over it")
	await stand(BRINK)
	await hold(KEY_D, 1)
	for frame: int in range(150):
		await process_frame
		check_quiet(steps.door != "east", "the way into the pit is never offered")
	await let_go(KEY_D)
	await settle(4)
	check(app.body_view.body_room == BRINK, "letting go at the brink stays: in %s" % app.body_view.body_room)

func others_keep_their_place(steps: RoomSteps) -> void:
	await stand(LANE)
	app.link.feed([["Room.Chars.Set", [{"id": GUARD, "name": "a guard", "type": "npc"}]]])
	await settle(60)
	var guard: EntityView = app.occupants.views.get(GUARD)
	check(guard != null, "the guard stands there")
	if guard == null:
		return
	var at: Vector3 = guard.position
	var faced: float = guard.rotation.y
	await hold(KEY_A, 60)
	check(guard.position.is_equal_approx(at) and is_equal_approx(guard.rotation.y, faced), "the guard neither moves nor turns while one walks about")
	app.input_controller.cancel_holds()
	await settle(2)
	steps.heard("a guard")
	await create_timer(1.0).timeout
	var towards: Vector3 = app.actor.position - guard.position
	check(absf(angle_difference(guard.rotation.y, atan2(towards.x, towards.z))) < 0.1, "spoken with, the guard turns to where one stands")

func check_quiet(condition: bool, message: String) -> void:
	if not condition:
		check(false, message)

func stand(room: String) -> void:
	app.navigator.confirm_room(room, true)
	await settle(4)
	app.camera_controller.focus_room()
	app.rig.yaw = 0.0
	app.rig.update_camera()
	app.console.input.release_focus()
	await settle(3)

func hold(code: Key, frames: int) -> void:
	press(KEY_SHIFT, true, false)
	press(code, true, true)
	await settle(frames)

func let_go(code: Key) -> void:
	press(KEY_SHIFT, false, false)
	press(code, false, false)
	await settle(3)

func press(code: Key, down: bool, shift: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.shift_pressed = shift
	Input.parse_input_event(event)
