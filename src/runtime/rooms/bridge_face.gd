class_name BridgeFace
extends RefCounted

const ACROSS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
const UP: Array[float] = [0.1, 0.5, 0.95]

static func over(catalogue: MapCatalogue, room: String, opening: Vector2) -> float:
	var deck_room: String = deck_room_over(catalogue, room) if catalogue != null and catalogue.room_table.has(room) else ""
	if deck_room.is_empty():
		return BridgeAbutment.DEPTH
	var deck: Node3D = deck_of(catalogue, deck_room)
	var frame: StringName = catalogue.layout.frame_of(room)
	var sill: float = SpaceRead.floor_in_frame(catalogue.layout, room, frame) - SpaceRead.floor_in_frame(catalogue.layout, deck_room, frame)
	var depth: float = depth_of(deck, sill, opening)
	deck.free()
	return maxf(depth, BridgeAbutment.DEPTH)

static func deck_room_over(catalogue: MapCatalogue, room: String) -> String:
	var layout: MapLayout = catalogue.layout
	var same_storey: String = layout.ground.deck_over(room)
	if not same_storey.is_empty():
		return same_storey
	for other: String in layout.taken_by(layout.rect_of(room), layout.frame_of(room), layout.storey_of(room) + 1):
		if not PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, other)).is_empty():
			return other
	return ""

static func deck_of(catalogue: MapCatalogue, id: String) -> Node3D:
	var slot: Dictionary = {}
	var look: String = PropLooks.bridge_look(catalogue, id, OverlayKeys.stable_key(catalogue, id), "bridge", "", slot)
	return built(look, slot)

static func built(look: String, slot: Dictionary) -> Node3D:
	var holder := Node3D.new()
	if BridgeModel.stands(look, slot):
		holder.add_child(BridgeModel.stand(look, holder, 0, TypedRead.dict(slot, BridgeModel.FIT_SLOT)))
		return holder
	var stand_in := RoomObjectView.new()
	PropPrefabs.build(stand_in, "bridge", look)
	holder.add_child(stand_in)
	return holder

static func depth_of(deck: Node3D, sill: float, opening: Vector2) -> float:
	var found: float = 0.0
	for up: float in UP:
		for end: float in [-1.0, 1.0]:
			var closed: float = INF
			for across: float in ACROSS:
				closed = minf(closed, solid_in(deck, Vector3(0.0, sill + up * opening.y, across * opening.x * 0.5), end))
			found = maxf(found, closed)
	return found

static func solid_in(deck: Node3D, from: Vector3, end: float) -> float:
	var half: float = ObjectBridges.DECK_LENGTH * 0.5
	var to := Vector3(end * half, from.y, from.z)
	var found: float = 0.0
	for node: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh == null:
			continue
		var into: Transform3D = NatureMeshes.relative_transform(piece, deck).affine_inverse()
		var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_segment(into * from, into * to)
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			found = maxf(found, half - absf((into.affine_inverse() * at).x))
	return found
