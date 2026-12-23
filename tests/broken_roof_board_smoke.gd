# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const SLOPE: Dictionary = {"key": "slope", "part": "roof_plane"}
const BOARD: Dictionary = {"key": "board", "part": "dark_board"}

func run() -> void:
	board_until_the_room_is_known()
	no_board_without_discovery()
	whole_roof_is_told_nothing()
	house_known_room_by_room()
	print("broken_roof_board_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func broken_town(rooms: Array[String], board: Array) -> MapCatalogue:
	var map := town(way_row("", ""))
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	var crown: Dictionary = {"rooms": rooms, "placements": [SLOPE]}
	if not board.is_empty():
		crown["board"] = board
	current["crowns"] = {"home": crown}
	return map

func pieces_over(map: MapCatalogue, rooms: Array[String]) -> Array:
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.rooms = rooms
	var targets := HouseKitCrown.crowns_on(roof, "home")
	roof.free()
	check_eq(targets.size(), 1, "one roof stands over the house")
	return TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements") if targets.size() == 1 else []

func board_until_the_room_is_known() -> void:
	var map := broken_town(["home"], [BOARD])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var unknown := HouseKitRoofs.seen_as(map, ["home"])
	check_eq(pieces_over(map, ["home"]), [SLOPE, BOARD], "seen from the street, the board shuts the hole")
	policy.visit("yard")
	check_eq(HouseKitRoofs.seen_as(map, ["home"]), unknown, "a visit elsewhere leaves the roof as it stands")
	policy.visit("home")
	check_eq(pieces_over(map, ["home"]), [SLOPE], "once the room is known the hole is open")
	check(HouseKitRoofs.seen_as(map, ["home"]) != unknown, "the visit makes the roof be built again")
	check_eq(TypedRead.arr(TypedRead.dict(BuildingIndex.resolved(map, "crowns"), "home"), "placements"), [SLOPE], "the plan itself is left as it was")

func no_board_without_discovery() -> void:
	var map := broken_town(["home"], [BOARD])
	DiscoveryPolicy.of(map).configure(map, {}, false)
	check_eq(pieces_over(map, ["home"]), [SLOPE], "with Discovery off no hole is shut")
	check(not HouseKitCrown.boarded(map, ["home"]), "and no roof waits for a visit")

func whole_roof_is_told_nothing() -> void:
	var map := broken_town(["home"], [])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	check_eq(pieces_over(map, ["home"]), [SLOPE], "a whole roof has no board")
	check(not HouseKitCrown.boarded(map, ["home"]), "a whole roof is not built again for a visit inside")

func house_known_room_by_room() -> void:
	var rooms: Array[String] = ["home", "yard"]
	var map := broken_town(rooms, [BOARD])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check_eq(pieces_over(map, rooms), [SLOPE, BOARD], "one room of the house unknown, the board stays")
	policy.visit("yard")
	check_eq(pieces_over(map, rooms), [SLOPE], "every room known, it goes")
