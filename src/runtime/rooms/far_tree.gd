class_name FarTree
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")
const FAR_SIDES: int = 6
const FAR_BANDS: int = 2
const FAR_MOST_SHARE: float = 0.6
static func wanted(entry: Dictionary) -> bool:
	LapSpy.lap("far_tree:7")
	if bool(entry.get("far_copy", false)):
		LapSpy.lap("far_tree:8")
		return true
	LapSpy.lap("far_tree:9")
	return str(entry.get("pack", "")) == "naturekit" and str(entry.get("file", "")).begins_with("tree_")

static func with_far(full: Mesh) -> Mesh:
	LapSpy.lap("far_tree:12")
	var result := ArrayMesh.new()
	LapSpy.lap("far_tree:13")
	var box: AABB = full.get_aabb()
	LapSpy.lap("far_tree:14")
	var key: float = box.size.y * DrawReach.far_tree_error()
	LapSpy.lap("far_tree:15")
	for surface: int in range(full.get_surface_count()):
		LapSpy.lap("far_tree:16")
		var arrays: Array = GpuReadback.arrays(full, surface)
		LapSpy.lap("far_tree:17")
		var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		LapSpy.lap("far_tree:18")
		if arrays[Mesh.ARRAY_INDEX] == null:
			LapSpy.lap("far_tree:19")
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
		LapSpy.lap("far_tree:20")
		var lods: Dictionary = {}
		LapSpy.lap("far_tree:21")
		if full.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES:
			LapSpy.lap("far_tree:22")
			var far: PackedInt32Array = far_rings(arrays, box.get_center())
			LapSpy.lap("far_tree:23")
			if not far.is_empty() and far.size() <= (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * FAR_MOST_SHARE:
				LapSpy.lap("far_tree:24")
				lods[key] = far
		LapSpy.lap("far_tree:25")
		GpuReadback.add_surface(result, full.surface_get_primitive_type(surface), arrays, [], lods)
		LapSpy.lap("far_tree:26")
		result.surface_set_material(surface, full.surface_get_material(surface))
	LapSpy.lap("far_tree:27")
	return result

static func far_rings(arrays: Array, centre: Vector3) -> PackedInt32Array:
	LapSpy.lap("far_tree:30")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy.lap("far_tree:31")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	LapSpy.lap("far_tree:32")
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	LapSpy.lap("far_tree:33")
	if order.size() < 3:
		LapSpy.lap("far_tree:34")
		return PackedInt32Array()
	LapSpy.lap("far_tree:35")
	var winding: float = 0.0
	LapSpy.lap("far_tree:36")
	var low: float = INF
	LapSpy.lap("far_tree:37")
	var high: float = -INF
	LapSpy.lap("far_tree:38")
	var top: int = -1
	LapSpy.lap("far_tree:39")
	var bottom: int = -1
	LapSpy.lap("far_tree:40")
	for t: int in range(0, order.size() - 2, 3):
		LapSpy.lap("far_tree:41")
		var a: Vector3 = points[order[t]]
		LapSpy.lap("far_tree:42")
		var out: Vector3 = (normals as PackedVector3Array)[order[t]] if normals is PackedVector3Array else a - centre
		LapSpy.lap("far_tree:43")
		winding += signf((points[order[t + 1]] - a).cross(points[order[t + 2]] - a).dot(out))
	LapSpy.lap("far_tree:44")
	for i: int in order:
		LapSpy.lap("far_tree:45")
		if points[i].y < low:
			LapSpy.lap("far_tree:46")
			low = points[i].y
			LapSpy.lap("far_tree:47")
			bottom = i
		LapSpy.lap("far_tree:48")
		if points[i].y > high:
			LapSpy.lap("far_tree:49")
			high = points[i].y
			LapSpy.lap("far_tree:50")
			top = i
	LapSpy.lap("far_tree:51")
	var band: float = (high - low) / float(FAR_BANDS)
	LapSpy.lap("far_tree:52")
	if band <= 0.0:
		LapSpy.lap("far_tree:53")
		return PackedInt32Array()
	LapSpy.lap("far_tree:54")
	var rings: Array[PackedInt32Array] = []
	LapSpy.lap("far_tree:55")
	for level: int in range(FAR_BANDS + 1):
		LapSpy.lap("far_tree:56")
		var at: float = low + band * level
		LapSpy.lap("far_tree:57")
		var ring := PackedInt32Array()
		LapSpy.lap("far_tree:58")
		ring.resize(FAR_SIDES)
		LapSpy.lap("far_tree:59")
		ring.fill(-1)
		LapSpy.lap("far_tree:60")
		var reach := PackedFloat32Array()
		LapSpy.lap("far_tree:61")
		reach.resize(FAR_SIDES)
		LapSpy.lap("far_tree:62")
		for i: int in order:
			LapSpy.lap("far_tree:63")
			var p: Vector3 = points[i]
			LapSpy.lap("far_tree:64")
			if absf(p.y - at) > band * 0.5:
				LapSpy.lap("far_tree:65")
				continue
			LapSpy.lap("far_tree:66")
			var flat := Vector2(p.x - centre.x, p.z - centre.z)
			LapSpy.lap("far_tree:67")
			var side: int = posmod(int(floor((flat.angle() + PI) / TAU * FAR_SIDES)), FAR_SIDES)
			LapSpy.lap("far_tree:68")
			if ring[side] < 0 or flat.length() > reach[side]:
				LapSpy.lap("far_tree:69")
				ring[side] = i
				LapSpy.lap("far_tree:70")
				reach[side] = flat.length()
		LapSpy.lap("far_tree:71")
		rings.append(ring)
	LapSpy.lap("far_tree:72")
	var middle := Vector3(centre.x, (low + high) * 0.5, centre.z)
	LapSpy.lap("far_tree:73")
	var out_wound: bool = winding >= 0.0
	LapSpy.lap("far_tree:74")
	var faces: Array[int] = []
	LapSpy.lap("far_tree:75")
	for level: int in range(FAR_BANDS):
		LapSpy.lap("far_tree:76")
		for side: int in range(FAR_SIDES):
			LapSpy.lap("far_tree:77")
			var next: int = (side + 1) % FAR_SIDES
			LapSpy.lap("far_tree:78")
			_far_face(points, middle, out_wound, rings[level][side], rings[level][next], rings[level + 1][next], faces)
			LapSpy.lap("far_tree:79")
			_far_face(points, middle, out_wound, rings[level][side], rings[level + 1][next], rings[level + 1][side], faces)
	LapSpy.lap("far_tree:80")
	for side: int in range(FAR_SIDES):
		LapSpy.lap("far_tree:81")
		var next: int = (side + 1) % FAR_SIDES
		LapSpy.lap("far_tree:82")
		_far_face(points, middle, out_wound, rings[FAR_BANDS][side], rings[FAR_BANDS][next], top, faces)
		LapSpy.lap("far_tree:83")
		_far_face(points, middle, out_wound, rings[0][next], rings[0][side], bottom, faces)
	LapSpy.lap("far_tree:84")
	return PackedInt32Array(faces)

static func _far_face(points: PackedVector3Array, middle: Vector3, out_wound: bool, a: int, b: int, c: int, faces: Array[int]) -> void:
	LapSpy.lap("far_tree:87")
	if a < 0 or b < 0 or c < 0 or a == b or b == c or a == c:
		LapSpy.lap("far_tree:88")
		return
	LapSpy.lap("far_tree:89")
	var face: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	LapSpy.lap("far_tree:90")
	if face.length_squared() < 1e-12:
		LapSpy.lap("far_tree:91")
		return
	LapSpy.lap("far_tree:92")
	var outwards: bool = face.dot((points[a] + points[b] + points[c]) / 3.0 - middle) >= 0.0
	LapSpy.lap("far_tree:93")
	faces.append_array([a, b, c] if outwards == out_wound else [a, c, b])
