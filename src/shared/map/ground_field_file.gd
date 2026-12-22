class_name GroundFieldFile
extends RefCounted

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
	var file := GroundFieldFile.new()
	var why: String = file.read(folder.path_join(str(spec.get("file", ""))), spec)
	if not why.is_empty():
		push_warning("GroundFieldFile: %s holds no ground field: %s" % [folder, why])
		return null
	return file

func read(path: String, spec: Dictionary) -> String:
	if int(spec.get("version", -1)) != VERSION:
		return "version %s, not %d" % [spec.get("version"), VERSION]
	_handle = FileAccess.open(path, FileAccess.READ)
	if _handle == null or _handle.get_length() < HEAD:
		return "%s cannot be read" % path.get_file()
	var magic: String = _handle.get_buffer(4).get_string_from_ascii()
	var version: int = _handle.get_32()
	side = _handle.get_32()
	var width: int = _handle.get_32()
	var count: int = _handle.get_32()
	if magic != MAGIC or version != VERSION or side <= 0 or width % 4 != 0:
		return "%s is not a ground field of version %d" % [path.get_file(), VERSION]
	pictures = width / 4
	if side != int(spec.get("tile", side)) or pictures != int(spec.get("layers", pictures)):
		return "%s holds tiles of %d points and %d pictures, world.json says %s and %s" % [path.get_file(), side, pictures,
			spec.get("tile"), spec.get("layers")]
	if _handle.get_length() < HEAD + count * ENTRY:
		return "%s is cut short" % path.get_file()
	var directory: PackedByteArray = _handle.get_buffer(count * ENTRY)
	for n: int in range(count):
		var at: int = n * ENTRY
		var offset: int = directory.decode_u64(at + 8)
		var length: int = directory.decode_u32(at + 16)
		if offset + length > _handle.get_length():
			return "%s entry %d is out of bounds" % [path.get_file(), n]
		_where[Vector2i(directory.decode_s32(at), directory.decode_s32(at + 4))] = PackedInt64Array([offset, length])
	return ""

func has(at: Vector2i) -> bool:
	return _where.has(at)

func drawn_tile(at: Vector2i) -> Array[Image]:
	return tile(at).slice(0, CoverCodecs.FIELD_NEAR_PICTURES)

func tile(at: Vector2i) -> Array[Image]:
	var images: Array[Image] = []
	if not _where.has(at):
		return images
	var where: PackedInt64Array = _where[at]
	_lock.lock()
	_handle.seek(where[0])
	var packed: PackedByteArray = _handle.get_buffer(where[1])
	_lock.unlock()
	var size: int = side * side * 4
	var raw: PackedByteArray = packed.decompress(size * pictures, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != size * pictures:
		push_warning("GroundFieldFile: tile %s does not inflate to %d bytes" % [at, size * pictures])
		return images
	for index: int in range(pictures):
		images.append(Image.create_from_data(side, side, false, PIXELS, raw.slice(index * size, (index + 1) * size)))
	return images

func point(at: Vector2i) -> PackedByteArray:
	var key := Vector2i(floori(float(at.x) / side), floori(float(at.y) / side))
	_held_lock.lock()
	if not _held.has(key):
		if _held.size() >= TILES_KEPT:
			_held.erase(_held.keys()[0])
		var pictures: Array = []
		for image: Image in tile(key):
			pictures.append(image.get_data())
		_held[key] = pictures
	var held: Array = _held[key]
	_held_lock.unlock()
	if held.size() != CoverCodecs.FIELD_ALL_PICTURES:
		return PackedByteArray()
	var index: int = ((at.y - key.y * side) * side + (at.x - key.x * side)) * 4
	var out := PackedByteArray()
	for picture: PackedByteArray in held:
		out.append_array(picture.slice(index, index + 4))
	return out

static func corners_of(p: Vector2) -> Array:
	var at: Vector2 = (p - Vector2(CORNER, CORNER)) / UNIT
	var n := Vector2i(floori(at.x), floori(at.y))
	var f: Vector2 = at - Vector2(n)
	var out: Array = []
	for corner: Vector2i in CORNERS:
		out.append([n + corner, (f.x if corner.x == 1 else 1.0 - f.x) * (f.y if corner.y == 1 else 1.0 - f.y)])
	return out

func pull_at(p: Vector2) -> Array:
	var pull: float = 0.0
	var kind: int = CoverCodecs.EDGE_OPEN
	var most: float = 0.0
	for one: Array in corners_of(p):
		var w: float = one[1]
		var bytes: PackedByteArray = point(one[0]) if w > 0.0 else PackedByteArray()
		if bytes.is_empty():
			continue
		var here: float = bytes[CoverCodecs.FIELD_PULL_AT] / 255.0
		pull += here * w
		if here * w > most:
			most = here * w
			kind = bytes[CoverCodecs.FIELD_PULL_AT + 1]
	return [pull, kind]
