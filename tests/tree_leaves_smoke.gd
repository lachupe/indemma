# tier: fast
extends "res://tests/test_support.gd"

# FIX.398: the leaf masses of a room up a tree are the nature kit's own broadleaf crowns, the pieces the forest beside it is made of.
# Rules: on the classic Trees setting a clump is a Nature Kit broadleaf's leaves, on 2k and high the leaves of a kit (grove) tree, never the
# old sphere blob; each is centred in the blob's box (so the callers' reach and scale rules hold) and keeps a material; SideDraw's crown mesh
# is one of them and a textured one keeps its texture under the bake's tone.
#
#   ./run.sh --headless --script tests/tree_leaves_smoke.gd

func run() -> void:
	if not NatureKit.available():
		skip("the nature kit is not installed")
		return
	var blob: Mesh = TerrainDressing.crown_mesh()
	var box: AABB = blob.get_aabb()
	for setting: String in GraphicsSettings.TREE_CHOICES:
		ProjectSettings.set_setting("indemma/tree_kit", setting)
		NatureMeshes.forget_made()   # the level moved, as SideDraw.follow_trees() does
		for pick: int in range(4):
			var piece: String = TreeLeaves.piece_for(pick)
			check(NatureKit.has(piece), "%s pick %d: the piece %s is a kit piece" % [setting, pick, piece])
			if NatureKit.has(ModelSet.LEAF_CROWN):
				# PERF.35: the model set's leaf crown on every setting
				check_eq(piece, ModelSet.LEAF_CROWN, "%s pick %d: the leaf crown of the model set" % [setting, pick])
			else:
				check(TreeLeaves.is_trial_piece(piece), "%s pick %d: %s is a kit tree of the trial" % [setting, pick, piece])
			var crown: Mesh = TreeLeaves.crown(pick)
			check(crown != null and not is_same(crown, blob), "%s pick %d: the crown is a kit mesh, not the sphere blob" % [setting, pick])
			if crown == null:
				continue
			check(crown.get_surface_count() == 1 and crown.surface_get_material(0) != null, "%s pick %d: one surface with a material" % [setting, pick])
			var got: AABB = crown.get_aabb()
			check(got.size.is_equal_approx(box.size) and got.get_center().is_equal_approx(box.get_center()),
				"%s pick %d: the crown fills the blob's box (%s vs %s)" % [setting, pick, got, box])
			check(is_same(crown, TreeLeaves.crown(pick)), "%s pick %d: the same crown again (kept on the tree's mesh)" % [setting, pick])
		var leaf := TreeLeaves.crown(0).surface_get_material(0) as StandardMaterial3D
		check(leaf != null and leaf.albedo_texture != null, "%s: a kit tree's leaves keep their texture" % setting)
	ProjectSettings.set_setting("indemma/tree_kit", "")
	end_test(0)
