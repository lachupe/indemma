class_name PropSlots
extends "res://src/shared/rooms/prop_plan.gd"

const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const WaterQuads = preload("res://src/runtime/ground/water_quads.gd")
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
	for candidate: Vector3 in tucked_places(room, sides, at, radius):
		var point: Vector3 = CaveRoomField.clear_of_rock(room, candidate, radius)
		if point == Vector3.INF or point != candidate and not RoomArea.of(room).keeps_clear(point, radius):
			continue
		if in_stairwell(room, point, radius) or not unoccupied(point, radius, taken):
			continue
		return {"position": point, "yaw": facing(-point), "side": -1, "lane_ok": true}
	return {}

static func tucked_in_rock(room: MapRoomView, sides: Array[Dictionary], at: Array, radius: float) -> bool:
	return CaveRoomField.in_rock(room, tucked_places(room, sides, at, radius)[0], radius)

static func tucked_places(room: MapRoomView, sides: Array[Dictionary], at: Array, radius: float) -> Array[Vector3]:
	var drawn: Vector3 = pinned_slot(at)["position"]
	var sign_x: float = 1.0 if drawn.x >= 0.0 else -1.0
	var sign_z: float = 1.0 if drawn.z >= 0.0 else -1.0
	var side_x: int = side_towards(room, Vector3(sign_x, 0.0, 0.0))
	var side_z: int = side_towards(room, Vector3(0.0, 0.0, sign_z))
	var reach_x: float = Grid.SIZE / 2 - side_inset(room, sides, side_x) - radius
	var reach_z: float = Grid.SIZE / 2 - side_inset(room, sides, side_z) - radius
	var aside: float = ActiveArea.WAY_HALF + radius + ACCENT_ASIDE
	var along_x: float = clampf(absf(drawn.x), minf(aside, reach_x), reach_x)
	var along_z: float = clampf(absf(drawn.z), minf(aside, reach_z), reach_z)
	var against_x := Vector3(sign_x * reach_x, 0.0, sign_z * along_z)
	var against_z := Vector3(sign_x * along_x, 0.0, sign_z * reach_z)
	var corner := Vector3(sign_x * reach_x, 0.0, sign_z * reach_z)
	var open_x: bool = side_x >= 0 and bool(sides[side_x]["opening"])
	var open_z: bool = side_z >= 0 and bool(sides[side_z]["opening"])
	var candidates: Array[Vector3] = []
	if open_x and open_z:
		candidates = [corner, against_x, against_z]
	elif open_x:
		candidates = [against_z, corner, against_x]
	elif open_z:
		candidates = [against_x, corner, against_z]
	elif absf(drawn.x) >= absf(drawn.z):
		candidates = [against_x, against_z, corner]
	else:
		candidates = [against_z, against_x, corner]
	return candidates

static func side_towards(room: MapRoomView, direction: Vector3) -> int:
	for side: int in range(room.normals.size()):
		if (room.normals[side] as Vector3).dot(direction) > 0.5:
			return side
	return -1

static func side_inset(room: MapRoomView, sides: Array[Dictionary], side: int) -> float:
	if side < 0 or sides[side]["kind"] == "none":
		return ACCENT_INSET
	var rough: bool = sides[side]["kind"] != "stone" or not room.cave_sides[side].is_empty() or room.cave
	return (ROUGH_INSET if rough else WALL_INSET) + ACCENT_INSET * 0.5

static func built_across(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, side: int) -> bool:
	var facing_side: String = BakedRooms.SIDES[(side + 2) % 4]
	for neighbor: String in catalogue.layout.beside(room.id, side):
		if neighbor == room.id or int(neighbor) >= int(room.id):
			continue
		for other: String in overlay.room_props(catalogue, neighbor):
			if PropNames.kind_of(other) == kind and PropNames.side_of(other) == facing_side:
				return true
	return false

static func spaced_slot(id: String, catalogue: MapCatalogue, overlay: MapOverlay, room: MapRoomView, sides: Array[Dictionary],
		kind: String, spec: Dictionary, taken: Array[Vector3], rng: RandomNumberGenerator, seeded_with: int, side: int, toward: String,
		memo: Dictionary) -> Dictionary:
	if float(spec.get("spacing", 0.0)) <= 0.0:
		return find_slot(room, sides, spec, taken, rng, side, toward)
	var apart: Array[Vector3] = spaced_from(id, catalogue, overlay, kind, spec, memo)
	if apart.is_empty():
		return find_slot(room, sides, spec, taken, rng, side, toward)
	var kept: Array[Vector3] = taken.duplicate()
	kept.append_array(apart)
	var slot: Dictionary = find_slot(room, sides, spec, kept, rng, side, toward)
	if slot.is_empty():
		rng.seed = seeded_with
		slot = find_slot(room, sides, spec, taken, rng, side, toward)
	return slot

static func street_lamp_slot(id: String, catalogue: MapCatalogue, overlay: MapOverlay, room: MapRoomView, spec: Dictionary,
		taken: Array[Vector3], preferred: Dictionary, memo: Dictionary) -> Dictionary:
	var apart := spaced_from(id, catalogue, overlay, "lamp", spec, memo)
	if not apart.is_empty():
		var spaced := StreetDressing.post_slot(id, room, catalogue, spec, taken + apart, preferred)
		if not spaced.is_empty():
			return spaced
	return StreetDressing.post_slot(id, room, catalogue, spec, taken, preferred)

static func spaced_from(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, spec: Dictionary,
		memo: Dictionary) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var layout: MapLayout = catalogue.layout
	if layout == null:
		return result
	var reach: float = float(spec.get("spacing", 0.0)) - float(spec.get("footprint", 0.5)) - MARGIN
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var centre: Vector2 = layout.centre_of(id)
	var seen: Dictionary = {}
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				var neighbour: String = str(other)
				if seen.has(neighbour) or neighbour == id or not neighbour.is_valid_int() or int(neighbour) >= int(id) \
						or not layout.ground.same_band(id, neighbour) or layout.frame_of(neighbour) != frame:
					continue
				seen[neighbour] = true
				var offset: Vector2 = (layout.centre_of(neighbour) - centre) * Grid.SIZE
				for spot: Vector2 in spaced_spots(neighbour, catalogue, overlay, kind, memo):
					result.append(Vector3(offset.x + spot.x, -offset.y + spot.y, reach))
	return result

static func spaced_spots(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, memo: Dictionary) -> Array[Vector2]:
	var memo_key: String = "%s:%s" % [kind, id]
	if memo.has(memo_key):
		return memo[memo_key]
	var result: Array[Vector2] = []
	memo[memo_key] = result
	var mine: Array[Dictionary] = []
	for item: Dictionary in overlay.room_items(catalogue, id):
		if item["origin"] != "seeded" and PropNames.kind_of(str(item["prop"])) == kind:
			mine.append(item)
	if mine.is_empty():
		return result
	var taken: Array[Vector3] = []
	var sides: Array[Dictionary] = []
	var key: String = ""
	var sky: String = BakedRooms.look_sky(catalogue, id)
	for fixed: bool in [true, false]:
		for item: Dictionary in mine:
			if item.has("at") != fixed:
				continue
			var name: String = item["prop"]
			var spec: Dictionary = under_roof(PropNames.kind_row(kind), sky, PropNames.appearance_of(name))
			if fixed:
				var pinned: Vector3 = pinned_slot(item["at"])["position"]
				result.append(Vector2(pinned.x, pinned.z))
				taken.append(Vector3(pinned.x, pinned.z, float(spec.get("footprint", 0.5))))
				continue
			if float(spec.get("spacing", 0.0)) <= 0.0 or str(spec.get("place", "edge")) in ["span", "water", "center"]:
				continue
			if sides.is_empty():
				key = OverlayKeys.stable_key(catalogue, id)
				for side: int in range(4):
					sides.append(BakedEdges.closure_on(catalogue, id, side))
			var toward: String = "" if bool(spec.get("sided", false)) else PropNames.side_of(name)
			var rng := RandomNumberGenerator.new()
			rng.seed = slot_seed(key, item)
			var slot: Dictionary = spaced_slot(id, catalogue, overlay, null, sides, kind, spec, taken, rng, slot_seed(key, item),
				-1, toward, memo)
			if kind == "lamp" and spec.get("place") == "approach" and StreetDressing.is_street(catalogue, id):
				slot = street_lamp_slot(id, catalogue, overlay, null, spec, taken, slot, memo)
			if slot.is_empty():
				continue
			var point: Vector3 = slot["position"]
			result.append(Vector2(point.x, point.z))
			taken.append_array(footprints(spec, slot))
	return result

static func is_ground_cover(kind: String) -> bool:
	return kind in GROUND_COVER_KINDS or kind in NatureKit.ORDINARY_REEDS

static func scatter_kind(batch: Node) -> String:
	return String(batch.name).trim_prefix("Terrain_").trim_prefix(FeatureDressing.BATCH_PREFIX)

static func keep_off(room: MapRoomView, rect: Rect2) -> void:
	var held: Array[Rect2] = []
	held.assign(room.get_meta(STONE_RESTS, []) as Array)
	if not held.has(rect):
		held.append(rect)
	room.set_meta(STONE_RESTS, held)

static func occupied(room: MapRoomView, scatter: bool = true) -> Array[Vector3]:
	var result: Array[Vector3] = _scatter_taken(room) if scatter else ([] as Array[Vector3])
	_append_firm(room, result)
	return result

static func placement_taken(room: MapRoomView, firm: Array[Vector3]) -> Array[Vector3]:
	var taken := _scatter_taken(room)
	firm.clear()
	_append_firm(room, firm)
	taken.append_array(firm)
	return taken

static func _scatter_taken(room: MapRoomView) -> Array[Vector3]:
	var own := CaveFormations.footprints(room)
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not bool(batch.get_meta("decorative", false)):
			continue
		if bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		if is_ground_cover(kind):
			continue
		var reach: float = 1.0
		if NatureKit.has(kind):
			reach = NatureMeshes.drawn_radius_of(kind)
		elif batch.name == "CavePillars":
			reach = 1.3
		var placements: Array = BatchPoses.of(batch)
		for pose: Transform3D in placements.slice(0, int(batch.get_meta(DialRanks.BASE, placements.size()))):
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			if radius < GROUND_COVER:
				continue
			own.append(Vector3(pose.origin.x, pose.origin.z, radius))
	var squeeze := Vector2(minf(room.shape_back.x.x / room.shape_back.y.y, 1.0), minf(room.shape_back.z.z / room.shape_back.y.y, 1.0))
	if squeeze == Vector2.ONE:
		return own
	var result: Array[Vector3] = []
	for circle: Vector3 in own:
		result.append_array(ground_footprints(circle, squeeze))
	return result

static func ground_footprints(circle: Vector3, squeeze: Vector2) -> Array[Vector3]:
	var radius: float = circle.z * minf(squeeze.x, squeeze.y)
	var out: float = circle.z * maxf(squeeze.x, squeeze.y) - radius
	var axis: Vector2 = Vector2.RIGHT if squeeze.x > squeeze.y else Vector2.DOWN
	var steps: int = maxi(1, ceili(out / radius))
	var result: Array[Vector3] = []
	for step: int in range(-steps, steps + 1):
		var at: Vector2 = Vector2(circle.x, circle.y) + axis * (out * step / steps)
		result.append(Vector3(at.x, at.y, radius))
	return result

static func _append_firm(room: MapRoomView, result: Array[Vector3]) -> void:
	for plot: Rect2 in RoomTown.alley_plots(room):
		result.append_array(rect_footprints(plot))
	for group_name: String in ["Frontage", "TownProps"]:
		if not room.has_node(group_name):
			continue
		for child: Node in room.get_node(group_name).get_children():
			var standing := child as MeshInstance3D
			if standing == null or standing.mesh == null:
				continue
			var box: AABB = standing.transform * standing.mesh.get_aabb()
			result.append_array(rect_footprints(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))))
	var furniture := room.get_node_or_null("HouseFurniture") as HouseFurniture.Layout
	if furniture != null:
		result.append_array(furniture.footprints)
	result.append_array(RoomCliffs.cliff_taken(room))
	result.append_array(RoomTrees.trunk_taken(room))
	result.append_array(MallornFlet.taken(room))
	for rest: Rect2 in room.get_meta(STONE_RESTS, []):
		result.append_array(rect_footprints(rest))

static func on_named_side(slot: Dictionary, toward: String) -> bool:
	var direction: Vector3 = toward_direction(toward)
	if direction.is_zero_approx():
		return true
	var point: Vector3 = slot["position"]
	return Vector3(point.x, 0.0, point.z).normalized().dot(direction) > 0.6

static func clear_scatter(room: MapRoomView, circles: Array[Vector3], spared: String = "") -> void:
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not bool(batch.get_meta("decorative", false)) or bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		if not spared.is_empty() and kind.contains(spared):
			continue
		var reach: float = NatureMeshes.drawn_radius_of(kind) if NatureKit.has(kind) else 1.0
		var placements: Array = BatchPoses.of(batch)
		var cleared: Dictionary[int, Transform3D] = {}
		for i: int in range(placements.size()):
			var pose: Transform3D = placements[i]
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			if radius <= 0.0:
				continue
			for circle: Vector3 in circles:
				if Vector2(pose.origin.x, pose.origin.z).distance_to(Vector2(circle.x, circle.y)) < radius + circle.z:
					cleared[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), pose.origin)
					if NatureKit.is_tree(kind): WoodCrowns.drop_on(room, pose.origin)
					break
		BatchPoses.move(batch, cleared)

static func rect_footprints(rect: Rect2) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var radius: float = maxf(minf(rect.size.x, rect.size.y) * 0.5, 0.3)
	var along_x: bool = rect.size.x >= rect.size.y
	var length: float = maxf(rect.size.x, rect.size.y)
	var centre: Vector2 = rect.get_center()
	var offset: float = -length * 0.5 + radius
	while true:
		var point: Vector2 = centre + (Vector2(offset, 0.0) if along_x else Vector2(0.0, offset))
		result.append(Vector3(point.x, point.y, radius))
		if offset + radius >= length * 0.5 - 0.001:
			break
		offset = minf(offset + radius * 2.0, length * 0.5 - radius)
	return result

static func in_stairwell(room: MapRoomView, point: Vector3, radius: float) -> bool:
	return room != null and RoomExits.in_stairwell(room, point, radius)

static func usable(room: MapRoomView, candidate: Dictionary, spec: Dictionary, taken: Array[Vector3]) -> bool:
	var circles: Array[Vector3] = footprints(spec, candidate)
	if circles.is_empty():
		return true
	var lane_ok: bool = bool(candidate.get("lane_ok", false)) or (CaveRoomField.of(room) != null and str(spec.get("place", "edge")) != "wall")
	var area: ActiveArea = RoomArea.dressing_of(room)
	var off_stand: bool = bool(spec.get("off_stand", false))
	for circle: Vector3 in circles:
		var point := Vector3(circle.x, 0.0, circle.y)
		if not fits_floor(point, circle.z) or CaveRoomField.in_rock(room, point, circle.z):
			return false
		if spec.has(TREE_SHELVES):
			for shelf: Rect2 in spec[TREE_SHELVES]:
				if shelf.grow(circle.z).has_point(Vector2(point.x, point.z)):
					return false
		if off_stand and Vector2(point.x - area.stand.x, point.z - area.stand.z).length() < circle.z + NamedTrees.STAND_CLEAR:
			return false
		if not clear_lane(area, point, circle.z, lane_ok):
			return false
		if spec.has(PropAmounts.KEEPS_WAYS) and area.on_way(point, circle.z):
			return false
		if in_stairwell(room, point, circle.z):
			return false
		if spec.has("length") and not RoadLines.fits_road(room, point, circle.z):
			return false
		if not unoccupied(point, circle.z, taken):
			return false
	return true

static func wall_clearance(point: Vector3, normal: Vector3, spans: Array, radius: float) -> Vector3:
	var along := point.dot(Vector3(-normal.z, 0.0, normal.x))
	var reach := point.dot(normal)
	var limit := reach
	for span: Dictionary in spans:
		if float(span["from"]) >= along + radius or float(span["to"]) <= along - radius:
			continue
		if span["kind"] == "wall":
			limit = minf(limit, float(span["face"]) - radius)
	return point + normal * (limit - reach)

static func room_faces(room: MapRoomView) -> Array[float]:
	return room.built_facts.wall_faces if room != null and not room.built_facts.wall_faces.is_empty() else UNIT_FACES

static func room_backs(room: MapRoomView, spec: Dictionary) -> Array[float]:
	if room == null or str(spec.get("place", "edge")) != "wall" or room.cave or CaveRoomField.of(room) != null:
		return NO_BACKS
	return wall_backs(spec, room_faces(room))

static func matches_pose(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, place: String,
		radius: float, taken: Array[Vector3], saved: Dictionary) -> bool:
	if saved.get("place", "") != place or float(saved["radius"]) != radius or saved["length"] != spec.get("length") \
			or float(saved["depth"]) != float(spec.get("depth", 0.0)) or bool(saved["closed"]) != bool(spec.get("closed_only", false)) \
			or int(saved["surface"]) != surface_key(place, sides):
		return false
	if place in ["approach", "corner", "quadrant"]:
		for corner: String in CORNERS:
			var key: String = corner.replace("corner", "quadrant") if place == "quadrant" else corner
			if bool((room.anchors.get(key, {}) as Dictionary).get("by_hand", false)):
				return false
	var slot: Dictionary = saved["slot"]
	if bool(spec.get("holds", false)) and not MapProps.held_at(room, slot):
		return false
	if place == "wall":
		if room.cave or CaveRoomField.of(room) != null or room.normals != ActiveArea.SIDE_NORMALS:
			return false
		for material: String in room.cave_sides:
			if not material.is_empty():
				return false
		var side: int = int(slot["side"])
		if sides[side]["kind"] == "stone" and Grid.SIZE / 2 - (slot["position"] as Vector3).dot(room.normals[side]) < room_backs(room, spec)[side] - 0.001:
			return false
		if way_through(room, side) or not clear_of_opening(room, sides, slot, radius):
			return false
	if saved.has("area") and saved["area"] != area_key(RoomArea.dressing_of(room)):
		return false
	for witness: Vector3 in saved.get("blocked", []):
		if not taken.has(witness):
			return false
	return usable(room, slot, spec, taken)

static func find_slot(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], rng: RandomNumberGenerator, side: int = -1, toward: String = "", walled: bool = false) -> Dictionary:
	var place: String = str(spec.get("place", "edge"))
	if place == "center":
		var middle: Variant = moved_slot(room.anchors, "center")
		return {"position": middle if middle != null else Vector3.ZERO, "yaw": 0.0, "side": -1}
	if place == "span":
		return span_slot(room, side)
	if side >= 0 and bool(sides[side]["opening"]):
		return portal_slot(room, side)
	var clock: int = BuildClock.now()
	var candidates: Array[Dictionary] = []
	var radius: float = float(spec.get("footprint", 0.5))
	if room != null and not room.prop_plan.is_empty() and toward.is_empty() and not walled and not room.bridge:
		var saved: Dictionary = room.prop_plan.get(rng.state, {})
		if not saved.is_empty() and matches_pose(room, sides, spec, place, radius, taken, saved):
			rng.state = int(saved["end"])
			BuildClock.lap(&"props.baked", clock)
			return (saved["slot"] as Dictionary).duplicate()
	if room != null:
		BuildClock.lap(&"props.search", clock)
	var unchecked: bool = place == NamedTrees.MIDDLE and toward_direction(toward).is_zero_approx()
	match place:
		"wall":
			candidates = wall_slots(room, sides, rng, bool(spec.get("closed_only", false)), room_backs(room, spec))
		"middle":
			candidates = PropMiddle.slots(room, sides, radius, place, rng)
		NamedTrees.MIDDLE, NamedTrees.ROWS, NamedTrees.FRONT, NamedTrees.FALLEN:
			candidates = NamedTrees.slots(place, spec, RoomArea.dressing_of(room), sides, rng, not unchecked)
		_:
			candidates = floor_order(place, spec, radius, sides, room.anchors if room != null else {}, rng)
	if not toward_direction(toward).is_zero_approx():
		var preferred: Array[Dictionary] = toward_slots(room, sides, toward, place, radius, rng, room_backs(room, spec))
		preferred.append_array(nearest_first(candidates, toward_direction(toward)))
		candidates = preferred
	var deck: Dictionary = span_slot(room) if room != null and room.bridge and room.deck_front.is_empty() else {}
	for candidate: Dictionary in candidates:
		if unchecked and not NamedTrees.stands_clear(RoomArea.dressing_of(room), sides, candidate["position"], radius):
			continue
		if place == "wall":
			var wall := int(candidate.get("side", -1))
			if wall >= 0 and room != null and wall < room.normals.size():
				var normal := room.normals[wall]
				var tangent := Vector3(-normal.z, 0.0, normal.x)
				var at: Vector3 = candidate["position"]
				var along := at.dot(tangent)
				var shifted := beside_pier(room, wall, along, radius)
				if shifted != along:
					candidate = candidate.merged({"position": at + tangent * (shifted - along)}, true)
			if not clear_of_opening(room, sides, candidate, radius):
				continue
		if not deck.is_empty() and over_air(room, deck, candidate, radius, place):
			continue
		if place == "wall" and way_through(room, int(candidate.get("side", -1))):
			continue
		if walled and not MapProps.walled_slot(room, candidate):
			continue
		if bool(spec.get("holds", false)) and not MapProps.held_at(room, candidate):
			continue
		if usable(room, candidate, spec, taken):
			return candidate.duplicate() if place in ["corner", "approach"] else candidate
	if place == "corner" and bool(spec.get("between_trees", false)):
		var trunks: Array[Vector3] = []
		var wooded: bool = false
		for circle: Vector3 in taken:
			wooded = wooded or circle.z > CROWN
			trunks.append(Vector3(circle.x, circle.y, circle.z * TerrainPlacing.TRUNK_SHARE if circle.z > CROWN else circle.z))
		if wooded:
			for candidate: Dictionary in gap_slots(radius):
				if usable(room, candidate, spec, trunks):
					return candidate
	return {}

static func way_through(room: MapRoomView, side: int) -> bool:
	if room == null or side < 0 or side >= room.side_steps.size():
		return false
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
	return bool(NatureKit.entry_of(model).get("hangs", false))

const FACES_META: StringName = &"held_faces"

static func hold_faces(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary]) -> void:
	var drawn: Array[float] = UNIT_FACES
	if catalogue != null and catalogue.layout != null and catalogue.layout.room_table.has(room.id):
		drawn = wall_faces(catalogue.layout, room.id)
	var faces: Array[float] = []
	for side: int in range(4):
		var rough: bool = room.cave or CaveRoomField.of(room) != null or str(sides[side]["kind"]) != "stone" \
			or (side < room.cave_sides.size() and not room.cave_sides[side].is_empty())
		faces.append(Grid.SIZE / 2.0 if rough else drawn[side] - HANG_GAP)
	room.set_meta(FACES_META, faces)

static func held_face(room: MapRoomView, side: int) -> float:
	if room == null or side < 0 or side >= 4 or not room.has_meta(FACES_META):
		return Grid.SIZE / 2.0
	var faces: Array[float] = room.get_meta(FACES_META)
	return faces[side]

static func on_face(room: MapRoomView, slot: Dictionary) -> Dictionary:
	var side: int = int(slot.get("side", -1))
	if side < 0 or room == null or slot.has("off_wall"):
		return slot
	var face: float = held_face(room, side)
	if face >= Grid.SIZE / 2.0:
		return slot
	var back: Vector3 = room.normals[side]
	var at: Vector3 = slot["position"]
	var seated: Dictionary = slot.duplicate()
	seated["position"] = at + back * (face - at.dot(back))
	return seated

static func corner_touched(room: MapRoomView, slot: Dictionary, width: float) -> Dictionary:
	var at: Vector3 = slot["position"]
	if int(slot.get("side", -1)) >= 0 or slot.has("hang_clear") or absf(at.x) < 0.01 or absf(at.z) < 0.01:
		return slot
	var face: float = minf(held_face(room, side_towards(room, Vector3(signf(at.x), 0.0, 0.0))), held_face(room, side_towards(room, Vector3(0.0, 0.0, signf(at.z)))))
	var back: float = face - width / (2.0 * sqrt(2.0)) - SPAN_GAP
	var touched: Dictionary = slot.duplicate()
	touched["position"] = Vector3(signf(at.x) * back, at.y, signf(at.z) * back)
	return touched

static func held_top(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, slot: Dictionary) -> float:
	if room == null or catalogue == null or overlay == null or room.sky == BakedRooms.OPEN or room.aloft:
		return 0.0
	var at: Vector3 = slot["position"]
	var top: float = RoomCeiling.height_over(room, catalogue, overlay, Vector3(at.x, 0.0, at.z)) - at.y
	return top - HANG_GAP if top > HELD_LEAST else 0.0

static func hang_top(wanted: float) -> float:
	return minf(wanted, minf(HANG_HIGHEST, MapRoof.BASE - MapRoof.CLEARANCE))

static func clear_of_opening(room: MapRoomView, sides: Array[Dictionary], slot: Dictionary, radius: float) -> bool:
	var side: int = int(slot.get("side", -1))
	if side < 0:
		return true
	var normal: Vector3 = room.normals[side] if room != null and side < room.normals.size() else Vector3.ZERO
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along := (slot["position"] as Vector3).dot(tangent)
	if beside_pier(room, side, along, radius) != along:
		return false
	var facts := RoomBuild.side(room, side)
	if TypedRead.flag(facts, "walled") and not TypedRead.flag(facts, "outside_model") and not TypedRead.arr(facts, "stretches").is_empty():
		return RoomBuild.wall_run(facts, along - radius, along + radius)
	var wide: bool = room != null and side < room.wide_sides.size() and room.wide_sides[side]
	return beside_opening(sides, slot, normal, radius, WIDE_OPENING_HALF if wide else OPENING_HALF)

static func beside_pier(room: MapRoomView, side: int, offset: float, radius: float) -> float:
	if room == null or side < 0 or side >= room.built_facts.wall_parts.size():
		return offset
	for part: Dictionary in room.built_facts.wall_parts[side]:
		if part.get("kind") != "pier":
			continue
		var lo := float(part["from"])
		var hi := float(part["to"])
		if offset + radius > lo and offset - radius < hi:
			var gap := maxf(radius, 0.75) + 0.2
			return lo - gap if lo > 0 else hi + gap
	return offset

static func nearest_side(room: MapRoomView, at: Vector3) -> int:
	var side: int = 0
	for other: int in range(1, room.normals.size()):
		if at.dot(room.normals[other]) > at.dot(room.normals[side]):
			side = other
	return side

static func across_way(room: MapRoomView, at: Vector3, out: Vector3, half: float, depth: Vector2, named: int) -> bool:
	for side: int in range(mini(room.open_sides.size(), room.normals.size())):
		if room.open_sides[side] and side != named and crosses(room.normals[side], at, out, half, depth):
			return true
	return false

static func crosses(normal: Vector3, at: Vector3, out: Vector3, half: float, depth: Vector2) -> bool:
	var lane: float = OPENING_HALF - WAY_SLACK
	var way := PackedVector2Array([Vector2(0.0, -lane), Vector2(Grid.SIZE, -lane), Vector2(Grid.SIZE, lane), Vector2(0.0, lane)])
	var along := Vector3(out.z, 0.0, -out.x) * half
	var held := PackedVector2Array()
	for corner: Vector3 in [at + out * depth.x - along, at + out * depth.x + along, at + out * depth.y + along, at + out * depth.y - along]:
		held.append(Vector2(corner.dot(normal), corner.dot(Vector3(-normal.z, 0.0, normal.x))))
	return not Geometry2D.intersect_polygons(held, way).is_empty()

static func sides_judging(room: MapRoomView, seat: Vector3, centre: Vector3) -> Array[int]:
	var near: float = seat.dot(room.normals[nearest_side(room, seat)]) - SIDE_TIE
	var sides: Array[int] = []
	for side: int in range(room.normals.size()):
		if seat.dot(room.normals[side]) >= near:
			sides.append(side)
	var drawn_side: int = nearest_side(room, centre)
	if drawn_side not in sides:
		sides.append(drawn_side)
	return sides

static func into_way(catalogue: MapCatalogue, room: MapRoomView, side: int, box: AABB) -> bool:
	if side >= room.open_sides.size() or not (room.open_sides[side] \
			or bool(BakedEdges.closure_on(catalogue, room.id, side)["opening"])):
		return false
	var tangent := Vector3(-room.normals[side].z, 0.0, room.normals[side].x)
	var reach: float = absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5
	var wide: bool = side < room.wide_sides.size() and room.wide_sides[side]
	return absf(box.get_center().dot(tangent)) - reach < (WIDE_OPENING_HALF if wide else OPENING_HALF) - WAY_SLACK

static func reaches_way(catalogue: MapCatalogue, room: MapRoomView, holder: Node3D) -> bool:
	if room == null:
		return false
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if not drawn.has_meta("hung"):
			continue
		var box: AABB = NatureMeshes.relative_transform(drawn, room) * drawn.get_aabb()
		for side: int in sides_judging(room, holder.position, box.get_center()):
			if into_way(catalogue, room, side, box):
				return true
	return false

static func in_turn(by_side: Array[Array], longer: bool) -> Array[Dictionary]:
	var rounds: int = 4
	for slots: Array in by_side:
		rounds = maxi(rounds, slots.size() if longer else 4)
	var queue: Array[Dictionary] = []
	for i: int in range(rounds):
		for slots: Array in by_side:
			if i < slots.size():
				queue.append(slots[i])
	return queue

static func kept_clear(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView,
		taken: Array[Vector3], holder: Node3D, catalogue: MapCatalogue, records: Array[Dictionary]) -> Node3D:
	if not reaches_way(catalogue, room, holder):
		return holder
	holder.free()
	return reseat(group, spec, appearance, slot, item, room, taken, records, catalogue)

static func tried(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView) -> Node3D:
	var holder: Node3D = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
	if (MapProps.mounted(holder) and not MapProps.walled_slot(room, slot)) or MapProps.floor_piece_in_air(room, holder, slot, float(spec.get("footprint", 0.5))):
		holder.free()
		return null
	holder.scale = Vector3.ONE * MapProps.under_eaves(room, holder, float(item.get("scale", 1.0)))
	return holder

static func reseat(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, item: Dictionary, room: MapRoomView,
		taken: Array[Vector3], records: Array[Dictionary], catalogue: MapCatalogue) -> Node3D:
	var side: int = int(slot.get("side", -1))
	if side < 0:
		side = nearest_side(room, slot["position"])
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var from: Vector3 = slot["position"]
	var radius: float = float(spec.get("footprint", 0.5))
	for offset: float in seats_beside(from.dot(tangent)):
		var seat: Dictionary = wall_slot(room, normal, offset, Grid.SIZE / 2 - from.dot(normal), {"side": side, "lane_ok": true})
		if seat.is_empty() or way_through(room, side) or not clear_of_opening(room, [], seat, radius) or in_stairwell(room, seat["position"], radius) \
				or not MapProps.unoccupied_by(footprints(spec, seat), taken) or not apart(records, item, seat["position"]):
			continue
		var holder: Node3D = tried(group, spec, appearance, seat, item, room)
		if holder == null:
			continue
		if not reaches_way(catalogue, room, holder):
			slot.merge(seat, true)
			return holder
		holder.free()
	return null

static func apart(records: Array[Dictionary], item: Dictionary, at: Vector3) -> bool:
	return records.all(func(record: Dictionary) -> bool:
		return record["item"] != item["id"] or (record["position"] as Vector3).distance_to(at) >= SEAT_APART)

static func seats_beside(offset: float) -> Array[float]:
	var found: Array[float] = []
	var own: float = -1.0 if offset < 0.0 else 1.0
	for way: float in [own, -own]:
		var from: float = absf(offset) - (SEAT_STEP if way == own else 0.0)
		while from >= 0.0:
			found.append(way * from)
			from -= SEAT_STEP
	return found

static func add_mount(parent: Node3D, mount: String, top: Vector3) -> void:
	if not mount in ["plate", "arm"]:
		return
	var iron: StandardMaterial3D = MaterialLibrary.standard(MOUNT_IRON, 0.85)
	var shapes: ShapeLibrary = MaterialLibrary.shapes()
	var plate := MeshInstance3D.new()
	plate.name = "Mount%d" % parent.get_child_count()
	plate.mesh = shapes.box(Vector3(0.14, 0.2, 0.12))
	plate.material_override = iron
	plate.position = Vector3(top.x, top.y + (0.0 if mount == "plate" else 0.04), 0.02)
	parent.add_child(plate)
	if mount == "arm":
		var reach: float = maxf(top.z, 0.1) + 0.06
		var arm := MeshInstance3D.new()
		arm.name = "MountArm%d" % parent.get_child_count()
		arm.mesh = shapes.box(Vector3(0.05, 0.05, reach))
		arm.material_override = iron
		arm.position = Vector3(top.x, top.y + 0.04, reach * 0.5 - 0.02)
		parent.add_child(arm)

static func add_bare_holder(parent: Node3D, top: Vector3, off_wall: float) -> void:
	var before: int = parent.get_child_count()
	add_mount(parent, "arm", top)
	for i: int in range(before, parent.get_child_count()):
		(parent.get_child(i) as Node3D).position.z -= off_wall
	parent.get_child(parent.get_child_count() - 1).set_meta("hung", 0.0)

const TOWARDS: Array[String] = ["north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest"]

static func toward_direction(toward: String) -> Vector3:
	if toward.is_empty():
		return Vector3.ZERO
	var direction := Vector3((1.0 if toward.contains("east") else 0.0) - (1.0 if toward.contains("west") else 0.0), 0.0,
		(1.0 if toward.contains("south") else 0.0) - (1.0 if toward.contains("north") else 0.0))
	if not toward in TOWARDS:
		return Vector3.ZERO
	return direction.normalized()

static func toward_slots(room: MapRoomView, sides: Array[Dictionary], toward: String, place: String, radius: float,
		rng: RandomNumberGenerator, backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var direction: Vector3 = toward_direction(toward)
	var half: float = Grid.SIZE / 2
	var corner: bool = absf(direction.x) > 0.01 and absf(direction.z) > 0.01
	var reach: float = quadrant_reach(radius) if place == "quadrant" else corner_reach(radius)
	if place in ["quadrant", "corner"] or (corner and place != "wall"):
		var points: Array[Vector3] = []
		if corner:
			points.append(Vector3(signf(direction.x), 0.0, signf(direction.z)) * reach)
		else:
			var tangent := Vector3(-direction.z, 0.0, direction.x)
			points.append(direction * reach + tangent * reach)
			points.append(direction * reach - tangent * reach)
			shuffle(points, rng)
		for point: Vector3 in points:
			result.append({"position": point, "yaw": facing(-point), "side": -1})
		return result
	var walls: Array[Vector3] = []
	if corner:
		walls.append(Vector3(signf(direction.x), 0.0, 0.0))
		walls.append(Vector3(0.0, 0.0, signf(direction.z)))
		shuffle(walls, rng)
	else:
		walls.append(direction)
	for normal: Vector3 in walls:
		var index: int = BakedRooms.SIDES.find(side_named(normal))
		var boundary: Dictionary = sides[index] if index >= 0 and index < sides.size() else {"kind": "none", "opening": false}
		var rough: bool = boundary["kind"] != "stone" or (index < room.cave_sides.size() and not room.cave_sides[index].is_empty()) \
			or room.cave
		var inset: float = ROUGH_INSET if rough or place != "wall" else maxf(WALL_INSET, backs[index])
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var offsets: Array[float] = []
		if corner:
			var towards: float = signf((direction - normal * direction.dot(normal)).dot(tangent))
			offsets.assign([WALL_SLOTS[3] * towards, WALL_SLOTS[2] * towards])
		else:
			offsets.assign(WALL_SLOTS.duplicate())
			shuffle(offsets, rng)
			if not bool(boundary["opening"]):
				offsets.push_front(0.0)
		if place == "wall" and bool(boundary["opening"]):
			var edge_offset: float = corner_reach(radius)
			if edge_offset > WALL_SLOTS[3]:
				offsets.append(edge_offset)
				offsets.append(-edge_offset)
		for offset: float in offsets:
			var lane_ok: bool = offset == 0.0 and not bool(boundary["opening"])
			if place == "wall":
				var walled: Dictionary = wall_slot(room, normal, offset, inset, {"side": index, "lane_ok": lane_ok})
				if not walled.is_empty():
					result.append(walled)
				continue
			var point: Vector3 = normal * (half - inset) + tangent * offset
			result.append({"position": point, "yaw": facing(-point), "side": -1, "lane_ok": lane_ok})
	return result

static func side_named(normal: Vector3) -> String:
	if normal.z < -0.5: return "north"
	if normal.z > 0.5: return "south"
	if normal.x > 0.5: return "east"
	if normal.x < -0.5: return "west"
	return ""

static func nearest_first(candidates: Array[Dictionary], direction: Vector3) -> Array[Dictionary]:
	var ranked: Array = []
	for index: int in range(candidates.size()):
		var point: Vector3 = candidates[index]["position"]
		var flat := Vector3(point.x, 0.0, point.z)
		ranked.append([-(flat.normalized().dot(direction) if flat.length() > 0.01 else 0.0), index])
	ranked.sort()
	var result: Array[Dictionary] = []
	for entry: Array in ranked:
		result.append(candidates[int(entry[1])])
	return result

static func span_slot(room: MapRoomView, side: int = -1) -> Dictionary:
	var along_x: bool
	if side >= 0:
		along_x = side % 2 == 0
	else:
		var west_east: int = int(room.open_sides[0]) + int(room.open_sides[2])
		var north_south: int = int(room.open_sides[1]) + int(room.open_sides[3])
		along_x = west_east >= north_south
	var yaw: float = 0.0 if along_x else PI / 2
	var corner: Dictionary = turn_slot(room) if side < 0 else {}
	if not corner.is_empty():
		return corner
	var openings: Array[Vector3] = deck_openings(room, yaw)
	openings.append_array(DeckArms.rows(room, yaw))
	return {"position": Vector3.ZERO, "yaw": yaw, "side": side, "lane_ok": true, "openings": openings}

static func on_deck(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float) -> bool:
	var at: Vector3 = Basis(Vector3.UP, -float(deck["yaw"])) * (candidate["position"] as Vector3)
	var point := Vector2(at.x, at.z)
	for arm: Rect2 in DeckSpans.deck_rects(int(deck.get("turn", 0)), TypedRead.arr(deck, "openings"), WayShape.deck_width()):
		var inner: Rect2 = arm.grow(-radius)
		if inner.size.x > 0.0 and inner.size.y > 0.0 and inner.has_point(point):
			return true
	return false

static func over_air(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float, place: String) -> bool:
	return not on_deck(room, deck, candidate, radius) and not (place == "wall" and MapProps.walled_slot(room, candidate))

static func turn_slot(room: MapRoomView) -> Dictionary:
	var open: Array[int] = []
	for at: int in range(4):
		if room.open_sides[at]:
			open.append(at)
	if open.size() != 2 or absi(open[0] - open[1]) == 2:
		return {}
	for quarter: int in range(4):
		var yaw: float = PI / 2 * quarter
		var basis := Basis(Vector3.UP, yaw)
		for pair: Array in [[open[0], open[1]], [open[1], open[0]]]:
			if not (basis * Vector3(-1, 0, 0)).is_equal_approx(room.normals[pair[0]]):
				continue
			for turn: int in [1, -1]:
				if (basis * Vector3(0, 0, turn)).is_equal_approx(room.normals[pair[1]]):
					return {"position": Vector3.ZERO, "yaw": yaw, "side": -1, "lane_ok": true, "openings": [], "turn": turn}
	return {}

static func deck_openings(room: MapRoomView, yaw: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var anchor: Dictionary = room.anchors.get("exit:down", {})
	if anchor.is_empty() or not bool(anchor.get("beside_deck", false)):
		return result
	var size: Vector2 = WayShape.size_of(anchor)
	var back: float = size.y / 2.0
	var landing := Rect2(-size.x / 2.0, back - 0.7, size.x, 0.7)
	var basis: Basis = WayShape.turned("down", anchor)
	var pivot: Vector3 = WayShape.point(anchor)
	var unturn := Basis(Vector3.UP, -yaw)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [landing.position, Vector2(landing.end.x, landing.position.y), landing.end, Vector2(landing.position.x, landing.end.y)]:
		var at: Vector3 = unturn * (pivot + basis * Vector3(corner.x, 0.0, corner.y))
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	var edge: float = signf(low.y + high.y)
	if edge == 0.0:
		return result
	result.append(Vector3(low.x - DECK_OPENING_MARGIN, high.x + DECK_OPENING_MARGIN, edge))
	return result

const DECK_OPENING_MARGIN: float = 0.2

static func portal_slot(room: MapRoomView, side: int) -> Dictionary:
	var normal: Vector3 = room.normals[side]
	return {"position": normal * (Grid.SIZE / 2), "yaw": facing(-normal), "side": side, "lane_ok": true, "portal": true}

static func wall_slots(room: MapRoomView, sides: Array[Dictionary], rng: RandomNumberGenerator,
		closed_only: bool = false, backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	var rough: int = 0
	for side: int in range(4):
		if room.cave or (side < room.cave_sides.size() and not room.cave_sides[side].is_empty()):
			rough |= 1 << side
	if CaveRoomField.of(room) == null:
		return wall_order(room.normals, rough, sides, rng, closed_only, Callable(), backs)
	var surface := func(normal: Vector3, offset: float, inset: float, more: Dictionary) -> Dictionary:
		return wall_slot(room, normal, offset, inset, more)
	return wall_order(room.normals, rough, sides, rng, closed_only, surface)

static func wall_slot(room: MapRoomView, normal: Vector3, offset: float, inset: float, more: Dictionary = {},
		keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var slot: Dictionary = flat_wall(normal, offset, inset, more)
	return CaveRoomField.on_wall(room, tangent * offset, normal, slot, keep)

static func gap_slots(radius: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2 - radius - 0.2
	var steps: int = int(half * 2.0 / GAP_STEP)
	for i: int in range(steps + 1):
		for j: int in range(steps + 1):
			var point := Vector3(-half + i * GAP_STEP, 0.0, -half + j * GAP_STEP)
			result.append({"position": point, "yaw": facing(-point), "side": -1})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector3 = a["position"]
		var pb: Vector3 = b["position"]
		return absf(pa.x) + absf(pa.z) > absf(pb.x) + absf(pb.z))
	return result

const BANK: float = 3.0
const MOORED_OUT: float = 3.1

static func water_slot(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var length: float = float(spec.get("length", 0.0))
	var radius: float = float(spec.get("footprint", 0.5))
	var half: float = Grid.SIZE / 2
	var kinds: Vector4 = BakedRooms.vector(catalogue, room.id, "water_kinds")
	var terrain: String = BakedRooms.water_terrain(catalogue, room.id)
	if Vocab.has_terrain("water", terrain) and room.deck_front.is_empty():
		var level: float = water_of(layout, room.id) - layout.ground.room_floor(room.id)
		var banked: bool = terrain != "SHALLOW"
		var candidates: Array[Dictionary] = []
		for draw: int in range(4):
			candidates.append_array(long_slots(rng, length, radius))
		for candidate: Dictionary in candidates:
			if not usable(room, candidate, spec, taken) or (banked and ashore(room, catalogue, spec, candidate, kinds)):
				continue
			var at: Vector3 = candidate["position"]
			candidate["position"] = Vector3(at.x, level + DrawnGround.in_room(room, at), at.z)
			candidate["afloat"] = room.id
			return candidate
	var found: Array[Dictionary] = moorings(catalogue, room.id)
	if found.is_empty() and quay(catalogue, room.id):
		found = moorings_next_door(catalogue, room.id)
	if found.is_empty():
		return {}
	var best: int = int(found[0]["rank"])
	var choice: Array[Dictionary] = found.filter(func(entry: Dictionary) -> bool: return int(entry["rank"]) == best)
	shuffle(choice, rng)
	var side: int = int(choice[0]["side"])
	var offset: Vector3i = Grid.OFFSETS[side]
	var out := Vector3(offset.x, 0.0, -offset.y)
	var along := Vector3(-out.z, 0.0, out.x)
	var near: float = ActiveArea.WAY_HALF + length * 0.5 + 0.2
	var reach: float = rng.randf_range(near, maxf(near, half - length * 0.5 - 0.2))
	var point: Vector3 = out * (half + MOORED_OUT) + along * reach * (1.0 if rng.randf() < 0.5 else -1.0)
	var yaw: float = facing(along) + (PI if rng.randf() < 0.5 else 0.0)
	point += choice[0].get("shift", Vector3.ZERO) as Vector3
	return {"position": Vector3(point.x, float(choice[0]["level"]), point.z), "yaw": yaw, "side": -1,
		"afloat": str(choice[0]["across"])}

const FLOAT_LEVEL_MOST: float = 0.02
const FLOAT_RIM: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.707, 0.707),
	Vector2(0.707, -0.707), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]

class FloatingGrid:
	extends RefCounted

	var room: MapRoomView
	var catalogue: MapCatalogue
	var frame: StringName
	var placed: Transform3D
	var world: GroundHeight
	var lands: FrameLandFile
	var body_id: int
	var origin: Vector2
	var level: float
	var sampled := {}
	var wet: Array[Dictionary] = []
	var group := PackedInt32Array()
	var parted: Dictionary = {}

	func _init(view: MapRoomView, map: MapCatalogue) -> void:
		room = view
		catalogue = map
		var layout: MapLayout = map.layout
		frame = layout.frame_of(view.id)
		if frame == MapLayout.WORLD and view.surfaced:
			world = layout.ground
			placed = RectIndex.room_transform(layout, view.id)
		elif frame != MapLayout.WORLD and FrameLandFile.sheet_room(layout, view.id):
			lands = FrameLandFile.of(layout.catalogue())
			placed = RectIndex.room_transform(layout, view.id, frame)
			var middle: Vector2 = layout.rect_of(view.id).get_center()
			var body := lands.body_at(frame, middle)
			origin = middle + Vector2(0.5, 0.5)
			body_id = int(body["id"])
			level = float(body["level"]) - placed.origin.y

	func wet_at(point: Vector3) -> bool:
		if world != null:
			var surface := world.land.surface
			if surface != null and group.is_empty():
				group = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
				parted = WaterSheet.apart(surface.water_steps)
			var at: Vector3 = placed * point
			return WaterQuads.drawn_depth(world, at.x, at.z, group, parted) > 0.0
		if lands != null:
			var across: Vector3 = placed.basis * point
			return lands.wet_at(frame, origin + Vector2(across.x, -across.z) / Grid.SIZE, body_id)
		return PropLand.on_water(room, catalogue, {"position": point})

static func floating_slot(grid: FloatingGrid, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator, toward: String, pinned: Array) -> Dictionary:
	if not pinned.is_empty():
		return float_on_water(grid, spec, pinned_slot(pinned))
	var radius: float = float(spec.get("footprint", 0.5))
	if grid.sampled.is_empty() or grid.sampled != spec:
		grid.wet.clear()
		for candidate: Dictionary in gap_slots(radius):
			var found := float_on_water(grid, spec, candidate)
			if not found.is_empty():
				grid.wet.append(found)
		if grid.world != null or grid.lands != null:
			grid.sampled = spec.duplicate()
	if grid.wet.is_empty():
		return {}
	var wet: Array[Dictionary] = grid.wet.duplicate()
	shuffle(wet, rng)
	var candidates: Array[Dictionary] = floor_order(str(spec.get("place", "edge")), spec, radius, sides, grid.room.anchors, rng)
	candidates.append_array(wet)
	if not toward_direction(toward).is_zero_approx():
		candidates = nearest_first(candidates, toward_direction(toward))
	for candidate: Dictionary in candidates:
		var slot := candidate if candidate.has("floating") else float_on_water(grid, spec, candidate)
		if not slot.is_empty() and usable(grid.room, slot, spec, taken):
			return slot.duplicate()
	return {}

static func float_on_water(grid: FloatingGrid, spec: Dictionary, candidate: Dictionary) -> Dictionary:
	var circles := footprints(spec, candidate)
	if circles.is_empty():
		return {}
	var at: Vector3 = candidate["position"]
	var level: float = grid.level
	if grid.world != null:
		var centre := grid.placed * Vector3(at.x, 0.0, at.z)
		level = grid.world.water_over(centre.x, centre.z)
		if is_nan(level):
			return {}
		for circle: Vector3 in circles:
			for rim: Vector2 in FLOAT_RIM:
				var point := Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)
				if point.x == at.x and point.z == at.z:
					continue
				var world := grid.placed * point
				var over := grid.world.water_over(world.x, world.z)
				if is_nan(over) or absf(over - level) > FLOAT_LEVEL_MOST:
					return {}
		level -= grid.placed.origin.y
	elif grid.lands != null:
		for circle: Vector3 in circles:
			for rim: Vector2 in FLOAT_RIM:
				var point := Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)
				if not grid.wet_at(point):
					return {}
	else:
		level = painted_water_level(grid.room, grid.catalogue, spec, candidate)
	if is_nan(level):
		return {}
	candidate["position"] = Vector3(at.x, level, at.z)
	candidate["floating"] = true
	return candidate

static func painted_water_level(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, candidate: Dictionary) -> float:
	var terrain: String = catalogue.field(room.id, "terrain", "")
	var pooled: bool = room.has_meta("pool") or Vector4(GroundField.inputs_of(room).get("pool", Vector4.ZERO)) != Vector4.ZERO
	if not room.deck_front.is_empty() or not (pooled or Vocab.has_terrain("water", terrain)):
		return NAN
	if (pooled or terrain != "SHALLOW") and ashore(room, catalogue, spec, candidate, BakedRooms.vector(catalogue, room.id, "water_kinds")):
		return NAN
	return DrawnGround.in_room(room, candidate["position"])

static func moorings(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var own_cell: Vector3i = layout.cell_of(id)
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	var result: Array[Dictionary] = []
	for side: int in range(4):
		var across: String = ""
		var rank: int = 2
		for other: Variant in layout.beside(id, side):
			var terrain: String = BakedRooms.water_terrain(catalogue, str(other))
			if Vocab.has_terrain("water", terrain) and (across.is_empty() or terrain != "SHALLOW"):
				across = str(other)
				rank = 1 if terrain == "SHALLOW" else 0
		if not across.is_empty():
			var level: float = RectIndex.units(layout.cell_of(across)).y + water_of(layout, across) - own
			result.append({"side": side, "rank": rank, "level": level, "across": across})
			continue
		var cell: Vector3i = own_cell + Grid.OFFSETS[side]
		var sea: float = SeaRead.of_room(layout, id)
		if not is_nan(sea) and layout.beside(id, side).is_empty() and Grid.SIDES[side] in quay_water_sides(catalogue, id):
			result.append({"side": side, "rank": 2, "level": sea - SpaceRead.floor_in_frame(layout, id, layout.frame_of(id)), "across": ""})
			continue
		if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not layout.beside(id, side).is_empty() \
				or not layout.cell_free(MapLayout.WORLD, cell) or not LandClasses.is_boat_water(LandRead.land_kind(layout, cell)):
			continue
		result.append({"side": side, "rank": 2, "level": layout.ground.at_cell(cell) - own, "across": ""})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	return result

static func moorings_next_door(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var own_cell: Vector3i = layout.cell_of(id)
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	var result: Array[Dictionary] = []
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			if not quay(catalogue, other):
				continue
			var other_cell: Vector3i = layout.cell_of(other)
			var shift: Vector3 = RectIndex.units(other_cell) - RectIndex.units(own_cell)
			var other_floor: float = RectIndex.units(other_cell).y + layout.ground.room_floor(other)
			for mooring: Dictionary in moorings(catalogue, other):
				mooring["level"] = other_floor + float(mooring["level"]) - own
				mooring["shift"] = Vector3(shift.x, 0.0, shift.z)
				result.append(mooring)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	return result

const QUAY_KINDS: Array[String] = ["quay", "pier", "jetty", "dock", "landing"]

static func quay(catalogue: MapCatalogue, id: String) -> bool:
	return str(BakedRooms.record(catalogue, id, "waterfront").get("kind", "")) in QUAY_KINDS

static func quay_water_sides(catalogue: MapCatalogue, id: String) -> Array:
	return TypedRead.arr_of(BakedRooms.record(catalogue, id, "waterfront").get("water_sides", [])) if quay(catalogue, id) else []

static func ashore(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, candidate: Dictionary, kinds: Vector4) -> bool:
	var inputs: Dictionary = GroundField.inputs_of(room)
	if not inputs.has("pool") and room.has_meta("pool"):
		inputs["pool"] = room.get_meta("pool")
	if GroundField.paints_line(inputs):
		var scale: float = room.ground_facts.relief_scale
		for circle: Vector3 in footprints(spec, candidate):
			if GroundField.water_margin(inputs, Vector2(circle.x, circle.y) * scale) <= circle.z * scale:
				return true
		return false
	var half: float = Grid.SIZE / 2
	for circle: Vector3 in footprints(spec, candidate):
		var towards: Array[float] = [-circle.x, -circle.y, circle.x, circle.y]
		for side: int in range(4):
			if kinds[side] == 0.0 and towards[side] + circle.z > half - BANK:
				return true
	return false

static func water_of(layout: MapLayout, id: String) -> float:
	return layout.deck_water(id) if layout.is_deck(id) else layout.ground.room_floor(id)
