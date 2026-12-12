class_name CanopyWood
extends RefCounted

const CROWN_HIGH := Vector2(8.2, 10.2)

static func close(room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue, tier: StringName,
		groups: Dictionary[String, Array]) -> void:
	var middles: Array[Vector3] = []
	match tier:
		Canopy.CLOSED:
			for spot: Vector2 in [Vector2.ZERO, Vector2(0.0, -5.0), Vector2(0.0, 5.0), Vector2(-5.0, 0.0), Vector2(5.0, 0.0)]:
				middles.append(Vector3(spot.x + rng.randf_range(-1.0, 1.0), rng.randf_range(CROWN_HIGH.x, CROWN_HIGH.y), spot.y + rng.randf_range(-1.0, 1.0)))
		Canopy.SHADED:
			var ring: Array[Vector3] = []
			for side: int in CanopyStand.closed_sides(catalogue, room.id, DiscoveryPolicy.of(catalogue)):
				ring.append(CanopyStand.side_normal(side) * 6.0)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				ring.append(corner * 5.2)
			for at: Vector3 in ring.slice(0, 3):
				middles.append(at + Vector3.UP * rng.randf_range(CROWN_HIGH.x - 0.6, CROWN_HIGH.y - 0.6))
		Canopy.LONE:
			var trunks: Array[Transform3D] = []
			for kind: String in groups:
				if NatureKit.is_tree(kind):
					for pose: Transform3D in groups[kind]:
						if pose.origin.length() > 5.0:
							trunks.append(pose)
			for i: int in range(mini(3, maxi(2, trunks.size())) if not trunks.is_empty() else 0):
				var pose: Transform3D = trunks[i % trunks.size()]
				var inward: Vector3 = -Vector3(pose.origin.x, 0.0, pose.origin.z).normalized()
				var turn: Vector3 = inward.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
				middles.append(Vector3(pose.origin.x, 0.0, pose.origin.z) + turn * rng.randf_range(3.0, 4.5) + Vector3.UP * rng.randf_range(9.0, 10.5))
	if middles.is_empty():
		return
	var ground: Callable = Placement.view_ground(room)
	var placements: Array[Transform3D] = []
	var grounds := PackedFloat32Array()
	for middle: Vector3 in middles:
		var at := Vector3(middle.x, 0.0, middle.z)
		var reach: float = rng.randf_range(2.8, 3.6)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(reach, reach * rng.randf_range(0.35, 0.45), reach * rng.randf_range(0.8, 1.1)))
		grounds.append(float(ground.call(at)))
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + middle.y)))
	WoodCrowns.hang(room, catalogue, placements, grounds, rng, false, groups)
