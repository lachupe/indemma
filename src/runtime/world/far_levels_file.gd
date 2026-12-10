class_name FarLevelsFile
extends RefCounted

const MAGIC: String = "FARL"
const VERSION: int = 1
const FORMAT_NAME: String = "bc3-int"
const HEAD: int = 16
const ENTRY: int = 24
const BLOCK: int = 4
const BLOCK_BYTES: int = 16
const PIXELS: Image.Format = Image.FORMAT_DXT5

class Level:
	var texel: float
	var tile: int
	var passes: int
	var apron: int

	func span() -> float:
		return texel * float(tile)

	func side() -> int:
		return tile + 2 * apron

	func pass_bytes() -> int:
		return side() * side() * BLOCK_BYTES / (BLOCK * BLOCK)

var _levels: Array[Level] = []
var _parts: Array[FileAccess] = []
var _where: Dictionary[Vector3i, PackedInt64Array] = {}
var _lock := Mutex.new()

static func open(folder: String, spec: Dictionary) -> FarLevelsFile:
	var why: String = ""
	var file := FarLevelsFile.new()
	if TypedRead.int_of(spec, "version", -1) != VERSION or TypedRead.text(spec, "format") != FORMAT_NAME:
		why = "version %s of %s, not %d of %s" % [spec.get("version"), spec.get("format"), VERSION, FORMAT_NAME]
	else:
		why = file._read_levels(TypedRead.arr(spec, "levels"))
	if why.is_empty():
		var parts: Array = TypedRead.arr(spec, "parts")
		for index: int in range(parts.size()):
			why = file._read_part(folder.path_join(TypedRead.text(TypedRead.dict_of(parts[index]), "file")), index)
			if not why.is_empty():
				break
	if not why.is_empty():
		push_warning("FarLevelsFile: %s holds no far levels: %s" % [folder, why])
		return null
	return file

func _read_levels(rows: Array) -> String:
	if rows.is_empty():
		return "no levels"
	for each: Variant in rows:
		var row: Dictionary = TypedRead.dict_of(each)
		var level := Level.new()
		level.texel = TypedRead.num(row, "texel")
		level.tile = TypedRead.int_of(row, "tile")
		level.passes = TypedRead.int_of(row, "passes")
		level.apron = TypedRead.int_of(row, "apron", -1)
		if level.texel <= 0.0 or level.tile <= 0 or level.apron < 0 or level.side() % BLOCK != 0 or level.passes <= 0:
			return "a level %s" % row
		_levels.append(level)
	return ""

func _read_part(path: String, index: int) -> String:
	var handle: FileAccess = FileAccess.open(path, FileAccess.READ)
	if handle == null or handle.get_length() < HEAD:
		return "%s cannot be read" % path.get_file()
	var magic: String = handle.get_buffer(4).get_string_from_ascii()
	var version: int = handle.get_32()
	var number: int = handle.get_32()
	var count: int = handle.get_32()
	if magic != MAGIC or version != VERSION or number != index:
		return "%s is not part %d of version %d" % [path.get_file(), index, VERSION]
	if handle.get_length() < HEAD + count * ENTRY:
		return "%s is cut short" % path.get_file()
	var directory: PackedByteArray = handle.get_buffer(count * ENTRY)
	for n: int in range(count):
		var at: int = n * ENTRY
		var level: int = directory.decode_u32(at)
		var offset: int = directory.decode_u64(at + 12)
		var length: int = directory.decode_u32(at + 20)
		if level >= _levels.size() or offset + length > handle.get_length():
			return "%s entry %d is out of bounds" % [path.get_file(), n]
		_where[Vector3i(level, directory.decode_s32(at + 4), directory.decode_s32(at + 8))] = PackedInt64Array([_parts.size(), offset, length])
	_parts.append(handle)
	return ""

func levels() -> Array[Level]:
	return _levels

func tile_of(level: int, world: Vector2) -> Vector2i:
	var span: float = _levels[level].span()
	return Vector2i(floori(world.x / span), floori(world.y / span))

func tiles_of(level: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for key: Vector3i in _where:
		if key.x == level:
			found.append(Vector2i(key.y, key.z))
	return found

func has(level: int, at: Vector2i) -> bool:
	return _where.has(Vector3i(level, at.x, at.y))

func tile(level: int, at: Vector2i) -> Array[Image]:
	var images: Array[Image] = []
	var key := Vector3i(level, at.x, at.y)
	if not _where.has(key):
		return images
	var where: PackedInt64Array = _where[key]
	_lock.lock()
	var handle: FileAccess = _parts[where[0]]
	handle.seek(where[1])
	var packed: PackedByteArray = handle.get_buffer(where[2])
	_lock.unlock()
	var shape: Level = _levels[level]
	var size: int = shape.pass_bytes()
	var raw: PackedByteArray = packed.decompress(size * shape.passes, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != size * shape.passes:
		push_warning("FarLevelsFile: tile %s of level %d does not inflate to %d bytes" % [at, level, size * shape.passes])
		return images
	for index: int in range(shape.passes):
		images.append(Image.create_from_data(shape.side(), shape.side(), false, PIXELS, raw.slice(index * size, (index + 1) * size)))
	return images
