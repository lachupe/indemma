class_name WayKnowledge
extends RefCounted

func way_unknown(_map: MapCatalogue, _id: String, _direction: String) -> bool:
	return false

func way_shown(_map: MapCatalogue, _from: String, _to: String, _direction: String) -> bool:
	return true

func sees_room(map: MapCatalogue, id: String) -> bool:
	return map.drawn(id)
