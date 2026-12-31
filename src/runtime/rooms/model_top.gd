class_name ModelTop
extends RefCounted
const LapSpy_model_top = preload("res://tools/lap_spy.gd")

const PATH := "res://data/places/model_tops.json"
const EDGE: float = 0.4
const ON_CLIMB: float = 1.0

var room: String = ""
var foot: String = ""
var gem: String = ""
var corner := Vector2.ZERO
var step: float = 1.0
var heights: Array = []
var stand := Vector2.ZERO
var climb := PackedVector3Array()
var place := Transform3D.IDENTITY

static func rows() -> Dictionary:
	LapSpy_model_top.lap("model_top:19")
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "tops")

static func atop(catalogue: MapCatalogue, id: String, frame: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> ModelTop:
	LapSpy_model_top.lap("model_top:22")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy_model_top.lap("model_top:23")
		return null
	LapSpy_model_top.lap("model_top:24")
	var key: String = OverlayKeys.stable_key(catalogue, id)
	LapSpy_model_top.lap("model_top:25")
	return stood(catalogue, key, frame, origin) if rows().has(key) else null

static func climbed(catalogue: MapCatalogue, id: String, frame: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> ModelTop:
	LapSpy_model_top.lap("model_top:28")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy_model_top.lap("model_top:29")
		return null
	LapSpy_model_top.lap("model_top:30")
	var own: String = OverlayKeys.stable_key(catalogue, id)
	LapSpy_model_top.lap("model_top:31")
	for key: String in rows():
		LapSpy_model_top.lap("model_top:32")
		if key == own or TypedRead.text(TypedRead.dict(rows(), key), "foot") == own:
			LapSpy_model_top.lap("model_top:33")
			return stood(catalogue, key, frame, origin)
	LapSpy_model_top.lap("model_top:34")
	return null

static func stood(catalogue: MapCatalogue, key: String, frame: StringName, origin: Vector3i) -> ModelTop:
	LapSpy_model_top.lap("model_top:37")
	var made := read(TypedRead.dict(rows(), key))
	LapSpy_model_top.lap("model_top:38")
	made.room = str(OverlayKeys.room_binding(key, catalogue)[0])
	LapSpy_model_top.lap("model_top:39")
	made.foot = str(OverlayKeys.room_binding(made.foot, catalogue)[0])
	LapSpy_model_top.lap("model_top:40")
	var layout: MapLayout = catalogue.layout
	LapSpy_model_top.lap("model_top:41")
	if not catalogue.room_table.has(made.room) or not catalogue.room_table.has(made.foot) or layout.ground == null or layout.ground.land.surface == null:
		LapSpy_model_top.lap("model_top:42")
		return null
	LapSpy_model_top.lap("model_top:43")
	for row: Dictionary in layout.ground.land.surface.floor_gems_of(made.foot):
		LapSpy_model_top.lap("model_top:44")
		if TypedRead.text(row, "id") == made.gem:
			LapSpy_model_top.lap("model_top:45")
			var middle: Vector3 = RectIndex.room_transform(layout, made.foot, frame, origin).origin - RectIndex.size_offset(layout, made.foot)
			LapSpy_model_top.lap("model_top:46")
			made.place = Transform3D(Basis.IDENTITY, middle) * GemLeaves.floor_spot(row)
			LapSpy_model_top.lap("model_top:47")
			return made
	LapSpy_model_top.lap("model_top:48")
	return null

static func read(row: Dictionary) -> ModelTop:
	LapSpy_model_top.lap("model_top:51")
	var made := ModelTop.new()
	LapSpy_model_top.lap("model_top:52")
	made.foot = TypedRead.text(row, "foot")
	LapSpy_model_top.lap("model_top:53")
	made.gem = TypedRead.text(row, "gem")
	LapSpy_model_top.lap("model_top:54")
	var at: Array = TypedRead.arr(row, "corner")
	LapSpy_model_top.lap("model_top:55")
	made.corner = Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]))
	LapSpy_model_top.lap("model_top:56")
	made.step = TypedRead.num(row, "step", 1.0)
	LapSpy_model_top.lap("model_top:57")
	made.heights = TypedRead.arr(row, "heights")
	LapSpy_model_top.lap("model_top:58")
	var stood_at: Array = TypedRead.arr(row, "stand")
	LapSpy_model_top.lap("model_top:59")
	made.stand = Vector2(TypedRead.num_of(stood_at[0]), TypedRead.num_of(stood_at[1])) if stood_at.size() == 2 else made.corner + made.size() * 0.5
	LapSpy_model_top.lap("model_top:60")
	for point: Array in TypedRead.arr(row, "climb"):
		LapSpy_model_top.lap("model_top:61")
		made.climb.append(Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2])))
	LapSpy_model_top.lap("model_top:62")
	return made

func size() -> Vector2:
	LapSpy_model_top.lap("model_top:65")
	return Vector2(TypedRead.arr_of(heights[0]).size() - 1, heights.size() - 1) * step

func height(world: Vector3) -> float:
	LapSpy_model_top.lap("model_top:68")
	var local: Vector3 = place.affine_inverse() * world
	LapSpy_model_top.lap("model_top:69")
	var most := size() / step
	LapSpy_model_top.lap("model_top:70")
	var at := ((Vector2(local.x, local.z) - corner) / step).clamp(Vector2.ZERO, most)
	LapSpy_model_top.lap("model_top:71")
	var low := at.floor().min(most - Vector2.ONE)
	LapSpy_model_top.lap("model_top:72")
	var share := at - low
	LapSpy_model_top.lap("model_top:73")
	var near := lerpf(cell(low.x, low.y), cell(low.x + 1.0, low.y), share.x)
	LapSpy_model_top.lap("model_top:74")
	var far := lerpf(cell(low.x, low.y + 1.0), cell(low.x + 1.0, low.y + 1.0), share.x)
	LapSpy_model_top.lap("model_top:75")
	return (place * Vector3(local.x, lerpf(near, far, share.y), local.z)).y

func cell(column: float, line: float) -> float:
	LapSpy_model_top.lap("model_top:78")
	return TypedRead.num_of(TypedRead.arr_of(heights[int(line)])[int(column)])

func holds(world: Vector3) -> bool:
	LapSpy_model_top.lap("model_top:81")
	var local: Vector3 = place.affine_inverse() * world
	LapSpy_model_top.lap("model_top:82")
	return Rect2(corner, size()).grow(-EDGE).has_point(Vector2(local.x, local.z))

func carries(world: Vector3) -> bool:
	LapSpy_model_top.lap("model_top:85")
	return holds(world) and absf(height(world) - world.y) <= Grid.LEVEL_HEIGHT * 0.5

func on_top(world: Vector3) -> Vector3:
	LapSpy_model_top.lap("model_top:88")
	return Vector3(world.x, height(world), world.z)

func spot() -> Vector3:
	LapSpy_model_top.lap("model_top:91")
	return on_top(place * Vector3(stand.x, 0.0, stand.y))

func rect() -> Rect2:
	LapSpy_model_top.lap("model_top:94")
	var across := size()
	LapSpy_model_top.lap("model_top:95")
	var box: AABB = place * AABB(Vector3(corner.x, 0.0, corner.y), Vector3(across.x, 0.0, across.y))
	LapSpy_model_top.lap("model_top:96")
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

func mouth(catalogue: MapCatalogue, id: String, direction: String) -> Vector3:
	LapSpy_model_top.lap("model_top:99")
	if direction != "up" and direction != "down":
		LapSpy_model_top.lap("model_top:100")
		return Vector3.INF
	LapSpy_model_top.lap("model_top:101")
	if (foot if id == room else room) not in catalogue.room_table.leads(id, direction):
		LapSpy_model_top.lap("model_top:102")
		return Vector3.INF
	LapSpy_model_top.lap("model_top:103")
	return place * climb[-1 if id == room else 0]

static func way_in_room(catalogue: MapCatalogue, id: String, direction: String) -> Vector3:
	LapSpy_model_top.lap("model_top:106")
	var frame: StringName = catalogue.layout.frame_of(id) if catalogue != null and catalogue.layout != null else MapLayout.WORLD
	LapSpy_model_top.lap("model_top:107")
	var top := climbed(catalogue, id, frame)
	LapSpy_model_top.lap("model_top:108")
	var at := top.mouth(catalogue, id, direction) if top != null else Vector3.INF
	LapSpy_model_top.lap("model_top:109")
	return RectIndex.room_transform(catalogue.layout, id, frame).affine_inverse() * at if at.is_finite() else Vector3.INF

static func on_climb(points: PackedVector3Array, at: Vector3) -> int:
	LapSpy_model_top.lap("model_top:112")
	var nearest: int = -1
	LapSpy_model_top.lap("model_top:113")
	var away: float = ON_CLIMB
	LapSpy_model_top.lap("model_top:114")
	for k: int in points.size():
		LapSpy_model_top.lap("model_top:115")
		if points[k].distance_to(at) < away:
			LapSpy_model_top.lap("model_top:116")
			nearest = k
			LapSpy_model_top.lap("model_top:117")
			away = points[k].distance_to(at)
	LapSpy_model_top.lap("model_top:118")
	return nearest

func route(from: String, to: String) -> PackedVector3Array:
	LapSpy_model_top.lap("model_top:121")
	var points := PackedVector3Array()
	LapSpy_model_top.lap("model_top:122")
	if [from, to] != [foot, room] and [from, to] != [room, foot]:
		LapSpy_model_top.lap("model_top:123")
		return points
	LapSpy_model_top.lap("model_top:124")
	for point: Vector3 in climb:
		LapSpy_model_top.lap("model_top:125")
		points.append(place * point)
	LapSpy_model_top.lap("model_top:126")
	if from == room:
		LapSpy_model_top.lap("model_top:127")
		points.reverse()
	LapSpy_model_top.lap("model_top:128")
	return points
