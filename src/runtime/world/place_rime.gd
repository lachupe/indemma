extends RefCounted

const CELL: float = 0.55
const MAX_EDGE: float = 1.2
const REACH: float = 1.8
const READS_A_LOOK: int = 16
const HOLLOW_SPAN: int = 2
const HOLLOW_GAIN: float = 3.0
const SHADER: Shader = preload("res://src/runtime/world/shaders/rime.gdshader")

var _strength: float
var _alphas: Dictionary[Vector2i, float] = {}
var _near: Dictionary[Vector2i, float] = {}
var _cells: Dictionary[Vector2i, bool] = {}
var _heights: Dictionary[Vector2i, float] = {}
var _unread: Array[Vector2i] = []
var _read: int = 0

func _init(patches: Array, strength: float) -> void:
	_strength = strength
	for patch: Array in patches:
		_lay(patch[1])
	var wanted: Dictionary[Vector2i, float] = {}
	for key: Vector2i in _alphas:
		if _alphas[key] <= 0.0:
			continue
		for back: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var cell: Vector2i = key - back
			_cells[cell] = true
			for corner: Vector2i in corners_of(cell):
				wanted[corner] = _near.get(corner, _near.get(key, 0.0))
	for key: Vector2i in wanted:
		_near[key] = wanted[key]
		_unread.append(key)

func _lay(placed: Transform3D) -> void:
	var back: Transform3D = placed.affine_inverse()
	var reach: float = 0.5 * REACH * maxf(placed.basis.x.length(), placed.basis.z.length())
	var from := Vector2i(floori((placed.origin.x - reach) / CELL), floori((placed.origin.z - reach) / CELL))
	var to := Vector2i(ceili((placed.origin.x + reach) / CELL), ceili((placed.origin.z + reach) / CELL))
	for row: int in range(from.y, to.y + 1):
		for column: int in range(from.x, to.x + 1):
			var key := Vector2i(column, row)
			var local: Vector3 = back * Vector3(column * CELL, placed.origin.y, row * CELL)
			var alpha: float = clampf(1.0 - Vector2(local.x, local.z).length() * 2.0 / REACH, 0.0, 1.0)
			if alpha > _alphas.get(key, -1.0):
				_alphas[key] = alpha
				_near[key] = placed.origin.y

static func corners_of(cell: Vector2i) -> Array[Vector2i]:
	return [cell, cell + Vector2i(1, 0), cell + Vector2i(1, 1), cell + Vector2i(0, 1)]

func read(ground: Callable, until: int) -> bool:
	while _read < _unread.size():
		var key: Vector2i = _unread[_read]
		_heights[key] = ground.call(key.x * CELL, key.y * CELL, _near[key])
		_read += 1
		if _read % READS_A_LOOK == 0 and Time.get_ticks_usec() >= until:
			break
	return read_whole()

func read_whole() -> bool:
	return _read >= _unread.size()

func arrays(lift: float) -> Array:
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var vertex: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in _cells:
		var corners: Array[Vector2i] = corners_of(cell)
		for triangle: Array in [[0, 1, 2], [0, 2, 3]]:
			var three: Array[Vector3] = []
			for side: int in triangle:
				var key: Vector2i = corners[side]
				three.append(Vector3(key.x * CELL, _heights[key] + lift, key.y * CELL))
			if not _short(three):
				continue
			for side: int in range(3):
				var key: Vector2i = corners[triangle[side]]
				if not vertex.has(key):
					vertex[key] = points.size()
					points.append(three[side])
					colours.append(Color(_hollow(key), _strength, 0.0, _alphas.get(key, 0.0)))
				indices.append(vertex[key])
	return [points, colours, indices, _normals(points, indices)]

func _hollow(key: Vector2i) -> float:
	var sum: float = 0.0
	var count: int = 0
	for step: Vector2i in [Vector2i(HOLLOW_SPAN, 0), Vector2i(-HOLLOW_SPAN, 0), Vector2i(0, HOLLOW_SPAN), Vector2i(0, -HOLLOW_SPAN)]:
		var y: float = _heights.get(key + step, NAN)
		if not is_nan(y) and absf(y - _heights[key]) < MAX_EDGE:
			sum += y
			count += 1
	return 0.5 if count == 0 else clampf(0.5 + (sum / count - _heights[key]) * HOLLOW_GAIN, 0.0, 1.0)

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
	var arrays_in: Array = []
	arrays_in.resize(Mesh.ARRAY_MAX)
	arrays_in[Mesh.ARRAY_VERTEX] = points
	arrays_in[Mesh.ARRAY_NORMAL] = normals
	arrays_in[Mesh.ARRAY_COLOR] = colours
	arrays_in[Mesh.ARRAY_INDEX] = indices
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays_in)
	return mesh

static func instance() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "Rime"
	DrawReach.none(made)
	made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	made.material_override = MaterialLibrary.shaded(SHADER)
	return made
