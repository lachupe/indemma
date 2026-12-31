extends RefCounted
const LapSpy_prop_plan = preload("res://tools/lap_spy.gd")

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
const WALL_DEPTH: float = 0.6
const EDGE_TRIES: int = 24

static func anchor_key(line: Dictionary) -> Array:
	LapSpy_prop_plan.lap("prop_plan:25")
	return [line["anchor"], line.get("at"), line.get("side"), line.get("along"), line.get("off"), line.get("up"), line.get("facing")]

static func anchored(line: Dictionary) -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:28")
	var half: float = Grid.SIZE / 2.0
	LapSpy_prop_plan.lap("prop_plan:29")
	var facing: float = float(line.get("facing", 0.0))
	LapSpy_prop_plan.lap("prop_plan:30")
	match str(line.get("anchor", "")):
		"wall":
			LapSpy_prop_plan.lap("prop_plan:32")
			var side: String = str(line["side"])
			LapSpy_prop_plan.lap("prop_plan:33")
			var outward: Vector3 = OUTWARD[side]
			LapSpy_prop_plan.lap("prop_plan:34")
			var run: float = -half + clampf(float(line["along"]), 0.0, 1.0) * Grid.SIZE
			LapSpy_prop_plan.lap("prop_plan:35")
			var on_line := Vector3(run, 0.0, outward.z * half) if side in ["north", "south"] else Vector3(outward.x * half, 0.0, run)
			LapSpy_prop_plan.lap("prop_plan:36")
			var position: Vector3 = on_line - outward * float(line["off"]) + Vector3.UP * float(line["up"])
			LapSpy_prop_plan.lap("prop_plan:37")
			return {"position": position, "yaw": Compass.yaw_of(float(INTO_ROOM[side]) + facing), "hung": true, "side": Grid.SIDES.find(side)}
		"floor":
			LapSpy_prop_plan.lap("prop_plan:39")
			var at: Array = line["at"]
			LapSpy_prop_plan.lap("prop_plan:40")
			return {"position": Vector3(float(at[0]), 0.0, -float(at[1])), "yaw": Compass.yaw_of(facing), "hung": false, "side": -1}
	LapSpy_prop_plan.lap("prop_plan:41")
	push_error("A prop requires a floor or wall anchor")
	LapSpy_prop_plan.lap("prop_plan:42")
	return {}

static func pinned(plan: Dictionary, item: Dictionary) -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:45")
	var saved: Dictionary = plan.get(item["id"], {})
	LapSpy_prop_plan.lap("prop_plan:46")
	if saved.get("at") == item["at"]:
		LapSpy_prop_plan.lap("prop_plan:47")
		return (saved["slot"] as Dictionary).duplicate()
	LapSpy_prop_plan.lap("prop_plan:48")
	return pinned_slot(item["at"])

static func corner_reach(radius: float) -> float:
	LapSpy_prop_plan.lap("prop_plan:51")
	return minf(RoomSpots.CORNER, Grid.SIZE / 2 - radius - 0.2)

static func ordered(openings: int, reach: float, anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:54")
	var slots: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:55")
	if openings >= 0:
		LapSpy_prop_plan.lap("prop_plan:56")
		slots = approach_slots(openings, rng)
	LapSpy_prop_plan.lap("prop_plan:57")
	slots.append_array(quadrant_slots(rng, reach, anchors, "corner"))
	LapSpy_prop_plan.lap("prop_plan:58")
	return slots

static func spaced(item: Dictionary) -> bool:
	LapSpy_prop_plan.lap("prop_plan:61")
	return float(PropNames.kind_value(PropNames.kind_of(str(item["prop"])), "spacing", 0.0)) > 0.0

static func spaced_first(items: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:64")
	var first: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:65")
	var rest: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:66")
	for item: Dictionary in items:
		LapSpy_prop_plan.lap("prop_plan:67")
		(first if spaced(item) else rest).append(item)
	LapSpy_prop_plan.lap("prop_plan:68")
	first.append_array(rest)
	LapSpy_prop_plan.lap("prop_plan:69")
	return first

static func slot_seed(key: String, item: Dictionary) -> int:
	LapSpy_prop_plan.lap("prop_plan:72")
	return ("%s:props-v2:%s" % [key, item.get("place_key", item["id"])]).hash()

static func pinned_slot(at: Array) -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:75")
	var point := Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))
	LapSpy_prop_plan.lap("prop_plan:76")
	var flat := Vector3(point.x, 0.0, point.z)
	LapSpy_prop_plan.lap("prop_plan:77")
	return {"position": point, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}

static func facing(direction: Vector3) -> float:
	LapSpy_prop_plan.lap("prop_plan:80")
	return atan2(direction.x, direction.z)

static func quadrant_slots(rng: RandomNumberGenerator, reach: float, anchors: Dictionary,
		family: String = "") -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:84")
	var result: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:85")
	for x: float in [-reach, reach]:
		LapSpy_prop_plan.lap("prop_plan:86")
		for z: float in [-reach, reach]:
			LapSpy_prop_plan.lap("prop_plan:87")
			var point := Vector3(x, 0.0, z)
			LapSpy_prop_plan.lap("prop_plan:88")
			var slot: Dictionary = {"position": point, "yaw": facing(-point), "side": -1}
			LapSpy_prop_plan.lap("prop_plan:89")
			if not anchors.is_empty() and not family.is_empty():
				LapSpy_prop_plan.lap("prop_plan:90")
				var moved: Variant = moved_slot(anchors, "%s:%s%s" % [family, "n" if z < 0.0 else "s", "w" if x < 0.0 else "e"])
				LapSpy_prop_plan.lap("prop_plan:91")
				if moved != null:
					LapSpy_prop_plan.lap("prop_plan:92")
					var flat := Vector3((moved as Vector3).x, 0.0, (moved as Vector3).z)
					LapSpy_prop_plan.lap("prop_plan:93")
					slot = {"position": moved, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}
			LapSpy_prop_plan.lap("prop_plan:94")
			result.append(slot)
	LapSpy_prop_plan.lap("prop_plan:95")
	shuffle(result, rng)
	LapSpy_prop_plan.lap("prop_plan:96")
	return result

static func moved_slot(anchors: Dictionary, name: String) -> Variant:
	LapSpy_prop_plan.lap("prop_plan:99")
	var anchor: Dictionary = anchors.get("slot:" + name, {})
	LapSpy_prop_plan.lap("prop_plan:100")
	return WayShape.point(anchor) if bool(anchor.get("by_hand", false)) else null

static func approach_slots(openings: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:103")
	var result: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:104")
	for side: int in range(4):
		LapSpy_prop_plan.lap("prop_plan:105")
		if (openings & (1 << side)) == 0:
			LapSpy_prop_plan.lap("prop_plan:106")
			continue
		LapSpy_prop_plan.lap("prop_plan:107")
		var normal: Vector3 = BakedRooms.OFFSETS[side]
		LapSpy_prop_plan.lap("prop_plan:108")
		normal = Vector3(normal.x, 0.0, -normal.y)
		LapSpy_prop_plan.lap("prop_plan:109")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_prop_plan.lap("prop_plan:110")
		for aside: float in [-APPROACH_ASIDE, APPROACH_ASIDE]:
			LapSpy_prop_plan.lap("prop_plan:111")
			var point: Vector3 = normal * APPROACH + tangent * aside
			LapSpy_prop_plan.lap("prop_plan:112")
			result.append({"position": point, "yaw": facing(-point), "side": side})
	LapSpy_prop_plan.lap("prop_plan:113")
	shuffle(result, rng)
	LapSpy_prop_plan.lap("prop_plan:114")
	return result

static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	LapSpy_prop_plan.lap("prop_plan:117")
	for i: int in range(items.size() - 1, 0, -1):
		LapSpy_prop_plan.lap("prop_plan:118")
		var j: int = rng.randi_range(0, i)
		LapSpy_prop_plan.lap("prop_plan:119")
		var swap: Variant = items[i]
		LapSpy_prop_plan.lap("prop_plan:120")
		items[i] = items[j]
		LapSpy_prop_plan.lap("prop_plan:121")
		items[j] = swap

static func footprints(spec: Dictionary, slot: Dictionary) -> Array[Vector3]:
	LapSpy_prop_plan.lap("prop_plan:124")
	var point: Vector3 = slot["position"]
	LapSpy_prop_plan.lap("prop_plan:125")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_plan.lap("prop_plan:126")
	var result: Array[Vector3] = []
	LapSpy_prop_plan.lap("prop_plan:127")
	if radius <= 0.0:
		LapSpy_prop_plan.lap("prop_plan:128")
		return result
	LapSpy_prop_plan.lap("prop_plan:129")
	var length: float = float(spec.get("length", 0.0))
	LapSpy_prop_plan.lap("prop_plan:130")
	if length > radius * 2.0:
		LapSpy_prop_plan.lap("prop_plan:131")
		var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
		LapSpy_prop_plan.lap("prop_plan:132")
		var reach: float = length * 0.5 - radius
		LapSpy_prop_plan.lap("prop_plan:133")
		var steps: int = ceili(reach * 2.0 / radius)
		LapSpy_prop_plan.lap("prop_plan:134")
		for i: int in range(steps + 1):
			LapSpy_prop_plan.lap("prop_plan:135")
			var centre: Vector3 = point + ahead * (-reach + reach * 2.0 * i / steps)
			LapSpy_prop_plan.lap("prop_plan:136")
			result.append(Vector3(centre.x, centre.z, radius))
		LapSpy_prop_plan.lap("prop_plan:137")
		return result
	LapSpy_prop_plan.lap("prop_plan:138")
	if str(spec.get("place", "edge")) != "wall" or radius <= WALL_DEPTH:
		LapSpy_prop_plan.lap("prop_plan:139")
		result.append(Vector3(point.x, point.z, radius))
		LapSpy_prop_plan.lap("prop_plan:140")
		return result
	LapSpy_prop_plan.lap("prop_plan:141")
	var along: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.RIGHT
	LapSpy_prop_plan.lap("prop_plan:142")
	var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
	LapSpy_prop_plan.lap("prop_plan:143")
	var rows: int = maxi(1, ceili(float(spec.get("depth", 0.0)) / (WALL_DEPTH * 2.0)))
	LapSpy_prop_plan.lap("prop_plan:144")
	for row: int in range(rows):
		LapSpy_prop_plan.lap("prop_plan:145")
		var offset: float = -radius + WALL_DEPTH
		LapSpy_prop_plan.lap("prop_plan:146")
		while offset <= radius - WALL_DEPTH + 0.001:
			LapSpy_prop_plan.lap("prop_plan:147")
			var centre: Vector3 = point + along * offset + ahead * (row * WALL_DEPTH * 2.0)
			LapSpy_prop_plan.lap("prop_plan:148")
			result.append(Vector3(centre.x, centre.z, WALL_DEPTH))
			LapSpy_prop_plan.lap("prop_plan:149")
			offset += WALL_DEPTH * 2.0
	LapSpy_prop_plan.lap("prop_plan:150")
	return result

static func unoccupied(point: Vector3, radius: float, taken: Array[Vector3]) -> bool:
	LapSpy_prop_plan.lap("prop_plan:153")
	return occupied_by(point, radius, taken) < 0

static func occupied_by(point: Vector3, radius: float, taken: Array[Vector3]) -> int:
	LapSpy_prop_plan.lap("prop_plan:156")
	for index: int in range(taken.size()):
		LapSpy_prop_plan.lap("prop_plan:157")
		var other: Vector3 = taken[index]
		LapSpy_prop_plan.lap("prop_plan:158")
		if Vector2(point.x, point.z).distance_to(Vector2(other.x, other.y)) < radius + other.z + MARGIN:
			LapSpy_prop_plan.lap("prop_plan:159")
			return index
	LapSpy_prop_plan.lap("prop_plan:160")
	return -1

static func under_roof(spec: Dictionary, sky: String, appearance: String = "") -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:163")
	if sky == BakedRooms.OPEN or not spec.get("indoor") is Dictionary:
		LapSpy_prop_plan.lap("prop_plan:164")
		return spec
	LapSpy_prop_plan.lap("prop_plan:165")
	var inside: Dictionary = spec["indoor"]
	LapSpy_prop_plan.lap("prop_plan:166")
	if not appearance.is_empty() and (spec.get("appearances", {}) as Dictionary).has(appearance) \
			and not (inside.get("appearances", {}) as Dictionary).has(appearance):
		LapSpy_prop_plan.lap("prop_plan:168")
		return spec
	LapSpy_prop_plan.lap("prop_plan:169")
	var result: Dictionary = spec.duplicate()
	LapSpy_prop_plan.lap("prop_plan:170")
	result.erase("indoor")
	LapSpy_prop_plan.lap("prop_plan:171")
	result.merge(inside, true)
	LapSpy_prop_plan.lap("prop_plan:172")
	return result

static func edge_slots(rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:175")
	var result: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:176")
	for i: int in range(EDGE_TRIES):
		LapSpy_prop_plan.lap("prop_plan:177")
		var along: float = rng.randf_range(-EDGE_FAR, EDGE_FAR)
		LapSpy_prop_plan.lap("prop_plan:178")
		var out: float = rng.randf_range(EDGE_NEAR, EDGE_FAR) * (1.0 if rng.randf() < 0.5 else -1.0)
		LapSpy_prop_plan.lap("prop_plan:179")
		var point := Vector3(out, 0.0, along) if rng.randf() < 0.5 else Vector3(along, 0.0, out)
		LapSpy_prop_plan.lap("prop_plan:180")
		result.append({"position": point, "yaw": rng.randf_range(0.0, TAU), "side": -1})
	LapSpy_prop_plan.lap("prop_plan:181")
	return result

static func long_slots(rng: RandomNumberGenerator, length: float, radius: float) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:184")
	var result: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:185")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_plan.lap("prop_plan:186")
	var near_along: float = ActiveArea.WAY_HALF + length * 0.5
	LapSpy_prop_plan.lap("prop_plan:187")
	var far_along: float = maxf(near_along, half - length * 0.5 - 0.3)
	LapSpy_prop_plan.lap("prop_plan:188")
	var near_out: float = ActiveArea.WAY_HALF + radius + 0.1
	LapSpy_prop_plan.lap("prop_plan:189")
	var far_out: float = maxf(near_out, half - radius - 0.3)
	LapSpy_prop_plan.lap("prop_plan:190")
	for sx: float in [-1.0, 1.0]:
		LapSpy_prop_plan.lap("prop_plan:191")
		for sz: float in [-1.0, 1.0]:
			LapSpy_prop_plan.lap("prop_plan:192")
			var along: float = rng.randf_range(near_along, far_along)
			LapSpy_prop_plan.lap("prop_plan:193")
			var out: float = rng.randf_range(near_out, far_out)
			LapSpy_prop_plan.lap("prop_plan:194")
			var turn: float = PI if rng.randf() < 0.5 else 0.0
			LapSpy_prop_plan.lap("prop_plan:195")
			result.append({"position": Vector3(sx * out, 0.0, sz * along), "yaw": turn, "side": -1})
			LapSpy_prop_plan.lap("prop_plan:196")
			result.append({"position": Vector3(sx * along, 0.0, sz * out), "yaw": PI / 2 + turn, "side": -1})
	LapSpy_prop_plan.lap("prop_plan:197")
	shuffle(result, rng)
	LapSpy_prop_plan.lap("prop_plan:198")
	return result

static func wall_order(normals: Array[Vector3], rough_sides: int, sides: Array[Dictionary], rng: RandomNumberGenerator,
		closed_only: bool, surface: Callable = Callable(), backs: Array[float] = NO_BACKS) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:202")
	var order: Array[int] = [0, 1, 2, 3]
	LapSpy_prop_plan.lap("prop_plan:203")
	shuffle(order, rng)
	LapSpy_prop_plan.lap("prop_plan:204")
	var closed: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:205")
	var doored: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:206")
	for side: int in order:
		LapSpy_prop_plan.lap("prop_plan:207")
		var boundary: Dictionary = sides[side]
		LapSpy_prop_plan.lap("prop_plan:208")
		if boundary["kind"] == "none":
			LapSpy_prop_plan.lap("prop_plan:209")
			continue
		LapSpy_prop_plan.lap("prop_plan:210")
		var normal: Vector3 = normals[side]
		LapSpy_prop_plan.lap("prop_plan:211")
		var rough: bool = boundary["kind"] != "stone" or (rough_sides & (1 << side)) != 0
		LapSpy_prop_plan.lap("prop_plan:212")
		var inset: float = ROUGH_INSET if rough else maxf(WALL_INSET, backs[side])
		LapSpy_prop_plan.lap("prop_plan:213")
		var offsets: Array[float] = WALL_SLOTS.duplicate()
		LapSpy_prop_plan.lap("prop_plan:214")
		shuffle(offsets, rng)
		LapSpy_prop_plan.lap("prop_plan:215")
		if not bool(boundary["opening"]):
			LapSpy_prop_plan.lap("prop_plan:216")
			offsets.push_front(0.0)
		LapSpy_prop_plan.lap("prop_plan:217")
		for offset: float in offsets:
			LapSpy_prop_plan.lap("prop_plan:218")
			var more: Dictionary = {"side": side, "lane_ok": offset == 0.0}
			LapSpy_prop_plan.lap("prop_plan:219")
			var slot: Dictionary = surface.call(normal, offset, inset, more) if surface.is_valid() else flat_wall(normal, offset, inset, more)
			LapSpy_prop_plan.lap("prop_plan:220")
			if slot.is_empty():
				LapSpy_prop_plan.lap("prop_plan:221")
				continue
			LapSpy_prop_plan.lap("prop_plan:222")
			if bool(boundary["opening"]):
				LapSpy_prop_plan.lap("prop_plan:223")
				doored.append(slot)
			else:
				LapSpy_prop_plan.lap("prop_plan:225")
				closed.append(slot)
	LapSpy_prop_plan.lap("prop_plan:226")
	if not closed_only:
		LapSpy_prop_plan.lap("prop_plan:227")
		closed.append_array(doored)
	LapSpy_prop_plan.lap("prop_plan:228")
	return closed

static func hangs(spec: Dictionary) -> bool:
	LapSpy_prop_plan.lap("prop_plan:231")
	if str(spec.get("place", "edge")) != "wall":
		LapSpy_prop_plan.lap("prop_plan:232")
		return false
	LapSpy_prop_plan.lap("prop_plan:233")
	for piece: Variant in spec.get("pieces", []):
		LapSpy_prop_plan.lap("prop_plan:234")
		if piece is Dictionary and (piece as Dictionary).has("hang"):
			LapSpy_prop_plan.lap("prop_plan:235")
			return true
	LapSpy_prop_plan.lap("prop_plan:236")
	for look: Variant in (spec.get("appearances", {}) as Dictionary).values():
		LapSpy_prop_plan.lap("prop_plan:237")
		if look is Dictionary and (look as Dictionary).has("hang"):
			LapSpy_prop_plan.lap("prop_plan:238")
			return true
	LapSpy_prop_plan.lap("prop_plan:239")
	return false

static func wall_faces(layout: MapLayout, id: String) -> Array[float]:
	LapSpy_prop_plan.lap("prop_plan:242")
	var size: Vector2 = layout.rect_of(id).size
	LapSpy_prop_plan.lap("prop_plan:243")
	var deep: float = WALL_FACE * MapLayout.room_scale(layout, id)
	LapSpy_prop_plan.lap("prop_plan:244")
	var faces: Array[float] = []
	LapSpy_prop_plan.lap("prop_plan:245")
	for side: int in range(4):
		LapSpy_prop_plan.lap("prop_plan:246")
		faces.append(Grid.SIZE / 2 - deep / (size.x if side % 2 == 0 else size.y))
	LapSpy_prop_plan.lap("prop_plan:247")
	return faces

static func wall_backs(spec: Dictionary, faces: Array[float]) -> Array[float]:
	LapSpy_prop_plan.lap("prop_plan:250")
	if str(spec.get("place", "edge")) != "wall" or hangs(spec):
		LapSpy_prop_plan.lap("prop_plan:251")
		return NO_BACKS
	LapSpy_prop_plan.lap("prop_plan:252")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_plan.lap("prop_plan:253")
	var backs: Array[float] = []
	LapSpy_prop_plan.lap("prop_plan:254")
	for face: float in faces:
		LapSpy_prop_plan.lap("prop_plan:255")
		backs.append(Grid.SIZE / 2 - face + radius)
	LapSpy_prop_plan.lap("prop_plan:256")
	return backs

static func beside_opening(sides: Array[Dictionary], slot: Dictionary, normal: Vector3, radius: float, half: float = OPENING_HALF) -> bool:
	LapSpy_prop_plan.lap("prop_plan:259")
	var side: int = int(slot.get("side", -1))
	LapSpy_prop_plan.lap("prop_plan:260")
	if side < 0 or side >= sides.size() or not bool(sides[side]["opening"]):
		LapSpy_prop_plan.lap("prop_plan:261")
		return true
	LapSpy_prop_plan.lap("prop_plan:262")
	return absf((slot["position"] as Vector3).dot(Vector3(-normal.z, 0.0, normal.x))) - radius >= half

static func flat_wall(normal: Vector3, offset: float, inset: float, more: Dictionary) -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:265")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_plan.lap("prop_plan:266")
	var slot: Dictionary = {"position": normal * (Grid.SIZE / 2 - inset) + tangent * offset, "yaw": facing(-normal)}
	LapSpy_prop_plan.lap("prop_plan:267")
	slot.merge(more, true)
	LapSpy_prop_plan.lap("prop_plan:268")
	return slot

static func openings_of(sides: Array[Dictionary]) -> int:
	LapSpy_prop_plan.lap("prop_plan:271")
	var mask: int = 0
	LapSpy_prop_plan.lap("prop_plan:272")
	for side: int in range(4):
		LapSpy_prop_plan.lap("prop_plan:273")
		if bool(sides[side]["opening"]):
			LapSpy_prop_plan.lap("prop_plan:274")
			mask |= 1 << side
	LapSpy_prop_plan.lap("prop_plan:275")
	return mask

static func boundaries(sides: Array[Dictionary]) -> int:
	LapSpy_prop_plan.lap("prop_plan:278")
	var mask: int = openings_of(sides)
	LapSpy_prop_plan.lap("prop_plan:279")
	for side: int in range(4):
		LapSpy_prop_plan.lap("prop_plan:280")
		if sides[side]["kind"] != "none":
			LapSpy_prop_plan.lap("prop_plan:281")
			mask |= 1 << (side + (4 if sides[side]["kind"] == "stone" else 8))
	LapSpy_prop_plan.lap("prop_plan:282")
	return mask

static func surface_key(place: String, sides: Array[Dictionary]) -> int:
	LapSpy_prop_plan.lap("prop_plan:285")
	if place == "approach":
		LapSpy_prop_plan.lap("prop_plan:286")
		return openings_of(sides)
	LapSpy_prop_plan.lap("prop_plan:287")
	return boundaries(sides) if place == "wall" or place in NamedTrees.PLACES else 0

static func floor_order(place: String, spec: Dictionary, radius: float, sides: Array[Dictionary],
		anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_prop_plan.lap("prop_plan:291")
	match place:
		"corner", "approach":
			LapSpy_prop_plan.lap("prop_plan:293")
			return ordered(openings_of(sides) if place == "approach" else -1, corner_reach(radius), anchors, rng)
		"quadrant":
			LapSpy_prop_plan.lap("prop_plan:295")
			return quadrant_slots(rng, quadrant_reach(radius), anchors, "quadrant")
		_:
			LapSpy_prop_plan.lap("prop_plan:297")
			if spec.has("length"):
				LapSpy_prop_plan.lap("prop_plan:298")
				return long_slots(rng, float(spec["length"]), radius)
			LapSpy_prop_plan.lap("prop_plan:299")
			return edge_slots(rng)

static func area_key(area: ActiveArea) -> Array:
	LapSpy_prop_plan.lap("prop_plan:302")
	return [area.indoor, area.stand, area.reach, area.play_scale, area.ways, area.zone, area.swings]

static func placement(spec: Dictionary, sides: Array[Dictionary], area: ActiveArea, taken: Array[Vector3],
		rng: RandomNumberGenerator, faces: Array[float] = UNIT_FACES) -> Dictionary:
	LapSpy_prop_plan.lap("prop_plan:306")
	var place: String = str(spec.get("place", "edge"))
	LapSpy_prop_plan.lap("prop_plan:307")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_prop_plan.lap("prop_plan:308")
	var choices: Array[Dictionary] = []
	LapSpy_prop_plan.lap("prop_plan:309")
	var unchecked: bool = place == NamedTrees.MIDDLE
	LapSpy_prop_plan.lap("prop_plan:310")
	if place in NamedTrees.PLACES:
		LapSpy_prop_plan.lap("prop_plan:311")
		choices = NamedTrees.slots(place, spec, area, sides, rng, not unchecked)
	elif place == "wall":
		LapSpy_prop_plan.lap("prop_plan:313")
		choices = wall_order(ActiveArea.SIDE_NORMALS, 0, sides, rng, bool(spec.get("closed_only", false)), Callable(), wall_backs(spec, faces))
	else:
		LapSpy_prop_plan.lap("prop_plan:315")
		choices = floor_order(place, spec, radius, sides, {}, rng)
	LapSpy_prop_plan.lap("prop_plan:316")
	var blocked: Array[Vector3] = []
	LapSpy_prop_plan.lap("prop_plan:317")
	var lane: bool = place in NamedTrees.PLACES
	LapSpy_prop_plan.lap("prop_plan:318")
	for slot: Dictionary in choices:
		LapSpy_prop_plan.lap("prop_plan:319")
		if unchecked and not NamedTrees.stands_clear(area, sides, slot["position"], radius):
			LapSpy_prop_plan.lap("prop_plan:320")
			continue
		LapSpy_prop_plan.lap("prop_plan:321")
		if place == "wall" and not beside_opening(sides, slot, ActiveArea.SIDE_NORMALS[int(slot["side"])], radius):
			LapSpy_prop_plan.lap("prop_plan:322")
			continue
		LapSpy_prop_plan.lap("prop_plan:323")
		var allowed: bool = true
		LapSpy_prop_plan.lap("prop_plan:324")
		for circle: Vector3 in footprints(spec, slot):
			LapSpy_prop_plan.lap("prop_plan:325")
			var point := Vector3(circle.x, 0.0, circle.y)
			LapSpy_prop_plan.lap("prop_plan:326")
			if not fits_floor(point, circle.z):
				LapSpy_prop_plan.lap("prop_plan:327")
				allowed = false
				LapSpy_prop_plan.lap("prop_plan:328")
				break
			LapSpy_prop_plan.lap("prop_plan:329")
			if not clear_lane(area, point, circle.z, bool(slot.get("lane_ok", false))):
				LapSpy_prop_plan.lap("prop_plan:330")
				lane = true
				LapSpy_prop_plan.lap("prop_plan:331")
				allowed = false
				LapSpy_prop_plan.lap("prop_plan:332")
				break
			LapSpy_prop_plan.lap("prop_plan:333")
			var blocker: int = occupied_by(point, circle.z, taken)
			LapSpy_prop_plan.lap("prop_plan:334")
			if blocker >= 0:
				LapSpy_prop_plan.lap("prop_plan:335")
				if not taken[blocker] in blocked:
					LapSpy_prop_plan.lap("prop_plan:336")
					blocked.append(taken[blocker])
				LapSpy_prop_plan.lap("prop_plan:337")
				allowed = false
				LapSpy_prop_plan.lap("prop_plan:338")
				break
		LapSpy_prop_plan.lap("prop_plan:339")
		if allowed:
			LapSpy_prop_plan.lap("prop_plan:340")
			var record: Dictionary = {"place": place, "radius": radius, "length": spec.get("length"), "depth": float(spec.get("depth", 0.0)),
				"closed": bool(spec.get("closed_only", false)), "surface": surface_key(place, sides), "slot": slot, "end": rng.state}
			LapSpy_prop_plan.lap("prop_plan:342")
			if lane:
				LapSpy_prop_plan.lap("prop_plan:343")
				record["area"] = area_key(area)
			LapSpy_prop_plan.lap("prop_plan:344")
			if not blocked.is_empty():
				LapSpy_prop_plan.lap("prop_plan:345")
				record["blocked"] = blocked
			LapSpy_prop_plan.lap("prop_plan:346")
			return record
	LapSpy_prop_plan.lap("prop_plan:347")
	return {}

static func fits_floor(point: Vector3, radius: float) -> bool:
	LapSpy_prop_plan.lap("prop_plan:350")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_plan.lap("prop_plan:351")
	return absf(point.x) + radius <= half and absf(point.z) + radius <= half

static func clear_lane(area: ActiveArea, point: Vector3, radius: float, lane_ok: bool) -> bool:
	LapSpy_prop_plan.lap("prop_plan:354")
	return area.clears_swing(point, radius) and (area.indoor or lane_ok or area.keeps_clear(point, radius))
