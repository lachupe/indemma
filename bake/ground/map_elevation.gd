extends RefCounted


const NEAR: int = 3
const STOREY: float = Grid.LEVEL_HEIGHT
const RAMP: float = STOREY * 0.5
const SAME: float = 0.05
const GRID_WALK: float = 2.4
const GRID_STEEP: float = 6.9
const CLIFF: float = 5.0
static func whole_cells(layout: MapLayout, id: String) -> bool:
	var rect: Rect2 = layout.rect_of(id)
	for value: float in [rect.position.x + 0.5, rect.position.y + 0.5, rect.size.x, rect.size.y]:
		if absf(value - roundf(value)) > 0.001:
			return false
	return true
const LEVEL_MIDDLE: float = 4.4
const HAND_REACH: float = 2.0 * Grid.LEVEL_HEIGHT
const KINDS: Dictionary = {
	"terrain": {"title": "outdoor terrain step", "raised": true},
	"ramp": {"title": "underground ramp", "raised": true},
	"shaft": {"title": "underground shaft", "raised": true},
	"tree": {"title": "tree", "raised": true},
	"cave": {"title": "cave mouth", "raised": true},
	"water": {"title": "water", "raised": true},
	"storey": {"title": "indoor storey left flat", "raised": false},
	"built": {"title": "built stair or wall in the open", "raised": false},
	"entrance": {"title": "building entrance up or down", "raised": false},
	"cellar": {"title": "cellar or crypt under a building", "raised": false},
	"roof": {"title": "roof or balcony", "raised": false},
}


static func on_grid(layout: MapLayout, id: String) -> bool:
	return layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0

static func across(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	if not BuildClock.on:
		return _across_body(catalogue, id, side, on)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _across_body(catalogue, id, side, on)
	BuildClock.leave(&"MapElevation.across", clock_at)
	return result

static func _across_body(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	if on_grid(layout, id):
		return {}
	var beyond: Array = layout.beside(id, side)
	if beyond.is_empty():
		return {}
	var other: String = LayoutLand.facing_in(layout, id, beyond)
	var rise: float = layout.ground.raise_of(other) - layout.ground.raise_of(id)
	var ground: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
	var joined: bool = joined_across(catalogue, id, side, other) or eased_between(layout, id, other) \
		or squeezed(catalogue, id, other, layout)
	var ledge: bool = ledge_between(layout, id, other)
	var cliff: bool = not joined and (absf(ground) > face_step(layout, id, other) or ledge)
	var climb: bool = false
	for direction: String in ["up", "down"]:
		climb = climb or other in ExitRule.of_room(catalogue.rooms, id, direction) or id in ExitRule.of_room(catalogue.rooms, other, direction)
	var open_air: bool = not joined and not LayoutLand.river_under(layout, id).is_empty()
	return {"room": other, "rise": rise, "ground": ground, "joined": joined, "face": not joined and not open_air and (absf(rise) > SAME or cliff),
		"climb": climb, "held": "", "plinth": false, "ledge": ledge,
		"rocky": ledge or LayoutLand.has_ledge(layout, id) or LayoutLand.has_ledge(layout, other)}

const LAND_FACE: float = 16.0
const LAND_FACE_TERRAIN: Array[String] = ["MOUNTAINS", "HILLS", "FIELD", "FOREST", "BRUSH", "ROAD"]
const ROCK_FACE_TERRAIN: Array[String] = ["MOUNTAINS"]
const ROCK_FACE: float = 2.0 * CLIFF
static func face_step(layout: MapLayout, id: String, other: String) -> float:
	var terrains: Array[String] = []
	for room: String in [id, other]:
		if room.is_empty():
			continue
		if layout.frame_of(room) != MapLayout.WORLD or absf(layout.ground.raise_of(room)) > SAME:
			return 2.0 * CLIFF
		terrains.append(layout.terrain_of(room))
	var rock: bool = false
	for terrain: String in terrains:
		if not terrain in LAND_FACE_TERRAIN:
			return 2.0 * CLIFF
		rock = rock or terrain in ROCK_FACE_TERRAIN
	return ROCK_FACE if rock else LAND_FACE

const CLIFF_REACH: Vector3 = Vector3(0.6, 0.2, 4.0)
const CLIFF_FORWARD: float = 1.8
const CLIFF_SHOULDER: Vector2 = Vector2(0.8, 4.0)
const CLIFF_SHOULDER_PLAIN: float = 0.8
const FALL_REACH: float = 1.0
const FACE_CLEAR: float = 0.3

static func ledge_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LayoutLand.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LayoutLand.border_way(layout, str(pair[0]), "up")
		if bool(way.get("ledge", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false

static func eased_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LayoutLand.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LayoutLand.border_way(layout, str(pair[0]), "up")
		if bool(way.get("eased", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false

static func squeezed(catalogue: MapCatalogue, id: String, other: String, on: MapLayout = null) -> bool:
	var layout: MapLayout = on if on != null else catalogue.layout
	if other.is_empty() or not (ReliefScale.lone(layout, id) or ReliefScale.lone(layout, other)):
		return false
	if holds_level(layout, id) or holds_level(layout, other) or ledge_between(layout, id, other):
		return false
	for direction: String in ["up", "down"]:
		if other in ExitRule.of_room(catalogue.rooms, id, direction) or id in ExitRule.of_room(catalogue.rooms, other, direction):
			return false
	return true

static func joined_across(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	return other in ExitRule.of_room(catalogue.rooms, id, Grid.SIDES[side]) \
		or id in ExitRule.of_room(catalogue.rooms, other, Grid.SIDES[(side + 2) % 4])

static func continuous(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if joined_across(catalogue, id, side, other) or eased_between(layout, id, other) or squeezed(catalogue, id, other):
		return true
	if ledge_between(layout, id, other):
		return false
	return absf(layout.ground.raise_of(other) - layout.ground.raise_of(id)) < SAME \
		and absf(layout.ground.room_floor(other) - layout.ground.room_floor(id)) <= face_step(layout, id, other)

static func controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	if on_grid(layout, id):
		return PackedFloat32Array()
	var land: bool = layout.has_land()
	if not layout.has_elevation() and not land:
		return PackedFloat32Array()
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var raised: float = layout.ground.raise_of(id)
	var own: float = layout.ground.room_floor(id)
	if holds_level(layout, id):
		return PackedFloat32Array()
	var watery: bool = water_level(layout, id)
	var ground_of: Dictionary = {"own": own, "watery": watery}
	if not by_cell(layout, id):
		return controls_by_point(catalogue, id, ground_of)
	var around: Array[String] = []
	var any: bool = land or absf(raised) > 0.0001
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			if dx == 0 and dy == 0:
				room = id
			around.append(room)
			if not room.is_empty() and absf(layout.ground.raise_of(room)) > 0.0001:
				any = true
	if not any:
		return PackedFloat32Array()
	var edges: Array[float] = []
	for side: int in range(4):
		var index: int = [3, 7, 5, 1][side]
		edges.append(side_height(catalogue, id, side, around[index], layout.around_cell(id, index % 3 - 1, index / 3 - 1), ground_of))
	var corners: Array[float] = []
	for corner: Array in [[3, 7, 6, 0, 1], [5, 7, 8, 2, 1], [5, 1, 2, 2, 3], [3, 1, 0, 0, 3]]:
		var dx: int = int(corner[2]) % 3 - 1
		var dy: int = int(corner[2]) / 3 - 1
		var corner_cells: Array[Vector3i] = [layout.corner_cell(id, dx, dy, Vector2i(dx, 0)),
			layout.corner_cell(id, dx, dy, Vector2i(0, dy)), layout.corner_cell(id, dx, dy, Vector2i(dx, dy))]
		var at_corner: Array[String] = []
		for there: Vector3i in corner_cells:
			at_corner.append(standing_in(layout, layout.rooms_at(frame, there), ""))
		corners.append(corner_height(catalogue, id, at_corner, corner_cells, int(corner[3]), int(corner[4]), ground_of))
	var result := PackedFloat32Array([0.0, edges[0], edges[1], edges[2], edges[3],
		corners[0], corners[1], corners[2], corners[3]])
	for side: int in range(4):
		var index: int = [3, 7, 5, 1][side]
		if abutment(catalogue, id, side, around[index], watery):
			var ends: Array[float] = [corners[[0, 0, 1, 3][side]], corners[[3, 1, 2, 2][side]]]
			result.append_array(PackedFloat32Array([side + ABUTMENT_CODE, -8.0, -ABUTMENT_HALF, 0.0, ends[0], edges[side],
				side + ABUTMENT_CODE, -ABUTMENT_HALF, ABUTMENT_HALF, 0.0, edges[side], edges[side],
				side + ABUTMENT_CODE, ABUTMENT_HALF, 8.0, 0.0, edges[side], ends[1]]))
	return kept_controls(result, raised)

const ABUTMENT_HALF: float = WayShape.DECK_WIDTH / 2.0 + 0.3
const ABUTMENT_CODE: int = 4

static func abutment(catalogue: MapCatalogue, id: String, side: int, other: String, watery: bool) -> bool:
	if watery or other.is_empty():
		return false
	var layout: MapLayout = catalogue.layout
	if LayoutLand.river_under(layout, other).is_empty() and not layout.is_deck(other) and not layout.is_bridge(other):
		return false
	return continuous(catalogue, id, side, other)

static func kept_controls(result: PackedFloat32Array, raised: float) -> PackedFloat32Array:
	if absf(raised) > 0.0001:
		return result
	for value: float in result:
		if absf(value) > 0.0001:
			return result
	return PackedFloat32Array()

static func standing_in(layout: MapLayout, there: Array, asker: String) -> String:
	return LayoutLand.facing_in(layout, asker, there)

static func side_height(catalogue: MapCatalogue, id: String, side: int, other: String, beyond: Vector3i, ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var own: float = ground_of["own"]
	var watery: bool = ground_of["watery"]
	if other.is_empty():
		return 0.0
	if not continuous(catalogue, id, side, other):
		return 0.0
	if not watery and (holds_level(layout, other) or not LayoutLand.river_under(layout, other).is_empty() or layout.is_deck(other)
			or layout.is_bridge(other)):
		return layout.ground.room_floor(other) - own
	if watery != water_level(layout, other):
		return 0.0 if watery else layout.ground.room_floor(other) - own
	return (layout.ground.room_floor(other) - own) * 0.5

static func corner_height(catalogue: MapCatalogue, id: String, at_corner: Array[String], corner_cells: Array[Vector3i],
		first_side: int, second_side: int, ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var own: float = ground_of["own"]
	var watery: bool = ground_of["watery"]
	var first: String = at_corner[0]
	var second: String = at_corner[1]
	var diagonal: String = at_corner[2]
	var links: Array[Array] = [[id, first_side, first], [id, second_side, second],
		[first, second_side, diagonal], [second, first_side, diagonal]]
	var reached: Dictionary[String, bool] = {id: true}
	var grew: bool = true
	while grew:
		grew = false
		for link: Array in links:
			var a: String = link[0]
			var b: String = link[2]
			if a.is_empty() or b.is_empty() or reached.has(a) == reached.has(b):
				continue
			var from: String = a if reached.has(a) else b
			var to: String = b if reached.has(a) else a
			var side: int = int(link[1]) if from == a else (int(link[1]) + 2) % 4
			if continuous(catalogue, from, side, to):
				reached[to] = true
				grew = true
	var held: float = NAN
	for room: String in reached:
		if holds_level(layout, room) and not watery:
			held = layout.ground.room_floor(room)
			break
	if is_nan(held):
		var water_total: float = 0.0
		var water_rooms: int = 0
		for room: String in reached:
			if water_level(layout, room):
				water_total += layout.ground.room_floor(room)
				water_rooms += 1
		if water_rooms > 0 and water_rooms < reached.size():
			held = water_total / water_rooms
	if not is_nan(held):
		return held - own
	var total: float = 0.0
	for room: String in reached:
		total += layout.ground.room_floor(room)
	return total / reached.size() - own

static func by_cell(layout: MapLayout, id: String) -> bool:
	if not BuildClock.on:
		return _by_cell_body(layout, id)
	var clock_at: int = BuildClock.enter()
	var result: bool = _by_cell_body(layout, id)
	BuildClock.leave(&"MapElevation.by_cell", clock_at)
	return result

static func _by_cell_body(layout: MapLayout, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	if not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)):
		return false
	var frame: StringName = layout.frame_of(id)
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				if not whole_cells(layout, str(other)):
					return false
	return true

const PROBE: float = 0.03

static func rooms_holding(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	if not BuildClock.on:
		return _rooms_holding_body(layout, frame, storey, point)
	var clock_at: int = BuildClock.enter()
	var result: Array = _rooms_holding_body(layout, frame, storey, point)
	BuildClock.leave(&"MapElevation.rooms_holding", clock_at)
	return result

static func _rooms_holding_body(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	var found: Array = []
	for other: Variant in layout.rooms_at(frame, RectIndex.cell_at(point, storey)):
		if layout.rect_of(str(other)).has_point(point):
			found.append(other)
	return found

static func controls_by_point(catalogue: MapCatalogue, id: String, ground_of: Dictionary) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var knots: Dictionary = {}
	var stretches: Array = []
	var middles: Array[float] = []
	var any: bool = layout.has_land() or absf(layout.ground.raise_of(id)) > 0.0001
	for side: int in range(4):
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var span: Vector2 = RoomFacts.side_span(rect, side)
		var line: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]
		var across: Array = []
		var seen: Dictionary[String, bool] = {}
		var cuts: Array[float] = [span.x, span.y]
		var strip: Rect2 = RectIndex.side_strip(rect, side)
		for there: Vector3i in RectIndex.rect_cells(strip, storey):
			for other: Variant in layout.rooms_at(frame, there):
				var key: String = str(other)
				if key == id or seen.has(key):
					continue
				seen[key] = true
				var theirs: Rect2 = layout.rect_of(key)
				var shared: Vector2 = RectIndex.overlap_along(rect, theirs, side)
				if not theirs.intersects(strip) or shared.y - shared.x <= MapLayout.RECT_EPSILON:
					continue
				across.append([key, shared])
				if absf(layout.ground.raise_of(key)) > 0.0001:
					any = true
				for at: float in [shared.x, shared.y]:
					if at > span.x + MapLayout.RECT_EPSILON and at < span.y - MapLayout.RECT_EPSILON:
						cuts.append(at)
		cuts.sort()
		var runs: Array = []
		for k: int in range(cuts.size() - 1):
			if cuts[k + 1] - cuts[k] <= MapLayout.RECT_EPSILON:
				continue
			var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
			var holding: Array = []
			for entry: Array in across:
				var shared: Vector2 = entry[1]
				if shared.x <= middle and middle <= shared.y:
					holding.append(entry[0])
			var other: String = standing_in(layout, holding, id)
			if not runs.is_empty() and str((runs.back() as Array)[2]) == other:
				var last: Array = runs.back()
				last[1] = cuts[k + 1]
			else:
				runs.append([cuts[k], cuts[k + 1], other])
		var here: Array = []
		for run: Array in runs:
			var middle: float = (float(run[0]) + float(run[1])) * 0.5
			var point: Vector2 = (Vector2(line, middle) if side % 2 == 0 else Vector2(middle, line)) + normal * PROBE
			var height: float = side_height(catalogue, id, side, str(run[2]), RectIndex.cell_at(point, storey), ground_of)
			here.append([float(run[0]), float(run[1]), height, knot_height(catalogue, id, side, line, float(run[0]), knots, ground_of),
				knot_height(catalogue, id, side, line, float(run[1]), knots, ground_of)])
		stretches.append(here)
		middles.append(stretch_height(here, (span.x + span.y) * 0.5))
	if not any:
		return PackedFloat32Array()
	var west: Array = stretches[0]
	var east: Array = stretches[2]
	var result := PackedFloat32Array([0.0, middles[0], middles[1], middles[2], middles[3],
		float((west.back() as Array)[4]), float((east.back() as Array)[4]), float((east.front() as Array)[3]),
		float((west.front() as Array)[3])])
	for side: int in range(4):
		var here: Array = stretches[side]
		if here.size() == 1:
			continue
		for stretch: Array in here:
			var ends: Array[float] = []
			for at: float in [float(stretch[0]), float(stretch[1])]:
				ends.append((at - centre.x) / rect.size.x * Grid.SIZE if side % 2 == 1
					else -(at - centre.y) / rect.size.y * Grid.SIZE)
			var heights: Array[float] = [float(stretch[3]), float(stretch[4])]
			if ends[0] > ends[1]:
				ends.reverse()
				heights.reverse()
			result.append_array(PackedFloat32Array([side, ends[0], ends[1], float(stretch[2]), heights[0], heights[1]]))
	return kept_controls(result, layout.ground.raise_of(id))

static func stretch_height(stretches: Array, along: float) -> float:
	for stretch: Array in stretches:
		if along >= float(stretch[0]) - MapLayout.RECT_EPSILON and along <= float(stretch[1]) + MapLayout.RECT_EPSILON:
			return piece_height(float(stretch[0]), float(stretch[1]), float(stretch[2]), float(stretch[3]), float(stretch[4]), along)
	return 0.0

static func piece_height(from: float, to: float, middle: float, at_from: float, at_to: float, along: float) -> float:
	var centre: float = (from + to) * 0.5
	var half: float = maxf((to - from) * 0.5, 0.0001)
	var t: float = absf(along - centre) / half
	var outward: float = 1.0 if along >= centre else -1.0
	var end: float = at_to if along >= centre else at_from
	return hermite(middle, end, limited_slope(middle - at_from, at_to - middle) * outward, end - middle, t)

static func hermite(v0: float, v1: float, m0: float, m1: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return v0 * (1.0 - 3.0 * t2 + 2.0 * t3) + v1 * (3.0 * t2 - 2.0 * t3) + m0 * (t - 2.0 * t2 + t3) + m1 * (t3 - t2)

static func limited_slope(before: float, after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	return 2.0 * before * after / (before + after)

static func knot_height(catalogue: MapCatalogue, id: String, side: int, line: float, along: float, knots: Dictionary,
		ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var point: Vector2 = Vector2(line, along) if side % 2 == 0 else Vector2(along, line)
	var key := Vector2(snappedf(point.x, 0.0001), snappedf(point.y, 0.0001))
	if knots.has(key):
		return knots[key]
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var inward: float = 1.0 if rect.has_point(point - normal * PROBE + tangent * PROBE) else -1.0
	var quarters: Array[Vector2] = [point + normal * PROBE + tangent * PROBE * inward,
		point - normal * PROBE - tangent * PROBE * inward, point + normal * PROBE - tangent * PROBE * inward]
	var at_corner: Array[String] = []
	var cells: Array[Vector3i] = []
	for quarter: Vector2 in quarters:
		at_corner.append(standing_in(layout, rooms_holding(layout, frame, storey, quarter), ""))
		cells.append(RectIndex.cell_at(quarter, storey))
	var along_side: int = (3 if inward > 0.0 else 1) if side % 2 == 0 else (0 if inward > 0.0 else 2)
	var height: float = corner_height(catalogue, id, at_corner, cells, side, along_side, ground_of)
	knots[key] = height
	return height

static func water_level(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD \
		and layout.terrain_of(id) in Vocab.terrain("open_water") and absf(layout.ground.raise_of(id)) <= SAME and not layout.is_deck(id)

static func level_floor(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and layout.built_or_dug(id) \
		and absf(layout.ground.raise_of(id)) <= SAME and not layout.deathtrap(id)

static func holds_level(layout: MapLayout, id: String) -> bool:
	return level_floor(layout, id) or layout.realised(id)

static func lift_at(relief: PackedFloat32Array, base: int, local: Vector2, level_middle: bool = false) -> float:
	if relief.size() < base + 9:
		return 0.0
	if level_middle:
		var share_x: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.x))
		var share_z: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.y))
		var keep: float = 1.0 - (1.0 - share_x * share_x * share_x) * (1.0 - share_z * share_z * share_z)
		return relief[base] + (lift_at(relief, base, local) - relief[base]) * keep
	var east: bool = local.x >= 0.0
	var south: bool = local.y >= 0.0
	var tx: float = absf(local.x) / (Grid.SIZE * 0.5)
	var ty: float = absf(local.y) / (Grid.SIZE * 0.5)
	var centre: float = relief[base]
	var across_x: float = relief[base + (3 if east else 1)]
	var opposite_x: float = relief[base + (1 if east else 3)]
	var across_z: float = relief[base + (4 if south else 2)]
	var opposite_z: float = relief[base + (2 if south else 4)]
	var corner: float = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
	var corner_along_x: float = relief[base + ((6 if south else 7) if east else (5 if south else 8))]
	var corner_along_z: float = relief[base + ((8 if south else 5) if east else (7 if south else 6))]
	var middle_x: float = limited_slope(centre - opposite_x, across_x - centre)
	var middle_z: float = limited_slope(centre - opposite_z, across_z - centre)
	if relief.size() > base + 10:
		var held: bool = false
		for side: int in range(4):
			held = held or held_side(relief, base, side)
		var start: float = LEVEL_MIDDLE / (Grid.SIZE * 0.5) if held else 0.0
		var u: float = smoothstep(start, 1.0, tx)
		var v: float = smoothstep(start, 1.0, ty)
		if held:
			u *= u
			v *= v
		var line_x: float = hermite(centre, across_x, middle_x, across_x - centre, tx)
		var line_z: float = hermite(centre, across_z, middle_z, across_z - centre, ty)
		var along_x: float = side_lift(relief, base, 2 if east else 0, local.y)
		var along_z: float = side_lift(relief, base, 3 if south else 1, local.x)
		return (1.0 - u) * line_z + u * along_x + (1.0 - v) * line_x + v * along_z \
			- (centre * (1.0 - u) * (1.0 - v) + across_x * u * (1.0 - v) + across_z * (1.0 - u) * v + corner * u * v)
	var ax: Array[float] = [1.0 - 3.0 * tx * tx + 2.0 * tx * tx * tx, 3.0 * tx * tx - 2.0 * tx * tx * tx]
	var bx: Array[float] = [tx - 2.0 * tx * tx + tx * tx * tx, tx * tx * tx - tx * tx]
	var az: Array[float] = [1.0 - 3.0 * ty * ty + 2.0 * ty * ty * ty, 3.0 * ty * ty - 2.0 * ty * ty * ty]
	var bz: Array[float] = [ty - 2.0 * ty * ty + ty * ty * ty, ty * ty * ty - ty * ty]
	var points: Array = [
		[centre, middle_x, middle_z],
		[across_x, across_x - centre, limited_slope(across_x - corner_along_x, corner - across_x)],
		[across_z, limited_slope(across_z - corner_along_z, corner - across_z), across_z - centre],
		[corner, corner - across_z, corner - across_x],
	]
	var total: float = 0.0
	for k: int in range(4):
		var i: int = k % 2
		var j: int = k / 2
		var point: Array = points[k]
		total += float(point[0]) * ax[i] * az[j] + float(point[1]) * bx[i] * az[j] + float(point[2]) * ax[i] * bz[j]
	return total

static func held_side(relief: PackedFloat32Array, base: int, side: int) -> bool:
	var k: int = base + 10
	while k + 5 < relief.size():
		if int(relief[k]) == side + ABUTMENT_CODE:
			return true
		k += 6
	return false

static func side_lift(relief: PackedFloat32Array, base: int, side: int, along: float) -> float:
	var half: float = Grid.SIZE * 0.5
	var at: float = clampf(along, -half, half)
	var k: int = base + 10
	while k + 5 < relief.size():
		var coded: int = int(relief[k])
		if coded % ABUTMENT_CODE == side and at >= relief[k + 1] - 0.001 and at <= relief[k + 2] + 0.001:
			if coded >= ABUTMENT_CODE:
				var t: float = clampf((at - relief[k + 1]) / maxf(relief[k + 2] - relief[k + 1], 0.0001), 0.0, 1.0)
				return lerpf(relief[k + 4], relief[k + 5], smoothstep(0.0, 1.0, t))
			return piece_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
		k += 6
	var ends: Array = [[5, 8], [5, 6], [6, 7], [8, 7]]
	return piece_height(-half, half, relief[base + 1 + side], relief[base + int(ends[side][0])], relief[base + int(ends[side][1])], along)

static func title_of(kind: String) -> String:
	return str((KINDS.get(kind, {}) as Dictionary).get("title", kind))


