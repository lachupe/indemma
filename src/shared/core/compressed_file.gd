class_name CompressedFile
extends RefCounted

const MAGIC: String = "GCPF"
const HEAD: int = 16
const WORD: int = 4
const SHARE: int = 1 << 20

var value: Variant = null
var digest: String = ""
var error: String = ""
var _packed: PackedByteArray = []
var _starts: PackedInt64Array = []
var _block: int = 0
var _total: int = 0
var _step: int = 0
var _parts: Array[PackedByteArray] = []


static func packed(payload: PackedByteArray) -> PackedByteArray:
	var count: int = floori(float(payload.size()) / SHARE) + 1
	var out: PackedByteArray = MAGIC.to_ascii_buffer()
	out.resize(HEAD + count * WORD)
	out.encode_u32(WORD, FileAccess.COMPRESSION_DEFLATE)
	out.encode_u32(WORD * 2, SHARE)
	out.encode_u32(WORD * 3, payload.size())
	for at: int in count:
		var block: PackedByteArray = payload.slice(at * SHARE, mini((at + 1) * SHARE, payload.size())).compress(FileAccess.COMPRESSION_DEFLATE)
		out.encode_u32(HEAD + at * WORD, block.size())
		out.append_array(block)
	return out


static func read(path: String, fingerprint: bool = false) -> CompressedFile:
	var made := CompressedFile.new()
	made.take_file(path, fingerprint)
	return made


func take_file(path: String, fingerprint: bool = false) -> void:
	_packed = FileAccess.get_file_as_bytes(path)
	if _packed.is_empty():
		var why: Error = FileAccess.get_open_error()
		error = "does not open (%s)" % error_string(why) if why != OK else "is damaged: it is empty"
		return
	error = _take_head()
	if error.is_empty():
		if fingerprint:
			var hash := HashingContext.new()
			hash.start(HashingContext.HASH_SHA256)
			hash.update(_packed)
			digest = hash.finish().hex_encode()
		var payload: PackedByteArray = _inflated()
		_packed.clear()
		_take_value(payload)


func _take_head() -> String:
	if _packed.size() < HEAD or _packed.slice(0, WORD).get_string_from_ascii() != MAGIC \
			or _packed.decode_u32(WORD) != FileAccess.COMPRESSION_DEFLATE or _packed.decode_u32(WORD * 2) == 0:
		return "is damaged or not a compressed game file: its head does not read"
	_block = _packed.decode_u32(WORD * 2)
	_total = _packed.decode_u32(WORD * 3)
	var count: int = floori(float(_total) / _block) + 1
	var start: int = HEAD + count * WORD
	if start > _packed.size():
		return "is damaged: it ends inside its list of %d blocks" % count
	_starts.resize(count + 1)
	_starts[0] = start
	for at: int in count:
		start += _packed.decode_u32(HEAD + at * WORD)
		if start > _packed.size():
			return "is damaged: it ends inside block %d of %d" % [at + 1, count]
		_starts[at + 1] = start
	return ""


func _inflated() -> PackedByteArray:
	var count: int = ceili(float(_total) / _block)
	_step = maxi(1, floori(float(SHARE) / _block))
	var shares: int = ceili(float(count) / _step)
	_parts.resize(shares)
	FanOut.run(_inflate_share, shares, "CompressedFile.inflate")
	var payload := PackedByteArray()
	for share: int in shares:
		var part: PackedByteArray = _parts[share]
		if part.size() != mini(_step * _block, _total - share * _step * _block):
			error = "is damaged: block %d of %d does not inflate" % [share * _step + floori(float(part.size()) / _block) + 1, _starts.size() - 1]
			break
		payload.append_array(part)
	_parts.clear()
	return payload


func _inflate_share(share: int) -> void:
	var part := PackedByteArray()
	for at: int in range(share * _step, mini((share + 1) * _step, ceili(float(_total) / _block))):
		var size: int = mini(_block, _total - at * _block)
		var bytes: PackedByteArray = _packed.slice(_starts[at], _starts[at + 1]).decompress(size, FileAccess.COMPRESSION_DEFLATE)
		if bytes.size() != size:
			break
		part.append_array(bytes)
	_parts[share] = part


func _take_value(payload: PackedByteArray) -> void:
	if not error.is_empty():
		return
	if payload.size() < WORD * 2 or payload.decode_u32(0) != payload.size() - WORD:
		error = "is damaged: the length of its value is not the %d bytes it holds" % payload.size()
		return
	value = payload.decode_var(WORD)
	if value == null and payload.decode_u32(WORD) != TYPE_NIL:
		error = "is damaged: its value does not decode"
