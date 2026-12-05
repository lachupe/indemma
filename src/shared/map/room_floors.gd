class_name RoomFloors
extends RefCounted

const KINDS_PATH: String = "res://data/floor_kinds.json"
## The floor each room's words state, as the bake decided it (bake/room_floors.py, room_floors.json in the bake's folder; block B9,
## FIX.444): a floor the room's own words state wins over the terrain's paint on every terrain, where a texture for it exists. The
## game only reads the record and lays what it says (RoomMaterials.dress_floor()); it decides no floor of its own. A room with no
## record keeps its terrain's ground (and a street its area's, MaterialRule.street_floor()).

const FILE: String = "room_floors.json"

## The records ({room id: floor name}) of the bake's folder ({} without the file): WorldPack.cached() keeps the twin read while the file is unchanged.
static func rooms() -> Dictionary:
	var parsed: Variant = WorldPack.cached(BakeFolder.named(FILE))
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

## Room `id`'s floor name ("" without a record).
static func of(id: String) -> String:
	return str(rooms().get(id, ""))

## The shader's `floor_kind` of a floor name: 0 for the paving (flagstones) and for a name the shader has no kind for.
static func kind_of(floor: String) -> int:
	return TypedRead.int_of(TypedRead.dict(TypedRead.dict_of(JsonFile.cached(KINDS_PATH)), "kinds"), floor)
