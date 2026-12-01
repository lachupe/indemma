class_name Workers
extends RefCounted

# The one way GDScript reaches a thread (ARCH.23): `start()` for a task on WorkerThreadPool, `thread()` for a thread
# of its own. A call to WorkerThreadPool.add_task() or Thread.new() elsewhere in src/ and tools/ is counted by
# tests/architecture_smoke.gd ("add_task", "thread_new") and only goes down.
#
# The first run of a work's code (godot#124010, CHANGELOG 2026-10-01; FanOut for numbered items): GDScript caches an
# operator's evaluator the first time it runs where the compiler could not tell its operands' types, writing the
# types before the evaluator with no ordering. Two workers in the same code's first run at once can call an evaluator
# not written yet (signal 11) or read a result type not written yet (a silent null). So the first start of a `key`
# runs alone: start() of the same key answers -1 (not handed to the pool) until it has finished, and the caller
# asks again later (JobQueue's poll()/run()). A start with no key is not held, as before. Then only the concurrency of
# a key's very first runs is lost, a frame or so once per process.
#   - The key is whatever the caller names the code by; JobQueue uses key_of(): the work's script and method, not the
#     object (an object's id can come back for another object once freed, a script stays). Several lambdas of one
#     script share a key: that costs concurrency, not safety.
#   - What it does not cover: the branches the first run did not take; another work running the same functions
#     (the ground's and the room plans' lanes, GroundJobs and RoomPlans, cover theirs: they serialise whole bodies,
#     not only a first run); the main thread running them beside a worker; and a script compiled again in place
#     (tests only), whose caches are cold while its key stays warm.
#   - The table is static because the engine's cache is the process's, not a queue's. Main thread only, like the
#     queues' bookkeeping; one entry per key, never cleared.

## A key's first run: its task, and whether the task has been waited for (its id is then freed and must not be asked about).
class FirstRun:
	var task: int = -1
	var waited: bool = false

## Each key that has been started: null once its first run has finished (warm), else that first run, still going.
## A key not here has never run.
static var _first_runs: Dictionary[String, FirstRun] = {}

## The task ids waited for through here whose owner has not let go yet: a freed id must never reach the pool again
## (is_task_completed on it prints "Invalid Task ID"), and a first run's task can be waited by another queue's drain.
static var _waited: Dictionary[int, bool] = {}

## Starts `work` on a WorkerThreadPool thread and returns the task id. With a `key` (a non-empty String), the key's
## first start runs alone: while it has not finished, nothing is started and -1 is returned. `high` is the pool's
## high priority; `description` shows in the engine's profiler.
static func start(work: Callable, key: Variant = null, high: bool = false, description: String = "") -> int:
	var gate: String = key if key is String else ""
	if not gate.is_empty():
		Workers.settle(gate)
		if _first_runs.has(gate) and _first_runs[gate] != null:
			return -1
	var task: int = WorkerThreadPool.add_task(work, high, description)
	if not gate.is_empty() and not _first_runs.has(gate):
		var first := FirstRun.new()
		first.task = task
		_first_runs[gate] = first
	return task

## Starts a thread of its own on `work` and returns it; the caller waits for it (`wait_to_finish()`). A thread that
## could not start is returned as it is (`is_started()` false).
static func thread(work: Callable) -> Thread:
	var made := Thread.new()
	made.start(work)
	return made

## The key a work is held by: its script and method; "" where it has no script (never held).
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

## Whether `key`'s first run has finished (warm). settle() first.
static func is_warm(key: String) -> bool:
	Workers.settle(key)
	return _first_runs.has(key) and _first_runs[key] == null

## Marks `key` warm once its first run has finished. Never asks about a task waited for.
static func settle(key: String) -> void:
	var first: FirstRun = _first_runs.get(key, null)
	if first == null:
		return
	if first.waited or Workers.is_done(first.task):
		_first_runs[key] = null

## Waits for `task`, started under `key` ("" for none), on the main thread; where it was its key's first run, the key is
## warm and the table lets go of it.
static func wait(task: int, key: String = "") -> void:
	if not _waited.has(task):
		WorkerThreadPool.wait_for_task_completion(task)
		_waited[task] = true
	Workers.finished(task, key)

## Whether `task` has finished: waited for through here, or done in the pool. The one way to ask, so a freed id is never asked about.
static func is_done(task: int) -> bool:
	return _waited.has(task) or WorkerThreadPool.is_task_completed(task)

## Whether `task` was waited for through here (its id is freed).
static func was_waited(task: int) -> bool:
	return _waited.has(task)

## The owner of `task` is done with it for good: the record of its wait can go.
static func forget(task: int) -> void:
	_waited.erase(task)

## `task` has been waited for: if it was its key's first run, the key is warm.
static func finished(task: int, key: String) -> void:
	if key.is_empty():
		return
	var first: FirstRun = _first_runs.get(key, null)
	if first != null and first.task == task:
		_first_runs[key] = null

## Waits for `key`'s first run where it is still going and has not been waited for (a job held behind it, drained).
static func wait_first(key: String) -> void:
	var first: FirstRun = _first_runs.get(key, null)
	if first != null and not first.waited:
		Workers.wait(first.task, key)
		first.waited = true
