class_name BridgeModel
extends RefCounted

const LOOK: String = "model:"
const BOARDWALK := "mud_boardwalk"
const Boardwalk = preload("res://src/runtime/rooms/mud_boardwalk.gd")
const HIGH := "high_masonry_span"
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const SINK: float = 0.03
const WALK: String = "walk"
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner"]
const FIT_ARCH: String = "arch_span"
const PROFILE: StringName = &"bridge_road_profile"
const INTERVALS := 32
const ROAD_SHARE := 0.95
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"
const FIT_SLOT: String = "model_fit"
const NODE: String = "BridgeModelDeck"
const OPENINGS: StringName = &"deck_openings"

static func piece_of(look: String) -> String:
	return look.trim_prefix(LOOK) if look.begins_with(LOOK) else ""

static func owns(holder: Node) -> bool:
	return holder != null and holder.get_node_or_null(NODE) != null

static func stands(appearance: String, slot: Dictionary) -> bool:
	var turn: int = int(slot.get("turn", 0))
	var piece: String = piece_of(appearance)
	if (turn != 0) != (piece in CORNER_PIECES):
		return false
	if not piece.is_empty():
		if piece in [HIGH, BOARDWALK]:
			return true
		return NatureMeshes.mesh(piece) != null and not walk_of(piece).is_empty()
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	if piece_of(appearance).is_empty():
		return RopeBridgeModel.make()
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "landings"), TypedRead.arr(fit, "openings"))
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	holder.set_meta(OPENINGS, TypedRead.arr(fit, "openings"))
	if deck.has_meta(ObjectBridges.RECT_META):
		holder.set_meta(ObjectBridges.RECT_META, deck.get_meta(ObjectBridges.RECT_META))
	else:
		holder.remove_meta(ObjectBridges.RECT_META)
	return deck

static func walk_of(piece: String) -> Dictionary:
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	return walk if walk is Dictionary else {}

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, landings: Array = [], openings: Array = []) -> Node3D:
	if piece in [HIGH, BOARDWALK]:
		var span := Node3D.new()
		span.name = NODE
		span.set_meta(OPENINGS, openings)
		var drop := maxf(Grid.LEVEL_HEIGHT, bed_drop) + BridgeAbutment.FOOT
		if piece == BOARDWALK:
			Boardwalk.build(span, drop, landings)
		else:
			HighBridge.build(span, drop)
		return span
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var walk: Dictionary = walk_of(piece)
	if mesh == null or walk.is_empty():
		return null
	var box: AABB = mesh.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	var along_z: bool = box.size.z > box.size.x
	var along_axis: Vector3 = Vector3.BACK if along_z else Vector3.RIGHT
	var across_axis: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	drawn.rotation.y = (PI / 2 if along_z else 0.0) + yaw
	drawn.scale = Vector3.ONE * grown
	var deck := Node3D.new()
	var profile := road_profile(mesh) if arch and grown == 1.0 and yaw == 0.0 else PackedFloat32Array()
	var seat: float
	if profile.is_empty():
		seat = (box.position.y + TypedRead.num(walk, "top")) * grown
	else:
		var factor := ObjectBridges.DECK_LENGTH / (ROAD_SHARE * maxf(box.size.x, box.size.z))
		drawn.scale = Vector3(1, 1, factor) if along_z else Vector3(factor, 1, 1)
		seat = (profile[0] + profile[-1]) * 0.5
		profile = profile.duplicate()
		for i: int in profile.size():
			profile[i] -= seat
		deck.set_meta(PROFILE, profile)
	var road: Vector3 = drawn.transform.basis * (box.get_center() + across_axis * TypedRead.num(walk, "across"))
	drawn.position = Vector3(-road.x, -seat - SINK, -road.z)
	var width: float = TypedRead.num(walk, "width") * grown
	var halves: Array[Rect2] = BridgeHalf.arms_at_crown(openings, width, profile)
	var others: Array = openings.filter(func(row: Vector3) -> bool: return BridgeHalf.arms_at_crown([row], width, profile).is_empty())
	var mouths: Array[Array] = []
	for row: Vector3 in others:
		for mouth: Vector3 in DeckSpans.edge_openings([row], width):
			mouths.append(mouth_volume(mouth, width * 0.5 - 0.05, profile if DeckSpans.is_arm(row) else PackedFloat32Array()))
	for arm: Rect2 in halves:
		mouths.append(BridgeHalf.mouth(arm, profile))
	if not mouths.is_empty():
		drawn.mesh = MeshCarve.carve(mesh, drawn.transform, mouths, [], 0.0 if halves.is_empty() else BridgeHalf.LIP)
	deck.name = NODE
	deck.add_child(drawn)
	for arm: Rect2 in halves:
		deck.add_child(BridgeHalf.make(mesh, drawn.transform, arm, profile))
	DeckSpans.build_arms(deck, str(DeckArms.MODEL_LOOKS.get(piece, "stone")), others, width)
	deck.set_meta(OPENINGS, openings)
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	if not profile.is_empty():
		BridgeArch.bend_arms(deck, profile)
	var level: Array = walk.get("level", []) as Array
	if level.size() == 2:
		var from: float = (drawn.transform.basis * (along_axis * float(level[0]))).x
		var to: float = (drawn.transform.basis * (along_axis * float(level[1]))).x
		deck.set_meta(ObjectBridges.RECT_META, Rect2(minf(from, to), -width / 2.0, absf(to - from), width))
	return deck

static func make_corner(piece: String, turn: int) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	if turn < 0:
		drawn.scale = Vector3(1, 1, -1)
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, WayShape.deck_width())
	deck.set_meta(OPENINGS, [])
	return deck

static func mouth_volume(row: Vector3, limit: float, profile: PackedFloat32Array) -> Array[Plane]:
	var foot: Vector2 = mouth_foot(row, profile)
	return [Plane(Vector3.RIGHT, row.x), Plane(Vector3.LEFT, -row.y), Plane(Vector3.BACK * signf(row.z), limit), Plane(Vector3(-foot.x, 1.0, 0.0), foot.y)]

static func mouth_foot(row: Vector3, profile: PackedFloat32Array) -> Vector2:
	if profile.is_empty():
		return Vector2(0.0, -0.6)
	var from: float = DrawnGround.road_lift(profile, row.x / ObjectBridges.DECK_LENGTH + 0.5)
	var rise: float = (DrawnGround.road_lift(profile, row.y / ObjectBridges.DECK_LENGTH + 0.5) - from) / (row.y - row.x)
	return Vector2(rise, from - rise * row.x - 0.1)

static func road_profile(mesh: Mesh) -> PackedFloat32Array:
	if mesh.has_meta(PROFILE):
		return mesh.get_meta(PROFILE)
	var box := mesh.get_aabb()
	var axis := Vector3.RIGHT if box.size.x >= box.size.z else Vector3.BACK
	var extent := maxf(box.size.x, box.size.z) * ROAD_SHARE
	var profile := PackedFloat32Array()
	profile.resize(INTERVALS + 1)
	var triangles := GpuReadback.triangles(mesh)
	var up := Vector3.UP * (box.size.y + 1.0)
	for k: int in profile.size():
		var centre := box.get_center() + axis * (extent * (float(k) / INTERVALS - 0.5))
		var hit := triangles.intersect_segment(centre + up, centre - up)
		if hit.is_empty():
			profile.clear()
			break
		var point: Vector3 = hit["position"]
		profile[k] = point.y
	if not profile.is_empty() and (absf(profile[0] - profile[-1]) > SINK or profile[INTERVALS >> 1] <= maxf(profile[0], profile[-1])):
		profile.clear()
	mesh.set_meta(PROFILE, profile)
	return profile
