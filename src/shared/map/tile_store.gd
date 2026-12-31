class_name TileStore
extends RefCounted

const NAME: String = BakeFolder.CAVE_SHELL
const SHELL_META: StringName = &"cave_shells"
const HEADER: int = 8
const MAGIC: String = "TIL1"
const RECORDS_ONLY: int = -1
const GEOMETRY: int = 71
const INSTANCES: int = 73
const PLACEMENTS: int = 80
const KEYS: int = 75
const ROOMS_MAGIC: String = "RTL1"
const ROOMS_VERSION: int = 1
const ROOMS_HEAD: int = 32
const STAMP_ROW: int = 36
const TILE_ROW: int = 28
const ROOM_ROW: int = 28
const ASK_ROW: int = 12
const OVERLAY_BYTES: int = 8
const EVERY_SECTION: Array[int] = [GEOMETRY, INSTANCES, PLACEMENTS]
const SECTION_HEAD: int = 5
const BATCH_HEAD: int = 26
const RECORD_HEAD: int = 6
const ROWS_HEAD: int = 16
const GROUP_HEAD: int = 8
const NO_ROOM: int = 0xFFFF
const NO_ROOM_ID: int = 0xFFFFFFFF
const MOST_LAYERS: int = 12
const HAS_UV: int = 1
const HAS_UV2: int = 2
const TILTED: int = 1
const BEHAVES: int = 2
const PICK: int = 4
const SHADOW: int = 8
const TONE_STEPS: float = 128.0
const QUANTUM: float = 64.0
const UV_STEPS: float = 4096.0
const UV2_STEPS: float = 1024.0
const SCALE_STEPS: float = 4096.0
const ROW_SCALE_STEPS: float = 16.0

var frames: Dictionary = {}
var rooms: Dictionary = {}
var code: Dictionary = {}
var owned: Dictionary[String, bool] = {}
var path: String = ""
var start: int = 0
var tile: float = 128.0
var materials: Array = []
var doors: Dictionary = {}
var seams: Dictionary = {}
var frame_of: Dictionary[String, String] = {}
var surface_of: Dictionary[String, String] = {}
var rock_of: Dictionary[String, String] = {}
var open_faces: Dictionary[String, bool] = {}
var under_open: Dictionary[String, bool] = {}
var formation_kinds: Array = []
var layers: Array = [""]
var opened: FileAccess = null
var faults: int = 0
var variant: bool = false
var strings: PackedStringArray = []
var prop_preload: Dictionary = {}
var tile_rows := PackedByteArray()
var room_rows := PackedByteArray()
var ask_rows := PackedByteArray()
var _read_lock := Mutex.new()
var _warned: Dictionary[String, bool] = {}
var _fields_lock := Mutex.new()
var _fields: Dictionary[String, Dictionary] = {}
var _tiles_lock := Mutex.new()
var _tiles: Dictionary[String, Dictionary] = {}
var _faces_lock := Mutex.new()
var _faces: Dictionary[String, TriangleMesh] = {}
var _faces_alive: Dictionary[String, WeakRef] = {}
var faces_made_on_main: int = 0
var _tile_order: PackedStringArray = []

static func of(catalogue: Object) -> TileStore:
	return held(catalogue, SHELL_META, NAME)

static func kept_on(catalogue: Object) -> TileStore:
	return catalogue.get_meta(SHELL_META) as TileStore if catalogue != null and catalogue.has_meta(SHELL_META) else null

static func held(catalogue: Object, meta: StringName, file: String) -> TileStore:
	if catalogue == null:
		return TileStore.new()
	if not catalogue.has_meta(meta):
		catalogue.set_meta(meta, read(MapBake.in_map(catalogue, file)))
	return catalogue.get_meta(meta) as TileStore

static func read(named: String) -> TileStore:
	var store := TileStore.new()
	if not FileAccess.file_exists(named):
		return store
	var handle: FileAccess = FileAccess.open(named, FileAccess.READ)
	var magic: String = handle.get_buffer(4).get_string_from_ascii() if handle != null and handle.get_length() >= HEADER else ""
	if magic == ROOMS_MAGIC:
		return store if store.read_rooms(handle, named) else TileStore.new()
	if magic != MAGIC:
		push_warning("TileStore: %s is not a tile store" % named)
		return store
	var length: int = handle.get_32()
	var header: Variant = parsed(handle.get_buffer(length))
	if not header is Dictionary:
		return store
	store.frames = (header as Dictionary).get("frames", {})
	store.rooms = (header as Dictionary).get("rooms", {})
	store.code = (header as Dictionary).get("code", {})
	store.tile = float((header as Dictionary).get("tile", 128.0))
	store.materials = (header as Dictionary).get("materials", [])
	store.formation_kinds = (header as Dictionary).get("formations", [])
	store.layers = (header as Dictionary).get("layers", [""])
	store.path = named
	store.start = HEADER + length
	store.opened = handle
	for frame: String in store.frames:
		for room: Variant in (store.frames[frame].get("rooms", []) as Array) + (store.frames[frame].get("isles", []) as Array):
			store.owned[str(room)] = true
			store.rock_of[str(room)] = str(store.frames[frame].get("rock", ""))
			store.frame_of[str(room)] = frame
		for face: Variant in store.frames[frame].get("open", []) as Array:
			store.open_faces[str(face)] = true
		for room: Variant in store.frames[frame].get("under_open", []) as Array:
			store.under_open[str(room)] = true
		store.surface_of.merge(store.frames[frame].get("surfaces", {}) as Dictionary)
		store.doors.merge(store.frames[frame].get("doors", {}) as Dictionary)
		for room: Variant in store.frames[frame].get("seams", {}):
			(store.seams.get_or_add(str(room), {}) as Dictionary).merge(store.frames[frame]["seams"][room] as Dictionary, true)
	return store

func read_rooms(handle: FileAccess, named: String) -> bool:
	handle.seek(0)
	var head: PackedByteArray = handle.get_buffer(ROOMS_HEAD)
	if head.size() != ROOMS_HEAD or head.decode_u32(4) != ROOMS_VERSION:
		push_warning("TileStore: %s is a room tiles file of another version" % named)
		return false
	var counts: Array[int] = []
	for k: int in range(6):
		counts.append(head.decode_u32(8 + 4 * k))
	var offsets: PackedByteArray = handle.get_buffer(4 * (counts[0] + 1))
	var text: PackedByteArray = handle.get_buffer(counts[5])
	for k: int in range(counts[0]):
		strings.append(text.slice(offsets.decode_u32(4 * k), offsets.decode_u32(4 * k + 4)).get_string_from_utf8())
	var stamp_rows: PackedByteArray = handle.get_buffer(STAMP_ROW * counts[1])
	for k: int in range(counts[1]):
		code[strings[stamp_rows.decode_u32(STAMP_ROW * k)]] = stamp_rows.slice(STAMP_ROW * k + 4, STAMP_ROW * (k + 1)).hex_encode()
	tile_rows = handle.get_buffer(TILE_ROW * counts[2])
	room_rows = handle.get_buffer(ROOM_ROW * counts[3])
	ask_rows = handle.get_buffer(ASK_ROW * counts[4])
	if tile_rows.size() != TILE_ROW * counts[2] or room_rows.size() != ROOM_ROW * counts[3] or ask_rows.size() != ASK_ROW * counts[4]:
		push_warning("TileStore: %s ends inside its tables" % named)
		return false
	variant = true
	path = named
	start = handle.get_position()
	if code.has("prop_preload_v1"):
		prop_preload = _read_preload(handle)
	opened = handle
	return true

func _read_preload(handle: FileAccess) -> Dictionary:
	var offset: int = start
	if not tile_rows.is_empty():
		var last: int = tile_rows.size() - TILE_ROW
		offset += tile_rows.decode_u64(last + 12) + tile_rows.decode_u32(last + 20)
	var length: int = handle.get_length() - offset
	if offset < start or length <= 0 or length > 16 * 1024 * 1024:
		return {}
	handle.seek(offset)
	var raw: PackedByteArray = handle.get_buffer(length)
	handle.seek(start)
	if raw.size() != length:
		return {}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(raw)
	if hash.finish().hex_encode() != code["prop_preload_v1"]:
		return {}
	return TypedRead.dict_of(bytes_to_var(raw))

func room_count() -> int:
	return room_rows.size() / ROOM_ROW

func room_row(id: String) -> int:
	if not id.is_valid_int():
		return -1
	var want: int = id.to_int()
	var low: int = 0
	var high: int = room_count() - 1
	while low <= high:
		var middle: int = (low + high) >> 1
		var held: int = room_rows.decode_u32(ROOM_ROW * middle)
		if held == want:
			return middle
		if held < want:
			low = middle + 1
		else:
			high = middle - 1
	return -1

func room_index(row: int) -> int:
	return room_rows.decode_u16(ROOM_ROW * row + 8)

func room_families(row: int) -> int:
	return room_rows.decode_u16(ROOM_ROW * row + 10)

func room_overlay(row: int) -> PackedByteArray:
	return room_rows.slice(ROOM_ROW * row + 20, ROOM_ROW * row + 20 + OVERLAY_BYTES)

func room_asks(row: int) -> Array:
	var out: Array = []
	var first: int = room_rows.decode_u32(ROOM_ROW * row + 12)
	for k: int in range(first, first + room_rows.decode_u16(ROOM_ROW * row + 16)):
		var at: int = ASK_ROW * k
		var to: int = ask_rows.decode_u32(at + 8)
		out.append([ask_rows[at], ask_rows[at + 1] != 0, strings[ask_rows.decode_u16(at + 2)], str(ask_rows.decode_u32(at + 4)),
			"" if to == NO_ROOM_ID else str(to)])
	return out

func room_tile(row: int) -> Array:
	var tile_at_row: int = room_rows.decode_u32(ROOM_ROW * row + 4)
	var at: int = TILE_ROW * tile_at_row
	return ["%d" % tile_at_row, [tile_rows.decode_u64(at + 12), tile_rows.decode_u32(at + 20), tile_rows.decode_u32(at + 24)]]

static func room_record(geometry: Dictionary, index: int, slot: int) -> Dictionary:
	var parts: Variant = (geometry.get("records", {}) as Dictionary).get(index, [])
	if not parts is Array or slot >= (parts as Array).size() or not (parts as Array)[slot] is PackedByteArray:
		return {}
	var bytes: PackedByteArray = (parts as Array)[slot]
	var held: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	return held if held is Dictionary else {}

static func parsed(text: PackedByteArray) -> Variant:
	return JSON.parse_string(text.get_string_from_utf8())

func seam_of(id: String, side: int) -> Vector2:
	var held: Array = (seams.get(id, {}) as Dictionary).get(str(side), [])
	return Vector2(float(held[0]), float(held[1])) if held.size() == 2 else Vector2.ZERO

func look_of(frame: String) -> String:
	return str((frames.get(frame, {}) as Dictionary).get("rock", "6a6058"))

func hall_of(frame: String, place: String) -> Dictionary:
	if not frames.has(frame):
		return {}
	return ((frames[frame] as Dictionary).get("halls", {}) as Dictionary).get(place, {})

func door_leaf(id: String, side: String) -> String:
	return str((doors.get("%s:%s" % [id, side], {}) as Dictionary).get("leaf", ""))

func door_clear(id: String, side: String) -> Vector3:
	var clear: Array = (doors.get("%s:%s" % [id, side], {}) as Dictionary).get("clear", [1.5, 2.6, 0.8])
	return Vector3(float(clear[0]), float(clear[1]), float(clear[2]))

func door_tone(id: String, side: String) -> Array:
	return (doors.get("%s:%s" % [id, side], {}) as Dictionary).get("tone", [])

func owns(id: String) -> bool:
	return owned.has(id)

func opens_into(id: String, side: int) -> bool:
	return open_faces.has("%s:%s" % [id, Grid.SIDES[side]])

func stands_under_open(id: String) -> bool:
	return under_open.has(id)

func material_key(index: int) -> String:
	return str(materials[index]) if index >= 0 and index < materials.size() else ""

func fault(why: String) -> void:
	_read_lock.lock()
	faults += 1
	var first: bool = not _warned.has(why)
	_warned[why] = true
	_read_lock.unlock()
	if first:
		push_warning("TileStore: %s in %s: that part is left out" % [why, path])

func fields_of(frame: String, read: Callable) -> Dictionary:
	_fields_lock.lock()
	if not _fields.has(frame):
		_fields[frame] = read.call()
	var held: Dictionary = _fields[frame]
	_fields_lock.unlock()
	return held

func section(row: Array) -> PackedByteArray:
	if not is_instance_valid(opened) or row.size() < 3:
		return PackedByteArray()
	var packed: int = int(row[1])
	var size: int = int(row[2])
	_read_lock.lock()
	var held: int = opened.get_length()
	var bytes := PackedByteArray()
	if start + int(row[0]) + packed <= held:
		opened.seek(start + int(row[0]))
		bytes = opened.get_buffer(packed)
	_read_lock.unlock()
	if bytes.size() != packed:
		fault("a section past the file's end")
		return PackedByteArray()
	var raw: PackedByteArray = bytes.decompress(size, FileAccess.COMPRESSION_ZSTD) if size > 0 else PackedByteArray()
	if raw.size() != size:
		fault("a section that does not unpack to the size its header gives")
		return PackedByteArray()
	return raw

func tile_at(row: Array, tags: Array[int] = EVERY_SECTION) -> Dictionary:
	return decode_tile(section(row), self, tags)

func kept_tile(key: String, row: Array, most: int, tags: Array[int] = EVERY_SECTION, unpack: Callable = Callable()) -> Dictionary:
	key += "#" + ",".join(tags)
	_tiles_lock.lock()
	var found: Dictionary = _tiles.get(key, {})
	_tiles_lock.unlock()
	if not found.is_empty():
		return found
	found = decode_tile(section(row), self, tags, unpack)
	_tiles_lock.lock()
	if not _tiles.has(key):
		_tile_order.append(key)
	_tiles[key] = found
	while _tile_order.size() > most:
		_tiles.erase(_tile_order[0])
		_tile_order.remove_at(0)
	_tiles_lock.unlock()
	return found

func held_faces(key: String) -> TriangleMesh:
	_faces_lock.lock()
	var held: TriangleMesh = _faces.get(key)
	if held == null and _faces_alive.has(key):
		held = _faces_alive[key].get_ref()
	_faces_lock.unlock()
	return held

## Every tile's triangles let go, as in a fresh run; a test starts its measure from here.
func forget_faces() -> void:
	_faces_lock.lock()
	_faces.clear()
	_faces_alive.clear()
	_faces_lock.unlock()

func kept_faces(key: String, most: int, make: Callable) -> TriangleMesh:
	var held: TriangleMesh = held_faces(key)
	if held != null:
		return held
	held = make.call()
	_faces_lock.lock()
	_faces[key] = held
	_faces_alive[key] = weakref(held)
	while _faces.size() > most:
		_faces.erase(_faces.keys()[0])
	_faces_lock.unlock()
	return held

static func decode_tile(raw: PackedByteArray, store: TileStore = null, tags: Array[int] = EVERY_SECTION,
		unpack: Callable = Callable()) -> Dictionary:
	var out: Dictionary = {}
	var at: int = 0
	while at < raw.size():
		if at + SECTION_HEAD > raw.size():
			_fault(store, "a section's head runs past its tile's end")
			break
		var tag: int = raw[at]
		var length: int = raw.decode_u32(at + 1)
		var body: int = at + SECTION_HEAD
		if body + length > raw.size():
			_fault(store, "a section runs past its tile's end")
			break
		if tag == KEYS:
			out[KEYS] = keys_of(raw, body, body + length, store)
			at = body + length
			continue
		if tag == GEOMETRY and RECORDS_ONLY in tags and not GEOMETRY in tags:
			out[GEOMETRY] = geometry(raw, body, body + length, store, true)
			at = body + length
			continue
		if tag in EVERY_SECTION and not tag in tags:
			at = body + length
			continue
		match tag:
			GEOMETRY:
				out[GEOMETRY] = geometry(raw, body, body + length, store, false, unpack)
			INSTANCES:
				out[INSTANCES] = instances(raw, body, body + length, store)
			PLACEMENTS:
				out[PLACEMENTS] = placements(raw, body, body + length, store)
			_:
				_fault(store, "a section of an unknown tag")
				break
		at = body + length
	return out

static func keys_of(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Array:
	var out: Array = []
	for list: int in range(2):
		var names: PackedStringArray = []
		if at + 2 > end:
			_fault(store, "a keys section runs past its end")
			return [[], []]
		var count: int = raw.decode_u16(at)
		at += 2
		for k: int in range(count):
			var length: int = raw.decode_u16(at) if at + 2 <= end else end
			if at + 2 + length > end:
				_fault(store, "a keys section runs past its end")
				return [[], []]
			names.append(raw.slice(at + 2, at + 2 + length).get_string_from_utf8())
			at += 2 + length
		out.append(names)
	return out

static func _fault(store: TileStore, why: String) -> void:
	if store != null:
		store.fault(why)

static func planes(raw: PackedByteArray, at: int, count: int, width: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	var mask: int = (1 << (8 * width)) - 1
	var run: int = 0
	for k: int in range(count):
		var step: int = 0
		for b: int in range(width):
			step |= raw[at + count * b + k] << (8 * b)
		run = (run + step) & mask
		out[k] = run
	return out

static func geometry(raw: PackedByteArray, at: int, end: int, store: TileStore, records_only: bool = false,
		unpack: Callable = Callable()) -> Dictionary:
	var records: Dictionary = {}
	var batches: Array = []
	if at + 4 > end:
		_fault(store, "a geometry section with no record count")
		return {"records": records, "batches": batches}
	var count: int = raw.decode_u32(at)
	at += 4
	for r: int in range(count):
		if at + RECORD_HEAD > end or at + RECORD_HEAD + raw.decode_u32(at + 2) > end:
			_fault(store, "a room's record runs past its section's end")
			return {"records": records, "batches": batches}
		var length: int = raw.decode_u32(at + 2)
		var text: PackedByteArray = raw.slice(at + RECORD_HEAD, at + RECORD_HEAD + length)
		records[raw.decode_u16(at)] = bytes_to_var(text) if is_instance_valid(store) and store.variant else parsed(text)
		at += RECORD_HEAD + length
	if records_only:
		return {"records": records, "batches": batches}
	while at < end:
		if at + BATCH_HEAD > end:
			_fault(store, "a batch's head runs past its section's end")
			break
		var room: int = raw.decode_u16(at)
		var material: int = raw.decode_u16(at + 2)
		var layer_count: int = raw[at + 4]
		var flags: int = raw[at + 5]
		var points: int = raw.decode_u32(at + 6)
		var count_indices: int = raw.decode_u32(at + 10)
		var base := Vector3i(raw.decode_s32(at + 14), raw.decode_s32(at + 18), raw.decode_s32(at + 22))
		at += BATCH_HEAD
		var with_uv: bool = flags & HAS_UV != 0
		var with_uv2: bool = flags & HAS_UV2 != 0
		var bases: int = (8 if with_uv else 0) + (8 if with_uv2 else 0)
		if at + bases > end:
			_fault(store, "a batch's head runs past its section's end")
			break
		var uv_base := Vector2i(raw.decode_s32(at), raw.decode_s32(at + 4)) if with_uv else Vector2i.ZERO
		var uv2_at: int = at + (8 if with_uv else 0)
		var uv2_base := Vector2i(raw.decode_s32(uv2_at), raw.decode_s32(uv2_at + 4)) if with_uv2 else Vector2i.ZERO
		at += bases
		var point_bytes: int = 6 + 2 + 3 + layer_count + (4 if with_uv else 0) + (4 if with_uv2 else 0)
		if points <= 0 or points > 0xFFFF or count_indices % 3 != 0 or layer_count > MOST_LAYERS:
			_fault(store, "a batch with no points, too many, too many layers or a broken triangle")
			break
		if at + points * point_bytes + count_indices * 2 > end:
			_fault(store, "a batch's points or triangles run past its section's end")
			break
		var arrays: Array
		if unpack.is_valid():
			arrays = unpack.call(raw, at, points, count_indices, layer_count, base, flags, uv_base, uv2_base)
		else:
			arrays = batch_arrays(raw, at, points, count_indices, layer_count, base, flags, uv_base, uv2_base)
		if arrays.is_empty():
			_fault(store, "a batch's triangles name points it does not have")
			break
		batches.append([room, material, arrays])
		at += points * point_bytes + count_indices * 2
	return {"records": records, "batches": batches}

static func batch_arrays(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, uv_base: Vector2i, uv2_base: Vector2i) -> Array:
	var with_uv: bool = flags & HAS_UV != 0
	var with_uv2: bool = flags & HAS_UV2 != 0
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions(raw, at, points, base)
	arrays[Mesh.ARRAY_NORMAL] = normals(raw, at + points * 6, points)
	arrays[Mesh.ARRAY_COLOR] = tones(raw, at + points * 8, points)
	if layer_count > 0:
		var surfaces: Array[PackedByteArray] = layer_bytes(raw, at + points * 11, points, layer_count)
		for part: int in surfaces.size():
			arrays[Mesh.ARRAY_CUSTOM0 + part] = surfaces[part]
	if with_uv:
		arrays[Mesh.ARRAY_TEX_UV] = uvs(raw, at + points * (11 + layer_count), points, uv_base, UV_STEPS)
	if with_uv2:
		arrays[Mesh.ARRAY_TEX_UV2] = uvs(raw, at + points * (11 + layer_count + (4 if with_uv else 0)), points, uv2_base, UV2_STEPS)
	var index: PackedInt32Array = indices(raw, at + points * (11 + layer_count + (4 if with_uv else 0) + (4 if with_uv2 else 0)), count_indices, points)
	if index.size() != count_indices:
		return []
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays

static func positions(raw: PackedByteArray, at: int, points: int, base: Vector3i) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points)
	var x: int = 0
	var y: int = 0
	var z: int = 0
	for k: int in range(points):
		x = (x + (raw[at + k] | raw[at + points + k] << 8)) & 0xFFFF
		y = (y + (raw[at + points * 2 + k] | raw[at + points * 3 + k] << 8)) & 0xFFFF
		z = (z + (raw[at + points * 4 + k] | raw[at + points * 5 + k] << 8)) & 0xFFFF
		out[k] = Vector3((base.x + x) / QUANTUM, (base.y + y) / QUANTUM, (base.z + z) / QUANTUM)
	return out

static func normals(raw: PackedByteArray, at: int, points: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points)
	var a: int = 0
	var b: int = 0
	for k: int in range(points):
		a = (a + raw[at + k]) & 0xFF
		b = (b + raw[at + points + k]) & 0xFF
		var u: float = (a - 256 if a > 127 else a) / 127.0
		var v: float = (b - 256 if b > 127 else b) / 127.0
		var up: float = 1.0 - absf(u) - absf(v)
		if up < 0.0:
			var folded: float = (1.0 - absf(v)) * (1.0 if u >= 0.0 else -1.0)
			v = (1.0 - absf(u)) * (1.0 if v >= 0.0 else -1.0)
			u = folded
		out[k] = Vector3(u, up, v).normalized()
	return out

static func tones(raw: PackedByteArray, at: int, points: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(points)
	var r: int = 0
	var g: int = 0
	var b: int = 0
	for k: int in range(points):
		r = (r + raw[at + k]) & 0xFF
		g = (g + raw[at + points + k]) & 0xFF
		b = (b + raw[at + points * 2 + k]) & 0xFF
		out[k] = Color(r / TONE_STEPS, g / TONE_STEPS, b / TONE_STEPS)
	return out

static func layer_bytes(raw: PackedByteArray, at: int, points: int, count: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for part: int in range((count + 3) >> 2):
		var bytes := PackedByteArray()
		bytes.resize(points * 4)
		for c: int in range(part * 4, mini(part * 4 + 4, count)):
			var run: int = 0
			var from: int = at + points * c
			var to: int = c & 3
			for k: int in range(points):
				run = (run + raw[from + k]) & 0xFF
				bytes[k * 4 + to] = run
		out.append(bytes)
	return out

static func uvs(raw: PackedByteArray, at: int, points: int, base: Vector2i, steps: float) -> PackedVector2Array:
	var u: PackedInt32Array = planes(raw, at, points, 2)
	var v: PackedInt32Array = planes(raw, at + points * 2, points, 2)
	var out := PackedVector2Array()
	out.resize(points)
	for k: int in range(points):
		out[k] = Vector2((base.x + u[k]) / steps, (base.y + v[k]) / steps)
	return out

static func indices(raw: PackedByteArray, at: int, count: int, points: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	var index: int = 0
	for k: int in range(count):
		index = (index + (raw[at + k] | raw[at + count + k] << 8)) & 0xFFFF
		if index >= points:
			return PackedInt32Array()
		out[k] = index
	return out

static func row_positions(raw: PackedByteArray, at: int, count: int, base: Vector3i) -> PackedVector3Array:
	var x: PackedInt32Array = planes(raw, at, count, 2)
	var y: PackedInt32Array = planes(raw, at + count * 2, count, 2)
	var z: PackedInt32Array = planes(raw, at + count * 4, count, 2)
	var out := PackedVector3Array()
	out.resize(count)
	for k: int in range(count):
		out[k] = Vector3((base.x + x[k]) / QUANTUM, (base.y + y[k]) / QUANTUM, (base.z + z[k]) / QUANTUM)
	return out

static func row_colours(raw: PackedByteArray, at: int, count: int) -> PackedColorArray:
	var r: PackedInt32Array = planes(raw, at, count, 1)
	var g: PackedInt32Array = planes(raw, at + count, count, 1)
	var b: PackedInt32Array = planes(raw, at + count * 2, count, 1)
	var out := PackedColorArray()
	out.resize(count)
	for k: int in range(count):
		out[k] = Color(r[k] / 255.0, g[k] / 255.0, b[k] / 255.0)
	return out

static func instances(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Dictionary:
	if at + ROWS_HEAD > end:
		_fault(store, "an instances section with no head")
		return {}
	var count: int = raw.decode_u32(at)
	var base := Vector3i(raw.decode_s32(at + 4), raw.decode_s32(at + 8), raw.decode_s32(at + 12))
	at += ROWS_HEAD
	if at + count * 24 > end:
		_fault(store, "an instances section's rows run past its end")
		return {}
	var room: PackedInt32Array = planes(raw, at, count, 2)
	var model: PackedInt32Array = planes(raw, at + count * 2, count, 2)
	var where: PackedVector3Array = row_positions(raw, at + count * 4, count, base)
	var turn: Array[PackedInt32Array] = []
	for k: int in range(4):
		turn.append(planes(raw, at + count * (10 + k), count, 1))
	var scale: Array[PackedInt32Array] = []
	for k: int in range(3):
		scale.append(planes(raw, at + count * (14 + k * 2), count, 2))
	var colour: PackedColorArray = row_colours(raw, at + count * 20, count)
	var flags: PackedInt32Array = planes(raw, at + count * 23, count, 1)
	var placed: Array[Transform3D] = []
	placed.resize(count)
	for k: int in range(count):
		var rotation: Quaternion
		if flags[k] & TILTED != 0:
			rotation = Quaternion(_signed(turn[0][k]), _signed(turn[1][k]), _signed(turn[2][k]), _signed(turn[3][k])).normalized()
		else:
			rotation = Quaternion(Vector3.UP, (turn[0][k] | turn[1][k] << 8) / 65536.0 * TAU)
		var size := Vector3(pow(2.0, (scale[0][k] - 32768) / SCALE_STEPS), pow(2.0, (scale[1][k] - 32768) / SCALE_STEPS), pow(2.0, (scale[2][k] - 32768) / SCALE_STEPS))
		placed[k] = Transform3D(Basis(rotation) * Basis.from_scale(size), where[k])
	return {"room": room, "model": model, "transform": placed, "colour": colour, "flags": flags}

static func _signed(value: int) -> float:
	return (value - 256 if value > 127 else value) / 127.0

static func placements(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Array:
	var out: Array = []
	if at + 4 > end:
		_fault(store, "a placements section with no group count")
		return out
	var groups: int = raw.decode_u32(at)
	at += 4
	if at + groups * GROUP_HEAD + ROWS_HEAD > end:
		_fault(store, "a placements section's groups run past its end")
		return out
	var heads: Array[PackedInt32Array] = []
	var total: int = 0
	for g: int in range(groups):
		var head := PackedInt32Array([raw.decode_u16(at), raw.decode_u16(at + 2), raw.decode_u16(at + 4), raw.decode_u16(at + 6)])
		heads.append(head)
		total += head[2] + head[3]
		at += GROUP_HEAD
	var count: int = raw.decode_u32(at)
	var base := Vector3i(raw.decode_s32(at + 4), raw.decode_s32(at + 8), raw.decode_s32(at + 12))
	at += ROWS_HEAD
	if count != total:
		_fault(store, "a placements section whose groups do not add up to its rows")
		return out
	if at + count * 16 > end:
		_fault(store, "a placements section's rows run past its end")
		return out
	var where: PackedVector3Array = row_positions(raw, at, count, base)
	var yaw: PackedInt32Array = planes(raw, at + count * 6, count, 1)
	var scale: PackedInt32Array = planes(raw, at + count * 7, count, 1)
	var rise: PackedInt32Array = planes(raw, at + count * 8, count, 1)
	var colour: PackedColorArray = row_colours(raw, at + count * 9, count)
	var kind_class: PackedInt32Array = planes(raw, at + count * 12, count, 1)
	var rank: PackedInt32Array = planes(raw, at + count * 13, count, 2)
	var start_at: PackedInt32Array = planes(raw, at + count * 15, count, 1)
	var from: int = 0
	for head: PackedInt32Array in heads:
		var to: int = from + head[2] + head[3]
		var turns := PackedFloat32Array()
		var sizes := PackedFloat32Array()
		var rises := PackedFloat32Array()
		var starts := PackedFloat32Array()
		var classes := PackedByteArray()
		for k: int in range(from, to):
			turns.append(yaw[k] / 256.0 * TAU)
			sizes.append(pow(2.0, (scale[k] - 128) / ROW_SCALE_STEPS))
			rises.append(pow(2.0, (rise[k] - 128) / ROW_SCALE_STEPS))
			starts.append(start_at[k] / 255.0)
			classes.append(kind_class[k])
		out.append({"room": head[0], "kind": head[1], "own": head[2], "extra": head[3], "position": where.slice(from, to), "yaw": turns,
			"scale": sizes, "rise": rises, "colour": colour.slice(from, to), "class": classes, "rank": rank.slice(from, to), "start": starts})
		from = to
	return out
