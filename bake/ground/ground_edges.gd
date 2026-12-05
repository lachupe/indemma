class_name GroundEdges
extends RefCounted


const MapElevation = preload("res://bake/ground/map_elevation.gd")

const TYPES: Dictionary = {"FOREST": 1, "BRUSH": 1, "HILLS": 0, "MOUNTAINS": 2, "TUNNEL": 2, "CAVERN": 2, "CITY": 3, "INDOORS": 3, "WATER": 4, "SHALLOW": 5, "RAPIDS": 6, "UNDERWATER": 7}

const BLENDED_TYPES: Array[int] = [0, 1, 2, 4, 5, 6]
const PAVING: int = 3
const BARE_EARTH: int = 8
const BARE_SAND: int = 9
const STREET_KINDS: Array[int] = [PAVING, BARE_EARTH, BARE_SAND]
const LAND_TYPES: Array[int] = [0, 1, 2]
const WATER_TYPES: Array[int] = [TYPES["WATER"], TYPES["RAPIDS"]]

const STRAIGHT: int = 0
const GROUND: int = 1
const LAND: int = 2
const NONE: int = 0
const ROOM: int = 1
const FOOT: int = 2
const OPEN: int = 3


static func lies_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return not layout.realised(id) and not RoomFacts.stands_aloft(catalogue, overlay, id) \
		and not MapPresentation.is_indoor(catalogue, overlay, id) and RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.OPEN

static func land_sides(catalogue: MapCatalogue, id: String, terrain_type: int, standing: bool, overlay: MapOverlay = null) -> Vector4:
	var sides := Vector4.ZERO
	var spans: Array = land_spans(catalogue, id, terrain_type, standing, overlay)
	for side: int in range(4):
		if not (spans[side] as Array).is_empty():
			sides[side] = 1.0
	return sides

static func land_spans(catalogue: MapCatalogue, id: String, terrain_type: int, standing: bool, overlay: MapOverlay = null) -> Array:
	var layout: MapLayout = catalogue.layout
	var spans: Array = [[], [], [], []]
	var city: bool = terrain_type == TYPES["CITY"] and catalogue.field(id, "terrain", "") == "CITY" and overlay != null
	if not layout.has_land() or not standing or layout.frame_of(id) != MapLayout.WORLD \
			or not (terrain_type in BLENDED_TYPES or city) \
			or absf(layout.ground.raise_of(id)) > MapElevation.SAME \
			or layout.deathtrap(id):
		return spans
	var sides_open: Array[bool] = [true, true, true, true]
	if city:
		sides_open = open_city_sides(catalogue, overlay, id)
	if not sides_open.has(true):
		return spans
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var centre: Vector2 = rect.get_center()
	var climb: int = RoomFacts.climb_side(layout, id)
	if climb >= 0:
		sides_open[climb] = false
	for side: int in range(4):
		if not sides_open[side]:
			continue
		var span: Vector2 = RoomFacts.side_span(rect, side)
		var strip: Rect2 = RectIndex.side_strip(rect, side)
		var taken: Array[Vector2] = []
		var cuts: Array[float] = [span.x, span.y]
		var cells: Array[Vector3i] = RectIndex.rect_cells(strip, storey)
		for there: Vector3i in cells:
			var edge: float = (float(there.y) if side % 2 == 0 else float(there.x)) - 0.5
			if edge > span.x + MapLayout.RECT_EPSILON and edge < span.y - MapLayout.RECT_EPSILON:
				cuts.append(edge)
			for other: Variant in layout.rooms_at(MapLayout.WORLD, there):
				if str(other) == id:
					continue
				var theirs: Rect2 = layout.rect_of(str(other))
				var shared: Vector2 = RectIndex.overlap_along(rect, theirs, side)
				if not theirs.intersects(strip) or shared.y - shared.x <= MapLayout.RECT_EPSILON:
					continue
				taken.append(shared)
				for at: float in [shared.x, shared.y]:
					if at > span.x + MapLayout.RECT_EPSILON and at < span.y - MapLayout.RECT_EPSILON:
						cuts.append(at)
		cuts.sort()
		var line: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var open: Array[Vector2] = []
		for k: int in range(cuts.size() - 1):
			if cuts[k + 1] - cuts[k] <= MapLayout.RECT_EPSILON:
				continue
			var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
			if taken.any(func(shared: Vector2) -> bool: return shared.x <= middle and middle <= shared.y):
				continue
			var across: Vector3i = RectIndex.cell_at((Vector2(line, middle) if side % 2 == 0 else Vector2(middle, line)) + normal * MapElevation.PROBE, storey)
			if layout.covered(MapLayout.WORLD, across) or layout.ground.at_cell(across) <= 0.5:
				continue
			if not open.is_empty() and absf(open.back().y - cuts[k]) <= MapLayout.RECT_EPSILON:
				open[open.size() - 1] = Vector2(open.back().x, cuts[k + 1])
			else:
				open.append(Vector2(cuts[k], cuts[k + 1]))
		for stretch: Vector2 in open:
			var ends: Array[float] = []
			for at: float in [stretch.x, stretch.y]:
				var local: float = (at - centre.x) / rect.size.x * Grid.SIZE if side % 2 == 1 \
					else -(at - centre.y) / rect.size.y * Grid.SIZE
				if absf(at - span.x) <= MapLayout.RECT_EPSILON or absf(at - span.y) <= MapLayout.RECT_EPSILON:
					local = signf(local) * LAND_PAST
				ends.append(local)
			(spans[side] as Array).append(Vector2(minf(ends[0], ends[1]), maxf(ends[0], ends[1])))
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var x_side: int = 0 if corner.x < 0 else 2
		var y_side: int = 1 if corner.y > 0 else 3
		var z: float = -8.0 * corner.y
		var x: float = 8.0 * corner.x
		if not (sides_open[x_side] and sides_open[y_side]):
			continue
		if (spans[x_side] as Array).any(func(s: Vector2) -> bool: return s.x <= z and z <= s.y) \
				or (spans[y_side] as Array).any(func(s: Vector2) -> bool: return s.x <= x and x <= s.y):
			continue
		var point: Vector2 = Vector2(rect.end.x if corner.x > 0 else rect.position.x, rect.end.y if corner.y > 0 else rect.position.y)
		var beyond: Vector2 = point + Vector2(corner) * MapElevation.PROBE
		var there: Vector3i = RectIndex.cell_at(beyond, storey)
		if not MapElevation.rooms_holding(layout, MapLayout.WORLD, storey, beyond).is_empty() \
				or layout.covered(MapLayout.WORLD, there) or layout.ground.at_cell(there) <= 0.5:
			continue
		var across_x: bool = not open_land(layout, storey, point + Vector2(corner.x, -corner.y) * MapElevation.PROBE)
		var across_y: bool = not open_land(layout, storey, point + Vector2(-corner.x, corner.y) * MapElevation.PROBE)
		if across_x and across_y:
			(spans[x_side] as Array).append(Vector2(z, z))
	return spans


const END_CLOSED: int = 0
const END_JOINT: int = 1
const END_HIP: int = 2
const END_HOLLOW: int = 3
const END_LAND: int = 4
const END_MEETS: int = 5

static func open_cell(layout: MapLayout, cell: Vector3i) -> bool:
	return layout.rooms_at(MapLayout.WORLD, cell).is_empty() and not layout.covered(MapLayout.WORLD, cell) \
		and is_nan(layout.footprint_level(cell)) and layout.ground.at_cell(cell) > 0.5

const CORNER_POINTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]

const CORNER_WAYS: Array[Vector3i] = [Vector3i(-1, 1, 0), Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, -1, 0)]

static func cliff_clear(sides: Vector4, spans: Array, local: Vector2, world: Vector2, radius: float, corners: Vector4 = Vector4.ZERO) -> bool:
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	if corners != Vector4.ZERO:
		for corner: int in range(4):
			if corners[corner] > 0.5 and local.distance_to(CORNER_POINTS[corner]) < TerrainFacts.CLIFF_TOE.y + radius + CLIFF_KEEP:
				return false
	for side: int in range(4):
		if sides[side] == 0.0 or (spans[side] as Array).is_empty():
			continue
		var stretch: Vector2 = spans[side][0]
		var along: float = local.y if side % 2 == 0 else local.x
		var away: float = Vector2(from_side[side], maxf(maxf(stretch.x - along, along - stretch.y), 0.0)).length()
		var inside: float = minf(along - stretch.x, stretch.y - along)
		var reach: float = TerrainFacts.cut_reach(world, inside)
		if sides[side] < 0.0:
			var on_line: Vector2 = world + Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y) * from_side[side]
			reach = TerrainFacts.toe_reach(on_line, inside)
		if away < reach + radius + CLIFF_KEEP:
			return false
	return true

const CLIFF_KEEP: float = 0.4

const CLIFF_SHORT: float = TerrainFacts.EDGE_WANDER

static func span_covers(stretches: Array, at: float) -> bool:
	for stretch: Vector2 in stretches:
		if stretch.y - stretch.x > 0.001 and stretch.x <= at and at <= stretch.y:
			return true
	return false

static func floor_spans(catalogue: MapCatalogue, overlay: MapOverlay, id: String, standing: bool) -> Array:
	var spans: Array = land_spans(catalogue, id, ground_type(catalogue, id), standing, overlay).duplicate()
	for _side: int in range(4):
		spans.append([])
	return spans

static func floor_gap(spans: Array, local: Vector2, world: Vector2) -> float:
	var nearest: float = INF
	if spans.size() < 4:
		return nearest
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	var to_land: float = INF
	for side: int in range(4):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			to_land = minf(to_land, Vector2(from_side[side], past).length())
	if to_land < TerrainFacts.EDGE_WANDER:
		nearest = to_land - TerrainFacts.edge_reach(world)
	elif to_land < INF:
		nearest = to_land - TerrainFacts.EDGE_WANDER
	for side: int in range(4, mini(8, spans.size())):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			var away: float = Vector2(from_side[side - 4], past).length()
			if away < TerrainFacts.CLIFF_WANDER:
				nearest = minf(nearest, away - TerrainFacts.cut_reach(world, minf(along - stretch.x, stretch.y - along)))
			else:
				nearest = minf(nearest, away - TerrainFacts.CLIFF_WANDER)
	return nearest

static func open_city_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array[bool]:
	var open: Array[bool] = [false, false, false, false]
	if MapPresentation.is_indoor(catalogue, overlay, id) or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN:
		return open
	for side: int in range(4):
		open[side] = str(MapPresentation.boundary(catalogue, overlay, id, side).get("kind", "none")) == "none"
	return open

static func paving_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String, east: int, south: int, across: Variant = null) -> bool:
	var sides: Array[int] = []
	if east != 0:
		sides.append(0 if east < 0 else 2)
	if south != 0:
		sides.append(3 if south > 0 else 1)
	for side: int in sides:
		if str(MapPresentation.boundary(catalogue, overlay, id, side).get("kind", "none")) != "none":
			return false
	var other: String = str(across) if across != null else cell_room(catalogue.layout, id, east, south)
	if not other.is_empty() and other != id:
		for side: int in sides:
			if str(MapPresentation.boundary(catalogue, overlay, other, (side + 2) % 4).get("kind", "none")) != "none":
				return false
	return true

static func open_land(layout: MapLayout, storey: int, at: Vector2) -> bool:
	if not MapElevation.rooms_holding(layout, MapLayout.WORLD, storey, at).is_empty():
		return false
	var cell: Vector3i = RectIndex.cell_at(at, storey)
	return not layout.covered(MapLayout.WORLD, cell) and layout.ground.at_cell(cell) > 0.5

const LAND_PAST: float = 100.0


static func cell_grounds(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedColorArray:
	if not BuildClock.on:
		return _cell_grounds_body(catalogue, overlay, id)
	var clock_at: int = BuildClock.enter()
	var result: PackedColorArray = _cell_grounds_body(catalogue, overlay, id)
	BuildClock.leave(&"GroundEdges.cell_grounds", clock_at)
	return result

static func _cell_grounds_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedColorArray:
	var own: Array = blend_ground(catalogue, overlay, id)
	if own.is_empty():
		return PackedColorArray()
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var wet: bool = int(own[0]) in WATER_TYPES or int(own[0]) == TYPES["SHALLOW"]
	var cells := PackedColorArray()
	var other_ground: bool = false
	var on_grid: bool = world_grid(layout, id)
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			var ground: Array = own
			var same: bool = east == 0 and south == 0
			if (east != 0 or south != 0) and on_grid:
				var there: Vector3i = layout.cell_of(id) + Vector3i(east, -south, 0)
				var other: String = ground_room(layout, frame, there)
				same = other == id
				ground = (foot_across(catalogue, overlay, id, there) if frame == MapLayout.WORLD else []) if other.is_empty() \
					else own if other == id else blend_ground(catalogue, overlay, other)
			elif east != 0 or south != 0:
				var other: String = cell_room(layout, id, east, south)
				ground = (foot_across(catalogue, overlay, id, layout.around_cell(id, east, -south)) if frame == MapLayout.WORLD else []) \
					if other.is_empty() else blend_ground(catalogue, overlay, other)
			if not ground.is_empty() and not same and (int(own[0]) in STREET_KINDS or int(ground[0]) in STREET_KINDS) \
					and not paving_open(catalogue, overlay, id, east, south):
				ground = []
			if ground.is_empty():
				cells.append(Color(0.0, 0.0, 0.0, 0.0))
				continue
			var colour: Color = ground[1]
			var kind: int = int(ground[0])
			cells.append(Color(colour.r, colour.g, colour.b, float(kind + 1) + float(ground[2]) * 0.4))
			if kind in WATER_TYPES and not wet:
				continue
			if kind != int(own[0]) or not colour.is_equal_approx(own[1] as Color) or not is_equal_approx(float(ground[2]), float(own[2])):
				other_ground = true
	if not other_ground and rect_grid(layout, id):
		var grounds: PackedColorArray = (ground_rects(catalogue, overlay, id).get("grounds", PackedColorArray()) as PackedColorArray)
		for k: int in range(1, grounds.size()):
			var kind: int = int(grounds[k].a + 0.5) - 1
			if (not kind in WATER_TYPES or wet) and not grounds[k].is_equal_approx(grounds[0]):
				other_ground = true
	return cells if other_ground else PackedColorArray()

static func on_ground(layout: MapLayout, there: Array) -> Array:
	if there.size() < 2:
		return there
	var kept: Array = there.filter(func(room: Variant) -> bool: return layout.storey_in_space(str(room)) == 0)
	return kept if not kept.is_empty() else there

static func cell_room(layout: MapLayout, id: String, east: int, south: int) -> String:
	var there: Array = on_ground(layout, layout.rooms_at(layout.frame_of(id), layout.around_cell(id, east, -south)))
	var other: String = LayoutLand.facing_in(layout, "", there)
	if other.is_empty() and layout.paths_drawn:
		return LayoutLand.river_cell(layout, layout.around_cell(id, east, -south))
	if not other.is_empty() and not layout.water(other) and not LayoutLand.under_bridge(layout, other).is_empty() \
			and LayoutLand.facing_in(layout, id, there) != other:
		return ""
	return other

const GROUND_RECTS: int = 16
const GROUND_REACH: float = 0.45

static func rect_grid(layout: MapLayout, id: String) -> bool:
	var dims: Vector2 = layout.dims_of(id)
	return dims.x <= 3.001 and dims.y <= 3.001 and not MapElevation.by_cell(layout, id)

static func ground_rects(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	if overlay == null or not rect_grid(layout, id):
		return {}
	var own: Array = blend_ground(catalogue, overlay, id)
	if own.is_empty():
		return {}
	var frame: StringName = layout.frame_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var area: Rect2 = rect.grow(GROUND_REACH)
	var found: Array = []
	var seen: Dictionary[String, bool] = {id: true}
	for there: Vector3i in RectIndex.rect_cells(area, layout.storey_of(id)):
		for other: Variant in layout.rooms_at(frame, there):
			var key: String = str(other)
			if seen.has(key):
				continue
			seen[key] = true
			var theirs: Rect2 = layout.rect_of(key)
			if not RectIndex.rects_overlap(theirs, area):
				continue
			var ground: Array = blend_ground(catalogue, overlay, key)
			if ground.is_empty():
				continue
			found.append([theirs.get_center().distance_squared_to(centre), theirs, ground])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	found.push_front([0.0, rect, own])
	var rects: Array[Vector4] = []
	var grounds := PackedColorArray()
	for entry: Array in found.slice(0, GROUND_RECTS):
		var theirs: Rect2 = entry[1]
		var ground: Array = entry[2]
		rects.append(Vector4((theirs.position.x - centre.x) * Grid.SIZE, -(theirs.end.y - centre.y) * Grid.SIZE,
			(theirs.end.x - centre.x) * Grid.SIZE, -(theirs.position.y - centre.y) * Grid.SIZE))
		var colour: Color = ground[1]
		grounds.append(Color(colour.r, colour.g, colour.b, float(int(ground[0]) + 1) + float(ground[2]) * 0.4))
	return {"rects": rects, "grounds": grounds}

static func blend_ground(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var kind: int = blend_kind(catalogue, overlay, id)
	if kind < 0:
		return []
	return [kind, ground_colour(catalogue, overlay, id), marshiness(catalogue, id)]

static func blend_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	if id.is_empty():
		return -1
	var kind: int = ground_type(catalogue, id)
	var street: bool = kind == PAVING and catalogue.field(id, "terrain", "") == "CITY" \
		and not MapPresentation.is_indoor(catalogue, overlay, id)
	if not (kind in BLENDED_TYPES or street) or catalogue.layout.deathtrap(id) \
			or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN:
		return -1
	return street_kind(catalogue, overlay, id) if street else kind

static func street_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	if overlay == null:
		return PAVING
	var areas: Variant = overlay.areas()
	var rooms: Variant = overlay.rooms()
	var own: Variant = (rooms as Dictionary).get(id) if rooms is Dictionary else null
	var area: Variant = (areas as Dictionary).get(catalogue.field(id, "area", "")) if areas is Dictionary else null
	match MaterialRule.street_floor(catalogue.field(id, "terrain", ""), area, own, PlacePeople.read_culture(catalogue, id)):
		"earth":
			return BARE_EARTH
		"sand":
			return BARE_SAND
	return PAVING

static func ground_type(catalogue: MapCatalogue, id: String) -> int:
	var kind: int = int(TYPES.get(PlaceFloor.terrain_of(catalogue, id), 0))
	if kind in LAND_TYPES and not LayoutLand.under_bridge(catalogue.layout, id).is_empty():
		return TYPES["SHALLOW"]
	return kind

static func ground_colour(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Color:
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var colour := Color(str(overlay.resolve(catalogue, id).get("ground_color", GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))))
	if terrain != "SHALLOW" and ground_type(catalogue, id) == TYPES["SHALLOW"]:
		var terrains: Dictionary = overlay.terrains()
		var own: Dictionary = terrains.get(terrain, {})
		if colour.is_equal_approx(Color(str(own.get("ground_color", GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))))):
			var shallows: Dictionary = terrains.get("SHALLOW", {})
			colour = Color(str(shallows.get("ground_color", GroundModel.COLOURS.get("SHALLOW", GroundModel.COLOUR_NONE))))
	return colour


static func stream_words() -> RegEx:
	return WordLists.rx("ground_edges.STREAM_WORDS")

static func pond_words() -> RegEx:
	return WordLists.rx("ground_edges.POND_WORDS")

const MARSH_UNBAKED: float = 0.2

static func marshiness(catalogue: MapCatalogue, id: String) -> float:
	if catalogue.field(id, "terrain", "") != "SHALLOW":
		return 0.0
	if not BakeFolder.story_on():
		return MARSH_UNBAKED
	var story: Variant = BakeFolder.heights_of()
	if story is Dictionary:
		var baked: Variant = (story as Dictionary).get("marshiness")
		if baked is Dictionary and (baked as Dictionary).has(id):
			return float((baked as Dictionary)[id])
	return MARSH_UNBAKED

static func world_grid(layout: MapLayout, id: String) -> bool:
	var dims: Vector2 = layout.dims_of(id)
	return not MapElevation.whole_cells(layout, id) and dims.x <= 2.0 + 0.001 and dims.y <= 2.0 + 0.001

static func ground_room(layout: MapLayout, frame: StringName, cell: Vector3i) -> String:
	var own: String = LayoutLand.facing_in(layout, "", on_ground(layout, layout.rooms_at(frame, cell)))
	var over: String = RectIndex.pick_room(layout, Vector2(cell.x, cell.y), frame, cell.z, own)
	return over if not over.is_empty() else own


static func cuts_land(layout: MapLayout, space: StringName) -> bool:
	return str(layout.space(space).get("footing", "")) == "cut"

const CUT_FEET_META: StringName = &"cut_feet"
static func cut_feet_near(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	var near: Array[Rect2] = []
	if not layout.has_meta(CUT_FEET_META):
		var feet: Array[Rect2] = []
		for space: StringName in SpaceNesting.space_ids(layout):
			if cuts_land(layout, space) and StringName(str(layout.space(space).get("parent", MapLayout.WORLD))) == MapLayout.WORLD:
				feet.append(footprint_rect(layout, space))
		layout.set_meta(CUT_FEET_META, feet)
	var around := Rect2(cell.x - 1.5, cell.y - 1.5, 3.0, 3.0)
	for foot: Rect2 in layout.get_meta(CUT_FEET_META) as Array[Rect2]:
		if foot.size != Vector2.ZERO and around.intersects(foot):
			near.append(foot)
	return near

static func blends_with_land(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	return layout.has_land() and not record.is_empty() and str(record.get("display", "")) != "miniature" and not cuts_land(layout, space) \
		and not bool(record.get("inside", true)) and not record.has("cells") \
		and StringName(str(record.get("parent", MapLayout.WORLD))) == MapLayout.WORLD

static func land_sides_of(layout: MapLayout, cell: Vector3i, claimed: Dictionary) -> Vector4:
	var sides := Vector4.ZERO
	for side: int in range(4):
		var offset: Vector3i = Grid.OFFSETS[side]
		var owner: Variant = claimed.get(cell + offset)
		if owner != null and lays_ground(layout, StringName(str(owner)), cell + offset):
			continue
		var normal := Vector2(offset.x, offset.y)
		var along := Vector2(absf(normal.y), absf(normal.x))
		var open: bool = true
		for share: float in [-0.25, 0.0, 0.25]:
			var at: Vector2 = Vector2(cell.x, cell.y) + normal * (0.5 + MapElevation.PROBE) + along * share
			if not MapElevation.rooms_holding(layout, MapLayout.WORLD, cell.z, at).is_empty() \
					or layout.ground.at_cell(RectIndex.cell_at(at, cell.z)) <= 0.5:
				open = false
				break
		if open:
			sides[side] = 1.0
	return sides

const LAND_ROUND: float = 8.0

static func from_land(sides: Vector4, local: Vector2) -> float:
	var from_side := Vector4(local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y)
	var nearest: float = INF
	for side: int in range(4):
		if sides[side] > 0.5:
			nearest = minf(nearest, from_side[side])
	for corner: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(0, 3)]:
		if sides[corner.x] > 0.5 and sides[corner.y] > 0.5 and from_side[corner.x] < LAND_ROUND and from_side[corner.y] < LAND_ROUND:
			var inside: Vector2 = Vector2.ONE * LAND_ROUND - Vector2(from_side[corner.x], from_side[corner.y])
			nearest = minf(nearest, LAND_ROUND - inside.length())
	return nearest

static func land_owns_foot(layout: MapLayout, space: StringName, cells: Array) -> bool:
	if layout.ground == null or not layout.ground.owns_any() or layout.miniature_space(space) \
			or layout.space(space).get("parent", MapLayout.WORLD) != MapLayout.WORLD or cuts_land(layout, space):
		return false
	if SpaceNesting.house_apart(layout, space): return true
	var asked: Array = cells.duplicate()
	if asked.is_empty():
		var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
		for cell: Variant in claimed:
			if StringName(str(claimed[cell])) == space:
				asked.append(cell)
	if asked.is_empty(): return false
	for cell: Vector3i in asked:
		if cell.z != 0 or not layout.ground.owns(Vector2i(cell.x, cell.y)):
			return false
	return true

static func lays_ground(layout: MapLayout, space: StringName, cell: Vector3i) -> bool:
	if stands_on_land(layout, space):
		return false
	return not LayoutLand.ground_cells(layout, space, [cell]).is_empty()

static func stands_on_land(layout: MapLayout, space: StringName) -> bool:
	return LayoutLand.miniature_on_land(layout, space) or str(layout.space(space).get("footing", "")) == "draped"

static func under_land(layout: MapLayout, space: StringName, cells: Array) -> bool:
	if not layout.miniature_space(space) or layout.ground == null or not layout.ground.has_land():
		return false
	var entrance: int = int(layout.space(space).get("front_level", 0))
	var floor_y: float = (layout.frame_transform(space) * Vector3(0.0, RectIndex.units(Vector3i(0, 0, entrance)).y, 0.0)).y
	for cell: Vector3i in cells:
		for j: int in range(5):
			for i: int in range(5):
				var land: float = layout.ground.land_at_point((cell.x - 0.5 + i * 0.25) * Grid.SIZE, -(cell.y - 0.5 + j * 0.25) * Grid.SIZE)
				if land - TerrainFacts.LAND_UNDER - floor_y > Grid.LEVEL_HEIGHT:
					return true
	return false

static func ground_terrain(catalogue: MapCatalogue, record: Dictionary, outside: String) -> String:
	if stated_ground(record):
		return str((record["entry"] as Dictionary)["ground"])
	return catalogue.field(outside, "terrain", "FIELD")

static func stated_ground(record: Dictionary) -> bool:
	return not str((record.get("entry", {}) as Dictionary).get("ground", "")).is_empty()

static func footprint_rect(layout: MapLayout, space: StringName) -> Rect2:
	return LayoutLand.footprint_of(layout, space)


static func owner(catalogue: MapCatalogue, cell: Vector3i, memo: Dictionary = {}) -> Array:
	var layout: MapLayout = catalogue.layout
	if not memo.has("claimed"):
		memo["claimed"] = SpaceNesting.footprints(layout, MapLayout.WORLD)
		memo["on_land"] = {}
	var claimed: Dictionary = memo["claimed"]
	var space: Variant = claimed.get(cell)
	if space != null and not land_owns_foot(layout, StringName(str(space)), [cell]):
		var key := StringName(str(space))
		var on_land: Dictionary = memo["on_land"]
		if not on_land.has(key):
			on_land[key] = stands_on_land(layout, key)
		if not bool(on_land[key]) and not LayoutLand.ground_cells(layout, key, [cell]).is_empty():
			return [FOOT, key]
	var room: String = ground_room(layout, MapLayout.WORLD, cell)
	if not room.is_empty():
		return [ROOM, room]
	if layout.has_land() and layout.ground.at_cell(cell) > 0.5:
		return [OPEN, ""]
	return [NONE, ""]

static func cell_ground(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, memo: Dictionary = {}) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var here: Array = owner(catalogue, cell, memo)
	var result: Dictionary = {"owner": here[0], "who": here[1], "kind": -1, "level": NAN}
	match int(here[0]):
		ROOM:
			var id: String = str(here[1])
			result["level"] = layout.ground.room_floor(id)
			if absf(layout.ground.raise_of(id)) <= MapElevation.SAME:
				result["kind"] = blend_kind(catalogue, overlay, id)
		FOOT:
			var space := StringName(str(here[1]))
			var record: Dictionary = layout.space(space)
			result["level"] = float(record.get("land", 0.0))
			var kind: int = int(TYPES.get(ground_terrain(catalogue, record, str(layout.front_way(space).get("room", ""))), 0))
			if blends_with_land(layout, space) and kind in BLENDED_TYPES:
				result["kind"] = kind
	return result

static func join(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, side: int, memo: Dictionary = {}) -> int:
	var here: Array = owner(catalogue, cell, memo)
	var across_cell: Vector3i = cell + Grid.OFFSETS[side]
	var across: Array = owner(catalogue, across_cell, memo)
	match int(here[0]):
		ROOM:
			return room_join(catalogue, overlay, str(here[1]), cell, side, across, memo)
		FOOT:
			return foot_join(catalogue, overlay, StringName(str(here[1])), cell, side, across, memo)
		OPEN:
			match int(across[0]):
				ROOM, FOOT:
					return join(catalogue, overlay, across_cell, (side + 2) % 4, memo)
				OPEN:
					return LAND
	return STRAIGHT

static func room_join(catalogue: MapCatalogue, overlay: MapOverlay, id: String, cell: Vector3i, side: int, across: Array,
		memo: Dictionary) -> int:
	var layout: MapLayout = catalogue.layout
	if RoomFacts.climb_side(layout, id) == side:
		return STRAIGHT
	if int(across[0]) == ROOM and str(across[1]) != id and RoomFacts.climb_side(layout, str(across[1])) == (side + 2) % 4:
		return STRAIGHT
	match int(across[0]):
		ROOM:
			var other: String = str(across[1])
			if other == id:
				return GROUND
			var there: Array = layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[side])
			if not other.is_empty() and not layout.water(other) and not LayoutLand.under_bridge(layout, other).is_empty() \
					and LayoutLand.facing_in(layout, id, there) != other:
				return STRAIGHT
			var mine: int = blend_kind(catalogue, overlay, id)
			var theirs: int = blend_kind(catalogue, overlay, other)
			if mine < 0 or theirs < 0:
				return STRAIGHT
			if (mine in STREET_KINDS or theirs in STREET_KINDS) and not paving_open(catalogue, overlay, id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side], other):
				return STRAIGHT
			return GROUND
		FOOT:
			return GROUND if room_meets_foot(catalogue, overlay, id, StringName(str(across[1]))) else STRAIGHT
		OPEN:
			var key: String = "spans|" + id
			if not memo.has(key):
				memo[key] = land_spans(catalogue, id, ground_type(catalogue, id), lies_open(catalogue, overlay, id), overlay)
			var stretches: Array = (memo[key] as Array)[side]
			if stretches.is_empty():
				return STRAIGHT
			var rect: Rect2 = layout.rect_of(id)
			var centre: Vector2 = rect.get_center()
			var from: float
			var to: float
			if side % 2 == 1:
				from = (float(cell.x) - 0.5 - centre.x) / rect.size.x * Grid.SIZE
				to = (float(cell.x) + 0.5 - centre.x) / rect.size.x * Grid.SIZE
			else:
				from = -(float(cell.y) + 0.5 - centre.y) / rect.size.y * Grid.SIZE
				to = -(float(cell.y) - 0.5 - centre.y) / rect.size.y * Grid.SIZE
			for stretch: Vector2 in stretches:
				if stretch.y > from + 0.01 and stretch.x < to - 0.01:
					return LAND
			return STRAIGHT
	return STRAIGHT

static func foot_join(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, cell: Vector3i, side: int, across: Array,
		memo: Dictionary) -> int:
	var layout: MapLayout = catalogue.layout
	match int(across[0]):
		OPEN:
			if not blends_with_land(layout, space):
				return STRAIGHT
			if not memo.has("claimed"):
				memo["claimed"] = SpaceNesting.footprints(layout, MapLayout.WORLD)
			return LAND if land_sides_of(layout, cell, memo["claimed"])[side] > 0.5 else STRAIGHT
		ROOM:
			return GROUND if room_meets_foot(catalogue, overlay, str(across[1]), space) else STRAIGHT
		FOOT:
			var other := StringName(str(across[1]))
			if other == space:
				return GROUND
			return GROUND if feet_meet(catalogue, overlay, space, other) else STRAIGHT
	return STRAIGHT


const JOIN_GAP: float = 2.0

static func foot_ground(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Array:
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(space)
	if record.is_empty() or not blends_with_land(layout, space):
		return []
	var outside: String = str(layout.front_way(space).get("room", ""))
	var terrain: String = ground_terrain(catalogue, record, outside)
	var kind: int = int(TYPES.get(terrain, 0))
	if not kind in BLENDED_TYPES:
		return []
	var fallback: String = str(GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE))
	var colour := Color(fallback) if stated_ground(record) or overlay == null or outside.is_empty() \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", fallback)))
	return [kind, colour, 0.0]

static func room_meets_foot(catalogue: MapCatalogue, overlay: MapOverlay, id: String, space: StringName) -> bool:
	return room_foot_gap(catalogue, overlay, id, space) <= JOIN_GAP

static func room_foot_gap(catalogue: MapCatalogue, overlay: MapOverlay, id: String, space: StringName) -> float:
	var layout: MapLayout = catalogue.layout
	if id.is_empty() or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) \
			or absf(layout.ground.raise_of(id)) > MapElevation.SAME or blend_kind(catalogue, overlay, id) < 0:
		return INF
	if foot_ground(catalogue, overlay, space).is_empty():
		return INF
	return absf(layout.ground.room_floor(id) - float(layout.space(space).get("land", 0.0)))

static func feet_meet(catalogue: MapCatalogue, overlay: MapOverlay, a: StringName, b: StringName) -> bool:
	if a == b:
		return true
	var layout: MapLayout = catalogue.layout
	if foot_ground(catalogue, overlay, a).is_empty() or foot_ground(catalogue, overlay, b).is_empty():
		return false
	return absf(float(layout.space(a).get("land", 0.0)) - float(layout.space(b).get("land", 0.0))) <= JOIN_GAP

static func foot_across(catalogue: MapCatalogue, overlay: MapOverlay, id: String, cell: Vector3i) -> Array:
	var layout: MapLayout = catalogue.layout
	var space: Variant = SpaceNesting.footprints(layout, MapLayout.WORLD).get(cell)
	if space == null or not lays_ground(layout, StringName(str(space)), cell):
		return []
	if not room_meets_foot(catalogue, overlay, id, StringName(str(space))):
		return []
	return foot_ground(catalogue, overlay, StringName(str(space)))

static func foot_cell_grounds(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, cell: Vector3i,
		memo: Dictionary = {}) -> PackedColorArray:
	var own: Array = foot_ground(catalogue, overlay, space)
	if own.is_empty():
		return PackedColorArray()
	var cells := PackedColorArray()
	var other_ground: bool = false
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			var ground: Array = own
			if east != 0 or south != 0:
				var there: Array = owner(catalogue, cell + Vector3i(east, -south, 0), memo)
				ground = []
				match int(there[0]):
					FOOT:
						if feet_meet(catalogue, overlay, space, StringName(str(there[1]))):
							ground = foot_ground(catalogue, overlay, StringName(str(there[1])))
					ROOM:
						if room_meets_foot(catalogue, overlay, str(there[1]), space):
							ground = blend_ground(catalogue, overlay, str(there[1]))
			if ground.is_empty():
				cells.append(Color(0.0, 0.0, 0.0, 0.0))
				continue
			var colour: Color = ground[1]
			var kind: int = int(ground[0])
			cells.append(Color(colour.r, colour.g, colour.b, float(kind + 1) + float(ground[2]) * 0.4))
			if kind in WATER_TYPES:
				continue
			if kind != int(own[0]) or not colour.is_equal_approx(own[1] as Color) or not is_equal_approx(float(ground[2]), float(own[2])):
				other_ground = true
	return cells if other_ground else PackedColorArray()

static func join_level(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector3i, side: int, along: float,
		memo: Dictionary = {}) -> float:
	var layout: MapLayout = catalogue.layout
	var here: Array = owner(catalogue, cell, memo)
	if int(here[0]) != FOOT or join(catalogue, overlay, cell, side, memo) != GROUND:
		return NAN
	var across: Array = owner(catalogue, cell + Grid.OFFSETS[side], memo)
	var level: float = float(layout.space(StringName(str(here[1]))).get("land", 0.0))
	match int(across[0]):
		FOOT:
			if StringName(str(across[1])) == StringName(str(here[1])):
				return NAN
			return (level + float(layout.space(StringName(str(across[1]))).get("land", 0.0))) * 0.5
		ROOM:
			return room_side_level(catalogue, str(across[1]), cell, side, along, memo)
	return NAN

static func room_side_level(catalogue: MapCatalogue, id: String, cell: Vector3i, side: int, along: float, memo: Dictionary = {}) -> float:
	var layout: MapLayout = catalogue.layout
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var point: Vector2 = Vector2(cell.x, cell.y) + normal * 0.5 \
		+ (Vector2(along / Grid.SIZE, 0.0) if side % 2 == 1 else Vector2(0.0, -along / Grid.SIZE))
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var local := Vector2((point.x - centre.x) / rect.size.x * Grid.SIZE, -(point.y - centre.y) / rect.size.y * Grid.SIZE)
	var key: String = "relief|" + id
	if not memo.has(key):
		var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
		memo[key] = [TerrainFacts.flat_relief(catalogue, id) if relief.is_empty() and not edge.is_empty() else relief, edge]
	return layout.ground.room_floor(id) + GroundHeight.room_ground_at(memo[key][0], memo[key][1], local)

static func foot_roads(layout: MapLayout, cells: Array, roads_of: Callable, frame: StringName = MapLayout.WORLD) -> Dictionary:
	var result: Dictionary = {}
	for cell: Vector3i in cells:
		var widths := Color(0, 0, 0, 0)
		for side: int in range(4):
			for room: Variant in layout.rooms_at(frame, cell + Grid.OFFSETS[side]):
				var theirs: Color = roads_of.call(str(room))
				var width: float = theirs[(side + 2) % 4]
				if not is_nan(width) and width > 0.0:
					widths[side] = width
		if widths != Color(0, 0, 0, 0):
			result[cell] = widths
	return result

static func table_roads(table: GroundModel.GroundTable, hidden: bool = false, visited: Dictionary = {}) -> Callable:
	var rows: Dictionary = table.rows
	if rows.is_empty():
		rows = {}
		for row: int in range(table.ids.size()):
			rows[table.ids[row]] = row
	return func(id: String) -> Color:
		var row: int = int(rows.get(id, -1))
		if row < 0 or table.secret[row] != 0 or (hidden and not visited.has(id)):
			return Color(0, 0, 0, 0)
		return table.roads[row]

static func data_roads(catalogue: MapCatalogue, data: Dictionary) -> Callable:
	return func(id: String) -> Color:
		if not catalogue.rooms.has(id):
			return Color(0, 0, 0, 0)
		var ground: Array = GroundModel.room_ground(catalogue, data, id)
		return Color(0, 0, 0, 0) if bool(ground[3]) else ground[2]
