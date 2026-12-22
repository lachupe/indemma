class_name DialLevels
extends RefCounted

const FAR: StringName = &"dial_far"
const STAND: StringName = &"dial_stand"
const ROOM: StringName = &"dial_room_levels"
const HOLD: float = 0.1

static func far_of(custom: PackedColorArray) -> float:
	var far: float = 0.0
	for data: Color in custom:
		if data.g < 0.5 or data.b >= 1.0 or DistanceDial.upright(data):
			return 1.0
		far = maxf(far, data.b)
	return 1.0 if custom.is_empty() else far

static func keep(batch: MultiMeshInstance3D, far: float, stand: float = 1.0) -> bool:
	if far >= 1.0:
		return false
	batch.set_meta(FAR, far)
	if stand > 1.0:
		batch.set_meta(STAND, stand)
	return true

static func plan_of(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

static func nearest(plan: Rect2, focus: Vector3) -> float:
	return Vector2(maxf(maxf(plan.position.x - focus.x, focus.x - plan.end.x), 0.0),
		maxf(maxf(plan.position.y - focus.z, focus.z - plan.end.y), 0.0)).length()

static func farthest(plan: Rect2, focus: Vector3) -> float:
	return Vector2(maxf(absf(focus.x - plan.position.x), absf(focus.x - plan.end.x)),
		maxf(absf(focus.z - plan.position.y), absf(focus.z - plan.end.y))).length()

static func band_of(zoom: float) -> int:
	return ceili(zoom * DialFollow.BANDS - 0.0001)

static func least_zoom(zoom: float) -> float:
	return maxf(float(band_of(zoom) - 1), 0.0) / DialFollow.BANDS

static func least_t(dial: Dictionary, away: float, zoom: float) -> float:
	return maxf(DistanceDial.t_of(dial, maxf(away - DialFollow.SLACK, 0.0)), zoom)

static func largest(far: float, t: float, stand: float = 1.0) -> float:
	return minf(lerpf(1.0, far, t) * stand, 1.0)

static func held(now: float, wanted: float) -> float:
	return wanted if wanted > now or wanted < now * (1.0 - HOLD) else now

static func forget(room: Node3D) -> void:
	room.remove_meta(ROOM)

static func size_room(dial: Dictionary, room: Node3D, batches: Array, focus: Vector3, zoom: float, on: bool) -> void:
	var known: Array = room.get_meta(ROOM, [])
	if known.is_empty():
		known = [room_box(batches), -1.0]
		room.set_meta(ROOM, known)
	var t: float = least_t(dial, nearest(plan_of(room.global_transform * (known[0] as AABB)), focus), zoom) if on else 0.0
	if t == float(known[1]):
		return
	known[1] = t
	for batch: MultiMeshInstance3D in batches:
		if not batch.has_meta(FAR):
			continue
		var now: float = batch.get_meta(DrawReach.META_DIAL_SHARE, 1.0)
		var next: float = held(now, largest(float(batch.get_meta(FAR)), t))
		if next != now:
			DrawReach.set_share(batch, DrawReach.META_DIAL_SHARE, next)

static func room_box(batches: Array) -> AABB:
	var whole := AABB()
	var first: bool = true
	for batch: MultiMeshInstance3D in batches:
		if batch.has_meta(FAR):
			var box: AABB = batch.transform * (batch.get_meta(DialRanks.FEET, AABB()) as AABB)
			whole = box if first else whole.merge(box)
			first = false
	return whole
