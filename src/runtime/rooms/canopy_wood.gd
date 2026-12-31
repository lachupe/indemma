class_name CanopyWood
extends RefCounted
const LapSpy_canopy_wood = preload("res://tools/lap_spy.gd")

const CROWN_HIGH := Vector2(8.2, 10.2)

static func close(room: MapRoomView, rng: RandomNumberGenerator, catalogue: MapCatalogue, tier: StringName,
		groups: Dictionary[String, Array]) -> void:
	LapSpy_canopy_wood.lap("canopy_wood:8")
	var middles: Array[Vector3] = []
	LapSpy_canopy_wood.lap("canopy_wood:9")
	match tier:
		Canopy.CLOSED:
			LapSpy_canopy_wood.lap("canopy_wood:11")
			for spot: Vector2 in [Vector2.ZERO, Vector2(0.0, -5.0), Vector2(0.0, 5.0), Vector2(-5.0, 0.0), Vector2(5.0, 0.0)]:
				LapSpy_canopy_wood.lap("canopy_wood:12")
				middles.append(Vector3(spot.x + rng.randf_range(-1.0, 1.0), rng.randf_range(CROWN_HIGH.x, CROWN_HIGH.y), spot.y + rng.randf_range(-1.0, 1.0)))
		Canopy.SHADED:
			LapSpy_canopy_wood.lap("canopy_wood:14")
			var ring: Array[Vector3] = []
			LapSpy_canopy_wood.lap("canopy_wood:15")
			for side: int in CanopyStand.closed_sides(catalogue, room.id, DiscoveryPolicy.of(catalogue)):
				LapSpy_canopy_wood.lap("canopy_wood:16")
				ring.append(CanopyStand.side_normal(side) * 6.0)
			LapSpy_canopy_wood.lap("canopy_wood:17")
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				LapSpy_canopy_wood.lap("canopy_wood:18")
				ring.append(corner * 5.2)
			LapSpy_canopy_wood.lap("canopy_wood:19")
			for at: Vector3 in ring.slice(0, 3):
				LapSpy_canopy_wood.lap("canopy_wood:20")
				middles.append(at + Vector3.UP * rng.randf_range(CROWN_HIGH.x - 0.6, CROWN_HIGH.y - 0.6))
		Canopy.LONE:
			LapSpy_canopy_wood.lap("canopy_wood:22")
			var trunks: Array[Transform3D] = []
			LapSpy_canopy_wood.lap("canopy_wood:23")
			for kind: String in groups:
				LapSpy_canopy_wood.lap("canopy_wood:24")
				if NatureKit.is_tree(kind):
					LapSpy_canopy_wood.lap("canopy_wood:25")
					for pose: Transform3D in groups[kind]:
						LapSpy_canopy_wood.lap("canopy_wood:26")
						if pose.origin.length() > 5.0:
							LapSpy_canopy_wood.lap("canopy_wood:27")
							trunks.append(pose)
			LapSpy_canopy_wood.lap("canopy_wood:28")
			for i: int in range(mini(3, maxi(2, trunks.size())) if not trunks.is_empty() else 0):
				LapSpy_canopy_wood.lap("canopy_wood:29")
				var pose: Transform3D = trunks[i % trunks.size()]
				LapSpy_canopy_wood.lap("canopy_wood:30")
				var inward: Vector3 = -Vector3(pose.origin.x, 0.0, pose.origin.z).normalized()
				LapSpy_canopy_wood.lap("canopy_wood:31")
				var turn: Vector3 = inward.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
				LapSpy_canopy_wood.lap("canopy_wood:32")
				middles.append(Vector3(pose.origin.x, 0.0, pose.origin.z) + turn * rng.randf_range(3.0, 4.5) + Vector3.UP * rng.randf_range(9.0, 10.5))
	LapSpy_canopy_wood.lap("canopy_wood:33")
	if middles.is_empty():
		LapSpy_canopy_wood.lap("canopy_wood:34")
		return
	LapSpy_canopy_wood.lap("canopy_wood:35")
	var ground: Callable = Placement.view_ground(room)
	LapSpy_canopy_wood.lap("canopy_wood:36")
	var placements: Array[Transform3D] = []
	LapSpy_canopy_wood.lap("canopy_wood:37")
	var grounds := PackedFloat32Array()
	LapSpy_canopy_wood.lap("canopy_wood:38")
	for middle: Vector3 in middles:
		LapSpy_canopy_wood.lap("canopy_wood:39")
		var at := Vector3(middle.x, 0.0, middle.z)
		LapSpy_canopy_wood.lap("canopy_wood:40")
		var reach: float = rng.randf_range(2.8, 3.6)
		LapSpy_canopy_wood.lap("canopy_wood:41")
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(reach, reach * rng.randf_range(0.35, 0.45), reach * rng.randf_range(0.8, 1.1)))
		LapSpy_canopy_wood.lap("canopy_wood:42")
		grounds.append(float(ground.call(at)))
		LapSpy_canopy_wood.lap("canopy_wood:43")
		placements.append(Transform3D(basis, at + Vector3.UP * (grounds[-1] + middle.y)))
	LapSpy_canopy_wood.lap("canopy_wood:44")
	WoodCrowns.hang(room, catalogue, placements, grounds, rng, false, groups)
