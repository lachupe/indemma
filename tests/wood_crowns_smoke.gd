# tier: fast
extends "res://tests/test_support.gd"

# FIX.2016: a crown hung over a wood is the leaf mass of the tree it hangs on (TreeLeaves, FIX.398), never the placeholder ball
# (TerrainDressing.crown_mesh()), in that tree's own leaf material; one that has none of its tree's leaves within its own radius
# is not drawn.
#
#   ./run.sh --headless --script tests/wood_crowns_smoke.gd

func run() -> void:
	if not NatureKit.available():
		skip("the nature kit is not installed")
		return
	for setting: String in GraphicsSettings.TREE_CHOICES:
		ProjectSettings.set_setting("indemma/tree_kit", setting)
		NatureMeshes.forget_made()
		check_setting(setting)
	ProjectSettings.set_setting("indemma/tree_kit", "")
	end_test(0)

func check_setting(setting: String) -> void:
	var looks: Dictionary = NatureKit.trial_looks()
	var kinds: Array[String] = [NatureKit.trial_swap(looks, "tree_broadleaf", 0), NatureKit.trial_swap(looks, "tree_conifer", 0)]
	var view := MapRoomView.new()
	view.kit_tint = Palette.COUNTRY
	var tone: RoomTone = RoomTone.of_view(view)
	var groups: Dictionary[String, Array] = {}
	var placements: Array[Transform3D] = []
	for i: int in range(kinds.size()):
		var kind: String = kinds[i]
		var pose := Transform3D(Basis.from_scale(Vector3.ONE * 4.0), Vector3(i * 40.0, 0.0, 0.0))
		groups[kind] = [pose]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = TerrainDressing.canopy_mesh(tone, TerrainDressing.mesh_for(kind), true)
		instances.instance_count = 1
		instances.set_instance_transform(0, pose)
		var batch := MultiMeshInstance3D.new()
		batch.name = "Terrain_" + kind
		batch.multimesh = instances
		view.add_child(batch)
		var height: float = NatureKit.height_of(kind) * 4.0
		var reach: float = NatureMeshes.drawn_radius_of(kind) * 4.0
		var leaf_at: Vector3 = high_point(TerrainDressing.mesh_for(kind), pose, minf(reach * 0.59, 4.4), height * 0.98)
		placements.append(Transform3D(Basis.from_scale(Vector3(3.0, 1.2, 3.0)), leaf_at))
		placements.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.02),
			pose.origin + Vector3(minf(reach * 0.59, 4.4), height * 0.999, 0.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	WoodCrowns.hang(view, null, placements, PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), rng, false, groups)
	var hung: Array[MultiMeshInstance3D] = []
	for child: Node in view.get_children():
		if str(child.name).begins_with(WoodCrowns.NAME):
			hung.append(child)
	var drawn: int = 0
	var textures: Array = []
	for batch: MultiMeshInstance3D in hung:
		var mesh: Mesh = batch.multimesh.mesh
		drawn += batch.multimesh.instance_count
		check(mesh.has_meta(&"tree_leaves"), "%s %s: a tree's leaf mass, not the placeholder ball" % [setting, batch.name])
		var leaf := (batch.material_override if batch.material_override != null else mesh.surface_get_material(0)) as ShaderMaterial
		check(leaf != null and Palette.is_canopy(leaf.shader), "%s %s: it opens from above with the trees" % [setting, batch.name])
		textures.append(leaf.get_shader_parameter("source_texture") if leaf != null else null)
		print("%s %s: %d triangles a crown" % [setting, batch.name, mesh.surface_get_array_index_len(0) / 3 if mesh is ArrayMesh else -1])
	check_eq(hung.size(), kinds.size(), "%s: a batch for each kind of tree %s" % [setting, kinds])
	check_eq(drawn, kinds.size(), "%s: the crown beyond its own radius from the leaves is not drawn" % setting)
	if looks.is_empty() == false:
		check(textures.size() == 2 and textures[0] != null and textures[1] != null and textures[0] != textures[1],
			"%s: needle under the pine, broadleaf under the broadleaf" % setting)
	for i: int in range(kinds.size()):
		WoodCrowns.drop_on(view, (groups[kinds[i]][0] as Transform3D).origin)
	var left: int = 0
	for batch: MultiMeshInstance3D in hung:
		for pose: Transform3D in BatchPoses.of(batch):
			left += 1 if pose.basis.get_scale().x > 0.001 else 0
	check_eq(left, 0, "%s: a taken tree takes its crown" % setting)
	view.free()

## The highest point of `mesh` posed `pose` that stands no further than `out` from the trunk and no higher than `up`: a leaf.
func high_point(mesh: Mesh, pose: Transform3D, out: float, up: float) -> Vector3:
	var best: Vector3 = pose.origin
	for surface: int in range(mesh.get_surface_count()):
		for vertex: Vector3 in GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var at: Vector3 = pose * vertex
			var away: float = Vector2(at.x - pose.origin.x, at.z - pose.origin.z).length()
			if away <= out and at.y - pose.origin.y <= up and at.y > best.y:
				best = at
	return best
