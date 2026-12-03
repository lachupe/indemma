class_name ModelSight
extends RefCounted

## Whether a model covers whoever the camera follows, by the model's own triangles (PortalIcon.blocks(), after its box test).
## FIX.624: a model's box was the whole test, and a model with a wide foot (Durin's Tower's snow skirt on the Peak of Zirakzigil
## 38005) took in the body standing beside it, so every look at the body crossed the box and the tower was see-through in every
## view. The line is aimed at the body's middle, the one point every test of what stands in the way aims at (SightCone.figure(),
## FIX.808; it was 0.9 over the feet here and 0.85 everywhere else): a model hides only whoever it covers there.

## The point the line of sight from the camera is aimed at, for a body whose feet are at `feet`.
static func middle(feet: Vector3) -> Vector3:
	return SightCone.figure(feet)

## Whether the line from `from` to the middle of the body at `feet` crosses the triangles of any of `pieces` (world coordinates;
## the engine keeps each mesh's triangle tree with the mesh).
static func covers(pieces: Array, from: Vector3, feet: Vector3) -> bool:
	var aim: Vector3 = middle(feet)
	for piece: Variant in pieces:
		var view := piece as MeshInstance3D
		if view == null or view.mesh == null or view.mesh.get_surface_count() == 0:
			continue
		var shape: TriangleMesh = view.mesh.generate_triangle_mesh()
		var local: Transform3D = view.global_transform.affine_inverse()
		if shape != null and not shape.intersect_segment(local * from, local * aim).is_empty():
			return true
	return false
