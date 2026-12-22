class_name KnownRoute
extends RefCounted

const MOST_ROOMS: int = 20000
const ORDER: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const LETTERS: Dictionary = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}

static func way(map: MapCatalogue, from: String, to: String) -> PackedStringArray:
	return walk(map, from, to)[0]

static func walk(map: MapCatalogue, from: String, to: String) -> Array[PackedStringArray]:
	var none: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	if map == null or from == to or not map.room_table.has(from) or not map.mapped(to) or BakedRooms.deathtrap(map, to):
		return none
	var came: Dictionary = {from: ["", ""]}
	var frontier: Array[String] = [from]
	var searched: int = 0
	while not frontier.is_empty() and searched < MOST_ROOMS:
		var at: String = frontier.pop_front()
		searched += 1
		var exits: Dictionary = map.exits_of(at)
		for direction: String in ORDER:
			if not exits.has(direction):
				continue
			var into: Array[String] = map.known_targets(at, direction)
			if into.size() != 1 or came.has(into[0]) or not map.mapped(into[0]) or BakedRooms.deathtrap(map, into[0]):
				continue
			came[into[0]] = [at, direction]
			if into[0] == to:
				return walk_back(came, to)
			frontier.append(into[0])
	return none

static func walk_back(came: Dictionary, to: String) -> Array[PackedStringArray]:
	var steps: PackedStringArray = []
	var rooms: PackedStringArray = []
	var at: String = to
	while str(came[at][0]) != "":
		steps.append(str(came[at][1]))
		rooms.append(at)
		at = str(came[at][0])
	steps.reverse()
	rooms.reverse()
	return [steps, rooms]

static func short(steps: PackedStringArray) -> String:
	var parts: PackedStringArray = []
	var index: int = 0
	while index < steps.size():
		var run: int = 1
		while index + run < steps.size() and steps[index + run] == steps[index]:
			run += 1
		var letter: String = str(LETTERS.get(steps[index], steps[index]))
		parts.append(("%d%s" % [run, letter]) if run > 1 else letter)
		index += run
	return " ".join(parts)
