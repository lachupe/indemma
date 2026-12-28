extends RefCounted

const BushSprays = preload("res://src/runtime/rooms/bush_sprays.gd")
const PATH: String = "res://assets/props/meshy-tree-platform/Tree_Platform_Eriador.glb"
const ATLAS: String = "res://assets/props/leaf-crowns/broadleaf.png"
const WOOD: int = 0
const LEAVES: int = 1
const PARTS: StringName = &"platform_oak_parts"
const CLUSTERS: int = 121
const WOOD_TRIANGLES: int = 3369

static func build(source: Mesh, atlas: Texture2D) -> ArrayMesh:
	if source == null or atlas == null or source.get_surface_count() != 1:
		return null
	var original := source.surface_get_material(0) as StandardMaterial3D
	if original == null:
		return null
	var frame := source.get_aabb()
	var wood := GpuReadback.arrays(source, 0)
	if wood.size() != Mesh.ARRAY_MAX or not wood[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return null
	var forks := PackedVector3Array()
	var clusters := _separate(wood, frame.size.y, forks)
	if forks.is_empty() or clusters.size() != CLUSTERS or (wood[Mesh.ARRAY_INDEX] as PackedInt32Array).size() != WOOD_TRIANGLES * 3:
		return null
	var keys := NatureMeshes.lod_keys(frame.size.y, 2)
	var reductions := FarLevels.clustered(wood, frame.size.y, false)
	if reductions.size() < 2:
		return null
	var steps := reductions.values()
	var lower: Dictionary[float, PackedInt32Array] = {}
	lower[keys[0]] = steps[0]
	lower[keys[1]] = steps[mini(2, steps.size() - 1)]
	var tree := ArrayMesh.new()
	GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, wood, [], lower)
	var bark := original.duplicate() as StandardMaterial3D
	bark.resource_name = "wood"
	bark.set_meta(PlantColours.MODEL, PlantColours.key_of(PATH))
	tree.surface_set_material(WOOD, bark)
	_add_crown(tree, clusters, frame, keys, forks)
	tree.surface_set_material(LEAVES, _leaves(original, atlas))
	tree.custom_aabb = frame
	tree.set_meta(Palette.CANOPY_CUTOUT, true)
	return tree

static func parts(mesh: ArrayMesh) -> Array[Mesh]:
	var result: Array[Mesh] = []
	if mesh == null or mesh.get_surface_count() != 2:
		return result
	if mesh.has_meta(PARTS):
		result = mesh.get_meta(PARTS)
		return result
	for surface: int in 2:
		var part := ArrayMesh.new()
		GpuReadback.add_surface(part, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(mesh, surface), [], FarLevels.own_levels(mesh, surface))
		part.surface_set_material(0, mesh.surface_get_material(surface))
		part.custom_aabb = mesh.custom_aabb
		if surface == LEAVES:
			part.set_meta(Palette.CANOPY_CUTOUT, true)
		result.append(part)
	mesh.set_meta(PARTS, result)
	return result

static func _separate(wood: Array, height: float, forks: PackedVector3Array) -> Array[AABB]:
	var points: PackedVector3Array = wood[Mesh.ARRAY_VERTEX]
	var joined := wood.duplicate()
	var blank := PackedVector2Array()
	blank.resize(points.size())
	joined[Mesh.ARRAY_TEX_UV] = blank
	var islands := FarLevels.islands_of(joined)
	var boxes: Dictionary[int, AABB] = {}
	for i: int in points.size():
		var root := islands[i]
		var box: AABB = boxes.get(root, AABB(points[i], Vector3.ZERO))
		boxes[root] = box.expand(points[i])
	var leafy: Dictionary[int, bool] = {}
	var clusters: Array[AABB] = []
	for root: int in boxes:
		var size := boxes[root].size / height
		if minf(size.x, size.z) > 0.032 and size.y > 0.020 and size[size.max_axis_index()] < 0.267:
			leafy[root] = true
			clusters.append(boxes[root])
	for i: int in range(0, points.size(), 4):
		if boxes[islands[i]].size.y > 0.75 * height:
			forks.append(points[i])
	var indices: PackedInt32Array = wood[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i: int in indices:
		if not leafy.has(islands[i]):
			kept.append(i)
	wood[Mesh.ARRAY_INDEX] = kept
	return clusters

static func _leaves(original: StandardMaterial3D, atlas: Texture2D) -> StandardMaterial3D:
	var leaves := original.duplicate() as StandardMaterial3D
	leaves.resource_name = "leaves"
	leaves.albedo_texture = atlas
	leaves.albedo_color = Color.WHITE
	leaves.vertex_color_use_as_albedo = true
	leaves.vertex_color_is_srgb = true
	leaves.roughness = 0.94
	leaves.metallic_specular = 0.15
	leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.42
	leaves.set_meta(Palette.CANOPY_CUTOUT, true)
	leaves.set_meta(PlantColours.MODEL, PlantColours.key_of(PATH))
	return leaves

static func _add_crown(tree: ArrayMesh, clusters: Array[AABB], frame: AABB, keys: Array[float], forks: PackedVector3Array) -> void:
	var made := BushSprays.Sprays.new()
	var rng := RandomNumberGenerator.new()
	for box: AABB in clusters:
		_twig(made, frame, box.get_center(), forks)
	var mid := made.indices.duplicate()
	var far_start := 0
	for distant: bool in [false, true]:
		if distant:
			far_start = made.indices.size()
		rng.seed = 660
		for box: AABB in clusters:
			var first := made.points.size()
			_cluster(made, frame, box, rng, distant)
			if not distant:
				for i: int in range(first, made.points.size(), 6):
					mid.append_array(PackedInt32Array([i, i + 1, i + 4, i + 4, i + 1, i + 5]))
	var arrays := Array()
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = made.points
	arrays[Mesh.ARRAY_NORMAL] = made.normals
	arrays[Mesh.ARRAY_TEX_UV] = made.uv
	arrays[Mesh.ARRAY_COLOR] = made.colours
	arrays[Mesh.ARRAY_INDEX] = made.indices.slice(0, far_start)
	var lower: Dictionary[float, PackedInt32Array] = {}
	lower[keys[0]] = mid
	lower[keys[1]] = made.indices.slice(far_start)
	GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lower)

static func _cluster(made: BushSprays.Sprays, frame: AABB, box: AABB, rng: RandomNumberGenerator, distant: bool) -> void:
	var center := box.get_center()
	var outward := (center - frame.get_center() - Vector3.UP * frame.size.y * 0.16).normalized()
	var normal := (outward * 0.65 + Vector3.UP).normalized()
	var tint := Color(rng.randf_range(0.86, 0.99), 1.0, rng.randf_range(0.80, 0.98))
	tint = tint.darkened(rng.randf_range(0.05, 0.15) - 0.05 * outward.y)
	var yaw := rng.randf_range(0.0, TAU)
	var span := (box.size.x + box.size.z) * 0.5
	for i: int in 4:
		var angle := yaw + i * PI * 0.5 + rng.randf_range(-0.33, 0.33)
		var dip := rng.randf_range(-0.48, 0.48) + outward.y * 0.18
		var axis := Vector3(cos(angle) * cos(dip), sin(dip), sin(angle) * cos(dip))
		var roll := (0.50 if i % 2 == 0 else -0.50) + rng.randf_range(-0.46, 0.46)
		var side := axis.cross(Vector3.UP).normalized().rotated(axis, roll)
		var length := span * rng.randf_range(0.60, 0.76) * (1.44 if distant else 1.0)
		var across := side * length * rng.randf_range(0.82, 1.03)
		var tile := rng.randi_range(0, 3)
		var shade := tint.darkened(rng.randf_range(0.0, 0.09))
		if distant and i >= 2:
			continue
		var base := center - axis * length * (0.46 if distant else 0.17)
		var first := made.points.size()
		made.row(base, across, normal, shade.darkened(0.16), tile, 0.0)
		if not distant:
			var bend := side.cross(axis) * length * 0.105
			made.row(base + axis * length * 0.5 + bend, across, normal, shade, tile, 0.5)
		made.row(base + axis * length, across, (normal + axis * 0.4).normalized(), shade, tile, 1.0)
		made.tuck(first, frame)

static func _twig(made: BushSprays.Sprays, frame: AABB, tip: Vector3, forks: PackedVector3Array) -> void:
	var start := forks[0]
	var best := INF
	for point: Vector3 in forks:
		var gap := point.distance_squared_to(tip)
		if gap < best:
			best = gap
			start = point
	if best <= 0.000001:
		return
	var axis := start.direction_to(tip)
	var across := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	var width := frame.size.y * 0.003
	var first := made.points.size()
	for side: Vector3 in [across, axis.cross(across)]:
		var index := made.points.size()
		var normal := side.cross(axis)
		for point: Vector3 in [start - side * width, start + side * width, tip]:
			made.points.append(point)
			made.normals.append(normal)
			made.uv.append(Vector2(0.022, 0.022))
			made.colours.append(Color(0.39, 0.31, 0.205))
		made.indices.append_array(PackedInt32Array([index, index + 1, index + 2]))
	made.tuck(first, frame)
