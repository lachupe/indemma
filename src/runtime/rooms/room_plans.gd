class_name RoomPlans
extends RefCounted
## A room built in steps, its heavy data made on a worker thread (TODO P.13 stage 2, docs/current/world-streaming.md, "The reach preload").
## Three quarters and more of a room of open country is two pure computations: the bodies of its
## sides' bands of growth or rock (RoomBands.band_body(): 6-18 ms a room, every room of 50-130 ms) and the arrays of
## its shaped floor (MapTerrain.relief_arrays(): 2-3.5 ms). A room built out of sight (the reach preload,
## ReachPreload.build_ahead()) leaves both to a worker:
##
##   1. on the main thread, MapWindow.make_room() builds the room as ever between begin() and end(), but what may be
##      left to a worker is handed over as a plan job (PlanJob, ARCH.15) through plan(), which alone decides now or later:
##      RoomBands.build_band() stops after its setup and hands its BandSite over (the side's facts and what the body reads of
##      the room, RoomBands.band_site()), RoomBorders a land border's BorderSite (FEAT.91 package 13), SoilSkirt its SkirtJob,
##      and MapTerrain.relief_mesh() hands back an ArrayMesh with no surface yet, its FloorJob kept (defer_floor()). Everything
##      else of the room is built: its facts are read on the main thread, as ever, and no worker reads the map, the layout or
##      the overlay;
##   2. on a worker, work(): each job's compute() from its own data alone -- the room's "plan": each band's body, each land
##      border's pieces (which read a frozen copy of the land and what the side's run was handed, no node), the floor's arrays;
##   3. on the main thread, finish(): each job laid (PlanJob.lay()) where it would have stood among its holder's children --
##      the floor's surface, the bands' batches, the borders' (RoomBorders.lay_border()), the skirt -- the rock's layer and the
##      materials kept. The room is then as a room
##      built at once is (tests/reach_preload_smoke.gd compares them whole, tools/room_fingerprint.gd).
##
## A room woken or shown before its plan is made is finished there and then on the main thread (finish(): the same
## body, RestingPool.wake()); a room retired before it is forgotten (forget()). What invalidates a room built -- the
## layout laid out again, another overlay, a room found in Discovery mode, an edit to its props -- retires it as it
## retires any room at rest (RestingPool.check_resting(), rebuild_rooms(), reload_visuals()), and with it its plan: a
## plan carries no facts of its own that could go stale apart from its room.
##
## Threads. Everything here is the main thread's but work(), which runs on a worker with data that is the job's own
## from the moment it is handed over: the contexts (read only by the body but for their "out", which no one else
## touches until the job is taken up), a copy of the kit's table (`kit`: the meshes and lists a band asks NatureKit
## for, which the main thread's bodies fill; a worker never reads NatureKit's own remembered meshes, and a body that
## asks its copy for a piece it does not hold says so and is made again on the main thread), and the floor's arguments.
## A mesh is only asked its bounds on a worker (Mesh.get_aabb() of a kit mesh nobody changes).
##
## godot#124010 (src/runtime/core/job_queue.gd, GroundJobs): two threads in the first run of one GDScript operator can crash.
## JobQueue runs the first job of work() alone; beyond that every band body and every floor, on a worker and on the
## main thread alike (compute_job(), now()), runs with `lane` held, so no two threads are ever in that code at
## once, whatever branch one of them takes for the first time; and warm() runs once on the main thread, before the
## first job, the helpers the body shares with code the main thread runs outside the lane (the ground's heights, the
## hedgerows' fields).
##
## The native bands (2026-10-09, BandBodies; on by default with "fast rooms" since 2026-10-10, FastRooms): with the
## library loaded and `INDEMMA_NATIVE_BANDS` not 0 a band's body is
## the C++ one (NativeBands), on the worker and on the main thread alike, without the lane: it calls nothing of GDScript's
## and reads only its ctx. With `INDEMMA_PLAN_WORKERS=N` or `--plan-workers=N` (1 to 3; 2 with fast rooms)
## up to N batches are with the pool at once; what of a plan is GDScript's still runs with the lane held. `unlaned` (the
## probe's stress run only, tools/band_body_probe.gd) runs GDScript's body on the workers without the lane, after warm():
## the very race godot#124010 names, there to be measured, never in play.
##
## Who owns one: the window (MapWindow.plans), which hands it to the views it builds (MapRoomView.plans). A view with
## none (a test's, a tool's, a miniature's own) builds its bands and floor at once, as before.

const OWNER: StringName = &"rooms"
## The meta a deferred floor's mesh keeps its arguments under until its surface is added (defer_floor(), finish()).
const FLOOR_INPUTS: StringName = RoomRelief.FLOOR_INPUTS

## Plans baked ahead for the whole map (RoomBake, a proof of concept; `--bake=DIR`): end() takes a room's baked plan as
## one a worker has just made; finish() records what it lays while the bake is made (tools/bake_rooms.gd). Null: none.
var bake: RoomBake = RoomBake.from_command_line()

## The kit's table (BandKit.kit_mesh()): "m:piece" and "h:piece" a mesh or null, "p:hash" and "o:name" a list.
var kit: Dictionary = {}
## Whether a room built in steps leaves its soil skirt to the frames after (SkirtJob; INDEMMA_SKIRT_DEFER=0 keeps it in
## the room's own build, as before 2026-10-11: for the before-and-after).
var skirts_deferred: bool = OS.get_environment("INDEMMA_SKIRT_DEFER") != "0"
## Whether the room being built now leaves its bands' bodies and its floor's arrays to a worker (begin(), end()).
var deferring: bool = false
var lane := Mutex.new()
var queue := JobQueue.new()
## The C++ body (BandBodies.native_if_wanted()), or null for GDScript's.
var native: Object = BandBodies.native_if_wanted()
## How many batches may be with the pool at once (BandBodies.workers_wanted()).
var workers: int = BandBodies.workers_wanted()
## GDScript's body on the workers without the lane: the probe's stress run only (the header).
var unlaned: bool = false
## Nothing handed to the pool while set (a probe collecting plans of its own).
var held_back: bool = false

func _init() -> void:
	FastRooms.announce(native != null, BandBodies.native_wanted(), workers, RoomDataCache.wanted(), BandBodies.native_missing())
## The rooms whose plan is not laid yet, by their view's instance id: {"view", "jobs" (every PlanJob deferred, in order), "work"
## (those the worker computes), "sent" (those a worker holds now), "skirt" (its SkirtJob, if any), "serial", "done" (taken up)}.
var waiting: Dictionary[int, Dictionary] = {}
## Those of them whose job is taken up, oldest first: finish_ready() lays them.
var ready: Array[int] = []
## Those not handed to the worker yet, in the order they are: the rooms the window draws (`urgent`) before the rooms
## built for the body's reach, each list oldest first, which is nearest first as the window builds them.
var _urgent: Array[int] = []
var _queued: Array[int] = []
## How many batches are with the pool: at most `workers`. With GDScript's body one is the most worth having -- every
## piece of a plan runs with the lane held, so more jobs at once would only hold more of the pool's threads waiting for
## it; with the C++ body the bands of several batches are made at once.
var _running: int = 0
## When each batch with the pool was handed over, oldest first (stalled_msec()).
var _batch_msecs: Array[int] = []
## How many rooms a batch holds at the most: its rooms are taken up together when the last is made, so a batch is
## kept to about a tenth of a second of the worker.
const BATCH_MOST: int = 6
var _collecting: Dictionary = {}
var _serial: int = 0
var _warm: bool = false
## For the probe and the tests: rooms handed to a worker, rooms laid from a worker's plan, rooms finished on the main
## thread before their plan came (woken, shown, settled), bands made again because the worker's copy of the kit lacked a
## piece, and jobs whose result nobody wanted any more.
var started: int = 0
var laid: int = 0
var finished_at_once: int = 0
var missed_bands: int = 0
var dropped: int = 0
## Bands of a plan taken up that were made on the main thread after all (the kit's piece still lacking after RETRIES).
var bands_at_once: int = 0
## The most rooms that waited at once.
var waiting_most: int = 0

## The room `view` is about to be built in steps: the jobs handed to plan() are collected for it.
## `urgent`: a room the window draws, whose plan is made before those of the rooms built for the body's reach.
func begin(view: MapRoomView, urgent: bool = false) -> void:
	deferring = true
	var jobs: Array[PlanJob] = []
	_collecting = {"view": view, "jobs": jobs, "urgent": urgent}

## A piece of the room `view`'s build (PlanJob): left to the worker where the room is built in steps and the job may be
## (PlanJob.deferrable(); laid by finish()), else computed here and now -- the C++ body where the job has one, else with the lane
## held where the room has plans (godot#124010: the worker may be in the same code). Whether it was left (the caller lays nothing).
static func plan(view: MapRoomView, job: PlanJob) -> bool:
	var plans: RoomPlans = view.plans
	if plans != null and plans.deferring and job.deferrable(plans):
		plans.collect(job)
		return true
	if plans != null:
		plans.now(job)
	else:
		job.compute(false)
	return false

## `job` left to the worker, for the room being built in steps (plan(), defer_floor()).
func collect(job: PlanJob) -> void:
	(_collecting["jobs"] as Array[PlanJob]).append(job)

## The floor's mesh, with no surface until its arrays are made (FloorJob): `inputs` are relief_arrays()' arguments, kept on it
## (FLOOR_INPUTS) until then so that what the room's build stands on the floor meanwhile reads the ground as the grid
## kept with the arrays will (GroundHeight.in_room(), deferred_height()).
func defer_floor(inputs: Array) -> ArrayMesh:
	var job := FloorJob.new(inputs)
	collect(job)
	return job.mesh

## The room is built but for what was deferred: its job is started. Whether anything was deferred (the room waits).
func end(view: MapRoomView) -> bool:
	deferring = false
	var entry: Dictionary = _collecting
	_collecting = {}
	var jobs: Array[PlanJob] = entry["jobs"]
	if jobs.is_empty():
		return false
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
		# The skirt alone: nothing for the worker, laid by the next finish_ready() once its points are worked out.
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
	# The job's own data from here on: each band's context with a copy of the kit's table as it stands, and the floor's
	# arguments. Nothing of it is touched on this thread until the job is taken up.
	var frozen: Dictionary = kit.duplicate()
	for job: PlanJob in work:
		job.prepare(frozen)
	waiting[id] = entry
	view.plan_pending = true
	# A plan baked for this room, of the same shape: taken as made, laid by the next finish_ready() or finish().
	var baked: Dictionary = bake.plan_of(view.id) if bake != null and not bake.recording else {}
	if not baked.is_empty() and (baked["outs"] as Array).size() == bands.size() \
			and (baked["arrays"] as Array).is_empty() == (floor == null):
		for index: int in range(bands.size()):
			bands[index].ctx["out"] = baked["outs"][index]
			bands[index].made = true
		if floor != null:
			floor.arrays = baked["arrays"]
		entry["done"] = true
		ready.append(id)
		return true
	started += 1
	waiting_most = maxi(waiting_most, waiting.size())
	if bool(entry["urgent"]):
		_urgent.append(id)
	else:
		_queued.append(id)
	_start_batch()
	return true

## Holds the plans back from the pool (`on`), or lets them go and hands the pool what waits (a test that needs rooms to
## pile up waiting, which the C++ body on two workers otherwise makes too fast to catch: reach_preload_smoke's relaid).
func hold(on: bool) -> void:
	held_back = on
	if not on:
		_start_batch()

## Hands the pool the next rooms waiting, the window's own first, while fewer than `workers` batches are with it.
func _start_batch() -> void:
	while not held_back and _running < workers and _start_one():
		pass

## One batch to the pool; whether there was anything to hand over.
func _start_one() -> bool:
	var ids: PackedInt64Array = []
	var serials: PackedInt64Array = []
	var rooms: Array = []
	while rooms.size() < BATCH_MOST and not (_urgent.is_empty() and _queued.is_empty()):
		var id: int = _urgent.pop_front() if not _urgent.is_empty() else _queued.pop_front()
		# Forgotten or finished on the main thread meanwhile.
		var entry: Dictionary = waiting.get(id, {})
		if entry.is_empty():
			continue
		ids.append(id)
		serials.append(int(entry["serial"]))
		# The worker's from here until the batch is taken up (_taken_up()): finish() lays none of them as made meanwhile.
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

## On a worker: the plans of a batch of rooms, in order, each room's jobs (PlanJob.compute(), frozen). The results are in the jobs
## themselves. A band's body is the C++ one where `has_native` (no lane), else GDScript's with the lane held (`laned`; without
## it only in the probe's stress run); every other job's with the lane held. The branches take their flags as made on the
## main thread: no operator here runs for the first time on two threads at once (godot#124010).
static func work(plan_lane: Mutex, rooms: Array, native_body: Object = null, has_native: bool = false,
		laned: bool = true) -> int:
	for jobs: Array in rooms:
		for job: PlanJob in jobs:
			compute_job(job, true, plan_lane, native_body if has_native else null, laned)
	return rooms.size()

## `job` computed (`frozen` on a worker): the C++ body where it has one (`native`), else its own with the lane held where it asks for
## it -- the one place the lane is taken (a band's GDScript body goes without only where `laned` is off: the probe's stress run).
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

## Once a frame: takes up the jobs that are done (JobQueue.poll()).
func poll(most: int = 8) -> void:
	if queue.pending() > 0:
		queue.poll(most)

## The least of a frame a room's skirt is given to be worked out in (finish_ready()), whatever the budget says.
const SKIRT_SLICE_USEC: int = 3000

## Lays the plans taken up, oldest first, until `until` (microseconds; -1 for all of them). How many rooms were laid.
## A room whose skirt is still to be worked out (SkirtJob) is worked on until then, SKIRT_SLICE_USEC at least where
## nothing was laid yet, and laid in a later frame where it is not whole by then.
func finish_ready(until: int = -1) -> int:
	var done: int = 0
	while not ready.is_empty() and (until < 0 or done == 0 or Time.get_ticks_usec() < until):
		var id: int = ready.pop_front()
		var entry: Dictionary = waiting.get(id, {})
		if entry.is_empty():
			continue
		# A room freed with the frame it was kept in (FrameCache's evictions free their rooms themselves).
		if not is_instance_valid(entry["view"]):
			waiting.erase(id)
			dropped += 1
			continue
		var skirt: SkirtJob = entry.get("skirt", null)
		if skirt != null and until >= 0:
			var slice_end: int = until if done > 0 else maxi(until, Time.get_ticks_usec() + SKIRT_SLICE_USEC)
			if not skirt.step(slice_end):
				ready.push_front(id)
				break
		if finish(entry["view"], false):
			done += 1
	return done

## Lays what was deferred of `view` into it: each job from its plan where the worker has made it, and made here (PlanJob.reset(),
## now()) where it has not yet (a room woken or shown before its plan came). Where a band's body on the worker lacked a
## piece of the kit, the table is filled and the room goes back to the worker for those bands (twice at the most, then
## they are made here); with `now` (a room woken, the tests' settling) they are made here at once. Whether the room is
## laid; true for a room with nothing waiting.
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
	# A job a worker holds is not read here (its data may still be written there): one of the same inputs is made instead.
	var sent: Array[PlanJob] = entry["sent"]
	# In the order a room built at once lays them: the floor, the bands, the borders, the skirt; each kind in the order deferred.
	var by_order: Array = [[], [], [], []]
	for job: PlanJob in entry["jobs"]:
		(by_order[job.lay_order()] as Array).append(job)
	var floor_arrays: Array = []
	# What each band was laid from, for the bake: the context the body ran in (a copy where it ran here).
	var laid_outs: Array = []
	# Children laid by a job before another in the same holder (a border's batches where the next border's would have stood).
	var shifted: Dictionary = {}
	var rocky: bool = false
	var tail: Callable = entry.get("tail", Callable())
	for order: int in range(by_order.size()):
		if order == 3 and rocky and not tail.is_valid():
			view.mark_rock()
			# The bands' rock under the ice of the chasm of Unqalome as the rest of the room (TODO FEAT.50).
			IceCoat.again(view)
		for job: PlanJob in by_order[order]:
			if job is BorderSite and not is_instance_valid(job.holder):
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
			if use is BandSite:
				laid_outs.append((use as BandSite).ctx["out"])
				rocky = true
			elif use is BorderSite:
				rocky = true
			elif use is FloorJob:
				floor_arrays = (use as FloorJob).arrays
	if bake != null and (bake.recording or bake.checking):
		bake.record(view.id, laid_outs, floor_arrays)
	if tail.is_valid():
		tail.call()
	return true

## How often a room goes back to the worker for the bands that lacked a piece of the kit.
const RETRIES: int = 2

## The bands of a plan taken up whose bodies lacked a piece of the kit: the table gets what they lacked and the room
## goes to the head of the line again, for those bands alone. Whether there were any.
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
	# The floor's arrays are made, the borders' pieces and the other bands: the worker is handed what is left.
	entry["work"] = again
	entry["done"] = false
	entry["tries"] = int(entry.get("tries", 0)) + 1
	_urgent.push_front(id)
	_start_batch()
	return true

func then(view: MapRoomView, tail: Callable) -> void:
	var entry: Dictionary = waiting.get(view.get_instance_id(), {})
	if entry.is_empty():
		tail.call()
		return
	entry["tail"] = tail

## The rooms that wait, laid at once (the tests' settling; nothing in play calls it).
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

## `view` is going (retired, freed): its plan is nobody's.
func forget(view: MapRoomView) -> void:
	if view.plan_pending:
		waiting.erase(view.get_instance_id())
		view.plan_pending = false

## `job` computed here on the main thread, now (plan(), finish()): the C++ body where it has one and it is on, else its own with
## the lane held where it asks for it.
func now(job: PlanJob) -> void:
	compute_job(job, false, lane, native, true)

## How many rooms wait for their plan.
func pending() -> int:
	return waiting.size()

## Whether `view` waits for its plan.
func waits(view: MapRoomView) -> bool:
	return waiting.has(view.get_instance_id())

## How long the batch with the worker has been out, in milliseconds; 0 with none out. A batch is about a tenth of a
## second of a worker's (BATCH_MOST): out for a second and more, the pool's low-priority threads are held by other work
## (the engine's pipeline compiles share them) and no plan is coming (RestingPool.wake_some(), FIX.62).
func stalled_msec() -> int:
	return Time.get_ticks_msec() - _batch_msecs[0] if _running > 0 and not _batch_msecs.is_empty() else 0

## Whether `view`'s plan is made and only waits to be laid (finish_ready()).
func made(view: MapRoomView) -> bool:
	var entry: Dictionary = waiting.get(view.get_instance_id(), {})
	return not entry.is_empty() and bool(entry["done"])

## Runs once, on the main thread, the functions a plan's code shares with code the main thread runs outside the lane
## (godot#124010, the header): the ground's heights with and without hills, a raised room's lift and an eased edge, the
## hedgerows' fields and turns, and the varied pick. Returns a sum of what they gave, the same on every run.
static func warm() -> float:
	var sum: float = 0.0
	var flat := PackedFloat32Array()
	# A raised room's relief as far as the height it stands at (TerrainFacts.relief_of()), one of hills alone, and one of
	# water, whose middle is kept level.
	var hills := PackedFloat32Array()
	hills.resize(TerrainFacts.LIFT_AT + 10)
	for index: int in range(hills.size()):
		hills[index] = 0.3 + 0.05 * float(index & 7)
	hills[TerrainFacts.LAND_AT] = 0.0
	var low: PackedFloat32Array = hills.slice(0, 11)
	var water: PackedFloat32Array = hills.duplicate()
	water[2] = -1.0
	var edge := PackedFloat32Array()
	edge.resize(TerrainFacts.EDGE_SIZE)
	for index: int in range(edge.size()):
		edge[index] = 0.1 * float(index & 3)
	edge[TerrainFacts.EDGE_BITS] = 0.0
	edge[TerrainFacts.EDGE_MASK] = 0.0
	var marked: PackedFloat32Array = edge.duplicate()
	marked[TerrainFacts.EDGE_BITS] = 511.0
	marked[TerrainFacts.EDGE_MASK] = 16.0
	# And a grid edge, the floor the bake's fine grid gives (TerrainFacts.floor_grid()).
	var grid := PackedFloat32Array()
	grid.resize(TerrainFacts.GRID_SIZE)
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
	# The floor's lines, which a worker's MapTerrain.relief_arrays() and the main thread's deferred_height() share, uncut
	# and cut by an opening.
	var uncut: Array[Rect2] = []
	var cut: Array[Rect2] = [Rect2(-2.5, -1.5, 3.0, 2.0)]
	sum += GroundHeight.room_deferred_at([hills, uncut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	sum += GroundHeight.room_deferred_at([hills, cut, 0.0, PackedFloat32Array(), edge], Vector2(-1.2, 0.7))
	# The land borders' plans: Placement, the tones and the kept-clear and line reads (RoomBorders.warm_sites()).
	sum += RoomBorders.warm_sites()
	return sum
