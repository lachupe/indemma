class_name DialLevels
extends RefCounted

const FAR: StringName = &"dial_far"
const SLACK: float = 6.0
const BANDS: float = 20.0
const STEP: float = 0.1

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
