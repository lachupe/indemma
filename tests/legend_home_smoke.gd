# tier: fast
extends "res://tests/test_support.gd"


const SpaceFixture = preload("res://tests/space_fixture.gd")
var failed: bool = false
var scratch: Array[String] = []

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String, door: bool) -> void:
	var flags: Array = ["EXIT", "DOOR"] if door else ["EXIT"]
	map.room_table.set_exit(a, direction, {"flags": flags, "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": flags, "door_flags": [], "door_name": "", "outgoing": [a]})

func lids_of(place: Node) -> Array:
	return place.get_children().filter(func(child: Node) -> bool: return child is MapRoof)

func the_planned_roof_of_a_home(map: MapCatalogue, overlay: MapOverlay) -> void:
	var homes := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "homes")
	var full: Array = homes.values().filter(func(plan: Dictionary) -> bool:
		return not TypedRead.arr(plan, "placements").is_empty() and TypedRead.dict(plan, "beside").is_empty() and HouseKitRoofs.span_of(plan) == Vector2.ONE)
	check(not full.is_empty(), "a player's home of an elven town has a planned roof")
	if full.is_empty():
		return
	var plan: Dictionary = TypedRead.dict_of(full[0]).duplicate(true)
	plan.erase("alone")
	plan["frame"] = str(map.layout.space(&"house:test:river").get("parent", ""))
	plan["block"] = "10"
	homes["10"] = plan
	var under_plan := LocalSpaceRoot.new()
	under_plan.configure(map, overlay, &"house:test:river", null, Vector3i.ZERO)
	var lids := lids_of(under_plan)
	check(lids.size() == 1 and under_plan.roofs.get("10") == lids[0], "the lid of a planned home is one the window lifts and fades: %s" % [under_plan.roofs])
	check(lids.size() == 1 and HouseKitRoofs.over(lids[0] as MapRoof).size() == 1, "and it is drawn from its plan")
	under_plan.free()
	plan["placements"] = []
	var open_top := LocalSpaceRoot.new()
	open_top.configure(map, overlay, &"house:test:river", null, Vector3i.ZERO)
	var walls: Node = open_top.get_node_or_null(LegendHouse.NODE)
	check(lids_of(open_top).is_empty() and walls != null and walls.get_child_count() > 0, "a home planned without a roof stands with its walls alone")
	open_top.free()
	plan["frame"] = "space:elsewhere"
	var other := LocalSpaceRoot.new()
	other.configure(map, overlay, &"house:test:river", null, Vector3i.ZERO)
	check(lids_of(other).size() == 1, "a plan of another place is not drawn: the older lid stays")
	other.free()
	homes.erase("10")
	check(HouseReach.house_place(map, &"house:test:river") and not HouseReach.house_place(map, &"house:test:tiny"),
		"a home that is a house is seen from beside, one that is its door alone is not")

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "CITY", "The River House")
	add_room(map, "2", Vector3i(0, 1, 0), "CITY", "A Lane")
	both(map, "1", "north", "2", false)
	add_room(map, "10", Vector3i(-1, 0, 0), "CITY", "A Short Hall")
	add_room(map, "11", Vector3i(-1, 1, 0), "CITY", "A Back Room")
	both(map, "1", "west", "10", false)
	both(map, "10", "north", "11", false)
	both(map, "2", "west", "11", true)
	add_room(map, "3", Vector3i(5, 0, 0), "FIELD", "Path to the Fields")
	add_room(map, "30", Vector3i(5, 1, 0), "INDOORS", "Earile's Garden of Meditation")
	both(map, "3", "north", "30", true)
	add_room(map, "4", Vector3i(9, 0, 0), "FIELD", "A Meadow")
	add_room(map, "40", Vector3i(10, 0, 0), "INDOORS", "A Cosy Parlour")
	both(map, "4", "east", "40", true)
	add_room(map, "6", Vector3i(2, 3, 0), "CITY", "A Far Street")
	map.room_table.set_exit("11", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["6"]})
	add_room(map, "5", Vector3i(14, 0, 0), "FIELD", "A Quiet Field")
	add_room(map, "50", Vector3i(14, 0, -1), "INDOORS", "A Snug Cellar")
	both(map, "5", "down", "50", false)
	add_room(map, "7", Vector3i(20, 0, 0), "CITY", "A Narrow Street")
	add_room(map, "8", Vector3i(20, 1, 0), "CITY", "A Crowded Street")
	both(map, "7", "west", "8", false)
	add_room(map, "70", Vector3i(20, 5, 0), "INDOORS", "A Tiny Chamber")
	map.room_table.set_exit("7", "north", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "", "outgoing": ["70"]})
	map.room_table.set_exit("70", "south", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "", "outgoing": ["7"]})
	for lane: Array in [["9", "90", 26, "A stone archway stands in the west wall."], ["12", "120", 32, "A plain lane."]]:
		add_room(map, lane[0], Vector3i(int(lane[2]), 0, 0), "CITY", "A Lane")
		add_room(map, lane[1], Vector3i(int(lane[2]) - 1, 0, 0), "INDOORS", "A Quiet Study")
		map.room_table.set_field(lane[0], "description", [lane[3]])
		map.room_table.set_exit(lane[0], "west", {"flags": ["EXIT"] if lane[0] == "9" else ["EXIT", "DOOR"], "door_flags": [] if lane[0] == "9" else ["HIDDEN"],
			"door_name": "", "outgoing": [lane[1]]})
		map.room_table.set_exit(lane[1], "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "", "outgoing": [lane[0]]})
	var file: String = "user://legend-home-%d.json" % OS.get_process_id()
	scratch.append(file)
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file({
		"house:test:river": {"rooms": ["10", "11"], "front": "1 west", "origin": "hand",
			"portals": {"1 west": {"look": "door"}, "2 west": {"look": "none"}}},
		"house:test:garden": {"rooms": ["30"], "front": "3 north", "origin": "hand", "portals": {"3 north": {"look": "door"}}},
		"house:test:parlour": {"rooms": ["40"], "front": "4 east", "origin": "hand", "portals": {"4 east": {"look": "door"}}},
		"house:test:cellar": {"rooms": ["50"], "front": "5 down", "origin": "hand", "portals": {"5 down": {"look": "door"}}},
		"house:test:tiny": {"rooms": ["70"], "front": "7 north", "origin": "hand", "portals": {"7 north": {"look": "door"}}},
		"house:test:archway": {"rooms": ["90"], "front": "9 west", "origin": "hand", "portals": {"9 west": {"look": "door"}}},
		"house:test:secret": {"rooms": ["120"], "front": "12 west", "origin": "hand", "portals": {"12 west": {"look": "door"}}}},
		{"1": {"culture": "elven"}})))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "the layer with the legends' homes loads: %s" % overlay.error)
	PlacePeople.use_record({"rooms": {"1": ["elven", "spread"]}})
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, BakedFixture.baking(overlay), false), OverlayPositions.room_positions(overlay))
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var layout: MapLayout = map.layout
	var west: int = MapLayout.HORIZONTAL.find("west")
	var north: int = MapLayout.HORIZONTAL.find("north")
	var east: int = MapLayout.HORIZONTAL.find("east")
	var houses: Dictionary = {&"house:test:river": Vector3i(-1, 0, 0), &"house:test:garden": Vector3i(5, 1, 0), &"house:test:parlour": Vector3i(10, 0, 0)}
	for id: StringName in [&"house:test:river", &"house:test:garden", &"house:test:parlour", &"house:test:cellar", &"house:test:tiny"]:
		var record: Dictionary = layout.space(id)
		var size: Vector2 = SpaceSchema.fit_units(record, Vector2.INF)
		var house: bool = houses.has(id)
		check(str(record.get("display", "")) == "legendhome" and SpaceSchema.legend_house(record) == house,
			"%s is a legend's home%s: %s, house %s" % [id, " drawn as one small house" if house else " drawn as its door alone", record.get("display"), SpaceSchema.legend_house(record)])
		if house:
			check(str(record.get("outside", "")) != "none" and str(record.get("footprint_by", "")) == "house"
				and size.is_equal_approx(Vector2.ONE * LayoutPlacement.LEGEND_HOUSE * Grid.SIZE) and not layout.fit_answers.has(id),
				"%s: a house of %s cells by its door: %s %s by %s" % [id, LayoutPlacement.LEGEND_HOUSE, record.get("outside"), size, record.get("footprint_by")])
		else:
			check(str(record.get("outside", "")) == "none" and size == Vector2.ZERO and str(record.get("footprint_by", "")) == "none" and not layout.fit_answers.has(id),
				"%s keeps no footprint, no fit and nothing at its way in: %s %s by %s" % [id, record.get("outside"), size, record.get("footprint_by")])
		var in_world: Array = []
		for member: Variant in record["members"]:
			if layout.frame_of(str(member)) != id:
				in_world.append(member)
			for cell: Vector3i in layout._world_cells:
				if str(member) in (layout._world_cells[cell] as Array):
					in_world.append("%s at %s" % [member, cell])
		check(in_world.is_empty(), "%s: its rooms are its own frame's and hold no cell of the world: %s" % [id, in_world])
		var claimed: Array = []
		var parent_claims: Dictionary = layout.claimed.cells.get(record["parent"], {})
		for cell: Vector3i in parent_claims:
			if parent_claims[cell] == id:
				claimed.append(cell)
		check(claimed == ([houses[id]] if houses.has(id) else []), "%s claims %s: %s" % [id, [houses[id]] if houses.has(id) else "no cell", claimed])
		check(DrawnPlace.DRAWN_AS[str(record["display"])] == "Legend home", "%s is shown as a Legend home" % id)
		var root := LocalSpaceRoot.new()
		root.configure(map, overlay, id, null, Vector3i.ZERO)
		if id == &"house:test:cellar":
			var labels: Array = root.icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.get_meta("label", ""))) if root.icon != null else []
			check(root.icon != null and not labels.is_empty() and labels.all(func(label: String) -> bool: return label.begins_with("Hatch")),
				"the cellar's way down shows a hatch at the stair and nothing else: %s" % [labels])
			check(root.icon == null or root.icon.extent.size.y < 3.0, "a small one")
		elif houses.has(id):
			var walls: Node = root.get_node_or_null(LegendHouse.NODE)
			var lids: Array = root.get_children().filter(func(child: Node) -> bool: return child is MapRoof)
			check(root.icon == null and walls != null and walls.get_child_count() > 0 and lids.size() == 1,
				"%s: its root builds the town's house, walls and one lid, no icon: %s %s %d" % [id, root.icon, walls, lids.size()])
			var elven: bool = id == &"house:test:river"
			check(lids.size() == 1 and ((lids[0] as MapRoof).covering == "elven") == elven,
				"%s: its lid is %s: %s" % [id, "elven, as its street's builders" if elven else "the area's covering", (lids[0] as MapRoof).covering if lids.size() == 1 else "none"])
		else:
			check(root.icon == null and root.get_child_count() == 0, "%s: its root builds no model and no ground (%d children)" % [id, root.get_child_count()])
		root.free()
	the_planned_roof_of_a_home(map, overlay)
	check(layout.door_only("1", west) == &"house:test:river" and layout.door_only("2", west) == &"house:test:river",
		"the anchor's side and the side entrance's are the river house's doors: %s %s" % [layout.door_only("1", west), layout.door_only("2", west)])
	check(layout.door_only("1", north).is_empty() and layout.side_door("2", west).is_empty(), "no other side is, and no side door's model stands at the entrance")
	check(SpaceRead.inner_footprint(layout, "1", west).is_empty() and SpaceNesting.outer_portal(layout, "1", west).is_empty(),
		"the anchor's side stays the street's own door, the house behind it no portal's open side")
	check(layout.door_only("7", north) == &"house:test:tiny" and MapPresentation.local_boundary(map, overlay, "7", north).get("door", false),
		"the crowded street's home is its door alone: %s" % [layout.door_only("7", north)])
	for pair: Array in [["1", west, "stone"], ["2", west, "stone"], ["3", north, "hedge"], ["4", east, "stone"]]:
		var side_of: Dictionary = MapPresentation.local_boundary(map, overlay, str(pair[0]), int(pair[1]))
		check(bool(side_of.get("door", false)) and bool(side_of.get("opening", false)) and str(side_of.get("kind", "")) == str(pair[2]),
			"%s's side %s is a door in %s: %s" % [pair[0], MapLayout.HORIZONTAL[int(pair[1])], pair[2], side_of])
	var archway: Dictionary = MapPresentation.local_boundary(map, overlay, "9", west)
	check(bool(archway.get("opening", false)) and not bool(archway.get("door", true)) and str(archway.get("kind", "")) == "stone" and bool(archway.get("named", false)),
		"a home whose words name an archway on its way in has an opening in the wall, no door leaf: %s" % [archway])
	var seen: Dictionary = MapPresentation.boundary(map, overlay, "9", west)
	check(str(seen.get("kind", "")) == "stone" and bool(seen.get("opening", false)) and not bool(seen.get("door", true)),
		"and the shared side keeps that wall with its opening: %s" % [seen])
	check(not MapPresentation.secret_door(LegendHomeWay.back_door(map, "90", east, map.room_table.exit_of("90", "east"), layout)),
		"the back door of a home whose way in hides nothing is not drawn as a secret")
	check(MapPresentation.secret_door(LegendHomeWay.back_door(map, "120", east, map.room_table.exit_of("120", "east"), layout)),
		"the back door of a home whose way in is a secret door stays secret")
	check(str(layout.space(&"house:test:garden").get("door_look", "")) == "garden" and str(layout.space(&"house:test:parlour").get("door_look", "")) == "house",
		"the garden's door is a garden's gate, the parlour's a house's door")
	var garden_record: Dictionary = layout.space(&"house:test:garden").duplicate(true)
	var front_frame: Variant = layout.frames.frame_of.get("3", null)
	layout.frames.frame_of["3"] = &"space:fornost-erain"
	LayoutPlacement.legend_garden(layout, garden_record)
	if front_frame == null:
		layout.frames.frame_of.erase("3")
	else:
		layout.frames.frame_of["3"] = front_frame
	check(bool(garden_record.get("legend_garden", false)), "the layout's own rule marks the garden home in a town's look: %s" % [garden_record])
	var parlour_record: Dictionary = layout.space(&"house:test:parlour").duplicate(true)
	LayoutPlacement.legend_garden(layout, parlour_record)
	check(not parlour_record.has("legend_garden"), "and leaves a house-look home unmarked")
	var garden_root := Node3D.new()
	var garden := LegendHouse.build(garden_root, map, overlay, garden_record)
	var garden_lids: Array = garden_root.get_children().filter(func(child: Node) -> bool: return child is MapRoof)
	var garden_plane: float = 0.0
	var garden_street: Vector3i = Grid.OFFSETS[(SpaceSchema.front_side(garden_record) + 2) % 4]
	var garden_front: float = 0.0
	if garden != null:
		for child: Node in garden.get_children():
			if child is Node3D:
				garden_plane = maxf(garden_plane, maxf(absf((child as Node3D).position.x), absf((child as Node3D).position.z)))
				garden_front = maxf(garden_front, (child as Node3D).position.dot(Vector3(garden_street.x, 0.0, -garden_street.y)))
	check(garden != null and garden.get_child_count() > 0 and garden_lids.is_empty(),
		"a legend garden home builds walls and no lid: %s %d" % [garden, garden_lids.size()])
	check(is_equal_approx(garden_plane, Grid.SIZE * 0.5 + HouseKitCrown.PROUD),
		"its walls stand on the closed-side line: %.2f" % garden_plane)
	check(garden_front < Grid.SIZE * 0.5,
		"and none stands on its street side, which keeps the street's own fence or hedge: %.2f" % garden_front)
	garden_root.free()
	var crossing: Dictionary = RectIndex.crossing(layout, "1", "10")
	check(not crossing.is_empty() and bool(crossing.get("entering", false)) and not bool(crossing.get("jump", false)),
		"the walk west from the street enters the river house: %s" % [crossing])
	var out: Dictionary = RectIndex.crossing(layout, "11", "6")
	check(layout.frame_of("6") == MapLayout.WORLD and not out.is_empty() and not bool(out.get("entering", true)),
		"the one-way way out of the back room leaves the house for the world's street, which stays the world's: %s %s" % [layout.frame_of("6"), out])
	check(OverlaySchema.space_error({"display": "instance", "front": "1 west", "portals": {"1 west": {"look": "door"}}}).is_empty()
		and "legendhome" in MapLayout.DISPLAYS, "the layers say it: an instance whose front Portal looks door")
	check(OverlaySchema.space_error({"front": "1 west", "portals": {"1 west": {"look": "none"}}}).is_empty()
		and not OverlaySchema.space_error({"portals": {"1 west": {"look": "small"}}}).is_empty(), "a Portal's look may be none, and no made-up word")
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	PlacePeople.reset()
	end_test(1 if failed else 0)
