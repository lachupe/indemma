# tier: fast
extends "res://tests/test_support.gd"

const PIECES: Array[String] = ["lcplants_gorse_bush_a", "lcplants_gorse_bush_b", "lcplants_bramble_mound_a", "lcplants_bramble_mound_b", "lcplants_bramble_mound_c"]

var failed: bool = false

func run() -> void:
	if not NatureKit.available():
		skip("Scenery kit unavailable")
		return
	for piece: String in ["tevy_heather_carpet", "tevy_bilberry_bush", "tevy_juniper_shrub"]:
		check_footprint(piece)
	for piece: String in PIECES:
		var entry := NatureKit.entry_of(piece, false)
		var path: String = ModelTextures.resolve(str(entry.get("path", "")))
		var scene := load(path) as PackedScene
		var original: Mesh = NatureMeshes.geometry_of_scene(scene)
		var scrub: Mesh = NatureMeshes.from_scene(scene, entry)
		check(original != null and scrub != null, "%s loads the installed mesh" % piece)
		if scrub == null or original == null:
			continue
		check(ModelMeshes.leveled(scrub) == scrub, "%s owns its distance levels through preload" % piece)
		check(scrub.get_surface_count() == original.get_surface_count(), "%s keeps its materials" % piece)
		for surface: int in scrub.get_surface_count():
			check_surface(piece, scrub, original, surface)
	end_test(1 if failed else 0)

func check_footprint(piece: String) -> void:
	var entry := NatureKit.entry_of(piece, false)
	var path: String = str(entry.get("path", ""))
	var near: Mesh = NatureMeshes.geometry_of(ModelTextures.resolve(path))
	var levels: Array[Mesh] = []
	for file: String in NatureMeshes.lod_paths_of(entry):
		levels.append(NatureMeshes.geometry_of(file))
	check(near != null and not levels.is_empty() and not levels.has(null), "%s has installed distance levels" % piece)
	if near == null or levels.is_empty() or levels.has(null):
		return
	var reference: AABB = near.get_aabb()
	var precision: float = reference.get_longest_axis_size() * 0.0001
	var fitted: Array[Mesh] = NatureMeshes.ShrubDetail.authored_levels(path.get_file(), near, levels)
	check(fitted.size() == levels.size(), "%s keeps each authored level" % piece)
	for index: int in fitted.size():
		var box: AABB = fitted[index].get_aabb()
		var original: AABB = levels[index].get_aabb()
		for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			check(absf(box.position[axis] - reference.position[axis]) < precision and absf(box.end[axis] - reference.end[axis]) < precision,
				"%s level %d keeps the placed footprint on axis %d" % [piece, index + 1, axis])
		check(absf(box.position.y - original.position.y) < precision and absf(box.size.y - original.size.y) < precision, "%s keeps the authored foot and height" % piece)

func check_surface(piece: String, mesh: Mesh, original: Mesh, surface: int) -> void:
	var arrays := GpuReadback.arrays(mesh, surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var source := GpuReadback.arrays(original, surface)
	var original_uvs: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	check(full == source[Mesh.ARRAY_INDEX], "%s preserves the close triangles" % piece)
	check(uvs.size() == points.size() and colours.size() == points.size(), "%s shades and textures every vertex" % piece)
	check(uvs.slice(0, original_uvs.size()) == original_uvs, "%s keeps its close UVs" % piece)
	var near_box: AABB = drawn_box(points, full)
	var levels := FarLevels.own_levels(mesh, surface)
	check(levels.size() == 2, "%s has middle and distant levels" % piece)
	var keys := levels.keys()
	keys.sort()
	var prior: int = full.size()
	var counts: Array[int] = [prior / 3]
	for key: float in keys:
		var indices: PackedInt32Array = levels[key]
		check(key > 0.0 and indices.size() > 0 and indices.size() % 3 == 0 and indices.size() < prior, "%s steps down in complete triangles" % piece)
		prior = indices.size()
		counts.append(prior / 3)
		var visible: AABB = drawn_box(points, indices)
		var tolerance: float = near_box.get_longest_axis_size() * 0.18
		check(visible.position.distance_to(near_box.position) <= tolerance and visible.end.distance_to(near_box.end) <= tolerance, "%s retains its spread" % piece)
		check(near_box.grow(0.0001).encloses(visible), "%s stays within the placement envelope" % piece)
	check(prior < full.size() / 3, "%s removes at least two thirds of the far triangles" % piece)
	print("Scrub ", piece, " triangles ", counts, " keys ", keys)

func drawn_box(points: PackedVector3Array, indices: PackedInt32Array) -> AABB:
	var box := AABB(points[indices[0]], Vector3.ZERO)
	for index: int in indices:
		box = box.expand(points[index])
	return box
