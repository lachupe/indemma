class_name RoomOccupantsFloor
extends RefCounted

# The floor the room's people stand on: which points of it are free and seen, the centres of the groups, and the
# lattice the spots are taken from. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is
# handed.

## Whether `at` is one of the floor's places (floor_spots()).
static func on_floor(occ: RoomOccupants, at: Vector3) -> bool:
	if occ._spot_known.has(Vector2(at.x, at.z)):
		return true
	for spot: Vector3 in occ._spots:
		if absf(spot.x - at.x) < 0.01 and absf(spot.z - at.z) < 0.01:
			return true
	return false

static func nearest_free(occ: RoomOccupants, target: Vector3, taken: Array[Vector3], room: float, prefer: int = 0, bearing: float = 0.0,
		fits: Callable = Callable()) -> Vector3:
	var best := Vector3(NAN, NAN, NAN)
	var best_score: float = INF
	RoomOccupantsCrowd.fold_taken(occ, taken)
	var least: float = room - 0.001
	for at: int in range(occ._spots.size()):
		if occ._spot_crowded[at] != 0 or occ._spot_near[at] < least:
			continue
		var spot: Vector3 = occ._spots[at]
		var score: float = RoomOccupants.flat_distance(spot, target)
		if prefer != 0 and (bearing_of(occ, spot) - bearing) * float(prefer) <= 0.0:
			score += 3.0 * RoomOccupants.SPOT_PITCH * occ.spacing()
		if score < best_score - 0.0001 and (not fits.is_valid() or fits.call(spot)):
			best_score = score
			best = spot
	return best

## Where a group of `count` newly in the room gathers: the first, the free place nearest FIRST_DEPTH
## ahead; any later one, the free place farthest from the other groups and from everyone placed,
## counted up to GROUP_SEPARATION, somewhat deeper into the room rather than nearer, with room round it
## for the group. Places come nearest the player first, which settles a tie.
static func group_centre(occ: RoomOccupants, count: int, taken: Array[Vector3]) -> Vector3:
	var s: float = occ.room_scale
	var room: float = occ.person_room()
	if occ._kind_centre.is_empty() and taken.is_empty():
		var first: Vector3 = occ.viewer + (occ.look if occ.eyes else occ.viewer_facing) * RoomOccupants.FIRST_DEPTH * s
		var near: Vector3 = nearest_free(occ, first, taken, room)
		return near if not is_nan(near.x) else occ.inside(first)
	var reach: float = RoomOccupants.SPOT_PITCH * occ.spacing() * sqrt(float(count)) + 0.6 * s
	var best := Vector3(NAN, NAN, NAN)
	var best_score: float = -INF
	# In a room larger than a cell the groups stand farther apart, by its long side, and farther in, by how far the
	# view reaches (the farthest place, against a cell's 14); no more than half as far again, since from the eyes
	# a figure past fourteen or so is small and stands behind the nearer ones. Both are 1 in a room of a cell,
	# which is laid out as it always was.
	var wide: float = 1.0
	var deep: float = 1.0
	if occ.room_rect.has_area() and not occ._spots.is_empty():
		wide = clampf(maxf(occ.room_rect.size.x, occ.room_rect.size.y) / (Grid.SIZE * s), 1.0, RoomOccupants.FLOOR_STRETCH)
		deep = clampf(RoomOccupants.flat_distance(occ._spots[occ._spots.size() - 1], occ.viewer) / (RoomOccupants.FLOOR_REACH * s), 1.0, RoomOccupants.FLOOR_STRETCH)
	RoomOccupantsCrowd.fold_taken(occ, taken)
	var least: float = room - 0.001
	var centres: Array = occ._kind_centre.values()
	for at: int in range(occ._spots.size()):
		if occ._spot_crowded[at] != 0 or occ._spot_near[at] < least:
			continue
		var spot: Vector3 = occ._spots[at]
		var apart: float = minf(RoomOccupants.GROUP_SEPARATION * s * wide, occ._spot_near[at])
		for centre: Vector3 in centres:
			apart = minf(apart, RoomOccupants.flat_distance(spot, centre))
		var depth: float = RoomOccupants.flat_distance(spot, occ.viewer)
		var score: float = apart + 0.4 * minf(depth, 7.0 * s * deep) - 0.2 * maxf(0.0, depth - 10.0 * s * deep)
		# The room round it is only counted for a place that would win without it, and only until there is enough.
		if count > 1 and score > best_score + 0.0001:
			var around: int = 0
			for other: int in range(occ._spots.size()):
				if occ._spot_crowded[other] == 0 and not occ._spot_near[other] < least and RoomOccupants.flat_distance(occ._spots[other], spot) <= reach:
					around += 1
					if around >= count:
						break
			if around < count:
				score -= 3.0 * s
		if score > best_score + 0.0001:
			best_score = score
			best = spot
	return best if not is_nan(best.x) else occ.inside(occ.viewer + occ.viewer_facing * RoomOccupants.FIRST_DEPTH * s)

## Where `point` lies across the view, left negative: from the eyes, its bearing off where they look;
## on the map, how far it stands to the right of the player as the camera sees it.
static func bearing_of(occ: RoomOccupants, point: Vector3) -> float:
	var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
	var right := Vector3(-occ.look.z, 0.0, occ.look.x)
	if occ.eyes:
		return atan2(towards.dot(right), towards.dot(occ.look))
	return towards.dot(right)

## The places on the room's floor the crowd may stand on, nearest the player first: a lattice
## SPOT_PITCH apart, its rows staggered, over the floor inside WALL_MARGIN, kept where the player
## sees them (seen()) and clear of what stands on the floor, of the ways in and of the keepers' spots
## (clear_floor()). With no floor given -- a test's -- a room's size, the player three in from its side.
static func floor_spots(occ: RoomOccupants) -> PackedVector3Array:
	return seen_spots(occ, floor_lattice(occ))

## The floor inside its walls' margin, in the floor's own axes (room_rect's); a side narrower than two margins --
## a ledge, a plank, a corridor of a unit -- comes down to its middle line. With no floor given -- a test's -- a
## room's size, the player three in from its side.
static func floor_inner(occ: RoomOccupants) -> Rect2:
	var s: float = occ.room_scale
	var rect: Rect2 = occ.room_rect
	if not rect.has_area():
		var size: float = Grid.SIZE * s
		var middle: Vector3 = occ.viewer + occ.viewer_facing * (size * 0.5 - 3.0 * s)
		rect = Rect2(middle.x - size * 0.5, middle.z - size * 0.5, size, size)
	var inner: Rect2 = rect.grow(-RoomOccupants.WALL_MARGIN * s)
	if inner.size.x < 0.0:
		inner.position.x = rect.get_center().x
		inner.size.x = 0.0
	if inner.size.y < 0.0:
		inner.position.y = rect.get_center().y
		inner.size.y = 0.0
	return inner

## A point of the floor's own axes in the world, and back: turned floor_turn about the floor's middle. The point
## itself where the floor is not turned, which is every room drawn today.
static func from_floor(occ: RoomOccupants, point: Vector3) -> Vector3:
	return turned_about_middle(occ, point, occ.floor_turn)

static func to_floor(occ: RoomOccupants, point: Vector3) -> Vector3:
	return turned_about_middle(occ, point, -occ.floor_turn)

static func turned_about_middle(occ: RoomOccupants, point: Vector3, angle: float) -> Vector3:
	if occ.floor_turn == 0.0:
		return point
	var middle: Vector2 = occ.room_rect.get_center()
	var offset: Vector3 = Vector3(point.x - middle.x, 0.0, point.z - middle.y).rotated(Vector3.UP, angle)
	return Vector3(middle.x + offset.x, point.y, middle.y + offset.z)

## Every place of the floor's lattice, in the world: SPOT_PITCH apart along the floor's own x, its rows staggered,
## over floor_inner(). On a floor that is a line the long way (narrower than half a pitch), one place a pitch.
static func floor_lattice(occ: RoomOccupants) -> Array[Vector3]:
	var inner: Rect2 = floor_inner(occ)
	var found: Array[Vector3] = []
	var pitch: float = RoomOccupants.SPOT_PITCH * occ.spacing()
	var line: bool = inner.size.x < pitch * 0.5
	var row_step: float = pitch if line else pitch * sqrt(3.0) * 0.5
	var rows: int = int(floor(inner.size.y / row_step)) + 1
	var top: float = inner.position.y + (inner.size.y - float(rows - 1) * row_step) * 0.5
	var edge: float = fmod(inner.size.x, pitch) * 0.5
	for row: int in range(rows):
		var x: float = inner.position.x + edge + (pitch * 0.5 if row % 2 == 1 and not line else 0.0)
		while x <= inner.end.x + 0.001:
			found.append(from_floor(occ, Vector3(x, occ.viewer.y, top + float(row) * row_step)))
			x += pitch
	return found

## Those of `lattice` the crowd stands on: seen and clear, the room's active area's nearest the player first, then those on
## its ways (a crowd too big for the area spills along them, FEAT.303).
static func seen_spots(occ: RoomOccupants, lattice: Array[Vector3]) -> PackedVector3Array:
	var found: Array[Vector3] = []
	var spill: Array[Vector3] = []
	var area: ActiveArea = area_of(occ)
	for point: Vector3 in lattice:
		if seen(occ, point) and clear_floor(occ, point):
			if area == null or area.holds(occ.ground_view.to_local(point)):
				found.append(point)
			else:
				spill.append(point)
	var nearer: Callable = func(a: Vector3, b: Vector3) -> bool:
		return RoomOccupants.flat_distance(a, occ.viewer) < RoomOccupants.flat_distance(b, occ.viewer)
	found.sort_custom(nearer)
	spill.sort_custom(nearer)
	return PackedVector3Array(found + spill)

## The active area of the room the crowd stands in (RoomArea), or null with no room built (a test's floor).
static func area_of(occ: RoomOccupants) -> ActiveArea:
	var view: MapRoomView = occ.ground_view
	return RoomArea.of(view) if view != null and is_instance_valid(view) and view.is_inside_tree() else null

## Those of `lattice` beside the view, for whoever the view has no place left for (lay_floor()): clear, not seen,
## no nearer the player than a keeper stands, in front of the player or level with them (no farther behind than
## SPARE_BEHIND), and on the map not where it would hide the player from the camera; the nearest to the middle of
## the view first, and of those the nearest the player. The rows ahead put such a crowd in view, but through each
## other on the wall of a small room; a place beside the view is seen by turning the head.
static func spare_spots(occ: RoomOccupants, lattice: Array[Vector3]) -> PackedVector3Array:
	var s: float = occ.room_scale
	var axis: Vector3 = occ.look if occ.eyes else occ.viewer_facing
	var found: Array[Vector3] = []
	for point: Vector3 in lattice:
		var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
		var distance: float = towards.length()
		if distance < RoomSpots.KEEPER_NEAREST * s or towards.dot(axis) < -RoomOccupants.SPARE_BEHIND * s:
			continue
		if not occ.eyes and distance < RoomOccupants.CAMERA_SHADOW_REACH * s and towards.angle_to(-occ.look) < RoomOccupants.CAMERA_SHADOW:
			continue
		if not occ.eyes and large_floor(occ) and not in_map_frame(occ, towards):
			continue
		if seen(occ, point) or not clear_floor(occ, point):
			continue
		found.append(point)
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		var off_a: float = snappedf(Vector3(a.x - occ.viewer.x, 0.0, a.z - occ.viewer.z).angle_to(axis), 0.05)
		var off_b: float = snappedf(Vector3(b.x - occ.viewer.x, 0.0, b.z - occ.viewer.z).angle_to(axis), 0.05)
		if off_a != off_b:
			return off_a < off_b
		return RoomOccupants.flat_distance(a, occ.viewer) < RoomOccupants.flat_distance(b, occ.viewer))
	return PackedVector3Array(found)

static func seen(occ: RoomOccupants, point: Vector3) -> bool:
	var s: float = occ.room_scale
	var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
	if towards.length() < RoomSpots.KEEPER_NEAREST * s:
		return false
	if not occ.eyes and (towards.angle_to(occ.viewer_facing) > RoomOccupants.MAP_LIMIT or towards.dot(occ.viewer_facing) < RoomOccupants.MAP_AHEAD * s):
		return false
	return in_sight(occ, point)

static func in_sight(occ: RoomOccupants, point: Vector3) -> bool:
	var s: float = occ.room_scale
	var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
	var distance: float = towards.length()
	if occ.eyes:
		return towards.angle_to(occ.look) <= RoomOccupants.EYES_LIMIT - atan2(RoomOccupants.BODY_HALF_WIDTH * s, distance)
	if large_floor(occ) and not in_map_frame(occ, towards):
		return false
	return not (distance < RoomOccupants.CAMERA_SHADOW_REACH * s and towards.angle_to(-occ.look) < RoomOccupants.CAMERA_SHADOW)

## Where in the map camera's picture a free keeper stands (keeper_seen()): beyond the player along the camera's look at
## most this far, and at most this far to either side, the picture's upper middle, clear of the room panel, the minimap
## and the bars along the bottom (FIX.347); and how near the camera a keeper at his counter may stand.
const KEEPER_MAP_FAR: float = 7.0
const KEEPER_MAP_SIDE: float = 3.5
const KEEPER_MAP_NEAR: float = 4.0

## Whether a keeper standing at `point` is seen as the room is looked at now (RoomSpots.keeper_spot()'s `seen`): no
## nearer the player than a keeper stands; from the eyes, as anyone else is (seen()); on the map, along the camera's look
## and not the way the player faces, beyond the player by MAP_AHEAD to KEEPER_MAP_FAR and within KEEPER_MAP_SIDE aside
## (the picture's upper middle) -- or, `at_anchor`, at his counter, anywhere in the map camera's picture
## (MAP_FRAME_SIDE, MAP_FRAME_FAR) no nearer the camera than KEEPER_MAP_NEAR, clear of the bars along its bottom
## (FIX.347: the innkeeper of the Crown of Arnor Inn stood 6.4 on the camera's side of the player, under the hotbar).
static func keeper_seen(occ: RoomOccupants, point: Vector3, at_anchor: bool = false) -> bool:
	var s: float = occ.room_scale
	var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
	if towards.length() < RoomSpots.KEEPER_NEAREST * s:
		return false
	if occ.eyes:
		return seen(occ, point)
	var along: float = towards.dot(occ.look)
	var side: float = absf(towards.dot(Vector3(-occ.look.z, 0.0, occ.look.x)))
	if at_anchor:
		return along >= -KEEPER_MAP_NEAR * s and along <= RoomOccupants.MAP_FRAME_FAR * s \
			and side <= RoomOccupants.MAP_FRAME_SIDE * s
	return along >= RoomOccupants.MAP_AHEAD * s and along <= KEEPER_MAP_FAR * s \
		and side <= KEEPER_MAP_SIDE * s

## RoomSpots.keeper_spot()'s `seen` for the room as `occ` looks at it now (keeper_seen()).
static func keeper_seer(occ: RoomOccupants) -> Callable:
	return func(point: Vector3, at_anchor: bool) -> bool: return keeper_seen(occ, point, at_anchor)

## Whether the floor is larger than a room of one cell at the room's scale, either way: the map camera, which
## shows a room of a cell whole, does not show all of it.
static func large_floor(occ: RoomOccupants) -> bool:
	return occ.room_rect.has_area() and maxf(occ.room_rect.size.x, occ.room_rect.size.y) > Grid.SIZE * occ.room_scale * 1.01

## Whether a place `towards` from the player is in the map camera's picture (MAP_FRAME_*), the camera over the
## player and looking along `look`.
static func in_map_frame(occ: RoomOccupants, towards: Vector3) -> bool:
	var s: float = occ.room_scale
	var along: float = towards.dot(occ.look)
	return absf(towards.dot(Vector3(-occ.look.z, 0.0, occ.look.x))) <= RoomOccupants.MAP_FRAME_SIDE * s and along <= RoomOccupants.MAP_FRAME_FAR * s \
		and along >= -RoomOccupants.MAP_FRAME_NEAR * s

## Whether `point` is on the room's active area or one of its ways (FEAT.303: everyone stands there), and clear of what
## stands on the floor, of the ways in, of the wells and of the keepers' spots: the room's one floor rule
## (FigureFloor.allows(), figure.spot) for a person PROP_CLEARANCE wide, and the keepers' spots kept ROLE_CLEARANCE free.
static func clear_floor(occ: RoomOccupants, point: Vector3) -> bool:
	var s: float = occ.room_scale
	for role: Variant in occ.role_spots:
		var spot: Variant = occ.role_spots[role]
		if spot is Vector3 and RoomOccupants.flat_distance(point, spot) < RoomOccupants.ROLE_CLEARANCE * s:
			return false
	var doors: Array[Vector3] = []
	for direction: Variant in occ.doors:
		if occ.doors[direction] is Vector3:
			doors.append(occ.doors[direction])
	var view: MapRoomView = built_view(occ)
	return FigureFloor.allows(view, point, body_radius(occ), occ.obstacles, doors,
		view.global_transform.affine_inverse() if view != null else Transform3D.IDENTITY, true, s)

## How wide a person of the crowd stands, for the floor rule: PROP_CLEARANCE at the room's scale.
static func body_radius(occ: RoomOccupants) -> float:
	return RoomOccupants.PROP_CLEARANCE * occ.room_scale

## The view of the room the crowd stands in, where it is built and in the tree; null on a test's floor.
static func built_view(occ: RoomOccupants) -> MapRoomView:
	var view: MapRoomView = occ.ground_view
	return view if view != null and is_instance_valid(view) and view.is_inside_tree() else null

const FEET_RADIUS: float = 0.2
const WELL_RADII: Array[float] = [RoomOccupants.PROP_CLEARANCE, FEET_RADIUS]
const GRID_STEP: float = 0.5
const GRID_MOST: float = 32.0

static func in_well(occ: RoomOccupants, point: Vector3, radius: float = RoomOccupants.PROP_CLEARANCE) -> bool:
	var view: MapRoomView = built_view(occ)
	return view != null and RoomExits.in_stairwell(view, view.to_local(point), radius * occ.room_scale)

static func floor_grid(occ: RoomOccupants) -> Array[Vector3]:
	var inner: Rect2 = floor_inner(occ)
	var step: float = maxf(GRID_STEP * occ.room_scale, maxf(inner.size.x, inner.size.y) / GRID_MOST)
	var columns: int = int(floor(inner.size.x / step + 0.001))
	var rows: int = int(floor(inner.size.y / step + 0.001))
	var from: Vector2 = inner.get_center() - Vector2(float(columns), float(rows)) * step * 0.5
	var found: Array[Vector3] = []
	for row: int in range(rows + 1):
		for column: int in range(columns + 1):
			found.append(from_floor(occ, Vector3(from.x + float(column) * step, occ.viewer.y, from.y + float(row) * step)))
	return found

static func nearest_fitting(places: Array[Vector3], near: Vector3, fits: Callable) -> Vector3:
	var best := Vector3(NAN, NAN, NAN)
	var best_distance: float = INF
	for place: Vector3 in places:
		var distance: float = RoomOccupants.flat_distance(place, near)
		if distance < best_distance and fits.call(place):
			best_distance = distance
			best = Vector3(place.x, near.y, place.z)
	return best

static func roomiest_out_of_wells(occ: RoomOccupants, places: Array[Vector3], radius: float, taken: Array[Vector3]) -> Vector3:
	var best := Vector3(NAN, NAN, NAN)
	var best_room: float = 0.0
	for place: Vector3 in places:
		var room: float = INF
		for other: Vector3 in taken:
			room = minf(room, Vector2(place.x - other.x, place.z - other.y).length())
		if room > best_room and not in_well(occ, place, radius):
			best_room = room
			best = place
	return best

static func out_of_wells(occ: RoomOccupants, point: Vector3, taken: Array[Vector3] = []) -> Vector3:
	if not in_well(occ, point):
		return point
	var others: Array[Vector3] = taken.duplicate()
	others.append(Vector3(occ.viewer.x, occ.viewer.z, occ.person_room()))
	var lattice: Array[Vector3] = floor_lattice(occ)
	var grid: Array[Vector3] = floor_grid(occ)
	for radius: float in WELL_RADII:
		var free: Callable = func(at: Vector3) -> bool:
			return RoomOccupants.room_free(at, others, occ.person_room()) and not in_well(occ, at, radius)
		for places: Array[Vector3] in [lattice, grid] as Array[Array]:
			var found: Vector3 = nearest_fitting(places, point, free)
			if found.is_finite():
				return found
		var roomiest: Vector3 = roomiest_out_of_wells(occ, grid, radius, others)
		if roomiest.is_finite():
			return Vector3(roomiest.x, point.y, roomiest.z)
	return Vector3(occ.viewer.x, point.y, occ.viewer.z)
