class_name LateWork
extends RefCounted

signal caught_up()

const STEP: StringName = &"late.step"
const PEOPLE: StringName = &"late.people"
const NEW_ROOM: StringName = &"late.new_room"
const PARTY: StringName = &"late.party"
const DRAWN: StringName = &"late.drawn"
const PICKED: StringName = &"late.picked"
const PLACES: StringName = &"late.places"
const GROUND: StringName = &"late.ground"
const DISCOVERY: StringName = &"late.discovery"

class Job:
	var owner: StringName
	var work: Callable

	func _init(job_owner: StringName, job_work: Callable) -> void:
		owner = job_owner
		work = job_work

var forced: int = 0
var _jobs: Array[Job] = []
var _holding: bool = false
var _running: bool = false
var _let_go_in: int = -1

func hold() -> void:
	_holding = true

func let_go() -> void:
	_holding = false
	_let_go_in = Engine.get_process_frames()

func waiting() -> bool:
	return not _jobs.is_empty()

func has(owner: StringName) -> bool:
	return _jobs.any(func(job: Job) -> bool: return job.owner == owner)

func put(owner: StringName, work: Callable) -> void:
	if _running:
		work.call()
	elif _holding or _resting():
		_jobs.append(Job.new(owner, work))
	else:
		catch_up()
		work.call()

func put_first(owner: StringName, work: Callable) -> void:
	if _running or not (_holding or _resting()):
		put(owner, work)
		return
	var place: int = 0
	while place < _jobs.size() and _jobs[place].owner == owner:
		place += 1
	_jobs.insert(place, Job.new(owner, work))

func put_newest(owner: StringName, work: Callable) -> void:
	drop(owner)
	put(owner, work)

func drop(owner: StringName) -> void:
	_jobs = _jobs.filter(func(job: Job) -> bool: return job.owner != owner)

func needed() -> void:
	if _jobs.is_empty() or _resting():
		return
	if not _holding:
		catch_up()
		return
	forced += 1
	var by: StringName = _asker() if FrameBudget.telling() else &"late.forced"
	FrameBudget.begin(by)
	catch_up()
	FrameBudget.end(by)

static func _asker() -> StringName:
	var chain: PackedStringArray = []
	for call: Dictionary in get_stack().slice(2, 7):
		chain.append("%s:%s" % [str(call["source"]).get_file().get_basename(), call["line"]])
	return StringName("late.forced " + " < ".join(chain))

func catch_up() -> void:
	if _running or _jobs.is_empty():
		return
	var jobs: Array[Job] = _jobs
	_jobs = []
	_running = true
	for job: Job in jobs:
		if job.work.is_valid():
			FrameBudget.begin(job.owner)
			job.work.call()
			FrameBudget.end(job.owner)
	_running = false
	caught_up.emit()

func _resting() -> bool:
	return not _holding and not _jobs.is_empty() and Engine.get_process_frames() == _let_go_in
