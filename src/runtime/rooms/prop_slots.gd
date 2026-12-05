class_name PropSlots
extends RefCounted

const QUADRANT: float = 4.7
static func quadrant_reach(radius: float) -> float: return maxf(QUADRANT, (ActiveArea.RADIUS + radius + 0.05) / sqrt(2.0))
const GAP_STEP: float = 0.5
const CROWN: float = 2.0
const CORNER: float = 6.3
const APPROACH: float = 6.3
const APPROACH_ASIDE: float = 3.2
const EDGE_NEAR: float = 3.6
const EDGE_FAR: float = 6.5
const WALL_INSET: float = 0.75
const ROUGH_INSET: float = 1.5
const WALL_SLOTS: Array[float] = [-5.6, -3.6, 3.6, 5.6]
const MARGIN: float = 0.15
const WALL_DEPTH: float = 0.6
const GROUND_COVER: float = 0.4
const GROUND_COVER_KINDS: Array[String] = ["grass", "grass_large", "reed", "stones", "scree", "slab_grass"]
const EDGE_TRIES: int = 24

const ACCENT_INSET: float = 0.45
const ACCENT_ASIDE: float = 0.9

static func tucked_slot(room: MapRoomView, sides: Array[Dictionary], at: Array, radius: float,
		taken: Array[Vector3]) -> Dictionary:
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
	for point: Vector3 in candidates:
		if in_stairwell(room, point, radius) or not unoccupied(point, radius, taken):
			continue
		return {"position": point, "yaw": facing(-point), "side": -1, "lane_ok": true}
	return {}

static func side_towards(room: MapRoomView, direction: Vector3) -> int:
	for side: int in range(room.normals.size()):
		if (room.normals[side] as Vector3).dot(direction) > 0.5:
			return side
	return -1

static func side_inset(room: MapRoomView, sides: Array[Dictionary], side: int) -> float:
	if side < 0 or sides[side]["kind"] == "none":
		return ACCENT_INSET
	var rough: bool = sides[side]["kind"] != "stone" or not room.cave_sides[side].is_empty() or CaveRule.applies_to(room.terrain)
	return (ROUGH_INSET if rough else WALL_INSET) + ACCENT_INSET * 0.5

static func pinned_slot(at: Array) -> Dictionary:
	var point := Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))
	var flat := Vector3(point.x, 0.0, point.z)
	return {"position": point, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}

static func built_across(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, side: int) -> bool:
	var facing_side: String = BakedRooms.SIDES[(side + 2) % 4]
	for neighbor: String in catalogue.layout.beside(room.id, side):
		if neighbor == room.id or int(neighbor) >= int(room.id):
			continue
		for other: String in overlay.room_props(catalogue, neighbor):
			if RoomProps.kind_of(other) == kind and RoomProps.side_of(other) == facing_side:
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
		if item["origin"] != "seeded" and RoomProps.kind_of(str(item["prop"])) == kind:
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
			var spec: Dictionary = under_roof(RoomProps.kinds().get(kind, {}), sky, RoomProps.appearance_of(name))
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
			var toward: String = "" if bool(spec.get("sided", false)) else RoomProps.side_of(name)
			var rng := RandomNumberGenerator.new()
			rng.seed = MapProps.slot_seed(key, item)
			var slot: Dictionary = spaced_slot(id, catalogue, overlay, null, sides, kind, spec, taken, rng, MapProps.slot_seed(key, item),
				-1, toward, memo)
			if slot.is_empty():
				continue
			var point: Vector3 = slot["position"]
			result.append(Vector2(point.x, point.z))
			taken.append_array(footprints(spec, slot))
	return result

static func scatter_kind(batch: Node) -> String:
	return String(batch.name).trim_prefix("Terrain_").trim_prefix(FeatureDressing.BATCH_PREFIX)

static func occupied(room: MapRoomView, scatter: bool = true) -> Array[Vector3]:
	var result: Array[Vector3] = CaveFormations.footprints(room) if scatter else ([] as Array[Vector3])
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if not scatter or batch == null or not bool(batch.get_meta("decorative", false)):
			continue
		if bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		if kind in GROUND_COVER_KINDS:
			continue
		var reach: float = 1.0
		if NatureKit.has(kind):
			reach = NatureKit.radius_of(kind)
		elif batch.name == "CavePillars":
			reach = 1.3
		var placements: Array = BatchPoses.of(batch)
		if placements.is_empty() and batch.multimesh != null:
			for i: int in range(batch.multimesh.instance_count):
				placements.append(batch.multimesh.get_instance_transform(i))
		for pose: Transform3D in placements.slice(0, int(batch.get_meta(DialRanks.BASE, placements.size()))):
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			if radius < GROUND_COVER:
				continue
			result.append(Vector3(pose.origin.x, pose.origin.z, radius))
	for group_name: String in ["Frontage", "TownProps"]:
		if not room.has_node(group_name):
			continue
		for child: Node in room.get_node(group_name).get_children():
			var standing := child as MeshInstance3D
			if standing == null or standing.mesh == null:
				continue
			var box: AABB = standing.transform * standing.mesh.get_aabb()
			result.append_array(rect_footprints(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))))
	result.append_array(RoomCliffs.cliff_taken(room))
	return result

static func on_named_side(slot: Dictionary, toward: String) -> bool:
	var direction: Vector3 = toward_direction(toward)
	if direction.is_zero_approx():
		return true
	var point: Vector3 = slot["position"]
	return Vector3(point.x, 0.0, point.z).normalized().dot(direction) > 0.6

static func clear_scatter(room: MapRoomView, circles: Array[Vector3]) -> void:
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not bool(batch.get_meta("decorative", false)) or bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		var reach: float = NatureKit.radius_of(kind) if NatureKit.has(kind) else 1.0
		var placements: Array = BatchPoses.of(batch)
		for i: int in range(placements.size()):
			var pose: Transform3D = placements[i]
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			if radius <= 0.0:
				continue
			for circle: Vector3 in circles:
				if Vector2(pose.origin.x, pose.origin.z).distance_to(Vector2(circle.x, circle.y)) < radius + circle.z:
					placements[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), pose.origin)
					if batch.multimesh != null and i < batch.multimesh.instance_count:
						batch.multimesh.set_instance_transform(i, placements[i])
					if NatureKit.is_tree(kind): WoodCrowns.drop_on(room, pose.origin)
					break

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

static func footprints(spec: Dictionary, slot: Dictionary) -> Array[Vector3]:
	var point: Vector3 = slot["position"]
	var radius: float = float(spec.get("footprint", 0.5))
	var result: Array[Vector3] = []
	if radius <= 0.0:
		return result
	var length: float = float(spec.get("length", 0.0))
	if length > radius * 2.0:
		var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
		var reach: float = length * 0.5 - radius
		var steps: int = ceili(reach * 2.0 / radius)
		for i: int in range(steps + 1):
			var centre: Vector3 = point + ahead * (-reach + reach * 2.0 * i / steps)
			result.append(Vector3(centre.x, centre.z, radius))
		return result
	if str(spec.get("place", "edge")) != "wall" or radius <= WALL_DEPTH:
		result.append(Vector3(point.x, point.z, radius))
		return result
	var along: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.RIGHT
	var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
	var rows: int = maxi(1, ceili(float(spec.get("depth", 0.0)) / (WALL_DEPTH * 2.0)))
	for row: int in range(rows):
		var offset: float = -radius + WALL_DEPTH
		while offset <= radius - WALL_DEPTH + 0.001:
			var centre: Vector3 = point + along * offset + ahead * (row * WALL_DEPTH * 2.0)
			result.append(Vector3(centre.x, centre.z, WALL_DEPTH))
			offset += WALL_DEPTH * 2.0
	return result

static func unoccupied(point: Vector3, radius: float, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if Vector2(point.x, point.z).distance_to(Vector2(other.x, other.y)) < radius + other.z + MARGIN:
			return false
	return true

static func in_stairwell(room: MapRoomView, point: Vector3, radius: float) -> bool:
	return room != null and RoomExits.in_stairwell(room, point, radius)

static func usable(room: MapRoomView, candidate: Dictionary, spec: Dictionary, taken: Array[Vector3]) -> bool:
	var circles: Array[Vector3] = footprints(spec, candidate)
	if circles.is_empty():
		return true
	var lane_ok: bool = bool(candidate.get("lane_ok", false))
	var area: ActiveArea = RoomArea.dressing_of(room)
	for circle: Vector3 in circles:
		var point := Vector3(circle.x, 0.0, circle.y)
		var half: float = Grid.SIZE / 2
		if absf(point.x) + circle.z > half or absf(point.z) + circle.z > half or CaveRoomField.in_rock(room, point, circle.z):
			return false
		if not lane_ok and not area.indoor and not area.keeps_clear(point, circle.z):
			return false
		if in_stairwell(room, point, circle.z):
			return false
		if spec.has("length") and not MapTerrain.fits_road(room, point, circle.z):
			return false
		if not unoccupied(point, circle.z, taken):
			return false
	return true

static func facing(direction: Vector3) -> float:
	return atan2(direction.x, direction.z)

static func find_slot(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], rng: RandomNumberGenerator, side: int = -1, toward: String = "", walled: bool = false) -> Dictionary:
	var place: String = str(spec.get("place", "edge"))
	if place == "center":
		var middle: Variant = moved_slot(room, "center")
		return {"position": middle if middle != null else Vector3.ZERO, "yaw": 0.0, "side": -1}
	if place == "span":
		return span_slot(room, side)
	if side >= 0 and bool(sides[side]["opening"]):
		return portal_slot(room, side)
	var candidates: Array[Dictionary] = []
	var radius: float = float(spec.get("footprint", 0.5))
	var half: float = Grid.SIZE / 2
	match place:
		"wall":
			candidates = wall_slots(room, sides, rng, bool(spec.get("closed_only", false)))
		"quadrant", "middle":
			candidates = PropMiddle.slots(room, sides, radius, place, rng)
		"corner":
			candidates = quadrant_slots(rng, minf(CORNER, half - radius - 0.2), room, "corner")
		"approach":
			candidates = approach_slots(sides, rng)
			candidates.append_array(quadrant_slots(rng, minf(CORNER, half - radius - 0.2), room, "corner"))
		_:
			if spec.has("length"):
				candidates = long_slots(rng, float(spec["length"]), radius)
			else:
				candidates = edge_slots(rng)
	if not toward_direction(toward).is_zero_approx():
		var preferred: Array[Dictionary] = toward_slots(room, sides, toward, place, radius, rng)
		preferred.append_array(nearest_first(candidates, toward_direction(toward)))
		candidates = preferred
	var hung: bool = hangs(spec)
	var deck: Dictionary = span_slot(room) if room != null and room.bridge and room.deck_front.is_empty() else {}
	for candidate: Dictionary in candidates:
		if hung and not clear_of_opening(room, sides, candidate, radius):
			continue
		if not deck.is_empty() and not on_deck(room, deck, candidate, radius):
			continue
		if place == "wall" and way_through(room, int(candidate.get("side", -1))):
			continue
		if walled and not MapProps.walled_slot(room, candidate):
			continue
		if usable(room, candidate, spec, taken):
			return candidate
	if place == "corner" and bool(spec.get("between_trees", false)):
		var trunks: Array[Vector3] = []
		for circle: Vector3 in taken:
			trunks.append(Vector3(circle.x, circle.y, circle.z * TerrainDressing.TRUNK_SHARE if circle.z > CROWN else circle.z))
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
const OPENING_HALF: float = 2.2
const WIDE_OPENING_HALF: float = 4.2
const HANG_GAP: float = 0.05
const MOUNT_IRON := Color(0.2, 0.23, 0.25)

static func hangs(spec: Dictionary) -> bool:
	if str(spec.get("place", "edge")) != "wall":
		return false
	for piece: Variant in spec.get("pieces", []):
		if piece is Dictionary and (piece as Dictionary).has("hang"):
			return true
	for look: Variant in (spec.get("appearances", {}) as Dictionary).values():
		if look is Dictionary and (look as Dictionary).has("hang"):
			return true
	return false

static func model_hangs(model: String) -> bool:
	return bool(NatureKit.entry_of(model).get("hangs", false))

static func hang_top(wanted: float) -> float:
	return minf(wanted, minf(HANG_HIGHEST, MapRoof.BASE - MapRoof.CLEARANCE))

static func clear_of_opening(room: MapRoomView, sides: Array[Dictionary], slot: Dictionary, radius: float) -> bool:
	var side: int = int(slot.get("side", -1))
	if side < 0 or side >= sides.size() or not bool(sides[side]["opening"]):
		return true
	var normal: Vector3 = room.normals[side] if room != null and side < room.normals.size() else Vector3.ZERO
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var wide: bool = room != null and side < room.wide_sides.size() and room.wide_sides[side]
	return absf((slot["position"] as Vector3).dot(tangent)) - radius >= (WIDE_OPENING_HALF if wide else OPENING_HALF)

static func under_roof(spec: Dictionary, sky: String, appearance: String = "") -> Dictionary:
	if sky == BakedRooms.OPEN or not spec.get("indoor") is Dictionary:
		return spec
	var inside: Dictionary = spec["indoor"]
	if not appearance.is_empty() and (spec.get("appearances", {}) as Dictionary).has(appearance) \
			and not (inside.get("appearances", {}) as Dictionary).has(appearance):
		return spec
	var result: Dictionary = spec.duplicate()
	result.erase("indoor")
	result.merge(inside, true)
	return result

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
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var direction: Vector3 = toward_direction(toward)
	var half: float = Grid.SIZE / 2
	var corner: bool = absf(direction.x) > 0.01 and absf(direction.z) > 0.01
	var reach: float = quadrant_reach(radius) if place == "quadrant" else minf(CORNER, half - radius - 0.2)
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
			or CaveRule.applies_to(room.terrain)
		var inset: float = ROUGH_INSET if rough or place != "wall" else WALL_INSET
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
	return {"position": Vector3.ZERO, "yaw": yaw, "side": side, "lane_ok": true, "openings": deck_openings(room, yaw)}

static func on_deck(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float) -> bool:
	var width: float = ObjectBridges.DECK_WIDTH
	var at: Vector3 = Basis(Vector3.UP, -float(deck["yaw"])) * (candidate["position"] as Vector3)
	var point := Vector2(at.x, at.z)
	var half: float = width / 2.0
	var length: float = ObjectBridges.DECK_LENGTH / 2.0
	var arms: Array[Rect2] = [Rect2(-length, -half, 2.0 * length, width)]
	var turn: int = int(deck.get("turn", 0))
	if turn != 0:
		arms = [Rect2(-length, -half, length + half, width),
			Rect2(-half, half if turn > 0 else -length, width, length - half)]
	for arm: Rect2 in arms:
		var inner: Rect2 = arm.grow(-radius)
		if inner.size.x > 0.0 and inner.size.y > 0.0 and inner.has_point(point):
			return true
	return false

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
	var basis := Basis(Vector3.UP, WayShape.exit_turn("down", anchor))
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
		closed_only: bool = false) -> Array[Dictionary]:
	var order: Array[int] = [0, 1, 2, 3]
	shuffle(order, rng)
	var closed: Array[Dictionary] = []
	var doored: Array[Dictionary] = []
	for side: int in order:
		var boundary: Dictionary = sides[side]
		if boundary["kind"] == "none":
			continue
		var normal: Vector3 = room.normals[side]
		var rough: bool = boundary["kind"] != "stone" or not room.cave_sides[side].is_empty() or CaveRule.applies_to(room.terrain)
		var inset: float = ROUGH_INSET if rough else WALL_INSET
		var offsets: Array[float] = WALL_SLOTS.duplicate()
		shuffle(offsets, rng)
		if not bool(boundary["opening"]):
			offsets.push_front(0.0)
		for offset: float in offsets:
			var slot: Dictionary = wall_slot(room, normal, offset, inset, {"side": side, "lane_ok": offset == 0.0})
			if slot.is_empty():
				continue
			if bool(boundary["opening"]):
				doored.append(slot)
			else:
				closed.append(slot)
	if not closed_only:
		closed.append_array(doored)
	return closed

static func wall_slot(room: MapRoomView, normal: Vector3, offset: float, inset: float, more: Dictionary = {},
		keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var slot: Dictionary = {"position": normal * (Grid.SIZE / 2 - inset) + tangent * offset, "yaw": facing(-normal)}
	slot.merge(more, true)
	return CaveRoomField.on_wall(room, tangent * offset, normal, slot, keep)

static func quadrant_slots(rng: RandomNumberGenerator, reach: float, room: MapRoomView = null,
		family: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for x: float in [-reach, reach]:
		for z: float in [-reach, reach]:
			var point := Vector3(x, 0.0, z)
			var slot: Dictionary = {"position": point, "yaw": facing(-point), "side": -1}
			if room != null and not family.is_empty():
				var moved: Variant = moved_slot(room, "%s:%s%s" % [family, "n" if z < 0.0 else "s", "w" if x < 0.0 else "e"])
				if moved != null:
					var flat := Vector3((moved as Vector3).x, 0.0, (moved as Vector3).z)
					slot = {"position": moved, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}
			result.append(slot)
	shuffle(result, rng)
	return result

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

static func moved_slot(room: MapRoomView, name: String) -> Variant:
	var anchor: Dictionary = room.anchors.get("slot:" + name, {})
	return WayShape.point(anchor) if bool(anchor.get("by_hand", false)) else null

static func approach_slots(sides: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: int in range(4):
		if not bool(sides[side]["opening"]):
			continue
		var normal: Vector3 = BakedRooms.OFFSETS[side]
		normal = Vector3(normal.x, 0.0, -normal.y)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for aside: float in [-APPROACH_ASIDE, APPROACH_ASIDE]:
			var point: Vector3 = normal * APPROACH + tangent * aside
			result.append({"position": point, "yaw": facing(-point), "side": side})
	shuffle(result, rng)
	return result

static func edge_slots(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i: int in range(EDGE_TRIES):
		var along: float = rng.randf_range(-EDGE_FAR, EDGE_FAR)
		var out: float = rng.randf_range(EDGE_NEAR, EDGE_FAR) * (1.0 if rng.randf() < 0.5 else -1.0)
		var point := Vector3(out, 0.0, along) if rng.randf() < 0.5 else Vector3(along, 0.0, out)
		result.append({"position": point, "yaw": rng.randf_range(0.0, TAU), "side": -1})
	return result

static func long_slots(rng: RandomNumberGenerator, length: float, radius: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2
	var near_along: float = ActiveArea.WAY_HALF + length * 0.5
	var far_along: float = maxf(near_along, half - length * 0.5 - 0.3)
	var near_out: float = ActiveArea.WAY_HALF + radius + 0.1
	var far_out: float = maxf(near_out, half - radius - 0.3)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var along: float = rng.randf_range(near_along, far_along)
			var out: float = rng.randf_range(near_out, far_out)
			var turn: float = PI if rng.randf() < 0.5 else 0.0
			result.append({"position": Vector3(sx * out, 0.0, sz * along), "yaw": turn, "side": -1})
			result.append({"position": Vector3(sx * along, 0.0, sz * out), "yaw": PI / 2 + turn, "side": -1})
	shuffle(result, rng)
	return result

const AFLOAT_TERRAINS: Array[String] = ["WATER", "RAPIDS", "SHALLOW"]
const BANK: float = 3.0
const MOORED_OUT: float = 3.1

static func water_slot(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var length: float = float(spec.get("length", 0.0))
	var radius: float = float(spec.get("footprint", 0.5))
	var half: float = Grid.SIZE / 2
	var kinds: Vector4 = BakedRooms.vector(catalogue, room.id, "water_kinds")
	var terrain: String = catalogue.field(room.id, "terrain", "")
	if terrain in AFLOAT_TERRAINS and room.deck_front.is_empty():
		var level: float = water_of(layout, room.id) - layout.ground.room_floor(room.id)
		var banked: bool = terrain != "SHALLOW"
		var candidates: Array[Dictionary] = []
		for draw: int in range(4):
			candidates.append_array(long_slots(rng, length, radius))
		for candidate: Dictionary in candidates:
			if not usable(room, candidate, spec, taken) or (banked and ashore(room, catalogue, spec, candidate, kinds)):
				continue
			var at: Vector3 = candidate["position"]
			candidate["position"] = Vector3(at.x, level + GroundHeight.in_room(room, at), at.z)
			candidate["afloat"] = room.id
			return candidate
	var found: Array[Dictionary] = moorings(catalogue, room.id)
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
	return {"position": Vector3(point.x, float(choice[0]["level"]), point.z), "yaw": yaw, "side": -1,
		"afloat": str(choice[0]["across"])}

static func moorings(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var own_cell: Vector3i = layout.cell_of(id)
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	var result: Array[Dictionary] = []
	for side: int in range(4):
		var across: String = ""
		var rank: int = 2
		for other: Variant in layout.beside(id, side):
			var terrain: String = catalogue.field(str(other), "terrain", "")
			if terrain in AFLOAT_TERRAINS and (across.is_empty() or terrain != "SHALLOW"):
				across = str(other)
				rank = 1 if terrain == "SHALLOW" else 0
		if not across.is_empty():
			var level: float = RectIndex.units(layout.cell_of(across)).y + water_of(layout, across) - own
			result.append({"side": side, "rank": rank, "level": level, "across": across})
			continue
		var cell: Vector3i = own_cell + Grid.OFFSETS[side]
		if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not layout.beside(id, side).is_empty() \
				or not layout.cell_free(MapLayout.WORLD, cell) or not LandClasses.is_boat_water(LayoutLand.land_kind(layout, cell)):
			continue
		result.append({"side": side, "rank": 2, "level": layout.ground.at_cell(cell) - own, "across": ""})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	return result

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

static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
