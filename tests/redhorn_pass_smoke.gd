# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")
const PassProbe = preload("res://tools/pass_ground_probe.gd")
const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const APART_MORE: float = 0.3
const DOME: String = "15161"
const GRID_TOLERANCE: float = 0.2
const BOULDERS: String = "15257"

const ROAD: Array[String] = ["15164", "15165", "15166", "15167", "116221", "116223", "15248", "15247", "15251", "15253",
	"15254", "15255", "15256", "15257", "15258", "15259", "15260", "15261", "15262", "15263", "15264", "15265", "15266",
	"15269", "15270", "15271", "15268", "15267", "15275", "15276", "15277", "116314", "16493", "16500", "16501", "16449",
	"16448", "16287", "16288", "16289", "16290", "16291", "16292", "16293"]
const ORDERS: Array = [["15163", "15164"], ["15164", "15165"], ["15165", "15166"], ["15166", "15167"], ["15167", "116221"],
	["116221", "116223"], ["15248", "116223"], ["15248", "15247"], ["116223", "15247"], ["15247", "15251"],
	["15251", "15253"], ["15253", "15254"], ["15254", "15255"], ["15256", "15255"], ["15257", "15256"],
	["15258", "15257"], ["15259", "15258"], ["15260", "15259"], ["15260", "15261"], ["15261", "15262"],
	["15262", "15263"], ["15263", "15264"], ["15264", "15265"], ["15265", "15266"], ["15269", "15266"],
	["15269", "15270"], ["15271", "15270"], ["15268", "15271"], ["15275", "15267"], ["15276", "15275"],
	["15277", "15276"], ["116314", "15277"], ["16493", "116314"], ["16500", "16493"], ["16501", "16500"],
	["16449", "16501"], ["16287", "16448"], ["16288", "16287"], ["16289", "16288"]]
const FALLS: Array = [["15270", 0, "Down the near-drop southwest, a thin canyon winds down"],
	["15270", 3, "Down the near-drop southwest"],
	["15269", 0, "Beyond the western edge of the trail, the ground slopes very sharply down"],
	["15263", 3, "Descending east, the path runs along the west lip of a narrow canyon"],
	["15265", 3, "The wind whips through the canyon neck below"]]
const MOUNTAIN_END: String = "16289"
const SAME: float = 0.05

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var made: Dictionary = {}
	var parsed: Variant = BakeFolder.read_world()
	if parsed is Dictionary:
		made = parsed
	var applied: Array = ((made.get("heights", {}) as Dictionary).get("layer", {}) as Dictionary).get("applied", [])
	if not applied.has("redhorn"):
		skip("the area redhorn is not baked into data/world (world.json: not applied); the road's land is the heightmap's (TODO B.5)")
		return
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
	for id: String in ROAD + ["15163"]:
		if not map.room_table.has(id):
			skip("the map has no room %s of the Redhorn Pass" % id)
			return
	var layout: MapLayout = map.layout
	var floors: PackedStringArray = []
	for id: String in ROAD:
		floors.append("%s %.1f" % [id, layout.ground.room_floor(id)])
	print("the road's floors: ", ", ".join(floors))

	var broken: PackedStringArray = []
	for pair: Array in ORDERS:
		var low: float = layout.ground.room_floor(str(pair[0]))
		var high: float = layout.ground.room_floor(str(pair[1]))
		if high <= low - SAME:
			broken.append("%s %.1f over %s %.1f" % [pair[0], low, pair[1], high])
	check(broken.is_empty(), "Every order the words state along the road holds (%d): %s" % [ORDERS.size(), broken])
	var plateau_climb: float = layout.ground.room_floor("15255") - layout.ground.room_floor("15166")
	check(plateau_climb > SAME, "The road climbs from 15166 to the icy plateau 15255: %.1f" % plateau_climb)
	var crest_climb: float = layout.ground.room_floor("15266") - layout.ground.room_floor("15260")
	check(crest_climb > SAME, "The road climbs from the plateau of 15260 to the crest 15266: %.1f" % crest_climb)
	var crest: float = layout.ground.room_floor("15266")
	var over: PackedStringArray = []
	for id: String in ROAD:
		if id != "15266" and layout.ground.room_floor(id) > crest + 0.25:
			over.append("%s %.1f" % [id, layout.ground.room_floor(id)])
	check(over.is_empty(), "The crest 15266 (%.1f) is the road's highest room: %s" % [crest, over])
	var steep: PackedStringArray = []
	for k: int in range(ROAD.find(MOUNTAIN_END)):
		var step: float = absf(layout.ground.room_floor(ROAD[k + 1]) - layout.ground.room_floor(ROAD[k]))
		if step > Grid.LEVEL_HEIGHT + SAME:
			steep.append("%s-%s %.1f" % [ROAD[k], ROAD[k + 1], step])
	check(steep.is_empty(), "Every step along the road is walked (%.1f at most, the bake's rough_step_max): %s" % [Grid.LEVEL_HEIGHT, steep])

	app.navigator.confirm_room("15266", true)
	app.window.reload_visuals(true)
	if not await await_until(falls_built, 60.0, "the crest's rooms built"):
		return
	for fall: Array in FALLS:
		var side: int = int(fall[1])
		var beside: Array = layout.beside(str(fall[0]), side)
		var other: String = str(beside[0]) if not beside.is_empty() else ""
		var drop: float = layout.ground.room_floor(str(fall[0])) - layout.ground.room_floor(other) if not other.is_empty() else 0.0
		if other.is_empty():
			var middle: Vector2 = layout.rect_of(str(fall[0])).get_center()
			var out := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
			var half: float = (layout.rect_of(str(fall[0])).size.x if side % 2 == 0 else layout.rect_of(str(fall[0])).size.y) * 0.5
			var lowest: float = INF
			for reach: float in [4.0, 8.0, 12.0]:
				var at: Vector2 = middle + out * (half + reach / Grid.SIZE)
				lowest = minf(lowest, layout.ground.at(at.x * Grid.SIZE, -at.y * Grid.SIZE))
			other = "the land"
			drop = layout.ground.room_floor(str(fall[0])) - lowest
		check(drop >= 5.0,
			"%s's side %d is a cliff down (%s): to %s, %.1f below" % [fall[0], side, fall[2], other, drop])
	ways(map)
	country(map)
	await drawn(map)
	await falls_and_gates(map)
	end_test(1 if failed else 0)

func falls_and_gates(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var fall: String = "15252"
	check(layout.deathtrap(fall) and not ElevationRead.level_floor(layout, fall), "Bottom of a Crevice (15252) is a fall and keeps no level floor of a hall")
	var held: PackedStringArray = []
	var stone: PackedStringArray = []
	for id: String in ["15251", "15254", "15279"]:
		for side: int in range(4):
			if not fall in layout.beside(id, side):
				continue
			if not str(MapElevation.across(map, id, side).get("held", "")).is_empty():
				held.append(id)
			if str(MapPresentation.boundary(map, app.overlay, id, side)["kind"]) == "stone":
				stone.append(id)
	check(held.is_empty(), "No room round it has a side the fall holds: %s" % [held])
	check(stone.is_empty(), "nor a wall of dressed stone towards it: %s" % [stone])
	var surface: Object = app.world_surface
	var image: Image = app.world_terrain.country
	if image == null:
		check(false, "The land's country is shown")
		return
	var cell: Vector3i = layout.cell_of(fall)
	var share: float = image.get_pixel(cell.x - int(surface.get("west")), int(surface.get("north")) - cell.y).r
	check(share > 0.95, "The fall's cell is the mountains' ground, as the land round the pass is: %.2f" % share)
	app.navigator.confirm_room("15254", true)
	if not await await_until(func() -> bool: return app.window.drawn_whole(), 60.0, "15254's rooms built"):
		return
	var south_of: MapRoomView = app.window.view_of("15254")
	var dive: float = 0.0
	var apart: float = 0.0
	for along: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		var at := Vector3(along, 0.0, -7.9)
		var here: Vector3i = layout.cell_of("15254")
		var land: float = GroundHeight.land_drawn(layout, Vector2(here.x + at.x / Grid.SIZE, here.y - at.z / Grid.SIZE)) - SurfaceRank.LAND_UNDER - layout.ground.room_floor("15254")
		dive = maxf(dive, -RoomGroundFrame.ground_here(south_of, at))
		apart = maxf(apart, absf(RoomGroundFrame.ground_here(south_of, at) - land))
	check(apart <= 2.0, "15254's ground meets the land drawn in the fall's cell along its north side: %.1f apart at the most (4.0 before 2026-10-08); %.1f under its floor at the most (not held)" % [apart, dive])
	check(str(MapPresentation.boundary(map, app.overlay, "15279", 0)["kind"]) == "rock" and str(MapPresentation.boundary(map, app.overlay, "15279", 1)["kind"]) == "rock",
		"Mountain Trail's west and north sides are rock")
	var door: Dictionary = MapPresentation.boundary(map, app.overlay, BOULDERS, 1)
	check(str(door["kind"]) == "rock" and bool(door["door"]) and not bool(door["mouth"]), "The looserocks door is a door in a bank of rock, no cave's mouth: %s" % door)
	app.navigator.confirm_room(BOULDERS, true)
	if not await await_until(func() -> bool: return app.window.drawn_whole(), 60.0, "15257's rooms built"):
		return
	var way_row: Dictionary = {}
	for key: String in WayRecords.sides(map):
		var candidate: Dictionary = WayRecords.sides(map)[key]
		var rooms: Array = (candidate.get("faces", {}) as Dictionary).values().map(func(face: Dictionary) -> String: return str(face.get("room", "")))
		if BOULDERS in rooms and "15279" in rooms:
			way_row = candidate
	check(not way_row.is_empty() and str(way_row.get("drawer", "")) == WayObject.DRAWER, "The looserocks door has the bake's row, drawn by WayObject")
	if way_row.is_empty():
		return
	var hidden_face: String = ""
	for f: String in way_row["faces"]:
		if bool(way_row["faces"][f].get("secret", false)):
			hidden_face = f
	check(not hidden_face.is_empty() and str(way_row["faces"][hidden_face]["room"]) == BOULDERS and way_row["faces"][hidden_face].get("cover") is Dictionary,
		"The looserocks door is hidden from 15257, with a cover the bake names: %s" % [way_row["faces"].get(hidden_face)])
	if hidden_face.is_empty():
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var was_enabled: bool = policy.enabled
	for enabled: bool in [false, true]:
		policy.enabled = enabled
		var known: bool = policy.row_known(way_row)
		var covers: Array[Node] = []
		for holder: String in [BOULDERS, "15279"]:
			for way: WayObject in WayObject.of_view(app.window.view_of(holder)):
				if str(way.row.get("key", "")) == str(way_row["key"]):
					way.refresh()
					covers.append_array(way.find_children(WayObject.COVER_NODE, "Node3D", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()))
		if known:
			check(covers.is_empty(), "The looserocks door, known (discovery %s), stands no cover: %d" % ["on" if enabled else "off", covers.size()])
		else:
			check(covers.size() == 1, "The hidden looserocks door, unknown (discovery %s), stands one cover on 15257's face: %d" % ["on" if enabled else "off", covers.size()])
	policy.enabled = was_enabled
	for holder: String in [BOULDERS, "15279"]:
		for way: WayObject in WayObject.of_view(app.window.view_of(holder)):
			way.refresh()

func ways(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	check(TerrainFacts.way_sides(map, DOME) == 0b0011 and TerrainFacts.way_sides(map, BOULDERS) == 0b1100,
		"15161's trail leaves west and north, 15257's east and south (its way north is a hidden door): %d, %d" % [
			TerrainFacts.way_sides(map, DOME), TerrainFacts.way_sides(map, BOULDERS)])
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
	var image: Image = app.world_terrain.country
	if image == null:
		check(false, "The land's country is shown")
		return
	var layout: MapLayout = map.layout
	var at := func(cell: Vector3i) -> float:
		return image.get_pixel(cell.x - int(surface.get("west")), int(surface.get("north")) - cell.y).r
	var cell: Vector3i = layout.cell_of(BOULDERS)
	var open: PackedStringArray = []
	var grass: PackedStringArray = []
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			if layout.rooms_at(MapLayout.WORLD, there).is_empty():
				open.append("%d,%d %.2f" % [there.x, there.y, at.call(there)])
				if at.call(there) < 0.9:
					grass.append("%d,%d %.2f" % [there.x, there.y, at.call(there)])
	check(at.call(cell) > 0.99 and open.size() >= 5 and grass.is_empty(),
		"The land round 15257's trail is the mountains' ground (its cell %.2f; the %d cells of open land within two cells: %s)" % [at.call(cell), open.size(), open])
	var mountains: Dictionary = {}
	for id: String in map.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD and layout.cell_of(id).z == 0 and map.field(id, "terrain", "FIELD") == "MOUNTAINS":
			mountains[layout.cell_of(id)] = true
	var none: int = 0
	var fields: int = 0
	for id: String in map.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0 or map.field(id, "terrain", "FIELD") != "FIELD" \
				or mountains.has(layout.cell_of(id)):
			continue
		fields += 1
		none += 1 if at.call(layout.cell_of(id)) == 0.0 else 0
	check(fields > 1000 and none == fields, "No room of fields takes the mountains' ground (but one sharing its cell with a mountain room): %d of %d at none" % [none, fields])
	var rings: Array = app.world_terrain.materials
	check(not rings.is_empty() and bool((rings[0] as ShaderMaterial).get_shader_parameter("country_on"))
		and (rings[0] as ShaderMaterial).get_shader_parameter("world_land") is Texture2DArray,
		"The land's rings read the mountains' country (country_on, world_land)")

func drawn(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	app.window.radius = 3
	for id: String in [DOME, BOULDERS]:
		if not app.navigator.request_room(id, true):
			check(false, "Room %s can be stood in" % id)
			continue
		await FiguresProbe.settle(self, app)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "Room %s is built" % id)
			continue
		var height_at := func(at: Vector2) -> float: return DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y))
		for side: int in range(4):
			if TerrainFacts.way_sides(map, id) & (1 << side) == 0:
				continue
			var profile: Vector2 = PassProbe.way_profile(height_at, side)
			var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
			var across := Vector2(-out.y, out.x)
			var level: float = 0.0
			for k: int in range(8, 17):
				level = maxf(level, absf(float(height_at.call(out * 0.5 * k + across * 1.5)) - float(height_at.call(out * 0.5 * k - across * 1.5))))
			print("  %s's way %s on the floor as drawn: %.2f across it, %.2f off its even grade" % [id, Grid.SIDES[side], level, profile.x])
		var all: Array = []
		for other: MapRoomView in app.window.views.values():
			if other != null and other.is_visible_in_tree():
				all.append(other)
		var index: Dictionary = Audit.ground_index(all)
		var land: LandHeight = app.walker.land_height()
		var props: Node = view.get_node_or_null("Props")
		var seated: int = 0
		var over: PackedStringArray = []
		for holder: Node in (props.get_children() if props != null else []):
			var whole := AABB()
			var first: bool = true
			for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
				for box: AABB in Audit.piece_boxes(found as GeometryInstance3D):
					whole = box if first else whole.merge(box)
					first = false
			if first or whole.size.y < 0.05:
				continue
			var centre: Vector3 = whole.get_center()
			var low: float = INF
			for k: Vector2 in [Vector2.ZERO, Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
				var ground: float = Audit.lowest_at(index, layout, land, view, Vector2(centre.x + whole.size.x * k.x, centre.z + whole.size.z * k.y), whole.position.y)
				if not is_nan(ground):
					low = minf(low, ground)
			if low == INF:
				continue
			seated += 1
			if whole.position.y - low > GRID_TOLERANCE:
				over.append("%s %+.2f" % [holder.name, whole.position.y - low])
		check(over.is_empty(), "%s's props stand on the ground drawn under them (%d): %s" % [id, seated, over])
		if id == DOME:
			var scree: int = 0
			var stones: int = 0
			if view.wall_groups.size() > 3 and view.wall_groups[3] != null:
				for found: Node in view.wall_groups[3].find_children("*", "MultiMeshInstance3D", true, false):
					if str(found.get_meta("style", "")) == "scree" and (found as MultiMeshInstance3D).is_visible_in_tree():
						scree += 1
						stones += (found as MultiMeshInstance3D).multimesh.instance_count
			if layout.ground.owns(Vector2i(layout.cell_of(view.id).x, layout.cell_of(view.id).y)):
				print("  15161's south side: the surface owns it, its scree band is retired until R5 (%d batches)" % scree)
			else:
				check(scree >= 4 and stones >= 10, "15161's south side is drawn as scree (\"a steep slope covered by fallen boulders\"): %d batches, %d stones" % [scree, stones])
		else:
			var leaf: MeshInstance3D = null
			var key: String = ""
			for way: WayObject in WayObject.of_view(view):
				if key.is_empty() and way.direction() == "north":
					key = str(way.row.get("key", ""))
			for holder: String in [BOULDERS, "15279"]:
				var held: MapRoomView = app.window.view_of(holder)
				if held == null:
					continue
				for way: WayObject in WayObject.of_view(held):
					if leaf == null and not key.is_empty() and str(way.row.get("key", "")) == key:
						var drawn: Array[Node] = way.find_children("*", "MeshInstance3D", true, false)
						if not drawn.is_empty():
							leaf = drawn[0] as MeshInstance3D
			if not BakedEdges.door_on(map, "15257", 1).has("leaf"):
				print("Redhorn: no baked door look yet (FEAT.217): 15257's screen is not checked")
				continue
			check(leaf != null, "15257's way north is closed by its rock screen (WayObject's cover or leaf)")
			if leaf != null:
				var box: AABB = leaf.global_transform * leaf.mesh.get_aabb()
				var centre: Vector3 = box.get_center()
				var low: float = INF
				var high: float = -INF
				for k: Vector2 in [Vector2.ZERO, Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
					var ground: float = Audit.lowest_at(index, layout, land, view, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box.position.y)
					if not is_nan(ground):
						low = minf(low, ground)
						high = maxf(high, ground)
				check(box.position.y - low <= GRID_TOLERANCE and high - box.position.y <= 1.4,
					"The rock screen closing 15257's way north stands on the ground drawn under it: its foot %+.2f over the lowest and %+.2f under the highest (it hung 1.54 over)" % [
						box.position.y - low, high - box.position.y])
		var solid: Dictionary = PassProbe.solid_index(all)
		var cell: Vector3i = layout.cell_of(id)
		var hanging: PackedStringArray = []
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
						hanging.append("%s %.2f" % [named, least])
		check(pieces > 0 and hanging.is_empty(), "Nothing of %s and the eight rooms round it hangs more than %.1f over everything solid under it (%d pieces): %s" % [
			id, PassProbe.HANGING, pieces, hanging])

func falls_built() -> bool:
	for fall: Array in FALLS:
		if app.window.view_of(str(fall[0])) == null:
			return false
	return true
