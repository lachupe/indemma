class_name ModelMeshes
extends RefCounted

class Memo:
	extends RefCounted

	var made: Dictionary[String, Mesh] = {}
	var makers: Dictionary[String, Callable] = {}
	var waits_on: Dictionary[String, PackedStringArray] = {}
	var keys_of: Dictionary[String, PackedStringArray] = {}
	var replaced: Dictionary[Mesh, Mesh] = {}
	var made_under: Dictionary[String, String] = {}

static var _m: Memo = Memo.new()


static func of(key: String, make: Callable) -> Mesh:
	var found: Mesh = found(key)
	if found != null:
		return found
	if not Threads.main():
		return leveled(make.call())
	KitLoad.open_scope()
	var made: Mesh = make.call()
	var paths: PackedStringArray = KitLoad.close_scope()
	if made == null and not paths.is_empty():
		made = KitLoad.stand_in_mesh(paths[0])
	if made == null:
		return null
	if paths.is_empty():
		made = leveled(made)
	_m.made[key] = made
	if not paths.is_empty():
		mark(made, paths)
		_wait(key, make, paths)
	return made

static func keep(cache: Dictionary, key: Variant, make: Callable, replaced: Callable = Callable()) -> Variant:
	if cache.has(key):
		KitLoad.note_stand_ins(_paths_in(cache[key]))
		return cache[key]
	KitLoad.open_scope()
	var made: Variant = make.call()
	var paths: PackedStringArray = KitLoad.close_scope()
	if paths.is_empty() and made is Mesh:
		made = leveled(made)
	elif paths.is_empty() and made is Array:
		var list: Array = made
		for at: int in range(list.size()):
			if list[at] is Mesh:
				list[at] = leveled(list[at])
	cache[key] = made
	if made is Mesh:
		mark(made, paths)
	elif made is Array:
		for each: Variant in made:
			if each is Mesh:
				mark(each, paths)
	for path: String in paths:
		KitLoad.late(path, func(real: Resource) -> void:
			if cache.has(key) and is_same(cache[key], made):
				cache.erase(key)
				if real != null and replaced.is_valid():
					replaced.call(key))
	return made

static func leveled(mesh: Mesh) -> Mesh:
	if mesh == null or is_stand_in(mesh) or not GpuReadback.at_hand(mesh):
		return mesh
	return FarLevels.with_levels(mesh)

static func found(key: String) -> Mesh:
	if not _m.made.has(key):
		return null
	if _m.waits_on.has(key):
		KitLoad.note_stand_ins(_m.waits_on[key])
	return _m.made[key]

static func made(prefix: String) -> Dictionary[String, Mesh]:
	var found: Dictionary[String, Mesh] = {}
	for key: String in _m.made:
		if key.begins_with(prefix):
			found[key.trim_prefix(prefix)] = _m.made[key]
	return found

static func has(key: String) -> bool:
	return _m.made.has(key) and not _m.waits_on.has(key)

static func is_stand_in(mesh: Mesh) -> bool:
	return mesh != null and GpuReadback.marked(mesh, KitLoad.STAND_IN)

static func mark(mesh: Mesh, paths: PackedStringArray) -> void:
	if mesh == null or paths.is_empty():
		return
	var all: PackedStringArray = KitLoad.paths_of(mesh)
	for path: String in paths:
		if not path in all:
			all.append(path)
	mesh.set_meta(KitLoad.STAND_IN, all)

static func derived(source: Mesh, make: Callable) -> Mesh:
	var made: Mesh = make.call()
	if is_stand_in(source) and made != null and made != source:
		mark(made, KitLoad.paths_of(source))
	elif not is_stand_in(source):
		made = leveled(made)
	KitLoad.note_stand_ins(KitLoad.paths_of(source))
	return made

static func named_as(source: Mesh, made: ArrayMesh) -> ArrayMesh:
	made.resource_name = source.resource_name
	for key: StringName in source.get_meta_list():
		if not GpuReadback.own_meta(key) and key != FarLevels.MADE:
			made.set_meta(key, source.get_meta(key))
	return made

static func mirrored(source: Mesh) -> Mesh:
	if source == null:
		return null
	var flip := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)
	var made := ArrayMesh.new()
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		if arrays.is_empty():
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		arrays[Mesh.ARRAY_VERTEX] = flip * vertices
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			arrays[Mesh.ARRAY_NORMAL] = flip * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, tangents.size(), 4):
				tangents[i] = -tangents[i]
				tangents[i + 3] = -tangents[i + 3]
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var index: PackedInt32Array
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			index = arrays[Mesh.ARRAY_INDEX]
		else:
			index = PackedInt32Array(range(vertices.size()))
		arrays[Mesh.ARRAY_INDEX] = wound_again(index)
		var lods: Dictionary = {}
		var own: Dictionary = FarLevels.own_levels(source, surface)
		for edge: float in own:
			var level: PackedInt32Array = own[edge]
			lods[edge] = wound_again(level)
		GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		made.surface_set_material(made.get_surface_count() - 1, source.surface_get_material(surface))
	named_as(source, made)
	if source.has_meta(FarLevels.MADE):
		made.set_meta(FarLevels.MADE, source.get_meta(FarLevels.MADE))
	return made

static func wound_again(index: PackedInt32Array) -> PackedInt32Array:
	var turned: PackedInt32Array = index.duplicate()
	for i: int in range(0, index.size() - 2, 3):
		turned[i + 1] = index[i + 2]
		turned[i + 2] = index[i + 1]
	return turned

const LOCAL_RENEWAL: StringName = &"local_mesh_renewal"

static func under(node: Node, include_local: bool = true) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	if node == null:
		return paths
	for found: Node in node.find_children("*", "GeometryInstance3D", true, false):
		if not include_local and found.has_meta(LOCAL_RENEWAL):
			continue
		var mesh: Mesh = null
		if found is MeshInstance3D:
			mesh = (found as MeshInstance3D).mesh
		elif found is MultiMeshInstance3D and (found as MultiMeshInstance3D).multimesh != null:
			mesh = (found as MultiMeshInstance3D).multimesh.mesh
		for path: String in KitLoad.paths_of(mesh):
			if not path in paths:
				paths.append(path)
	return paths

static func _paths_in(value: Variant) -> PackedStringArray:
	if value is Mesh:
		return KitLoad.paths_of(value)
	var paths: PackedStringArray = PackedStringArray()
	if value is Array:
		for each: Variant in value:
			if each is Mesh:
				paths.append_array(KitLoad.paths_of(each))
	return paths

static func current(mesh: Mesh) -> Mesh:
	var at: Mesh = mesh
	while _m.replaced.has(at):
		at = _m.replaced[at]
	return at

static func adopt(key: String, mesh: Mesh) -> bool:
	if mesh == null or has(key):
		return false
	var old: Mesh = _m.made.get(key)
	_m.made[key] = leveled(mesh)
	_m.waits_on.erase(key)
	_m.makers.erase(key)
	if old != null:
		_m.replaced[old] = _m.made[key]
	return true

static func follow(prefix: String, word: String) -> void:
	var before: String = _m.made_under.get(prefix, "")
	if before == word:
		return
	if not before.is_empty():
		forget(prefix)
	_m.made_under[prefix] = word

static func forget(prefix: String) -> void:
	for key: String in _m.made.keys():
		if key.begins_with(prefix):
			_m.made.erase(key)
			_m.waits_on.erase(key)
			_m.makers.erase(key)

static func waiting() -> int:
	return _m.waits_on.size()

static func _wait(key: String, make: Callable, paths: PackedStringArray) -> void:
	_m.makers[key] = make
	_m.waits_on[key] = paths
	for path: String in paths:
		var fresh: bool = not _m.keys_of.has(path)
		if fresh:
			_m.keys_of[path] = PackedStringArray()
		if not key in _m.keys_of[path]:
			_m.keys_of[path].append(key)
		if fresh:
			KitLoad.late(path, Callable(ModelMeshes, &"_arrived").bind(path))

static func _arrived(real: Resource, path: String) -> void:
	var keys: PackedStringArray = _m.keys_of.get(path, PackedStringArray())
	_m.keys_of.erase(path)
	if real == null:
		return
	var old: Dictionary[String, Mesh] = {}
	var makers: Dictionary[String, Callable] = {}
	for key: String in keys:
		if _m.waits_on.has(key):
			old[key] = _m.made[key]
			makers[key] = _m.makers[key]
			_m.made.erase(key)
			_m.waits_on.erase(key)
			_m.makers.erase(key)
	for key: String in old:
		var made: Mesh = of(key, makers[key])
		if made != null and made != old[key]:
			_m.replaced[old[key]] = made
