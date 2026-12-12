class_name BarrierPreload
extends RefCounted

const ENV: String = "INDEMMA_BARRIER_PRELOAD"
var enabled: bool = OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")
var threaded: bool = DisplayServer.get_name() != "headless"

var _started: bool = false
var _task: int = -1
var _mutex := Mutex.new()
var _result: Dictionary = {}
var _cancel: bool = false
const READ_MOST: int = 2
var _reading: Dictionary[String, bool] = {}
var _to_read: Array[String] = []
var _reading_on: bool = false
var _read: Dictionary[String, Resource] = {}
var _work: Array = []

var made: int = 0
var adopted: int = 0
var worker_usec: int = 0
var main_usec: int = 0
var done: bool = false
var _started_msec: int = 0
var _done_msec: int = 0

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

func start() -> void:
	var at: int = Time.get_ticks_usec()
	_started_msec = Time.get_ticks_msec()
	var jobs: Array = []
	var have: Dictionary = {}
	var crowns_have: Dictionary = {}
	for piece: String in NatureMeshes.barrier_pieces():
		if NatureMeshes.cached(piece):
			have[piece] = NatureMeshes.mesh(piece)
			continue
		var path: String = NatureKit.path_of(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		jobs.append([piece, path, NatureMeshes.making_entry(piece).duplicate(true)])
	for piece: String in NatureKit.HEDGE_CROWNS:
		if NatureMeshes.crown_cached(piece):
			crowns_have[piece] = NatureMeshes.crown(piece)
	var clumps: Array[String] = []
	for name: String in NatureKit.HEDGE_MASSES:
		if not NatureMeshes.clump_cached(name):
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
	for job: Array in jobs:
		if not job[1] in _to_read:
			_to_read.append(job[1])
	_reading_on = true
	read()

func read() -> void:
	while _reading.size() < READ_MOST and not _to_read.is_empty():
		var next: String = _to_read.pop_front()
		_reading[next] = true
		KitLoad.late(next, _took.bind(next))
	if not _reading.is_empty() or not _to_read.is_empty():
		return
	_reading_on = false
	var at: int = Time.get_ticks_usec()
	for job: Array in _work[0]:
		job[1] = _read.get(job[1]) as PackedScene
	main_usec += Time.get_ticks_usec() - at
	_task = Workers.start(_run.bindv(_work), null, false, "BarrierPreload")
	_work = []
	_read.clear()

func _took(got: Resource, path: String) -> void:
	_read[path] = got
	_reading.erase(path)

func _run(jobs: Array, have: Dictionary, crowns_have: Dictionary, clumps: Array[String], stems: Array[String], bark: Material) -> void:
	var at: int = Time.get_ticks_usec()
	var meshes: Dictionary = {}
	for job: Array in jobs:
		if _cancel:
			return
		var mesh: Mesh = ModelMeshes.leveled(NatureMeshes.from_scene(job[1], job[2]))
		if mesh != null:
			meshes[job[0]] = mesh
	var all: Dictionary = have.merged(meshes)
	var crowns: Dictionary = {}
	for piece: String in NatureKit.HEDGE_CROWNS:
		var source: String = ModelSet.crown_source(piece)   # the model set's leaf crown where installed (PERF.35)
		if not crowns_have.has(piece) and all.get(source) != null:
			var leaves: Mesh = ModelMeshes.leveled(NatureMeshes.crown_of_model(all[source], piece))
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
		var mass: Mesh = ModelMeshes.leveled(NatureMeshes.clump_of(name, leaves_of))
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
	adopted = NatureMeshes.adopt(result["meshes"], result["crowns"], result["clumps"])
	for key: String in result["stems"]:
		if not MaterialLibrary.shapes().has_built(key):
			adopted += 1
		GrowthStems.adopt(key, result["stems"][key])
	main_usec += Time.get_ticks_usec() - at
	_done_msec = Time.get_ticks_msec()

func drain() -> void:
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
