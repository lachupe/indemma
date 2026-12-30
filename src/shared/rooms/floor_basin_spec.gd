class_name FloorBasinSpec
extends RefCounted

const FLOOR_BOUNDS := Rect2(-8.0, -8.0, 16.0, 16.0)
const ALLOWED_KEYS: Array[String] = ["at", "radius", "rim", "shelf", "water", "depth", "evidence"]
const WATER_CLEAR: float = 0.05
const MIN_DEPTH_BELOW_WATER: float = 0.10

static func finite_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func valid_record(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var rec: Dictionary = value
	if rec.size() != ALLOWED_KEYS.size():
		return false
	for key: String in ALLOWED_KEYS:
		if not rec.has(key):
			return false
	var at: Variant = rec["at"]
	var radius: Variant = rec["radius"]
	if not at is Array or (at as Array).size() != 2 or not finite_number(at[0]) or not finite_number(at[1]):
		return false
	if absf(float(at[0])) > 8.0 or absf(float(at[1])) > 8.0:
		return false
	if not radius is Array or (radius as Array).size() != 2 or not finite_number(radius[0]) or not finite_number(radius[1]):
		return false
	var rx: float = float(radius[0])
	var rz: float = float(radius[1])
	if rx <= 0.0 or rz <= 0.0 or rx > 16.0 or rz > 16.0:
		return false
	if not finite_number(rec["rim"]) or float(rec["rim"]) <= 0.0 or float(rec["rim"]) > 4.0:
		return false
	if not finite_number(rec["shelf"]) or float(rec["shelf"]) < 0.0 or float(rec["shelf"]) >= minf(rx, rz):
		return false
	if not finite_number(rec["water"]) or float(rec["water"]) > -WATER_CLEAR or float(rec["water"]) < -4.0:
		return false
	if not finite_number(rec["depth"]) or float(rec["depth"]) > float(rec["water"]) - MIN_DEPTH_BELOW_WATER or float(rec["depth"]) < -8.0:
		return false
	return rec["evidence"] is String and not str(rec["evidence"]).strip_edges().is_empty()

static func of(patch: Dictionary, dims: Vector2) -> Dictionary:
	if not patch.has("floor_basin") or not valid_record(patch["floor_basin"]) or dims.x <= 0.0 or dims.y <= 0.0:
		return {}
	var rec: Dictionary = patch["floor_basin"]
	var at: Array = rec["at"]
	var radius: Array = rec["radius"]
	var local_center := Vector2(float(at[0]), -float(at[1]))
	var world_center := Vector2(local_center.x * dims.x, local_center.y * dims.y)
	var water_radius := Vector2(float(radius[0]), float(radius[1]))
	var rim: float = float(rec["rim"])
	var outer_radius := water_radius + Vector2(rim, rim)
	var local_outer := Vector2(outer_radius.x / dims.x, outer_radius.y / dims.y)
	var cut_rect := Rect2(local_center - local_outer, local_outer * 2.0)
	if not FLOOR_BOUNDS.encloses(cut_rect):
		return {}
	return {
		"local_center": local_center,
		"world_center": world_center,
		"water_radius": water_radius,
		"outer_radius": outer_radius,
		"rim": rim,
		"shelf": float(rec["shelf"]),
		"water": float(rec["water"]),
		"depth": float(rec["depth"]),
		"cut_rect": cut_rect,
	}
