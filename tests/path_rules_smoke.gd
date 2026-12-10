# tier: fast
extends "res://tests/test_support.gd"


const ExitLines = preload("res://src/runtime/world/exit_lines.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var failed: bool = false

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, terrain: String = "FIELD", name: String = "",
		deathtrap: bool = false, doors: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT", "DOOR"] if direction in doors else ["EXIT"], "outgoing": [str(exits[direction])],
			"door_name": "", "door_flags": [], "fields": {}}
	var fields: Dictionary = {"terrain": [terrain]}
	if deathtrap:
		fields["loadflag"] = ["DEATHTRAP"]
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": fields, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add(map, "100", Vector3i(0, 0, 0), {"east": "101"})
	add(map, "101", Vector3i(0, 1, 0), {"west": "100"})
	add(map, "110", Vector3i(20, 0, 0), {"east": "111"})
	add(map, "111", Vector3i(20, 1, 0), {})
	add(map, "112", Vector3i(21, 1, 0), {})
	add(map, "120", Vector3i(40, 0, 0), {"north": "121"})
	add(map, "121", Vector3i(41, 1, 0), {"south": "120"})
	add(map, "122", Vector3i(40, 1, 0), {})
	add(map, "130", Vector3i(60, 0, 0), {"north": "131"})
	add(map, "131", Vector3i(61, 1, 0), {})
	add(map, "400", Vector3i(400, 0, 0), {"east": "401"})
	add(map, "401", Vector3i(403, 1, 0), {"west": "400"})
	add(map, "420", Vector3i(420, 0, 0), {"east": "421"})
	add(map, "421", Vector3i(423, 1, 0), {})
	add(map, "422", Vector3i(421, 1, 0), {})
	add(map, "140", Vector3i(80, 0, 0), {"east": "141"})
	add(map, "141", Vector3i(84, 0, 0), {"west": "140"})
	add(map, "150", Vector3i(100, 0, 0), {"east": "151"}, "WATER")
	add(map, "151", Vector3i(102, 0, 0), {"west": "150"}, "WATER")
	add(map, "160", Vector3i(120, 0, 0), {"east": "161"}, "WATER")
	add(map, "161", Vector3i(122, 0, 0), {"west": "160"}, "WATER")
	add(map, "162", Vector3i(121, 0, 0), {}, "ROAD", "A Bridge")
	add(map, "200", Vector3i(140, 0, 0), {"east": "201"})
	add(map, "201", Vector3i(140, 1, 0), {})
	add(map, "202", Vector3i(141, 0, 0), {})
	add(map, "203", Vector3i(140, 5, 0), {"east": "204"})
	add(map, "204", Vector3i(144, 5, 0), {})
	add(map, "205", Vector3i(141, 5, 0), {})
	add(map, "210", Vector3i(160, 0, 0), {"north": "211"})
	add(map, "211", Vector3i(161, 1, 0), {})
	add(map, "212", Vector3i(160, 1, 0), {}, "CITY")
	add(map, "215", Vector3i(160, 5, 0), {"north": "216"})
	add(map, "216", Vector3i(161, 6, 0), {})
	add(map, "217", Vector3i(160, 6, 0), {}, "WATER")
	add(map, "220", Vector3i(180, 0, 0), {"east": "221"}, "TUNNEL")
	add(map, "221", Vector3i(183, 0, 0), {})
	add(map, "230", Vector3i(200, 0, 0), {"east": "231"})
	add(map, "231", Vector3i(203, 0, 0), {}, "FIELD", "", true)
	add(map, "240", Vector3i(220, 0, 0), {"east": "241"}, "FIELD", "A Twisty Maze")
	add(map, "241", Vector3i(223, 0, 0), {"west": "240"}, "FIELD", "A Twisty Maze")
	add(map, "250", Vector3i(240, 0, 0), {"east": "251"})
	add(map, "251", Vector3i(243, 0, 1), {})
	add(map, "260", Vector3i(260, 0, 0), {"east": "261"})
	add(map, "261", Vector3i(262, 0, 0), {})
	add(map, "270", Vector3i(280, 0, 0), {"east": "271"})
	add(map, "271", Vector3i(285, 0, 0), {})
	add(map, "280", Vector3i(300, 0, 0), {"east": "281"}, "WATER")
	add(map, "281", Vector3i(302, 0, 0), {}, "WATER")
	add(map, "282", Vector3i(301, 0, 0), {}, "ROAD", "A Ford")
	add(map, "290", Vector3i(320, 0, 0), {"east": "291"})
	add(map, "291", Vector3i(322, 0, 0), {})
	add(map, "300", Vector3i(360, 0, 0), {"north": "301"})
	add(map, "301", Vector3i(361, 1, 0), {})
	add(map, "302", Vector3i(360, 1, 0), {})
	add(map, "305", Vector3i(380, 0, 0), {"north": "306"}, "FIELD", "", false, ["north"])
	add(map, "306", Vector3i(381, 1, 0), {})
	add(map, "307", Vector3i(380, 1, 0), {})
	add(map, "295", Vector3i(340, 0, 0), {"north": "296"})
	add(map, "296", Vector3i(341, -1, 0), {})
	return map

func sea_surface() -> WorldSurfaceScript:
	var surface := WorldSurfaceScript.new()
	surface.loaded = true
	surface.west = -10
	surface.east = 400
	surface.south = -10
	surface.north = 20
	surface.width = surface.east - surface.west + 1
	surface.height = surface.north - surface.south + 1
	surface.classes = Image.create(surface.width, surface.height, false, Image.FORMAT_RGBA8)
	surface.classes.fill(Color(0, 0, 0, 0))
	surface.classes.set_pixel(261 - surface.west, surface.north - 0, Color(0, 0, 1, 0))
	surface.classes.set_pixel(101 - surface.west, surface.north - 0, Color(0, 0, 0.78, 0))
	return surface

func cells(list: Array[Vector2i]) -> String:
	return str(list)

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := RoomLook.adopt(MapOverlay.new())
	overlay.data["rooms"]["162"] = {"props": ["bridge"]}
	overlay.data["rooms"]["302"] = {"boundaries": {"south": "hedge"}}
	check(overlay.room_props(map, "162").has("bridge"), "The bridge room carries its bridge: %s" % [overlay.room_props(map, "162")])
	overlay.data["rooms"]["400"] = {"path_course": {"east": [[401, 0], [401, 1], [402, 1]]}}
	overlay.data["rooms"]["420"] = {"path_course": {"east": [[421, 0], [421, 1], [422, 1]]}}
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, func(x: int, y: int) -> float: return 20.0 if x == 322 and y == 0 else 0.0)
	var surface: WorldSurfaceScript = sea_surface()
	var found: Dictionary[String, PathRecord] = PathRules.find_all(layout, map, overlay, surface)
	check(layout.paths == found, "find_all() sets the layout's paths")
	var ctx: PathRules.Context = PathRules.context(layout, map, overlay, surface)

	var x: PathRecord = layout.path_of("100", "east")
	check(x != null and x.kind == PathRecord.X and x.cells == [Vector2i(1, 0), Vector2i(1, 1)] and x.pivot == PathRecord.NO_PIVOT
		and x.enter_side == 2 and x.from == "100" and x.to == "101" and x.dir == "east", "X: over the two free cells into b's east side: %s" % x)
	if x != null:
		check(x.crossings.size() == 3 and x.crossings[0].cell == Vector2i(0, 0) and x.crossings[0].side == 2
			and x.crossings[1].cell == Vector2i(1, 0) and x.crossings[1].side == 1 and x.crossings[2].cell == Vector2i(1, 1)
			and x.crossings[2].side == 0, "its crossings: out east, north, west into b: %s" % [x.crossings])
		var offsets_ok: bool = true
		for crossing: PathRecord.Crossing in x.crossings:
			offsets_ok = offsets_ok and crossing.offset >= -0.5 and crossing.offset <= 0.5
		check(offsets_ok, "each crossing's offset within -0.5..0.5: %s" % [x.crossings])
		check(is_equal_approx(x.crossings[0].offset, PathRules.crossing_offset(Vector2i(1, 0), 0, 0)),
			"the offset is the side's own, the same asked from the cell across it")
	check(layout.path_of("101", "west") == x, "The way back points at the same record")
	var through: PathRecord = layout.path_of("110", "east")
	check(through != null and through.kind == PathRecord.X and through.cells == [Vector2i(21, 0)] and through.pivot == "112"
		and through.enter_side == 2, "X through the open room beyond the free cell: %s" % through)
	var k: PathRecord = layout.path_of("120", "north")
	check(k != null and k.kind == PathRecord.K and k.cells.is_empty() and k.pivot == "122" and k.enter_side == 0
		and k.crossings.size() == 2 and k.crossings[0].side == 1 and k.crossings[1].side == 2,
		"K: a quarter turn at the open room's corner, into b's west side: %s" % k)
	check(layout.path_of("121", "south") == k, "and its way back points at it")
	var one: PathRecord = layout.path_of("130", "north")
	check(one != null and one.kind == PathRecord.W and one.cells == [Vector2i(60, 1)] and one.enter_side == 0 and not one.river,
		"The diagonal ahead with the cell ahead free is W over that cell: %s" % one)
	var named: PathRecord = layout.path_of("400", "east")
	check(named != null and named.kind == PathRecord.W and named.cells == [Vector2i(401, 0), Vector2i(401, 1), Vector2i(402, 1)]
		and named.from == "400" and named.to == "401", "A hand's `path_course` cells are the course: %s" % named)
	if named != null:
		check(named.crossings.size() == 4 and named.crossings[0].cell == Vector2i(400, 0) and named.crossings[0].side == 2
			and named.crossings[1].side == 1 and named.crossings[2].side == 2 and named.crossings[3].cell == Vector2i(402, 1)
			and named.crossings[3].side == 2 and named.enter_side == 0,
			"its crossings: out east, north, east, east into b's west side: %s enter %d" % [named.crossings, named.enter_side])
	check(layout.path_of("401", "west") == named, "and the way back points at the same record")
	check(not PathRules.said_cells(ctx, "400", "east", Vector2i(400, 0), Vector2i(403, 1), 0).is_empty()
		and PathRules.said_cells(ctx, "400", "north", Vector2i(400, 0), Vector2i(403, 1), 0).is_empty()
		and PathRules.said_cells(ctx, "140", "east", Vector2i(80, 0), Vector2i(84, 0), 0).is_empty(),
		"said_cells() gives the cells for the side they are said of, and none for another side or a room with no word")
	var blocked: PathRecord = layout.path_of("420", "east")
	check(PathRules.said_cells(ctx, "420", "east", Vector2i(420, 0), Vector2i(423, 1), 0).is_empty()
		and blocked != null and blocked.cells == [Vector2i(421, 0), Vector2i(422, 0), Vector2i(423, 0)],
		"Where a named cell is taken by a room the search's own course is used: %s" % blocked)
	var three: PathRecord = layout.path_of("140", "east")
	check(three != null and three.kind == PathRecord.W and three.cells == [Vector2i(81, 0), Vector2i(82, 0), Vector2i(83, 0)]
		and three.enter_side == 0 and three.crossings.size() == 4, "W over three free cells straight on: %s" % three)
	check(layout.path_of("141", "west") == three, "both ends")
	var river: PathRecord = layout.path_of("150", "east")
	check(river != null and river.kind == PathRecord.W and river.river and river.cells == [Vector2i(101, 0)],
		"Water on to water over a river's cell is river channel: %s" % river)
	var under: PathRecord = layout.path_of("160", "east")
	check(under != null and under.kind == PathRecord.UNDER and under.pivot == "162" and under.river and under.cells.is_empty()
		and under.enter_side == 0, "Water on to water under the bridge is UNDER: %s" % under)
	check(layout.path_of("161", "west") == under, "and its way back")

	var lines: Array[Array] = [
		["200", "east", "201", "X-S", "the cell ahead taken (X)"],
		["203", "east", "204", "W-S", "the cell ahead taken (W)"],
		["210", "north", "211", "K-S", "a building as the pivot"],
		["215", "north", "216", "K-S", "water as the pivot"],
		["220", "east", "221", "cover", "under rock"],
		["230", "east", "231", "death", "into a deathtrap"],
		["240", "east", "241", "maze", "a maze"],
		["250", "east", "251", "storey", "another storey"],
		["260", "east", "261", "W-S", "a sea cell ahead"],
		["270", "east", "271", "W", "four free cells"],
		["280", "east", "281", "W-S", "a dry room between two waters with no bridge drawn"],
		["295", "north", "296", "behind", "a diagonal behind the named side"],
		["300", "north", "301", "K-S", "a pivot with a hedge stated on its side"],
	]
	for line: Array in lines:
		check(layout.path_of(str(line[0]), str(line[1])) == null, "No path for %s: %s" % [line[4], layout.path_of(str(line[0]), str(line[1]))])
		var why: Variant = PathRules.classify(ctx, str(line[0]), str(line[1]), str(line[2]))
		check(why is String and str(why) == str(line[3]), "%s stays a line, %s: %s" % [line[4], line[3], why])
	check(is_equal_approx(layout.ground.room_floor("291"), 20.0), "The steep room stands on its land: %.2f" % layout.ground.room_floor("291"))
	var steep: PathRecord = layout.path_of("290", "east")
	check(steep != null and steep.steep and steep.kind == PathRecord.W and is_equal_approx(steep.rise, 20.0),
		"A rise too steep (20 over one free cell) is a steep record: %s" % steep)
	var level: bool = true
	for record: PathRecord in found.values():
		level = level and (record.steep == (record.from == "290"))
	check(level, "and no other record is steep")
	var door: PathRecord = layout.path_of("305", "north")
	check(door != null and door.kind == PathRecord.K and door.pivot == "307", "A K through the door of its own exit: %s" % door)
	check(found.size() == 17, "Seventeen ends have records, six pairs and five one-way: %d %s" % [found.size(), found.keys()])

	var off: Node = ExitLines.new()
	off._catalogue = map
	off._overlay = overlay
	MazeRule.of(map).adopt(overlay)
	var on: Node = ExitLines.new()
	on._catalogue = map
	on._overlay = overlay
	check(off.use_paths, "use_paths defaults to on")
	off.set_use_paths(false)
	on.set_use_paths(true)
	check(not off.use_paths and on.use_paths, "use_paths turned off and on")
	bake_made_up(map, overlay)
	for id: String in ["100", "101", "120", "140", "160", "270"]:
		check(off.jumps_of(id).size() == 1, "Without use_paths room %s's way is a line: %s" % [id, off.jumps_of(id)])
	for id: String in ["100", "101", "120", "121", "140", "141", "160", "161"]:
		check(on.jumps_of(id).is_empty(), "With use_paths room %s's way is a path, no line: %s" % [id, on.jumps_of(id)])
	check(on.jumps_of("270").size() == 1 and on.jumps_of("200").size() == 1, "and a way that stays a line is one still")
	check(off.jumps_of("290").size() == 1 and on.jumps_of("290").is_empty(), "A steep record draws its line without use_paths, none with it: %s" % [on.jumps_of("290")])
	off.free()
	on.free()
	print("Path rules smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
