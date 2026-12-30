# tier: fast
extends "res://tests/closed_bays_smoke.gd"

const LENGTHS: Array[float] = [8.0, 12.0, 16.0, 24.0]

func two_faced(pieces: Array[Array], middle: Vector3, normal: Vector3) -> Dictionary:
	var groups := groups_of(pieces, middle, Vector3.UP.cross(normal))
	for group: String in groups:
		var row: Array = groups[group]
		if str(row[0]).ends_with(":lining"):
			var turned := SideKitDraw.poses_of(row[4]).map(func(pose: Transform3D) -> Transform3D:
				return Transform3D(Basis(-pose.basis.x, pose.basis.y, -pose.basis.z), pose.origin))
			groups[group] = ClosedBays.laid(row, str(row[0]), turned)
	return groups

func arch_for(length: float, outward: Vector3) -> PaintedArch:
	var arch := PaintedArch.new()
	arch.bays = bays_for(length, Vector3.UP.cross(outward))
	arch.kit = "elven"
	arch.middle = arch.bays.middle
	arch.outward = outward
	arch.tangent = arch.bays.tangent
	return arch

func made_rows(groups: Dictionary) -> Array:
	return groups.values().filter(func(row: Array) -> bool: return row.size() > 8)

func bays_in(groups: Dictionary, bays: ClosedBays, lining: bool) -> Array[Array]:
	var walls: Dictionary = {}
	for group: String in groups:
		if (groups[group] as Array).size() <= 8:
			walls[group] = groups[group]
	return walls_in(laid_out(walls, bays), lining).filter(func(piece: Array) -> bool: return piece[0] != GATE)

func spots(pieces: Array[Array]) -> Array:
	return pieces.map(func(piece: Array) -> Array: return [piece[1], piece[2]])

func stands_in_the_middle() -> void:
	for side: int in 4:
		for length: float in LENGTHS:
			for outer_lining: bool in [true, false]:
				var normal := RectIndex.side_normal(side)
				var arch := arch_for(length, normal if outer_lining else -normal)
				arch.bays.tangent = Vector3.UP.cross(normal)
				var plain := two_faced(side_as_baked(length, false), arch.middle, normal)
				var open := two_faced(side_as_baked(length, true), arch.middle, normal)
				var painted := arch.over(plain)
				var said := "a side of %d to the %s, its outer face %s" % [int(length), Grid.SIDES[side], "a lining" if outer_lining else "the wall piece"]
				check_eq(spots(bays_in(painted, arch.bays, outer_lining)), spots(bays_in(open, arch.bays, outer_lining)), said + ": outside, its bays stand as beside a working door")
				check_eq(bays_in(painted, arch.bays, not outer_lining), bays_in(plain, arch.bays, not outer_lining), said + ": inside, it is the plain wall")
				stands_shut(made_rows(painted), arch, said)

func stands_shut(made: Array, arch: PaintedArch, said: String) -> void:
	var doorway := ClosedBays.KIT + HouseKitRoofs.arch_file("elven")
	var clear := DoorwayOpenings.clear(HouseKitRoofs.arch_file("elven"))
	var leaf := WallKits.leaf_of("elven")
	var arches := made.filter(func(row: Array) -> bool: return row[0] == doorway)
	var leaves := made.filter(func(row: Array) -> bool: return row[0] != doorway)
	check_eq(arches.size(), 1, said + ": one doorway")
	check_eq(leaves.size(), 2, said + ": shut by a pair of leaves")
	if arches.size() != 1:
		return
	var frame: Transform3D = SideKitDraw.poses_of(arches[0][4])[0]
	var seat := frame.origin - arch.middle
	var deep := PaintedArch.THICK * 0.5 * frame.basis.z.length()
	check(absf(seat.dot(arch.tangent)) < 0.001 and is_zero_approx(seat.y), said + ": the doorway stands on the floor in the middle")
	check(seat.dot(arch.outward) - deep > -0.001, said + ": and nothing of it comes through to the room")
	var covered := 0.0
	for row: Array in leaves:
		var pose: Transform3D = SideKitDraw.poses_of(row[4])[0]
		covered += pose.basis.x.length() * leaf.size.x
		check(absf(absf((pose.origin - frame.origin).dot(arch.tangent)) - clear.x * 0.5) < 0.001, said + ": each leaf fills its half")
		check_eq([row[1], row[2], row[7]], [[], PaintedArch.PLAIN_SHADE, false], said + ": in the colour of any elven leaf")
	check(absf(covered - clear.x * 2.0) < 0.001, said + ": the leaves close the opening")

func once_over_two_tiles() -> void:
	for length: float in LENGTHS:
		var arch := arch_for(length, Vector3.BACK)
		var pieces := side_as_baked(length, false)
		var found := 0
		for low: bool in [true, false]:
			var part: Array[Array] = pieces.filter(func(piece: Array) -> bool: return (piece[1] < 0.0) == low)
			found += made_rows(arch.over(two_faced(part, arch.middle, Vector3.BACK))).size()
		check_eq(found, 3, "a side of %d over the seam of two tiles has one doorway and its leaves" % int(length))

func houses() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "houses")

func painted_town(side: String, row: Dictionary, rooms: Array = ["home"]) -> MapCatalogue:
	var map := elven_town("covered", "covered")
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {str(row["key"]): row}
	map.set_meta(&"way_records", file)
	for room: String in rooms:
		if not map.room_table.has(room):
			map.index_room({"room_id": room, "server_id": "", "name": room, "attributes": {}, "map_position_enu": [2, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
		roofed(map, room)
		houses()[room] = {"family": "elven", "rooms": rooms}
	TypedRead.dict(houses(), "home")["painted"] = side
	return map

func forget_roofs() -> void:
	for room: String in ["home", "annex", "lane"]:
		roofs().erase(room)
		houses().erase(room)

func wall_tile(map: MapCatalogue, edge: String) -> Node3D:
	var pieces := BakedEdges.of(map).bake_pieces as SidePieces
	var face := edge.get_slice("|", 0).split(":")
	var normal := RectIndex.side_normal(Grid.SIDES.find(face[1]))
	var line := SideKitDraw.wall_line(pieces, edge, {face[0]: true}, map.layout, HOME_TILE)
	var laid := side_as_baked(line.w * 2.0, edge == DOOR_EDGE).filter(func(piece: Array) -> bool: return piece[0] != POST)
	var tile := Node3D.new()
	SideKitDraw.new().build(pieces, tile, {"groups": {edge: two_faced(laid, Vector3(line.x, line.y, line.z), normal)}, "lines": {}, "locals": {}, "tile": HOME_TILE}, map)
	return tile

func names_on(map: MapCatalogue, edge: String) -> Array:
	var tile := wall_tile(map, edge)
	var names: Array = tile.get_child(0).get_children().map(func(piece: Node) -> String: return str(piece.name))
	for piece: Node in tile.find_children("*", "", true, false):
		check(opens_nor_stops(piece), "%s: no piece of the wall is a door to open or stops anybody: %s" % [edge, piece.name])
	for piece: Node in tile.get_child(0).get_children():
		check(Chamber.opaque_of(piece as GeometryInstance3D) != null, "%s: every piece fades with the wall: %s" % [edge, piece.name])
	tile.free()
	return names

func cut_outside(map: MapCatalogue, edge: String) -> bool:
	return names_on(map, edge).has("Side_kit_look_earth_wall_half_lining")

func painted_while_shut() -> void:
	for side: String in ["south", "north"]:
		var map := painted_town(side, way_row("covered", "covered"))
		var policy := DiscoveryPolicy.of(map)
		var edge := PLAIN_EDGE if side == "south" else DOOR_EDGE
		var said := "painted on the %s, hidden in the north" % side
		policy.configure(map, {}, false)
		var off := names_on(map, edge)
		check(not PaintedArch.shown_on(map, edge), said + ", Discovery off: no painted door")
		policy.configure(map, {}, true)
		check(PaintedArch.shown_on(map, edge) and cut_outside(map, edge), said + ", not found: it stands there")
		var names := names_on(map, edge)
		check(not names.has("Side_kit_look_earth_gate") and not names.has("Side_kit_look_earth_wall_half"), said + ": the way itself is not drawn, and inside the wall is whole")
		check(not PaintedArch.shown_on(map, DOOR_EDGE if side == "south" else PLAIN_EDGE), said + ": on no other wall")
		var tile := wall_tile(map, edge)
		policy.visit("yard")
		check(not SideKitDraw.outdated(tile, map), said + ": a visit that finds nothing builds nothing again")
		policy.learn("lane", "south")
		check(SideKitDraw.outdated(tile, map), said + ": the find builds its wall again")
		tile.free()
		check_eq(names_on(map, edge), off, said + ", found: the wall of Discovery off")
		policy.configure(map, {}, true)
		check(PaintedArch.shown_on(map, edge), said + ": another profile, and it is painted again")
		forget_roofs()

func gone_once_seen() -> void:
	var map := painted_town("south", way_row("covered", "open"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check(PaintedArch.shown_on(map, PLAIN_EDGE), "a door the street alone names: the house does not show it")
	policy.visit("lane")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "whoever stood in that street knows it")
	forget_roofs()

func found_from_another_room() -> void:
	var row := way_row("covered", "covered")
	row["key"] = "annex:north|alley:south"
	row["faces"]["a"].merge({"room": "annex", "far": "alley"}, true)
	row["faces"]["b"].merge({"room": "alley", "far": "annex"}, true)
	var map := painted_town("south", row, ["home", "annex"])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	check(cut_outside(map, PLAIN_EDGE), "its one way hidden behind the other room, the house has its painted door")
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = BakedEdges.of(map).bake_pieces as SidePieces
	var tile := wall_tile(map, PLAIN_EDGE)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	draw.add_child(tile)
	draw.built[HOME_TILE] = tile
	draw.masks[HOME_TILE] = PackedByteArray()
	draw.follow_discovery()
	check(not draw.outdated_tiles.has(HOME_TILE), "nothing found, its wall stands")
	policy.learn("alley", "south")
	draw.follow_discovery()
	check(draw.outdated_tiles.has(HOME_TILE), "found from the other room's side, the painted wall is built again")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "and has no painted door")
	draw.free()
	forget_roofs()

func joined_house_is_one_house_known_or_not() -> void:
	var map := painted_town("south", way_row("covered", "covered"), ["home", "annex"])
	var rows := WayRecords.sides(map).duplicate()
	var other := way_row("covered", "covered")
	other["key"] = "annex:north|alley:south"
	other["faces"]["a"].merge({"room": "annex", "far": "alley"}, true)
	other["faces"]["b"].merge({"room": "alley", "far": "annex"}, true)
	rows[other["key"]] = other
	var file := WayRecords.new()
	file.found = true
	file.side_rows = rows
	map.set_meta(&"way_records", file)
	for room: String in ["home", "annex"]:
		(houses()[room] as Dictionary)["joined"] = ["home", "annex"]
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check(PaintedArch.shown_on(map, PLAIN_EDGE), "one room of a joined house known, every way hidden: its painted door stands")
	policy.learn("alley", "south")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "a door found at its other room is the house's own: the painted one goes")
	policy.visit("annex")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "and stays away once both rooms are known")
	policy.configure(map, {}, true)
	policy.visit("home")
	policy.visit("annex")
	check(PaintedArch.shown_on(map, PLAIN_EDGE), "known as one house with every way hidden, it has one")
	policy.learn("home", "north")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "and none once one is found")
	var inner := way_row("covered", "covered")
	inner["key"] = "annex:west|home:east"
	inner["faces"]["a"].merge({"room": "annex", "dir": "west", "far": "home"}, true)
	inner["faces"]["b"].merge({"room": "home", "dir": "east", "far": "annex"}, true)
	file = WayRecords.new()
	file.found = true
	file.side_rows = rows.merged({inner["key"]: inner})
	map.set_meta(&"way_records", file)
	policy.configure(map, {}, true)
	policy.visit("home")
	policy.learn("alley", "south")
	check(PaintedArch.shown_on(map, PLAIN_EDGE), "a hidden way between its rooms, not found: each stands by itself, a door found at the other does not move it")
	policy.learn("home", "east")
	check(not PaintedArch.shown_on(map, PLAIN_EDGE), "that way found, they are one house again, whose door is found")
	forget_roofs()

func only_the_wall_has_a_footing() -> void:
	for side: int in 4:
		var normal := RectIndex.side_normal(side)
		var arch := arch_for(16.0, normal)
		var groups := two_faced(side_as_baked(16.0, false), arch.middle, normal)
		for row: Array in groups.values():
			row[7] = true
		var painted := arch.over(groups)
		var made := made_rows(painted)
		check_eq(made.size(), 3, "a doorway and two leaves in the %s" % Grid.SIDES[side])
		check(made.all(func(row: Array) -> bool: return row[7] == false), "none of them lays a course at the wall's foot, as no doorway does")
		check(painted.values().all(func(row: Array) -> bool: return row in made or row[7] == true), "the wall beside it keeps its own")

func lamps_keep_clear() -> void:
	var map := painted_town("south", way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	var north := Grid.SIDES.find("north")
	var half := DoorwayOpenings.clear(HouseKitRoofs.arch_file("elven")).x
	var runs: Array = []
	for said: String in ["off", "shut", "found"]:
		policy.configure(map, {}, said != "off")
		if said == "found":
			policy.learn("home", "north")
		runs.append(StreetDressing.pavement_runs("yard", map, true)[north])
		check(runs.back().all(func(run: Vector2) -> bool: return StreetDressing.lamp_sites(run, 0.3).all(func(at: float) -> bool: return absf(at) > half + 0.3)),
			"%s: no lamp stands before the painted door" % said)
		check_eq(StreetDressing.pavement_runs("yard", map)[north].size(), 1, "%s: the pavement before it is whole" % said)
	check(runs[0] == runs[1] and runs[1] == runs[2] and runs[0].size() == 2, "and no lamp moves with what the player knows")
	forget_roofs()

func run() -> void:
	own_plans()
	stands_in_the_middle()
	once_over_two_tiles()
	painted_while_shut()
	gone_once_seen()
	found_from_another_room()
	joined_house_is_one_house_known_or_not()
	only_the_wall_has_a_footing()
	lamps_keep_clear()
	JsonFile.forget()
	print("painted_arch_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
