class_name BuildClock
extends RefCounted

static var on: bool = false
static var usec: Dictionary[StringName, int] = {}
static var calls: Dictionary[StringName, int] = {}
static var data_usec: int = 0
static var _depth: int = 0

static func clear() -> void:
	if not Threads.main():
		return
	usec.clear()
	calls.clear()
	data_usec = 0
	_depth = 0

static func now() -> int:
	return Time.get_ticks_usec() if on and Threads.main() else 0

static func lap(name: StringName, since: int) -> int:
	if not on or not Threads.main():
		return 0
	var at: int = Time.get_ticks_usec()
	usec[name] = usec.get(name, 0) + at - since
	calls[name] = calls.get(name, 0) + 1
	return at

static func enter() -> int:
	if not Threads.main():
		return 0
	_depth += 1
	return Time.get_ticks_usec()

static func leave(name: StringName, since: int) -> void:
	if not Threads.main():
		return
	var took: int = Time.get_ticks_usec() - since
	_depth -= 1
	usec[name] = usec.get(name, 0) + took
	calls[name] = calls.get(name, 0) + 1
	if _depth == 0:
		data_usec += took
