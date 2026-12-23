# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

func run() -> void:
	for said: String in ["on the walls", "walls", "around the walls", "hung on all the walls", "fastened to the stone walls"]:
		check_eq(PropArrangement.place_of(said, true)["kind"], "walls", "A stored place naming the walls answers walls: %s" % said)
	for said: String in ["on the west wall", "in a niche in the wall", "wall", "in the centre", "near the corners"]:
		var kind: String = str(PropArrangement.place_of(said)["kind"])
		check_eq(PropArrangement.place_of(said, true)["kind"], kind, "A stored place naming no walls answers as it did: %s" % said)
	check_eq(PropArrangement.place_of("in the centre", true)["kind"], "centre", "A stored place in the centre stays the centre")
	check_eq(PropArrangement.place_of("on the walls")["kind"], "", "A room's own words that only name the walls are no place by themselves")
	check_eq(PropArrangement.place_of("lining the walls", true)["kind"], "walls", "A place the rule already read stays walls")
	end_test(1 if failed else 0)
