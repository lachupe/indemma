extends RefCounted

const SHARES: int = 2
const LAYERS: int = 4
const SIDE: int = 264
const POINTS: int = 132

static func layer_byte(tile: Vector2i, layer: int) -> int:
	return (40 * layer + 3 * tile.x + 7) & 255

static func pair_patch(subject: int, rect: Rect2i, way_a: Array, way_b: Array, rank: int) -> Dictionary:
	var body := PackedByteArray()
	var points: int = rect.size.x * rect.size.y
	for n: int in range(points):
		body.append_array(PackedByteArray(way_a))
	for n: int in range(points):
		body.append_array(PackedByteArray(way_b))
	for n: int in range(points):
		body.append(rank)
	return {"kind": 1, "subject": subject, "rect": rect, "body": body}

static func miniature_patch(subject: int, rect: Rect2i, share: int, fact: int, tone: int, mark: int, rank: int) -> Dictionary:
	var points: int = rect.size.x * rect.size.y
	var body := PackedByteArray()
	for n: int in range(points):
		body.append(rank)
	for part: Array in [[SHARES * points * 4, share], [points * 4, fact], [points, tone], [points, mark]]:
		var each: int = int(part[0])
		var value: int = int(part[1])
		for n: int in range(each):
			body.append_array(PackedByteArray([value, value, value, value]))
	return {"kind": 2, "subject": subject, "rect": rect, "body": body}

static func word(text: String, at: int, into: PackedByteArray) -> void:
	for n: int in range(text.length()):
		into[at + n] = text.unicode_at(n)

static func write(path: String, words: Dictionary, tiles: Dictionary) -> int:
	var keys: Array[Vector2i] = []
	for key: Vector2i in tiles:
		keys.append(key)
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var rows := PackedByteArray()
	var patch_rows := PackedByteArray()
	var bodies := PackedByteArray()
	var patch_count: int = 0
	var tile_count: int = keys.size()
	var words_blob: PackedByteArray = JSON.stringify(words, "", true).to_utf8_buffer()
	var words_packed: PackedByteArray = words_blob.compress(FileAccess.COMPRESSION_ZSTD)
	var head_end: int = 64 + tile_count * 40
	var patch_total: int = 0
	for key: Vector2i in keys:
		patch_total += (tiles[key] as Array).size()
	var words_at: int = head_end + patch_total * 24
	var pictures_at: int = words_at + words_packed.size()
	var picture_rows: Array[PackedByteArray] = []
	var picture_blobs := PackedByteArray()
	for key: Vector2i in keys:
		var raw := PackedByteArray()
		for layer: int in range(LAYERS):
			var layer_bytes := PackedByteArray()
			layer_bytes.resize(SIDE * SIDE * 4)
			layer_bytes.fill(layer_byte(key, layer))
			raw.append_array(layer_bytes)
		var packed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
		var row := PackedByteArray()
		row.resize(40)
		row.encode_s32(0, key.x)
		row.encode_s32(4, key.y)
		row.encode_u32(8, pictures_at + picture_blobs.size())
		row.encode_u32(12, packed.size())
		row.encode_u32(16, patch_count)
		row.encode_u16(20, (tiles[key] as Array).size())
		for n: int in range(12):
			row[24 + n] = n if n < 8 else 255
		row.encode_u32(36, LandPlaceFile.crc32(raw))
		picture_rows.append(row)
		picture_blobs.append_array(packed)
		patch_count += (tiles[key] as Array).size()
	var bodies_at: int = pictures_at + picture_blobs.size()
	for key: Vector2i in keys:
		for patch: Dictionary in tiles[key]:
			var body: PackedByteArray = patch["body"]
			var packed: PackedByteArray = body.compress(FileAccess.COMPRESSION_ZSTD)
			var rect: Rect2i = patch["rect"]
			var row := PackedByteArray()
			row.resize(24)
			row[0] = int(patch["kind"])
			row.encode_u16(2, int(patch["subject"]))
			row.encode_u16(4, rect.position.x)
			row.encode_u16(6, rect.position.y)
			row.encode_u16(8, rect.size.x)
			row.encode_u16(10, rect.size.y)
			row.encode_u32(12, bodies_at + bodies.size())
			row.encode_u32(16, packed.size())
			row.encode_u32(20, body.size())
			patch_rows.append_array(row)
			bodies.append_array(packed)
	for row: PackedByteArray in picture_rows:
		rows.append_array(row)
	var head := PackedByteArray()
	head.resize(64)
	word("LPLC", 0, head)
	head.encode_u32(4, 1)
	head.encode_u32(8, 256)
	head.encode_u16(12, SIDE)
	head.encode_u16(14, 4)
	head[16] = SHARES
	head[17] = 2
	head[18] = LAYERS
	head.encode_u32(20, tile_count)
	head.encode_u32(24, patch_count)
	head.encode_u32(28, words_at)
	head.encode_u32(32, words_packed.size())
	head.encode_u32(36, words_blob.size())
	var whole := PackedByteArray()
	for part: PackedByteArray in [head, rows, patch_rows, words_packed, picture_blobs, bodies]:
		whole.append_array(part)
	var handle: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if handle == null:
		return ERR_CANT_CREATE
	handle.store_buffer(whole)
	handle.close()
	return OK
