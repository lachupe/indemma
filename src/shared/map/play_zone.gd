class_name PlayZone
extends RefCounted

const FILE: String = BakeFolder.PLAY_ZONES
const SMALLEST: float = 0.3
const CHANGE_SECONDS: float = 0.5

static func rooms(catalogue: MapCatalogue) -> Dictionary:
	var parsed: Variant = WorldPack.cached(BakeFolder.in_map(catalogue, FILE))
	return TypedRead.dict(TypedRead.dict_of(parsed), "rooms")

static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	var found: Variant = rooms(catalogue).get(id)
	return found if found is Dictionary else {}

static func has(catalogue: MapCatalogue, id: String) -> bool:
	return not of(catalogue, id).is_empty()

static func scale_of(catalogue: MapCatalogue, id: String) -> float:
	return scale_in(of(catalogue, id))

static func scale_in(record: Dictionary) -> float:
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
static func dressing_of(catalogue: MapCatalogue, id: String) -> String:
	return dressing_in(of(catalogue, id))

static func dressing_in(record: Dictionary) -> String:
	return str(record.get("dressing", SCALED))
