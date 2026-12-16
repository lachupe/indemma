# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	check_native()
	check_memo_entries()
	check_once()
	check_no_read_back()
	check_mirrored()
	check_imported_copy()
	check_kinds()
	end_test(1 if failed else 0)

func sheet(offset: float = 0.0) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var side: int = 41
	for row: int in range(side):
		for column: int in range(side):
			points.append(Vector3(offset + column * 0.1, 0.02 * sin(column * 0.7) * cos(row * 0.5), row * 0.1))
			normals.append(Vector3.UP)
	for row: int in range(side - 1):
		for column: int in range(side - 1):
			var a: int = row * side + column
			index.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var made := ArrayMesh.new()
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

func bare_arrays(triangles: int) -> Array:
	var points := PackedVector3Array([Vector3.ZERO, Vector3(4.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0)])
	var index := PackedInt32Array()
	for at: int in range(triangles):
		index.append_array([0, 1, 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays

func bare(triangles: int) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare_arrays(triangles))
	return made

func levelled(mesh: Mesh) -> bool:
	return mesh is ArrayMesh and FarLevels.has_own(mesh, 0) and not FarLevels.heavy(mesh as ArrayMesh)

func check_memo_entries() -> void:
	var source: ArrayMesh = sheet()
	var whole: Array = GpuReadback.arrays(source, 0)
	var of: Mesh = ModelMeshes.of("model_levels_smoke|of", func() -> Mesh: return source)
	check(levelled(of), "ModelMeshes.of() hands out a heavy mesh with levels")
	var near: Array = GpuReadback.arrays(of, 0)
	check(near[Mesh.ARRAY_VERTEX] == whole[Mesh.ARRAY_VERTEX] and near[Mesh.ARRAY_INDEX] == whole[Mesh.ARRAY_INDEX],
		"up close the memo's mesh is the maker's own: the same vertices and triangles")
	check(is_same(ModelMeshes.of("model_levels_smoke|of", func() -> Mesh: return sheet()), of), "asked again, the same mesh")
	var cache: Dictionary = {}
	var kept: Mesh = ModelMeshes.keep(cache, "one", func() -> Mesh: return sheet())
	check(levelled(kept) and is_same(cache["one"], kept), "ModelMeshes.keep() keeps a heavy mesh with levels")
	var list: Array = ModelMeshes.keep(cache, "many", func() -> Array: return [sheet(), null, 3.0, sheet(1.0)])
	check(levelled(list[0]) and levelled(list[3]) and list[1] == null and is_equal_approx(float(list[2]), 3.0),
		"ModelMeshes.keep() gives each mesh of a list its levels and leaves the rest")
	var derived: Mesh = ModelMeshes.derived(of, func() -> Mesh: return sheet(2.0))
	check(levelled(derived), "ModelMeshes.derived() gives a new copy its levels")
	var copied: Mesh = ModelMeshes.derived(of, func() -> Mesh: return GpuReadback.copy(of))
	check(levelled(copied) and not is_same(copied, of), "a copy made with GpuReadback.copy() carries its source's levels")
	check(is_same(ModelMeshes.leveled(copied), copied), "and is not given them again")
	var adopted: ArrayMesh = sheet(3.0)
	check(ModelMeshes.adopt("model_levels_smoke|adopted", adopted) and levelled(ModelMeshes.found("model_levels_smoke|adopted")),
		"a mesh a worker hands over is kept with levels")
	var standing: ArrayMesh = sheet(4.0)
	standing.set_meta(KitLoad.STAND_IN, "res://none.glb")
	check(is_same(ModelMeshes.leveled(standing), standing), "a mesh made of a stand-in gets no levels: its model replaces it")
	ModelMeshes.forget("model_levels_smoke|")

func check_once() -> void:
	var first: Mesh = ModelMeshes.of("model_levels_smoke|first", func() -> Mesh: return sheet())
	var second: Mesh = ModelMeshes.of("model_levels_smoke|second", func() -> Mesh: return first)
	check(is_same(first, second), "a mesh shared under two keys is one mesh: its levels are made once")
	var cache: Dictionary = {}
	check(is_same(ModelMeshes.keep(cache, "shared", func() -> Mesh: return first), first), "and once where an owner's cache keeps it too")
	ModelMeshes.forget("model_levels_smoke|")

func check_no_read_back() -> void:
	var before: int = int(GpuReadback.count()["meshes"])
	var straight: ArrayMesh = bare(400)
	check(not GpuReadback.at_hand(straight), "a mesh handed straight to the renderer has no arrays at hand")
	check(is_same(ModelMeshes.leveled(straight), straight), "the memo leaves it as it is")
	var light := ArrayMesh.new()
	var box := BoxMesh.new()
	light.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	check(is_same(FarLevels.with_levels(light), light), "a light mesh is kept as it is")
	check_eq(int(GpuReadback.count()["meshes"]), before, "neither was read back from the GPU for its levels")

func check_mirrored() -> void:
	var cache: Dictionary = {}
	var source: Mesh = ModelMeshes.keep(cache, "source", func() -> Mesh: return sheet(1.0))
	source.set_meta(&"wall_piece_model", true)
	var mirrored: Mesh = SideKitDraw.mirrored(source)
	check(not mirrored.has_meta(FarLevels.MADE) and bool(mirrored.get_meta(&"wall_piece_model", false)),
		"a mirrored copy carries its source's own metas, not the mark of levels it does not have")
	var kept: Mesh = ModelMeshes.keep(cache, "mirrored", func() -> Mesh: return mirrored)
	check(levelled(kept), "the memo gives the mirrored copy its own levels")
	var there: PackedVector3Array = GpuReadback.arrays(source, 0)[Mesh.ARRAY_VERTEX]
	var here: PackedVector3Array = GpuReadback.arrays(kept, 0)[Mesh.ARRAY_VERTEX]
	var turned: bool = here.size() == there.size()
	for at: int in range(here.size() if turned else 0):
		turned = turned and is_equal_approx(here[at].x, -there[at].x)
	check(turned, "the arrays kept on the mirrored copy are its own, end to end")
	var levels: Dictionary = (kept.get_meta(GpuReadback.WHOLE) as Array)[0]
	var inside: bool = not levels.is_empty()
	for key: float in levels:
		for at: int in (levels[key] as PackedInt32Array):
			inside = inside and at >= 0 and at < here.size()
	check(inside, "its levels are triangles of its own vertices")

func check_imported_copy() -> void:
	for kit: String in DirAccess.get_directories_at("res://assets/wallkits"):
		for file: String in DirAccess.get_files_at("res://assets/wallkits/" + kit):
			if not file.ends_with(".glb"):
				continue
			var root: Node = (load("res://assets/wallkits/%s/%s" % [kit, file]) as PackedScene).instantiate()
			var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
			var source: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
			root.free()
			if source == null or source.resource_path.is_empty():
				continue
			var before: int = int(GpuReadback.count()["meshes"])
			var copy: Mesh = GpuReadback.copy(source)
			check(GpuReadback.at_hand(copy), "a copy of an imported mesh has its arrays at hand: its file's (%s)" % file)
			var read: Array = GpuReadback.arrays(copy, 0)
			check_eq((read[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), (source as ArrayMesh).surface_get_array_len(0), "they are the model's")
			check_eq(int(GpuReadback.count()["meshes"]), before, "read without the GPU")
			return

func check_kinds() -> void:
	var with_levels: Mesh = ModelMeshes.leveled(sheet())
	check_eq(FarLevels.without(with_levels), &"", "a mesh with levels is not counted")
	check_eq(FarLevels.without(BoxMesh.new()), &"", "nor a light one")
	check_eq(FarLevels.without(null), &"", "nor none")
	var kinds: Dictionary[StringName, Mesh] = {}
	kinds[&"built"] = bare(400)
	kinds[&"not_array"] = SphereMesh.new()
	var standing: ArrayMesh = sheet()
	standing.set_meta(KitLoad.STAND_IN, "res://none.glb")
	kinds[&"stand_in"] = standing
	var even := ArrayMesh.new()
	var arrays: Array = bare_arrays(400)
	GpuReadback.add_surface(even, Mesh.PRIMITIVE_TRIANGLES, arrays)
	check(is_same(ModelMeshes.leveled(even), even), "a mesh whose clustering wins nothing is kept as it is")
	kinds[&"nothing_won"] = even
	for kind: StringName in kinds:
		check_eq(FarLevels.without(kinds[kind]), kind, "a heavy mesh without levels is named by why: %s" % kind)
		check(FarLevels.WITHOUT.has(kind), "%s is in the list of what has no levels, with its reason" % kind)
	for kind: StringName in FarLevels.WITHOUT:
		check(not FarLevels.WITHOUT[kind].is_empty(), "%s has a reason" % kind)

func check_native() -> void:
	var body: Object = BandBodies.native_if_wanted()
	if body == null:
		return
	check(body.has_method(&"model_levels"), "Fast rooms has the model level generator")
	if not body.has_method(&"model_levels"):
		return
	var cluster := Callable(body, &"model_levels")
	ModelMeshes.use_native(RefCounted.new())
	check(levelled(ModelMeshes.leveled(sheet())), "older libraries retain script levels")
	ModelMeshes.use_native(body)
	var mesh: ArrayMesh = sheet(-3.17)
	var arrays: Array = GpuReadback.arrays(mesh, 0).duplicate(true)
	var size: float = mesh.get_aabb().get_longest_axis_size()
	var faces := PackedVector3Array([Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD, Vector3.ONE])
	var varied := PackedVector3Array()
	for i: int in range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()):
		varied.append(faces[(i / 9) % faces.size()])
	for normals: Variant in [arrays[Mesh.ARRAY_NORMAL], varied, null, PackedVector3Array([Vector3.LEFT])]:
		arrays[Mesh.ARRAY_NORMAL] = normals
		for facing: bool in [true, false]:
			var script: Dictionary = FarLevels.clustered(arrays, size, facing)
			var native: Dictionary = FarLevels.clustered(arrays, size, facing, cluster)
			check(var_to_bytes(native) == var_to_bytes(script), "distances and triangle indices match the script exactly")
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for bad: int in [-1, varied.size()]:
		indices[0] = bad
		check(FarLevels.clustered(arrays, size, true, cluster).is_empty(), "native generator rejects invalid indices")
	indices[0] = 0
	indices.resize(indices.size() - 1)
	check(FarLevels.clustered(arrays, size, true, cluster).is_empty(), "native generator rejects incomplete triangles")
