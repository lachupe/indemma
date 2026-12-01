class_name BarrierPreload
extends RefCounted

# The barriers' meshes made ahead (FEAT.91 package 3, "Kit preload"). A barrier side (RoomBorders: a bank's rocks, a
# hedge's plants and masses, a land border's accents, the growth barrier's generated stems, trunks and brambles) asked
# NatureKit.mesh(), crown(), clump() and GrowthStems.mesh() for its pieces in the room's build, and the first room with a
# kind made them there, on the main thread: the file read (kit.load.barrier), the scene's meshes merged, a rock's
# materials, a hedge's crowns and masses (tens of thousands of vertices in GDScript) and the stems (kit.mesh.barrier).
#
# Now, from the window's first frame (MapWindow.stream(); they need no map, so they are made while it loads): the files of
# every one not made yet are read on the loader's threads (KitLoad.request(), the one reader of the kits' files; a load()
# on a worker thread leaked a RefCounted a file at exit), and once all are read the meshes are made on a worker thread, by the
# same functions (NatureKit.from_scene(), crown_of(), clump_of(), GrowthStems.make()), and taken
# into their caches on the main thread when the worker is done (NatureKit.adopt(), GrowthStems.adopt()), each only
# where a room did not make it first. Looks are unchanged: the same mesh, made earlier.
#
# Thread-safety: the worker reads no static state and touches no scene tree. What the makers would read lazily is
# fixed on the main thread first and handed over: each file's scene (read as ModelTextures.resolve() names it), its catalogue
# entry, the meshes the caches already hold, the town pack's material (TownKit.source_material()), the stems' bark
# (MaterialLibrary.standard(), main-thread only). Its nodes (a scene's instance, to merge its meshes) are never in a tree.
# What it asks the RenderingServer (a mesh's arrays, a new mesh) goes through the server's command queue to the main
# thread (Godot's thread-safe server calls), so the main thread never waits for the worker: drain() syncs the server
# while it waits, and the worker stops between jobs once told to (_cancel).
#
# INDEMMA_BARRIER_PRELOAD: "0" off, "1" on; unset, on but under the headless display (as KitWarmer.ENV: the dummy
# renderer's storage is not safe for a mesh made beside the main thread), where "1" makes the same meshes inline, at once,
# for the tests. The pipelines of the barriers' materials are ShaderWarmup's (data/render/warm_kinds.json).

const ENV: String = "INDEMMA_BARRIER_PRELOAD"
var enabled: bool = OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")
## On a worker where a renderer stands; inline under the headless display.
var threaded: bool = DisplayServer.get_name() != "headless"

var _started: bool = false
var _task: int = -1
var _mutex := Mutex.new()
## The worker's meshes, taken up by poll(): {"meshes", "crowns", "clumps", "stems"} each name -> Mesh; empty until done.
var _result: Dictionary = {}
## Set by drain(): the worker stops at its next job.
var _cancel: bool = false
## The files being read for the worker (KitLoad, on the loader's threads), those waiting to be, and the work waiting for
## them. At most READ_MOST at once: the loader's threads are WorkerThreadPool's, and a read waits on the
## main thread's server queue while the main thread may wait on the pool (the renderer's own tasks): with every thread
## reading (48 files asked at once) the start hung.
const READ_MOST: int = 2
var _reading: Dictionary[String, bool] = {}
var _to_read: Array[String] = []
var _reading_on: bool = false
## The files read, taken from KitLoad's hold until the worker has their scenes (the resource cache keeps a file only
## while it is held).
var _read: Dictionary[String, Resource] = {}
var _work: Array = []

## Counters for the probes: what was made ahead, what of it was taken (a room had not made it first), the worker's time,
## the main thread's (start() and the taking).
var made: int = 0
var adopted: int = 0
var worker_usec: int = 0
var main_usec: int = 0
var done: bool = false
## When start() ran and take() was done (msec).
var _started_msec: int = 0
var _done_msec: int = 0

## The frame's part: starts the worker once, takes its meshes once it is done. Main thread.
func poll() -> void:
	if not enabled or done:
		return
	if not _started:
		_started = true
		start()
		return
	if _reading_on:
		read()
		return
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		take()

## Gathers what is not made yet and makes it: on a worker, or inline (threaded false).
func start() -> void:
	var at: int = Time.get_ticks_usec()
	_started_msec = Time.get_ticks_msec()
	var jobs: Array = []
	var have: Dictionary = {}
	var crowns_have: Dictionary = {}
	for piece: String in NatureKit.barrier_pieces():
		if NatureKit.cached(piece):
			have[piece] = NatureKit.mesh(piece)
			continue
		var path: String = NatureKit.path_of(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		jobs.append([piece, path, NatureKit.making_entry(piece).duplicate(true)])
	for piece: String in NatureKit.HEDGE_CROWNS:
		if NatureKit.crown_cached(piece):
			crowns_have[piece] = NatureKit.crown(piece)
	var clumps: Array[String] = []
	for name: String in NatureKit.HEDGE_MASSES:
		if not NatureKit.clump_cached(name):
			clumps.append(name)
	var stems: Array[String] = []
	for kind: String in GrowthStems.KINDS:
		for variant: int in range(GrowthStems.VARIANTS):
			var key: String = GrowthStems.key_of(kind, variant)
			if not MaterialLibrary.shapes().has_built(key):
				stems.append(kind + "|" + key)
	TownKit.source_material()
	var bark: Material = MaterialLibrary.standard(GrowthStems.BARK)
	main_usec += Time.get_ticks_usec() - at
	_work = [jobs, have, crowns_have, clumps, stems, bark]
	if not threaded:
		for job: Array in jobs:
			job[1] = KitLoad.scene(job[1], &"kit.load.barrier")
		_run.callv(_work)
		take()
		return
	# The files read on the loader's threads, taken on the main thread (KitLoad.take()); the worker gets the scenes.
	for job: Array in jobs:
		if not KitLoad.cached(job[1]) and not job[1] in _to_read:
			_to_read.append(job[1])
	_reading_on = true
	read()

## Takes the files read; once all are, the scenes go into the jobs and the worker starts. Main thread.
func read() -> void:
	KitLoad.poll()
	while _reading.size() < READ_MOST and not _to_read.is_empty():
		var next: String = _to_read.pop_front()
		if KitLoad.request(next) or KitLoad.reading(next):
			_reading[next] = true
	for path: String in _reading.keys():
		if KitLoad.reading(path):
			continue
		var got: Resource = KitLoad.take(path)
		if got != null:
			_read[path] = got
		_reading.erase(path)
	if not _reading.is_empty() or not _to_read.is_empty():
		return
	_reading_on = false
	var at: int = Time.get_ticks_usec()
	for job: Array in _work[0]:
		# Read now, or in the resource cache already (a file that failed: null, its mesh is made on demand as before).
		var path: String = job[1]
		job[1] = _read[path] as PackedScene if _read.has(path) else KitLoad.cached_scene(path)
	main_usec += Time.get_ticks_usec() - at
	_task = Workers.start(_run.bindv(_work), null, false, "BarrierPreload")
	_work = []
	_read.clear()

## The worker: every job's mesh, then the crowns, the masses and the stems. Reads only what it is handed.
func _run(jobs: Array, have: Dictionary, crowns_have: Dictionary, clumps: Array[String], stems: Array[String], bark: Material) -> void:
	var at: int = Time.get_ticks_usec()
	var meshes: Dictionary = {}
	for job: Array in jobs:
		if _cancel:
			return
		var mesh: Mesh = NatureKit.from_scene(job[1], job[2])
		if mesh != null:
			meshes[job[0]] = mesh
	var all: Dictionary = have.merged(meshes)
	var crowns: Dictionary = {}
	for piece: String in NatureKit.HEDGE_CROWNS:
		var source: String = ModelSet.crown_source(piece)   # the model set's leaf crown where installed (PERF.35)
		if not crowns_have.has(piece) and all.get(source) != null:
			var leaves: Mesh = ModelSet.crown_of(all[source], piece)
			if leaves != null:
				crowns[piece] = leaves
	var every_crown: Dictionary = crowns_have.merged(crowns)
	var masses: Dictionary = {}
	for name: String in clumps:
		if _cancel:
			return
		var leaves_of: Dictionary = {}
		for part: Array in NatureKit.HEDGE_MASSES[name]:
			var piece: String = part[0]
			leaves_of[piece] = every_crown.get(piece) if piece in NatureKit.HEDGE_CROWNS else all.get(piece)
		var mass: Mesh = NatureKit.clump_of(name, leaves_of)
		if mass != null:
			masses[name] = mass
	var generated: Dictionary = {}
	for each: String in stems:
		var kind: String = each.get_slice("|", 0)
		var key: String = each.substr(kind.length() + 1)
		generated[key] = GrowthStems.make(kind, key, bark)
	_mutex.lock()
	_result = {"meshes": meshes, "crowns": crowns, "clumps": masses, "stems": generated}
	worker_usec = Time.get_ticks_usec() - at
	_mutex.unlock()

## Takes the worker's meshes into their caches. Main thread.
func take() -> void:
	var at: int = Time.get_ticks_usec()
	_mutex.lock()
	var result: Dictionary = _result
	_result = {}
	_mutex.unlock()
	done = true
	if result.is_empty():
		return
	for part: String in ["meshes", "crowns", "clumps", "stems"]:
		made += (result[part] as Dictionary).size()
	adopted = NatureKit.adopt(result["meshes"], result["crowns"], result["clumps"])
	for key: String in result["stems"]:
		if not MaterialLibrary.shapes().has_built(key):
			adopted += 1
		GrowthStems.adopt(key, result["stems"][key])
	main_usec += Time.get_ticks_usec() - at
	_done_msec = Time.get_ticks_msec()

## Stops the worker, where it runs (the window leaves the tree), and waits for it: its meshes are dropped. The server is
## synced meanwhile, so that a call of the worker's waiting in its queue is answered.
func drain() -> void:
	# The reads under way are KitLoad's, drained by the window after this (KitLoad.drain()); those not asked for yet
	# are dropped.
	_to_read.clear()
	_reading_on = false
	_reading.clear()
	if _task < 0:
		return
	_cancel = true
	while not WorkerThreadPool.is_task_completed(_task):
		RenderingServer.force_sync()
		OS.delay_usec(500)
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1

func counters() -> Dictionary:
	return {"made": made, "adopted": adopted, "worker_ms": worker_usec / 1000, "main_ms": main_usec / 1000, "done": done,
		"start_ms": _started_msec, "wall_ms": _done_msec - _started_msec if _done_msec > 0 else -1}
