class_name LandPlaceFile
extends RefCounted

const PART_NAME: String = "land_place.%d.bin"
const MAX_PARTS: int = 16
const WRITER: String = "python3 -m bake.far.land_place WORLD"
const MAGIC: String = "LPLC"
const VERSION: int = 4
const HEAD: int = 64
const TILE_ROW: int = 64
const PATCH_ROW: int = 24
const TILE_UNITS: int = 256
const SIDE: int = 264
const APRON: int = 4
const POINTS: int = 132
const PART_LIMIT: int = 95000000
const SHARES: int = 3
const TONE_HALVES: int = 1
const LAYERS: int = 12
const PALETTE_BYTES: int = 12
const LAYER_BYTES: int = SIDE * SIDE * 4
const KIND_PAIR: int = 1
const KIND_MINIATURE: int = 2
const KIND_ROOMS: int = 3
const KIND_MOUTH: int = 4
const FRAME_AT: Array[int] = [0, 1, 2, 3, 5, 6]
const ROOMS_RAW: int = SIDE * SIDE + LandPlaceTile.WHOLE * LandPlaceTile.WHOLE * 3 + SIDE * SIDE * 3
const ROOMS_HEAD: int = 8
const SEAL: int = 4
const MINI_POINT: int = 185

class Patch:
	extends RefCounted
	var kind: int = 0
	var part: int = 0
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
	var part: int = 0
	var near: int = 0
	var far: int = 0
	var cliff: int = 0
	var first: int = 0
	var count: int = 0
	var palette: PackedByteArray = PackedByteArray()
	var spots: PackedByteArray = PackedByteArray()

var side: int = SIDE
var apron: int = APRON
var shares: int = SHARES
var layers: int = LAYERS
var codec: int = 0
var pairs: Array[Pair] = []
var miniatures: Array[Miniature] = []
var mouths: Array[String] = []
var _paths: Array[String] = []
var _lengths: PackedInt64Array = PackedInt64Array()
var _tiles: Dictionary[Vector2i, TileRow] = {}
var _patches: Array[Patch] = []

static func exists(folder: String) -> bool:
	return FileAccess.file_exists(folder.path_join(PART_NAME % 0))

static func open(folder: String) -> LandPlaceFile:
	var file := LandPlaceFile.new()
	var why: String = file.read(folder)
	if not why.is_empty():
		push_warning("LandPlaceFile: %s holds no usable place pictures: %s; the near land draws from the far levels (%s)" % [folder, why, WRITER])
		return null
	return file

func read(folder: String) -> String:
	var path: String = folder.path_join(PART_NAME % 0)
	var handle: FileAccess = FileAccess.open(path, FileAccess.READ)
	if handle == null:
		return "%s cannot be read" % path.get_file()
	var length: int = handle.get_length()
	if length < HEAD or length >= PART_LIMIT:
		return "%s is %d bytes, not %d to %d" % [path.get_file(), length, HEAD, PART_LIMIT]
	var head: PackedByteArray = handle.get_buffer(HEAD)
	var why: String = _check_head(head, path.get_file(), 0, -1)
	if not why.is_empty():
		return why
	codec = head[19]
	var parts: int = head[41]
	_paths = [path]
	_lengths = PackedInt64Array([length])
	for index: int in range(1, parts):
		var other: String = folder.path_join(PART_NAME % index)
		var part: FileAccess = FileAccess.open(other, FileAccess.READ)
		if part == null:
			return "%s is missing" % other.get_file()
		var part_length: int = part.get_length()
		if part_length < HEAD or part_length >= PART_LIMIT:
			return "%s is %d bytes, not %d to %d" % [other.get_file(), part_length, HEAD, PART_LIMIT]
		var part_head: PackedByteArray = part.get_buffer(HEAD)
		why = _check_head(part_head, other.get_file(), index, parts)
		if not why.is_empty():
			return why
		if part_head[19] != codec or part_head.slice(20, 40) != PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, HEAD, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]):
			return "%s is not a part of the same file" % other.get_file()
		_paths.append(other)
		_lengths.append(part_length)
	var tiles: int = head.decode_u32(20)
	var patches: int = head.decode_u32(24)
	var words_at: int = head.decode_u32(28)
	var words_length: int = head.decode_u32(32)
	var words_raw: int = head.decode_u32(36)
	var rows_bytes: int = tiles * TILE_ROW + patches * PATCH_ROW
	if HEAD + rows_bytes > length or words_at + words_length > length:
		return "its rows or words lie beyond the end of the file"
	var rows: PackedByteArray = handle.get_buffer(rows_bytes)
	if rows.size() != rows_bytes:
		return "its rows are cut short"
	why = _read_tiles(rows, tiles, patches)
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

static func _check_head(head: PackedByteArray, name: String, index: int, parts: int) -> String:
	if head.slice(0, 4).get_string_from_ascii() != MAGIC:
		return "%s is not a %s file" % [name, MAGIC]
	if head.decode_u32(4) != VERSION:
		return "%s is version %d, this game reads version %d" % [name, head.decode_u32(4), VERSION]
	if head.decode_u32(8) != TILE_UNITS or head.decode_u16(12) != SIDE or head.decode_u16(14) != APRON:
		return "its tile, side or apron differ from %d, %d, %d" % [TILE_UNITS, SIDE, APRON]
	if head[16] != SHARES or head[17] != TONE_HALVES or head[18] != LAYERS or head[19] > 2:
		return "its share layers, tone spacing, layers or codec differ from %d, %d, %d, 0 to 2" % [SHARES, TONE_HALVES, LAYERS]
	if head.slice(42, HEAD).count(0) != HEAD - 42:
		return "its reserved bytes are not zero"
	if head[40] != index or head[41] < 1 or head[41] > MAX_PARTS or (parts >= 0 and head[41] != parts):
		return "%s is not part %d of the file's parts" % [name, index]
	return ""

func _read_tiles(rows: PackedByteArray, tiles: int, patches: int) -> String:
	for n: int in range(tiles):
		var at: int = n * TILE_ROW
		var row := TileRow.new()
		var key := Vector2i(rows.decode_s32(at), rows.decode_s32(at + 4))
		row.offset = rows.decode_u32(at + 8)
		row.length = rows.decode_u32(at + 12)
		row.near = rows.decode_u32(at + 16)
		row.far = rows.decode_u32(at + 20)
		row.first = rows.decode_u32(at + 24)
		row.count = rows.decode_u16(at + 28)
		row.part = rows.decode_u16(at + 30)
		row.palette = rows.slice(at + 32, at + 44)
		row.spots = rows.slice(at + 44, at + 56)
		row.cliff = rows.decode_u32(at + 60)
		var pictures: int = row.near + row.far + row.cliff
		if (codec == 0) != (pictures == 0) or (codec != 0 and (row.near == 0 or row.far == 0 or row.cliff == 0)):
			return "tile row %d has tone pictures that do not fit the codec %d" % [n, codec]
		if row.part >= _paths.size() or row.offset + row.length + pictures > _lengths[row.part] or row.first + row.count > patches or _tiles.has(key):
			return "tile row %d is out of bounds or repeated" % n
		_tiles[key] = row
	var base: int = tiles * TILE_ROW
	for n: int in range(patches):
		var at: int = base + n * PATCH_ROW
		var patch := Patch.new()
		patch.kind = rows[at]
		patch.part = rows[at + 1]
		patch.subject = rows.decode_u16(at + 2)
		patch.rect = Rect2i(rows.decode_u16(at + 4), rows.decode_u16(at + 6), rows.decode_u16(at + 8), rows.decode_u16(at + 10))
		patch.offset = rows.decode_u32(at + 12)
		patch.length = rows.decode_u32(at + 16)
		patch.raw = rows.decode_u32(at + 20)
		if patch.part >= _paths.size() or patch.offset + patch.length > _lengths[patch.part]:
			return "patch row %d lies beyond the end of its part" % n
		_patches.append(patch)
	return ""

func _read_words(words: PackedByteArray) -> String:
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(words.get_string_from_utf8()) == OK else null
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
			exit.secret = TypedRead.flag_of(triple[2])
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
	for raw: Variant in TypedRead.arr(doc, "mouths"):
		mouths.append(TypedRead.text(TypedRead.dict_of(raw), "key"))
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
			if patch.subject >= miniatures.size() or patch.raw != MINI_POINT * points:
				return "a miniature patch holds a miniature that is not there or the wrong size"
		elif patch.kind == KIND_MOUTH:
			if patch.subject >= mouths.size() or patch.raw != MINI_POINT * points:
				return "a mouth patch holds a mouth that is not there or the wrong size"
		elif patch.kind == KIND_ROOMS:
			if rect != Rect2i(0, 0, POINTS, POINTS) or patch.raw != ROOMS_RAW:
				return "a patch without rooms is not the whole tile or the wrong size"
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

func spots_of(tile: Vector2i) -> PackedByteArray:
	var row: TileRow = _tiles.get(tile)
	return row.spots if row != null else PackedByteArray()

func patches_of(tile: Vector2i) -> Array[Patch]:
	var found: Array[Patch] = []
	var row: TileRow = _tiles.get(tile)
	if row != null:
		found.assign(_patches.slice(row.first, row.first + row.count))
	return found

func decode(tile: Vector2i) -> LandPlaceTile:
	var row: TileRow = _tiles.get(tile)
	if row == null:
		return null
	var handle: FileAccess = FileAccess.open(_paths[row.part], FileAccess.READ)
	if handle == null:
		push_warning("LandPlaceFile: %s cannot be opened for tile %s" % [_paths[row.part].get_file(), tile])
		return null
	handle.seek(row.offset)
	var frame: PackedByteArray = handle.get_buffer(row.length)
	var near: PackedByteArray = handle.get_buffer(row.near)
	var far: PackedByteArray = handle.get_buffer(row.far)
	var cliff: PackedByteArray = handle.get_buffer(row.cliff)
	var held: int = LAYERS if codec == 0 else FRAME_AT.size()
	var raw: PackedByteArray = frame.decompress(held * LAYER_BYTES, FileAccess.COMPRESSION_ZSTD) if codec == 0 \
			else LandPlaceTile.webp_bytes(_unsealed(frame), Vector2i(SIDE, held * SIDE), Image.FORMAT_RGBA8)
	var out: LandPlaceTile = null
	var frame_at: Array[int] = []
	if codec != 0:
		frame_at = FRAME_AT
	if raw.size() == held * LAYER_BYTES and near.size() == row.near and far.size() == row.far and cliff.size() == row.cliff:
		out = LandPlaceTile.decoded(raw, frame_at, near, far, cliff)
	if out == null:
		push_warning("LandPlaceFile: tile %s is damaged or short and stays with the far levels" % tile)
	return out

func composed(tile: Vector2i, laid: PackedInt32Array, lit: PackedByteArray) -> Array[Image]:
	var out: Array[Image] = []
	var row: TileRow = _tiles.get(tile)
	var decoded: LandPlaceTile = decode(tile)
	if row == null or decoded == null:
		return out
	var rows: Array[Patch] = patches_of(tile)
	var handle: FileAccess = FileAccess.open(_paths[row.part], FileAccess.READ)
	if handle == null:
		return out
	var shown: PackedByteArray = lit
	if shown.size() != LandPlaceRooms.LIT_SIDE * LandPlaceRooms.LIT_SIDE:
		shown = PackedByteArray()
		shown.resize(LandPlaceRooms.LIT_SIDE * LandPlaceRooms.LIT_SIDE)
	var order: PackedInt32Array = laid.duplicate()
	order.sort()
	var wanted: Array[Patch] = []
	var previous: int = -1
	for index: int in order:
		if index != previous and index >= 0 and index < rows.size() and rows[index].kind != KIND_ROOMS:
			wanted.append(rows[index])
		previous = index
	var found := PackedByteArray()
	found.resize(POINTS * POINTS)
	for patch: Patch in wanted:
		if patch.kind == KIND_MOUTH:
			var body: PackedByteArray = _body(handle, patch)
			if not body.is_empty():
				decoded.lay_miniature(body, patch.rect, found)
	for patch: Patch in rows:
		if patch.kind == KIND_ROOMS and shown.count(1) < shown.size():
			var body: PackedByteArray = _body(handle, patch)
			if not body.is_empty():
				LandPlaceRooms.lay(decoded, body, shown)
	for kind: int in [KIND_MINIATURE, KIND_PAIR]:
		var rank := PackedByteArray()
		rank.resize(POINTS * POINTS)
		for patch: Patch in wanted:
			if patch.kind != kind:
				continue
			var body: PackedByteArray = _body(handle, patch)
			if body.is_empty():
				continue
			if kind == KIND_PAIR:
				decoded.lay_pair(body, patch.rect, rank)
			else:
				decoded.lay_miniature(body, patch.rect, rank)
	return decoded.images()

func _body(handle: FileAccess, patch: Patch) -> PackedByteArray:
	handle.seek(patch.offset)
	var held: PackedByteArray = handle.get_buffer(patch.length)
	var body: PackedByteArray = _rooms_body(_unsealed(held)) if patch.kind == KIND_ROOMS else held.decompress(patch.raw, FileAccess.COMPRESSION_ZSTD)
	if body.size() != patch.raw:
		push_warning("LandPlaceFile: a patch of %s does not inflate to %d bytes and is not laid" % [_paths[patch.part].get_file(), patch.raw])
		return PackedByteArray()
	return body

static func _unsealed(data: PackedByteArray) -> PackedByteArray:
	if data.size() <= SEAL or data.decode_u32(0) > PART_LIMIT:
		return PackedByteArray()
	return data.slice(SEAL).decompress(data.decode_u32(0), FileAccess.COMPRESSION_ZSTD)

static func _rooms_body(held: PackedByteArray) -> PackedByteArray:
	if held.size() < ROOMS_HEAD:
		return PackedByteArray()
	var near_at: int = ROOMS_HEAD + held.decode_u32(0)
	var far_at: int = near_at + held.decode_u32(4)
	if far_at > held.size():
		return PackedByteArray()
	var body: PackedByteArray = held.slice(ROOMS_HEAD, near_at).decompress(SIDE * SIDE, FileAccess.COMPRESSION_ZSTD)
	body.append_array(LandPlaceTile.webp_bytes(held.slice(near_at, far_at), Vector2i(LandPlaceTile.WHOLE, LandPlaceTile.WHOLE), Image.FORMAT_RGB8))
	body.append_array(LandPlaceTile.webp_bytes(held.slice(far_at), Vector2i(SIDE, SIDE), Image.FORMAT_RGB8))
	return body
