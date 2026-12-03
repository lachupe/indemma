class_name GroundModel
extends RefCounted

# What the land's ground of level 0 is made from that can be worked out off the main thread
# (docs/current/world-streaming.md, "Level 0 residency"):
#
# - LayoutPipeline.load()'s "ground" stage makes a GroundInput (LayoutResult.ground) on the loader thread: the roads'
#   offsets of level 0 (RoadFacts), which the base build worked out on the main thread (0.31 s on adra.xml), and the
#   level's table (GroundTable): its rooms in the map's order, each with its rectangle, colour, kind and roads, which
#   MapHorizon.make_rooms() made a room at a time on the main thread (21,418 rooms, 0.3-0.6 s over frames).
#   MapHorizon.take_ground() and WorldTerrain.take_ground() take it up on the main thread after commit().
# - batch() makes the distant map's level 0 from a table, on a worker: the MultiMesh's buffer, the transforms, the
#   lookups, the fog and the corners. MapHorizon sets the buffer once on the main thread (MultiMesh.set_instance_*()
#   is the main thread's).
# - GroundRaster (ground_raster.gd) makes the land's base from the same table.
#
# Threads: prepare(), prepare_for() and table_for() on the thread that owns the layout and the overlay -- load()'s
# loader thread before commit(), a relayout's worker -- or the main thread; nothing else may change them while it runs.
# A GroundInput and a GroundTable are data (Dictionaries, Packed arrays) and are never written once made: any thread
# may read them. batch() reads its arguments only: any thread. Nothing here calls MapOverlay.resolve(),
# RoomFacts.side_facts() or a Node, and nothing here keeps a static.

## The grounds' colours by terrain and for none, and the scale an instance hidden is drawn at: copies of
## MapRoomView.COLORS and of what MapHorizon wrote out, since this layer may not read the room view
## (docs/current/architecture.md, "Layers"). tests/ground_build_smoke.gd keeps COLOURS equal to MapRoomView's.
const COLOURS: Dictionary = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f", "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361", "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
const COLOUR_NONE: String = "73796c"
const HIDDEN_SCALE: float = 0.000001
## Floats an instance takes in a MultiMesh's buffer with colours and custom data: its transform's three rows (each the
## basis' row, then the origin's part), its colour, its custom data.
const STRIDE: int = 20
## A room's storey in GroundTable.realised_storey where MapHorizon.rooms_on() lists it on no level.
const NOT_LISTED: int = -1000000

## The roads' offsets of the rooms of level 0 with a road, for one layout.
class GroundInput:
	extends RefCounted
	## The layout they were worked out for, and its catalogue: WorldTerrain.take_ground() takes them for that layout only.
	var layout: MapLayout = null
	var catalogue: MapCatalogue = null
	## The rooms of level 0 that may have a road (MapHorizon.room_ground()'s test: a way out of a side, on a road or
	## marked ROAD), by id: their four sides' offsets (RoadFacts.offsets(), every side, road or not) as the map has them
	## -- every secret door found, which is also the answer with Discovery mode off. A room not of one whole cell
	## standing on a cell's middle has OFFSET_ZERO on every side, as offsets_of() gives it.
	var offsets: Dictionary[String, PackedByteArray] = {}
	## The cell each room with offsets off OFFSET_ZERO stands on (RoadFacts.centred_cell()): offsets_of() asked for
	## another cell answers OFFSET_ZERO, as it did.
	var cells: Dictionary[String, Vector2i] = {}
	## The rooms whose offsets follow what is found of a secret door (theirs or a room's across a side): their snapshot
	## (RoadFacts.snapshot()), which RoadFacts.offsets() works out again with what is found. Its "near" is the rooms
	## whose doors it follows (SecretWays.secret_rooms_near()).
	var sensitive: Dictionary[String, Dictionary] = {}
	## How it went: rooms (with offsets), sensitive, left (rooms not done from data, left to offsets_of()), and the ms
	## of the snapshot and of the offsets; table_ms where the table was made with it.
	var stats: Dictionary = {}
	## The level's table (table_for()), made where the overlay was given (prepare()); null where it was not or could
	## not be. Not carried to another layout (carried()): MapHorizon keeps its record up a room at a time there.
	var table: GroundTable = null

	## The four offsets of room `id` at `cell` with what is found of the secret doors (`enabled`, `secrets`, as
	## DiscoveryPolicy has them), or an empty array where this input does not know the room. Any thread.
	func offsets_at(id: String, cell: Vector2i, enabled: bool, secrets: Dictionary) -> PackedByteArray:
		if not offsets.has(id):
			return PackedByteArray()
		if not cells.has(id) or cells[id] != cell:
			return PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
		if sensitive.has(id):
			return RoadFacts.offsets(sensitive[id], enabled, secrets)
		return offsets[id]

	## The input less the rooms `ids`, for another layout (a layout taken up a room at a time, WorldTerrain
	## .rooms_changed()): the rest hold. A new input; this one is left as it is.
	func carried(to: MapLayout, ids: PackedStringArray) -> GroundInput:
		var next := GroundInput.new()
		next.layout = to
		next.catalogue = catalogue
		next.offsets = offsets.duplicate()
		next.cells = cells.duplicate()
		next.sensitive = sensitive.duplicate()
		for id: String in ids:
			next.offsets.erase(id)
			next.cells.erase(id)
			next.sensitive.erase(id)
		next.stats = stats
		return next

## The rooms of the world's level 0 as the ground draws them, one row a room, for one layout and overlay (table_for()).
## Read only once made.
class GroundTable:
	extends RefCounted
	## What it was made from: the map, its layout and the layout's count of changes then (commit() may move it on:
	## GroundModel.holds()), the overlay (the object, and GroundDiff.overlay_snapshot() of it as it stood).
	var catalogue: MapCatalogue = null
	var layout: MapLayout = null
	var version: int = -1
	var overlay: MapOverlay = null
	var ground_overlay: MapOverlay = null
	## The rooms of level 0 in the map's order (MapHorizon.rooms_on(catalogue, 0)), and each one's row.
	var ids: PackedStringArray = []
	var rows: Dictionary[String, int] = {}
	## Each room's rectangle in cells of the world (MapLayout.rect_of()): its position, then its size.
	var rects: PackedVector2Array = []
	## Each room's tile's colour, its ground's kind (GroundEdges.TYPES), its roads' widths by side as the whole map has
	## them, 1 where one of them runs through a secret door, and for those rooms the sides whose way out is a secret
	## door, as bits (room_ground(), GroundModel.secret_sides()).
	var colours: PackedColorArray = []
	var kinds: PackedByteArray = []
	var roads: PackedColorArray = []
	var secret: PackedByteArray = []
	var secret_sides: PackedByteArray = []
	## Each room's place in the map's own order (MapHorizon.room_ranks()), and how many rooms the map has.
	var ranks: PackedInt32Array = []
	var rank_count: int = 0
	## Every level's rooms of the world, as MapHorizon.rooms_on() sorts them, and every room's rank: the main thread's
	## passes over the map's 30,000 rooms, made here instead.
	var level_rooms: Dictionary[int, PackedStringArray] = {}
	var rank_of: Dictionary[String, int] = {}
	## The rooms of miniatures drawn in the frame round them (MapLayout.realise()) when the table was made: their row
	## (-1 off level 0) and the storey rooms_on() lists them on (NOT_LISTED for none). commit()'s seat_vertical() draws
	## them again, and holds() looks whether that moved one.
	var realised: Dictionary[String, int] = {}
	var realised_storey: Dictionary[String, int] = {}
	## How it went: rooms, and the ms it took; "error" where a room could not be made from data (the table is then
	## not used).
	var stats: Dictionary = {}

	## Room `row`'s rectangle.
	func rect(row: int) -> Rect2:
		return Rect2(rects[row * 2], rects[row * 2 + 1])

## One trodden path the land paints over the free cells between two rooms of level 0 (docs/current/ground-and-ways.md, "Trodden paths";
## package P3): what path_rows() reads of a PathRecord, as data any thread may read. Read only once made.
class PathRow:
	extends RefCounted
	## The two rooms (PathRecord.from, to): the path shows, with Discovery mode on, once both are entered.
	var from: String = ""
	var to: String = ""
	## The exit the course leaves by, [room, direction], where its door is a secret one (MapPresentation.secret_door());
	## the path shows once it is found (DiscoveryPolicy.secret_unknown(), as the floors' MapPresentation.path_shown()
	## asks of the from room's exit alone).
	var doors: Array = []
	## The free cells in order (PathRecord.cells), and each one's roads by side (west, north, east, south: the trail's
	## width on the side it comes in by and the side it leaves by) and their offsets, the bytes of room_offsets
	## (path_offset_byte()), OFFSET_ZERO on a side with no road.
	var cells: Array[Vector2i] = []
	var roads: PackedColorArray = []
	var offsets: Array[PackedByteArray] = []

## The paths the land paints for a layout (PathRow), from its PathRecords (MapLayout.paths): a record once, though both
## ends of a pair point at it; a steep one and a sideways climb too (package P8: the land's slope is the climb), not a
## river's channel (P5 and P6 draw those), none without free cells (K, UNDER); both rooms on level 0 (listed_storey()
## 0), since the land draws the ground floor's rooms alone. In the order of the records' keys. Pure: the thread that owns
## the layout, or any once it is laid out (find_all() writes `paths` once, in the pipeline).
static func path_rows(catalogue: MapCatalogue, layout: MapLayout) -> Array[PathRow]:
	var rows: Array[PathRow] = []
	var seen: Dictionary[PathRecord, bool] = {}
	var width: float = float(RoomWays.TRAIL["width"])
	for key: String in layout.paths:
		var record: PathRecord = layout.paths[key]
		if seen.has(record):
			continue
		seen[record] = true
		if record.river or record.cells.is_empty() or record.crossings.size() != record.cells.size() + 1:
			continue
		if not catalogue.rooms.has(record.from) or not catalogue.rooms.has(record.to) \
				or listed_storey(layout, record.from) != 0 or listed_storey(layout, record.to) != 0:
			continue
		var row := PathRow.new()
		row.from = record.from
		row.to = record.to
		if MapPresentation.secret_door((catalogue.rooms[record.from]["exits"] as Dictionary).get(record.dir, {})):
			row.doors.append([record.from, record.dir])
		for index: int in range(record.cells.size()):
			var coming: PathRecord.Crossing = record.crossings[index]
			var leaving: PathRecord.Crossing = record.crossings[index + 1]
			var widths := Color(0, 0, 0, 0)
			var bytes := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
			var into: int = (coming.side + 2) % 4
			widths[into] = width
			bytes[into] = path_offset_byte(into, coming.offset, width)
			widths[leaving.side] = width
			bytes[leaving.side] = path_offset_byte(leaving.side, leaving.offset, width)
			row.cells.append(record.cells[index])
			row.roads.append(widths)
			row.offsets.append(bytes)
		rows.append(row)
	return rows

## How far a path's arm keeps clear of a cell's corner beyond half its width, in units: the floors' arms'
## (MapPresentation.path_offset(), P2).
const PATH_CORNER_CLEAR: float = MapPresentation.PATH_CORNER_CLEAR

## A crossing's offset (PathRecord.Crossing.offset: -0.5 to 0.5 of the side from its middle, east along a north or
## south side, north along a west or east one) as a byte of room_offsets on side `side` (Grid.SIDES' order) of a free
## cell the course crosses it from or into: in units, OFFSET_STEP to a unit about OFFSET_ZERO, x east on a north or
## south side and y south on a west or east one, as the floor's road_offsets (MapTerrain.road_leaves()). Worked out
## as the floors' MapPresentation.path_offset() works out a room's arm for a room of one cell standing on that cell --
## along the side from the cell's middle, a road `width` wide (RoomWays.TRAIL's) kept width / 2 +
## PATH_CORNER_CLEAR clear of the corners --, which is the walker's Walker.cell_offset() (P4) too: for a side of the
## cell itself the crossing's offset from the cell's middle is the offset as it is. So the floors' path arms (P2), the
## walk (P4) and the land's path cross at one point. (The walker is of the app layer, which this one may not call.)
static func path_offset_byte(side: int, offset: float, width: float) -> int:
	var units: float = offset * Grid.SIZE
	if side % 2 == 0:
		units = -units
	var reach: float = maxf(Grid.SIZE * 0.5 - width * 0.5 - PATH_CORNER_CLEAR, 0.0)
	units = clampf(units, -reach, reach)
	return clampi(roundi(units * RoadFacts.OFFSET_STEP) + RoadFacts.OFFSET_ZERO, 0, 255)

## Whether a path shows (docs/current/ground-and-ways.md, "Trodden paths"): always with Discovery mode off; on, once both its rooms are
## entered and no secret door on its way is still unfound. `visited` and `secrets` as DiscoveryPolicy has them. Pure.
static func path_shown(row: PathRow, enabled: bool, visited: Dictionary, secrets: Dictionary) -> bool:
	if not enabled:
		return true
	if not visited.has(row.from) or not visited.has(row.to):
		return false
	for door: Array in row.doors:
		if not (secrets.get(str(door[0]), {}) as Dictionary).has(str(door[1])):
			return false
	return true

## How much main-thread time the ground's work takes a frame (step 7): its callers bracket their entry points with
## begin() and end() (nested ones count once), and this keeps the frame's sum, the most any frame took and how many
## frames took more than LIMIT_USEC. Main thread only. tools/perf_probe.gd prints it.
class FrameMeter:
	extends RefCounted
	const LIMIT_USEC: int = 25000
	var frame: int = -1
	var spent: int = 0
	var most: int = 0
	var over: int = 0
	var total: int = 0
	var _depth: int = 0
	var _started: int = 0

	func begin() -> void:
		if _depth == 0:
			_started = Time.get_ticks_usec()
		_depth += 1

	func end() -> void:
		_depth -= 1
		if _depth == 0:
			add(Time.get_ticks_usec() - _started)

	func add(usec: int) -> void:
		var now: int = Engine.get_process_frames()
		if now != frame:
			frame = now
			spent = 0
		var was_over: bool = spent > LIMIT_USEC
		spent += usec
		total += usec
		most = maxi(most, spent)
		if spent > LIMIT_USEC and not was_over:
			over += 1

	## Starts the counts over (the probe, once the view is open).
	func reset() -> void:
		frame = -1
		spent = 0
		most = 0
		over = 0
		total = 0

## The ground's input for a laid-out result (LayoutPipeline.load()): see the header. Null for a result without a layout.
static func prepare(result: LayoutPipeline.LayoutResult) -> GroundInput:
	if result == null or result.layout == null or result.catalogue == null:
		return null
	var input: GroundInput = prepare_for(result.catalogue, result.layout)
	if result.overlay != null:
		add_table(input, result.overlay)
	return input

## What a relayout gives LayoutPipeline.Options.ground_prep: the ground's input for the result where the ground kept
## would be made whole again (GroundDiff.whole() of the change from `kept_layout` and `kept_overlay`, what the ground
## kept stands for: MapHorizon.ground_layout() and ground_overlay(), read on the main thread before the worker
## starts), and null where it is taken up a room at a time. An invalid Callable where no ground is kept: none is asked
## for then, and the ground is made when next wanted. The reload from disk, the editor's relayout and their test gave
## this as three copies of one lambda.
static func relayout_prep(kept_layout: MapLayout, kept_overlay: MapOverlay) -> Callable:
	if kept_layout == null:
		return Callable()
	return func(laid: LayoutPipeline.LayoutResult) -> RefCounted:
		if not GroundDiff.whole(GroundDiff.changed_level0(kept_layout, laid.layout, kept_overlay, laid.overlay, laid.catalogue)):
			return null
		return GroundModel.prepare(laid)

## Makes the level's table for an input's layout and `overlay` (table_for()) and keeps it in the input, unless a room
## could not be made from data. The thread that owns the layout and the overlay.
static func add_table(input: GroundInput, overlay: MapOverlay) -> void:
	var table: GroundTable = table_for(input.catalogue, input.layout, overlay)
	input.stats["table_ms"] = table.stats.get("ms", 0.0)
	if table.stats.has("error"):
		input.stats["table_error"] = table.stats["error"]
		return
	input.table = table

## How many of the map's first rooms warm_stage() reads.
const WARM_ROOMS: int = 64

## What prepare_for() and table_for() ask of each room, asked of the map's first WARM_ROOMS rooms on the calling
## thread: for whoever hands the ground's stage to another thread while its own goes on with the map (LayoutPipeline's
## ground stage on the pool beside the water and the hand's checks), to call just before it does (godot#124010, as
## MapCatalogue.read_chunks() reads chunk 0 first). The stage reads the map through the layout's, the catalogue's and
## MapPresentation's accessors, which the other stages call at the same time, and GDScript's first run of an untyped
## operator is not safe for two threads at once. Read here first, the operators on the ground's way through that shared
## code have run before the other thread starts. Nothing is kept. The thread that owns the layout and the overlay.
static func warm_stage(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay) -> void:
	var data: Dictionary = overlay.data if overlay != null else {}
	var left: int = WARM_ROOMS
	for id: String in catalogue.rooms:
		listed_storey(layout, id)
		layout.rect_of(id)
		room_ground(catalogue, data, id)
		secret_sides(catalogue, id)
		RoadFacts.has_secret(catalogue, id)
		if not is_same(RoadFacts.centred_cell(layout, id), null):
			var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
			if not shot.is_empty():
				RoadFacts.offsets(shot)
		left -= 1
		if left <= 0:
			break

## prepare() for a catalogue and a layout of it, laid out: the roads' offsets, no table.
static func prepare_for(catalogue: MapCatalogue, layout: MapLayout) -> GroundInput:
	var input := GroundInput.new()
	input.layout = layout
	input.catalogue = catalogue
	var started: int = Time.get_ticks_usec()
	var zero := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
	var facts: Array[Dictionary] = []
	var left: int = 0
	for id: String in road_rooms(catalogue, layout):
		var cell: Variant = RoadFacts.centred_cell(layout, id)
		if cell == null:
			input.offsets[id] = zero
			continue
		var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
		if shot.is_empty():
			left += 1
			continue
		input.cells[id] = cell
		facts.append(shot)
	var snapshot_us: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for shot: Dictionary in facts:
		var id: String = shot["id"]
		input.offsets[id] = RoadFacts.offsets(shot)
		if not (shot["near"] as PackedStringArray).is_empty():
			input.sensitive[id] = shot
	input.stats = {"rooms": input.offsets.size(), "centred": facts.size(), "sensitive": input.sensitive.size(), "left": left,
		"snapshot_ms": snapshot_us / 1000.0, "offsets_ms": (Time.get_ticks_usec() - started) / 1000.0}
	return input

## The rooms of level 0 (MapHorizon.rooms_on(): the world's frame, not a deathtrap, the ground floor of a miniature, on
## storey 0) that may have a road: a way out of a side, the room on a road or the way marked ROAD, as
## MapHorizon.room_ground() looks before it asks MapPresentation.road(). In the map's order.
static func road_rooms(catalogue: MapCatalogue, layout: MapLayout) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in catalogue.rooms:
		# The ways first: most rooms have no road, and asking the layout costs more.
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		var any: bool = false
		var road: int = -1
		for side: String in RoadFacts.SIDES:
			if not exits.has(side):
				continue
			var entry: Dictionary = exits[side]
			if entry.is_empty():
				continue
			if (entry.get("flags", []) as Array).has("ROAD"):
				any = true
				break
			if road < 0:
				road = 1 if catalogue.field(id, "terrain", "FIELD") == "ROAD" else 0
			if road == 1:
				any = true
				break
		if any and layout.frame_of(id) == MapLayout.WORLD and not layout.deathtrap(id) and layout.storey_in_space(id) == 0 \
				and layout.storey_of(id) == 0:
			found.append(id)
	return found

# --- The level's table (step 7) -------------------------------------------------------------------------------------

## The storey of the world MapHorizon.rooms_on() lists a room on: every room of the map but those a local space holds,
## the deathtraps, which are never drawn, and a miniature's lofts and cellars, which stand on its ground floor's
## storey (its tile stands for the house); NOT_LISTED for those. The layout's owner thread.
static func listed_storey(layout: MapLayout, id: String) -> int:
	if layout.frame_of(id) != MapLayout.WORLD or layout.deathtrap(id) or layout.storey_in_space(id) != 0:
		return NOT_LISTED
	return layout.storey_of(id)

## A room's tile as the distant map draws it and the land paints it (FIX.22): [its colour -- the overlay's
## `ground_color`, else its terrain's; a deathtrap's is its terrain's too, with no colour of its own: it is never
## drawn, and no list of a level's rooms holds it (listed_storey(), MapHorizon.start_level()) --, its ground's kind (GroundEdges.TYPES), its roads' widths by
## side as the whole map has them, whether one of them runs through a secret door]. `data` is the overlay's
## (MapOverlay.data), read as MapOverlay.resolve() merges it for these two fields -- the terrain's entry under the
## region's under the room's own, a later one's word over an earlier one's -- without its caches (the look a forest's
## words call for adds only `variant`): pure, on any thread that may read `data`. The roads are
## MapPresentation.road()'s of the whole map (road_width()).
static func room_ground(catalogue: MapCatalogue, data: Dictionary, key: String) -> Array:
	# A natural place's floor is its land's (PlaceFloor), not the paving of the INDOORS the map calls it.
	var terrain: String = PlaceFloor.terrain_of(catalogue, key)
	var colour: Variant = COLOURS.get(terrain, COLOUR_NONE)
	var style: Variant = null
	var styled: bool = false
	var own: Dictionary = {}
	var rooms: Variant = data.get("rooms")
	if rooms is Dictionary and (rooms as Dictionary).has(key):
		own = rooms[key]
	var region: String = ""
	if own.has("region"):
		region = str(own["region"])
	else:
		var areas: Variant = data.get("areas")
		if areas is Dictionary:
			region = str(((areas as Dictionary).get(catalogue.field(key, "area", ""), {}) as Dictionary).get("region", ""))
	for patch: Variant in [(data.get("terrain", {}) as Dictionary).get(terrain), (data.get("regions", {}) as Dictionary).get(region), own]:
		if not patch is Dictionary:
			continue
		if (patch as Dictionary).has("ground_color"):
			colour = patch["ground_color"]
		if (patch as Dictionary).has("road_style"):
			style = patch["road_style"]
			styled = true
	# A street of earth or sand (MaterialRule.street_floor(), as MapOverlay.resolve() lays it): its colour and its
	# roads' style, where the room itself states neither.
	var street_areas: Variant = data.get("areas")
	var street: String = MaterialRule.street_floor(terrain, (street_areas as Dictionary).get(catalogue.field(key, "area", "")) if street_areas is Dictionary else null, own,
		PlacePeople.read_culture(catalogue, key))
	if not street.is_empty() and not WallKitRule.roofed(terrain, own):
		var laid: Dictionary = MaterialRule.street_patch(street, {})
		if laid.has("ground_color") and not own.has("ground_color"):
			colour = laid["ground_color"]
		if laid.has("road_style") and not own.has("road_style"):
			style = laid["road_style"]
			styled = true
	var tint := Color(str(colour))
	var widths := Color(0, 0, 0, 0)
	var secret_road: bool = false
	var exits: Dictionary = catalogue.rooms[key]["exits"]
	for side: int in range(4):
		# No road off a room that is not a road through an exit not marked as one: nine sides in ten.
		var entry: Dictionary = exits.get(Grid.SIDES[side], {})
		if entry.is_empty() or (terrain != "ROAD" and not (entry.get("flags", []) as Array).has("ROAD")):
			continue
		var width: float = road_width(catalogue, terrain, entry, style, styled)
		# A style not known is kept as NAN, for table_for() to see and leave the room to the main thread's making.
		if is_nan(width) or width >= 0.0:
			widths[side] = width
			secret_road = secret_road or MapPresentation.secret_door(entry)
	return [tint, int(GroundEdges.TYPES.get(terrain, 0)), widths, secret_road]

## How wide the road or trail the way `entry` out of a room of `terrain` carries is, as the whole map has it
## (MapPresentation.road() with `whole`), -1 for none: `style` is the overlay's `road_style` for the room where
## `styled`. NAN where the style is not one MapPresentation.ROAD_WIDTH knows (road() would stop there). Pure.
static func road_width(catalogue: MapCatalogue, terrain: String, entry: Dictionary, style: Variant, styled: bool) -> float:
	if not MapPresentation.visible_exit(entry):
		return -1.0
	var road_to_road: bool = false
	if terrain == "ROAD":
		for target: Variant in entry["outgoing"]:
			if catalogue.rooms.has(str(target)) and catalogue.field(str(target), "terrain") == "ROAD":
				road_to_road = true
	if not road_to_road and not "ROAD" in entry["flags"]:
		return -1.0
	var name: String = "dirt" if terrain == "ROAD" else "trail"
	if terrain in ["CITY", "INDOORS"]:
		name = "paved"
	elif terrain in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"]:
		name = "gravel"
	if styled:
		name = str(style)
	if not MapPresentation.ROAD_WIDTH.has(name):
		return NAN
	return float(MapPresentation.ROAD_WIDTH[name])

## The sides of a room whose way out is a secret door (MapPresentation.secret_door()), as bits by side: what
## DiscoveryPolicy.secret_unknown() asks of the map. Pure.
static func secret_sides(catalogue: MapCatalogue, id: String) -> int:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var bits: int = 0
	for side: int in range(4):
		if MapPresentation.secret_door(exits.get(Grid.SIDES[side], {})):
			bits |= 1 << side
	return bits

## A room's road widths by side less a road through a secret door not found (MapHorizon.known_roads()): `sides` its
## secret sides (secret_sides()), `enabled` and `secrets` as DiscoveryPolicy has them (read only). Pure.
static func known_roads(widths: Color, id: String, sides: int, enabled: bool, secrets: Dictionary) -> Color:
	if not enabled or sides == 0:
		return widths
	var known: Color = widths
	var found: Dictionary = secrets.get(id, {})
	for side: int in range(4):
		if sides & (1 << side) and not found.has(Grid.SIDES[side]):
			known[side] = 0.0
	return known

## Where a room's tile stands, from the window's origin cell (MapHorizon.room_pose()): the plane a cell across,
## moved to the middle of the room's rectangle on its storey and scaled to the rectangle's size, which may be any
## float. A room of one cell keeps an identity basis. Pure.
static func pose_of(rect: Rect2, storey: int, origin: Vector3i) -> Transform3D:
	var middle: Vector2 = rect.get_center() - Vector2(origin.x, origin.y)
	var center := Vector3(middle.x * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
	var basis: Basis = Basis.IDENTITY if rect.size == Vector2.ONE else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	return Transform3D(basis, center)

## Half a tile's extent on the ground (GroundModel.half_extent()): half a cell each way, stretched with the tile. Pure.
static func half_extent(pose: Transform3D) -> Vector3:
	return (pose.basis * Vector3(Grid.SIZE / 2.0, 0.0, Grid.SIZE / 2.0)).abs()

## The table of level 0 for a catalogue, a layout of it, laid out, and an overlay: see GroundTable. One pass over the
## map's rooms for every level's list and the ranks (MapHorizon.rooms_on(), room_ranks()), then each room of level 0
## (room_ground()). The thread that owns the layout and the overlay.
static func table_for(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay) -> GroundTable:
	var started: int = Time.get_ticks_usec()
	var table := GroundTable.new()
	table.catalogue = catalogue
	table.layout = layout
	table.version = layout.version
	table.overlay = overlay
	table.ground_overlay = GroundDiff.overlay_snapshot(overlay)
	var sorted: Dictionary[int, Array] = {}
	var rank: int = 0
	for candidate: String in catalogue.rooms:
		table.rank_of[candidate] = rank
		rank += 1
		var storey: int = listed_storey(layout, candidate)
		if storey == NOT_LISTED:
			continue
		if not sorted.has(storey):
			sorted[storey] = []
		sorted[storey].append(candidate)
	table.rank_count = rank
	for z: int in sorted:
		table.level_rooms[z] = PackedStringArray(sorted[z])
	var ids := PackedStringArray(sorted.get(0, []))
	table.ids = ids
	var data: Dictionary = overlay.data
	var count: int = ids.size()
	table.rects.resize(count * 2)
	table.colours.resize(count)
	table.kinds.resize(count)
	table.roads.resize(count)
	table.secret.resize(count)
	table.secret_sides.resize(count)
	table.ranks.resize(count)
	for row: int in range(count):
		var id: String = ids[row]
		table.rows[id] = row
		var rect: Rect2 = layout.rect_of(id)
		table.rects[row * 2] = rect.position
		table.rects[row * 2 + 1] = rect.size
		var ground: Array = room_ground(catalogue, data, id)
		var widths: Color = ground[2]
		if is_nan(widths.r + widths.g + widths.b + widths.a):
			table.stats["error"] = "room %s has a road style the land does not know" % id
			break
		table.colours[row] = ground[0]
		table.kinds[row] = int(ground[1])
		table.roads[row] = widths
		table.secret[row] = 1 if ground[3] else 0
		table.secret_sides[row] = secret_sides(catalogue, id) if ground[3] else 0
		table.ranks[row] = table.rank_of[id]
	var realised: Dictionary = layout.diff_tables()["rooms"]["realised"]
	for id: String in realised:
		table.realised[id] = int(table.rows.get(id, -1))
		table.realised_storey[id] = listed_storey(layout, id)
	table.stats["rooms"] = count
	table.stats["ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return table

## Whether a table still stands for its layout, which commit() may have changed since it was made
## (LayoutPipeline.commit(): MapLayout.seat_vertical() stands the spaces entered by a way up or down again, takes the
## miniatures' rooms out of the frames round them and draws them there again, and counts a change): the layout is the
## catalogue's, and either nothing was counted, or every room of a miniature drawn in a frame is listed on the storey
## it was and, on level 0, has the rectangle it had. No other room's place is written by it (a room not of a
## miniature stands by tables seat_vertical() only reads). Main thread, after commit().
static func holds(table: GroundTable) -> bool:
	if table == null or table.layout == null or table.catalogue == null or table.stats.has("error"):
		return false
	var layout: MapLayout = table.layout
	if not is_same(table.catalogue.layout, layout):
		return false
	if layout.version == table.version:
		return true
	var realised: Dictionary = layout.diff_tables()["rooms"]["realised"]
	if realised.size() != table.realised.size():
		return false
	for id: String in realised:
		if not table.realised.has(id) or listed_storey(layout, id) != table.realised_storey[id]:
			return false
		var row: int = table.realised[id]
		if row < 0:
			continue
		var rect: Rect2 = layout.rect_of(id)
		if rect.position != table.rects[row * 2] or rect.size != table.rects[row * 2 + 1]:
			return false
	return true

## The distant map's level 0 made from a table, on a worker (MapHorizon.start_level(), taken up by its take_batch()):
## what make_rooms() and the fog's whole pass (MapHorizon.fog()) make of the level a room at a time on the main
## thread. `origin` is the window's origin cell; `enabled`, `visited` and `secrets` are the DiscoveryPolicy's as they
## stood, copies no one writes. Returns:
##   buffer        the MultiMesh's (STRIDE floats an instance: a room not discovered at the hidden scale, a road
##                 through a secret door not found left out), to set once on the main thread;
##   transforms, indices, colours, roads, kinds, rects, secret_roads    the record's, its own to change;
##   minimum, maximum    the corners of the level's rooms; low, high    those of the rooms shown;
##   fogged        the rooms hidden; digest    MapHorizon.keep_level()'s, of what the level holds; us    how long.
## Reads its arguments only: any thread.
static func batch(table: GroundTable, origin: Vector3i, enabled: bool, visited: Dictionary, secrets: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var ids: PackedStringArray = table.ids
	var rects: PackedVector2Array = table.rects
	var colours: PackedColorArray = table.colours
	var roads: PackedColorArray = table.roads
	var secret: PackedByteArray = table.secret
	var count: int = ids.size()
	var buffer := PackedFloat32Array()
	buffer.resize(count * STRIDE)
	var transforms: Array[Transform3D] = []
	transforms.resize(count)
	var fogged: Dictionary[String, bool] = {}
	var secret_roads: Dictionary[String, Color] = {}
	var low := Vector3.INF
	var high := -Vector3.INF
	var shown_low := Vector3.INF
	var shown_high := -Vector3.INF
	var none := Basis.from_scale(Vector3.ONE * HIDDEN_SCALE)
	for row: int in range(count):
		var id: String = ids[row]
		var pose: Transform3D = pose_of(Rect2(rects[row * 2], rects[row * 2 + 1]), 0, origin)
		transforms[row] = pose
		var half: Vector3 = half_extent(pose)
		var centre: Vector3 = pose.origin
		low = low.min(centre - half)
		high = high.max(centre + half)
		var basis: Basis = pose.basis
		if enabled and not visited.has(id):
			fogged[id] = true
			basis = none
		else:
			shown_low = shown_low.min(centre - half)
			shown_high = shown_high.max(centre + half)
		var widths: Color = roads[row]
		if secret[row] != 0:
			secret_roads[id] = widths
			widths = known_roads(widths, id, table.secret_sides[row], enabled, secrets)
		var tint: Color = colours[row]
		var at: int = row * STRIDE
		buffer[at] = basis.x.x
		buffer[at + 1] = basis.y.x
		buffer[at + 2] = basis.z.x
		buffer[at + 3] = centre.x
		buffer[at + 4] = basis.x.y
		buffer[at + 5] = basis.y.y
		buffer[at + 6] = basis.z.y
		buffer[at + 7] = centre.y
		buffer[at + 8] = basis.x.z
		buffer[at + 9] = basis.y.z
		buffer[at + 10] = basis.z.z
		buffer[at + 11] = centre.z
		buffer[at + 12] = tint.r
		buffer[at + 13] = tint.g
		buffer[at + 14] = tint.b
		buffer[at + 15] = tint.a
		buffer[at + 16] = widths.r
		buffer[at + 17] = widths.g
		buffer[at + 18] = widths.b
		buffer[at + 19] = widths.a
	var kept_colours: PackedColorArray = colours.duplicate()
	var kept_roads: PackedColorArray = roads.duplicate()
	var kept_kinds: PackedByteArray = table.kinds.duplicate()
	var digest: int = [ids, kept_colours, kept_roads, kept_kinds, secret_roads.keys()].hash()
	return {"buffer": buffer, "transforms": transforms, "indices": table.rows.duplicate(), "colours": kept_colours,
		"roads": kept_roads, "kinds": kept_kinds, "rects": rects.duplicate(), "secret_roads": secret_roads,
		"minimum": low, "maximum": high, "low": shown_low, "high": shown_high, "fogged": fogged, "digest": digest,
		"us": Time.get_ticks_usec() - started}
