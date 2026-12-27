# tier: fast
extends "res://tests/test_support.gd"

# The minimap draws its grid from its MinimapSource alone (fact minimap.cell, FEAT.494 slice 2): given a source whose
# grid is not the seed's -- here every room three rows further north, as a player's own map can lay a block out --
# every room stands where the source puts it, the walls and one-ways follow the source's neighbours, a click finds
# the room the source has in that cell, the group's marks stand on the source's cells, and the room menu and the
# click towards a room name the seed room the source pairs it with. These hold for any source, so they are rules.
#
#   ./run.sh --headless --script tests/minimap_source_smoke.gd

var failed: bool = false

## A source whose grid is the seed's moved `by` cells, as an imported map whose block sits elsewhere would give.
class MovedSource extends MinimapSource:
	var by: Vector3i
	var seed_rooms: RoomTable

	func _init(seed_map: MapCatalogue, moved: Vector3i) -> void:
		super(seed_map, null)
		by = moved
		seed_rooms = seed_map.room_table

	func copy_for_grid(map: MapCatalogue, _visual: MapOverlay) -> MinimapSource:
		return MovedSource.new(map, by)

	func cell(id: String) -> Vector3i:
		return super(id) + by

	func rooms_at(at: Vector3i) -> Array:
		return seed_rooms.rooms_at(at - by)

	func extents(room_shown: Callable = Callable()) -> Dictionary[int, Rect2i]:
		var moved: Dictionary[int, Rect2i] = {}
		var plain: Dictionary[int, Rect2i] = super(room_shown)
		for level: int in plain:
			moved[level] = Rect2i(plain[level].position + Vector2i(by.x, by.y), plain[level].size)
		return moved

func _initialize() -> void:
	run.call_deferred()

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["CITY"]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

class Refused extends RefCounted:
	func minimap_edges(_cells: PackedInt32Array, _sides: PackedByteArray, _arcs: PackedInt32Array) -> PackedByteArray:
		return PackedByteArray()

func compare_prepared(grid: MinimapSource, everything: bool) -> Dictionary[String, Dictionary]:
	var script := Minimap.Preparation.new()
	script.grid = grid.preparation_source()
	script.everything = everything
	script.build()
	var body: Object = BandBodies.native_if_wanted()
	if body != null:
		check(body.has_method(&"minimap_edges"), "the native path exercises a current library")
	for candidate: Object in [RefCounted.new(), Refused.new(), body]:
		var trial := Minimap.Preparation.new()
		trial.grid = grid.preparation_source()
		trial.everything = everything
		trial.native_body = candidate
		trial.build()
		check(trial.cells == script.cells and trial.lines_into == script.lines_into and trial.extent == script.extent,
			"native, unavailable and refused batches keep full room records and incoming order")
		check(trial.native_edges == (candidate != null and candidate == body and candidate.has_method(&"minimap_edges")), "only an accepted native batch is counted")
	if body == null or not body.has_method(&"minimap_edges"):
		return script.cells
	var merge := Callable(body, &"minimap_edges")
	var coords := PackedInt32Array([0, 0, 0, 1, 0, 0, 1, 0, 1])
	var sides := PackedByteArray([1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var result: PackedByteArray = merge.call(coords, sides, PackedInt32Array([2, 1, 2, 2]))
	check(result.size() == 12 and result[4] == 2 and result[8] == 1, "only a level neighbour gets the reverse door")
	sides[4] = 3
	result = merge.call(coords, sides, PackedInt32Array([2, 1]))
	check(result.size() == 12 and result[4] == 1, "a hidden reverse direction stays walled")
	for bad: PackedInt32Array in [PackedInt32Array([2]), PackedInt32Array([-1, 1]), PackedInt32Array([2, 3])]:
		result = merge.call(coords, sides, bad)
		check(result.is_empty(), "reject malformed or out-of-range ends")
	return script.cells

func check_live_ways() -> void:
	var map := MapCatalogue.new()
	add_room(map, "0", Vector3i.ZERO)
	add_room(map, "1", Vector3i(1, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(-4, 0, 0))
	add_room(map, "4", Vector3i(1, 1, 1))
	add_room(map, "5", Vector3i(2, 1, 1))
	add_room(map, "6", Vector3i(1, 1, 0))
	add_room(map, "7", Vector3i(0, 5, 0))
	add_room(map, "8", Vector3i(1, 5, 0))
	add_room(map, "9", Vector3i(0, 9, 0))
	add_room(map, "10", Vector3i(0, 10, 0))
	map.room_table.set_exit("9", "north", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "gate", "outgoing": ["10"]})
	link(map, "7", "east", "8")
	map.room_table.set_exit("8", "west", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["7"]})
	map.room_table.set_exit("5", "west", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "gate", "outgoing": ["4", "6"]})
	link(map, "0", "east", "1")
	link(map, "0", "west", "3")
	link(map, "0", "up", "4")
	map.room_table.set_exit("2", "west", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "panel", "outgoing": ["0"]})
	bake_made_up(map)
	var policy := DiscoveryPolicy.of(map)
	policy.enabled = true
	var grid := MinimapSource.new(map)
	check_eq(grid.room_ways("absent").one_way, [false, false, false, false], "a missing room has four empty signs")
	var fresh := compare_prepared(grid, true)
	check_eq(fresh["0"]["edges"][2], Minimap.EDGE_OPEN, "the prepared map hides the reverse door on the second occupant")
	check_eq(fresh["7"]["edges"][2], Minimap.EDGE_OPEN, "the open way to a room with an unfound door is drawn")
	check_eq(fresh["8"]["edges"][0], Minimap.EDGE_WALL, "and the unfound door's own side stays a wall")
	check_eq(fresh["4"]["edges"][2], Minimap.EDGE_DOOR, "a reverse door on the upper level reaches its neighbour there")
	check_eq(fresh["6"]["edges"][2], Minimap.EDGE_WALL, "and not the room below that neighbour")
	check_eq(fresh["10"]["edges"][3], Minimap.EDGE_DOOR, "a door going north is drawn on the south side of the room beyond")
	var before := Minimap.room_look(grid, "0", true)
	check_eq(before["edges"][2], Minimap.EDGE_OPEN, "show all hides the reverse door on the second occupant")
	check_eq(before["up"], grid.exit_shown("0", "up"), "the vertical marker follows the live exit")
	var links: Array[Dictionary] = before["links"]
	check_eq(links.size(), 2, "only non-unit steps make links")
	if links.size() == 2:
		check_eq(links[0]["to"], "3", "the horizontal link keeps its ranked target")
		check_eq(links[0]["one_way"], grid.one_way("0", "west", "3"), "the horizontal arrow uses the live sign")
		check_eq(links[1]["to"], "4", "the vertical link follows the horizontal links")
		check_eq(links[1]["level"], true, "an irregular vertical link crosses levels")
	policy.learn("2", "west")
	check_eq(compare_prepared(grid, true)["0"]["edges"][2], Minimap.EDGE_DOOR, "a reveal reaches the neighbour in the prepared map")
	policy.visit("0")
	policy.visit("1")
	var filtered := compare_prepared(grid, false)
	check_eq(filtered.keys(), ["0", "1"], "only visited rooms are prepared")
	check_eq(filtered["0"]["edges"][2], Minimap.EDGE_OPEN, "a door on a room that is not drawn stays out of its neighbour")
	var after := Minimap.room_look(grid, "0", true)
	check_eq(after["edges"][2], Minimap.EDGE_DOOR, "learning the reverse door updates the shared edge")
	check_eq(Minimap.room_look(grid.preparation_source(), "0", true), after, "a new preparation sees the updated discovery")
	policy.configure(map, {}, true)
	check_eq(Minimap.room_look(grid, "0", true), before, "a fresh profile hides the secret again")
	check_eq(compare_prepared(grid, true), fresh, "and the prepared map forgets what the last profile knew")
	policy.configure(map, {}, false)
	check_eq(compare_prepared(grid, true)["0"]["edges"][2], Minimap.EDGE_DOOR, "a profile without Discovery sees every door")

func run() -> void:
	check_live_ways()
	#   0 - 1 - 2, and 3 south of 1 reached one way from 1
	var map := MapCatalogue.new()
	add_room(map, "0", Vector3i(0, 0, 0))
	add_room(map, "1", Vector3i(1, 0, 0))
	add_room(map, "2", Vector3i(2, 0, 0))
	add_room(map, "3", Vector3i(1, -1, 0))
	link(map, "0", "east", "1")
	link(map, "1", "west", "0")
	link(map, "1", "east", "2")
	link(map, "2", "west", "1")
	link(map, "1", "south", "3")
	bake_made_up(map)

	var plain := Minimap.new()
	plain.size = Vector2(170.0, 170.0)
	root.add_child(plain)
	plain.show_map(map, null)
	plain.centre_on("1", "1")
	var moved := Minimap.new()
	moved.size = Vector2(170.0, 170.0)
	root.add_child(moved)
	var by := Vector3i(0, 3, 0)
	compare_prepared(MovedSource.new(map, by), true)
	moved.show_source(MovedSource.new(map, by))
	moved.centre_on("1", "1")
	moved.prepare_map()
	await await_until(func() -> bool: return not moved.preparing(), 10.0, "preparing the moved grid")
	check_eq(moved.preparation_times.get("prepared_rooms"), 4, "the preparation counts every shown room")
	check_eq(moved.get("_extent"), moved.source.extents(), "prepared bounds follow the source")

	for id: String in ["0", "1", "2", "3"]:
		var cell: Vector3i = moved.source.cell(id)
		check_eq(moved.drawn(cell), id, "room %s is drawn in the source's cell %s" % [id, cell])
		check(moved.drawn(map.room_table.coordinate(id)).is_empty() or map.room_table.coordinate(id) == cell, "and not in the seed's cell %s" % map.room_table.coordinate(id))
		check_eq(moved.edges(id), plain.edges(id), "its walls follow the source's neighbours, as the seed's would")
		check_eq(moved.one_ways(id), plain.one_ways(id), "and so do its one-ways")
	# The body in the middle either way: the grid moved with the source, not the squares off it.
	check(moved.square("1").get_center().distance_to(moved.size * 0.5) < 0.5, "the room looked at stands in the middle")
	var east: Rect2 = moved.square("2")
	check(east.has_area() and is_equal_approx(east.get_center().x - moved.square("1").get_center().x, moved.cell_size()),
		"its neighbour a square east, where the source puts it")
	check_eq(moved.room_at(east.get_center()), "2", "a click on that square finds the source's room")

	# The group: a member in MUME's room 102 (room 2) stands on the source's cell.
	var marks: Array[Dictionary] = []
	moved.show_group([{"id": 7, "mapid": 102, "name": "Ann"}], 101)
	marks = moved.group_marks()
	check(marks.size() == 1 and (marks[0]["cell"] as Vector3i) == moved.source.cell("2"), "the group's mark stands on the source's cell: %s" % [marks])

	# The room menu and a click towards a room name the seed room the source pairs the square's room with.
	check_eq(moved.seed_room(moved.room_at(east.get_center())), "2", "the room menu is asked for the seed room the source pairs it with")
	check_eq(moved.seed_room(""), "", "and for no room where there is none")

	plain.queue_free()
	moved.queue_free()
	await settle(2)
	if not failed:
		print("PASS: minimap source: cells, walls, one-ways, clicks, the group and the room menu all from the source")
	end_test(1 if failed else 0)
