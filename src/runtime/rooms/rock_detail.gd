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
			point += Vector3(grain, _grain(point + Vector3(3.1, 0.0, 7.3), name),
				_grain(point + Vector3(0.0, 5.7, 2.9), name)) * relief * edge_weight
			if flatten_slab:
				point.y = bounds.position.y + pow(unit.y, 1.55) * extent.y
			vertices[index] = point
			if index < normals.size():
				normals[index] = (normal + Vector3(grain * 0.045, 0.0, -grain * 0.04)).normalized()
			var base: Color = source_colors[index] if index < source_colors.size() else Color.WHITE
			var foot: float = clampf(unit.y / 0.24, 0.0, 1.0)
			var foot_blend: float = foot * foot * (3.0 - 2.0 * foot)
			var strata: float = sin(point.y * 18.0 + point.x * 2.7 + point.z * 1.9 + grain) * 0.035
			var shade: float = lerpf(0.84, 0.985, foot_blend) + grain * 0.035 + strata
			var colour: Color = Color(base.r * shade, base.g * shade, base.b * shade, base.a)
			var damp_patch: float = clampf((grain - 0.52) * 2.8, 0.0, 1.0) * (1.0 - foot_blend) * 0.16
			var lichen_patch: float = clampf((-grain - 0.58) * 2.4, 0.0, 1.0) * maxf(normal.y, 0.0) * 0.12
			colour = colour.lerp(Color(0.39, 0.42, 0.30, base.a), damp_patch)
			colour = colour.lerp(Color(0.68, 0.66, 0.57, base.a), lichen_patch)
			colors[index] = colour
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals if not normals.is_empty() else null
		arrays[Mesh.ARRAY_COLOR] = colors
		_GpuReadback.add_surface(output, mesh.surface_get_primitive_type(surface), arrays)
		output.surface_set_name(surface, mesh.surface_get_name(surface))
		var material := mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null:
			var refined := material.duplicate() as StandardMaterial3D
			refined.vertex_color_use_as_albedo = true
			refined.roughness = maxf(refined.roughness, 0.86)
			output.surface_set_material(surface, refined)
		else:
			output.surface_set_material(surface, mesh.surface_get_material(surface))
	output.resource_name = mesh.resource_name
	return output

static func _strength(name: String) -> float:
	match name:
		"Boulder_Rounded":
			return 0.007
		"Rock_Angular":
			return 0.009
		"Rock_Flat_Slab":
			return 0.004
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
