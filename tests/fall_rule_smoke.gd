# tier: fast
extends "res://tests/test_support.gd"

# The falls' rule (FEAT.91 packages 5 and 20; the user, 2026-10-23: "also add deathtraps. they usually are also falls"), synthetic,
# no map: SpaceRulesMap.death_kind() sorts a deathtrap by its words, fire first, then water, then a fall, else "other"; only a fall
# is drawn as a drop (the room stepping in drops at its edge, bake/side_plan/side_facts.py death_facts(); a canyon's cell where one runs; bake_facts_step.py ships `fall_cells`, and
# tests/test_falls.py holds what the bake makes of them). The words are the map's own (the Canyon 6587, Redhorn 15272, the Red
# Eye 38168, a waterfall 7136), one sentence each.
#
#   ./run.sh --headless --script tests/fall_rule_smoke.gd

var failed: bool = false

func run() -> void:
	var cases: Dictionary = {
		"Canyon . En route to the ground far below, your mind leaves your body": "fall",
		"At the Bottom of the Cliff . Oops, your grip on the cliff wall has loosened and you are unable to hold on": "fall",
		"Abrupt Ending . A A A A H H H H *splat* You have just come to an abrupt ending.": "fall",
		"Impassable Mountain . you are unable to maintain your position on this peak and topple down the west side": "fall",
		"In the Heart of the Red Eye . Flames and molten rock swirl around you, as you plunge toward the centre": "fire",
		"Roaring Waterfall . Swept out into midair by the waterfall, you plunge downwards at increasing speed": "water",
		"Deadly Mud . The mud has a deadly drag downwards": "water",
		"End of the Corridor . This corridor has collapsed. A pool of blood seeps out from the pile of rocks": "other",
		"": "other",
	}
	for words: String in cases:
		check_eq(SpaceRulesMap.death_kind(words), cases[words], "death_kind of \"%s\"" % words.left(40))
	check(SpaceRulesMap.DEATH_KINDS == ["fire", "water", "fall", "other"], "the kinds in the order they are tried")
	if not failed:
		print("PASS: the falls' rule: a deathtrap's words sort it, fire and water before a fall")
	end_test(1 if failed else 0)
