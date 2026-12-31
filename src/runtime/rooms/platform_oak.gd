extends RefCounted
const LapSpy_platform_oak = preload("res://tools/lap_spy.gd")

const BushSprays = preload("res://src/runtime/rooms/bush_sprays.gd")
const PATH: String = "res://assets/props/meshy-tree-platform/Tree_Platform_Eriador.glb"
const ATLAS: String = "res://assets/props/leaf-crowns/broadleaf.png"
const WOOD: int = 0
const LEAVES: int = 1
const PARTS: StringName = &"platform_oak_parts"
const CLUSTERS: int = 121
const WOOD_TRIANGLES: int = 3369

static func build(source: Mesh, atlas: Texture2D) -> ArrayMesh:
	LapSpy_platform_oak.lap("platform_oak:13")
	if source == null or atlas == null or source.get_surface_count() != 1:
		LapSpy_platform_oak.lap("platform_oak:14")
		return null
	LapSpy_platform_oak.lap("platform_oak:15")
	var original := source.surface_get_material(0) as StandardMaterial3D
	LapSpy_platform_oak.lap("platform_oak:16")
	if original == null:
		LapSpy_platform_oak.lap("platform_oak:17")
		return null
	LapSpy_platform_oak.lap("platform_oak:18")
	var frame := source.get_aabb()
	LapSpy_platform_oak.lap("platform_oak:19")
	var wood := GpuReadback.arrays(source, 0)
	LapSpy_platform_oak.lap("platform_oak:20")
	if wood.size() != Mesh.ARRAY_MAX or not wood[Mesh.ARRAY_INDEX] is PackedInt32Array:
		LapSpy_platform_oak.lap("platform_oak:21")
		return null
	LapSpy_platform_oak.lap("platform_oak:22")
	var forks := PackedVector3Array()
	LapSpy_platform_oak.lap("platform_oak:23")
	var clusters := _separate(wood, frame.size.y, forks)
	LapSpy_platform_oak.lap("platform_oak:24")
	if forks.is_empty() or clusters.size() != CLUSTERS or (wood[Mesh.ARRAY_INDEX] as PackedInt32Array).size() != WOOD_TRIANGLES * 3:
		LapSpy_platform_oak.lap("platform_oak:25")
		return null
	LapSpy_platform_oak.lap("platform_oak:26")
	var keys := NatureMeshes.lod_keys(frame.size.y, 2)
	LapSpy_platform_oak.lap("platform_oak:27")
	var reductions := FarLevels.clustered(wood, frame.size.y, false)
	LapSpy_platform_oak.lap("platform_oak:28")
	if reductions.size() < 2:
		LapSpy_platform_oak.lap("platform_oak:29")
		return null
	LapSpy_platform_oak.lap("platform_oak:30")
	var steps := reductions.values()
	LapSpy_platform_oak.lap("platform_oak:31")
	var lower: Dictionary[float, PackedInt32Array] = {}
	LapSpy_platform_oak.lap("platform_oak:32")
	lower[keys[0]] = steps[0]
	LapSpy_platform_oak.lap("platform_oak:33")
	lower[keys[1]] = steps[mini(2, steps.size() - 1)]
	LapSpy_platform_oak.lap("platform_oak:34")
	var tree := ArrayMesh.new()
	LapSpy_platform_oak.lap("platform_oak:35")
	GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, wood, [], lower)
	LapSpy_platform_oak.lap("platform_oak:36")
	var bark := original.duplicate() as StandardMaterial3D
	LapSpy_platform_oak.lap("platform_oak:37")
	bark.resource_name = "wood"
	LapSpy_platform_oak.lap("platform_oak:38")
	bark.set_meta(PlantColours.MODEL, PlantColours.key_of(PATH))
	LapSpy_platform_oak.lap("platform_oak:39")
	tree.surface_set_material(WOOD, bark)
	LapSpy_platform_oak.lap("platform_oak:40")
	_add_crown(tree, clusters, frame, keys, forks)
	LapSpy_platform_oak.lap("platform_oak:41")
	tree.surface_set_material(LEAVES, _leaves(original, atlas))
	LapSpy_platform_oak.lap("platform_oak:42")
	tree.custom_aabb = frame
	LapSpy_platform_oak.lap("platform_oak:43")
	tree.set_meta(Palette.CANOPY_CUTOUT, true)
	LapSpy_platform_oak.lap("platform_oak:44")
	return tree

static func parts(mesh: ArrayMesh) -> Array[Mesh]:
	LapSpy_platform_oak.lap("platform_oak:47")
	var result: Array[Mesh] = []
	LapSpy_platform_oak.lap("platform_oak:48")
	if mesh == null or mesh.get_surface_count() != 2:
		LapSpy_platform_oak.lap("platform_oak:49")
		return result
	LapSpy_platform_oak.lap("platform_oak:50")
	if mesh.has_meta(PARTS):
		LapSpy_platform_oak.lap("platform_oak:51")
		result = mesh.get_meta(PARTS)
		LapSpy_platform_oak.lap("platform_oak:52")
		return result
	LapSpy_platform_oak.lap("platform_oak:53")
	for surface: int in 2:
		LapSpy_platform_oak.lap("platform_oak:54")
		var part := ArrayMesh.new()
		LapSpy_platform_oak.lap("platform_oak:55")
		GpuReadback.add_surface(part, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(mesh, surface), [], FarLevels.own_levels(mesh, surface))
		LapSpy_platform_oak.lap("platform_oak:56")
		part.surface_set_material(0, mesh.surface_get_material(surface))
		LapSpy_platform_oak.lap("platform_oak:57")
		part.custom_aabb = mesh.custom_aabb
		LapSpy_platform_oak.lap("platform_oak:58")
		if surface == LEAVES:
			LapSpy_platform_oak.lap("platform_oak:59")
			part.set_meta(Palette.CANOPY_CUTOUT, true)
		LapSpy_platform_oak.lap("platform_oak:60")
		result.append(part)
	LapSpy_platform_oak.lap("platform_oak:61")
	mesh.set_meta(PARTS, result)
	LapSpy_platform_oak.lap("platform_oak:62")
	return result

static func _separate(wood: Array, height: float, forks: PackedVector3Array) -> Array[AABB]:
	LapSpy_platform_oak.lap("platform_oak:65")
	var points: PackedVector3Array = wood[Mesh.ARRAY_VERTEX]
	LapSpy_platform_oak.lap("platform_oak:66")
	var joined := wood.duplicate()
	LapSpy_platform_oak.lap("platform_oak:67")
	var blank := PackedVector2Array()
	LapSpy_platform_oak.lap("platform_oak:68")
	blank.resize(points.size())
	LapSpy_platform_oak.lap("platform_oak:69")
	joined[Mesh.ARRAY_TEX_UV] = blank
	LapSpy_platform_oak.lap("platform_oak:70")
	var islands := FarLevels.islands_of(joined)
	LapSpy_platform_oak.lap("platform_oak:71")
	var boxes: Dictionary[int, AABB] = {}
	LapSpy_platform_oak.lap("platform_oak:72")
	for i: int in points.size():
		LapSpy_platform_oak.lap("platform_oak:73")
		var root := islands[i]
		LapSpy_platform_oak.lap("platform_oak:74")
		var box: AABB = boxes.get(root, AABB(points[i], Vector3.ZERO))
		LapSpy_platform_oak.lap("platform_oak:75")
		boxes[root] = box.expand(points[i])
	LapSpy_platform_oak.lap("platform_oak:76")
	var leafy: Dictionary[int, bool] = {}
	LapSpy_platform_oak.lap("platform_oak:77")
	var clusters: Array[AABB] = []
	LapSpy_platform_oak.lap("platform_oak:78")
	for root: int in boxes:
		LapSpy_platform_oak.lap("platform_oak:79")
		var size := boxes[root].size / height
		LapSpy_platform_oak.lap("platform_oak:80")
		if minf(size.x, size.z) > 0.032 and size.y > 0.020 and size[size.max_axis_index()] < 0.267:
			LapSpy_platform_oak.lap("platform_oak:81")
			leafy[root] = true
			LapSpy_platform_oak.lap("platform_oak:82")
			clusters.append(boxes[root])
	LapSpy_platform_oak.lap("platform_oak:83")
	for i: int in range(0, points.size(), 4):
		LapSpy_platform_oak.lap("platform_oak:84")
		if boxes[islands[i]].size.y > 0.75 * height:
			LapSpy_platform_oak.lap("platform_oak:85")
			forks.append(points[i])
	LapSpy_platform_oak.lap("platform_oak:86")
	var indices: PackedInt32Array = wood[Mesh.ARRAY_INDEX]
	LapSpy_platform_oak.lap("platform_oak:87")
	var kept := PackedInt32Array()
	LapSpy_platform_oak.lap("platform_oak:88")
	for i: int in indices:
		LapSpy_platform_oak.lap("platform_oak:89")
		if not leafy.has(islands[i]):
			LapSpy_platform_oak.lap("platform_oak:90")
			kept.append(i)
	LapSpy_platform_oak.lap("platform_oak:91")
	wood[Mesh.ARRAY_INDEX] = kept
	LapSpy_platform_oak.lap("platform_oak:92")
	return clusters

static func _leaves(original: StandardMaterial3D, atlas: Texture2D) -> StandardMaterial3D:
	LapSpy_platform_oak.lap("platform_oak:95")
	var leaves := MaterialLibrary.oak_cutout(original, atlas)
	LapSpy_platform_oak.lap("platform_oak:96")
	leaves.set_meta(Palette.CANOPY_CUTOUT, true)
	LapSpy_platform_oak.lap("platform_oak:97")
	leaves.set_meta(PlantColours.MODEL, PlantColours.key_of(PATH))
	LapSpy_platform_oak.lap("platform_oak:98")
	return leaves

static func _add_crown(tree: ArrayMesh, clusters: Array[AABB], frame: AABB, keys: Array[float], forks: PackedVector3Array) -> void:
	LapSpy_platform_oak.lap("platform_oak:101")
	var made := BushSprays.Sprays.new()
	LapSpy_platform_oak.lap("platform_oak:102")
	var rng := RandomNumberGenerator.new()
	LapSpy_platform_oak.lap("platform_oak:103")
	for box: AABB in clusters:
		LapSpy_platform_oak.lap("platform_oak:104")
		_twig(made, frame, box.get_center(), forks)
	LapSpy_platform_oak.lap("platform_oak:105")
	var mid := made.indices.duplicate()
	LapSpy_platform_oak.lap("platform_oak:106")
	var far_start := 0
	LapSpy_platform_oak.lap("platform_oak:107")
	for distant: bool in [false, true]:
		LapSpy_platform_oak.lap("platform_oak:108")
		if distant:
			LapSpy_platform_oak.lap("platform_oak:109")
			far_start = made.indices.size()
		LapSpy_platform_oak.lap("platform_oak:110")
		rng.seed = 660
		LapSpy_platform_oak.lap("platform_oak:111")
		for box: AABB in clusters:
			LapSpy_platform_oak.lap("platform_oak:112")
			var first := made.points.size()
			LapSpy_platform_oak.lap("platform_oak:113")
			_cluster(made, frame, box, rng, distant)
			LapSpy_platform_oak.lap("platform_oak:114")
			if not distant:
				LapSpy_platform_oak.lap("platform_oak:115")
				for i: int in range(first, made.points.size(), 6):
					LapSpy_platform_oak.lap("platform_oak:116")
					mid.append_array(PackedInt32Array([i, i + 1, i + 4, i + 4, i + 1, i + 5]))
	LapSpy_platform_oak.lap("platform_oak:117")
	var arrays := Array()
	LapSpy_platform_oak.lap("platform_oak:118")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_platform_oak.lap("platform_oak:119")
	arrays[Mesh.ARRAY_VERTEX] = made.points
	LapSpy_platform_oak.lap("platform_oak:120")
	arrays[Mesh.ARRAY_NORMAL] = made.normals
	LapSpy_platform_oak.lap("platform_oak:121")
	arrays[Mesh.ARRAY_TEX_UV] = made.uv
	LapSpy_platform_oak.lap("platform_oak:122")
	arrays[Mesh.ARRAY_COLOR] = made.colours
	LapSpy_platform_oak.lap("platform_oak:123")
	arrays[Mesh.ARRAY_INDEX] = made.indices.slice(0, far_start)
	LapSpy_platform_oak.lap("platform_oak:124")
	var lower: Dictionary[float, PackedInt32Array] = {}
	LapSpy_platform_oak.lap("platform_oak:125")
	lower[keys[0]] = mid
	LapSpy_platform_oak.lap("platform_oak:126")
	lower[keys[1]] = made.indices.slice(far_start)
	LapSpy_platform_oak.lap("platform_oak:127")
	GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lower)

static func _cluster(made: BushSprays.Sprays, frame: AABB, box: AABB, rng: RandomNumberGenerator, distant: bool) -> void:
	LapSpy_platform_oak.lap("platform_oak:130")
	var center := box.get_center()
	LapSpy_platform_oak.lap("platform_oak:131")
	var outward := (center - frame.get_center() - Vector3.UP * frame.size.y * 0.16).normalized()
	LapSpy_platform_oak.lap("platform_oak:132")
	var normal := (outward * 0.65 + Vector3.UP).normalized()
	LapSpy_platform_oak.lap("platform_oak:133")
	var tint := Color(rng.randf_range(0.86, 0.99), 1.0, rng.randf_range(0.80, 0.98))
	LapSpy_platform_oak.lap("platform_oak:134")
	tint = tint.darkened(rng.randf_range(0.05, 0.15) - 0.05 * outward.y)
	LapSpy_platform_oak.lap("platform_oak:135")
	var yaw := rng.randf_range(0.0, TAU)
	LapSpy_platform_oak.lap("platform_oak:136")
	var span := (box.size.x + box.size.z) * 0.5
	LapSpy_platform_oak.lap("platform_oak:137")
	for i: int in 4:
		LapSpy_platform_oak.lap("platform_oak:138")
		var angle := yaw + i * PI * 0.5 + rng.randf_range(-0.33, 0.33)
		LapSpy_platform_oak.lap("platform_oak:139")
		var dip := rng.randf_range(-0.48, 0.48) + outward.y * 0.18
		LapSpy_platform_oak.lap("platform_oak:140")
		var axis := Vector3(cos(angle) * cos(dip), sin(dip), sin(angle) * cos(dip))
		LapSpy_platform_oak.lap("platform_oak:141")
		var roll := (0.50 if i % 2 == 0 else -0.50) + rng.randf_range(-0.46, 0.46)
		LapSpy_platform_oak.lap("platform_oak:142")
		var side := axis.cross(Vector3.UP).normalized().rotated(axis, roll)
		LapSpy_platform_oak.lap("platform_oak:143")
		var length := span * rng.randf_range(0.60, 0.76) * (1.44 if distant else 1.0)
		LapSpy_platform_oak.lap("platform_oak:144")
		var across := side * length * rng.randf_range(0.82, 1.03)
		LapSpy_platform_oak.lap("platform_oak:145")
		var tile := rng.randi_range(0, 3)
		LapSpy_platform_oak.lap("platform_oak:146")
		var shade := tint.darkened(rng.randf_range(0.0, 0.09))
		LapSpy_platform_oak.lap("platform_oak:147")
		if distant and i >= 2:
			LapSpy_platform_oak.lap("platform_oak:148")
			continue
		LapSpy_platform_oak.lap("platform_oak:149")
		var base := center - axis * length * (0.46 if distant else 0.17)
		LapSpy_platform_oak.lap("platform_oak:150")
		var first := made.points.size()
		LapSpy_platform_oak.lap("platform_oak:151")
		made.row(base, across, normal, shade.darkened(0.16), tile, 0.0)
		LapSpy_platform_oak.lap("platform_oak:152")
		if not distant:
			LapSpy_platform_oak.lap("platform_oak:153")
			var bend := side.cross(axis) * length * 0.105
			LapSpy_platform_oak.lap("platform_oak:154")
			made.row(base + axis * length * 0.5 + bend, across, normal, shade, tile, 0.5)
		LapSpy_platform_oak.lap("platform_oak:155")
		made.row(base + axis * length, across, (normal + axis * 0.4).normalized(), shade, tile, 1.0)
		LapSpy_platform_oak.lap("platform_oak:156")
		made.tuck(first, frame)

static func _twig(made: BushSprays.Sprays, frame: AABB, tip: Vector3, forks: PackedVector3Array) -> void:
	LapSpy_platform_oak.lap("platform_oak:159")
	var start := forks[0]
	LapSpy_platform_oak.lap("platform_oak:160")
	var best := INF
	LapSpy_platform_oak.lap("platform_oak:161")
	for point: Vector3 in forks:
		LapSpy_platform_oak.lap("platform_oak:162")
		var gap := point.distance_squared_to(tip)
		LapSpy_platform_oak.lap("platform_oak:163")
		if gap < best:
			LapSpy_platform_oak.lap("platform_oak:164")
			best = gap
			LapSpy_platform_oak.lap("platform_oak:165")
			start = point
	LapSpy_platform_oak.lap("platform_oak:166")
	if best <= 0.000001:
		LapSpy_platform_oak.lap("platform_oak:167")
		return
	LapSpy_platform_oak.lap("platform_oak:168")
	var axis := start.direction_to(tip)
	LapSpy_platform_oak.lap("platform_oak:169")
	var across := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	LapSpy_platform_oak.lap("platform_oak:170")
	var width := frame.size.y * 0.003
	LapSpy_platform_oak.lap("platform_oak:171")
	var first := made.points.size()
	LapSpy_platform_oak.lap("platform_oak:172")
	for side: Vector3 in [across, axis.cross(across)]:
		LapSpy_platform_oak.lap("platform_oak:173")
		var index := made.points.size()
		LapSpy_platform_oak.lap("platform_oak:174")
		var normal := side.cross(axis)
		LapSpy_platform_oak.lap("platform_oak:175")
		for point: Vector3 in [start - side * width, start + side * width, tip]:
			LapSpy_platform_oak.lap("platform_oak:176")
			made.points.append(point)
			LapSpy_platform_oak.lap("platform_oak:177")
			made.normals.append(normal)
			LapSpy_platform_oak.lap("platform_oak:178")
			made.uv.append(Vector2(0.022, 0.022))
			LapSpy_platform_oak.lap("platform_oak:179")
			made.colours.append(Color(0.39, 0.31, 0.205))
		LapSpy_platform_oak.lap("platform_oak:180")
		made.indices.append_array(PackedInt32Array([index, index + 1, index + 2]))
	LapSpy_platform_oak.lap("platform_oak:181")
	made.tuck(first, frame)
