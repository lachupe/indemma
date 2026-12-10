class_name KnownExits
extends RefCounted

static func _unknown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, direction)

static func shown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return BakedRooms.visible(catalogue, id, direction) and not _unknown(catalogue, id, direction)

static func covered(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return BakedRooms.visible(catalogue, id, direction) and _unknown(catalogue, id, direction) and BakedEdges.secret_exit(catalogue, id, direction)

static func drawn(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return shown(catalogue, id, direction) or covered(catalogue, id, direction)

static func entry(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	if covered(catalogue, id, direction):
		return TypedRead.dict(TypedRead.dict(catalogue.rooms[id], "exits"), direction)
	return named(catalogue, id, direction, TypedRead.dict(catalogue.exits_of(id), direction))

static func target(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return "" if _unknown(catalogue, id, direction) else str(BakedRooms.exit_value(catalogue, id, direction, "target"))

static func _told(catalogue: MapCatalogue, said: Variant) -> bool:
	var pair: Array = TypedRead.arr_of(said)
	return pair.size() != 2 or not _unknown(catalogue, str(pair[0]), str(pair[1]))

static func door_name(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if _unknown(catalogue, id, direction) or not _told(catalogue, BakedRooms.exit_value(catalogue, id, direction, "name_from")):
		return ""
	return str(BakedRooms.exit_value(catalogue, id, direction, "door_name"))

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	var door: Dictionary = BakedEdges.exit_door(catalogue, id, direction)
	if _unknown(catalogue, id, direction) or not _told(catalogue, door.get("name_from", [])):
		return ""
	return str(door["label"])

static func course_shown(catalogue: MapCatalogue, from: String, to: String, direction: String) -> bool:
	return DiscoveryPolicy.of(catalogue).way_shown(catalogue, from, to, direction)

static func far_end(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return "" if _unknown(catalogue, id, direction) else str(BakedRooms.exit_value(catalogue, id, direction, "far_end"))

static func road(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	return {} if _unknown(catalogue, id, direction) else TypedRead.dict_of(BakedRooms.exit_value(catalogue, id, direction, "road"))

static func roads(catalogue: MapCatalogue, id: String) -> Dictionary:
	var out: Dictionary = {}
	var held: Dictionary = BakedRooms.record(catalogue, id, "roads")
	for direction: Variant in held:
		if not _unknown(catalogue, id, str(direction)):
			out[direction] = TypedRead.dict_of(held[direction]).duplicate()
	var armed: Dictionary = {}
	for raw: Variant in TypedRead.arr_of(BakedRooms.value(catalogue, id, "path_arms")):
		var said: Dictionary = TypedRead.dict_of(raw)
		var direction: String = str(said["dir"])
		if armed.has(direction) or not _arm_shown(catalogue, TypedRead.dict(said, "course"), TypedRead.flag(said, "leaving")):
			continue
		armed[direction] = true
		var arm: Dictionary = TypedRead.dict(said, "arm")
		if not out.has(direction):
			out[direction] = arm.duplicate()
		elif TypedRead.flag(arm, "own"):
			var road: Dictionary = TypedRead.dict(out, direction)
			road["offset"] = arm["offset"]
	return out

static func _arm_shown(catalogue: MapCatalogue, course: Dictionary, leaving: bool) -> bool:
	var from: String = str(course["from"])
	var direction: String = str(course["dir"])
	return (not _unknown(catalogue, from, direction)) if leaving else course_shown(catalogue, from, str(course["to"]), direction)

static func named(catalogue: MapCatalogue, id: String, direction: String, entry: Dictionary) -> Dictionary:
	var name: String = door_name(catalogue, id, direction)
	if entry.is_empty() or not str(entry.get("door_name", "")).is_empty() or name.is_empty():
		return entry
	var copy: Dictionary = entry.duplicate()
	copy["door_name"] = name
	return copy

static func side_facts(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var known: Array[bool] = []
	for side: int in range(4):
		known.append(BakedRooms.side_secrets(catalogue, id, side).all(func(pair: Variant) -> bool:
			var said: Array = TypedRead.arr_of(pair)
			return policy == null or not policy.way_unknown(catalogue, str(said[0]), str(said[1]))))
	return BakedRooms.side_facts(catalogue, id, known)

static func secret_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return DiscoveryPolicy.secret_of(catalogue, id, direction) and not _unknown(catalogue, id, direction)

static func entry_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var entry: Dictionary = BakedEdges.entry_on(catalogue, id, side)
	if entry.is_empty():
		return entry
	if _unknown(catalogue, id, BakedEdges.SIDE_DIRS[side]) or not _told(catalogue, entry.get("said_by", [])):
		return {}
	if _told(catalogue, entry.get("name_from", [])):
		return entry
	var unnamed: Dictionary = entry.duplicate()
	unnamed["door_name"] = ""
	unnamed["label"] = ""
	return unnamed

static func closure_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
	if edge == null:
		return BakedEdges.OPEN_SIDE.duplicate()
	var said: Dictionary = edge.closure_of(id)
	var whole: Dictionary = TypedRead.dict(edge.runs_of(id, BakedEdges.SIDE_DIRS[side]), BakedEdges.WHOLE_SIDE)
	var unfound: Dictionary = TypedRead.dict(whole, "hidden")
	if not unfound.is_empty() and _side_unknown(catalogue, id, side, catalogue.layout.beside(id, side)):
		said = unfound
	return BakedEdges.OPEN_SIDE.merged(said, true)

static func run_closure_on(catalogue: MapCatalogue, id: String, side: int, rooms: Array, own_way: bool) -> Dictionary:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var run: Dictionary = ways.run_of(id, side, rooms) if ways != null else {}
	if run.is_empty():
		return closure_on(catalogue, id, side)
	var said: Dictionary = TypedRead.dict(run, "way") if own_way else TypedRead.dict_of(run.get("still", run["way"]))
	if _side_unknown(catalogue, id, side, rooms):
		said = TypedRead.dict_of(run.get("hidden" if own_way else "hidden_still", said))
	return BakedEdges.OPEN_SIDE.merged(said, true)

static func _side_unknown(catalogue: MapCatalogue, id: String, side: int, rooms: Array) -> bool:
	if _unknown(catalogue, id, BakedEdges.SIDE_DIRS[side]):
		return true
	var back: String = BakedEdges.SIDE_DIRS[(side + 2) % 4]
	for room: Variant in rooms:
		if _unknown(catalogue, str(room), back):
			return true
	return false
