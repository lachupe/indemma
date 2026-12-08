# tier: map
extends "res://tests/test_support.gd"

# The maze's mist (src/runtime/world/maze_mist.gd, TODO 3.2): a thin see-through mist along the sides of the
# rooms that have a RANDOM exit, on the sides whose exit it is, and nowhere else.
#
#   ./run.sh --headless --script tests/maze_mist_smoke.gd
#   ./run.sh --headless --script tests/maze_mist_smoke.gd -- --map=/path/to/arda.xml
#
# First a made-up map in a window of its own: three maze rooms in a row (RANDOM on all four sides), an
# ordinary room beside them, one with RANDOM on three sides only, one with a single random exit, and
# one far off. The maze rooms get mist on their random sides, each side once -- the sides two of them
# share fainter and not on the boundary -- the room with one random exit on that side and none on its
# other three, and the ordinary rooms none; the mesh is one for the window, unshaded and not
# writing depth; it is built again only when the window changes. With Discovery mode on, a maze room
# not entered has none, and its neighbour's side towards it is a boundary. With a map, the explorer is
# stood in the Old Forest's Wandering Path (17328) and every room of the window with mist is one with a
# random exit, with mist on its random sides only; the rooms that lead at random all round are all among
# those with any random exit.

const MapSource = preload("res://tests/map_source.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, random: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var flags: Array = ["EXIT"]
		if direction in random:
			flags.append("RANDOM")
		built[direction] = {"flags": flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FOREST"]}, "exits": built})

## Maze rooms 1, 2, 3 west to east; 4 an ordinary room east of 3; 5 north of 1 with RANDOM on three sides;
## 6 far off to the south; 7 north of 2 with RANDOM on its north exit alone.
func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var all: Array = ["west", "north", "east", "south"]
	add_room(map, "1", Vector3i(0, 0, 0), {"west": "2", "north": "5", "east": "2", "south": "3"}, all)
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "north": "3", "east": "3", "south": "1"}, all)
	add_room(map, "3", Vector3i(2, 0, 0), {"west": "2", "north": "1", "east": "4", "south": "2"}, all)
	add_room(map, "4", Vector3i(3, 0, 0), {"west": "3"})
	add_room(map, "5", Vector3i(0, 1, 0), {"west": "1", "east": "1", "south": "1", "north": "1"}, ["west", "east", "south"])
	add_room(map, "6", Vector3i(0, -4, 0), {"north": "1"})
	add_room(map, "7", Vector3i(1, 1, 0), {"north": "2", "south": "2", "west": "5", "east": "5"}, ["north"])
	return map

func run() -> void:
	await synthetic()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await real_map(map_path)
	print("Maze mist smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func synthetic() -> void:
	var map: MapCatalogue = made_up_map()
	for id: String in ["1", "2", "3"]:
		check(MazeMist.random_all_round(map, id), "Room %s leads at random all round" % id)
	for id: String in ["4", "5", "6", "7"]:
		check(not MazeMist.random_all_round(map, id), "Room %s does not lead at random all round" % id)
	for id: String in ["1", "2", "3", "5", "7"]:
		check(MazeMist.has_random(map, id), "Room %s has a random exit" % id)
	for id: String in ["4", "6"]:
		check(not MazeMist.has_random(map, id), "Room %s has none" % id)
	check(MazeMist.random_sides(map, "5") == [true, false, true, true], "Room 5 is random west, east and south")
	check(MazeMist.random_sides(map, "7") == [false, true, false, false], "Room 7 is random north only")
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, MapOverlay.new(), "2")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var mist: Node = window.maze_mist
	check(mist != null and mist.get_parent() == window, "The window has its maze mist")
	check(mist.attached == window, "The window attached itself to its maze mist")
	check(window.revision > 0, "The window's revision moved when it was configured and drawn: %d" % window.revision)
	check(window.desired.size() == 7, "The window holds all seven rooms: %s" % str(window.desired))
	for id: String in ["4", "6"]:
		check(mist.sides_of(id).is_empty(), "An ordinary room %s has no mist" % id)
	# Rooms 1-3: ten sides; 5 adds west and east (its south is room 1's north, shared); 7 adds its north.
	check(mist.sides.size() == 13, "Thirteen sides, each drawn once: %d" % mist.sides.size())
	check(mist.sides_of("5").size() == 3, "Room 5 has mist on its three random sides: %d" % mist.sides_of("5").size())
	var seven: Array[Dictionary] = mist.sides_of("7")
	check(seven.size() == 1, "A room with one random exit has mist on one side: %d" % seven.size())
	if seven.size() == 1:
		var middle: Vector3 = ((seven[0]["from"] as Vector3) + (seven[0]["to"] as Vector3)) * 0.5
		var north: Vector3 = window.center("7") + Vector3.FORWARD * Grid.SIZE * 0.5
		check(Vector2(middle.x, middle.z).distance_to(Vector2(north.x, north.z)) < 0.01 and bool(seven[0]["boundary"]),
			"on its random side, the north one, on the boundary")
	# FIX.902 (the user, 2026-12-04: "open side, arrow and random exit fog for randoms"): a way to a room not across its side
	# keeps its open side and its arrow (RoomExits.way_marker()); a RANDOM one has this mist at its exit, and no other has.
	# Room 7's north (RANDOM) leads to room 2, south of it; its east (not RANDOM) to room 5, west of it; room 6's north to room 1, far off.
	var catalogue_seven: Dictionary = map.exits_of("7")
	check("RANDOM" in (catalogue_seven["north"] as Dictionary)["flags"] and not "RANDOM" in (catalogue_seven["east"] as Dictionary)["flags"],
		"FIX.902: room 7's north is a random way to a room not across it, its east an ordinary one")
	var east_of_seven: Vector3 = window.center("7") + Vector3.RIGHT * Grid.SIZE * 0.5
	var misted_east: bool = false
	for entry: Dictionary in seven:
		var at: Vector3 = ((entry["from"] as Vector3) + (entry["to"] as Vector3)) * 0.5
		misted_east = misted_east or Vector2(at.x, at.z).distance_to(Vector2(east_of_seven.x, east_of_seven.z)) < 0.01
	check(seven.size() == 1 and not misted_east and mist.sides_of("6").is_empty(),
		"FIX.902: the random way to a room not across its side has fog at its exit; the ordinary ones (room 7's east, room 6's north) none")
	var inner: Array[Dictionary] = []
	for entry: Dictionary in mist.sides:
		if not bool(entry["boundary"]):
			inner.append(entry)
	check(inner.size() == 3, "Three sides are shared inside the maze: %d" % inner.size())
	for entry: Dictionary in inner:
		check((entry["rooms"] as Array).size() == 2, "a shared side belongs to both rooms")
	check(mist.sides_of("1").size() == 4 and mist.sides_of("2").size() == 4 and mist.sides_of("3").size() == 4,
		"Every maze room has mist on all four sides")
	# The side of room 3 towards the ordinary room 4 is on the boundary, and lies along the side.
	var east: Vector3 = window.center("3") + Vector3.RIGHT * Grid.SIZE * 0.5
	var found: bool = false
	for entry: Dictionary in mist.sides_of("3"):
		var middle: Vector3 = ((entry["from"] as Vector3) + (entry["to"] as Vector3)) * 0.5
		if Vector2(middle.x, middle.z).distance_to(Vector2(east.x, east.z)) < 0.01:
			found = bool(entry["boundary"])
	check(found, "The side towards an ordinary room is the maze's boundary")
	# One mesh for the window, drawn see-through and unshaded, not writing depth; the room's middle clear.
	var mesh: ArrayMesh = mist.mesh_instance.mesh
	check(mesh != null and mesh.get_surface_count() == 1, "One mesh for the window's maze")
	check(mist.mesh_instance.visible, "It shows")
	# The maze's mist is magic and tinted apart from a place's plain mist (the user, 2026-10-10).
	var maze_material := mist.mesh_instance.material_override as ShaderMaterial
	var place_material := mist.place_instance.material_override as ShaderMaterial
	check(maze_material.get_shader_parameter("colour") != place_material.get_shader_parameter("colour")
		and float(maze_material.get_shader_parameter("shimmer")) > 0.0
		and float(place_material.get_shader_parameter("shimmer")) == 0.0,
		"The maze's mist is tinted and shimmers; a place's mist stays plain")
	var inward: float = MazeMist.REACH * (1.0 + MazeMist.REACH_VARY) + MazeMist.WANDER
	check(inward < Grid.SIZE * 0.3, "The mist reaches a little way in from the side, leaving the middle clear")
	if mesh.get_surface_count() == 1:
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var clear: bool = true
		for id: String in ["1", "2", "3"]:
			var middle: Vector3 = window.center(id)
			for point: Vector3 in points:
				if absf(point.x - middle.x) < Grid.SIZE * 0.5 - inward - 0.01 \
						and absf(point.z - middle.z) < Grid.SIZE * 0.5 - inward - 0.01:
					clear = false
		check(clear, "No mist in the middle of a maze room")
		var highest: float = -INF
		for point: Vector3 in points:
			highest = maxf(highest, point.y - window.center("1").y)
		check(highest <= MazeMist.CREST * (1.0 + MazeMist.CREST_VARY) + 0.01, "The mist stays below its crest: %.2f" % highest)
		check(highest >= MazeMist.CREST * (1.0 - MazeMist.CREST_VARY) - 0.01 and MazeMist.CREST >= 3.0,
			"and stands well above the knees (a figure is 3.9 tall): %.2f" % highest)
	# FEAT.91 package 12: a misty place's ridge stands taller the thicker its words make the mist (no FogVolume): a thick place's
	# over a figure's head (3.9), a light one's between, the maze's at CREST.
	check(is_equal_approx(MazeMist.place_crest(0.0), MazeMist.CREST) and MazeMist.place_crest(0.3) >= 7.0
		and MazeMist.place_crest(0.15) > MazeMist.CREST and MazeMist.place_crest(0.15) < MazeMist.place_crest(0.3),
		"A misty place's ridge rises with its density: %.1f, %.1f, %.1f" % [MazeMist.place_crest(0.0), MazeMist.place_crest(0.15),
		MazeMist.place_crest(0.3)])
	# Built again only when the window changes.
	var builds: int = mist.build_count
	await frames(5)
	check(mist.build_count == builds, "Standing still builds nothing: %d then %d" % [builds, mist.build_count])
	# Discovery mode: only rooms entered.
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "2", "4"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	await frames(3)
	check(mist.build_count > builds, "The mist follows what was discovered")
	check(mist.sides_of("3").is_empty(), "A maze room not entered has no mist")
	check(mist.sides.size() == 7, "Two rooms entered have seven sides, rooms 5 and 7 not entered having none: %d" % mist.sides.size())
	var towards_three: bool = false
	for entry: Dictionary in mist.sides_of("2"):
		var middle: Vector3 = ((entry["from"] as Vector3) + (entry["to"] as Vector3)) * 0.5
		var side_east: Vector3 = window.center("2") + Vector3.RIGHT * Grid.SIZE * 0.5
		if Vector2(middle.x, middle.z).distance_to(Vector2(side_east.x, side_east.z)) < 0.01:
			towards_three = bool(entry["boundary"]) and (entry["rooms"] as Array).size() == 1
	check(towards_three, "The side towards a maze room not entered is a boundary, and says nothing of it")
	DiscoveryPolicy.of(map).configure(map, {}, true)
	await frames(3)
	check(mist.sides.is_empty() and not mist.mesh_instance.visible, "Nothing entered, no mist")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	await frames(3)
	check(mist.sides.size() == 13, "The mode off shows the whole maze's mist again")
	# Hidden with the rooms in the whole-map view.
	window.details_shown = false
	await frames(2)
	check(not mist.mesh_instance.visible, "Hidden in the whole-map view")
	window.details_shown = true
	knowledge.free()
	window.queue_free()
	await frames(2)

func real_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		return
	var catalogue: MapCatalogue = app.catalogue
	var count: int = 0
	var all_round_not_random: Array[String] = []
	for id: String in catalogue.rooms:
		if MazeMist.random_all_round(catalogue, id):
			count += 1
			if not MazeMist.has_random(catalogue, id):
				all_round_not_random.append(id)
	var any_random: int = 0
	for id: String in catalogue.rooms:
		if MazeMist.has_random(catalogue, id):
			any_random += 1
	print("Rooms that lead at random all round: %d, with any random exit: %d" % [count, any_random])
	check(count > 0, "The map has rooms that lead at random all round: %d" % count)
	check(any_random >= count, "Every room that leads at random all round has a random exit: %d of %d, not: %s" % [count, any_random, all_round_not_random.slice(0, 8)])
	var room: String = "17328"
	check(catalogue.rooms.has(room), "The Old Forest's Wandering Path 17328 is in the map")
	if not catalogue.rooms.has(room):
		return
	app.navigator.request_room(room, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and app.window.current == room)
	await frames(4)
	var window: MapWindow = app.window
	var mist: Node = window.maze_mist
	var misted: Dictionary[String, bool] = {}
	for entry: Dictionary in mist.sides:
		for id: String in entry["rooms"]:
			misted[id] = true
	print("Maze mist at 17328: %d rooms, %d sides, %d of them on the boundary" % [misted.size(), mist.sides.size(),
		mist.sides.filter(func(entry: Dictionary) -> bool: return bool(entry["boundary"])).size()])
	check(misted.has(room), "The Wandering Path has mist")
	check(misted.size() >= 8, "and so has the rest of its maze in the window: %d" % misted.size())
	var wrong: Array[String] = []
	for id: String in misted:
		if not MazeMist.has_random(catalogue, id) or not window.desired.has(id):
			wrong.append(id)
	check(wrong.is_empty(), "Only the window's maze rooms have mist: %s" % str(wrong))
	var strays: Array[String] = []
	for entry: Dictionary in mist.sides:
		var first: String = (entry["rooms"] as Array)[0]
		if not MazeMist.random_sides(catalogue, first)[int(entry["side"])]:
			strays.append(first)
	check(strays.is_empty(), "Every side drawn is a random exit of its room: %s" % str(strays))
	var ordinary: int = 0
	for id: String in window.desired:
		if not MazeMist.has_random(catalogue, id):
			ordinary += 1
			check(mist.sides_of(id).is_empty(), "Ordinary room %s has no mist" % id)
	check(ordinary > 0, "The window holds ordinary rooms too: %d" % ordinary)
	check(mist.mesh_instance.visible, "The mist shows")
