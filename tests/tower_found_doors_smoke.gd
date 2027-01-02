# tier: fast
extends "res://tests/test_support.gd"

const RoofFit = preload("res://tests/roof_fit.gd")
const TOWER: String = "5588"
const BEYOND: String = "5581"
const WAY: String = "5581:south|5588:north"
const DOORWAY := AABB(Vector3(6.6, 0.3, -9.0), Vector3(2.8, 2.9, 2.0))
const BEFORE_THE_SKIN := AABB(Vector3(6.6, 0.3, -9.0), Vector3(2.8, 2.9, 1.4))

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	the_wall_is_whole_until_the_way_is_found()
	a_door_the_words_outside_describe_stands_open_to_that_side_only()
	the_wall_is_open_without_discovery()
	a_tower_with_a_found_door_is_still_measured()
	print("tower_found_doors_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func face(room: String, far: String, dir: String, east: float, north: float, covered: bool) -> Dictionary:
	return {"room": room, "far": far, "frame": "", "dir": dir, "exit": true, "wall": "kit", "secret": true, "covered": covered,
		"cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.15, 0.5]} if covered else null,
		"window": {"at": [east, north], "width": 2.8, "height": 3.4, "depth": 0.5}}

func tower(described: bool = false) -> MapCatalogue:
	var map := MapCatalogue.new()
	var plots := {TOWER: [0, "north", BEYOND], BEYOND: [1, "south", TOWER]}
	for id: String in plots:
		var plot: Array = plots[id]
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [0, plot[0], 0],
			"fields": {"terrain": ["INDOORS"]}, "exits": {plot[1]: {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "", "outgoing": [plot[2]]}}})
	BakedFixture.room_rows(map, {TOWER: {"sky": BakedRooms.ROOFED}, BEYOND: {"sky": BakedRooms.ROOFED}})
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {WAY: {"key": WAY, "kind": "door", "states": ["open", "closed"], "drawer": WayObject.DRAWER,
		"faces": {"a": face(BEYOND, TOWER, "south", 8.0, -8.0, not described), "b": face(TOWER, BEYOND, "north", 8.0, 8.0, true)}}}
	map.set_meta(&"way_records", file)
	map.set_meta(WayRecords.OURS, true)
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	return map

func roof_over(map: MapCatalogue) -> MapRoof:
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.anchor_id = TOWER
	roof.rooms = [TOWER]
	roof.cells = [Vector3i.ZERO]
	roof.covered_cells = [Vector3i.ZERO]
	return roof

func rows_over(map: MapCatalogue) -> Array:
	var roof := roof_over(map)
	var targets := HouseKitCrown.crowns_on(roof, TOWER)
	roof.free()
	check_eq(targets.size(), 1, "one body stands under the room")
	return TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements") if targets.size() == 1 else []

func box_of(row: Dictionary) -> AABB:
	var at := TypedRead.arr(row, "origin")
	var size := TypedRead.arr(row, "size")
	var span := Vector3(float(size[0]), float(size[1]), float(size[2]))
	return AABB(Vector3(float(at[0]), float(at[1]), float(at[2])) - span * 0.5, span)

func in_doorway(rows: Array) -> int:
	return rows.filter(func(row: Dictionary) -> bool: return box_of(row).intersects(DOORWAY)).size()

func holds(rows: Array, point: Vector3) -> bool:
	return rows.any(func(row: Dictionary) -> bool: return box_of(row).has_point(point))

func the_wall_is_whole_until_the_way_is_found() -> void:
	var map := tower()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit(TOWER)
	policy.visit(BEYOND)
	var whole: Array = TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), TOWER), "placements")
	var before := HouseKitRoofs.seen_as(map, [TOWER])
	check_eq(rows_over(map), whole, "nothing of the wall gives the way away")
	policy.learn(BEYOND, "south")
	var rows := rows_over(map)
	check_eq(in_doorway(rows), 0, "once the way is found nothing of the tower stands in its doorway")
	for point: Vector3 in [Vector3(5.0, 2.0, -7.75), Vector3(11.0, 2.0, -7.75), Vector3(8.0, 4.2, -7.75), Vector3(8.0, -1.0, -7.75)]:
		check(holds(rows, point), "the wall stands round the doorway at %s" % point)
	check(HouseKitRoofs.seen_as(map, [TOWER]) != before, "finding the way makes the tower be built again")
	check_eq(TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), TOWER), "placements"), whole, "the baked body is left as it was")

func a_door_the_words_outside_describe_stands_open_to_that_side_only() -> void:
	var map := tower(true)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit(TOWER)
	var rows := rows_over(map)
	var in_front := rows.filter(func(row: Dictionary) -> bool: return box_of(row).intersects(BEFORE_THE_SKIN)).size()
	check_eq(in_front, 0, "a door the words outside describe stands in front of the tower's wall from the start")
	check(holds(rows, Vector3(8.0, 2.0, -7.4)), "the room inside still sees a whole wall")
	for point: Vector3 in [Vector3(5.0, 2.0, -7.75), Vector3(11.0, 2.0, -7.75), Vector3(8.0, 4.2, -7.75), Vector3(8.0, -1.0, -7.75)]:
		check(holds(rows, point), "the wall stands round the doorway at %s" % point)
	policy.learn(BEYOND, "south")
	check_eq(in_doorway(rows_over(map)), 0, "once the way is found the whole depth opens")

func the_wall_is_open_without_discovery() -> void:
	var map := tower()
	DiscoveryPolicy.of(map).configure(map, {}, false)
	check_eq(in_doorway(rows_over(map)), 0, "with Discovery off the door stands in an open wall")

func a_tower_with_a_found_door_is_still_measured() -> void:
	var map := tower()
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var roof := roof_over(map)
	check_eq(RoofFit.tower_rows(roof), rows_over(map), "a tower with a found door is still measured as a tower, by the body that is drawn")
	roof.free()
