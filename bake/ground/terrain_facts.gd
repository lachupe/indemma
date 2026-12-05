class_name TerrainFacts
extends RefCounted


const MapElevation = preload("res://bake/ground/map_elevation.gd")

const RELIEF_HEIGHT: Dictionary = {"HILLS": 3.4, "MOUNTAINS": 4.6}
const RELIEF_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS"]

static func relief_of(catalogue: MapCatalogue, id: String, hills: bool = true) -> PackedFloat32Array:
	if not BuildClock.on:
		return _relief_of_body(catalogue, id, hills)
	var clock_at: int = BuildClock.enter()
	var result: PackedFloat32Array = _relief_of_body(catalogue, id, hills)
	BuildClock.leave(&"TerrainFacts.relief_of", clock_at)
	return result

static func _relief_of_body(catalogue: MapCatalogue, id: String, hills: bool = true) -> PackedFloat32Array:
	if grid_floor(catalogue.layout, id):
		return PackedFloat32Array()
	var frame: StringName = catalogue.layout.frame_of(id)
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var controls: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if hills:
		var around: Array[float] = []
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				around.append(around_relief(catalogue, id, dx, dy))
		if around[4] >= 0.0:
			controls = [
				around[4],
				ReliefMaths.shared_rise([around[4], around[3]]), ReliefMaths.shared_rise([around[4], around[7]]),
				ReliefMaths.shared_rise([around[4], around[5]]), ReliefMaths.shared_rise([around[4], around[1]]),
				ReliefMaths.shared_rise([around[4], around[3], around[7], around[6]]),
				ReliefMaths.shared_rise([around[4], around[5], around[7], around[8]]),
				ReliefMaths.shared_rise([around[4], around[5], around[1], around[2]]),
				ReliefMaths.shared_rise([around[4], around[3], around[1], around[0]]),
			]
	var lift: PackedFloat32Array = MapElevation.controls(catalogue, id)
	if controls.max() <= 0.0 and lift.is_empty():
		return PackedFloat32Array()
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE])
	if MapElevation.water_level(catalogue.layout, id):
		controls[0] = -1.0
	result.append_array(PackedFloat32Array(controls))
	result.append(float(((land_cells_round(catalogue.layout, id) | land_sides_round(catalogue.layout, id)) & ReliefMaths.LAND_MASK)
		| ((bank_sides(catalogue.layout, id) & ReliefMaths.BANK_MASK) << ReliefMaths.BANK_AT) | ((way_sides(catalogue, id) & ReliefMaths.WAY_MASK) << ReliefMaths.WAY_AT)))
	if not lift.is_empty():
		result.append_array(lift.slice(0, 9))
		result.append(catalogue.layout.ground.raise_of(id))
		result.append_array(lift.slice(9))
	return result

static func land_cells_round(layout: MapLayout, id: String) -> int:
	if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not MapElevation.whole_cells(layout, id) \
			or layout.dims_of(id) != Vector2.ONE:
		return 0
	var cell: Vector3i = layout.cell_of(id)
	var bits: int = 0
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			if (dx != 0 or dy != 0) and layout.rooms_at(MapLayout.WORLD, there).is_empty() \
					and not layout.covered(MapLayout.WORLD, there) and layout.ground.at_cell(there) > 0.5:
				bits |= 1 << ((dy + 1) * 3 + (dx + 1))
	return bits

static func land_sides_round(layout: MapLayout, id: String) -> int:
	if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD \
			or (MapElevation.whole_cells(layout, id) and layout.dims_of(id) == Vector2.ONE):
		return 0
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var bits: int = 0
	for side: int in range(4):
		for there: Vector3i in RectIndex.rect_cells(RectIndex.side_strip(rect, side), storey):
			if layout.rooms_at(MapLayout.WORLD, there).is_empty() and not layout.covered(MapLayout.WORLD, there) \
					and layout.ground.at_cell(there) > 0.5:
				bits |= ReliefMaths.side_bit(side)
				break
	return bits


const WAY_COUNTRY: Array[String] = ["HILLS", "MOUNTAINS"]

static func way_sides(catalogue: MapCatalogue, id: String) -> int:
	var layout: MapLayout = catalogue.layout
	if layout == null or not catalogue.rooms.has(id) or not way_room(catalogue, id):
		return 0
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var country: bool = catalogue.field(id, "terrain", "FIELD") in WAY_COUNTRY
	var bits: int = 0
	for side: int in range(4):
		var out: Dictionary = exits.get(Grid.SIDES[side], {})
		var beyond: Array = layout.beside(id, side)
		if beyond.size() != 1:
			continue
		var other: String = str(beyond[0])
		if not catalogue.rooms.has(other) or not (country or catalogue.field(other, "terrain", "FIELD") in WAY_COUNTRY):
			continue
		var back: Dictionary = (catalogue.rooms[other]["exits"] as Dictionary).get(Grid.SIDES[(side + 2) % 4], {})
		if MapPresentation.secret_door(out) or MapPresentation.secret_door(back):
			continue
		if not ((other in (out.get("outgoing", []) as Array) and way_marked(out)) or (id in (back.get("outgoing", []) as Array) and way_marked(back))):
			continue
		if way_room(catalogue, other) and not MapElevation.ledge_between(layout, id, other) and not MapElevation.ledge_between(layout, other, id):
			bits |= 1 << side
	return bits

static func way_room(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "FIELD") in RELIEF_TERRAINS \
			or layout.dims_of(id) != Vector2.ONE or not MapElevation.whole_cells(layout, id) or layout.realised(id):
		return false
	var cell: Vector3i = layout.cell_of(id)
	return cell.z == 0 and layout.rooms_at(MapLayout.WORLD, cell).size() == 1 and not layout.is_bridge(id) and not layout.is_deck(id) \
		and LayoutLand.river_under(layout, id).is_empty() and LayoutLand.under_bridge(layout, id).is_empty()

static func way_marked(entry: Dictionary) -> bool:
	return "ROAD" in (entry.get("flags", []) as Array)

static func around_relief(catalogue: MapCatalogue, id: String, dx: int, dy: int) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if MapElevation.by_cell(layout, id):
		return cell_relief(catalogue, layout.around_cell(id, dx, dy), frame)
	var rect: Rect2 = layout.rect_of(id)
	var half: Vector2 = rect.size * 0.5
	var point: Vector2 = rect.get_center() + Vector2(dx * (half.x + MapElevation.PROBE), dy * (half.y + MapElevation.PROBE))
	return rooms_relief(catalogue, MapElevation.rooms_holding(layout, frame, layout.storey_of(id), point))

static func cell_relief(catalogue: MapCatalogue, cell: Vector3i, frame: StringName = MapLayout.WORLD) -> float:
	return rooms_relief(catalogue, catalogue.layout.rooms_at(frame, cell))

static func rooms_relief(catalogue: MapCatalogue, rooms: Array) -> float:
	var best: float = 0.0
	for other: String in rooms:
		var terrain: String = catalogue.field(other, "terrain", "FIELD")
		if not terrain in RELIEF_TERRAINS:
			return -1.0
		var exits: Dictionary = catalogue.exits_of(other)
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(exits.get(direction, {})):
				return -1.0
		best = maxf(best, float(RELIEF_HEIGHT.get(terrain, 0.0)))
	return best

static func bank_sides(layout: MapLayout, id: String) -> int:
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return 0
	var bits: int = 0
	for direction: String in ["up", "down"]:
		var way: Dictionary = LayoutLand.border_way(layout, id, direction)
		if bool(way.get("eased", false)) and str(way.get("kind", "")) == "bank":
			bits |= 1 << int(way["side"])
	return bits

const EASE_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD"]

static func land_between(layout: MapLayout, point: Vector2) -> float:
	return lands_between(layout, PackedVector2Array([point]))[0]

static func lands_between(layout: MapLayout, points: PackedVector2Array) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for point: Vector2 in points:
		result.append(layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE))
	return result

static func land_drawn(layout: MapLayout, point: Vector2) -> float:
	if layout.ground != null and layout.ground.has_fine():
		return layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE)
	var per_cell: float = Grid.SIZE / ReliefMaths.EDGE_STEP
	var x: float = point.x * per_cell
	var z: float = -point.y * per_cell
	var x0: float = floorf(x)
	var z0: float = floorf(z)
	var u: float = x - x0
	var v: float = z - z0
	var heights: PackedFloat32Array = lands_between(layout, PackedVector2Array([Vector2(x0, -z0) / per_cell, Vector2(x0 + 1.0, -z0) / per_cell,
		Vector2(x0, -(z0 + 1.0)) / per_cell, Vector2(x0 + 1.0, -(z0 + 1.0)) / per_cell]))
	if u + v <= 1.0:
		return heights[0] + u * (heights[1] - heights[0]) + v * (heights[2] - heights[0])
	return heights[3] + (1.0 - u) * (heights[2] - heights[3]) + (1.0 - v) * (heights[1] - heights[3])

static func land_side(catalogue: MapCatalogue, id: String, side: int) -> int:
	var layout: MapLayout = catalogue.layout
	if MapElevation.on_grid(layout, id):
		return ReliefMaths.NONE
	var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	if not layout.rooms_at(MapLayout.WORLD, beside).is_empty() or layout.covered(MapLayout.WORLD, beside) \
			or not is_nan(layout.footprint_level(beside)):
		return ReliefMaths.NONE
	if absf(layout.ground.raise_of(id)) > MapElevation.SAME:
		return ReliefMaths.FACED
	if MapElevation.water_level(layout, id):
		return ReliefMaths.MERGED
	return ReliefMaths.FACED if absf((layout.ground.at_cell(beside) - layout.ground.ground_under(id)) * 0.5) > MapElevation.CLIFF else ReliefMaths.MERGED

static func land_sides(catalogue: MapCatalogue, id: String) -> Vector2i:
	var found := Vector2i.ZERO
	var open: int = land_cells_round(catalogue.layout, id)
	for side: int in range(4):
		match land_side(catalogue, id, side):
			ReliefMaths.MERGED:
				found.x |= ReliefMaths.side_bit(side) & open
			ReliefMaths.FACED:
				found.y |= ReliefMaths.side_bit(side)
	return found

static func may_ease(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if not catalogue.field(id, "terrain", "FIELD") in EASE_TERRAINS or not layout.has_land() \
			or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or MapElevation.on_grid(layout, id):
		return false
	var cell: Vector3i = layout.cell_of(id)
	return layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)) and LayoutLand.under_bridge(layout, id).is_empty() \
		and not layout.is_bridge(id) \
		and absf(layout.ground.raise_of(id)) <= MapElevation.SAME and layout.rooms_at(MapLayout.WORLD, cell).size() == 1

static func eases_whole(catalogue: MapCatalogue, id: String) -> bool:
	if not may_ease(catalogue, id):
		return false
	for side: int in range(4):
		if land_side(catalogue, id, side) == ReliefMaths.FACED:
			return false
	return true

static func eases(catalogue: MapCatalogue, id: String) -> bool:
	if not may_ease(catalogue, id):
		return false
	var sides: Vector2i = land_sides(catalogue, id)
	return sides.y == 0 or sides.x != 0

static func land_edge(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	if grid_floor(catalogue.layout, id):
		return floor_grid(catalogue.layout, id)
	return eased_edge(catalogue, id)

static func eased_edge(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var none := PackedFloat32Array()
	if not eases(catalogue, id):
		return none
	var layout: MapLayout = catalogue.layout
	var bits: int = land_cells_round(layout, id)
	var mask: int = 0
	var sides: Vector2i = land_sides(catalogue, id)
	var alone: bool = sides.y != 0
	if alone:
		bits &= sides.x
		mask = sides.y
	if bits == 0:
		return none
	var cell: Vector3i = layout.cell_of(id)
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var k: int = (dy + 1) * 3 + (dx + 1)
			var there: Vector3i = cell + Vector3i(dx, dy, 0)
			var ledged: bool = ledge_between(layout, cell, there) if dx == 0 or dy == 0 \
				else ledge_between(layout, there, cell + Vector3i(dx, 0, 0)) or ledge_between(layout, there, cell + Vector3i(0, dy, 0))
			if ledged:
				mask |= 1 << k
				continue
			for other: Variant in layout.rooms_at(MapLayout.WORLD, cell + Vector3i(dx, dy, 0)):
				if alone or not eases_whole(catalogue, str(other)):
					mask |= 1 << k
					break
	var floor: float = layout.ground.room_floor(id)
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE])
	var far: float = 0.0
	var points := PackedVector2Array()
	for j: int in range(ReliefMaths.EDGE_LATTICE):
		for i: int in range(ReliefMaths.EDGE_LATTICE):
			points.append(Vector2(cell.x + (-8.0 + ReliefMaths.EDGE_STEP * i) / Grid.SIZE, cell.y - (-8.0 + ReliefMaths.EDGE_STEP * j) / Grid.SIZE))
	for height: float in lands_between(layout, points):
		var target: float = height - ReliefMaths.LAND_UNDER + ReliefMaths.EASE_LIFT - floor
		far = maxf(far, absf(target))
		result.append(target)
	if far < ReliefMaths.EASE_LEAST:
		return none
	result.append(float(bits))
	result.append(float(mask))
	return result

static func ledge_between(layout: MapLayout, a: Vector3i, b: Vector3i) -> bool:
	var toward: int = Grid.OFFSETS.find(b - a)
	if toward < 0:
		return false
	for id: Variant in layout.rooms_at(MapLayout.WORLD, a):
		if RoomFacts.climb_side(layout, str(id)) == toward:
			return true
	for id: Variant in layout.rooms_at(MapLayout.WORLD, b):
		if RoomFacts.climb_side(layout, str(id)) == (toward + 2) % 4:
			return true
	return false


static func grid_floor(layout: MapLayout, id: String) -> bool:
	return layout != null and layout.frame_of(id) == MapLayout.WORLD \
		and not (layout.ground != null and layout.ground.is_fixed(id)) and not layout.realised(id) and layout.storey_of(id) == 0 \
		and layout.dims_of(id) == Vector2.ONE and MapElevation.whole_cells(layout, id)

static func floor_grid(layout: MapLayout, id: String) -> PackedFloat32Array:
	var cell: Vector3i = layout.cell_of(id)
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var floor: float = layout.ground.room_floor(id)
	var result := PackedFloat32Array([origin.x, origin.y, floor])
	var heights: PackedFloat32Array = layout.ground.lattice(origin - Vector2.ONE * (ReliefMaths.GRID_REACH * ReliefMaths.RELIEF_STEP), ReliefMaths.RELIEF_STEP, ReliefMaths.GRID_COUNT)
	for index: int in range(heights.size()):
		result.append(heights[index] - floor)
	return result

static func flat_relief(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	result.append(float((land_cells_round(catalogue.layout, id) & ReliefMaths.LAND_MASK) | ((way_sides(catalogue, id) & ReliefMaths.WAY_MASK) << ReliefMaths.WAY_AT)))
	return result
