class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"
const KEPT_TILES: int = 16

static func of(catalogue: Object) -> TileStore:
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func fresh(catalogue: Object) -> bool:
	return catalogue != null and of(catalogue).room_count() > 0

static func usable_row(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge, family: int) -> int:
	if not fresh(catalogue):
		return -1
	var store: TileStore = of(catalogue)
	var row: int = store.room_row(id)
	if row < 0 or store.room_families(row) & family == 0:
		return -1
	if store.room_overlay(row) != RoomTileKeys.overlay_digest(catalogue, overlay, id):
		return -1
	for ask: Array in store.room_asks(row):
		if not RecordingKnowledge.same(knowledge, catalogue, int(ask[0]), bool(ask[1]), str(ask[2]), str(ask[3]), str(ask[4])):
			return -1
	return row

static func tile_of(store: TileStore, row: int, tags: Array[int] = [TileStore.GEOMETRY]) -> Dictionary:
	var place: Array = store.room_tile(row)
	var unpack := Callable()
	if TileStore.GEOMETRY in tags and Threads.main():
		var body: Object = BandBodies.native_if_wanted()
		if body != null and body.has_method(&"tile_arrays"):
			unpack = Callable(body, &"tile_arrays")
	return store.kept_tile(str(place[0]), place[1], KEPT_TILES, tags, unpack)

static func sink_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> RoomSink:
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)
	if row < 0:
		return null
	var store: TileStore = of(catalogue)
	return RoomSink.from_tile(tile_of(store, row), store.room_index(row), store, id)

static func props_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> Dictionary:
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.PROPS)
	if row < 0:
		return {}
	var store: TileStore = of(catalogue)
	var held: Dictionary = tile_of(store, row, [TileStore.RECORDS_ONLY, TileStore.PLACEMENTS])
	return TileStore.room_record(held.get(TileStore.GEOMETRY, {}), store.room_index(row), RoomTileKeys.PROPS_SLOT)

static func dressing_of(catalogue: MapCatalogue, id: String, kit: String, overlay: MapOverlay, knowledge: WayKnowledge) -> Dictionary:
	var store: TileStore = of(catalogue)
	if str(store.code.get(RoomTileKeys.DIAL, "")) != RoomTileKeys.dial_digest(catalogue):
		return {}
	var row: int = usable_row(catalogue, id, overlay, knowledge, int(RoomTileKeys.TREES.get(kit, 0)))
	if row < 0:
		return {}
	var index: int = store.room_index(row)
	var held: Dictionary = tile_of(store, row, [TileStore.RECORDS_ONLY, TileStore.PLACEMENTS])
	var record: Dictionary = TileStore.room_record(held.get(TileStore.GEOMETRY, {}), index, 1 + DressingStore.TREE_KITS.find(kit))
	if record.is_empty():
		return {}
	var groups: Array = (held.get(TileStore.PLACEMENTS, []) as Array).filter(func(group: Dictionary) -> bool: return int(group["room"]) == index)
	return DressingStore.read(record, groups, (held.get(TileStore.KEYS, [[], []]) as Array)[1], kit)
