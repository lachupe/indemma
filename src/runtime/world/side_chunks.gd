class_name SideChunks
extends RefCounted

const FILE := "side_chunks.bin"
const MAGIC := "SCHK"
const VERSION := 1
const TILE_MAGIC := "SCT1"
const INDEX_SIZE := 28
const EDGE_SIZE := 13
const ROW_SIZE := 52
const BANK_HEAD_SIZE := 14
const KIT_HEAD_SIZE := 11
const KIT_LINE_SIZE := 58
const CLOSES := 1
const TREE_ROW := 2
const LINEAR_ROW := 4

var path: String = ""
var reason: String = ""
var frames: PackedStringArray = PackedStringArray()
var where: Dictionary = {}
var _packed: PackedByteArray = PackedByteArray()

func read(file: String) -> bool:
	path = file
	_packed = FileAccess.get_file_as_bytes(file)
	if _packed.size() < 12 or _packed.slice(0, 4).get_string_from_ascii() != MAGIC or _packed.decode_u32(4) != VERSION:
		reason = "%s is no side chunks file" % file
		return false
	var at: int = 12
	for _k: int in _packed.decode_u32(8):
		var size: int = _packed.decode_u16(at)
		frames.append(_packed.slice(at + 2, at + 2 + size).get_string_from_utf8())
		at += 2 + size
	var count: int = _packed.decode_u32(at)
	at += 4
	for _k: int in count:
		var key := Vector4i(_packed.decode_u32(at), _packed.decode_s32(at + 4), _packed.decode_s32(at + 8), _packed.decode_s32(at + 12))
		where[key] = Vector2i(_packed.decode_u64(at + 16), _packed.decode_u32(at + 24))
		at += INDEX_SIZE
	return true

func keys() -> Array:
	return where.keys()

func blob(key: Vector4i) -> PackedByteArray:
	var span: Vector2i = where.get(key, Vector2i(-1, 0))
	if span.x < 0:
		return PackedByteArray()
	var frame: PackedByteArray = _packed.slice(span.x, span.x + span.y)
	var size: int = FrameLandFile.zstd_size(frame)
	return frame.decompress(size, FileAccess.COMPRESSION_ZSTD) if size > 0 else PackedByteArray()

func tile(key: Vector4i) -> Dictionary:
	return decode(blob(key))

static func _strings(raw: PackedByteArray, cursor: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var at: int = cursor[0]
	var count: int = raw.decode_u32(at)
	at += 4
	for _k: int in count:
		var size: int = raw.decode_u16(at)
		out.append(raw.slice(at + 2, at + 2 + size).get_string_from_utf8())
		at += 2 + size
	cursor[0] = at
	return out

static func _floats(raw: PackedByteArray, at: int, count: int) -> PackedFloat32Array:
	return raw.slice(at, at + count * 4).to_float32_array()

static func decode(raw: PackedByteArray) -> Dictionary:
	if raw.size() < 4 or raw.slice(0, 4).get_string_from_ascii() != TILE_MAGIC:
		return {}
	var cursor: Array = [4]
	var names: PackedStringArray = _strings(raw, cursor)
	var edges: PackedStringArray = _strings(raw, cursor)
	var at: int = cursor[0]
	var across := PackedVector3Array()
	var edge_flags := PackedByteArray()
	for _k: int in edges.size():
		across.append(Vector3(raw.decode_float(at), raw.decode_float(at + 4), raw.decode_float(at + 8)))
		edge_flags.append(raw[at + 12])
		at += EDGE_SIZE
	var nrows: int = raw.decode_u32(at)
	at += 4
	var rows: PackedByteArray = raw.slice(at, at + nrows * ROW_SIZE)
	at += nrows * ROW_SIZE
	var banks: Array[Dictionary] = []
	var nbanks: int = raw.decode_u32(at)
	at += 4
	for _k: int in nbanks:
		var edge: int = raw.decode_u16(at)
		var own: int = raw.decode_u32(at + 2)
		var nv: int = raw.decode_u32(at + 6)
		var ni: int = raw.decode_u32(at + 10)
		at += BANK_HEAD_SIZE
		var vertices: PackedFloat32Array = _floats(raw, at, nv * 3)
		at += nv * 12
		var normals: PackedFloat32Array = _floats(raw, at, nv * 3)
		at += nv * 12
		var colours: PackedFloat32Array = _floats(raw, at, nv * 4)
		at += nv * 16
		var indices: PackedInt32Array = raw.slice(at, at + ni * 4).to_int32_array()
		at += ni * 4
		banks.append({"edge": edge, "own": own, "vertices": vertices, "normals": normals, "colours": colours, "indices": indices})
	var kits: Array[Dictionary] = []
	var nkits: int = raw.decode_u32(at)
	at += 4
	for _k: int in nkits:
		var edge: int = raw.decode_u16(at)
		var mesh: int = raw.decode_u16(at + 2)
		var look: int = raw.decode_u16(at + 4)
		var tone: int = raw[at + 6]
		var count: int = raw.decode_u32(at + 7)
		at += KIT_HEAD_SIZE
		var poses: PackedFloat32Array = _floats(raw, at, count * 12)
		at += count * 48
		var roles := PackedInt32Array()
		for n: int in count:
			roles.append(raw.decode_u16(at + n * 2))
		at += count * 2
		kits.append({"edge": edge, "mesh": mesh, "look": look, "tone": tone, "poses": poses, "roles": roles})
	var lines: Array[Dictionary] = []
	var nlines: int = raw.decode_u32(at)
	at += 4
	for _k: int in nlines:
		lines.append({"edge": raw.decode_u16(at),
			"sum": Vector3(raw.decode_float(at + 2), raw.decode_float(at + 6), raw.decode_float(at + 10)),
			"count": raw.decode_u32(at + 14),
			"z": Vector3(raw.decode_float(at + 18), raw.decode_float(at + 22), raw.decode_float(at + 26)),
			"x": Vector3(raw.decode_float(at + 30), raw.decode_float(at + 34), raw.decode_float(at + 38)),
			"lo": raw.decode_double(at + 42), "hi": raw.decode_double(at + 50)})
		at += KIT_LINE_SIZE
	return {"names": names, "edges": edges, "across": across, "edge_flags": edge_flags, "rows": rows, "count": nrows,
		"banks": banks, "kits": kits, "lines": lines, "size": at}

static func row(rows: PackedByteArray, n: int) -> Dictionary:
	var at: int = n * ROW_SIZE
	return {"mesh": rows.decode_u16(at), "role": rows.decode_u16(at + 2), "edge": rows.decode_u16(at + 4), "flags": rows[at + 6],
		"tree": rows[at + 7], "position": Vector3(rows.decode_float(at + 8), rows.decode_float(at + 12), rows.decode_float(at + 16)),
		"yaw": rows.decode_float(at + 20), "w": rows.decode_u16(at + 24) / 100.0, "h": rows.decode_u16(at + 26) / 100.0,
		"rgb": Color8(rows[at + 28], rows[at + 29], rows[at + 30]), "pick": rows.decode_s64(at + 32),
		"land": rows.decode_double(at + 40), "nearest": rows.decode_float(at + 48)}
