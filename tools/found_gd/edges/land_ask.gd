class_name LandAsk
extends RefCounted

const BANK: String = "bank"
const LAND: String = "land"
const SEA: String = "sea"
const FACE: String = "face"

static var _asking: bool = false
static var _hypothesis: Dictionary = {}
static var _stack: Array[Dictionary] = []
static var _keeping: bool = false
static var _kept: Dictionary = {}
static var _kept_lock := Mutex.new()

static func asking(hypothesis: Dictionary) -> void:
	_asking = true
	_hypothesis = hypothesis

static func stop() -> void:
	_asking = false
	_hypothesis = {}
	_stack.clear()

static func is_asking() -> bool:
	return _asking

static func begin() -> void:
	if _asking:
		_stack.append({})

static func end() -> Array:
	if not _asking or _stack.is_empty():
		return []
	var asked: Dictionary = _stack.pop_back()
	if not _stack.is_empty():
		_stack.back().merge(asked)
	var out: Array = asked.keys()
	out.sort()
	return out

static func _ask(question: String, otherwise: Variant) -> Variant:
	if not _stack.is_empty():
		_stack.back()[question] = true
	return _hypothesis.get(question, otherwise)

static func bank(laid: MapLayout, id: String, side: int) -> String:
	if not _asking:
		return LandRead.side_bank(laid, id, side)
	return str(_ask("%s|%s|%d" % [BANK, id, side], ""))

static func land_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return LandRead.cell_land(laid, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [LAND, id, side, cell.x, cell.y], false))

static func sea_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return LandRead.cell_sea(laid, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [SEA, id, side, cell.x, cell.y], false))

static func face(id: String, side: int, rule: Callable) -> bool:
	if not _asking:
		return bool(rule.call())
	var none: bool = bool(rule.call())
	return bool(_ask("%s|%s|%d|%d" % [FACE, id, side, 1 if none else 0], none))

static func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> String:
	var decided: EdgeDoors = EdgeDoors.of(catalogue)
	if decided != null:
		return decided.look_at(id, side)
	var look: String = edge_look(catalogue, overlay, id, side, laid)
	if _keeping:
		_kept_lock.lock()
		var face: String = id + ":" + MapPresentation.SIDES[side]
		var answers: Array = _kept.get(face, [])
		if not look in answers:
			answers.append(look)
		_kept[face] = answers
		_kept_lock.unlock()
	return look

static func edge_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> String:
	return str(_edge_door(catalogue, overlay, laid, id, MapPresentation.SIDES[side], true).get("look", ""))

static func _edge_door(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, id: String, direction: String, all_known: bool) -> Dictionary:
	var faces: PackedStringArray = EdgeFaces.of(catalogue, laid, id, direction, all_known)
	if faces.is_empty():
		var across_only: Dictionary = _edge_door_across(catalogue, overlay, laid, id, direction, "", all_known)
		return across_only if not across_only.is_empty() else _edge_door_unmapped(catalogue, overlay, laid, id, direction, all_known)
	var made: Dictionary = _edge_door_made(catalogue, overlay, laid, faces, all_known)
	if not made.is_empty():
		return made
	var across: Dictionary = _edge_door_across(catalogue, overlay, laid, id, direction, "%s:%s|%s:%s" % [faces[0], faces[1], faces[2], faces[3]], all_known)
	return across if not across.is_empty() else _edge_door_unmapped(catalogue, overlay, laid, id, direction, all_known)

static func _edge_door_across(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, id: String, direction: String, key: String, all_known: bool) -> Dictionary:
	var back: String = MapPresentation.opposite(direction)
	for neighbour: Variant in laid.beside(id, MapPresentation.SIDES.find(direction)):
		var other: Dictionary = RoomWays.exits_of(catalogue, str(neighbour), all_known).get(back, {})
		if str(neighbour) == id or not MapPresentation.visible_exit(other) or not id in RoomWays.outgoing(catalogue, str(neighbour), back, all_known) \
				or not "DOOR" in other.get("flags", []):
			continue
		var faces: PackedStringArray = EdgeFaces.of(catalogue, laid, str(neighbour), back, all_known)
		if faces.is_empty() or "%s:%s|%s:%s" % [faces[0], faces[1], faces[2], faces[3]] == key:
			continue
		return _edge_door(catalogue, overlay, laid, str(neighbour), back, all_known)
	return {}

static func _edge_door_unmapped(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, id: String, direction: String, all_known: bool) -> Dictionary:
	var own: Dictionary = RoomWays.exits_of(catalogue, id, all_known).get(direction, {})
	var leads: Array = RoomWays.outgoing(catalogue, id, direction, all_known).filter(func(to: String) -> bool: return to != id)
	if not MapPresentation.visible_exit(own) or not "DOOR" in own.get("flags", []) or not leads.is_empty():
		return {}
	return _edge_door_made(catalogue, overlay, laid, PackedStringArray([id, direction, "", ""]), all_known)

static func _edge_door_made(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, faces: PackedStringArray, all_known: bool) -> Dictionary:
	var face: String = faces[0]
	var side: int = MapPresentation.SIDES.find(faces[1])
	var entry: Dictionary = _entry_between(catalogue, overlay, faces[0], side, faces[2], all_known)
	if entry.is_empty() and not faces[2].is_empty():
		face = faces[2]
		side = MapPresentation.SIDES.find(faces[3])
		entry = _entry_between(catalogue, overlay, faces[2], side, faces[0], all_known)
	if entry.is_empty():
		return {}
	var called: String = DoorLook.door_called(catalogue, overlay, face, side, entry, entry["leads"], all_known)
	var names: Array = [MapPresentation.door_name(catalogue, faces[0], faces[1], all_known), MapPresentation.door_name(catalogue, faces[2], faces[3], all_known)]
	var stated: String = MapPresentation.stated_leaf(catalogue, overlay, face, side, entry["leads"])
	var named: String = DoorLook.door_named(called, names, not stated.is_empty())
	return {"look": MapPresentation.door_look(catalogue, overlay, face, side, laid, named, all_known)}

static func _entry_between(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, other: String, all_known: bool) -> Dictionary:
	var entry: Dictionary = MapPresentation.door_entry(catalogue, id, side, overlay, all_known)
	var leads: Array = entry.get("leads", [])
	return entry if other in leads or id in leads or (other.is_empty() and not entry.is_empty() and leads.all(func(to: Variant) -> bool: return str(to) == id)) else {}

static func keep_looks() -> void:
	_kept_lock.lock()
	_kept = {}
	_keeping = true
	_kept_lock.unlock()

static func kept_looks() -> Dictionary:
	_kept_lock.lock()
	var out: Dictionary = _kept.duplicate(true)
	_kept_lock.unlock()
	return out

static func answers_of(question: String) -> Array:
	if question.begins_with(BANK + "|"):
		return ["", "cut", "bar"]
	if question.begins_with(FACE + "|"):
		return [true, false] if question.ends_with("|1") else [false, true]
	return [false, true]
