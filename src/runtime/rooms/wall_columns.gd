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

var _ids := PackedInt32Array()
var _side_at := PackedInt32Array()
var _toward := PackedVector3Array()
var _deck_ways := PackedVector3Array()
var _floor_at := PackedInt32Array()
var _own_at := PackedInt32Array()
var _sides := Records.new()
var _floors := Records.new()
var _owns := Records.new()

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

func keep_folded(id: String, folded: Folded, at: int) -> void:
	var row: int = _row_of(id)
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
	var row: int = _row_of(id)
	if row >= 0:
		_side_at[row * SIDES] = UNMADE

func forget_all() -> void:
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

func _row_of(id: String) -> int:
	if not id.is_valid_int():
		return -1
	var number: int = id.to_int()
	var row: int = _ids.bsearch(number)
	return row if row < _ids.size() and _ids[row] == number else -1
