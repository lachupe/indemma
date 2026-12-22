# tier: fast
extends "res://tests/painted_arch_smoke.gd"

const SHOWN: String = "Side_kit_look_earth_wall_detail"
const OPEN_ROOF: Array[String] = ["roof/south-0", "eave/north-0"]
const SHUT_ROOF: Array[String] = ["roof/south-0", "head/north"]

func side_as_baked(length: float, with_way: bool) -> Array[Array]:
	var pieces: Array[Array] = []
	for piece: Array in super(length, with_way):
		pieces.append([str(piece[0]).replace(WHOLE, PLAIN_BAY), piece[1], piece[2]])
	return pieces

func told_town(inside: String, street: String) -> MapCatalogue:
	var map := elven_town(inside, street)
	under_skies(map, BakedRooms.ROOFED)
	for room: String in ["home", "lane"]:
		roofed(map, room)
	(roofs()["home"] as Dictionary).merge({"placements": [{"key": "roof/south-0"}, {"key": "head/north"}], "tells": {"north": ["lane"]},
		"untold": [{"sides": ["north"], "beside": {}, "gone": ["head/north"], "placements": [{"key": "eave/north-0"}]}]})
	return map

func without_way(map: MapCatalogue) -> void:
	WayRecords.of(map).side_rows = {}

func shows_open(map: MapCatalogue, open: bool, said: String) -> void:
	check_eq(HouseKitRoofs.untold_sides(map, "home"), ["north"] if open else [], said + ": the sides that look open")
	check_eq(HouseKitRoofs.untold_sides(map, "lane"), [], said + ": none of the room beyond")
	var keys := TypedRead.arr(HouseKitRoofs.plan_in(map, "home"), "placements").map(func(piece: Dictionary) -> String: return piece["key"])
	check_eq(keys, OPEN_ROOF if open else SHUT_ROOF, said + ": the edge of the roof")
	var names := names_on(map, DOOR_EDGE)
	check_eq(names.has(SHOWN + "_lining"), open, said + ": the front bays outside")
	check(not names.has(SHOWN), said + ": the wall inside stays plain")

func open_until_the_room_is_known() -> void:
	for with_way: bool in [true, false]:
		var map := told_town("covered", "covered")
		if not with_way:
			without_way(map)
		var policy := DiscoveryPolicy.of(map)
		var said := "a hidden way between" if with_way else "no way between"
		policy.configure(map, {}, false)
		shows_open(map, false, said + ", Discovery off")
		policy.configure(map, {}, true)
		check_eq(HouseKitRoofs.untold_sides(map, "home"), [], said + ", nothing known")
		policy.visit("home")
		shows_open(map, true, said + ", the room beyond unknown")
		var tile := wall_tile(map, DOOR_EDGE)
		var roof := HouseKitRoofs.seen_as(map, ["home"])
		policy.visit("yard")
		check(not SideKitDraw.outdated(tile, map) and HouseKitRoofs.seen_as(map, ["home"]) == roof, said + ": a visit elsewhere builds nothing again")
		policy.visit("lane")
		check(SideKitDraw.outdated(tile, map) and HouseKitRoofs.seen_as(map, ["home"]) != roof, said + ": the visit beyond builds wall and roof again")
		tile.free()
		shows_open(map, false, said + ", the room beyond known")
		forget_roofs()

func a_way_in_view_tells_already() -> void:
	var map := told_town("", "")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	shows_open(map, false, "a doorway in view, the room beyond unknown")
	forget_roofs()
	map = told_town("covered", "covered")
	policy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	policy.learn("home", "north")
	shows_open(map, false, "the hidden door found, the room beyond not visited")
	forget_roofs()

func a_house_that_stands_is_no_secret() -> void:
	var map := told_town("covered", "covered")
	map.derived_set(BuildingIndex.PLANS, &"current", {"crowns": {"lane": {"rooms": ["lane"]}}, "sights": {"lane": ["home", "lane"]}})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check(BuildingIndex.outside_stands(map, "lane"), "the unknown house beside it shows its outside")
	check_eq(HouseKitRoofs.untold_sides(map, "home"), [], "and the side towards it stays as it is")
	forget_roofs()

func every_room_of_the_side_counts() -> void:
	var map := told_town("covered", "covered")
	(roofs()["home"] as Dictionary)["tells"] = {"north": ["lane", "yard"]}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check_eq(HouseKitRoofs.untold_sides(map, "home"), ["north"], "two unknown rooms on one side: it looks open")
	policy.visit("yard")
	check_eq(HouseKitRoofs.untold_sides(map, "home"), [], "one of them known: it does not")
	forget_roofs()

func a_ground_room_asks_too() -> void:
	var map := with_loft([1, 0, 1], true)
	TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH))["walls"] = {"home": {"north": ["lane"]}}
	var policy := DiscoveryPolicy.of(map)
	check_eq(HouseKitRoofs.told_by(["lane"]), ["home"] as Array[String], "a visit beyond tells the ground room's walls to follow")
	policy.visit("home")
	check_eq(HouseKitRoofs.untold_sides(map, "home"), ["north"], "a ground room under its house's roof, the room beyond unknown: its wall looks open")
	check(names_on(map, DOOR_EDGE).has(SHOWN + "_lining"), "with front bays outside")
	policy.visit("lane")
	check_eq(HouseKitRoofs.untold_sides(map, "home"), [], "the room beyond known: it does not")
	check(not names_on(map, DOOR_EDGE).has(SHOWN + "_lining"), "and has the wall it had")
	TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)).erase("walls")
	roofs().erase("loft")

func a_file_without_the_plans_draws_as_before() -> void:
	var map := told_town("covered", "covered")
	for field: String in ["tells", "untold"]:
		(roofs()["home"] as Dictionary).erase(field)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	shows_open(map, false, "a file of before")
	forget_roofs()

func told_from_another_tile() -> void:
	var map := told_town("covered", "covered")
	without_way(map)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = BakedEdges.of(map).bake_pieces as SidePieces
	draw.pieces.forget_tiles_of("lane")
	var tile := wall_tile(map, DOOR_EDGE)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	draw.add_child(tile)
	draw.built[HOME_TILE] = tile
	draw.masks[HOME_TILE] = PackedByteArray()
	draw.follow_discovery()
	check(draw.built.has(HOME_TILE), "nothing learnt, the wall stands")
	policy.visit("lane")
	draw.follow_discovery()
	check(not draw.built.has(HOME_TILE), "a visit to the room beyond, whose own walls lie in another tile, builds the wall again")
	draw.free()
	forget_roofs()

func only_the_outside_changes() -> void:
	for side: int in 4:
		for length: float in LENGTHS:
			for out: float in [1.0, -1.0]:
				var normal := RectIndex.side_normal(side)
				var walls := UntoldWalls.new()
				walls.bays = bays_for(length, Vector3.UP.cross(normal))
				var baked := two_faced(side_as_baked(length, false), walls.bays.middle, normal)
				check_eq(laid_out(walls.over(baked), walls.bays), laid_out(baked, walls.bays), "a side that tells nothing stays as it is laid")
				walls.outward = [normal * out]
				var wanted: Array[Array] = []
				for piece: Array in laid_out(baked, walls.bays):
					var outside := str(piece[0]).ends_with(":lining") == (out > 0.0)
					wanted.append([str(piece[0]).replace(PLAIN_BAY, WHOLE) if outside else piece[0], piece[1], piece[2]])
				wanted.sort()
				check_eq(laid_out(walls.over(baked), walls.bays), wanted, "a side of %d to the %s: outside every bay is a front bay, each in its place" % [int(length), Grid.SIDES[side]])

func every_kit_shows_its_front() -> void:
	for kit: String in WallKits.kits():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var front := TypedRead.arr(WallKits.row(kit), "front")
		var walls := UntoldWalls.new()
		walls.bays = ClosedBays.new()
		walls.bays.kits = [kit]
		for bay: int in front.size():
			var shown := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, str(front[bay])))
			for finish: String in ["", ":m", ":lining"]:
				walls.bays.meshes = {shown + finish: {}}
				check_eq(walls.front_of(ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall")) + finish, bay), shown + finish, "%s: bay %d%s" % [kit, bay, finish])

func run() -> void:
	own_plans()
	open_until_the_room_is_known()
	a_way_in_view_tells_already()
	a_house_that_stands_is_no_secret()
	every_room_of_the_side_counts()
	a_ground_room_asks_too()
	a_file_without_the_plans_draws_as_before()
	told_from_another_tile()
	only_the_outside_changes()
	every_kit_shows_its_front()
	JsonFile.forget()
	print("untold_sides_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
