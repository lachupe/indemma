class_name GroundProducer
extends RefCounted

const LAND: String = "ground|land"
const WATER: String = "ground|water"
const KEYS: PackedStringArray = [LAND, WATER]
const LIFT_SHADE: float = 0.35
const CREASE: float = 0.9999
const ROUND_SIDES: int = 32
const INPUTS: StringName = &"inputs"

static func produce(sink: RoomSink, key: String, input: Dictionary) -> Dictionary:
	var record: Dictionary = {"params": input.get("params", {}), "hidden": bool(input.get("hidden", false)),
		"transform": Transform3D(Basis.from_scale(input.get("scale", Vector3.ONE)), Vector3(0.0, float(input.get("lift", 0.0)), 0.0)),
		"relief": input.has("relief")}
	var arrays: Array = [] if input.has("relief") else flat_arrays(input.get("rectangles", []), float(input.get("height", 0.0)),
		input.get("round_holes", []))
	var batch: Dictionary = sink.add(RoomSink.GROUND, key, arrays, record)
	if input.has("relief"):
		var holes: Array[Rect2] = []
		holes.assign(input.get("holes", []))
		batch[INPUTS] = [input["relief"], holes, 0.0, input.get("raises", PackedFloat32Array()), input.get("edge", PackedFloat32Array()),
			input.get("round_holes", [])]
	return batch

static func complete(batch: Dictionary) -> void:
	if RoomSink.whole(batch) or not batch.has(INPUTS):
		return
	var inputs: Array = batch[INPUTS]
	batch["arrays"] = relief_arrays(inputs[0], inputs[1], inputs[2], inputs[3], inputs[4], inputs[5])

static func flat_arrays(rectangles: Array, height: float, round_holes: Array = []) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for rectangle: Rect2 in rectangles:
		var at: int = vertices.size()
		vertices.append_array(PackedVector3Array([Vector3(rectangle.position.x, height, rectangle.position.y),
			Vector3(rectangle.end.x, height, rectangle.position.y), Vector3(rectangle.end.x, height, rectangle.end.y),
			Vector3(rectangle.position.x, height, rectangle.end.y)]))
		for k: int in range(4):
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))
	for point: Vector2 in round_corners(round_holes, vertices.size(), indices):
		vertices.append(Vector3(point.x, height, point.y))
		normals.append(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

static func round_corners(round_holes: Array, first: int, indices: PackedInt32Array, xs := PackedFloat32Array(),
		zs := PackedFloat32Array()) -> PackedVector2Array:
	var points := PackedVector2Array()
	var quarter: int = ROUND_SIDES / 4
	var floor_bounds := Rect2(-8.0, -8.0, 16.0, 16.0)
	for hole: Rect2 in round_holes:
		if not hole.has_area() or not floor_bounds.encloses(hole):
			continue
		var c: Vector2 = hole.get_center()
		var half: Vector2 = hole.size * 0.5
		var corners: Array[Vector2] = [hole.end, Vector2(hole.position.x, hole.end.y), hole.position, Vector2(hole.end.x, hole.position.y)]
		var ends: Array[Vector2] = [Vector2(hole.end.x, c.y), Vector2(c.x, hole.end.y), Vector2(hole.position.x, c.y), Vector2(c.x, hole.position.y)]
		for q: int in range(4):
			var arc := PackedVector2Array([ends[q]])
			for k: int in range(1, quarter):
				var angle: float = TAU * float(q * quarter + k) / float(ROUND_SIDES)
				arc.append(c + Vector2(cos(angle), sin(angle)) * half)
			arc.append(ends[(q + 1) % 4])
			var corner: int = first + points.size()
			points.append(corners[q])
			points.append_array(arc)
			for k: int in range(1, quarter - 1):
				indices.append_array(PackedInt32Array([corner, corner + 2 + k, corner + 1 + k]))
			for side: Array in [[0, 1, false], [quarter, quarter - 1, true]]:
				var last: int = corner
				for split: Vector2 in splits(corners[q], arc[side[0]], xs, zs) + PackedVector2Array([arc[side[0]]]):
					var next: int = first + points.size()
					if split == arc[side[0]]:
						next = corner + 1 + int(side[0])
					else:
						points.append(split)
					indices.append_array(PackedInt32Array([last, next, corner + 1 + int(side[1])]) if side[2]
						else PackedInt32Array([last, corner + 1 + int(side[1]), next]))
					last = next
	return points

static func splits(from: Vector2, to: Vector2, xs: PackedFloat32Array, zs: PackedFloat32Array) -> PackedVector2Array:
	var found := PackedVector2Array()
	var axis: int = Vector2.AXIS_Y if from.x == to.x else Vector2.AXIS_X
	for line: float in zs if axis == Vector2.AXIS_Y else xs:
		if line > minf(from[axis], to[axis]) and line < maxf(from[axis], to[axis]):
			var at: Vector2 = from
			at[axis] = line
			found.append(at)
	if from[axis] > to[axis]:
		found.reverse()
	return found

static func height_on_lines(relief: PackedFloat32Array, land_edge: PackedFloat32Array, point: Vector2, xs: PackedFloat32Array,
		zs: PackedFloat32Array) -> float:
	for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		var across: PackedFloat32Array = xs if axis == Vector2.AXIS_X else zs
		var along: PackedFloat32Array = zs if axis == Vector2.AXIS_X else xs
		if not across.has(point[axis]):
			continue
		var after: int = clampi(along.bsearch(point[1 - axis]), 1, along.size() - 1)
		var a: Vector2 = point
		var b: Vector2 = point
		a[1 - axis] = along[after - 1]
		b[1 - axis] = along[after]
		return lerpf(GroundHeight.room_ground_at(relief, land_edge, a), GroundHeight.room_ground_at(relief, land_edge, b),
			inverse_lerp(along[after - 1], along[after], point[1 - axis]))
	return GroundHeight.room_ground_at(relief, land_edge, point)

static func relief_normal(relief: PackedFloat32Array, land_edge: PackedFloat32Array, point: Vector2) -> Vector3:
	return Vector3(GroundHeight.room_ground_at(relief, land_edge, point - Vector2(ReliefMaths.RELIEF_STEP, 0.0))
		- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(ReliefMaths.RELIEF_STEP, 0.0)), 2.0 * ReliefMaths.RELIEF_STEP,
		GroundHeight.room_ground_at(relief, land_edge, point - Vector2(0.0, ReliefMaths.RELIEF_STEP))
		- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(0.0, ReliefMaths.RELIEF_STEP))).normalized()

static func raise_shade(standing: float, raises: PackedFloat32Array, local: Vector2) -> float:
	return (standing + (GroundHeight.raised_lift_at(raises, local) if raises.size() == 9 else 0.0)) * LIFT_SHADE

static func sharpen(vertices: PackedVector3Array, normals: PackedVector3Array, shades: PackedVector2Array,
		indices: PackedInt32Array) -> void:
	for at: int in range(0, indices.size(), 3):
		var a: int = indices[at]
		var b: int = indices[at + 1]
		var c: int = indices[at + 2]
		var normal: Vector3 = (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a]).normalized()
		if minf(normals[a].dot(normal), minf(normals[b].dot(normal), normals[c].dot(normal))) > CREASE:
			continue
		for k: int in range(3):
			var corner: int = indices[at + k]
			indices[at + k] = vertices.size()
			vertices.append(vertices[corner])
			normals.append(normal)
			if not shades.is_empty():
				shades.append(shades[corner])

static func relief_arrays(relief: PackedFloat32Array, holes: Array[Rect2], drop: float, raises: PackedFloat32Array,
		land_edge: PackedFloat32Array, round_holes: Array = []) -> Array:
	var lines: Array = ReliefMaths.relief_lines(holes)
	var cuts: Array[Rect2] = lines[2]
	var cut: bool = not cuts.is_empty()
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var count: int = int(round(Grid.SIZE / ReliefMaths.RELIEF_STEP)) + 1
	var lifted: bool = relief.size() >= ReliefMaths.LIFT_AT + 9
	var eased: bool = not land_edge.is_empty()
	var standing: float = relief[ReliefMaths.LIFT_AT + 9] if relief.size() > ReliefMaths.LIFT_AT + 9 else 0.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var shades := PackedVector2Array()
	var indices := PackedInt32Array()
	var ring: int = count + 2
	var heights := PackedFloat32Array()
	if not cut:
		heights.resize(ring * ring)
		for row: int in range(ring):
			for column: int in range(ring):
				heights[row * ring + column] = GroundHeight.room_ground_at(relief, land_edge,
					Vector2(-8.0 + (column - 1) * ReliefMaths.RELIEF_STEP, -8.0 + (row - 1) * ReliefMaths.RELIEF_STEP))
	for row: int in range(zs.size()):
		for column: int in range(xs.size()):
			var point := Vector2(xs[column], zs[row])
			var height: float
			if not cut:
				var at: int = (row + 1) * ring + column + 1
				height = heights[at]
				normals.append(Vector3(heights[at - 1] - heights[at + 1], 2.0 * ReliefMaths.RELIEF_STEP,
					heights[at - ring] - heights[at + ring]).normalized())
			else:
				height = GroundHeight.room_ground_at(relief, land_edge, point)
				normals.append(relief_normal(relief, land_edge, point))
			vertices.append(Vector3(point.x, height, point.y))
			if lifted:
				shades.append(Vector2(height - GroundHeight.room_lift_at(relief, point) + raise_shade(standing, raises, point), 0.0))
			elif eased:
				shades.append(Vector2(GroundHeight.room_relief_at(relief, point), 0.0))
	var width: int = xs.size()
	for row: int in range(zs.size() - 1):
		for column: int in range(width - 1):
			var centre := Vector2((xs[column] + xs[column + 1]) * 0.5, (zs[row] + zs[row + 1]) * 0.5)
			var open: bool = false
			for hole: Rect2 in cuts:
				open = open or hole.has_point(centre)
			if open:
				continue
			var a: int = row * width + column
			var b: int = a + 1
			var c: int = a + width + 1
			var d: int = a + width
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	for point: Vector2 in round_corners(round_holes, vertices.size(), indices, xs, zs):
		var height: float = height_on_lines(relief, land_edge, point, xs, zs)
		vertices.append(Vector3(point.x, height, point.y))
		normals.append(relief_normal(relief, land_edge, point))
		if lifted:
			shades.append(Vector2(height - GroundHeight.room_lift_at(relief, point) + raise_shade(standing, raises, point), 0.0))
		elif eased:
			shades.append(Vector2(GroundHeight.room_relief_at(relief, point), 0.0))
	if ReliefMaths.built_floor(relief):
		sharpen(vertices, normals, shades, indices)
	if drop > 0.0:
		var laid: int = vertices.size()
		for index: int in range(laid):
			vertices.append(vertices[index] - Vector3(0.0, drop, 0.0))
			normals.append(normals[index])
			if lifted or eased:
				shades.append(shades[index])
		var faces: int = indices.size()
		for index: int in range(faces):
			indices.append(indices[index] + laid)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	if lifted or eased:
		arrays[Mesh.ARRAY_TEX_UV2] = shades
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
