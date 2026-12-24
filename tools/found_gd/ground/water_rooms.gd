class_name WaterRooms
extends RefCounted


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const COURSE_WET: Array[int] = [4, 5, 6]

static func course_kinds(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedInt32Array:
	var kinds := PackedInt32Array()
	var layout: MapLayout = catalogue.layout
	if not ElevationRead.by_cell(layout, id):
		return kinds
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			kinds.append(GroundEdges.blend_kind(catalogue, overlay, id if east == 0 and south == 0 else GroundEdges.cell_room(layout, id, east, south)))
	return kinds


static func waded(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return overlay != null and MapPresentation.water_kind(catalogue, id) == "swim" and pool_shape(catalogue, overlay, id) != Vector4.ZERO

const POOL: String = "pool"

static func floor_pool(catalogue: MapCatalogue, overlay: MapOverlay, id: String, grounds: PackedColorArray) -> Vector4:
	if overlay == null or grounds.is_empty():
		return Vector4.ZERO
	return pool_shape(catalogue, overlay, id)

static func pool_shape(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Vector4:
	var kind: int = GroundEdges.ground_type(catalogue, id)
	var shallow: bool = kind == GroundKinds.TYPES["SHALLOW"] and PlaceFloor.water_terrain(catalogue, id) == "SHALLOW"
	if not kind in GroundKinds.WATER_TYPES and not shallow:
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
