class_name FrontStairsRead
extends RefCounted

const NAME: String = BakeFolder.FRONT_STAIRS

const SCHEMA: int = 1

const HELD: StringName = &"front_stairs"

static func held(catalogue: Object) -> Dictionary:
	if catalogue == null:
		return {}
	if not catalogue.has_meta(HELD):
		var parsed: Variant = WorldPack.cached(BakeFolder.in_map(catalogue, NAME))
		var rooms: Dictionary = {}
		if parsed is Dictionary and int((parsed as Dictionary).get("schema", 0)) == SCHEMA and (parsed as Dictionary).get("rooms") is Dictionary:
			rooms = (parsed as Dictionary)["rooms"]
		catalogue.set_meta(HELD, rooms)
	return catalogue.get_meta(HELD) as Dictionary

static func records_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if catalogue == null or not catalogue.has_meta(WayRecords.LAID_MAP) or not catalogue.rooms.has(id):
		return {}
	var own: Dictionary = held(catalogue).get(id, {})
	if own.is_empty() or str((own.values()[0] as Dictionary).get("room_name", "")) != str(catalogue.rooms[id].get("name", "")):
		return {}
	return own

static func holds(catalogue: MapCatalogue, id: String) -> bool:
	return not records_of(catalogue, id).is_empty()

static func ends(catalogue: MapCatalogue, id: String, asked: Array[String]) -> Dictionary:
	var own: Dictionary = records_of(catalogue, id)
	var exits: Dictionary = catalogue.exits_of(id)
	var result: Dictionary = {}
	for direction: String in ["down", "up"]:
		if own.has(direction) and (ExitRule.exit_of(exits.get(direction, {})) or direction in asked):
			result[direction] = WayRecords.decode(own[direction], direction)
	return result
