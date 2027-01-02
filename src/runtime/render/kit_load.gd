class_name KitLoad
extends RefCounted

enum Mode { PLAY, OFFLINE }

class Reader:
	extends RefCounted

	var _lock := Mutex.new()
	var _urgent: Array[String] = []
	var _later: Array[String] = []
	var _known: Dictionary[String, bool] = {}
	var _done: Dictionary[String, Resource] = {}
	var _failed: Dictionary[String, bool] = {}
	var _reading: String = ""
	var _abandoned: bool = false
	var _closed: bool = false
	var _running: bool = false
	var _thread: Thread

	func ask(resolved: String) -> bool:
		_lock.lock()
		var at: int = _later.find(resolved)
		if at >= 0:
			_later.remove_at(at)
			_known.erase(resolved)
		var taken: bool = _queue(resolved, _urgent)
		_lock.unlock()
		return taken and _run()

	func ask_after(resolved: String) -> bool:
		_lock.lock()
		var taken: bool = not _closed
		if not _known.has(resolved):
			taken = _queue(resolved, _later)
		_lock.unlock()
		return taken and _run()

	func hurry(resolved: String) -> void:
		_lock.lock()
		var at: int = _later.find(resolved)
		if at >= 0:
			_later.remove_at(at)
			_urgent.append(resolved)
		_lock.unlock()

	func status(resolved: String) -> ResourceLoader.ThreadLoadStatus:
		_lock.lock()
		var answer: ResourceLoader.ThreadLoadStatus = ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		if _done.has(resolved):
			answer = ResourceLoader.THREAD_LOAD_LOADED
		elif _failed.has(resolved):
			answer = ResourceLoader.THREAD_LOAD_FAILED
		elif _known.has(resolved):
			answer = ResourceLoader.THREAD_LOAD_IN_PROGRESS
		_lock.unlock()
		return answer

	func take(resolved: String) -> Resource:
		_lock.lock()
		var got: Resource = _done.get(resolved)
		_done.erase(resolved)
		_failed.erase(resolved)
		_lock.unlock()
		return got

	func forget(keeping: Dictionary[String, bool] = {}) -> PackedStringArray:
		_lock.lock()
		var dropped := PackedStringArray()
		for queue: Array[String] in [_urgent, _later]:
			for resolved: String in queue.duplicate():
				if not keeping.has(resolved):
					queue.erase(resolved)
					_known.erase(resolved)
					dropped.append(resolved)
		if not _reading.is_empty() and not keeping.has(_reading):
			_abandoned = true
			_known.erase(_reading)
			dropped.append(_reading)
		for finished: Dictionary in [_done, _failed]:
			for resolved: String in finished.keys():
				if not keeping.has(resolved):
					finished.erase(resolved)
					dropped.append(resolved)
		_lock.unlock()
		return dropped

	func stop() -> bool:
		_lock.lock()
		_closed = true
		_lock.unlock()
		forget()
		_lock.lock()
		_done.clear()
		_failed.clear()
		_lock.unlock()
		return join()

	func open() -> void:
		_lock.lock()
		_closed = false
		_lock.unlock()

	func closed() -> bool:
		_lock.lock()
		var answer: bool = _closed
		_lock.unlock()
		return answer

	func idle() -> bool:
		_lock.lock()
		var running: bool = _running
		_lock.unlock()
		return not running

	func join() -> bool:
		if not idle():
			return false
		if _thread != null:
			_thread.wait_to_finish()
			_thread = null
		return true

	func _queue(resolved: String, into: Array[String]) -> bool:
		if _closed:
			return false
		_failed.erase(resolved)
		if resolved == _reading:
			_abandoned = false
			_known[resolved] = true
		elif not _done.has(resolved) and not _known.has(resolved):
			into.append(resolved)
			_known[resolved] = true
		return true

	func _run() -> bool:
		_lock.lock()
		var running: bool = _running
		_running = true
		_lock.unlock()
		if running:
			return true
		if _thread != null:
			_thread.wait_to_finish()
		_thread = Workers.thread(_read_all)
		if _thread.is_started():
			return true
		_thread = null
		_lock.lock()
		_running = false
		_lock.unlock()
		return false

	func _read_all() -> void:
		while true:
			_lock.lock()
			var from: Array[String] = _urgent if not _urgent.is_empty() else _later
			if from.is_empty():
				_running = false
				_lock.unlock()
				return
			var resolved: String = from.pop_front()
			_reading = resolved
			_abandoned = false
			_lock.unlock()
			var got: Resource = ResourceLoader.load(resolved)
			_lock.lock()
			_reading = ""
			if not _abandoned:
				_known.erase(resolved)
				if got != null:
					_done[resolved] = got
				else:
					_failed[resolved] = true
			_abandoned = false
			_lock.unlock()

const ENV: String = "INDEMMA_KIT_WARM"
const RECORD: String = "res://data/render/model_stand_ins.json"
const STAND_IN: StringName = &"kit_stand_in"
const SWAP: StringName = &"kit.swap"
const HOLD_MSEC: int = 60000
const SWEEP_MSEC: int = 500
const WATCH_SLICE: int = 256

const History := preload("res://src/runtime/render/model_history.gd")

class State:
	extends RefCounted

	var history := History.new()
	var shadow_meshes := ShadowMeshes.new()
	var flight: Dictionary[String, int] = {}
	var held: Dictionary[String, Resource] = {}
	var wanted_msec: Dictionary[String, int] = {}
	var failed: Dictionary[String, bool] = {}
	var kept: Dictionary[String, bool] = {}
	var kept_done: int = 0
	var releasable: Dictionary[String, bool] = {}
	var urgent: Dictionary[String, bool] = {}
	var ready: bool = false
	var read_late: Dictionary[String, bool] = {}
	var watched: PackedStringArray = []
	var in_at_ready: Dictionary[String, bool] = {}
	var next_watch: int = 0
	var watched_msec: int = 0
	var told_late: Callable = Callable()
	var refused: bool = false
	var retried: Dictionary[String, bool] = {}
	var rowless: Dictionary[String, bool] = {}
	var missing: Dictionary[String, bool] = {}
	var late: Dictionary[String, Array] = {}
	var late_since: Dictionary[String, int] = {}
	var arrived: Array[String] = []
	var next_call: int = 0
	var delivering: Resource
	var next_read: int = 0
	var fitted: Dictionary[String, PackedScene] = {}
	var scopes: Array[Dictionary] = []
	var record: Dictionary = {}
	var stood_in: Dictionary[String, int] = {}
	var swept_msec: int = 0
	var hooked: bool = false
	var misses: int = 0
	var counts: Dictionary[String, float] = {"real": 0.0, "stand_ins": 0.0, "read": 0.0, "asked": 0.0,
		"loaded": 0.0, "failed": 0.0, "retried": 0.0, "swapped": 0.0, "late_ms": 0.0, "late_worst_ms": 0.0, "released": 0.0, "after_ready": 0.0,
		"swept": 0.0, "watched": 0.0}

static var _s: State = State.new()

static var mode: Mode = Mode.OFFLINE
static var reader: Reader = Reader.new()

static func shadow_meshes() -> ShadowMeshes:
	return _s.shadow_meshes

static func history() -> History:
	return _s.history

static func _static_init() -> void:
	mode = Mode.PLAY if threaded() else Mode.OFFLINE

static func threaded() -> bool:
	return OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")

static func playing() -> bool:
	return mode == Mode.PLAY and Threads.main()

static func ask(path: String, preview: bool = false) -> bool:
	if path.is_empty() or not playing():
		return false
	var resolved: String = ModelTextures.resolve(path, preview)
	_s.wanted_msec[resolved] = Time.get_ticks_msec()
	if _s.flight.has(resolved):
		_hurry(resolved)
		return false
	if _s.held.has(resolved) or _s.failed.has(resolved) or _s.arrived.has(resolved):
		return false
	if ResourceLoader.get_cached_ref(resolved) != null:
		return false
	if not ResourceLoader.exists(resolved) or not reader.ask(resolved):
		_refuse(resolved)
		return false
	_hook()
	read_after_ready(resolved)
	_s.flight[resolved] = Time.get_ticks_msec()
	_s.urgent[resolved] = true
	_s.counts["asked"] += 1
	return true

static func hurry(path: String) -> void:
	if path.is_empty() or not playing():
		return
	var resolved: String = ModelTextures.resolve(path)
	if _s.flight.has(resolved):
		_hurry(resolved)

static func _hurry(resolved: String) -> void:
	if not _s.urgent.has(resolved):
		_s.urgent[resolved] = true
		reader.hurry(resolved)

static func keep(path: String, preview: bool = false) -> bool:
	if path.is_empty() or not playing():
		return false
	var resolved: String = ModelTextures.resolve(path, preview)
	if not _s.kept.has(resolved):
		_s.kept[resolved] = false
		if _s.held.has(resolved) or _s.failed.has(resolved):
			_finish_kept(resolved)
	_s.releasable.erase(resolved)
	_s.wanted_msec[resolved] = Time.get_ticks_msec()
	if _s.held.has(resolved) or _s.flight.has(resolved):
		return true
	var cached: Resource = ResourceLoader.get_cached_ref(resolved)
	if cached != null:
		_hold(resolved, cached)
		return true
	if _s.failed.has(resolved):
		return false
	if not ResourceLoader.exists(resolved) or not reader.ask_after(resolved):
		_refuse(resolved)
		return false
	_hook()
	_s.flight[resolved] = Time.get_ticks_msec()
	_s.counts["asked"] += 1
	return true

static func kept_ready(resolved: String) -> Resource:
	if not playing() or not _s.kept.has(resolved) or _s.arrived.has(resolved):
		return null
	return _s.held.get(resolved)

static func kept_in() -> Vector2i:
	return Vector2i(_s.kept_done, _s.kept.size())

static func _finish_kept(resolved: String) -> void:
	if _s.kept.has(resolved) and not _s.kept[resolved]:
		_s.kept[resolved] = true
		_s.kept_done += 1

static func _refuse(resolved: String) -> void:
	_s.failed[resolved] = true
	_finish_kept(resolved)
	_s.counts["failed"] += 1
	if reader.closed() and not _s.refused:
		_s.refused = true
		push_error("KitLoad: %s asked for while the model reader is closed: KitLoad.open() starts a session's reading" % resolved)

static func open() -> void:
	if playing():
		_s.shadow_meshes.configure(RenderPath.method(), GraphicsSettings.live_shadows())
	reader.open()
	for resolved: String in _s.failed:
		if _s.kept.has(resolved) and not _s.held.has(resolved):
			_s.kept[resolved] = false
			_s.kept_done -= 1
	_s.failed.clear()
	_s.retried.clear()
	_s.refused = false

static func models_ready(watched: PackedStringArray = PackedStringArray(), told: Callable = Callable()) -> void:
	_s.ready = true
	_s.watched = watched
	_s.told_late = told
	_s.next_watch = 0
	_s.watched_msec = Time.get_ticks_msec()
	_s.in_at_ready.clear()
	for path: String in watched:
		if ResourceLoader.has_cached(path):
			_s.in_at_ready[path] = true

static func models_awaited() -> bool:
	return mode == Mode.PLAY and not _s.ready

static func read_after_ready(resolved: String) -> void:
	if not _s.ready or _s.read_late.has(resolved):
		return
	_s.read_late[resolved] = true
	_s.counts["after_ready"] += 1
	push_warning("KitLoad: %s is read after the Loading step ended: the models list misses it (ADR 0404)" % resolved)
	if _s.told_late.is_valid():
		_s.told_late.call(resolved)

static func watch_reads(most: int = WATCH_SLICE) -> void:
	if not _s.ready or _s.watched.is_empty():
		return
	var looked: int = mini(most, _s.watched.size())
	_s.counts["watched"] += looked
	for _i: int in range(looked):
		_s.next_watch %= _s.watched.size()
		var path: String = _s.watched[_s.next_watch]
		_s.next_watch += 1
		if not _s.in_at_ready.has(path) and ResourceLoader.has_cached(path):
			_s.in_at_ready[path] = true
			read_after_ready(path)

static func _watch(now: int) -> void:
	var due: int = mini(WATCH_SLICE, ceili(float(now - _s.watched_msec) * WATCH_SLICE / SWEEP_MSEC))
	_s.watched_msec = now
	watch_reads(due)

static func _load_here(resolved: String) -> Resource:
	if Threads.main() or WorkerThreadPool.get_caller_group_id() != -1:
		return ResourceLoader.load(resolved)
	var kept: Resource = ResourceLoader.get_cached_ref(resolved)
	if kept != null:
		return kept
	var helper: Thread = Workers.thread(ResourceLoader.load.bind(resolved))
	if not helper.is_started():
		return ResourceLoader.load(resolved)
	return helper.wait_to_finish() as Resource

static func loaded(path: String, preview: bool = false) -> Resource:
	if not playing():
		if not ResourceLoader.exists(path):
			return null
		if Threads.main():
			_s.counts["read"] += 1
		return _load_here(ModelTextures.resolve(path, preview))
	var resolved: String = ModelTextures.resolve(path, preview)
	var found: Resource = _in_memory(resolved)
	if found == null:
		ask(path, preview)
	return found

static func failed(path: String, preview: bool = false) -> bool:
	return _s.failed.has(ModelTextures.resolve(path, preview)) or not ResourceLoader.exists(path)

static func scene(path: String, label: StringName = &"kit.load") -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resolved: String = ModelTextures.resolve(path)
	if not playing():
		if Threads.main():
			_s.counts["read"] += 1
		return _load_here(resolved) as PackedScene
	_s.history.used(path)
	var found: Resource = _in_memory(resolved)
	if found is PackedScene:
		_s.wanted_msec[resolved] = Time.get_ticks_msec()
		_s.counts["real"] += 1
		return found as PackedScene
	_s.misses += 1
	FrameBudget.begin(label, path)
	ask(path)
	note_stand_in(path)
	var standing: PackedScene = stand_in(path)
	FrameBudget.end(label)
	return standing

static func has(path: String) -> bool:
	if not playing():
		return true
	var resolved: String = ModelTextures.resolve(path)
	return _s.failed.has(resolved) or _in_memory(resolved) != null or not ResourceLoader.exists(resolved)

static func requested(path: String) -> bool:
	var resolved: String = ModelTextures.resolve(path)
	if _s.held.has(resolved):
		_s.wanted_msec[resolved] = Time.get_ticks_msec()
		return true
	return _s.flight.has(resolved) or has(path)

static func is_stand_in(resource: Resource) -> bool:
	return resource != null and resource.has_meta(STAND_IN)

static func late(path: String, call: Callable) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var resolved: String = ModelTextures.resolve(path)
	if not playing():
		if Threads.main():
			_s.counts["read"] += 1
		call.call(_load_here(resolved))
		return
	var found: Resource = _in_memory(resolved)
	if found != null and not _s.arrived.has(resolved):
		call.call(found)
		return
	ask(path)
	if _s.failed.has(resolved):
		call.call(null)
		return
	if not _s.late.has(resolved):
		_s.late[resolved] = []
		_s.late_since[resolved] = Time.get_ticks_msec()
	_s.late[resolved].append(call)

static func late_for(holder: Object, path: String, call: Callable) -> void:
	late(path, KitLoad._to_holder.bind(holder.get_instance_id(), call))

static func _to_holder(real: Resource, id: int, call: Callable) -> void:
	var holder: Object = instance_from_id(id)
	if holder != null and call.is_valid():
		call.call(holder, real)

static func instance(path: String, parent: Node, dress: Callable = Callable()) -> Node:
	var packed: PackedScene = scene(path)
	if packed == null:
		return null
	var made: Node = packed.instantiate()
	parent.add_child(made)
	if dress.is_valid():
		dress.call(made)
	if is_stand_in(packed):
		late_for(made, path, KitLoad._swap_in.bind(dress))
	return made

static func _swap_in(standing: Node, real: Resource, dress: Callable) -> void:
	if not real is PackedScene:
		return
	var parent: Node = standing.get_parent()
	if parent == null:
		return
	var made: Node = (real as PackedScene).instantiate()
	var at: int = standing.get_index()
	var named: StringName = standing.name
	if made is Node3D and standing is Node3D:
		(made as Node3D).transform = (standing as Node3D).transform
		(made as Node3D).visible = (standing as Node3D).visible
	parent.remove_child(standing)
	standing.queue_free()
	made.name = named
	parent.add_child(made)
	parent.move_child(made, at)
	if dress.is_valid():
		dress.call(made)

static func into(target: Object, property: StringName, path: String) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		target.set(property, null)
		return
	if not playing():
		target.set(property, _load_here(ModelTextures.resolve(path)))
		return
	var resolved: String = ModelTextures.resolve(path)
	var found: Resource = _in_memory(resolved)
	if found != null:
		target.set(property, found)
		return
	target.set(property, _placeholder())
	note_stand_in(path)
	late_for(target, path, func(held: Object, real: Resource) -> void: held.set(property, real))

static func _auto_poll() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null or not budget.play_turn.is_valid():
		poll()

static func poll() -> void:
	if mode != Mode.PLAY:
		return
	_s.shadow_meshes.poll()
	if _s.ready and not _s.watched.is_empty():
		FrameBudget.begin(&"kit.poll")
		_watch(Time.get_ticks_msec())
		FrameBudget.end(&"kit.poll")
	if _s.flight.is_empty() and _s.arrived.is_empty() and _s.releasable.is_empty():
		return
	var budget: FrameBudget = FrameBudget.shared()
	var paced: bool = budget != null and budget.pacing.online
	if not paced:
		FrameBudget.begin(&"kit.poll")
		_read_completed(Time.get_ticks_msec(), -1)
		FrameBudget.end(&"kit.poll")
		if _s.arrived.is_empty():
			return
	var started: int = Time.get_ticks_usec()
	var left: int = budget.take(SWAP, 1 if not _s.arrived.is_empty() or not _s.flight.is_empty() else -1) if budget != null else FrameBudget.SLICE_CAP_USEC
	if left <= 0:
		return
	if paced:
		left = ceili(left * 0.5)
	var until: int = started + left
	FrameBudget.begin(SWAP)
	if paced:
		var scan_until: int = until if _s.arrived.is_empty() else started + ceili(left * 0.5)
		_read_completed(Time.get_ticks_msec(), scan_until)
	while not _s.arrived.is_empty() and Time.get_ticks_usec() < until:
		_deliver(until if paced else -1)
	FrameBudget.charge(SWAP, Time.get_ticks_usec() - started)
	FrameBudget.end(SWAP)

static func _read_completed(now: int, until: int) -> void:
	var paths: Array = _s.flight.keys()
	for offset: int in paths.size():
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
		_s.next_read %= paths.size()
		var resolved: String = paths[_s.next_read]
		_s.next_read += 1
		match reader.status(resolved):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			ResourceLoader.THREAD_LOAD_LOADED:
				_arrive(resolved, reader.take(resolved), now)
			_:
				_arrive(resolved, null, now)
	if now - _s.swept_msec >= SWEEP_MSEC and (until < 0 or Time.get_ticks_usec() < until):
		_s.swept_msec = now
		sweep(now)

static func settle(deliver: bool = true) -> void:
	if deliver:
		_read_completed(Time.get_ticks_msec(), -1)
		while not _s.arrived.is_empty():
			_deliver(-1)
		return
	reader.forget(_s.kept)
	for resolved: String in _s.flight.keys():
		if not _s.kept.has(resolved):
			_s.flight.erase(resolved)
			_s.urgent.erase(resolved)
	_s.arrived.clear()
	_s.delivering = null
	_s.next_read = 0
	_s.next_call = 0
	_s.late.clear()
	_s.late_since.clear()
	for resolved: String in _s.held.keys():
		if not _s.kept.has(resolved):
			_let_go(resolved)
	_s.fitted.clear()

static func close() -> bool:
	_s.shadow_meshes.configure("", false)
	var joined: bool = reader.stop()
	_s.flight.clear()
	_s.urgent.clear()
	_s.kept.clear()
	_s.kept_done = 0
	_s.ready = false
	_s.watched = PackedStringArray()
	_s.in_at_ready.clear()
	_s.told_late = Callable()
	for resolved: String in _s.held.keys():
		_let_go(resolved)
	_s.arrived.clear()
	_s.late.clear()
	_s.late_since.clear()
	_s.next_call = 0
	_s.delivering = null
	return joined

static func reading() -> bool:
	return not reader.idle()

static func release(path: String) -> void:
	var resolved: String = ModelTextures.resolve(path)
	if not _s.kept.has(resolved):
		_let_go(resolved)

static func pending() -> int:
	var count: int = 0
	for resolved: String in _s.late:
		count += (_s.late[resolved] as Array).size()
	return count - _s.next_call

static func in_flight() -> int:
	return _s.urgent.size()

static func play_stats() -> Dictionary:
	var oldest: int = 0
	var now: int = Time.get_ticks_msec()
	for since: int in _s.late_since.values():
		oldest = maxi(oldest, now - since)
	return {"model_hits": _s.counts["real"], "model_misses": _s.misses,
		"models_held": _s.held.size(), "model_wait_ms": oldest, "models_waiting": _s.late_since.size()}

static func counts() -> Dictionary[String, float]:
	var found: Dictionary[String, float] = _s.counts.duplicate()
	found["pending"] = pending()
	found["in_flight"] = _s.flight.size()
	found["held"] = _s.held.size()
	found["kept"] = _s.kept.size()
	return found

static func open_scope() -> void:
	if Threads.main():
		_s.scopes.append({})

static func close_scope() -> PackedStringArray:
	if not Threads.main() or _s.scopes.is_empty():
		return PackedStringArray()
	var closed: Dictionary = _s.scopes.pop_back()
	if not _s.scopes.is_empty():
		_s.scopes.back().merge(closed)
	return PackedStringArray(closed.keys())

static func note_stand_in(path: String) -> void:
	if Threads.main() and not _s.scopes.is_empty():
		_s.scopes.back()[path] = true

static func note_stand_ins(paths: PackedStringArray) -> void:
	for path: String in paths:
		note_stand_in(path)

static func stand_in(path: String) -> PackedScene:
	var resolved: String = ModelTextures.resolve(path)
	if _s.fitted.has(resolved):
		return _s.fitted[resolved]
	var mesh: Mesh = _row_mesh(path)
	var root := Node3D.new()
	root.name = path.get_file().get_basename().validate_node_name()
	mesh.set_meta(STAND_IN, path)
	var drawn := MeshInstance3D.new()
	drawn.name = "StandIn"
	drawn.mesh = mesh
	root.add_child(drawn)
	drawn.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	packed.set_meta(STAND_IN, path)
	_s.fitted[resolved] = packed
	_s.counts["stand_ins"] += 1
	_s.stood_in[resolved] = int(_s.stood_in.get(resolved, 0)) + 1
	return packed

static func stood_in(most: int) -> Array:
	var paths: Array = _s.stood_in.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return _s.stood_in[a] > _s.stood_in[b])
	return paths.slice(0, most).map(func(path: String) -> String: return "%s:%d" % [path.trim_prefix("res://"), _s.stood_in[path]])

static func stand_in_mesh(path: String) -> Mesh:
	var mesh: Mesh = _row_mesh(path)
	mesh.set_meta(STAND_IN, path)
	return mesh

static func stand_in_box(path: String) -> AABB:
	var row: Array = _row_of(path)
	return AABB(_vector(row[1]), _vector(row[2])) if not row.is_empty() else AABB()

static func _row_mesh(path: String) -> Mesh:
	var row: Array = _row_of(path)
	if row.is_empty():
		if not _s.rowless.has(path):
			_s.rowless[path] = true
			push_error("KitLoad: %s has no row in %s (tools/model_stand_ins.gd): nothing stands in while it loads" % [path, RECORD])
		return ArrayMesh.new()
	return fitted_mesh(str(row[0]), _vector(row[1]), _vector(row[2]))

static func missing(piece: String) -> void:
	if not _s.missing.has(piece):
		_s.missing[piece] = true
		push_error("KitLoad: the model %s is not installed (tools/store.sh pull): a plain shape stands in its place" % piece)

static func paths_of(resource: Resource) -> PackedStringArray:
	if resource == null or not resource.has_meta(STAND_IN):
		return PackedStringArray()
	var value: Variant = resource.get_meta(STAND_IN)
	if value is PackedStringArray:
		return value
	var path: String = str(value)
	return PackedStringArray([path]) if path.begins_with("res://") else PackedStringArray()

static func when_in(paths: PackedStringArray, call: Callable, failed: Callable = Callable()) -> void:
	var waited: PackedStringArray = PackedStringArray()
	for path: String in paths:
		if not path in waited and ResourceLoader.exists(path):
			waited.append(path)
	if waited.is_empty():
		if failed.is_valid():
			failed.call()
		return
	var left: Array[int] = [waited.size(), 0]
	for path: String in waited:
		late(path, func(got: Resource) -> void:
			left[0] -= 1
			left[1] += int(got != null)
			if left[0] != 0:
				return
			if left[1] > 0 and call.is_valid():
				call.call()
			elif left[1] == 0 and failed.is_valid():
				failed.call())

static func fitted_mesh(shape: String, low: Vector3, size: Vector3) -> Mesh:
	var source: Mesh = StandIns.shape_mesh(shape)
	if source == null:
		source = StandIns.shape_mesh("block")
	var bounds: AABB = source.get_aabb()
	var arrays: Array = GpuReadback.arrays(source, 0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var stretch := Vector3(_ratio(size.x, bounds.size.x), _ratio(size.y, bounds.size.y), _ratio(size.z, bounds.size.z))
	for i: int in range(vertices.size()):
		vertices[i] = low + (vertices[i] - bounds.position) * stretch
	var bend := Vector3(1.0 / maxf(stretch.x, 0.0001), 1.0 / maxf(stretch.y, 0.0001), 1.0 / maxf(stretch.z, 0.0001))
	for i: int in range(normals.size()):
		normals[i] = (normals[i] * bend).normalized()
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	colours.fill(StandIns.TINT.get(StandIns.SHAPES.get(shape, "block"), Color.GRAY))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TANGENT] = null
	if arrays[Mesh.ARRAY_INDEX] == null:
		var order := PackedInt32Array()
		order.resize(vertices.size())
		for i: int in range(vertices.size()):
			order[i] = i
		arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, StandInMesh.material())
	made.resource_name = "stand_in_" + shape
	made.set_meta(STAND_IN, shape)
	return made

static func _ratio(want: float, have: float) -> float:
	return want / have if have > 0.0001 else 0.0

static func _vector(value: Variant) -> Vector3:
	var list: Array = value
	return Vector3(float(list[0]), float(list[1]), float(list[2]))

static func _row_of(path: String) -> Array:
	if _s.record.is_empty():
		var read: Variant = JsonFile.read(RECORD)
		_s.record = (read as Dictionary).get("models", {}) if read is Dictionary else {}
	var row: Variant = _s.record.get(path, null)
	if row is Array and (row as Array).size() >= 3:
		return row
	return []

static func _placeholder() -> Texture2D:
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(StandIns.TINT["block"])
	var made := ImageTexture.create_from_image(image)
	made.set_meta(STAND_IN, "texture")
	return made

static func _in_memory(resolved: String) -> Resource:
	if _s.held.has(resolved):
		return _s.held[resolved]
	if _s.flight.has(resolved):
		return null
	var cached: Resource = ResourceLoader.get_cached_ref(resolved)
	if cached != null:
		_s.shadow_meshes.prepare(cached)
	return cached

static func _hold(resolved: String, resource: Resource) -> void:
	_s.shadow_meshes.prepare(resource)
	_s.held[resolved] = resource
	_finish_kept(resolved)
	if not _s.kept.has(resolved):
		_s.releasable[resolved] = true

static func _let_go(resolved: String) -> void:
	_s.held.erase(resolved)
	_s.releasable.erase(resolved)

static func _arrive(resolved: String, got: Resource, now: int) -> void:
	_s.flight.erase(resolved)
	_s.urgent.erase(resolved)
	if got == null:
		if not _s.retried.has(resolved):
			_s.retried[resolved] = true
			if reader.ask(resolved):
				_s.flight[resolved] = now
				_s.urgent[resolved] = true
				_s.counts["retried"] += 1
				return
		_give_up(resolved)
		return
	_hold(resolved, got)
	_s.wanted_msec[resolved] = now
	_s.counts["loaded"] += 1
	if _s.late.has(resolved):
		_s.arrived.append(resolved)

static func _give_up(resolved: String) -> void:
	_s.failed[resolved] = true
	_finish_kept(resolved)
	_s.counts["failed"] += 1
	push_error("KitLoad: %s could not be read twice; its record's stand-in shape stays" % resolved)
	if _s.late.has(resolved):
		_s.arrived.append(resolved)

static func _deliver(until: int) -> void:
	var resolved: String = _s.arrived.front()
	var calls: Array = _s.late.get(resolved, [])
	if _s.next_call == 0:
		_s.delivering = _s.held.get(resolved)
	while _s.next_call < calls.size():
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
		var callback: Callable = calls[_s.next_call]
		_s.next_call += 1
		if callback.is_valid():
			callback.call(_s.delivering)
			_s.counts["swapped"] += 1
	_s.next_call = 0
	_s.delivering = null
	_s.arrived.pop_front()
	_s.late.erase(resolved)
	_s.fitted.erase(resolved)
	if _s.late_since.has(resolved):
		var waited: float = float(Time.get_ticks_msec() - _s.late_since[resolved])
		_s.late_since.erase(resolved)
		_s.counts["late_ms"] += waited
		_s.counts["late_worst_ms"] = maxf(_s.counts["late_worst_ms"], waited)

static func sweep(now: int) -> void:
	_s.counts["swept"] += _s.releasable.size()
	for resolved: String in _s.releasable.keys():
		if _s.late.has(resolved) or resolved in _s.arrived:
			continue
		if now - int(_s.wanted_msec.get(resolved, 0)) > HOLD_MSEC:
			_let_go(resolved)
			_s.wanted_msec.erase(resolved)
			_s.counts["released"] += 1

static func _hook() -> void:
	if _s.hooked:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_s.hooked = true
	tree.process_frame.connect(Callable(KitLoad, &"_auto_poll"))
