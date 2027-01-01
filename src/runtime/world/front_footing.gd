class_name FrontFooting
extends RefCounted

const META: StringName = &"front_footing"
const LOWEST_SHARE: float = 0.08
const AIR_LEAST: float = 0.08
## The looks of whole models that stand on no wall, so no stone goes under them.
const WALL_LESS: Array[String] = ["tent", "tree", "smial", "shelter"]


## Whether a front gets a footing: a house built from the kit, or a house or hut drawn as one whole model with walls.
static func wanted(icon: PortalIcon) -> bool:
	if icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		return true
	return icon.has_meta(PortalIcon.ENTRANCE_META) and icon.kind in ["house", "hut"] and not icon.earthen \
		and EntranceModels.look_of_piece(str(icon.get_meta(PortalIcon.ENTRANCE_META))) not in WALL_LESS


static func lay(icon: PortalIcon, ground: Callable) -> float:
	if not ground.is_valid() or icon.has_meta(BuildingFront.ON_WATER) or icon.has_meta(META):
		return 0.0
	var feet: Array[MeshInstance3D] = feet_of(icon)
	var pieces: Array[MeshInstance3D] = feet if not feet.is_empty() else body_of(icon)
	var box: AABB = box_of(pieces)
	if box.size == Vector3.ZERO:
		return 0.0
	var top: float = box.position.y
	var rise: float = icon.transform.basis.y.length()
	var soil := func(point: Vector2) -> float:
		var at: Vector3 = icon.transform * Vector3(point.x, top, point.y)
		return top + (float(ground.call(at)) - at.y) / rise
	var lowest: float = ModelFooting.sample_site(box, Transform3D.IDENTITY, soil).x
	if not is_finite(lowest) or (top - lowest) * rise <= AIR_LEAST:
		return 0.0
	var outline: PackedVector2Array = outline_of(pieces, top + box.size.y * LOWEST_SHARE)
	var skirt: ArrayMesh = ModelFooting.house_skirt(outline, top, soil, rise, true)
	if skirt == null:
		return 0.0
	var material: Material = feet[0].material_override if not feet.is_empty() else HouseScans.material_for("stone")
	DrawReach.cast(icon.add_piece(skirt, Transform3D.IDENTITY, material, Placement.FOOT))
	var depth: float = skirt.get_aabb().size.y * rise
	icon.set_meta(META, depth)
	return depth


static func feet_of(icon: PortalIcon) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child) and (child as MeshInstance3D).mesh != null:
			out.append(child as MeshInstance3D)
	return out


static func body_of(icon: PortalIcon) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in icon.pieces:
		if piece.mesh != null and not piece.has_meta(HouseDoor.LEAF):
			out.append(piece)
	return out


static func box_of(pieces: Array[MeshInstance3D]) -> AABB:
	var box := AABB()
	for piece: MeshInstance3D in pieces:
		var part: AABB = piece.transform * piece.mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


static func outline_of(pieces: Array[MeshInstance3D], most: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for piece: MeshInstance3D in pieces:
		if (piece.transform * piece.mesh.get_aabb()).position.y > most:
			continue
		for surface: int in piece.mesh.get_surface_count():
			for vertex: Vector3 in GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var at: Vector3 = piece.transform * vertex
				if at.y <= most:
					points.append(Vector2(at.x, at.z))
	return Geometry2D.convex_hull(points) if points.size() >= 3 else PackedVector2Array()
