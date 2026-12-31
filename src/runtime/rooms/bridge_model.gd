class_name BridgeModel
extends RefCounted
const LapSpy_bridge_model = preload("res://tools/lap_spy.gd")

const LOOK: String = "model:"
const COVERED: String = "covered"
const HIGH := "high_masonry_span"
const OPEN_MARBLE := "open_marble_span"
const GARDEN := "garden_curve"
const GardenBridge = preload("res://src/runtime/rooms/garden_bridge.gd")
const BUILT: Array[String] = [HIGH, OPEN_MARBLE, GARDEN]
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const SUNK := &"sunk_road"
const SINK: float = 0.03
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
	LapSpy_bridge_model.lap("bridge_model:28")
	return look.trim_prefix(LOOK) if look.begins_with(LOOK) else ""

static func roofs_itself(map: MapCatalogue, rooms: Array) -> bool:
	LapSpy_bridge_model.lap("bridge_model:31")
	return not rooms.is_empty() and rooms.all(func(id: Variant) -> bool: return TypedRead.text(BridgeCatalogue.room(OverlayKeys.stable_key(map, str(id))), "kind") == COVERED)

static func owns(holder: Node) -> bool:
	LapSpy_bridge_model.lap("bridge_model:34")
	return holder != null and holder.get_node_or_null(NODE) != null

static func stands(appearance: String, slot: Dictionary) -> bool:
	LapSpy_bridge_model.lap("bridge_model:37")
	var turn: int = int(slot.get("turn", 0))
	LapSpy_bridge_model.lap("bridge_model:38")
	var piece: String = piece_of(appearance)
	LapSpy_bridge_model.lap("bridge_model:39")
	if (turn != 0) != (piece in CORNER_PIECES):
		LapSpy_bridge_model.lap("bridge_model:40")
		return false
	LapSpy_bridge_model.lap("bridge_model:41")
	if piece in JUNCTION_PIECES and arms_of(TypedRead.arr(slot, "openings")).size() != 1:
		LapSpy_bridge_model.lap("bridge_model:42")
		return false
	LapSpy_bridge_model.lap("bridge_model:43")
	if not piece.is_empty():
		LapSpy_bridge_model.lap("bridge_model:44")
		if piece in BUILT:
			LapSpy_bridge_model.lap("bridge_model:45")
			return true
		LapSpy_bridge_model.lap("bridge_model:46")
		return NatureMeshes.mesh(piece) != null and not walk_of(piece).is_empty()
	LapSpy_bridge_model.lap("bridge_model:47")
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	LapSpy_bridge_model.lap("bridge_model:50")
	if piece_of(appearance).is_empty():
		LapSpy_bridge_model.lap("bridge_model:51")
		return RopeBridgeModel.make()
	LapSpy_bridge_model.lap("bridge_model:52")
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make_junction(piece_of(appearance), TypedRead.arr(fit, "openings")) if piece_of(appearance) in JUNCTION_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "openings"))
	LapSpy_bridge_model.lap("bridge_model:55")
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	LapSpy_bridge_model.lap("bridge_model:56")
	holder.set_meta(OPENINGS, TypedRead.arr(fit, "openings"))
	LapSpy_bridge_model.lap("bridge_model:57")
	if deck.has_meta(ObjectBridges.RECT_META):
		LapSpy_bridge_model.lap("bridge_model:58")
		holder.set_meta(ObjectBridges.RECT_META, deck.get_meta(ObjectBridges.RECT_META))
	else:
		LapSpy_bridge_model.lap("bridge_model:60")
		holder.remove_meta(ObjectBridges.RECT_META)
	LapSpy_bridge_model.lap("bridge_model:61")
	return deck

static func walk_of(piece: String) -> Dictionary:
	LapSpy_bridge_model.lap("bridge_model:64")
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	LapSpy_bridge_model.lap("bridge_model:65")
	return walk if walk is Dictionary else {}

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, openings: Array = []) -> Node3D:
	LapSpy_bridge_model.lap("bridge_model:68")
	if piece in BUILT:
		LapSpy_bridge_model.lap("bridge_model:69")
		var span := Node3D.new()
		LapSpy_bridge_model.lap("bridge_model:70")
		span.name = NODE
		LapSpy_bridge_model.lap("bridge_model:71")
		span.set_meta(OPENINGS, openings)
		LapSpy_bridge_model.lap("bridge_model:72")
		var drop := maxf(Grid.LEVEL_HEIGHT, bed_drop) + BridgeAbutment.FOOT
		LapSpy_bridge_model.lap("bridge_model:73")
		if piece == GARDEN:
			LapSpy_bridge_model.lap("bridge_model:74")
			GardenBridge.build(span)
		elif piece == OPEN_MARBLE:
			LapSpy_bridge_model.lap("bridge_model:76")
			HighBridge.build_open_marble(span, drop)
		else:
			LapSpy_bridge_model.lap("bridge_model:78")
			HighBridge.build(span, drop)
		LapSpy_bridge_model.lap("bridge_model:79")
		return span
	LapSpy_bridge_model.lap("bridge_model:80")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_bridge_model.lap("bridge_model:81")
	var walk: Dictionary = walk_of(piece)
	LapSpy_bridge_model.lap("bridge_model:82")
	if mesh == null or walk.is_empty():
		LapSpy_bridge_model.lap("bridge_model:83")
		return null
	LapSpy_bridge_model.lap("bridge_model:84")
	var job := DeckJob.of(mesh, walk, grown, yaw, arch, openings)
	LapSpy_bridge_model.lap("bridge_model:85")
	var shapes: Array[Mesh] = job.shapes()
	LapSpy_bridge_model.lap("bridge_model:86")
	var drawn := MeshInstance3D.new()
	LapSpy_bridge_model.lap("bridge_model:87")
	drawn.name = "BridgeModel"
	LapSpy_bridge_model.lap("bridge_model:88")
	drawn.mesh = shapes[0]
	LapSpy_bridge_model.lap("bridge_model:89")
	drawn.transform = job.placed
	LapSpy_bridge_model.lap("bridge_model:90")
	var width: float = job.width
	LapSpy_bridge_model.lap("bridge_model:91")
	var profile: PackedFloat32Array = job.profile
	LapSpy_bridge_model.lap("bridge_model:92")
	var deck := Node3D.new()
	LapSpy_bridge_model.lap("bridge_model:93")
	if not profile.is_empty():
		LapSpy_bridge_model.lap("bridge_model:94")
		deck.set_meta(PROFILE, profile)
		LapSpy_bridge_model.lap("bridge_model:95")
		deck.set_meta(SUNK, true)
	LapSpy_bridge_model.lap("bridge_model:96")
	deck.name = NODE
	LapSpy_bridge_model.lap("bridge_model:97")
	deck.add_child(drawn)
	LapSpy_bridge_model.lap("bridge_model:98")
	for index: int in range(job.halves.size()):
		LapSpy_bridge_model.lap("bridge_model:99")
		deck.add_child(BridgeHalf.node(shapes[index + 1], BridgeHalf.placed(job.halves[index], job.placed)))
	LapSpy_bridge_model.lap("bridge_model:100")
	DeckSpans.build_arms(deck, str(DeckArms.MODEL_LOOKS.get(piece, "stone")), job.others, width)
	LapSpy_bridge_model.lap("bridge_model:101")
	deck.set_meta(OPENINGS, openings)
	LapSpy_bridge_model.lap("bridge_model:102")
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	LapSpy_bridge_model.lap("bridge_model:103")
	if not profile.is_empty():
		LapSpy_bridge_model.lap("bridge_model:104")
		BridgeArch.bend_arms(deck, profile)
	LapSpy_bridge_model.lap("bridge_model:105")
	var level: Array = walk.get("level", []) as Array
	LapSpy_bridge_model.lap("bridge_model:106")
	if level.size() == 2:
		LapSpy_bridge_model.lap("bridge_model:107")
		var along_axis: Vector3 = Vector3.BACK if along_z(mesh.get_aabb()) else Vector3.RIGHT
		LapSpy_bridge_model.lap("bridge_model:108")
		var from: float = (drawn.transform.basis * (along_axis * float(level[0]))).x
		LapSpy_bridge_model.lap("bridge_model:109")
		var to: float = (drawn.transform.basis * (along_axis * float(level[1]))).x
		LapSpy_bridge_model.lap("bridge_model:110")
		deck.set_meta(ObjectBridges.RECT_META, Rect2(minf(from, to), -width / 2.0, absf(to - from), width))
	LapSpy_bridge_model.lap("bridge_model:111")
	return deck

static func arms_of(openings: Array) -> Array[Vector3]:
	LapSpy_bridge_model.lap("bridge_model:114")
	var arms: Array[Vector3] = []
	LapSpy_bridge_model.lap("bridge_model:115")
	for row: Vector3 in openings:
		LapSpy_bridge_model.lap("bridge_model:116")
		if DeckSpans.is_arm(row):
			LapSpy_bridge_model.lap("bridge_model:117")
			arms.append(row)
	LapSpy_bridge_model.lap("bridge_model:118")
	return arms

static func make_junction(piece: String, openings: Array) -> Node3D:
	LapSpy_bridge_model.lap("bridge_model:121")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_bridge_model.lap("bridge_model:122")
	var arms: Array[Vector3] = arms_of(openings)
	LapSpy_bridge_model.lap("bridge_model:123")
	if mesh == null or arms.size() != 1:
		LapSpy_bridge_model.lap("bridge_model:124")
		return null
	LapSpy_bridge_model.lap("bridge_model:125")
	var drawn := MeshInstance3D.new()
	LapSpy_bridge_model.lap("bridge_model:126")
	drawn.name = "BridgeModel"
	LapSpy_bridge_model.lap("bridge_model:127")
	drawn.mesh = mesh
	LapSpy_bridge_model.lap("bridge_model:128")
	drawn.rotation.y = 0.0 if arms[0].z > 0.0 else PI
	LapSpy_bridge_model.lap("bridge_model:129")
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	LapSpy_bridge_model.lap("bridge_model:130")
	var deck := Node3D.new()
	LapSpy_bridge_model.lap("bridge_model:131")
	deck.name = NODE
	LapSpy_bridge_model.lap("bridge_model:132")
	deck.add_child(drawn)
	LapSpy_bridge_model.lap("bridge_model:133")
	deck.set_meta(ObjectBridges.WIDTH_META, TypedRead.num(walk_of(piece), "width"))
	LapSpy_bridge_model.lap("bridge_model:134")
	deck.set_meta(OPENINGS, openings)
	LapSpy_bridge_model.lap("bridge_model:135")
	return deck

static func along_z(box: AABB) -> bool:
	LapSpy_bridge_model.lap("bridge_model:138")
	return box.size.z > box.size.x

static func make_corner(piece: String, turn: int) -> Node3D:
	LapSpy_bridge_model.lap("bridge_model:141")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_bridge_model.lap("bridge_model:142")
	if mesh == null:
		LapSpy_bridge_model.lap("bridge_model:143")
		return null
	LapSpy_bridge_model.lap("bridge_model:144")
	var drawn := MeshInstance3D.new()
	LapSpy_bridge_model.lap("bridge_model:145")
	drawn.name = "BridgeModel"
	LapSpy_bridge_model.lap("bridge_model:146")
	drawn.mesh = mesh
	LapSpy_bridge_model.lap("bridge_model:147")
	if turn < 0:
		LapSpy_bridge_model.lap("bridge_model:148")
		var key: String = "model|%s|corner|%s" % [piece, NatureMeshes.made_for()]
		LapSpy_bridge_model.lap("bridge_model:149")
		drawn.mesh = ModelMeshes.of(key, func() -> Mesh: return ModelMeshes.mirrored(NatureMeshes.mesh(piece)))
		LapSpy_bridge_model.lap("bridge_model:150")
		drawn.rotation.y = PI
	LapSpy_bridge_model.lap("bridge_model:151")
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	LapSpy_bridge_model.lap("bridge_model:152")
	var deck := Node3D.new()
	LapSpy_bridge_model.lap("bridge_model:153")
	deck.name = NODE
	LapSpy_bridge_model.lap("bridge_model:154")
	deck.add_child(drawn)
	LapSpy_bridge_model.lap("bridge_model:155")
	deck.set_meta(ObjectBridges.WIDTH_META, WayShape.deck_width())
	LapSpy_bridge_model.lap("bridge_model:156")
	deck.set_meta(OPENINGS, [])
	LapSpy_bridge_model.lap("bridge_model:157")
	return deck

static func mouth_volume(row: Vector3, limit: float, profile: PackedFloat32Array) -> Array[Plane]:
	LapSpy_bridge_model.lap("bridge_model:160")
	var foot: Vector2 = mouth_foot(row, profile)
	LapSpy_bridge_model.lap("bridge_model:161")
	return [Plane(Vector3.RIGHT, row.x), Plane(Vector3.LEFT, -row.y), Plane(Vector3.BACK * signf(row.z), limit), Plane(Vector3(-foot.x, 1.0, 0.0), foot.y)]

static func mouth_foot(row: Vector3, profile: PackedFloat32Array) -> Vector2:
	LapSpy_bridge_model.lap("bridge_model:164")
	if profile.is_empty():
		LapSpy_bridge_model.lap("bridge_model:165")
		return Vector2(0.0, -0.6)
	LapSpy_bridge_model.lap("bridge_model:166")
	var from: float = DrawnGround.road_lift(profile, row.x / ObjectBridges.DECK_LENGTH + 0.5)
	LapSpy_bridge_model.lap("bridge_model:167")
	var rise: float = (DrawnGround.road_lift(profile, row.y / ObjectBridges.DECK_LENGTH + 0.5) - from) / (row.y - row.x)
	LapSpy_bridge_model.lap("bridge_model:168")
	return Vector2(rise, from - rise * row.x - 0.1)

static func road_profile(mesh: Mesh) -> PackedFloat32Array:
	LapSpy_bridge_model.lap("bridge_model:171")
	if mesh.has_meta(PROFILE):
		LapSpy_bridge_model.lap("bridge_model:172")
		return mesh.get_meta(PROFILE)
	LapSpy_bridge_model.lap("bridge_model:173")
	var box := mesh.get_aabb()
	LapSpy_bridge_model.lap("bridge_model:174")
	var axis := Vector3.RIGHT if box.size.x >= box.size.z else Vector3.BACK
	LapSpy_bridge_model.lap("bridge_model:175")
	var extent := maxf(box.size.x, box.size.z) * ROAD_SHARE
	LapSpy_bridge_model.lap("bridge_model:176")
	var profile := PackedFloat32Array()
	LapSpy_bridge_model.lap("bridge_model:177")
	profile.resize(INTERVALS + 1)
	LapSpy_bridge_model.lap("bridge_model:178")
	var triangles := GpuReadback.triangles(mesh)
	LapSpy_bridge_model.lap("bridge_model:179")
	var up := Vector3.UP * (box.size.y + 1.0)
	LapSpy_bridge_model.lap("bridge_model:180")
	for k: int in profile.size():
		LapSpy_bridge_model.lap("bridge_model:181")
		var centre := box.get_center() + axis * (extent * (float(k) / INTERVALS - 0.5))
		LapSpy_bridge_model.lap("bridge_model:182")
		var hit := triangles.intersect_segment(centre + up, centre - up)
		LapSpy_bridge_model.lap("bridge_model:183")
		if hit.is_empty():
			LapSpy_bridge_model.lap("bridge_model:184")
			profile.clear()
			LapSpy_bridge_model.lap("bridge_model:185")
			break
		LapSpy_bridge_model.lap("bridge_model:186")
		var point: Vector3 = hit["position"]
		LapSpy_bridge_model.lap("bridge_model:187")
		profile[k] = point.y
	LapSpy_bridge_model.lap("bridge_model:188")
	if not profile.is_empty() and (absf(profile[0] - profile[-1]) > SINK or profile[INTERVALS >> 1] <= maxf(profile[0], profile[-1])):
		LapSpy_bridge_model.lap("bridge_model:189")
		profile.clear()
	LapSpy_bridge_model.lap("bridge_model:190")
	mesh.set_meta(PROFILE, profile)
	LapSpy_bridge_model.lap("bridge_model:191")
	return profile
