class_name BridgeCatalogue
extends RefCounted

const PATH: String = "res://data/props/bridges.json"
const UNDER: String = "under"
const CHASM: String = "chasm"
const JUNCTION_PIECES: Array[String] = ["dwarven_causeway_tee"]
const WALK: String = "walk"
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"

static func room(key: String) -> Dictionary:
	return TypedRead.dict_of(TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached(PATH)).get("rooms", {})).get(key, {}))

static func model(key: String) -> String:
	var row: Dictionary = room(key)
	return str(row.get("model", row.get("built_model", "")))

static func over_chasm(map: MapCatalogue, id: String) -> bool:
	return BakedRooms.flag(map, id, "bridge") and TypedRead.text(room(OverlayKeys.stable_key(map, id)), UNDER) == CHASM

static func walk_of(piece: String) -> Dictionary:
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	return walk if walk is Dictionary else {}
