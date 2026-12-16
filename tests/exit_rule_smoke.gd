# tier: fast
extends "res://tests/test_support.gd"


const FIXTURE: String = "res://tests/fixtures/parity/exit_rule.json"
const FOLDER: String = "res://tests/fixtures/parity/"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var doc: Dictionary = JsonFile.read(FIXTURE) as Dictionary
	var rows: Dictionary = doc.get("rows", {})
	check(not rows.is_empty(), "The fixture has rows")
	var map := MapCatalogue.new()
	check(map.load_map(FOLDER + str(doc.get("map", ""))), map.error)
	if not map.error.is_empty():
		end_test(1)
		return
	var seen: Array = []
	for id: String in map.rooms:
		var exits: Dictionary = map.rooms[id]["exits"]
		for direction: String in exits:
			var key: String = id + ":" + direction
			seen.append(key)
			check(rows.has(key), "The exit %s is a row of the fixture" % key)
			if not rows.has(key):
				continue
			var row: Dictionary = rows[key]
			var entry: Dictionary = exits[direction]
			var flags: Array = entry.get("flags", [])
			var raw: Array = (row["flags"] as Array).filter(func(flag: Variant) -> bool: return str(flag) != ExitRule.NO_EXIT)
			if not bool(row["door"]):
				raw.erase(ExitRule.DOOR)
			if bool(row["exit"]):
				raw.append(ExitRule.EXIT)
			check_eq(flags, raw, "The catalogue's flags of %s" % key)
			check_eq(flags.has(ExitRule.DOOR), bool(row["door"]), "Whether the catalogue holds %s as a door (FIX.928)" % key)
			check_eq(ExitRule.map_door(entry), (row["flags"] as Array).has(ExitRule.DOOR), "Whether %s is still a door for MUME's words (FIX.928)" % key)
			if not bool(row["door"]) and (row["flags"] as Array).has(ExitRule.DOOR):
				check(bool(entry.get(ExitRule.MAP_DOOR, false)), "A door that is none is marked map_door: %s" % key)
			check_eq(ExitRule.is_exit(row["flags"] as Array), bool(row["exit"]), "ExitRule.is_exit() of %s's flags as written" % key)
			check_eq(MapPresentation.visible_exit(entry), bool(row["exit"]), "Whether %s is an exit" % key)
			check_eq(ExitRule.unlisted(flags), bool(row["unlisted"]), "Whether MUME's exits line leaves %s out" % key)
			var targets: Array = []
			for target: String in ExitRule.of_room(map.rooms, id, direction):
				targets.append(target)
			check_eq(targets, row["targets"] as Array, "The rooms %s leads to" % key)
			check_eq(RoomWays.far_end(map, id, direction), str(row["far"]), "The one room %s pairs with (FIX.926)" % key)
	check(MapDoorWord.offered(map, "5", "west", DiscoveryOptions.DOOR_NAMES_FOUND), "5 west draws no door but the word helper still offers it (FIX.928)")
	check(not DiscoveryPolicy.secret_of(map, "5", "west"), "5 west, a hidden door on one face of a two-way side, is no secret (FIX.928)")
	check(not DiscoveryPolicy.secret_of(map, "5", "up"), "5 up is no secret (FIX.928)")
	seen.sort()
	var keys: Array = rows.keys()
	keys.sort()
	check_eq(seen, keys, "Every row of the fixture is an exit of the map")
	print("Exit rule smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
