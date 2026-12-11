class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"
const KEPT_TILES: int = 16

static func of(catalogue: Object) -> TileStore:
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func sink_of(catalogue: Object, id: String) -> RoomSink:
	var store: TileStore = of(catalogue)
	var row: Array = store.rooms.get(id, [])
	if row.size() < 4:
		return null
	var frame: String = str(row[0])
	var storey: String = str(int(row[1]))
	var tile: String = str(row[2])
	var storeys: Dictionary = (store.frames.get(frame, {}) as Dictionary).get("storeys", {})
	var cells: Array = (storeys.get(storey, {}) as Dictionary).get(tile, [])
	if cells.is_empty():
		store.fault("a room whose tile the header does not hold")
		return null
	var geometry: Dictionary = store.kept_tile("%s|%s|%s" % [frame, storey, tile], cells, KEPT_TILES).get(TileStore.GEOMETRY, {})
	return RoomSink.from_tile(geometry, int(row[3]), store, id)
