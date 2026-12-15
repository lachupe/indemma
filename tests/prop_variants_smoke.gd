# tier: fast
extends "res://tests/test_support.gd"

# The choice among a piece's `any` models by the item's culture and state (PropLooks.matching_models(), any_piece()), a rule
# contract on made-up lists, no map: an entry may be a name or {"piece", "culture": [...], "state": [...]}; a tag it lacks matches
# anything; where a tagged entry suits the item the tagged ones that suit are all there is; a list with no tagged entry is
# chosen exactly as before the tags existed, whatever culture and state the item carries.
#
#   ./run.sh --headless --script tests/prop_variants_smoke.gd

var failed: bool = false

func run() -> void:
	var plain: Array = ["a", "b", "c"]
	for culture: String in ["", "dwarven", "elven"]:
		for state: String in ["", "ruined", "whole"]:
			check_eq(PropLooks.matching_models(plain, culture, state), plain, "An untagged list is kept whole (%s, %s)" % [culture, state])
	var mixed: Array = ["tower", {"piece": "tower_ruin", "state": ["ruined", "broken"]}, {"piece": "tower_dwarf", "culture": ["dwarven"]},
		{"piece": "tower_dwarf_ruin", "culture": ["dwarven"], "state": ["ruined"]}]
	check_eq(PropLooks.matching_models(mixed), ["tower"], "An item that says nothing gets the untagged entries (it is whole)")
	check_eq(PropLooks.matching_models(mixed, "elven", "whole"), ["tower"], "A culture no entry is tagged for gets the untagged entries")
	check_eq(PropLooks.matching_models(mixed, "elven", "ruined"), ["tower_ruin"], "A ruined item prefers the ruin to the standing tower")
	check_eq(PropLooks.matching_models(mixed, "dwarven", "whole"), ["tower_dwarf"], "A dwarven item prefers the dwarven one")
	check_eq(PropLooks.matching_models(mixed, "dwarven", "ruined"), ["tower_ruin", "tower_dwarf", "tower_dwarf_ruin"],
		"Every tagged entry that suits stays, the hash picks among them")
	check_eq(PropLooks.matching_models(mixed, "", "broken"), ["tower_ruin"], "An item of unknown culture gets no culture-tagged entry")
	check_eq(PropLooks.model_name({"piece": "x", "state": ["ruined"]}), "x", "A tagged entry names its piece")
	check_eq(PropLooks.model_name("y"), "y", "A plain entry is its name")
	for state: String in PropNames.unlit_states():
		check_eq(PropLooks.unlit(str(state)), true, "A %s prop draws no fire" % state)
	for state: String in ["", "whole", "worn"]:
		check_eq(PropLooks.unlit(state), false, "A prop of state '%s' keeps its fire" % state)
	# The same picks as before for lists without tags: a pick by the hash over the names that are pieces.
	var names: Array[String] = []
	for name: Variant in NatureKit.imported_pieces():
		if NatureKit.has(str(name)) and names.size() < 4:
			names.append(str(name))
	if names.size() < 2:
		skip("fewer than two installed pieces here")
		end_test(0)
		return
	for i: int in range(60):
		var seed: String = "room%d|(0, 0, 0)|%d" % [i, i % 3]
		var old: String = names[absi(seed.hash()) % names.size()]
		check_eq(PropLooks.any_piece(names, seed), old, "An untagged list picks as it always did (%s)" % seed)
		check_eq(PropLooks.any_piece(names, seed, [], "dwarven", "ruined"), old, "Culture and state change nothing of an untagged list (%s)" % seed)
	var tagged: Array = [names[0], {"piece": names[1], "state": ["ruined"]}]
	check_eq(PropLooks.any_piece(tagged, "r|s|0", [], "", "ruined"), names[1], "A ruined item draws the ruined model")
	check_eq(PropLooks.any_piece(tagged, "r|s|0", [], "", ""), names[0], "A whole item draws the untagged one")
	end_test(1 if failed else 0)
