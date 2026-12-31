extends RefCounted
const LapSpy_rock_detail = preload("res://tools/lap_spy.gd")

const _GpuReadback = preload("res://src/runtime/core/gpu_readback.gd")

static func refine(source: String, mesh: Mesh, width_depth_ratio: float = 0.0) -> Mesh:
	LapSpy_rock_detail.lap("rock_detail:6")
	var name: String = source.get_file().trim_suffix(".glb")
	LapSpy_rock_detail.lap("rock_detail:7")
	if mesh == null or not name in ["Boulder_Rounded", "Rock_Angular", "Rock_Flat_Slab", "Stones_Small_Cluster"]:
		LapSpy_rock_detail.lap("rock_detail:8")
		return mesh
	LapSpy_rock_detail.lap("rock_detail:9")
	var output := ArrayMesh.new()
	LapSpy_rock_detail.lap("rock_detail:10")
	var strength: float = _strength(name)
	LapSpy_rock_detail.lap("rock_detail:11")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_rock_detail.lap("rock_detail:12")
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			LapSpy_rock_detail.lap("rock_detail:13")
			return mesh
		LapSpy_rock_detail.lap("rock_detail:14")
		var arrays: Array = _GpuReadback.arrays(mesh, surface).duplicate(true)
		LapSpy_rock_detail.lap("rock_detail:15")
		if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			LapSpy_rock_detail.lap("rock_detail:16")
			return mesh
		LapSpy_rock_detail.lap("rock_detail:17")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_rock_detail.lap("rock_detail:18")
		if vertices.is_empty():
			LapSpy_rock_detail.lap("rock_detail:19")
			return mesh
		LapSpy_rock_detail.lap("rock_detail:20")
		var bounds: AABB = mesh.get_aabb()
		LapSpy_rock_detail.lap("rock_detail:21")
		var extent: Vector3 = bounds.size
		LapSpy_rock_detail.lap("rock_detail:22")
		var min_detail: float = maxf(minf(extent.x, extent.z), extent.y * 0.6)
		LapSpy_rock_detail.lap("rock_detail:23")
		var relief: float = min_detail * strength
		LapSpy_rock_detail.lap("rock_detail:24")
		var flatten_slab: bool = name == "Rock_Flat_Slab" and width_depth_ratio > 0.0 \
			and absf(extent.x / maxf(extent.z, 0.0001) - width_depth_ratio) > width_depth_ratio * 0.18
		LapSpy_rock_detail.lap("rock_detail:26")
		var colors := PackedColorArray()
		LapSpy_rock_detail.lap("rock_detail:27")
		var source_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		LapSpy_rock_detail.lap("rock_detail:28")
		colors.resize(vertices.size())
		LapSpy_rock_detail.lap("rock_detail:29")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		LapSpy_rock_detail.lap("rock_detail:30")
		for index: int in range(vertices.size()):
			LapSpy_rock_detail.lap("rock_detail:31")
			var point: Vector3 = vertices[index]
			LapSpy_rock_detail.lap("rock_detail:32")
			var normal: Vector3 = normals[index] if index < normals.size() else Vector3.UP
			LapSpy_rock_detail.lap("rock_detail:33")
			var unit: Vector3 = Vector3(
				(point.x - bounds.position.x) / maxf(extent.x, 0.0001),
				(point.y - bounds.position.y) / maxf(extent.y, 0.0001),
				(point.z - bounds.position.z) / maxf(extent.z, 0.0001)
			)
			LapSpy_rock_detail.lap("rock_detail:38")
			if flatten_slab:
				LapSpy_rock_detail.lap("rock_detail:39")
				unit = _slab_proportion(unit, extent, width_depth_ratio)
				LapSpy_rock_detail.lap("rock_detail:40")
				point = bounds.position + unit * extent
			LapSpy_rock_detail.lap("rock_detail:41")
			var grain: float = _grain(point, name)
			LapSpy_rock_detail.lap("rock_detail:42")
			var edge: float = clampf(minf(minf(unit.x, 1.0 - unit.x), minf(unit.y, 1.0 - unit.y)), 0.0, 0.1) / 0.1
			LapSpy_rock_detail.lap("rock_detail:43")
			edge = minf(edge, clampf(minf(unit.z, 1.0 - unit.z), 0.0, 0.1) / 0.1)
			LapSpy_rock_detail.lap("rock_detail:44")
			var edge_weight: float = edge * edge * (3.0 - 2.0 * edge)
			LapSpy_rock_detail.lap("rock_detail:45")
			if name == "Boulder_Rounded":
				LapSpy_rock_detail.lap("rock_detail:46")
				var shoulder: float = clampf(1.0 - absf(unit.y * 2.0 - 0.78), 0.0, 1.0)
				LapSpy_rock_detail.lap("rock_detail:47")
				var shoulder_scale: float = shoulder * edge_weight * 0.16
				LapSpy_rock_detail.lap("rock_detail:48")
				unit.x += _bounded_unit_offset(unit.x, (unit.x - 0.5) * shoulder_scale)
				LapSpy_rock_detail.lap("rock_detail:49")
				unit.z += _bounded_unit_offset(unit.z, (unit.z - 0.5) * shoulder_scale)
				LapSpy_rock_detail.lap("rock_detail:50")
				unit.y = _boulder_height(unit.y)
				LapSpy_rock_detail.lap("rock_detail:51")
				point = bounds.position + unit * extent
			LapSpy_rock_detail.lap("rock_detail:52")
			if name == "Rock_Angular":
				LapSpy_rock_detail.lap("rock_detail:53")
				grain = grain * 0.5 + _fracture(unit) * 0.5
			LapSpy_rock_detail.lap("rock_detail:54")
			var detail_offset := Vector3(grain, _grain(point + Vector3(3.1, 0.0, 7.3), name),
				_grain(point + Vector3(0.0, 5.7, 2.9), name)) * relief * edge_weight
			LapSpy_rock_detail.lap("rock_detail:56")
			unit = _offset_unit(unit, Vector3(detail_offset.x / maxf(extent.x, 0.0001),
				detail_offset.y / maxf(extent.y, 0.0001), detail_offset.z / maxf(extent.z, 0.0001)))
			LapSpy_rock_detail.lap("rock_detail:58")
			point = bounds.position + unit * extent
			LapSpy_rock_detail.lap("rock_detail:59")
			if name == "Rock_Angular":
				LapSpy_rock_detail.lap("rock_detail:60")
				var fracture_offset := Vector3(_fracture(unit), _fracture(Vector3(unit.y, unit.z, unit.x)),
					_fracture(Vector3(unit.z, unit.x, unit.y))) * min_detail * 0.075 * edge_weight
				LapSpy_rock_detail.lap("rock_detail:62")
				unit = _offset_unit(unit, Vector3(fracture_offset.x / maxf(extent.x, 0.0001),
					fracture_offset.y / maxf(extent.y, 0.0001), fracture_offset.z / maxf(extent.z, 0.0001)))
				LapSpy_rock_detail.lap("rock_detail:64")
				point = bounds.position + unit * extent
			LapSpy_rock_detail.lap("rock_detail:65")
			if flatten_slab:
				LapSpy_rock_detail.lap("rock_detail:66")
				point.y = bounds.position.y + pow(unit.y, 1.55) * extent.y
				LapSpy_rock_detail.lap("rock_detail:67")
				unit.y = (point.y - bounds.position.y) / maxf(extent.y, 0.0001)
			LapSpy_rock_detail.lap("rock_detail:68")
			if name == "Rock_Flat_Slab":
				LapSpy_rock_detail.lap("rock_detail:69")
				var layer: float = _ledge(unit.y * 4.0 + unit.x * 0.18 - unit.z * 0.14)
				LapSpy_rock_detail.lap("rock_detail:70")
				var layer_offset: float = layer * minf(extent.y * 0.035, min_detail * 0.045) * edge_weight
				LapSpy_rock_detail.lap("rock_detail:71")
				unit.y += _bounded_unit_offset(unit.y, layer_offset / maxf(extent.y, 0.0001))
				LapSpy_rock_detail.lap("rock_detail:72")
				point.y = bounds.position.y + unit.y * extent.y
			LapSpy_rock_detail.lap("rock_detail:73")
			vertices[index] = point
			LapSpy_rock_detail.lap("rock_detail:74")
			var base: Color = source_colors[index] if index < source_colors.size() else Color.WHITE
			LapSpy_rock_detail.lap("rock_detail:75")
			var foot: float = clampf(unit.y / 0.24, 0.0, 1.0)
			LapSpy_rock_detail.lap("rock_detail:76")
			var foot_blend: float = foot * foot * (3.0 - 2.0 * foot)
			LapSpy_rock_detail.lap("rock_detail:77")
			var strata: float = sin(point.y * 18.0 + point.x * 2.7 + point.z * 1.9 + grain) * 0.035
			LapSpy_rock_detail.lap("rock_detail:78")
			if name == "Rock_Flat_Slab":
				LapSpy_rock_detail.lap("rock_detail:79")
				strata += _ledge(unit.y * 4.0 + unit.x * 0.18 - unit.z * 0.14) * 0.11
			LapSpy_rock_detail.lap("rock_detail:80")
			var shade: float = lerpf(0.84, 0.985, foot_blend) + grain * 0.035 + strata
			LapSpy_rock_detail.lap("rock_detail:81")
			var colour: Color = Color(base.r * shade, base.g * shade, base.b * shade, base.a)
			LapSpy_rock_detail.lap("rock_detail:82")
			var damp_patch: float = clampf((grain - 0.52) * 2.8, 0.0, 1.0) * (1.0 - foot_blend) * 0.16
			LapSpy_rock_detail.lap("rock_detail:83")
			var lichen_patch: float = clampf((-grain - 0.58) * 2.4, 0.0, 1.0) * maxf(normal.y, 0.0) * 0.12
			LapSpy_rock_detail.lap("rock_detail:84")
			colour = colour.lerp(Color(0.39, 0.42, 0.30, base.a), damp_patch)
			LapSpy_rock_detail.lap("rock_detail:85")
			colour = colour.lerp(Color(0.68, 0.66, 0.57, base.a), lichen_patch)
			LapSpy_rock_detail.lap("rock_detail:86")
			colors[index] = colour
		LapSpy_rock_detail.lap("rock_detail:87")
		normals = _rebuild_normals(arrays, vertices, normals)
		LapSpy_rock_detail.lap("rock_detail:88")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_rock_detail.lap("rock_detail:89")
		arrays[Mesh.ARRAY_NORMAL] = normals
		LapSpy_rock_detail.lap("rock_detail:90")
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			LapSpy_rock_detail.lap("rock_detail:91")
			arrays[Mesh.ARRAY_TANGENT] = _orthogonalize_tangents(arrays[Mesh.ARRAY_TANGENT], normals)
		LapSpy_rock_detail.lap("rock_detail:92")
		arrays[Mesh.ARRAY_COLOR] = colors
		LapSpy_rock_detail.lap("rock_detail:93")
		_GpuReadback.add_surface(output, mesh.surface_get_primitive_type(surface), arrays)
		LapSpy_rock_detail.lap("rock_detail:94")
		output.surface_set_name(surface, mesh.surface_get_name(surface))
		LapSpy_rock_detail.lap("rock_detail:95")
		var material := mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_rock_detail.lap("rock_detail:96")
		if material != null:
			LapSpy_rock_detail.lap("rock_detail:97")
			output.surface_set_material(surface, MaterialLibrary.vertex_coloured(material, maxf(material.roughness, 0.86)))
		else:
			LapSpy_rock_detail.lap("rock_detail:99")
			output.surface_set_material(surface, mesh.surface_get_material(surface))
	LapSpy_rock_detail.lap("rock_detail:100")
	output.resource_name = mesh.resource_name
	LapSpy_rock_detail.lap("rock_detail:101")
	return output

static func _strength(name: String) -> float:
	LapSpy_rock_detail.lap("rock_detail:104")
	match name:
		"Boulder_Rounded":
			LapSpy_rock_detail.lap("rock_detail:106")
			return 0.018
		"Rock_Angular":
			LapSpy_rock_detail.lap("rock_detail:108")
			return 0.014
		"Rock_Flat_Slab":
			LapSpy_rock_detail.lap("rock_detail:110")
			return 0.006
		_:
			LapSpy_rock_detail.lap("rock_detail:112")
			return 0.006

static func _slab_proportion(unit: Vector3, extent: Vector3, target: float) -> Vector3:
	LapSpy_rock_detail.lap("rock_detail:115")
	var current: float = extent.x / maxf(extent.z, 0.0001)
	LapSpy_rock_detail.lap("rock_detail:116")
	if current < target * 0.82 or current > target * 1.18:
		LapSpy_rock_detail.lap("rock_detail:117")
		var factor: float = sqrt(target / maxf(current, 0.0001))
		LapSpy_rock_detail.lap("rock_detail:118")
		unit.x = 0.5 + (unit.x - 0.5) * factor
		LapSpy_rock_detail.lap("rock_detail:119")
		unit.z = 0.5 + (unit.z - 0.5) / factor
	LapSpy_rock_detail.lap("rock_detail:120")
	return unit

static func _grain(point: Vector3, name: String) -> float:
	LapSpy_rock_detail.lap("rock_detail:123")
	var offset: float = float(name.hash() % 997) * 0.013
	LapSpy_rock_detail.lap("rock_detail:124")
	var broad: float = sin(point.x * 11.7 + point.z * 7.1 + offset)
	LapSpy_rock_detail.lap("rock_detail:125")
	var cross: float = sin(point.y * 14.3 - point.x * 5.9 + offset * 1.7)
	LapSpy_rock_detail.lap("rock_detail:126")
	var fine: float = sin(point.z * 23.1 + point.y * 9.7 - offset * 0.7)
	LapSpy_rock_detail.lap("rock_detail:127")
	return broad * 0.48 + cross * 0.34 + fine * 0.18

static func _fracture(unit: Vector3) -> float:
	LapSpy_rock_detail.lap("rock_detail:130")
	var plane_a: float = fposmod(unit.x * 2.8 + unit.y * 1.7 - unit.z * 1.9, 1.0)
	LapSpy_rock_detail.lap("rock_detail:131")
	var plane_b: float = fposmod(unit.z * 2.1 + unit.y * 2.4 + unit.x * 1.1 + 0.37, 1.0)
	LapSpy_rock_detail.lap("rock_detail:132")
	var ridge_a: float = 1.0 - absf(plane_a * 2.0 - 1.0)
	LapSpy_rock_detail.lap("rock_detail:133")
	var ridge_b: float = 1.0 - absf(plane_b * 2.0 - 1.0)
	LapSpy_rock_detail.lap("rock_detail:134")
	return (ridge_a - 0.5) * 0.58 + (ridge_b - 0.5) * 0.42

static func _ledge(value: float) -> float:
	LapSpy_rock_detail.lap("rock_detail:137")
	var phase: float = fposmod(value, 1.0)
	LapSpy_rock_detail.lap("rock_detail:138")
	return (1.0 - absf(phase * 2.0 - 1.0) - 0.5) * 2.0

static func _boulder_height(value: float) -> float:
	LapSpy_rock_detail.lap("rock_detail:141")
	return value * (0.58 + value * 0.42)

static func _offset_unit(unit: Vector3, offset: Vector3) -> Vector3:
	LapSpy_rock_detail.lap("rock_detail:144")
	return Vector3(_bounded_unit_offset(unit.x, offset.x), _bounded_unit_offset(unit.y, offset.y),
		_bounded_unit_offset(unit.z, offset.z)) + unit

static func _bounded_unit_offset(value: float, offset: float) -> float:
	LapSpy_rock_detail.lap("rock_detail:148")
	var room: float = 1.0 - value if offset > 0.0 else value
	LapSpy_rock_detail.lap("rock_detail:149")
	if room <= 0.000001:
		LapSpy_rock_detail.lap("rock_detail:150")
		return 0.0
	LapSpy_rock_detail.lap("rock_detail:151")
	var magnitude: float = room * (1.0 - exp(-absf(offset) / room))
	LapSpy_rock_detail.lap("rock_detail:152")
	return magnitude if offset > 0.0 else -magnitude

static func _rebuild_normals(arrays: Array, vertices: PackedVector3Array, source: PackedVector3Array) -> PackedVector3Array:
	LapSpy_rock_detail.lap("rock_detail:155")
	var accumulated := PackedVector3Array()
	LapSpy_rock_detail.lap("rock_detail:156")
	accumulated.resize(vertices.size())
	LapSpy_rock_detail.lap("rock_detail:157")
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	LapSpy_rock_detail.lap("rock_detail:158")
	var triangle_count: int = indices.size() if not indices.is_empty() else vertices.size()
	LapSpy_rock_detail.lap("rock_detail:159")
	for offset: int in range(0, triangle_count - 2, 3):
		LapSpy_rock_detail.lap("rock_detail:160")
		var a_index: int = indices[offset] if not indices.is_empty() else offset
		LapSpy_rock_detail.lap("rock_detail:161")
		var b_index: int = indices[offset + 1] if not indices.is_empty() else offset + 1
		LapSpy_rock_detail.lap("rock_detail:162")
		var c_index: int = indices[offset + 2] if not indices.is_empty() else offset + 2
		LapSpy_rock_detail.lap("rock_detail:163")
		var face: Vector3 = (vertices[b_index] - vertices[a_index]).cross(vertices[c_index] - vertices[a_index])
		LapSpy_rock_detail.lap("rock_detail:164")
		if face.length_squared() <= 0.00000001:
			LapSpy_rock_detail.lap("rock_detail:165")
			continue
		LapSpy_rock_detail.lap("rock_detail:166")
		for vertex_index: int in [a_index, b_index, c_index]:
			LapSpy_rock_detail.lap("rock_detail:167")
			var aligned_face: Vector3 = face
			LapSpy_rock_detail.lap("rock_detail:168")
			if vertex_index < source.size() and source[vertex_index].length_squared() > 0.000001 \
				and aligned_face.dot(source[vertex_index]) < 0.0:
				LapSpy_rock_detail.lap("rock_detail:170")
				aligned_face = -aligned_face
			LapSpy_rock_detail.lap("rock_detail:171")
			accumulated[vertex_index] += aligned_face
	LapSpy_rock_detail.lap("rock_detail:172")
	var output := PackedVector3Array()
	LapSpy_rock_detail.lap("rock_detail:173")
	output.resize(vertices.size())
	LapSpy_rock_detail.lap("rock_detail:174")
	for vertex_index: int in range(vertices.size()):
		LapSpy_rock_detail.lap("rock_detail:175")
		var normal: Vector3 = accumulated[vertex_index]
		LapSpy_rock_detail.lap("rock_detail:176")
		if normal.length_squared() <= 0.000001 and vertex_index < source.size():
			LapSpy_rock_detail.lap("rock_detail:177")
			normal = source[vertex_index]
		LapSpy_rock_detail.lap("rock_detail:178")
		output[vertex_index] = normal.normalized() if normal.length_squared() > 0.000001 else Vector3.UP
	LapSpy_rock_detail.lap("rock_detail:179")
	return output

static func _orthogonalize_tangents(tangents: PackedFloat32Array, normals: PackedVector3Array) -> PackedFloat32Array:
	LapSpy_rock_detail.lap("rock_detail:182")
	var output: PackedFloat32Array = tangents.duplicate()
	LapSpy_rock_detail.lap("rock_detail:183")
	var count: int = mini(normals.size(), output.size() / 4)
	LapSpy_rock_detail.lap("rock_detail:184")
	for index: int in range(count):
		LapSpy_rock_detail.lap("rock_detail:185")
		var offset: int = index * 4
		LapSpy_rock_detail.lap("rock_detail:186")
		var tangent := Vector3(output[offset], output[offset + 1], output[offset + 2])
		LapSpy_rock_detail.lap("rock_detail:187")
		tangent = (tangent - normals[index] * tangent.dot(normals[index])).normalized()
		LapSpy_rock_detail.lap("rock_detail:188")
		output[offset] = tangent.x
		LapSpy_rock_detail.lap("rock_detail:189")
		output[offset + 1] = tangent.y
		LapSpy_rock_detail.lap("rock_detail:190")
		output[offset + 2] = tangent.z
	LapSpy_rock_detail.lap("rock_detail:191")
	return output
