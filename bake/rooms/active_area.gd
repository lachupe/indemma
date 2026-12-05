class_name ActiveArea
extends RefCounted
## The room's active area (FEAT.303): the one place of a room where the figure, other players, mobs, loot and corpses stand,
## and the ways from it to each open exit. Everything that stands or is placed in a room asks it, and nothing else keeps a
## notion of a clear middle (tests/active_area_smoke.gd forbids the old ones across the tree).
##
## The user, 2026-11-16: "We need an area in a room, where player, mobs, loot, corpses etc can stand - active area ... it has
## to be always the same relative size. Relative to player." Decided:
##   - outdoors a disc RADIUS round the stand point, fixed against the figure: never changes with the room, the zoom or the dial;
##   - indoors (a built interior) the room's floor drawn in to INDOOR_SHARE; the rim is for props against the walls;
##   - the stand point is the room's middle, on the road where the room has one, or where a hand set it (the room's
##     `spot:player` set by hand): one function, the runtime's RoomArea.stand_of(), where later rules go;
##   - the ways: a strip WAY_HALF either side of the line from the stand point to each open exit;
##   - not bald: nothing taller than LOW stands on the area or a way; lower pieces (tufts, stubble, small stones, small lying
##     props) may, thinned to LOW_KEEP (low_kept()). LOW is figure-scale and never on the distance dial.
##
## Room-local, the room's own frame (x east, z south, the room's middle at 0, Grid.SIZE across), as the dressing places in.
## Pure data and geometry: the bake and the game agree on it (src/shared).

## The disc's radius outdoors (the user: "Try 8" across), in room units at full size.
const RADIUS: float = 4.0
## Half a way's width (the ways are about 2 units wide).
const WAY_HALF: float = 1.0
## How much of an indoor floor the area takes, each way (the user: "about 90%").
const INDOOR_SHARE: float = 0.9
## The tallest a piece may stand on the area or a way (figure-scale: the figure is 1.7).
const LOW: float = 0.3
## The share of low pieces kept on the area and the ways (the rest of the ground beside keeps all of its).
const LOW_KEEP: float = 0.35
## The middle of the area the distance dial's extra ranks never cover, at any zoom (FEAT.294's far ranks of a room the
## figure is not in may stand on the rest of the area and the ways; zoomed far out in its own room the clearing may shrink
## but never closes over the figure).
const CORE: float = 2.0

## The stand point (room-local, y 0).
var stand: Vector3 = Vector3.ZERO
## Whether the area is an indoor floor (`area_rect`), else the disc round `stand`.
var indoor: bool = false
## Outdoors, the disc's radius: RADIUS, or CORE for core().
var reach: float = RADIUS
## Indoors, the area's rectangle on the floor (x, z).
var area_rect: Rect2 = Rect2()
## Each way as [from, to] (room-local, y 0): from the stand point to the middle of the exit's side.
var ways: Array[PackedVector3Array] = []
## A play zone's outline (FEAT.268, PlayZone), x and z of the room's frame: where set, the area is this outline, not the disc or the
## floor, its ways are `play_scale` as wide and nobody stands on them (a crowd stays in the zone: no ledge over a void).
var zone: PackedVector2Array = PackedVector2Array()
## The scale the room's figures are drawn at (PlayZone.scale_of()): 1, less in a play zone.
var play_scale: float = 1.0

## An outdoor area: the disc round `stand`, a way to each of `doors` (the exits' points, room-local).
static func outdoor(stand_point: Vector3, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	area.ways_to(doors)
	return area

## An indoor area: `room_floor` (x, z) drawn in to INDOOR_SHARE about its middle, a way to each of `doors`.
static func inside(room_floor: Rect2, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.indoor = true
	var size: Vector2 = room_floor.size * INDOOR_SHARE
	area.area_rect = Rect2(room_floor.get_center() - size * 0.5, size)
	var middle: Vector2 = room_floor.get_center()
	area.stand = Vector3(middle.x, 0.0, middle.y)
	area.ways_to(doors)
	return area

## A play zone's area (FEAT.268): `outline` (room frame x, z) round `stand_point`, its figures at `scale`, a way to each of `doors`.
static func zoned(outline: PackedVector2Array, stand_point: Vector3, scale: float, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.zone = outline
	area.play_scale = scale
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	area.ways_to(doors)
	return area

## How far `point` is from the zone's outline (0 with no zone).
func zone_edge(point: Vector3) -> float:
	var at := Vector2(point.x, point.z)
	var least: float = INF
	for k: int in range(zone.size()):
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, zone[k], zone[(k + 1) % zone.size()])))
	return least if not zone.is_empty() else 0.0

## Whether `point` is inside the zone's outline.
func in_zone(point: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), zone)

## Adds a way from the stand point to each of `doors`.
func ways_to(doors: Array[Vector3]) -> void:
	for door: Vector3 in doors:
		ways.append(PackedVector3Array([stand, Vector3(door.x, 0.0, door.z)]))

## Whether a piece reaching `radius` round `point` overlaps the area.
func on_area(point: Vector3, radius: float = 0.0) -> bool:
	if not zone.is_empty():
		return in_zone(point) or zone_edge(point) < radius
	if indoor:
		return area_rect.grow(radius).has_point(Vector2(point.x, point.z))
	return Vector2(point.x - stand.x, point.z - stand.z).length() < reach + radius

## The area's CORE alone, with no ways: what the distance dial's extra ranks keep off in a room the figure is not in
## (DialRanks): they may stand on the rest of the area and on the ways, and shrink to nothing before the figure arrives.
func core() -> ActiveArea:
	var inner := ActiveArea.new()
	inner.stand = stand
	inner.indoor = indoor
	inner.area_rect = area_rect
	inner.zone = zone   # (a play zone is its own core: it is small already)
	inner.play_scale = play_scale
	inner.reach = CORE
	return inner

## Whether a piece reaching `radius` round `point` overlaps a way.
func on_way(point: Vector3, radius: float = 0.0) -> bool:
	return way_distance(point) < WAY_HALF * play_scale + radius

## How far `point` is from the nearest way's middle line (INF with no way).
func way_distance(point: Vector3) -> float:
	var least: float = INF
	var at := Vector2(point.x, point.z)
	for way: PackedVector3Array in ways:
		var a := Vector2(way[0].x, way[0].z)
		var b := Vector2(way[1].x, way[1].z)
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
	return least

## Whether scenery reaching `radius` round `point` keeps off the area and the ways.
func keeps_clear(point: Vector3, radius: float) -> bool:
	return not on_area(point, radius) and not on_way(point, radius)

## Whether a tree with its trunk `trunk` round and its crown `crown` round keeps clear: its crown over the area by no more than
## half its reach (the clearing's rim lies under the wood's edge, its middle under the sky), its trunk off the ways (crowns
## may meet over a path through a wood).
func keeps_clear_tree(point: Vector3, crown: float, trunk: float) -> bool:
	return not on_area(point, crown * 0.5) and not on_way(point, trunk)

## Whether a piece `height` tall may stand at `point`, reaching `radius`: anywhere off the area and the ways; on them only a
## piece no taller than LOW, thinned (low_kept()).
func allows(point: Vector3, radius: float, height: float) -> bool:
	if keeps_clear(point, radius):
		return true
	return height <= LOW and low_kept(point)

## Whether a low piece at `point` on the area or a way is one of the LOW_KEEP kept: by the point alone, so the same piece
## is kept every time and no draw of the caller's is used.
static func low_kept(point: Vector3) -> bool:
	var key: int = hash(Vector2i(roundi(point.x * 40.0), roundi(point.z * 40.0)))
	return float(posmod(key, 1000)) / 1000.0 < LOW_KEEP

## Whether someone reaching `radius` round `point` stands wholly inside the area.
func holds(point: Vector3, radius: float = 0.0) -> bool:
	if not zone.is_empty():
		return in_zone(point) and zone_edge(point) >= radius - 0.001
	if indoor:
		return area_rect.grow(-radius).has_point(Vector2(point.x, point.z))
	return Vector2(point.x - stand.x, point.z - stand.z).length() <= reach - radius + 0.001

## Whether someone reaching `radius` round `point` stands wholly on a way (its middle line within WAY_HALF less the reach).
func on_way_wholly(point: Vector3, radius: float = 0.0) -> bool:
	return zone.is_empty() and way_distance(point) <= WAY_HALF - radius + 0.001

## Where someone reaching `radius` may stand: inside the area, else (a crowd spilling) wholly on a way.
func takes(point: Vector3, radius: float = 0.0) -> bool:
	return holds(point, radius) or on_way_wholly(point, radius)

## `point` brought inside the area, `margin` in from its edge: unchanged where it is.
func clamp_in(point: Vector3, margin: float = 0.0) -> Vector3:
	if not zone.is_empty():
		if holds(point, margin):
			return point
		# The nearest point of the outline, then in toward the stand point by the margin (no further than the stand point).
		var at := Vector2(point.x, point.z)
		var best := Vector2(stand.x, stand.z)
		for k: int in range(zone.size()):
			var on: Vector2 = Geometry2D.get_closest_point_to_segment(at, zone[k], zone[(k + 1) % zone.size()])
			best = on if k == 0 or on.distance_to(at) < best.distance_to(at) else best
		var inward := Vector2(stand.x, stand.z) - best
		best += inward.normalized() * minf(margin, inward.length()) if inward.length() > 0.0001 else Vector2.ZERO
		return Vector3(best.x, point.y, best.y)
	if indoor:
		var inner: Rect2 = area_rect.grow(-minf(margin, minf(area_rect.size.x, area_rect.size.y) * 0.5))
		return Vector3(clampf(point.x, inner.position.x, inner.end.x), point.y, clampf(point.z, inner.position.y, inner.end.y))
	var off := Vector2(point.x - stand.x, point.z - stand.z)
	var most: float = maxf(reach - margin, 0.0)
	if off.length() <= most:
		return point
	off = off.normalized() * most
	return Vector3(stand.x + off.x, point.y, stand.z + off.y)

## The area's box on the floor (x, z): the disc's square outdoors.
func bounds() -> Rect2:
	if not zone.is_empty():
		var box := Rect2(zone[0], Vector2.ZERO)
		for point: Vector2 in zone:
			box = box.expand(point)
		return box
	if indoor:
		return area_rect
	return Rect2(stand.x - reach, stand.z - reach, reach * 2.0, reach * 2.0)
