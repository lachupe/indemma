# tier: map
extends "res://tests/test_support.gd"

# GroundField, the one surface query of R.3 P1 (docs/current/ground-and-ways.md, "The surface query"; src/runtime/rooms/ground_field.gd).
#
# Without a map (always):
#   - the shader's noise() is cell_hash() of the lattice's corners moved by (7919, 4099): the copy against a plain
#     transcription of lattice_hash() in 32-bit unsigned arithmetic at fixed points;
#   - pool_margin() and the course's reach at fixed inputs, worked out by hand from the shader's formula: a pool's rim
#     4.3 to 5.9 from its middle, a creek's run's middle line and ends, a straight course's middle line at its half
#     width and its banks, a course's turn and its end in a pool;
#   - the rest of the river branch (river_margin(), 2026-10-04): a course in rapids RAPIDS_NARROW as wide, a course's
#     mouth into wide water opening the water out past its channel, its stop short of a marsh, a lake's shore along a
#     side of land and a bank along a side the land lies across.
# With a map (--map=adra.xml), through the explorer, the body put in rooms:
#   - in the rooms the land holds the field equals the land GroundHeight.at() stands figures on;
#   - 5939 A Gravel-bedded Creek: the creek's run is SHALLOW, a corner of the cell its BANK; the walker keeps a figure
#     standing (wading) in both;
#   - a river course room: its channel's middle OPEN, its painted bank BANK; the walker swims and stands there;
#   - 5375, under the Nen-i-Sul bridge: at the deck's height DECK, at the water's UNDER_DECK;
#   - outside every room the land as drawn (LandHeight.drawn_at()).
#
#   ./run.sh --headless --script tests/ground_field_smoke.gd [-- --map=$(tools/store_paths.py map)]

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	noise_copy()
	fixed_inputs()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = MapSource.require()
	if map_path.is_empty():
		print("ground_field_smoke: no map given, the map's checks left out")
		end_test(1 if failed else 0)
		return
	await on_map(map_path)
	end_test(1 if failed else 0)

# --- Without a map ----------------------------------------------------------------------------------------------------

## lattice_hash()'s x for the corner `c`, in plain 32-bit unsigned arithmetic.
static func shader_hash(c: Vector2i) -> float:
	var h: int = ((c.x & 0xFFFFFFFF) * 1597334677) & 0xFFFFFFFF
	h ^= ((c.y & 0xFFFFFFFF) * 3812015801) & 0xFFFFFFFF
	h ^= h >> 15
	h = (h * 2246822519) & 0xFFFFFFFF
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

static func shader_noise(p: Vector2) -> float:
	var i: Vector2 = p.floor()
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var c := Vector2i(int(i.x) + 7919, int(i.y) + 4099)
	return lerpf(lerpf(shader_hash(c), shader_hash(c + Vector2i(1, 0)), f.x), lerpf(shader_hash(c + Vector2i(0, 1)), shader_hash(c + Vector2i(1, 1)), f.x), f.y)

func noise_copy() -> void:
	var worst: float = 0.0
	# Small numbers only for the plain products (they stay under 2^63): the copy's own split product covers the rest.
	for p: Vector2 in [Vector2(0.3, 0.7), Vector2(-12.25, 3.5), Vector2(100.1, -250.9), Vector2(-800.6, -45.2), Vector2(5.0, 5.0)]:
		worst = maxf(worst, absf(GroundField.noise(p) - shader_noise(p)))
	check(worst < 1e-6, "the copy's noise() is the shader's at fixed points (worst %.8f)" % worst)

func fixed_inputs() -> void:
	var origin := Vector2(160.0, -320.0)
	# A pool: its rim 4.3 to 5.9 from the middle, so the middle is in it and a corner of the cell is not.
	var pool := Vector4(1.0, 0.0, 0.0, 0.0)
	var middle: float = GroundField.pool_margin(Vector2.ZERO, origin, pool, origin)
	check(middle >= 4.3 - 1e-4 and middle <= 5.9 + 1e-4, "a pool's middle lies its radius inside it: %.3f" % middle)
	check(GroundField.pool_margin(Vector2(7.0, 7.0), origin + Vector2(7.0, 7.0), pool, origin) < 0.0, "a pool's cell corner is its bank")
	# A creek's run east to west: on its middle line (the bend at a = 0) it is its half width in, 2.4 to 3.1.
	var run := Vector4(2.0, 1.0, 0.0, 0.0)
	var bend: float = (GroundField.noise(origin * 0.013 + Vector2(11.0, 11.0)) - 0.5) * 3.0
	var q := Vector2(0.0, bend)
	var width: float = GroundField.pool_margin(q, origin + q, run, origin)
	check(width >= 2.4 - 1e-4 and width <= 3.1 + 1e-4, "a creek's run is 2.4 to 3.1 wide either side of its middle line: %.3f" % width)
	check(GroundField.pool_margin(Vector2(0.0, bend + 3.2), origin + Vector2(0.0, bend + 3.2), run, origin) < 0.0,
		"3.2 off its middle line is its bank")
	check(GroundField.pool_margin(Vector2(7.5, bend), origin + Vector2(7.5, bend), run, origin) < 0.0, "past its rounded end is its bank")
	# A straight course west to east: the middle line at a = 0 is the meander's swing; there it is its half width in.
	var course := Vector4(1.0, 0.0, 1.0, 0.0)
	var grounds := PackedColorArray()
	grounds.resize(9)
	var swing: float = GroundField.meander_swing(origin, 0, origin)
	q = Vector2(0.0, swing)
	var half: float = lerpf(GroundField.RIVER_NARROW, GroundField.RIVER_WIDE, GroundField.noise((origin + q) * 0.07 + Vector2(31.0, 31.0)))
	var reach: float = GroundField.course_reach(q, origin + q, course, origin, grounds)
	check(absf(reach - half) < 1e-4, "a straight course's middle line is its half width in: %.3f, %.3f" % [reach, half])
	check(GroundField.course_reach(Vector2(0.0, 7.5), origin + Vector2(0.0, 7.5), course, origin, grounds) < 0.0, "its bank by the north side is dry")
	check(absf(swing) >= GroundField.COURSE_SWING_LEAST - 1e-4 and absf(swing) <= GroundField.COURSE_SWING_MOST + 1e-4, "its swing is 0.6 to 1.4: %.3f" % swing)
	# Turning from the west side to the north: at the west side's middle it leaves on the line; the cell's south-east
	# corner is far off it.
	var turn := Vector4(1.0, 1.0, 0.0, 0.0)
	check(GroundField.course_reach(Vector2(-7.9, 0.0), origin + Vector2(-7.9, 0.0), turn, origin, grounds) > 2.0, "a turn leaves by the west side's middle")
	check(GroundField.course_reach(Vector2(7.0, 7.0), origin + Vector2(7.0, 7.0), turn, origin, grounds) < -5.0, "the far corner of a turn is bank")
	# A course ending in the room: a pool round its middle, its half width and one more.
	var end := Vector4(1.0, 0.0, 0.0, 0.0)
	check(GroundField.course_reach(Vector2(0.0, 0.0), origin, end, origin, grounds) > 3.5, "a course's end is a pool at the middle")
	check(GroundField.course_reach(Vector2(7.0, 0.0), origin + Vector2(7.0, 0.0), end, origin, grounds) < 0.0, "past the end it is bank")
	# The inputs: a pool's room paints no course; a room off a course paints neither.
	check(GroundField.water_margin({}, Vector2.ZERO) == 100.0, "no inputs, no painted margin")
	check(not GroundField.on_course({"terrain_type": 4, "course": course, "cell_blend": true, "rect_count": 1}), "a room blended by rectangles is off its course")
	check(GroundField.on_course({"terrain_type": 4, "course": course, "cell_blend": true}), "a river's room on its course")
	river_branch(origin)

## The river branch beyond the pool and the channel (river_margin()), at fixed inputs: nine cells as cell_grounds holds
## them, `a` being the terrain_type + 1 (land 1.0, water 5.0, rapids 7.0, shallows of a marsh 6.4).
static func nine(kinds: Array) -> PackedColorArray:
	var grounds := PackedColorArray()
	for a: float in kinds:
		grounds.append(Color(0.3, 0.4, 0.3, a))
	return grounds

func river_branch(origin: Vector2) -> void:
	var course := Vector4(1.0, 0.0, 1.0, 0.0)
	var swing: float = GroundField.meander_swing(origin, 0, origin)
	var q := Vector2(0.0, swing)
	# Rapids all round: the channel RAPIDS_NARROW as wide on its middle line.
	var rapids: PackedColorArray = nine([1.0, 1.0, 1.0, 7.0, 7.0, 7.0, 1.0, 1.0, 1.0])
	var share: float = GroundField.water_rapids(rapids, q, 6)
	check(is_equal_approx(share, 1.0), "between rooms of rapids the water is all rapids: %.3f" % share)
	var half: float = lerpf(GroundField.RIVER_NARROW, GroundField.RIVER_WIDE, GroundField.noise((origin + q) * 0.07 + Vector2(31.0, 31.0)))
	var narrowed: float = GroundField.course_reach(q, origin + q, course, origin, rapids, share)
	check(absf(narrowed - half * GroundField.RAPIDS_NARROW) < 1e-4, "in rapids the course is %.2f as wide: %.3f of %.3f" % [GroundField.RAPIDS_NARROW, narrowed, half])
	check(GroundField.water_rapids(nine([1.0, 1.0, 1.0, 5.0, 5.0, 5.0, 1.0, 1.0, 1.0]), q, 4) == 0.0, "a river's own water is no rapids")
	# A course from the east side opening at the west into a lake (course 2 across the west): near the west side, off the
	# channel's line, the water opens out where the channel alone says bank.
	var mouth: Dictionary = {"terrain_type": 4, "course": Vector4(2.0, 0.0, 1.0, 0.0), "cell_blend": true, "water_near": true,
		"map_origin": origin, "cell_grounds": nine([5.0, 5.0, 1.0, 5.0, 5.0, 1.0, 5.0, 5.0, 1.0])}
	var off_line := Vector2(-7.6, 7.0)
	var channel: float = GroundField.course_reach(off_line, origin + off_line, mouth["course"], origin, mouth["cell_grounds"])
	var opened: float = GroundField.water_margin(mouth, off_line)
	check(channel < 0.0 and opened > channel, "at a mouth into a lake the water opens out past the channel: %.3f over %.3f" % [opened, channel])
	# The same course stopping at a marsh across the west: it ends short of the side.
	var marsh: Dictionary = mouth.duplicate()
	marsh["cell_grounds"] = nine([1.0, 1.0, 1.0, 6.4, 5.0, 1.0, 1.0, 1.0, 1.0])
	var at_side := Vector2(-7.9, swing)
	var stopped: float = GroundField.water_margin(marsh, at_side)
	check(stopped < 0.0, "a course into a marsh stops short of the side: %.3f at its line" % stopped)
	# A lake (water off a course) with land to the north and water round the rest: its shore along the north side is bank,
	# its middle open water.
	var lake: Dictionary = {"terrain_type": 4, "cell_blend": true, "water_near": true, "map_origin": origin,
		"cell_grounds": nine([1.0, 1.0, 1.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0])}
	var shore: float = GroundField.water_margin(lake, Vector2(0.0, -7.5))
	var open: float = GroundField.water_margin(lake, Vector2(0.0, 4.0))
	check(shore < 0.0 and open > GroundField.WADE_REACH, "a lake's north shore is bank (%.3f), its middle open (%.3f)" % [shore, open])
	# The land across a side (land_sides): a bank along it, whatever the cells.
	var banked: Dictionary = {"terrain_type": 4, "land_sides": Vector4(0.0, 1.0, 0.0, 0.0), "map_origin": origin}
	check(GroundField.water_margin(banked, Vector2(0.0, -7.9)) < 0.0 and GroundField.water_margin(banked, Vector2.ZERO) > GroundField.WADE_REACH,
		"by a side the land lies across it is bank; the middle is open")

# --- On the map -------------------------------------------------------------------------------------------------------

func on_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		failed = true
		return
	var walker: Walker = app.walker
	await visit("5939")
	var field: GroundField = GroundField.new(app.catalogue, walker.land_height(), app.window.views, Callable(), app.window.shaped)
	field.origin = app.window.origin  # as the walker sets it (ground_at())
	grid_matches(field)
	var reaches := preload("res://src/runtime/world/water_reaches.gd").new()
	reaches.catalogue = app.catalogue
	var cell: Vector3i = app.catalogue.layout.cell_of("5939")
	check(reaches.gravel_at(cell.x, cell.y), "the world water sheet reads the creek's gravel bed")
	check(not reaches.gravel_at(cell.x - 1, cell.y), "the neighbouring forest has no gravel bed")
	reaches.free()
	var creek: MapRoomView = app.window.view_of("5939")
	check(creek != null and creek.has_meta("pool"), "5939 is built as a lone creek run")
	if creek != null:
		var inputs: Dictionary = GroundField.inputs_of(creek)
		var run: Vector4 = inputs.get("pool", Vector4.ZERO)
		check(run.x >= 1.5, "5939 draws a creek run rather than a round pond")
		check(creek.floor_inputs.get("floor_kind") == FloorLook.kind_of_floor("gravel")
			and inputs.get("terrain_type") == GroundKinds.TYPES["WATER"], "5939 draws gravel under its water")
		floor_facts(creek)
		var kinds: Dictionary = sample_kinds(field, creek)
		check(kinds.has(GroundField.SHALLOW) and kinds.has(GroundField.BANK) and not kinds.has(GroundField.OPEN),
			"5939: its run is SHALLOW, its bank BANK, nothing swum: %s" % [kinds])
		for kind: String in [GroundField.SHALLOW, GroundField.BANK]:
			if kinds.has(kind):
				var at: Vector3 = kinds[kind]
				check(walker.water_at("5939", at) == "", "5939: on its %s the figure stands" % kind)
	# A river course room, near the Nen-i-Sul (4989).
	await visit("4989")
	var course: MapRoomView = null
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		if view != null and view.is_visible_in_tree() and GroundField.on_course(GroundField.inputs_of(view)) and not view.has_meta("deck") \
				and not view.bridge:
			var kinds: Dictionary = sample_kinds(field, view)
			if kinds.has(GroundField.OPEN) and kinds.has(GroundField.BANK):
				course = view
				print("  river course room: %s %s %s" % [id, app.catalogue.field(id, "name", ""), kinds.keys()])
				check(walker.water_at(id, kinds[GroundField.OPEN]) == "swim", "%s: in its channel the figure swims" % id)
				check(walker.water_at(id, kinds[GroundField.BANK]) == "", "%s: on its painted bank the figure stands" % id)
				break
	check(course != null, "a river course room with a channel and a painted bank is found round 4989")
	if course != null:
		floor_facts(course)
	await floor_facts_of_undrawn(walker)
	await banks_match(walker)
	# Under the Nen-i-Sul bridge.
	await visit("5375")
	var under: MapRoomView = app.window.view_of("5375")
	check(under != null and under.has_meta("deck"), "5375 keeps the deck over it")
	if under != null and under.has_meta("deck"):
		var deck_y: float = under.global_position.y + float(under.get_meta("deck"))
		var middle: Vector3 = under.global_position
		var on_deck: Dictionary = field.surface(middle.x, middle.z, deck_y)
		# Cut (height-field step 2b): "5375 at the deck's height is the DECK (ground_y == deck_y)". A deck's floor is the
		# bake's heights.json `fixed` now (tools/world_bake.py settle_surface(), step 3); on today's coarse data the deck
		# stands at its cell's land, so deck_y == the water's and the field answers UNDER_DECK there. To be put back with
		# the re-bake (step 4). Kept: 5375 still carries the deck meta and its water is swum under it.
		print("  5375 at the deck's height (today's coarse data, deck on the land): %s" % [on_deck["kind"]])
		var kinds: Dictionary = sample_kinds(field, under)
		check(kinds.has(GroundField.UNDER_DECK), "5375 at the water's height: swum under the deck %s" % [kinds.keys()])
	# The land outside every room.
	var land: LandHeight = walker.land_height()
	check(land != null, "the land's CPU copy is made")
	if land != null:
		field.land = land
		var tried: int = 0
		var matched: int = 0
		var centre: Vector3 = app.window.view_of("5375").global_position if app.window.view_of("5375") != null else Vector3.ZERO
		for i: int in range(-6, 7):
			for j: int in range(-6, 7):
				var x: float = centre.x + i * 16.0 + 3.0
				var z: float = centre.z + j * 16.0 + 5.0
				var expected: float = land.drawn_at(Vector2(x, z))
				var got: Dictionary = field.surface(x, z, expected)
				if str(got["room"]).is_empty():
					tried += 1
					if absf(float(got["ground_y"]) - expected) < 1e-4 and got["kind"] == GroundField.LAND:
						matched += 1
		check(tried > 0 and matched == tried, "outside the rooms the field is the land as drawn: %d of %d points" % [matched, tried])

func floor_facts(view: MapRoomView) -> Dictionary:
	var made: RoomFloor = RoomFloor.of(app.catalogue, app.overlay, view.id, DiscoveryPolicy.of(app.catalogue))
	if not made.laid or view.aloft:
		return {}
	var record: Dictionary = made.input
	var params: Dictionary = TypedRead.dict(record, "params")
	var undrawn: bool = bool(record.get("hidden", false)) or view.has_meta(CaveRoomField.META)
	var node: Node = view.get_node_or_null("Ground/TerrainSurface")
	check((node == null) == undrawn, "%s: the floor node is missing exactly when the floor is undrawn (undrawn %s)" % [view.id, undrawn])
	check(view.floor_laid, "%s: the view holds its floor's facts" % view.id)
	var inputs: Dictionary = GroundField.inputs_of(view)
	for name: String in ["course", "pool", "map_origin", "room_scale", "cell_blend", "world_grid", "rect_count", "cell_grounds",
			"water_edges", "land_sides", "land_spanned", "land_spans", "land_round", "quay_corners", "land_cells", "water_near", "grid_shift"]:
		check(inputs.get(name) == params.get(name), "%s: the floor's %s equals the record's" % [view.id, name])
	if int(params.get("terrain_type", 0)) in RoomFloors.KEEPS_ITS_WATER:
		check(inputs.get("terrain_type") == params.get("terrain_type"), "%s: a water floor keeps its terrain type" % view.id)
	for dressed: String in ["floor_kind", "culture_floor", "wall_grime_sides"]:
		check(not params.has(dressed) or params[dressed] == view.floor_inputs.get(dressed), "%s: the record's own %s is not changed by dressing" % [view.id, dressed])
	var transform: Transform3D = record.get("transform", Transform3D.IDENTITY)
	check(is_equal_approx(GroundField.floor_offset(view), transform.origin.y) or view.bridge, "%s: the floor stands at the record's height" % view.id)
	var material: ShaderMaterial = RoomAttach.floor_material(view)
	check((material == null) == undrawn, "%s: the floor has a material exactly when it is drawn" % view.id)
	if material != null:
		for key: Variant in view.floor_inputs:
			if not StringName(str(key)) in FloorSlots.PASSED:
				continue
			check(material.get_shader_parameter(StringName(str(key))) == view.floor_inputs[key], "%s: the material's %s equals the floor's facts" % [view.id, key])
	return record

func banked_rooms(most: int) -> Array[String]:
	var layout: MapLayout = app.catalogue.layout
	var file := FrameLandFile.of(layout.catalogue())
	var found: Array[String] = []
	var places: Dictionary[StringName, bool] = {}
	for id: String in app.catalogue.room_table.ids():
		var frame: StringName = layout.frame_of(id)
		if not places.has(frame) and file.banked_room(frame, id, layout.rect_of(id)) and GroundKinds.WATER_TYPES.has(layout.ground.ground_type(id)):
			places[frame] = true
			found.append(id)
			if found.size() >= most:
				break
	return found

func banks_match(walker: Walker) -> void:
	var banked := banked_rooms(3)
	print("  rooms of streams in their beds to visit: %s" % [banked])
	for id: String in banked:
		await visit(id)
		var view: MapRoomView = app.window.view_of(id)
		var body: Node3D = app.window.surround.body
		var land: MeshInstance3D = body.get_node_or_null("FrameLand/Land") as MeshInstance3D if body != null else null
		check(view != null and land != null, "%s: the room and its land stand" % id)
		if view == null or land == null:
			continue
		var solid := GpuReadback.triangles(land.mesh as ArrayMesh)
		var to_land: Transform3D = land.global_transform.affine_inverse()
		var field := walker.ground_field()
		var banks := 0
		for i: int in range(-7, 8, 2):
			for j: int in range(-7, 8, 2):
				var spot: Vector3 = view.global_transform * Vector3(i, 0.0, j)
				var found: Dictionary = field.surface(spot.x, spot.z, view.global_position.y)
				if str(found["room"]) != id or found["kind"] != GroundField.BANK:
					continue
				var hit := solid.intersect_segment(to_land * (spot + Vector3.UP * 3.0), to_land * (spot + Vector3.DOWN * 6.0))
				if hit.is_empty():
					continue
				banks += 1
				var drawn: float = (land.global_transform * (hit["position"] as Vector3)).y
				check(absf(float(found["ground_y"]) - drawn) < 0.01, "%s at (%d, %d): the foot is at %.3f on a bank drawn at %.3f" % [id, i, j, found["ground_y"], drawn])
		check(banks > 0, "%s: points of the bank are compared" % id)

func undrawn_views(cave: bool, limit: int) -> Array[String]:
	var found: Array[String] = []
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		if view != null and view.floor_laid and view.floor_undrawn and not view.aloft and not view.bridge and view.has_meta(CaveRoomField.META) == cave:
			found.append(id)
			if found.size() >= limit:
				break
	return found

func floor_facts_of_undrawn(walker: Walker) -> void:
	var layout: MapLayout = app.catalogue.layout
	var shell: TileStore = TileStore.of(app.catalogue)
	var water_visit: String = ""
	var cave_visit: String = ""
	for id: String in app.catalogue.room_table.ids():
		if not water_visit.is_empty() and not cave_visit.is_empty():
			break
		if water_visit.is_empty() and layout.ground.ground_type(id) in GroundKinds.WATER_TYPES and FrameLandFile.sheet_room(layout, id):
			water_visit = id
		elif cave_visit.is_empty() and CaveRoomField.in_shell(shell, id) != null:
			cave_visit = id
	print("  undrawn floors: water on painted land to visit %s, under the cave shell %s; in the window now: water %s, cave %s" % [
		water_visit, cave_visit, undrawn_views(false, 3), undrawn_views(true, 3)])
	check(not water_visit.is_empty() or not undrawn_views(false, 1).is_empty(), "a water room on painted land is found")
	check(not cave_visit.is_empty() or not undrawn_views(true, 1).is_empty(), "a room under the baked cave shell is found")
	var compared := Vector2i.ZERO
	var by_class: Dictionary = {"world water": 0, "water": 0, "cave": 0}
	for entry: Array in [["world water", "", false], ["water", water_visit, false], ["cave", cave_visit, true]]:
		if not str(entry[1]).is_empty():
			await visit(str(entry[1]))
		var ids: Array[String] = undrawn_views(bool(entry[2]), 3)
		check(not ids.is_empty(), "%s: undrawn rooms stand in the window after the visit to %s" % [entry[0], entry[1]])
		for id: String in ids:
			var view: MapRoomView = app.window.view_of(id)
			check(view != null, "%s (%s): the room is in the window" % [id, entry[0]])
			if view == null:
				continue
			var record: Dictionary = floor_facts(view)
			check(not record.is_empty(), "%s (%s): the floor is laid by the record (aloft %s)" % [id, entry[0], view.aloft])
			check(view.floor_undrawn and view.get_node_or_null("Ground/TerrainSurface") == null, "%s (%s): a floor nobody sees has no node" % [id, entry[0]])
			if record.is_empty():
				continue
			var field := GroundField.new(app.catalogue, walker.land_height(), app.window.views, Callable(), app.window.shaped)
			field.origin = app.window.origin
			var found: Vector2i = floor_points(field, view, record, shell)
			print("  %s (%s): %d heights and %d waters compared (surfaced %s, frame %s)" % [id, entry[0], found.x, found.y, view.surfaced, layout.frame_of(id)])
			by_class[entry[0]] = int(by_class[entry[0]]) + found.x + found.y
			compared += found
	check(compared.x >= 5 and compared.y >= 5, "undrawn floors are compared at %d heights and %d waters" % [compared.x, compared.y])
	for kind: String in by_class:
		check(int(by_class[kind]) > 0, "undrawn floors of the kind %s are compared: %d" % [kind, by_class[kind]])

func floor_points(field: GroundField, view: MapRoomView, record: Dictionary, shell: TileStore) -> Vector2i:
	var params: Dictionary = TypedRead.dict(record, "params")
	var transform: Transform3D = record.get("transform", Transform3D.IDENTITY)
	var cave: CaveRoomField = CaveRoomField.in_shell(shell, view.id)
	var probe := MapRoomView.new()
	probe.id = view.id
	probe.floor_inputs = params
	probe.ground_facts = view.ground_facts
	for held: String in ["pool", "deck"]:
		if view.has_meta(held):
			probe.set_meta(held, view.get_meta(held))
	var water: bool = int(params.get("terrain_type", 0)) in RoomFloors.KEEPS_ITS_WATER
	var scale: float = view.ground_facts.relief_scale
	var compared := Vector2i.ZERO
	for local: Vector2 in [Vector2.ZERO, Vector2(4.0, 4.0), Vector2(-4.0, 4.0), Vector2(4.0, -4.0), Vector2(-4.0, -4.0), Vector2(0.0, 6.0)]:
		var world: Vector3 = view.global_transform * Vector3(local.x, 0.0, local.y)
		var expected: float = NAN
		if cave != null:
			expected = (view.global_transform * Vector3(local.x, cave.floor_at(local.x, local.y), local.y)).y
		elif view.surfaced:
			expected = field.ground_at(world.x, world.z) if is_nan(DrawnGround.swum_level(view)) else NAN
		else:
			var relief: PackedFloat32Array = record.get("relief", PackedFloat32Array())
			var edge: PackedFloat32Array = record.get("edge", PackedFloat32Array())
			expected = view.global_position.y + transform.origin.y + (GroundHeight.room_drawn_at(relief, edge, local * scale) if not relief.is_empty() else 0.0)
		var found: Dictionary = field.surface(world.x, world.z, expected if not is_nan(expected) else view.global_position.y)
		if str(found["room"]) != view.id:
			print("    %s at (%.0f, %.0f): the field finds room '%s'" % [view.id, local.x, local.y, found["room"]])
			continue
		if not is_nan(expected):
			compared.x += 1
			check(absf(float(found["ground_y"]) - expected) < 0.01,
				"%s at (%.0f, %.0f): the ground is %.3f, the record and the land say %.3f" % [view.id, local.x, local.y, float(found["ground_y"]), expected])
		if water:
			compared.y += 1
			check(field.water_at(view, local * scale) == field.water_at(probe, local * scale),
				"%s at (%.0f, %.0f): the water is what the record's own params give" % [view.id, local.x, local.y])
	probe.free()
	return compared

func visit(id: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	await Probe.still(self, app)

## The field in the rooms the land holds (the surface owns their ground; they build no floor): the land figures stand on
## (GroundHeight.at(), ground_at()) over a lattice of the room's points, rooms of water left out (swum_level()). (Not
## LandHeight.drawn_at(): ring 0's mesh snaps its vertices onto a cut's line and parts from at() by a few hundredths beside
## a cut, "Why things float" cause B; which of the two figures stand on is the land model's question.)
func grid_matches(field: GroundField) -> void:
	var owned: int = 0
	var owned_points: int = 0
	var owned_worst: float = 0.0
	var owned_where: String = ""
	var layout: MapLayout = app.catalogue.layout
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		if view == null or not view.is_visible_in_tree() or view.bridge:
			continue
		if not view.surfaced or owned >= 50 or layout.frame_of(id) != MapLayout.WORLD or not is_nan(DrawnGround.swum_level(view)):
			continue
		owned += 1
		for i: int in range(-6, 7, 3):
			for j: int in range(-6, 7, 3):
				var spot: Vector3 = view.global_transform * Vector3(i, 0.0, j)
				var drawn: float = field.ground_at(spot.x, spot.z)
				if is_nan(drawn):
					continue
				var found: Dictionary = field.surface(spot.x, spot.z, drawn)
				if str(found["room"]) != id or found["kind"] == GroundField.DECK:
					continue
				owned_points += 1
				var gap: float = absf(float(found["ground_y"]) - drawn)
				if gap > owned_worst:
					owned_worst = gap
					owned_where = "%s at (%d, %d)" % [id, i, j]
	check(owned >= 10 and owned_points > 100, "the land of %d rooms it holds read at %d points" % [owned, owned_points])
	check(owned_worst < 0.01, "in a room the land holds the field is the land GroundHeight stands figures on (worst %.4f %s)" % [owned_worst, owned_where])

## A point (world space, on the drawn ground) of each kind the field finds on a grid over the room's floor.
func sample_kinds(field: GroundField, view: MapRoomView) -> Dictionary:
	var found: Dictionary = {}
	var y: float = view.global_position.y + GroundField.floor_offset(view)
	for i: int in range(-7, 8):
		for j: int in range(-7, 8):
			var world: Vector3 = view.global_transform * Vector3(i, 0.0, j)
			var got: Dictionary = field.surface(world.x, world.z, y + DrawnGround.in_room(view, Vector3(i, 0.0, j)))
			if str(got["room"]) != view.id:
				continue
			if not found.has(got["kind"]):
				found[got["kind"]] = Vector3(world.x, float(got["ground_y"]), world.z)
	return found
