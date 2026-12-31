class_name PlayZone
extends RefCounted
const LapSpy_play_zone = preload("res://tools/lap_spy.gd")

const FILE: String = BakeFolder.PLAY_ZONES
const SMALLEST: float = 0.3
const CHANGE_SECONDS: float = 0.5

static func rooms(catalogue: MapCatalogue) -> Dictionary:
	LapSpy_play_zone.lap("play_zone:9")
	var parsed: Variant = WorldPack.cached(MapBake.in_map(catalogue, FILE))
	LapSpy_play_zone.lap("play_zone:10")
	return TypedRead.dict(TypedRead.dict_of(parsed), "rooms")

static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_play_zone.lap("play_zone:13")
	var found: Variant = rooms(catalogue).get(id)
	LapSpy_play_zone.lap("play_zone:14")
	return found if found is Dictionary else {}

static func has(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_play_zone.lap("play_zone:17")
	return not of(catalogue, id).is_empty()

static func scale_of(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_play_zone.lap("play_zone:20")
	return scale_in(of(catalogue, id))

static func scale_in(record: Dictionary) -> float:
	LapSpy_play_zone.lap("play_zone:23")
	return clampf(TypedRead.num(record, "scale", 1.0), SMALLEST, 1.0) if not record.is_empty() else 1.0

static func outline_of(record: Dictionary) -> PackedVector2Array:
	LapSpy_play_zone.lap("play_zone:26")
	var points := PackedVector2Array()
	LapSpy_play_zone.lap("play_zone:27")
	for point: Variant in TypedRead.arr(record, "zone"):
		LapSpy_play_zone.lap("play_zone:28")
		var pair: Array = TypedRead.arr_of(point)
		LapSpy_play_zone.lap("play_zone:29")
		points.append(Vector2(TypedRead.num_of(pair[0]), TypedRead.num_of(pair[1])))
	LapSpy_play_zone.lap("play_zone:30")
	return points

static func stand_of(record: Dictionary) -> Vector3:
	LapSpy_play_zone.lap("play_zone:33")
	var at: Array = record.get("stand", [0.0, 0.0])
	LapSpy_play_zone.lap("play_zone:34")
	return Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1]))

const SCALED: String = "scaled"
const BARE: String = "none"
static func dressing_of(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_play_zone.lap("play_zone:39")
	return dressing_in(of(catalogue, id))

static func dressing_in(record: Dictionary) -> String:
	LapSpy_play_zone.lap("play_zone:42")
	return str(record.get("dressing", SCALED))
