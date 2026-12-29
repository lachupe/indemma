# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const PassProbe = preload("res://tools/pass_ground_probe.gd")

const APART_MORE: float = 0.3

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	falls_keep_no_floor(map)
	ways(map)
	var stand: String = mountain_room(map)
	check(not stand.is_empty(), "The map has a room of mountains on the land")
	if not stand.is_empty():
		app.navigator.confirm_room(stand, true)
		app.window.reload_visuals(true)
		if not await await_until(func() -> bool: return app.window.drawn_whole(), 60.0, "a mountain room's surroundings built"):
			return
		await country(map)
		hanging(map, stand)
	end_test(1 if failed else 0)

func mountain_room(map: MapCatalogue) -> String:
	for id: String in map.room_table.ids():
		if map.layout.frame_of(id) == MapLayout.WORLD and map.layout.cell_of(id).z == 0 and map.field(id, "terrain", "FIELD") == "MOUNTAINS" \
				and not map.layout.deathtrap(id):
			return id
	return ""

func falls_keep_no_floor(map: MapCatalogue) -> void:
	var falls: int = 0
	var floored: PackedStringArray = []
	var worded: int = 0
	var level: int = 0
	var unlike: PackedStringArray = []
	for id: String in map.room_table.ids():
		if not map.layout.deathtrap(id):
			continue
		if BakedRooms.flag(map, id, "undrawn"):
			falls += 1
			if ElevationRead.level_floor(map.layout, id) or map.placed(id):
				floored.append(id)
			continue
		worded += 1
		var as_any_room: bool = map.layout.frame_of(id) == MapLayout.WORLD and map.layout.built_or_dug(id) \
			and absf(map.layout.ground.raise_of(id)) <= ElevationRead.SAME
		level += 1 if as_any_room else 0
		if not map.placed(id) or (as_any_room and not ElevationRead.level_floor(map.layout, id)):
			unlike.append(id)
	check(falls > 0 and floored.is_empty(), "No undrawn deathtrap is placed or keeps the level floor of a hall (%d undrawn): %s" % [falls, floored.slice(0, 8)])
	check(level > 0 and unlike.is_empty(), "A deathtrap drawn by its words is placed, and a built one on the ground keeps its level floor (%d drawn, %d on the ground): %s" % [
		worded, level, unlike.slice(0, 8)])

func ways(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var rooms: int = 0
	var sides: int = 0
	var lone: PackedStringArray = []
	var hilly: PackedStringArray = []
	var tilted: PackedStringArray = []
	var apart: PackedStringArray = []
	var worst_tilt: float = 0.0
	var worst_apart: float = 0.0
	var apart_before: int = 0
	var apart_after: int = 0
	var worst_bed: float = 0.0
	var stepped: PackedStringArray = []
	var measured: int = 0
	var unshaped: int = 0
	var reliefs: Dictionary = {}
	var shape_of := func(id: String) -> Array:
		if not reliefs.has(id):
			var relief: PackedFloat32Array = TerrainFacts.relief_of(map, id)
			var edge: PackedFloat32Array = TerrainFacts.land_edge(map, id)
			if relief.is_empty() and not edge.is_empty():
				relief = TerrainFacts.flat_relief(map, id)
			reliefs[id] = [relief, edge]
		return reliefs[id]
	for id: String in map.room_table.ids():
		var bits: int = TerrainFacts.way_sides(map, id)
		if bits == 0:
			continue
		rooms += 1
		var shape: Array = shape_of.call(id)
		var relief: PackedFloat32Array = shape[0]
		var edge: PackedFloat32Array = shape[1]
		for side: int in range(4):
			if bits & (1 << side) == 0:
				continue
			sides += 1
			var other: String = str(layout.beside(id, side)[0])
			if TerrainFacts.way_sides(map, other) & (1 << ((side + 2) % 4)) == 0:
				lone.append("%s %s" % [id, Grid.SIDES[side]])
				continue
			if relief.is_empty():
				unshaped += 1
				continue
			var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
			var across := Vector2(-out.y, out.x)
			var hill: float = 0.0
			var tilt: float = 0.0
			for k: int in range(1, 17):
				var at: Vector2 = out * 0.5 * k
				hill = maxf(hill, GroundHeight.room_hills_at(relief, at))
				if 0.5 * k >= ReliefMaths.WAY_START:
					tilt = maxf(tilt, absf(GroundHeight.room_ground_at(relief, edge, at + across * 1.5) - GroundHeight.room_ground_at(relief, edge, at - across * 1.5)))
			if hill > 0.001:
				hilly.append("%s %s %.2f" % [id, Grid.SIDES[side], hill])
			worst_tilt = maxf(worst_tilt, tilt)
			if tilt > 0.05:
				tilted.append("%s %s %.2f" % [id, Grid.SIDES[side], tilt])
			var theirs: Array = shape_of.call(other)
			if (theirs[0] as PackedFloat32Array).is_empty():
				unshaped += 1
				continue
			measured += 1
			var step: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
			var off: float = 0.0
			var was: float = 0.0
			var bare: PackedFloat32Array = without_ways(relief)
			var their_bare: PackedFloat32Array = without_ways(theirs[0])
			var grown: float = 0.0
			var grown_at: float = 0.0
			var on_bed: float = 0.0
			for k: int in range(-12, 13):
				var along: Vector2 = across * 0.5 * k
				var now: float = absf(GroundHeight.room_ground_at(relief, edge, out * 8.0 + along)
					- (step + GroundHeight.room_ground_at(theirs[0], theirs[1], -out * 8.0 + along)))
				var before: float = absf(GroundHeight.room_ground_at(bare, edge, out * 8.0 + along)
					- (step + GroundHeight.room_ground_at(their_bare, theirs[1], -out * 8.0 + along)))
				off = maxf(off, now)
				was = maxf(was, before)
				if now - before > grown:
					grown = now - before
					grown_at = 0.5 * k
				if absf(0.5 * k) <= 1.5:
					on_bed = maxf(on_bed, now)
			worst_apart = maxf(worst_apart, grown)
			worst_bed = maxf(worst_bed, on_bed)
			apart_before += 1 if was > 0.02 else 0
			apart_after += 1 if off > 0.02 else 0
			if on_bed > 0.02:
				stepped.append("%s %s %.2f" % [id, Grid.SIDES[side], on_bed])
			if grown > APART_MORE:
				apart.append("%s %s %.2f more at %.1f along it (%.2f, %.2f before)" % [id, Grid.SIDES[side], grown, grown_at, off, was])
	print("the ways of hill and mountain country: %d rooms, %d sides; worst tilt across a bed %.3f; worst step between the two rooms on a bed's own stretch of their side %.3f; sides whose two rooms stand more than 0.02 apart somewhere along them: %d without the ways, %d with them, the most a bed adds anywhere %.3f" % [
		rooms, sides, worst_tilt, worst_bed, apart_before, apart_after, worst_apart])
	print("the ways' sides: %d held against every rule, %d with a room that has no relief to read, %d whose other room has no way" % [measured, unshaped, lone.size()])
	check(measured + unshaped + lone.size() == sides and measured > unshaped,
		"Most sides with a way have both rooms' relief to be held against: %d of %d, %d without" % [measured, sides, unshaped])
	check(rooms > 300, "The map has roads and trails through hill and mountain country: %d rooms" % rooms)
	check(lone.is_empty(), "Both rooms of a side have the way or neither (%d sides): %s" % [sides, lone.slice(0, 8)])
	check(hilly.is_empty(), "No hills stand on a way's line: %d, %s" % [hilly.size(), hilly.slice(0, 8)])
	check(stepped.is_empty(), "On a bed's own stretch of their side (1.5 either way) the two rooms lay the same ground: %d, %s" % [stepped.size(), stepped.slice(0, 8)])
	check(apart.is_empty(), "Off the bed a way adds no more than %.2f to a step the two rooms' grounds had along their side (the same grounds without their ways): %d, %s" % [
		APART_MORE, apart.size(), apart.slice(0, 8)])

static func without_ways(relief: PackedFloat32Array) -> PackedFloat32Array:
	var bare: PackedFloat32Array = relief.duplicate()
	if bare.size() > ReliefMaths.LAND_AT:
		bare[ReliefMaths.LAND_AT] = float(int(bare[ReliefMaths.LAND_AT]) & ~(ReliefMaths.WAY_MASK << ReliefMaths.WAY_AT))
	return bare

func country(map: MapCatalogue) -> void:
	var surface: Object = app.world_surface
	if surface == null or not bool(surface.get("loaded")):
		check(false, "The world surface is loaded")
		return
	var inputs: LandInputsFile = app.world_terrain.land_inputs
	if inputs == null:
		check(false, "The land's baked inputs, which hold its country, are read")
		return
	var image: Image = inputs.country()
	var layout: MapLayout = map.layout
	var at := func(cell: Vector3i) -> float:
		return image.get_pixel(cell.x - int(surface.get("west")), int(surface.get("north")) - cell.y).r
	var mountains: Dictionary = {}
	for id: String in map.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD and layout.cell_of(id).z == 0 and map.field(id, "terrain", "FIELD") == "MOUNTAINS":
			mountains[layout.cell_of(id)] = true
	var dark: int = 0
	for cell: Vector3i in mountains:
		dark += 1 if at.call(cell) <= 0.99 else 0
	check(not mountains.is_empty() and dark == 0, "Every cell of a mountain room reads above 0.99 in the baked country: %d of %d do not" % [dark, mountains.size()])
	var none: int = 0
	var fields: int = 0
	for id: String in map.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0 or map.field(id, "terrain", "FIELD") != "FIELD" \
				or mountains.has(layout.cell_of(id)):
			continue
		fields += 1
		none += 1 if at.call(layout.cell_of(id)) == 0.0 else 0
	check(fields > 1000 and none == fields, "No room of fields takes the mountains' ground (but one sharing its cell with a mountain room): %d of %d at none" % [none, fields])
	var rings: Array[ShaderMaterial] = app.world_terrain.materials
	var pictured := func() -> bool:
		return not rings.is_empty() and rings[0].get_shader_parameter("land_place") != null \
			and rings[0].get_shader_parameter("far_levels") != null
	await await_frames_until(pictured, 60.0)
	check(pictured.call(), "The land's rings read the pictures the mountains' country is painted into (land_place, far_levels)")

func hanging(map: MapCatalogue, stand: String) -> void:
	var layout: MapLayout = map.layout
	var all: Array = []
	for other: MapRoomView in app.window.views.values():
		if other != null and other.is_visible_in_tree():
			all.append(other)
	var land: LandHeight = app.walker.land_height()
	var solid: Dictionary = PassProbe.solid_index(all)
	var cell: Vector3i = layout.cell_of(stand)
	var hung: PackedStringArray = []
	var pieces: int = 0
	for other: MapRoomView in all:
		var there: Vector3i = layout.cell_of(other.id)
		if layout.frame_of(other.id) != MapLayout.WORLD or absi(there.x - cell.x) > 1 or absi(there.y - cell.y) > 1:
			continue
		var ground_node: Node = RoomGroundFrame.ground_node(other)
		var shapes: Array[Node] = other.find_children("*", "GeometryInstance3D", true, false)
		if other.edge_layer != null:
			for claim: Array in other.edge_layer.claimed_by(other):
				if bool(claim[2]):
					shapes.append_array((claim[0] as Node).find_children("*", "GeometryInstance3D", true, false))
		for found: Node in shapes:
			var shape := found as GeometryInstance3D
			if not shape.is_visible_in_tree() or not (shape is MeshInstance3D or shape is MultiMeshInstance3D) or ground_node.is_ancestor_of(shape):
				continue
			for box: AABB in Audit.piece_boxes(shape):
				if box.size.y < 0.3:
					continue
				pieces += 1
				var centre: Vector3 = box.get_center()
				var least: float = INF
				for k: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
					least = minf(least, PassProbe.air_under(solid, land, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box))
				if least > PassProbe.HANGING:
					var named: String = "%s %s" % [other.id, PassProbe.piece_name(other, shape)]
					if named.contains("/" + RoomExits.SIGN_PREFIX):
						continue
					hung.append("%s %.2f" % [named, least])
	check(pieces > 0 and hung.is_empty(), "Nothing of %s and the eight rooms round it hangs more than %.1f over everything solid under it (%d pieces): %s" % [
		stand, PassProbe.HANGING, pieces, hung])
