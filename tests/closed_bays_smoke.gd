# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const GATE: String = "kit:look/earth/gate"
const WHOLE: String = "kit:look/earth/wall_detail"
const PLAIN_BAY: String = "kit:look/earth/wall"
const HALF: String = "kit:look/earth/wall_half"
const POST: String = "kit:made/post"
const WIDTHS: Dictionary[String, float] = {GATE: 4.4, WHOLE: 4.0, PLAIN_BAY: 4.0, HALF: 2.0, POST: 1.2, WHOLE + ":lining": 4.0, HALF + ":lining": 2.0, PLAIN_BAY + ":lining": 4.0}

class RoofedSides extends PlotSides:
	func _init() -> void:
		super()
		_walls = PackedInt32Array([0, -1])
		_layouts = [[0, [[0, 0, 415]]]]
		_shapes = [[{"kind": "wall", "from": -8.0, "to": -2.0, "face": 7.5, "top": 4.15}, {"kind": "gate", "from": -2.0, "to": 2.0, "face": 7.5, "top": 4.15},
			{"kind": "wall", "from": 2.0, "to": 8.0, "face": 7.5, "top": 4.15}]]
		entrances = {DOOR_EDGE: [0.0, 4.0, "doorway", GATE, {}]}

static func facts() -> Dictionary:
	var rows: Dictionary = {}
	for named: String in WIDTHS:
		if named != POST:
			rows[named] = {"path": "", "width": WIDTHS[named], "height": 4.15, "depth": 0.5, "look": "earth", "piece": named.get_slice("/", 2).get_slice(":", 0)}
	rows[POST] = {"path": "", "width": WIDTHS[POST], "height": 4.15, "depth": 1.0}
	return rows

func own_plans() -> void:
	JsonFile._kept["fixed:" + HouseKitRoofs.PATH] = [0, 0, {"roofs": {}, "houses": {}}]

func roofs() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "roofs")

func roofed(map: MapCatalogue, id: String) -> void:
	roofs()[id] = {"frame": str(map.layout.frame_of(id)), "size": [1.0, 1.0], "beside": {}}

func elven_town(inside: String, street: String) -> MapCatalogue:
	var map := town(way_row(inside, street))
	map.derived_set(BuildingIndex.PLANS, &"current", {})
	map.layout.ground.building_sockets = {}
	var sides := RoofedSides.new()
	sides.kit_meshes = facts()
	BakedEdges.of(map).bake_pieces = sides
	return map

func side_as_baked(length: float, with_way: bool) -> Array[Array]:
	var pieces: Array[Array] = [[POST, -length * 0.5, 1.0], [POST, length * 0.5, 1.0]]
	var stretch := (length - 4.0) * 0.5 if with_way else length
	var steps := maxi(1, floori(stretch / 2.0 + 0.5))
	var step := stretch / steps
	for start: float in ([-length * 0.5, 2.0] if with_way else [-length * 0.5]):
		var at := start
		var halved := steps % 2 == 1
		if halved and start > 0.0:
			pieces.append([HALF, at + step * 0.5, step / 2.0])
			at += step
		for i: int in floori(steps / 2.0):
			pieces.append([WHOLE, at + step, step / 2.0])
			at += step * 2.0
		if halved and start < 0.0:
			pieces.append([HALF, at + step * 0.5, step / 2.0])
	if with_way:
		pieces.append([GATE, 0.0, 1.0])
	return pieces

func groups_of(pieces: Array[Array], middle: Vector3, tangent: Vector3) -> Dictionary:
	var poses: Dictionary = {}
	for piece: Array in pieces:
		var named: Array[String] = [str(piece[0])]
		if WIDTHS.has(named[0] + ":lining"):
			named.append(named[0] + ":lining")
		for mesh_name: String in named:
			var along: float = piece[1]
			var stretched: float = piece[2]
			var wide := stretched if mesh_name in [GATE, POST] else stretched * ClosedBays.LAPPED
			if not poses.has(mesh_name):
				poses[mesh_name] = []
			(poses[mesh_name] as Array).append(Transform3D(Basis(tangent * wide, Vector3.UP, tangent.cross(Vector3.UP) * 0.5), middle + tangent * along))
	var groups: Dictionary = {}
	for mesh_name: String in poses:
		groups[mesh_name] = ClosedBays.laid([mesh_name, ["", -1.0, "earth", [1.0, 1.0, 1.0]], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], mesh_name, poses[mesh_name])
	return groups

func bays_for(length: float, tangent: Vector3) -> ClosedBays:
	var bays := ClosedBays.new()
	bays.middle = Vector3(20.0, 0.0, -12.0)
	bays.tangent = tangent
	bays.half = length * 0.5
	bays.door = GATE
	bays.meshes = facts()
	return bays

func laid_out(groups: Dictionary, bays: ClosedBays) -> Array[Array]:
	var found: Array[Array] = []
	for row: Array in groups.values():
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			var span := pose.basis.x.length() * WIDTHS[str(row[0])] / (1.0 if str(row[0]) in [GATE, POST] else ClosedBays.LAPPED)
			found.append([str(row[0]), snappedf((pose.origin - bays.middle).dot(bays.tangent), 0.01), snappedf(span, 0.01)])
	found.sort()
	return found

func walls_in(laid: Array[Array], lining: bool) -> Array[Array]:
	return laid.filter(func(piece: Array) -> bool: return str(piece[0]).ends_with(":lining") == lining and piece[0] != POST)

func stands_of(walls: Array[Array]) -> Array:
	var stands: Array = walls.map(func(piece: Array) -> Array: return [piece[1], piece[2]])
	stands.sort()
	return stands

func closed_like_a_side_without_a_way() -> void:
	for tangent: Vector3 in [Vector3.RIGHT, Vector3.FORWARD]:
		for length: float in [8.0, 12.0, 16.0, 24.0]:
			var bays := bays_for(length, tangent)
			var closed := laid_out(bays.over(groups_of(side_as_baked(length, true), bays.middle, tangent)), bays)
			var said := "a side of %d with a hidden way" % int(length)
			check(not closed.any(func(piece: Array) -> bool: return piece[0] in [GATE, HALF, HALF + ":lining"]), said + ": no doorway and no half panel is left")
			check_eq(closed.filter(func(piece: Array) -> bool: return piece[0] == POST).size(), 2, said + ": its posts stay")
			for lining: bool in [false, true]:
				var walls := walls_in(closed, lining)
				var whole := walls_in(laid_out(groups_of(side_as_baked(length, false), bays.middle, tangent), bays), lining)
				check_eq(stands_of(walls), stands_of(whole),
					said + ": its bays stand where those of a side without a way do%s" % (", the linings too" if lining else ""))
				var stood := walls_in(laid_out(groups_of(side_as_baked(length, true), bays.middle, tangent), bays), lining).filter(func(piece: Array) -> bool: return str(piece[0]).trim_suffix(":lining") == WHOLE)
				check(stood.all(func(piece: Array) -> bool: return walls.has(piece)), said + ": the bays beside it stay as they are")
				check(walls.all(func(piece: Array) -> bool: return stood.has(piece) or str(piece[0]).trim_suffix(":lining") == PLAIN_BAY), said + ": what fills it is the plain wall")

func closed_in_two_tiles() -> void:
	for length: float in [8.0, 12.0, 16.0]:
		var bays := bays_for(length, Vector3.RIGHT)
		var pieces := side_as_baked(length, true)
		var low: Array[Array] = pieces.filter(func(piece: Array) -> bool: return piece[1] < 0.0)
		var high: Array[Array] = pieces.filter(func(piece: Array) -> bool: return piece[1] >= 0.0)
		var parts := laid_out(bays.over(groups_of(low, bays.middle, bays.tangent)), bays)
		parts.append_array(laid_out(bays.over(groups_of(high, bays.middle, bays.tangent)), bays))
		parts.sort()
		check_eq(parts, laid_out(bays.over(groups_of(pieces, bays.middle, bays.tangent)), bays), "a side of %d over the seam of two tiles closes as in one" % int(length))

func scaled_bays() -> void:
	for unit: float in [0.5, sqrt(0.5), 1.0]:
		for length: float in [8.0, 12.0, 16.0, 24.0]:
			var bays := bays_for(length * unit, Vector3.RIGHT)
			var pieces := side_as_baked(length, true)
			for piece: Array in pieces:
				piece[1] *= unit
				piece[2] *= unit
			var closed := laid_out(bays.over(groups_of(pieces, bays.middle, bays.tangent)), bays)
			for lining: bool in [true, false]:
				var walls := walls_in(closed, lining)
				var reach := -bays.half
				var spans := stands_of(walls)
				for span: Array in spans:
					check(absf(span[0] - span[1] * 0.5 - reach) < 0.02, "Scaled bays meet without gaps or overlaps")
					reach = span[0] + span[1] * 0.5
				check(absf(reach - bays.half) < 0.02, "The scaled wall reaches both ends")
func shrunk(pieces: Array[Array], by: float) -> Array[Array]:
	var small: Array[Array] = []
	for piece: Array in pieces:
		small.append([piece[0], float(piece[1]) * by, 1.0 if piece[0] == POST else float(piece[2]) * by])
	return small

func closed_at_any_scale_of_the_house() -> void:
	for by: float in [0.25, 0.44, 0.75]:
		for length: float in [16.0, 24.0, 32.0]:
			var bays := bays_for(length * by, Vector3.RIGHT)
			var closed := walls_in(laid_out(bays.over(groups_of(shrunk(side_as_baked(length, true), by), bays.middle, bays.tangent)), bays), false)
			var covered := 0.0
			var edge := -bays.half
			closed.sort_custom(func(a: Array, b: Array) -> bool: return a[1] - a[2] * 0.5 < b[1] - b[2] * 0.5)
			for piece: Array in closed:
				var from: float = maxf(piece[1] - piece[2] * 0.5, edge)
				var to: float = minf(piece[1] + piece[2] * 0.5, bays.half)
				covered += maxf(to - from, 0.0)
				edge = maxf(edge, to)
			check(covered >= bays.half * 2.0 - 0.1, "a side of %d at %.2f of its size is wall from end to end: %.2f of %.2f" % [int(length), by, covered, bays.half * 2.0])

func short_side_takes_the_front() -> void:
	for kit: String in WallKits.kits():
		var front := TypedRead.arr(WallKits.row(kit), "front")
		var files := TypedRead.dict(WallKits.row(kit), "files")
		if front.is_empty() or not files.has("wall_half"):
			continue
		var bays := ClosedBays.new()
		bays.kits = [kit]
		var plain := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall"))
		var shown := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, str(front[0])))
		bays.meshes = {plain: {}, shown: {}}
		var half_panel := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall_half"))
		bays.outer = true
		check_eq(bays.whole_of(half_panel + ":m"), shown, "%s: a short side towards the open closes with the kit's front" % kit)
		bays.outer = false
		check_eq(bays.whole_of(half_panel), plain, "%s: one between two rooms with its plain wall" % kit)
		for finish: String in [":m", ":lining"]:
			bays.meshes[plain + finish] = {}
			check_eq(bays.whole_of(half_panel + finish), plain + finish, "%s: a half panel%s closes with the same finish" % [kit, finish])
		bays.meshes = {}
		check_eq(bays.whole_of(half_panel), half_panel, "%s: with no whole piece at hand the half panel stays" % kit)

func bay_beside_bay(kit: String, own: String, open: bool) -> Array:
	var bays := ClosedBays.new()
	bays.kits = [kit]
	bays.door = GATE
	bays.outer = open
	var bay := ClosedBays.KIT + WallKits.kit_file(own)
	var half_panel := ClosedBays.KIT + "made/half"
	var plain := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "wall"))
	bays.meshes = {bay: {"width": 4.0}, plain: {"width": 4.0}, half_panel: {"width": 2.0}, GATE: {"width": 4.0}}
	var groups: Dictionary = {}
	for piece: Array in [[bay, [-6.0, 6.0], ClosedBays.LAPPED], [half_panel, [-3.0, 3.0], ClosedBays.LAPPED], [GATE, [0.0], 1.0]]:
		var poses: Array = (piece[1] as Array).map(func(at: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT * float(piece[2]), Vector3.UP, Vector3.BACK), Vector3(at, 0.0, 0.0)))
		groups[piece[0]] = ClosedBays.laid([piece[0], [], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], str(piece[0]), poses)
	bays.half = 8.0
	var found: Array = []
	for row: Array in bays.over(groups).values():
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			found.append([snappedf(pose.origin.x, 0.01), str(row[0]).trim_prefix(ClosedBays.KIT)])
	found.sort()
	return found.map(func(piece: Array) -> String: return piece[1])

func filled_as_an_undisturbed_side() -> void:
	for kit: String in WallKits.kits():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var plain := WallKits.kit_file(TypedRead.text(files, "wall"))
		var front := TypedRead.arr(WallKits.row(kit), "front").map(func(piece: Variant) -> String: return WallKits.kit_file(TypedRead.text(files, str(piece))))
		if TypedRead.text(files, "wall").is_empty() or WallKits.windows().has(TypedRead.text(files, "wall")):
			continue
		for own: Variant in [files.get("wall_detail", "")] + WallKits.variants_of(kit, "wall_detail"):
			var file := WallKits.kit_file(str(own))
			if str(own).is_empty() or file == plain:
				continue
			var leads: bool = not front.is_empty() and front[0] == file
			var shown: String = file if leads else plain
			for open: bool in [false, true]:
				check_eq(bay_beside_bay(kit, str(own), open), [file, shown, shown, file],
					"%s: %s (%s, %s)" % [kit, "the front the bake laid goes on" if leads else "a detail bay is not laid a second time beside itself", file.get_file(), "open" if open else "roofed"])

func one_room_side_keeps_the_front_the_bake_laid() -> void:
	var key := "home:north|"
	for kit: String in WallKits.kits():
		var front := TypedRead.arr(WallKits.row(kit), "front")
		var files := TypedRead.dict(WallKits.row(kit), "files")
		if front.is_empty() or TypedRead.text(files, str(front[0])) == TypedRead.text(files, "wall"):
			continue
		var plain := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall"))
		var leading := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, str(front[0])))
		var half_panel := ClosedBays.KIT + "made/half"
		var map := elven_town("covered", "covered")
		under_skies(map, BakedRooms.OPEN)
		var pieces := BakedEdges.of(map).bake_pieces as SidePieces
		pieces.entrances[key] = [0.0, 4.0, "portal", GATE, {"frame": "kit_doorway"}]
		pieces.kit_meshes[plain] = {"width": 4.0}
		pieces.kit_meshes[leading] = {"width": 4.0}
		pieces.kit_meshes[half_panel] = {"width": 2.0}
		var bays := ClosedBays.of_side(pieces, map, key, HOME_TILE)
		bays.half = 8.0
		bays.kits = [kit]
		var groups: Dictionary = {}
		for piece: Array in [[leading, [-6.0, 6.0], ClosedBays.LAPPED], [half_panel, [-3.0, 3.0], ClosedBays.LAPPED], [GATE, [0.0], 1.0]]:
			var poses: Array = (piece[1] as Array).map(func(at: float) -> Transform3D: return Transform3D(Basis(bays.tangent * float(piece[2]), Vector3.UP, Vector3.BACK), bays.middle + bays.tangent * at))
			groups[piece[0]] = ClosedBays.laid([piece[0], [], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], str(piece[0]), poses)
		var found: Array = []
		for row: Array in bays.over(groups).values():
			for pose: Transform3D in SideKitDraw.poses_of(row[4]):
				found.append(str(row[0]))
		check_eq(found, [leading, leading, leading, leading], "%s: a side named by its roofed room alone closes with the front bays beside the way" % kit)

func under_skies(map: MapCatalogue, lane: String) -> void:
	BakedFixture.room_rows(map, {"home": {"sky": BakedRooms.ROOFED}, "lane": {"sky": lane}, "yard": {"sky": BakedRooms.OPEN}})

func half_panels(bays: ClosedBays, named: String, inward: Vector3) -> Dictionary:
	var groups: Dictionary = {}
	for mesh_name: String in [named, named + ":lining"]:
		var poses: Array = []
		for at: float in [-3.0, 3.0]:
			poses.append(Transform3D(Basis(bays.tangent * ClosedBays.LAPPED, Vector3.UP, inward), bays.middle + bays.tangent * at))
		groups[mesh_name] = ClosedBays.laid([mesh_name, [], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], mesh_name, poses)
	return groups

func short_side_by_the_sky_beyond() -> void:
	for kit: String in WallKits.kits():
		var front := TypedRead.arr(WallKits.row(kit), "front")
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var odd := front.filter(func(piece: Variant) -> bool: return TypedRead.text(files, str(piece)) != TypedRead.text(files, "wall"))
		if odd.is_empty() or not files.has("wall_half"):
			continue
		var plain := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall"))
		var shown := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, str(odd[0])))
		var leading := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, str(front[0])))
		var half_panel := ClosedBays.KIT + WallKits.kit_file(TypedRead.text(files, "wall_half"))
		check(plain != shown, "%s: its front bay is not its plain wall" % kit)
		for sky: String in [BakedRooms.OPEN, BakedRooms.ROOFED]:
			var map := elven_town("covered", "covered")
			under_skies(map, sky)
			var pieces := BakedEdges.of(map).bake_pieces as SidePieces
			for mesh_name: String in [plain, shown, half_panel]:
				for finish: String in ["", ":lining"]:
					pieces.kit_meshes[mesh_name + finish] = {"width": 2.0 if mesh_name == half_panel else 4.0}
			var bays := ClosedBays.of_side(pieces, map, DOOR_EDGE, HOME_TILE)
			bays.half = 4.0
			bays.kits = [kit]
			var closed := bays.over(half_panels(bays, half_panel, RectIndex.side_normal(Grid.SIDES.find("north"))))
			var names := closed.values().map(func(row: Array) -> String: return str(row[0]))
			names.sort()
			var wanted := leading if sky == BakedRooms.OPEN else plain
			check_eq(names, [wanted, wanted + ":lining"], "%s: an 8 m side, the room beyond %s" % [kit, sky])

func names_drawn(map: MapCatalogue) -> Array:
	var tile := tile_of(map)
	var names: Array = tile.get_child(0).get_children().map(func(piece: Node) -> String: return str(piece.name))
	tile.free()
	return names

func tile_of(map: MapCatalogue, edge: String = DOOR_EDGE) -> Node3D:
	var pieces := BakedEdges.of(map).bake_pieces as SidePieces
	var north := Grid.SIDES.find("north")
	var line := SideKitDraw.wall_line(pieces, edge, {"home": true}, map.layout, HOME_TILE)
	var groups := groups_of(side_as_baked(line.w * 2.0, true).filter(func(piece: Array) -> bool: return piece[0] != POST), Vector3(line.x, line.y, line.z),
		Vector3.UP.cross(RectIndex.side_normal(north)))
	var tile := Node3D.new()
	SideKitDraw.new().build(pieces, tile, {"groups": {edge: groups}, "lines": {}, "locals": {}, "tile": HOME_TILE}, map)
	return tile

func halved(map: MapCatalogue) -> bool:
	return names_drawn(map).any(func(named: String) -> bool: return named.contains("wall_half"))

func gated(map: MapCatalogue) -> bool:
	return names_drawn(map).any(func(named: String) -> bool: return named.contains("gate"))

func shows_way(map: MapCatalogue, open: bool, said: String) -> void:
	check_eq(gated(map), open, said + ": the doorway piece %s" % ("is drawn" if open else "is not drawn"))
	check_eq(halved(map), open, said + ": the wall %s" % ("has its doorway" if open else "is whole"))
	for f: String in ["a", "b"]:
		var way := hung(map, f)
		check_eq(way.shown == WayObject.WALLED, not open, "%s, face %s: %s" % [said, f, way.shown])
		check(open or bare(way), "%s, face %s: no frame, leaf, cover or label" % [said, f])
		check(not open or way.shown != WayObject.COVER, "%s, face %s: the doorway is not filled with rock" % [said, f])
		way.get_parent().free()

func states_under_a_roof() -> void:
	for both: bool in [false, true]:
		var map := elven_town("covered", "covered")
		var policy := DiscoveryPolicy.of(map)
		roofed(map, "home")
		if both:
			roofed(map, "lane")
			under_skies(map, BakedRooms.ROOFED)
		var said := "a hidden way %s" % ("between two rooms under a roof" if both else "out of a house with a kit roof")
		policy.configure(map, {}, false)
		shows_way(map, true, said + ", Discovery off")
		policy.configure(map, {}, true)
		shows_way(map, false, said + ", not found")
		var tile := tile_of(map)
		policy.visit("yard")
		check(not SideKitDraw.outdated(tile, map), said + ": a visit elsewhere builds nothing again")
		policy.learn("lane", "south")
		check(SideKitDraw.outdated(tile, map), said + ": the find builds the wall again")
		tile.free()
		shows_way(map, true, said + ", found")
		roofs().erase("home")
		roofs().erase("lane")

func named_by_one_room() -> void:
	var map := elven_town("covered", "open")
	roofed(map, "home")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	shows_way(map, false, "named in the street alone, the house visited")
	policy.visit("lane")
	shows_way(map, true, "named in the street alone, the street visited")
	roofs().erase("home")

func with_loft(at: Array, own: bool) -> MapCatalogue:
	var map := elven_town("covered", "covered")
	map.index_room({"room_id": "loft", "server_id": "", "name": "loft", "attributes": {}, "map_position_enu": at, "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var keys := {"home": "home", "loft": "home" if own else "loft"}
	map.layout.buildings = {"keys": keys, "clusters": {"home": {"rooms": ["home", "loft"] if own else ["home"]}, "loft": {"rooms": ["loft"]}}}
	roofed(map, "loft")
	DiscoveryPolicy.of(map).configure(map, {}, true)
	return map

func ground_room_under_its_upper_room() -> void:
	var over := [1, 0, 1]
	var map := with_loft(over, true)
	check(HouseDoor.house_on(map.layout, "home"), "a ground room under its house's roofed upper room stands in that house")
	shows_way(map, false, "a hidden way out of the ground room, not found")
	DiscoveryPolicy.of(map).learn("lane", "south")
	shows_way(map, true, "a hidden way out of the ground room, found")
	check(not HouseDoor.house_on(map.layout, "lane"), "the street beside it is no house")
	roofs().erase("loft")
	check(not HouseDoor.house_on(map.layout, "home"), "no roof of the kit over the upper room, none over the ground room")
	for said: Array in [[over, false, "under another house's roof"], [[2, 0, 1], true, "with the upper room beside it, not over it"], [[2, 0, 0], true, "beside a roofed room of its own floor"]]:
		var apart := with_loft(said[0], said[1])
		check(not HouseDoor.house_on(apart.layout, "home"), "a room %s has no roof of the kit" % said[2])
		check(halved(apart), "a room %s keeps its doorway and cover" % said[2])
		roofs().erase("loft")

func other_walls_keep_their_cover() -> void:
	var map := elven_town("covered", "covered")
	DiscoveryPolicy.of(map).configure(map, {}, true)
	check(halved(map), "a wall of no house keeps its doorway")
	var way := hung(map, "b")
	check_eq(way.shown, WayObject.COVER, "and the cover in it")
	way.get_parent().free()

func own_cover_in_a_kit_doorway() -> void:
	var map := elven_town("covered", "")
	((BakedEdges.of(map).bake_pieces as SidePieces).entrances[DOOR_EDGE] as Array)[4] = {"frame": "kit_doorway"}
	var said := "our own cover in the kit's doorway, the far face open"
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	shows_way(map, true, said + ", Discovery off")
	policy.configure(map, {}, true)
	shows_way(map, false, said + ", nothing known")
	policy.visit("home")
	shows_way(map, false, said + ", only its own room visited")
	policy.visit("lane")
	shows_way(map, true, said + ", the open room visited")
	policy.configure(map, {}, true)
	policy.learn("home", "north")
	shows_way(map, true, said + ", found")

func told_from_another_tile() -> void:
	var map := elven_town("covered", "")
	roofed(map, "home")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = BakedEdges.of(map).bake_pieces as SidePieces
	draw.pieces.forget_tiles_of("lane")
	var tile := tile_of(map)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	draw.add_child(tile)
	draw.built[HOME_TILE] = tile
	draw.masks[HOME_TILE] = PackedByteArray()
	draw.follow_discovery()
	check(not draw.outdated_tiles.has(HOME_TILE), "nothing learnt, the wall stands")
	policy.visit("lane")
	draw.follow_discovery()
	check(draw.outdated_tiles.has(HOME_TILE), "a visit to the room beyond, whose own walls lie in another tile, builds the wall again")
	draw.free()
	roofs().erase("home")

func legend_home_faces() -> void:
	var map := elven_town("", "")
	var split := "home:north|"
	map.layout.frames.frame_of["lane"] = &"other"
	map.layout.frames.spaces[&"other"] = {"display": "portal"}
	check_eq(SideKitDraw.readings(map, [split]).size(), 1, "an ordinary portal keeps its wall")
	map.layout.frames.spaces[&"other"] = {"display": SpaceSchema.LEGEND_HOME}
	var readings := SideKitDraw.readings(map, [split])
	check_eq(readings.size(), 2, "a legend home has a closed wall behind the doorway")
	check_eq(SideKitDraw.readings(map, [DOOR_EDGE]).size(), 1, "a shared wall keeps both faces")
	map.layout.rects.centres["yard"] = map.layout.centre_of("home") + Vector2(0.0, 1.0)
	var pieces := BakedEdges.of(map).bake_pieces as SidePieces
	pieces.edge_index[split] = 0
	pieces.entrances[split] = pieces.entrances[DOOR_EDGE]
	var tile := tile_of(map, split)
	check_eq(tile.get_child_count(), 2, "the split wall has a front and a backing")
	for holder: Node in tile.get_children():
		var walled := str(holder.name).ends_with(SideKitDraw.WALLED_READING)
		var has_gate := holder.get_children().any(func(piece: Node) -> bool: return str(piece.name).contains("gate"))
		check(holder.get_child_count() > 0 and has_gate != walled, "only the front wall carries the gate")
		check_eq(InsideOnly.shows(holder, "home"), not walled, "the exit side shows the gate")
		check_eq(InsideOnly.shows(holder, "home", "yard"), walled, "only wall from the far side")
	tile.free()
	var gate := hung(map, "a")
	var returning := hung(map, "b")
	for open: bool in [true, false]:
		gate.draw_state(open, true)
		returning.draw_state(open, true)
		check(InsideOnly.shows(gate, "home") and not InsideOnly.shows(gate, "yard"), "the gate follows the exit side even while open")
		check(InsideOnly.shows(returning, "lane") and not InsideOnly.shows(returning, "home"), "the other space keeps its own way back")
	InsideOnly.blind(gate, PackedStringArray(["home"]), false)
	check(not InsideOnly.shows(gate, "home"), "discovery still hides an unknown way")
	InsideOnly.blind(gate, PackedStringArray(), false)
	check(not InsideOnly.shows(gate, "yard"), "discovery cannot reveal the back")
	gate.get_parent().free()
	returning.get_parent().free()
	map.index_room({"room_id": "loft", "server_id": "", "name": "loft", "attributes": {}, "map_position_enu": [1, 0, 1], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var blank := InsideOnly.between(map.layout, "lane", "south", "home", false)
	check(blank.behind("lane"), "a one-way portal never draws a return door")
	var up := InsideOnly.between(map.layout, "home", "up", "lane")
	var down := InsideOnly.between(map.layout, "loft", "down", "lane")
	check(up.behind("loft") and not up.behind("home"), "the hatch up is seen from below")
	check(down.behind("home") and not down.behind("loft"), "the trapdoor is seen from above")

func run() -> void:
	own_plans()
	legend_home_faces()
	closed_like_a_side_without_a_way()
	closed_in_two_tiles()
	scaled_bays()
	closed_at_any_scale_of_the_house()
	short_side_takes_the_front()
	filled_as_an_undisturbed_side()
	short_side_by_the_sky_beyond()
	one_room_side_keeps_the_front_the_bake_laid()
	states_under_a_roof()
	named_by_one_room()
	ground_room_under_its_upper_room()
	other_walls_keep_their_cover()
	own_cover_in_a_kit_doorway()
	told_from_another_tile()
	JsonFile.forget()
	print("closed_bays_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
