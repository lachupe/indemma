class_name RoomTable
extends RefCounted

const FORMAT: String = "room_table"
const VERSION: int = 1
const MANIFEST: String = "manifest.json"
const NONE: int = -1
const NO_RECORD: Dictionary = {}
const NO_VALUES: Array = []
const NO_ROOMS: Array = []
const LONG_KEYS: Array[String] = ["description", "contents", "note"]
const FINGERPRINT: int = 3
const HEAD_KEYS: Array[String] = ["map_version", "markers"]
const TEXT_COLUMNS: int = 4
const LEADS: int = 1
const COUNT_AT: int = 1
const COUNT_MASK: int = 0xFFF
const START_AT: int = 13
const UNIT: String = "\u001f"
const GROUP: String = "\u001e"

var _numbers: Dictionary[String, int] = {}
var _ids: PackedStringArray = []
var _servers: PackedStringArray = []
var _of_server: Dictionary[String, int] = {}
var _places: PackedVector3Array = []
var _in_cell: Dictionary[Vector3i, Array] = {}
var _names: PackedStringArray = []
var _name_of: PackedInt32Array = []
var _records: Array[Dictionary] = []
var _record_of: PackedInt32Array = []
var _shapes: Array[Dictionary] = []
var _set_shapes: Array[PackedInt32Array] = []
var _set_ways: Array[PackedStringArray] = []
var _set_counts: Array[PackedInt32Array] = []
var _sets: Array[Dictionary] = []
var _spans: Array[Dictionary] = []
var _set_of: PackedInt32Array = []
var _first_target: PackedInt32Array = []
var _targets: PackedInt32Array = []
var _absent: PackedStringArray = []
var _absent_number: Dictionary[String, int] = {}
var _text_bytes: PackedByteArray = []
var _text_starts: PackedInt32Array = [0]
var _text_of: PackedInt32Array = []
var _known: Dictionary[String, Dictionary] = {}
var _sealed: bool = false
var revision: int = 0


func has(id: String) -> bool:
	return _numbers.has(id)


func size() -> int:
	return _ids.size()


func is_empty() -> bool:
	return _ids.is_empty()


func order_bytes() -> PackedByteArray:
	return var_to_bytes(_ids)


func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_ids)
	return out


func number_of(id: String) -> int:
	return _numbers.get(id, NONE)


func id_at(number: int) -> String:
	return _ids[number]


func name_of(id: String) -> String:
	var number: int = _numbers.get(id, NONE)
	return _names[_name_of[number]] if number >= 0 else ""


func name_at(number: int) -> String:
	return _names[_name_of[number]]


func server_of(id: String) -> String:
	var number: int = _numbers.get(id, NONE)
	return _servers[number] if number >= 0 else ""


func server_at(number: int) -> String:
	return _servers[number]


func by_server(server: String) -> String:
	var number: int = _of_server.get(server, NONE)
	return _ids[number] if number >= 0 else ""


func has_server(server: String) -> bool:
	return _of_server.has(server)


func servers() -> Array[String]:
	var out: Array[String] = []
	out.assign(_of_server.keys())
	return out


func coordinate(id: String) -> Vector3i:
	var number: int = _numbers.get(id, NONE)
	return Vector3i(_places[number]) if number >= 0 else Vector3i.ZERO


func coordinate_at(number: int) -> Vector3i:
	return Vector3i(_places[number])


func position(id: String) -> Array[int]:
	var at: Vector3i = coordinate(id)
	return [at.x, at.y, at.z]


func has_cell(cell: Vector3i) -> bool:
	return _in_cell.has(cell)


func cell_count() -> int:
	return _in_cell.size()


func cells() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	out.assign(_in_cell.keys())
	return out


func rooms_at(cell: Vector3i) -> Array:
	return _in_cell.get(cell, NO_ROOMS)


func first_at(cell: Vector3i) -> String:
	var there: Array = rooms_at(cell)
	return there[0] if not there.is_empty() else ""


func number_at_cell(cell: Vector3i) -> int:
	var first: String = first_at(cell)
	return number_of(first) if not first.is_empty() else NONE


func cell_index() -> Dictionary[Vector3i, Array]:
	return _in_cell.duplicate()


func has_field(id: String, key: String) -> bool:
	var number: int = _numbers.get(id, NONE)
	if number < 0:
		return false
	var long: int = LONG_KEYS.find(key)
	return (long >= 0 and _text_of[number * TEXT_COLUMNS + long] >= 0) or _records[_record_of[number]].has(key)


func values(id: String, key: String) -> Array:
	var number: int = _numbers.get(id, NONE)
	return values_at(number, key) if number >= 0 else NO_VALUES


func values_at(number: int, key: String) -> Array:
	var record: Dictionary = _records[_record_of[number]]
	if record.has(key):
		return record[key]
	var long: int = LONG_KEYS.find(key)
	var text: int = _text_of[number * TEXT_COLUMNS + long] if long >= 0 else NONE
	return [_text(text)] if text >= 0 else NO_VALUES


func field(id: String, key: String, fallback: String = "") -> String:
	var number: int = _numbers.get(id, NONE)
	if number < 0:
		return fallback
	var held: Variant = _records[_record_of[number]].get(key)
	if held != null:
		return held[0] if not (held as Array).is_empty() else fallback
	var long: int = LONG_KEYS.find(key)
	var text: int = _text_of[number * TEXT_COLUMNS + long] if long >= 0 else NONE
	return _text(text) if text >= 0 else fallback


func column(key: String, fallback: String = "") -> PackedStringArray:
	var out: PackedStringArray = []
	out.resize(_ids.size())
	if key in LONG_KEYS:
		for number: int in _ids.size():
			var held: Array = values_at(number, key)
			out[number] = held[0] if not held.is_empty() else fallback
		return out
	var firsts: PackedStringArray = []
	for record: Dictionary in _records:
		var held: Array = record.get(key, NO_VALUES)
		firsts.append(str(held[0]) if not held.is_empty() else fallback)
	for number: int in _ids.size():
		out[number] = firsts[_record_of[number]]
	return out


func fingerprint_of(id: String) -> String:
	var number: int = _numbers.get(id, NONE)
	var text: int = _text_of[number * TEXT_COLUMNS + FINGERPRINT] if number >= 0 else NONE
	return _text(text) if text >= 0 else ""


func exits(id: String) -> Dictionary:
	var number: int = _numbers.get(id, NONE)
	return _sets[_set_of[number]] if number >= 0 else NO_RECORD


func exits_at(number: int) -> Dictionary:
	return _sets[_set_of[number]]


func exit_of(id: String, direction: String) -> Dictionary:
	var number: int = _numbers.get(id, NONE)
	return _sets[_set_of[number]].get(direction, NO_RECORD) if number >= 0 else NO_RECORD


func outgoing(id: String, direction: String) -> Array[String]:
	var out: Array[String] = []
	var number: int = _numbers.get(id, NONE)
	if number < 0:
		return out
	var span: int = _spans[_set_of[number]].get(direction, 0)
	var slot: int = _first_target[number] + (span >> START_AT)
	for at: int in range(slot, slot + ((span >> COUNT_AT) & COUNT_MASK)):
		var target: int = _targets[at]
		out.append(_ids[target] if target >= 0 else _absent[-target - 1])
	return out


func leads(id: String, direction: String) -> Array[String]:
	var out: Array[String] = []
	var number: int = _numbers.get(id, NONE)
	if number < 0:
		return out
	var span: int = _spans[_set_of[number]].get(direction, 0)
	if span & LEADS == 0:
		return out
	var slot: int = _first_target[number] + (span >> START_AT)
	for at: int in range(slot, slot + ((span >> COUNT_AT) & COUNT_MASK)):
		var target: int = _targets[at]
		if target >= 0:
			out.append(_ids[target])
		elif _numbers.has(_absent[-target - 1]):
			out.append(_absent[-target - 1])
	return out


func leads_at(number: int, direction: String) -> PackedInt32Array:
	var span: int = _spans[_set_of[number]].get(direction, 0)
	if span & LEADS == 0:
		return PackedInt32Array()
	var slot: int = _first_target[number] + (span >> START_AT)
	var out: PackedInt32Array = _targets.slice(slot, slot + ((span >> COUNT_AT) & COUNT_MASK))
	if _absent.is_empty():
		return out
	var known: PackedInt32Array = []
	for target: int in out:
		var there: int = target if target >= 0 else number_of(_absent[-target - 1])
		if there >= 0:
			known.append(there)
	return known


func exit_record(id: String, direction: String) -> Dictionary:
	var shape: Dictionary = exit_of(id, direction)
	if shape.is_empty():
		return {}
	var out: Dictionary = shape.duplicate(true)
	out["outgoing"] = Array(outgoing(id, direction))
	return out


func record(id: String) -> Dictionary:
	var number: int = _numbers.get(id, NONE)
	if number < 0:
		return {}
	var fields: Dictionary = _records[_record_of[number]].duplicate(true)
	for key: String in LONG_KEYS:
		if not fields.has(key) and has_field(id, key):
			fields[key] = [field(id, key)]
	var ways: Dictionary = {}
	for direction: String in exits(id):
		ways[direction] = exit_record(id, direction)
	var attributes: Dictionary = {}
	if not fingerprint_of(id).is_empty():
		attributes["fingerprint"] = fingerprint_of(id)
	return {"room_id": id, "server_id": _servers[number], "name": name_at(number), "map_position_enu": position(id),
		"attributes": attributes, "fields": fields, "exits": ways}


func records() -> Dictionary:
	var out: Dictionary = {}
	for id: String in _ids:
		out[id] = record(id)
	return out


func add(room: Dictionary) -> void:
	if not _writable():
		return
	var id: String = room["room_id"]
	assert(not _numbers.has(id), "a room is added once: " + id)
	var number: int = _ids.size()
	_numbers[id] = number
	_ids.append(id)
	var server: String = room.get("server_id", "")
	_servers.append(server)
	if not server.is_empty():
		_of_server[server] = number
	var at: Array = room["map_position_enu"]
	var cell := Vector3i(at[0], at[1], at[2])
	_places.append(Vector3(cell))
	_stand(number, cell)
	_name_of.append(_name_number(str(room.get("name", ""))))
	var texts := PackedInt32Array([NONE, NONE, NONE, NONE])
	var short: Dictionary = {}
	var fields: Dictionary = room.get("fields", {})
	for key: String in fields:
		var held: Array = fields[key]
		var long: int = LONG_KEYS.find(key)
		if long >= 0 and held.size() == 1:
			texts[long] = _text_number(str(held[0]))
		else:
			short[key] = held
	var told: String = str((room.get("attributes", {}) as Dictionary).get("fingerprint", ""))
	if not told.is_empty():
		texts[FINGERPRINT] = _text_number(told)
	_text_of.append_array(texts)
	_record_of.append(_record_number(short))
	_set_of.append(NONE)
	_first_target.append(_targets.size())
	_write_exits(number, room.get("exits", {}))
	revision += 1


func set_exit(id: String, direction: String, entry: Dictionary) -> void:
	if not _writable():
		return
	var ways: Dictionary = _ways(id)
	ways[direction] = entry
	_write_exits(_numbers[id], ways)
	revision += 1


func change_exit(id: String, direction: String, changes: Dictionary) -> void:
	var entry: Dictionary = exit_record(id, direction)
	entry.merge(changes, true)
	set_exit(id, direction, entry)


func drop_exit(id: String, direction: String) -> void:
	if not _writable():
		return
	var ways: Dictionary = _ways(id)
	ways.erase(direction)
	_write_exits(_numbers[id], ways)
	revision += 1


func set_field(id: String, key: String, held: Array) -> void:
	_change_field(id, key, held)


func drop_field(id: String, key: String) -> void:
	_change_field(id, key, null)


func set_name_of(id: String, name: String) -> void:
	if _writable():
		_name_of[_numbers[id]] = _name_number(name)
		revision += 1


func set_server(id: String, server: String) -> void:
	if not _writable():
		return
	var number: int = _numbers[id]
	if _of_server.get(_servers[number], NONE) == number:
		_of_server.erase(_servers[number])
	_servers[number] = server
	if not server.is_empty():
		_of_server[server] = number
	revision += 1


func settle() -> void:
	var missing: PackedStringArray = []
	var renumbered: PackedInt32Array = []
	for id: String in _absent:
		if _numbers.has(id):
			renumbered.append(_numbers[id])
		else:
			missing.append(id)
			renumbered.append(-missing.size())
	for at: int in _targets.size():
		if _targets[at] < 0:
			_targets[at] = renumbered[-_targets[at] - 1]
	_absent = missing
	_absent_number.clear()
	for at: int in missing.size():
		_absent_number[missing[at]] = -at - 1


func seal() -> void:
	_sealed = true
	forget_pools()


func is_sealed() -> bool:
	return _sealed


func pack() -> Dictionary:
	return {"ids": _ids, "servers": _servers, "places": _places, "names": _names, "name_of": _name_of, "records": _records,
		"record_of": _record_of, "shapes": _shapes, "set_ways": _set_ways, "set_shapes": _set_shapes, "set_counts": _set_counts,
		"set_of": _set_of, "first_target": _first_target, "targets": _targets, "absent": _absent, "text_bytes": _text_bytes, "text_starts": _text_starts,
		"text_of": _text_of}


static func manifest_part(text: String, name: String) -> Dictionary:
	var start: int = text.find("\n \"%s\": {" % name)
	var end: int = text.find("\n }", start) if start >= 0 else -1
	if end < 0:
		return {}
	var from: int = text.find("{", start)
	var json := JSON.new()
	if json.parse(text.substr(from, end + 3 - from)) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func not_of_seed(path: String, manifest: String, seed_sum: String) -> String:
	var text: String = FileAccess.get_file_as_string(manifest) if FileAccess.file_exists(manifest) else ""
	var map_sum: Variant = manifest_part(text, "inputs").get("arg:map")
	var written: Variant = manifest_part(text, "outputs").get(BakeFolder.MAP_TABLE)
	if not map_sum is String or not written is Dictionary:
		return "%s is missing or damaged" % manifest
	if map_sum != seed_sum:
		return "%s says it was baked from another seed" % manifest
	if (written as Dictionary).get("sha256") != FileAccess.get_sha256(path):
		return "it is not the file %s records" % manifest
	return ""


func take_file(path: String, manifest: String, seed_sum: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var refusal: String = not_of_seed(path, manifest, seed_sum)
	if not refusal.is_empty():
		print("%s is not taken, the seed's text is read: %s" % [path, refusal])
		return {}
	var file: CompressedFile = CompressedFile.read(path)
	if not file.error.is_empty():
		push_error("%s %s: the next bake's step 8m writes it" % [path, file.error])
		return {}
	var parts: Array = file.value if file.value is Array else NO_VALUES
	var held: Variant = parts[0] if not parts.is_empty() else null
	if not held is Dictionary or (held as Dictionary).get("format") != FORMAT:
		push_error("%s is no room table: the next bake's step 8m writes it" % path)
		return {}
	var head: Dictionary = held
	if head.get("version") != VERSION:
		return {}
	var columns: Variant = parts[1] if parts.size() > 1 else null
	if not head.has_all(HEAD_KEYS) or not columns is Dictionary or not _same_kinds(columns, pack()):
		push_error("%s is a damaged room table: the next bake's step 8m writes it" % path)
		return {}
	take(columns)
	return head


static func _same_kinds(columns: Dictionary, wanted: Dictionary) -> bool:
	for name: String in wanted:
		if typeof(columns.get(name)) != typeof(wanted[name]):
			return false
	return true


func take(held: Dictionary) -> void:
	assert(is_empty() and not _sealed, "a packed table is taken into an empty one")
	_ids = held["ids"]
	_servers = held["servers"]
	_places = held["places"]
	_names = held["names"]
	_name_of = held["name_of"]
	_records.assign(held["records"])
	_record_of = held["record_of"]
	_shapes.assign(held["shapes"])
	_set_of = held["set_of"]
	_first_target = held["first_target"]
	_targets = held["targets"]
	_absent = held["absent"]
	_text_bytes = held["text_bytes"]
	_text_starts = held["text_starts"]
	_text_of = held["text_of"]
	for at: int in _absent.size():
		_absent_number[_absent[at]] = -at - 1
	for shared: Dictionary in _records + _shapes:
		_freeze(shared)
	var ways: Array = held["set_ways"]
	var shapes: Array = held["set_shapes"]
	var counts: Array = held["set_counts"]
	for at: int in ways.size():
		_keep_set(ways[at], shapes[at], counts[at])
	for number: int in _ids.size():
		_numbers[_ids[number]] = number
		if not _servers[number].is_empty():
			_of_server[_servers[number]] = number
		_stand(number, Vector3i(_places[number]))
	revision += 1


func forget_pools() -> void:
	_known.clear()


func _stand(number: int, cell: Vector3i) -> void:
	var there: Array = rooms_at(cell).duplicate()
	there.append(_ids[number])
	there.make_read_only()
	_in_cell[cell] = there


static func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for inner: Variant in (value as Dictionary).values():
			_freeze(inner)
		(value as Dictionary).make_read_only()
	elif value is Array:
		(value as Array).make_read_only()


func _text(number: int) -> String:
	return _text_bytes.slice(_text_starts[number], _text_starts[number + 1]).get_string_from_utf8()


func _writable() -> bool:
	if _sealed:
		push_error("The room table is sealed: a room of it is not changed")
	return not _sealed


func _ways(id: String) -> Dictionary:
	var out: Dictionary = {}
	for direction: String in exits(id):
		out[direction] = exit_record(id, direction)
	return out


func _change_field(id: String, key: String, held: Variant) -> void:
	if not _writable():
		return
	var number: int = _numbers[id]
	var short: Dictionary = _records[_record_of[number]].duplicate()
	short.erase(key)
	var long: int = LONG_KEYS.find(key)
	if long >= 0:
		_text_of[number * TEXT_COLUMNS + long] = NONE
	if held is Array:
		if long >= 0 and (held as Array).size() == 1:
			_text_of[number * TEXT_COLUMNS + long] = _text_number(str(held[0]))
		else:
			short[key] = held
	_record_of[number] = _record_number(short)
	revision += 1


func _pool(name: String) -> Dictionary:
	if _known.is_empty():
		_known = {"names": {}, "texts": {}, "records": {}, "shapes": {}, "sets": {}}
		for at: int in _names.size():
			_known["names"][_names[at]] = at
		for at: int in _text_starts.size() - 1:
			_known["texts"][_text(at)] = at
		for at: int in _records.size():
			_known["records"][_record_key(_records[at])] = at
		for at: int in _shapes.size():
			_known["shapes"][_shape_key(_shapes[at])] = at
		for at: int in _set_ways.size():
			_known["sets"][_set_key(_set_ways[at], _set_shapes[at], _set_counts[at])] = at
	return _known[name]


func _name_number(name: String) -> int:
	var pool: Dictionary = _pool("names")
	if not pool.has(name):
		pool[name] = _names.size()
		_names.append(name)
	return pool[name]


func _text_number(text: String) -> int:
	var pool: Dictionary = _pool("texts")
	if not pool.has(text):
		pool[text] = _text_starts.size() - 1
		_text_bytes.append_array(text.to_utf8_buffer())
		_text_starts.append(_text_bytes.size())
	return pool[text]


static func _record_key(fields: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in fields:
		parts.append(key)
		parts.append(UNIT.join(PackedStringArray(fields[key])))
	return GROUP.join(parts)


func _record_number(fields: Dictionary) -> int:
	var pool: Dictionary = _pool("records")
	var key: String = _record_key(fields)
	if not pool.has(key):
		pool[key] = _records.size()
		var kept: Dictionary = {}
		for name: String in fields:
			kept[name] = (fields[name] as Array).map(func(held: Variant) -> String: return str(held))
		_freeze(kept)
		_records.append(kept)
	return pool[key]


static func _shape_key(entry: Dictionary) -> String:
	var fields: Dictionary = entry.get("fields", NO_RECORD)
	return GROUP.join(PackedStringArray([UNIT.join(PackedStringArray(entry.get("flags", NO_VALUES))),
		UNIT.join(PackedStringArray(entry.get("door_flags", NO_VALUES))), str(entry.get("door_name", "")),
		"" if fields.is_empty() else _record_key(fields), "1" if entry.get(ExitRule.MAP_DOOR, false) else ""]))


func _shape_number(entry: Dictionary) -> int:
	var pool: Dictionary = _pool("shapes")
	var key: String = _shape_key(entry)
	if not pool.has(key):
		pool[key] = _shapes.size()
		var shape: Dictionary = {"door_name": str(entry.get("door_name", "")), "flags": (entry.get("flags", NO_VALUES) as Array).duplicate(),
			"door_flags": (entry.get("door_flags", NO_VALUES) as Array).duplicate(), "fields": (entry.get("fields", NO_RECORD) as Dictionary).duplicate(true)}
		if entry.get(ExitRule.MAP_DOOR, false):
			shape[ExitRule.MAP_DOOR] = true
		_freeze(shape)
		_shapes.append(shape)
	return pool[key]


static func _set_key(ways: PackedStringArray, shapes: PackedInt32Array, counts: PackedInt32Array) -> String:
	var parts: PackedStringArray = []
	for at: int in ways.size():
		parts.append(ways[at])
		parts.append(str(shapes[at]))
		parts.append(str(counts[at]))
	return GROUP.join(parts)


func _write_exits(number: int, ways: Dictionary) -> void:
	var directions := PackedStringArray(ways.keys())
	var shapes: PackedInt32Array = []
	var counts: PackedInt32Array = []
	var found: PackedInt32Array = []
	for direction: String in directions:
		var entry: Dictionary = ways[direction]
		var to: Array = entry.get("outgoing", NO_VALUES)
		shapes.append(_shape_number(entry))
		counts.append(to.size())
		for target: Variant in to:
			found.append(_target_number(str(target)))
	var pool: Dictionary = _pool("sets")
	var key: String = _set_key(directions, shapes, counts)
	if not pool.has(key):
		pool[key] = _sets.size()
		_keep_set(directions, shapes, counts)
	var before: int = _target_count(_set_of[number])
	_set_of[number] = pool[key]
	if found.size() > before:
		_first_target[number] = _targets.size()
		_targets.append_array(found)
		return
	for at: int in found.size():
		_targets[_first_target[number] + at] = found[at]


func _target_count(exit_set: int) -> int:
	var found: int = 0
	if exit_set >= 0:
		for count: int in _set_counts[exit_set]:
			found += count
	return found


func _keep_set(ways: PackedStringArray, shapes: PackedInt32Array, counts: PackedInt32Array) -> void:
	var held: Dictionary = {}
	var spans: Dictionary = {}
	var start: int = 0
	for at: int in ways.size():
		var shape: Dictionary = _shapes[shapes[at]]
		held[ways[at]] = shape
		spans[ways[at]] = (start << START_AT) | (counts[at] << COUNT_AT) | (LEADS if ExitRule.exit_of(shape) else 0)
		start += counts[at]
	held.make_read_only()
	spans.make_read_only()
	_sets.append(held)
	_spans.append(spans)
	_set_ways.append(ways)
	_set_shapes.append(shapes)
	_set_counts.append(counts)


func _target_number(id: String) -> int:
	if _numbers.has(id):
		return _numbers[id]
	if not _absent_number.has(id):
		_absent_number[id] = -_absent.size() - 1
		_absent.append(id)
	return _absent_number[id]
