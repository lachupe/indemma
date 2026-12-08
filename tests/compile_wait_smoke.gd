# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var _lock := Mutex.new()
var _threads_seen: Dictionary[int, bool] = {}
var _ended: Array[int] = []


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var wait := CompileWait.new()
	await check_threads(wait)
	await check_idle(wait)
	for count: int in [1, wait.threads(), wait.threads() * 2]:
		await check_queued(wait, count, true, false)
	await check_queued(wait, wait.threads() * 2, true, true)
	check(not wait.overrun(), "no more pool threads were seen than the pool has")
	var shared: CompileWait = CompileWait.shared()
	check(shared == CompileWait.shared(), "one shared proof")
	check_no_pool()
	end_test(1 if failed else 0)


func check_threads(wait: CompileWait) -> void:
	var tasks: Array[int] = []
	for index: int in range(wait.threads() * 4):
		tasks.append(WorkerThreadPool.add_task(_note_thread, true))
	for task: int in tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	check_eq(_threads_seen.size(), wait.threads(), "the pool's threads as CompileWait derives them are the threads that run tasks")
	await process_frame


func _note_thread() -> void:
	_lock.lock()
	_threads_seen[OS.get_thread_caller_id()] = true
	_lock.unlock()
	OS.delay_msec(20)


func check_no_pool() -> void:
	var wait := CompileWait.new(0)
	var wanted: int = wait.ticket()
	check(wait.through(wanted), "with no pool threads a ticket is proven when asked")
	check(wait.ticket() > wanted, "with no pool threads the next ticket is a new one")


func check_idle(wait: CompileWait) -> void:
	var wanted: int = wait.ticket()
	var frames: int = 0
	while not wait.through(wanted) and frames < 600:
		await process_frame
		frames += 1
	check(wait.through(wanted), "an idle pool is proven through (%d frames)" % frames)
	check(wait.ticket() > wanted, "a ticket after the proof waits for the next generation")


func check_queued(wait: CompileWait, count: int, high: bool, stream: bool) -> void:
	_lock.lock()
	_ended.clear()
	_lock.unlock()
	var tasks: Array[int] = []
	for index: int in range(count):
		tasks.append(WorkerThreadPool.add_task(_busy.bind(300, true), high))
	var wanted: int = wait.ticket()
	var began: int = Time.get_ticks_msec()
	while not wait.through(wanted) and Time.get_ticks_msec() - began < 30000:
		if stream:
			tasks.append(WorkerThreadPool.add_task(_busy.bind(50, false), true))
		await process_frame
	_lock.lock()
	var finished: int = _ended.size()
	_lock.unlock()
	check(wait.through(wanted), "%d tasks of 300 ms queued first: the proof arrives (stream behind: %s)" % [count, stream])
	check(finished >= count, "%d tasks queued first: the proof never comes before they have all ended (%d ended)" % [count, finished])
	for task: int in tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	await process_frame


func _busy(run_ms: int, first: bool) -> void:
	var until: int = Time.get_ticks_msec() + run_ms
	while Time.get_ticks_msec() < until:
		pass
	if not first:
		return
	_lock.lock()
	_ended.append(Time.get_ticks_msec())
	_lock.unlock()
