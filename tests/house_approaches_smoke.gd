# tier: fast
extends "res://tests/test_support.gd"

const HOME_WAY: String = "home:east|lane:west"
const SHOP_WAY: String = "lane:east|shop:west"
const BARN_WAY: String = "barn:east|loft:west"
const PLACES: Dictionary[String, Vector2i] = {"home": Vector2i(0, 0), "lane": Vector2i(1, 0), "shop": Vector2i(2, 0), "attic": Vector2i(1, 1),
	"cellar": Vector2i(5, 0), "vault": Vector2i(6, 0), "barn": Vector2i(9, 0), "loft": Vector2i(10, 0)}
const SECRETS: Array[Array] = [["home", "east", "lane"], ["lane", "west", "home"], ["lane", "east", "shop"], ["shop", "west", "lane"],
	["lane", "north", "attic"], ["attic", "south", "lane"], ["cellar", "east", "vault"], ["vault", "west", "cellar"], ["barn", "east", "loft"], ["loft", "west", "barn"]]
const HOME_FLOOR: float = 1.5
const SHOP_FLOOR: float = 0.5
const RAMP_GAP: float = 2.0

var failed: bool = false
var shut: Dictionary[String, bool] = {}

func _initialize() -> void:
	run.call_deferred()

func way_row(from: String, dir: String, to: String, back: String) -> Dictionary:
	return {"key": "%s:%s|%s:%s" % [from, dir, to, back], "kind": "door", "faces": {
		"a": {"room": from, "far": to, "frame": "", "dir": dir, "exit": true, "secret": true, "covered": true},
		"b": {"room": to, "far": from, "frame": "", "dir": back, "exit": true, "secret": true, "covered": true}}}

func ramped(side: String) -> PackedFloat32Array:
	var relief := PackedFloat32Array()
	relief.resize(ReliefMaths.LIFT_AT + 10)
	relief.append_array(ramp_row(side))
	return relief

func ramp_row(side: String) -> PackedFloat32Array:
	return PackedFloat32Array([float(Grid.SIDES.find(side)) + ReliefMaths.STRAIGHT_CODE + ReliefMaths.RAMP_CODE, -8.0, 8.0, RAMP_GAP, 0.0, 0.0])

func hill() -> PackedFloat32Array:
	return PackedFloat32Array([16.0, 0.0, 2.0, 0.0, 1.5, 2.0, 1.0, 0.0, 1.5, 1.5, 0.0, 0.0])

func lane_of(hilly: bool, lifts: Dictionary = {}) -> Dictionary:
	var found := ramped("north")
	for slot: int in lifts:
		found[slot] = lifts[slot]
	var lane: Dictionary = {"f": 0.0, "hr": found}
	if hilly:
		lane["rl"] = hill()
	return lane

func town(lane: Dictionary = lane_of(false)) -> MapCatalogue:
	var map := MapCatalogue.new()
	var ways: Dictionary[String, Dictionary] = {}
	var doors: Dictionary = {}
	for way: Array in SECRETS:
		if not ways.has(way[0]):
			ways[way[0]] = {}
		ways[way[0]][way[1]] = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "", "outgoing": [way[2]]}
		doors["%s:%s" % [way[0], way[1]]] = {"secret": true, "seamless": false, "delayed": false, "label": ""}
	var skies: Dictionary = {}
	for id: String in PLACES:
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [PLACES[id].x, PLACES[id].y, 0],
			"fields": {"terrain": ["CITY"]}, "exits": ways[id]})
		skies[id] = {"sky": BakedRooms.OPEN}
	BakedFixture.room_rows(map, skies)
	map.layout.take_grounds({"home": {"f": 0.0}, "lane": lane, "shop": {"f": 0.0}, "attic": {"f": 0.0},
		"cellar": {"f": 0.0, "hr": ramped("east")}, "vault": {"f": 0.0}, "barn": {"f": 0.0, "hr": ramped("east")}, "loft": {"f": 0.0}})
	BakedFixture.edge_rows(map, {"exit_doors": doors})
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {HOME_WAY: way_row("home", "east", "lane", "west"), SHOP_WAY: way_row("lane", "east", "shop", "west"), BARN_WAY: way_row("barn", "east", "loft", "west")}
	map.set_meta(&"way_records", file)
	stand_houses(map, {"home": Vector2(HOME_FLOOR, 4.6), "shop": Vector2(SHOP_FLOOR, 4.6)})
	return map

func stand_houses(map: MapCatalogue, sockets: Dictionary) -> void:
	map.derived_set(BuildingIndex.PLANS, &"current", {"sockets": sockets})
	map.layout.ground.building_sockets = sockets

func kept_from(map: MapCatalogue, row: Dictionary, _room: String) -> bool:
	return map.side_concealed(row) or shut.has(str(row["key"]))

func index_of(map: MapCatalogue) -> BuildingIndex:
	var index := BuildingIndex.new()
	index.catalogue = map
	index.kept_from = kept_from
	index.revealed_since = DiscoveryPolicy.revealed_since
	return index

func same_as_whole(what: String, index: BuildingIndex, rooms: Array[String]) -> Dictionary:
	var map := index.catalogue
	index_of(map).renew_approaches()
	var whole := map.layout.ground.building_approaches
	index.renew_approaches()
	var kept := map.layout.ground.building_approaches
	check(kept == whole, "%s: the kept approaches are those of a full rebuild, not %s against %s" % [what, kept, whole])
	var raised: Array = kept.keys()
	raised.sort()
	check(raised == rooms, "%s: the raised rooms are %s, not %s" % [what, rooms, raised])
	return kept

func lifted(what: String, relief: PackedFloat32Array, home: float, shop: float, ramps: int) -> void:
	var west := ReliefMaths.LIFT_AT + 1 + Grid.SIDES.find("west")
	var east := ReliefMaths.LIFT_AT + 1 + Grid.SIDES.find("east")
	check(is_equal_approx(relief[west], home) and is_equal_approx(relief[east], shop), "%s: the lane rises to %.1f and %.1f, not %.1f and %.1f" % [what, home, shop, relief[west], relief[east]])
	var bare := ReliefMaths.LIFT_AT + (10 if ramps > 0 else 9)
	check(relief.size() == bare + 6 * ramps, "%s: the lane has %d found ramps" % [what, ramps])

func run() -> void:
	one_after_another()
	at_once()
	taken_away()
	other_profile()
	no_policy_yet()
	other_policy()
	no_source()
	other_houses()
	hill_and_house()
	ramp_and_house()
	hill_and_ramp()
	plans_kept()
	end_test(1 if failed else 0)

func plans_kept() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	check(not index.stands_on(map), "plans never worked out stand on nothing")
	index.configure(map)
	check(index.stands_on(map), "plans worked out stand on their map")
	policy.learn("home", "east")
	policy.configure(map, {}, false)
	check(index.stands_on(map), "what is discovered changes no house plan")
	map.layout.version += 1
	check(not index.stands_on(map), "a layout changed wants its plans again")
	index.configure(map)
	map.layout.surface_version += 1
	check(not index.stands_on(map), "so does land changed under the houses")
	index.configure(map)
	index_of(map).configure(map)
	check(not index.stands_on(map), "and plans another index worked out for the map")
	check(not index.stands_on(town()), "another map has its own plans")

func one_after_another() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	same_as_whole("nothing found", index, [])
	policy.learn("home", "east")
	lifted("one house", same_as_whole("one house", index, ["lane"]).get("lane", ramped("east")), HOME_FLOOR, 0.0, 0)
	var before := map.layout.ground.building_approaches
	check(not policy.learn("home", "east"), "a way is learnt once")
	index.renew_approaches()
	check(is_same(before, map.layout.ground.building_approaches), "without a change the approaches stay the same table")
	policy.learn("shop", "west")
	lifted("both houses", same_as_whole("both houses", index, ["lane"]).get("lane", ramped("east")), HOME_FLOOR, SHOP_FLOOR, 0)
	check(before["lane"] != map.layout.ground.building_approaches["lane"], "a table handed out before keeps its floors")
	policy.learn("lane", "north")
	same_as_whole("the lane's side of its ramp", index, ["lane"])
	policy.learn("attic", "south")
	lifted("both sides of the lane's ramp", same_as_whole("both sides of the lane's ramp", index, ["lane"]).get("lane", ramped("east")), HOME_FLOOR, SHOP_FLOOR, 1)
	policy.learn("cellar", "east")
	same_as_whole("one side of a secret", index, ["lane"])
	policy.learn("vault", "west")
	same_as_whole("the other side of a secret", index, ["cellar", "lane"])
	policy.learn("loft", "west")
	same_as_whole("a way of one record", index, ["barn", "cellar", "lane"])

func at_once() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	same_as_whole("before several finds", index, [])
	for way: Array in SECRETS:
		policy.learn(str(way[0]), str(way[1]))
	policy.visit("lane")
	lifted("several finds", same_as_whole("several finds", index, ["barn", "cellar", "lane"]).get("lane", ramped("east")), HOME_FLOOR, SHOP_FLOOR, 1)

func taken_away() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("home", "east")
	policy.learn("shop", "west")
	same_as_whole("two houses", index, ["lane"])
	shut[HOME_WAY] = true
	policy.visit("home")
	lifted("one way shut", same_as_whole("one way shut", index, ["lane"]).get("lane", ramped("east")), 0.0, SHOP_FLOOR, 0)
	shut[SHOP_WAY] = true
	policy.visit("shop")
	same_as_whole("both ways shut", index, [])
	shut.clear()

func other_profile() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("home", "east")
	policy.learn("loft", "west")
	same_as_whole("the first profile", index, ["barn", "lane"])
	policy.configure(map, {}, true)
	same_as_whole("a profile that found nothing", index, [])
	policy.learn("shop", "west")
	same_as_whole("a find of the second profile", index, ["lane"])
	policy.configure(map, {}, false)
	same_as_whole("Discovery off", index, ["barn", "cellar", "lane"])

func no_policy_yet() -> void:
	var map := town()
	check(map.discovery == null, "a map starts without a policy")
	var index := index_of(map)
	same_as_whole("no policy", index, ["barn", "cellar", "lane"])
	var before := map.layout.ground.building_approaches
	index.renew_approaches()
	check(is_same(before, map.layout.ground.building_approaches), "still no policy: the approaches stay the same table")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	same_as_whole("the first policy", index, [])
	policy.learn("home", "east")
	same_as_whole("a find of the first policy", index, ["lane"])

func answers_for(asked: Array[MapCatalogue]) -> Callable:
	return func(_map: MapCatalogue, last: HouseApproaches.Reveals) -> HouseApproaches.Reveals: return DiscoveryPolicy.revealed_since(asked[0], last)

func other_policy() -> void:
	var map := town()
	var long_known := DiscoveryPolicy.of(map)
	long_known.configure(map, {}, true)
	for way: Array in [["home", "east"], ["shop", "west"], ["loft", "west"]]:
		long_known.learn(str(way[0]), str(way[1]))
	var fresh_map := town()
	var fresh := DiscoveryPolicy.of(fresh_map)
	fresh.configure(fresh_map, {}, true)
	check(fresh.map_revision < long_known.map_revision, "the other policy has a lower revision")
	var bare := town()
	var asked: Array[MapCatalogue] = [map]
	var index := index_of(map)
	index.revealed_since = answers_for(asked)
	same_as_whole("the first policy", index, ["barn", "lane"])
	for other: MapCatalogue in [fresh_map, bare, map]:
		asked[0] = other
		shut[HOME_WAY] = true
		shut[SHOP_WAY] = true
		var rooms: Array[String] = ["barn"]
		if other == bare:
			shut.clear()
			rooms = ["barn", "lane"]
		same_as_whole("another policy, or none", index, rooms)
	shut.clear()

func no_source() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	index.revealed_since = Callable()
	same_as_whole("no source, nothing found", index, [])
	policy.learn("home", "east")
	same_as_whole("no source, one house", index, ["lane"])

func other_houses() -> void:
	var map := town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("home", "east")
	policy.learn("shop", "west")
	same_as_whole("both houses stand", index, ["lane"])
	stand_houses(map, {"shop": Vector2(SHOP_FLOOR, 4.6)})
	lifted("one house gone", same_as_whole("one house gone", index, ["lane"]).get("lane", ramped("east")), 0.0, SHOP_FLOOR, 0)

func hill_kept(what: String, relief: PackedFloat32Array) -> void:
	var controls := relief.slice(0, ReliefMaths.LAND_AT)
	check(controls == hill().slice(0, ReliefMaths.LAND_AT), "%s: the lane keeps its hill, not %s" % [what, controls])
	var slope := Vector2(6.0, 6.0)
	check(ReliefHeight.hill_height(hill(), slope) > 0.0 and is_equal_approx(ReliefHeight.hill_height(relief, slope), ReliefHeight.hill_height(hill(), slope)),
		"%s: the hill stands as high as without the house" % what)

func hill_and_house() -> void:
	var map := town(lane_of(true))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("home", "east")
	var relief: PackedFloat32Array = same_as_whole("a house on a hill", index, ["lane"]).get("lane", ramped("east"))
	lifted("a house on a hill", relief, HOME_FLOOR, 0.0, 0)
	hill_kept("a house on a hill", relief)
	var door := ReliefHeight.relief_height(relief, Vector2(-8.0, 0.0))
	check(is_equal_approx(door, HOME_FLOOR), "the way meets the house door flush, at %.2f" % door)

func ramp_and_house() -> void:
	var centre := ReliefMaths.LIFT_AT
	var south := ReliefMaths.LIFT_AT + 1 + Grid.SIDES.find("south")
	var map := town(lane_of(false, {centre: 0.25, south: 0.75}))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("home", "east")
	policy.learn("lane", "north")
	policy.learn("attic", "south")
	var relief: PackedFloat32Array = same_as_whole("a house beside a found ramp", index, ["lane"]).get("lane", ramped("east"))
	lifted("a house beside a found ramp", relief, HOME_FLOOR, 0.0, 1)
	check(is_equal_approx(relief[centre], 0.25) and is_equal_approx(relief[south], 0.75), "the found ramp keeps its own heights, not %.2f and %.2f" % [relief[centre], relief[south]])

func hill_and_ramp() -> void:
	var map := town(lane_of(true))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := index_of(map)
	policy.learn("lane", "north")
	policy.learn("attic", "south")
	hill_kept("a found ramp on a hill", same_as_whole("a found ramp on a hill", index, ["lane"]).get("lane", ramped("east")))
