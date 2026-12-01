# tier: map timeout=2400
extends "res://tests/test_support.gd"

# Every room on the ground under a closed roof of leaves (GroundCanopy: a wood whose words close the crowns over it or that
# the map flags DARK and NO_SUNDEATH, a wood flagged NO_SUNDEATH, open ground whose words put it under trees; MAPEDIT.686/687,
# Dark Clump of Trees 5183) is drawn under crowns (CanopyWood): each room of the rule, built as the window builds it, hangs
# any crowns (Terrain_tree_crown) only on a real leafy tree of its own (WoodCrowns.trunk_under()), in the crowns' material, which
# opens when the camera looks down (palette_canopy.gdshader), every crown's underside well over a person's head, and a wood's
# trees are crowns too. The counts by tier are printed.
# FEAT.319: open ground named for one big tree stands that tree, counted on the distance dial, its foot on the room's floor (at most
# CanopyWood.NAMED_DROP under the ground at its middle): never down a bank, its crowns floating over the room. Every tree batch's
# lod_bias covers its instances' scale (FarLevels.bias_of()): a tree stood many times its model's size keeps its whole mesh far
# off, never its far copy, a stick under its crowns. And a prop set down under its crown (PropSlots.clear_scatter()) leaves it
# standing: only one on its trunk takes it.
#
#   ./run.sh --headless --script tests/ground_canopy_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")

## How far over the ground a crown's underside stays at the least: a person is EntityView.HEIGHT, a little over 1.6.
const CLEAR_HEAD: float = 3.0
## The crown mesh's reach under its middle, in its own unit (TerrainDressing.crown_mesh(): a ball pushed out to 1.12).
const CROWN_DEPTH: float = 1.12

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(MapSource.require(), MapSource.stack([MapSource.OVERLAY]))
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var by_tier: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var tier: StringName = GroundCanopy.of(catalogue, overlay, id)
		if tier != GroundCanopy.NONE:
			if not by_tier.has(tier):
				by_tier[tier] = []
			(by_tier[tier] as Array).append(id)
	var counts: Dictionary = {}
	for tier: StringName in GroundCanopy.TIERS:
		counts[tier] = (by_tier.get(tier, []) as Array).size()
	print("ground canopy: rooms by tier %s" % str(counts))
	check(int(counts[GroundCanopy.CLOSED]) > 0, "the map has closed woods outside the dark woods")
	# The user's own rooms: Dark Clump of Trees, DARK and NO_SUNDEATH, "a canopy which blocks out all external light".
	for id: String in ["5183", "5184", "114450", "114451"]:
		if catalogue.rooms.has(id):
			check(GroundCanopy.of(catalogue, overlay, id) == GroundCanopy.CLOSED, "Dark Clump of Trees %s is a closed wood" % id)
			check(GroundCanopy.gloom(catalogue, overlay, id) > 0.0 and MapLighting.gloom_of(catalogue, overlay, id) >= GroundCanopy.gloom(catalogue, overlay, id),
				"and dim under its crowns: %.2f" % MapLighting.gloom_of(catalogue, overlay, id))
	var floating: Array[String] = []
	var open_crowns: Array[String] = []
	var low: Array[String] = []
	var treeless: Array[String] = []
	var sunk_named: Array[String] = []
	var unbiased: Array[String] = []
	var cleared_named: Array[String] = []
	var stood: Dictionary = {}  # tier -> trunks of each room, for the print
	for tier: StringName in GroundCanopy.TIERS:
		for id: String in by_tier.get(tier, []):
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(catalogue, overlay, id)
			if tier == GroundCanopy.LONE and GroundCanopy.one_tree(catalogue, id):
				var named: Array = view.get_meta(DialRanks.COUNTED, [])
				var ground_at: Callable = Placement.view_ground(view)
				if named.size() != 1 or float(ground_at.call(Vector3.ZERO)) - float(ground_at.call((named[0] as Transform3D).origin)) > CanopyWood.NAMED_DROP + 0.01:
					sunk_named.append(id)
				elif not kept_named(view):
					cleared_named.append(id)
			for child: Node in view.get_children():
				var trees := child as MultiMeshInstance3D
				var piece: String = str(child.name).trim_prefix("Terrain_")
				if trees != null and piece != str(child.name) and (piece.begins_with("tree_") or NatureKit.is_kit_tree(piece)) \
						and trees.lod_bias < FarLevels.bias_of(BatchPoses.of(trees)) - 0.001:
					unbiased.append("%s %s" % [id, piece])
			var crown := view.get_node_or_null("Terrain_tree_crown") as MultiMeshInstance3D
			if crown != null:
				if not on_trees(view, crown):
					floating.append(id)
				if not crowned(crown):
					open_crowns.append(id)
				var ground: Callable = Placement.view_ground(view)
				for pose: Transform3D in BatchPoses.of(crown):
					if pose.origin.y - pose.basis.get_scale().y * CROWN_DEPTH - float(ground.call(pose.origin)) < CLEAR_HEAD:
						low.append(id)
						break
			if tier != GroundCanopy.LONE:
				var trees: int = 0
				for child: Node in view.get_children():
					var batch := child as MultiMeshInstance3D
					if batch == null or batch.name == "Terrain_tree_crown" or not str(batch.name).begins_with("Terrain_"):
						continue
					var piece: String = str(batch.name).trim_prefix("Terrain_")
					if not (piece.begins_with("tree_") or NatureKit.is_kit_tree(piece)):
						continue
					if not crowned(batch):
						open_crowns.append(id)
					trees += batch.multimesh.instance_count
				if trees == 0:
					treeless.append(id)
				if not stood.has(tier):
					stood[tier] = []
				(stood[tier] as Array).append(trees)
				if id in ["5183", "5184", "114450", "114451"]:
					print("ground canopy: %s %s stands %d trees" % [id, tier, trees])
			view.free()
	for tier: StringName in stood:
		var list: Array = stood[tier]
		list.sort()
		print("ground canopy: %s trees per room, least %d, median %d, most %d" % [tier, list[0], list[list.size() / 2], list[-1]])
	check(floating.is_empty(), "every crown is on a real leafy tree of its room: %d rooms not, %s" % [floating.size(), str(floating.slice(0, 20))])
	check(open_crowns.is_empty(), "drawn in the crowns' material, open from above: %d not, %s" % [open_crowns.size(), str(open_crowns.slice(0, 20))])
	check(low.is_empty(), "every crown's underside %.1f or more over the ground: %d lower, %s" % [CLEAR_HEAD, low.size(), str(low.slice(0, 20))])
	check(sunk_named.is_empty(), "a room named for one big tree stands it, counted, its foot on the room's floor: %d not, %s" % [sunk_named.size(), str(sunk_named)])
	check(unbiased.is_empty(), "every tree batch's lod_bias covers its instances' scale (FarLevels.bias_of()): %d not, %s" % [
		unbiased.size(), str(unbiased.slice(0, 20))])
	check(cleared_named.is_empty(), "a prop under the named tree's crown leaves it standing, one on its trunk takes it: %d not, %s" % [
		cleared_named.size(), str(cleared_named)])
	check(treeless.is_empty(), "every closed and shaded wood stands trees: %d bare, %s" % [treeless.size(), str(treeless.slice(0, 20))])
	end_test(1 if failed else 0)

## Whether every crown of `crown` stands on a leafy tree still standing in `view` (WoodCrowns.trunk_under()).
func on_trees(view: MapRoomView, crown: MultiMeshInstance3D) -> bool:
	var groups: Dictionary[String, Array] = {}
	for child: Node in view.get_children():
		var piece: String = str(child.name).trim_prefix("Terrain_")
		if child is MultiMeshInstance3D and piece != str(child.name) and WoodCrowns.leafy(piece):
			var poses: Array = BatchPoses.of(child).slice(0, int(child.get_meta(DialRanks.BASE, BatchPoses.of(child).size())))
			groups[piece] = poses.filter(func(pose: Transform3D) -> bool: return pose.basis.get_scale().x > 0.01)
	var trees: Array[Dictionary] = WoodCrowns.standing(groups)
	for pose: Transform3D in BatchPoses.of(crown):
		if pose.basis.get_scale().x > 0.01 and WoodCrowns.trunk_under(trees, pose.origin).is_empty():
			return false
	return true

## Whether every material of a batch is the crowns' (Palette.canopy()): its override where it has one, else its mesh's surfaces'.
func crowned(batch: MultiMeshInstance3D) -> bool:
	var over := batch.material_override as ShaderMaterial
	if batch.material_override != null:
		return over != null and over.shader == Palette.CANOPY_SHADER
	var mesh: Mesh = batch.multimesh.mesh
	for surface: int in range(mesh.get_surface_count()):
		var material := mesh.surface_get_material(surface) as ShaderMaterial
		if material == null or material.shader == null or material.shader != Palette.CANOPY_SHADER:
			return false
	return true

## Whether `view`'s named tree stays standing with a prop set down under its crown beside the trunk
## (PropSlots.clear_scatter()), and goes with one on its trunk.
func kept_named(view: MapRoomView) -> bool:
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		var piece: String = str(child.name).trim_prefix("Terrain_")
		if batch == null or piece == str(child.name) or not NatureKit.is_tree(piece):
			continue
		var poses: Array = BatchPoses.of(batch)
		for i: int in range(poses.size()):
			var pose: Transform3D = poses[i]
			if not DialRanks.counted_at(view, pose.origin):
				continue
			var trunk: float = NatureKit.radius_of(piece) * pose.basis.get_scale().x * TerrainDressing.TRUNK_SHARE
			var beside: float = trunk + 1.0
			var under: Array[Vector3] = [Vector3(pose.origin.x + beside + 0.5, pose.origin.z, 0.5)]
			PropSlots.clear_scatter(view, under)
			var stood: bool = (BatchPoses.of(batch)[i] as Transform3D).basis.get_scale().x > 0.01
			var on_trunk: Array[Vector3] = [Vector3(pose.origin.x, pose.origin.z, 0.5)]
			PropSlots.clear_scatter(view, on_trunk)
			return stood and (BatchPoses.of(batch)[i] as Transform3D).basis.get_scale().x < 0.01
	return false
