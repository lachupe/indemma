class_name CompressedFile
extends RefCounted

const MAGIC: String = "GCPF"
const HEAD: int = 16
const WORD: int = 4

var value: Variant = null
var error: String = ""


static func read(path: String) -> CompressedFile:
	var made := CompressedFile.new()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		made.error = "does not open (%s)" % error_string(FileAccess.get_open_error())
		return made
	var payload: PackedByteArray = made.inflated(file)
	if made.error.is_empty():
		made.take_value(payload)
	return made


func inflated(file: FileAccess) -> PackedByteArray:
	var payload := PackedByteArray()
	var head: PackedByteArray = file.get_buffer(HEAD)
	if head.size() < HEAD or head.slice(0, WORD).get_string_from_ascii() != MAGIC \
			or head.decode_u32(WORD) != FileAccess.COMPRESSION_DEFLATE or head.decode_u32(WORD * 2) == 0:
		error = "is damaged or not a compressed game file: its head does not read"
		return payload
	var block: int = head.decode_u32(WORD * 2)
	var total: int = head.decode_u32(WORD * 3)
	var count: int = floori(float(total) / block) + 1
	var left: int = file.get_length() - HEAD - count * WORD
	if left < 0:
		error = "is damaged: it ends inside its list of %d blocks" % count
		return payload
	var lengths: PackedInt32Array = file.get_buffer(count * WORD).to_int32_array()
	for at: int in count:
		var length: int = lengths[at]
		if length < 0 or length > left:
			error = "is damaged: it ends inside block %d of %d" % [at + 1, count]
			return payload
		left -= length
		var size: int = mini(block, total - at * block)
		if size > 0:
			var part: PackedByteArray = file.get_buffer(length).decompress(size, FileAccess.COMPRESSION_DEFLATE)
			if part.size() != size:
				error = "is damaged: block %d of %d does not inflate" % [at + 1, count]
				return payload
			payload.append_array(part)
	return payload


func take_value(payload: PackedByteArray) -> void:
	if payload.size() < WORD * 2 or payload.decode_u32(0) != payload.size() - WORD:
		error = "is damaged: the length of its value is not the %d bytes it holds" % payload.size()
		return
	value = payload.decode_var(WORD)
	if value == null and payload.decode_u32(WORD) != TYPE_NIL:
		error = "is damaged: its value does not decode"
