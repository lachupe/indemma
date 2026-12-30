extends RefCounted


static func over(faces: PackedVector3Array, from: Vector3) -> float:
	var least := INF
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.UP, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3:
			var at: Vector3 = hit
			least = minf(least, at.y - from.y)
	return least
