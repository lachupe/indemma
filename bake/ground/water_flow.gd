class_name WaterFlow
extends RefCounted


const WATERY: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
const PACE: Dictionary = {"RAPIDS": 1.8, "WATER": 1.0, "SHALLOW": 0.55, "UNDERWATER": 0.45}
const WORLD: Dictionary = {"west": Vector2(-1, 0), "north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1)}
const SIDES: Array[String] = ["west", "north", "east", "south"]
const PASSED: float = 0.9
const ALONG: float = 0.35
const ROUNDS: int = 400
const FALL: float = 0.05
const REACH: int = 6

static var _lock := Mutex.new()

static func field(catalogue: MapCatalogue, layout: MapLayout = null) -> Dictionary:
	if layout == null:
		layout = catalogue.layout
	var key: Array = [layout.version, layout.surface_version, layout.places.version, catalogue.rooms.size()]
	_lock.lock()
	var kept: Dictionary = layout.get_meta("water_flow", {}) if layout.has_meta("water_flow") else {}
	_lock.unlock()
	if kept.get("key", []) == key:
		return kept["flows"]
	var flows: Dictionary = solve(catalogue, layout)
	_lock.lock()
	layout.set_meta("water_flow", {"key": key, "flows": flows})
	_lock.unlock()
	return flows

static func paces(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	if overlay == null:
		return result
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary or not (entry as Dictionary).has("water_pace") or not catalogue.rooms.has(str(id)):
			continue
		var value: Variant = entry["water_pace"]
		if value is Dictionary:
			value = (value as Dictionary).get("pace")
		if value is float or value is int:
			result[str(id)] = clampf(float(value), 0.0, 4.0)
	return result

static func give_paces(layout: MapLayout, given: Dictionary) -> void:
	_lock.lock()
	var had: Dictionary = layout.get_meta("water_pace", {}) if layout.has_meta("water_pace") else {}
	if had != given:
		layout.set_meta("water_pace", given)
		if layout.has_meta("water_flow"):
			layout.remove_meta("water_flow")
	_lock.unlock()

static func forget(catalogue: MapCatalogue) -> void:
	_lock.lock()
	if catalogue.layout.has_meta("water_flow"):
		catalogue.layout.remove_meta("water_flow")
	_lock.unlock()

static func flow(catalogue: MapCatalogue, id: String) -> Vector2:
	var flows: Dictionary = field(catalogue)
	if flows.has(id):
		var own: Vector3 = flows[id]
		return Vector2(own.x, own.y) * own.z
	var total := Vector2.ZERO
	for side: int in range(4):
		for other: String in catalogue.layout.beside(id, side):
			if flows.has(other):
				var there: Vector3 = flows[other]
				total += Vector2(there.x, there.y) * there.z
	return total / 2.0 if total.length() > 0.001 else Vector2.ZERO

static func corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	var layout: MapLayout = catalogue.layout
	var flows: Dictionary = field(catalogue)
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var result: Array[Vector2] = []
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var total := Vector2.ZERO
		var count: int = 0
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			var room: String = id
			if offset != Vector2i.ZERO:
				room = ""
				for other: String in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
					if flows.has(other):
						room = other
						break
			if room.is_empty():
				continue
			total += flow(catalogue, room)
			count += 1
		result.append(total / float(maxi(count, 1)))
	return result

static func solve(catalogue: MapCatalogue, layout: MapLayout = null) -> Dictionary:
	if layout == null:
		layout = catalogue.layout
	var water: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") in WATERY:
			water[id] = true
	var near: Dictionary[String, Dictionary] = {}
	for id: String in water:
		near[id] = {}
	for id: String in water:
		for side: int in range(4):
			var way: Vector2 = WORLD[SIDES[side]]
			for other: String in ExitRule.of_room(catalogue.rooms, id, SIDES[side]):
				if water.has(other) and other != id:
					(near[id] as Dictionary)[other] = way
					if not (near[other] as Dictionary).has(id):
						(near[other] as Dictionary)[id] = -way
			for other: String in layout.beside(id, side):
				if water.has(other) and other != id and not (near[id] as Dictionary).has(other):
					(near[id] as Dictionary)[other] = way
	var direction: Dictionary[String, Vector2] = {}
	var weight: Dictionary[String, float] = {}
	var agreed: Dictionary[String, float] = {}
	var seeded: Dictionary[String, Vector2] = {}
	var seeds: Dictionary[String, int] = {}
	for id: String in water:
		for side: int in range(4):
			var entry: Dictionary = catalogue.rooms[id]["exits"].get(SIDES[side], {})
			if not "FLOW" in entry.get("flags", []):
				continue
			var way: Vector2 = WORLD[SIDES[side]]
			seeded[id] = seeded.get(id, Vector2.ZERO) + way
			seeds[id] = seeds.get(id, 0) + 1
			for other: String in ExitRule.of_room(catalogue.rooms, id, SIDES[side]):
				if water.has(other):
					seeded[other] = seeded.get(other, Vector2.ZERO) + way
					seeds[other] = seeds.get(other, 0) + 1
	for id: String in seeded:
		if seeded[id].length() > 0.001:
			direction[id] = seeded[id].normalized()
			weight[id] = 1.0
			agreed[id] = seeded[id].length() / float(seeds[id])
	var frontier: Array[String] = []
	frontier.assign(direction.keys())
	var rounds: int = 0
	while not frontier.is_empty() and rounds < ROUNDS:
		rounds += 1
		var candidates: Dictionary[String, bool] = {}
		for id: String in frontier:
			for other: String in near[id]:
				if not direction.has(other):
					candidates[other] = true
		var settled: Dictionary[String, Vector2] = {}
		var settled_weight: Dictionary[String, float] = {}
		var settled_agreed: Dictionary[String, float] = {}
		for id: String in candidates:
			var given: Vector3 = passed_to(near[id], direction, weight)
			var total := Vector2(given.x, given.y)
			var strength: float = given.z
			if strength > 0.0 and total.length() > 0.001:
				settled[id] = total.normalized()
				settled_agreed[id] = minf(1.0, total.length() / strength)
				settled_weight[id] = settled_agreed[id] * PASSED * minf(strength, 1.0)
		frontier.clear()
		for id: String in settled:
			direction[id] = settled[id]
			weight[id] = maxf(settled_weight[id], 0.05)
			agreed[id] = settled_agreed[id]
			frontier.append(id)
	var by_land: Dictionary[String, bool] = {}
	if layout.has_land():
		for id: String in water:
			if direction.has(id) or not LayoutLand.under_bridge(layout, id).is_empty():
				continue
			var own: float = water_surface(layout, id)
			var down := Vector2.ZERO
			for other: String in near[id]:
				down += (near[id][other] as Vector2) * (own - water_surface(layout, other))
			if down.length() > FALL:
				direction[id] = down.normalized()
				weight[id] = 0.6
				agreed[id] = 1.0
				by_land[id] = true
		for id: String in water:
			if direction.has(id) or LayoutLand.under_bridge(layout, id).is_empty():
				continue
			var way: Vector2 = under_bridge_way(layout, near, direction, id)
			if way == Vector2.ZERO:
				continue
			direction[id] = way
			weight[id] = 0.6
			agreed[id] = 1.0
			for other: String in course_of(layout, near, id):
				if not LayoutLand.under_bridge(layout, other).is_empty() or (direction.has(other)
						and (not by_land.has(other) or direction[other].dot(way) > 0.0)):
					continue
				var given: Vector3 = passed_to(near[other], direction, weight)
				var total := Vector2(given.x, given.y)
				if given.z > 0.0 and total.length() > 0.001 and total.dot(way) > 0.0:
					direction[other] = total.normalized()
					agreed[other] = minf(1.0, total.length() / given.z)
				else:
					direction[other] = way
					agreed[other] = 1.0
				weight[other] = 0.6
	_lock.lock()
	var given: Dictionary = layout.get_meta("water_pace", {}) if layout.has_meta("water_pace") else {}
	_lock.unlock()
	var flows: Dictionary = {}
	for id: String in water:
		var terrain: String = catalogue.field(id, "terrain", "")
		var open: int = 0
		for side: int in range(4):
			for other: String in layout.beside(id, side):
				if water.has(other):
					open += 1
					break
		var spread: float = 1.0 if open <= 2 else (0.6 if open == 3 else 0.3)
		if not direction.has(id):
			flows[id] = Vector3(0.0, 0.0, 0.0)
			continue
		var way: Vector2 = direction[id]
		var base: float = float(given.get(id, PACE.get(terrain, 1.0)))
		flows[id] = Vector3(way.x, way.y, base * spread * lerpf(0.4, 1.0, float(agreed.get(id, 1.0))))
	return flows

static func passed_to(beside: Dictionary, direction: Dictionary[String, Vector2], weight: Dictionary[String, float]) -> Vector3:
	var total := Vector2.ZERO
	var strength: float = 0.0
	for other: String in beside:
		if not direction.has(other):
			continue
		var to: Vector2 = beside[other]
		var there: Vector2 = direction[other]
		var share: float = there.dot(to)
		var passed: Vector2 = (to if share > 0.0 else -to) if absf(share) > ALONG else there
		total += passed * weight[other]
		strength += weight[other]
	return Vector3(total.x, total.y, strength)

static func course_of(layout: MapLayout, near: Dictionary, id: String) -> Array[String]:
	var ends: Array[String] = []
	var bank: int = LayoutLand.bank_side(layout, id)
	for side: int in [(bank + 1) % 4, (bank + 3) % 4]:
		for other: String in layout.beside(id, side):
			if (near[id] as Dictionary).has(other):
				ends.append(other)
				break
	return ends

static func under_bridge_way(layout: MapLayout, near: Dictionary, direction: Dictionary[String, Vector2], id: String) -> Vector2:
	var ends: Array[String] = course_of(layout, near, id)
	if ends.size() != 2:
		return Vector2.ZERO
	var onward: Vector2 = near[id][ends[1]]
	var along: Array[float] = []
	var heights: Array[float] = []
	for k: int in range(2):
		var rings: Array[float] = reach_heights(layout, near, ends[k], id)
		for step: int in range(rings.size()):
			along.append(float(step + 1) * (1.0 if k == 1 else -1.0))
			heights.append(rings[step])
	var mean_along: float = 0.0
	var mean_height: float = 0.0
	for k: int in range(along.size()):
		mean_along += along[k] / along.size()
		mean_height += heights[k] / along.size()
	var spread: float = 0.0
	var together: float = 0.0
	for k: int in range(along.size()):
		spread += (along[k] - mean_along) * (along[k] - mean_along)
		together += (along[k] - mean_along) * (heights[k] - mean_height)
	var slope: float = together / spread if spread > 0.0 else 0.0
	if absf(slope) * REACH * 2.0 > FALL:
		return -onward if slope > 0.0 else onward
	var passing: float = 0.0
	for end: String in ends:
		if direction.has(end):
			passing += direction[end].dot(onward)
	if absf(passing) > 0.001:
		return onward if passing > 0.0 else -onward
	return Vector2.ZERO

static func reach_heights(layout: MapLayout, near: Dictionary, start: String, past: String) -> Array[float]:
	var seen: Dictionary[String, bool] = {past: true, start: true}
	var ring: Array[String] = [start]
	var result: Array[float] = []
	while not ring.is_empty() and result.size() < REACH:
		var total: float = 0.0
		for room: String in ring:
			total += layout.ground.ground_under(room)
		result.append(total / ring.size())
		var next: Array[String] = []
		for room: String in ring:
			for other: String in near[room]:
				if not seen.has(other):
					seen[other] = true
					next.append(other)
		ring = next
	return result
static func water_surface(layout: MapLayout, id: String) -> float:
	var level: float = layout.deck_water(id)
	return layout.ground.ground_under(id) if is_nan(level) else level

static func counts(catalogue: MapCatalogue) -> Dictionary:
	var flows: Dictionary = field(catalogue)
	var still: int = 0
	for id: String in flows:
		if (flows[id] as Vector3).z <= 0.0:
			still += 1
	return {"water": flows.size(), "still": still, "running": flows.size() - still}
