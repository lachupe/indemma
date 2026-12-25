class_name RoomPlans
extends RefCounted

const OWNER: StringName = &"rooms"
const APART: StringName = &"rooms.apart"
const FLOOR_INPUTS: StringName = RoomRelief.FLOOR_INPUTS


var kit: Dictionary = {}
var skirts_deferred: bool = OS.get_environment("INDEMMA_SKIRT_DEFER") != "0"
var deferring: bool = false
var lane := Mutex.new()
var queue := JobQueue.new()
var native: Object = BandBodies.native_if_wanted()
var workers: int = BandBodies.workers_wanted()
var unlaned: bool = false
var held_back: bool = false

func _init() -> void:
	FastRooms.announce(native != null, BandBodies.native_wanted(), workers, BandBodies.native_missing())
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
var missed_bands: int = 0
var dropped: int = 0
var bands_at_once: int = 0
var waiting_most: int = 0
var late: Array[FloorPictureJob] = []
var late_laid: int = 0
var late_dropped: int = 0

func forget_kit() -> void:
	kit.clear()

static func build(plans: RoomPlans, view: MapRoomView, urgent: bool, body: Callable, tail: Callable) -> bool:
	if plans != null:
		plans.begin(view, urgent)
		plans.enter(view)
	body.call()
	if plans != null and plans.end(view, tail):
		return true
	tail.call()
	return false

var _open: Dictionary[int, Dictionary] = {}

func begin(view: MapRoomView, urgent: bool = false, first: bool = false) -> void:
	var jobs: Array[PlanJob] = []
	_open[view.get_instance_id()] = {"view": view, "jobs": jobs, "urgent": urgent, "first": first}

func enter(view: MapRoomView) -> void:
	deferring = true
	_collecting = _open[view.get_instance_id()]

func open_jobs(view: MapRoomView) -> Array[PlanJob]:
	var none: Array[PlanJob] = []
	return (_open.get(view.get_instance_id(), {}) as Dictionary).get("jobs", none)

func leave() -> void:
	deferring = false
	_collecting = {}

func cancel(view: MapRoomView) -> void:
	leave()
	_open.erase(view.get_instance_id())

static func plan(view: MapRoomView, job: PlanJob) -> bool:
	var plans: RoomPlans = view.plans
	if plans != null and plans.deferring and job.deferrable(plans):
		plans.collect(job)
		return true
	if plans != null and job.apart():
		if not job.answered():
			plans.send_apart(view, job)
		return true
	if plans != null:
		plans.now(job)
	else:
		job.compute(false)
	return false

func send_apart(view: MapRoomView, job: PlanJob) -> void:
	job.prepare(kit)
	var id: int = view.get_instance_id()
	_apart[id] = int(_apart.get(id, 0)) + 1
	queue.run(APART, queue.stamp(APART), RoomPlans.work.bind(lane, [[job]], null, false, not unlaned), _left.bind(id, job))

func _left(_result: Variant, id: int, job: PlanJob) -> void:
	job.lay(null, 0)
	var left: int = int(_apart.get(id, 0)) - 1
	if left > 0:
		_apart[id] = left
	else:
		_apart.erase(id)

func waits_for_deck(view: MapRoomView) -> bool:
	return _apart.has(view.get_instance_id())

func collect(job: PlanJob) -> void:
	(_collecting["jobs"] as Array[PlanJob]).append(job)

func defer_floor(inputs: Array) -> ArrayMesh:
	var job := FloorJob.new(inputs)
	collect(job)
	return job.mesh

func end(view: MapRoomView, tail: Callable) -> bool:
	leave()
	var entry: Dictionary = _open.get(view.get_instance_id(), {})
	_open.erase(view.get_instance_id())
	if entry.is_empty():
		return false
	var jobs: Array[PlanJob] = entry["jobs"]
	if jobs.is_empty():
		return false
	entry["tail"] = tail
	var work: Array[PlanJob] = []
	var bands: Array[BandSite] = []
	var floor: FloorJob = null
	for job: PlanJob in jobs:
		if job.on_worker():
			work.append(job)
		if job is BandSite:
			bands.append(job as BandSite)
		elif job is FloorJob:
			floor = job as FloorJob
		elif job is SkirtJob:
			entry["skirt"] = job
	var sent: Array[PlanJob] = []
	entry["sent"] = sent
	entry["work"] = work
	var id: int = view.get_instance_id()
	if work.is_empty():
		_serial += 1
		entry["serial"] = _serial
		entry["done"] = true
		waiting[id] = entry
		view.plan_pending = true
		ready.append(id)
		return true
	if not _warm:
		_warm = true
		RoomPlans.warm()
	_serial += 1
	entry["serial"] = _serial
	entry["done"] = false
	var frozen: Dictionary = kit.duplicate()
	for job: PlanJob in work:
		job.prepare(frozen)
	waiting[id] = entry
	view.plan_pending = true
	started += 1
	waiting_most = maxi(waiting_most, waiting.size())
	if bool(entry["first"]):
		_urgent.push_front(id)
	elif bool(entry["urgent"]):
		_urgent.append(id)
	else:
		_queued.append(id)
	_start_batch()
	return true

func hold(on: bool) -> void:
	held_back = on
	if not on:
		_start_batch()

func _start_batch() -> void:
	while not held_back and _running < workers and _start_one():
		pass

func _start_one() -> bool:
	var ids: PackedInt64Array = []
	var serials: PackedInt64Array = []
	var rooms: Array = []
	while rooms.size() < BATCH_MOST and not (_urgent.is_empty() and _queued.is_empty()):
		var id: int = _urgent.pop_front() if not _urgent.is_empty() else _queued.pop_front()
		var entry: Dictionary = waiting.get(id, {})
		if entry.is_empty():
			continue
		ids.append(id)
		serials.append(int(entry["serial"]))
		var work: Array[PlanJob] = entry["work"]
		entry["sent"] = work
		rooms.append(work)
	if rooms.is_empty():
		return false
	_running += 1
	_batch_msecs.append(Time.get_ticks_msec())
	queue.run(OWNER, queue.stamp(OWNER), RoomPlans.work.bind(lane, rooms, native, native != null, not unlaned),
		_taken_up.bind(ids, serials))
	return true

static func work(plan_lane: Mutex, rooms: Array, native_body: Object = null, has_native: bool = false,
		laned: bool = true) -> int:
	for jobs: Array in rooms:
		for job: PlanJob in jobs:
			compute_job(job, true, plan_lane, native_body if has_native else null, laned)
	return rooms.size()

static func compute_job(job: PlanJob, frozen: bool, plan_lane: Mutex, native_body: Object, laned: bool) -> void:
	if native_body != null and job.native_body(native_body, not frozen):
		return
	var lock: bool = job.laned() and (laned or not job is BandSite)
	if lock:
		plan_lane.lock()
	job.compute(frozen)
	if lock:
		plan_lane.unlock()

func _taken_up(_result: Variant, ids: PackedInt64Array, serials: PackedInt64Array) -> void:
	_running = maxi(_running - 1, 0)
	if not _batch_msecs.is_empty():
		_batch_msecs.pop_front()
	for index: int in range(ids.size()):
		var entry: Dictionary = waiting.get(ids[index], {})
		if entry.is_empty() or int(entry["serial"]) != serials[index]:
			dropped += 1
			continue
		var none: Array[PlanJob] = []
		entry["sent"] = none
		entry["done"] = true
		ready.append(ids[index])
	_start_batch()

func poll(most: int = 8) -> void:
	if queue.pending() > 0:
		queue.poll(most)

func finish_ready(until: int = -1) -> int:
	var done: int = 0
	while not ready.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var id: int = ready.pop_front()
		var entry: Dictionary = waiting.get(id, {})
		if entry.is_empty():
			continue
		if not is_instance_valid(entry["view"]):
			waiting.erase(id)
			dropped += 1
			continue
		var skirt: SkirtJob = entry.get("skirt", null)
		if skirt != null and until >= 0 and not skirt.step(until):
			ready.push_front(id)
			break
		if finish(entry["view"], false):
			done += 1
	return done + finish_late(until)

func lay_picture(job: FloorPictureJob, view: MapRoomView) -> void:
	if job.usable():
		FrameBudget.begin(FloorPictureJob.BUDGET)
		job.lay(view, 0)
		FrameBudget.end(FloorPictureJob.BUDGET)
	else:
		late_picture(job)

func late_picture(job: FloorPictureJob) -> void:
	late.append(job)
	if not job.sent_late:
		job.sent_late = true
		queue.run(FloorPictureJob.BUDGET, queue.stamp(FloorPictureJob.BUDGET), FloorPictureJob.work_out.bind(job), _picture_taken)

func _picture_taken(_result: Variant) -> void:
	pass

func late_ready() -> bool:
	for job: FloorPictureJob in late:
		if job.usable() or not job.picture.wanted():
			return true
	return false

func finish_late(until: int) -> int:
	var done: int = 0
	var index: int = 0
	while index < late.size() and (until < 0 or Time.get_ticks_usec() < until):
		var job: FloorPictureJob = late[index]
		if not job.picture.wanted():
			late.remove_at(index)
			late_dropped += 1
			continue
		if not job.usable():
			index += 1
			continue
		late.remove_at(index)
		FrameBudget.begin(FloorPictureJob.BUDGET)
		job.lay(null, 0)
		FrameBudget.end(FloorPictureJob.BUDGET)
		late_laid += 1
		done += 1
	return done

func finish(view: MapRoomView, now: bool = true) -> bool:
	var id: int = view.get_instance_id()
	var entry: Dictionary = waiting.get(id, {})
	if entry.is_empty():
		return true
	var done: bool = entry["done"]
	if done and not now and int(entry.get("tries", 0)) < RETRIES and _again(id, entry):
		return false
	waiting.erase(id)
	view.plan_pending = false
	if done:
		laid += 1
	else:
		finished_at_once += 1
	var sent: Array[PlanJob] = entry["sent"]
	var by_order: Array = [[], [], [], []]
	for job: PlanJob in entry["jobs"]:
		(by_order[job.lay_order()] as Array).append(job)
	var shifted: Dictionary = {}
	for order: int in range(by_order.size()):
		for job: PlanJob in by_order[order]:
			if job is BorderSite and not is_instance_valid(job.holder):
				continue
			if job is FloorPictureJob:
				lay_picture(job as FloorPictureJob, view)
				continue
			if job.apart() and job.answered():
				continue
			if job.apart() and (sent.has(job) or not job.usable()):
				send_apart(view, job.reset(kit))
				continue
			var owner: StringName = job.budget()
			if not owner.is_empty():
				FrameBudget.begin(owner)
			var use: PlanJob = job
			if sent.has(job) or not job.usable():
				if done and job is BandSite:
					bands_at_once += 1
				use = job.reset(kit)
				now(use)
			var key: int = use.holder.get_instance_id() if is_instance_valid(use.holder) else 0
			shifted[key] = int(shifted.get(key, 0)) + use.lay(view, int(shifted.get(key, 0)))
			if not owner.is_empty():
				FrameBudget.end(owner)
	(entry["tail"] as Callable).call()
	return true

const RETRIES: int = 2

func _again(id: int, entry: Dictionary) -> bool:
	var again: Array[PlanJob] = []
	for job: PlanJob in entry["work"]:
		if job is BandSite and (job as BandSite).made and (job as BandSite).missed():
			BandKit.kit_fill(kit, ((job as BandSite).ctx["out"] as Dictionary).get("missing", {}))
			again.append(job)
	if again.is_empty():
		return false
	missed_bands += again.size()
	var frozen: Dictionary = kit.duplicate()
	for job: PlanJob in again:
		var band: BandSite = job as BandSite
		band.prepare(frozen)
		band.ctx["out"] = RoomBands.fresh_out()
		band.made = false
	entry["work"] = again
	entry["done"] = false
	entry["tries"] = int(entry.get("tries", 0)) + 1
	_urgent.push_front(id)
	_start_batch()
	return true

func finish_all() -> void:
	while queue.pending() > 0 or not ready.is_empty():
		queue.drain()
		queue.poll(1 << 20)
		finish_ready()
	for id: int in waiting.keys():
		var entry: Dictionary = waiting[id]
		if is_instance_valid(entry["view"]):
			finish(entry["view"])
		else:
			waiting.erase(id)
	queue.drain()
	queue.poll(1 << 20)
	finish_ready()

func forget(view: MapRoomView) -> void:
	_open.erase(view.get_instance_id())
	if view.plan_pending:
		waiting.erase(view.get_instance_id())
		view.plan_pending = false

func now(job: PlanJob) -> void:
	compute_job(job, false, lane, native, true)

func pending() -> int:
	return waiting.size() + _apart.size()

func waits(view: MapRoomView) -> bool:
	return waiting.has(view.get_instance_id())

func stalled_msec() -> int:
	return Time.get_ticks_msec() - _batch_msecs[0] if _running > 0 and not _batch_msecs.is_empty() else 0

func made(view: MapRoomView) -> bool:
	var entry: Dictionary = waiting.get(view.get_instance_id(), {})
	return not entry.is_empty() and bool(entry["done"])

static func warm() -> float:
	var sum: float = 0.0
	var flat := PackedFloat32Array()
	var hills := PackedFloat32Array()
	hills.resize(ReliefMaths.LIFT_AT + 10)
	for index: int in range(hills.size()):
		hills[index] = 0.3 + 0.05 * float(index & 7)
	hills[ReliefMaths.LAND_AT] = 0.0
	var low: PackedFloat32Array = hills.slice(0, 11)
	var water: PackedFloat32Array = hills.duplicate()
	water[2] = -1.0
	var edge := PackedFloat32Array()
	edge.resize(ReliefMaths.EDGE_SIZE)
	for index: int in range(edge.size()):
		edge[index] = 0.1 * float(index & 3)
	edge[ReliefMaths.EDGE_BITS] = 0.0
	edge[ReliefMaths.EDGE_MASK] = 0.0
	var marked: PackedFloat32Array = edge.duplicate()
	marked[ReliefMaths.EDGE_BITS] = 511.0
	marked[ReliefMaths.EDGE_MASK] = 16.0
	var grid := PackedFloat32Array()
	grid.resize(ReliefMaths.GRID_SIZE)
	for index: int in range(grid.size()):
		grid[index] = 0.1 * float(index & 3)
	for relief: PackedFloat32Array in [flat, low, hills, water]:
		for land: PackedFloat32Array in [PackedFloat32Array(), edge, marked, grid]:
			for point: Vector2 in [Vector2.ZERO, Vector2(3.0, -2.5), Vector2(-7.9, 7.9), Vector2(9.5, 0.5)]:
				sum += GroundHeight.room_ground_at(relief, land, point)
		sum += GroundHeight.room_relief_at(relief, Vector2(1.0, 2.0)) + GroundHeight.room_hills_at(relief, Vector2(1.0, 2.0)) \
			+ GroundHeight.room_lift_at(relief, Vector2(-2.0, 4.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 124010
	for side: int in range(4):
		sum += RoomHedges.hedge_turn(side, rng, 0.05).y + RoomHedges.hedge_noise(Vector2(side * 3.7, -1.3))
	sum += float(RoomHedges.hedge_shade(Vector2(12.0, -40.0), rng))
	var pool: Array[String] = ["a", "b", "c"]
	sum += float(MapRoomView.pick_varied(rng, pool, "b").length())
	var uncut: Array[Rect2] = []
	var cut: Array[Rect2] = [Rect2(-2.5, -1.5, 3.0, 2.0)]
	sum += DrawnGround.room_deferred_at([hills, uncut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	sum += DrawnGround.room_deferred_at([hills, cut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	sum += RoomBorders.warm_sites()
	sum += DressingPlan.warm()
	sum += TreeWords.warm()
	sum += DeckJob.warm()
	return sum
