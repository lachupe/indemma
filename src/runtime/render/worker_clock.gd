class_name WorkerClock
extends RefCounted


const RUN_SHARE: float = 0.8
const LONG_MS: int = 400
const CLEAR_MS: int = 1500
const LOOK_USEC: int = 20000

var _stats: PackedStringArray = []
var _thread_ran: PackedInt64Array = []
var _thread_since: PackedInt64Array = []
var _looked_usec: int = 0
var _long_ms: int = 0
var _broke: PackedByteArray = []

func _init() -> void:
	const TASKS: String = "/proc/self/task"
	if not DirAccess.dir_exists_absolute(TASKS):
		return
	for id: String in DirAccess.get_directories_at(TASKS):
		var comm := FileAccess.open("%s/%s/comm" % [TASKS, id], FileAccess.READ)
		if comm != null and comm.get_line().begins_with("WorkerThread"):
			_stats.append("%s/%s/schedstat" % [TASKS, id])

func readable() -> bool:
	return not _stats.is_empty()

func ran_usec() -> int:
	if _stats.is_empty():
		return -1
	var sum: int = 0
	for path: String in _stats:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return -1
		sum += file.get_line().get_slice(" ", 0).to_int() / 1000
	return sum

func restart() -> void:
	var now: int = Time.get_ticks_msec()
	_thread_ran.resize(_stats.size())
	_thread_since.resize(_stats.size())
	for index: int in range(_stats.size()):
		_thread_ran[index] = _runnable_usec(index)
		_thread_since[index] = now
	_looked_usec = Time.get_ticks_usec()
	_long_ms = now
	_broke.resize(_stats.size())
	_broke.fill(0)

func compiled() -> bool:
	if _stats.is_empty():
		return true
	if _thread_ran.size() != _stats.size():
		restart()
		return false
	var now: int = Time.get_ticks_msec()
	var at: int = Time.get_ticks_usec()
	var span: int = at - _looked_usec
	if span >= LOOK_USEC:
		for index: int in range(_stats.size()):
			var ran: int = _runnable_usec(index)
			if ran < 0:
				return true
			if float(ran - _thread_ran[index]) / float(span) < RUN_SHARE:
				_thread_since[index] = now
			_thread_ran[index] = ran
			if now - _thread_since[index] >= LONG_MS:
				_long_ms = now
		_looked_usec = at
	return now - _long_ms >= CLEAR_MS

func through() -> bool:
	if _stats.is_empty():
		return true
	if _thread_ran.size() != _stats.size():
		restart()
		return false
	if _broke.size() != _stats.size():
		_broke.resize(_stats.size())
		_broke.fill(0)
	var at: int = Time.get_ticks_usec()
	var span: int = at - _looked_usec
	if span >= LOOK_USEC:
		for index: int in range(_stats.size()):
			var ran: int = _runnable_usec(index)
			if ran < 0:
				return true
			if float(ran - _thread_ran[index]) / float(span) < RUN_SHARE:
				_broke[index] = 1
				_thread_since[index] = Time.get_ticks_msec()
			_thread_ran[index] = ran
		_looked_usec = at
	return not _broke.has(0)

func unbroken() -> int:
	return _broke.count(0)

func in_long_runs() -> int:
	var now: int = Time.get_ticks_msec()
	var found: int = 0
	for since: int in _thread_since:
		if now - since >= LONG_MS:
			found += 1
	return found

func _runnable_usec(index: int) -> int:
	var file := FileAccess.open(_stats[index], FileAccess.READ)
	if file == null:
		return -1
	var fields: PackedStringArray = file.get_line().split(" ")
	return (fields[0].to_int() + (fields[1].to_int() if fields.size() > 1 else 0)) / 1000
