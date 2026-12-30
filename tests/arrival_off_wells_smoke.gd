# tier: fast
extends "res://tests/test_support.gd"

# Where the player is put on arriving (Walker.player_spot(), and the end of a path walk, Walker.path_points()) keeps off the
# wells of a room's ways up and down (StandClear.clear(), RoomExits.in_stairwell()), on a made-up map: a spot in a well is
# moved out of it, a spot clear of every well does not move, and an arrival by a way up or down stays at the stair's mouth.
#
#   ./run.sh --headless --script tests/arrival_off_wells_smoke.gd

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": built})

func in_well(view: MapRoomView, point: Vector3) -> bool:
	return RoomExits.in_stairwell(view, view.to_local(point), RoomOccupantsFloor.FEET_RADIUS)

func well_round(view: MapRoomView, point: Vector3) -> Array[Rect2]:
	var local: Vector3 = view.to_local(point)
	return [Rect2(local.x - 1.0, local.z - 1.0, 2.0, 2.0)]

func run() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	add(map, "140", Vector3i(20, 0, 0), {"east": "141"})
	add(map, "141", Vector3i(23, 0, 0), {"west": "140"})
	var overlay := MapOverlay.new()
	PathRules.find_all(map.layout, map, BakedFixture.baking(overlay), null)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "140")
	app.navigator.confirm_room("140", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var walker: Walker = app.walker
	var view: MapRoomView = app.window.view_of("141")
	check(view != null, "the far room is built")
	if view == null:
		end_test(1)
		return

	var level: Vector3 = walker.player_spot("141", "west")
	var mouth: Vector3 = walker.player_spot("141", "up")
	var mouth_down: Vector3 = walker.player_spot("141", "down")
	var nowhere: Vector3 = walker.player_spot("141", "")
	view.kept_clear = well_round(view, level) + well_round(view, mouth) + well_round(view, mouth_down)
	check(in_well(view, level), "the level arrival's spot lies in the made-up well")
	var moved: Vector3 = walker.player_spot("141", "west")
	check(not in_well(view, moved) and moved.distance_to(level) > 0.0, "a level arrival's spot is moved out of the well: %s from %s" % [moved, level])
	check(RoomArea.of(view).takes(view.to_local(moved)), "and stays in the room's active area")
	check(walker.player_spot("141", "up") == mouth, "an arrival by a way up stays at the stair's mouth, in the well")
	check(walker.player_spot("141", "down") == mouth_down, "and so does one by a way down")
	view.kept_clear = well_round(view, nowhere)
	check(not in_well(view, walker.player_spot("141", "")), "a start without a way is moved out of a well too")
	view.kept_clear = well_round(view, level + Vector3(6.0, 0.0, 0.0))
	check(walker.player_spot("141", "west") == level, "a spot clear of every well does not move")
	view.kept_clear = []

	var here: MapRoomView = app.window.view_of("140")
	var middle: Vector3 = here.global_position
	here.rung = RoomRung.SHELL
	here.remove_meta(StandClear.META)
	app.actor.snap(middle)
	StandClear.solids(here)
	var centrepiece := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(3.0, 3.4, 3.0)
	centrepiece.mesh = shape
	centrepiece.position.y = 1.7
	here.add_child(centrepiece)
	here.rung = RoomRung.PROPS
	app.navigator.room_dressed("140")
	var stands: Vector3 = here.to_local(app.actor.bound_for())
	here.remove_meta(StandClear.META)
	check(StandClear.is_free(StandClear.solids(here), app.actor.bound_for()),
		"a body that stood in the middle before the thing there was drawn steps clear of it: %s" % stands)
	check(stands.z > 1.5, "to the side the default view sees: %s" % stands)
	centrepiece.free()

	var record: PathRecord = walker.path_record("140", "141")
	check(record != null, "the walker finds the path from 140")
	if record == null:
		end_test(1)
		return
	view.ground_facts.road_lines = {}
	var start: Vector3 = app.actor.position
	var goal: Vector3 = walker.path_points(record, "140", start)["goal"]
	view.kept_clear = well_round(view, goal)
	check(in_well(view, goal), "the end of the walk, with no road in the far room, lies in the made-up well")
	var walked: Vector3 = walker.path_points(record, "140", start)["goal"]
	check(not in_well(view, walked) and walked.distance_to(goal) > 0.0, "the path walk ends off the well: %s from %s" % [walked, goal])
	end_test(1 if failed else 0)
