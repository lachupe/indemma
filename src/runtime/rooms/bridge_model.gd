class_name BridgeModel
extends RefCounted

const LOOK: String = "model:"
const BOARDWALK := "mud_boardwalk"
const Boardwalk = preload("res://src/runtime/rooms/mud_boardwalk.gd")
const HIGH := "high_masonry_span"
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const WALK_ALONG: float = 0.08
const WALK_ACROSS: float = 0.25
const SINK: float = 0.03
const WALK: String = "walk"
const WALK_META: StringName = &"bridge_walk_top"
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner"]
const FIT_ARCH: String = "arch_span"
const PROFILE: StringName = &"bridge_road_profile"
const INTERVALS := 32
const ROAD_SHARE := 0.95
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"
const FIT_SLOT: String = "model_fit"
const NODE: String = "BridgeModelDeck"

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
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "landings"))
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	if deck.has_meta(ObjectBridges.RECT_META):
		holder.set_meta(ObjectBridges.RECT_META, deck.get_meta(ObjectBridges.RECT_META))
	else:
		holder.remove_meta(ObjectBridges.RECT_META)
	return deck

static func walk_of(piece: String) -> Dictionary:
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	return walk if walk is Dictionary else {}

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, landings: Array = []) -> Node3D:
	if piece in [HIGH, BOARDWALK]:
		var span := Node3D.new()
		span.name = NODE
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
	deck.name = NODE
	deck.add_child(drawn)
	var width: float = TypedRead.num(walk, "width") * grown
	var level: Array = walk.get("level", []) as Array
	deck.set_meta(ObjectBridges.WIDTH_META, width)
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
	return deck

static func walk_top(piece: String, mesh: Mesh) -> float:
	if mesh.has_meta(WALK_META):
		return float(mesh.get_meta(WALK_META))
	var box: AABB = mesh.get_aabb()
	var middle: Vector3 = box.get_center()
	var along_z: bool = box.size.z > box.size.x
	var long: float = box.size.z if along_z else box.size.x
	var wide: float = box.size.x if along_z else box.size.z
	var top: float = -INF
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			continue
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var a: float = absf((vertex.z if along_z else vertex.x) - (middle.z if along_z else middle.x))
			var c: float = absf((vertex.x if along_z else vertex.z) - (middle.x if along_z else middle.z))
			if a <= long * WALK_ALONG and c <= wide * WALK_ACROSS:
				top = maxf(top, vertex.y)
	if top == -INF:
		top = box.end.y
	mesh.set_meta(WALK_META, top)
	return top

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
