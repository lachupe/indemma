extends RefCounted

const CORNERS: Array[String] = ["slot:corner:nw", "slot:corner:ne", "slot:corner:sw", "slot:corner:se"]
const APPROACH: float = 6.3
const APPROACH_ASIDE: float = 3.2

static func produce(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if overlay == null:
		return {}
	var plan: Dictionary = {}
	var mask: int = -1
	var key: String = ""
	for item: Dictionary in overlay.room_items(catalogue, id, false):
		if item.has("at"):
			plan[item["id"]] = {"at": item["at"], "slot": pinned_slot(item["at"])}
			continue
		var kind: String = PropNames.kind_of(str(item["prop"]))
		var spec: Dictionary = PropNames.kinds().get(kind, {})
		var place: String = str(spec.get("place", ""))
		if place not in ["approach", "corner"]:
			continue
		if key.is_empty():
			key = OverlayKeys.stable_key(catalogue, id)
		if place == "approach" and mask < 0:
			mask = 0
			var ways: BakedEdges = BakedEdges.of(catalogue)
			for side: int in range(4):
				var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
				if edge != null and bool(edge.closure_of(id).get("opening", false)):
					mask |= 1 << side
		var openings: int = mask if place == "approach" else -1
		var reach: float = corner_reach(float(spec.get("footprint", 0.5)))
		var rng := RandomNumberGenerator.new()
		rng.seed = slot_seed(key, item)
		var start: int = rng.state
		var slots: Array[Dictionary] = ordered(openings, reach, {}, rng)
		plan[start] = {"openings": openings, "reach": reach, "slots": slots, "end": rng.state}
	return plan

static func pinned(plan: Dictionary, item: Dictionary) -> Dictionary:
	var saved: Dictionary = plan.get(item["id"], {})
	if saved.get("at") == item["at"]:
		return (saved["slot"] as Dictionary).duplicate()
	return pinned_slot(item["at"])

static func corner_reach(radius: float) -> float:
	return minf(RoomSpots.CORNER, Grid.SIZE / 2 - radius - 0.2)

static func candidates(plan: Dictionary, approach: bool, sides: Array[Dictionary], radius: float,
		anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var openings: int = -1
	if approach:
		openings = 0
		for side: int in range(4):
			if bool(sides[side]["opening"]):
				openings |= 1 << side
	var reach: float = corner_reach(radius)
	var saved: Dictionary = plan.get(rng.state, {})
	if not saved.is_empty() and int(saved["openings"]) == openings and float(saved["reach"]) == reach:
		for name: String in CORNERS:
			if anchors.has(name) and bool((anchors[name] as Dictionary).get("by_hand", false)):
				return ordered(openings, reach, anchors, rng)
		rng.state = int(saved["end"])
		return saved["slots"]
	return ordered(openings, reach, anchors, rng)

static func ordered(openings: int, reach: float, anchors: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if openings >= 0:
		slots = approach_slots(openings, rng)
	slots.append_array(quadrant_slots(rng, reach, anchors, "corner"))
	return slots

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
