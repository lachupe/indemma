# tier: fast
extends "res://tests/test_support.gd"

const FIELDS: int = 6
const UPPER: int = 5
const SIDE: int = 9

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_rule()
	await check_window()
	print("arrival_hold_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func check_rule() -> void:
	check(not MapWindow.holds_arrival(true, 49, 49), "a relocation never holds the view or takes Mode.HOLD")
	check(not MapWindow.holds_arrival(false, 49, 49), "a step never holds")
	check(not MapWindow.holds_arrival(true, MapWindow.NOTICE_ROOMS - 1, MapWindow.NOTICE_ROOMS - 1), "fewer than NOTICE_ROOMS rooms never hold")

func room_id(field: int, x: int, y: int) -> String:
	return "%d_%d_%d" % [field, x, y]

func field_room(field: int, x: int, y: int) -> Dictionary:
	var exits: Dictionary = {}
	for step: Array in [["north", 0, 1], ["south", 0, -1], ["east", 1, 0], ["west", -1, 0]]:
		var nx: int = x + int(step[1])
		var ny: int = y + int(step[2])
		if nx >= 0 and nx < SIDE and ny >= 0 and ny < SIDE:
			exits[step[0]] = {"outgoing": [room_id(field, nx, ny)], "door_name": "", "flags": ["EXIT"], "door_flags": [],
				"fields": {}, "attributes": {"dir": step[0]}}
	if x == 4 and y == 4 and (field == 0 or field == UPPER):
		var other: int = UPPER if field == 0 else 0
		var way: String = "up" if field == 0 else "down"
		exits[way] = {"outgoing": [room_id(other, 4, 4)], "door_name": "", "flags": ["EXIT"], "door_flags": [],
			"fields": {}, "attributes": {"dir": way}}
	return {"room_id": room_id(field, x, y), "server_id": "", "name": "Room %d %d %d" % [field, x, y], "attributes": {},
		"map_position_enu": [x + field * 40, y, 1 if field == UPPER else 0], "fields": {"terrain": ["FIELD"], "description": ["Grass under the sky."],
		"sundeath": ["SUNDEATH"]}, "exits": exits}

func camera_shows(stage: Camera3D) -> bool:
	return root.get_viewport().get_camera_3d() == stage

func check_window() -> void:
	var map := MapCatalogue.new()
	for field: int in range(FIELDS):
		for x: int in range(SIDE):
			for y: int in range(SIDE):
				map.index_room(field_room(field, x, y))
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var own := Camera3D.new()
	root.add_child(own)
	own.make_current()
	var window := MapWindow.new()
	window.radius = 4
	root.add_child(window)
	window.configure(map, overlay, room_id(0, 4, 4))
	check(window.frame_mode(false) != FrameBudget.Mode.HOLD and camera_shows(own),
		"the start streams under normal pacing with the view shown")
	for frame: int in range(900):
		if window.filled():
			break
		await process_frame
	check(window.filled() and camera_shows(own), "the start window finishes streaming cleanly")
	var announced: Array[String] = []
	var built: Array[String] = []
	window.building_place.connect(func(place: String, _rooms: int) -> void: announced.append(place))
	window.place_built.connect(func(place: String, _rooms: int, _msec: int) -> void: built.append(place))
	window.refresh(room_id(UPPER, 4, 4))
	check(window.pending.size() >= MapWindow.NOTICE_ROOMS, "a step up to another storey leaves its rooms to build (%d)" % window.pending.size())
	check(window.frame_mode(false) != FrameBudget.Mode.HOLD and camera_shows(own),
		"a step that leaves most of the window to build does not take Mode.HOLD")
	window.note_building(false)
	window.note_building(true)
	check(announced.size() >= 1 and camera_shows(own),
		"a large build announces and keeps the view shown (%s)" % str(announced))
	for frame: int in range(900):
		if not built.is_empty():
			break
		await process_frame
	check(built.size() >= 1, "and says when it is built (%s)" % str(built))
	window.refresh(room_id(0, 4, 4))
	window.refresh(room_id(1, 4, 4))
	check(window.frame_mode(false) != FrameBudget.Mode.HOLD and camera_shows(own),
		"a relocation never takes Mode.HOLD")
	root.remove_child(window)
	window.queue_free()
	own.queue_free()
	await process_frame
