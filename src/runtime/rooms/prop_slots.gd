class_name PropSlots
extends "res://src/shared/rooms/prop_plan.gd"
const LapSpy_prop_slots = preload("res://tools/lap_spy.gd")

const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const GAP_STEP: float = 0.5
const CROWN: float = 2.0
const TREE_SHELVES: StringName = &"tree_shelves"
const STONE_RESTS: StringName = &"stone_rests"
const GROUND_COVER: float = 0.4
const GROUND_COVER_KINDS: Array[String] = ["grass", "grass_large", "reed", "stones", "scree", "slab_grass"]
const ACCENT_INSET: float = 0.45
const ACCENT_ASIDE: float = 0.9

static func tucked_slot(room: MapRoomView, sides: Array[Dictionary], at: Array, radius: float,
		taken: Array[Vector3]) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:17")
	var drawn: Vector3 = pinned_slot(at)["position"]
	LapSpy_prop_slots.lap("prop_slots:18")
	var sign_x: float = 1.0 if drawn.x >= 0.0 else -1.0
	LapSpy_prop_slots.lap("prop_slots:19")
	var sign_z: float = 1.0 if drawn.z >= 0.0 else -1.0
	LapSpy_prop_slots.lap("prop_slots:20")
	var side_x: int = side_towards(room, Vector3(sign_x, 0.0, 0.0))
	LapSpy_prop_slots.lap("prop_slots:21")
	var side_z: int = side_towards(room, Vector3(0.0, 0.0, sign_z))
	LapSpy_prop_slots.lap("prop_slots:22")
	var reach_x: float = Grid.SIZE / 2 - side_inset(room, sides, side_x) - radius
	LapSpy_prop_slots.lap("prop_slots:23")
	var reach_z: float = Grid.SIZE / 2 - side_inset(room, sides, side_z) - radius
	LapSpy_prop_slots.lap("prop_slots:24")
	var aside: float = ActiveArea.WAY_HALF + radius + ACCENT_ASIDE
	LapSpy_prop_slots.lap("prop_slots:25")
	var along_x: float = clampf(absf(drawn.x), minf(aside, reach_x), reach_x)
	LapSpy_prop_slots.lap("prop_slots:26")
	var along_z: float = clampf(absf(drawn.z), minf(aside, reach_z), reach_z)
	LapSpy_prop_slots.lap("prop_slots:27")
	var against_x := Vector3(sign_x * reach_x, 0.0, sign_z * along_z)
	LapSpy_prop_slots.lap("prop_slots:28")
	var against_z := Vector3(sign_x * along_x, 0.0, sign_z * reach_z)
	LapSpy_prop_slots.lap("prop_slots:29")
	var corner := Vector3(sign_x * reach_x, 0.0, sign_z * reach_z)
	LapSpy_prop_slots.lap("prop_slots:30")
	var open_x: bool = side_x >= 0 and bool(sides[side_x]["opening"])
	LapSpy_prop_slots.lap("prop_slots:31")
	var open_z: bool = side_z >= 0 and bool(sides[side_z]["opening"])
	LapSpy_prop_slots.lap("prop_slots:32")
	var candidates: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:33")
	if open_x and open_z:
		LapSpy_prop_slots.lap("prop_slots:34")
		candidates = [corner, against_x, against_z]
	elif open_x:
		LapSpy_prop_slots.lap("prop_slots:36")
		candidates = [against_z, corner, against_x]
	elif open_z:
		LapSpy_prop_slots.lap("prop_slots:38")
		candidates = [against_x, corner, against_z]
	elif absf(drawn.x) >= absf(drawn.z):
		LapSpy_prop_slots.lap("prop_slots:40")
		candidates = [against_x, against_z, corner]
	else:
		LapSpy_prop_slots.lap("prop_slots:42")
		candidates = [against_z, against_x, corner]
	LapSpy_prop_slots.lap("prop_slots:43")
	for point: Vector3 in candidates:
		LapSpy_prop_slots.lap("prop_slots:44")
		if in_stairwell(room, point, radius) or not unoccupied(point, radius, taken):
			LapSpy_prop_slots.lap("prop_slots:45")
			continue
		LapSpy_prop_slots.lap("prop_slots:46")
		return {"position": point, "yaw": facing(-point), "side": -1, "lane_ok": true}
	LapSpy_prop_slots.lap("prop_slots:47")
	return {}

static func side_towards(room: MapRoomView, direction: Vector3) -> int:
	LapSpy_prop_slots.lap("prop_slots:50")
	for side: int in range(room.normals.size()):
		LapSpy_prop_slots.lap("prop_slots:51")
		if (room.normals[side] as Vector3).dot(direction) > 0.5:
			LapSpy_prop_slots.lap("prop_slots:52")
			return side
	LapSpy_prop_slots.lap("prop_slots:53")
	return -1

static func side_inset(room: MapRoomView, sides: Array[Dictionary], side: int) -> float:
	LapSpy_prop_slots.lap("prop_slots:56")
	if side < 0 or sides[side]["kind"] == "none":
		LapSpy_prop_slots.lap("prop_slots:57")
		return ACCENT_INSET
	LapSpy_prop_slots.lap("prop_slots:58")
	var rough: bool = sides[side]["kind"] != "stone" or not room.cave_sides[side].is_empty() or room.cave
	LapSpy_prop_slots.lap("prop_slots:59")
	return (ROUGH_INSET if rough else WALL_INSET) + ACCENT_INSET * 0.5

static func built_across(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, side: int) -> bool:
	LapSpy_prop_slots.lap("prop_slots:62")
	var facing_side: String = BakedRooms.SIDES[(side + 2) % 4]
	LapSpy_prop_slots.lap("prop_slots:63")
	for neighbor: String in catalogue.layout.beside(room.id, side):
		LapSpy_prop_slots.lap("prop_slots:64")
		if neighbor == room.id or int(neighbor) >= int(room.id):
			LapSpy_prop_slots.lap("prop_slots:65")
			continue
		LapSpy_prop_slots.lap("prop_slots:66")
		for other: String in overlay.room_props(catalogue, neighbor):
			LapSpy_prop_slots.lap("prop_slots:67")
			if PropNames.kind_of(other) == kind and PropNames.side_of(other) == facing_side:
				LapSpy_prop_slots.lap("prop_slots:68")
				return true
	LapSpy_prop_slots.lap("prop_slots:69")
	return false

static func spaced_slot(id: String, catalogue: MapCatalogue, overlay: MapOverlay, room: MapRoomView, sides: Array[Dictionary],
		kind: String, spec: Dictionary, taken: Array[Vector3], rng: RandomNumberGenerator, seeded_with: int, side: int, toward: String,
		memo: Dictionary) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:74")
	if float(spec.get("spacing", 0.0)) <= 0.0:
		LapSpy_prop_slots.lap("prop_slots:75")
		return find_slot(room, sides, spec, taken, rng, side, toward)
	LapSpy_prop_slots.lap("prop_slots:76")
	var apart: Array[Vector3] = spaced_from(id, catalogue, overlay, kind, spec, memo)
	LapSpy_prop_slots.lap("prop_slots:77")
	if apart.is_empty():
		LapSpy_prop_slots.lap("prop_slots:78")
		return find_slot(room, sides, spec, taken, rng, side, toward)
	LapSpy_prop_slots.lap("prop_slots:79")
	var kept: Array[Vector3] = taken.duplicate()
	LapSpy_prop_slots.lap("prop_slots:80")
	kept.append_array(apart)
	LapSpy_prop_slots.lap("prop_slots:81")
	var slot: Dictionary = find_slot(room, sides, spec, kept, rng, side, toward)
	LapSpy_prop_slots.lap("prop_slots:82")
	if slot.is_empty():
		LapSpy_prop_slots.lap("prop_slots:83")
		rng.seed = seeded_with
		LapSpy_prop_slots.lap("prop_slots:84")
		slot = find_slot(room, sides, spec, taken, rng, side, toward)
	LapSpy_prop_slots.lap("prop_slots:85")
	return slot

static func street_lamp_slot(id: String, catalogue: MapCatalogue, overlay: MapOverlay, room: MapRoomView, spec: Dictionary,
		taken: Array[Vector3], preferred: Dictionary, memo: Dictionary) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:89")
	var apart := spaced_from(id, catalogue, overlay, "lamp", spec, memo)
	LapSpy_prop_slots.lap("prop_slots:90")
	if not apart.is_empty():
		LapSpy_prop_slots.lap("prop_slots:91")
		var spaced := StreetDressing.post_slot(id, room, catalogue, spec, taken + apart, preferred)
		LapSpy_prop_slots.lap("prop_slots:92")
		if not spaced.is_empty():
			LapSpy_prop_slots.lap("prop_slots:93")
			return spaced
	LapSpy_prop_slots.lap("prop_slots:94")
	return StreetDressing.post_slot(id, room, catalogue, spec, taken, preferred)

static func spaced_from(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, spec: Dictionary,
		memo: Dictionary) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:98")
	var result: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:99")
	var layout: MapLayout = catalogue.layout
	LapSpy_prop_slots.lap("prop_slots:100")
	if layout == null:
		LapSpy_prop_slots.lap("prop_slots:101")
		return result
	LapSpy_prop_slots.lap("prop_slots:102")
	var reach: float = float(spec.get("spacing", 0.0)) - float(spec.get("footprint", 0.5)) - MARGIN
	LapSpy_prop_slots.lap("prop_slots:103")
	var centre: Vector2 = layout.centre_of(id)
	LapSpy_prop_slots.lap("prop_slots:104")
	for neighbour: String in SpacedProps.neighbours(layout, id):
		LapSpy_prop_slots.lap("prop_slots:105")
		var offset: Vector2 = (layout.centre_of(neighbour) - centre) * Grid.SIZE
		LapSpy_prop_slots.lap("prop_slots:106")
		for spot: Vector2 in spaced_spots(neighbour, catalogue, overlay, kind, memo):
			LapSpy_prop_slots.lap("prop_slots:107")
			result.append(Vector3(offset.x + spot.x, -offset.y + spot.y, reach))
	LapSpy_prop_slots.lap("prop_slots:108")
	return result

static func spaced_key(id: String, kind: String) -> String:
	LapSpy_prop_slots.lap("prop_slots:111")
	return "%s:%s" % [kind, id]

static func spaced_spots(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, memo: Dictionary) -> Array[Vector2]:
	LapSpy_prop_slots.lap("prop_slots:114")
	var memo_key: String = spaced_key(id, kind)
	LapSpy_prop_slots.lap("prop_slots:115")
	if memo.has(memo_key):
		LapSpy_prop_slots.lap("prop_slots:116")
		return memo[memo_key]
	LapSpy_prop_slots.lap("prop_slots:117")
	var result: Array[Vector2] = []
	LapSpy_prop_slots.lap("prop_slots:118")
	memo[memo_key] = result
	LapSpy_prop_slots.lap("prop_slots:119")
	var mine: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:120")
	for item: Dictionary in overlay.room_items(catalogue, id):
		LapSpy_prop_slots.lap("prop_slots:121")
		if item["origin"] != "seeded" and PropNames.kind_of(str(item["prop"])) == kind:
			LapSpy_prop_slots.lap("prop_slots:122")
			mine.append(item)
	LapSpy_prop_slots.lap("prop_slots:123")
	if mine.is_empty():
		LapSpy_prop_slots.lap("prop_slots:124")
		return result
	LapSpy_prop_slots.lap("prop_slots:125")
	var taken: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:126")
	var sides: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:127")
	var key: String = ""
	LapSpy_prop_slots.lap("prop_slots:128")
	var sky: String = BakedRooms.look_sky(catalogue, id)
	LapSpy_prop_slots.lap("prop_slots:129")
	for fixed: bool in [true, false]:
		LapSpy_prop_slots.lap("prop_slots:130")
		for item: Dictionary in mine:
			LapSpy_prop_slots.lap("prop_slots:131")
			if item.has("at") != fixed:
				LapSpy_prop_slots.lap("prop_slots:132")
				continue
			LapSpy_prop_slots.lap("prop_slots:133")
			var name: String = item["prop"]
			LapSpy_prop_slots.lap("prop_slots:134")
			var spec: Dictionary = under_roof(PropNames.kind_row(kind), sky, PropNames.appearance_of(name))
			LapSpy_prop_slots.lap("prop_slots:135")
			if fixed:
				LapSpy_prop_slots.lap("prop_slots:136")
				var pinned: Vector3 = pinned_slot(item["at"])["position"]
				LapSpy_prop_slots.lap("prop_slots:137")
				result.append(Vector2(pinned.x, pinned.z))
				LapSpy_prop_slots.lap("prop_slots:138")
				taken.append(Vector3(pinned.x, pinned.z, float(spec.get("footprint", 0.5))))
				LapSpy_prop_slots.lap("prop_slots:139")
				continue
			LapSpy_prop_slots.lap("prop_slots:140")
			if float(spec.get("spacing", 0.0)) <= 0.0 or str(spec.get("place", "edge")) in ["span", "water", "center"]:
				LapSpy_prop_slots.lap("prop_slots:141")
				continue
			LapSpy_prop_slots.lap("prop_slots:142")
			if sides.is_empty():
				LapSpy_prop_slots.lap("prop_slots:143")
				key = OverlayKeys.stable_key(catalogue, id)
				LapSpy_prop_slots.lap("prop_slots:144")
				for side: int in range(4):
					LapSpy_prop_slots.lap("prop_slots:145")
					sides.append(BakedEdges.closure_on(catalogue, id, side))
			LapSpy_prop_slots.lap("prop_slots:146")
			var toward: String = "" if bool(spec.get("sided", false)) else PropNames.side_of(name)
			LapSpy_prop_slots.lap("prop_slots:147")
			var rng := RandomNumberGenerator.new()
			LapSpy_prop_slots.lap("prop_slots:148")
			rng.seed = slot_seed(key, item)
			LapSpy_prop_slots.lap("prop_slots:149")
			var slot: Dictionary = spaced_slot(id, catalogue, overlay, null, sides, kind, spec, taken, rng, slot_seed(key, item),
				-1, toward, memo)
			LapSpy_prop_slots.lap("prop_slots:151")
			if kind == "lamp" and spec.get("place") == "approach" and StreetDressing.is_street(catalogue, id):
				LapSpy_prop_slots.lap("prop_slots:152")
				slot = street_lamp_slot(id, catalogue, overlay, null, spec, taken, slot, memo)
			LapSpy_prop_slots.lap("prop_slots:153")
			if slot.is_empty():
				LapSpy_prop_slots.lap("prop_slots:154")
				continue
			LapSpy_prop_slots.lap("prop_slots:155")
			var point: Vector3 = slot["position"]
			LapSpy_prop_slots.lap("prop_slots:156")
			result.append(Vector2(point.x, point.z))
			LapSpy_prop_slots.lap("prop_slots:157")
			taken.append_array(footprints(spec, slot))
	LapSpy_prop_slots.lap("prop_slots:158")
	return result

static func is_ground_cover(kind: String) -> bool:
	LapSpy_prop_slots.lap("prop_slots:161")
	return kind in GROUND_COVER_KINDS or kind in NatureKit.ORDINARY_REEDS

static func scatter_kind(batch: Node) -> String:
	LapSpy_prop_slots.lap("prop_slots:164")
	return String(batch.name).trim_prefix("Terrain_").trim_prefix(FeatureDressing.BATCH_PREFIX)

static func keep_off(room: MapRoomView, rect: Rect2) -> void:
	LapSpy_prop_slots.lap("prop_slots:167")
	var held: Array[Rect2] = []
	LapSpy_prop_slots.lap("prop_slots:168")
	held.assign(room.get_meta(STONE_RESTS, []) as Array)
	LapSpy_prop_slots.lap("prop_slots:169")
	if not held.has(rect):
		LapSpy_prop_slots.lap("prop_slots:170")
		held.append(rect)
	LapSpy_prop_slots.lap("prop_slots:171")
	room.set_meta(STONE_RESTS, held)

static func occupied(room: MapRoomView, scatter: bool = true) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:174")
	var result: Array[Vector3] = _scatter_taken(room) if scatter else ([] as Array[Vector3])
	LapSpy_prop_slots.lap("prop_slots:175")
	_append_firm(room, result)
	LapSpy_prop_slots.lap("prop_slots:176")
	return result

static func placement_taken(room: MapRoomView, firm: Array[Vector3]) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:179")
	var taken := _scatter_taken(room)
	LapSpy_prop_slots.lap("prop_slots:180")
	firm.clear()
	LapSpy_prop_slots.lap("prop_slots:181")
	_append_firm(room, firm)
	LapSpy_prop_slots.lap("prop_slots:182")
	taken.append_array(firm)
	LapSpy_prop_slots.lap("prop_slots:183")
	return taken

static func _scatter_taken(room: MapRoomView) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:186")
	var own := CaveFormations.footprints(room)
	LapSpy_prop_slots.lap("prop_slots:187")
	for child: Node in room.get_children():
		LapSpy_prop_slots.lap("prop_slots:188")
		var batch := child as MultiMeshInstance3D
		LapSpy_prop_slots.lap("prop_slots:189")
		if batch == null or not bool(batch.get_meta("decorative", false)):
			LapSpy_prop_slots.lap("prop_slots:190")
			continue
		LapSpy_prop_slots.lap("prop_slots:191")
		if bool(batch.get_meta("overhead", false)):
			LapSpy_prop_slots.lap("prop_slots:192")
			continue
		LapSpy_prop_slots.lap("prop_slots:193")
		var kind: String = scatter_kind(batch)
		LapSpy_prop_slots.lap("prop_slots:194")
		if is_ground_cover(kind):
			LapSpy_prop_slots.lap("prop_slots:195")
			continue
		LapSpy_prop_slots.lap("prop_slots:196")
		var reach: float = 1.0
		LapSpy_prop_slots.lap("prop_slots:197")
		if NatureKit.has(kind):
			LapSpy_prop_slots.lap("prop_slots:198")
			reach = NatureMeshes.drawn_radius_of(kind)
		elif batch.name == "CavePillars":
			LapSpy_prop_slots.lap("prop_slots:200")
			reach = 1.3
		LapSpy_prop_slots.lap("prop_slots:201")
		var placements: Array = BatchPoses.of(batch)
		LapSpy_prop_slots.lap("prop_slots:202")
		for pose: Transform3D in placements.slice(0, int(batch.get_meta(DialRanks.BASE, placements.size()))):
			LapSpy_prop_slots.lap("prop_slots:203")
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			LapSpy_prop_slots.lap("prop_slots:204")
			if radius < GROUND_COVER:
				LapSpy_prop_slots.lap("prop_slots:205")
				continue
			LapSpy_prop_slots.lap("prop_slots:206")
			own.append(Vector3(pose.origin.x, pose.origin.z, radius))
	LapSpy_prop_slots.lap("prop_slots:207")
	var squeeze := Vector2(minf(room.shape_back.x.x / room.shape_back.y.y, 1.0), minf(room.shape_back.z.z / room.shape_back.y.y, 1.0))
	LapSpy_prop_slots.lap("prop_slots:208")
	if squeeze == Vector2.ONE:
		LapSpy_prop_slots.lap("prop_slots:209")
		return own
	LapSpy_prop_slots.lap("prop_slots:210")
	var result: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:211")
	for circle: Vector3 in own:
		LapSpy_prop_slots.lap("prop_slots:212")
		result.append_array(ground_footprints(circle, squeeze))
	LapSpy_prop_slots.lap("prop_slots:213")
	return result

static func ground_footprints(circle: Vector3, squeeze: Vector2) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:216")
	var radius: float = circle.z * minf(squeeze.x, squeeze.y)
	LapSpy_prop_slots.lap("prop_slots:217")
	var out: float = circle.z * maxf(squeeze.x, squeeze.y) - radius
	LapSpy_prop_slots.lap("prop_slots:218")
	var axis: Vector2 = Vector2.RIGHT if squeeze.x > squeeze.y else Vector2.DOWN
	LapSpy_prop_slots.lap("prop_slots:219")
	var steps: int = maxi(1, ceili(out / radius))
	LapSpy_prop_slots.lap("prop_slots:220")
	var result: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:221")
	for step: int in range(-steps, steps + 1):
		LapSpy_prop_slots.lap("prop_slots:222")
		var at: Vector2 = Vector2(circle.x, circle.y) + axis * (out * step / steps)
		LapSpy_prop_slots.lap("prop_slots:223")
		result.append(Vector3(at.x, at.y, radius))
	LapSpy_prop_slots.lap("prop_slots:224")
	return result

static func _append_firm(room: MapRoomView, result: Array[Vector3]) -> void:
	LapSpy_prop_slots.lap("prop_slots:227")
	for plot: Rect2 in RoomTown.alley_plots(room):
		LapSpy_prop_slots.lap("prop_slots:228")
		result.append_array(rect_footprints(plot))
	LapSpy_prop_slots.lap("prop_slots:229")
	for group_name: String in ["Frontage", "TownProps"]:
		LapSpy_prop_slots.lap("prop_slots:230")
		if not room.has_node(group_name):
			LapSpy_prop_slots.lap("prop_slots:231")
			continue
		LapSpy_prop_slots.lap("prop_slots:232")
		for child: Node in room.get_node(group_name).get_children():
			LapSpy_prop_slots.lap("prop_slots:233")
			var standing := child as MeshInstance3D
			LapSpy_prop_slots.lap("prop_slots:234")
			if standing == null or standing.mesh == null:
				LapSpy_prop_slots.lap("prop_slots:235")
				continue
			LapSpy_prop_slots.lap("prop_slots:236")
			var box: AABB = standing.transform * standing.mesh.get_aabb()
			LapSpy_prop_slots.lap("prop_slots:237")
			result.append_array(rect_footprints(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))))
	LapSpy_prop_slots.lap("prop_slots:238")
	var furniture := room.get_node_or_null("HouseFurniture") as HouseFurniture.Layout
	LapSpy_prop_slots.lap("prop_slots:239")
	if furniture != null:
		LapSpy_prop_slots.lap("prop_slots:240")
		result.append_array(furniture.footprints)
	LapSpy_prop_slots.lap("prop_slots:241")
	result.append_array(RoomCliffs.cliff_taken(room))
	LapSpy_prop_slots.lap("prop_slots:242")
	result.append_array(RoomTrees.trunk_taken(room))
	LapSpy_prop_slots.lap("prop_slots:243")
	result.append_array(MallornFlet.taken(room))
	LapSpy_prop_slots.lap("prop_slots:244")
	for rest: Rect2 in room.get_meta(STONE_RESTS, []):
		LapSpy_prop_slots.lap("prop_slots:245")
		result.append_array(rect_footprints(rest))

static func on_named_side(slot: Dictionary, toward: String) -> bool:
	LapSpy_prop_slots.lap("prop_slots:248")
	var direction: Vector3 = toward_direction(toward)
	LapSpy_prop_slots.lap("prop_slots:249")
	if direction.is_zero_approx():
		LapSpy_prop_slots.lap("prop_slots:250")
		return true
	LapSpy_prop_slots.lap("prop_slots:251")
	var point: Vector3 = slot["position"]
	LapSpy_prop_slots.lap("prop_slots:252")
	return Vector3(point.x, 0.0, point.z).normalized().dot(direction) > 0.6

static func clear_scatter(room: MapRoomView, circles: Array[Vector3]) -> void:
	LapSpy_prop_slots.lap("prop_slots:255")
	for child: Node in room.get_children():
		LapSpy_prop_slots.lap("prop_slots:256")
		var batch := child as MultiMeshInstance3D
		LapSpy_prop_slots.lap("prop_slots:257")
		if batch == null or not bool(batch.get_meta("decorative", false)) or bool(batch.get_meta("overhead", false)):
			LapSpy_prop_slots.lap("prop_slots:258")
			continue
		LapSpy_prop_slots.lap("prop_slots:259")
		var kind: String = scatter_kind(batch)
		LapSpy_prop_slots.lap("prop_slots:260")
		var reach: float = NatureMeshes.drawn_radius_of(kind) if NatureKit.has(kind) else 1.0
		LapSpy_prop_slots.lap("prop_slots:261")
		var placements: Array = BatchPoses.of(batch)
		LapSpy_prop_slots.lap("prop_slots:262")
		var cleared: Dictionary[int, Transform3D] = {}
		LapSpy_prop_slots.lap("prop_slots:263")
		for i: int in range(placements.size()):
			LapSpy_prop_slots.lap("prop_slots:264")
			var pose: Transform3D = placements[i]
			LapSpy_prop_slots.lap("prop_slots:265")
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			LapSpy_prop_slots.lap("prop_slots:266")
			if radius <= 0.0:
				LapSpy_prop_slots.lap("prop_slots:267")
				continue
			LapSpy_prop_slots.lap("prop_slots:268")
			for circle: Vector3 in circles:
				LapSpy_prop_slots.lap("prop_slots:269")
				if Vector2(pose.origin.x, pose.origin.z).distance_to(Vector2(circle.x, circle.y)) < radius + circle.z:
					LapSpy_prop_slots.lap("prop_slots:270")
					cleared[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), pose.origin)
					LapSpy_prop_slots.lap("prop_slots:271")
					if NatureKit.is_tree(kind): WoodCrowns.drop_on(room, pose.origin)
					LapSpy_prop_slots.lap("prop_slots:272")
					break
		LapSpy_prop_slots.lap("prop_slots:273")
		BatchPoses.move(batch, cleared)

static func rect_footprints(rect: Rect2) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:276")
	var result: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:277")
	var radius: float = maxf(minf(rect.size.x, rect.size.y) * 0.5, 0.3)
	LapSpy_prop_slots.lap("prop_slots:278")
	var along_x: bool = rect.size.x >= rect.size.y
	LapSpy_prop_slots.lap("prop_slots:279")
	var length: float = maxf(rect.size.x, rect.size.y)
	LapSpy_prop_slots.lap("prop_slots:280")
	var centre: Vector2 = rect.get_center()
	LapSpy_prop_slots.lap("prop_slots:281")
	var offset: float = -length * 0.5 + radius
	LapSpy_prop_slots.lap("prop_slots:282")
	while true:
		LapSpy_prop_slots.lap("prop_slots:283")
		var point: Vector2 = centre + (Vector2(offset, 0.0) if along_x else Vector2(0.0, offset))
		LapSpy_prop_slots.lap("prop_slots:284")
		result.append(Vector3(point.x, point.y, radius))
		LapSpy_prop_slots.lap("prop_slots:285")
		if offset + radius >= length * 0.5 - 0.001:
			LapSpy_prop_slots.lap("prop_slots:286")
			break
		LapSpy_prop_slots.lap("prop_slots:287")
		offset = minf(offset + radius * 2.0, length * 0.5 - radius)
	LapSpy_prop_slots.lap("prop_slots:288")
	return result

static func in_stairwell(room: MapRoomView, point: Vector3, radius: float) -> bool:
	LapSpy_prop_slots.lap("prop_slots:291")
	return room != null and RoomExits.in_stairwell(room, point, radius)

static func usable(room: MapRoomView, candidate: Dictionary, spec: Dictionary, taken: Array[Vector3]) -> bool:
	LapSpy_prop_slots.lap("prop_slots:294")
	var circles: Array[Vector3] = footprints(spec, candidate)
	LapSpy_prop_slots.lap("prop_slots:295")
	if circles.is_empty():
		LapSpy_prop_slots.lap("prop_slots:296")
		return true
	LapSpy_prop_slots.lap("prop_slots:297")
	var lane_ok: bool = bool(candidate.get("lane_ok", false)) or (CaveRoomField.of(room) != null and str(spec.get("place", "edge")) != "wall")
	LapSpy_prop_slots.lap("prop_slots:298")
	var area: ActiveArea = RoomArea.dressing_of(room)
	LapSpy_prop_slots.lap("prop_slots:299")
	var off_stand: bool = bool(spec.get("off_stand", false))
	LapSpy_prop_slots.lap("prop_slots:300")
	for circle: Vector3 in circles:
		LapSpy_prop_slots.lap("prop_slots:301")
		var point := Vector3(circle.x, 0.0, circle.y)
		LapSpy_prop_slots.lap("prop_slots:302")
		if not fits_floor(point, circle.z) or CaveRoomField.in_rock(room, point, circle.z):
			LapSpy_prop_slots.lap("prop_slots:303")
			return false
		LapSpy_prop_slots.lap("prop_slots:304")
		if spec.has(TREE_SHELVES):
			LapSpy_prop_slots.lap("prop_slots:305")
			for shelf: Rect2 in spec[TREE_SHELVES]:
				LapSpy_prop_slots.lap("prop_slots:306")
				if shelf.grow(circle.z).has_point(Vector2(point.x, point.z)):
					LapSpy_prop_slots.lap("prop_slots:307")
					return false
		LapSpy_prop_slots.lap("prop_slots:308")
		if off_stand and Vector2(point.x - area.stand.x, point.z - area.stand.z).length() < circle.z + NamedTrees.STAND_CLEAR:
			LapSpy_prop_slots.lap("prop_slots:309")
			return false
		LapSpy_prop_slots.lap("prop_slots:310")
		if not clear_lane(area, point, circle.z, lane_ok):
			LapSpy_prop_slots.lap("prop_slots:311")
			return false
		LapSpy_prop_slots.lap("prop_slots:312")
		if spec.has(PropAmounts.KEEPS_WAYS) and area.on_way(point, circle.z):
			LapSpy_prop_slots.lap("prop_slots:313")
			return false
		LapSpy_prop_slots.lap("prop_slots:314")
		if in_stairwell(room, point, circle.z):
			LapSpy_prop_slots.lap("prop_slots:315")
			return false
		LapSpy_prop_slots.lap("prop_slots:316")
		if spec.has("length") and not RoadLines.fits_road(room, point, circle.z):
			LapSpy_prop_slots.lap("prop_slots:317")
			return false
		LapSpy_prop_slots.lap("prop_slots:318")
		if not unoccupied(point, circle.z, taken):
			LapSpy_prop_slots.lap("prop_slots:319")
			return false
	LapSpy_prop_slots.lap("prop_slots:320")
	return true

static func wall_clearance(point: Vector3, normal: Vector3, spans: Array, radius: float) -> Vector3:
	LapSpy_prop_slots.lap("prop_slots:323")
	var along := point.dot(Vector3(-normal.z, 0.0, normal.x))
	LapSpy_prop_slots.lap("prop_slots:324")
	var reach := point.dot(normal)
	LapSpy_prop_slots.lap("prop_slots:325")
	var limit := reach
	LapSpy_prop_slots.lap("prop_slots:326")
	for span: Dictionary in spans:
		LapSpy_prop_slots.lap("prop_slots:327")
		if float(span["from"]) >= along + radius or float(span["to"]) <= along - radius:
			LapSpy_prop_slots.lap("prop_slots:328")
			continue
		LapSpy_prop_slots.lap("prop_slots:329")
		if span["kind"] == "wall":
			LapSpy_prop_slots.lap("prop_slots:330")
			limit = minf(limit, float(span["face"]) - radius)
	LapSpy_prop_slots.lap("prop_slots:331")
	return point + normal * (limit - reach)

static func room_faces(room: MapRoomView) -> Array[float]:
	LapSpy_prop_slots.lap("prop_slots:334")
	return room.built_facts.wall_faces if room != null and not room.built_facts.wall_faces.is_empty() else UNIT_FACES

static func room_backs(room: MapRoomView, spec: Dictionary) -> Array[float]:
	LapSpy_prop_slots.lap("prop_slots:337")
	if room == null or str(spec.get("place", "edge")) != "wall" or room.cave or CaveRoomField.of(room) != null:
		LapSpy_prop_slots.lap("prop_slots:338")
		return NO_BACKS
	LapSpy_prop_slots.lap("prop_slots:339")
	return wall_backs(spec, room_faces(room))

static func matches_pose(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, place: String,
		radius: float, taken: Array[Vector3], saved: Dictionary) -> bool:
	LapSpy_prop_slots.lap("prop_slots:343")
	if saved.get("place", "") != place or float(saved["radius"]) != radius or saved["length"] != spec.get("length") \
			or float(saved["depth"]) != float(spec.get("depth", 0.0)) or bool(saved["closed"]) != bool(spec.get("closed_only", false)) \
			or int(saved["surface"]) != surface_key(place, sides):
		LapSpy_prop_slots.lap("prop_slots:346")
		return false
	LapSpy_prop_slots.lap("prop_slots:347")
	if place in ["approach", "corner", "quadrant"]:
		LapSpy_prop_slots.lap("prop_slots:348")
		for corner: String in CORNERS:
			LapSpy_prop_slots.lap("prop_slots:349")
			var key: String = corner.replace("corner", "quadrant") if place == "quadrant" else corner
			LapSpy_prop_slots.lap("prop_slots:350")
			if bool((room.anchors.get(key, {}) as Dictionary).get("by_hand", false)):
				LapSpy_prop_slots.lap("prop_slots:351")
				return false
	LapSpy_prop_slots.lap("prop_slots:352")
	var slot: Dictionary = saved["slot"]
	LapSpy_prop_slots.lap("prop_slots:353")
	if bool(spec.get("holds", false)) and not MapProps.held_at(room, slot):
		LapSpy_prop_slots.lap("prop_slots:354")
		return false
	LapSpy_prop_slots.lap("prop_slots:355")
	if place == "wall":
		LapSpy_prop_slots.lap("prop_slots:356")
		if room.cave or CaveRoomField.of(room) != null or room.normals != ActiveArea.SIDE_NORMALS:
			LapSpy_prop_slots.lap("prop_slots:357")
			return false
		LapSpy_prop_slots.lap("prop_slots:358")
		for material: String in room.cave_sides:
			LapSpy_prop_slots.lap("prop_slots:359")
			if not material.is_empty():
				LapSpy_prop_slots.lap("prop_slots:360")
				return false
		LapSpy_prop_slots.lap("prop_slots:361")
		var side: int = int(slot["side"])
		LapSpy_prop_slots.lap("prop_slots:362")
		if sides[side]["kind"] == "stone" and Grid.SIZE / 2 - (slot["position"] as Vector3).dot(room.normals[side]) < room_backs(room, spec)[side] - 0.001:
			LapSpy_prop_slots.lap("prop_slots:363")
			return false
		LapSpy_prop_slots.lap("prop_slots:364")
		if way_through(room, side) or not clear_of_opening(room, sides, slot, radius):
			LapSpy_prop_slots.lap("prop_slots:365")
			return false
	LapSpy_prop_slots.lap("prop_slots:366")
	if saved.has("area") and saved["area"] != area_key(RoomArea.dressing_of(room)):
		LapSpy_prop_slots.lap("prop_slots:367")
		return false
	LapSpy_prop_slots.lap("prop_slots:368")
	for witness: Vector3 in saved.get("blocked", []):
		LapSpy_prop_slots.lap("prop_slots:369")
		if not taken.has(witness):
			LapSpy_prop_slots.lap("prop_slots:370")
			return false
	LapSpy_prop_slots.lap("prop_slots:371")
	return usable(room, slot, spec, taken)

static func find_slot(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], rng: RandomNumberGenerator, side: int = -1, toward: String = "", walled: bool = false) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:375")
	var place: String = str(spec.get("place", "edge"))
	LapSpy_prop_slots.lap("prop_slots:376")
	if place == "center":
		LapSpy_prop_slots.lap("prop_slots:377")
		var middle: Variant = moved_slot(room.anchors, "center")
		LapSpy_prop_slots.lap("prop_slots:378")
		return {"position": middle if middle != null else Vector3.ZERO, "yaw": 0.0, "side": -1}
	LapSpy_prop_slots.lap("prop_slots:379")
	if place == "span":
		LapSpy_prop_slots.lap("prop_slots:380")
		return span_slot(room, side)
	LapSpy_prop_slots.lap("prop_slots:381")
	if side >= 0 and bool(sides[side]["opening"]):
		LapSpy_prop_slots.lap("prop_slots:382")
		return portal_slot(room, side)
	LapSpy_prop_slots.lap("prop_slots:383")
	var clock: int = BuildClock.now()
	LapSpy_prop_slots.lap("prop_slots:384")
	var candidates: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:385")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_slots.lap("prop_slots:386")
	if room != null and not room.prop_plan.is_empty() and toward.is_empty() and not walled and not room.bridge:
		LapSpy_prop_slots.lap("prop_slots:387")
		var saved: Dictionary = room.prop_plan.get(rng.state, {})
		LapSpy_prop_slots.lap("prop_slots:388")
		if not saved.is_empty() and matches_pose(room, sides, spec, place, radius, taken, saved):
			LapSpy_prop_slots.lap("prop_slots:389")
			rng.state = int(saved["end"])
			LapSpy_prop_slots.lap("prop_slots:390")
			BuildClock.lap(&"props.baked", clock)
			LapSpy_prop_slots.lap("prop_slots:391")
			return (saved["slot"] as Dictionary).duplicate()
	LapSpy_prop_slots.lap("prop_slots:392")
	if room != null:
		LapSpy_prop_slots.lap("prop_slots:393")
		BuildClock.lap(&"props.search", clock)
	LapSpy_prop_slots.lap("prop_slots:394")
	var unchecked: bool = place == NamedTrees.MIDDLE and toward_direction(toward).is_zero_approx()
	LapSpy_prop_slots.lap("prop_slots:395")
	match place:
		"wall":
			LapSpy_prop_slots.lap("prop_slots:397")
			candidates = wall_slots(room, sides, rng, bool(spec.get("closed_only", false)), room_backs(room, spec))
		"middle":
			LapSpy_prop_slots.lap("prop_slots:399")
			candidates = PropMiddle.slots(room, sides, radius, place, rng)
		NamedTrees.MIDDLE, NamedTrees.ROWS, NamedTrees.FRONT, NamedTrees.FALLEN:
			LapSpy_prop_slots.lap("prop_slots:401")
			candidates = NamedTrees.slots(place, spec, RoomArea.dressing_of(room), sides, rng, not unchecked)
		_:
			LapSpy_prop_slots.lap("prop_slots:403")
			candidates = floor_order(place, spec, radius, sides, room.anchors if room != null else {}, rng)
	LapSpy_prop_slots.lap("prop_slots:404")
	if not toward_direction(toward).is_zero_approx():
		LapSpy_prop_slots.lap("prop_slots:405")
		var preferred: Array[Dictionary] = toward_slots(room, sides, toward, place, radius, rng, room_backs(room, spec))
		LapSpy_prop_slots.lap("prop_slots:406")
		preferred.append_array(nearest_first(candidates, toward_direction(toward)))
		LapSpy_prop_slots.lap("prop_slots:407")
		candidates = preferred
	LapSpy_prop_slots.lap("prop_slots:408")
	var deck: Dictionary = span_slot(room) if room != null and room.bridge and room.deck_front.is_empty() else {}
	LapSpy_prop_slots.lap("prop_slots:409")
	for candidate: Dictionary in candidates:
		LapSpy_prop_slots.lap("prop_slots:410")
		if unchecked and not NamedTrees.stands_clear(RoomArea.dressing_of(room), sides, candidate["position"], radius):
			LapSpy_prop_slots.lap("prop_slots:411")
			continue
		LapSpy_prop_slots.lap("prop_slots:412")
		if place == "wall":
			LapSpy_prop_slots.lap("prop_slots:413")
			var wall := int(candidate.get("side", -1))
			LapSpy_prop_slots.lap("prop_slots:414")
			if wall >= 0 and room != null and wall < room.normals.size():
				LapSpy_prop_slots.lap("prop_slots:415")
				var normal := room.normals[wall]
				LapSpy_prop_slots.lap("prop_slots:416")
				var tangent := Vector3(-normal.z, 0.0, normal.x)
				LapSpy_prop_slots.lap("prop_slots:417")
				var at: Vector3 = candidate["position"]
				LapSpy_prop_slots.lap("prop_slots:418")
				var along := at.dot(tangent)
				LapSpy_prop_slots.lap("prop_slots:419")
				var shifted := beside_pier(room, wall, along, radius)
				LapSpy_prop_slots.lap("prop_slots:420")
				if shifted != along:
					LapSpy_prop_slots.lap("prop_slots:421")
					candidate = candidate.merged({"position": at + tangent * (shifted - along)}, true)
			LapSpy_prop_slots.lap("prop_slots:422")
			if not clear_of_opening(room, sides, candidate, radius):
				LapSpy_prop_slots.lap("prop_slots:423")
				continue
		LapSpy_prop_slots.lap("prop_slots:424")
		if not deck.is_empty() and over_air(room, deck, candidate, radius, place):
			LapSpy_prop_slots.lap("prop_slots:425")
			continue
		LapSpy_prop_slots.lap("prop_slots:426")
		if place == "wall" and way_through(room, int(candidate.get("side", -1))):
			LapSpy_prop_slots.lap("prop_slots:427")
			continue
		LapSpy_prop_slots.lap("prop_slots:428")
		if walled and not MapProps.walled_slot(room, candidate):
			LapSpy_prop_slots.lap("prop_slots:429")
			continue
		LapSpy_prop_slots.lap("prop_slots:430")
		if bool(spec.get("holds", false)) and not MapProps.held_at(room, candidate):
			LapSpy_prop_slots.lap("prop_slots:431")
			continue
		LapSpy_prop_slots.lap("prop_slots:432")
		if usable(room, candidate, spec, taken):
			LapSpy_prop_slots.lap("prop_slots:433")
			return candidate.duplicate() if place in ["corner", "approach"] else candidate
	LapSpy_prop_slots.lap("prop_slots:434")
	if place == "corner" and bool(spec.get("between_trees", false)):
		LapSpy_prop_slots.lap("prop_slots:435")
		var trunks: Array[Vector3] = []
		LapSpy_prop_slots.lap("prop_slots:436")
		var wooded: bool = false
		LapSpy_prop_slots.lap("prop_slots:437")
		for circle: Vector3 in taken:
			LapSpy_prop_slots.lap("prop_slots:438")
			wooded = wooded or circle.z > CROWN
			LapSpy_prop_slots.lap("prop_slots:439")
			trunks.append(Vector3(circle.x, circle.y, circle.z * TerrainPlacing.TRUNK_SHARE if circle.z > CROWN else circle.z))
		LapSpy_prop_slots.lap("prop_slots:440")
		if wooded:
			LapSpy_prop_slots.lap("prop_slots:441")
			for candidate: Dictionary in gap_slots(radius):
				LapSpy_prop_slots.lap("prop_slots:442")
				if usable(room, candidate, spec, trunks):
					LapSpy_prop_slots.lap("prop_slots:443")
					return candidate
	LapSpy_prop_slots.lap("prop_slots:444")
	return {}

static func way_through(room: MapRoomView, side: int) -> bool:
	LapSpy_prop_slots.lap("prop_slots:447")
	if room == null or side < 0 or side >= room.side_steps.size():
		LapSpy_prop_slots.lap("prop_slots:448")
		return false
	LapSpy_prop_slots.lap("prop_slots:449")
	return bool((room.side_steps[side] as Dictionary).get("climb", false))

const HANG_HIGHEST: float = 3.6
const HEAD_HEIGHT: float = 1.9
const BODY_CLEARANCE: float = 0.6
const WIDE_OPENING_HALF: float = 4.2
const HANG_GAP: float = 0.05
const WAY_SLACK: float = 0.3
const SEAT_STEP: float = 0.4
const SEAT_APART: float = 1.2
const SIDE_TIE: float = 0.01
const HELD_LEAST: float = 0.8
const HUNG_LEAST: float = 0.5
const SPAN_GAP: float = 0.12
const MOUNT_IRON := Color(0.2, 0.23, 0.25)

static func model_hangs(model: String) -> bool:
	LapSpy_prop_slots.lap("prop_slots:466")
	return bool(NatureKit.entry_of(model).get("hangs", false))

const FACES_META: StringName = &"held_faces"

static func hold_faces(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary]) -> void:
	LapSpy_prop_slots.lap("prop_slots:471")
	var drawn: Array[float] = UNIT_FACES
	LapSpy_prop_slots.lap("prop_slots:472")
	if catalogue != null and catalogue.layout != null and catalogue.layout.room_table.has(room.id):
		LapSpy_prop_slots.lap("prop_slots:473")
		drawn = wall_faces(catalogue.layout, room.id)
	LapSpy_prop_slots.lap("prop_slots:474")
	var faces: Array[float] = []
	LapSpy_prop_slots.lap("prop_slots:475")
	for side: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:476")
		var rough: bool = room.cave or CaveRoomField.of(room) != null or str(sides[side]["kind"]) != "stone" \
			or (side < room.cave_sides.size() and not room.cave_sides[side].is_empty())
		LapSpy_prop_slots.lap("prop_slots:478")
		faces.append(Grid.SIZE / 2.0 if rough else drawn[side] - HANG_GAP)
	LapSpy_prop_slots.lap("prop_slots:479")
	room.set_meta(FACES_META, faces)

static func held_face(room: MapRoomView, side: int) -> float:
	LapSpy_prop_slots.lap("prop_slots:482")
	if room == null or side < 0 or side >= 4 or not room.has_meta(FACES_META):
		LapSpy_prop_slots.lap("prop_slots:483")
		return Grid.SIZE / 2.0
	LapSpy_prop_slots.lap("prop_slots:484")
	var faces: Array[float] = room.get_meta(FACES_META)
	LapSpy_prop_slots.lap("prop_slots:485")
	return faces[side]

static func on_face(room: MapRoomView, slot: Dictionary) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:488")
	var side: int = int(slot.get("side", -1))
	LapSpy_prop_slots.lap("prop_slots:489")
	if side < 0 or room == null or slot.has("off_wall"):
		LapSpy_prop_slots.lap("prop_slots:490")
		return slot
	LapSpy_prop_slots.lap("prop_slots:491")
	var face: float = held_face(room, side)
	LapSpy_prop_slots.lap("prop_slots:492")
	if face >= Grid.SIZE / 2.0:
		LapSpy_prop_slots.lap("prop_slots:493")
		return slot
	LapSpy_prop_slots.lap("prop_slots:494")
	var back: Vector3 = room.normals[side]
	LapSpy_prop_slots.lap("prop_slots:495")
	var at: Vector3 = slot["position"]
	LapSpy_prop_slots.lap("prop_slots:496")
	var seated: Dictionary = slot.duplicate()
	LapSpy_prop_slots.lap("prop_slots:497")
	seated["position"] = at + back * (face - at.dot(back))
	LapSpy_prop_slots.lap("prop_slots:498")
	return seated

static func corner_touched(room: MapRoomView, slot: Dictionary, width: float) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:501")
	var at: Vector3 = slot["position"]
	LapSpy_prop_slots.lap("prop_slots:502")
	if int(slot.get("side", -1)) >= 0 or slot.has("hang_clear") or absf(at.x) < 0.01 or absf(at.z) < 0.01:
		LapSpy_prop_slots.lap("prop_slots:503")
		return slot
	LapSpy_prop_slots.lap("prop_slots:504")
	var face: float = minf(held_face(room, side_towards(room, Vector3(signf(at.x), 0.0, 0.0))), held_face(room, side_towards(room, Vector3(0.0, 0.0, signf(at.z)))))
	LapSpy_prop_slots.lap("prop_slots:505")
	var back: float = face - width / (2.0 * sqrt(2.0)) - SPAN_GAP
	LapSpy_prop_slots.lap("prop_slots:506")
	var touched: Dictionary = slot.duplicate()
	LapSpy_prop_slots.lap("prop_slots:507")
	touched["position"] = Vector3(signf(at.x) * back, at.y, signf(at.z) * back)
	LapSpy_prop_slots.lap("prop_slots:508")
	return touched

static func held_top(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, slot: Dictionary) -> float:
	LapSpy_prop_slots.lap("prop_slots:511")
	if room == null or catalogue == null or overlay == null or room.sky == BakedRooms.OPEN or room.aloft:
		LapSpy_prop_slots.lap("prop_slots:512")
		return 0.0
	LapSpy_prop_slots.lap("prop_slots:513")
	var at: Vector3 = slot["position"]
	LapSpy_prop_slots.lap("prop_slots:514")
	var top: float = RoomCeiling.height_over(room, catalogue, overlay, Vector3(at.x, 0.0, at.z)) - at.y
	LapSpy_prop_slots.lap("prop_slots:515")
	return top - HANG_GAP if top > HELD_LEAST else 0.0

static func hang_top(wanted: float) -> float:
	LapSpy_prop_slots.lap("prop_slots:518")
	return minf(wanted, minf(HANG_HIGHEST, MapRoof.BASE - MapRoof.CLEARANCE))

static func clear_of_opening(room: MapRoomView, sides: Array[Dictionary], slot: Dictionary, radius: float) -> bool:
	LapSpy_prop_slots.lap("prop_slots:521")
	var side: int = int(slot.get("side", -1))
	LapSpy_prop_slots.lap("prop_slots:522")
	if side < 0:
		LapSpy_prop_slots.lap("prop_slots:523")
		return true
	LapSpy_prop_slots.lap("prop_slots:524")
	var normal: Vector3 = room.normals[side] if room != null and side < room.normals.size() else Vector3.ZERO
	LapSpy_prop_slots.lap("prop_slots:525")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_slots.lap("prop_slots:526")
	var along := (slot["position"] as Vector3).dot(tangent)
	LapSpy_prop_slots.lap("prop_slots:527")
	if beside_pier(room, side, along, radius) != along:
		LapSpy_prop_slots.lap("prop_slots:528")
		return false
	LapSpy_prop_slots.lap("prop_slots:529")
	var facts := RoomBuild.side(room, side)
	LapSpy_prop_slots.lap("prop_slots:530")
	if TypedRead.flag(facts, "walled") and not TypedRead.flag(facts, "outside_model") and not TypedRead.arr(facts, "stretches").is_empty():
		LapSpy_prop_slots.lap("prop_slots:531")
		return RoomBuild.wall_run(facts, along - radius, along + radius)
	LapSpy_prop_slots.lap("prop_slots:532")
	var wide: bool = room != null and side < room.wide_sides.size() and room.wide_sides[side]
	LapSpy_prop_slots.lap("prop_slots:533")
	return beside_opening(sides, slot, normal, radius, WIDE_OPENING_HALF if wide else OPENING_HALF)

static func beside_pier(room: MapRoomView, side: int, offset: float, radius: float) -> float:
	LapSpy_prop_slots.lap("prop_slots:536")
	if room == null or side < 0 or side >= room.built_facts.wall_parts.size():
		LapSpy_prop_slots.lap("prop_slots:537")
		return offset
	LapSpy_prop_slots.lap("prop_slots:538")
	for part: Dictionary in room.built_facts.wall_parts[side]:
		LapSpy_prop_slots.lap("prop_slots:539")
		if part.get("kind") != "pier":
			LapSpy_prop_slots.lap("prop_slots:540")
			continue
		LapSpy_prop_slots.lap("prop_slots:541")
		var lo := float(part["from"])
		LapSpy_prop_slots.lap("prop_slots:542")
		var hi := float(part["to"])
		LapSpy_prop_slots.lap("prop_slots:543")
		if offset + radius > lo and offset - radius < hi:
			LapSpy_prop_slots.lap("prop_slots:544")
			var gap := maxf(radius, 0.75) + 0.2
			LapSpy_prop_slots.lap("prop_slots:545")
			return lo - gap if lo > 0 else hi + gap
	LapSpy_prop_slots.lap("prop_slots:546")
	return offset

static func nearest_side(room: MapRoomView, at: Vector3) -> int:
	LapSpy_prop_slots.lap("prop_slots:549")
	var side: int = 0
	LapSpy_prop_slots.lap("prop_slots:550")
	for other: int in range(1, room.normals.size()):
		LapSpy_prop_slots.lap("prop_slots:551")
		if at.dot(room.normals[other]) > at.dot(room.normals[side]):
			LapSpy_prop_slots.lap("prop_slots:552")
			side = other
	LapSpy_prop_slots.lap("prop_slots:553")
	return side

static func across_way(room: MapRoomView, at: Vector3, out: Vector3, half: float, depth: Vector2, named: int) -> bool:
	LapSpy_prop_slots.lap("prop_slots:556")
	for side: int in range(mini(room.open_sides.size(), room.normals.size())):
		LapSpy_prop_slots.lap("prop_slots:557")
		if room.open_sides[side] and side != named and crosses(room.normals[side], at, out, half, depth):
			LapSpy_prop_slots.lap("prop_slots:558")
			return true
	LapSpy_prop_slots.lap("prop_slots:559")
	return false

static func crosses(normal: Vector3, at: Vector3, out: Vector3, half: float, depth: Vector2) -> bool:
	LapSpy_prop_slots.lap("prop_slots:562")
	var lane: float = OPENING_HALF - WAY_SLACK
	LapSpy_prop_slots.lap("prop_slots:563")
	var way := PackedVector2Array([Vector2(0.0, -lane), Vector2(Grid.SIZE, -lane), Vector2(Grid.SIZE, lane), Vector2(0.0, lane)])
	LapSpy_prop_slots.lap("prop_slots:564")
	var along := Vector3(out.z, 0.0, -out.x) * half
	LapSpy_prop_slots.lap("prop_slots:565")
	var held := PackedVector2Array()
	LapSpy_prop_slots.lap("prop_slots:566")
	for corner: Vector3 in [at + out * depth.x - along, at + out * depth.x + along, at + out * depth.y + along, at + out * depth.y - along]:
		LapSpy_prop_slots.lap("prop_slots:567")
		held.append(Vector2(corner.dot(normal), corner.dot(Vector3(-normal.z, 0.0, normal.x))))
	LapSpy_prop_slots.lap("prop_slots:568")
	return not Geometry2D.intersect_polygons(held, way).is_empty()

static func sides_judging(room: MapRoomView, seat: Vector3, centre: Vector3) -> Array[int]:
	LapSpy_prop_slots.lap("prop_slots:571")
	var near: float = seat.dot(room.normals[nearest_side(room, seat)]) - SIDE_TIE
	LapSpy_prop_slots.lap("prop_slots:572")
	var sides: Array[int] = []
	LapSpy_prop_slots.lap("prop_slots:573")
	for side: int in range(room.normals.size()):
		LapSpy_prop_slots.lap("prop_slots:574")
		if seat.dot(room.normals[side]) >= near:
			LapSpy_prop_slots.lap("prop_slots:575")
			sides.append(side)
	LapSpy_prop_slots.lap("prop_slots:576")
	var drawn_side: int = nearest_side(room, centre)
	LapSpy_prop_slots.lap("prop_slots:577")
	if drawn_side not in sides:
		LapSpy_prop_slots.lap("prop_slots:578")
		sides.append(drawn_side)
	LapSpy_prop_slots.lap("prop_slots:579")
	return sides

static func into_way(catalogue: MapCatalogue, room: MapRoomView, side: int, box: AABB) -> bool:
	LapSpy_prop_slots.lap("prop_slots:582")
	if side >= room.open_sides.size() or not (room.open_sides[side] \
			or bool(BakedEdges.closure_on(catalogue, room.id, side)["opening"])):
		LapSpy_prop_slots.lap("prop_slots:584")
		return false
	LapSpy_prop_slots.lap("prop_slots:585")
	var tangent := Vector3(-room.normals[side].z, 0.0, room.normals[side].x)
	LapSpy_prop_slots.lap("prop_slots:586")
	var reach: float = absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5
	LapSpy_prop_slots.lap("prop_slots:587")
	var wide: bool = side < room.wide_sides.size() and room.wide_sides[side]
	LapSpy_prop_slots.lap("prop_slots:588")
	return absf(box.get_center().dot(tangent)) - reach < (WIDE_OPENING_HALF if wide else OPENING_HALF) - WAY_SLACK

static func reaches_way(catalogue: MapCatalogue, room: MapRoomView, holder: Node3D) -> bool:
	LapSpy_prop_slots.lap("prop_slots:591")
	if room == null:
		LapSpy_prop_slots.lap("prop_slots:592")
		return false
	LapSpy_prop_slots.lap("prop_slots:593")
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_slots.lap("prop_slots:594")
		var drawn := node as MeshInstance3D
		LapSpy_prop_slots.lap("prop_slots:595")
		if not drawn.has_meta("hung"):
			LapSpy_prop_slots.lap("prop_slots:596")
			continue
		LapSpy_prop_slots.lap("prop_slots:597")
		var box: AABB = NatureMeshes.relative_transform(drawn, room) * drawn.get_aabb()
		LapSpy_prop_slots.lap("prop_slots:598")
		for side: int in sides_judging(room, holder.position, box.get_center()):
			LapSpy_prop_slots.lap("prop_slots:599")
			if into_way(catalogue, room, side, box):
				LapSpy_prop_slots.lap("prop_slots:600")
				return true
	LapSpy_prop_slots.lap("prop_slots:601")
	return false

static func in_turn(by_side: Array[Array], longer: bool) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:604")
	var rounds: int = 4
	LapSpy_prop_slots.lap("prop_slots:605")
	for slots: Array in by_side:
		LapSpy_prop_slots.lap("prop_slots:606")
		rounds = maxi(rounds, slots.size() if longer else 4)
	LapSpy_prop_slots.lap("prop_slots:607")
	var queue: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:608")
	for i: int in range(rounds):
		LapSpy_prop_slots.lap("prop_slots:609")
		for slots: Array in by_side:
			LapSpy_prop_slots.lap("prop_slots:610")
			if i < slots.size():
				LapSpy_prop_slots.lap("prop_slots:611")
				queue.append(slots[i])
	LapSpy_prop_slots.lap("prop_slots:612")
	return queue

static func kept_clear(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView,
		taken: Array[Vector3], holder: Node3D, catalogue: MapCatalogue, records: Array[Dictionary]) -> Node3D:
	LapSpy_prop_slots.lap("prop_slots:616")
	if not reaches_way(catalogue, room, holder):
		LapSpy_prop_slots.lap("prop_slots:617")
		return holder
	LapSpy_prop_slots.lap("prop_slots:618")
	holder.free()
	LapSpy_prop_slots.lap("prop_slots:619")
	return reseat(group, spec, appearance, slot, item, room, taken, records, catalogue)

static func tried(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView) -> Node3D:
	LapSpy_prop_slots.lap("prop_slots:622")
	var holder: Node3D = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
	LapSpy_prop_slots.lap("prop_slots:623")
	if (MapProps.mounted(holder) and not MapProps.walled_slot(room, slot)) or MapProps.floor_piece_in_air(room, holder, slot, float(spec.get("footprint", 0.5))):
		LapSpy_prop_slots.lap("prop_slots:624")
		holder.free()
		LapSpy_prop_slots.lap("prop_slots:625")
		return null
	LapSpy_prop_slots.lap("prop_slots:626")
	holder.scale = Vector3.ONE * MapProps.under_eaves(room, holder, float(item.get("scale", 1.0)))
	LapSpy_prop_slots.lap("prop_slots:627")
	return holder

static func reseat(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView,
		taken: Array[Vector3], records: Array[Dictionary], catalogue: MapCatalogue) -> Node3D:
	LapSpy_prop_slots.lap("prop_slots:631")
	var side: int = int(slot.get("side", -1))
	LapSpy_prop_slots.lap("prop_slots:632")
	if side < 0:
		LapSpy_prop_slots.lap("prop_slots:633")
		side = nearest_side(room, slot["position"])
	LapSpy_prop_slots.lap("prop_slots:634")
	var normal: Vector3 = room.normals[side]
	LapSpy_prop_slots.lap("prop_slots:635")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_slots.lap("prop_slots:636")
	var from: Vector3 = slot["position"]
	LapSpy_prop_slots.lap("prop_slots:637")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_slots.lap("prop_slots:638")
	for offset: float in seats_beside(from.dot(tangent)):
		LapSpy_prop_slots.lap("prop_slots:639")
		var seat: Dictionary = wall_slot(room, normal, offset, Grid.SIZE / 2 - from.dot(normal), {"side": side, "lane_ok": true})
		LapSpy_prop_slots.lap("prop_slots:640")
		if seat.is_empty() or way_through(room, side) or not clear_of_opening(room, [], seat, radius) or in_stairwell(room, seat["position"], radius) \
				or not MapProps.unoccupied_by(footprints(spec, seat), taken) or not apart(records, item, seat["position"]):
			LapSpy_prop_slots.lap("prop_slots:642")
			continue
		LapSpy_prop_slots.lap("prop_slots:643")
		var holder: Node3D = tried(group, spec, appearance, seat, item, room)
		LapSpy_prop_slots.lap("prop_slots:644")
		if holder == null:
			LapSpy_prop_slots.lap("prop_slots:645")
			continue
		LapSpy_prop_slots.lap("prop_slots:646")
		if not reaches_way(catalogue, room, holder):
			LapSpy_prop_slots.lap("prop_slots:647")
			slot.merge(seat, true)
			LapSpy_prop_slots.lap("prop_slots:648")
			return holder
		LapSpy_prop_slots.lap("prop_slots:649")
		holder.free()
	LapSpy_prop_slots.lap("prop_slots:650")
	return null

static func apart(records: Array[Dictionary], item: Dictionary, at: Vector3) -> bool:
	LapSpy_prop_slots.lap("prop_slots:653")
	return records.all(func(record: Dictionary) -> bool:
		return record["item"] != item["id"] or (record["position"] as Vector3).distance_to(at) >= SEAT_APART)

static func seats_beside(offset: float) -> Array[float]:
	LapSpy_prop_slots.lap("prop_slots:657")
	var found: Array[float] = []
	LapSpy_prop_slots.lap("prop_slots:658")
	var own: float = -1.0 if offset < 0.0 else 1.0
	LapSpy_prop_slots.lap("prop_slots:659")
	for way: float in [own, -own]:
		LapSpy_prop_slots.lap("prop_slots:660")
		var from: float = absf(offset) - (SEAT_STEP if way == own else 0.0)
		LapSpy_prop_slots.lap("prop_slots:661")
		while from >= 0.0:
			LapSpy_prop_slots.lap("prop_slots:662")
			found.append(way * from)
			LapSpy_prop_slots.lap("prop_slots:663")
			from -= SEAT_STEP
	LapSpy_prop_slots.lap("prop_slots:664")
	return found

static func add_mount(parent: Node3D, mount: String, top: Vector3) -> void:
	LapSpy_prop_slots.lap("prop_slots:667")
	if not mount in ["plate", "arm"]:
		LapSpy_prop_slots.lap("prop_slots:668")
		return
	LapSpy_prop_slots.lap("prop_slots:669")
	var iron: StandardMaterial3D = MaterialLibrary.standard(MOUNT_IRON, 0.85)
	LapSpy_prop_slots.lap("prop_slots:670")
	var shapes: ShapeLibrary = MaterialLibrary.shapes()
	LapSpy_prop_slots.lap("prop_slots:671")
	var plate := MeshInstance3D.new()
	LapSpy_prop_slots.lap("prop_slots:672")
	plate.name = "Mount%d" % parent.get_child_count()
	LapSpy_prop_slots.lap("prop_slots:673")
	plate.mesh = shapes.box(Vector3(0.14, 0.2, 0.12))
	LapSpy_prop_slots.lap("prop_slots:674")
	plate.material_override = iron
	LapSpy_prop_slots.lap("prop_slots:675")
	plate.position = Vector3(top.x, top.y + (0.0 if mount == "plate" else 0.04), 0.02)
	LapSpy_prop_slots.lap("prop_slots:676")
	parent.add_child(plate)
	LapSpy_prop_slots.lap("prop_slots:677")
	if mount == "arm":
		LapSpy_prop_slots.lap("prop_slots:678")
		var reach: float = maxf(top.z, 0.1) + 0.06
		LapSpy_prop_slots.lap("prop_slots:679")
		var arm := MeshInstance3D.new()
		LapSpy_prop_slots.lap("prop_slots:680")
		arm.name = "MountArm%d" % parent.get_child_count()
		LapSpy_prop_slots.lap("prop_slots:681")
		arm.mesh = shapes.box(Vector3(0.05, 0.05, reach))
		LapSpy_prop_slots.lap("prop_slots:682")
		arm.material_override = iron
		LapSpy_prop_slots.lap("prop_slots:683")
		arm.position = Vector3(top.x, top.y + 0.04, reach * 0.5 - 0.02)
		LapSpy_prop_slots.lap("prop_slots:684")
		parent.add_child(arm)

static func add_bare_holder(parent: Node3D, top: Vector3, off_wall: float) -> void:
	LapSpy_prop_slots.lap("prop_slots:687")
	var before: int = parent.get_child_count()
	LapSpy_prop_slots.lap("prop_slots:688")
	add_mount(parent, "arm", top)
	LapSpy_prop_slots.lap("prop_slots:689")
	for i: int in range(before, parent.get_child_count()):
		LapSpy_prop_slots.lap("prop_slots:690")
		(parent.get_child(i) as Node3D).position.z -= off_wall
	LapSpy_prop_slots.lap("prop_slots:691")
	parent.get_child(parent.get_child_count() - 1).set_meta("hung", 0.0)

const TOWARDS: Array[String] = ["north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest"]

static func toward_direction(toward: String) -> Vector3:
	LapSpy_prop_slots.lap("prop_slots:696")
	if toward.is_empty():
		LapSpy_prop_slots.lap("prop_slots:697")
		return Vector3.ZERO
	LapSpy_prop_slots.lap("prop_slots:698")
	var direction := Vector3((1.0 if toward.contains("east") else 0.0) - (1.0 if toward.contains("west") else 0.0), 0.0,
		(1.0 if toward.contains("south") else 0.0) - (1.0 if toward.contains("north") else 0.0))
	LapSpy_prop_slots.lap("prop_slots:700")
	if not toward in TOWARDS:
		LapSpy_prop_slots.lap("prop_slots:701")
		return Vector3.ZERO
	LapSpy_prop_slots.lap("prop_slots:702")
	return direction.normalized()

static func toward_slots(room: MapRoomView, sides: Array[Dictionary], toward: String, place: String, radius: float,
		rng: RandomNumberGenerator, backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:706")
	var result: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:707")
	var direction: Vector3 = toward_direction(toward)
	LapSpy_prop_slots.lap("prop_slots:708")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_slots.lap("prop_slots:709")
	var corner: bool = absf(direction.x) > 0.01 and absf(direction.z) > 0.01
	LapSpy_prop_slots.lap("prop_slots:710")
	var reach: float = quadrant_reach(radius) if place == "quadrant" else corner_reach(radius)
	LapSpy_prop_slots.lap("prop_slots:711")
	if place in ["quadrant", "corner"] or (corner and place != "wall"):
		LapSpy_prop_slots.lap("prop_slots:712")
		var points: Array[Vector3] = []
		LapSpy_prop_slots.lap("prop_slots:713")
		if corner:
			LapSpy_prop_slots.lap("prop_slots:714")
			points.append(Vector3(signf(direction.x), 0.0, signf(direction.z)) * reach)
		else:
			LapSpy_prop_slots.lap("prop_slots:716")
			var tangent := Vector3(-direction.z, 0.0, direction.x)
			LapSpy_prop_slots.lap("prop_slots:717")
			points.append(direction * reach + tangent * reach)
			LapSpy_prop_slots.lap("prop_slots:718")
			points.append(direction * reach - tangent * reach)
			LapSpy_prop_slots.lap("prop_slots:719")
			shuffle(points, rng)
		LapSpy_prop_slots.lap("prop_slots:720")
		for point: Vector3 in points:
			LapSpy_prop_slots.lap("prop_slots:721")
			result.append({"position": point, "yaw": facing(-point), "side": -1})
		LapSpy_prop_slots.lap("prop_slots:722")
		return result
	LapSpy_prop_slots.lap("prop_slots:723")
	var walls: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:724")
	if corner:
		LapSpy_prop_slots.lap("prop_slots:725")
		walls.append(Vector3(signf(direction.x), 0.0, 0.0))
		LapSpy_prop_slots.lap("prop_slots:726")
		walls.append(Vector3(0.0, 0.0, signf(direction.z)))
		LapSpy_prop_slots.lap("prop_slots:727")
		shuffle(walls, rng)
	else:
		LapSpy_prop_slots.lap("prop_slots:729")
		walls.append(direction)
	LapSpy_prop_slots.lap("prop_slots:730")
	for normal: Vector3 in walls:
		LapSpy_prop_slots.lap("prop_slots:731")
		var index: int = BakedRooms.SIDES.find(side_named(normal))
		LapSpy_prop_slots.lap("prop_slots:732")
		var boundary: Dictionary = sides[index] if index >= 0 and index < sides.size() else {"kind": "none", "opening": false}
		LapSpy_prop_slots.lap("prop_slots:733")
		var rough: bool = boundary["kind"] != "stone" or (index < room.cave_sides.size() and not room.cave_sides[index].is_empty()) \
			or room.cave
		LapSpy_prop_slots.lap("prop_slots:735")
		var inset: float = ROUGH_INSET if rough or place != "wall" else maxf(WALL_INSET, backs[index])
		LapSpy_prop_slots.lap("prop_slots:736")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_prop_slots.lap("prop_slots:737")
		var offsets: Array[float] = []
		LapSpy_prop_slots.lap("prop_slots:738")
		if corner:
			LapSpy_prop_slots.lap("prop_slots:739")
			var towards: float = signf((direction - normal * direction.dot(normal)).dot(tangent))
			LapSpy_prop_slots.lap("prop_slots:740")
			offsets.assign([WALL_SLOTS[3] * towards, WALL_SLOTS[2] * towards])
		else:
			LapSpy_prop_slots.lap("prop_slots:742")
			offsets.assign(WALL_SLOTS.duplicate())
			LapSpy_prop_slots.lap("prop_slots:743")
			shuffle(offsets, rng)
			LapSpy_prop_slots.lap("prop_slots:744")
			if not bool(boundary["opening"]):
				LapSpy_prop_slots.lap("prop_slots:745")
				offsets.push_front(0.0)
		LapSpy_prop_slots.lap("prop_slots:746")
		if place == "wall" and bool(boundary["opening"]):
			LapSpy_prop_slots.lap("prop_slots:747")
			var edge_offset: float = corner_reach(radius)
			LapSpy_prop_slots.lap("prop_slots:748")
			if edge_offset > WALL_SLOTS[3]:
				LapSpy_prop_slots.lap("prop_slots:749")
				offsets.append(edge_offset)
				LapSpy_prop_slots.lap("prop_slots:750")
				offsets.append(-edge_offset)
		LapSpy_prop_slots.lap("prop_slots:751")
		for offset: float in offsets:
			LapSpy_prop_slots.lap("prop_slots:752")
			var lane_ok: bool = offset == 0.0 and not bool(boundary["opening"])
			LapSpy_prop_slots.lap("prop_slots:753")
			if place == "wall":
				LapSpy_prop_slots.lap("prop_slots:754")
				var walled: Dictionary = wall_slot(room, normal, offset, inset, {"side": index, "lane_ok": lane_ok})
				LapSpy_prop_slots.lap("prop_slots:755")
				if not walled.is_empty():
					LapSpy_prop_slots.lap("prop_slots:756")
					result.append(walled)
				LapSpy_prop_slots.lap("prop_slots:757")
				continue
			LapSpy_prop_slots.lap("prop_slots:758")
			var point: Vector3 = normal * (half - inset) + tangent * offset
			LapSpy_prop_slots.lap("prop_slots:759")
			result.append({"position": point, "yaw": facing(-point), "side": -1, "lane_ok": lane_ok})
	LapSpy_prop_slots.lap("prop_slots:760")
	return result

static func side_named(normal: Vector3) -> String:
	LapSpy_prop_slots.lap("prop_slots:763")
	if normal.z < -0.5: return "north"
	LapSpy_prop_slots.lap("prop_slots:764")
	if normal.z > 0.5: return "south"
	LapSpy_prop_slots.lap("prop_slots:765")
	if normal.x > 0.5: return "east"
	LapSpy_prop_slots.lap("prop_slots:766")
	if normal.x < -0.5: return "west"
	LapSpy_prop_slots.lap("prop_slots:767")
	return ""

static func nearest_first(candidates: Array[Dictionary], direction: Vector3) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:770")
	var ranked: Array = []
	LapSpy_prop_slots.lap("prop_slots:771")
	for index: int in range(candidates.size()):
		LapSpy_prop_slots.lap("prop_slots:772")
		var point: Vector3 = candidates[index]["position"]
		LapSpy_prop_slots.lap("prop_slots:773")
		var flat := Vector3(point.x, 0.0, point.z)
		LapSpy_prop_slots.lap("prop_slots:774")
		ranked.append([-(flat.normalized().dot(direction) if flat.length() > 0.01 else 0.0), index])
	LapSpy_prop_slots.lap("prop_slots:775")
	ranked.sort()
	LapSpy_prop_slots.lap("prop_slots:776")
	var result: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:777")
	for entry: Array in ranked:
		LapSpy_prop_slots.lap("prop_slots:778")
		result.append(candidates[int(entry[1])])
	LapSpy_prop_slots.lap("prop_slots:779")
	return result

static func span_slot(room: MapRoomView, side: int = -1) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:782")
	var along_x: bool
	LapSpy_prop_slots.lap("prop_slots:783")
	if side >= 0:
		LapSpy_prop_slots.lap("prop_slots:784")
		along_x = side % 2 == 0
	else:
		LapSpy_prop_slots.lap("prop_slots:786")
		var west_east: int = int(room.open_sides[0]) + int(room.open_sides[2])
		LapSpy_prop_slots.lap("prop_slots:787")
		var north_south: int = int(room.open_sides[1]) + int(room.open_sides[3])
		LapSpy_prop_slots.lap("prop_slots:788")
		along_x = west_east >= north_south
	LapSpy_prop_slots.lap("prop_slots:789")
	var yaw: float = 0.0 if along_x else PI / 2
	LapSpy_prop_slots.lap("prop_slots:790")
	var corner: Dictionary = turn_slot(room) if side < 0 else {}
	LapSpy_prop_slots.lap("prop_slots:791")
	if not corner.is_empty():
		LapSpy_prop_slots.lap("prop_slots:792")
		return corner
	LapSpy_prop_slots.lap("prop_slots:793")
	var openings: Array[Vector3] = deck_openings(room, yaw)
	LapSpy_prop_slots.lap("prop_slots:794")
	openings.append_array(DeckArms.rows(room, yaw))
	LapSpy_prop_slots.lap("prop_slots:795")
	return {"position": Vector3.ZERO, "yaw": yaw, "side": side, "lane_ok": true, "openings": openings}

static func on_deck(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float) -> bool:
	LapSpy_prop_slots.lap("prop_slots:798")
	var at: Vector3 = Basis(Vector3.UP, -float(deck["yaw"])) * (candidate["position"] as Vector3)
	LapSpy_prop_slots.lap("prop_slots:799")
	var point := Vector2(at.x, at.z)
	LapSpy_prop_slots.lap("prop_slots:800")
	for arm: Rect2 in DeckSpans.deck_rects(int(deck.get("turn", 0)), TypedRead.arr(deck, "openings"), WayShape.deck_width()):
		LapSpy_prop_slots.lap("prop_slots:801")
		var inner: Rect2 = arm.grow(-radius)
		LapSpy_prop_slots.lap("prop_slots:802")
		if inner.size.x > 0.0 and inner.size.y > 0.0 and inner.has_point(point):
			LapSpy_prop_slots.lap("prop_slots:803")
			return true
	LapSpy_prop_slots.lap("prop_slots:804")
	return false

static func over_air(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float, place: String) -> bool:
	LapSpy_prop_slots.lap("prop_slots:807")
	return not on_deck(room, deck, candidate, radius) and not (place == "wall" and MapProps.walled_slot(room, candidate))

static func turn_slot(room: MapRoomView) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:810")
	var open: Array[int] = []
	LapSpy_prop_slots.lap("prop_slots:811")
	for at: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:812")
		if room.open_sides[at]:
			LapSpy_prop_slots.lap("prop_slots:813")
			open.append(at)
	LapSpy_prop_slots.lap("prop_slots:814")
	if open.size() != 2 or absi(open[0] - open[1]) == 2:
		LapSpy_prop_slots.lap("prop_slots:815")
		return {}
	LapSpy_prop_slots.lap("prop_slots:816")
	for quarter: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:817")
		var yaw: float = PI / 2 * quarter
		LapSpy_prop_slots.lap("prop_slots:818")
		var basis := Basis(Vector3.UP, yaw)
		LapSpy_prop_slots.lap("prop_slots:819")
		for pair: Array in [[open[0], open[1]], [open[1], open[0]]]:
			LapSpy_prop_slots.lap("prop_slots:820")
			if not (basis * Vector3(-1, 0, 0)).is_equal_approx(room.normals[pair[0]]):
				LapSpy_prop_slots.lap("prop_slots:821")
				continue
			LapSpy_prop_slots.lap("prop_slots:822")
			for turn: int in [1, -1]:
				LapSpy_prop_slots.lap("prop_slots:823")
				if (basis * Vector3(0, 0, turn)).is_equal_approx(room.normals[pair[1]]):
					LapSpy_prop_slots.lap("prop_slots:824")
					return {"position": Vector3.ZERO, "yaw": yaw, "side": -1, "lane_ok": true, "openings": [], "turn": turn}
	LapSpy_prop_slots.lap("prop_slots:825")
	return {}

static func deck_openings(room: MapRoomView, yaw: float) -> Array[Vector3]:
	LapSpy_prop_slots.lap("prop_slots:828")
	var result: Array[Vector3] = []
	LapSpy_prop_slots.lap("prop_slots:829")
	var anchor: Dictionary = room.anchors.get("exit:down", {})
	LapSpy_prop_slots.lap("prop_slots:830")
	if anchor.is_empty() or not bool(anchor.get("beside_deck", false)):
		LapSpy_prop_slots.lap("prop_slots:831")
		return result
	LapSpy_prop_slots.lap("prop_slots:832")
	var size: Vector2 = WayShape.size_of(anchor)
	LapSpy_prop_slots.lap("prop_slots:833")
	var back: float = size.y / 2.0
	LapSpy_prop_slots.lap("prop_slots:834")
	var landing := Rect2(-size.x / 2.0, back - 0.7, size.x, 0.7)
	LapSpy_prop_slots.lap("prop_slots:835")
	var basis: Basis = WayShape.turned("down", anchor)
	LapSpy_prop_slots.lap("prop_slots:836")
	var pivot: Vector3 = WayShape.point(anchor)
	LapSpy_prop_slots.lap("prop_slots:837")
	var unturn := Basis(Vector3.UP, -yaw)
	LapSpy_prop_slots.lap("prop_slots:838")
	var low := Vector2(INF, INF)
	LapSpy_prop_slots.lap("prop_slots:839")
	var high := Vector2(-INF, -INF)
	LapSpy_prop_slots.lap("prop_slots:840")
	for corner: Vector2 in [landing.position, Vector2(landing.end.x, landing.position.y), landing.end, Vector2(landing.position.x, landing.end.y)]:
		LapSpy_prop_slots.lap("prop_slots:841")
		var at: Vector3 = unturn * (pivot + basis * Vector3(corner.x, 0.0, corner.y))
		LapSpy_prop_slots.lap("prop_slots:842")
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		LapSpy_prop_slots.lap("prop_slots:843")
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	LapSpy_prop_slots.lap("prop_slots:844")
	var edge: float = signf(low.y + high.y)
	LapSpy_prop_slots.lap("prop_slots:845")
	if edge == 0.0:
		LapSpy_prop_slots.lap("prop_slots:846")
		return result
	LapSpy_prop_slots.lap("prop_slots:847")
	result.append(Vector3(low.x - DECK_OPENING_MARGIN, high.x + DECK_OPENING_MARGIN, edge))
	LapSpy_prop_slots.lap("prop_slots:848")
	return result

const DECK_OPENING_MARGIN: float = 0.2

static func portal_slot(room: MapRoomView, side: int) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:853")
	var normal: Vector3 = room.normals[side]
	LapSpy_prop_slots.lap("prop_slots:854")
	return {"position": normal * (Grid.SIZE / 2), "yaw": facing(-normal), "side": side, "lane_ok": true, "portal": true}

static func wall_slots(room: MapRoomView, sides: Array[Dictionary], rng: RandomNumberGenerator,
		closed_only: bool = false, backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:858")
	var rough: int = 0
	LapSpy_prop_slots.lap("prop_slots:859")
	for side: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:860")
		if room.cave or (side < room.cave_sides.size() and not room.cave_sides[side].is_empty()):
			LapSpy_prop_slots.lap("prop_slots:861")
			rough |= 1 << side
	LapSpy_prop_slots.lap("prop_slots:862")
	if CaveRoomField.of(room) == null:
		LapSpy_prop_slots.lap("prop_slots:863")
		return wall_order(room.normals, rough, sides, rng, closed_only, Callable(), backs)
	LapSpy_prop_slots.lap("prop_slots:864")
	var surface := func(normal: Vector3, offset: float, inset: float, more: Dictionary) -> Dictionary:
		LapSpy_prop_slots.lap("prop_slots:865")
		return wall_slot(room, normal, offset, inset, more)
	LapSpy_prop_slots.lap("prop_slots:866")
	return wall_order(room.normals, rough, sides, rng, closed_only, surface)

static func wall_slot(room: MapRoomView, normal: Vector3, offset: float, inset: float, more: Dictionary = {},
		keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:870")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_slots.lap("prop_slots:871")
	var slot: Dictionary = flat_wall(normal, offset, inset, more)
	LapSpy_prop_slots.lap("prop_slots:872")
	return CaveRoomField.on_wall(room, tangent * offset, normal, slot, keep)

static func gap_slots(radius: float) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:875")
	var result: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:876")
	var half: float = Grid.SIZE / 2 - radius - 0.2
	LapSpy_prop_slots.lap("prop_slots:877")
	var steps: int = int(half * 2.0 / GAP_STEP)
	LapSpy_prop_slots.lap("prop_slots:878")
	for i: int in range(steps + 1):
		LapSpy_prop_slots.lap("prop_slots:879")
		for j: int in range(steps + 1):
			LapSpy_prop_slots.lap("prop_slots:880")
			var point := Vector3(-half + i * GAP_STEP, 0.0, -half + j * GAP_STEP)
			LapSpy_prop_slots.lap("prop_slots:881")
			result.append({"position": point, "yaw": facing(-point), "side": -1})
	LapSpy_prop_slots.lap("prop_slots:882")
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector3 = a["position"]
		var pb: Vector3 = b["position"]
		return absf(pa.x) + absf(pa.z) > absf(pb.x) + absf(pb.z))
	LapSpy_prop_slots.lap("prop_slots:886")
	return result

const BANK: float = 3.0
const MOORED_OUT: float = 3.1

static func water_slot(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:893")
	var layout: MapLayout = catalogue.layout
	LapSpy_prop_slots.lap("prop_slots:894")
	var length: float = float(spec.get("length", 0.0))
	LapSpy_prop_slots.lap("prop_slots:895")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_slots.lap("prop_slots:896")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_slots.lap("prop_slots:897")
	var kinds: Vector4 = BakedRooms.vector(catalogue, room.id, "water_kinds")
	LapSpy_prop_slots.lap("prop_slots:898")
	var terrain: String = BakedRooms.water_terrain(catalogue, room.id)
	LapSpy_prop_slots.lap("prop_slots:899")
	if Vocab.has_terrain("water", terrain) and room.deck_front.is_empty():
		LapSpy_prop_slots.lap("prop_slots:900")
		var level: float = water_of(layout, room.id) - layout.ground.room_floor(room.id)
		LapSpy_prop_slots.lap("prop_slots:901")
		var banked: bool = terrain != "SHALLOW"
		LapSpy_prop_slots.lap("prop_slots:902")
		var candidates: Array[Dictionary] = []
		LapSpy_prop_slots.lap("prop_slots:903")
		for draw: int in range(4):
			LapSpy_prop_slots.lap("prop_slots:904")
			candidates.append_array(long_slots(rng, length, radius))
		LapSpy_prop_slots.lap("prop_slots:905")
		for candidate: Dictionary in candidates:
			LapSpy_prop_slots.lap("prop_slots:906")
			if not usable(room, candidate, spec, taken) or (banked and ashore(room, catalogue, spec, candidate, kinds)):
				LapSpy_prop_slots.lap("prop_slots:907")
				continue
			LapSpy_prop_slots.lap("prop_slots:908")
			var at: Vector3 = candidate["position"]
			LapSpy_prop_slots.lap("prop_slots:909")
			candidate["position"] = Vector3(at.x, level + DrawnGround.in_room(room, at), at.z)
			LapSpy_prop_slots.lap("prop_slots:910")
			candidate["afloat"] = room.id
			LapSpy_prop_slots.lap("prop_slots:911")
			return candidate
	LapSpy_prop_slots.lap("prop_slots:912")
	var found: Array[Dictionary] = moorings(catalogue, room.id)
	LapSpy_prop_slots.lap("prop_slots:913")
	if found.is_empty() and quay(catalogue, room.id):
		LapSpy_prop_slots.lap("prop_slots:914")
		found = moorings_next_door(catalogue, room.id)
	LapSpy_prop_slots.lap("prop_slots:915")
	if found.is_empty():
		LapSpy_prop_slots.lap("prop_slots:916")
		return {}
	LapSpy_prop_slots.lap("prop_slots:917")
	var best: int = int(found[0]["rank"])
	LapSpy_prop_slots.lap("prop_slots:918")
	var choice: Array[Dictionary] = found.filter(func(entry: Dictionary) -> bool: return int(entry["rank"]) == best)
	LapSpy_prop_slots.lap("prop_slots:919")
	shuffle(choice, rng)
	LapSpy_prop_slots.lap("prop_slots:920")
	var side: int = int(choice[0]["side"])
	LapSpy_prop_slots.lap("prop_slots:921")
	var offset: Vector3i = Grid.OFFSETS[side]
	LapSpy_prop_slots.lap("prop_slots:922")
	var out := Vector3(offset.x, 0.0, -offset.y)
	LapSpy_prop_slots.lap("prop_slots:923")
	var along := Vector3(-out.z, 0.0, out.x)
	LapSpy_prop_slots.lap("prop_slots:924")
	var near: float = ActiveArea.WAY_HALF + length * 0.5 + 0.2
	LapSpy_prop_slots.lap("prop_slots:925")
	var reach: float = rng.randf_range(near, maxf(near, half - length * 0.5 - 0.2))
	LapSpy_prop_slots.lap("prop_slots:926")
	var point: Vector3 = out * (half + MOORED_OUT) + along * reach * (1.0 if rng.randf() < 0.5 else -1.0)
	LapSpy_prop_slots.lap("prop_slots:927")
	var yaw: float = facing(along) + (PI if rng.randf() < 0.5 else 0.0)
	LapSpy_prop_slots.lap("prop_slots:928")
	point += choice[0].get("shift", Vector3.ZERO) as Vector3
	LapSpy_prop_slots.lap("prop_slots:929")
	return {"position": Vector3(point.x, float(choice[0]["level"]), point.z), "yaw": yaw, "side": -1,
		"afloat": str(choice[0]["across"])}

const FLOAT_LEVEL_MOST: float = 0.02
const FLOAT_RIM: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.707, 0.707),
	Vector2(0.707, -0.707), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]

static func floating_slot(grid: FloatingGrid, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator, toward: String, pinned: Array) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:938")
	if not pinned.is_empty():
		LapSpy_prop_slots.lap("prop_slots:939")
		return float_on_water(grid, spec, pinned_slot(pinned))
	LapSpy_prop_slots.lap("prop_slots:940")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_slots.lap("prop_slots:941")
	grid.sample(spec, FrameBudget.AT_ONCE)
	LapSpy_prop_slots.lap("prop_slots:942")
	if grid.wet.is_empty():
		LapSpy_prop_slots.lap("prop_slots:943")
		return {}
	LapSpy_prop_slots.lap("prop_slots:944")
	var wet: Array[Dictionary] = grid.wet.duplicate()
	LapSpy_prop_slots.lap("prop_slots:945")
	shuffle(wet, rng)
	LapSpy_prop_slots.lap("prop_slots:946")
	var candidates: Array[Dictionary] = floor_order(str(spec.get("place", "edge")), spec, radius, sides, grid.room.anchors, rng)
	LapSpy_prop_slots.lap("prop_slots:947")
	candidates.append_array(wet)
	LapSpy_prop_slots.lap("prop_slots:948")
	if not toward_direction(toward).is_zero_approx():
		LapSpy_prop_slots.lap("prop_slots:949")
		candidates = nearest_first(candidates, toward_direction(toward))
	LapSpy_prop_slots.lap("prop_slots:950")
	for candidate: Dictionary in candidates:
		LapSpy_prop_slots.lap("prop_slots:951")
		var slot := candidate if candidate.has("floating") else float_on_water(grid, spec, candidate)
		LapSpy_prop_slots.lap("prop_slots:952")
		if not slot.is_empty() and usable(grid.room, slot, spec, taken):
			LapSpy_prop_slots.lap("prop_slots:953")
			return slot.duplicate()
	LapSpy_prop_slots.lap("prop_slots:954")
	return {}

static func float_on_water(grid: FloatingGrid, spec: Dictionary, candidate: Dictionary) -> Dictionary:
	LapSpy_prop_slots.lap("prop_slots:957")
	var circles := footprints(spec, candidate)
	LapSpy_prop_slots.lap("prop_slots:958")
	if circles.is_empty():
		LapSpy_prop_slots.lap("prop_slots:959")
		return {}
	LapSpy_prop_slots.lap("prop_slots:960")
	var at: Vector3 = candidate["position"]
	LapSpy_prop_slots.lap("prop_slots:961")
	var level: float = grid.level
	LapSpy_prop_slots.lap("prop_slots:962")
	if grid.world != null:
		LapSpy_prop_slots.lap("prop_slots:963")
		var centre := grid.placed * Vector3(at.x, 0.0, at.z)
		LapSpy_prop_slots.lap("prop_slots:964")
		level = grid.world.water_over(centre.x, centre.z)
		LapSpy_prop_slots.lap("prop_slots:965")
		if is_nan(level):
			LapSpy_prop_slots.lap("prop_slots:966")
			return {}
		LapSpy_prop_slots.lap("prop_slots:967")
		for circle: Vector3 in circles:
			LapSpy_prop_slots.lap("prop_slots:968")
			for rim: Vector2 in FLOAT_RIM:
				LapSpy_prop_slots.lap("prop_slots:969")
				var point := Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)
				LapSpy_prop_slots.lap("prop_slots:970")
				if point.x == at.x and point.z == at.z:
					LapSpy_prop_slots.lap("prop_slots:971")
					continue
				LapSpy_prop_slots.lap("prop_slots:972")
				var world := grid.placed * point
				LapSpy_prop_slots.lap("prop_slots:973")
				var over := grid.world.water_over(world.x, world.z)
				LapSpy_prop_slots.lap("prop_slots:974")
				if is_nan(over) or absf(over - level) > FLOAT_LEVEL_MOST:
					LapSpy_prop_slots.lap("prop_slots:975")
					return {}
		LapSpy_prop_slots.lap("prop_slots:976")
		level -= grid.placed.origin.y
	elif grid.lands != null:
		LapSpy_prop_slots.lap("prop_slots:978")
		for circle: Vector3 in circles:
			LapSpy_prop_slots.lap("prop_slots:979")
			for rim: Vector2 in FLOAT_RIM:
				LapSpy_prop_slots.lap("prop_slots:980")
				var point := Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)
				LapSpy_prop_slots.lap("prop_slots:981")
				if not grid.wet_at(point):
					LapSpy_prop_slots.lap("prop_slots:982")
					return {}
	else:
		LapSpy_prop_slots.lap("prop_slots:984")
		level = painted_water_level(grid.room, grid.catalogue, spec, candidate)
	LapSpy_prop_slots.lap("prop_slots:985")
	if is_nan(level):
		LapSpy_prop_slots.lap("prop_slots:986")
		return {}
	LapSpy_prop_slots.lap("prop_slots:987")
	candidate["position"] = Vector3(at.x, level, at.z)
	LapSpy_prop_slots.lap("prop_slots:988")
	candidate["floating"] = true
	LapSpy_prop_slots.lap("prop_slots:989")
	return candidate

static func painted_water_level(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, candidate: Dictionary) -> float:
	LapSpy_prop_slots.lap("prop_slots:992")
	var terrain: String = catalogue.field(room.id, "terrain", "")
	LapSpy_prop_slots.lap("prop_slots:993")
	var pooled: bool = room.has_meta("pool") or Vector4(GroundField.inputs_of(room).get("pool", Vector4.ZERO)) != Vector4.ZERO
	LapSpy_prop_slots.lap("prop_slots:994")
	if not room.deck_front.is_empty() or not (pooled or Vocab.has_terrain("water", terrain)):
		LapSpy_prop_slots.lap("prop_slots:995")
		return NAN
	LapSpy_prop_slots.lap("prop_slots:996")
	if (pooled or terrain != "SHALLOW") and ashore(room, catalogue, spec, candidate, BakedRooms.vector(catalogue, room.id, "water_kinds")):
		LapSpy_prop_slots.lap("prop_slots:997")
		return NAN
	LapSpy_prop_slots.lap("prop_slots:998")
	return DrawnGround.in_room(room, candidate["position"])

static func moorings(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:1001")
	var layout: MapLayout = catalogue.layout
	LapSpy_prop_slots.lap("prop_slots:1002")
	var own_cell: Vector3i = layout.cell_of(id)
	LapSpy_prop_slots.lap("prop_slots:1003")
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	LapSpy_prop_slots.lap("prop_slots:1004")
	var result: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:1005")
	for side: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:1006")
		var across: String = ""
		LapSpy_prop_slots.lap("prop_slots:1007")
		var rank: int = 2
		LapSpy_prop_slots.lap("prop_slots:1008")
		for other: Variant in layout.beside(id, side):
			LapSpy_prop_slots.lap("prop_slots:1009")
			var terrain: String = BakedRooms.water_terrain(catalogue, str(other))
			LapSpy_prop_slots.lap("prop_slots:1010")
			if Vocab.has_terrain("water", terrain) and (across.is_empty() or terrain != "SHALLOW"):
				LapSpy_prop_slots.lap("prop_slots:1011")
				across = str(other)
				LapSpy_prop_slots.lap("prop_slots:1012")
				rank = 1 if terrain == "SHALLOW" else 0
		LapSpy_prop_slots.lap("prop_slots:1013")
		if not across.is_empty():
			LapSpy_prop_slots.lap("prop_slots:1014")
			var level: float = RectIndex.units(layout.cell_of(across)).y + water_of(layout, across) - own
			LapSpy_prop_slots.lap("prop_slots:1015")
			result.append({"side": side, "rank": rank, "level": level, "across": across})
			LapSpy_prop_slots.lap("prop_slots:1016")
			continue
		LapSpy_prop_slots.lap("prop_slots:1017")
		var cell: Vector3i = own_cell + Grid.OFFSETS[side]
		LapSpy_prop_slots.lap("prop_slots:1018")
		var sea: float = SeaRead.of_room(layout, id)
		LapSpy_prop_slots.lap("prop_slots:1019")
		if not is_nan(sea) and layout.beside(id, side).is_empty() and Grid.SIDES[side] in quay_water_sides(catalogue, id):
			LapSpy_prop_slots.lap("prop_slots:1020")
			result.append({"side": side, "rank": 2, "level": sea - SpaceRead.floor_in_frame(layout, id, layout.frame_of(id)), "across": ""})
			LapSpy_prop_slots.lap("prop_slots:1021")
			continue
		LapSpy_prop_slots.lap("prop_slots:1022")
		if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not layout.beside(id, side).is_empty() \
				or not layout.cell_free(MapLayout.WORLD, cell) or not LandClasses.is_boat_water(LandRead.land_kind(layout, cell)):
			LapSpy_prop_slots.lap("prop_slots:1024")
			continue
		LapSpy_prop_slots.lap("prop_slots:1025")
		result.append({"side": side, "rank": 2, "level": layout.ground.at_cell(cell) - own, "across": ""})
	LapSpy_prop_slots.lap("prop_slots:1026")
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	LapSpy_prop_slots.lap("prop_slots:1027")
	return result

static func moorings_next_door(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	LapSpy_prop_slots.lap("prop_slots:1030")
	var layout: MapLayout = catalogue.layout
	LapSpy_prop_slots.lap("prop_slots:1031")
	var own_cell: Vector3i = layout.cell_of(id)
	LapSpy_prop_slots.lap("prop_slots:1032")
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	LapSpy_prop_slots.lap("prop_slots:1033")
	var result: Array[Dictionary] = []
	LapSpy_prop_slots.lap("prop_slots:1034")
	for side: int in range(4):
		LapSpy_prop_slots.lap("prop_slots:1035")
		for other: String in layout.beside(id, side):
			LapSpy_prop_slots.lap("prop_slots:1036")
			if not quay(catalogue, other):
				LapSpy_prop_slots.lap("prop_slots:1037")
				continue
			LapSpy_prop_slots.lap("prop_slots:1038")
			var other_cell: Vector3i = layout.cell_of(other)
			LapSpy_prop_slots.lap("prop_slots:1039")
			var shift: Vector3 = RectIndex.units(other_cell) - RectIndex.units(own_cell)
			LapSpy_prop_slots.lap("prop_slots:1040")
			var other_floor: float = RectIndex.units(other_cell).y + layout.ground.room_floor(other)
			LapSpy_prop_slots.lap("prop_slots:1041")
			for mooring: Dictionary in moorings(catalogue, other):
				LapSpy_prop_slots.lap("prop_slots:1042")
				mooring["level"] = other_floor + float(mooring["level"]) - own
				LapSpy_prop_slots.lap("prop_slots:1043")
				mooring["shift"] = Vector3(shift.x, 0.0, shift.z)
				LapSpy_prop_slots.lap("prop_slots:1044")
				result.append(mooring)
	LapSpy_prop_slots.lap("prop_slots:1045")
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	LapSpy_prop_slots.lap("prop_slots:1046")
	return result

const QUAY_KINDS: Array[String] = ["quay", "pier", "jetty", "dock", "landing"]

static func quay(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_prop_slots.lap("prop_slots:1051")
	return str(BakedRooms.record(catalogue, id, "waterfront").get("kind", "")) in QUAY_KINDS

static func quay_water_sides(catalogue: MapCatalogue, id: String) -> Array:
	LapSpy_prop_slots.lap("prop_slots:1054")
	return TypedRead.arr_of(BakedRooms.record(catalogue, id, "waterfront").get("water_sides", [])) if quay(catalogue, id) else []

static func ashore(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, candidate: Dictionary, kinds: Vector4) -> bool:
	LapSpy_prop_slots.lap("prop_slots:1057")
	var inputs: Dictionary = GroundField.inputs_of(room)
	LapSpy_prop_slots.lap("prop_slots:1058")
	if not inputs.has("pool") and room.has_meta("pool"):
		LapSpy_prop_slots.lap("prop_slots:1059")
		inputs["pool"] = room.get_meta("pool")
	LapSpy_prop_slots.lap("prop_slots:1060")
	if GroundField.paints_line(inputs):
		LapSpy_prop_slots.lap("prop_slots:1061")
		var scale: float = room.ground_facts.relief_scale
		LapSpy_prop_slots.lap("prop_slots:1062")
		for circle: Vector3 in footprints(spec, candidate):
			LapSpy_prop_slots.lap("prop_slots:1063")
			if GroundField.water_margin(inputs, Vector2(circle.x, circle.y) * scale) <= circle.z * scale:
				LapSpy_prop_slots.lap("prop_slots:1064")
				return true
		LapSpy_prop_slots.lap("prop_slots:1065")
		return false
	LapSpy_prop_slots.lap("prop_slots:1066")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_slots.lap("prop_slots:1067")
	for circle: Vector3 in footprints(spec, candidate):
		LapSpy_prop_slots.lap("prop_slots:1068")
		var towards: Array[float] = [-circle.x, -circle.y, circle.x, circle.y]
		LapSpy_prop_slots.lap("prop_slots:1069")
		for side: int in range(4):
			LapSpy_prop_slots.lap("prop_slots:1070")
			if kinds[side] == 0.0 and towards[side] + circle.z > half - BANK:
				LapSpy_prop_slots.lap("prop_slots:1071")
				return true
	LapSpy_prop_slots.lap("prop_slots:1072")
	return false

static func water_of(layout: MapLayout, id: String) -> float:
	LapSpy_prop_slots.lap("prop_slots:1075")
	return layout.deck_water(id) if layout.is_deck(id) else layout.ground.room_floor(id)
