# tier: fast
extends "res://tests/test_support.gd"

# One kind for a place (SpaceKind.of(), FIX.797 step 4): the rungs a space's icon is decided by, first that speaks wins -- a hand's
# icon, a hand's settlement family, a settlement noun in the name (over a house or a hut only), the rules' icon, the rooms' guess. A rule,
# not a map: synthetic rows, no map.
#
#   ./run.sh --headless --script tests/space_kind_smoke.gd

var failed: bool = false

## [hand line, found (rules') line, name, rooms' guess, icon, rung]
const TABLE: Array[Array] = [
	# a hand's icon wins over everything, its family too (the hand settles a disagreement; tools/place_by_hand.py lists it)
	[{"icon": "house", "family": "village"}, {"icon": "gate"}, "Centre of a Village", "gate", "house", "hand"],
	# a hand's village family draws the village where it says no icon (MAPEDIT.1116's Hidden Village, REQ-23's Farmyard)
	[{"family": "village"}, {}, "Hidden Village", "house", "village", "family"],
	[{"family": "village"}, {"icon": "house"}, "Jasper's Tavern", "house", "village", "family"],
	[{"family": "town"}, {}, "Market", "gate", "town", "family"],
	# the hand's layout families do not draw: a house family entered up a chimney stays the rules' shaft
	[{"family": "house"}, {"icon": "shaft"}, "Watchtower", "house", "shaft", "rule"],
	[{"family": "cave"}, {}, "Back Tunnel", "house", "house", "rooms"],
	[{"family": "legend"}, {}, "A Cosy Home", "house", "house", "rooms"],
	# a settlement noun in the name, over a house or a hut
	[{}, {"icon": "house"}, "In a Hidden Village", "house", "village", "words"],
	[{}, {"icon": "hut"}, "A Small Hamlet", "hut", "village", "words"],
	[{}, {}, "Inside a Long Ruined Village", "house", "village", "words"],
	# ... never over a shape of its own, and never by farm, row or homestead
	[{}, {"icon": "cave"}, "Goblin-town", "cave", "cave", "rule"],
	[{}, {"icon": "stair"}, "Stairs to the Village", "stair", "stair", "rule"],
	[{}, {"icon": "house"}, "Farm House", "house", "house", "rule"],
	[{}, {"icon": "house"}, "Fish Farm", "house", "house", "rule"],
	[{}, {"icon": "gate"}, "Path to the Bandit Camp", "gate", "gate", "rule"],
	# nothing said: the rules', else the rooms'
	[{}, {"icon": "tower"}, "Old Tower", "house", "tower", "rule"],
	[{}, {}, "Dusty Hall", "gate", "gate", "rooms"],
]

func run() -> void:
	for row: Array in TABLE:
		var got: Dictionary = SpaceKind.of(row[0], row[1], str(row[2]), str(row[3]))
		check(str(got["icon"]) == str(row[4]) and str(got["rung"]) == str(row[5]),
			"%s (hand %s, rules %s, rooms %s): %s by %s, wanted %s by %s" % [row[2], row[0], row[1], row[3], got["icon"], got["rung"], row[4], row[5]])
		check(str(got["by"]) in ["hand", "rule", "rooms"], "%s: icon_by %s is one MapLayout knows" % [row[2], got["by"]])
	check(not SpaceKind.agrees("village", "house") and not SpaceKind.agrees("village", "hut") and SpaceKind.agrees("village", "village")
		and SpaceKind.agrees("house", "cave") and SpaceKind.agrees("", "house") and SpaceKind.agrees("village", ""),
		"a settlement family disagrees with a house or a hut icon only")
	end_test(1 if failed else 0)

