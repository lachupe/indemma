# tier: fast timeout=120
extends "res://tests/test_support.gd"

const STUCK_MS: int = 1500
const FOR_MS: int = 60000
const WAYS: Array[String] = ["at once", "threads settled first", "one later wake"]

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func round_of(way: int, serial: int) -> int:
	var gate := Semaphore.new()
	var began := Semaphore.new()
	var items: int = Workers.pool_threads() * 2
	var work: Callable = func(_k: int) -> void:
		began.post()
		gate.wait()
	var group: int = WorkerThreadPool.add_group_task(work, items, -1, false, "race %d" % serial)
	began.wait()
	if way == 1:
		for _k: int in Workers.low_priority_threads() - 1:
			began.wait()
		OS.delay_msec(5)
	var urgent: int = WorkerThreadPool.add_task(func() -> void: pass, true, "urgent")
	var from: int = Time.get_ticks_usec()
	var wake: int = -1
	if way == 2:
		OS.delay_msec(5)
		wake = WorkerThreadPool.add_task(func() -> void: pass, true, "wake")
	while not WorkerThreadPool.is_task_completed(urgent) and Time.get_ticks_usec() - from < STUCK_MS * 1000:
		OS.delay_usec(50)
	var took: int = Time.get_ticks_usec() - from if WorkerThreadPool.is_task_completed(urgent) else -1
	for _k: int in items:
		gate.post()
	WorkerThreadPool.wait_for_group_task_completion(group)
	WorkerThreadPool.wait_for_task_completion(urgent)
	if wake >= 0:
		WorkerThreadPool.wait_for_task_completion(wake)
	return took

func run() -> void:
	var rounds: Array[int] = [0, 0, 0]
	var stuck: Array[int] = [0, 0, 0]
	var most: Array[int] = [0, 0, 0]
	var until: int = Time.get_ticks_msec() + FOR_MS
	var serial: int = 0
	while Time.get_ticks_msec() < until:
		var way: int = serial % 3
		var took: int = round_of(way, serial)
		serial += 1
		rounds[way] += 1
		if took < 0:
			stuck[way] += 1
		most[way] = maxi(most[way], took)
	print("race: threads %d low %d" % [Workers.pool_threads(), Workers.low_priority_threads()])
	for way: int in 3:
		print("race: %s rounds %d stuck %d slowest_us %d" % [WAYS[way], rounds[way], stuck[way], most[way]])
	end_test(0)
