# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const TOWER: Array[String] = ["21", "22", "23"]
const WALLED: Array[String] = ["1", "2", "3", "4", "6", "7", "8"]

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, sundeath: String, ways: Dictionary[String, String] = {}) -> void:
	var exits: Dictionary = {}
	for direction: String in ways:
		exits[direction] = {"flags": ["EXIT"], "outgoing": [ways[direction]], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": [terrain], "description": ["Plain walls and a floor."], "sundeath": [sundeath]}, "exits": exits})

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "INDOORS", "NO_SUNDEATH", {"up": "2"})
	add_room(map, "2", [0, 0, 1], "INDOORS", "NO_SUNDEATH", {"down": "1"})
	add_room(map, "3", [3, 0, 0], "INDOORS", "NO_SUNDEATH")
	add_room(map, "4", [3, 0, 1], "INDOORS", "NO_SUNDEATH")
	add_room(map, "5", [6, 0, 0], "CITY", "SUNDEATH")
	add_room(map, "6", [6, 0, 1], "INDOORS", "NO_SUNDEATH")
	add_room(map, "7", [9, 0, 0], "INDOORS", "NO_SUNDEATH")
	add_room(map, "8", [9, 0, 2], "INDOORS", "NO_SUNDEATH")
	LayoutSpaces.apply_spaces(map.layout, {})
	take_floors(map)
	BakedFixture.rooms(map)
	for id: String in WALLED:
		check(RoomPlinths.walled_storey(map, id), "room %s is a walled storey" % id)
	check(not RoomPlinths.walled_storey(map, "5"), "a street is no storey of a building")
	var between: float = Grid.LEVEL_HEIGHT - MapRoof.wall_height()
	check(between > 0.0, "a storey is taller than its walls (%.2f)" % between)
	closes(map, "2", "1", between)
	closes(map, "4", "3", between)
	for id: String in ["1", "3", "6", "7", "8"]:
		var under: Array[String] = []
		var gap: float = RoomPlinths.terrace_gap(map, id, under)
		check(gap == 0.0 and under.is_empty(), "room %s has no storey straight under it and stands on no slab: %.2f %s" % [id, gap, under])
	check_tower()
	end_test(1 if failed else 0)

func take_floors(map: MapCatalogue) -> void:
	var grounds: Dictionary = {}
	for id: String in map.room_table.ids():
		grounds[id] = {"f": map.layout.ground.band_lift(id)}
	map.layout.take_grounds(grounds)

func check_tower() -> void:
	var map := MapCatalogue.new()
	add_room(map, "20", [20, 0, 0], "ROAD", "SUNDEATH", {"north": "21"})
	add_room(map, "21", [40, 40, 0], "INDOORS", "NO_SUNDEATH", {"south": "20", "up": "22"})
	add_room(map, "22", [40, 40, 1], "INDOORS", "NO_SUNDEATH", {"down": "21", "up": "23"})
	add_room(map, "23", [40, 40, 2], "INDOORS", "NO_SUNDEATH", {"down": "22"})
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, SpaceFixture.section({"space:tower": {"rooms": TOWER, "front": "20 north", "origin": "hand",
		"display": "miniature", "portals": {"20 north": {"at": [20, 1], "size": [1, 1]}}}}))
	take_floors(map)
	BakedFixture.rooms(map)
	for storey: int in TOWER.size():
		var id: String = TOWER[storey]
		check(RoomPlinths.walled_storey(map, id), "the tower's room %s is a walled storey" % id)
		check(layout.realised(id) and layout.frame_of(id) == layout.frame_of("20") and layout.space_of(id) != layout.frame_of(id),
			"%s is a miniature's room, drawn in its street's frame" % id)
		check(layout.storey_of(id) == layout.storey_of("20") and RectIndex.authored_storey(layout, id) - RectIndex.authored_storey(layout, TOWER[0]) == storey,
			"%s is drawn on the street's storey, %d up in its own space" % [id, storey])
	for storey: int in range(1, TOWER.size()):
		var frame: StringName = layout.frame_of(TOWER[storey])
		var rise: float = SpaceRead.floor_in_frame(layout, TOWER[storey], frame) - SpaceRead.floor_in_frame(layout, TOWER[storey - 1], frame)
		var between: float = rise - RoomPlinths.storey_walls(map, TOWER[storey - 1])
		check(between > 0.0 and between < Grid.LEVEL_HEIGHT, "%s stands over a slot of %.2f" % [TOWER[storey], between])
		var under: Array[String] = []
		var gap: float = RoomPlinths.terrace_gap(map, TOWER[storey], under)
		check(is_equal_approx(gap, between) and under == [TOWER[storey - 1]],
			"the slot under the tower's room %s is closed over the storey below it: %.2f of %.2f %s" % [TOWER[storey], gap, between, under])

func closes(map: MapCatalogue, upper: String, lower: String, between: float) -> void:
	var under: Array[String] = []
	var gap: float = RoomPlinths.terrace_gap(map, upper, under)
	check(is_equal_approx(gap, between) and under == [lower], "the slot between %s and %s is closed in the lower storey's stone: %.2f %s" % [lower, upper, gap, under])
	var slab: MeshInstance3D = RoomPlinths.terrace_slab(gap, Color.WHITE)
	var box: AABB = slab.transform * slab.mesh.get_aabb()
	check(absf(Grid.LEVEL_HEIGHT + box.position.y - MapRoof.wall_height()) < 0.01, "the slab starts on the walls below, not in their room: %.2f" % box.position.y)
	check(box.end.y < 0.0, "the slab ends under the floor above: %.2f" % box.end.y)
	slab.free()
