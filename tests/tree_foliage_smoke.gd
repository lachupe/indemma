# tier: fast
extends "res://tests/test_support.gd"

const Trees = NatureMeshes.TreeFoliage
const SOURCE: String = "res://example/Canopy.glb"
const FILE: String = "example.res"

var failed: bool = false

func run() -> void:
	check_levels()
	check_kits()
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
	for surface: int in Trees.SURFACES:
		GpuReadback.add_surface(crown, Mesh.PRIMITIVE_TRIANGLES, arrays)
		levels.append([indices.slice(0, 9), indices.slice(0, 3)])
	crown.surface_set_material(Trees.LEAVES, leaves)
	crown.set_meta(&"source_path", SOURCE)
	crown.set_meta(&"source_box", source.get_aabb())
	crown.set_meta(&"level_pixels", PackedFloat32Array(NatureMeshes.LEVEL_PIXELS.slice(0, Trees.LEVELS)))
	crown.set_meta(&"level_indices", levels)
	var entry: Dictionary[StringName, Variant] = {&"path": SOURCE, &"centre": true, NatureMeshes.GROWN: 2.0, Trees.PATH: FILE}
	var resources: Dictionary[String, Resource] = {FILE: crown}
	var before := GpuReadback.count()
	var made: Mesh = NatureMeshes.from_scene(scene, entry, resources)
	check(GpuReadback.count() == before, "the crown and its levels need no GPU readback")
	check(made.has_meta(Palette.CANOPY_CUTOUT) and made.get_surface_count() == Trees.SURFACES, "wood and leaves are separate")
	check(bark.resource_name == "original", "the original tree's material is untouched")
	if made.get_surface_count() == Trees.SURFACES:
		check(made.surface_get_material(Trees.LEAVES) == leaves and not Palette.is_leaves(made, Trees.WOOD), "the atlas stays on the leaves and the trunk is wood")
		var want: Array[float] = NatureMeshes.lod_keys(box.size.y * 2.0, Trees.LEVELS)
		for surface: int in Trees.SURFACES:
			var shown := GpuReadback.arrays(made, surface)
			var vertices: PackedVector3Array = shown[Mesh.ARRAY_VERTEX]
			var original: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			check(vertices[0].is_equal_approx((original[0] + NatureMeshes.centring_shift(source)) * 2.0), "both surfaces use the original centring and growth")
			var drawn := FarLevels.own_levels(made, surface)
			for level: int in want.size():
				check(drawn.get(want[level]) == levels[surface][level], "the same distance key selects each surface of level %d" % level)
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
	crown.set_meta(&"level_indices", [levels[0], []])
	check(NatureMeshes.from_scene(scene, entry, resources).get_surface_count() == 1, "an incomplete level keeps the original")

func check_kits() -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	for piece: String in ImportedPieces.names():
		var source: String = NatureKit.path_of(piece, false)
		var stem: String = source.get_file().get_basename()
		if not stem in Trees.MODELS:
			continue
		var file: String = Trees.FILE % stem
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "full")
		var entry := NatureMeshes.making_entry(piece)
		check(entry.has(Trees.PATH) == ResourceLoader.exists(file), "%s selects an installed crown on Full" % piece)
		check(not NatureMeshes.making_entry(piece, true).has(Trees.PATH), "%s never loads the full crown when reduced" % piece)
		if entry.has(Trees.PATH) and ResourceLoader.exists(source):
			var tree := NatureMeshes.from_scene(KitLoad.scene(source), entry)
			check(tree != null and tree.has_meta(Palette.CANOPY_CUTOUT), "%s fits its original tree and draws both surfaces" % piece)
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "light")
		check(not NatureMeshes.making_entry(piece).has(Trees.PATH), "%s leaves the Laptop kit alone, even without a Light alias" % piece)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)
