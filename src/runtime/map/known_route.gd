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
	var rooms: RoomTable = map.room_table
	var start: int = rooms.number_of(from)
	var goal: int = rooms.number_of(to)
	var came_from: PackedInt32Array = []
	came_from.resize(rooms.size())
	came_from.fill(RoomTable.NONE)
	var came_by: PackedByteArray = []
	came_by.resize(rooms.size())
	came_from[start] = start
	var reached: PackedInt32Array = [start]
	var searched: int = 0
	while searched < reached.size() and searched < MOST_ROOMS:
		var at: int = reached[searched]
		searched += 1
		var exits: Dictionary = map.exits_of(rooms.id_at(at))
		for way_number: int in ORDER.size():
			if not exits.has(ORDER[way_number]):
				continue
			var into: PackedInt32Array = rooms.leads_at(at, ORDER[way_number])
			if into.size() != 1 or came_from[into[0]] != RoomTable.NONE:
				continue
			var next: String = rooms.id_at(into[0])
			if not map.mapped(next) or BakedRooms.deathtrap(map, next):
				continue
			came_from[into[0]] = at
			came_by[into[0]] = way_number
			if into[0] == goal:
				return walk_back(rooms, came_from, came_by, goal)
			reached.append(into[0])
	return none

static func walk_back(table: RoomTable, came_from: PackedInt32Array, came_by: PackedByteArray, goal: int) -> Array[PackedStringArray]:
	var steps: PackedStringArray = []
	var rooms: PackedStringArray = []
	var at: int = goal
	while came_from[at] != at:
		steps.append(ORDER[came_by[at]])
		rooms.append(table.id_at(at))
		at = came_from[at]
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
