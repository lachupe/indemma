class_name ExitRule
extends RefCounted
const LapSpy_exit_rule = preload("res://tools/lap_spy.gd")


const EXIT: String = "EXIT"
const NO_EXIT: String = "NO_EXIT"
const NO_MATCH: String = "NO_MATCH"
const DOOR: String = "DOOR"
const MAP_DOOR: String = "map_door"
const BACK: Dictionary = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}

static func is_exit(raw_flags: Array) -> bool:
	LapSpy_exit_rule.lap("exit_rule:13")
	return not raw_flags.has(NO_EXIT)

static func finish_flags(raw_flags: Array) -> void:
	LapSpy_exit_rule.lap("exit_rule:16")
	if is_exit(raw_flags):
		LapSpy_exit_rule.lap("exit_rule:17")
		raw_flags.append(EXIT)
	else:
		LapSpy_exit_rule.lap("exit_rule:19")
		raw_flags.erase(NO_EXIT)

static func exit_of(entry: Dictionary) -> bool:
	LapSpy_exit_rule.lap("exit_rule:22")
	return (entry.get("flags", []) as Array).has(EXIT)

static func unlisted(flags: Array) -> bool:
	LapSpy_exit_rule.lap("exit_rule:25")
	return flags.has(NO_MATCH)

static func far(rooms: RoomTable, found: Array[String], id: String, direction: String) -> String:
	LapSpy_exit_rule.lap("exit_rule:28")
	if found.size() > 1:
		LapSpy_exit_rule.lap("exit_rule:29")
		var back: String = str(BACK.get(direction, ""))
		LapSpy_exit_rule.lap("exit_rule:30")
		for target: String in found:
			LapSpy_exit_rule.lap("exit_rule:31")
			if not back.is_empty() and id in rooms.leads(target, back):
				LapSpy_exit_rule.lap("exit_rule:32")
				return target
	LapSpy_exit_rule.lap("exit_rule:33")
	return found[0] if not found.is_empty() else ""

static func side_door(near_flags: Array, near_leads: bool, far_flags: Array, far_leads: bool) -> bool:
	LapSpy_exit_rule.lap("exit_rule:36")
	if near_leads and far_leads:
		LapSpy_exit_rule.lap("exit_rule:37")
		return near_flags.has(DOOR) and far_flags.has(DOOR)
	LapSpy_exit_rule.lap("exit_rule:38")
	if near_leads:
		LapSpy_exit_rule.lap("exit_rule:39")
		return near_flags.has(DOOR)
	LapSpy_exit_rule.lap("exit_rule:40")
	return far_leads and far_flags.has(DOOR)

static func door_face(rooms: RoomTable, id: String, direction: String) -> bool:
	LapSpy_exit_rule.lap("exit_rule:43")
	var own: Dictionary = rooms.exit_of(id, direction)
	LapSpy_exit_rule.lap("exit_rule:44")
	if not exit_of(own) or not (own.get("flags", []) as Array).has(DOOR):
		LapSpy_exit_rule.lap("exit_rule:45")
		return false
	LapSpy_exit_rule.lap("exit_rule:46")
	if (own.get("fields", {}) as Dictionary).has("door_kept"):
		LapSpy_exit_rule.lap("exit_rule:47")
		return true
	LapSpy_exit_rule.lap("exit_rule:48")
	var back: String = str(BACK.get(direction, ""))
	LapSpy_exit_rule.lap("exit_rule:49")
	if back.is_empty():
		LapSpy_exit_rule.lap("exit_rule:50")
		return true
	LapSpy_exit_rule.lap("exit_rule:51")
	for target: String in rooms.leads(id, direction):
		LapSpy_exit_rule.lap("exit_rule:52")
		var way: Dictionary = rooms.exit_of(target, back)
		LapSpy_exit_rule.lap("exit_rule:53")
		if id in rooms.leads(target, back) and not side_door(own.get("flags", []), true, way.get("flags", []), true):
			LapSpy_exit_rule.lap("exit_rule:54")
			return false
	LapSpy_exit_rule.lap("exit_rule:55")
	return true

static func finish_doors(rooms: RoomTable) -> int:
	LapSpy_exit_rule.lap("exit_rule:58")
	var none: Array[Array] = []
	LapSpy_exit_rule.lap("exit_rule:59")
	for id: String in rooms.ids():
		LapSpy_exit_rule.lap("exit_rule:60")
		var exits: Dictionary = rooms.exits(id)
		LapSpy_exit_rule.lap("exit_rule:61")
		for direction: String in exits:
			LapSpy_exit_rule.lap("exit_rule:62")
			if ((exits[direction] as Dictionary).get("flags", []) as Array).has(DOOR) and not door_face(rooms, id, direction):
				LapSpy_exit_rule.lap("exit_rule:63")
				none.append([id, direction])
	LapSpy_exit_rule.lap("exit_rule:64")
	for face: Array in none:
		LapSpy_exit_rule.lap("exit_rule:65")
		var entry: Dictionary = rooms.exit_record(face[0], face[1])
		LapSpy_exit_rule.lap("exit_rule:66")
		(entry["flags"] as Array).erase(DOOR)
		LapSpy_exit_rule.lap("exit_rule:67")
		entry[MAP_DOOR] = true
		LapSpy_exit_rule.lap("exit_rule:68")
		rooms.set_exit(face[0], face[1], entry)
	LapSpy_exit_rule.lap("exit_rule:69")
	return none.size()

static func map_door(entry: Dictionary) -> bool:
	LapSpy_exit_rule.lap("exit_rule:72")
	return (entry.get("flags", []) as Array).has(DOOR) or bool(entry.get(MAP_DOOR, false))
