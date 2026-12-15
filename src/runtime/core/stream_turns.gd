extends RefCounted

const MIN_TURN: int = 1000
const MAX_TURN: int = 3000

var _since: Dictionary[StringName, int] = {}
var _priority: Dictionary[StringName, int] = {}
var _cost: Dictionary[StringName, int] = {}
var _last: Dictionary[StringName, int] = {}
var _frame: int = -1
var _turn: StringName = &""
var _wait_max: int = 0
var _wait_owner: StringName = &""
var _over_max: int = 0

func advance(frame: int) -> void:
	_frame = frame
	_turn = &""
	var best: int = -2147483648
	for owner: StringName in _since.keys():
		if _last[owner] != frame - 1:
			cancel(owner)
			continue
		var age: int = frame - _since[owner]
		var score: int = age - _priority[owner]
		if score > best:
			best = score
			_turn = owner
		if age > _wait_max:
			_wait_max = age
			_wait_owner = owner

func cancel(owner: StringName) -> void:
	_since.erase(owner)
	_last.erase(owner)
	_priority.erase(owner)
	if _turn == owner:
		_turn = &""

func offer(owner: StringName, priority: int, left: int) -> int:
	if _turn != &"" and owner != _turn:
		left = maxi(0, left - TypedRead.int_of(_cost, _turn, MIN_TURN))
	if priority >= 0:
		if left > 0:
			cancel(owner)
		else:
			if not _since.has(owner):
				_since[owner] = _frame
			_last[owner] = _frame
			_priority[owner] = priority
	return left

func measure(owner: StringName, usec: int) -> void:
	if usec > 0:
		var old: int = _cost.get(owner, MIN_TURN)
		_cost[owner] = clampi(roundi(0.75 * old + 0.25 * usec), MIN_TURN, MAX_TURN)

func sample(used: int, cap: int) -> void:
	_over_max = maxi(_over_max, used - cap)

func take_stats() -> Dictionary:
	var result := {"wait_frames": _wait_max, "wait_queue": str(_wait_owner), "stream_over_us": _over_max}
	_wait_max = 0
	_wait_owner = &""
	_over_max = 0
	return result
