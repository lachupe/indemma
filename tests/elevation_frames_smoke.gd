# tier: map
extends "res://tests/test_support.gd"


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")
const MapSource = preload("res://tests/map_source.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

static func land(x: int, y: int) -> float:
	return 16.0 if x == 0 and y == 1 else 10.0

func run() -> void:
	check_made_up()
	check_shell_level()
	check_lifted_step()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("Elevation frames smoke: no --map, the made-up checks alone")
	else:
		await check_map(map_path)
	print("Elevation frames smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_made_up() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"up": "2"}, {}, "At the Foot of the Scarp")
	LayoutOrder.add_room(map, "2", Vector3i(0, 1, 0), "HILLS", {"down": "1"}, {}, "Far Downs Scarp Edge")
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "FIELD", {}, {}, "A Field")
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	BakedFixture.land(layout, land)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	var solved: Dictionary = SpaceElevation.solve(map, overlay)
	check((solved["heights"] as Dictionary).is_empty(), "The solve raises no room of the world's frame: %s" % [solved["heights"]])
	check(int(solved["counts"].get("world_frame", 0)) == 2, "and counts the way up it left to the grid: %s" % [solved["counts"].get("world_frame")])
	LayoutLand.apply_elevation(layout, solved)
	for id: String in ["1", "2", "3"]:
		var middle: Vector2 = layout.rect_of(id).get_center()
		var want: float = layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
		check(is_zero_approx(layout.ground.raise_of(id)) and is_equal_approx(layout.ground.room_floor(id), want) and is_equal_approx(layout.ground.ground_under(id), want),
			"Room %s stands on the ground at its middle, %.2f, raised by nothing: floor %.2f, raised %.2f" % [id, want, layout.ground.room_floor(id), layout.ground.raise_of(id)])
	check(is_equal_approx(layout.ground.room_floor("1"), 10.0) and is_equal_approx(layout.ground.room_floor("2"), 16.0), "The foot at 10 and the edge at 16: %.2f, %.2f" % [
		layout.ground.room_floor("1"), layout.ground.room_floor("2")])
	for side: int in range(4):
		check(MapElevation.across(map, "1", side).is_empty() and MapElevation.across(map, "2", side).is_empty(),
			"No face, plinth or held wall stands across side %d of the scarp's rooms" % side)
	check(MapElevation.controls(map, "1").is_empty() and MapElevation.controls(map, "2").is_empty(), "and their ground is lifted by nothing")
	var drawn: Dictionary = LandRead.border_way(layout, "1", "up")
	check(LandRead.has_ledge(layout, "1") and str(drawn.get("kind", "")) == "stairs" and is_equal_approx(float(drawn.get("rise", 0.0)), 6.0),
		"and the way up is drawn as steps cut into the slope by the grid's rise of 6: %s" % [drawn])

static func level_land(_x: int, _y: int) -> float:
	return 10.0

func check_shell_level() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 1), "HILLS", {"east": "2"}, {}, "A Slope")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 1), "HILLS", {"west": "1"}, {}, "A Cave")
	var layout: MapLayout = map.layout
	BakedFixture.land(layout, level_land)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	LayoutLand.apply_elevation(layout, {"heights": {"2": 1.0}})
	var east: int = 1 + Grid.SIDES.find("east")
	var was_given: bool = WayRules.shell_given
	var was_rooms: Dictionary = WayRules.shell_rooms
	WayRules.shell_given = true
	WayRules.shell_rooms = {}
	check(is_equal_approx(MapElevation.controls(map, "1")[east], 0.5) and not MapElevation.controls(map, "2").is_empty(),
		"Two rooms the relief draws meet halfway: %s" % [MapElevation.controls(map, "1")])
	WayRules.shell_rooms = {"2": true}
	var beside: PackedFloat32Array = MapElevation.controls(map, "1")
	check(is_equal_approx(beside[east], 1.0), "Beside a room the cave shell draws, the ground comes up to its floor at their side: %s" % [beside])
	check(MapElevation.controls(map, "2").is_empty(), "The shell's room keeps its own level: the relief lifts nothing in it")
	WayRules.shell_rooms = {"1": true, "2": true}
	check(MapElevation.controls(map, "1").is_empty() and MapElevation.controls(map, "2").is_empty(), "Two shell rooms: the shell alone shapes their floors")
	WayRules.shell_given = was_given
	WayRules.shell_rooms = was_rooms

func check_lifted_step() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 1), "CITY", {"east": "2"}, {}, "A Street")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 1), "INDOORS", {"west": "1"}, {}, "A House")
	var layout: MapLayout = map.layout
	BakedFixture.land(layout, level_land)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	LayoutLand.apply_elevation(layout, {"heights": {"1": 2.7}})
	layout.lifted.lifts["2"] = 0.3
	layout.rects.realised["1"] = &"space:t"
	layout.rects.realised["2"] = &"space:t"
	layout.grounds["2"] = {"f": 5.6, "g": 5.3}
	var east: Dictionary = MapElevation.across(map, "1", Grid.SIDES.find("east"))
	var west: Dictionary = MapElevation.across(map, "2", Grid.SIDES.find("west"))
	var gap: float = layout.ground.floor_gap("2", "1")
	var raises: float = layout.ground.raise_of("2") - layout.ground.raise_of("1")
	check(not is_equal_approx(gap, raises), "The two stand on different grounds: floors %.2f apart, raises %.2f" % [gap, raises])
	check(is_equal_approx(float(east.get("rise", NAN)), gap) and is_equal_approx(float(west.get("rise", NAN)), -gap),
		"Beside a lifted room the step is the difference of the floors, %.2f: %s, %s" % [gap, east.get("rise"), west.get("rise")])

func check_map(map_path: String) -> void:
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = catalogue.layout
	var heights: Dictionary = {}
	var in_world: int = 0
	for room: String in layout.land.elevation:
		if layout.realised(room):
			continue
		if layout.frame_of(room) == MapLayout.WORLD:
			in_world += 1
		heights[room] = snappedf(float(layout.land.elevation[room]), 0.01)
	check(in_world == 0, "No room of the world's frame is raised: %d" % in_world)
	print("Elevation frames: %d rooms raised, all in the spaces' frames; groups %d" % [heights.size(), layout.elevation_groups.size()])
	var sampled: int = 0
	var worst: float = 0.0
	var faced: int = 0
	var names: Array = catalogue.room_table.ids()
	for k: int in range(0, names.size(), 37):
		var id: String = str(names[k])
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or layout.storey_of(id) != 0 or layout.ground.is_fixed(id):
			continue
		sampled += 1
		var middle: Vector2 = layout.rect_of(id).get_center()
		var level: float = layout.ground.reach_level(id)
		var under: float = level if not is_nan(level) else layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
		worst = maxf(worst, absf(layout.ground.room_floor(id) - under) + absf(layout.ground.raise_of(id)))
		for side: int in range(4):
			if not MapElevation.across(catalogue, id, side).is_empty():
				faced += 1
	check(sampled > 300 and worst < 0.001 and faced == 0, "%d rooms of the world stand on the ground at their middle (worst %.4f) with %d sides faced" % [sampled, worst, faced])
	world.queue_free()
	await process_frame
