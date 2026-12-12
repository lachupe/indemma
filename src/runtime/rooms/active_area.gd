class_name ActiveArea
extends RefCounted

const RADIUS: float = 4.0
const WAY_HALF: float = 1.0
const INDOOR_SHARE: float = 0.9
const LOW: float = 0.3
const LOW_KEEP: float = 0.35

var stand: Vector3 = Vector3.ZERO
var indoor: bool = false
var reach: float = RADIUS
var area_rect: Rect2 = Rect2()
var ways: Array[PackedVector3Array] = []
var zone: PackedVector2Array = PackedVector2Array()
var play_scale: float = 1.0

static func outdoor(stand_point: Vector3, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	area.ways_to(doors)
	return area

static func inside(room_floor: Rect2, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.indoor = true
	var size: Vector2 = room_floor.size * INDOOR_SHARE
	area.area_rect = Rect2(room_floor.get_center() - size * 0.5, size)
	var middle: Vector2 = room_floor.get_center()
	area.stand = Vector3(middle.x, 0.0, middle.y)
	area.ways_to(doors)
	return area

static func zoned(outline: PackedVector2Array, stand_point: Vector3, scale: float, doors: Array[Vector3]) -> ActiveArea:
	var area := ActiveArea.new()
	area.zone = outline
	area.play_scale = scale
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	area.ways_to(doors)
	return area

func zone_edge(point: Vector3) -> float:
	var at := Vector2(point.x, point.z)
	var least: float = INF
	for k: int in range(zone.size()):
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, zone[k], zone[(k + 1) % zone.size()])))
	return least if not zone.is_empty() else 0.0

func in_zone(point: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), zone)

func ways_to(doors: Array[Vector3]) -> void:
	for door: Vector3 in doors:
		ways.append(PackedVector3Array([stand, Vector3(door.x, 0.0, door.z)]))

func on_area(point: Vector3, radius: float = 0.0) -> bool:
	if not zone.is_empty():
		return in_zone(point) or zone_edge(point) < radius
	if indoor:
		return area_rect.grow(radius).has_point(Vector2(point.x, point.z))
	return Vector2(point.x - stand.x, point.z - stand.z).length() < reach + radius

func on_way(point: Vector3, radius: float = 0.0) -> bool:
	return way_distance(point) < WAY_HALF * play_scale + radius

func way_distance(point: Vector3) -> float:
	var least: float = INF
	var at := Vector2(point.x, point.z)
	for way: PackedVector3Array in ways:
		var a := Vector2(way[0].x, way[0].z)
		var b := Vector2(way[1].x, way[1].z)
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
	return least

func keeps_clear(point: Vector3, radius: float) -> bool:
	return not on_area(point, radius) and not on_way(point, radius)

func allows(point: Vector3, radius: float, height: float, trunk: float = -1.0) -> bool:
	var tree: bool = trunk >= 0.0
	if at_door(point, trunk if tree else radius):
		return false
	if not on_way(point, trunk if tree else radius) and not on_area(point, radius * 0.5 if tree else radius):
		return true
	return not tree and height <= LOW and low_kept(point)

func at_door(point: Vector3, radius: float = 0.0) -> bool:
	if not indoor:
		return false
	var at := Vector2(point.x, point.z)
	for way: PackedVector3Array in ways:
		if at.distance_to(Vector2(way[1].x, way[1].z)) < WAY_HALF * play_scale + radius:
			return true
	return false

static func low_kept(point: Vector3) -> bool:
	var key: int = hash(Vector2i(roundi(point.x * 40.0), roundi(point.z * 40.0)))
	return float(posmod(key, 1000)) / 1000.0 < LOW_KEEP

func holds(point: Vector3, radius: float = 0.0) -> bool:
	if not zone.is_empty():
		return in_zone(point) and zone_edge(point) >= radius - 0.001
	if indoor:
		return area_rect.grow(-radius).has_point(Vector2(point.x, point.z))
	return Vector2(point.x - stand.x, point.z - stand.z).length() <= reach - radius + 0.001

func on_way_wholly(point: Vector3, radius: float = 0.0) -> bool:
	return zone.is_empty() and way_distance(point) <= WAY_HALF - radius + 0.001

func takes(point: Vector3, radius: float = 0.0) -> bool:
	return holds(point, radius) or on_way_wholly(point, radius)

func clamp_in(point: Vector3, margin: float = 0.0) -> Vector3:
	if not zone.is_empty():
		if holds(point, margin):
			return point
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

func bounds() -> Rect2:
	if not zone.is_empty():
		var box := Rect2(zone[0], Vector2.ZERO)
		for point: Vector2 in zone:
			box = box.expand(point)
		return box
	if indoor:
		return area_rect
	return Rect2(stand.x - reach, stand.z - reach, reach * 2.0, reach * 2.0)
