class_name BuildClock
extends RefCounted

static var on: bool = false
static var usec: Dictionary[StringName, int] = {}
static var calls: Dictionary[StringName, int] = {}
static var data_usec: int = 0
static var _depth: int = 0

static func clear() -> void:
	usec.clear()
	calls.clear()
	data_usec = 0
	_depth = 0

static func now() -> int:
	return Time.get_ticks_usec() if on else 0

static func lap(name: StringName, since: int) -> int:
	if not on:
		return 0
	var at: int = Time.get_ticks_usec()
	usec[name] = usec.get(name, 0) + at - since
	calls[name] = calls.get(name, 0) + 1
	return at

static func enter() -> int:
	_depth += 1
	return Time.get_ticks_usec()

static func leave(name: StringName, since: int) -> void:
	var took: int = Time.get_ticks_usec() - since
	_depth -= 1
	usec[name] = usec.get(name, 0) + took
	calls[name] = calls.get(name, 0) + 1
	if _depth == 0:
		data_usec += took
