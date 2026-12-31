# tier: fast
extends "res://tests/test_support.gd"

const SPACE := &"made_up_village"

func run() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(1, 0, 0), "exits": {"west": "2"}},
		"2": {"cell": Vector3i(0, 0, 0), "exits": {"east": "1"}}})
	var held := WayRecords.new()
	held.side_rows = {"1:west|2:east": {"states": ["open", "closed"], "faces": {
		"a": {"room": "1", "dir": "west", "secret": true, "covered": true},
		"b": {"room": "2", "dir": "east", "secret": true, "covered": true}}}}
	map.set_meta(WayRecords.HELD, held)
	map.layout = MapLayout.new(map)
	map.layout.doors.front_ways[SPACE] = {"room": "3", "dir": "north"}
	map.layout.doors.portals[SPACE] = [{"room": "1", "dir": "west"}]
	var policy := DiscoveryPolicy.of(map)
	policy.enabled = true
	var row := {"sides": "pieces", "pieces": [
		{"piece": "rustic_fence_rail", "at": [0.0, -6.25], "turn": 0, "size": [12.5, 0.8, 0.3], "edge": true},
		{"piece": "rustic_fence_rail", "at": [6.25, 0.0], "turn": 90, "size": [12.5, 0.8, 0.3], "edge": true},
		{"piece": "rustic_fence_rail", "at": [0.0, 6.25], "turn": 0, "size": [12.5, 0.8, 0.3], "edge": true},
		{"piece": "rustic_fence_rail", "at": [-6.25, 0.0], "turn": 90, "size": [12.5, 0.8, 0.3], "edge": true}]}
	check_eq(OutsideGate.found(map, SPACE, row), 0, "Before the find no side opens")
	check(not OutsideGate.replaces(map, SPACE, "1", "west"), "Before the find the way's own stand is left")
	policy.learn("1", "west")
	var mask: int = OutsideGate.found(map, SPACE, row)
	check_eq(mask, 1 << 3, "The way found opens the side it comes in on")
	var made: Array = OutsideGate.opened(row, mask)["pieces"]
	check_eq((row["pieces"] as Array).size(), 4, "The row read is not changed")
	var gates: Array = made.filter(func(piece: Dictionary) -> bool: return str(piece["piece"]).contains(OutsideGate.GATE_NAME))
	check_eq(gates.size(), 1, "One gate is set")
	var at: Vector2 = OutsideGate.at_of(gates[0])
	var wide: float = OutsideGate.size_of(gates[0]).x
	check(at.is_equal_approx(Vector2(-6.25, 0.0)), "The gate stands in the west edge: %s" % at)
	for piece: Dictionary in made:
		if bool(piece.get("edge", false)) and OutsideGate.side_of(piece) == 3:
			check(absf(OutsideGate.at_of(piece).y - at.y) >= (OutsideGate.size_of(piece).x + wide) * 0.5 - 0.01, "No fence stands in the gate")
	check_eq(made.filter(func(piece: Dictionary) -> bool: return bool(piece.get("edge", false))).size(), 5, "The west run is cut in two")
	check_eq((OutsideGate.opened(OutsideGate.opened(row, mask), mask)["pieces"] as Array).size(), made.size(), "No second gate is set")
