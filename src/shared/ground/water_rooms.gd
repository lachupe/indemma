class_name WaterRooms
extends RefCounted

# The rooms of water the bake carves and the game draws by their ground: a river's course, a pool, a creek's run, and the
# rule of "waded". Moved word for word out of MapTerrain (ARCH.22b L2) so that the bake's facts do not reach the room
# builders; pure statics over the catalogue, the overlay and the layout.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## A river's course (terrain.gdshader's `course`): a room of open water on the course of a river rather than in a lake,
## the sea or a wide river. It filled its whole cell with water to within two units of the land, "the river does not
## match, there is straight cutoff", "It seems there are two terrain types that flow one into the other? We need to have
## a nice way to let them flow softer without hard edges" (the user from above at the Nen-i-Sul, 2026-09-30): a river was
## a chain of square pools, its water ~12 wide where the ford's channel met it ~4 wide. On its course the room draws the
## river as a channel of its own width from the middle of each side the course crosses, curving, and the land across its
## other sides fills the rest as its bank. Told by the rooms' grounds round it alone (cell_room(), blend_kind(), as its
## nine grounds are, so the two rooms either side of a side agree): which of its sides have water or shallows across
## (COURSE_WET), two -- straight on, or turning, where the cell between them on the diagonal is dry -- or three with both
## diagonals between them dry (a stream or a river joining: a lake's or a wide river's rooms have water on the diagonal
## too), or one, where a course or a stream runs into it (a river's end, as a pool). At least one other side is land
## (LAND_TYPES), and the room and every room round it lie on the world's cells whole (MapElevation.by_cell()), whose
## grounds the shader blends by cell. WaterFlow's ways were weighed and left out: a still pond one room wide reads as
## a course as well, and the channel's shape does not depend on which way it runs.
const COURSE_WET: Array[int] = [4, 5, 6]

## The kinds of a room's nine grounds, as cell_grounds() lays them (blend_kind(); the room itself fifth), for a room on
## the world's cells whole (MapElevation.by_cell()); empty for any other.
static func course_kinds(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedInt32Array:
	var kinds := PackedInt32Array()
	var layout: MapLayout = catalogue.layout
	if not MapElevation.by_cell(layout, id):
		return kinds
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			kinds.append(GroundEdges.blend_kind(catalogue, overlay, id if east == 0 and south == 0 else GroundEdges.cell_room(layout, id, east, south)))
	return kinds

# Which way a creek's run lies where no water round it says (pool_shape()): its description's north or south against
# its east or west.
# (the list: data/vocab/room_words.json, "map_terrain.NORTH_SOUTH_WORDS")
# (the list: data/vocab/room_words.json, "map_terrain.EAST_WEST_WORDS")

## The marsh, stream and pond words moved with marshiness() to GroundEdges (stream_words(), pond_words()).

## Whether a room of open water (swum by its terrain: MapPresentation.water_kind()) is waded instead: a pool of one room
## or a creek's short run through it, alone among the land (pool_shape(), FIX.45). The one rule of "waded" for the game and
## the bake: the walker wades it (walker.room_water()), bake/steps/bake_facts.gd hands the bake the rooms it holds for, the bake
## carves their bed at wading depth (tools/planes_faces.py WADE_DEPTH, the user's 2026-10-21 "bake waded rooms shallow")
## and lists them in water.json `waded`, where GroundHeight.swum_level() reads them (their figures stand on the bed).
## tests/water_depth_smoke.gd holds the bake's list to this rule.
static func waded(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return overlay != null and MapPresentation.water_kind(catalogue, id) == "swim" and pool_shape(catalogue, overlay, id) != Vector4.ZERO

## The pool or creek's run a room's own floor draws (pool_shape()): only a floor that blends with the grounds round it (`grounds`, the
## room's GroundEdges.cell_grounds(), MapRoomView.ground_across) gives the shader its pool; ZERO for any other room. The one rule of a lone
## pool's look in a frame: MapTerrain hands it to the floor, and the edge bake marks such a room's frame row POOL (mark_pools()), so a frame's own land
## (bake/frame_land.py) lays the room as its floor, not as a body whose square sheet hides that floor and drowns the pool in a pit
## (MAPEDIT.799, the user at A Big Pond 84, 2026-11-15: "the pond is not a pond here, terrain broken, floor broken").
const POOL: String = "pool"

static func floor_pool(catalogue: MapCatalogue, overlay: MapOverlay, id: String, grounds: PackedColorArray) -> Vector4:
	if overlay == null or grounds.is_empty():
		return Vector4.ZERO
	return pool_shape(catalogue, overlay, id)

## Marks, in FrameGeometry.of()'s `frames`, the `water` of every room of water whose own floor draws it as a lone pool or a creek's run
## (floor_pool()) POOL: bake/frame_land.py makes no body of such a row (the edge bake, bake/steps/bake_edges.gd, calls it on its frames).
static func mark_pools(catalogue: MapCatalogue, overlay: MapOverlay, frames: Dictionary) -> void:
	for key: String in frames:
		var rows: Dictionary = frames[key]["rooms"]
		for id: String in rows:
			var row: Array = rows[id]
			if str(row[FrameGeometry.ROW_WATER]).is_empty():
				continue
			if floor_pool(catalogue, overlay, id, GroundEdges.cell_grounds(catalogue, overlay, id)) != Vector4.ZERO:
				row[FrameGeometry.ROW_WATER] = POOL

## How a room of water with no water or shallows across any of its sides draws it (terrain.gdshader's `pool`): x 1 a
## rounded pool, 2 a creek's short run through the room, whose way, x east and y south, is in y and z; all 0 for any
## other room. A room of open water alone is a creek's run where its name says so (STREAM_WORDS), or failing a word in
## its name its description with no pond in it (POND_WORDS), and a pool otherwise; a room of shallows alone only by its
## name, where it names a pond (a pool, its marsh share low: marshiness()) or a stream (a run). Such a room drew its
## water to within two units of its sides all round, a square pool ("way too square", the user of A Gravel-bedded
## Creek, 5939, 2026-09-30), and a pond among fields of shallows a square of marsh (A Pond, 2187). The run lies the
## way the water flows (WaterFlow), or the way its description names, north and south where it names none. Only a room
## the shader blends on the world's cells whole (course_kinds()).
static func pool_shape(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Vector4:
	var kind: int = GroundEdges.ground_type(catalogue, id)
	var shallow: bool = kind == GroundEdges.TYPES["SHALLOW"] and catalogue.field(id, "terrain", "") == "SHALLOW"
	if not kind in GroundEdges.WATER_TYPES and not shallow:
		return Vector4.ZERO
	var kinds: PackedInt32Array = course_kinds(catalogue, overlay, id)
	if kinds.is_empty():
		return Vector4.ZERO
	for side: int in range(4):
		if kinds[[3, 1, 5, 7][side]] in COURSE_WET:
			return Vector4.ZERO
	if MapPresentation.water_edges(catalogue, id) != Vector4.ZERO:
		return Vector4.ZERO
	var name: String = str(catalogue.rooms[id].get("name", "")).to_lower()
	var description: String = catalogue.field(id, "description").to_lower()
	var run: bool
	if GroundEdges.pond_words().search(name) != null:
		run = false
	elif GroundEdges.stream_words().search(name) != null:
		run = true
	elif shallow:
		return Vector4.ZERO
	else:
		run = GroundEdges.stream_words().search(description) != null and GroundEdges.pond_words().search(description) == null
	if not run:
		return Vector4(1.0, 0.0, 0.0, 0.0)
	var way: Vector2 = WaterFlow.flow(catalogue, id)
	if way.length() > 0.05:
		way = way.normalized()
	else:
		var east_west: bool = WordLists.rx("map_terrain.EAST_WEST_WORDS").search_all(description).size() > WordLists.rx("map_terrain.NORTH_SOUTH_WORDS").search_all(description).size()
		way = Vector2(1.0, 0.0) if east_west else Vector2(0.0, 1.0)
	return Vector4(2.0, way.x, way.y, 0.0)
