# tier: fast
extends "res://tests/test_support.gd"

const DOOR_EDGE: String = "home:north|lane:south"
const PLAIN_EDGE: String = "home:south|yard:north"
const HOME_TILE := Vector4i(0, 0, 0, 0)
const DOORWAY_PARTS: Array[String] = ["door", "gate", "door_leaf", "home_dark"]
const TIMBER_ON_THE_WALL: Array[String] = ["brace", "stud", "mid_rail", "top_rail"]
const WALL_STEP: float = 0.05
const WALL_FOOT: float = 0.1

class PlotSides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [DOOR_EDGE, PLAIN_EDGE]
		edge_index = {DOOR_EDGE: 0, PLAIN_EDGE: 1}
		closed = PackedByteArray([1, 1])
		_walls = PackedInt32Array([-1, -1])
		room_a = PackedStringArray(["home", "home"])
		room_b = PackedStringArray(["lane", "yard"])
		_lit.resize(2)
		for room: String in ["home", "lane", "yard"]:
			add_room_tile(room, HOME_TILE)

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		for key: String in edges:
			if "%s:%s" % [id, Grid.SIDES[side]] in key.split("|"):
				return key
		return ""

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func face(room: String, far: String, north: float, dir: String, hidden: String) -> Dictionary:
	return {"room": room, "far": far, "frame": "", "dir": dir, "exit": true, "wall": "kit", "secret": not hidden.is_empty(), "covered": hidden == "covered",
		"cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.5, 0.5]} if hidden == "covered" else null,
		"window": {"at": [0.0, north], "width": 1.4, "height": 2.4, "depth": 0.6}}

func way_row(inside: String, street: String) -> Dictionary:
	return {"key": DOOR_EDGE, "kind": "door", "states": ["open", "closed"], "drawer": WayObject.DRAWER, "frame": {"kind": WayObject.FREE_FRAME, "size": [1.4, 2.4]},
		"leaf": {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [1.4, 2.4]},
		"faces": {"a": face("home", "lane", 8.0, "north", inside), "b": face("lane", "home", -8.0, "south", street)}}

func spans(kinds: Dictionary[float, String]) -> Array:
	var out: Array = []
	var from := -8.0
	for to: float in kinds:
		out.append({"kind": kinds[to], "from": from, "to": to, "face": 7.5})
		from = to
	return out

func town(row: Dictionary, lane_north: int = 1) -> MapCatalogue:
	var map := MapCatalogue.new()
	var plots := {"home": [0, "INDOORS", BakedRooms.ROOFED], "lane": [lane_north, "CITY", BakedRooms.OPEN], "yard": [-1, "CITY", BakedRooms.OPEN]}
	var ways: Dictionary = {} if row.is_empty() else {"home": ["north", "lane"], "lane": ["south", "home"]}
	var skies: Dictionary = {}
	for id: String in plots:
		var plot: Array = plots[id]
		var exits: Dictionary = {}
		if ways.has(id):
			exits[ways[id][0]] = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "", "outgoing": [ways[id][1]]}
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [1, plot[0], 0],
			"fields": {"terrain": [plot[1]]}, "exits": exits})
		skies[id] = {"sky": plot[2]}
	BakedFixture.room_rows(map, skies)
	map.layout.take_grounds({"home": {"f": 0.0}, "lane": {"f": -0.4}, "yard": {"f": -0.4}})
	var edges := BakedEdges.new()
	edges.bake_pieces = PlotSides.new()
	map.set_meta(BakedEdges.HELD, edges)
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {} if row.is_empty() else {DOOR_EDGE: row}
	map.set_meta(&"way_records", file)
	var sockets: Dictionary = {"home": Vector2(0.0, 4.6)}
	map.layout.ground.building_sockets = sockets
	var beams: Array = []
	for out: float in [-8.0, 8.0]:
		beams.append({"key": "rail", "part": "sill_beam", "shape": "box", "role": "exterior", "origin": [0.0, 1.0, out], "size": [15.0, 0.3, 0.3], "material": "timber"})
	var plan: Dictionary = {"family": "timber_house", "rooms": ["home"], "miniature_ground": beams,
		"frames": {"home": {"north": {"way": [], "out": 0.0, "rows": [0]}, "south": {"way": [], "out": 0.0, "rows": [1]}}}}
	var whole := {"spans": spans({-4.0: "wall", 0.0: "wall", 4.0: "wall", 8.0: "wall"}), "way": {}}
	var cut := whole if row.is_empty() else {"spans": spans({-2.0: "wall", 2.0: "gate", 8.0: "wall"}), "way": row}
	map.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home"}, "sockets": sockets,
		"finishes": {"home": {"material": "plank", "lining": "plaster", "colour": "4e8a4e", "offset": [0.0, 0.0], "plan": plan}},
		"courses": {DOOR_EDGE: cut, PLAIN_EDGE: whole}})
	return map

func built(map: MapCatalogue) -> Node3D:
	var tile := Node3D.new()
	SideKitDraw.new().build(PlotSides.new(), tile, {"groups": {DOOR_EDGE: {}, PLAIN_EDGE: {}}, "lines": {}, "locals": {}}, map)
	return tile

func drawn(tile: Node3D, at: int) -> Array:
	var out: Array = []
	for piece: Node in tile.get_child(at).get_children():
		var layer := piece as MultiMeshInstance3D
		var mesh := piece as MeshInstance3D
		var named := piece.get_class() if str(piece.name).begins_with("@") else str(piece.name)
		out.append([named, BatchPoses.of(layer), layer.multimesh.mesh.get_aabb()] if layer != null else [named, mesh.get_aabb() if mesh != null else AABB()])
	return out

func opens_nor_stops(piece: Node) -> bool:
	var of_door := [WayObject.GROUP, WayObject.DOORS_GROUP, InsideOnly.LEAVES, RoomBorders.BARRIER].any(func(group: StringName) -> bool: return piece.is_in_group(group))
	var hung := [Door.META, HouseDoor.WAY, HouseDoor.LEAF].any(func(meta: StringName) -> bool: return piece.has_meta(meta))
	return not of_door and not hung and not (piece is WayObject or piece is CollisionObject3D or piece is CollisionShape3D)

func side_of(map: MapCatalogue) -> Array:
	var tile := built(map)
	var out := drawn(tile, 0)
	tile.free()
	return out

func pavement(map: MapCatalogue, placing: bool = false) -> Array:
	return StreetDressing.pavement_runs("lane", map, placing)[3]

func ground_raised(map: MapCatalogue) -> bool:
	var index := BuildingIndex.new()
	index.catalogue = map
	index.kept_from = HouseDoor.kept_from
	index.renew_approaches()
	return map.layout.ground.building_approaches.has("lane")

func hung(map: MapCatalogue, f: String) -> WayObject:
	var holder := Node3D.new()
	root.add_child(holder)
	var way := WayObject.make(WayRecords.sides(map)[DOOR_EDGE], f)
	holder.add_child(way)
	way.frame_node(Callable())
	way.follow(map, null, DiscoveryPolicy.of(map))
	return way

func bare(way: WayObject) -> bool:
	return way.find_children("*", "Node3D", true, false).all(func(node: Node) -> bool: return not (node as Node3D).is_visible_in_tree())

func looks(map: MapCatalogue, walled: bool, plain: Array, cut: Array, said: String, street_covers: bool = false) -> void:
	check_eq(side_of(map), plain if walled else cut, "%s: the house's side is %s" % [said, "a side without a way" if walled else "drawn as with Discovery off"])
	check_eq(pavement(map).size(), 1 if walled or street_covers else 2, "%s: the pavement before it" % said)
	check_eq(pavement(map, true).size(), 2, "%s: a lamp keeps off the door in every state" % said)
	var shut := walled or street_covers
	check_eq(ground_raised(map), not shut, "%s: the street rises to the threshold" % said)
	check_eq(HouseDoor.known_face(map, "lane", "south").is_empty(), shut, "%s: the street's floor has a way to the door" % said)
	map.layout.doors.way_fronts["lane"] = {3: {"at": Vector2(0.0, -6.0), "size": Vector2(4.0, 2.0)}}
	check_eq(is_equal_approx(RoomExits.way_reach(map, "lane", 3, 6.5), 6.5), shut, "%s: the side's marks stop short of the house" % said)
	map.layout.doors.way_fronts.erase("lane")
	for f: String in ["a", "b"]:
		var way := hung(map, f)
		check_eq(way.shown == WayObject.WALLED, walled, "%s, face %s: %s" % [said, f, way.shown])
		check(way.shown != WayObject.COVER, "%s, face %s: no cover on a wall without a hole" % [said, f])
		check(not walled or bare(way), "%s, face %s: no frame, leaf or label" % [said, f])
		way.get_parent().free()

func run() -> void:
	var bare_town := town({})
	var plain := side_of(bare_town)
	check(plain.any(func(piece: Array) -> bool: return piece[0] == "GroundFrame"), "a side without a way has the house's own frame")
	check_eq(pavement(bare_town).size(), 1, "and a pavement in one run")
	var hidden: Dictionary[String, Array] = {"from both sides": ["covered", "covered"], "from the street": ["", "covered"],
		"from inside": ["covered", ""], "named openly": ["open", "open"],
		"from both sides, named inside": ["open", "covered"], "from both sides, named in the street": ["covered", "open"]}
	for kind: String in hidden:
		var map := town(way_row(str(hidden[kind][0]), str(hidden[kind][1])))
		var policy := DiscoveryPolicy.of(map)
		var secret := kind != "named openly"
		policy.configure(map, {}, false)
		var cut := side_of(map)
		check(cut != plain, "hidden %s, Discovery off: the side has its door" % kind)
		looks(map, false, plain, cut, "hidden %s, Discovery off" % kind)
		policy.configure(map, {}, true)
		looks(map, secret, plain, cut, "hidden %s, not found" % kind)
		policy.visit("lane")
		looks(map, secret and not kind in ["from inside", "from both sides, named in the street"], plain, cut, "hidden %s, the street visited" % kind)
		policy.visit("home")
		looks(map, kind == "from both sides", plain, cut, "hidden %s, the house visited" % kind, str(hidden[kind][1]) == "covered")
		policy.learn("home", "north")
		looks(map, false, plain, cut, "hidden %s, found" % kind)
		policy.configure(map, {}, true)
		policy.learn("lane", "south")
		looks(map, false, plain, cut, "hidden %s, found from the street" % kind)
	found_while_there()
	other_frame()
	not_known_yet()
	open_way_entry()
	no_wall_laid()
	built_again()
	street_face_after_a_visit_inside()
	outside_callers_after_a_visit_inside()
	inside_callers_after_a_visit_outside()
	planned_bays()
	a_rooms_own_leaf()
	homes_on_the_land()
	shared_side()
	corner_posts_of_a_neighbour()
	print("hidden_house_side_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func found_while_there() -> void:
	var map := town(way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = PlotSides.new()
	var tile := built(map)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	draw.add_child(tile)
	draw.built[HOME_TILE] = tile
	draw.masks[HOME_TILE] = PackedByteArray()
	draw.follow_discovery()
	policy.visit("yard")
	draw.follow_discovery()
	check(not draw.outdated_tiles.has(HOME_TILE), "a visit that tells nothing of the door leaves the wall standing")
	var way := hung(map, "b")
	check_eq(way.shown, WayObject.WALLED, "the door is not found yet")
	policy.learn("home", "north")
	check(way.shown not in [WayObject.WALLED, WayObject.COVER], "found while standing there, the way shows at once: %s" % way.shown)
	draw.follow_discovery()
	check(draw.outdated_tiles.has(HOME_TILE), "and the wall is built again with its door")
	way.get_parent().free()
	draw.free()

func other_frame() -> void:
	var map := town(way_row("covered", "covered"))
	map.layout.frames.frame_of["lane"] = &"valley"
	DiscoveryPolicy.of(map).configure(map, {}, true)
	var row: Dictionary = WayRecords.sides(map)[DOOR_EDGE]
	check(HouseDoor.walled_up(map, row, "home"), "the house's own wall closes")
	check(not HouseDoor.walled_up(map, row, "lane"), "the wall of a room in another frame is not the house's: its cover stays")

func entry_width(map: MapCatalogue) -> float:
	var view := MapRoomView.new()
	view.id = "lane"
	view.terrain = "CITY"
	view.shell_facts = RoomWalls.new()
	for side: int in Grid.SIDES.size():
		view.shell_facts.sides.append({ShellFacts.SEGMENTED: false, ShellFacts.KIND: "none", ShellFacts.DOOR: false, ShellFacts.OPENING: false})
	var site := RoomAttach.frontage(view, RoomAttach.WallSearch.new(map, "lane"))
	view.free()
	var widths: Vector4 = site.get("entry_half_widths", Vector4.ZERO)
	return widths[3]

func open_way_entry() -> void:
	var map := town(way_row("", ""))
	var policy := DiscoveryPolicy.of(map)
	for on: bool in [false, true]:
		policy.configure(map, {}, on)
		check(entry_width(map) > 0.0, "a way that is secret on neither face gets its trodden entry, Discovery %s" % ("on" if on else "off"))

func not_known_yet() -> void:
	for street: String in ["covered", ""]:
		var map := town(way_row("covered", street))
		map.layout.buildings = {"keys": {"home": "home"}, "clusters": {}}
		var plans: Dictionary = {"home": {"rooms": ["home"], "offsets": [[0.0, 0.0]], "finish": {"material": "plank"}, "wall_top": 4.6}}
		var policy := DiscoveryPolicy.of(map)
		for on: bool in [false, true]:
			policy.configure(map, {}, on)
			var index := BuildingIndex.new()
			index.configure(map, plans)
			var said := "a house nobody entered, its street face %s, Discovery %s" % ["hidden" if street == "covered" else "open", "on" if on else "off"]
			check_eq(index.fits("home", ["home"], [[0.0, 0.0]], Vector2.ONE), true, said + ": its plan may stand")
			check(not map.layout.ground.building_sockets.has("home"), said + ": it stands without a plan here")
			check_eq(pavement(map).size(), 1 if on else 2, said + ": the pavement before it")
			check_eq(entry_width(map), 0.0, said + ": a secret way leaves no trodden entry")
			var way := hung(map, "b")
			check(way.shown != WayObject.WALLED, said + ": a wall without a plan keeps what fills its hole")
			way.get_parent().free()
		policy.learn("home", "north")
		check_eq(pavement(map).size(), 2, "found, the pavement opens without a plan too")

func take_wall(map: MapCatalogue, kind: String) -> void:
	var courses := BuildingIndex.resolved(map, "courses")
	match kind:
		"no course":
			courses.erase(DOOR_EDGE)
		"no wall in its course":
			courses[DOOR_EDGE] = {"spans": spans({8.0: "gap"}), "way": {}}
		_:
			(BakedEdges.of(map).bake_pieces as SidePieces).inside_only[DOOR_EDGE] = ["home"]

func no_wall_laid() -> void:
	for kind: String in ["no course", "no wall in its course", "a model's wall seen from inside only"]:
		var map := town(way_row("covered", "covered"))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		check(HouseDoor.walled_up(map, WayRecords.sides(map)[DOOR_EDGE], "home"), "with its wall laid the side closes")
		take_wall(map, kind)
		var way := hung(map, "b")
		check_eq(way.shown, WayObject.COVER, "%s: the hole keeps its cover" % kind)
		check_eq(pavement(map).size(), 1, "%s: the pavement is whole all the same" % kind)
		policy.learn("home", "north")
		check(way.shown != WayObject.COVER, "%s: found, the cover goes" % kind)
		way.get_parent().free()
		var seen := town(way_row("", "covered"))
		DiscoveryPolicy.of(seen).configure(seen, {}, true)
		take_wall(seen, kind)
		DiscoveryPolicy.of(seen).visit("home")
		var street := hung(seen, "b")
		check_eq(street.shown, WayObject.COVER, "%s: a visit to the house does not take the street's cover away" % kind)
		street.get_parent().free()

func built_again() -> void:
	var map := town(way_row("", "covered"))
	var none: Array[String] = []
	var home: Array[String] = ["home"]
	var lane: Array[String] = ["lane"]
	var both: Array[String] = ["home", "lane"]
	check_eq(DiscoveryNeighbours.behind_hidden_ways(map, lane, none), none, "a visit on the side that hides the door builds no room again")
	for said: Array in [[home, none, "a visit on the side that shows it"], [none, home, "a find from the house"], [none, lane, "a find from the street"]]:
		var again: Array[String] = DiscoveryNeighbours.behind_hidden_ways(map, said[0], said[1])
		again.sort()
		check_eq(again, both, "%s builds both rooms again" % said[2])

func seen_from(map: MapCatalogue, room: String) -> Array:
	var tile := built(map)
	var out := []
	for at: int in tile.get_child_count():
		var holder := tile.get_child(at)
		if str(holder.name).contains("home_north") and InsideOnly.shows(holder, room):
			out.append_array(drawn(tile, at))
	tile.free()
	return out

func framed(look: Array) -> bool:
	return look.any(func(piece: Array) -> bool: return piece[0] == "GroundFrame")

func door_framed(row: Dictionary, way := [0.0, 8.0, 1.4, 2.4]) -> MapCatalogue:
	var map := town(row)
	var plan := TypedRead.dict(TypedRead.dict(BuildingIndex.resolved(map, "finishes"), "home"), "plan")
	TypedRead.dict(TypedRead.dict(TypedRead.dict(plan, "frames"), "home"), "north")["way"] = way
	DiscoveryPolicy.of(map).configure(map, {}, true)
	return map

func street_face_after_a_visit_inside() -> void:
	var map := door_framed(way_row("open", "covered"))
	var before := seen_from(map, "lane")
	check(not before.is_empty() and not framed(before), "covered in the street, not found: no door frame there")
	DiscoveryPolicy.of(map).visit("home")
	var after := seen_from(map, "lane")
	check(not framed(after), "open inside and visited, not found: still no door frame in the street")
	check_eq(after, before, "and the street's wall is as before the visit")
	check(framed(seen_from(map, "home")), "the house's own side has its door frame")
	DiscoveryPolicy.of(map).learn("home", "north")
	check(framed(seen_from(map, "lane")), "found, the street has the door frame")
	check(framed(seen_from(door_framed(way_row("open", "open")), "lane")), "a way both faces describe openly keeps its frame")
	var plain := door_framed(way_row("open", "covered"), [])
	var stood := seen_from(plain, "lane")
	check(framed(stood), "a frame planned round no way stands in the street")
	DiscoveryPolicy.of(plain).visit("home")
	check_eq(seen_from(plain, "lane"), stood, "and it stands after the visit inside")

func doorway_part(room: String, side: String, far: float) -> Dictionary:
	var beam := {"key": "head", "part": "sill_beam", "shape": "box", "role": "exterior", "origin": [0.0, 2.6, far], "size": [5.0, 0.3, 0.3], "material": "timber"}
	return {"side": side, "out": 0.0, "ground": [beam], "frames": {room: {side: {"way": [0.0, far, 1.4, 2.4], "out": 0.0, "rows": [0]}}}, "ways": [room], "front": "", "hung": []}

func make_whole(plan: Dictionary, room: String) -> void:
	var frames := {}
	for side: String in Grid.SIDES:
		frames[side] = {"way": [], "out": 0.0, "rows": [0]}
	plan.merge({"key": room, "rooms": [room], "whole": true, "body": [8.0, 8.0, 8.0, 8.0], "frames": {room: frames}}, true)

func shared_side_town(row: Dictionary) -> MapCatalogue:
	var map := town(row)
	var sockets: Dictionary = BuildingIndex.resolved(map, "sockets")
	sockets["lane"] = Vector2(0.0, 4.6)
	var finishes: Dictionary = BuildingIndex.resolved(map, "finishes")
	var home: Dictionary = finishes["home"]["plan"]
	var lane := home.duplicate(true)
	make_whole(lane, "lane")
	if not row.is_empty():
		home[HouseWays.DOORS] = [doorway_part("home", "north", 8.0)]
		lane[HouseWays.DOORS] = [doorway_part("lane", "south", -8.0)]
	finishes["lane"] = {"material": "plank", "lining": "plaster", "colour": "4e8a4e", "offset": [0.0, 0.0], "plan": lane}
	var courses: Dictionary = BuildingIndex.resolved(map, "courses")
	var course := TypedRead.dict(courses, DOOR_EDGE).duplicate()
	courses[DOOR_EDGE] = course
	course[SharedSides.BESIDE] = {"home": {"spans": course["spans"], "way": course["way"]}}
	DiscoveryPolicy.of(map).configure(map, {}, true)
	return map

func own_wall(map: MapCatalogue, room: String) -> Array:
	var tile := built(map)
	var out := []
	for at: int in tile.get_child_count():
		var holder := tile.get_child(at)
		if holder.get_meta(SharedSides.OWNER_META) == "home" and InsideOnly.shows(holder, room):
			out.append_array(drawn(tile, at))
	tile.free()
	return out

func shared_side() -> void:
	for kind: Array in [["covered", "covered"], ["open", "covered"]]:
		var map := shared_side_town(way_row(str(kind[0]), str(kind[1])))
		var closed := shared_side_town({})
		var said := "a shared side, %s and %s" % kind
		for visited: String in ["", "lane", "home"]:
			if not visited.is_empty():
				DiscoveryPolicy.of(map).visit(visited)
				DiscoveryPolicy.of(closed).visit(visited)
			var wall := own_wall(map, "lane")
			var state := "%s, %s" % [said, "nothing visited" if visited.is_empty() else visited + " visited"]
			check(framed(wall), "%s: the neighbour's wall has its frame" % state)
			check_eq(wall, own_wall(closed, "lane"), "%s: the opening follows what the player knows" % state)
		DiscoveryPolicy.of(map).learn("home", "north")
		var found := own_wall(map, "lane")
		check(framed(found), "%s, found: the neighbour's wall has a frame" % said)
		check(found != own_wall(closed, "lane"), "%s, found: the opening follows what the player knows" % said)

func corner_posts_of_a_neighbour() -> void:
	var map := shared_side_town({})
	var courses := BuildingIndex.resolved(map, "courses")
	var course := TypedRead.dict(courses, PLAIN_EDGE).duplicate()
	courses[PLAIN_EDGE] = course
	course[SharedSides.BESIDE] = {"lane": {SharedSides.JOINTS: [Vector3.ZERO], SharedSides.VIEWERS: PackedStringArray(["lane"])}}
	BuildingIndex.in_use(map)[SharedSides.HOSTS] = SharedSides.hosts(courses)
	check_eq(SharedSides.hosts_of(map, ["lane"]), ["home"] as Array[String], "the side that carries a neighbour's posts is looked at again with the neighbour")
	check_eq(SharedSides.hosts_of(map, ["yard"]), [] as Array[String], "a room at the side itself asks for no other")
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = PlotSides.new()
	var posed := {"edges": PackedInt32Array([1])}
	var lent := SharedSides.bit_of(map, PLAIN_EDGE, "lane")
	for told: String in ["", "lane", "home"]:
		if not told.is_empty():
			DiscoveryPolicy.of(map).visit(told)
		draw.pieces.forget_lit()
		var mask: int = draw.mask_of(HOME_TILE, posed)[0]
		var said := "nothing visited" if told.is_empty() else told + " visited"
		check_eq(mask & lent != 0, SharedSides.known(map, "lane"), "%s: the neighbour's posts follow the neighbour" % said)
		check_eq(SideDraw.side_shown(mask), SharedSides.known(map, "home") or SharedSides.known(map, "yard"), "%s: the house's own wall follows the house" % said)
	draw.free()

func outside_callers_after_a_visit_inside() -> void:
	var map := town(way_row("", "covered"))
	map.layout.frames.spaces[&"house"] = {"display": SpaceSchema.LEGEND_HOME, "legend_house": true, "front": {"to": "home"}}
	var window := MapWindow.new()
	window.catalogue = map
	var plan := {"doors": [{"side": "north", "ways": ["home"]}]}
	var face_of_the_house := PackedStringArray([DOOR_EDGE + " a"])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check_eq(HouseWays.known_on(map, plan, "north").size(), 0, "after a visit inside, the house's front has no door part for the covered way")
	check_eq(HouseFronts.open_ways(map, face_of_the_house).size(), 0, "nor does a far house hang its front")
	var unfound := window.local_spaces.drawn_signature(&"house")
	policy.learn("home", "north")
	check_eq(HouseWays.known_on(map, plan, "north").size(), 1, "found, the house's front has its door")
	check_eq(HouseFronts.open_ways(map, face_of_the_house).size(), 1, "and the far house hangs it")
	check(window.local_spaces.drawn_signature(&"house") != unfound, "and the house standing there is built again")
	window.free()
	var row := way_row("", "covered")
	for face_name: String in row["faces"]:
		row["faces"][face_name].erase("window")
	var windowless := town(row)
	DiscoveryPolicy.of(windowless).configure(windowless, {}, true)
	DiscoveryPolicy.of(windowless).visit("home")
	check(HouseDoor.kept_from_outside(windowless, "home", "north"), "a way without a window is kept from outside as well")
	DiscoveryPolicy.of(windowless).learn("home", "north")
	check(not HouseDoor.kept_from_outside(windowless, "home", "north"), "until it is found")
	var inner := town(way_row("covered", ""))
	DiscoveryPolicy.of(inner).configure(inner, {}, true)
	DiscoveryPolicy.of(inner).visit("lane")
	check_eq(HouseWays.known_on(inner, plan, "north").size(), 1, "a way open to the street shows on the front, however it is covered inside")

func inside_callers_after_a_visit_outside() -> void:
	var row := way_row("covered", "")
	var map := town(row, 3)
	BakedFixture.room_rows(map, {"home": {"sky": BakedRooms.UNDERGROUND}, "lane": {"sky": BakedRooms.ROOFED, "look_sky": BakedRooms.ROOFED}, "yard": {"sky": BakedRooms.ROOFED}})
	map.layout.frames.frame_of["lane"] = &"valley"
	var facts := {"room": "home", "way": row, "runs": [1], "shut_runs": [2]}
	var north := Grid.SIDES.find("north")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	check_eq(MapRoomView.shell_blind(map, "home", north).size(), 1, "with Discovery off, the dark stands behind the way's opening")
	policy.configure(map, {}, true)
	policy.visit("lane")
	check_eq(MapRoomView.shell_blind(map, "home", north).size(), 0, "after a visit outside, the covered room has no dark behind its wall")
	check_eq(RoomBuild.runs_of(map, facts), [2], "and its ceiling's edge runs on past the covered way")
	policy.learn("home", "north")
	check_eq(MapRoomView.shell_blind(map, "home", north).size(), 1, "found, the dark stands behind the opening")
	check_eq(RoomBuild.runs_of(map, facts), [1], "and the ceiling's edge leaves the way clear")

func keys_of(plan: Dictionary) -> Array:
	return TypedRead.arr(plan, "placements").map(func(piece: Dictionary) -> String: return str(piece["key"]))

func planned_bays() -> void:
	var bay: Array = [{"key": "front/bay/door", "part": "door"}, {"key": "leaf/0", "part": "door_leaf"}]
	var wall := {"key": "front/bay/shut", "part": "wall", "face": "front", "drops": ["leaf/0"]}
	var front: Array = [[0, 0], Grid.SIDES.find("north"), [0, 1], "door", "home"]
	var doored := ["front/bay/door", "leaf/0"]
	for kind: String in ["covered", "open"]:
		var map := town(way_row(kind, kind))
		var policy := DiscoveryPolicy.of(map)
		var plan := {"placements": bay, "shut": [wall]}
		var named := {"placements": bay, "shut": [wall.merged({"way": ["home", "north"]})]}
		var unfound: Array = ["front/bay/shut"] if kind == "covered" else doored
		for on: bool in [false, true]:
			policy.configure(map, {}, on)
			check_eq(keys_of(HouseKitCrown.front_shut(map, plan, front)), unfound if on else doored, "%s, Discovery %s: the front bay" % [kind, on])
			check_eq(keys_of(HouseKitCrown.shut_bays(map, named)), unfound if on else doored, "%s, Discovery %s: a bay that names its way" % [kind, on])
		var emptied := {"placements": bay, "shut": [wall.merged({"way": ["home", "north"], "drops": ["leaf/0", "front/bay/door"]}, true)]}
		check_eq(keys_of(HouseKitCrown.shut_bays(map, emptied)), unfound, "%s: a bay whose every piece gives way still gets its wall" % kind)
		policy.learn("home", "north")
		check_eq(keys_of(HouseKitCrown.front_shut(map, plan, front)), doored, "%s, found: the front bay has its door" % kind)
		check_eq(keys_of(HouseKitCrown.shut_bays(map, named)), doored, "%s, found: so has the bay that names its way" % kind)

func a_rooms_own_leaf() -> void:
	var plan := TypedRead.dict_of(JsonFile.fixed("res://data/house_kit/plain/hut-plank-kept-0.0.blind.front.json"))
	var made := func(rooms: Array) -> int:
		var count := 0
		for piece: Dictionary in TypedRead.arr(HouseKitCrown.room_leaf(plan, rooms), "placements"):
			count += TypedRead.arr(piece, "fittings").filter(func(row: Dictionary) -> bool: return row.get("material") == "cloth").size()
		return count
	check(made.call(["117248"]) > 0, "the forest shelter's door has its cloth")
	check_eq(made.call(["1"]), 0, "a house of the same design elsewhere has none")

func homes_on_the_land() -> void:
	var held := TypedRead.dict_of(JsonFile.fixed(WholeHouse.HOUSES))
	var outsides := TypedRead.dict(held, WholeHouse.OUTSIDES)
	var switched := 0
	for house: Dictionary in TypedRead.arr(held, "houses"):
		var space := TypedRead.text(house, "frame")
		if not outsides.has(space):
			continue
		var room := str(TypedRead.arr(house, "rooms")[0])
		var inside := TypedRead.dict_of(JsonFile.fixed(WholeHouse.FOLDER + TypedRead.text(house, "design") + ".json"))
		var row := HouseKitCrown.outer_row(space)
		for state: Dictionary in TypedRead.arr(inside, "doors"):
			var side := TypedRead.text(state, "side")
			if on_side(TypedRead.arr(row, "placements"), room, side).any(of_doorway):
				switched += 1
				home_on_the_land(row, room, side)
	check(switched > 0, "homes with a side that has a shut state and a doorway are measured")
	print("sides measured in both states: %d" % switched)

func home_on_the_land(row: Dictionary, room: String, side: String) -> void:
	var said := "%s %s" % [room, side]
	var facing: String = Grid.SIDES[(Grid.SIDES.find(side) + 2) % 4]
	var map := town({})
	var file := WayRecords.new()
	file.found = true
	var way := way_row("covered", "covered")
	way["key"] = "%s:%s|lane:%s" % [room, side, facing]
	way["faces"] = {"a": face(room, "lane", 8.0, side, "covered"), "b": face("lane", room, -8.0, facing, "covered")}
	file.side_rows = {way["key"]: way}
	map.set_meta(&"way_records", file)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var all := TypedRead.arr(row, "placements")
	check_eq(HouseKitCrown.shut_bays(map, row)["placements"], all, "%s: Discovery off, the house stands as drawn" % said)
	policy.configure(map, {}, true)
	var shut := TypedRead.arr(HouseKitCrown.shut_bays(map, row), "placements")
	check(HouseDoor.kept_from_outside(map, room, side), "%s: the side is in its shut state" % said)
	var opened := on_side(all, room, side)
	var wall := on_side(shut, room, side)
	check_eq(keys_in(wall.filter(of_doorway)), [], "%s, shut: no part of a doorway is left" % said)
	check_eq(shut.filter(func(piece: Dictionary) -> bool: return not piece in wall), all.filter(func(piece: Dictionary) -> bool: return not piece in opened), "%s, shut: the rest of the house is the same" % said)
	var panes := wall.filter(is_glass)
	check_eq(panes.map(size_of), opened.filter(is_glass).map(size_of), "%s, shut: the wall has the windows of the house" % said)
	if not panes.is_empty():
		var middle: float = panes.reduce(func(sum: float, piece: Dictionary) -> float: return sum + middle_of(along(piece, side)), 0.0) / panes.size()
		var even := is_equal_approx(snappedf(middle, WALL_FOOT), 0.0) or absf(middle - middle_of(span_of(wall.filter(is_plinth), side))) < WALL_STEP
		check(even, "%s, shut: the windows stand evenly, as in a wall without a doorway" % said)
	var keys := keys_in(shut)
	check(keys.all(func(key: String) -> bool: return keys.count(key) == 1), "%s, shut: no piece is laid twice" % said)
	var foot := wall.filter(is_plinth)
	check_eq(foot.size(), 1, "%s, shut: the plinth is one run" % said)
	if foot.size() == 1:
		var run_open := span_of(opened.filter(is_plinth), side)
		check(span_of(foot, side).is_equal_approx(run_open), "%s, shut: the plinth runs from end to end" % said)
	for name: String in ["part", "material", "colour"]:
		var plain := {}
		for piece: Dictionary in all:
			if not of_doorway(piece):
				plain[piece.get(name)] = true
		check(wall.all(func(piece: Dictionary) -> bool: return plain.has(piece.get(name))), "%s, shut: every %s is one of the rest of the house" % [said, name])
	check_eq(gaps_in(wall, side), [], "%s, shut: the wall is whole" % said)
	policy.learn(room, side)
	var found := TypedRead.arr(HouseKitCrown.shut_bays(map, row), "placements")
	check_eq(found, all, "%s, open: the house stands as drawn" % said)
	var open_side := on_side(found, room, side)
	check_eq(open_side.filter(func(piece: Dictionary) -> bool: return piece["part"] == "door_leaf").size(), 1, "%s, open: one leaf hangs" % said)
	check_eq(open_side.filter(func(piece: Dictionary) -> bool: return piece["part"] in ["door", "gate"] and str(piece["key"]).ends_with("/jamb-left")).size(), 1, "%s, open: in one doorway" % said)
	check(not gaps_in(open_side.filter(func(piece: Dictionary) -> bool: return not piece["part"] in ["door_leaf", "home_dark"]), side).is_empty(), "%s, open: the wall has its opening" % said)

func on_side(placements: Array, room: String, side: String) -> Array:
	var yaw := NAN
	for piece: Dictionary in placements:
		if str(piece["key"]).begins_with("%s/%s/" % [room, side]):
			yaw = float(piece["yaw"])
			break
	return placements.filter(func(piece: Dictionary) -> bool:
		return str(piece["key"]).begins_with("%s/%s/" % [room, side]) or piece["part"] in ["door_leaf", "home_dark"] and is_equal_approx(float(piece["yaw"]), yaw))

func keys_in(placements: Array) -> Array:
	return placements.map(func(piece: Dictionary) -> String: return str(piece["key"]))

func of_doorway(piece: Dictionary) -> bool:
	var key := str(piece["key"])
	return piece["part"] in DOORWAY_PARTS or "/barn-door/" in key or key.ends_with("/threshold")

func size_of(piece: Dictionary) -> Array:
	return piece["size"]

func middle_of(run_along: Vector2) -> float:
	return (run_along.x + run_along.y) / 2.0

func is_glass(piece: Dictionary) -> bool:
	return piece["part"] == "blind_glass"

func is_plinth(piece: Dictionary) -> bool:
	return piece["part"] == "plinth"

func along(piece: Dictionary, side: String) -> Vector2:
	var at := float(piece["origin"][0 if side in ["north", "south"] else 2])
	var half := float(piece["size"][0]) / 2.0
	return Vector2(at - half, at + half)

func span_of(placements: Array, side: String) -> Vector2:
	var out := Vector2(INF, -INF)
	for piece: Dictionary in placements:
		var run_along := along(piece, side)
		out = Vector2(minf(out.x, run_along.x), maxf(out.y, run_along.y))
	return out

func gaps_in(wall: Array, side: String) -> Array:
	var solid := wall.filter(func(piece: Dictionary) -> bool: return float(piece["size"][1]) > 0.0 and not is_plinth(piece) and not piece["part"] in TIMBER_ON_THE_WALL)
	var ends := span_of(solid, side)
	var top := 0.0
	for piece: Dictionary in solid:
		top = maxf(top, float(piece["origin"][1]) + float(piece["size"][1]) / 2.0)
	var gaps: Array = []
	for across: int in range(1, int((ends.y - ends.x) / WALL_STEP)):
		for up: int in range(int(WALL_FOOT / WALL_STEP), int(top / WALL_STEP)):
			var at := Vector2(ends.x + across * WALL_STEP, up * WALL_STEP)
			if not solid.any(func(piece: Dictionary) -> bool:
				var run_along := along(piece, side)
				return at.x >= run_along.x - 0.01 and at.x <= run_along.y + 0.01 and absf(at.y - float(piece["origin"][1])) <= float(piece["size"][1]) / 2.0 + 0.01):
				gaps.append(at)
	return gaps.slice(0, 3)
