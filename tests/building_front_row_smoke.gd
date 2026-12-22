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
	# FIX.797 slice 2: a way's piece stands as tall as the bake drew it near (the row's `tall`), not its catalogue height; a picked
	# model's row (`model`) keeps its own height key
	var shown: Dictionary = BuildingFront.shown_of({}, {"width": 10.5, "depth": 8.2, "tall": 8.1})
	check(is_equal_approx(float(shown.get(PortalIcon.ENTRANCE_TALL, 0.0)), 8.1), "the row's tall reaches the way's piece: %s" % [shown])
	check(not BuildingFront.shown_of({}, {"width": 10.5, "depth": 8.2}).has(PortalIcon.ENTRANCE_TALL), "no tall, the piece's own")
	check(is_equal_approx(BuildingFront.rise_of({"rise": 2.6377}), 2.6377), "the row's rise reaches the model")
	check(is_zero_approx(BuildingFront.rise_of({"width": 10.5})), "no rise, the floor of the room it is entered from")
	end_test(1 if failed else 0)
