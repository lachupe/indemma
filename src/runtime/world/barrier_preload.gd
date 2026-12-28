class_name BarrierPreload
extends RefCounted

const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")

const ENV: String = "INDEMMA_BARRIER_PRELOAD"
var enabled: bool = OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")
var threaded: bool = DisplayServer.get_name() != "headless"

var _started: bool = false
var _task: int = -1
var _mutex := Mutex.new()
var _result: Dictionary = {}
var _cancel: bool = false
var _generation: int = 0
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
	var lod_paths: Array[String] = []
	var have: Dictionary = {}
	var crowns_have: Dictionary = {}
	for piece: String in NatureMeshes.all_pieces():
		if ThornMeshes.supports(piece) and ThornMeshes.available():
			continue
		if NatureMeshes.cached(piece):
			have[piece] = NatureMeshes.mesh(piece)
			continue
		var path: String = NatureMeshes.model_path(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var entry: Dictionary = NatureMeshes.making_entry(piece).duplicate(true)
		jobs.append([piece, path, entry])
		for extra: String in NatureMeshes.level_files_of(entry):
			if ResourceLoader.exists(extra) and not extra in lod_paths:
				lod_paths.append(extra)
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
	var town_jobs: Array = []
	for piece: String in TownKit.PIECES:
		if TownKit.cached(piece):
			continue
		var path: String = TownKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path):
			town_jobs.append([piece, path])
	var cave_jobs: Array = []
	for entry: Array in CaveKit.preload_entries():
		if not ModelMeshes.has(str(entry[0])):
			cave_jobs.append([str(entry[0]), str(entry[1]), str(entry[2])])
	TownKit.source_material()
	var bark: Material = MaterialLibrary.standard(GrowthStems.BARK)
	var woods: Dictionary = NatureMeshes.woodland_entry()
	main_usec += Time.get_ticks_usec() - at
	_work = [jobs, lod_paths, have, crowns_have, clumps, stems, bark, town_jobs, cave_jobs, woods]
	if not threaded:
		for job: Array in jobs:
			job[1] = KitLoad.scene(job[1], &"kit.load.barrier")
		var lod_scenes: Dictionary[String, Resource] = {}
		for extra: String in lod_paths:
			lod_scenes[extra] = NatureMeshes.level_resource(extra, &"kit.load.barrier")
		for job: Array in town_jobs:
			job[1] = KitLoad.scene(job[1], &"kit.load")
		for job: Array in cave_jobs:
			job[1] = KitLoad.scene(job[1], &"kit.load")
		_work[1] = lod_scenes
		_run.callv(_work)
		take()
		return
	var queued: Dictionary[String, bool] = {}
	for job: Array in jobs:
		_queue_path(str(job[1]), queued)
	for extra: String in lod_paths:
		_queue_path(extra, queued)
	for job: Array in town_jobs:
		_queue_path(str(job[1]), queued)
	for job: Array in cave_jobs:
		_queue_path(str(job[1]), queued)
	_to_read.reverse()
	_reading_on = true
	read()

func _queue_path(path: String, queued: Dictionary[String, bool]) -> void:
	if path.is_empty() or queued.has(path):
		return
	queued[path] = true
	var kept: Resource = KitLoad.kept_ready(ModelTextures.resolve(path))
	if kept != null:
		_read[path] = kept
	else:
		_to_read.append(path)

func read() -> void:
	while _reading.size() < READ_MOST and not _to_read.is_empty():
		var next: String = _to_read.pop_back()
		_reading[next] = true
		KitLoad.late(next, _took.bind(next, _generation))
	if not _reading.is_empty() or not _to_read.is_empty():
		return
	_reading_on = false
	var at: int = Time.get_ticks_usec()
	for job: Array in _work[0]:
		job[1] = _read.get(job[1]) as PackedScene
	var lod_scenes: Dictionary[String, Resource] = {}
	for extra: String in _work[1]:
		lod_scenes[extra] = _read[extra]
	_work[1] = lod_scenes
	for job: Array in _work[7]:
		job[1] = _read.get(job[1]) as PackedScene
	for job: Array in _work[8]:
		job[1] = _read.get(job[1]) as PackedScene
	main_usec += Time.get_ticks_usec() - at
	_task = Workers.start(_run.bindv(_work), null, true, "BarrierPreload")
	_work = []
	_read.clear()

func _took(got: Resource, path: String, generation: int) -> void:
	if generation != _generation:
		return
	_read[path] = got
	_reading.erase(path)

func _cancelled() -> bool:
	_mutex.lock()
	var stopped: bool = _cancel
	_mutex.unlock()
	return stopped

func _run(jobs: Array, lod_scenes: Dictionary, have: Dictionary, crowns_have: Dictionary, clumps: Array[String],
		stems: Array[String], bark: Material, town_jobs: Array, cave_jobs: Array, woods: Dictionary) -> void:
	var at: int = Time.get_ticks_usec()
	var meshes: Dictionary = {}
	for job: Array in jobs:
		if _cancelled():
			return
		var mesh: Mesh = ModelMeshes.leveled(NatureMeshes.from_scene(job[1], job[2], lod_scenes))
		if mesh != null:
			meshes[job[0]] = mesh
	var all: Dictionary = have.merged(meshes)
	var crowns: Dictionary = {}
	for piece: String in NatureKit.HEDGE_CROWNS:
		if _cancelled():
			return
		var source: String = ModelSet.crown_source(piece)
		if not crowns_have.has(piece) and all.get(source) != null:
			var leaves: Mesh = ModelMeshes.leveled(NatureMeshes.crown_of_model(all[source], piece))
			if leaves != null:
				crowns[piece] = leaves
	var every_crown: Dictionary = crowns_have.merged(crowns)
	var masses: Dictionary = {}
	for name: String in clumps:
		if _cancelled():
			return
		var leaves_of: Dictionary = {}
		for part: Array in NatureKit.HEDGE_MASSES[name]:
			var piece: String = part[0]
			leaves_of[piece] = every_crown.get(piece) if piece in NatureKit.HEDGE_CROWNS else all.get(piece)
		var mass: Mesh = ModelMeshes.leveled(NatureMeshes.prepared_clump(name, leaves_of, woods))
		if mass != null:
			masses[name] = mass
	var generated: Dictionary = {}
	for each: String in stems:
		if _cancelled():
			return
		var kind: String = each.get_slice("|", 0)
		var key: String = each.substr(kind.length() + 1)
		generated[key] = GrowthStems.make(kind, key, bark)
	var town: Dictionary = {}
	for job: Array in town_jobs:
		if _cancelled():
			return
		var mesh: Mesh = ModelMeshes.leveled(TownKit.from_scene(job[1], job[0]))
		if mesh != null:
			town[job[0]] = mesh
	var cave: Dictionary = {}
	for job: Array in cave_jobs:
		if _cancelled():
			return
		var mesh: Mesh = ModelMeshes.leveled(CaveKit.from_scene(job[1], job[2]))
		if mesh != null:
			cave[job[0]] = mesh
	_mutex.lock()
	_result = {"meshes": meshes, "crowns": crowns, "clumps": masses, "stems": generated, "town": town, "cave": cave}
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
	for part: String in ["meshes", "crowns", "clumps", "stems", "town", "cave"]:
		made += (result[part] as Dictionary).size()
	adopted = NatureMeshes.adopt(result["meshes"], result["crowns"], result["clumps"])
	for key: String in result["stems"]:
		if not MaterialLibrary.shapes().has_built(key):
			adopted += 1
		GrowthStems.adopt(key, result["stems"][key])
	adopted += TownKit.adopt(result["town"])
	adopted += CaveKit.adopt(result["cave"])
	main_usec += Time.get_ticks_usec() - at
	_done_msec = Time.get_ticks_msec()

func drain() -> void:
	_generation += 1
	_started = false
	_work.clear()
	_read.clear()
	_to_read.clear()
	_reading_on = false
	_reading.clear()
	if _task < 0:
		return
	_mutex.lock()
	_cancel = true
	_mutex.unlock()
	while not WorkerThreadPool.is_task_completed(_task):
		RenderingServer.force_sync()
		OS.delay_usec(500)
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_result.clear()
	_cancel = false

func counters() -> Dictionary:
	return {"made": made, "adopted": adopted, "worker_ms": worker_usec / 1000, "main_ms": main_usec / 1000, "done": done,
		"start_ms": _started_msec, "wall_ms": _done_msec - _started_msec if _done_msec > 0 else -1}
