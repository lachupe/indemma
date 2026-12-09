# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exits_of(ways: Dictionary) -> Dictionary:
	var exits: Dictionary = {}
	for direction: String in ways:
		exits[direction] = {"flags": ["EXIT"], "outgoing": [str(ways[direction])], "door_name": "", "door_flags": [], "fields": {}}
	return exits

func add_room(map: MapCatalogue, id: int, cell: Array, name: String, ways: Dictionary = {}, terrain: String = "FIELD") -> void:
	map.index_room({"room_id": str(id), "server_id": str(9000 + id), "name": name, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": [terrain], "description": ["A place."]}, "exits": exits_of(ways)})

func statement(id: String, kind: String, rooms: Array, storey: Variant) -> Dictionary:
	return {"id": id, "kind": kind, "rooms": rooms, "storey": storey, "reason": "said", "author": "the user", "made": "2026-10-23"}

func laid(map: MapCatalogue) -> MapLayout:
	LayoutSpaces.apply_spaces(map.layout, {})
	return map.layout

func dropped_of(decided: Dictionary) -> Dictionary:
	var rooms: Dictionary = {}
	for entry: Dictionary in decided["dropped"]:
		rooms[entry["room"]] = int(entry["was"])
	return rooms

func reason_of(decided: Dictionary, id: String) -> String:
	return str((decided["storeys"] as Dictionary).get(id, {}).get("reason", ""))

func run() -> void:
	check_reasons()
	check_squeeze()
	check_hand()
	end_test(1 if failed else 0)

func check_reasons() -> void:
	var map := MapCatalogue.new()
	add_room(map, 1, [0, 0, 0], "Foot of a Cliff", {"up": 2, "east": 3})
	add_room(map, 2, [0, 0, 1], "Tower Stair", {"down": 1})
	add_room(map, 3, [1, 0, 0], "A Tree", {"up": 4})
	add_room(map, 4, [2, 0, 1], "On a Flet", {"down": 3})
	add_room(map, 5, [5, 0, -1], "A Hollow")
	add_room(map, 10, [14, 0, 1], "Hideout", {"down": 11})
	add_room(map, 11, [15, 0, 0], "Field", {"up": 10})
	add_room(map, 12, [20, 0, 0], "Loft")
	add_room(map, 13, [20, 1, 0], "Field")
	add_room(map, 14, [21, 1, 1], "On a Platform")
	add_room(map, 15, [30, 0, -1], "Burrow", {"up": 18, "east": 16})
	add_room(map, 16, [31, 0, -1], "Burrow", {"west": 15, "south": 17})
	add_room(map, 17, [31, -1, -1], "Burrow", {"north": 16})
	add_room(map, 18, [30, 0, 0], "Mound", {"down": 15})
	add_room(map, 19, [40, 0, 1], "Pass", {"east": 20})
	add_room(map, 20, [41, 0, 1], "Pass", {"west": 19})
	add_room(map, 21, [50, 0, 1], "On a Flet", {"down": 23, "east": 22})
	add_room(map, 22, [51, 0, 1], "Platform Walk", {"west": 21})
	add_room(map, 23, [50, 1, 0], "A Tree", {"up": 21})
	add_room(map, 30, [70, 0, 0], "Mine", {}, "TUNNEL")
	add_room(map, 31, [70, 0, 1], "Woody Slope")
	var layout: MapLayout = laid(map)
	var given := StoreyRule.Given.new()
	given.keep = [{"room": "10", "reason": "decided", "origin": "decision"}]
	given.zero = [{"room": "31", "reason": "the land carries it"}]
	given.statements = [statement("HS.6", "above", ["12", "13"], true), statement("HS.7", "above", ["13", "12"], true).merged({"author": ""}, true)]
	var decided: Dictionary = StoreyRule.decide(layout, given)
	var storeys: Dictionary = decided["storeys"]
	var dropped: Dictionary = dropped_of(decided)
	check(reason_of(decided, "2") == "stacked:1" and str(storeys["2"]["origin"]) == "layout", "a way up to a room on the same spot is stacked: %s" % storeys.get("2"))
	check(reason_of(decided, "4") == "words:flet:name", "the upper end of a way up called a flet keeps its storey: %s" % storeys.get("4"))
	check(reason_of(decided, "10") == "decided:decided", "a room a decision keeps is kept: %s" % storeys.get("10"))
	check(reason_of(decided, "12") == "hand:HS.6" and int(storeys["12"]["storey"]) == 1 and int(storeys["12"]["was"]) == 0,
		"a hand statement with storey true lifts its room a storey over the other: %s" % storeys.get("12"))
	check(not storeys.has("13"), "a statement without its author lifts nothing")
	check(dropped.get("5") == -1 and dropped.get("14") == 1, "a room off storey 0 without a reason, and one with words but no way up to it, go to storey 0: %s" % dropped)
	check(reason_of(decided, "16") == "group:15" and reason_of(decided, "17") == "group:15", "rooms joined on one storey to a stacked room keep it with it: %s" % [storeys.get("16"), storeys.get("17")])
	check(dropped.get("19") == 1 and dropped.get("20") == 1, "a group with no member for a reason goes to storey 0 whole: %s" % dropped)
	check(reason_of(decided, "21").begins_with("words:") and dropped.get("22") == 1, "words hold their own room, not its group: %s" % storeys.get("22"))
	check(reason_of(decided, "31") == "rock:30", "a room over rock of its own cell stays over it, whatever a decision for storey 0 says: %s" % storeys.get("31"))
	check(StoreyRule.settle(layout, given) > 0, "the layout stands the rooms where the rule puts them")
	check(layout.cell_of("5") == Vector3i(5, 0, 0) and layout.cell_of("12") == Vector3i(20, 0, 1) and layout.cell_of("2") == Vector3i(0, 0, 1),
		"a dropped room on storey 0 with its x and y, a lifted one on its storey, a stacked one where it was")
	check(str(layout.moved("5").get("rule", "")) == "storeys", "and the layout says why the room was moved")
	check(layout.storey_rule == decided, "the layout keeps the decision for the bake's story")
	var again: Dictionary = StoreyRule.decide(layout, given)
	check((again["dropped"] as Array).is_empty() and (again["squeezed"] as Array).is_empty(), "a settled layout has no room left to drop: %s" % [again["dropped"]])

func check_squeeze() -> void:
	var map := MapCatalogue.new()
	add_room(map, 1, [60, 0, 0], "Field", {"east": 3})
	add_room(map, 2, [60, 0, 1], "Hollow", {"west": 4})
	add_room(map, 3, [61, 0, 0], "Field")
	add_room(map, 4, [59, 0, 0], "Field")
	add_room(map, 5, [70, 0, 0], "Field")
	add_room(map, 6, [70, 0, 1], "Hole", {"east": 7, "west": 8, "north": 9, "south": 10})
	add_room(map, 7, [71, 0, 0], "Field")
	add_room(map, 8, [69, 0, 0], "Field")
	add_room(map, 9, [70, 1, 0], "Field")
	add_room(map, 10, [70, -1, 0], "Field")
	var layout: MapLayout = laid(map)
	var given := StoreyRule.Given.new()
	var decided: Dictionary = StoreyRule.decide(layout, given)
	check((decided["squeezed"] as Array).size() == 2 and reason_of(decided, "6") == "occupied:5" and dropped_of(decided).keys() == ["2"],
		"a room dropped onto a held cell is halved with its occupant; one whose exits want both halves keeps its storey: %s" % decided)
	StoreyRule.settle(layout, given)
	check(layout.rect_of("2").is_equal_approx(Rect2(59.5, -0.5, 0.5, 1.0)) and layout.rect_of("1").is_equal_approx(Rect2(60.0, -0.5, 0.5, 1.0)),
		"the dropped room takes the half on the side of its exits, the occupant the other: %s %s" % [layout.rect_of("2"), layout.rect_of("1")])
	check(layout.cell_of("2").z == 0 and layout.cell_of("6").z == 1, "the halved room stands on storey 0, the kept one on its storey")
	var shared: Array = layout.rooms_at(MapLayout.WORLD, Vector3i(60, 0, 0))
	check("1" in shared and "2" in shared, "both halves are rooms of the cell: %s" % [shared])

func check_hand() -> void:
	var map := MapCatalogue.new()
	add_room(map, 1, [0, 0, 1], "A Field", {"down": 3, "east": 2})
	add_room(map, 2, [1, 0, 1], "A Field", {"west": 1})
	add_room(map, 3, [0, 0, 0], "A Field", {"up": 1})
	add_room(map, 4, [9, 0, 0], "A Field")
	add_room(map, 5, [12, 0, 2], "A Field")
	add_room(map, 6, [15, 0, 1], "A Field")
	var layout: MapLayout = laid(map)
	var given := StoreyRule.Given.new()
	given.statements = [statement("HS.1", "storey", ["2"], 0.0), statement("HS.2", "storey", ["4"], 2.0), statement("HS.3", "storey", ["5"], 0.0),
		statement("HS.4", "storey", ["6"], 1.0), statement("HS.5", "storey", ["3", "4"], 1.0), statement("HS.6", "storey", ["3"], true), statement("HS.7", "storey", ["99"], 1.0)]
	var decided: Dictionary = StoreyRule.decide(layout, given)
	var storeys: Dictionary = decided["storeys"]
	var dropped: Dictionary = dropped_of(decided)
	check(reason_of(decided, "1") == "stacked:3" and not storeys.has("2") and dropped.get("2") == 1, "the hand's storey 0 wins over the group of a stacked room: %s" % storeys.get("2"))
	check(int(storeys.get("4", {}).get("storey", 0)) == 2 and reason_of(decided, "4") == "hand:HS.2", "the stated storey wins over the layout's: %s" % storeys.get("4"))
	check(dropped.get("5") == 2 and not storeys.has("5"), "a room stated on storey 0 stands on the land")
	check(reason_of(decided, "6") == "hand:HS.4" and not dropped.has("6"), "a room with no other reason is kept on the stated storey")
	check(not storeys.has("3"), "a statement of two rooms, of no whole storey or of a room the map has not moves nothing")
