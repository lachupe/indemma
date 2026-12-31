class_name ActiveArea
extends RefCounted
const LapSpy_active_area = preload("res://tools/lap_spy.gd")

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
var swings: Array[Rect2] = []
var zone: PackedVector2Array = PackedVector2Array()
var play_scale: float = 1.0

static func outdoor(stand_point: Vector3, doors: Array[Vector3]) -> ActiveArea:
	LapSpy_active_area.lap("active_area:20")
	var area := ActiveArea.new()
	LapSpy_active_area.lap("active_area:21")
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	LapSpy_active_area.lap("active_area:22")
	area.ways_to(doors)
	LapSpy_active_area.lap("active_area:23")
	return area

static func inside(room_floor: Rect2, doors: Array[Vector3]) -> ActiveArea:
	LapSpy_active_area.lap("active_area:26")
	var area := ActiveArea.new()
	LapSpy_active_area.lap("active_area:27")
	area.indoor = true
	LapSpy_active_area.lap("active_area:28")
	var size: Vector2 = room_floor.size * INDOOR_SHARE
	LapSpy_active_area.lap("active_area:29")
	area.area_rect = Rect2(room_floor.get_center() - size * 0.5, size)
	LapSpy_active_area.lap("active_area:30")
	var middle: Vector2 = room_floor.get_center()
	LapSpy_active_area.lap("active_area:31")
	area.stand = Vector3(middle.x, 0.0, middle.y)
	LapSpy_active_area.lap("active_area:32")
	area.ways_to(doors)
	LapSpy_active_area.lap("active_area:33")
	return area

static func zoned(outline: PackedVector2Array, stand_point: Vector3, scale: float, doors: Array[Vector3]) -> ActiveArea:
	LapSpy_active_area.lap("active_area:36")
	var area := ActiveArea.new()
	LapSpy_active_area.lap("active_area:37")
	area.zone = outline
	LapSpy_active_area.lap("active_area:38")
	area.play_scale = scale
	LapSpy_active_area.lap("active_area:39")
	area.stand = Vector3(stand_point.x, 0.0, stand_point.z)
	LapSpy_active_area.lap("active_area:40")
	area.ways_to(doors)
	LapSpy_active_area.lap("active_area:41")
	return area

const ROAD_STEP: float = 0.25
const ON_ROAD: float = 0.2
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

static func swings_of_room(catalogue: MapCatalogue, room: String, sides_known: Array[Dictionary]) -> Array[Rect2]:
	LapSpy_active_area.lap("active_area:48")
	var found: Array[Rect2] = []
	LapSpy_active_area.lap("active_area:49")
	if catalogue == null or sides_known.size() != 4 or not WayRecords.ours(catalogue):
		LapSpy_active_area.lap("active_area:50")
		return found
	LapSpy_active_area.lap("active_area:51")
	var probe := ActiveArea.new()
	LapSpy_active_area.lap("active_area:52")
	for side: int in sides_known.size():
		LapSpy_active_area.lap("active_area:53")
		if TypedRead.arr(sides_known[side], "targets").is_empty():
			LapSpy_active_area.lap("active_area:54")
			continue
		LapSpy_active_area.lap("active_area:55")
		var row := WayRecords.side_row(catalogue, room, Grid.SIDES[side])
		LapSpy_active_area.lap("active_area:56")
		probe.reserve_swing(row, room, side)
	LapSpy_active_area.lap("active_area:57")
	return probe.swings

static func of_room(play_zone: Dictionary, anchors: Dictionary, road_lines: Dictionary, sides_known: Array[Dictionary],
		interior: bool, catalogue: MapCatalogue, room: String, kept_swings: Array[Rect2] = []) -> ActiveArea:
	LapSpy_active_area.lap("active_area:61")
	var doors: Array[Vector3] = doors_of(sides_known)
	LapSpy_active_area.lap("active_area:62")
	var area: ActiveArea
	LapSpy_active_area.lap("active_area:63")
	if not play_zone.is_empty():
		LapSpy_active_area.lap("active_area:64")
		area = zoned(PlayZone.outline_of(play_zone), PlayZone.stand_of(play_zone), PlayZone.scale_in(play_zone), doors)
	elif interior:
		LapSpy_active_area.lap("active_area:66")
		var half: float = Grid.SIZE * 0.5
		LapSpy_active_area.lap("active_area:67")
		area = inside(Rect2(-half, -half, Grid.SIZE, Grid.SIZE), doors)
	else:
		LapSpy_active_area.lap("active_area:69")
		area = outdoor(stand_of(anchors, road_lines), doors)
	LapSpy_active_area.lap("active_area:70")
	if catalogue != null and not doors.is_empty():
		LapSpy_active_area.lap("active_area:71")
		area.swings = swings_of_room(catalogue, room, sides_known)
	elif not kept_swings.is_empty():
		LapSpy_active_area.lap("active_area:73")
		area.swings = kept_swings.duplicate()
	LapSpy_active_area.lap("active_area:74")
	return area

static func leaf_on(row: Dictionary, f: String) -> Dictionary:
	LapSpy_active_area.lap("active_area:77")
	var leaf := TypedRead.dict(row, "leaf")
	LapSpy_active_area.lap("active_area:78")
	return leaf.merged(TypedRead.dict(TypedRead.dict(leaf, "per_face"), f), true)

func reserve_swing(row: Dictionary, room: String, side: int) -> void:
	LapSpy_active_area.lap("active_area:81")
	if not WayRecords.shuts(row):
		LapSpy_active_area.lap("active_area:82")
		return
	LapSpy_active_area.lap("active_area:83")
	var faces := TypedRead.dict(row, "faces")
	LapSpy_active_area.lap("active_area:84")
	for f: String in faces:
		LapSpy_active_area.lap("active_area:85")
		var face := TypedRead.dict(faces, f)
		LapSpy_active_area.lap("active_area:86")
		if face.get("room") != room or face.get("dir") != Grid.SIDES[side] or TypedRead.flag(face, "leafless"):
			LapSpy_active_area.lap("active_area:87")
			continue
		LapSpy_active_area.lap("active_area:88")
		var at := TypedRead.arr(TypedRead.dict(face, "window"), "at")
		LapSpy_active_area.lap("active_area:89")
		if at.size() != 2:
			LapSpy_active_area.lap("active_area:90")
			continue
		LapSpy_active_area.lap("active_area:91")
		var leaf := leaf_on(row, f)
		LapSpy_active_area.lap("active_area:92")
		var reach := DoorwayOpenings.reach_in(leaf)
		LapSpy_active_area.lap("active_area:93")
		if reach <= 0.0:
			LapSpy_active_area.lap("active_area:94")
			continue
		LapSpy_active_area.lap("active_area:95")
		var width := TypedRead.num_of(TypedRead.arr(leaf, "size")[0])
		LapSpy_active_area.lap("active_area:96")
		var east: float = at[0]
		LapSpy_active_area.lap("active_area:97")
		var north: float = at[1]
		LapSpy_active_area.lap("active_area:98")
		var centre := Vector2(east, -north)
		LapSpy_active_area.lap("active_area:99")
		var normal := Vector2(SIDE_NORMALS[side].x, SIDE_NORMALS[side].z)
		LapSpy_active_area.lap("active_area:100")
		var tangent := normal.orthogonal()
		LapSpy_active_area.lap("active_area:101")
		var first := centre - tangent * width * 0.5
		LapSpy_active_area.lap("active_area:102")
		var last := centre + tangent * width * 0.5 - normal * reach
		LapSpy_active_area.lap("active_area:103")
		swings.append(Rect2(first, last - first).abs())

func clears_swing(point: Vector3, radius: float) -> bool:
	LapSpy_active_area.lap("active_area:106")
	var at := Vector2(point.x, point.z)
	LapSpy_active_area.lap("active_area:107")
	for sweep: Rect2 in swings:
		LapSpy_active_area.lap("active_area:108")
		if sweep.has_point(at) or at.distance_squared_to(at.clamp(sweep.position, sweep.end)) < radius * radius:
			LapSpy_active_area.lap("active_area:109")
			return false
	LapSpy_active_area.lap("active_area:110")
	return true

static func doors_of(sides: Array[Dictionary]) -> Array[Vector3]:
	LapSpy_active_area.lap("active_area:113")
	var doors: Array[Vector3] = []
	LapSpy_active_area.lap("active_area:114")
	var half: float = Grid.SIZE * 0.5
	LapSpy_active_area.lap("active_area:115")
	if sides.size() != 4:
		LapSpy_active_area.lap("active_area:116")
		return doors
	LapSpy_active_area.lap("active_area:117")
	for side: int in range(4):
		LapSpy_active_area.lap("active_area:118")
		var facts: Dictionary = sides[side]
		LapSpy_active_area.lap("active_area:119")
		if (facts.get("targets", []) as Array).is_empty():
			LapSpy_active_area.lap("active_area:120")
			continue
		LapSpy_active_area.lap("active_area:121")
		var toward: Vector3 = facts.get("toward", Vector3.ZERO)
		LapSpy_active_area.lap("active_area:122")
		doors.append(SIDE_NORMALS[side] * half + Vector3(toward.x, 0.0, toward.z))
	LapSpy_active_area.lap("active_area:123")
	return doors

static func every_side() -> Array[Vector3]:
	LapSpy_active_area.lap("active_area:126")
	var doors: Array[Vector3] = []
	LapSpy_active_area.lap("active_area:127")
	for normal: Vector3 in SIDE_NORMALS:
		LapSpy_active_area.lap("active_area:128")
		doors.append(normal * Grid.SIZE * 0.5)
	LapSpy_active_area.lap("active_area:129")
	return doors

static func stand_of(anchors: Dictionary, road_lines: Dictionary) -> Vector3:
	LapSpy_active_area.lap("active_area:132")
	var hand: Dictionary = anchors.get("spot:player", {})
	LapSpy_active_area.lap("active_area:133")
	if bool(hand.get("by_hand", false)):
		LapSpy_active_area.lap("active_area:134")
		var at: Vector3 = WayShape.point(hand)
		LapSpy_active_area.lap("active_area:135")
		return Vector3(at.x, 0.0, at.z)
	LapSpy_active_area.lap("active_area:136")
	var on_road: Vector3 = road_point(road_lines)
	LapSpy_active_area.lap("active_area:137")
	return on_road if on_road.is_finite() else Vector3.ZERO

static func road_point(record: Dictionary) -> Vector3:
	LapSpy_active_area.lap("active_area:140")
	if record.is_empty():
		LapSpy_active_area.lap("active_area:141")
		return Vector3.INF
	LapSpy_active_area.lap("active_area:142")
	var scale: Vector2 = record["scale"]
	LapSpy_active_area.lap("active_area:143")
	var best := Vector3.INF
	LapSpy_active_area.lap("active_area:144")
	var steps: int = int(RADIUS / ROAD_STEP)
	LapSpy_active_area.lap("active_area:145")
	for ix: int in range(-steps, steps + 1):
		LapSpy_active_area.lap("active_area:146")
		for iz: int in range(-steps, steps + 1):
			LapSpy_active_area.lap("active_area:147")
			var point := Vector3(ix * ROAD_STEP, 0.0, iz * ROAD_STEP)
			LapSpy_active_area.lap("active_area:148")
			if point.length() > RADIUS or (best.is_finite() and point.length() >= best.length()):
				LapSpy_active_area.lap("active_area:149")
				continue
			LapSpy_active_area.lap("active_area:150")
			var at := Vector2(point.x * scale.x, point.z * scale.y)
			LapSpy_active_area.lap("active_area:151")
			for part: Dictionary in record["parts"]:
				LapSpy_active_area.lap("active_area:152")
				if RoadLines.road_distance(part, at, record["widths"], record["styles"], record["offsets"], record["reach"]) < ON_ROAD:
					LapSpy_active_area.lap("active_area:153")
					best = point
					LapSpy_active_area.lap("active_area:154")
					break
	LapSpy_active_area.lap("active_area:155")
	return best

func laid() -> ActiveArea:
	LapSpy_active_area.lap("active_area:158")
	if zone.is_empty() or play_scale >= 1.0:
		LapSpy_active_area.lap("active_area:159")
		return self
	LapSpy_active_area.lap("active_area:160")
	var out := PackedVector2Array()
	LapSpy_active_area.lap("active_area:161")
	var middle := Vector2(stand.x, stand.z)
	LapSpy_active_area.lap("active_area:162")
	for point: Vector2 in zone:
		LapSpy_active_area.lap("active_area:163")
		out.append(middle + (point - middle) / play_scale)
	LapSpy_active_area.lap("active_area:164")
	var doors: Array[Vector3] = []
	LapSpy_active_area.lap("active_area:165")
	for way: PackedVector3Array in ways:
		LapSpy_active_area.lap("active_area:166")
		doors.append(stand + (way[1] - stand) / play_scale)
	LapSpy_active_area.lap("active_area:167")
	return zoned(out, stand, 1.0, doors)

func zone_edge(point: Vector3) -> float:
	LapSpy_active_area.lap("active_area:170")
	var at := Vector2(point.x, point.z)
	LapSpy_active_area.lap("active_area:171")
	var least: float = INF
	LapSpy_active_area.lap("active_area:172")
	for k: int in range(zone.size()):
		LapSpy_active_area.lap("active_area:173")
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, zone[k], zone[(k + 1) % zone.size()])))
	LapSpy_active_area.lap("active_area:174")
	return least if not zone.is_empty() else 0.0

func in_zone(point: Vector3) -> bool:
	LapSpy_active_area.lap("active_area:177")
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), zone)

func ways_to(doors: Array[Vector3]) -> void:
	LapSpy_active_area.lap("active_area:180")
	for door: Vector3 in doors:
		LapSpy_active_area.lap("active_area:181")
		ways.append(PackedVector3Array([stand, Vector3(door.x, 0.0, door.z)]))

func on_area(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:184")
	if not zone.is_empty():
		LapSpy_active_area.lap("active_area:185")
		return in_zone(point) or zone_edge(point) < radius
	LapSpy_active_area.lap("active_area:186")
	if indoor:
		LapSpy_active_area.lap("active_area:187")
		return area_rect.grow(radius).has_point(Vector2(point.x, point.z))
	LapSpy_active_area.lap("active_area:188")
	return Vector2(point.x - stand.x, point.z - stand.z).length() < reach + radius

func on_way(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:191")
	return way_distance(point) < WAY_HALF * play_scale + radius

func way_distance(point: Vector3) -> float:
	LapSpy_active_area.lap("active_area:194")
	var least: float = INF
	LapSpy_active_area.lap("active_area:195")
	var at := Vector2(point.x, point.z)
	LapSpy_active_area.lap("active_area:196")
	for way: PackedVector3Array in ways:
		LapSpy_active_area.lap("active_area:197")
		var a := Vector2(way[0].x, way[0].z)
		LapSpy_active_area.lap("active_area:198")
		var b := Vector2(way[1].x, way[1].z)
		LapSpy_active_area.lap("active_area:199")
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
	LapSpy_active_area.lap("active_area:200")
	return least

func keeps_clear(point: Vector3, radius: float) -> bool:
	LapSpy_active_area.lap("active_area:203")
	return not on_area(point, radius) and not on_way(point, radius)

func allows(point: Vector3, radius: float, height: float, trunk: float = -1.0) -> bool:
	LapSpy_active_area.lap("active_area:206")
	var tree: bool = trunk >= 0.0
	LapSpy_active_area.lap("active_area:207")
	var footprint := trunk if tree else radius
	LapSpy_active_area.lap("active_area:208")
	if not clears_swing(point, footprint) or at_door(point, footprint):
		LapSpy_active_area.lap("active_area:209")
		return false
	LapSpy_active_area.lap("active_area:210")
	if not on_way(point, trunk if tree else radius) and not on_area(point, radius * 0.5 if tree else radius):
		LapSpy_active_area.lap("active_area:211")
		return true
	LapSpy_active_area.lap("active_area:212")
	return not tree and height <= LOW and low_kept(point)

func grows(point: Vector3) -> bool:
	LapSpy_active_area.lap("active_area:215")
	return clears_swing(point, 0.0) and not at_door(point)

func at_door(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:218")
	if not indoor:
		LapSpy_active_area.lap("active_area:219")
		return false
	LapSpy_active_area.lap("active_area:220")
	var at := Vector2(point.x, point.z)
	LapSpy_active_area.lap("active_area:221")
	for way: PackedVector3Array in ways:
		LapSpy_active_area.lap("active_area:222")
		if at.distance_to(Vector2(way[1].x, way[1].z)) < WAY_HALF * play_scale + radius:
			LapSpy_active_area.lap("active_area:223")
			return true
	LapSpy_active_area.lap("active_area:224")
	return false

static func low_kept(point: Vector3) -> bool:
	LapSpy_active_area.lap("active_area:227")
	var key: int = hash(Vector2i(roundi(point.x * 40.0), roundi(point.z * 40.0)))
	LapSpy_active_area.lap("active_area:228")
	return float(posmod(key, 1000)) / 1000.0 < LOW_KEEP

func holds(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:231")
	if not zone.is_empty():
		LapSpy_active_area.lap("active_area:232")
		return in_zone(point) and zone_edge(point) >= radius - 0.001
	LapSpy_active_area.lap("active_area:233")
	if indoor:
		LapSpy_active_area.lap("active_area:234")
		return area_rect.grow(-radius).has_point(Vector2(point.x, point.z))
	LapSpy_active_area.lap("active_area:235")
	return Vector2(point.x - stand.x, point.z - stand.z).length() <= reach - radius + 0.001

func on_way_wholly(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:238")
	return zone.is_empty() and way_distance(point) <= WAY_HALF - radius + 0.001

func takes(point: Vector3, radius: float = 0.0) -> bool:
	LapSpy_active_area.lap("active_area:241")
	return holds(point, radius) or on_way_wholly(point, radius)

func clamp_in(point: Vector3, margin: float = 0.0) -> Vector3:
	LapSpy_active_area.lap("active_area:244")
	if not zone.is_empty():
		LapSpy_active_area.lap("active_area:245")
		if holds(point, margin):
			LapSpy_active_area.lap("active_area:246")
			return point
		LapSpy_active_area.lap("active_area:247")
		var at := Vector2(point.x, point.z)
		LapSpy_active_area.lap("active_area:248")
		var best := Vector2(stand.x, stand.z)
		LapSpy_active_area.lap("active_area:249")
		for k: int in range(zone.size()):
			LapSpy_active_area.lap("active_area:250")
			var on: Vector2 = Geometry2D.get_closest_point_to_segment(at, zone[k], zone[(k + 1) % zone.size()])
			LapSpy_active_area.lap("active_area:251")
			best = on if k == 0 or on.distance_to(at) < best.distance_to(at) else best
		LapSpy_active_area.lap("active_area:252")
		var inward := Vector2(stand.x, stand.z) - best
		LapSpy_active_area.lap("active_area:253")
		best += inward.normalized() * minf(margin, inward.length()) if inward.length() > 0.0001 else Vector2.ZERO
		LapSpy_active_area.lap("active_area:254")
		return Vector3(best.x, point.y, best.y)
	LapSpy_active_area.lap("active_area:255")
	if indoor:
		LapSpy_active_area.lap("active_area:256")
		var inner: Rect2 = area_rect.grow(-minf(margin, minf(area_rect.size.x, area_rect.size.y) * 0.5))
		LapSpy_active_area.lap("active_area:257")
		return Vector3(clampf(point.x, inner.position.x, inner.end.x), point.y, clampf(point.z, inner.position.y, inner.end.y))
	LapSpy_active_area.lap("active_area:258")
	var off := Vector2(point.x - stand.x, point.z - stand.z)
	LapSpy_active_area.lap("active_area:259")
	var most: float = maxf(reach - margin, 0.0)
	LapSpy_active_area.lap("active_area:260")
	if off.length() <= most:
		LapSpy_active_area.lap("active_area:261")
		return point
	LapSpy_active_area.lap("active_area:262")
	off = off.normalized() * most
	LapSpy_active_area.lap("active_area:263")
	return Vector3(stand.x + off.x, point.y, stand.z + off.y)

func bounds() -> Rect2:
	LapSpy_active_area.lap("active_area:266")
	if not zone.is_empty():
		LapSpy_active_area.lap("active_area:267")
		var box := Rect2(zone[0], Vector2.ZERO)
		LapSpy_active_area.lap("active_area:268")
		for point: Vector2 in zone:
			LapSpy_active_area.lap("active_area:269")
			box = box.expand(point)
		LapSpy_active_area.lap("active_area:270")
		return box
	LapSpy_active_area.lap("active_area:271")
	if indoor:
		LapSpy_active_area.lap("active_area:272")
		return area_rect
	LapSpy_active_area.lap("active_area:273")
	return Rect2(stand.x - reach, stand.z - reach, reach * 2.0, reach * 2.0)
