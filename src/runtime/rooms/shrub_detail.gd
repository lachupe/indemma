extends RefCounted

const JUNIPER: String = "Tevy_Juniper_Shrub.glb"
const HEATHER: String = "Tevy_Heather_Carpet.glb"
const HAZEL: String = "Tevy_Hazel_Shrub.glb"
const BILBERRY: String = "Tevy_Bilberry_Bush.glb"
const GORSE_A: String = "Gorse_Bush_A.glb"
const GORSE_B: String = "Gorse_Bush_B.glb"
const BRAMBLE_A: String = "Bramble_Mound_A.glb"
const BRAMBLE_B: String = "Bramble_Mound_B.glb"
const BRAMBLE_C: String = "Bramble_Mound_C.glb"
const _MaterialLibrary = preload("res://src/runtime/render/material_library.gd")

static func authored_levels(glb_basename: String, near: Mesh, levels: Array[Mesh]) -> Array[Mesh]:
	if near == null or levels.is_empty():
		return levels
	var factors: Array[float] = []
	match glb_basename:
		JUNIPER:
			factors = [0.894, 0.866, 1.028]
		HEATHER:
			factors = [0.854, 0.854]
		BILBERRY:
			factors = [1.032, 0.951]
		HAZEL:
			return levels
		_:
			return levels
	var anchor: Vector3 = near.get_aabb().get_center()
	var corrected: Array[Mesh] = []
	for index: int in range(levels.size()):
		var level: Mesh = levels[index]
		var factor: float = factors[index] if index < factors.size() else 1.0
		corrected.append(_scaled_horizontal(level, anchor, factor) if absf(factor - 1.0) > 0.001 else level)
	return corrected

static func scrub(glb_basename: String, mesh: Mesh) -> Mesh:
	if mesh == null:
		return mesh
	var strength: float = 0.0
	var phase: float = 0.0
	match glb_basename:
		GORSE_A:
			strength = 0.009
			phase = 0.35
		GORSE_B:
			strength = 0.008
			phase = 1.15
		BRAMBLE_A:
			strength = 0.007
			phase = 0.8
		BRAMBLE_B:
			strength = 0.008
			phase = 1.7
		BRAMBLE_C:
			strength = 0.007
			phase = 2.45
		_:
			return mesh
	return _relief(mesh, strength, phase)

static func _scaled_horizontal(mesh: Mesh, anchor: Vector3, factor: float) -> Mesh:
	var result := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface).duplicate(true)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in range(vertices.size()):
			var relative: Vector3 = vertices[index] - anchor
			vertices[index] = anchor + Vector3(relative.x * factor, relative.y, relative.z * factor)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		for index: int in range(normals.size()):
			normals[index] = Vector3(normals[index].x / factor, normals[index].y, normals[index].z / factor).normalized()
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
		for index: int in range(0, tangents.size(), 4):
			var tangent := Vector3(tangents[index] * factor, tangents[index + 1], tangents[index + 2] * factor).normalized()
			tangents[index] = tangent.x
			tangents[index + 1] = tangent.y
			tangents[index + 2] = tangent.z
		if not tangents.is_empty():
			arrays[Mesh.ARRAY_TANGENT] = tangents
		_add_surface(result, mesh, surface, arrays, mesh.surface_get_material(surface))
	return result if result.get_surface_count() > 0 else mesh

static func _relief(mesh: Mesh, strength: float, phase: float) -> Mesh:
	var surfaces: Array[Array] = []
	var materials: Array[Material] = []
	var names: Array[String] = []
	var primitives: Array[int] = []
	var bounds: AABB = mesh.get_aabb()
	var scale: float = maxf(bounds.size.length(), 0.001)
	var anchor: Vector3 = bounds.get_center()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface).duplicate(true)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		var material: Material = mesh.surface_get_material(surface)
		var standard: StandardMaterial3D = material as StandardMaterial3D
		if standard != null and colours.size() != vertices.size():
			colours.resize(vertices.size())
			colours.fill(Color.WHITE)
		for index: int in range(vertices.size()):
			var point: Vector3 = vertices[index]
			var normalized: Vector3 = (point - bounds.position) / bounds.size
			var wave: float = sin(normalized.x * 17.0 + normalized.y * 6.0 + phase) * cos(normalized.z * 15.0 - normalized.y * 5.0 + phase)
			var ridge: float = 0.5 + 0.5 * wave
			var height: float = clampf(normalized.y, 0.0, 1.0)
			var root_fade: float = sin(height * PI)
			var radial: Vector3 = Vector3(point.x - anchor.x, 0.0, point.z - anchor.z).normalized()
			vertices[index] += (radial * 0.55 + Vector3.UP * 0.45) * wave * scale * strength * root_fade
			if index < colours.size():
				var warmth: Color = Color(0.9 + ridge * 0.14, 0.87 + ridge * 0.16, 0.84 + ridge * 0.18)
				colours[index] = colours[index] * warmth
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var made_material: Material = material
		if standard != null and not colours.is_empty():
			made_material = _MaterialLibrary.vertex_coloured(standard, maxf(standard.roughness, 0.82))
			arrays[Mesh.ARRAY_COLOR] = colours
		surfaces.append(arrays)
		materials.append(made_material)
		names.append(mesh.surface_get_name(surface))
		primitives.append(mesh.surface_get_primitive_type(surface))
	if surfaces.is_empty():
		return mesh
	var levels: Array[Array] = []
	var previous: Array[Array] = surfaces
	for divisions: int in [12, 6]:
		var parts: Array[Array] = []
		for surface: int in surfaces.size():
			var part := _coarse_scrub(surfaces[surface], divisions) if primitives[surface] == Mesh.PRIMITIVE_TRIANGLES else []
			if part.is_empty() or _corners(part) >= _corners(previous[surface]):
				parts.clear()
				break
			parts.append(part)
		if not parts.is_empty():
			levels.append(parts)
			previous = parts
	var keys: Array[float] = NatureMeshes.lod_keys(NatureMeshes.level_size(bounds.size), levels.size(), NatureMeshes.LEVEL_PIXELS.slice(1))
	return NatureMeshes.with_lod_blocks(surfaces, levels, materials, primitives, keys, names)

static func _corners(arrays: Array) -> int:
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	return (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()

static func _coarse_scrub(full: Array, divisions: int) -> Array:
	var points: PackedVector3Array = full[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = full[Mesh.ARRAY_INDEX] if full[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	if indices.size() < FarLevels.TRIANGLES_LEAST * 3:
		return []
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return []
	var steps: Vector3 = (box.size * (float(divisions) / box.get_longest_axis_size())).round().max(Vector3.ONE)
	var cell: Vector3 = box.size / steps
	var cells := PackedVector3Array()
	var ids := PackedInt32Array()
	var populations := PackedInt32Array()
	var occupied: Dictionary[Vector3i, int] = {}
	for point: Vector3 in points:
		var snapped := Vector3i(((point - box.position) / cell).round())
		var id: int = occupied.get(snapped, -1)
		if id < 0:
			id = cells.size()
			occupied[snapped] = id
			cells.append(point)
			populations.append(1)
		else:
			populations[id] += 1
			cells[id] += (point - cells[id]) / float(populations[id])
		ids.append(id)
	for snapped: Vector3i in occupied:
		var id: int = occupied[snapped]
		var point: Vector3 = cells[id]
		for axis: int in 3:
			if snapped[axis] == 0:
				point[axis] = box.position[axis]
			elif snapped[axis] == int(steps[axis]):
				point[axis] = box.end[axis]
		cells[id] = point
	var kept := PackedInt32Array()
	var corners := PackedInt32Array()
	var remap := PackedInt32Array()
	remap.resize(points.size())
	remap.fill(-1)
	var faces: Dictionary[Vector3i, bool] = {}
	for at: int in range(0, indices.size(), 3):
		var a: int = ids[indices[at]]
		var b: int = ids[indices[at + 1]]
		var c: int = ids[indices[at + 2]]
		if a == b or a == c or b == c:
			continue
		var low: int = mini(a, mini(b, c))
		var high: int = maxi(a, maxi(b, c))
		var face := Vector3i(low, a + b + c - low - high, high)
		if faces.has(face):
			continue
		var first: Vector3 = cells[a]
		if (cells[b] - first).cross(cells[c] - first).is_zero_approx():
			continue
		faces[face] = true
		for corner: int in range(at, at + 3):
			var source: int = indices[corner]
			if remap[source] < 0:
				remap[source] = kept.size()
				kept.append(source)
			corners.append(remap[source])
	if corners.is_empty():
		return []
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_INDEX] = corners
	for kind: int in NatureMeshes.LOD_ATTRIBUTES:
		var values: Variant = full[kind]
		if values is PackedVector3Array:
			var vectors := PackedVector3Array()
			for index: int in kept:
				vectors.append(cells[ids[index]] if kind == Mesh.ARRAY_VERTEX else (values as PackedVector3Array)[index])
			result[kind] = vectors
		elif values is PackedVector2Array:
			var uvs := PackedVector2Array()
			for index: int in kept:
				uvs.append((values as PackedVector2Array)[index])
			result[kind] = uvs
		elif values is PackedColorArray:
			var colours := PackedColorArray()
			for index: int in kept:
				colours.append((values as PackedColorArray)[index])
			result[kind] = colours
		elif values is PackedFloat32Array:
			var tangents := PackedFloat32Array()
			for index: int in kept:
				for channel: int in 4:
					tangents.append((values as PackedFloat32Array)[index * 4 + channel])
			result[kind] = tangents
	return result

static func _add_surface(result: ArrayMesh, source: Mesh, surface: int, arrays: Array, material: Material) -> void:
	GpuReadback.add_surface(result, source.surface_get_primitive_type(surface), arrays)
	var target: int = result.get_surface_count() - 1
	result.surface_set_material(target, material)
	result.surface_set_name(target, source.surface_get_name(surface))
