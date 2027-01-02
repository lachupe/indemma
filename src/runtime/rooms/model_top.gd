class_name ModelTop
extends RefCounted

const PATH := "res://data/places/model_tops.json"
const EDGE: float = 0.4
const ON_CLIMB: float = 1.0

var room: String = ""
var foot: String = ""
var seat: String = ""
var gem: String = ""
var corner := Vector2.ZERO
var step: float = 1.0
var heights: Array = []
var stand := Vector2.ZERO
var climb := PackedVector3Array()
var place := Transform3D.IDENTITY

static func rows() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "tops")

static func atop(catalogue: MapCatalogue, id: String, frame: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> ModelTop:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return null
	var key: String = OverlayKeys.stable_key(catalogue, id)
	return stood(catalogue, key, frame, origin) if not TypedRead.arr(TypedRead.dict(rows(), key), "heights").is_empty() else null

static func climbs(catalogue: MapCatalogue, id: String, frame: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> Array[ModelTop]:
	var found: Array[ModelTop] = []
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return found
	var own: String = OverlayKeys.stable_key(catalogue, id)
	for key: String in rows():
		if key == own or TypedRead.text(TypedRead.dict(rows(), key), "foot") == own:
			var made := stood(catalogue, key, frame, origin)
			if made != null:
				found.append(made)
	return found

static func stood(catalogue: MapCatalogue, key: String, frame: StringName, origin: Vector3i) -> ModelTop:
	var made := read(TypedRead.dict(rows(), key))
	made.room = str(OverlayKeys.room_binding(key, catalogue)[0])
	made.foot = str(OverlayKeys.room_binding(made.foot, catalogue)[0])
	made.seat = str(OverlayKeys.room_binding(made.seat, catalogue)[0])
	var layout: MapLayout = catalogue.layout
	if not catalogue.room_table.has(made.room) or not catalogue.room_table.has(made.foot) or not catalogue.room_table.has(made.seat) or layout.ground == null or layout.ground.land.surface == null:
		return null
	for row: Dictionary in layout.ground.land.surface.floor_gems_of(made.seat):
		if TypedRead.text(row, "id") == made.gem:
			var middle: Vector3 = RectIndex.room_transform(layout, made.seat, frame, origin).origin - RectIndex.size_offset(layout, made.seat)
			made.place = Transform3D(Basis.IDENTITY, middle) * GemLeaves.floor_spot(row)
			return made
	return null

static func read(row: Dictionary) -> ModelTop:
	var made := ModelTop.new()
	made.foot = TypedRead.text(row, "foot")
	made.seat = TypedRead.text(row, "seat", made.foot)
	made.gem = TypedRead.text(row, "gem")
	var at: Array = TypedRead.arr(row, "corner")
	made.corner = Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])) if at.size() == 2 else Vector2.ZERO
	made.step = TypedRead.num(row, "step", 1.0)
	made.heights = TypedRead.arr(row, "heights")
	var stood_at: Array = TypedRead.arr(row, "stand")
	made.stand = Vector2(TypedRead.num_of(stood_at[0]), TypedRead.num_of(stood_at[1])) if stood_at.size() == 2 else made.corner + made.size() * 0.5
	for point: Array in TypedRead.arr(row, "climb"):
		made.climb.append(Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2])))
	return made

func other(id: String) -> String:
	return foot if id == room else room

func size() -> Vector2:
	if heights.is_empty():
		return Vector2.ZERO
	return Vector2(TypedRead.arr_of(heights[0]).size() - 1, heights.size() - 1) * step

func height(world: Vector3) -> float:
	var local: Vector3 = place.affine_inverse() * world
	var most := size() / step
	var at := ((Vector2(local.x, local.z) - corner) / step).clamp(Vector2.ZERO, most)
	var low := at.floor().min(most - Vector2.ONE)
	var share := at - low
	var near := lerpf(cell(low.x, low.y), cell(low.x + 1.0, low.y), share.x)
	var far := lerpf(cell(low.x, low.y + 1.0), cell(low.x + 1.0, low.y + 1.0), share.x)
	return (place * Vector3(local.x, lerpf(near, far, share.y), local.z)).y

func cell(column: float, line: float) -> float:
	return TypedRead.num_of(TypedRead.arr_of(heights[int(line)])[int(column)])

func holds(world: Vector3) -> bool:
	var local: Vector3 = place.affine_inverse() * world
	return Rect2(corner, size()).grow(-EDGE).has_point(Vector2(local.x, local.z))

func carries(world: Vector3) -> bool:
	return holds(world) and absf(height(world) - world.y) <= Grid.LEVEL_HEIGHT * 0.5

func on_top(world: Vector3) -> Vector3:
	return Vector3(world.x, height(world), world.z)

func spot() -> Vector3:
	return on_top(place * Vector3(stand.x, 0.0, stand.y))

func rect() -> Rect2:
	var across := size()
	var box: AABB = place * AABB(Vector3(corner.x, 0.0, corner.y), Vector3(across.x, 0.0, across.y))
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

func mouth(catalogue: MapCatalogue, id: String, direction: String) -> Vector3:
	if direction != "up" and direction != "down":
		return Vector3.INF
	if other(id) not in catalogue.room_table.leads(id, direction):
		return Vector3.INF
	return place * climb[-1 if id == room else 0]

static func way_in_room(catalogue: MapCatalogue, id: String, direction: String) -> Vector3:
	var frame: StringName = catalogue.layout.frame_of(id) if catalogue != null and catalogue.layout != null else MapLayout.WORLD
	var at := mouth_of(climbs(catalogue, id, frame), catalogue, id, direction)
	return RectIndex.room_transform(catalogue.layout, id, frame).affine_inverse() * at if at.is_finite() else Vector3.INF

static func mouth_of(tops: Array[ModelTop], catalogue: MapCatalogue, id: String, direction: String) -> Vector3:
	for top: ModelTop in tops:
		var at := top.mouth(catalogue, id, direction)
		if at.is_finite():
			return at
	return Vector3.INF

static func joining(tops: Array[ModelTop], from: String, to: String) -> ModelTop:
	for top: ModelTop in tops:
		if (top.foot == from and top.room == to) or (top.foot == to and top.room == from):
			return top
	return null

static func on_climb(points: PackedVector3Array, at: Vector3) -> int:
	var nearest: int = -1
	var away: float = ON_CLIMB
	for k: int in points.size():
		if points[k].distance_to(at) < away:
			nearest = k
			away = points[k].distance_to(at)
	return nearest

static func rest_of(points: PackedVector3Array, at: Vector3) -> PackedVector3Array:
	var next: int = maxi(on_climb(points, at), 0)
	if next < points.size() - 1 and (points[next + 1] - points[next]).dot(at - points[next]) > 0.0:
		next += 1
	return points.slice(next)

func route(from: String, to: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	if [from, to] != [foot, room] and [from, to] != [room, foot]:
		return points
	for point: Vector3 in climb:
		points.append(place * point)
	if from == room:
		points.reverse()
	return points
