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

class Deferred:
	extends RefCounted

	var relief: PackedFloat32Array
	var land_edge: PackedFloat32Array
	var xs: PackedFloat32Array
	var zs: PackedFloat32Array
	var corners := PackedFloat32Array()
	var worked_out: int = 0
	var _lock := Mutex.new()

	func _init(inputs: Array) -> void:
		relief = inputs[0]
		land_edge = inputs[4]
		var holes: Array[Rect2] = []
		var listed: Array = inputs[1]
		holes.assign(listed)
		var lines: Array = ReliefMaths.relief_lines(holes)
		xs = lines[0]
		zs = lines[1]
		corners.resize(xs.size() * zs.size())
		corners.fill(NAN)

	func corner(column: int, row: int) -> float:
		var key: int = row * xs.size() + column
		if is_nan(corners[key]):
			corners[key] = ReliefHeight.ground_height(relief, land_edge, Vector2(xs[column], zs[row]))
			worked_out += 1
		return corners[key]

	func height(at: Vector2) -> float:
		var column: int = RoomRelief.line_before(xs, at.x)
		var row: int = RoomRelief.line_before(zs, at.y)
		_lock.lock()
		var a: float = corner(column, row)
		var b: float = corner(column + 1, row)
		var d: float = corner(column, row + 1)
		var c: float = corner(column + 1, row + 1)
		_lock.unlock()
		return RoomRelief.cell_height(a, b, c, d, RoomRelief.share(xs, column, at.x), RoomRelief.share(zs, row, at.y))

static func line_before(lines: PackedFloat32Array, at: float) -> int:
	return clampi(lines.bsearch(at, true) - 1, 0, lines.size() - 2)

static func share(lines: PackedFloat32Array, line: int, at: float) -> float:
	return clampf((at - lines[line]) / (lines[line + 1] - lines[line]), 0.0, 1.0)

static func cell_height(a: float, b: float, c: float, d: float, fx: float, fz: float) -> float:
	return a + fx * (b - a) + fz * (c - b) if fx >= fz else a + fz * (d - a) + fx * (c - d)

static func grid_height(grid: Dictionary, at: Vector2) -> float:
	var xs: PackedFloat32Array = grid.get("xs", PackedFloat32Array())
	var zs: PackedFloat32Array = grid.get("zs", PackedFloat32Array())
	var ys: PackedFloat32Array = grid.get("ys", PackedFloat32Array())
	if xs.size() < 2 or zs.size() < 2 or ys.size() != xs.size() * zs.size():
		return NAN
	var column: int = line_before(xs, at.x)
	var row: int = line_before(zs, at.y)
	var near: int = row * xs.size() + column
	var far: int = near + xs.size()
	return cell_height(ys[near], ys[near + 1], ys[far + 1], ys[far], share(xs, column, at.x), share(zs, row, at.y))

static func deferred_height(inputs: Array, at: Vector2) -> float:
	return Deferred.new(inputs).height(at)
