class_name ConsoleLines
extends RefCounted

const COMPACT_MIN: int = 64
const SPARE: int = 200

var _lines: PackedStringArray = []
var _times: PackedFloat64Array = []
var _kinds: PackedStringArray = []
var _head: int = 0
var dropped: int = 0
var hidden_kind: String = ""
var _aside: Array[Dictionary] = []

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
	if not hidden_kind.is_empty() and kind == hidden_kind:
		_aside.append({"before": dropped + size(), "line": line, "time": time})
		return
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

func set_hidden(kind: String) -> void:
	if kind == hidden_kind:
		return
	var all_lines: PackedStringArray = []
	var all_times: PackedFloat64Array = []
	var all_kinds: PackedStringArray = []
	var next: int = 0
	for index: int in size() + 1:
		while next < _aside.size() and (index == size() or int(_aside[next]["before"]) <= dropped + index):
			all_lines.append(str(_aside[next]["line"]))
			all_times.append(float(_aside[next]["time"]))
			all_kinds.append(hidden_kind)
			next += 1
		if index < size():
			all_lines.append(line_at(index))
			all_times.append(time_at(index))
			all_kinds.append(kind_at(index))
	dropped += size()
	hidden_kind = kind
	_aside.clear()
	_lines.clear()
	_times.clear()
	_kinds.clear()
	_head = 0
	for index: int in all_lines.size():
		add(all_lines[index], all_times[index], all_kinds[index])

func trim(keep: int) -> int:
	while _aside.size() > keep:
		_aside.remove_at(0)
	var over: int = size() - keep
	if over <= 0:
		return 0
	_head += over
	dropped += over
	_compact(keep)
	while not _aside.is_empty() and int(_aside[0]["before"]) <= dropped:
		_aside.remove_at(0)
	return over

func _compact(keep: int) -> void:
	if _head >= _lines.size():
		_lines.clear()
		_times.clear()
		_kinds.clear()
		_head = 0
	elif _head >= maxi(keep, COMPACT_MIN) + SPARE:
		var gone: int = _head - SPARE
		_lines = _lines.slice(gone)
		_times = _times.slice(gone)
		_kinds = _kinds.slice(gone)
		_head = SPARE

func replace(new_lines: PackedStringArray, new_times: PackedFloat64Array, new_kinds: PackedStringArray) -> void:
	dropped += size()
	_aside.clear()
	_lines = new_lines
	_times = new_times
	_kinds = new_kinds
	_head = 0

func time_of(number: int) -> float:
	var at: int = number - dropped
	return _times[_head + at] if _head + at >= 0 and at < size() else 0.0
