class_name TerrainFacts
extends RefCounted


const MapElevation = preload("res://bake/ground/map_elevation.gd")

const LAND_AT: int = 11
const LIFT_AT: int = 12
const LAND_BITS: int = 9
const LAND_MASK: int = (1 << LAND_BITS) - 1
const BANK_AT: int = LAND_BITS
const BANK_BITS: int = 4
const BANK_MASK: int = (1 << BANK_BITS) - 1
const WAY_AT: int = BANK_AT + BANK_BITS
const WAY_BITS: int = 4
const WAY_MASK: int = (1 << WAY_BITS) - 1


const RELIEF_HEIGHT: Dictionary = {"HILLS": 3.4, "MOUNTAINS": 4.6}
const RELIEF_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS"]
const RELIEF_FLAT: float = 4.4
const RELIEF_FULL: float = 7.6
const KNOLL_SHARE: float = 0.6
const KNOLL_OFFSET: float = 4.5
const KNOLL_RADIUS := Vector2(3.0, 6.5)
const KNOLL_HEIGHT := Vector2(0.4, 1.2)
const RELIEF_STEP: float = 1.0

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
				shared_rise([around[4], around[3]]), shared_rise([around[4], around[7]]),
				shared_rise([around[4], around[5]]), shared_rise([around[4], around[1]]),
				shared_rise([around[4], around[3], around[7], around[6]]),
				shared_rise([around[4], around[5], around[7], around[8]]),
				shared_rise([around[4], around[5], around[1], around[2]]),
				shared_rise([around[4], around[3], around[1], around[0]]),
			]
	var lift: PackedFloat32Array = MapElevation.controls(catalogue, id)
	if controls.max() <= 0.0 and lift.is_empty():
		return PackedFloat32Array()
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE])
	if MapElevation.water_level(catalogue.layout, id):
		controls[0] = -1.0
	result.append_array(PackedFloat32Array(controls))
	result.append(float(((land_cells_round(catalogue.layout, id) | land_sides_round(catalogue.layout, id)) & LAND_MASK)
		| ((bank_sides(catalogue.layout, id) & BANK_MASK) << BANK_AT) | ((way_sides(catalogue, id) & WAY_MASK) << WAY_AT)))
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
				bits |= side_bit(side)
				break
	return bits


const WAY_LEVEL: float = 2.3
const WAY_EASE: float = 5.4
const WAY_WOBBLE: float = 0.45
const WAY_START: float = 4.0
const WAY_LAND_LINE := Vector2(0.8, 0.995)
const WAY_SHARPNESS: float = 6.0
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

static func way_bits(relief: PackedFloat32Array) -> int:
	return (int(relief[LAND_AT]) >> WAY_AT) & WAY_MASK if relief.size() > LAND_AT else 0

static func way_share(relief: PackedFloat32Array, local: Vector2, side: int, ways: int) -> float:
	var toward: float = [-local.x, -local.y, local.x, local.y][side]
	if toward < 0.0:
		return 0.0
	var off: float = absf(local.y if side % 2 == 0 else local.x)
	if off >= WAY_EASE + WAY_WOBBLE:
		return 0.0
	var wobble: float = (relief_noise(Vector2(relief[0] + local.x, relief[1] + local.y) * 0.23 + Vector2(41.0, 13.0)) - 0.5) * 2.0 * WAY_WOBBLE
	var held: float = 1.0 if ways & (1 << ((side + 2) % 4)) != 0 else smoothstep(0.0, WAY_START, toward)
	return (1.0 - smoothstep(WAY_LEVEL + wobble, WAY_EASE + wobble, off)) * held

static func way_cover(relief: PackedFloat32Array, local: Vector2) -> float:
	var ways: int = way_bits(relief)
	if ways == 0:
		return 0.0
	var most: float = 0.0
	for side: int in range(4):
		if ways & (1 << side) != 0:
			most = maxf(most, way_share(relief, local, side, ways))
	return most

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

static func shared_rise(heights: Array[float]) -> float:
	var total: float = 0.0
	for height: float in heights:
		if height < 0.0:
			return 0.0
		total += height
	return total / heights.size()

static func lift_lie(relief: PackedFloat32Array, local: Vector2) -> float:
	var lift: float = MapElevation.lift_at(relief, LIFT_AT, local, relief[2] < 0.0)
	var banks: int = (int(relief[LAND_AT]) >> BANK_AT) & BANK_MASK
	if banks == 0 or relief[2] < 0.0:
		return lift
	return lift + bank_lift(relief, local, banks)


const BANK_WHOLE: float = 3.5
const BANK_GONE: float = 7.0

static func bank_sides(layout: MapLayout, id: String) -> int:
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return 0
	var bits: int = 0
	for direction: String in ["up", "down"]:
		var way: Dictionary = LayoutLand.border_way(layout, id, direction)
		if bool(way.get("eased", false)) and str(way.get("kind", "")) == "bank":
			bits |= 1 << int(way["side"])
	return bits

static func bank_half(side_height: float) -> float:
	return clampf(absf(side_height) * 2.0, 1.5, 3.0)

static func bank_profile(side_height: float, from_side: float, half: float = -1.0) -> float:
	var reach: float = half if half > 0.0 else bank_half(side_height)
	if from_side < 0.0:
		return 2.0 * side_height - bank_profile(side_height, -from_side, reach)
	var s: float = clampf(1.0 - from_side / reach, 0.0, 1.0)
	return side_height * s * s * (1.5 - 0.5 * s)

static func bank_lift(relief: PackedFloat32Array, local: Vector2, banks: int) -> float:
	var total: float = 0.0
	for side: int in range(4):
		if banks & (1 << side) == 0:
			continue
		var toward: float = [-local.x, -local.y, local.x, local.y][side]
		if toward <= 0.0:
			continue
		var along: float = local.y if side % 2 == 0 else local.x
		var weight: float = 1.0 - smoothstep(BANK_WHOLE, BANK_GONE, absf(along))
		if weight <= 0.0:
			continue
		var side_height: float = relief[LIFT_AT + 1 + side] - relief[LIFT_AT]
		var map_along: float = along + (relief[1] if side % 2 == 0 else relief[0])
		var half: float = bank_half(side_height) * (0.8 + 0.4 * relief_noise(Vector2(map_along * 0.31, 7.3)))
		var t: float = toward / (Grid.SIZE * 0.5)
		total += weight * (bank_profile(side_height, Grid.SIZE * 0.5 - toward, half) - side_height * (2.0 * t * t - t * t * t))
	return total

const LAND_FADE: float = 2.0
static func land_fade(relief: PackedFloat32Array, local: Vector2, world: Vector2) -> float:
	var bits: int = int(relief[LAND_AT]) & LAND_MASK if relief.size() > LAND_AT else 0
	if bits == 0:
		return 1.0
	var to_land: float = INF
	for k: int in range(LAND_BITS):
		if bits & (1 << k) == 0:
			continue
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land >= EDGE_WANDER + RELIEF_STEP + LAND_FADE:
		return 1.0
	return smoothstep(RELIEF_STEP, RELIEF_STEP + LAND_FADE, to_land - edge_reach(world))

const EDGE_WANDER: float = 3.6
static func edge_reach(p: Vector2) -> float:
	var n: float = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + Vector2(17.0, 5.0)) * 0.3
	return EDGE_WANDER * smoothstep(0.18, 0.82, n)

const CLIFF_LEAST: float = 2.56
const CLIFF_WANDER: float = 4.5
const CLIFF_TAPER: float = 4.0
const CLIFF_TOE: Vector2 = Vector2(1.5, 5.0)
const CLIFF_CLOSE: float = 2.0
static func cliff_noise(p: Vector2) -> float:
	return edge_noise(p * 0.045) * 0.35 + edge_noise(p * 0.27 + Vector2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55 + Vector2(5.0, -17.0)) * 0.25

static func cliff_reach(p: Vector2) -> float:
	return CLIFF_WANDER * smoothstep(0.15, 0.85, cliff_noise(p))

static func cut_reach(p: Vector2, inside: float) -> float:
	return lerpf(edge_reach(p), cliff_reach(p), smoothstep(0.0, CLIFF_TAPER, inside))

static func toe_reach(p: Vector2, inside: float) -> float:
	return lerpf(CLIFF_TOE.x, CLIFF_TOE.y, smoothstep(0.15, 0.85, cliff_noise(p + Vector2(101.0, 37.0)))) * smoothstep(0.0, CLIFF_CLOSE, inside)

static func edge_noise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var c := Vector2i(int(i.x), int(i.y))
	return lerpf(lerpf(ValueHash.cell(c.x, c.y), ValueHash.cell(c.x + 1, c.y), f.x),
		lerpf(ValueHash.cell(c.x, c.y + 1), ValueHash.cell(c.x + 1, c.y + 1), f.x), f.y)

static func knolls(world: Vector2) -> float:
	var size: float = Grid.SIZE
	var best: float = 0.0
	var base := Vector2(floorf((world.x + size * 0.5) / size), floorf((world.y + size * 0.5) / size))
	for dy: int in range(0, 2):
		for dx: int in range(0, 2):
			var corner: Vector2 = (base + Vector2(dx, dy)) * size - Vector2(size, size) * 0.5
			for k: int in range(2):
				var seed := Vector2(corner.x / size + 131.0 * k, corner.y / size - 71.0 * k)
				if lattice(seed.x + 17.0, seed.y - 5.0) > (KNOLL_SHARE if k == 0 else KNOLL_SHARE * 0.45):
					continue
				var angle: float = lattice(seed.x, seed.y + 41.0) * TAU
				var site: Vector2 = corner + Vector2(cos(angle), sin(angle)) * KNOLL_OFFSET * sqrt(lattice(seed.x - 23.0, seed.y))
				var middle: Vector2 = Vector2(roundf(site.x / size), roundf(site.y / size)) * size
				var room_space: float = site.distance_to(middle) - RELIEF_FLAT - 0.6
				var radius: float = minf(lerpf(KNOLL_RADIUS.x, KNOLL_RADIUS.y, lattice(seed.x + 3.0, seed.y + 7.0)), room_space)
				if radius < 2.2:
					continue
				var t: float = clampf(1.0 - world.distance_squared_to(site) / (radius * radius), 0.0, 1.0)
				best = maxf(best, t * t * lerpf(KNOLL_HEIGHT.x, KNOLL_HEIGHT.y, lattice(seed.x - 9.0, seed.y + 13.0)))
	return best

static func relief_noise(p: Vector2) -> float:
	var cell := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - cell
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a: float = lattice(cell.x, cell.y)
	var b: float = lattice(cell.x + 1.0, cell.y)
	var c: float = lattice(cell.x, cell.y + 1.0)
	var d: float = lattice(cell.x + 1.0, cell.y + 1.0)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)

static func lattice(x: float, y: float) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)


const LAND_UNDER: float = 0.3
const EASE_LIFT: float = 0.06
const PLAY_RADIUS: float = 3.0
const EASE_TAPER: float = 4.0
const EASE_REACH: float = 12.0
const EASE_LEAST: float = 0.4
const EASE_TERRAINS: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD"]
const EDGE_LATTICE: int = 5
const EDGE_STEP: float = 4.0
const EDGE_BITS: int = 2 + EDGE_LATTICE * EDGE_LATTICE
const EDGE_MASK: int = EDGE_BITS + 1
const EDGE_SIZE: int = EDGE_MASK + 1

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
	var per_cell: float = Grid.SIZE / EDGE_STEP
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

const NONE: int = 0
const MERGED: int = 1
const FACED: int = 2

static func land_side(catalogue: MapCatalogue, id: String, side: int) -> int:
	var layout: MapLayout = catalogue.layout
	if MapElevation.on_grid(layout, id):
		return NONE
	var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	if not layout.rooms_at(MapLayout.WORLD, beside).is_empty() or layout.covered(MapLayout.WORLD, beside) \
			or not is_nan(layout.footprint_level(beside)):
		return NONE
	if absf(layout.ground.raise_of(id)) > MapElevation.SAME:
		return FACED
	if MapElevation.water_level(layout, id):
		return MERGED
	return FACED if absf((layout.ground.at_cell(beside) - layout.ground.ground_under(id)) * 0.5) > MapElevation.CLIFF else MERGED

static func side_bit(side: int) -> int:
	return 1 << ((Grid.OFFSETS[side].y + 1) * 3 + (Grid.OFFSETS[side].x + 1))

static func land_sides(catalogue: MapCatalogue, id: String) -> Vector2i:
	var found := Vector2i.ZERO
	var open: int = land_cells_round(catalogue.layout, id)
	for side: int in range(4):
		match land_side(catalogue, id, side):
			MERGED:
				found.x |= side_bit(side) & open
			FACED:
				found.y |= side_bit(side)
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
		if land_side(catalogue, id, side) == FACED:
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
	for j: int in range(EDGE_LATTICE):
		for i: int in range(EDGE_LATTICE):
			points.append(Vector2(cell.x + (-8.0 + EDGE_STEP * i) / Grid.SIZE, cell.y - (-8.0 + EDGE_STEP * j) / Grid.SIZE))
	for height: float in lands_between(layout, points):
		var target: float = height - LAND_UNDER + EASE_LIFT - floor
		far = maxf(far, absf(target))
		result.append(target)
	if far < EASE_LEAST:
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


const GRID_REACH: int = 9
const GRID_COUNT: int = 2 * GRID_REACH + 1
const GRID_AT: int = 3
const GRID_SIZE: int = GRID_AT + GRID_COUNT * GRID_COUNT

static func grid_floor(layout: MapLayout, id: String) -> bool:
	return layout != null and layout.frame_of(id) == MapLayout.WORLD \
		and not (layout.ground != null and layout.ground.is_fixed(id)) and not layout.realised(id) and layout.storey_of(id) == 0 \
		and layout.dims_of(id) == Vector2.ONE and MapElevation.whole_cells(layout, id)

static func floor_grid(layout: MapLayout, id: String) -> PackedFloat32Array:
	var cell: Vector3i = layout.cell_of(id)
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var floor: float = layout.ground.room_floor(id)
	var result := PackedFloat32Array([origin.x, origin.y, floor])
	var heights: PackedFloat32Array = layout.ground.lattice(origin - Vector2.ONE * (GRID_REACH * RELIEF_STEP), RELIEF_STEP, GRID_COUNT)
	for index: int in range(heights.size()):
		result.append(heights[index] - floor)
	return result

static func grid_height(edge: PackedFloat32Array, local: Vector2) -> float:
	var p: Vector2 = (local / RELIEF_STEP) + Vector2.ONE * GRID_REACH
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var x0: int = clampi(int(corner.x), 0, GRID_COUNT - 1)
	var z0: int = clampi(int(corner.y), 0, GRID_COUNT - 1)
	var x1: int = mini(x0 + 1, GRID_COUNT - 1)
	var z1: int = mini(z0 + 1, GRID_COUNT - 1)
	var top: float = lerpf(edge[GRID_AT + z0 * GRID_COUNT + x0], edge[GRID_AT + z0 * GRID_COUNT + x1], f.x)
	var bottom: float = lerpf(edge[GRID_AT + z1 * GRID_COUNT + x0], edge[GRID_AT + z1 * GRID_COUNT + x1], f.x)
	return lerpf(top, bottom, f.y)

static func flat_relief(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var result := PackedFloat32Array([cell.x * Grid.SIZE, -cell.y * Grid.SIZE, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	result.append(float((land_cells_round(catalogue.layout, id) & LAND_MASK) | ((way_sides(catalogue, id) & WAY_MASK) << WAY_AT)))
	return result

static func ease_weight(edge: PackedFloat32Array, local: Vector2) -> float:
	var bits: int = int(edge[EDGE_BITS])
	var to_land: float = INF
	for k: int in range(9):
		if bits & (1 << k) == 0:
			continue
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land == INF:
		return 0.0
	var world := Vector2(edge[0] + local.x, edge[1] + local.y)
	var past: float = to_land - edge_reach(world)
	var weight: float = 1.0
	if past > 0.0:
		var room: float = maxf(local.length() - PLAY_RADIUS, 0.0)
		weight = 0.0 if room <= 0.0 else 1.0 - smoothstep(0.0, 1.0, past / (past + room))
		weight *= 1.0 - smoothstep(EASE_REACH - 4.0, EASE_REACH, past)
	var mask: int = int(edge[EDGE_MASK])
	if mask != 0 and weight > 0.0:
		for k: int in range(9):
			if mask & (1 << k) == 0:
				continue
			var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
			var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
			weight *= smoothstep(0.0, EASE_TAPER, outside.length())
	return weight

static func edge_target(edge: PackedFloat32Array, local: Vector2) -> float:
	var fx: float = clampf((local.x + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var fy: float = clampf((local.y + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var i0: int = mini(floori(fx), EDGE_LATTICE - 2)
	var j0: int = mini(floori(fy), EDGE_LATTICE - 2)
	var tx: float = fx - i0
	var ty: float = fy - j0
	var at := func(i: int, j: int) -> float: return edge[2 + j * EDGE_LATTICE + i]
	return lerpf(lerpf(at.call(i0, j0), at.call(i0 + 1, j0), tx), lerpf(at.call(i0, j0 + 1), at.call(i0 + 1, j0 + 1), tx), ty)
