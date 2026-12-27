class_name ConsoleLines
extends RefCounted

const COMPACT_MIN: int = 64

var _lines: PackedStringArray = []
var _times: PackedFloat64Array = []
var _kinds: PackedStringArray = []
var _head: int = 0
var dropped: int = 0

var lines: PackedStringArray:
	get:
		return _lines.slice(_head) if _head > 0 else _lines

var times: PackedFloat64Array:
	get:
		return _times.slice(_head) if _head > 0 else _times

var kinds: PackedStringArray:
	get:
		return _kinds.slice(_head) if _head > 0 else _kinds

func add(line: String, time: float, kind: String = "") -> void:
	_lines.append(line)
	_times.append(time)
	_kinds.append(kind)

func set_last(line: String, time: float, kind: String = "") -> bool:
	if size() <= 0:
		return false
	var last: int = _lines.size() - 1
	_lines[last] = line
	_times[last] = time
	if not kind.is_empty():
		_kinds[last] = kind
	return true

func set_at(number: int, line: String, time: float, kind: String) -> void:
	var at: int = _head + number - dropped
	_lines[at] = line
	_times[at] = time
	_kinds[at] = kind

func kind_at(index: int) -> String:
	return _kinds[_head + index]

func size() -> int:
	return _lines.size() - _head

func line_at(index: int) -> String:
	return _lines[_head + index]

func time_at(index: int) -> float:
	return _times[_head + index]

func trim(keep: int) -> int:
	var over: int = size() - keep
	if over <= 0:
		return 0
	_head += over
	dropped += over
	_compact(keep)
	return over

func _compact(keep: int) -> void:
	if _head >= _lines.size():
		_lines.clear()
		_times.clear()
		_kinds.clear()
		_head = 0
	elif _head >= maxi(keep, COMPACT_MIN):
		_lines = _lines.slice(_head)
		_times = _times.slice(_head)
		_kinds = _kinds.slice(_head)
		_head = 0

func replace(new_lines: PackedStringArray, new_times: PackedFloat64Array, new_kinds: PackedStringArray) -> void:
	dropped += size()
	_lines = new_lines
	_times = new_times
	_kinds = new_kinds
	_head = 0

func time_of(number: int) -> float:
	var at: int = number - dropped
	return _times[_head + at] if at >= 0 and at < size() else 0.0
