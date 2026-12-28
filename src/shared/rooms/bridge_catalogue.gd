class_name BridgeCatalogue
extends RefCounted

const PATH: String = "res://data/props/bridges.json"
const UNDER: String = "under"
const CHASM: String = "chasm"
const COVERED: String = "covered"

static func room(key: String) -> Dictionary:
	return TypedRead.dict_of(TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached(PATH)).get("rooms", {})).get(key, {}))

static func roofs_itself(map: MapCatalogue, rooms: Array) -> bool:
	return not rooms.is_empty() and rooms.all(func(id: Variant) -> bool: return TypedRead.text(room(OverlayKeys.stable_key(map, str(id))), "kind") == COVERED)

static func over_chasm(map: MapCatalogue, id: String) -> bool:
	return BakedRooms.flag(map, id, "bridge") and TypedRead.text(room(OverlayKeys.stable_key(map, id)), UNDER) == CHASM
