class_name JobQueue
extends RefCounted

# Work made on WorkerThreadPool's threads and taken up on the main thread, a few results a frame, with stale ones
# dropped (docs/current/architecture.md, "Rules a change keeps" 6). It replaces the hand pollers that kept a task id, a
# holder and a join each (the instance surround's first; the horizon, the playground's threads, the geometry
# editor's and the level-0 ground's raster and mipmap jobs later).
#
# Each job belongs to an owner (a StringName) and carries the owner's stamp at the time it was asked for. An owner
# moves its stamp (bump()) when what the job was made for no longer holds -- another storey, another layout -- and a
# job finished under an older stamp is dropped: its result is discarded and its take_up is never called. So a caller
# never waits for work it no longer wants; it asks for the new work at once.
#
# Thread rules:
#   - `work` runs on a worker thread, best a static function with its snapshots bound (a Callable to a method holds
#     only its object's id, and an object freed while its task runs is then used after it was freed). It takes the
#     snapshots bound to it (values, arrays, dictionaries copied or no longer written by anyone) and returns a value.
#     It never touches a Node, a scene resource the main thread uses, MapOverlay.resolve(), side_facts() (their
#     caches are not thread-safe) or a static var without a lock of its own. Anything that must become a Node or a resource on the
#     scene is made from the result in take_up.
#   - `take_up(result)` runs on the main thread, inside poll().
#   - The queue's own bookkeeping (run, poll, bump, stamp, cancel, busy, drain) is main-thread only. A worker writes
#     nothing but its own job's holder, which the main thread reads only once WorkerThreadPool says the task is
#     done (and has been waited for), so no Mutex is needed.
#
# The first run of a work's code (godot#124010): the first job of a work -- keyed by its script and method,
# Workers.key_of(), whichever queue or owner asks for it -- runs alone, through Workers.start(); later jobs of that key
# are held (not handed to the pool) until it has finished, then started at the next poll() or run() (Workers' header
# has the reasons and what it does not cover). Then only the concurrency of a work's very first jobs is lost, a frame
# or so once per process; the main thread never runs a job itself.
#
# Who owns a queue: for now the client that uses it (InstanceSurround holds one and polls it in its _process). The
# typed contexts (package 1.6's successors) will later hand one shared queue around; there is no static instance.

## A job's work and where its result goes, and the stamp it was asked under.
class Job:
	var handle: int = 0
	var owner: StringName = &""
	var stamp: int = 0
	var task: int = -1
	var take_up: Callable
	## Written by the worker only (the key "result"), read by the main thread once the task is done.
	var holder: Dictionary = {}
	var cancelled: bool = false
	## Whether the task has been waited for (drain()), after which its id is freed and must not be asked about.
	var waited: bool = false
	## The work, kept while the job is held.
	var work: Callable
	## The work's key (Workers.key_of()), "" where it is never held.
	var key: String = ""
	## Whether the job waits, not yet handed to the pool, for the first run of its key to finish (task -1 meanwhile).
	var held: bool = false

## The jobs not taken up or dropped yet, in the order they were asked for.
var _jobs: Array[Job] = []
## Each owner's current stamp.
var _stamps: Dictionary[StringName, int] = {}
var _next_handle: int = 1
## Runs `work` on a worker thread for `owner` under `stamp` (normally stamp(owner)), and hands its return value to
## `take_up` on the main thread in a later poll(), unless the owner's stamp has moved or the owner was cancelled
## meanwhile. Returns the job's handle.
func run(owner: StringName, stamp: int, work: Callable, take_up: Callable) -> int:
	var job := Job.new()
	job.handle = _next_handle
	_next_handle += 1
	job.owner = owner
	job.stamp = stamp
	job.take_up = take_up
	job.work = work
	job.key = Workers.key_of(work)
	_start(job)
	_jobs.append(job)
	return job.handle

## Hands `job` to the pool, or holds it (task -1) while the first run of its key is going.
func _start(job: Job) -> void:
	# A static function: a Callable to a method holds no reference to its object, and the queue may go before the task.
	var task: int = Workers.start(JobQueue._execute.bind(job.work, job.holder), job.key, false, "JobQueue %s" % job.owner)
	if task < 0:
		job.held = true
		return
	job.held = false
	job.task = task
	job.work = Callable()

## On a worker thread: the job's work, its result into the job's own holder.
static func _execute(work: Callable, holder: Dictionary) -> void:
	holder["result"] = work.call()

## On the main thread, once a frame: takes up at most `max_results` finished jobs, in the order they were asked for,
## and drops the finished ones that are stale (their stamp is no longer their owner's) or cancelled. Never waits for
## a job still running. Returns how many were taken up.
func poll(max_results: int = 4) -> int:
	var ready: Array[Job] = []
	# The held jobs first: dropped if no longer wanted (never started), started once their key is warm.
	var held_index: int = 0
	while held_index < _jobs.size():
		var waiting: Job = _jobs[held_index]
		if waiting.held:
			if waiting.cancelled or waiting.stamp != stamp(waiting.owner):
				_jobs.remove_at(held_index)
				continue
			if Workers.is_warm(waiting.key):
				_start(waiting)
		held_index += 1
	# Owners with a job still running that is wanted: their later jobs wait for it, so that an owner's results
	# are taken up in the order they were asked for, whichever worker finished first.
	var behind: Dictionary[StringName, bool] = {}
	var index: int = 0
	while index < _jobs.size():
		var job: Job = _jobs[index]
		var wanted: bool = not job.cancelled and job.stamp == stamp(job.owner)
		if job.held or (not job.waited and not Workers.is_done(job.task)):
			if wanted:
				behind[job.owner] = true
			index += 1
			continue
		if wanted and behind.has(job.owner):
			index += 1
			continue
		if wanted and ready.size() >= max_results:
			index += 1
			continue
		# Done: waiting returns at once and frees the task's id.
		if not job.waited:
			Workers.wait(job.task, job.key)
			job.waited = true
		Workers.finished(job.task, job.key)
		Workers.forget(job.task)
		_jobs.remove_at(index)
		if wanted:
			ready.append(job)
	# Taken off the list before any take_up runs, since a take_up may run(), bump() or cancel() in its turn; and
	# checked again, in case an earlier take_up of this poll did.
	var taken: int = 0
	for job: Job in ready:
		if job.cancelled or job.stamp != stamp(job.owner):
			continue
		job.take_up.call(job.holder.get("result"))
		taken += 1
	return taken

## Moves `owner`'s stamp on: every job asked for under an older one is dropped when it finishes. Returns the new stamp.
func bump(owner: StringName) -> int:
	var current: int = _stamps.get(owner, 0)
	var next: int = current + 1
	_stamps[owner] = next
	return next

## `owner`'s current stamp (0 until first bumped).
func stamp(owner: StringName) -> int:
	var current: int = _stamps.get(owner, 0)
	return current

## Drops every job of `owner` not yet taken up, without moving its stamp (a map reload). WorkerThreadPool cannot abort
## a task that has started, so a running job goes on to its end on its worker; its result is then discarded.
func cancel(owner: StringName) -> void:
	for job: Job in _jobs:
		if job.owner == owner:
			job.cancelled = true

## Whether `owner` has a job still to be taken up: running or finished but not polled, under its current stamp and
## not cancelled. Jobs that will be dropped do not count, though they may still be running.
func busy(owner: StringName) -> bool:
	var current: int = stamp(owner)
	for job: Job in _jobs:
		if job.owner == owner and not job.cancelled and job.stamp == current:
			return true
	return false

## How many jobs are not yet taken up or dropped, stale and cancelled ones included (the tests).
func pending() -> int:
	return _jobs.size()

## Waits for every job to finish, on the main thread. Their results stay to be taken up (or dropped) by the next
## poll(). Only for _exit_tree and the tests: never in play, where it would stall the frame. With `start_held` off
## (leaving the tree: nothing will take the results up, FIX.190) a job still held is dropped, not started and waited for.
func drain(start_held: bool = true) -> void:
	for job: Job in _jobs:
		if job.held:
			if job.cancelled or job.stamp != stamp(job.owner) or not start_held:
				# Never started: done, with no result, for the next poll() to drop (a dropped current one as cancelled).
				job.held = false
				job.waited = true
				job.work = Callable()
				job.cancelled = job.cancelled or not start_held
				continue
			# Its key's first job, here earlier in the list (waited already) or in another queue: waited for first.
			Workers.wait_first(job.key)
			Workers.settle(job.key)
			_start(job)
		if not job.waited:
			Workers.wait(job.task, job.key)
			job.waited = true
