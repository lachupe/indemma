# tier: fast
extends "res://tests/test_support.gd"

const Oak = preload("res://src/runtime/rooms/platform_oak.gd")

var failed: bool = false

func run() -> void:
	var scene := load(Oak.PATH) as PackedScene
	var source := NatureMeshes.geometry_of_scene(scene)
	var atlas := load(Oak.ATLAS) as Texture2D
	check(source != null and atlas != null, "the platform oak and broadleaf atlas load")
	if source != null and atlas != null:
		_check_tree(source, atlas)
		var centered := NatureMeshes.from_scene(scene, {"path": Oak.PATH, "centre": true})
		check(Oak.build(centered, atlas) != null, "the centred stair and room oak can use the same crown")
		check(Oak.build(source, null) == null, "a missing atlas leaves the original tree available")
		check(Oak.build(BoxMesh.new(), atlas) == null, "a stand-in cannot be mistaken for the oak")
	end_test(1 if failed else 0)

func _check_tree(source: Mesh, atlas: Texture2D) -> void:
	var original := source.surface_get_material(0) as StandardMaterial3D
	var before := GpuReadback.arrays(source, 0)
	var tree := Oak.build(source, atlas)
	check(tree != null and tree.get_surface_count() == 2, "the exterior oak separates wood from leaves")
	if tree == null or tree.get_surface_count() != 2:
		return
	check(tree.get_aabb().is_equal_approx(source.get_aabb()), "the model keeps the original shell scale and deck placement")
	var wood := GpuReadback.arrays(tree, Oak.WOOD)
	check_eq((wood[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 3369 * 3, "the trunk, deck and ladder keep every wooden triangle")
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		check(wood[slot] == before[slot], "original wood data kept in slot %d" % slot)
	check(GpuReadback.arrays(source, 0)[Mesh.ARRAY_INDEX] == before[Mesh.ARRAY_INDEX], "the source index buffer remains intact")
	var bark := tree.surface_get_material(Oak.WOOD) as StandardMaterial3D
	var leaf := tree.surface_get_material(Oak.LEAVES) as StandardMaterial3D
	check(bark != original and bark.albedo_texture == original.albedo_texture and bark.resource_name == "wood", "the original painted wood stays on the opaque surface")
	check(leaf.albedo_texture == atlas and leaf.has_meta(Palette.CANOPY_CUTOUT) and leaf.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "broadleaf cutouts cover the crown")
	var foliage := GpuReadback.arrays(tree, Oak.LEAVES)
	var points: PackedVector3Array = foliage[Mesh.ARRAY_VERTEX]
	var frame := source.get_aabb().grow(0.001)
	for point: Vector3 in points:
		if not frame.has_point(point):
			check(false, "the canopy stays in the oak's envelope")
			break
	var parts := Oak.parts(tree)
	check(parts.size() == 2 and Oak.parts(tree) == parts, "the portal can reuse the same two pieces across fades")
	if parts.size() != 2:
		return
	var keys := NatureMeshes.lod_keys(source.get_aabb().size.y, 2)
	for surface: int in 2:
		var part := parts[surface]
		check(part.get_surface_count() == 1 and part.surface_get_material(0) == tree.surface_get_material(surface), "portal material follows its surface")
		var levels := FarLevels.own_levels(tree, surface)
		check(levels.keys() == keys and levels == FarLevels.own_levels(part, 0), "the portal retains the two original reduction thresholds and indices")
		var count := tree.surface_get_array_index_len(surface)
		for key: float in levels:
			var indices: PackedInt32Array = levels[key]
			check(indices.size() > 0 and indices.size() < count, "each more distant level draws fewer triangles")
			count = indices.size()
