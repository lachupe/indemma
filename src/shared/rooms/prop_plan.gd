extends RefCounted

const INTO_ROOM: Dictionary = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
const OUTWARD: Dictionary = {"north": Vector3(0, 0, -1), "east": Vector3(1, 0, 0), "south": Vector3(0, 0, 1), "west": Vector3(-1, 0, 0)}
const CORNERS: Array[String] = ["slot:corner:nw", "slot:corner:ne", "slot:corner:sw", "slot:corner:se"]
const APPROACH: float = 6.3
const APPROACH_ASIDE: float = 3.2

const QUADRANT: float = RoomSpots.QUADRANT
static func quadrant_reach(radius: float) -> float: return maxf(QUADRANT, (ActiveArea.RADIUS + radius + 0.05) / sqrt(2.0))
const EDGE_NEAR: float = 3.6
const EDGE_FAR: float = 6.5
const WALL_INSET: float = 0.75
const ROUGH_INSET: float = 1.5
const WALL_FACE: float = 0.5
const UNIT_FACES: Array[float] = [Grid.SIZE / 2 - WALL_FACE, Grid.SIZE / 2 - WALL_FACE, Grid.SIZE / 2 - WALL_FACE, Grid.SIZE / 2 - WALL_FACE]
const NO_BACKS: Array[float] = [0.0, 0.0, 0.0, 0.0]
const OPENING_HALF: float = 2.2
const WALL_SLOTS: Array[float] = [-5.6, -3.6, 3.6, 5.6]
const MARGIN: float = 0.15
const COURSE_TOUCH: float = 0.3
const COURSE_MESHES: Array[String] = ["thicket", "rock", "fence", "block", "stone", "tuft", "reed", "scree"]
const FENCE_MESHES: Array[String] = ["fence"]
const MADE: Array[String] = ["built", "carved"]
const WALL_DEPTH: float = 0.6
const EDGE_TRIES: int = 24

static func anchor_key(line: Dictionary) -> Array:
	return [line["anchor"], line.get("at"), line.get("side"), line.get("along"), line.get("off"), line.get("up"), line.get("facing")]

static func anchored(line: Dictionary) -> Dictionary:
	var half: float = Grid.SIZE / 2.0
	var facing: float = float(line.get("facing", 0.0))
	match str(line.get("anchor", "")):
		"wall":
			var side: String = str(line["side"])
			var outward: Vector3 = OUTWARD[side]
			var run: float = -half + clampf(float(line["along"]), 0.0, 1.0) * Grid.SIZE
			var on_line := Vector3(run, 0.0, outward.z * half) if side in ["north", "south"] else Vector3(outward.x * half, 0.0, run)
			var position: Vector3 = on_line - outward * float(line["off"]) + Vector3.UP * float(line["up"])
			return {"position": position, "yaw": Compass.yaw_of(float(INTO_ROOM[side]) + facing), "hung": true, "side": Grid.SIDES.find(side)}
		"floor":
			var at: Array = line["at"]
			return {"position": Vector3(float(at[0]), 0.0, -float(at[1])), "yaw": Compass.yaw_of(facing), "hung": false, "side": -1}
	push_error("A prop requires a floor or wall anchor")
	return {}

static func pinned(plan: Dictionary, item: Dictionary) -> Dictionary:
	var saved: Dictionary = plan.get(item["id"], {})
	if saved.get("at") == item["at"]:
		return (saved["slot"] as Dictionary).duplicate()
	return pinned_slot(item["at"])

static func corner_reach(radius: float) -> float:
	return minf(RoomSpots.CORNER, Grid.SIZE / 2 - radius - 0.2)

static func ordered(openings: int, reach: float, anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if openings >= 0:
		slots = approach_slots(openings, rng)
	slots.append_array(quadrant_slots(rng, reach, anchors, "corner"))
	return slots

static func spaced(item: Dictionary) -> bool:
	return float(PropNames.kind_value(PropNames.kind_of(str(item["prop"])), "spacing", 0.0)) > 0.0

static func spaced_first(items: Array[Dictionary]) -> Array[Dictionary]:
	var first: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for item: Dictionary in items:
		(first if spaced(item) else rest).append(item)
	first.append_array(rest)
	return first

static func slot_seed(key: String, item: Dictionary) -> int:
	return ("%s:props-v2:%s" % [key, item.get("place_key", item["id"])]).hash()

static func pinned_slot(at: Array) -> Dictionary:
	var point := Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))
	var flat := Vector3(point.x, 0.0, point.z)
	return {"position": point, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}

static func facing(direction: Vector3) -> float:
	return atan2(direction.x, direction.z)

static func quadrant_slots(rng: RandomNumberGenerator, reach: float, anchors: Dictionary,
		family: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for x: float in [-reach, reach]:
		for z: float in [-reach, reach]:
			var point := Vector3(x, 0.0, z)
			var slot: Dictionary = {"position": point, "yaw": facing(-point), "side": -1}
			if not anchors.is_empty() and not family.is_empty():
				var moved: Variant = moved_slot(anchors, "%s:%s%s" % [family, "n" if z < 0.0 else "s", "w" if x < 0.0 else "e"])
				if moved != null:
					var flat := Vector3((moved as Vector3).x, 0.0, (moved as Vector3).z)
					slot = {"position": moved, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}
			result.append(slot)
	shuffle(result, rng)
	return result

static func moved_slot(anchors: Dictionary, name: String) -> Variant:
	var anchor: Dictionary = anchors.get("slot:" + name, {})
	return WayShape.point(anchor) if bool(anchor.get("by_hand", false)) else null

static func approach_slots(openings: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: int in range(4):
		if (openings & (1 << side)) == 0:
			continue
		var normal: Vector3 = BakedRooms.OFFSETS[side]
		normal = Vector3(normal.x, 0.0, -normal.y)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for aside: float in [-APPROACH_ASIDE, APPROACH_ASIDE]:
			var point: Vector3 = normal * APPROACH + tangent * aside
			result.append({"position": point, "yaw": facing(-point), "side": side})
	shuffle(result, rng)
	return result

static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap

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
	return occupied_by(point, radius, taken) < 0

static func occupied_by(point: Vector3, radius: float, taken: Array[Vector3]) -> int:
	for index: int in range(taken.size()):
		var other: Vector3 = taken[index]
		if Vector2(point.x, point.z).distance_to(Vector2(other.x, other.y)) < radius + other.z + MARGIN:
			return index
	return -1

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

static func wall_order(normals: Array[Vector3], rough_sides: int, sides: Array[Dictionary], rng: RandomNumberGenerator,
		closed_only: bool, surface: Callable = Callable(), backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	var order: Array[int] = [0, 1, 2, 3]
	shuffle(order, rng)
	var closed: Array[Dictionary] = []
	var doored: Array[Dictionary] = []
	for side: int in order:
		var boundary: Dictionary = sides[side]
		if boundary["kind"] == "none":
			continue
		var normal: Vector3 = normals[side]
		var rough: bool = boundary["kind"] != "stone" or (rough_sides & (1 << side)) != 0
		var inset: float = ROUGH_INSET if rough else maxf(WALL_INSET, backs[side])
		var offsets: Array[float] = WALL_SLOTS.duplicate()
		shuffle(offsets, rng)
		if not bool(boundary["opening"]):
			offsets.push_front(0.0)
		for offset: float in offsets:
			var more: Dictionary = {"side": side, "lane_ok": offset == 0.0}
			var slot: Dictionary = surface.call(normal, offset, inset, more) if surface.is_valid() else flat_wall(normal, offset, inset, more)
			if slot.is_empty():
				continue
			if bool(boundary["opening"]):
				doored.append(slot)
			else:
				closed.append(slot)
	if not closed_only:
		closed.append_array(doored)
	return closed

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

static func wall_faces(layout: MapLayout, id: String) -> Array[float]:
	var size: Vector2 = layout.rect_of(id).size
	var deep: float = WALL_FACE * MapLayout.room_scale(layout, id)
	var faces: Array[float] = []
	for side: int in range(4):
		faces.append(Grid.SIZE / 2 - deep / (size.x if side % 2 == 0 else size.y))
	return faces

static func wall_backs(spec: Dictionary, faces: Array[float]) -> Array[float]:
	if str(spec.get("place", "edge")) != "wall" or hangs(spec):
		return NO_BACKS
	var radius: float = float(spec.get("footprint", 0.5))
	var backs: Array[float] = []
	for face: float in faces:
		backs.append(Grid.SIZE / 2 - face + radius)
	return backs

static func beside_opening(sides: Array[Dictionary], slot: Dictionary, normal: Vector3, radius: float, half: float = OPENING_HALF) -> bool:
	var side: int = int(slot.get("side", -1))
	if side < 0 or side >= sides.size() or not bool(sides[side]["opening"]):
		return true
	return absf((slot["position"] as Vector3).dot(Vector3(-normal.z, 0.0, normal.x))) - radius >= half

static func flat_wall(normal: Vector3, offset: float, inset: float, more: Dictionary) -> Dictionary:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var slot: Dictionary = {"position": normal * (Grid.SIZE / 2 - inset) + tangent * offset, "yaw": facing(-normal)}
	slot.merge(more, true)
	return slot

static func openings_of(sides: Array[Dictionary]) -> int:
	var mask: int = 0
	for side: int in range(4):
		if bool(sides[side]["opening"]):
			mask |= 1 << side
	return mask

static func boundaries(sides: Array[Dictionary]) -> int:
	var mask: int = openings_of(sides)
	for side: int in range(4):
		if sides[side]["kind"] != "none":
			mask |= 1 << (side + (4 if sides[side]["kind"] == "stone" else 8))
	return mask

static func surface_key(place: String, sides: Array[Dictionary]) -> int:
	if place == "approach":
		return openings_of(sides)
	return boundaries(sides) if place == "wall" or place in NamedTrees.PLACES else 0

static func floor_order(place: String, spec: Dictionary, radius: float, sides: Array[Dictionary],
		anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	match place:
		"corner", "approach":
			return ordered(openings_of(sides) if place == "approach" else -1, corner_reach(radius), anchors, rng)
		"quadrant":
			return quadrant_slots(rng, quadrant_reach(radius), anchors, "quadrant")
		_:
			if spec.has("length"):
				return long_slots(rng, float(spec["length"]), radius)
			return edge_slots(rng)

static func area_key(area: ActiveArea) -> Array:
	return [area.indoor, area.stand, area.reach, area.play_scale, area.ways, area.zone, area.swings]

static func made(item: Dictionary) -> bool:
	return str(item.get("make", "")) in MADE

static func drawn_stretch(layout: MapLayout, id: String) -> Vector2:
	var relief: float = maxf(layout.ground.relief_scale(id), 0.01) if layout.ground != null else 1.0
	return layout.rect_of(id).size * relief

static func course_tiles(layout: MapLayout, id: String, size: float) -> PackedStringArray:
	var keys := PackedStringArray()
	var centre: Vector2 = layout.rect_of(id).get_center() * Grid.SIZE
	var reach: Vector2 = drawn_stretch(layout, id) * Grid.SIZE / 2 + Vector2.ONE * Grid.SIZE
	var low := Vector2i(((centre - reach) / size).floor())
	var high := Vector2i(((centre + reach) / size).floor())
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			keys.append("%s|%d|%d|%d" % [layout.frame_of(id), layout.storey_of(id), x, y])
	return keys

static func course_circle(at: Vector2, radius: float, centre: Vector2, drawn: Vector2) -> Vector3:
	return Vector3((at.x - centre.x) / drawn.x, -(at.y - centre.y) / drawn.y, radius / sqrt(drawn.x * drawn.y))

static func course_circles(courses: Dictionary, layout: MapLayout, id: String, solid: bool) -> Array[Vector3]:
	var circles: Array[Vector3] = []
	var centre: Vector2 = layout.rect_of(id).get_center() * Grid.SIZE
	var drawn: Vector2 = drawn_stretch(layout, id)
	var tiles: Dictionary = courses["tiles"]
	for key: String in course_tiles(layout, id, courses["size"]):
		var rows: Dictionary = tiles.get(key, {})
		for mesh: String in COURSE_MESHES if solid else FENCE_MESHES:
			if not rows.has(mesh):
				continue
			var numbers: PackedFloat32Array = (rows[mesh] as PackedByteArray).to_float32_array()
			for i: int in range(0, numbers.size(), 3):
				var circle: Vector3 = course_circle(Vector2(numbers[i], numbers[i + 1]), numbers[i + 2], centre, drawn)
				if maxf(absf(circle.x), absf(circle.y)) - circle.z < Grid.SIZE / 2:
					circles.append(circle)
	return circles

static func course_depth(point: Vector3, course: Array[Vector3]) -> float:
	var deepest: float = 0.0
	for piece: Vector3 in course:
		deepest = maxf(deepest, piece.z - COURSE_TOUCH - Vector2(point.x, point.z).distance_to(Vector2(piece.x, piece.y)))
	return deepest

static func placement(spec: Dictionary, sides: Array[Dictionary], area: ActiveArea, taken: Array[Vector3],
		rng: RandomNumberGenerator, faces: Array[float] = UNIT_FACES, course: Array[Vector3] = []) -> Dictionary:
	var place: String = str(spec.get("place", "edge"))
	var radius: float = float(spec.get("footprint", 0.5))
	var choices: Array[Dictionary] = []
	var unchecked: bool = place == NamedTrees.MIDDLE
	if place in NamedTrees.PLACES:
		choices = NamedTrees.slots(place, spec, area, sides, rng, not unchecked)
	elif place == "wall":
		choices = wall_order(ActiveArea.SIDE_NORMALS, 0, sides, rng, bool(spec.get("closed_only", false)), Callable(), wall_backs(spec, faces))
	else:
		choices = floor_order(place, spec, radius, sides, {}, rng)
	var blocked: Array[Vector3] = []
	var lane: bool = place in NamedTrees.PLACES
	var standing: bool = not course.is_empty() and not hangs(spec)
	var least: Dictionary = {}
	var least_depth: float = INF
	for slot: Dictionary in choices:
		if unchecked and not NamedTrees.stands_clear(area, sides, slot["position"], radius):
			continue
		if place == "wall" and not beside_opening(sides, slot, ActiveArea.SIDE_NORMALS[int(slot["side"])], radius):
			continue
		var allowed: bool = true
		var inside: float = 0.0
		for circle: Vector3 in footprints(spec, slot):
			var point := Vector3(circle.x, 0.0, circle.y)
			if not fits_floor(point, circle.z):
				allowed = false
				break
			if standing:
				inside = maxf(inside, course_depth(point, course))
			if not clear_lane(area, point, circle.z, bool(slot.get("lane_ok", false))):
				lane = true
				allowed = false
				break
			var blocker: int = occupied_by(point, circle.z, taken)
			if blocker >= 0:
				if not taken[blocker] in blocked:
					blocked.append(taken[blocker])
				allowed = false
				break
		if allowed:
			var record: Dictionary = {"place": place, "radius": radius, "length": spec.get("length"), "depth": float(spec.get("depth", 0.0)),
				"closed": bool(spec.get("closed_only", false)), "surface": surface_key(place, sides), "slot": slot, "end": rng.state}
			if lane:
				record["area"] = area_key(area)
			if not blocked.is_empty():
				record["blocked"] = blocked
			if inside > 0.0:
				if inside < least_depth:
					least = record
					least_depth = inside
				continue
			return record
	return least

static func fits_floor(point: Vector3, radius: float) -> bool:
	var half: float = Grid.SIZE / 2
	return absf(point.x) + radius <= half and absf(point.z) + radius <= half

static func clear_lane(area: ActiveArea, point: Vector3, radius: float, lane_ok: bool) -> bool:
	return area.clears_swing(point, radius) and (area.indoor or lane_ok or (area.keeps_clear(point, radius) and not area.on_doorstep(point, radius)))
