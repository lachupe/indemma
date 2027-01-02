class_name WayKnowledge
extends RefCounted

func discovering() -> bool:
	return false

func mapped(_id: String) -> bool:
	return true

func drawn(_id: String) -> bool:
	return true

func building_drawn(_map: MapCatalogue, _frame: StringName, _cell: Vector3i) -> bool:
	return true

func side_concealed(_row: Dictionary) -> bool:
	return false

func houses_standing(_map: MapCatalogue) -> Dictionary[String, String]:
	return {}

func house_parted(_map: MapCatalogue, _rooms: Array) -> bool:
	return false

func house_shut(_map: MapCatalogue, _rooms: Array, _kept: Callable) -> bool:
	return false

func exits(map: MapCatalogue, id: String) -> Dictionary:
	return shown_exits(map, id)

func shown_exits(map: MapCatalogue, id: String) -> Dictionary:
	var shown: Dictionary = {}
	for direction: String in map.room_table.exits(id):
		if not way_unknown(map, id, direction):
			shown[direction] = map.room_table.exit_of(id, direction)
	return shown

func known_outgoing(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.outgoing(id, direction)

func known_targets(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.leads(id, direction)

func way_unknown(_map: MapCatalogue, _id: String, _direction: String) -> bool:
	return false

func way_buried(map: MapCatalogue, id: String, direction: String) -> bool:
	return way_unknown(map, id, direction)

func vertical_way_hidden(_map: MapCatalogue, _id: String, _direction: String) -> bool:
	return false

func side_unknown(map: MapCatalogue, id: String, side: int, rooms: Array) -> bool:
	if way_unknown(map, id, BakedEdges.SIDE_DIRS[side]):
		return true
	var back: String = BakedEdges.SIDE_DIRS[(side + 2) % 4]
	return rooms.any(func(room: Variant) -> bool: return way_unknown(map, str(room), back))

func way_shown(_map: MapCatalogue, _from: String, _to: String, _direction: String) -> bool:
	return true

func sees_room(map: MapCatalogue, id: String) -> bool:
	return map.drawn(id)
