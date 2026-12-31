class_name FrontStairsRead
extends RefCounted
const LapSpy_front_stairs_read = preload("res://tools/lap_spy.gd")

const NAME: String = BakeFolder.FRONT_STAIRS

const SCHEMA: int = 1

const HELD: StringName = &"front_stairs"

static func held(catalogue: Object) -> Dictionary:
	LapSpy_front_stairs_read.lap("front_stairs_read:11")
	if catalogue == null:
		LapSpy_front_stairs_read.lap("front_stairs_read:12")
		return {}
	LapSpy_front_stairs_read.lap("front_stairs_read:13")
	if not catalogue.has_meta(HELD):
		LapSpy_front_stairs_read.lap("front_stairs_read:14")
		var parsed: Variant = WorldPack.cached(MapBake.in_map(catalogue, NAME))
		LapSpy_front_stairs_read.lap("front_stairs_read:15")
		var rooms: Dictionary = {}
		LapSpy_front_stairs_read.lap("front_stairs_read:16")
		if parsed is Dictionary and int((parsed as Dictionary).get("schema", 0)) == SCHEMA and (parsed as Dictionary).get("rooms") is Dictionary:
			LapSpy_front_stairs_read.lap("front_stairs_read:17")
			rooms = (parsed as Dictionary)["rooms"]
		LapSpy_front_stairs_read.lap("front_stairs_read:18")
		catalogue.set_meta(HELD, rooms)
	LapSpy_front_stairs_read.lap("front_stairs_read:19")
	return catalogue.get_meta(HELD) as Dictionary

static func records_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_front_stairs_read.lap("front_stairs_read:22")
	if catalogue == null or not catalogue.has_meta(WayRecords.LAID_MAP) or not catalogue.room_table.has(id):
		LapSpy_front_stairs_read.lap("front_stairs_read:23")
		return {}
	LapSpy_front_stairs_read.lap("front_stairs_read:24")
	var own: Dictionary = held(catalogue).get(id, {})
	LapSpy_front_stairs_read.lap("front_stairs_read:25")
	if own.is_empty() or str((own.values()[0] as Dictionary).get("room_name", "")) != catalogue.room_table.name_of(id):
		LapSpy_front_stairs_read.lap("front_stairs_read:26")
		return {}
	LapSpy_front_stairs_read.lap("front_stairs_read:27")
	return own

static func holds(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_front_stairs_read.lap("front_stairs_read:30")
	return not records_of(catalogue, id).is_empty()

static func ends(catalogue: MapCatalogue, id: String, asked: Array[String]) -> Dictionary:
	LapSpy_front_stairs_read.lap("front_stairs_read:33")
	var own: Dictionary = records_of(catalogue, id)
	LapSpy_front_stairs_read.lap("front_stairs_read:34")
	var exits: Dictionary = catalogue.exits_of(id)
	LapSpy_front_stairs_read.lap("front_stairs_read:35")
	var result: Dictionary = {}
	LapSpy_front_stairs_read.lap("front_stairs_read:36")
	for direction: String in ["down", "up"]:
		LapSpy_front_stairs_read.lap("front_stairs_read:37")
		if own.has(direction) and (ExitRule.exit_of(exits.get(direction, {})) or direction in asked):
			LapSpy_front_stairs_read.lap("front_stairs_read:38")
			result[direction] = WayRecords.decode(own[direction], direction)
	LapSpy_front_stairs_read.lap("front_stairs_read:39")
	return result
