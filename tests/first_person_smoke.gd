# tier: fast
extends "res://tests/test_support.gd"

# The player's figure walking into each room the way it went and ending with its back to where it
# came from -- across a doorway, or off the stairwell it came up by -- and the first-person view:
# a camera in the figure's eyes that the mouse turns, letters that go the way it faces, walls that
# stay solid and ceilings over rooms that have one, and a clean way back to the map camera; and the pointer held the same
# way in third person with "Mouse turns the camera in third person" ticked (FEAT.307, third_person_mouse()).
#
#   ./run.sh --headless --script tests/first_person_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, unicode: int = 0, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.unicode = unicode
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## Picks a menu item by its label, as a click on it does.
func choose(menu: String, label: String) -> void:
	var popup: PopupMenu = app.hud.menu.popup_of(menu)
	for index: int in range(popup.item_count):
		if popup.get_item_text(index) == label:
			popup.id_pressed.emit(popup.get_item_id(index))
			return
	check(false, "the %s menu has an item '%s'" % [menu, label])

func wait_walk(view: EntityView) -> void:
	for frame: int in range(240):
		if view.motion == null or not view.motion.is_running():
			return
		await process_frame

static func facing_of(view: Node3D) -> Vector3:
	return Vector3(sin(view.rotation.y), 0.0, cos(view.rotation.y))

func snapshot(ids: Array) -> Dictionary:
	var found: Dictionary = {}
	for id: int in ids:
		await wait_walk(app.occupants.views[id])
	await create_timer(EntityView.TURN_SECONDS + 0.2).timeout
	for id: int in ids:
		var view: EntityView = app.occupants.views[id]
		found[id] = [view.position, view.rotation.y]
	return found

func unchanged(before: Dictionary, when: String) -> void:
	var moved: Array[String] = []
	for id: int in before:
		var view: EntityView = app.occupants.views[id]
		if view.moving() or view.position.distance_to(before[id][0]) > 0.05 or absf(angle_difference(before[id][1], view.rotation.y)) > 0.05:
			moved.append("%d %s/%.2f -> %s/%.2f" % [id, before[id][0], before[id][1], view.target_position, view.rotation.y])
	check(moved.is_empty(), "%s: nobody moves or turns: %s" % [when, moved])

func switch_view(which: StringName, before: Dictionary, when: String) -> void:
	app.camera_controller.set_view_mode(which)
	var walking: Array[int] = []
	for id: int in before:
		if app.occupants.views[id].moving():
			walking.append(id)
	check(walking.is_empty(), "%s: nobody sets off walking: %s" % [when, walking])
	await settle(8)
	unchanged(before, when)

func outside_the_eyes(ids: Array) -> int:
	var ahead: Vector3 = app.camera_controller.fps_forward()
	var found: int = 0
	for id: int in ids:
		var towards: Vector3 = app.occupants.views[id].position - app.occupants.viewer
		towards.y = 0.0
		found += 1 if towards.angle_to(ahead) > RoomOccupants.EYES_LIMIT else 0
	return found

func crowd(first: int, names: Array) -> Array:
	var listed: Array = []
	for index: int in range(names.size()):
		listed.append({"id": first + index, "name": names[index], "type": "npc"})
	return listed

func lay_room(size: float, first: int, names: Array) -> Array:
	app.link.feed([["Room.Chars.Set", crowd(first, names)]])
	await settle(5)
	var occupants: RoomOccupants = app.occupants
	var floor: Rect2 = app.walker.floor_rect("5")
	occupants.set_viewer(occupants.viewer, app.body_facing, true, floor.grow(floor.size.x * (size - 1.0) * 0.5), [], app.walker.crowd_look(), false)
	await settle(5)
	return occupants.views.keys()

func nobody_turns_about(size: float, first: int) -> void:
	var names: Array = ["a scholar", "a guard", "a guard", "a cat", "a dog", "a dog", "a smith", "a child", "a horse", "a crow"]
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.rig.yaw = 0.0
	var ids: Array = await lay_room(size, first, names)
	await create_timer(60.0 if size < 2.0 else 10.0).timeout
	check(ids.size() == names.size(), "the room's people are drawn: %d" % ids.size())
	var stood: Dictionary = await snapshot(ids)
	await snap("MAPEDIT.1769-floor%d-1-high-before" % int(size))
	var looked: Vector3 = app.body_facing
	await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes from the high view, floor %s" % size)
	await snap("MAPEDIT.1769-floor%d-2-first-person" % int(size))
	check(app.camera_controller.fps_forward().dot(looked) > 0.99, "the eyes open the way the character faces: %s, %s" % [app.camera_controller.fps_forward(), looked])
	check(outside_the_eyes(ids) > 0, "somebody stands beside the player, outside the picture")
	await switch_view(CameraController.HIGH_VIEW, stood, "back to the high view, floor %s" % size)
	await snap("MAPEDIT.1769-floor%d-3-high-after" % int(size))
	for turn: float in [PI * 0.5, PI]:
		app.camera_controller.set_view_mode(CameraController.THIRD_PERSON)
		app.rig.yaw = atan2(-looked.x, -looked.z) + turn
		app.rig.update_camera()
		await settle(2)
		await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes turned %.2f, floor %s" % [turn, size])
		check(outside_the_eyes(ids) > names.size() / 2, "turned %.2f, most stand out of the picture: %d" % [turn, outside_the_eyes(ids)])
		await switch_view(CameraController.THIRD_PERSON, stood, "out of the eyes turned %.2f, floor %s" % [turn, size])
	await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes again, floor %s" % size)
	var newcomer: int = first + 50
	app.link.feed([["Room.Chars.Add", {"id": newcomer, "name": "a dog", "type": "npc"}]])
	await settle(5)
	await wait_walk(app.occupants.views[newcomer])
	unchanged(stood, "someone arrives while in first person, floor %s" % size)
	var towards: Vector3 = app.occupants.views[newcomer].position - app.occupants.viewer
	towards.y = 0.0
	check(towards.angle_to(app.camera_controller.fps_forward()) <= RoomOccupants.EYES_LIMIT, "and takes a place the eyes see: %s" % towards)
	var gone: int = first + 1
	stood.erase(gone)
	app.link.feed([["Room.Chars.Remove", gone]])
	await settle(5)
	unchanged(stood, "someone leaves while in first person, floor %s" % size)
	stood.merge(await snapshot([newcomer]))
	app.link.feed([["Room.Chars.Add", {"id": newcomer + 1, "name": "a beggar", "type": "npc"}]])
	await settle(5)
	await wait_walk(app.occupants.views[newcomer + 1])
	unchanged(stood, "another arrives, floor %s" % size)
	await switch_view(CameraController.HIGH_VIEW, stood, "out again after the arrivals, floor %s" % size)
	app.link.feed([["Room.Chars.Add", {"id": newcomer + 2, "name": "a peddler", "type": "npc"}]])
	await settle(5)
	unchanged(stood, "someone arrives back in the high view, floor %s" % size)
	app.link.feed([["Room.Chars.Set", []]])
	await settle(3)

func one_kind_keeps_its_own_places() -> void:
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.rig.yaw = 0.0
	var ids: Array = await lay_room(1.0, 500, ["a guard", "a guard", "a man from bree", "a woman from bree", "a child from bree"])
	var stood: Dictionary = await snapshot(ids)
	await switch_view(CameraController.FIRST_PERSON, stood, "two guards and three of bree, into the eyes")
	app.link.feed([["Room.Chars.Add", {"id": 550, "name": "a guard", "type": "npc"}]])
	await settle(5)
	await wait_walk(app.occupants.views[550])
	unchanged(stood, "a third guard arrives, and the two keep their own places")
	stood.merge(await snapshot([550]))
	await switch_view(CameraController.HIGH_VIEW, stood, "and out again")
	app.link.feed([["Room.Chars.Add", {"id": 551, "name": "a man from bree", "type": "npc"}]])
	await settle(5)
	unchanged(stood, "a fourth of bree arrives in the high view")
	app.link.feed([["Room.Chars.Set", []]])
	await settle(3)

func fight_keeps_still() -> void:
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	var ids: Array = await lay_room(1.0, 300, ["an orc", "a soldier", "a cat", "a child"])
	app.link.feed([["Room.Chars.Update", {"id": 300, "fighting": 301}], ["Room.Chars.Update", {"id": 301, "fighting": 300}]])
	await settle(5)
	var stood: Dictionary = await snapshot(ids)
	await snap("MAPEDIT.1769-fight-1-high-before")
	await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes in a fight")
	await snap("MAPEDIT.1769-fight-2-first-person")
	app.link.feed([["Room.Chars.Add", {"id": 350, "name": "a dog", "type": "npc"}]])
	await settle(5)
	await wait_walk(app.occupants.views[350])
	unchanged(stood, "someone arrives by a fight while in first person")
	await switch_view(CameraController.HIGH_VIEW, stood, "out of the eyes in a fight")
	await snap("MAPEDIT.1769-fight-3-high-after")
	app.link.feed([["Room.Chars.Set", []]])
	await settle(3)

func fight_keeps_its_lines() -> void:
	var faced: Vector3 = app.body_facing
	for by_player: bool in [true, false]:
		app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
		app.rig.yaw = 0.0
		app.body_facing = Vector3(-1.0, 0.0, 0.0)
		var ids: Array = await lay_room(1.0, 600, ["an orc", "a soldier", "a cat"])
		app.link.feed([["Room.Chars.Update", {"id": 600, "fighting": "you" if by_player else 601}]])
		await settle(5)
		var stood: Dictionary = await snapshot(ids)
		var axis: Vector3 = app.occupants.field.axis
		check(app.occupants.field.by_player == by_player, "whose fight it is: %s" % by_player)
		app.camera_controller.set_view_mode(CameraController.THIRD_PERSON)
		app.rig.yaw += 0.6
		app.rig.update_camera()
		await settle(2)
		await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes in a fight, the player's: %s" % by_player)
		var steps: Array = [["Room.Chars.Remove", 602]]
		if not by_player:
			steps.push_front(["Room.Chars.Add", {"id": 650, "name": "an orc", "type": "npc", "fighting": 601}])
		for step: Array in steps:
			app.link.feed([step])
			await settle(5)
			check(app.occupants.field != null and app.occupants.field.axis.is_equal_approx(axis),
				"the lines stay as they ran after %s, the player's: %s: %s, %s" % [step[0], by_player, app.occupants.field.axis if app.occupants.field != null else Vector3.ZERO, axis])
		app.link.feed([["Room.Chars.Set", []]])
		await settle(3)
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.body_facing = faced
	await settle(2)

func inside_the_camera_steps_aside() -> void:
	var ids: Array = await lay_room(1.0, 400, ["a cat", "a child", "a dog"])
	var stood: Dictionary = await snapshot(ids)
	var occupants: RoomOccupants = app.occupants
	occupants.viewer = occupants.views[400].position + Vector3(0.1, 0.0, 0.0)
	var faced: float = occupants.views[400].rotation.y
	stood.erase(400)
	app.camera_controller.set_view_mode(CameraController.FIRST_PERSON)
	await settle(3)
	var view: EntityView = occupants.views[400]
	await wait_walk(view)
	check(RoomOccupants.flat_distance(view.position, occupants.viewer) >= RoomOccupants.BODY_HALF_WIDTH,
		"who stands in the camera steps aside: %s from %s" % [view.position, occupants.viewer])
	check(absf(angle_difference(faced, view.rotation.y)) < 0.05, "without turning: %f %f" % [faced, view.rotation.y])
	unchanged(stood, "and only that one")
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.link.feed([["Room.Chars.Set", []]])
	await settle(3)

func free_click(press: InputEventMouseButton, spot: Vector2) -> void:
	var free_press: InputEventMouseButton = press.duplicate()
	free_press.position = root.get_final_transform() * spot
	free_press.global_position = free_press.position
	Input.parse_input_event(free_press)
	await settle(1)
	var free_release: InputEventMouseButton = free_press.duplicate()
	free_release.pressed = false
	Input.parse_input_event(free_release)
	await settle(2)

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
	if not await SmallWorld.load_into(self, app):
		return
	app.navigator.confirm_room("1", true)
	await settle(5)

	var actor: EntityView = app.actor
	app.navigator.confirm_room("5")
	check(is_equal_approx(app.timing.duration, MovementTiming.STEP_SECONDS), "a step on its own takes a third of a second: %f" % app.timing.duration)
	check(actor.motion != null and actor.motion.is_running(), "and is walked, not jumped")
	var going := Vector3.ZERO
	var faced: bool = false
	while actor.motion != null and actor.motion.is_running() and not faced:
		var from: Vector3 = actor.position
		await process_frame
		going = actor.position - from
		going.y = 0.0
		faced = going.length() > 0.0 and facing_of(actor).dot(going.normalized()) > 0.95
	check(faced, "the figure turns to face the way it is going while it walks: %s going %s" % [facing_of(actor), going])
	var east := Vector3(1, 0, 0)
	await wait_walk(actor)
	check(actor.position.distance_to(app.walker.player_spot("5", "west")) < 0.05, "and ends on the west side of the middle, where it came in")
	check(facing_of(actor).dot(east) > 0.95, "standing with its back to the west, where it came from")

	app.link.feed([["Room.Chars.Set", [{"id": 31, "name": "a scholar", "type": "npc"},
		{"id": 32, "name": "a guard", "type": "npc"}, {"id": 33, "name": "a cat", "type": "npc"},
		{"id": 34, "name": "a dog", "type": "npc"}]]])
	await settle(2)
	var stand: Vector3 = app.walker.player_spot("5", "west")
	var floor: Rect2 = app.walker.floor_rect("5")
	check(app.occupants.views.size() == 4, "the room's four are drawn")
	for id: int in app.occupants.views:
		var view: EntityView = app.occupants.views[id]
		var offset: Vector3 = view.position - stand
		offset.y = 0.0
		check(offset.dot(east) > 1.0, "%d stands ahead of the player: %s" % [id, offset])
		check(facing_of(view).dot(-offset.normalized()) > 0.9, "%d faces the player" % id)
		check(floor.has_point(Vector2(view.global_position.x, view.global_position.z)), "%d is inside the room: %s, its floor %s" % [id, view.global_position, floor])
	app.link.feed([["Room.Chars.Set", []]])
	await nobody_turns_about(1.0, 100)
	await nobody_turns_about(3.0, 200)
	await one_kind_keeps_its_own_places()
	await fight_keeps_still()
	await fight_keeps_its_lines()
	await inside_the_camera_steps_aside()

	app.navigator.confirm_room(SmallWorld.HALL, true)
	await settle(2)
	app.navigator.confirm_room(SmallWorld.UPPER_ROOM)
	var stair: Vector3 = app.walker.stair_point(SmallWorld.UPPER_ROOM, "down")
	check(stair != app.window.spot(SmallWorld.UPPER_ROOM, "player"), "the room above has a way down to arrive by")
	var off_stair: Vector3 = app.walker.player_spot(SmallWorld.UPPER_ROOM, "down")
	check(app.walker.stairwell_box(SmallWorld.UPPER_ROOM, "down").grow(0.3).has_point(actor.position) and actor.position.y < app.window.center(SmallWorld.UPPER_ROOM).y - 0.5,
		"the figure comes up out of the stairwell: %s in %s" % [actor.position, app.walker.stairwell_box(SmallWorld.UPPER_ROOM, "down")])
	check(actor.target_position.distance_to(off_stair) < 0.01 and off_stair.distance_to(stair) > 1.0,
		"and walks a step off it, into the room")
	await wait_walk(actor)
	var away: Vector3 = off_stair - stair
	away.y = 0.0
	check(away.length() < 0.01 or facing_of(actor).dot(away.normalized()) > 0.9, "with its back to the stair")
	var turned: float = actor.rotation.y
	app.navigator.confirm_room("1", true)
	await settle(2)
	check(is_equal_approx(actor.rotation.y, turned) and actor.position.distance_to(app.window.spot("1", "player")) < 0.01,
		"a relocation puts the figure in its place without turning it")

	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_ROUTE)
	app.camera_controller.focus_room()
	await settle(2)
	var base: float = app.rig.camera.size
	for step: int in range(6):
		app.navigator.confirm_room("5" if step % 2 == 0 else "1")
		await create_timer(0.15).timeout
	await create_timer(0.3).timeout
	check(app.rig.camera.size > base * 1.2 and app.rig.camera.size < TravelZoom.MAX_SIZE * 0.75,
		"pacing between two rooms takes the camera out to frame the two: %f" % app.rig.camera.size)
	var between: Vector3 = app.window.center("1").lerp(app.window.center("5"), 0.5)
	var looking: Vector3 = app.rig.look_point()
	check(Vector2(looking.x - between.x, looking.z - between.z).length() < 3.0, "and the view settles between them: %s, %s" % [looking, between])
	await create_timer(TravelZoom.HOLD_MS / 1000.0 + 1.2).timeout
	check(app.rig.camera.size < base * 1.15, "and once the moves stop it comes back to the one room: %f" % app.rig.camera.size)
	app.camera_controller.set_high_moving_camera(CameraController.HIGH_MOVING_DEFAULT)
	app.navigator.confirm_room("1", true)
	await settle(2)

	var walls: bool = app.window.transparent_walls
	app.rig.yaw = 0.7
	app.rig.pitch = 1.05
	app.rig.update_camera()
	app.link.feed([["Room.Chars.Set", [{"id": 51, "name": "a scholar", "type": "npc"},
		{"id": 52, "name": "a guard", "type": "npc"}, {"id": 53, "name": "a cat", "type": "npc"},
		{"id": 54, "name": "a guard", "type": "npc"}, {"id": 55, "name": "a dog", "type": "npc"}]]])
	await settle(2)
	await settle(5)
	var stood: Dictionary = await snapshot(app.occupants.views.keys())
	await switch_view(CameraController.FIRST_PERSON, stood, "into the eyes by V")
	var fps: FirstPersonView = app.fps
	app.link.feed([["Room.Chars.Set", []]])
	check(app.first_person and fps.camera.current, "the first-person camera takes over")
	check(root.get_camera_3d() == fps.camera, "and is the one drawing the world")
	var mark: Crosshair = app.hud.crosshair
	check(mark.visible and mark.active and mark.get_rect().get_center().distance_to(root.get_visible_rect().size * 0.5) < 1.0,
		"a crosshair marks the middle of the window, where the camera looks: %s" % mark.get_rect())
	check(not app.window.transparent_walls, "walls stay solid: there is nothing to cut away from inside")
	check(actor.get_children().all(func(child: Node) -> bool: return not (child is Node3D) or not (child as Node3D).visible),
		"the figure the camera rides in is not drawn")
	check(fps.camera.global_position.distance_to(actor.global_position + Vector3.UP * FirstPersonView.EYE) < 1.0,
		"the camera is at the figure's eyes")
	var map_size: float = app.rig.camera.size
	var fov: float = fps.camera.fov
	for step: int in range(6):
		app.navigator.confirm_room("5" if step % 2 == 0 else "1")
		await create_timer(0.15).timeout
	await create_timer(0.6).timeout
	check(is_equal_approx(fps.camera.fov, fov) and is_equal_approx(app.rig.camera.size, map_size),
		"moving fast in the first-person view zooms nothing: %f %f" % [fps.camera.fov, app.rig.camera.size])
	app.navigator.confirm_room("1", true)
	await settle(2)

	fps.yaw = -PI * 0.5
	fps.orient()
	check(fps.facing() == "east", "turned right a quarter, the view faces east")
	check(fps.relative("north") == "east" and fps.relative("south") == "west" and fps.relative("west") == "north"
		and fps.relative("east") == "south" and fps.relative("up") == "up", "W, S, A and D are ahead, behind, left and right")
	await key(KEY_W, 119)
	check(app.body_view.current == "5", "W walks ahead, east: %s" % app.body_view.current)
	await key(KEY_S, 115)
	check(app.body_view.current == "1", "S walks back, west: %s" % app.body_view.current)
	fps.yaw = 0.0
	fps.orient()
	await key(KEY_D, 100)
	check(app.body_view.current == "5", "facing north, D walks to the right, east: %s" % app.body_view.current)
	await key(KEY_A, 97)
	check(app.body_view.current == "1", "and A to the left, west: %s" % app.body_view.current)
	await key(KEY_E, 101)
	check(app.body_view.current == "69", "E is up: %s" % app.body_view.current)
	await key(KEY_Q, 113)
	check(app.body_view.current == "1", "and Q down: %s" % app.body_view.current)

	var has_way := func(id: String, way: String) -> bool:
		return app.catalogue.room_table.exit_of(id, way).get("flags", []).has("EXIT")
	app.navigator.confirm_room(SmallWorld.HALL, true)
	await wait_walk(actor)
	await settle(30)
	var roofed: MapRoomView = app.window.view_of(SmallWorld.HALL)
	check(roofed != null and roofed.sky != SkyRule.OPEN and roofed.ceiling != null and roofed.ceiling.visible, "a roofed or underground room has a ceiling")
	check(has_way.call(SmallWorld.HALL, "up") and has_way.call(SmallWorld.UPPER_ROOM, "down"), "fpsvertical: the hall has a way up, and the room above a way down")
	fps.yaw = -PI * 0.5
	fps.pitch = 1.2
	fps.orient()
	check(app.camera_controller.fps_direction("north") == "up", "fpsvertical: looking steeply up, W is up: %s" % app.camera_controller.fps_direction("north"))
	check(app.camera_controller.fps_direction("west") == fps.relative("west") and app.camera_controller.fps_direction("east") == fps.relative("east"),
		"fpsvertical: and A and D keep their compass")
	check(app.camera_controller.fps_direction("south") == ("down" if has_way.call(SmallWorld.HALL, "down") else fps.relative("south")),
		"fpsvertical: and S is down only where the room has a way down: %s" % app.camera_controller.fps_direction("south"))
	await key(KEY_W, 119)
	check(app.body_view.current == SmallWorld.UPPER_ROOM, "fpsvertical: W looking steeply up climbs: %s" % app.body_view.current)
	await wait_walk(actor)
	await settle(30)
	var well: AABB = app.walker.stairwell_box(SmallWorld.UPPER_ROOM, "down")
	check(well.has_volume(), "fpsvertical: the room above has a stairwell to look at")
	var rim: Vector3 = well.get_center()
	rim.y = well.end.y - 1.0
	var towards_well: Vector3 = rim - fps.camera.global_position
	fps.yaw = atan2(-towards_well.x, -towards_well.z)
	fps.pitch = atan2(towards_well.y, Vector2(towards_well.x, towards_well.z).length())
	fps.orient()
	check(absf(fps.pitch) < FirstPersonView.STEEP_PITCH, "fpsvertical: the way down is looked at, not steeply: %f" % fps.pitch)
	check(fps.looked_at({"down": well}) == "down", "fpsvertical: the crosshair is on the way down")
	check(app.camera_controller.fps_direction("south") == ("up" if has_way.call(SmallWorld.UPPER_ROOM, "up") else fps.relative("south")),
		"fpsvertical: S looking at the way down is up only where the room has one: %s" % app.camera_controller.fps_direction("south"))
	await key(KEY_W, 119)
	check(app.body_view.current == SmallWorld.HALL, "fpsvertical: W looking at the way down goes down: %s" % app.body_view.current)
	await wait_walk(actor)
	await settle(30)
	fps.pitch = -1.2
	fps.orient()
	await key(KEY_S, 115)
	check(app.body_view.current == SmallWorld.UPPER_ROOM, "fpsvertical: S looking steeply down climbs, the way behind: %s" % app.body_view.current)
	await wait_walk(actor)
	await settle(30)
	fps.pitch = 1.2
	fps.orient()
	await key(KEY_S, 115)
	check(app.body_view.current == SmallWorld.HALL, "fpsvertical: S looking steeply up goes down: %s" % app.body_view.current)
	await wait_walk(actor)
	await settle(30)
	app.navigator.confirm_room("5")
	await wait_walk(actor)
	await settle(30)
	var open: MapRoomView = app.window.view_of("5")
	check(open != null and open.sky == SkyRule.OPEN and open.ceiling == null, "a room under the open sky has none")
	check(not has_way.call("5", "up") and not has_way.call("5", "down"), "fpsvertical: room 5 has no way up or down")
	fps.yaw = -PI * 0.5
	for steep: float in [1.2, -1.2]:
		fps.pitch = steep
		fps.orient()
		check(app.camera_controller.fps_direction("north") == "east" and app.camera_controller.fps_direction("south") == "west",
			"fpsvertical: with no way up or down, W and S keep their compass at %f: %s %s" % [
				steep, app.camera_controller.fps_direction("north"), app.camera_controller.fps_direction("south")])
	await key(KEY_S, 115)
	check(app.body_view.current == "1", "fpsvertical: and S walks back west: %s" % app.body_view.current)
	fps.pitch = -0.1
	fps.orient()

	app.link.feed([["Room.Chars.Set", [{"id": 41, "name": "a scholar", "type": "npc"}]]])
	await wait_walk(actor)
	await settle(30)
	var scholar: EntityView = app.occupants.view_of(41)
	var towards: Vector3 = scholar.global_position - fps.camera.global_position
	fps.yaw = atan2(-towards.x, -towards.z)
	fps.pitch = 0.0
	fps.orient()
	app.camera_controller.look.set_looking(true)
	await settle(2)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var aside: Vector2 = root.get_visible_rect().size * 0.5 - Vector2(200.0, 0.0)
	check(app.occupants.pick(aside, fps.camera) < 0 and app.combat.targets.shown_id() != 41,
		"nobody stands where the pointer is, and the scholar is not picked yet: %d" % app.combat.targets.shown_id())
	press.position = root.get_final_transform() * aside
	press.global_position = press.position
	Input.parse_input_event(press)
	await settle(1)
	var release: InputEventMouseButton = press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await settle(2)
	check(app.combat.targets.shown_id() == 41, "a click picks the figure under the crosshair, not under the pointer: %d" % app.combat.targets.shown_id())
	app.combat.targets.show(-1)
	app.examine_popup.close()
	await key(KEY_ESCAPE)
	check(not app.camera_controller.look.looking, "Escape frees the pointer")
	var centre: Vector2 = root.get_visible_rect().size * 0.5
	for spot: Array in [[aside, -1, "where nobody stands"], [centre, 41, "on the scholar"]]:
		await free_click(press, spot[0])
		check(app.combat.targets.shown_id() == int(spot[1]) and not app.camera_controller.look.looking and app.first_person,
			"with the pointer free a left click %s picks what is under the pointer and leaves the pointer free: %d" % [
				spot[2], app.combat.targets.shown_id()])
	app.examine_popup.close()
	var hold := InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_RIGHT
	hold.button_mask = MOUSE_BUTTON_MASK_RIGHT
	hold.pressed = true
	hold.position = root.get_final_transform() * aside
	hold.global_position = hold.position
	Input.parse_input_event(hold)
	await settle(1)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(20.0, 0.0)
	drag.position = hold.position + drag.relative
	drag.global_position = drag.position
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(drag)
	await settle(2)
	check(not app.camera_controller.look.looking, "a right drag with the pointer free leaves it free")
	var hold_up: InputEventMouseButton = hold.duplicate()
	hold_up.pressed = false
	hold_up.button_mask = 0
	Input.parse_input_event(hold_up)
	await settle(2)
	check(not app.camera_controller.look.looking, "and letting go keeps it free")
	check(not app.thing_card.up() and not app.thing_card.examine_popup.up(), "a press outside the card puts it away")
	app.room_context.hide()
	await free_click(press, centre)
	check(app.thing_card.examine_popup.up() and not app.thing_card.up(), "a click on a figure with the pointer free opens its details dialog")
	await key(KEY_ESCAPE)
	check(not app.thing_card.examine_popup.up() and not app.camera_controller.look.looking, "Escape closes the dialog first and leaves the pointer free")
	await key(KEY_ESCAPE)
	check(app.camera_controller.look.looking, "Escape again takes the pointer back for looking")
	app.link.feed([["Room.Chars.Set", []]])
	await settle(2)

	fps.yaw = 0.0
	app.camera_controller.look.set_looking(true)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(200, 0)
	Input.parse_input_event(motion)
	await settle(2)
	check(fps.yaw < -0.5, "moving the mouse right turns the view right: %f" % fps.yaw)
	await key(KEY_ESCAPE)
	check(not app.camera_controller.look.looking, "Escape frees the pointer")
	check(mark.visible and not mark.active and mark.modulate.a < 1.0, "and the crosshair stays, faint, while it is free")
	fps.yaw = -PI * 0.5
	await settle(2)
	var arrow: PackedVector2Array = app.hud.minimap.view_arrow()
	var here: Vector2 = app.hud.minimap.square(app.body_view.current).get_center()
	check(is_equal_approx(app.hud.minimap.heading, PI * 0.5) and arrow.size() == 3 and arrow[0].x > here.x
		and absf(arrow[0].y - here.y) < 0.01, "the minimap's arrow points east while the eyes look east: %s" % [arrow])
	fps.yaw = 0.0
	await settle(2)
	check(is_equal_approx(app.hud.minimap.heading, 0.0) and app.hud.minimap.view_arrow()[0].y < here.y,
		"and north, up, when they look north")
	app.camera_controller.look.set_looking(true)
	await settle(2)
	await key(KEY_M, 109)
	check(app.hud.map_large and not app.camera_controller.look.looking, "M opens the large map and lets the pointer go, to drag and click it")
	check(app.hud.minimap.mouse_filter == Control.MOUSE_FILTER_STOP, "which the map takes")
	check(not is_nan(app.hud.minimap.heading), "the arrow still says which way the eyes look")
	app.camera_controller.look.set_looking(true)
	await settle(2)
	check(not app.camera_controller.look.looking, "nothing takes the pointer for the eyes while the map is up")
	var edge := InputEventMouseButton.new()
	edge.button_index = MOUSE_BUTTON_LEFT
	edge.pressed = true
	edge.position = root.get_final_transform() * Vector2(Hud.MARGIN * 0.5, root.get_visible_rect().size.y * 0.4)
	edge.global_position = edge.position
	Input.parse_input_event(edge)
	await settle(1)
	var edge_up: InputEventMouseButton = edge.duplicate()
	edge_up.pressed = false
	Input.parse_input_event(edge_up)
	await settle(2)
	check(not app.camera_controller.look.looking and app.hud.map_large, "not even a click on the world beside it")
	await key(KEY_M, 109)
	check(not app.hud.map_large and app.camera_controller.look.looking, "M again closes it and gives the pointer back to the eyes")
	await key(KEY_M, 109)
	await key(KEY_ESCAPE)
	check(not app.hud.map_large and app.camera_controller.look.looking, "so does Escape")
	app.camera_controller.look.set_looking(false)
	await key(KEY_M, 109)
	await key(KEY_M, 109)
	check(not app.camera_controller.look.looking, "opened with the pointer free, it leaves the pointer free")
	fps.yaw = 0.0
	var looking_at: float = fps.yaw
	await key(KEY_H, 104)
	check(is_equal_approx(fps.yaw, looking_at), "H is no longer a key for facing north: %f" % fps.yaw)
	choose("Minimap/View", "Face north")
	check(is_equal_approx(fps.yaw, 0.0), "Map > Face north faces north out of the character's eyes: %f" % fps.yaw)

	await key(KEY_V, 118)
	check(not app.first_person and app.rig.camera.current, "V goes back to the map camera")
	check(not mark.visible, "the crosshair goes with the first-person view")
	check(is_nan(app.hud.minimap.heading) and app.hud.minimap.view_arrow().is_empty(), "and so does the minimap's arrow")
	await settle(10)
	check(absf(app.rig.camera.size - map_size) < 0.5,
		"at the zoom it had, not taken out by the steps walked in first person: %f" % app.rig.camera.size)
	check(is_equal_approx(app.rig.yaw, 0.7) and is_equal_approx(app.rig.pitch, 1.05),
		"and at the angle it had before: %f, %f" % [app.rig.yaw, app.rig.pitch])
	check(app.window.transparent_walls == walls, "walls are see-through again where they were")
	check(actor.get_children().any(func(child: Node) -> bool: return child is Node3D and (child as Node3D).visible),
		"and the figure is drawn again")
	var outside: String = app.body_view.current
	app.navigator.confirm_room(SmallWorld.HALL, true)
	await settle(5)
	roofed = app.window.view_of(SmallWorld.HALL)
	check(roofed != null and (roofed.ceiling == null or not roofed.ceiling.visible), "ceilings are gone")
	app.navigator.confirm_room(outside, true)
	await settle(5)
	await key(KEY_V, 86, true)
	check(app.first_person, "and Shift+V takes the eyes again")
	app.camera_controller.fps_map_angle.clear()
	fps.yaw = -1.2
	await key(KEY_V, 118)
	check(not app.first_person and is_equal_approx(app.rig.yaw, 0.0), "with no angle kept, the map faces north: %f" % app.rig.yaw)
	await key(KEY_V, 86, true)
	check(app.first_person, "and Shift+V takes the eyes once more")
	app.camera_controller.focus_room()
	check(not app.first_person, "the high view is a map view")
	await key(KEY_M, 109)
	await key(KEY_V, 86, true)
	check(app.first_person and not app.camera_controller.look.looking, "the eyes taken with the large map up leave it the pointer")
	await key(KEY_M, 109)
	check(app.camera_controller.look.looking, "and take it when it closes")
	app.camera_controller.focus_room()
	await third_person_mouse()

	if failed:
		end_test(1)
		return
	print("PASS: the figure walks each step and ends with its back to where it came from, and the first-person view looks, walks and gives the map back")
	end_test(0)

func third_person_mouse() -> void:
	var controller: CameraController = app.camera_controller
	controller.load_settings({})
	check(controller.third_mouse_look, "as shipped (a settings file that names nothing) the mouse turns the camera in third person")
	controller.load_settings({"third_mouse_look": false})
	check(controller.third_mouse_look and not controller.saved_settings().has(CameraController.THIRD_MOUSE_KEY),
		"a settings file an older build wrote with the old default off still follows the mouse, and saving keeps no choice")
	controller.set_third_mouse_look(false)
	controller.load_settings(controller.saved_settings())
	check(not controller.third_mouse_look, "a player's own unticking is kept across a save")
	controller.third_person()
	await settle(2)
	check(not app.camera_controller.look.looking, "unticked, third person leaves the pointer free")
	controller.set_third_mouse_look(true)
	await settle(1)
	check(app.camera_controller.look.looking and app.hud.crosshair.visible, "ticked, third person holds the pointer, with the mark in the middle")
	var yaw: float = app.rig.yaw
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(40.0, 0.0)
	Input.parse_input_event(motion)
	await settle(2)
	check(not is_equal_approx(app.rig.yaw, yaw), "a mouse move with no button turns the camera: %f -> %f" % [yaw, app.rig.yaw])
	await key(KEY_ESCAPE)
	check(not app.camera_controller.look.looking and controller.mode() == CameraController.THIRD_PERSON, "Escape frees the pointer, still in third person")
	yaw = app.rig.yaw
	Input.parse_input_event(motion)
	await settle(2)
	check(is_equal_approx(app.rig.yaw, yaw), "with the pointer free a mouse move turns nothing")
	await key(KEY_ESCAPE)
	check(app.camera_controller.look.looking, "Escape again takes it back")
	await key(KEY_M, 109)
	check(app.hud.map_large and not app.camera_controller.look.looking, "the large map takes the pointer in third person")
	await key(KEY_ESCAPE)
	check(not app.hud.map_large and app.camera_controller.look.looking, "and closing it gives the pointer back")
	controller.focus_room()
	await settle(2)
	check(not app.camera_controller.look.looking and not app.hud.crosshair.visible, "the high view never holds the pointer")
	controller.third_person()
	await settle(2)
	check(app.camera_controller.look.looking, "back in third person it is held again")
	controller.set_third_mouse_look(false)
	await settle(1)
	check(not app.camera_controller.look.looking and not app.hud.crosshair.visible, "unticked, the pointer is free at once")
	app.rig.yaw += 1.0
	app.rig.update_camera()
	await settle(2)
	var ahead: Vector3 = -app.rig.camera.global_basis.z
	var seen: float = fposmod(atan2(ahead.x, -ahead.z), TAU)
	check(is_equal_approx(app.hud.minimap.heading, seen) and app.hud.minimap.view_arrow().size() == 3,
		"in third person the minimap points where the camera looks: %f, the camera %f" % [app.hud.minimap.heading, seen])
	await snap("MAPEDIT.1796-third-person-a")
	app.rig.yaw += 1.6
	app.rig.update_camera()
	await settle(2)
	await snap("MAPEDIT.1796-third-person-b-turned")
	controller.focus_room()
	await settle(3)
	check(is_nan(app.hud.minimap.heading), "and the high view shows no looking direction")
