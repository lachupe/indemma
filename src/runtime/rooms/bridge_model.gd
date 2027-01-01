class_name BridgeModel
extends RefCounted

const LOOK: String = "model:"
const COVERED: String = "covered"
const HIGH := "high_masonry_span"
const OPEN_MARBLE := "open_marble_span"
const GARDEN := "garden_curve"
const GardenBridge = preload("res://src/runtime/rooms/garden_bridge.gd")
const BUILT: Array[String] = [HIGH, OPEN_MARBLE, GARDEN]
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const SUNK := &"sunk_road"
const SINK: float = 0.01
const ENDS_LEVEL: float = 0.03
const WALK: String = "walk"
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner", "dwarven_causeway_bend"]
const JUNCTION_PIECES: Array[String] = ["dwarven_causeway_tee"]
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

static func roofs_itself(map: MapCatalogue, rooms: Array) -> bool:
	return not rooms.is_empty() and rooms.all(func(id: Variant) -> bool: return TypedRead.text(BridgeCatalogue.room(OverlayKeys.stable_key(map, str(id))), "kind") == COVERED)

static func owns(holder: Node) -> bool:
	return holder != null and holder.get_node_or_null(NODE) != null

static func stands(appearance: String, slot: Dictionary) -> bool:
	var turn: int = int(slot.get("turn", 0))
	var piece: String = piece_of(appearance)
	if (turn != 0) != (piece in CORNER_PIECES):
		return false
	if piece in JUNCTION_PIECES and arms_of(TypedRead.arr(slot, "openings")).size() != 1:
		return false
	if not piece.is_empty():
		if piece in BUILT:
			return true
		return NatureMeshes.mesh(piece) != null and not walk_of(piece).is_empty()
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	if piece_of(appearance).is_empty():
		return RopeBridgeModel.make()
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make_junction(piece_of(appearance), TypedRead.arr(fit, "openings")) if piece_of(appearance) in JUNCTION_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "openings"), DeckElbow.told(fit))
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

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, openings: Array = [], elbow := Vector2i.ZERO) -> Node3D:
	if piece in BUILT:
		var span := Node3D.new()
		span.name = NODE
		span.set_meta(OPENINGS, openings)
		var drop := maxf(Grid.LEVEL_HEIGHT, bed_drop) + BridgeAbutment.FOOT
		if piece == GARDEN:
			GardenBridge.build(span)
		elif piece == OPEN_MARBLE:
			HighBridge.build_open_marble(span, drop)
		else:
			HighBridge.build(span, drop)
		return span
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var walk: Dictionary = walk_of(piece)
	if mesh == null or walk.is_empty():
		return null
	var job := DeckJob.of(mesh, walk, grown, yaw, arch, openings, elbow)
	var shapes: Array[Mesh] = job.shapes()
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = shapes[0]
	drawn.transform = job.placed
	var width: float = job.width
	var profile: PackedFloat32Array = job.profile
	var deck := Node3D.new()
	if not profile.is_empty():
		deck.set_meta(PROFILE, profile)
		deck.set_meta(SUNK, true)
	deck.name = NODE
	deck.add_child(drawn)
	if job.elbow != Vector2i.ZERO:
		DeckElbow.stand(deck, shapes, job.placed, job.elbow)
	for index: int in range(job.halves.size()):
		deck.add_child(BridgeHalf.node(shapes[index + 1], BridgeHalf.placed(job.halves[index], job.placed)))
	DeckSpans.build_arms(deck, str(DeckArms.MODEL_LOOKS.get(piece, "stone")), job.others, width)
	deck.set_meta(OPENINGS, openings)
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	if not profile.is_empty():
		BridgeArch.bend_arms(deck, profile)
	var level: Array = walk.get("level", []) as Array
	if level.size() == 2:
		var along_axis: Vector3 = Vector3.BACK if along_z(mesh.get_aabb()) else Vector3.RIGHT
		var from: float = (drawn.transform.basis * (along_axis * float(level[0]))).x
		var to: float = (drawn.transform.basis * (along_axis * float(level[1]))).x
		var level_rect := Rect2(minf(from, to), -width / 2.0, absf(to - from), width)
		if job.elbow != Vector2i.ZERO:
			level_rect = level_rect.intersection(DeckElbow.rects(job.elbow, width)[0])
		deck.set_meta(ObjectBridges.RECT_META, level_rect)
	return deck

static func arms_of(openings: Array) -> Array[Vector3]:
	var arms: Array[Vector3] = []
	for row: Vector3 in openings:
		if DeckSpans.is_arm(row):
			arms.append(row)
	return arms

static func make_junction(piece: String, openings: Array) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var arms: Array[Vector3] = arms_of(openings)
	if mesh == null or arms.size() != 1:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	drawn.rotation.y = 0.0 if arms[0].z > 0.0 else PI
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, TypedRead.num(walk_of(piece), "width"))
	deck.set_meta(OPENINGS, openings)
	return deck

static func along_z(box: AABB) -> bool:
	return box.size.z > box.size.x

static func make_corner(piece: String, turn: int) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	if turn < 0:
		var key: String = "model|%s|corner|%s" % [piece, NatureMeshes.made_for()]
		drawn.mesh = ModelMeshes.of(key, func() -> Mesh: return ModelMeshes.mirrored(NatureMeshes.mesh(piece)))
		drawn.rotation.y = PI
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
	if not profile.is_empty() and (absf(profile[0] - profile[-1]) > ENDS_LEVEL or profile[INTERVALS >> 1] <= maxf(profile[0], profile[-1])):
		profile.clear()
	mesh.set_meta(PROFILE, profile)
	return profile
