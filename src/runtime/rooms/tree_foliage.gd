extends RefCounted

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

static func files() -> PackedStringArray:
	var out := PackedStringArray()
	for stem: String in MODELS:
		var path: String = FILE % stem
		if ResourceLoader.exists(path):
			out.append(path)
	return out

static func for_full(entry: Dictionary) -> Dictionary:
	var stem: String = TypedRead.text(entry, "path").get_file().get_basename()
	if not stem in MODELS or not ResourceLoader.exists(FILE % stem):
		return entry
	var selected: Dictionary = entry.duplicate()
	selected[PATH] = FILE % stem
	return selected

static func fits(crown: ArrayMesh, full: Mesh, path: String, sizes: Array[float]) -> bool:
	if crown == null or crown.get_surface_count() != SURFACES or TypedRead.meta(crown, &"source_path") != path:
		return false
	var source: Variant = TypedRead.meta(crown, &"source_box")
	if not source is AABB or not (source as AABB).is_equal_approx(full.get_aabb()):
		return false
	var pixels: Variant = TypedRead.meta(crown, &"level_pixels")
	if not pixels is PackedFloat32Array or pixels != PackedFloat32Array(sizes):
		return false
	var error: float = TypedRead.num_of(TypedRead.meta(crown, WOOD_ERROR), 0.0)
	if error <= 0.0 or error * sizes[-1] >= (source as AABB).size.y:
		return false
	var leaves := crown.surface_get_material(LEAVES) as StandardMaterial3D
	if leaves == null or leaves.albedo_texture == null or leaves.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		return false
	if not leaves.has_meta(Palette.CANOPY_CUTOUT) or TypedRead.meta(leaves, PlantColours.MODEL) != PlantColours.key_of(path):
		return false
	var levels := TypedRead.arr_of(TypedRead.meta(crown, &"level_indices"))
	if levels.size() != SURFACES:
		return false
	for surface: int in SURFACES:
		if not GpuReadback.kept(crown, surface) or crown.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		var steps := TypedRead.arr_of(levels[surface])
		if steps.size() != sizes.size():
			return false
		var count: int = crown.surface_get_array_len(surface)
		var base: int = crown.surface_get_array_index_len(surface)
		for step: Variant in steps:
			if not step is PackedInt32Array:
				return false
			var indices: PackedInt32Array = step
			if indices.is_empty() or indices.size() >= base or indices.size() % 3 != 0:
				return false
			for index: int in indices:
				if index < 0 or index >= count:
					return false
	return true

static func build(crown: ArrayMesh, full: Mesh, path: String, shift: Vector3, grown: float, keys: Array[float]) -> Mesh:
	var bark_surface: int = TypedRead.int_val(TypedRead.meta(crown, &"bark_surface"), 0)
	if bark_surface < 0 or bark_surface >= full.get_surface_count() or (full.get_surface_count() > 1 and not crown.has_meta(&"bark_surface")):
		return null
	var original := full.surface_get_material(bark_surface) as StandardMaterial3D
	if original == null:
		return null
	var bark := original.duplicate() as StandardMaterial3D
	bark.resource_name = "wood"
	bark.set_meta(PlantColours.MODEL, PlantColours.key_of(path))
	var stood := Transform3D(Basis.from_scale(Vector3.ONE * grown), shift * grown)
	var levels := TypedRead.arr_of(TypedRead.meta(crown, &"level_indices"))
	var tree := ArrayMesh.new()
	for surface: int in SURFACES:
		var arrays := GpuReadback.arrays(crown, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		arrays[Mesh.ARRAY_VERTEX] = stood * points
		var steps := TypedRead.arr_of(levels[surface])
		var lods: Dictionary[float, PackedInt32Array] = {}
		for level: int in keys.size():
			var by_error: bool = surface == WOOD and level == 0
			lods[TypedRead.num_of(TypedRead.meta(crown, WOOD_ERROR)) * grown if by_error else keys[level]] = steps[level]
		GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		tree.surface_set_material(surface, bark if surface == WOOD else crown.surface_get_material(surface))
	tree.custom_aabb = stood * full.get_aabb()
	tree.set_meta(Palette.CANOPY_CUTOUT, true)
	return tree

static func sparing(whole: ArrayMesh) -> ArrayMesh:
	var spare := ArrayMesh.new()
	for surface: int in whole.get_surface_count():
		var arrays := GpuReadback.arrays(whole, surface)
		var levels: Dictionary = FarLevels.own_levels(whole, surface)
		var keys: Array = levels.keys()
		keys.sort()
		if not keys.is_empty():
			arrays[Mesh.ARRAY_INDEX] = levels[keys[0]]
			levels.erase(keys[0])
		GpuReadback.add_surface(spare, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		spare.surface_set_material(surface, whole.surface_get_material(surface))
	spare.custom_aabb = whole.custom_aabb
	spare.set_meta(Palette.CANOPY_CUTOUT, true)
	return spare
