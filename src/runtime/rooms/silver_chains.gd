extends RefCounted

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const NODE: String = "SilverChains"


static func build(ceiling: MeshInstance3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> void:
	if ceiling.mesh == null or not room.bridge or catalogue == null or overlay == null or TypedRead.flag(plan, "unseen"):
		return
	var slot := hung_deck(room, catalogue, overlay)
	if slot.is_empty():
		return
	var turned := Basis(Vector3.UP, TypedRead.num(slot, "yaw"))
	var openings: Array[Vector3] = []
	openings.assign(TypedRead.arr(slot, "openings"))
	var level := MapProps.deck_level(catalogue, room.id) if not room.deck_front.is_empty() else 0.0
	var hole := (plan["hole"] as Rect2)
	if hole.has_area():
		hole = hole.grow(SilverSpan.SOCKET_RADIUS)
	var feet := PackedVector3Array()
	var rises := PackedFloat32Array()
	for foot: Vector3 in SilverSpan.stations(DeckSpans.edge_openings(openings, WayShape.deck_width())):
		var at := turned * foot
		var own := Basis(Vector3.UP, -TypedRead.num(plan, "turn") * PI * 0.5) * at
		var rise := Ceiling.height_of_plan(room, plan, at) + GroundHeight.room_lift_at(room.ground_facts.relief, Vector2(at.x, at.z)) - level
		if hole.has_point(Vector2(own.x, own.z)) or rise - SilverSpan.SOCKET <= SilverSpan.JOINT:
			continue
		feet.append(foot)
		rises.append(rise)
	if feet.is_empty():
		return
	var chains := MeshInstance3D.new()
	chains.name = NODE
	chains.mesh = MaterialLibrary.shapes().built("silver_chains|%s|%s" % [feet, rises], SilverSpan.upper_mesh.bind(feet, rises)) as ArrayMesh
	chains.transform = ceiling.transform.affine_inverse() * Transform3D(turned, Vector3.UP * level)
	DrawReach.none(chains)
	ceiling.add_child(chains)


static func hung_deck(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var name := DeckWays.deck_of(catalogue, overlay, room.id)
	if PropNames.kind_of(name) != DeckWays.DECK:
		return {}
	var slot := PropSlots.span_slot(room, Grid.SIDES.find(PropNames.side_of(name)))
	var look := PropLooks.bridge_look(catalogue, room.id, OverlayKeys.stable_key(catalogue, room.id), DeckWays.DECK, PropNames.appearance_of(name), slot)
	return slot if look == SilverSpan.LOOK and not slot.has("turn") else {}
