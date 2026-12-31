# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

static func hill(i: int, j: int) -> float:
	return 0.5 * float(i + 100) + 0.25 * float(j * j)

func room(id: String, terrain: String, position: Array, ways: Dictionary) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A plain place."], "sundeath": ["NO_SUNDEATH"], "loadflag": []}, "exits": {}}
	for direction: String in ways:
		entry["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [ways[direction]]}
	return entry

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "TUNNEL", [0, 0, 0], {"east": "2"}))
	catalogue.index_room(room("2", "FIELD", [1, 0, 0], {"west": "1"}))
	catalogue.index_room(room("3", "TUNNEL", [10, 0, 0], {}))
	catalogue.index_room(room("4", "FIELD", [11, 0, 0], {}))
	catalogue.room_table.set_exit("3", "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["4"]})
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	check(WayLand.world_beyond(catalogue, "3", "east").is_empty(), "an unfound hidden way has no land beyond it")
	check(WayLand.world_beyond(catalogue, "3", "north").is_empty(), "a side with no way has none")
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	check(WayLand.world_beyond(catalogue, "1", "east") == "2", "a known way into the world has the far room's land")

	var ground: GroundHeight = catalogue.layout.ground
	ground.land = GroundLand.of_sampler(hill)
	var way: Dictionary = {"mouth": Vector2(8.0, 0.0), "out": Vector2(1.0, 0.0), "half": 4.0, "floor": 3.0, "anchor": Vector2(200.0, -40.0),
		"turn": 0.0, "tones": [[Vector2(200.0, -40.0), Color.WHITE]], "rooms": []}
	for at: Vector2 in [Vector2(20.0, 0.0), Vector2(28.0, 9.0), Vector2(24.0, -11.0)]:
		var there: Vector2 = WayLand.world_point(way, at)
		var wanted: float = 3.0 - WayLand.SINK + ground.land_at_point(there.x, there.y) - ground.land_at_point(200.0, -40.0)
		check(is_equal_approx(WayLand.height_at(way, ground, at, 0.5), wanted), "the piece has the world's heights at %s" % at)
	check(is_equal_approx(WayLand.height_at(way, ground, Vector2(8.0, 2.0), 0.2), 3.0 - WayLand.SINK), "it starts at the floor of the mouth")
	var nearest: float = INF
	var furthest: float = 0.0
	var turns: int = 0
	var last: Array[float] = []
	for step: int in range(41):
		var reach: float = WayLand.reach_of(way, lerpf(-WayLand.SPREAD, WayLand.SPREAD, step / 40.0), 7)
		nearest = minf(nearest, reach)
		furthest = maxf(furthest, reach)
		if last.size() == 2 and (last[1] - last[0]) * (reach - last[1]) < 0.0:
			turns += 1
		last.append(reach)
		if last.size() > 2:
			last.pop_front()
	check(furthest > nearest * 1.3 and turns >= 3, "the outline wanders: no square and no straight edge")
	check(not WayLand.covers([way], Vector2(0.0, 0.0), 7) and WayLand.covers([way], Vector2(24.0, 0.0), 7), "the old ground gives way only in front of the mouth")
	print("Way land smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
