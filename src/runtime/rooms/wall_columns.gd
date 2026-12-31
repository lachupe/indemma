class_name WallColumns
extends RefCounted
const LapSpy_wall_columns = preload("res://tools/lap_spy.gd")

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
		held.append(shared)
		_numbers[shared] = held.size() - 1
		return held.size() - 1

	func clear() -> void:
		held.clear()
		_numbers.clear()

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
	LapSpy_wall_columns.lap("wall_columns:38")
	_ids.clear()
	LapSpy_wall_columns.lap("wall_columns:39")
	for id: String in rooms:
		LapSpy_wall_columns.lap("wall_columns:40")
		if id.is_valid_int():
			LapSpy_wall_columns.lap("wall_columns:41")
			_ids.append(id.to_int())
	LapSpy_wall_columns.lap("wall_columns:42")
	_ids.sort()
	LapSpy_wall_columns.lap("wall_columns:43")
	_side_at.resize(_ids.size() * SIDES)
	LapSpy_wall_columns.lap("wall_columns:44")
	_toward.resize(_ids.size() * SIDES)
	LapSpy_wall_columns.lap("wall_columns:45")
	_deck_ways.resize(_ids.size() * SIDES)
	LapSpy_wall_columns.lap("wall_columns:46")
	_floor_at.resize(_ids.size())
	LapSpy_wall_columns.lap("wall_columns:47")
	_own_at.resize(_ids.size())
	LapSpy_wall_columns.lap("wall_columns:48")
	forget_all()

func has(id: String) -> bool:
	LapSpy_wall_columns.lap("wall_columns:51")
	var row: int = _row_of(id)
	LapSpy_wall_columns.lap("wall_columns:52")
	return row >= 0 and _side_at[row * SIDES] != UNMADE

func walls(id: String) -> RoomWalls:
	LapSpy_wall_columns.lap("wall_columns:55")
	var row: int = _row_of(id)
	LapSpy_wall_columns.lap("wall_columns:56")
	if row < 0 or _side_at[row * SIDES] == UNMADE:
		LapSpy_wall_columns.lap("wall_columns:57")
		return null
	LapSpy_wall_columns.lap("wall_columns:58")
	var out := RoomWalls.new()
	LapSpy_wall_columns.lap("wall_columns:59")
	var first: int = row * SIDES
	LapSpy_wall_columns.lap("wall_columns:60")
	for side: int in SIDES:
		LapSpy_wall_columns.lap("wall_columns:61")
		out.sides.append(_sides.held[_side_at[first + side]])
	LapSpy_wall_columns.lap("wall_columns:62")
	out.toward = _toward.slice(first, first + SIDES)
	LapSpy_wall_columns.lap("wall_columns:63")
	out.deck_ways = _deck_ways.slice(first, first + SIDES)
	LapSpy_wall_columns.lap("wall_columns:64")
	out.floor = _floors.held[_floor_at[row]]
	LapSpy_wall_columns.lap("wall_columns:65")
	out.own = _owns.held[_own_at[row]]
	LapSpy_wall_columns.lap("wall_columns:66")
	return out

func keep(id: String, made: RoomWalls) -> void:
	LapSpy_wall_columns.lap("wall_columns:69")
	var row: int = _row_of(id)
	LapSpy_wall_columns.lap("wall_columns:70")
	if row < 0:
		LapSpy_wall_columns.lap("wall_columns:71")
		return
	LapSpy_wall_columns.lap("wall_columns:72")
	for side: int in SIDES:
		LapSpy_wall_columns.lap("wall_columns:73")
		_side_at[row * SIDES + side] = _sides.number_of(made.sides[side])
		LapSpy_wall_columns.lap("wall_columns:74")
		_toward[row * SIDES + side] = made.toward[side]
		LapSpy_wall_columns.lap("wall_columns:75")
		_deck_ways[row * SIDES + side] = made.deck_ways[side]
	LapSpy_wall_columns.lap("wall_columns:76")
	_floor_at[row] = _floors.number_of(made.floor)
	LapSpy_wall_columns.lap("wall_columns:77")
	_own_at[row] = _owns.number_of(made.own)

func forget(id: String) -> void:
	LapSpy_wall_columns.lap("wall_columns:80")
	var row: int = _row_of(id)
	LapSpy_wall_columns.lap("wall_columns:81")
	if row >= 0:
		LapSpy_wall_columns.lap("wall_columns:82")
		_side_at[row * SIDES] = UNMADE

func forget_all() -> void:
	LapSpy_wall_columns.lap("wall_columns:85")
	_side_at.fill(UNMADE)
	LapSpy_wall_columns.lap("wall_columns:86")
	var gone: Array[Records] = [_sides, _floors, _owns]
	LapSpy_wall_columns.lap("wall_columns:87")
	_sides = Records.new()
	LapSpy_wall_columns.lap("wall_columns:88")
	_floors = Records.new()
	LapSpy_wall_columns.lap("wall_columns:89")
	_owns = Records.new()
	LapSpy_wall_columns.lap("wall_columns:90")
	if gone.any(func(records: Records) -> bool: return not records.held.is_empty()):
		LapSpy_wall_columns.lap("wall_columns:91")
		Workers.let_go(Workers.start(WallColumns._clear.bind(gone), CLEARED, false, CLEARED))

static func _clear(gone: Array[Records]) -> void:
	LapSpy_wall_columns.lap("wall_columns:94")
	for records: Records in gone:
		LapSpy_wall_columns.lap("wall_columns:95")
		records.clear()

func _row_of(id: String) -> int:
	LapSpy_wall_columns.lap("wall_columns:98")
	if not id.is_valid_int():
		LapSpy_wall_columns.lap("wall_columns:99")
		return -1
	LapSpy_wall_columns.lap("wall_columns:100")
	var number: int = id.to_int()
	LapSpy_wall_columns.lap("wall_columns:101")
	var row: int = _ids.bsearch(number)
	LapSpy_wall_columns.lap("wall_columns:102")
	return row if row < _ids.size() and _ids[row] == number else -1
