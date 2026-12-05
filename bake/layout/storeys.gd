class_name Storeys
extends RefCounted


static func group_lifts(layout: MapLayout) -> void:
	for room: String in layout.frames.group_of:
		if layout.rects.realised.has(room):
			continue
		var record: Dictionary = layout.elevation_record(room)
		if str(record.get("origin", "")) != "hand":
			continue
		var height: float = float(layout.land.elevation.get(room, 0.0))
		if absf(height) > 0.0001:
			layout.lifted.lifts[room] = height

static func frame_hand_floors(layout: MapLayout) -> void:
	for room: String in layout.rects.realised:
		if layout.rects.realised[room] == MapLayout.WORLD:
			continue
		if str(layout.elevation_record(room).get("origin", "")) != "hand":
			continue
		var drawn: Variant = layout.space(layout.space_of(room)).get("drawn")
		if not drawn is Dictionary:
			continue
		layout.lifted.lifts[room] = float(layout.land.elevation.get(room, 0.0)) - float((drawn as Dictionary)["ground"])

static func shown_storeys(layout: MapLayout, space: StringName, body: String) -> Vector2i:
	var low: int = lowest_seen(layout, space)
	if not layout.lifted.subs.is_empty() and layout.lifted.subs.has(body) and layout.space_of(body) == space:
		var storey: int = layout.lifted.subs[body]
		return Vector2i(low, storey) if storey >= 0 else Vector2i(storey, storey)
	return Vector2i(low, 0)

const BELOW_SEEN: String = "seen"

static func seen_below(layout: MapLayout, space: StringName) -> bool:
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = layout.space(space)
	return str(record.get("display", "")) == "miniature" \
		and str((record.get("entry", {}) as Dictionary).get("below", "")) == BELOW_SEEN

static func lowest_seen(layout: MapLayout, space: StringName) -> int:
	if layout.lifted.subs.is_empty() or not seen_below(layout, space):
		return 0
	var low: int = 0
	for room: Variant in layout.space(space).get("members", []):
		low = mini(low, int(layout.lifted.subs.get(str(room), 0)))
	return low

static func see_through(layout: MapLayout, id: String, drawn: Callable = Callable()) -> bool:
	if layout.lifted.subs.is_empty() or int(layout.lifted.subs.get(id, 1)) != 0:
		return false
	var space: StringName = layout.space_of(id)
	if not seen_below(layout, space):
		return false
	var own: Rect2 = layout.rect_of(id)
	for room: Variant in layout.space(space).get("members", []):
		if int(layout.lifted.subs.get(str(room), 0)) < 0 and own.intersects(layout.rect_of(str(room))) \
				and (not drawn.is_valid() or bool(drawn.call(str(room)))):
			return true
	return false

static func drawn_with(layout: MapLayout, id: String, body: String) -> bool:
	if layout.lifted.subs.is_empty():
		return true
	var room: String = id
	var steps: int = 0
	while layout.lifted.subs.has(room) and steps < 16:
		var space: StringName = layout.space_of(room)
		var shown: Vector2i = shown_storeys(layout, space, body)
		var storey: int = layout.lifted.subs[room]
		if storey < shown.x or storey > shown.y:
			return false
		room = str(layout.front_way(space).get("room", ""))
		steps += 1
	return true

const TOWN_GROUND: Array[String] = ["CITY", "ROAD"]
const OVER_TOWN_CELLS: float = 2.0

static func over_town(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int, depth: int = 0) -> bool:
	if frame == MapLayout.WORLD:
		return false
	var index: Dictionary = layout.index_of(frame)
	var asked: Dictionary[String, bool] = {}
	var over_below: int = -1
	for cell: Vector3i in index:
		if cell.z != storey:
			continue
		for room: String in index[cell]:
			if asked.has(room):
				continue
			asked[room] = true
			if layout.realised(room) or layout.deathtrap(room) \
					or RoomSky.sky_of(catalogue, overlay, room, layout) == RoomSky.UNDERGROUND:
				continue
			if not town_under(catalogue, overlay, layout, room).is_empty():
				return true
			for under: Variant in RectIndex.below(layout, room):
				var lower: String = str(under)
				if layout.realised(lower) or RoomSky.sky_of(catalogue, overlay, lower, layout) == RoomSky.UNDERGROUND:
					continue
				if not town_under(catalogue, overlay, layout, lower).is_empty():
					return true
				if depth < 8:
					if over_below < 0:
						over_below = 1 if over_town(catalogue, overlay, layout, frame, storey - 1, depth + 1) else 0
					if over_below == 1:
						return true
	return false

static func town_under(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var frame: StringName = layout.frame_of(id)
	for other: String in RectIndex.near_point(layout, layout.centre_of(id), OVER_TOWN_CELLS, frame, layout.storey_of(id) - 1):
		if not layout.realised(other) and street(catalogue, layout, other) \
				and RoomSky.sky_of(catalogue, overlay, other, layout) == RoomSky.OPEN:
			found.append(other)
	return found

static func street(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	if layout.terrain_of(id) in TOWN_GROUND:
		return true
	if not catalogue.rooms.has(id):
		return false
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	for direction: Variant in exits:
		var entry: Variant = exits[direction]
		if entry is Dictionary and "ROAD" in ((entry as Dictionary).get("flags", []) as Array):
			return true
	return false

static func town_base(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int) -> int:
	if below_shown(layout, frame):
		return mini(storey, lowest_storey(layout, frame))
	var base: int = storey
	var steps: int = 0
	while steps < 16 and over_town(catalogue, overlay, layout, frame, base):
		base -= 1
		steps += 1
	return base

const BANK_TOUCH: float = 0.5

static func bank_rooms(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if frame == MapLayout.WORLD or below_shown(layout, frame):
		return found
	var water: Array[String] = Vocab.terrain("water")
	var index: Dictionary = layout.index_of(frame)
	var asked: Dictionary[String, bool] = {}
	for cell: Vector3i in index:
		if cell.z != storey:
			continue
		for room: String in index[cell]:
			if asked.has(room):
				continue
			asked[room] = true
			if layout.realised(room) or layout.deathtrap(room) or not layout.terrain_of(room) in water \
					or RoomSky.sky_of(catalogue, overlay, room, layout) != RoomSky.OPEN:
				continue
			if not banks_of(catalogue, overlay, layout, room).is_empty():
				found[room] = true
	return found

static func banks_of(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var own: Rect2 = layout.rect_of(id).grow(BANK_TOUCH)
	var reach: float = maxf(own.size.x, own.size.y) * 0.5
	for other: String in RectIndex.near_point(layout, own.get_center(), reach, layout.frame_of(id), layout.storey_of(id) + 1):
		if layout.realised(other) or layout.deathtrap(other) or not own.intersects(layout.rect_of(other)):
			continue
		if RoomSky.sky_of(catalogue, overlay, other, layout) == RoomSky.OPEN:
			found.append(other)
	return found

const BELOW_SHOWN: String = "shown"

static func below_shown(layout: MapLayout, frame: StringName) -> bool:
	if frame == MapLayout.WORLD:
		return false
	return str((layout.space(frame).get("entry", {}) as Dictionary).get("below", "")) == BELOW_SHOWN

static func open_above(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	if not below_shown(layout, frame):
		return false
	var top: int = highest_storey(layout, frame)
	for cell: Vector3i in layout.cells_under(id):
		var falls: int = 0
		for storey: int in range(cell.z + 1, top + 1):
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.deathtrap(str(other)):
					return false
				falls += 1
		if falls == 0:
			return false
	return true

static func highest_storey(layout: MapLayout, frame: StringName) -> int:
	var highest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z > highest:
			highest = cell.z
			first = false
	return highest

const SHAFT_HEADROOM: float = 5.0
const SHAFT_OVERLAP: float = 1.5
const SHAFT_LEAST: float = 0.75

static func shaft_span(layout: MapLayout, id: String, side: int) -> Vector2:
	var frame: StringName = layout.frame_of(id)
	if not Storeys.below_shown(layout, frame) or layout.deathtrap(id) or not MapLayout.unit_room(layout, id):
		return Vector2.ZERO
	var across: Array = layout.beside(id, side)
	if across.is_empty():
		return Vector2.ZERO
	var top: float = -INF
	for other: Variant in across:
		if not layout.deathtrap(str(other)):
			return Vector2.ZERO
		top = maxf(top, layout.ground.stand_height(str(other)))
	top = minf(top + SHAFT_OVERLAP, layout.ground.stand_height(id))
	var foot: float = shaft_floor(layout, str(across[0]))
	var cell: Vector3i = layout.cell_of(id)
	for storey: int in range(cell.z - 1, lowest_storey(layout, frame) - 1, -1):
		var under: String = ""
		for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
			if not layout.deathtrap(str(other)):
				under = str(other)
				break
		if not under.is_empty():
			foot = maxf(foot, layout.ground.stand_height(under) + SHAFT_HEADROOM)
			break
	return Vector2(top, foot) if top - foot >= SHAFT_LEAST else Vector2.ZERO

static func fall_across(layout: MapLayout, id: String, other: String) -> bool:
	if other.is_empty() or not layout.deathtrap(other) or layout.deathtrap(id):
		return false
	return below_shown(layout, layout.frame_of(id))

static func shaft_floor(layout: MapLayout, fall: String) -> float:
	var frame: StringName = layout.frame_of(fall)
	var lowest: int = lowest_storey(layout, frame)
	var found: float = INF
	for cell: Vector3i in layout.cells_under(fall):
		for storey: int in range(cell.z - 1, lowest - 1, -1):
			var floor_here: float = INF
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.deathtrap(str(other)):
					floor_here = minf(floor_here, layout.ground.stand_height(str(other)))
			if floor_here < INF:
				found = minf(found, floor_here)
				break
	if found < INF:
		return found
	var index: Dictionary = layout.index_of(frame)
	for cell: Vector3i in index:
		for other: Variant in index[cell]:
			if not layout.deathtrap(str(other)):
				found = minf(found, layout.ground.stand_height(str(other)))
	return found if found < INF else 0.0

static func lowest_storey(layout: MapLayout, frame: StringName) -> int:
	var lowest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z < lowest:
			lowest = cell.z
			first = false
	return lowest

static func storey_misfit(layout: MapLayout, storey: Array, offset: Vector3i, taken: Dictionary[Vector3i, String],
		cells: Dictionary[String, Vector3i], joins: Array) -> String:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
		var cell: Vector3i = layout.mmapper_cell(room) + offset
		if taken.has(cell):
			return "%s would stand in the cell of %s" % [layout.room_name(room), layout.room_name(taken[cell])]
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		var from_cell: Vector3i
		var to_cell: Vector3i
		if own.has(from) and cells.has(to):
			from_cell = layout.mmapper_cell(from) + offset
			to_cell = cells[to]
		elif own.has(to) and cells.has(from):
			from_cell = cells[from]
			to_cell = layout.mmapper_cell(to) + offset
		else:
			continue
		if to_cell != from_cell + Vector3i(0, 0, rise):
			return "the way %s from %s does not come out %s it" % ["up" if rise > 0 else "down", layout.room_name(from),
				"over" if rise > 0 else "under"]
	return ""

static func storey_level(layout: MapLayout, storey: Array, cells: Dictionary[String, Vector3i], joins: Array, first: int) -> int:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
	var votes: Dictionary[int, int] = {first: 0}
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		if own.has(from) and not own.has(to) and cells.has(to):
			var level: int = cells[to].z - rise - layout.mmapper_cell(from).z
			votes[level] = votes.get(level, 0) + 1
		elif own.has(to) and not own.has(from) and cells.has(from):
			var level: int = cells[from].z + rise - layout.mmapper_cell(to).z
			votes[level] = votes.get(level, 0) + 1
	var best: int = first
	for level: int in votes:
		if votes[level] > votes[best]:
			best = level
	var bounds: Vector2i = storey_bounds(layout, storey, cells, joins)
	if bounds.x <= bounds.y:
		return clampi(best, bounds.x, bounds.y)
	var chosen: int = best
	var least: float = INF
	for level: int in range(bounds.y, bounds.x + 1):
		var cost: float = misdirected(layout, own, cells, joins, level)
		if cost < least - 0.001 or (absf(cost - least) <= 0.001 and absi(level - best) < absi(chosen - best)):
			least = cost
			chosen = level
	return chosen

static func misdirected(layout: MapLayout, own: Dictionary[String, bool], cells: Dictionary[String, Vector3i], joins: Array, level: int) -> float:
	var cost: float = 0.0
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		var from_cell: Vector3i
		var to_cell: Vector3i
		if own.has(from) and not own.has(to) and cells.has(to):
			from_cell = layout.mmapper_cell(from) + Vector3i(0, 0, level)
			to_cell = cells[to]
		elif own.has(to) and not own.has(from) and cells.has(from):
			from_cell = cells[from]
			to_cell = layout.mmapper_cell(to) + Vector3i(0, 0, level)
		else:
			continue
		var climb: int = (to_cell.z - from_cell.z) * rise
		if climb > 0:
			continue
		if climb < 0:
			cost += 2.0
		elif maxi(absi(to_cell.x - from_cell.x), absi(to_cell.y - from_cell.y)) <= ONE_LEVEL_NEAR:
			cost += 0.75
		else:
			cost += 2.0
	return cost

const ONE_LEVEL_NEAR: int = 3

const UNBOUNDED: int = 1 << 20

static func storey_bounds(layout: MapLayout, storey: Array, cells: Dictionary[String, Vector3i], joins: Array) -> Vector2i:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
	var low: int = -UNBOUNDED
	var high: int = UNBOUNDED
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		if own.has(from) and not own.has(to) and cells.has(to):
			var level: int = cells[to].z - layout.mmapper_cell(from).z
			if rise > 0:
				high = mini(high, level - 1)
			else:
				low = maxi(low, level + 1)
		elif own.has(to) and not own.has(from) and cells.has(from):
			var level: int = cells[from].z - layout.mmapper_cell(to).z
			if rise > 0:
				low = maxi(low, level + 1)
			else:
				high = mini(high, level - 1)
	return Vector2i(low, high)

static func free_offset(layout: MapLayout, storey: Array, taken: Dictionary[Vector3i, String], level: int = 0,
		bounds: Vector2i = Vector2i(-UNBOUNDED, UNBOUNDED)) -> Vector3i:
	var levels: int = layout.settings.storey_levels
	if bounds.x > bounds.y:
		bounds = Vector2i(bounds.y, bounds.x)
	var bounded: bool = bounds.x > -UNBOUNDED or bounds.y < UNBOUNDED
	var start: int = clampi(level, bounds.x, bounds.y) if bounded else level
	var reach: int = levels * 2 + 1 if not bounded else levels * 2 + 1 + taken.size() * 2
	for k: int in range(reach):
		var step: int = 0 if k == 0 else (k + 1) / 2 * (1 if k % 2 == 1 else -1)
		var at: int = start + step
		if bounded and (at < bounds.x or at > bounds.y):
			continue
		var offset := Vector3i(0, 0, at)
		var free: bool = true
		for room: String in storey:
			if taken.has(layout.mmapper_cell(room) + offset):
				free = false
				break
		if free:
			return offset
	return Vector3i(0, 0, level + levels + 1)

static func place_vertical(layout: MapLayout, record: Dictionary, ways: Dictionary = {}) -> void:
	var entry: Dictionary = record["entry"]
	var hand: Dictionary = record.get("hand", entry)
	var front: Dictionary = layout.front_way(record["id"])
	var front_room: String = str(front["room"])
	var way: String = str(front["dir"])
	var parent: StringName = record["parent"]
	var entrance: String = str(front["to"])
	var fit: Dictionary = LayoutPlacement.stated_fit(layout, entry, front_room)
	var front_cell: Vector3i = layout.cell_of(front_room)
	var level: int = front_cell.z + (1 if way == "up" else -1)
	LayoutPlacement.set_door(layout, record, -1)
	record["inside"] = true
	var seated: bool = ways.has("outside") and not (ways["outside"] as Dictionary).is_empty() and not fit.has("at")
	var spot: Array = WayShape.EXITS[way]["at"]
	var found: Vector2 = way_spot(layout, front_room, ways["outside"]) if seated else Vector2(float(spot[0]), float(spot[1]))
	var stated: Dictionary = LayoutPlacement.hand_footprint(fit, {"at": found, "size": Vector2.ONE * layout.settings.stairwell_spot, "facing": 0.0})
	var at: Vector2 = stated["at"]
	var size: Vector2 = stated["size"]
	var facing: float = stated["facing"]
	record["footprint_by"] = "hand" if bool(stated["by_hand"]) else "stairwell"
	var front_units: Vector3 = RectIndex.units(front_cell)
	var origin: Vector2 = layout.centre_of(front_room)
	LayoutPlacement.put_fit(record, origin, at, size, facing)
	var centre: Vector3 = Vector3(origin.x * Grid.SIZE, front_units.y, -origin.y * Grid.SIZE) + Vector3(at.x, 0.0, -at.y)
	if absf(at.x) >= Grid.SIZE * 0.5 or absf(at.y) >= Grid.SIZE * 0.5:
		var middle: Vector2 = origin + at / Grid.SIZE
		var half: Vector2 = size / Grid.SIZE * 0.5
		for y: int in range(floori(middle.y - half.y + 0.5), ceili(middle.y + half.y - 0.5) + 1):
			for x: int in range(floori(middle.x - half.x + 0.5), ceili(middle.x + half.x - 0.5) + 1):
				SpaceNesting.touch(layout, parent, Vector3i(x, y, front_cell.z), record["id"])
	var storey: Array[String] = SpaceNesting.members_at(layout, record["id"], int(record["front_level"]))
	var entrance_cell: Vector3i = layout.places.local[entrance]
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for room: String in storey:
		var cell: Vector3i = layout.places.local[room]
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	var stairwell := Vector2(origin.x + at.x / Grid.SIZE, origin.y + at.y / Grid.SIZE)
	var reach: Vector2 = entrance_reach(layout, entrance, ways.get("inside", {})) if seated else Vector2.ZERO
	var meet: bool = seated and not (ways.get("inside", {}) as Dictionary).is_empty()
	var best: float = storey_fit(layout, parent, stairwell, reach, low, high, entrance_cell, level)
	if meet and best <= 0.0 and not reach.is_zero_approx():
		var middle: float = storey_fit(layout, parent, stairwell, Vector2.ZERO, low, high, entrance_cell, level)
		if middle > 0.0:
			best = middle
			reach = Vector2.ZERO
			meet = false
	record["seated"] = seated
	record["ways_meet"] = meet
	record["reach"] = reach
	record["fit"] = best
	var scale: float = best if best > 0.0 else 1.0
	if entry.has("scale"):
		scale = clampf(float(entry["scale"]), 0.01, 1.0)
	record["scale"] = scale
	if SpaceSchema.says_display(hand):
		record["display"] = SpaceSchema.said_display(entry)
		record["display_by"] = "hand"
	else:
		record["display"] = "miniature" if best >= layout.settings.miniature_floor else "portal"
		record["display_by"] = "fit over its front room" if way == "up" else "fit under its front room"
	var over: Vector2 = stairwell - reach * scale / Grid.SIZE
	if record["display"] == "miniature":
		if not layout.claimed.vertical.has(parent):
			layout.claimed.vertical[parent] = {}
		for y: int in range(floori(over.y + (low.y - entrance_cell.y - 0.5) * scale + 0.501), ceili(over.y + (high.y - entrance_cell.y + 0.5) * scale - 0.501) + 1):
			for x: int in range(floori(over.x + (low.x - entrance_cell.x - 0.5) * scale + 0.501), ceili(over.x + (high.x - entrance_cell.x + 0.5) * scale - 0.501) + 1):
				(layout.claimed.vertical[parent] as Dictionary)[Vector3i(x, y, level)] = record["id"]
	var target := Vector3(centre.x - reach.x * scale, level * Grid.LEVEL_HEIGHT, centre.z + reach.y * scale)
	var basis := Basis.from_scale(Vector3.ONE * scale)
	record["level"] = {"floor": "room" if parent == MapLayout.WORLD else "none", "land": 0.0, "on_ground": false,
		"transform": Transform3D(basis, target - basis * RectIndex.units(entrance_cell)),
		"placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre), "centre": centre}
	LayoutPlacement.legend_placed(record)

static func storey_fit(layout: MapLayout, parent: StringName, stairwell: Vector2, reach: Vector2, low: Vector2i, high: Vector2i,
		entrance: Vector3i, level: int) -> float:
	for scale: float in layout.settings.vertical_scales:
		var over: Vector2 = stairwell - reach * scale / Grid.SIZE
		var west: float = over.x + (low.x - entrance.x - 0.5) * scale
		var east: float = over.x + (high.x - entrance.x + 0.5) * scale
		var south: float = over.y + (low.y - entrance.y - 0.5) * scale
		var north: float = over.y + (high.y - entrance.y + 0.5) * scale
		var free: bool = true
		for y: int in range(floori(south + 0.5 + 0.001), ceili(north - 0.5 - 0.001) + 1):
			for x: int in range(floori(west + 0.5 + 0.001), ceili(east - 0.5 - 0.001) + 1):
				var cell := Vector3i(x, y, level)
				if not layout.cell_free(parent, cell) or (layout.claimed.vertical.has(parent) and (layout.claimed.vertical[parent] as Dictionary).has(cell)):
					free = false
					break
			if not free:
				break
		if free:
			return scale
	return 0.0

static func way_spot(layout: MapLayout, id: String, place: Dictionary) -> Vector2:
	var at: Array = place.get("at", [0.0, 0.0])
	var dims: Vector2 = layout.dims_of(id)
	return Vector2(float(at[0]) * dims.x, float(at[1]) * dims.y)

static func entrance_reach(layout: MapLayout, entrance: String, place: Dictionary) -> Vector2:
	var cell: Vector3i = layout.cell_of(entrance)
	var middle: Vector2 = (layout.centre_of(entrance) - Vector2(cell.x, cell.y)) * Grid.SIZE
	if place.is_empty():
		return middle
	return middle + way_spot(layout, entrance, place)

static func vertical_ways(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, cache: Dictionary = {},
		layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = (layout if layout != null else catalogue.layout).front_way(record["id"])
	var way: String = str(front.get("dir", ""))
	var front_room: String = str(front.get("room", ""))
	var entrance: String = str(front.get("to", ""))
	if not way in MapLayout.VERTICAL or not catalogue.rooms.has(front_room):
		return {}
	var asked: Array[String] = [way]
	var result: Dictionary = {"outside": RoomLayout.resolve(catalogue, overlay, front_room, asked, cache, layout).get("exit:" + way, {})}
	var back: String = "down" if way == "up" else "up"
	if catalogue.rooms.has(entrance) and front_room in ExitRule.of_room(catalogue.rooms, entrance, back):
		var returning: Array[String] = [back]
		result["inside"] = RoomLayout.resolve(catalogue, overlay, entrance, returning, cache, layout).get("exit:" + back, {})
	return result

static func vertical_seating(layout: MapLayout) -> Array[StringName]:
	var seating: Array[StringName] = []
	for id: StringName in layout.frames.order:
		var front: Dictionary = layout.front_way(id)
		if str(front.get("dir", "")) in MapLayout.VERTICAL and layout.rooms.has(str(front.get("room", ""))):
			seating.append(id)
	return seating

static func resolve_vertical(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay,
		seating: Array[StringName]) -> Dictionary[StringName, Dictionary]:
	var ways: Dictionary[StringName, Dictionary] = {}
	var placed: Dictionary = {}
	for id: StringName in seating:
		ways[id] = vertical_ways(catalogue, overlay, layout.frames.spaces[id], placed, layout)
	return ways

static func spots_text(vertical: Dictionary) -> String:
	var ways: Dictionary = vertical.get("ways", {})
	var ids: Array = ways.keys()
	ids.sort()
	var lines: PackedStringArray = []
	for id: Variant in ids:
		var exact := PackedFloat64Array()
		var ends: PackedStringArray = []
		for end: String in ["outside", "inside"]:
			var at: Array = ((ways[id] as Dictionary).get(end, {}) as Dictionary).get("at", [])
			if not at.is_empty():
				ends.append(end)
				exact.append(float(at[0]))
				exact.append(float(at[1]))
		lines.append("%s|%s|%s" % [id, ",".join(ends), exact.to_byte_array().hex_encode()])
	return "\n".join(lines)

static func prepare_vertical(catalogue: MapCatalogue, overlay: MapOverlay, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	if layout == null or catalogue.discovery.enabled:
		return {}
	var seating: Array[StringName] = Storeys.vertical_seating(layout)
	return {"key": Storeys.prepared_key(layout, catalogue, overlay), "seating": seating,
		"ways": Storeys.resolve_vertical(layout, catalogue, overlay, seating)}

static func prepared_key(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	return {"catalogue": catalogue.get_instance_id(), "overlay": overlay.get_instance_id() if overlay != null else 0,
		"said": overlay.data.hash() if overlay != null else 0,
		"layout": layout.get_instance_id(), "version": layout.version, "elevation_version": layout.elevation_version,
		"surface_version": layout.surface_version, "realised": layout.realised_any()}

static func prepared_holds(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, prepared: Dictionary, seating: Array[StringName]) -> bool:
	if catalogue.discovery.enabled or not prepared.has("key") or not prepared.has("ways"):
		return false
	return prepared["key"] == prepared_key(layout, catalogue, overlay) and prepared.get("seating", []) == seating

static func rebind_prepared(prepared: Dictionary, before: MapOverlay, after: MapOverlay) -> bool:
	if prepared.is_empty() or before == null or after == null or not prepared.get("key") is Dictionary:
		return false
	var key: Dictionary = prepared["key"]
	if int(key.get("overlay", 0)) != before.get_instance_id():
		return false
	if is_same(before, after):
		if int(key.get("said", 0)) != before.data.hash():
			return false
	elif not OverlayCopies.said_same(before, after) or not is_same(before.found, after.found) or before.seeding != after.seeding:
		return false
	key["overlay"] = after.get_instance_id()
	return true

static func column_reach(layout: MapLayout, frame: StringName, front_cell: Vector3i, normal: Vector3i, tangent: Vector3i, column: int, most: int) -> int:
	var free: int = 0
	while free < most and layout.cell_free(frame, front_cell + normal * (free + 1) + tangent * column) \
			and layout.in_miniature(frame, front_cell + normal * (free + 1) + tangent * column):
		free += 1
	return free
