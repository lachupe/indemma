class_name FrontFooting
extends RefCounted

const META: StringName = &"front_footing"
const LOWEST_SHARE: float = 0.08
const AIR_LEAST: float = 0.08
## The share of a house's ground its stone foot covers to be the foot of the whole house.
const CARRIES_SHARE: float = 0.5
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
	var body: Array[MeshInstance3D] = body_of(icon)
	var depth: float = 0.0
	if not carries(feet, body):
		depth = lay_under(icon, body, HouseScans.material_for("stone"), ground)
	if not feet.is_empty():
		depth = maxf(depth, lay_under(icon, feet, stone_of(feet[0]), ground))
	if depth > 0.0:
		icon.set_meta(META, depth)
	return depth


## Lays the stone from the foot of `pieces` down to the land, and says how deep it goes (0 where the land does not fall away).
static func lay_under(icon: PortalIcon, pieces: Array[MeshInstance3D], material: Material, ground: Callable) -> float:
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
	var skirt: ArrayMesh = ModelFooting.house_skirt(outline_of(pieces, top + box.size.y * LOWEST_SHARE), top, soil, rise, true)
	if skirt == null:
		return 0.0
	DrawReach.cast(icon.add_piece(skirt, Transform3D.IDENTITY, material, Placement.FOOT))
	return skirt.get_aabb().size.y * rise


## Whether the stone foot `feet` is the whole house's, and not a doorstep or a chimney's base beside walls that reach lower themselves.
static func carries(feet: Array[MeshInstance3D], body: Array[MeshInstance3D]) -> bool:
	if feet.is_empty():
		return false
	var under: float = 0.0
	for foot: MeshInstance3D in feet:
		var part: Vector3 = (foot.transform * foot.mesh.get_aabb()).size
		under += part.x * part.z
	var over: Vector3 = box_of(body).size
	return under >= over.x * over.z * CARRIES_SHARE


## The stone a footing under `foot` is built of: the foot's own, or plain masonry where that finish follows the grain laid into
## the part's own mesh, which a footing has none of.
static func stone_of(foot: MeshInstance3D) -> Material:
	var own := foot.material_override as ShaderMaterial
	if own == null or own.shader != HouseScans.RELIEF_SHADER or own.get_shader_parameter("own_grain") == true:
		return HouseScans.material_for("stone")
	return own


static func feet_of(icon: PortalIcon) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child) and (child as MeshInstance3D).mesh != null:
			out.append(child as MeshInstance3D)
	return out


static func body_of(icon: PortalIcon) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in icon.pieces:
		if piece.mesh != null and str(piece.get_meta(HouseDoor.LEAF, "")).is_empty():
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
			var vertices: PackedVector3Array = GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX]
			for at: Vector3 in piece.transform * vertices:
				if at.y <= most:
					points.append(Vector2(at.x, at.z))
	return Geometry2D.convex_hull(points) if points.size() >= 3 else PackedVector2Array()
