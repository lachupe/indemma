class_name GroundFieldFile
extends RefCounted

const MAGIC: String = "GFLD"
const VERSION: int = 2
const HEAD: int = 20
const ENTRY: int = 20
const PIXELS: Image.Format = Image.FORMAT_RGBA8

var side: int = 0
var pictures: int = 0
var _handle: FileAccess
var _where: Dictionary[Vector2i, PackedInt64Array] = {}
var _lock := Mutex.new()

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
	return tile(at).slice(0, CoverCodecs.FIELD_PICTURES)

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
