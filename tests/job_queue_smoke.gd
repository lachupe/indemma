# tier: fast
extends "res://tests/test_support.gd"

# JobQueue (src/runtime/core/job_queue.gd, docs/current/architecture.md, "Core services"), without a map: the stamps, a result taken
# up on the main thread, a result dropped when its owner's stamp moved or the owner was cancelled while it ran, the
# per-frame cap, a poll that never waits for a job still running, and a take_up that bumps its owner.
#
#   ./run.sh --headless --script tests/job_queue_smoke.gd

var failed: bool = false

## Work that waits at a gate the test opens, so that the test can bump or cancel while it runs.
class Gate:
	var semaphore := Semaphore.new()
	## Written by the worker only, read once the job is done.
	var ran_on: Dictionary = {}

	func work(value: int) -> int:
		semaphore.wait()
		ran_on[value] = OS.get_thread_caller_id()
		return value * 2

	func open(times: int = 1) -> void:
		for i: int in range(times):
			semaphore.post()

## Work that records when it starts and waits at a gate: three methods, three keys never run before (JobQueue holds
## the later jobs of a work until its first has finished, godot#124010).
class Probe:
	var semaphore := Semaphore.new()
	var lock := Mutex.new()
	## Written by the workers under `lock`.
	var started: Array[int] = []

	func note(value: int) -> int:
		lock.lock()
		started.append(value)
		lock.unlock()
		semaphore.wait()
		return value * 2

	func cold(value: int) -> int:
		return note(value)

	func bumped(value: int) -> int:
		return note(value)

	func drained(value: int) -> int:
		return note(value)

	func left(value: int) -> int:
		return note(value)

	func shared(value: int) -> int:
		return note(value)

	func count() -> int:
		lock.lock()
		var size: int = started.size()
		lock.unlock()
		return size

	func has(value: int) -> bool:
		lock.lock()
		var found: bool = value in started
		lock.unlock()
		return found

	func open(times: int = 1) -> void:
		for i: int in range(times):
			semaphore.post()

## Work that returns at once.
static func double(value: int) -> int:
	return value * 2

var taken: Array[int] = []
var taken_on_main: bool = true

func take(result: Variant) -> void:
	taken_on_main = taken_on_main and OS.get_thread_caller_id() == OS.get_main_thread_id()
	taken.append(int(result))

## Polls once a frame until nothing is pending or `frames` have gone.
func poll_out(jobs: JobQueue, frames: int = 300, most: int = 4) -> int:
	var total: int = 0
	for frame: int in range(frames):
		total += jobs.poll(most)
		if jobs.pending() == 0:
			break
		await process_frame
	return total

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await check_stamps()
	await check_taken_up()
	await check_dropped_on_bump()
	await check_cancel()
	await check_cap()
	await check_reentrant()
	await check_first_run_alone()
	await check_first_run_waited_by_other_queue()
	print("Job queue smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_stamps() -> void:
	var jobs := JobQueue.new()
	check(jobs.stamp(&"a") == 0, "an owner's stamp starts at 0")
	check(jobs.bump(&"a") == 1 and jobs.stamp(&"a") == 1, "bump() moves it on and returns it")
	check(jobs.stamp(&"b") == 0, "each owner has its own")
	check(not jobs.busy(&"a") and jobs.pending() == 0 and jobs.poll() == 0, "an empty queue is idle")

func check_taken_up() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	var first: int = jobs.run(&"a", jobs.stamp(&"a"), double.bind(21), take)
	var second: int = jobs.run(&"a", jobs.stamp(&"a"), double.bind(5), take)
	check(second != first, "each job has a handle of its own")
	check(jobs.busy(&"a") and not jobs.busy(&"b"), "busy while its job is pending, for that owner only")
	var total: int = await poll_out(jobs)
	check(total == 2 and taken == [42, 10], "both results taken up, in the order asked: %s" % [taken])
	check(taken_on_main, "take_up runs on the main thread")
	check(not jobs.busy(&"a"), "not busy once taken up")
	# A running job: poll() does not wait for it.
	var gate := Gate.new()
	taken.clear()
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(4), take)
	var at: int = Time.get_ticks_msec()
	var now: int = jobs.poll()
	check(now == 0 and jobs.busy(&"a"), "poll() leaves a running job alone")
	timing_check(Time.get_ticks_msec() - at < 50, "and returns at once (under 50 ms)")
	gate.open()
	await poll_out(jobs)
	check(taken == [8], "and takes it up once done: %s" % [taken])
	check(int(gate.ran_on.get(4, OS.get_main_thread_id())) != OS.get_main_thread_id(), "the work ran on a worker")

func check_dropped_on_bump() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	var gate := Gate.new()
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(1), take)
	jobs.run(&"b", jobs.stamp(&"b"), gate.work.bind(2), take)
	jobs.bump(&"a")
	check(not jobs.busy(&"a") and jobs.busy(&"b"), "a job whose stamp moved no longer counts as busy")
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(3), take)
	gate.open(3)
	await poll_out(jobs)
	taken.sort()
	check(taken == [4, 6], "the stale job's result is dropped, the others taken up: %s" % [taken])
	check(jobs.pending() == 0, "and the stale job is released: %d pending" % jobs.pending())
	# A job asked for under a stamp given by hand, already stale.
	taken.clear()
	jobs.run(&"a", 0, double.bind(9), take)
	await poll_out(jobs)
	check(taken.is_empty(), "a job asked under an old stamp is dropped")

func check_cancel() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	var gate := Gate.new()
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(1), take)
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(2), take)
	jobs.run(&"b", jobs.stamp(&"b"), gate.work.bind(3), take)
	jobs.cancel(&"a")
	check(jobs.stamp(&"a") == 0, "cancel() leaves the stamp where it was")
	check(not jobs.busy(&"a") and jobs.busy(&"b"), "a cancelled owner is not busy, another still is")
	jobs.run(&"a", jobs.stamp(&"a"), gate.work.bind(4), take)
	check(jobs.busy(&"a"), "a job asked for after the cancel counts")
	gate.open(4)
	await poll_out(jobs)
	taken.sort()
	check(taken == [6, 8], "the cancelled jobs are dropped, the others taken up: %s" % [taken])
	# drain() waits for all; the results stay for the next poll().
	taken.clear()
	for value: int in range(3):
		jobs.run(&"a", jobs.stamp(&"a"), double.bind(value), take)
	jobs.drain()
	check(jobs.pending() == 3 and taken.is_empty(), "drain() waits without taking up")
	check(jobs.poll() == 3 and taken == [0, 2, 4], "the next poll() takes them up: %s" % [taken])

func check_cap() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	for value: int in range(10):
		jobs.run(&"a", jobs.stamp(&"a"), double.bind(value), take)
	# Stale ones finished in between do not count against the cap.
	var gate := Gate.new()
	jobs.run(&"b", jobs.stamp(&"b"), gate.work.bind(100), take)
	jobs.bump(&"b")
	gate.open()
	jobs.drain()
	var counts: Array[int] = [jobs.poll(4), jobs.poll(4), jobs.poll(4), jobs.poll(4)]
	check(counts == [4, 4, 2, 0], "at most max_results a poll: %s" % [counts])
	check(taken.size() == 10 and taken[0] == 0 and taken[9] == 18, "all ten, in order: %s" % [taken])
	check(jobs.pending() == 0, "nothing left")

func check_reentrant() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	# The first take_up bumps its owner and asks for a new job: the second, of the old stamp, is dropped in the same poll.
	var first := func(result: Variant) -> void:
		take(result)
		jobs.bump(&"a")
		jobs.run(&"a", jobs.stamp(&"a"), double.bind(50), take)
	jobs.run(&"a", jobs.stamp(&"a"), double.bind(1), first)
	jobs.run(&"a", jobs.stamp(&"a"), double.bind(2), take)
	jobs.drain()
	check(jobs.poll() == 1 and taken == [2], "a take_up that bumps drops the rest of its stamp in that poll: %s" % [taken])
	await poll_out(jobs)
	check(taken == [2, 100], "and the job it asked for is taken up later: %s" % [taken])

## A work's first job runs alone; its later ones wait, unstarted, until it has finished, then run together. A held job
## whose stamp moves is never started; drain() starts and waits for held ones, drain(false) drops them.
func check_first_run_alone() -> void:
	taken.clear()
	var jobs := JobQueue.new()
	var probe := Probe.new()
	for value: int in [1, 2, 3]:
		jobs.run(&"p", jobs.stamp(&"p"), probe.cold.bind(value), take)
	var until: int = Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < until:
		jobs.poll(0)
		OS.delay_msec(5)
	check(probe.count() == 1 and jobs.pending() == 3 and jobs.busy(&"p"),
		"the first job of a work runs alone, the others held: %d started, %d pending" % [probe.count(), jobs.pending()])
	probe.open(3)
	await poll_out(jobs)
	check(taken == [2, 4, 6], "then all are taken up in the order asked: %s" % [taken])
	# Warm now: two more start together.
	if OS.get_processor_count() > 1:
		jobs.run(&"p", jobs.stamp(&"p"), probe.cold.bind(4), take)
		jobs.run(&"p", jobs.stamp(&"p"), probe.cold.bind(5), take)
		until = Time.get_ticks_msec() + 2000
		while probe.count() < 5 and Time.get_ticks_msec() < until:
			OS.delay_msec(5)
		check(probe.count() == 5, "once it has run, its jobs run together: %d started" % probe.count())
		probe.open(2)
		await poll_out(jobs)
	# A held job whose stamp moves is dropped unstarted.
	taken.clear()
	jobs.run(&"q", jobs.stamp(&"q"), probe.bumped.bind(10), take)
	jobs.run(&"q", jobs.stamp(&"q"), probe.bumped.bind(11), take)
	jobs.bump(&"q")
	probe.open()
	await poll_out(jobs)
	check(not probe.has(11) and jobs.pending() == 0 and taken.is_empty(),
		"a held job made stale is never started: %s taken, %d pending" % [taken, jobs.pending()])
	# drain() with held jobs: started and waited for, the results left for poll().
	taken.clear()
	probe.open(3)
	for value: int in [20, 21, 22]:
		jobs.run(&"r", jobs.stamp(&"r"), probe.drained.bind(value), take)
	jobs.drain()
	check(jobs.pending() == 3 and taken.is_empty(), "drain() starts and waits for held jobs: %d pending" % jobs.pending())
	check(jobs.poll() == 3 and taken == [40, 42, 44], "and the next poll() takes them up in order: %s" % [taken])
	# drain(false), leaving the tree (FIX.190): the held jobs are dropped unstarted, the running one waited for.
	taken.clear()
	for value: int in [30, 31, 32]:
		jobs.run(&"s", jobs.stamp(&"s"), probe.left.bind(value), take)
	probe.open(1)
	jobs.drain(false)
	check(probe.has(30) and not probe.has(31) and not probe.has(32), "drain(false) starts no held job: only the first ran")
	jobs.poll()
	check(taken == [60] and jobs.pending() == 0, "and the next poll() takes up the first's result and drops the rest: %s" % [taken])

## FIX.423: a key's first run in one queue, its task waited for by another queue's drain() (Workers.wait_first); the first
## queue's poll() must then know the job is done without asking the pool about the freed id. The pool's message cannot be
## captured, so the record of the wait (Workers.was_waited) and the job's result stand for it.
func check_first_run_waited_by_other_queue() -> void:
	taken.clear()
	var first := JobQueue.new()
	var second := JobQueue.new()
	var probe := Probe.new()
	first.run(&"a", first.stamp(&"a"), probe.shared.bind(1), take)
	second.run(&"b", second.stamp(&"b"), probe.shared.bind(2), take)
	var until: int = Time.get_ticks_msec() + 2000
	while probe.count() < 1 and Time.get_ticks_msec() < until:
		OS.delay_msec(5)
	probe.open(2)
	second.drain()
	var key: String = Workers.key_of(probe.shared.bind(1))
	check(Workers.is_warm(key), "the key is warm once the other queue drained it")
	check(first.poll() == 1 and taken == [2], "the first queue takes its job up after the other waited its task: %s" % [taken])
	check(second.poll() == 1 and taken == [2, 4], "and the second its own: %s" % [taken])
	check(first.pending() == 0 and second.pending() == 0, "nothing is left pending")
