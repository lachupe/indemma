# tier: map
extends "res://tests/test_support.gd"

# The misty places' ground mist (src/runtime/world/maze_mist.gd's place mist, TODO Y.11; archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21),
# its last section): faint sheets along the sides of the rooms whose overlay gives them a `mist` {density, sides}
# (data/overlays/readings_mist.json), under the open sky only, fainter than the maze's, fading at night and in the
# weather's fog, and the player's Game > Ground mist (MapLighting.ground_mist) turning them down or off.
#
#   ./run.sh --headless --script tests/place_mist_smoke.gd
#   ./run.sh --headless --script tests/place_mist_smoke.gd -- --map=$(tools/store_paths.py map)
#
# First a made-up map: two misty rooms side by side (thick and light, "all"), an ordinary room east of them, a room
# with light mist on its north side only, a field misty "water" beside a water room, a misty room indoors, and a maze
# room with a mist entry. The sheets lie on the sides the entries say, the shared one once, fainter and as thick as
# the thicker room, none in the ordinary, indoor or water rooms, none on the maze room's random sides (the maze's own
# mist is there); the middles stay clear; nothing is thicker than the density, below the maze's opacity. Faint halves
# the opacity, off builds nothing (the maze's mist stays); night and the weather's fog fade it out (place_fade()).
# With Discovery mode on a misty room not entered has none. With a map, the explorer stands in a misty place of
# readings_mist.json: its rooms have sheets, the window's other rooms none, the lighting is bound and the setting is
# saved in the user settings.

const MapSource = preload("res://tests/map_source.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary, random: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var flags: Array = ["EXIT"]
		if direction in random:
			flags.append("RANDOM")
		built[direction] = {"flags": flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

## 1 and 2 misty forest side by side, 3 an ordinary forest east of 2, 4 north of 1 misty on its north side, 5 a field
## misty over the water of 6 east of it, 7 indoors and misty, 8 a maze room (RANDOM all round) with a mist entry.
func made_up() -> Array:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FOREST", {"east": "2", "north": "4"})
	add_room(map, "2", Vector3i(1, 0, 0), "FOREST", {"west": "1", "east": "3"})
	add_room(map, "3", Vector3i(2, 0, 0), "FOREST", {"west": "2", "east": "5"})
	add_room(map, "4", Vector3i(0, 2, 0), "FOREST", {"south": "1"})
	add_room(map, "5", Vector3i(4, 0, 0), "FIELD", {"west": "3", "east": "6"})
	add_room(map, "6", Vector3i(5, 0, 0), "WATER", {"west": "5"})
	add_room(map, "7", Vector3i(0, -3, 0), "INDOORS", {"north": "1"})
	var all: Array = ["west", "north", "east", "south"]
	add_room(map, "8", Vector3i(3, 3, 0), "FOREST", {"west": "8", "north": "8", "east": "8", "south": "8"}, all)
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", {"mist": {"density": 0.3, "sides": "all"}})
	overlay.set_room_entry("2", {"mist": {"density": 0.15, "sides": "all"}})
	overlay.set_room_entry("4", {"mist": {"density": 0.15, "sides": ["north"]}})
	overlay.set_room_entry("5", {"mist": {"density": 0.3, "sides": "water"}})
	overlay.set_room_entry("7", {"mist": {"density": 0.3, "sides": "all"}})
	overlay.set_room_entry("8", {"mist": {"density": 0.3, "sides": "all"}})
	return [map, overlay]

func side_at(mist: Node, id: String, middle: Vector3) -> Dictionary:
	for entry: Dictionary in mist.place_sides_of(id):
		var at: Vector3 = ((entry["from"] as Vector3) + (entry["to"] as Vector3)) * 0.5
		if Vector2(at.x, at.z).distance_to(Vector2(middle.x, middle.z)) < 0.01:
			return entry
	return {}

func run() -> void:
	await synthetic()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await real_map(map_path)
	print("Place mist smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func synthetic() -> void:
	# The fade, on its own: whole by day in clear weather, gone at night and in light fog, halved by "faint".
	check(is_equal_approx(MazeMist.place_fade(1.0, 0.0, 1.0), 1.0), "A clear day shows the place mist whole")
	check(MazeMist.place_fade(0.0, 0.0, 1.0) == 0.0, "Night shows none")
	var dawn: float = MazeMist.place_fade(0.35, 0.0, 1.0)
	check(dawn > 0.0 and dawn < 1.0, "Dawn shows some: %.2f" % dawn)
	check(MazeMist.place_fade(1.0, 0.55, 1.0) == 0.0 and MazeMist.place_fade(1.0, 1.0, 1.0) == 0.0,
		"The weather's light or dense fog shows none")
	var thin: float = MazeMist.place_fade(1.0, 0.25, 1.0)
	check(thin > 0.0 and thin < 1.0, "A fog coming in thins it: %.2f" % thin)
	check(is_equal_approx(MazeMist.place_fade(1.0, 0.0, 0.5), 0.5), "Faint is half")
	check(MapLighting.GROUND_MIST == {"on": 1.0, "faint": 0.5, "off": 0.0}, "The setting is on, faint or off")

	var made: Array = made_up()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check(MazeMist.mist_of(map, overlay, "1").get("density") == 0.3, "Room 1 is misty")
	check(MazeMist.mist_of(map, overlay, "3").is_empty(), "Room 3 is not")
	check(MazeMist.mist_of(map, overlay, "7").is_empty(), "A misty room indoors has no place mist")
	check(MazeMist.mist_sides(map, "5", "water") == [false, false, true, false], "Room 5's water side is the east")
	check(MazeMist.mist_sides(map, "6", "water") == [true, true, true, true], "A water room's sides are all water sides")
	check(MazeMist.mist_sides(map, "4", ["north"]) == [false, true, false, false], "A side named is that side")
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var mist: Node = window.maze_mist
	check(window.desired.size() == 8, "The window holds all eight rooms: %s" % str(window.desired))
	for id: String in ["3", "6", "7", "8"]:
		check(mist.place_sides_of(id).is_empty(), "Room %s has no place mist" % id)
	check(mist.sides_of("8").size() == 4, "The maze room keeps the maze's own mist: %d" % mist.sides_of("8").size())
	check(mist.place_sides_of("1").size() == 4 and mist.place_sides_of("2").size() == 4, "Rooms 1 and 2 on all four sides")
	check(mist.place_sides_of("4").size() == 1 and mist.place_sides_of("5").size() == 1, "Rooms 4 and 5 on one side each")
	check(mist.place_sides.size() == 9, "Nine sides, the shared one once: %d" % mist.place_sides.size())
	var shared: Dictionary = side_at(mist, "1", window.center("1") + Vector3.RIGHT * Grid.SIZE * 0.5)
	check(not shared.is_empty() and not bool(shared["boundary"]) and (shared["rooms"] as Array).size() == 2
		and is_equal_approx(float(shared["density"]), 0.3), "The side 1 and 2 share is inner, as thick as the thicker")
	var towards_three: Dictionary = side_at(mist, "2", window.center("2") + Vector3.RIGHT * Grid.SIZE * 0.5)
	check(not towards_three.is_empty() and bool(towards_three["boundary"]) and is_equal_approx(float(towards_three["density"]), 0.15),
		"Room 2's side towards the ordinary room is a boundary, light")
	check(not side_at(mist, "4", window.center("4") + Vector3.FORWARD * Grid.SIZE * 0.5).is_empty(), "Room 4's is its north side")
	check(not side_at(mist, "5", window.center("5") + Vector3.RIGHT * Grid.SIZE * 0.5).is_empty(), "Room 5's is its water side")
	# Its own mesh and material, the maze's shader: unshaded, no depth write; whole by day without a lighting bound.
	check(mist.place_instance.visible and mist.place_instance.get_parent() == mist, "The place mist shows")
	var material: ShaderMaterial = mist.place_instance.material_override
	check(material != null and material != mist.mesh_instance.material_override, "with a material of its own")
	var code: String = material.shader.code
	check(not code.contains("sin(dot"), "Hashed on whole numbers, not by a sine")
	check(is_equal_approx(float(material.get_shader_parameter("opacity")), 1.0), "Its opacity is the fade, whole by day")
	var mesh: ArrayMesh = mist.place_instance.mesh
	check(mesh.get_surface_count() == 1, "One mesh for the window's misty places")
	if mesh.get_surface_count() == 1:
		var arrays: Array = mesh.surface_get_arrays(0)
		var thickest: float = 0.0
		for colour: Color in arrays[Mesh.ARRAY_COLOR]:
			thickest = maxf(thickest, colour.a)
		check(thickest <= 0.3 + 0.001 and thickest < MazeMist.OPACITY, "Nothing thicker than thick, fainter than the maze: %.2f" % thickest)
		var inward: float = MazeMist.REACH * (1.0 + MazeMist.REACH_VARY) + MazeMist.WANDER
		var clear: bool = true
		for id: String in ["1", "2", "4", "5"]:
			var middle: Vector3 = window.center(id)
			for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				if absf(point.x - middle.x) < Grid.SIZE * 0.5 - inward - 0.01 \
						and absf(point.z - middle.z) < Grid.SIZE * 0.5 - inward - 0.01:
					clear = false
		check(clear, "No mist in the middle of a misty room")
	# The setting, the hour and the weather, through a lighting of its own (not in the tree: nothing eases them back).
	var lighting := MapLighting.new()
	mist.lighting = lighting
	lighting.set_ground_mist("faint")
	await frames(2)
	check(is_equal_approx(float(material.get_shader_parameter("opacity")), 0.5) and mist.place_instance.visible, "Faint halves it")
	var builds: int = mist.build_count
	lighting.set_ground_mist("off")
	await frames(2)
	check(mist.build_count > builds and mist.place_sides.is_empty() and not mist.place_instance.visible,
		"Off builds no place mist")
	check(mist.sides.size() == 4, "and leaves the maze's mist alone: %d" % mist.sides.size())
	lighting.set_ground_mist("on")
	await frames(2)
	check(mist.place_sides.size() == 9 and mist.place_instance.visible, "On builds it again")
	lighting.hours["daylight"] = 0.0
	await frames(2)
	check(not mist.place_instance.visible and float(material.get_shader_parameter("opacity")) == 0.0 \
			and mist.place_sides.size() == 9, "At night it is gone, without building anything again")
	lighting.hours["daylight"] = 0.35
	await frames(2)
	var at_dawn: float = float(material.get_shader_parameter("opacity"))
	check(at_dawn > 0.0 and at_dawn < 1.0 and mist.place_instance.visible, "At dawn it comes back: %.2f" % at_dawn)
	lighting.hours["daylight"] = 1.0
	lighting.mix["fog"] = 0.55
	await frames(2)
	check(not mist.place_instance.visible, "In the weather's fog it is gone")
	lighting.mix["fog"] = 0.0
	await frames(2)
	check(mist.place_instance.visible, "and back once the fog has gone")
	# Discovery mode: a misty room not entered has none, and its neighbour's side towards it is a boundary.
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "3", "4", "5"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	await frames(3)
	check(mist.place_sides_of("2").is_empty(), "A misty room not entered has no mist")
	var towards_two: Dictionary = side_at(mist, "1", window.center("1") + Vector3.RIGHT * Grid.SIZE * 0.5)
	check(not towards_two.is_empty() and bool(towards_two["boundary"]), "Its neighbour's side towards it is a boundary")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	await frames(3)
	check(mist.place_sides.size() == 9, "The mode off shows it all again")
	window.details_shown = false
	await frames(2)
	check(not mist.place_instance.visible, "Hidden in the whole-map view")
	mist.lighting = null
	lighting.free()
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
	var catalogue: MapCatalogue = app.catalogue
	check(catalogue != null, "The explorer loaded the map")
	if catalogue == null:
		return
	var overlay: MapOverlay = app.overlay
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_MIST_LAYER))
	var listed: int = (layer["rooms"] as Dictionary).size() if layer is Dictionary else 0
	# Every misty room, and one of a place of rooms misty all round to stand in: the one with most misty rooms beside it.
	var misty: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		if not MazeMist.mist_of(catalogue, overlay, id).is_empty():
			misty[id] = true
	print("Misty rooms under the open sky: %d of the %d readings_mist.json lists" % [misty.size(), listed])
	check(listed > 200 and misty.size() >= listed * 0.9 and misty.size() <= listed, "Nearly every listed room is misty in the map")
	var ids: Array = misty.keys()
	ids.sort()
	var room: String = ""
	var best: int = 0
	for id: String in ids:
		if str(MazeMist.mist_of(catalogue, overlay, id).get("sides")) != "all" or MazeMist.has_random(catalogue, id):
			continue
		var beside: int = 0
		for side: int in range(4):
			for other: Variant in catalogue.layout.beside(id, side):
				if misty.has(str(other)):
					beside += 1
		if beside > best:
			best = beside
			room = id
	check(not room.is_empty(), "A misty place of rooms side by side")
	if room.is_empty():
		return
	app.navigator.request_room(room, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and app.window.current == room)
	await frames(4)
	var window: MapWindow = app.window
	var mist: Node = window.maze_mist
	check(mist.lighting == app.lighting, "The load binds the explorer's lighting to the mist")
	var drawn: Dictionary[String, bool] = {}
	for entry: Dictionary in mist.place_sides:
		for id: String in entry["rooms"]:
			drawn[id] = true
	print("Place mist at %s (%s): %d rooms, %d sides, %d inner" % [room, catalogue.rooms[room].get("name", ""), drawn.size(),
		mist.place_sides.size(), mist.place_sides.filter(func(entry: Dictionary) -> bool: return not bool(entry["boundary"])).size()])
	check(drawn.has(room) and mist.place_sides_of(room).size() >= 3, "The room stood in has mist on its sides")
	var wrong: Array[String] = []
	for id: String in drawn:
		if not misty.has(id) or not window.desired.has(id):
			wrong.append(id)
	check(wrong.is_empty(), "Only the window's misty rooms have it: %s" % str(wrong))
	var plain: int = 0
	for id: String in window.desired:
		if not misty.has(id):
			plain += 1
			if not mist.place_sides_of(id).is_empty():
				wrong.append(id)
	check(plain > 0 and wrong.is_empty(), "and none of its %d other rooms: %s" % [plain, str(wrong)])
	check(mist.place_instance.visible, "It shows by day in clear weather")
	check(str(app.settings.saved().get("ground_mist")) == "on", "The setting is saved, on by default")
	app.lighting.set_ground_mist("off")
	await frames(2)
	check(mist.place_sides.is_empty() and not mist.place_instance.visible and str(app.settings.saved().get("ground_mist")) == "off",
		"Off removes it, and is saved")
	app.lighting.set_ground_mist("on")
	await frames(2)
	check(not mist.place_sides.is_empty(), "On brings it back")
