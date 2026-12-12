class_name LandPoints
extends RefCounted

static func lay_pose(pose: Transform3D, ground: float, lift: float) -> Transform3D:
	return Transform3D(pose.basis, Vector3(pose.origin.x, ground + lift, pose.origin.z))

static func ground_through(layout: MapLayout, origin: Vector3i, to_window: Transform3D) -> Callable:
	return land_through(layout.ground, origin, to_window)

static func land_heights(land: GroundHeight, origin: Vector3i, to_window: Transform3D) -> Callable:
	var back: Transform3D = to_window.affine_inverse()
	var east: float = origin.x * Grid.SIZE
	var south: float = origin.y * Grid.SIZE
	return func(points: PackedVector3Array) -> PackedFloat64Array:
		var flat := PackedVector3Array()
		flat.resize(points.size())
		for i: int in range(points.size()):
			flat[i] = Vector3(points[i].x, 0.0, points[i].z)
		var world: PackedVector3Array = to_window * flat
		for i: int in range(world.size()):
			var at: Vector3 = world[i]
			world[i] = Vector3(at.x, land.land_at_point(at.x + east, at.z - south), at.z)
		var home: PackedVector3Array = back * world
		var out := PackedFloat64Array()
		out.resize(home.size())
		for i: int in range(home.size()):
			out[i] = home[i].y
		return out

static func each_point(single: Callable) -> Callable:
	if not single.is_valid():
		return Callable()
	return func(points: PackedVector3Array) -> PackedFloat64Array:
		var out := PackedFloat64Array()
		out.resize(points.size())
		for i: int in range(points.size()):
			var height: float = single.call(points[i])
			out[i] = height
		return out

static func land_through(land: GroundHeight, origin: Vector3i, to_window: Transform3D) -> Callable:
	var back: Transform3D = to_window.affine_inverse()
	var east: float = origin.x * Grid.SIZE
	var south: float = origin.y * Grid.SIZE
	return func(local: Vector3) -> float:
		var at: Vector3 = to_window * Vector3(local.x, 0.0, local.z)
		var h: float = land.land_at_point(at.x + east, at.z - south)
		return (back * Vector3(at.x, h, at.z)).y
