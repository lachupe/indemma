class_name WayKnowledge
extends RefCounted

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
