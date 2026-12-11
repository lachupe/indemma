# tier: fast
extends "res://tests/test_support.gd"

# FEAT.314: every kit piece and heavy prop has simpler distant versions (FarLevels), and up close it is drawn as before. Rules, no map:
#   - every wall kit's module (CaveKit.loaded(), as SideKitDraw draws it, its mirrored copy too) and every model a prop kind stands
#     (NatureMeshes.mesh() of the kinds' pieces) with a surface of FarLevels.TRIANGLES_LEAST triangles or more carries far levels;
#   - near unchanged: the whole surface is the model's own (its vertices and triangles as the source's), no vertex added;
#   - each level is coarser than the one before, keyed larger, its triangles the surface's own vertices;
#   - a MultiMesh's lod_bias covers its instances' scale (FarLevels.bias_of()).
#
#   ./run.sh --headless --script tests/far_levels_smoke.gd

var failed: bool = false

func run() -> void:
	check_levels_rule()
	check_bias()
	var checked: int = 0
	var missing: Array[String] = []
	for kit: String in DirAccess.get_directories_at("res://assets/wallkits"):
		for file: String in DirAccess.get_files_at("res://assets/wallkits/" + kit):
			if not file.ends_with(".glb"):
				continue
			var path: String = "res://assets/wallkits/%s/%s" % [kit, file]
			var mesh: Mesh = CaveKit.loaded("far_levels_smoke/" + path, path)
			if mesh == null:
				continue
			checked += check_mesh(path, mesh, missing)
			checked += check_mesh(path + " mirrored", SideKitDraw.new().mesh_of("kit:far_levels_smoke/%s:m" % path, {"path": path, "mirror": true}), missing)
	var pieces: Dictionary = {}
	var kinds: Dictionary = PropNames.kinds()
	for kind: String in kinds:
		for piece: Variant in (kinds[kind] as Dictionary).get("pieces", []):
			if piece is Dictionary and (piece as Dictionary).has("piece"):
				pieces[str(piece["piece"])] = true
	for piece: String in pieces:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh != null:
			checked += check_mesh(piece, mesh, missing)
	if checked == 0:
		skip("no kit or prop model installed")
		return
	check(missing.is_empty(), "every heavy kit module and prop model has far levels (%d of %d without: %s)" % [missing.size(), checked, ", ".join(missing.slice(0, 12))])
	end_test(1 if failed else 0)

## Checks `mesh`'s surfaces; 1 where it is heavy (a surface of TRIANGLES_LEAST or more), its name added to `missing` where such a surface
## has no levels.
func check_mesh(label: String, mesh: Mesh, missing: Array[String]) -> int:
	if mesh == null or not mesh is ArrayMesh:
		return 0
	var heavy: bool = false
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var count: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arrays[Mesh.ARRAY_INDEX] != null \
			else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		if count < FarLevels.TRIANGLES_LEAST:
			continue
		heavy = true
		if not FarLevels.has_own(mesh, surface):
			missing.append(label)
			return 1
	return 1 if heavy else 0

## The rule on a made surface: a dense sheet (a grid of 40 x 40 quads with a ripple), its levels.
func check_levels_rule() -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var side: int = 41
	for row: int in range(side):
		for column: int in range(side):
			points.append(Vector3(column * 0.1, 0.02 * sin(column * 0.7) * cos(row * 0.5), row * 0.1))
			uvs.append(Vector2(column, row) / float(side - 1))
	for row: int in range(side - 1):
		for column: int in range(side - 1):
			var a: int = row * side + column
			index.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	source.surface_set_material(0, material)
	var made: Mesh = FarLevels.with_levels(source)
	check(made != source and FarLevels.has_own(made, 0), "a dense surface gets far levels")
	var whole: Array = GpuReadback.arrays(made, 0)
	check(whole[Mesh.ARRAY_VERTEX] == points and whole[Mesh.ARRAY_INDEX] == index, "up close the surface is the model's own: no vertex moved or added, the same triangles")
	check(made.surface_get_material(0) == material, "in the model's own material")
	var levels: Dictionary = (made.get_meta(GpuReadback.WHOLE) as Array)[0]
	var keys: Array = levels.keys()
	keys.sort()
	var last: int = index.size()
	var size: float = source.get_aabb().get_longest_axis_size()
	for key: float in keys:
		var level: PackedInt32Array = levels[key]
		check(level.size() < last and level.size() % 3 == 0, "a level (key %.3f) is coarser than the one before (%d < %d indices)" % [key, level.size(), last])
		check(key >= size * FarLevels.CELLS_FIRST * 0.999, "a level is keyed its cells' size, no finer than the first's")
		var inside: bool = true
		for at: int in level:
			inside = inside and at >= 0 and at < points.size()
		check(inside, "a level's triangles are the surface's own vertices")
		last = level.size()
	check(FarLevels.with_levels(made) == made, "a mesh with levels is kept as it is")
	var small := BoxMesh.new()
	check(FarLevels.with_levels(small) == small, "a light mesh (a box) is kept as it is")

func check_bias() -> void:
	var poses: Array = [Transform3D(Basis.from_scale(Vector3(0.5, 0.5, 0.5)), Vector3.ZERO), Transform3D(Basis.from_scale(Vector3(1.0, 2.5, 1.0)), Vector3.ONE)]
	check(is_equal_approx(FarLevels.bias_of(poses), 2.5), "a MultiMesh's lod_bias is its largest instance scale")
	check(is_equal_approx(FarLevels.bias_of([Transform3D(Basis.from_scale(Vector3(0.5, 0.5, 0.5)), Vector3.ZERO)]), 1.0), "never under 1")
