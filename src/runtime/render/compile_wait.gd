class_name CompileWait
extends RefCounted

const HOLD_USEC: int = 10000
const LOOK_USEC: int = 100

static var _shared: CompileWait = null

var _threads: int = 0
var _next: int = 1
var _proven: int = 0
var _generation: int = 0
var _rounds: int = 0
var _topped_frame: int = -1
var _posted: PackedInt64Array = []
var _lock := Mutex.new()
var _marking: int = 0
var _seen: Dictionary[int, bool] = {}
var _overrun: bool = false


static func shared() -> CompileWait:
	if _shared == null:
		_shared = new()
	return _shared


static func pool_threads() -> int:
	var setting: int = int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	return setting if setting >= 0 else OS.get_processor_count()


static func pipelines_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


func _init(pool: int = -1) -> void:
	_threads = pool if pool >= 0 else pool_threads()


func threads() -> int:
	return _threads


func ticket() -> int:
	return _next


func proven() -> int:
	return _proven


func rounds() -> int:
	return _rounds


func seen() -> int:
	_lock.lock()
	var count: int = _seen.size()
	_lock.unlock()
	return count


func overrun() -> bool:
	return _overrun


func through(wanted: int) -> bool:
	if wanted <= _proven:
		return true
	_advance()
	return wanted <= _proven


func _advance() -> void:
	_reap()
	if _threads <= 0:
		_proven = _next
		_next += 1
		return
	if _generation == 0:
		_generation = _next
		_next += 1
		_lock.lock()
		_marking = _generation
		_seen.clear()
		_lock.unlock()
		_rounds = 0
		_post_round()
		return
	_lock.lock()
	var count: int = _seen.size()
	_lock.unlock()
	if count > _threads and not _overrun:
		_overrun = true
		push_error("CompileWait: %d pool threads seen, %d expected: the proof does not hold" % [count, _threads])
	if count >= _threads:
		_proven = _generation
		_generation = 0
		_lock.lock()
		_marking = 0
		_lock.unlock()
		return
	if _posted.is_empty() and _topped_frame != Engine.get_process_frames():
		_post_round()


func _post_round() -> void:
	_rounds += 1
	_topped_frame = Engine.get_process_frames()
	var generation: int = _generation
	for index: int in range(maxi(_threads - seen(), 1)):
		_posted.append(Workers.start(_mark.bind(generation), null, true, "CompileWait marker"))


func _reap() -> void:
	var left: PackedInt64Array = []
	for task: int in _posted:
		if Workers.is_done(task):
			Workers.wait(task)
			Workers.forget(task)
		else:
			left.append(task)
	_posted = left


func _mark(generation: int) -> void:
	var thread: int = Threads.current()
	_lock.lock()
	if generation != _marking:
		_lock.unlock()
		return
	_seen[thread] = true
	_lock.unlock()
	var until: int = Time.get_ticks_usec() + HOLD_USEC
	while Time.get_ticks_usec() < until:
		_lock.lock()
		var met: bool = generation != _marking or _seen.size() >= _threads
		_lock.unlock()
		if met:
			return
		OS.delay_usec(LOOK_USEC)
