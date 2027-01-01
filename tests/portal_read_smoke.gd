# tier: fast
extends "res://tests/local_spaces_base.gd"

# The Portal read model (FEAT.83 step 1a, docs/tasks/archive/space-model/DESIGN.md 2.6): MapLayout.portals_of(), portal(),
# front_portal(), portals_from() and window_of(), built by SpaceEntries.list_portals() from today's records, on a made-up
# map: one Portal for each way into a space from a room outside it, the front first; the front is the anchor's way with
# today's fit (the footprint, absolute in the parent's cells); a side door has today's side-door placement; every other
# way in is drawn (step 8, SpaceEntries.drawn_look()): a way up by the room's stair, a way from a hall by its doorway, a
# way from a field into open land by a waymark; a miniature's front is its window; a legend's
# home's ways in are doors.
#
#   ./run.sh --headless --script tests/portal_read_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")
const HandProbe = preload("res://tools/place_by_hand_probe.gd")
func run() -> void:
	var map := MapCatalogue.new()
	# A lane of fields, west to east, at y 0; a hall at its east end.
	room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2", "north": "20"})
	room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "east": "3", "north": "10"})
	room(map, "3", Vector3i(2, 0, 0), "FIELD", {"west": "2", "east": "4", "north": "11"})
	room(map, "4", Vector3i(3, 0, 0), "FIELD", {"west": "3", "east": "5", "up": "11"})
	room(map, "5", Vector3i(4, 0, 0), "INDOORS", {"west": "4", "north": "11", "east": "6"})
	room(map, "6", Vector3i(5, 0, 0), "FIELD", {"west": "5", "south": "30"})
	room(map, "7", Vector3i(6, 0, 0), "FIELD", {"west": "6", "south": "30", "east": "8"})
	room(map, "8", Vector3i(7, 0, 0), "FIELD", {"west": "7", "east": "9", "north": "40"})
	room(map, "9", Vector3i(8, 0, 0), "FIELD", {"west": "8", "north": "41"})
	# A cave of two rooms drawn far away, entered from 2 north (its anchor), 3 north (a side door: tunnels from a field),
	# 4 up (a way up: the room's stair) and 5 north (from a hall: a plain way).
	room(map, "10", Vector3i(40, 40, 0), "TUNNEL", {"south": "2", "east": "11"})
	room(map, "11", Vector3i(41, 40, 0), "TUNNEL", {"west": "10", "south": "3", "down": "4"})
	# A nook of one room, a miniature, entered from 1 north.
	room(map, "20", Vector3i(60, 60, 0), "INDOORS", {"south": "1"})
	# A legend's home of one room, entered from 6 south (its anchor) and 7 south.
	room(map, "30", Vector3i(80, 80, 0), "INDOORS", {"north": "6"})
	# A plain of two fields drawn far away, entered from 8 north (its anchor) and 9 north (open land from a field).
	room(map, "40", Vector3i(100, 100, 0), "FIELD", {"south": "8", "east": "41"})
	room(map, "41", Vector3i(101, 100, 0), "FIELD", {"west": "40", "south": "9"})
	# A place of six rooms drawn far away, entered by ways from a lane at y 5: the front from 70 (a field), then from 71 (water,
	# the member a hall), 72 (water, the hand's plain entry), 73 (a field, the hand's plain entry), 74 (water, the hand's own
	# icon) and 75 (a field). FIX.434, 2026-11-10: a way in from open water always has the muted waymark.
	for index: int in 6:
		var lane_terrain: String = "WATER" if index in [1, 2, 4] else "FIELD"
		var lane_exits: Dictionary = {"north": str(80 + index)}
		if index > 0:
			lane_exits["west"] = str(69 + index)
		if index < 5:
			lane_exits["east"] = str(71 + index)
		room(map, str(70 + index), Vector3i(index, 5, 0), lane_terrain, lane_exits)
		var inner_exits: Dictionary = {"south": str(70 + index)}
		if index > 0:
			inner_exits["west"] = str(79 + index)
		if index < 5:
			inner_exits["east"] = str(81 + index)
		room(map, str(80 + index), Vector3i(100 + index, 200, 0), "INDOORS" if index == 1 else "FIELD", inner_exits)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"wet:test": {"rooms": ["80", "81", "82", "83", "84", "85"], "front": "70 north", "origin": "hand", "display": "instance",
			"portals": {"72 north": {"look": "none"}, "73 north": {"look": "none"}, "74 north": {"icon": "town"}}},
		"cave:test": {"rooms": ["10", "11"], "front": "2 north", "origin": "hand", "display": "instance"},
		"nook:test": {"rooms": ["20"], "front": "1 north", "origin": "hand", "display": "miniature",
			"portals": {"1 north": {"at": [0, 0.5], "size": [0.5, 0.5]}}},
		"legend:test": {"rooms": ["30"], "front": "6 south", "origin": "hand", "portals": {"6 south": {"look": "door"}}},
		"plain:test": {"rooms": ["40", "41"], "front": "8 north", "origin": "hand", "display": "instance"}}))
	var layout: MapLayout = map.layout
	var north: int = MapLayout.HORIZONTAL.find("north")

	var cave: Array = layout.portals_of(&"cave:test")
	check(cave.map(func(portal: Dictionary) -> String: return portal["key"]) == ["2 north", "3 north", "4 up", "5 north"],
		"The cave has a Portal for each of its four ways in, the front first, then by room and way: %s" % [cave.map(func(portal: Dictionary) -> String: return portal["key"])])
	var front: Dictionary = layout.front_portal(&"cave:test")
	var record: Dictionary = layout.space(&"cave:test")
	var fit: Dictionary = record["front_fit"]
	check(not front.is_empty() and bool(front["front"]) and front["room"] == "2" and front["dir"] == "north" and front["to"] == "10"
		and front["look"] == "model" and front["by"] == "front" and front["space"] == &"cave:test",
		"Its front is the anchor's way, 2 north into 10, drawn as its model: %s" % [front])
	check((front["at"] as Vector2).is_equal_approx(fit["at"]) and (front["size"] as Vector2).is_equal_approx(fit["size"])
		and is_equal_approx(float(front["facing"]), float(fit["facing"])) and (front["toward"] as Vector2).is_equal_approx(fit["toward"])
		and (fit["at"] as Vector2).is_equal_approx(Vector2(layout.cell_of("2").x, layout.cell_of("2").y) - (fit["toward"] as Vector2) / Grid.SIZE)
		and int(front["storey"]) == layout.storey_of("2"),
		"with the fit: its rectangle in the world's cells, measured from the anchor's cell, its facing: %s, fit %s" % [front, fit])
	var side_door: Dictionary = layout.portal(&"cave:test", "3 north")
	var placed: Dictionary = layout.side_door("3", north)
	# No icon from the layout: which piece stands there is the bake's (the edge's portal `piece`, DoorLook.piece_of(), FEAT.224).
	check(not placed.is_empty() and side_door["look"] == "model" and side_door["by"] == "rule" and str(side_door["icon"]).is_empty()
		and bool(side_door["inside"]) == bool(placed["inside"]) and (bool(placed["inside"]) or side_door["cell"] == placed["cell"]),
		"Its side door at 3 north has today's side-door placement: %s, placed %s" % [side_door, placed])
	var stair: Dictionary = layout.portal(&"cave:test", "4 up")
	check(stair["look"] == "stairwell" and stair["by"] == "way" and stair["to"] == "11", "The way up from 4 is the room's stair: %s" % [stair])
	var plain: Dictionary = layout.portal(&"cave:test", "5 north")
	check(plain["look"] == "door" and plain["by"] == "plain" and layout.side_door("5", north).is_empty(),
		"The way in from the hall is the hall's own doorway, no model: %s" % [plain])
	var open_way: Dictionary = layout.portal(&"plain:test", "9 north")
	check(open_way.get("look", "") == "model" and open_way.get("by", "") == "rule" and layout.side_models_of("9").has(north)
		and open_way.get("icon", "") == SpaceEntries.MARKER and SpaceEntries.MARKER == PortalIcon.WAYMARK and bool(open_way["inside"])
		and open_way["cell"] == null,
		"A way from a field into open land has a model, a waymark standing in the room: %s" % [open_way])
	# A way in from open water is the waymark, unsaid, or with the hand's plain entry; from a field the hand's plain entry
	# still means nothing drawn; the hand's own icon wins.
	for key: String in ["71 north", "72 north", "75 north"]:
		var marked: Dictionary = layout.portal(&"wet:test", key)
		check(marked.get("look", "") == "model" and marked.get("icon", "") == SpaceEntries.MARKER and bool(marked["inside"]) and marked["cell"] == null
			and (layout.side_models_of(key.get_slice(" ", 0)).get(north, {}) as Dictionary).get("marker", false) == true and layout.side_door(key.get_slice(" ", 0), north).is_empty(),
			"%s: a way in from water (or a field) has the waymark, taking no cell: %s" % [key, marked])
	check(layout.portal(&"wet:test", "73 north")["look"] == "none" and not layout.side_models_of("73").has(north),
		"A way in from a field with the hand's plain entry is still nothing drawn: %s" % [layout.portal(&"wet:test", "73 north")])
	var iconed: Dictionary = layout.portal(&"wet:test", "74 north")
	check(iconed.get("look", "") == "model" and iconed.get("icon", "") == "town" and not bool((layout.side_models_of("74").get(north, {}) as Dictionary).get("marker", false)),
		"The hand's explicit icon wins over the water rule: %s" % [iconed])
	var across: Vector3i = layout.cell_of("9") + Grid.OFFSETS[north]
	check(not (layout.doors.side_cells_of(MapLayout.WORLD) as Dictionary).has(across),
		"The waymark takes no cell across the side: %s" % [layout.doors.side_cells_of(MapLayout.WORLD)])
	check(layout.side_door("9", north).is_empty() and not layout.side_doors_of("9").has(north),
		"and leaves the room's side as it is, no door model's: %s" % [layout.side_models_of("9")])
	check(layout.portal(&"cave:test", "11 down").is_empty(), "A way out is no Portal")
	# The window holds a space by every Portal's room outside it, not its front way's alone (FEAT.105, A11).
	var held_by: Dictionary = SpaceRead.spaces_held_by(layout, MapLayout.WORLD)["by_room"]
	check(["2", "3", "4", "5"].all(func(room: String) -> bool: return &"cave:test" in (held_by.get(room, []) as Array)),
		"The window holds the cave from the room outside each of its Portals: %s" % [["2", "3", "4", "5"].map(func(room: String) -> Array: return held_by.get(room, []))])
	check(layout.window_of(&"cave:test").is_empty(), "An instance has no window")

	var nook: Dictionary = layout.window_of(&"nook:test")
	check(not nook.is_empty() and nook == layout.front_portal(&"nook:test") and nook["look"] == "window" and nook["key"] == "1 north",
		"The miniature's window is its front Portal: %s" % [nook])
	var nook_record: Dictionary = layout.space(&"nook:test")
	check(not nook.is_empty() and (nook["at"] as Vector2).is_equal_approx(nook_record["front_fit"]["at"])
		and (nook["size"] as Vector2).is_equal_approx(Vector2(8, 8) / Grid.SIZE),
		"standing where the hand's Portal puts it: %s, fit %s" % [nook, nook_record.get("front_fit")])

	var legend: Array = layout.portals_of(&"legend:test")
	check(legend.size() == 2 and legend.all(func(portal: Dictionary) -> bool: return portal["look"] == "door") and bool(legend[0]["front"])
		and legend[0]["key"] == "6 south" and legend[1]["key"] == "7 south",
		"A legend's home's ways in are doors, its anchor's the front: %s" % [legend])

	var from_three: Array = layout.portals_from("3")
	check(from_three.size() == 1 and from_three[0] == side_door, "A room's Portals are found from it: %s" % [from_three])
	check(layout.portals_from("1").size() == 1 and layout.portals_from("6").size() == 1 and layout.portals_from("10").is_empty(),
		"and a room inside has none: %s" % [layout.portals_from("10")])
	# One read path: every crossing into a space from outside it has its one Portal.
	for space: StringName in [&"cave:test", &"nook:test", &"legend:test", &"wet:test"]:
		var ways: Dictionary = {}
		for crossing: Array in SpaceRead.crossings_of(layout, space):
			if layout.space_of(str(crossing[2])) == space and layout.space_of(str(crossing[0])) != space:
				ways["%s %s" % [crossing[0], crossing[1]]] = true
		var keys: Array = layout.portals_of(space).map(func(portal: Dictionary) -> String: return portal["key"])
		keys.sort()
		var wanted: Array = ways.keys()
		wanted.sort()
		check(keys == wanted, "%s: one Portal for each way in: %s, ways %s" % [space, keys, wanted])
	check_hand_meets(map)
	print("Portal read smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)


func check_hand_meets(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	check(HandProbe.way_meets(map, layout, "2", "east", "3"), "The hand probe still accepts adjoining rooms")
	check(not HandProbe.way_meets(map, layout, "2", "east", "4"), "The hand probe still rejects a gap within a frame")
	check(layout.frame_of("2") != layout.frame_of("10"), "The cave's front crosses frames")
	BakedFixture.edge_rows(map, {"edges": []})
	check(not HandProbe.way_meets(map, layout, "2", "north", "10"), "A live Portal alone is insufficient without its baked edge")
	var front: Dictionary = {"face": "a", "space": "cave:test", "look": "model", "piece": "cut"}
	var edge: Dictionary = {"key": "2:north|10:south", "a": "2", "b": "10", "dir_a": "north", "dir_b": "south",
		"exit_a": true, "exit_b": true, "kind": EdgeWay.DRAWN, "passage": "into-space", "portal": front}
	var ways: BakedEdges = BakedFixture.edge_rows(map, {"edges": [edge]})
	check(ways.record("2", "north") == ways.record("10", "south"), "Both faces read the one edge")
	check(HandProbe.way_meets(map, layout, "2", "north", "10") and HandProbe.way_meets(map, layout, "10", "south", "2"),
		"The one drawn cave Portal joins the rooms in both directions")
	check(not HandProbe.way_meets(map, layout, "2", "north", "11"), "A Portal cannot join a different room in the same space")
	check(not HandProbe.way_meets(map, layout, "2", "east", "10"), "A Portal cannot join rooms across a different direction")
	var split: Dictionary = {"key": "10:south|", "a": "10", "dir_a": "south", "exit_a": true, "kind": EdgeWay.DRAWN}
	BakedFixture.edge_rows(map, {"edges": [edge, split]})
	check(not HandProbe.way_meets(map, layout, "2", "north", "10"), "Two independent edges cannot make a cross-frame pair")
	for change: Dictionary in [{"kind": EdgeWay.OPEN}, {"passage": "level"}, {"exit_b": false}, {"dir_b": "west"},
			{"kind": EdgeWay.VERTICAL, "passage": "vertical"},
			{"portal": front.merged({"face": "b"}, true)}, {"portal": front.merged({"space": "plain:test"}, true)},
			{"portal": front.merged({"look": "none", "piece": "none"}, true)}, {"portal": front.merged({"piece": "none"}, true)},
			{"portal": front.merged({"look": "door", "piece": "door"}, true)}]:
		BakedFixture.edge_rows(map, {"edges": [edge.merged(change, true)]})
		check(not HandProbe.way_meets(map, layout, "2", "north", "10"), "An inconsistent baked edge cannot meet: %s" % [change])
	_check_hand_stair(map)
	var one_way: Dictionary = {"key": "7:south|30:north", "a": "7", "b": "30", "dir_a": "south", "dir_b": "north",
		"exit_a": true, "exit_b": true, "kind": EdgeWay.DRAWN, "passage": "into-space",
		"portal": {"face": "a", "space": "legend:test", "look": "door", "piece": "door"}}
	BakedFixture.edge_rows(map, {"edges": [one_way]})
	check(not HandProbe.way_meets(map, layout, "7", "south", "30"), "The baked faces cannot invent a reciprocal map exit")


func _check_hand_stair(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var stair: Dictionary = {"face": "a", "space": "cave:test", "look": "stairwell", "piece": "stairwell"}
	var edge: Dictionary = {"key": "4:up|11:down", "a": "4", "b": "11", "dir_a": "up", "dir_b": "down",
		"exit_a": true, "exit_b": true, "kind": EdgeWay.VERTICAL, "passage": "vertical", "portal": stair}
	BakedFixture.edge_rows(map, {"edges": [edge]})
	check(HandProbe.way_meets(map, layout, "4", "up", "11") and HandProbe.way_meets(map, layout, "11", "down", "4"),
		"The cave stair meets in both directions across frames")
	for change: Dictionary in [{"kind": EdgeWay.DRAWN}, {"passage": "into-space"}, {"kind": EdgeWay.DRAWN, "passage": "into-space"},
			{"bent": true}, {"one_way": true}, {"exit_a": false}, {"exit_b": false}, {"dir_b": "south"}, {"portal": {}},
			{"portal": stair.merged({"piece": "door"}, true)}, {"portal": stair.merged({"face": "b"}, true)},
			{"portal": stair.merged({"look": "door"}, true)}, {"portal": stair.merged({"space": "plain:test"}, true)}]:
		BakedFixture.edge_rows(map, {"edges": [edge.merged(change, true)]})
		check(not HandProbe.way_meets(map, layout, "4", "up", "11") and not HandProbe.way_meets(map, layout, "11", "down", "4"),
			"An inconsistent stair cannot meet in either direction: %s" % [change])


func room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})
