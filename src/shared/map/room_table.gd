class_name RoomTable
extends RefCounted
const LapSpy_room_table = preload("res://tools/lap_spy.gd")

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
	LapSpy_room_table.lap("room_table:52")
	return _numbers.has(id)


func size() -> int:
	LapSpy_room_table.lap("room_table:56")
	return _ids.size()


func is_empty() -> bool:
	LapSpy_room_table.lap("room_table:60")
	return _ids.is_empty()


func order_bytes() -> PackedByteArray:
	LapSpy_room_table.lap("room_table:64")
	return var_to_bytes(_ids)


func ids() -> Array[String]:
	LapSpy_room_table.lap("room_table:68")
	var out: Array[String] = []
	LapSpy_room_table.lap("room_table:69")
	out.assign(_ids)
	LapSpy_room_table.lap("room_table:70")
	return out


func number_of(id: String) -> int:
	LapSpy_room_table.lap("room_table:74")
	return _numbers.get(id, NONE)


func id_at(number: int) -> String:
	LapSpy_room_table.lap("room_table:78")
	return _ids[number]


func name_of(id: String) -> String:
	LapSpy_room_table.lap("room_table:82")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:83")
	return _names[_name_of[number]] if number >= 0 else ""


func name_at(number: int) -> String:
	LapSpy_room_table.lap("room_table:87")
	return _names[_name_of[number]]


func server_of(id: String) -> String:
	LapSpy_room_table.lap("room_table:91")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:92")
	return _servers[number] if number >= 0 else ""


func server_at(number: int) -> String:
	LapSpy_room_table.lap("room_table:96")
	return _servers[number]


func by_server(server: String) -> String:
	LapSpy_room_table.lap("room_table:100")
	var number: int = _of_server.get(server, NONE)
	LapSpy_room_table.lap("room_table:101")
	return _ids[number] if number >= 0 else ""


func has_server(server: String) -> bool:
	LapSpy_room_table.lap("room_table:105")
	return _of_server.has(server)


func servers() -> Array[String]:
	LapSpy_room_table.lap("room_table:109")
	var out: Array[String] = []
	LapSpy_room_table.lap("room_table:110")
	out.assign(_of_server.keys())
	LapSpy_room_table.lap("room_table:111")
	return out


func coordinate(id: String) -> Vector3i:
	LapSpy_room_table.lap("room_table:115")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:116")
	return Vector3i(_places[number]) if number >= 0 else Vector3i.ZERO


func coordinate_at(number: int) -> Vector3i:
	LapSpy_room_table.lap("room_table:120")
	return Vector3i(_places[number])


func position(id: String) -> Array[int]:
	LapSpy_room_table.lap("room_table:124")
	var at: Vector3i = coordinate(id)
	LapSpy_room_table.lap("room_table:125")
	return [at.x, at.y, at.z]


func has_cell(cell: Vector3i) -> bool:
	LapSpy_room_table.lap("room_table:129")
	return _in_cell.has(cell)


func cell_count() -> int:
	LapSpy_room_table.lap("room_table:133")
	return _in_cell.size()


func cells() -> Array[Vector3i]:
	LapSpy_room_table.lap("room_table:137")
	var out: Array[Vector3i] = []
	LapSpy_room_table.lap("room_table:138")
	out.assign(_in_cell.keys())
	LapSpy_room_table.lap("room_table:139")
	return out


func rooms_at(cell: Vector3i) -> Array:
	LapSpy_room_table.lap("room_table:143")
	return _in_cell.get(cell, NO_ROOMS)


func first_at(cell: Vector3i) -> String:
	LapSpy_room_table.lap("room_table:147")
	var there: Array = rooms_at(cell)
	LapSpy_room_table.lap("room_table:148")
	return there[0] if not there.is_empty() else ""


func number_at_cell(cell: Vector3i) -> int:
	LapSpy_room_table.lap("room_table:152")
	var first: String = first_at(cell)
	LapSpy_room_table.lap("room_table:153")
	return number_of(first) if not first.is_empty() else NONE


func cell_index() -> Dictionary[Vector3i, Array]:
	LapSpy_room_table.lap("room_table:157")
	return _in_cell.duplicate()


func has_field(id: String, key: String) -> bool:
	LapSpy_room_table.lap("room_table:161")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:162")
	if number < 0:
		LapSpy_room_table.lap("room_table:163")
		return false
	LapSpy_room_table.lap("room_table:164")
	var long: int = LONG_KEYS.find(key)
	LapSpy_room_table.lap("room_table:165")
	return (long >= 0 and _text_of[number * TEXT_COLUMNS + long] >= 0) or _records[_record_of[number]].has(key)


func values(id: String, key: String) -> Array:
	LapSpy_room_table.lap("room_table:169")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:170")
	return values_at(number, key) if number >= 0 else NO_VALUES


func values_at(number: int, key: String) -> Array:
	LapSpy_room_table.lap("room_table:174")
	var record: Dictionary = _records[_record_of[number]]
	LapSpy_room_table.lap("room_table:175")
	if record.has(key):
		LapSpy_room_table.lap("room_table:176")
		return record[key]
	LapSpy_room_table.lap("room_table:177")
	var long: int = LONG_KEYS.find(key)
	LapSpy_room_table.lap("room_table:178")
	var text: int = _text_of[number * TEXT_COLUMNS + long] if long >= 0 else NONE
	LapSpy_room_table.lap("room_table:179")
	return [_text(text)] if text >= 0 else NO_VALUES


func field(id: String, key: String, fallback: String = "") -> String:
	LapSpy_room_table.lap("room_table:183")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:184")
	if number < 0:
		LapSpy_room_table.lap("room_table:185")
		return fallback
	LapSpy_room_table.lap("room_table:186")
	var held: Variant = _records[_record_of[number]].get(key)
	LapSpy_room_table.lap("room_table:187")
	if held != null:
		LapSpy_room_table.lap("room_table:188")
		return held[0] if not (held as Array).is_empty() else fallback
	LapSpy_room_table.lap("room_table:189")
	var long: int = LONG_KEYS.find(key)
	LapSpy_room_table.lap("room_table:190")
	var text: int = _text_of[number * TEXT_COLUMNS + long] if long >= 0 else NONE
	LapSpy_room_table.lap("room_table:191")
	return _text(text) if text >= 0 else fallback


func column(key: String, fallback: String = "") -> PackedStringArray:
	LapSpy_room_table.lap("room_table:195")
	var out: PackedStringArray = []
	LapSpy_room_table.lap("room_table:196")
	out.resize(_ids.size())
	LapSpy_room_table.lap("room_table:197")
	if key in LONG_KEYS:
		LapSpy_room_table.lap("room_table:198")
		for number: int in _ids.size():
			LapSpy_room_table.lap("room_table:199")
			var held: Array = values_at(number, key)
			LapSpy_room_table.lap("room_table:200")
			out[number] = held[0] if not held.is_empty() else fallback
		LapSpy_room_table.lap("room_table:201")
		return out
	LapSpy_room_table.lap("room_table:202")
	var firsts: PackedStringArray = []
	LapSpy_room_table.lap("room_table:203")
	for record: Dictionary in _records:
		LapSpy_room_table.lap("room_table:204")
		var held: Array = record.get(key, NO_VALUES)
		LapSpy_room_table.lap("room_table:205")
		firsts.append(str(held[0]) if not held.is_empty() else fallback)
	LapSpy_room_table.lap("room_table:206")
	for number: int in _ids.size():
		LapSpy_room_table.lap("room_table:207")
		out[number] = firsts[_record_of[number]]
	LapSpy_room_table.lap("room_table:208")
	return out


func fingerprint_of(id: String) -> String:
	LapSpy_room_table.lap("room_table:212")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:213")
	var text: int = _text_of[number * TEXT_COLUMNS + FINGERPRINT] if number >= 0 else NONE
	LapSpy_room_table.lap("room_table:214")
	return _text(text) if text >= 0 else ""


func exits(id: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:218")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:219")
	return _sets[_set_of[number]] if number >= 0 else NO_RECORD


func exits_at(number: int) -> Dictionary:
	LapSpy_room_table.lap("room_table:223")
	return _sets[_set_of[number]]


func exit_of(id: String, direction: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:227")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:228")
	return _sets[_set_of[number]].get(direction, NO_RECORD) if number >= 0 else NO_RECORD


func outgoing(id: String, direction: String) -> Array[String]:
	LapSpy_room_table.lap("room_table:232")
	var out: Array[String] = []
	LapSpy_room_table.lap("room_table:233")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:234")
	if number < 0:
		LapSpy_room_table.lap("room_table:235")
		return out
	LapSpy_room_table.lap("room_table:236")
	var span: int = _spans[_set_of[number]].get(direction, 0)
	LapSpy_room_table.lap("room_table:237")
	var slot: int = _first_target[number] + (span >> START_AT)
	LapSpy_room_table.lap("room_table:238")
	for at: int in range(slot, slot + ((span >> COUNT_AT) & COUNT_MASK)):
		LapSpy_room_table.lap("room_table:239")
		var target: int = _targets[at]
		LapSpy_room_table.lap("room_table:240")
		out.append(_ids[target] if target >= 0 else _absent[-target - 1])
	LapSpy_room_table.lap("room_table:241")
	return out


func leads(id: String, direction: String) -> Array[String]:
	LapSpy_room_table.lap("room_table:245")
	var out: Array[String] = []
	LapSpy_room_table.lap("room_table:246")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:247")
	if number < 0:
		LapSpy_room_table.lap("room_table:248")
		return out
	LapSpy_room_table.lap("room_table:249")
	var span: int = _spans[_set_of[number]].get(direction, 0)
	LapSpy_room_table.lap("room_table:250")
	if span & LEADS == 0:
		LapSpy_room_table.lap("room_table:251")
		return out
	LapSpy_room_table.lap("room_table:252")
	var slot: int = _first_target[number] + (span >> START_AT)
	LapSpy_room_table.lap("room_table:253")
	for at: int in range(slot, slot + ((span >> COUNT_AT) & COUNT_MASK)):
		LapSpy_room_table.lap("room_table:254")
		var target: int = _targets[at]
		LapSpy_room_table.lap("room_table:255")
		if target >= 0:
			LapSpy_room_table.lap("room_table:256")
			out.append(_ids[target])
		elif _numbers.has(_absent[-target - 1]):
			LapSpy_room_table.lap("room_table:258")
			out.append(_absent[-target - 1])
	LapSpy_room_table.lap("room_table:259")
	return out


func leads_at(number: int, direction: String) -> PackedInt32Array:
	LapSpy_room_table.lap("room_table:263")
	var span: int = _spans[_set_of[number]].get(direction, 0)
	LapSpy_room_table.lap("room_table:264")
	if span & LEADS == 0:
		LapSpy_room_table.lap("room_table:265")
		return PackedInt32Array()
	LapSpy_room_table.lap("room_table:266")
	var slot: int = _first_target[number] + (span >> START_AT)
	LapSpy_room_table.lap("room_table:267")
	var out: PackedInt32Array = _targets.slice(slot, slot + ((span >> COUNT_AT) & COUNT_MASK))
	LapSpy_room_table.lap("room_table:268")
	if _absent.is_empty():
		LapSpy_room_table.lap("room_table:269")
		return out
	LapSpy_room_table.lap("room_table:270")
	var known: PackedInt32Array = []
	LapSpy_room_table.lap("room_table:271")
	for target: int in out:
		LapSpy_room_table.lap("room_table:272")
		var there: int = target if target >= 0 else number_of(_absent[-target - 1])
		LapSpy_room_table.lap("room_table:273")
		if there >= 0:
			LapSpy_room_table.lap("room_table:274")
			known.append(there)
	LapSpy_room_table.lap("room_table:275")
	return known


func exit_record(id: String, direction: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:279")
	var shape: Dictionary = exit_of(id, direction)
	LapSpy_room_table.lap("room_table:280")
	if shape.is_empty():
		LapSpy_room_table.lap("room_table:281")
		return {}
	LapSpy_room_table.lap("room_table:282")
	var out: Dictionary = shape.duplicate(true)
	LapSpy_room_table.lap("room_table:283")
	out["outgoing"] = Array(outgoing(id, direction))
	LapSpy_room_table.lap("room_table:284")
	return out


func record(id: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:288")
	var number: int = _numbers.get(id, NONE)
	LapSpy_room_table.lap("room_table:289")
	if number < 0:
		LapSpy_room_table.lap("room_table:290")
		return {}
	LapSpy_room_table.lap("room_table:291")
	var fields: Dictionary = _records[_record_of[number]].duplicate(true)
	LapSpy_room_table.lap("room_table:292")
	for key: String in LONG_KEYS:
		LapSpy_room_table.lap("room_table:293")
		if not fields.has(key) and has_field(id, key):
			LapSpy_room_table.lap("room_table:294")
			fields[key] = [field(id, key)]
	LapSpy_room_table.lap("room_table:295")
	var ways: Dictionary = {}
	LapSpy_room_table.lap("room_table:296")
	for direction: String in exits(id):
		LapSpy_room_table.lap("room_table:297")
		ways[direction] = exit_record(id, direction)
	LapSpy_room_table.lap("room_table:298")
	var attributes: Dictionary = {}
	LapSpy_room_table.lap("room_table:299")
	if not fingerprint_of(id).is_empty():
		LapSpy_room_table.lap("room_table:300")
		attributes["fingerprint"] = fingerprint_of(id)
	LapSpy_room_table.lap("room_table:301")
	return {"room_id": id, "server_id": _servers[number], "name": name_at(number), "map_position_enu": position(id),
		"attributes": attributes, "fields": fields, "exits": ways}


func records() -> Dictionary:
	LapSpy_room_table.lap("room_table:306")
	var out: Dictionary = {}
	LapSpy_room_table.lap("room_table:307")
	for id: String in _ids:
		LapSpy_room_table.lap("room_table:308")
		out[id] = record(id)
	LapSpy_room_table.lap("room_table:309")
	return out


func add(room: Dictionary) -> void:
	LapSpy_room_table.lap("room_table:313")
	if not _writable():
		LapSpy_room_table.lap("room_table:314")
		return
	LapSpy_room_table.lap("room_table:315")
	var id: String = room["room_id"]
	LapSpy_room_table.lap("room_table:316")
	assert(not _numbers.has(id), "a room is added once: " + id)
	LapSpy_room_table.lap("room_table:317")
	var number: int = _ids.size()
	LapSpy_room_table.lap("room_table:318")
	_numbers[id] = number
	LapSpy_room_table.lap("room_table:319")
	_ids.append(id)
	LapSpy_room_table.lap("room_table:320")
	var server: String = room.get("server_id", "")
	LapSpy_room_table.lap("room_table:321")
	_servers.append(server)
	LapSpy_room_table.lap("room_table:322")
	if not server.is_empty():
		LapSpy_room_table.lap("room_table:323")
		_of_server[server] = number
	LapSpy_room_table.lap("room_table:324")
	var at: Array = room["map_position_enu"]
	LapSpy_room_table.lap("room_table:325")
	var cell := Vector3i(at[0], at[1], at[2])
	LapSpy_room_table.lap("room_table:326")
	_places.append(Vector3(cell))
	LapSpy_room_table.lap("room_table:327")
	_stand(number, cell)
	LapSpy_room_table.lap("room_table:328")
	_name_of.append(_name_number(str(room.get("name", ""))))
	LapSpy_room_table.lap("room_table:329")
	var texts := PackedInt32Array([NONE, NONE, NONE, NONE])
	LapSpy_room_table.lap("room_table:330")
	var short: Dictionary = {}
	LapSpy_room_table.lap("room_table:331")
	var fields: Dictionary = room.get("fields", {})
	LapSpy_room_table.lap("room_table:332")
	for key: String in fields:
		LapSpy_room_table.lap("room_table:333")
		var held: Array = fields[key]
		LapSpy_room_table.lap("room_table:334")
		var long: int = LONG_KEYS.find(key)
		LapSpy_room_table.lap("room_table:335")
		if long >= 0 and held.size() == 1:
			LapSpy_room_table.lap("room_table:336")
			texts[long] = _text_number(str(held[0]))
		else:
			LapSpy_room_table.lap("room_table:338")
			short[key] = held
	LapSpy_room_table.lap("room_table:339")
	var told: String = str((room.get("attributes", {}) as Dictionary).get("fingerprint", ""))
	LapSpy_room_table.lap("room_table:340")
	if not told.is_empty():
		LapSpy_room_table.lap("room_table:341")
		texts[FINGERPRINT] = _text_number(told)
	LapSpy_room_table.lap("room_table:342")
	_text_of.append_array(texts)
	LapSpy_room_table.lap("room_table:343")
	_record_of.append(_record_number(short))
	LapSpy_room_table.lap("room_table:344")
	_set_of.append(NONE)
	LapSpy_room_table.lap("room_table:345")
	_first_target.append(_targets.size())
	LapSpy_room_table.lap("room_table:346")
	_write_exits(number, room.get("exits", {}))
	LapSpy_room_table.lap("room_table:347")
	revision += 1


func set_exit(id: String, direction: String, entry: Dictionary) -> void:
	LapSpy_room_table.lap("room_table:351")
	if not _writable():
		LapSpy_room_table.lap("room_table:352")
		return
	LapSpy_room_table.lap("room_table:353")
	var ways: Dictionary = _ways(id)
	LapSpy_room_table.lap("room_table:354")
	ways[direction] = entry
	LapSpy_room_table.lap("room_table:355")
	_write_exits(_numbers[id], ways)
	LapSpy_room_table.lap("room_table:356")
	revision += 1


func change_exit(id: String, direction: String, changes: Dictionary) -> void:
	LapSpy_room_table.lap("room_table:360")
	var entry: Dictionary = exit_record(id, direction)
	LapSpy_room_table.lap("room_table:361")
	entry.merge(changes, true)
	LapSpy_room_table.lap("room_table:362")
	set_exit(id, direction, entry)


func drop_exit(id: String, direction: String) -> void:
	LapSpy_room_table.lap("room_table:366")
	if not _writable():
		LapSpy_room_table.lap("room_table:367")
		return
	LapSpy_room_table.lap("room_table:368")
	var ways: Dictionary = _ways(id)
	LapSpy_room_table.lap("room_table:369")
	ways.erase(direction)
	LapSpy_room_table.lap("room_table:370")
	_write_exits(_numbers[id], ways)
	LapSpy_room_table.lap("room_table:371")
	revision += 1


func set_field(id: String, key: String, held: Array) -> void:
	LapSpy_room_table.lap("room_table:375")
	_change_field(id, key, held)


func drop_field(id: String, key: String) -> void:
	LapSpy_room_table.lap("room_table:379")
	_change_field(id, key, null)


func set_name_of(id: String, name: String) -> void:
	LapSpy_room_table.lap("room_table:383")
	if _writable():
		LapSpy_room_table.lap("room_table:384")
		_name_of[_numbers[id]] = _name_number(name)
		LapSpy_room_table.lap("room_table:385")
		revision += 1


func set_server(id: String, server: String) -> void:
	LapSpy_room_table.lap("room_table:389")
	if not _writable():
		LapSpy_room_table.lap("room_table:390")
		return
	LapSpy_room_table.lap("room_table:391")
	var number: int = _numbers[id]
	LapSpy_room_table.lap("room_table:392")
	if _of_server.get(_servers[number], NONE) == number:
		LapSpy_room_table.lap("room_table:393")
		_of_server.erase(_servers[number])
	LapSpy_room_table.lap("room_table:394")
	_servers[number] = server
	LapSpy_room_table.lap("room_table:395")
	if not server.is_empty():
		LapSpy_room_table.lap("room_table:396")
		_of_server[server] = number
	LapSpy_room_table.lap("room_table:397")
	revision += 1


func settle() -> void:
	LapSpy_room_table.lap("room_table:401")
	var missing: PackedStringArray = []
	LapSpy_room_table.lap("room_table:402")
	var renumbered: PackedInt32Array = []
	LapSpy_room_table.lap("room_table:403")
	for id: String in _absent:
		LapSpy_room_table.lap("room_table:404")
		if _numbers.has(id):
			LapSpy_room_table.lap("room_table:405")
			renumbered.append(_numbers[id])
		else:
			LapSpy_room_table.lap("room_table:407")
			missing.append(id)
			LapSpy_room_table.lap("room_table:408")
			renumbered.append(-missing.size())
	LapSpy_room_table.lap("room_table:409")
	for at: int in _targets.size():
		LapSpy_room_table.lap("room_table:410")
		if _targets[at] < 0:
			LapSpy_room_table.lap("room_table:411")
			_targets[at] = renumbered[-_targets[at] - 1]
	LapSpy_room_table.lap("room_table:412")
	_absent = missing
	LapSpy_room_table.lap("room_table:413")
	_absent_number.clear()
	LapSpy_room_table.lap("room_table:414")
	for at: int in missing.size():
		LapSpy_room_table.lap("room_table:415")
		_absent_number[missing[at]] = -at - 1


func seal() -> void:
	LapSpy_room_table.lap("room_table:419")
	_sealed = true
	LapSpy_room_table.lap("room_table:420")
	forget_pools()


func is_sealed() -> bool:
	LapSpy_room_table.lap("room_table:424")
	return _sealed


func pack() -> Dictionary:
	LapSpy_room_table.lap("room_table:428")
	return {"ids": _ids, "servers": _servers, "places": _places, "names": _names, "name_of": _name_of, "records": _records,
		"record_of": _record_of, "shapes": _shapes, "set_ways": _set_ways, "set_shapes": _set_shapes, "set_counts": _set_counts,
		"set_of": _set_of, "first_target": _first_target, "targets": _targets, "absent": _absent, "text_bytes": _text_bytes, "text_starts": _text_starts,
		"text_of": _text_of}


static func manifest_part(text: String, name: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:435")
	var start: int = text.find("\n \"%s\": {" % name)
	LapSpy_room_table.lap("room_table:436")
	var end: int = text.find("\n }", start) if start >= 0 else -1
	LapSpy_room_table.lap("room_table:437")
	if end < 0:
		LapSpy_room_table.lap("room_table:438")
		return {}
	LapSpy_room_table.lap("room_table:439")
	var from: int = text.find("{", start)
	LapSpy_room_table.lap("room_table:440")
	var json := JSON.new()
	LapSpy_room_table.lap("room_table:441")
	if json.parse(text.substr(from, end + 3 - from)) != OK or not json.data is Dictionary:
		LapSpy_room_table.lap("room_table:442")
		return {}
	LapSpy_room_table.lap("room_table:443")
	return json.data


static func not_of_seed(path: String, manifest: String, seed_sum: String) -> String:
	LapSpy_room_table.lap("room_table:447")
	var text: String = FileAccess.get_file_as_string(manifest) if FileAccess.file_exists(manifest) else ""
	LapSpy_room_table.lap("room_table:448")
	var map_sum: Variant = manifest_part(text, "inputs").get("arg:map")
	LapSpy_room_table.lap("room_table:449")
	var written: Variant = manifest_part(text, "outputs").get(BakeFolder.MAP_TABLE)
	LapSpy_room_table.lap("room_table:450")
	if not map_sum is String or not written is Dictionary:
		LapSpy_room_table.lap("room_table:451")
		return "%s is missing or damaged" % manifest
	LapSpy_room_table.lap("room_table:452")
	if map_sum != seed_sum:
		LapSpy_room_table.lap("room_table:453")
		return "%s says it was baked from another seed" % manifest
	LapSpy_room_table.lap("room_table:454")
	if (written as Dictionary).get("sha256") != FileAccess.get_sha256(path):
		LapSpy_room_table.lap("room_table:455")
		return "it is not the file %s records" % manifest
	LapSpy_room_table.lap("room_table:456")
	return ""


func take_file(path: String, manifest: String, seed_sum: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:460")
	if not FileAccess.file_exists(path):
		LapSpy_room_table.lap("room_table:461")
		return {}
	LapSpy_room_table.lap("room_table:462")
	var refusal: String = not_of_seed(path, manifest, seed_sum)
	LapSpy_room_table.lap("room_table:463")
	if not refusal.is_empty():
		LapSpy_room_table.lap("room_table:464")
		print("%s is not taken, the seed's text is read: %s" % [path, refusal])
		LapSpy_room_table.lap("room_table:465")
		return {}
	LapSpy_room_table.lap("room_table:466")
	var file: CompressedFile = CompressedFile.read(path)
	LapSpy_room_table.lap("room_table:467")
	if not file.error.is_empty():
		LapSpy_room_table.lap("room_table:468")
		push_error("%s %s: the next bake's step 8m writes it" % [path, file.error])
		LapSpy_room_table.lap("room_table:469")
		return {}
	LapSpy_room_table.lap("room_table:470")
	var parts: Array = file.value if file.value is Array else NO_VALUES
	LapSpy_room_table.lap("room_table:471")
	var held: Variant = parts[0] if not parts.is_empty() else null
	LapSpy_room_table.lap("room_table:472")
	if not held is Dictionary or (held as Dictionary).get("format") != FORMAT:
		LapSpy_room_table.lap("room_table:473")
		push_error("%s is no room table: the next bake's step 8m writes it" % path)
		LapSpy_room_table.lap("room_table:474")
		return {}
	LapSpy_room_table.lap("room_table:475")
	var head: Dictionary = held
	LapSpy_room_table.lap("room_table:476")
	if head.get("version") != VERSION:
		LapSpy_room_table.lap("room_table:477")
		return {}
	LapSpy_room_table.lap("room_table:478")
	var columns: Variant = parts[1] if parts.size() > 1 else null
	LapSpy_room_table.lap("room_table:479")
	if not head.has_all(HEAD_KEYS) or not columns is Dictionary or not _same_kinds(columns, pack()):
		LapSpy_room_table.lap("room_table:480")
		push_error("%s is a damaged room table: the next bake's step 8m writes it" % path)
		LapSpy_room_table.lap("room_table:481")
		return {}
	LapSpy_room_table.lap("room_table:482")
	take(columns)
	LapSpy_room_table.lap("room_table:483")
	return head


static func _same_kinds(columns: Dictionary, wanted: Dictionary) -> bool:
	LapSpy_room_table.lap("room_table:487")
	for name: String in wanted:
		LapSpy_room_table.lap("room_table:488")
		if typeof(columns.get(name)) != typeof(wanted[name]):
			LapSpy_room_table.lap("room_table:489")
			return false
	LapSpy_room_table.lap("room_table:490")
	return true


func take(held: Dictionary) -> void:
	LapSpy_room_table.lap("room_table:494")
	assert(is_empty() and not _sealed, "a packed table is taken into an empty one")
	LapSpy_room_table.lap("room_table:495")
	_ids = held["ids"]
	LapSpy_room_table.lap("room_table:496")
	_servers = held["servers"]
	LapSpy_room_table.lap("room_table:497")
	_places = held["places"]
	LapSpy_room_table.lap("room_table:498")
	_names = held["names"]
	LapSpy_room_table.lap("room_table:499")
	_name_of = held["name_of"]
	LapSpy_room_table.lap("room_table:500")
	_records.assign(held["records"])
	LapSpy_room_table.lap("room_table:501")
	_record_of = held["record_of"]
	LapSpy_room_table.lap("room_table:502")
	_shapes.assign(held["shapes"])
	LapSpy_room_table.lap("room_table:503")
	_set_of = held["set_of"]
	LapSpy_room_table.lap("room_table:504")
	_first_target = held["first_target"]
	LapSpy_room_table.lap("room_table:505")
	_targets = held["targets"]
	LapSpy_room_table.lap("room_table:506")
	_absent = held["absent"]
	LapSpy_room_table.lap("room_table:507")
	_text_bytes = held["text_bytes"]
	LapSpy_room_table.lap("room_table:508")
	_text_starts = held["text_starts"]
	LapSpy_room_table.lap("room_table:509")
	_text_of = held["text_of"]
	LapSpy_room_table.lap("room_table:510")
	for at: int in _absent.size():
		LapSpy_room_table.lap("room_table:511")
		_absent_number[_absent[at]] = -at - 1
	LapSpy_room_table.lap("room_table:512")
	for shared: Dictionary in _records + _shapes:
		LapSpy_room_table.lap("room_table:513")
		_freeze(shared)
	LapSpy_room_table.lap("room_table:514")
	var ways: Array = held["set_ways"]
	LapSpy_room_table.lap("room_table:515")
	var shapes: Array = held["set_shapes"]
	LapSpy_room_table.lap("room_table:516")
	var counts: Array = held["set_counts"]
	LapSpy_room_table.lap("room_table:517")
	for at: int in ways.size():
		LapSpy_room_table.lap("room_table:518")
		_keep_set(ways[at], shapes[at], counts[at])
	LapSpy_room_table.lap("room_table:519")
	for number: int in _ids.size():
		LapSpy_room_table.lap("room_table:520")
		_numbers[_ids[number]] = number
		LapSpy_room_table.lap("room_table:521")
		if not _servers[number].is_empty():
			LapSpy_room_table.lap("room_table:522")
			_of_server[_servers[number]] = number
		LapSpy_room_table.lap("room_table:523")
		_stand(number, Vector3i(_places[number]))
	LapSpy_room_table.lap("room_table:524")
	revision += 1


func forget_pools() -> void:
	LapSpy_room_table.lap("room_table:528")
	_known.clear()


func _stand(number: int, cell: Vector3i) -> void:
	LapSpy_room_table.lap("room_table:532")
	var there: Array = rooms_at(cell).duplicate()
	LapSpy_room_table.lap("room_table:533")
	there.append(_ids[number])
	LapSpy_room_table.lap("room_table:534")
	there.make_read_only()
	LapSpy_room_table.lap("room_table:535")
	_in_cell[cell] = there


static func _freeze(value: Variant) -> void:
	LapSpy_room_table.lap("room_table:539")
	if value is Dictionary:
		LapSpy_room_table.lap("room_table:540")
		for inner: Variant in (value as Dictionary).values():
			LapSpy_room_table.lap("room_table:541")
			_freeze(inner)
		LapSpy_room_table.lap("room_table:542")
		(value as Dictionary).make_read_only()
	elif value is Array:
		LapSpy_room_table.lap("room_table:544")
		(value as Array).make_read_only()


func _text(number: int) -> String:
	LapSpy_room_table.lap("room_table:548")
	return _text_bytes.slice(_text_starts[number], _text_starts[number + 1]).get_string_from_utf8()


func _writable() -> bool:
	LapSpy_room_table.lap("room_table:552")
	if _sealed:
		LapSpy_room_table.lap("room_table:553")
		push_error("The room table is sealed: a room of it is not changed")
	LapSpy_room_table.lap("room_table:554")
	return not _sealed


func _ways(id: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:558")
	var out: Dictionary = {}
	LapSpy_room_table.lap("room_table:559")
	for direction: String in exits(id):
		LapSpy_room_table.lap("room_table:560")
		out[direction] = exit_record(id, direction)
	LapSpy_room_table.lap("room_table:561")
	return out


func _change_field(id: String, key: String, held: Variant) -> void:
	LapSpy_room_table.lap("room_table:565")
	if not _writable():
		LapSpy_room_table.lap("room_table:566")
		return
	LapSpy_room_table.lap("room_table:567")
	var number: int = _numbers[id]
	LapSpy_room_table.lap("room_table:568")
	var short: Dictionary = _records[_record_of[number]].duplicate()
	LapSpy_room_table.lap("room_table:569")
	short.erase(key)
	LapSpy_room_table.lap("room_table:570")
	var long: int = LONG_KEYS.find(key)
	LapSpy_room_table.lap("room_table:571")
	if long >= 0:
		LapSpy_room_table.lap("room_table:572")
		_text_of[number * TEXT_COLUMNS + long] = NONE
	LapSpy_room_table.lap("room_table:573")
	if held is Array:
		LapSpy_room_table.lap("room_table:574")
		if long >= 0 and (held as Array).size() == 1:
			LapSpy_room_table.lap("room_table:575")
			_text_of[number * TEXT_COLUMNS + long] = _text_number(str(held[0]))
		else:
			LapSpy_room_table.lap("room_table:577")
			short[key] = held
	LapSpy_room_table.lap("room_table:578")
	_record_of[number] = _record_number(short)
	LapSpy_room_table.lap("room_table:579")
	revision += 1


func _pool(name: String) -> Dictionary:
	LapSpy_room_table.lap("room_table:583")
	if _known.is_empty():
		LapSpy_room_table.lap("room_table:584")
		_known = {"names": {}, "texts": {}, "records": {}, "shapes": {}, "sets": {}}
		LapSpy_room_table.lap("room_table:585")
		for at: int in _names.size():
			LapSpy_room_table.lap("room_table:586")
			_known["names"][_names[at]] = at
		LapSpy_room_table.lap("room_table:587")
		for at: int in _text_starts.size() - 1:
			LapSpy_room_table.lap("room_table:588")
			_known["texts"][_text(at)] = at
		LapSpy_room_table.lap("room_table:589")
		for at: int in _records.size():
			LapSpy_room_table.lap("room_table:590")
			_known["records"][_record_key(_records[at])] = at
		LapSpy_room_table.lap("room_table:591")
		for at: int in _shapes.size():
			LapSpy_room_table.lap("room_table:592")
			_known["shapes"][_shape_key(_shapes[at])] = at
		LapSpy_room_table.lap("room_table:593")
		for at: int in _set_ways.size():
			LapSpy_room_table.lap("room_table:594")
			_known["sets"][_set_key(_set_ways[at], _set_shapes[at], _set_counts[at])] = at
	LapSpy_room_table.lap("room_table:595")
	return _known[name]


func _name_number(name: String) -> int:
	LapSpy_room_table.lap("room_table:599")
	var pool: Dictionary = _pool("names")
	LapSpy_room_table.lap("room_table:600")
	if not pool.has(name):
		LapSpy_room_table.lap("room_table:601")
		pool[name] = _names.size()
		LapSpy_room_table.lap("room_table:602")
		_names.append(name)
	LapSpy_room_table.lap("room_table:603")
	return pool[name]


func _text_number(text: String) -> int:
	LapSpy_room_table.lap("room_table:607")
	var pool: Dictionary = _pool("texts")
	LapSpy_room_table.lap("room_table:608")
	if not pool.has(text):
		LapSpy_room_table.lap("room_table:609")
		pool[text] = _text_starts.size() - 1
		LapSpy_room_table.lap("room_table:610")
		_text_bytes.append_array(text.to_utf8_buffer())
		LapSpy_room_table.lap("room_table:611")
		_text_starts.append(_text_bytes.size())
	LapSpy_room_table.lap("room_table:612")
	return pool[text]


static func _record_key(fields: Dictionary) -> String:
	LapSpy_room_table.lap("room_table:616")
	var parts: PackedStringArray = []
	LapSpy_room_table.lap("room_table:617")
	for key: String in fields:
		LapSpy_room_table.lap("room_table:618")
		parts.append(key)
		LapSpy_room_table.lap("room_table:619")
		parts.append(UNIT.join(PackedStringArray(fields[key])))
	LapSpy_room_table.lap("room_table:620")
	return GROUP.join(parts)


func _record_number(fields: Dictionary) -> int:
	LapSpy_room_table.lap("room_table:624")
	var pool: Dictionary = _pool("records")
	LapSpy_room_table.lap("room_table:625")
	var key: String = _record_key(fields)
	LapSpy_room_table.lap("room_table:626")
	if not pool.has(key):
		LapSpy_room_table.lap("room_table:627")
		pool[key] = _records.size()
		LapSpy_room_table.lap("room_table:628")
		var kept: Dictionary = {}
		LapSpy_room_table.lap("room_table:629")
		for name: String in fields:
			LapSpy_room_table.lap("room_table:630")
			kept[name] = (fields[name] as Array).map(func(held: Variant) -> String: return str(held))
		LapSpy_room_table.lap("room_table:631")
		_freeze(kept)
		LapSpy_room_table.lap("room_table:632")
		_records.append(kept)
	LapSpy_room_table.lap("room_table:633")
	return pool[key]


static func _shape_key(entry: Dictionary) -> String:
	LapSpy_room_table.lap("room_table:637")
	var fields: Dictionary = entry.get("fields", NO_RECORD)
	LapSpy_room_table.lap("room_table:638")
	return GROUP.join(PackedStringArray([UNIT.join(PackedStringArray(entry.get("flags", NO_VALUES))),
		UNIT.join(PackedStringArray(entry.get("door_flags", NO_VALUES))), str(entry.get("door_name", "")),
		"" if fields.is_empty() else _record_key(fields), "1" if entry.get(ExitRule.MAP_DOOR, false) else ""]))


func _shape_number(entry: Dictionary) -> int:
	LapSpy_room_table.lap("room_table:644")
	var pool: Dictionary = _pool("shapes")
	LapSpy_room_table.lap("room_table:645")
	var key: String = _shape_key(entry)
	LapSpy_room_table.lap("room_table:646")
	if not pool.has(key):
		LapSpy_room_table.lap("room_table:647")
		pool[key] = _shapes.size()
		LapSpy_room_table.lap("room_table:648")
		var shape: Dictionary = {"door_name": str(entry.get("door_name", "")), "flags": (entry.get("flags", NO_VALUES) as Array).duplicate(),
			"door_flags": (entry.get("door_flags", NO_VALUES) as Array).duplicate(), "fields": (entry.get("fields", NO_RECORD) as Dictionary).duplicate(true)}
		LapSpy_room_table.lap("room_table:650")
		if entry.get(ExitRule.MAP_DOOR, false):
			LapSpy_room_table.lap("room_table:651")
			shape[ExitRule.MAP_DOOR] = true
		LapSpy_room_table.lap("room_table:652")
		_freeze(shape)
		LapSpy_room_table.lap("room_table:653")
		_shapes.append(shape)
	LapSpy_room_table.lap("room_table:654")
	return pool[key]


static func _set_key(ways: PackedStringArray, shapes: PackedInt32Array, counts: PackedInt32Array) -> String:
	LapSpy_room_table.lap("room_table:658")
	var parts: PackedStringArray = []
	LapSpy_room_table.lap("room_table:659")
	for at: int in ways.size():
		LapSpy_room_table.lap("room_table:660")
		parts.append(ways[at])
		LapSpy_room_table.lap("room_table:661")
		parts.append(str(shapes[at]))
		LapSpy_room_table.lap("room_table:662")
		parts.append(str(counts[at]))
	LapSpy_room_table.lap("room_table:663")
	return GROUP.join(parts)


func _write_exits(number: int, ways: Dictionary) -> void:
	LapSpy_room_table.lap("room_table:667")
	var directions := PackedStringArray(ways.keys())
	LapSpy_room_table.lap("room_table:668")
	var shapes: PackedInt32Array = []
	LapSpy_room_table.lap("room_table:669")
	var counts: PackedInt32Array = []
	LapSpy_room_table.lap("room_table:670")
	var found: PackedInt32Array = []
	LapSpy_room_table.lap("room_table:671")
	for direction: String in directions:
		LapSpy_room_table.lap("room_table:672")
		var entry: Dictionary = ways[direction]
		LapSpy_room_table.lap("room_table:673")
		var to: Array = entry.get("outgoing", NO_VALUES)
		LapSpy_room_table.lap("room_table:674")
		shapes.append(_shape_number(entry))
		LapSpy_room_table.lap("room_table:675")
		counts.append(to.size())
		LapSpy_room_table.lap("room_table:676")
		for target: Variant in to:
			LapSpy_room_table.lap("room_table:677")
			found.append(_target_number(str(target)))
	LapSpy_room_table.lap("room_table:678")
	var pool: Dictionary = _pool("sets")
	LapSpy_room_table.lap("room_table:679")
	var key: String = _set_key(directions, shapes, counts)
	LapSpy_room_table.lap("room_table:680")
	if not pool.has(key):
		LapSpy_room_table.lap("room_table:681")
		pool[key] = _sets.size()
		LapSpy_room_table.lap("room_table:682")
		_keep_set(directions, shapes, counts)
	LapSpy_room_table.lap("room_table:683")
	var before: int = _target_count(_set_of[number])
	LapSpy_room_table.lap("room_table:684")
	_set_of[number] = pool[key]
	LapSpy_room_table.lap("room_table:685")
	if found.size() > before:
		LapSpy_room_table.lap("room_table:686")
		_first_target[number] = _targets.size()
		LapSpy_room_table.lap("room_table:687")
		_targets.append_array(found)
		LapSpy_room_table.lap("room_table:688")
		return
	LapSpy_room_table.lap("room_table:689")
	for at: int in found.size():
		LapSpy_room_table.lap("room_table:690")
		_targets[_first_target[number] + at] = found[at]


func _target_count(exit_set: int) -> int:
	LapSpy_room_table.lap("room_table:694")
	var found: int = 0
	LapSpy_room_table.lap("room_table:695")
	if exit_set >= 0:
		LapSpy_room_table.lap("room_table:696")
		for count: int in _set_counts[exit_set]:
			LapSpy_room_table.lap("room_table:697")
			found += count
	LapSpy_room_table.lap("room_table:698")
	return found


func _keep_set(ways: PackedStringArray, shapes: PackedInt32Array, counts: PackedInt32Array) -> void:
	LapSpy_room_table.lap("room_table:702")
	var held: Dictionary = {}
	LapSpy_room_table.lap("room_table:703")
	var spans: Dictionary = {}
	LapSpy_room_table.lap("room_table:704")
	var start: int = 0
	LapSpy_room_table.lap("room_table:705")
	for at: int in ways.size():
		LapSpy_room_table.lap("room_table:706")
		var shape: Dictionary = _shapes[shapes[at]]
		LapSpy_room_table.lap("room_table:707")
		held[ways[at]] = shape
		LapSpy_room_table.lap("room_table:708")
		spans[ways[at]] = (start << START_AT) | (counts[at] << COUNT_AT) | (LEADS if ExitRule.exit_of(shape) else 0)
		LapSpy_room_table.lap("room_table:709")
		start += counts[at]
	LapSpy_room_table.lap("room_table:710")
	held.make_read_only()
	LapSpy_room_table.lap("room_table:711")
	spans.make_read_only()
	LapSpy_room_table.lap("room_table:712")
	_sets.append(held)
	LapSpy_room_table.lap("room_table:713")
	_spans.append(spans)
	LapSpy_room_table.lap("room_table:714")
	_set_ways.append(ways)
	LapSpy_room_table.lap("room_table:715")
	_set_shapes.append(shapes)
	LapSpy_room_table.lap("room_table:716")
	_set_counts.append(counts)


func _target_number(id: String) -> int:
	LapSpy_room_table.lap("room_table:720")
	if _numbers.has(id):
		LapSpy_room_table.lap("room_table:721")
		return _numbers[id]
	LapSpy_room_table.lap("room_table:722")
	if not _absent_number.has(id):
		LapSpy_room_table.lap("room_table:723")
		_absent_number[id] = -_absent.size() - 1
		LapSpy_room_table.lap("room_table:724")
		_absent.append(id)
	LapSpy_room_table.lap("room_table:725")
	return _absent_number[id]
