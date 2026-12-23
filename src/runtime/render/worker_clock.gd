class_name WorkerClock
extends RefCounted


const RUN_SHARE: float = 0.8
const LONG_MS: int = 400
const CLEAR_MS: int = 1500
const LOOK_USEC: int = 20000

enum Run { WHOLE, BROKEN, UNREAD }

var _threads: PackedStringArray = []
var _thread_ran: PackedInt64Array = []
var _thread_waited: PackedInt64Array = []
var _thread_read: PackedInt64Array = []
var _unpaid: PackedInt64Array = []
var _unpaid_over: PackedInt64Array = []
var _thread_since: PackedInt64Array = []
var _looked_usec: int = 0
var _long_ms: int = 0
var _broke: PackedByteArray = []

func _init(tasks: String = "/proc/self/task") -> void:
	if not DirAccess.dir_exists_absolute(tasks):
		return
	for id: String in DirAccess.get_directories_at(tasks):
		var comm := FileAccess.open("%s/%s/comm" % [tasks, id], FileAccess.READ)
		if comm != null and comm.get_line().begins_with("WorkerThread"):
			_threads.append("%s/%s" % [tasks, id])

func readable() -> bool:
	return not _threads.is_empty()

func ran_usec() -> int:
	if _threads.is_empty():
		return -1
	var sum: int = 0
	for index: int in range(_threads.size()):
		var account: PackedInt64Array = _account(index)
		if account.is_empty():
			return -1
		sum += account[0]
	return sum

func restart() -> void:
	var now: int = Time.get_ticks_msec()
	for kept: PackedInt64Array in [_thread_ran, _thread_waited, _thread_read, _thread_since, _unpaid, _unpaid_over]:
		kept.resize(_threads.size())
		kept.fill(0)
	for index: int in range(_threads.size()):
		_take(index, _account(index))
		_thread_since[index] = now
	_looked_usec = Time.get_ticks_usec()
	_long_ms = now
	_broke.resize(_threads.size())
	_broke.fill(0)

func compiled() -> bool:
	if _threads.is_empty():
		return true
	if _thread_ran.size() != _threads.size():
		restart()
		return false
	var now: int = Time.get_ticks_msec()
	var at: int = Time.get_ticks_usec()
	if at - _looked_usec >= LOOK_USEC:
		for index: int in range(_threads.size()):
			var run: Run = _run_of(index)
			if run == Run.UNREAD:
				return true
			if run == Run.BROKEN:
				_thread_since[index] = now
			if now - _thread_since[index] >= LONG_MS:
				_long_ms = now
		_looked_usec = at
	return now - _long_ms >= CLEAR_MS

func through() -> bool:
	if _threads.is_empty():
		return true
	if _thread_ran.size() != _threads.size():
		restart()
		return false
	if _broke.size() != _threads.size():
		_broke.resize(_threads.size())
		_broke.fill(0)
	var at: int = Time.get_ticks_usec()
	if at - _looked_usec >= LOOK_USEC:
		for index: int in range(_threads.size()):
			var run: Run = _run_of(index)
			if run == Run.UNREAD:
				return true
			if run == Run.BROKEN:
				_broke[index] = 1
				_thread_since[index] = Time.get_ticks_msec()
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

func _run_of(index: int) -> Run:
	var before: int = Time.get_ticks_usec()
	var runnable: bool = _runnable(index)
	var account: PackedInt64Array = _account(index)
	if account.is_empty():
		return Run.UNREAD
	var ran: int = account[0] - _thread_ran[index]
	var waited: int = account[1] - _thread_waited[index]
	var span: int = before - _thread_read[index]
	var idle: int = span - ran - waited
	_take(index, account)
	if runnable and _unpaid[index] > 0 and ran == 0 and waited == 0:
		_unpaid[index] += idle
		_unpaid_over[index] += span
		return Run.WHOLE
	var broken: bool = _too_idle(_unpaid[index] - maxi(waited, -idle), _unpaid_over[index])
	_unpaid[index] = 0
	_unpaid_over[index] = 0
	if _too_idle(idle, span):
		if not runnable:
			broken = true
		else:
			_unpaid[index] = idle
			_unpaid_over[index] = span
	return Run.BROKEN if broken else Run.WHOLE

static func _too_idle(idle: int, span: int) -> bool:
	return idle > 0 and float(idle) > (1.0 - RUN_SHARE) * float(span)

func _take(index: int, account: PackedInt64Array) -> void:
	_thread_ran[index] = -1 if account.is_empty() else account[0]
	_thread_waited[index] = -1 if account.is_empty() else account[1]
	_thread_read[index] = Time.get_ticks_usec()

func _runnable(index: int) -> bool:
	var file := FileAccess.open(_threads[index] + "/stat", FileAccess.READ)
	if file == null:
		return false
	var line: String = file.get_line()
	return line.substr(line.rfind(")") + 2, 1) == "R"

func _account(index: int) -> PackedInt64Array:
	var file := FileAccess.open(_threads[index] + "/schedstat", FileAccess.READ)
	if file == null:
		return []
	var fields: PackedStringArray = file.get_line().split(" ")
	return PackedInt64Array([fields[0].to_int() / 1000, fields[1].to_int() / 1000 if fields.size() > 1 else 0])
