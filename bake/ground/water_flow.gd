class_name WaterFlow
extends RefCounted

# Which way the water runs in each room of a river, a stream, a marsh or the water under them, and
# how fast, for the ground's shader to move its ripples, streaks and foam downstream.
#
# MMapper keeps it on the map: an exit flagged FLOW is the way the water in its room runs, as the
# mappers found it -- MUME carries a swimmer or a boat that way. adra.xml has 627 such exits, which
# give 706 of its 2,523 rooms of water a way to run. The rest are worked out from those:
#
#   1. A room a FLOW exit leaves runs that way, and so does a room one enters.
#   2. Along the water the way is passed on, a round at a time: a room beside one that runs away
#      from it runs towards it, a room beside one that runs towards it runs on away, and a room
#      beside one running past it, across the river, runs alongside it.
#   3. Water no FLOW exit reaches -- whole rivers the mappers never flagged, the Mitheithel, the
#      Withywindle, streams and marshes -- runs down the land (GroundHeight.ground_under(), the heights
#      the world surface lays under the rooms), where there is land. A river run under a bridge
#      (MapLayout.place_under_bridges()) runs along its course the way the river falls over a few
#      rooms either side (under_bridge_way()), and the water either side of it runs on through.
#   4. What is left lies still: in all 2,171 rooms of water run and 352 lie still, most of them
#      the bottoms of pools, the middles of marshes and lakes.
#
# How fast is the kind of water, rapids fastest, and calmer where the water spreads out: a room
# with water on three sides runs slower, one with water all round slower still, which is most of
# what makes a lake or a marsh read as still water beside a river. Where a room's words say how fast
# its water runs (the readings' current, TODO Y.9: data/overlays/readings_water.json, tools/readings_water.py)
# or a hand says it, the overlay's `water_pace` is its base pace in place of its kind's (give_paces()); the way it
# runs is never the words': the FLOW exits and the rounds below decide it.
#
# Vectors are in world space, x east and y south (the world's z), as the shader takes them: the
# direction times the pace. Worked out once per layout and kept on it; the layout's counts of
# changes say when it is out of date.

const WATERY: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
## How fast each kind of water runs, in the shader's units: its ripples move about this many room
## units a second, give or take.
const PACE: Dictionary = {"RAPIDS": 1.8, "WATER": 1.0, "SHALLOW": 0.55, "UNDERWATER": 0.45}
## Compass directions in world space.
const WORLD: Dictionary = {"west": Vector2(-1, 0), "north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1)}
const SIDES: Array[String] = ["west", "north", "east", "south"]
## How strongly a way passed on from a neighbour counts against the one it was passed from.
const PASSED: float = 0.9
## Beyond this share of the way to a neighbour, a neighbour's flow counts as running to or from
## this room; under it, as running past.
const ALONG: float = 0.35
## How many rounds a way is passed on along the water: far more than any river needs.
const ROUNDS: int = 400
## How much the land must fall across a room for its water to run down it, in world units.
const FALL: float = 0.05
## How many rooms of the water either side of a river run under a bridge are read for which way the river
## falls there (under_bridge_way()). The river lies at the mean of the two rooms beside it, whose own small
## rises and falls say nothing of its way: at the Nen-i-Sul bridge the ford south of it stands 0.06 over the
## bend north of it, and the river ran north under the deck, back towards its source.
const REACH: int = 6

static var _lock := Mutex.new()

## Every room of water's flow, by id: Vector3(x, y, pace) with (x, y) a unit direction in world space,
## or zero for still water. Worked out on the first call for a layout and kept on it: the loader and
## the editor's worker ask for it with the layout they make, so no frame of the main thread pays for
## it (about 110 ms on adra.xml). `layout` is the catalogue's own unless another is given.
static func field(catalogue: MapCatalogue, layout: MapLayout = null) -> Dictionary:
	if layout == null:
		layout = catalogue.layout
	var key: Array = [layout.version, layout.surface_version, layout.places.version, catalogue.rooms.size()]
	_lock.lock()
	var kept: Dictionary = layout.get_meta("water_flow", {}) if layout.has_meta("water_flow") else {}
	_lock.unlock()
	if kept.get("key", []) == key:
		return kept["flows"]
	# Solved outside the lock, so that a layout being worked out on a worker does not hold up the one
	# the window is drawing from.
	var flows: Dictionary = solve(catalogue, layout)
	_lock.lock()
	layout.set_meta("water_flow", {"key": key, "flows": flows})
	_lock.unlock()
	return flows

## Each room of water's base pace where the overlay says one (its `water_pace`, a number or {"pace": ...}), by id: what
## give_paces() keeps on the layout for solve(). Rooms that are not on the map are left out.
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

## Keeps the base paces paces() read on the layout, for solve() to take in place of the terrain's, and drops the flows
## worked out without them. LayoutPipeline gives them before it asks for the field; a layout given none runs at its
## terrain's paces.
static func give_paces(layout: MapLayout, given: Dictionary) -> void:
	_lock.lock()
	var had: Dictionary = layout.get_meta("water_pace", {}) if layout.has_meta("water_pace") else {}
	if had != given:
		layout.set_meta("water_pace", given)
		if layout.has_meta("water_flow"):
			layout.remove_meta("water_flow")
	_lock.unlock()

## Drops what was worked out for the catalogue's layout, for a caller that changed the map under it
## -- a test turning rooms to water, or giving an exit a FLOW flag.
static func forget(catalogue: MapCatalogue) -> void:
	_lock.lock()
	if catalogue.layout.has_meta("water_flow"):
		catalogue.layout.remove_meta("water_flow")
	_lock.unlock()

## A room's flow as the shader takes it: its direction times its pace, in world space. A room that is
## not water -- a bridge over it -- takes the flow of the water beside it.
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

## The flow at each corner of a room, north-west, north-east, south-west and south-east: the mean of
## the water of the four cells that meet there, which is the same number for all four rooms, so that
## the shader, running from corner to corner across the room, carries the ripples on across every
## side without a seam. Land at a corner is left out of its mean; a room is always in its own.
static func corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	var layout: MapLayout = catalogue.layout
	var flows: Dictionary = field(catalogue)
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var result: Array[Vector2] = []
	# dx east and dy north of the room's own cell, for each corner in turn.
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

## The whole map's flows: see the note at the top.
static func solve(catalogue: MapCatalogue, layout: MapLayout = null) -> Dictionary:
	if layout == null:
		layout = catalogue.layout
	var water: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") in WATERY:
			water[id] = true
	# Each room's water beside it: by its compass exits into water, either way, and by the cells of
	# the layout, each with the way to it in world space.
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
	# 1. The FLOW exits: out of a room, and into the one it leads to.
	# `weight` is how sure a room's way is, which is what it counts for when passed on; `agreed` how
	# much the ways it was given agree, 1 all one way, which is what slows water that eddies.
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
	# 2. Passed on along the water, a round at a time, from the rooms that have a way to those that
	# have none yet. A round only reads what the rounds before it settled.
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
	# 3. Down the land, where the water was never flagged. Not a river run under a bridge: it lies at the
	# mean of the water either side of it (MapLayout.settle_surface()), which says only which of the two
	# stands lower.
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
		# The river under a bridge runs along its course, the way the river falls either side of it; and the
		# water beside it on its course, where only the land gave it a way, and that way runs back against the
		# river's through the bridge, straight across it, or none, takes the way passed on to it along the water (2), or
		# failing that the river's own: the bend north of the Nen-i-Sul bridge ran north-east into its bank, and the
		# ford south of it lay still; with the bridge's water level with the bend, the land ran the bend due east into
		# its bank (FIX.549).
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
	# How fast: the kind of water, or the pace its words or a hand gave it (give_paces()), slowed where it spreads out.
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

## The way passed on to a room from the water beside it that has one (2), `beside` its `near`: a room beside one
## that runs away from it runs towards it, a room beside one that runs towards it runs on away, and a room beside
## one running past it runs alongside it, each counting as much as its way is sure. Vector3(the sum's x, its y,
## how much the ways given count together); zero where nothing beside it has a way.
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

## The two rooms of water on the course of a river run under a bridge (MapLayout.place_under_bridges()), either
## side of it across the sides that do not face a bank (MapLayout.bank_side()); fewer where the water is not there.
static func course_of(layout: MapLayout, near: Dictionary, id: String) -> Array[String]:
	var ends: Array[String] = []
	var bank: int = LayoutLand.bank_side(layout, id)
	for side: int in [(bank + 1) % 4, (bank + 3) % 4]:
		for other: String in layout.beside(id, side):
			if (near[id] as Dictionary).has(other):
				ends.append(other)
				break
	return ends

## Which way a river run under a bridge runs: along its course, the way the river falls through it, from the
## slope of the land under the water REACH rooms up and down it (reach_heights()), or where that is level, the
## way the water either side runs along it; zero where neither says. The slope over the whole reach rather
## than the two sides' means: a side the water soon ends on, or that runs down to a pool a few rooms off, can
## be lower on the whole and still be where the river comes from, as below the falls on the Limlight.
static func under_bridge_way(layout: MapLayout, near: Dictionary, direction: Dictionary[String, Vector2], id: String) -> Vector2:
	var ends: Array[String] = course_of(layout, near, id)
	if ends.size() != 2:
		return Vector2.ZERO
	# Towards the second end, the way from the river's cell to it.
	var onward: Vector2 = near[id][ends[1]]
	# The heights by how far along the course they are, back up it negative, and the line through them.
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
	# Falling onward by more than FALL over the reach on each side.
	if absf(slope) * REACH * 2.0 > FALL:
		return -onward if slope > 0.0 else onward
	var passing: float = 0.0
	for end: String in ends:
		if direction.has(end):
			passing += direction[end].dot(onward)
	if absf(passing) > 0.001:
		return onward if passing > 0.0 else -onward
	return Vector2.ZERO

## The mean height of the land under the water (GroundHeight.ground_under()) at each step along it from `start`,
## itself the first, up to REACH steps, not reached through `past`: one height for each ring of rooms.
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
## The level of a room's water on the land: the land under it, or under a deck stood at its banks over its own
## water (MapLayout.set_decks()) the water's level rather than the deck's.
static func water_surface(layout: MapLayout, id: String) -> float:
	var level: float = layout.deck_water(id)
	return layout.ground.ground_under(id) if is_nan(level) else level

## How much of the map's water has a way to run, for tests and the changelog: rooms of water, rooms
## with a FLOW exit's own way, rooms given one along the water or down the land, and rooms still.
static func counts(catalogue: MapCatalogue) -> Dictionary:
	var flows: Dictionary = field(catalogue)
	var still: int = 0
	for id: String in flows:
		if (flows[id] as Vector3).z <= 0.0:
			still += 1
	return {"water": flows.size(), "still": still, "running": flows.size() - still}
