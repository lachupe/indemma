class_name GroundKinds
extends RefCounted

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

const END_CLOSED: int = 0

const END_JOINT: int = 1

const END_HIP: int = 2

const END_HOLLOW: int = 3

const END_LAND: int = 4

const END_MEETS: int = 5

const CORNER_POINTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]

const CORNER_WAYS: Array[Vector3i] = [Vector3i(-1, 1, 0), Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, -1, 0)]

static func cliff_clear(sides: Vector4, spans: Array, local: Vector2, world: Vector2, radius: float, corners: Vector4 = Vector4.ZERO) -> bool:
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	if corners != Vector4.ZERO:
		for corner: int in range(4):
			if corners[corner] > 0.5 and local.distance_to(CORNER_POINTS[corner]) < ReliefMaths.CLIFF_TOE.y + radius + CLIFF_KEEP:
				return false
	for side: int in range(4):
		if sides[side] == 0.0 or (spans[side] as Array).is_empty():
			continue
		var stretch: Vector2 = spans[side][0]
		var along: float = local.y if side % 2 == 0 else local.x
		var away: float = Vector2(from_side[side], maxf(maxf(stretch.x - along, along - stretch.y), 0.0)).length()
		var inside: float = minf(along - stretch.x, stretch.y - along)
		var reach: float = ReliefMaths.cut_reach(world, inside)
		if sides[side] < 0.0:
			var on_line: Vector2 = world + Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y) * from_side[side]
			reach = ReliefMaths.toe_reach(on_line, inside)
		if away < reach + radius + CLIFF_KEEP:
			return false
	return true

const CLIFF_KEEP: float = 0.4

const CLIFF_SHORT: float = ReliefMaths.EDGE_WANDER

static func span_covers(stretches: Array, at: float) -> bool:
	for stretch: Vector2 in stretches:
		if stretch.y - stretch.x > 0.001 and stretch.x <= at and at <= stretch.y:
			return true
	return false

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
	if to_land < ReliefMaths.EDGE_WANDER:
		nearest = to_land - ReliefMaths.edge_reach(world)
	elif to_land < INF:
		nearest = to_land - ReliefMaths.EDGE_WANDER
	for side: int in range(4, mini(8, spans.size())):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			var away: float = Vector2(from_side[side - 4], past).length()
			if away < ReliefMaths.CLIFF_WANDER:
				nearest = minf(nearest, away - ReliefMaths.cut_reach(world, minf(along - stretch.x, stretch.y - along)))
			else:
				nearest = minf(nearest, away - ReliefMaths.CLIFF_WANDER)
	return nearest

const LAND_PAST: float = 100.0

const GROUND_RECTS: int = 16

const GROUND_REACH: float = 0.45

const MARSH_UNBAKED: float = 0.2

const CUT_FEET_META: StringName = &"cut_feet"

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

const JOIN_GAP: float = 2.0

const COLOURS: Dictionary = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f", "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361", "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}

const COLOUR_NONE: String = "73796c"

const HIDDEN_SCALE: float = 0.000001

const STRIDE: int = 20

const NOT_LISTED: int = -1000000

const SEA_DROP: float = 1.2

const SEA_FLOOR: float = 1.5

const SEA_LIP: float = 2.0

const SEA_FRONT_LIP: float = -0.1

const SEA_COLOUR := Color("3d5a6b")

const DEEP_SEA_COLOUR := Color("2f5372")

static func sea_sides(resolved: Dictionary) -> Array[String]:
	var sides: Array[String] = front_sides(resolved)
	var kinds: Variant = resolved.get("side_kinds", null)
	if kinds is Dictionary:
		for side: Variant in kinds:
			var kind: Variant = (kinds as Dictionary)[side]
			if kind is Dictionary and str((kind as Dictionary).get("kind", "")) == SEA_EDGE and str(side) in SEA_SIDES \
					and not str(side) in sides:
				sides.append(str(side))
	return sides

static func front_sides(resolved: Dictionary) -> Array[String]:
	var sides: Array[String] = []
	var front: Variant = resolved.get("waterfront", null)
	if front is Dictionary:
		for side: Variant in (front as Dictionary).get("water_sides", []):
			if str(side) in SEA_SIDES and not str(side) in sides:
				sides.append(str(side))
	return sides

const SEA_EDGE: String = "sea_edge"

const SEA_SIDES: Array[String] = ["north", "east", "south", "west"]
