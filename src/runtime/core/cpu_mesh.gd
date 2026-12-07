class_name CpuMesh
extends Mesh

var _surfaces: Array[Array] = []
var _primitives: PackedInt32Array = []

static func holding(surfaces: Array[Array], primitives: PackedInt32Array) -> CpuMesh:
	var made := CpuMesh.new()
	made._surfaces = surfaces
	made._primitives = primitives
	return made

func _get_surface_count() -> int:
	return _surfaces.size()

func _surface_get_arrays(index: int) -> Array:
	return _surfaces[index]

func _surface_get_primitive_type(index: int) -> int:
	return _primitives[index]

func _surface_get_array_len(index: int) -> int:
	var arrays: Array = _surfaces[index]
	if not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return 0
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	return points.size()

func _surface_get_array_index_len(index: int) -> int:
	var arrays: Array = _surfaces[index]
	if not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return 0
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	return order.size()

func _surface_get_format(index: int) -> int:
	var flags: Dictionary[int, int] = {Mesh.ARRAY_VERTEX: Mesh.ARRAY_FORMAT_VERTEX, Mesh.ARRAY_NORMAL: Mesh.ARRAY_FORMAT_NORMAL,
		Mesh.ARRAY_TANGENT: Mesh.ARRAY_FORMAT_TANGENT, Mesh.ARRAY_COLOR: Mesh.ARRAY_FORMAT_COLOR,
		Mesh.ARRAY_TEX_UV: Mesh.ARRAY_FORMAT_TEX_UV, Mesh.ARRAY_TEX_UV2: Mesh.ARRAY_FORMAT_TEX_UV2,
		Mesh.ARRAY_BONES: Mesh.ARRAY_FORMAT_BONES, Mesh.ARRAY_WEIGHTS: Mesh.ARRAY_FORMAT_WEIGHTS,
		Mesh.ARRAY_INDEX: Mesh.ARRAY_FORMAT_INDEX}
	var format: int = 0
	var arrays: Array = _surfaces[index]
	for slot: int in flags:
		if slot < arrays.size() and arrays[slot] != null:
			format |= flags[slot]
	return format

func _surface_get_blend_shape_arrays(_index: int) -> Array[Array]:
	return []

func _surface_get_lods(_index: int) -> Dictionary:
	return {}

func _surface_get_material(_index: int) -> Material:
	return null

func _surface_set_material(_index: int, _material: Material) -> void:
	pass

func _surface_get_name(_index: int) -> StringName:
	return &""

func _surface_set_name(_index: int, _name: StringName) -> void:
	pass

func _get_blend_shape_count() -> int:
	return 0

func _get_blend_shape_name(_index: int) -> StringName:
	return &""

func _set_blend_shape_name(_index: int, _name: StringName) -> void:
	pass

func _get_aabb() -> AABB:
	var box := AABB()
	var first: bool = true
	for arrays: Array in _surfaces:
		if not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			box = AABB(point, Vector3.ZERO) if first else box.expand(point)
			first = false
	return box
