class_name JobQueue
extends RefCounted

class Job:
	var handle: int = 0
	var owner: StringName = &""
	var stamp: int = 0
	var task: int = -1
	var take_up: Callable
	var holder: Dictionary = {}
	var cancelled: bool = false
	var waited: bool = false
	var work: Callable
	var key: String = ""
	var held: bool = false

var _jobs: Array[Job] = []
var _stamps: Dictionary[StringName, int] = {}
var _next_handle: int = 1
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

func _start(job: Job, queued: bool = true) -> void:
	var task: int = Workers.start(JobQueue._execute.bind(job.work, job.holder), job.key, true, "JobQueue %s" % job.owner, queued)
	if task < 0:
		job.held = true
		return
	job.held = false
	job.task = task
	job.work = Callable()

static func _execute(work: Callable, holder: Dictionary) -> void:
	holder["result"] = work.call()

func poll(max_results: int = 4) -> int:
	var ready: Array[Job] = []
	var held_index: int = 0
	while held_index < _jobs.size():
		var waiting: Job = _jobs[held_index]
		if waiting.held:
			if waiting.cancelled or waiting.stamp != stamp(waiting.owner):
				_jobs.remove_at(held_index)
				continue
			_start(waiting)
		held_index += 1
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
		if not job.waited:
			Workers.wait(job.task, job.key)
			job.waited = true
		Workers.finished(job.task, job.key)
		Workers.forget(job.task)
		_jobs.remove_at(index)
		if wanted:
			ready.append(job)
	var taken: int = 0
	for job: Job in ready:
		if job.cancelled or job.stamp != stamp(job.owner):
			continue
		job.take_up.call(job.holder.get("result"))
		taken += 1
	return taken

func bump(owner: StringName) -> int:
	var current: int = _stamps.get(owner, 0)
	var next: int = current + 1
	_stamps[owner] = next
	return next

func stamp(owner: StringName) -> int:
	var current: int = _stamps.get(owner, 0)
	return current

func cancel(owner: StringName) -> void:
	for job: Job in _jobs:
		if job.owner == owner:
			job.cancelled = true

func busy(owner: StringName) -> bool:
	var current: int = stamp(owner)
	for job: Job in _jobs:
		if job.owner == owner and not job.cancelled and job.stamp == current:
			return true
	return false

func pending() -> int:
	return _jobs.size()

func drain(start_held: bool = true) -> void:
	for job: Job in _jobs:
		if job.held:
			if job.cancelled or job.stamp != stamp(job.owner) or not start_held:
				job.held = false
				job.waited = true
				job.work = Callable()
				job.cancelled = job.cancelled or not start_held
				continue
			Workers.wait_first(job.key)
			Workers.settle(job.key)
			_start(job, false)
		if not job.waited:
			Workers.wait(job.task, job.key)
			job.waited = true
