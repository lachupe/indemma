class_name KnownWays
extends RefCounted

static func roads(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Dictionary:
	var out: Dictionary = {}
	var held: Dictionary = BakedRooms.record(catalogue, id, "roads")
	for direction: Variant in held:
		if not knowledge.way_unknown(catalogue, id, str(direction)):
			out[direction] = TypedRead.dict_of(held[direction]).duplicate()
	var armed: Dictionary = {}
	for raw: Variant in BakedRooms.items(catalogue, id, "path_arms"):
		var said: Dictionary = TypedRead.dict_of(raw)
		var direction: String = str(said["dir"])
		if armed.has(direction) or not _arm_shown(catalogue, TypedRead.dict(said, "course"), TypedRead.flag(said, "leaving"), knowledge):
			continue
		armed[direction] = true
		var arm: Dictionary = TypedRead.dict(said, "arm")
		if not out.has(direction):
			out[direction] = arm.duplicate()
		elif TypedRead.flag(arm, "own"):
			var road: Dictionary = TypedRead.dict(out, direction)
			road["offset"] = arm["offset"]
	return out

static func _arm_shown(catalogue: MapCatalogue, course: Dictionary, leaving: bool, knowledge: WayKnowledge) -> bool:
	var from: String = str(course["from"])
	var direction: String = str(course["dir"])
	return (not knowledge.way_unknown(catalogue, from, direction)) if leaving else knowledge.way_shown(catalogue, from, str(course["to"]), direction)

static func side_facts(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[Dictionary]:
	var known: Array[bool] = []
	for side: int in range(4):
		known.append(BakedRooms.side_secrets(catalogue, id, side).all(func(pair: Variant) -> bool:
			var said: Array = TypedRead.arr_of(pair)
			return not knowledge.way_unknown(catalogue, str(said[0]), str(said[1]))))
	return BakedRooms.side_facts(catalogue, id, known)

static func shown(catalogue: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> bool:
	return BakedRooms.visible(catalogue, id, direction) and not knowledge.way_unknown(catalogue, id, direction)

static func hidden_hatch(map: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> bool:
	if not knowledge.way_unknown(map, id, direction):
		return false
	var owner: BakedEdges = BakedEdges.of(map)
	return owner == null or not owner.described(id, direction)

static func hidden_down(map: MapCatalogue, id: String, knowledge: WayKnowledge) -> bool:
	return "DOOR" in TypedRead.arr(map.room_table.exit_of(id, "down"), "flags") and hidden_hatch(map, id, "down", knowledge)

static func far_end(catalogue: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> String:
	return "" if knowledge.way_unknown(catalogue, id, direction) else BakedRooms.exit_word(catalogue, id, direction, "far_end")

static func secret_of(map: MapCatalogue, id: String, direction: String) -> bool:
	var row: Dictionary = WayRecords.side_row(map, id, direction)
	if row.is_empty():
		return BakedEdges.secret_exit(map, id, direction)
	var faces: Dictionary = TypedRead.dict(row, "faces")
	for f: String in faces:
		var face: Dictionary = TypedRead.dict_of(faces[f])
		if str(face.get("room", "")) == id and (str(face.get("dir", "")) == direction or WayRecords.exit_of(face) == direction):
			return TypedRead.flag(face, "secret")
	return false
