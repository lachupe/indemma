# tier: fast
extends "res://tests/test_support.gd"

# The Alt ghost under the first-person W/S rule (TODO 7.2). With a session attached and this client
# driving it, Alt with a movement key sends a ghost ahead while the body stays and nothing goes to
# MUME. In the first-person view the letters go the way the eyes face, and W and S climb where the
# eyes look steeply up or down and the room has that way; the keypad keeps its fixed compass. The
# ghost's letters follow the same rules, read in the room the ghost stands in, not the body's.
#
#   ./run.sh --headless --script tests/ghost_look_smoke.gd
#
# Headless and self-contained: a small synthetic map, a link that records what would be sent, and
# the explorer scene built around them.

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func link_rooms(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]}

## A press and its release, Alt held with it or not.
func send(code: Key, alt_held: bool) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.alt_pressed = alt_held
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## Alt on its own, held or let go.
func alt(held: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ALT
	key.physical_keycode = KEY_ALT
	key.alt_pressed = held
	key.pressed = held
	Input.parse_input_event(key)
	await settle(2)

## The eyes turned to a yaw and a pitch.
func look(yaw: float, pitch: float) -> void:
	app.fps.yaw = yaw
	app.fps.pitch = pitch
	app.fps.orient()

func run() -> void:
	# Room 1, where the body stands, has ways east, north and west and a way up, but none down.
	# Room 4 over it has a way down and a room beside it (so it is a storey, not a perch).
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(0, 1, 0))
	add_room(map, "4", Vector3i(0, 0, 1))
	add_room(map, "5", Vector3i(-1, 0, 0))
	add_room(map, "6", Vector3i(1, 0, 1))
	for pair: Array in [["1", "east", "2"], ["2", "west", "1"], ["1", "north", "3"], ["3", "south", "1"],
			["1", "west", "5"], ["5", "east", "1"], ["1", "up", "4"], ["4", "down", "1"], ["4", "east", "6"], ["6", "west", "4"]]:
		link_rooms(map, pair[0], pair[1], pair[2])
	var overlay := MapOverlay.new()

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	# The explorer's own link was never added to the tree; it is replaced before it is.
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	app.catalogue = map
	app.overlay = overlay
	bake_made_up(map, overlay)
	app.window.configure(map, overlay, "1")
	app.session_controller.on_link_state("connected")
	app.session_controller.on_remote_position({"serverId": 1001, "name": "Room 1"})
	await settle(30)
	check(app.body_view.current == "1" and app.body_view.body_room == "1" and app.body_view.body_confirmed, "MMapper puts the body in room 1: %s" % app.body_view.current)
	app.camera_controller.set_first_person(true)
	await settle(5)
	check(app.first_person, "The first-person view is on")

	# Facing east, level: W is east, S is west, and the keypad's 8 is still north.
	look(-PI * 0.5, -0.1)
	check(app.camera_controller.fps_direction("north") == "east" and app.camera_controller.fps_direction("south") == "west",
		"Facing east and looking level, W is east and S west: %s %s" % [app.camera_controller.fps_direction("north"), app.camera_controller.fps_direction("south")])
	await alt(true)
	await send(KEY_W, true)
	check(app.body_view.peeking and app.body_view.current == "2", "Alt+W facing east sends the ghost east, not north: %s" % app.body_view.current)
	check(app.body_view.body_room == "1" and link.sent.is_empty(), "the body stays, and nothing is sent to MUME: %s" % str(link.sent))
	await send(KEY_S, true)
	check(app.body_view.current == "1", "Alt+S brings the ghost back west, behind the eyes: %s" % app.body_view.current)
	await send(KEY_KP_8, true)
	check(app.body_view.current == "3", "Alt with the keypad's 8 keeps the compass: the ghost goes north while the eyes face east: %s" % app.body_view.current)
	await send(KEY_KP_2, true)
	check(app.body_view.current == "1", "and the keypad's 2 back south: %s" % app.body_view.current)

	# Looking steeply up in room 1, which has a way up: Alt+W climbs.
	look(-PI * 0.5, 1.2)
	await send(KEY_W, true)
	check(app.body_view.current == "4", "Alt+W looking steeply up sends the ghost up: %s" % app.body_view.current)
	check(app.body_view.body_room == "1" and link.sent.is_empty(), "with the body left below and nothing sent: %s" % str(link.sent))
	# In room 4, still looking steeply up: S is down, since the ghost's room has a way down. Read in
	# the body's room, which has none, it would be west, to room 5.
	await send(KEY_S, true)
	check(app.body_view.current == "1", "Alt+S looking steeply up takes the ghost down the way the ghost's room has: %s" % app.body_view.current)
	# Back in room 1, which has no way down: S looking steeply up keeps its compass, west.
	await send(KEY_S, true)
	check(app.body_view.current == "5", "Alt+S where the ghost's room has no way down goes behind, west: %s" % app.body_view.current)
	check(app.body_view.peeking and app.body_view.body_room == "1" and link.sent.is_empty(), "the ghost is still out, the body home: %s" % str(link.sent))

	await alt(false)
	check(not app.body_view.peeking and not app.ghost.visible and app.body_view.current == "1", "Letting go of Alt brings the ghost back to the body: %s" % app.body_view.current)
	check(link.sent.is_empty(), "and none of the ghost's steps went to MUME: %s" % str(link.sent))

	# The same look without Alt is the body's step, and MUME's: the word sent is the one the rule gives.
	look(-PI * 0.5, 1.2)
	await send(KEY_W, false)
	check(link.sent == ["up"], "W looking steeply up without Alt sends up to MUME: %s" % str(link.sent))
	check(app.body_view.current == "1" and not app.body_view.peeking, "and the body waits for MMapper: %s" % app.body_view.current)

	app.camera_controller.set_first_person(false)
	await settle()
	print("ghost_look_smoke: %s" % ("FAIL" if failed else "PASS"))
	end_test(1 if failed else 0)
