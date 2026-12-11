class_name FarLevelsFile
extends RefCounted

const MAGIC: String = "FARL"
const VERSION: int = 3
const PART_NAME: String = "far_levels.%d.bin"
const WRITER: String = "python3 -m bake.far.far_levels RELEASE, on a machine with FAR_TILES=on"
const HEAD: int = 24
const LEVEL: int = 20
const ENTRY: int = 24
const BLOCK: int = 4
const BLOCK_BYTES: int = 16
const PIXELS: Image.Format = Image.FORMAT_DXT5

class Level:
	var texel: float
	var tile: int
	var passes: int
	var apron: int
	var mips: int

	func span() -> float:
		return texel * float(tile)

	func side() -> int:
		return tile + 2 * apron

	func pass_bytes() -> int:
		var total: int = 0
		for k: int in range(mips):
			total += FarLevelsFile.mip_bytes(side() >> k)
		return total

	func image_bytes() -> int:
		var at: int = side()
		var total: int = FarLevelsFile.mip_bytes(at)
		while at > 1:
			at >>= 1
			total += FarLevelsFile.mip_bytes(at)
		return total

static func mip_bytes(side: int) -> int:
	var blocks: int = (side + BLOCK - 1) / BLOCK
	return blocks * blocks * BLOCK_BYTES

var _levels: Array[Level] = []
var _parts: Array[FileAccess] = []
var _where: Dictionary[Vector3i, PackedInt64Array] = {}
var _lock := Mutex.new()
var decode: bool = false

static func exists(folder: String) -> bool:
	return FileAccess.file_exists(folder.path_join(PART_NAME % 0))

static func open(folder: String) -> FarLevelsFile:
	var file := FarLevelsFile.new()
	var why: String = file.read(folder)
	if not why.is_empty():
		push_error("FarLevelsFile: %s holds no far levels: %s (%s)" % [folder, why, WRITER])
		return null
	return file

func read(folder: String) -> String:
	var parts: int = 1
	var why: String = ""
	var index: int = 0
	while why.is_empty() and index < parts:
		var read_part: Array = _read_part(folder.path_join(PART_NAME % index), index)
		why = str(read_part[1])
		if index == 0 and why.is_empty():
			parts = int(read_part[0])
		index += 1
	if why.is_empty() and _levels.is_empty():
		why = "no levels"
	return why

func _read_part(path: String, index: int) -> Array:
	var handle: FileAccess = FileAccess.open(path, FileAccess.READ)
	if handle == null or handle.get_length() < HEAD:
		return [0, "%s cannot be read" % path.get_file()]
	var magic: String = handle.get_buffer(4).get_string_from_ascii()
	var version: int = handle.get_32()
	var number: int = handle.get_32()
	var parts: int = handle.get_32()
	var count_levels: int = handle.get_32()
	var count: int = handle.get_32()
	if magic != MAGIC or version != VERSION or number != index or (index == 0) != (count_levels > 0):
		return [0, "%s is not part %d of version %d" % [path.get_file(), index, VERSION]]
	if handle.get_length() < HEAD + count_levels * LEVEL + count * ENTRY:
		return [0, "%s is cut short" % path.get_file()]
	var table: PackedByteArray = handle.get_buffer(count_levels * LEVEL)
	for n: int in range(count_levels):
		var shape := Level.new()
		shape.texel = table.decode_float(n * LEVEL)
		shape.tile = table.decode_u32(n * LEVEL + 4)
		shape.passes = table.decode_u32(n * LEVEL + 8)
		shape.apron = table.decode_u32(n * LEVEL + 12)
		shape.mips = table.decode_u32(n * LEVEL + 16)
		if shape.texel <= 0.0 or shape.tile <= 0 or shape.side() % BLOCK != 0 or shape.passes <= 0 or shape.mips <= 0 or (shape.side() >> (shape.mips - 1)) <= 0:
			return [0, "%s level %d is %s %d %d %d %d" % [path.get_file(), n, shape.texel, shape.tile, shape.passes, shape.apron, shape.mips]]
		_levels.append(shape)
	var directory: PackedByteArray = handle.get_buffer(count * ENTRY)
	for n: int in range(count):
		var at: int = n * ENTRY
		var level: int = directory.decode_u32(at)
		var offset: int = directory.decode_u64(at + 12)
		var length: int = directory.decode_u32(at + 20)
		if level >= _levels.size() or offset + length > handle.get_length():
			return [0, "%s entry %d is out of bounds" % [path.get_file(), n]]
		_where[Vector3i(level, directory.decode_s32(at + 4), directory.decode_s32(at + 8))] = PackedInt64Array([_parts.size(), offset, length])
	_parts.append(handle)
	return [parts, ""]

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

func has_at(at: Vector2i, level: int) -> bool:
	return has(level, at)

func tile_at(at: Vector2i, level: int) -> Array[Image]:
	var images: Array[Image] = tile(level, at)
	if decode:
		for image: Image in images:
			image.decompress()
	return images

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
		var chain: PackedByteArray = raw.slice(index * size, (index + 1) * size)
		chain.resize(shape.image_bytes())
		images.append(Image.create_from_data(shape.side(), shape.side(), true, PIXELS, chain))
	return images
