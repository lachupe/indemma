class_name TileStore
extends RefCounted
const LapSpy_tile_store = preload("res://tools/lap_spy.gd")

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
	LapSpy_tile_store.lap("tile_store:79")
	return held(catalogue, SHELL_META, NAME)

static func kept_on(catalogue: Object) -> TileStore:
	LapSpy_tile_store.lap("tile_store:82")
	return catalogue.get_meta(SHELL_META) as TileStore if catalogue != null and catalogue.has_meta(SHELL_META) else null

static func held(catalogue: Object, meta: StringName, file: String) -> TileStore:
	LapSpy_tile_store.lap("tile_store:85")
	if catalogue == null:
		LapSpy_tile_store.lap("tile_store:86")
		return TileStore.new()
	LapSpy_tile_store.lap("tile_store:87")
	if not catalogue.has_meta(meta):
		LapSpy_tile_store.lap("tile_store:88")
		catalogue.set_meta(meta, read(MapBake.in_map(catalogue, file)))
	LapSpy_tile_store.lap("tile_store:89")
	return catalogue.get_meta(meta) as TileStore

static func read(named: String) -> TileStore:
	LapSpy_tile_store.lap("tile_store:92")
	var store := TileStore.new()
	LapSpy_tile_store.lap("tile_store:93")
	if not FileAccess.file_exists(named):
		LapSpy_tile_store.lap("tile_store:94")
		return store
	LapSpy_tile_store.lap("tile_store:95")
	var handle: FileAccess = FileAccess.open(named, FileAccess.READ)
	LapSpy_tile_store.lap("tile_store:96")
	var magic: String = handle.get_buffer(4).get_string_from_ascii() if handle != null and handle.get_length() >= HEADER else ""
	LapSpy_tile_store.lap("tile_store:97")
	if magic == ROOMS_MAGIC:
		LapSpy_tile_store.lap("tile_store:98")
		return store if store.read_rooms(handle, named) else TileStore.new()
	LapSpy_tile_store.lap("tile_store:99")
	if magic != MAGIC:
		LapSpy_tile_store.lap("tile_store:100")
		push_warning("TileStore: %s is not a tile store" % named)
		LapSpy_tile_store.lap("tile_store:101")
		return store
	LapSpy_tile_store.lap("tile_store:102")
	var length: int = handle.get_32()
	LapSpy_tile_store.lap("tile_store:103")
	var header: Variant = parsed(handle.get_buffer(length))
	LapSpy_tile_store.lap("tile_store:104")
	if not header is Dictionary:
		LapSpy_tile_store.lap("tile_store:105")
		return store
	LapSpy_tile_store.lap("tile_store:106")
	store.frames = (header as Dictionary).get("frames", {})
	LapSpy_tile_store.lap("tile_store:107")
	store.rooms = (header as Dictionary).get("rooms", {})
	LapSpy_tile_store.lap("tile_store:108")
	store.code = (header as Dictionary).get("code", {})
	LapSpy_tile_store.lap("tile_store:109")
	store.tile = float((header as Dictionary).get("tile", 128.0))
	LapSpy_tile_store.lap("tile_store:110")
	store.materials = (header as Dictionary).get("materials", [])
	LapSpy_tile_store.lap("tile_store:111")
	store.formation_kinds = (header as Dictionary).get("formations", [])
	LapSpy_tile_store.lap("tile_store:112")
	store.layers = (header as Dictionary).get("layers", [""])
	LapSpy_tile_store.lap("tile_store:113")
	store.path = named
	LapSpy_tile_store.lap("tile_store:114")
	store.start = HEADER + length
	LapSpy_tile_store.lap("tile_store:115")
	store.opened = handle
	LapSpy_tile_store.lap("tile_store:116")
	for frame: String in store.frames:
		LapSpy_tile_store.lap("tile_store:117")
		for room: Variant in store.frames[frame].get("rooms", []):
			LapSpy_tile_store.lap("tile_store:118")
			store.owned[str(room)] = true
			LapSpy_tile_store.lap("tile_store:119")
			store.rock_of[str(room)] = str(store.frames[frame].get("rock", ""))
			LapSpy_tile_store.lap("tile_store:120")
			store.frame_of[str(room)] = frame
		LapSpy_tile_store.lap("tile_store:121")
		store.surface_of.merge(store.frames[frame].get("surfaces", {}) as Dictionary)
		LapSpy_tile_store.lap("tile_store:122")
		store.doors.merge(store.frames[frame].get("doors", {}) as Dictionary)
		LapSpy_tile_store.lap("tile_store:123")
		for room: Variant in store.frames[frame].get("seams", {}):
			LapSpy_tile_store.lap("tile_store:124")
			(store.seams.get_or_add(str(room), {}) as Dictionary).merge(store.frames[frame]["seams"][room] as Dictionary, true)
	LapSpy_tile_store.lap("tile_store:125")
	return store

func read_rooms(handle: FileAccess, named: String) -> bool:
	LapSpy_tile_store.lap("tile_store:128")
	handle.seek(0)
	LapSpy_tile_store.lap("tile_store:129")
	var head: PackedByteArray = handle.get_buffer(ROOMS_HEAD)
	LapSpy_tile_store.lap("tile_store:130")
	if head.size() != ROOMS_HEAD or head.decode_u32(4) != ROOMS_VERSION:
		LapSpy_tile_store.lap("tile_store:131")
		push_warning("TileStore: %s is a room tiles file of another version" % named)
		LapSpy_tile_store.lap("tile_store:132")
		return false
	LapSpy_tile_store.lap("tile_store:133")
	var counts: Array[int] = []
	LapSpy_tile_store.lap("tile_store:134")
	for k: int in range(6):
		LapSpy_tile_store.lap("tile_store:135")
		counts.append(head.decode_u32(8 + 4 * k))
	LapSpy_tile_store.lap("tile_store:136")
	var offsets: PackedByteArray = handle.get_buffer(4 * (counts[0] + 1))
	LapSpy_tile_store.lap("tile_store:137")
	var text: PackedByteArray = handle.get_buffer(counts[5])
	LapSpy_tile_store.lap("tile_store:138")
	for k: int in range(counts[0]):
		LapSpy_tile_store.lap("tile_store:139")
		strings.append(text.slice(offsets.decode_u32(4 * k), offsets.decode_u32(4 * k + 4)).get_string_from_utf8())
	LapSpy_tile_store.lap("tile_store:140")
	var stamp_rows: PackedByteArray = handle.get_buffer(STAMP_ROW * counts[1])
	LapSpy_tile_store.lap("tile_store:141")
	for k: int in range(counts[1]):
		LapSpy_tile_store.lap("tile_store:142")
		code[strings[stamp_rows.decode_u32(STAMP_ROW * k)]] = stamp_rows.slice(STAMP_ROW * k + 4, STAMP_ROW * (k + 1)).hex_encode()
	LapSpy_tile_store.lap("tile_store:143")
	tile_rows = handle.get_buffer(TILE_ROW * counts[2])
	LapSpy_tile_store.lap("tile_store:144")
	room_rows = handle.get_buffer(ROOM_ROW * counts[3])
	LapSpy_tile_store.lap("tile_store:145")
	ask_rows = handle.get_buffer(ASK_ROW * counts[4])
	LapSpy_tile_store.lap("tile_store:146")
	if tile_rows.size() != TILE_ROW * counts[2] or room_rows.size() != ROOM_ROW * counts[3] or ask_rows.size() != ASK_ROW * counts[4]:
		LapSpy_tile_store.lap("tile_store:147")
		push_warning("TileStore: %s ends inside its tables" % named)
		LapSpy_tile_store.lap("tile_store:148")
		return false
	LapSpy_tile_store.lap("tile_store:149")
	variant = true
	LapSpy_tile_store.lap("tile_store:150")
	path = named
	LapSpy_tile_store.lap("tile_store:151")
	start = handle.get_position()
	LapSpy_tile_store.lap("tile_store:152")
	if code.has("prop_preload_v1"):
		LapSpy_tile_store.lap("tile_store:153")
		prop_preload = _read_preload(handle)
	LapSpy_tile_store.lap("tile_store:154")
	opened = handle
	LapSpy_tile_store.lap("tile_store:155")
	return true

func _read_preload(handle: FileAccess) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:158")
	var offset: int = start
	LapSpy_tile_store.lap("tile_store:159")
	if not tile_rows.is_empty():
		LapSpy_tile_store.lap("tile_store:160")
		var last: int = tile_rows.size() - TILE_ROW
		LapSpy_tile_store.lap("tile_store:161")
		offset += tile_rows.decode_u64(last + 12) + tile_rows.decode_u32(last + 20)
	LapSpy_tile_store.lap("tile_store:162")
	var length: int = handle.get_length() - offset
	LapSpy_tile_store.lap("tile_store:163")
	if offset < start or length <= 0 or length > 16 * 1024 * 1024:
		LapSpy_tile_store.lap("tile_store:164")
		return {}
	LapSpy_tile_store.lap("tile_store:165")
	handle.seek(offset)
	LapSpy_tile_store.lap("tile_store:166")
	var raw: PackedByteArray = handle.get_buffer(length)
	LapSpy_tile_store.lap("tile_store:167")
	handle.seek(start)
	LapSpy_tile_store.lap("tile_store:168")
	if raw.size() != length:
		LapSpy_tile_store.lap("tile_store:169")
		return {}
	LapSpy_tile_store.lap("tile_store:170")
	var hash := HashingContext.new()
	LapSpy_tile_store.lap("tile_store:171")
	hash.start(HashingContext.HASH_SHA256)
	LapSpy_tile_store.lap("tile_store:172")
	hash.update(raw)
	LapSpy_tile_store.lap("tile_store:173")
	if hash.finish().hex_encode() != code["prop_preload_v1"]:
		LapSpy_tile_store.lap("tile_store:174")
		return {}
	LapSpy_tile_store.lap("tile_store:175")
	return TypedRead.dict_of(bytes_to_var(raw))

func room_count() -> int:
	LapSpy_tile_store.lap("tile_store:178")
	return room_rows.size() / ROOM_ROW

func room_row(id: String) -> int:
	LapSpy_tile_store.lap("tile_store:181")
	if not id.is_valid_int():
		LapSpy_tile_store.lap("tile_store:182")
		return -1
	LapSpy_tile_store.lap("tile_store:183")
	var want: int = id.to_int()
	LapSpy_tile_store.lap("tile_store:184")
	var low: int = 0
	LapSpy_tile_store.lap("tile_store:185")
	var high: int = room_count() - 1
	LapSpy_tile_store.lap("tile_store:186")
	while low <= high:
		LapSpy_tile_store.lap("tile_store:187")
		var middle: int = (low + high) >> 1
		LapSpy_tile_store.lap("tile_store:188")
		var held: int = room_rows.decode_u32(ROOM_ROW * middle)
		LapSpy_tile_store.lap("tile_store:189")
		if held == want:
			LapSpy_tile_store.lap("tile_store:190")
			return middle
		LapSpy_tile_store.lap("tile_store:191")
		if held < want:
			LapSpy_tile_store.lap("tile_store:192")
			low = middle + 1
		else:
			LapSpy_tile_store.lap("tile_store:194")
			high = middle - 1
	LapSpy_tile_store.lap("tile_store:195")
	return -1

func room_index(row: int) -> int:
	LapSpy_tile_store.lap("tile_store:198")
	return room_rows.decode_u16(ROOM_ROW * row + 8)

func room_families(row: int) -> int:
	LapSpy_tile_store.lap("tile_store:201")
	return room_rows.decode_u16(ROOM_ROW * row + 10)

func room_overlay(row: int) -> PackedByteArray:
	LapSpy_tile_store.lap("tile_store:204")
	return room_rows.slice(ROOM_ROW * row + 20, ROOM_ROW * row + 20 + OVERLAY_BYTES)

func room_asks(row: int) -> Array:
	LapSpy_tile_store.lap("tile_store:207")
	var out: Array = []
	LapSpy_tile_store.lap("tile_store:208")
	var first: int = room_rows.decode_u32(ROOM_ROW * row + 12)
	LapSpy_tile_store.lap("tile_store:209")
	for k: int in range(first, first + room_rows.decode_u16(ROOM_ROW * row + 16)):
		LapSpy_tile_store.lap("tile_store:210")
		var at: int = ASK_ROW * k
		LapSpy_tile_store.lap("tile_store:211")
		var to: int = ask_rows.decode_u32(at + 8)
		LapSpy_tile_store.lap("tile_store:212")
		out.append([ask_rows[at], ask_rows[at + 1] != 0, strings[ask_rows.decode_u16(at + 2)], str(ask_rows.decode_u32(at + 4)),
			"" if to == NO_ROOM_ID else str(to)])
	LapSpy_tile_store.lap("tile_store:214")
	return out

func room_tile(row: int) -> Array:
	LapSpy_tile_store.lap("tile_store:217")
	var tile_at_row: int = room_rows.decode_u32(ROOM_ROW * row + 4)
	LapSpy_tile_store.lap("tile_store:218")
	var at: int = TILE_ROW * tile_at_row
	LapSpy_tile_store.lap("tile_store:219")
	return ["%d" % tile_at_row, [tile_rows.decode_u64(at + 12), tile_rows.decode_u32(at + 20), tile_rows.decode_u32(at + 24)]]

static func room_record(geometry: Dictionary, index: int, slot: int) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:222")
	var parts: Variant = (geometry.get("records", {}) as Dictionary).get(index, [])
	LapSpy_tile_store.lap("tile_store:223")
	if not parts is Array or slot >= (parts as Array).size() or not (parts as Array)[slot] is PackedByteArray:
		LapSpy_tile_store.lap("tile_store:224")
		return {}
	LapSpy_tile_store.lap("tile_store:225")
	var bytes: PackedByteArray = (parts as Array)[slot]
	LapSpy_tile_store.lap("tile_store:226")
	var held: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	LapSpy_tile_store.lap("tile_store:227")
	return held if held is Dictionary else {}

static func parsed(text: PackedByteArray) -> Variant:
	LapSpy_tile_store.lap("tile_store:230")
	return JSON.parse_string(text.get_string_from_utf8())

func seam_of(id: String, side: int) -> Vector2:
	LapSpy_tile_store.lap("tile_store:233")
	var held: Array = (seams.get(id, {}) as Dictionary).get(str(side), [])
	LapSpy_tile_store.lap("tile_store:234")
	return Vector2(float(held[0]), float(held[1])) if held.size() == 2 else Vector2.ZERO

func look_of(frame: String) -> String:
	LapSpy_tile_store.lap("tile_store:237")
	return str((frames.get(frame, {}) as Dictionary).get("rock", "6a6058"))

func hall_of(frame: String, place: String) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:240")
	if not frames.has(frame):
		LapSpy_tile_store.lap("tile_store:241")
		return {}
	LapSpy_tile_store.lap("tile_store:242")
	return ((frames[frame] as Dictionary).get("halls", {}) as Dictionary).get(place, {})

func door_leaf(id: String, side: String) -> String:
	LapSpy_tile_store.lap("tile_store:245")
	return str((doors.get("%s:%s" % [id, side], {}) as Dictionary).get("leaf", ""))

func door_clear(id: String, side: String) -> Vector3:
	LapSpy_tile_store.lap("tile_store:248")
	var clear: Array = (doors.get("%s:%s" % [id, side], {}) as Dictionary).get("clear", [1.5, 2.6, 0.8])
	LapSpy_tile_store.lap("tile_store:249")
	return Vector3(float(clear[0]), float(clear[1]), float(clear[2]))

func owns(id: String) -> bool:
	LapSpy_tile_store.lap("tile_store:252")
	return owned.has(id)

func material_key(index: int) -> String:
	LapSpy_tile_store.lap("tile_store:255")
	return str(materials[index]) if index >= 0 and index < materials.size() else ""

func fault(why: String) -> void:
	LapSpy_tile_store.lap("tile_store:258")
	_read_lock.lock()
	LapSpy_tile_store.lap("tile_store:259")
	faults += 1
	LapSpy_tile_store.lap("tile_store:260")
	var first: bool = not _warned.has(why)
	LapSpy_tile_store.lap("tile_store:261")
	_warned[why] = true
	LapSpy_tile_store.lap("tile_store:262")
	_read_lock.unlock()
	LapSpy_tile_store.lap("tile_store:263")
	if first:
		LapSpy_tile_store.lap("tile_store:264")
		push_warning("TileStore: %s in %s: that part is left out" % [why, path])

func fields_of(frame: String, read: Callable) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:267")
	_fields_lock.lock()
	LapSpy_tile_store.lap("tile_store:268")
	if not _fields.has(frame):
		LapSpy_tile_store.lap("tile_store:269")
		_fields[frame] = read.call()
	LapSpy_tile_store.lap("tile_store:270")
	var held: Dictionary = _fields[frame]
	LapSpy_tile_store.lap("tile_store:271")
	_fields_lock.unlock()
	LapSpy_tile_store.lap("tile_store:272")
	return held

func section(row: Array) -> PackedByteArray:
	LapSpy_tile_store.lap("tile_store:275")
	if not is_instance_valid(opened) or row.size() < 3:
		LapSpy_tile_store.lap("tile_store:276")
		return PackedByteArray()
	LapSpy_tile_store.lap("tile_store:277")
	var packed: int = int(row[1])
	LapSpy_tile_store.lap("tile_store:278")
	var size: int = int(row[2])
	LapSpy_tile_store.lap("tile_store:279")
	_read_lock.lock()
	LapSpy_tile_store.lap("tile_store:280")
	var held: int = opened.get_length()
	LapSpy_tile_store.lap("tile_store:281")
	var bytes := PackedByteArray()
	LapSpy_tile_store.lap("tile_store:282")
	if start + int(row[0]) + packed <= held:
		LapSpy_tile_store.lap("tile_store:283")
		opened.seek(start + int(row[0]))
		LapSpy_tile_store.lap("tile_store:284")
		bytes = opened.get_buffer(packed)
	LapSpy_tile_store.lap("tile_store:285")
	_read_lock.unlock()
	LapSpy_tile_store.lap("tile_store:286")
	if bytes.size() != packed:
		LapSpy_tile_store.lap("tile_store:287")
		fault("a section past the file's end")
		LapSpy_tile_store.lap("tile_store:288")
		return PackedByteArray()
	LapSpy_tile_store.lap("tile_store:289")
	var raw: PackedByteArray = bytes.decompress(size, FileAccess.COMPRESSION_ZSTD) if size > 0 else PackedByteArray()
	LapSpy_tile_store.lap("tile_store:290")
	if raw.size() != size:
		LapSpy_tile_store.lap("tile_store:291")
		fault("a section that does not unpack to the size its header gives")
		LapSpy_tile_store.lap("tile_store:292")
		return PackedByteArray()
	LapSpy_tile_store.lap("tile_store:293")
	return raw

func tile_at(row: Array, tags: Array[int] = EVERY_SECTION) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:296")
	return decode_tile(section(row), self, tags)

func kept_tile(key: String, row: Array, most: int, tags: Array[int] = EVERY_SECTION, unpack: Callable = Callable()) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:299")
	key += "#" + ",".join(tags)
	LapSpy_tile_store.lap("tile_store:300")
	_tiles_lock.lock()
	LapSpy_tile_store.lap("tile_store:301")
	var found: Dictionary = _tiles.get(key, {})
	LapSpy_tile_store.lap("tile_store:302")
	_tiles_lock.unlock()
	LapSpy_tile_store.lap("tile_store:303")
	if not found.is_empty():
		LapSpy_tile_store.lap("tile_store:304")
		return found
	LapSpy_tile_store.lap("tile_store:305")
	found = decode_tile(section(row), self, tags, unpack)
	LapSpy_tile_store.lap("tile_store:306")
	_tiles_lock.lock()
	LapSpy_tile_store.lap("tile_store:307")
	if not _tiles.has(key):
		LapSpy_tile_store.lap("tile_store:308")
		_tile_order.append(key)
	LapSpy_tile_store.lap("tile_store:309")
	_tiles[key] = found
	LapSpy_tile_store.lap("tile_store:310")
	while _tile_order.size() > most:
		LapSpy_tile_store.lap("tile_store:311")
		_tiles.erase(_tile_order[0])
		LapSpy_tile_store.lap("tile_store:312")
		_tile_order.remove_at(0)
	LapSpy_tile_store.lap("tile_store:313")
	_tiles_lock.unlock()
	LapSpy_tile_store.lap("tile_store:314")
	return found

func held_faces(key: String) -> TriangleMesh:
	LapSpy_tile_store.lap("tile_store:317")
	_faces_lock.lock()
	LapSpy_tile_store.lap("tile_store:318")
	var held: TriangleMesh = _faces.get(key)
	LapSpy_tile_store.lap("tile_store:319")
	if held == null and _faces_alive.has(key):
		LapSpy_tile_store.lap("tile_store:320")
		held = _faces_alive[key].get_ref()
	LapSpy_tile_store.lap("tile_store:321")
	_faces_lock.unlock()
	LapSpy_tile_store.lap("tile_store:322")
	return held

## Every tile's triangles let go, as in a fresh run; a test starts its measure from here.
func forget_faces() -> void:
	LapSpy_tile_store.lap("tile_store:326")
	_faces_lock.lock()
	LapSpy_tile_store.lap("tile_store:327")
	_faces.clear()
	LapSpy_tile_store.lap("tile_store:328")
	_faces_alive.clear()
	LapSpy_tile_store.lap("tile_store:329")
	_faces_lock.unlock()

func kept_faces(key: String, most: int, make: Callable) -> TriangleMesh:
	LapSpy_tile_store.lap("tile_store:332")
	var held: TriangleMesh = held_faces(key)
	LapSpy_tile_store.lap("tile_store:333")
	if held != null:
		LapSpy_tile_store.lap("tile_store:334")
		return held
	LapSpy_tile_store.lap("tile_store:335")
	held = make.call()
	LapSpy_tile_store.lap("tile_store:336")
	_faces_lock.lock()
	LapSpy_tile_store.lap("tile_store:337")
	_faces[key] = held
	LapSpy_tile_store.lap("tile_store:338")
	_faces_alive[key] = weakref(held)
	LapSpy_tile_store.lap("tile_store:339")
	while _faces.size() > most:
		LapSpy_tile_store.lap("tile_store:340")
		_faces.erase(_faces.keys()[0])
	LapSpy_tile_store.lap("tile_store:341")
	_faces_lock.unlock()
	LapSpy_tile_store.lap("tile_store:342")
	return held

static func decode_tile(raw: PackedByteArray, store: TileStore = null, tags: Array[int] = EVERY_SECTION,
		unpack: Callable = Callable()) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:346")
	var out: Dictionary = {}
	LapSpy_tile_store.lap("tile_store:347")
	var at: int = 0
	LapSpy_tile_store.lap("tile_store:348")
	while at < raw.size():
		LapSpy_tile_store.lap("tile_store:349")
		if at + SECTION_HEAD > raw.size():
			LapSpy_tile_store.lap("tile_store:350")
			_fault(store, "a section's head runs past its tile's end")
			LapSpy_tile_store.lap("tile_store:351")
			break
		LapSpy_tile_store.lap("tile_store:352")
		var tag: int = raw[at]
		LapSpy_tile_store.lap("tile_store:353")
		var length: int = raw.decode_u32(at + 1)
		LapSpy_tile_store.lap("tile_store:354")
		var body: int = at + SECTION_HEAD
		LapSpy_tile_store.lap("tile_store:355")
		if body + length > raw.size():
			LapSpy_tile_store.lap("tile_store:356")
			_fault(store, "a section runs past its tile's end")
			LapSpy_tile_store.lap("tile_store:357")
			break
		LapSpy_tile_store.lap("tile_store:358")
		if tag == KEYS:
			LapSpy_tile_store.lap("tile_store:359")
			out[KEYS] = keys_of(raw, body, body + length, store)
			LapSpy_tile_store.lap("tile_store:360")
			at = body + length
			LapSpy_tile_store.lap("tile_store:361")
			continue
		LapSpy_tile_store.lap("tile_store:362")
		if tag == GEOMETRY and RECORDS_ONLY in tags and not GEOMETRY in tags:
			LapSpy_tile_store.lap("tile_store:363")
			out[GEOMETRY] = geometry(raw, body, body + length, store, true)
			LapSpy_tile_store.lap("tile_store:364")
			at = body + length
			LapSpy_tile_store.lap("tile_store:365")
			continue
		LapSpy_tile_store.lap("tile_store:366")
		if tag in EVERY_SECTION and not tag in tags:
			LapSpy_tile_store.lap("tile_store:367")
			at = body + length
			LapSpy_tile_store.lap("tile_store:368")
			continue
		LapSpy_tile_store.lap("tile_store:369")
		match tag:
			GEOMETRY:
				LapSpy_tile_store.lap("tile_store:371")
				out[GEOMETRY] = geometry(raw, body, body + length, store, false, unpack)
			INSTANCES:
				LapSpy_tile_store.lap("tile_store:373")
				out[INSTANCES] = instances(raw, body, body + length, store)
			PLACEMENTS:
				LapSpy_tile_store.lap("tile_store:375")
				out[PLACEMENTS] = placements(raw, body, body + length, store)
			_:
				LapSpy_tile_store.lap("tile_store:377")
				_fault(store, "a section of an unknown tag")
				LapSpy_tile_store.lap("tile_store:378")
				break
		LapSpy_tile_store.lap("tile_store:379")
		at = body + length
	LapSpy_tile_store.lap("tile_store:380")
	return out

static func keys_of(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Array:
	LapSpy_tile_store.lap("tile_store:383")
	var out: Array = []
	LapSpy_tile_store.lap("tile_store:384")
	for list: int in range(2):
		LapSpy_tile_store.lap("tile_store:385")
		var names: PackedStringArray = []
		LapSpy_tile_store.lap("tile_store:386")
		if at + 2 > end:
			LapSpy_tile_store.lap("tile_store:387")
			_fault(store, "a keys section runs past its end")
			LapSpy_tile_store.lap("tile_store:388")
			return [[], []]
		LapSpy_tile_store.lap("tile_store:389")
		var count: int = raw.decode_u16(at)
		LapSpy_tile_store.lap("tile_store:390")
		at += 2
		LapSpy_tile_store.lap("tile_store:391")
		for k: int in range(count):
			LapSpy_tile_store.lap("tile_store:392")
			var length: int = raw.decode_u16(at) if at + 2 <= end else end
			LapSpy_tile_store.lap("tile_store:393")
			if at + 2 + length > end:
				LapSpy_tile_store.lap("tile_store:394")
				_fault(store, "a keys section runs past its end")
				LapSpy_tile_store.lap("tile_store:395")
				return [[], []]
			LapSpy_tile_store.lap("tile_store:396")
			names.append(raw.slice(at + 2, at + 2 + length).get_string_from_utf8())
			LapSpy_tile_store.lap("tile_store:397")
			at += 2 + length
		LapSpy_tile_store.lap("tile_store:398")
		out.append(names)
	LapSpy_tile_store.lap("tile_store:399")
	return out

static func _fault(store: TileStore, why: String) -> void:
	LapSpy_tile_store.lap("tile_store:402")
	if store != null:
		LapSpy_tile_store.lap("tile_store:403")
		store.fault(why)

static func planes(raw: PackedByteArray, at: int, count: int, width: int) -> PackedInt32Array:
	LapSpy_tile_store.lap("tile_store:406")
	var out := PackedInt32Array()
	LapSpy_tile_store.lap("tile_store:407")
	out.resize(count)
	LapSpy_tile_store.lap("tile_store:408")
	var mask: int = (1 << (8 * width)) - 1
	LapSpy_tile_store.lap("tile_store:409")
	var run: int = 0
	LapSpy_tile_store.lap("tile_store:410")
	for k: int in range(count):
		LapSpy_tile_store.lap("tile_store:411")
		var step: int = 0
		LapSpy_tile_store.lap("tile_store:412")
		for b: int in range(width):
			LapSpy_tile_store.lap("tile_store:413")
			step |= raw[at + count * b + k] << (8 * b)
		LapSpy_tile_store.lap("tile_store:414")
		run = (run + step) & mask
		LapSpy_tile_store.lap("tile_store:415")
		out[k] = run
	LapSpy_tile_store.lap("tile_store:416")
	return out

static func geometry(raw: PackedByteArray, at: int, end: int, store: TileStore, records_only: bool = false,
		unpack: Callable = Callable()) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:420")
	var records: Dictionary = {}
	LapSpy_tile_store.lap("tile_store:421")
	var batches: Array = []
	LapSpy_tile_store.lap("tile_store:422")
	if at + 4 > end:
		LapSpy_tile_store.lap("tile_store:423")
		_fault(store, "a geometry section with no record count")
		LapSpy_tile_store.lap("tile_store:424")
		return {"records": records, "batches": batches}
	LapSpy_tile_store.lap("tile_store:425")
	var count: int = raw.decode_u32(at)
	LapSpy_tile_store.lap("tile_store:426")
	at += 4
	LapSpy_tile_store.lap("tile_store:427")
	for r: int in range(count):
		LapSpy_tile_store.lap("tile_store:428")
		if at + RECORD_HEAD > end or at + RECORD_HEAD + raw.decode_u32(at + 2) > end:
			LapSpy_tile_store.lap("tile_store:429")
			_fault(store, "a room's record runs past its section's end")
			LapSpy_tile_store.lap("tile_store:430")
			return {"records": records, "batches": batches}
		LapSpy_tile_store.lap("tile_store:431")
		var length: int = raw.decode_u32(at + 2)
		LapSpy_tile_store.lap("tile_store:432")
		var text: PackedByteArray = raw.slice(at + RECORD_HEAD, at + RECORD_HEAD + length)
		LapSpy_tile_store.lap("tile_store:433")
		records[raw.decode_u16(at)] = bytes_to_var(text) if is_instance_valid(store) and store.variant else parsed(text)
		LapSpy_tile_store.lap("tile_store:434")
		at += RECORD_HEAD + length
	LapSpy_tile_store.lap("tile_store:435")
	if records_only:
		LapSpy_tile_store.lap("tile_store:436")
		return {"records": records, "batches": batches}
	LapSpy_tile_store.lap("tile_store:437")
	while at < end:
		LapSpy_tile_store.lap("tile_store:438")
		if at + BATCH_HEAD > end:
			LapSpy_tile_store.lap("tile_store:439")
			_fault(store, "a batch's head runs past its section's end")
			LapSpy_tile_store.lap("tile_store:440")
			break
		LapSpy_tile_store.lap("tile_store:441")
		var room: int = raw.decode_u16(at)
		LapSpy_tile_store.lap("tile_store:442")
		var material: int = raw.decode_u16(at + 2)
		LapSpy_tile_store.lap("tile_store:443")
		var layer_count: int = raw[at + 4]
		LapSpy_tile_store.lap("tile_store:444")
		var flags: int = raw[at + 5]
		LapSpy_tile_store.lap("tile_store:445")
		var points: int = raw.decode_u32(at + 6)
		LapSpy_tile_store.lap("tile_store:446")
		var count_indices: int = raw.decode_u32(at + 10)
		LapSpy_tile_store.lap("tile_store:447")
		var base := Vector3i(raw.decode_s32(at + 14), raw.decode_s32(at + 18), raw.decode_s32(at + 22))
		LapSpy_tile_store.lap("tile_store:448")
		at += BATCH_HEAD
		LapSpy_tile_store.lap("tile_store:449")
		var with_uv: bool = flags & HAS_UV != 0
		LapSpy_tile_store.lap("tile_store:450")
		var with_uv2: bool = flags & HAS_UV2 != 0
		LapSpy_tile_store.lap("tile_store:451")
		var bases: int = (8 if with_uv else 0) + (8 if with_uv2 else 0)
		LapSpy_tile_store.lap("tile_store:452")
		if at + bases > end:
			LapSpy_tile_store.lap("tile_store:453")
			_fault(store, "a batch's head runs past its section's end")
			LapSpy_tile_store.lap("tile_store:454")
			break
		LapSpy_tile_store.lap("tile_store:455")
		var uv_base := Vector2i(raw.decode_s32(at), raw.decode_s32(at + 4)) if with_uv else Vector2i.ZERO
		LapSpy_tile_store.lap("tile_store:456")
		var uv2_at: int = at + (8 if with_uv else 0)
		LapSpy_tile_store.lap("tile_store:457")
		var uv2_base := Vector2i(raw.decode_s32(uv2_at), raw.decode_s32(uv2_at + 4)) if with_uv2 else Vector2i.ZERO
		LapSpy_tile_store.lap("tile_store:458")
		at += bases
		LapSpy_tile_store.lap("tile_store:459")
		var point_bytes: int = 6 + 2 + 3 + layer_count + (4 if with_uv else 0) + (4 if with_uv2 else 0)
		LapSpy_tile_store.lap("tile_store:460")
		if points <= 0 or points > 0xFFFF or count_indices % 3 != 0 or layer_count > MOST_LAYERS:
			LapSpy_tile_store.lap("tile_store:461")
			_fault(store, "a batch with no points, too many, too many layers or a broken triangle")
			LapSpy_tile_store.lap("tile_store:462")
			break
		LapSpy_tile_store.lap("tile_store:463")
		if at + points * point_bytes + count_indices * 2 > end:
			LapSpy_tile_store.lap("tile_store:464")
			_fault(store, "a batch's points or triangles run past its section's end")
			LapSpy_tile_store.lap("tile_store:465")
			break
		LapSpy_tile_store.lap("tile_store:466")
		var arrays: Array
		LapSpy_tile_store.lap("tile_store:467")
		if unpack.is_valid():
			LapSpy_tile_store.lap("tile_store:468")
			arrays = unpack.call(raw, at, points, count_indices, layer_count, base, flags, uv_base, uv2_base)
		else:
			LapSpy_tile_store.lap("tile_store:470")
			arrays = batch_arrays(raw, at, points, count_indices, layer_count, base, flags, uv_base, uv2_base)
		LapSpy_tile_store.lap("tile_store:471")
		if arrays.is_empty():
			LapSpy_tile_store.lap("tile_store:472")
			_fault(store, "a batch's triangles name points it does not have")
			LapSpy_tile_store.lap("tile_store:473")
			break
		LapSpy_tile_store.lap("tile_store:474")
		batches.append([room, material, arrays])
		LapSpy_tile_store.lap("tile_store:475")
		at += points * point_bytes + count_indices * 2
	LapSpy_tile_store.lap("tile_store:476")
	return {"records": records, "batches": batches}

static func batch_arrays(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, uv_base: Vector2i, uv2_base: Vector2i) -> Array:
	LapSpy_tile_store.lap("tile_store:480")
	var with_uv: bool = flags & HAS_UV != 0
	LapSpy_tile_store.lap("tile_store:481")
	var with_uv2: bool = flags & HAS_UV2 != 0
	LapSpy_tile_store.lap("tile_store:482")
	var arrays: Array = []
	LapSpy_tile_store.lap("tile_store:483")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_tile_store.lap("tile_store:484")
	arrays[Mesh.ARRAY_VERTEX] = positions(raw, at, points, base)
	LapSpy_tile_store.lap("tile_store:485")
	arrays[Mesh.ARRAY_NORMAL] = normals(raw, at + points * 6, points)
	LapSpy_tile_store.lap("tile_store:486")
	arrays[Mesh.ARRAY_COLOR] = tones(raw, at + points * 8, points)
	LapSpy_tile_store.lap("tile_store:487")
	if layer_count > 0:
		LapSpy_tile_store.lap("tile_store:488")
		var surfaces: Array[PackedByteArray] = layer_bytes(raw, at + points * 11, points, layer_count)
		LapSpy_tile_store.lap("tile_store:489")
		for part: int in surfaces.size():
			LapSpy_tile_store.lap("tile_store:490")
			arrays[Mesh.ARRAY_CUSTOM0 + part] = surfaces[part]
	LapSpy_tile_store.lap("tile_store:491")
	if with_uv:
		LapSpy_tile_store.lap("tile_store:492")
		arrays[Mesh.ARRAY_TEX_UV] = uvs(raw, at + points * (11 + layer_count), points, uv_base, UV_STEPS)
	LapSpy_tile_store.lap("tile_store:493")
	if with_uv2:
		LapSpy_tile_store.lap("tile_store:494")
		arrays[Mesh.ARRAY_TEX_UV2] = uvs(raw, at + points * (11 + layer_count + (4 if with_uv else 0)), points, uv2_base, UV2_STEPS)
	LapSpy_tile_store.lap("tile_store:495")
	var index: PackedInt32Array = indices(raw, at + points * (11 + layer_count + (4 if with_uv else 0) + (4 if with_uv2 else 0)), count_indices, points)
	LapSpy_tile_store.lap("tile_store:496")
	if index.size() != count_indices:
		LapSpy_tile_store.lap("tile_store:497")
		return []
	LapSpy_tile_store.lap("tile_store:498")
	arrays[Mesh.ARRAY_INDEX] = index
	LapSpy_tile_store.lap("tile_store:499")
	return arrays

static func positions(raw: PackedByteArray, at: int, points: int, base: Vector3i) -> PackedVector3Array:
	LapSpy_tile_store.lap("tile_store:502")
	var out := PackedVector3Array()
	LapSpy_tile_store.lap("tile_store:503")
	out.resize(points)
	LapSpy_tile_store.lap("tile_store:504")
	var x: int = 0
	LapSpy_tile_store.lap("tile_store:505")
	var y: int = 0
	LapSpy_tile_store.lap("tile_store:506")
	var z: int = 0
	LapSpy_tile_store.lap("tile_store:507")
	for k: int in range(points):
		LapSpy_tile_store.lap("tile_store:508")
		x = (x + (raw[at + k] | raw[at + points + k] << 8)) & 0xFFFF
		LapSpy_tile_store.lap("tile_store:509")
		y = (y + (raw[at + points * 2 + k] | raw[at + points * 3 + k] << 8)) & 0xFFFF
		LapSpy_tile_store.lap("tile_store:510")
		z = (z + (raw[at + points * 4 + k] | raw[at + points * 5 + k] << 8)) & 0xFFFF
		LapSpy_tile_store.lap("tile_store:511")
		out[k] = Vector3((base.x + x) / QUANTUM, (base.y + y) / QUANTUM, (base.z + z) / QUANTUM)
	LapSpy_tile_store.lap("tile_store:512")
	return out

static func normals(raw: PackedByteArray, at: int, points: int) -> PackedVector3Array:
	LapSpy_tile_store.lap("tile_store:515")
	var out := PackedVector3Array()
	LapSpy_tile_store.lap("tile_store:516")
	out.resize(points)
	LapSpy_tile_store.lap("tile_store:517")
	var a: int = 0
	LapSpy_tile_store.lap("tile_store:518")
	var b: int = 0
	LapSpy_tile_store.lap("tile_store:519")
	for k: int in range(points):
		LapSpy_tile_store.lap("tile_store:520")
		a = (a + raw[at + k]) & 0xFF
		LapSpy_tile_store.lap("tile_store:521")
		b = (b + raw[at + points + k]) & 0xFF
		LapSpy_tile_store.lap("tile_store:522")
		var u: float = (a - 256 if a > 127 else a) / 127.0
		LapSpy_tile_store.lap("tile_store:523")
		var v: float = (b - 256 if b > 127 else b) / 127.0
		LapSpy_tile_store.lap("tile_store:524")
		var up: float = 1.0 - absf(u) - absf(v)
		LapSpy_tile_store.lap("tile_store:525")
		if up < 0.0:
			LapSpy_tile_store.lap("tile_store:526")
			var folded: float = (1.0 - absf(v)) * (1.0 if u >= 0.0 else -1.0)
			LapSpy_tile_store.lap("tile_store:527")
			v = (1.0 - absf(u)) * (1.0 if v >= 0.0 else -1.0)
			LapSpy_tile_store.lap("tile_store:528")
			u = folded
		LapSpy_tile_store.lap("tile_store:529")
		out[k] = Vector3(u, up, v).normalized()
	LapSpy_tile_store.lap("tile_store:530")
	return out

static func tones(raw: PackedByteArray, at: int, points: int) -> PackedColorArray:
	LapSpy_tile_store.lap("tile_store:533")
	var out := PackedColorArray()
	LapSpy_tile_store.lap("tile_store:534")
	out.resize(points)
	LapSpy_tile_store.lap("tile_store:535")
	var r: int = 0
	LapSpy_tile_store.lap("tile_store:536")
	var g: int = 0
	LapSpy_tile_store.lap("tile_store:537")
	var b: int = 0
	LapSpy_tile_store.lap("tile_store:538")
	for k: int in range(points):
		LapSpy_tile_store.lap("tile_store:539")
		r = (r + raw[at + k]) & 0xFF
		LapSpy_tile_store.lap("tile_store:540")
		g = (g + raw[at + points + k]) & 0xFF
		LapSpy_tile_store.lap("tile_store:541")
		b = (b + raw[at + points * 2 + k]) & 0xFF
		LapSpy_tile_store.lap("tile_store:542")
		out[k] = Color(r / TONE_STEPS, g / TONE_STEPS, b / TONE_STEPS)
	LapSpy_tile_store.lap("tile_store:543")
	return out

static func layer_bytes(raw: PackedByteArray, at: int, points: int, count: int) -> Array[PackedByteArray]:
	LapSpy_tile_store.lap("tile_store:546")
	var out: Array[PackedByteArray] = []
	LapSpy_tile_store.lap("tile_store:547")
	for part: int in range((count + 3) >> 2):
		LapSpy_tile_store.lap("tile_store:548")
		var bytes := PackedByteArray()
		LapSpy_tile_store.lap("tile_store:549")
		bytes.resize(points * 4)
		LapSpy_tile_store.lap("tile_store:550")
		for c: int in range(part * 4, mini(part * 4 + 4, count)):
			LapSpy_tile_store.lap("tile_store:551")
			var run: int = 0
			LapSpy_tile_store.lap("tile_store:552")
			var from: int = at + points * c
			LapSpy_tile_store.lap("tile_store:553")
			var to: int = c & 3
			LapSpy_tile_store.lap("tile_store:554")
			for k: int in range(points):
				LapSpy_tile_store.lap("tile_store:555")
				run = (run + raw[from + k]) & 0xFF
				LapSpy_tile_store.lap("tile_store:556")
				bytes[k * 4 + to] = run
		LapSpy_tile_store.lap("tile_store:557")
		out.append(bytes)
	LapSpy_tile_store.lap("tile_store:558")
	return out

static func uvs(raw: PackedByteArray, at: int, points: int, base: Vector2i, steps: float) -> PackedVector2Array:
	LapSpy_tile_store.lap("tile_store:561")
	var u: PackedInt32Array = planes(raw, at, points, 2)
	LapSpy_tile_store.lap("tile_store:562")
	var v: PackedInt32Array = planes(raw, at + points * 2, points, 2)
	LapSpy_tile_store.lap("tile_store:563")
	var out := PackedVector2Array()
	LapSpy_tile_store.lap("tile_store:564")
	out.resize(points)
	LapSpy_tile_store.lap("tile_store:565")
	for k: int in range(points):
		LapSpy_tile_store.lap("tile_store:566")
		out[k] = Vector2((base.x + u[k]) / steps, (base.y + v[k]) / steps)
	LapSpy_tile_store.lap("tile_store:567")
	return out

static func indices(raw: PackedByteArray, at: int, count: int, points: int) -> PackedInt32Array:
	LapSpy_tile_store.lap("tile_store:570")
	var out := PackedInt32Array()
	LapSpy_tile_store.lap("tile_store:571")
	out.resize(count)
	LapSpy_tile_store.lap("tile_store:572")
	var index: int = 0
	LapSpy_tile_store.lap("tile_store:573")
	for k: int in range(count):
		LapSpy_tile_store.lap("tile_store:574")
		index = (index + (raw[at + k] | raw[at + count + k] << 8)) & 0xFFFF
		LapSpy_tile_store.lap("tile_store:575")
		if index >= points:
			LapSpy_tile_store.lap("tile_store:576")
			return PackedInt32Array()
		LapSpy_tile_store.lap("tile_store:577")
		out[k] = index
	LapSpy_tile_store.lap("tile_store:578")
	return out

static func row_positions(raw: PackedByteArray, at: int, count: int, base: Vector3i) -> PackedVector3Array:
	LapSpy_tile_store.lap("tile_store:581")
	var x: PackedInt32Array = planes(raw, at, count, 2)
	LapSpy_tile_store.lap("tile_store:582")
	var y: PackedInt32Array = planes(raw, at + count * 2, count, 2)
	LapSpy_tile_store.lap("tile_store:583")
	var z: PackedInt32Array = planes(raw, at + count * 4, count, 2)
	LapSpy_tile_store.lap("tile_store:584")
	var out := PackedVector3Array()
	LapSpy_tile_store.lap("tile_store:585")
	out.resize(count)
	LapSpy_tile_store.lap("tile_store:586")
	for k: int in range(count):
		LapSpy_tile_store.lap("tile_store:587")
		out[k] = Vector3((base.x + x[k]) / QUANTUM, (base.y + y[k]) / QUANTUM, (base.z + z[k]) / QUANTUM)
	LapSpy_tile_store.lap("tile_store:588")
	return out

static func row_colours(raw: PackedByteArray, at: int, count: int) -> PackedColorArray:
	LapSpy_tile_store.lap("tile_store:591")
	var r: PackedInt32Array = planes(raw, at, count, 1)
	LapSpy_tile_store.lap("tile_store:592")
	var g: PackedInt32Array = planes(raw, at + count, count, 1)
	LapSpy_tile_store.lap("tile_store:593")
	var b: PackedInt32Array = planes(raw, at + count * 2, count, 1)
	LapSpy_tile_store.lap("tile_store:594")
	var out := PackedColorArray()
	LapSpy_tile_store.lap("tile_store:595")
	out.resize(count)
	LapSpy_tile_store.lap("tile_store:596")
	for k: int in range(count):
		LapSpy_tile_store.lap("tile_store:597")
		out[k] = Color(r[k] / 255.0, g[k] / 255.0, b[k] / 255.0)
	LapSpy_tile_store.lap("tile_store:598")
	return out

static func instances(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Dictionary:
	LapSpy_tile_store.lap("tile_store:601")
	if at + ROWS_HEAD > end:
		LapSpy_tile_store.lap("tile_store:602")
		_fault(store, "an instances section with no head")
		LapSpy_tile_store.lap("tile_store:603")
		return {}
	LapSpy_tile_store.lap("tile_store:604")
	var count: int = raw.decode_u32(at)
	LapSpy_tile_store.lap("tile_store:605")
	var base := Vector3i(raw.decode_s32(at + 4), raw.decode_s32(at + 8), raw.decode_s32(at + 12))
	LapSpy_tile_store.lap("tile_store:606")
	at += ROWS_HEAD
	LapSpy_tile_store.lap("tile_store:607")
	if at + count * 24 > end:
		LapSpy_tile_store.lap("tile_store:608")
		_fault(store, "an instances section's rows run past its end")
		LapSpy_tile_store.lap("tile_store:609")
		return {}
	LapSpy_tile_store.lap("tile_store:610")
	var room: PackedInt32Array = planes(raw, at, count, 2)
	LapSpy_tile_store.lap("tile_store:611")
	var model: PackedInt32Array = planes(raw, at + count * 2, count, 2)
	LapSpy_tile_store.lap("tile_store:612")
	var where: PackedVector3Array = row_positions(raw, at + count * 4, count, base)
	LapSpy_tile_store.lap("tile_store:613")
	var turn: Array[PackedInt32Array] = []
	LapSpy_tile_store.lap("tile_store:614")
	for k: int in range(4):
		LapSpy_tile_store.lap("tile_store:615")
		turn.append(planes(raw, at + count * (10 + k), count, 1))
	LapSpy_tile_store.lap("tile_store:616")
	var scale: Array[PackedInt32Array] = []
	LapSpy_tile_store.lap("tile_store:617")
	for k: int in range(3):
		LapSpy_tile_store.lap("tile_store:618")
		scale.append(planes(raw, at + count * (14 + k * 2), count, 2))
	LapSpy_tile_store.lap("tile_store:619")
	var colour: PackedColorArray = row_colours(raw, at + count * 20, count)
	LapSpy_tile_store.lap("tile_store:620")
	var flags: PackedInt32Array = planes(raw, at + count * 23, count, 1)
	LapSpy_tile_store.lap("tile_store:621")
	var placed: Array[Transform3D] = []
	LapSpy_tile_store.lap("tile_store:622")
	placed.resize(count)
	LapSpy_tile_store.lap("tile_store:623")
	for k: int in range(count):
		LapSpy_tile_store.lap("tile_store:624")
		var rotation: Quaternion
		LapSpy_tile_store.lap("tile_store:625")
		if flags[k] & TILTED != 0:
			LapSpy_tile_store.lap("tile_store:626")
			rotation = Quaternion(_signed(turn[0][k]), _signed(turn[1][k]), _signed(turn[2][k]), _signed(turn[3][k])).normalized()
		else:
			LapSpy_tile_store.lap("tile_store:628")
			rotation = Quaternion(Vector3.UP, (turn[0][k] | turn[1][k] << 8) / 65536.0 * TAU)
		LapSpy_tile_store.lap("tile_store:629")
		var size := Vector3(pow(2.0, (scale[0][k] - 32768) / SCALE_STEPS), pow(2.0, (scale[1][k] - 32768) / SCALE_STEPS), pow(2.0, (scale[2][k] - 32768) / SCALE_STEPS))
		LapSpy_tile_store.lap("tile_store:630")
		placed[k] = Transform3D(Basis(rotation) * Basis.from_scale(size), where[k])
	LapSpy_tile_store.lap("tile_store:631")
	return {"room": room, "model": model, "transform": placed, "colour": colour, "flags": flags}

static func _signed(value: int) -> float:
	LapSpy_tile_store.lap("tile_store:634")
	return (value - 256 if value > 127 else value) / 127.0

static func placements(raw: PackedByteArray, at: int, end: int, store: TileStore) -> Array:
	LapSpy_tile_store.lap("tile_store:637")
	var out: Array = []
	LapSpy_tile_store.lap("tile_store:638")
	if at + 4 > end:
		LapSpy_tile_store.lap("tile_store:639")
		_fault(store, "a placements section with no group count")
		LapSpy_tile_store.lap("tile_store:640")
		return out
	LapSpy_tile_store.lap("tile_store:641")
	var groups: int = raw.decode_u32(at)
	LapSpy_tile_store.lap("tile_store:642")
	at += 4
	LapSpy_tile_store.lap("tile_store:643")
	if at + groups * GROUP_HEAD + ROWS_HEAD > end:
		LapSpy_tile_store.lap("tile_store:644")
		_fault(store, "a placements section's groups run past its end")
		LapSpy_tile_store.lap("tile_store:645")
		return out
	LapSpy_tile_store.lap("tile_store:646")
	var heads: Array[PackedInt32Array] = []
	LapSpy_tile_store.lap("tile_store:647")
	var total: int = 0
	LapSpy_tile_store.lap("tile_store:648")
	for g: int in range(groups):
		LapSpy_tile_store.lap("tile_store:649")
		var head := PackedInt32Array([raw.decode_u16(at), raw.decode_u16(at + 2), raw.decode_u16(at + 4), raw.decode_u16(at + 6)])
		LapSpy_tile_store.lap("tile_store:650")
		heads.append(head)
		LapSpy_tile_store.lap("tile_store:651")
		total += head[2] + head[3]
		LapSpy_tile_store.lap("tile_store:652")
		at += GROUP_HEAD
	LapSpy_tile_store.lap("tile_store:653")
	var count: int = raw.decode_u32(at)
	LapSpy_tile_store.lap("tile_store:654")
	var base := Vector3i(raw.decode_s32(at + 4), raw.decode_s32(at + 8), raw.decode_s32(at + 12))
	LapSpy_tile_store.lap("tile_store:655")
	at += ROWS_HEAD
	LapSpy_tile_store.lap("tile_store:656")
	if count != total:
		LapSpy_tile_store.lap("tile_store:657")
		_fault(store, "a placements section whose groups do not add up to its rows")
		LapSpy_tile_store.lap("tile_store:658")
		return out
	LapSpy_tile_store.lap("tile_store:659")
	if at + count * 16 > end:
		LapSpy_tile_store.lap("tile_store:660")
		_fault(store, "a placements section's rows run past its end")
		LapSpy_tile_store.lap("tile_store:661")
		return out
	LapSpy_tile_store.lap("tile_store:662")
	var where: PackedVector3Array = row_positions(raw, at, count, base)
	LapSpy_tile_store.lap("tile_store:663")
	var yaw: PackedInt32Array = planes(raw, at + count * 6, count, 1)
	LapSpy_tile_store.lap("tile_store:664")
	var scale: PackedInt32Array = planes(raw, at + count * 7, count, 1)
	LapSpy_tile_store.lap("tile_store:665")
	var rise: PackedInt32Array = planes(raw, at + count * 8, count, 1)
	LapSpy_tile_store.lap("tile_store:666")
	var colour: PackedColorArray = row_colours(raw, at + count * 9, count)
	LapSpy_tile_store.lap("tile_store:667")
	var kind_class: PackedInt32Array = planes(raw, at + count * 12, count, 1)
	LapSpy_tile_store.lap("tile_store:668")
	var rank: PackedInt32Array = planes(raw, at + count * 13, count, 2)
	LapSpy_tile_store.lap("tile_store:669")
	var start_at: PackedInt32Array = planes(raw, at + count * 15, count, 1)
	LapSpy_tile_store.lap("tile_store:670")
	var from: int = 0
	LapSpy_tile_store.lap("tile_store:671")
	for head: PackedInt32Array in heads:
		LapSpy_tile_store.lap("tile_store:672")
		var to: int = from + head[2] + head[3]
		LapSpy_tile_store.lap("tile_store:673")
		var turns := PackedFloat32Array()
		LapSpy_tile_store.lap("tile_store:674")
		var sizes := PackedFloat32Array()
		LapSpy_tile_store.lap("tile_store:675")
		var rises := PackedFloat32Array()
		LapSpy_tile_store.lap("tile_store:676")
		var starts := PackedFloat32Array()
		LapSpy_tile_store.lap("tile_store:677")
		var classes := PackedByteArray()
		LapSpy_tile_store.lap("tile_store:678")
		for k: int in range(from, to):
			LapSpy_tile_store.lap("tile_store:679")
			turns.append(yaw[k] / 256.0 * TAU)
			LapSpy_tile_store.lap("tile_store:680")
			sizes.append(pow(2.0, (scale[k] - 128) / ROW_SCALE_STEPS))
			LapSpy_tile_store.lap("tile_store:681")
			rises.append(pow(2.0, (rise[k] - 128) / ROW_SCALE_STEPS))
			LapSpy_tile_store.lap("tile_store:682")
			starts.append(start_at[k] / 255.0)
			LapSpy_tile_store.lap("tile_store:683")
			classes.append(kind_class[k])
		LapSpy_tile_store.lap("tile_store:684")
		out.append({"room": head[0], "kind": head[1], "own": head[2], "extra": head[3], "position": where.slice(from, to), "yaw": turns,
			"scale": sizes, "rise": rises, "colour": colour.slice(from, to), "class": classes, "rank": rank.slice(from, to), "start": starts})
		LapSpy_tile_store.lap("tile_store:686")
		from = to
	LapSpy_tile_store.lap("tile_store:687")
	return out
