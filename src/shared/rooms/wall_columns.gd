class_name WallColumns
extends RefCounted

const SIDES: int = 4
const UNMADE: int = -1
const CLEARED: String = "WallColumns.forgotten"

class Records:
	extends RefCounted
	var held: Array[Dictionary] = []
	var _numbers: Dictionary[Dictionary, int] = {}

	func number_of(record: Dictionary) -> int:
		var known: int = _numbers.get(record, UNMADE)
		if known != UNMADE:
			return known
		var shared: Dictionary = record.duplicate(true)
		WorldRows.make_read_only(shared)
		return _add(shared)

	func number_of_shared(shared: Dictionary) -> int:
		var known: int = _numbers.get(shared, UNMADE)
		return known if known != UNMADE else _add(shared)

	func _add(shared: Dictionary) -> int:
		held.append(shared)
		_numbers[shared] = held.size() - 1
		return held.size() - 1

	func clear() -> void:
		held.clear()
		_numbers.clear()

	func restore(records: Array) -> void:
		held.assign(records)
		_numbers.clear()
		WorldRows.make_read_only(records)

class FoldedRecords:
	extends Records
	var _kept_in: Records = null
	var _kept_as := PackedInt32Array()

	func number_in(kept: Records, at: int) -> int:
		if _kept_in != kept:
			_kept_in = kept
			_kept_as.resize(held.size())
			_kept_as.fill(UNMADE)
		if _kept_as[at] == UNMADE:
			_kept_as[at] = kept.number_of_shared(held[at])
		return _kept_as[at]

class Folded:
	extends RefCounted
	var sides := FoldedRecords.new()
	var floors := FoldedRecords.new()
	var owns := FoldedRecords.new()
	var side_at := PackedInt32Array()
	var floor_at := PackedInt32Array()
	var own_at := PackedInt32Array()
	var toward := PackedVector3Array()
	var deck_ways := PackedVector3Array()

	func add(made: RoomWalls) -> void:
		for side: int in SIDES:
			side_at.append(sides.number_of(made.sides[side]))
			toward.append(made.toward[side])
			deck_ways.append(made.deck_ways[side])
		floor_at.append(floors.number_of(made.floor))
		own_at.append(owns.number_of(made.own))

	func add_unmade() -> void:
		for side: int in SIDES:
			side_at.append(UNMADE)
			toward.append(Vector3.ZERO)
			deck_ways.append(Vector3.ZERO)
		floor_at.append(UNMADE)
		own_at.append(UNMADE)

	func holds(at: int) -> bool:
		return side_at[at * SIDES] != UNMADE

var _ids := PackedInt32Array()
var _side_at := PackedInt32Array()
var _toward := PackedVector3Array()
var _deck_ways := PackedVector3Array()
var _floor_at := PackedInt32Array()
var _own_at := PackedInt32Array()
var _sides := Records.new()
var _floors := Records.new()
var _owns := Records.new()

func ids() -> Array[String]:
	var found: Array[String] = []
	for number: int in _ids:
		found.append(str(number))
	return found

func size() -> int:
	return _ids.size()

func id_at(row: int) -> String:
	return str(_ids[row])

func made(row: int) -> bool:
	return _side_at[row * SIDES] != UNMADE

func lists(rooms: Array[String]) -> bool:
	return _ids == _sorted(rooms)

static func _sorted(rooms: Array[String]) -> PackedInt32Array:
	var found := PackedInt32Array()
	for id: String in rooms:
		if id.is_valid_int():
			found.append(id.to_int())
	found.sort()
	return found

func to_value() -> Dictionary:
	return {"ids": _ids, "side_at": _side_at, "toward": _toward, "deck_ways": _deck_ways, "floor_at": _floor_at, "own_at": _own_at,
		"sides": _sides.held, "floors": _floors.held, "owns": _owns.held}

func take(said: Dictionary) -> String:
	for key: String in ["ids", "side_at", "floor_at", "own_at"]:
		if not said.get(key) is PackedInt32Array:
			return "is damaged: it holds no column " + key
	for key: String in ["toward", "deck_ways"]:
		if not said.get(key) is PackedVector3Array:
			return "is damaged: it holds no column " + key
	for key: String in ["sides", "floors", "owns"]:
		if not said.get(key) is Array or not TypedRead.arr(said, key).all(func(record: Variant) -> bool: return record is Dictionary):
			return "is damaged: it holds no records " + key
	_ids = said["ids"]
	_side_at = said["side_at"]
	_toward = said["toward"]
	_deck_ways = said["deck_ways"]
	_floor_at = said["floor_at"]
	_own_at = said["own_at"]
	_sides.restore(TypedRead.arr(said, "sides"))
	_floors.restore(TypedRead.arr(said, "floors"))
	_owns.restore(TypedRead.arr(said, "owns"))
	return _fault()

func _fault() -> String:
	var count: int = _ids.size()
	for at: int in range(1, count):
		if _ids[at] <= _ids[at - 1]:
			return "is damaged: its rooms are not in order"
	if [_side_at.size(), _toward.size(), _deck_ways.size()] != [count * SIDES, count * SIDES, count * SIDES] \
			or [_floor_at.size(), _own_at.size()] != [count, count]:
		return "is damaged: its columns are not of one length"
	for row: int in count:
		if not made(row):
			continue
		for at: int in range(row * SIDES, row * SIDES + SIDES):
			if _side_at[at] < 0 or _side_at[at] >= _sides.held.size():
				return "is damaged: the room %d names a side it does not hold" % _ids[row]
		if _floor_at[row] < 0 or _floor_at[row] >= _floors.held.size() or _own_at[row] < 0 or _own_at[row] >= _owns.held.size():
			return "is damaged: the room %d names a floor or wear it does not hold" % _ids[row]
	return ""

func lay_out(rooms: Array[String]) -> void:
	_ids = _sorted(rooms)
	_side_at.resize(_ids.size() * SIDES)
	_toward.resize(_ids.size() * SIDES)
	_deck_ways.resize(_ids.size() * SIDES)
	_toward.fill(Vector3.ZERO)
	_deck_ways.fill(Vector3.ZERO)
	_floor_at.resize(_ids.size())
	_own_at.resize(_ids.size())
	_floor_at.fill(0)
	_own_at.fill(0)
	forget_all()

func has(id: String) -> bool:
	var row: int = row_of(id)
	return row >= 0 and _side_at[row * SIDES] != UNMADE

func walls(id: String) -> RoomWalls:
	var row: int = row_of(id)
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
	var row: int = row_of(id)
	if row < 0:
		return
	for side: int in SIDES:
		_side_at[row * SIDES + side] = _sides.number_of(made.sides[side])
		_toward[row * SIDES + side] = made.toward[side]
		_deck_ways[row * SIDES + side] = made.deck_ways[side]
	_floor_at[row] = _floors.number_of(made.floor)
	_own_at[row] = _owns.number_of(made.own)

func keep_folded(id: String, folded: Folded, at: int) -> void:
	var row: int = row_of(id)
	if row < 0:
		return
	for side: int in SIDES:
		var from: int = at * SIDES + side
		_side_at[row * SIDES + side] = folded.sides.number_in(_sides, folded.side_at[from])
		_toward[row * SIDES + side] = folded.toward[from]
		_deck_ways[row * SIDES + side] = folded.deck_ways[from]
	_floor_at[row] = folded.floors.number_in(_floors, folded.floor_at[at])
	_own_at[row] = folded.owns.number_in(_owns, folded.own_at[at])

func forget(id: String) -> void:
	var row: int = row_of(id)
	if row >= 0:
		_side_at[row * SIDES] = UNMADE

func forget_all() -> void:
	Workers.collect_let_go()
	_side_at.fill(UNMADE)
	var gone: Array[Records] = [_sides, _floors, _owns]
	_sides = Records.new()
	_floors = Records.new()
	_owns = Records.new()
	if gone.any(func(records: Records) -> bool: return not records.held.is_empty()):
		Workers.let_go(Workers.start(WallColumns._clear.bind(gone), CLEARED, false, CLEARED))

static func _clear(gone: Array[Records]) -> void:
	for records: Records in gone:
		records.clear()

func row_of(id: String) -> int:
	if not id.is_valid_int():
		return -1
	var number: int = id.to_int()
	var row: int = _ids.bsearch(number)
	return row if row < _ids.size() and _ids[row] == number else -1
