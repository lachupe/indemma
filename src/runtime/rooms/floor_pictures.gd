class_name FloorPictures
extends RefCounted
const LapSpy_floor_pictures = preload("res://tools/lap_spy.gd")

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
	LapSpy_floor_pictures.lap("floor_pictures:30")
	var named: String = MapBake.in_map(catalogue, BakeFolder.FLOOR_PICTURES) if catalogue != null else ""
	LapSpy_floor_pictures.lap("floor_pictures:31")
	return FloorPictures.new(named)

func _init(named: String = "") -> void:
	LapSpy_floor_pictures.lap("floor_pictures:34")
	path = named

func read(digest: String) -> FloorPictureData:
	LapSpy_floor_pictures.lap("floor_pictures:37")
	_lock.lock()
	LapSpy_floor_pictures.lap("floor_pictures:38")
	if Threads.main():
		LapSpy_floor_pictures.lap("floor_pictures:39")
		main_refusals += 1
		LapSpy_floor_pictures.lap("floor_pictures:40")
		_lock.unlock()
		LapSpy_floor_pictures.lap("floor_pictures:41")
		return null
	LapSpy_floor_pictures.lap("floor_pictures:42")
	if not _loaded:
		LapSpy_floor_pictures.lap("floor_pictures:43")
		_open()
	LapSpy_floor_pictures.lap("floor_pictures:44")
	var row: int = _find(digest) if not broken else -1
	LapSpy_floor_pictures.lap("floor_pictures:45")
	var fields := PackedByteArray()
	LapSpy_floor_pictures.lap("floor_pictures:46")
	var blob := PackedByteArray()
	LapSpy_floor_pictures.lap("floor_pictures:47")
	var unreadable: String = ""
	LapSpy_floor_pictures.lap("floor_pictures:48")
	if row >= 0:
		LapSpy_floor_pictures.lap("floor_pictures:49")
		fields = _table.slice(row * _row_size, (row + 1) * _row_size)
		LapSpy_floor_pictures.lap("floor_pictures:50")
		var at: int = fields.decode_u32(_field("offset"))
		LapSpy_floor_pictures.lap("floor_pictures:51")
		var length: int = fields.decode_u32(_field("length"))
		LapSpy_floor_pictures.lap("floor_pictures:52")
		if fields.decode_u16(_field("flags")) != 0:
			LapSpy_floor_pictures.lap("floor_pictures:53")
			if length == 0 or at + length > _size or at < _header_end():
				LapSpy_floor_pictures.lap("floor_pictures:54")
				unreadable = "a picture past the end of the file"
			else:
				LapSpy_floor_pictures.lap("floor_pictures:56")
				_handle.seek(at)
				LapSpy_floor_pictures.lap("floor_pictures:57")
				blob = _handle.get_buffer(length)
				LapSpy_floor_pictures.lap("floor_pictures:58")
				if blob.size() != length:
					LapSpy_floor_pictures.lap("floor_pictures:59")
					unreadable = "a picture the file cannot give"
		LapSpy_floor_pictures.lap("floor_pictures:60")
		if not unreadable.is_empty():
			LapSpy_floor_pictures.lap("floor_pictures:61")
			_say_bad(digest, unreadable)
	LapSpy_floor_pictures.lap("floor_pictures:62")
	_lock.unlock()
	LapSpy_floor_pictures.lap("floor_pictures:63")
	if row < 0 or not unreadable.is_empty():
		LapSpy_floor_pictures.lap("floor_pictures:64")
		return null
	LapSpy_floor_pictures.lap("floor_pictures:65")
	return _unpack(digest, fields, blob)

func _header_end() -> int:
	LapSpy_floor_pictures.lap("floor_pictures:68")
	return int(_layout["header_size"]) + count * _row_size

func _field(name: String) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:71")
	return int((_layout["row"] as Dictionary)[name])

func _slot_field(name: String) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:74")
	return int((_layout["slot"] as Dictionary)[name])

func _warn(why: String) -> void:
	LapSpy_floor_pictures.lap("floor_pictures:77")
	if warnings == 0:
		LapSpy_floor_pictures.lap("floor_pictures:78")
		push_warning("FloorPictures: %s: %s; every floor is plain" % [path, why])
	LapSpy_floor_pictures.lap("floor_pictures:79")
	warnings += 1
	LapSpy_floor_pictures.lap("floor_pictures:80")
	broken = true

func _say_bad(digest: String, why: String) -> void:
	LapSpy_floor_pictures.lap("floor_pictures:83")
	if _said.has(digest):
		LapSpy_floor_pictures.lap("floor_pictures:84")
		return
	LapSpy_floor_pictures.lap("floor_pictures:85")
	_said[digest] = true
	LapSpy_floor_pictures.lap("floor_pictures:86")
	push_warning("FloorPictures: %s: %s; the floor %s is plain" % [path, why, digest.substr(0, 8)])
	LapSpy_floor_pictures.lap("floor_pictures:87")
	warnings += 1
	LapSpy_floor_pictures.lap("floor_pictures:88")
	unreadable_pictures += 1

func _open() -> void:
	LapSpy_floor_pictures.lap("floor_pictures:91")
	_loaded = true
	LapSpy_floor_pictures.lap("floor_pictures:92")
	opens += 1
	LapSpy_floor_pictures.lap("floor_pictures:93")
	var parsed: Variant = JsonFile.read(LAYOUT)
	LapSpy_floor_pictures.lap("floor_pictures:94")
	if not parsed is Dictionary:
		LapSpy_floor_pictures.lap("floor_pictures:95")
		_warn("the layout %s is missing" % LAYOUT)
		LapSpy_floor_pictures.lap("floor_pictures:96")
		return
	LapSpy_floor_pictures.lap("floor_pictures:97")
	_layout = parsed
	LapSpy_floor_pictures.lap("floor_pictures:98")
	_row_size = TypedRead.int_of(_layout, "row_size")
	LapSpy_floor_pictures.lap("floor_pictures:99")
	_digest_bytes = TypedRead.int_of(_layout, "digest_bytes")
	LapSpy_floor_pictures.lap("floor_pictures:100")
	_channels = TypedRead.int_of(_layout, "channels")
	LapSpy_floor_pictures.lap("floor_pictures:101")
	_least_side = TypedRead.int_of(_layout, "mip_least_side")
	LapSpy_floor_pictures.lap("floor_pictures:102")
	_slot_count = TypedRead.int_of(_layout, "slot_count")
	LapSpy_floor_pictures.lap("floor_pictures:103")
	_slot_size = TypedRead.int_of(_layout, "slot_size")
	LapSpy_floor_pictures.lap("floor_pictures:104")
	if path.is_empty() or not FileAccess.file_exists(path):
		LapSpy_floor_pictures.lap("floor_pictures:105")
		_warn("there is no such file")
		LapSpy_floor_pictures.lap("floor_pictures:106")
		return
	LapSpy_floor_pictures.lap("floor_pictures:107")
	_handle = FileAccess.open(path, FileAccess.READ)
	LapSpy_floor_pictures.lap("floor_pictures:108")
	if _handle == null:
		LapSpy_floor_pictures.lap("floor_pictures:109")
		_warn("it cannot be opened")
		LapSpy_floor_pictures.lap("floor_pictures:110")
		return
	LapSpy_floor_pictures.lap("floor_pictures:111")
	_size = _handle.get_length()
	LapSpy_floor_pictures.lap("floor_pictures:112")
	var head_size: int = TypedRead.int_of(_layout, "header_size")
	LapSpy_floor_pictures.lap("floor_pictures:113")
	if _size < head_size:
		LapSpy_floor_pictures.lap("floor_pictures:114")
		_warn("it is shorter than its header")
		LapSpy_floor_pictures.lap("floor_pictures:115")
		return
	LapSpy_floor_pictures.lap("floor_pictures:116")
	var head: PackedByteArray = _handle.get_buffer(head_size)
	LapSpy_floor_pictures.lap("floor_pictures:117")
	if head.slice(0, 4).get_string_from_ascii() != TypedRead.text(_layout, "magic") or head.decode_u32(4) != TypedRead.int_of(_layout, "version"):
		LapSpy_floor_pictures.lap("floor_pictures:118")
		_warn("it is not a floor picture file of this version")
		LapSpy_floor_pictures.lap("floor_pictures:119")
		return
	LapSpy_floor_pictures.lap("floor_pictures:120")
	count = head.decode_u32(8)
	LapSpy_floor_pictures.lap("floor_pictures:121")
	if head_size + count * _row_size > _size:
		LapSpy_floor_pictures.lap("floor_pictures:122")
		count = 0
		LapSpy_floor_pictures.lap("floor_pictures:123")
		_warn("its table is longer than the file")
		LapSpy_floor_pictures.lap("floor_pictures:124")
		return
	LapSpy_floor_pictures.lap("floor_pictures:125")
	_table = _handle.get_buffer(count * _row_size)

func _key_of(digest: String) -> PackedByteArray:
	LapSpy_floor_pictures.lap("floor_pictures:128")
	var named: String = digest.substr(0, _digest_bytes * 2)
	LapSpy_floor_pictures.lap("floor_pictures:129")
	return named.hex_decode() if named.length() == _digest_bytes * 2 and named.is_valid_hex_number() else PackedByteArray()

func _find(digest: String) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:132")
	var key: PackedByteArray = _key_of(digest)
	LapSpy_floor_pictures.lap("floor_pictures:133")
	if key.is_empty():
		LapSpy_floor_pictures.lap("floor_pictures:134")
		return -1
	LapSpy_floor_pictures.lap("floor_pictures:135")
	var low: int = 0
	LapSpy_floor_pictures.lap("floor_pictures:136")
	var high: int = count - 1
	LapSpy_floor_pictures.lap("floor_pictures:137")
	while low <= high:
		LapSpy_floor_pictures.lap("floor_pictures:138")
		var middle: int = (low + high) >> 1
		LapSpy_floor_pictures.lap("floor_pictures:139")
		var order: int = _compare(middle, key)
		LapSpy_floor_pictures.lap("floor_pictures:140")
		if order == 0:
			LapSpy_floor_pictures.lap("floor_pictures:141")
			return middle
		LapSpy_floor_pictures.lap("floor_pictures:142")
		if order < 0:
			LapSpy_floor_pictures.lap("floor_pictures:143")
			low = middle + 1
		else:
			LapSpy_floor_pictures.lap("floor_pictures:145")
			high = middle - 1
	LapSpy_floor_pictures.lap("floor_pictures:146")
	return -1

func _compare(row: int, key: PackedByteArray) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:149")
	var base: int = row * _row_size
	LapSpy_floor_pictures.lap("floor_pictures:150")
	for at: int in _digest_bytes:
		LapSpy_floor_pictures.lap("floor_pictures:151")
		var have: int = _table[base + at]
		LapSpy_floor_pictures.lap("floor_pictures:152")
		if have != key[at]:
			LapSpy_floor_pictures.lap("floor_pictures:153")
			return -1 if have < key[at] else 1
	LapSpy_floor_pictures.lap("floor_pictures:154")
	return 0

static func level_sizes(width: int, height: int, mips: int) -> Array[Vector2i]:
	LapSpy_floor_pictures.lap("floor_pictures:157")
	var sizes: Array[Vector2i] = []
	LapSpy_floor_pictures.lap("floor_pictures:158")
	for level: int in mips:
		LapSpy_floor_pictures.lap("floor_pictures:159")
		sizes.append(Vector2i(maxi(1, width >> level), maxi(1, height >> level)))
	LapSpy_floor_pictures.lap("floor_pictures:160")
	return sizes

static func mips_for(width: int, height: int, least_side: int) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:163")
	var short: int = mini(width, height)
	LapSpy_floor_pictures.lap("floor_pictures:164")
	var mips: int = 1
	LapSpy_floor_pictures.lap("floor_pictures:165")
	while short >> mips >= least_side:
		LapSpy_floor_pictures.lap("floor_pictures:166")
		mips += 1
	LapSpy_floor_pictures.lap("floor_pictures:167")
	return mips

static func full_chain(width: int, height: int) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:170")
	var levels: int = 1
	LapSpy_floor_pictures.lap("floor_pictures:171")
	while maxi(width, height) >> levels >= 1:
		LapSpy_floor_pictures.lap("floor_pictures:172")
		levels += 1
	LapSpy_floor_pictures.lap("floor_pictures:173")
	return levels

static func chain_bytes(sizes: Array[Vector2i], channels: int) -> int:
	LapSpy_floor_pictures.lap("floor_pictures:176")
	var total: int = 0
	LapSpy_floor_pictures.lap("floor_pictures:177")
	for size: Vector2i in sizes:
		LapSpy_floor_pictures.lap("floor_pictures:178")
		total += size.x * size.y * channels
	LapSpy_floor_pictures.lap("floor_pictures:179")
	return total

func _unpack(digest: String, fields: PackedByteArray, blob: PackedByteArray) -> FloorPictureData:
	LapSpy_floor_pictures.lap("floor_pictures:182")
	var made := FloorPictureData.new()
	LapSpy_floor_pictures.lap("floor_pictures:183")
	made.digest = digest
	LapSpy_floor_pictures.lap("floor_pictures:184")
	made.flags = fields.decode_u16(_field("flags"))
	LapSpy_floor_pictures.lap("floor_pictures:185")
	made.width = fields.decode_u16(_field("width"))
	LapSpy_floor_pictures.lap("floor_pictures:186")
	made.height = fields.decode_u16(_field("height"))
	LapSpy_floor_pictures.lap("floor_pictures:187")
	made.mips = fields.decode_u8(_field("mips"))
	LapSpy_floor_pictures.lap("floor_pictures:188")
	var first: int = _field("slots")
	LapSpy_floor_pictures.lap("floor_pictures:189")
	for slot: int in _slot_count:
		LapSpy_floor_pictures.lap("floor_pictures:190")
		var base: int = first + slot * _slot_size
		LapSpy_floor_pictures.lap("floor_pictures:191")
		made.kinds.append(fields.decode_s16(base + _slot_field("kind")))
		LapSpy_floor_pictures.lap("floor_pictures:192")
		var colour: int = base + _slot_field("colour")
		LapSpy_floor_pictures.lap("floor_pictures:193")
		made.colours.append(Color8(fields[colour], fields[colour + 1], fields[colour + 2]))
	LapSpy_floor_pictures.lap("floor_pictures:194")
	if made.flags == 0:
		LapSpy_floor_pictures.lap("floor_pictures:195")
		return made
	LapSpy_floor_pictures.lap("floor_pictures:196")
	var sizes: Array[Vector2i] = level_sizes(made.width, made.height, made.mips)
	LapSpy_floor_pictures.lap("floor_pictures:197")
	var each: int = chain_bytes(sizes, _channels)
	LapSpy_floor_pictures.lap("floor_pictures:198")
	var wanted: int = 0
	LapSpy_floor_pictures.lap("floor_pictures:199")
	for flag: int in [FLAG_WHERE, FLAG_SHADE]:
		LapSpy_floor_pictures.lap("floor_pictures:200")
		if made.flags & flag != 0:
			LapSpy_floor_pictures.lap("floor_pictures:201")
			wanted += each
	LapSpy_floor_pictures.lap("floor_pictures:202")
	if blob.is_empty() or made.width <= 0 or made.height <= 0 or made.mips <= 0 or made.mips > full_chain(made.width, made.height):
		LapSpy_floor_pictures.lap("floor_pictures:203")
		_fault(digest, "a picture row that cannot be read")
		LapSpy_floor_pictures.lap("floor_pictures:204")
		return null
	LapSpy_floor_pictures.lap("floor_pictures:205")
	var raw: PackedByteArray = blob.decompress(wanted, FileAccess.COMPRESSION_ZSTD)
	LapSpy_floor_pictures.lap("floor_pictures:206")
	if raw.size() != wanted:
		LapSpy_floor_pictures.lap("floor_pictures:207")
		_fault(digest, "a picture that does not unpack to the size its row gives")
		LapSpy_floor_pictures.lap("floor_pictures:208")
		return null
	LapSpy_floor_pictures.lap("floor_pictures:209")
	var at: int = 0
	LapSpy_floor_pictures.lap("floor_pictures:210")
	if made.flags & FLAG_WHERE != 0:
		LapSpy_floor_pictures.lap("floor_pictures:211")
		made.where = _image_of(raw.slice(at, at + each), made.width, made.height, sizes)
		LapSpy_floor_pictures.lap("floor_pictures:212")
		at += each
	LapSpy_floor_pictures.lap("floor_pictures:213")
	if made.flags & FLAG_SHADE != 0:
		LapSpy_floor_pictures.lap("floor_pictures:214")
		made.shade = _image_of(raw.slice(at, at + each), made.width, made.height, sizes)
	LapSpy_floor_pictures.lap("floor_pictures:215")
	return made

func _fault(digest: String, why: String) -> void:
	LapSpy_floor_pictures.lap("floor_pictures:218")
	_lock.lock()
	LapSpy_floor_pictures.lap("floor_pictures:219")
	_say_bad(digest, why)
	LapSpy_floor_pictures.lap("floor_pictures:220")
	_lock.unlock()

func _image_of(data: PackedByteArray, width: int, height: int, sizes: Array[Vector2i]) -> Image:
	LapSpy_floor_pictures.lap("floor_pictures:223")
	var last: Vector2i = sizes[sizes.size() - 1]
	LapSpy_floor_pictures.lap("floor_pictures:224")
	var last_bytes: int = last.x * last.y * _channels
	LapSpy_floor_pictures.lap("floor_pictures:225")
	var smallest: Image = Image.create_from_data(last.x, last.y, false, Image.FORMAT_RGBA8, data.slice(data.size() - last_bytes))
	LapSpy_floor_pictures.lap("floor_pictures:226")
	if last.x > 1 or last.y > 1:
		LapSpy_floor_pictures.lap("floor_pictures:227")
		smallest.generate_mipmaps()
		LapSpy_floor_pictures.lap("floor_pictures:228")
		data.append_array(smallest.get_data().slice(smallest.get_mipmap_offset(1)))
	LapSpy_floor_pictures.lap("floor_pictures:229")
	return Image.create_from_data(width, height, true, Image.FORMAT_RGBA8, data)
