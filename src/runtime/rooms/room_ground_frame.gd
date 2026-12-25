class_name RoomGroundFrame
extends RefCounted



static func ground_here(view: MapRoomView, point: Vector3) -> float:
	return DrawnGround.in_room(view, view.segment * point)

static func ground_basis(relief: float) -> Basis:
	if relief >= 1.0 - ReliefMaths.NONE_EPSILON or relief <= 0.0:
		return Basis.IDENTITY
	return Basis.from_scale(Vector3(1.0 / relief, 1.0, 1.0 / relief))

static func whole_ground(relief: float) -> Transform3D:
	return Transform3D(ground_basis(relief), Vector3.ZERO)

static func make_ground(view: MapRoomView, relief: float) -> void:
	if view.ground == null or not is_instance_valid(view.ground):
		view.ground = Node3D.new()
		view.ground.name = "Ground"
		view.add_child(view.ground)
	view.ground.transform = whole_ground(relief)

const LAND_FRAME: StringName = &"LandFrame"

static func land_frame(view: MapRoomView, parent: Node3D = null) -> Node3D:
	var holder_parent: Node3D = parent if parent != null else ground_node(view)
	var holder := holder_parent.get_node_or_null(NodePath(String(LAND_FRAME))) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = LAND_FRAME
		holder_parent.add_child(holder)
	holder.transform = Transform3D(land_basis(view), Vector3.ZERO)
	return holder

static func land_basis(view: MapRoomView) -> Basis:
	if view._catalogue == null or view._catalogue.layout == null or not view._catalogue.layout.room_table.has(view.id):
		return Basis.IDENTITY
	var drawn: Basis = RectIndex.size_basis(view._catalogue.layout, view.id) * ground_node(view).transform.basis
	return Basis.IDENTITY if drawn.is_equal_approx(Basis.IDENTITY) else drawn.inverse()

static func ground_node(view: MapRoomView) -> Node3D:
	if view.ground == null or not is_instance_valid(view.ground):
		make_ground(view, 1.0)
	return view.ground

static func from_ground(view: MapRoomView, point: Vector3) -> Vector3:
	return (view.ground.transform * point) if view.ground != null and is_instance_valid(view.ground) else point

static func ground_segment(view: MapRoomView) -> Transform3D:
	return (view.ground.transform if view.ground != null and is_instance_valid(view.ground) else Transform3D.IDENTITY) * view.land_segment

static func ground_side(view: MapRoomView, surface: Node3D, side: int) -> Node3D:
	var key: int = surface.get_instance_id()
	var found: Node3D = view.ground_twins.get(key)
	if found != null and is_instance_valid(found):
		return found
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	if holder == null or not is_instance_valid(holder):
		holder = Node3D.new()
		holder.name = "Side%d" % side
		ground_node(view).add_child(holder)
		view.ground_sides[side] = holder
	var lift: float = 0.0
	var walk: Node = surface
	while walk != null and walk != view:
		if walk is Node3D:
			lift += (walk as Node3D).position.y
		walk = walk.get_parent()
	if surface.has_meta("piece"):
		found = Node3D.new()
		found.name = "Piece%d" % holder.get_child_count()
		found.transform = view.land_segment
		found.position.y += lift
		holder.add_child(found)
	else:
		found = holder
		found.position.y = lift
	view.ground_twins[key] = found
	return found

static func show_side(view: MapRoomView, surface: Node3D, shown: bool) -> void:
	var found: Node3D = view.ground_twins.get(surface.get_instance_id())
	if found != null and is_instance_valid(found):
		found.visible = shown

static func ground_holders(view: MapRoomView, side: int) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	if holder != null and is_instance_valid(holder):
		found.append(holder)
		for child: Node in holder.get_children():
			if child is Node3D and str(child.name).begins_with("Piece"):
				found.append(child as Node3D)
	return found

static func ground_pieces(view: MapRoomView, side: int) -> Array[Node]:
	var found: Array[Node] = []
	for holder: Node3D in ground_holders(view, side):
		for child: Node in holder.get_children():
			if not (holder == view.ground_sides[side] and str(child.name).begins_with("Piece")):
				found.append(child)
	return found

static func side_ground(view: MapRoomView, side: int, path: String) -> Node:
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	return holder.get_node_or_null(path) if holder != null and is_instance_valid(holder) else null

static func shaped_ground(view: MapRoomView) -> bool:
	return view.ground_facts.has_relief()

static func lowest_ground(view: MapRoomView, point: Vector3, reach: float, tangent: Vector3, normal: Vector3, across: bool = false) -> float:
	var lowest: float = foot_ground(view, point) if across else ground_here(view, point)
	if not across and not shaped_ground(view):
		return lowest
	for offset: Vector3 in [tangent * reach, -tangent * reach, normal * reach, -normal * reach]:
		lowest = minf(lowest, foot_ground(view, point + offset) if across else ground_here(view, point + offset))
	if across:
		for offset: Vector3 in [tangent + normal, tangent - normal, -tangent + normal, -tangent - normal]:
			lowest = minf(lowest, foot_ground(view, point + offset * reach))
	return lowest

static func foot_ground(view: MapRoomView, point: Vector3) -> float:
	var own: float = ground_here(view, point)
	if view._catalogue == null or view.id.is_empty():
		return own
	var at: Vector3 = ground_node(view).transform.affine_inverse() * (view.segment * point)
	return foot_at(view, Vector2(at.x, at.z), own)

static func foot_at(view: MapRoomView, q: Vector2, own: float) -> float:
	var ctx: Dictionary = soil_context(view)
	if not ctx.has(LAND_GRID):
		ctx[LAND_GRID] = view._catalogue != null and not view.id.is_empty() and view._catalogue.layout.has_land() \
			and ElevationRead.on_grid(view._catalogue.layout, view.id)
	if bool(ctx[LAND_GRID]):
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(q.x, 0.0, q.y)
		var grid_local: float = SoilSkirt.local_y(ctx, q, view._catalogue.layout.ground.at(spot.x, spot.z))
		if grid_local < own - 0.01:
			return grid_local - FOOT_MARGIN
	if absf(q.x) <= Grid.SIZE * 0.5 and absf(q.y) <= Grid.SIZE * 0.5 and SoilSkirt.cut_by(ctx, q) == SoilSkirt.DRAWN:
		return own
	var nearest: int = 0
	var past: Array[float] = [-q.x, -q.y, q.x, q.y]
	for side: int in range(1, 4):
		if past[side] > past[nearest]:
			nearest = side
	if bool((ctx["closed"] as Array)[nearest]):
		return own
	var there: float = SoilSkirt.ground_at(ctx, q, SoilSkirt.world_y(ctx, q, own))
	if is_nan(there):
		return own
	var lower: float = SoilSkirt.local_y(ctx, q, there)
	return minf(own, lower - FOOT_MARGIN) if lower < own - 0.01 else own

const LAND_GRID: StringName = &"land_grid"
const FEET: StringName = &"feet"
const FOOT_KEY_STEP: float = 0.001

const FOOT_MARGIN: float = 0.25

const WALL_SINK: float = 0.35

static func soil_context(view: MapRoomView) -> Dictionary:
	if view.soil.is_empty() and view._catalogue != null:
		view.soil = SoilSkirt.context(view, view._catalogue, view._overlay)
	return view.soil

static func reach_to_ground(view: MapRoomView, node: MeshInstance3D) -> void:
	if node == null or node.mesh == null or view._catalogue == null or not node.is_inside_tree():
		return
	var into: Transform3D = ground_node(view).global_transform.affine_inverse()
	var to_ground: Transform3D = into * node.global_transform
	var box: AABB = node.mesh.get_aabb()
	var bottom: float = INF
	for k: int in range(8):
		bottom = minf(bottom, (to_ground * box.get_endpoint(k)).y)
	var ctx: Dictionary = soil_context(view)
	if not ctx.has(FEET):
		ctx[FEET] = {}
	var feet: Dictionary = ctx[FEET]
	var lowest: float = INF
	var base: float = box.position.y
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 0.5, 1.0]:
			var at: Vector3 = to_ground * Vector3(box.position.x + box.size.x * u, base, box.position.z + box.size.z * v)
			var q := Vector2(at.x, at.z)
			var key := Vector2i(roundi(q.x / FOOT_KEY_STEP), roundi(q.y / FOOT_KEY_STEP))
			if not feet.has(key):
				feet[key] = foot_at(view, q, SoilSkirt.own_height(ctx, q.clamp(Vector2(-8.0, -8.0), Vector2(8.0, 8.0))))
			lowest = minf(lowest, float(feet[key]))
	if lowest >= bottom - 0.01:
		return
	var per: float = (into * (node.get_parent() as Node3D).global_transform).basis.y.y
	if absf(per) < 0.0001:
		return
	var drop: float = (bottom - lowest + WALL_SINK) / per
	var tall: float = box.size.y * absf(node.scale.y)
	if tall > 0.01 and (tall + drop) / tall > RoomSides.FACE_STRETCH_MOST and DoorArch.of(node) == null \
			and not RoomSides.piece_kind(node) in DoorArch.WAY_PIECES.values():
		var plain: Mesh = RoomSides.course_of(node)
		var cliff: bool = drop > tall * FOOT_STACK_MOST
		for course: MeshInstance3D in stack_courses(node, minf(drop, tall * FOOT_COURSES_MOST) if cliff else drop,
				1 if cliff else maxi(1, roundi(drop / tall)), false, plain):
			if plain != null:
				WallPieceFacts.set_kind(course, "wall_half" if RoomSides.piece_kind(node) == "wall_half" else "wall")
			course.set_meta(FOOT_COURSE, true)
		return
	reach_down(node, drop)

static func stack_courses(node: MeshInstance3D, amount: float, count: int, upward: bool, plain: Mesh = null, from: float = NAN) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	if node == null or node.mesh == null or amount <= 0.001 or count < 1:
		return made
	var box: AABB = node.mesh.get_aabb()
	var mesh: Mesh = plain if plain != null else node.mesh
	var own: AABB = mesh.get_aabb()
	var stands: float = node.transform.basis.y.y
	var tall: float = own.size.y * absf(stands)
	if tall <= 0.01:
		return made
	var each: float = amount / count
	var level: float = from if not is_nan(from) else node.position.y + (box.end.y if upward else box.position.y) * stands
	for k: int in range(count):
		var course: MeshInstance3D = node.duplicate() as MeshInstance3D
		course.name = ("Rise%d" if upward else "Course%d") % k
		course.mesh = mesh
		node.get_parent().add_child(course)
		var basis: Basis = node.transform.basis
		basis.y *= each / tall
		course.transform.basis = basis
		if upward:
			course.position.y = level + k * each - own.position.y * basis.y.y
		else:
			course.position.y = level - k * each - own.end.y * basis.y.y
		made.append(course)
	return made

const FOOT_COURSES_MOST: float = 1.0

const FOOT_STACK_MOST: float = 5.0

const FOOT_COURSE: StringName = &"foot_course"

static func refit_course(course: MeshInstance3D) -> void:
	if course == null or course.mesh == null or not course.has_meta(FOOT_COURSE):
		return
	var plain: Mesh = RoomSides.course_of(course)
	if plain == null or plain == course.mesh:
		return
	var was: AABB = course.mesh.get_aabb()
	var now: AABB = plain.get_aabb()
	if now.size.y <= 0.01:
		return
	var basis: Basis = course.transform.basis
	var top: float = course.position.y + was.end.y * basis.y.y
	basis.y *= was.size.y / now.size.y
	course.transform.basis = basis
	course.position.y = top - now.end.y * basis.y.y
	course.mesh = plain
	WallPieceFacts.set_kind(course, "wall_half" if RoomSides.piece_kind(course) == "wall_half" else "wall")

static func reach_down(node: Node3D, drop: float) -> void:
	var shape := node as MeshInstance3D
	if node == null or drop <= 0.001 or shape == null or shape.mesh == null:
		return
	var box: AABB = shape.mesh.get_aabb()
	var tall: float = box.size.y * node.scale.y
	if tall <= 0.01:
		return
	var top: float = node.position.y + box.end.y * node.scale.y
	node.scale.y *= (tall + drop) / tall
	node.position.y = top - box.end.y * node.scale.y

static func ground_slope(view: MapRoomView, point: Vector3, tangent: Vector3, normal: Vector3, reach: float = 1.0) -> Vector3:
	if not shaped_ground(view):
		return Vector3.ZERO
	var across: float = (ground_here(view, point + normal * reach) - ground_here(view, point - normal * reach)) * 0.5 / reach
	var along: float = (ground_here(view, point + tangent * reach) - ground_here(view, point - tangent * reach)) * 0.5 / reach
	return normal * across + tangent * along

static func lie_on_slope(view: MapRoomView, node: Node3D, slope: Vector3, reach: float, tangent: Vector3, normal: Vector3, max_lean: float,
		across: bool = false) -> float:
	var up: Vector3 = (Vector3.UP - slope).normalized()
	var lean: float = Vector3.UP.angle_to(up)
	if lean > max_lean:
		up = Vector3.UP.slerp(up, max_lean / lean)
	if lean > 0.0001:
		node.transform.basis = Basis(Quaternion(Vector3.UP, up)) * node.transform.basis
	return base_ground(view, node.position, up, reach, reach, tangent, normal, across)

static func base_ground(view: MapRoomView, point: Vector3, up: Vector3, along: float, across: float, tangent: Vector3, normal: Vector3,
		beyond: bool = false) -> float:
	var lowest: float = INF
	for offset: Vector3 in [Vector3.ZERO, tangent * along, -tangent * along, normal * across, -normal * across,
			(tangent * along + normal * across) * 0.7, (tangent * along - normal * across) * 0.7,
			(normal * across - tangent * along) * 0.7, -(tangent * along + normal * across) * 0.7]:
		var base: float = -(up.x * offset.x + up.z * offset.z) / up.y
		lowest = minf(lowest, (foot_ground(view, point + offset) if beyond else ground_here(view, point + offset)) - base)
	return lowest
