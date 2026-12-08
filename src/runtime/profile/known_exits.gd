class_name KnownExits
extends RefCounted

static func _unknown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return DiscoveryPolicy.of(catalogue).secret_unknown(catalogue, id, direction)

static func shown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return BakedRooms.visible(catalogue, id, direction) and not _unknown(catalogue, id, direction)

static func target(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return "" if _unknown(catalogue, id, direction) else str(BakedRooms.exit_value(catalogue, id, direction, "target"))

static func door_name(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return "" if _unknown(catalogue, id, direction) else str(BakedRooms.exit_value(catalogue, id, direction, "door_name"))

static func far_end(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return "" if _unknown(catalogue, id, direction) else str(BakedRooms.exit_value(catalogue, id, direction, "far_end"))

static func road(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	return {} if _unknown(catalogue, id, direction) else TypedRead.dict_of(BakedRooms.exit_value(catalogue, id, direction, "road"))

static func roads(catalogue: MapCatalogue, id: String) -> Dictionary:
	var out: Dictionary = {}
	var held: Dictionary = BakedRooms.record(catalogue, id, "roads")
	for direction: Variant in held:
		if not _unknown(catalogue, id, str(direction)):
			out[direction] = held[direction]
	return out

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
			return policy == null or not policy.secret_unknown(catalogue, str(said[0]), str(said[1]))))
	return BakedRooms.side_facts(catalogue, id, known)

static func secret_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return BakedEdges.secret(catalogue, id, direction) and not _unknown(catalogue, id, direction)

static func entry_on(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var entry: Dictionary = BakedEdges.entry_on(catalogue, id, side)
	return {} if not entry.is_empty() and _unknown(catalogue, id, BakedEdges.SIDE_DIRS[side]) else entry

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
