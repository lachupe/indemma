# tier: fast
extends "res://tests/test_support.gd"

const FIELDS: int = 6
const SIDE: int = 7

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_rule()
	await check_window()
	print("arrival_hold_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func check_rule() -> void:
	check(MapWindow.holds_arrival(true, 49, 49), "a relocation that leaves the whole window to build holds the view")
	check(not MapWindow.holds_arrival(false, 49, 49), "a step never holds the view")
	check(not MapWindow.holds_arrival(true, MapWindow.NOTICE_ROOMS - 1, MapWindow.NOTICE_ROOMS - 1), "fewer than NOTICE_ROOMS rooms do not hold")
	check(not MapWindow.holds_arrival(true, 40, 80) and MapWindow.holds_arrival(true, 41, 80), "only more than half of the window holds")
	check(MapWindow.hold_release(true, "combat", 0) == "a fight" and MapWindow.hold_release(true, "enemy", 0) == "an enemy",
		"a fight or an enemy online ends the hold at once")
	check(MapWindow.hold_release(true, "traffic", 0) == "" and MapWindow.hold_release(false, "offline", 0) == "",
		"traffic or offline play keep it")
	check(MapWindow.hold_release(false, "offline", MapWindow.HOLD_MOST_MSEC) == "the time limit"
		and MapWindow.hold_release(false, "offline", MapWindow.HOLD_MOST_MSEC - 1) == "", "the time limit ends it")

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
	return {"room_id": room_id(field, x, y), "server_id": "", "name": "Room %d %d %d" % [field, x, y], "attributes": {},
		"map_position_enu": [x + field * 40, y, 0], "fields": {"terrain": ["FIELD"], "description": ["Grass under the sky."],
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
	window.radius = 3
	root.add_child(window)
	window.configure(map, overlay, room_id(0, 3, 3))
	check(window.view_hold.holding() and not camera_shows(own), "the start holds the view")
	for frame: int in range(900):
		if not window.view_hold.holding():
			break
		await process_frame
	check(not window.view_hold.holding() and camera_shows(own) and window.filled(), "the view shows once the window is built")
	check(window._pace_shown == 0 and window.hold_cut.is_empty(), "no frame of the build showed the view (%d)" % window._pace_shown)
	window.refresh(room_id(0, 3, 4))
	check(not window.view_hold.holding(), "a step does not hold")
	window.refresh(room_id(1, 3, 3))
	check(window.view_hold.holding(), "a relocation holds")
	window.refresh(room_id(1, 3, 4))
	check(not window.view_hold.holding() and window.hold_cut == "a step" and camera_shows(own), "a step during the hold ends it")
	window.refresh(room_id(2, 3, 3))
	check(window.view_hold.holding(), "a relocation holds again")
	window.budget.pacing.update(Time.get_ticks_usec(), true, false, true, true, window.budget.delays)
	await process_frame
	await process_frame
	check(not window.view_hold.holding() and window.hold_cut == "a fight", "a fight ends the hold (%s)" % window.hold_cut)
	window.budget.pacing.update(Time.get_ticks_usec(), false, false, false, false, window.budget.delays)
	window.refresh(room_id(3, 3, 3))
	check(window.view_hold.holding(), "a relocation out of the fight holds")
	window._held_at -= MapWindow.HOLD_MOST_MSEC
	await process_frame
	await process_frame
	check(not window.view_hold.holding() and window.hold_cut == "the time limit", "a hold past HOLD_MOST_MSEC ends (%s)" % window.hold_cut)
	window.refresh(room_id(4, 3, 3))
	check(window.view_hold.holding(), "and the next relocation holds")
	root.remove_child(window)
	check(not window.view_hold.holding() and camera_shows(own), "the window leaving the tree ends the hold")
	window.queue_free()
	own.queue_free()
	await process_frame
