class_name ExitRule
extends RefCounted


const EXIT: String = "EXIT"
const NO_EXIT: String = "NO_EXIT"
const NO_MATCH: String = "NO_MATCH"
const DOOR: String = "DOOR"
const MAP_DOOR: String = "map_door"
const BACK: Dictionary = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}

static func is_exit(raw_flags: Array) -> bool:
	return not raw_flags.has(NO_EXIT)

static func finish_flags(raw_flags: Array) -> void:
	if is_exit(raw_flags):
		raw_flags.append(EXIT)
	else:
		raw_flags.erase(NO_EXIT)

static func exit_of(entry: Dictionary) -> bool:
	return (entry.get("flags", []) as Array).has(EXIT)

static func unlisted(flags: Array) -> bool:
	return flags.has(NO_MATCH)

static func targets(entry: Dictionary, rooms: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if not exit_of(entry):
		return result
	for target: Variant in entry.get("outgoing", []):
		if rooms.has(str(target)):
			result.append(str(target))
	return result

static func of_room(rooms: Dictionary, id: String, direction: String) -> Array[String]:
	var exits: Dictionary = (rooms[id] as Dictionary).get("exits", {})
	return targets(exits.get(direction, {}), rooms)

static func far(entry: Dictionary, id: String, direction: String, rooms: Dictionary) -> String:
	var found: Array[String] = targets(entry, rooms)
	if found.size() > 1:
		var back: String = str(BACK.get(direction, ""))
		for target: String in found:
			var way: Dictionary = ((rooms[target] as Dictionary).get("exits", {}) as Dictionary).get(back, {})
			if not back.is_empty() and id in targets(way, rooms):
				return target
	return found[0] if not found.is_empty() else ""

static func side_door(near_flags: Array, near_leads: bool, far_flags: Array, far_leads: bool) -> bool:
	if near_leads and far_leads:
		return near_flags.has(DOOR) and far_flags.has(DOOR)
	if near_leads:
		return near_flags.has(DOOR)
	return far_leads and far_flags.has(DOOR)

static func door_face(rooms: Dictionary, id: String, direction: String) -> bool:
	var own: Dictionary = ((rooms.get(id, {}) as Dictionary).get("exits", {}) as Dictionary).get(direction, {})
	if not exit_of(own) or not (own.get("flags", []) as Array).has(DOOR):
		return false
	var back: String = str(BACK.get(direction, ""))
	if back.is_empty():
		return true
	for target: String in targets(own, rooms):
		var way: Dictionary = ((rooms[target] as Dictionary).get("exits", {}) as Dictionary).get(back, {})
		if exit_of(way) and (way.get("outgoing", []) as Array).has(id) and not side_door(own.get("flags", []), true, way.get("flags", []), true):
			return false
	return true

static func finish_doors(rooms: Dictionary) -> int:
	var none: Array[Array] = []
	for id: String in rooms:
		var exits: Dictionary = (rooms[id] as Dictionary).get("exits", {})
		for direction: String in exits:
			if ((exits[direction] as Dictionary).get("flags", []) as Array).has(DOOR) and not door_face(rooms, id, direction):
				none.append([id, direction])
	for face: Array in none:
		var entry: Dictionary = rooms[face[0]]["exits"][face[1]]
		(entry["flags"] as Array).erase(DOOR)
		entry[MAP_DOOR] = true
	return none.size()

static func no_door_secret(entry: Dictionary) -> bool:
	return not (entry.get("flags", []) as Array).has(DOOR) and bool(entry.get(MAP_DOOR, false)) and (entry.get("door_flags", []) as Array).has("HIDDEN")

static func map_door(entry: Dictionary) -> bool:
	return (entry.get("flags", []) as Array).has(DOOR) or bool(entry.get(MAP_DOOR, false))
