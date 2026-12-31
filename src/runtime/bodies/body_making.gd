class_name BodyMaking
extends RefCounted

enum State { LOAD, BUILD, TIES, SCAN, DONE, FAILED }

const LOAD_FRAMES: int = 600
const NO_TASK: int = -1

var path: String
var ahead: bool = false
var state: State = State.LOAD

var _preview: bool
var _holder: Node
var _frames: int = 0
var _scene: PackedScene
var _body: Variant = null
var _jobs: Array[HeadTies.Job] = []
var _scan: RetargetedBody.ContactScan
var _task: int = NO_TASK


func _init(resolved: String, holder: Node, preview: bool = false) -> void:
	path = resolved
	_holder = holder
	_preview = preview


func ended() -> bool:
	return state == State.DONE or state == State.FAILED


func working() -> bool:
	return _task != NO_TASK


func step() -> void:
	match state:
		State.LOAD:
			_load()
		State.BUILD:
			_build()
		State.TIES:
			_tie()
		State.SCAN:
			_read_skin()


func take() -> Node3D:
	if state != State.DONE or not is_instance_valid(_body):
		return null
	var made: Node3D = _body
	_body = null
	return made


func close() -> void:
	_end_task()
	drop()


func drop() -> void:
	Workers.let_go(_task)
	_task = NO_TASK
	if is_instance_valid(_body):
		var left: Node3D = _body
		left.free()
	_body = null
	state = State.FAILED


func _load() -> void:
	_frames += 1
	var got: Resource = KitLoad.loaded(path, _preview)
	if got is PackedScene:
		_scene = got
		state = State.BUILD
	elif got != null or KitLoad.failed(path, _preview) or _frames > LOAD_FRAMES:
		drop()


func _build() -> void:
	var plain: Node3D = RetargetedBody.instantiate_body(_scene)
	if plain == null:
		drop()
		return
	if not RetargetedBody.wants_library(plain) or not ResourceLoader.exists(path):
		_body = plain
		state = State.DONE
		return
	plain.free()
	var rig := RetargetedBody.new()
	_body = rig
	_holder.add_child(rig)
	var fine: bool = rig.build(path, true)
	_holder.remove_child(rig)
	if not fine:
		drop()
		return
	_jobs = HeadTies.jobs_of(rig.target_skeleton)
	state = State.TIES
	_tie()


func _tie() -> void:
	if not is_instance_valid(_body):
		drop()
		return
	if not _jobs.is_empty():
		if not _worked(HeadTies.run_all.bind(_jobs.duplicate()), "BodyMaking ties"):
			return
		var job: HeadTies.Job = _jobs.pop_front()
		job.finish()
		if not _jobs.is_empty():
			return
	_end_task()
	var rig: RetargetedBody = _body
	if RetargetedBody.has_contact(path):
		rig.take_contact(RetargetedBody.kept_contact(path))
		state = State.DONE
		return
	if rig.hip_motion == null:
		state = State.DONE
		return
	_scan = RetargetedBody.ContactScan.new(rig.target_skeleton)
	state = State.SCAN
	_read_skin()


func _read_skin() -> void:
	if not is_instance_valid(_body):
		drop()
		return
	var scan: RetargetedBody.ContactScan = _scan
	if not _worked(func() -> void: scan.run(), "BodyMaking skin"):
		return
	_end_task()
	var contact: Dictionary = _scan.result()
	RetargetedBody.keep_contact(path, contact)
	var rig: RetargetedBody = _body
	rig.take_contact(contact)
	state = State.DONE


func _worked(work: Callable, label: String) -> bool:
	if _task == NO_TASK:
		_task = Workers.start(work, null, true, label)
		return false
	return Workers.is_done(_task)


func _end_task() -> void:
	if _task != NO_TASK:
		Workers.wait_and_forget(_task)
	_task = NO_TASK
