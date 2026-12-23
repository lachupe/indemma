class_name FloorPictures
extends RefCounted

const LAYOUT: String = "res://data/floor_pictures_layout.json"
const FLAG_WHERE: int = 1
const FLAG_SHADE: int = 2

var path: String = ""
var broken: bool = false
var count: int = 0
var warnings: int = 0
var main_refusals: int = 0
var opens: int = 0
var unreadable_pictures: int = 0
var _said: Dictionary[String, bool] = {}
var _lock := Mutex.new()
var _loaded: bool = false
var _handle: FileAccess = null
var _size: int = 0
var _table := PackedByteArray()
var _layout: Dictionary = {}
var _row_size: int = 0
var _digest_bytes: int = 0
var _channels: int = 4
var _least_side: int = 16
var _slot_count: int = 0
var _slot_size: int = 0

static func of(catalogue: Object) -> FloorPictures:
	var named: String = MapBake.in_map(catalogue, BakeFolder.FLOOR_PICTURES) if catalogue != null else ""
	return FloorPictures.new(named)

func _init(named: String = "") -> void:
	path = named

func read(digest: String) -> FloorPictureData:
	_lock.lock()
	if Threads.main():
		main_refusals += 1
		_lock.unlock()
		return null
	if not _loaded:
		_open()
	var row: int = _find(digest) if not broken else -1
	var fields := PackedByteArray()
	var blob := PackedByteArray()
	var unreadable: String = ""
	if row >= 0:
		fields = _table.slice(row * _row_size, (row + 1) * _row_size)
		var at: int = fields.decode_u32(_field("offset"))
		var length: int = fields.decode_u32(_field("length"))
		if fields.decode_u16(_field("flags")) != 0:
			if length == 0 or at + length > _size or at < _header_end():
				unreadable = "a picture past the end of the file"
			else:
				_handle.seek(at)
				blob = _handle.get_buffer(length)
				if blob.size() != length:
					unreadable = "a picture the file cannot give"
		if not unreadable.is_empty():
			_say_bad(digest, unreadable)
	_lock.unlock()
	if row < 0 or not unreadable.is_empty():
		return null
	return _unpack(digest, fields, blob)

func has_rows() -> bool:
	_lock.lock()
	if not _loaded:
		_open()
	var held: bool = not broken and count > 0
	_lock.unlock()
	return held

func _header_end() -> int:
	return int(_layout["header_size"]) + count * _row_size

func _field(name: String) -> int:
	return int((_layout["row"] as Dictionary)[name])

func _slot_field(name: String) -> int:
	return int((_layout["slot"] as Dictionary)[name])

func _warn(why: String) -> void:
	if warnings == 0:
		push_warning("FloorPictures: %s: %s; every floor is plain" % [path, why])
	warnings += 1
	broken = true

func _say_bad(digest: String, why: String) -> void:
	if _said.has(digest):
		return
	_said[digest] = true
	push_warning("FloorPictures: %s: %s; the floor %s is plain" % [path, why, digest.substr(0, 8)])
	warnings += 1
	unreadable_pictures += 1

func _open() -> void:
	_loaded = true
	opens += 1
	var parsed: Variant = JsonFile.read(LAYOUT)
	if not parsed is Dictionary:
		_warn("the layout %s is missing" % LAYOUT)
		return
	_layout = parsed
	_row_size = TypedRead.int_of(_layout, "row_size")
	_digest_bytes = TypedRead.int_of(_layout, "digest_bytes")
	_channels = TypedRead.int_of(_layout, "channels")
	_least_side = TypedRead.int_of(_layout, "mip_least_side")
	_slot_count = TypedRead.int_of(_layout, "slot_count")
	_slot_size = TypedRead.int_of(_layout, "slot_size")
	if path.is_empty() or not FileAccess.file_exists(path):
		_warn("there is no such file")
		return
	_handle = FileAccess.open(path, FileAccess.READ)
	if _handle == null:
		_warn("it cannot be opened")
		return
	_size = _handle.get_length()
	var head_size: int = TypedRead.int_of(_layout, "header_size")
	if _size < head_size:
		_warn("it is shorter than its header")
		return
	var head: PackedByteArray = _handle.get_buffer(head_size)
	if head.slice(0, 4).get_string_from_ascii() != TypedRead.text(_layout, "magic") or head.decode_u32(4) != TypedRead.int_of(_layout, "version"):
		_warn("it is not a floor picture file of this version")
		return
	count = head.decode_u32(8)
	if head_size + count * _row_size > _size:
		count = 0
		_warn("its table is longer than the file")
		return
	_table = _handle.get_buffer(count * _row_size)

func _key_of(digest: String) -> PackedByteArray:
	var named: String = digest.substr(0, _digest_bytes * 2)
	return named.hex_decode() if named.length() == _digest_bytes * 2 and named.is_valid_hex_number() else PackedByteArray()

func _find(digest: String) -> int:
	var key: PackedByteArray = _key_of(digest)
	if key.is_empty():
		return -1
	var low: int = 0
	var high: int = count - 1
	while low <= high:
		var middle: int = (low + high) >> 1
		var order: int = _compare(middle, key)
		if order == 0:
			return middle
		if order < 0:
			low = middle + 1
		else:
			high = middle - 1
	return -1

func _compare(row: int, key: PackedByteArray) -> int:
	var base: int = row * _row_size
	for at: int in _digest_bytes:
		var have: int = _table[base + at]
		if have != key[at]:
			return -1 if have < key[at] else 1
	return 0

static func level_sizes(width: int, height: int, mips: int) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = []
	for level: int in mips:
		sizes.append(Vector2i(maxi(1, width >> level), maxi(1, height >> level)))
	return sizes

static func mips_for(width: int, height: int, least_side: int) -> int:
	var short: int = mini(width, height)
	var mips: int = 1
	while short >> mips >= least_side:
		mips += 1
	return mips

static func full_chain(width: int, height: int) -> int:
	var levels: int = 1
	while maxi(width, height) >> levels >= 1:
		levels += 1
	return levels

static func chain_bytes(sizes: Array[Vector2i], channels: int) -> int:
	var total: int = 0
	for size: Vector2i in sizes:
		total += size.x * size.y * channels
	return total

func _unpack(digest: String, fields: PackedByteArray, blob: PackedByteArray) -> FloorPictureData:
	var made := FloorPictureData.new()
	made.digest = digest
	made.flags = fields.decode_u16(_field("flags"))
	made.width = fields.decode_u16(_field("width"))
	made.height = fields.decode_u16(_field("height"))
	made.mips = fields.decode_u8(_field("mips"))
	var first: int = _field("slots")
	for slot: int in _slot_count:
		var base: int = first + slot * _slot_size
		made.kinds.append(fields.decode_s16(base + _slot_field("kind")))
		var colour: int = base + _slot_field("colour")
		made.colours.append(Color8(fields[colour], fields[colour + 1], fields[colour + 2]))
	if made.flags == 0:
		return made
	var sizes: Array[Vector2i] = level_sizes(made.width, made.height, made.mips)
	var each: int = chain_bytes(sizes, _channels)
	var wanted: int = 0
	for flag: int in [FLAG_WHERE, FLAG_SHADE]:
		if made.flags & flag != 0:
			wanted += each
	if blob.is_empty() or made.width <= 0 or made.height <= 0 or made.mips <= 0 or made.mips > full_chain(made.width, made.height):
		_fault(digest, "a picture row that cannot be read")
		return null
	var raw: PackedByteArray = blob.decompress(wanted, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != wanted:
		_fault(digest, "a picture that does not unpack to the size its row gives")
		return null
	var at: int = 0
	if made.flags & FLAG_WHERE != 0:
		made.where = _image_of(raw.slice(at, at + each), made.width, made.height, sizes)
		at += each
	if made.flags & FLAG_SHADE != 0:
		made.shade = _image_of(raw.slice(at, at + each), made.width, made.height, sizes)
	return made

func _fault(digest: String, why: String) -> void:
	_lock.lock()
	_say_bad(digest, why)
	_lock.unlock()

func _image_of(data: PackedByteArray, width: int, height: int, sizes: Array[Vector2i]) -> Image:
	var last: Vector2i = sizes[sizes.size() - 1]
	var last_bytes: int = last.x * last.y * _channels
	var smallest: Image = Image.create_from_data(last.x, last.y, false, Image.FORMAT_RGBA8, data.slice(data.size() - last_bytes))
	if last.x > 1 or last.y > 1:
		smallest.generate_mipmaps()
		data.append_array(smallest.get_data().slice(smallest.get_mipmap_offset(1)))
	return Image.create_from_data(width, height, true, Image.FORMAT_RGBA8, data)
