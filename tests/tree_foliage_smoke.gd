# tier: fast
extends "res://tests/test_support.gd"

const TREES = NatureMeshes.TreeFoliage
const SOURCE: String = "res://example/Canopy.glb"
const FILE: String = "example.res"
const ERROR: float = 0.03
const REACH: float = 2.0

var failed: bool = false

func run() -> void:
	check_levels()
	check_kits()
	check_light_models()
	end_test(1 if failed else 0)

func check_levels() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(3.0, 7.0, 4.0)
	var arrays := box.get_mesh_arrays()
	var source := ArrayMesh.new()
	GpuReadback.add_surface(source, Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bark := StandardMaterial3D.new()
	bark.resource_name = "original"
	source.surface_set_material(0, bark)
	var holder := Node3D.new()
	var piece := MeshInstance3D.new()
	piece.mesh = source
	holder.add_child(piece)
	piece.owner = holder
	var scene := PackedScene.new()
	scene.pack(holder)
	holder.free()
	var leaves := StandardMaterial3D.new()
	leaves.albedo_texture = GradientTexture1D.new()
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.set_meta(Palette.CANOPY_CUTOUT, true)
	leaves.set_meta(PlantColours.MODEL, PlantColours.key_of(SOURCE))
	var crown := ArrayMesh.new()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var levels: Array[Array] = []
	for surface: int in TREES.SURFACES:
		GpuReadback.add_surface(crown, Mesh.PRIMITIVE_TRIANGLES, arrays)
		levels.append([indices.slice(0, 9), indices.slice(0, 3)])
	crown.surface_set_material(TREES.LEAVES, leaves)
	crown.set_meta(&"source_path", SOURCE)
	crown.set_meta(&"source_box", source.get_aabb())
	crown.set_meta(&"level_pixels", PackedFloat32Array(NatureMeshes.LEVEL_PIXELS.slice(0, TREES.LEVELS)))
	crown.set_meta(&"level_indices", levels)
	crown.set_meta(TREES.WOOD_ERROR, ERROR)
	var entry: Dictionary[StringName, Variant] = {&"path": SOURCE, &"centre": true, NatureMeshes.GROWN: 2.0, TREES.PATH: FILE}
	var resources: Dictionary[String, Resource] = {FILE: crown}
	var before := GpuReadback.count()
	var made: Mesh = NatureMeshes.from_scene(scene, entry, resources)
	check(GpuReadback.count() == before, "the crown and its levels need no GPU readback")
	check(made.has_meta(Palette.CANOPY_CUTOUT) and made.get_surface_count() == TREES.SURFACES, "wood and leaves are separate")
	check(bark.resource_name == "original", "the original tree's material is untouched")
	if made.get_surface_count() == TREES.SURFACES:
		check(made.surface_get_material(TREES.LEAVES) == leaves and not Palette.is_leaves(made, TREES.WOOD), "the atlas stays on the leaves and the trunk is wood")
		var want: Array[float] = NatureMeshes.lod_keys(box.size.y * 2.0, TREES.LEVELS)
		for surface: int in TREES.SURFACES:
			var shown := GpuReadback.arrays(made, surface)
			var vertices: PackedVector3Array = shown[Mesh.ARRAY_VERTEX]
			var original: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			check(vertices[0].is_equal_approx((original[0] + NatureMeshes.centring_shift(source)) * 2.0), "both surfaces use the original centring and growth")
			var keys: Array[float] = want.duplicate()
			if surface == TREES.WOOD:
				keys[0] = ERROR * 2.0
			var drawn := FarLevels.own_levels(made, surface)
			for level: int in want.size():
				check(drawn.get(keys[level]) == levels[surface][level], "surface %d changes to level %d by its own size" % [surface, level])
	for key: StringName in [&"light", &"reduced"]:
		entry[key] = true
		check(not NatureMeshes.from_scene(scene, entry, resources).has_meta(Palette.CANOPY_CUTOUT), "%s keeps the original tree" % key)
		entry.erase(key)
	resources[FILE] = null
	check(NatureMeshes.from_scene(scene, entry, resources).get_surface_count() == 1, "an unavailable crown keeps the original")
	resources[FILE] = crown
	crown.set_meta(&"source_box", AABB())
	check(NatureMeshes.from_scene(scene, entry, resources).get_surface_count() == 1, "a changed source keeps its own geometry")
	crown.set_meta(&"source_box", source.get_aabb())
	for error: Variant in [null, 0.0, box.size.y / NatureMeshes.LEVEL_PIXELS[TREES.LEVELS - 1]]:
		crown.set_meta(TREES.WOOD_ERROR, error)
		check(NatureMeshes.from_scene(scene, entry, resources).get_surface_count() == 1, "a wood error of %s keeps the original" % error)
	crown.set_meta(TREES.WOOD_ERROR, ERROR)
	crown.set_meta(&"level_indices", [levels[0], []])
	check(NatureMeshes.from_scene(scene, entry, resources).get_surface_count() == 1, "an incomplete level keeps the original")

func check_kits() -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	var seen: Dictionary[String, bool] = {}
	var paths := ImportedPieces.column("path")
	for piece: String in paths:
		var source: String = paths[piece]
		var stem := source.get_file().get_basename()
		if not stem in TREES.MODELS:
			continue
		seen[stem] = true
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "full")
		check_full(piece, source, TREES.FILE % stem)
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "light")
		check_light(piece)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)
	for stem: String in TREES.MODELS:
		check(seen.has(stem), "%s has an imported source" % stem)
	check_eq(seen.size(), 18, "all 18 distinct Full trees were checked")

func inputs_for(entry: Dictionary) -> Dictionary[String, Resource]:
	var inputs: Dictionary[String, Resource] = {}
	var files := NatureMeshes.level_files_of(entry)
	files.append(TypedRead.text(entry, "path"))
	for path: String in files:
		if ResourceLoader.exists(path):
			var mode := ResourceLoader.CACHE_MODE_IGNORE if path.ends_with(".res") else ResourceLoader.CACHE_MODE_REUSE
			inputs[path] = ResourceLoader.load(path, "", mode)
		check(inputs.get(path) != null, "installed and loaded %s" % path)
	return inputs

func check_full(piece: String, source: String, file: String) -> void:
	var entry := NatureMeshes.making_entry(piece)
	check_eq(entry.get("path"), source, "%s selects the original GLB" % piece)
	check_eq(entry.get(TREES.PATH), file, "%s selects its Full crown" % piece)
	check(not NatureMeshes.making_entry(piece, true).has(TREES.PATH), "%s omits crowns when reduced" % piece)
	var inputs := inputs_for(entry)
	var scene := inputs.get(source) as PackedScene
	var crown := inputs.get(file) as ArrayMesh
	var original := NatureMeshes.geometry_of_scene(scene)
	check(original != null, "%s loads the original mesh" % source)
	check(crown != null, "%s loads the saved ArrayMesh" % file)
	if original == null or crown == null:
		return
	var sizes: Array[float] = NatureMeshes.LEVEL_PIXELS.slice(0, TREES.LEVELS)
	var fits := TREES.fits(crown, original, source, sizes)
	check(fits, "%s fits its source after loading from disk" % file)
	if not fits:
		return
	var alike: float = original.get_aabb().size.y / TypedRead.num_of(TypedRead.meta(crown, TREES.WOOD_ERROR))
	check(alike >= sizes[0] * 0.98, "%s: the middle wood is a pixel off at %.0f pixels, before its leaves change at %.0f" % [piece, alike, sizes[0]])
	check_extent(piece, crown, original.get_aabb().size.y * REACH / sizes[0])
	var tree := NatureMeshes.from_scene(scene, entry, inputs)
	check(tree != null and tree.has_meta(Palette.CANOPY_CUTOUT) and tree.get_surface_count() == 2,
		"%s builds separate wood and cutout surfaces" % piece)
	if tree == null or tree.get_surface_count() != TREES.SURFACES:
		return
	for surface: int in TREES.SURFACES:
		check(Palette.is_leaves(tree, surface) == (surface == TREES.LEAVES), "%s surface %d has the right role" % [piece, surface])
		check_eq(FarLevels.own_levels(tree, surface).size(), TREES.LEVELS, "%s surface %d draws both levels" % [piece, surface])
		var material := tree.surface_get_material(surface) as StandardMaterial3D
		check(material != null and material.albedo_texture != null, "%s surface %d is textured" % [piece, surface])
		if surface == TREES.LEAVES and material != null:
			var mean: Variant = TypedRead.meta(material, WoodCrowns.LEAF_TEXEL)
			check(mean is PackedColorArray and (mean as PackedColorArray).size() == 2, "%s keeps its leaf colours" % piece)

func check_extent(piece: String, crown: ArrayMesh, most: float) -> void:
	var arrays := GpuReadback.arrays(crown, TREES.WOOD)
	var levels: Array = crown.get_meta(&"level_indices")
	var middle: PackedInt32Array = TypedRead.arr_of(levels[TREES.WOOD])[0]
	var near := extent(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX])
	var kept := extent(arrays[Mesh.ARRAY_VERTEX], middle)
	var lost := (near.end - kept.end).max(kept.position - near.position)
	check(lost.y <= most, "%s: the middle wood keeps the top and the foot of the trunk within %.2f m, it loses %.2f m" % [piece, most, lost.y])
	check(maxf(lost.x, lost.z) <= most, "%s: the middle wood reaches as far to the sides within %.2f m, it loses %.2f m" % [piece, most, maxf(lost.x, lost.z)])

func extent(points: PackedVector3Array, indices: PackedInt32Array) -> AABB:
	var box := AABB(points[indices[0]], Vector3.ZERO)
	for index: int in indices:
		box = box.expand(points[index])
	return box

func check_light(piece: String) -> void:
	var entry := NatureMeshes.making_entry(piece)
	check(not entry.has(TREES.PATH), "%s never requests the Full crown on Laptop" % piece)
	if NatureMeshes.drawn_piece(piece) != piece:
		check(NatureMeshes.light_levels(entry), "%s uses a dedicated Light crown" % piece)
		return
	var levels := NatureMeshes.lod_paths_of(NatureKit.entry_of(piece, false))
	var source := NatureKit.path_of(piece, levels.is_empty())
	check_eq(NatureMeshes.model_path(piece), source, "%s keeps its original Laptop model" % piece)
	var inputs := inputs_for(entry)
	var scene := inputs.get(source) as PackedScene
	var tree := NatureMeshes.from_scene(scene, entry, inputs)
	check(tree != null and not tree.has_meta(Palette.CANOPY_CUTOUT), "%s draws the stock Laptop tree" % piece)
	if not levels.is_empty():
		check(NatureMeshes.starts_reduced(entry), "%s starts at the authored middle level on Laptop" % piece)

func check_light_models() -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	var mapped := TypedRead.dict(PropNames.model_set(), "light_of")
	var checked: Dictionary[String, bool] = {}
	for piece: String in mapped:
		var drawn := NatureMeshes.drawn_piece(piece, true)
		if drawn == piece:
			continue
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "full")
		var source := NatureKit.path_of(piece, false)
		check_eq(NatureMeshes.model_path(piece), source, "%s keeps its Full model" % piece)
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "light")
		var placed := TypedRead.text(mapped, piece)
		check_eq(NatureKit.path_of(piece), NatureKit.path_of(placed, false), "%s keeps the mapped placement model" % piece)
		check_eq(NatureKit.radius_of(piece), NatureKit.radius_of(placed, false), "%s preserves the crowd radius" % piece)
		check_eq(NatureKit.depth_of(piece), NatureKit.depth_of(placed, false), "%s preserves the placement depth" % piece)
		var path := NatureKit.path_of(drawn, false)
		check(path != source and NatureMeshes.model_path(piece) == path, "%s selects the Light pair" % piece)
		var entry := NatureMeshes.making_entry(piece)
		check_eq(TypedRead.text(entry, "path"), path, "%s preloads the same Light pair" % piece)
		check(not NatureMeshes.starts_reduced(NatureMeshes.making_entry(piece, true)), "%s never skips its Light near mesh" % piece)
		if not checked.has(path):
			checked[path] = true
			check_light_pair(piece, entry, path)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)
	for piece: String in ImportedPieces.column("light_levels"):
		check(checked.has(NatureKit.path_of(piece, false)), "%s is selected by a Light mapping" % piece)
	check(not checked.is_empty(), "the Light kit has dedicated model pairs")

func check_light_pair(piece: String, entry: Dictionary, path: String) -> void:
	var inputs := inputs_for(entry)
	var scene := inputs.get(path) as PackedScene
	var shape := NatureMeshes.from_scene(scene, entry, inputs) as ArrayMesh
	check(shape != null, "%s builds its Light mesh" % piece)
	if shape == null:
		return
	var original := NatureMeshes.geometry_of_scene(scene) as ArrayMesh
	var paths := NatureMeshes.lod_paths_of(entry)
	check_eq(paths.size(), 1, "%s has one distant model" % piece)
	if paths.size() != 1:
		return
	var distant := NatureMeshes.geometry_of_scene(inputs.get(paths[0]) as PackedScene) as ArrayMesh
	check(distant != null and distant.get_surface_count() == shape.get_surface_count(), "%s preserves all surfaces at distance" % piece)
	if distant == null or distant.get_surface_count() != shape.get_surface_count():
		return
	var height := NatureKit.height_of(piece)
	var size := original.get_aabb().size * TypedRead.num(entry, NatureMeshes.GROWN, 1.0)
	check(absf(NatureMeshes.drawn_width_of(piece) - size.x) < 0.01 and absf(NatureMeshes.drawn_depth_of(piece) - size.z) < 0.01, "%s fits the visible model" % piece)
	check(absf(shape.get_aabb().size.y - height) < 0.01 and absf(shape.get_aabb().position.y) < 0.01, "%s stands at its placed height" % piece)
	var tree := TypedRead.flag(entry, "tree")
	var leafy := tree or TypedRead.text(entry, "stand_in") == "bush"
	check_eq(shape.has_meta(Palette.CANOPY_CUTOUT), leafy, "%s preserves the Light material type" % piece)
	check_eq(shape.get_surface_count(), 2 if tree else 1, "%s keeps the expected Light surfaces" % piece)
	var near_count := 0
	var far_count := 0
	for surface: int in shape.get_surface_count():
		var own := shape.surface_get_material(surface) as StandardMaterial3D
		check(own != null and own.albedo_texture != null, "%s has a textured near material" % piece)
		if own != null and leafy:
			var leaves := Palette.is_leaves(shape, surface)
			check(PlantColours.natural(own), "%s keeps its plant colour group" % piece)
			check_eq(own.has_meta(Palette.CANOPY_CUTOUT), leaves, "%s marks cutout leaves separately from bark" % piece)
		var levels := FarLevels.own_levels(shape, surface)
		check_eq(levels.size(), 1, "%s loads the far surface" % piece)
		for key: float in levels:
			var indices: PackedInt32Array = levels[key]
			check_eq(indices.size(), distant.surface_get_array_index_len(surface), "%s draws the authored far indices" % piece)
			far_count += indices.size()
		near_count += shape.surface_get_array_index_len(surface)
		check_eq(shape.surface_get_array_index_len(surface), original.surface_get_array_index_len(surface), "%s starts with its authored near surface" % piece)
	check(far_count > 0 and far_count < near_count and far_count <= 900, "%s has a smaller distant draw within the triangle budget" % piece)
