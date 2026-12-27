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
const SIDE_PIECE_HEIGHT: float = 0.35
const SIDE_PIECE_RADIUS: float = 0.2
const SIDE_PIECE_WIDEST: float = 1.5
const SIDE_PIECE_VERTICAL: float = 2.5
const SIDE_PIECE_SKIP: PackedStringArray = ["crown", "limb", "tuft", "reed", "step", "cobble", "mouth", "lintel"]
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
	result.append_array(side_obstacles(view, frame))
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

static func side_spots(catalogue: MapCatalogue, id: String) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if id.is_empty() or catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return result
	if not BakedEdges.stands(catalogue):
		return result
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = null
	if ways != null:
		pieces = ways.bake_pieces as SidePieces if ways.bake_pieces is SidePieces else (SidePieces.of(ways) if ways.loaded() else null)
	if pieces == null or not pieces.loaded:
		return result
	var layout: MapLayout = catalogue.layout
	var frame_idx: int = pieces.frames.find(str(layout.frame_of(id)))
	if frame_idx < 0:
		return result
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return result
	var relief: float = maxf(layout.ground.relief_scale(id), 0.01) if layout.ground != null else 1.0
	var scale_x: float = rect.size.x * relief
	var scale_y: float = rect.size.y * relief
	var centre := Vector2(rect.get_center().x, rect.get_center().y) * Grid.SIZE
	var min_x: float = rect.position.x * Grid.SIZE - SIDE_PIECE_WIDEST
	var max_x: float = rect.end.x * Grid.SIZE + SIDE_PIECE_WIDEST
	var min_y: float = rect.position.y * Grid.SIZE - SIDE_PIECE_WIDEST
	var max_y: float = rect.end.y * Grid.SIZE + SIDE_PIECE_WIDEST
	var floor_y: float = layout.ground.stand_height(id) if layout.ground != null else float(storey) * Grid.LEVEL_HEIGHT
	var storey_y: float = float(storey) * Grid.LEVEL_HEIGHT
	var tx0: int = int(floorf(min_x / SidePieces.TILE))
	var tx1: int = int(floorf(max_x / SidePieces.TILE))
	var ty0: int = int(floorf(min_y / SidePieces.TILE))
	var ty1: int = int(floorf(max_y / SidePieces.TILE))
	var data: PackedByteArray = pieces.data
	for tx: int in range(tx0, tx1 + 1):
		for ty: int in range(ty0, ty1 + 1):
			var span: Vector2i = pieces.span_of_tile(Vector4i(frame_idx, storey, tx, ty))
			if span.y <= 0:
				continue
			var tile_x: float = float(tx) * SidePieces.TILE
			var tile_y: float = float(ty) * SidePieces.TILE
			for row: int in range(span.x, span.x + span.y):
				var offset: int = row * SidePieces.RECORD
				var px: float = tile_x + data.decode_u16(offset + 2) / 65535.0 * SidePieces.TILE
				if px < min_x or px > max_x:
					continue
				var py: float = tile_y + data.decode_u16(offset + 4) / 65535.0 * SidePieces.TILE
				if py < min_y or py > max_y:
					continue
				var h: float = data.decode_u16(offset + 12) / 100.0
				var radius: float = minf(data.decode_u16(offset + 10) / 200.0, SIDE_PIECE_WIDEST)
				if h < SIDE_PIECE_HEIGHT or radius < SIDE_PIECE_RADIUS:
					continue
				var base: float = storey_y + data.decode_s16(offset + 6) / 100.0
				if base > floor_y + SIDE_PIECE_VERTICAL or base + h < floor_y - SIDE_PIECE_VERTICAL + SIDE_PIECE_HEIGHT:
					continue
				var edge_idx: int = data.decode_u32(offset + 17)
				if edge_idx >= pieces.closed.size() or pieces.closed[edge_idx] != 1:
					continue
				var mesh_idx: int = data.decode_u16(offset + SidePieces.MESH_AT)
				if mesh_idx >= pieces.meshes.size():
					continue
				var mesh_name: String = pieces.meshes[mesh_idx]
				if mesh_name.begins_with("kit:") or mesh_name in SIDE_PIECE_SKIP or SideDraw.linear(mesh_name):
					continue
				var edge_key: String = pieces.edges[edge_idx]
				if pieces.inside_only.has(edge_key):
					var covered: PackedStringArray = pieces.covered_rooms(catalogue, edge_key)
					if not covered.is_empty() and not (id in covered):
						continue
				var local_x: float = (px - centre.x) / scale_x
				var local_z: float = -(py - centre.y) / scale_y
				result.append(Vector3(local_x, local_z, radius / scale_x))
	return result

static func side_obstacles(view: MapRoomView, frame: Node3D = null) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if view == null:
		return result
	var room: Transform3D = relative(view, frame)
	for spot: Vector3 in view.side_spots:
		result.append(circle(room, spot))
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
