# tier: fast
extends "res://tests/test_support.gd"

# The keys of a front row the game reads (BuildingFront.ROW_KEYS) are the ones the registry lists for the record
# (docs/contracts/facts.json `building.front_row` `game_reads`), which tests/test_building_fronts.py holds the bake to write: a key the
# game starts reading goes into both, so the bake can never drop it unseen (the boathouse of 21446 E lost `on_water`, MAPEDIT.1122).

var failed: bool = false

func run() -> void:
	var text: String = FileAccess.get_file_as_string("res://docs/contracts/facts.json")
	var doc: Variant = JSON.parse_string(text)
	check(doc is Dictionary, "the registry reads")
	var listed: Array = []
	for row: Dictionary in ((doc as Dictionary).get("rows", []) as Array) if doc is Dictionary else []:
		if str(row.get("id", "")) == "building.front_row":
			listed = row.get("game_reads", [])
	var mine: Array = BuildingFront.ROW_KEYS.duplicate()
	mine.sort()
	listed.sort()
	check(mine == listed, "BuildingFront.ROW_KEYS %s is the registry's game_reads %s" % [mine, listed])
	end_test(1 if failed else 0)
