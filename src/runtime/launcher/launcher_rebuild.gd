class_name LauncherRebuild
extends RefCounted

const MAGIC: int = 0x54415049
const VERSION: int = 1
const PREFIX_BYTES: int = 32
const PACK_MAGIC: int = 0x43504447
const PACK_FORMATS: Array[int] = [3, 4]
const PACK_HEADER_BYTES: int = 40
const ENCRYPTED_DIRECTORY: int = 1
const RELATIVE_OFFSETS: int = 2
const ENTRY_BYTES: int = 36
const PLACE_BYTES: int = 8
const MAX_NAME_BYTES: int = 1 << 16
const BLOCK: int = 1 << 20
const BYTES_PER_FRAME: int = 8 << 20
const ENTRIES_PER_FRAME: int = 512


class Item:
	extends RefCounted
	var name := PackedByteArray()
	var key: String = ""
	var offset: int = 0
	var size: int = 0
	var place: int = 0


class Header:
	extends RefCounted
	var file_base: int = 0
	var directory_at: int = 0


var problem: String = ""
var disk_failed: bool = false
var written: int = 0
var _installed_path: String = ""
var _held: Dictionary[String, int] = {}
var _instructions_path: String = ""
var _pack_bytes: int = 0
var _head_bytes: int = 0
var _directory_bytes: int = 0
var _items: Array[Item] = []
var _bytes_to_frame: int = BYTES_PER_FRAME


func read_installed(path: String) -> bool:
	_installed_path = path
	_held.clear()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _unfit("the installed pack cannot be read")
	var fit: bool = await _read_installed(file)
	file.close()
	return fit


func _read_installed(file: FileAccess) -> bool:
	var header: Header = _read_header(file, "the installed pack")
	if header == null:
		return false
	var length: int = file.get_length()
	if header.directory_at < PACK_HEADER_BYTES or header.directory_at >= length:
		return _unfit("the installed pack has no directory")
	file.seek(header.directory_at)
	var items: Array[Item] = []
	if not await _read_directory(file, length, header.file_base, length, "the installed pack", items):
		return false
	for item: Item in items:
		_held[item.key] = item.offset
	return true


func read_instructions(path: String, pack_bytes: int) -> bool:
	_instructions_path = path
	_items.clear()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _unfit("the instructions cannot be read")
	var fit: bool = await _read_instructions(file, pack_bytes)
	file.close()
	return fit


func _read_instructions(file: FileAccess, pack_bytes: int) -> bool:
	var prefix: PackedByteArray = file.get_buffer(PREFIX_BYTES)
	if prefix.size() < PREFIX_BYTES or prefix.decode_u32(0) != MAGIC:
		return _unfit("the instructions are not unpacking instructions")
	if prefix.decode_u32(4) != VERSION:
		return _unfit("the instructions are of version %d, this launcher reads %d" % [prefix.decode_u32(4), VERSION])
	_pack_bytes = prefix.decode_u64(8)
	_head_bytes = prefix.decode_u64(16)
	_directory_bytes = prefix.decode_u64(24)
	if _pack_bytes != pack_bytes:
		return _unfit("the instructions make a pack of %d bytes, the release's has %d" % [_pack_bytes, pack_bytes])
	var length: int = file.get_length()
	if _head_bytes < PACK_HEADER_BYTES or _head_bytes > length or _directory_bytes < 0 or _directory_bytes > length \
			or PREFIX_BYTES + _head_bytes + _directory_bytes > length:
		return _unfit("the instructions are cut short")
	var header: Header = _read_header(file, "the new pack")
	if header == null:
		return false
	if header.directory_at != _pack_bytes - _directory_bytes:
		return _unfit("the instructions' directory is not the end of the pack they describe")
	var directory_end: int = PREFIX_BYTES + _head_bytes + _directory_bytes
	file.seek(PREFIX_BYTES + _head_bytes)
	var listed: Array[Item] = []
	if not await _read_directory(file, directory_end, header.file_base, _pack_bytes, "the new pack", listed):
		return false
	if file.get_position() != directory_end:
		return _unfit("the instructions' directory has bytes after its last entry")
	return _read_places(file, length, listed) and _in_order() and _all_found()


func write(path: String) -> bool:
	written = 0
	_bytes_to_frame = BYTES_PER_FRAME
	var installed: FileAccess = FileAccess.open(_installed_path, FileAccess.READ)
	var instructions: FileAccess = FileAccess.open(_instructions_path, FileAccess.READ)
	if installed == null or instructions == null:
		return _unfit("the installed pack or the instructions cannot be read")
	var into: FileAccess = AtomicFile.open_part(path, true)
	if into == null:
		disk_failed = true
		return _unfit("the rebuilt pack cannot be written")
	var whole: bool = await _write_all(installed, instructions, into)
	if whole:
		into.flush()
		if into.get_error() != OK:
			disk_failed = true
			whole = _unfit("the rebuilt pack cannot be written")
	into.close()
	installed.close()
	instructions.close()
	return whole


func _write_all(installed: FileAccess, instructions: FileAccess, into: FileAccess) -> bool:
	if not await _copy(instructions, PREFIX_BYTES, _head_bytes, into):
		return false
	var count: int = 0
	for item: Item in _items:
		if not await _store_zeros(item.offset - written, into):
			return false
		var from: FileAccess = instructions if item.place > 0 else installed
		var at: int = item.place if item.place > 0 else _held[item.key]
		if not await _copy(from, at, item.size, into):
			return false
		count += 1
		if count % ENTRIES_PER_FRAME == 0:
			await LauncherSource.next_frame()
	if not await _store_zeros(_pack_bytes - _directory_bytes - written, into):
		return false
	return await _copy(instructions, PREFIX_BYTES + _head_bytes, _directory_bytes, into)


func _copy(from: FileAccess, at: int, size: int, into: FileAccess) -> bool:
	from.seek(at)
	var left: int = size
	while left > 0:
		var block: PackedByteArray = from.get_buffer(mini(BLOCK, left))
		if block.is_empty():
			return _unfit("the installed pack or the instructions cannot be read to their end")
		if not await _store(block, into):
			return false
		left -= block.size()
	return true


func _store_zeros(size: int, into: FileAccess) -> bool:
	var left: int = size
	while left > 0:
		var block := PackedByteArray()
		block.resize(mini(BLOCK, left))
		block.fill(0)
		if not await _store(block, into):
			return false
		left -= block.size()
	return true


func _store(block: PackedByteArray, into: FileAccess) -> bool:
	if not into.store_buffer(block) or into.get_error() != OK:
		disk_failed = true
		return _unfit("the rebuilt pack cannot be written")
	written += block.size()
	_bytes_to_frame -= block.size()
	if _bytes_to_frame <= 0:
		_bytes_to_frame = BYTES_PER_FRAME
		await LauncherSource.next_frame()
	return true


func _read_header(file: FileAccess, whose: String) -> Header:
	var bytes: PackedByteArray = file.get_buffer(PACK_HEADER_BYTES)
	if bytes.size() < PACK_HEADER_BYTES or bytes.decode_u32(0) != PACK_MAGIC:
		_unfit("%s is not a Godot pack" % whose)
		return null
	if bytes.decode_u32(4) not in PACK_FORMATS:
		_unfit("%s is of pack format %d" % [whose, bytes.decode_u32(4)])
		return null
	var flags: int = bytes.decode_u32(20)
	if flags & ENCRYPTED_DIRECTORY != 0:
		_unfit("%s has an encrypted directory" % whose)
		return null
	var header := Header.new()
	header.file_base = bytes.decode_u64(24) if flags & RELATIVE_OFFSETS != 0 else 0
	header.directory_at = bytes.decode_u64(32)
	return header


func _read_directory(file: FileAccess, end: int, file_base: int, pack_bytes: int, whose: String,
		items: Array[Item]) -> bool:
	var cut: String = "%s's directory is cut short" % whose
	var counted: PackedByteArray = file.get_buffer(4)
	if counted.size() < 4:
		return _unfit(cut)
	for index: int in counted.decode_u32(0):
		if file.get_position() + 4 + ENTRY_BYTES > end:
			return _unfit(cut)
		var lead: PackedByteArray = file.get_buffer(4)
		if lead.size() < 4:
			return _unfit(cut)
		var name_bytes: int = lead.decode_u32(0)
		if name_bytes > MAX_NAME_BYTES or file.get_position() + name_bytes + ENTRY_BYTES > end:
			return _unfit(cut)
		var name: PackedByteArray = file.get_buffer(name_bytes)
		var fields: PackedByteArray = file.get_buffer(ENTRY_BYTES)
		if name.size() < name_bytes or fields.size() < ENTRY_BYTES:
			return _unfit(cut)
		var item := Item.new()
		item.name = _bare_name(name)
		item.offset = file_base + fields.decode_u64(0)
		item.size = fields.decode_u64(8)
		if item.name.is_empty() or fields.decode_u32(32) != 0:
			return _unfit("%s has an entry this launcher does not read" % whose)
		if item.offset < 0 or item.size < 0 or item.size > pack_bytes or item.offset > pack_bytes - item.size:
			return _unfit("%s has an entry past its end" % whose)
		item.key = "%s %d %s" % [item.name.hex_encode(), item.size, fields.slice(16, 32).hex_encode()]
		items.append(item)
		if index % ENTRIES_PER_FRAME == ENTRIES_PER_FRAME - 1:
			await LauncherSource.next_frame()
	return true


func _read_places(file: FileAccess, length: int, listed: Array[Item]) -> bool:
	var places: PackedByteArray = file.get_buffer(listed.size() * PLACE_BYTES)
	if places.size() < listed.size() * PLACE_BYTES:
		return _unfit("the instructions are cut short")
	var first: int = file.get_position()
	for index: int in listed.size():
		var item: Item = listed[index]
		if item.size == 0:
			continue
		item.place = places.decode_u64(index * PLACE_BYTES)
		if item.place != 0 and (item.place < first or item.place > length - item.size):
			return _unfit("the instructions are cut short")
		_items.append(item)
	return true


func _in_order() -> bool:
	_items.sort_custom(func(a: Item, b: Item) -> bool: return a.offset < b.offset)
	var end: int = _head_bytes
	for item: Item in _items:
		if item.offset < end:
			return _unfit("the instructions' entries overlap")
		end = item.offset + item.size
	if end > _pack_bytes - _directory_bytes:
		return _unfit("the instructions' entries overlap the directory")
	return true


func _all_found() -> bool:
	var missing: int = 0
	var example: String = ""
	for item: Item in _items:
		if item.place == 0 and not _held.has(item.key):
			missing += 1
			if example.is_empty():
				example = item.name.get_string_from_utf8()
	if missing > 0:
		return _unfit("%d of its files are not in the installed pack, e.g. %s" % [missing, example])
	return true


static func _bare_name(padded: PackedByteArray) -> PackedByteArray:
	var end: int = padded.size()
	while end > 0 and padded[end - 1] == 0:
		end -= 1
	var root: PackedByteArray = "res://".to_utf8_buffer()
	var start: int = root.size() if padded.slice(0, root.size()) == root else 0
	return padded.slice(start, maxi(start, end))


func _unfit(why: String) -> bool:
	problem = why
	return false
