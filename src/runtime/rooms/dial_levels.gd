class_name DialLevels
extends RefCounted

const FAR: StringName = &"dial_far"
const ROOM: StringName = &"dial_room_levels"
const SIZED: StringName = &"dial_sized"
const SLACK: float = 6.0
const BANDS: float = 20.0
const STEP: float = 0.1
const NOW: int = 0
const LOW: int = 1
const BOX: int = 2
const ACTIVE: int = 3
const PLANT_SCALE: StringName = &"dial_plant_scale"

static func far_of(custom: PackedColorArray) -> float:
	var far: float = 0.0
	for data: Color in custom:
		if data.g < 0.5 or data.b >= 1.0 or DistanceDial.upright(data):
			return 1.0
		far = maxf(far, data.b)
	return 1.0 if custom.is_empty() else far

static func keep(batch: MultiMeshInstance3D, far: float) -> bool:
	if far >= 1.0:
		return false
	batch.set_meta(FAR, far)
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
	return ceili(zoom * BANDS - 0.0001)

static func least_zoom(zoom: float) -> float:
	return maxf(float(band_of(zoom) - 1), 0.0) / BANDS

static func least_t(dial: Dictionary, away: float, zoom: float) -> float:
	return maxf(DistanceDial.t_of(dial, maxf(away - SLACK, 0.0)), zoom)

static func largest(far: float, t: float) -> float:
	return minf(lerpf(1.0, far, t), 1.0)

static func border(dial: Dictionary) -> float:
	var ends: Vector2 = DistanceDial.reach(dial)
	return maxf(1.0 / BANDS, SLACK / maxf(ends.y - ends.x, 0.001)) + 0.0001

static func fresh() -> Array:
	return [-1.0, -INF]

static func moves(dial: Dictionary, held: Array, t: float) -> bool:
	if t < float(held[NOW]):
		held[NOW] = floorf(t / STEP) * STEP
	elif t > float(held[LOW]) + border(dial):
		held[NOW] = t
	else:
		held[LOW] = minf(float(held[LOW]), t)
		return false
	held[LOW] = t
	return true

static func enlist(room: Node3D, batch: MultiMeshInstance3D) -> void:
	var sized: Array = room.get_meta(SIZED, [])
	sized.append(weakref(batch))
	room.set_meta(SIZED, sized)
	forget(room)

static func forget(room: Node3D) -> void:
	room.remove_meta(ROOM)

static func size_room(dial: Dictionary, room: Node3D, focus: Vector3, zoom: float, on: bool) -> void:
	if not room.has_meta(SIZED):
		return
	var held: Array = room.get_meta(ROOM, [])
	var first: bool = held.is_empty()
	if first:
		held = fresh() + [room_box(live(room)), false]
		room.set_meta(ROOM, held)
	var t: float = least_t(dial, nearest(plan_of(room.global_transform * (held[BOX] as AABB)), focus), zoom) if on else 0.0
	var toggled: bool = first or on != bool(held[ACTIVE])
	if not moves(dial, held, t) and not toggled:
		return
	held[ACTIVE] = on
	for batch: MultiMeshInstance3D in live(room):
		if toggled and batch.has_meta(PLANT_SCALE):
			DrawReach.levels(batch, float(batch.get_meta(PLANT_SCALE)) if on else 1.0)
		DrawReach.set_share(batch, DrawReach.META_DIAL_SHARE, largest(float(batch.get_meta(FAR)), float(held[NOW])))

static func live(room: Node3D) -> Array[MultiMeshInstance3D]:
	var batches: Array[MultiMeshInstance3D] = []
	var kept: Array = []
	for held: Variant in room.get_meta(SIZED, []):
		var batch := (held as WeakRef).get_ref() as MultiMeshInstance3D
		if batch != null:
			batches.append(batch)
			kept.append(held)
	room.set_meta(SIZED, kept)
	return batches

static func room_box(batches: Array[MultiMeshInstance3D]) -> AABB:
	var whole := AABB()
	for i: int in range(batches.size()):
		var box: AABB = batches[i].transform * (batches[i].get_meta(DialRanks.FEET, AABB()) as AABB)
		whole = box if i == 0 else whole.merge(box)
	return whole
