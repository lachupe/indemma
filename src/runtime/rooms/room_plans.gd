class_name RoomPlans
extends RefCounted
const LapSpy_room_plans = preload("res://tools/lap_spy.gd")

const OWNER: StringName = &"rooms"
const APART: StringName = &"rooms.apart"
const FLOOR_INPUTS: StringName = RoomRelief.FLOOR_INPUTS


var kit: Dictionary = {}
var skirts_deferred: bool = OS.get_environment("INDEMMA_SKIRT_DEFER") != "0"
var deferring: bool = false
var lane := Mutex.new()
var queue := JobQueue.new()
var workers: int = BandBodies.workers_wanted()
var held_back: bool = false

func _init() -> void:
	LapSpy_room_plans.lap("room_plans:18")
	FastRooms.announce(BandBodies.native_if_wanted() != null, BandBodies.native_wanted(), workers, BandBodies.native_missing())
var waiting: Dictionary[int, Dictionary] = {}
var ready: Array[int] = []
var _urgent: Array[int] = []
var _queued: Array[int] = []
var _running: int = 0
var _batch_msecs: Array[int] = []
const BATCH_MOST: int = 6
var _collecting: Dictionary = {}
var _serial: int = 0
var _warm: bool = false
var _apart: Dictionary[int, int] = {}
var started: int = 0
var laid: int = 0
var finished_at_once: int = 0
var dropped: int = 0
var waiting_most: int = 0
var late: Array[FloorPictureJob] = []
var late_laid: int = 0
var late_dropped: int = 0

func forget_kit() -> void:
	LapSpy_room_plans.lap("room_plans:40")
	kit.clear()

static func build(plans: RoomPlans, view: MapRoomView, urgent: bool, body: Callable, tail: Callable) -> bool:
	LapSpy_room_plans.lap("room_plans:43")
	if plans != null:
		LapSpy_room_plans.lap("room_plans:44")
		plans.begin(view, urgent)
		LapSpy_room_plans.lap("room_plans:45")
		plans.enter(view)
	LapSpy_room_plans.lap("room_plans:46")
	body.call()
	LapSpy_room_plans.lap("room_plans:47")
	if plans != null and plans.end(view, tail):
		LapSpy_room_plans.lap("room_plans:48")
		return true
	LapSpy_room_plans.lap("room_plans:49")
	tail.call()
	LapSpy_room_plans.lap("room_plans:50")
	return false

var _open: Dictionary[int, Dictionary] = {}

func begin(view: MapRoomView, urgent: bool = false, first: bool = false) -> void:
	LapSpy_room_plans.lap("room_plans:55")
	var jobs: Array[PlanJob] = []
	LapSpy_room_plans.lap("room_plans:56")
	_open[view.get_instance_id()] = {"view": view, "jobs": jobs, "urgent": urgent, "first": first}

func enter(view: MapRoomView) -> void:
	LapSpy_room_plans.lap("room_plans:59")
	deferring = true
	LapSpy_room_plans.lap("room_plans:60")
	_collecting = _open[view.get_instance_id()]

func open_jobs(view: MapRoomView) -> Array[PlanJob]:
	LapSpy_room_plans.lap("room_plans:63")
	var none: Array[PlanJob] = []
	LapSpy_room_plans.lap("room_plans:64")
	return (_open.get(view.get_instance_id(), {}) as Dictionary).get("jobs", none)

func leave() -> void:
	LapSpy_room_plans.lap("room_plans:67")
	deferring = false
	LapSpy_room_plans.lap("room_plans:68")
	_collecting = {}

func cancel(view: MapRoomView) -> void:
	LapSpy_room_plans.lap("room_plans:71")
	leave()
	LapSpy_room_plans.lap("room_plans:72")
	_open.erase(view.get_instance_id())

static func plan(view: MapRoomView, job: PlanJob) -> bool:
	LapSpy_room_plans.lap("room_plans:75")
	var plans: RoomPlans = view.plans
	LapSpy_room_plans.lap("room_plans:76")
	if plans != null and plans.deferring and job.deferrable(plans):
		LapSpy_room_plans.lap("room_plans:77")
		plans.collect(job)
		LapSpy_room_plans.lap("room_plans:78")
		return true
	LapSpy_room_plans.lap("room_plans:79")
	if plans != null and job.apart():
		LapSpy_room_plans.lap("room_plans:80")
		if not job.answered():
			LapSpy_room_plans.lap("room_plans:81")
			plans.send_apart(view, job)
		LapSpy_room_plans.lap("room_plans:82")
		return true
	LapSpy_room_plans.lap("room_plans:83")
	if plans != null:
		LapSpy_room_plans.lap("room_plans:84")
		plans.now(job)
	else:
		LapSpy_room_plans.lap("room_plans:86")
		job.compute(false)
	LapSpy_room_plans.lap("room_plans:87")
	return false

func send_apart(view: MapRoomView, job: PlanJob) -> void:
	LapSpy_room_plans.lap("room_plans:90")
	job.prepare(kit)
	LapSpy_room_plans.lap("room_plans:91")
	var id: int = view.get_instance_id()
	LapSpy_room_plans.lap("room_plans:92")
	_apart[id] = int(_apart.get(id, 0)) + 1
	LapSpy_room_plans.lap("room_plans:93")
	queue.run(APART, queue.stamp(APART), RoomPlans.work.bind(lane, [[job]]), _left.bind(id, job))

func _left(_result: Variant, id: int, job: PlanJob) -> void:
	LapSpy_room_plans.lap("room_plans:96")
	job.lay(null, 0)
	LapSpy_room_plans.lap("room_plans:97")
	var left: int = int(_apart.get(id, 0)) - 1
	LapSpy_room_plans.lap("room_plans:98")
	if left > 0:
		LapSpy_room_plans.lap("room_plans:99")
		_apart[id] = left
	else:
		LapSpy_room_plans.lap("room_plans:101")
		_apart.erase(id)

func waits_for_deck(view: MapRoomView) -> bool:
	LapSpy_room_plans.lap("room_plans:104")
	return _apart.has(view.get_instance_id())

func collect(job: PlanJob) -> void:
	LapSpy_room_plans.lap("room_plans:107")
	(_collecting["jobs"] as Array[PlanJob]).append(job)

func defer_floor(inputs: Array) -> ArrayMesh:
	LapSpy_room_plans.lap("room_plans:110")
	var job := FloorJob.new(inputs)
	LapSpy_room_plans.lap("room_plans:111")
	collect(job)
	LapSpy_room_plans.lap("room_plans:112")
	return job.mesh

func end(view: MapRoomView, tail: Callable) -> bool:
	LapSpy_room_plans.lap("room_plans:115")
	leave()
	LapSpy_room_plans.lap("room_plans:116")
	var entry: Dictionary = _open.get(view.get_instance_id(), {})
	LapSpy_room_plans.lap("room_plans:117")
	_open.erase(view.get_instance_id())
	LapSpy_room_plans.lap("room_plans:118")
	if entry.is_empty():
		LapSpy_room_plans.lap("room_plans:119")
		return false
	LapSpy_room_plans.lap("room_plans:120")
	var jobs: Array[PlanJob] = entry["jobs"]
	LapSpy_room_plans.lap("room_plans:121")
	if jobs.is_empty():
		LapSpy_room_plans.lap("room_plans:122")
		return false
	LapSpy_room_plans.lap("room_plans:123")
	entry["tail"] = tail
	LapSpy_room_plans.lap("room_plans:124")
	var work: Array[PlanJob] = []
	LapSpy_room_plans.lap("room_plans:125")
	var floor: FloorJob = null
	LapSpy_room_plans.lap("room_plans:126")
	for job: PlanJob in jobs:
		LapSpy_room_plans.lap("room_plans:127")
		if job.on_worker():
			LapSpy_room_plans.lap("room_plans:128")
			work.append(job)
		LapSpy_room_plans.lap("room_plans:129")
		if job is FloorJob:
			LapSpy_room_plans.lap("room_plans:130")
			floor = job as FloorJob
		elif job is SkirtJob:
			LapSpy_room_plans.lap("room_plans:132")
			entry["skirt"] = job
	LapSpy_room_plans.lap("room_plans:133")
	var sent: Array[PlanJob] = []
	LapSpy_room_plans.lap("room_plans:134")
	entry["sent"] = sent
	LapSpy_room_plans.lap("room_plans:135")
	entry["work"] = work
	LapSpy_room_plans.lap("room_plans:136")
	var id: int = view.get_instance_id()
	LapSpy_room_plans.lap("room_plans:137")
	if work.is_empty():
		LapSpy_room_plans.lap("room_plans:138")
		_serial += 1
		LapSpy_room_plans.lap("room_plans:139")
		entry["serial"] = _serial
		LapSpy_room_plans.lap("room_plans:140")
		entry["done"] = true
		LapSpy_room_plans.lap("room_plans:141")
		waiting[id] = entry
		LapSpy_room_plans.lap("room_plans:142")
		view.plan_pending = true
		LapSpy_room_plans.lap("room_plans:143")
		ready.append(id)
		LapSpy_room_plans.lap("room_plans:144")
		return true
	LapSpy_room_plans.lap("room_plans:145")
	if not _warm:
		LapSpy_room_plans.lap("room_plans:146")
		_warm = true
		LapSpy_room_plans.lap("room_plans:147")
		RoomPlans.warm()
	LapSpy_room_plans.lap("room_plans:148")
	_serial += 1
	LapSpy_room_plans.lap("room_plans:149")
	entry["serial"] = _serial
	LapSpy_room_plans.lap("room_plans:150")
	entry["done"] = false
	LapSpy_room_plans.lap("room_plans:151")
	var frozen: Dictionary = kit.duplicate()
	LapSpy_room_plans.lap("room_plans:152")
	for job: PlanJob in work:
		LapSpy_room_plans.lap("room_plans:153")
		job.prepare(frozen)
	LapSpy_room_plans.lap("room_plans:154")
	waiting[id] = entry
	LapSpy_room_plans.lap("room_plans:155")
	view.plan_pending = true
	LapSpy_room_plans.lap("room_plans:156")
	started += 1
	LapSpy_room_plans.lap("room_plans:157")
	waiting_most = maxi(waiting_most, waiting.size())
	LapSpy_room_plans.lap("room_plans:158")
	if bool(entry["first"]):
		LapSpy_room_plans.lap("room_plans:159")
		_urgent.push_front(id)
	elif bool(entry["urgent"]):
		LapSpy_room_plans.lap("room_plans:161")
		_urgent.append(id)
	else:
		LapSpy_room_plans.lap("room_plans:163")
		_queued.append(id)
	LapSpy_room_plans.lap("room_plans:164")
	_start_batch()
	LapSpy_room_plans.lap("room_plans:165")
	return true

func hold(on: bool) -> void:
	LapSpy_room_plans.lap("room_plans:168")
	held_back = on
	LapSpy_room_plans.lap("room_plans:169")
	if not on:
		LapSpy_room_plans.lap("room_plans:170")
		_start_batch()

func _start_batch() -> void:
	LapSpy_room_plans.lap("room_plans:173")
	while not held_back and _running < workers and _start_one():
		LapSpy_room_plans.lap("room_plans:174")
		pass

func _start_one() -> bool:
	LapSpy_room_plans.lap("room_plans:177")
	var ids: PackedInt64Array = []
	LapSpy_room_plans.lap("room_plans:178")
	var serials: PackedInt64Array = []
	LapSpy_room_plans.lap("room_plans:179")
	var rooms: Array = []
	LapSpy_room_plans.lap("room_plans:180")
	while rooms.size() < BATCH_MOST and not (_urgent.is_empty() and _queued.is_empty()):
		LapSpy_room_plans.lap("room_plans:181")
		var id: int = _urgent.pop_front() if not _urgent.is_empty() else _queued.pop_front()
		LapSpy_room_plans.lap("room_plans:182")
		var entry: Dictionary = waiting.get(id, {})
		LapSpy_room_plans.lap("room_plans:183")
		if entry.is_empty():
			LapSpy_room_plans.lap("room_plans:184")
			continue
		LapSpy_room_plans.lap("room_plans:185")
		ids.append(id)
		LapSpy_room_plans.lap("room_plans:186")
		serials.append(int(entry["serial"]))
		LapSpy_room_plans.lap("room_plans:187")
		var work: Array[PlanJob] = entry["work"]
		LapSpy_room_plans.lap("room_plans:188")
		entry["sent"] = work
		LapSpy_room_plans.lap("room_plans:189")
		rooms.append(work)
	LapSpy_room_plans.lap("room_plans:190")
	if rooms.is_empty():
		LapSpy_room_plans.lap("room_plans:191")
		return false
	LapSpy_room_plans.lap("room_plans:192")
	_running += 1
	LapSpy_room_plans.lap("room_plans:193")
	_batch_msecs.append(Time.get_ticks_msec())
	LapSpy_room_plans.lap("room_plans:194")
	queue.run(OWNER, queue.stamp(OWNER), RoomPlans.work.bind(lane, rooms),
		_taken_up.bind(ids, serials))
	LapSpy_room_plans.lap("room_plans:196")
	return true

static func work(plan_lane: Mutex, rooms: Array) -> int:
	LapSpy_room_plans.lap("room_plans:199")
	for jobs: Array in rooms:
		LapSpy_room_plans.lap("room_plans:200")
		for job: PlanJob in jobs:
			LapSpy_room_plans.lap("room_plans:201")
			compute_job(job, true, plan_lane)
	LapSpy_room_plans.lap("room_plans:202")
	return rooms.size()

static func compute_job(job: PlanJob, frozen: bool, plan_lane: Mutex) -> void:
	LapSpy_room_plans.lap("room_plans:205")
	var lock: bool = job.laned()
	LapSpy_room_plans.lap("room_plans:206")
	if lock:
		LapSpy_room_plans.lap("room_plans:207")
		plan_lane.lock()
	LapSpy_room_plans.lap("room_plans:208")
	job.compute(frozen)
	LapSpy_room_plans.lap("room_plans:209")
	if lock:
		LapSpy_room_plans.lap("room_plans:210")
		plan_lane.unlock()

func _taken_up(_result: Variant, ids: PackedInt64Array, serials: PackedInt64Array) -> void:
	LapSpy_room_plans.lap("room_plans:213")
	_running = maxi(_running - 1, 0)
	LapSpy_room_plans.lap("room_plans:214")
	if not _batch_msecs.is_empty():
		LapSpy_room_plans.lap("room_plans:215")
		_batch_msecs.pop_front()
	LapSpy_room_plans.lap("room_plans:216")
	for index: int in range(ids.size()):
		LapSpy_room_plans.lap("room_plans:217")
		var entry: Dictionary = waiting.get(ids[index], {})
		LapSpy_room_plans.lap("room_plans:218")
		if entry.is_empty() or int(entry["serial"]) != serials[index]:
			LapSpy_room_plans.lap("room_plans:219")
			dropped += 1
			LapSpy_room_plans.lap("room_plans:220")
			continue
		LapSpy_room_plans.lap("room_plans:221")
		var none: Array[PlanJob] = []
		LapSpy_room_plans.lap("room_plans:222")
		entry["sent"] = none
		LapSpy_room_plans.lap("room_plans:223")
		entry["done"] = true
		LapSpy_room_plans.lap("room_plans:224")
		ready.append(ids[index])
	LapSpy_room_plans.lap("room_plans:225")
	_start_batch()

func poll(most: int = 8) -> void:
	LapSpy_room_plans.lap("room_plans:228")
	if queue.pending() > 0:
		LapSpy_room_plans.lap("room_plans:229")
		queue.poll(most)

func ready_view(index: int) -> MapRoomView:
	LapSpy_room_plans.lap("room_plans:232")
	var entry: Dictionary = waiting.get(ready[index], {})
	LapSpy_room_plans.lap("room_plans:233")
	return entry["view"] if not entry.is_empty() and is_instance_valid(entry["view"]) else null

func finish_ready(until: int = -1, pick: Callable = Callable()) -> int:
	LapSpy_room_plans.lap("room_plans:236")
	var done: int = 0
	LapSpy_room_plans.lap("room_plans:237")
	while not ready.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		LapSpy_room_plans.lap("room_plans:238")
		var index: int = pick.call() if pick.is_valid() else 0
		LapSpy_room_plans.lap("room_plans:239")
		if index < 0:
			LapSpy_room_plans.lap("room_plans:240")
			break
		LapSpy_room_plans.lap("room_plans:241")
		var id: int = ready.pop_at(index)
		LapSpy_room_plans.lap("room_plans:242")
		var entry: Dictionary = waiting.get(id, {})
		LapSpy_room_plans.lap("room_plans:243")
		if entry.is_empty():
			LapSpy_room_plans.lap("room_plans:244")
			continue
		LapSpy_room_plans.lap("room_plans:245")
		if not is_instance_valid(entry["view"]):
			LapSpy_room_plans.lap("room_plans:246")
			waiting.erase(id)
			LapSpy_room_plans.lap("room_plans:247")
			dropped += 1
			LapSpy_room_plans.lap("room_plans:248")
			continue
		LapSpy_room_plans.lap("room_plans:249")
		var skirt: SkirtJob = entry.get("skirt", null)
		LapSpy_room_plans.lap("room_plans:250")
		if skirt != null and until >= 0 and not skirt.step(until):
			LapSpy_room_plans.lap("room_plans:251")
			ready.push_front(id)
			LapSpy_room_plans.lap("room_plans:252")
			break
		LapSpy_room_plans.lap("room_plans:253")
		finish(entry["view"])
		LapSpy_room_plans.lap("room_plans:254")
		done += 1
	LapSpy_room_plans.lap("room_plans:255")
	return done + finish_late(until)

func lay_picture(job: FloorPictureJob, view: MapRoomView) -> void:
	LapSpy_room_plans.lap("room_plans:258")
	if job.usable():
		LapSpy_room_plans.lap("room_plans:259")
		FrameBudget.begin(FloorPictureJob.BUDGET)
		LapSpy_room_plans.lap("room_plans:260")
		job.lay(view, 0)
		LapSpy_room_plans.lap("room_plans:261")
		FrameBudget.end(FloorPictureJob.BUDGET)
	else:
		LapSpy_room_plans.lap("room_plans:263")
		late_picture(job)

func late_picture(job: FloorPictureJob) -> void:
	LapSpy_room_plans.lap("room_plans:266")
	late.append(job)
	LapSpy_room_plans.lap("room_plans:267")
	if not job.sent_late:
		LapSpy_room_plans.lap("room_plans:268")
		job.sent_late = true
		LapSpy_room_plans.lap("room_plans:269")
		queue.run(FloorPictureJob.BUDGET, queue.stamp(FloorPictureJob.BUDGET), FloorPictureJob.work_out.bind(job), _picture_taken)

func _picture_taken(_result: Variant) -> void:
	LapSpy_room_plans.lap("room_plans:272")
	pass

func late_ready() -> bool:
	LapSpy_room_plans.lap("room_plans:275")
	for job: FloorPictureJob in late:
		LapSpy_room_plans.lap("room_plans:276")
		if job.usable() or not job.picture.wanted():
			LapSpy_room_plans.lap("room_plans:277")
			return true
	LapSpy_room_plans.lap("room_plans:278")
	return false

func finish_late(until: int) -> int:
	LapSpy_room_plans.lap("room_plans:281")
	var done: int = 0
	LapSpy_room_plans.lap("room_plans:282")
	var index: int = 0
	LapSpy_room_plans.lap("room_plans:283")
	while index < late.size() and (until < 0 or Time.get_ticks_usec() < until):
		LapSpy_room_plans.lap("room_plans:284")
		var job: FloorPictureJob = late[index]
		LapSpy_room_plans.lap("room_plans:285")
		if not job.picture.wanted():
			LapSpy_room_plans.lap("room_plans:286")
			late.remove_at(index)
			LapSpy_room_plans.lap("room_plans:287")
			late_dropped += 1
			LapSpy_room_plans.lap("room_plans:288")
			continue
		LapSpy_room_plans.lap("room_plans:289")
		if not job.usable():
			LapSpy_room_plans.lap("room_plans:290")
			index += 1
			LapSpy_room_plans.lap("room_plans:291")
			continue
		LapSpy_room_plans.lap("room_plans:292")
		late.remove_at(index)
		LapSpy_room_plans.lap("room_plans:293")
		FrameBudget.begin(FloorPictureJob.BUDGET)
		LapSpy_room_plans.lap("room_plans:294")
		job.lay(null, 0)
		LapSpy_room_plans.lap("room_plans:295")
		FrameBudget.end(FloorPictureJob.BUDGET)
		LapSpy_room_plans.lap("room_plans:296")
		late_laid += 1
		LapSpy_room_plans.lap("room_plans:297")
		done += 1
	LapSpy_room_plans.lap("room_plans:298")
	return done

func finish(view: MapRoomView) -> void:
	LapSpy_room_plans.lap("room_plans:301")
	var id: int = view.get_instance_id()
	LapSpy_room_plans.lap("room_plans:302")
	var entry: Dictionary = waiting.get(id, {})
	LapSpy_room_plans.lap("room_plans:303")
	if entry.is_empty():
		LapSpy_room_plans.lap("room_plans:304")
		return
	LapSpy_room_plans.lap("room_plans:305")
	var done: bool = entry["done"]
	LapSpy_room_plans.lap("room_plans:306")
	waiting.erase(id)
	LapSpy_room_plans.lap("room_plans:307")
	view.plan_pending = false
	LapSpy_room_plans.lap("room_plans:308")
	if done:
		LapSpy_room_plans.lap("room_plans:309")
		laid += 1
	else:
		LapSpy_room_plans.lap("room_plans:311")
		finished_at_once += 1
	LapSpy_room_plans.lap("room_plans:312")
	var sent: Array[PlanJob] = entry["sent"]
	LapSpy_room_plans.lap("room_plans:313")
	var by_order: Array = [[], [], [], []]
	LapSpy_room_plans.lap("room_plans:314")
	for job: PlanJob in entry["jobs"]:
		LapSpy_room_plans.lap("room_plans:315")
		(by_order[job.lay_order()] as Array).append(job)
	LapSpy_room_plans.lap("room_plans:316")
	var shifted: Dictionary = {}
	LapSpy_room_plans.lap("room_plans:317")
	for order: int in range(by_order.size()):
		LapSpy_room_plans.lap("room_plans:318")
		for job: PlanJob in by_order[order]:
			LapSpy_room_plans.lap("room_plans:319")
			if job is BorderSite and not is_instance_valid(job.holder):
				LapSpy_room_plans.lap("room_plans:320")
				continue
			LapSpy_room_plans.lap("room_plans:321")
			if job is FloorPictureJob:
				LapSpy_room_plans.lap("room_plans:322")
				lay_picture(job as FloorPictureJob, view)
				LapSpy_room_plans.lap("room_plans:323")
				continue
			LapSpy_room_plans.lap("room_plans:324")
			if job.apart() and job.answered():
				LapSpy_room_plans.lap("room_plans:325")
				continue
			LapSpy_room_plans.lap("room_plans:326")
			if job.apart() and (sent.has(job) or not job.usable()):
				LapSpy_room_plans.lap("room_plans:327")
				send_apart(view, job.reset(kit))
				LapSpy_room_plans.lap("room_plans:328")
				continue
			LapSpy_room_plans.lap("room_plans:329")
			var owner: StringName = job.budget()
			LapSpy_room_plans.lap("room_plans:330")
			if not owner.is_empty():
				LapSpy_room_plans.lap("room_plans:331")
				FrameBudget.begin(owner)
			LapSpy_room_plans.lap("room_plans:332")
			var use: PlanJob = job
			LapSpy_room_plans.lap("room_plans:333")
			if sent.has(job) or not job.usable():
				LapSpy_room_plans.lap("room_plans:334")
				use = job.reset(kit)
				LapSpy_room_plans.lap("room_plans:335")
				now(use)
			LapSpy_room_plans.lap("room_plans:336")
			var key: int = use.holder.get_instance_id() if is_instance_valid(use.holder) else 0
			LapSpy_room_plans.lap("room_plans:337")
			shifted[key] = int(shifted.get(key, 0)) + use.lay(view, int(shifted.get(key, 0)))
			LapSpy_room_plans.lap("room_plans:338")
			if not owner.is_empty():
				LapSpy_room_plans.lap("room_plans:339")
				FrameBudget.end(owner)
	LapSpy_room_plans.lap("room_plans:340")
	(entry["tail"] as Callable).call()

func finish_all() -> void:
	LapSpy_room_plans.lap("room_plans:343")
	while queue.pending() > 0 or not ready.is_empty():
		LapSpy_room_plans.lap("room_plans:344")
		queue.drain()
		LapSpy_room_plans.lap("room_plans:345")
		queue.poll(1 << 20)
		LapSpy_room_plans.lap("room_plans:346")
		finish_ready()
	LapSpy_room_plans.lap("room_plans:347")
	for id: int in waiting.keys():
		LapSpy_room_plans.lap("room_plans:348")
		var entry: Dictionary = waiting[id]
		LapSpy_room_plans.lap("room_plans:349")
		if is_instance_valid(entry["view"]):
			LapSpy_room_plans.lap("room_plans:350")
			finish(entry["view"])
		else:
			LapSpy_room_plans.lap("room_plans:352")
			waiting.erase(id)
	LapSpy_room_plans.lap("room_plans:353")
	queue.drain()
	LapSpy_room_plans.lap("room_plans:354")
	queue.poll(1 << 20)
	LapSpy_room_plans.lap("room_plans:355")
	finish_ready()

func forget(view: MapRoomView) -> void:
	LapSpy_room_plans.lap("room_plans:358")
	_open.erase(view.get_instance_id())
	LapSpy_room_plans.lap("room_plans:359")
	if view.plan_pending:
		LapSpy_room_plans.lap("room_plans:360")
		waiting.erase(view.get_instance_id())
		LapSpy_room_plans.lap("room_plans:361")
		view.plan_pending = false

func now(job: PlanJob) -> void:
	LapSpy_room_plans.lap("room_plans:364")
	compute_job(job, false, lane)

func pending() -> int:
	LapSpy_room_plans.lap("room_plans:367")
	return waiting.size() + _apart.size()

func waits(view: MapRoomView) -> bool:
	LapSpy_room_plans.lap("room_plans:370")
	return waiting.has(view.get_instance_id())

func stalled_msec() -> int:
	LapSpy_room_plans.lap("room_plans:373")
	return Time.get_ticks_msec() - _batch_msecs[0] if _running > 0 and not _batch_msecs.is_empty() else 0

func made(view: MapRoomView) -> bool:
	LapSpy_room_plans.lap("room_plans:376")
	var entry: Dictionary = waiting.get(view.get_instance_id(), {})
	LapSpy_room_plans.lap("room_plans:377")
	return not entry.is_empty() and bool(entry["done"])

static func warm() -> float:
	LapSpy_room_plans.lap("room_plans:380")
	var sum: float = 0.0
	LapSpy_room_plans.lap("room_plans:381")
	var flat := PackedFloat32Array()
	LapSpy_room_plans.lap("room_plans:382")
	var hills := PackedFloat32Array()
	LapSpy_room_plans.lap("room_plans:383")
	hills.resize(ReliefMaths.LIFT_AT + 10)
	LapSpy_room_plans.lap("room_plans:384")
	for index: int in range(hills.size()):
		LapSpy_room_plans.lap("room_plans:385")
		hills[index] = 0.3 + 0.05 * float(index & 7)
	LapSpy_room_plans.lap("room_plans:386")
	hills[ReliefMaths.LAND_AT] = 0.0
	LapSpy_room_plans.lap("room_plans:387")
	var low: PackedFloat32Array = hills.slice(0, 11)
	LapSpy_room_plans.lap("room_plans:388")
	var water: PackedFloat32Array = hills.duplicate()
	LapSpy_room_plans.lap("room_plans:389")
	water[2] = -1.0
	LapSpy_room_plans.lap("room_plans:390")
	var edge := PackedFloat32Array()
	LapSpy_room_plans.lap("room_plans:391")
	edge.resize(ReliefMaths.EDGE_SIZE)
	LapSpy_room_plans.lap("room_plans:392")
	for index: int in range(edge.size()):
		LapSpy_room_plans.lap("room_plans:393")
		edge[index] = 0.1 * float(index & 3)
	LapSpy_room_plans.lap("room_plans:394")
	edge[ReliefMaths.EDGE_BITS] = 0.0
	LapSpy_room_plans.lap("room_plans:395")
	edge[ReliefMaths.EDGE_MASK] = 0.0
	LapSpy_room_plans.lap("room_plans:396")
	var marked: PackedFloat32Array = edge.duplicate()
	LapSpy_room_plans.lap("room_plans:397")
	marked[ReliefMaths.EDGE_BITS] = 511.0
	LapSpy_room_plans.lap("room_plans:398")
	marked[ReliefMaths.EDGE_MASK] = 16.0
	LapSpy_room_plans.lap("room_plans:399")
	var grid := PackedFloat32Array()
	LapSpy_room_plans.lap("room_plans:400")
	grid.resize(ReliefMaths.GRID_SIZE)
	LapSpy_room_plans.lap("room_plans:401")
	for index: int in range(grid.size()):
		LapSpy_room_plans.lap("room_plans:402")
		grid[index] = 0.1 * float(index & 3)
	LapSpy_room_plans.lap("room_plans:403")
	for relief: PackedFloat32Array in [flat, low, hills, water]:
		LapSpy_room_plans.lap("room_plans:404")
		for land: PackedFloat32Array in [PackedFloat32Array(), edge, marked, grid]:
			LapSpy_room_plans.lap("room_plans:405")
			for point: Vector2 in [Vector2.ZERO, Vector2(3.0, -2.5), Vector2(-7.9, 7.9), Vector2(9.5, 0.5)]:
				LapSpy_room_plans.lap("room_plans:406")
				sum += GroundHeight.room_ground_at(relief, land, point)
		LapSpy_room_plans.lap("room_plans:407")
		sum += GroundHeight.room_relief_at(relief, Vector2(1.0, 2.0)) + GroundHeight.room_hills_at(relief, Vector2(1.0, 2.0)) \
			+ GroundHeight.room_lift_at(relief, Vector2(-2.0, 4.0))
	LapSpy_room_plans.lap("room_plans:409")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_plans.lap("room_plans:410")
	rng.seed = 124010
	LapSpy_room_plans.lap("room_plans:411")
	for side: int in range(4):
		LapSpy_room_plans.lap("room_plans:412")
		sum += RoomHedges.hedge_turn(side, rng, 0.05).y + RoomHedges.hedge_noise(Vector2(side * 3.7, -1.3))
	LapSpy_room_plans.lap("room_plans:413")
	sum += float(RoomHedges.hedge_shade(Vector2(12.0, -40.0), rng))
	LapSpy_room_plans.lap("room_plans:414")
	var pool: Array[String] = ["a", "b", "c"]
	LapSpy_room_plans.lap("room_plans:415")
	sum += float(MapRoomView.pick_varied(rng, pool, "b").length())
	LapSpy_room_plans.lap("room_plans:416")
	var uncut: Array[Rect2] = []
	LapSpy_room_plans.lap("room_plans:417")
	var cut: Array[Rect2] = [Rect2(-2.5, -1.5, 3.0, 2.0)]
	LapSpy_room_plans.lap("room_plans:418")
	sum += DrawnGround.room_deferred_at([hills, uncut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	LapSpy_room_plans.lap("room_plans:419")
	sum += DrawnGround.room_deferred_at([hills, cut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	LapSpy_room_plans.lap("room_plans:420")
	sum += RoomBorders.warm_sites()
	LapSpy_room_plans.lap("room_plans:421")
	sum += DressingPlan.warm()
	LapSpy_room_plans.lap("room_plans:422")
	sum += TreeWords.warm()
	LapSpy_room_plans.lap("room_plans:423")
	sum += DeckJob.warm()
	LapSpy_room_plans.lap("room_plans:424")
	return sum
