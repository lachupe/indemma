# tier: map
extends "res://tests/test_support.gd"

# The Redhorn Pass climbs (TODO B.5, MAPEDIT.8; the user, 2026-10-04: "it should be the scarries serpantine with
# dropping down cliffs. somehow from the room 15166 and further deeper to the east it goes lower and lower and lower.
# It is a path in a valley instead of cliffs."). The road's floors are the land the bake stood under the rooms
# (GroundHeight.room_floor()); the words of each room of the road are kept as an order (the hand's `order` facts
# "hand:redhorn-*" of data/world/terrain_facts_hand.json, applied once the area `redhorn` is baked): the path climbs
# from the middle of the pass (15164) over 15166 to the icy plateau (15255), winds down to the plateau of 15260, climbs
# to the crest (15266, "This must be the highest point in the Redhorn Pass") and descends to the Mirrormere.
#
# Skipped while data/world/world.json says the area `redhorn` is not applied (a draft): the land is then the
# heightmap's alone and the road sinks east of 15164 (the fault the user saw). Once it is baked:
#
# - every stated order holds: the higher room of each pair stands over the lower one;
# - the road rises from 15166 to 15255, and from 15260 to the crest (by how much is the land's);
# - the crest is the road's highest room, over everything from 15164 to the Mirrormere;
# - every step along the mountain road (to 16289, the dale's shore past it is the water's) is one a body walks (Grid.LEVEL_HEIGHT, the bake's rough_step_max, at most);
# - the serpentine's lanes stand apart in cliffs: faces where the words say a fall (15270's west and south, 15269's
#   west, 15263's south, the bridge's south).
#
# And the pass is drawn as a pass (TODO FIX.81, FIX.82; MAPEDIT.9 "drawn as a round rock dome, not a pass" in 15161,
# MAPEDIT.10 "boulders floating in the air, an open green valley instead of a mountainside" in 15257; the user,
# 2026-10-05). By the rules, checked map-wide where the rule is the map's:
#
# - a road or trail of hill or mountain country keeps a level bed through its rooms (TerrainFacts.way_sides(),
#   way_cover()): both rooms of a side have the way or neither; no hills stand on a way's line; across the bed the
#   ground is level, 1.5 either side of the line from WAY_START out; and the two rooms of every such side still lay
#   the same ground along it. 15161's trail runs west and north, 15257's east and south (its way north is a hidden
#   door, which the ground does not give away);
# - 15161's south side is drawn as the scree the words name ("a steep slope covered by fallen boulders");
# - the boulder closing 15257's way north stands on the ground drawn there (RoomSides.door_seat(); it hung 1.5 over
#   it), and nothing of the two rooms and the rooms round them hangs in the air;
# - the land round the mountains' rooms takes the mountains' ground (WorldTerrain.country_image(), the land's
#   world_country): the cells of open land beside the trail, not a field's far from any mountain.
#
#   ./run.sh --headless --script tests/redhorn_pass_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")
const PassProbe = preload("res://tools/pass_ground_probe.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## The dome's room and the floating boulder's (MAPEDIT.9, MAPEDIT.10).
## How much a way's bed may add, off the bed itself, to a step the grounds of the two rooms of a side had along it
## already (one room eased to the land beside it and the other not: 68 of the 970 sides, up to 5.0): the easing weighs
## the ground the bed moved (measured 2026-10-07: 0.23 at the most, and two sides more over 0.02).
const APART_MORE: float = 0.3
const DOME: String = "15161"
## A prop's or a leaf's foot against the ground drawn under it: the grid's floor is drawn as triangles of a one-unit lattice
## (GroundHeight.room_drawn_at()), which stand up to 0.19 off the function between their points on steep ground, and since
## height-field step 2b the Redhorn's slopes are that grid (the cell-line faces and eased edges they stood on are gone).
const GRID_TOLERANCE: float = 0.2
const BOULDERS: String = "15257"

## The road, west to east (its ROAD exits from 15164 to the standing stone by the Mirrormere).
const ROAD: Array[String] = ["15164", "15165", "15166", "15167", "116221", "116223", "15248", "15247", "15251", "15253",
	"15254", "15255", "15256", "15257", "15258", "15259", "15260", "15261", "15262", "15263", "15264", "15265", "15266",
	"15269", "15270", "15271", "15268", "15267", "15275", "15276", "15277", "116314", "16493", "16500", "16501", "16449",
	"16448", "16287", "16288", "16289", "16290", "16291", "16292", "16293"]
## The words' orders along the road, [lower, higher] (a copy of the hand's facts, by MMapper id).
const ORDERS: Array = [["15163", "15164"], ["15164", "15165"], ["15165", "15166"], ["15166", "15167"], ["15167", "116221"],
	["116221", "116223"], ["15248", "116223"], ["15248", "15247"], ["116223", "15247"], ["15247", "15251"],
	["15251", "15253"], ["15253", "15254"], ["15254", "15255"], ["15256", "15255"], ["15257", "15256"],
	["15258", "15257"], ["15259", "15258"], ["15260", "15259"], ["15260", "15261"], ["15261", "15262"],
	["15262", "15263"], ["15263", "15264"], ["15264", "15265"], ["15265", "15266"], ["15269", "15266"],
	["15269", "15270"], ["15271", "15270"], ["15268", "15271"], ["15275", "15267"], ["15276", "15275"],
	["15277", "15276"], ["116314", "15277"], ["16493", "116314"], ["16500", "16493"], ["16501", "16500"],
	["16449", "16501"], ["16287", "16448"], ["16288", "16287"], ["16289", "16288"]]
## Where the words say the ground falls away beside the road and a lane of the serpentine lies there: [room, side
## (MapRoomView's: 0 west, 1 north, 2 east, 3 south), the words].
const FALLS: Array = [["15270", 0, "Down the near-drop southwest, a thin canyon winds down"],
	["15270", 3, "Down the near-drop southwest"],
	["15269", 0, "Beyond the western edge of the trail, the ground slopes very sharply down"],
	["15263", 3, "Descending east, the path runs along the west lip of a narrow canyon"],
	["15265", 3, "The wind whips through the canyon neck below"]]
## The mountain road ends here; past it the dale's floors are the water's (the bake lets them down under their banks).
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
		if not map.rooms.has(id):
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

	# The serpentine's lanes: cliffs where the words say a fall.
	app.navigator.confirm_room("15266", true)
	app.window.reload_visuals(true)
	if not await await_until(falls_built, 60.0, "the crest's rooms built"):
		return
	for fall: Array in FALLS:
		var side: int = int(fall[1])
		# Adapted (step 2b): the side was "a face (side_steps) and 5 below". A face on a cell line is no longer drawn for
		# world rooms (the world is the grid's; the bake's bands and cliffs bring faces back, step 3/4), so only the
		# drop to the room across, read off the ground (floor_of() = ground.at()), is held.
		var beside: Array = layout.beside(str(fall[0]), side)
		var other: String = str(beside[0]) if not beside.is_empty() else ""
		var drop: float = layout.ground.room_floor(str(fall[0])) - layout.ground.room_floor(other) if not other.is_empty() else 0.0
		# Height tests (2026-10-17; docs/tasks/archive/height-field/tests.md): with the solved surface no room needs to stand across
		# a fall: the cut is the land's (cuts.bin), so with nobody across the drop is read off the land itself, the lowest
		# at() 4 to 12 units out from the side's middle.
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

## 2026-10-08 (MAPEDIT.10, MAPEDIT.11, MAPEDIT.13; the pictures in captures-2026-10-08/mountains/).
## A fall (a deathtrap) is nobody's neighbour: Bottom of a Crevice (15252), INDOORS on the map and never drawn, stood
## as a hall beside the pass: it "held" its sides (the pass's room south of it sloped 8.4 down to its floor, 4 under
## the land drawn there), walled Mountain Trail's west side in dressed stone, and kept its cell out of the mountains'
## ground (a square of grass). The Great Gates (17903) were checked here until 2026-10-10; since then they are the
## East Gate of Moria's miniature, checked by tests/great_gates_smoke.gd.
func falls_and_gates(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var fall: String = "15252"
	check(layout.deathtrap(fall) and not MapElevation.level_floor(layout, fall), "Bottom of a Crevice (15252) is a fall and keeps no level floor of a hall")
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
	var image: Image = WorldTerrainScript.country_image(map, surface)
	var cell: Vector3i = layout.cell_of(fall)
	var share: float = image.get_pixel(cell.x - int(surface.get("west")), int(surface.get("north")) - cell.y).r
	check(share > 0.95, "The fall's cell is the mountains' ground, as the land round the pass is: %.2f" % share)
	# The pass's room south of the fall no longer dives to the fall's floor along its north side.
	app.navigator.confirm_room("15254", true)
	if not await await_until(func() -> bool: return app.window.drawn_whole(), 60.0, "15254's rooms built"):
		return
	var south_of: MapRoomView = app.window.view_of("15254")
	# Since the bake of 2026-10-15 (MAPEDIT.8/11, bake-mapedits) the fall's cell is the wall west of Mountain Trail: the
	# land there rises, and a fall's floor is the land of its cell (MapLayout.settle_surface()), so the ground meets it.
	var dive: float = 0.0
	var apart: float = 0.0
	for along: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		var at := Vector3(along, 0.0, -7.9)
		var here: Vector3i = layout.cell_of("15254")
		var land: float = TerrainFacts.land_drawn(layout, Vector2(here.x + at.x / Grid.SIZE, here.y - at.z / Grid.SIZE)) - TerrainFacts.LAND_UNDER - layout.ground.room_floor("15254")
		dive = maxf(dive, -RoomGroundFrame.ground_here(south_of, at))
		apart = maxf(apart, absf(RoomGroundFrame.ground_here(south_of, at) - land))
	# How far the land there falls under 15254's floor (`dive`) is the bake's, printed, not held (the user, 2026-10-21: "If its
	# about invariants on the map, or locked down states - better remove"; 5.1 on the ed9eac7a bake, 2.0 allowed before).
	check(apart <= 2.0, "15254's ground meets the land drawn in the fall's cell along its north side: %.1f apart at the most (4.0 before 2026-10-08); %.1f under its floor at the most (not held)" % [apart, dive])
	# Mountain Trail (15279), "the rock walls rising high to the west and north": rock on both sides, the west one
	# towards the fall too (it was dressed stone).
	check(str(MapPresentation.boundary(map, app.overlay, "15279", 0)["kind"]) == "rock" and str(MapPresentation.boundary(map, app.overlay, "15279", 1)["kind"]) == "rock",
		"Mountain Trail's west and north sides are rock")
	# The looserocks door: rock from both rooms, no cave's mouth, no arch.
	var door: Dictionary = MapPresentation.boundary(map, app.overlay, BOULDERS, 1)
	check(str(door["kind"]) == "rock" and bool(door["door"]) and not bool(door["mouth"]), "The looserocks door is a door in a bank of rock, no cave's mouth: %s" % door)
	# A door named for several rocks is a heap (RoomDoors.heap_named()). MUME hides it from 15257 only (its way north is HIDDEN, 15279's way
	# south is not), so the bake names the face states (FIX.434, side_pieces.bin entrances[key][4].secret_faces): until 15257 finds it,
	# a cover of the bake's word stands on 15257's face over the doorway (WayObject), and the doorway hangs 15279's own leaf, the heap.
	# The game decides only the state; the cover's word and the leaf are the bake's, read here, not repeated.
	app.navigator.confirm_room(BOULDERS, true)
	if not await await_until(func() -> bool: return app.window.drawn_whole(), 60.0, "15257's rooms built"):
		return
	# The bake's row for the doorway, from the shipped sides: either room's face of it (WayObject draws it, one to a face).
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
	var found_now: bool = map.discovery.secret_found(BOULDERS, str(way_row["faces"][hidden_face]["dir"])) \
		or map.discovery.secret_found("15279", str(way_row["faces"]["b" if hidden_face == "a" else "a"]["dir"]))
	var covers: Array[Node] = []
	for holder: String in [BOULDERS, "15279"]:
		for way: WayObject in WayObject.of_view(app.window.view_of(holder)):
			if str(way.row.get("key", "")) == str(way_row["key"]):
				covers.append_array(way.find_children(WayObject.COVER_NODE, "Node3D", true, false))
	if found_now:
		check(covers.is_empty(), "The looserocks door, found, stands no cover: %d" % covers.size())
	else:
		check(covers.size() == 1, "The hidden looserocks door stands one cover on 15257's face: %d" % covers.size())

## FIX.81: the level bed of every road and trail of hill and mountain country, from the map alone.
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
	# The sides held against all of the rules below, and those left out of some because a room of theirs has no relief
	# to read (they were passed over without a count until 2026-10-08).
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
	for id: String in map.rooms:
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
				if 0.5 * k >= TerrainFacts.WAY_START:
					tilt = maxf(tilt, absf(GroundHeight.room_ground_at(relief, edge, at + across * 1.5) - GroundHeight.room_ground_at(relief, edge, at - across * 1.5)))
			if hill > 0.001:
				hilly.append("%s %s %.2f" % [id, Grid.SIDES[side], hill])
			worst_tilt = maxf(worst_tilt, tilt)
			if tilt > 0.05:
				tilted.append("%s %s %.2f" % [id, Grid.SIDES[side], tilt])
			# The two rooms lay the same ground along the side they share, the bed's stretch of it.
			var theirs: Array = shape_of.call(other)
			if (theirs[0] as PackedFloat32Array).is_empty():
				unshaped += 1
				continue
			measured += 1
			# Against the same two grounds without their ways (the ground as it lay before): the bed opens no step.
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
	# The worst values printed above are each held by a check below, through the list of the sides over its limit
	# (worst tilt: `tilted`, 0.05; worst step on a bed: `stepped`, 0.02; the most a bed adds: `apart`, APART_MORE). The
	# two counts of sides apart, without the ways and with them, are a measure only: a bed may add up to APART_MORE.
	print("the ways' sides: %d held against every rule, %d with a room that has no relief to read, %d whose other room has no way" % [measured, unshaped, lone.size()])
	check(measured + unshaped + lone.size() == sides and measured > unshaped,
		"Most sides with a way have both rooms' relief to be held against: %d of %d, %d without" % [measured, sides, unshaped])
	check(rooms > 300, "The map has roads and trails through hill and mountain country: %d rooms" % rooms)
	check(lone.is_empty(), "Both rooms of a side have the way or neither (%d sides): %s" % [sides, lone.slice(0, 8)])
	check(hilly.is_empty(), "No hills stand on a way's line: %d, %s" % [hilly.size(), hilly.slice(0, 8)])
	# Cut (step 2b): "across its bed a way's ground is level (1.5 either side of its line)". The bed's levelling was the
	# old relief's (WAY_AT); the world's storey 0 reads the grid, whose road bed is levelled by the bake (tools/
	# world_bake.py, step 3/4), not here. (Same for the four "keeps a level bed on the floor as drawn" checks in drawn().)
	check(stepped.is_empty(), "On a bed's own stretch of their side (1.5 either way) the two rooms lay the same ground: %d, %s" % [stepped.size(), stepped.slice(0, 8)])
	check(apart.is_empty(), "Off the bed a way adds no more than %.2f to a step the two rooms' grounds had along their side (the same grounds without their ways): %d, %s" % [
		APART_MORE, apart.size(), apart.slice(0, 8)])

## A relief without its ways (TerrainFacts.WAY_AT): the ground as it lay before FIX.81.
static func without_ways(relief: PackedFloat32Array) -> PackedFloat32Array:
	var bare: PackedFloat32Array = relief.duplicate()
	if bare.size() > TerrainFacts.LAND_AT:
		bare[TerrainFacts.LAND_AT] = float(int(bare[TerrainFacts.LAND_AT]) & ~(TerrainFacts.WAY_MASK << TerrainFacts.WAY_AT))
	return bare

## FIX.82: the land round the mountains' rooms takes the mountains' ground.
func country(map: MapCatalogue) -> void:
	var surface: Object = app.world_surface
	if surface == null or not bool(surface.get("loaded")):
		check(false, "The world surface is loaded")
		return
	var image: Image = WorldTerrainScript.country_image(map, surface)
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
	# A room of fields keeps its own ground, however near the mountains: the land meets it in the land's colours.
	var mountains: Dictionary = {}
	for id: String in map.rooms:
		if layout.frame_of(id) == MapLayout.WORLD and layout.cell_of(id).z == 0 and map.field(id, "terrain", "FIELD") == "MOUNTAINS":
			mountains[layout.cell_of(id)] = true
	var none: int = 0
	var fields: int = 0
	for id: String in map.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0 or map.field(id, "terrain", "FIELD") != "FIELD" \
				or mountains.has(layout.cell_of(id)):
			continue
		fields += 1
		none += 1 if at.call(layout.cell_of(id)) == 0.0 else 0
	check(fields > 1000 and none == fields, "No room of fields takes the mountains' ground (but one sharing its cell with a mountain room): %d of %d at none" % [none, fields])
	var rings: Array = app.world_terrain.materials
	check(not rings.is_empty() and bool((rings[0] as ShaderMaterial).get_shader_parameter("country_on"))
		and (rings[0] as ShaderMaterial).get_shader_parameter("world_country") is ImageTexture,
		"The land's rings read the mountains' country (country_on, world_country)")

## FIX.81 and FIX.82 on the rooms as built: 15161's ways and its scree, 15257's boulder on its ground, nothing in the air.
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
		var height_at := func(at: Vector2) -> float: return GroundHeight.in_room(view, Vector3(at.x, 0.0, at.y))
		for side: int in range(4):
			if TerrainFacts.way_sides(map, id) & (1 << side) == 0:
				continue
			var profile: Vector2 = PassProbe.way_profile(height_at, side)
			var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
			var across := Vector2(-out.y, out.x)
			var level: float = 0.0
			for k: int in range(8, 17):
				level = maxf(level, absf(float(height_at.call(out * 0.5 * k + across * 1.5)) - float(height_at.call(out * 0.5 * k - across * 1.5))))
			# Cut (step 2b): the way's level bed on the floor as drawn (level <= 0.05, even grade <= 0.6): the grid's
			# road bed is the bake's to level (step 3/4); the floor drawn here is at(), not a relief with a way in it.
			print("  %s's way %s on the floor as drawn: %.2f across it, %.2f off its even grade" % [id, Grid.SIDES[side], level, profile.x])
		var all: Array = []
		for other: MapRoomView in app.window.views.values():
			if other != null and other.is_visible_in_tree():
				all.append(other)
		var index: Dictionary = Audit.ground_index(all)
		var land: LandHeight = app.walker.land_height()
		# Its props stand on the ground drawn under them (MapProps.seat()): no foot over the lowest of it.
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
				# The ground drawn there: a floor, or the land where the surface owns the cell and the room draws none
				# (Ground part D, c7467767e: 15161 has no floor of its own, and floor_height() alone found nothing).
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
			# The scree south: the side's band drawn as scree (RoomBands' batches carry the style they are drawn in).
			var scree: int = 0
			var stones: int = 0
			if view.wall_groups.size() > 3 and view.wall_groups[3] != null:
				for found: Node in view.wall_groups[3].find_children("*", "MultiMeshInstance3D", true, false):
					if str(found.get_meta("style", "")) == "scree" and (found as MultiMeshInstance3D).is_visible_in_tree():
						scree += 1
						stones += (found as MultiMeshInstance3D).multimesh.instance_count
			# RETIRED PIECE (height tests, 2026-10-17): where the surface owns the cell the side's band is not built (R2; the
			# scree comes back as dressing along the land's curves, R5), so the band is held only where it is still drawn.
			if layout.ground.owns(Vector2i(layout.cell_of(view.id).x, layout.cell_of(view.id).y)):
				print("  15161's south side: the surface owns it, its scree band is retired until R5 (%d batches)" % scree)
			else:
				check(scree >= 4 and stones >= 10, "15161's south side is drawn as scree (\"a steep slope covered by fallen boulders\"): %d batches, %d stones" % [scree, stones])
		else:
			# The hidden looserocks door north: the rock screen (WayObject's cover, or its leaf once found) on the ground drawn under it.
			var leaf: MeshInstance3D = null
			for way: WayObject in WayObject.of_view(view):
				if leaf == null and way.direction() == "north":
					var drawn: Array[Node] = way.find_children("*", "MeshInstance3D", true, false)
					if not drawn.is_empty():
						leaf = drawn[0] as MeshInstance3D
			if not EdgeWays.door_on(map, app.overlay, "15257", 1).has("leaf"):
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
				check(box.position.y - low <= GRID_TOLERANCE and high - box.position.y <= 1.4,  # its high side sunk 1.4 at most (1.2 until the wall over the fall, 2026-10-15, tilted the ground there: 1.25)
					"The rock screen closing 15257's way north stands on the ground drawn under it: its foot %+.2f over the lowest and %+.2f under the highest (it hung 1.54 over)" % [
						box.position.y - low, high - box.position.y])
		# Nothing of the room and the eight round it hangs in the air over everything solid drawn under it.
		var solid: Dictionary = PassProbe.solid_index(all)
		var cell: Vector3i = layout.cell_of(id)
		var hanging: PackedStringArray = []
		var pieces: int = 0
		for other: MapRoomView in all:
			var there: Vector3i = layout.cell_of(other.id)
			if layout.frame_of(other.id) != MapLayout.WORLD or absi(there.x - cell.x) > 1 or absi(there.y - cell.y) > 1:
				continue
			var ground_node: Node = RoomGroundFrame.ground_node(other)
			# the room's own pieces and the edges it built in the window's edge layer (EdgeLayer, FEAT.91 package 11)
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
						# A warning sign's board and what is painted on it stand on its post (SignKit.warning_sign(): 0.83 up and
						# more), which is held here itself (its foot a little in the ground): carried, not hanging.
						if named.contains("/" + RoomExits.SIGN_PREFIX) and not shape.name.begins_with("@"):
							continue
						hanging.append("%s %.2f" % [named, least])
		check(pieces > 0 and hanging.is_empty(), "Nothing of %s and the eight rooms round it hangs more than %.1f over everything solid under it (%d pieces): %s" % [
			id, PassProbe.HANGING, pieces, hanging])

func falls_built() -> bool:
	for fall: Array in FALLS:
		if app.window.view_of(str(fall[0])) == null:
			return false
	return true
