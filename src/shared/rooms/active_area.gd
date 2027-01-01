class_name ActiveArea
extends RefCounted

const RADIUS: float = 4.0
const WAY_HALF: float = 1.0
const DOORSTEP: float = 4.0
const INDOOR_SHARE: float = 0.9
const LOW: float = 0.3
const LOW_KEEP: float = 0.35

var stand: Vector3 = Vector3.ZERO
var indoor: bool = false
var reach: float = RADIUS
var area_rect: Rect2 = Rect2()
var ways: Array[PackedVector3Array] = []
var swings: Array[Rect2] = []
## Floor nothing is set on whatever the side: a rock standing in the room (RoomSpots.ROCK_KEPT).
var blocked: Array[Rect2] = []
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

const ROAD_STEP: float = 0.25
const ON_ROAD: float = 0.2
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

static func swings_of_room(catalogue: MapCatalogue, room: String, sides_known: Array[Dictionary]) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if catalogue == null or sides_known.size() != 4 or not WayRecords.ours(catalogue):
		return found
	var probe := ActiveArea.new()
	for side: int in sides_known.size():
		if TypedRead.arr(sides_known[side], "targets").is_empty():
			continue
		var row := WayRecords.side_row(catalogue, room, Grid.SIDES[side])
		probe.reserve_swing(row, room, side)
	return probe.swings

static func of_room(play_zone: Dictionary, anchors: Dictionary, road_lines: Dictionary, sides_known: Array[Dictionary],
		interior: bool, catalogue: MapCatalogue, room: String, kept_swings: Array[Rect2] = []) -> ActiveArea:
	var doors: Array[Vector3] = doors_of(sides_known)
	var area: ActiveArea
	if not play_zone.is_empty():
		area = zoned(PlayZone.outline_of(play_zone), PlayZone.stand_of(play_zone), PlayZone.scale_in(play_zone), doors)
	elif interior:
		var half: float = Grid.SIZE * 0.5
		area = inside(Rect2(-half, -half, Grid.SIZE, Grid.SIZE), doors)
	else:
		area = outdoor(stand_of(anchors, road_lines), doors)
	if catalogue != null and not doors.is_empty():
		area.swings = swings_of_room(catalogue, room, sides_known)
	elif not kept_swings.is_empty():
		area.swings = kept_swings.duplicate()
	area.blocked = RoomSpots.route_kept(TypedRead.dict(anchors, RoomSpots.ROCK_KEPT))
	return area

static func leaf_on(row: Dictionary, f: String) -> Dictionary:
	var leaf := TypedRead.dict(row, "leaf")
	return leaf.merged(TypedRead.dict(TypedRead.dict(leaf, "per_face"), f), true)

func reserve_swing(row: Dictionary, room: String, side: int) -> void:
	if not WayRecords.shuts(row):
		return
	var faces := TypedRead.dict(row, "faces")
	for f: String in faces:
		var face := TypedRead.dict(faces, f)
		if face.get("room") != room or face.get("dir") != Grid.SIDES[side] or TypedRead.flag(face, "leafless"):
			continue
		var window := TypedRead.dict(face, "window")
		var at := TypedRead.arr(window, "at")
		if at.size() != 2:
			continue
		var leaf := leaf_on(row, f)
		var reach := DoorwayOpenings.reach_in(leaf, TypedRead.num(window, "depth", 0.0))
		if reach <= 0.0:
			continue
		var width := TypedRead.num_of(TypedRead.arr(leaf, "size")[0])
		var east: float = at[0]
		var north: float = at[1]
		var centre := Vector2(east, -north)
		var normal := Vector2(SIDE_NORMALS[side].x, SIDE_NORMALS[side].z)
		var tangent := normal.orthogonal()
		var first := centre - tangent * width * 0.5
		var last := centre + tangent * width * 0.5 - normal * reach
		swings.append(Rect2(first, last - first).abs())

func clears_swing(point: Vector3, radius: float) -> bool:
	var at := Vector2(point.x, point.z)
	for sweep: Rect2 in swings + blocked:
		if sweep.has_point(at) or at.distance_squared_to(at.clamp(sweep.position, sweep.end)) < radius * radius:
			return false
	return true

static func doors_of(sides: Array[Dictionary]) -> Array[Vector3]:
	var doors: Array[Vector3] = []
	var half: float = Grid.SIZE * 0.5
	if sides.size() != 4:
		return doors
	for side: int in range(4):
		var facts: Dictionary = sides[side]
		if (facts.get("targets", []) as Array).is_empty():
			continue
		var toward: Vector3 = facts.get("toward", Vector3.ZERO)
		doors.append(SIDE_NORMALS[side] * half + Vector3(toward.x, 0.0, toward.z))
	return doors

static func every_side() -> Array[Vector3]:
	var doors: Array[Vector3] = []
	for normal: Vector3 in SIDE_NORMALS:
		doors.append(normal * Grid.SIZE * 0.5)
	return doors

static func stand_of(anchors: Dictionary, road_lines: Dictionary) -> Vector3:
	var hand: Dictionary = anchors.get("spot:player", {})
	if bool(hand.get("by_hand", false)):
		var at: Vector3 = WayShape.point(hand)
		return Vector3(at.x, 0.0, at.z)
	var on_road: Vector3 = road_point(road_lines)
	return on_road if on_road.is_finite() else Vector3.ZERO

static func road_point(record: Dictionary) -> Vector3:
	if record.is_empty():
		return Vector3.INF
	var scale: Vector2 = record["scale"]
	var best := Vector3.INF
	var steps: int = int(RADIUS / ROAD_STEP)
	for ix: int in range(-steps, steps + 1):
		for iz: int in range(-steps, steps + 1):
			var point := Vector3(ix * ROAD_STEP, 0.0, iz * ROAD_STEP)
			if point.length() > RADIUS or (best.is_finite() and point.length() >= best.length()):
				continue
			var at := Vector2(point.x * scale.x, point.z * scale.y)
			for part: Dictionary in record["parts"]:
				if RoadLines.road_distance(part, at, record["widths"], record["styles"], record["offsets"], record["reach"]) < ON_ROAD:
					best = point
					break
	return best

func laid() -> ActiveArea:
	if zone.is_empty() or play_scale >= 1.0:
		return self
	var out := PackedVector2Array()
	var middle := Vector2(stand.x, stand.z)
	for point: Vector2 in zone:
		out.append(middle + (point - middle) / play_scale)
	var doors: Array[Vector3] = []
	for way: PackedVector3Array in ways:
		doors.append(stand + (way[1] - stand) / play_scale)
	var made := zoned(out, stand, 1.0, doors)
	made.blocked = blocked
	return made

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

func on_doorstep(point: Vector3, radius: float = 0.0) -> bool:
	if not zone.is_empty():
		return false
	var at := Vector2(point.x, point.z)
	for way: PackedVector3Array in ways:
		var door := Vector2(way[1].x, way[1].z)
		var inward := Vector2(-signf(door.x), 0.0) if absf(door.x) > absf(door.y) else Vector2(0.0, -signf(door.y))
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, door, door + inward * DOORSTEP)) < WAY_HALF + radius:
			return true
	return false

func keeps_clear(point: Vector3, radius: float) -> bool:
	return not on_area(point, radius) and not on_way(point, radius)

func allows(point: Vector3, radius: float, height: float, trunk: float = -1.0) -> bool:
	var tree: bool = trunk >= 0.0
	var footprint := trunk if tree else radius
	if not clears_swing(point, footprint) or at_door(point, footprint):
		return false
	if not on_way(point, trunk if tree else radius) and not on_area(point, radius * 0.5 if tree else radius):
		return true
	return not tree and height <= LOW and low_kept(point)

func grows(point: Vector3) -> bool:
	return clears_swing(point, 0.0) and not at_door(point)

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
