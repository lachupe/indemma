# tier: fast
extends "res://tests/test_support.gd"

const PIECES: Array[String] = ["lcplants_gorse_bush_a", "lcplants_gorse_bush_b", "lcplants_bramble_mound_a", "lcplants_bramble_mound_b", "lcplants_bramble_mound_c"]

var failed: bool = false

func run() -> void:
	if not NatureKit.available():
		skip("Scenery kit unavailable")
		return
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
