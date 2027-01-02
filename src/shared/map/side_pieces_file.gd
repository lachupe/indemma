class_name SidePiecesFile
extends RefCounted

const MAGIC: String = "SIDP"
const SCHEMA: int = 4
const HEAD_AT: int = 8
const CLOSED: int = 1
const JOINED: int = 2
const KIT: int = 4
const PLAIN: int = 8
const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

var reason: String = ""
var header: Dictionary = {}
var raw: PackedByteArray = PackedByteArray()
var records_at: int = 0

static func refused(why: String) -> SidePiecesFile:
	var file := SidePiecesFile.new()
	file.reason = why
	return file

static func read(path: String) -> SidePiecesFile:
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.size() < 9:
		return refused("cannot read " + path)
	var frame: PackedByteArray = packed.slice(1)
	match char(packed[0]):
		"Z":
			var size: int = FrameLandFile.zstd_size(frame)
			if size <= 0:
				return refused(path + ": the zstd frame does not say its size")
			return of_raw(frame.decompress(size, FileAccess.COMPRESSION_ZSTD))
		"D":
			return of_raw(frame.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE))
	return refused(path + ": unknown codec " + char(packed[0]))

static func of_raw(bytes: PackedByteArray) -> SidePiecesFile:
	if bytes.size() < HEAD_AT or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return refused("not a side pieces file")
	var file := SidePiecesFile.new()
	file.raw = bytes
	file.records_at = HEAD_AT + bytes.decode_u32(4)
	file.header = TypedRead.dict_of(JsonFile.parse_quiet(bytes.slice(HEAD_AT, file.records_at).get_string_from_utf8()))
	if TypedRead.int_val(file.header.get("schema", 0)) != SCHEMA:
		return refused("unknown header or schema")
	return file
