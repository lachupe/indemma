# tier: map
extends "res://tests/test_support.gd"

# The second solver, limited to the frames of the spaces (docs/tasks/archive/height-field/SPEC.md section 2, step 2b). The world's
# frame stands on the grid (GroundHeight): SpaceElevation.solve() raises no room of it, a way up between two rooms
# MMapper drew side by side is the bake's constraint now, and a room's floor is the ground at its middle. An instance's or a
# patch's rooms (Moria, Unqalome) keep the heights the solve gives them.
#
# On a made-up map -- a scarp with its foot and its edge up a hidden path, the land rising 6 between them:
#
# - the solve finds the pair and raises nothing; elevation_of() is 0, floor_of() the land under each room
#   (GroundHeight.at() at the middle), surface_of() the same;
# - no face, plinth or ledge stands across a side of a room of the world's storey 0 (MapElevation.across(), controls()
#   are empty; steps_across() is not asked);
#
# With a map (the world as the game loads it: the shipped overlay layers, the land on):
#
# - no room of the world's frame is raised: LayoutLand's elevation table holds rooms of the spaces' frames only (their
#   heights were a recorded golden until 2026-10-24, red on every rebake: removed, the user's rule of 2026-10-21);
# - the floor of a sample of the world's rooms is GroundHeight.at() at the middle of their rectangle, none is raised, and
#   no side of one has a face, a plinth or a held wall (MapElevation.across() is {}).
#
#   ./run.sh --headless --script tests/elevation_frames_smoke.gd
#   ./run.sh --headless --script tests/elevation_frames_smoke.gd -- --map=/path/to/arda.xml

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const MapSource = preload("res://tests/map_source.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

## The land: the foot's cell at 10, the edge's at 16, everything else 10.
static func land(x: int, y: int) -> float:
	return 16.0 if x == 0 and y == 1 else 10.0

func run() -> void:
	check_made_up()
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
	LayoutLand.set_land(layout, land)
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
	# The way up is drawn in the form the ground between its ends gives (MapElevation grid_ledge(), round 3): a rise of 6 over 16 is steps cut
	# into the slope; nothing is raised for it.
	var drawn: Dictionary = LayoutLand.border_way(layout, "1", "up")
	check(LayoutLand.has_ledge(layout, "1") and str(drawn.get("kind", "")) == "stairs" and is_equal_approx(float(drawn.get("rise", 0.0)), 6.0),
		"and the way up is drawn as steps cut into the slope by the grid's rise of 6: %s" % [drawn])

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
		# A room of a miniature is solved in the miniature's own frame, then drawn as a world rect (layout.realised(id)):
		# its frame_of() is the world's, but its height is of the solve over that non-world frame. Not a world room's.
		if layout.realised(room):
			continue
		if layout.frame_of(room) == MapLayout.WORLD:
			in_world += 1
		heights[room] = snappedf(float(layout.land.elevation[room]), 0.01)
	check(in_world == 0, "No room of the world's frame is raised: %d" % in_world)
	print("Elevation frames: %d rooms raised, all in the spaces' frames; groups %d" % [heights.size(), layout.elevation_groups.size()])
	# A sample of the world's rooms: the ground at their middle, no face across any side.
	var sampled: int = 0
	var worst: float = 0.0
	var faced: int = 0
	var names: Array = catalogue.rooms.keys()
	for k: int in range(0, names.size(), 37):
		var id: String = str(names[k])
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or layout.storey_of(id) != 0:
			continue
		sampled += 1
		var middle: Vector2 = layout.rect_of(id).get_center()
		# A room of water stands at its reach's level, over the bed the bake let down under it (bake2, water.json).
		var level: float = layout.ground.reach_level(id)
		var under: float = level if not is_nan(level) else layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
		worst = maxf(worst, absf(layout.ground.room_floor(id) - under) + absf(layout.ground.raise_of(id)))
		for side: int in range(4):
			if not MapElevation.across(catalogue, id, side).is_empty():
				faced += 1
	check(sampled > 300 and worst < 0.001 and faced == 0, "%d rooms of the world stand on the ground at their middle (worst %.4f) with %d sides faced" % [sampled, worst, faced])
	world.queue_free()
	await process_frame
