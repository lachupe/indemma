class_name WallColumns
extends RefCounted

const SIDES: int = 4
const UNMADE: int = -1
const TRIAL_ENV: String = "INDEMMA_WALL_TRIAL"
const FORMAT: String = "wall_columns_trial"

class Records:
	extends RefCounted
	var held: Array[Dictionary] = []
	var _numbers: Dictionary[Dictionary, int] = {}

	func restore(records: Array) -> void:
		held.assign(records)
		for index: int in held.size():
			WorldRows.make_read_only(held[index])
			_numbers[held[index]] = index

	func number_of(record: Dictionary) -> int:
		var known: int = _numbers.get(record, UNMADE)
		if known != UNMADE:
			return known
		var shared: Dictionary = record.duplicate(true)
		WorldRows.make_read_only(shared)
		held.append(shared)
		_numbers[shared] = held.size() - 1
		return held.size() - 1

var views := PackedInt64Array()
var footprints: Array[Array] = []
var _ids := PackedInt32Array()
var _side_at := PackedInt32Array()
var _toward := PackedVector3Array()
var _deck_ways := PackedVector3Array()
var _floor_at := PackedInt32Array()
var _own_at := PackedInt32Array()
var _sides := Records.new()
var _floors := Records.new()
var _owns := Records.new()

static func source(catalogue: MapCatalogue) -> String:
	var manifest := FileAccess.get_sha256(catalogue.bake_folder.path_join(RoomTable.MANIFEST))
	return "" if manifest.is_empty() or catalogue.source_hash.is_empty() else catalogue.source_hash + ":" + manifest

func note_view(id: String, other: String) -> void:
	views.append((other.to_int() << 32) | id.to_int())

func forget_views_of(id: String) -> void:
	var number: int = id.to_int()
	var at: int = views.bsearch(number << 32)
	while at < views.size() and (views[at] >> 32) == number:
		forget(str(views[at] & 0xffffffff))
		at += 1

func write_file(path: String, stamp: String) -> bool:
	if stamp.is_empty():
		return false
	var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return false
	views.sort()
	var stored: bool = file.store_var({"format": FORMAT, "source": stamp, "ids": _ids, "side_at": _side_at,
		"toward": _toward, "deck_ways": _deck_ways, "floor_at": _floor_at, "own_at": _own_at,
		"sides": _sides.held, "floors": _floors.held, "owns": _owns.held, "views": views, "footprints": footprints})
	file.close()
	return stored

func read_file(path: String, stamp: String) -> bool:
	if stamp.is_empty():
		return false
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return false
	var got: Variant = file.get_var()
	file.close()
	if not got is Dictionary:
		return false
	var doc := TypedRead.dict_of(got)
	if doc.get("format") != FORMAT or doc.get("source") != stamp or doc.get("ids") != _ids:
		return false
	var sides := TypedRead.arr(doc, "sides")
	var floors := TypedRead.arr(doc, "floors")
	var owns := TypedRead.arr(doc, "owns")
	var count: int = _ids.size() * SIDES
	if not _indices(doc.get("side_at"), count, sides, true) or not _indices(doc.get("floor_at"), _ids.size(), floors) or not _indices(doc.get("own_at"), _ids.size(), owns):
		return false
	if not doc.get("toward") is PackedVector3Array or not doc.get("deck_ways") is PackedVector3Array or not doc.get("views") is PackedInt64Array or not doc.get("footprints") is Array:
		return false
	var toward: PackedVector3Array = doc["toward"]
	var deck: PackedVector3Array = doc["deck_ways"]
	var seen: PackedInt64Array = doc["views"]
	if toward.size() != count or deck.size() != count:
		return false
	for probe: Variant in TypedRead.arr(doc, "footprints"):
		if not probe is Array:
			return false
		var cell := TypedRead.arr_of(probe)
		if cell.size() != 4 or not cell[0] is String or not cell[1] is StringName or not cell[2] is Vector3i or not cell[3] is bool:
			return false
	forget_all()
	_side_at = doc["side_at"]
	_toward = toward
	_deck_ways = deck
	_floor_at = doc["floor_at"]
	_own_at = doc["own_at"]
	_sides.restore(sides)
	_floors.restore(floors)
	_owns.restore(owns)
	views = seen
	footprints.assign(TypedRead.arr(doc, "footprints"))
	return true

static func _indices(values: Variant, count: int, records: Array, sides: bool = false) -> bool:
	if not values is PackedInt32Array or not records.all(func(value: Variant) -> bool: return value is Dictionary):
		return false
	var numbers: PackedInt32Array = values
	if numbers.size() != count or records.is_empty():
		return false
	for at: int in count:
		var number: int = numbers[at]
		if sides and number == UNMADE and numbers[at - at % SIDES] == UNMADE:
			continue
		if number < 0 or number >= records.size():
			return false
	return true

func lay_out(rooms: Array[String]) -> void:
	_ids.clear()
	for id: String in rooms:
		if id.is_valid_int():
			_ids.append(id.to_int())
	_ids.sort()
	_side_at.resize(_ids.size() * SIDES)
	_toward.resize(_ids.size() * SIDES)
	_deck_ways.resize(_ids.size() * SIDES)
	_floor_at.resize(_ids.size())
	_own_at.resize(_ids.size())
	forget_all()

func has(id: String) -> bool:
	var row: int = _row_of(id)
	return row >= 0 and _side_at[row * SIDES] != UNMADE

func walls(id: String) -> RoomWalls:
	var row: int = _row_of(id)
	if row < 0 or _side_at[row * SIDES] == UNMADE:
		return null
	var out := RoomWalls.new()
	var first: int = row * SIDES
	for side: int in SIDES:
		out.sides.append(_sides.held[_side_at[first + side]])
	out.toward = _toward.slice(first, first + SIDES)
	out.deck_ways = _deck_ways.slice(first, first + SIDES)
	out.floor = _floors.held[_floor_at[row]]
	out.own = _owns.held[_own_at[row]]
	return out

func keep(id: String, made: RoomWalls) -> void:
	var row: int = _row_of(id)
	if row < 0:
		return
	for side: int in SIDES:
		_side_at[row * SIDES + side] = _sides.number_of(made.sides[side])
		_toward[row * SIDES + side] = made.toward[side]
		_deck_ways[row * SIDES + side] = made.deck_ways[side]
	_floor_at[row] = _floors.number_of(made.floor)
	_own_at[row] = _owns.number_of(made.own)

func forget(id: String) -> void:
	var row: int = _row_of(id)
	if row >= 0:
		_side_at[row * SIDES] = UNMADE

func forget_all() -> void:
	views.clear()
	footprints.clear()
	_side_at.fill(UNMADE)
	_sides = Records.new()
	_floors = Records.new()
	_owns = Records.new()

func _row_of(id: String) -> int:
	if not id.is_valid_int():
		return -1
	var number: int = id.to_int()
	var row: int = _ids.bsearch(number)
	return row if row < _ids.size() and _ids[row] == number else -1
