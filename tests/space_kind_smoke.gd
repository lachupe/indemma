# tier: fast
extends "res://tests/test_support.gd"

# One kind for a place (SpaceKind.of(), FIX.797 step 4 and its follow-up): the rungs a space's icon is decided by, first that speaks wins --
# a legend's home, a hand's path, a hand's icon, a hand's settlement family, the rules' icon, the rooms' guess (a settlement noun in the
# name over a house or a hut), and a forest's way in over a rule's or the rooms' house, cave, door, gate or hut drawn as a portal. And the
# one name rule (named_over(), settlement_icon()) the rules ask too. A rule, not a map: synthetic rows, no map.
#
#   ./run.sh --headless --script tests/space_kind_smoke.gd

var failed: bool = false

## [hand line, found (rules') line, name, rooms' guess, the layout's place, icon, rung]
const TABLE: Array[Array] = [
	# a hand's icon wins over everything, its family too (the hand settles a disagreement; tools/place_by_hand.py lists it)
	[{"icon": "house", "family": "village"}, {"icon": "gate"}, "Centre of a Village", "gate", {}, "house", "hand"],
	# a hand's village family draws the village where it says no icon (MAPEDIT.1116's Hidden Village, REQ-23's Farmyard)
	[{"family": "village"}, {}, "Hidden Village", "house", {}, "village", "family"],
	[{"family": "village"}, {"icon": "house"}, "Jasper's Tavern", "house", {}, "village", "family"],
	[{"family": "town"}, {}, "Market", "gate", {}, "town", "family"],
	# the hand's layout families do not draw: a house family entered up a chimney stays the rules' shaft
	[{"family": "house"}, {"icon": "shaft"}, "Watchtower", "house", {}, "shaft", "rule"],
	[{"family": "cave"}, {}, "Back Tunnel", "house", {}, "house", "rooms"],
	[{"family": "legend"}, {}, "A Cosy Home", "house", {}, "house", "rooms"],
	# the rules' icon is theirs as stored: their name rule is inside it (SpaceRules.kind_of() asks named_over()), not corrected here
	[{}, {"icon": "house"}, "In a Hidden Village", "house", {}, "house", "rule"],
	[{}, {"icon": "village"}, "In a Hidden Village", "house", {}, "village", "rule"],
	# the rooms' guess with the same name rule: a settlement noun over a house or a hut
	[{}, {}, "Inside a Long Ruined Village", "house", {}, "village", "rooms"],
	[{}, {}, "A Small Hamlet", "hut", {}, "village", "rooms"],
	[{}, {}, "Goblin-town", "cave", {}, "cave", "rooms"],
	[{}, {}, "Farm House", "house", {}, "house", "rooms"],
	# nothing said: the rules', else the rooms'
	[{}, {"icon": "tower"}, "Old Tower", "house", {}, "tower", "rule"],
	[{}, {}, "Dusty Hall", "gate", {}, "gate", "rooms"],
	# a legend's home is its door whatever else is said; a hand's path its marker over a hand's icon
	[{"icon": "tower"}, {"icon": "house"}, "A Cosy Home", "house", {"legend": true}, "legend_home", "legend"],
	[{"icon": "house"}, {}, "Old Forest Path", "house", {"path": true}, "path", "path"],
	[{}, {}, "Path and Home", "house", {"path": true, "legend": true}, "legend_home", "legend"],
	# a forest's way in over a rule's or the rooms' house, cave, door, gate or hut, drawn as a portal (or not yet placed)
	[{}, {"icon": "cave"}, "Spider Lair", "cave", {"forest": true, "display": "portal"}, "thicket", "forest"],
	[{}, {}, "Decomposed Cottage", "house", {"forest": true}, "thicket", "forest"],
	[{}, {}, "Decomposed Cottage", "house", {"forest": true, "display": "miniature"}, "house", "rooms"],
	[{"icon": "house"}, {}, "Woodcutter's Hut", "house", {"forest": true}, "house", "hand"],
	[{}, {"icon": "tower"}, "Elf Tower", "house", {"forest": true}, "tower", "rule"],
	[{}, {"icon": "house", "kind": "barrow"}, "Old Mound", "house", {"forest": true, "said": "barrow"}, "house", "rule"],
	[{}, {}, "A Village in the Wood", "house", {"forest": true}, "village", "rooms"],
]

func run() -> void:
	for row: Array in TABLE:
		var got: Dictionary = SpaceKind.of(row[0], row[1], str(row[2]), str(row[3]), row[4])
		check(str(got["icon"]) == str(row[5]) and str(got["rung"]) == str(row[6]),
			"%s (hand %s, rules %s, rooms %s, place %s): %s by %s, wanted %s by %s" % [row[2], row[0], row[1], row[3], row[4], got["icon"], got["rung"], row[5], row[6]])
		check(str(got["by"]) in ["hand", "rule", "rooms"], "%s: icon_by %s is one MapLayout knows" % [row[2], got["by"]])
		check(str(got["under"]) == (str(row[3]) if (row[1] as Dictionary).is_empty() else str((row[1] as Dictionary)["icon"])) if str(got["rung"]) == "forest" else str(got["under"]).is_empty(),
			"%s: the forest's way in names the icon it replaced, and only it: %s" % [row[2], got])
	check(SpaceKind.of({}, {}, "X", "house", {"path": true})["kind"] == "path" and SpaceKind.of({}, {"kind": "keep"}, "X", "house", {"said": "keep"})["kind"] == "keep"
		and SpaceKind.of({}, {}, "X", "cave")["kind"] == "cave", "the kind: a path's path, the one said, else the icon")
	# One name rule for the rules and the layout: a house or a hut whose name says village or town; never a shape of its own, never farm,
	# row or homestead; and a gate the same, but a camp's.
	for row: Array in [["In a Hidden Village", "house", "village"], ["A Small Hamlet", "hut", "village"], ["Goblin-town", "cave", "cave"],
			["Stairs to the Village", "stair", "stair"], ["Farm House", "house", "house"], ["Fish Farm", "house", "house"], ["Bagshot Row", "house", "house"],
			["Old Town Hall", "house", "town"], ["Villages of the Shire", "hut", "village"]]:
		check(SpaceKind.named_over(str(row[0]), str(row[1])) == str(row[2]), "%s (%s) by its name: %s, wanted %s" % [row[0], row[1], SpaceKind.named_over(str(row[0]), str(row[1])), row[2]])
	var settings := RuleSettings.new()
	check(SpaceKind.settlement_icon("In a Small Village", 3, false, settings) == "village" and SpaceKind.settlement_icon("Town Gate", 3, false, settings) == "town"
		and SpaceKind.settlement_icon("Village Camp", 3, true, settings) == "gate" and SpaceKind.settlement_icon("Gates of a Ruined Farm", 3, false, settings) == "gate",
		"a gate's name says village or town by the same nouns, a camp keeps its gate")
	check(not SpaceKind.agrees("village", "house") and not SpaceKind.agrees("village", "hut") and SpaceKind.agrees("village", "village")
		and SpaceKind.agrees("house", "cave") and SpaceKind.agrees("", "house") and SpaceKind.agrees("village", ""),
		"a settlement family disagrees with a house or a hut icon only")
	check(SpaceKind.settlement_icon("Trail in the Camp", 34, true, settings) == "gate" and SpaceKind.settlement_icon("Small Street", 70, true, settings) == "town"
		and SpaceKind.settlement_icon("Homestead Road", 16, true, settings) == "village" and SpaceKind.settlement_icon("Hallway", 9, false, settings) == "gate",
		"A camp keeps its gate, a large place of streets is a town, a homestead a village, a hallway nothing of the kind")
	settlement_models()
	end_test(1 if failed else 0)

func settlement_models() -> void:
	for model: Array in [["town", TownModel.walled(16.0, 16.0, {}, "test")], ["village", TownModel.village(16.0, 16.0, {}, "test", true)]]:
		var labels: PackedStringArray = []
		for part: Array in model[1]:
			labels.append(str(part[2]))
		if model[0] == "town":
			check("Wall" in labels and "Houses" in labels and labels.size() >= 5, "A walled town has its wall, its houses and their roofs: %s" % labels)
		else:
			var holes: bool = ("HillTurf" in labels and "HillDoor" in labels) or Array(labels).any(func(label: String) -> bool: return label.begins_with("HillModel_"))
			check("Hedge" in labels and holes, "A Shire village has its hedge and its hobbit-holes: %s" % labels)

