# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer
var window: MapWindow

func _initialize() -> void:
	run.call_deferred()

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return window.settled(), 120.0)
	window.settle_now()
	await process_frame
	await process_frame

func go(room: String, relocate: bool = false) -> void:
	app.navigator.request_room(room, relocate)
	check(app.body_view.current == room, "the body stands at %s" % room)
	await settle_scene()

func lid_of(key: String) -> MapRoof:
	if window.roofing.roofs.has(key):
		return window.roofing.roofs[key]
	for space: LocalSpaceRoot in window.local_spaces.space_roots.values():
		if space.roofs.has(key):
			return space.roofs[key]
	return null

func drawn(key: String) -> bool:
	var lid := lid_of(key)
	return lid != null and not lid.pieces.is_empty()

func step_before(room: String) -> String:
	var rooms := app.catalogue.rooms
	for direction: String in ["down", "north", "east", "south", "west", "up"]:
		for target: String in ExitRule.of_room(rooms, room, direction):
			if room in ExitRule.of_room(rooms, target, BakedRooms.opposite(direction)):
				return target
	return ""

func climb(key: String, house: String, over: String, relocate: bool) -> void:
	app.navigator.request_room(over, relocate)
	check(not drawn(key), "%s has no lid of %s under it from the step on" % [over, house])
	await settle_scene()
	check(not drawn(key), "%s stands on no lid of %s" % [over, house])

func walk(key: String, house: String, over: String) -> void:
	var layout := app.catalogue.layout
	var way: Array[String] = [house]
	var before := step_before(over)
	if not before.is_empty() and before != house:
		var further := step_before(before)
		if not further.is_empty() and further != over and further != house and layout.frame_of(further) == layout.frame_of(over):
			way.append(further)
		way.append(before)
	await go(house, true)
	check(drawn(key), "%s has its lid while the body is under it" % house)
	for room: String in way.slice(1):
		await go(room)
	await climb(key, house, over, false)
	way.reverse()
	for room: String in way:
		await go(room)
	check(drawn(key), "%s has its lid again after the walk down" % house)
	await climb(key, house, over, true)
	for room: String in way:
		await go(room)
	check(drawn(key), "%s has its lid after an arrival over it" % house)

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "the explorer loaded the map")
	if app.catalogue == null:
		end_test(1)
		return
	window = app.window
	var walked: int = 0
	for key: String in TypedRead.dict(app.catalogue.layout.buildings, "clusters"):
		var building := window.buildings.building(key)
		var covers := TypedRead.arr(building, "over")
		for i: int in covers.size():
			for over: String in TypedRead.arr_of(covers[i]).slice(0, 1):
				walked += 1
				await walk(key, str(TypedRead.arr(building, "rooms")[i]), over)
	check(walked > 0, "the map has a house under a room of another place: %d" % walked)
	end_test(1 if failed else 0)
