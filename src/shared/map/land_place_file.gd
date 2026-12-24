class_name LandPlaceFile
extends RefCounted

const NAME: String = "land_place.bin"
const WRITER: String = "python3 -m bake.far.land_place WORLD"
const MAGIC: String = "LPLC"
const VERSION: int = 1
const HEAD: int = 64
const TILE_ROW: int = 40
const PATCH_ROW: int = 24
const TILE_UNITS: int = 256
const SIDE: int = 264
const APRON: int = 4
const POINTS: int = 132
const LARGEST: int = 95000000
const KIND_PAIR: int = 1
const KIND_MINIATURE: int = 2
const PALETTE_BYTES: int = 12
const LAYER_BYTES: int = SIDE * SIDE * 4
const SIGHT_UNUSED: int = 255

class Patch:
	extends RefCounted
	var kind: int = 0
	var subject: int = 0
	var rect: Rect2i = Rect2i()
	var offset: int = 0
	var length: int = 0
	var raw: int = 0

class Exit:
	extends RefCounted
	var from: String = ""
	var direction: String = ""
	var secret: bool = false

class Pair:
	extends RefCounted
	var a: String = ""
	var b: String = ""
	var exits: Array[Exit] = []

class Miniature:
	extends RefCounted
	var space: StringName = &""
	var rect: Rect2 = Rect2()
	var terrain: String = ""

class TileRow:
	extends RefCounted
	var offset: int = 0
	var length: int = 0
	var first: int = 0
	var count: int = 0
	var palette: PackedByteArray = PackedByteArray()
	var crc: int = 0

static var _crc_table: PackedInt64Array = _make_crc_table()

var side: int = SIDE
var apron: int = APRON
var shares: int = 0
var layers: int = 0
var tone_texel: int = 2
var pairs: Array[Pair] = []
var miniatures: Array[Miniature] = []
var _path: String = ""
var _tiles: Dictionary[Vector2i, TileRow] = {}
var _patches: Array[Patch] = []

static func _make_crc_table() -> PackedInt64Array:
	var table := PackedInt64Array()
	table.resize(256)
	for n: int in range(256):
		var c: int = n
		for k: int in range(8):
			c = (0xEDB88320 ^ (c >> 1)) if (c & 1) == 1 else (c >> 1)
		table[n] = c
	return table

static func crc32(data: PackedByteArray) -> int:
	var table: PackedInt64Array = _crc_table
	var crc: int = 0xFFFFFFFF
	for byte: int in data:
		crc = table[(crc ^ byte) & 0xFF] ^ (crc >> 8)
	return crc ^ 0xFFFFFFFF

static func exists(folder: String) -> bool:
	return FileAccess.file_exists(folder.path_join(NAME))

static func open(folder: String) -> LandPlaceFile:
	var file := LandPlaceFile.new()
	var why: String = file.read(folder.path_join(NAME))
	if not why.is_empty():
		push_error("LandPlaceFile: %s holds no place pictures: %s (%s)" % [folder, why, WRITER])
		return null
	return file

func read(path: String) -> String:
	_path = path
	var handle: FileAccess = FileAccess.open(path, FileAccess.READ)
	if handle == null:
		return "%s cannot be read" % path.get_file()
	var length: int = handle.get_length()
	if length < HEAD or length >= LARGEST:
		return "%s is %d bytes, not %d to %d" % [path.get_file(), length, HEAD, LARGEST]
	var head: PackedByteArray = handle.get_buffer(HEAD)
	if head.slice(0, 4).get_string_from_ascii() != MAGIC or head.decode_u32(4) != VERSION:
		return "%s is not version %d of %s" % [path.get_file(), VERSION, MAGIC]
	if head.decode_u32(8) != TILE_UNITS or head.decode_u16(12) != SIDE or head.decode_u16(14) != APRON:
		return "its tile, side or apron differ from %d, %d, %d" % [TILE_UNITS, SIDE, APRON]
	shares = head[16]
	tone_texel = head[17]
	layers = head[18]
	if shares < 2 or shares > 3 or (tone_texel != 1 and tone_texel != 2) or layers != shares + 2 + (1 if tone_texel == 1 else 0):
		return "its share layers %d, tone texel %d and layers %d do not agree" % [shares, tone_texel, layers]
	if head[19] != 0 or not head.slice(40, HEAD).count(0) == HEAD - 40:
		return "its reserved bytes are not zero"
	var tiles: int = head.decode_u32(20)
	var patches: int = head.decode_u32(24)
	var words_at: int = head.decode_u32(28)
	var words_length: int = head.decode_u32(32)
	var words_raw: int = head.decode_u32(36)
	var rows_end: int = HEAD + tiles * TILE_ROW + patches * PATCH_ROW
	if rows_end > length or words_at + words_length > length:
		return "its rows or words lie beyond the end of the file"
	var rows: PackedByteArray = handle.get_buffer(tiles * TILE_ROW + patches * PATCH_ROW)
	if rows.size() != tiles * TILE_ROW + patches * PATCH_ROW:
		return "its rows are cut short"
	var why: String = _read_tiles(rows, tiles, patches, length)
	if not why.is_empty():
		return why
	handle.seek(words_at)
	var words: PackedByteArray = handle.get_buffer(words_length).decompress(words_raw, FileAccess.COMPRESSION_ZSTD)
	if words.size() != words_raw:
		return "its words do not inflate to %d bytes" % words_raw
	why = _read_words(words)
	if not why.is_empty():
		return why
	return _check_patches()

func _read_tiles(rows: PackedByteArray, tiles: int, patches: int, length: int) -> String:
	var layer_total: int = layers * LAYER_BYTES
	for n: int in range(tiles):
		var at: int = n * TILE_ROW
		var row := TileRow.new()
		var key := Vector2i(rows.decode_s32(at), rows.decode_s32(at + 4))
		row.offset = rows.decode_u32(at + 8)
		row.length = rows.decode_u32(at + 12)
		row.first = rows.decode_u32(at + 16)
		row.count = rows.decode_u16(at + 20)
		row.palette = rows.slice(at + 24, at + 24 + PALETTE_BYTES)
		row.crc = rows.decode_u32(at + 36)
		if row.offset + row.length > length or row.first + row.count > patches or _tiles.has(key):
			return "tile row %d is out of bounds or repeated" % n
		if layer_total <= 0:
			return "no layers"
		_tiles[key] = row
	var base: int = tiles * TILE_ROW
	for n: int in range(patches):
		var at: int = base + n * PATCH_ROW
		var patch := Patch.new()
		patch.kind = rows[at]
		patch.subject = rows.decode_u16(at + 2)
		patch.rect = Rect2i(rows.decode_u16(at + 4), rows.decode_u16(at + 6), rows.decode_u16(at + 8), rows.decode_u16(at + 10))
		patch.offset = rows.decode_u32(at + 12)
		patch.length = rows.decode_u32(at + 16)
		patch.raw = rows.decode_u32(at + 20)
		if patch.offset + patch.length > length:
			return "patch row %d lies beyond the end of the file" % n
		_patches.append(patch)
	return ""

func _read_words(words: PackedByteArray) -> String:
	var parsed: Variant = JSON.parse_string(words.get_string_from_utf8())
	if not parsed is Dictionary:
		return "its words are not JSON"
	var doc: Dictionary = parsed
	for raw: Variant in TypedRead.arr(doc, "pairs"):
		var said: Dictionary = TypedRead.dict_of(raw)
		var pair := Pair.new()
		pair.a = TypedRead.text(said, "a")
		pair.b = TypedRead.text(said, "b")
		for each: Variant in TypedRead.arr(said, "exits"):
			var triple: Array = TypedRead.arr_of(each)
			if triple.size() != 3:
				return "a pair's exit is not [from, direction, secret]"
			var exit := Exit.new()
			exit.from = TypedRead.text_of(triple[0])
			exit.direction = TypedRead.text_of(triple[1])
			exit.secret = TypedRead.int_val(triple[2]) == 1
			pair.exits.append(exit)
		pairs.append(pair)
	for raw: Variant in TypedRead.arr(doc, "miniatures"):
		var said: Dictionary = TypedRead.dict_of(raw)
		var box: Array = TypedRead.arr(said, "rect")
		if box.size() != 4:
			return "a miniature's rect is not [west, south, wide, high]"
		var mini := Miniature.new()
		mini.space = StringName(TypedRead.text(said, "space"))
		mini.rect = Rect2(TypedRead.num_of(box[0]), TypedRead.num_of(box[1]), TypedRead.num_of(box[2]), TypedRead.num_of(box[3]))
		mini.terrain = TypedRead.text(said, "terrain")
		miniatures.append(mini)
	return ""

func _check_patches() -> String:
	for patch: Patch in _patches:
		var rect: Rect2i = patch.rect
		if rect.size.x <= 0 or rect.size.y <= 0 or rect.position.x < 0 or rect.position.y < 0 or rect.end.x > POINTS or rect.end.y > POINTS:
			return "a patch lies outside the tile's %d points" % POINTS
		var points: int = rect.size.x * rect.size.y
		if patch.kind == KIND_PAIR:
			if patch.subject >= pairs.size() or patch.raw != 9 * points:
				return "a pair patch holds a pair that is not there or the wrong size"
		elif patch.kind == KIND_MINIATURE:
			var tone: int = 4 * points if tone_texel == 2 else 16 * points
			if patch.subject >= miniatures.size() or patch.raw != points * (1 + 16 * shares + 16 + 4) + tone:
				return "a miniature patch holds a miniature that is not there or the wrong size"
		else:
			return "a patch of kind %d" % patch.kind
	return ""

func has_at(tile: Vector2i) -> bool:
	return _tiles.has(tile)

func tiles() -> Array[Vector2i]:
	return _tiles.keys()

func palette_of(tile: Vector2i) -> PackedByteArray:
	var row: TileRow = _tiles.get(tile)
	return row.palette if row != null else PackedByteArray()

func patches_of(tile: Vector2i) -> Array[Patch]:
	var found: Array[Patch] = []
	var row: TileRow = _tiles.get(tile)
	if row != null:
		found.assign(_patches.slice(row.first, row.first + row.count))
	return found

func composed(tile: Vector2i, laid: PackedInt32Array) -> Array[Image]:
	var out: Array[Image] = []
	var row: TileRow = _tiles.get(tile)
	if row == null:
		return out
	var handle: FileAccess = FileAccess.open(_path, FileAccess.READ)
	if handle == null:
		push_warning("LandPlaceFile: %s cannot be opened for tile %s" % [_path.get_file(), tile])
		return out
	handle.seek(row.offset)
	var total: int = layers * LAYER_BYTES
	var raw: PackedByteArray = handle.get_buffer(row.length).decompress(total, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != total or crc32(raw) != row.crc:
		push_warning("LandPlaceFile: tile %s does not inflate to %d bytes with its crc" % [tile, total])
		return out
	var rows: Array[Patch] = patches_of(tile)
	var order: PackedInt32Array = laid.duplicate()
	order.sort()
	var pair_rank := PackedByteArray()
	pair_rank.resize(POINTS * POINTS)
	var mini_rank := PackedByteArray()
	mini_rank.resize(POINTS * POINTS)
	var previous: int = -1
	for index: int in order:
		if index == previous or index < 0 or index >= rows.size():
			continue
		previous = index
		var patch: Patch = rows[index]
		handle.seek(patch.offset)
		var body: PackedByteArray = handle.get_buffer(patch.length).decompress(patch.raw, FileAccess.COMPRESSION_ZSTD)
		if body.size() != patch.raw:
			push_warning("LandPlaceFile: patch %d of tile %s does not inflate to %d bytes" % [index, tile, patch.raw])
			continue
		if patch.kind == KIND_PAIR:
			_lay_pair(raw, body, patch.rect, pair_rank)
		else:
			_lay_miniature(raw, body, patch.rect, mini_rank)
	for n: int in range(layers):
		out.append(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, raw.slice(n * LAYER_BYTES, (n + 1) * LAYER_BYTES)))
	return out

func _lay_pair(raw: PackedByteArray, body: PackedByteArray, rect: Rect2i, rank: PackedByteArray) -> void:
	var wide: int = rect.size.x
	var high: int = rect.size.y
	var points: int = wide * high
	var broad: int = (shares + 1) * LAYER_BYTES
	for j: int in range(high):
		for i: int in range(wide):
			var n: int = j * wide + i
			var strength: int = body[8 * points + n]
			if strength == 0:
				continue
			var px: int = rect.position.x + i
			var py: int = rect.position.y + j
			var at_a: int = broad + (py * SIDE + POINTS + px) * 4
			var at_b: int = broad + ((POINTS + py) * SIDE + px) * 4
			var wet: int = maxi(raw[at_a + 3], body[n * 4 + 3])
			if strength > rank[py * POINTS + px]:
				rank[py * POINTS + px] = strength
				for c: int in range(3):
					raw[at_a + c] = body[n * 4 + c]
				for c: int in range(4):
					raw[at_b + c] = body[4 * points + n * 4 + c]
			raw[at_a + 3] = wet

func _lay_miniature(raw: PackedByteArray, body: PackedByteArray, rect: Rect2i, rank: PackedByteArray) -> void:
	var wide: int = rect.size.x
	var high: int = rect.size.y
	var points: int = wide * high
	var wide1: int = wide * 2
	var share_bytes: int = points * 16
	var shares_at: int = points
	var facts_at: int = shares_at + shares * share_bytes
	var tone_at: int = facts_at + share_bytes
	var tone_bytes: int = points * 4 if tone_texel == 2 else share_bytes
	var marks_at: int = tone_at + tone_bytes
	var broad: int = (shares + 1) * LAYER_BYTES
	var own_tone: int = (shares + 2) * LAYER_BYTES
	for j: int in range(high):
		for i: int in range(wide):
			var n: int = j * wide + i
			var strength: int = body[n]
			var px: int = rect.position.x + i
			var py: int = rect.position.y + j
			if strength == 0 or strength <= rank[py * POINTS + px]:
				continue
			rank[py * POINTS + px] = strength
			for b: int in range(2):
				for a: int in range(2):
					var local: int = (2 * j + b) * wide1 + 2 * i + a
					var texel: int = ((2 * py + b) * SIDE + 2 * px + a) * 4
					for s: int in range(shares):
						_copy(body, shares_at + s * share_bytes + local * 4, raw, s * LAYER_BYTES + texel)
					_copy(body, facts_at + local * 4, raw, shares * LAYER_BYTES + texel)
					if tone_texel == 1:
						_copy(body, tone_at + local * 4, raw, own_tone + texel)
			if tone_texel == 2:
				_copy(body, tone_at + n * 4, raw, broad + (py * SIDE + px) * 4)
			_copy(body, marks_at + n * 4, raw, broad + ((POINTS + py) * SIDE + POINTS + px) * 4)

static func _copy(from: PackedByteArray, at: int, into: PackedByteArray, to: int) -> void:
	into[to] = from[at]
	into[to + 1] = from[at + 1]
	into[to + 2] = from[at + 2]
	into[to + 3] = from[at + 3]
