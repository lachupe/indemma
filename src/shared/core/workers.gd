class_name Workers
extends RefCounted

const ENGINE_RESERVE: int = 2
const QUEUED_SHARE: float = 0.5

class FirstRun:
	var task: int = -1
	var waited: bool = false

class State:
	var first_runs: Dictionary[String, FirstRun] = {}
	var waited: Dictionary[int, bool] = {}
	var lanes_lock := Mutex.new()
	var queued_running: int = 0

static var _s: State = State.new()

static func pool_threads() -> int:
	var set_to: Variant = ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)
	return set_to if set_to is int and set_to > 0 else OS.get_processor_count()

static func queued_most() -> int:
	var threads: int = pool_threads()
	return clampi(int(threads * QUEUED_SHARE), 1, maxi(threads - ENGINE_RESERVE, 1))

static func queued_running() -> int:
	_s.lanes_lock.lock()
	var running: int = _s.queued_running
	_s.lanes_lock.unlock()
	return running

static func _counted(work: Callable, lanes: State) -> void:
	work.call()
	lanes.lanes_lock.lock()
	lanes.queued_running -= 1
	lanes.lanes_lock.unlock()

static func start(work: Callable, key: Variant = null, high: bool = true, description: String = "", queued: bool = false) -> int:
	var gate: String = key if key is String else ""
	if not gate.is_empty():
		Workers.settle(gate)
		if _s.first_runs.has(gate) and _s.first_runs[gate] != null:
			return -1
	if queued:
		_s.lanes_lock.lock()
		var full: bool = _s.queued_running >= queued_most()
		if not full:
			_s.queued_running += 1
		_s.lanes_lock.unlock()
		if full:
			return -1
	var task: int = WorkerThreadPool.add_task(Workers._counted.bind(work, _s) if queued else work, high, description)
	if not gate.is_empty() and not _s.first_runs.has(gate):
		var first := FirstRun.new()
		first.task = task
		_s.first_runs[gate] = first
	return task

static func thread(work: Callable) -> Thread:
	var made := Thread.new()
	made.start(work)
	return made

static func key_of(work: Callable) -> String:
	if not work.is_valid():
		return ""
	var object: Object = work.get_object()
	if object == null:
		return ""
	var script: Script = object as Script
	if script == null:
		script = object.get_script()
	if script == null:
		return ""
	return "%d:%s" % [script.get_instance_id(), work.get_method()]

static func is_warm(key: String) -> bool:
	Workers.settle(key)
	return _s.first_runs.has(key) and _s.first_runs[key] == null

static func settle(key: String) -> void:
	var first: FirstRun = _s.first_runs.get(key, null)
	if first == null:
		return
	if first.waited or Workers.is_done(first.task):
		_s.first_runs[key] = null

static func wait(task: int, key: String = "") -> void:
	if not _s.waited.has(task):
		WorkerThreadPool.wait_for_task_completion(task)
		_s.waited[task] = true
	Workers.finished(task, key)

static func is_done(task: int) -> bool:
	return _s.waited.has(task) or WorkerThreadPool.is_task_completed(task)

static func was_waited(task: int) -> bool:
	return _s.waited.has(task)

static func forget(task: int) -> void:
	_s.waited.erase(task)

static func finished(task: int, key: String) -> void:
	if key.is_empty():
		return
	var first: FirstRun = _s.first_runs.get(key, null)
	if first != null and first.task == task:
		_s.first_runs[key] = null

static func wait_first(key: String) -> void:
	var first: FirstRun = _s.first_runs.get(key, null)
	if first != null and not first.waited:
		Workers.wait(first.task, key)
		first.waited = true
