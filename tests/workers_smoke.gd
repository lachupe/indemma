# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

class Held:
	var semaphore := Semaphore.new()
	var lock := Mutex.new()
	var started: Array[int] = []

	func work(value: int) -> int:
		lock.lock()
		started.append(value)
		lock.unlock()
		semaphore.wait()
		return value

	func has(value: int) -> bool:
		lock.lock()
		var found: bool = started.has(value)
		lock.unlock()
		return found

func started(held: Held, value: int) -> bool:
	var until: int = Time.get_ticks_msec() + 2000
	while not held.has(value) and Time.get_ticks_msec() < until:
		OS.delay_msec(2)
	return held.has(value)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_first_run_alone()
	check_let_go_ends_first_run()
	check_no_key_not_held()
	check_key_of()
	check_thread()
	check_queued_jobs_leave_lanes()
	check_long_jobs_named()
	print("Workers smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_first_run_alone() -> void:
	var held := Held.new()
	var first: int = Workers.start(held.work.bind(1), "workers_smoke:alone")
	check(first >= 0, "the first start of a key goes to the pool")
	check(started(held, 1), "and runs")
	var second: int = Workers.start(held.work.bind(2), "workers_smoke:alone")
	check(second == -1, "a second start of the same key, while the first runs, is held: %d" % second)
	OS.delay_msec(50)
	check(not held.has(2), "and has not run")
	check(not Workers.is_warm("workers_smoke:alone"), "the key is not warm while its first run goes")
	var other: int = Workers.start(held.work.bind(3), "workers_smoke:beside")
	check(other >= 0 and started(held, 3), "a start of another key runs beside it")
	held.semaphore.post(2)
	Workers.wait(first, "workers_smoke:alone")
	Workers.wait(other, "workers_smoke:beside")
	check(Workers.is_warm("workers_smoke:alone"), "the key is warm once its first run was waited for")
	var later: int = Workers.start(held.work.bind(4), "workers_smoke:alone")
	check(later >= 0 and started(held, 4), "and a later start of it runs at once")
	held.semaphore.post()
	WorkerThreadPool.wait_for_task_completion(later)
	var done := Held.new()
	done.semaphore.post()
	var task: int = Workers.start(done.work.bind(5), "workers_smoke:finished")
	while not WorkerThreadPool.is_task_completed(task):
		OS.delay_msec(2)
	var after: int = Workers.start(done.work.bind(6), "workers_smoke:finished")
	check(after >= 0, "a first run that has finished lets the key's next start through")
	done.semaphore.post()
	WorkerThreadPool.wait_for_task_completion(task)
	WorkerThreadPool.wait_for_task_completion(after)

func check_let_go_ends_first_run() -> void:
	var key: String = "workers_smoke:let_go"
	for collect: Callable in [Workers.collect_let_go, Workers.end_all]:
		var held := Held.new()
		held.semaphore.post()
		var task: int = Workers.start(held.work.bind(20), key)
		check(task >= 0, "a first run to let go starts under %s" % key)
		Workers.let_go(task)
		while not WorkerThreadPool.is_task_completed(task):
			OS.delay_msec(2)
		collect.call()
		check(Workers.is_warm(key), "a first run let go and collected leaves its key warm, not on a task the pool forgot")
		held.semaphore.post()
		var again: int = Workers.start(held.work.bind(21), key)
		check(again >= 0, "and the key's next start goes to the pool: %d" % again)
		if again >= 0:
			Workers.wait_and_forget(again, key)
		key += ":end"

func check_no_key_not_held() -> void:
	var held := Held.new()
	var a: int = Workers.start(held.work.bind(10))
	var b: int = Workers.start(held.work.bind(11), null, true, "workers_smoke")
	check(a >= 0 and b >= 0 and started(held, 10) and started(held, 11), "starts with no key are never held and run together")
	held.semaphore.post(2)
	WorkerThreadPool.wait_for_task_completion(a)
	WorkerThreadPool.wait_for_task_completion(b)

func check_key_of() -> void:
	var held := Held.new()
	var key: String = Workers.key_of(held.work.bind(1))
	check(not key.is_empty() and key == Workers.key_of(held.work.bind(2)), "key_of() names a work by its script and method: %s" % key)
	check(key != Workers.key_of(held.has.bind(1)), "another method of it has another key")
	check(Workers.key_of(Callable()).is_empty() and Workers.key_of(OS.get_name.bind()).is_empty(), "no script, no key")

func check_thread() -> void:
	var holder: Dictionary = {}
	var made: Thread = Workers.thread(func() -> int:
		holder["thread"] = OS.get_thread_caller_id()
		return 7)
	check(made.is_started(), "thread() starts a thread")
	check(made.wait_to_finish() == 7 and holder["thread"] != OS.get_thread_caller_id(), "and it runs off the main thread, returning its value")
	var seen: Dictionary = {}
	Workers.thread(func() -> void:
		seen["main"] = Threads.main()
		seen["id"] = Threads.current()).wait_to_finish()
	check(Threads.main() and not seen["main"], "Threads.main() is true on the main thread and false on a thread of Workers'")
	check(Threads.current() == OS.get_thread_caller_id() and seen["id"] != 0 and seen["id"] != Threads.current(),
		"Threads.current() is the caller's own id")

func check_queued_jobs_leave_lanes() -> void:
	var held := Held.new()
	var most: int = Workers.queued_most()
	check(most >= 1 and most <= maxi(Workers.pool_threads() - Workers.ENGINE_RESERVE, 1),
		"the queues may hold at most the pool's threads less the engine's reserve: %d of %d" % [most, Workers.pool_threads()])
	var tasks: Array[int] = []
	for value: int in range(most):
		tasks.append(Workers.start(held.work.bind(100 + value), "workers_smoke:queued:%d" % value, true, "workers_smoke queued", true))
	check(tasks.all(func(task: int) -> bool: return task >= 0), "the queues' jobs start up to their bound")
	check_eq(Workers.queued_running(), most, "each counts while it runs")
	check_eq(Workers.start(held.work.bind(200), "workers_smoke:queued:over", true, "workers_smoke queued", true), -1,
		"one more queued job is held (-1) while the bound is reached")
	var engine_done := [false]
	var engine: int = Workers.start(func() -> void: engine_done[0] = true, null, true, "workers_smoke engine-like")
	var until: int = Time.get_ticks_msec() + 5000
	while not WorkerThreadPool.is_task_completed(engine) and Time.get_ticks_msec() < until:
		OS.delay_msec(2)
	check(WorkerThreadPool.is_task_completed(engine) and engine_done[0], "a high task beside the queues' jobs still runs while they all wait")
	WorkerThreadPool.wait_for_task_completion(engine)
	for task: int in tasks:
		held.semaphore.post()
	for task: int in tasks:
		Workers.wait(task, "")
		Workers.forget(task)
	check_eq(Workers.queued_running(), 0, "a finished queued job frees its lane")

func named(lines: PackedStringArray, start: String) -> bool:
	for line: String in lines:
		if line.begins_with(start):
			return true
	return false

func check_long_jobs_named() -> void:
	var held := Held.new()
	Workers.take_long_jobs(0)
	var task: int = Workers.start(held.work.bind(300), null, true, "workers_smoke long")
	check(started(held, 300), "a job runs")
	var running: PackedStringArray = Workers.take_long_jobs(0)
	check(named(running, "workers_smoke long running"), "a job running past the least is named while it runs: %s" % [running])
	check(not named(Workers.take_long_jobs(600000), "workers_smoke long"), "and not under a least it has not reached")
	held.semaphore.post()
	WorkerThreadPool.wait_for_task_completion(task)
	var ended: PackedStringArray = Workers.take_long_jobs(0)
	check(named(ended, "workers_smoke long ran"), "once it ends it is named with its time: %s" % [ended])
	check(not named(Workers.take_long_jobs(0), "workers_smoke long"), "and taking forgets it")
