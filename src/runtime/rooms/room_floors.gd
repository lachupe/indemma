class_name RoomFloors
extends RefCounted

## The floor each room's words state, as the bake decided it (bake/rooms/room_floors.py, room_floors.json in the bake's folder; block B9,
## FIX.444): a floor the room's own words state wins over the terrain's paint on every terrain, where a texture for it exists. The
## game only reads the record and lays what it says (RoomMaterials.dress_floor()); it decides no floor of its own. A room with no
## record keeps its terrain's ground (and a street its area's, MaterialRule.street_floor()).

const FILE: String = BakeFolder.ROOM_FLOORS

static func rooms(catalogue: MapCatalogue) -> Dictionary:
	var parsed: Variant = WorldPack.cached(BakeFolder.in_map(catalogue, FILE))
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

static func of(catalogue: MapCatalogue, id: String) -> String:
	return str(rooms(catalogue).get(id, ""))

