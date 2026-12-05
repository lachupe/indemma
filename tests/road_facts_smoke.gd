# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const SEED: int = 606

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	check(RoadFacts.offsets({"id": "1", "rect": Rect2(-0.5, -0.5, 1, 1), "dims": Vector2.ONE, "sides": [
		{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": PackedByteArray(), "crossing": PackedVector2Array()},
		{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": PackedByteArray(), "crossing": PackedVector2Array()},
		{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": PackedByteArray(), "crossing": PackedVector2Array()},
		{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": PackedByteArray(), "crossing": PackedVector2Array()}],
		"near": PackedStringArray()}) == PackedByteArray([128, 128, 128, 128]), "a room with nobody beside it leaves every side at its middle")
	if map_path.is_empty():
		print("  no --map: the offsets are not compared")
	else:
		check_map(map_path)
	print("Road facts smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_map(map_path: String) -> void:
	var monitor := StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run(map_path)
	var opts := LayoutPipeline.Options.new()
	opts.progress = monitor
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), opts))
	var result: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	check(result.error.is_empty(), "the map is laid out %s" % result.error)
	if not result.error.is_empty():
		return
	check(monitor.state_of("ground") == "done", "the monitor saw the ground stage done")
	var input: GroundModel.GroundInput = GroundModel.prepare(result.catalogue, result.layout, result.overlay)
	check(input != null and is_same(input.layout, result.layout), "the result carries the ground's input for its layout")
	if input == null:
		return
	print("  pipeline timings: %s" % result.timings)
	print("  ground stage (loader thread): %s" % input.stats)
	LayoutPipeline.commit(result)
	var catalogue: MapCatalogue = result.catalogue
	var layout: MapLayout = catalogue.layout
	var overlay: MapOverlay = result.overlay
	var started: int = Time.get_ticks_usec()
	var after: GroundModel.GroundInput = GroundModel.prepare_for(catalogue, layout)
	var main_prepare_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(after.offsets == input.offsets and after.cells == input.cells and after.sensitive.keys() == input.sensitive.keys(),
		"the input made after commit() is the one made before it (%d rooms)" % after.offsets.size())
	print("  GroundModel.prepare_for() again on the main thread, after commit(): %.0f ms (%s)" % [main_prepare_ms, after.stats])
	var rooms: PackedStringArray = GroundModel.road_rooms(catalogue, layout)
	check(rooms.size() >= 3000, "the map has its road rooms: %d, %d of them standing on a cell, %d near a secret door, %d left" % [
		rooms.size(), int(input.stats["centred"]), int(input.stats["sensitive"]), int(input.stats["left"])])
	check(int(input.stats["left"]) == 0, "every road room is done from data")
	var policy: DiscoveryPolicy = catalogue.discovery
	var doors: Array[Array] = []
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			if MapPresentation.secret_door(exits[direction]):
				doors.append([id, direction])
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var states: Array[String] = ["Discovery off", "Discovery on, no secret found", "Discovery on, half the secrets found",
		"Discovery on, every secret found"]
	for state: int in range(states.size()):
		match state:
			0:
				policy.configure(catalogue, {}, false)
			1:
				policy.configure(catalogue, {}, true)
			2:
				for door: Array in doors:
					if rng.randf() < 0.5:
						policy.learn(door[0], door[1])
			3:
				for door: Array in doors:
					policy.learn(door[0], door[1])
		compare(catalogue, overlay, rooms, input, states[state], state == 0)

func compare(catalogue: MapCatalogue, overlay: MapOverlay, rooms: PackedStringArray, input: GroundModel.GroundInput,
		what: String, timed: bool) -> void:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
	var every := Color(1, 1, 1, 1)
	var live: Node3D = WorldTerrainScript.new()
	var differ: PackedStringArray = []
	var off_middle: int = 0
	for id: String in rooms:
		var cell: Vector2i = painted_cell(layout, id)
		var worked: PackedByteArray = live.ways.offsets_of(catalogue, id, cell, every)
		var pure: PackedByteArray = input.offsets_at(id, cell, policy.enabled, policy.secrets)
		var viewed: PackedByteArray = view_offsets(catalogue, id, cell, every)
		if worked != pure or viewed != pure:
			differ.append("%s %s (%s, the view %s)" % [id, worked, pure, viewed])
		elif worked != PackedByteArray([128, 128, 128, 128]):
			off_middle += 1
	check(differ.is_empty(), "%s: the %d road rooms' offsets from data are the room view's and those worked out on the main thread, all four sides (%d off the middle)%s" % [
		what, rooms.size(), off_middle, "" if differ.is_empty() else ": %d differ: %s" % [differ.size(), ", ".join(differ.slice(0, 8))]])
	live.free()
	var widths: Dictionary[String, Color] = {}
	for id: String in rooms:
		var ground: Array = GroundModel.room_ground(catalogue, overlay.data, id)
		widths[id] = MapHorizon.known_roads(catalogue, id, ground[2]) if ground[3] else ground[2]
	var before: Node3D = WorldTerrainScript.new()
	var took: Node3D = WorldTerrainScript.new()
	took.take_ground(input)
	var started: int = Time.get_ticks_usec()
	var worked_all: Array[PackedByteArray] = []
	for id: String in rooms:
		worked_all.append(before.ways.offsets_of(catalogue, id, painted_cell(layout, id), widths[id]))
	var worked_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	var taken_all: Array[PackedByteArray] = []
	for id: String in rooms:
		taken_all.append(took.ways.offsets_of(catalogue, id, painted_cell(layout, id), widths[id]))
	var taken_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(worked_all == taken_all, "%s: a WorldTerrain that took the input paints the offsets one working them out paints" % what)
	check(int(took.stats.get("offsets_worked_out", 0)) == 0 and int(took.stats.get("offsets_taken", 0)) == rooms.size(),
		"%s: and works none out itself (%d worked out, %d taken)" % [what, int(took.stats.get("offsets_worked_out", 0)),
		int(took.stats.get("offsets_taken", 0))])
	if timed:
		print("  main thread, %s: offsets_of() working out the %d road rooms' offsets %.0f ms (%d worked out), looking them up %.1f ms" % [
			what, rooms.size(), worked_ms, int(before.stats.get("offsets_worked_out", 0)), taken_ms])
	before.free()
	took.free()

static func view_offsets(catalogue: MapCatalogue, id: String, cell: Vector2i, widths: Color) -> PackedByteArray:
	var layout: MapLayout = catalogue.layout
	var values := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
	if MapLayout.unit_room(layout, id) and layout.rect_of(id).get_center().is_equal_approx(Vector2(cell)):
		var facts: Array[Dictionary] = RoomFacts.side_facts(catalogue, id)
		for side: int in range(4):
			if widths[side] > 0.0:
				var leaves: Dictionary = MapTerrain.road_leaves(catalogue, id, side, facts[side])
				values[side] = clampi(roundi(float(leaves["offset"]) * RoadFacts.OFFSET_STEP) + RoadFacts.OFFSET_ZERO, 0, 255)
	return values

static func painted_cell(layout: MapLayout, id: String) -> Vector2i:
	var centre: Vector2 = layout.rect_of(id).get_center()
	return Vector2i(roundi(centre.x), roundi(centre.y))
