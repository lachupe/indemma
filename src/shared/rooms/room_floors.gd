class_name RoomFloors
extends RefCounted
const LapSpy_room_floors = preload("res://tools/lap_spy.gd")

const FILE: String = BakeFolder.ROOM_FLOORS
const KEEPS_ITS_WATER: Array[int] = [GroundKinds.TYPES["UNDERWATER"], GroundKinds.TYPES["WATER"], GroundKinds.TYPES["SHALLOW"], GroundKinds.TYPES["RAPIDS"]]

static func rooms(catalogue: MapCatalogue) -> Dictionary:
	LapSpy_room_floors.lap("room_floors:8")
	var parsed: Variant = WorldPack.cached(MapBake.in_map(catalogue, FILE))
	LapSpy_room_floors.lap("room_floors:9")
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

static func of(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_room_floors.lap("room_floors:12")
	return str(rooms(catalogue).get(id, ""))

static func floor_on_ground(floor: String, bridge: bool, bed: RoomFloor.Bed) -> String:
	LapSpy_room_floors.lap("room_floors:15")
	return "" if bridge and bed == RoomFloor.Bed.DRY else floor

static func on_ground(catalogue: MapCatalogue, id: String, floor: String) -> String:
	LapSpy_room_floors.lap("room_floors:18")
	if floor.is_empty() or not BakedRooms.flag(catalogue, id, "bridge"):
		LapSpy_room_floors.lap("room_floors:19")
		return floor
	LapSpy_room_floors.lap("room_floors:20")
	return floor_on_ground(floor, true, RoomFloor.bridge_bed(catalogue, id))

static func drawn_kind(terrain_type: int, floor: String) -> int:
	LapSpy_room_floors.lap("room_floors:23")
	if floor.is_empty() or terrain_type in KEEPS_ITS_WATER:
		LapSpy_room_floors.lap("room_floors:24")
		return terrain_type
	LapSpy_room_floors.lap("room_floors:25")
	return GroundKinds.TYPES["CITY"]
