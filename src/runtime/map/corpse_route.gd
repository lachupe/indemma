class_name CorpseRoute
extends RefCounted

# The way back to where the character died (TODO G.14): the shortest walk over the map as the character knows it, from
# the room the body stands in to the corpse's room. Only through rooms the character has entered (MapCatalogue.mapped())
# and ways it knows (known_targets(), no secret not found), so Discovery mode shows nothing new; a way that leads to
# several rooms is not taken. Data only: the session says it in the room panel.

## At most this many rooms are searched; farther, there is no way to tell.
const MOST_ROOMS: int = 20000
const ORDER: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const LETTERS: Dictionary = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}

## The directions from `from` to `to`, in order; empty where they are one room, or no way is known.
static func way(map: MapCatalogue, from: String, to: String) -> PackedStringArray:
	if map == null or from == to or not map.rooms.has(from) or not map.rooms.has(to):
		return PackedStringArray()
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
			if into.size() != 1 or came.has(into[0]) or not map.mapped(into[0]):
				continue
			came[into[0]] = [at, direction]
			if into[0] == to:
				return walk_back(came, to)
			frontier.append(into[0])
	return PackedStringArray()

static func walk_back(came: Dictionary, to: String) -> PackedStringArray:
	var steps: PackedStringArray = []
	var at: String = to
	while str(came[at][0]) != "":
		steps.append(str(came[at][1]))
		at = str(came[at][0])
	steps.reverse()
	return steps

## A walk written short, as a player types it: "3e n 2w".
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
