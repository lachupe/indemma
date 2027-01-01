class_name FrontFooting
extends RefCounted

const META: StringName = &"front_footing"
const LOWEST_SHARE: float = 0.08


static func lay(icon: PortalIcon, ground: Callable) -> float:
	if not ground.is_valid() or icon.has_meta(BuildingFront.ON_WATER):
		return 0.0
	var base: Dictionary = base_of(icon)
	if base.is_empty():
		return 0.0
	var top: float = base["top"]
	var rise: float = icon.transform.basis.y.length()
	var soil := func(point: Vector2) -> float:
		var at: Vector3 = icon.transform * Vector3(point.x, top, point.y)
		return top + (float(ground.call(at)) - at.y) / rise
	var skirt: ArrayMesh = ModelFooting.house_skirt(base["outline"] as PackedVector2Array, top, soil, rise, true)
	if skirt == null:
		return 0.0
	DrawReach.cast(icon.add_piece(skirt, Transform3D.IDENTITY, base["material"] as Material, Placement.FOOT))
	var depth: float = skirt.get_aabb().size.y * rise
	icon.set_meta(META, depth)
	return depth


static func base_of(icon: PortalIcon) -> Dictionary:
	var feet: Array[MeshInstance3D] = []
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child) and (child as MeshInstance3D).mesh != null:
			feet.append(child as MeshInstance3D)
	var material: Material = feet[0].material_override if not feet.is_empty() else HouseScans.material_for("stone")
	var pieces: Array[MeshInstance3D] = feet
	if feet.is_empty():
		for piece: MeshInstance3D in icon.pieces:
			if piece.mesh != null and not piece.has_meta(HouseDoor.LEAF):
				pieces.append(piece)
	var box := AABB()
	for piece: MeshInstance3D in pieces:
		var part: AABB = piece.transform * piece.mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var points := PackedVector2Array()
	for piece: MeshInstance3D in pieces:
		for surface: int in piece.mesh.get_surface_count():
			for vertex: Vector3 in GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var at: Vector3 = piece.transform * vertex
				if at.y <= box.position.y + box.size.y * LOWEST_SHARE:
					points.append(Vector2(at.x, at.z))
	var outline: PackedVector2Array = Geometry2D.convex_hull(points) if points.size() >= 3 else PackedVector2Array()
	return {} if outline.size() < 4 else {"outline": outline, "top": box.position.y, "material": material}
