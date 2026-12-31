class_name KnownWays
extends RefCounted
const LapSpy_known_ways = preload("res://tools/lap_spy.gd")

static func roads(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Dictionary:
	LapSpy_known_ways.lap("known_ways:5")
	var out: Dictionary = {}
	LapSpy_known_ways.lap("known_ways:6")
	var held: Dictionary = BakedRooms.record(catalogue, id, "roads")
	LapSpy_known_ways.lap("known_ways:7")
	for direction: Variant in held:
		LapSpy_known_ways.lap("known_ways:8")
		if not knowledge.way_unknown(catalogue, id, str(direction)):
			LapSpy_known_ways.lap("known_ways:9")
			out[direction] = TypedRead.dict_of(held[direction]).duplicate()
	LapSpy_known_ways.lap("known_ways:10")
	var armed: Dictionary = {}
	LapSpy_known_ways.lap("known_ways:11")
	for raw: Variant in BakedRooms.items(catalogue, id, "path_arms"):
		LapSpy_known_ways.lap("known_ways:12")
		var said: Dictionary = TypedRead.dict_of(raw)
		LapSpy_known_ways.lap("known_ways:13")
		var direction: String = str(said["dir"])
		LapSpy_known_ways.lap("known_ways:14")
		if armed.has(direction) or not _arm_shown(catalogue, TypedRead.dict(said, "course"), TypedRead.flag(said, "leaving"), knowledge):
			LapSpy_known_ways.lap("known_ways:15")
			continue
		LapSpy_known_ways.lap("known_ways:16")
		armed[direction] = true
		LapSpy_known_ways.lap("known_ways:17")
		var arm: Dictionary = TypedRead.dict(said, "arm")
		LapSpy_known_ways.lap("known_ways:18")
		if not out.has(direction):
			LapSpy_known_ways.lap("known_ways:19")
			out[direction] = arm.duplicate()
		elif TypedRead.flag(arm, "own"):
			LapSpy_known_ways.lap("known_ways:21")
			var road: Dictionary = TypedRead.dict(out, direction)
			LapSpy_known_ways.lap("known_ways:22")
			road["offset"] = arm["offset"]
	LapSpy_known_ways.lap("known_ways:23")
	return out

static func _arm_shown(catalogue: MapCatalogue, course: Dictionary, leaving: bool, knowledge: WayKnowledge) -> bool:
	LapSpy_known_ways.lap("known_ways:26")
	var from: String = str(course["from"])
	LapSpy_known_ways.lap("known_ways:27")
	var direction: String = str(course["dir"])
	LapSpy_known_ways.lap("known_ways:28")
	return (not knowledge.way_unknown(catalogue, from, direction)) if leaving else knowledge.way_shown(catalogue, from, str(course["to"]), direction)

static func side_facts(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[Dictionary]:
	LapSpy_known_ways.lap("known_ways:31")
	var known: Array[bool] = []
	LapSpy_known_ways.lap("known_ways:32")
	for side: int in range(4):
		LapSpy_known_ways.lap("known_ways:33")
		known.append(BakedRooms.side_secrets(catalogue, id, side).all(func(pair: Variant) -> bool:
			var said: Array = TypedRead.arr_of(pair)
			return not knowledge.way_unknown(catalogue, str(said[0]), str(said[1]))))
	LapSpy_known_ways.lap("known_ways:36")
	return BakedRooms.side_facts(catalogue, id, known)

static func shown(catalogue: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> bool:
	LapSpy_known_ways.lap("known_ways:39")
	return BakedRooms.visible(catalogue, id, direction) and not knowledge.way_unknown(catalogue, id, direction)

static func far_end(catalogue: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> String:
	LapSpy_known_ways.lap("known_ways:42")
	return "" if knowledge.way_unknown(catalogue, id, direction) else BakedRooms.exit_word(catalogue, id, direction, "far_end")

static func secret_of(map: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_known_ways.lap("known_ways:45")
	var row: Dictionary = WayRecords.side_row(map, id, direction)
	LapSpy_known_ways.lap("known_ways:46")
	if row.is_empty():
		LapSpy_known_ways.lap("known_ways:47")
		return BakedEdges.secret_exit(map, id, direction)
	LapSpy_known_ways.lap("known_ways:48")
	var faces: Dictionary = TypedRead.dict(row, "faces")
	LapSpy_known_ways.lap("known_ways:49")
	for f: String in faces:
		LapSpy_known_ways.lap("known_ways:50")
		var face: Dictionary = TypedRead.dict_of(faces[f])
		LapSpy_known_ways.lap("known_ways:51")
		if str(face.get("room", "")) == id and (str(face.get("dir", "")) == direction or WayRecords.exit_of(face) == direction):
			LapSpy_known_ways.lap("known_ways:52")
			return TypedRead.flag(face, "secret")
	LapSpy_known_ways.lap("known_ways:53")
	return false
