class_name FarLevels
extends RefCounted

const CELLS_FIRST: float = 1.0 / 64.0
const LEVELS_MOST: int = 5
const TRIANGLES_LEAST: int = 200
const KEEP_SHARE: float = 0.7
const MADE: StringName = &"far_levels"

const WITHOUT: Dictionary[StringName, String] = {
	&"not_array": "a PrimitiveMesh or another mesh class of the shape library: Godot keeps levels on an ArrayMesh only",
	&"stand_in": "a stand-in shape drawn while its model file loads (PERF.3): replaced by the model when it comes",
	&"blend_shapes": "a mesh with blend shapes: a level's triangles would not follow its shapes",
	&"nothing_won": "a mesh of the memo whose clustering keeps over KEEP_SHARE of its triangles at every level (an even sheet, loose blades)",
	&"scene": "an imported model drawn as its own scene (houses, smials, ships, bridges, weapons, bodies): it keeps the levels its import gave it",
	&"built": "geometry built in code and handed straight to the renderer (ground, cliffs, roofs, ceilings, the cave shell, a way's own pieces): its arrays are the GPU's, and reading them back is a long frame",
}

static func with_levels(mesh: Mesh, cluster: Callable = Callable()) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_script() != null or mesh.has_meta(MADE) or (mesh as ArrayMesh).get_blend_shape_count() > 0:
		return mesh
	var source := mesh as ArrayMesh
	var size: float = source.get_aabb().get_longest_axis_size()
	if size <= 0.0 or not heavy(source):
		return mesh
	FrameBudget.begin(&"kit.levels", source.resource_name)
	var surfaces: Array[Array] = []
	var levels: Array[Dictionary] = []
	var won: bool = false
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		var lods: Dictionary = {}
		if source.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES and not has_own(source, surface):
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			lods = levels_of(arrays, size, cluster)
		elif has_own(source, surface):
			lods = (source.get_meta(GpuReadback.WHOLE) as Array)[surface]
		won = won or (not lods.is_empty() and not has_own(source, surface))
		surfaces.append(arrays)
		levels.append(lods)
	if not won:
		source.set_meta(MADE, false)
		FrameBudget.end(&"kit.levels")
		return mesh
	var result := ArrayMesh.new()
	for surface: int in range(source.get_surface_count()):
		var compressed: int = source.surface_get_format(surface) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		GpuReadback.add_surface(result, source.surface_get_primitive_type(surface), surfaces[surface], [], levels[surface], compressed)
		result.surface_set_material(surface, source.surface_get_material(surface))
		result.surface_set_name(surface, source.surface_get_name(surface))
	result.resource_name = source.resource_name
	result.custom_aabb = source.custom_aabb
	result.shadow_mesh = source.shadow_mesh
	for key: StringName in source.get_meta_list():
		if key in [GpuReadback.KEPT, GpuReadback.WHOLE, GpuReadback.SURFACES]:
			continue
		var value: Variant = source.get_meta(key)
		result.set_meta(key, (value as Array).duplicate() if value is Array else (value as Dictionary).duplicate() if value is Dictionary else value)
	result.set_meta(MADE, true)
	FrameBudget.end(&"kit.levels")
	return result

static func heavy(mesh: ArrayMesh) -> bool:
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES or has_own(mesh, surface):
			continue
		var indexed: int = mesh.surface_get_array_index_len(surface)
		if (indexed if indexed > 0 else mesh.surface_get_array_len(surface)) / 3 >= TRIANGLES_LEAST:
			return true
	return false

static func without(mesh: Mesh) -> StringName:
	if mesh == null:
		return &""
	var standing: bool = mesh.get_script() != null or mesh.has_meta(KitLoad.STAND_IN)
	var array := mesh as ArrayMesh
	if array == null:
		if mesh is PrimitiveMesh:
			var arrays: Array = GpuReadback.arrays(mesh, 0)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			var corners: int = (index as PackedInt32Array).size() if index is PackedInt32Array else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if corners / 3 < TRIANGLES_LEAST:
				return &""
		return &"stand_in" if standing else &"not_array"
	if not heavy(array):
		return &""
	if standing:
		return &"stand_in"
	if array.get_blend_shape_count() > 0:
		return &"blend_shapes"
	if array.has_meta(MADE):
		return &"nothing_won"
	return &"built" if array.resource_path.is_empty() else &"scene"

static func has_own(mesh: Mesh, surface: int) -> bool:
	if not mesh.has_meta(GpuReadback.WHOLE):
		return false
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
	return surface < whole.size() and whole[surface] is Dictionary and not (whole[surface] as Dictionary).is_empty()

static func levels_of(arrays: Array, size: float, cluster: Callable) -> Dictionary:
	var levels: Dictionary = clustered(arrays, size, true, cluster)
	return levels if not levels.is_empty() else clustered(arrays, size, false, cluster)

static func clustered(arrays: Array, size: float, by_facing: bool, cluster: Callable = Callable()) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var levels: Dictionary = {}
	if index.size() / 3 < TRIANGLES_LEAST or points.is_empty():
		return levels
	var cell: float = size * CELLS_FIRST
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	if cluster.is_valid():
		return cluster.call(points, normals if normals is PackedVector3Array else PackedVector3Array(),
			index, cell, LEVELS_MOST, KEEP_SHARE, by_facing)
	var low: Vector3 = points[0]
	for point: Vector3 in points:
		low = low.min(point)
	var cells := PackedInt32Array()
	cells.resize(points.size() * 3)
	for i: int in range(points.size()):
		var at: Vector3 = (points[i] - low) / cell
		cells[i * 3] = floori(at.x)
		cells[i * 3 + 1] = floori(at.y)
		cells[i * 3 + 2] = floori(at.z)
	var faces := PackedInt32Array()
	faces.resize(points.size())
	if by_facing and normals is PackedVector3Array and (normals as PackedVector3Array).size() == points.size():
		for i: int in range(points.size()):
			faces[i] = facing((normals as PackedVector3Array)[i])
	var last: int = index.size()
	var remap := PackedInt32Array()
	remap.resize(points.size())
	for level: int in range(LEVELS_MOST):
		var first: Dictionary[int, int] = {}
		for i: int in range(points.size()):
			var key: int = (faces[i] << 60) | ((cells[i * 3] >> level) << 40) | ((cells[i * 3 + 1] >> level) << 20) | (cells[i * 3 + 2] >> level)
			var got: int = first.get(key, -1)
			if got < 0:
				first[key] = i
				remap[i] = i
			else:
				remap[i] = got
		var coarse := PackedInt32Array()
		for t: int in range(0, index.size(), 3):
			var a: int = remap[index[t]]
			var b: int = remap[index[t + 1]]
			var c: int = remap[index[t + 2]]
			if a != b and b != c and a != c:
				coarse.append(a)
				coarse.append(b)
				coarse.append(c)
		if coarse.size() < 3:
			break
		if coarse.size() <= last * KEEP_SHARE:
			levels[cell * float(1 << level)] = coarse
			last = coarse.size()
	return levels

static func facing(normal: Vector3) -> int:
	var axis: int = normal.abs().max_axis_index()
	return axis * 2 + (1 if normal[axis] < 0.0 else 0)

static func cells_of(origins: Array, size: float, parts: int = 0) -> Dictionary[Vector2i, Array]:
	var found: Dictionary[Vector2i, Array] = {}
	for k: int in range(origins.size()):
		var origin: Vector3 = origins[k]
		var cell := Vector2i(floori(origin.x / size), floori(-origin.z / size))
		if parts > 0:
			cell = Vector2i(clampi(cell.x, 0, parts - 1), clampi(cell.y, 0, parts - 1))
		if not found.has(cell):
			found[cell] = []
		found[cell].append(k)
	return found

static func bias_of(poses: Array) -> float:
	var most: float = 1.0
	for pose: Transform3D in poses:
		var scale: Vector3 = pose.basis.get_scale()
		most = maxf(most, maxf(scale.x, maxf(scale.y, scale.z)))
	return most

static func plan_of(poses: Array) -> Rect2:
	var plan := Rect2()
	var first: bool = true
	for pose: Transform3D in poses:
		var spot := Vector2(pose.origin.x, pose.origin.z)
		plan = Rect2(spot, Vector2.ZERO) if first else plan.expand(spot)
		first = false
	return plan
