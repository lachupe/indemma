# tier: fast
extends "res://tests/test_support.gd"

# The way records (FIX.795): an end written by the way bake (WayRecords.encode()) reads back as the place the rules made, whatever it holds
# (a way over the ground's plan with its points, a deck ladder's reach, the way's words), its plain fields winning (the bake's Python stages
# move `at` there: a way seated in the cave's hollow); and the game reads only them: with the rules' mode off, RoomLayout.placed_ways() is
# the records.

var failed: bool = false

func run() -> void:
	var anchor: Dictionary = {"at": [1.25, -2.5, 0.4], "facing": 270.0, "size": [1.8, 5.0], "way": "stairs", "placed_by": "described",
		"way_origin": "words", "way_door": false, "reach": 3.4, "ground_route": PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 2, 3)]),
		"ground_way": {"piece": "steps", "a": Vector3(1, 2, 3), "profile": PackedVector3Array([Vector3(4, 5, 6)])}}
	var record: Dictionary = WayRecords.encode("down", anchor)
	check(record["at"] == [1.25, -2.5, 0.4] and is_equal_approx(float(record["facing"]), 270.0) and record["way"] == "stairs"
		and record["placed_by"] == "described" and bool(record["ground"]), "The plain fields: %s" % [record.keys()])
	var text: String = JSON.stringify(record)
	var back: Dictionary = WayRecords.decode(JSON.parse_string(text), "down")
	check(back["ground_route"] is PackedVector3Array and (back["ground_route"] as PackedVector3Array)[1] == Vector3(1, 2, 3),
		"A way over the ground's points come back as points")
	check((back["ground_way"] as Dictionary)["a"] == Vector3(1, 2, 3) and is_equal_approx(float(back["reach"]), 3.4) and back["way_origin"] == "words",
		"The rest of the place comes back as it was")
	var moved: Dictionary = JSON.parse_string(text)
	moved["at"] = [2.0, -1.0, 0.4]
	var seated: Dictionary = WayRecords.decode(moved, "down")
	check(seated["at"] == [2.0, -1.0, 0.4], "The record's own spot wins over the anchor's: %s" % [seated["at"]])
	moved["shell_cut"] = true
	check(WayShape.shell_cut(WayRecords.decode(moved, "down")) and not WayShape.shell_cut(back), "The cave shell's cut is read off the record")
	mouth_checks(anchor)
	check(not WayRules.rules_on(), "The game reads the records: the rules' mode is a bake step's alone")
	var made_up := MapCatalogue.new()
	check(not WayRules.records_apply(made_up), "A catalogue of made-up rooms is no map the bake saw: the rules stand its ways")
	made_up.set_meta(WayRecords.LAID_MAP, true)
	check(not WayRules.records_apply(made_up), "Laid out by the pipeline but not the map the records were baked from: still the rules'")
	end_test(1 if failed else 0)

func mouth_checks(anchor: Dictionary) -> void:
	for direction: String in ["up", "down"]:
		var plain: Dictionary = anchor.duplicate(true)
		plain.erase("ground_way")
		var made: Vector3 = WayShape.mouth(plain)
		var record: Dictionary = WayRecords.encode(direction, plain)
		var back: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(record)), direction)
		check(WayShape.mouth(back).distance_to(made) < 0.02, "%s: the record's arrow point is the way's own mouth: %s vs %s" % [direction, WayShape.mouth(back), made])
		var shifted: Dictionary = JSON.parse_string(JSON.stringify(record))
		shifted["arrow_off"] = [float(record["arrow_off"][0]) + 1.0, float(record["arrow_off"][1])]
		var moved: Vector3 = WayShape.in_room(direction, WayRecords.decode(shifted, direction), WayShape.mouth(WayRecords.decode(shifted, direction)))
		var was: Vector3 = WayShape.in_room(direction, back, WayShape.mouth(back))
		check(is_equal_approx(moved.x - was.x, 1.0) and absf(moved.z - was.z) < 0.02,
			"%s: an arrow the bake moved one unit east stands one unit east of where it was: %s" % [direction, moved - was])
