class_name WorldRows
extends RefCounted

const FORMAT: String = "rows"
const VERSION: int = 1
const KEPT: int = 1024
const DEFLATE: String = "deflate"
const EMPTY: Dictionary = {}


class Table:
	extends RefCounted
	var index: Dictionary = {}
	var starts: PackedInt64Array = []
	var bytes: PackedByteArray = []
	var defaults: Dictionary = {}
	var nested: Dictionary = {}
	var deflated: bool = false
	var sealed: bool = false
	var kept: Dictionary = {}
	var bound: int = KEPT


var path: String = ""
var error: String = ""
var _head: Dictionary = {}
var _defaults: Dictionary = {}
var _tables: Dictionary[String, Table] = {}
var _told: Dictionary = {}
var _lock: Mutex = Mutex.new()


static func open(file_path: String, writer: String = "") -> WorldRows:
	var made: WorldRows = read(file_path, writer)
	if made.error.is_empty():
		return made
	push_error(made.error)
	return null


static func read(file_path: String, writer: String = "") -> WorldRows:
	var made := WorldRows.new()
	made.path = file_path
	made.error = made.take_file(writer)
	return made


func take_file(writer: String = "") -> String:
	if writer.is_empty():
		writer = "the bake's export writes it (python3 -m bake.shared.game_rows twin --all %s)" % path.get_base_dir()
	if not FileAccess.file_exists(path):
		return "WorldRows: no row file %s: %s" % [path, writer]
	var file: CompressedFile = CompressedFile.read(path)
	if not file.error.is_empty():
		return "WorldRows: %s %s" % [path, file.error]
	var got: Variant = file.value
	if got is Dictionary:
		var doc: Dictionary = got
		if str(doc.get("format", "")) == FORMAT and typeof(doc.get("version")) == TYPE_INT and int(doc["version"]) == VERSION and fill(doc):
			return ""
	return "WorldRows: %s is not a row file of version %d (format %s, version %s): %s" % [
		path, VERSION, _word(got, "format"), _word(got, "version"), writer]


func fill(doc: Dictionary) -> bool:
	_head = doc.get("head", {})
	_defaults = doc.get("defaults", {})
	make_read_only(_defaults)
	var tables: Dictionary = doc.get("tables", {})
	for name: String in tables:
		var from: Dictionary = tables[name]
		var table := Table.new()
		table.index = from.get("index", {})
		table.starts = from.get("starts", PackedInt64Array())
		table.bytes = from.get("bytes", PackedByteArray())
		table.defaults = _defaults.get(str(from.get("defaults", "")), EMPTY)
		table.nested = from.get("nested", {})
		var packed: String = str(from.get("packed", ""))
		if packed != "" and packed != DEFLATE:
			return false
		table.deflated = packed == DEFLATE
		_tables[name] = table
	return true


static func _word(value: Variant, key: String) -> String:
	return str((value as Dictionary).get(key, "none")) if value is Dictionary else "none"


func head(name: String) -> Variant:
	if not _head.has(name):
		_tell("head " + name, "the file's head holds no %s" % name)
		return null
	return _head[name]


func has_head(name: String) -> bool:
	return _head.has(name)


func defaults(name: String) -> Dictionary:
	if not _defaults.has(name):
		_tell("defaults " + name, "the file holds no defaults table %s" % name)
		return EMPTY
	return _defaults[name]


func has_table(table: String) -> bool:
	return _tables.has(table)


func has(table: String, key: String) -> bool:
	var held: Table = _tables.get(table)
	return held != null and held.index.has(key)


func keys(table: String) -> Array:
	var held: Table = _tables.get(table)
	return held.index.keys() if held != null else []


func count(table: String) -> int:
	var held: Table = _tables.get(table)
	return held.starts.size() - 1 if held != null else 0


func keep(table: String, rows: int) -> void:
	var held: Table = _tables.get(table)
	if held != null:
		_lock.lock()
		held.bound = maxi(rows, 1)
		_lock.unlock()


func seal(table: String) -> void:
	var held: Table = _tables.get(table)
	if held != null:
		_lock.lock()
		held.sealed = true
		held.kept.clear()
		_lock.unlock()


static func make_read_only(value: Variant) -> void:
	if value is Dictionary:
		var dictionary: Dictionary = value
		for key: Variant in dictionary:
			make_read_only(dictionary[key])
		dictionary.make_read_only()
	elif value is Array:
		var items: Array = value
		for item: Variant in items:
			make_read_only(item)
		items.make_read_only()


func forget(table: String) -> void:
	_lock.lock()
	_tables.erase(table)
	_lock.unlock()


func number(table: String, key: String) -> int:
	var held: Table = _tables.get(table)
	return int(held.index.get(key, -1)) if held != null else -1


func row(table: String, key: String) -> Dictionary:
	var held: Table = _tables.get(table)
	if held == null:
		return EMPTY
	var at: Variant = held.index.get(key)
	return EMPTY if at == null else _row(held, int(at))


func row_at(table: String, at: int) -> Dictionary:
	var held: Table = _tables.get(table)
	return EMPTY if held == null or at < 0 or at >= held.starts.size() - 1 else _row(held, at)


func value(table: String, key: String, field: String) -> Variant:
	var held: Table = _tables.get(table)
	if held == null:
		_tell("table " + table, "the file holds no table %s" % table)
		return null
	var at: Variant = held.index.get(key)
	if at != null:
		var found: Dictionary = _row(held, int(at))
		if found.has(field):
			return found[field]
	if not held.defaults.has(field):
		_tell(table + "." + field, "table %s: a row asked for %s, which neither the row nor its defaults hold" % [table, field])
		return null
	return held.defaults[field]


func nested(table: String, key: String, field: String, name: String) -> Dictionary:
	var records: Variant = row(table, key).get(field)
	if not records is Dictionary:
		return EMPTY
	var record: Variant = (records as Dictionary).get(name)
	return record if record is Dictionary else EMPTY


func nested_value(table: String, key: String, field: String, name: String, nested_field: String) -> Variant:
	var record: Dictionary = nested(table, key, field, name)
	if record.has(nested_field):
		return record[nested_field]
	var held: Table = _tables.get(table)
	var base: Dictionary = _defaults.get(str(held.nested.get(field, "")), EMPTY) if held != null else EMPTY
	if not base.has(nested_field):
		_tell(table + "." + field + "." + nested_field, "table %s: a %s record asked for %s, which neither the record nor its defaults hold"
			% [table, field, nested_field])
		return null
	return base[nested_field]


func nested_defaults(table: String, field: String) -> Dictionary:
	var held: Table = _tables.get(table)
	return _defaults.get(str(held.nested.get(field, "")), EMPTY) if held != null else EMPTY


func _row(held: Table, at: int) -> Dictionary:
	_lock.lock()
	var kept: Variant = held.kept.get(at)
	_lock.unlock()
	if kept != null:
		return kept
	var start: int = held.starts[at]
	var decoded: Variant
	if held.deflated:
		decoded = bytes_to_var(held.bytes.slice(start + 4, held.starts[at + 1]).decompress(held.bytes.decode_u32(start), FileAccess.COMPRESSION_DEFLATE))
	else:
		decoded = held.bytes.decode_var(start)
	var found: Dictionary = decoded if decoded is Dictionary else {}
	if OS.get_environment("CAUSEWAY_TRIAL") == "1" and held == _tables.get("rooms"):
		found = tried(found)
	if held.sealed:
		make_read_only(found)
	else:
		found.make_read_only()
	_lock.lock()
	while held.kept.size() >= held.bound:
		for oldest: int in held.kept:
			held.kept.erase(oldest)
			break
	held.kept[at] = found
	_lock.unlock()
	return found


static func tried(row: Dictionary) -> Dictionary:
	var look: Dictionary = TypedRead.dict_of(row.get("look"))
	var key: String = "mume:" + str(look.get("server_id", ""))
	if not key in ["mume:7200729", "mume:11852267", "mume:13278431"]:
		return row
	var hand: Dictionary = TypedRead.dict_of(TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached("res://data/overlays/readings.json")).get("rooms")).get(key))
	var made: Dictionary = row.duplicate(true)
	made["bridge"] = true
	made["look"] = look.duplicate(true).merged(hand.duplicate(true), true)
	print("TRIAL row ", key, " ", (made["look"] as Dictionary).get("add"))
	return made


func _tell(what: String, sentence: String) -> void:
	_lock.lock()
	var said: bool = _told.has(what)
	_told[what] = true
	_lock.unlock()
	if not said:
		push_error("WorldRows %s: %s (the writer's error: bake/shared/game_rows.py)" % [path, sentence])
