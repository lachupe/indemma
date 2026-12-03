# tier: fast
extends "res://tests/test_support.gd"

# A room's masonry has one owner, MasonryRule.of() (FIX.803), on made-up rooms (no map):
#
# - the readings' masonry stands where the room states none; a stated masonry stands over the readings;
# - walls the room's own words say nobody cut win over any masonry laid over it;
# - a complex room wears the complex's masonry; a cut one (unfinished words, or a stated `hewn`) the people's cut rock;
# - a proven cave of a people who cut their stone is hewn (the user, 2026-12-02: "in BM likely hewn"), unless a hand states it
#   natural ("Manual overrides may correct that"); a cave of anyone else is the natural rock;
# - hewn rock is drawn in a kit made for cut rock where its builders (PlacePeople, given) have one (worked), else as the natural rock cut.
#
#   ./run.sh --headless --script tests/masonry_rule_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func of(merged: String, stated: String, room_materials: Variant, verdict: Dictionary = {}, complex: String = "",
		description: String = "", builders: String = "", said_builders: String = "") -> Dictionary:
	return MasonryRule.of(merged, stated, room_materials, room_materials, description, true, verdict, complex, builders, said_builders)

func run() -> void:
	check(of("worked", "", {"walls": "living_rock", "family": "natural"})["masonry"] == "natural", "The readings' masonry stands where the room states none")
	check(of("worked", "worked", {"walls": "living_rock", "family": "natural"})["masonry"] == "worked", "A stated masonry stands over the readings")
	var uncut: Dictionary = {"walls": "living_rock", "how": {"walls": "desc"}}
	check(of("hewn", "hewn", uncut, {}, "", "Rough walls of rock.")["masonry"] == "natural" and not of("hewn", "hewn", uncut)["hewn"],
		"Walls the words say nobody cut win over a stated hewn")
	var complex: Dictionary = {"wears": ComplexRule.COMPLEX}
	check(of("", "", null, complex, "dwarven")["masonry"] == ComplexRule.masonry_of("dwarven") and not of("", "", null, complex, "dwarven")["hewn"],
		"A complex room wears the complex's masonry")
	check(of("", "", null, {"wears": ComplexRule.COMPLEX, "cut": true}, "dwarven")["hewn"], "Unfinished work in a complex is its cut rock")
	check(of("hewn", "hewn", null, complex, "dwarven")["hewn"], "A stated hewn in a complex stays cut rock")
	var cave: Dictionary = {"wears": ComplexRule.NATURAL}
	var dwarven_cave: Dictionary = of("", "", null, cave, "dwarven")
	check(dwarven_cave["hewn"] and dwarven_cave["masonry"] == "natural" and str(dwarven_cave["cut_kit"]).is_empty(),
		"A proven cave of the dwarves is their cut rock, drawn as the natural rock cut (%s)" % dwarven_cave)
	check(of("natural", "natural", null, cave, "dwarven") == {"masonry": "natural", "hewn": false, "cut_kit": "", "stated": "natural"},
		"A hand's natural keeps a cave of the dwarves the mountain's own rock")
	check(not MasonryRule.cuts_caves("orcish", ""), "A cave of a people who leave the rock as found is not cut")
	var orc_cut: Dictionary = of("hewn", "hewn", null, {}, "", "", "orcish")
	check(orc_cut["hewn"] and orc_cut["masonry"] == "worked" and orc_cut["cut_kit"] == "orcish_hewn" and orc_cut["stated"] == "hewn",
		"Hewn rock of a people with a cut kit is that kit, family worked (%s)" % orc_cut)
	print("Masonry rule smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
