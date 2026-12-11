# tier: fast
extends "res://tests/test_support.gd"


const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, flags: Dictionary = {},
		name: String = "", load_flags: Array = [], terrain: String = "FIELD") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var way_flags: Array = ["EXIT"]
		way_flags.append_array(flags.get(direction, []))
		built[direction] = {"flags": way_flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "loadflag": load_flags}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for x: int in range(7):
		var exits: Dictionary = {"south": "1%d" % x}
		if x > 0:
			exits["west"] = str(x - 1)
		if x < 6:
			exits["east"] = str(x + 1)
		if x == 2:
			exits["north"] = "5"
		if x == 6:
			exits["north"] = "2"
		add_room(map, str(x), Vector3i(x, 0, 0), exits, {"south": ["CLIMB"]})
		add_room(map, "1%d" % x, Vector3i(x, -1, 0), {"north": str(x)})
	add_room(map, "7", Vector3i(2, 1, 0), {"north": "8"}, {"north": ["CLIMB"]})
	add_room(map, "8", Vector3i(2, 2, 0), {"south": "7"})
	add_room(map, "20", Vector3i(0, 4, 0), {"east": "21"})
	add_room(map, "21", Vector3i(1, 4, 0), {})
	add_room(map, "30", Vector3i(0, 6, 0), {"east": "31"}, {"east": ["RANDOM"]})
	add_room(map, "31", Vector3i(1, 6, 0), {})
	add_room(map, "32", Vector3i(3, 6, 0), {"east": "33", "down": "34"}, {"east": ["SPECIAL"], "down": ["RANDOM"]})
	add_room(map, "33", Vector3i(4, 6, 0), {})
	add_room(map, "34", Vector3i(3, 6, -1), {})
	add_room(map, "40", Vector3i(0, 8, 0), {"east": "41", "north": "45", "south": "46"}, {"south": ["CLIMB"]}, "Lost in the Maze")
	add_room(map, "41", Vector3i(1, 8, 0), {})
	add_room(map, "45", Vector3i(0, 9, 0), {}, {}, "", ["DEATHTRAP"])
	add_room(map, "46", Vector3i(0, 7, 0), {"north": "40"})
	add_room(map, "42", Vector3i(3, 8, 0), {"east": "43"})
	add_room(map, "43", Vector3i(4, 8, 0), {}, {}, "A Shifting Path")
	add_room(map, "44", Vector3i(6, 8, 0), {"north": "44", "east": "47"})
	add_room(map, "47", Vector3i(7, 8, 0), {})
	add_room(map, "50", Vector3i(0, 12, 0), {"east": "51"})
	add_room(map, "51", Vector3i(1, 12, 0), {"west": "unmapped-end"})
	for place: Array in [["60", 20, "Deep in the Woods", "FIELD"], ["70", 30, "A Vast Hall", "CAVERN"]]:
		var p: String = place[0]
		var y: int = place[1]
		add_room(map, p + "0", Vector3i(0, y, 0), {"east": p + "2", "north": p + "3"}, {}, place[2], [], place[3])
		add_room(map, p + "1", Vector3i(1, y, 0), {"east": p + "3", "south": p + "4"}, {}, place[2], [], place[3])
		add_room(map, p + "2", Vector3i(2, y, 0), {"west": p + "0", "north": p + "6"}, {}, place[2], [], place[3])
		add_room(map, p + "3", Vector3i(3, y, 0), {}, {}, place[2], [], place[3])
		add_room(map, p + "4", Vector3i(1, y - 1, 0), {}, {}, "", [], place[3])
		add_room(map, p + "5", Vector3i(2, y - 1, 0), {"north": p + "2"}, {}, "", [], place[3])
		add_room(map, p + "6", Vector3i(2, y + 1, 0), {}, {}, "", ["DEATHTRAP"], place[3])
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	return map

func warnings_of(map: MapCatalogue, p: String) -> String:
	var said: PackedStringArray = []
	for way: Array in [["0", "north"], ["1", "east"], ["1", "south"], ["4", "north"], ["5", "north"], ["2", "south"], ["2", "north"]]:
		var warning: String = ExitSigns.warning(map, p + str(way[0]), way[1])
		said.append(warning if not warning.is_empty() else "-")
	return ", ".join(said)

func mazes_of(map: MapCatalogue, p: String) -> String:
	var found: PackedStringArray = []
	for room: String in ["0", "1", "2", "3", "4", "5", "6"]:
		if MapPresentation.maze_room(map, p + room):
			found.append(room)
	return ",".join(found)

func shown(window: MapWindow, ids: Array) -> String:
	var on: Array[String] = []
	var off: Array[String] = []
	var missing: Array[String] = []
	for id: String in ids:
		if not window.views.has(id):
			missing.append(id)
		elif RoomExits.exit_marks_visible(window.views[id]):
			on.append(id)
		else:
			off.append(id)
	return "shown %s hidden %s%s" % [",".join(on), ",".join(off), "" if missing.is_empty() else " not built " + ",".join(missing)]

func marker_of(window: MapWindow, id: String, direction: String) -> Node3D:
	if not window.views.has(id):
		return null
	for prefix: String in ["ExitWarning_", "ExitManner_"]:
		var found := (window.views[id] as Node).get_node_or_null(prefix + direction) as Node3D
		if found != null:
			return found
	return null

func one_way_mark_of(marker: Node3D) -> MeshInstance3D:
	if marker == null:
		return null
	return marker.find_child(OneWayMark.NAME + "*", true, false) as MeshInstance3D

func tip_of(mark: MeshInstance3D) -> String:
	var tip := Vector3.ZERO
	for vertex: Vector3 in mark.mesh.get_faces():
		if vertex.length() > tip.length():
			tip = vertex
	var world: Vector3 = mark.global_transform.basis * tip
	if absf(world.x) > absf(world.z):
		return "east" if world.x > 0.0 else "west"
	return "south" if world.z > 0.0 else "north"

func labels_under(node: Node) -> String:
	var said: PackedStringArray = []
	for label: Node in node.find_children("*", "Label3D", true, false):
		said.append((label as Label3D).text)
	return " | ".join(said)

func warning_of(window: MapWindow, id: String, direction: String) -> String:
	var marker: Node3D = marker_of(window, id, direction)
	return str(marker.get_meta("warning", "")) if marker != null else "-"

func colour_of(piece: Node) -> Color:
	var instance := piece as MeshInstance3D
	var paint := instance.material_override as StandardMaterial3D if instance != null else null
	return paint.albedo_color if paint != null else Color.BLACK

func apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var street: Array = ["0", "1", "2", "3", "4", "5", "6", "7"]

	check(ExitSigns.warning(map, "20", "east") == "ONE WAY" and ExitSigns.warning(map, "21", "west") == "NO RETURN",
		"A way with no way back is one way, and no return from the room beyond")
	check(MapPresentation.back_unmapped(map, "east", "51") and not MapPresentation.back_unmapped(map, "east", "21"),
		"A way back nobody mapped is told from no way back")
	check(ExitSigns.warning(map, "50", "east").is_empty() and ExitSigns.warning(map, "51", "west") == "NOT MAPPED",
		"A way whose way back is only unmapped is not one way, and the way back is NOT MAPPED: %s, %s" % [
			ExitSigns.warning(map, "50", "east"), ExitSigns.warning(map, "51", "west")])
	check(not ExitSigns.says_one_way(map, "50", "east", "51") and not ExitSigns.says_one_way(map, "50", "east", "51", false)
		and not "oneway" in ExitSigns.flag_words(map, "50", "east"),
		"nor is it said one way anywhere: no panel flag, no minimap stroke")
	check(ExitSigns.says_one_way(map, "20", "east", "21", false) and not "one_way" in RoomExits.sign_kinds(map, "20", "east"),
		"A way with no way back at all is unchanged, and has no warning sign (2026-10-29)")
	check(ExitSigns.warning(map, "30", "east").is_empty() and ExitSigns.warning(map, "31", "west").is_empty(),
		"A way that leads at random is neither: %s, %s" % [ExitSigns.warning(map, "30", "east"), ExitSigns.warning(map, "31", "west")])
	check(ExitSigns.warning(map, "32", "east").is_empty() and ExitSigns.warning(map, "33", "west").is_empty(),
		"nor one that leads by MUME's own rule: %s, %s" % [ExitSigns.warning(map, "32", "east"), ExitSigns.warning(map, "33", "west")])
	check(not MapPresentation.maze_room(map, "32") and ExitSigns.warning(map, "32", "down").is_empty(),
		"nor a way down at random, in a room that is no maze's")
	check(MapPresentation.maze_room(map, "30") and MapPresentation.maze_room(map, "40") and MapPresentation.maze_room(map, "43")
		and MapPresentation.maze_room(map, "44") and not MapPresentation.maze_room(map, "20") and not MapPresentation.maze_room(map, "42"),
		"A maze's room: a way at random, a name that says so, a way that loops back; and no other")
	check(ExitSigns.warning(map, "40", "east").is_empty() and ExitSigns.warning(map, "41", "west").is_empty(),
		"A maze's room has no one way, nor the room beyond a no return: %s, %s" % [ExitSigns.warning(map, "40", "east"), ExitSigns.warning(map, "41", "west")])
	check(ExitSigns.warning(map, "44", "east").is_empty(), "nor has a room whose way loops back to itself")
	check(ExitSigns.warning(map, "42", "east") == "ONE WAY" and ExitSigns.warning(map, "43", "west").is_empty(),
		"A way with no way back into a maze is one way, and the maze's room says nothing: %s, %s" % [ExitSigns.warning(map, "42", "east"), ExitSigns.warning(map, "43", "west")])
	check(ExitSigns.warning(map, "40", "north") == "DEATH", "Death is said in a maze too")
	check(not MapPresentation.maze_room(map, "no such room"), "A room the map does not hold is no maze's")

	check(mazes_of(map, "60") == "0,1,2", "The wilderness: its heart and the rooms of its name with a way out of order are a maze's, the others not: %s" % mazes_of(map, "60"))
	check(warnings_of(map, "60") == "-, -, -, -, ONE WAY, -, DEATH",
		"In it no way is one way, nor is there no return beside it; a way into it keeps its arrow, and death is said: %s" % warnings_of(map, "60"))
	check(mazes_of(map, "70").is_empty(), "A hall under rock drawn stretched is no maze: %s" % mazes_of(map, "70"))
	check(warnings_of(map, "70") == "ONE WAY, ONE WAY, ONE WAY, NO RETURN, ONE WAY, NO RETURN, DEATH", "and keeps its warnings: %s" % warnings_of(map, "70"))
	check(not "oneway" in ExitSigns.flag_words(map, "600", "north") and not "oneway" in ExitSigns.flag_words(map, "40", "east")
		and "oneway" in ExitSigns.flag_words(map, "700", "north") and "oneway" in ExitSigns.flag_words(map, "20", "east"),
		"The room panel says oneway of the hall's way and the plain one, not of the maze's")
	check(not "oneway" in ExitSigns.flag_words(map, "30", "east") and not "oneway" in ExitSigns.flag_words(map, "32", "east")
		and "random" in ExitSigns.flag_words(map, "30", "east"), "nor of a way at random or by MUME's own rule, which it calls that")
	check(ExitSigns.says_one_way(map, "701", "south", "704") and not ExitSigns.says_one_way(map, "601", "south", "604")
		and ExitSigns.shown_one_way(map, "601", "south", "604"), "A maze's way with no way back is one, and is not said to be")
	var minimap := Minimap.new()
	minimap.show_map(map, null)
	check(minimap.one_ways("700") == [false, true, false, false] and minimap.one_ways("701") == [false, false, true, true]
		and not minimap.one_ways("600").has(true) and not minimap.one_ways("601").has(true) and not minimap.one_ways("30").has(true)
		and minimap.one_ways("20") == [false, false, true, false] and minimap.one_ways("605") == [false, true, false, false],
		"The minimap strokes the hall's one-way exits and the way into the wilderness, none in a maze or at random: %s %s %s" % [
			minimap.one_ways("700"), minimap.one_ways("600"), minimap.one_ways("601")])
	minimap.free()

	var rule: MazeRule = MazeRule.of(map)
	check(rule.kept() > 0 and is_same(rule, map.maze), "The map holds its one rule, which keeps what it worked out: %d rooms" % rule.kept())
	var before: int = rule.kept()
	rule.adopt(null)
	check(rule.kept() == before, "The same overlay again forgets nothing")
	var rocky := MapOverlay.new()
	rocky.set_room_entry("600", {"sky": SkyRule.UNDERGROUND})
	var rocky_bake: MapOverlay = BakedFixture.baking(rocky)
	rule.adopt(rocky_bake)
	check(rule.kept() == 0, "Another overlay forgets it all: %d" % rule.kept())
	BakedFixture.rooms(map, rocky)
	check(mazes_of(map, "60").is_empty() and ExitSigns.warning(map, "600", "north") == "ONE WAY",
		"and the rule reads the new one: the heart under rock, the wilderness is no maze: %s" % mazes_of(map, "60"))
	rule.adopt(null)
	check(rule.kept() == 0 and mazes_of(map, "60") == "0,1,2", "Without it it is one again: %s" % mazes_of(map, "60"))
	check(rule.kept() > 0, "and that is kept again")
	map.layout.version += 1
	check(rule.is_maze("600") and rule.kept() == 1, "A layout laid out again forgets what read the sky on it: %d" % rule.kept())
	var old_layout: MapLayout = map.layout
	map.layout = MapLayout.new(map)
	map.layout.version = old_layout.version
	check(rule.is_maze("40") and rule.kept() == 1, "and so does another layout with the same count: %d" % rule.kept())
	map.layout = old_layout
	var near: Dictionary[String, bool] = MapPresentation.mark_rooms(map, "2")
	var names: Array = near.keys()
	names.sort()
	check(names == ["1", "12", "2", "3", "5", "6", "7"], "The rooms round room 2: itself, where its ways lead, beside it, with a way into it: %s" % [names])

	var drawn := MapOverlay.new()
	check_eq(BakedFixture.layout(map, drawn), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, drawn), "", "the made-up map's edges and ways are baked")
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, drawn, "2")
	check(window.views.is_empty() and not window.pending.is_empty() and window.pending[0] == "2",
		"The step builds no room itself: the body's room heads the ladder's queue: %s" % [window.pending.slice(0, 3)])
	window.settle_now()
	check(RoomExits.exit_marks_visible(window.views["2"]), "and once built its marks show")
	check(shown(window, street) == "shown 1,2,3,5,6,7 hidden 0,4",
		"Built after the body stood there, the rooms round it show their marks and the others do not: %s" % shown(window, street))
	var here: MapRoomView = window.views["2"]
	var there: MapRoomView = window.views["3"]
	check(not here.exit_labels.is_empty() and here.exit_labels[0].visible and not there.exit_labels[0].visible,
		"The labels show in the body's room only, as before")
	for id: String in ["0", "4"]:
		var marker: Node3D = marker_of(window, id, "south")
		check(marker != null and marker.has_node("Marks") and marker.get_node("Marks").get_child_count() > 0,
			"A room further off keeps its marks built, hidden: %s" % id)
	window.refresh("3")
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,7", "After a step east: %s" % shown(window, street))
	window.rebuild_rooms(["4", "0"])
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,7", "Rooms built again keep to it: %s" % shown(window, street))
	window.update_boundaries()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,7", "The whole pass keeps to it: %s" % shown(window, street))
	window.reload_visuals()
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,7", "The window built again keeps to it: %s" % shown(window, street))
	window.refresh("20")
	window.settle_now()
	var kept: Array = street.filter(func(id: String) -> bool: return window.views.has(id))
	check(shown(window, kept).begins_with("shown  hidden"), "After a relocation nothing shows round the room left: %s" % shown(window, kept))

	check(shown(window, ["20", "21"]) == "shown 20,21 hidden ", "Both ends of a one-way exit show: %s" % shown(window, ["20", "21"]))
	var out: Node3D = marker_of(window, "20", "east")
	var back: Node3D = marker_of(window, "21", "west")
	check(out != null and str(out.get_meta("warning")) == "ONE WAY" and back != null and str(back.get_meta("warning")) == "NO RETURN",
		"The one-way exit and its far side have their markers")
	if out != null and back != null:
		check(out.find_children(RoomExits.SIGN_PREFIX + "*", "Node3D", true, false).is_empty() and not out.has_node("Marks/Arrow"),
			"One way has no road sign")
		var leave: MeshInstance3D = one_way_mark_of(out)
		var blocked: MeshInstance3D = one_way_mark_of(back)
		check(leave != null and str(leave.get_meta("one_way_mark")) == OneWayMark.LEAVE and tip_of(leave) == "east",
			"The way out is a -|-> pointing out, east: %s" % (tip_of(leave) if leave != null else "none"))
		var span: Vector3 = blocked.mesh.get_aabb().size if blocked != null else Vector3.ZERO
		var cross: Color = OneWayMark.COLOURS[OneWayMark.BLOCKED]
		check(blocked != null and str(blocked.get_meta("one_way_mark")) == OneWayMark.BLOCKED
			and absf(span.x - span.z) < 0.01 and span.x < 1.2 and cross.r > cross.g * 2.0 and cross.r > cross.b * 2.0
			and back.get_node("Marks").get_child_count() == 1,
			"The way back is a small red cross, square and centred: %s" % span)
		var line: Vector3 = back.get_meta("point", Vector3.ZERO)
		check(blocked != null and Vector2(blocked.position.x - line.x, blocked.position.z - line.z).length() < 0.01,
			"on the way's line, where the bar was: %s, %s" % [blocked.position if blocked != null else Vector3.ZERO, line])
		check(not "ONE WAY" in labels_under(out) and not "RETURN" in labels_under(back) and labels_under(back).is_empty(),
			"No ONE WAY or NO RETURN label is left: \"%s\" \"%s\"" % [labels_under(out), labels_under(back)])
		check(leave != null and leave.mesh.get_aabb().size.length() < 2.0, "and the mark is small: %s" % (leave.mesh.get_aabb().size if leave != null else Vector3.ZERO))
	var others: Dictionary = RoomExits.MARK_COLORS.duplicate()
	others["the lines"] = UiTheme.live(ExitLines.COLOUR_TOKEN)
	for look: String in OneWayMark.COLOURS:
		var colour: Color = OneWayMark.COLOURS[look]
		var nearest: float = INF
		var nearest_name: String = ""
		for other: String in others:
			if apart(colour, others[other]) < nearest:
				nearest = apart(colour, others[other])
				nearest_name = other
		check(nearest >= 0.25, "The %s mark's colour is far from every other mark's: %.2f from %s" % [look, nearest, nearest_name])
	var worded: PackedStringArray = []
	for id: Variant in window.views:
		var said: String = labels_under(window.views[id])
		if "ONE WAY" in said or "RETURN" in said:
			worded.append("%s: %s" % [id, said])
	check(worded.is_empty(), "No floor label says one way or no return: %s" % ", ".join(worded))

	window.refresh("32")
	window.settle_now()
	check(warning_of(window, "30", "east") == "-" and warning_of(window, "31", "west") == "-",
		"A way at random has no marker, nor its far side: %s, %s" % [warning_of(window, "30", "east"), warning_of(window, "31", "west")])
	check(warning_of(window, "32", "east") == "-" and warning_of(window, "33", "west") == "-" and warning_of(window, "32", "down") == "-",
		"nor a way by MUME's own rule, nor a way down at random: %s, %s, %s" % [warning_of(window, "32", "east"), warning_of(window, "33", "west"), warning_of(window, "32", "down")])
	window.refresh("40")
	window.settle_now()
	check(warning_of(window, "40", "east") == "-" and warning_of(window, "41", "west") == "-",
		"A maze's room has no one-way marker, nor the room beyond a no return: %s, %s" % [warning_of(window, "40", "east"), warning_of(window, "41", "west")])
	check(warning_of(window, "42", "east") == "ONE WAY" and warning_of(window, "43", "west") == "-",
		"A way into a maze keeps its arrow; the maze's room says nothing: %s, %s" % [warning_of(window, "42", "east"), warning_of(window, "43", "west")])
	var death: Node3D = marker_of(window, "40", "north")
	check(death != null and str(death.get_meta("warning")) == "DEATH" and death.has_node(RoomExits.POST_NAME)
		and (death.get_node(RoomExits.POST_NAME) as Node3D).is_visible_in_tree(), "Death is marked in a maze, and shows")
	if death != null:
		check(not death.has_node("Marks") and one_way_mark_of(death) == null, "by its post, with no one-way mark")
	var climb: Node3D = marker_of(window, "40", "south")
	check(climb != null and str(climb.get_meta("manner")) == "climb" and climb.has_node("Marks"), "and a climb is drawn in a maze")
	window.refresh("601")
	window.settle_now()
	check(warning_of(window, "600", "north") == "-" and warning_of(window, "601", "east") == "-" and warning_of(window, "601", "south") == "-"
		and warning_of(window, "604", "north") == "-", "The wilderness has no one-way marker, nor the room beside it a no return: %s, %s, %s, %s" % [
			warning_of(window, "600", "north"), warning_of(window, "601", "east"), warning_of(window, "601", "south"), warning_of(window, "604", "north")])
	check(warning_of(window, "605", "north") == "ONE WAY" and warning_of(window, "602", "north") == "DEATH",
		"The way into it keeps its arrow, and death is marked in it: %s, %s" % [warning_of(window, "605", "north"), warning_of(window, "602", "north")])
	window.refresh("701")
	window.settle_now()
	check(warning_of(window, "700", "north") == "ONE WAY" and warning_of(window, "701", "east") == "ONE WAY" and warning_of(window, "701", "south") == "ONE WAY"
		and warning_of(window, "704", "north") == "NO RETURN", "The hall under rock keeps its markers: %s, %s, %s, %s" % [
			warning_of(window, "700", "north"), warning_of(window, "701", "east"), warning_of(window, "701", "south"), warning_of(window, "704", "north")])
	window.queue_free()
	await process_frame
	var climb_fall := PackedStringArray([RoomExits.SIGN_CLIMB, RoomExits.SIGN_FALL])
	check(RoomExits.unsigned_manner("climb, may fall", climb_fall) == PackedStringArray(["climb"])
		and RoomExits.unsigned_manner("hurts", PackedStringArray([RoomExits.SIGN_DAMAGE])).is_empty()
		and RoomExits.unsigned_manner("climb", climb_fall) == PackedStringArray(["climb"])
		and RoomExits.unsigned_manner("fall", PackedStringArray()) == PackedStringArray(["fall"])
		and RoomExits.unsigned_manner("", climb_fall).is_empty(), "a label drops the fall and the hurt its warning sign says")
	print("Exit marks smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
