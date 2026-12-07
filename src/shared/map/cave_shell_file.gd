class_name CaveShellFile
extends RefCounted

const NAME: String = "cave_shell.bin"
const HEADER: int = 8
const MAGIC: String = "CSH7"
const MAGIC_OLD: String = "CSH5"
const POINT_BYTES: int = 19
const POINT_BYTES_OLD: int = 11
const LAYER_BYTES: int = 8
const POINT_BYTES_OF: Dictionary[String, int] = {MAGIC: POINT_BYTES, "CSH6": 18, MAGIC_OLD: POINT_BYTES_OLD}
const LAYER_FORMAT: int = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
const TONE_STEPS: float = 128.0
const QUANTUM: float = 64.0

var frames: Dictionary = {}
var owned: Dictionary[String, bool] = {}
var path: String = ""
var start: int = 0
var tile: float = 128.0
var doors: Dictionary = {}
var frame_of: Dictionary[String, String] = {}
var rock_of: Dictionary[String, String] = {}
var formation_kinds: Array = []
var layers: Array = [""]
var point_bytes: int = POINT_BYTES
var opened: FileAccess = null
var _read_lock := Mutex.new()
var _warned: Dictionary[String, bool] = {}
var _fields_lock := Mutex.new()
var _fields: Dictionary[String, Dictionary] = {}

static func of(catalogue: Object) -> CaveShellFile:
	if catalogue == null:
		return CaveShellFile.new()
	if not catalogue.has_meta(&"cave_shells"):
		catalogue.set_meta(&"cave_shells", read())
	return catalogue.get_meta(&"cave_shells") as CaveShellFile

static func read(named: String = "") -> CaveShellFile:
	var file := CaveShellFile.new()
	if named.is_empty():
		named = BakeFolder.named(NAME)
	if not FileAccess.file_exists(named):
		return file
	var handle: FileAccess = FileAccess.open(named, FileAccess.READ)
	var magic: String = handle.get_buffer(4).get_string_from_ascii() if handle != null and handle.get_length() >= HEADER else ""
	if not POINT_BYTES_OF.has(magic):
		push_warning("CaveShellFile: %s is not a shell file" % named)
		return file
	file.point_bytes = POINT_BYTES_OF[magic]
	var length: int = handle.get_32()
	var header: Variant = JSON.parse_string(handle.get_buffer(length).get_string_from_utf8())
	if not header is Dictionary:
		return file
	file.frames = (header as Dictionary).get("frames", {})
	file.tile = float((header as Dictionary).get("tile", 128.0))
	file.formation_kinds = (header as Dictionary).get("formations", [])
	file.layers = (header as Dictionary).get("layers", [""])
	file.path = named
	file.start = HEADER + length
	file.opened = handle
	for frame: String in file.frames:
		for room: Variant in file.frames[frame]["rooms"]:
			file.owned[str(room)] = true
			file.rock_of[str(room)] = str(file.frames[frame]["rock"])
			file.frame_of[str(room)] = frame
		file.doors.merge(file.frames[frame].get("doors", {}) as Dictionary)
	return file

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

func owns(id: String) -> bool:
	return owned.has(id)

func fault(why: String) -> void:
	_read_lock.lock()
	var first: bool = not _warned.has(why)
	_warned[why] = true
	_read_lock.unlock()
	if first:
		push_warning("CaveShellFile: %s in %s: that part of the shell is left out" % [why, path])

func fields_of(frame: String, read: Callable) -> Dictionary:
	_fields_lock.lock()
	if not _fields.has(frame):
		_fields[frame] = read.call()
	var held: Dictionary = _fields[frame]
	_fields_lock.unlock()
	return held

func section(row: Array) -> PackedByteArray:
	if opened == null or row.size() < 3:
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

func batches_of(row: Array) -> Array:
	return decode_tile(section(row), self)

static func add_batch(mesh: ArrayMesh, arrays: Array) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, LAYER_FORMAT if arrays[Mesh.ARRAY_CUSTOM0] != null else 0)

static func decode_tile(raw: PackedByteArray, file: CaveShellFile = null) -> Array:
	var out: Array = []
	var at: int = 0
	var size: int = file.point_bytes if file != null else POINT_BYTES
	while at < raw.size():
		var why: String = batch_fault(raw, at, size)
		if not why.is_empty():
			if file != null:
				file.fault(why)
			break
		var points: int = raw.decode_u32(at + 1)
		var count: int = raw.decode_u32(at + 5)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions(raw, at + 21, points, Vector3i(raw.decode_s32(at + 9), raw.decode_s32(at + 13), raw.decode_s32(at + 17)))
		arrays[Mesh.ARRAY_NORMAL] = normals(raw, at + 21 + points * 6, points)
		arrays[Mesh.ARRAY_COLOR] = tones(raw, at + 21 + points * 8, points)
		if size > POINT_BYTES_OLD:
			var surfaces: Array[PackedByteArray] = layer_bytes(raw, at + 21 + points * 11, points, size - POINT_BYTES_OLD)
			arrays[Mesh.ARRAY_CUSTOM0] = surfaces[0]
			arrays[Mesh.ARRAY_CUSTOM1] = surfaces[1]
		var index: PackedInt32Array = indices(raw, at + 21 + points * size, count, points)
		if index.size() != count:
			if file != null:
				file.fault("a batch's triangles name points it does not have")
			break
		arrays[Mesh.ARRAY_INDEX] = index
		out.append([raw[at], arrays])
		at += 21 + points * size + count * 2
	return out

static func batch_fault(raw: PackedByteArray, at: int, size: int = POINT_BYTES) -> String:
	if at + 21 > raw.size():
		return "a batch's head runs past its tile's end"
	var points: int = raw.decode_u32(at + 1)
	var count: int = raw.decode_u32(at + 5)
	if points <= 0 or points > 0xFFFF or count % 3 != 0:
		return "a batch with no points, too many, or a broken triangle"
	if at + 21 + points * size + count * 2 > raw.size():
		return "a batch's points or triangles run past its tile's end"
	return ""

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

static func layer_bytes(raw: PackedByteArray, at: int, points: int, planes: int = LAYER_BYTES) -> Array[PackedByteArray]:
	var first := PackedByteArray()
	var second := PackedByteArray()
	first.resize(points * 4)
	second.resize(points * 4)
	var run: PackedInt32Array = PackedInt32Array()
	run.resize(LAYER_BYTES)
	for k: int in range(points):
		for c: int in range(planes):
			run[c] = (run[c] + raw[at + points * c + k]) & 0xFF
		first[k * 4] = run[0]
		first[k * 4 + 1] = run[1]
		first[k * 4 + 2] = run[2]
		first[k * 4 + 3] = run[3]
		second[k * 4] = run[4]
		second[k * 4 + 1] = run[5]
		second[k * 4 + 2] = run[6]
		second[k * 4 + 3] = run[7]
	return [first, second]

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
