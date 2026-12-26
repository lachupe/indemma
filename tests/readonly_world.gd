extends RefCounted

const MapSource = preload("res://tests/map_source.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SHARE_ENV: String = "INDEMMA_SHARE_WORLD"

static var _held: BakedMapLoad.Loaded = null
static var _held_key: Array = []
static var _held_seal: String = ""


static func shared() -> bool:
	return OS.get_environment(SHARE_ENV) == "1"

static func laid(map_path: String, layers: Array[String] = []) -> BakedMapLoad.Loaded:
	var read: Array[String] = layers if not layers.is_empty() else MapSource.stack([MapSource.OVERLAY])
	var key: Array = _key(map_path, read)
	if shared() and _held != null and _held_key == key:
		return _held
	var result: BakedMapLoad.Loaded = HeadlessWorld.load(map_path, read, "", RoomSeeding.seeded_items)
	if not result.error.is_empty():
		return result
	if shared():
		_hold(result, key)
	return result

static func held() -> BakedMapLoad.Loaded:
	return _held

static func release() -> void:
	_held = null
	_held_key = []
	_held_seal = ""

static func held_change() -> String:
	if _held == null or _seal(_held) == _held_seal:
		return ""
	release()
	return "the world held read-only was changed (# world: readonly): a test that moves a room, a space or a height, or lays out again, " \
		+ "loads a world of its own, and one that turns discovery on turns it off again"

static func _key(map_path: String, layers: Array[String]) -> Array:
	var key: Array = [map_path, _stamp(map_path), BakeFolder.folder()]
	for layer: String in layers:
		key.append([layer, _stamp(layer)])
	return key

static func _stamp(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "" if file == null else "%d|%d" % [FileAccess.get_modified_time(path), file.get_length()]

static func _seal(result: BakedMapLoad.Loaded) -> String:
	var layout: MapLayout = result.layout
	if layout == null or result.catalogue.layout != layout:
		return ""
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("d|%s\n" % hides_rooms(result.catalogue)).to_utf8_buffer())
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		hashing.update(("s|%s|%s|%s|%s\n" % [id, record.get("parent", ""), record.get("display", ""), layout.frame_transform(id)]).to_utf8_buffer())
	var rooms: Array = result.catalogue.room_table.ids()
	rooms.sort()
	for room: Variant in rooms:
		var id: String = str(room)
		hashing.update(("r|%s|%s|%s|%.3f|%.3f|%s|%s\n" % [id, layout.frame_of(id), layout.cell_of(id), layout.ground.room_floor(id),
			layout.ground.raise_of(id), layout.is_deck(id), RectIndex.room_transform(layout, id)]).to_utf8_buffer())
	return hashing.finish().hex_encode()

static func hides_rooms(catalogue: MapCatalogue) -> bool:
	var policy: DiscoveryPolicy = catalogue.discovery as DiscoveryPolicy
	return policy != null and policy.enabled

static func freeze(value: Variant) -> void:
	if value is Dictionary:
		var table: Dictionary = value
		table.make_read_only()
		for child: Variant in table.values():
			freeze(child)
	elif value is Array:
		var items: Array = value
		items.make_read_only()
		for child: Variant in items:
			freeze(child)


static func _hold(result: BakedMapLoad.Loaded, key: Array) -> void:
	result.catalogue.room_table.seal()
	for table: Dictionary in [result.catalogue.open_skies,
			result.catalogue.house_floors, result.catalogue.rock_floors, result.catalogue.laid_floors, result.overlay.data]:
		freeze(table)
	_held = result
	_held_key = key
	_held_seal = _seal(result)
