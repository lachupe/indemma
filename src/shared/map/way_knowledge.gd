class_name WayKnowledge
extends RefCounted
const LapSpy_way_knowledge = preload("res://tools/lap_spy.gd")

func way_unknown(_map: MapCatalogue, _id: String, _direction: String) -> bool:
	LapSpy_way_knowledge.lap("way_knowledge:5")
	return false

func vertical_way_hidden(_map: MapCatalogue, _id: String, _direction: String) -> bool:
	LapSpy_way_knowledge.lap("way_knowledge:8")
	return false

func side_unknown(map: MapCatalogue, id: String, side: int, rooms: Array) -> bool:
	LapSpy_way_knowledge.lap("way_knowledge:11")
	if way_unknown(map, id, BakedEdges.SIDE_DIRS[side]):
		LapSpy_way_knowledge.lap("way_knowledge:12")
		return true
	LapSpy_way_knowledge.lap("way_knowledge:13")
	var back: String = BakedEdges.SIDE_DIRS[(side + 2) % 4]
	LapSpy_way_knowledge.lap("way_knowledge:14")
	return rooms.any(func(room: Variant) -> bool: return way_unknown(map, str(room), back))

func way_shown(_map: MapCatalogue, _from: String, _to: String, _direction: String) -> bool:
	LapSpy_way_knowledge.lap("way_knowledge:17")
	return true

func sees_room(map: MapCatalogue, id: String) -> bool:
	LapSpy_way_knowledge.lap("way_knowledge:20")
	return map.drawn(id)
