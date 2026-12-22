class_name FleeRisk
extends RefCounted

# What a flight out of the body's room risks, exit by exit (TODO G.4). Flight goes a random way (2,781 flees and 1,001
# "PANIC! You couldn't escape!" in the logs), and players fled into a dead end, a hostile inn, a river and a pool under
# a bridge, or were stopped by a guard. Read from the map as the character knows it (MapCatalogue.exits_of(), so no
# secret not found, and nothing of a room not entered) and from the doors' state as MUME last said it (DoorState).
#
#   of(map, room, direction, door_state)   the risks of one way out, in the order RISKS lists them
#   room(map, room, door_state)            {direction: [risks]} for every way out that has any
#
# The words: "closed" (a door shut, locked, iced or blocked: the flight stops at it), "guarded", "fall", "climb",
# "water" (deep water, rapids, under water), "no ride" (a room a mount cannot enter), "dead end" (a room whose only way
# out is back), "damage" (a way that hurts). Data only: the mark on the exits in the 3D view, during a fight, is its
# reader's, and waits for the user's look at it.

const RISKS: PackedStringArray = ["closed", "guarded", "fall", "climb", "water", "damage", "no ride", "dead end"]
const SHUT: PackedStringArray = ["closed", "locked", "iced", "blocked", "molten"]
const WATER: PackedStringArray = ["WATER", "RAPIDS", "UNDERWATER"]
const FLAG_RISKS: Dictionary = {"GUARDED": "guarded", "FALL": "fall", "CLIMB": "climb", "DAMAGE": "damage"}

## The risks of fleeing from `room` towards `direction`; empty for a way with none, or that the character does not know.
static func of(map: MapCatalogue, room: String, direction: String, doors: Object = null) -> PackedStringArray:
	var risks: PackedStringArray = []
	if map == null or not map.room_table.has(room):
		return risks
	var exit: Dictionary = map.exits_of(room).get(direction, {})
	if exit.is_empty():
		return risks
	var flags: Array = exit.get("flags", [])
	var found: Dictionary = {}
	if doors != null and doors.has_method("state_of") and str(doors.call("state_of", direction)) in SHUT:
		found["closed"] = true
	for flag: String in FLAG_RISKS:
		if flag in flags:
			found[FLAG_RISKS[flag]] = true
	var into: Array[String] = map.known_targets(room, direction)
	if into.size() == 1 and map.mapped(into[0]):
		var there: String = into[0]
		if map.field(there, "terrain", "") in WATER:
			found["water"] = true
		if map.field(there, "ridable", "") == "NOT_RIDABLE":
			found["no ride"] = true
		var ways: Dictionary = map.exits_of(there)
		if ways.size() == 1 and map.known_targets(there, str(ways.keys()[0])).has(room):
			found["dead end"] = true
	for risk: String in RISKS:
		if found.has(risk):
			risks.append(risk)
	return risks

## Every way out of `room` that risks anything, with its risks.
static func room(map: MapCatalogue, at: String, doors: Object = null) -> Dictionary:
	var out: Dictionary = {}
	if map == null or not map.room_table.has(at):
		return out
	for direction: Variant in map.exits_of(at):
		var risks: PackedStringArray = of(map, at, str(direction), doors)
		if not risks.is_empty():
			out[str(direction)] = risks
	return out
