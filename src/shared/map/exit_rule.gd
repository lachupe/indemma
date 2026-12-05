class_name ExitRule
extends RefCounted


const EXIT: String = "EXIT"
const NO_EXIT: String = "NO_EXIT"
const NO_MATCH: String = "NO_MATCH"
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
