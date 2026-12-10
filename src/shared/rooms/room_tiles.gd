class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"
const KEPT_TILES: int = 16

static var _lock := Mutex.new()
static var _decoded: Dictionary[String, Dictionary] = {}
static var _order: PackedStringArray = []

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
	return RoomSink.from_tile(geometry_of(store, "%s|%s|%s" % [frame, storey, tile], cells), int(row[3]), store, id)

static func geometry_of(store: TileStore, key: String, cells: Array) -> Dictionary:
	var held: String = store.path + "|" + key
	_lock.lock()
	var found: Dictionary = _decoded.get(held, {})
	_lock.unlock()
	if not found.is_empty():
		return found
	found = (store.tile_at(cells).get(TileStore.GEOMETRY, {}) as Dictionary)
	_lock.lock()
	_decoded[held] = found
	_order.append(held)
	while _order.size() > KEPT_TILES:
		_decoded.erase(_order[0])
		_order.remove_at(0)
	_lock.unlock()
	return found
