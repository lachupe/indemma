# tier: fast
extends "res://tests/test_support.gd"

# The trodden paths' arms on the floors (docs/current/ground-and-ways.md, "Trodden paths"; package P2): MapPresentation.roads() adds, for a
# PathRecord (PathRules.find_all() over a made-up map), an arm in the trail style with the course's crossing as its
# offset (MapPresentation.path_offset()):
#   - the from room on its named side, the to room on the side the course enters it by, and an X's or a K's open room
#     (the pivot) on the two sides the course turns through;
#   - none while the layout does not draw paths (MapLayout.paths_drawn, on by default since the switch, turned off for this);
#   - a steep record's as any other's (package P8);
#   - with Discovery mode on: the from room's always (but through a secret door not found), the to room's and the
#     pivot's only once both rooms were entered and no secret door not found is on the way;
#   - a road already on the side wins, and leaves by the course's crossing where it is the course's own way out.
# A made-up map, no map file, the fast tier.
#
#   ./run.sh --headless --script tests/path_floors_smoke.gd

var failed: bool = false

## A room of the made-up map: its exits {direction: to}, the directions whose exit is a hidden door, the directions
## whose exit carries a road.
func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, hidden: Array = [], roads: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var flags: Array = ["EXIT"]
		if direction in hidden:
			flags.append("DOOR")
		if direction in roads:
			flags.append("ROAD")
		built[direction] = {"flags": flags, "outgoing": [str(exits[direction])], "door_name": "",
			"door_flags": ["HIDDEN"] if direction in hidden else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	# X over two free cells: east to the room north of it, and back west.
	add(map, "100", Vector3i(0, 0, 0), {"east": "101"})
	add(map, "101", Vector3i(0, 1, 0), {"west": "100"})
	# X through an open room beyond the free cell.
	add(map, "110", Vector3i(20, 0, 0), {"east": "111"})
	add(map, "111", Vector3i(20, 1, 0), {})
	add(map, "112", Vector3i(21, 1, 0), {})
	# K: north to the room on the diagonal ahead, round the corner of the open room north of it; the way back south.
	add(map, "120", Vector3i(40, 0, 0), {"north": "121"})
	add(map, "121", Vector3i(41, 1, 0), {"south": "120"})
	add(map, "122", Vector3i(40, 1, 0), {})
	# W over one free cell, through a hidden door.
	add(map, "130", Vector3i(60, 0, 0), {"north": "131"}, ["north"])
	add(map, "131", Vector3i(61, 1, 0), {})
	# W over three free cells, a road on the way out.
	add(map, "140", Vector3i(80, 0, 0), {"east": "141"}, [], ["east"])
	add(map, "141", Vector3i(84, 0, 0), {"west": "140"})
	# Too steep: the to room stands 20 units up on its land.
	add(map, "150", Vector3i(100, 0, 0), {"east": "151"})
	add(map, "151", Vector3i(102, 0, 0), {})
	return map

## The world offset an arm should have for a crossing of `record` on `side` of `room`.
func expected(layout: MapLayout, room: String, side: int, crossing: PathRecord.Crossing) -> float:
	return MapPresentation.path_offset(layout, room, side, crossing, float(WayShape.TRAIL["width"]))

func arm(map: MapCatalogue, overlay: MapOverlay, room: String, direction: String) -> Dictionary:
	return MapPresentation.roads(map, overlay, room).get(direction, {})

func is_arm(found: Dictionary, offset: float) -> bool:
	return not found.is_empty() and found.has("path") and str(found["style"]) == "trail" and is_equal_approx(float(found["offset"]), offset)

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, func(x: int, y: int) -> float: return 20.0 if x == 102 and y == 0 else 0.0)
	PathRules.find_all(layout, map, overlay, null)
	var x: PathRecord = layout.path_of("100", "east")
	var through: PathRecord = layout.path_of("110", "east")
	var k: PathRecord = layout.path_of("120", "north")
	var w: PathRecord = layout.path_of("130", "north")
	var long: PathRecord = layout.path_of("140", "east")
	var steep: PathRecord = layout.path_of("150", "east")
	check(x != null and x.kind == PathRecord.X and through != null and through.pivot == "112" and k != null
		and k.kind == PathRecord.K and k.pivot == "122" and w != null and long != null and steep != null and steep.steep,
		"the made-up map's records: %s / %s / %s / %s / %s / %s" % [x, through, k, w, long, steep])
	if failed:
		end_test(1)
		return

	# Off (on by default since the path rules' switch, 2026-10-03, turned off here): the floors draw no arm.
	check(layout.paths_drawn, "the layout draws the paths by default")
	layout.paths_drawn = false
	for room: String in ["100", "101", "110", "111", "112", "120", "121", "122", "130", "131", "150", "151"]:
		check(MapPresentation.roads(map, overlay, room).is_empty(), "no arm on %s with the flag off: %s" % [room, MapPresentation.roads(map, overlay, room)])
	check(MapPresentation.path_rooms(layout, "120").is_empty(), "no rooms to build again with the flag off")

	layout.paths_drawn = true
	# X: from's named side, to's side entered by.
	check(is_arm(arm(map, overlay, "100", "east"), expected(layout, "100", 2, x.crossings[0])),
		"X: the from room's arm east at the first crossing: %s" % arm(map, overlay, "100", "east"))
	check(is_arm(arm(map, overlay, "101", "east"), expected(layout, "101", 2, x.crossings[2])),
		"X: the to room's arm east, where it is entered: %s" % arm(map, overlay, "101", "east"))
	check(not MapPresentation.roads(map, overlay, "101").has("west"), "X: no arm on the to room's way back west")
	# The offset is the crossing's, in units along the side: east along a north or south side, south along a west or east one.
	check(is_equal_approx(expected(layout, "100", 2, x.crossings[0]), clampf(-x.crossings[0].offset * Grid.SIZE, -6.7, 6.7)),
		"the offset along an east side runs south: %.3f for %.3f" % [expected(layout, "100", 2, x.crossings[0]), x.crossings[0].offset])
	var north_side := PathRecord.Crossing.new(Vector2i(0, 0), 1, 0.25)
	check(is_equal_approx(expected(layout, "100", 1, north_side), 4.0), "a quarter of the side east of a north side's middle is 4 units east")
	var corner := PathRecord.Crossing.new(Vector2i(0, 0), 1, 0.5)
	check(is_equal_approx(expected(layout, "100", 1, corner), Grid.SIZE * 0.5 - 0.8 - MapPresentation.PATH_CORNER_CLEAR),
		"an arm keeps clear of the corner")
	# X through an open room: the pivot gets the two arms it turns through.
	var pivot_x: Dictionary = MapPresentation.roads(map, overlay, "112")
	check(pivot_x.size() == 2 and is_arm(pivot_x.get("south", {}), expected(layout, "112", 3, through.crossings[1]))
		and is_arm(pivot_x.get("west", {}), expected(layout, "112", 0, through.crossings[2])),
		"X's open room: arms south and west: %s" % pivot_x)
	check(is_arm(arm(map, overlay, "111", "east"), expected(layout, "111", 2, through.crossings[2])), "X's to room: its arm east")
	# K: a quarter turn at the pivot's corner, from the south side to the east.
	var pivot_k: Dictionary = MapPresentation.roads(map, overlay, "122")
	check(pivot_k.size() == 2 and is_arm(pivot_k.get("south", {}), expected(layout, "122", 3, k.crossings[0]))
		and is_arm(pivot_k.get("east", {}), expected(layout, "122", 2, k.crossings[1])),
		"K: the pivot's arms south and east: %s" % pivot_k)
	check(is_arm(arm(map, overlay, "120", "north"), expected(layout, "120", 1, k.crossings[0])), "K: the from room's arm north")
	check(is_arm(arm(map, overlay, "121", "west"), expected(layout, "121", 0, k.crossings[1])), "K: the to room's arm west")
	check(not MapPresentation.roads(map, overlay, "121").has("south"), "K: none on the to room's way back south")
	# The two ends of a crossing agree: the pivot's east arm and the to room's west arm meet at one point.
	check(is_equal_approx(float(pivot_k["east"]["offset"]), float(arm(map, overlay, "121", "west")["offset"])),
		"K: the pivot's and the to room's ends of the line between them meet")
	# W: from and to.
	check(is_arm(arm(map, overlay, "130", "north"), expected(layout, "130", 1, w.crossings[0])), "W: the from room's arm north")
	check(is_arm(arm(map, overlay, "131", Grid.SIDES[w.enter_side]), expected(layout, "131", w.enter_side, w.crossings[w.crossings.size() - 1])),
		"W: the to room's arm on its side entered: %s" % w)
	# A road already on the side wins, at the course's crossing.
	var road: Dictionary = arm(map, overlay, "140", "east")
	check(not road.has("path") and road.has("classification") and is_equal_approx(float(road.get("offset", 99.0)), expected(layout, "140", 2, long.crossings[0])),
		"the road on the way out wins and leaves by the crossing: %s" % road)
	check(is_arm(arm(map, overlay, "141", "west"), expected(layout, "141", 0, long.crossings[long.crossings.size() - 1])),
		"and the to room's end is an arm")
	# Steep: its arms as any other's (package P8 draws its climb besides).
	check(arm(map, overlay, "150", "east").has("path") and arm(map, overlay, "151", "west").has("path"),
		"a steep record gets its arms: %s %s" % [MapPresentation.roads(map, overlay, "150"), MapPresentation.roads(map, overlay, "151")])
	# The rooms built again for a course.
	var rooms: Array[String] = MapPresentation.path_rooms(layout, "121")
	rooms.sort()
	check(rooms == ["120", "121", "122"], "the rooms a K's course draws arms in: %s" % [rooms])

	# Discovery: the from room's arm always, the rest once both rooms were entered and the secret door found.
	var policy: DiscoveryPolicy = map.discovery
	policy.enabled = true
	policy.visited = {"120": true, "110": true, "130": true, "131": true}
	check(arm(map, overlay, "120", "north").has("path"), "Discovery: the from room's arm shows with only it entered")
	check(not MapPresentation.roads(map, overlay, "121").has("west") and MapPresentation.roads(map, overlay, "122").is_empty(),
		"Discovery: no arm on the to room or the pivot before both rooms were entered")
	check(MapPresentation.roads(map, overlay, "112").is_empty() and MapPresentation.roads(map, overlay, "111").is_empty(),
		"Discovery: nor on X's open room or its to room")
	policy.visited["121"] = true
	policy.visited["111"] = true
	check(MapPresentation.roads(map, overlay, "121").has("west") and MapPresentation.roads(map, overlay, "122").size() == 2,
		"Discovery: both rooms entered, the to room and the pivot draw theirs")
	check(MapPresentation.roads(map, overlay, "112").size() == 2 and MapPresentation.roads(map, overlay, "111").has("east"),
		"Discovery: and X's open room and to room")
	# A secret door not found on the way: no arm at all, though both rooms were entered.
	check(MapPresentation.roads(map, overlay, "130").is_empty() and MapPresentation.roads(map, overlay, "131").is_empty(),
		"Discovery: no arm through a secret door not found: %s %s" % [MapPresentation.roads(map, overlay, "130"), MapPresentation.roads(map, overlay, "131")])
	policy.learn("130", "north")
	check(arm(map, overlay, "130", "north").has("path") and not MapPresentation.roads(map, overlay, "131").is_empty(),
		"Discovery: the door found, both ends draw their arms")
	policy.enabled = false
	check(MapPresentation.roads(map, overlay, "122").size() == 2, "Discovery off: every arm shows")

	if not failed:
		print("PASS: path floors: arms on from, to and pivot at the crossings, the flag, Discovery, steep (%d checks)" % checks_run)
	end_test(1 if failed else 0)
