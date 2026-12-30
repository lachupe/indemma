# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const DESIGN_ROOMS: Array[String] = ["0.0", "1.0"]

func run() -> void:
	rooms_of_the_design()
	part_of_a_wall()
	drawn_only_when_known()
	windows_of_the_part()
	house_is_shut()
	painted_while_shut("south", 1)
	painted_while_shut("north", 0)
	painted_until_seen_from_inside()
	painted_until_seen_from_the_street()
	painted_before_anyone_enters()
	walls_built_again()
	shut_from_inside_only()
	painted_on_a_wall_without_frames()
	found_from_another_room_of_the_house()
	clear_of_the_painted_door()
	legend_stored_plan()
	legend_signatures()
	print("house_ways_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func box_row(part: String, at: Array, size: Array, material: String) -> Dictionary:
	return {"key": part, "part": part, "shape": "box", "role": "detail", "layer": "wall", "origin": at, "size": size, "yaw": 180.0, "pitch": 0.0, "material": material}

func door_part(ways: Array, frame_way: Array) -> Dictionary:
	return {"side": "north", "ways": ways, "out": 0.0, "front": ways[0], "ground": [box_row("sill_beam", [4.0, 1.0, -8.0], [6.0, 0.3, 0.3], "timber"),
		box_row("blind_glass", [5.0, 2.1, -7.6], [1.2, 1.4, 0.1], "glass")], "frames": {ways[0]: {"way": frame_way, "out": 0.0, "rows": [0]}},
		"hung": [box_row("trade_counter", [5.0, 1.2, -8.6], [1.4, 0.07, 0.6], "shutter")]}

func rooms_of_the_design() -> void:
	var design := {"rooms": DESIGN_ROOMS, "frames": {}, "doors": [door_part(["1.0"], [])]}
	var plan := HouseKitCrown.stood_on(["home", "annex"], design)
	var part: Dictionary = TypedRead.arr(plan, HouseWays.DOORS)[0]
	check_eq(part["ways"], ["annex"], "a door part names the room whose way it opens")
	check_eq(part["front"], "annex", "and the room its sign hangs on")
	check(TypedRead.dict(part, "frames").has("annex"), "its frames go to their rooms")
	check_eq(TypedRead.arr(design, "doors")[0]["ways"], ["1.0"], "the design keeps its own cells")
	check(not HouseKitCrown.stood_on(["home", "annex"], {"rooms": DESIGN_ROOMS, "frames": {}}).has(HouseWays.DOORS), "a house without hidden ways has no parts")

func part_of_a_wall() -> void:
	var map := town(way_row("covered", "covered"))
	var row := way_row("covered", "covered")
	row["key"] = "annex:north|alley:south"
	row["faces"]["a"].merge({"room": "annex", "far": "alley"}, true)
	row["faces"]["b"].merge({"room": "alley", "far": "annex"}, true)
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {DOOR_EDGE: WayRecords.sides(map)[DOOR_EDGE], "annex:north|alley:south": row}
	map.set_meta(&"way_records", file)
	var plan := {"rooms": ["home", "annex"], "doors": [door_part(["home"], []), door_part(["annex"], []), door_part(["home", "annex"], [])]}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["home", "annex"], "with Discovery off all hidden ways of the wall are open")
	check(HouseWays.part_on(map, plan, "south").is_empty(), "another wall has no part")
	policy.configure(map, {}, true)
	check(HouseWays.part_on(map, plan, "north").is_empty(), "none found, none drawn")
	policy.learn("annex", "north")
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["annex"], "one found, its part stands")
	policy.learn("lane", "south")
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["home", "annex"], "both found, the part of both")

func planned_town() -> MapCatalogue:
	var map := town(way_row("covered", "covered"))
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	var plan: Dictionary = current["finishes"]["home"]["plan"]
	plan[HouseWays.DOORS] = HouseWays.on_rooms({"rooms": ["home"], "doors": [door_part(["home"], [0.0, 8.0, 1.4, 2.4])]}, ["home"])
	plan["offsets"] = [[0.0, 0.0]]
	plan["size"] = [1.0, 1.0]
	return map

func names_of(pieces: Array) -> Array:
	return pieces.map(func(piece: Array) -> String: return str(piece[0]))

func drawn_only_when_known() -> void:
	var plain := side_of(town({}))
	var map := planned_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var off := side_of(map)
	check(names_of(off).has("GroundFrame"), "with Discovery off the hidden door's side has the house's frame")
	check(names_of(off).has("HouseTrade"), "and its counter and sign")
	policy.configure(map, {}, true)
	check_eq(side_of(map), plain, "not found, the side is that of a house without the way")
	var tile := built(map)
	policy.visit("yard")
	check(not SideKitDraw.outdated(tile, map), "a visit elsewhere builds nothing again")
	policy.learn("lane", "south")
	check(SideKitDraw.outdated(tile, map), "the find builds the wall again")
	tile.free()
	check_eq(side_of(map), off, "found, it is drawn as with Discovery off")

func windows_of_the_part() -> void:
	var map := planned_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	var finishes := BuildingIndex.resolved(map, "finishes")
	var north := Grid.SIDES.find("north")
	check(is_same(HouseWays.finishes_on(map, DOOR_EDGE, finishes), finishes), "not found, the finishes are the base's own")
	policy.learn("home", "north")
	var opened := TypedRead.dict(HouseWays.finishes_on(map, DOOR_EDGE, finishes), "home")
	check_eq(TypedRead.arr(TypedRead.dict(opened, "windows"), north).size(), 1, "found, the wall has the windows of its part")
	check(not TypedRead.dict(finishes, "home").has("part"), "the plan in use is untouched")
	check(is_same(HouseWays.finishes_on(map, PLAIN_EDGE, finishes), finishes), "the other walls keep the base")

func painted_part(side: String) -> Dictionary:
	var out := 8.0 if side == "south" else -8.0
	return {"side": side, "ways": [], "out": 0.0, "front": "home", "frames": {"home": {"way": [], "out": 0.0, "rows": [0]}},
		"ground": [box_row("sill_beam", [-4.0, 1.0, out], [5.0, 0.3, 0.3], "timber")], "hung": [box_row("painted_leaf", [0.0, 1.7, out], [2.75, 3.4, 0.2], "oak")]}

func take_rows(map: MapCatalogue, rows: Dictionary) -> void:
	var file := WayRecords.new()
	file.found = true
	file.side_rows = rows
	map.set_meta(&"way_records", file)

func painted_town(side: String, row := way_row("covered", "covered")) -> MapCatalogue:
	var map := planned_town()
	take_rows(map, {DOOR_EDGE: row})
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	current["finishes"]["home"]["plan"][HouseWays.PAINTED] = HouseWays.part_on_rooms(painted_part(side), ["home"], ["home"])
	return map

func walls_of(map: MapCatalogue) -> Array[Array]:
	var tile := built(map)
	var walls: Array[Array] = [drawn(tile, 0), drawn(tile, 1)]
	tile.free()
	return walls

func has_painted(map: MapCatalogue) -> bool:
	return shows(map, "PaintedDoor")

func shows(map: MapCatalogue, piece: String) -> bool:
	var tile := built(map)
	var found := range(tile.get_child_count()).any(func(at: int) -> bool: return names_of(drawn(tile, at)).has(piece))
	tile.free()
	return found

func house_is_shut() -> void:
	var home := ["home"]
	var bare_house := town({})
	DiscoveryPolicy.of(bare_house).configure(bare_house, {}, true)
	check(not HouseDoor.house_shut(bare_house, home), "a house without a way out is not shut")
	var inner := town(way_row("covered", "covered"))
	DiscoveryPolicy.of(inner).configure(inner, {}, true)
	check(not HouseDoor.house_shut(inner, ["home", "lane"]), "a hidden way between its own rooms is no way out")
	var map := town(way_row("covered", "covered"))
	check(not HouseDoor.house_shut(map, home), "nor is any house before a profile speaks")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	check(not HouseDoor.house_shut(map, home), "nor with Discovery off")
	policy.configure(map, {}, true)
	check(HouseDoor.house_shut(map, home), "its one way hidden and not found, it is shut")
	var second := way_row("covered", "covered")
	second["key"] = PLAIN_EDGE
	second["faces"]["a"].merge({"dir": "south", "far": "yard"}, true)
	second["faces"]["b"].merge({"room": "yard", "dir": "north"}, true)
	for hidden: bool in [true, false]:
		for face_name: String in ["a", "b"]:
			second["faces"][face_name].merge({"secret": hidden, "covered": hidden}, true)
		take_rows(map, {DOOR_EDGE: way_row("covered", "covered"), PLAIN_EDGE: second})
		policy.configure(map, {}, true)
		check_eq(HouseDoor.house_shut(map, home), hidden, "with a second way that is %s" % ("hidden too" if hidden else "seen"))
		policy.learn("yard", "north")
		check(not HouseDoor.house_shut(map, home), "one of them known, it is not shut")

func painted_while_shut(side: String, at: int) -> void:
	var said := "painted on the %s" % side
	var plain_map := planned_town()
	DiscoveryPolicy.of(plain_map).configure(plain_map, {}, true)
	var plain := walls_of(plain_map)
	var map := painted_town(side)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var off := walls_of(map)
	check(not has_painted(map), said + ": with Discovery off no door is painted")
	policy.configure(map, {}, true)
	var shut := walls_of(map)
	check(names_of(shut[at]).has("PaintedDoor"), said + ": not found, the wall shows a shut door")
	check(names_of(shut[at]).has("GroundFrame"), said + ": in the house's own frame")
	check(not names_of(shut[at]).has("HouseTrade"), said + ": without the trade's sign")
	check_eq(shut[1 - at], plain[1 - at], said + ": the other wall is that of a house without a way")
	check_eq(pavement(map).size(), 1, said + ": the pavement before the hidden door is whole")
	check_eq(StreetDressing.pavement_runs("yard", map)[Grid.SIDES.find("north")].size(), 1, said + ": and before the other wall")
	check(HouseDoor.known_face(map, "lane", "south").is_empty() and HouseDoor.known_face(map, "yard", "north").is_empty(), said + ": no room has a way there")
	var tile := built(map)
	for piece: Node in tile.find_children("*", "", true, false):
		check(opens_nor_stops(piece), said + ": it is no door to open and stops nobody: %s" % piece.name)
	for piece: Node in tile.get_child(at).get_children():
		if str(piece.name) == "PaintedDoor":
			check(Chamber.opaque_of(piece as GeometryInstance3D) != null, said + ": it fades with its wall")
	tile.free()
	policy.learn("lane", "south")
	check_eq(walls_of(map), off, said + ": found, both walls are those of Discovery off")
	policy.configure(map, {}, true)
	check_eq(walls_of(map), shut, said + ": another profile, and it is painted again")
	policy.configure(map, {}, false)
	check_eq(walls_of(map), off, said + ": Discovery off again, and it is gone")

func painted_until_seen_from_inside() -> void:
	for side: String in ["south", "north"]:
		for inside: String in ["", "open"]:
			var map := painted_town(side, way_row(inside, "covered"))
			var policy := DiscoveryPolicy.of(map)
			policy.configure(map, {}, true)
			policy.visit("lane")
			check(has_painted(map), "a door the street hides: the street does not show it")
			policy.visit("home")
			check(has_painted(map), "a visit indoors leaves the street's painted door")
			check(not shows(map, "HouseTrade"), "and no door part beside it")
			policy.learn("home", "north")
			check(not has_painted(map), "found, the painted door goes")
			check(shows(map, "HouseTrade"), "and the found side has its part in the same step")

func painted_until_seen_from_the_street() -> void:
	var map := painted_town("south", way_row("covered", "open"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("yard")
	check(has_painted(map), "a door the street's words name: not known before a visit to that street")
	policy.visit("lane")
	check(not has_painted(map), "whoever stood in that street knows it")
	check(names_of(walls_of(map)[0]).has("HouseTrade"), "and its side has its part")
	check(policy.way_unknown(map, "lane", "south") and policy.way_unknown(map, "home", "north"), "it stays a secret for exits, labels and paths until found")

func painted_before_anyone_enters() -> void:
	var map := painted_town("south")
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	current.merge({"houses": {"home": ["home"]}, "sights": {"home": ["home", "lane", "yard"]}, "heard": BuildingIndex.houses_by_room({"home": ["home", "lane", "yard"]})})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("yard")
	check(BuildingIndex.outside_only(map, "home"), "nobody was in the house")
	check(has_painted(map), "its door is painted all the same")

func wall_alone(map: MapCatalogue, edge: String) -> Node3D:
	var tile := Node3D.new()
	SideKitDraw.new().build(PlotSides.new(), tile, {"groups": {edge: {}}, "lines": {}, "locals": {}}, map)
	return tile

func walls_built_again() -> void:
	for side: String in ["south", "north"]:
		var map := painted_town(side)
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		var north := wall_alone(map, DOOR_EDGE)
		var south := wall_alone(map, PLAIN_EDGE)
		policy.visit("yard")
		check(not SideKitDraw.outdated(north, map) and not SideKitDraw.outdated(south, map), "a visit that finds nothing builds no wall again")
		policy.learn("home", "north")
		check(SideKitDraw.outdated(north, map), "the find builds the wall of the door again")
		check_eq(SideKitDraw.outdated(south, map), side == "south", "and the other wall only where the painted door was")
		north.free()
		south.free()

func shut_from_inside_only() -> void:
	var map := painted_town("south", way_row("covered", ""))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	check(HouseDoor.house_shut(map, ["home"]), "a door hidden from inside alone: whoever stands in the house does not know it")
	policy.visit("lane")
	check(not HouseDoor.house_shut(map, ["home"]), "the street shows it")

func painted_on_a_wall_without_frames() -> void:
	var map := planned_town()
	var plan: Dictionary = BuildingIndex.resolved(map, "finishes")["home"]["plan"]
	plan["frames"] = {}
	var part := painted_part("south")
	part["frames"] = {}
	part["hung"].append(box_row("door", [0.0, 3.5, 8.0], [3.1, 0.2, 0.3], "timber"))
	plan[HouseWays.PAINTED] = HouseWays.part_on_rooms(part, ["home"], ["home"])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var south := names_of(walls_of(map)[1])
	check(south.has("PaintedDoor") and not south.has("GroundFrame"), "a stone wall without timbers shows the painted door, which brings its own frame")
	policy.learn("lane", "south")
	check(not has_painted(map), "and it goes with the find")

func found_from_another_room_of_the_house() -> void:
	var map := painted_town("south")
	map.index_room({"room_id": "annex", "server_id": "", "name": "annex", "attributes": {}, "map_position_enu": [2, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var row := way_row("covered", "covered")
	row["key"] = "annex:north|alley:south"
	row["faces"]["a"].merge({"room": "annex", "far": "alley"}, true)
	row["faces"]["b"].merge({"room": "alley", "far": "annex"}, true)
	take_rows(map, {row["key"]: row})
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	var rooms := ["home", "annex"]
	current["finishes"]["home"]["plan"].merge({"rooms": rooms, "offsets": [[0.0, 0.0], [1.0, 0.0]]}, true)
	current.merge({"houses": {"home": rooms}, "sights": {"home": rooms + ["lane"]}, "heard": BuildingIndex.houses_by_room({"home": rooms + ["lane", "alley"]})})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	check(has_painted(map), "its one way hidden behind the other room, the house has its painted door")
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = PlotSides.new()
	var tile := built(map)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	draw.add_child(tile)
	draw.built[HOME_TILE] = tile
	draw.masks[HOME_TILE] = PackedByteArray()
	draw.follow_discovery()
	check(not draw.outdated_tiles.has(HOME_TILE), "nothing found, its wall stands")
	policy.learn("alley", "south")
	draw.follow_discovery()
	check(draw.outdated_tiles.has(HOME_TILE), "found from the other room's side, the painted wall is built again")
	check(not has_painted(map), "without its painted door")
	draw.free()

func clear_of_the_painted_door() -> void:
	var north := Grid.SIDES.find("north")
	var south := Grid.SIDES.find("south")
	var map := painted_town("south")
	var part: Dictionary = BuildingIndex.resolved(map, "finishes")["home"]["plan"][HouseWays.PAINTED]
	part["ground"].append(box_row("blind_glass", [5.0, 2.1, 8.0], [1.2, 1.4, 0.1], "glass").merged({"yaw": 0.0}, true))
	var policy := DiscoveryPolicy.of(map)
	var runs: Array = []
	var glass: Array = []
	for said: String in ["off", "shut", "found"]:
		policy.configure(map, {}, said != "off")
		if said == "found":
			policy.learn("home", "north")
		runs.append(StreetDressing.pavement_runs("yard", map, true)[north])
		glass.append(HouseWays.windows_ever(TypedRead.dict(BuildingIndex.resolved(map, "finishes"), "home"), "home", south))
		check(runs.back().all(func(run: Vector2) -> bool: return StreetDressing.lamp_sites(run, 0.3).all(func(at: float) -> bool: return absf(at) > 1.375 + 0.3)),
			"%s: no lamp stands before the painted door" % said)
		check_eq(glass.back().size(), 1, "%s: wall art keeps off the windows beside it" % said)
	check_eq(runs[0].size(), 2, "the places for lamps lie on both sides of it")
	check(runs[0] == runs[1] and runs[1] == runs[2] and glass[0] == glass[1] and glass[1] == glass[2], "and nothing shifts with what the player knows")
	check_eq(StreetDressing.pavement_runs("yard", planned_town(), true)[north].size(), 1, "a house without a painted door leaves its street alone")

func plan_keys(plan: Dictionary) -> Dictionary:
	var found := {}
	for piece: Variant in TypedRead.arr(plan, "placements"):
		found[str((piece as Dictionary).get("key", ""))] = true
	return found

func internal_row() -> Dictionary:
	var row := way_row("open", "open")
	row["key"] = "home:east|yard:west"
	row["faces"]["a"] = face("home", "yard", 0.0, "east", "open")
	row["faces"]["b"] = face("yard", "home", 0.0, "west", "open")
	return row

func painted_design() -> Dictionary:
	var base := box_row("north/base_wall", [0.0, 2.0, -8.0], [4.0, 4.0, 0.3], "stone")
	var painted := {"side": "north", "ways": [], "out": 0.0, "front": "0.0", "frames": {"0.0": {"way": [], "out": 0.0, "rows": [0]}},
		"ground": [box_row("sill_beam", [-4.0, 1.0, -8.0], [5.0, 0.3, 0.3], "timber")],
		"hung": [box_row("painted_leaf", [0.0, 1.7, -8.0], [2.75, 3.4, 0.2], "oak")]}
	return {"rooms": ["0.0"], "frames": {}, "placements": [box_row("roof", [0.0, 6.0, 0.0], [4.0, 1.0, 4.0], "shingle")],
		"miniature_ground": [base], "doors": [door_part(["0.0"], [])], "painted": painted}

func legend_stored_plan() -> void:
	var design := painted_design()
	var map := town(way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var open_keys := plan_keys(LegendHouse.stored_plan(map, design, "home"))
	check(open_keys.has("sill_beam") and not open_keys.has("north/base_wall"), "a known way opens the stored house's wall")
	policy.configure(map, {}, true)
	var shut_keys := plan_keys(LegendHouse.stored_plan(map, design, "home"))
	check(shut_keys.has("north/base_wall") and not shut_keys.has("sill_beam"), "while hidden the stored house keeps its base wall")
	policy.learn("home", "north")
	var found_keys := plan_keys(LegendHouse.stored_plan(map, design, "home"))
	check(found_keys.has("sill_beam") and not found_keys.has("north/base_wall"), "and opens once the way is found")
	check(LegendHouse.stored_plan(map, {}, "home").is_empty(), "no design, no stored house")
	var internal := internal_row()
	take_rows(map, {DOOR_EDGE: way_row("covered", "covered"), internal["key"]: internal})
	policy.configure(map, {}, true)
	var home_plan := LegendHouse.stored_plan(map, design, "home", ["home", "yard"])
	check(not HouseWays.painted_on(map, home_plan, "north").is_empty(),
		"a legend home with an internal way shows its painted door while its one outer way is hidden")
	check(HouseWays.painted_on(map, LegendHouse.stored_plan(map, design, "home"), "north").is_empty(),
		"asked as its entrance room alone, its internal way reads as a way out")
	var root_node := Node3D.new()
	check(LegendHouse.stored_house(root_node, map, MapOverlay.new(), {"id": "home"}, "home", "no-such-plot", Transform3D.IDENTITY) == null,
		"a missing stored design falls back to the kit house")
	check_eq(root_node.get_child_count(), 0, "and leaves no house under the root")
	root_node.free()

func legend_signatures() -> void:
	var map := town(way_row("covered", "covered"))
	var inner := internal_row()
	take_rows(map, {DOOR_EDGE: way_row("covered", "covered"), inner["key"]: inner})
	var one: StringName = &"space:one"
	var two: StringName = &"space:two"
	map.layout.frames.spaces[one] = {"space": one, "display": "legendhome", "legend_house": true, "members": ["yard", "home"],
		"front": {"room": "lane", "to": "yard", "dir": "south"}, "parent": &"space:town"}
	map.layout.frames.spaces[two] = {"space": two, "display": "legendhome", "legend_house": true, "members": ["yard"],
		"front": {"room": "lane", "to": "yard", "dir": "south"}, "parent": &"space:town"}
	map.layout.doors.front_ways[one] = {"room": "lane", "to": "yard", "dir": "south"}
	map.layout.doors.front_ways[two] = {"room": "lane", "to": "yard", "dir": "south"}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var window := MapWindow.new()
	window.catalogue = map
	var one_before: int = window.local_spaces.drawn_signature(one)
	var two_before: int = window.local_spaces.drawn_signature(two)
	policy.learn("home", "north")
	check(window.local_spaces.drawn_signature(one) != one_before, "finding a member room's hidden way rebuilds its legend home")
	check_eq(window.local_spaces.drawn_signature(two), two_before, "and leaves another legend home's signature alone")
	window.free()
