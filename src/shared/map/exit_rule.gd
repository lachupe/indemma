class_name ExitRule
extends RefCounted

## What an exit of the map is: the one owner (FIX.925, ADR 0212; docs/contracts/facts.json `exit.is_exit`). The map's reader
## (MapCatalogue.finish_exit()) asks is_exit() once per <exit> and writes the answer as the catalogue's EXIT flag, which every
## reader then asks through exit_of() (MapPresentation.visible_exit()) and targets(). bake/exit_rule.py is its mirror for the
## bake; tests/exit_rule_smoke.gd and tests/test_exit_rule.py hold both to tests/fixtures/parity/exit_rule.xml, a made-up map
## with one exit for each flag MMapper writes.
##
## An exit is every <exit> MMapper does not flag NO_EXIT (MMapper keeps EXIT inverted, as NO_EXIT). NO_MATCH is an exit like
## any other: MMapper sets it when MUME's exits line did not list a way it has mapped (a dark room, a stale exit, a way MUME
## keeps quiet), a mismatch hint, not "no exit" and not "concealed" (the exits audit's F3, Fable's review, 2026-12-05);
## unlisted() names the hint for the rules that read it. The rooms an exit leads to are its <to> rooms that are rooms of the
## map, in the file's order.
##
## A door is a rule of the two faces of one side (FIX.928, the user 2026-12-05: "This does not exits, unless a oneway, really"):
## door_face() is the one answer to "is this face's way a door"; the map's reader (MapCatalogue.load_xml()) asks it of every DOOR
## once the rooms are read (finish_doors()) and takes the door off a face that is none, so every reader of a DOOR flag (the edges'
## door_entry(), the side looks, the secrets of Discovery mode, the minimap, the tools) reads this rule. A way
## with a way back (two-way) is a door only where both faces flag DOOR; a way with none (one-way, a door to no room of the map)
## takes its door from its own face. A DOOR on one face of a two-way passage is a map inconsistency, not a door (6919 west, the
## Thorny Brush belt: 56 sides of the map). The way back is today's pairing: a room it leads to whose exit the opposite way
## leads here (FIX.926 will pair on the target the step takes).

## The catalogue's flag for an exit, written by finish_flags() and read by exit_of().
const EXIT: String = "EXIT"
## MMapper's inverted EXIT: the one flag that says "no exit".
const NO_EXIT: String = "NO_EXIT"
## MMapper's mismatch hint: the way is not in MUME's exits line. Still an exit.
const NO_MATCH: String = "NO_MATCH"
## MMapper's door flag of an exit: a door on that face, which door_face() weighs against the way back.
const DOOR: String = "DOOR"
## The way back of each direction (none for "unknown").
const BACK: Dictionary = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}

## Whether an exit with these flags, as the map file writes them, is an exit.
static func is_exit(raw_flags: Array) -> bool:
	return not raw_flags.has(NO_EXIT)

## The catalogue's flags of an exit read with `raw_flags`: NO_EXIT taken out, EXIT added to an exit. In place.
static func finish_flags(raw_flags: Array) -> void:
	if is_exit(raw_flags):
		raw_flags.append(EXIT)
	else:
		raw_flags.erase(NO_EXIT)

## Whether a catalogue exit entry ({"flags", "outgoing", ...}) is an exit.
static func exit_of(entry: Dictionary) -> bool:
	return (entry.get("flags", []) as Array).has(EXIT)

## Whether MUME's exits line leaves this exit out (MMapper's NO_MATCH): a hint, the exit stays an exit.
static func unlisted(flags: Array) -> bool:
	return flags.has(NO_MATCH)

## The rooms a catalogue exit entry leads to: none for no exit, else its targets in order that are keys of `rooms`.
static func targets(entry: Dictionary, rooms: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if not exit_of(entry):
		return result
	for target: Variant in entry.get("outgoing", []):
		if rooms.has(str(target)):
			result.append(str(target))
	return result

## The rooms exit `direction` of room `id` leads to (targets() of its entry): what MapCatalogue.targets() and MapLayout.targets() answered,
## asked of the owner itself. `rooms`: a catalogue's or a layout's rooms.
static func of_room(rooms: Dictionary, id: String, direction: String) -> Array[String]:
	var exits: Dictionary = (rooms[id] as Dictionary).get("exits", {})
	return targets(exits.get(direction, {}), rooms)

## Whether a side is a door from its two faces (FIX.928): `near_flags` and `far_flags` the faces' flags, `near_leads`/`far_leads`
## The one room exit `entry` of room `id` by `direction` leads to, of its targets (targets(), in the file's order): the first whose exit
## the opposite way leads back to `id` (its mirror), else the first (FIX.926: an exit to several rooms paired on its first target, 12 of
## the map's 62 such exits had their way back in another: 6919 up -> [6923, 119854], 119854 down -> 6919). "" where it leads to no room.
## `rooms` a catalogue's or a layout's rooms, read for the ways back. RoomWays.far_end() asks it of the catalogue's exits.
static func far(entry: Dictionary, id: String, direction: String, rooms: Dictionary) -> String:
	var found: Array[String] = targets(entry, rooms)
	if found.size() > 1:
		var back: String = str(BACK.get(direction, ""))
		for target: String in found:
			var way: Dictionary = ((rooms[target] as Dictionary).get("exits", {}) as Dictionary).get(back, {})
			if not back.is_empty() and id in targets(way, rooms):
				return target
	return found[0] if not found.is_empty() else ""

## whether that face's exit leads to the other room. Two-way: both faces flag DOOR. One-way: the face that leads.
static func side_door(near_flags: Array, near_leads: bool, far_flags: Array, far_leads: bool) -> bool:
	if near_leads and far_leads:
		return near_flags.has(DOOR) and far_flags.has(DOOR)
	if near_leads:
		return near_flags.has(DOOR)
	return far_leads and far_flags.has(DOOR)

## Whether room `id`'s exit `direction` is a door (side_door()): its own face flags DOOR and every way back (an exit the opposite
## way of a room it leads to, leading here) flags DOOR too; with no way back (one-way, or to no room of the map) its own DOOR.
## `rooms` is MapCatalogue.rooms ({id: {"exits": {direction: entry}}}).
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

## Takes the door off every exit of `rooms` (MapCatalogue.rooms, read whole) that door_face() calls none: its DOOR flag, its door
## flags and its name, which stay under "map_door" ({"door_flags", "door_name"}) for the tools that list the map's
## inconsistencies. Decided over the map as read, then changed. The number of faces changed.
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
		entry["map_door"] = {"door_flags": entry.get("door_flags", []), "door_name": entry.get("door_name", "")}
		entry["door_flags"] = []
		entry["door_name"] = ""
	return none.size()
