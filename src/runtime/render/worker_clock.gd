class_name WorkerClock
extends RefCounted

# The engine's worker threads' clocks: what ShaderWarmup and LandBake read to know the pipelines asked for are compiled
# (a pipeline of a large shader takes one thread seconds; the engine says nothing when its workers are through). The
# threads' clocks are Linux's (/proc/self/task/<id>/schedstat of the threads named "WorkerThread ..."); where they
# cannot be read compiled() is true at once and the caller's own wait stands in.
#
# The one rule for "compiled" (FIX.573, decided by Fable 2026-11-20): after a marker task has run (every compile asked
# for has started), compiled() is true once no worker thread has been in a long unbroken run (LONG_MS, running or
# waiting to run) for CLEAR_MS. A pipeline's compile keeps one thread busy in the driver from its start to its end;
# the game's own jobs are short. All the threads still (the first rule) was never true in play, where the
# map's jobs keep the pool busy (the laptop's cold start of 2026-11-20: the land bake never began). ShaderWarmup
# waits on it after each marker, with no time cap: a draw with a pipeline still
# compiling blocks the frame until it is done (one frame of 29.7 s on the laptop, 2026-10-23; for good, 2026-11-20).

## compiled(): a thread that ran (or waited to run) at least RUN_SHARE of every look for LONG_MS is in a long run; none
## for CLEAR_MS is compiled. Looks closer together than LOOK_USEC are taken together.
const RUN_SHARE: float = 0.8
const LONG_MS: int = 400
const CLEAR_MS: int = 1500
const LOOK_USEC: int = 20000

var _stats: PackedStringArray = []
## compiled()'s: each thread's runnable time at the last look (usec), since when it has run without a break (ms), when
## the last look was (usec) and when a thread was last seen in a long run (ms).
var _thread_ran: PackedInt64Array = []
var _thread_since: PackedInt64Array = []
var _looked_usec: int = 0
var _long_ms: int = 0
## through()'s: 1 for each thread seen breaking off since restart().
var _broke: PackedByteArray = []

func _init() -> void:
	const TASKS: String = "/proc/self/task"
	if not DirAccess.dir_exists_absolute(TASKS):
		return
	for id: String in DirAccess.get_directories_at(TASKS):
		var comm := FileAccess.open("%s/%s/comm" % [TASKS, id], FileAccess.READ)
		if comm != null and comm.get_line().begins_with("WorkerThread"):
			_stats.append("%s/%s/schedstat" % [TASKS, id])

## Whether the clocks can be read here.
func readable() -> bool:
	return not _stats.is_empty()

## How long the worker threads have run, all together (usec); -1 where that cannot be read.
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

## Looks begin again from now (after a marker): the threads' clocks read as they stand, not yet compiled.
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

## Whether the compiles asked for are through (asked once a frame, after restart() and a marker): no thread in a long
## unbroken run for CLEAR_MS. True where the clocks cannot be read.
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

## Whether every worker thread has had a break since restart() (asked once a frame after a marker): a compile keeps its
## thread in one unbroken run from start to end, and every compile asked for before the marker had started when the
## marker ran, so a thread that broke off since has finished its own. Where nothing compiles this is true within a look
## or two, not CLEAR_MS on: ShaderWarmup's rule where the stamp proves the caches warm (FIX.821 P2: the fixed quiet
## wait was most of each pipeline's 100-150 ms). A thread kept busy by the game's long jobs keeps it false, as
## compiled() does. True where the clocks cannot be read.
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

## Thread `index`'s time running or waiting to run (schedstat's first two fields, usec): a compile pushed off its core
## by the game is still one run. -1 where it cannot be read.
func _runnable_usec(index: int) -> int:
	var file := FileAccess.open(_stats[index], FileAccess.READ)
	if file == null:
		return -1
	var fields: PackedStringArray = file.get_line().split(" ")
	return (fields[0].to_int() + (fields[1].to_int() if fields.size() > 1 else 0)) / 1000
