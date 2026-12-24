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
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["CITY"]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

func run() -> void:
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
	moved.show_source(MovedSource.new(map, by))
	moved.centre_on("1", "1")
	moved.prepare_map()
	await await_until(func() -> bool: return not moved.preparing(), 10.0, "preparing the moved grid")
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
