class_name RoomHearing
extends RefCounted

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const PICK_EVERY: float = 0.5
const RINGS: int = 2

static func listener_room(view: BodyView) -> String:
	return view.current if view.peeking and not view.current.is_empty() else view.body_room

static func reached(map: MapCatalogue, here: String, doors: DoorStateScript, rings: int = RINGS) -> Dictionary[String, int]:
	var steps: Dictionary[String, int] = {}
	if map == null or not map.rooms.has(here):
		return steps
	steps[here] = 0
	var edge: Array[String] = [here]
	for ring: int in rings:
		var next: Array[String] = []
		for id: String in edge:
			for way: String in map.exits_of(id):
				for target: String in map.known_targets(id, way):
					if steps.has(target) or not map.rooms.has(target) or not passes(map, id, way, target, doors):
						continue
					steps[target] = ring + 1
					next.append(target)
		edge = next
	return steps

static func passes(map: MapCatalogue, id: String, way: String, target: String, doors: DoorStateScript) -> bool:
	var layout: MapLayout = map.layout
	if layout != null and way != "up" and way != "down" and layout.frame_of(id) == layout.frame_of(target) \
			and layout.storey_of(id) != layout.storey_of(target):
		return false
	var back: String = BakedRooms.opposite(way)
	var paired: bool = not back.is_empty() and id in map.known_targets(target, back)
	if not door_at(map, id, way) and not (paired and door_at(map, target, back)):
		return true
	return doors != null and (doors.is_open(DoorStateScript.key_of(map, id), way)
		or (paired and doors.is_open(DoorStateScript.key_of(map, target), back)))

static func door_at(map: MapCatalogue, id: String, way: String) -> bool:
	return "DOOR" in TypedRead.arr(TypedRead.dict(map.exits_of(id), way), "flags")
