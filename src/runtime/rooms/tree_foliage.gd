extends RefCounted
const LapSpy_tree_foliage = preload("res://tools/lap_spy.gd")

const PATH: StringName = &"leaf_crown_path"
const FILE: String = "res://assets/props/leaf-crowns/%s.res"
const MODELS: Array[String] = [
	"Orchard_Apple_Tree_A", "Orchard_Apple_Tree_B", "Orchard_Apple_Tree_C", "Tree_Broad_Oak",
	"Tree_Ancient_Giant", "Tree_Ash", "Tree_Beech", "Tree_Birch", "Tree_Elm", "Tree_Fir",
	"Tree_Holly", "Tree_Mirkwood_Oak", "Tree_Pine", "Tree_Slender_Poplar",
	"Tree_Willow", "Tree_Yew", "Tree_Young_Broadleaf", "Tree_Young_Fir",
]
const WOOD: int = 0
const LEAVES: int = 1
const SURFACES: int = 2
const LEVELS: int = 2
const WOOD_ERROR: StringName = &"wood_error"

static func for_full(entry: Dictionary) -> Dictionary:
	LapSpy_tree_foliage.lap("tree_foliage:18")
	var stem: String = TypedRead.text(entry, "path").get_file().get_basename()
	LapSpy_tree_foliage.lap("tree_foliage:19")
	if not stem in MODELS or not ResourceLoader.exists(FILE % stem):
		LapSpy_tree_foliage.lap("tree_foliage:20")
		return entry
	LapSpy_tree_foliage.lap("tree_foliage:21")
	var selected: Dictionary = entry.duplicate()
	LapSpy_tree_foliage.lap("tree_foliage:22")
	selected[PATH] = FILE % stem
	LapSpy_tree_foliage.lap("tree_foliage:23")
	return selected

static func fits(crown: ArrayMesh, full: Mesh, path: String, sizes: Array[float]) -> bool:
	LapSpy_tree_foliage.lap("tree_foliage:26")
	if crown == null or crown.get_surface_count() != SURFACES or TypedRead.meta(crown, &"source_path") != path:
		LapSpy_tree_foliage.lap("tree_foliage:27")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:28")
	var source: Variant = TypedRead.meta(crown, &"source_box")
	LapSpy_tree_foliage.lap("tree_foliage:29")
	if not source is AABB or not (source as AABB).is_equal_approx(full.get_aabb()):
		LapSpy_tree_foliage.lap("tree_foliage:30")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:31")
	var pixels: Variant = TypedRead.meta(crown, &"level_pixels")
	LapSpy_tree_foliage.lap("tree_foliage:32")
	if not pixels is PackedFloat32Array or pixels != PackedFloat32Array(sizes):
		LapSpy_tree_foliage.lap("tree_foliage:33")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:34")
	var error: float = TypedRead.num_of(TypedRead.meta(crown, WOOD_ERROR), 0.0)
	LapSpy_tree_foliage.lap("tree_foliage:35")
	if error <= 0.0 or error * sizes[-1] >= (source as AABB).size.y:
		LapSpy_tree_foliage.lap("tree_foliage:36")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:37")
	var leaves := crown.surface_get_material(LEAVES) as StandardMaterial3D
	LapSpy_tree_foliage.lap("tree_foliage:38")
	if leaves == null or leaves.albedo_texture == null or leaves.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		LapSpy_tree_foliage.lap("tree_foliage:39")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:40")
	if not leaves.has_meta(Palette.CANOPY_CUTOUT) or TypedRead.meta(leaves, PlantColours.MODEL) != PlantColours.key_of(path):
		LapSpy_tree_foliage.lap("tree_foliage:41")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:42")
	var levels := TypedRead.arr_of(TypedRead.meta(crown, &"level_indices"))
	LapSpy_tree_foliage.lap("tree_foliage:43")
	if levels.size() != SURFACES:
		LapSpy_tree_foliage.lap("tree_foliage:44")
		return false
	LapSpy_tree_foliage.lap("tree_foliage:45")
	for surface: int in SURFACES:
		LapSpy_tree_foliage.lap("tree_foliage:46")
		if not GpuReadback.kept(crown, surface) or crown.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			LapSpy_tree_foliage.lap("tree_foliage:47")
			return false
		LapSpy_tree_foliage.lap("tree_foliage:48")
		var steps := TypedRead.arr_of(levels[surface])
		LapSpy_tree_foliage.lap("tree_foliage:49")
		if steps.size() != sizes.size():
			LapSpy_tree_foliage.lap("tree_foliage:50")
			return false
		LapSpy_tree_foliage.lap("tree_foliage:51")
		var count: int = crown.surface_get_array_len(surface)
		LapSpy_tree_foliage.lap("tree_foliage:52")
		var base: int = crown.surface_get_array_index_len(surface)
		LapSpy_tree_foliage.lap("tree_foliage:53")
		for step: Variant in steps:
			LapSpy_tree_foliage.lap("tree_foliage:54")
			if not step is PackedInt32Array:
				LapSpy_tree_foliage.lap("tree_foliage:55")
				return false
			LapSpy_tree_foliage.lap("tree_foliage:56")
			var indices: PackedInt32Array = step
			LapSpy_tree_foliage.lap("tree_foliage:57")
			if indices.is_empty() or indices.size() >= base or indices.size() % 3 != 0:
				LapSpy_tree_foliage.lap("tree_foliage:58")
				return false
			LapSpy_tree_foliage.lap("tree_foliage:59")
			for index: int in indices:
				LapSpy_tree_foliage.lap("tree_foliage:60")
				if index < 0 or index >= count:
					LapSpy_tree_foliage.lap("tree_foliage:61")
					return false
	LapSpy_tree_foliage.lap("tree_foliage:62")
	return true

static func build(crown: ArrayMesh, full: Mesh, path: String, shift: Vector3, grown: float, keys: Array[float]) -> Mesh:
	LapSpy_tree_foliage.lap("tree_foliage:65")
	var bark_surface: int = TypedRead.int_val(TypedRead.meta(crown, &"bark_surface"), 0)
	LapSpy_tree_foliage.lap("tree_foliage:66")
	if bark_surface < 0 or bark_surface >= full.get_surface_count() or (full.get_surface_count() > 1 and not crown.has_meta(&"bark_surface")):
		LapSpy_tree_foliage.lap("tree_foliage:67")
		return null
	LapSpy_tree_foliage.lap("tree_foliage:68")
	var original := full.surface_get_material(bark_surface) as StandardMaterial3D
	LapSpy_tree_foliage.lap("tree_foliage:69")
	if original == null:
		LapSpy_tree_foliage.lap("tree_foliage:70")
		return null
	LapSpy_tree_foliage.lap("tree_foliage:71")
	var bark := original.duplicate() as StandardMaterial3D
	LapSpy_tree_foliage.lap("tree_foliage:72")
	bark.resource_name = "wood"
	LapSpy_tree_foliage.lap("tree_foliage:73")
	bark.set_meta(PlantColours.MODEL, PlantColours.key_of(path))
	LapSpy_tree_foliage.lap("tree_foliage:74")
	var stood := Transform3D(Basis.from_scale(Vector3.ONE * grown), shift * grown)
	LapSpy_tree_foliage.lap("tree_foliage:75")
	var levels := TypedRead.arr_of(TypedRead.meta(crown, &"level_indices"))
	LapSpy_tree_foliage.lap("tree_foliage:76")
	var tree := ArrayMesh.new()
	LapSpy_tree_foliage.lap("tree_foliage:77")
	for surface: int in SURFACES:
		LapSpy_tree_foliage.lap("tree_foliage:78")
		var arrays := GpuReadback.arrays(crown, surface)
		LapSpy_tree_foliage.lap("tree_foliage:79")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_tree_foliage.lap("tree_foliage:80")
		arrays[Mesh.ARRAY_VERTEX] = stood * points
		LapSpy_tree_foliage.lap("tree_foliage:81")
		var steps := TypedRead.arr_of(levels[surface])
		LapSpy_tree_foliage.lap("tree_foliage:82")
		var lods: Dictionary[float, PackedInt32Array] = {}
		LapSpy_tree_foliage.lap("tree_foliage:83")
		for level: int in keys.size():
			LapSpy_tree_foliage.lap("tree_foliage:84")
			var by_error: bool = surface == WOOD and level == 0
			LapSpy_tree_foliage.lap("tree_foliage:85")
			lods[TypedRead.num_of(TypedRead.meta(crown, WOOD_ERROR)) * grown if by_error else keys[level]] = steps[level]
		LapSpy_tree_foliage.lap("tree_foliage:86")
		GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		LapSpy_tree_foliage.lap("tree_foliage:87")
		tree.surface_set_material(surface, bark if surface == WOOD else crown.surface_get_material(surface))
	LapSpy_tree_foliage.lap("tree_foliage:88")
	tree.custom_aabb = stood * full.get_aabb()
	LapSpy_tree_foliage.lap("tree_foliage:89")
	tree.set_meta(Palette.CANOPY_CUTOUT, true)
	LapSpy_tree_foliage.lap("tree_foliage:90")
	return tree

static func sparing(whole: ArrayMesh) -> ArrayMesh:
	LapSpy_tree_foliage.lap("tree_foliage:93")
	var spare := ArrayMesh.new()
	LapSpy_tree_foliage.lap("tree_foliage:94")
	for surface: int in whole.get_surface_count():
		LapSpy_tree_foliage.lap("tree_foliage:95")
		var arrays := GpuReadback.arrays(whole, surface)
		LapSpy_tree_foliage.lap("tree_foliage:96")
		var levels: Dictionary = FarLevels.own_levels(whole, surface)
		LapSpy_tree_foliage.lap("tree_foliage:97")
		var keys: Array = levels.keys()
		LapSpy_tree_foliage.lap("tree_foliage:98")
		keys.sort()
		LapSpy_tree_foliage.lap("tree_foliage:99")
		if not keys.is_empty():
			LapSpy_tree_foliage.lap("tree_foliage:100")
			arrays[Mesh.ARRAY_INDEX] = levels[keys[0]]
			LapSpy_tree_foliage.lap("tree_foliage:101")
			levels.erase(keys[0])
		LapSpy_tree_foliage.lap("tree_foliage:102")
		GpuReadback.add_surface(spare, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		LapSpy_tree_foliage.lap("tree_foliage:103")
		spare.surface_set_material(surface, whole.surface_get_material(surface))
	LapSpy_tree_foliage.lap("tree_foliage:104")
	spare.custom_aabb = whole.custom_aabb
	LapSpy_tree_foliage.lap("tree_foliage:105")
	spare.set_meta(Palette.CANOPY_CUTOUT, true)
	LapSpy_tree_foliage.lap("tree_foliage:106")
	return spare
