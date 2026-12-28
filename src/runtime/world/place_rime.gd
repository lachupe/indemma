extends RefCounted

const CELL: float = 0.45
const MAX_EDGE: float = 1.0
const REACH: float = 1.3
const SHADER: Shader = preload("res://src/runtime/world/shaders/rime.gdshader")

static func arrays_of(patches: Array, lift: float, ground: Callable) -> Array:
	var alphas: Dictionary[Vector2i, float] = {}
	var tints: Dictionary[Vector2i, Color] = {}
	var near: Dictionary[Vector2i, float] = {}
	for patch: Array in patches:
		var placed: Transform3D = patch[1]
		var back: Transform3D = placed.affine_inverse()
		var reach: float = 0.5 * REACH * maxf(placed.basis.x.length(), placed.basis.z.length())
		var from := Vector2i(floori((placed.origin.x - reach) / CELL), floori((placed.origin.z - reach) / CELL))
		var to := Vector2i(ceili((placed.origin.x + reach) / CELL), ceili((placed.origin.z + reach) / CELL))
		for row: int in range(from.y, to.y + 1):
			for column: int in range(from.x, to.x + 1):
				var key := Vector2i(column, row)
				var local: Vector3 = back * Vector3(column * CELL, placed.origin.y, row * CELL)
				var alpha: float = clampf(1.0 - Vector2(local.x, local.z).length() * 2.0 / REACH, 0.0, 1.0)
				if alpha > alphas.get(key, -1.0):
					alphas[key] = alpha
					tints[key] = patch[2]
					near[key] = placed.origin.y
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var vertex: Dictionary[Vector2i, int] = {}
	var read: Dictionary[Vector2i, float] = {}
	var cells: Dictionary[Vector2i, bool] = {}
	for key: Vector2i in alphas:
		if alphas[key] > 0.0:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
				cells[key + step] = true
	for cell: Vector2i in cells:
		var corners: Array[Vector2i] = [cell, cell + Vector2i(1, 0), cell + Vector2i(1, 1), cell + Vector2i(0, 1)]
		for key: Vector2i in corners:
			if not read.has(key):
				var y: float = ground.call(key.x * CELL, key.y * CELL, near.get(key, near.get(cell, NAN)))
				read[key] = y
		for triangle: Array in [[0, 1, 2], [0, 2, 3]]:
			var three: Array[Vector3] = []
			for corner: int in triangle:
				var key: Vector2i = corners[corner]
				three.append(Vector3(key.x * CELL, read[key] + lift, key.y * CELL))
			if not _short(three):
				continue
			for corner: int in triangle:
				var key: Vector2i = corners[corner]
				if not vertex.has(key):
					vertex[key] = points.size()
					points.append(Vector3(key.x * CELL, read[key] + lift, key.y * CELL))
					var tint: Color = tints.get(key, Color.WHITE)
					tint.a = alphas.get(key, 0.0)
					colours.append(tint)
				indices.append(vertex[key])
	return [points, colours, indices, _normals(points, indices)]

static func _normals(points: PackedVector3Array, indices: PackedInt32Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for k: int in range(0, indices.size(), 3):
		var face: Vector3 = (points[indices[k + 2]] - points[indices[k]]).cross(points[indices[k + 1]] - points[indices[k]])
		for side: int in range(3):
			normals[indices[k + side]] += face
	for k: int in range(normals.size()):
		normals[k] = normals[k].normalized()
	return normals

static func _short(three: Array[Vector3]) -> bool:
	for side: int in range(3):
		if not three[side].distance_to(three[(side + 1) % 3]) <= MAX_EDGE:
			return false
	return true

static func mesh_of(rooms: Array[Array]) -> ArrayMesh:
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	for room: Array in rooms:
		var first: int = points.size()
		points.append_array(room[0])
		colours.append_array(room[1])
		normals.append_array(room[3])
		for index: int in room[2]:
			indices.append(first + index)
	var mesh := ArrayMesh.new()
	if indices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func instance() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "Rime"
	DrawReach.none(made)
	made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	made.material_override = MaterialLibrary.shaded(SHADER)
	return made
