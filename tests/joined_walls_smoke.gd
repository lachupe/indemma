# tier: fast
extends "res://tests/closed_bays_smoke.gd"

const MATES: Array[String] = ["home", "lane"]

func houses() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "houses")

func joined_town(inside: String, street: String) -> MapCatalogue:
	var map := elven_town(inside, street)
	under_skies(map, BakedRooms.ROOFED)
	for room: String in MATES:
		roofed(map, room)
		(roofs()[room] as Dictionary)["joined"] = {"block": "one ridge"}
		houses()[room] = {"family": "elven", "rooms": MATES, "joined": MATES, "runs_on": [["home", "east", "north"]]}
	return map

func forget_town() -> void:
	for room: String in MATES:
		roofs().erase(room)
		houses().erase(room)

func walls_for(length: float, inner: bool) -> JoinedWalls:
	var walls := JoinedWalls.new()
	walls.bays = bays_for(length, Vector3.RIGHT)
	walls.inner = inner
	return walls

func inner_wall_is_plain() -> void:
	for length: float in [8.0, 12.0, 16.0, 24.0]:
		for with_way: bool in [false, true]:
			var walls := walls_for(length, true)
			var baked := groups_of(side_as_baked(length, with_way), walls.bays.middle, walls.bays.tangent)
			var before := laid_out(baked, walls.bays)
			var after := laid_out(walls.over(baked), walls.bays)
			var said := "an inner wall of %d%s" % [int(length), " with a way" if with_way else ""]
			var wanted: Array[Array] = []
			wanted.assign(before.map(func(piece: Array) -> Array: return [str(piece[0]).replace(WHOLE, PLAIN_BAY), piece[1], piece[2]]))
			wanted.sort()
			check_eq(after, wanted, said + ": every bay is plain, each in its place, its doorway and half panels stay")
			check_eq(laid_out(walls_for(length, false).over(baked), walls.bays), before, said.replace("inner", "outer") + ": stays as it is laid")

func every_kit_has_its_plain_wall() -> void:
	for kit: String in WallKits.kits():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var plain := TypedRead.text(files, "wall")
		if plain.is_empty() or WallKits.windows().has(plain):
			continue
		var walls := walls_for(8.0, true)
		walls.bays.kits = [kit]
		var half := TypedRead.text(files, "wall_half")
		for own: String in [TypedRead.text(files, JoinedWalls.DETAIL), half if WallKits.windows().has(half) else ""] + WallKits.variants_of(kit, JoinedWalls.DETAIL):
			if own.is_empty():
				continue
			for finish: String in ["", ":m", ":lining"]:
				walls.bays.meshes = {ClosedBays.KIT + WallKits.kit_file(plain) + finish: {}}
				check_eq(walls.plain_of(ClosedBays.KIT + WallKits.kit_file(own) + finish), ClosedBays.KIT + WallKits.kit_file(plain) + finish, "%s: %s%s gives way to its plain wall" % [kit, own, finish])

func pier_goes_where_the_wall_runs_on() -> void:
	for kit: String in WallKits.kits():
		var corner := TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "corner")
		if corner.is_empty():
			continue
		var pier := ClosedBays.KIT + WallKits.kit_file(corner)
		var walls := walls_for(16.0, false)
		var middle := walls.bays.middle
		var ends := [Transform3D(Basis.IDENTITY, middle + Vector3.LEFT * 8.0), Transform3D(Basis.IDENTITY, middle + Vector3.RIGHT * 8.0)]
		var groups := groups_of(side_as_baked(16.0, false), middle, walls.bays.tangent)
		groups["pier"] = ClosedBays.laid([pier, [], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], pier, ends)
		check_eq(walls.over(groups).size(), groups.size(), "%s: no seam, every pier stays" % kit)
		walls.gone = [middle + Vector3.LEFT * 8.0 + Vector3.DOWN]
		var left := walls.over(groups)
		var stands := SideKitDraw.poses_of(TypedRead.arr(left, "pier")[4])
		check_eq(stands.map(func(pose: Transform3D) -> Vector3: return pose.origin), [middle + Vector3.RIGHT * 8.0], "%s: the pier at the seam goes, the one at the house's corner stays" % kit)
		left.erase("pier")
		groups.erase("pier")
		check_eq(laid_out(left, walls.bays), laid_out(groups, walls.bays), "%s: and the bays stand as before" % kit)

func windowed(map: MapCatalogue) -> bool:
	return names_drawn(map).any(func(named: String) -> bool: return named.contains(JoinedWalls.DETAIL))

func block_of(map: MapCatalogue) -> String:
	return TypedRead.text(HouseKitRoofs.plan_in(map, "home"), "block")

func shows_house(map: MapCatalogue, whole: bool, said: String) -> void:
	check_eq(HouseKitRoofs.one_house(map, "home"), whole, said + ": one house")
	check_eq(HouseKitRoofs.one_house(map, "lane"), whole, said + ": asked from its other room")
	check_eq(windowed(map), not whole, said + ": the wall between its rooms")
	check_eq(block_of(map), "one ridge" if whole else "", said + ": the roof")

func one_house_only_when_known() -> void:
	var map := joined_town("", "")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	shows_house(map, true, "Discovery off")
	policy.configure(map, {}, true)
	shows_house(map, false, "nothing known")
	policy.visit("home")
	shows_house(map, false, "one room known")
	var tile := tile_of(map)
	policy.visit("yard")
	check(not SideKitDraw.outdated(tile, map), "a visit elsewhere builds nothing again")
	policy.visit("lane")
	check(SideKitDraw.outdated(tile, map), "the last room of the house builds its walls again")
	tile.free()
	shows_house(map, true, "both rooms known")
	forget_town()

func hidden_door_parts_the_house() -> void:
	var map := joined_town("covered", "covered")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	policy.visit("lane")
	shows_house(map, false, "both rooms known, the hidden door between them not")
	policy.learn("lane", "south")
	shows_house(map, true, "the hidden door found")
	forget_town()

func only_joined_rooms_are_one_house() -> void:
	var map := joined_town("", "")
	DiscoveryPolicy.of(map).configure(map, {}, false)
	for room: String in MATES:
		(houses()[room] as Dictionary).erase("joined")
	shows_house(map, false, "two roofs that no hand joined")
	forget_town()
	map = joined_town("", "")
	DiscoveryPolicy.of(map).configure(map, {}, false)
	roofs().erase("lane")
	check(not HouseKitRoofs.one_house(map, "home"), "a room without a fitting roof leaves each to its own")
	forget_town()

func seam_lies_at_the_rooms_corner() -> void:
	var map := joined_town("", "")
	var rect := map.layout.rect_of("home")
	check_eq(HouseKitRoofs.seams_of(map.layout, "lane"), [Vector3(rect.end.x, 0.0, -rect.end.y) * Vector3(Grid.SIZE, 1.0, Grid.SIZE)], "the seam in the east wall at the north end")
	forget_town()

func run() -> void:
	own_plans()
	inner_wall_is_plain()
	every_kit_has_its_plain_wall()
	pier_goes_where_the_wall_runs_on()
	one_house_only_when_known()
	hidden_door_parts_the_house()
	only_joined_rooms_are_one_house()
	seam_lies_at_the_rooms_corner()
	JsonFile.forget()
	print("joined_walls_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
