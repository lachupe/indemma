extends RefCounted

const _GpuReadback = preload("res://src/runtime/core/gpu_readback.gd")

static func refine(source: String, mesh: Mesh, width_depth_ratio: float = 0.0) -> Mesh:
	var name: String = source.get_file().trim_suffix(".glb")
	if mesh == null or not name in ["Boulder_Rounded", "Rock_Angular", "Rock_Flat_Slab", "Stones_Small_Cluster"]:
		return mesh
	var output := ArrayMesh.new()
	var strength: float = _strength(name)
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return mesh
		var arrays: Array = _GpuReadback.arrays(mesh, surface).duplicate(true)
		if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			return mesh
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			return mesh
		var model: PackedVector3Array = vertices.duplicate()
		var bounds: AABB = mesh.get_aabb()
		var extent: Vector3 = bounds.size
		var min_detail: float = maxf(minf(extent.x, extent.z), extent.y * 0.6)
		var relief: float = min_detail * strength
		var flatten_slab: bool = name == "Rock_Flat_Slab" and width_depth_ratio > 0.0 \
			and absf(extent.x / maxf(extent.z, 0.0001) - width_depth_ratio) > width_depth_ratio * 0.18
		var colors := PackedColorArray()
		var source_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		colors.resize(vertices.size())
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		for index: int in range(vertices.size()):
			var point: Vector3 = vertices[index]
			var normal: Vector3 = normals[index] if index < normals.size() else Vector3.UP
			var unit: Vector3 = Vector3(
				(point.x - bounds.position.x) / maxf(extent.x, 0.0001),
				(point.y - bounds.position.y) / maxf(extent.y, 0.0001),
				(point.z - bounds.position.z) / maxf(extent.z, 0.0001)
			)
			if flatten_slab:
				unit = _slab_proportion(unit, extent, width_depth_ratio)
				point = bounds.position + unit * extent
			var grain: float = _grain(point, name)
			var edge: float = clampf(minf(minf(unit.x, 1.0 - unit.x), minf(unit.y, 1.0 - unit.y)), 0.0, 0.1) / 0.1
			edge = minf(edge, clampf(minf(unit.z, 1.0 - unit.z), 0.0, 0.1) / 0.1)
			var edge_weight: float = edge * edge * (3.0 - 2.0 * edge)
			if name == "Boulder_Rounded":
				var shoulder: float = clampf(1.0 - absf(unit.y * 2.0 - 0.78), 0.0, 1.0)
				var shoulder_scale: float = shoulder * edge_weight * 0.16
				unit.x += _bounded_unit_offset(unit.x, (unit.x - 0.5) * shoulder_scale)
				unit.z += _bounded_unit_offset(unit.z, (unit.z - 0.5) * shoulder_scale)
				unit.y = _boulder_height(unit.y)
				point = bounds.position + unit * extent
			if name == "Rock_Angular":
				grain = grain * 0.5 + _fracture(unit) * 0.5
			var detail_offset := Vector3(grain, _grain(point + Vector3(3.1, 0.0, 7.3), name),
				_grain(point + Vector3(0.0, 5.7, 2.9), name)) * relief * edge_weight
			unit = _offset_unit(unit, Vector3(detail_offset.x / maxf(extent.x, 0.0001),
				detail_offset.y / maxf(extent.y, 0.0001), detail_offset.z / maxf(extent.z, 0.0001)))
			point = bounds.position + unit * extent
			if name == "Rock_Angular":
				var fracture_offset := Vector3(_fracture(unit), _fracture(Vector3(unit.y, unit.z, unit.x)),
					_fracture(Vector3(unit.z, unit.x, unit.y))) * min_detail * 0.075 * edge_weight
				unit = _offset_unit(unit, Vector3(fracture_offset.x / maxf(extent.x, 0.0001),
					fracture_offset.y / maxf(extent.y, 0.0001), fracture_offset.z / maxf(extent.z, 0.0001)))
				point = bounds.position + unit * extent
			if flatten_slab:
				point.y = bounds.position.y + pow(unit.y, 1.55) * extent.y
				unit.y = (point.y - bounds.position.y) / maxf(extent.y, 0.0001)
			if name == "Rock_Flat_Slab":
				var layer: float = _ledge(unit.y * 4.0 + unit.x * 0.18 - unit.z * 0.14)
				var layer_offset: float = layer * minf(extent.y * 0.035, min_detail * 0.045) * edge_weight
				unit.y += _bounded_unit_offset(unit.y, layer_offset / maxf(extent.y, 0.0001))
				point.y = bounds.position.y + unit.y * extent.y
			vertices[index] = point
			var base: Color = source_colors[index] if index < source_colors.size() else Color.WHITE
			var foot: float = clampf(unit.y / 0.24, 0.0, 1.0)
			var foot_blend: float = foot * foot * (3.0 - 2.0 * foot)
			var strata: float = sin(point.y * 18.0 + point.x * 2.7 + point.z * 1.9 + grain) * 0.035
			if name == "Rock_Flat_Slab":
				strata += _ledge(unit.y * 4.0 + unit.x * 0.18 - unit.z * 0.14) * 0.11
			var shade: float = lerpf(0.84, 0.985, foot_blend) + grain * 0.035 + strata
			var colour: Color = Color(base.r * shade, base.g * shade, base.b * shade, base.a)
			var damp_patch: float = clampf((grain - 0.52) * 2.8, 0.0, 1.0) * (1.0 - foot_blend) * 0.16
			var lichen_patch: float = clampf((-grain - 0.58) * 2.4, 0.0, 1.0) * maxf(normal.y, 0.0) * 0.12
			colour = colour.lerp(Color(0.39, 0.42, 0.30, base.a), damp_patch)
			colour = colour.lerp(Color(0.68, 0.66, 0.57, base.a), lichen_patch)
			colors[index] = colour
		var corners: PackedInt32Array = _corners(arrays, vertices.size())
		vertices = _unfolded(corners, model, vertices)
		normals = _rebuild_normals(corners, vertices, normals)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			arrays[Mesh.ARRAY_TANGENT] = _orthogonalize_tangents(arrays[Mesh.ARRAY_TANGENT], normals)
		arrays[Mesh.ARRAY_COLOR] = colors
		_GpuReadback.add_surface(output, mesh.surface_get_primitive_type(surface), arrays)
		output.surface_set_name(surface, mesh.surface_get_name(surface))
		var material := mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null:
			output.surface_set_material(surface, MaterialLibrary.vertex_coloured(material, maxf(material.roughness, 0.86)))
		else:
			output.surface_set_material(surface, mesh.surface_get_material(surface))
	output.resource_name = mesh.resource_name
	return output

static func _strength(name: String) -> float:
	match name:
		"Boulder_Rounded":
			return 0.018
		"Rock_Angular":
			return 0.014
		"Rock_Flat_Slab":
			return 0.006
		_:
			return 0.006

static func _slab_proportion(unit: Vector3, extent: Vector3, target: float) -> Vector3:
	var current: float = extent.x / maxf(extent.z, 0.0001)
	if current < target * 0.82 or current > target * 1.18:
		var factor: float = sqrt(target / maxf(current, 0.0001))
		unit.x = 0.5 + (unit.x - 0.5) * factor
		unit.z = 0.5 + (unit.z - 0.5) / factor
	return unit

static func _grain(point: Vector3, name: String) -> float:
	var offset: float = float(name.hash() % 997) * 0.013
	var broad: float = sin(point.x * 11.7 + point.z * 7.1 + offset)
	var cross: float = sin(point.y * 14.3 - point.x * 5.9 + offset * 1.7)
	var fine: float = sin(point.z * 23.1 + point.y * 9.7 - offset * 0.7)
	return broad * 0.48 + cross * 0.34 + fine * 0.18

static func _fracture(unit: Vector3) -> float:
	var plane_a: float = fposmod(unit.x * 2.8 + unit.y * 1.7 - unit.z * 1.9, 1.0)
	var plane_b: float = fposmod(unit.z * 2.1 + unit.y * 2.4 + unit.x * 1.1 + 0.37, 1.0)
	var ridge_a: float = 1.0 - absf(plane_a * 2.0 - 1.0)
	var ridge_b: float = 1.0 - absf(plane_b * 2.0 - 1.0)
	return (ridge_a - 0.5) * 0.58 + (ridge_b - 0.5) * 0.42

static func _ledge(value: float) -> float:
	var phase: float = fposmod(value, 1.0)
	return (1.0 - absf(phase * 2.0 - 1.0) - 0.5) * 2.0

static func _boulder_height(value: float) -> float:
	return value * (0.58 + value * 0.42)

static func _offset_unit(unit: Vector3, offset: Vector3) -> Vector3:
	return Vector3(_bounded_unit_offset(unit.x, offset.x), _bounded_unit_offset(unit.y, offset.y),
		_bounded_unit_offset(unit.z, offset.z)) + unit

static func _bounded_unit_offset(value: float, offset: float) -> float:
	var room: float = 1.0 - value if offset > 0.0 else value
	if room <= 0.000001:
		return 0.0
	var magnitude: float = room * (1.0 - exp(-absf(offset) / room))
	return magnitude if offset > 0.0 else -magnitude

static func _corners(arrays: Array, count: int) -> PackedInt32Array:
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if indices.is_empty():
		indices = PackedInt32Array(range(count))
	return indices

static func _face(vertices: PackedVector3Array, corners: PackedInt32Array, offset: int) -> Vector3:
	var a: Vector3 = vertices[corners[offset]]
	return (vertices[corners[offset + 2]] - a).cross(vertices[corners[offset + 1]] - a)

static func _unfolded(corners: PackedInt32Array, model: PackedVector3Array, sculpted: PackedVector3Array) -> PackedVector3Array:
	var shares: Dictionary[Vector3, float] = {}
	var result: PackedVector3Array = sculpted.duplicate()
	while true:
		var folded: Dictionary[Vector3, bool] = {}
		for offset: int in range(0, corners.size() - 2, 3):
			if _face(result, corners, offset).dot(_face(model, corners, offset)) < 0.0:
				for k: int in range(3):
					folded[model[corners[offset + k]]] = true
		if folded.is_empty():
			break
		for point: Vector3 in folded:
			shares[point] = TypedRead.num_of(shares.get(point, 1.0)) * 0.5
		for index: int in range(model.size()):
			result[index] = model[index].lerp(sculpted[index], TypedRead.num_of(shares.get(model[index], 1.0)))
	return result

static func _rebuild_normals(corners: PackedInt32Array, vertices: PackedVector3Array, source: PackedVector3Array) -> PackedVector3Array:
	var accumulated := PackedVector3Array()
	accumulated.resize(vertices.size())
	for offset: int in range(0, corners.size() - 2, 3):
		var face: Vector3 = _face(vertices, corners, offset)
		if face.length_squared() <= 0.00000001:
			continue
		for k: int in range(3):
			accumulated[corners[offset + k]] += face
	var output := PackedVector3Array()
	output.resize(vertices.size())
	for vertex_index: int in range(vertices.size()):
		var normal: Vector3 = accumulated[vertex_index]
		if normal.length_squared() <= 0.000001 and vertex_index < source.size():
			normal = source[vertex_index]
		output[vertex_index] = normal.normalized() if normal.length_squared() > 0.000001 else Vector3.UP
	return output

static func _orthogonalize_tangents(tangents: PackedFloat32Array, normals: PackedVector3Array) -> PackedFloat32Array:
	var output: PackedFloat32Array = tangents.duplicate()
	var count: int = mini(normals.size(), output.size() / 4)
	for index: int in range(count):
		var offset: int = index * 4
		var tangent := Vector3(output[offset], output[offset + 1], output[offset + 2])
		tangent = (tangent - normals[index] * tangent.dot(normals[index])).normalized()
		output[offset] = tangent.x
		output[offset + 1] = tangent.y
		output[offset + 2] = tangent.z
	return output
