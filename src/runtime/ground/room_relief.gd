class_name RoomRelief
extends RefCounted

const FLOOR_INPUTS: StringName = &"floor_inputs"


static func relief_grid(arrays: Array) -> Dictionary:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return {}
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var width: int = 0
	while width < vertices.size() and vertices[width].z == vertices[0].z:
		xs.append(vertices[width].x)
		width += 1
	var row: int = 0
	while (row + 1) * width <= vertices.size():
		var z: float = vertices[row * width].z
		if row > 0 and z <= zs[row - 1]:
			break
		zs.append(z)
		for column: int in range(width):
			ys.append(vertices[row * width + column].y)
		row += 1
	return {"xs": xs, "zs": zs, "ys": ys}

static func keep_grid(mesh: ArrayMesh, arrays: Array) -> void:
	mesh.set_meta("floor_grid", relief_grid(arrays))

static func grid_height(grid: Dictionary, at: Vector2) -> float:
	var xs: PackedFloat32Array = grid.get("xs", PackedFloat32Array())
	var zs: PackedFloat32Array = grid.get("zs", PackedFloat32Array())
	var ys: PackedFloat32Array = grid.get("ys", PackedFloat32Array())
	if xs.size() < 2 or zs.size() < 2 or ys.size() != xs.size() * zs.size():
		return NAN
	var column: int = clampi(xs.bsearch(at.x, true) - 1, 0, xs.size() - 2)
	var row: int = clampi(zs.bsearch(at.y, true) - 1, 0, zs.size() - 2)
	var fx: float = clampf((at.x - xs[column]) / (xs[column + 1] - xs[column]), 0.0, 1.0)
	var fz: float = clampf((at.y - zs[row]) / (zs[row + 1] - zs[row]), 0.0, 1.0)
	var width: int = xs.size()
	var a: float = ys[row * width + column]
	var c: float = ys[(row + 1) * width + column + 1]
	if fx >= fz:
		var b: float = ys[row * width + column + 1]
		return a + fx * (b - a) + fz * (c - b)
	var d: float = ys[(row + 1) * width + column]
	return a + fz * (d - a) + fx * (c - d)

static func deferred_height(inputs: Array, at: Vector2) -> float:
	var relief: PackedFloat32Array = inputs[0]
	var holes: Array[Rect2] = []
	var listed: Array = inputs[1]
	holes.assign(listed)
	var land_edge: PackedFloat32Array = inputs[4]
	var lines: Array = GroundProducer.relief_lines(holes)
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var column: int = clampi(xs.bsearch(at.x, true) - 1, 0, xs.size() - 2)
	var row: int = clampi(zs.bsearch(at.y, true) - 1, 0, zs.size() - 2)
	var cell_xs := PackedFloat32Array([xs[column], xs[column + 1]])
	var cell_zs := PackedFloat32Array([zs[row], zs[row + 1]])
	var ys := PackedFloat32Array()
	for z: float in cell_zs:
		for x: float in cell_xs:
			ys.append(ReliefHeight.ground_height(relief, land_edge, Vector2(x, z)))
	return grid_height({"xs": cell_xs, "zs": cell_zs, "ys": ys}, at)

