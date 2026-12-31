class_name Workers
extends RefCounted

const ENGINE_RESERVE: int = 2
const QUEUED_SHARE: float = 0.5

class FirstRun:
	var task: int = -1
	var waited: bool = false

class Lanes:
	var _task: Callable
	var _count: int = 0
	var _next: int = 0
	var _lock := Mutex.new()
	var _first_done: Semaphore = null

	func _init(task: Callable, count: int, first: bool) -> void:
		_task = task
		_count = count
		if first:
			_first_done = Semaphore.new()

	func take() -> int:
		_lock.lock()
		var item: int = _next
		_next += 1
		_lock.unlock()
		return item if item < _count else -1

	func run() -> void:
		var item: int = take()
		while item >= 0:
			if item > 0 and _first_done != null:
				_first_done.wait()
			_task.call(item)
			if item == 0 and _first_done != null:
				_first_done.post(_count - 1)
			item = take()

class State:
	var first_runs: Dictionary[String, FirstRun] = {}
	var fanned: Dictionary[String, bool] = {}
	var waited: Dictionary[int, bool] = {}
	var lanes_lock := Mutex.new()
	var queued_running: int = 0
	var jobs_lock := Mutex.new()
	var job_serial: int = 0
	var running_name: Dictionary[int, String] = {}
	var running_since: Dictionary[int, int] = {}
	var ran_worst: Dictionary[String, int] = {}
	var let_go: PackedInt64Array = []
	var owed: Dictionary[int, bool] = {}
	var wakes_lock := Mutex.new()
	var wakes: PackedInt64Array = []

static var _s: State = State.new()

static func pool_threads() -> int:
	var set_to: Variant = ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)
	return set_to if set_to is int and set_to > 0 else OS.get_processor_count()

static func low_priority_threads() -> int:
	var set_to: Variant = ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3)
	var ratio: float = set_to if set_to is float else 0.3
	var threads: int = pool_threads()
	return clampi(int(threads * ratio), 1, maxi(1, threads - 1))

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

static func _timed(work: Callable, name: String, jobs: State) -> void:
	jobs.jobs_lock.lock()
	jobs.job_serial += 1
	var serial: int = jobs.job_serial
	jobs.running_name[serial] = name
	jobs.running_since[serial] = Time.get_ticks_msec()
	jobs.jobs_lock.unlock()
	work.call()
	jobs.jobs_lock.lock()
	var took: int = Time.get_ticks_msec() - jobs.running_since[serial]
	jobs.running_name.erase(serial)
	jobs.running_since.erase(serial)
	var worst: int = jobs.ran_worst.get(name, 0)
	jobs.ran_worst[name] = maxi(worst, took)
	jobs.jobs_lock.unlock()

static func take_long_jobs(least_ms: int) -> PackedStringArray:
	var now: int = Time.get_ticks_msec()
	var found: PackedStringArray = []
	_s.jobs_lock.lock()
	for serial: int in _s.running_since:
		if now - _s.running_since[serial] >= least_ms:
			found.append("%s running %d ms" % [_s.running_name[serial], now - _s.running_since[serial]])
	for name: String in _s.ran_worst:
		if _s.ran_worst[name] >= least_ms:
			found.append("%s ran %d ms" % [name, _s.ran_worst[name]])
	_s.ran_worst.clear()
	_s.jobs_lock.unlock()
	return found

static func let_go(task: int) -> void:
	if task >= 0:
		_s.let_go.append(task)

static func collect_let_go() -> void:
	var out: PackedInt64Array = []
	for task: int in _s.let_go:
		if Workers.is_done(task):
			Workers._end_let_go(task)
		else:
			out.append(task)
	_s.let_go = out

static func _end_let_go(task: int) -> void:
	for key: String in _s.first_runs:
		Workers.finished(task, key)
	Workers.wait_and_forget(task)

static func owe(task: int) -> void:
	if task >= 0:
		_s.owed[task] = true

static func wake_a_free_thread() -> void:
	_s.wakes_lock.lock()
	var out: PackedInt64Array = []
	for wake: int in _s.wakes:
		if WorkerThreadPool.is_task_completed(wake):
			WorkerThreadPool.wait_for_task_completion(wake)
		else:
			out.append(wake)
	out.append(WorkerThreadPool.add_task(Callable(Time, &"get_ticks_msec"), true, "wake a free thread"))
	_s.wakes = out
	_s.wakes_lock.unlock()

static func _end_wakes() -> void:
	_s.wakes_lock.lock()
	var out: PackedInt64Array = _s.wakes
	_s.wakes = []
	_s.wakes_lock.unlock()
	for wake: int in out:
		WorkerThreadPool.wait_for_task_completion(wake)

static func end_all() -> void:
	Workers._end_wakes()
	var out: PackedInt64Array = _s.let_go
	_s.let_go = []
	for task: int in out:
		Workers._end_let_go(task)
	var owing: Array[int] = _s.owed.keys()
	for task: int in owing:
		Workers.wait(task)

static func let_go_out() -> int:
	return _s.let_go.size()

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
	var name: String = description if not description.is_empty() else key_of(work)
	var job: Callable = Workers._timed.bind(Workers._counted.bind(work, _s) if queued else work,
		name if not name.is_empty() else "unnamed", _s)
	var task: int = WorkerThreadPool.add_task(job, high, description)
	if not gate.is_empty() and not _s.first_runs.has(gate):
		var first := FirstRun.new()
		first.task = task
		_s.first_runs[gate] = first
	return task

static func start_fan_out(task: Callable, count: int, label: String) -> int:
	if count <= 0 or not FanOut.may_fan_out():
		return FanOut.start(task, count, label, false)
	var lanes := Lanes.new(task, count, count > 1 and Workers._first_fan_out(label))
	return FanOut.start(Workers._lane.bind(lanes), mini(count, Workers.low_priority_threads()), label, false)

static func _lane(_index: int, lanes: Lanes) -> void:
	Workers.wake_a_free_thread()
	lanes.run()

static func _first_fan_out(label: String) -> bool:
	_s.jobs_lock.lock()
	var first: bool = not _s.fanned.has(label)
	_s.fanned[label] = true
	_s.jobs_lock.unlock()
	return first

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
	_s.owed.erase(task)
	if not _s.waited.has(task):
		WorkerThreadPool.wait_for_task_completion(task)
		_s.waited[task] = true
	Workers.finished(task, key)

static func wait_and_forget(task: int, key: String = "") -> void:
	Workers.wait(task, key)
	Workers.forget(task)

static func is_done(task: int) -> bool:
	return _s.waited.has(task) or WorkerThreadPool.is_task_completed(task)

static func was_waited(task: int) -> bool:
	return _s.waited.has(task)

static func waited_count() -> int:
	return _s.waited.size()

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
