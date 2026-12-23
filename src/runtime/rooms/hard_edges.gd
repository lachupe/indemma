class_name HardEdges

const SOFT_KEY := "crease"
const LINED_KEY := "lined"

static func dressed(mesh: Mesh, entry: Dictionary) -> Mesh:
	var found := mesh
	if entry.has(SOFT_KEY):
		found = creased(found, TypedRead.num(entry, SOFT_KEY))
	if entry.has(LINED_KEY):
		found = lined(found, TypedRead.num(entry, LINED_KEY))
	return found

static func creased(mesh: Mesh, degrees: float) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays := _split(GpuReadback.arrays(mesh, surface), cos(deg_to_rad(degrees)))
		GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result

static func lined(mesh: Mesh, share: float) -> ArrayMesh:
	var result := ArrayMesh.new()
	var box := mesh.get_aabb()
	var foot := box.get_center() * Vector3(1.0, 0.0, 1.0) + Vector3.UP * box.position.y
	var turn := Basis(Vector3.UP, PI)
	var under := Transform3D(turn.scaled(Vector3.ONE * share), foot - turn * foot * share)
	for surface: int in mesh.get_surface_count():
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		GpuReadback.append(tool, mesh, surface, Transform3D.IDENTITY)
		GpuReadback.append(tool, mesh, surface, under)
		GpuReadback.made(tool, result)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result

static func _split(arrays: Array, least: float) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := _corners(arrays, points.size())
	var welded := _welded(points, corners)
	var faces := PackedVector3Array()
	for at: int in range(0, corners.size(), 3):
		var a := points[corners[at]]
		faces.append((points[corners[at + 2]] - a).cross(points[corners[at + 1]] - a))
	var starts := PackedInt32Array()
	starts.resize(points.size() + 1)
	for id: int in welded:
		starts[id + 1] += 1
	for id: int in points.size():
		starts[id + 1] += starts[id]
	var filled := starts.duplicate()
	var around := PackedInt32Array()
	around.resize(corners.size())
	for corner: int in corners.size():
		var id := welded[corner]
		around[filled[id]] = floori(corner / 3.0)
		filled[id] += 1
	var from := PackedInt32Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var made: Dictionary[int, PackedInt32Array] = {}
	for corner: int in corners.size():
		var own := faces[floori(corner / 3.0)].normalized()
		if own == Vector3.ZERO:
			continue
		var sum := Vector3.ZERO
		for near: int in range(starts[welded[corner]], starts[welded[corner] + 1]):
			var face := faces[around[near]]
			if face.normalized().dot(own) >= least:
				sum += face
		var normal := sum.normalized()
		var twins: PackedInt32Array = made.get(corners[corner], PackedInt32Array())
		var index := -1
		for twin: int in twins:
			if normals[twin].is_equal_approx(normal):
				index = twin
				break
		if index < 0:
			index = from.size()
			from.append(corners[corner])
			normals.append(normal)
			twins.append(index)
			made[corners[corner]] = twins
		indices.append(index)
	return _rebuilt(arrays, from, normals, indices)

static func _corners(arrays: Array, count: int) -> PackedInt32Array:
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		return arrays[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range(count))

static func _welded(points: PackedVector3Array, corners: PackedInt32Array) -> PackedInt32Array:
	var ids: Dictionary[Vector3, int] = {}
	var welded := PackedInt32Array()
	for corner: int in corners:
		welded.append(ids.get_or_add(points[corner], ids.size()))
	return welded

static func _rebuilt(arrays: Array, from: PackedInt32Array, normals: PackedVector3Array, indices: PackedInt32Array) -> Array:
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var placed := PackedVector3Array()
	for source: int in from:
		placed.append(points[source])
	result[Mesh.ARRAY_VERTEX] = placed
	result[Mesh.ARRAY_NORMAL] = normals
	result[Mesh.ARRAY_INDEX] = indices
	for channel: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[channel] is PackedVector2Array:
			var held: PackedVector2Array = arrays[channel]
			var kept := PackedVector2Array()
			for source: int in from:
				kept.append(held[source])
			result[channel] = kept
	if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		var held: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var kept := PackedColorArray()
		for source: int in from:
			kept.append(held[source])
		result[Mesh.ARRAY_COLOR] = kept
	return result
