class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"
const CHECKED: StringName = &"room_tiles_fresh"
const KEPT_TILES: int = 16

static func of(catalogue: Object) -> TileStore:
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func fresh(catalogue: Object) -> bool:
	if catalogue == null:
		return false
	var store: TileStore = of(catalogue)
	if not store.has_meta(CHECKED):
		var why: String = "" if store.rooms.is_empty() else stale_code(store)
		if not why.is_empty():
			push_warning("RoomTiles: %s is stale (%s changed since the bake): every room is produced now" % [store.path, why])
		store.set_meta(CHECKED, not store.rooms.is_empty() and why.is_empty())
	return bool(store.get_meta(CHECKED))

static func stale_code(store: TileStore) -> String:
	if store.code.is_empty():
		return "its producer code stamp"
	if OS.has_feature("template"):
		return ""
	for path: String in store.code:
		if FileAccess.get_sha256("res://" + path) != str(store.code[path]):
			return path
	return ""

static func sink_of(catalogue: Object, id: String, stamp: String) -> RoomSink:
	if not fresh(catalogue):
		return null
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
	var sink: RoomSink = RoomSink.from_tile(geometry, int(row[3]), store, id)
	return sink if sink.stamp == stamp else null
