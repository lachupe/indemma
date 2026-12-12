# tier: fast
extends "res://tests/test_support.gd"

# The classic trees' cheap far copy (FEAT.300, FarTree): rules, not numbers. For every classic tree NatureKit makes:
# - its arrays are the model's (the far copy adds no vertex: what reads the tree again reads it as before);
# - each surface's far level names only the surface's own vertices, has fewer triangles than the whole, and faces out
#   (each triangle wound as the surface's own, away from the tree's upright axis);
# - a copy (GpuReadback.copy(), as MapFiller's palette copy) keeps the level.
#
#   ./run.sh --headless --script tests/far_tree_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var trees: Array[String] = []
	for piece: String in NatureKit.PIECES:
		if FarTree.wanted(NatureKit.entry_of(piece)) and NatureKit.has(piece):
			trees.append(piece)
	var leveled: int = 0
	var wrong: Array[String] = []
	for piece: String in trees:
		var made: Mesh = NatureMeshes.mesh(piece)
		var node: Node3D = KitLoad.scene(NatureKit.path_of(piece), &"kit.load").instantiate()
		var model: Mesh = NatureMeshes.merged_mesh(node)
		node.free()
		if made == null or model == null or made.get_surface_count() != model.get_surface_count():
			wrong.append("%s: not made" % piece)
			continue
		var levels: Array = made.get_meta(GpuReadback.WHOLE, [])
		var copied: Array = GpuReadback.copy(made).get_meta(GpuReadback.WHOLE, [])
		for surface: int in range(made.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(made, surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if points != GpuReadback.arrays(model, surface)[Mesh.ARRAY_VERTEX]:
				wrong.append("%s surface %d: its vertices are not the model's" % [piece, surface])
			var lods: Dictionary = levels[surface] if surface < levels.size() else {}
			if lods.is_empty():
				continue
			leveled += 1
			if copied.size() <= surface or (copied[surface] as Dictionary) != lods:
				wrong.append("%s surface %d: a copy loses its far level" % [piece, surface])
			var whole: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var middle: Vector3 = made.get_aabb().get_center()
			var front: float = own_front(points, whole, arrays[Mesh.ARRAY_NORMAL])
			for far: PackedInt32Array in lods.values():
				if far.is_empty() or far.size() % 3 != 0 or far.size() >= whole.size():
					wrong.append("%s surface %d: %d far indices for %d" % [piece, surface, far.size(), whole.size()])
				var inward: int = 0
				for t: int in range(0, far.size() - 2, 3):
					if maxi(far[t], maxi(far[t + 1], far[t + 2])) >= points.size():
						wrong.append("%s surface %d: a far corner past its vertices" % [piece, surface])
						break
					var a: Vector3 = points[far[t]]
					var face: Vector3 = (points[far[t + 1]] - a).cross(points[far[t + 2]] - a)
					var centre: Vector3 = (a + points[far[t + 1]] + points[far[t + 2]]) / 3.0
					if signf(face.dot(centre - Vector3(middle.x, centre.y, middle.z))) * front < 0.0:
						inward += 1
				if inward * 3 > far.size() / 3:
					wrong.append("%s surface %d: %d of %d far faces wound inwards" % [piece, surface, inward, far.size() / 3])
	finish(trees, leveled, wrong)

func finish(trees: Array[String], leveled: int, wrong: Array[String]) -> void:
	check(not trees.is_empty() and leveled > 0, "Classic trees with a far level: %d surfaces of %d trees" % [leveled, trees.size()])
	check(wrong.is_empty(), "Each far level names the surface's own vertices, fewer triangles, wound outwards, kept by a copy: %s" % [wrong.slice(0, 8)])
	print("Far tree smoke: %d classic trees, %d surfaces with a far level: %s" % [trees.size(), leveled, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

## Which way a surface's faces are wound outwards: +1 where b - a cross c - a agrees with the corners' normals mostly, else -1
## (+1 without normals).
func own_front(points: PackedVector3Array, order: PackedInt32Array, normals: Variant) -> float:
	if not normals is PackedVector3Array or (normals as PackedVector3Array).size() != points.size():
		return 1.0
	var votes: float = 0.0
	for t: int in range(0, order.size() - 2, 3):
		var a: Vector3 = points[order[t]]
		votes += signf((points[order[t + 1]] - a).cross(points[order[t + 2]] - a).dot((normals as PackedVector3Array)[order[t]]))
	return 1.0 if votes >= 0.0 else -1.0
