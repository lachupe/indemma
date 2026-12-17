class_name RoomFill
extends RefCounted

const META: StringName = &"room_fill"
const IDLE: int = 0
const READING: int = 1
const MAKING: int = 2
const READY: int = 3
const MISSING: int = 4
const MAKE_USEC: int = 6000
const TAGS: Array[int] = [TileStore.GEOMETRY]
const PLACED: StringName = &"placed"

var store: TileStore = null
var stage: int = IDLE
var started_ms: int = -1
var took_ms: int = -1
var floors_made: int = 0
var _tiles: Array[Dictionary] = []
var _rooms_of: Array[PackedInt32Array] = []
var _sinks: Array = []
var _rooms: Dictionary[int, RoomSink] = {}
var _order := PackedInt32Array()
var _to_make: Array[int] = []
var _lock := Mutex.new()
var _task: int = -1

static func of(catalogue: Object) -> RoomFill:
	if catalogue == null:
		return RoomFill.new()
	var tiles: TileStore = RoomTiles.of(catalogue)
	if not catalogue.has_meta(META) or (catalogue.get_meta(META) as RoomFill).store != tiles:
		var fill := RoomFill.new()
		fill.store = tiles
		catalogue.set_meta(META, fill)
	return catalogue.get_meta(META) as RoomFill

func tile_count() -> int:
	return store.tile_rows.size() / TileStore.TILE_ROW if store != null else 0

func filling() -> bool:
	return stage == READING or stage == MAKING

func ready() -> bool:
	return stage == READY or stage == MISSING

func progress() -> Vector2i:
	if stage == READING:
		return Vector2i(0, tile_count())
	if stage == MAKING:
		return Vector2i(floors_made, floors_made + _to_make.size())
	return Vector2i(floors_made, floors_made)

func start(near: String) -> void:
	if stage != IDLE:
		return
	var count: int = tile_count()
	if store == null or count == 0:
		stage = MISSING
		return
	started_ms = Time.get_ticks_msec()
	_tiles.resize(count)
	_sinks.resize(count)
	_rooms_of.resize(count)
	for row: int in store.room_count():
		var tile: int = store.room_rows.decode_u32(TileStore.ROOM_ROW * row + 4)
		if tile < count and store.room_families(row) & RoomTileKeys.GROUND:
			_rooms_of[tile].append(row)
	var home: int = store.room_row(near)
	var from: int = store.room_rows.decode_u32(TileStore.ROOM_ROW * home + 4) if home >= 0 else -1
	var order: Array = range(count)
	if from >= 0 and from < count:
		var place: Vector4i = tile_place(from)
		order.sort_custom(func(a: int, b: int) -> bool: return tile_distance(a, place) < tile_distance(b, place))
	_order = PackedInt32Array(order)
	stage = READING
	_task = FanOut.start(_read_at, count, "RoomFill.read")

func step(until: int, block: bool = false) -> void:
	if stage == READING:
		if not block and not FanOut.finished(_task):
			return
		FanOut.wait(_task)
		_task = -1
		for at: int in _order:
			for row: int in _rooms_of[at]:
				_to_make.append(row)
		_to_make.reverse()
		stage = MAKING
	if stage != MAKING:
		return
	while not _to_make.is_empty():
		var row: int = _to_make.pop_back()
		ground_sink(row)
		var at: int = _tile_of(row)
		if _sinks[at] is Dictionary:
			(_sinks[at] as Dictionary).erase(row)
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
	_sinks.clear()
	_rooms_of.clear()
	stage = READY
	took_ms = Time.get_ticks_msec() - started_ms

func fill_now() -> void:
	step(-1, true)

func tile_place(at: int) -> Vector4i:
	var bytes: PackedByteArray = store.tile_rows
	var base: int = TileStore.TILE_ROW * at
	return Vector4i(bytes.decode_u16(base), bytes.decode_s16(base + 2), bytes.decode_s32(base + 4), bytes.decode_s32(base + 8))

func tile_distance(at: int, home: Vector4i) -> int:
	var place: Vector4i = tile_place(at)
	var far: int = absi(place.z - home.z) + absi(place.w - home.w)
	return far + (0 if place.x == home.x else 1 << 20) + absi(place.y - home.y) * 4

func tile(at: int) -> Dictionary:
	_lock.lock()
	var held: Dictionary = _tiles[at] if at < _tiles.size() else {}
	_lock.unlock()
	if not held.is_empty() or store == null:
		return held
	return _keep_light(at, _whole_tile(at))

func tile_of_room(row: int) -> Dictionary:
	return tile(_tile_of(row))

func sink(row: int, id: String) -> RoomSink:
	var kept: RoomSink = ground_sink(row)
	var made := RoomSink.new(id)
	made.prop_plan = kept.prop_plan
	for batch: Dictionary in kept.batches:
		made.batches.append(batch.duplicate())
	made.floors.assign(kept.floors)
	return made

func ground_sink(row: int) -> RoomSink:
	_lock.lock()
	var held: RoomSink = _rooms.get(row)
	_lock.unlock()
	if held != null:
		return held
	var source: RoomSink = _waiting_sink(row)
	for batch: Dictionary in source.of_part(RoomSink.GROUND):
		source.floors.append(make_floor(batch))
	for batch: Dictionary in source.batches:
		batch["arrays"] = []
		batch.erase(GroundProducer.INPUTS)
	_lock.lock()
	if not _rooms.has(row):
		_rooms[row] = source
		floors_made += 1
	held = _rooms[row]
	_lock.unlock()
	return held

static func make_floor(batch: Dictionary) -> ArrayMesh:
	GroundProducer.complete(batch)
	var mesh := ArrayMesh.new()
	var arrays: Array = batch["arrays"]
	if not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	if bool((batch["record"] as Dictionary).get("relief", false)):
		RoomRelief.keep_grid(mesh, arrays)
	return mesh

func _section_row(at: int) -> Array:
	var base: int = TileStore.TILE_ROW * at
	return [store.tile_rows.decode_u64(base + 12), store.tile_rows.decode_u32(base + 20), store.tile_rows.decode_u32(base + 24)]

func _tile_of(row: int) -> int:
	return store.room_rows.decode_u32(TileStore.ROOM_ROW * row + 4)

func _whole_tile(at: int) -> Dictionary:
	var unpack := Callable()
	if Threads.main():
		var body: Object = BandBodies.native_if_wanted()
		if body != null and body.has_method(&"tile_arrays"):
			unpack = Callable(body, &"tile_arrays")
	var raw: PackedByteArray = store.section(_section_row(at))
	var whole: Dictionary = TileStore.decode_tile(raw, store, TAGS, unpack)
	whole[PLACED] = placed_bytes(raw)
	return whole

static func placed_bytes(raw: PackedByteArray) -> PackedByteArray:
	var at: int = 0
	while at + TileStore.SECTION_HEAD <= raw.size():
		var length: int = raw.decode_u32(at + 1)
		if raw[at] == TileStore.PLACEMENTS:
			return raw.slice(at + TileStore.SECTION_HEAD, at + TileStore.SECTION_HEAD + length)
		at += TileStore.SECTION_HEAD + length
	return PackedByteArray()

func placements_of(row: int) -> Array:
	var bytes: PackedByteArray = tile_of_room(row).get(PLACED, PackedByteArray())
	if bytes.is_empty():
		return []
	var index: int = store.room_index(row)
	return TileStore.placements(bytes, 0, bytes.size(), store).filter(func(group: Dictionary) -> bool: return int(group["room"]) == index)

func _keep_light(at: int, whole: Dictionary) -> Dictionary:
	var light: Dictionary = whole.duplicate()
	var geometry: Dictionary = whole.get(TileStore.GEOMETRY, {})
	light[TileStore.GEOMETRY] = {"records": geometry.get("records", {}), "batches": []}
	_lock.lock()
	if at >= _tiles.size():
		_tiles.resize(at + 1)
	if _tiles[at].is_empty():
		_tiles[at] = light
	light = _tiles[at]
	_lock.unlock()
	return light

func _waiting_sink(row: int) -> RoomSink:
	var at: int = _tile_of(row)
	_lock.lock()
	var made: Variant = (_sinks[at] as Dictionary).get(row) if at < _sinks.size() and _sinks[at] is Dictionary else null
	_lock.unlock()
	if made is RoomSink:
		return made
	var whole: Dictionary = _whole_tile(at)
	_keep_light(at, whole)
	return RoomSink.from_tile(whole, store.room_index(row), store, "")

func _read_at(index: int) -> void:
	var at: int = _order[index]
	var whole: Dictionary = _whole_tile(at)
	_keep_light(at, whole)
	var made: Dictionary = {}
	for row: int in _rooms_of[at]:
		var source := RoomSink.from_tile(whole, store.room_index(row), store, "")
		for batch: Dictionary in source.of_part(RoomSink.GROUND):
			GroundProducer.complete(batch)
		made[row] = source
	_lock.lock()
	_sinks[at] = made
	_lock.unlock()
