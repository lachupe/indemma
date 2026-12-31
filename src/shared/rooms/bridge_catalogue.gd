class_name BridgeCatalogue
extends RefCounted
const LapSpy_bridge_catalogue = preload("res://tools/lap_spy.gd")

const PATH: String = "res://data/props/bridges.json"
const UNDER: String = "under"
const CHASM: String = "chasm"

static func room(key: String) -> Dictionary:
	LapSpy_bridge_catalogue.lap("bridge_catalogue:9")
	return TypedRead.dict_of(TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached(PATH)).get("rooms", {})).get(key, {}))

static func over_chasm(map: MapCatalogue, id: String) -> bool:
	LapSpy_bridge_catalogue.lap("bridge_catalogue:12")
	return BakedRooms.flag(map, id, "bridge") and TypedRead.text(room(OverlayKeys.stable_key(map, id)), UNDER) == CHASM
