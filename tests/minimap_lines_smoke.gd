# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

# The minimap's lines and the mapper's marks (FEAT.495 slice 3), on a small made-up map. Rules any map keeps: a two-way
# step to the cell beside is no line; an exit whose room is elsewhere is a line from the side it leaves by to the side
# it comes in by, drawn alike from either end; a one-way such line has one arrowhead, at the far end; an adjacent
# one-way has no line, only its triangle in the room; a way to another level is a stub, and the pointer over its end
# names the room; a line waits for its far room under Discovery mode. The mapper's marks: MMapper's pos2 and angle read,
# a mark's point moved from MMapper's corner of a room to the minimap's middle of it, texts of the corner's classes
# written in the corner and every class opened up, none over another, none before a room near it is shown.
#
#   ./run.sh --headless --script tests/minimap_lines_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

## How many strokes in a flat list of pairs run between these two points, either way round.
func count(pairs: PackedVector2Array, from: Vector2, to: Vector2) -> int:
	var found: int = 0
	for i: int in range(0, pairs.size(), 2):
		if (pairs[i].distance_to(from) < 0.5 and pairs[i + 1].distance_to(to) < 0.5) \
				or (pairs[i].distance_to(to) < 0.5 and pairs[i + 1].distance_to(from) < 0.5):
			found += 1
	return found

func run() -> void:
	marker_reading()
	#   1 - 2 . . 3      2 and 3 joined both ways across the gap (a long jump)
	#   |
	#   4 . . . 5        4 east to 5, no way back (a one-way line)
	#   |
	#   6 > 7            6 east to 7 one way, beside it (the in-room triangle, no line)
	#   8 on z 1 east of 7: 7 east leads up to it (a stub)
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(4, 0, 0))
	add_room(map, "4", Vector3i(0, -1, 0))
	add_room(map, "5", Vector3i(4, -1, 0))
	add_room(map, "6", Vector3i(0, -2, 0))
	add_room(map, "7", Vector3i(1, -2, 0))
	add_room(map, "8", Vector3i(2, -2, 1))
	for pair: Array in [["1", "east", "2"], ["2", "west", "1"], ["2", "east", "3"], ["3", "west", "2"], ["1", "south", "4"],
			["4", "north", "1"], ["4", "south", "6"], ["6", "north", "4"], ["4", "east", "5"], ["6", "east", "7"], ["7", "east", "8"],
			["8", "west", "7"]]:
		link(map, pair[0], pair[1], pair[2])
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	bake_made_up(map)
	var minimap := Minimap.new()
	minimap.size = Vector2(170.0, 170.0)
	root.add_child(minimap)
	minimap.show_map(map, null)
	minimap.centre_on("2", "2")

	check(minimap.source.links("1").is_empty(), "a two-way step beside is no line: %s" % [minimap.source.links("1")])
	var jump: Array[Dictionary] = minimap.source.links("2")
	check(jump.size() == 1 and jump[0]["to"] == "3" and jump[0]["two_way"] and not jump[0]["one_way"], "2 east to 3 is a line both ways: %s" % [jump])
	var one: Array[Dictionary] = minimap.source.links("4")
	check(one.size() == 1 and one[0]["to"] == "5" and one[0]["one_way"], "4 east to 5 is a one-way line: %s" % [one])
	check(minimap.source.links("6").is_empty() and minimap.one_ways("6")[2], "6 east to 7, beside it, keeps its triangle and has no line")
	var up: Array[Dictionary] = minimap.source.links("7")
	check(up.size() == 1 and up[0]["level"], "7 east to 8 a level up is a stub: %s" % [up])

	var lines: Dictionary = minimap.strokes()
	var step: float = minimap.cell_size()
	var leave: Vector2 = minimap.square("2").get_center() + Vector2(step * 0.5, 0.0)
	var arrive: Vector2 = minimap.square("3").get_center() - Vector2(step * 0.5, 0.0)
	check(count(lines["links"], leave, leave + Vector2(step * 0.25, 0.0)) >= 1
		and count(lines["links"], arrive - Vector2(step * 0.25, 0.0), arrive) >= 1,
		"the line leaves 2 by its east side and comes into 3 by its west side")
	check(count(lines["links"], leave, leave + Vector2(step * 0.25, 0.0)) == count(lines["links"], arrive - Vector2(step * 0.25, 0.0), arrive),
		"drawn alike from either end")
	var into_five: Vector2 = minimap.square("5").get_center() - Vector2(step * 0.5, 0.0)
	var heads: Array = lines["link_arrows"]
	check(heads.size() == 1 and (heads[0] as PackedVector2Array)[0].distance_to(into_five) < 0.5,
		"one arrowhead, its tip on 5's west side: %s" % [heads])
	check(not lines["stubs"].is_empty() and lines["stub_dots"].size() == 1, "one stub, ending in a dot")
	var tip: Vector2 = lines["stub_dots"][0]
	check(minimap.get_tooltip(tip).begins_with("Room 8"), "the pointer over the stub's end names the room: %s" % minimap.get_tooltip(tip))

	# Discovery mode: 3 not entered, so the line from 2 waits for it; a stub only for its own room.
	DiscoveryPolicy.of(map).enabled = true
	for id: String in ["1", "2", "4", "5", "6", "7"]:
		DiscoveryPolicy.of(map).visit(id)
	minimap.invalidate()
	var worker_map := map.sibling()
	DiscoveryPolicy.of(map).copy_map_knowledge(map, worker_map)
	check(is_same(WayRecords.of(worker_map), WayRecords.of(map)), "the worker reuses the loaded way records")
	minimap.prepare_map()
	await await_until(func() -> bool: return not minimap.preparing(), 10.0, "preparing discovered rooms")
	var prepared: Dictionary = minimap.get("_cells")
	check(prepared.has("2") and not prepared.has("3"), "only entered rooms are prepared in Discovery mode")
	lines = minimap.strokes()
	check(count(lines["links"], leave, leave + Vector2(step * 0.25, 0.0)) == 0, "under Discovery mode the line to 3 waits for it")
	check(lines["link_arrows"].size() == 1 and lines["stub_dots"].size() == 1, "the line to 5, entered, and the stub stay")
	DiscoveryPolicy.of(map).visit("3")
	minimap.reveal(["3"])
	lines = minimap.strokes()
	check(count(lines["links"], leave, leave + Vector2(step * 0.25, 0.0)) >= 1, "once 3 is entered, the line is drawn")

	var token: Color = UiTheme.live(ExitLines.COLOUR_TOKEN)
	check(minimap.exit_line_ink().is_equal_approx(Color(token, 1.0)), "the minimap's exit lines take the token map_exit_line: %s vs %s" % [minimap.exit_line_ink(), token])
	var normal_view := ExitLines.new()
	normal_view.set_colour(token)
	check(normal_view.line_colour == token, "the normal view's exit lines take the same token")
	normal_view.free()
	marks_checks(map, minimap)
	near_checks()
	entrance_near_checks(map, minimap)
	minimap.queue_free()
	await settle(2)
	if not failed:
		print("PASS: minimap lines: long jumps, one-way arrowheads, stubs, Discovery; the mapper's marks read and written")
	end_test(1 if failed else 0)

## A step asks only for the marks and names near it (PERF.249): what touches the window is there, in the list's own order, on
## its own level, a long line by its middle too; what is far away is not looked at.
func near_checks() -> void:
	var map := MapCatalogue.new()
	for index: int in 400:
		var at := Vector3(float(index % 20) * 37.0 - 370.0, float(index / 20) * 29.0 - 290.0, float(index % 2))
		map.markers.append({"type": "TEXT", "class": "RIVER", "text": str(index), "at": at})
	map.markers.append({"type": "LINE", "class": "ROAD", "text": "long", "at": Vector3(-200.0, 3.0, 0.0), "to": Vector3(200.0, 3.0, 0.0)})
	var source := MinimapSource.new(map)
	for area: Rect2 in [Rect2(-12.0, -9.0, 24.0, 18.0), Rect2(-200.0, -100.0, 90.0, 160.0), Rect2(900.0, 900.0, 10.0, 10.0)]:
		for level: int in [0, 1, 7]:
			var near: Array[Dictionary] = source.marks_near(level, area)
			var all: Array[Dictionary] = source.marks(level)
			var due: Array = all.filter(func(mark: Dictionary) -> bool:
				return area.intersects(Rect2(mark["at"], Vector2.ZERO).expand(mark["to"]).grow(0.001)))
			var order: Array = near.map(func(mark: Dictionary) -> int: return all.find(mark))
			var sorted: Array = order.duplicate()
			sorted.sort()
			check(due.all(func(mark: Dictionary) -> bool: return mark in near) and order == sorted,
				"every mark that touches %s on level %d, in the list's order: %d due, %d near" % [area, level, due.size(), near.size()])
	var here: Array[Dictionary] = source.marks_near(0, Rect2(-12.0, -9.0, 24.0, 18.0))
	check(here.size() < 12 and here.any(func(mark: Dictionary) -> bool: return mark["text"] == "long"),
		"a window holds a few of the 401 marks, the long line across it among them: %d" % here.size())

## The ways in are looked up the same way: one in sight has its arrow, one on another level or for a room not discovered has none.
func entrance_near_checks(map: MapCatalogue, minimap: Minimap) -> void:
	DiscoveryPolicy.of(map).enabled = false
	minimap.invalidate()
	minimap.place(Rect2(Vector2.ZERO, Vector2(400.0, 300.0)), true, 20.0)
	minimap.centre_on("2", "2")
	var ways: Array[Dictionary] = []
	for room: String in ["2", "8", "1"]:
		ways.append({"room": room, "to": room, "space": &"", "dir": "north", "level": minimap.source.cell(room).z})
	minimap._entrances = ways
	minimap._entrances_near.clear()
	var rooms: Array = minimap.entrances_in_sight().map(func(way: Dictionary) -> String: return way["room"])
	check(rooms == ["2", "1"], "the ways in on this level have their arrows, in the list's order, the one a level up none: %s" % [rooms])
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).visited.clear()
	DiscoveryPolicy.of(map).visit("2")
	rooms = minimap.entrances_in_sight().map(func(way: Dictionary) -> String: return way["room"])
	check(not "1" in rooms, "under Discovery mode a way in waits for its room: %s" % [rooms])

func marker_reading() -> void:
	var path: String = test_path("minimap_marks")
	SeedMaps.write(path, SeedMaps.room("1", "", "One", Vector3i.ZERO, "FIELD"),
		"marker\n  type ARROW\n  class GENERIC\n  pos1 50 150 0\n  pos2 350 150 0\n\n"
		+ "marker\n  type TEXT\n  class RIVER\n  angle 90\n  pos1 120 -80 0\n  text Greyflood\n")
	var map := MapCatalogue.new()
	check(map.load_map(path, Callable(), false), map.error)
	SeedMaps.remove(path)
	check(map.markers.size() == 2, "both marks read: %s" % [map.markers])
	if map.markers.size() != 2:
		return
	var arrow: Dictionary = map.markers[0]
	check(arrow["to"] == Vector3(3.5, 1.5, 0.0) and arrow["at"] == Vector3(0.5, 1.5, 0.0), "an arrow's pos2 is read: %s" % [arrow])
	var river: Dictionary = map.markers[1]
	check(is_equal_approx(float(river["angle"]), 90.0) and not river.has("to"), "a text's angle is read, and it has no far end: %s" % [river])
	var source := MinimapSource.new(map)
	var marks: Array[Dictionary] = source.marks(0)
	check(marks.size() == 2 and (marks[0]["at"] as Vector2).is_equal_approx(Vector2(0.0, 1.0))
		and (marks[0]["to"] as Vector2).is_equal_approx(Vector2(3.0, 1.0)) and (marks[1]["to"] as Vector2) == (marks[1]["at"] as Vector2),
		"on the minimap a mark's point is moved from a room's corner to its middle: %s" % [marks])

## The mapper's texts: the corner writes its classes only, opened up every class; none over another; under Discovery
## mode none before a room near it is shown.
func marks_checks(map: MapCatalogue, minimap: Minimap) -> void:
	DiscoveryPolicy.of(map).enabled = false
	map.markers.clear()
	map.markers.append({"type": "TEXT", "class": "RIVER", "text": "Greyflood", "angle": 0.0, "at": Vector3(2.5, 0.8, 0.0)})
	map.markers.append({"type": "TEXT", "class": "MOB", "text": "Troll", "angle": 0.0, "at": Vector3(1.5, -1.2, 0.0)})
	map.markers.append({"type": "TEXT", "class": "RIVER", "text": "Greyflood again", "angle": 0.0, "at": Vector3(2.5, 0.8, 0.0)})
	map.markers.append({"type": "ARROW", "class": "GENERIC", "text": "", "angle": 0.0, "at": Vector3(0.5, -0.5, 0.0), "to": Vector3(2.5, -0.5, 0.0)})
	minimap.show_map(map, null)
	minimap.centre_on("2", "2")
	var kinds: Array = minimap.marks_in_sight().map(func(mark: Dictionary) -> String: return "%s %s" % [mark["type"], mark["text"]])
	check("TEXT Greyflood" in kinds and not "TEXT Troll" in kinds, "the corner writes the river and not the mob: %s" % [kinds])
	check(not "TEXT Greyflood again" in kinds, "a text over another is left out: %s" % [kinds])
	check("ARROW " in kinds, "the arrow is drawn: %s" % [kinds])
	minimap.place(Rect2(Vector2.ZERO, Vector2(400.0, 300.0)), true, 20.0)
	kinds = minimap.marks_in_sight().map(func(mark: Dictionary) -> String: return "%s %s" % [mark["type"], mark["text"]])
	check("TEXT Troll" in kinds and "TEXT Greyflood" in kinds, "opened up, the mob is written too: %s" % [kinds])
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).visited.clear()
	DiscoveryPolicy.of(map).visit("8")
	minimap.invalidate()
	check(minimap.marks_in_sight().is_empty(), "under Discovery mode nothing is written before a room near it is shown")
