extends RefCounted


const NEAR: int = 3
const STOREY: float = Grid.LEVEL_HEIGHT
const RAMP: float = STOREY * 0.5
const GRID_WALK: float = 2.4
const GRID_STEEP: float = 6.9
const CLIFF: float = 5.0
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


static func across(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	if not BuildClock.on:
		return _across_body(catalogue, id, side, on)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _across_body(catalogue, id, side, on)
	BuildClock.leave(&"MapElevation.across", clock_at)
	return result

static func _across_body(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	if ElevationRead.on_grid(layout, id):
		return {}
	var beyond: Array = layout.beside(id, side)
	if beyond.is_empty():
		return {}
	var other: String = LandRead.facing_in(layout, id, beyond)
	var rise: float = layout.ground.raise_of(other) - layout.ground.raise_of(id)
	var ground: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
	if layout.lifted.lifts.has(id) or layout.lifted.lifts.has(other):
		rise = ground
	var joined: bool = ElevationRead.joined_across(catalogue, id, side, other) or ElevationRead.eased_between(layout, id, other) \
		or squeezed(catalogue, id, other, layout)
	var ledge: bool = ElevationRead.ledge_between(layout, id, other)
	var cliff: bool = not joined and (absf(ground) > face_step(layout, id, other) or ledge)
	var climb: bool = false
	for direction: String in ["up", "down"]:
		climb = climb or other in catalogue.room_table.leads(id, direction) or id in catalogue.room_table.leads(other, direction)
	var open_air: bool = not joined and not MapLayout.river_under(layout, id).is_empty()
	return {"room": other, "rise": rise, "ground": ground, "joined": joined, "face": not joined and not open_air and (absf(rise) > ElevationRead.SAME or cliff),
		"climb": climb, "held": "", "plinth": false, "ledge": ledge,
		"rocky": ledge or LandRead.has_ledge(layout, id) or LandRead.has_ledge(layout, other)}

const LAND_FACE: float = 16.0
const LAND_FACE_TERRAIN: Array[String] = ["MOUNTAINS", "HILLS", "FIELD", "FOREST", "BRUSH", "ROAD"]
const ROCK_FACE_TERRAIN: Array[String] = ["MOUNTAINS"]
const ROCK_FACE: float = 2.0 * CLIFF
static func face_step(layout: MapLayout, id: String, other: String) -> float:
	var terrains: Array[String] = []
	for room: String in [id, other]:
		if room.is_empty():
			continue
		if layout.frame_of(room) != MapLayout.WORLD or absf(layout.ground.raise_of(room)) > ElevationRead.SAME:
			return 2.0 * CLIFF
		terrains.append(layout.terrain_of(room))
	var rock: bool = false
	for terrain: String in terrains:
		if not terrain in LAND_FACE_TERRAIN:
			return 2.0 * CLIFF
		rock = rock or terrain in ROCK_FACE_TERRAIN
	return ROCK_FACE if rock else LAND_FACE

static func holds_level(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	return ElevationRead.level_floor(layout, id) or layout.realised(id) or WayRules.shell_owns(catalogue, id)

const FACE_CLEAR: float = 0.3

static func squeezed(catalogue: MapCatalogue, id: String, other: String, on: MapLayout = null) -> bool:
	var layout: MapLayout = on if on != null else catalogue.layout
	if other.is_empty() or not (ReliefScale.lone(layout, id) or ReliefScale.lone(layout, other)):
		return false
	if holds_level(catalogue, layout, id) or holds_level(catalogue, layout, other) or ElevationRead.ledge_between(layout, id, other):
		return false
	for direction: String in ["up", "down"]:
		if other in catalogue.room_table.leads(id, direction) or id in catalogue.room_table.leads(other, direction):
			return false
	return true

static func continuous(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if ElevationRead.joined_across(catalogue, id, side, other) or ElevationRead.eased_between(layout, id, other) or squeezed(catalogue, id, other):
		return true
	if ElevationRead.ledge_between(layout, id, other):
		return false
	return absf(layout.ground.raise_of(other) - layout.ground.raise_of(id)) < ElevationRead.SAME \
		and absf(layout.ground.room_floor(other) - layout.ground.room_floor(id)) <= face_step(layout, id, other)

static func controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	if ElevationRead.on_grid(layout, id):
		return PackedFloat32Array()
	var land: bool = layout.has_land()
	if not layout.has_elevation() and not land:
		return PackedFloat32Array()
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var raised: float = layout.ground.raise_of(id)
	var own: float = layout.ground.room_floor(id)
	if holds_level(catalogue, layout, id):
		return PackedFloat32Array()
	var watery: bool = ElevationRead.water_level(layout, id)
	var ground_of: Dictionary = {"own": own, "watery": watery}
	if not ElevationRead.by_cell(layout, id):
		return controls_by_point(catalogue, id, ground_of)
	var around: Array[String] = []
	var any: bool = land or absf(raised) > 0.0001
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = ElevationRead.standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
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
			at_corner.append(ElevationRead.standing_in(layout, layout.rooms_at(frame, there), ""))
		corners.append(corner_height(catalogue, id, at_corner, corner_cells, int(corner[3]), int(corner[4]), ground_of))
	var result := PackedFloat32Array([0.0, edges[0], edges[1], edges[2], edges[3],
		corners[0], corners[1], corners[2], corners[3]])
	for side: int in range(4):
		var index: int = [3, 7, 5, 1][side]
		if abutment(catalogue, id, side, around[index], watery):
			var ends: Array[float] = [corners[[0, 0, 1, 3][side]], corners[[3, 1, 2, 2][side]]]
			result.append_array(PackedFloat32Array([side + ReliefMaths.ABUTMENT_CODE, -8.0, -abutment_half(), 0.0, ends[0], edges[side],
				side + ReliefMaths.ABUTMENT_CODE, -abutment_half(), abutment_half(), 0.0, edges[side], edges[side],
				side + ReliefMaths.ABUTMENT_CODE, abutment_half(), 8.0, 0.0, edges[side], ends[1]]))
	return kept_controls(result, raised)

static func abutment_half() -> float:
	return WayShape.deck_width() / 2.0 + 0.3

static func abutment(catalogue: MapCatalogue, id: String, side: int, other: String, watery: bool) -> bool:
	if watery or other.is_empty():
		return false
	var layout: MapLayout = catalogue.layout
	if MapLayout.river_under(layout, other).is_empty() and not layout.is_deck(other) and not layout.is_bridge(other):
		return false
	return continuous(catalogue, id, side, other)

static func kept_controls(result: PackedFloat32Array, raised: float) -> PackedFloat32Array:
	if absf(raised) > 0.0001:
		return result
	for value: float in result:
		if absf(value) > 0.0001:
			return result
	return PackedFloat32Array()

static func side_height(catalogue: MapCatalogue, id: String, side: int, other: String, beyond: Vector3i, ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var own: float = ground_of["own"]
	var watery: bool = ground_of["watery"]
	if other.is_empty():
		return 0.0
	if not continuous(catalogue, id, side, other):
		return 0.0
	if not watery and (holds_level(catalogue, layout, other) or not MapLayout.river_under(layout, other).is_empty() or layout.is_deck(other)
			or layout.is_bridge(other)):
		return layout.ground.room_floor(other) - own
	if watery != ElevationRead.water_level(layout, other):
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
		if holds_level(catalogue, layout, room) and not watery:
			held = layout.ground.room_floor(room)
			break
	if is_nan(held):
		var water_total: float = 0.0
		var water_rooms: int = 0
		for room: String in reached:
			if ElevationRead.water_level(layout, room):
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
		var span: Vector2 = RoomSpots.side_span(rect, side)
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
			var other: String = ElevationRead.standing_in(layout, holding, id)
			if not runs.is_empty() and str((runs.back() as Array)[2]) == other:
				var last: Array = runs.back()
				last[1] = cuts[k + 1]
			else:
				runs.append([cuts[k], cuts[k + 1], other])
		var here: Array = []
		for run: Array in runs:
			var middle: float = (float(run[0]) + float(run[1])) * 0.5
			var point: Vector2 = (Vector2(line, middle) if side % 2 == 0 else Vector2(middle, line)) + normal * ElevationRead.PROBE
			var height: float = side_height(catalogue, id, side, str(run[2]), RectIndex.cell_at(point, storey), ground_of)
			here.append([float(run[0]), float(run[1]), height, knot_height(catalogue, id, side, line, float(run[0]), knots, ground_of),
				knot_height(catalogue, id, side, line, float(run[1]), knots, ground_of)])
		stretches.append(here)
		middles.append(ReliefMaths.stretch_height(here, (span.x + span.y) * 0.5))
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
	var inward: float = 1.0 if rect.has_point(point - normal * ElevationRead.PROBE + tangent * ElevationRead.PROBE) else -1.0
	var quarters: Array[Vector2] = [point + normal * ElevationRead.PROBE + tangent * ElevationRead.PROBE * inward,
		point - normal * ElevationRead.PROBE - tangent * ElevationRead.PROBE * inward, point + normal * ElevationRead.PROBE - tangent * ElevationRead.PROBE * inward]
	var at_corner: Array[String] = []
	var cells: Array[Vector3i] = []
	for quarter: Vector2 in quarters:
		at_corner.append(ElevationRead.standing_in(layout, ElevationRead.rooms_holding(layout, frame, storey, quarter), ""))
		cells.append(RectIndex.cell_at(quarter, storey))
	var along_side: int = (3 if inward > 0.0 else 1) if side % 2 == 0 else (0 if inward > 0.0 else 2)
	var height: float = corner_height(catalogue, id, at_corner, cells, side, along_side, ground_of)
	knots[key] = height
	return height

static func title_of(kind: String) -> String:
	return str((KINDS.get(kind, {}) as Dictionary).get("title", kind))


