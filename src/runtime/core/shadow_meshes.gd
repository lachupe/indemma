class_name ShadowMeshes
extends RefCounted

const POLICY: StringName = &"shadow_policy"

var _lock := Mutex.new()
var _mobile: bool = false
var _omit: bool = false
var _tracked: Array[WeakRef] = []
var _next: int = 0

func configure(method: String, shadows: bool) -> void:
	_lock.lock()
	_mobile = method == "mobile"
	_omit = _mobile and not shadows
	if not _mobile:
		_tracked.clear()
	_lock.unlock()

func set_enabled(shadows: bool) -> void:
	_lock.lock()
	_omit = _mobile and not shadows
	_lock.unlock()

func prepare(resource: Resource) -> void:
	if not _mobile or (resource.has_meta(POLICY) and resource.get_meta(POLICY) == self):
		return
	if resource is ArrayMesh:
		_prepare_mesh(resource as ArrayMesh)
	elif resource is PackedScene:
		resource.set_meta(POLICY, self)
		var state: SceneState = (resource as PackedScene).get_state()
		for node: int in state.get_node_count():
			var nested: PackedScene = state.get_node_instance(node)
			if nested != null:
				prepare(nested)
			for index: int in state.get_node_property_count(node):
				var value: Variant = state.get_node_property_value(node, index)
				if value is ArrayMesh:
					var property_mesh: ArrayMesh = value
					_prepare_mesh(property_mesh)

func _prepare_mesh(mesh: ArrayMesh) -> void:
	_lock.lock()
	if mesh.shadow_mesh != null:
		if _omit:
			mesh.shadow_mesh = null
		else:
			_track(mesh)
	_lock.unlock()

static func carry(source: ArrayMesh, result: ArrayMesh) -> void:
	if source.has_meta(POLICY):
		var policy: ShadowMeshes = source.get_meta(POLICY)
		policy.copy_to(source, result)
	else:
		result.shadow_mesh = source.shadow_mesh

func copy_to(source: ArrayMesh, result: ArrayMesh) -> void:
	_lock.lock()
	if not _omit and source.shadow_mesh != null:
		result.shadow_mesh = source.shadow_mesh
		if _mobile:
			_track(result)
	_lock.unlock()

func _track(mesh: ArrayMesh) -> void:
	mesh.set_meta(POLICY, self)
	for _probe: int in mini(2, _tracked.size()):
		_next = (_next + 1) % _tracked.size()
		if _tracked[_next].get_ref() == null:
			_tracked[_next] = weakref(mesh)
			return
	_tracked.append(weakref(mesh))

func poll() -> void:
	if not _omit or _tracked.is_empty():
		return
	var allowance: int = FrameBudget.left_now(&"shadow.release")
	if allowance <= 0:
		return
	var started: int = Time.get_ticks_usec()
	var until: int = started + mini(allowance, 250)
	_lock.lock()
	while not _tracked.is_empty():
		var entry: WeakRef = _tracked.pop_back()
		var mesh: ArrayMesh = entry.get_ref()
		if mesh != null and mesh.shadow_mesh != null:
			mesh.shadow_mesh = null
		if Time.get_ticks_usec() >= until:
			break
	_lock.unlock()
	FrameBudget.charge(&"shadow.release", Time.get_ticks_usec() - started)
