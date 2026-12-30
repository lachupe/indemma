class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"

static func of(catalogue: Object) -> TileStore:
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func matching_looks(catalogue: MapCatalogue, overlay: MapOverlay, store: TileStore) -> bool:
	if store == null or overlay == null or overlay.look_rule.is_valid() or not overlay.looks.is_valid():
		return false
	if overlay.looks != BakedRooms.looks(catalogue):
		return false
	var digest: String = BakedRooms.of(catalogue).rows.digest
	return not digest.is_empty() and digest == store.code.get("rooms.var", "")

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

static func ground_row(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> int:
	if id in ["5424", "5425", "95860"]:
		return -1
	var ground: GroundHeight = catalogue.layout.ground
	if ground.building_sockets.has(id) or ground.building_approaches.has(id) or knowledge.vertical_way_hidden(catalogue, id, "down"):
		return -1
	return usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)

static func sink_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> RoomSink:
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)
	if row < 0:
		return null
	return RoomFill.of(catalogue).sink(row, id)

static func props_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> Dictionary:
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.PROPS)
	if row < 0:
		return {}
	var store: TileStore = of(catalogue)
	var held: Dictionary = RoomFill.of(catalogue).tile_of_room(row)
	return TileStore.room_record(held.get(TileStore.GEOMETRY, {}), store.room_index(row), RoomTileKeys.PROPS_SLOT)

static func dressing_row(catalogue: MapCatalogue, id: String, kit: String, overlay: MapOverlay, knowledge: WayKnowledge) -> int:
	return usable_row(catalogue, id, overlay, knowledge, int(RoomTileKeys.TREES.get(kit, 0)))
