class_name KitLoad
extends RefCounted

enum Mode { PLAY, OFFLINE }

class Reader:
	extends RefCounted

	func ask(resolved: String) -> bool:
		return ResourceLoader.load_threaded_request(resolved) == OK

	func status(resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.load_threaded_get_status(resolved)

	func take(resolved: String) -> Resource:
		return ResourceLoader.load_threaded_get(resolved)

const ENV: String = "INDEMMA_KIT_WARM"
const RECORD: String = "res://data/render/model_stand_ins.json"
const STAND_IN: StringName = &"kit_stand_in"
const SWAP_USEC: int = 2000
const HOLD_MSEC: int = 60000
const SWEEP_MSEC: int = 500
const SETTLE_USEC: int = 500

static var mode: Mode = Mode.OFFLINE
static var reader: Reader = Reader.new()

static var _flight: Dictionary[String, int] = {}
static var _held: Dictionary[String, Resource] = {}
static var _wanted_msec: Dictionary[String, int] = {}
static var _failed: Dictionary[String, bool] = {}
static var _late: Dictionary[String, Array] = {}
static var _late_since: Dictionary[String, int] = {}
static var _arrived: Array[String] = []
static var _fitted: Dictionary[String, PackedScene] = {}
static var _scopes: Array[Dictionary] = []
static var _record: Dictionary = {}
static var _swept_msec: int = 0
static var _hooked: bool = false
static var _counts: Dictionary[String, float] = {"real": 0.0, "stand_ins": 0.0, "read": 0.0, "asked": 0.0,
	"loaded": 0.0, "failed": 0.0, "swapped": 0.0, "late_ms": 0.0, "late_worst_ms": 0.0, "released": 0.0}

static func _static_init() -> void:
	mode = Mode.PLAY if threaded() else Mode.OFFLINE

static func threaded() -> bool:
	return OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")

static func playing() -> bool:
	return mode == Mode.PLAY and Threads.main()

static func ask(path: String) -> bool:
	if path.is_empty() or not playing():
		return false
	var resolved: String = ModelTextures.resolve(path)
	_wanted_msec[resolved] = Time.get_ticks_msec()
	if _held.has(resolved) or _flight.has(resolved) or _failed.has(resolved):
		return false
	if ResourceLoader.get_cached_ref(resolved) != null:
		return false
	if not ResourceLoader.exists(resolved) or not reader.ask(resolved):
		_failed[resolved] = true
		_counts["failed"] += 1
		return false
	_hook()
	_flight[resolved] = Time.get_ticks_msec()
	_counts["asked"] += 1
	return true

static func scene(path: String, label: StringName = &"kit.load") -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resolved: String = ModelTextures.resolve(path)
	if not playing():
		if Threads.main():
			_counts["read"] += 1
		return ResourceLoader.load(resolved) as PackedScene
	var found: Resource = _in_memory(resolved)
	if found is PackedScene:
		_wanted_msec[resolved] = Time.get_ticks_msec()
		_counts["real"] += 1
		return found as PackedScene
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
	return _failed.has(resolved) or _in_memory(resolved) != null or not ResourceLoader.exists(resolved)

static func is_stand_in(resource: Resource) -> bool:
	return resource != null and resource.has_meta(STAND_IN)

static func late(path: String, call: Callable) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not playing():
		call.call(scene(path))
		return
	var resolved: String = ModelTextures.resolve(path)
	var found: Resource = _in_memory(resolved)
	if found != null:
		call.call(found)
		return
	if _failed.has(resolved):
		call.call(null)
		return
	if not _late.has(resolved):
		_late[resolved] = []
		_late_since[resolved] = Time.get_ticks_msec()
	_late[resolved].append(call)
	ask(path)

static func instance(path: String, parent: Node, dress: Callable = Callable()) -> Node:
	var packed: PackedScene = scene(path)
	if packed == null:
		return null
	var made: Node = packed.instantiate()
	parent.add_child(made)
	if dress.is_valid():
		dress.call(made)
	if is_stand_in(packed):
		late(path, KitLoad._swap_in.bind(made, dress))
	return made

static func _swap_in(real: Resource, standing: Node, dress: Callable) -> void:
	if not is_instance_valid(standing) or not real is PackedScene:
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
	if not playing():
		target.set(property, ResourceLoader.load(ModelTextures.resolve(path)) if ResourceLoader.exists(path) else null)
		return
	var resolved: String = ModelTextures.resolve(path)
	var found: Resource = _in_memory(resolved)
	if found != null:
		target.set(property, found)
		return
	target.set(property, _placeholder())
	note_stand_in(path)
	late(path, func(real: Resource) -> void:
		if is_instance_valid(target):
			target.set(property, real))

static func poll() -> void:
	if mode != Mode.PLAY:
		return
	var now: int = Time.get_ticks_msec()
	for resolved: String in _flight.keys():
		match reader.status(resolved):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			ResourceLoader.THREAD_LOAD_LOADED:
				_arrive(resolved, reader.take(resolved), now)
			_:
				_arrive(resolved, null, now)
	if now - _swept_msec >= SWEEP_MSEC:
		_swept_msec = now
		_sweep(now)
	if _arrived.is_empty():
		return
	FrameBudget.begin(&"kit.swap")
	var until: int = Time.get_ticks_usec() + SWAP_USEC
	while not _arrived.is_empty():
		_deliver(_arrived.pop_front(), now)
		if Time.get_ticks_usec() >= until:
			break
	FrameBudget.end(&"kit.swap")

static func settle(deliver: bool = true) -> void:
	while not _flight.is_empty():
		poll()
		if not _flight.is_empty():
			RenderingServer.force_sync()
			OS.delay_usec(SETTLE_USEC)
	if deliver:
		while not _arrived.is_empty():
			_deliver(_arrived.pop_front(), Time.get_ticks_msec())
		return
	_arrived.clear()
	_late.clear()
	_late_since.clear()
	_held.clear()
	_fitted.clear()

static func release(path: String) -> void:
	_held.erase(ModelTextures.resolve(path))

static func pending() -> int:
	var count: int = 0
	for resolved: String in _late:
		count += (_late[resolved] as Array).size()
	return count

static func in_flight() -> int:
	return _flight.size()

static func counts() -> Dictionary[String, float]:
	var found: Dictionary[String, float] = _counts.duplicate()
	found["pending"] = pending()
	found["in_flight"] = _flight.size()
	found["held"] = _held.size()
	return found

static func open_scope() -> void:
	if Threads.main():
		_scopes.append({})

static func close_scope() -> PackedStringArray:
	if not Threads.main() or _scopes.is_empty():
		return PackedStringArray()
	var closed: Dictionary = _scopes.pop_back()
	if not _scopes.is_empty():
		_scopes.back().merge(closed)
	return PackedStringArray(closed.keys())

static func note_stand_in(path: String) -> void:
	if Threads.main() and not _scopes.is_empty():
		_scopes.back()[path] = true

static func note_stand_ins(paths: PackedStringArray) -> void:
	for path: String in paths:
		note_stand_in(path)

static func stand_in(path: String) -> PackedScene:
	var resolved: String = ModelTextures.resolve(path)
	if _fitted.has(resolved):
		return _fitted[resolved]
	var row: Array = _row_of(path)
	var mesh: Mesh = fitted_mesh(str(row[0]), _vector(row[1]), _vector(row[2]))
	var root := Node3D.new()
	root.name = path.get_file().get_basename().validate_node_name()
	var drawn := MeshInstance3D.new()
	drawn.name = "StandIn"
	drawn.mesh = mesh
	root.add_child(drawn)
	drawn.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	packed.set_meta(STAND_IN, path)
	_fitted[resolved] = packed
	_counts["stand_ins"] += 1
	return packed

static func stand_in_mesh(path: String) -> Mesh:
	var row: Array = _row_of(path)
	return fitted_mesh(str(row[0]), _vector(row[1]), _vector(row[2]))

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
	if _record.is_empty():
		var read: Variant = JsonFile.read(RECORD)
		_record = (read as Dictionary).get("models", {}) if read is Dictionary else {}
	var row: Variant = _record.get(path, null)
	if row is Array and (row as Array).size() >= 3:
		return row
	return ["block", [-0.5, 0.0, -0.5], [1.0, 1.0, 1.0]]

static func _placeholder() -> Texture2D:
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(StandIns.TINT["block"])
	var made := ImageTexture.create_from_image(image)
	made.set_meta(STAND_IN, "texture")
	return made

static func _in_memory(resolved: String) -> Resource:
	if _held.has(resolved):
		return _held[resolved]
	if _flight.has(resolved):
		return null
	return ResourceLoader.get_cached_ref(resolved)

static func _arrive(resolved: String, got: Resource, now: int) -> void:
	_flight.erase(resolved)
	if got == null:
		_failed[resolved] = true
		_counts["failed"] += 1
		if _late.has(resolved):
			push_warning("KitLoad: %s could not be read; its stand-in stays" % resolved)
			_arrived.append(resolved)
		return
	_held[resolved] = got
	_wanted_msec[resolved] = now
	_counts["loaded"] += 1
	if _late.has(resolved):
		_arrived.append(resolved)

static func _deliver(resolved: String, now: int) -> void:
	var calls: Array = _late.get(resolved, [])
	var got: Resource = _held.get(resolved)
	_late.erase(resolved)
	_fitted.erase(resolved)
	if _late_since.has(resolved):
		var waited: float = float(now - _late_since[resolved])
		_late_since.erase(resolved)
		_counts["late_ms"] += waited
		_counts["late_worst_ms"] = maxf(_counts["late_worst_ms"], waited)
	for call: Callable in calls:
		if call.is_valid():
			call.call(got)
			_counts["swapped"] += 1

static func _sweep(now: int) -> void:
	for resolved: String in _held.keys():
		if _late.has(resolved) or resolved in _arrived:
			continue
		if now - int(_wanted_msec.get(resolved, 0)) > HOLD_MSEC:
			_held.erase(resolved)
			_counts["released"] += 1

static func _hook() -> void:
	if _hooked:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	tree.process_frame.connect(Callable(KitLoad, &"poll"))
