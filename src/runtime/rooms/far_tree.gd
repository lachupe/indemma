class_name FarTree
extends RefCounted
## A classic tree's cheap far copy (FEAT.300): where the tree stands a few pixels tall Godot draws each surface as a few
## rings laid through its own vertices (far_rings()), some 50 triangles, instead of the whole (60 to 460). No vertex is added,
## so what reads the tree's arrays again (its trunk, crown, leaves) reads them as before; the same material (no alpha), and
## a MultiMesh (a room's batch, a filler chunk) takes the level by its box as a single mesh does. Keyed FAR_TREE_ERROR of
## the tree's height, the share of it one pixel may stand for (mesh_lod_threshold): a tree some 12 pixels tall or less.
const FAR_TREE_ERROR: float = 0.08
## The rings: how many sides each has and how many bands lie between them.
const FAR_SIDES: int = 6
const FAR_BANDS: int = 2
## A far copy is kept only where it has at most this share of the surface's triangles.
const FAR_MOST_SHARE: float = 0.6
## Whether a piece of `entry` (NatureKit.entry_of()) gets a far copy: the classic trees (the naturekit pack's tree models) and
## an imported piece whose catalogue item says `far_copy: true` (FEAT.321). Not set for the 12 and 20 m test trees yet: their ring
## copy drew dark wedges at play height (the rings are laid for a 1 to 2 unit tree, FAR_TREE_ERROR), so they use FarLevels only.
static func wanted(entry: Dictionary) -> bool:
	if bool(entry.get("far_copy", false)):
		return true
	return str(entry.get("pack", "")) == "naturekit" and str(entry.get("file", "")).begins_with("tree_")

static func with_far(full: Mesh) -> Mesh:
	var result := ArrayMesh.new()
	var box: AABB = full.get_aabb()
	var key: float = box.size.y * FAR_TREE_ERROR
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

## The triangles (indices into the surface's own vertices) of a far copy of a tree's surface `arrays` round the upright axis
## through `centre`: FAR_BANDS + 1 rings of FAR_SIDES, each side the vertex farthest from the axis in its sector near the
## ring's height, joined band by band and capped at the highest and the lowest vertex, each triangle wound as the surface's
## own face outwards. Empty where the surface is too small to ring.
static func far_rings(arrays: Array, centre: Vector3) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	if order.size() < 3:
		return PackedInt32Array()
	# Which winding the surface's faces take outwards: by its triangles against their normals (or the axis, without).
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

## Appends to `faces` the triangle a, b, c of `points` wound so that it faces away from `middle` as the surface's own do
## (`out_wound`: a face whose b - a cross c - a points out), none where it has a missing or repeated corner or no area.
static func _far_face(points: PackedVector3Array, middle: Vector3, out_wound: bool, a: int, b: int, c: int, faces: Array[int]) -> void:
	if a < 0 or b < 0 or c < 0 or a == b or b == c or a == c:
		return
	var face: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	if face.length_squared() < 1e-12:
		return
	var outwards: bool = face.dot((points[a] + points[b] + points[c]) / 3.0 - middle) >= 0.0
	faces.append_array([a, b, c] if outwards == out_wound else [a, c, b])
