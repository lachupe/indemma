# tier: map
extends "res://tests/test_support.gd"

# The walking letters in third person (FEAT.292, ThirdPersonKeys), on rooms found by rule (outdoor rooms of the world
# with three or more ways out along the ground, and rooms with a way up or down), never named:
#   - In third person each way out of the body's room carries a letter, and pressing that letter's key walks through
#     it (offline, free travel: the body goes to the room the way leads to), at several turns of the camera,
#     diagonals included.
#   - In the high view, turned or not, there are no letters and W walks north; on the keypad 8 walks north in third
#     person too; with the setting off there are no letters and W walks north.
#   - A typed word is not remapped: "north" typed in third person, turned east, never walks east.
#   - The quarter turn: from a camera turned a little, Turn the view right ends facing the next way exactly, eased.
#
#   ./run.sh --headless --script tests/third_person_keys_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node3D
const YAWS: Array[float] = [0.0, 30.0, 45.0, 50.0, 100.0, 200.0, 300.0]

func key(code: Key, unicode: int, physical: Key = KEY_NONE) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = physical if physical != KEY_NONE else code
	down.unicode = unicode
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	await settle(5)
	var rooms: Array[String] = find_rooms()
	check(rooms.size() >= 4, "the map has outdoor rooms with three ways out and rooms with a way up or down: %s" % [rooms])
	print("third person keys: rooms %s" % [rooms])
	var keys: ThirdPersonKeys = app.camera_controller.third_keys
	check(keys.on, "letters follow the camera as shipped")
	for room: String in rooms:
		for yaw: float in YAWS:
			await letters_walk(room, yaw)
	var room: String = rooms[0]
	var north: String = app.navigator.step_target(room, "north")
	var east: String = app.navigator.step_target(room, "east")
	# The high view, turned by hand: absolute.
	await stand(room, 0.0)
	app.camera_controller.focus_room()
	app.rig.yaw = deg_to_rad(-90.0)
	app.rig.update_camera()
	await settle(3)
	check(letter_node(room) == null, "no letters in the high view")
	await walk(room, KEY_W, 119, KEY_NONE, north, "W in the high view turned east walks north")
	# The keypad in third person.
	await stand(room, -90.0)
	await walk(room, KEY_KP_8, 0, KEY_KP_8, north, "keypad 8 in third person turned east walks north")
	# The setting off.
	keys.on = false
	await stand(room, -90.0)
	check(letter_node(room) == null, "no letters with the setting off")
	await walk(room, KEY_W, 119, KEY_NONE, north, "W with the setting off walks north")
	keys.on = true
	# A typed word.
	await stand(room, -90.0)
	app.commands.run("north")
	await settle(4)
	check(east.is_empty() or app.body_view.current != east or east == north, "a typed north is not turned east: %s" % app.body_view.current)
	# The quarter turn.
	await stand(room, 20.0)
	app.commands.run_bound("#turn right")
	await await_until(func() -> bool: return not keys.turning(), 3.0, "the turn")
	check(is_equal_approx(fposmod(app.rig.yaw, TAU), fposmod(deg_to_rad(-90.0), TAU)), "turned right from 20 degrees left of north: faces east exactly (%.3f)" % app.rig.yaw)
	check(keys.direction("north") == "east", "and W is east")
	app.commands.run_bound("#turn left")
	app.commands.run_bound("#turn left")
	await settle(2)
	await await_until(func() -> bool: return not keys.turning(), 3.0, "the turn")
	check(keys.direction("north") == "north" or keys.direction("north") == "west", "turned left twice ends facing north or west: %s" % keys.direction("north"))
	print("Third person keys smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## The body in `room`, in third person, the camera turned to `yaw` degrees (bearing -yaw).
func stand(room: String, yaw: float) -> void:
	app.navigator.confirm_room(room, true)
	await settle(4)
	if app.camera_controller.mode() != CameraController.THIRD_PERSON:
		app.camera_controller.third_person()
	app.rig.yaw = deg_to_rad(yaw)
	app.rig.update_camera()
	await settle(3)

func letter_node(room: String) -> Node3D:
	var view: MapRoomView = app.window.view_of(room)
	return view.get_node_or_null(ThirdPersonKeys.NODE_NAME) as Node3D if view != null else null

## Each way out of `room` carries a letter at camera turn `yaw`, and that letter walks through it.
func letters_walk(room: String, yaw: float) -> void:
	await stand(room, yaw)
	var view: MapRoomView = app.window.view_of(room)
	var node: Node3D = letter_node(room)
	if not check_ok(view != null and node != null, "%s at %.0f: letters stand at its exits" % [room, yaw]):
		return
	var points: Dictionary = view.get_meta(RoomExits.EXIT_POINTS, {})
	var shown: Dictionary = {}
	for label: Node in node.get_children():
		var at: Vector3 = (label as Node3D).position
		var nearest: String = ""
		for way: String in points:
			if nearest.is_empty() or flat(points[way] - at) < flat(points[nearest] - at):
				nearest = way
		shown[nearest] = (label as Label3D).text
	for way: String in ["north", "east", "south", "west", "up", "down"]:
		if app.catalogue.known_targets(room, way).is_empty() or not points.has(way):
			continue
		check(shown.has(way), "%s at %.0f: the way %s carries a letter: %s" % [room, yaw, way, shown])
	for way: String in shown:
		var target: String = app.navigator.step_target(room, way)
		for letter: String in str(shown[way]).split(" "):
			await stand(room, yaw)
			var code: Key = OS.find_keycode_from_string(letter)
			await walk(room, code, letter.to_lower().unicode_at(0), KEY_NONE, target, "%s at %.0f: %s walks %s" % [room, yaw, letter, way])

func walk(room: String, code: Key, unicode: int, physical: Key, target: String, what: String) -> void:
	app.console.input.release_focus()
	await key(code, unicode, physical)
	await await_until(func() -> bool: return app.body_view.current != room, 2.0, what)
	check(app.body_view.current == target, "%s: in %s, expected %s" % [what, app.body_view.current, target])

func check_ok(condition: bool, message: String) -> bool:
	check(condition, message)
	return condition

static func flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

## Outdoor rooms of the world with at least three ways out along the ground, and rooms with a way up or down, by rule.
func find_rooms() -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var ground: Array[String] = []
	var stairs: Array[String] = []
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		if ground.size() >= 3 and stairs.size() >= 2:
			break
		if not layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD or MapPresentation.is_indoor(catalogue, app.overlay, id):
			continue
		var along: int = 0
		var vertical: bool = false
		var single: bool = true
		for way: String in ["north", "east", "south", "west", "up", "down"]:
			var targets: Array[String] = catalogue.known_targets(id, way)
			single = single and targets.size() <= 1
			if targets.is_empty():
				continue
			if way in ["up", "down"]:
				vertical = true
			else:
				along += 1
		if not single:
			continue
		if along >= 3 and ground.size() < 3:
			ground.append(id)
		elif vertical and along <= 2 and stairs.size() < 2:
			stairs.append(id)
	return ground + stairs
