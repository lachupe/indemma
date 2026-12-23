class_name CompressedFile
extends RefCounted

const MAGIC: String = "GCPF"
const HEAD: int = 16
const WORD: int = 4

var value: Variant = null
var error: String = ""


static func read(path: String) -> CompressedFile:
	var made := CompressedFile.new()
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.is_empty():
		var why: Error = FileAccess.get_open_error()
		made.error = "does not open (%s)" % error_string(why) if why != OK else "is damaged: it is empty"
		return made
	var payload: PackedByteArray = made.inflated(packed)
	if made.error.is_empty():
		made.take_value(payload)
	return made


func inflated(packed: PackedByteArray) -> PackedByteArray:
	var payload := PackedByteArray()
	if packed.size() < HEAD or packed.slice(0, WORD).get_string_from_ascii() != MAGIC \
			or packed.decode_u32(WORD) != FileAccess.COMPRESSION_DEFLATE or packed.decode_u32(WORD * 2) == 0:
		error = "is damaged or not a compressed game file: its head does not read"
		return payload
	var block: int = packed.decode_u32(WORD * 2)
	var total: int = packed.decode_u32(WORD * 3)
	var count: int = floori(float(total) / block) + 1
	var start: int = HEAD + count * WORD
	if start > packed.size():
		error = "is damaged: it ends inside its list of %d blocks" % count
		return payload
	for at: int in count:
		var end: int = start + packed.decode_u32(HEAD + at * WORD)
		if end > packed.size():
			error = "is damaged: it ends inside block %d of %d" % [at + 1, count]
			return payload
		var size: int = mini(block, total - at * block)
		if size > 0:
			var part: PackedByteArray = packed.slice(start, end).decompress(size, FileAccess.COMPRESSION_DEFLATE)
			if part.size() != size:
				error = "is damaged: block %d of %d does not inflate" % [at + 1, count]
				return payload
			payload.append_array(part)
		start = end
	return payload


func take_value(payload: PackedByteArray) -> void:
	if payload.size() < WORD * 2 or payload.decode_u32(0) != payload.size() - WORD:
		error = "is damaged: the length of its value is not the %d bytes it holds" % payload.size()
		return
	value = payload.decode_var(WORD)
	if value == null and payload.decode_u32(WORD) != TYPE_NIL:
		error = "is damaged: its value does not decode"
