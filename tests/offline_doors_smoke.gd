# tier: fast
extends "res://tests/test_support.gd"

# Offline doors (FEAT.218): in free travel `open <dir>` and `close <dir>` (and MUME's abbreviations, a door's name) are
# answered as the game answers them online, driving DoorState through its own package handler: the leaf turns, the way
# is passable or blocked for the offline step, a locked door stays shut, a missing door is answered. Synthetic map: room
# 1 has a door "gate" east to 2, a locked door north to 3 and a plain way south to 4; 2 a door east to 5, a room the map knows
# no MUME id for (FIX.392: such a room's doors are DoorState's by its map id, so `open` turns its leaf too).
#
#   ./run.sh --headless --script tests/offline_doors_smoke.gd

const WayFixture = preload("res://tests/way_fixture.gd")

var failed: bool = false
var app: Node3D
var ms: int = 100000
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
var doors: DoorStateScript

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, server: bool = true) -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)) if server else "", "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func link_rooms(map: MapCatalogue, id: String, direction: String, target: String, door: String = "", door_flags: Array = []) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"] + (["DOOR"] if not door.is_empty() else []), "door_flags": door_flags,
		"door_name": door, "outgoing": [target]})

## The lines the console holds, newest last.
func said() -> String:
	return "\n".join(app.console.all_lines())

func type(text: String) -> void:
	app.session_controller.run_line(text)
	ms += 1500
	doors.advance()
	await settle(2)

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(0, -1, 0))
	add_room(map, "4", Vector3i(0, 1, 0))
	link_rooms(map, "1", "east", "2", "gate")
	link_rooms(map, "2", "west", "1", "gate")
	link_rooms(map, "1", "north", "3", "irondoor", ["NEEDS_KEY"])
	link_rooms(map, "3", "south", "1", "irondoor", ["NEEDS_KEY"])
	link_rooms(map, "1", "south", "4")
	link_rooms(map, "4", "north", "1")
	add_room(map, "5", Vector3i(2, 0, 0), false)
	link_rooms(map, "2", "east", "5", "hedge")
	link_rooms(map, "5", "west", "2", "hedge")
	for pair: Array in [["1", 2, "2", "plank"], ["2", 2, "5", "plank"]]:
		var way_row: Dictionary = WayFixture.row_between(pair[0], pair[1], pair[2], {"kind": pair[3], "material": "timber"})
		WayRecords.sides(map)[str(way_row["key"])] = way_row
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	app.catalogue = map
	app.overlay = MapOverlay.new()
	check_eq(BakedFixture.layout(map, app.overlay), "", "the made-up map's layout is baked")
	app.window.configure(map, app.overlay, "1")
	await settle(5)
	check(app.navigator.free_travel(), "no link: free travel")
	doors = app.session_controller.door_state()
	doors.clock = func() -> int: return ms
	check(app.navigator.request_room("1", true), "the body is put in room 1")
	await settle(10)
	check(doors.room == "1001" and not doors.is_open("1001", "east") and doors.state_of("north") == "locked",
		"arriving tells DoorState the room: doors shut, the iron one locked (%s, %s)" % [doors.room, doors.state_of("north")])
	check(doors.state_of("south") == "unknown" or doors.is_open("1001", "south"), "a way with no door is open")

	await type("e")
	check(app.body_view.body_room == "2", "by default a step goes through the shut gate: %s" % app.body_view.body_room)
	check(app.navigator.request_room("1", true), "back in room 1")
	await settle(10)
	app.navigator.doors_block = true
	await type("e")
	check(app.body_view.body_room == "1" and said().contains("The gate seems to be closed."), "a step into the shut gate is refused: %s" % said())
	await type("op e")
	check(said().contains("Ok.") and doors.is_open("1001", "east"), "`op e` opens the gate")
	var view: MapRoomView = app.window.views.get("1")
	if view != null:
		check(WayObject.open_at(view, "east"), "the leaf of room 1 stands open")
	await type("open east")
	check(said().contains("It's already open!"), "open again: already open")
	await type("e")
	check(app.body_view.body_room == "2", "and the step goes through: %s" % app.body_view.body_room)
	check(doors.room == "1002" and doors.is_open("1002", "west"), "the same door, from the other side, is open")
	await type("clo w")
	check(not doors.is_open("1002", "west") and doors.state_of("west") == "closed", "`clo w` closes it from the other side")
	await type("close west")
	check(said().contains("It's already closed!"), "close again: already closed")
	await type("w")
	check(app.body_view.body_room == "2" and said().count("seems to be closed") == 2, "blocked again")
	await type("open gate w")
	await type("w")
	check(app.body_view.body_room == "1", "`open gate w` by its name, and through")
	if view != null:
		check(WayObject.open_at(view, "east"), "the leaf of room 1 is open again")
		await type("close exit e")
		check(not WayObject.open_at(view, "east"), "`close exit e` turns the leaf shut")

	await type("open north")
	check(said().contains("It seems to be locked.") and not doors.is_open("1001", "north"), "a locked door stays shut")
	await type("n")
	check(app.body_view.body_room == "1", "and blocks the step")
	await type("open south")
	check(said().contains("You don't see any door there."), "no door there: answered")
	await type("open")
	check(said().contains("Open what?"), "`open` alone: Open what?")
	await type("open")
	await type("close up")
	check(said().contains("You don't see any door there."), "no way at all: answered")
	check(app.session_controller.verbs.find("o e") == null, "`o` is no abbreviation")

	check(app.navigator.request_room("5", true), "the body is put in room 5, which has no MUME id")
	await settle(10)
	await type("open w")
	check(said().ends_with("Ok.") or said().contains("Ok."), "`open w` in a room with no MUME id: Ok.")
	check(doors.room == DoorStateScript.key_of(map, "5") and doors.is_open(doors.room, "west"),
		"DoorState knows the room by its map id and the hedge open (%s)" % doors.room)
	var hedge: MapRoomView = app.window.views.get("5")
	if hedge != null:
		check(WayObject.open_at(hedge, "west"), "the leaf of room 5 stands open")
	await type("close w")
	check(not doors.is_open(doors.room, "west"), "and `close w` shuts it")
	var listening_ways: int = 0
	for connection: Dictionary in doors.changed.get_connections():
		if (connection["callable"] as Callable).get_object() is WayObject:
			listening_ways += 1
	var built_ways: int = 0
	for built: MapRoomView in app.window.views.values():
		built_ways += WayObject.of_view(built).size()
	check(built_ways > 0 and listening_ways == 0, "the built ways (%d) take their room's door changes alone, none hears every change (%d)" % [built_ways, listening_ways])

	print("offline_doors_smoke: %s" % ("FAIL" if failed else "PASS"))
	end_test(1 if failed else 0)
