class_name BridgeFace
extends RefCounted
const LapSpy_bridge_face = preload("res://tools/lap_spy.gd")

const ACROSS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
const UP: Array[float] = [0.1, 0.5, 0.95]

static func over(catalogue: MapCatalogue, room: String, opening: Vector2) -> float:
	LapSpy_bridge_face.lap("bridge_face:8")
	var deck_room: String = deck_room_over(catalogue, room) if catalogue != null and catalogue.room_table.has(room) else ""
	LapSpy_bridge_face.lap("bridge_face:9")
	if deck_room.is_empty():
		LapSpy_bridge_face.lap("bridge_face:10")
		return BridgeAbutment.DEPTH
	LapSpy_bridge_face.lap("bridge_face:11")
	var deck: Node3D = deck_of(catalogue, deck_room)
	LapSpy_bridge_face.lap("bridge_face:12")
	var frame: StringName = catalogue.layout.frame_of(room)
	LapSpy_bridge_face.lap("bridge_face:13")
	var sill: float = SpaceRead.floor_in_frame(catalogue.layout, room, frame) - SpaceRead.floor_in_frame(catalogue.layout, deck_room, frame)
	LapSpy_bridge_face.lap("bridge_face:14")
	var depth: float = depth_of(deck, sill, opening)
	LapSpy_bridge_face.lap("bridge_face:15")
	deck.free()
	LapSpy_bridge_face.lap("bridge_face:16")
	return maxf(depth, BridgeAbutment.DEPTH)

static func deck_room_over(catalogue: MapCatalogue, room: String) -> String:
	LapSpy_bridge_face.lap("bridge_face:19")
	var layout: MapLayout = catalogue.layout
	LapSpy_bridge_face.lap("bridge_face:20")
	var same_storey: String = layout.ground.deck_over(room)
	LapSpy_bridge_face.lap("bridge_face:21")
	if not same_storey.is_empty():
		LapSpy_bridge_face.lap("bridge_face:22")
		return same_storey
	LapSpy_bridge_face.lap("bridge_face:23")
	for other: String in layout.taken_by(layout.rect_of(room), layout.frame_of(room), layout.storey_of(room) + 1):
		LapSpy_bridge_face.lap("bridge_face:24")
		if not PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, other)).is_empty():
			LapSpy_bridge_face.lap("bridge_face:25")
			return other
	LapSpy_bridge_face.lap("bridge_face:26")
	return ""

static func deck_of(catalogue: MapCatalogue, id: String) -> Node3D:
	LapSpy_bridge_face.lap("bridge_face:29")
	var slot: Dictionary = {}
	LapSpy_bridge_face.lap("bridge_face:30")
	var look: String = PropLooks.bridge_look(catalogue, id, OverlayKeys.stable_key(catalogue, id), "bridge", "", slot)
	LapSpy_bridge_face.lap("bridge_face:31")
	return built(look, slot)

static func built(look: String, slot: Dictionary) -> Node3D:
	LapSpy_bridge_face.lap("bridge_face:34")
	var holder := Node3D.new()
	LapSpy_bridge_face.lap("bridge_face:35")
	if BridgeModel.stands(look, slot):
		LapSpy_bridge_face.lap("bridge_face:36")
		holder.add_child(BridgeModel.stand(look, holder, 0, TypedRead.dict(slot, BridgeModel.FIT_SLOT)))
		LapSpy_bridge_face.lap("bridge_face:37")
		return holder
	LapSpy_bridge_face.lap("bridge_face:38")
	var stand_in := RoomObjectView.new()
	LapSpy_bridge_face.lap("bridge_face:39")
	PropPrefabs.build(stand_in, "bridge", look)
	LapSpy_bridge_face.lap("bridge_face:40")
	holder.add_child(stand_in)
	LapSpy_bridge_face.lap("bridge_face:41")
	return holder

static func depth_of(deck: Node3D, sill: float, opening: Vector2) -> float:
	LapSpy_bridge_face.lap("bridge_face:44")
	var found: float = 0.0
	LapSpy_bridge_face.lap("bridge_face:45")
	for up: float in UP:
		LapSpy_bridge_face.lap("bridge_face:46")
		for end: float in [-1.0, 1.0]:
			LapSpy_bridge_face.lap("bridge_face:47")
			var closed: float = INF
			LapSpy_bridge_face.lap("bridge_face:48")
			for across: float in ACROSS:
				LapSpy_bridge_face.lap("bridge_face:49")
				closed = minf(closed, solid_in(deck, Vector3(0.0, sill + up * opening.y, across * opening.x * 0.5), end))
			LapSpy_bridge_face.lap("bridge_face:50")
			found = maxf(found, closed)
	LapSpy_bridge_face.lap("bridge_face:51")
	return found

static func solid_in(deck: Node3D, from: Vector3, end: float) -> float:
	LapSpy_bridge_face.lap("bridge_face:54")
	var half: float = ObjectBridges.DECK_LENGTH * 0.5
	LapSpy_bridge_face.lap("bridge_face:55")
	var to := Vector3(end * half, from.y, from.z)
	LapSpy_bridge_face.lap("bridge_face:56")
	var found: float = 0.0
	LapSpy_bridge_face.lap("bridge_face:57")
	for node: Node in deck.find_children("*", "MeshInstance3D", true, false):
		LapSpy_bridge_face.lap("bridge_face:58")
		var piece := node as MeshInstance3D
		LapSpy_bridge_face.lap("bridge_face:59")
		if piece.mesh == null:
			LapSpy_bridge_face.lap("bridge_face:60")
			continue
		LapSpy_bridge_face.lap("bridge_face:61")
		var into: Transform3D = NatureMeshes.relative_transform(piece, deck).affine_inverse()
		LapSpy_bridge_face.lap("bridge_face:62")
		var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_segment(into * from, into * to)
		LapSpy_bridge_face.lap("bridge_face:63")
		if not hit.is_empty():
			LapSpy_bridge_face.lap("bridge_face:64")
			var at: Vector3 = hit["position"]
			LapSpy_bridge_face.lap("bridge_face:65")
			found = maxf(found, half - absf((into.affine_inverse() * at).x))
	LapSpy_bridge_face.lap("bridge_face:66")
	return found
