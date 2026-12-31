class_name GroundFieldFile
extends RefCounted
const LapSpy_ground_field_file = preload("res://tools/lap_spy.gd")

const CORNER: float = -7.5
const UNIT: float = 1.0

const MAGIC: String = "GFLD"
const VERSION: int = 3
const TILES_KEPT: int = 16
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const HEAD: int = 20
const ENTRY: int = 20
const PIXELS: Image.Format = Image.FORMAT_RGBA8

var side: int = 0
var pictures: int = 0
var _handle: FileAccess
var _where: Dictionary[Vector2i, PackedInt64Array] = {}
var _lock := Mutex.new()
var _held: Dictionary[Vector2i, Array] = {}
var _held_lock := Mutex.new()

static func open(folder: String, spec: Dictionary) -> GroundFieldFile:
	LapSpy_ground_field_file.lap("ground_field_file:24")
	var file := GroundFieldFile.new()
	LapSpy_ground_field_file.lap("ground_field_file:25")
	var why: String = file.read(folder.path_join(str(spec.get("file", ""))), spec)
	LapSpy_ground_field_file.lap("ground_field_file:26")
	if not why.is_empty():
		LapSpy_ground_field_file.lap("ground_field_file:27")
		push_warning("GroundFieldFile: %s holds no ground field: %s" % [folder, why])
		LapSpy_ground_field_file.lap("ground_field_file:28")
		return null
	LapSpy_ground_field_file.lap("ground_field_file:29")
	return file

func read(path: String, spec: Dictionary) -> String:
	LapSpy_ground_field_file.lap("ground_field_file:32")
	if int(spec.get("version", -1)) != VERSION:
		LapSpy_ground_field_file.lap("ground_field_file:33")
		return "version %s, not %d" % [spec.get("version"), VERSION]
	LapSpy_ground_field_file.lap("ground_field_file:34")
	_handle = FileAccess.open(path, FileAccess.READ)
	LapSpy_ground_field_file.lap("ground_field_file:35")
	if _handle == null or _handle.get_length() < HEAD:
		LapSpy_ground_field_file.lap("ground_field_file:36")
		return "%s cannot be read" % path.get_file()
	LapSpy_ground_field_file.lap("ground_field_file:37")
	var magic: String = _handle.get_buffer(4).get_string_from_ascii()
	LapSpy_ground_field_file.lap("ground_field_file:38")
	var version: int = _handle.get_32()
	LapSpy_ground_field_file.lap("ground_field_file:39")
	side = _handle.get_32()
	LapSpy_ground_field_file.lap("ground_field_file:40")
	var width: int = _handle.get_32()
	LapSpy_ground_field_file.lap("ground_field_file:41")
	var count: int = _handle.get_32()
	LapSpy_ground_field_file.lap("ground_field_file:42")
	if magic != MAGIC or version != VERSION or side <= 0 or width % 4 != 0:
		LapSpy_ground_field_file.lap("ground_field_file:43")
		return "%s is not a ground field of version %d" % [path.get_file(), VERSION]
	LapSpy_ground_field_file.lap("ground_field_file:44")
	pictures = width / 4
	LapSpy_ground_field_file.lap("ground_field_file:45")
	if side != int(spec.get("tile", side)) or pictures != int(spec.get("layers", pictures)):
		LapSpy_ground_field_file.lap("ground_field_file:46")
		return "%s holds tiles of %d points and %d pictures, world.json says %s and %s" % [path.get_file(), side, pictures,
			spec.get("tile"), spec.get("layers")]
	LapSpy_ground_field_file.lap("ground_field_file:48")
	if _handle.get_length() < HEAD + count * ENTRY:
		LapSpy_ground_field_file.lap("ground_field_file:49")
		return "%s is cut short" % path.get_file()
	LapSpy_ground_field_file.lap("ground_field_file:50")
	var directory: PackedByteArray = _handle.get_buffer(count * ENTRY)
	LapSpy_ground_field_file.lap("ground_field_file:51")
	for n: int in range(count):
		LapSpy_ground_field_file.lap("ground_field_file:52")
		var at: int = n * ENTRY
		LapSpy_ground_field_file.lap("ground_field_file:53")
		var offset: int = directory.decode_u64(at + 8)
		LapSpy_ground_field_file.lap("ground_field_file:54")
		var length: int = directory.decode_u32(at + 16)
		LapSpy_ground_field_file.lap("ground_field_file:55")
		if offset + length > _handle.get_length():
			LapSpy_ground_field_file.lap("ground_field_file:56")
			return "%s entry %d is out of bounds" % [path.get_file(), n]
		LapSpy_ground_field_file.lap("ground_field_file:57")
		_where[Vector2i(directory.decode_s32(at), directory.decode_s32(at + 4))] = PackedInt64Array([offset, length])
	LapSpy_ground_field_file.lap("ground_field_file:58")
	return ""

func has(at: Vector2i) -> bool:
	LapSpy_ground_field_file.lap("ground_field_file:61")
	return _where.has(at)

func drawn_tile(at: Vector2i) -> Array[Image]:
	LapSpy_ground_field_file.lap("ground_field_file:64")
	return tile(at).slice(0, CoverCodecs.FIELD_NEAR_PICTURES)

func tile(at: Vector2i) -> Array[Image]:
	LapSpy_ground_field_file.lap("ground_field_file:67")
	var images: Array[Image] = []
	LapSpy_ground_field_file.lap("ground_field_file:68")
	if not _where.has(at):
		LapSpy_ground_field_file.lap("ground_field_file:69")
		return images
	LapSpy_ground_field_file.lap("ground_field_file:70")
	var where: PackedInt64Array = _where[at]
	LapSpy_ground_field_file.lap("ground_field_file:71")
	_lock.lock()
	LapSpy_ground_field_file.lap("ground_field_file:72")
	_handle.seek(where[0])
	LapSpy_ground_field_file.lap("ground_field_file:73")
	var packed: PackedByteArray = _handle.get_buffer(where[1])
	LapSpy_ground_field_file.lap("ground_field_file:74")
	_lock.unlock()
	LapSpy_ground_field_file.lap("ground_field_file:75")
	var size: int = side * side * 4
	LapSpy_ground_field_file.lap("ground_field_file:76")
	var raw: PackedByteArray = packed.decompress(size * pictures, FileAccess.COMPRESSION_DEFLATE)
	LapSpy_ground_field_file.lap("ground_field_file:77")
	if raw.size() != size * pictures:
		LapSpy_ground_field_file.lap("ground_field_file:78")
		push_warning("GroundFieldFile: tile %s does not inflate to %d bytes" % [at, size * pictures])
		LapSpy_ground_field_file.lap("ground_field_file:79")
		return images
	LapSpy_ground_field_file.lap("ground_field_file:80")
	for index: int in range(pictures):
		LapSpy_ground_field_file.lap("ground_field_file:81")
		images.append(Image.create_from_data(side, side, false, PIXELS, raw.slice(index * size, (index + 1) * size)))
	LapSpy_ground_field_file.lap("ground_field_file:82")
	return images

func point(at: Vector2i) -> PackedByteArray:
	LapSpy_ground_field_file.lap("ground_field_file:85")
	var key := Vector2i(floori(float(at.x) / side), floori(float(at.y) / side))
	LapSpy_ground_field_file.lap("ground_field_file:86")
	_held_lock.lock()
	LapSpy_ground_field_file.lap("ground_field_file:87")
	if not _held.has(key):
		LapSpy_ground_field_file.lap("ground_field_file:88")
		if _held.size() >= TILES_KEPT:
			LapSpy_ground_field_file.lap("ground_field_file:89")
			_held.erase(_held.keys()[0])
		LapSpy_ground_field_file.lap("ground_field_file:90")
		var pictures: Array = []
		LapSpy_ground_field_file.lap("ground_field_file:91")
		for image: Image in tile(key):
			LapSpy_ground_field_file.lap("ground_field_file:92")
			pictures.append(image.get_data())
		LapSpy_ground_field_file.lap("ground_field_file:93")
		_held[key] = pictures
	LapSpy_ground_field_file.lap("ground_field_file:94")
	var held: Array = _held[key]
	LapSpy_ground_field_file.lap("ground_field_file:95")
	_held_lock.unlock()
	LapSpy_ground_field_file.lap("ground_field_file:96")
	if held.size() != CoverCodecs.FIELD_ALL_PICTURES:
		LapSpy_ground_field_file.lap("ground_field_file:97")
		return PackedByteArray()
	LapSpy_ground_field_file.lap("ground_field_file:98")
	var index: int = ((at.y - key.y * side) * side + (at.x - key.x * side)) * 4
	LapSpy_ground_field_file.lap("ground_field_file:99")
	var out := PackedByteArray()
	LapSpy_ground_field_file.lap("ground_field_file:100")
	for picture: PackedByteArray in held:
		LapSpy_ground_field_file.lap("ground_field_file:101")
		out.append_array(picture.slice(index, index + 4))
	LapSpy_ground_field_file.lap("ground_field_file:102")
	return out

static func corners_of(p: Vector2) -> Array:
	LapSpy_ground_field_file.lap("ground_field_file:105")
	var at: Vector2 = (p - Vector2(CORNER, CORNER)) / UNIT
	LapSpy_ground_field_file.lap("ground_field_file:106")
	var n := Vector2i(floori(at.x), floori(at.y))
	LapSpy_ground_field_file.lap("ground_field_file:107")
	var f: Vector2 = at - Vector2(n)
	LapSpy_ground_field_file.lap("ground_field_file:108")
	var out: Array = []
	LapSpy_ground_field_file.lap("ground_field_file:109")
	for corner: Vector2i in CORNERS:
		LapSpy_ground_field_file.lap("ground_field_file:110")
		out.append([n + corner, (f.x if corner.x == 1 else 1.0 - f.x) * (f.y if corner.y == 1 else 1.0 - f.y)])
	LapSpy_ground_field_file.lap("ground_field_file:111")
	return out

func pull_at(p: Vector2) -> Array:
	LapSpy_ground_field_file.lap("ground_field_file:114")
	var pull: float = 0.0
	LapSpy_ground_field_file.lap("ground_field_file:115")
	var kind: int = CoverCodecs.EDGE_OPEN
	LapSpy_ground_field_file.lap("ground_field_file:116")
	var most: float = 0.0
	LapSpy_ground_field_file.lap("ground_field_file:117")
	for one: Array in corners_of(p):
		LapSpy_ground_field_file.lap("ground_field_file:118")
		var w: float = one[1]
		LapSpy_ground_field_file.lap("ground_field_file:119")
		var bytes: PackedByteArray = point(one[0]) if w > 0.0 else PackedByteArray()
		LapSpy_ground_field_file.lap("ground_field_file:120")
		if bytes.is_empty():
			LapSpy_ground_field_file.lap("ground_field_file:121")
			continue
		LapSpy_ground_field_file.lap("ground_field_file:122")
		var here: float = bytes[CoverCodecs.FIELD_PULL_AT] / 255.0
		LapSpy_ground_field_file.lap("ground_field_file:123")
		pull += here * w
		LapSpy_ground_field_file.lap("ground_field_file:124")
		if here * w > most:
			LapSpy_ground_field_file.lap("ground_field_file:125")
			most = here * w
			LapSpy_ground_field_file.lap("ground_field_file:126")
			kind = bytes[CoverCodecs.FIELD_PULL_AT + 1]
	LapSpy_ground_field_file.lap("ground_field_file:127")
	return [pull, kind]
