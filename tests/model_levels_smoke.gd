# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	check_memo_entries()
	check_shadow_levels()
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

func bare(triangles: int) -> ArrayMesh:
	var points := PackedVector3Array([Vector3.ZERO, Vector3(4.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0)])
	var index := PackedInt32Array()
	for at: int in range(triangles):
		index.append_array([0, 1, 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

func levelled(mesh: Mesh) -> bool:
	return mesh is ArrayMesh and FarLevels.has_own(mesh, 0) and not FarLevels.heavy(mesh as ArrayMesh)

func check_shadow_levels() -> void:
	var source := sheet()
	var shadow := sheet()
	source.shadow_mesh = shadow
	var rebuilt := ModelMeshes.leveled(source) as ArrayMesh
	check(levelled(rebuilt) and not FarLevels.has_own(shadow, 0), "The generated surface has levels its original shadow proxy lacks")
	check(rebuilt != null and rebuilt.shadow_mesh == null, "Shadows use the new surface and its matching index buffers")
	check(is_same(source.shadow_mesh, shadow), "Generating levels keeps the original mesh and its shadow intact")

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
	var mirrored: Mesh = ModelMeshes.mirrored(source)
	check(bool(mirrored.get_meta(&"wall_piece_model", false)), "a mirrored copy carries its source's own metas")
	check(mirrored.has_meta(FarLevels.MADE) and levelled(mirrored), "a mirrored copy of a levelled mesh is levelled already")
	var from_source: Dictionary = FarLevels.own_levels(source, 0)
	var from_copy: Dictionary = FarLevels.own_levels(mirrored, 0)
	check(not from_source.is_empty() and from_copy.size() == from_source.size(), "it has as many levels as its source")
	var wound: bool = true
	for edge: float in from_source:
		var there_index: PackedInt32Array = from_source[edge]
		var here_index: PackedInt32Array = from_copy.get(edge, PackedInt32Array())
		wound = wound and here_index.size() == there_index.size() and not there_index.is_empty()
		for at: int in range(0, there_index.size() if wound else 0, 3):
			wound = wound and here_index[at] == there_index[at] and here_index[at + 1] == there_index[at + 2] and here_index[at + 2] == there_index[at + 1]
	check(wound, "each level keeps its edge length and its triangles with the winding turned")
	check(is_same(ModelMeshes.leveled(mirrored), mirrored), "the memo builds no levels for it again")
	var light := ArrayMesh.new()
	GpuReadback.add_surface(light, Mesh.PRIMITIVE_TRIANGLES, QuadMesh.new().get_mesh_arrays())
	var light_made: Mesh = ModelMeshes.mirrored(light)
	check(not light_made.has_meta(FarLevels.MADE) and FarLevels.own_levels(light_made, 0).is_empty(), "a mirrored copy of a mesh without levels has none")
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
	var arrays: Array = GpuReadback.arrays(bare(400), 0)
	GpuReadback.add_surface(even, Mesh.PRIMITIVE_TRIANGLES, arrays)
	check(is_same(ModelMeshes.leveled(even), even), "a mesh whose clustering wins nothing is kept as it is")
	kinds[&"nothing_won"] = even
	for kind: StringName in kinds:
		check_eq(FarLevels.without(kinds[kind]), kind, "a heavy mesh without levels is named by why: %s" % kind)
		check(FarLevels.WITHOUT.has(kind), "%s is in the list of what has no levels, with its reason" % kind)
	for kind: StringName in FarLevels.WITHOUT:
		check(not FarLevels.WITHOUT[kind].is_empty(), "%s has a reason" % kind)
