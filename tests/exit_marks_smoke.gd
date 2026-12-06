# tier: fast
extends "res://tests/test_support.gd"

# The marks on the floor at the exits out of the ordinary (RoomExits.build_exit_marker()), on a made-up map in a
# window of its own, headless; no map needed.
#
#   ./run.sh --headless --script tests/exit_marks_smoke.gd
#
# Where they show: in the room the body stands in and the rooms round it -- the rooms its ways lead to, the rooms
# beside it on the layout, the rooms with a way into it -- and nowhere else; a step hides those left behind and shows
# those come near; a room built after the body stands beside it shows its own, and so does a window built again.
# What they look like: a way with no way back is a road sign whose board points out through the exit (FEAT.11), the
# side it comes in by a bar. And where there is none: on a way that leads at random or by MUME's own rule,
# and in a maze's room, where death is still marked and a climb still drawn. A maze's room is the map's one rule's
# (MazeRule, MapCatalogue.maze): a wilderness of one name joined out of order under the open sky is one, a hall under
# rock drawn stretched is not and keeps its warnings; the room panel's "oneway" and the minimap's stroke follow the
# same rule (MapPresentation.says_one_way()); and what the rule worked out is forgotten with the overlay or the layout.

const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

var failed: bool = false

## A room at `cell` with a way each direction of `exits` names, flagged as `flags` says by direction.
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
	# A street of seven rooms, each with a climb south to a room of its own, so that each has a mark on its floor.
	for x: int in range(7):
		var exits: Dictionary = {"south": "s%d" % x}
		if x > 0:
			exits["west"] = str(x - 1)
		if x < 6:
			exits["east"] = str(x + 1)
		# Room 2's way north leads five cells off, to room 5, and room 6's leads into room 2: neither is beside it.
		if x == 2:
			exits["north"] = "5"
		if x == 6:
			exits["north"] = "2"
		add_room(map, str(x), Vector3i(x, 0, 0), exits, {"south": ["CLIMB"]})
		add_room(map, "s%d" % x, Vector3i(x, -1, 0), {"north": str(x)})
	# Beside room 2 on the north, with no way between them, and a mark of its own.
	add_room(map, "B", Vector3i(2, 1, 0), {"north": "BB"}, {"north": ["CLIMB"]})
	add_room(map, "BB", Vector3i(2, 2, 0), {"south": "B"})
	# A way east with no way back: its two ends.
	add_room(map, "20", Vector3i(0, 4, 0), {"east": "21"})
	add_room(map, "21", Vector3i(1, 4, 0), {})
	# A way that leads at random, another by MUME's own rule, and a way down at random: none is one way.
	add_room(map, "30", Vector3i(0, 6, 0), {"east": "31"}, {"east": ["RANDOM"]})
	add_room(map, "31", Vector3i(1, 6, 0), {})
	add_room(map, "32", Vector3i(3, 6, 0), {"east": "33", "down": "34"}, {"east": ["SPECIAL"], "down": ["RANDOM"]})
	add_room(map, "33", Vector3i(4, 6, 0), {})
	add_room(map, "34", Vector3i(3, 6, -1), {})
	# A maze's room by its name: a way east with no way back, a way north to death, a climb south.
	add_room(map, "40", Vector3i(0, 8, 0), {"east": "41", "north": "45", "south": "46"}, {"south": ["CLIMB"]}, "Lost in the Maze")
	add_room(map, "41", Vector3i(1, 8, 0), {})
	add_room(map, "45", Vector3i(0, 9, 0), {}, {}, "", ["DEATHTRAP"])
	add_room(map, "46", Vector3i(0, 7, 0), {"north": "40"})
	# A way with no way back into a maze's room, and a room whose way loops back to itself.
	add_room(map, "42", Vector3i(3, 8, 0), {"east": "43"})
	add_room(map, "43", Vector3i(4, 8, 0), {}, {}, "A Shifting Path")
	add_room(map, "44", Vector3i(6, 8, 0), {"north": "44", "east": "47"})
	add_room(map, "47", Vector3i(7, 8, 0), {})
	# FIX.321: a way east whose room beyond has a way back west that nobody mapped (no room at its end): the way back
	# is not known, not none.
	add_room(map, "50", Vector3i(0, 12, 0), {"east": "51"})
	add_room(map, "51", Vector3i(1, 12, 0), {"west": "unmapped-end"})
	# A wilderness of one name joined out of order, under the open sky, and the same rooms again as a hall under
	# rock drawn stretched. In each: four rooms in a row, the first's ways east and north leading to the third and the
	# fourth, the second's east to the fourth, the third's west to the first; the second's way south to a room of
	# another name with no way back; a room of another name with a way north into the third, with none back; and the
	# third's way north to death.
	for place: Array in [["W", 20, "Deep in the Woods", "FIELD"], ["H", 30, "A Vast Hall", "CAVERN"]]:
		var p: String = place[0]
		var y: int = place[1]
		add_room(map, p + "0", Vector3i(0, y, 0), {"east": p + "2", "north": p + "3"}, {}, place[2], [], place[3])
		add_room(map, p + "1", Vector3i(1, y, 0), {"east": p + "3", "south": p + "P"}, {}, place[2], [], place[3])
		add_room(map, p + "2", Vector3i(2, y, 0), {"west": p + "0", "north": p + "D"}, {}, place[2], [], place[3])
		add_room(map, p + "3", Vector3i(3, y, 0), {}, {}, place[2], [], place[3])
		add_room(map, p + "P", Vector3i(1, y - 1, 0), {}, {}, "", [], place[3])
		add_room(map, p + "Q", Vector3i(2, y - 1, 0), {"north": p + "2"}, {}, "", [], place[3])
		add_room(map, p + "D", Vector3i(2, y + 1, 0), {}, {}, "", ["DEATHTRAP"], place[3])
	return map

## What the warnings of the wilderness ("W") or the hall ("H") say, in one line: the first room's way north, the
## second's east and south, the room's north beyond that one, the way north into the third and that room's south, and
## the third's north.
func warnings_of(map: MapCatalogue, p: String) -> String:
	var said: PackedStringArray = []
	for way: Array in [["0", "north"], ["1", "east"], ["1", "south"], ["P", "north"], ["Q", "north"], ["2", "south"], ["2", "north"]]:
		var warning: String = MapPresentation.exit_warning(map, p + str(way[0]), way[1])
		said.append(warning if not warning.is_empty() else "-")
	return ", ".join(said)

## Which of the rooms of the wilderness or the hall the rule calls a maze's, in one line.
func mazes_of(map: MapCatalogue, p: String) -> String:
	var found: PackedStringArray = []
	for room: String in ["0", "1", "2", "3", "P", "Q", "D"]:
		if MapPresentation.maze_room(map, p + room):
			found.append(room)
	return ",".join(found)

## The rooms of `ids` built whose floor marks show, and those whose do not, as two sorted lists in one line.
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

## The marker of a room's exit, or null.
func marker_of(window: MapWindow, id: String, direction: String) -> Node3D:
	if not window.views.has(id):
		return null
	for prefix: String in ["ExitWarning_", "ExitManner_"]:
		var found := (window.views[id] as Node).get_node_or_null(prefix + direction) as Node3D
		if found != null:
			return found
	return null

## The one-way marks under a marker (OneWayMark), or null.
func one_way_mark_of(marker: Node3D) -> MeshInstance3D:
	if marker == null:
		return null
	return marker.find_child(OneWayMark.NAME + "*", true, false) as MeshInstance3D

## Where a flat mark's tip points, as a compass direction: the farthest of its vertices from its centre.
func tip_of(mark: MeshInstance3D) -> String:
	var tip := Vector3.ZERO
	for vertex: Vector3 in mark.mesh.get_faces():
		if vertex.length() > tip.length():
			tip = vertex
	var world: Vector3 = mark.global_transform.basis * tip
	if absf(world.x) > absf(world.z):
		return "east" if world.x > 0.0 else "west"
	return "south" if world.z > 0.0 else "north"

## Every Label3D's text under `node`, joined.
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
	var street: Array = ["0", "1", "2", "3", "4", "5", "6", "B"]

	# --- What a warning says, off the map alone.
	check(MapPresentation.exit_warning(map, "20", "east") == "ONE WAY" and MapPresentation.exit_warning(map, "21", "west") == "NO RETURN",
		"A way with no way back is one way, and no return from the room beyond")
	# FIX.321: the way back exists, unmapped: no ONE WAY, no one-way sign, no minimap stroke (says_one_way()); B keeps NOT MAPPED.
	check(MapPresentation.back_unmapped(map, "east", "51") and not MapPresentation.back_unmapped(map, "east", "21"),
		"A way back nobody mapped is told from no way back")
	check(MapPresentation.exit_warning(map, "50", "east").is_empty() and MapPresentation.exit_warning(map, "51", "west") == "NOT MAPPED",
		"A way whose way back is only unmapped is not one way, and the way back is NOT MAPPED: %s, %s" % [
			MapPresentation.exit_warning(map, "50", "east"), MapPresentation.exit_warning(map, "51", "west")])
	check(not MapPresentation.says_one_way(map, "50", "east", "51") and not MapPresentation.says_one_way(map, "50", "east", "51", false)
		and not "oneway" in MapPresentation.exit_flag_words(map, "50", "east"),
		"nor is it said one way anywhere: no panel flag, no minimap stroke")
	check(MapPresentation.says_one_way(map, "20", "east", "21", false) and not "one_way" in RoomExits.sign_kinds(map, "20", "east"),
		"A way with no way back at all is unchanged, and has no warning sign (2026-10-29)")
	check(MapPresentation.exit_warning(map, "30", "east").is_empty() and MapPresentation.exit_warning(map, "31", "west").is_empty(),
		"A way that leads at random is neither: %s, %s" % [MapPresentation.exit_warning(map, "30", "east"), MapPresentation.exit_warning(map, "31", "west")])
	check(MapPresentation.exit_warning(map, "32", "east").is_empty() and MapPresentation.exit_warning(map, "33", "west").is_empty(),
		"nor one that leads by MUME's own rule: %s, %s" % [MapPresentation.exit_warning(map, "32", "east"), MapPresentation.exit_warning(map, "33", "west")])
	check(not MapPresentation.maze_room(map, "32") and MapPresentation.exit_warning(map, "32", "down").is_empty(),
		"nor a way down at random, in a room that is no maze's")
	check(MapPresentation.maze_room(map, "30") and MapPresentation.maze_room(map, "40") and MapPresentation.maze_room(map, "43")
		and MapPresentation.maze_room(map, "44") and not MapPresentation.maze_room(map, "20") and not MapPresentation.maze_room(map, "42"),
		"A maze's room: a way at random, a name that says so, a way that loops back; and no other")
	check(MapPresentation.exit_warning(map, "40", "east").is_empty() and MapPresentation.exit_warning(map, "41", "west").is_empty(),
		"A maze's room has no one way, nor the room beyond a no return: %s, %s" % [MapPresentation.exit_warning(map, "40", "east"), MapPresentation.exit_warning(map, "41", "west")])
	check(MapPresentation.exit_warning(map, "44", "east").is_empty(), "nor has a room whose way loops back to itself")
	check(MapPresentation.exit_warning(map, "42", "east") == "ONE WAY" and MapPresentation.exit_warning(map, "43", "west").is_empty(),
		"A way with no way back into a maze is one way, and the maze's room says nothing: %s, %s" % [MapPresentation.exit_warning(map, "42", "east"), MapPresentation.exit_warning(map, "43", "west")])
	check(MapPresentation.exit_warning(map, "40", "north") == "DEATH", "Death is said in a maze too")
	check(not MapPresentation.maze_room(map, "no such room"), "A room the map does not hold is no maze's")

	# --- A wilderness of one name joined out of order, and a hall under rock drawn the same.
	check(mazes_of(map, "W") == "0,1,2", "The wilderness: its heart and the rooms of its name with a way out of order are a maze's, the others not: %s" % mazes_of(map, "W"))
	check(warnings_of(map, "W") == "-, -, -, -, ONE WAY, -, DEATH",
		"In it no way is one way, nor is there no return beside it; a way into it keeps its arrow, and death is said: %s" % warnings_of(map, "W"))
	check(mazes_of(map, "H").is_empty(), "A hall under rock drawn stretched is no maze: %s" % mazes_of(map, "H"))
	check(warnings_of(map, "H") == "ONE WAY, ONE WAY, ONE WAY, NO RETURN, ONE WAY, NO RETURN, DEATH", "and keeps its warnings: %s" % warnings_of(map, "H"))
	# The room panel's word and the minimap's stroke follow the same rule.
	check(not "oneway" in MapPresentation.exit_flag_words(map, "W0", "north") and not "oneway" in MapPresentation.exit_flag_words(map, "40", "east")
		and "oneway" in MapPresentation.exit_flag_words(map, "H0", "north") and "oneway" in MapPresentation.exit_flag_words(map, "20", "east"),
		"The room panel says oneway of the hall's way and the plain one, not of the maze's")
	check(not "oneway" in MapPresentation.exit_flag_words(map, "30", "east") and not "oneway" in MapPresentation.exit_flag_words(map, "32", "east")
		and "random" in MapPresentation.exit_flag_words(map, "30", "east"), "nor of a way at random or by MUME's own rule, which it calls that")
	check(MapPresentation.says_one_way(map, "H1", "south", "HP") and not MapPresentation.says_one_way(map, "W1", "south", "WP")
		and MapPresentation.shown_one_way(map, "W1", "south", "WP"), "A maze's way with no way back is one, and is not said to be")
	var minimap := Minimap.new()
	minimap.show_map(map, null)
	check(minimap.one_ways("H0") == [false, true, false, false] and minimap.one_ways("H1") == [false, false, true, true]
		and not minimap.one_ways("W0").has(true) and not minimap.one_ways("W1").has(true) and not minimap.one_ways("30").has(true)
		and minimap.one_ways("20") == [false, false, true, false] and minimap.one_ways("WQ") == [false, true, false, false],
		"The minimap strokes the hall's one-way exits and the way into the wilderness, none in a maze or at random: %s %s %s" % [
			minimap.one_ways("H0"), minimap.one_ways("W0"), minimap.one_ways("W1")])
	minimap.free()

	# --- What the rule worked out is kept, and forgotten with the overlay or the layout.
	var rule: MazeRule = map.maze
	check(rule.kept() > 0 and is_same(rule, map.maze), "The map holds its one rule, which keeps what it worked out: %d rooms" % rule.kept())
	var before: int = rule.kept()
	rule.adopt(null)
	check(rule.kept() == before, "The same overlay again forgets nothing")
	# An overlay that puts the wilderness's heart under rock: no maze there any more.
	var rocky := MapOverlay.new()
	rocky.set_room_entry("W0", {"sky": RoomSky.UNDERGROUND})
	rule.adopt(rocky)
	check(rule.kept() == 0, "Another overlay forgets it all: %d" % rule.kept())
	check(mazes_of(map, "W").is_empty() and MapPresentation.exit_warning(map, "W0", "north") == "ONE WAY",
		"and the rule reads the new one: the heart under rock, the wilderness is no maze: %s" % mazes_of(map, "W"))
	rule.adopt(null)
	check(rule.kept() == 0 and mazes_of(map, "W") == "0,1,2", "Without it it is one again: %s" % mazes_of(map, "W"))
	# The layout laid out again (its count of changes), and another layout made the map's.
	check(rule.kept() > 0, "and that is kept again")
	map.layout.version += 1
	check(rule.is_maze("W0") and rule.kept() == 1, "A layout laid out again forgets what read the sky on it: %d" % rule.kept())
	var old_layout: MapLayout = map.layout
	map.layout = MapLayout.new(map)
	map.layout.version = old_layout.version
	check(rule.is_maze("40") and rule.kept() == 1, "and so does another layout with the same count: %d" % rule.kept())
	map.layout = old_layout
	var near: Dictionary[String, bool] = MapPresentation.mark_rooms(map, "2")
	var names: Array = near.keys()
	names.sort()
	check(names == ["1", "2", "3", "5", "6", "B", "s2"], "The rooms round room 2: itself, where its ways lead, beside it, with a way into it: %s" % [names])

	# --- Where the marks show.
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, MapOverlay.new(), "2")
	check(window.views.has("2") and not window.views.has("3") and not window.views.has("0"), "Only the body's room is built in the step itself")
	check(RoomExits.exit_marks_visible(window.views["2"]), "and its marks show at once")
	window.settle_now()
	check(shown(window, street) == "shown 1,2,3,5,6,B hidden 0,4",
		"Built after the body stood there, the rooms round it show their marks and the others do not: %s" % shown(window, street))
	var here: MapRoomView = window.views["2"]
	var there: MapRoomView = window.views["3"]
	check(not here.exit_labels.is_empty() and here.exit_labels[0].visible and not there.exit_labels[0].visible,
		"The labels show in the body's room only, as before")
	for id: String in ["0", "4"]:
		var marker: Node3D = marker_of(window, id, "south")
		check(marker != null and marker.has_node("Marks") and marker.get_node("Marks").get_child_count() > 0,
			"A room further off keeps its marks built, hidden: %s" % id)
	# A step: those left behind are hidden, those come near shown.
	window.refresh("3")
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,B", "After a step east: %s" % shown(window, street))
	# A room built again beside the body, and one further off.
	window.rebuild_rooms(["4", "0"])
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,B", "Rooms built again keep to it: %s" % shown(window, street))
	# The pass over the whole window, and the window built again.
	window.update_boundaries()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,B", "The whole pass keeps to it: %s" % shown(window, street))
	window.reload_visuals()
	window.settle_now()
	check(shown(window, street) == "shown 2,3,4 hidden 0,1,5,6,B", "The window built again keeps to it: %s" % shown(window, street))
	# A relocation: everything round the old room off, the new room's on.
	window.refresh("20")
	window.settle_now()
	var kept: Array = street.filter(func(id: String) -> bool: return window.views.has(id))
	check(shown(window, kept).begins_with("shown  hidden"), "After a relocation nothing shows round the room left: %s" % shown(window, kept))

	# --- A way with no way back, and the side it comes in by.
	check(shown(window, ["20", "21"]) == "shown 20,21 hidden ", "Both ends of a one-way exit show: %s" % shown(window, ["20", "21"]))
	var out: Node3D = marker_of(window, "20", "east")
	var back: Node3D = marker_of(window, "21", "west")
	check(out != null and str(out.get_meta("warning")) == "ONE WAY" and back != null and str(back.get_meta("warning")) == "NO RETURN",
		"The one-way exit and its far side have their markers")
	if out != null and back != null:
		# One way has no road sign (the user, 2026-10-29: no post for a one-way; its mark says it).
		check(out.find_children(RoomExits.SIGN_PREFIX + "*", "Node3D", true, false).is_empty() and not out.has_node("Marks/Arrow"),
			"One way has no road sign")
		# The user's Q2 (FEAT.159): the floor labels and the bar are gone; one small mark each, -|-> out, a red x back.
		var leave: MeshInstance3D = one_way_mark_of(out)
		var blocked: MeshInstance3D = one_way_mark_of(back)
		check(leave != null and str(leave.get_meta("one_way_mark")) == OneWayMark.LEAVE and tip_of(leave) == "east",
			"The way out is a -|-> pointing out, east: %s" % (tip_of(leave) if leave != null else "none"))
		# The way back is a small red cross, pointing nowhere (the user's look, 2026-10-29: "Make it red cross x").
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
	# The one-way marks' colours are far from every other mark's, and from the ways' lines'.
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
	# No room built anywhere on the map says ONE WAY or NO RETURN in words (the user's Q2).
	var worded: PackedStringArray = []
	for id: Variant in window.views:
		var said: String = labels_under(window.views[id])
		if "ONE WAY" in said or "RETURN" in said:
			worded.append("%s: %s" % [id, said])
	check(worded.is_empty(), "No floor label says one way or no return: %s" % ", ".join(worded))

	# --- Where there is none.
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
		# A way to death has a post beside it, seen from afar, and no bar across it (tests/death_post_smoke.gd).
		check(not death.has_node("Marks") and one_way_mark_of(death) == null, "by its post, with no one-way mark")
	var climb: Node3D = marker_of(window, "40", "south")
	check(climb != null and str(climb.get_meta("manner")) == "climb" and climb.has_node("Marks"), "and a climb is drawn in a maze")
	# The wilderness of one name and the hall under rock, as the window builds them: the rule had the window's overlay.
	window.refresh("W1")
	window.settle_now()
	check(warning_of(window, "W0", "north") == "-" and warning_of(window, "W1", "east") == "-" and warning_of(window, "W1", "south") == "-"
		and warning_of(window, "WP", "north") == "-", "The wilderness has no one-way marker, nor the room beside it a no return: %s, %s, %s, %s" % [
			warning_of(window, "W0", "north"), warning_of(window, "W1", "east"), warning_of(window, "W1", "south"), warning_of(window, "WP", "north")])
	check(warning_of(window, "WQ", "north") == "ONE WAY" and warning_of(window, "W2", "north") == "DEATH",
		"The way into it keeps its arrow, and death is marked in it: %s, %s" % [warning_of(window, "WQ", "north"), warning_of(window, "W2", "north")])
	window.refresh("H1")
	window.settle_now()
	check(warning_of(window, "H0", "north") == "ONE WAY" and warning_of(window, "H1", "east") == "ONE WAY" and warning_of(window, "H1", "south") == "ONE WAY"
		and warning_of(window, "HP", "north") == "NO RETURN", "The hall under rock keeps its markers: %s, %s, %s, %s" % [
			warning_of(window, "H0", "north"), warning_of(window, "H1", "east"), warning_of(window, "H1", "south"), warning_of(window, "HP", "north")])
	window.queue_free()
	await process_frame
	# FEAT.11 (the user, 2026-10-29): a label does not say what a warning sign beside it says.
	var climb_fall := PackedStringArray([RoomExits.SIGN_CLIMB, RoomExits.SIGN_FALL])
	check(RoomExits.unsigned_manner("climb, may fall", climb_fall) == PackedStringArray(["climb"])
		and RoomExits.unsigned_manner("hurts", PackedStringArray([RoomExits.SIGN_DAMAGE])).is_empty()
		and RoomExits.unsigned_manner("climb", climb_fall) == PackedStringArray(["climb"])
		and RoomExits.unsigned_manner("fall", PackedStringArray()) == PackedStringArray(["fall"])
		and RoomExits.unsigned_manner("", climb_fall).is_empty(), "a label drops the fall and the hurt its warning sign says")
	print("Exit marks smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
