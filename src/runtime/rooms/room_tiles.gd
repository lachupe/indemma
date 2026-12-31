class_name RoomTiles
extends RefCounted
const LapSpy_room_tiles = preload("res://tools/lap_spy.gd")

const META: StringName = &"room_tiles"

static func of(catalogue: Object) -> TileStore:
	LapSpy_room_tiles.lap("room_tiles:7")
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func matching_looks(catalogue: MapCatalogue, overlay: MapOverlay, store: TileStore) -> bool:
	LapSpy_room_tiles.lap("room_tiles:10")
	if store == null or overlay == null or overlay.look_rule.is_valid() or not overlay.looks.is_valid():
		LapSpy_room_tiles.lap("room_tiles:11")
		return false
	LapSpy_room_tiles.lap("room_tiles:12")
	if overlay.looks != BakedRooms.looks(catalogue):
		LapSpy_room_tiles.lap("room_tiles:13")
		return false
	LapSpy_room_tiles.lap("room_tiles:14")
	var digest: String = BakedRooms.of(catalogue).rows.digest
	LapSpy_room_tiles.lap("room_tiles:15")
	return not digest.is_empty() and digest == store.code.get("rooms.var", "")

static func fresh(catalogue: Object) -> bool:
	LapSpy_room_tiles.lap("room_tiles:18")
	return catalogue != null and of(catalogue).room_count() > 0

static func usable_row(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge, family: int) -> int:
	LapSpy_room_tiles.lap("room_tiles:21")
	if not fresh(catalogue):
		LapSpy_room_tiles.lap("room_tiles:22")
		return -1
	LapSpy_room_tiles.lap("room_tiles:23")
	var store: TileStore = of(catalogue)
	LapSpy_room_tiles.lap("room_tiles:24")
	var row: int = store.room_row(id)
	LapSpy_room_tiles.lap("room_tiles:25")
	if row < 0 or store.room_families(row) & family == 0:
		LapSpy_room_tiles.lap("room_tiles:26")
		return -1
	LapSpy_room_tiles.lap("room_tiles:27")
	if store.room_overlay(row) != RoomTileKeys.overlay_digest(catalogue, overlay, id):
		LapSpy_room_tiles.lap("room_tiles:28")
		return -1
	LapSpy_room_tiles.lap("room_tiles:29")
	for ask: Array in store.room_asks(row):
		LapSpy_room_tiles.lap("room_tiles:30")
		if not RecordingKnowledge.same(knowledge, catalogue, int(ask[0]), bool(ask[1]), str(ask[2]), str(ask[3]), str(ask[4])):
			LapSpy_room_tiles.lap("room_tiles:31")
			return -1
	LapSpy_room_tiles.lap("room_tiles:32")
	return row

static func ground_row(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> int:
	LapSpy_room_tiles.lap("room_tiles:35")
	var ground: GroundHeight = catalogue.layout.ground
	LapSpy_room_tiles.lap("room_tiles:36")
	if ground.building_sockets.has(id) or ground.building_approaches.has(id) or knowledge.vertical_way_hidden(catalogue, id, "down"):
		LapSpy_room_tiles.lap("room_tiles:37")
		return -1
	LapSpy_room_tiles.lap("room_tiles:38")
	return usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)

static func sink_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> RoomSink:
	LapSpy_room_tiles.lap("room_tiles:41")
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)
	LapSpy_room_tiles.lap("room_tiles:42")
	if row < 0:
		LapSpy_room_tiles.lap("room_tiles:43")
		return null
	LapSpy_room_tiles.lap("room_tiles:44")
	return RoomFill.of(catalogue).sink(row, id)

static func props_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> Dictionary:
	LapSpy_room_tiles.lap("room_tiles:47")
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.PROPS)
	LapSpy_room_tiles.lap("room_tiles:48")
	if row < 0:
		LapSpy_room_tiles.lap("room_tiles:49")
		return {}
	LapSpy_room_tiles.lap("room_tiles:50")
	var store: TileStore = of(catalogue)
	LapSpy_room_tiles.lap("room_tiles:51")
	var held: Dictionary = RoomFill.of(catalogue).tile_of_room(row)
	LapSpy_room_tiles.lap("room_tiles:52")
	return TileStore.room_record(held.get(TileStore.GEOMETRY, {}), store.room_index(row), RoomTileKeys.PROPS_SLOT)

static func dressing_row(catalogue: MapCatalogue, id: String, kit: String, overlay: MapOverlay, knowledge: WayKnowledge) -> int:
	LapSpy_room_tiles.lap("room_tiles:55")
	return usable_row(catalogue, id, overlay, knowledge, int(RoomTileKeys.TREES.get(kit, 0)))
