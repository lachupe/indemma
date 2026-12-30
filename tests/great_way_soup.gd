extends RefCounted

const CELL := 4.0

var points := PackedVector3Array()
var cells: Dictionary[Vector2i, PackedInt32Array] = {}


func add(a: Vector3, b: Vector3, c: Vector3) -> void:
	var index := points.size()
	points.append(a)
	points.append(b)
	points.append(c)
	var low := a.min(b).min(c)
	var high := a.max(b).max(c)
	for i: int in range(floori(low.x / CELL), floori(high.x / CELL) + 1):
		for j: int in range(floori(low.z / CELL), floori(high.z / CELL) + 1):
			var seat := Vector2i(i, j)
			var held: PackedInt32Array = cells.get(seat, PackedInt32Array())
			held.append(index)
			cells[seat] = held


func vertical(from: Vector3, direction: Vector3) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	var held: PackedInt32Array = cells.get(Vector2i(floori(from.x / CELL), floori(from.z / CELL)), PackedInt32Array())
	for index: int in held:
		var met: Variant = Geometry3D.ray_intersects_triangle(from, direction, points[index], points[index + 1], points[index + 2])
		if met != null:
			var spot: Vector3 = met
			found.append(spot.y)
	return found


func top(from: Vector3) -> float:
	var found := -INF
	for y: float in vertical(from, Vector3.DOWN):
		found = maxf(found, y)
	return found


func blocked(from: Vector3, to: Vector3) -> bool:
	for i: int in range(0, points.size(), 3):
		var front := (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
		if front.dot(from - points[i]) > 0.0 and Geometry3D.segment_intersects_triangle(from, to, points[i], points[i + 1], points[i + 2]) != null:
			return true
	return false


func pour(mesh: ArrayMesh, xform: Transform3D) -> void:
	for surface: int in mesh.get_surface_count():
		var faces := mesh.surface_get_arrays(surface)
		var spots: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var order := PackedInt32Array()
		if faces[Mesh.ARRAY_INDEX] != null:
			order = faces[Mesh.ARRAY_INDEX]
		if order.is_empty():
			for i: int in spots.size():
				order.append(i)
		for i: int in range(0, order.size(), 3):
			add(xform * spots[order[i]], xform * spots[order[i + 1]], xform * spots[order[i + 2]])


func pour_all(from: Node, whole: Transform3D = Transform3D.IDENTITY) -> void:
	for child: Node in from.get_children():
		var place := child as Node3D
		var seat := whole * place.transform
		var instance := child as MeshInstance3D
		if instance != null:
			pour(instance.mesh as ArrayMesh, seat)
		pour_all(child, seat)
