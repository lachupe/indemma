class_name WorldRows
extends RefCounted
const LapSpy_world_rows = preload("res://tools/lap_spy.gd")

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


var digest: String = ""
var path: String = ""
var error: String = ""
var _head: Dictionary = {}
var _defaults: Dictionary = {}
var _tables: Dictionary[String, Table] = {}
var _told: Dictionary = {}
var _lock: Mutex = Mutex.new()


static func open(file_path: String, writer: String = "") -> WorldRows:
	LapSpy_world_rows.lap("world_rows:35")
	var made: WorldRows = read(file_path, writer)
	LapSpy_world_rows.lap("world_rows:36")
	if made.error.is_empty():
		LapSpy_world_rows.lap("world_rows:37")
		return made
	LapSpy_world_rows.lap("world_rows:38")
	push_error(made.error)
	LapSpy_world_rows.lap("world_rows:39")
	return null


static func read(file_path: String, writer: String = "", fingerprint: bool = false) -> WorldRows:
	LapSpy_world_rows.lap("world_rows:43")
	var made := WorldRows.new()
	LapSpy_world_rows.lap("world_rows:44")
	made.path = file_path
	LapSpy_world_rows.lap("world_rows:45")
	made.error = made.take_file(writer, fingerprint)
	LapSpy_world_rows.lap("world_rows:46")
	return made


func take_file(writer: String = "", fingerprint: bool = false) -> String:
	LapSpy_world_rows.lap("world_rows:50")
	if writer.is_empty():
		LapSpy_world_rows.lap("world_rows:51")
		writer = "the bake's export writes it (python3 -m bake.shared.game_rows twin --all %s)" % path.get_base_dir()
	LapSpy_world_rows.lap("world_rows:52")
	if not FileAccess.file_exists(path):
		LapSpy_world_rows.lap("world_rows:53")
		return "WorldRows: no row file %s: %s" % [path, writer]
	LapSpy_world_rows.lap("world_rows:54")
	var file: CompressedFile = CompressedFile.read(path, fingerprint)
	LapSpy_world_rows.lap("world_rows:55")
	digest = file.digest
	LapSpy_world_rows.lap("world_rows:56")
	if not file.error.is_empty():
		LapSpy_world_rows.lap("world_rows:57")
		return "WorldRows: %s %s" % [path, file.error]
	LapSpy_world_rows.lap("world_rows:58")
	var got: Variant = file.value
	LapSpy_world_rows.lap("world_rows:59")
	if got is Dictionary:
		LapSpy_world_rows.lap("world_rows:60")
		var doc: Dictionary = got
		LapSpy_world_rows.lap("world_rows:61")
		if str(doc.get("format", "")) == FORMAT and typeof(doc.get("version")) == TYPE_INT and int(doc["version"]) == VERSION and fill(doc):
			LapSpy_world_rows.lap("world_rows:62")
			return ""
	LapSpy_world_rows.lap("world_rows:63")
	return "WorldRows: %s is not a row file of version %d (format %s, version %s): %s" % [
		path, VERSION, _word(got, "format"), _word(got, "version"), writer]


func fill(doc: Dictionary) -> bool:
	LapSpy_world_rows.lap("world_rows:68")
	_head = doc.get("head", {})
	LapSpy_world_rows.lap("world_rows:69")
	_defaults = doc.get("defaults", {})
	LapSpy_world_rows.lap("world_rows:70")
	make_read_only(_defaults)
	LapSpy_world_rows.lap("world_rows:71")
	var tables: Dictionary = doc.get("tables", {})
	LapSpy_world_rows.lap("world_rows:72")
	for name: String in tables:
		LapSpy_world_rows.lap("world_rows:73")
		var from: Dictionary = tables[name]
		LapSpy_world_rows.lap("world_rows:74")
		var table := Table.new()
		LapSpy_world_rows.lap("world_rows:75")
		table.index = from.get("index", {})
		LapSpy_world_rows.lap("world_rows:76")
		table.starts = from.get("starts", PackedInt64Array())
		LapSpy_world_rows.lap("world_rows:77")
		table.bytes = from.get("bytes", PackedByteArray())
		LapSpy_world_rows.lap("world_rows:78")
		table.defaults = _defaults.get(str(from.get("defaults", "")), EMPTY)
		LapSpy_world_rows.lap("world_rows:79")
		table.nested = from.get("nested", {})
		LapSpy_world_rows.lap("world_rows:80")
		var packed: String = str(from.get("packed", ""))
		LapSpy_world_rows.lap("world_rows:81")
		if packed != "" and packed != DEFLATE:
			LapSpy_world_rows.lap("world_rows:82")
			return false
		LapSpy_world_rows.lap("world_rows:83")
		table.deflated = packed == DEFLATE
		LapSpy_world_rows.lap("world_rows:84")
		_tables[name] = table
	LapSpy_world_rows.lap("world_rows:85")
	return true


static func _word(value: Variant, key: String) -> String:
	LapSpy_world_rows.lap("world_rows:89")
	return str((value as Dictionary).get(key, "none")) if value is Dictionary else "none"


func head(name: String) -> Variant:
	LapSpy_world_rows.lap("world_rows:93")
	if not _head.has(name):
		LapSpy_world_rows.lap("world_rows:94")
		_tell("head " + name, "the file's head holds no %s" % name)
		LapSpy_world_rows.lap("world_rows:95")
		return null
	LapSpy_world_rows.lap("world_rows:96")
	return _head[name]


func has_head(name: String) -> bool:
	LapSpy_world_rows.lap("world_rows:100")
	return _head.has(name)


func defaults(name: String) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:104")
	if not _defaults.has(name):
		LapSpy_world_rows.lap("world_rows:105")
		_tell("defaults " + name, "the file holds no defaults table %s" % name)
		LapSpy_world_rows.lap("world_rows:106")
		return EMPTY
	LapSpy_world_rows.lap("world_rows:107")
	return _defaults[name]


func has_table(table: String) -> bool:
	LapSpy_world_rows.lap("world_rows:111")
	return _tables.has(table)


func knows(table: String, field: String) -> bool:
	LapSpy_world_rows.lap("world_rows:115")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:116")
	return held != null and held.defaults.has(field)


func has(table: String, key: String) -> bool:
	LapSpy_world_rows.lap("world_rows:120")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:121")
	return held != null and held.index.has(key)


func keys(table: String) -> Array:
	LapSpy_world_rows.lap("world_rows:125")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:126")
	return held.index.keys() if held != null else []


func count(table: String) -> int:
	LapSpy_world_rows.lap("world_rows:130")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:131")
	return held.starts.size() - 1 if held != null else 0


func keep(table: String, rows: int) -> void:
	LapSpy_world_rows.lap("world_rows:135")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:136")
	if held != null:
		LapSpy_world_rows.lap("world_rows:137")
		_lock.lock()
		LapSpy_world_rows.lap("world_rows:138")
		held.bound = maxi(rows, 1)
		LapSpy_world_rows.lap("world_rows:139")
		_lock.unlock()


func seal(table: String) -> void:
	LapSpy_world_rows.lap("world_rows:143")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:144")
	if held != null:
		LapSpy_world_rows.lap("world_rows:145")
		_lock.lock()
		LapSpy_world_rows.lap("world_rows:146")
		held.sealed = true
		LapSpy_world_rows.lap("world_rows:147")
		held.kept.clear()
		LapSpy_world_rows.lap("world_rows:148")
		_lock.unlock()


static func make_read_only(value: Variant) -> void:
	LapSpy_world_rows.lap("world_rows:152")
	if value is Dictionary:
		LapSpy_world_rows.lap("world_rows:153")
		var dictionary: Dictionary = value
		LapSpy_world_rows.lap("world_rows:154")
		for key: Variant in dictionary:
			LapSpy_world_rows.lap("world_rows:155")
			make_read_only(dictionary[key])
		LapSpy_world_rows.lap("world_rows:156")
		dictionary.make_read_only()
	elif value is Array:
		LapSpy_world_rows.lap("world_rows:158")
		var items: Array = value
		LapSpy_world_rows.lap("world_rows:159")
		for item: Variant in items:
			LapSpy_world_rows.lap("world_rows:160")
			make_read_only(item)
		LapSpy_world_rows.lap("world_rows:161")
		items.make_read_only()


func forget(table: String) -> void:
	LapSpy_world_rows.lap("world_rows:165")
	_lock.lock()
	LapSpy_world_rows.lap("world_rows:166")
	_tables.erase(table)
	LapSpy_world_rows.lap("world_rows:167")
	_lock.unlock()


func number(table: String, key: String) -> int:
	LapSpy_world_rows.lap("world_rows:171")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:172")
	return int(held.index.get(key, -1)) if held != null else -1


func row(table: String, key: String) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:176")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:177")
	if held == null:
		LapSpy_world_rows.lap("world_rows:178")
		return EMPTY
	LapSpy_world_rows.lap("world_rows:179")
	var at: Variant = held.index.get(key)
	LapSpy_world_rows.lap("world_rows:180")
	return EMPTY if at == null else _row(held, int(at))


func row_at(table: String, at: int) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:184")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:185")
	return EMPTY if held == null or at < 0 or at >= held.starts.size() - 1 else _row(held, at)


func value(table: String, key: String, field: String) -> Variant:
	LapSpy_world_rows.lap("world_rows:189")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:190")
	if held == null:
		LapSpy_world_rows.lap("world_rows:191")
		_tell("table " + table, "the file holds no table %s" % table)
		LapSpy_world_rows.lap("world_rows:192")
		return null
	LapSpy_world_rows.lap("world_rows:193")
	var at: Variant = held.index.get(key)
	LapSpy_world_rows.lap("world_rows:194")
	if at != null:
		LapSpy_world_rows.lap("world_rows:195")
		var found: Dictionary = _row(held, int(at))
		LapSpy_world_rows.lap("world_rows:196")
		if found.has(field):
			LapSpy_world_rows.lap("world_rows:197")
			return found[field]
	LapSpy_world_rows.lap("world_rows:198")
	if not held.defaults.has(field):
		LapSpy_world_rows.lap("world_rows:199")
		_tell(table + "." + field, "table %s: a row asked for %s, which neither the row nor its defaults hold" % [table, field])
		LapSpy_world_rows.lap("world_rows:200")
		return null
	LapSpy_world_rows.lap("world_rows:201")
	return held.defaults[field]


func nested(table: String, key: String, field: String, name: String) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:205")
	var records: Variant = row(table, key).get(field)
	LapSpy_world_rows.lap("world_rows:206")
	if not records is Dictionary:
		LapSpy_world_rows.lap("world_rows:207")
		return EMPTY
	LapSpy_world_rows.lap("world_rows:208")
	var record: Variant = (records as Dictionary).get(name)
	LapSpy_world_rows.lap("world_rows:209")
	return record if record is Dictionary else EMPTY


func nested_value(table: String, key: String, field: String, name: String, nested_field: String) -> Variant:
	LapSpy_world_rows.lap("world_rows:213")
	var record: Dictionary = nested(table, key, field, name)
	LapSpy_world_rows.lap("world_rows:214")
	if record.has(nested_field):
		LapSpy_world_rows.lap("world_rows:215")
		return record[nested_field]
	LapSpy_world_rows.lap("world_rows:216")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:217")
	var base: Dictionary = _defaults.get(str(held.nested.get(field, "")), EMPTY) if held != null else EMPTY
	LapSpy_world_rows.lap("world_rows:218")
	if not base.has(nested_field):
		LapSpy_world_rows.lap("world_rows:219")
		_tell(table + "." + field + "." + nested_field, "table %s: a %s record asked for %s, which neither the record nor its defaults hold"
			% [table, field, nested_field])
		LapSpy_world_rows.lap("world_rows:221")
		return null
	LapSpy_world_rows.lap("world_rows:222")
	return base[nested_field]


func nested_defaults(table: String, field: String) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:226")
	var held: Table = _tables.get(table)
	LapSpy_world_rows.lap("world_rows:227")
	return _defaults.get(str(held.nested.get(field, "")), EMPTY) if held != null else EMPTY


func _row(held: Table, at: int) -> Dictionary:
	LapSpy_world_rows.lap("world_rows:231")
	_lock.lock()
	LapSpy_world_rows.lap("world_rows:232")
	var kept: Variant = held.kept.get(at)
	LapSpy_world_rows.lap("world_rows:233")
	_lock.unlock()
	LapSpy_world_rows.lap("world_rows:234")
	if kept != null:
		LapSpy_world_rows.lap("world_rows:235")
		return kept
	LapSpy_world_rows.lap("world_rows:236")
	var start: int = held.starts[at]
	LapSpy_world_rows.lap("world_rows:237")
	var decoded: Variant
	LapSpy_world_rows.lap("world_rows:238")
	if held.deflated:
		LapSpy_world_rows.lap("world_rows:239")
		decoded = bytes_to_var(held.bytes.slice(start + 4, held.starts[at + 1]).decompress(held.bytes.decode_u32(start), FileAccess.COMPRESSION_DEFLATE))
	else:
		LapSpy_world_rows.lap("world_rows:241")
		decoded = held.bytes.decode_var(start)
	LapSpy_world_rows.lap("world_rows:242")
	var found: Dictionary = decoded if decoded is Dictionary else {}
	LapSpy_world_rows.lap("world_rows:243")
	if held.sealed:
		LapSpy_world_rows.lap("world_rows:244")
		make_read_only(found)
	else:
		LapSpy_world_rows.lap("world_rows:246")
		found.make_read_only()
	LapSpy_world_rows.lap("world_rows:247")
	_lock.lock()
	LapSpy_world_rows.lap("world_rows:248")
	while held.kept.size() >= held.bound:
		LapSpy_world_rows.lap("world_rows:249")
		for oldest: int in held.kept:
			LapSpy_world_rows.lap("world_rows:250")
			held.kept.erase(oldest)
			LapSpy_world_rows.lap("world_rows:251")
			break
	LapSpy_world_rows.lap("world_rows:252")
	held.kept[at] = found
	LapSpy_world_rows.lap("world_rows:253")
	_lock.unlock()
	LapSpy_world_rows.lap("world_rows:254")
	return found


func _tell(what: String, sentence: String) -> void:
	LapSpy_world_rows.lap("world_rows:258")
	_lock.lock()
	LapSpy_world_rows.lap("world_rows:259")
	var said: bool = _told.has(what)
	LapSpy_world_rows.lap("world_rows:260")
	_told[what] = true
	LapSpy_world_rows.lap("world_rows:261")
	_lock.unlock()
	LapSpy_world_rows.lap("world_rows:262")
	if not said:
		LapSpy_world_rows.lap("world_rows:263")
		push_error("WorldRows %s: %s (the writer's error: bake/shared/game_rows.py)" % [path, sentence])
