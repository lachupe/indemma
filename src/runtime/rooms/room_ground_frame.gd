class_name RoomGroundFrame
extends RefCounted

## The room's Ground and its frame: the holder at the land's scale, the holders a side puts on the ground, the ground
## under a point of the side being built, and what stands on the side's line reaching down to the lower ground. Moved out
## of MapRoomView as a group (the optimisation plan's R2); each function takes the room it builds in as `view`, which
## keeps the state; callers call it here (no forwarders).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## Ground height at a point of the side being built: where it stands in the room (`segment`).
static func ground_here(view: MapRoomView, point: Vector3) -> float:
	return CaveRoomField.height_in(view, view.segment * point)

## The basis the room's Ground is drawn at in the view's own frame (`ground`): a mild miniature's scale east and north
## (ReliefScale, `relief` under 1) turned back, so that Ground is at the land's scale; the view's own for any other room.
static func ground_basis(relief: float) -> Basis:
	if relief >= 1.0 - ReliefScale.NONE_EPSILON or relief <= 0.0:
		return Basis.IDENTITY
	return Basis.from_scale(Vector3(1.0 / relief, 1.0, 1.0 / relief))

## Makes the room's Ground (`ground`) at the land's scale for a room drawn at relief scale `relief` (1: none).
static func make_ground(view: MapRoomView, relief: float) -> void:
	if view.ground == null or not is_instance_valid(view.ground):
		view.ground = Node3D.new()
		view.ground.name = "Ground"
		view.add_child(view.ground)
	view.ground.transform = Transform3D(ground_basis(relief), Vector3.ZERO)

## The holder of what is laid in world units off the rectangle's middle and the room's stand height (GroundWays.local_points()): the
## ways over the ground and the steep paths' climbs. Ground is at the land's scale for a mild miniature (ground_basis()) but stretched
## with the room's rectangle (RectIndex.size_basis(): dims_of()); this holder turns that stretch back, so a point drawn in it stands
## where it was planned (tools/float_probe.gd, tests/float_smoke.gd). Made once under `parent` (Ground by default; a parent whose
## frame is Ground's, such as a ground way's well), its basis set again each time it is asked.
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

## The basis that turns Ground's frame into the land's: the inverse of the stretch the view (RectIndex.size_basis()) and Ground
## (ground_basis()) leave together.
static func land_basis(view: MapRoomView) -> Basis:
	if view._catalogue == null or view._catalogue.layout == null or not view._catalogue.layout.rooms.has(view.id):
		return Basis.IDENTITY
	var drawn: Basis = RectIndex.size_basis(view._catalogue.layout, view.id) * ground_node(view).transform.basis
	return Basis.IDENTITY if drawn.is_equal_approx(Basis.IDENTITY) else drawn.inverse()

## The room's Ground (`ground`); for a view built other than by build_map_room(), one in the view's own frame.
static func ground_node(view: MapRoomView) -> Node3D:
	if view.ground == null or not is_instance_valid(view.ground):
		make_ground(view, 1.0)
	return view.ground

## A point of Ground's frame in the view's own frame, where GroundHeight.in_room() and ground_here() read it.
static func from_ground(view: MapRoomView, point: Vector3) -> Vector3:
	return (view.ground.transform * point) if view.ground != null and is_instance_valid(view.ground) else point

## Where the piece of the side being built stands in the view's frame as the ground draws it: `land_segment` carried
## out of Ground. What ground_here() reads through while a side's ground is built (build_face(), the steep marks).
static func ground_segment(view: MapRoomView) -> Transform3D:
	return (view.ground.transform if view.ground != null and is_instance_valid(view.ground) else Transform3D.IDENTITY) * view.land_segment

## The holder in Ground of what side `side` puts on the ground beside its wall group `surface` (a face, a lip, a
## scramble, a sea cliff): the side's own holder for a whole side, lifted as its shell is; for a piece of a long side, a
## holder in it at the piece's place at the land's scale (`land_segment`). It shows and hides with the wall's shell
## (show_side()). Made when first asked.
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
	# How far the side is lifted (RoomSides.build_side()): its shell for a whole side, the piece's own for a piece.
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

## Shows or hides what a side puts on the ground (ground_side()) with its wall group `surface`'s shell.
static func show_side(view: MapRoomView, surface: Node3D, shown: bool) -> void:
	var found: Node3D = view.ground_twins.get(surface.get_instance_id())
	if found != null and is_instance_valid(found):
		found.visible = shown

## The holders in Ground of side `side` (ground_side()): its own, and a long side's pieces in it. Empty where the side
## put nothing on the ground.
static func ground_holders(view: MapRoomView, side: int) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	if holder != null and is_instance_valid(holder):
		found.append(holder)
		for child: Node in holder.get_children():
			if child is Node3D and str(child.name).begins_with("Piece"):
				found.append(child as Node3D)
	return found

## What side `side` put on the ground (a face, a lip...): every child of its holders in Ground (ground_holders()) but a
## long side's piece holders themselves.
static func ground_pieces(view: MapRoomView, side: int) -> Array[Node]:
	var found: Array[Node] = []
	for holder: Node3D in ground_holders(view, side):
		for child: Node in holder.get_children():
			if not (holder == view.ground_sides[side] and str(child.name).begins_with("Piece")):
				found.append(child)
	return found

## The node at `path` in the holder of what a whole side `side` put on the ground ("Face/Rock"), or null.
static func side_ground(view: MapRoomView, side: int, path: String) -> Node:
	var holder: Node3D = view.ground_sides[side] if side < view.ground_sides.size() else null
	return holder.get_node_or_null(path) if holder != null and is_instance_valid(holder) else null

## Whether the ground under the side being built is shaped anywhere: this room's.
static func shaped_ground(view: MapRoomView) -> bool:
	return view.ground_facts.has_relief()

## The lowest ground (ground_here()) under something standing at `point` of the side being built and
## reaching `reach` either way along it (`tangent`) and across it (`normal`): what it stands on so that
## no edge of it is off the ground where the land falls away. With `across`, a piece standing on the side's line (a
## wall, a hedge, a bank's stone, a seam, a scramble): the ground past this room's floor is the ground drawn there
## (foot_ground()), so that it stands on the lower of the two grounds it straddles (R.3 P3, the lower-ground rule).
static func lowest_ground(view: MapRoomView, point: Vector3, reach: float, tangent: Vector3, normal: Vector3, across: bool = false) -> float:
	var lowest: float = foot_ground(view, point) if across else ground_here(view, point)
	if not across and not shaped_ground(view):
		return lowest
	for offset: Vector3 in [tangent * reach, -tangent * reach, normal * reach, -normal * reach]:
		lowest = minf(lowest, foot_ground(view, point + offset) if across else ground_here(view, point + offset))
	# Across the line its four corners too: the ground across falls fastest round the room's corners.
	if across:
		for offset: Vector3 in [tangent + normal, tangent - normal, -tangent + normal, -tangent - normal]:
			lowest = minf(lowest, foot_ground(view, point + offset * reach))
	return lowest

## The ground drawn at `point` of the side being built (`segment`), for what stands across the side's line: this room's
## floor (ground_here()) where its floor is drawn there; past its edge -- over the cell's line, or past the line the floor
## gives way to the land along -- the lower of that and the ground drawn there, the floor of the room across or the
## land, as the soil skirt reads them (SoilSkirt.ground_at(); R.3 P3). A wall stood on its own floor alone, its foot in
## the air over the land beside a town's plate or a miniature (the ground audit's "over the land across", 2026-10-03).
static func foot_ground(view: MapRoomView, point: Vector3) -> float:
	var own: float = ground_here(view, point)
	if view._catalogue == null or view.id.is_empty():
		return own
	var at: Vector3 = ground_node(view).transform.affine_inverse() * (view.segment * point)
	return foot_at(view, Vector2(at.x, at.z), own)

## foot_ground() at `q`, a point of the room's Ground (x east, y south), where this room's own ground is `own`.
static func foot_at(view: MapRoomView, q: Vector2, own: float) -> float:
	var ctx: Dictionary = soil_context(view)
	# A room of the grid (the world's storey 0): what stands on it reaches down to the lowest ground under it, the grid's own at the point
	# (GroundHeight.at(), band and cliff included) -- never a flat floor over a band that falls away (round 3: the hut at 7730, the wall
	# template at 15162, the boulder at 15257 stood in the air on their downhill sides). One rule for every built piece that asks.
	# Whether the room is one is read once a build, kept in its soil context (P.19, 2026-10-23: 105k layout reads a walk).
	if not ctx.has(LAND_GRID):
		ctx[LAND_GRID] = view._catalogue != null and not view.id.is_empty() and view._catalogue.layout.has_land() \
			and MapElevation.on_grid(view._catalogue.layout, view.id)
	if bool(ctx[LAND_GRID]):
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(q.x, 0.0, q.y)
		var grid_local: float = SoilSkirt.local_y(ctx, q, view._catalogue.layout.ground.at(spot.x, spot.z))
		if grid_local < own - 0.01:
			return grid_local - FOOT_MARGIN
	if absf(q.x) <= Grid.SIZE * 0.5 and absf(q.y) <= Grid.SIZE * 0.5 and SoilSkirt.cut_by(ctx, q) == SoilSkirt.DRAWN:
		return own
	# Over a side a face or a plinth closes, the ground across is the face's foot: what stands on its rim stands on the
	# rim (the audit's "a face there").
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
	# Under a lower ground by FOOT_MARGIN: the land as the rooms read it is the land's lattice, and the land as drawn
	# stands a little off it between its points.
	return minf(own, lower - FOOT_MARGIN) if lower < own - 0.01 else own

## The soil context's keys foot_at() and reach_to_ground() keep while a room is built: whether the room stands on the land's
## grid, and the ground read at each point of the Ground a wall's piece was measured at (by FOOT_KEY_STEP).
const LAND_GRID: StringName = &"land_grid"
const FEET: StringName = &"feet"
## The pieces of a wall stand back to back and end to end, so many of their measured points are the same point: read
## once, by the point rounded to this (a millimetre, far under anything drawn).
const FOOT_KEY_STEP: float = 0.001

## How far under the lower ground across a piece standing on the side's line reaches (foot_ground()), and a wall's
## pieces reaching down to it further still (build_cave_boundary()).
const FOOT_MARGIN: float = 0.25

const WALL_SINK: float = 0.35

## What the soil skirt reads of the room and the rooms round it (SoilSkirt.context()), made once while the room is built
## (foot_ground(), SoilSkirt.build()) and let go with the build's catalogue.
static func soil_context(view: MapRoomView) -> Dictionary:
	if view.soil.is_empty() and view._catalogue != null:
		view.soil = SoilSkirt.context(view, view._catalogue, view._overlay)
	return view.soil

## Takes `node`, a piece standing on the side's line, `drop` further down at its foot and keeps its top where it is: its
## height stretched by as much (a wall's or an arch's pieces, whose tops the ceilings and lids are measured against).
## Takes a wall's piece `node` (in a wall group of this room, in the tree) down to the lower ground it straddles: its
## box's foot, read in the room's Ground at its four corners, its middle and the middles of its sides, against the
## ground drawn there (foot_at()); where that lies lower, the piece reaches down to it and WALL_SINK under it, its top
## where it was (reach_down()). Read through the tree's transforms, so that a room drawn in a miniature's frame or in
## pieces of a long side is measured as it stands (R.3 P3, the lower-ground rule).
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
	# Past half as tall again the piece is not drawn out (FIX.104, RoomSides.FACE_STRETCH_MOST): it keeps its height and
	# stands on courses of itself down to the ground, each near its own height. A hut on a bank had the wall on its
	# low side at 2.2 times its height, its courses and its window drawn out with it. Not a doorway's arch or a cave's
	# mouth, whose opening a course under it would repeat, nor a way's own piece (DoorArch.WAY_PIECES: a family's doorway
	# stood a course of its whole gate under it at 2427 north, FIX.746). The courses are the kit's plain wall, or the piece cut to its
	# plain part (RoomSides.course_of()), as a risen wall's are: a whole kit piece repeated its window, its band or its
	# frieze under the floor line (FIX.104).
	if tall > 0.01 and (tall + drop) / tall > RoomSides.FACE_STRETCH_MOST and DoorArch.of(node) == null \
			and not RoomSides.piece_kind(node) in DoorArch.WAY_PIECES.values():
		var plain: Mesh = RoomSides.course_of(node)
		# Edge dressing never stacks (the user, 2026-10-17, of 8551/8569: "edge dressing is just stacking up", a stone tower up a
		# mountainside): at most ONE course under a wall's foot; a drop past that is the land's cliff face (the grid's rock),
		# not more kit.
		# A drop of up to FOOT_STACK_MOST wall heights (a hut on a bank) is stood on as before; a cliff (past that) is the land's.
		var cliff: bool = drop > tall * FOOT_STACK_MOST
		for course: MeshInstance3D in stack_courses(node, minf(drop, tall * FOOT_COURSES_MOST) if cliff else drop,
				1 if cliff else maxi(1, roundi(drop / tall)), false, plain):
			# What it is, which a course's own mesh (a slice, a plain wall) no longer says (RoomSides.piece_kind()).
			if plain != null:
				WallPieceFacts.set_kind(course, "wall_half" if RoomSides.piece_kind(node) == "wall_half" else "wall")
			# A wall kit or a look put on it afterwards (RoomMaterials.dress()) gives it that kit's whole piece again:
			# cut to its plain part then too (refit_course()).
			course.set_meta(FOOT_COURSE, true)
		return
	reach_down(node, drop)

## `count` courses of a wall's piece `node`, `amount` tall together, each a copy of it near its own height: under its
## foot (a wall on lower ground, reach_to_ground()) or, `upward`, on its top (a wall under a risen ceiling,
## RoomSides.raise_walls()), or on the height `from` in its parent's frame. `plain` is the mesh the courses are drawn
## with where the piece's own would repeat a frieze, a window or an opening up the wall. The copies, in the piece's parent.
static func stack_courses(node: MeshInstance3D, amount: float, count: int, upward: bool, plain: Mesh = null, from: float = NAN) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	if node == null or node.mesh == null or amount <= 0.001 or count < 1:
		return made
	var box: AABB = node.mesh.get_aabb()
	var mesh: Mesh = plain if plain != null else node.mesh
	var own: AABB = mesh.get_aabb()
	# The piece's own height in its parent's: read off its basis, since a piece turned over end to end (vary_wall())
	# gives its scale back with other signs than it was set with, and a copy scaled by them hung upside down.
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

## How many wall heights of courses a wall's foot may stand on over a cliff: one piece, whatever the drop; and how many wall heights
## of drop count as a bank a wall still stands on (a hut on a bank) and not a cliff.
const FOOT_COURSES_MOST: float = 1.0

const FOOT_STACK_MOST: float = 5.0

## Set on the courses under a wall's foot (reach_to_ground()).
const FOOT_COURSE: StringName = &"foot_course"

## A course under a wall's foot (FOOT_COURSE) whose mesh was just swapped for a kit's or a look's whole piece
## (RoomMaterials.dress_in_kit(), dress_piece()): drawn with that piece's plain course instead (RoomSides.course_of()),
## stretched to the course's height, its top where it was. Anything else is left alone. FIX.104: a dwarven hall's
## courses under its floor line were the dressed wall whole, its plinth and cornice again in each.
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

## How steep the ground is at `point` of the side being built: its rise per unit across the side (`normal`) and
## along it (`tangent`), as one horizontal vector in the side's frame; zero on level ground.
static func ground_slope(view: MapRoomView, point: Vector3, tangent: Vector3, normal: Vector3, reach: float = 1.0) -> Vector3:
	if not shaped_ground(view):
		return Vector3.ZERO
	var across: float = (ground_here(view, point + normal * reach) - ground_here(view, point - normal * reach)) * 0.5 / reach
	var along: float = (ground_here(view, point + tangent * reach) - ground_here(view, point - tangent * reach)) * 0.5 / reach
	return normal * across + tangent * along

## Leans `node`, a stone or a plant at its place on the side being built, with the ground's `slope`, by at most
## `max_lean` radians, and says how high its origin stands so that its base, `reach` round it, is nowhere off the
## ground: the lowest of the ground less the tilted base's own height, at its middle and at eight points round
## it. Level, that is lowest_ground(). `across` as lowest_ground()'s.
static func lie_on_slope(view: MapRoomView, node: Node3D, slope: Vector3, reach: float, tangent: Vector3, normal: Vector3, max_lean: float,
		across: bool = false) -> float:
	var up: Vector3 = (Vector3.UP - slope).normalized()
	var lean: float = Vector3.UP.angle_to(up)
	if lean > max_lean:
		up = Vector3.UP.slerp(up, max_lean / lean)
	if lean > 0.0001:
		node.transform.basis = Basis(Quaternion(Vector3.UP, up)) * node.transform.basis
	return base_ground(view, node.position, up, reach, reach, tangent, normal, across)

## How high the origin of a base tilted to `up`, at `point` of the side being built and reaching `along` either way
## along the side and `across` either way across it, stands so that the base is nowhere off the ground: the lowest of
## the ground less the tilted base's own height, at its middle and at eight points round it (lie_on_slope()).
## `beyond`: past this room's floor the ground drawn there (foot_ground(), as lowest_ground()'s `across`).
static func base_ground(view: MapRoomView, point: Vector3, up: Vector3, along: float, across: float, tangent: Vector3, normal: Vector3,
		beyond: bool = false) -> float:
	var lowest: float = INF
	for offset: Vector3 in [Vector3.ZERO, tangent * along, -tangent * along, normal * across, -normal * across,
			(tangent * along + normal * across) * 0.7, (tangent * along - normal * across) * 0.7,
			(normal * across - tangent * along) * 0.7, -(tangent * along + normal * across) * 0.7]:
		# The tilted base's height at this point over the origin: the plane through the origin across `up`.
		var base: float = -(up.x * offset.x + up.z * offset.z) / up.y
		lowest = minf(lowest, (foot_ground(view, point + offset) if beyond else ground_here(view, point + offset)) - base)
	return lowest
