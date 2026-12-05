# tier: fast
extends "res://tests/test_support.gd"

# FIX.925 (ADR 0212): what an exit of the map is, one rule in both languages. MapCatalogue reads the made-up map
# tests/fixtures/parity/exit_rule.xml (one exit for each flag MMapper writes) through ExitRule, and every exit answers as
# tests/fixtures/parity/exit_rule.json says: the rows bake/exit_rule.py answers alike (tests/test_exit_rule.py).
#
#   ./run.sh --headless --script tests/exit_rule_smoke.gd

const FIXTURE: String = "res://tests/fixtures/parity/exit_rule.json"
const FOLDER: String = "res://tests/fixtures/parity/"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var doc: Dictionary = JsonFile.read(FIXTURE) as Dictionary
	var rows: Dictionary = doc.get("rows", {})
	check(not rows.is_empty(), "The fixture has rows")
	var map := MapCatalogue.new()
	check(map.load_xml(FOLDER + str(doc.get("map", ""))), map.error)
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
			if bool(row["exit"]):
				raw.append(ExitRule.EXIT)
			if not bool(row["door"]):   # a DOOR that is no door is taken off as the map is read (FIX.928)
				raw.erase(ExitRule.DOOR)
			check_eq(entry.has("map_door"), (row["flags"] as Array).has(ExitRule.DOOR) and not bool(row["door"]), "Whether %s's door was taken off" % key)
			check_eq(flags, raw, "The catalogue's flags of %s" % key)
			check_eq(ExitRule.is_exit(row["flags"] as Array), bool(row["exit"]), "ExitRule.is_exit() of %s's flags as written" % key)
			check_eq(MapPresentation.visible_exit(entry), bool(row["exit"]), "Whether %s is an exit" % key)
			check_eq(ExitRule.unlisted(flags), bool(row["unlisted"]), "Whether MUME's exits line leaves %s out" % key)
			var targets: Array = []
			for target: String in ExitRule.of_room(map.rooms, id, direction):
				targets.append(target)
			check_eq(targets, row["targets"] as Array, "The rooms %s leads to" % key)
			check_eq(ExitRule.door_face(map.rooms, id, direction), bool(row["door"]), "Whether %s is a door (FIX.928)" % key)
			check_eq(RoomWays.far_end(map, id, direction), str(row["far"]), "The one room %s pairs with (FIX.926)" % key)
	seen.sort()
	var keys: Array = rows.keys()
	keys.sort()
	check_eq(seen, keys, "Every row of the fixture is an exit of the map")
	corrections()
	print("Exit rule smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## FIX.927: the corrections table applied as the map is read (MapCatalogue.load_xml(), ExitRule.correct()), the fixture's rows doing what
## tests/fixtures/parity/exit_corrections.json's `after` says, as bake/exit_rule.py does (tests/test_exit_rule.py Corrections).
func corrections() -> void:
	var doc: Dictionary = JsonFile.read(FOLDER + "exit_corrections.json") as Dictionary
	var after: Dictionary = doc.get("after", {})
	var map := MapCatalogue.new()
	map.corrections_path = FOLDER + "exit_corrections.json"
	check(map.load_xml(FOLDER + str(doc.get("map", ""))), map.error)
	for face: Variant in after.get("dropped", []):
		var parts: PackedStringArray = str(face).split(":")
		check(not (map.rooms[parts[0]]["exits"] as Dictionary).has(parts[1]), "The correction drops %s" % face)
	for face: Variant in after.get("transfers", []):
		var parts: PackedStringArray = str(face).split(":")
		check(not (map.rooms[parts[0]]["exits"] as Dictionary).has(parts[1]) and ((map.rooms[parts[0]] as Dictionary).get("transfers", {}) as Dictionary).has(parts[1]),
			"The correction makes %s a transfer, no exit" % face)
	var doors: Dictionary = after.get("doors", {})
	for face: Variant in doors:
		var parts: PackedStringArray = str(face).split(":")
		check_eq(ExitRule.door_face(map.rooms, parts[0], parts[1]), bool(doors[face]), "Whether %s is a door with its correction" % face)
	check_eq(map.correction_reports.size(), int(after.get("reports", 0)), "The rows reported, not applied: %s" % [map.correction_reports])
	var plain := MapCatalogue.new()
	check(plain.load_xml(FOLDER + str(doc.get("map", ""))), plain.error)
	for face: Variant in doors:
		var parts: PackedStringArray = str(face).split(":")
		check(not ExitRule.door_face(plain.rooms, parts[0], parts[1]), "%s is no door without its correction" % face)

