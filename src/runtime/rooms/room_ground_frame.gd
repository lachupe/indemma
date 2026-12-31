class_name RoomGroundFrame
extends RefCounted
const LapSpy_room_ground_frame = preload("res://tools/lap_spy.gd")



static func ground_here(view: MapRoomView, point: Vector3) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:7")
	return DrawnGround.in_room(view, view.segment * point)

static func ground_basis(relief: float) -> Basis:
	LapSpy_room_ground_frame.lap("room_ground_frame:10")
	if relief >= 1.0 - ReliefMaths.NONE_EPSILON or relief <= 0.0:
		LapSpy_room_ground_frame.lap("room_ground_frame:11")
		return Basis.IDENTITY
	LapSpy_room_ground_frame.lap("room_ground_frame:12")
	return Basis.from_scale(Vector3(1.0 / relief, 1.0, 1.0 / relief))

static func whole_ground(relief: float) -> Transform3D:
	LapSpy_room_ground_frame.lap("room_ground_frame:15")
	return Transform3D(ground_basis(relief), Vector3.ZERO)

static func make_ground(view: MapRoomView, relief: float) -> void:
	LapSpy_room_ground_frame.lap("room_ground_frame:18")
	if view.ground == null or not is_instance_valid(view.ground):
		LapSpy_room_ground_frame.lap("room_ground_frame:19")
		view.ground = Node3D.new()
		LapSpy_room_ground_frame.lap("room_ground_frame:20")
		view.ground.name = "Ground"
		LapSpy_room_ground_frame.lap("room_ground_frame:21")
		view.add_child(view.ground)
	LapSpy_room_ground_frame.lap("room_ground_frame:22")
	view.ground.transform = whole_ground(relief)

const LAND_FRAME: StringName = &"LandFrame"

static func land_frame(view: MapRoomView, parent: Node3D = null) -> Node3D:
	LapSpy_room_ground_frame.lap("room_ground_frame:27")
	var holder_parent: Node3D = parent if parent != null else ground_node(view)
	LapSpy_room_ground_frame.lap("room_ground_frame:28")
	var holder := holder_parent.get_node_or_null(NodePath(String(LAND_FRAME))) as Node3D
	LapSpy_room_ground_frame.lap("room_ground_frame:29")
	if holder == null:
		LapSpy_room_ground_frame.lap("room_ground_frame:30")
		holder = Node3D.new()
		LapSpy_room_ground_frame.lap("room_ground_frame:31")
		holder.name = LAND_FRAME
		LapSpy_room_ground_frame.lap("room_ground_frame:32")
		holder_parent.add_child(holder)
	LapSpy_room_ground_frame.lap("room_ground_frame:33")
	holder.transform = Transform3D(land_basis(view), Vector3.ZERO)
	LapSpy_room_ground_frame.lap("room_ground_frame:34")
	return holder

static func land_basis(view: MapRoomView) -> Basis:
	LapSpy_room_ground_frame.lap("room_ground_frame:37")
	if view._catalogue == null or view._catalogue.layout == null or not view._catalogue.layout.room_table.has(view.id):
		LapSpy_room_ground_frame.lap("room_ground_frame:38")
		return Basis.IDENTITY
	LapSpy_room_ground_frame.lap("room_ground_frame:39")
	var drawn: Basis = RectIndex.size_basis(view._catalogue.layout, view.id) * ground_node(view).transform.basis
	LapSpy_room_ground_frame.lap("room_ground_frame:40")
	return Basis.IDENTITY if drawn.is_equal_approx(Basis.IDENTITY) else drawn.inverse()

static func ground_node(view: MapRoomView) -> Node3D:
	LapSpy_room_ground_frame.lap("room_ground_frame:43")
	if view.ground == null or not is_instance_valid(view.ground):
		LapSpy_room_ground_frame.lap("room_ground_frame:44")
		make_ground(view, 1.0)
	LapSpy_room_ground_frame.lap("room_ground_frame:45")
	return view.ground

static func from_ground(view: MapRoomView, point: Vector3) -> Vector3:
	LapSpy_room_ground_frame.lap("room_ground_frame:48")
	return (view.ground.transform * point) if view.ground != null and is_instance_valid(view.ground) else point

static func ground_segment(view: MapRoomView) -> Transform3D:
	LapSpy_room_ground_frame.lap("room_ground_frame:51")
	return (view.ground.transform if view.ground != null and is_instance_valid(view.ground) else Transform3D.IDENTITY) * view.land_segment

static func ground_side(view: MapRoomView, surface: Node3D, side: int) -> Node3D:
	LapSpy_room_ground_frame.lap("room_ground_frame:54")
	var key: int = surface.get_instance_id()
	LapSpy_room_ground_frame.lap("room_ground_frame:55")
	var found: Node3D = view.ground_twins.get(key)
	LapSpy_room_ground_frame.lap("room_ground_frame:56")
	if found != null and is_instance_valid(found):
		LapSpy_room_ground_frame.lap("room_ground_frame:57")
		return found
	LapSpy_room_ground_frame.lap("room_ground_frame:58")
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	LapSpy_room_ground_frame.lap("room_ground_frame:59")
	if holder == null or not is_instance_valid(holder):
		LapSpy_room_ground_frame.lap("room_ground_frame:60")
		holder = Node3D.new()
		LapSpy_room_ground_frame.lap("room_ground_frame:61")
		holder.name = "Side%d" % side
		LapSpy_room_ground_frame.lap("room_ground_frame:62")
		ground_node(view).add_child(holder)
		LapSpy_room_ground_frame.lap("room_ground_frame:63")
		view.ground_sides[side] = holder
	LapSpy_room_ground_frame.lap("room_ground_frame:64")
	var lift: float = 0.0
	LapSpy_room_ground_frame.lap("room_ground_frame:65")
	var walk: Node = surface
	LapSpy_room_ground_frame.lap("room_ground_frame:66")
	while walk != null and walk != view:
		LapSpy_room_ground_frame.lap("room_ground_frame:67")
		if walk is Node3D:
			LapSpy_room_ground_frame.lap("room_ground_frame:68")
			lift += (walk as Node3D).position.y
		LapSpy_room_ground_frame.lap("room_ground_frame:69")
		walk = walk.get_parent()
	LapSpy_room_ground_frame.lap("room_ground_frame:70")
	if surface.has_meta("piece"):
		LapSpy_room_ground_frame.lap("room_ground_frame:71")
		found = Node3D.new()
		LapSpy_room_ground_frame.lap("room_ground_frame:72")
		found.name = "Piece%d" % holder.get_child_count()
		LapSpy_room_ground_frame.lap("room_ground_frame:73")
		found.transform = view.land_segment
		LapSpy_room_ground_frame.lap("room_ground_frame:74")
		found.position.y += lift
		LapSpy_room_ground_frame.lap("room_ground_frame:75")
		holder.add_child(found)
	else:
		LapSpy_room_ground_frame.lap("room_ground_frame:77")
		found = holder
		LapSpy_room_ground_frame.lap("room_ground_frame:78")
		found.position.y = lift
	LapSpy_room_ground_frame.lap("room_ground_frame:79")
	view.ground_twins[key] = found
	LapSpy_room_ground_frame.lap("room_ground_frame:80")
	return found

static func show_side(view: MapRoomView, surface: Node3D, shown: bool) -> void:
	LapSpy_room_ground_frame.lap("room_ground_frame:83")
	var found: Node3D = view.ground_twins.get(surface.get_instance_id())
	LapSpy_room_ground_frame.lap("room_ground_frame:84")
	if found != null and is_instance_valid(found):
		LapSpy_room_ground_frame.lap("room_ground_frame:85")
		found.visible = shown

static func ground_holders(view: MapRoomView, side: int) -> Array[Node3D]:
	LapSpy_room_ground_frame.lap("room_ground_frame:88")
	var found: Array[Node3D] = []
	LapSpy_room_ground_frame.lap("room_ground_frame:89")
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	LapSpy_room_ground_frame.lap("room_ground_frame:90")
	if holder != null and is_instance_valid(holder):
		LapSpy_room_ground_frame.lap("room_ground_frame:91")
		found.append(holder)
		LapSpy_room_ground_frame.lap("room_ground_frame:92")
		for child: Node in holder.get_children():
			LapSpy_room_ground_frame.lap("room_ground_frame:93")
			if child is Node3D and str(child.name).begins_with("Piece"):
				LapSpy_room_ground_frame.lap("room_ground_frame:94")
				found.append(child as Node3D)
	LapSpy_room_ground_frame.lap("room_ground_frame:95")
	return found

static func ground_pieces(view: MapRoomView, side: int) -> Array[Node]:
	LapSpy_room_ground_frame.lap("room_ground_frame:98")
	var found: Array[Node] = []
	LapSpy_room_ground_frame.lap("room_ground_frame:99")
	for holder: Node3D in ground_holders(view, side):
		LapSpy_room_ground_frame.lap("room_ground_frame:100")
		for child: Node in holder.get_children():
			LapSpy_room_ground_frame.lap("room_ground_frame:101")
			if not (holder == view.ground_sides[side] and str(child.name).begins_with("Piece")):
				LapSpy_room_ground_frame.lap("room_ground_frame:102")
				found.append(child)
	LapSpy_room_ground_frame.lap("room_ground_frame:103")
	return found

static func side_ground(view: MapRoomView, side: int, path: String) -> Node:
	LapSpy_room_ground_frame.lap("room_ground_frame:106")
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	LapSpy_room_ground_frame.lap("room_ground_frame:107")
	return holder.get_node_or_null(path) if holder != null and is_instance_valid(holder) else null

static func shaped_ground(view: MapRoomView) -> bool:
	LapSpy_room_ground_frame.lap("room_ground_frame:110")
	return view.ground_facts.has_relief()

static func lowest_ground(view: MapRoomView, point: Vector3, reach: float, tangent: Vector3, normal: Vector3, across: bool = false) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:113")
	var lowest: float = foot_ground(view, point) if across else ground_here(view, point)
	LapSpy_room_ground_frame.lap("room_ground_frame:114")
	if not across and not shaped_ground(view):
		LapSpy_room_ground_frame.lap("room_ground_frame:115")
		return lowest
	LapSpy_room_ground_frame.lap("room_ground_frame:116")
	for offset: Vector3 in [tangent * reach, -tangent * reach, normal * reach, -normal * reach]:
		LapSpy_room_ground_frame.lap("room_ground_frame:117")
		lowest = minf(lowest, foot_ground(view, point + offset) if across else ground_here(view, point + offset))
	LapSpy_room_ground_frame.lap("room_ground_frame:118")
	if across:
		LapSpy_room_ground_frame.lap("room_ground_frame:119")
		for offset: Vector3 in [tangent + normal, tangent - normal, -tangent + normal, -tangent - normal]:
			LapSpy_room_ground_frame.lap("room_ground_frame:120")
			lowest = minf(lowest, foot_ground(view, point + offset * reach))
	LapSpy_room_ground_frame.lap("room_ground_frame:121")
	return lowest

static func foot_ground(view: MapRoomView, point: Vector3) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:124")
	var own: float = ground_here(view, point)
	LapSpy_room_ground_frame.lap("room_ground_frame:125")
	if view._catalogue == null or view.id.is_empty():
		LapSpy_room_ground_frame.lap("room_ground_frame:126")
		return own
	LapSpy_room_ground_frame.lap("room_ground_frame:127")
	var at: Vector3 = ground_node(view).transform.affine_inverse() * (view.segment * point)
	LapSpy_room_ground_frame.lap("room_ground_frame:128")
	return foot_at(view, Vector2(at.x, at.z), own)

static func foot_at(view: MapRoomView, q: Vector2, own: float) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:131")
	var ctx: Dictionary = soil_context(view)
	LapSpy_room_ground_frame.lap("room_ground_frame:132")
	if not ctx.has(LAND_GRID):
		LapSpy_room_ground_frame.lap("room_ground_frame:133")
		ctx[LAND_GRID] = view._catalogue != null and not view.id.is_empty() and view._catalogue.layout.has_land() \
			and ElevationRead.on_grid(view._catalogue.layout, view.id)
	LapSpy_room_ground_frame.lap("room_ground_frame:135")
	if bool(ctx[LAND_GRID]):
		LapSpy_room_ground_frame.lap("room_ground_frame:136")
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(q.x, 0.0, q.y)
		LapSpy_room_ground_frame.lap("room_ground_frame:137")
		var grid_local: float = SoilSkirt.local_y(ctx, q, view._catalogue.layout.ground.at(spot.x, spot.z))
		LapSpy_room_ground_frame.lap("room_ground_frame:138")
		if grid_local < own - 0.01:
			LapSpy_room_ground_frame.lap("room_ground_frame:139")
			return grid_local - FOOT_MARGIN
	LapSpy_room_ground_frame.lap("room_ground_frame:140")
	if absf(q.x) <= Grid.SIZE * 0.5 and absf(q.y) <= Grid.SIZE * 0.5 and SoilSkirt.cut_by(ctx, q) == SoilSkirt.DRAWN:
		LapSpy_room_ground_frame.lap("room_ground_frame:141")
		return own
	LapSpy_room_ground_frame.lap("room_ground_frame:142")
	var nearest: int = 0
	LapSpy_room_ground_frame.lap("room_ground_frame:143")
	var past: Array[float] = [-q.x, -q.y, q.x, q.y]
	LapSpy_room_ground_frame.lap("room_ground_frame:144")
	for side: int in range(1, 4):
		LapSpy_room_ground_frame.lap("room_ground_frame:145")
		if past[side] > past[nearest]:
			LapSpy_room_ground_frame.lap("room_ground_frame:146")
			nearest = side
	LapSpy_room_ground_frame.lap("room_ground_frame:147")
	if bool((ctx["closed"] as Array)[nearest]):
		LapSpy_room_ground_frame.lap("room_ground_frame:148")
		return own
	LapSpy_room_ground_frame.lap("room_ground_frame:149")
	var there: float = SoilSkirt.ground_at(ctx, q, SoilSkirt.world_y(ctx, q, own))
	LapSpy_room_ground_frame.lap("room_ground_frame:150")
	if is_nan(there):
		LapSpy_room_ground_frame.lap("room_ground_frame:151")
		return own
	LapSpy_room_ground_frame.lap("room_ground_frame:152")
	var lower: float = SoilSkirt.local_y(ctx, q, there)
	LapSpy_room_ground_frame.lap("room_ground_frame:153")
	return minf(own, lower - FOOT_MARGIN) if lower < own - 0.01 else own

const LAND_GRID: StringName = &"land_grid"
const FEET: StringName = &"feet"
const FOOT_KEY_STEP: float = 0.001

const FOOT_MARGIN: float = 0.25

const WALL_SINK: float = 0.35

static func soil_context(view: MapRoomView) -> Dictionary:
	LapSpy_room_ground_frame.lap("room_ground_frame:164")
	if view.soil.is_empty() and view._catalogue != null:
		LapSpy_room_ground_frame.lap("room_ground_frame:165")
		view.soil = SoilSkirt.context(view, view._catalogue, view._overlay)
	LapSpy_room_ground_frame.lap("room_ground_frame:166")
	return view.soil

static func reach_to_ground(view: MapRoomView, node: MeshInstance3D) -> void:
	LapSpy_room_ground_frame.lap("room_ground_frame:169")
	if node == null or node.mesh == null or view._catalogue == null or not node.is_inside_tree():
		LapSpy_room_ground_frame.lap("room_ground_frame:170")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:171")
	var into: Transform3D = ground_node(view).global_transform.affine_inverse()
	LapSpy_room_ground_frame.lap("room_ground_frame:172")
	var to_ground: Transform3D = into * node.global_transform
	LapSpy_room_ground_frame.lap("room_ground_frame:173")
	var box: AABB = node.mesh.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:174")
	var bottom: float = INF
	LapSpy_room_ground_frame.lap("room_ground_frame:175")
	for k: int in range(8):
		LapSpy_room_ground_frame.lap("room_ground_frame:176")
		bottom = minf(bottom, (to_ground * box.get_endpoint(k)).y)
	LapSpy_room_ground_frame.lap("room_ground_frame:177")
	var ctx: Dictionary = soil_context(view)
	LapSpy_room_ground_frame.lap("room_ground_frame:178")
	if not ctx.has(FEET):
		LapSpy_room_ground_frame.lap("room_ground_frame:179")
		ctx[FEET] = {}
	LapSpy_room_ground_frame.lap("room_ground_frame:180")
	var feet: Dictionary = ctx[FEET]
	LapSpy_room_ground_frame.lap("room_ground_frame:181")
	var lowest: float = INF
	LapSpy_room_ground_frame.lap("room_ground_frame:182")
	var base: float = box.position.y
	LapSpy_room_ground_frame.lap("room_ground_frame:183")
	for u: float in [0.0, 0.5, 1.0]:
		LapSpy_room_ground_frame.lap("room_ground_frame:184")
		for v: float in [0.0, 0.5, 1.0]:
			LapSpy_room_ground_frame.lap("room_ground_frame:185")
			var at: Vector3 = to_ground * Vector3(box.position.x + box.size.x * u, base, box.position.z + box.size.z * v)
			LapSpy_room_ground_frame.lap("room_ground_frame:186")
			var q := Vector2(at.x, at.z)
			LapSpy_room_ground_frame.lap("room_ground_frame:187")
			var key := Vector2i(roundi(q.x / FOOT_KEY_STEP), roundi(q.y / FOOT_KEY_STEP))
			LapSpy_room_ground_frame.lap("room_ground_frame:188")
			if not feet.has(key):
				LapSpy_room_ground_frame.lap("room_ground_frame:189")
				feet[key] = foot_at(view, q, SoilSkirt.own_height(ctx, q.clamp(Vector2(-8.0, -8.0), Vector2(8.0, 8.0))))
			LapSpy_room_ground_frame.lap("room_ground_frame:190")
			lowest = minf(lowest, float(feet[key]))
	LapSpy_room_ground_frame.lap("room_ground_frame:191")
	if lowest >= bottom - 0.01:
		LapSpy_room_ground_frame.lap("room_ground_frame:192")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:193")
	var per: float = (into * (node.get_parent() as Node3D).global_transform).basis.y.y
	LapSpy_room_ground_frame.lap("room_ground_frame:194")
	if absf(per) < 0.0001:
		LapSpy_room_ground_frame.lap("room_ground_frame:195")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:196")
	var drop: float = (bottom - lowest + WALL_SINK) / per
	LapSpy_room_ground_frame.lap("room_ground_frame:197")
	var tall: float = box.size.y * absf(node.scale.y)
	LapSpy_room_ground_frame.lap("room_ground_frame:198")
	if tall > 0.01 and (tall + drop) / tall > RoomSides.FACE_STRETCH_MOST and DoorArch.of(node) == null \
			and not RoomSides.piece_kind(node) in DoorArch.WAY_PIECES.values():
		LapSpy_room_ground_frame.lap("room_ground_frame:200")
		var plain: Mesh = RoomSides.course_of(node)
		LapSpy_room_ground_frame.lap("room_ground_frame:201")
		var cliff: bool = drop > tall * FOOT_STACK_MOST
		LapSpy_room_ground_frame.lap("room_ground_frame:202")
		for course: MeshInstance3D in stack_courses(node, minf(drop, tall * FOOT_COURSES_MOST) if cliff else drop,
				1 if cliff else maxi(1, roundi(drop / tall)), false, plain):
			LapSpy_room_ground_frame.lap("room_ground_frame:204")
			if plain != null:
				LapSpy_room_ground_frame.lap("room_ground_frame:205")
				WallPieceFacts.set_kind(course, "wall_half" if RoomSides.piece_kind(node) == "wall_half" else "wall")
			LapSpy_room_ground_frame.lap("room_ground_frame:206")
			course.set_meta(FOOT_COURSE, true)
		LapSpy_room_ground_frame.lap("room_ground_frame:207")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:208")
	reach_down(node, drop)

static func stack_courses(node: MeshInstance3D, amount: float, count: int, upward: bool, plain: Mesh = null, from: float = NAN) -> Array[MeshInstance3D]:
	LapSpy_room_ground_frame.lap("room_ground_frame:211")
	var made: Array[MeshInstance3D] = []
	LapSpy_room_ground_frame.lap("room_ground_frame:212")
	if node == null or node.mesh == null or amount <= 0.001 or count < 1:
		LapSpy_room_ground_frame.lap("room_ground_frame:213")
		return made
	LapSpy_room_ground_frame.lap("room_ground_frame:214")
	var box: AABB = node.mesh.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:215")
	var mesh: Mesh = plain if plain != null else node.mesh
	LapSpy_room_ground_frame.lap("room_ground_frame:216")
	var own: AABB = mesh.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:217")
	var stands: float = node.transform.basis.y.y
	LapSpy_room_ground_frame.lap("room_ground_frame:218")
	var tall: float = own.size.y * absf(stands)
	LapSpy_room_ground_frame.lap("room_ground_frame:219")
	if tall <= 0.01:
		LapSpy_room_ground_frame.lap("room_ground_frame:220")
		return made
	LapSpy_room_ground_frame.lap("room_ground_frame:221")
	var each: float = amount / count
	LapSpy_room_ground_frame.lap("room_ground_frame:222")
	var level: float = from if not is_nan(from) else node.position.y + (box.end.y if upward else box.position.y) * stands
	LapSpy_room_ground_frame.lap("room_ground_frame:223")
	for k: int in range(count):
		LapSpy_room_ground_frame.lap("room_ground_frame:224")
		var course: MeshInstance3D = node.duplicate() as MeshInstance3D
		LapSpy_room_ground_frame.lap("room_ground_frame:225")
		course.name = ("Rise%d" if upward else "Course%d") % k
		LapSpy_room_ground_frame.lap("room_ground_frame:226")
		course.mesh = mesh
		LapSpy_room_ground_frame.lap("room_ground_frame:227")
		node.get_parent().add_child(course)
		LapSpy_room_ground_frame.lap("room_ground_frame:228")
		var basis: Basis = node.transform.basis
		LapSpy_room_ground_frame.lap("room_ground_frame:229")
		basis.y *= each / tall
		LapSpy_room_ground_frame.lap("room_ground_frame:230")
		course.transform.basis = basis
		LapSpy_room_ground_frame.lap("room_ground_frame:231")
		if upward:
			LapSpy_room_ground_frame.lap("room_ground_frame:232")
			course.position.y = level + k * each - own.position.y * basis.y.y
		else:
			LapSpy_room_ground_frame.lap("room_ground_frame:234")
			course.position.y = level - k * each - own.end.y * basis.y.y
		LapSpy_room_ground_frame.lap("room_ground_frame:235")
		made.append(course)
	LapSpy_room_ground_frame.lap("room_ground_frame:236")
	return made

const FOOT_COURSES_MOST: float = 1.0

const FOOT_STACK_MOST: float = 5.0

const FOOT_COURSE: StringName = &"foot_course"

static func refit_course(course: MeshInstance3D) -> void:
	LapSpy_room_ground_frame.lap("room_ground_frame:245")
	if course == null or course.mesh == null or not course.has_meta(FOOT_COURSE):
		LapSpy_room_ground_frame.lap("room_ground_frame:246")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:247")
	var plain: Mesh = RoomSides.course_of(course)
	LapSpy_room_ground_frame.lap("room_ground_frame:248")
	if plain == null or plain == course.mesh:
		LapSpy_room_ground_frame.lap("room_ground_frame:249")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:250")
	var was: AABB = course.mesh.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:251")
	var now: AABB = plain.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:252")
	if now.size.y <= 0.01:
		LapSpy_room_ground_frame.lap("room_ground_frame:253")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:254")
	var basis: Basis = course.transform.basis
	LapSpy_room_ground_frame.lap("room_ground_frame:255")
	var top: float = course.position.y + was.end.y * basis.y.y
	LapSpy_room_ground_frame.lap("room_ground_frame:256")
	basis.y *= was.size.y / now.size.y
	LapSpy_room_ground_frame.lap("room_ground_frame:257")
	course.transform.basis = basis
	LapSpy_room_ground_frame.lap("room_ground_frame:258")
	course.position.y = top - now.end.y * basis.y.y
	LapSpy_room_ground_frame.lap("room_ground_frame:259")
	course.mesh = plain
	LapSpy_room_ground_frame.lap("room_ground_frame:260")
	WallPieceFacts.set_kind(course, "wall_half" if RoomSides.piece_kind(course) == "wall_half" else "wall")

static func reach_down(node: Node3D, drop: float) -> void:
	LapSpy_room_ground_frame.lap("room_ground_frame:263")
	var shape := node as MeshInstance3D
	LapSpy_room_ground_frame.lap("room_ground_frame:264")
	if node == null or drop <= 0.001 or shape == null or shape.mesh == null:
		LapSpy_room_ground_frame.lap("room_ground_frame:265")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:266")
	var box: AABB = shape.mesh.get_aabb()
	LapSpy_room_ground_frame.lap("room_ground_frame:267")
	var tall: float = box.size.y * node.scale.y
	LapSpy_room_ground_frame.lap("room_ground_frame:268")
	if tall <= 0.01:
		LapSpy_room_ground_frame.lap("room_ground_frame:269")
		return
	LapSpy_room_ground_frame.lap("room_ground_frame:270")
	var top: float = node.position.y + box.end.y * node.scale.y
	LapSpy_room_ground_frame.lap("room_ground_frame:271")
	node.scale.y *= (tall + drop) / tall
	LapSpy_room_ground_frame.lap("room_ground_frame:272")
	node.position.y = top - box.end.y * node.scale.y

static func ground_slope(view: MapRoomView, point: Vector3, tangent: Vector3, normal: Vector3, reach: float = 1.0) -> Vector3:
	LapSpy_room_ground_frame.lap("room_ground_frame:275")
	if not shaped_ground(view):
		LapSpy_room_ground_frame.lap("room_ground_frame:276")
		return Vector3.ZERO
	LapSpy_room_ground_frame.lap("room_ground_frame:277")
	var across: float = (ground_here(view, point + normal * reach) - ground_here(view, point - normal * reach)) * 0.5 / reach
	LapSpy_room_ground_frame.lap("room_ground_frame:278")
	var along: float = (ground_here(view, point + tangent * reach) - ground_here(view, point - tangent * reach)) * 0.5 / reach
	LapSpy_room_ground_frame.lap("room_ground_frame:279")
	return normal * across + tangent * along

static func lie_on_slope(view: MapRoomView, node: Node3D, slope: Vector3, reach: float, tangent: Vector3, normal: Vector3, max_lean: float,
		across: bool = false) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:283")
	var up: Vector3 = (Vector3.UP - slope).normalized()
	LapSpy_room_ground_frame.lap("room_ground_frame:284")
	var lean: float = Vector3.UP.angle_to(up)
	LapSpy_room_ground_frame.lap("room_ground_frame:285")
	if lean > max_lean:
		LapSpy_room_ground_frame.lap("room_ground_frame:286")
		up = Vector3.UP.slerp(up, max_lean / lean)
	LapSpy_room_ground_frame.lap("room_ground_frame:287")
	if lean > 0.0001:
		LapSpy_room_ground_frame.lap("room_ground_frame:288")
		node.transform.basis = Basis(Quaternion(Vector3.UP, up)) * node.transform.basis
	LapSpy_room_ground_frame.lap("room_ground_frame:289")
	return base_ground(view, node.position, up, reach, reach, tangent, normal, across)

static func base_ground(view: MapRoomView, point: Vector3, up: Vector3, along: float, across: float, tangent: Vector3, normal: Vector3,
		beyond: bool = false) -> float:
	LapSpy_room_ground_frame.lap("room_ground_frame:293")
	var lowest: float = INF
	LapSpy_room_ground_frame.lap("room_ground_frame:294")
	for offset: Vector3 in [Vector3.ZERO, tangent * along, -tangent * along, normal * across, -normal * across,
			(tangent * along + normal * across) * 0.7, (tangent * along - normal * across) * 0.7,
			(normal * across - tangent * along) * 0.7, -(tangent * along + normal * across) * 0.7]:
		LapSpy_room_ground_frame.lap("room_ground_frame:297")
		var base: float = -(up.x * offset.x + up.z * offset.z) / up.y
		LapSpy_room_ground_frame.lap("room_ground_frame:298")
		lowest = minf(lowest, (foot_ground(view, point + offset) if beyond else ground_here(view, point + offset)) - base)
	LapSpy_room_ground_frame.lap("room_ground_frame:299")
	return lowest
