class_name FarTree
extends RefCounted
const FAR_SIDES: int = 6
const FAR_BANDS: int = 2
const FAR_MOST_SHARE: float = 0.6
static func wanted(entry: Dictionary) -> bool:
	if bool(entry.get("far_copy", false)):
		return true
	return str(entry.get("pack", "")) == "naturekit" and str(entry.get("file", "")).begins_with("tree_")

static func with_far(full: Mesh) -> Mesh:
	var result := ArrayMesh.new()
	var box: AABB = full.get_aabb()
	var key: float = box.size.y * DrawReach.far_tree_error()
	for surface: int in range(full.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(full, surface)
		var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
		var lods: Dictionary = {}
		if full.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES:
			var far: PackedInt32Array = far_rings(arrays, box.get_center())
			if not far.is_empty() and far.size() <= (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * FAR_MOST_SHARE:
				lods[key] = far
		GpuReadback.add_surface(result, full.surface_get_primitive_type(surface), arrays, [], lods)
		result.surface_set_material(surface, full.surface_get_material(surface))
	return result

static func far_rings(arrays: Array, centre: Vector3) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	if order.size() < 3:
		return PackedInt32Array()
	var winding: float = 0.0
	var low: float = INF
	var high: float = -INF
	var top: int = -1
	var bottom: int = -1
	for t: int in range(0, order.size() - 2, 3):
		var a: Vector3 = points[order[t]]
		var out: Vector3 = (normals as PackedVector3Array)[order[t]] if normals is PackedVector3Array else a - centre
		winding += signf((points[order[t + 1]] - a).cross(points[order[t + 2]] - a).dot(out))
	for i: int in order:
		if points[i].y < low:
			low = points[i].y
			bottom = i
		if points[i].y > high:
			high = points[i].y
			top = i
	var band: float = (high - low) / float(FAR_BANDS)
	if band <= 0.0:
		return PackedInt32Array()
	var rings: Array[PackedInt32Array] = []
	for level: int in range(FAR_BANDS + 1):
		var at: float = low + band * level
		var ring := PackedInt32Array()
		ring.resize(FAR_SIDES)
		ring.fill(-1)
		var reach := PackedFloat32Array()
		reach.resize(FAR_SIDES)
		for i: int in order:
			var p: Vector3 = points[i]
			if absf(p.y - at) > band * 0.5:
				continue
			var flat := Vector2(p.x - centre.x, p.z - centre.z)
			var side: int = posmod(int(floor((flat.angle() + PI) / TAU * FAR_SIDES)), FAR_SIDES)
			if ring[side] < 0 or flat.length() > reach[side]:
				ring[side] = i
				reach[side] = flat.length()
		rings.append(ring)
	var middle := Vector3(centre.x, (low + high) * 0.5, centre.z)
	var out_wound: bool = winding >= 0.0
	var faces: Array[int] = []
	for level: int in range(FAR_BANDS):
		for side: int in range(FAR_SIDES):
			var next: int = (side + 1) % FAR_SIDES
			_far_face(points, middle, out_wound, rings[level][side], rings[level][next], rings[level + 1][next], faces)
			_far_face(points, middle, out_wound, rings[level][side], rings[level + 1][next], rings[level + 1][side], faces)
	for side: int in range(FAR_SIDES):
		var next: int = (side + 1) % FAR_SIDES
		_far_face(points, middle, out_wound, rings[FAR_BANDS][side], rings[FAR_BANDS][next], top, faces)
		_far_face(points, middle, out_wound, rings[0][next], rings[0][side], bottom, faces)
	return PackedInt32Array(faces)

static func _far_face(points: PackedVector3Array, middle: Vector3, out_wound: bool, a: int, b: int, c: int, faces: Array[int]) -> void:
	if a < 0 or b < 0 or c < 0 or a == b or b == c or a == c:
		return
	var face: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	if face.length_squared() < 1e-12:
		return
	var outwards: bool = face.dot((points[a] + points[b] + points[c]) / 3.0 - middle) >= 0.0
	faces.append_array([a, b, c] if outwards == out_wound else [a, c, b])
