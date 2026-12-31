class_name DialLevels
extends RefCounted
const LapSpy_dial_levels = preload("res://tools/lap_spy.gd")

const FAR: StringName = &"dial_far"
const ROOM: StringName = &"dial_room_levels"
const SIZED: StringName = &"dial_sized"
const SLACK: float = 6.0
const BANDS: float = 20.0
const STEP: float = 0.1
const NOW: int = 0
const LOW: int = 1
const BOX: int = 2

static func far_of(custom: PackedColorArray) -> float:
	LapSpy_dial_levels.lap("dial_levels:15")
	var far: float = 0.0
	LapSpy_dial_levels.lap("dial_levels:16")
	for data: Color in custom:
		LapSpy_dial_levels.lap("dial_levels:17")
		if data.g < 0.5 or data.b >= 1.0 or DistanceDial.upright(data):
			LapSpy_dial_levels.lap("dial_levels:18")
			return 1.0
		LapSpy_dial_levels.lap("dial_levels:19")
		far = maxf(far, data.b)
	LapSpy_dial_levels.lap("dial_levels:20")
	return 1.0 if custom.is_empty() else far

static func keep(batch: MultiMeshInstance3D, far: float) -> bool:
	LapSpy_dial_levels.lap("dial_levels:23")
	if far >= 1.0:
		LapSpy_dial_levels.lap("dial_levels:24")
		return false
	LapSpy_dial_levels.lap("dial_levels:25")
	batch.set_meta(FAR, far)
	LapSpy_dial_levels.lap("dial_levels:26")
	return true

static func plan_of(box: AABB) -> Rect2:
	LapSpy_dial_levels.lap("dial_levels:29")
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

static func nearest(plan: Rect2, focus: Vector3) -> float:
	LapSpy_dial_levels.lap("dial_levels:32")
	return Vector2(maxf(maxf(plan.position.x - focus.x, focus.x - plan.end.x), 0.0),
		maxf(maxf(plan.position.y - focus.z, focus.z - plan.end.y), 0.0)).length()

static func farthest(plan: Rect2, focus: Vector3) -> float:
	LapSpy_dial_levels.lap("dial_levels:36")
	return Vector2(maxf(absf(focus.x - plan.position.x), absf(focus.x - plan.end.x)),
		maxf(absf(focus.z - plan.position.y), absf(focus.z - plan.end.y))).length()

static func band_of(zoom: float) -> int:
	LapSpy_dial_levels.lap("dial_levels:40")
	return ceili(zoom * BANDS - 0.0001)

static func least_zoom(zoom: float) -> float:
	LapSpy_dial_levels.lap("dial_levels:43")
	return maxf(float(band_of(zoom) - 1), 0.0) / BANDS

static func least_t(dial: Dictionary, away: float, zoom: float) -> float:
	LapSpy_dial_levels.lap("dial_levels:46")
	return maxf(DistanceDial.t_of(dial, maxf(away - SLACK, 0.0)), zoom)

static func largest(far: float, t: float) -> float:
	LapSpy_dial_levels.lap("dial_levels:49")
	return minf(lerpf(1.0, far, t), 1.0)

static func border(dial: Dictionary) -> float:
	LapSpy_dial_levels.lap("dial_levels:52")
	var ends: Vector2 = DistanceDial.reach(dial)
	LapSpy_dial_levels.lap("dial_levels:53")
	return maxf(1.0 / BANDS, SLACK / maxf(ends.y - ends.x, 0.001)) + 0.0001

static func fresh() -> Array:
	LapSpy_dial_levels.lap("dial_levels:56")
	return [-1.0, -INF]

static func moves(dial: Dictionary, held: Array, t: float) -> bool:
	LapSpy_dial_levels.lap("dial_levels:59")
	if t < float(held[NOW]):
		LapSpy_dial_levels.lap("dial_levels:60")
		held[NOW] = floorf(t / STEP) * STEP
	elif t > float(held[LOW]) + border(dial):
		LapSpy_dial_levels.lap("dial_levels:62")
		held[NOW] = t
	else:
		LapSpy_dial_levels.lap("dial_levels:64")
		held[LOW] = minf(float(held[LOW]), t)
		LapSpy_dial_levels.lap("dial_levels:65")
		return false
	LapSpy_dial_levels.lap("dial_levels:66")
	held[LOW] = t
	LapSpy_dial_levels.lap("dial_levels:67")
	return true

static func enlist(room: Node3D, batch: MultiMeshInstance3D) -> void:
	LapSpy_dial_levels.lap("dial_levels:70")
	var sized: Array = room.get_meta(SIZED, [])
	LapSpy_dial_levels.lap("dial_levels:71")
	sized.append(weakref(batch))
	LapSpy_dial_levels.lap("dial_levels:72")
	room.set_meta(SIZED, sized)
	LapSpy_dial_levels.lap("dial_levels:73")
	forget(room)

static func forget(room: Node3D) -> void:
	LapSpy_dial_levels.lap("dial_levels:76")
	room.remove_meta(ROOM)

static func size_room(dial: Dictionary, room: Node3D, focus: Vector3, zoom: float, on: bool) -> void:
	LapSpy_dial_levels.lap("dial_levels:79")
	if not room.has_meta(SIZED):
		LapSpy_dial_levels.lap("dial_levels:80")
		return
	LapSpy_dial_levels.lap("dial_levels:81")
	var held: Array = room.get_meta(ROOM, [])
	LapSpy_dial_levels.lap("dial_levels:82")
	if held.is_empty():
		LapSpy_dial_levels.lap("dial_levels:83")
		held = fresh() + [room_box(live(room))]
		LapSpy_dial_levels.lap("dial_levels:84")
		room.set_meta(ROOM, held)
	LapSpy_dial_levels.lap("dial_levels:85")
	var t: float = least_t(dial, nearest(plan_of(room.global_transform * (held[BOX] as AABB)), focus), zoom) if on else 0.0
	LapSpy_dial_levels.lap("dial_levels:86")
	if not moves(dial, held, t):
		LapSpy_dial_levels.lap("dial_levels:87")
		return
	LapSpy_dial_levels.lap("dial_levels:88")
	for batch: MultiMeshInstance3D in live(room):
		LapSpy_dial_levels.lap("dial_levels:89")
		DrawReach.set_share(batch, DrawReach.META_DIAL_SHARE, largest(float(batch.get_meta(FAR)), float(held[NOW])))

static func live(room: Node3D) -> Array[MultiMeshInstance3D]:
	LapSpy_dial_levels.lap("dial_levels:92")
	var batches: Array[MultiMeshInstance3D] = []
	LapSpy_dial_levels.lap("dial_levels:93")
	var kept: Array = []
	LapSpy_dial_levels.lap("dial_levels:94")
	for held: Variant in room.get_meta(SIZED, []):
		LapSpy_dial_levels.lap("dial_levels:95")
		var batch := (held as WeakRef).get_ref() as MultiMeshInstance3D
		LapSpy_dial_levels.lap("dial_levels:96")
		if batch != null:
			LapSpy_dial_levels.lap("dial_levels:97")
			batches.append(batch)
			LapSpy_dial_levels.lap("dial_levels:98")
			kept.append(held)
	LapSpy_dial_levels.lap("dial_levels:99")
	room.set_meta(SIZED, kept)
	LapSpy_dial_levels.lap("dial_levels:100")
	return batches

static func room_box(batches: Array[MultiMeshInstance3D]) -> AABB:
	LapSpy_dial_levels.lap("dial_levels:103")
	var whole := AABB()
	LapSpy_dial_levels.lap("dial_levels:104")
	for i: int in range(batches.size()):
		LapSpy_dial_levels.lap("dial_levels:105")
		var box: AABB = batches[i].transform * (batches[i].get_meta(DialRanks.FEET, AABB()) as AABB)
		LapSpy_dial_levels.lap("dial_levels:106")
		whole = box if i == 0 else whole.merge(box)
	LapSpy_dial_levels.lap("dial_levels:107")
	return whole
