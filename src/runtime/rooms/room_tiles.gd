class_name RoomTiles
extends RefCounted

const META: StringName = &"room_tiles"
const CHECKED: StringName = &"room_tiles_fresh"
const KEPT_TILES: int = 16
## Boot resources a bake stamped before they left every Godot step's code (a headless step draws no theme and no splash): a change
## of one is no reason to read the baked tiles as stale. A native library descriptor (.gdextension) is no bake code either (the user,
## 2026-12-12: all C++ libs are not bake code); Track 6 deleted gag_index.gdextension, which made every current bake read as stale.
const NOT_CODE: Array[String] = ["assets/ui/hud_theme.tres", "assets/boot/splash.png"]

static func of(catalogue: Object) -> TileStore:
	return TileStore.held(catalogue, META, BakeFolder.ROOM_TILES)

static func fresh(catalogue: Object) -> bool:
	if catalogue == null:
		return false
	var store: TileStore = of(catalogue)
	if not store.has_meta(CHECKED):
		var why: String = "" if store.room_count() == 0 else stale_code(store)
		if not why.is_empty():
			push_warning("RoomTiles: %s is stale (%s changed since the bake): every room is produced now" % [store.path, why])
		store.set_meta(CHECKED, store.room_count() > 0 and why.is_empty())
	return bool(store.get_meta(CHECKED))

static func stale_code(store: TileStore) -> String:
	if store.code.is_empty():
		return "its producer code stamp"
	if OS.has_feature("template"):
		return ""
	for path: String in store.code:
		if path == RoomTileKeys.DIAL or path in NOT_CODE or path.ends_with(".gdextension"):
			continue
		if FileAccess.get_sha256("res://" + path) != str(store.code[path]):
			return path
	return ""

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
	return store.kept_tile(str(place[0]), place[1], KEPT_TILES, tags)

static func sink_of(catalogue: MapCatalogue, id: String, overlay: MapOverlay, knowledge: WayKnowledge) -> RoomSink:
	var row: int = usable_row(catalogue, id, overlay, knowledge, RoomTileKeys.GROUND)
	if row < 0:
		return null
	var store: TileStore = of(catalogue)
	return RoomSink.from_tile(tile_of(store, row), store.room_index(row), store, id)

static func dressing_of(catalogue: MapCatalogue, id: String, kit: String, overlay: MapOverlay, knowledge: WayKnowledge) -> Dictionary:
	var store: TileStore = of(catalogue)
	if str(store.code.get(RoomTileKeys.DIAL, "")) != RoomTileKeys.dial_digest(catalogue):
		return {}
	var row: int = usable_row(catalogue, id, overlay, knowledge, int(RoomTileKeys.TREES.get(kit, 0)))
	if row < 0:
		return {}
	var index: int = store.room_index(row)
	var held: Dictionary = tile_of(store, row, [TileStore.GEOMETRY, TileStore.PLACEMENTS])
	var record: Dictionary = TileStore.room_record(held.get(TileStore.GEOMETRY, {}), index, 1 + DressingStore.TREE_KITS.find(kit))
	if record.is_empty():
		return {}
	var groups: Array = (held.get(TileStore.PLACEMENTS, []) as Array).filter(func(group: Dictionary) -> bool: return int(group["room"]) == index)
	return DressingStore.read(record, groups, (held.get(TileStore.KEYS, [[], []]) as Array)[1], kit)
