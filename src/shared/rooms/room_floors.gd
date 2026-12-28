class_name RoomFloors
extends RefCounted

const FILE: String = BakeFolder.ROOM_FLOORS
const KEEPS_ITS_WATER: Array[int] = [GroundKinds.TYPES["UNDERWATER"], GroundKinds.TYPES["WATER"], GroundKinds.TYPES["SHALLOW"], GroundKinds.TYPES["RAPIDS"]]

static func rooms(catalogue: MapCatalogue) -> Dictionary:
	var parsed: Variant = WorldPack.cached(MapBake.in_map(catalogue, FILE))
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

static func of(catalogue: MapCatalogue, id: String) -> String:
	return str(rooms(catalogue).get(id, ""))

static func floor_on_ground(floor: String, bridge: bool, bed: RoomFloor.Bed) -> String:
	return "" if bridge and bed == RoomFloor.Bed.DRY else floor

static func on_ground(catalogue: MapCatalogue, id: String, floor: String) -> String:
	if floor.is_empty() or not BakedRooms.flag(catalogue, id, "bridge"):
		return floor
	return floor_on_ground(floor, true, RoomFloor.bridge_bed(catalogue, id))

static func drawn_kind(terrain_type: int, floor: String) -> int:
	if floor.is_empty() or terrain_type in KEEPS_ITS_WATER:
		return terrain_type
	return GroundKinds.TYPES["CITY"]
