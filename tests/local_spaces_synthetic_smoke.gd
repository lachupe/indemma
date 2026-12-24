# tier: fast
extends "res://tests/local_spaces_base.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")


const Maps = preload("res://tests/local_spaces_maps.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const GeoTool = preload("res://tools/geo_tool.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

func run() -> void:
	fast_rooms_off()
	var map := MapCatalogue.new()
	check(map.layout != null, "A catalogue has a layout from the start")
	var layout: MapLayout = map.layout
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "2", "up": "6"})
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "east": "3", "north": "4"})
	add_room(map, "3", Vector3i(2, 0, 0), {"west": "2", "south": "9"})
	add_room(map, "4", Vector3i(1, 1, 0), {"south": "2"})
	add_room(map, "5", Vector3i(4, 0, 0), {"west": "3"})
	add_room(map, "6", Vector3i(0, 0, 1), {"down": "1"})
	add_room(map, "7", Vector3i(2, 1, -1), {})
	add_room(map, "8", Vector3i(1, 1, 0), {"south": "2"})
	add_room(map, "9", Vector3i(40, -30, 0), {"north": "3"})
	check(map.layout == layout, "and keeps it")
	check(layout.beside("2", 1) == ["4", "8"], "Rooms indexed after the layout was made are in it, sharing a cell as they do")
	check(layout.beside("2", 3).is_empty() and layout.beside("5", 0).is_empty(), "A side with nobody across it has nobody beside it")
	check(RectIndex.above(layout, "1") == ["6"] and RectIndex.below(layout, "6") == ["1"] and RectIndex.above(layout, "6").is_empty(), "Over and under")
	check(RectIndex.adjacent(layout, "1", "2", 2) and not RectIndex.adjacent(layout, "1", "2", 0) and not RectIndex.adjacent(layout, "3", "9", 3),
		"A walk across a side, not the long way round")
	check(RectIndex.near(layout, "2", 1, 100) == map.neighborhood("2", 1, 100), "The window's rooms, as the grid's rings gave them")
	for radius: int in [0, 1, 2, 4, 8]:
		for limit: int in [1, 3, 100, 289]:
			for id: String in map.room_table.ids():
				check(RectIndex.near(layout, id, radius, limit) == map.neighborhood(id, radius, limit),
					"near(%s, %d, %d) is the grid's neighbourhood" % [id, radius, limit])
	identity(map, map.room_table.ids(), "made-up map")
	for id: String in map.room_table.ids():
		for origin: Vector3i in [Vector3i.ZERO, Vector3i(3, -2, 1), Vector3i(-1, 1, -1)]:
			check(pick_agrees(map, id, origin, ""), "A point in room %s picks what the old formula picked" % id)
			check(pick_agrees(map, id, origin, "8"), "and so it does preferring the current room, from %s" % id)
	check(RectIndex.pick(layout, MapLayout.WORLD, old_center(map, "4", Vector3i.ZERO), Vector3i.ZERO, "8") == "8"
		and RectIndex.pick(layout, MapLayout.WORLD, old_center(map, "4", Vector3i.ZERO)) == "4",
		"Of two rooms in a cell the current one, else the first")
	check(RectIndex.pick(layout, MapLayout.WORLD, Vector3(3 * Grid.SIZE, 0.0, 0.0)).is_empty(), "No room, no pick")
	check(RectIndex.pick(layout, &"elsewhere", Vector3.ZERO).is_empty(), "and none in a frame that does not exist")
	LayoutSpaces.apply_spaces(layout, {})
	identity(map, map.room_table.ids(), "made-up map with an empty spaces section")
	var passing := MapCatalogue.new()
	var watch: WeakRef = weakref(passing)
	var kept: MapLayout = passing.layout
	passing = null
	check(watch.get_ref() == null and kept != null, "The layout does not keep its catalogue alive")
	lap("the identity on the made-up map")

	check_fallback()
	check_shared_cell()
	check_loose_storey()
	check_level_kept()
	check_small_town()
	check_water_down()
	check_face_taken()
	lap("the fallbacks, the shared cell, the storeys, the small town, the way down out of water, a face taken")
	check_rules()
	lap("the rules")
	check_rock()
	lap("the rock")
	await synthetic()
	await check_side_ways()
	lap("the ways in by the side")
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Local spaces synthetic smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)


func check_fortress_tower_icon(overlay: MapOverlay) -> void:
	var map := MapCatalogue.new()
	var add_named := func(id: String, name: String, at: Vector3i, terrain: String, ways: Dictionary) -> void:
		var exits: Dictionary = {}
		for dir: String in ways:
			exits[dir] = {"flags": ["EXIT"], "outgoing": [ways[dir]], "door_name": "", "door_flags": [], "fields": {}}
		map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [at.x, at.y, at.z],
			"fields": {"terrain": [terrain]}, "exits": exits})
	add_named.call("1", "Hill Trail", Vector3i(0, 0, 0), "HILLS", {"east": "2"})
	add_named.call("2", "Rock Hill", Vector3i(1, 0, 0), "HILLS", {"west": "1", "north": "3"})
	add_named.call("3", "Fortress", Vector3i(1, 1, 0), "INDOORS", {"south": "2", "up": "4", "down": "5"})
	add_named.call("4", "On the Battlement", Vector3i(1, 1, 1), "CITY", {"down": "3"})
	add_named.call("5", "Beneath the Fortress", Vector3i(1, 1, -1), "CAVERN", {"up": "3"})
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	LayoutSpaces.apply_spaces(map.layout, {}, rules)
	var sid: StringName = space_holding(map.layout, "3")
	var space: Dictionary = map.layout.space(sid)
	check(not space.is_empty() and space["kind"] == "keep" and space["icon"] == "tower" and space["display"] == "portal",
		"A 3-storey stacked fortress entered from a hill is a keep drawn with a tower icon, not a gate: %s" % [space])

func check_water_down() -> void:
	var map := MapCatalogue.new()
	var ways: Dictionary = {}
	for pair: Array in [["down", "2"], ["up", "3"]]:
		ways[pair[0]] = {"flags": ["EXIT"], "outgoing": [pair[1]], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": "1", "server_id": "", "name": "The Lake", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["WATER"]}, "exits": ways})
	add_room(map, "2", Vector3i(0, 0, -1), {"up": "1"})
	add_room(map, "3", Vector3i(0, 0, 1), {"down": "1"})
	add_room(map, "4", Vector3i(1, 0, 0), {"down": "2"})
	check(map.layout.terrain_of("1") == "WATER" and map.layout.terrain_of("4") == "FIELD", "A lake room and a field beside it: %s %s" % [
		map.layout.terrain_of("1"), map.layout.terrain_of("4")])
	check(map.layout.water_down("1", "down") and not map.layout.water_down("1", "up")
		and not map.layout.water_down("4", "down"),
		"The lake's way down stands nothing of the space at its surface; its way up and the field's way down keep theirs")

func check_fallback() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "2", "up": "3"})
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "up": "4"})
	add_room(map, "3", Vector3i(10, 0, 0), {"east": "4", "down": "1"})
	add_room(map, "4", Vector3i(12, 0, 0), {"west": "3", "down": "2"})
	add_room(map, "5", Vector3i(-3, 0, 0), {"east": "1"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"loop": {"rooms": ["1", "2", "3", "4"], "front": "5 east"}}))
	var record: Dictionary = map.layout.space(&"loop")
	check(not record.is_empty(), "A space of four rooms")
	check(RectIndex.authored_cell(map.layout, "3") == Vector3i(10, 0, 1) and RectIndex.authored_cell(map.layout, "4") == Vector3i(12, 0, 1),
		"A storey the ways up disagree over stays where MMapper drew it across, one level up: %s %s" % [RectIndex.authored_cell(map.layout, "3"),
			RectIndex.authored_cell(map.layout, "4")])
	var reasons: Array = record.get("fallbacks", [])
	check(reasons.size() == 1 and "does not come out over" in str(reasons[0].get("reason", "")) and "3" in reasons[0]["rooms"],
		"and says why: %s" % [reasons])

func check_loose_storey() -> void:
	var map := MapCatalogue.new()
	add_room(map, "61", Vector3i(0, 0, 0), {"west": "65"})
	add_room(map, "62", Vector3i(3, 0, 0), {"east": "63", "up": "64"})
	add_room(map, "63", Vector3i(4, 0, 0), {"west": "62"})
	add_room(map, "64", Vector3i(9, 2, 0), {"down": "62"})
	add_room(map, "65", Vector3i(-1, 0, 0), {"east": "61"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"loose": {"rooms": ["61", "62", "63", "64"], "front": "65 east"}}))
	var record: Dictionary = map.layout.space(&"loose")
	check(not record.is_empty(), "A space with a storey no way joins to its entrance")
	var reasons: Array = record.get("fallbacks", [])
	check(reasons.size() == 1 and "62" in reasons[0]["rooms"], "Only the loose storey stands beside the rest: %s" % [reasons])
	check(RectIndex.authored_cell(map.layout, "64") == RectIndex.authored_cell(map.layout, "62") + Vector3i(0, 0, 1),
		"and the room up from it is stacked over it: %s over %s" % [RectIndex.authored_cell(map.layout, "64"), RectIndex.authored_cell(map.layout, "62")])

func check_level_kept() -> void:
	var map := MapCatalogue.new()
	add_room(map, "71", Vector3i(0, 0, 0), {"east": "72", "up": "74", "west": "77"})
	add_room(map, "72", Vector3i(1, 0, 0), {"west": "71", "east": "73", "down": "75"})
	add_room(map, "73", Vector3i(2, 0, 0), {"west": "72", "down": "76"})
	add_room(map, "74", Vector3i(10, 0, 0), {"east": "75"})
	add_room(map, "75", Vector3i(11, 5, 0), {"west": "74", "east": "76"})
	add_room(map, "76", Vector3i(12, 9, 0), {"west": "75"})
	add_room(map, "77", Vector3i(-1, 0, 0), {"east": "71"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"kept": {"rooms": ["71", "72", "73", "74", "75", "76"], "front": "77 east"}}))
	var record: Dictionary = map.layout.space(&"kept")
	check(not record.is_empty(), "A space with a storey its ways disagree over")
	check(RectIndex.authored_cell(map.layout, "74") == Vector3i(10, 0, -1) and RectIndex.authored_cell(map.layout, "75") == Vector3i(11, 5, -1)
		and RectIndex.authored_cell(map.layout, "76") == Vector3i(12, 9, -1),
		"The storey two ways down reach stands a level under, at its MMapper cells across: %s %s %s" % [
			RectIndex.authored_cell(map.layout, "74"), RectIndex.authored_cell(map.layout, "75"), RectIndex.authored_cell(map.layout, "76")])
	var reasons: Array = record.get("fallbacks", [])
	check(reasons.size() == 1 and "75" in reasons[0]["rooms"] and int(reasons[0].get("level", 0)) == -1,
		"and is listed with its level: %s" % [reasons])

func check_shared_cell() -> void:
	var map := MapCatalogue.new()
	add_room(map, "11", Vector3i(0, 1, 0), {"east": "13"})
	add_room(map, "12", Vector3i(0, 0, 0), {"east": "14"})
	add_room(map, "13", Vector3i(1, 1, 0), {"west": "11"})
	add_room(map, "14", Vector3i(1, 0, 0), {"west": "12"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"north": {"rooms": ["11"], "front": "13 west", "display": "miniature", "portals": {"13 west": {"at": [0, 0.75], "size": [1, 1.5]}}},
		"south": {"rooms": ["12"], "front": "14 west", "display": "miniature", "portals": {"14 west": {"at": [0, -0.25], "size": [1, 0.5]}}}}))
	var layout: MapLayout = map.layout
	var over: Array[StringName] = MapLayout.spaces_over(layout, MapLayout.WORLD, Vector3i(0, 0, 0))
	check(over.has(&"north") and over.has(&"south"), "Both footprints meeting in a cell are over it: %s" % [over])
	check(RectIndex.pick(layout, MapLayout.WORLD, Vector3(0.0, 0.0, 4.0)) == "12" and RectIndex.pick(layout, MapLayout.WORLD, Vector3(0.0, 0.0, -4.0)) == "11",
		"and a click on each half finds its own room: %s, %s" % [RectIndex.pick(layout, MapLayout.WORLD, Vector3(0.0, 0.0, 4.0)),
			RectIndex.pick(layout, MapLayout.WORLD, Vector3(0.0, 0.0, -4.0))])


func check_side_ways() -> void:
	var xml_path: String = "user://local-spaces-side-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://local-spaces-side-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, Maps.side_ways_map())
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(Maps.side_ways_spaces())) == OK, "The nook's overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(overlay_path), map), "The nook's overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	var layout: MapLayout = map.layout
	var nook: Dictionary = layout.space(&"nook:test")
	check(nook.get("display") == "miniature" and is_equal_approx(float(nook.get("scale", 0.0)), 0.5) and layout.miniature_space(&"nook:test"),
		"The nook is a miniature at half size, walked in place: %s at %s" % [nook.get("display"), nook.get("scale")])
	var north: int = Grid.SIDES.find("north")
	var south: int = Grid.SIDES.find("south")
	var east: int = Grid.SIDES.find("east")
	check(RectIndex.main_door(layout, "2", "10") and RectIndex.adjacent(layout, "2", "10", north), "Its door is walked, as ever")
	check(not RectIndex.main_door(layout, "3", "11") and RectIndex.adjacent(layout, "3", "11", north) and RectIndex.adjacent(layout, "11", "3", south),
		"and so is the street's way into its far room, drawn beside the street, both ways")
	check(RectIndex.adjacent(layout, "5", "10", south) and RectIndex.adjacent(layout, "10", "5", north), "and the field's way in from the north")
	check(not RectIndex.adjacent(layout, "4", "11", north), "but not the way from further along the street, its doors a room and more apart")
	check(not RectIndex.adjacent(layout, "7", "11", east), "nor the field's with the nook's first room between")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var baked_folder: String = BakedFixture.folder_for("local_spaces_synthetic")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, walk_side_ways.bind(xml_path, overlay_path))

func walk_side_ways(xml_path: String, overlay_path: String) -> void:
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "The explorer loads the nook's map")
		return
	var window: MapWindow = app.window
	app.navigator.request_room("3", true)
	await settle_scene()
	check(app.walker.step_way("3", "11") == "north" and app.walker.meeting_side("3", "11") == "north" and app.walker.step_way("5", "10") == "south"
		and app.walker.step_way("2", "10") == "north", "The ways in are steps: %s, %s, %s" % [app.walker.step_way("3", "11"), app.walker.step_way("5", "10"),
			app.walker.step_way("2", "10")])
	check(app.walker.step_way("4", "11").is_empty() and app.walker.step_way("7", "11").is_empty(), "the far one and the one behind a room are jumps: %s, %s" % [app.walker.step_way("4", "11"), app.walker.step_way("7", "11")])
	var doors: PackedVector3Array = app.walker.doorways("3", "11", "north", app.actor.position, app.walker.player_spot("11", "south"))
	var street_door: Vector3 = window.in_room("3", Vector3(0.0, 0.0, -Grid.SIZE * 0.5))
	var nook_door: Vector3 = window.in_room("11", Vector3(0.0, 0.0, Grid.SIZE * 0.5))
	check(doors.size() == 2 and RectIndex.flat(doors[0] - street_door, false).length() < 0.01
		and RectIndex.flat(doors[1] - nook_door, false).length() < 0.01 and absf(nook_door.x - street_door.x) > 8.0,
		"The walk goes out by the street's north door and in by the far room's south door, drawn apart: %s" % [doors])
	var through: PackedVector3Array = app.walker.doorways("2", "10", "north", window.center("2"), app.walker.player_spot("10", "south"))
	var shared: Vector2 = RectIndex.way_crossing(app.layout, "2", "10")
	check(through.size() == 1 and absf(through[0].x - (shared.x - window.origin.x) * Grid.SIZE) < 0.01
		and app.walker.doorways("3", "4", "east", window.center("3"), app.walker.player_spot("4", "west")).is_empty(),
		"and so through the nook's own door, where it meets the street off the street's middle; along the street it goes straight: %s" % [through])
	app.navigator.request_room("11")
	check(app.actor.moving(), "Into the far room the body walks")
	await walked()
	app.walker.fit_to_room(1.0)
	check(app.actor.position.is_equal_approx(app.walker.player_spot("11", "south")) and app.body_came_from == "south",
		"and stands inside the door it came in by: %s" % app.actor.position)
	check(RectIndex.flat(app.body_facing).is_equal_approx(Vector3.FORWARD) and is_equal_approx(app.actor.scale.x, 0.5),
		"facing into the room, at the nook's size: %s, %s" % [app.body_facing, app.actor.scale.x])
	app.navigator.request_room("3")
	check(app.actor.moving(), "Out again the body walks")
	await walked()
	check(app.actor.position.is_equal_approx(app.walker.player_spot("3", "north")) and app.body_came_from == "north",
		"back to the street, inside its north door: %s" % app.actor.position)
	app.navigator.request_room("4")
	await walked()
	app.navigator.request_room("11")
	check(not app.actor.moving() and app.actor.position.is_equal_approx(app.walker.player_spot("11", "")),
		"From further along the body is put in the far room, a jump")
	app.navigator.request_room("4", true)
	await settle_scene()
	var hut_door: Vector3 = window.in_room("20", Vector3(0.0, 0.0, -Grid.SIZE * 0.5))
	var into_hut: PackedVector3Array = app.walker.doorways("4", "20", "south", app.actor.position, app.walker.player_spot("20", "north"))
	check(app.walker.step_way("4", "20") == "south" and bool(app.layout.space(&"hut:test").get("inside", false)) and into_hut.size() == 1
		and RectIndex.flat(into_hut[0] - hut_door, false).length() < 0.01,
		"The hut inside the street room is walked into by its own door alone: %s, the hut's door at %s" % [into_hut, hut_door])
	app.navigator.request_room("20")
	await walked()
	var in_hut: Vector3 = app.actor.position
	var out_of_hut: PackedVector3Array = app.walker.doorways("20", "4", "north", in_hut, app.walker.player_spot("4", "south"))
	check(out_of_hut.size() == 1 and RectIndex.flat(out_of_hut[0] - hut_door, false).length() < 0.01,
		"and left by it alone, not by the street's south door behind the hut: %s" % [out_of_hut])
	app.navigator.request_room("4")
	var deepest: float = in_hut.z
	while app.actor.moving():
		deepest = maxf(deepest, app.actor.position.z)
		await process_frame
	check(deepest <= in_hut.z + 0.01 and app.actor.position.is_equal_approx(app.walker.player_spot("4", "south")),
		"The body walks straight out of the hut to the front of its door, never deeper into it first: %.2f from %.2f" % [deepest, in_hut.z])
	root.remove_child(app)
	app.queue_free()
	await process_frame
	app = null

func check_small_town() -> void:
	var labels: PackedStringArray = []
	for part: Array in TownModel.walled(7.0, 7.0, {}, "patch:mume:648794"):
		labels.append(str(part[2]))
	check("Wall" in labels and not "Houses" in labels, "A town seven units across is its wall and towers alone: %s" % labels)

func check_face_taken() -> void:
	var map := MapCatalogue.new()
	add_room(map, "20", Vector3i(1, 0, 0), {"west": "30", "up": "10", "north": "40"})
	add_room(map, "10", Vector3i(0, 0, 0), {"down": "20"})
	add_room(map, "40", Vector3i(1, 1, 0), {"south": "20"})
	add_room(map, "30", Vector3i(-5, 0, 1), {"east": "20"})
	var layout: MapLayout = map.layout
	var across := Vector2(-Grid.SIZE, 0.0)
	check(LayoutPlacement.face_taken(layout, "20", 0, across, Vector2.ONE * Grid.SIZE, false)
		and LayoutPlacement.face_taken(layout, "20", 0, across, Vector2.ONE * Grid.SIZE, true),
		"A footprint on the cell of the room its front room climbs up to stands in the face, not on that room")
	check(not LayoutPlacement.face_taken(layout, "20", 1, Vector2(0.0, Grid.SIZE), Vector2.ONE * Grid.SIZE, false),
		"A level neighbour's cell is no face")
	check(not LayoutPlacement.face_taken(layout, "20", 0, Vector2(-4.5, 0.0), Vector2.ONE * 7.0, true),
		"and a spot inside the front room against the side is already in the face")


func check_rules() -> void:
	var xml_path: String = "user://local-spaces-rules-%d.xml" % OS.get_process_id()
	var rules_path: String = "user://local-spaces-rules2-%d.xml" % OS.get_process_id()
	scratch.append_array([xml_path, rules_path])
	for pair: Array in [[xml_path, Maps.made_up_map()], [rules_path, Maps.rules_map()]]:
		SeedMaps.write(str(pair[0]), str(pair[1]))
	var overlay := MapOverlay.new()
	OverlayMerge.load_files(overlay, [], null, false)
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	LayoutSpaces.apply_spaces(map.layout, {}, rules)
	var layout: MapLayout = map.layout
	print("Rules on the made-up map: %s in %.1f ms" % [SpaceRead.space_ids(layout), rules.elapsed_ms])
	check(layout.warnings.is_empty(), "The rules' spaces apply without warnings: %s" % [layout.warnings])
	check(int(rules.census["special"]["components"]) == 7 and int(rules.census["special"]["kept_in_world"]) == 5,
		"Seven parts no exit reaches; the five fields standing among the street's rooms stay in the world: %s" % [rules.census["special"]])
	check(layout.space(space_holding(layout, "90")).get("display", "") == "hidden" and layout.space(space_holding(layout, "24")).get("display", "") == "hidden"
		and layout.frame_of("21") == MapLayout.WORLD, "The hall no exit reaches and the lone field away from the street are hidden")
	check(int(rules.census["cut"]["patches"]) == 3, "The cut leaves three patches: %s" % [rules.census["cut"]])
	var house_id: StringName = &""
	for id: StringName in rules.entries:
		if "30" in (rules.entries[id].get("members", []) as Array):
			house_id = id
	check(not house_id.is_empty() and rules.entries[house_id]["rule"] == "house" and house_id in layout.in_world
		and space_holding(layout, "30").is_empty() and layout.frame_of("30") == MapLayout.WORLD and layout.frame_of("31") == MapLayout.WORLD,
		"The house rule finds the two rooms behind one door, left rooms of the world in their own cells (FEAT.119): %s in %s" % [house_id, layout.in_world])
	check(SpaceRules.building_icon("door", 9, 9, 1, true) == "house" and SpaceRules.building_icon("temple", 3, 3, 1, true) == "house"
		and SpaceRules.building_icon("door", 9, 9, 3, true) == "tower",
		"A hallway's nine roofed rooms are a house, a temple of roofed rooms too, three storeys a tower")
	check(SpaceRules.building_icon("barrow", 4, 4, 1, true) == "door" and SpaceRules.building_icon("door", 16, 16, 1, false) == "door"
		and SpaceRules.building_icon("temple", 1, 2, 1, true) == "door" and SpaceRules.building_icon("temple", 0, 4, 1, true) == "door",
		"A crypt keeps its doorway into the ground, and so do rooms no word calls a building, half under rock, or open to the sky")
	check(SpaceRules.keep_icon(["tower"], 3, 1, false) == "tower" and SpaceRules.keep_icon(["tower"], 3, 1, true) == "dark_tower"
		and SpaceRules.keep_icon(["displaced"], 3, 2, false) == "tower"
		and SpaceRules.keep_icon(["keep"], 2, 4, false) == "gate" and SpaceRules.keep_icon(["keep"], 3, 4, false) == "gate",
		"A stacked tower named as a keep draws as a tower or dark tower, while a wide keep keeps its gate")
	check_fortress_tower_icon(overlay)
	var cottage: Dictionary = layout.space(space_holding(layout, "40"))
	check(not cottage.is_empty() and cottage["display"] == "miniature" and is_equal_approx(float(cottage["scale"]), 0.5)
		and cottage["kind"] == "hut", "The cottage drawn far away is a displaced patch, a hut at half size: %s %s" % [cottage.get("kind"), cottage.get("scale")])
	var tower: Dictionary = layout.space(space_holding(layout, "50"))
	check(not tower.is_empty() and tower["display"] == "portal" and tower["icon"] == "tower" and bool(tower["inside"])
		and "tower" in (tower["found"]["rules"] as Array) and int(tower["storeys"]) == 6,
		"The tower drawn in a row is a patch the tower rule covers, stacked, a tower model: %s" % [tower.get("icon")])
	var cave: Dictionary = layout.space(space_holding(layout, "70"))
	check(not cave.is_empty() and cave["kind"] == "cave" and cave["display"] == "miniature" and cave["icon"] == "cave"
		and cave["display_by"] == "in place" and is_equal_approx(float(cave["scale"]), 1.0),
		"The two rooms under rock are a cave, drawn in place at full size: %s by %s" % [cave.get("display"), cave.get("display_by")])
	check(str(cave["evidence"]).contains("joined to the world only by exits of 10 cells or more"), "and say why: " + str(cave.get("evidence", "")))

	var second := MapCatalogue.new()
	check(second.load_map(rules_path), second.error)
	var found: SpaceRules = SpaceRulesLoad.derive(second, overlay, false)
	LayoutSpaces.apply_spaces(second.layout, {}, found)
	layout = second.layout
	print("Rules on the rules map: %s" % [SpaceRead.space_ids(layout)])
	check(layout.warnings.is_empty(), "The rules map applies without warnings: %s" % [layout.warnings])
	var cellar_id: StringName = space_holding(layout, "20")
	var platform_id: StringName = space_holding(layout, "40")
	var cellar: Dictionary = layout.space(cellar_id)
	check(not cellar.is_empty() and SpaceSchema.front_stair(cellar) == "down" and SpaceSchema.front_side(cellar) == -1 and SpaceSchema.front_into(cellar) == "20",
		"The cellar is entered by the street's way down, not taken as north: %s %s" % [SpaceSchema.front_stair(cellar), SpaceSchema.front_side(cellar)])
	if not cellar.is_empty():
		var spot: Array = WayShape.exit_place("down")["at"]
		check(cellar["footprint_by"] == "stairwell" and (LayoutPlacement.fit_in_units(cellar)["at"] as Vector2).is_equal_approx(Vector2(float(spot[0]), float(spot[1])))
			and cellar["icon"] in ["stair", "shaft"], "Its model stands at the street room's stairwell, a %s: %s" % [cellar["icon"], cellar["front_fit"]])
		check(cellar["display"] == "miniature" and is_equal_approx(float(cellar["fit"]), 1.0),
			"and it fits under the street at full size: %s %s" % [cellar["display"], cellar["fit"]])
		var under: Vector3 = RectIndex.room_transform(layout, "20", MapLayout.WORLD).origin
		var stairwell: Vector3 = (cellar["footprint_centre"] as Vector3)
		check(is_equal_approx(under.y, -Grid.LEVEL_HEIGHT) and Vector2(under.x, under.z).is_equal_approx(Vector2(stairwell.x, stairwell.z)),
			"Its entrance stands right under the stairwell, a storey down: %s under %s" % [under, stairwell])
		var down: Dictionary = RectIndex.crossing(layout, "2", "20")
		var up: Dictionary = RectIndex.crossing(layout, "20", "2")
		check(bool(down.get("entering", false)) and down.get("side") == "down" and down.get("arrive") == "up"
			and not bool(up.get("entering", true)) and up.get("arrive") == "down",
			"Down the stair is entering, arriving off the cellar's way up; up it is leaving: %s %s" % [down, up])
	var platform: Dictionary = layout.space(platform_id)
	check(not platform.is_empty() and SpaceSchema.front_stair(platform) == "up" and platform["icon"] == "shaft",
		"The platform up a ladder is entered by a way up, a shaft: %s %s" % [SpaceSchema.front_stair(platform), platform.get("icon")])
	var twins: Dictionary = layout.space(space_holding(layout, "61"))
	check(not twins.is_empty() and (twins["claimed"] as Array).size() == 5 and layout.space_of("61") == space_holding(layout, "61")
		and SpaceSchema.front_into(twins) == "50" and twins["name"] == "Twintown" and (found.census["merged"] as Array).size() == 1,
		"The place of one area drawn in two pieces is one space, entered where its larger piece is: %s" % [twins.get("claimed")])
	var yard: Dictionary = layout.space(space_holding(layout, "70"))
	var guard: Dictionary = layout.space(space_holding(layout, "71"))
	check(not yard.is_empty() and SpaceSchema.front_into(yard) == "70" and layout.space_of("70") == space_holding(layout, "70"),
		"The yard keeps its only way in, the gatehouse, though the gatehouse is a building's room: %s" % [SpaceSchema.front_into(yard)])
	check(not guard.is_empty() and guard["parent"] == space_holding(layout, "70") and layout.space_of("71") == space_holding(layout, "71")
		and int(found.census.get("kept_entrances", 0)) == 1, "and the rest of the building nests inside the yard, entered from the gatehouse")
	LayoutSpaces.apply_spaces(second.layout, {str(cellar_id): {"state": "rejected"}, str(platform_id): {"icon": "stair"}}, found)
	check(layout.space(cellar_id).is_empty() and cellar_id in layout.rejected and layout.frame_of("20") == MapLayout.WORLD,
		"A rules' space a hand turned down is gone, and its rooms are the world's")
	check(layout.space(platform_id)["icon"] == "stair" and layout.space(platform_id)["icon_by"] == "hand"
		and layout.space(platform_id)["origin"] == "rule", "A hand's model over a rules' space wins, and the space still says the rule found it")
	var overlay_path: String = "user://local-spaces-rules-%d.json" % OS.get_process_id()
	scratch.append(overlay_path)
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(OverlaySchema.empty())) == OK, "An empty overlay is written")
	var before: String = FileAccess.get_file_as_string(overlay_path)
	var journal: String = "user://local-spaces-journal-%d" % OS.get_process_id()
	var tool := GeoTool.new()
	tool.journal.dir = journal
	var layers: Array[String] = [overlay_path]
	tool.layers = layers
	var held := MapOverlay.new()
	check(OverlayMerge.load_files(held, layers, second), held.error)
	LayoutSpaces.apply_spaces(second.layout, {}, found)
	tool.use_world(second, held, overlay_path)
	check(OverlayIO.save_file(held, overlay_path) == OK, "The empty overlay is saved as the game saves it")
	before = FileAccess.get_file_as_string(overlay_path)
	var said: Dictionary = tool.apply_script("space nowhere:test\nsreject")
	check(not bool(said.get("ok", false)) and FileAccess.get_file_as_string(overlay_path) == before, "A space no layer names is refused: %s" % [said])
	tool.reload_overlay()
	said = tool.apply_script("space %s\nsreject" % cellar_id)
	var written: String = FileAccess.get_file_as_string(overlay_path)
	check(bool(said.get("ok", false)) and ('"%s": {"state": "rejected"}' % cellar_id) in written,
		"Turning down a space the rules find writes its line: %s" % [said])
	tool.reload_overlay()
	said = tool.apply_script("space %s\nsrestore" % cellar_id)
	check(FileAccess.get_file_as_string(overlay_path) == before, "and restoring it takes the line out: %s" % [said])
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(journal))


func check_rock() -> void:
	var look: Dictionary = {"rock_colour": Color(0.43, 0.41, 0.37), "turf_colour": Color(0.43, 0.48, 0.34), "tint": Color.WHITE,
		"saturation": 0.2}
	var mouths: Array[Dictionary] = [{"cell": Vector2i.ZERO, "side": 3}]
	var crowded: Array[Dictionary] = [{"cell": Vector2i.ZERO, "side": 0}, {"cell": Vector2i.ZERO, "side": 3}]
	for style: String in RockMass.STYLES:
		var rock: MeshInstance3D = RockMass.build([Vector2i.ZERO], mouths, crowded, 7, style, look)
		var points: PackedVector3Array = rock.mesh.get_faces()
		var over: bool = true
		var west: bool = true
		var north_out: float = 0.0
		var west_out: float = 0.0
		var sunk: bool = true
		var walls: bool = true
		for along: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
			for back: Vector3 in [Vector3(8.45, 30.0, along), Vector3(-8.45, 30.0, along), Vector3(along, 30.0, -8.45)]:
				walls = walls and 30.0 - first_hit(points, back, Vector3.DOWN) >= RockMass.WALL_TOP
		for point: Vector3 in points:
			if absf(point.x) < 7.9 and absf(point.z) < 7.9 and point.y < RockMass.EDGE - 0.01:
				over = false
			if point.x < -8.0 - RockMass.CLOSE_REACH - 0.6 and absf(point.z) < 7.0 and point.y > RockMass.SINK + 0.4:
				west = false
			if point.y > RockMass.SINK + 0.4 and absf(point.x) < 7.0 and point.z < -8.0:
				north_out = maxf(north_out, -8.0 - point.z)
			if point.y > RockMass.SINK + 0.4 and absf(point.z) < 7.0 and point.x < -8.0:
				west_out = maxf(west_out, -8.0 - point.x)
			if absf(point.x) > 8.0 + RockMass.MARGIN - 0.1 or absf(point.z) > 8.0 + RockMass.MARGIN - 0.1:
				sunk = sunk and point.y <= RockMass.SINK + 0.05
		var clear: bool = true
		var dark: bool = true
		var veil := rock.get_node_or_null("Mouth") as MeshInstance3D
		for across: float in [-0.5, 0.0, 0.5]:
			for height: float in [0.4, 1.4, 2.4]:
				var from := Vector3(across, height, 8.0 + RockMass.CLOSE_REACH + 3.0)
				clear = clear and first_hit(points, from, Vector3.FORWARD) > from.z - 8.0
				dark = dark and veil != null and first_hit(veil.mesh.get_faces(), from, Vector3.FORWARD) < from.z - 8.0
		check(over, "%s: over the room's cells the rock stands clear of the walls' tops" % style)
		check(walls, "%s: and over the backs of its walls outside them" % style)
		check(clear, "%s: nothing of it stands in the way in through the mouth" % style)
		check(dark, "%s: and the opening is dark behind" % style)
		check(west, "%s: past an edge with a room beyond it the rock has gone within %.1f" % [style, RockMass.CLOSE_REACH])
		check(north_out > west_out, "%s: past a free edge it runs further out into the land than that: %.2f, %.2f" \
			% [style, north_out, west_out])
		check(sunk, "%s: and its edge lies under the land" % style)
		rock.free()
	var massif: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]
	var close: Array[Dictionary] = [{"cell": Vector2i.ZERO, "side": 0}, {"cell": Vector2i.ZERO, "side": 3},
		{"cell": Vector2i(1, 0), "side": 2}]
	for style: String in RockMass.STYLES:
		var rock: MeshInstance3D = RockMass.build([Vector2i.ZERO], mouths, close, 11, style, look, massif)
		var points: PackedVector3Array = rock.mesh.get_faces()
		var covered: bool = true
		for cell: Vector2i in massif:
			var reach: float = Grid.SIZE * 0.5 - RockMass.RECEDE - 1.0
			for dx: float in [-reach, 0.0, reach]:
				for dz: float in [-reach, 0.0, reach]:
					var above := Vector3(cell.x * Grid.SIZE + dx, 30.0, -cell.y * Grid.SIZE + dz)
					covered = covered and 30.0 - first_hit(points, above, Vector3.DOWN) > RockMass.EDGE
		var clearance: bool = true
		var crown: float = -INF
		var over_room: float = -INF
		for point: Vector3 in points:
			var room: bool = absf(point.x) < 7.9 and absf(point.z) < 7.9
			if room and point.y < RockMass.EDGE - 0.01:
				clearance = false
			if room:
				over_room = maxf(over_room, point.y)
			elif point.x > 8.0 or point.z < -8.0:
				crown = maxf(crown, point.y)
		var feet: Array[float] = []
		for x: int in range(-6, 23, 2):
			var reach: float = 0.0
			for out: int in range(0, 12):
				var at := Vector3(x, 30.0, -24.0 - out - 0.5)
				if 30.0 - first_hit(points, at, Vector3.DOWN) > RockMass.SINK + 0.4:
					reach = out + 0.5
			feet.append(reach)
		var wander: float = feet.max() - feet.min()
		check(covered, "%s: with a massif the rock covers its cells" % style)
		check(clearance, "%s: and the room's cells keep their clearance under it" % style)
		check(crown >= 8.0 and crown > over_room, "%s: its crown over the massif stands higher than over the room: %.1f, %.1f" % [style,
			crown, over_room])
		check(wander > 1.2, "%s: its foot wanders off the cells' square, by %.1f along a free edge" % [style, wander])
		rock.free()
	check(RockMass.style_for("MOUNTAINS") == "crag" and RockMass.style_for("HILLS") == "tor" and RockMass.style_for("FIELD") == "knoll",
		"The rock's look follows the country: a crag in the mountains, a tor in the hills, a knoll elsewhere")
	check(RockMass.style_for("FIELD", "To the south, the land rises up an abrupt and difficult rocky slope.") == "crag"
		and RockMass.style_for("FIELD", "The boulder-strewn hilltops' surface is pocked with nooks.") == "tor"
		and RockMass.style_for("MOUNTAINS", "A quiet meadow.") == "crag",
		"and the words of the room it is entered from: a rocky slope a crag, boulders a tor")

static func first_hit(faces: PackedVector3Array, from: Vector3, direction: Vector3) -> float:
	var best: float = INF
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, direction, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			best = minf(best, from.distance_to(hit as Vector3))
	return best

func synthetic() -> void:
	var xml_path: String = "user://local-spaces-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://local-spaces-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, Maps.made_up_map())
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(Maps.made_up_spaces())) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(overlay_path), map), "The made-up overlay loads: " + overlay.error)
	var started: int = Time.get_ticks_usec()
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	print("Made-up spaces applied in %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	check_frames(map, overlay)
	lap("the made-up map's frames")
	await check_explorer(xml_path, overlay_path)
	lap("the explorer on the made-up map")
	check_tool(map, overlay_path)
	lap("tools/geo_tool.gd on the made-up map")

func check_frames(map: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = map.layout
	var frames: Dictionary = {"30": &"house:test", "31": &"house:test", "40": &"cottage:test", "41": &"cottage:test",
		"50": &"tower:test", "51": &"tower:test", "55": &"tower:test", "56": &"closet:test", "90": &"special:test", "3": MapLayout.WORLD,
		"21": MapLayout.WORLD, "80": &"hamlet:test", "81": &"hamlet:test", "82": &"hut:test", "84": &"hut:test"}
	for id: String in frames:
		check(layout.space_of(id) == frames[id], "Room %s is in space '%s', not '%s'" % [id, frames[id], layout.space_of(id)])
	var drawn_in: Dictionary = {"30": MapLayout.WORLD, "41": MapLayout.WORLD, "50": &"tower:test", "55": &"tower:test",
		"56": &"tower:test", "90": &"special:test", "80": MapLayout.WORLD, "82": MapLayout.WORLD, "84": MapLayout.WORLD, "70": MapLayout.WORLD}
	for id: String in drawn_in:
		check(layout.frame_of(id) == drawn_in[id], "Room %s is drawn in frame '%s', not '%s'" % [id, drawn_in[id], layout.frame_of(id)])
	check(SpaceRead.space_ids(layout).size() == 8, "Eight spaces, and the shipped ones this map lacks are left out: %s" % [SpaceRead.space_ids(layout)])
	for id: String in ["40", "50", "53", "56", "90"]:
		check(layout.rooms_at(MapLayout.WORLD, layout.mmapper_cell(id)).is_empty(), "Room %s has left the world's cell it was drawn in" % id)
	for id: String in map.room_table.ids():
		var frame: StringName = layout.frame_of(id)
		for cell: Vector3i in layout.cells_under(id):
			check(id in layout.index_of(frame).get(cell, []), "Room %s is in the index of %s at %s" % [id, frame, cell])
		for other: StringName in [MapLayout.WORLD] + SpaceRead.space_ids(layout):
			if other == frame or layout.miniature_space(other):
				continue
			for cell: Variant in layout.index_of(other):
				check(not id in layout.index_of(other)[cell], "Room %s is in no other frame's index, but %s's at %s" % [id, other, cell])
	var crossed: Array[String] = []
	for id: String in map.room_table.ids():
		for side: int in range(4):
			for other: String in layout.beside(id, side):
				if layout.frame_of(other) != layout.frame_of(id):
					crossed.append("%s-%s" % [id, other])
		for other: String in RectIndex.above(layout, id) + RectIndex.below(layout, id):
			if layout.frame_of(other) != layout.frame_of(id):
				crossed.append("%s^%s" % [id, other])
	check(crossed.is_empty(), "beside(), above() and below() never cross a frame: %s" % [crossed])
	check(layout.beside("3", 1) == ["30"] and layout.beside("30", 3) == ["3"],
		"The street and the house's door stand beside each other: one frame, the house at full size in its own cells")
	check(layout.beside("30", 1) == ["31"], "The house's two rooms are beside each other")
	var base: Vector3i = layout.cell_of("50")
	check(base == Vector3i(60, 20, 0), "The tower's entrance keeps its own MMapper cell")
	for storey: int in range(6):
		var id: String = str(50 + storey)
		check(layout.cell_of(id) == base + Vector3i(0, 0, storey), "Storey %d of the tower stands over the one below: %s" % [storey, layout.cell_of(id)])
		var drawn: Vector3 = RectIndex.room_transform(layout, id, &"tower:test", base).origin
		check(drawn.is_equal_approx(Vector3(0.0, storey * Grid.LEVEL_HEIGHT, 0.0)),
			"and is drawn one level height over it: %s" % drawn)
		if storey < 5:
			check(RectIndex.above(layout, id) == [str(51 + storey)], "Over storey %d is storey %d" % [storey, storey + 1])
	check(RectIndex.below(layout, "50").is_empty() and RectIndex.above(layout, "55").is_empty(), "Nothing under the base or over the top")
	check((layout.space(&"tower:test")["fallbacks"] as Array).is_empty(), "Every storey of the tower stacked")
	check(RectIndex.level_of(layout, "55") == 0 and RectIndex.level_of(layout, "41") == 0, "A member's level is the level of the anchor it is entered from")
	var house: Dictionary = layout.space(&"house:test")
	check(house["display"] == "miniature" and is_equal_approx(float(house["scale"]), 1.0) and house["footprint_by"] == "fit",
		"A house that fits the cells it stands in is a miniature at 1: %s at %s" % [house["display"], house["scale"]])
	var cottage: Dictionary = layout.space(&"cottage:test")
	check(cottage["display"] == "miniature" and is_equal_approx(float(cottage["scale"]), 0.5) and SpaceSchema.front_into(cottage) == "40",
		"A cottage of two rooms squeezed into one cell is a miniature at 0.5: %s at %s" % [cottage["display"], cottage["scale"]])
	var tower: Dictionary = layout.space(&"tower:test")
	check(tower["display"] == "portal" and tower["icon"] == "tower" and tower["icon_by"] == "rooms" and bool(tower["inside"]),
		"A tower that cannot fit is a portal, the model of a tower standing inside its anchor room: %s %s" % [tower["display"], tower["icon"]])
	check((tower["claimed"] as Array).size() == 7 and (tower["members"] as Array).size() == 6,
		"The displaced rule finds the tower's seven rooms, one of them nested: %s" % [tower["claimed"]])
	var closet: Dictionary = layout.space(&"closet:test")
	check(closet["parent"] == &"tower:test" and closet["display"] == "miniature", "A space nested in another stands in that one's frame")
	var special: Dictionary = layout.space(&"special:test")
	check(special["display"] == "hidden" and special["display_by"] == "no way in", "Rooms no exit reaches are hidden")
	check(RectIndex.spaces_in(layout, MapLayout.WORLD) == [&"cave:test", &"cottage:test", &"hamlet:test", &"house:test", &"tower:test"],
		"The spaces drawn in the world: %s" % [RectIndex.spaces_in(layout, MapLayout.WORLD)])
	check(RectIndex.spaces_in(layout, &"tower:test") == [&"closet:test"] and RectIndex.spaces_in(layout, &"hamlet:test") == [&"hut:test"], "and in the tower and the hamlet")
	var hamlet: Dictionary = layout.space(&"hamlet:test")
	var hut: Dictionary = layout.space(&"hut:test")
	check(hamlet["display"] == "miniature" and hut["display"] == "miniature" and hut["parent"] == &"hamlet:test",
		"The hamlet is a miniature, and the hut a miniature in it: %s, %s in %s" % [hamlet["display"], hut["display"], hut["parent"]])
	check(RectIndex.authored_cell(layout, "83").z == RectIndex.authored_cell(layout, "82").z + 1 and RectIndex.authored_cell(layout, "84").z == RectIndex.authored_cell(layout, "82").z - 1,
		"The hut's loft stands over it and its cellar under it in its own layout: %s %s %s" % [RectIndex.authored_cell(layout, "83"),
			RectIndex.authored_cell(layout, "82"), RectIndex.authored_cell(layout, "84")])
	var hut_scale: float = layout.scale_of("82")
	check(layout.rect_of("83").is_equal_approx(layout.rect_of("82")) and layout.rect_of("84").is_equal_approx(layout.rect_of("82"))
		and layout.storey_of("83") == layout.storey_of("82") and layout.storey_of("84") == layout.storey_of("82")
		and is_equal_approx(layout.ground.band_lift("83"), Grid.LEVEL_HEIGHT * hut_scale)
		and is_equal_approx(layout.ground.band_lift("84"), -Grid.LEVEL_HEIGHT * hut_scale) and is_equal_approx(layout.ground.band_lift("82"), 0.0),
		"and in the world over the same rectangle, a storey up and down at its scale %.3f: %s %s %s" % [hut_scale, layout.ground.band_lift("83"),
			layout.ground.band_lift("82"), layout.ground.band_lift("84")])
	check(RectIndex.stands_over(layout, "83", "82") and RectIndex.stands_over(layout, "84", "82") and RectIndex.above(layout, "82") == ["83"] and RectIndex.below(layout, "82") == ["84"]
		and not "83" in layout.beside("81", 1) and (RectIndex.touching(layout, "81", "82") or RectIndex.stands_inside(layout, "82", "81"))
		and not RectIndex.touching(layout, "81", "83"),
		"Adjacency is storey-aware: the lane meets the hut, not its loft")
	check(layout.ground.room_floor("83") - layout.ground.room_floor("82") > 0.1 and layout.ground.room_floor("84") < layout.ground.room_floor("82"),
		"and their floors stand so: %s %s %s" % [layout.ground.room_floor("83"), layout.ground.room_floor("82"), layout.ground.room_floor("84")])
	check(layout.miniature_space(&"house:test") and layout.miniature_space(&"cottage:test") and layout.miniature_space(&"closet:test")
		and layout.miniature_space(&"hamlet:test") and layout.miniature_space(&"hut:test")
		and layout.miniature_space(&"cave:test") and not layout.miniature_space(&"tower:test"), "The miniatures are rooms of the frame round them, the model not")
	check(layout.frame_of("30") == MapLayout.WORLD and layout.frame_of("41") == MapLayout.WORLD and layout.frame_of("56") == &"tower:test"
		and layout.frame_of("82") == MapLayout.WORLD and layout.frame_of("84") == MapLayout.WORLD,
		"A miniature's rooms are drawn in the frame it stands in, a nested one's in the frame its miniature stands in")
	check(RectIndex.crossing(layout, "81", "82").is_empty() and RectIndex.adjacent(layout, "81", "82", 1) and RectIndex.crossing(layout, "8", "80").is_empty(),
		"Into the hamlet and on into its hut is a walk")
	check(RectIndex.crossing(layout, "3", "30").is_empty() and RectIndex.crossing(layout, "30", "3").is_empty(), "A step into the house or out of it crosses nothing")
	check(RectIndex.adjacent(layout, "3", "30", 1) and RectIndex.adjacent(layout, "30", "3", 3) and RectIndex.adjacent(layout, "5", "40", 1),
		"The street and a miniature's entrance stand side by side through its door")
	check(RectIndex.adjacent(layout, "20", "30", 2) and RectIndex.adjacent(layout, "30", "20", 0) and not RectIndex.adjacent(layout, "3", "31", 1),
		"A field drawn beside the house's front room stands beside it, the street room with the front room between not")
	var entering: Dictionary = RectIndex.crossing(layout, "7", "50")
	check(bool(entering.get("entering", false)) and bool(entering.get("main", false)) and entering.get("arrive") == "south",
		"The tower's door is its main entrance, and the body comes in at its south side: %s" % [entering])
	var leaving: Dictionary = RectIndex.crossing(layout, "50", "7")
	check(not bool(leaving.get("entering", true)) and leaving.get("arrive") == "north", "and leaves by the street's north side: %s" % [leaving])
	check(RectIndex.crossing(layout, "3", "4").is_empty() and RectIndex.crossing(layout, "50", "51").is_empty(), "A step within a frame crosses nothing")
	check(RectIndex.crossing(layout, "50", "56").is_empty(), "and one into the guardroom, a miniature in the tower, crosses nothing either")
	var origin := Vector3i(3, 0, 0)
	var on_bedroom: Vector3 = RectIndex.room_transform(layout, "41", MapLayout.WORLD, origin).origin
	check(RectIndex.pick(layout, MapLayout.WORLD, on_bedroom, origin) == "41", "A point on the cottage's bedroom, drawn at half size, picks it")
	var on_back: Vector3 = RectIndex.room_transform(layout, "31", MapLayout.WORLD, origin).origin
	check(RectIndex.pick(layout, MapLayout.WORLD, on_back, origin) == "31", "A point on the house's back room picks it")
	var on_tower: Vector3 = (tower["footprint_centre"] as Vector3) - RectIndex.units(origin)
	check(RectIndex.pick(layout, MapLayout.WORLD, on_tower, origin) == "50", "A point on the tower picks its entrance")
	check(RectIndex.pick(layout, MapLayout.WORLD, RectIndex.room_transform(layout, "21", MapLayout.WORLD, origin).origin, origin) == "21", "and a field is a field")
	var towards_tower: Dictionary = MapPresentation.boundary(map, BakedFixture.baking(overlay), "7", 1)
	check(not bool(towards_tower["opening"]), "The street room with the tower inside keeps a wall on its north side")
	check(bool(MapPresentation.boundary(map, BakedFixture.baking(overlay), "3", 1)["opening"]), "but the house's door is open towards the house")
	check(not bool(MapPresentation.boundary(map, BakedFixture.baking(overlay), "21", 0)["opening"]) and MapPresentation.boundary(map, BakedFixture.baking(overlay), "21", 0)["kind"] != "none",
		"and a field beside a footprint builds its side towards it")
	check(OverlayEditorPanel.space_line(layout, "3").contains("house:test") or OverlayEditorPanel.space_line(layout, "3").contains("Front Room")
		or OverlayEditorPanel.space_line(layout, "3").contains("miniature at 1.00"), "The editor says what is entered from a room: " + OverlayEditorPanel.space_line(layout, "3"))
	check(OverlayEditorPanel.space_line(layout, "53").contains("tower:test"), "and which space a room is in: " + OverlayEditorPanel.space_line(layout, "53"))
	check_house_floor(map)

func check_house_floor(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var kept: Dictionary = map.house_floors
	map.house_floors = {"21": "res://a.glb", "41": "res://a.glb", "53": "res://a.glb"}
	check(layout.realised("41") and layout.frame_of("41") == MapLayout.WORLD, "Room 41 is a miniature's, drawn in the world's frame")
	check(layout.house_floor("21") and layout.house_floor("41"), "A house model's room is the land's floor, on the world's land and in a miniature")
	check(not GroundHeight.built_floor(layout, "41"), "so a miniature's house lays no built plate of its own")
	check(not layout.house_floor("53"), "A room drawn in a tower's frame is no house floor")
	check(not layout.house_floor("30") and not layout.house_floor("40"), "nor a room with no house model")
	check(GroundHeight.building(layout, "41") and GroundHeight.building(layout, "40") == GroundHeight.built_floor(layout, "40"),
		"A house model's room is a building's for what keeps off buildings, as a built floor is (GroundHeight.building())")
	map.house_floors = {"40": "res://a.glb", "41": "res://a.glb"}
	var lifts: Dictionary[String, float] = layout.lifted.lifts.duplicate()
	layout.lifted.lifts["41"] = Grid.LEVEL_HEIGHT * 0.5
	check(LayoutLand.miniature_on_land(layout, layout.space_of("41")), "The cottage stands on the land")
	check(not layout.on_its_ground("41") and not layout.house_floor("41") and layout.house_floor("40"),
		"A room lifted off its miniature's ground is no house floor; its partner on the ground is")
	check(LidPlacement.base_rooms(layout, ["40", "41"]) == ["40"], "A model house with a loft stands its base on the room on the ground: %s"
		% [LidPlacement.base_rooms(layout, ["40", "41"])])
	layout.lifted.lifts["41"] = -Grid.LEVEL_HEIGHT * 0.5
	check(not layout.house_floor("41"), "nor is a room dug under it")
	layout.lifted.lifts = lifts
	check(layout.house_floor("41"), "and back on the ground it is")
	map.house_floors = kept

func check_explorer(xml_path: String, overlay_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var baked_folder: String = BakedFixture.folder_for("local_spaces_synthetic")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, explore.bind(xml_path, overlay_path))

func explore(xml_path: String, overlay_path: String) -> void:
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "The explorer loads the made-up map")
		return
	var made_up: Array[StringName] = [&"cave:test", &"closet:test", &"cottage:test", &"hamlet:test", &"house:test", &"hut:test", &"special:test",
		&"tower:test"]
	var missing: Array[StringName] = []
	for id: StringName in made_up:
		if not id in SpaceRead.space_ids(app.layout):
			missing.append(id)
	var others: Array[StringName] = []
	for id: StringName in SpaceRead.space_ids(app.layout):
		if not id in made_up:
			others.append(id)
	check(missing.is_empty(), "The explorer lays out the made-up spaces: %s missing" % [missing])
	var hidden_only: bool = true
	for id: StringName in others:
		hidden_only = hidden_only and app.layout.derived.has(id) and app.layout.space(id)["display"] == "hidden"
	check(hidden_only and others.size() == 1 and app.layout.superseded.size() == 6,
		"and the rules add only the field no exit reaches, giving way to the hand's six: %s, %s" % [others, app.layout.superseded])
	var window: MapWindow = app.window
	app.navigator.request_room("3", true)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD, "In the street the window draws the world")
	var members: Array[String] = []
	for id: String in window.views:
		if app.layout.frame_of(id) != MapLayout.WORLD:
			members.append(id)
	check(members.is_empty() and window.views.has("21"), "It holds only the world's rooms: %s" % [members])
	check(window.local_spaces.space_roots.size() == 6 and window.local_spaces.space_roots.has(&"house:test") and window.local_spaces.space_roots.has(&"cottage:test")
		and window.local_spaces.space_roots.has(&"tower:test") and window.local_spaces.space_roots.has(&"cave:test") and window.local_spaces.space_roots.has(&"hamlet:test")
		and window.local_spaces.space_roots.has(&"hut:test"), "and a root for each space standing in it, and for the hut in the hamlet: %s" % [window.local_spaces.space_roots.keys()])
	var cottage: LocalSpaceRoot = window.local_spaces.space_roots.get(&"cottage:test")
	var house: LocalSpaceRoot = window.local_spaces.space_roots.get(&"house:test")
	var tower: LocalSpaceRoot = window.local_spaces.space_roots.get(&"tower:test")
	if cottage == null or house == null or tower == null:
		return
	var drawn: Vector3 = cottage.transform.basis.get_scale()
	var kitchen: Rect2 = app.layout.rect_of("40")
	var bedroom_rect: Rect2 = app.layout.rect_of("41")
	check(cottage.display == "miniature" and is_equal_approx(drawn.y, 0.5) and is_equal_approx(cottage.window_scale(), 0.5)
		and is_equal_approx(minf(kitchen.size.x, kitchen.size.y), 0.5) and is_equal_approx(maxf(kitchen.size.x, kitchen.size.y), 1.0)
		and is_equal_approx(kitchen.merge(bedroom_rect).get_area(), 1.0) and window.views.has("40") and window.views.has("41")
		and is_equal_approx(window.drawn_scale("40"), 0.5),
		"The cottage is drawn at half size, both its rooms filling its cell between them, rooms of the window: %s %s" % [kitchen, bedroom_rect])
	check(house.display == "miniature" and house.scale.is_equal_approx(Vector3.ONE) and window.views.has("30") and window.views.has("31")
		and is_equal_approx(window.drawn_scale("30"), 1.0), "The house at full size")
	var room_lamps: int = 0
	for id: String in ["30", "31", "40", "41"]:
		room_lamps += window.views[id].find_children("RoomLamp", "OmniLight3D", true, false).size() if window.views.has(id) else 0
	check(cottage.lamp_count() == 0 and house.lamp_count() == 0 and room_lamps == 0 and window.views.has("40") and window.views["40"].miniature,
		"A miniature's rooms have no lamps: %d" % room_lamps)
	var lit := MapRoomView.new()
	root.add_child(lit)
	lit.build_map_room(app.catalogue, app.overlay, "40")
	check(lit.find_children("RoomLamp", "OmniLight3D", true, false).size() == 1, "though its room built in full would have one")
	lit.queue_free()
	check(tower.display == "portal" and tower.icon != null and tower.icon.kind == "tower" and tower.icon.origin == "rooms"
		and none_built(window, tower), "The tower is its model, none of its rooms built")
	check(not cottage.roofs.is_empty() and cottage.cap == null, "The cottage keeps its lid")
	var cave: LocalSpaceRoot = window.local_spaces.space_roots.get(&"cave:test")
	check(cave != null and cave.display == "miniature" and cave.icon == null and cave.cap != null and is_equal_approx(cave.scale.x, 1.0)
		and window.views.has("70") and window.views.has("71"), "A cave of two rooms is drawn in place, both its rooms under a cap of rock")
	for id: String in ["40", "41"]:
		if not window.views.has(id):
			continue
		for label: Label3D in window.views[id].find_children("*", "Label3D", true, false):
			check(not label.visible or label.text == "DEATHTRAP" or label in window.views[id].exit_labels \
				or str(label.name).begins_with(RoomExits.WAY_ARROW), "A miniature's labels are off: " + label.text)
	check(window.horizon.tile_indices.size() == 5, "The distant map has a tile for each space in the world: %d" % window.horizon.tile_indices.size())
	for id: String in window.horizon.indices:
		check(app.layout.frame_of(id) == MapLayout.WORLD, "The world's distant map leaves out the space's room " + id)
	var camera: Camera3D = app.rig.camera
	app.rig.follow_enabled = false
	app.rig.focus = window.center("5") + Vector3.UP * 0.7
	camera.size = 90.0
	app.rig.update_camera()
	await process_frame
	var bedroom: MapRoomView = window.views.get("41")
	if bedroom != null:
		check(app.room_menu.room_at_screen(camera.unproject_position(bedroom.global_position)) == "41", "A click on the cottage's bedroom picks it")
	check(app.room_menu.room_at_screen(camera.unproject_position(tower.global_position)) == "50", "A click on the tower picks its entrance")
	app.rig.follow_enabled = true
	check(app.walker.step_way("3", "30") == "north" and app.walker.step_way("30", "3") == "south", "Into the house and out again is a step north and one south")
	check(app.walker.meeting_side("3", "30") == "north" and app.walker.meeting_side("30", "3") == "south", "walked through its door")
	var street_view: MapRoomView = window.views.get("3")
	app.navigator.request_room("30")
	check(window.active_frame == MapLayout.WORLD and not window.cache.has(MapLayout.WORLD, 0), "Stepping into the house keeps the world drawn")
	check(street_view != null and window.views.get("3") == street_view and street_view.visible, "and the street as it was")
	await settle_scene()
	await walked()
	check(window.views.has("30") and window.views.has("31"), "The house's rooms are the window's own")
	check(app.actor.position.is_equal_approx(app.walker.player_spot("30", "south")) and app.body_came_from == "south",
		"The body stands at the door back to the street: %s" % app.actor.position)
	var front: MapRoomView = window.views.get("30")
	check(front != null and window.to_global(window.center("30")).distance_to(front.global_position) < 0.01,
		"in the front room where the layout draws it")
	check(window.horizon.frame == MapLayout.WORLD, "The distant map stays the world's")
	app.navigator.request_room("3")
	check(window.active_frame == MapLayout.WORLD and window.views.get("3") == street_view and app.body_came_from == "north",
		"Back out, the body comes out at the street's north side")
	app.navigator.request_room("5", true)
	await settle_scene()
	app.navigator.request_room("40")
	await settle_scene()
	app.walker.settle_size(app.actor)
	app.walker.fit_to_room(1.0)
	check(window.active_frame == MapLayout.WORLD and is_equal_approx(window.drawn_scale("40"), 0.5), "The cottage's kitchen is drawn at half size, in the world")
	check(is_equal_approx(app.actor.scale.x, 0.5) and is_equal_approx(app.occupants.room_scale, 0.5),
		"and the body and the crowd stand at half size: %s, %s" % [app.actor.scale.x, app.occupants.room_scale])
	app.travel_zoom.reset()
	app.camera_controller.pace_zoom(0.016)
	check(is_equal_approx(app.rig.camera.size, app.zoom_base * 0.5), "and the camera is twice as close: %s of %s" % [app.rig.camera.size, app.zoom_base])
	app.navigator.request_room("5")
	await settle_scene()
	app.walker.settle_size(app.actor)
	app.walker.fit_to_room(1.0)
	check(is_equal_approx(app.actor.scale.x, 1.0) and is_equal_approx(app.occupants.room_scale, 1.0), "Back in the street they are their own size again")
	app.navigator.request_room("8", true)
	await settle_scene()
	var hamlet_root: LocalSpaceRoot = window.local_spaces.space_roots.get(&"hamlet:test")
	var hut_root: LocalSpaceRoot = window.local_spaces.space_roots.get(&"hut:test")
	check(hamlet_root != null and hut_root != null and hut_root.display == "miniature",
		"The hamlet stands in the world, and the hut in it: %s" % [window.local_spaces.space_roots.keys()])
	for step: String in ["80", "81", "82"]:
		app.navigator.request_room(step)
		await settle_scene()
		await walked()
	hut_root = window.local_spaces.space_roots.get(&"hut:test")
	if hut_root == null:
		check(false, "The hut is drawn with the body in it")
		return
	var ground_floor: int = int(hut_root.record.get("front_level", 0))
	var hut_room: MapRoomView = window.view_of("82")
	check(window.active_frame == MapLayout.WORLD and hut_room != null and hut_room.get_parent() == window,
		"In the hut the world is still drawn, and the hut in the hamlet, a room of the window")
	check(hut_room != null and window.to_global(window.center("82")).distance_to(hut_room.global_position) < 0.01
		and app.actor.position.distance_to(window.center("82")) < Grid.SIZE * 0.5, "and the body stands in the hut as it is drawn")
	var hut_lamps: int = hut_room.find_children("RoomLamp", "OmniLight3D", true, false).size() if hut_room != null else 0
	check(hut_lamps == 1 and hut_root.levels == Vector2i.ONE * ground_floor,
		"The room the body is in is lit, the one lamp of the hut: %d, storeys %s" % [hut_lamps, hut_root.levels])
	app.navigator.request_room("83")
	await settle_scene()
	check(hut_root.levels == Vector2i(ground_floor, ground_floor + 1) and window.view_of("83") != null and window.view_of("82") != null,
		"Up in the loft the hut draws its ground floor and the loft: %s" % hut_root.levels)
	check(is_equal_approx(window.center("83").y - window.center("82").y, Grid.LEVEL_HEIGHT * window.drawn_scale("82")),
		"one storey over it at the hut's size: %s" % (window.center("83").y - window.center("82").y))
	app.navigator.request_room("82")
	await settle_scene()
	var over_hut: int = 0
	if hamlet_root != null and hamlet_root.ground != null:
		for piece: Node3D in hamlet_root.ground.get_children():
			if piece.visible and LocalSpaceRoot.covers(hut_root.record, hamlet_root.ground.transform * piece.position):
				over_hut += 1
	check(over_hut > 0, "The hamlet's ground lies over the hut: %d pieces" % over_hut)
	app.navigator.request_room("84")
	await settle_scene()
	check(hut_root.levels == Vector2i.ONE * (ground_floor - 1) and window.view_of("84") != null and window.view_of("82") == null,
		"Down in the cellar the hut draws the cellar alone: %s" % hut_root.levels)
	check(hut_root.ground == null or not hut_root.ground.visible, "with the ground of its footprint taken off over it")
	var covered: int = 0
	if hamlet_root != null and hamlet_root.ground != null:
		for piece: Node3D in hamlet_root.ground.get_children():
			if piece.visible and LocalSpaceRoot.covers(hut_root.record, hamlet_root.ground.transform * piece.position):
				covered += 1
	check(covered == 0, "and the hamlet's ground opened over the hut: %d pieces left over it" % covered)
	var lane: MapRoomView = window.view_of("81")
	check(not bool(hut_root.record["inside"]) or (lane != null and not lane.visible),
		"The lane the hut stands in is taken off over the cellar: inside %s" % hut_root.record["inside"])
	app.navigator.request_room("82")
	await settle_scene()
	check(hut_root.levels == Vector2i.ONE * ground_floor and (hut_root.ground == null or hut_root.ground.visible)
		and (lane == null or lane.visible), "Back up, the hut and the lane are drawn as they were")
	app.navigator.request_room("81")
	await settle_scene()
	var left_hut: MapRoomView = window.view_of("82")
	check((left_hut == null or left_hut.find_children("RoomLamp", "OmniLight3D", true, false).is_empty()) and hut_root.body_room.is_empty(),
		"and out of it, its lamp is out")
	app.navigator.request_room("7", true)
	await settle_scene()
	check(app.walker.step_way("7", "50") == "enter" and app.walker.step_way("50", "7") == "leave", "step_way gives enter and leave")
	check(app.walker.meeting_side("7", "50").is_empty(), "A crossing is not walked across the boundary")
	street_view = window.views.get("7")
	app.navigator.request_room("50")
	check(window.active_frame == &"tower:test" and window.views.has("50"), "Stepping into the tower draws the tower")
	check(window.cache.has(MapLayout.WORLD, 0) and window.resting_pool.kept_view("7") == street_view, "and keeps the world, hidden")
	check(street_view != null and not street_view.visible, "The street is hidden, not freed")
	await settle_scene()
	check(app.actor.position.is_equal_approx(app.walker.player_spot("50", "south")) and app.body_came_from == "south",
		"The body arrives at the door back to the street: %s" % app.actor.position)
	check(window.horizon.frame == &"tower:test", "The distant map is the tower's own")
	check(app.rig.pan_bounds.size.x < 400.0 and app.rig.pan_bounds.size.y < 400.0,
		"and so are the bounds the camera pans in: %s" % app.rig.pan_bounds)
	app.navigator.request_room("7")
	check(window.active_frame == MapLayout.WORLD and window.views.get("7") == street_view and street_view.visible,
		"Stepping out shows the street again, the same rooms")
	check(not window.cache.has(MapLayout.WORLD, 0) and window.local_spaces.space_roots.has(&"tower:test"), "and the tower is its model again")
	check(app.body_came_from == "north", "The body comes back out at the street's north side")
	app.navigator.request_room("50")
	await settle_scene()
	check(window.active_frame == &"tower:test", "Into the tower")
	check(window.views.has("50") and not window.views.has("51"), "The storeys above the body's are not drawn")
	check(window.local_spaces.space_roots.has(&"closet:test"), "The space nested in the tower stands in it")
	var ceiling: Dictionary = RoomCeiling.outline_of(app.catalogue, app.overlay, "50")
	check(float(ceiling["cap"]) < INF, "The base's ceiling knows the storey stacked over it")
	var top_ceiling: Dictionary = RoomCeiling.outline_of(app.catalogue, app.overlay, "55")
	check(float(top_ceiling["cap"]) == INF, "and the top's knows there is none")
	var well: AABB = app.walker.stairwell_box("50", "up")
	var base_floor: float = window.center("50").y
	app.camera_controller.set_first_person(true)
	app.fps.pitch = 1.2
	app.fps.orient()
	check(app.camera_controller.fps_direction("north") == "up", "Looking up in first person, ahead is the way up")
	app.navigator.request_direction("up")
	await settle_scene()
	check(app.body_view.current == "51", "and the way up leads to the storey over it")
	var above: Vector3 = window.center("51")
	check(is_equal_approx(above.y - base_floor, Grid.LEVEL_HEIGHT) and is_equal_approx(well.end.y, above.y),
		"one level height up, where the stairwell reaches: %s, %s" % [above.y - base_floor, well.end.y])
	check(window.views.has("51") and not window.views.has("50"), "and only its storey is drawn")
	app.camera_controller.set_first_person(false)
	app.navigator.request_room("90", true)
	await settle_scene()
	check(window.active_frame == &"special:test" and window.views.has("91"), "A relocation into a hidden space draws it")
	app.navigator.request_room("1", true)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD and window.views.has("2"), "and a relocation out of it the world")
	root.remove_child(app)
	app.queue_free()
	await process_frame
	app = null

func geo(tool: RefCounted, script: String) -> Dictionary:
	tool.reload_overlay()
	return tool.apply_script(script)

func check_tool(map: MapCatalogue, overlay_path: String) -> void:
	var journal: String = "user://local-spaces-journal-%d" % OS.get_process_id()
	var tool := GeoTool.new()
	tool.journal.dir = journal
	var layers: Array[String] = [overlay_path]
	tool.layers = layers
	var held := MapOverlay.new()
	check(OverlayMerge.load_files(held, layers, map), held.error)
	check(OverlayIO.save_file(held, overlay_path) == OK, "The made-up overlay is saved as the game saves it")
	var before: String = FileAccess.get_file_as_string(overlay_path)
	tool.use_world(map, held, overlay_path)
	var said: Dictionary = geo(tool, "space cottage:test\nsdraw instance")
	check(bool(said.get("ok", false)), "Drawing the cottage as a portal is applied: %s" % [said])
	var after: String = FileAccess.get_file_as_string(overlay_path)
	check(differing_lines(before, after) == 1, "Setting a display writes one line: %d" % differing_lines(before, after))
	var reread := MapOverlay.new()
	check(OverlayMerge.load_files(reread, layers, map), reread.error)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check(map.layout.space(&"cottage:test")["display"] == "portal" and map.layout.space(&"cottage:test")["display_by"] == "hand",
		"and the cottage is a portal by hand")
	said = geo(tool, "space cottage:test\nsdraw auto")
	check(FileAccess.get_file_as_string(overlay_path) == before, "Taking it back leaves the file as it was: %s" % [said])
	said = geo(tool, "space house:test\nssize 2 1")
	after = FileAccess.get_file_as_string(overlay_path)
	check(bool(said.get("ok", false)) and differing_lines(before, after) == 1 and '"size": [2.0, 1.0]' in after, "Sizing a footprint writes one line: %s" % [said])
	OverlayMerge.load_files(reread, layers, map)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check((LayoutPlacement.fit_in_units(map.layout.space(&"house:test"))["size"] as Vector2).is_equal_approx(Vector2(32.0, 16.0))
		and map.layout.space(&"house:test")["footprint_by"] == "hand", "and the house stands as large as it was sized")
	tool.reload_overlay()
	said = tool.run(PackedStringArray(["undo"]), PackedStringArray())
	check(FileAccess.get_file_as_string(overlay_path) == before, "and geo undo takes the line out again: %s" % [said])
	said = geo(tool, "space closet:test\nsreject")
	OverlayMerge.load_files(reread, layers, map)
	LayoutSpaces.apply_spaces(map.layout, reread.spaces())
	check(bool(said.get("ok", false)) and map.layout.space(&"closet:test").is_empty() and map.layout.frame_of("56") == &"tower:test",
		"A rejected space is gone and its room back in the tower: %s" % [said])
	tool.reload_overlay()
	said = tool.run(PackedStringArray(["undo"]), PackedStringArray())
	check(FileAccess.get_file_as_string(overlay_path) == before, "and geo undo takes it back, the file as it was: %s" % [said])
	said = geo(tool, "space tower:test\nsmodel castle")
	check(not bool(said.get("ok", false)) and FileAccess.get_file_as_string(overlay_path) == before, "A value the overlay does not know is refused, and nothing written")
	said = geo(tool, "space nowhere:test\nsdraw instance")
	check(not bool(said.get("ok", false)) and FileAccess.get_file_as_string(overlay_path) == before, "A space no layer names is refused")
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(journal))
	LayoutSpaces.apply_spaces(map.layout, {})
