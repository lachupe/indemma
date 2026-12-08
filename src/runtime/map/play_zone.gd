class_name PlayZone
extends RefCounted

const FILE: String = "play_zones.json"
const SMALLEST: float = 0.3
const CHANGE_SECONDS: float = 0.5

static func rooms() -> Dictionary:
	var parsed: Variant = WorldPack.cached(BakeFolder.named(FILE))
	return TypedRead.dict(TypedRead.dict_of(parsed), "rooms")

static func of(id: String) -> Dictionary:
	var found: Variant = rooms().get(id)
	return found if found is Dictionary else {}

static func has(id: String) -> bool:
	return not of(id).is_empty()

static func scale_of(id: String) -> float:
	var record: Dictionary = of(id)
	return clampf(TypedRead.num(record, "scale", 1.0), SMALLEST, 1.0) if not record.is_empty() else 1.0

static func outline_of(record: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Variant in TypedRead.arr(record, "zone"):
		var pair: Array = TypedRead.arr_of(point)
		points.append(Vector2(TypedRead.num_of(pair[0]), TypedRead.num_of(pair[1])))
	return points

static func stand_of(record: Dictionary) -> Vector3:
	var at: Array = record.get("stand", [0.0, 0.0])
	return Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))

const SCALED: String = "scaled"
const BARE: String = "none"
static func dressing_of(id: String) -> String:
	return str(of(id).get("dressing", SCALED))
