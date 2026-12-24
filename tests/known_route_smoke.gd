# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func add_exit(map: MapCatalogue, from: String, direction: String, to: String, flags: Array = ["EXIT"],
		door_flags: Array = [], door_name: String = "") -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": door_flags, "door_name": door_name,
		"outgoing": [to]})

func small_map(overlay: MapOverlay) -> MapCatalogue:
	var map := MapCatalogue.new()
	var places: Dictionary = {"1": [0, 0], "2": [1, 0], "3": [2, 0], "4": [3, 0], "5": [0, 1], "6": [3, 1]}
	for id: String in places:
		var fields: Dictionary = {"terrain": ["CAVERN"]}
		if id == "5":
			fields["loadflag"] = ["DEATHTRAP"]
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
			"description": "A plain chamber numbered " + id + ".", "map_position_enu": [places[id][0], places[id][1], 0],
			"fields": fields, "exits": {}})
	for pair: Array in [["1", "east", "2"], ["2", "west", "1"], ["3", "east", "4"], ["4", "west", "3"],
			["1", "north", "5"], ["5", "south", "1"], ["5", "east", "6"], ["6", "west", "5"], ["6", "south", "4"],
			["4", "north", "6"]]:
		add_exit(map, pair[0], pair[1], pair[2])
	add_exit(map, "2", "east", "3", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	add_exit(map, "3", "west", "2", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	return map

func run() -> void:
	var overlay := MapOverlay.new()
	var map: MapCatalogue = small_map(overlay)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "2", "3", "4", "5", "6"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	check(BakedRooms.deathtrap(map, "5"), "room 5 is a deathtrap")
	check(KnownRoute.way(map, "1", "4").is_empty(), "no way through a secret not found, nor through a deathtrap")
	check(KnownRoute.way(map, "1", "5").is_empty(), "no way into a deathtrap")
	knowledge.record_secret(map, "2", "east", "observed-open")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	var found: Array[PackedStringArray] = KnownRoute.walk(map, "1", "4")
	check_eq(found[0], PackedStringArray(["east", "east", "east"]), "a secret found is a way, and the deathtrap's shortcut is never taken")
	check_eq(found[1], PackedStringArray(["2", "3", "4"]), "the rooms the walk comes through")
	var unvisited := ProfileKnowledge.new()
	unvisited.persist = false
	for id: String in ["1", "2"]:
		unvisited.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, unvisited.data, true)
	check(KnownRoute.way(map, "1", "2").size() == 1 and KnownRoute.way(map, "1", "4").is_empty(), "only rooms entered are walked to")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	check_eq(KnownRoute.way(map, "1", "4"), PackedStringArray(["east", "east", "east"]), "with Discovery off every secret is known")

	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	var walk := RouteWalk.new()
	check(not walk.stop("nothing"), "stopping no walk is no stop")
	check(walk.plan(map, "1", "4") and walk.next() == "east" and walk.goal == "4", "a walk planned starts with its first step")
	check_eq(walk.arrived("2"), RouteWalk.GOING, "arriving on the way goes on")
	check_eq(walk.next(), "east", "with the next step")
	check_eq(walk.arrived("1"), RouteWalk.AWAY, "arriving anywhere else stops it")
	check(not walk.active() and walk.stopped == RouteWalk.AWAY, "stopped, and says why")
	check(walk.plan(map, "1", "4"), "planned again")
	check(walk.stop("Escape") and not walk.active() and walk.stopped == "Escape", "a stop ends it")
	check(walk.plan(map, "1", "4"), "planned once more")
	check(walk.arrived("2") == RouteWalk.GOING and walk.arrived("3") == RouteWalk.GOING and walk.arrived("4") == RouteWalk.ARRIVED,
		"three rooms walked, one arrival each")
	check(not walk.active() and walk.goal.is_empty(), "and done")
	check(not walk.plan(map, "1", "1"), "no walk to where it stands")
	end_test(1 if failed else 0)
