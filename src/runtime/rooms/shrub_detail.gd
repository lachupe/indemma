extends RefCounted
const LapSpy_shrub_detail = preload("res://tools/lap_spy.gd")

const JUNIPER: String = "Tevy_Juniper_Shrub.glb"
const HEATHER: String = "Tevy_Heather_Carpet.glb"
const BILBERRY: String = "Tevy_Bilberry_Bush.glb"
const GORSE_A: String = "Gorse_Bush_A.glb"
const GORSE_B: String = "Gorse_Bush_B.glb"
const BRAMBLE_A: String = "Bramble_Mound_A.glb"
const BRAMBLE_B: String = "Bramble_Mound_B.glb"
const BRAMBLE_C: String = "Bramble_Mound_C.glb"
const _MaterialLibrary = preload("res://src/runtime/render/material_library.gd")

static func authored_levels(glb_basename: String, near: Mesh, levels: Array[Mesh]) -> Array[Mesh]:
	LapSpy_shrub_detail.lap("shrub_detail:14")
	if near == null or levels.is_empty() or glb_basename not in [JUNIPER, HEATHER, BILBERRY]:
		LapSpy_shrub_detail.lap("shrub_detail:15")
		return levels
	LapSpy_shrub_detail.lap("shrub_detail:16")
	var footprint: AABB = near.get_aabb()
	LapSpy_shrub_detail.lap("shrub_detail:17")
	var corrected: Array[Mesh] = []
	LapSpy_shrub_detail.lap("shrub_detail:18")
	for level: Mesh in levels:
		LapSpy_shrub_detail.lap("shrub_detail:19")
		corrected.append(_fit_footprint(level, footprint))
	LapSpy_shrub_detail.lap("shrub_detail:20")
	return corrected

static func scrub(glb_basename: String, mesh: Mesh) -> Mesh:
	LapSpy_shrub_detail.lap("shrub_detail:23")
	if mesh == null:
		LapSpy_shrub_detail.lap("shrub_detail:24")
		return mesh
	LapSpy_shrub_detail.lap("shrub_detail:25")
	var strength: float = 0.0
	LapSpy_shrub_detail.lap("shrub_detail:26")
	var phase: float = 0.0
	LapSpy_shrub_detail.lap("shrub_detail:27")
	match glb_basename:
		GORSE_A:
			LapSpy_shrub_detail.lap("shrub_detail:29")
			strength = 0.009
			LapSpy_shrub_detail.lap("shrub_detail:30")
			phase = 0.35
		GORSE_B:
			LapSpy_shrub_detail.lap("shrub_detail:32")
			strength = 0.008
			LapSpy_shrub_detail.lap("shrub_detail:33")
			phase = 1.15
		BRAMBLE_A:
			LapSpy_shrub_detail.lap("shrub_detail:35")
			strength = 0.007
			LapSpy_shrub_detail.lap("shrub_detail:36")
			phase = 0.8
		BRAMBLE_B:
			LapSpy_shrub_detail.lap("shrub_detail:38")
			strength = 0.008
			LapSpy_shrub_detail.lap("shrub_detail:39")
			phase = 1.7
		BRAMBLE_C:
			LapSpy_shrub_detail.lap("shrub_detail:41")
			strength = 0.007
			LapSpy_shrub_detail.lap("shrub_detail:42")
			phase = 2.45
		_:
			LapSpy_shrub_detail.lap("shrub_detail:44")
			return mesh
	LapSpy_shrub_detail.lap("shrub_detail:45")
	return _relief(mesh, strength, phase)

static func _fit_footprint(mesh: Mesh, footprint: AABB) -> Mesh:
	LapSpy_shrub_detail.lap("shrub_detail:48")
	var source: AABB = mesh.get_aabb()
	LapSpy_shrub_detail.lap("shrub_detail:49")
	if source.size.x <= 0.0 or source.size.z <= 0.0 or footprint.size.x <= 0.0 or footprint.size.z <= 0.0:
		LapSpy_shrub_detail.lap("shrub_detail:50")
		return mesh
	LapSpy_shrub_detail.lap("shrub_detail:51")
	var stretch := Vector3(footprint.size.x / source.size.x, 1.0, footprint.size.z / source.size.z)
	LapSpy_shrub_detail.lap("shrub_detail:52")
	var offset: Vector3 = footprint.position - source.position * stretch
	LapSpy_shrub_detail.lap("shrub_detail:53")
	offset.y = 0.0
	LapSpy_shrub_detail.lap("shrub_detail:54")
	var result := ArrayMesh.new()
	LapSpy_shrub_detail.lap("shrub_detail:55")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_shrub_detail.lap("shrub_detail:56")
		var arrays: Array = GpuReadback.arrays(mesh, surface).duplicate(true)
		LapSpy_shrub_detail.lap("shrub_detail:57")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_shrub_detail.lap("shrub_detail:58")
		for index: int in range(vertices.size()):
			LapSpy_shrub_detail.lap("shrub_detail:59")
			vertices[index] = vertices[index] * stretch + offset
		LapSpy_shrub_detail.lap("shrub_detail:60")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_shrub_detail.lap("shrub_detail:61")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		LapSpy_shrub_detail.lap("shrub_detail:62")
		for index: int in range(normals.size()):
			LapSpy_shrub_detail.lap("shrub_detail:63")
			normals[index] = (normals[index] / stretch).normalized()
		LapSpy_shrub_detail.lap("shrub_detail:64")
		if not normals.is_empty():
			LapSpy_shrub_detail.lap("shrub_detail:65")
			arrays[Mesh.ARRAY_NORMAL] = normals
		LapSpy_shrub_detail.lap("shrub_detail:66")
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
		LapSpy_shrub_detail.lap("shrub_detail:67")
		for index: int in range(0, tangents.size(), 4):
			LapSpy_shrub_detail.lap("shrub_detail:68")
			var tangent := (Vector3(tangents[index], tangents[index + 1], tangents[index + 2]) * stretch).normalized()
			LapSpy_shrub_detail.lap("shrub_detail:69")
			tangents[index] = tangent.x
			LapSpy_shrub_detail.lap("shrub_detail:70")
			tangents[index + 1] = tangent.y
			LapSpy_shrub_detail.lap("shrub_detail:71")
			tangents[index + 2] = tangent.z
		LapSpy_shrub_detail.lap("shrub_detail:72")
		if not tangents.is_empty():
			LapSpy_shrub_detail.lap("shrub_detail:73")
			arrays[Mesh.ARRAY_TANGENT] = tangents
		LapSpy_shrub_detail.lap("shrub_detail:74")
		_add_surface(result, mesh, surface, arrays, mesh.surface_get_material(surface))
	LapSpy_shrub_detail.lap("shrub_detail:75")
	return result if result.get_surface_count() > 0 else mesh

static func _relief(mesh: Mesh, strength: float, phase: float) -> Mesh:
	LapSpy_shrub_detail.lap("shrub_detail:78")
	var surfaces: Array[Array] = []
	LapSpy_shrub_detail.lap("shrub_detail:79")
	var materials: Array[Material] = []
	LapSpy_shrub_detail.lap("shrub_detail:80")
	var names: Array[String] = []
	LapSpy_shrub_detail.lap("shrub_detail:81")
	var primitives: Array[int] = []
	LapSpy_shrub_detail.lap("shrub_detail:82")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_shrub_detail.lap("shrub_detail:83")
	var scale: float = maxf(bounds.size.length(), 0.001)
	LapSpy_shrub_detail.lap("shrub_detail:84")
	var anchor: Vector3 = bounds.get_center()
	LapSpy_shrub_detail.lap("shrub_detail:85")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_shrub_detail.lap("shrub_detail:86")
		var arrays: Array = GpuReadback.arrays(mesh, surface).duplicate(true)
		LapSpy_shrub_detail.lap("shrub_detail:87")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_shrub_detail.lap("shrub_detail:88")
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		LapSpy_shrub_detail.lap("shrub_detail:89")
		var material: Material = mesh.surface_get_material(surface)
		LapSpy_shrub_detail.lap("shrub_detail:90")
		var standard: StandardMaterial3D = material as StandardMaterial3D
		LapSpy_shrub_detail.lap("shrub_detail:91")
		if standard != null and colours.size() != vertices.size():
			LapSpy_shrub_detail.lap("shrub_detail:92")
			colours.resize(vertices.size())
			LapSpy_shrub_detail.lap("shrub_detail:93")
			colours.fill(Color.WHITE)
		LapSpy_shrub_detail.lap("shrub_detail:94")
		for index: int in range(vertices.size()):
			LapSpy_shrub_detail.lap("shrub_detail:95")
			var point: Vector3 = vertices[index]
			LapSpy_shrub_detail.lap("shrub_detail:96")
			var normalized: Vector3 = (point - bounds.position) / bounds.size
			LapSpy_shrub_detail.lap("shrub_detail:97")
			var wave: float = sin(normalized.x * 17.0 + normalized.y * 6.0 + phase) * cos(normalized.z * 15.0 - normalized.y * 5.0 + phase)
			LapSpy_shrub_detail.lap("shrub_detail:98")
			var ridge: float = 0.5 + 0.5 * wave
			LapSpy_shrub_detail.lap("shrub_detail:99")
			var height: float = clampf(normalized.y, 0.0, 1.0)
			LapSpy_shrub_detail.lap("shrub_detail:100")
			var root_fade: float = sin(height * PI)
			LapSpy_shrub_detail.lap("shrub_detail:101")
			var radial: Vector3 = Vector3(point.x - anchor.x, 0.0, point.z - anchor.z).normalized()
			LapSpy_shrub_detail.lap("shrub_detail:102")
			vertices[index] += (radial * 0.55 + Vector3.UP * 0.45) * wave * scale * strength * root_fade
			LapSpy_shrub_detail.lap("shrub_detail:103")
			if index < colours.size():
				LapSpy_shrub_detail.lap("shrub_detail:104")
				var warmth: Color = Color(0.9 + ridge * 0.14, 0.87 + ridge * 0.16, 0.84 + ridge * 0.18)
				LapSpy_shrub_detail.lap("shrub_detail:105")
				colours[index] = colours[index] * warmth
		LapSpy_shrub_detail.lap("shrub_detail:106")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_shrub_detail.lap("shrub_detail:107")
		var made_material: Material = material
		LapSpy_shrub_detail.lap("shrub_detail:108")
		if standard != null and not colours.is_empty():
			LapSpy_shrub_detail.lap("shrub_detail:109")
			made_material = _MaterialLibrary.vertex_coloured(standard, maxf(standard.roughness, 0.82))
			LapSpy_shrub_detail.lap("shrub_detail:110")
			arrays[Mesh.ARRAY_COLOR] = colours
		LapSpy_shrub_detail.lap("shrub_detail:111")
		surfaces.append(arrays)
		LapSpy_shrub_detail.lap("shrub_detail:112")
		materials.append(made_material)
		LapSpy_shrub_detail.lap("shrub_detail:113")
		names.append(mesh.surface_get_name(surface))
		LapSpy_shrub_detail.lap("shrub_detail:114")
		primitives.append(mesh.surface_get_primitive_type(surface))
	LapSpy_shrub_detail.lap("shrub_detail:115")
	if surfaces.is_empty():
		LapSpy_shrub_detail.lap("shrub_detail:116")
		return mesh
	LapSpy_shrub_detail.lap("shrub_detail:117")
	var levels: Array[Array] = []
	LapSpy_shrub_detail.lap("shrub_detail:118")
	var previous: Array[Array] = surfaces
	LapSpy_shrub_detail.lap("shrub_detail:119")
	for divisions: int in [12, 6]:
		LapSpy_shrub_detail.lap("shrub_detail:120")
		var parts: Array[Array] = []
		LapSpy_shrub_detail.lap("shrub_detail:121")
		for surface: int in surfaces.size():
			LapSpy_shrub_detail.lap("shrub_detail:122")
			var part := _coarse_scrub(surfaces[surface], divisions) if primitives[surface] == Mesh.PRIMITIVE_TRIANGLES else []
			LapSpy_shrub_detail.lap("shrub_detail:123")
			if part.is_empty() or _corners(part) >= _corners(previous[surface]):
				LapSpy_shrub_detail.lap("shrub_detail:124")
				parts.clear()
				LapSpy_shrub_detail.lap("shrub_detail:125")
				break
			LapSpy_shrub_detail.lap("shrub_detail:126")
			parts.append(part)
		LapSpy_shrub_detail.lap("shrub_detail:127")
		if not parts.is_empty():
			LapSpy_shrub_detail.lap("shrub_detail:128")
			levels.append(parts)
			LapSpy_shrub_detail.lap("shrub_detail:129")
			previous = parts
	LapSpy_shrub_detail.lap("shrub_detail:130")
	var keys: Array[float] = NatureMeshes.lod_keys(NatureMeshes.level_size(bounds.size), levels.size(), NatureMeshes.LEVEL_PIXELS.slice(1))
	LapSpy_shrub_detail.lap("shrub_detail:131")
	return NatureMeshes.with_lod_blocks(surfaces, levels, materials, primitives, keys, names)

static func _corners(arrays: Array) -> int:
	LapSpy_shrub_detail.lap("shrub_detail:134")
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		LapSpy_shrub_detail.lap("shrub_detail:135")
		return (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	LapSpy_shrub_detail.lap("shrub_detail:136")
	return (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()

static func _coarse_scrub(full: Array, divisions: int) -> Array:
	LapSpy_shrub_detail.lap("shrub_detail:139")
	var points: PackedVector3Array = full[Mesh.ARRAY_VERTEX]
	LapSpy_shrub_detail.lap("shrub_detail:140")
	var indices: PackedInt32Array = full[Mesh.ARRAY_INDEX] if full[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	LapSpy_shrub_detail.lap("shrub_detail:141")
	if indices.size() < FarLevels.TRIANGLES_LEAST * 3:
		LapSpy_shrub_detail.lap("shrub_detail:142")
		return []
	LapSpy_shrub_detail.lap("shrub_detail:143")
	var box := AABB(points[0], Vector3.ZERO)
	LapSpy_shrub_detail.lap("shrub_detail:144")
	for point: Vector3 in points:
		LapSpy_shrub_detail.lap("shrub_detail:145")
		box = box.expand(point)
	LapSpy_shrub_detail.lap("shrub_detail:146")
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		LapSpy_shrub_detail.lap("shrub_detail:147")
		return []
	LapSpy_shrub_detail.lap("shrub_detail:148")
	var steps: Vector3 = (box.size * (float(divisions) / box.get_longest_axis_size())).round().max(Vector3.ONE)
	LapSpy_shrub_detail.lap("shrub_detail:149")
	var cell: Vector3 = box.size / steps
	LapSpy_shrub_detail.lap("shrub_detail:150")
	var cells := PackedVector3Array()
	LapSpy_shrub_detail.lap("shrub_detail:151")
	var ids := PackedInt32Array()
	LapSpy_shrub_detail.lap("shrub_detail:152")
	var populations := PackedInt32Array()
	LapSpy_shrub_detail.lap("shrub_detail:153")
	var occupied: Dictionary[Vector3i, int] = {}
	LapSpy_shrub_detail.lap("shrub_detail:154")
	for point: Vector3 in points:
		LapSpy_shrub_detail.lap("shrub_detail:155")
		var snapped := Vector3i(((point - box.position) / cell).round())
		LapSpy_shrub_detail.lap("shrub_detail:156")
		var id: int = occupied.get(snapped, -1)
		LapSpy_shrub_detail.lap("shrub_detail:157")
		if id < 0:
			LapSpy_shrub_detail.lap("shrub_detail:158")
			id = cells.size()
			LapSpy_shrub_detail.lap("shrub_detail:159")
			occupied[snapped] = id
			LapSpy_shrub_detail.lap("shrub_detail:160")
			cells.append(point)
			LapSpy_shrub_detail.lap("shrub_detail:161")
			populations.append(1)
		else:
			LapSpy_shrub_detail.lap("shrub_detail:163")
			populations[id] += 1
			LapSpy_shrub_detail.lap("shrub_detail:164")
			cells[id] += (point - cells[id]) / float(populations[id])
		LapSpy_shrub_detail.lap("shrub_detail:165")
		ids.append(id)
	LapSpy_shrub_detail.lap("shrub_detail:166")
	for snapped: Vector3i in occupied:
		LapSpy_shrub_detail.lap("shrub_detail:167")
		var id: int = occupied[snapped]
		LapSpy_shrub_detail.lap("shrub_detail:168")
		var point: Vector3 = cells[id]
		LapSpy_shrub_detail.lap("shrub_detail:169")
		for axis: int in 3:
			LapSpy_shrub_detail.lap("shrub_detail:170")
			if snapped[axis] == 0:
				LapSpy_shrub_detail.lap("shrub_detail:171")
				point[axis] = box.position[axis]
			elif snapped[axis] == int(steps[axis]):
				LapSpy_shrub_detail.lap("shrub_detail:173")
				point[axis] = box.end[axis]
		LapSpy_shrub_detail.lap("shrub_detail:174")
		cells[id] = point
	LapSpy_shrub_detail.lap("shrub_detail:175")
	var kept := PackedInt32Array()
	LapSpy_shrub_detail.lap("shrub_detail:176")
	var corners := PackedInt32Array()
	LapSpy_shrub_detail.lap("shrub_detail:177")
	var remap := PackedInt32Array()
	LapSpy_shrub_detail.lap("shrub_detail:178")
	remap.resize(points.size())
	LapSpy_shrub_detail.lap("shrub_detail:179")
	remap.fill(-1)
	LapSpy_shrub_detail.lap("shrub_detail:180")
	var faces: Dictionary[Vector3i, bool] = {}
	LapSpy_shrub_detail.lap("shrub_detail:181")
	for at: int in range(0, indices.size(), 3):
		LapSpy_shrub_detail.lap("shrub_detail:182")
		var a: int = ids[indices[at]]
		LapSpy_shrub_detail.lap("shrub_detail:183")
		var b: int = ids[indices[at + 1]]
		LapSpy_shrub_detail.lap("shrub_detail:184")
		var c: int = ids[indices[at + 2]]
		LapSpy_shrub_detail.lap("shrub_detail:185")
		if a == b or a == c or b == c:
			LapSpy_shrub_detail.lap("shrub_detail:186")
			continue
		LapSpy_shrub_detail.lap("shrub_detail:187")
		var low: int = mini(a, mini(b, c))
		LapSpy_shrub_detail.lap("shrub_detail:188")
		var high: int = maxi(a, maxi(b, c))
		LapSpy_shrub_detail.lap("shrub_detail:189")
		var face := Vector3i(low, a + b + c - low - high, high)
		LapSpy_shrub_detail.lap("shrub_detail:190")
		if faces.has(face):
			LapSpy_shrub_detail.lap("shrub_detail:191")
			continue
		LapSpy_shrub_detail.lap("shrub_detail:192")
		var first: Vector3 = cells[a]
		LapSpy_shrub_detail.lap("shrub_detail:193")
		if (cells[b] - first).cross(cells[c] - first).is_zero_approx():
			LapSpy_shrub_detail.lap("shrub_detail:194")
			continue
		LapSpy_shrub_detail.lap("shrub_detail:195")
		faces[face] = true
		LapSpy_shrub_detail.lap("shrub_detail:196")
		for corner: int in range(at, at + 3):
			LapSpy_shrub_detail.lap("shrub_detail:197")
			var source: int = indices[corner]
			LapSpy_shrub_detail.lap("shrub_detail:198")
			if remap[source] < 0:
				LapSpy_shrub_detail.lap("shrub_detail:199")
				remap[source] = kept.size()
				LapSpy_shrub_detail.lap("shrub_detail:200")
				kept.append(source)
			LapSpy_shrub_detail.lap("shrub_detail:201")
			corners.append(remap[source])
	LapSpy_shrub_detail.lap("shrub_detail:202")
	if corners.is_empty():
		LapSpy_shrub_detail.lap("shrub_detail:203")
		return []
	LapSpy_shrub_detail.lap("shrub_detail:204")
	var result := []
	LapSpy_shrub_detail.lap("shrub_detail:205")
	result.resize(Mesh.ARRAY_MAX)
	LapSpy_shrub_detail.lap("shrub_detail:206")
	result[Mesh.ARRAY_INDEX] = corners
	LapSpy_shrub_detail.lap("shrub_detail:207")
	for kind: int in NatureMeshes.LOD_ATTRIBUTES:
		LapSpy_shrub_detail.lap("shrub_detail:208")
		var values: Variant = full[kind]
		LapSpy_shrub_detail.lap("shrub_detail:209")
		if values is PackedVector3Array:
			LapSpy_shrub_detail.lap("shrub_detail:210")
			var vectors := PackedVector3Array()
			LapSpy_shrub_detail.lap("shrub_detail:211")
			for index: int in kept:
				LapSpy_shrub_detail.lap("shrub_detail:212")
				vectors.append(cells[ids[index]] if kind == Mesh.ARRAY_VERTEX else (values as PackedVector3Array)[index])
			LapSpy_shrub_detail.lap("shrub_detail:213")
			result[kind] = vectors
		elif values is PackedVector2Array:
			LapSpy_shrub_detail.lap("shrub_detail:215")
			var uvs := PackedVector2Array()
			LapSpy_shrub_detail.lap("shrub_detail:216")
			for index: int in kept:
				LapSpy_shrub_detail.lap("shrub_detail:217")
				uvs.append((values as PackedVector2Array)[index])
			LapSpy_shrub_detail.lap("shrub_detail:218")
			result[kind] = uvs
		elif values is PackedColorArray:
			LapSpy_shrub_detail.lap("shrub_detail:220")
			var colours := PackedColorArray()
			LapSpy_shrub_detail.lap("shrub_detail:221")
			for index: int in kept:
				LapSpy_shrub_detail.lap("shrub_detail:222")
				colours.append((values as PackedColorArray)[index])
			LapSpy_shrub_detail.lap("shrub_detail:223")
			result[kind] = colours
		elif values is PackedFloat32Array:
			LapSpy_shrub_detail.lap("shrub_detail:225")
			var tangents := PackedFloat32Array()
			LapSpy_shrub_detail.lap("shrub_detail:226")
			for index: int in kept:
				LapSpy_shrub_detail.lap("shrub_detail:227")
				for channel: int in 4:
					LapSpy_shrub_detail.lap("shrub_detail:228")
					tangents.append((values as PackedFloat32Array)[index * 4 + channel])
			LapSpy_shrub_detail.lap("shrub_detail:229")
			result[kind] = tangents
	LapSpy_shrub_detail.lap("shrub_detail:230")
	return result

static func _add_surface(result: ArrayMesh, source: Mesh, surface: int, arrays: Array, material: Material) -> void:
	LapSpy_shrub_detail.lap("shrub_detail:233")
	GpuReadback.add_surface(result, source.surface_get_primitive_type(surface), arrays)
	LapSpy_shrub_detail.lap("shrub_detail:234")
	var target: int = result.get_surface_count() - 1
	LapSpy_shrub_detail.lap("shrub_detail:235")
	result.surface_set_material(target, material)
	LapSpy_shrub_detail.lap("shrub_detail:236")
	result.surface_set_name(target, source.surface_get_name(surface))
