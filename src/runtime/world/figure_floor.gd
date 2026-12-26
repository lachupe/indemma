class_name FigureFloor
extends RefCounted

# Where a figure may stand on a room's floor (fact figure.spot, docs/contracts/facts.json; FIX.806): the one floor rule
# and the one reading of what stands on the floor, for the live crowd (RoomOccupantsFloor.clear_floor(), the keepers'
# spots of NotableMobs) and the mobs where they in theory belong (RoomMobs.plan()). Each placer keeps its own search
# (which spots it tries, in what order, and how it scores them); whether a spot may be stood on is decided here only.
# A keeper at its counter stands where RoomSpots.counter_spot() puts it, for both.
#
# The sweep of 2026-12-02 (SWEEP2 S6) found two floor rules side by side -- the theory mobs with a wall margin of 1.6,
# the roads and no doorways; the live crowd with the active area, the doorways and the wells -- a keeper behind its
# counter in one and in front of it in the other, and two readings of the props and the pieces along the sides, the
# miniature's scale fixed in one only.

## The pieces of a room a keeper stands in front of, best first, by role (NotableMobs, RoomMobs: a theory "keeper" is
## a shopkeeper's).
const KEEPER_ANCHORS: Dictionary = {
	"shopkeeper": ["counter", "stall"],
	"innkeeper": ["counter"],
	"guildmaster": ["altar", "shelf", "weapon_rack", "table", "guild_banner", "banner_small", "target"],
}
## How high over its foot a piece along a room's side must stand to keep a figure off, and how wide: lower or narrower
## pieces -- a cobble, a tuft -- are stepped among; and the widest it keeps one off (a tree's crown spreads far wider than
## its trunk).
const BAND_PIECE_HEIGHT: float = 0.35
const BAND_PIECE_RADIUS: float = 0.2
const BAND_PIECE_WIDEST: float = 1.5
## How far a figure's middle keeps from the middle of a way in (FIX.364: the armourer of the King's Armoury stood in
## the only doorway, where the player came in).
const DOOR_CLEARANCE: float = 1.5

const HALF_SHARE: float = 0.5
const DECKS: Array[NodePath] = [^"Props/bridge", ^"Props/drawbridge"]
const EDGE_SLACK: float = 0.001

static func deck_of(view: MapRoomView) -> Node3D:
	if view == null or not is_instance_valid(view):
		return null
	for path: NodePath in DECKS:
		var deck := view.get_node_or_null(path) as Node3D
		if deck == null or not deck.is_inside_tree():
			continue
		for child: Node in deck.get_children():
			if child is RoomObjectView:
				return child as Node3D
		return deck
	return null

static func on_deck(deck: Node3D, point: Vector3, margin: float) -> bool:
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	var across: Vector3 = deck.global_transform.affine_inverse() * point
	var off: Vector2 = (Vector2(across.x, across.z) - rect.get_center()).abs()
	var most: Vector2 = (rect.size * 0.5 - Vector2.ONE * margin / deck.global_basis.get_scale().x).max(Vector2.ZERO)
	return off.x <= most.x + EDGE_SLACK and off.y <= most.y + EDGE_SLACK

static func on_floor(view: MapRoomView, local: Vector3, radius: float, room_radius: float) -> bool:
	var area: ActiveArea = RoomArea.of(view)
	if not area.zone.is_empty():
		return area.takes(local, room_radius * HALF_SHARE)
	var deck: Node3D = deck_of(view)
	return on_deck(deck, view.global_transform * local, radius * HALF_SHARE) if deck != null else PeopleFloor.takes(view, local)

static func in_middle(view: MapRoomView, local: Vector3) -> bool:
	var area: ActiveArea = RoomArea.of(view)
	return on_floor(view, local, 0.0, 0.0) and (area.holds(local) or (area.zone.is_empty() and deck_of(view) != null))

static func allows(view: MapRoomView, point: Vector3, radius: float, taken: Array[Vector3], doors: Array[Vector3],
		to_view: Transform3D = Transform3D.IDENTITY, on_area: bool = true, scale: float = 1.0) -> bool:
	if not PropSlots.unoccupied(point, radius, taken):
		return false
	var door_clear: float = DOOR_CLEARANCE * scale
	for door: Vector3 in doors:
		if Vector2(point.x - door.x, point.z - door.z).length() < door_clear:
			return false
	if view == null or not is_instance_valid(view):
		return true
	var local: Vector3 = to_view * point
	if on_area and view.is_inside_tree():
		var room_radius: float = radius * to_view.basis.get_scale().x
		if not on_floor(view, local, room_radius * view.global_basis.get_scale().x, room_radius):
			return false
	return not RoomExits.in_stairwell(view, local, radius)

## The room's ways in, in the view's own frame: the middle of each open side's doorway (WayObject.middle_of()), else
## of the side.
static func doorways(view: MapRoomView) -> Array[Vector3]:
	var doors: Array[Vector3] = []
	if view == null:
		return doors
	for side: int in range(mini(view.open_sides.size(), view.normals.size())):
		if not view.open_sides[side]:
			continue
		var middle: Vector3 = WayObject.middle_of(view, side)
		doors.append(middle if middle != Vector3.INF else view.normals[side] * Grid.SIZE * 0.5)
	return doors

static func taken(view: MapRoomView, frame: Node3D = null) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if view == null:
		return result
	var room: Transform3D = relative(view, frame)
	for spot: Vector3 in PropSlots.occupied(view):
		result.append(circle(room, spot))
	result.append_array(band_pieces(view, frame))
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		return result
	var through: Transform3D = relative(props, frame)
	for holder: Node in props.get_children():
		var placed := holder as Node3D
		if placed == null:
			continue
		var spec: Dictionary = PropNames.kind_row(str(placed.get_meta("kind", "")))
		if spec.is_empty() or str(spec.get("place", "")) == "span":
			continue
		if placed.has_meta(TreeStand.FOOT):
			for spot: Vector3 in placed.get_meta(TreeStand.FOOT):
				result.append(circle(through, spot))
			continue
		for spot: Vector3 in PropSlots.footprints(spec, {"position": placed.position, "yaw": placed.rotation.y}):
			result.append(circle(through, spot))
	return result

## The pieces RoomBands lays along a room's sides -- rocks, boulders, hedges, trees -- as (x, z, radius) in `frame`'s
## own (the world with none), each its own mesh's footprint as it is placed. PropSlots.occupied() reads the room's own
## scatter only, and 15 of 160 places of a crowd in steep and field rooms stood in a band's piece. Nothing while the
## room is out of the tree: the pieces are laid in the window's edge layer (EdgeLayer.held_by(), FEAT.132).
static func band_pieces(view: MapRoomView, frame: Node3D = null) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if view == null or not view.is_inside_tree():
		return result
	var inverse: Transform3D = frame.global_transform.affine_inverse() if frame != null else Transform3D.IDENTITY
	var found_all: Array[Node] = []
	for root: Node in EdgeLayer.held_by(view):
		found_all.append_array(root.find_children("Band*", "MultiMeshInstance3D", true, false))
	for found: Node in found_all:
		var batch := found as MultiMeshInstance3D
		if not batch.has_meta("band") or batch.multimesh == null or batch.multimesh.mesh == null:
			continue
		var box: AABB = batch.multimesh.mesh.get_aabb()
		var local: Transform3D = inverse * batch.global_transform
		for pose: Transform3D in BatchPoses.of(batch):
			var placed: AABB = (local * pose) * box
			var foot: Vector3 = local * pose.origin
			var radius: float = minf(maxf(placed.size.x, placed.size.z) * 0.5, BAND_PIECE_WIDEST)
			if placed.end.y - foot.y < BAND_PIECE_HEIGHT or radius < BAND_PIECE_RADIUS:
				continue
			var middle: Vector3 = placed.get_center()
			result.append(Vector3(middle.x, middle.z, radius))
	return result

## The room's pieces a role belongs at (KEEPER_ANCHORS), best first, as RoomSpots.counter_spot() and keeper_spot() take
## them, in `frame`'s own (the world with none): {at, front (the way it faces into the room), back (how far its back is
## behind its middle), reach (how far before its middle a person stands)}.
static func anchors(view: MapRoomView, role: String, frame: Node3D = null) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if view == null:
		return found
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		return found
	var through: Transform3D = relative(props, frame)
	for kind: String in KEEPER_ANCHORS.get(role, []):
		for holder: Node in props.get_children():
			var placed := holder as Node3D
			if placed == null or str(placed.get_meta("kind", "")) != kind:
				continue
			var extent: AABB = placed.get_meta("extent", AABB())
			var placed_at: Transform3D = through * placed.transform
			found.append({"at": placed_at.origin, "front": placed_at.basis.z.normalized(),
				"back": maxf(-extent.position.z, 0.3) * placed.scale.z,
				"reach": maxf(extent.end.z, 0.3) * placed.scale.z + 0.8})
	return found

## `node`'s transform in `frame`'s own (the world with none): along its parents where `frame` is one of them, so that a
## room not yet in the tree reads its own pieces.
static func relative(node: Node3D, frame: Node3D) -> Transform3D:
	if frame == null:
		return node.global_transform if node.is_inside_tree() else node.transform
	var through := Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != frame:
		if at is Node3D:
			through = (at as Node3D).transform * through
		at = at.get_parent()
	if at == frame:
		return through
	return frame.global_transform.affine_inverse() * node.global_transform

## A circle on a floor (x, z, radius, MapProps' form) taken through `through`, in the same form.
static func circle(through: Transform3D, spot: Vector3) -> Vector3:
	var at: Vector3 = through * Vector3(spot.x, 0.0, spot.y)
	var across: Vector3 = through.basis * Vector3(spot.z, 0.0, 0.0)
	return Vector3(at.x, at.z, Vector2(across.x, across.z).length())
